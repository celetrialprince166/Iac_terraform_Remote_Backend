# =============================================================================
# COMPUTE MODULE - OUTPUTS
# =============================================================================
#
# Outputs expose EC2 instance and SSH key attributes for use by other
# modules or the root module. These values are essential for:
#   - Connecting to the instance (SSH, HTTP)
#   - Referencing the instance in other configurations
#   - Documentation and operational use
#
# OUTPUT CATEGORIES:
#   1. Instance Outputs   - IDs, IPs, DNS names
#   2. SSH Key Outputs    - Key pair name, private key location
#   3. AMI Outputs        - AMI information for documentation
#   4. Connection Outputs - Ready-to-use SSH and HTTP commands
#
# USAGE:
#   terraform output ec2_public_ip
#   terraform output ssh_command
#   terraform output -json
#
# =============================================================================

# -----------------------------------------------------------------------------
# EC2 Instance Outputs
# -----------------------------------------------------------------------------

output "instance_id" {
  description = <<-EOT
    The ID of the EC2 instance.
    
    This is the unique identifier for the instance in AWS. Use this ID to:
      - Reference the instance in other Terraform resources
      - Query instance status via AWS CLI
      - Create CloudWatch alarms
      - Attach EBS volumes
    
    Format: i-xxxxxxxxxxxxxxxxx
    Example: i-0abc123def456789a
    
    AWS CLI Example:
      aws ec2 describe-instances --instance-ids <instance_id>
  EOT
  value       = aws_instance.this.id
}

output "instance_arn" {
  description = <<-EOT
    The ARN (Amazon Resource Name) of the EC2 instance.
    
    Use this for IAM policies and cross-account references.
    
    Format: arn:aws:ec2:{region}:{account-id}:instance/{instance-id}
  EOT
  value       = aws_instance.this.arn
}

output "public_ip" {
  description = <<-EOT
    The public IPv4 address of the EC2 instance.
    
    This is the internet-routable IP address assigned to the instance.
    Use this IP to:
      - SSH into the instance
      - Access web services
      - Configure DNS records
    
    Note: This IP may change if the instance is stopped and started.
    For a static IP, use an Elastic IP (EIP).
    
    Example: 54.123.45.67
  EOT
  value       = aws_instance.this.public_ip
}

output "public_dns" {
  description = <<-EOT
    The public DNS name of the EC2 instance.
    
    AWS automatically creates a DNS name for instances with public IPs.
    This DNS name resolves to the public IP from outside AWS,
    and to the private IP from within the same VPC.
    
    Format: ec2-{public-ip}.{region}.compute.amazonaws.com
    Example: ec2-54-123-45-67.eu-west-1.compute.amazonaws.com
  EOT
  value       = aws_instance.this.public_dns
}

output "private_ip" {
  description = <<-EOT
    The private IPv4 address of the EC2 instance.
    
    This is the VPC-internal IP address. It remains constant throughout
    the instance's lifetime (unless the instance is terminated).
    
    Use this IP for:
      - Internal service communication
      - Database connections
      - Private DNS records
    
    Example: 10.0.1.25
  EOT
  value       = aws_instance.this.private_ip
}

output "private_dns" {
  description = <<-EOT
    The private DNS name of the EC2 instance.
    
    This DNS name only resolves within the VPC.
    
    Format: ip-{private-ip}.{region}.compute.internal
    Example: ip-10-0-1-25.eu-west-1.compute.internal
  EOT
  value       = aws_instance.this.private_dns
}

output "availability_zone" {
  description = <<-EOT
    The availability zone where the instance is running.
    
    Useful for ensuring related resources (like EBS volumes)
    are in the same AZ.
    
    Example: eu-west-1a
  EOT
  value       = aws_instance.this.availability_zone
}

output "instance_state" {
  description = <<-EOT
    The current state of the EC2 instance.
    
    Possible values:
      - pending: Instance is starting
      - running: Instance is running
      - stopping: Instance is stopping
      - stopped: Instance is stopped
      - shutting-down: Instance is terminating
      - terminated: Instance is terminated
  EOT
  value       = aws_instance.this.instance_state
}

# -----------------------------------------------------------------------------
# SSH Key Outputs
# -----------------------------------------------------------------------------

output "key_pair_name" {
  description = <<-EOT
    The name of the SSH key pair.
    
    This is the name registered with AWS. Use this to launch
    additional instances with the same key pair.
    
    Format: {name_prefix}-key
    Example: myproject-dev-key
  EOT
  value       = aws_key_pair.this.key_name
}

output "key_pair_id" {
  description = "The ID of the SSH key pair."
  value       = aws_key_pair.this.key_pair_id
}

output "key_pair_fingerprint" {
  description = <<-EOT
    The MD5 fingerprint of the SSH key pair.
    
    Use this to verify the key pair matches your local private key:
      ssh-keygen -l -E md5 -f terraform-key.pem
  EOT
  value       = aws_key_pair.this.fingerprint
}

output "private_key_pem" {
  description = <<-EOT
    The private key in PEM format.
    
    ⚠️ SENSITIVE: This output is marked sensitive and will not be
    displayed in console output. Access via:
      terraform output -raw private_key_pem > my-key.pem
    
    Note: The private key is also saved to terraform-key.pem
    in the project root directory.
  EOT
  value       = tls_private_key.this.private_key_pem
  sensitive   = true
}

output "private_key_file" {
  description = <<-EOT
    The path to the private key file.
    
    This file is created in the project root directory with
    permissions set to 0400 (read-only for owner).
    
    Path: terraform-key.pem
  EOT
  value       = local_file.private_key.filename
}

# -----------------------------------------------------------------------------
# AMI Outputs
# -----------------------------------------------------------------------------

output "ami_id" {
  description = <<-EOT
    The AMI ID used for the EC2 instance.
    
    This is the Amazon Machine Image that was used to launch the instance.
    Since we use a data source, this will be the latest Amazon Linux 2 AMI
    at the time of deployment.
    
    Format: ami-xxxxxxxxxxxxxxxxx
    Example: ami-0abc123def456789a
  EOT
  value       = data.aws_ami.amazon_linux_2.id
}

output "ami_name" {
  description = <<-EOT
    The name of the AMI used.
    
    Useful for documentation and verifying which version was deployed.
    
    Example: amzn2-ami-hvm-2.0.20240131.0-x86_64-gp2
  EOT
  value       = data.aws_ami.amazon_linux_2.name
}

output "ami_description" {
  description = "The description of the AMI used."
  value       = data.aws_ami.amazon_linux_2.description
}

# -----------------------------------------------------------------------------
# Connection Outputs (Ready-to-Use Commands)
# -----------------------------------------------------------------------------

output "ssh_command" {
  description = <<-EOT
    Ready-to-use SSH command to connect to the instance.
    
    Copy and paste this command to SSH into the instance:
      terraform output -raw ssh_command
    
    Or run directly:
      $(terraform output -raw ssh_command)
    
    Note: Ensure terraform-key.pem has correct permissions (chmod 400)
  EOT
  value       = "ssh -i terraform-key.pem ec2-user@${aws_instance.this.public_ip}"
}

output "http_url" {
  description = <<-EOT
    HTTP URL to access the instance.
    
    If a web server is running (e.g., Apache, Nginx), you can access
    it at this URL. Open in browser or use curl:
      curl $(terraform output -raw http_url)
  EOT
  value       = "http://${aws_instance.this.public_ip}"
}

output "https_url" {
  description = <<-EOT
    HTTPS URL to access the instance.
    
    Only works if the instance has SSL/TLS configured.
    Note: Self-signed certificates will show browser warnings.
  EOT
  value       = "https://${aws_instance.this.public_ip}"
}
