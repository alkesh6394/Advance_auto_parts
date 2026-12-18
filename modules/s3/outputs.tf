output "bucket_ids" {
  description = "Bucket names keyed by the tfvars key."
  value       = { for name, bucket in aws_s3_bucket.app_data : name => bucket.id }
}

output "bucket_arns" {
  description = "Bucket ARNs keyed by the tfvars key."
  value       = { for name, bucket in aws_s3_bucket.app_data : name => bucket.arn }
}
