variable "aws_region" {
  type = string
}

variable "glue_scripts_bucket_base" {
  type = string
}

variable "data_storage_bucket_base" {
  type = string
}

variable "service_storage_bucket_base" {
  type = string
}

variable "postgres_instance_class" {
  type = string
}

variable "postgres_allocated_storage" {
  type = number
}

variable "postgres_db_name" {
  type = string
}

variable "postgres_master_username" {
  type = string
}

variable "postgres_engine_version" {
  type = string
}
