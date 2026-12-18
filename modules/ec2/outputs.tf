output "instance_ids" {
  value = { for name, server in aws_instance.app : name => server.id }
}

output "instance_private_ips" {
  value = { for name, server in aws_instance.app : name => server.private_ip }
}

output "iam_role_name" {
  value = aws_iam_role.session_manager.name
}

output "security_group_id" {
  value = aws_security_group.app.id
}
