variable "environment" {
  description = "Environment name."
  type        = string
}

variable "name" {
  description = "Short name of this cluster, the key from rds_clusters."
  type        = string
}

variable "cluster_identifier" {
  description = "Aurora cluster identifier."
  type        = string
}

variable "engine_version" {
  description = "Aurora PostgreSQL version used at create. Later minor upgrades are ignored."
  type        = string
}

variable "database_name" {
  description = "Initial database name."
  type        = string
}

variable "master_username" {
  description = "Master username. The password is stored by RDS in Secrets Manager."
  type        = string
}

variable "instance_class" {
  description = "Instance class for every instance in this cluster."
  type        = string
}

variable "instance_count" {
  description = "How many instances to create in this cluster."
  type        = number
}

variable "subnet_ids" {
  description = "Private subnet ids for the DB subnet group."
  type        = list(string)
}

variable "vpc_id" {
  description = "VPC id."
  type        = string
}

variable "allowed_security_group_id" {
  description = "Security group allowed to connect on 5432. This is the EC2 group."
  type        = string
}

variable "backup_retention_period" {
  description = "Days to keep automated backups. 1 to 35."
  type        = number
}

variable "preferred_backup_window" {
  description = "Daily backup window, UTC, hh:mm-hh:mm."
  type        = string
}

variable "preferred_maintenance_window" {
  description = "Weekly maintenance window."
  type        = string
}

variable "skip_final_snapshot" {
  description = "Skip the final snapshot on destroy. Keep false outside dev."
  type        = bool
}

variable "final_snapshot_suffix" {
  description = "Bump this before a second destroy if a final snapshot with the old suffix already exists."
  type        = string
}

variable "deletion_protection" {
  description = "Block destroy of the cluster."
  type        = bool
}

variable "parameter_group_family" {
  description = "Parameter group family, for example aurora-postgresql15."
  type        = string
}

variable "monitoring_interval" {
  description = "Enhanced monitoring interval in seconds. 0 turns it off."
  type        = number
}

variable "performance_insights_enabled" {
  description = "Turn on Performance Insights."
  type        = bool
}

variable "cluster_parameters" {
  description = "Cluster parameter group entries."
  type = list(object({
    name         = string
    value        = string
    apply_method = string
  }))
}

variable "instance_parameters" {
  description = "Instance parameter group entries."
  type = list(object({
    name         = string
    value        = string
    apply_method = string
  }))
}

variable "log_retention_days" {
  description = "Retention for the PostgreSQL CloudWatch log group."
  type        = number
}

variable "kms_key_arn" {
  description = "Optional CMK for storage, logs, and Performance Insights."
  type        = string
  default     = ""
}

variable "enable_backup" {
  description = "Create an AWS Backup plan for this cluster."
  type        = bool
  default     = false
}

variable "backup_copy_region" {
  description = "Region for a backup copy. Empty keeps the backup in this region only."
  type        = string
  default     = ""
}
