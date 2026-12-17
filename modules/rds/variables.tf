variable "environment" { type = string }
variable "subnet_ids" { type = list(string) }
variable "vpc_id" { type = string }
variable "allowed_cidr_blocks" { type = list(string) }
variable "clusters" {
  description = "One entry per Aurora PostgreSQL cluster. instance_count is the number of instances in that cluster."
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
variable "tags" {
  type    = map(string)
  default = {}
}
