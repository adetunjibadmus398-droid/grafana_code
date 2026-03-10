# Autheo Web — Disaster Recovery Setup Guide
## us-west-2 Standby Instance (Stopped)

**Purpose:** Create a low-cost DR instance in us-west-2 that can be activated in 2 minutes if us-east-1 region fails  
**Cost:** ~$3/month (EBS storage only while stopped)  
**Activation Time:** ~2 minutes  
**Status:** Temporary solution until Docker migration  
**Date:** February 5, 2026

---

## Overview

### Cost Comparison: Public vs Private Subnet

| Setup Type | Monthly Cost | Components |
|------------|--------------|------------|
| **Public Subnet (Our Setup)** ✅ | **$3** | EBS ($2.50) + AMI ($0.50) + Internet Gateway ($0) |
| Private Subnet + NAT | $35 | EBS ($2.50) + AMI ($0.50) + **NAT Gateway ($32)** |

**We save $32/month** by using a public subnet with Internet Gateway instead of NAT Gateway!

---

This guide creates a disaster recovery instance in us-west-2 (Oregon) that stays **stopped** (not running) to minimize costs. The instance is pre-configured and ready to start immediately if the primary us-east-1 region fails.

**What you'll create:**
- AMI snapshot of production instance
- Copy of AMI in us-west-2
- Fully configured EC2 instance (stopped)
- Elastic IP (persistent)
- Documentation for emergency activation

**Monthly cost breakdown:**
- EBS volume (30GB gp3): ~$2.50
- Elastic IP (while instance stopped): $0.00
- AMI snapshot storage: ~$0.50
- **NAT Gateway: $0.00 (NOT NEEDED!)** ✅
- **Total: ~$3/month**

### Why No NAT Gateway?

The DR instance uses a **public subnet** with **direct internet access** via an **Internet Gateway** (free). NAT Gateway is only needed for instances in *private* subnets and costs **$32/month** even when the instance is stopped.

**Cost savings:** $32/month by using public subnet + Internet Gateway instead of private subnet + NAT Gateway.

---

## Setup Methods

**Two options to create DR infrastructure:**

### Option 1: Terraform (Recommended)
- ✅ Infrastructure as Code
- ✅ Repeatable and version controlled
- ✅ Follows naming/tagging conventions
- ✅ Easier to maintain and update
- ⏱️ Time: 5 minutes setup + 20 minutes automated deployment

👉 **See `terraform/` directory for complete Terraform configuration**

### Option 2: Manual CLI
- ✅ Step-by-step control
- ✅ Good for learning AWS
- ⏱️ Time: 45-60 minutes manual work

👉 **Continue reading this guide for manual CLI steps**

---

## Quick Start (Terraform)

If you want to use Terraform (recommended), follow these steps:

```powershell
# 1. Navigate to terraform directory
cd terraform/

# 2. Copy example variables
cp terraform.tfvars.example terraform.tfvars

# 3. Review and edit variables (defaults should work)
# Edit terraform.tfvars if needed

# 4. Initialize Terraform
terraform init

# 5. Review the plan
terraform plan

# 6. Apply configuration (creates everything)
terraform apply

# 7. Save outputs for emergency use
terraform output > dr-config.txt
```

**That's it!** Terraform will:
- Create AMI from production
- Copy to us-west-2
- Create VPC, subnet, Internet Gateway (no NAT!)
- Launch and configure instance
- Stop the instance
- Output all resource IDs

**Skip to "Part 5: Emergency Activation Procedure"** if using Terraform.

---

## Manual CLI Setup

If you prefer manual control, continue with the steps below.

## Prerequisites

- AWS CLI configured with appropriate permissions
- Access to production instance (i-04ce1b112cd1f27d9)
- At least one recent successful deployment
- 30-60 minutes for initial setup

---

## Part 1: Create and Copy AMI (20 minutes)

### Step 1.1: Create AMI from Production Instance

```powershell
# Create AMI from production instance in us-east-1
# Using --no-reboot to avoid downtime
aws ec2 create-image `
  --instance-id i-04ce1b112cd1f27d9 `
  --name "autheo-web-dr-$(Get-Date -Format yyyyMMdd-HHmmss)" `
  --description "DR template for autheo.com - created $(Get-Date)" `
  --no-reboot `
  --region us-east-1
```

**Output:**
```json
{
    "ImageId": "ami-0abc123def456789"
}
```

**Save this AMI ID** — you'll need it in the next step.

**Wait for AMI to be available** (~5-10 minutes):

```powershell
# Check AMI status
aws ec2 describe-images `
  --image-ids ami-0abc123def456789 `
  --region us-east-1 `
  --query 'Images[0].State' `
  --output text
```

**Wait for output:** `available`

---

### Step 1.2: Copy AMI to us-west-2

```powershell
# Copy AMI to us-west-2 (Oregon)
aws ec2 copy-image `
  --source-image-id ami-0abc123def456789 `
  --source-region us-east-1 `
  --region us-west-2 `
  --name "autheo-web-dr-$(Get-Date -Format yyyyMMdd-HHmmss)" `
  --description "DR template for autheo.com in us-west-2"
```

**Output:**
```json
{
    "ImageId": "ami-0xyz987uvw654321"
}
```

**Save this us-west-2 AMI ID.**

**Wait for copy to complete** (~10-15 minutes):

```powershell
# Check copy status
aws ec2 describe-images `
  --image-ids ami-0xyz987uvw654321 `
  --region us-west-2 `
  --query 'Images[0].State' `
  --output text
```

**Wait for output:** `available`

---

## Part 2: Prepare us-west-2 Infrastructure (10 minutes)

### Step 2.1: Create VPC (if needed)

**Check if you have a VPC in us-west-2:**

```powershell
aws ec2 describe-vpcs --region us-west-2
```

**If you don't have one, create it:**

```powershell
# Create VPC
aws ec2 create-vpc `
  --cidr-block 10.20.0.0/16 `
  --tag-specifications 'ResourceType=vpc,Tags=[{Key=Name,Value=autheo-dr-vpc}]' `
  --region us-west-2
```

**Output:**
```json
{
    "Vpc": {
        "VpcId": "vpc-0dr123456789"
    }
}
```

**Save VPC ID.**

---

### Step 2.2: Create Public Subnet

```powershell
# Create public subnet in us-west-2a
aws ec2 create-subnet `
  --vpc-id vpc-0dr123456789 `
  --cidr-block 10.20.1.0/24 `
  --availability-zone us-west-2a `
  --tag-specifications 'ResourceType=subnet,Tags=[{Key=Name,Value=autheo-dr-subnet-public}]' `
  --region us-west-2
```

**Output:**
```json
{
    "Subnet": {
        "SubnetId": "subnet-0abc123xyz"
    }
}
```

**Save Subnet ID.**

---

### Step 2.3: Create Internet Gateway

```powershell
# Create Internet Gateway
aws ec2 create-internet-gateway `
  --tag-specifications 'ResourceType=internet-gateway,Tags=[{Key=Name,Value=autheo-dr-igw}]' `
  --region us-west-2
```

**Output:**
```json
{
    "InternetGateway": {
        "InternetGatewayId": "igw-0def456uvw"
    }
}
```

**Attach to VPC:**

```powershell
aws ec2 attach-internet-gateway `
  --internet-gateway-id igw-0def456uvw `
  --vpc-id vpc-0dr123456789 `
  --region us-west-2
```

---

### Step 2.4: Create Route Table

```powershell
# Get main route table ID
$ROUTE_TABLE = aws ec2 describe-route-tables `
  --filters "Name=vpc-id,Values=vpc-0dr123456789" `
  --region us-west-2 `
  --query 'RouteTables[0].RouteTableId' `
  --output text

# Add route to Internet Gateway
aws ec2 create-route `
  --route-table-id $ROUTE_TABLE `
  --destination-cidr-block 0.0.0.0/0 `
  --gateway-id igw-0def456uvw `
  --region us-west-2

# Associate route table with subnet
aws ec2 associate-route-table `
  --route-table-id $ROUTE_TABLE `
  --subnet-id subnet-0abc123xyz `
  --region us-west-2
```

---

### Step 2.5: Create Security Group

```powershell
# Create security group
aws ec2 create-security-group `
  --group-name autheo-dr-sg `
  --description "Security group for Autheo DR instance" `
  --vpc-id vpc-0dr123456789 `
  --region us-west-2
```

**Output:**
```json
{
    "GroupId": "sg-0dr987654321"
}
```

**Add rules:**

```powershell
# Allow HTTP from anywhere
aws ec2 authorize-security-group-ingress `
  --group-id sg-0dr987654321 `
  --protocol tcp `
  --port 80 `
  --cidr 0.0.0.0/0 `
  --region us-west-2

# Allow HTTPS from anywhere
aws ec2 authorize-security-group-ingress `
  --group-id sg-0dr987654321 `
  --protocol tcp `
  --port 443 `
  --cidr 0.0.0.0/0 `
  --region us-west-2

# Allow SSH from your IP (optional, for troubleshooting)
aws ec2 authorize-security-group-ingress `
  --group-id sg-0dr987654321 `
  --protocol tcp `
  --port 22 `
  --cidr YOUR_IP/32 `
  --region us-west-2
```

---

## Part 3: Launch and Configure DR Instance (15 minutes)

### Step 3.1: Launch Instance from AMI

```powershell
# Launch instance in us-west-2
aws ec2 run-instances `
  --image-id ami-0xyz987uvw654321 `
  --instance-type t3.medium `
  --subnet-id subnet-0abc123xyz `
  --security-group-ids sg-0dr987654321 `
  --tag-specifications 'ResourceType=instance,Tags=[{Key=Name,Value=autheo-dr-west-2}]' `
  --region us-west-2
```

**Output:**
```json
{
    "Instances": [
        {
            "InstanceId": "i-0dr111222333444"
        }
    ]
}
```

**Save DR Instance ID.**

**Wait for instance to start:**

```powershell
aws ec2 wait instance-running --instance-ids i-0dr111222333444 --region us-west-2
```

---

### Step 3.2: Allocate Elastic IP

```powershell
# Allocate Elastic IP
aws ec2 allocate-address --region us-west-2
```

**Output:**
```json
{
    "PublicIp": "54.201.123.45",
    "AllocationId": "eipalloc-0abc123xyz"
}
```

**Save Elastic IP and Allocation ID.**

**Associate with instance:**

```powershell
aws ec2 associate-address `
  --instance-id i-0dr111222333444 `
  --allocation-id eipalloc-0abc123xyz `
  --region us-west-2
```

---

### Step 3.3: Enable Auto-Assign Public IP for Subnet

```powershell
aws ec2 modify-subnet-attribute `
  --subnet-id subnet-0abc123xyz `
  --map-public-ip-on-launch `
  --region us-west-2
```

---

### Step 3.4: Test the Instance

**Connect via SSM:**

```powershell
aws ssm start-session --target i-0dr111222333444 --region us-west-2
```

**Inside session:**

```bash
# Check application status
sudo -u nginx /usr/share/nginx/html/restart_app.sh status

# If not running, start it
sudo -u nginx /usr/share/nginx/html/restart_app.sh start

# Check logs
tail -50 /var/log/autheo/out.log

# Test locally
curl http://localhost:80
```

**Test from outside:**

```powershell
# Test HTTP
curl http://54.201.123.45

# Test with Host header
curl -H "Host: autheo.com" http://54.201.123.45
```

**Expected:** Application should respond with 200 OK

---

### Step 3.5: Stop the Instance

**Once verified working:**

```powershell
# Stop instance (keeps EBS and EIP)
aws ec2 stop-instances --instance-ids i-0dr111222333444 --region us-west-2

# Wait for it to stop
aws ec2 wait instance-stopped --instance-ids i-0dr111222333444 --region us-west-2
```

**Verify stopped:**

```powershell
aws ec2 describe-instances `
  --instance-ids i-0dr111222333444 `
  --region us-west-2 `
  --query 'Reservations[0].Instances[0].State.Name' `
  --output text
```

**Output:** `stopped`

---

## Part 4: Document Configuration (Save This Info)

Create a file named `autheo-dr-config.txt` with these values:

```
=== Autheo DR Configuration (us-west-2) ===

DR Instance ID: i-0dr111222333444
Elastic IP: 54.201.123.45
EIP Allocation ID: eipalloc-0abc123xyz
AMI ID (us-west-2): ami-0xyz987uvw654321
AMI ID (us-east-1): ami-0abc123def456789
VPC ID: vpc-0dr123456789
Subnet ID: subnet-0abc123xyz
Security Group ID: sg-0dr987654321
Region: us-west-2

Monthly Cost: ~$3 (stopped)
Activation Time: ~2 minutes

Created: [DATE]
Last Tested: [DATE]
```

---

## Part 5: Emergency Activation Procedure

### When to Activate

Activate the DR instance if:
- Entire us-east-1 region is down
- Both production instances unreachable for >10 minutes
- AWS Service Health Dashboard shows us-east-1 outage
- Global Accelerator health check failing for us-east-1

### Activation Steps (2 minutes)

**Step 1: Start the DR Instance**

```powershell
# Start instance
aws ec2 start-instances --instance-ids i-0dr111222333444 --region us-west-2

# Wait for it to boot (~90 seconds)
aws ec2 wait instance-running --instance-ids i-0dr111222333444 --region us-west-2
```

**Step 2: Verify Application is Running**

```powershell
# Connect via SSM
aws ssm start-session --target i-0dr111222333444 --region us-west-2

# Inside session:
sudo -u nginx /usr/share/nginx/html/restart_app.sh status

# If not running:
sudo -u nginx /usr/share/nginx/html/restart_app.sh start
```

**Step 3: Test the Instance**

```powershell
# Test from your machine
curl -I http://54.201.123.45

# Test with Host header
curl -I -H "Host: autheo.com" http://54.201.123.45
```

**Expected:** 200 OK

**Step 4: Update DNS (Choose ONE method)**

**Option A: Update DigitalOcean DNS (Fastest - 5 minutes)**

1. Go to **DigitalOcean → Networking → Domains → autheo.com**
2. Find both A records for `autheo.com`
3. Update them to point to DR Elastic IP: `54.201.123.45`
4. TTL is 300, so propagation takes ~5 minutes

**Option B: Update Global Accelerator Endpoint**

```powershell
# Create temporary ALB in us-west-2 (if needed for GA)
# Or create a Network Load Balancer pointing to DR instance
# Then update Global Accelerator endpoint group
```

**Step 5: Verify Site is Live**

```powershell
# Wait 5 minutes for DNS propagation
Start-Sleep -Seconds 300

# Test DNS
nslookup autheo.com 8.8.8.8

# Test site
Invoke-WebRequest -Uri https://autheo.com -Method Head
```

**Site should now be serving from us-west-2!**

---

## Recovery (When us-east-1 is Back)

### Step 1: Verify us-east-1 Production is Healthy

```powershell
# Check production instances
aws ec2 describe-instances `
  --instance-ids i-04ce1b112cd1f27d9 i-062f0c60bd182692c `
  --region us-east-1 `
  --query 'Reservations[].Instances[].[InstanceId,State.Name]' `
  --output table

# Check ALB target health
aws elbv2 describe-target-health `
  --target-group-arn arn:aws:elasticloadbalancing:us-east-1:134857759015:targetgroup/ll-prod-autheo-web-tg/7ce6adf2fe6bc2f1 `
  --query 'TargetHealthDescriptions[*].[Target.Id,TargetHealth.State]' `
  --output table
```

**Expected:** Both instances `running`, both targets `healthy`

### Step 2: Switch Traffic Back to us-east-1

**If you updated DNS:**

1. Go to **DigitalOcean → Networking → Domains → autheo.com**
2. Update A records back to Global Accelerator IPs:
   - `166.117.86.10`
   - `166.117.206.102`
3. Wait 5 minutes for propagation

**If you updated Global Accelerator:**

```powershell
# Switch endpoint group back to us-east-1 ALB
aws globalaccelerator update-endpoint-group `
  --endpoint-group-arn arn:aws:globalaccelerator::134857759015:accelerator/d9e6bde4-ad5f-4b4e-84fe-b5e67275fcbd/listener/dac1c005/endpoint-group/eb01b14b4002 `
  --endpoint-configurations EndpointId=arn:aws:elasticloadbalancing:us-east-1:134857759015:loadbalancer/app/ll-prod-autheo-web-alb/ee6bd88a13ff8e26,Weight=100 `
  --region us-west-2
```

### Step 3: Stop DR Instance

```powershell
# Stop DR instance to save costs
aws ec2 stop-instances --instance-ids i-0dr111222333444 --region us-west-2
```

### Step 4: Verify Production is Serving

```powershell
# Test site
Invoke-WebRequest -Uri https://autheo.com -Method Head

# Check Global Accelerator endpoint health
aws globalaccelerator describe-endpoint-group `
  --endpoint-group-arn arn:aws:globalaccelerator::134857759015:accelerator/d9e6bde4-ad5f-4b4e-84fe-b5e67275fcbd/listener/dac1c005/endpoint-group/eb01b14b4002 `
  --region us-west-2 `
  --query 'EndpointGroup.EndpointDescriptions[*].[EndpointId,HealthState]' `
  --output table
```

---

## Maintenance

### Monthly Tasks

**Update DR AMI** (recommended monthly or after major changes):

```powershell
# 1. Create new AMI from production
aws ec2 create-image `
  --instance-id i-04ce1b112cd1f27d9 `
  --name "autheo-web-dr-$(Get-Date -Format yyyyMMdd-HHmmss)" `
  --no-reboot `
  --region us-east-1

# 2. Copy to us-west-2
aws ec2 copy-image `
  --source-image-id ami-NEW123 `
  --source-region us-east-1 `
  --region us-west-2 `
  --name "autheo-web-dr-$(Get-Date -Format yyyyMMdd-HHmmss)"

# 3. Update DR instance to use new AMI
# (Requires stopping, modifying, and starting instance)
```

**Test DR activation** (quarterly):

1. Start DR instance
2. Verify application works
3. Stop instance
4. Document test date

### Cost Monitoring

```powershell
# Check monthly costs for us-west-2
aws ce get-cost-and-usage `
  --time-period Start=2026-02-01,End=2026-03-01 `
  --granularity MONTHLY `
  --metrics BlendedCost `
  --filter file://filter.json

# filter.json:
# {
#   "Dimensions": {
#     "Key": "REGION",
#     "Values": ["us-west-2"]
#   }
# }
```

**Expected cost:** ~$3/month

---

## Troubleshooting

### Issue: Instance won't start

```powershell
# Check instance status
aws ec2 describe-instance-status `
  --instance-ids i-0dr111222333444 `
  --region us-west-2

# Check system logs
aws ec2 get-console-output `
  --instance-id i-0dr111222333444 `
  --region us-west-2
```

### Issue: Application not responding after start

```powershell
# Connect via SSM
aws ssm start-session --target i-0dr111222333444 --region us-west-2

# Check application
sudo -u nginx /usr/share/nginx/html/restart_app.sh status

# Check logs
tail -100 /var/log/autheo/out.log

# Restart application
sudo -u nginx /usr/share/nginx/html/restart_app.sh restart
```

### Issue: Elastic IP not attached

```powershell
# Re-associate Elastic IP
aws ec2 associate-address `
  --instance-id i-0dr111222333444 `
  --allocation-id eipalloc-0abc123xyz `
  --region us-west-2
```

### Issue: DNS not updating

- DigitalOcean DNS TTL is 300 seconds (5 minutes)
- Wait at least 5 minutes after making changes
- Test with Google DNS to bypass local cache:
  ```powershell
  nslookup autheo.com 8.8.8.8
  ```
- Clear local DNS cache:
  - **Windows:** `ipconfig /flushdns`
  - **Mac:** `sudo dscacheutil -flushcache; sudo killall -HUP mDNSResponder`
  - **Linux:** `sudo systemd-resolve --flush-caches`

---

## Cleanup (When Moving to Docker)

When you're ready to decommission this DR setup:

```powershell
# 1. Release Elastic IP
aws ec2 release-address --allocation-id eipalloc-0abc123xyz --region us-west-2

# 2. Terminate instance
aws ec2 terminate-instances --instance-ids i-0dr111222333444 --region us-west-2

# 3. Delete AMI (optional - keep for reference)
aws ec2 deregister-image --image-id ami-0xyz987uvw654321 --region us-west-2

# 4. Delete snapshot
aws ec2 describe-snapshots --owner-ids self --region us-west-2
aws ec2 delete-snapshot --snapshot-id snap-xxxxx --region us-west-2

# 5. Delete security group
aws ec2 delete-security-group --group-id sg-0dr987654321 --region us-west-2

# 6. Delete VPC infrastructure (if created specifically for this)
# Delete in order: instance → subnet → route table → IGW → VPC
```

---

## Summary

**Setup completed:**
- ✅ DR AMI created in us-west-2
- ✅ EC2 instance pre-configured and stopped
- ✅ Elastic IP allocated and attached
- ✅ VPC infrastructure in place
- ✅ Emergency activation procedure documented

**Costs:**
- Monthly: ~$3 (stopped instance storage)
- Active: ~$30/month (if running full-time)

**Activation time:** ~2 minutes

**Status:** Ready for emergency activation

---

**Document Version:** 1.0  
**Last Updated:** February 5, 2026  
**Next Review:** Monthly or after major production changes
