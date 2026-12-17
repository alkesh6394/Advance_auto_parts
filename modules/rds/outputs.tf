output "cluster_endpoints" { value = { for name, cluster in aws_rds_cluster.aurora : name => cluster.endpoint } }
output "reader_endpoints" { value = { for name, cluster in aws_rds_cluster.aurora : name => cluster.reader_endpoint } }
output "database_names" { value = { for name, cluster in aws_rds_cluster.aurora : name => cluster.database_name } }
output "master_user_secret_arns" {
  value = { for name, cluster in aws_rds_cluster.aurora : name => try(cluster.master_user_secret[0].secret_arn, null) }
}
output "security_group_id" { value = try(aws_security_group.aurora[0].id, null) }
