variable "buckets" {
  description = "One entry per S3 bucket. bucket_name must be globally unique."
  type = map(object({
    bucket_name        = string
    versioning_enabled = bool
    force_destroy      = bool
  }))
}

variable "kms_key_arn" {
  description = "Optional CMK. Empty uses SSE-S3."
  type        = string
  default     = ""
}
