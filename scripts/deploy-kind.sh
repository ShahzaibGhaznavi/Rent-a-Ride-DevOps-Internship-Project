#!/usr/bin/env bash
set -Eeuo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

AWS_REGION="ap-south-1"
AWS_ACCOUNT_ID="$(aws sts get-caller-identity --query Account --output text)"

CLUSTER_NAME="rent-a-ride"
DATABASE_NAMESPACE="rent-a-ride"

BLUE_NAMESPACE="blue"
GREEN_NAMESPACE="green"

REGISTRY="${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com"

FRONTEND_IMAGE="${REGISTRY}/rent-a-ride-frontend:task7-3"
BLUE_BACKEND_IMAGE="${REGISTRY}/rent-a-ride-backend:task9-1"
GREEN_BACKEND_IMAGE="${REGISTRY}/rent-a-ride-backend:task14-1"

echo "==> Checking required tools..."
for tool in aws docker kubectl kind helm openssl; do
  command -v "$tool" >/dev/null 2>&1 || {
    echo "ERROR: $tool is not installed."
    exit 1
  }
done

echo "==> Checking AWS credentials..."
aws sts get-caller-identity >/dev/null

echo "==> Logging in to Amazon ECR..."
aws ecr get-login-password --region "$AWS_REGION" |
  docker login --username AWS --password-stdin "$REGISTRY"

echo "==> Pulling application images..."
docker pull "$FRONTEND_IMAGE"
docker pull "$BLUE_BACKEND_IMAGE"
docker pull "$GREEN_BACKEND_IMAGE"
docker pull mongo:8.0

echo "==> Creating Kind cluster if required..."
if ! kind get clusters | grep -qx "$CLUSTER_NAME"; then
  kind create cluster \
    --name "$CLUSTER_NAME" \
    --config kind-config.yaml \
    --wait 120s
fi

echo "==> Loading images into Kind..."
kind load docker-image "$FRONTEND_IMAGE" --name "$CLUSTER_NAME"
kind load docker-image "$BLUE_BACKEND_IMAGE" --name "$CLUSTER_NAME"
kind load docker-image "$GREEN_BACKEND_IMAGE" --name "$CLUSTER_NAME"
kind load docker-image mongo:8.0 --name "$CLUSTER_NAME"

echo "==> Creating namespaces..."
kubectl apply -f k8s/namespace.yaml
kubectl create namespace "$BLUE_NAMESPACE" \
  --dry-run=client -o yaml | kubectl apply -f -
kubectl create namespace "$GREEN_NAMESPACE" \
  --dry-run=client -o yaml | kubectl apply -f -

echo "==> Creating application secrets..."

create_backend_secret() {
  local namespace="$1"

  if ! kubectl get secret backend-secrets -n "$namespace" >/dev/null 2>&1; then
    local access_token refresh_token
    access_token="$(openssl rand -hex 32)"
    refresh_token="$(openssl rand -hex 32)"

    kubectl create secret generic backend-secrets \
      --namespace="$namespace" \
      --from-literal=ACCESS_TOKEN="$access_token" \
      --from-literal=REFRESH_TOKEN="$refresh_token"

    unset access_token refresh_token
  else
    echo "Keeping existing backend secret in $namespace."
  fi
}

create_backend_secret "$BLUE_NAMESPACE"
create_backend_secret "$GREEN_NAMESPACE"

echo "==> Deploying shared MongoDB..."
kubectl apply -f k8s/mongodb-init-configmap.yaml
kubectl apply -f k8s/mongodb.yaml

kubectl wait --for=condition=Ready pod/mongodb-0 \
  -n "$DATABASE_NAMESPACE" --timeout=240s

echo "==> Deploying Blue backend..."
kubectl apply -n "$BLUE_NAMESPACE" -f k8s/backend.yaml
kubectl apply -n "$BLUE_NAMESPACE" -f k8s/frontend.yaml

echo "==> Deploying Green backend..."
sed "s|rent-a-ride-backend:task9-1|rent-a-ride-backend:task14-1|g" \
  k8s/backend.yaml |
  kubectl apply -n "$GREEN_NAMESPACE" -f -

kubectl apply -n "$GREEN_NAMESPACE" -f k8s/frontend.yaml

echo "==> Waiting for Blue and Green deployments..."
kubectl rollout status deployment/backend \
  -n "$BLUE_NAMESPACE" --timeout=240s
kubectl rollout status deployment/frontend \
  -n "$BLUE_NAMESPACE" --timeout=180s

kubectl rollout status deployment/backend \
  -n "$GREEN_NAMESPACE" --timeout=240s
kubectl rollout status deployment/frontend \
  -n "$GREEN_NAMESPACE" --timeout=180s

echo "==> Installing Metrics Server..."
kubectl apply -f \
  https://github.com/kubernetes-sigs/metrics-server/releases/latest/download/components.yaml

kubectl patch deployment metrics-server \
  -n kube-system \
  --type=strategic \
  --patch-file=k8s/metrics-server-patch.yaml

kubectl rollout status deployment/metrics-server \
  -n kube-system --timeout=180s

echo "==> Deploying HPA in both namespaces..."
kubectl apply -n "$BLUE_NAMESPACE" -f k8s/backend-hpa.yaml
kubectl apply -n "$GREEN_NAMESPACE" -f k8s/backend-hpa.yaml

echo "==> Installing Traefik..."
helm repo add traefik https://traefik.github.io/charts
helm repo update

helm upgrade --install traefik traefik/traefik \
  --version 3.7.19 \
  --namespace traefik \
  --create-namespace \
  -f k8s/traefik-values.yaml \
  --wait \
  --timeout 240s

echo "==> Waiting for Traefik CRDs..."
kubectl wait --for=condition=Established \
  crd/traefikservices.traefik.io --timeout=120s

kubectl wait --for=condition=Established \
  crd/ingressroutes.traefik.io --timeout=120s

echo "==> Applying initial Blue traffic routing..."
kubectl apply -f k8s/ingress.yaml

echo "==> Waiting for Traefik..."
kubectl rollout status daemonset/traefik \
  -n traefik --timeout=180s

echo
echo "======================================"
echo " Blue/Green deployment completed"
echo " Initial traffic: 100% Blue"
echo "======================================"

echo
echo "==> Blue resources"
kubectl get pods,services,hpa -n "$BLUE_NAMESPACE"

echo
echo "==> Green resources"
kubectl get pods,services,hpa -n "$GREEN_NAMESPACE"

echo
echo "==> Shared MongoDB"
kubectl get pods,services -n "$DATABASE_NAMESPACE"

echo
echo "==> Traefik routing"
kubectl get ingressroutes,traefikservices -n traefik
