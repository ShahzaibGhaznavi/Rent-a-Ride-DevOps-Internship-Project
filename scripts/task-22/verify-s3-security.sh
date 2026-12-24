#!/usr/bin/env bash
set -euo pipefail

BUCKET="rent-a-ride-task22-static-332730082659"

echo "===== S3 PUBLIC ACCESS BLOCK ====="
aws s3api get-public-access-block \
  --bucket "$BUCKET" \
  --output json

echo "===== S3 ENCRYPTION ====="
aws s3api get-bucket-encryption \
  --bucket "$BUCKET" \
  --output json
