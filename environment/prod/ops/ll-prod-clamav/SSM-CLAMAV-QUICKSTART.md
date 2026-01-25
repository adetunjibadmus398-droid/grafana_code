# SSM ClamAV Auto-Install - Quick Start

## 🎯 What This Does

Automatically installs ClamAV on **any new instance** you create with tag `Environment=prod` (or dev, qa).

**Supported OS:**
- ✅ Amazon Linux
- ✅ Oracle Linux 8, 9
- ✅ Windows Server 2022+ (uses Windows Defender)

**Key Features:**
- ✅ No schedule - runs immediately when new instance created
- ✅ Reusable for dev/qa/prod
- ✅ Simple - just 5 Terraform files
- ✅ Free - uses SSM State Manager

---

## 🚀 Deploy in 3 Steps

### Step 1: Create terraform.tfvars

```hcl
environment     = "prod"
sns_topic_arn   = "arn:aws:sns:us-east-1:134857759015:ll-prod-autheo-web-alerts"
aws_region      = "us-east-1"
```

### Step 2: Deploy

```bash
terraform init
terraform apply
```

### Step 3: Launch Instance with Tag

```bash
aws ec2 run-instances \
  --image-id ami-0c55b159cbfafe1f0 \
  --instance-type t3.micro \
  --iam-instance-profile Name=YourSSMRole \
  --tag-specifications 'ResourceType=instance,Tags=[{Key=Environment,Value=prod}]'
```

**Done!** ClamAV installs automatically in 5-10 minutes.

---

## 📋 Files Included

```
ssm-clamav-variables.tf              # Configuration variables
ssm-clamav-document-amazonlinux.tf   # Amazon Linux install script
ssm-clamav-document-oracle.tf        # Oracle Linux install script
ssm-clamav-document-windows.tf       # Windows Defender config
ssm-clamav-associations.tf           # Auto-run rules
ssm-clamav-outputs.tf                # Outputs
ssm-clamav-examples.tfvars           # Example configs
ssm-clamav-README.md                 # Full documentation
```

---

## ✅ Verify It Works

```bash
# Check association created
terraform output

# SSH to instance (after 10 min)
ssh ec2-user@INSTANCE_IP

# Check ClamAV running
systemctl status clamd@scan
clamscan --version

# View scan logs
ls -lh /var/log/clamav/
```

---

## 🔄 Use for Multiple Environments

**Production:**
```bash
terraform apply -var-file=prod.tfvars
```

**Development:**
```bash
terraform apply -var-file=dev.tfvars
```

**QA:**
```bash
terraform apply -var-file=qa.tfvars
```

Or use Terraform workspaces:
```bash
terraform workspace new prod
terraform workspace new dev
terraform apply -var="environment=prod"
```

---

## 🎓 How It Works

1. **You deploy Terraform** → Creates SSM documents + associations
2. **You launch instance** with `Environment=prod` tag
3. **SSM State Manager** sees new instance matches tag
4. **SSM runs install** → ClamAV installed automatically
5. **Scan runs daily** at 2 AM
6. **Alerts sent** via SNS if virus found

---

## 💡 Key Points

- **No schedule** - `apply_only_at_cron_interval = false` means it runs immediately
- **Tag-based targeting** - Only instances with `Environment=prod` get it
- **Platform detection** - Uses `AWS:InstanceInformation.PlatformName` to detect OS
- **Logs in S3** - All output saved to S3 bucket for 30 days
- **Simple** - Just 5 small Terraform files, <200 lines total

---

## 🔧 Customization

**Change scan time:**
Edit `ssm-clamav-document-amazonlinux.tf` line 31:
```bash
echo "0 3 * * * root /usr/local/bin/clamav-scan.sh" > /etc/cron.d/clamav-scan  # 3 AM instead of 2 AM
```

**Disable alerts in dev:**
```hcl
# dev.tfvars
sns_topic_arn = ""  # Empty = no alerts
```

**Different regions:**
```hcl
aws_region = "us-west-2"
```

---

## 📊 Cost

```
SSM Documents:      FREE
SSM Associations:   FREE
SSM Commands:       FREE
S3 Logs:           ~$0.02/month
SNS:                FREE (first 1K)

Total: $0.02/month per environment
```

---

## 🆘 Troubleshooting

**ClamAV not installing?**

1. Check instance has SSM agent:
   ```bash
   aws ssm describe-instance-information --filters "Key=InstanceIds,Values=i-XXX"
   ```

2. Check instance has correct tag:
   ```bash
   aws ec2 describe-tags --filters "Name=resource-id,Values=i-XXX"
   ```

3. Check association status:
   ```bash
   aws ssm list-associations --filters "Key=Name,Value=ClamAV-Install-AmazonLinux-prod"
   ```

4. View command execution:
   ```bash
   aws ssm list-commands --instance-id i-XXX
   ```

**See full README for complete troubleshooting guide.**

---

## 📚 Full Documentation

See `ssm-clamav-README.md` for:
- Complete setup guide
- All configuration options
- Testing procedures
- Multi-environment examples
- IAM permissions
- Advanced troubleshooting

---

**You're ready to go! Deploy and let SSM handle the rest.** 🚀
