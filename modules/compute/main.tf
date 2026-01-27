# =============================================================================
# COMPUTE MODULE - EC2 INSTANCE & SSH KEY PAIR
# =============================================================================
#
# DESCRIPTION:
#   This module creates an EC2 instance with an auto-generated SSH key pair.
#   It uses a dynamic AMI lookup to always deploy the latest Amazon Linux 2.
#
# RESOURCES CREATED:
#   1. tls_private_key  - Generates RSA 4096-bit key pair
#   2. aws_key_pair     - Registers public key with AWS
#   3. local_file       - Saves private key to terraform-key.pem
#   4. aws_instance     - EC2 instance with security hardening
#
# ARCHITECTURE:
#   ┌─────────────────────────────────────────────────────────────────────┐
#   │                        EC2 Instance                                  │
#   │  ┌───────────────────────────────────────────────────────────────┐  │
#   │  │  Amazon Linux 2 (Latest via Data Source)                      │  │
#   │  │                                                                │  │
#   │  │  Instance Type: var.instance_type (default: t2.micro)         │  │
#   │  │  Root Volume: gp3, encrypted, var.root_volume_size GB         │  │
#   │  │                                                                │  │
#   │  │  Security Features:                                           │  │
#   │  │    ✓ IMDSv2 Required (prevents SSRF attacks)                  │  │
#   │  │    ✓ Encrypted root volume                                    │  │
#   │  │    ✓ 4096-bit RSA SSH key                                     │  │
#   │  │    ✓ Security group controlled access                         │  │
#   │  └───────────────────────────────────────────────────────────────┘  │
#   │                              │                                       │
#   │                     SSH Key: terraform-key.pem                       │
#   │                     User: ec2-user                                   │
#   └─────────────────────────────────────────────────────────────────────┘
#
# USAGE:
#   module "compute" {
#     source = "./modules/compute"
#
#     name_prefix        = "myproject-dev"
#     subnet_id          = module.vpc.public_subnet_id
#     security_group_ids = [module.security.security_group_id]
#     instance_type      = "t2.micro"
#     root_volume_size   = 8
#
#     user_data = <<-EOF
#       #!/bin/bash
#       yum update -y
#       yum install -y httpd
#       systemctl start httpd
#     EOF
#
#     tags = {
#       Environment = "dev"
#       Project     = "myproject"
#     }
#   }
#
# SSH ACCESS:
#   ssh -i terraform-key.pem ec2-user@<public-ip>
#
# AUTHOR: Prince Tetteh Ayiku
# VERSION: 1.0.0
# =============================================================================

# -----------------------------------------------------------------------------
# SSH Key Pair Generation
# -----------------------------------------------------------------------------
# Generates an RSA key pair for SSH authentication to EC2 instances.
# This is a Terraform-managed alternative to manually creating keys.
#
# Key Generation Process:
#   1. tls_private_key generates RSA key pair in memory
#   2. aws_key_pair uploads public key to AWS
#   3. local_file saves private key to disk
#
# Security Considerations:
#   - Private key is stored in Terraform state (mark as sensitive)
#   - Use 4096-bit RSA for strong encryption
#   - In production, consider pre-generated keys or AWS Secrets Manager
#   - Never commit private keys to version control
# -----------------------------------------------------------------------------

# Generate RSA private key using the TLS provider
# This creates both private and public keys in memory
resource "tls_private_key" "this" {
  # RSA is widely supported and secure
  # Other options: ECDSA (faster, smaller keys) or ED25519 (most modern)
  algorithm = "RSA"

  # 4096-bit provides strong encryption
  # 2048 is minimum recommended, 4096 is more secure
  # Larger keys are slower but more resistant to brute force
  rsa_bits = 4096
}

# Register the public key with AWS as a key pair
# This allows EC2 to inject the public key into instances
resource "aws_key_pair" "this" {
  # Key pair name - must be unique in the region
  # Used when launching instances to specify which key to use
  key_name = "${var.name_prefix}-key"

  # Public key in OpenSSH format
  # AWS stores this and injects it into ~/.ssh/authorized_keys on launch
  public_key = tls_private_key.this.public_key_openssh

  tags = merge(var.tags, {
    Name        = "${var.name_prefix}-key"
    Description = "SSH key pair for ${var.name_prefix} instances"
  })
}

# Save the private key to a local file
# This allows SSH access: ssh -i terraform-key.pem ec2-user@<ip>
resource "local_file" "private_key" {
  # Private key in PEM format (standard for SSH)
  content = tls_private_key.this.private_key_pem

  # Save to project root directory
  # Using path.root ensures consistent location regardless of module path
  filename = "${path.root}/terraform-key.pem"

  # Set restrictive permissions (required by SSH)
  # 0400 = read-only for owner, no access for group/others
  # SSH will refuse to use keys with less restrictive permissions
  file_permission = "0400"
}

# -----------------------------------------------------------------------------
# AMI Data Source - Latest Amazon Linux 2
# -----------------------------------------------------------------------------
# Dynamically fetches the latest Amazon Linux 2 AMI ID instead of hardcoding.
# This ensures you always use the most recent, patched version.
#
# Benefits:
#   - Always get latest security patches
#   - Works across regions without modification
#   - No manual AMI ID updates needed
#   - Consistent, reproducible deployments
#
# AMI Selection Criteria:
#   - Owner: amazon (official AWS AMIs)
#   - Name pattern: amzn2-ami-hvm-*-x86_64-gp2
#   - Virtualization: HVM (Hardware Virtual Machine)
#   - Root device: EBS (Elastic Block Store)
#   - Most recent: Yes (latest available)
# -----------------------------------------------------------------------------
data "aws_ami" "amazon_linux_2" {
  # Get the most recent AMI matching the filters
  # Without this, Terraform would fail if multiple AMIs match
  most_recent = true

  # Only consider AMIs owned by Amazon
  # This ensures we get official, trusted images
  owners = ["amazon"]

  # Filter by AMI name pattern
  # amzn2-ami-hvm-*-x86_64-gp2 matches Amazon Linux 2 with:
  #   - HVM virtualization
  #   - x86_64 architecture
  #   - GP2 root volume
  filter {
    name   = "name"
    values = ["amzn2-ami-hvm-*-x86_64-gp2"]
  }

  # Filter by virtualization type
  # HVM (Hardware Virtual Machine) provides better performance than PV
  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }

  # Filter by root device type
  # EBS provides persistent storage (survives stop/start)
  filter {
    name   = "root-device-type"
    values = ["ebs"]
  }

  # Filter by architecture
  # x86_64 is standard for most workloads
  # Use arm64 for Graviton instances (better price/performance)
  filter {
    name   = "architecture"
    values = ["x86_64"]
  }
}

# -----------------------------------------------------------------------------
# EC2 Instance
# -----------------------------------------------------------------------------
# The EC2 instance is a virtual server in AWS.
#
# Configuration Highlights:
#   - Uses latest Amazon Linux 2 AMI (via data source)
#   - Configurable instance type (default: t2.micro for Free Tier)
#   - Encrypted root volume (gp3 for better performance)
#   - IMDSv2 required (security best practice)
#   - Auto-generated SSH key pair
#   - Optional user data script for bootstrapping
#
# Instance Metadata Service (IMDS):
#   IMDSv2 is required to prevent SSRF (Server-Side Request Forgery) attacks.
#   IMDSv1 allowed simple HTTP GET requests to 169.254.169.254, which could
#   be exploited if an attacker could make the instance send HTTP requests.
#   IMDSv2 requires a session token, making such attacks much harder.
# -----------------------------------------------------------------------------
resource "aws_instance" "this" {
  # AMI ID from data source - always uses latest Amazon Linux 2
  ami = data.aws_ami.amazon_linux_2.id

  # Instance type determines CPU, memory, and network performance
  # t2.micro: 1 vCPU, 1 GB RAM (Free Tier eligible)
  # t3.micro: 2 vCPU, 1 GB RAM (better performance, Free Tier in some regions)
  instance_type = var.instance_type

  # Place instance in the specified subnet
  # This determines the VPC, availability zone, and network configuration
  subnet_id = var.subnet_id

  # Attach security groups (firewall rules)
  # Use vpc_security_group_ids for VPC instances (not security_groups)
  # security_groups attribute is deprecated for VPC
  vpc_security_group_ids = var.security_group_ids

  # SSH key pair for authentication
  # The public key is injected into ~/.ssh/authorized_keys
  key_name = aws_key_pair.this.key_name

  # ---------------------------------------------------------------------------
  # Instance Metadata Service (IMDS) Configuration
  # ---------------------------------------------------------------------------
  # IMDSv2 provides enhanced security for instance metadata access.
  #
  # Why Require IMDSv2:
  #   - Prevents SSRF attacks that could steal IAM credentials
  #   - Requires session-based authentication (PUT then GET)
  #   - Recommended by AWS security best practices
  #   - Required for some compliance frameworks (CIS, SOC2)
  #
  # http_tokens = "required" enforces IMDSv2
  # http_put_response_hop_limit = 1 prevents token forwarding
  # ---------------------------------------------------------------------------
  metadata_options {
    # Enable the metadata service endpoint
    http_endpoint = "enabled"

    # Require IMDSv2 tokens (more secure than IMDSv1)
    # "optional" allows both v1 and v2, "required" enforces v2 only
    http_tokens = "required"

    # Limit token forwarding to prevent container escapes
    # 1 = token can only be used by the instance itself
    # 2 = token can be forwarded once (e.g., to containers)
    http_put_response_hop_limit = 1
  }

  # ---------------------------------------------------------------------------
  # Root Block Device Configuration
  # ---------------------------------------------------------------------------
  # Configures the root EBS volume for the instance.
  #
  # Volume Types:
  #   - gp3: General Purpose SSD (recommended, better price/performance)
  #   - gp2: Previous generation GP SSD
  #   - io1/io2: Provisioned IOPS for high-performance workloads
  #   - st1: Throughput optimized HDD for big data
  #   - sc1: Cold HDD for infrequent access
  #
  # Encryption:
  #   Always encrypt root volumes in production for:
  #   - Data at rest protection
  #   - Compliance requirements (HIPAA, PCI-DSS, etc.)
  #   - Snapshot encryption (encrypted volumes = encrypted snapshots)
  # ---------------------------------------------------------------------------
  root_block_device {
    # Volume type - gp3 offers better baseline performance than gp2
    # gp3: 3,000 IOPS and 125 MB/s baseline (configurable up to 16,000 IOPS)
    volume_type = "gp3"

    # Volume size in GB
    # Minimum 8 GB for Amazon Linux 2, adjust based on application needs
    volume_size = var.root_volume_size

    # Enable encryption using AWS-managed key (aws/ebs)
    # For custom KMS key, add kms_key_id parameter
    encrypted = true

    # Delete volume when instance is terminated
    # Set to false if you need to preserve data after termination
    delete_on_termination = true

    # Volume tags (inherited from instance tags plus additional)
    tags = merge(var.tags, {
      Name = "${var.name_prefix}-root-volume"
    })
  }

  # ---------------------------------------------------------------------------
  # User Data Script (Optional)
  # ---------------------------------------------------------------------------
  # User data runs once at instance launch for bootstrapping.
  #
  # Common Uses:
  #   - Install packages (yum, apt)
  #   - Configure services
  #   - Download application code
  #   - Set up monitoring agents
  #
  # Best Practices:
  #   - Keep scripts idempotent (safe to run multiple times)
  #   - Log output to /var/log/user-data.log
  #   - Use cloud-init for complex configurations
  #   - Consider using AWS Systems Manager for configuration management
  #
  # Viewing User Data Logs:
  #   sudo cat /var/log/cloud-init-output.log
  # ---------------------------------------------------------------------------
  user_data = var.user_data != "" ? var.user_data : null

  # Instance tags
  tags = merge(var.tags, {
    Name        = "${var.name_prefix}-ec2"
    Description = "EC2 instance for ${var.name_prefix}"
  })

  # Ensure key pair is created before launching instance
  # This explicit dependency prevents race conditions
  depends_on = [aws_key_pair.this]
}
