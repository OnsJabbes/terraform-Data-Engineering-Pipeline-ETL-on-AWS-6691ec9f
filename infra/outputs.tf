output "random_suffix" {
  value = random_string.suffix.result
}

output "glue_scripts_bucket_name" {
  value = aws_s3_bucket.glue_scripts.bucket
}

output "glue_scripts_bucket_arn" {
  value = aws_s3_bucket.glue_scripts.arn
}

output "glue_scripts_bucket_region" {
  value = data.aws_region.current.name
}

output "glue_test_script_s3_uri" {
  value = "s3://${aws_s3_bucket.glue_scripts.bucket}/${aws_s3_object.glue_test_script.key}"
}

output "data_storage_bucket_name" {
  value = aws_s3_bucket.data_storage.bucket
}

output "data_storage_bucket_arn" {
  value = aws_s3_bucket.data_storage.arn
}

output "data_storage_bucket_region" {
  value = data.aws_region.current.name
}

output "service_storage_bucket_name" {
  value = aws_s3_bucket.service_storage.bucket
}

output "service_storage_bucket_arn" {
  value = aws_s3_bucket.service_storage.arn
}

output "service_storage_bucket_region" {
  value = data.aws_region.current.name
}

output "glue_job_name" {
  value = aws_glue_job.etl.name
}

output "glue_job_arn" {
  value = aws_glue_job.etl.arn
}

output "glue_role_name" {
  value = aws_iam_role.glue.name
}

output "glue_role_arn" {
  value = aws_iam_role.glue.arn
}

output "rds_instance_identifier" {
  value = aws_db_instance.postgres.id
}

output "rds_instance_arn" {
  value = aws_db_instance.postgres.arn
}

output "rds_address" {
  value = aws_db_instance.postgres.address
}

output "rds_endpoint" {
  value = aws_db_instance.postgres.endpoint
}

output "rds_port" {
  value = aws_db_instance.postgres.port
}

output "rds_database_name" {
  value = aws_db_instance.postgres.db_name
}

output "rds_username" {
  value = aws_db_instance.postgres.username
}

output "rds_master_user_secret_arn" {
  value = aws_db_instance.postgres.master_user_secret[0].secret_arn
}

output "rds_status" {
  value = aws_db_instance.postgres.status
}

output "rds_publicly_accessible" {
  value = aws_db_instance.postgres.publicly_accessible
}

output "rds_security_group_id" {
  value = aws_security_group.rds.id
}

output "rds_subnet_group_name" {
  value = aws_db_subnet_group.rds.name
}
