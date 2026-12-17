output "vpc_id" { value = module.networking.vpc_id }
output "private_subnet_ids" { value = module.networking.private_subnet_ids }
output "ec2_instance_id" { value = module.ec2.instance_id }
output "s3_bucket" { value = module.s3.bucket_id }
output "rds_endpoint" { value = module.rds.cluster_endpoint }
output "rds_secret_arn" {
  description = "Secrets Manager ARN for the Aurora master password"
  value       = module.rds.master_user_secret_arn
}
output "ssm_start_session" {
  description = "Connect to the private EC2 with Session Manager. No SSH or public IP."
  value       = "aws ssm start-session --target ${module.ec2.instance_id} --profile ${var.aws_profile} --region ${var.aws_region}"
}
