# Task 20 – Production-Oriented EKS Deployment with Terraform, Helm, and ArgoCD

**Status:** Implementation and verification completed
**Cloud Provider:** AWS
**Region:** `ap-south-1` (Mumbai)
**Kubernetes Platform:** Amazon EKS
**Deployment Strategy:** Blue/Green namespaces with ArgoCD and Helm

---

## 1. Objective

The objective of this task was to deploy the Rent-a-Ride application on Amazon EKS using Infrastructure as Code, Helm, and GitOps.

The implementation includes:

- Provisioning AWS infrastructure and an EKS cluster using Terraform.
- Configuring managed worker nodes and Kubernetes access.
- Creating separate `blue` and `green` namespaces.
- Deploying the application using Helm charts.
- Managing deployments through ArgoCD.
- Configuring AWS Load Balancer Controller and ALB Ingress.
- Enabling persistent MongoDB storage through Amazon EBS CSI.
- Configuring Metrics Server and Horizontal Pod Autoscaling (HPA).
- Verifying frontend and backend health through the ALB.

## 2. Architecture Overview

The deployment uses the following architecture:

```text
                         Internet
                            |
                            v
                 AWS Application Load Balancer
                            |
                  Host-based Ingress Routing
                     /              \
                    v                v
              Blue Namespace    Green Namespace
                    |                |
             Frontend Service  Frontend Service
                    |                |
             Frontend Pods     Frontend Pods
                    |                |
             Backend Service   Backend Service
                    |                |
             Backend Pods      Backend Pods
                    |                |
             MongoDB Service   MongoDB Service
                    |                |
             MongoDB StatefulSet / PVC
                    |                |
                 Amazon EBS Volumes

              Amazon EKS Cluster
                     |
              ArgoCD GitOps
                     |
               Helm Chart
                     |
                GitHub Repo

Terraform provisions the AWS infrastructure.
AWS Load Balancer Controller manages ALB Ingress resources.
Metrics Server provides resource metrics for HPA.
```

## 3. Technology Stack

| Component | Technology |
|---|---|
| Cloud Provider | AWS |
| Infrastructure as Code | Terraform |
| Kubernetes | Amazon EKS |
| Container Runtime | Docker |
| Container Registry | Docker Hub |
| Package Manager | Helm |
| GitOps | ArgoCD |
| External Load Balancing | AWS Application Load Balancer |
| Storage | Amazon EBS |
| Storage Integration | EBS CSI Driver |
| Autoscaling | Kubernetes HPA |
| Metrics | Metrics Server |
| Application Database | MongoDB |
| Version Control | Git and GitHub |

## 4. AWS Infrastructure with Terraform

Terraform configuration is maintained in:

```text
terraform/task-20-eks/
```

Important files:

| File | Purpose |
|---|---|
| `versions.tf` | Terraform and provider version requirements |
| `variables.tf` | Input variable definitions |
| `main.tf` | Main infrastructure configuration |
| `networking.tf` | VPC, subnets, gateways, and route tables |
| `iam.tf` | IAM roles and permissions |
| `eks.tf` | EKS cluster and managed node group |
| `outputs.tf` | Terraform output values |
| `terraform.tfvars.example` | Example variable configuration |
| `aws-load-balancer-controller-policy.json` | AWS Load Balancer Controller IAM policy |

### Infrastructure configuration

The following AWS resources were provisioned:

- VPC with CIDR `10.30.0.0/16`.
- Two public subnets across two Availability Zones.
- Two private subnets across two Availability Zones.
- Internet Gateway.
- NAT Gateway and Elastic IP.
- Public and private route tables.
- Amazon EKS cluster.
- IAM roles and policies.
- Managed EKS worker node group.

### EKS cluster details

| Configuration | Value |
|---|---|
| Cluster name | `rent-a-ride-eks` |
| Region | `ap-south-1` |
| Kubernetes version | `1.37` |
| Worker instance type | `t3.medium` |
| Desired worker nodes | 2 |
| Minimum worker nodes | 2 |
| Maximum worker nodes | 3 |
| Worker node placement | Private subnets |

The EKS API endpoint was configured with public access restricted to the configured IP allowlist.

### Terraform commands

Run these commands from the repository root:

```bash
cd terraform/task-20-eks

terraform init
terraform fmt -check
terraform validate
terraform plan
terraform apply
```

Use a private `terraform.tfvars` file for actual configuration. Do not commit credentials, sensitive variable values, or Terraform state files.

### Terraform verification

Terraform apply completed successfully:

```text
22 resources added
0 resources changed
0 resources destroyed
```

The existing Task 16 infrastructure was not modified.

## 5. Configure kubectl and Verify EKS

Update the local kubeconfig:

```bash
aws eks update-kubeconfig \
  --region ap-south-1 \
  --name rent-a-ride-eks
```

Verify cluster access:

```bash
kubectl cluster-info
kubectl get nodes -o wide
kubectl get namespaces
```

### Verification result

- EKS cluster access configured successfully.
- Two worker nodes registered with the cluster.
- Both worker nodes reached `Ready` status.
- Worker nodes reported Kubernetes version `v1.37.3`.

## 6. Blue and Green Namespaces

Separate namespaces were created for the two application environments:

```bash
kubectl create namespace blue
kubectl create namespace green
```

Verify:

```bash
kubectl get namespaces
```

Both namespaces reached `Active` status.

The Blue and Green environments use separate Kubernetes resources and application deployments.

## 7. AWS Load Balancer Controller

AWS Load Balancer Controller was installed to manage Kubernetes ALB Ingress resources.

### Configuration

- Associated the EKS cluster with its OIDC provider.
- Created an IAM policy for AWS Load Balancer Controller.
- Created an IAM role and Kubernetes service account.
- Configured the EKS Pod Identity Agent.
- Installed the controller using Helm chart version `3.8.0`.

The controller runs in the `kube-system` namespace.

### Verification

```bash
kubectl get deployment aws-load-balancer-controller -n kube-system

kubectl get pods -n kube-system

kubectl get ingressclass
```

The AWS Load Balancer Controller deployment reached `2/2` available replicas, and the `alb` IngressClass became available.

## 8. Amazon EBS CSI Driver and Persistent Storage

MongoDB requires persistent storage so database data can survive Pod recreation.

The Amazon EBS CSI Driver was configured for dynamic EBS volume provisioning.

### Configuration

- Created an IAM role with `AmazonEBSCSIDriverPolicy`.
- Configured EKS Pod Identity for the EBS CSI controller service account.
- Installed the EBS CSI EKS add-on.
- Verified the `ebs.csi.aws.com` CSI driver.

### Verification

```bash
kubectl get csidriver

kubectl get pvc -n blue
kubectl get pvc -n green

kubectl get pods -n kube-system
```

Both environments successfully provisioned their MongoDB persistent volume claims.

The PVCs reached `Bound` status with 2Gi storage using the `gp2` StorageClass.

## 9. Helm Chart Configuration

The application Helm chart is maintained in:

```text
helm/rent-a-ride/
```

Chart structure:

```text
helm/rent-a-ride/
├── Chart.yaml
├── values.yaml
├── .helmignore
└── templates/
    ├── backend-hpa.yaml
    ├── backend.yaml
    ├── frontend.yaml
    ├── ingress.yaml
    ├── mongodb-init-configmap.yaml
    └── mongodb.yaml
```

### Application configuration

The Helm chart deploys:

- Frontend Deployment and Service.
- Backend Deployment and Service.
- MongoDB StatefulSet and Service.
- MongoDB initialization ConfigMap.
- PersistentVolumeClaim.
- Backend HorizontalPodAutoscaler.
- ALB Ingress configuration.

### Container images

The configured Docker Hub image references are:

```text
shahzaibazeem/rent-a-ride-frontend:task15-9
shahzaibazeem/rent-a-ride-backend:task15-9
```

### Helm validation

```bash
helm lint helm/rent-a-ride

helm template rent-a-ride-blue \
  helm/rent-a-ride \
  --namespace blue

helm template rent-a-ride-green \
  helm/rent-a-ride \
  --namespace green
```

Helm lint and template rendering completed successfully.

## 10. Application Secrets and Configuration

Sensitive backend environment variables were configured through Kubernetes Secrets rather than committing credentials to Git.

A `backend-secrets` Secret was created separately in both namespaces using the local environment configuration.

The actual secret values are intentionally excluded from this documentation and the Git repository.

MongoDB connection configuration inside the Kubernetes environment uses the internal service address:

```text
mongodb://mongodb:27017/rent_a_ride
```

The backend ConfigMap and Secret provide application configuration and sensitive environment values separately.

Verify Secret resource existence without displaying its contents:

```bash
kubectl get secrets -n blue
kubectl get secrets -n green
```

**Security:** Never print, commit, or share actual `.env` values, Kubernetes Secret data, passwords, tokens, or database credentials.

## 11. ArgoCD GitOps Configuration

ArgoCD was installed in the `argocd` namespace using the official Argo Helm repository.

The installed ArgoCD chart version was `10.20.12`, with application version `v3.6.6`.

### ArgoCD application manifests

```text
argocd/
├── rent-a-ride-app.yaml
├── rent-a-ride-green.yaml
└── rent-a-ride-image-updater.yaml
```

Two ArgoCD Applications manage the deployments:

| Application | Destination namespace |
|---|---|
| `rent-a-ride-blue` | `blue` |
| `rent-a-ride-green` | `green` |

Both applications use:

- The project GitHub repository.
- Target revision `feature/shahzaib-azeem`.
- Helm chart path `helm/rent-a-ride`.
- Automated synchronization.
- Pruning of removed resources.
- Self-healing.
- Automatic namespace creation.

### Apply ArgoCD applications

```bash
kubectl apply -f argocd/rent-a-ride-app.yaml

kubectl apply -f argocd/rent-a-ride-green.yaml
```

### Verify ArgoCD

```bash
kubectl get applications -n argocd

kubectl get pods -n argocd
```

### Verification result

Both applications reached:

```text
Sync Status:   Synced
Health Status: Healthy
```

ArgoCD successfully synchronized the Helm releases into their respective namespaces.

## 12. Metrics Server and Horizontal Pod Autoscaling

Metrics Server was installed in the `kube-system` namespace using Helm chart version `3.14.0` and application version `v0.9.0`.

### Installation

```bash
helm repo add metrics-server \
  https://kubernetes-sigs.github.io/metrics-server/

helm repo update metrics-server

helm install metrics-server metrics-server/metrics-server \
  --namespace kube-system \
  --version 3.14.0 \
  --wait \
  --timeout 5m
```

### HPA configuration

The backend HPA configuration is maintained in the Helm chart.

| Setting | Value |
|---|---|
| Minimum replicas | 1 |
| Maximum replicas | 3 |
| CPU utilization target | 70% |

### Verification

```bash
kubectl top nodes

kubectl top pods -A

kubectl get hpa -A

kubectl get apiservice v1beta1.metrics.k8s.io
```

Metrics Server became available, and CPU metrics were successfully retrieved.

Both Blue and Green backend HPAs reported valid CPU metrics. At the time of verification, CPU utilization was approximately 2% against the 70% target.

## 13. Application Load Balancer and Ingress

Both namespaces use ALB Ingress resources managed by AWS Load Balancer Controller.

The Ingress configuration uses:

- Internet-facing ALB.
- IP target type.
- HTTP listener on port 80.
- Shared ALB group `rentaridebluegreen`.
- Host-based routing for Blue and Green environments.

### Hostnames

| Environment | Ingress hostname |
|---|---|
| Blue | `blue.rent-a-ride.local` |
| Green | `green.rent-a-ride.local` |

Both Ingress resources were associated with the same ALB.

### ALB DNS name

```text
k8s-rentaridebluegree-ed14159e9b-1726012897.ap-south-1.elb.amazonaws.com
```

### Verify Ingress

```bash
kubectl get ingress -A
```

### Test frontend through ALB

Run from Git Bash:

```bash
ALB="k8s-rentaridebluegree-ed14159e9b-1726012897.ap-south-1.elb.amazonaws.com"

curl -i -H "Host: blue.rent-a-ride.local" \
  "http://$ALB/"

curl -i -H "Host: green.rent-a-ride.local" \
  "http://$ALB/"
```

Both environments returned:

```text
HTTP/1.1 200 OK
```

The frontend NGINX response was verified successfully.

### Test backend health through ALB

```bash
curl -i -H "Host: blue.rent-a-ride.local" \
  "http://$ALB/health"

curl -i -H "Host: green.rent-a-ride.local" \
  "http://$ALB/health"
```

Both environments returned:

```text
HTTP/1.1 200 OK
```

Backend health response:

```json
{
  "status": "healthy",
  "database": "connected"
}
```

This confirmed that both backend deployments could connect to their MongoDB services.

**DNS note:** The `.local` hostnames are Ingress host-routing values, not publicly registered DNS records. The tests above explicitly supplied the HTTP Host header. Public browser access through those hostnames requires an appropriate DNS configuration.

## 14. Application and Kubernetes Verification

The following commands were used to inspect the deployed application:

```bash
kubectl get pods -n blue
kubectl get pods -n green

kubectl get deployments -n blue
kubectl get deployments -n green

kubectl get services -n blue
kubectl get services -n green

kubectl get pvc -n blue
kubectl get pvc -n green

kubectl get hpa -A
kubectl get ingress -A
kubectl get applications -n argocd
```

### Verified results

| Verification | Result |
|---|---|
| EKS cluster access | Successful |
| Worker nodes | 2 Ready |
| Blue namespace | Active |
| Green namespace | Active |
| Frontend Pods | Running in both namespaces |
| Backend Pods | Running in both namespaces |
| MongoDB Pods | Running in both namespaces |
| MongoDB PVCs | Bound |
| Backend MongoDB connection | Successful |
| ArgoCD synchronization | Synced |
| ArgoCD application health | Healthy |
| Metrics Server | Available |
| HPA metrics | Available |
| ALB Ingress | Created |
| Blue frontend | HTTP 200 |
| Green frontend | HTTP 200 |
| Blue backend health | HTTP 200 |
| Green backend health | HTTP 200 |

## 15. Troubleshooting

### 15.1 MongoDB PVC stuck in Pending

**Cause:** EBS volume provisioning was unavailable because the EBS CSI driver or its IAM permissions were not configured correctly.

**Resolution:**

- Configured the EBS CSI IAM role.
- Set up EKS Pod Identity.
- Installed the EBS CSI add-on.
- Verified the CSI driver and PVC status.

Useful commands:

```bash
kubectl get pods -n kube-system

kubectl get csidriver

kubectl get pvc -A

kubectl describe pvc -n blue
kubectl describe pvc -n green
```

### 15.2 Backend database connection failure

**Cause:** Backend startup depended on MongoDB becoming available.

**Resolution:**

- Verified MongoDB Pod status.
- Checked MongoDB logs.
- Confirmed the internal MongoDB service address.
- Checked backend logs after database initialization.

Useful commands:

```bash
kubectl get pods -n blue
kubectl get pods -n green

kubectl logs deployment/backend -n blue
kubectl logs deployment/backend -n green

kubectl get services -n blue
kubectl get services -n green
```

### 15.3 HPA unable to retrieve CPU metrics

**Cause:** Metrics Server was not installed, so the Kubernetes Metrics API was unavailable.

**Resolution:**

- Installed Metrics Server using Helm.
- Verified the Metrics APIService.
- Confirmed resource metrics using `kubectl top`.
- Rechecked both backend HPAs.

Useful commands:

```bash
kubectl get apiservice v1beta1.metrics.k8s.io

kubectl top nodes

kubectl get hpa -A
```

### 15.4 ArgoCD application Degraded

**Cause:** The backend HPA could not obtain resource metrics while Metrics Server was unavailable.

**Resolution:** Installed Metrics Server and verified CPU metrics. Both ArgoCD applications subsequently reached `Synced` and `Healthy`.

### 15.5 ALB Ingress not becoming available

**Troubleshooting checks:**

- Verify AWS Load Balancer Controller Pods.
- Verify the `alb` IngressClass.
- Inspect Ingress events.
- Verify subnet discovery and IAM permissions.
- Check the Ingress address.

Useful commands:

```bash
kubectl get pods -n kube-system

kubectl get ingressclass

kubectl describe ingress -n blue

kubectl describe ingress -n green

kubectl get ingress -A
```

## 16. Security and Operational Considerations

- Terraform state files must not be committed to Git.
- Actual `.env` files and Kubernetes Secret values must remain private.
- EKS API public access is restricted through an IP allowlist.
- Worker nodes are deployed in private subnets.
- Application frontend and backend containers are deployed through Kubernetes Services.
- MongoDB uses persistent EBS-backed storage.
- AWS IAM permissions should follow least-privilege principles.
- ALB currently exposes HTTP on port 80.
- Custom DNS, ACM certificates, and HTTPS have not been configured.

## 17. Current Implementation Scope and Limitations

The following distinctions are important when evaluating this deployment:

1. **Blue/Green environments:** Both namespaces are deployed and independently verified.
2. **Ingress routing:** Host-based routing directs requests to the Blue or Green environment.
3. **Weighted traffic shifting:** Automated weighted Blue/Green traffic switching has not been implemented.
4. **Application versions:** Both environments currently use the same configured frontend and backend image tags.
5. **HTTPS:** The ALB currently uses HTTP on port 80. ACM-based HTTPS is not configured.
6. **Public DNS:** The `.local` Ingress hostnames do not represent publicly registered DNS records.
7. **Production hardening:** Additional work such as HTTPS, DNS, traffic-shifting automation, backup policies, and operational security reviews is needed before describing this as a fully production-hardened deployment.

## 18. Cost Management and Cleanup

AWS EKS, EC2 worker nodes, NAT Gateway, ALB, EBS volumes, and related resources can incur ongoing charges.

The infrastructure was created for hands-on implementation and verification. Check the current AWS resource state before performing cleanup.

To remove the Terraform-managed Task 20 infrastructure when it is no longer needed:

```bash
cd terraform/task-20-eks

terraform plan -destroy

terraform destroy
```

**Important:**

- Review the destroy plan carefully before confirming.
- Do not run Terraform destroy against `terraform/task-16`.
- Remove or manage Kubernetes resources and add-ons as appropriate.
- Check for remaining EBS volumes, snapshots, Elastic IPs, NAT Gateways, and load balancers.
- Confirm AWS resources are deleted to avoid unexpected charges.

## 19. Git and Repository Structure

Task 20 implementation files:

```text
terraform/task-20-eks/
argocd/
helm/rent-a-ride/
docs/task-20/README.md
```

The implementation was committed to:

```text
feature/shahzaib-azeem
```

Commit:

```text
7059182 feat: implement Task 20 EKS Blue-Green deployment with ArgoCD
```

The Task 20 implementation commit was pushed to the feature branch.

The documentation is maintained separately in this file.

---

## 20. Final Outcome

Successfully provisioned an Amazon EKS cluster using Terraform and deployed the Rent-a-Ride application into separate Blue and Green Kubernetes namespaces.

Configured Helm-based application packaging, ArgoCD GitOps synchronization, AWS Load Balancer Controller, ALB host-based routing, EBS-backed MongoDB storage, Metrics Server, and backend HPA.

Verified both environments through the ALB. Frontend and backend health endpoints returned HTTP 200, and both backend environments reported successful MongoDB connectivity.

The implementation demonstrates an end-to-end EKS deployment workflow while documenting the remaining work required for HTTPS, public DNS, and automated weighted Blue/Green traffic shifting.
