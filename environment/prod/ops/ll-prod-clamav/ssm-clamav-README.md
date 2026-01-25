# SSM ClamAV Auto-Install
## Automatic antivirus installation on new EC2 instances

Automatically installs ClamAV (Linux) or configures Windows Defender (Windows) on new instances using AWS Systems Manager State Manager.

---

## 🎯 What It Does

- ✅ **Amazon Linux** → Installs ClamAV automatically
- ✅ **Oracle Linux 8/9** → Installs ClamAV automatically  
- ✅ **Windows Server 2022+** → Configures Windows Defender
- ✅ **No schedule** - Runs immediately when new instance is created
- ✅ **Reusable** - Works for prod, dev, qa environments
- ✅ **Simple** - Just tag your instances with `Environment=prod`

---

## 🚀 Quick Start

### 1. Deploy for Production

```bash
# Create terraform.tfvars
cat > terraform.tfvars << EOF
environment     = "prod"
sns_topic_arn   = "arn:aws:sns:us-east-1:123456789:prod-alerts"
aws_region      = "us-east-1"
EOF

# Deploy
terraform init
terraform apply
```

### 2. Launch Instance with Tag

**The instance just needs this tag:**
```
Key: Environment
Value: prod
```

**That's it!** ClamAV will install automatically within 5-10 minutes.

---

## 📋 Requirements

### On EC2 Instances

1. **SSM Agent installed** (pre-installed on Amazon Linux 2023, Windows Server 2022+)
2. **Tag:** `Environment = prod` (or dev, qa)
3. **IAM Role** with `AmazonSSMManagedInstanceCore` policy

### Terraform

```hcl
terraform {
  required_version = ">= 1.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}
```

---

## 🔧 Configuration

### Production
```hcl
# terraform.tfvars
environment     = "prod"
sns_topic_arn   = "arn:aws:sns:us-east-1:123456789:prod-alerts"
aws_region      = "us-east-1"
```

### Development
```hcl
# terraform.tfvars
environment     = "dev"
sns_topic_arn   = ""  # No alerts in dev
aws_region      = "us-east-1"
```

### QA
```hcl
# terraform.tfvars
environment     = "qa"
sns_topic_arn   = "arn:aws:sns:us-east-1:123456789:qa-alerts"
aws_region      = "us-east-1"
```

---

## 📁 File Structure

```
.
├── ssm-clamav-variables.tf             # Input variables
├── ssm-clamav-document-amazonlinux.tf  # Amazon Linux install script
├── ssm-clamav-document-oracle.tf       # Oracle Linux install script
├── ssm-clamav-document-windows.tf      # Windows Defender config script
├── ssm-clamav-associations.tf          # Auto-run associations
├── ssm-clamav-outputs.tf               # Outputs
└── README.md                            # This file
```

---

## 🏗️ What Gets Installed

### Linux (ClamAV)
- ✅ ClamAV antivirus
- ✅ Virus definitions (auto-update every 6 hours)
- ✅ Daily scan at 2 AM
- ✅ SNS alerts when viruses found
- ✅ Logs: `/var/log/clamav/`

### Windows (Defender)
- ✅ Windows Defender enabled
- ✅ Real-time protection enabled
- ✅ Daily scan at 2 AM
- ✅ Auto signature updates
- ✅ Quick scan runs immediately

---

## ✅ Verify Installation

### Check Association Status

```bash
# List all associations
aws ssm list-associations \
  --filters "Key=Name,Value=ClamAV-Install-AmazonLinux-prod"

# Check association for your environment
aws ssm describe-association \
  --association-id <ASSOCIATION_ID>
```

### Check Instance

**Linux:**
```bash
# SSH to instance
ssh ec2-user@INSTANCE_IP

# Check if ClamAV installed
systemctl status clamd@scan
clamscan --version

# Check latest scan
cat /var/log/clamav/scan-*.log | tail -50
```

**Windows:**
```powershell
# RDP to instance

# Check Defender status
Get-MpComputerStatus

# Check scheduled task
Get-ScheduledTask -TaskName "Windows Defender Daily Scan"
```

### View SSM Logs

```bash
# Download logs from S3
aws s3 ls s3://ssm-clamav-logs-prod-123456789/

# View specific log
aws s3 cp s3://ssm-clamav-logs-prod-123456789/clamav-amazonlinux/.../ - | cat
```

---

## 🧪 Testing

### Test 1: Launch New Instance

```bash
# Launch test instance with Environment tag
aws ec2 run-instances \
  --image-id ami-0c55b159cbfafe1f0 \
  --instance-type t3.micro \
  --iam-instance-profile Name=YourSSMEnabledRole \
  --tag-specifications 'ResourceType=instance,Tags=[{Key=Environment,Value=prod}]'

# Wait 5-10 minutes for association to run

# Check if ClamAV installed
INSTANCE_ID=$(aws ec2 describe-instances --filters "Name=tag:Environment,Values=prod" --query 'Reservations[0].Instances[0].InstanceId' --output text)

aws ssm send-command \
  --instance-ids $INSTANCE_ID \
  --document-name "AWS-RunShellScript" \
  --parameters 'commands=["systemctl status clamd@scan"]'
```

### Test 2: Manual Run

```bash
# Force run association on existing instance
aws ssm send-command \
  --document-name "ClamAV-Install-AmazonLinux-prod" \
  --instance-ids i-1234567890abcdef0
```

### Test 3: Virus Detection

```bash
# SSH to instance
ssh ec2-user@INSTANCE_IP

# Download test virus (safe EICAR file)
wget https://secure.eicar.org/eicar.com

# Scan it
clamscan eicar.com

# Should show: eicar.com: Win.Test.EICAR_HDB-1 FOUND

# Clean up
rm eicar.com
```

---

## 🎯 Multi-Environment Setup

### Option 1: Separate Directories

```
terraform/
├── prod/
│   ├── main.tf -> ../ssm-clamav-*.tf
│   └── terraform.tfvars (environment = "prod")
├── dev/
│   ├── main.tf -> ../ssm-clamav-*.tf
│   └── terraform.tfvars (environment = "dev")
└── qa/
    ├── main.tf -> ../ssm-clamav-*.tf
    └── terraform.tfvars (environment = "qa")
```

### Option 2: Workspaces

```bash
# Create workspaces
terraform workspace new prod
terraform workspace new dev
terraform workspace new qa

# Deploy to prod
terraform workspace select prod
terraform apply -var="environment=prod"

# Deploy to dev
terraform workspace select dev
terraform apply -var="environment=dev"
```

---

## 🔍 Troubleshooting

### Issue: ClamAV not installing

**Check 1: Instance has SSM agent?**
```bash
aws ssm describe-instance-information \
  --filters "Key=InstanceIds,Values=i-INSTANCEID"
```

**Check 2: Instance has correct tag?**
```bash
aws ec2 describe-tags \
  --filters "Name=resource-id,Values=i-INSTANCEID"
```

**Check 3: Association status?**
```bash
aws ssm list-associations \
  --association-filter-list "key=Name,value=ClamAV-Install-AmazonLinux-prod"
```

**Check 4: Command execution?**
```bash
aws ssm list-commands \
  --instance-id i-INSTANCEID \
  --max-results 5
```

---

### Issue: Association not running

**Verify targets:**
```bash
aws ssm describe-association \
  --association-id <ID> \
  --query 'AssociationDescription.Targets'
```

**Check compliance:**
```bash
aws ssm list-resource-compliance-summaries \
  --filters "Key=ComplianceType,Values=Association"
```

---

## 💡 Best Practices

1. **Test in dev first**
   ```bash
   terraform apply -var="environment=dev"
   # Test thoroughly
   terraform apply -var="environment=prod"
   ```

2. **Use consistent tagging**
   ```
   Environment = prod
   Application = web
   Team = platform
   ```

3. **Monitor association compliance**
   ```bash
   # Weekly check
   aws ssm describe-instance-associations-status \
     --instance-id i-INSTANCEID
   ```

4. **Review S3 logs monthly**
   ```bash
   aws s3 ls s3://ssm-clamav-logs-prod-123456789/ --recursive
   ```

---

## 🔐 IAM Permissions

**EC2 Instance Role needs:**
```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": [
        "ssm:UpdateInstanceInformation",
        "ssmmessages:CreateControlChannel",
        "ssmmessages:CreateDataChannel",
        "ssmmessages:OpenControlChannel",
        "ssmmessages:OpenDataChannel",
        "s3:PutObject"
      ],
      "Resource": "*"
    },
    {
      "Effect": "Allow",
      "Action": "sns:Publish",
      "Resource": "arn:aws:sns:REGION:ACCOUNT:*-alerts"
    }
  ]
}
```

**Or use AWS managed policy:**
- `AmazonSSMManagedInstanceCore`

**Plus custom policy for SNS:**
```hcl
resource "aws_iam_role_policy" "sns_publish" {
  role = "your-ec2-role"
  
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Action = "sns:Publish"
      Resource = var.sns_topic_arn
    }]
  })
}
```

---

## 📊 Cost

```
SSM Documents:          FREE
SSM Associations:       FREE  
SSM Commands:           FREE (first 100K/month)
S3 Storage:             ~$0.02/month
SNS:                    FREE (first 1,000/month)
ClamAV:                 FREE (open source)
Windows Defender:       FREE (built-in)

Total: ~$0.02/month per environment
```

---

## 🎯 Example: Complete Setup

```bash
# 1. Create directory
mkdir ssm-clamav-prod
cd ssm-clamav-prod

# 2. Copy all .tf files

# 3. Create terraform.tfvars
cat > terraform.tfvars << EOF
environment     = "prod"
sns_topic_arn   = "arn:aws:sns:us-east-1:134857759015:ll-prod-autheo-web-alerts"
aws_region      = "us-east-1"
EOF

# 4. Deploy
terraform init
terraform apply

# 5. Launch test instance
aws ec2 run-instances \
  --image-id ami-0c55b159cbfafe1f0 \
  --instance-type t3.micro \
  --iam-instance-profile Name=YourSSMRole \
  --tag-specifications 'ResourceType=instance,Tags=[{Key=Environment,Value=prod},{Key=Name,Value=test-clamav}]'

# 6. Wait 10 minutes and verify
INSTANCE_ID=$(aws ec2 describe-instances --filters "Name=tag:Name,Values=test-clamav" --query 'Reservations[0].Instances[0].InstanceId' --output text)

# Check SSM command ran
aws ssm list-commands --instance-id $INSTANCE_ID

# SSH and verify
ssh ec2-user@INSTANCE_IP
systemctl status clamd@scan
```

---

## 📝 Variables Reference

| Variable | Type | Default | Description |
|----------|------|---------|-------------|
| `environment` | string | `"prod"` | Environment (prod/dev/qa) |
| `sns_topic_arn` | string | `""` | SNS topic for alerts |
| `aws_region` | string | `"us-east-1"` | AWS region |
| `enable_notifications` | bool | `true` | Enable SNS notifications |

---

## 📤 Outputs Reference

| Output | Description |
|--------|-------------|
| `ssm_document_amazon_linux` | SSM document name for Amazon Linux |
| `ssm_document_oracle_linux` | SSM document name for Oracle Linux |
| `ssm_document_windows` | SSM document name for Windows |
| `association_amazon_linux_id` | Association ID for Amazon Linux |
| `association_oracle_linux_id` | Association ID for Oracle Linux |
| `association_windows_id` | Association ID for Windows |
| `s3_logs_bucket` | S3 bucket for logs |

---

## ✅ Quick Checklist

```
Setup:
☐ Terraform files deployed
☐ S3 bucket created
☐ SSM documents created
☐ Associations active

Testing:
☐ New instance launched with Environment tag
☐ SSM agent running
☐ ClamAV installed automatically
☐ Service running
☐ Logs in S3

Per Environment:
☐ Prod deployed
☐ Dev deployed  
☐ QA deployed
```

---

**Simple, automatic antivirus protection for all your instances!** 🛡️
