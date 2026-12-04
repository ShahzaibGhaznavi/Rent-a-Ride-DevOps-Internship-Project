
# Task 16 — Commands Reference

Reusable commands for AWS Terraform infrastructure, Bastion SSH access, Kubernetes deployment, ALB verification and troubleshooting.

## 1. Environment Verification

```bash
terraform version
aws --version
git --version
aws sts get-caller-identity
aws configure get region
```

Expected AWS region: `ap-south-1`.

## 2. Terraform — Networking

```bash
cd terraform/task-16/networking
terraform init
terraform fmt -check
terraform validate
terraform plan
terraform output
```

Apply only after reviewing the plan:

```bash
terraform apply
```

## 3. Terraform — Compute

```bash
cd terraform/task-16/compute
terraform init
terraform fmt -check
terraform validate
terraform plan
terraform output
```

Apply only after reviewing the plan:

```bash
terraform apply
```

## 4. SSH — Bastion to Private EC2

From local Git Bash:

```bash
eval "$(ssh-agent -s)"
ssh-add ~/.ssh/terra-key-ec2
ssh -A -i ~/.ssh/terra-key-ec2 ubuntu@BASTION_PUBLIC_IP
```

From Bastion:

```bash
ssh ubuntu@10.20.11.248
```

Replace `BASTION_PUBLIC_IP` with the actual public IP.

Never commit or share your private SSH key.

## 5. Kubernetes — Cluster Verification

Run on the private EC2 instance:

```bash
kind get clusters
kubectl get nodes
kubectl get pods -A
kubectl get pods -n rent-a-ride
kubectl get services -n rent-a-ride
kubectl get hpa -n rent-a-ride
kubectl get ingress -n rent-a-ride
```

## 6. Kubernetes — Application Logs

```bash
kubectl get events -n rent-a-ride --sort-by=.lastTimestamp
kubectl describe pods -n rent-a-ride
kubectl logs deployment/backend -n rent-a-ride
kubectl logs deployment/frontend -n rent-a-ride
```

## 7. Application Health Checks

On private EC2:

```bash
curl -I http://localhost/
curl -i http://localhost/health
```

Through ALB:

```bash
curl -I http://rent-a-ride-task16-alb-351789610.ap-south-1.elb.amazonaws.com
curl http://rent-a-ride-task16-alb-351789610.ap-south-1.elb.amazonaws.com/health
```

Expected health response:

```json
{"status":"healthy","database":"connected"}
```

## 8. AWS — EC2 Verification

```bash
aws ec2 describe-instances \
  --instance-ids i-0baedff6e48387684 i-02560476f1bb005b2 \
  --region ap-south-1 \
  --output table
```

## 9. AWS — ALB Verification

Check ALB:

```bash
aws elbv2 describe-load-balancers \
  --names rent-a-ride-task16-alb \
  --region ap-south-1 \
  --output table
```

Check target health:

```bash
aws elbv2 describe-target-health \
  --target-group-arn arn:aws:elasticloadbalancing:ap-south-1:332730082659:targetgroup/rent-a-ride-task16-tg/2a3e3858dad36a62 \
  --region ap-south-1 \
  --output table
```

## 10. MongoDB Image Import — Kind Workaround

If `kind load docker-image mongo:8.0` fails with an image digest error:

```bash
docker save mongo:8.0 -o /tmp/mongo-8.0.tar

docker exec -i rent-a-ride-control-plane \
  ctr --namespace=k8s.io images import \
  --snapshotter=overlayfs - < /tmp/mongo-8.0.tar
```

Verify:

```bash
docker exec rent-a-ride-control-plane crictl images
```

## 11. EC2 Disk Verification

```bash
df -h
lsblk
```

After EBS expansion, verify device and partition names before resizing:

```bash
sudo growpart /dev/nvme0n1 1
sudo resize2fs /dev/nvme0n1p1
df -h /
```

Device names may differ. Always verify using `lsblk`.

## 12. Cloud-init Troubleshooting

```bash
cloud-init status --long
sudo tail -n 200 /var/log/cloud-init-output.log
sudo tail -n 200 /var/log/task16-setup.log
```

Verify Kubernetes and application status independently if cloud-init reports an error.

## 13. ECR Authentication

Verify instance role:

```bash
aws sts get-caller-identity
```

Authenticate Docker:

```bash
aws ecr get-login-password --region ap-south-1 |
  docker login --username AWS --password-stdin \
  332730082659.dkr.ecr.ap-south-1.amazonaws.com
```

## 14. Terraform Cleanup

**Warning:** These commands delete AWS resources and can cause downtime.

Delete the manually created ALB and target group first.

Destroy compute:

```bash
cd terraform/task-16/compute
terraform destroy
```

Then destroy networking:

```bash
cd ../networking
terraform destroy
```

Only run cleanup after saving evidence and confirming that infrastructure is no longer required.

## 15. Git Workflow

Check branch and working tree:

```bash
git branch --show-current
git status
```

Stage and commit documentation:

```bash
git add docs/task-16/
git commit -m "docs: add Task 16 command reference"
```

Push feature branch:

```bash
git push origin feature/shahzaib-azeem
```

Create a Pull Request from `feature/shahzaib-azeem` into `dev`.

---

**Security reminder:** Never commit AWS credentials, private SSH keys, passwords or secret values.
