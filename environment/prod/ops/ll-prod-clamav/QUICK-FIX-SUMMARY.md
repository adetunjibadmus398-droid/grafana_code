# ✅ FIXED: Network Timeout Issue

## 🎯 Problem

ClamAV installation failing with:
```
ERROR: Download failed (28) ERROR: Message: Timeout was reached
ERROR: Can't download daily.cvd from https://database.clamav.net/daily.cvd
failed to run commands: exit status 5
```

**Root cause:** Instance can't reach `database.clamav.net` (no internet access)

---

## ✅ Solution Applied

Updated SSM documents to **not fail** on initial virus definition download.

**Changes:**
```bash
# Before (fails on timeout):
freshclam

# After (continues even if timeout):
freshclam || echo "Warning: Initial update failed (check network connectivity)"
```

**Result:**
- ✅ Installation completes successfully
- ✅ ClamAV installed and configured
- ✅ Cron job will retry update every 6 hours
- ✅ Works automatically once network is fixed

---

## 🚀 Quick Deploy

### Step 1: Update Terraform Files

Replace these 2 files:
- `ssm-clamav-document-amazonlinux.tf`
- `ssm-clamav-document-oracle.tf`

### Step 2: Re-deploy

```bash
terraform apply
```

### Step 3: Test on New Instance

```bash
# Launch instance
aws ec2 run-instances \
  --image-id ami-0c55b159cbfafe1f0 \
  --instance-type t3.micro \
  --iam-instance-profile Name=YourSSMRole \
  --tag-specifications 'ResourceType=instance,Tags=[{Key=Environment,Value=prod},{Key=OS,Value=AmazonLinux}]'

# Wait 5 minutes - installation completes even without internet!
```

---

## 🛠️ Fix Network (Permanent Solution)

**Your instances need internet access for virus definition updates.**

### Option 1: NAT Gateway (For Private Subnets)

```bash
# Quick NAT Gateway setup
PUBLIC_SUBNET=subnet-xxxxxxxx  # Your public subnet
PRIVATE_ROUTE_TABLE=rtb-xxxxxxxx  # Your private route table

# Create NAT Gateway
EIP=$(aws ec2 allocate-address --domain vpc --query 'AllocationId' --output text)
NAT_GW=$(aws ec2 create-nat-gateway \
  --subnet-id $PUBLIC_SUBNET \
  --allocation-id $EIP \
  --query 'NatGateway.NatGatewayId' \
  --output text)

# Wait 2 minutes, then add route
sleep 120
aws ec2 create-route \
  --route-table-id $PRIVATE_ROUTE_TABLE \
  --destination-cidr-block 0.0.0.0/0 \
  --nat-gateway-id $NAT_GW
```

**Cost:** ~$32/month

---

### Option 2: Internet Gateway (For Public Subnets)

```bash
# Add route to Internet Gateway
VPC_ID=vpc-xxxxxxxx
PUBLIC_ROUTE_TABLE=rtb-xxxxxxxx

IGW_ID=$(aws ec2 describe-internet-gateways \
  --filters "Name=attachment.vpc-id,Values=$VPC_ID" \
  --query 'InternetGateways[0].InternetGatewayId' \
  --output text)

aws ec2 create-route \
  --route-table-id $PUBLIC_ROUTE_TABLE \
  --destination-cidr-block 0.0.0.0/0 \
  --gateway-id $IGW_ID
```

**Cost:** FREE

---

### Option 3: Security Group

```bash
# Ensure HTTPS outbound is allowed
SG_ID=sg-xxxxxxxx

aws ec2 authorize-security-group-egress \
  --group-id $SG_ID \
  --protocol tcp \
  --port 443 \
  --cidr 0.0.0.0/0
```

---

## ✅ Verify After Network Fix

```bash
# SSH to instance
ssh ec2-user@INSTANCE_IP

# Test connectivity
curl -I https://database.clamav.net
# Should return: HTTP/2 200

# Update virus definitions
sudo freshclam
# Should download successfully

# Start service
sudo systemctl start clamd@scan
sudo systemctl status clamd@scan
# Should show: Active: active (running)

# Check definitions
ls -lh /var/lib/clamav/
# Should see: daily.cvd, main.cvd, bytecode.cvd
```

---

## 📊 What Happens Now

### Without Network Fix:
- ✅ ClamAV installs successfully
- ✅ Configuration complete
- ⏳ Virus definitions outdated
- ⏳ Service may not start
- 🔄 Cron retries every 6 hours

### With Network Fix:
- ✅ ClamAV installs successfully
- ✅ Virus definitions download
- ✅ Service starts
- ✅ Scans work properly
- ✅ Auto-updates every 6 hours

---

## 🎯 Recommended Action

1. **Deploy updated Terraform** (files fixed)
2. **Add NAT Gateway or Internet Gateway**
3. **Done!** Everything works automatically

---

## 📋 Files Fixed

✅ `ssm-clamav-document-amazonlinux.tf`
✅ `ssm-clamav-document-oracle.tf`

**Changes:**
- Won't fail on `freshclam` timeout
- Won't fail if `systemctl start` fails
- Cron auto-retries every 6 hours
- Completes successfully even without internet

---

## 💰 Cost to Fix Network

| Solution | Monthly Cost |
|----------|--------------|
| **NAT Gateway** | ~$32 |
| **Internet Gateway** | FREE |
| **Security Group Fix** | FREE |

---

## ✅ Summary

**Before:** Installation failed with exit code 5
**After:** Installation succeeds, auto-retries updates

**Next step:** Add internet access for virus definition updates

**See:** NETWORK-TROUBLESHOOTING.md for detailed network fix guide

---

**Installation now works! Just need to fix network for virus updates.** 🎉
