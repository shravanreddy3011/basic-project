output "eks_cluster_role_arn" {
  description = "IAM role ARN used by the EKS control plane"
  value       = aws_iam_role.eks_cluster_role.arn

  depends_on = [
    aws_iam_role_policy_attachment.eks_cluster_policy
  ]
}

output "eks_node_group_role_arn" {
  description = "IAM role ARN used by EKS worker nodes"
  value       = aws_iam_role.eks_node_group.arn
}

output "ebs_csi_role_arn" {
  description = "IAM role ARN for the EBS CSI controller"
  value       = aws_iam_role.ebs_csi.arn
}