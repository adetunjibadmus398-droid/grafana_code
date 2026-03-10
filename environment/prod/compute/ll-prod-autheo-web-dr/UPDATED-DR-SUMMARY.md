# Autheo DR Setup - Updated with Terraform & NAT Gateway Clarification

## What's Changed

✅ **Added Terraform configuration** (recommended method)  
✅ **Clarified NO NAT Gateway needed** (saves $32/month)  
✅ **Updated cost breakdown** to show $0 for NAT Gateway  
✅ **Added cost comparison table** (Public vs Private subnet)  
✅ **Follows your naming convention**: `ll-{env}-{project}-{resource}`  
✅ **Includes all standard tags**: Project, Environment, ManagedBy, CostCenter, Owner, etc.

---

## Cost Summary

### Current Setup (Public Subnet + Internet Gateway)
```
Monthly Cost (Instance Stopped): ~$3
├── EBS Volume (30GB gp3): $2.50
├── AMI Snapshot: $0.50
├── Elastic IP (stopped): $0.00
├── Internet Gateway: $0.00 ✅ FREE
└── NAT Gateway: $0.00 ✅ NOT NEEDED

Total: $3/month
```

### Alternative (Private Subnet + NAT Gateway)
```
Monthly Cost (Instance Stopped): ~$35
├── EBS Volume (30GB gp3): $2.50
├── AMI Snapshot: $0.50
├── Elastic IP (stopped): $0.00
├── Internet Gateway: $0.00
└── NAT Gateway: $32.00 ❌ EXPENSIVE (even when stopped!)

Total: $35/month
```

**Savings: $32/month by using public subnet!**

---

## Files Provided

### 1. Updated DR Setup Guide
**File:** `Autheo-DR-Setup-Guide.md`

**Changes:**
- Added Terraform quick start section
- Added NAT Gateway explanation
- Added cost comparison table
- Two setup methods: Terraform (recommended) or Manual CLI

### 2. Terraform Configuration
**Directory:** `terraform/`

**Files:**
- `main.tf` - Complete infrastructure definition
- `versions.tf` - Terraform version requirements
- `terraform.tfvars.example` - Example variables (copy to terraform.tfvars)
- `README.md` - Terraform-specific documentation
- `.gitignore` - Excludes sensitive files from git

**What Terraform creates:**
- VPC (10.20.0.0/16) in us-west-2
- Public subnet (no NAT Gateway!)
- Internet Gateway (free)
- Security group (HTTP/HTTPS)
- AMI from production → copied to us-west-2
- EC2 instance (t3.medium, stopped)
- Elastic IP (persistent)

**Naming convention:**
All resources: `ll-dr-autheo-web-{resource-type}`

Examples:
- `ll-dr-autheo-web-vpc`
- `ll-dr-autheo-web-instance`
- `ll-dr-autheo-web-sg`
- `ll-dr-autheo-web-eip`

**Tags on all resources:**
```
Project     = "autheo-web"
Environment = "dr"
ManagedBy   = "terraform"
CostCenter  = "engineering"
Owner       = "devops"
Purpose     = "disaster-recovery"
Region      = "us-west-2"
```

---

## Quick Start (Terraform)

```bash
# 1. Navigate to terraform directory
cd terraform/

# 2. Copy example variables
cp terraform.tfvars.example terraform.tfvars

# 3. (Optional) Edit terraform.tfvars
# Defaults should work fine:
#   source_instance_id = "i-04ce1b112cd1f27d9"
#   environment = "dr"
#   project = "autheo-web"

# 4. Initialize Terraform
terraform init

# 5. Review what will be created
terraform plan

# 6. Create DR infrastructure (takes ~20 minutes)
terraform apply

# 7. Save outputs for emergency use
terraform output > dr-config.txt
```

**Done!** You now have a DR instance stopped in us-west-2.

---

## Emergency Activation

### Using Terraform Outputs

```bash
# Get all info
terraform output

# Start instance
terraform output -raw activation_command | bash

# Get Elastic IP for DNS update
terraform output dr_elastic_ip
```

### Manual Commands

```bash
# From terraform output
INSTANCE_ID=$(terraform output -raw dr_instance_id)
ELASTIC_IP=$(terraform output -raw dr_elastic_ip)

# Start instance
aws ec2 start-instances --instance-ids $INSTANCE_ID --region us-west-2

# Wait for boot
aws ec2 wait instance-running --instance-ids $INSTANCE_ID --region us-west-2

# Update DNS
echo "Update DigitalOcean A records to: $ELASTIC_IP"
```

---

## Why Public Subnet (No NAT Gateway)?

### Public Subnet + Internet Gateway
**How it works:**
- Instance has Elastic IP attached directly
- Routes to internet via Internet Gateway (free)
- Internet-facing, but only HTTP/HTTPS allowed via security group

**Pros:**
- ✅ Free networking ($0/month)
- ✅ Simple architecture
- ✅ Fast failover (no NAT Gateway dependency)
- ✅ Perfect for temporary DR

**Cons:**
- ⚠️ Instance is internet-facing (but secured by security group)
- ⚠️ Less "secure" than private subnet (but fine for DR)

### Private Subnet + NAT Gateway
**How it works:**
- Instance has no public IP
- Routes to internet through NAT Gateway
- NAT Gateway costs $32/month even when instance is stopped

**Pros:**
- ✅ Instance not directly accessible from internet
- ✅ "More secure" architecture

**Cons:**
- ❌ Costs $32/month even when instance is stopped
- ❌ More complex architecture
- ❌ NAT Gateway is single point of failure
- ❌ Overkill for temporary DR

**Decision: Public subnet** because:
1. Temporary solution (moving to Docker soon)
2. Instance stopped 99% of the time
3. Saves $32/month
4. Simpler and faster failover

---

## Maintenance

### Update AMI (Monthly or After Major Changes)

```bash
# With Terraform (automatic)
terraform apply

# Terraform will:
# 1. Create new AMI from production
# 2. Copy to us-west-2
# 3. Keep existing instance (won't replace it)
```

### Test DR Activation (Quarterly)

```bash
# Start instance
terraform output -raw activation_command | bash

# Test
curl -I http://$(terraform output -raw dr_elastic_ip)

# Stop instance
aws ec2 stop-instances --instance-ids $(terraform output -raw dr_instance_id) --region us-west-2
```

### Check Costs

```bash
# View cost estimate
terraform output monthly_cost_estimate

# Or check AWS Cost Explorer filtered by:
# - Region: us-west-2
# - Tags: Environment=dr, Project=autheo-web
```

---

## Cleanup (When Moving to Docker)

```bash
cd terraform/

# Destroy all DR infrastructure
terraform destroy

# Confirm with: yes
```

This will remove:
- DR instance
- Elastic IP
- Security group
- VPC infrastructure
- AMIs in both regions

---

## Next Steps

### Option 1: Use Terraform (Recommended)
1. `cd terraform/`
2. `cp terraform.tfvars.example terraform.tfvars`
3. `terraform init`
4. `terraform apply`
5. Save outputs: `terraform output > dr-config.txt`

### Option 2: Manual CLI
Follow the step-by-step guide in `Autheo-DR-Setup-Guide.md` starting from "Part 1: Create and Copy AMI"

---

## Questions Answered

**Q: Do we need NAT Gateway?**  
A: No! We use public subnet + Internet Gateway (free). Saves $32/month.

**Q: Is public subnet secure enough?**  
A: Yes, for temporary DR. Security group only allows HTTP/HTTPS. Instance is stopped 99% of the time.

**Q: What's the total monthly cost?**  
A: ~$3/month (EBS + AMI storage) while stopped.

**Q: How long to activate?**  
A: ~2 minutes (start instance + update DNS).

**Q: Will this work with our current setup?**  
A: Yes! Uses same naming convention (ll-dr-autheo-web-*) and standard tags.

**Q: Can we update the AMI easily?**  
A: Yes! Just run `terraform apply` and it creates a new AMI automatically.

**Q: What happens when we move to Docker?**  
A: Run `terraform destroy` to clean up everything.

---

**Document Version:** 2.0  
**Last Updated:** February 5, 2026  
**Changes:** Added Terraform, clarified NAT Gateway not needed, updated costs
