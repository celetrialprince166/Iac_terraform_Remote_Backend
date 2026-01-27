# =============================================================================
# SECURITY MODULE - SECURITY GROUPS
# =============================================================================
#
# DESCRIPTION:
#   This module creates security groups that act as virtual firewalls for
#   AWS resources. Security groups control inbound and outbound traffic
#   at the instance level.
#
# SECURITY GROUP BASICS:
#   - Stateful: Return traffic is automatically allowed
#   - Default Deny: All inbound traffic denied unless explicitly allowed
#   - Default Allow: All outbound traffic allowed (can be restricted)
#   - Instance Level: Applied to ENIs (Elastic Network Interfaces)
#
# RULES CREATED:
#   ┌─────────────────────────────────────────────────────────────────────┐
#   │                     Security Group Rules                            │
#   ├─────────────────────────────────────────────────────────────────────┤
#   │  INBOUND (Ingress)                                                  │
#   │  ┌─────────┬──────────┬───────────────────────────────────────────┐ │
#   │  │ Port    │ Protocol │ Source                                    │ │
#   │  ├─────────┼──────────┼───────────────────────────────────────────┤ │
#   │  │ 22      │ TCP      │ var.ssh_cidr_block (operator IP only)     │ │
#   │  │ 80      │ TCP      │ 0.0.0.0/0 (anywhere)                      │ │
#   │  │ 443     │ TCP      │ 0.0.0.0/0 (if enable_https = true)        │ │
#   │  └─────────┴──────────┴───────────────────────────────────────────┘ │
#   │                                                                      │
#   │  OUTBOUND (Egress)                                                  │
#   │  ┌─────────┬──────────┬───────────────────────────────────────────┐ │
#   │  │ Port    │ Protocol │ Destination                               │ │
#   │  ├─────────┼──────────┼───────────────────────────────────────────┤ │
#   │  │ All     │ All      │ 0.0.0.0/0 (anywhere)                      │ │
#   │  └─────────┴──────────┴───────────────────────────────────────────┘ │
#   └─────────────────────────────────────────────────────────────────────┘
#
# SECURITY BEST PRACTICES:
#   1. SSH Access: NEVER use 0.0.0.0/0 - restrict to specific IPs
#   2. Principle of Least Privilege: Only open required ports
#   3. Use Security Group References: Prefer SG-to-SG rules over CIDR
#   4. Document Rules: Use description field for all rules
#   5. Regular Audits: Review rules periodically
#
# USAGE:
#   module "security" {
#     source = "./modules/security"
#
#     name_prefix    = "myproject-dev"
#     vpc_id         = module.vpc.vpc_id
#     ssh_cidr_block = "203.0.113.25/32"  # Your IP only!
#     enable_https   = true
#
#     tags = {
#       Environment = "dev"
#       Project     = "myproject"
#     }
#   }
#
# AUTHOR: Prince Tetteh Ayiku
# VERSION: 1.0.0
# =============================================================================

# -----------------------------------------------------------------------------
# Security Group
# -----------------------------------------------------------------------------
# Security groups act as virtual firewalls controlling inbound and outbound
# traffic to AWS resources. Key characteristics:
#
#   - Stateful: If you allow inbound traffic, the response is automatically
#     allowed outbound (and vice versa)
#   - Instance Level: Applied to ENIs, not subnets
#   - Allow Rules Only: You can only create allow rules, not deny rules
#   - Multiple SGs: An instance can have multiple security groups attached
#
# Evaluation Logic:
#   - All rules are evaluated (not in order like NACLs)
#   - If ANY rule allows the traffic, it's permitted
#   - If NO rule allows the traffic, it's denied (implicit deny)
# -----------------------------------------------------------------------------
resource "aws_security_group" "this" {
  # Security group name - must be unique within the VPC
  # AWS allows up to 255 characters
  name = "${var.name_prefix}-sg"

  # Human-readable description for documentation
  # Visible in AWS Console and useful for auditing
  description = var.description

  # VPC where this security group will be created
  # Security groups are VPC-specific resources
  vpc_id = var.vpc_id

  # ---------------------------------------------------------------------------
  # INGRESS RULE: SSH (Port 22)
  # ---------------------------------------------------------------------------
  # Secure Shell (SSH) access for remote administration.
  #
  # CRITICAL SECURITY NOTE:
  #   NEVER set ssh_cidr_block to 0.0.0.0/0 in production!
  #   This exposes your instance to brute-force attacks from anywhere.
  #   Always restrict to specific IP addresses or CIDR ranges.
  #
  # Best Practices:
  #   - Use /32 for single IP (e.g., 203.0.113.25/32)
  #   - Use VPN or bastion host for production access
  #   - Consider AWS Systems Manager Session Manager as SSH alternative
  #   - Regularly rotate and audit SSH access
  # ---------------------------------------------------------------------------
  ingress {
    description = "SSH access from operator IP - restricted for security"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.ssh_cidr_block]
  }

  # ---------------------------------------------------------------------------
  # INGRESS RULE: HTTP (Port 80)
  # ---------------------------------------------------------------------------
  # Hypertext Transfer Protocol for web traffic.
  #
  # Open to 0.0.0.0/0 because:
  #   - Web servers need to be publicly accessible
  #   - Users come from unpredictable IP addresses
  #   - CDN/Load balancers may have dynamic IPs
  #
  # Security Considerations:
  #   - Consider redirecting HTTP to HTTPS
  #   - Use WAF (Web Application Firewall) for additional protection
  #   - Implement rate limiting at application level
  # ---------------------------------------------------------------------------
  ingress {
    description = "HTTP access from internet for web traffic"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # ---------------------------------------------------------------------------
  # INGRESS RULE: HTTPS (Port 443) - Optional
  # ---------------------------------------------------------------------------
  # Secure HTTP for encrypted web traffic.
  # Only created if enable_https = true.
  #
  # Dynamic blocks allow conditional resource creation.
  # The 'for_each' iterates over a list - if empty, no rule is created.
  #
  # Best Practices:
  #   - Always use HTTPS for production web applications
  #   - Use AWS Certificate Manager (ACM) for free SSL certificates
  #   - Implement HSTS (HTTP Strict Transport Security)
  # ---------------------------------------------------------------------------
  dynamic "ingress" {
    # Create this rule only if enable_https is true
    # [1] creates a single iteration, [] creates none
    for_each = var.enable_https ? [1] : []

    content {
      description = "HTTPS access from internet for secure web traffic"
      from_port   = 443
      to_port     = 443
      protocol    = "tcp"
      cidr_blocks = ["0.0.0.0/0"]
    }
  }

  # ---------------------------------------------------------------------------
  # EGRESS RULE: Allow All Outbound
  # ---------------------------------------------------------------------------
  # Allows all outbound traffic from instances in this security group.
  #
  # Why Allow All Outbound:
  #   - Instances need to download updates (yum, apt)
  #   - Applications need to call external APIs
  #   - AWS services require outbound access (CloudWatch, S3, etc.)
  #   - DNS resolution requires outbound UDP/53
  #
  # Protocol "-1" means all protocols (TCP, UDP, ICMP, etc.)
  # from_port and to_port of 0 means all ports
  #
  # For High-Security Environments:
  #   - Restrict to specific destinations
  #   - Use VPC endpoints for AWS services
  #   - Implement egress filtering with NACL or firewall
  # ---------------------------------------------------------------------------
  egress {
    description = "Allow all outbound traffic for updates, APIs, and AWS services"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"          # All protocols
    cidr_blocks = ["0.0.0.0/0"] # Anywhere
  }

  # Tags for identification and organization
  tags = merge(var.tags, {
    Name        = "${var.name_prefix}-sg"
    Description = "Security group for ${var.name_prefix}"
  })


  lifecycle {
    create_before_destroy = true
  }
}
