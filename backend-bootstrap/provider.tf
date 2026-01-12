# =============================================================================
# BACKEND BOOTSTRAP PROVIDER CONFIGURATION
# =============================================================================

terraform {
  required_version = ">= 1.0.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
    null = {
      source  = "hashicorp/null"
      version = "~> 3.0"
    }
  }

  # NOTE: Backend bootstrap uses LOCAL state (no backend block)
  # This is intentional - the S3 backend doesn't exist yet!
  # After creating backend resources, the main configuration will use S3 backend.
}

provider "aws" {
  region = var.region

  default_tags {
    tags = {
      Project     = "terraform-backend-bootstrap"
      Environment = "infrastructure"
      ManagedBy   = "Terraform"
    }
  }
}
