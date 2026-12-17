output "instance_id" { value = aws_instance.app_server.id }
output "instance_private_ip" { value = aws_instance.app_server.private_ip }
output "iam_role_name" { value = aws_iam_role.session_manager.name }
output "security_group_id" { value = aws_security_group.app_server.id }
