# =============================================================================
# TERRAFORM OUTPUTS
# =============================================================================
# Outputs display important information after terraform apply completes.
# They can also be queried with `terraform output` and used by other
# Terraform configurations or automation scripts.
#
# SECURITY NOTE: Never output sensitive values (passwords, private keys, etc.)
# without marking them as sensitive. Sensitive outputs are hidden from console
# but still stored in state.
# =============================================================================

# -----------------------------------------------------------------------------
# VPC Outputs
# -----------------------------------------------------------------------------
output "vpc_id" {
  description = "The ID of the VPC"
  value       = aws_vpc.main.id
}

output "vpc_cidr_block" {
  description = "The CIDR block of the VPC"
  value       = aws_vpc.main.cidr_block
}

# -----------------------------------------------------------------------------
# Subnet Outputs
# -----------------------------------------------------------------------------
output "public_subnet_id" {
  description = "The ID of the public subnet"
  value       = aws_subnet.public_subnet.id
}

output "public_subnet_cidr" {
  description = "The CIDR block of the public subnet"
  value       = aws_subnet.public_subnet.cidr_block
}

# -----------------------------------------------------------------------------
# Security Group Outputs
# -----------------------------------------------------------------------------
output "security_group_id" {
  description = "The ID of the EC2 security group"
  value       = aws_security_group.ec2_security_group.id
}

# -----------------------------------------------------------------------------
# EC2 Instance Outputs
# -----------------------------------------------------------------------------
output "ec2_instance_id" {
  description = "The ID of the EC2 instance"
  value       = aws_instance.ec2_instance.id
}

output "ec2_public_ip" {
  description = "The public IP address of the EC2 instance"
  value       = aws_instance.ec2_instance.public_ip
}

output "ec2_public_dns" {
  description = "The public DNS name of the EC2 instance"
  value       = aws_instance.ec2_instance.public_dns
}

output "ec2_private_ip" {
  description = "The private IP address of the EC2 instance"
  value       = aws_instance.ec2_instance.private_ip
}

# -----------------------------------------------------------------------------
# SSH Connection Information
# -----------------------------------------------------------------------------
output "ssh_connection_command" {
  description = "Command to SSH into the EC2 instance"
  value       = "ssh -i terraform-key.pem ec2-user@${aws_instance.ec2_instance.public_ip}"
}

output "ssh_key_file_location" {
  description = "Location of the private SSH key file"
  value       = "${path.module}/terraform-key.pem"
}

# -----------------------------------------------------------------------------
# AMI Information
# -----------------------------------------------------------------------------
output "ami_id" {
  description = "The AMI ID used for the EC2 instance"
  value       = data.aws_ami.amazon_linux_2.id
}

output "ami_name" {
  description = "The name of the AMI used"
  value       = data.aws_ami.amazon_linux_2.name
}

# -----------------------------------------------------------------------------
# Web Access Information
# -----------------------------------------------------------------------------
output "http_url" {
  description = "HTTP URL to access the instance (if web server is running)"
  value       = "http://${aws_instance.ec2_instance.public_ip}"
}
