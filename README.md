# Transit Transportation System

TCSS 445 Database Systems Design, term project. Tin Le, Inderdeep Grewal.

A database for a regional transit system (light rail, bus rapid transit, ferries): routes and stops,
trip schedules, vehicles and their maintenance, crew shifts, spare parts, passengers, tickets, transit
cards and tap in / tap out fares. The web UI runs the 7 scenarios and 5 analytical queries from
`le_tin_Queries.sql` against the live MySQL database.

```
Browser (React UI, frontend/)  --fetch /api/...-->  Express API (backend/)  --mysql2-->  MySQL 8 (le_tin_db)
```

## What's in the repo

| Path | What it is |
|---|---|
| `db/le_tin_Queries.sql` | Every SQL statement for the project: creates `le_tin_db` and its 25 tables, the business-logic functions and triggers (BL-1 to BL-10), the sample data, the 7 scenarios and the 5 analytical queries. |
| `backend/` | Node.js + Express API. Each route runs one scenario or analytical query from the SQL file. |
| `backend/server.js` | Starts the server, mounts the routes, turns database errors into readable messages. |
| `backend/db.js` | MySQL connection pool (reads the login from `backend/.env`). |
| `backend/middleware.js` | Checks and cleans up the input for each scenario before it reaches the database. |
| `backend/scenario.js` | The 7 scenario routes (`/api/scenario/...`). |
| `backend/analytical.js` | The 5 analytical query routes (`/api/analytical/...`). |
| `frontend/` | React (Vite) UI. |
| `frontend/src/App.jsx` | Sidebar and page switching. |
| `frontend/src/pages/scenarios.jsx` | One page per scenario, S1 to S7. |
| `frontend/src/pages/analytics.jsx` | One page per analytical query, Q1 to Q5. |
| `frontend/src/api.js`, `useApi.js`, `components.jsx` | Code that calls the API, and the shared form / table pieces. |

## Requirements

- **MySQL 8.0** (Community Server), with **MySQL Workbench** or the `mysql` command-line client
- **Node.js 20 or newer** (includes `npm`)

## 1. Create the database

The SQL file creates the database itself (`le_tin_db`), so you don't need to make it first.
Running the file again drops and rebuilds everything, which is an easy way to reset the data.

**MySQL Workbench:** File > Open SQL Script > `db/le_tin_Queries.sql`, then Query > Execute All
(the lightning bolt icon). When it finishes, refresh the Schemas panel and `le_tin_db` appears.

**Command line:**

```
mysql -u root -p < db/le_tin_Queries.sql
```

Load the file with Workbench or the `mysql` client, not from Node. The triggers use `DELIMITER`,
which only those tools understand.

## 2. Start the backend (API)

```
cd backend
cp .env.example .env
```

On Windows, use `copy .env.example .env` instead of `cp`.

Open `backend/.env` and fill in your MySQL login:

```
PORT=3000
DB_HOST=localhost
DB_PORT=3306
DB_USER=root
DB_PASSWORD=your_mysql_password
DB_NAME=le_tin_db
```

Then install and run:

```
npm install
npm run dev
```

You should see `Express server listening on port 3000`. Check it by opening
http://localhost:3000/api/health in a browser: it should show `{"db":"connected"}`.

## 3. Start the frontend (UI)

In a second terminal, leaving the backend running:

```
cd frontend
npm install
npm run dev
```

Open http://localhost:5173. The sidebar should say **Connected to le_tin_db**.
The frontend forwards every `/api` request to the backend on port 3000 (set up in
`frontend/vite.config.js`), so both must be running.

## Using the UI

Every form starts filled in with values from the sample data, so you can just press the button to see
a result. Trips in the sample data run **Oct 1 to Nov 30, 2026**, which is why date fields default to
late November 2026.

| Page | What it does |
|---|---|
| S1 Check Available Routes | Trips through a stop (by name, mode and time), where the stop falls on the route, and transfers. |
| S2 Buy Spare Parts | Look up a part's stock and this year's usage, then order more. |
| S3 Find a Stop | Find a stop and the routes that serve it, or list a route's stops in order. |
| S4 Purchase a Ticket | Buy a ticket for one trip between two stops. Shows the fare. |
| S5 Find Available Mechanics | Mechanics who can work a maintenance task (right specialty, available, no clashing shift), then assign one. |
| S6 Purchase a Transit Card | Sign up a passenger, issue a card, then record a ride and see the discounted fare. |
| S7 Check Transit Type | Agency, hub stop, routes and vehicles in service for each transit type. |
| Q1 Vehicle Availability | Days each vehicle was out of service in a month, and its service cost. |
| Q2 Card vs. Ticket | Rides and stops traveled per week by card vs. ticket, per transit type. |
| Q3 Ride Distance | Average ride length per route, share of the route ridden, busiest stops. |
| Q4 Spare-Part Supply | Months of stock left per part based on last year's usage, by repair type. |
| Q5 Weekly Revenue | Average weekly fare revenue per route per month, card vs. ticket. |

The business rules are enforced by triggers in the database, not by the UI. When a rule is broken,
the trigger's message is shown in red on the page. Some ways to see it:

- S4: buy a ticket from stop 6 to stop 26 on trip 729. Stop 26 isn't on that route, so the purchase
  fails with BL-5.
- S6: enter existing passenger ID 1 and press Issue card. Passenger 1 already has a valid card, so it
  fails with BL-6.
- S6: tap in at stop 18 and tap out at stop 16. The tap out is before the tap in on the route, so it
  fails with BL-8.
- S5: press Assign until nobody is left. You'll get "No available mechanic".

## API reference

All routes return JSON. Times are `YYYY-MM-DD HH:MM`.

**Scenarios** (`/api/scenario`)

| | Route | Input |
|---|---|---|
| S1 | `GET /routes` | `stopName`, `mode` (Rail / Bus / Ferry), `from`, `to`, all optional |
| S2 | `GET /parts` | `search`, `asOf` |
| S2 | `POST /parts/purchase` | `idParts` or `partName`, `quantity` |
| S3 | `GET /stops` | `stopName`, or `routeNumber` / `idRoutes` |
| S4 | `POST /tickets/purchase` | `idPassenger`, `idTripScheduler`, `startStopId`, `endStopId`, `purchaseTime` (optional) |
| S5 | `GET /mechanics` | `taskId`, or `specialty` + `available` |
| S5 | `POST /mechanics/assign` | `taskId`, `idMaintenanceCrew` (optional, blank = least busy), `assignedTime` (optional) |
| S6 | `POST /card/purchase` | `idPassenger`, or `firstName` + `lastName` (+ `phoneNumber`); `discount` (optional), `purchaseTime` (optional) |
| S6 | `POST /card/ride` | `cardNumber`, `idTripScheduler`, `startStopId`, `endStopId`, `tapInTime` / `tapOutTime` (optional) |
| S7 | `GET /transit/type` | `name`, `now`, both optional |

**Analytical queries** (`/api/analytical`)

| | Route | Input (default) |
|---|---|---|
| Q1 | `GET /vehicle-availability` | `month` (2025-12-01) |
| Q2 | `GET /card-vs-ticket` | `asOf` (2026-11-25), `weeks` (8) |
| Q3 | `GET /ride-distance` | `topStops` (10) |
| Q4 | `GET /parts-supply` | `asOf` (2026-11-25) |
| Q5 | `GET /weekly-revenue` | `start` (2026-10-01), `end` (2026-11-24) |

`GET /api/health` reports whether the backend can reach the database.

## Troubleshooting

- **"Database not reachable" in the sidebar:** the backend isn't running, or the login in
  `backend/.env` is wrong. Open http://localhost:3000/api/health to see the exact error.
- **`ER_BAD_DB_ERROR: Unknown database 'le_tin_db'`:** step 1 hasn't been run yet.
- **`caching_sha2_password` / "public key retrieval" error:** your MySQL user uses MySQL 8's default
  login method, which the driver won't do over a plain local connection. Switch the user to the older
  method in Workbench or the `mysql` client:
  `ALTER USER 'root'@'localhost' IDENTIFIED WITH mysql_native_password BY 'your_mysql_password';`
- **A ticket purchase says the trip "already arrived":** sample trips are in Oct-Nov 2026, so set
  the purchase time to before the trip (the form's default already is).
- **Port 3000 or 5173 is taken:** change `PORT` in `backend/.env` (and the proxy target in
  `frontend/vite.config.js` to match), or run `npm run dev -- --port 5174` for the frontend.
