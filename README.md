# Project – Infrastructure as Code with Terraform

**Project Name**: IaC with Terraform (AWS)  
**Author**: Prince Tetteh Ayiku  
**Date**: January 2026

---

## 📌 1. Project Objective

The objective of this project is to use **Terraform** to define and deploy foundational AWS infrastructure using Infrastructure as Code (IaC) principles. This includes configuring a **remote backend** in Amazon S3 with **DynamoDB state locking** to ensure team collaboration and state integrity.

The project demonstrates:
- Infrastructure as Code (IaC) best practices
- **Modular Terraform architecture** (VPC, Security, Compute modules)
- Remote state management (S3 + DynamoDB)
- Secure network configuration (VPC, Subnets, Security Groups)
- Compute resource deployment (EC2)
- Automated SSH key management
- **Industry-standard backend bootstrap** (Bash script)

---

## 🛠️ 2. Task Definition & Approach

I followed the assignment instructions to build a complete infrastructure stack using a **modular architecture**. Here is the breakdown of the implementation:

### 🔹 Infrastructure Components Defined

#### Module: VPC (`modules/vpc/`)
1.  **VPC**: Created a custom Virtual Private Cloud (`10.0.0.0/16`) to isolate resources.
2.  **Public Subnet**: Defined a public subnet (`10.0.1.0/24`) with `map_public_ip_on_launch = true`.
3.  **Internet Gateway (IGW)**: Attached an IGW to enable internet connectivity for the VPC.
4.  **Route Table**: Configured a public route table to direct traffic (`0.0.0.0/0`) to the Internet Gateway.

#### Module: Security (`modules/security/`)
5.  **Security Group**: Implemented a firewall with specific rules:
    *   **SSH (22)**: Restricted to operator IP address (via variable).
    *   **HTTP (80)**: Open to the world (`0.0.0.0/0`) for web access.

#### Module: Compute (`modules/compute/`)
6.  **Compute (EC2)**: Deployed a **t2.micro** instance running Amazon Linux 2.
    *   Bootstrap script (User Data) installs Apache HTTPD and creates a styled "Hello from Terraform" page.
    *   **IMDSv2 enforced** for enhanced security.
    *   **Encrypted root volume** (gp3).
7.  **SSH Key Pair**: Automatically generated a secure RSA 4096-bit key pair and saved the private key locally (`terraform-key.pem`).

### 🔹 Remote Backend Configuration (Mandatory)
To replace the default local state, I configured a remote backend:
*   **S3 Bucket**: Stores the `terraform.tfstate` file with versioning enabled for history and rollback.
*   **DynamoDB Table**: Stores the state lock (`LockID`) to prevent concurrent modifications (race conditions).

I created a **Bash bootstrap script** (`scripts/bootstrap-backend.sh`) to provision these prerequisites—this is the industry-standard approach that avoids the chicken-and-egg problem.

### 🏗️ Architecture Diagram

*High-level AWS architecture mirroring the Terraform codebase (VPC + public subnet + IGW + route table + security group + single EC2 web server, plus S3/DynamoDB remote state).*

![Architecture Diagram](screenshots/archdiagram.png)

---

## 📁 3. Project Structure

```
Iac_terraform/
├── main.tf                      # Root module - orchestrates all modules
├── variables.tf                 # Root input variables
├── outputs.tf                   # Root outputs
├── provider.tf                  # AWS provider configuration
├── backend.tf                   # S3 remote backend configuration
├── backend.hcl.example          # Backend config template
├── terraform.tfvars.example     # Variables template
│
├── modules/                     # Reusable Terraform modules
│   ├── vpc/                     # Network infrastructure
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   └── outputs.tf
│   ├── security/                # Security groups
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   └── outputs.tf
│   └── compute/                 # EC2 instance & SSH key
│       ├── main.tf
│       ├── variables.tf
│       └── outputs.tf
│
├── scripts/                     # Automation scripts
│   └── bootstrap-backend.sh     # Creates S3 bucket & DynamoDB table
│
├── docs/                        # Documentation
│   ├── ARCHITECTURE.md
│   ├── SETUP_GUIDE.md
│   ├── BACKEND_SETUP.md
│   └── MODULES.md
│
└── screenshots/                 # Evidence screenshots
```

---

## 🚀 4. Usage Instructions

### Prerequisites
*   Terraform v1.5+
*   AWS CLI configured with credentials
*   Bash shell (Git Bash on Windows)

### Step 1: Bootstrap Backend (One-Time)
The backend resources (S3 & DynamoDB) must exist first. Use the bootstrap script:
```bash
# Make script executable (Linux/macOS)
chmod +x scripts/bootstrap-backend.sh

# Run bootstrap
./scripts/bootstrap-backend.sh
```

This creates the S3 bucket and DynamoDB table, and generates `backend.hcl`.

### Step 2: Configure Variables
```bash
# Copy the example file
cp terraform.tfvars.example terraform.tfvars

# Edit with your values (especially operator_ip)
# Get your IP: curl ifconfig.me
```

### Step 3: Initialize Terraform
```bash
# Initialize with backend configuration
terraform init -backend-config=backend.hcl
```

### Step 4: Deploy Infrastructure
```bash
# Preview changes
terraform plan

# Apply changes
terraform apply
```

### Step 5: Verify & Test
*   **SSH Access**: Use the generated key to connect:
    ```bash
    ssh -i terraform-key.pem ec2-user@$(terraform output -raw ec2_public_ip)
    ```
*   **Web Access**: Open `http://<public-ip>` in a browser to see the test page.

### Step 6: Cleanup
```bash
terraform destroy
```

---

## 📸 5. Evidence of Execution

### ✅ 5.1 Terraform Plan
*Snapshot showing the resource plan before application.*

![Terraform Plan](screenshots/terraform-plan.png)

---

### ✅ 5.2 Terraform Apply (Success)
*Snapshot showing successful creation of resources.*

![Terraform Apply](screenshots/terraform-apply.png)


---

### ✅ 5.3 AWS Console: EC2 Instance


![EC2 Console](screenshots/ec2-console.png)


---

### ✅ 5.4 S3 Backend & DynamoDB Lock
*Evidence of the remote state configuration.*

**S3 Bucket (State File):**
![S3 Backend](screenshots/s3-backend.png)


**DynamoDB Table (Locking):**
![DynamoDB Lock](screenshots/dynamodb-lock.png)


---


---

## 💡 6. Lessons Learned

*   **State Locking**: I learned how DynamoDB prevents race conditions by locking the state file during operations.
*   **Security Groups**: Importance of restricting SSH access to a specific IP rather than opening it to `0.0.0.0/0`.
*   **Bootstrapping**: The "chicken and egg" problem of remote state—solved using a Bash script (industry-standard approach) instead of Terraform to create the backend resources.
*   **Modular Architecture**: Breaking infrastructure into reusable modules (VPC, Security, Compute) improves maintainability and follows DRY principles.
*   **File Permissions**: Handling sensitive files like private keys (`.pem`) requires strict file permissions (`400`) for SSH to work.
*   **IMDSv2**: Enforcing Instance Metadata Service v2 prevents SSRF attacks on EC2 instances.

---

## 📦 7. Submission Content

| Item | Description |
|------|-------------|
| `main.tf` | Root module orchestrating VPC, Security, and Compute modules |
| `variables.tf` | Input variables with validation rules |
| `outputs.tf` | Output values for deployed resources |
| `provider.tf` | AWS provider configuration with default tags |
| `backend.tf` | S3 remote backend configuration |
| `modules/` | Reusable Terraform modules (vpc, security, compute) |
| `scripts/` | Backend bootstrap Bash script |
| `docs/` | Comprehensive documentation |
| `screenshots/` | Evidence of successful deployment |
| `README.md` | This documentation |





---

*Project completed as part of DevOps Infrastructure as Code coursework.*
