# =============================================================================
# TERRAFORM ROOT MODULE - MAIN CONFIGURATION
# =============================================================================
#
# DESCRIPTION:
#   This is the root module that orchestrates the deployment of AWS
#   infrastructure using child modules. It wires together the VPC,
#   Security, and Compute modules to create a complete environment.
#
# ARCHITECTURE OVERVIEW:
#   ┌─────────────────────────────────────────────────────────────────────────┐
#   │                           Root Module (main.tf)                          │
#   │                                                                          │
#   │  ┌─────────────────┐  ┌─────────────────┐  ┌─────────────────────────┐  │
#   │  │   VPC Module    │  │ Security Module │  │    Compute Module       │  │
#   │  │                 │  │                 │  │                         │  │
#   │  │  • VPC          │  │  • Security     │  │  • EC2 Instance         │  │
#   │  │  • Subnet       │──│    Group        │──│  • SSH Key Pair         │  │
#   │  │  • IGW          │  │                 │  │  • AMI Lookup           │  │
#   │  │  • Route Table  │  │                 │  │                         │  │
#   │  └─────────────────┘  └─────────────────┘  └─────────────────────────┘  │
#   │           │                   │                       │                  │
#   │           └───────────────────┴───────────────────────┘                  │
#   │                              │                                           │
#   │                     Module Dependencies                                  │
#   │              VPC → Security → Compute                                    │
#   └─────────────────────────────────────────────────────────────────────────┘
#
# MODULE DEPENDENCY FLOW:
#   1. VPC Module creates network infrastructure (VPC, Subnet, IGW)
#   2. Security Module creates security group in the VPC
#   3. Compute Module launches EC2 in the subnet with security group
#
# USAGE:
#   1. Configure variables in terraform.tfvars:
#        operator_ip = "YOUR_IP/32"
#        owner       = "your-name"
#
#   2. Initialize and apply:
#        terraform init -backend-config=backend.hcl
#        terraform plan
#        terraform apply
#
#   3. Connect to instance:
#        ssh -i terraform-key.pem ec2-user@$(terraform output -raw ec2_public_ip)
#
# AUTHOR: Prince Tetteh Ayiku
# VERSION: 2.0.0 (Modular)
# =============================================================================

# -----------------------------------------------------------------------------
# Local Values
# -----------------------------------------------------------------------------
# Locals define computed values used throughout the configuration.
# They help maintain DRY (Don't Repeat Yourself) principles.
#
# Benefits of using locals:
#   - Single source of truth for repeated values
#   - Cleaner module calls
#   - Easier to update naming conventions
#   - Consistent tagging across all resources
# -----------------------------------------------------------------------------
locals {
  # Combine project name and environment for unique resource naming
  # Example: "iac-dev" for project "iac" in "dev" environment
  name_prefix = "${var.project_name}-${var.environment}"

  # Common tags applied to ALL resources via modules
  # These tags enable:
  #   - Cost allocation and tracking
  #   - Resource organization in AWS Console
  #   - Automation and scripting
  #   - Compliance and governance
  common_tags = {
    Project     = var.project_name      # Project identifier
    Environment = var.environment       # Environment (dev/staging/prod)
    Owner       = var.owner             # Team or individual responsible
    ManagedBy   = "Terraform"           # IaC tool identifier
  }

  # User data script for EC2 instance bootstrapping
  # This script runs once when the instance first launches
  # It installs Apache web server and creates a test page
  user_data_script = <<-EOF
    #!/bin/bash
    # ==========================================================================
    # EC2 User Data Script - Instance Bootstrap
    # ==========================================================================
    # This script runs as root during first boot.
    # Logs: /var/log/cloud-init-output.log
    # ==========================================================================

    set -e  # Exit on any error

    echo "Starting instance bootstrap..."

    # Update system packages
    echo "Updating system packages..."
    yum update -y

    # Install Apache web server
    echo "Installing Apache HTTP Server..."
    yum install -y httpd

    # Start and enable Apache
    echo "Starting Apache service..."
    systemctl start httpd
    systemctl enable httpd

    # Create a test page with instance metadata
    echo "Creating test web page..."
    cat > /var/www/html/index.html << 'HTMLEOF'
    <!DOCTYPE html>
    <html>
    <head>
        <title>Terraform IaC Project</title>
        <style>
            body {
                font-family: 'Segoe UI', Arial, sans-serif;
                background: linear-gradient(135deg, #1a1a2e 0%, #16213e 100%);
                color: #eee;
                display: flex;
                justify-content: center;
                align-items: center;
                min-height: 100vh;
                margin: 0;
            }
            .container {
                text-align: center;
                padding: 40px;
                background: rgba(255,255,255,0.1);
                border-radius: 20px;
                backdrop-filter: blur(10px);
                box-shadow: 0 8px 32px rgba(0,0,0,0.3);
            }
            h1 { color: #00d4ff; margin-bottom: 10px; }
            .terraform { color: #7b42bc; }
            .info { 
                margin-top: 20px; 
                padding: 15px;
                background: rgba(0,0,0,0.2);
                border-radius: 10px;
                font-family: monospace;
            }
            .success { color: #00ff88; }
        </style>
    </head>
    <body>
        <div class="container">
            <h1>🚀 Hello from <span class="terraform">Terraform</span>!</h1>
            <p>Infrastructure as Code Project</p>
            <div class="info">
                <p class="success">✓ EC2 Instance Running</p>
                <p class="success">✓ Apache Web Server Active</p>
                <p class="success">✓ Deployed via Terraform Modules</p>
            </div>
            <p style="margin-top: 20px; color: #888;">
                Project: ${var.project_name} | Environment: ${var.environment}
            </p>
        </div>
    </body>
    </html>
    HTMLEOF

    echo "Bootstrap complete!"
  EOF
}

# =============================================================================
# MODULE: VPC (Network Infrastructure)
# =============================================================================
# Creates the foundational network infrastructure:
#   - VPC with DNS support
#   - Public subnet with auto-assign public IP
#   - Internet Gateway for internet connectivity
#   - Route table with internet route
#
# This module must be created first as other modules depend on it.
# =============================================================================
module "vpc" {
  # Source path to the VPC module
  source = "./modules/vpc"

  # Resource naming prefix (e.g., "iac-dev")
  name_prefix = local.name_prefix

  # Network CIDR configuration
  # VPC: 10.0.0.0/16 = 65,536 IP addresses
  # Subnet: 10.0.1.0/24 = 256 IP addresses (251 usable)
  vpc_cidr_block    = var.vpc_cidr_block
  subnet_cidr_block = var.subnet_cidr_block

  # Availability zone for the subnet
  # Must match the region (e.g., eu-west-1a for eu-west-1)
  availability_zone = var.availability_zone

  # Apply common tags to all VPC resources
  tags = local.common_tags
}

# =============================================================================
# MODULE: Security (Security Groups)
# =============================================================================
# Creates security groups that act as virtual firewalls:
#   - SSH (port 22) restricted to operator IP
#   - HTTP (port 80) open to internet
#   - All outbound traffic allowed
#
# Depends on: VPC module (needs vpc_id)
# =============================================================================
module "security" {
  # Source path to the Security module
  source = "./modules/security"

  # Resource naming prefix
  name_prefix = local.name_prefix

  # VPC ID from the VPC module
  # Security groups are VPC-specific resources
  vpc_id = module.vpc.vpc_id

  # SSH access restriction
  # SECURITY: Restrict to your IP address only!
  # Get your IP: curl ifconfig.me
  # Format: "YOUR_IP/32" (e.g., "203.0.113.25/32")
  ssh_cidr_block = var.operator_ip

  # Description for the security group
  description = "Security group for ${var.project_name} - SSH restricted to operator, HTTP open"

  # Disable HTTPS (not needed for this demo)
  # Set to true if you need port 443
  enable_https = false

  # Apply common tags
  tags = local.common_tags
}

# =============================================================================
# MODULE: Compute (EC2 Instance)
# =============================================================================
# Creates the EC2 instance with:
#   - Auto-generated SSH key pair (4096-bit RSA)
#   - Latest Amazon Linux 2 AMI (via data source)
#   - Encrypted root volume (gp3)
#   - IMDSv2 required (security best practice)
#   - User data script for Apache installation
#
# Depends on: VPC module (subnet_id), Security module (security_group_id)
# =============================================================================
module "compute" {
  # Source path to the Compute module
  source = "./modules/compute"

  # Resource naming prefix
  name_prefix = local.name_prefix

  # Network configuration from VPC module
  # Launch instance in the public subnet
  subnet_id = module.vpc.public_subnet_id

  # Security configuration from Security module
  # Attach the security group to control traffic
  security_group_ids = [module.security.security_group_id]

  # Instance sizing
  # t2.micro: 1 vCPU, 1 GB RAM (Free Tier eligible)
  # t3.micro: 2 vCPU, 1 GB RAM (better performance)
  instance_type = var.instance_type

  # Root volume size in GB
  # Minimum 8 GB for Amazon Linux 2
  root_volume_size = 8

  # User data script for instance bootstrapping
  # Installs Apache and creates a test web page
  user_data = local.user_data_script

  # Apply common tags
  tags = local.common_tags
}
