
#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
CONFIG_FILE="$SCRIPT_DIR/config"

if [[ ! -f "$CONFIG_FILE" ]]; then
    echo "ERROR: Local config file not found."
    exit 1
fi

source "$CONFIG_FILE"

: "${AWS_REGION:?AWS_REGION is required}"
: "${AWS_PROFILE:?AWS_PROFILE is required}"
: "${BACKEND_REPOSITORY:?Backend repository is required}"
: "${FRONTEND_REPOSITORY:?Frontend repository is required}"

ACCOUNT_ID="$(aws sts get-caller-identity \
    --profile "$AWS_PROFILE" \
    --region "$AWS_REGION" \
    --query 'Account' \
    --output text)"

REGISTRY="${ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com"
IMAGE_TAG="${1:-latest}"

echo "Building backend image..."
docker build \
    -f "$PROJECT_ROOT/backend/Dockerfile" \
    -t "${BACKEND_REPOSITORY}:${IMAGE_TAG}" \
    "$PROJECT_ROOT"

echo "Building frontend image..."
docker build \
    -f "$PROJECT_ROOT/client/Dockerfile" \
    -t "${FRONTEND_REPOSITORY}:${IMAGE_TAG}" \
    "$PROJECT_ROOT"

echo "Authenticating with ECR..."
aws ecr get-login-password \
    --profile "$AWS_PROFILE" \
    --region "$AWS_REGION" |
docker login --username AWS --password-stdin "$REGISTRY"

echo "Tagging and pushing backend..."
docker tag "${BACKEND_REPOSITORY}:${IMAGE_TAG}" \
    "${REGISTRY}/${BACKEND_REPOSITORY}:${IMAGE_TAG}"

docker push "${REGISTRY}/${BACKEND_REPOSITORY}:${IMAGE_TAG}"

echo "Tagging and pushing frontend..."
docker tag "${FRONTEND_REPOSITORY}:${IMAGE_TAG}" \
    "${REGISTRY}/${FRONTEND_REPOSITORY}:${IMAGE_TAG}"

docker push "${REGISTRY}/${FRONTEND_REPOSITORY}:${IMAGE_TAG}"

echo "Both images successfully pushed to ECR."
