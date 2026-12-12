# Task 18 - Kubernetes Monitoring

## Objective
Monitor the Rent-a-Ride Kubernetes application on AWS EC2 using CloudWatch, Prometheus, Grafana and SNS.

## Architecture
- AWS EC2 with Ubuntu and Kind Kubernetes.
- Rent-a-Ride frontend, backend and MongoDB workloads.
- CloudWatch Agent collects EC2 CPU, memory, disk and system logs.
- Fluent Bit collects Kubernetes container logs and forwards them to CloudWatch.
- CloudWatch metric filters and alarms detect application errors, CPU and memory thresholds.
- SNS delivers email notifications.
- Prometheus collects Kubernetes metrics.
- Grafana visualizes CPU, memory, network and application performance.
- Metrics Server provides resource metrics through kubectl top.

## Environment
- AWS Region: ap-south-1
- Kubernetes: Kind
- Application namespace: rent-a-ride
- Monitoring namespace: monitoring
- Monitoring stack: kube-prometheus-stack

## Repository Files
- namespace.yaml: application namespace
- mongodb.yaml: MongoDB StatefulSet and Service
- mongodb-init-configmap.yaml: MongoDB initialization configuration
- backend-config.yaml: backend configuration
- backend.yaml: backend Deployment and Service
- frontend.yaml: frontend Deployment and Service
- cloudwatch-agent.json: CloudWatch Agent configuration
- fluent-bit-config.yaml: Fluent Bit configuration
- fluent-bit-daemonset.yaml: Fluent Bit RBAC and DaemonSet
- monitoring-values.yaml: Prometheus and Grafana Helm values
- scripts/: reusable deployment, monitoring, alerting, testing and cleanup scripts

## Prerequisites
Install Docker, Kind, kubectl, Helm, AWS CLI v2, Python 3 and curl.
Configure an EC2 IAM role with required CloudWatch and SNS permissions.
Use AWS region ap-south-1.

Check tools:
    docker --version
    kubectl version --client
    kind version
    helm version
    /usr/local/bin/aws sts get-caller-identity --region ap-south-1

## Deployment

### 1. Deploy application
Ensure the Kind cluster is running:
    kind get clusters
    kubectl get nodes

Create backend-secrets securely before deployment. Do not commit credentials:
    kubectl create secret generic backend-secrets \
      -n rent-a-ride \
      --from-env-file=/secure/path/backend-secrets.env

Deploy:
    ./task-18/scripts/deploy-application.sh

### 2. Configure CloudWatch Agent
    ./task-18/scripts/configure-cloudwatch.sh

### 3. Deploy Fluent Bit
    ./task-18/scripts/deploy-fluent-bit.sh

Application logs are forwarded to:
    /rent-a-ride/task18/application

### 4. Configure SNS and CloudWatch alarms
Provide the notification email interactively:
    read -r -p "SNS notification email: " SNS_EMAIL
    export SNS_EMAIL
    ./task-18/scripts/setup-cloudwatch-alerts.sh
    unset SNS_EMAIL

Confirm the subscription through the AWS SNS confirmation email.

Configured alarms:
- EC2 CPUUtilization greater than 70%, 300-second period.
- CWAgent memory utilization greater than 80%, 300-second period.
- Application ERROR metric, at least one error in a 60-second period.

### 5. Install Prometheus and Grafana
    ./task-18/scripts/install-monitoring.sh

Prometheus datasource:
    http://monitoring-kube-prometheus-prometheus.monitoring:9090/

Access Grafana:
    kubectl port-forward -n monitoring svc/monitoring-grafana 3000:80

Open http://localhost:3000
Username: admin

Retrieve the Grafana password securely:
    kubectl get secret monitoring-grafana -n monitoring \
      -o jsonpath='{.data.admin-password}' | base64 --decode
    echo

### 6. Install Metrics Server
    ./task-18/scripts/install-metrics-server.sh

Verify:
    kubectl top nodes
    kubectl top pods -n rent-a-ride

Note: --kubelet-insecure-tls is used for this Kind lab setup only. Use secure certificate verification in production.

## Verification
    ./task-18/scripts/verify-monitoring.sh

Also inspect:
    kubectl get pods -n rent-a-ride
    kubectl get pods -n monitoring
    kubectl top nodes
    kubectl top pods -n rent-a-ride

## Testing
Run the controlled application health-request test:
    ./task-18/scripts/test-application-load.sh

Generate a synthetic application error:
    kubectl run task18-error-test -n rent-a-ride \
      --image=busybox:1.36 --restart=Never \
      -- sh -c 'echo "ERROR: Task 18 synthetic monitoring test"'

Fluent Bit forwards the error log to CloudWatch, where the metric filter can trigger the application alarm.

CPU and memory SNS email delivery was tested using manual CloudWatch alarm state transitions. This verifies notification delivery, not actual CPU or memory threshold breaches. The application error alarm was tested using a synthetic ERROR log.

The load test is a controlled health-request test, not a full stress or capacity test.

## Cleanup
Remove temporary test pods:
    ./task-18/scripts/cleanup.sh

This script does not uninstall the application, monitoring stack or AWS resources.

Optional monitoring uninstall:
    helm uninstall monitoring -n monitoring

## Troubleshooting

Application pods:
    kubectl get pods -n rent-a-ride
    kubectl describe pod POD_NAME -n rent-a-ride
    kubectl logs POD_NAME -n rent-a-ride

Fluent Bit:
    kubectl get pods -n rent-a-ride
    kubectl logs -l app=fluent-bit -n rent-a-ride

Monitoring:
    kubectl get pods -n monitoring
    kubectl get services -n monitoring

CloudWatch Agent:
    sudo /opt/aws/amazon-cloudwatch-agent/bin/amazon-cloudwatch-agent-ctl -a status

Metrics Server:
    kubectl get apiservice v1beta1.metrics.k8s.io
    kubectl top nodes

## Security
- AWS access uses an EC2 IAM role.
- No AWS access keys are stored in this repository.
- Backend credentials are stored in a Kubernetes Secret.
- Never commit passwords, tokens, private keys or environment files.
- Grafana credentials are retrieved from Kubernetes when required.
- The task-18 .gitignore excludes common secret and local credential files.

## Outcome
The application was deployed and monitored using CloudWatch Agent, Fluent Bit, CloudWatch alarms, SNS, Prometheus, Grafana and Metrics Server. Reusable scripts are provided for deployment, configuration, verification, testing and cleanup.
