# environments/dev/storage/variables.tf
# Declares the input variables for the 'dev' storage configuration.

variable "environment_name" {
  description = "The name of the current environment."
  type        = string
  default     = "dev"
}

variable "software_scripts_bucket_name" {
  description = "Name for the S3 bucket storing software/scripts in dev. Must be globally unique."
  type        = string
  default     = "dev-operations-ll" # IMPORTANT: Update with a globally unique name
}

variable "ops_scripts_bucket_name" {
  description = "Name for the S3 bucket storing software/scripts in dev. Must be globally unique."
  type        = string
  default     = "ops-operations-ll" # IMPORTANT: Update with a globally unique name
}
variable "tags" {
  description = "A map of common tags for resources in this environment."
  type        = map(string)
  default = {
    "Project"     = "Autheo"
    "ManagedBy"   = "Terraform"
    "CostCenter"  = "DEV001"
    "environment" = "dev"
  }
}
variable "tags_ops" {
  description = "A map of common tags for resources in this environment."
  type        = map(string)
  default = {
    "Project"     = "Autheo"
    "ManagedBy"   = "Terraform"
    "CostCenter"  = "OPS001"
    "environment" = "OPS"
  }
}
