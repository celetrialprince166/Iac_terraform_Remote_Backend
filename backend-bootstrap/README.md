# Terraform Backend Bootstrap

This directory contains a one-time setup configuration to create the AWS resources required for Terraform remote state management:

- **S3 Bucket**: Stores Terraform state files with versioning and encryption
- **DynamoDB Table**: Provides state locking to prevent concurrent modifications

## Prerequisites

- AWS CLI configured with appropriate credentials
- Terraform v1.0.0 or higher installed
- AWS permissions to create S3 buckets and DynamoDB tables

## Usage

### Step 1: Customize Variables (Optional)

Edit `variables.tf` or create `terraform.tfvars`:

```hcl
state_bucket_name    = "my-unique-terraform-state-bucket"
dynamodb_table_name  = "terraform-state-locks"
region               = "eu-west-1"
```

**Important**: S3 bucket names must be globally unique across all AWS accounts.

### Step 2: Initialize and Apply

```bash
cd backend-bootstrap/
terraform init
terraform plan
terraform apply
```

Review the plan and type `yes` to create the resources.

### Step 3: Note the Outputs

After successful creation, Terraform will display outputs including:

```
s3_bucket_name       = "your-bucket-name"
dynamodb_table_name  = "terraform-state-locks"
backend_configuration = "..."
```

Copy the `backend_configuration` output.

### Step 4: Configure Main Backend

1. Navigate back to the root directory: `cd ..`
2. Open `backend.tf`
3. Uncomment the `backend "s3"` block
4. Update with values from the bootstrap outputs
5. Run `terraform init` to migrate state to S3

## What Gets Created

### S3 Bucket Features
- ✅ Versioning enabled (state history and rollback)
- ✅ Server-side encryption (AES-256)
- ✅ Public access blocked (security)
- ✅ Lifecycle policy (deletes versions older than 30 days)

### DynamoDB Table Features
- ✅ Pay-per-request billing (cost-effective)
- ✅ Server-side encryption
- ✅ Point-in-time recovery
- ✅ Partition key: `LockID` (required by Terraform)

## Cost Considerations

- **S3 Storage**: ~$0.023 per GB per month (minimal cost for state files)
- **DynamoDB**: Pay-per-request pricing (typically <$1/month for small teams)
- **Estimated Monthly Cost**: <$5 for typical usage

## Cleanup (DANGEROUS)

⚠️ **Warning**: Only destroy these resources if you're completely done with the project.
Deleting the state bucket will cause loss of infrastructure state!

```bash
# Remove all state file versions from S3 first
aws s3 rm s3://your-bucket-name --recursive
aws s3api delete-objects --bucket your-bucket-name --delete "$(aws s3api list-object-versions --bucket your-bucket-name --query '{Objects: Versions[].{Key:Key,VersionId:VersionId}}')"

# Then destroy
terraform destroy
```

## Troubleshooting

### Error: Bucket name already exists
S3 bucket names are globally unique. Change `state_bucket_name` in `variables.tf`.

### Error: Insufficient permissions
Ensure your AWS credentials have these permissions:
- `s3:CreateBucket`, `s3:PutBucketVersioning`, etc.
- `dynamodb:CreateTable`, `dynamodb:DescribeTable`

### State file backup
The bootstrap configuration uses local state. Back it up:
```bash
cp terraform.tfstate terraform.tfstate.backup
```
