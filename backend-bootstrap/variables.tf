# =============================================================================
# BACKEND BOOTSTRAP VARIABLES
# =============================================================================

variable "state_bucket_name" {
  description = "Name of the S3 bucket for Terraform state (must be globally unique)"
  type        = string
  default     = "terraform-state-iac-project-12345" # CHANGE THIS to make it unique

  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9.-]{1,61}[a-z0-9]$", var.state_bucket_name))
    error_message = "Bucket name must be 3-63 characters, lowercase, numbers, hyphens, and periods only."
  }
}

variable "dynamodb_table_name" {
  description = "Name of the DynamoDB table for state locking"
  type        = string
  default     = "terraform-state-locks"

  validation {
    condition     = can(regex("^[a-zA-Z0-9_.-]+$", var.dynamodb_table_name))
    error_message = "Table name must contain only letters, numbers, underscores, hyphens, and periods."
  }
}

variable "region" {
  description = "AWS region for backend resources"
  type        = string
  default     = "eu-west-1"
}
