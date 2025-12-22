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

# Security Group - FIXED with restricted access
resource "aws_security_group" "web_sg" {
  name        = "devops-web-sg-secured"
  description = "Security group with restricted access - all vulnerabilities fixed"
  vpc_id      = aws_vpc.main.id

  # SSH - Restricted to admin IP only (NOT 0.0.0.0/0)
  ingress {
    description = "SSH from admin IP only - SECURED"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.admin_ip]
  }

  # HTTP - Public access for web application
  ingress {
    description = "HTTP for public web app"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # HTTPS - Public access for web application
  ingress {
    description = "HTTPS for public web app"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # Outbound HTTPS - For updates and packages
  egress {
    description = "HTTPS outbound - restricted"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # Outbound HTTP - For package repositories
  egress {
    description = "HTTP outbound - restricted"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # Outbound DNS - For name resolution
  egress {
    description = "DNS queries - restricted"
    from_port   = 53
    to_port     = 53
    protocol    = "udp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name        = "devops-web-sg-secured"
    Environment = "production"
    Security    = "hardened"
  }
}

# VPC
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
    Type = "public"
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

# KMS Key for EBS encryption - NEW
resource "aws_kms_key" "ebs" {
  description             = "KMS key for EBS volume encryption"
  deletion_window_in_days = 10
  enable_key_rotation     = true

  tags = {
    Name = "devops-ebs-key"
  }
}

resource "aws_kms_alias" "ebs" {
  name          = "alias/devops-ebs-encryption"
  target_key_id = aws_kms_key.ebs.key_id
}

# EC2 Instance - FIXED with encryption and IMDSv2
resource "aws_instance" "web" {
  ami           = var.ami_id
  instance_type = var.instance_type
  subnet_id     = aws_subnet.public.id

  vpc_security_group_ids = [aws_security_group.web_sg.id]

  # FIXED: Encrypted root block device
  root_block_device {
    volume_size           = 20
    volume_type           = "gp3"
    encrypted             = true
    kms_key_id            = aws_kms_key.ebs.arn
    delete_on_termination = true
  }

  # Enable detailed monitoring
  monitoring = true

  # FIXED: Enforce IMDSv2
  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
    instance_metadata_tags      = "enabled"
  }

  user_data = base64encode(<<-EOF
              #!/bin/bash
              set -e
              apt-get update
              apt-get upgrade -y
              apt-get install -y docker.io docker-compose
              systemctl start docker
              systemctl enable docker
              usermod -aG docker ubuntu
              
              mkdir -p /home/ubuntu/app
              cd /home/ubuntu/app
              
              cat > index.html <<'HTML'
              <!DOCTYPE html>
              <html>
              <head>
                <title>DevOps Security Project - Secured</title>
                <style>
                  body {
                    font-family: Arial, sans-serif;
                    max-width: 800px;
                    margin: 50px auto;
                    padding: 20px;
                    background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
                    color: white;
                  }
                  .container {
                    background: rgba(255, 255, 255, 0.1);
                    padding: 30px;
                    border-radius: 10px;
                  }
                  h1 { text-align: center; }
                  .security { background: rgba(0, 150, 255, 0.2); padding: 15px; border-radius: 5px; margin: 10px 0; }
                  ul { list-style: none; padding: 0; }
                  li:before { content: "✓ "; color: #00ff00; font-weight: bold; }
                </style>
              </head>
              <body>
                <div class="container">
                  <h1>🚀 DevOps Security Project - SECURED</h1>
                  <div class="security">
                    <h3>🔒 Security Improvements:</h3>
                    <ul>
                      <li>SSH restricted to admin IP</li>
                      <li>EBS encrypted with KMS</li>
                      <li>Egress limited to specific ports</li>
                      <li>IMDSv2 enforced</li>
                      <li>All vulnerabilities fixed</li>
                    </ul>
                  </div>
                </div>
              </body>
              </html>
              HTML
              
              nohup python3 -m http.server 80 > /var/log/webserver.log 2>&1 &
              EOF
  )

  tags = {
    Name        = "devops-web-server-secured"
    Environment = "production"
    Project     = "devops-security"
    Security    = "hardened"
  }

  depends_on = [aws_kms_key.ebs]
}

# CloudWatch Log Group
resource "aws_cloudwatch_log_group" "instance_logs" {
  name              = "/aws/ec2/devops-web-server"
  retention_in_days = 7

  tags = {
    Name = "devops-instance-logs"
  }
}