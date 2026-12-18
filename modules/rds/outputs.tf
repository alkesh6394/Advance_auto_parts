output "cluster_endpoint" {
  description = "Writer endpoint."
  value       = aws_rds_cluster.aurora.endpoint
}

output "reader_endpoint" {
  description = "Reader endpoint."
  value       = aws_rds_cluster.aurora.reader_endpoint
}

output "database_name" {
  description = "Database name."
  value       = aws_rds_cluster.aurora.database_name
}

output "master_user_secret_arn" {
  description = "Secrets Manager ARN for the master password."
  value       = try(aws_rds_cluster.aurora.master_user_secret[0].secret_arn, null)
}

output "security_group_id" {
  description = "Aurora security group id."
  value       = aws_security_group.aurora.id
}
