
#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_FILE="$SCRIPT_DIR/config"

if [[ ! -f "$CONFIG_FILE" ]]; then
    echo "ERROR: Local config file not found."
    exit 1
fi

source "$CONFIG_FILE"

: "${AWS_REGION:?AWS_REGION is required}"
: "${AWS_PROFILE:?AWS_PROFILE is required}"
: "${ECS_CLUSTER:?ECS_CLUSTER is required}"
: "${BACKEND_SERVICE:?BACKEND_SERVICE is required}"
: "${FRONTEND_SERVICE:?FRONTEND_SERVICE is required}"

echo "Deploying backend service..."
aws ecs update-service \
    --profile "$AWS_PROFILE" \
    --region "$AWS_REGION" \
    --cluster "$ECS_CLUSTER" \
    --service "$BACKEND_SERVICE" \
    --force-new-deployment \
    --no-cli-pager

echo "Deploying frontend service..."
aws ecs update-service \
    --profile "$AWS_PROFILE" \
    --region "$AWS_REGION" \
    --cluster "$ECS_CLUSTER" \
    --service "$FRONTEND_SERVICE" \
    --force-new-deployment \
    --no-cli-pager

echo "Deployment requests submitted successfully."
