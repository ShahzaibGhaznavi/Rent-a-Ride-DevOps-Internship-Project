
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

echo "Checking AWS identity..."

aws sts get-caller-identity \
    --profile "$AWS_PROFILE" \
    --region "$AWS_REGION" \
    --query 'Account' \
    --output text >/dev/null

ACCOUNT_ID="$(aws sts get-caller-identity \
    --profile "$AWS_PROFILE" \
    --region "$AWS_REGION" \
    --query 'Account' \
    --output text)"

ECR_REGISTRY="${ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com"

echo "Logging in to Amazon ECR..."

aws ecr get-login-password \
    --profile "$AWS_PROFILE" \
    --region "$AWS_REGION" |
docker login \
    --username AWS \
    --password-stdin "$ECR_REGISTRY"

echo "ECR login completed successfully."
