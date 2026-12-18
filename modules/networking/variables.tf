variable "environment" {
  description = "Environment name: dev, qa, or prod."
  type        = string
}

variable "vpc_cidr" {
  description = "CIDR for the VPC."
  type        = string
}

variable "public_subnet_cidrs" {
  description = "Public subnet CIDRs. One is enough when single_nat_gateway is true. One per AZ when it is false."
  type        = list(string)
}

variable "private_subnet_cidrs" {
  description = "Private subnet CIDRs, one per availability zone, same order as availability_zones."
  type        = list(string)
}

variable "availability_zones" {
  description = "Availability zones, same order as the private subnet CIDRs."
  type        = list(string)
}

variable "single_nat_gateway" {
  description = "True keeps one NAT in the first public subnet. False builds one NAT per public subnet."
  type        = bool
  default     = true
}

variable "enable_flow_logs" {
  description = "Send VPC flow logs to CloudWatch."
  type        = bool
  default     = true
}

variable "flow_log_retention_days" {
  description = "Days to keep the VPC flow log group."
  type        = number
  default     = 30
}

variable "use_cmk" {
  description = "Create a customer managed KMS key for logs, disks, S3, and Aurora."
  type        = bool
  default     = false
}

variable "enable_ssm_endpoints" {
  description = "Interface endpoints for Session Manager so the private instances do not need NAT for SSM."
  type        = bool
  default     = false
}
