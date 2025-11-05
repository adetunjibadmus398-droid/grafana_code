# Provider configuration
provider "aws" {
  region = var.aws_region
}

# IAM Role for EKS Cluster
resource "aws_iam_role" "eks_cluster_role" {
    lifecycle {
    ignore_changes = all
  }
  name = "ll-dev-eks-01-cluster-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "eks.amazonaws.com"
        }
        Action = "sts:AssumeRole"
      }
    ]
  })

}

resource "aws_iam_role_policy_attachment" "eks_cluster_policy" {
    lifecycle {
    ignore_changes = all
  }
  role       = aws_iam_role.eks_cluster_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSClusterPolicy"
}

# IAM Role for EKS Node Group
resource "aws_iam_role" "eks_node_group_role" {
    lifecycle {
    ignore_changes = all
  }
  name = "ll-dev-eks-01-node-group-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
        Action = "sts:AssumeRole"
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "eks_worker_node_policy" {
  role       = aws_iam_role.eks_node_group_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSWorkerNodePolicy"
}

resource "aws_iam_role_policy_attachment" "eks_cni_policy" {
  role       = aws_iam_role.eks_node_group_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKS_CNI_Policy"
}

resource "aws_iam_role_policy_attachment" "ec2_container_registry_readonly" {
  role       = aws_iam_role.eks_node_group_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryReadOnly"
}

# Additional IAM policies for SSM
resource "aws_iam_role_policy_attachment" "ssm_role_policy" {
  role       = aws_iam_role.eks_node_group_role.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonEC2RoleforSSM"
}

# Additional IAM policies for EFS and EBS CSI Drivers (retained for later)
resource "aws_iam_role_policy_attachment" "efs_csi_driver_policy" {
  role       = aws_iam_role.eks_node_group_role.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonEFSCSIDriverPolicy"
}

resource "aws_iam_role_policy_attachment" "ebs_csi_driver_policy" {
  role       = aws_iam_role.eks_node_group_role.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonEBSCSIDriverPolicy"
}
resource "aws_iam_role_policy_attachment" "ebs_block_storage_policy" {
  role       = aws_iam_role.eks_node_group_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSBlockStoragePolicy"
}
resource "aws_iam_role_policy_attachment" "eks_cluster_policy" {
  role       = aws_iam_role.eks_node_group_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSClusterPolicy"
}

# EKS Cluster
resource "aws_eks_cluster" "ll_dev_eks_01" {
    lifecycle {
    ignore_changes = all
  }
  name     = "ll-dev-eks-01"
  role_arn = aws_iam_role.eks_cluster_role.arn
  version  = "1.33"

  vpc_config {
    subnet_ids = var.private_subnet_ids
  }

  tags = {
    Name        = "ll-dev-eks-01"
    Project     = "Autheo"
    ManagedBy   = "Terraform"
    CostCenter  = "DEV001"
  }

  depends_on = [
    aws_iam_role_policy_attachment.eks_cluster_policy
  ]
}

# Data source to fetch cluster security group
data "aws_eks_cluster" "ll_dev_eks_01" {
  name = aws_eks_cluster.ll_dev_eks_01.name
}

# EKS Node Group
resource "aws_eks_node_group" "ll_dev_eks_01_node_group" {
    lifecycle {
    ignore_changes = all
  }
  cluster_name    = aws_eks_cluster.ll_dev_eks_01.name
  node_group_name = "ll-dev-eks-01-nodes"
  node_role_arn   = aws_iam_role.eks_node_group_role.arn
  subnet_ids      = var.private_subnet_ids
  ami_type        = "CUSTOM"

  instance_types = ["t3.medium"]

  scaling_config {
    desired_size = 1
    max_size     = 1
    min_size     = 1
  }

  launch_template {
    id      = aws_launch_template.eks_node_template.id
    version = aws_launch_template.eks_node_template.latest_version
  }

  tags = {
    Name        = "ll-dev-eks-01-nodes"
    Project     = "Autheo"
    ManagedBy   = "Terraform"
    CostCenter  = "DEV001"
  }

  depends_on = [
    aws_eks_addon.vpc_cni,
    aws_eks_addon.kube_proxy,
    aws_iam_role_policy_attachment.eks_worker_node_policy,
    aws_iam_role_policy_attachment.eks_cni_policy,
    aws_iam_role_policy_attachment.ec2_container_registry_readonly,
    kubernetes_config_map.aws_auth
  ]
}

# Launch Template for Custom AMI and gp3 Encrypted Disk
resource "aws_launch_template" "eks_node_template" {
    lifecycle {
    ignore_changes = all
  }
  name = "ll-dev-eks-01-node-template"

  block_device_mappings {
    device_name = "/dev/xvda"

    ebs {
      volume_size           = 100
      volume_type           = "gp3"
      encrypted             = true
      delete_on_termination = true
    }
  }

  image_id = "ami-014f71cc7221992de" # amazon-eks-node-al2023-x86_64-standard-1.33-v20250519 for us-east-1

user_data = base64encode(<<-EOF
#!/bin/bash
cat > /tmp/nodeconfig.yaml << 'INNEREOF'
apiVersion: node.eks.aws/v1alpha1
kind: NodeConfig
spec:
  cluster:
    name: ll-dev-eks-01
    apiServerEndpoint: ${aws_eks_cluster.ll_dev_eks_01.endpoint}
    certificateAuthority: ${aws_eks_cluster.ll_dev_eks_01.certificate_authority[0].data}
    cidr: 10.100.0.0/16
INNEREOF
nodeadm init --config-source file:///tmp/nodeconfig.yaml
EOF
  )

  network_interfaces {
    security_groups = [data.aws_eks_cluster.ll_dev_eks_01.vpc_config[0].cluster_security_group_id]
  }

  tag_specifications {
    resource_type = "instance"

    tags = {
      Name        = "ll-dev-eks-01-node"
      Project     = "Autheo"
      ManagedBy   = "Terraform"
      CostCenter  = "DEV001"
    }
  }

  tags = {
    Name        = "ll-dev-eks-01-node-template"
    Project     = "Autheo"
    ManagedBy   = "Terraform"
    CostCenter  = "DEV001"
  }
}

# EKS Add-ons
resource "aws_eks_addon" "vpc_cni" {
    lifecycle {
    ignore_changes = all
  }
  cluster_name = aws_eks_cluster.ll_dev_eks_01.name
  addon_name   = "vpc-cni"
}

resource "aws_eks_addon" "kube_proxy" {
    lifecycle {
    ignore_changes = all
  }
  cluster_name = aws_eks_cluster.ll_dev_eks_01.name
  addon_name   = "kube-proxy"
}

resource "aws_eks_addon" "pod_identity_agent" {
    lifecycle {
    ignore_changes = all
  }
  cluster_name = aws_eks_cluster.ll_dev_eks_01.name
  addon_name   = "eks-pod-identity-agent"
}
resource "aws_eks_addon" "coredns" {
    lifecycle {
    ignore_changes = all
  }
  cluster_name = aws_eks_cluster.ll_dev_eks_01.name
  addon_name   = "coredns"
}
# Kubernetes provider for aws-auth ConfigMap
data "aws_eks_cluster_auth" "ll_dev_eks_01" {
  name = aws_eks_cluster.ll_dev_eks_01.name
}

provider "kubernetes" {
  host                   = aws_eks_cluster.ll_dev_eks_01.endpoint
  cluster_ca_certificate = base64decode(aws_eks_cluster.ll_dev_eks_01.certificate_authority[0].data)
  token                  = data.aws_eks_cluster_auth.ll_dev_eks_01.token
}

# aws-auth ConfigMap for IAM user and role access
resource "kubernetes_config_map" "aws_auth" {
    lifecycle {
    ignore_changes = all
  }
  metadata {
    name      = "aws-auth"
    namespace = "kube-system"
  }

  data = {
    mapRoles = yamlencode([
      {
        rolearn  = aws_iam_role.eks_node_group_role.arn
        username = "system:node:{{EC2PrivateDNSName}}"
        groups   = ["system:bootstrappers", "system:nodes"]
      },
      {
        rolearn  = "arn:aws:iam::134400980050:role/ll-ops-jenkins-ec2-role"
        username = "jenkins"
        groups   = ["system:masters"]
      }
    ])
    mapUsers = yamlencode([
      {
        userarn  = "arn:aws:iam::134400980050:user/wkhan"
        username = "wkhan"
        groups   = ["system:masters"]
      }
    ])
  }

  depends_on = [aws_eks_cluster.ll_dev_eks_01, aws_eks_addon.pod_identity_agent]
}

