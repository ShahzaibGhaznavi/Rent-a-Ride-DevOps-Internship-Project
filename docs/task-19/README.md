# Task 19 – Deploying Dockerized Applications to AWS ECS

## Objective

Deploy the Rent-a-Ride frontend and backend as separate Dockerized applications using Amazon ECR, Amazon ECS Fargate, and an Application Load Balancer (ALB).

## AWS Infrastructure

| Component | Configuration |
|---|---|
| AWS Region | `ap-south-1` |
| ECS Cluster | `rent-a-ride-cluster` |
| Backend ECR | `rent-a-ride-backend` |
| Frontend ECR | `rent-a-ride-frontend` |
| Compute | AWS Fargate |
| Frontend | NGINX, port `8080` |
| Backend | Node.js/Express, port `3000` |
| Database | MongoDB 8.0 on EC2 |
| Load Balancer | Application Load Balancer, HTTP port `80` |
| Logs | Amazon CloudWatch Logs |
| Secrets | AWS Systems Manager Parameter Store (SecureString) |

## Architecture and Routing

The Application Load Balancer distributes incoming traffic using path-based routing:

| Request Path | Destination |
|---|---|
| `/api/*` | Backend target group – port `3000` |
| Default (`/*`) | Frontend target group – port `8080` |

The frontend and backend run as separate ECS Fargate services.

## Deployment Workflow

1. Built separate Docker images for the frontend and backend.
2. Created ECR repositories.
3. Authenticated Docker with Amazon ECR.
4. Tagged and pushed both images to ECR.
5. Registered ECS task definitions.
6. Created ECS Fargate services.
7. Configured networking, security groups, and ALB routing.
8. Configured database connectivity, secrets, and CloudWatch logging.
9. Verified ECS service deployments and application endpoints.

## Manual Deployment Commands

The following commands document the manual AWS CLI and Docker workflow used during deployment.

### 1. Configure AWS variables

```bash
export AWS_REGION="ap-south-1"
export AWS_PROFILE="default"

AWS_ACCOUNT_ID=$(aws sts get-caller-identity \
  --profile "$AWS_PROFILE" \
  --query Account --output text)

ECR_REGISTRY="${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com"
IMAGE_TAG="task19"
```

### 2. Authenticate with Amazon ECR

```bash
aws ecr get-login-password \
  --region "$AWS_REGION" \
  --profile "$AWS_PROFILE" |
docker login \
  --username AWS \
  --password-stdin "$ECR_REGISTRY"
```

### 3. Build Docker images

Run these commands from the project root.

```bash
docker build \
  -f backend/Dockerfile \
  -t rent-a-ride-backend:$IMAGE_TAG .
```

```bash
docker build \
  --build-arg VITE_FIREBASE_API_KEY="$VITE_FIREBASE_API_KEY" \
  --build-arg VITE_RAZORPAY_KEY_ID="$VITE_RAZORPAY_KEY_ID" \
  -f client/Dockerfile \
  -t rent-a-ride-frontend:$IMAGE_TAG .
```

Set the required frontend build-time configuration variables in your local shell before building. Do not pass backend secrets or private credentials as Docker build arguments.

### 4. Tag and push images

```bash
docker tag rent-a-ride-backend:$IMAGE_TAG \
  $ECR_REGISTRY/rent-a-ride-backend:$IMAGE_TAG

docker push \
  $ECR_REGISTRY/rent-a-ride-backend:$IMAGE_TAG
```

```bash
docker tag rent-a-ride-frontend:$IMAGE_TAG \
  $ECR_REGISTRY/rent-a-ride-frontend:$IMAGE_TAG

docker push \
  $ECR_REGISTRY/rent-a-ride-frontend:$IMAGE_TAG
```

### 5. Deploy ECS services

```bash
aws ecs update-service \
  --cluster rent-a-ride-cluster \
  --service rent-a-ride-backend-service \
  --force-new-deployment \
  --region "$AWS_REGION"
```

```bash
aws ecs update-service \
  --cluster rent-a-ride-cluster \
  --service rent-a-ride-frontend-service \
  --force-new-deployment \
  --region "$AWS_REGION"
```

### 6. Verify ECS services

```bash
aws ecs describe-services \
  --cluster rent-a-ride-cluster \
  --services rent-a-ride-backend-service rent-a-ride-frontend-service \
  --region "$AWS_REGION" \
  --query 'services[*].[serviceName,status,desiredCount,runningCount,pendingCount]' \
  --output table
```

## Reusable Deployment Scripts

Reusable Bash scripts are included in `task-19/scripts/` to simplify future deployments.

| Script | Purpose |
|---|---|
| `ecr-login.sh` | Authenticate Docker with Amazon ECR |
| `build-push-images.sh` | Build, tag, and push frontend and backend images |
| `deploy-ecs.sh` | Trigger new ECS service deployments |
| `verify-ecs.sh` | Check ECS service status and rollout state |

### Configuration

Create your local configuration file:

```bash
cp task-19/scripts/config.example task-19/scripts/config
```

Update the local AWS profile and other non-sensitive settings if required. The actual `config` file is excluded from Git through `.gitignore`.

### Run scripts

```bash
bash task-19/scripts/ecr-login.sh
```

```bash
bash task-19/scripts/build-push-images.sh task19
```

```bash
bash task-19/scripts/deploy-ecs.sh
```

```bash
bash task-19/scripts/verify-ecs.sh
```

The build script accepts optional frontend build-time variables through the local shell environment. Configure them before rebuilding the frontend image.

## Database and Security

- MongoDB runs on a dedicated EC2 instance.
- Database credentials are stored in AWS Systems Manager Parameter Store as SecureString.
- The ECS task execution role has permission to retrieve the required parameter.
- MongoDB access is restricted through security group rules.
- No database passwords, API secrets, access keys, or private keys should be committed to Git.

## Health Checks and Logging

| Component | Health Check |
|---|---|
| Frontend | `/` |
| Backend | `/health` |

CloudWatch log groups:

- `/ecs/rent-a-ride-frontend`
- `/ecs/rent-a-ride-backend`

## Deployment Verification

Both ECS services were verified successfully:

| ECS Service | Desired | Running | Pending | Deployment |
|---|---:|---:|---:|---|
| Backend | 1 | 1 | 0 | COMPLETED |
| Frontend | 1 | 1 | 0 | COMPLETED |

The frontend ALB URL returned HTTP 200 OK.

A POST request to `/api/user/filterVehicles` through the ALB returned HTTP 200 OK with a valid JSON response, confirming backend routing. The returned vehicle list was empty for the test request.

## Troubleshooting

### NGINX Upstream Resolution

Initially, the frontend NGINX configuration referenced the Docker Compose hostname `backend`.

This hostname was not resolvable between separate ECS Fargate tasks. The ECS NGINX configuration was corrected to serve the frontend application only. API requests are routed through ALB path-based routing.

The Docker Compose configuration is retained separately in `client/nginx.compose.conf`.

### Filter API

The filter endpoint requires a POST request containing an array of selected filter objects.

Example payload:

```json
[
  {
    "suv": true,
    "type": "car_type"
  }
]
```

An empty filter array can cause a MongoDB aggregation error because the controller creates an empty `$and` condition.

## Project Configuration Files

- `task-19/ecs/backend-task-definition.json`
- `task-19/ecs/frontend-task-definition.json`
- `task-19/iam/ecs-task-trust-policy.json`
- `task-19/scripts/`

## Outcome

Successfully deployed the Rent-a-Ride frontend and backend as separate AWS ECS Fargate services. Configured ECR image repositories, ALB path-based routing, MongoDB connectivity, secure parameter storage, CloudWatch logging, and ECS health checks.

Both ECS services reached a completed deployment state.