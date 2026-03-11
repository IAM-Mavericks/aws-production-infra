# 🏗️ AWS Production Infrastructure

Production-grade 3-tier AWS architecture built with Terraform. Designed for high availability, auto-scaling, and security across multiple availability zones.

---

## 📐 Architecture Overview
```
Internet
    ↓
Application Load Balancer (Public Subnets - us-east-1a, us-east-1b)
    ↓
Auto Scaling Group: 2–6 EC2 instances (Private Subnets)
    ↓
RDS MySQL 8.0 (Private Subnets - Multi-AZ)
```

---

## 🛠️ Infrastructure Components

### Networking
- VPC with CIDR `10.0.0.0/16`
- 2 Public Subnets across 2 Availability Zones
- 2 Private Subnets across 2 Availability Zones
- Internet Gateway for public internet access
- NAT Gateways (one per AZ) for private subnet egress
- Route tables with proper traffic separation

### Security
- ALB Security Group: allows ports 80/443 from internet
- EC2 Security Group: allows traffic from ALB only
- RDS Security Group: allows port 3306 from EC2 only
- IAM roles with least-privilege access
- No SSH ports open — access via AWS SSM Session Manager

### Compute
- EC2 Launch Template with Amazon Linux 2023
- Auto Scaling Group: min=2, max=6, desired=2
- CPU-based scaling: scale out at 70%, scale in at 30%
- CloudWatch alarms for automated scaling decisions
- ELB health checks with 300s grace period

### Database
- RDS MySQL 8.0 on db.t3.micro
- Encrypted storage (AES-256)
- Automated backups
- Custom parameter group with slow query logging
- Enhanced monitoring via IAM role

### Load Balancer
- Application Load Balancer in public subnets
- Target group with HTTP health checks every 30s
- Auto-registers new ASG instances automatically

### State Management
- Remote state stored in S3 with AES-256 encryption
- State locking via DynamoDB (prevents concurrent applies)
- S3 versioning enabled for state history

---

## 📁 Repository Structure
```
aws-production-infra/
└── terraform/
    ├── modules/
    │   ├── networking/     # VPC, subnets, IGW, NAT, routes
    │   ├── security/       # Security groups
    │   ├── compute/        # EC2, ASG, Launch template
    │   ├── database/       # RDS MySQL
    │   └── alb/            # Application Load Balancer
    └── environments/
        └── dev/
            ├── main.tf         # Provider + module calls
            ├── variables.tf    # All input variables
            ├── outputs.tf      # Infrastructure outputs
            ├── vpc.tf          # Networking resources
            ├── security_groups.tf
            ├── compute.tf
            ├── database.tf
            ├── alb.tf
            └── backend.tf      # S3 remote state config
```

---

## 🚀 Deployment

### Prerequisites
- AWS CLI configured with IAM user credentials
- Terraform >= 1.0 installed
- S3 bucket and DynamoDB table for remote state

### Deploy
```bash
cd terraform/environments/dev
terraform init
terraform plan
terraform apply
```

### Destroy
```bash
terraform destroy
```

---

## 📊 Key Design Decisions

**Why Multi-AZ?**
Single AZ means a single point of failure. Multi-AZ ensures the application survives an entire AWS data center outage with automatic failover.

**Why private subnets for EC2 and RDS?**
Compute and database layers should never be directly accessible from the internet. All traffic must pass through the ALB, which acts as the single controlled entry point.

**Why NAT Gateway per AZ?**
A single NAT Gateway is itself a single point of failure. One per AZ ensures private instances can still reach the internet even if one AZ goes down.

**Why remote state?**
Local state files make team collaboration impossible and create a single point of failure. S3 + DynamoDB provides secure, versioned, locked state accessible by any authorized engineer.

---

## 🔐 Security Considerations

- All EC2 instances use IAM roles — no hardcoded credentials
- RDS password should be rotated to AWS Secrets Manager in production
- CloudTrail should be enabled for audit logging in production
- AWS Config rules recommended for compliance monitoring

---

## 📈 Scaling Behavior

| Metric | Threshold | Action |
|--------|-----------|--------|
| CPU > 70% | 2 consecutive periods | Add 2 instances |
| CPU < 30% | 2 consecutive periods | Remove 1 instance |
| Cooldown | 300 seconds | Prevent thrashing |

---

*Built with Terraform | AWS | Infrastructure as Code*
