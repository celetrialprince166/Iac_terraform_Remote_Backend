# =============================================================================
# BACKEND BOOTSTRAP MODULE
# =============================================================================
# This one-time setup creates the S3 bucket and DynamoDB table required for
# Terraform remote state management. Run this BEFORE configuring the backend
# in your main Terraform configuration.
#
# USAGE:
#   1. cd backend-bootstrap/
#   2. terraform init
#   3. terraform apply
#   4. Note the outputs (bucket name, DynamoDB table name)
#   5. Update ../backend.tf with these values
#   6. cd ../ && terraform init (to migrate state to S3)
# =============================================================================

# -----------------------------------------------------------------------------
# S3 Bucket for Terraform State Storage
# -----------------------------------------------------------------------------
resource "aws_s3_bucket" "terraform_state" {
  bucket = var.state_bucket_name

  # Allow bucket to be destroyed even if it contains objects
  # This is necessary for cleanup, but AWS still requires emptying versioned buckets
  force_destroy = true

  tags = {
    Name        = var.state_bucket_name
    Purpose     = "Terraform state storage"
    Environment = "all"
    ManagedBy   = "Terraform"
  }
}

# Enable versioning to maintain state history and enable rollback
resource "aws_s3_bucket_versioning" "terraform_state" {
  bucket = aws_s3_bucket.terraform_state.id

  versioning_configuration {
    status = "Enabled"
  }
}

# Enable server-side encryption for state files (contains sensitive data)
resource "aws_s3_bucket_server_side_encryption_configuration" "terraform_state" {
  bucket = aws_s3_bucket.terraform_state.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256" # Use AWS-managed keys (or "aws:kms" for KMS)
    }
  }
}

# Block all public access to the state bucket (security best practice)
resource "aws_s3_bucket_public_access_block" "terraform_state" {
  bucket = aws_s3_bucket.terraform_state.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# Lifecycle policy to manage old state versions 
resource "aws_s3_bucket_lifecycle_configuration" "terraform_state" {
  bucket = aws_s3_bucket.terraform_state.id

  rule {
    id     = "delete-old-versions"
    status = "Enabled"

    # Keep the last 30 days of state versions
    noncurrent_version_expiration {
      noncurrent_days = 30
    }
  }
}

# Empty bucket before deletion (required for versioned buckets)
# This resource runs before the bucket is destroyed
resource "null_resource" "empty_bucket" {
  # Only run when bucket is being destroyed
  triggers = {
    bucket_id = aws_s3_bucket.terraform_state.id
  }

  # Empty the bucket by deleting all objects and versions
  provisioner "local-exec" {
    when    = destroy
    command = <<-EOT
      aws s3api delete-objects \
        --bucket ${self.triggers.bucket_id} \
        --delete "$(aws s3api list-object-versions \
          --bucket ${self.triggers.bucket_id} \
          --output json \
          --query '{Objects: Versions[].{Key:Key,VersionId:VersionId}}')" \
        --region eu-west-1 2>/dev/null || true
      
      aws s3api delete-objects \
        --bucket ${self.triggers.bucket_id} \
        --delete "$(aws s3api list-object-versions \
          --bucket ${self.triggers.bucket_id} \
          --output json \
          --query '{Objects: DeleteMarkers[].{Key:Key,VersionId:VersionId}}')" \
        --region eu-west-1 2>/dev/null || true
    EOT
  }

  depends_on = [
    aws_s3_bucket_versioning.terraform_state
  ]
}

# -----------------------------------------------------------------------------
# DynamoDB Table for State Locking
# -----------------------------------------------------------------------------
resource "aws_dynamodb_table" "terraform_locks" {
  name         = var.dynamodb_table_name
  billing_mode = "PAY_PER_REQUEST" # On-demand pricing (no capacity planning)
  hash_key     = "LockID"          # Required partition key name

  # LockID attribute must be a string
  attribute {
    name = "LockID"
    type = "S"
  }

  # Enable server-side encryption
  server_side_encryption {
    enabled = true
  }

  # Enable point-in-time recovery (optional, adds cost but improves durability)
  point_in_time_recovery {
    enabled = true
  }

  tags = {
    Name        = var.dynamodb_table_name
    Purpose     = "Terraform state locking"
    Environment = "all"
    ManagedBy   = "Terraform"
  }
}
