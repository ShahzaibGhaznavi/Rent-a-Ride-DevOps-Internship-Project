# Task 16 — AWS Infrastructure Provisioning with Terraform and Kubernetes

## 1. Objective

Provision AWS infrastructure using Terraform and deploy the Rent-a-Ride application on a self-managed Kubernetes (Kind) cluster hosted on a private EC2 instance.

The Application Load Balancer (ALB) is created manually through the AWS Console, as required by the task.

## 2. Architecture

- AWS Region: ap-south-1 (Mumbai)
- VPC CIDR: 10.20.0.0/16
- Two Availability Zones
- Two public subnets
- Two private subnets
- Internet Gateway
- One NAT Gateway (cost-saving, single-AZ design)
- Public Bastion EC2 instance
- Private EC2 instance running Docker and Kind
- Kubernetes application namespace: rent-a-ride
- Traefik Ingress Controller
- Manually provisioned internet-facing Application Load Balancer

### Traffic flow

Internet → ALB (HTTP 80) → Private EC2 (HTTP 80) → Kind node → Traefik → Frontend / Backend

## 3. Prerequisites

Install and configure:

- AWS CLI
- Terraform
- Git
- SSH key pair

The public key is supplied to Terraform. Never upload or commit the private key.

Configure AWS credentials and verify:

```bash
aws sts get-caller-identity
aws configure get region
```

Expected region: ap-south-1.

## 4. Terraform configuration

Terraform configurations are separated into two directories:

- `terraform/task-16/networking`
- `terraform/task-16/compute`

The networking configuration creates the VPC, subnets, gateways and route tables.

The compute configuration reads the networking state and creates the Bastion, private EC2, security groups and ECR read-only IAM instance profile.

### 4.1 Configure variables

Create `terraform/task-16/compute/terraform.tfvars` with your own values:

```hcl
aws_region            = "ap-south-1"
project_name          = "rent-a-ride-task16"
public_key_path       = "C:/path/to/your-key.pub"
allowed_ssh_cidr      = "YOUR_PUBLIC_IP/32"
bastion_instance_type = "t3.micro"
private_instance_type = "t3.medium"
```

Do not commit `terraform.tfvars` or private SSH keys.

### 4.2 Validate and plan networking

```bash
cd terraform/task-16/networking
terraform init
terraform fmt -check
terraform validate
terraform plan
```

Review the plan before creating resources.

### 4.3 Create networking infrastructure

After approval:

```bash
terraform apply
```

This creates the networking resources and the local Terraform state consumed by the compute configuration.

### 4.4 Validate and plan compute

```bash
cd ../compute
terraform init
terraform fmt -check
terraform validate
terraform plan
```

Review the plan carefully. Confirm that the private EC2 uses the private subnet and has no public IP.

### 4.5 Create compute infrastructure

After approval:

```bash
terraform apply
```

Terraform creates the Bastion and private EC2 instances.

The private EC2 user-data script installs Docker, AWS CLI v2, kubectl, Kind and Helm. It then clones the project branch and runs `scripts/deploy-kind.sh`.

Check EC2 user-data execution from the private instance:

```bash
sudo cloud-init status --wait
sudo tail -n 100 /var/log/task16-setup.log
```

## 5. SSH access

Connect to the Bastion from your local machine:

```bash
ssh -i ~/.ssh/terra-key-ec2 ubuntu@BASTION_PUBLIC_IP
```

From the Bastion, connect to the private EC2 using the private key securely transferred to the Bastion:

```bash
ssh -i ~/terra-key-ec2 ubuntu@PRIVATE_EC2_PRIVATE_IP
```

Alternatively, use SSH ProxyJump from your local machine:

```bash
ssh -i ~/.ssh/terra-key-ec2 \
  -J ubuntu@BASTION_PUBLIC_IP \
  ubuntu@PRIVATE_EC2_PRIVATE_IP
```

Do not expose private SSH keys or copy them into the Git repository.

## 6. Kubernetes deployment

The deployment automation is:

```bash
scripts/deploy-kind.sh
```

It performs the following operations:

1. Checks required tools and AWS credentials.
2. Authenticates Docker with Amazon ECR.
3. Pulls frontend and backend container images.
4. Creates the Kind cluster if it does not exist.
5. Loads application images into Kind.
6. Creates the application namespace and backend secrets.
7. Deploys MongoDB, backend and frontend.
8. Installs Metrics Server and configures HPA.
9. Installs Traefik and applies the Ingress resource.

Verify the cluster:

```bash
kind get clusters
kubectl get nodes
kubectl get pods -n rent-a-ride
kubectl get services -n rent-a-ride
kubectl get hpa -n rent-a-ride
kubectl get ingress -n rent-a-ride
kubectl get pods -n traefik
```

## 7. Manual Application Load Balancer setup

Create the ALB manually in the AWS Console.

### 7.1 Create the ALB

- Load balancer type: Application Load Balancer
- Scheme: Internet-facing
- IP address type: IPv4
- VPC: Task 16 VPC
- Mappings: select both public subnets in separate Availability Zones
- Security group: the Terraform-created `rent-a-ride-task16-alb-sg`

The ALB security group permits inbound HTTP on port 80.

### 7.2 Create a target group

- Target type: Instances
- Protocol: HTTP
- Port: 80
- VPC: Task 16 VPC
- Health check protocol: HTTP
- Health check path: `/`

Register the private EC2 instance as a target.

### 7.3 Configure the listener

Create an HTTP listener on port 80 and forward requests to the target group.

### 7.4 Security group verification

The private EC2 security group must allow inbound TCP port 80 from the ALB security group.

The Bastion security group should allow SSH only from the administrator's public IP.

## 8. Application verification

After the ALB target becomes healthy:

```bash
curl -I http://ALB_DNS_NAME
```

Open the ALB DNS name in a browser:

```text
http://ALB_DNS_NAME
```

Verify frontend and API routes. Also check the ALB target group's health status in the AWS Console.

## 9. Troubleshooting

### EC2 user-data failure

```bash
sudo cloud-init status --long
sudo tail -n 200 /var/log/cloud-init-output.log
sudo tail -n 200 /var/log/task16-setup.log
```

### ECR authentication or image pull failure

```bash
aws sts get-caller-identity
aws ecr get-login-password --region ap-south-1 |
  docker login --username AWS --password-stdin \
  332730082659.dkr.ecr.ap-south-1.amazonaws.com
```

Check that the private EC2 instance profile has ECR read-only permissions and that private subnet internet access through NAT is working.

### Kubernetes troubleshooting

```bash
kubectl get pods -A
kubectl get events -n rent-a-ride --sort-by=.lastTimestamp
kubectl describe pods -n rent-a-ride
kubectl logs deployment/backend -n rent-a-ride
kubectl logs deployment/frontend -n rent-a-ride
```

### ALB target unhealthy

Check:

- ALB and private EC2 are in the same VPC.
- ALB uses both public subnets.
- Target group registers the correct private EC2 instance on port 80.
- Private EC2 security group permits port 80 from the ALB security group.
- Kind node port mapping exposes port 80.
- Traefik is running and the Ingress routes are configured.
- Health check path `/` returns a successful response.

## 10. Cleanup

To avoid ongoing AWS charges:

1. Delete the manually created ALB.
2. Delete its target group.
3. Remove any manually created resources not managed by Terraform.
4. Destroy compute resources:

```bash
cd terraform/task-16/compute
terraform destroy
```

5. Destroy networking resources:

```bash
cd ../networking
terraform destroy
```

Destroy compute before networking because compute depends on the networking state.

NAT Gateways, Elastic IPs and load balancers can incur charges while provisioned. Verify that all resources have been removed.

## 11. Important notes

- The NAT Gateway is deployed in one Availability Zone to reduce cost; this is not a highly available NAT design.
- The ALB is manually created, not managed by Terraform.
- The private EC2 requires ECR read-only IAM permissions to pull private application images.
- The deployment automation uses the configured ECR image tags and the `feature/shahzaib-azeem` branch.
- Review Terraform plans before applying infrastructure changes.


## 12. Actual Deployment Summary

- AWS Region: ap-south-1 (Mumbai)
- VPC: vpc-03369b70d8b0c99fc
- Bastion EC2: i-0baedff6e48387684
- Private EC2: i-02560476f1bb005b2
- Kubernetes cluster: rent-a-ride
- Namespace: rent-a-ride
- Ingress Controller: Traefik
- Application Load Balancer: rent-a-ride-task16-alb
- Target Group: rent-a-ride-task16-tg
- ALB State: Active

### Application URL

http://rent-a-ride-task16-alb-351789610.ap-south-1.elb.amazonaws.com

### Backend Health Check

Endpoint:

/health

Expected successful response:

{"status":"healthy","database":"connected"}
