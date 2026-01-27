# =============================================================================
# TERRAFORM ROOT MODULE - OUTPUTS
# =============================================================================
#
# DESCRIPTION:
#   Outputs display important information after 'terraform apply' completes.
#   They expose values from child modules for easy access and can be used
#   by other Terraform configurations or automation scripts.
#
# OUTPUT CATEGORIES:
#   1. VPC Outputs         - Network infrastructure IDs and CIDRs
#   2. Security Outputs    - Security group information
#   3. EC2 Instance Outputs - Instance details and connection info
#   4. SSH Information     - Key pair and connection commands
#   5. Web Access          - URLs for HTTP/HTTPS access
#   6. AMI Information     - Details about the deployed AMI
#
# USAGE:
#   # Show all outputs
#   terraform output
#
#   # Show specific output
#   terraform output ec2_public_ip
#
#   # Get raw value (no quotes)
#   terraform output -raw ssh_connection_command
#
#   # Export to JSON
#   terraform output -json > outputs.json
#
# AUTHOR: Prince Tetteh Ayiku
# VERSION: 2.0.0 (Modular)
# =============================================================================

# -----------------------------------------------------------------------------
# VPC Outputs
# -----------------------------------------------------------------------------
# These outputs expose the network infrastructure created by the VPC module.
# Use these IDs when creating additional resources in the same VPC.
# -----------------------------------------------------------------------------

output "vpc_id" {
  description = <<-EOT
    The ID of the VPC.
    
    Use this ID to create additional resources in the VPC:
      - Additional subnets
      - VPC endpoints
      - VPC peering connections
    
    Format: vpc-xxxxxxxxxxxxxxxxx
  EOT
  value       = module.vpc.vpc_id
}

output "vpc_cidr_block" {
  description = <<-EOT
    The CIDR block of the VPC.
    
    Use this for network planning and security group rules.
    
    Example: 10.0.0.0/16
  EOT
  value       = module.vpc.vpc_cidr_block
}

output "public_subnet_id" {
  description = <<-EOT
    The ID of the public subnet.
    
    Use this ID to launch additional resources in the public subnet.
    Resources will have internet access via the Internet Gateway.
    
    Format: subnet-xxxxxxxxxxxxxxxxx
  EOT
  value       = module.vpc.public_subnet_id
}

output "public_subnet_cidr" {
  description = <<-EOT
    The CIDR block of the public subnet.
    
    Example: 10.0.1.0/24
  EOT
  value       = module.vpc.public_subnet_cidr
}

output "internet_gateway_id" {
  description = "The ID of the Internet Gateway."
  value       = module.vpc.internet_gateway_id
}

output "availability_zone" {
  description = "The availability zone where resources are deployed."
  value       = module.vpc.availability_zone
}

# -----------------------------------------------------------------------------
# Security Group Outputs
# -----------------------------------------------------------------------------
# These outputs expose the security group created by the Security module.
# Use the security group ID when launching additional resources.
# -----------------------------------------------------------------------------

output "security_group_id" {
  description = <<-EOT
    The ID of the EC2 security group.
    
    Use this ID to attach the same security group to additional resources.
    
    Configured Rules:
      - Inbound: SSH (22) from operator IP, HTTP (80) from anywhere
      - Outbound: All traffic allowed
    
    Format: sg-xxxxxxxxxxxxxxxxx
  EOT
  value       = module.security.security_group_id
}

output "security_group_name" {
  description = "The name of the security group."
  value       = module.security.security_group_name
}

# -----------------------------------------------------------------------------
# EC2 Instance Outputs
# -----------------------------------------------------------------------------
# These outputs expose details about the EC2 instance created by the
# Compute module. Use these for connecting to and managing the instance.
# -----------------------------------------------------------------------------

output "ec2_instance_id" {
  description = <<-EOT
    The ID of the EC2 instance.
    
    Use this ID for:
      - AWS CLI commands
      - CloudWatch alarms
      - Systems Manager operations
    
    Format: i-xxxxxxxxxxxxxxxxx
    
    Example AWS CLI:
      aws ec2 describe-instances --instance-ids $(terraform output -raw ec2_instance_id)
  EOT
  value       = module.compute.instance_id
}

output "ec2_public_ip" {
  description = <<-EOT
    The public IP address of the EC2 instance.
    
    Use this IP for:
      - SSH connections
      - HTTP/HTTPS access
      - DNS configuration
    
    Note: This IP may change if the instance is stopped/started.
    Use an Elastic IP for a static address.
    
    Example: 54.123.45.67
  EOT
  value       = module.compute.public_ip
}

output "ec2_public_dns" {
  description = <<-EOT
    The public DNS name of the EC2 instance.
    
    This DNS name resolves to the public IP from outside AWS.
    
    Format: ec2-{ip}.{region}.compute.amazonaws.com
  EOT
  value       = module.compute.public_dns
}

output "ec2_private_ip" {
  description = <<-EOT
    The private IP address of the EC2 instance.
    
    Use this for internal VPC communication.
    This IP remains constant throughout the instance's lifetime.
    
    Example: 10.0.1.25
  EOT
  value       = module.compute.private_ip
}

output "ec2_private_dns" {
  description = "The private DNS name of the EC2 instance."
  value       = module.compute.private_dns
}

# -----------------------------------------------------------------------------
# SSH Connection Information
# -----------------------------------------------------------------------------
# These outputs provide everything needed to SSH into the instance.
# -----------------------------------------------------------------------------

output "ssh_connection_command" {
  description = <<-EOT
    Ready-to-use SSH command to connect to the EC2 instance.
    
    Usage:
      1. Copy the command: terraform output -raw ssh_connection_command
      2. Paste and run in terminal
    
    Or run directly:
      $(terraform output -raw ssh_connection_command)
    
    Prerequisites:
      - terraform-key.pem file exists (created by Terraform)
      - Key has correct permissions: chmod 400 terraform-key.pem
      - Your IP is allowed in security group
  EOT
  value       = module.compute.ssh_command
}

output "ssh_key_pair_name" {
  description = <<-EOT
    The name of the SSH key pair registered with AWS.
    
    Use this name when launching additional instances
    that should use the same key pair.
  EOT
  value       = module.compute.key_pair_name
}

output "ssh_key_file_location" {
  description = <<-EOT
    The path to the private SSH key file.
    
    This file is created by Terraform with permissions 0400.
    Keep this file secure and never commit it to version control.
    
    Path: terraform-key.pem
  EOT
  value       = module.compute.private_key_file
}

# -----------------------------------------------------------------------------
# AMI Information
# -----------------------------------------------------------------------------
# These outputs provide details about the AMI used for the instance.
# Useful for documentation and troubleshooting.
# -----------------------------------------------------------------------------

output "ami_id" {
  description = <<-EOT
    The AMI ID used for the EC2 instance.
    
    This is the latest Amazon Linux 2 AMI at deployment time.
    
    Format: ami-xxxxxxxxxxxxxxxxx
  EOT
  value       = module.compute.ami_id
}

output "ami_name" {
  description = <<-EOT
    The name of the AMI used.
    
    Useful for verifying which version was deployed.
    
    Example: amzn2-ami-hvm-2.0.20240131.0-x86_64-gp2
  EOT
  value       = module.compute.ami_name
}

# -----------------------------------------------------------------------------
# Web Access Information
# -----------------------------------------------------------------------------
# These outputs provide URLs for accessing web services on the instance.
# -----------------------------------------------------------------------------

output "http_url" {
  description = <<-EOT
    HTTP URL to access the instance.
    
    If Apache is running (installed via user data), you can access
    the test page at this URL.
    
    Open in browser or test with curl:
      curl $(terraform output -raw http_url)
  EOT
  value       = module.compute.http_url
}

# -----------------------------------------------------------------------------
# Summary Output
# -----------------------------------------------------------------------------
# A formatted summary of all key information for easy reference.
# -----------------------------------------------------------------------------

output "deployment_summary" {
  description = "Summary of the deployed infrastructure."
  value       = <<-EOT

    ╔══════════════════════════════════════════════════════════════════════════════╗
    ║                    TERRAFORM DEPLOYMENT SUMMARY                               ║
    ╠══════════════════════════════════════════════════════════════════════════════╣
    ║  VPC ID:              ${module.vpc.vpc_id}
    ║  Subnet ID:           ${module.vpc.public_subnet_id}
    ║  Security Group ID:   ${module.security.security_group_id}
    ║  Instance ID:         ${module.compute.instance_id}
    ╠══════════════════════════════════════════════════════════════════════════════╣
    ║  Public IP:           ${module.compute.public_ip}
    ║  Private IP:          ${module.compute.private_ip}
    ╠══════════════════════════════════════════════════════════════════════════════╣
    ║  SSH Command:         ssh -i terraform-key.pem ec2-user@${module.compute.public_ip}
    ║  HTTP URL:            http://${module.compute.public_ip}
    ╚══════════════════════════════════════════════════════════════════════════════╝

  EOT
}
