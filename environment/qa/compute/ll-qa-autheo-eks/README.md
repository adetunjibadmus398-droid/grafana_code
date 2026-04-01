# ll-qa-eks-01 — QA EKS Terraform

QA environment Terraform for EKS, based on `ll-dev-eks-01` configuration.
Incorporates all lessons learned from the dev DNS/EBS troubleshooting.

## Architecture

```
VPC: 10.11.0.0/16 (QA)        Dev: 10.10.0.0/16    Prod: 10.16.0.0/16
├── Public:  10.11.0.0/24, 10.11.1.0/24   (ALB, NAT GW)
├── Private: 10.11.2.0/24, 10.11.3.0/24   (EKS nodes)
└── Database: 10.11.10.0/24, 10.11.11.0/24 (RDS)

EKS Cluster: ll-qa-eks-01
├── Service CIDR: 172.20.0.0/16  (CRITICAL - matches user data)
├── DNS Service IP: 172.20.0.10
├── Node Group: Spot instances (t3.medium, t3a.medium, t3.large, t3a.large)
├── EBS CSI: Addon with IRSA role
├── Storage: gp3-encrypted (default)
└── VPC Endpoints: S3, STS, EC2, ECR (api+dkr), CloudWatch Logs
```

## Files

| File                | Purpose                                             |
|---------------------|-----------------------------------------------------|
| `provider.tf`       | Terraform/provider config, S3 backend (commented)   |
| `variables.tf`      | All variables with defaults                         |
| `vpc.tf`            | VPC, subnets, NAT, routes, VPC endpoints            |
| `security-groups.tf`| SGs for cluster, nodes, ALB, VPC endpoints          |
| `iam.tf`            | IAM roles for cluster, nodes, EBS CSI (IRSA), LB    |
| `eks.tf`            | EKS cluster, addons, launch template, node group    |
| `alb.tf`            | Application Load Balancer (optional)                |
| `outputs.tf`        | All outputs including config reference              |

## TODO Checklist — Fill These In

### Must Do Before Apply

- [ ] **`provider.tf`** — Uncomment and configure S3 backend
- [ ] **`variables.tf`** — Verify `cluster_version` matches your target K8s version
- [ ] **`variables.tf`** — Set `certificate_arn` for ALB HTTPS
- [ ] **`variables.tf`** — Add `iam_usernames` for cluster access

### Decide & Configure

- [ ] **ALB approach** — Pick one:
  - Option A: Istio creates the LB automatically (delete `alb.tf`)
  - Option B: Keep this standalone ALB with target groups
  - Option C: Use AWS Load Balancer Controller
- [ ] **`alb.tf`** — If keeping ALB, set target group ports and health check paths
- [ ] **`alb.tf`** — Add listener rules for your services (Keycloak, etc.)

### Post-Apply

- [ ] Run `aws eks update-kubeconfig --name ll-qa-eks-01 --region us-east-1`
- [ ] Verify DNS: `kubectl run dns-test --image=busybox:1.28 --rm -it --restart=Never -- nslookup kubernetes.default`
- [ ] Verify pod DNS uses 172.20.0.10: `kubectl run dns-config --image=busybox:1.28 --rm -it --restart=Never -- cat /etc/resolv.conf`
- [ ] Verify EBS CSI: `kubectl get pods -n kube-system -l app=ebs-csi-controller`
- [ ] Test volume provisioning with a test PVC
- [ ] Remove default gp2 StorageClass: `kubectl patch storageclass gp2 -p '{"metadata":{"annotations":{"storageclass.kubernetes.io/is-default-class":"false"}}}'`
- [ ] Deploy Istio (if using)
- [ ] Deploy Keycloak + PostgreSQL
- [ ] Configure VPC peering to dev if needed

### Optional

- [ ] **KMS encryption** — Uncomment `encryption_config` in `eks.tf`
- [ ] **Node taints** — Uncomment taint block in `eks.tf` if needed
- [ ] **AWS LB Controller IAM policy** — Download and attach if using Option C
- [ ] **Lambda scheduler** — Replicate the dev EC2/ASG scheduler for QA cost savings
- [ ] **VPC peering to dev** — If QA needs to reach dev resources

## Deployment

```bash
# Init
terraform init

# Plan
terraform plan -out=tfplan

# Review the plan, then apply
terraform apply tfplan

# Get kubeconfig
aws eks update-kubeconfig --name ll-qa-eks-01 --region us-east-1

# Verify
kubectl get nodes
kubectl get pods -n kube-system
```

## Key Lessons from Dev (Already Applied)

1. **Service CIDR in user data** — Launch template user data uses `${var.service_cidr}` dynamically, so it always matches the cluster config. No more 10.100.0.0/16 vs 172.20.0.0/16 mismatch.
2. **VPC endpoints from Day 1** — STS, EC2, ECR, S3, Logs endpoints are all created upfront.
3. **EBS CSI with IRSA** — The addon is configured with `service_account_role_arn` so the IAM role is attached automatically.
4. **Security group for VPC endpoints** — Allows HTTPS (443) from VPC CIDR.
5. **gp3-encrypted as default StorageClass** — 20% cheaper than gp2 with better baseline performance.
6. **IMDSv2 required** — Launch template enforces IMDSv2 with hop limit 2 (needed for IRSA).
