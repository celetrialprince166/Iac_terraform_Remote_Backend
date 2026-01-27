# 📋 Project Deliverables Checklist

## Project: Infrastructure as Code with Terraform

**Date**: _____________  
**Name**: _____________

---

## ✅ Required Files (Code)

- [x] **main.tf** - Core infrastructure resources
  - [x] VPC with DNS support
  - [x] Public subnet
  - [x] Internet Gateway
  - [x] Route table with internet route
  - [x] Route table association
  - [x] Security group (SSH restricted, HTTP open)
  - [x] SSH key pair generation
  - [x] AMI data source (dynamic)
  - [x] EC2 instance (t2.micro)

- [x] **variables.tf** - Input variables
  - [x] project_name
  - [x] region
  - [x] vpc_cidr_block
  - [x] subnet_cidr_block
  - [x] availability_zone
  - [x] operator_ip (required for SSH security)
  - [x] All variables have types
  - [x] All variables have descriptions
  - [x] Validation rules added

- [x] **outputs.tf** - Output values
  - [x] VPC and subnet information
  - [x] EC2 instance details
  - [x] Public IP address
  - [x] SSH connection command
  - [x] HTTP URL

- [x] **provider.tf** - Terraform and provider configuration
  - [x] Terraform version constraint (>= 1.0.0)
  - [x] AWS provider version pinned (~> 6.0)
  - [x] TLS provider for key generation
  - [x] Local provider for file operations
  - [x] Default tags configured

- [x] **backend.tf** - Remote state configuration
  - [x] S3 backend configuration template
  - [x] DynamoDB state locking
  - [x] Detailed setup instructions

---

## ✅ Backend Bootstrap (Mandatory)

- [x] **backend-bootstrap/** directory created
  - [x] main.tf - S3 bucket and DynamoDB table
  - [x] variables.tf - Backend configuration variables
  - [x] outputs.tf - Backend resource outputs
  - [x] provider.tf - Provider configuration
  - [x] README.md - Bootstrap instructions

---

## ✅ Documentation Files

- [x] **README.md** - Complete project documentation
  - [x] Architecture overview
  - [x] Prerequisites
  - [x] Setup instructions
  - [x] Usage guide
  - [x] Troubleshooting section
  - [x] Security best practices

- [x] **QUICKSTART.md** - Condensed getting started guide

- [x] **REVIEW_SUMMARY.md** - Code review and improvements

- [x] **terraform.tfvars.example** - Variable template

- [x] **.gitignore** - Prevents committing sensitive files

- [x] **.cursor/rules/terraform-iac.mdc** - Project rules

---

## 📸 Screenshots Required

Create a `screenshots/` directory and capture:

### Phase 1: Backend Setup
- [ ] `backend-bootstrap/` terraform plan output
- [ ] `backend-bootstrap/` terraform apply completion
- [ ] AWS Console: S3 bucket created
- [ ] AWS Console: DynamoDB table created
- [ ] S3 bucket properties (versioning enabled)

### Phase 2: Infrastructure Deployment
- [ ] `terraform init` output showing backend configuration
- [ ] `terraform plan` output (full output or summary)
- [ ] `terraform apply` completion message
- [ ] `terraform output` showing all values

### Phase 3: AWS Console Verification
- [ ] EC2 instance running in AWS Console
- [ ] EC2 instance details page
- [ ] VPC created with correct CIDR
- [ ] Public subnet created
- [ ] Internet Gateway attached
- [ ] Route table with internet route
- [ ] Security group rules (SSH restricted, HTTP open)
- [ ] Key pair listed in EC2 console

### Phase 4: Connectivity Testing
- [ ] SSH connection successful (terminal screenshot)
- [ ] `curl ifconfig.me` from EC2 instance (shows public IP)
- [ ] (Optional) Web server running - browser accessing HTTP URL

### Phase 5: State Verification
- [ ] S3 bucket containing terraform.tfstate file
- [ ] State file details (size, last modified)
- [ ] DynamoDB table (empty when not locked)
- [ ] DynamoDB table during apply (showing lock)

### Phase 6: Destruction
- [ ] `terraform plan -destroy` output
- [ ] `terraform destroy` confirmation prompt
- [ ] `terraform destroy` completion
- [ ] AWS Console showing no EC2 instances
- [ ] (Optional) Backend cleanup: `terraform destroy` in backend-bootstrap/

---

## 🔍 Code Quality Checklist

- [x] All `.tf` files formatted with `terraform fmt`
- [x] Configuration validated with `terraform validate`
- [x] No hardcoded credentials or secrets
- [x] SSH access restricted to operator IP (NOT 0.0.0.0/0)
- [x] Industry-standard comments throughout
- [x] Variable validation rules in place
- [x] Outputs properly documented
- [x] Resource naming consistent (lowercase with hyphens)
- [x] Tags applied to all resources
- [x] Remote backend configured (S3 + DynamoDB)

---

## 🛡️ Security Checklist

- [x] SSH restricted to specific IP (via `operator_ip` variable)
- [x] HTTP open only on port 80 (as required)
- [x] No credentials in code
- [x] State files in `.gitignore`
- [x] Private keys in `.gitignore`
- [x] S3 bucket versioning enabled
- [x] S3 bucket encryption enabled
- [x] S3 public access blocked
- [x] DynamoDB encryption enabled
- [x] terraform.tfvars in `.gitignore`

---

## 📝 Testing Verification

Run these commands and verify success:

- [ ] `terraform fmt -check` - Returns no changes needed
- [ ] `terraform validate` - Returns "Success! The configuration is valid."
- [ ] `terraform plan` - Shows resources to be created
- [ ] `terraform apply` - Creates all resources successfully
- [ ] SSH connection works: `ssh -i terraform-key.pem ec2-user@<ip>`
- [ ] HTTP URL accessible (if web server installed)
- [ ] `terraform state list` - Shows all resources
- [ ] State file exists in S3 bucket
- [ ] `terraform destroy` - Removes all resources successfully

---

## 📦 GitHub Repository Requirements

Your repository should contain:

### ✅ Committed Files
- [ ] All `.tf` files
- [ ] `.terraform.lock.hcl`
- [ ] README.md and other documentation
- [ ] terraform.tfvars.example
- [ ] .gitignore
- [ ] .cursor/rules/terraform-iac.mdc
- [ ] backend-bootstrap/ directory
- [ ] screenshots/ directory with all required images

### ❌ Never Commit
- [ ] Verify terraform.tfvars is NOT committed
- [ ] Verify *.tfstate* files are NOT committed
- [ ] Verify terraform-key.pem is NOT committed
- [ ] Verify .terraform/ directory is NOT committed

---

## 🎯 Final Submission

Before submitting, verify:

1. [ ] GitHub repository is public (or accessible to reviewers)
2. [ ] README.md is visible and formatted correctly
3. [ ] All screenshots are in `screenshots/` directory
4. [ ] Screenshots are named descriptively (e.g., `01-terraform-plan.png`)
5. [ ] Code is properly formatted and commented
6. [ ] No sensitive information in any files
7. [ ] Repository includes this checklist (completed)

---

## 📊 Evidence Summary

### Proof of Backend Configuration
- Location: S3 bucket `terraform-state-iac-project-12345` 
- Region: `eu-west-1`
- DynamoDB table: `terraform-state-locks`
- Screenshot files: `screenshots/s3-bucket.png`, `screenshots/dynamodb-table.png`

### Proof of Infrastructure Deployment

- Screenshot files: `screenshots/ec2-console.png`, `screenshots/ssh-connection.png`

### Proof of Successful Operations
- Plan screenshot: `screenshots/terraform-plan.png`
- Apply screenshot: `screenshots/terraform-apply.png`
- Destroy screenshot: `screenshots/terraform-destroy.png`

---



## ✅ Sign-off

I confirm that:
- [ ] All code is my own work (or properly attributed)
- [ ] No sensitive information is committed to Git
- [ ] All resources were successfully created and destroyed
- [ ] Screenshots are authentic and unaltered
- [ ] Backend configuration is working properly
- [ ] Security best practices have been followed

**Signature**: _________________ **Date**: _________________

---

## 📚 References Used

List any documentation or resources you referenced:
- [ ] Terraform AWS Provider Documentation
- [ ] AWS Free Tier Documentation
- [ ] Project README.md
- [ ] Cursor Rules (terraform-iac.mdc)

---

**Completion Date**: _________________  
**Total Time Spent**: _________ hours

**Reviewer**: _________________  
**Review Date**: _________________  
**Status**: ⬜ Approved / ⬜ Revisions Needed
