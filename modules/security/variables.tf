# =============================================================================
# SECURITY MODULE - INPUT VARIABLES
# =============================================================================
#
# This file defines all input variables for the Security module.
# Variables control security group configuration and rules.
#
# VARIABLE CATEGORIES:
#   1. Naming       - Resource naming prefix
#   2. Network      - VPC ID for security group
#   3. Rules        - SSH CIDR and optional HTTPS
#   4. Tagging      - Additional tags for resources
#
# SECURITY CONSIDERATIONS:
#   - ssh_cidr_block should NEVER be 0.0.0.0/0 in production
#   - Always use the most restrictive CIDR possible
#   - Consider using VPN or bastion hosts for SSH access
#
# =============================================================================

# -----------------------------------------------------------------------------
# Naming Configuration
# -----------------------------------------------------------------------------

variable "name_prefix" {
  description = <<-EOT
    Prefix for the security group name.
    
    This prefix is used to create a unique, identifiable security group name.
    Use a combination of project name and environment.
    
    Naming Convention:
      Security Group: {name_prefix}-sg
    
    Examples:
      - "myproject-dev"   → myproject-dev-sg
      - "webapp-staging"  → webapp-staging-sg
      - "iac-prod"        → iac-prod-sg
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

variable "vpc_id" {
  description = <<-EOT
    ID of the VPC where the security group will be created.
    
    Security groups are VPC-specific resources. They cannot be shared
    across VPCs and must be created in the VPC where they'll be used.
    
    Format: vpc-xxxxxxxxxxxxxxxxx
    Example: vpc-0abc123def456789a
    
    Typically obtained from:
      module.vpc.vpc_id
  EOT
  type        = string

  validation {
    condition     = can(regex("^vpc-[a-f0-9]+$", var.vpc_id))
    error_message = "VPC ID must be valid format (vpc-xxxxxxxxx)."
  }
}

variable "description" {
  description = <<-EOT
    Description for the security group.
    
    This description appears in the AWS Console and is useful for:
      - Documentation and auditing
      - Understanding the purpose of the security group
      - Compliance requirements
    
    Best Practices:
      - Be descriptive about what the SG protects
      - Include the project/service name
      - Mention key ports if relevant
    
    Example: "Security group for web servers - allows HTTP/HTTPS from internet, SSH from VPN"
  EOT
  type        = string
  default     = "Security group managed by Terraform"

  validation {
    condition     = length(var.description) <= 255
    error_message = "Description must be 255 characters or less."
  }
}

# -----------------------------------------------------------------------------
# Security Rules Configuration
# -----------------------------------------------------------------------------

variable "ssh_cidr_block" {
  description = <<-EOT
    CIDR block allowed for SSH access (port 22).
    
    ⚠️  CRITICAL SECURITY WARNING:
    NEVER set this to 0.0.0.0/0 in production environments!
    This would expose your instance to brute-force attacks from
    anywhere on the internet.
    
    Recommended Values:
      - Your specific IP: "203.0.113.25/32" (most secure)
      - Your office range: "203.0.113.0/24"
      - VPN CIDR: "10.8.0.0/24"
    
    How to Get Your IP:
      curl ifconfig.me
      # Then add /32 for single IP: 203.0.113.25/32
    
    Security Best Practices:
      1. Always use /32 for single IP access
      2. Use VPN or bastion host for production
      3. Consider AWS Systems Manager Session Manager
      4. Regularly audit and rotate access
      5. Use MFA where possible
    
    Format: IPv4 CIDR notation
    Examples:
      - "203.0.113.25/32"  (single IP - most secure)
      - "203.0.113.0/24"   (256 IPs - office network)
      - "10.0.0.0/8"       (private network range)
  EOT
  type        = string

  validation {
    condition     = can(cidrhost(var.ssh_cidr_block, 0))
    error_message = "SSH CIDR block must be valid IPv4 CIDR notation (e.g., 203.0.113.25/32)."
  }
}

variable "enable_https" {
  description = <<-EOT
    Enable HTTPS (port 443) ingress rule.
    
    Set to true if your application serves HTTPS traffic directly.
    This adds an ingress rule allowing port 443 from 0.0.0.0/0.
    
    When to Enable:
      - Web applications serving HTTPS
      - API servers with TLS termination
      - Any service requiring encrypted HTTP
    
    When to Disable:
      - Development environments (HTTP only)
      - Services behind a load balancer (ALB handles TLS)
      - Internal-only services
    
    Default: false (HTTP only)
  EOT
  type        = bool
  default     = false
}

# -----------------------------------------------------------------------------
# Tagging Configuration
# -----------------------------------------------------------------------------

variable "tags" {
  description = <<-EOT
    Additional tags to apply to the security group.
    
    These tags are merged with the Name tag that is automatically added.
    Use tags for cost allocation, organization, and automation.
    
    Recommended Tags:
      - Environment: dev, staging, prod
      - Project: project name
      - Owner: team or individual responsible
      - ManagedBy: Terraform
    
    Example:
      tags = {
        Environment = "dev"
        Project     = "myproject"
        Owner       = "platform-team"
        ManagedBy   = "Terraform"
      }
  EOT
  type        = map(string)
  default     = {}
}
