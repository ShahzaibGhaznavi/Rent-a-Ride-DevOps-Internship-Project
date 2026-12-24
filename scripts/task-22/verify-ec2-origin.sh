#!/usr/bin/env bash
set -euo pipefail

INSTANCE_ID="i-0035a98d6114342e2"

echo "===== EC2 INSTANCE STATUS ====="
aws ec2 describe-instances \
  --instance-ids "$INSTANCE_ID" \
  --query 'Reservations[0].Instances[0].{State:State.Name,PublicIP:PublicIpAddress,InstanceType:InstanceType}' \
  --output table
