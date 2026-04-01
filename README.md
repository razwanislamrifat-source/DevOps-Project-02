# DevOps Project 02 — Scalable AWS VPC Architecture

This is my second DevOps project. I built and tested a full AWS VPC architecture locally using LocalStack and Docker. The goal was to understand how real AWS networking works — VPCs, subnets, IAM roles, EC2, flow logs, and CloudWatch — without spending money on a real AWS account.

---

## What I built

I set up a complete cloud networking environment from scratch using only the terminal and AWS CLI. Here's the architecture:

```
Internet
   │
   ▼
Internet Gateway
   │
   ▼
VPC (10.0.0.0/16)
   │
   ├── Public Subnet (10.0.1.0/24)
   │      └── EC2 Instance (Apache Web Server)
   │             └── Security Group (port 80 + 22)
   │
   ├── Route Table → IGW
   │
   └── VPC Flow Logs → CloudWatch Log Group
```

---

## Tools used

- **LocalStack 4.4.0** — runs AWS services locally in Docker
- **Docker** — containerized the Apache web server
- **AWS CLI** — provisioned all infrastructure via terminal
- **Apache (httpd:2.4)** — serves the portfolio website
- **IAM** — created roles and policies for flow logs and S3
- **S3** — stored the website files
- **CloudWatch** — set up log groups for VPC flow logs and memory metrics

---

## Project structure

```
DevOps-Project-02/
├── html-web-app/
│   ├── index.html
│   ├── Dockerfile
│   ├── css/
│   │   └── style.css
│   └── js/
│       └── main.js
└── VPC Architecture/
    ├── flow-logs.json
    ├── flow-logs-trusted.json
    ├── memory_metrics.json
    ├── s3-policy.json
    ├── script.sh
    └── start-project2.sh
```

---

## How I built it step by step

### Step 1 — Containerized the website with Docker

I wrote a Dockerfile using the official Apache image and copied my website files into it:

```bash
docker build -t my-website .
docker run -d -p 8081:80 --name razwan-website my-website
```

Website runs at `http://localhost:8081`

---

### Step 2 — Created an S3 bucket and uploaded the website files

```bash
aws --endpoint-url=http://localhost:4566 s3 mb s3://final-test-bucket
aws --endpoint-url=http://localhost:4566 s3 cp index.html s3://final-test-bucket/
aws --endpoint-url=http://localhost:4566 s3 cp css/style.css s3://final-test-bucket/css/style.css
aws --endpoint-url=http://localhost:4566 s3 cp js/main.js s3://final-test-bucket/js/main.js
```

---

### Step 3 — Created IAM role and attached policies

```bash
aws --endpoint-url=http://localhost:4566 iam create-role \
  --role-name vpc-flow-logs-role \
  --assume-role-policy-document file://flow-logs-trusted.json

aws --endpoint-url=http://localhost:4566 iam put-role-policy \
  --role-name vpc-flow-logs-role \
  --policy-name flow-logs-policy \
  --policy-document file://flow-logs.json

aws --endpoint-url=http://localhost:4566 iam put-role-policy \
  --role-name vpc-flow-logs-role \
  --policy-name memory-metrics-policy \
  --policy-document file://memory_metrics.json
```

---

### Step 4 — Built the VPC and networking

```bash
# VPC
aws --endpoint-url=http://localhost:4566 ec2 create-vpc --cidr-block 10.0.0.0/16

# Subnet
aws --endpoint-url=http://localhost:4566 ec2 create-subnet \
  --vpc-id vpc-264b954373e5247f6 --cidr-block 10.0.1.0/24

# Internet Gateway
aws --endpoint-url=http://localhost:4566 ec2 create-internet-gateway
aws --endpoint-url=http://localhost:4566 ec2 attach-internet-gateway \
  --internet-gateway-id igw-4709c20ea792a2fd5 \
  --vpc-id vpc-264b954373e5247f6

# Route Table
aws --endpoint-url=http://localhost:4566 ec2 create-route-table \
  --vpc-id vpc-264b954373e5247f6
aws --endpoint-url=http://localhost:4566 ec2 create-route \
  --route-table-id rtb-4419c8e0dbb5b1d17 \
  --destination-cidr-block 0.0.0.0/0 \
  --gateway-id igw-4709c20ea792a2fd5
```

---

### Step 5 — Launched an EC2 instance

```bash
aws --endpoint-url=http://localhost:4566 ec2 create-security-group \
  --group-name web-sg \
  --description "Web server security group" \
  --vpc-id vpc-264b954373e5247f6

aws --endpoint-url=http://localhost:4566 ec2 run-instances \
  --image-id ami-0f09ed56128e994fe \
  --instance-type t2.micro \
  --subnet-id subnet-689abf7a2d66e6c21 \
  --security-group-ids sg-b3234a1eb09ceec31 \
  --count 1
```

---

### Step 6 — Enabled VPC Flow Logs and CloudWatch

```bash
aws --endpoint-url=http://localhost:4566 ec2 create-flow-logs \
  --resource-type VPC \
  --resource-ids vpc-264b954373e5247f6 \
  --traffic-type ALL \
  --log-destination-type cloud-watch-logs \
  --log-group-name /aws/vpc/flowlogs \
  --deliver-logs-permission-arn arn:aws:iam::000000000000:role/vpc-flow-logs-role

aws --endpoint-url=http://localhost:4566 logs create-log-group \
  --log-group-name /aws/vpc/flowlogs

aws --endpoint-url=http://localhost:4566 logs create-log-group \
  --log-group-name /aws/memory/metrics
```

---

## Resource IDs

| Resource | ID |
|---|---|
| VPC | vpc-264b954373e5247f6 |
| Subnet | subnet-689abf7a2d66e6c21 |
| Internet Gateway | igw-4709c20ea792a2fd5 |
| Route Table | rtb-4419c8e0dbb5b1d17 |
| Security Group | sg-b3234a1eb09ceec31 |
| EC2 Instance | i-267761686cf3eafd6 |
| VPC Flow Log | fl-c0f069a2f19bad1da |
| S3 Bucket | final-test-bucket |
| IAM Role | vpc-flow-logs-role |

---

## How to run this project yourself

Make sure you have Docker and AWS CLI installed.

```bash
# Start LocalStack
docker run -d --name localstack \
  -p 4566:4566 -p 4510-4559:4510-4559 \
  -v /var/run/docker.sock:/var/run/docker.sock \
  localstack/localstack:4.4.0

# Run the one-click startup script
cd DevOps-Project-02
chmod +x start-project2.sh
./start-project2.sh
```

---

## What I learned

- How VPCs, subnets, and internet gateways work together
- How to write and attach IAM policies using JSON
- How to containerize a web app with Docker and Apache
- How VPC Flow Logs and CloudWatch log groups work
- How to use AWS CLI to provision infrastructure from scratch
- How LocalStack simulates AWS locally for free

---

## Author

Razwan Islam Rifat — Computer Science student learning DevOps hands-on.

GitHub: https://github.com/razwanislamrifat-source
