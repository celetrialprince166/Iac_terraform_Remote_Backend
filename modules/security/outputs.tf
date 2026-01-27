# =============================================================================
# SECURITY MODULE - OUTPUTS
# =============================================================================
#
# Outputs expose security group attributes for use by other modules.
# The security group ID is the most commonly used output, required when
# launching EC2 instances or other resources that need firewall rules.
#
# USAGE IN ROOT MODULE:
#   module "compute" {
#     source = "./modules/compute"
#     security_group_ids = [module.security.security_group_id]
#   }
#
# QUERY OUTPUTS:
#   terraform output security_group_id
#   terraform output -json
#
# =============================================================================

# -----------------------------------------------------------------------------
# Security Group Outputs
# -----------------------------------------------------------------------------

output "security_group_id" {
  description = <<-EOT
    The ID of the security group.
    
    This is the primary identifier used to attach the security group to
    AWS resources like EC2 instances, RDS databases, Lambda functions, etc.
    
    Format: sg-xxxxxxxxxxxxxxxxx
    Example: sg-0abc123def456789a
    
    Usage Examples:
      # EC2 Instance
      vpc_security_group_ids = [module.security.security_group_id]
      
      # RDS Database
      vpc_security_group_ids = [module.security.security_group_id]
      
      # Lambda in VPC
      vpc_config {
        security_group_ids = [module.security.security_group_id]
      }
  EOT
  value       = aws_security_group.this.id
}

output "security_group_name" {
  description = <<-EOT
    The name of the security group.
    
    This is the human-readable name assigned to the security group.
    Useful for logging, documentation, and AWS Console identification.
    
    Format: {name_prefix}-sg
    Example: myproject-dev-sg
  EOT
  value       = aws_security_group.this.name
}

output "security_group_arn" {
  description = <<-EOT
    The ARN (Amazon Resource Name) of the security group.
    
    Use this for:
      - IAM policies that reference the security group
      - Cross-account access configurations
      - AWS Config rules and compliance checks
    
    Format: arn:aws:ec2:{region}:{account-id}:security-group/{sg-id}
    Example: arn:aws:ec2:eu-west-1:123456789012:security-group/sg-0abc123def456789a
  EOT
  value       = aws_security_group.this.arn
}

output "security_group_vpc_id" {
  description = <<-EOT
    The VPC ID where the security group was created.
    
    Useful for verification and documentation purposes.
    Security groups can only be used within the VPC they were created in.
  EOT
  value       = aws_security_group.this.vpc_id
}

output "security_group_owner_id" {
  description = <<-EOT
    The AWS account ID that owns the security group.
    
    Useful for cross-account scenarios and auditing.
  EOT
  value       = aws_security_group.this.owner_id
}
