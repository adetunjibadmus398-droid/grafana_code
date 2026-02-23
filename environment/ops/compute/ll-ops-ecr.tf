
# Resource to create an ECR repository
resource "aws_ecr_repository" "autheo_did_repo" {
  # The name of the ECR repository.
  # AWS ECR allows repository names to include slashes to create a "namespace" effect.
  name = "autheo/did"


  # Configuration for encryption of images in the repository.
  encryption_configuration {
    # Set the encryption type to KMS for server-side encryption with AWS-managed KMS keys.
    # When encryption_type is "KMS" and 'kms_key' is omitted, ECR uses an AWS-managed
    # service key for encryption, which typically handles its own grants.
    encryption_type = "KMS"
  }

  # Add tags for better resource organization and identification
  tags = {
    Name        = "autheo-did-ecr-repo"
    Project     = "autheo"
    Application = "did"
    ManagedBy   = "Terraform"
  }
}

# Output the repository URL for easy access
output "ecr_repository_url" {
  description = "The URL of the ECR repository"
  value       = aws_ecr_repository.autheo_did_repo.repository_url
}

# Output the repository ARN
output "ecr_repository_arn" {
  description = "The ARN of the ECR repository"
  value       = aws_ecr_repository.autheo_did_repo.arn
}
