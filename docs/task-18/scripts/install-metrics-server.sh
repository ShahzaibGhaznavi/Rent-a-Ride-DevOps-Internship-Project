#!/bin/bash
set -euo pipefail

DEPLOYMENT="metrics-server"
NAMESPACE="kube-system"
MANIFEST="https://github.com/kubernetes-sigs/metrics-server/releases/latest/download/components.yaml"

echo "=== Installing Metrics Server ==="

command -v kubectl >/dev/null 2>&1 || {
    echo "ERROR: kubectl is not installed."
    exit 1
}

kubectl apply -f "$MANIFEST"

echo "=== Checking existing arguments ==="

ARGS=$(kubectl get deployment "$DEPLOYMENT" \
    -n "$NAMESPACE" \
    -o jsonpath='{.spec.template.spec.containers[0].args[*]}')

PATCH='[]'

if [[ "$ARGS" != *"--kubelet-insecure-tls"* ]]; then
    PATCH=$(echo "$PATCH" | python3 -c \
      'import json,sys; a=json.load(sys.stdin); a.append({"op":"add","path":"/spec/template/spec/containers/0/args/-","value":"--kubelet-insecure-tls"}); print(json.dumps(a))')
fi

if [[ "$ARGS" != *"--kubelet-preferred-address-types="* ]]; then
    PATCH=$(echo "$PATCH" | python3 -c \
      'import json,sys; a=json.load(sys.stdin); a.append({"op":"add","path":"/spec/template/spec/containers/0/args/-","value":"--kubelet-preferred-address-types=InternalIP,ExternalIP,Hostname"}); print(json.dumps(a))')
fi

if [ "$PATCH" != "[]" ]; then
    kubectl patch deployment "$DEPLOYMENT" \
        -n "$NAMESPACE" \
        --type=json \
        -p="$PATCH"
else
    echo "Required arguments already configured."
fi

kubectl rollout status deployment/"$DEPLOYMENT" \
    -n "$NAMESPACE" --timeout=180s

kubectl get apiservice v1beta1.metrics.k8s.io
kubectl top nodes

echo "Metrics Server verification completed."
