output "instance_ids" {
  description = "Instance ids keyed by name. Empty when autoscaling is enabled."
  value       = { for name, instance in aws_instance.app_server : name => instance.id }
}

output "instance_private_ips" {
  description = "Private IPs keyed by name. Empty when autoscaling is enabled."
  value       = { for name, instance in aws_instance.app_server : name => instance.private_ip }
}

output "autoscaling_groups" {
  description = "Auto Scaling group names keyed by instance entry."
  value       = { for name, group in aws_autoscaling_group.app : name => group.name }
}

output "iam_role_name" {
  description = "Instance role used by Session Manager."
  value       = aws_iam_role.session_manager.name
}

output "security_group_id" {
  description = "Security group attached to the instances. Aurora allows this group on 5432."
  value       = aws_security_group.app_server.id
}
