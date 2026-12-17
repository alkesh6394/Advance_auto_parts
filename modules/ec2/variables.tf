variable "environment" { type = string }
variable "vpc_id" { type = string }
variable "instances" {
  description = "One entry per EC2 instance. ami_id empty means latest Amazon Linux 2023."
  type = map(object({
    name          = string
    instance_type = string
    ami_id        = string
    volume_size   = number
    subnet_id     = string
  }))
}
variable "tags" {
  type    = map(string)
  default = {}
}
