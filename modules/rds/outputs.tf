output "cluster_endpoint" { value = aws_rds_cluster.aurora.endpoint }
output "reader_endpoint" { value = aws_rds_cluster.aurora.reader_endpoint }
output "database_name" { value = aws_rds_cluster.aurora.database_name }
output "master_user_secret_arn" {
  value = try(aws_rds_cluster.aurora.master_user_secret[0].secret_arn, null)
}
output "security_group_id" { value = aws_security_group.aurora.id }
