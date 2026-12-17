output "instance_ids" { value = { for name, instance in aws_instance.app_server : name => instance.id } }
output "instance_private_ips" { value = { for name, instance in aws_instance.app_server : name => instance.private_ip } }
output "iam_role_name" { value = aws_iam_role.session_manager.name }
output "security_group_id" { value = aws_security_group.app_server.id }
