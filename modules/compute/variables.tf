# =============================================================================
# COMPUTE MODULE - INPUT VARIABLES
# =============================================================================
#
# This file defines all input variables for the Compute module.
# Variables control EC2 instance configuration, sizing, and bootstrapping.
#
# VARIABLE CATEGORIES:
#   1. Naming       - Resource naming prefix
#   2. Network      - Subnet and security group configuration
#   3. Compute      - Instance type and volume size
#   4. Bootstrap    - User data script
#   5. Tagging      - Additional tags for resources
#
# FREE TIER CONSIDERATIONS:
#   - t2.micro: 750 hours/month free (12 months)
#   - t3.micro: Free in some regions
#   - 30 GB EBS storage free
#   - Always check current Free Tier limits
#
# =============================================================================

# -----------------------------------------------------------------------------
# Naming Configuration
# -----------------------------------------------------------------------------

variable "name_prefix" {
  description = <<-EOT
    Prefix for all resource names created by this module.
    
    This prefix is used for consistent naming across:
      - EC2 instance
      - SSH key pair
      - Root volume
    
    Naming Convention:
      EC2 Instance: {name_prefix}-ec2
      Key Pair:     {name_prefix}-key
      Root Volume:  {name_prefix}-root-volume
    
    Examples:
      - "myproject-dev"   → myproject-dev-ec2
      - "webapp-staging"  → webapp-staging-ec2
      - "iac-prod"        → iac-prod-ec2
  EOT
  type        = string

  validation {
    condition     = length(var.name_prefix) > 0 && length(var.name_prefix) <= 32
    error_message = "Name prefix must be between 1 and 32 characters."
  }
}

# -----------------------------------------------------------------------------
# Network Configuration
# -----------------------------------------------------------------------------

variable "subnet_id" {
  description = <<-EOT
    ID of the subnet where the EC2 instance will be launched.
    
    The subnet determines:
      - VPC the instance belongs to
      - Availability Zone placement
      - Whether instance gets public IP (if subnet has map_public_ip_on_launch)
      - Network routing (public vs private)
    
    For Public Access:
      Use a public subnet (has route to Internet Gateway)
    
    For Private/Internal:
      Use a private subnet (no direct internet route)
    
    Format: subnet-xxxxxxxxxxxxxxxxx
    Example: subnet-0abc123def456789a
    
    Typically obtained from:
      module.vpc.public_subnet_id
  EOT
  type        = string

  validation {
    condition     = can(regex("^subnet-[a-f0-9]+$", var.subnet_id))
    error_message = "Subnet ID must be valid format (subnet-xxxxxxxxx)."
  }
}

variable "security_group_ids" {
  description = <<-EOT
    List of security group IDs to attach to the instance.
    
    Security groups act as virtual firewalls controlling traffic.
    An instance can have up to 5 security groups attached.
    
    Rules from all attached security groups are combined:
      - If ANY rule allows traffic, it's permitted
      - Rules are additive (union, not intersection)
    
    Format: ["sg-xxxxxxxxx", "sg-yyyyyyyyy"]
    Example: ["sg-0abc123def456789a"]
    
    Typically obtained from:
      [module.security.security_group_id]
  EOT
  type        = list(string)

  validation {
    condition     = length(var.security_group_ids) > 0
    error_message = "At least one security group ID must be provided."
  }

  validation {
    condition     = alltrue([for sg in var.security_group_ids : can(regex("^sg-[a-f0-9]+$", sg))])
    error_message = "All security group IDs must be valid format (sg-xxxxxxxxx)."
  }
}

# -----------------------------------------------------------------------------
# Compute Configuration
# -----------------------------------------------------------------------------

variable "instance_type" {
  description = <<-EOT
    EC2 instance type determining CPU, memory, and network capacity.
    
    Common Instance Types:
    ┌────────────┬───────┬────────┬─────────────────────────────────────┐
    │ Type       │ vCPU  │ Memory │ Use Case                            │
    ├────────────┼───────┼────────┼─────────────────────────────────────┤
    │ t2.micro   │ 1     │ 1 GB   │ Free Tier, dev/test                 │
    │ t3.micro   │ 2     │ 1 GB   │ Better baseline, some Free Tier     │
    │ t3.small   │ 2     │ 2 GB   │ Small applications                  │
    │ t3.medium  │ 2     │ 4 GB   │ Medium workloads                    │
    │ m5.large   │ 2     │ 8 GB   │ General purpose production          │
    │ c5.large   │ 2     │ 4 GB   │ Compute intensive                   │
    │ r5.large   │ 2     │ 16 GB  │ Memory intensive                    │
    └────────────┴───────┴────────┴─────────────────────────────────────┘
    
    Instance Families:
      - t: Burstable (good for variable workloads)
      - m: General purpose (balanced)
      - c: Compute optimized (CPU intensive)
      - r: Memory optimized (RAM intensive)
      - i: Storage optimized (high I/O)
    
    Free Tier:
      t2.micro is Free Tier eligible for 750 hours/month (12 months)
    
    Default: t2.micro (Free Tier eligible)
  EOT
  type        = string
  default     = "t2.micro"

  validation {
    condition     = can(regex("^[a-z][a-z0-9]*\\.[a-z0-9]+$", var.instance_type))
    error_message = "Instance type must be valid format (e.g., t2.micro, t3.small, m5.large)."
  }
}

variable "root_volume_size" {
  description = <<-EOT
    Size of the root EBS volume in GB.
    
    Sizing Guidelines:
      - Minimum: 8 GB (Amazon Linux 2 requirement)
      - Development: 8-20 GB
      - Production: 20-100 GB depending on application
    
    Cost Considerations:
      - Free Tier: 30 GB of EBS storage/month
      - gp3: ~$0.08/GB/month
      - Larger volumes = higher baseline IOPS for gp2
    
    Volume Type (hardcoded to gp3):
      - gp3: 3,000 IOPS baseline, 125 MB/s throughput
      - Better price/performance than gp2
      - Configurable IOPS independent of size
    
    Default: 8 GB (minimum for Amazon Linux 2)
  EOT
  type        = number
  default     = 8

  validation {
    condition     = var.root_volume_size >= 8 && var.root_volume_size <= 16384
    error_message = "Root volume size must be between 8 GB and 16,384 GB (16 TB)."
  }
}

# -----------------------------------------------------------------------------
# Bootstrap Configuration
# -----------------------------------------------------------------------------

variable "user_data" {
  description = <<-EOT
    User data script to run at instance launch.
    
    User data is executed once when the instance first boots.
    It's commonly used for:
      - Installing packages
      - Configuring services
      - Downloading application code
      - Setting up monitoring
    
    Script Requirements:
      - Must start with shebang (#!/bin/bash)
      - Runs as root
      - Has 16 KB size limit
      - Logs to /var/log/cloud-init-output.log
    
    Example:
      user_data = <<-EOF
        #!/bin/bash
        yum update -y
        yum install -y httpd
        systemctl start httpd
        systemctl enable httpd
        echo "<h1>Hello World</h1>" > /var/www/html/index.html
      EOF
    
    Best Practices:
      - Make scripts idempotent (safe to run multiple times)
      - Add error handling (set -e)
      - Log progress for debugging
      - Use cloud-init for complex setups
    
    Debugging:
      sudo cat /var/log/cloud-init-output.log
      sudo cat /var/log/cloud-init.log
    
    Default: "" (no user data)
  EOT
  type        = string
  default     = ""
}

# -----------------------------------------------------------------------------
# Tagging Configuration
# -----------------------------------------------------------------------------

variable "tags" {
  description = <<-EOT
    Additional tags to apply to all resources created by this module.
    
    These tags are merged with resource-specific tags (like Name).
    Use tags for cost allocation, organization, and automation.
    
    Resources Tagged:
      - EC2 instance
      - SSH key pair
      - Root EBS volume
    
    Recommended Tags:
      - Environment: dev, staging, prod
      - Project: project name
      - Owner: team or individual responsible
      - CostCenter: for billing allocation
      - ManagedBy: Terraform
    
    Example:
      tags = {
        Environment = "dev"
        Project     = "myproject"
        Owner       = "platform-team"
        CostCenter  = "engineering"
        ManagedBy   = "Terraform"
      }
  EOT
  type        = map(string)
  default     = {}
}
