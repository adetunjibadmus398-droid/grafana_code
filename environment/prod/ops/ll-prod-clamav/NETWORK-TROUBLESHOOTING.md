# ClamAV Network Connectivity Troubleshooting

## ⚠️ Issue: Virus Definition Download Timeout

**Error:**
```
ERROR: Download failed (28) ERROR:  Message: Timeout was reached
ERROR: Can't download daily.cvd from https://database.clamav.net/daily.cvd
```

**Root Cause:** Instance cannot reach `database.clamav.net` (port 443)

---

## ✅ Quick Fix - Script Updated

The SSM installation script has been updated to:
- ✅ Continue even if initial update fails
- ✅ Retry every 6 hours via cron
- ✅ Work once network is fixed

**Just update terraform and redeploy:**
```bash
terraform apply
```

---

## 🔍 Diagnose Network Issue

### On the Instance

```bash
# SSH to instance
ssh ec2-user@INSTANCE_IP

# Test connectivity to ClamAV servers
curl -I https://database.clamav.net --connect-timeout 10

# If timeout, check routes
ip route

# Check DNS
nslookup database.clamav.net

# Try manual update
sudo freshclam
```

---

## 🛠️ Fix Network Connectivity

### Option 1: Add NAT Gateway (Recommended for Private Subnets)

**If instance is in private subnet:**

1. **Create NAT Gateway:**
```bash
# Get your public subnet ID
PUBLIC_SUBNET=$(aws ec2 describe-subnets \
  --filters "Name=tag:Type,Values=public" \
  --query 'Subnets[0].SubnetId' \
  --output text)

# Allocate Elastic IP
EIP_ALLOC=$(aws ec2 allocate-address --domain vpc --query 'AllocationId' --output text)

# Create NAT Gateway
NAT_GW=$(aws ec2 create-nat-gateway \
  --subnet-id $PUBLIC_SUBNET \
  --allocation-id $EIP_ALLOC \
  --query 'NatGateway.NatGatewayId' \
  --output text)

echo "NAT Gateway ID: $NAT_GW"
# Wait 2-3 minutes for NAT Gateway to become available
```

2. **Update Route Table:**
```bash
# Get private route table
ROUTE_TABLE=$(aws ec2 describe-route-tables \
  --filters "Name=tag:Type,Values=private" \
  --query 'RouteTables[0].RouteTableId' \
  --output text)

# Add route to NAT Gateway
aws ec2 create-route \
  --route-table-id $ROUTE_TABLE \
  --destination-cidr-block 0.0.0.0/0 \
  --nat-gateway-id $NAT_GW
```

---

### Option 2: Check Security Group

```bash
# Get instance security group
INSTANCE_ID=i-xxxxxxxxx
SG_ID=$(aws ec2 describe-instances \
  --instance-ids $INSTANCE_ID \
  --query 'Reservations[0].Instances[0].SecurityGroups[0].GroupId' \
  --output text)

# Check outbound rules
aws ec2 describe-security-groups \
  --group-ids $SG_ID \
  --query 'SecurityGroups[0].IpPermissionsEgress'

# Add HTTPS outbound if missing
aws ec2 authorize-security-group-egress \
  --group-id $SG_ID \
  --protocol tcp \
  --port 443 \
  --cidr 0.0.0.0/0
```

---

### Option 3: Check Network ACL

```bash
# Get subnet NACL
SUBNET_ID=$(aws ec2 describe-instances \
  --instance-ids $INSTANCE_ID \
  --query 'Reservations[0].Instances[0].SubnetId' \
  --output text)

NACL_ID=$(aws ec2 describe-network-acls \
  --filters "Name=association.subnet-id,Values=$SUBNET_ID" \
  --query 'NetworkAcls[0].NetworkAclId' \
  --output text)

# Check NACL rules
aws ec2 describe-network-acls \
  --network-acl-ids $NACL_ID

# Ensure outbound HTTPS (port 443) is allowed
```

---

### Option 4: Use VPC Endpoint (Alternative to NAT)

**Create S3 VPC Endpoint (for ClamAV mirrors via S3):**

```bash
# Get VPC ID
VPC_ID=$(aws ec2 describe-vpcs \
  --filters "Name=tag:Name,Values=*prod*" \
  --query 'Vpcs[0].VpcId' \
  --output text)

# Get route table IDs
ROUTE_TABLES=$(aws ec2 describe-route-tables \
  --filters "Name=vpc-id,Values=$VPC_ID" \
  --query 'RouteTables[*].RouteTableId' \
  --output text)

# Create S3 VPC endpoint
aws ec2 create-vpc-endpoint \
  --vpc-id $VPC_ID \
  --service-name com.amazonaws.us-east-1.s3 \
  --route-table-ids $ROUTE_TABLES
```

**Note:** This only helps if ClamAV uses S3-backed mirrors, not direct downloads.

---

## ✅ Verify Fix

### Test from Instance

```bash
# SSH to instance
ssh ec2-user@INSTANCE_IP

# Test connectivity
curl -I https://database.clamav.net

# Should see: HTTP/2 200

# Update virus definitions
sudo freshclam

# Should download successfully

# Check definitions
ls -lh /var/lib/clamav/
# Should see: daily.cvd, main.cvd, bytecode.cvd

# Start ClamAV service
sudo systemctl start clamd@scan
sudo systemctl status clamd@scan

# Should show: Active: active (running)
```

---

## 🔄 After Fix - Trigger Update

Once network is fixed, virus definitions will auto-update via cron (every 6 hours).

**To update immediately:**

```bash
# SSH to instance
ssh ec2-user@INSTANCE_IP

# Update now
sudo freshclam

# Start service
sudo systemctl start clamd@scan

# Verify
sudo systemctl status clamd@scan
```

---

## 📊 Common Scenarios

### Scenario 1: Public Subnet, No Internet Access

**Problem:** Instance in public subnet but no route to Internet Gateway

**Fix:**
```bash
# Get IGW
IGW_ID=$(aws ec2 describe-internet-gateways \
  --filters "Name=attachment.vpc-id,Values=$VPC_ID" \
  --query 'InternetGateways[0].InternetGatewayId' \
  --output text)

# Add route
aws ec2 create-route \
  --route-table-id $ROUTE_TABLE \
  --destination-cidr-block 0.0.0.0/0 \
  --gateway-id $IGW_ID
```

---

### Scenario 2: Private Subnet, No NAT

**Problem:** Instance in private subnet without NAT Gateway

**Fix:** Create NAT Gateway (see Option 1 above)

**Cost:** ~$32/month per NAT Gateway

---

### Scenario 3: Security Group Blocking

**Problem:** Default security group blocks all outbound

**Fix:** Add HTTPS outbound rule (see Option 2 above)

---

### Scenario 4: Network ACL Blocking

**Problem:** NACL denies outbound HTTPS

**Fix:**
```bash
# Add NACL rule (rule number must be unique)
aws ec2 create-network-acl-entry \
  --network-acl-id $NACL_ID \
  --rule-number 100 \
  --protocol tcp \
  --port-range From=443,To=443 \
  --egress \
  --cidr-block 0.0.0.0/0 \
  --rule-action allow
```

---

## 💡 Best Practices

1. **Always provide internet access for updates**
   - NAT Gateway for private subnets
   - Internet Gateway for public subnets

2. **Use automation**
   - Virus definitions update every 6 hours via cron
   - No manual intervention needed

3. **Monitor**
   - Check `/var/log/clamav/freshclam.log` for update status
   - Alert if definitions become outdated

4. **Test connectivity during deployment**
   ```bash
   curl -I https://database.clamav.net
   ```

---

## 🚀 Updated Files

Replace these files with the fixed versions:
- `ssm-clamav-document-amazonlinux.tf`
- `ssm-clamav-document-oracle.tf`

**Changes:**
- ✅ `freshclam || true` - doesn't fail on timeout
- ✅ `systemctl start || true` - continues even if service fails
- ✅ Cron will retry updates every 6 hours

---

## ✅ Summary

**Problem:** Network connectivity to `database.clamav.net`

**Immediate Fix:** Updated scripts to not fail on timeout

**Permanent Fix:** Add NAT Gateway or Internet Gateway

**Auto-Retry:** Cron updates every 6 hours

**Verification:**
```bash
sudo freshclam && sudo systemctl status clamd@scan
```

---

**Once network is fixed, everything works automatically!** 🎉
