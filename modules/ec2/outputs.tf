output "instance_ids" { value = { for name, instance in aws_instance.app_server : name => instance.id } }
output "instance_private_ips" { value = { for name, instance in aws_instance.app_server : name => instance.private_ip } }
output "iam_role_name" { value = aws_iam_role.session_manager.name }
output "security_group_id" { value = aws_security_group.app_server.id }
output "key_name" { value = aws_key_pair.ec2.key_name }
output "private_key_pem" {
  description = "Private key for the EC2 key pair. Save it as key.pem and keep it out of git."
  value       = tls_private_key.ec2.private_key_pem
  sensitive   = true
}
