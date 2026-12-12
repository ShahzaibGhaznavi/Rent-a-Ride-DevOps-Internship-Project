#!/bin/bash
set -euo pipefail

NAMESPACE="rent-a-ride"

echo "=== Task 18 temporary test resource cleanup ==="

TEST_PODS=(
    task18-load-test
    task18-error-test
    task18-error-test-2
)

for POD in "${TEST_PODS[@]}"; do
    if kubectl get pod "$POD" -n "$NAMESPACE" >/dev/null 2>&1; then
        echo "Deleting temporary pod: $POD"
        kubectl delete pod "$POD" -n "$NAMESPACE" --wait=true
    else
        echo "Already absent: $POD"
    fi
done

echo
echo "=== Remaining application pods ==="
kubectl get pods -n "$NAMESPACE"

echo "Cleanup completed."
