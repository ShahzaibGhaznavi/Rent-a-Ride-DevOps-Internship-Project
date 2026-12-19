# Task 20 – EKS Deployment Runbook

This runbook documents the reusable and operational commands used to deploy, verify, troubleshoot, and clean up the Rent-a-Ride application on Amazon EKS.

## 1. Purpose and Scope

This document covers Task 20:

- Provision AWS infrastructure and an EKS cluster using Terraform.
- Configure kubectl access to EKS.
- Create Blue and Green Kubernetes namespaces.
- Install and configure supporting Kubernetes components.
- Deploy the application using Helm and ArgoCD.
- Expose the application through AWS Application Load Balancer.
- Verify application health and troubleshoot common issues.
- Manage AWS resources and avoid unnecessary costs.

Run commands from the repository root unless a command specifies another directory.

## 2. Permanent and Reusable Project Files

| Path | Purpose |
|---|---|
| `terraform/task-20-eks/` | Terraform configuration for EKS infrastructure |
| `helm/rent-a-ride/` | Reusable Helm chart for the application |
| `argocd/rent-a-ride-app.yaml` | Blue ArgoCD Application |
| `argocd/rent-a-ride-green.yaml` | Green ArgoCD Application |
| `argocd/rent-a-ride-image-updater.yaml` | ArgoCD Image Updater configuration |
| `docs/task-20/README.md` | Task implementation documentation |
| `docs/task-20/DEPLOYMENT-RUNBOOK.md` | Deployment and operational commands |

Do not commit `.env` files, Kubernetes Secret values, Terraform state, `.terraform` directories, or plan files.

## 3. Required Local Tools

Install and verify these tools before starting:

```bash
aws --version
terraform version
kubectl version --client
helm version
eksctl version
git --version
```

Required access:

- An AWS account with permissions to create the required EKS and networking resources.
- AWS CLI credentials configured locally.
- Git access to the project repository.

Verify the active AWS identity:

```bash
aws sts get-caller-identity
```

Confirm the intended region:

```bash
aws configure get region
```

The project deployment uses `ap-south-1` (Mumbai).

## 4. One-Time Environment Preparation

Move to the repository root:

```bash
cd ~/Documents/Internship-Project/Rent-a-Ride
```

Confirm the current branch:

```bash
git branch --show-current
```

Review the Terraform configuration:

```bash
ls -la terraform/task-20-eks/
```

If `terraform.tfvars` does not already exist, create it from the example:

```bash
cp terraform/task-20-eks/terraform.tfvars.example \
   terraform/task-20-eks/terraform.tfvars
```

Edit `terraform.tfvars` and provide the required values for the deployment. Keep account-specific and sensitive values out of Git.

Check that the local Terraform variables file is ignored:

```bash
git check-ignore terraform/task-20-eks/terraform.tfvars
```

## 5. Terraform Infrastructure Deployment

Initialize the Task 20 Terraform working directory:

```bash
terraform -chdir=terraform/task-20-eks init
```

Format and validate the Terraform configuration:

```bash
terraform -chdir=terraform/task-20-eks fmt -recursive
terraform -chdir=terraform/task-20-eks validate
```

Review the execution plan:

```bash
terraform -chdir=terraform/task-20-eks plan
```

After reviewing the proposed changes, create a plan file:

```bash
terraform -chdir=terraform/task-20-eks plan -out=task20.tfplan
```

Apply the reviewed plan:

```bash
terraform -chdir=terraform/task-20-eks apply task20.tfplan
```

Inspect the Terraform outputs:

```bash
terraform -chdir=terraform/task-20-eks output
```

Important:

- Review the plan before applying it.
- Never run Terraform against `terraform/task-16/` for this task.
- Do not delete or modify existing Task 16 infrastructure.
- Do not commit Terraform state, `.terraform/`, or `.tfplan` files.
- Terraform apply can create billable AWS resources.
---

## 6. Configure kubectl and Connect to EKS

After Terraform successfully creates the EKS cluster:

```bash
aws eks update-kubeconfig \
  --region ap-south-1 \
  --name rent-a-ride-eks
```

Verify access:

```bash
kubectl cluster-info
kubectl get nodes -o wide
kubectl get namespaces
```

Expected result: two worker nodes should be registered and reach `Ready` status.

This command updates the local kubeconfig. It does not create the cluster.

## 7. Kubernetes Namespaces

Create the Blue and Green namespaces if they do not already exist:

```bash
kubectl create namespace blue --dry-run=client -o yaml | kubectl apply -f -
kubectl create namespace green --dry-run=client -o yaml | kubectl apply -f -
```

Verify:

```bash
kubectl get namespaces
```

## 8. AWS Load Balancer Controller

The AWS Load Balancer Controller manages ALB Ingress resources.

### Components configured during initial setup

- EKS OIDC provider association.
- AWS Load Balancer Controller IAM policy.
- IAM role and Kubernetes service account.
- EKS Pod Identity Agent.
- AWS Load Balancer Controller Helm installation.
- `alb` IngressClass.

### Verify the existing installation

```bash
kubectl get deployment aws-load-balancer-controller -n kube-system

kubectl get pods -n kube-system

kubectl get serviceaccount aws-load-balancer-controller -n kube-system

kubectl get ingressclass
```

Expected IngressClass:

```text
alb
```

Do not create duplicate IAM policies, roles, service accounts, or Helm releases when the controller is already installed.

For a new cluster, use the official AWS Load Balancer Controller installation documentation and supply the correct cluster name, VPC ID, IAM role, and chart version.

## 9. Amazon EBS CSI Driver

The EBS CSI Driver provides persistent EBS storage for MongoDB.

### Initial setup components

- EBS CSI IAM role.
- `AmazonEBSCSIDriverPolicy`.
- EKS Pod Identity configuration.
- Amazon EBS CSI EKS add-on.

### Verify installation

```bash
kubectl get pods -n kube-system

kubectl get csidriver

kubectl get pvc -n blue

kubectl get pvc -n green
```

Check the EKS add-on:

```bash
aws eks describe-addon \
  --cluster-name rent-a-ride-eks \
  --addon-name aws-ebs-csi-driver \
  --region ap-south-1
```

Expected add-on status:

```text
ACTIVE
```

The MongoDB PVCs should reach `Bound` status.

For a new cluster, install the add-on only after creating the required IAM role and configuring its permissions. Use the correct role ARN for that environment.

## 10. Install ArgoCD

ArgoCD was installed in the `argocd` namespace using Helm.

### Add the Helm repository

```bash
helm repo add argo https://argoproj.github.io/argo-helm

helm repo update argo
```

### Install ArgoCD

For a new cluster:

```bash
helm install argocd argo/argo-cd \
  --namespace argocd \
  --create-namespace \
  --version 10.20.12 \
  --wait \
  --timeout 10m
```

If ArgoCD is already installed, inspect it instead of installing a duplicate release.

### Verify

```bash
kubectl get pods -n argocd

kubectl get deployments -n argocd

helm list -n argocd
```

## 11. Install Metrics Server

Metrics Server provides CPU and memory metrics to Kubernetes HPA.

### Add repository

```bash
helm repo add metrics-server \
  https://kubernetes-sigs.github.io/metrics-server/

helm repo update metrics-server
```

### Install

For a new cluster:

```bash
helm install metrics-server metrics-server/metrics-server \
  --namespace kube-system \
  --version 3.14.0 \
  --wait \
  --timeout 5m
```

If already installed, verify its status instead of reinstalling.

### Verify

```bash
kubectl rollout status deployment/metrics-server -n kube-system

kubectl get apiservice v1beta1.metrics.k8s.io

kubectl top nodes

kubectl top pods -A
```

## 12. Backend Kubernetes Secrets

The backend requires environment-specific sensitive configuration.

The existing deployment uses a Kubernetes Secret named:

```text
backend-secrets
```

It exists separately in the `blue` and `green` namespaces.

### Secure setup for a new environment

Prepare a secure local environment file containing only the required backend environment variables.

For example, use a locally protected file named:

```text
backend-k8s.env
```

Do not commit this file.

Create or update the Secret in Blue:

```bash
kubectl create secret generic backend-secrets \
  --from-env-file=backend-k8s.env \
  --namespace blue \
  --dry-run=client -o yaml | kubectl apply -f -
```

Create or update the Secret in Green:

```bash
kubectl create secret generic backend-secrets \
  --from-env-file=backend-k8s.env \
  --namespace green \
  --dry-run=client -o yaml | kubectl apply -f -
```

Important:

- The environment file must contain only the backend variables required by the application.
- Do not include frontend-only VITE variables.
- Keep credentials and passwords private.
- Do not print Secret values.
- Do not commit the environment file.
- Verify that `.gitignore` excludes the local environment file.

### Verify Secret existence without displaying values

```bash
kubectl get secrets backend-secrets -n blue

kubectl get secrets backend-secrets -n green
```

The MongoDB internal service configuration used by the deployment is:

```text
mongodb://mongodb:27017/rent_a_ride
```

## 13. Helm Chart Validation

Run from the repository root.

### Lint

```bash
helm lint helm/rent-a-ride
```

### Render Blue manifests

```bash
helm template rent-a-ride-blue \
  helm/rent-a-ride \
  --namespace blue
```

### Render Green manifests

```bash
helm template rent-a-ride-green \
  helm/rent-a-ride \
  --namespace green
```

These commands validate and render the chart. They do not deploy the application.

## 14. Deploy Applications Through ArgoCD

The repository contains two ArgoCD Application manifests.

Apply Blue:

```bash
kubectl apply -f argocd/rent-a-ride-app.yaml
```

Apply Green:

```bash
kubectl apply -f argocd/rent-a-ride-green.yaml
```

Verify:

```bash
kubectl get applications -n argocd

kubectl get pods -n blue

kubectl get pods -n green
```

Both applications should reach:

```text
Sync Status: Synced
Health Status: Healthy
```

ArgoCD uses the configured Git repository, target branch, and Helm chart path.

Review the target revision before deploying to a different branch or environment.

## 15. Application and Infrastructure Verification

### EKS nodes

```bash
kubectl get nodes -o wide
```

### Application Pods

```bash
kubectl get pods -n blue
kubectl get pods -n green
```

### Deployments and Services

```bash
kubectl get deployments -n blue
kubectl get deployments -n green

kubectl get services -n blue
kubectl get services -n green
```

### Persistent storage

```bash
kubectl get pvc -n blue
kubectl get pvc -n green
```

### HPA

```bash
kubectl get hpa -A
kubectl top nodes
kubectl top pods -A
```

### Ingress and ArgoCD

```bash
kubectl get ingress -A
kubectl get applications -n argocd
```

## 16. ALB Application Testing

Retrieve the current Ingress address:

```bash
kubectl get ingress -A
```

Set the ALB DNS name using the address returned by Kubernetes:

```bash
ALB="<YOUR_CURRENT_ALB_DNS_NAME>"
```

Do not assume an old ALB DNS name will remain the same after infrastructure recreation.

### Test Blue frontend

```bash
curl -i -H "Host: blue.rent-a-ride.local" \
  "http://$ALB/"
```

### Test Green frontend

```bash
curl -i -H "Host: green.rent-a-ride.local" \
  "http://$ALB/"
```

### Test Blue backend health

```bash
curl -i -H "Host: blue.rent-a-ride.local" \
  "http://$ALB/health"
```

### Test Green backend health

```bash
curl -i -H "Host: green.rent-a-ride.local" \
  "http://$ALB/health"
```

Expected health response:

```json
{
  "status": "healthy",
  "database": "connected"
}
```

The `.local` hostnames are Ingress routing values, not public DNS records. These tests explicitly provide the HTTP Host header.

## 17. Troubleshooting Commands

### Inspect Pods

```bash
kubectl get pods -n blue
kubectl get pods -n green
```

### Inspect backend logs

```bash
kubectl logs deployment/backend -n blue

kubectl logs deployment/backend -n green
```

### Inspect MongoDB logs

```bash
kubectl logs mongodb-0 -n blue

kubectl logs mongodb-0 -n green
```

### Describe a Pod

```bash
kubectl describe pod <POD_NAME> -n <NAMESPACE>
```

### Inspect namespace events

```bash
kubectl get events -n blue --sort-by=.lastTimestamp

kubectl get events -n green --sort-by=.lastTimestamp
```

### Inspect PVC

```bash
kubectl describe pvc -n blue

kubectl describe pvc -n green
```

### Inspect Ingress

```bash
kubectl describe ingress -n blue

kubectl describe ingress -n green
```

### Inspect AWS Load Balancer Controller

```bash
kubectl logs deployment/aws-load-balancer-controller \
  -n kube-system
```

## 18. Common Problems and Checks

| Problem | Check |
|---|---|
| EKS nodes not Ready | Node status, IAM permissions, subnet routing |
| PVC Pending | EBS CSI add-on, IAM role, StorageClass, PVC events |
| Backend cannot connect to MongoDB | MongoDB Pod, Service, logs, backend configuration |
| HPA has unknown metrics | Metrics Server and Metrics APIService |
| ArgoCD Degraded | Application conditions, Pod health, HPA metrics |
| ALB Ingress has no address | Controller logs, IAM permissions, subnet discovery |
| Frontend unavailable | Ingress rules, frontend Service, Pod readiness |

## 19. Cleanup and Cost Management

AWS EKS, EC2 nodes, NAT Gateway, ALB, EBS volumes, and Elastic IP resources may incur charges.

Before cleanup, inspect the current resources and Terraform workspace.

Run only from the Task 20 Terraform directory:

```bash
cd terraform/task-20-eks

terraform plan -destroy
```

Review the complete plan carefully.

If the plan is correct and Task 20 resources are intended to be removed:

```bash
terraform destroy
```

Important:

- Never run this against `terraform/task-16`.
- Do not destroy shared resources without checking dependencies.
- Check for remaining EBS volumes, snapshots, Elastic IPs, NAT Gateways, and load balancers.
- Verify the AWS account and region before confirming destruction.
- Terraform destroy removes Terraform-managed resources, not necessarily every separately installed or manually created resource.

## 20. Git and Repository Safety Checks

Run from the repository root:

```bash
git status --short

git diff --check

git check-ignore .env
```

Before committing, verify that the following are excluded:

- `.env` files and local environment files.
- AWS credentials.
- Kubernetes Secret values.
- Terraform state files.
- `.terraform` directories.
- Temporary Terraform plan files.

Only commit reusable infrastructure configuration, Helm charts, ArgoCD manifests, safe scripts, and documentation.

## 21. Implementation Limitations

The current deployment has the following known limitations:

- Blue and Green namespaces are deployed and verified.
- ALB host-based routing is configured.
- Automated weighted Blue/Green traffic shifting is not implemented.
- Both environments currently use the same application image tags.
- ALB uses HTTP port 80; ACM-based HTTPS is not configured.
- Public DNS records for the `.local` hostnames are not configured.
- Additional production hardening, backup policies, and security reviews remain necessary.

Do not describe these unimplemented features as completed.

---
