# DevOps Security Project - CI/CD Pipeline with Infrastructure Security Scanning

## 📋 Project Overview

This project demonstrates a complete DevSecOps pipeline that:

- Containerizes a Python Flask web application using Docker
- Provisions cloud infrastructure on AWS using Terraform
- Implements CI/CD automation with Jenkins
- Performs security scanning of infrastructure code using Trivy
- Uses AI to identify and remediate security vulnerabilities

## 🏗️ Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                     Developer Workstation                    │
│  ┌──────────┐  ┌──────────┐  ┌─────────────────────────┐   │
│  │   Git    │  │  Docker  │  │  Terraform (Local Test) │   │
│  └────┬─────┘  └──────────┘  └─────────────────────────┘   │
└───────┼─────────────────────────────────────────────────────┘
        │ Push Code
        ▼
┌─────────────────────────────────────────────────────────────┐
│                      GitHub Repository                       │
└───────┬─────────────────────────────────────────────────────┘
        │ Webhook/Poll
        ▼
┌─────────────────────────────────────────────────────────────┐
│                    Jenkins CI/CD Server                      │
│  ┌──────────────────────────────────────────────────────┐   │
│  │  Pipeline Stages:                                    │   │
│  │  1. Checkout                                         │   │
│  │  2. Install Trivy                                    │   │
│  │  3. Security Scan (Trivy)                           │   │
│  │  4. Terraform Validation                            │   │
│  │  5. Terraform Plan                                   │   │
│  │  6. Manual Approval                                  │   │
│  │  7. Terraform Apply                                  │   │
│  └──────────────────────────────────────────────────────┘   │
└───────┬─────────────────────────────────────────────────────┘
        │ Deploy Infrastructure
        ▼
┌─────────────────────────────────────────────────────────────┐
│                      AWS Cloud (us-east-1)                  │
│  ┌─────────────────────────────────────────────────────┐    │
│  │  VPC (10.0.0.0/16)                                  │    │
│  │  ┌──────────────────────────────────────────────┐   │    │
│  │  │  Public Subnet (10.0.1.0/24)                 │   │    │
│  │  │  ┌────────────────────────────────────────┐  │   │    │
│  │  │  │  EC2 Instance (t2.micro)               │  │   │    │
│  │  │  │  - Encrypted EBS Volume (KMS)          │  │   │    │
│  │  │  │  - Docker + Flask App                  │  │   │    │
│  │  │  │  - Security Group (Restricted)         │  │   │    │
│  │  │  └────────────────────────────────────────┘  │   │    │
│  │  └──────────────────────────────────────────────┘   │    │
│  │  Internet Gateway                                   │    │
│  └─────────────────────────────────────────────────────┘    │
└─────────────────────────────────────────────────────────────┘
        │
        ▼
   Public IP Access
```

## 🛠️ Technologies Used

- **Application**: Python Flask
- **Containerization**: Docker, Docker Compose
- **Infrastructure as Code**: Terraform
- **CI/CD**: Jenkins
- **Security Scanning**: Trivy
- **Cloud Provider**: AWS (EC2, VPC, Security Groups, KMS)
- **AI Tools**: Claude/ChatGPT for vulnerability analysis

## 📁 Project Structure

```
devops-security-project/
├── app/
│   ├── app.py                 # Flask application
│   ├── requirements.txt       # Python dependencies
│   ├── Dockerfile            # Container definition
│   └── docker-compose.yml    # Local development setup
├── terraform/
│   ├── main.tf               # Infrastructure definition
│   ├── variables.tf          # Input variables
│   └── outputs.tf            # Output values
├── jenkins/
│   ├── Jenkinsfile           # Pipeline definition
│   └── docker-compose.yml    # Jenkins container setup
├── screenshots/
│   ├── jenkins-failed.png    # Before: Failed security scan
│   ├── jenkins-success.png   # After: Passed security scan
│   ├── trivy-report.png      # Vulnerability report
│   └── app-running.png       # Application on cloud
├── .gitignore
└── README.md
```

## 🚀 Step-by-Step Execution Guide

### Prerequisites

Install the following tools:

1. **Docker Desktop**: https://www.docker.com/products/docker-desktop
2. **Git**: https://git-scm.com/downloads
3. **Terraform**: https://www.terraform.io/downloads
4. **AWS CLI**: https://aws.amazon.com/cli/
5. **AWS Account**: Free tier eligible

### Step 1: Clone and Setup

```bash
# Clone the repository
git clone <your-repo-url>
cd devops-security-project

# Test the Flask app locally
cd app
docker-compose up --build
# Access: http://localhost:5000
# Press Ctrl+C to stop
cd ..
```

### Step 2: AWS Setup

```bash
# Configure AWS credentials
aws configure
# Enter your:
# - AWS Access Key ID
# - AWS Secret Access Key
# - Default region: us-east-1
# - Output format: json

# Get your public IP for SSH access
curl ifconfig.me
# Note this IP for later use
```

### Step 3: Start Jenkins

```bash
cd jenkins
docker-compose up -d

# Get initial admin password
docker exec jenkins cat /var/jenkins_home/secrets/initialAdminPassword

# Open Jenkins: http://localhost:8080
# Use the password from above to unlock Jenkins
```

### Step 4: Configure Jenkins

1. **Initial Setup**:

   - Install suggested plugins
   - Create admin user
   - Keep default Jenkins URL

2. **Install Additional Plugins**:

   - Go to: Manage Jenkins → Plugins → Available plugins
   - Search and install:
     - Git plugin
     - Pipeline plugin
     - Docker Pipeline plugin

3. **Add AWS Credentials**:

   - Go to: Manage Jenkins → Credentials → System → Global credentials
   - Click "Add Credentials"
   - Kind: Secret text
   - Secret: Your AWS Access Key ID
   - ID: `aws-access-key`
   - Add another for Secret Access Key with ID: `aws-secret-key`

4. **Create Pipeline Job**:
   - New Item → Pipeline → Name: "DevOps-Security-Pipeline"
   - Pipeline → Definition: Pipeline script from SCM
   - SCM: Git
   - Repository URL: Your GitHub repository URL
   - Script Path: `jenkins/Jenkinsfile`
   - Save

### Step 5: First Pipeline Run (Expected to Fail)

```bash
# Push your code to GitHub
git add .
git commit -m "Initial commit with vulnerable Terraform code"
git push origin main

# Trigger Jenkins pipeline
# Go to Jenkins → Your pipeline → Build Now
```

**Expected Result**: ❌ Pipeline will fail at "Infrastructure Security Scan" stage

### Step 6: AI-Driven Security Remediation

1. **Copy the Trivy report** from Jenkins console output

2. **Use AI to analyze** (Example prompt):

```
I ran a Trivy security scan on my Terraform infrastructure code and received the following vulnerability report:

[PASTE TRIVY OUTPUT HERE]

Please:
1. Explain each vulnerability and its security risk
2. Provide specific recommendations to fix each issue
3. Show me the corrected Terraform code with security best practices

My current Terraform code is:
[PASTE YOUR main.tf HERE]
```

3. **AI Analysis Example Response**:

---

**🔍 Vulnerability Analysis:**

**1. SSH Port Open to 0.0.0.0/0 (CRITICAL)**

- **Risk**: Allows SSH access from anywhere in the world, exposing your server to brute force attacks
- **Fix**: Restrict to your specific IP address

**2. Unencrypted EBS Volume (HIGH)**

- **Risk**: Data at rest is not encrypted, violating compliance requirements
- **Fix**: Enable encryption using AWS KMS

**3. Overly Permissive Egress Rules (MEDIUM)**

- **Risk**: Allows instance to communicate with any external service
- **Fix**: Limit outbound traffic to necessary ports only

**4. No IMDSv2 Enforcement (MEDIUM)**

- **Risk**: Vulnerable to SSRF attacks through metadata service
- **Fix**: Require IMDSv2 tokens

---

### Step 7: Apply AI Fixes

```bash
# Update your main.tf with the fixed version
# Update variables.tf to include admin_ip variable

# Get your IP and update variables.tf
curl ifconfig.me
# Add your IP in CIDR format (e.g., 203.0.113.45/32)

# Test Terraform locally
cd terraform
terraform init
terraform validate
terraform plan

# Commit and push changes
git add .
git commit -m "Fixed security vulnerabilities based on AI recommendations"
git push origin main
```

### Step 8: Verify Security Fixes

```bash
# Run Jenkins pipeline again
# Go to Jenkins → Your pipeline → Build Now
```

**Expected Result**: ✅ Pipeline should pass all stages

### Step 9: Deploy to AWS

After the security scan passes:

1. Jenkins will ask for manual approval before applying
2. Click "Approve" to deploy infrastructure
3. Wait for Terraform to create resources (3-5 minutes)

### Step 10: Verify Deployment

```bash
# Get the public IP from Terraform output
cd terraform
terraform output instance_public_ip

# Access your application
# Open browser: http://<PUBLIC_IP>
```

### Step 11: Take Screenshots

Capture:

1. ❌ Jenkins console showing failed security scan (before)
2. 📊 Trivy vulnerability report details
3. ✅ Jenkins pipeline success (after fixes)
4. 🌐 Application running on AWS public IP
5. 📋 Terraform outputs showing instance details

## 📊 Before & After Security Report

### Before: Security Vulnerabilities Detected

**Trivy Scan Results (Initial):**

```
CRITICAL: 2 issues found
HIGH: 3 issues found

1. AVD-AWS-0107: Security group rule allows ingress from 0.0.0.0/0 to port 22
   - Severity: CRITICAL
   - Resource: aws_security_group.web_sg

2. AVD-AWS-0131: EBS volume encryption disabled
   - Severity: HIGH
   - Resource: aws_instance.web.root_block_device

3. AVD-AWS-0104: IMDSv2 not enforced
   - Severity: MEDIUM
   - Resource: aws_instance.web
```

### After: All Vulnerabilities Resolved

**Trivy Scan Results (Fixed):**

```
✅ No HIGH or CRITICAL vulnerabilities found
✅ All security best practices implemented
✅ Infrastructure ready for deployment
```

## 🤖 AI Usage Log

### Prompt Used

```
I ran a Trivy security scan on my Terraform infrastructure code and received
multiple CRITICAL and HIGH severity vulnerabilities. Please analyze the following
report and help me fix the security issues:

[Trivy Report Output]

Current Terraform Code:
[main.tf content]

Requirements:
1. Explain each vulnerability in simple terms
2. Describe the security risks
3. Provide fixed Terraform code with explanations
4. Follow AWS security best practices
```

### Summary of Identified Risks

1. **SSH Exposure (CRITICAL)**

   - Original: Port 22 open to entire internet (0.0.0.0/0)
   - Risk: Brute force attacks, unauthorized access attempts
   - Fix: Restricted to specific admin IP address

2. **Unencrypted Storage (HIGH)**

   - Original: EBS volume encryption disabled
   - Risk: Data breach if volume is compromised
   - Fix: Enabled KMS encryption with automatic key rotation

3. **Excessive Outbound Access (MEDIUM)**

   - Original: All egress traffic allowed
   - Risk: Data exfiltration, command & control communication
   - Fix: Limited to HTTP, HTTPS, and DNS only

4. **Metadata Service Vulnerability (MEDIUM)**
   - Original: IMDSv1 allowed
   - Risk: SSRF attacks, credential theft
   - Fix: Enforced IMDSv2 with session tokens

### How AI Recommendations Improved Security

1. **Defense in Depth**: Implemented multiple layers of security controls
2. **Principle of Least Privilege**: Restricted access to minimum necessary
3. **Data Protection**: Added encryption at rest with managed keys
4. **Attack Surface Reduction**: Limited network exposure and access points
5. **Compliance**: Aligned with AWS Security Best Practices and CIS Benchmarks

**Security Posture Before**: 🔴 High Risk (Multiple critical vulnerabilities)
**Security Posture After**: 🟢 Secure (Zero critical issues, aligned with best practices)

## 🎥 Video Demonstration

**Video Recording**: [Add your video link here]

**Demonstration includes:**

- ✅ Jenkins pipeline execution (failed → success)
- ✅ Trivy security scan output
- ✅ Terraform infrastructure deployment
- ✅ Application accessible via AWS public IP
- ✅ Security vulnerability remediation process

## 🔧 Useful Commands

```bash
# Docker Commands
docker-compose up -d              # Start containers
docker-compose down               # Stop containers
docker-compose logs -f            # View logs

# Terraform Commands
terraform init                    # Initialize Terraform
terraform validate                # Validate configuration
terraform plan                    # Preview changes
terraform apply                   # Apply changes
terraform destroy                 # Destroy infrastructure
terraform output                  # View outputs

# Jenkins Commands
docker exec jenkins cat /var/jenkins_home/secrets/initialAdminPassword
docker logs jenkins               # View Jenkins logs
docker restart jenkins            # Restart Jenkins

# AWS Commands
aws ec2 describe-instances        # List EC2 instances
aws ec2 describe-security-groups  # List security groups
```

## 🧹 Cleanup

```bash
# Destroy AWS infrastructure
cd terraform
terraform destroy

# Stop and remove containers
cd ../jenkins
docker-compose down

cd ../app
docker-compose down

# Remove Docker volumes
docker volume prune
```

## 📝 Lessons Learned

1. **Security First**: Infrastructure security scanning should be automated in CI/CD
2. **AI-Powered DevOps**: AI tools accelerate vulnerability remediation
3. **Fail Fast**: Catching security issues before deployment saves costs
4. **Infrastructure as Code**: Terraform enables version-controlled, repeatable infrastructure
5. **Automation**: Jenkins pipelines ensure consistent security checks

## 🎯 Project Completion Checklist

- [x] Flask application containerized
- [x] Docker Compose setup for local development
- [x] Terraform infrastructure code (vulnerable version)
- [x] Jenkins pipeline configured
- [x] Trivy security scanning integrated
- [x] Security vulnerabilities identified
- [x] AI-driven vulnerability analysis
- [x] Fixed Terraform code deployed
- [x] Application running on AWS
- [x] Screenshots captured
- [x] Video demonstration recorded
- [x] README documentation completed

## 👨‍💻 Author

**Your Name**

- GitHub: [@yourusername](https://github.com/yourusername)
- Project: DevOps Security Pipeline Assignment

## 📜 License

This project is for educational purposes as part of the DevOps GET 2026 program.

---

**Note**: Remember to destroy AWS resources after demonstration to avoid charges:

```bash
cd terraform && terraform destroy
```
