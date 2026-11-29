# Task 15 - Jenkins CI/CD and ArgoCD GitOps

## Objective
Automate Rent-a-Ride application builds and Kubernetes deployments using Jenkins, Docker Hub, ArgoCD Image Updater and Helm.

## Architecture
1. Developer pushes code to GitHub.
2. GitHub webhook triggers Jenkins.
3. Jenkins checks out the feature branch.
4. Jenkins builds backend and frontend Docker images.
5. Jenkins pushes images to Docker Hub using stored credentials.
6. ArgoCD Image Updater detects new task15 tags.
7. Image Updater updates Helm values in GitHub.
8. ArgoCD synchronizes Git changes.
9. Kubernetes deploys updated images.

## Jenkins
Job: Rent-a-Ride-CI-CD

Pipeline: Pipeline script from SCM  
Branch: feature/shahzaib-azeem  
Script: Jenkinsfile

Jenkins credentials:
- github-rent-a-ride
- dockerhub-rent-a-ride

Pipeline stages:
- Checkout
- Build Backend
- Build Frontend
- Push Images to Docker Hub
- Cleanup Local Images

Image repositories:
- shahzaibazeem/rent-a-ride-backend
- shahzaibazeem/rent-a-ride-frontend

Image tag format: task15-BUILD_NUMBER

## GitHub Webhook
GitHub push events trigger the Jenkins pipeline automatically. The webhook trigger was tested successfully.

## ArgoCD Image Updater
Configuration: argocd/rent-a-ride-image-updater.yaml

- Monitors backend and frontend Docker Hub repositories.
- Uses newest-build strategy.
- Accepts tags matching task15-[0-9]+.
- Uses the git-creds secret for Git write-back.
- Updates Helm values on feature/shahzaib-azeem.
- Updates backend and frontend image repository and tag values.

## ArgoCD
Application: rent-a-ride  
Namespace: argocd  
Repository branch: feature/shahzaib-azeem  
Helm path: helm/rent-a-ride

Automated sync, prune and self-heal are enabled.

## Kubernetes
Cluster: rent-a-ride (Kind)  
Namespace: rent-a-ride

Workloads include backend, frontend and MongoDB. The Helm chart also configures Ingress and backend HPA.

## Verification

Check Jenkins:
sudo systemctl status jenkins

Check ArgoCD:
kubectl get pods -n argocd
kubectl get application rent-a-ride -n argocd

Check application:
kubectl get pods -n rent-a-ride
kubectl get deployments -n rent-a-ride

Check rollout:
kubectl rollout status deployment/backend -n rent-a-ride
kubectl rollout status deployment/frontend -n rent-a-ride

Check backend health:
curl -i http://localhost/health

## Troubleshooting
- Jenkins not triggered: check GitHub webhook deliveries and Jenkins GitHub hook trigger.
- Docker permission issue: check `id jenkins` and `sudo -u jenkins docker version`.
- Docker push failure: verify Jenkins Docker Hub credentials.
- Image Updater issue: inspect its controller logs and Git credentials.
- ArgoCD sync issue: inspect application status and events.
- Kubernetes rollout issue: inspect pods, deployment and namespace events.

## Important Notes
Firebase, Razorpay and production backend URL build arguments are currently empty in the Jenkinsfile. Their integrations are not verified.
Application secrets must be configured separately and must never be committed to Git.
Kind, ingress-nginx, metrics-server and ArgoCD are lab prerequisites.

## Result
GitHub webhook triggering, Jenkins image builds, Docker Hub pushes, Image Updater Git write-back, ArgoCD synchronization and Kubernetes rollouts were verified. The application reported Synced and Healthy, and its health endpoint returned HTTP 200.
