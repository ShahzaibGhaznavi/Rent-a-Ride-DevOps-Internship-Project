## 24. Dedicated Docker Network Configuration (Task 4)

**Requirement:** Frontend, backend, and MongoDB containers must communicate through a dedicated Docker network.

**Implementation:**
- Created a custom Docker bridge network named `rent-a-ride-network`.
- Connected all three Compose services to this network.
- Backend communicates with MongoDB through the Docker service hostname `mongodb` on port `27017`.
- Frontend Nginx forwards API requests to the backend service on port `3000`.

**Network configuration:**

```yaml
networks:
  rent_a_ride_network:
    name: rent-a-ride-network
    driver: bridge
```

**Verification:**

`docker network inspect rent-a-ride-network`

All three containers were confirmed connected to the custom network.

**Security note:** The dedicated bridge network provides isolation from unrelated Docker networks. It does not provide encryption by itself; application authentication and secure credentials are still required.

## 25. Explicit MongoDB Volume Configuration (Task 4)

**Requirement:** Database records must survive container restarts and recreation.

**Implementation:**
- Configured the named volume `rent-a-ride_mongodb_data`.
- Mounted the volume at MongoDB's `/data/db` directory.
- Explicitly assigned the existing volume name in Docker Compose to preserve previously stored database records.

**Volume configuration:**

```yaml
volumes:
  mongodb_data:
    name: rent-a-ride_mongodb_data
```

**Verification:**

`docker volume inspect rent-a-ride_mongodb_data`

The existing volume was successfully reused.

## 26. Docker Network, Application, and Persistence Verification (Task 4)

**Container status:**

`docker compose ps`

- Frontend: Running.
- Backend: Running.
- MongoDB: Running and healthy.

**Network verification:**

`docker network inspect rent-a-ride-network`

Confirmed that frontend, backend, and MongoDB were connected to the custom bridge network.

**Volume verification:**

`docker volume inspect rent-a-ride_mongodb_data`

Confirmed that the existing named MongoDB volume was preserved.

**API connectivity:**

Backend API:

`curl -i http://localhost:3000/api/user/listAllVehicles`

Frontend Nginx proxy:

`curl -i http://localhost:3001/api/user/listAllVehicles`

Both endpoints returned HTTP 200 and the same five vehicle records.

**Database persistence test:**

Before restarting MongoDB, the following collection counts were recorded:

| Collection | Records |
|---|---:|
| vehicles | 5 |
| users | 1 |
| masterdatas | 15 |
| bookings | 0 |

Restarted MongoDB using:

`docker compose restart mongodb`

After the restart, all collection counts remained unchanged:

| Collection | Records |
|---|---:|
| vehicles | 5 |
| users | 1 |
| masterdatas | 15 |
| bookings | 0 |

**Result:** Database persistence was successfully verified after the MongoDB container restart. No database records were deleted.

## 27. Task 4 Troubleshooting and Safe Cleanup

Check custom network connections:

`docker network inspect rent-a-ride-network`

Check persistent volume details:

`docker volume inspect rent-a-ride_mongodb_data`

Check MongoDB collection counts:

`docker exec rent-a-ride-mongodb mongosh rent_a_ride --quiet --eval 'db.getCollectionNames().forEach(c => print(c + ": " + db.getCollection(c).countDocuments()))'`

Restart MongoDB without deleting its volume:

`docker compose restart mongodb`

Stop services while retaining persistent database storage:

`docker compose down`

**Important:** Never use `docker compose down -v` for routine cleanup. It removes Compose-managed volumes and can permanently delete database data.
