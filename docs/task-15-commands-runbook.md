# Task 15 - Reusable Commands Runbook

## 1. Jenkins Service

Check Jenkins:
sudo systemctl status jenkins

Restart Jenkins:
sudo systemctl restart jenkins

Check Jenkins logs:
sudo journalctl -u jenkins -n 100 --no-pager

## 2. Jenkins Docker Permissions

Add Jenkins user to Docker group:
sudo usermod -aG docker jenkins

Restart Jenkins:
sudo systemctl restart jenkins

Verify Jenkins Docker access:
id jenkins
sudo -u jenkins docker version

## 3. Docker Images

List local images:
docker images

Verify backend image:
docker manifest inspect shahzaibazeem/rent-a-ride-backend:task15-6

Verify frontend image:
docker manifest inspect shahzaibazeem/rent-a-ride-frontend:task15-6

Login to Docker Hub securely:
docker login

Never store Docker Hub passwords or tokens in this file.

## 4. ArgoCD

Check ArgoCD pods:
kubectl get pods -n argocd

Check ArgoCD application:
kubectl get application rent-a-ride -n argocd

Detailed application status:
kubectl describe application rent-a-ride -n argocd

Port-forward ArgoCD UI:
kubectl port-forward svc/argocd-server -n argocd 8081:443 --address 0.0.0.0

Keep the SSH terminal running while using the port-forward.
Open https://EC2-PUBLIC-IP:8081/applications
Ensure the EC2 security group allows port 8081 only from your IP.

## 5. ArgoCD Image Updater

Check Image Updater pods:
kubectl get pods -n argocd

View Image Updater logs:
kubectl logs deployment/argocd-image-updater -n argocd --tail=100

Follow logs:
kubectl logs deployment/argocd-image-updater -n argocd -f

Check ImageUpdater resources:
kubectl get imageupdaters -n argocd

Describe updater:
kubectl describe imageupdater rent-a-ride-updater -n argocd

## 6. Kubernetes Application

Check all application pods:
kubectl get pods -n rent-a-ride

Check deployments:
kubectl get deployments -n rent-a-ride

Check services:
kubectl get services -n rent-a-ride

Check ingress:
kubectl get ingress -n rent-a-ride

Check HPA:
kubectl get hpa -n rent-a-ride

Describe a pod:
kubectl describe pod POD_NAME -n rent-a-ride

View backend logs:
kubectl logs deployment/backend -n rent-a-ride --tail=100

View frontend logs:
kubectl logs deployment/frontend -n rent-a-ride --tail=100

## 7. Deployment Rollout

Check backend rollout:
kubectl rollout status deployment/backend -n rent-a-ride

Check frontend rollout:
kubectl rollout status deployment/frontend -n rent-a-ride

Restart backend:
kubectl rollout restart deployment/backend -n rent-a-ride

Restart frontend:
kubectl rollout restart deployment/frontend -n rent-a-ride

## 8. Application Health

Check application homepage:
curl -I http://localhost/

Check backend health endpoint:
curl -i http://localhost/health

Expected health response:
HTTP 200 and database connected.

## 9. Kind Cluster

List clusters:
kind get clusters

Check Kubernetes nodes:
kubectl get nodes

Check current context:
kubectl config current-context

Switch to project context:
kubectl config use-context kind-rent-a-ride

## 10. Troubleshooting Events

Check recent namespace events:
kubectl get events -n rent-a-ride --sort-by=.metadata.creationTimestamp

Check ArgoCD events:
kubectl get events -n argocd --sort-by=.metadata.creationTimestamp

Check disk usage:
df -h

Check Docker disk usage:
docker system df

## Important Notes

- Replace POD_NAME with the actual pod name.
- Replace EC2-PUBLIC-IP with the current EC2 public IP.
- The task15-6 image tag is an example; use the latest tag in Helm values.yaml.
- Port-forward runs only while its terminal session remains active.
- Do not commit credentials, passwords, access tokens or Kubernetes secrets.
- Do not run docker system prune or delete Kubernetes resources without checking their impact.
- These commands assume the project EC2 instance and Kind cluster are running.
