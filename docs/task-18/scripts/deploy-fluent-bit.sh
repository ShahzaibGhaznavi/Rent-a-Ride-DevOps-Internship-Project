#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TASK_DIR="$(dirname "$SCRIPT_DIR")"

LOG_GROUP="/rent-a-ride/task18/application"
REGION="ap-south-1"
AWS_CLI="/usr/local/bin/aws"

echo "=== Checking AWS CLI ==="

if [ ! -x "$AWS_CLI" ]; then
    echo "ERROR: AWS CLI not found at $AWS_CLI"
    exit 1
fi

echo "=== Checking CloudWatch log group ==="

if ! "$AWS_CLI" logs describe-log-groups \
    --log-group-name-prefix "$LOG_GROUP" \
    --region "$REGION" \
    --query "logGroups[?logGroupName=='$LOG_GROUP'].logGroupName" \
    --output text | grep -q "$LOG_GROUP"; then

    "$AWS_CLI" logs create-log-group \
        --log-group-name "$LOG_GROUP" \
        --region "$REGION"
fi

echo "=== Deploying Fluent Bit ==="

kubectl apply -f "$TASK_DIR/fluent-bit-config.yaml"
kubectl apply -f "$TASK_DIR/fluent-bit-daemonset.yaml"

kubectl rollout status daemonset/fluent-bit \
    -n rent-a-ride --timeout=180s

kubectl get pods -n rent-a-ride

echo "Fluent Bit deployment completed."
