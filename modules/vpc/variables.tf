# =============================================================================
# VPC MODULE - INPUT VARIABLES
# =============================================================================
#
# This file defines all input variables for the VPC module.
# Variables allow the module to be reusable across different environments
# and projects without modifying the module code.
#
# VARIABLE CATEGORIES:
#   1. Naming       - Resource naming prefix
#   2. Network      - CIDR blocks and availability zone
#   3. Tagging      - Additional tags for resources
#
# USAGE EXAMPLE:
#   module "vpc" {
#     source = "./modules/vpc"
#
#     name_prefix       = "myproject-dev"
#     vpc_cidr_block    = "10.0.0.0/16"
#     subnet_cidr_block = "10.0.1.0/24"
#     availability_zone = "eu-west-1a"
#
#     tags = {
#       Environment = "dev"
#       Project     = "myproject"
#       Owner       = "team-name"
#     }
#   }
#
# =============================================================================

# -----------------------------------------------------------------------------
# Naming Configuration
# -----------------------------------------------------------------------------

variable "name_prefix" {
  description = <<-EOT
    Prefix for all resource names created by this module.
    
    This prefix is prepended to resource names to ensure uniqueness and
    easy identification. Use a combination of project name and environment.
    
    Examples:
      - "myproject-dev"
      - "webapp-staging"
      - "iac-prod"
    
    Naming Convention:
      VPC:              {name_prefix}-vpc
      Subnet:           {name_prefix}-public-subnet
      Internet Gateway: {name_prefix}-igw
      Route Table:      {name_prefix}-public-rt
  EOT
  type        = string

  validation {
    condition     = length(var.name_prefix) > 0 && length(var.name_prefix) <= 32
    error_message = "Name prefix must be between 1 and 32 characters."
  }

  validation {
    condition     = can(regex("^[a-z0-9-]+$", var.name_prefix))
    error_message = "Name prefix must contain only lowercase letters, numbers, and hyphens."
  }
}

# -----------------------------------------------------------------------------
# Network Configuration
# -----------------------------------------------------------------------------

variable "vpc_cidr_block" {
  description = <<-EOT
    CIDR block for the VPC.
    
    This defines the IP address range for the entire VPC. All subnets
    must use CIDR blocks within this range.
    
    Common CIDR Blocks:
      - 10.0.0.0/16   = 65,536 IPs (recommended for production)
      - 10.0.0.0/20   = 4,096 IPs (medium deployments)
      - 10.0.0.0/24   = 256 IPs (small/dev environments)
    
    RFC 1918 Private Ranges:
      - 10.0.0.0/8     (10.0.0.0 – 10.255.255.255)
      - 172.16.0.0/12  (172.16.0.0 – 172.31.255.255)
      - 192.168.0.0/16 (192.168.0.0 – 192.168.255.255)
    
    Best Practices:
      - Use /16 for production to allow growth
      - Avoid overlapping with on-premises networks
      - Plan for VPC peering requirements
  EOT
  type        = string
  default     = "10.0.0.0/16"

  validation {
    condition     = can(cidrhost(var.vpc_cidr_block, 0))
    error_message = "VPC CIDR block must be valid IPv4 CIDR notation (e.g., 10.0.0.0/16)."
  }

  validation {
    condition     = tonumber(split("/", var.vpc_cidr_block)[1]) >= 16 && tonumber(split("/", var.vpc_cidr_block)[1]) <= 28
    error_message = "VPC CIDR block must have a prefix between /16 and /28."
  }
}

variable "subnet_cidr_block" {
  description = <<-EOT
    CIDR block for the public subnet.
    
    This must be a subset of the VPC CIDR block. AWS reserves 5 IP addresses
    in each subnet for internal use:
      - .0   = Network address
      - .1   = VPC router
      - .2   = DNS server
      - .3   = Reserved for future use
      - .255 = Broadcast address (not used in VPC, but reserved)
    
    Example for 10.0.1.0/24:
      - Total IPs: 256
      - Usable IPs: 251 (256 - 5 reserved)
      - Range: 10.0.1.4 to 10.0.1.254
    
    Sizing Guidelines:
      - /24 = 251 usable IPs (typical for single subnet)
      - /20 = 4,091 usable IPs (large deployments)
      - /28 = 11 usable IPs (minimum, for small test environments)
  EOT
  type        = string
  default     = "10.0.1.0/24"

  validation {
    condition     = can(cidrhost(var.subnet_cidr_block, 0))
    error_message = "Subnet CIDR block must be valid IPv4 CIDR notation (e.g., 10.0.1.0/24)."
  }
}

variable "availability_zone" {
  description = <<-EOT
    AWS Availability Zone for the subnet.
    
    Availability Zones (AZs) are isolated data centers within a region.
    Each AZ has independent power, cooling, and networking to provide
    fault tolerance.
    
    Format: {region}{zone-letter}
    Examples:
      - eu-west-1a, eu-west-1b, eu-west-1c
      - us-east-1a, us-east-1b, us-east-1c, us-east-1d, us-east-1e, us-east-1f
    
    Best Practices:
      - For high availability, deploy across multiple AZs
      - Check AZ availability in your region (not all regions have same AZs)
      - AZ names are account-specific (us-east-1a in your account may be
        different physical location than us-east-1a in another account)
  EOT
  type        = string

  validation {
    condition     = can(regex("^[a-z]{2}-[a-z]+-[0-9][a-z]$", var.availability_zone))
    error_message = "Availability zone must be valid format (e.g., eu-west-1a, us-east-1b)."
  }
}

# -----------------------------------------------------------------------------
# Tagging Configuration
# -----------------------------------------------------------------------------

variable "tags" {
  description = <<-EOT
    Additional tags to apply to all resources created by this module.
    
    These tags are merged with the Name tag that is automatically added
    to each resource. Use tags for:
      - Cost allocation and tracking
      - Resource organization and filtering
      - Automation and scripting
      - Compliance and governance
    
    Recommended Tags:
      - Environment: dev, staging, prod
      - Project: project name
      - Owner: team or individual responsible
      - CostCenter: for billing allocation
      - ManagedBy: Terraform (to identify IaC-managed resources)
    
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
