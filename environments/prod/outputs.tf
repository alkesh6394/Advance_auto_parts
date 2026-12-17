output "vpc_id" { value = module.networking.vpc_id }
output "private_subnet_ids" { value = module.networking.private_subnet_ids }
output "ec2_instance_ids" { value = module.ec2.instance_ids }
output "s3_buckets" { value = module.s3.bucket_ids }
output "rds_endpoints" { value = { for name, db in module.rds : name => db.cluster_endpoint } }
output "rds_secret_arns" {
  description = "Secrets Manager ARN for each Aurora master password"
  value       = { for name, db in module.rds : name => db.master_user_secret_arn }
}
output "ec2_private_key_pem" {
  description = "Write this to key.pem. Do not commit it."
  value       = module.ec2.private_key_pem
  sensitive   = true
}
output "ssm_start_session" {
  description = "Connect to a private EC2 with Session Manager. No SSH or public IP."
  value = {
    for name, id in module.ec2.instance_ids :
    name => "aws ssm start-session --target ${id} --profile ${var.aws_profile} --region ${var.aws_region}"
  }
}
