

# Create the S3 bucket for software/scripts using your custom s3-bucket module
module "software_scripts_bucket" {
  source = "../../../modules/s3-bucket" # Relative path to your custom s3-bucket module

  bucket_name      = var.software_scripts_bucket_name
  environment_name = var.environment_name
  acl              = "private" # Keep it private by default, access via IAM policy
  versioning_enabled = true # Good practice for scripts
  server_side_encryption_algorithm = "AES256"
  
  # Ensure public access is blocked for this bucket
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true

  tags = var.tags
}

# Create an IAM policy to allow read access to the software/scripts bucket
module "software_scripts_read_policy" {
  source = "../../../modules/iam-policy" # Relative path to your custom iam-policy module

  name        = "${var.environment_name}-${var.software_scripts_bucket_name}-read-policy"
  description = "Allows read-only access to the ${var.software_scripts_bucket_name} S3 bucket."
  tags        = var.tags
  policy      = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:ListBucket"
        ]
        Resource = [
          module.software_scripts_bucket.bucket_arn,        # Bucket ARN
          "${module.software_scripts_bucket.bucket_arn}/*" # Objects within the bucket
        ]
      }
    ]
  })
}

module "ops_scripts_bucket" {
  source = "../../../modules/s3-bucket" # Relative path to your custom s3-bucket module

  bucket_name      = var.ops_scripts_bucket_name
  environment_name =  "ops"
  acl              = "private" # Keep it private by default, access via IAM policy
  versioning_enabled = true # Good practice for scripts
  server_side_encryption_algorithm = "AES256"
  
  # Ensure public access is blocked for this bucket
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true

  tags = var.tags_ops
}

# Create an IAM policy to allow read access to the software/scripts bucket
module "ops_scripts_read_policy" {
  source = "../../../modules/iam-policy" # Relative path to your custom iam-policy module

  name        = "ops-${var.ops_scripts_bucket_name}-read-policy"
  description = "Allows read-only access to the ${var.ops_scripts_bucket_name} S3 bucket."
  tags        = var.tags
  policy      = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:ListBucket"
        ]
        Resource = [
          module.ops_scripts_bucket.bucket_arn,        # Bucket ARN
          "${module.ops_scripts_bucket.bucket_arn}/*" # Objects within the bucket
        ]
      }
    ]
  })
}

