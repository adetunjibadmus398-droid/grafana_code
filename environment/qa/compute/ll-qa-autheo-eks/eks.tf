################################################################################
# EKS Cluster
################################################################################

resource "aws_eks_cluster" "main" {
  name     = var.cluster_name
  version  = var.cluster_version
  role_arn = aws_iam_role.eks_cluster.arn

  vpc_config {
    subnet_ids              = concat(aws_subnet.private[*].id, aws_subnet.public[*].id)
    endpoint_private_access = true
    endpoint_public_access  = true
    security_group_ids      = [aws_security_group.eks_cluster.id]
  }

  # CRITICAL: Service CIDR must match launch template user data
  kubernetes_network_config {
    service_ipv4_cidr = var.service_cidr
  }

  # Enable secrets encryption with KMS
  # TODO: Uncomment if you want KMS encryption for secrets
  # encryption_config {
  #   provider {
  #     key_arn = aws_kms_key.eks.arn
  #   }
  #   resources = ["secrets"]
  # }

  enabled_cluster_log_types = [
    "api",
    "audit",
    "authenticator",
    "controllerManager",
    "scheduler"
  ]

  tags = {
    Name = var.cluster_name
  }

  depends_on = [
    aws_iam_role_policy_attachment.eks_cluster_policy,
    aws_iam_role_policy_attachment.eks_vpc_resource_controller,
  ]
}

################################################################################
# EKS Addons
################################################################################

# VPC CNI
resource "aws_eks_addon" "vpc_cni" {
  cluster_name = aws_eks_cluster.main.name
  addon_name   = "vpc-cni"

  resolve_conflicts_on_create = "OVERWRITE"
  resolve_conflicts_on_update = "OVERWRITE"

  depends_on = [aws_eks_node_group.spot]
}

# CoreDNS
resource "aws_eks_addon" "coredns" {
  cluster_name = aws_eks_cluster.main.name
  addon_name   = "coredns"

  resolve_conflicts_on_create = "OVERWRITE"
  resolve_conflicts_on_update = "OVERWRITE"

  depends_on = [aws_eks_node_group.spot]
}

# kube-proxy
resource "aws_eks_addon" "kube_proxy" {
  cluster_name = aws_eks_cluster.main.name
  addon_name   = "kube-proxy"

  resolve_conflicts_on_create = "OVERWRITE"
  resolve_conflicts_on_update = "OVERWRITE"

  depends_on = [aws_eks_node_group.spot]
}

# EBS CSI Driver - CRITICAL: Include from Day 1 with IRSA
resource "aws_eks_addon" "ebs_csi" {
  cluster_name             = aws_eks_cluster.main.name
  addon_name               = "aws-ebs-csi-driver"
  service_account_role_arn = aws_iam_role.ebs_csi_driver.arn

  resolve_conflicts_on_create = "OVERWRITE"
  resolve_conflicts_on_update = "OVERWRITE"

  depends_on = [aws_eks_node_group.spot]
}

################################################################################
# Launch Template
# CRITICAL: user data must have correct service CIDR (172.20.0.0/16)
# This was the root cause of DNS failures on ll-dev-eks-01
################################################################################

resource "aws_launch_template" "eks_nodes" {
  name_prefix = "${var.cluster_name}-node-"

  block_device_mappings {
    device_name = "/dev/xvda"

    ebs {
      volume_size           = var.node_disk_size
      volume_type           = "gp3"
      encrypted             = true
      delete_on_termination = true
      iops                  = 3000
      throughput            = 125
    }
  }

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"  # IMDSv2 required
    http_put_response_hop_limit = 2           # Required for IRSA
  }

  monitoring {
    enabled = true
  }

  tag_specifications {
    resource_type = "instance"
    tags = merge(var.tags, {
      Name = "${var.cluster_name}-node"
    })
  }

  tag_specifications {
    resource_type = "volume"
    tags = merge(var.tags, {
      Name = "${var.cluster_name}-node-volume"
    })
  }

  # ┌──────────────────────────────────────────────────────────────────────────┐
  # │ USER DATA - MANUAL CONFIGURATION REQUIRED                               │
  # │                                                                          │
  # │ The nodeadm user data below uses the EKS API server endpoint and CA     │
  # │ that are generated AFTER the cluster is created.                         │
  # │                                                                          │
  # │ Option A (recommended): Let EKS managed node group handle user data     │
  # │   - Remove the user_data block entirely                                  │
  # │   - EKS will auto-generate correct user data                            │
  # │                                                                          │
  # │ Option B: Custom user data (if you need custom config like dev)          │
  # │   - After cluster creation, get the endpoint and CA from outputs         │
  # │   - Update the user_data below with correct values                       │
  # │   - CRITICAL: cidr MUST be 172.20.0.0/16 to match service_cidr          │
  # └──────────────────────────────────────────────────────────────────────────┘

  user_data = base64encode(<<-USERDATA
#!/bin/bash
cat > /tmp/nodeconfig.yaml << 'INNEREOF'
apiVersion: node.eks.aws/v1alpha1
kind: NodeConfig
spec:
  cluster:
    name: ${var.cluster_name}
    apiServerEndpoint: ${aws_eks_cluster.main.endpoint}
    certificateAuthority: ${aws_eks_cluster.main.certificate_authority[0].data}
    cidr: ${var.service_cidr}
INNEREOF
nodeadm init --config-source file:///tmp/nodeconfig.yaml
USERDATA
  )

  lifecycle {
    create_before_destroy = true
  }

  tags = {
    Name = "${var.cluster_name}-node-template"
  }
}

################################################################################
# EKS Managed Node Group - Spot Instances
################################################################################

resource "aws_eks_node_group" "spot" {
  cluster_name    = aws_eks_cluster.main.name
  node_group_name = "${var.cluster_name}-spot-nodes"
  node_role_arn   = aws_iam_role.eks_nodes.arn
  subnet_ids      = aws_subnet.private[*].id

  capacity_type = var.node_capacity_type
  instance_types = var.node_instance_types

  scaling_config {
    desired_size = var.node_desired_size
    min_size     = var.node_min_size
    max_size     = var.node_max_size
  }

  update_config {
    max_unavailable = 1
  }

  launch_template {
    id      = aws_launch_template.eks_nodes.id
    version = aws_launch_template.eks_nodes.latest_version
  }

  labels = {
    Environment = var.environment
    NodeGroup   = "spot"
  }

  # TODO: Add taints if you want to control scheduling
  # taint {
  #   key    = "dedicated"
  #   value  = "spot"
  #   effect = "NO_SCHEDULE"
  # }

  tags = {
    Name = "${var.cluster_name}-spot-nodes"
  }

  depends_on = [
    aws_iam_role_policy_attachment.node_worker_policy,
    aws_iam_role_policy_attachment.node_cni_policy,
    aws_iam_role_policy_attachment.node_container_registry,
  ]

  lifecycle {
    ignore_changes = [scaling_config[0].desired_size]
  }
}

################################################################################
# Kubernetes StorageClass - gp3 encrypted (default)
################################################################################

resource "kubernetes_storage_class_v1" "gp3_encrypted" {
  metadata {
    name = "gp3-encrypted"
    annotations = {
      "storageclass.kubernetes.io/is-default-class" = "true"
    }
  }

  storage_provisioner    = "ebs.csi.aws.com"
  volume_binding_mode    = "WaitForFirstConsumer"
  allow_volume_expansion = true
  reclaim_policy         = "Delete"

  parameters = {
    type       = "gp3"
    encrypted  = "true"
    iops       = "3000"
    throughput = "125"
  }

  depends_on = [aws_eks_addon.ebs_csi]
}
