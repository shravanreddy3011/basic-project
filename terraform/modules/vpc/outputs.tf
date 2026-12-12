
# VPC ID
output "vpc_id" {
  description = "ID of the EKS VPC"
  value       = aws_vpc.main.id
}

# VPC CIDR
output "vpc_cidr" {
  description = "CIDR block of the EKS VPC"
  value       = aws_vpc.main.cidr_block
}

# Public subnet IDs
output "public_subnet_ids" {
  description = "IDs of the public subnets"
  value       = aws_subnet.public[*].id
}

# Private subnet IDs
output "private_subnet_ids" {
  description = "IDs of the private subnets"
  value       = aws_subnet.private[*].id
}

# Internet Gateway ID
output "internet_gateway_id" {
  description = "ID of the Internet Gateway"
  value       = aws_internet_gateway.main.id
}

output "nat_gateway_id" {
  description = "ID of the NAT Gateway, if enabled"
  value       = var.enable_nat_gateway ? aws_nat_gateway.main[0].id : null
}
