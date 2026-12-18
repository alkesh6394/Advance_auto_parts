variable "environment" {
  type = string
}

variable "vpc_id" {
  type = string
}

variable "vpc_cidr" {
  type = string
}

# One key, one private instance. Leave ami_id "" for the latest Amazon Linux 2023.
variable "instances" {
  type = map(object({
    instance_type = string
    ami_id        = string
    volume_size   = number
    subnet_id     = string
  }))
}

variable "detailed_monitoring" {
  type    = bool
  default = false
}

variable "enable_session_logging" {
  type    = bool
  default = false
}

variable "log_retention_days" {
  type    = number
  default = 30
}

variable "kms_key_arn" {
  type    = string
  default = ""
}
