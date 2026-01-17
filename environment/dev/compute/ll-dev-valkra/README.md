# Valkra AWS Infrastructure - Development Environment

This Terraform configuration deploys the Valkra application to AWS using ECS on EC2 Spot instances.

## Repository Structure

```
launchlegends-aws-terraform-infra/
├── dev/
│   ├── compute/
│   │   └── ll-dev-valkra/        <- THIS PROJECT
│   ├── iam/
│   ├── network/
│   └── storage/
├── prod/
└── qa/

launchlegends-aws-terraform-modules/   <- SHARED MODULES
├── alb/
├── ec2/
├── s3/
└── security_group/
```

## Architecture Overview

```
┌─────────────────────────────────────────────────────────────────────────────────┐
│  VPC: 10.10.0.0/16 (existing dev-vpc)                                           │
│                                                                                  │
│  ┌────────────────────────────────────────────────────────────────────────────┐ │
│  │  Public Subnets (10.10.100.0/24, 10.10.101.0/24)                           │ │
│  │  ┌─────────────────────────┐    ┌──────────────────┐                       │ │
│  │  │  ALB (Internet-facing)  │    │  NAT Gateway     │                       │ │
│  │  │  app.dev.valkra.autheo.com   │  (for outbound)  │                       │ │
│  │  │  api.dev.valkra.autheo.com   │                  │                       │ │
│  │  └─────────────────────────┘    └──────────────────┘                       │ │
│  └────────────────────────────────────────────────────────────────────────────┘ │
│                                                                                  │
│  ┌────────────────────────────────────────────────────────────────────────────┐ │
│  │  Private Subnets (10.10.1.0/24, 10.10.2.0/24)                              │ │
│  │                                                                             │ │
│  │  ┌─────────────────────────────────────────────────────────────────────┐   │ │
│  │  │  EC2 Spot Instance (t3a.medium) - ECS Cluster                       │   │ │
│  │  │  ┌───────────────┐  ┌───────────────┐  ┌───────────────┐            │   │ │
│  │  │  │ Frontend      │  │ Backend       │  │ Worker        │            │   │ │
│  │  │  │ Next.js:3000  │  │ Rust:3001     │  │ Rust (queue)  │            │   │ │
│  │  │  └───────────────┘  └───────────────┘  └───────────────┘            │   │ │
│  │  └─────────────────────────────────────────────────────────────────────┘   │ │
│  │                                                                             │ │
│  │  ┌───────────────┐  ┌───────────────┐  ┌───────────────┐                   │ │
│  │  │ RDS Postgres  │  │ ElastiCache   │  │ EFS (keys)    │                   │ │
│  │  │ db.t3.micro   │  │ cache.t3.micro│  │               │                   │ │
│  │  └───────────────┘  └───────────────┘  └───────────────┘                   │ │
│  └────────────────────────────────────────────────────────────────────────────┘ │
│                                                                                  │
│  VPC Endpoints: S3, ECR, Logs, Secrets Manager, STS, EC2, SSM                   │
└─────────────────────────────────────────────────────────────────────────────────┘
                                        │
                                        ▼
                         ┌──────────────────────────────┐
                         │  External Services           │
                         │  • MongoDB Atlas M0 (Free)   │
                         │  • OpenAI API                │
                         │  • Anthropic API             │
                         │  • Google API                │
                         └──────────────────────────────┘
```

## Prerequisites

1. AWS CLI configured with appropriate credentials
2. Terraform >= 1.5.0
3. Existing dev VPC (`vpc-04c90232f7a7dacdb`)
4. Domain managed in DigitalOcean (`autheo.com`)

## Quick Start

### 1. Create backend.tf

Create `backend.tf` with your S3 state bucket:

```hcl
terraform {
  backend "s3" {
    bucket         = "ll-terraform-state"
    key            = "valkra/dev/terraform.tfstate"
    region         = "us-east-1"
    encrypt        = true
    dynamodb_table = "terraform-state-lock"
  }
}
```

### 2. Initialize Terraform

```bash
terraform init
```

### 3. Review Plan

```bash
terraform plan
```

### 4. Apply Infrastructure

```bash
terraform apply
```

### 5. Configure DNS in DigitalOcean

After `terraform apply`, check the outputs:

1. **ACM Certificate Validation**: Add the CNAME record shown in `acm_certificate_validation_options`
2. **Application CNAMEs**: 
   - `app.dev.valkra` → `<alb_dns_name>`
   - `api.dev.valkra` → `<alb_dns_name>`

### 6. Configure MongoDB Atlas

1. Create free M0 cluster at https://cloud.mongodb.com
2. Whitelist NAT Gateway IP (shown in `nat_gateway_ip` output)
3. Create database user and get connection string
4. Update secret in AWS Secrets Manager: `/valkra/dev/database/mongodb-uri`

### 7. Update LLM API Keys

Update these secrets in AWS Secrets Manager:
- `/valkra/dev/llm/openai-api-key`
- `/valkra/dev/llm/anthropic-api-key`
- `/valkra/dev/llm/google-api-key`

### 8. Build and Deploy Application

```bash
# Login to ECR
aws ecr get-login-password --region us-east-1 | docker login --username AWS --password-stdin <account>.dkr.ecr.us-east-1.amazonaws.com

# Build and push images
docker build -f _backend.Dockerfile -t <ecr_backend_url>:latest .
docker push <ecr_backend_url>:latest

docker build -f frontend/Dockerfile \
  --build-arg NEXT_PUBLIC_API_URL=https://api.dev.valkra.autheo.com \
  --build-arg NEXT_PUBLIC_DEBUG=true \
  -t <ecr_frontend_url>:latest .
docker push <ecr_frontend_url>:latest

docker build -f _rust-workers.Dockerfile -t <ecr_worker_url>:latest .
docker push <ecr_worker_url>:latest

# Force new deployment
aws ecs update-service --cluster ll-dev-valkra --service ll-dev-valkra-backend --force-new-deployment
aws ecs update-service --cluster ll-dev-valkra --service ll-dev-valkra-frontend --force-new-deployment
aws ecs update-service --cluster ll-dev-valkra --service ll-dev-valkra-worker --force-new-deployment
```

## Module Structure

```
ll-dev-valkra/
├── main.tf                 # Root orchestration (uses shared modules)
├── variables.tf            # Input variables
├── outputs.tf              # Outputs
├── locals.tf               # Local values
├── data.tf                 # Data sources
├── terraform.tfvars        # Environment values
│
├── iam/                    # IAM roles (local)
├── ecr/                    # Container registries (local)
├── efs/                    # Worker keys storage (local)
├── acm/                    # ACM certificate (local)
├── database/               # RDS PostgreSQL, ElastiCache Redis (local)
├── secrets/                # Secrets Manager, SSM Parameters (local)
├── monitoring/             # CloudWatch log groups (local)
├── vpc-endpoints/          # Additional VPC endpoints (local)
└── compute/                # ECS cluster, services, tasks (local)

Shared Modules (../../../../launchlegends-aws-terraform-modules/):
├── security_group/         # Security groups
├── alb/                    # Application Load Balancer
└── s3/                     # S3 bucket
```

## Cost Estimate

| Service | Monthly Cost |
|---------|-------------|
| EC2 Spot (t3a.medium) | ~$8 |
| RDS PostgreSQL | ~$15 |
| ElastiCache Redis | ~$12 |
| MongoDB Atlas M0 | $0 |
| ALB | ~$20 |
| NAT Gateway | ~$35 |
| VPC Endpoints | ~$30 |
| Other (S3, EFS, Logs) | ~$10 |
| **Total** | **~$130/month** |

## Debugging

### SSH into ECS Instance

```bash
# Find instance ID
aws ec2 describe-instances --filters "Name=tag:Name,Values=ll-dev-valkra-ecs-instance" --query 'Reservations[*].Instances[*].InstanceId' --output text

# Connect via SSM
aws ssm start-session --target <instance-id>
```

### ECS Exec into Container

```bash
aws ecs execute-command \
  --cluster ll-dev-valkra \
  --task <task-id> \
  --container backend \
  --interactive \
  --command "/bin/sh"
```

### View Logs

```bash
aws logs tail /ecs/ll-dev-valkra/backend --follow
aws logs tail /ecs/ll-dev-valkra/frontend --follow
aws logs tail /ecs/ll-dev-valkra/worker --follow
```

## Cleanup

```bash
terraform destroy
```

**Note**: Remember to:
1. Delete MongoDB Atlas cluster manually
2. Remove DNS records from DigitalOcean
