variable "project_name" {
  description = "The name of the project"
  type        = string
}
variable "environment" {
  description = "The environment for the deployment (e.g., dev, staging, prod)"
  type        = string
}

variable "cluster_name" {
  description = "the name of the EKS cluster"
  type        = string
}

variable "kubernetes_version" {
  description = "the version of Kubernetes to use for the EKS cluster"
  type        = string
}

variable "cluster_role_arn" {
  description = "the ARN of the IAM role to use for the EKS cluster"
  type        = string
}
variable "private_subnet_ids" {
  description = "A list of private subnet IDs for the EKS cluster"
  type        = list(string)
}

variable "cluster_security_group_ids" {
  description = "A list of security group IDs to associate with the EKS cluster"
  type        = list(string)
}

variable "cluster_admin_role_arn" {
  description = "The ARN of the IAM role to be used as the cluster admin"
  type        = string
}

variable "node_group_role_arn" {
  description = "IAM role ARN used by EKS worker nodes"
  type        = string

}