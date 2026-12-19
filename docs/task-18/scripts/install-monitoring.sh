#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TASK_DIR="$(dirname "$SCRIPT_DIR")"
NAMESPACE="monitoring"
RELEASE="monitoring"
CHART="prometheus-community/kube-prometheus-stack"

command -v helm >/dev/null 2>&1 || {
    echo "ERROR: Helm is not installed."
    exit 1
}

if ! helm repo list | grep -q '^prometheus-community'; then
    helm repo add prometheus-community \
        https://prometheus-community.github.io/helm-charts
fi

helm repo update

kubectl get namespace "$NAMESPACE" >/dev/null 2>&1 || \
    kubectl create namespace "$NAMESPACE"

echo "=== Installing/upgrading Prometheus and Grafana ==="

helm upgrade --install "$RELEASE" "$CHART" \
    --namespace "$NAMESPACE" \
    --values "$TASK_DIR/monitoring-values.yaml" \
    --wait --timeout 10m

echo "=== Waiting for monitoring pods ==="
kubectl get pods -n "$NAMESPACE"

echo "=== Monitoring services ==="
kubectl get services -n "$NAMESPACE"

echo "Monitoring installation completed."
