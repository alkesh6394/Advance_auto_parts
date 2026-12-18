output "vpc_id" {
  description = "VPC id."
  value       = aws_vpc.vpc.id
}

output "public_subnet_ids" {
  description = "Public subnet ids in availability zone order."
  value       = [for az in sort(keys(aws_subnet.public)) : aws_subnet.public[az].id]
}

output "private_subnet_ids" {
  description = "Private subnet ids in the same order as availability_zones."
  value       = [for az in var.availability_zones : aws_subnet.private[az].id]
}

output "nat_gateway_ids" {
  description = "NAT gateway ids keyed by availability zone."
  value       = { for az, nat in aws_nat_gateway.nat : az => nat.id }
}

output "kms_key_arn" {
  description = "Customer managed key ARN, or null when use_cmk is false."
  value       = try(aws_kms_key.data[0].arn, null)
}
