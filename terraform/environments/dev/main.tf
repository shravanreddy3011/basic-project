module "vpc" {
  source       = "../../modules/vpc"
  project_name = var.project_name
  environment  = var.environment
  vpc_cidr     = "10.20.0.0/16"
  availability_zones = [
    "us-east-1a",
    "us-east-1b"
  ]
  public_subnet_cidrs = [
    "10.20.0.0/20",
    "10.20.16.0/20"
  ]
  private_subnet_cidrs = [
    "10.20.32.0/20",
    "10.20.48.0/20"
  ]
  enable_nat_gateway = true
}

module "iam" {
  source       = "../../modules/iam"
  project_name = var.project_name
  environment  = var.environment
}

module "eks" {
  source                     = "../../modules/eks"
  project_name               = var.project_name
  environment                = var.environment
  cluster_name               = "${var.project_name}-${var.environment}"
  kubernetes_version         = "1.36"
  cluster_role_arn           = module.iam.eks_cluster_role_arn
  node_group_role_arn        = module.iam.eks_node_group_role_arn
  private_subnet_ids         = module.vpc.private_subnet_ids
  cluster_security_group_ids = []

  cluster_admin_role_arn = "arn:aws:iam::406748280221:role/managed/AccountFullAccessRole"

}

module "admin_host" {
  source = "../../modules/admin-host"

  project_name                  = var.project_name
  environment                   = var.environment
  vpc_id                        = module.vpc.vpc_id
  private_subnet_id             = module.vpc.private_subnet_ids[0]
  eks_cluster_security_group_id = module.eks.cluster_security_group_id
  eks_cluster_name              = module.eks.cluster_name
  eks_cluster_arn               = module.eks.cluster_arn
}

resource "aws_eks_access_entry" "admin_host" {
  cluster_name  = module.eks.cluster_name
  principal_arn = module.admin_host.admin_iam_role_arn
  type          = "STANDARD"
}

resource "aws_eks_access_policy_association" "admin_host" {
  cluster_name  = module.eks.cluster_name
  principal_arn = aws_eks_access_entry.admin_host.principal_arn

  policy_arn = "arn:aws:eks::aws:cluster-access-policy/AmazonEKSClusterAdminPolicy"

  access_scope {
    type = "cluster"
  }
}


# Security group for the EKS Auth interface endpoint
resource "aws_security_group" "eks_auth_endpoint" {
  name        = "${var.project_name}-${var.environment}-eks-auth-endpoint-sg"
  description = "Allow EKS worker nodes to access EKS Auth API"
  vpc_id      = module.vpc.vpc_id

  ingress {
    description     = "HTTPS from EKS worker nodes"
    from_port       = 443
    to_port         = 443
    protocol        = "tcp"
    security_groups = [module.eks.cluster_security_group_id]
  }

  egress {
    description = "Allow outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.project_name}-${var.environment}-eks-auth-endpoint-sg"
  }
}

# PrivateLink endpoint for EKS Pod Identity
resource "aws_vpc_endpoint" "eks_auth" {
  vpc_id              = module.vpc.vpc_id
  service_name        = "com.amazonaws.us-east-1.eks-auth"
  vpc_endpoint_type   = "Interface"
  private_dns_enabled = true

  subnet_ids         = module.vpc.private_subnet_ids
  security_group_ids = [aws_security_group.eks_auth_endpoint.id]

  tags = {
    Name = "${var.project_name}-${var.environment}-eks-auth-endpoint"
  }
}

# EKS Pod Identity Agent managed add-on
resource "aws_eks_addon" "pod_identity_agent" {
  cluster_name  = module.eks.cluster_name
  addon_name    = "eks-pod-identity-agent"
  addon_version = "v1.4.1-eksbuild.3"

  depends_on = [
    aws_vpc_endpoint.eks_auth,
    module.eks
  ]
}

# Associate the EBS CSI service account with its IAM role
resource "aws_eks_pod_identity_association" "ebs_csi" {
  cluster_name    = module.eks.cluster_name
  namespace       = "kube-system"
  service_account = "ebs-csi-controller-sa"
  role_arn        = module.iam.ebs_csi_role_arn

  depends_on = [
    aws_eks_addon.pod_identity_agent,
    module.iam
  ]
}

# AWS EBS CSI Driver managed add-on

resource "aws_eks_addon" "ebs_csi_driver" {
  cluster_name  = module.eks.cluster_name
  addon_name    = "aws-ebs-csi-driver"
  addon_version = "v1.69.0-eksbuild.1"

  depends_on = [
    aws_eks_pod_identity_association.ebs_csi
  ]
}
