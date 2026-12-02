-- Transit Transportation System - schema (MySQL 8)
-- Run order: schema.sql -> seed.sql -> queries.sql
-- 19 entities

DROP DATABASE IF EXISTS le_tin_db;
CREATE DATABASE le_tin_db;
USE le_tin_db;

-- ---------- Riders and fares ----------

CREATE TABLE TransitType (
  transit_type_id INT AUTO_INCREMENT PRIMARY KEY,
  name            VARCHAR(30)   NOT NULL UNIQUE,      -- Bus, Light Rail, Ferry
  base_fare       DECIMAL(6,2)  NOT NULL CHECK (base_fare >= 0)
);

CREATE TABLE FareType (
  fare_type_id  INT AUTO_INCREMENT PRIMARY KEY,
  name          VARCHAR(30)  NOT NULL UNIQUE,         -- Adult, Youth, Senior, Disabled
  discount_pct  DECIMAL(5,2) NOT NULL DEFAULT 0 CHECK (discount_pct BETWEEN 0 AND 100)
);

CREATE TABLE Rider (
  rider_id      INT AUTO_INCREMENT PRIMARY KEY,
  first_name    VARCHAR(50)  NOT NULL,
  last_name     VARCHAR(50)  NOT NULL,
  email         VARCHAR(100) UNIQUE,
  phone         VARCHAR(20),
  fare_type_id  INT NOT NULL,
  created_at    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (fare_type_id) REFERENCES FareType(fare_type_id)
);

-- ---------- Network: routes, stops, schedules ----------

CREATE TABLE Stop (
  stop_id    INT AUTO_INCREMENT PRIMARY KEY,
  name       VARCHAR(100) NOT NULL,
  area       VARCHAR(50),                             -- neighborhood / city
  latitude   DECIMAL(9,6),
  longitude  DECIMAL(9,6)
);

CREATE TABLE Route (
  route_id         INT AUTO_INCREMENT PRIMARY KEY,
  route_code       VARCHAR(10)  NOT NULL UNIQUE,      -- e.g. 574, 1 Line, FAUN-VASH
  name             VARCHAR(100) NOT NULL,
  transit_type_id  INT NOT NULL,
  is_active        BOOLEAN NOT NULL DEFAULT TRUE,
  FOREIGN KEY (transit_type_id) REFERENCES TransitType(transit_type_id)
);

-- which stops a route serves, in order. dist/minutes are cumulative from the
-- first stop, so distance between two stops = ABS(a.dist_from_start_km - b.dist_from_start_km)
CREATE TABLE RouteStop (
  route_id            INT NOT NULL,
  stop_id             INT NOT NULL,
  stop_order          INT NOT NULL CHECK (stop_order >= 1),
  dist_from_start_km  DECIMAL(6,2) NOT NULL CHECK (dist_from_start_km >= 0),
  minutes_from_start  INT NOT NULL CHECK (minutes_from_start >= 0),
  PRIMARY KEY (route_id, stop_id),
  UNIQUE (route_id, stop_order),
  FOREIGN KEY (route_id) REFERENCES Route(route_id),
  FOREIGN KEY (stop_id)  REFERENCES Stop(stop_id)
);

-- ---------- Fleet ----------

CREATE TABLE VehicleType (
  vehicle_type_id  INT AUTO_INCREMENT PRIMARY KEY,
  name             VARCHAR(50) NOT NULL UNIQUE,       -- 40ft Diesel Bus, Articulated Bus, LRV, Passenger Ferry
  transit_type_id  INT NOT NULL,
  capacity         INT NOT NULL CHECK (capacity > 0),
  FOREIGN KEY (transit_type_id) REFERENCES TransitType(transit_type_id)
);

CREATE TABLE Vehicle (
  vehicle_id       INT AUTO_INCREMENT PRIMARY KEY,
  fleet_number     VARCHAR(20) NOT NULL UNIQUE,
  vehicle_type_id  INT NOT NULL,
  year_built       INT,
  status           ENUM('In Service','In Maintenance','Retired') NOT NULL DEFAULT 'In Service',
  FOREIGN KEY (vehicle_type_id) REFERENCES VehicleType(vehicle_type_id)
);

CREATE TABLE Schedule (
  schedule_id     INT AUTO_INCREMENT PRIMARY KEY,
  route_id        INT NOT NULL,
  vehicle_id      INT NOT NULL,
  day_type        ENUM('Weekday','Saturday','Sunday') NOT NULL,
  departure_time  TIME NOT NULL,                      -- departure from stop_order 1
  UNIQUE (route_id, day_type, departure_time),
  FOREIGN KEY (route_id)   REFERENCES Route(route_id),
  FOREIGN KEY (vehicle_id) REFERENCES Vehicle(vehicle_id)
);

-- ---------- Fare media and rides ----------

CREATE TABLE TransitCard (
  card_id       INT AUTO_INCREMENT PRIMARY KEY,
  card_number   CHAR(16) NOT NULL UNIQUE,
  rider_id      INT NULL,                             -- NULL = anonymous card
  fare_type_id  INT NOT NULL,
  balance       DECIMAL(8,2) NOT NULL DEFAULT 0 CHECK (balance >= 0),
  status        ENUM('Active','Blocked','Expired') NOT NULL DEFAULT 'Active',
  issued_date   DATE NOT NULL,
  FOREIGN KEY (rider_id)     REFERENCES Rider(rider_id),
  FOREIGN KEY (fare_type_id) REFERENCES FareType(fare_type_id)
);

CREATE TABLE Ticket (
  ticket_id        INT AUTO_INCREMENT PRIMARY KEY,
  rider_id         INT NULL,                          -- NULL = bought at a machine
  fare_type_id     INT NOT NULL,
  route_id         INT NOT NULL,
  origin_stop_id   INT NOT NULL,
  dest_stop_id     INT NOT NULL,
  price            DECIMAL(6,2) NOT NULL CHECK (price >= 0),
  discount_amount  DECIMAL(6,2) NOT NULL DEFAULT 0 CHECK (discount_amount >= 0),
  purchase_time    DATETIME NOT NULL,
  status           ENUM('Unused','Used','Expired') NOT NULL DEFAULT 'Unused',
  CHECK (origin_stop_id <> dest_stop_id),
  FOREIGN KEY (rider_id)       REFERENCES Rider(rider_id),
  FOREIGN KEY (fare_type_id)   REFERENCES FareType(fare_type_id),
  FOREIGN KEY (route_id, origin_stop_id) REFERENCES RouteStop(route_id, stop_id),
  FOREIGN KEY (route_id, dest_stop_id)   REFERENCES RouteStop(route_id, stop_id)
);

-- one row per ride. paid with exactly one of: a card or a ticket
CREATE TABLE Trip (
  trip_id          INT AUTO_INCREMENT PRIMARY KEY,
  card_id          INT NULL,
  ticket_id        INT NULL UNIQUE,                   -- a ticket can only be used once
  vehicle_id       INT NOT NULL,
  route_id         INT NOT NULL,
  origin_stop_id   INT NOT NULL,
  dest_stop_id     INT NOT NULL,
  board_time       DATETIME NOT NULL,
  fare_charged     DECIMAL(6,2) NOT NULL CHECK (fare_charged >= 0),   -- after discount
  discount_amount  DECIMAL(6,2) NOT NULL DEFAULT 0 CHECK (discount_amount >= 0),
  CHECK ((card_id IS NOT NULL) + (ticket_id IS NOT NULL) = 1),
  CHECK (origin_stop_id <> dest_stop_id),
  FOREIGN KEY (card_id)    REFERENCES TransitCard(card_id),
  FOREIGN KEY (ticket_id)  REFERENCES Ticket(ticket_id),
  FOREIGN KEY (vehicle_id) REFERENCES Vehicle(vehicle_id),
  FOREIGN KEY (route_id, origin_stop_id) REFERENCES RouteStop(route_id, stop_id),
  FOREIGN KEY (route_id, dest_stop_id)   REFERENCES RouteStop(route_id, stop_id),
  INDEX idx_trip_board_time (board_time)
);

CREATE TABLE CardTransaction (
  txn_id    INT AUTO_INCREMENT PRIMARY KEY,
  card_id   INT NOT NULL,
  txn_type  ENUM('Purchase','Load','Fare') NOT NULL,
  amount    DECIMAL(8,2) NOT NULL,                    -- + for Purchase/Load, - for Fare
  txn_time  DATETIME NOT NULL,
  trip_id   INT NULL,                                 -- set when txn_type = 'Fare'
  CHECK ((txn_type = 'Fare') = (trip_id IS NOT NULL)),
  FOREIGN KEY (card_id) REFERENCES TransitCard(card_id),
  FOREIGN KEY (trip_id) REFERENCES Trip(trip_id)
);

-- ---------- Maintenance ----------

CREATE TABLE Specialty (
  specialty_id  INT AUTO_INCREMENT PRIMARY KEY,
  name          VARCHAR(50) NOT NULL UNIQUE           -- Diesel Engine, Electrical, Brakes, Marine Propulsion, HVAC
);

CREATE TABLE Mechanic (
  mechanic_id   INT AUTO_INCREMENT PRIMARY KEY,
  first_name    VARCHAR(50) NOT NULL,
  last_name     VARCHAR(50) NOT NULL,
  specialty_id  INT NOT NULL,
  hire_date     DATE NOT NULL,
  is_active     BOOLEAN NOT NULL DEFAULT TRUE,
  FOREIGN KEY (specialty_id) REFERENCES Specialty(specialty_id)
);

CREATE TABLE MaintenanceTask (
  task_id       INT AUTO_INCREMENT PRIMARY KEY,
  vehicle_id    INT NOT NULL,
  specialty_id  INT NOT NULL,                         -- specialty the job needs
  mechanic_id   INT NULL,                             -- NULL until assigned
  description   VARCHAR(255) NOT NULL,
  priority      ENUM('Low','Medium','High','Critical') NOT NULL DEFAULT 'Medium',
  status        ENUM('Open','In Progress','Waiting on Parts','Completed') NOT NULL DEFAULT 'Open',
  opened_at     DATETIME NOT NULL,
  closed_at     DATETIME NULL,
  CHECK (closed_at IS NULL OR closed_at >= opened_at),
  CHECK ((status = 'Completed') = (closed_at IS NOT NULL)),
  FOREIGN KEY (vehicle_id)   REFERENCES Vehicle(vehicle_id),
  FOREIGN KEY (specialty_id) REFERENCES Specialty(specialty_id),
  FOREIGN KEY (mechanic_id)  REFERENCES Mechanic(mechanic_id)
);

CREATE TABLE Supplier (
  supplier_id   INT AUTO_INCREMENT PRIMARY KEY,
  name          VARCHAR(100) NOT NULL UNIQUE,
  contact_email VARCHAR(100),
  phone         VARCHAR(20),
  lead_days     INT NOT NULL DEFAULT 7 CHECK (lead_days >= 0)
);

CREATE TABLE Part (
  part_id        INT AUTO_INCREMENT PRIMARY KEY,
  part_number    VARCHAR(30)  NOT NULL UNIQUE,
  name           VARCHAR(100) NOT NULL,
  unit_cost      DECIMAL(8,2) NOT NULL CHECK (unit_cost >= 0),
  qty_in_stock   INT NOT NULL DEFAULT 0 CHECK (qty_in_stock >= 0),
  reorder_level  INT NOT NULL DEFAULT 5 CHECK (reorder_level >= 0),
  supplier_id    INT NOT NULL,                        -- preferred supplier
  FOREIGN KEY (supplier_id) REFERENCES Supplier(supplier_id)
);

CREATE TABLE PartOrder (
  order_id       INT AUTO_INCREMENT PRIMARY KEY,
  part_id        INT NOT NULL,
  supplier_id    INT NOT NULL,
  task_id        INT NULL,                            -- NULL = restock, not for a specific job
  quantity       INT NOT NULL CHECK (quantity > 0),
  order_date     DATE NOT NULL,
  received_date  DATE NULL,
  status         ENUM('Ordered','Received','Cancelled') NOT NULL DEFAULT 'Ordered',
  CHECK (received_date IS NULL OR received_date >= order_date),
  FOREIGN KEY (part_id)     REFERENCES Part(part_id),
  FOREIGN KEY (supplier_id) REFERENCES Supplier(supplier_id),
  FOREIGN KEY (task_id)     REFERENCES MaintenanceTask(task_id)
);
