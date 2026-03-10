# Autheo Web - Disaster Recovery Infrastructure (Terraform)

Infrastructure-as-Code for Autheo Web DR standby instance in us-west-2.

## Overview

This Terraform configuration creates a **stopped** DR instance in us-west-2 (Oregon) that can be activated in ~2 minutes during a us-east-1 regional outage.

**Monthly Cost:** ~$3 (EBS + AMI storage, **NO NAT Gateway** needed!)

## What This Creates

### In us-east-1 (Source Region):
- ✅ AMI snapshot from production instance (i-04ce1b112cd1f27d9)

### In us-west-2 (DR Region):
- ✅ VPC (10.20.0.0/16)
- ✅ Public subnet (10.20.1.0/24)
- ✅ Internet Gateway (**FREE** - no NAT Gateway!)
- ✅ Route table (routes to Internet Gateway)
- ✅ Security group (HTTP/HTTPS from anywhere)
- ✅ AMI copy (from us-east-1)
- ✅ EC2 instance (t3.medium, **stopped**)
- ✅ Elastic IP (persistent, free while stopped)

## Cost Breakdown

| Component | Cost (Stopped) | Cost (Running) |
|-----------|----------------|----------------|
| EBS Volume (30GB gp3) | $2.50/month | $2.50/month |
| AMI Snapshot | $0.50/month | $0.50/month |
| Elastic IP | **$0** | **$0** |
| Internet Gateway | **$0** | **$0** |
| NAT Gateway | **$0** (not needed!) | **$0** |
| EC2 Instance | $0 | ~$30/month |
| **Total** | **~$3/month** | **~$33/month** |

## Why No NAT Gateway?

The DR instance is in a **public subnet** with an **Elastic IP** attached directly. It uses the **Internet Gateway** (free) for internet access.

**NAT Gateway would cost $32/month** and is only needed for instances in *private* subnets. Since this is a temporary DR solution (until Docker migration), we use the simpler, cheaper public subnet approach.

## Prerequisites

1. **Terraform** >= 1.0 installed
2. **AWS CLI** configured with credentials
3. Access to production instance (i-04ce1b112cd1f27d9)
4. Permissions to:
   - Create AMIs in us-east-1
   - Create VPCs, EC2 instances in us-west-2
   - Create/manage EIPs

## Quick Start

### 1. Configure Variables

```bash
# Copy example variables file
cp terraform.tfvars.example terraform.tfvars

# Edit with your values (or keep defaults)
nano terraform.tfvars
```

### 2. Initialize Terraform

```bash
terraform init
```

### 3. Review Plan

```bash
terraform plan
```

**Expected resources:** ~15 resources to create

### 4. Apply Configuration

```bash
terraform apply
```

**Time:** ~20-30 minutes (AMI creation and copy takes most of the time)

### 5. Save Outputs

```bash
terraform output > dr-config.txt
```

Keep this file safe — it contains all resource IDs needed for emergency activation!

## Usage

### Check DR Instance Status

```bash
# Get instance ID from Terraform output
INSTANCE_ID=$(terraform output -raw dr_instance_id)

# Check status
aws ec2 describe-instances --instance-ids $INSTANCE_ID --region us-west-2 --query 'Reservations[0].Instances[0].State.Name' --output text
```

**Expected:** `stopped`

### Emergency Activation (Regional Outage)

**Step 1: Start the instance**

```bash
# Start instance
terraform output -raw activation_command | bash

# Wait for it to boot (~90 seconds)
aws ec2 wait instance-running --instance-ids $(terraform output -raw dr_instance_id) --region us-west-2
```

**Step 2: Verify application**

```bash
# Connect via SSM
aws ssm start-session --target $(terraform output -raw dr_instance_id) --region us-west-2

# Inside session:
sudo -u nginx /usr/share/nginx/html/restart_app.sh status
sudo -u nginx /usr/share/nginx/html/restart_app.sh start  # if not running
```

**Step 3: Update DNS**

```bash
# Get Elastic IP
terraform output dr_elastic_ip

# Update DigitalOcean DNS:
# autheo.com A → [Elastic IP from output]
```

**Step 4: Test**

```bash
# Wait 5 minutes for DNS propagation
sleep 300

# Test site
curl -I https://autheo.com
```

### Recovery (When us-east-1 is Back)

**Step 1: Switch DNS back**

Update DigitalOcean A records to Global Accelerator IPs:
- `166.117.86.10`
- `166.117.206.102`

**Step 2: Stop DR instance**

```bash
aws ec2 stop-instances --instance-ids $(terraform output -raw dr_instance_id) --region us-west-2
```

## Maintenance

### Update DR AMI (Monthly or After Major Changes)

```bash
# Apply Terraform again to create new AMI
terraform apply

# This will:
# 1. Create new AMI from current production instance
# 2. Copy to us-west-2
# 3. Keep existing DR instance (won't replace it)
```

**Note:** The instance has `lifecycle.ignore_changes = [ami]` so it won't be replaced when AMI updates.

### Test DR Activation (Quarterly)

```bash
# Start instance
terraform output -raw activation_command | bash

# Wait for running
aws ec2 wait instance-running --instance-ids $(terraform output -raw dr_instance_id) --region us-west-2

# Test application
curl -I http://$(terraform output -raw dr_elastic_ip)

# Stop instance
aws ec2 stop-instances --instance-ids $(terraform output -raw dr_instance_id) --region us-west-2
```

### View Current Costs

```bash
# View all outputs including cost estimate
terraform output
```

## Troubleshooting

### AMI Creation Taking Too Long

AMI creation from a running instance can take 10-20 minutes depending on instance size. Check status:

```bash
aws ec2 describe-images --image-ids $(terraform output -raw dr_ami_id_east) --region us-east-1 --query 'Images[0].State'
```

### Instance Won't Stop After Creation

The `null_resource.stop_instance` runs a local command. If it fails:

```bash
# Manually stop the instance
aws ec2 stop-instances --instance-ids $(terraform output -raw dr_instance_id) --region us-west-2
```

### Terraform State Issues

If state gets out of sync:

```bash
# Refresh state
terraform refresh

# Or re-import resources
terraform import aws_instance.dr i-xxxxx
```

## Cleanup (When Moving to Docker)

```bash
# Destroy all DR infrastructure
terraform destroy
```

**Confirm destruction** — this will delete:
- DR instance
- Elastic IP
- Security group
- VPC infrastructure
- AMIs (in both regions)

## Files

```
terraform/
├── main.tf                    # Main configuration
├── versions.tf                # Provider versions
├── terraform.tfvars.example   # Example variables
├── terraform.tfvars           # Your variables (create from example)
├── README.md                  # This file
└── .terraform/                # Terraform plugins (gitignored)
```

## Naming Convention

All resources follow the pattern: `ll-{environment}-{project}-{resource}`

Example:
- VPC: `ll-dr-autheo-web-vpc`
- Instance: `ll-dr-autheo-web-instance`
- Security Group: `ll-dr-autheo-web-sg`

## Tags

All resources are tagged with:

| Tag | Value |
|-----|-------|
| Project | autheo-web |
| Environment | dr |
| ManagedBy | terraform |
| CostCenter | engineering |
| Owner | devops |
| Purpose | disaster-recovery |
| Region | us-west-2 |

## State Management (Optional)

To store Terraform state in S3 (recommended for team collaboration):

1. Create S3 bucket:
```bash
aws s3 mb s3://your-terraform-state-bucket --region us-east-1
```

2. Enable versioning:
```bash
aws s3api put-bucket-versioning --bucket your-terraform-state-bucket --versioning-configuration Status=Enabled
```

3. Uncomment backend configuration in `main.tf`:
```hcl
backend "s3" {
  bucket = "your-terraform-state-bucket"
  key    = "autheo-web-dr/terraform.tfstate"
  region = "us-east-1"
}
```

4. Re-initialize:
```bash
terraform init -migrate-state
```

## Support

Questions? Issues?
- Check the main DR Setup Guide (Autheo-DR-Setup-Guide.md)
- Review Terraform output for resource IDs
- Contact DevOps team

---

**Document Version:** 1.0  
**Last Updated:** February 5, 2026  
**Infrastructure:** Managed by Terraform  
**Status:** Production-ready
