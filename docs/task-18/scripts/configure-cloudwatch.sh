#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TASK_DIR="$(dirname "$SCRIPT_DIR")"

AGENT="/opt/aws/amazon-cloudwatch-agent/bin/amazon-cloudwatch-agent-ctl"
CONFIG="$TASK_DIR/cloudwatch-agent.json"
AWS_CLI="/usr/local/bin/aws"

echo "=== Configuring CloudWatch Agent ==="

if [ ! -x "$AGENT" ]; then
    echo "ERROR: CloudWatch Agent is not installed."
    exit 1
fi

if [ ! -f "$CONFIG" ]; then
    echo "ERROR: Configuration file not found: $CONFIG"
    exit 1
fi

python3 -m json.tool "$CONFIG" >/dev/null

sudo "$AGENT" \
    -a fetch-config \
    -m ec2 \
    -c "file:$CONFIG" \
    -s

echo "=== CloudWatch Agent status ==="
sudo "$AGENT" -a status

echo "CloudWatch Agent configuration applied."
