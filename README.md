# AWS Cloud Infrastructure with Terraform

Modular Infrastructure as Code (IaC) project that provisions a multi-Availability Zone AWS network, a least-privilege security group, and an EC2 server that automatically deploys the containerized To-Do REST API on boot.

## Architecture Overview

```text
S3 + DynamoDB (Remote Terraform State & State Locking)
        │
        ▼
Reusable VPC Module (ap-southeast-2a & ap-southeast-2b: Public/Private Subnets + IGW)
        │
        ▼
Security Group (Port 3000 Public API Access | Port 22 Restricted to Single Admin IP)
        │
        ▼
EC2 Ubuntu 24.04 Instance (user_data bootstraps Docker, PostgreSQL 16 & GHCR App Container)
