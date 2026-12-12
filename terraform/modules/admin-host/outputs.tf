
output "admin_instance_id" {
  description = "Private administration EC2 instance ID"
  value       = aws_instance.admin_host.id
}

output "admin_security_group_id" {
  description = "Security group attached to administration host"
  value       = aws_security_group.admin_host.id
}

output "admin_private_ip" {
  description = "Private IP of administration host"
  value       = aws_instance.admin_host.private_ip
}

output "admin_iam_role_arn" {
  description = "IAM role attached to administration host"
  value       = aws_iam_role.admin_host.arn
}
