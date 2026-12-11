data "aws_ssm_parameter" "al2023_ami" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

resource "aws_security_group" "admin_host" {
  name        = "${var.project_name}-${var.environment}-admin-host-sg"
  description = "security group for private EKS administration host"
  vpc_id      = var.vpc_id

  # No inbound rules.
  # Outbound access uses the existing NAT Gateway.

  tags = {
    Name        = "${var.project_name}-${var.environment}-admin-host-sg"
    Project     = var.project_name
    Environment = var.environment
    ManagedBy   = "Terraform"
  }
}

resource "aws_vpc_security_group_ingress_rule" "admin_to_eks" {
  security_group_id            = var.eks_cluster_security_group_id
  referenced_security_group_id = aws_security_group.admin_host.id

  description = "Allow admin host to access private EKS API"
  ip_protocol = "tcp"
  from_port   = 443
  to_port     = 443
}

resource "aws_iam_role" "admin_host" {
  name = "${var.project_name}-${var.environment}-admin-host-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = {
        Service = "ec2.amazonaws.com"
      }
      Action = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_role_policy_attachment" "ssm" {
  role       = aws_iam_role.admin_host.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "admin_host" {
  name = "${var.eks_cluster_name}-admin-host-profile"
  role = aws_iam_role.admin_host.name
}

resource "aws_instance" "admin_host" {
  ami                  = data.aws_ssm_parameter.al2023_ami.value
  instance_type        = "t3.small"
  subnet_id            = var.private_subnet_id
  iam_instance_profile = aws_iam_instance_profile.admin_host.name

  vpc_security_group_ids = [
    aws_security_group.admin_host.id
  ]

  associate_public_ip_address = false

  root_block_device {
    volume_size           = 20
    volume_type           = "gp3"
    encrypted             = true
    delete_on_termination = true
  }
  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
  }

  monitoring = false

  tags = {
    Name        = "${var.project_name}-${var.environment}-admin-host"
    Project     = var.project_name
    Environment = var.environment
    ManagedBy   = "Terraform"
  }

  depends_on = [
    aws_iam_role_policy_attachment.ssm,
    aws_vpc_security_group_ingress_rule.admin_to_eks
  ]
  lifecycle {
    ignore_changes = [ 
        ami
     ]
  }
}

resource "aws_iam_role_policy" "eks_access" {
  name = "${var.project_name}-${var.environment}-eks-access"
  role = aws_iam_role.admin_host.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "eks:DescribeCluster",
          "eks:ListAddons"
        ]
        Resource = var.eks_cluster_arn
      },
      {
        Effect = "Allow"
        Action = [
          "eks:ListClusters"
        ]
        Resource = "*"
      }
    ]
  })
}

resource "aws_vpc_security_group_egress_rule" "admin_https" {
  security_group_id = aws_security_group.admin_host.id

  description = "Allow HTTPS outbound for SSM and EKS API"
  cidr_ipv4   = "0.0.0.0/0"

  ip_protocol = "tcp"
  from_port   = 443
  to_port     = 443
}