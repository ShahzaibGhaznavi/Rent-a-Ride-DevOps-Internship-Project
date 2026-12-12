#!/bin/bash
set -euo pipefail

NAMESPACE="rent-a-ride"
POD="task18-load-test"
REQUESTS="${1:-300}"
URL="http://backend.rent-a-ride.svc.cluster.local:3000/health"

if ! [[ "$REQUESTS" =~ ^[1-9][0-9]*$ ]]; then
    echo "Usage: $0 [number-of-requests]"
    exit 1
fi

echo "=== Starting application load test ==="
echo "Requests: $REQUESTS"
echo "Target: $URL"

kubectl delete pod "$POD" -n "$NAMESPACE" \
    --ignore-not-found --wait=true

kubectl run "$POD" \
    -n "$NAMESPACE" \
    --image=curlimages/curl:8.12.1 \
    --restart=Never \
    --command -- sleep 300

kubectl wait --for=condition=Ready \
    pod/"$POD" -n "$NAMESPACE" --timeout=120s

kubectl exec "$POD" -n "$NAMESPACE" -- \
    sh -c "i=1; while [ \$i -le $REQUESTS ]; do
      code=\$(curl -s -o /dev/null -w '%{http_code}' '$URL')
      [ \"\$code\" = '200' ] || exit 1
      i=\$((i+1))
    done
    echo '$REQUESTS successful HTTP requests completed'"

echo "=== Removing temporary test pod ==="
kubectl delete pod "$POD" -n "$NAMESPACE" --wait=true

echo "Load test completed."
