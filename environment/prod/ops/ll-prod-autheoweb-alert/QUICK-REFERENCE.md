# CloudWatch Monitoring - Quick Reference

## 🚀 5-Minute Deploy

```bash
# 1. Create config
cat > terraform.tfvars << EOF
environment         = "prod"
project_name        = "autheo-web"
create_sns_topic    = true
sns_email_endpoints = ["your-email@company.com"]
instance_tag_value  = "ll-prod-autheo-web-*"
EOF

# 2. Deploy
terraform init && terraform apply

# 3. Confirm SNS email

# 4. Done! Wait 5 min for agent install
```

---

## 📊 What You Get

**6 Alarms Per Instance:**
- CPU High (80%)
- CPU Critical (95%)
- Memory High (80%)
- Memory Critical (95%)
- Disk High (80%)
- Disk Critical (90%)

**Cost:** ~$2/month for 2 instances

---

## ✅ Verify

```bash
# Check alarms
aws cloudwatch describe-alarms --alarm-name-prefix "autheo-web"

# Check agent
sudo systemctl status amazon-cloudwatch-agent

# View metrics
aws cloudwatch list-metrics --namespace CWAgent
```

---

## 🔧 Common Commands

### Install Agent Manually
```bash
aws ssm send-command \
  --document-name "Install-CloudWatch-Agent-autheo-web-prod" \
  --instance-ids i-INSTANCEID
```

### Check Agent Status
```bash
sudo /opt/aws/amazon-cloudwatch-agent/bin/amazon-cloudwatch-agent-ctl \
  -a query -m ec2
```

### View Alarm Status
```bash
aws cloudwatch describe-alarms --state-value ALARM
```

### Test CPU Alert
```bash
# Spike CPU
sudo timeout 600 dd if=/dev/zero of=/dev/null &
```

---

## 🎯 Quick Fixes

### "Insufficient Data"
```bash
# Install CloudWatch agent
aws ssm send-command \
  --document-name "Install-CloudWatch-Agent-autheo-web-prod" \
  --instance-ids i-INSTANCEID
```

### No Emails
```bash
# Check subscription
aws sns list-subscriptions-by-topic \
  --topic-arn $(terraform output -raw sns_topic_arn)
```

### Agent Not Running
```bash
# Restart agent
sudo systemctl restart amazon-cloudwatch-agent
```

---

## 📁 Files (5)

```
cw-monitoring-variables.tf
cw-monitoring-sns.tf
cw-monitoring-alarms.tf
cw-monitoring-agent.tf
cw-monitoring-outputs.tf
terraform.tfvars
```

---

## 🔄 Add New Instance

```bash
# 1. Tag instance
aws ec2 create-tags \
  --resources i-NEWINSTANCE \
  --tags Key=Name,Value=ll-prod-autheo-web-NEW

# 2. Create alarms
terraform apply

# Done! Agent installs automatically
```

---

## 📊 Thresholds

**Conservative (less alerts):**
```hcl
cpu_high_threshold = 90
memory_high_threshold = 90
disk_high_threshold = 85
```

**Aggressive (more alerts):**
```hcl
cpu_high_threshold = 70
memory_high_threshold = 70
disk_high_threshold = 75
```

---

## 💡 Tips

- CPU alarms work immediately (native metric)
- Memory/Disk need CloudWatch agent
- Agent auto-installs via SSM
- Email confirmation required for alerts
- Alarms auto-resolve when metrics normalize

---

## 🎯 Outputs

```bash
terraform output

# Shows:
# - monitored_instance_count
# - monitored_instance_names
# - cpu_alarms
# - memory_alarms
# - disk_alarms
# - sns_topic_arn
```

---

**That's it! Simple monitoring in 5 minutes.** 🎉
