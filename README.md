# Project – Infrastructure as Code with Terraform

**Project Name**: IaC with Terraform (AWS)  
**Author**: Prince Tetteh Ayiku  
**Date**: January 12, 2026

---

## 📌 1. Project Objective

The objective of this project is to use **Terraform** to define and deploy foundational AWS infrastructure using Infrastructure as Code (IaC) principles. This includes configuring a **remote backend** in Amazon S3 with **DynamoDB state locking** to ensure team collaboration and state integrity.

The project demonstrates:
- Infrastructure as Code (IaC) best practices
- Remote state management (S3 + DynamoDB)
- Secure network configuration (VPC, Subnets, Security Groups)
- Compute resource deployment (EC2)
- Automated SSH key management

---

## 🛠️ 2. Task Definition & Approach

I followed the assignment instructions to build a complete infrastructure stack. Here is the breakdown of the implementation:

### 🔹 Infrastructure Components Defined
1.  **VPC**: Created a custom Virtual Private Cloud (`10.0.0.0/16`) to isolate resources.
2.  **Public Subnet**: Defined a public subnet (`10.0.1.0/24`) with `map_public_ip_on_launch = true`.
3.  **Internet Gateway (IGW)**: Attached an IGW to enable internet connectivity for the VPC.
4.  **Route Table**: Configured a public route table to direct traffic (`0.0.0.0/0`) to the Internet Gateway.
5.  **Security Group**: Implemented a firewall with specific rules:
    *   **SSH (22)**: Restricted to my specific operator IP address (via variable).
    *   **HTTP (80)**: Open to the world (`0.0.0.0/0`) for web access.
6.  **Compute (EC2)**: Deployed a **t3.micro** instance running Amazon Linux 2.
    *   Bootstrap script (User Data) installs Apache HTTPD and creates a "Hello from Terraform" page.
7.  **SSH Key Pair**: Automatically generated a secure RSA 4096-bit key pair and saved the private key locally (`terraform-key.pem`).

### 🔹 Remote Backend Configuration (Mandatory)
To replace the default local state, I configured a remote backend:
*   **S3 Bucket**: Stores the `terraform.tfstate` file with versioning enabled for history and rollback.
*   **DynamoDB Table**: Stores the state lock (`LockID`) to prevent concurrent modifications (race conditions).

I created a `backend-bootstrap` module to provision these prerequisites before initializing the main project.

---

## 🚀 3. Usage Instructions

### Prerequisites
*   Terraform v1.5+
*   AWS CLI configured with credentials

### Step 1: Bootstrap Backend
The backend resources (S3 & DynamoDB) must exist first.
```bash
cd backend-bootstrap
terraform init
terraform apply
```

### Step 2: Initialize Main Infrastructure
```bash
cd ..
# Initialize Terraform and configure the remote backend
terraform init
```

### Step 3: Deploy Infrastructure
```bash
# Preview changes
terraform plan

# Apply changes
terraform apply -var="operator_ip=$(curl -s ifconfig.me)/32"
```

### Step 4: Verify & Test
*   **SSH Access**: Use the generated key to connect:
    ```bash
    ssh -i terraform-key.pem ec2-user@<public-ip>
    ```
*   **Web Access**: Open `http://<public-ip>` in a browser to see the test page.

### Step 5: Cleanup
```bash
terraform destroy
```

---

## 📸 4. Evidence of Execution

### ✅ 4.1 Terraform Plan
*Snapshot showing the resource plan before application.*

![Terraform Plan](screenshots/terraform-plan.png)

---

### ✅ 4.2 Terraform Apply (Success)
*Snapshot showing successful creation of resources.*

![Terraform Apply](screenshots/terraform-apply.png)


---

### ✅ 4.3 AWS Console: EC2 Instance


![EC2 Console](screenshots/ec2-console.png)


---

### ✅ 4.4 S3 Backend & DynamoDB Lock
*Evidence of the remote state configuration.*

**S3 Bucket (State File):**
![S3 Backend](screenshots/s3-backend.png)


**DynamoDB Table (Locking):**
![DynamoDB Lock](screenshots/dynamodb-lock.png)screenshots\screenshots\dynamodb-lock.png


---


---

## 💡 5. Lessons Learned

*   **State Locking**: I learned how DynamoDB prevents race conditions by locking the state file during operations.
*   **Security Groups**: Importance of restricting SSH access to a specific IP rather than opening it to `0.0.0.0/0`.
*   **Bootstrapping**: The "chicken and egg" problem of remote state—you need to create the S3 bucket (local state) before you can use it as a backend (remote state).
*   **File Permissions**: Handling sensitive files like private keys (`.pem`) requires strict file permissions (`400`) for SSH to work.

---

**Submission Content**:
*   `main.tf`, `variables.tf`, `outputs.tf`, `provider.tf`, `backend.tf`
*   `backend-bootstrap/` directory
*   Screenshots folder
*   This README documentation

---
