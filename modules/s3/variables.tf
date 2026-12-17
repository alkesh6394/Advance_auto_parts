variable "environment" { type = string }
variable "buckets" {
  description = "One entry per S3 bucket."
  type = map(object({
    bucket_name        = string
    versioning_enabled = bool
    force_destroy      = bool
  }))
}
variable "tags" {
  type    = map(string)
  default = {}
}
