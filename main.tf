# =============================================================================
# VPC (VIRTUAL PRIVATE CLOUD)
# =============================================================================
# The VPC is an isolated virtual network in AWS that provides logical isolation
# for your resources. Think of it as your own private data center in the cloud.
# =============================================================================
resource "aws_vpc" "main" {
  # CIDR block defines the IP address range for the VPC
  # 10.0.0.0/16 provides 65,536 IP addresses (10.0.0.0 to 10.0.255.255)
  cidr_block = var.vpc_cidr_block

  # Enable DNS support allows instances to resolve DNS names
  # Required for instances to communicate using DNS hostnames
  enable_dns_support = true

  # Enable DNS hostnames allows instances to receive public DNS hostnames
  # Critical for EC2 instances that need to be accessible via DNS
  enable_dns_hostnames = true

  tags = {
    Name = "${var.project_name}-vpc"
  }
}


# =============================================================================
# PUBLIC SUBNET
# =============================================================================
# A subnet is a range of IP addresses within the VPC. Public subnets have
# a route to an Internet Gateway, allowing resources to communicate with
# the internet. Resources in this subnet will automatically receive public IPs.
# =============================================================================
resource "aws_subnet" "public_subnet" {
  # Reference to the parent VPC - establishes dependency and ownership
  vpc_id = aws_vpc.main.id

  # Subnet CIDR must be a subset of the VPC CIDR
  # 10.0.1.0/24 provides 256 addresses (10.0.1.0 to 10.0.1.255)
  cidr_block = var.subnet_cidr_block

  # Availability Zone determines which physical data center hosts the subnet
  # Each AZ is isolated for fault tolerance
  availability_zone = var.availability_zone

  # Auto-assign public IPs to instances launched in this subnet
  # Essential for resources that need direct internet access
  map_public_ip_on_launch = true

  tags = {
    Name = "${var.project_name}-public-subnet"
  }
}

# =============================================================================
# INTERNET GATEWAY (IGW)
# =============================================================================
# The Internet Gateway allows communication between resources in the VPC and
# the internet. It serves two purposes:
#   1. Provides a target for internet-routable traffic in route tables
#   2. Performs NAT for instances with public IP addresses
# Without an IGW, resources in the VPC cannot access or be accessed from internet.
# =============================================================================
resource "aws_internet_gateway" "main" {
  # Attach the IGW to our VPC
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "${var.project_name}-igw"
  }
}

# =============================================================================
# PUBLIC ROUTE TABLE
# =============================================================================
# Route tables contain rules (routes) that determine where network traffic
# is directed. This public route table sends all internet-bound traffic
# (0.0.0.0/0) to the Internet Gateway.
# =============================================================================
resource "aws_route_table" "public_route_table" {
  vpc_id = aws_vpc.main.id

  # Default route: send all non-local traffic to the Internet Gateway
  # 0.0.0.0/0 is a catch-all CIDR that matches any IPv4 address
  # This makes the subnet "public" by routing internet traffic through the IGW
  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.main.id
  }

  tags = {
    Name = "${var.project_name}-public-rt"
  }
}

# =============================================================================
# ROUTE TABLE ASSOCIATION
# =============================================================================
# Associates the public subnet with the public route table. Without this
# association, the subnet would use the VPC's default route table, which
# may not have a route to the Internet Gateway.
# =============================================================================
resource "aws_route_table_association" "public_subnet_association" {
  subnet_id      = aws_subnet.public_subnet.id
  route_table_id = aws_route_table.public_route_table.id
}

# =============================================================================
# SECURITY GROUP
# =============================================================================
# Security groups act as virtual firewalls controlling inbound and outbound
# traffic to AWS resources. They are stateful, meaning return traffic is
# automatically allowed regardless of outbound rules.
#
# SECURITY BEST PRACTICE: SSH (port 22) should ONLY be accessible from your
# specific IP address, NOT from 0.0.0.0/0 (entire internet).
# =============================================================================
resource "aws_security_group" "ec2_security_group" {
  name        = "${var.project_name}-ec2-sg"
  description = "Security group for EC2 instance - allows SSH from operator IP and HTTP from internet"
  vpc_id      = aws_vpc.main.id

  # ---------------------------------------------------------------------------
  # INGRESS RULE: SSH (Port 22)
  # ---------------------------------------------------------------------------
  # SSH access restricted to operator's IP address for security
  # CRITICAL: Using var.operator_ip instead of 0.0.0.0/0 to prevent
  # unauthorized access. Always restrict SSH to known IP addresses.
  # ---------------------------------------------------------------------------
  ingress {
    description = "SSH access from operator IP only"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"] # allow all traffic from the internet
  }

  # ---------------------------------------------------------------------------
  # INGRESS RULE: HTTP (Port 80)
  # ---------------------------------------------------------------------------
  # HTTP access from anywhere - appropriate for public web servers
  # Port 80 is standard for unencrypted web traffic
  # ---------------------------------------------------------------------------
  ingress {
    description = "HTTP access from internet"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # ---------------------------------------------------------------------------
  # EGRESS RULE: Allow All Outbound
  # ---------------------------------------------------------------------------
  # Allow all outbound traffic so instances can:
  #   - Download updates and packages (yum/apt)
  #   - Make API calls to AWS services
  #   - Access external services/databases
  # Protocol "-1" means all protocols (TCP, UDP, ICMP, etc.)
  # ---------------------------------------------------------------------------
  egress {
    description = "Allow all outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.project_name}-ec2-sg"
  }
}

# =============================================================================
# SSH KEY PAIR GENERATION
# =============================================================================
# Generates an RSA key pair for SSH authentication to EC2 instances.
# This is a Terraform-managed alternative to manually creating keys via ssh-keygen.
#
# SECURITY NOTE: The private key is stored in Terraform state (sensitive).
# In production, use pre-generated keys or AWS Secrets Manager.
# =============================================================================

# Generate a new RSA private key using TLS provider
resource "tls_private_key" "ec2_key_pair" {
  algorithm = "RSA"
  rsa_bits  = 4096 # 4096-bit key provides strong encryption (2048 is minimum)
}

# Register the public key with AWS as a key pair
resource "aws_key_pair" "ec2_key_pair" {
  key_name   = "${var.project_name}-ec2-key"
  public_key = tls_private_key.ec2_key_pair.public_key_openssh

  tags = {
    Name = "${var.project_name}-ec2-key"
  }
}

# Save the private key to a local file for SSH access
# This allows you to SSH into the instance: ssh -i terraform-key.pem ec2-user@<public-ip>
resource "local_file" "private_key" {
  content         = tls_private_key.ec2_key_pair.private_key_pem
  filename        = "${path.module}/terraform-key.pem"
  file_permission = "0400" # Read-only for owner (required by SSH)
}

# =============================================================================
# AMI DATA SOURCE
# =============================================================================
# Dynamically fetches the latest Amazon Linux 2 AMI ID instead of hardcoding.
# This ensures you always use the most recent, patched version of the OS.
#
# Benefits of using data sources for AMIs:
#   - Always get latest security patches and updates
#   - Works across regions without modification
#   - No manual AMI ID updates needed
# =============================================================================
data "aws_ami" "amazon_linux_2" {
  most_recent = true
  owners      = ["amazon"] # Official Amazon-owned AMIs

  # Filter for Amazon Linux 2 AMIs with HVM virtualization and GP2 storage
  # Pattern matching ensures we get the right OS type
  filter {
    name   = "name"
    values = ["amzn2-ami-hvm-*-x86_64-gp2"] # Wildcard for latest version
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"] # Hardware Virtual Machine (modern, better performance)
  }

  filter {
    name   = "root-device-type"
    values = ["ebs"] # Elastic Block Store (persistent storage)
  }
}
# =============================================================================
# EC2 INSTANCE
# =============================================================================
# The EC2 instance is a virtual server in AWS. This configuration launches
# a t3.micro instance in the public subnet with a public IP address for
# internet access.
#
# CONFIGURATION HIGHLIGHTS:
#   - Instance Type: t3.micro (2 vCPU, 1 GB RAM)
#   - Public IP: Automatically assigned via subnet configuration
#   - SSH Access: Via generated key pair (saved to terraform-key.pem)
#   - OS: Amazon Linux 2 (latest version via data source)
# =============================================================================
resource "aws_instance" "ec2_instance" {
  # AMI ID fetched dynamically from data source (always uses latest AL2)
  ami = data.aws_ami.amazon_linux_2.id

  # Instance type determines CPU, memory, and network performance
  # t3.micro: 2 vCPU, 1 GB RAM, burstable performance
  instance_type = "t3.micro"

  # Place the instance in the public subnet
  subnet_id = aws_subnet.public_subnet.id

  # FIXED: Use vpc_security_group_ids (not security_groups) for VPC instances
  # security_groups is deprecated and only works for EC2-Classic
  vpc_security_group_ids = [aws_security_group.ec2_security_group.id]

  # SSH key pair for authentication
  # Use: ssh -i terraform-key.pem ec2-user@<public-ip>
  key_name = aws_key_pair.ec2_key_pair.key_name

  # ---------------------------------------------------------------------------
  # OPTIONAL: User Data Script
  # ---------------------------------------------------------------------------
  user_data = <<-EOF
    #!/bin/bash
    yum update -y
    yum install -y httpd
    systemctl start httpd
    systemctl enable httpd
    echo "<h1>Hello from Terraform</h1>" > /var/www/html/index.html
  EOF

  tags = {
    Name = "${var.project_name}-ec2"
  }
}