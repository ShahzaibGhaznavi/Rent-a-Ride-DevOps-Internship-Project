# Task 17: Reusable Commands Runbook



This document contains reusable commands for Terraform, AWS, Kubernetes, Blue/Green traffic switching, failure simulation, and rollback.



## 1. Terraform Commands



Initialize networking:



```bash

terraform -chdir=terraform/task-16/networking init

```



Select Task 17 workspace:



```bash

terraform -chdir=terraform/task-16/networking workspace select task-17

```



Initialize compute:



```bash

terraform -chdir=terraform/task-16/compute init

```



Select Task 17 compute workspace:



```bash

terraform -chdir=terraform/task-16/compute workspace select task-17

```



Format and validate:



```bash

terraform -chdir=terraform/task-16/compute fmt

terraform -chdir=terraform/task-16/compute validate

```



Check Terraform outputs:



```bash

terraform -chdir=terraform/task-16/compute output

```



## 2. AWS Commands



Check AWS identity:



```bash

aws sts get-caller-identity

```



Check EC2 instances:



```bash

aws ec2 describe-instances \\

&#x20; --region ap-south-1 \\

&#x20; --filters "Name=tag:Project,Values=rent-a-ride-task17" \\

&#x20; --query 'Reservations\[].Instances\[].\[InstanceId,State.Name,PrivateIpAddress,PublicIpAddress]' \\

&#x20; --output table

```



Check ALB:



```bash

aws elbv2 describe-load-balancers \\

&#x20; --region ap-south-1 \\

&#x20; --names rent-a-ride-task17-alb \\

&#x20; --query 'LoadBalancers\[].\[LoadBalancerName,State.Code,DNSName]' \\

&#x20; --output table

```



Check target health:



```bash

aws elbv2 describe-target-health \\

&#x20; --region ap-south-1 \\

&#x20; --target-group-arn arn:aws:elasticloadbalancing:ap-south-1:332730082659:targetgroup/rent-a-ride-task17-tg/a0799bb7ca38c4c4 \\

&#x20; --query 'TargetHealthDescriptions\[].\[Target.Id,TargetHealth.State,TargetHealth.Reason]' \\

&#x20; --output table

```



## 3. SSH Commands



Connect to Bastion:



```bash

ssh -i \~/.ssh/terra-key-ec2 \\

&#x20; -o IdentitiesOnly=yes \\

&#x20; ubuntu@13.232.99.67

```



Connect to private EC2 through Bastion from the local Windows Git Bash terminal:



```bash

ssh -i \~/.ssh/terra-key-ec2 \\

&#x20; -o IdentitiesOnly=yes \\

&#x20; -o "ProxyCommand=ssh -i \~/.ssh/terra-key-ec2 -o IdentitiesOnly=yes -W %h:%p ubuntu@13.232.99.67" \\

&#x20; ubuntu@10.20.11.226

```



## 4. Kubernetes Verification



Check cluster:



```bash

kubectl get nodes -o wide

kubectl cluster-info

```



Check namespaces:



```bash

kubectl get namespaces

```



Check all workloads:



```bash

kubectl get pods -A

kubectl get deployments -A

kubectl get services -A

```



Check Blue environment:



```bash

kubectl get pods -n blue -o wide

kubectl get deployments -n blue

kubectl get services -n blue

kubectl get hpa -n blue

```



Check Green environment:



```bash

kubectl get pods -n green -o wide

kubectl get deployments -n green

kubectl get services -n green

kubectl get hpa -n green

```



Check MongoDB:



```bash

kubectl get statefulset,service,pods -n rent-a-ride

```



Check Traefik:



```bash

kubectl get pods -n traefik

kubectl get ingressroutes -n traefik

kubectl get traefikservices -n traefik

```



## 5. Blue/Green Traffic Switching



Inspect current weights:



```bash

kubectl get traefikservice rent-a-ride-weighted \\

&#x20; -n traefik -o yaml

```



Blue 100%, Green 0%:



```bash

kubectl patch traefikservice rent-a-ride-weighted \\

&#x20; -n traefik --type=merge \\

&#x20; -p '{"spec":{"weighted":{"services":\[{"name":"blue-frontend","port":80,"weight":100},{"name":"green-frontend","port":80,"weight":0}]}}}'

```



Blue 75%, Green 25%:



```bash

kubectl patch traefikservice rent-a-ride-weighted \\

&#x20; -n traefik --type=merge \\

&#x20; -p '{"spec":{"weighted":{"services":\[{"name":"blue-frontend","port":80,"weight":75},{"name":"green-frontend","port":80,"weight":25}]}}}'

```



Blue 50%, Green 50%:



```bash

kubectl patch traefikservice rent-a-ride-weighted \\

&#x20; -n traefik --type=merge \\

&#x20; -p '{"spec":{"weighted":{"services":\[{"name":"blue-frontend","port":80,"weight":50},{"name":"green-frontend","port":80,"weight":50}]}}}'

```



Blue 0%, Green 100%:



```bash

kubectl patch traefikservice rent-a-ride-weighted \\

&#x20; -n traefik --type=merge \\

&#x20; -p '{"spec":{"weighted":{"services":\[{"name":"blue-frontend","port":80,"weight":0},{"name":"green-frontend","port":80,"weight":100}]}}}'

```



## 6. Failure Simulation



Set the faulty Green backend image:



```bash

kubectl set image deployment/backend \\

&#x20; backend=332730082659.dkr.ecr.ap-south-1.amazonaws.com/rent-a-ride-backend:task17-broken \\

&#x20; -n green

```



Observe rollout:



```bash

kubectl rollout status deployment/backend -n green --timeout=90s

```



Check pod status:



```bash

kubectl get pods -n green

kubectl describe pods -n green

```



## 7. Rollback and Recovery



Immediately route all traffic to Blue:



```bash

kubectl patch traefikservice rent-a-ride-weighted \\

&#x20; -n traefik --type=merge \\

&#x20; -p '{"spec":{"weighted":{"services":\[{"name":"blue-frontend","port":80,"weight":100},{"name":"green

