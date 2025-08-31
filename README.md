# TravelMemory Application Deployment on AWS

This document describes the architecture and step-by-step process for deploying the **TravelMemory** application on AWS using VPC, Auto Scaling Groups (ASGs), Load Balancers, and Security Groups.

---

## 1. VPC Setup

**VPC Name:** `TravelMemory-VPC`
**CIDR:** `192.168.0.0/16`

### Subnets
- **Public Subnets (Frontend ASG)**
  - ca-central-1a: `192.168.1.0/24`
  - ca-central-1b: `192.168.2.0/24`
- **Private Subnets (Backend ASG)**
  - ca-central-1a: `192.168.11.0/24`
  - ca-central-1b: `192.168.12.0/24`

### Shared Infrastructure
- Internet Gateway (IGW)
- NAT Gateways (1 per AZ)
- Route Tables for public and private subnets
- Security Groups for ALBs and EC2 instances

---

## 2. Launch Templates

### Frontend Launch Template (`Frontend-LT`)
- AMI: Amazon Linux 2023
- Instance Type: `t3.small`
- Security Group: `Frontend-SG`
- Subnet: Auto-assigned from Public Subnets
- User Data: Frontend setup script ( user_data_script_backend.sh )

### Backend Launch Template (`Backend-LT`)
- AMI: Amazon Linux 2023
- Instance Type: `t3.medium`
- Security Group: `Backend-SG`
- Subnet: Auto-assigned from Private Subnets
- User Data: Backend setup script ( user_data_script_frontend.sh )

---

## 3. Auto Scaling Groups

### Frontend ASG (`TravelMemory-Frontend-ASG`)
- Launch Template: `Frontend-LT`
- Capacity: min=1, max=2, desired=1
- Subnets: `192.168.1.0/24`, `192.168.2.0/24` (public)
- Target Group: `Frontend-TG`
- Health Check: `HTTP:80/health`

### Backend ASG (`TravelMemory-Backend-ASG`)
- Launch Template: `Backend-LT`
- Capacity: min=1, max=2, desired=1
- Subnets: `192.168.11.0/24`, `192.168.12.0/24` (private)
- Target Group: `Backend-TG`
- Health Check: `HTTP:3001/health`

---

## 4. Load Balancers

### Frontend ALB (`TravelMemory-Frontend-ALB`)
- Type: Application Load Balancer (Internet-facing)
- Subnets: Public subnets
- Security Group: `ALB-Frontend-SG`
- Inbound Rules: HTTP(80), HTTPS(443) from `0.0.0.0/0`
- Outbound Rules: HTTP(80) to `Frontend-SG`
- Target Group: `Frontend-TG`
  - Protocol: HTTP, Port: 80
  - Health Check Path: `/health`

### Backend ALB (`TravelMemory-Backend-ALB`)
- Type: Application Load Balancer (Internal)
- Subnets: Private subnets
- Security Group: `ALB-Backend-SG`
- Inbound Rules: HTTP(3001) from `Frontend-SG`
- Outbound Rules: HTTP(3001) to `Backend-SG`
- Target Group: `Backend-TG`
  - Protocol: HTTP, Port: 3001
  - Health Check Path: `/health`

---

## 5. Security Groups

### ALB-Frontend-SG
- **Inbound:**
  - HTTP(80), HTTPS(443) from `0.0.0.0/0`
- **Outbound:**
  - HTTP(80) to `Frontend-SG`

### ALB-Backend-SG
- **Inbound:**
  - HTTP(3001) from `Frontend-SG`
- **Outbound:**
  - HTTP(3001) to `Backend-SG`

### Frontend-SG
- **Inbound:**
  - HTTP(80) from `ALB-Frontend-SG`
  - SSH(22) from admin IP
- **Outbound:**
  - HTTP(3001) to `ALB-Backend-SG`
  - HTTPS(443) to `0.0.0.0/0` (npm, git)
  - HTTP(80) to `0.0.0.0/0`

### Backend-SG
- **Inbound:**
  - HTTP(3001) from `ALB-Backend-SG`
  - HTTP(3001) from `Frontend-SG`
  - SSH(22) from `Frontend-SG`
- **Outbound:**
  - HTTPS(443) to MongoDB Atlas
  - HTTP(80) to `0.0.0.0/0`

---

## 6. Application Flow

1. User accesses `TravelMemory-Frontend-ALB` via HTTP/HTTPS.
2. ALB forwards traffic to `Frontend-ASG` instances (port 80).
3. Frontend instances make API calls to `TravelMemory-Backend-ALB` (internal, port 3001).
4. Backend ALB routes traffic to `Backend-ASG` instances (port 3001).
5. Backend instances communicate with MongoDB Atlas over the internet via whitelisting.

---

## 7. Key Considerations
- Ensure `/health` endpoints are implemented in frontend and backend apps.
- NAT Gateways are required for backend instances to download dependencies and connect to MongoDB Atlas.
- Security group references must be carefully set to allow only required traffic.
- Scaling policies can be added to ASGs based on CPU or request count.

---
- registeration for ssl certificate on domain via scm
<img width="1382" height="539" alt="Screenshot 2025-08-13 012056" src="https://github.com/user-attachments/assets/9c8b554e-15c8-4af9-bbd3-000d351e4e39" />


<img width="1709" height="635" alt="Screenshot 2025-08-22 225931" src="https://github.com/user-attachments/assets/9976cf67-10aa-4c99-9321-8a021365dddd" />

- cloudflare setting for alb for domain nileshjadhav.in
<img width="1465" height="427" alt="Screenshot 2025-08-13 015905" src="https://github.com/user-attachments/assets/0d6cd080-88d4-4342-a863-610aa4631494" />


## 8. Next Steps
- Implement CI/CD pipeline for app deployment (e.g., CodePipeline or GitHub Actions).
- Add monitoring with CloudWatch and alarms.
- Configure Route 53 DNS for friendly domain names.
- Enable HTTPS certificates via ACM.

---

✅ This setup ensures **high availability**, **scalability**, and **secure communication** between frontend and backend tiers.

