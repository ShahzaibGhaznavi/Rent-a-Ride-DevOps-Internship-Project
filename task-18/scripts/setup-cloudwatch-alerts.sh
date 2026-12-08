#!/bin/bash
set -euo pipefail

AWS="/usr/local/bin/aws"
REGION="${AWS_REGION:-ap-south-1}"
TOPIC="rent-a-ride-task18-alerts"
LOG_GROUP="/rent-a-ride/task18/application"
INSTANCE_ID="${INSTANCE_ID:-}"

if [ ! -x "$AWS" ]; then
    echo "ERROR: AWS CLI not found at $AWS"
    exit 1
fi

if [ -z "$INSTANCE_ID" ]; then
    TOKEN=$(curl -fsS -X PUT \
      http://169.254.169.254/latest/api/token \
      -H "X-aws-ec2-metadata-token-ttl-seconds: 21600")

    INSTANCE_ID=$(curl -fsS \
      -H "X-aws-ec2-metadata-token: $TOKEN" \
      http://169.254.169.254/latest/meta-data/instance-id)
fi

echo "Region: $REGION"
echo "Instance: $INSTANCE_ID"

echo "=== Creating or reusing SNS topic ==="

TOPIC_ARN=$("$AWS" sns create-topic \
    --name "$TOPIC" \
    --region "$REGION" \
    --query TopicArn --output text)

echo "SNS Topic: $TOPIC_ARN"

if [ -n "${SNS_EMAIL:-}" ]; then
    EXISTING=$("$AWS" sns list-subscriptions-by-topic \
        --topic-arn "$TOPIC_ARN" \
        --region "$REGION" \
        --query "Subscriptions[?Endpoint=='$SNS_EMAIL'].Endpoint" \
        --output text)

    if [ -z "$EXISTING" ] || [ "$EXISTING" = "None" ]; then
        "$AWS" sns subscribe \
            --topic-arn "$TOPIC_ARN" \
            --protocol email \
            --notification-endpoint "$SNS_EMAIL" \
            --region "$REGION"
        echo "Subscription requested. Confirm it from your email."
    else
        echo "Email subscription already exists."
    fi
else
    echo "SNS_EMAIL not provided; skipping email subscription."
fi

echo "=== Ensuring application log group exists ==="

if ! "$AWS" logs describe-log-groups \
    --log-group-name-prefix "$LOG_GROUP" \
    --region "$REGION" \
    --query "logGroups[?logGroupName=='$LOG_GROUP'].logGroupName" \
    --output text | grep -q "$LOG_GROUP"; then

    "$AWS" logs create-log-group \
        --log-group-name "$LOG_GROUP" \
        --region "$REGION"
fi

echo "=== Creating application ERROR metric filter ==="

"$AWS" logs put-metric-filter \
    --log-group-name "$LOG_GROUP" \
    --filter-name RentARide-Task18-Application-Errors \
    --filter-pattern '"ERROR"' \
    --metric-transformations \
    metricName=ApplicationErrors,metricNamespace=RentARide/Application,metricValue=1 \
    --region "$REGION"

echo "=== Configuring CPU alarm ==="

"$AWS" cloudwatch put-metric-alarm \
    --alarm-name RentARide-Task18-High-CPU \
    --namespace AWS/EC2 \
    --metric-name CPUUtilization \
    --dimensions Name=InstanceId,Value="$INSTANCE_ID" \
    --statistic Average \
    --period 300 \
    --evaluation-periods 1 \
    --threshold 70 \
    --comparison-operator GreaterThanThreshold \
    --alarm-actions "$TOPIC_ARN" \
    --region "$REGION"

echo "=== Configuring memory alarm ==="

"$AWS" cloudwatch put-metric-alarm \
    --alarm-name RentARide-Task18-High-Memory \
    --namespace CWAgent \
    --metric-name mem_used_percent \
    --dimensions Name=InstanceId,Value="$INSTANCE_ID" \
    --statistic Average \
    --period 300 \
    --evaluation-periods 1 \
    --threshold 80 \
    --comparison-operator GreaterThanThreshold \
    --alarm-actions "$TOPIC_ARN" \
    --region "$REGION"

echo "=== Configuring application error alarm ==="

"$AWS" cloudwatch put-metric-alarm \
    --alarm-name RentARide-Task18-Application-Errors \
    --namespace RentARide/Application \
    --metric-name ApplicationErrors \
    --statistic Sum \
    --period 60 \
    --evaluation-periods 1 \
    --threshold 1 \
    --comparison-operator GreaterThanOrEqualToThreshold \
    --treat-missing-data notBreaching \
    --alarm-actions "$TOPIC_ARN" \
    --region "$REGION"

echo "=== Alarm setup complete ==="

"$AWS" cloudwatch describe-alarms \
    --alarm-name-prefix RentARide-Task18 \
    --region "$REGION" \
    --query 'MetricAlarms[*].[AlarmName,StateValue,Threshold]' \
    --output table
