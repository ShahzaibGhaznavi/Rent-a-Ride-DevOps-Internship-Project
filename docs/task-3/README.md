
## 16. Docker containerization architecture

**Implementation:** Containerized the frontend, backend, and MongoDB using
Docker and Docker Compose.

Services:

- **Frontend:** Multi-stage build using Node.js 26 Alpine and unprivileged Nginx.
- **Backend:** Node.js 26 Alpine multi-stage container running as non-root.
- **MongoDB:** MongoDB 8.0 container.
- **Nginx:** Serves the frontend and proxies `/api/` requests to the backend.

Local endpoints:

| Service | URL / Port |
|---|---|
| Frontend | http://localhost:3001 |
| Backend API | http://localhost:3000 |
| MongoDB host port | 27018 |
| MongoDB container port | 27017 |

## 17. Docker prerequisites and startup

Install Docker Desktop and ensure its Docker Engine is running.

Create the root environment file from the example if it does not
already exist:

`cp .env.example .env`

Configure valid backend credentials and the public frontend Firebase
and Razorpay Key ID values in the environment files.

Build and start all services from the project root:

`docker compose up -d --build`

Check container status:

`docker compose ps`

View service logs:

`docker compose logs -f`

## 18. Docker networking and database connectivity

**Issue:** Containers cannot use `localhost` to communicate with other
services because each container has its own network environment.

**Solution:**

- The backend connects to MongoDB using the Compose service hostname
  `mongodb`.
- The MongoDB connection inside Docker is
  `mongodb://mongodb:27017/rent_a_ride`.
- The frontend Nginx configuration proxies `/api/` requests to
  `http://backend:3000/api/`.
- Docker Compose provides service-to-service networking.

The backend's Docker Compose environment overrides the local MongoDB URI
with the container network URI.

## 19. MongoDB persistent storage and seed data

**Issue:** Database records must remain available when containers are
recreated.

**Solution:**

- Configured the named Docker volume `mongodb_data` at `/data/db`.
- Added `mongo-init/01-seed.js` to initialize a fresh database.
- The seed script inserts five sample vehicles and fifteen masterdata
  records when their respective collections are empty.
- Existing collection records are not overwritten by the seed script.

MongoDB data is persisted independently of the MongoDB container.

**Important:** MongoDB initialization scripts run only when the database
is initialized with an empty data directory. Recreating a container with
an existing named volume does not automatically rerun these scripts.

Do not use `docker compose down -v` for routine cleanup because it removes
the Compose-managed named volume and its database data.

## 20. Frontend Nginx reverse proxy

**Issue:** The frontend browser needs to communicate with the backend
running in a separate container.

**Solution:**

Configured `client/nginx.conf` to:

- Serve the built React application.
- Support client-side routing using `try_files`.
- Forward `/api/` requests to the backend service.
- Preserve the relevant request headers.

The frontend can therefore access backend APIs through the same host
origin:

`http://localhost:3001/api/`

## 21. Docker verification and API testing

Check the status of all containers:

`docker compose ps`

Check MongoDB health:

`docker compose ps mongodb`

Test the backend vehicle API:

`curl -i http://localhost:3000/api/user/listAllVehicles`

Test the frontend Nginx API proxy:

`curl -i http://localhost:3001/api/user/listAllVehicles`

Both API requests returned HTTP 200 during testing.

Verified application behavior:

- Frontend loaded at `http://localhost:3001`.
- Five vehicle images were displayed.
- Booking form location dropdowns displayed options.
- Backend API was accessible directly and through the frontend Nginx proxy.
- Fresh MongoDB initialization inserted five vehicles and fifteen
  masterdata records.
- MongoDB reported a healthy container status.

## 22. Docker troubleshooting commands

Check service logs:

`docker compose logs backend`

`docker compose logs frontend`

`docker compose logs mongodb`

Rebuild and restart services:

`docker compose up -d --build`

Restart a specific service:

`docker compose restart backend`

Check running containers:

`docker compose ps`

Check MongoDB records:

`docker compose exec mongodb mongosh rent_a_ride --quiet --eval 'print("Vehicles: " + db.vehicles.countDocuments()); print("Masterdata: " + db.masterdatas.countDocuments());'`

Stop services without deleting persistent database storage:

`docker compose down`

**Important:** Do not use `docker compose down -v` unless intentional
database-volume deletion has been approved and the data has been backed up.

## 23. Known limitations and observations

- Razorpay payment completion has not been verified because valid
  Razorpay test credentials were not available.
- The frontend production build completes, but reports unresolved
  CSS/image asset references and a large JavaScript bundle warning.
- npm audit reported dependency vulnerabilities during the frontend
  build. They have not been automatically fixed.
- Actual third-party integrations require valid credentials supplied
  through private environment configuration.