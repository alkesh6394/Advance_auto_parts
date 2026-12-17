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

variable "ec2_instance_type" { type = string }
variable "ec2_ami_id" { type = string }
variable "ec2_volume_size" {
  type    = number
  default = 20
}

variable "s3_bucket_name" { type = string }
variable "s3_versioning_enabled" {
  type    = bool
  default = true
}
variable "s3_force_destroy" {
  type    = bool
  default = false
}

variable "rds_cluster_identifier" { type = string }
variable "rds_engine_version" { type = string }
variable "rds_database_name" { type = string }
variable "rds_master_username" { type = string }
variable "rds_instance_class" { type = string }
variable "rds_instance_count" { type = number }
variable "rds_backup_retention_period" { type = number }
variable "rds_preferred_backup_window" { type = string }
variable "rds_preferred_maintenance_window" {
  type    = string
  default = "sun:04:00-sun:05:00"
}
variable "rds_skip_final_snapshot" { type = bool }
variable "rds_deletion_protection" { type = bool }
variable "rds_parameter_group_family" { type = string }
variable "rds_monitoring_interval" {
  type    = number
  default = 0
}
variable "rds_performance_insights_enabled" {
  type    = bool
  default = true
}
variable "rds_cluster_parameters" {
  type = list(object({
    name         = string
    value        = string
    apply_method = string
  }))
  default = []
}
variable "rds_instance_parameters" {
  type = list(object({
    name         = string
    value        = string
    apply_method = string
  }))
  default = []
}
