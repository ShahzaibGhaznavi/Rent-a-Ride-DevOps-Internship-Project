#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

for script in \
  verify-cloudfront.sh \
  verify-s3-security.sh \
  verify-ec2-origin.sh \
  verify-application.sh \
  verify-terraform.sh
do
  echo
  echo "########################################"
  echo "Running: $script"
  echo "########################################"
  bash "$SCRIPT_DIR/$script"
done

echo
echo "===== ALL TASK 22 CHECKS COMPLETED ====="
