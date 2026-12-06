# Task 17: Blue/Green Deployment and Rollback using Kubernetes and Terraform



## 1. Overview



Implemented a Blue/Green deployment strategy for Rent-a-Ride using Kubernetes, Kind, Terraform, AWS Application Load Balancer (ALB), and Traefik.



The objective was to deploy two independent application environments, gradually shift traffic, simulate a deployment failure, and roll back to the stable environment.



## 2. AWS Infrastructure



Provisioned infrastructure in AWS `ap-south-1` using the existing Terraform configurations.



Infrastructure components:



\- VPC: `10.20.0.0/16`

\- Two public subnets across Availability Zones

\- Two private subnets across Availability Zones

\- Internet Gateway

\- NAT Gateway and Elastic IP

\- Bastion EC2 instance

\- Private EC2 instance hosting Kind

\- Application Load Balancer

\- ALB Target Group and HTTP Listener

\- Security Groups



Terraform configuration locations:



\- `terraform/task-16/networking/`

\- `terraform/task-16/compute/`



A separate Terraform workspace named `task-17` was used to isolate Task 17 infrastructure state from Task 16.



## 3. Kubernetes Architecture



A Kind cluster named `rent-a-ride` was configured on the private EC2 instance.



| Namespace | Purpose |

|---|---|

| `blue` | Stable application environment |

| `green` | New application environment |

| `rent-a-ride` | Shared MongoDB database |

| `traefik` | Ingress and weighted traffic routing |



Both Blue and Green environments contain separate frontend and backend deployments and services.



The frontend communicates with its namespace-local backend service. MongoDB is shared between both environments.



## 4. Application Images



The following ECR images were used:



| Component | Image |

|---|---|

| Blue Backend | `rent-a-ride-backend:task9-1` |

| Green Backend | `rent-a-ride-backend:task14-1` |

| Frontend | `rent-a-ride-frontend:task7-3` |



Both backend deployments were verified with the shared MongoDB service.



## 5. Load Balancer and Traffic Routing



The public AWS ALB forwards HTTP traffic to the private EC2 instance on port 80.



Traefik runs inside the Kind cluster and manages weighted routing through the `rent-a-ride-weighted` TraefikService.



Traffic shifting was demonstrated through these configurations:



| Stage | Blue | Green |

|---|---:|---:|

| Initial | 100% | 0% |

| Stage 1 | 75% | 25% |

| Stage 2 | 50% | 50% |

| Stage 3 | 0% | 100% |

| Rollback | 100% | 0% |



The public ALB endpoint was checked during deployment and traffic switching.



## 6. Failure Simulation



A faulty Green backend image was configured to simulate a deployment failure:



`rent-a-ride-backend:task17-broken`



The new Green backend pod entered `ImagePullBackOff` because the test image was unavailable in ECR.



This demonstrated how an unavailable application image can prevent a new deployment from becoming ready.



## 7. Rollback Procedure



Traffic was restored to the stable Blue environment:



| Environment | Traffic |

|---|---:|

| Blue | 100% |

| Green | 0% |



The original Green backend image was then restored:



```bash

kubectl set image deployment/backend \\

&#x20; backend=332730082659.dkr.ecr.ap-south-1.amazonaws.com/rent-a-ride-backend:task14-1 \\

&#x20; -n green



kubectl rollout status deployment/backend -n green

```



The Green deployment recovered successfully while Blue remained the active traffic destination.



## 8. Verification



### Kubernetes nodes



```bash

kubectl get nodes -o wide

```



### Blue and Green workloads



```bash

kubectl get pods -n blue -o wide

kubectl get pods -n green -o wide



kubectl get deployments -n blue

kubectl get deployments -n green



kubectl get services -n blue

kubectl get services -n green

```



### Autoscaling



```bash

kubectl get hpa -A

```



### Traffic routing



```bash

kubectl get traefikservice rent-a-ride-weighted -n traefik -o yaml

```



### Backend logs



```bash

kubectl logs deployment/backend -n blue --tail=30

kubectl logs deployment/backend -n green --tail=30

```



### Public application response



```bash

curl -I http://rent-a-ride-task17-alb-528918373.ap-south-1.elb.amazonaws.com/

```



## 9. Troubleshooting and Resolutions



| Issue | Resolution |

|---|---|

| Insufficient disk space during Kind setup | Increased private EC2 root volume to 30 GB |

| Kind image loading issue | Updated deployment script to skip images already available in Kind |

| Helm chart version mismatch | Used chart version `42.4.2` for Traefik |

| Traefik HostRegexp compatibility | Updated the route syntax for Traefik v3 |

| Green faulty image | Rolled traffic back to Blue and restored the original Green image |



## 10. Final Results



\- AWS infrastructure provisioned using Terraform.

\- Bastion-to-private EC2 SSH connectivity established.

\- Kind Kubernetes cluster operational.

\- Blue and Green application environments deployed.

\- Shared MongoDB operational.

\- Traefik weighted routing configured.

\- Gradual traffic shifting demonstrated.

\- Faulty Green deployment simulated.

\- Traffic successfully rolled back to Blue.

\- Green deployment restored to its original image.

\- Public ALB endpoint returned HTTP 200.



Final verified traffic configuration:



\- Blue: 100%

\- Green: 0%

\- Green backend image: `task14-1`

\- Public application response: HTTP 200



## 11. Conclusion



Task 17 demonstrated Blue/Green deployment and rollback using Kubernetes and AWS infrastructure provisioned through Terraform.



The implementation covered independent application environments, weighted traffic management, failure simulation, and recovery to a stable deployment.

