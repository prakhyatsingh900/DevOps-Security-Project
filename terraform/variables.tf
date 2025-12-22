variable "aws_region" {
  description = "AWS region to deploy resources"
  type        = string
  default     = "us-east-1"
}

variable "instance_type" {
  description = "EC2 instance type"
  type        = string
  default     = "t2.micro"
}

variable "ami_id" {
  description = "AMI ID for EC2 instance (Ubuntu 22.04 LTS)"
  type        = string
  default     = "ami-0c7217cdde317cfec"  # Ubuntu 22.04 LTS in us-east-1
}

variable "admin_ip" {
  description = "Admin IP address for SSH access (CIDR notation)"
  type        = string
  default     = "2405:201:31:2b19:84d1:e1ab:f67f:f49a/32"  # Replace with your actual IP
}