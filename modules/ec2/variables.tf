variable "environment" { type = string }
variable "instance_type" { type = string }
variable "ami_id" {
  description = "AMI id. Leave empty to use the latest Amazon Linux 2023 image."
  type        = string
  default     = ""
}
variable "subnet_id" { type = string }
variable "vpc_id" { type = string }
variable "volume_size" {
  type    = number
  default = 20
}
variable "tags" {
  type    = map(string)
  default = {}
}
