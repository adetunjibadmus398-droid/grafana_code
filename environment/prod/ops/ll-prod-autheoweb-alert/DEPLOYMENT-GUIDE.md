# CloudWatch Monitoring Deployment Guide
## Simple CPU, Memory, and Disk Monitoring for EC2

---

## 🎯 What This Does

Creates CloudWatch alarms for your EC2 instances with email notifications:

**Metrics Monitored:**
- ✅ CPU Utilization (native - works immediately)
- ✅ Memory Utilization (requires CloudWatch agent)
- ✅ Disk Utilization (requires CloudWatch agent)

**Alert Levels:**
- 🟡 **High:** CPU/Memory 80%, Disk 80%
- 🔴 **Critical:** CPU/Memory 95%, Disk 90%

**Notifications:**
- 📧 Email alerts via SNS
- 📊 CloudWatch console dashboards
- ✅ Auto-resolves when metrics return to normal

---

## 📦 What Gets Created

### For Each Instance:
```
6 CloudWatch Alarms:
  - CPU High (80%)
  - CPU Critical (95%)
  - Memory High (80%)
  - Memory Critical (95%)
  - Disk High (80%)
  - Disk Critical (90%)
```

### Supporting Resources:
```
- SNS Topic (for email alerts)
- Email Subscriptions
- CloudWatch Agent (installed via SSM)
- SSM Association (auto-installs agent)
```

---

## 🚀 Quick Deploy (5 Minutes)

### Step 1: Create Configuration

```bash
# Create terraform.tfvars
cat > terraform.tfvars << 'EOF'
environment  = "prod"
project_name = "autheo-web"
aws_region   = "us-east-1"

# Email notifications
create_sns_topic    = true
sns_email_endpoints = ["your-email@company.com"]

# Instance targeting
instance_tag_key   = "Name"
instance_tag_value = "ll-prod-autheo-web-*"

# Thresholds
cpu_high_threshold     = 80
cpu_critical_threshold = 95
memory_high_threshold     = 80
memory_critical_threshold = 95
disk_high_threshold     = 80
disk_critical_threshold = 90
EOF
```

---

### Step 2: Deploy Terraform

```bash
terraform init
terraform apply
```

**Output shows:**
```
monitored_instance_count = 2
monitored_instance_names = [
  "ll-prod-autheo-web-az1",
  "ll-prod-autheo-web-az2"
]

cpu_alarms = {
  high     = [...]  # 2 alarms
  critical = [...]  # 2 alarms
}

total_alarms = 12  # 6 alarms × 2 instances
```

---

### Step 3: Confirm Email Subscription

Check your email for SNS confirmation.

Click **"Confirm subscription"**

---

### Step 4: Install CloudWatch Agent

**Option A: SSM Auto-Install (Recommended)**
```bash
# Agent installs automatically via SSM association
# Wait 5 minutes, then verify:
aws ssm list-commands \
  --filters "Key=DocumentName,Values=Install-CloudWatch-Agent-autheo-web-prod" \
  --max-results 5
```

**Option B: Manual Install**
```bash
# SSH to instance
ssh ec2-user@INSTANCE_IP

# Run SSM command
aws ssm send-command \
  --document-name "Install-CloudWatch-Agent-autheo-web-prod" \
  --instance-ids i-INSTANCEID \
  --region us-east-1
```

---

## ✅ Verify It's Working

### Check Alarms in Console

1. Go to **CloudWatch** → **Alarms**
2. See your alarms:
   ```
   autheo-web-ll-prod-autheo-web-az1-cpu-high
   autheo-web-ll-prod-autheo-web-az1-cpu-critical
   autheo-web-ll-prod-autheo-web-az1-memory-high
   ...
   ```
3. Status should be: **OK** (green) or **ALARM** (red)

---

### Check CloudWatch Agent Status

```bash
# SSH to instance
ssh ec2-user@INSTANCE_IP

# Check agent status
sudo /opt/aws/amazon-cloudwatch-agent/bin/amazon-cloudwatch-agent-ctl \
  -a query \
  -m ec2

# Should show: "status": "running"

# Check metrics being sent
sudo systemctl status amazon-cloudwatch-agent
```

---

### Check Metrics in CloudWatch

1. Go to **CloudWatch** → **Metrics**
2. Click **CWAgent** namespace
3. See metrics:
   - `mem_used_percent`
   - `disk_used_percent`
   - By InstanceId

---

## 📧 Test Alerts

### Generate CPU Alert

```bash
# SSH to instance
ssh ec2-user@INSTANCE_IP

# Spike CPU to 90% for 10 minutes
sudo timeout 600 dd if=/dev/zero of=/dev/null &

# Wait 10-15 minutes
# You'll receive email: "ALARM: autheo-web-...-cpu-high"
```

---

### Generate Memory Alert

```bash
# SSH to instance
ssh ec2-user@INSTANCE_IP

# Consume memory (adjust size as needed)
sudo bash -c 'x=$(</dev/zero head -c 1000m); sleep 600'

# Wait 10-15 minutes
# You'll receive email: "ALARM: autheo-web-...-memory-high"
```

---

### Generate Disk Alert

```bash
# SSH to instance
ssh ec2-user@INSTANCE_IP

# Fill disk (be careful!)
sudo dd if=/dev/zero of=/tmp/testfile bs=1M count=10000

# Wait 5-10 minutes for alert

# Clean up
sudo rm /tmp/testfile
```

---

## 📊 Email Alert Examples

### CPU High Alert
```
Subject: ALARM: autheo-web-ll-prod-autheo-web-az1-cpu-high

You are receiving this email because your CloudWatch alarm 
"autheo-web-ll-prod-autheo-web-az1-cpu-high" has entered ALARM state.

Alarm Details:
- State: ALARM
- Threshold: 80%
- Current: 85.4%
- Time: 2026-01-25 17:00:00 UTC
```

### Memory Critical Alert
```
Subject: ALARM: autheo-web-ll-prod-autheo-web-az1-memory-critical

Alarm Details:
- State: ALARM
- Threshold: 95%
- Current: 97.2%
- Time: 2026-01-25 17:15:00 UTC
```

### Resolution Email
```
Subject: OK: autheo-web-ll-prod-autheo-web-az1-cpu-high

Your alarm has returned to OK state.
- Previous State: ALARM
- Current State: OK
- Current Value: 45.2%
```

---

## 🔧 Configuration

### Adjust Thresholds

Edit `terraform.tfvars`:

```hcl
# More aggressive
cpu_high_threshold = 70
memory_high_threshold = 70
disk_high_threshold = 75

# Less sensitive
cpu_high_threshold = 90
memory_high_threshold = 90
disk_high_threshold = 85
```

Then apply:
```bash
terraform apply
```

---

### Change Alert Frequency

```hcl
# Alert after 1 period (5 minutes)
evaluation_periods = 1

# Alert after 3 periods (15 minutes)
evaluation_periods = 3

# Check every 1 minute (more $$$)
period = 60

# Check every 15 minutes (cheaper)
period = 900
```

---

### Add More Instances

Just tag them!

```bash
# Any instance with matching tag gets monitored
aws ec2 create-tags \
  --resources i-NEWINSTANCE \
  --tags Key=Name,Value=ll-prod-autheo-web-az3

# Run terraform apply to create alarms
terraform apply
```

---

## 📁 Files Needed (5 total)

```
cw-monitoring-variables.tf     # Configuration
cw-monitoring-sns.tf          # SNS topic
cw-monitoring-alarms.tf       # CloudWatch alarms
cw-monitoring-agent.tf        # CloudWatch agent install
cw-monitoring-outputs.tf      # Outputs
terraform.tfvars              # Your settings
```

---

## 💰 Cost Estimate

### CloudWatch Alarms
```
First 10 alarms:  FREE
Next alarms:      $0.10/alarm/month

Example (2 instances):
12 alarms × $0.10 = $1.20/month
First 10 FREE     = -$1.00
Total:              $0.20/month
```

### CloudWatch Agent Metrics
```
First 10,000 metrics: FREE
Custom metrics:       $0.30/metric/month

Example (2 instances):
6 metrics × $0.30 = $1.80/month
First 10 FREE      = $0.00
Total:              $1.80/month
```

### Total Monthly Cost
```
Alarms:  $0.20
Metrics: $1.80
--------
Total:   $2.00/month for 2 instances
```

---

## 🔍 Troubleshooting

### Alarms showing "Insufficient Data"

**Cause:** CloudWatch agent not installed or not running

**Fix:**
```bash
# Check agent status
sudo systemctl status amazon-cloudwatch-agent

# If not running, install:
aws ssm send-command \
  --document-name "Install-CloudWatch-Agent-autheo-web-prod" \
  --instance-ids i-INSTANCEID

# Wait 5 minutes, check again
```

---

### Not Receiving Emails

**Check subscription:**
```bash
aws sns list-subscriptions-by-topic \
  --topic-arn arn:aws:sns:us-east-1:ACCOUNT:autheo-web-monitoring-alerts-prod

# Look for: "ConfirmationWasAuthenticated": true
```

**If not confirmed:**
- Check spam folder
- Resend confirmation from SNS console
- Check email address is correct

---

### Memory/Disk Alarms Not Working

**Check metrics exist:**
```bash
aws cloudwatch get-metric-statistics \
  --namespace CWAgent \
  --metric-name mem_used_percent \
  --dimensions Name=InstanceId,Value=i-INSTANCEID \
  --start-time 2026-01-25T00:00:00Z \
  --end-time 2026-01-25T23:59:59Z \
  --period 300 \
  --statistics Average

# Should return data points
```

**If no data:**
- CloudWatch agent not installed
- Agent not running
- Check agent logs: `/opt/aws/amazon-cloudwatch-agent/logs/`

---

### CPU Alarms Work, Memory/Disk Don't

**This is normal!**

CPU is native EC2 metric (works immediately).
Memory/Disk require CloudWatch agent.

**Install agent:**
```bash
aws ssm send-command \
  --document-name "Install-CloudWatch-Agent-autheo-web-prod" \
  --instance-ids i-INSTANCEID
```

---

## 🎯 Common Scenarios

### Scenario 1: New Instance Added

```bash
# Tag instance
aws ec2 create-tags \
  --resources i-NEWINSTANCE \
  --tags Key=Name,Value=ll-prod-autheo-web-az3

# Create alarms
terraform apply

# Install CloudWatch agent (auto via SSM)
# Or manually:
aws ssm send-command \
  --document-name "Install-CloudWatch-Agent-autheo-web-prod" \
  --instance-ids i-NEWINSTANCE
```

---

### Scenario 2: Instance Terminated

```bash
# Remove from monitoring
terraform apply

# Alarms automatically removed
```

---

### Scenario 3: Change Thresholds

```bash
# Edit terraform.tfvars
vim terraform.tfvars

# Apply changes
terraform apply

# All alarms updated in <1 minute
```

---

## 📊 View Alarms Dashboard

### CloudWatch Console

1. Go to **CloudWatch** → **Alarms**
2. Filter by: `autheo-web`
3. See all alarms grouped by instance
4. Click alarm for details and history

### Create Custom Dashboard

```bash
# Create dashboard with all metrics
aws cloudwatch put-dashboard \
  --dashboard-name autheo-web-prod \
  --dashboard-body file://dashboard.json
```

---

## ✅ Success Checklist

```
Deployment:
☐ terraform apply successful
☐ Email subscription confirmed
☐ Alarms visible in CloudWatch console

CloudWatch Agent:
☐ Agent installed on all instances
☐ Agent status: running
☐ Metrics visible in CloudWatch

Testing:
☐ CPU alarms working
☐ Memory alarms working
☐ Disk alarms working
☐ Email notifications received
☐ Auto-resolution working

Verification:
☐ All instances monitored
☐ 6 alarms per instance
☐ No "Insufficient Data" status
```

---

## 🔄 Multi-Environment

Deploy to dev/qa/prod separately:

```bash
# Production
cd prod
cat > terraform.tfvars << EOF
environment = "prod"
instance_tag_value = "ll-prod-autheo-web-*"
EOF
terraform apply

# Development
cd ../dev
cat > terraform.tfvars << EOF
environment = "dev"
instance_tag_value = "ll-dev-autheo-web-*"
EOF
terraform apply
```

---

## 📋 Summary

**Deploy:** 5 minutes
**Cost:** ~$2/month for 2 instances
**Metrics:** CPU, Memory, Disk
**Alerts:** Email via SNS
**Auto-Install:** CloudWatch agent via SSM

---

**Simple, cheap, effective monitoring!** 🎉
