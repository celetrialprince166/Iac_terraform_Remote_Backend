# =============================================================================
# VPC MODULE - OUTPUTS
# =============================================================================
#
# Outputs expose resource attributes for use by other modules or the root
# module. These values are displayed after 'terraform apply' and can be
# queried with 'terraform output'.
#
# OUTPUT CATEGORIES:
#   1. VPC Outputs      - VPC ID and CIDR block
#   2. Subnet Outputs   - Subnet ID, CIDR, and availability zone
#   3. Gateway Outputs  - Internet Gateway ID
#   4. Routing Outputs  - Route table ID
#
# USAGE IN ROOT MODULE:
#   # Reference VPC outputs in other modules
#   module "security" {
#     source = "./modules/security"
#     vpc_id = module.vpc.vpc_id
#   }
#
#   # Reference in root outputs
#   output "vpc_id" {
#     value = module.vpc.vpc_id
#   }
#
# QUERY OUTPUTS:
#   terraform output vpc_id
#   terraform output -json
#
# =============================================================================

# -----------------------------------------------------------------------------
# VPC Outputs
# -----------------------------------------------------------------------------

output "vpc_id" {
  description = <<-EOT
    The ID of the VPC.
    
    This is the unique identifier for the VPC in AWS. Use this ID to:
      - Create resources within the VPC (security groups, subnets, etc.)
      - Configure VPC peering connections
      - Set up VPC endpoints
      - Reference in IAM policies
    
    Format: vpc-xxxxxxxxxxxxxxxxx
    Example: vpc-0abc123def456789a
  EOT
  value       = aws_vpc.this.id
}

output "vpc_cidr_block" {
  description = <<-EOT
    The CIDR block of the VPC.
    
    This is the IP address range assigned to the VPC. Use this for:
      - Configuring security group rules
      - Setting up VPC peering route tables
      - Network planning and documentation
    
    Example: 10.0.0.0/16
  EOT
  value       = aws_vpc.this.cidr_block
}

output "vpc_arn" {
  description = <<-EOT
    The ARN (Amazon Resource Name) of the VPC.
    
    Use this for IAM policies and cross-account references.
    
    Format: arn:aws:ec2:{region}:{account-id}:vpc/{vpc-id}
  EOT
  value       = aws_vpc.this.arn
}

# -----------------------------------------------------------------------------
# Subnet Outputs
# -----------------------------------------------------------------------------

output "public_subnet_id" {
  description = <<-EOT
    The ID of the public subnet.
    
    Use this ID to launch resources (EC2, RDS, etc.) in the public subnet.
    Resources in this subnet will have internet access via the IGW.
    
    Format: subnet-xxxxxxxxxxxxxxxxx
    Example: subnet-0abc123def456789a
  EOT
  value       = aws_subnet.public.id
}

output "public_subnet_cidr" {
  description = <<-EOT
    The CIDR block of the public subnet.
    
    Use this for security group rules that need to reference the subnet range.
    
    Example: 10.0.1.0/24
  EOT
  value       = aws_subnet.public.cidr_block
}

output "public_subnet_arn" {
  description = "The ARN of the public subnet."
  value       = aws_subnet.public.arn
}

output "availability_zone" {
  description = <<-EOT
    The availability zone where the subnet is located.
    
    Use this to ensure related resources are in the same AZ
    (e.g., EC2 instance and its EBS volumes).
    
    Example: eu-west-1a
  EOT
  value       = aws_subnet.public.availability_zone
}

# -----------------------------------------------------------------------------
# Internet Gateway Outputs
# -----------------------------------------------------------------------------

output "internet_gateway_id" {
  description = <<-EOT
    The ID of the Internet Gateway.
    
    Use this ID to:
      - Create routes in other route tables
      - Reference in CloudWatch metrics
      - Troubleshoot connectivity issues
    
    Format: igw-xxxxxxxxxxxxxxxxx
    Example: igw-0abc123def456789a
  EOT
  value       = aws_internet_gateway.this.id
}

output "internet_gateway_arn" {
  description = "The ARN of the Internet Gateway."
  value       = aws_internet_gateway.this.arn
}

# -----------------------------------------------------------------------------
# Route Table Outputs
# -----------------------------------------------------------------------------

output "public_route_table_id" {
  description = <<-EOT
    The ID of the public route table.
    
    Use this ID to:
      - Associate additional subnets with this route table
      - Add custom routes (e.g., VPC peering, Transit Gateway)
      - Verify routing configuration
    
    Format: rtb-xxxxxxxxxxxxxxxxx
    Example: rtb-0abc123def456789a
  EOT
  value       = aws_route_table.public.id
}

output "public_route_table_arn" {
  description = "The ARN of the public route table."
  value       = aws_route_table.public.arn
}
