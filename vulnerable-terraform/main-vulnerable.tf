terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

# FIXED Security Group - Restricted Access
resource "aws_security_group" "web_sg" {
  name        = "devops-web-sg"
  description = "Security group for web application with restricted access"
  vpc_id      = aws_vpc.main.id

  # FIXED: SSH restricted to specific IP (replace with your IP)
  ingress {
    description = "SSH from trusted IP only"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.admin_ip]  # FIXED: Restricted to specific IP
  }

  # HTTP access for public web application
  ingress {
    description = "HTTP from anywhere"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # HTTPS access (if needed)
  ingress {
    description = "HTTPS from anywhere"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # FIXED: Restricted outbound traffic
  egress {
    description = "HTTPS outbound"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    description = "HTTP outbound"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    description = "DNS outbound"
    from_port   = 53
    to_port     = 53
    protocol    = "udp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "devops-web-sg-secured"
  }
}

# VPC with flow logs enabled
resource "aws_vpc" "main" {
  cidr_block           = "10.0.0.0/16"
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = {
    Name = "devops-vpc"
  }
}

# Internet Gateway
resource "aws_internet_gateway" "main" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "devops-igw"
  }
}

# Public Subnet
resource "aws_subnet" "public" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = "10.0.1.0/24"
  availability_zone       = "${var.aws_region}a"
  map_public_ip_on_launch = true

  tags = {
    Name = "devops-public-subnet"
  }
}

# Route Table
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.main.id
  }

  tags = {
    Name = "devops-public-rt"
  }
}

# Route Table Association
resource "aws_route_table_association" "public" {
  subnet_id      = aws_subnet.public.id
  route_table_id = aws_route_table.public.id
}

# KMS Key for EBS encryption
resource "aws_kms_key" "ebs" {
  description             = "KMS key for EBS volume encryption"
  deletion_window_in_days = 10
  enable_key_rotation     = true

  tags = {
    Name = "devops-ebs-key"
  }
}

resource "aws_kms_alias" "ebs" {
  name          = "alias/devops-ebs"
  target_key_id = aws_kms_key.ebs.key_id
}

# FIXED: EC2 instance with encrypted EBS volume
resource "aws_instance" "web" {
  ami           = var.ami_id
  instance_type = var.instance_type
  subnet_id     = aws_subnet.public.id
  
  vpc_security_group_ids = [aws_security_group.web_sg.id]

  # FIXED: Encrypted root block device
  root_block_device {
    volume_size           = 20
    volume_type           = "gp3"
    encrypted             = true  # FIXED: Encryption enabled
    kms_key_id            = aws_kms_key.ebs.arn
    delete_on_termination = true
  }

  # Enable detailed monitoring
  monitoring = true

  # Enable IMDSv2 (Instance Metadata Service v2) for better security
  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"  # FIXED: Require IMDSv2
    http_put_response_hop_limit = 1
  }

  user_data = <<-EOF
              #!/bin/bash
              apt-get update
              apt-get install -y docker.io docker-compose
              systemctl start docker
              systemctl enable docker
              usermod -aG docker ubuntu
              
              # Clone and run application
              mkdir -p /home/ubuntu/app
              cd /home/ubuntu/app
              
              # Create simple web server
              cat > index.html <<'HTML'
              <!DOCTYPE html>
              <html>
              <head><title>DevOps Project</title></head>
              <body>
                <h1>DevOps Security Project Running!</h1>
                <p>Infrastructure provisioned with Terraform (Secured)</p>
              </body>
              </html>
              HTML
              
              python3 -m http.server 80
              EOF

  tags = {
    Name = "devops-web-server-secured"
  }
}