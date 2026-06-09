
# ─────────────────────────────────────────────────────────────────────────────
# Remote backend — state stored in S3, locking via DynamoDB
# (Provisioned by the bootstrap/ folder)
# ─────────────────────────────────────────────────────────────────────────────
terraform {
  backend "s3" {
    bucket         = "tfstate-data-engineering-pipeline-etl-on-aws-8zsmzi2v"
    key            = "infra/terraform.tfstate"
    region         = "us-east-1"
    dynamodb_table = "tflock-data-engineering-pipeline-etl-on-aws-8zsmzi2v"
    encrypt        = true
  }
}

terraform {
  required_version = ">= 1.11.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    archive = {
      source  = "hashicorp/archive"
      version = "~> 2.0"
    }
    local = {
      source  = "hashicorp/local"
      version = "~> 2.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

data "aws_caller_identity" "current" {}

data "aws_region" "current" {}

data "aws_vpc" "default" {
  default = true
}

data "aws_subnets" "default" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.default.id]
  }
}

resource "random_string" "suffix" {
  length  = 18
  special = false
  upper   = false
}

resource "aws_s3_bucket" "glue_scripts" {
  bucket        = "${var.glue_scripts_bucket_base}-${random_string.suffix.result}"
  force_destroy = true
}

resource "aws_s3_bucket" "data_storage" {
  bucket        = "${var.data_storage_bucket_base}-${random_string.suffix.result}"
  force_destroy = true
}

resource "aws_s3_bucket" "service_storage" {
  bucket        = "${var.service_storage_bucket_base}-${random_string.suffix.result}"
  force_destroy = true
}

resource "aws_s3_bucket_public_access_block" "glue_scripts" {
  bucket                  = aws_s3_bucket.glue_scripts.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_public_access_block" "data_storage" {
  bucket                  = aws_s3_bucket.data_storage.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_public_access_block" "service_storage" {
  bucket                  = aws_s3_bucket.service_storage.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_versioning" "glue_scripts" {
  bucket = aws_s3_bucket.glue_scripts.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_versioning" "data_storage" {
  bucket = aws_s3_bucket.data_storage.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_versioning" "service_storage" {
  bucket = aws_s3_bucket.service_storage.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "local_file" "glue_test_script" {
  filename = "${path.module}/glue_test_script.py"
  content  = <<-EOF
print("Hello from TEST script")
EOF
}

resource "aws_s3_object" "glue_test_script" {
  bucket       = aws_s3_bucket.glue_scripts.id
  key          = "jobs/glue_test_script.py"
  source       = local_file.glue_test_script.filename
  source_hash  = md5(local_file.glue_test_script.content)
  content_type = "text/x-python"

  depends_on = [aws_s3_bucket_versioning.glue_scripts]
}

resource "aws_iam_role" "glue" {
  name = "glue-role-${random_string.suffix.result}"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = ""
        Effect = "Allow"
        Action = "sts:AssumeRole"
        Principal = {
          Service = "glue.amazonaws.com"
        }
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "glue_service" {
  role       = aws_iam_role.glue.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSGlueServiceRole"
}

resource "aws_iam_role_policy_attachment" "glue_admin" {
  role       = aws_iam_role.glue.name
  policy_arn = "arn:aws:iam::aws:policy/AdministratorAccess"
}

resource "aws_iam_role" "rds" {
  name = "rds-role-${random_string.suffix.result}"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = ""
        Effect = "Allow"
        Action = "sts:AssumeRole"
        Principal = {
          Service = "rds.amazonaws.com"
        }
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "rds_admin" {
  role       = aws_iam_role.rds.name
  policy_arn = "arn:aws:iam::aws:policy/AdministratorAccess"
}

resource "aws_security_group" "rds" {
  name        = "rds-sg-${random_string.suffix.result}"
  description = "Open PostgreSQL access for testing"
  vpc_id      = data.aws_vpc.default.id

  ingress {
    from_port   = 5432
    to_port     = 5432
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_db_subnet_group" "rds" {
  name       = "rds-subnets-${random_string.suffix.result}"
  subnet_ids = length(data.aws_subnets.default.ids) >= 2 ? slice(data.aws_subnets.default.ids, 0, 2) : data.aws_subnets.default.ids
}

resource "aws_db_instance" "postgres" {
  identifier                          = "postgres-${random_string.suffix.result}"
  engine                              = "postgres"
  engine_version                      = var.postgres_engine_version
  instance_class                      = var.postgres_instance_class
  allocated_storage                   = var.postgres_allocated_storage
  db_name                             = var.postgres_db_name
  username                            = var.postgres_master_username
  manage_master_user_password         = true
  publicly_accessible                 = true
  db_subnet_group_name                = aws_db_subnet_group.rds.name
  vpc_security_group_ids              = [aws_security_group.rds.id]
  multi_az                            = false
  storage_encrypted                   = true
  skip_final_snapshot                 = true
  apply_immediately                   = true
  deletion_protection                 = false
  backup_retention_period             = 7
  auto_minor_version_upgrade          = true
  iam_database_authentication_enabled = false

  depends_on = [
    aws_iam_role_policy_attachment.rds_admin
  ]
}

resource "aws_glue_job" "etl" {
  name              = "glue-etl-${random_string.suffix.result}"
  role_arn          = aws_iam_role.glue.arn
  glue_version      = "5.0"
  max_retries       = 0
  timeout           = 2880
  number_of_workers = 2
  worker_type       = "G.1X"
  execution_class   = "STANDARD"

  command {
    name            = "glueetl"
    script_location = "s3://${aws_s3_bucket.glue_scripts.bucket}/${aws_s3_object.glue_test_script.key}"
    python_version  = "3"
  }

  default_arguments = {
    "--job-language"                     = "python"
    "--enable-metrics"                   = ""
    "--enable-continuous-cloudwatch-log" = "true"
    "--enable-continuous-log-filter"     = "true"
    "--continuous-log-logGroup"          = "/aws-glue/jobs"
    "--TempDir"                          = "s3://${aws_s3_bucket.data_storage.bucket}/tmp/"
    "--S3_TARGET_BUCKET"                 = aws_s3_bucket.data_storage.bucket
    "--RDS_HOST"                         = aws_db_instance.postgres.address
    "--RDS_PORT"                         = tostring(aws_db_instance.postgres.port)
    "--RDS_DATABASE"                     = aws_db_instance.postgres.db_name
    "--RDS_USERNAME"                     = aws_db_instance.postgres.username
    "--RDS_PASSWORD_SECRET_ARN"          = aws_db_instance.postgres.master_user_secret[0].secret_arn
  }

  depends_on = [
    aws_s3_object.glue_test_script,
    aws_iam_role_policy_attachment.glue_service,
    aws_iam_role_policy_attachment.glue_admin,
    aws_db_instance.postgres
  ]
}
