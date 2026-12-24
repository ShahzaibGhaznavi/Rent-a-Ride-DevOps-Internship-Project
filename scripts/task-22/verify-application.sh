#!/usr/bin/env bash
set -euo pipefail

BASE_URL="https://drmsgc97w0sf1.cloudfront.net"

check_endpoint() {
    local path="$1"

    echo
    echo "===== Testing: ${path} ====="

    curl --fail --silent --show-error \
      --connect-timeout 10 \
      --max-time 30 \
      -o /dev/null \
      -w "HTTP Status: %{http_code}\n" \
      "${BASE_URL}${path}"
}

check_endpoint "/"
check_endpoint "/login"
check_endpoint "/api/user/listAllVehicles"

echo
echo "All application endpoints passed."
