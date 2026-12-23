# Task 22 — Route 53, DNS, CloudFront & SSL Certificate (ACM)

**Project:** Rent-a-Ride
**Category:** AWS Infrastructure | CDN | DNS | HTTPS | Terraform
**Primary AWS Region:** `ap-south-1`
**CloudFront ACM Region:** `us-east-1`

---

## 1. Project Overview

The objective of Task 22 was to integrate AWS DNS management, content delivery and HTTPS infrastructure with the original Rent-a-Ride application.

The existing React frontend is delivered through Amazon CloudFront using a private Amazon S3 origin, while dynamic backend API requests are routed through CloudFront to the existing EC2-hosted application.

The infrastructure was implemented using Terraform, with security controls for private S3 access, CloudFront origin access and EC2 network restrictions.

### Key Implementations

- Integrated the original Rent-a-Ride application with Amazon CloudFront.
- Configured Amazon S3 for frontend asset delivery.
- Implemented CloudFront Origin Access Control (OAC).
- Restricted direct public access to the S3 bucket.
- Configured separate CloudFront behaviors for frontend and backend API traffic.
- Implemented React SPA routing using a CloudFront Function.
- Enabled HTTPS for CloudFront viewer connections.
- Integrated CloudFront with the existing EC2-hosted application.
- Preserved the existing Nginx reverse proxy and Express backend.
- Restricted EC2 HTTP ingress to CloudFront origin-facing traffic.
- Configured IAM permissions for EC2 Systems Manager access.
- Implemented Terraform automation for AWS infrastructure.
- Added conditional Route 53 and ACM configuration for custom-domain integration.
- Verified frontend routes and backend API access through CloudFront.

---

## 2. Original Application Integration

This implementation uses the original Rent-a-Ride application and its existing backend infrastructure.

No separate demonstration application was introduced.

### Application Components

| Component | Technology |
|---|---|
| Frontend | React |
| Backend | Node.js / Express |
| Reverse Proxy | Nginx |
| Database | Existing MongoDB |
| Application Hosting | Amazon EC2 |
| Frontend Delivery | Amazon S3 + CloudFront |
| Infrastructure Automation | Terraform |

### Existing EC2 Infrastructure

| Property | Configuration |
|---|---|
| Instance ID | `i-0035a98d6114342e2` |
| AWS Region | `ap-south-1` |
| Public IP | `13.127.35.46` |
| Application Directory | `/opt/rent-a-ride-app` |
| Application Service | `rent-a-ride.service` |

The existing application environment and MongoDB database were preserved during infrastructure integration.

### Application Integration Flow

The existing React frontend is delivered through CloudFront and S3. API requests are routed through CloudFront to the existing EC2 application.

The existing Nginx reverse proxy forwards application requests to the Express backend, which continues communicating with MongoDB.

---

## 3. Architecture

### Implemented Application Architecture

```mermaid
flowchart TD
    U[Users / Browser]

    U -->|HTTPS| CF[Amazon CloudFront]

    CF -->|Frontend Requests| S3[Private Amazon S3 Bucket]
    S3 -->|OAC Authorized Access| CF

    CF -->|/api* Requests over HTTP| EC2[Existing EC2 Instance]

    EC2 --> N[Nginx Reverse Proxy]
    N --> API[Rent-a-Ride Express Backend]
    API --> DB[(Existing MongoDB)]

    R53[Conditional Route 53 Configuration]
    ACM[Conditional ACM Certificate Configuration]

    R53 -.-> CF
    ACM -.-> CF
```

### Frontend Request Flow

1. A user accesses the CloudFront distribution.
2. CloudFront receives the request over HTTPS.
3. CloudFront retrieves frontend assets from the private S3 origin.
4. OAC authorizes CloudFront to access the S3 bucket.
5. The frontend content is delivered to the user's browser.

### Backend API Request Flow

1. The frontend sends an API request through CloudFront.
2. CloudFront matches the `/api*` cache behavior.
3. The request is forwarded to the existing EC2 origin.
4. Nginx receives the request over HTTP.
5. Nginx proxies the request to the Express backend.
6. The backend communicates with the existing MongoDB database.

### Architecture Security Boundary

- S3 is privately accessed through CloudFront OAC.
- EC2 HTTP ingress is restricted using the AWS-managed CloudFront origin-facing prefix list.
- CloudFront viewer connections use HTTPS.
- CloudFront-to-EC2 origin connections currently use HTTP.

---

## 4. Amazon S3 — Frontend Hosting

Created an Amazon S3 bucket for hosting the original Rent-a-Ride frontend assets.

**S3 Bucket:**

`rent-a-ride-task22-static-332730082659`

### Configuration

- S3 bucket provisioned using Terraform.
- Frontend assets delivered through CloudFront.
- S3 Block Public Access enabled.
- Public bucket access disabled.
- Server-side encryption enabled using AES-256.
- CloudFront Origin Access Control configured.
- S3 bucket policy restricted to the designated CloudFront distribution.
- CloudFront uses the S3 REST origin endpoint.

### S3 Security Configuration

All four S3 Block Public Access settings are enabled:

- Block public ACLs.
- Ignore public ACLs.
- Block public bucket policies.
- Restrict public bucket policies.

The bucket policy authorizes the CloudFront service principal to access the bucket through the designated distribution.

### Origin Access Control

CloudFront OAC is configured with:

- Origin type: S3.
- Signing behavior: Always.
- Signing protocol: SigV4.

The S3 bucket does not require unrestricted public-read permissions.

---

## 5. Amazon CloudFront — CDN Configuration

Created an Amazon CloudFront distribution to provide content delivery for the Rent-a-Ride application.

### Distribution Details

| Property | Value |
|---|---|
| Distribution ID | `E8RXL2X0XIU1P` |
| CloudFront Domain | `drmsgc97w0sf1.cloudfront.net` |
| Frontend Origin | Private S3 Bucket |
| Backend Origin | Existing EC2 Instance |
| Price Class | `PriceClass_100` |
| IPv6 | Enabled |

**Live CloudFront URL:**

https://drmsgc97w0sf1.cloudfront.net

### Origin Configuration

**S3 Origin**

- Serves React frontend assets.
- Uses the S3 REST endpoint.
- Uses CloudFront OAC.
- Does not require public bucket access.

**EC2 Origin**

- Uses the existing EC2 application server.
- Receives dynamic API requests.
- Connects to Nginx through HTTP port 80.

### Cache Behavior Configuration

| Behavior | Origin | Purpose |
|---|---|---|
| Default `*` | S3 | Frontend content delivery |
| `/api*` | EC2 | Dynamic backend API requests |

### Frontend Cache Behavior

- Uses S3 as the origin.
- Redirects HTTP viewer requests to HTTPS.
- Uses the SPA routing CloudFront Function.
- Allows GET, HEAD and OPTIONS methods.
- Uses the AWS managed `CachingOptimized` cache policy.
- Enables response compression.

**Caching policy ID:**

`658327ea-f89d-4fab-a63d-7e88639e58f6`

### API Cache Behavior

- Uses EC2 as the origin.
- Supports all seven HTTP methods.
- Disables CloudFront caching for dynamic API requests.
- Forwards requests to the existing Express backend.
- Uses the AWS managed `CachingDisabled` cache policy.
- Uses `AllViewerExceptHostHeader` as the origin request policy.
- Enables response compression.

**Caching policy ID:**

`4135ea2d-6df8-44a3-9df3-4b5a84be39ad`

**Origin request policy ID:**

`b689b0a8-53d0-40ab-baf2-68738e2966ac`

Disabling API caching prevents CloudFront from serving cached dynamic API responses.

### CloudFront Function — React SPA Routing

Implemented a CloudFront Function to support React single-page application routing.

The function rewrites frontend routes without file extensions to `/index.html`, while excluding API paths.

This allows application routes such as `/login` to be served correctly through CloudFront.

### Additional Distribution Features

- HTTPS viewer protocol policy.
- HTTP-to-HTTPS redirection.
- CloudFront compression.
- IPv6 support.
- Separate frontend and API cache behaviors.
- CloudFront default certificate when custom-domain configuration is disabled.

---

## 6. HTTPS and SSL/TLS Configuration

CloudFront HTTPS was enabled using the default CloudFront certificate.

### Implemented Configuration

- HTTPS access through the CloudFront default hostname.
- HTTP viewer requests redirected to HTTPS.
- CloudFront viewer certificate configured.
- HTTPS application endpoint tested successfully.

### Connection Security

The current connection architecture is:

```text
Browser
   |
   | HTTPS
   v
CloudFront
   |
   | HTTP
   v
EC2 / Nginx
   |
   v
Express Backend
   |
   v
MongoDB
```

Viewer-to-CloudFront traffic is encrypted using HTTPS.

CloudFront-to-EC2 origin traffic currently uses HTTP. Therefore, HTTPS is enabled for the viewer connection, not end-to-end between CloudFront and the EC2 origin.

---

## 7. Route 53 — DNS Management

Terraform includes conditional Route 53 configuration for custom-domain integration.

### Supported Configuration

- Route 53 hosted zone creation.
- Root-domain A alias record.
- Root-domain AAAA alias record.
- `www` subdomain A alias record.
- `www` subdomain AAAA alias record.
- CloudFront distribution as the DNS alias target.
- Conditional resource creation based on domain configuration.

The CloudFront default hostname is currently used for application access.

The Route 53 configuration is designed to support future integration with a registered custom domain.

### DNS Fundamentals

The task covers the following DNS concepts:

- DNS resolution and request flow.
- A records.
- CNAME records.
- NS records.
- MX records.
- TXT records.
- TTL.
- Public and private DNS.
- AWS Alias records.
- DNS propagation.

### DNS Verification Commands

```bash
nslookup yourdomain.com
```

```bash
dig yourdomain.com
```

```bash
dig NS yourdomain.com
```

```bash
dig www.yourdomain.com
```

These commands can be used when the custom domain is connected.

---

## 8. AWS Certificate Manager (ACM)

Terraform includes conditional ACM certificate configuration for custom-domain HTTPS integration with CloudFront.

### Certificate Configuration

The Terraform configuration supports:

- Public ACM certificate.
- Root domain and `www` subdomain.
- DNS validation.
- Certificate provisioning in `us-east-1`.
- Conditional association with CloudFront.

ACM certificates used with CloudFront must be provisioned in the `us-east-1` region.

### Current HTTPS Access

The CloudFront default hostname is already accessible over HTTPS using the default CloudFront certificate.

The custom-domain certificate configuration is available for activation when a custom domain is supplied.

**Current custom-domain status:** Not configured. No registered domain was supplied for this deployment.

---

## 9. EC2 Security and Nginx Reverse Proxy

Integrated the existing EC2 instance with CloudFront as the backend origin.

### Nginx Reverse Proxy

Nginx receives the forwarded HTTP requests and proxies them to the existing Express backend.

Application request flow:

```text
CloudFront
    |
    v
Existing EC2
    |
    v
Nginx Reverse Proxy
    |
    v
Express Backend
    |
    v
MongoDB
```

### EC2 Security Group

Configured the EC2 security group to restrict HTTP ingress to the AWS-managed CloudFront origin-facing prefix list.

This ensures that the application origin accepts HTTP traffic from CloudFront origin-facing infrastructure rather than unrestricted public HTTP sources.

### Security Controls

- CloudFront origin-facing prefix list.
- Restricted EC2 HTTP ingress.
- Existing backend application port not exposed through a separate public ingress rule.
- Existing Nginx reverse proxy preserved.
- Existing application and database preserved.

---

## 10. IAM and AWS Systems Manager

Configured EC2 IAM resources to support Systems Manager access and required parameter retrieval.

### IAM Components

| Resource | Purpose |
|---|---|
| IAM Role | Provides AWS permissions to EC2 |
| IAM Instance Profile | Attaches the IAM role to the EC2 instance |
| AmazonSSMManagedInstanceCore | Enables core Systems Manager functionality |
| IAM Policy Attachment | Attaches the managed SSM policy to the role |
| IAM Inline Policy | Provides scoped access to the required SSM parameter path |

The scoped SSM parameter access uses the configured path:

`/rent-a-ride/task22/*`

This avoids relying on unrestricted parameter access for the Task 22 configuration.

---

## 11. Terraform Infrastructure Automation

Task 22 infrastructure is maintained in:

`task22-route53-cloudfront-acm/terraform/`

Terraform is used to provision and manage the AWS infrastructure.

### Infrastructure Resources

| Resource | Purpose |
|---|---|
| S3 Bucket | Frontend asset storage |
| S3 Public Access Block | Restricts public access |
| S3 Encryption | Server-side encryption |
| S3 Website Configuration | Website hosting configuration |
| CloudFront Distribution | Global content delivery |
| CloudFront OAC | Private S3 origin access |
| CloudFront Function | SPA route rewriting |
| CloudFront Cache Behaviors | Frontend and API routing |
| S3 Bucket Policy | Restricts CloudFront origin access |
| CloudFront Managed Prefix List | Identifies CloudFront origin-facing traffic |
| EC2 Security Group Rules | Restricts origin traffic |
| IAM Role | EC2 permissions |
| IAM Instance Profile | Attaches role to EC2 |
| IAM Inline Policy | Scoped SSM parameter access |
| IAM Policy Attachment | Attaches managed SSM permissions |
| Route 53 Resources | Conditional DNS configuration |
| ACM Resources | Conditional custom certificate configuration |

### AWS Provider Configuration

Terraform uses:

- `ap-south-1` for the main infrastructure.
- `us-east-1` through an aliased AWS provider for CloudFront ACM certificate resources.

### Terraform Commands

Initialize:

```bash
terraform init
```

Format:

```bash
terraform fmt
```

Validate formatting:

```bash
terraform fmt -check
```

Validate configuration:

```bash
terraform validate
```

Generate execution plan:

```bash
terraform plan
```

Apply infrastructure:

```bash
terraform apply
```

View outputs:

```bash
terraform output
```

### Terraform State Protection

Terraform state files, backup state files, plan files and sensitive variable files are excluded from Git using `.gitignore`.

The repository includes the Terraform configuration and provider lock file, rather than local Terraform state and plan artifacts.

### Infrastructure Protection

The Terraform configuration includes resource protection for important existing infrastructure and the S3 bucket.

This helps prevent accidental destruction of resources during infrastructure changes.

---

## 12. Deployment Verification

The CloudFront distribution was tested against the original Rent-a-Ride application.

### Verified Application Endpoints

| Test | Endpoint | Result |
|---|---|---|
| Frontend homepage | `/` | HTTP 200 |
| React login route | `/login` | HTTP 200 |
| Backend API | `/api/user/listAllVehicles` | HTTP 200 |
| CloudFront HTTPS | Default CloudFront hostname | Successful |

### Frontend Verification

```bash
curl -I https://drmsgc97w0sf1.cloudfront.net/
```

Observed result:

```text
HTTP 200
```

### React SPA Route Verification

```bash
curl -I https://drmsgc97w0sf1.cloudfront.net/login
```

Observed result:

```text
HTTP 200
```

### Backend API Verification

```bash
curl -i https://drmsgc97w0sf1.cloudfront.net/api/user/listAllVehicles
```

Observed result:

```text
HTTP 200
```

### CloudFront Distribution Verification

```bash
aws cloudfront get-distribution \
  --id E8RXL2X0XIU1P
```

### S3 Public Access Verification

```bash
aws s3api get-public-access-block \
  --bucket rent-a-ride-task22-static-332730082659
```

### Terraform Verification

```bash
terraform fmt -check
terraform validate
```

Terraform formatting and validation completed successfully.

---

## 13. Troubleshooting and Operational Checks

The following commands are useful when diagnosing CloudFront, S3, EC2 and application connectivity.

### Check CloudFront Distribution

```bash
aws cloudfront get-distribution \
  --id E8RXL2X0XIU1P
```

### Check S3 Bucket Access Settings

```bash
aws s3api get-public-access-block \
  --bucket rent-a-ride-task22-static-332730082659
```

### Check EC2 Instance Status

```bash
aws ec2 describe-instances \
  --instance-ids i-0035a98d6114342e2 \
  --query 'Reservations[0].Instances[0].State.Name' \
  --output text
```

### Check Nginx Configuration

```bash
sudo nginx -t
```

### Check Nginx Service

```bash
sudo systemctl status nginx --no-pager
```

### Check Application Service

```bash
sudo systemctl status rent-a-ride.service --no-pager
```

### Check Application Logs

```bash
sudo journalctl -u rent-a-ride.service -n 100 --no-pager
```

### Check CloudFront Response Headers

```bash
curl -I https://drmsgc97w0sf1.cloudfront.net/
```

These checks help identify common issues involving origin connectivity, reverse proxy configuration, application availability and CloudFront responses.

---

## 14. Security Considerations and Configuration Status

### Implemented Security Controls

- Private S3 bucket.
- S3 Block Public Access.
- S3 server-side encryption.
- CloudFront Origin Access Control.
- Restricted S3 bucket policy.
- Restricted EC2 HTTP ingress.
- AWS-managed CloudFront origin-facing prefix list.
- IAM role and instance profile for EC2.
- Scoped SSM parameter access.
- HTTPS viewer access.
- API caching disabled.

### Custom-Domain Configuration

The Terraform configuration includes conditional Route 53 and ACM resources.

The following deployment details depend on supplying and configuring a registered custom domain:

- Route 53 hosted zone activation.
- Root and `www` DNS alias records.
- ACM DNS validation.
- Issuance of the custom-domain certificate.
- Custom-domain association with CloudFront.

The current deployment uses the CloudFront default hostname and its default HTTPS certificate.

### Origin Encryption

The current CloudFront-to-EC2 connection uses HTTP.

For end-to-end encryption, the EC2 origin would need HTTPS configuration and a suitable trusted certificate, followed by an update to the CloudFront origin protocol policy.

---

## 15. Repository Structure

```text
Rent-a-Ride/
│
├── client/
├── backend/
├── mongo-init/
├── k8s/
├── helm/
├── argocd/
├── terraform/
│
├── docs/
│   └── task-22/
│       └── README.md
│
└── task22-route53-cloudfront-acm/
    ├── .gitignore
    └── terraform/
        ├── main.tf
        └── .terraform.lock.hcl
```

---

## 16. Conclusion

Task 22 integrates the original Rent-a-Ride application with AWS content delivery and infrastructure services.

The React frontend is delivered through Amazon CloudFront using a private S3 origin protected by Origin Access Control.

Dynamic backend API requests are forwarded through CloudFront to the existing EC2 application, where Nginx proxies requests to the original Express backend and MongoDB database.

The implementation includes separate frontend and API cache behaviors, SPA routing, HTTPS viewer access, restricted S3 access, EC2 origin security, IAM permissions and Terraform-based infrastructure automation.

Conditional Route 53 and ACM configuration provides the foundation for future custom-domain integration.

The CloudFront application has been verified using its default HTTPS hostname, including frontend routes and a backend API endpoint.

**Task 22 delivers an integrated AWS CDN, frontend hosting, backend routing, origin security and infrastructure automation solution for the original Rent-a-Ride application.**