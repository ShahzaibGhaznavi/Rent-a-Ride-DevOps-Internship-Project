# Task 21: AWS RDS Deployment and Secrets Management with Terraform (Secure State)

## 1. Overview

This task demonstrates how to deploy and manage Amazon RDS databases manually and through Terraform, securely manage database credentials using AWS Secrets Manager, and configure remote Terraform state storage with Amazon S3 and DynamoDB state locking.

The implementation uses Amazon RDS for MySQL in the AWS Mumbai region (`ap-south-1`).

## 2. Objectives

- Configure AWS CLI and Terraform.
- Set up a secure S3 backend for remote Terraform state.
- Configure DynamoDB for Terraform state locking.
- Deploy an RDS MySQL instance manually through the AWS Management Console.
- Provision a separate RDS instance using Terraform.
- Manage database master credentials securely with AWS Secrets Manager.
- Verify database connectivity and execute SQL queries.
- Document implementation, verification, and troubleshooting.

## 3. Environment and Tools

| Component | Configuration |
|---|---|
| Cloud Provider | AWS |
| AWS Region | Asia Pacific (Mumbai) - `ap-south-1` |
| Operating System | Windows 11 |
| Terminal | Git Bash / PowerShell |
| AWS CLI | 2.35.17 |
| Terraform | 1.15.7 |
| Terraform AWS Provider | 6.75.0 |
| Database Engine | MySQL 8.4.13 |
| RDS Instance Class | `db.t3.micro` |
| Storage | 20 GiB gp3 |
| Container Runtime | Docker |

## 4. AWS CLI and Terraform Setup

AWS CLI and Terraform were installed and verified.

Check AWS CLI:

```bash
aws --version
```

Check Terraform:

```bash
terraform version
```

Verify AWS identity:

```bash
aws sts get-caller-identity
```

The AWS CLI was configured with the required credentials and deployment region.

## 5. Secure Terraform Remote State

An Amazon S3 bucket was created to store Terraform state remotely.

**S3 Bucket:**

`rent-a-ride-task21-tfstate-332730082659`

Security configuration:

- S3 Block Public Access enabled.
- Bucket versioning enabled.
- Server-side encryption enabled using SSE-S3 (AES-256).
- Terraform backend encryption enabled.

### S3 Backend Configuration

File: `terraform/task-21-rds/backend.tf`

```hcl
terraform {
  backend "s3" {
    bucket         = "rent-a-ride-task21-tfstate-332730082659"
    key            = "task-21/terraform.tfstate"
    region         = "ap-south-1"
    encrypt        = true
    dynamodb_table = "rent-a-ride-task21-tf-locks"
  }
}
```

### DynamoDB State Locking

A DynamoDB table was created for Terraform state locking.

| Setting | Value |
|---|---|
| Table | `rent-a-ride-task21-tf-locks` |
| Partition Key | `LockID` |
| Key Type | String |
| Billing Mode | On-demand |
| Encryption | Enabled |
| Status | Active |

Initialize Terraform:

```bash
terraform init
```

**Note:** DynamoDB-based locking is retained to satisfy this task's requirements. Newer Terraform S3 backend implementations also support native S3 lockfiles, and the DynamoDB locking argument is deprecated in newer versions.

## 6. Manual Amazon RDS Deployment

A MySQL database instance was created manually through the AWS Management Console.

| Setting | Value |
|---|---|
| DB Identifier | `rent-a-ride-task21-manual` |
| Engine | MySQL 8.4.13 |
| Instance Class | `db.t3.micro` |
| Storage | 20 GiB gp3 |
| Availability | Single-AZ |
| Public Accessibility | Enabled |
| Database Username | `dbadmin` |
| Status | Available |

### Network Security

A dedicated security group was configured with the following inbound rule:

| Type | Protocol | Port | Source |
|---|---|---:|---|
| MySQL/Aurora | TCP | 3306 | Restricted public IP `/32` |

The database was verified as available through the AWS RDS Console.

## 7. Terraform-Based RDS Deployment

A separate MySQL RDS instance was provisioned using Terraform.

Project directory:

```text
terraform/task-21-rds/
├── backend.tf
├── versions.tf
├── main.tf
└── .terraform.lock.hcl
```

### Terraform Configuration

The configuration provisions three AWS resources:

1. RDS DB subnet group.
2. Dedicated RDS security group.
3. Amazon RDS MySQL database instance.

### Database Configuration

| Setting | Value |
|---|---|
| DB Identifier | `rent-a-ride-task21-terraform` |
| Engine | MySQL 8.4.13 |
| Instance Class | `db.t3.micro` |
| Storage | 20 GiB gp3 |
| Database Name | `rentaride` |
| Username | `dbadmin` |
| Multi-AZ | Disabled |
| Storage Encryption | Enabled |
| Backup Retention | 1 day |
| Public Accessibility | Enabled |
| Status | Available |

The DB subnet group uses two subnets in separate Availability Zones in the Mumbai region.

### Terraform Deployment Commands

Initialize Terraform:

```bash
terraform init
```

Validate configuration:

```bash
terraform validate
```

Review the execution plan:

```bash
terraform plan
```

Apply the configuration:

```bash
terraform apply
```

Terraform successfully created all three resources:

```text
Apply complete! Resources: 3 added, 0 changed, 0 destroyed.
```

## 8. AWS Secrets Manager Integration

Database master credentials are managed through AWS Secrets Manager using the Amazon RDS-managed master password feature.

The Terraform RDS resource uses:

```hcl
manage_master_user_password = true
```

This approach provides the following security benefits:

- AWS generates and manages the master password.
- The managed password is stored in AWS Secrets Manager.
- No plaintext database password is hardcoded in Terraform configuration.
- Terraform references the RDS-managed secret ARN rather than retrieving the plaintext password into Terraform state.
- Authorized applications can retrieve credentials at runtime using appropriate IAM permissions.

### Secret Management Verification

The RDS-managed secret was verified in AWS Secrets Manager.

The master password rotation operation completed, and the secret status was subsequently verified as active.

**Security note:** Never commit database passwords, secret values, AWS access keys, or other sensitive credentials to Git.

## 9. Database Connectivity and SQL Verification

The RDS endpoint was tested from the local environment.

### TCP Connectivity Test

```bash
timeout 5 bash -c '</dev/tcp/REPLACE_WITH_RDS_ENDPOINT/3306' \
  && echo "SUCCESS: RDS port 3306 is reachable" \
  || echo "FAILED: RDS port 3306 is not reachable"
```

The TCP connectivity test succeeded.

### MySQL Authentication Test

Docker was used to run the MySQL client without requiring a local MySQL installation.

The test script retrieved the RDS-managed secret from AWS Secrets Manager and passed the credentials to the MySQL client through an environment variable.

The test successfully authenticated to the database and executed SQL queries.

Verified output:

```text
mysql_version   database_name
8.4.13          rentaride

Database
information_schema
mysql
performance_schema
rentaride
sys

SUCCESS: MySQL authentication and SQL queries verified.
```

This confirms successful MySQL authentication, database access, and SQL execution.

## 10. Security Configuration

The following security measures were implemented:

- S3 Block Public Access enabled.
- S3 bucket versioning enabled.
- S3 server-side encryption enabled.
- Terraform remote state encryption enabled.
- DynamoDB encryption enabled.
- RDS storage encryption enabled.
- Dedicated RDS security groups.
- MySQL port 3306 restricted to a specific authorized public IP address.
- AWS-managed master password through Secrets Manager.
- No plaintext database password stored in Terraform configuration.
- Terraform local state and working directory excluded from Git.

**Production consideration:** Public database accessibility was enabled temporarily for local connectivity testing. For production environments, private RDS networking, controlled application access, and least-privilege IAM permissions are recommended.

## 11. Troubleshooting and Lessons Learned

### Terraform Backend Initialization

**Issue:** Terraform requires a valid remote backend configuration.

**Resolution:** Configured the S3 bucket and DynamoDB locking table before initializing Terraform.

### RDS Connectivity

**Issue:** Database connectivity depends on network reachability and security group rules.

**Resolution:** Verified TCP port 3306 reachability and restricted inbound access to the authorized public IP.

### Secrets Manager Credentials

**Issue:** PowerShell argument handling can cause incorrect credential values to be passed to command-line applications.

**Resolution:** Parsed the JSON secret into separate username and password variables, then passed the password through the `MYSQL_PWD` environment variable without intentionally printing it.

A database master password rotation was performed after accidental credential exposure during testing. The final secret status and database authentication were subsequently verified.

### Secure State Management

**Lesson:** Terraform state can contain sensitive infrastructure metadata. Remote state storage should be encrypted, access-controlled, and protected with versioning and state locking.

## 12. Cost and Cleanup Considerations

Amazon RDS instances incur charges while running. Both the manual and Terraform-managed instances were retained for implementation evidence and verification.

Before removing resources:

- Capture required evidence.
- Confirm the Terraform state is synchronized.
- Review deletion and backup requirements.
- Obtain approval before destroying infrastructure.

The S3 state bucket and DynamoDB locking table should be retained while the Terraform backend depends on them.

## 13. Expected Outcome

- AWS CLI and Terraform configured successfully.
- Secure S3 remote backend established.
- DynamoDB state locking configured.
- Manual MySQL RDS instance deployed.
- Terraform-managed MySQL RDS instance deployed.
- RDS master credentials managed by AWS Secrets Manager.
- Database connectivity and SQL queries verified successfully.
- Infrastructure deployment and troubleshooting documented.

## 14. Conclusion

Successfully implemented AWS RDS deployment using both the AWS Management Console and Terraform, configured secure remote state management with S3 and DynamoDB, integrated AWS-managed database credentials with Secrets Manager, and verified MySQL connectivity and SQL execution.

This task provided practical experience with Infrastructure as Code, managed database services, secrets management, secure state handling, and AWS infrastructure troubleshooting.

## 15. Reusable Commands Reference

For reusable AWS CLI, Terraform, S3, DynamoDB, RDS, Secrets Manager, and MySQL commands, see:

**[Task 21 — AWS RDS and Terraform Commands Reference](./COMMANDS.md)**

This reference includes command examples, verification procedures, and security reminders for future AWS infrastructure projects.