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
  name        = "devops-web-sg-secured"
  description = "Security group for web application with restricted access"
  vpc_id      = aws_vpc.main.id

  # FIXED: SSH restricted to specific admin IP only
  ingress {
    description = "SSH from admin IP only"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.admin_ip]  # FIXED: No longer 0.0.0.0/0
  }

  # HTTP access for public web application (acceptable for web servers)
  ingress {
    description = "HTTP from internet"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]  # Public web access - expected
  }

  # HTTPS access (best practice)
  ingress {
    description = "HTTPS from internet"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]  # Public web access - expected
  }

  # FIXED: Restricted outbound traffic - HTTPS only
  egress {
    description = "HTTPS outbound for updates"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # FIXED: HTTP outbound for package repositories
  egress {
    description = "HTTP outbound for packages"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # FIXED: DNS outbound
  egress {
    description = "DNS queries"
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

# VPC with DNS enabled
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

# Public Subnet (acceptable for web servers needing public access)
resource "aws_subnet" "public" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = "10.0.1.0/24"
  availability_zone       = "${var.aws_region}a"
  map_public_ip_on_launch = true  # Required for public web server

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

# FIXED: KMS Key for EBS encryption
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

# FIXED: EC2 instance with encrypted EBS and IMDSv2
resource "aws_instance" "web" {
  ami           = var.ami_id
  instance_type = var.instance_type
  subnet_id     = aws_subnet.public.id

  vpc_security_group_ids = [aws_security_group.web_sg.id]

  # FIXED: Encrypted root block device with KMS
  root_block_device {
    volume_size           = 20
    volume_type           = "gp3"
    encrypted             = true              # FIXED: Encryption enabled
    kms_key_id            = aws_kms_key.ebs.arn
    delete_on_termination = true
  }

  # FIXED: Enable detailed monitoring
  monitoring = true

  # FIXED: Enforce IMDSv2 (protects against SSRF attacks)
  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"  # FIXED: IMDSv2 required
    http_put_response_hop_limit = 1
    instance_metadata_tags      = "enabled"
  }

  # User data to setup web server
  user_data = base64encode(<<-EOF
              #!/bin/bash
              set -e
              
              # Update system
              apt-get update
              apt-get upgrade -y
              
              # Install Docker
              apt-get install -y docker.io docker-compose
              systemctl start docker
              systemctl enable docker
              usermod -aG docker ubuntu
              
              # Create application directory
              mkdir -p /home/ubuntu/app
              cd /home/ubuntu/app
              
              # Create web application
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
                  .status { background: rgba(0, 255, 0, 0.2); padding: 15px; border-radius: 5px; margin: 10px 0; }
                  .security { background: rgba(0, 150, 255, 0.2); padding: 15px; border-radius: 5px; margin: 10px 0; }
                  ul { list-style: none; padding: 0; }
                  li { padding: 5px 0; }
                  li:before { content: "✓ "; color: #00ff00; font-weight: bold; }
                </style>
              </head>
              <body>
                <div class="container">
                  <h1>🚀 DevOps Security Project</h1>
                  <div class="status">
                    <h2>✅ Application Status: Running</h2>
                    <p><strong>Infrastructure:</strong> AWS (Secured)</p>
                    <p><strong>Deployment:</strong> Terraform + Jenkins</p>
                  </div>
                  <div class="security">
                    <h3>🔒 Security Improvements Applied:</h3>
                    <ul>
                      <li>SSH restricted to admin IP only</li>
                      <li>EBS volume encrypted with KMS</li>
                      <li>Outbound traffic limited to necessary ports</li>
                      <li>IMDSv2 enforced for metadata access</li>
                      <li>Detailed monitoring enabled</li>
                      <li>All security vulnerabilities remediated</li>
                    </ul>
                  </div>
                </div>
              </body>
              </html>
              HTML
              
              # Start web server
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

# CloudWatch Log Group for monitoring (best practice)
resource "aws_cloudwatch_log_group" "instance_logs" {
  name              = "/aws/ec2/devops-web-server"
  retention_in_days = 7

  tags = {
    Name = "devops-instance-logs"
  }
}