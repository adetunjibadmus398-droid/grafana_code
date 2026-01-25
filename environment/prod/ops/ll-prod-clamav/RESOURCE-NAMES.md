# Resource Names & What Gets Created

## 📦 Resources Created by This Module

### SNS Topic (Optional - Configurable)

**Option 1: Create New SNS Topic (create_sns_topic = true)**
```
Name: clamav-alerts-{environment}

Examples:
- clamav-alerts-prod
- clamav-alerts-dev
- clamav-alerts-qa

ARN Format:
arn:aws:sns:{region}:{account_id}:clamav-alerts-{environment}

Example:
arn:aws:sns:us-east-1:134857759015:clamav-alerts-prod
```

**Option 2: Use Existing SNS Topic (create_sns_topic = false)**
```
No SNS topic created - uses your existing topic ARN
Provide: sns_topic_arn = "arn:aws:sns:..."
```

---

### S3 Bucket (Always Created)

**Bucket Name Format:**
```
{s3_bucket_prefix}-{environment}-{account_id}

Default prefix: ssm-clamav-logs

Examples:
- ssm-clamav-logs-prod-134857759015
- ssm-clamav-logs-dev-134857759015
- ssm-clamav-logs-qa-134857759015
```

**Purpose:** Stores SSM command execution logs

**Lifecycle:** Logs deleted after 30 days

---

### SSM Documents (Always Created)

**Document Names:**
```
ClamAV-Install-AmazonLinux-{environment}
ClamAV-Install-OracleLinux-{environment}
Defender-Configure-Windows-{environment}

Examples (prod):
- ClamAV-Install-AmazonLinux-prod
- ClamAV-Install-OracleLinux-prod
- Defender-Configure-Windows-prod
```

---

### SSM Associations (Always Created)

**Association Names:**
```
ClamAV-AmazonLinux-{environment}
ClamAV-OracleLinux-{environment}
Defender-Windows-{environment}

Examples (prod):
- ClamAV-AmazonLinux-prod
- ClamAV-OracleLinux-prod
- Defender-Windows-prod
```

---

## 🔍 How to View Resource Names After Deployment

### Using Terraform Outputs

```bash
# View all outputs
terraform output

# View specific outputs
terraform output sns_topic_name
terraform output s3_logs_bucket
terraform output resource_names

# Get just the values
terraform output -raw s3_logs_bucket
terraform output -raw sns_topic_arn
```

**Example output:**
```
sns_topic_name = "clamav-alerts-prod"
sns_topic_arn = "arn:aws:sns:us-east-1:134857759015:clamav-alerts-prod"
s3_logs_bucket = "ssm-clamav-logs-prod-134857759015"
s3_logs_bucket_arn = "arn:aws:s3:::ssm-clamav-logs-prod-134857759015"
```

---

### Using AWS CLI

**SNS Topic:**
```bash
# List SNS topics
aws sns list-topics --region us-east-1 | grep clamav-alerts

# Get topic attributes
aws sns get-topic-attributes \
  --topic-arn arn:aws:sns:us-east-1:134857759015:clamav-alerts-prod \
  --region us-east-1
```

**S3 Bucket:**
```bash
# List buckets with prefix
aws s3 ls | grep ssm-clamav-logs

# View bucket contents
aws s3 ls s3://ssm-clamav-logs-prod-134857759015/
```

**SSM Documents:**
```bash
# List SSM documents
aws ssm list-documents \
  --filters "Key=Name,Values=ClamAV-Install-*" \
  --region us-east-1

# Describe specific document
aws ssm describe-document \
  --name ClamAV-Install-AmazonLinux-prod \
  --region us-east-1
```

**SSM Associations:**
```bash
# List associations
aws ssm list-associations \
  --filters "Key=Name,Value=ClamAV-Install-AmazonLinux-prod" \
  --region us-east-1

# Describe association
aws ssm describe-association \
  --name ClamAV-AmazonLinux-prod \
  --region us-east-1
```

---

## 📋 Complete Example: Production Environment

### Configuration (terraform.tfvars)

```hcl
environment         = "prod"
create_sns_topic    = true
sns_email_endpoints = ["admin@company.com"]
aws_region          = "us-east-1"
```

### Resources Created

```
✅ SNS Topic:
   Name: clamav-alerts-prod
   ARN:  arn:aws:sns:us-east-1:134857759015:clamav-alerts-prod

✅ SNS Subscription:
   Email: admin@company.com
   Status: Pending (requires email confirmation)

✅ S3 Bucket:
   Name: ssm-clamav-logs-prod-134857759015
   Lifecycle: Delete logs after 30 days

✅ SSM Documents (3):
   - ClamAV-Install-AmazonLinux-prod
   - ClamAV-Install-OracleLinux-prod
   - Defender-Configure-Windows-prod

✅ SSM Associations (3):
   - ClamAV-AmazonLinux-prod
   - ClamAV-OracleLinux-prod
   - Defender-Windows-prod
```

### After Deployment

```bash
# Verify all resources created
terraform output resource_names

# Output:
{
  "environment" = "prod"
  "s3_bucket" = "ssm-clamav-logs-prod-134857759015"
  "sns_topic" = "clamav-alerts-prod"
}
```

---

## 🔄 Multi-Environment Resource Names

### Production
```
SNS:  clamav-alerts-prod
S3:   ssm-clamav-logs-prod-134857759015
Docs: ClamAV-Install-AmazonLinux-prod
Assoc: ClamAV-AmazonLinux-prod
```

### Development
```
SNS:  clamav-alerts-dev (or none if create_sns_topic = false)
S3:   ssm-clamav-logs-dev-134857759015
Docs: ClamAV-Install-AmazonLinux-dev
Assoc: ClamAV-AmazonLinux-dev
```

### QA
```
SNS:  clamav-alerts-qa
S3:   ssm-clamav-logs-qa-134857759015
Docs: ClamAV-Install-AmazonLinux-qa
Assoc: ClamAV-AmazonLinux-qa
```

**Note:** Each environment gets completely separate resources.

---

## 💡 Customizing Resource Names

### Custom S3 Bucket Prefix

```hcl
# terraform.tfvars
environment       = "prod"
s3_bucket_prefix  = "my-company-antivirus-logs"

# Creates bucket: my-company-antivirus-logs-prod-134857759015
```

### SNS Topic Naming

SNS topic name is fixed format: `clamav-alerts-{environment}`

If you need different naming, use existing SNS topic:
```hcl
create_sns_topic = false
sns_topic_arn    = "arn:aws:sns:us-east-1:123:my-custom-topic"
```

---

## 🗑️ Cleanup / Deletion

### Delete All Resources

```bash
terraform destroy
```

**This will delete:**
- ✅ SNS topic (if created by Terraform)
- ✅ SNS subscriptions
- ✅ S3 bucket (must be empty first)
- ✅ SSM documents
- ✅ SSM associations

**Note:** If S3 bucket has logs, empty it first:
```bash
aws s3 rm s3://ssm-clamav-logs-prod-134857759015/ --recursive
```

---

## 📊 Resource Tagging

All resources are tagged with:

```hcl
tags = {
  Name        = "{resource-name}"
  Environment = "{environment}"  # prod, dev, qa
  ManagedBy   = "Terraform"      # (where applicable)
  Purpose     = "Antivirus automation"
}
```

**Filter resources by tag:**
```bash
# Find all prod resources
aws resourcegroupstaggingapi get-resources \
  --tag-filters "Key=Environment,Values=prod" \
  --region us-east-1
```

---

## ✅ Summary

| Resource | Naming Format | Example (prod) |
|----------|---------------|----------------|
| **SNS Topic** | `clamav-alerts-{env}` | `clamav-alerts-prod` |
| **S3 Bucket** | `{prefix}-{env}-{account}` | `ssm-clamav-logs-prod-134857759015` |
| **SSM Document** | `ClamAV-Install-{OS}-{env}` | `ClamAV-Install-AmazonLinux-prod` |
| **SSM Association** | `ClamAV-{OS}-{env}` | `ClamAV-AmazonLinux-prod` |

---

**All resource names include the environment to prevent conflicts between dev/qa/prod!** ✅
