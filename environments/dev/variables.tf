variable "aws_region" {
  description = "Region for this environment."
  type        = string
}

variable "aws_profile" {
  description = "Named profile in ~/.aws. Empty uses the default credential chain, which is what CI should do."
  type        = string
  default     = ""
}

variable "environment" {
  description = "dev, qa, or prod."
  type        = string

  validation {
    condition     = contains(["dev", "qa", "prod"], var.environment)
    error_message = "environment must be dev, qa, or prod."
  }
}

variable "project_name" {
  description = "Project tag."
  type        = string
}

variable "common_tags" {
  description = "Extra tags applied by the provider default_tags. Do not also set them on each resource."
  type        = map(string)
  default     = {}
}

variable "vpc_cidr" {
  description = "VPC CIDR."
  type        = string
}

variable "public_subnet_cidrs" {
  description = "Public subnet CIDRs."
  type        = list(string)
}

variable "private_subnet_cidrs" {
  description = "Private subnet CIDRs, one per AZ."
  type        = list(string)
}

variable "availability_zones" {
  description = "AZs in the same order as private_subnet_cidrs."
  type        = list(string)

  validation {
    condition     = length(var.availability_zones) == length(var.private_subnet_cidrs)
    error_message = "availability_zones and private_subnet_cidrs must be the same length."
  }

  validation {
    condition     = var.single_nat_gateway || length(var.public_subnet_cidrs) == length(var.availability_zones)
    error_message = "With single_nat_gateway false, create one public subnet per AZ."
  }
}

variable "single_nat_gateway" {
  description = "One NAT for the VPC. Set false in prod."
  type        = bool
  default     = true
}

variable "enable_flow_logs" {
  description = "VPC flow logs."
  type        = bool
  default     = true
}

variable "flow_log_retention_days" {
  description = "Retention for VPC flow logs."
  type        = number
  default     = 30
}

variable "rds_log_retention_days" {
  description = "Retention for the Aurora PostgreSQL log group."
  type        = number
  default     = 30
}

variable "session_log_retention_days" {
  description = "Retention for Session Manager session logs."
  type        = number
  default     = 30
}

variable "use_cmk" {
  description = "Customer managed KMS key. Turn on in prod."
  type        = bool
  default     = false
}

variable "enable_ssm_endpoints" {
  description = "Private Session Manager endpoints. Turn on in prod."
  type        = bool
  default     = false
}

variable "detailed_monitoring" {
  description = "Paid EC2 detailed monitoring."
  type        = bool
  default     = false
}

variable "enable_session_logging" {
  description = "Log Session Manager sessions to CloudWatch."
  type        = bool
  default     = false
}

variable "enable_backup" {
  description = "AWS Backup plan for Aurora. Turn on in prod."
  type        = bool
  default     = false
}

variable "backup_copy_region" {
  description = "Region that receives a copy of the Aurora backup. The provider alias always uses this region."
  type        = string
  default     = "us-west-2"
}

variable "autoscaling" {
  description = "Replace the single EC2 instance with an Auto Scaling group. There is no load balancer until an application port exists."
  type = object({
    enabled          = bool
    min_size         = number
    max_size         = number
    desired_capacity = number
  })
  default = {
    enabled          = false
    min_size         = 1
    max_size         = 1
    desired_capacity = 1
  }
}

variable "ec2_instances" {
  description = "One key per EC2 role. subnet_index is 0, 1, or 2."
  type = map(object({
    instance_type = string
    ami_id        = string
    volume_size   = number
    subnet_index  = number
  }))

  validation {
    condition = alltrue([
      for cfg in var.ec2_instances : cfg.subnet_index >= 0 && cfg.subnet_index < length(var.private_subnet_cidrs)
    ])
    error_message = "subnet_index must point at a private subnet."
  }
}

variable "s3_buckets" {
  description = "One key per bucket. The name must be globally unique."
  type = map(object({
    bucket_name        = string
    versioning_enabled = bool
    force_destroy      = bool
  }))
}

variable "rds_clusters" {
  description = "One key per Aurora cluster. instance_count is the number of instances in that cluster."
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
    final_snapshot_suffix        = string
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

  validation {
    condition = alltrue([
      for cfg in var.rds_clusters : cfg.backup_retention_period >= 1 && cfg.backup_retention_period <= 35
    ])
    error_message = "backup_retention_period must be from 1 to 35."
  }
}
