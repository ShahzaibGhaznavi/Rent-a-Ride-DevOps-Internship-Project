# Task 10: Kubernetes ConfigMaps, Secrets & Persistent Volume Storage

**Implementation Status:** 100% Completed
**Date:** 16 November 2026

## 1. Objective

Implemented Kubernetes configuration management, sensitive data handling and persistent database storage for the Rent-a-Ride application.

The task focused on separating application configuration from container images, securely managing credentials, deploying MongoDB with persistent storage and creating encrypted database backups.

## 2. Infrastructure and Environment

| Component | Configuration |
|---|---|
| Cloud Provider | AWS |
| EC2 Instance | t2.medium |
| Storage | 20 GB |
| Kubernetes Namespace | `rent-a-ride` |
| MongoDB PVC | `mongodb-pvc` |
| PVC Capacity | 2Gi |
| Access Mode | ReadWriteOnce (RWO) |
| StorageClass | `standard` |
| Storage Provisioner | `rancher.io/local-path` |

## 3. Kubernetes Namespace

Created a dedicated Kubernetes namespace to isolate Rent-a-Ride application resources.

Namespace:

`rent-a-ride`

The namespace was used to organize application configuration, database workloads, storage resources and Kubernetes services.

## 4. ConfigMaps Configuration Management

Implemented Kubernetes ConfigMaps to manage non-sensitive application configuration separately from container images.

**Purpose:**
- Keep application configuration outside container images.
- Avoid hardcoding non-sensitive configuration in deployment manifests.
- Provide configuration to application containers through Kubernetes resources.
- Make configuration management easier.

ConfigMaps were configured for the application components requiring non-sensitive environment settings.

## 5. Kubernetes Secrets Management

Configured Kubernetes Secrets to manage sensitive application environment variables.

**Implementation:**
- Created Kubernetes Secrets for sensitive application configuration.
- Referenced Secrets in backend Deployment configuration.
- Kept sensitive values separate from application container images.
- Avoided hardcoding credentials directly into application deployment configuration.

**Security Note:** Kubernetes Secrets are base64-encoded by default, not automatically encrypted at rest. Production environments should enable encryption at rest and apply appropriate RBAC restrictions.

## 6. MongoDB StatefulSet Deployment

Deployed MongoDB using a Kubernetes StatefulSet.

StatefulSet was used to manage the database workload while maintaining a stable pod identity and association with persistent storage.

**MongoDB Configuration:**
- Workload: StatefulSet
- Database: MongoDB
- Namespace: `rent-a-ride`
- Persistent storage: `mongodb-pvc`

MongoDB database verification confirmed:

- 4 collections
- 21 documents

## 7. Persistent Volume and StorageClass

Configured persistent storage for MongoDB using a PersistentVolumeClaim.

**PVC Configuration:**

| Property | Value |
|---|---|
| PVC Name | `mongodb-pvc` |
| Namespace | `rent-a-ride` |
| Requested Storage | 2Gi |
| Access Mode | RWO |
| StorageClass | `standard` |
| Provisioner | `rancher.io/local-path` |
| PVC Status | Bound |

The PersistentVolumeClaim provided storage independently of the lifecycle of an individual MongoDB Pod.

**Important:** Local-path storage is tied to the underlying node's storage. It should not be treated as independent, highly available backup storage.

## 8. Application Communication

Established communication between the following application components:

**Frontend → Backend → MongoDB**

Kubernetes Services and application environment variables were configured to support internal service-to-service communication.

The backend used its configured MongoDB connection settings to connect to the database.

Application connectivity was verified successfully.

## 9. MongoDB Database Backup

Created a MongoDB database backup using `mongodump`.

The backup process included:

1. Connecting to the MongoDB database.
2. Exporting database data using `mongodump`.
3. Creating a compressed backup archive.
4. Preparing the archive for encryption.

Backup filename:

`rent-a-ride-task10.archive.gz.gpg`

## 10. Backup Compression and AES-256 Encryption

The MongoDB backup was compressed to reduce its storage size and then encrypted using AES-256.

**Security objectives:**
- Protect database backup contents.
- Prevent direct access to unencrypted database data.
- Preserve a portable backup independently of the EC2 instance.
- Keep the backup encrypted when stored in GitHub.

The encrypted archive was uploaded to the GitHub repository.

**Security Note:** Encryption passwords and keys must never be committed to GitHub. The encrypted archive should be retained with its decryption credentials stored separately and securely.

## 11. Backup Integrity Verification

Verified the backup through successful decryption and SHA256 checksum comparison.

Verification process:

1. Decrypted the encrypted backup archive.
2. Compared the SHA256 checksum of the original and decrypted backup.
3. Confirmed that both checksums matched.

**Result:** Backup integrity verification completed successfully.

## 12. Verification and Testing

The following implementation checks were completed:

| Component | Verification |
|---|---|
| Kubernetes Namespace | Verified |
| ConfigMaps | Verified |
| Kubernetes Secrets | Verified |
| MongoDB StatefulSet | Verified |
| MongoDB Pod | Verified |
| PersistentVolumeClaim | Bound |
| StorageClass | Verified |
| Application Communication | Successful |
| MongoDB Collections | 4 collections |
| MongoDB Documents | 21 documents |
| Database Backup | Created |
| Backup Encryption | AES-256 |
| Backup Decryption | Successful |
| SHA256 Integrity Check | Matched |
| GitHub Upload | Successful |

## 13. Challenges and Troubleshooting

### Issue 1: Application Configuration Management

**Challenge:** Application configuration needed to be managed separately from container images.

**Solution:** Implemented Kubernetes ConfigMaps for non-sensitive application configuration.

### Issue 2: Sensitive Data Management

**Challenge:** Sensitive application credentials needed to be stored securely instead of being hardcoded in deployment manifests.

**Solution:** Configured Kubernetes Secrets and referenced them in backend Deployments.

### Issue 3: MongoDB Data Persistence

**Challenge:** MongoDB data needed persistent storage beyond the lifecycle of individual Pods.

**Solution:** Deployed MongoDB using a StatefulSet and configured a PersistentVolumeClaim using the Kubernetes StorageClass.

### Issue 4: Database Backup and Security

**Challenge:** Database data needed a secure backup that could be preserved independently of the EC2 instance.

**Solution:** Created a compressed MongoDB backup, encrypted it using AES-256, verified decryption and SHA256 checksum integrity, and uploaded the encrypted archive to GitHub.

### Issue 5: Application Connectivity

**Challenge:** Frontend, backend and database services needed reliable communication within the Kubernetes cluster.

**Solution:** Configured Kubernetes Services, environment variables and database connection settings to establish service-to-service communication.

## 14. Best Practices

- Use ConfigMaps for non-sensitive application configuration.
- Use Kubernetes Secrets for sensitive values.
- Avoid committing credentials and encryption keys to Git.
- Use StatefulSets for stateful database workloads.
- Use PersistentVolumeClaims for database persistence.
- Verify PVC binding before relying on persistent storage.
- Create regular database backups.
- Encrypt database backups before external storage.
- Verify backup integrity after decryption.
- Store backup decryption credentials separately.
- Preserve PVCs during routine troubleshooting to avoid accidental data loss.

## 15. Result

Successfully implemented Kubernetes configuration management, Secrets, MongoDB StatefulSet deployment and persistent volume storage for Rent-a-Ride.

Established Frontend → Backend → MongoDB communication and verified database contents.

Created a compressed MongoDB backup, encrypted it using AES-256, verified its integrity through decryption and SHA256 checksum comparison, and uploaded the encrypted backup to GitHub.

**Task 10 Implementation Status: 100% Completed.**

Final documentation update and Pull Request into the `dev` branch were scheduled separately.