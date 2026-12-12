# Troubleshooting and Setup Notes

This document summarizes setup issues, troubleshooting steps, configuration changes, and verification results from the Rent-a-Ride DevOps internship project.

---

## Task 1 – Repository Setup, Code Changes & Git Workflow

Established the personal GitHub repository and completed the initial project configuration, code changes, and Git workflow.

### Troubleshooting Highlights

| Area | Issue & Resolution |
|---|---|
| Backend installation instructions | Corrected the installation instructions to run `npm install` from the project root, where backend dependencies and scripts are defined. |
| Environment examples | Created root `.env.example` and `client/.env.example` files for backend and frontend configuration. |
| Razorpay frontend variable | Corrected the frontend environment variable to `VITE_RAZORPAY_KEY_ID` so Vite can expose the public Key ID to browser code. |
| Git ignore configuration | Removed `package-lock.json` ignore rules to allow npm lockfiles to be committed. |
| Secret protection | Ensured actual `.env` files and sensitive credentials remain excluded from Git. |
| Git branching strategy | Created and configured `main`, `dev`, `stg`, and `feature` branches. |
| Dependency installation | Installed project dependencies and inspected security warnings using `npm audit`. |

### Verification

- Frontend production build completed successfully.
- Changes committed and pushed to the feature branch.
- Pull Request #1 created targeting the `dev` branch.
- Pull Request #1 successfully merged into `dev`.
- Project README and troubleshooting documentation improved.

### Important Security Note

Only the public Razorpay Key ID belongs in frontend configuration. The Razorpay Secret must remain private on the backend. Never commit actual environment files or credentials.

**Detailed Documentation:** Task 1 documentation contains the configuration changes, setup instructions, and troubleshooting notes.

---

## Task 2 – Local Server Setup & Feature Deployment

Prepared the local Windows environment and successfully deployed the Rent-a-Ride application for development and testing.

### Troubleshooting Highlights

| Area | Issue & Resolution |
|---|---|
| Local MongoDB setup | Installed MongoDB Community Server and MongoDB Shell; configured and verified the local database connection. |
| Environment configuration | Created separate backend and frontend `.env` files using their respective examples and configured the required variables. |
| Application startup | Installed dependencies and successfully started backend and frontend development servers. |
| Sample test data | Added five sample vehicles and location records to MongoDB for application testing. |
| Vehicle listing and filtering | Fixed Redux vehicle data synchronization and empty-filter handling. |
| Checkout calculation | Corrected the total formula to `price * Days + 50 - discount`. |
| Checkout loading state | Fixed stale loading behavior and added cleanup for payment initialization and modal dismissal/failure paths. |
| Razorpay integration | Identified that actual payment testing requires valid Razorpay test credentials. |
| Production build | Successfully completed the Vite production build; documented unresolved asset references and large JavaScript bundle warnings. |

### Verification

- MongoDB ping returned `ok: 1`.
- Backend vehicle API returned HTTP 200.
- Frontend loaded successfully at `http://localhost:5173/`.
- Tested registration, login, vehicle listing, details, sorting, filtering, search, and checkout.
- Verified pickup/drop-off selection and required-field validation.
- Verified checkout total calculation and idle button state.
- Frontend production build completed successfully.

### Known Limitations

Actual Razorpay payment and booking completion were not tested because valid test credentials were unavailable.

**Detailed Documentation:** Task 2 documentation contains setup instructions, commands, implementation changes, and troubleshooting steps.

---

## Task 3 – Containerization of Rent-a-Ride Application

Containerized the Rent-a-Ride application using Docker and Docker Compose, with separate frontend, backend, and MongoDB services.

### Troubleshooting Highlights

| Area | Issue & Resolution |
|---|---|
| Docker architecture | Created multi-stage Dockerfiles for the React frontend and Node.js backend, with Nginx as the frontend runtime. |
| Docker prerequisites | Configured Docker Desktop and Docker Engine, prepared environment files, and started services using Docker Compose. |
| Backend–MongoDB connectivity | Configured Docker Compose networking and used `mongodb` as the database hostname inside the container network. |
| Frontend API communication | Configured Nginx reverse proxy to forward `/api/` requests to `http://backend:3000/api/`. |
| MongoDB persistence | Configured the `mongodb_data` named volume at `/data/db` to preserve database records. |
| MongoDB initialization | Added `mongo-init/01-seed.js` to insert five sample vehicles and fifteen masterdata records when the respective collections are empty. |
| Container health and troubleshooting | Used Docker Compose status, health checks, logs, and service restart commands to inspect and manage containers. |
| Data protection | Documented safe cleanup using `docker compose down` and warned against `docker compose down -v`, which removes the database volume. |

### Verification

- Successfully built and started all services using Docker Compose.
- MongoDB container health check passed.
- Frontend accessible at `http://localhost:3001/`.
- Backend API accessible at `http://localhost:3000/`.
- Backend vehicle API returned HTTP 200.
- Frontend Nginx reverse proxy returned HTTP 200.
- Verified five sample vehicles and fifteen masterdata records after fresh database initialization.
- Confirmed frontend vehicle images and booking form location dropdowns were displayed.
- Pull Request #3 successfully merged into the `dev` branch.

### Known Limitations

- Razorpay payment completion was not tested because valid test credentials were unavailable.
- Vite reported unresolved CSS/image asset references and a large JavaScript bundle warning.
- `npm audit` reported dependency vulnerabilities that were inspected but not automatically fixed.
- Third-party integrations require valid credentials through private environment configuration.

**GitHub PR:** [Pull Request #3](https://github.com/ShahzaibGhaznavi/Rent-a-Ride-DevOps-Internship-Project/pull/3)

**Detailed Documentation:** Task 3 documentation contains Docker configurations, networking, volume setup, verification commands, and troubleshooting procedures.

---

## Task 4 – Docker Network & Persistent Storage

### 4.1 Dedicated Docker Network Configuration

**Detailed Documentation:** [Task 4 README](../task-4/README.md)

| Issue / Challenge | Solution / Verification |
|---|---|
| Container-to-Container Communication | Created a dedicated Docker bridge network named `rent-a-ride-network`. |
| Backend Cannot Connect to MongoDB | Used the Docker service hostname `mongodb` on port 27017. |
| Frontend Cannot Reach Backend | Configured Nginx to forward API requests to the backend service on port 3000. |
| Network Connectivity Verification | Inspected the custom network and confirmed all three containers were connected. |

**Security Note:** Docker bridge network isolation does not provide encryption by itself.

### 4.2 Explicit MongoDB Volume Configuration

**Detailed Documentation:** [Task 4 README](../task-4/README.md)

| Issue / Challenge | Solution / Verification |
|---|---|
| MongoDB Data Loss During Container Recreation | Configured a named volume `rent-a-ride_mongodb_data` mounted at `/data/db`. |
| Existing Volume Not Reused | Explicitly assigned the existing volume name in Docker Compose. |
| Persistent Storage Verification | Used `docker volume inspect` to confirm the existing volume was reused. |

### 4.3 Docker Network, Application & Persistence Verification

**Detailed Documentation:** [Task 4 README](../task-4/README.md)

| Verification Area | Result |
|---|---|
| Container Status | Frontend, backend, and MongoDB running; MongoDB healthy. |
| Docker Network | All three containers connected to `rent-a-ride-network`. |
| MongoDB Volume | Existing named volume successfully preserved. |
| Backend API | HTTP 200. |
| Frontend Nginx API Proxy | HTTP 200; same five vehicle records returned. |
| Database Persistence | Collection counts remained unchanged after MongoDB restart. |

**Database Records Before and After Restart:**

| Collection | Records |
|---|---:|
| vehicles | 5 |
| users | 1 |
| masterdatas | 15 |
| bookings | 0 |

### 4.4 Troubleshooting and Safe Cleanup

**Detailed Documentation:** [Task 4 README](../task-4/README.md)

| Issue / Challenge | Solution / Verification |
|---|---|
| Docker Network Connectivity Issues | Inspected `rent-a-ride-network` to verify container connections. |
| MongoDB Volume Verification | Inspected `rent-a-ride_mongodb_data` using Docker volume commands. |
| Database Persistence Verification | Compared MongoDB collection counts before and after container restart. |
| Safe MongoDB Restart | Used `docker compose restart mongodb` without removing persistent storage. |
| Safe Application Cleanup | Used `docker compose down` without `-v` to retain database data. |

**Important:** Avoid `docker compose down -v` during routine cleanup because it removes Compose-managed volumes and can delete MongoDB data.

---

## Task 5 – Multi-Stage Docker Builds & Image Registries

### 5.1 Multi-Stage Docker Builds and Non-Root Containers

**Detailed Documentation:** [Task 5 README](../task-5/README.md)

| Issue / Challenge | Solution / Verification |
|---|---|
| Frontend Container Fails to Start | Configured unprivileged Nginx to listen on port 8080 and mapped host port 3001 to container port 8080. |
| Backend Permission Denied | Applied `node:node` ownership to application files and dependencies and configured `USER node`. |
| Docker Image Build Fails | Validated Compose configuration and rebuilt frontend/backend images. |
| Non-Root Runtime Verification | Verified backend runs as `node` and frontend runs as `nginx`. |
| Full-Stack Connectivity | Tested frontend, backend API, and Nginx proxy endpoints; all returned HTTP 200. |
| Docker Rootless Mode Clarification | Distinguished non-root application containers from rootless Docker daemon mode. |

**Security Note:** Non-root container execution does not mean the Docker daemon is running in rootless mode.

### 5.2 Publishing and Pulling Images from Registries

**Detailed Documentation:** [Task 5 README](../task-5/README.md)

| Issue / Challenge | Solution / Verification |
|---|---|
| Docker Hub Authentication Failed | Refreshed registry authentication using `docker logout` and `docker login`. |
| GHCR Authentication Failed | Used a GitHub Personal Access Token with the required `read:packages` or `write:packages` permissions. |
| AWS ECR Authentication Failed | Verified AWS identity and region, then refreshed ECR login credentials. |
| ECR Scan Findings Unavailable | Recorded that scan-on-push was enabled, but scan findings were unavailable during verification. |
| npm Dependency Vulnerabilities | Documented dependency vulnerabilities and deprecated packages without forcing potentially breaking upgrades. |
| Frontend Build Warnings | Recorded unresolved asset references and large JavaScript bundle warnings for future maintenance. |

**Verification:** Backend and frontend images were published with the `task5` tag to Docker Hub, GHCR, and AWS ECR.

**Important:** Scan-on-push configuration does not prove that a completed vulnerability scan returned clean results.

---

## Task 6 – Docker Compose Orchestration & Container Management

**Detailed Documentation:** [Task 6 README](../task-6/README.md)

### Troubleshooting Highlights

| Issue / Challenge | Solution / Verification |
|---|---|
| Application Images Not Available Locally | Pulled pre-built frontend and backend images using `docker compose pull`. |
| Services Not Starting Properly | Checked service dependencies, health status, and container logs. |
| Backend Cannot Connect to MongoDB | Used the Docker Compose service hostname `mongodb` instead of `localhost`. |
| Frontend or Backend API Not Responding | Tested frontend, backend API, and Nginx proxy endpoints using `curl`. |
| Frontend Cannot Reach Backend | Verified Nginx proxy routing and Docker network connectivity using `rent-a-ride-network`. |
| Container Keeps Restarting | Inspected container status, restart count, and application logs. |
| Container Healthcheck Reports Unhealthy | Inspected Docker healthcheck results and service logs. |
| Database Data Protection | Used `docker compose down` without `-v` to preserve the MongoDB named volume. |

### Verification

- Frontend, backend, and MongoDB services checked through Docker Compose.
- Frontend and API endpoints returned HTTP 200.
- MongoDB persistent volume retained across container recreation.

**Important:** Avoid `docker compose down -v` during routine cleanup because it removes the Compose-managed MongoDB volume.

---

## Task 7 – Jenkins CI/CD Pipeline & Runtime Verification

**Detailed Documentation:** [Task 7 README](../task-7/README.md)

### Troubleshooting Highlights

| Issue / Challenge | Solution / Verification |
|---|---|
| Docker Compose v2 Unavailable | Installed Docker Compose v2 on the EC2 instance. |
| Environment Configuration | Created `.env` from `.env.example` and restricted file permissions. |
| Incorrect Docker Image Tags | Updated Compose image references from Task 5 tags to Task 7 tags. |
| Docker Permission Issues | Used `sudo` for Docker commands where required. |
| GitHub Webhook Integration | Verified webhook ping with HTTP 200 and automatic Jenkins Build #3 trigger. |
| Jenkins Pipeline Verification | Confirmed Jenkins Build #3 completed successfully. |
| Docker Runtime Verification | Checked MongoDB, backend, and frontend container health using Docker Compose. |
| Frontend Availability | Verified frontend returned HTTP 200 on localhost port 3001. |
| Backend API Through NGINX | Verified `/api/user/listAllVehicles` returned HTTP 200 through the frontend proxy. |

### Known Limitations

- Firebase, Razorpay, email, and Cloudinary integrations still require valid credentials.
- HTTP 200 confirms basic availability, not complete application workflows.
- Jenkins builds and publishes images; production deployment is not automated.

### Useful Commands

```bash
sudo docker compose ps
sudo docker images
sudo docker compose logs --tail=50
sudo systemctl status jenkins
```

---

## Task 8 – Jenkins CI/CD Deployment Troubleshooting

**Detailed Documentation:** [Task 8 README](../task-8/README.md)

### Troubleshooting Highlights

| Issue / Challenge | Solution / Verification |
|---|---|
| Docker Permission Denied | Added the Ubuntu user to the Docker group and reconnected SSH. |
| Container Status Verification | Used `docker ps` and `docker compose ps` to check container status and health. |
| Container Troubleshooting | Inspected frontend, backend, and MongoDB logs using `docker logs`. |
| Backend API Verification | Tested the backend API using `curl` and confirmed HTTP 200. |
| Nginx Reverse Proxy Verification | Tested frontend API routing to the backend and confirmed HTTP 200. |
| Public Application Access | Verified EC2 Security Group inbound access on TCP port 3001. |
| MongoDB Data Persistence | Used a named Docker volume and avoided `docker compose down -v` to prevent accidental data deletion. |
| Credentials Protection | Kept sensitive environment variables outside GitHub and stored them in the EC2 environment file. |

---

## Task 9 – Kubernetes Deployment on AWS EC2 Using Kind

**Detailed Documentation:** [Task 9 README](../task-9/README.md)

### Troubleshooting Highlights

- **Backend JWT Authentication Error:** Backend failed with `secretOrPrivateKey must have a value` because JWT environment variables were missing. Created `backend-secrets` Kubernetes Secret and referenced it in the backend Deployment.
- **MongoDB Startup Dependency:** Backend required MongoDB connectivity before starting. Updated startup logic using async/await to wait for a successful database connection.
- **MongoDB Probe Timeout:** MongoDB health probes encountered startup timeouts. Increased probe timeouts to allow sufficient database initialization time.
- **Frontend–Backend Communication:** Configured a backend ClusterIP Service and Nginx reverse proxy. Verified API communication with HTTP 200 and five vehicle records.
- **External Frontend Access:** Mapped Kind NodePort `30080` to EC2 host port `8080` and configured the Security Group inbound rule.
- **MongoDB Initialization and Persistence:** Used `mongodb-init` ConfigMap for initialization scripts and a 2Gi PVC for persistent database storage. Verified PVC status as Bound.
- **Application Verification:** Confirmed frontend homepage, backend health endpoint, and reverse-proxy API returned HTTP 200.

---

## Task 10 – Kubernetes ConfigMaps, Secrets & Persistent Volume Storage

**Detailed Documentation:** [Task 10 README](../task-10/README.md)

### Troubleshooting Highlights

- **Application Configuration Management:** Implemented Kubernetes ConfigMaps to manage application configuration separately from container images.
- **Sensitive Data Management:** Configured Kubernetes Secrets to avoid hardcoding credentials and referenced them in backend Deployments.
- **MongoDB Data Persistence:** Configured a StatefulSet, 2Gi PersistentVolumeClaim (PVC), and `standard` StorageClass to preserve database data across Pod lifecycle changes.
- **Database Backup and Encryption:** Created a compressed MongoDB backup using `mongodump` and applied AES-256 encryption.
- **Backup Integrity Verification:** Successfully decrypted the backup and verified its integrity by comparing SHA256 checksums.
- **Application Connectivity:** Established Frontend → Backend → MongoDB communication through Kubernetes Services and environment configuration.

---

## Task 11 – Kubernetes Deployment, Resource Management & Auto Scaling with Kind

**Detailed Documentation:** [Task 11 README](../task-11/README.md)

### Troubleshooting Highlights

- **Kind Image Availability:** Host Docker images and credentials were not automatically available inside Kind. Pulled ECR images, loaded them into the Kind cluster, and configured `imagePullPolicy: IfNotPresent`.
- **Metrics Server TLS Verification:** Metrics Server encountered kubelet certificate SAN verification errors. Applied `--kubelet-insecure-tls` as a lab-only workaround.
- **HPA Metrics Unavailable:** HPA could not obtain resource metrics. Installed and verified Metrics Server and configured CPU requests for the backend.
- **Port-Forward Connection Failure:** Application connectivity tests failed when port-forward processes were not running. Restarted port-forwarding and repeated HTTP verification.
- **HPA Autoscaling Verification:** Verified backend scaling from 1 to 2 replicas under load and back to 1 after the load decreased.
- **Load Testing:** Apache Benchmark completed 2,000 requests with concurrency of 40, zero failed requests, and 38.72 requests per second.

---

## Task 12 – Kubernetes Deployment Troubleshooting

**Detailed Documentation:** [Task 12 README](../task-12/README.md)

### Troubleshooting Highlights

- **Metrics Server Metrics Unavailable:** Installed Metrics Server and applied a lab-only `--kubelet-insecure-tls` workaround to retrieve Kubernetes resource metrics.
- **Traefik Helm Service Configuration:** Corrected the Helm value to `service.spec.type=ClusterIP`.
- **Traefik Node Selector Type Error:** Used `--set-string` to provide the node selector label as a string.
- **HPA Metrics and Scaling:** Verified Metrics Server metrics, generated temporary CPU load, and confirmed backend scaling from 1 to 3 replicas, followed by scale-down to 1.
- **HPA Scale-Down Delay:** Monitored HPA stabilization and scaling behavior using `kubectl get hpa --watch`.
- **Application and Ingress Verification:** Tested frontend, backend health, and vehicles API endpoints through local and public access. All tested endpoints returned HTTP 200 OK, and backend health confirmed MongoDB connectivity.

---