# =============================================================================
# TERRAFORM VARIABLES
# =============================================================================
# Variables make Terraform configurations reusable and flexible. They allow
# customization without modifying the actual infrastructure code.
#
# BEST PRACTICES:
#   - Always specify type and description
#   - Provide sensible defaults when appropriate
#   - Use validation rules for critical variables
#   - Group related variables together
# =============================================================================

# -----------------------------------------------------------------------------
# Project Configuration
# -----------------------------------------------------------------------------
variable "project_name" {
  description = "Project name used for resource naming and tagging (lowercase, hyphens only)"
  type        = string
  default     = "iac"

  validation {
    condition     = can(regex("^[a-z0-9-]+$", var.project_name))
    error_message = "Project name must contain only lowercase letters, numbers, and hyphens."
  }
}

# -----------------------------------------------------------------------------
# Environment + Ownership (Tagging)
# -----------------------------------------------------------------------------
variable "environment" {
  description = "Deployment environment used for naming and tagging (e.g., dev, staging, prod)"
  type        = string
  default     = "dev"

  validation {
    condition     = can(regex("^(dev|staging|prod)$", var.environment))
    error_message = "Environment must be one of: dev, staging, prod."
  }
}

variable "owner" {
  description = "Owner tag value for AWS resources (e.g., your name or team)."
  type        = string
  default     = "unknown"

  validation {
    condition     = length(trimspace(var.owner)) > 0
    error_message = "Owner must be a non-empty string."
  }
}

# -----------------------------------------------------------------------------
# AWS Region Configuration
# -----------------------------------------------------------------------------
variable "region" {
  description = "AWS region where resources will be deployed (e.g., us-east-1, eu-west-1)"
  type        = string
  default     = "eu-west-1"

  validation {
    condition     = can(regex("^[a-z]{2}-[a-z]+-[0-9]+$", var.region))
    error_message = "Region must be a valid AWS region format (e.g., us-east-1)."
  }
}

# -----------------------------------------------------------------------------
# Compute Configuration
# -----------------------------------------------------------------------------
variable "instance_type" {
  description = "EC2 instance type (default uses Free Tier-eligible t2.micro where available)."
  type        = string
  default     = "t3.micro"

  validation {
    condition     = can(regex("^[a-z0-9]+\\.[a-z0-9]+$", var.instance_type))
    error_message = "Instance type must look like a valid EC2 instance type (e.g., t2.micro, t3.micro)."
  }
}

# -----------------------------------------------------------------------------
# Network Configuration
# -----------------------------------------------------------------------------
variable "vpc_cidr_block" {
  description = "CIDR block for the VPC (e.g., 10.0.0.0/16 provides 65,536 IP addresses)"
  type        = string
  default     = "10.0.0.0/16"

  validation {
    condition     = can(cidrhost(var.vpc_cidr_block, 0))
    error_message = "VPC CIDR block must be a valid IPv4 CIDR notation."
  }
}

variable "subnet_cidr_block" {
  description = "CIDR block for the public subnet (must be a subset of VPC CIDR)"
  type        = string
  default     = "10.0.1.0/24"

  validation {
    condition     = can(cidrhost(var.subnet_cidr_block, 0))
    error_message = "Subnet CIDR block must be a valid IPv4 CIDR notation."
  }
}

variable "availability_zone" {
  description = "Availability zone for the subnet (must match the region, e.g., eu-west-1a)"
  type        = string
  default     = "eu-west-1a"
}

# -----------------------------------------------------------------------------
# Security Configuration
# -----------------------------------------------------------------------------
variable "operator_ip" {
  description = "IP address allowed to SSH into EC2 instance (CIDR notation, e.g., 203.0.113.25/32). Use /32 for single IP."
  type        = string
  default     = "196.61.44.164/32"

  # validation {
  #   condition     = can(cidrhost(var.operator_ip, 0)) && tonumber(split("/", var.operator_ip)[1]) == 32
  #   error_message = "Operator IP must be a valid IPv4 CIDR with /32 (e.g., 203.0.113.25/32)."
  # }

  # NOTE: This variable has NO DEFAULT for security reasons
  # You MUST set it via:
  #   1. terraform.tfvars file: operator_ip = "YOUR_IP/32"
  #   2. Command line: terraform apply -var="operator_ip=YOUR_IP/32"
  #   3. Environment variable: TF_VAR_operator_ip=YOUR_IP/32
  # Get your IP: curl ifconfig.me
}