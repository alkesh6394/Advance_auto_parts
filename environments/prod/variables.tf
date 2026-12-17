variable "aws_region" { type = string }
variable "aws_profile" { type = string }
variable "environment" { type = string }
variable "project_name" { type = string }
variable "common_tags" {
  type    = map(string)
  default = {}
}

variable "vpc_cidr" { type = string }
variable "public_subnet_cidrs" { type = list(string) }
variable "private_subnet_cidrs" { type = list(string) }
variable "availability_zones" { type = list(string) }
variable "enable_flow_logs" {
  type    = bool
  default = true
}
variable "flow_log_retention_days" {
  type    = number
  default = 30
}

variable "ec2_instances" {
  description = "Add another key to create another private EC2 instance. subnet_index picks a private subnet."
  type = map(object({
    instance_type = string
    ami_id        = string
    volume_size   = number
    subnet_index  = number
  }))
}

variable "s3_buckets" {
  description = "Add another key to create another bucket."
  type = map(object({
    bucket_name        = string
    versioning_enabled = bool
    force_destroy      = bool
  }))
}

variable "rds_clusters" {
  description = "Add another key to create another Aurora cluster. Raise instance_count to add instances inside a cluster."
  type = map(object({
    cluster_identifier           = string
    engine_version               = string
    database_name                = string
    master_username              = string
    instance_class               = string
    instance_count               = number
    backup_retention_period      = number
    preferred_backup_window      = string
    preferred_maintenance_window = string
    skip_final_snapshot          = bool
    deletion_protection          = bool
    parameter_group_family       = string
    monitoring_interval          = number
    performance_insights_enabled = bool
    cluster_parameters = list(object({
      name         = string
      value        = string
      apply_method = string
    }))
    instance_parameters = list(object({
      name         = string
      value        = string
      apply_method = string
    }))
  }))
}
