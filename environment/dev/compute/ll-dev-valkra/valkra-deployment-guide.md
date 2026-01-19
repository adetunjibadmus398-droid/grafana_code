# Valkra AWS Deployment Guide

## Overview

| Item | Value |
|------|-------|
| Compute | ECS on EC2 Spot (dev/qa), On-Demand (prod) |
| Database | RDS PostgreSQL + ElastiCache Redis + MongoDB Atlas |
| SSL | ACM Certificate (**$0 - FREE**) |
| Est. Cost (Dev) | ~$125/month |

---

## Prerequisites

```powershell
terraform --version; aws --version; docker --version

aws configure

aws sts get-caller-identity
```

### Create Terraform State Backend (one-time)
```powershell
aws s3 mb s3://ll-terraform-state --region us-east-1

aws s3api put-bucket-versioning --bucket ll-terraform-state --versioning-configuration Status=Enabled

aws dynamodb create-table --table-name terraform-state-lock --attribute-definitions AttributeName=LockID,AttributeType=S --key-schema AttributeName=LockID,KeyType=HASH --billing-mode PAY_PER_REQUEST --region us-east-1
```

---

## Step 1: Deploy VPC Endpoints (Terraform)

### 1.1 Check Existing Endpoints
```powershell
$VPC_ID = "vpc-04c90232f7a7dacdb"; aws ec2 describe-vpc-endpoints --filters "Name=vpc-id,Values=$VPC_ID" --query "VpcEndpoints[*].[ServiceName,State]" --output table
```

**Required Endpoints:**
| Endpoint | Status |
|----------|--------|
| com.amazonaws.us-east-1.sts | Existing ✓ |
| com.amazonaws.us-east-1.ec2 | Existing ✓ |
| com.amazonaws.us-east-1.s3 | Existing ✓ |
| com.amazonaws.us-east-1.ssm | Existing ✓ |
| com.amazonaws.us-east-1.ecr.api | **Create** |
| com.amazonaws.us-east-1.ecr.dkr | **Create** |
| com.amazonaws.us-east-1.logs | **Create** |
| com.amazonaws.us-east-1.secretsmanager | **Create** |

### 1.2 Deploy VPC Endpoints via Terraform
```powershell
cd launchlegends-aws-terraform-infra\dev\network\vpc-endpoints

terraform init

terraform plan -out=tfplan

terraform apply tfplan
```

### 1.3 Get VPC Endpoints Security Group ID
```powershell
$VPC_ID = "vpc-04c90232f7a7dacdb"; aws ec2 describe-security-groups --filters "Name=vpc-id,Values=$VPC_ID" "Name=group-name,Values=ll-dev-vpce-sg" --query "SecurityGroups[0].GroupId" --output text
```

### 1.4 Verify Endpoints Available
```powershell
$VPC_ID = "vpc-04c90232f7a7dacdb"; aws ec2 describe-vpc-endpoints --filters "Name=vpc-id,Values=$VPC_ID" --query "VpcEndpoints[*].[ServiceName,State]" --output table
```

---

## Step 2: Deploy Valkra Infrastructure (Terraform)

### 2.1 Navigate to Directory
```powershell
cd launchlegends-aws-terraform-infra\dev\compute\ll-dev-valkra
```

### 2.2 Update terraform.tfvars
Edit `terraform.tfvars` with your values:
```hcl
aws_region = "us-east-1"
vpc_id     = "vpc-04c90232f7a7dacdb"
vpc_cidr   = "10.10.0.0/16"
public_subnet_ids  = ["subnet-04d22f1eac26d66c4", "subnet-0a4297e98bb1bbc4d"]
private_subnet_ids = ["subnet-0af057f25b30097a5", "subnet-09bd3c3e0753dbfbb"]
vpc_endpoints_security_group_id = "sg-xxxxxxxxx"  # From Step 1.3
domain_name = "dev.valkra.autheo.com"
additional_tags = { Team = "platform", CostCenter = "engineering" }
```

### 2.3 Initialize Terraform
```powershell
terraform init
```

### 2.4 Plan Infrastructure
```powershell
terraform plan -out=tfplan
```

**Expected Resources (~45):**
| Category | Resources |
|----------|-----------|
| Security Groups | ll-dev-valkra-alb-sg, ll-dev-valkra-ecs-sg, ll-dev-valkra-rds-sg, ll-dev-valkra-redis-sg, ll-dev-valkra-efs-sg |
| IAM | ll-dev-valkra-ecs-instance-role, ll-dev-valkra-ecs-task-execution-role, ll-dev-valkra-ecs-task-role |
| ECR | ll-dev-valkra/backend, ll-dev-valkra/frontend, ll-dev-valkra/worker |
| Storage | ll-dev-valkra-data (S3), ll-dev-valkra-efs |
| Database | ll-dev-valkra-postgres, ll-dev-valkra-redis |
| ALB | ll-dev-valkra-alb, ll-dev-valkra-frontend-tg, ll-dev-valkra-backend-tg |
| ECS | ll-dev-valkra cluster, services, task definitions |
| Secrets | /valkra/dev/database/*, /valkra/dev/auth/*, /valkra/dev/llm/* |
| Logs | /ecs/ll-dev-valkra/* |

### 2.5 Apply Infrastructure (~15-20 min)
```powershell
terraform apply tfplan
```

### 2.6 Save Outputs
```powershell
terraform output -json | Out-File outputs.json -Encoding UTF8

terraform output alb_dns_name

terraform output dns_instructions
```

---

## Step 3: Configure DNS (DigitalOcean)

### 3.1 Get ACM Validation Records
```powershell
terraform output acm_certificate_validation
```

### 3.2 Create DNS Records in DigitalOcean

| Type | Name | Value |
|------|------|-------|
| CNAME | `_abc123.dev.valkra` | `_xyz789.acm-validations.aws.` |
| CNAME | `app.dev.valkra` | `ll-dev-valkra-alb-xxx.us-east-1.elb.amazonaws.com` |
| CNAME | `api.dev.valkra` | `ll-dev-valkra-alb-xxx.us-east-1.elb.amazonaws.com` |

### 3.3 Check Certificate Status
```powershell
aws acm list-certificates --query "CertificateSummaryList[?DomainName=='dev.valkra.autheo.com'].[DomainName,Status]" --output table
```

### 3.4 Wait for ISSUED Status (5-30 min)
```powershell
do { $status = (aws acm list-certificates --query "CertificateSummaryList[?DomainName=='dev.valkra.autheo.com'].Status" --output text); Write-Host "Status: $status"; Start-Sleep 30 } while ($status -ne "ISSUED")
```

---

## Step 4: Configure MongoDB Atlas

### 4.1 Get NAT Gateway IP
```powershell
aws ec2 describe-nat-gateways --filter "Name=vpc-id,Values=vpc-04c90232f7a7dacdb" --query "NatGateways[0].NatGatewayAddresses[0].PublicIp" --output text
```

### 4.2 Atlas Setup
1. Create M0 cluster at [cloud.mongodb.com](https://cloud.mongodb.com)
2. Network Access → Add NAT IP: `18.235.150.236/32`
3. Database Access → Create user: `valkra_app`
4. Connect → Get connection string

### 4.3 Update MongoDB Secret
```powershell
aws secretsmanager put-secret-value --secret-id /valkra/dev/database/mongodb-uri --secret-string "mongodb+srv://valkra_app:PASSWORD@cluster.mongodb.net/valkra?retryWrites=true&w=majority"
```

---

## Step 5: Configure LLM API Keys

```powershell
aws secretsmanager put-secret-value --secret-id /valkra/dev/llm/openai-api-key --secret-string "sk-proj-xxxxxxxxxxxx"

aws secretsmanager put-secret-value --secret-id /valkra/dev/llm/anthropic-api-key --secret-string "sk-ant-api03-xxxxxxxxxxxx"

aws secretsmanager put-secret-value --secret-id /valkra/dev/llm/google-api-key --secret-string "AIzaSyxxxxxxxxxx"
```

### Verify Secrets
```powershell
aws secretsmanager list-secrets --filters Key=name,Values=/valkra/dev --query "SecretList[*].Name" --output table
```

---

## Step 6: Build and Push Docker Images

### 6.1 Login to ECR
```powershell
$ACCOUNT_ID = (aws sts get-caller-identity --query Account --output text); aws ecr get-login-password --region us-east-1 | docker login --username AWS --password-stdin "$ACCOUNT_ID.dkr.ecr.us-east-1.amazonaws.com"
```

### 6.2 Get Repository URLs
```powershell
terraform output ecr_repository_urls
```

### 6.3 Build and Push Images
```powershell
cd C:\path\to\valkra

$ACCOUNT_ID = (aws sts get-caller-identity --query Account --output text); $ECR = "$ACCOUNT_ID.dkr.ecr.us-east-1.amazonaws.com/ll-dev-valkra"

docker build -t "$ECR/backend:latest" -f _backend.Dockerfile .; docker push "$ECR/backend:latest"

docker build -t "$ECR/frontend:latest" -f frontend/Dockerfile ./frontend; docker push "$ECR/frontend:latest"

docker build -t "$ECR/worker:latest" -f _rust-workers.Dockerfile .; docker push "$ECR/worker:latest"
```

### 6.4 Verify Images
```powershell
aws ecr describe-images --repository-name ll-dev-valkra/backend --query "imageDetails[0].imageTags" --output text

aws ecr describe-images --repository-name ll-dev-valkra/frontend --query "imageDetails[0].imageTags" --output text

aws ecr describe-images --repository-name ll-dev-valkra/worker --query "imageDetails[0].imageTags" --output text
```

---

## Step 7: Deploy ECS Services

### 7.1 Force New Deployment
```powershell
aws ecs update-service --cluster ll-dev-valkra --service ll-dev-valkra-backend --force-new-deployment

aws ecs update-service --cluster ll-dev-valkra --service ll-dev-valkra-frontend --force-new-deployment

aws ecs update-service --cluster ll-dev-valkra --service ll-dev-valkra-worker --force-new-deployment
```

### 7.2 Monitor Deployment
```powershell
do { cls; aws ecs describe-services --cluster ll-dev-valkra --services ll-dev-valkra-backend ll-dev-valkra-frontend ll-dev-valkra-worker --query "services[*].[serviceName,runningCount,desiredCount,deployments[0].rolloutState]" --output table; Start-Sleep 10 } while ($true)
```

### 7.3 Check EC2 Instance
```powershell
aws ec2 describe-instances --filters "Name=tag:Name,Values=ll-dev-valkra-ecs-instance" "Name=instance-state-name,Values=running" --query "Reservations[*].Instances[*].[InstanceId,InstanceType,PrivateIpAddress]" --output table
```

---

## Step 8: Verify Deployment

### 8.1 Test Health Endpoints
```powershell
Invoke-RestMethod -Uri "https://api.dev.valkra.autheo.com/health"

(Invoke-WebRequest -Uri "https://app.dev.valkra.autheo.com/" -UseBasicParsing).StatusCode
```

### 8.2 Check Logs
```powershell
aws logs tail /ecs/ll-dev-valkra/backend --follow

aws logs tail /ecs/ll-dev-valkra/frontend --follow

aws logs tail /ecs/ll-dev-valkra/worker --follow
```

### 8.3 ECS Exec (SSH into container)
```powershell
$TASK = (aws ecs list-tasks --cluster ll-dev-valkra --service-name ll-dev-valkra-backend --query "taskArns[0]" --output text); aws ecs execute-command --cluster ll-dev-valkra --task $TASK --container backend --interactive --command "/bin/sh"
```

---

## Troubleshooting

### Check Stopped Tasks
```powershell
$TASK = (aws ecs list-tasks --cluster ll-dev-valkra --desired-status STOPPED --query "taskArns[0]" --output text); aws ecs describe-tasks --cluster ll-dev-valkra --tasks $TASK --query "tasks[0].stoppedReason" --output text
```

### Check Target Group Health
```powershell
$TG = (aws elbv2 describe-target-groups --names ll-dev-valkra-backend-tg --query "TargetGroups[0].TargetGroupArn" --output text); aws elbv2 describe-target-health --target-group-arn $TG --output table
```

### Check RDS Status
```powershell
aws rds describe-db-instances --db-instance-identifier ll-dev-valkra-postgres --query "DBInstances[0].[DBInstanceStatus,Endpoint.Address]" --output table
```

### Check Redis Status
```powershell
aws elasticache describe-cache-clusters --cache-cluster-id ll-dev-valkra-redis --show-cache-node-info --query "CacheClusters[0].[CacheClusterStatus,CacheNodes[0].Endpoint.Address]" --output table
```

### Check ECS Agent Logs
```powershell
aws logs tail /ecs/ll-dev-valkra/ecs-agent --since 1h
```

---

## Cleanup

```powershell
cd launchlegends-aws-terraform-infra\dev\compute\ll-dev-valkra

terraform destroy
```

---

## Promotion to QA/Prod

```powershell
cd launchlegends-aws-terraform-infra\qa\compute\ll-qa-valkra

# Edit terraform.tfvars with QA VPC/subnets

terraform init; terraform plan -out=tfplan; terraform apply tfplan
```

---

## Quick Reference

| Resource | Name |
|----------|------|
| ECS Cluster | `ll-dev-valkra` |
| ALB | `ll-dev-valkra-alb` |
| RDS | `ll-dev-valkra-postgres` |
| Redis | `ll-dev-valkra-redis` |
| S3 | `ll-dev-valkra-data` |
| Frontend | `https://app.dev.valkra.autheo.com` |
| Backend | `https://api.dev.valkra.autheo.com` |
| Secrets | `/valkra/dev/*` |
| Logs | `/ecs/ll-dev-valkra/*` |

---

## Checklist

```
[ ] Step 1: VPC Endpoints deployed (terraform apply)
[ ] Step 2: Valkra infra deployed (terraform apply) ~15-20 min
[ ] Step 3: DNS records in DigitalOcean (ACM + app + api)
[ ] Step 3: ACM certificate = ISSUED
[ ] Step 4: MongoDB Atlas cluster + NAT IP whitelisted
[ ] Step 4: MongoDB URI secret updated
[ ] Step 5: LLM API key secrets updated
[ ] Step 6: Docker images pushed to ECR
[ ] Step 7: ECS services deployed (runningCount = 1)
[ ] Step 8: Health checks passing
```
