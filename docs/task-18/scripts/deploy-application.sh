#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TASK_DIR="$(dirname "$SCRIPT_DIR")"
NAMESPACE="rent-a-ride"

echo "=== Deploying Rent-a-Ride application ==="

command -v kubectl >/dev/null 2>&1 || {
    echo "ERROR: kubectl is not installed."
    exit 1
}

kubectl apply -f "$TASK_DIR/namespace.yaml"
kubectl apply -f "$TASK_DIR/mongodb-init-configmap.yaml"
kubectl apply -f "$TASK_DIR/mongodb.yaml"

echo "=== Waiting for MongoDB ==="
kubectl rollout status statefulset/mongodb \
    -n "$NAMESPACE" --timeout=300s

echo "=== Applying backend configuration ==="
kubectl apply -f "$TASK_DIR/backend-config.yaml"

if ! kubectl get secret backend-secrets -n "$NAMESPACE" >/dev/null 2>&1; then
    echo "ERROR: backend-secrets is missing."
    echo "Create the Kubernetes Secret using your secure credentials first."
    exit 1
fi

kubectl apply -f "$TASK_DIR/backend.yaml"
kubectl apply -f "$TASK_DIR/frontend.yaml"

echo "=== Waiting for application deployments ==="
kubectl rollout status deployment/backend \
    -n "$NAMESPACE" --timeout=300s

kubectl rollout status deployment/frontend \
    -n "$NAMESPACE" --timeout=300s

echo "=== Application deployment status ==="
kubectl get pods,services -n "$NAMESPACE"

echo "Deployment completed successfully."
