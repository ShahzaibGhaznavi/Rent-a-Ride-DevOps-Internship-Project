#!/bin/bash
set -u

NAMESPACE="rent-a-ride"
MONITORING_NS="monitoring"
AGENT="/opt/aws/amazon-cloudwatch-agent/bin/amazon-cloudwatch-agent-ctl"

echo "======================================"
echo " RENT-A-RIDE TASK 18 HEALTH CHECK"
echo "======================================"

echo
echo "=== Kubernetes Nodes ==="
kubectl get nodes

echo
echo "=== Application Pods ==="
kubectl get pods -n "$NAMESPACE"

echo
echo "=== Application Services ==="
kubectl get services -n "$NAMESPACE"

echo
echo "=== Fluent Bit ==="
kubectl get daemonset fluent-bit -n "$NAMESPACE"

echo
echo "=== Monitoring Pods ==="
kubectl get pods -n "$MONITORING_NS"

echo
echo "=== Metrics Server API ==="
kubectl get apiservice v1beta1.metrics.k8s.io

echo
echo "=== Node Resource Usage ==="
kubectl top nodes

echo
echo "=== Application Resource Usage ==="
kubectl top pods -n "$NAMESPACE"

echo
echo "=== CloudWatch Agent ==="
if [ -x "$AGENT" ]; then
    sudo "$AGENT" -a status
else
    echo "CloudWatch Agent not installed."
fi

echo
echo "=== Verification completed ==="
