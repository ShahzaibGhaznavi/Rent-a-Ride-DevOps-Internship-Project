#!/usr/bin/env bash
set -euo pipefail

TERRAFORM_DIR="task22-route53-cloudfront-acm/terraform"

cd "$TERRAFORM_DIR"

echo "===== TERRAFORM FORMAT ====="
terraform fmt -check

echo "===== TERRAFORM VALIDATION ====="
terraform validate
