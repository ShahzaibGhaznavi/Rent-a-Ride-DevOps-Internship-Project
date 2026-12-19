# Task 21 — AWS RDS and Terraform Commands Reference

A reusable command reference for AWS CLI, Terraform, Amazon S3, DynamoDB, RDS, and AWS Secrets Manager.

> **Security:** Replace placeholders with your own values. Never paste passwords, access keys, or secret values into Git-tracked files or screenshots.

## 1. Environment Variables

The following values are examples from this task. Update them when reusing the commands.

```bash
export AWS_REGION="ap-south-1"
export DB_INSTANCE_ID="rent-a-ride-task21-terraform"
export DB_NAME="rentaride"
export S3_BUCKET="YOUR_TERRAFORM_STATE_BUCKET"
export DYNAMODB_TABLE="YOUR_TERRAFORM_LOCK_TABLE"
```

## 2. Verify Installed Tools

Check AWS CLI:

```bash
aws --version
```

Check Terraform:

```bash
terraform version
```

Check Docker:

```bash
docker --version
```

Check Docker Engine availability:

```bash
docker info --format '{{.ServerVersion}}'
```

## 3. Verify AWS Configuration

Check the configured AWS identity:

```bash
aws sts get-caller-identity
```

Check the configured default region:

```bash
aws configure get region
```

List available AWS CLI profiles:

```bash
aws configure list-profiles
```

## 4. Terraform Commands

Run these commands from the Terraform project directory.

Initialize Terraform and its backend:

```bash
terraform init
```

Validate Terraform configuration:

```bash
terraform validate
```

Format Terraform files:

```bash
terraform fmt -recursive
```

Preview infrastructure changes:

```bash
terraform plan
```

Apply the reviewed configuration:

```bash
terraform apply
```

Display resources tracked in Terraform state:

```bash
terraform state list
```

> Review the plan carefully before applying changes. Never run `terraform destroy` without confirming the intended resources and obtaining approval.

## 5. Amazon S3 Remote State Verification

Check bucket versioning:

```bash
aws s3api get-bucket-versioning \
  --bucket "$S3_BUCKET" \
  --region "$AWS_REGION"
```

Check public access block settings:

```bash
aws s3api get-public-access-block \
  --bucket "$S3_BUCKET" \
  --region "$AWS_REGION"
```

Check default bucket encryption:

```bash
aws s3api get-bucket-encryption \
  --bucket "$S3_BUCKET" \
  --region "$AWS_REGION"
```

List objects in the Terraform state prefix:

```bash
aws s3 ls "s3://$S3_BUCKET/task-21/" \
  --region "$AWS_REGION"
```

> Do not download, print, or commit Terraform state files. State may contain sensitive infrastructure information.

## 6. DynamoDB State Locking Verification

Describe the Terraform locking table:

```bash
aws dynamodb describe-table \
  --table-name "$DYNAMODB_TABLE" \
  --region "$AWS_REGION"
```

Check the table status:

```bash
aws dynamodb describe-table \
  --table-name "$DYNAMODB_TABLE" \
  --region "$AWS_REGION" \
  --query 'Table.TableStatus' \
  --output text
```

Expected status:

```text
ACTIVE
```

Check the partition key:

```bash
aws dynamodb describe-table \
  --table-name "$DYNAMODB_TABLE" \
  --region "$AWS_REGION" \
  --query 'Table.KeySchema' \
  --output table
```

Expected partition key: `LockID`.

## 7. Amazon RDS Verification

List RDS database instances:

```bash
aws rds describe-db-instances \
  --region "$AWS_REGION" \
  --query 'DBInstances[*].[DBInstanceIdentifier,Engine,DBInstanceStatus,DBInstanceClass]' \
  --output table
```

Check an individual RDS instance:

```bash
aws rds describe-db-instances \
  --db-instance-identifier "$DB_INSTANCE_ID" \
  --region "$AWS_REGION" \
  --query 'DBInstances[0].[DBInstanceStatus,Engine,EngineVersion,Endpoint.Address,Endpoint.Port]' \
  --output table
```

Check whether the database is publicly accessible:

```bash
aws rds describe-db-instances \
  --db-instance-identifier "$DB_INSTANCE_ID" \
  --region "$AWS_REGION" \
  --query 'DBInstances[0].PubliclyAccessible' \
  --output text
```

Wait until the database becomes available:

```bash
aws rds wait db-instance-available \
  --db-instance-identifier "$DB_INSTANCE_ID" \
  --region "$AWS_REGION"
```

## 8. RDS Network Connectivity

Test whether the MySQL port is reachable from Git Bash:

```bash
timeout 5 bash -c '</dev/tcp/YOUR_RDS_ENDPOINT/3306' \
  && echo "SUCCESS: RDS port 3306 is reachable" \
  || echo "FAILED: RDS port 3306 is not reachable"
```

Replace `YOUR_RDS_ENDPOINT` with the RDS endpoint hostname.

A successful TCP connection confirms network reachability, not database authentication.

## 9. Security Group Verification

List security groups:

```bash
aws ec2 describe-security-groups \
  --region "$AWS_REGION" \
  --query 'SecurityGroups[*].[GroupId,GroupName]' \
  --output table
```

Inspect a specific security group:

```bash
aws ec2 describe-security-groups \
  --group-ids YOUR_SECURITY_GROUP_ID \
  --region "$AWS_REGION"
```

Inspect inbound rules:

```bash
aws ec2 describe-security-groups \
  --group-ids YOUR_SECURITY_GROUP_ID \
  --region "$AWS_REGION" \
  --query 'SecurityGroups[0].IpPermissions' \
  --output json
```

For MySQL, verify that TCP port `3306` is restricted to authorized sources.

## 10. AWS Secrets Manager Verification

Describe secret metadata without retrieving its value:

```bash
aws secretsmanager describe-secret \
  --secret-id YOUR_SECRET_ARN \
  --region "$AWS_REGION"
```

Display safe secret metadata:

```bash
aws secretsmanager describe-secret \
  --secret-id YOUR_SECRET_ARN \
  --region "$AWS_REGION" \
  --query '{Name:Name,ARN:ARN,LastChangedDate:LastChangedDate,RotationEnabled:RotationEnabled}' \
  --output table
```

Check the RDS-managed master secret status:

```bash
aws rds describe-db-instances \
  --db-instance-identifier "$DB_INSTANCE_ID" \
  --region "$AWS_REGION" \
  --query 'DBInstances[0].MasterUserSecret.SecretStatus' \
  --output text
```

> Do not use `get-secret-value` in a shared terminal session or documentation if its output could expose credentials. Never publish `SecretString`.

## 11. MySQL Authentication and SQL Testing

The following PowerShell example retrieves the AWS-managed RDS secret and passes the credentials to a temporary MySQL Docker container.

Run it from PowerShell. Replace the placeholders with your own RDS endpoint, database name, and secret ARN.

```powershell
$ErrorActionPreference = "Stop"

$secretArn = "YOUR_SECRET_ARN"
$dbEndpoint = "YOUR_RDS_ENDPOINT"
$dbName = "YOUR_DATABASE_NAME"

try {
    $secretJson = aws secretsmanager get-secret-value `
        --secret-id $secretArn `
        --region ap-south-1 `
        --query SecretString `
        --output text

    if ($LASTEXITCODE -ne 0) {
        throw "Secrets Manager retrieval failed."
    }

    $secret = $secretJson | ConvertFrom-Json
    $dbUser = [string]$secret.username
    $env:MYSQL_PWD = [string]$secret.password

    docker run --rm -e MYSQL_PWD mysql:8.4 mysql `
        --host=$dbEndpoint `
        --port=3306 `
        --user $dbUser `
        --database=$dbName `
        --connect-timeout=15 `
        --execute="SELECT VERSION() AS mysql_version, DATABASE() AS database_name;"

    if ($LASTEXITCODE -ne 0) {
        throw "MySQL authentication or SQL query failed."
    }

    Write-Host "SUCCESS: MySQL authentication and SQL query verified."
}
catch {
    Write-Host "TEST FAILED. Check connectivity and credentials."
    exit 1
}
finally {
    Remove-Item Env:MYSQL_PWD -ErrorAction SilentlyContinue
    $secret = $null
    $secretJson = $null
    $dbUser = $null
}
```

The script avoids intentionally printing the password. Do not enable verbose command tracing or share unsanitized error output.

## 12. Terraform State Verification

List resources tracked by Terraform:

```bash
terraform state list
```

Expected resources for this implementation:

```text
aws_db_instance.rds
aws_db_subnet_group.rds
aws_security_group.rds
```

> Avoid printing the complete Terraform state with `terraform state pull` or `terraform show -json` in shared logs. State data may contain sensitive values.

## 13. Troubleshooting Quick Checks

Check AWS identity:

```bash
aws sts get-caller-identity
```

Check RDS status:

```bash
aws rds describe-db-instances \
  --db-instance-identifier "$DB_INSTANCE_ID" \
  --region "$AWS_REGION" \
  --query 'DBInstances[0].DBInstanceStatus' \
  --output text
```

Check Terraform configuration:

```bash
terraform fmt -check -recursive
terraform validate
```

Check Git whitespace errors:

```bash
git diff --check
```

---

## Important Security Reminders

- Never hardcode database passwords in Terraform files.
- Never commit AWS access keys, `.env` files, secret values, or Terraform state.
- Use IAM least-privilege permissions for Secrets Manager access.
- Restrict database access to trusted network sources.
- Review Terraform plans before applying infrastructure changes.
- Keep remote state encrypted and access-controlled.
- Remember that running RDS instances incur AWS charges.
