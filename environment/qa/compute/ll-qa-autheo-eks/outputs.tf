################################################################################
# Outputs
################################################################################

# ── VPC ──────────────────────────────────────────────────────────────────────

output "vpc_id" {
  description = "VPC ID"
  value       = aws_vpc.main.id
}

output "vpc_cidr" {
  description = "VPC CIDR block"
  value       = aws_vpc.main.cidr_block
}

output "public_subnet_ids" {
  description = "Public subnet IDs"
  value       = aws_subnet.public[*].id
}

output "private_subnet_ids" {
  description = "Private subnet IDs"
  value       = aws_subnet.private[*].id
}

output "database_subnet_ids" {
  description = "Database subnet IDs"
  value       = aws_subnet.database[*].id
}

output "nat_gateway_ip" {
  description = "NAT Gateway public IP"
  value       = aws_eip.nat.public_ip
}

# ── EKS ──────────────────────────────────────────────────────────────────────

output "cluster_name" {
  description = "EKS cluster name"
  value       = aws_eks_cluster.main.name
}

output "cluster_endpoint" {
  description = "EKS cluster API endpoint"
  value       = aws_eks_cluster.main.endpoint
}

output "cluster_certificate_authority" {
  description = "EKS cluster CA (base64)"
  value       = aws_eks_cluster.main.certificate_authority[0].data
  sensitive   = true
}

output "cluster_security_group_id" {
  description = "EKS cluster security group ID"
  value       = aws_eks_cluster.main.vpc_config[0].cluster_security_group_id
}

output "cluster_service_cidr" {
  description = "Kubernetes service CIDR - MUST match launch template user data"
  value       = var.service_cidr
}

output "cluster_dns_ip" {
  description = "Kubernetes DNS service IP (service CIDR .10)"
  value       = cidrhost(var.service_cidr, 10)
}

output "vpc_dns_resolver" {
  description = "VPC DNS resolver (VPC CIDR base + 2)"
  value       = cidrhost(var.vpc_cidr, 2)
}

output "oidc_provider_arn" {
  description = "OIDC provider ARN for IRSA"
  value       = aws_iam_openid_connect_provider.eks.arn
}

output "oidc_provider_url" {
  description = "OIDC provider URL"
  value       = aws_iam_openid_connect_provider.eks.url
}

# ── Node Group ───────────────────────────────────────────────────────────────

output "node_group_name" {
  description = "EKS node group name"
  value       = aws_eks_node_group.spot.node_group_name
}

output "launch_template_id" {
  description = "Launch template ID"
  value       = aws_launch_template.eks_nodes.id
}

output "launch_template_version" {
  description = "Launch template latest version"
  value       = aws_launch_template.eks_nodes.latest_version
}

# ── IAM ──────────────────────────────────────────────────────────────────────

output "ebs_csi_driver_role_arn" {
  description = "EBS CSI driver IAM role ARN"
  value       = aws_iam_role.ebs_csi_driver.arn
}

output "node_role_arn" {
  description = "EKS node IAM role ARN"
  value       = aws_iam_role.eks_nodes.arn
}

# ── ALB ──────────────────────────────────────────────────────────────────────

output "alb_dns_name" {
  description = "ALB DNS name"
  value       = var.enable_alb ? aws_lb.main[0].dns_name : "ALB not enabled"
}

output "alb_zone_id" {
  description = "ALB hosted zone ID (for Route53/DNS alias records)"
  value       = var.enable_alb ? aws_lb.main[0].zone_id : ""
}

# ── Kubeconfig Command ──────────────────────────────────────────────────────

output "kubeconfig_command" {
  description = "Command to update kubeconfig"
  value       = "aws eks update-kubeconfig --name ${var.cluster_name} --region ${var.aws_region}"
}

# ── Key Config Reference (for troubleshooting) ──────────────────────────────

output "config_reference" {
  description = "Key configuration values for reference"
  value = {
    cluster_name     = var.cluster_name
    region           = var.aws_region
    service_cidr     = var.service_cidr
    dns_service_ip   = cidrhost(var.service_cidr, 10)
    vpc_cidr         = var.vpc_cidr
    vpc_dns_resolver = cidrhost(var.vpc_cidr, 2)
    storage_class    = "gp3-encrypted"
    capacity_type    = var.node_capacity_type
  }
}
