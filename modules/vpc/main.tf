# =============================================================================
# VPC MODULE - NETWORK INFRASTRUCTURE
# =============================================================================
#
# DESCRIPTION:
#   This module creates the foundational network infrastructure for AWS
#   deployments. It provisions a VPC with a public subnet that has direct
#   internet access via an Internet Gateway.
#
# ARCHITECTURE:
#   ┌─────────────────────────────────────────────────────────────────────┐
#   │                        VPC (var.vpc_cidr_block)                     │
#   │                                                                      │
#   │  ┌────────────────────────────────────────────────────────────────┐ │
#   │  │              Public Subnet (var.subnet_cidr_block)             │ │
#   │  │                                                                 │ │
#   │  │  • Auto-assigns public IPs to instances                        │ │
#   │  │  • Routes internet traffic via Internet Gateway                │ │
#   │  │  • Suitable for web servers, bastion hosts, NAT gateways       │ │
#   │  └────────────────────────────────────────────────────────────────┘ │
#   │                              │                                       │
#   │                    ┌─────────┴─────────┐                            │
#   │                    │   Route Table     │                            │
#   │                    │ 0.0.0.0/0 → IGW   │                            │
#   │                    └─────────┬─────────┘                            │
#   └──────────────────────────────┼──────────────────────────────────────┘
#                                  │
#                       ┌──────────┴──────────┐
#                       │  Internet Gateway   │
#                       └──────────┬──────────┘
#                                  │
#                           ┌──────┴──────┐
#                           │  Internet   │
#                           └─────────────┘
#
# RESOURCES CREATED:
#   1. aws_vpc              - Virtual Private Cloud with DNS support
#   2. aws_subnet           - Public subnet with auto-assign public IP
#   3. aws_internet_gateway - Gateway for internet connectivity
#   4. aws_route_table      - Route table with internet route
#   5. aws_route_table_association - Links subnet to route table
#
# USAGE:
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
#     }
#   }
#
# OUTPUTS:
#   - vpc_id              : ID of the created VPC
#   - vpc_cidr_block      : CIDR block of the VPC
#   - public_subnet_id    : ID of the public subnet
#   - public_subnet_cidr  : CIDR block of the subnet
#   - internet_gateway_id : ID of the Internet Gateway
#   - public_route_table_id : ID of the route table
#
# AUTHOR: Prince Tetteh Ayiku
# VERSION: 1.0.0
# =============================================================================

# -----------------------------------------------------------------------------
# VPC (Virtual Private Cloud)
# -----------------------------------------------------------------------------
# The VPC is an isolated virtual network in AWS that provides logical isolation
# for your resources. Think of it as your own private data center in the cloud.
#
# Key Features:
#   - DNS Support: Allows instances to resolve public DNS hostnames
#   - DNS Hostnames: Assigns public DNS names to instances with public IPs
#   - CIDR Block: Defines the IP address range (e.g., 10.0.0.0/16 = 65,536 IPs)
#
# Best Practices:
#   - Use /16 CIDR for production (65,536 IPs) to allow growth
#   - Enable DNS support for service discovery
#   - Tag all resources for cost tracking and organization
# -----------------------------------------------------------------------------
resource "aws_vpc" "this" {
  # CIDR block defines the IP address range for the entire VPC
  # Example: 10.0.0.0/16 provides addresses from 10.0.0.0 to 10.0.255.255
  cidr_block = var.vpc_cidr_block

  # Enable DNS resolution within the VPC
  # Required for instances to resolve AWS service endpoints and public DNS
  enable_dns_support = true

  # Enable DNS hostnames for instances with public IPs
  # Instances will receive hostnames like ec2-203-0-113-25.compute-1.amazonaws.com
  enable_dns_hostnames = true

  # Merge user-provided tags with the Name tag
  # This ensures consistent tagging across all resources
  tags = merge(var.tags, {
    Name        = "${var.name_prefix}-vpc"
    Description = "VPC for ${var.name_prefix} infrastructure"
  })
}

# -----------------------------------------------------------------------------
# Public Subnet
# -----------------------------------------------------------------------------
# A subnet is a range of IP addresses within the VPC. This public subnet:
#   - Has a route to the Internet Gateway (making it "public")
#   - Auto-assigns public IPs to launched instances
#   - Is placed in a specific Availability Zone for fault tolerance
#
# Public vs Private Subnets:
#   - Public: Has route to IGW, instances get public IPs, accessible from internet
#   - Private: No direct internet route, instances use NAT for outbound access
#
# Sizing Guidelines:
#   - /24 = 256 IPs (251 usable, AWS reserves 5)
#   - /20 = 4,096 IPs for larger deployments
#   - Always leave room for growth
# -----------------------------------------------------------------------------
resource "aws_subnet" "public" {
  # Associate this subnet with our VPC
  # This establishes the parent-child relationship
  vpc_id = aws_vpc.this.id

  # Subnet CIDR must be a subset of the VPC CIDR
  # Example: VPC is 10.0.0.0/16, subnet is 10.0.1.0/24
  cidr_block = var.subnet_cidr_block

  # Place subnet in a specific Availability Zone
  # AZs are isolated data centers within a region for fault tolerance
  # Example: eu-west-1a, eu-west-1b, eu-west-1c
  availability_zone = var.availability_zone

  # Automatically assign public IPv4 addresses to instances
  # This is essential for instances that need direct internet access
  # Without this, instances would need a NAT gateway for outbound traffic
  map_public_ip_on_launch = true

  tags = merge(var.tags, {
    Name        = "${var.name_prefix}-public-subnet"
    Type        = "public"
    Description = "Public subnet with internet access"
  })
}

# -----------------------------------------------------------------------------
# Internet Gateway (IGW)
# -----------------------------------------------------------------------------
# The Internet Gateway enables communication between the VPC and the internet.
# It serves two critical purposes:
#
#   1. Provides a target for internet-routable traffic in route tables
#   2. Performs Network Address Translation (NAT) for instances with public IPs
#
# Important Notes:
#   - One IGW per VPC (AWS limit)
#   - No bandwidth constraints (scales automatically)
#   - No availability risks (highly available by design)
#   - Free to create, you pay for data transfer
#
# Without an IGW:
#   - Instances cannot reach the internet
#   - Internet cannot reach instances (even with public IPs)
# -----------------------------------------------------------------------------
resource "aws_internet_gateway" "this" {
  # Attach the IGW to our VPC
  # An IGW can only be attached to one VPC at a time
  vpc_id = aws_vpc.this.id

  tags = merge(var.tags, {
    Name        = "${var.name_prefix}-igw"
    Description = "Internet Gateway for ${var.name_prefix} VPC"
  })
}

# -----------------------------------------------------------------------------
# Public Route Table
# -----------------------------------------------------------------------------
# Route tables contain rules (routes) that determine where network traffic
# is directed. This public route table:
#
#   - Routes local VPC traffic within the VPC (implicit)
#   - Routes all other traffic (0.0.0.0/0) to the Internet Gateway
#
# Route Priority:
#   - Most specific route wins (longest prefix match)
#   - 10.0.0.0/16 (local) is more specific than 0.0.0.0/0 (internet)
#   - Local traffic stays in VPC, everything else goes to internet
#
# Best Practices:
#   - Create separate route tables for public and private subnets
#   - Use explicit associations (don't rely on main route table)
#   - Document the purpose of each route
# -----------------------------------------------------------------------------
resource "aws_route_table" "public" {
  # Associate route table with our VPC
  vpc_id = aws_vpc.this.id

  # Default route: send all non-local traffic to the Internet Gateway
  # 0.0.0.0/0 is a "catch-all" CIDR that matches any IPv4 address
  # This makes the associated subnet "public"
  route {
    cidr_block = "0.0.0.0/0"          # Destination: anywhere on the internet
    gateway_id = aws_internet_gateway.this.id  # Next hop: Internet Gateway
  }

  # Note: The local route (VPC CIDR → local) is automatically added by AWS
  # You cannot modify or delete the local route

  tags = merge(var.tags, {
    Name        = "${var.name_prefix}-public-rt"
    Type        = "public"
    Description = "Route table for public subnets with internet access"
  })
}

# -----------------------------------------------------------------------------
# Route Table Association
# -----------------------------------------------------------------------------
# Associates the public subnet with the public route table.
#
# Why This Matters:
#   - Without explicit association, subnet uses the VPC's main route table
#   - Main route table may not have internet route (security best practice)
#   - Explicit associations make network topology clear and auditable
#
# One-to-Many Relationship:
#   - One route table can be associated with multiple subnets
#   - Each subnet can only have one route table association
#   - Changing association is instant (no downtime)
# -----------------------------------------------------------------------------
resource "aws_route_table_association" "public" {
  # The subnet to associate
  subnet_id = aws_subnet.public.id

  # The route table to use for this subnet
  route_table_id = aws_route_table.public.id

}
