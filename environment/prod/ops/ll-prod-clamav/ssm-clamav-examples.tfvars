# Example terraform.tfvars files for different environments

# ===================================
# prod.tfvars
# ===================================
# Use: terraform apply -var-file=prod.tfvars
# 
# environment     = "prod"
# sns_topic_arn   = "arn:aws:sns:us-east-1:134857759015:ll-prod-autheo-web-alerts"
# aws_region      = "us-east-1"


# ===================================
# dev.tfvars
# ===================================
# Use: terraform apply -var-file=dev.tfvars
#
# environment     = "dev"
# sns_topic_arn   = ""  # No alerts in dev
# aws_region      = "us-east-1"


# ===================================
# qa.tfvars
# ===================================
# Use: terraform apply -var-file=qa.tfvars
#
# environment     = "qa"
# sns_topic_arn   = "arn:aws:sns:us-east-1:134857759015:ll-qa-alerts"
# aws_region      = "us-east-1"
