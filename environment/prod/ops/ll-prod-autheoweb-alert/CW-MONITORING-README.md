# ✅ CloudWatch Monitoring Solution - Ready to Deploy!

## 🎯 What You Got

**Simple, complete CloudWatch monitoring for your autheo-web instances!**

- ✅ CPU, Memory, and Disk monitoring
- ✅ Email alerts via SNS
- ✅ Auto-installs CloudWatch agent
- ✅ Tag-based targeting
- ✅ Multi-environment ready

---

## 📦 Files Created (8 total)

### Terraform Modules (5)
```
cw-monitoring-variables.tf     # Configuration variables
cw-monitoring-sns.tf          # SNS topic for alerts
cw-monitoring-alarms.tf       # CloudWatch alarms (6 per instance)
cw-monitoring-agent.tf        # CloudWatch agent auto-install
cw-monitoring-outputs.tf      # Outputs
```

### Configuration (1)
```
terraform.tfvars.example      # Example configuration (copy to terraform.tfvars)
```

### Documentation (2)
```
QUICK-REFERENCE.md           # 1-page cheat sheet
DEPLOYMENT-GUIDE.md          # Complete guide
```

---

## 🚀 Deploy in 5 Minutes

### Step 1: Create Configuration

```bash
# Copy example and customize
cp terraform.tfvars.example terraform.tfvars

# Edit for your environment
vim terraform.tfvars
```

**Minimum config:**
```hcl
environment         = "prod"
project_name        = "autheo-web"
create_sns_topic    = true
sns_email_endpoints = ["your-email@company.com"]
instance_tag_value  = "ll-prod-autheo-web-*"
```

---

### Step 2: Deploy

```bash
terraform init
terraform apply
```

**What happens:**
1. Creates SNS topic
2. Subscribes your email
3. Finds instances by tag
4. Creates 6 alarms per instance
5. Auto-installs CloudWatch agent

**Time:** 2-3 minutes

---

### Step 3: Confirm Email

Check inbox for SNS confirmation.
Click **"Confirm subscription"**.

---

### Step 4: Wait for Agent Install

CloudWatch agent installs automatically via SSM.
**Wait:** 5 minutes

---

## ✅ What You Get Per Instance

```
CPU Alarms:
  - autheo-web-INSTANCE-cpu-high (80%)
  - autheo-web-INSTANCE-cpu-critical (95%)

Memory Alarms:
  - autheo-web-INSTANCE-memory-high (80%)
  - autheo-web-INSTANCE-memory-critical (95%)

Disk Alarms:
  - autheo-web-INSTANCE-disk-high (80%)
  - autheo-web-INSTANCE-disk-critical (90%)
```

**Example (2 instances):** 12 total alarms

---

## 📊 How It Works

```
1. Tag your instances: Name=ll-prod-autheo-web-*
   ↓
2. Terraform finds instances by tag
   ↓
3. Creates 6 CloudWatch alarms per instance
   ↓
4. SSM auto-installs CloudWatch agent
   ↓
5. Agent sends memory/disk metrics
   ↓
6. Alarms trigger on thresholds
   ↓
7. SNS sends email alerts
```

---

## 🎯 Key Features

### Automatic
- ✅ CloudWatch agent auto-installs via SSM
- ✅ New instances auto-monitored (just tag them)
- ✅ Alarms auto-resolve when metrics normalize

### Flexible
- ✅ Configurable thresholds
- ✅ Multiple email recipients
- ✅ Tag-based instance targeting
- ✅ Multi-environment support

### Cost-Effective
- ✅ ~$2/month for 2 instances
- ✅ First 10 alarms FREE
- ✅ First 10 custom metrics FREE

---

## 📧 Email Alert Example

```
Subject: ALARM: autheo-web-ll-prod-autheo-web-az1-cpu-high

Alarm Details:
- Name: autheo-web-ll-prod-autheo-web-az1-cpu-high
- State: ALARM
- Reason: Threshold Crossed
- Threshold: 80.0%
- Current Value: 85.4%
- Time: 2026-01-25 17:00:00 UTC

View in CloudWatch:
https://console.aws.amazon.com/cloudwatch/...
```

---

## 🔍 Verify Deployment

### Check Alarms Created

```bash
# View all alarms
terraform output

# Should show:
monitored_instance_count = 2
monitored_instance_names = [
  "ll-prod-autheo-web-az1",
  "ll-prod-autheo-web-az2"
]
total_alarms = 12
```

---

### Check CloudWatch Console

1. Go to **CloudWatch** → **Alarms**
2. Filter: `autheo-web`
3. See 12 alarms (6 per instance)
4. Status: OK (green)

---

### Check CloudWatch Agent

```bash
# SSH to instance
ssh ec2-user@INSTANCE_IP

# Check agent status
sudo systemctl status amazon-cloudwatch-agent

# Should show: active (running)
```

---

## 🧪 Test Alerts

### Test CPU Alert

```bash
# SSH to instance
ssh ec2-user@INSTANCE_IP

# Spike CPU to 90%
sudo timeout 600 dd if=/dev/zero of=/dev/null &

# Wait 10-15 minutes
# Email arrives: "ALARM: autheo-web-...-cpu-high"

# CPU returns to normal
# Email arrives: "OK: autheo-web-...-cpu-high"
```

---

## 🔧 Customization

### Adjust Thresholds

Edit `terraform.tfvars`:

```hcl
# More sensitive (alert sooner)
cpu_high_threshold = 70
memory_high_threshold = 70
disk_high_threshold = 75

# Less sensitive (alert later)
cpu_high_threshold = 90
memory_high_threshold = 90
disk_high_threshold = 85
```

Apply changes:
```bash
terraform apply
```

---

### Change Alert Timing

```hcl
# Alert after 1 check (5 min)
evaluation_periods = 1

# Alert after 3 checks (15 min)
evaluation_periods = 3

# Check more frequently
period = 60  # 1 minute

# Check less frequently
period = 900  # 15 minutes
```

---

### Add More Email Recipients

```hcl
sns_email_endpoints = [
  "admin@company.com",
  "ops@company.com",
  "oncall@company.com"
]
```

---

## 🔄 Add New Instances

**Just tag them!**

```bash
# Tag new instance
aws ec2 create-tags \
  --resources i-NEWINSTANCE \
  --tags Key=Name,Value=ll-prod-autheo-web-az3

# Create alarms
terraform apply

# Agent installs automatically
# Alarms created automatically
```

---

## 💰 Cost Breakdown

### Example: 2 Instances

```
CloudWatch Alarms:
  12 alarms total
  First 10 FREE
  2 × $0.10 = $0.20/month

Custom Metrics (via agent):
  6 metrics total
  First 10 FREE
  0 × $0.30 = $0.00/month

SNS Email Notifications:
  First 1,000 FREE
  $0.00/month

Total: ~$0.20/month
```

### Example: 10 Instances

```
CloudWatch Alarms:
  60 alarms total
  First 10 FREE
  50 × $0.10 = $5.00/month

Custom Metrics:
  30 metrics total
  First 10 FREE
  20 × $0.30 = $6.00/month

Total: ~$11.00/month
```

**Very affordable!**

---

## 📋 Troubleshooting

### Alarms showing "Insufficient Data"

**This is normal for first 5-10 minutes!**

If persists:
```bash
# Check CloudWatch agent installed
sudo systemctl status amazon-cloudwatch-agent

# If not running, install manually
aws ssm send-command \
  --document-name "Install-CloudWatch-Agent-autheo-web-prod" \
  --instance-ids i-INSTANCEID
```

---

### Not Receiving Emails

```bash
# Check SNS subscription confirmed
aws sns list-subscriptions-by-topic \
  --topic-arn $(terraform output -raw sns_topic_arn)

# Look for: "ConfirmationWasAuthenticated": true
```

If not confirmed:
- Check spam folder
- Check email address in terraform.tfvars
- Resend from SNS console

---

### CPU Alarms Work, Memory/Disk Don't

**This is expected!**

- CPU is native (works immediately)
- Memory/Disk need CloudWatch agent

**Install agent:**
```bash
aws ssm send-command \
  --document-name "Install-CloudWatch-Agent-autheo-web-prod" \
  --instance-ids i-INSTANCEID
```

---

## 🎯 Multi-Environment

Deploy to each environment separately:

```bash
# Production
mkdir prod && cd prod
cat > terraform.tfvars << EOF
environment = "prod"
instance_tag_value = "ll-prod-autheo-web-*"
sns_email_endpoints = ["ops@company.com"]
EOF
terraform apply

# Development
mkdir ../dev && cd ../dev
cat > terraform.tfvars << EOF
environment = "dev"
instance_tag_value = "ll-dev-autheo-web-*"
sns_email_endpoints = ["dev@company.com"]
EOF
terraform apply
```

---

## ✅ Success Checklist

```
Pre-Deployment:
☐ All 5 Terraform files in place
☐ terraform.tfvars configured
☐ Email addresses correct

Deployment:
☐ terraform apply successful
☐ Email confirmation clicked
☐ Alarms visible in CloudWatch

Verification:
☐ Correct number of alarms created
☐ All instances being monitored
☐ CloudWatch agent installed
☐ Metrics visible in CloudWatch
☐ Test alert received

Testing:
☐ CPU spike triggers alert
☐ Memory spike triggers alert
☐ Disk fill triggers alert
☐ Auto-resolution works
```

---

## 📚 Documentation

**Quick Start:** QUICK-REFERENCE.md (1 page)
**Complete Guide:** DEPLOYMENT-GUIDE.md (detailed)

---

## 🎉 Summary

**What:** CloudWatch monitoring for CPU, Memory, Disk
**How:** Terraform + CloudWatch Agent + SNS
**Cost:** ~$2/month for 2 instances
**Time:** 5 minutes to deploy
**Alerts:** Email notifications
**Auto:** Agent installs automatically

---

**Simple, cheap, effective monitoring!** 🚀

Ready to deploy - just run:
```bash
terraform init && terraform apply
```
