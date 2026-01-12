# =============================================================================
# REMOTE BACKEND CONFIGURATION
# =============================================================================
# This file configures Terraform to store state in AWS S3 with DynamoDB locking.
# Remote state is MANDATORY for team collaboration and production environments.
#
# BENEFITS:
#   - State Locking: Prevents concurrent modifications via DynamoDB
#   - State Versioning: S3 versioning maintains history and enables rollback
#   - Collaboration: Shared state accessible to team members
#   - Security: Encrypted at rest and in transit
#   - Backup: S3 durability (99.999999999%) protects state from loss
#
# PREREQUISITES (must be created BEFORE running terraform init):
#   1. S3 bucket with versioning enabled
#   2. DynamoDB table with partition key "LockID" (String type)
#
# See backend-bootstrap/ directory for automated setup scripts.
# =============================================================================

# IMPORTANT: Uncomment and configure this block AFTER creating backend resources
# The backend block cannot use variables, so values must be hardcoded or passed via:
#   - Backend config file: terraform init -backend-config=backend.hcl
#   - Command-line flags: terraform init -backend-config="bucket=my-bucket"

terraform {
  backend "s3" {
    # ---------------------------------------------------------------------------
    # S3 State Storage Configuration
    # ---------------------------------------------------------------------------
    # bucket: S3 bucket name (must be globally unique across all AWS accounts)
    # key: Path to state file within the bucket (use environment-specific paths)
    # region: AWS region where the S3 bucket was created
    # ---------------------------------------------------------------------------
    bucket = "terraform-state-iac-project-12345"  # CHANGE THIS
    key    = "iac/terraform.tfstate"             # State file path in bucket
    region = "eu-west-1"                         # Must match bucket region

    # ---------------------------------------------------------------------------
    # DynamoDB State Locking Configuration
    # ---------------------------------------------------------------------------
    # Prevents concurrent state modifications by different users/processes
    # Table must have partition key named "LockID" (String type)
    # ---------------------------------------------------------------------------
    dynamodb_table = "terraform-state-locks"     # CHANGE THIS

    # ---------------------------------------------------------------------------
    # Security Configuration
    # ---------------------------------------------------------------------------
    encrypt = true  # Enable server-side encryption (AES-256 or KMS)

    # ---------------------------------------------------------------------------
    # Optional: Additional Security Settings
    # ---------------------------------------------------------------------------
  }
}

# =============================================================================
# BACKEND CONFIGURATION INSTRUCTIONS
# =============================================================================
# STEP 1: Create Backend Resources
#   Run the backend-bootstrap script to create S3 bucket and DynamoDB table:
#     cd backend-bootstrap/
#     terraform init
#     terraform apply
#
# STEP 2: Configure Backend
#   Uncomment the backend block above and update these values:
#     - bucket: Use the S3 bucket name from bootstrap output
#     - dynamodb_table: Use the DynamoDB table name from bootstrap output
#     - region: Match your AWS region
#
# STEP 3: Initialize Backend
#   Run terraform init to migrate state to S3:
#     terraform init
#
# STEP 4: Verify Backend
#   Check S3 bucket for state file and DynamoDB table for lock entries:
#     aws s3 ls s3://your-bucket-name/iac/
#     aws dynamodb scan --table-name terraform-state-locks
#
# MIGRATION WARNING:
#   If you already have local state (terraform.tfstate), terraform init will
#   prompt you to migrate it to S3. Answer "yes" to copy existing state.
# =============================================================================
