#!/usr/bin/env bash
set -euo pipefail

DISTRIBUTION_ID="E8RXL2X0XIU1P"

echo "===== CLOUDFRONT DISTRIBUTION ====="
aws cloudfront get-distribution \
  --id "$DISTRIBUTION_ID" \
  --query 'Distribution.{Status:Status,Enabled:DistributionConfig.Enabled,Domain:DomainName}' \
  --output table
