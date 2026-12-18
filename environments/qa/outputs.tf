output "vpc_id" {
  description = "VPC id."
  value       = module.networking.vpc_id
}

output "private_subnet_ids" {
  description = "Private subnet ids."
  value       = module.networking.private_subnet_ids
}

output "ec2_instance_ids" {
  description = "Instance ids. Empty in an environment that uses Auto Scaling."
  value       = module.ec2.instance_ids
}

output "autoscaling_groups" {
  description = "Auto Scaling group names."
  value       = module.ec2.autoscaling_groups
}

output "s3_buckets" {
  description = "Bucket names."
  value       = module.s3.bucket_ids
}

output "rds_endpoints" {
  description = "Aurora writer endpoint per cluster."
  value       = { for name, db in module.rds : name => db.cluster_endpoint }
}

output "rds_secret_arns" {
  description = "Secrets Manager ARN for each Aurora master password."
  value       = { for name, db in module.rds : name => db.master_user_secret_arn }
}

output "ssm_start_session" {
  description = "Session Manager command per instance. Not set when Auto Scaling is on, because the instance id is chosen later."
  value = {
    for name, id in module.ec2.instance_ids :
    name => trimspace("aws ssm start-session --target ${id} --region ${var.aws_region} ${var.aws_profile != "" ? "--profile ${var.aws_profile}" : ""}")
  }
}
