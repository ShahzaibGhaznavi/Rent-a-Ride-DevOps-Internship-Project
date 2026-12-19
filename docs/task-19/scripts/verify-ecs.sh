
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

echo "Checking ECS service status..."

aws ecs describe-services \
    --profile "$AWS_PROFILE" \
    --region "$AWS_REGION" \
    --cluster "$ECS_CLUSTER" \
    --services "$BACKEND_SERVICE" "$FRONTEND_SERVICE" \
    --query 'services[*].[serviceName,status,desiredCount,runningCount,pendingCount,deployments[?status==`PRIMARY`].rolloutState]' \
    --output table \
    --no-cli-pager

echo "ECS verification completed."
