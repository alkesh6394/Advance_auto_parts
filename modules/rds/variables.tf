variable "environment" { type = string }
variable "cluster_identifier" { type = string }
variable "engine_version" { type = string }
variable "database_name" { type = string }
variable "master_username" { type = string }
variable "instance_class" { type = string }
variable "instance_count" { type = number }
variable "subnet_ids" { type = list(string) }
variable "vpc_id" { type = string }
variable "allowed_cidr_blocks" { type = list(string) }
variable "backup_retention_period" { type = number }
variable "preferred_backup_window" { type = string }
variable "preferred_maintenance_window" {
  type    = string
  default = "sun:04:00-sun:05:00"
}
variable "skip_final_snapshot" { type = bool }
variable "deletion_protection" { type = bool }
variable "parameter_group_family" { type = string }
variable "monitoring_interval" {
  type    = number
  default = 0
}
variable "performance_insights_enabled" {
  type    = bool
  default = true
}
variable "cluster_parameters" {
  type = list(object({
    name         = string
    value        = string
    apply_method = string
  }))
  default = []
}
variable "instance_parameters" {
  type = list(object({
    name         = string
    value        = string
    apply_method = string
  }))
  default = []
}
variable "tags" {
  type    = map(string)
  default = {}
}
