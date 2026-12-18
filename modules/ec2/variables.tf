variable "environment" {
  description = "Environment name."
  type        = string
}

variable "vpc_id" {
  description = "VPC for the instance security group."
  type        = string
}

variable "vpc_cidr" {
  description = "VPC CIDR. PostgreSQL egress is limited to this range."
  type        = string
}

variable "private_subnet_ids" {
  description = "All private subnet ids. Used by the Auto Scaling group."
  type        = list(string)
}

variable "instances" {
  description = "One entry per EC2 role. ami_id empty uses the SSM public parameter for Amazon Linux 2023. Graviton types (t4g and other g families) use the arm64 parameter."
  type = map(object({
    name          = string
    instance_type = string
    ami_id        = string
    volume_size   = number
    subnet_id     = string
  }))
}

variable "detailed_monitoring" {
  description = "Paid EC2 detailed monitoring. Leave false in dev."
  type        = bool
  default     = false
}

variable "enable_session_logging" {
  description = "Write Session Manager sessions to CloudWatch. One document per account."
  type        = bool
  default     = false
}

variable "log_retention_days" {
  description = "Retention for the Session Manager log group."
  type        = number
  default     = 30
}

variable "bucket_arns" {
  description = "App buckets the instance may use. Empty skips the S3 policy."
  type        = list(string)
  default     = []
}

variable "kms_key_arn" {
  description = "Optional CMK for the root volume and session logs."
  type        = string
  default     = ""
}

variable "autoscaling" {
  description = "When enabled, each instance entry becomes a launch template and an Auto Scaling group instead of one aws_instance."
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
