-- =====================================================================
-- TCSS 445 Term Project - Transit Transportation System
-- File: le_tin_Queries.sql      Database: le_tin_db      Target: MySQL 8.0
-- Generated from the ER design (Workbench model): every table, column,
-- primary key, unique key and foreign key matches the diagram 1 to 1.
--   1. CREATE DATABASE / CREATE TABLE (keys, FK actions, CHECKs)
--   2. Business logic (functions + triggers)
--   3. Sample data (maintenance Nov 2025 - Nov 2026, trips and rides Oct - Nov 2026)
--   4. The 7 scenarios
--   5. The 5 analytical queries
-- =====================================================================
DROP DATABASE IF EXISTS le_tin_db;
CREATE DATABASE le_tin_db DEFAULT CHARACTER SET utf8mb4;
USE le_tin_db;

-- =====================================================================
-- 1. TABLES
--    Referential actions: ON UPDATE CASCADE everywhere. ON DELETE CASCADE
--    for rows that can't exist without their parent (junction rows,
--    inspection record, tap out), SET NULL for optional links, RESTRICT for
--    history we don't want to lose (trips, tickets, taps, tasks).
-- =====================================================================
-- -----------------------------------------------------
-- Table `AccidentHistory`
-- -----------------------------------------------------
CREATE TABLE `AccidentHistory` (
  `idAccidentHistory` INT NOT NULL,
  `incidentType` VARCHAR(45) NOT NULL,
  `time` DATETIME NOT NULL,
  PRIMARY KEY (`idAccidentHistory`)
) ENGINE = InnoDB;

-- -----------------------------------------------------
-- Table `MaintenanceCrew`
-- -----------------------------------------------------
CREATE TABLE `MaintenanceCrew` (
  `idMaintenanceCrew` INT NOT NULL,
  `firstName` VARCHAR(45) NOT NULL,
  `lastName` VARCHAR(45) NOT NULL,
  `specialty` VARCHAR(45) NOT NULL,
  `availability` TINYINT NOT NULL DEFAULT 1,
  PRIMARY KEY (`idMaintenanceCrew`),
  CONSTRAINT `chk_MaintenanceCrew_1` CHECK (`availability` IN (0, 1))
) ENGINE = InnoDB;

-- -----------------------------------------------------
-- Table `Operator`
-- -----------------------------------------------------
CREATE TABLE `Operator` (
  `idOperator` INT NOT NULL,
  `firstName` VARCHAR(45) NOT NULL,
  `lastName` VARCHAR(45) NOT NULL,
  `licenceNumber` VARCHAR(30) NOT NULL,
  `dateHired` DATETIME NULL,
  `status` VARCHAR(45) NOT NULL DEFAULT 'Active',
  `role` VARCHAR(45) NULL,
  PRIMARY KEY (`idOperator`),
  UNIQUE INDEX `licenceNumber_UNIQUE` (`licenceNumber` ASC),
  CONSTRAINT `chk_Operator_1` CHECK (`status` IN ('Active', 'On Leave', 'Inactive'))
) ENGINE = InnoDB;

-- -----------------------------------------------------
-- Table `Parts`
-- -----------------------------------------------------
CREATE TABLE `Parts` (
  `idParts` INT NOT NULL,
  `name` VARCHAR(45) NOT NULL,
  `cost` DECIMAL(10,2) NOT NULL,
  `quantity` INT NOT NULL,
  `quantityLastBought` INT NULL,
  PRIMARY KEY (`idParts`),
  CONSTRAINT `chk_Parts_1` CHECK (`cost` >= 0),
  CONSTRAINT `chk_Parts_2` CHECK (`quantity` >= 0),
  CONSTRAINT `chk_Parts_3` CHECK (`quantityLastBought` IS NULL OR `quantityLastBought` > 0)
) ENGINE = InnoDB;

-- -----------------------------------------------------
-- Table `Passenger`
-- -----------------------------------------------------
CREATE TABLE `Passenger` (
  `idPassenger` INT NOT NULL AUTO_INCREMENT,
  `firstName` VARCHAR(45) NOT NULL,
  `lastName` VARCHAR(45) NOT NULL,
  `phoneNumber` VARCHAR(20) NULL,
  PRIMARY KEY (`idPassenger`),
  UNIQUE INDEX `phoneNumber_UNIQUE` (`phoneNumber` ASC)
) ENGINE = InnoDB;

-- -----------------------------------------------------
-- Table `Stops`
-- -----------------------------------------------------
CREATE TABLE `Stops` (
  `idStops` INT NOT NULL,
  `stationName` VARCHAR(100) NOT NULL,
  `latitude` DECIMAL(9,6) NOT NULL,
  `longitude` DECIMAL(9,6) NOT NULL,
  `availability` TINYINT NOT NULL DEFAULT 1,
  `condition` VARCHAR(45) NULL,
  `transitTerrain` VARCHAR(45) NULL,
  PRIMARY KEY (`idStops`),
  CONSTRAINT `chk_Stops_1` CHECK (`latitude` BETWEEN -90 AND 90),
  CONSTRAINT `chk_Stops_2` CHECK (`longitude` BETWEEN -180 AND 180),
  CONSTRAINT `chk_Stops_3` CHECK (`availability` IN (0, 1)),
  CONSTRAINT `chk_Stops_4` CHECK (`condition` IN ('Good', 'Fair', 'Poor', 'Under Repair')),
  CONSTRAINT `chk_Stops_5` CHECK (`transitTerrain` IN ('Ground', 'Elevated', 'Underground', 'Waterfront'))
) ENGINE = InnoDB;

-- -----------------------------------------------------
-- Table `TransitCard`
-- -----------------------------------------------------
CREATE TABLE `TransitCard` (
  `cardNumber` INT NOT NULL,
  `idPassenger` INT NOT NULL,
  `purchaseTime` DATETIME NOT NULL,
  `discount` DECIMAL(10,2) NULL,
  `cardValid` TINYINT NULL,
  PRIMARY KEY (`cardNumber`),
  INDEX `fk_TransitCard_Passenger1_idx` (`idPassenger` ASC),
  CONSTRAINT `chk_TransitCard_1` CHECK (`discount` BETWEEN 0 AND 1),
  CONSTRAINT `chk_TransitCard_2` CHECK (`cardValid` IN (0, 1)),
  CONSTRAINT `fk_TransitCard_Passenger1`
    FOREIGN KEY (`idPassenger`)
    REFERENCES `Passenger` (`idPassenger`)
    ON DELETE RESTRICT
    ON UPDATE CASCADE
) ENGINE = InnoDB;

-- -----------------------------------------------------
-- Table `TransitType`
-- -----------------------------------------------------
CREATE TABLE `TransitType` (
  `idTransitType` INT NOT NULL,
  `name` VARCHAR(45) NOT NULL,
  `description` VARCHAR(125) NULL,
  `operatorAgency` VARCHAR(45) NOT NULL,
  `transitType` VARCHAR(45) NOT NULL,
  `Stops_idStops` INT NOT NULL,
  PRIMARY KEY (`idTransitType`),
  UNIQUE INDEX `name_UNIQUE` (`name` ASC),
  INDEX `fk_TransitType_Stops1_idx` (`Stops_idStops` ASC),
  CONSTRAINT `chk_TransitType_1` CHECK (`transitType` IN ('Rail', 'Ferry', 'Bus')),
  CONSTRAINT `fk_TransitType_Stops1`
    FOREIGN KEY (`Stops_idStops`)
    REFERENCES `Stops` (`idStops`)
    ON DELETE RESTRICT
    ON UPDATE CASCADE
) ENGINE = InnoDB;

-- -----------------------------------------------------
-- Table `Vehicle`
-- -----------------------------------------------------
CREATE TABLE `Vehicle` (
  `idVehicle` INT NOT NULL,
  `model` VARCHAR(45) NULL,
  `year` YEAR NULL,
  `manufacturer` VARCHAR(45) NULL,
  `maximumCapacity` INT NOT NULL,
  `vin` VARCHAR(17) NULL,
  `lastStopId` INT NULL,
  `currentStopId` INT NULL,
  `idTransitType` INT NOT NULL,
  PRIMARY KEY (`idVehicle`),
  INDEX `fk_Vehicle_Stops1_idx` (`lastStopId` ASC),
  INDEX `fk_Vehicle_Stops2_idx` (`currentStopId` ASC),
  INDEX `fk_Vehicle_TransitType1_idx` (`idTransitType` ASC),
  UNIQUE INDEX `vin_UNIQUE` (`vin` ASC),
  CONSTRAINT `chk_Vehicle_1` CHECK (`maximumCapacity` > 0),
  CONSTRAINT `chk_Vehicle_2` CHECK (CHAR_LENGTH(`vin`) = 17),
  CONSTRAINT `fk_Vehicle_Stops1`
    FOREIGN KEY (`lastStopId`)
    REFERENCES `Stops` (`idStops`)
    ON DELETE SET NULL
    ON UPDATE CASCADE,
  CONSTRAINT `fk_Vehicle_Stops2`
    FOREIGN KEY (`currentStopId`)
    REFERENCES `Stops` (`idStops`)
    ON DELETE SET NULL
    ON UPDATE CASCADE,
  CONSTRAINT `fk_Vehicle_TransitType1`
    FOREIGN KEY (`idTransitType`)
    REFERENCES `TransitType` (`idTransitType`)
    ON DELETE RESTRICT
    ON UPDATE CASCADE
) ENGINE = InnoDB;

-- -----------------------------------------------------
-- Table `VehicleCondition`
-- -----------------------------------------------------
CREATE TABLE `VehicleCondition` (
  `idVehicle` INT NOT NULL,
  `mileage` INT NOT NULL DEFAULT 0,
  `dateInspected` DATETIME NULL,
  PRIMARY KEY (`idVehicle`),
  INDEX `fk_VehicleCondition_Vehicle1_idx` (`idVehicle` ASC),
  CONSTRAINT `chk_VehicleCondition_1` CHECK (`mileage` >= 0),
  CONSTRAINT `fk_VehicleCondition_Vehicle1`
    FOREIGN KEY (`idVehicle`)
    REFERENCES `Vehicle` (`idVehicle`)
    ON DELETE CASCADE
    ON UPDATE CASCADE
) ENGINE = InnoDB;

-- -----------------------------------------------------
-- Table `VehicleServiceHistory`
-- -----------------------------------------------------
CREATE TABLE `VehicleServiceHistory` (
  `idService` INT NOT NULL,
  `serviceDate` DATETIME NULL,
  `serviceCost` DECIMAL(10,2) NULL,
  `idVehicle` INT NOT NULL,
  PRIMARY KEY (`idService`),
  INDEX `fk_VehicleServiceHistory_Vehicle1_idx` (`idVehicle` ASC),
  CONSTRAINT `chk_VehicleServiceHistory_1` CHECK (`serviceCost` >= 0),
  CONSTRAINT `fk_VehicleServiceHistory_Vehicle1`
    FOREIGN KEY (`idVehicle`)
    REFERENCES `Vehicle` (`idVehicle`)
    ON DELETE RESTRICT
    ON UPDATE CASCADE
) ENGINE = InnoDB;

-- -----------------------------------------------------
-- Table `AccidentHistory_has_Vehicle`
-- -----------------------------------------------------
CREATE TABLE `AccidentHistory_has_Vehicle` (
  `idAccidentHistory` INT NOT NULL,
  `idVehicle` INT NOT NULL,
  `passengerInjuryCount` INT NOT NULL DEFAULT 0,
  `report` VARCHAR(500) NULL,
  `idStop` INT NOT NULL,
  PRIMARY KEY (`idAccidentHistory`, `idVehicle`),
  INDEX `fk_AccidentHistory_has_Vehicle_Vehicle1_idx` (`idVehicle` ASC),
  INDEX `fk_AccidentHistory_has_Vehicle_AccidentHistory1_idx` (`idAccidentHistory` ASC),
  INDEX `fk_AccidentHistory_has_Vehicle_Stops1_idx` (`idStop` ASC),
  CONSTRAINT `chk_AccidentHistory_has_Vehicle_1` CHECK (`passengerInjuryCount` >= 0),
  CONSTRAINT `fk_AccidentHistory_has_Vehicle_AccidentHistory1`
    FOREIGN KEY (`idAccidentHistory`)
    REFERENCES `AccidentHistory` (`idAccidentHistory`)
    ON DELETE CASCADE
    ON UPDATE CASCADE,
  CONSTRAINT `fk_AccidentHistory_has_Vehicle_Vehicle1`
    FOREIGN KEY (`idVehicle`)
    REFERENCES `Vehicle` (`idVehicle`)
    ON DELETE RESTRICT
    ON UPDATE CASCADE,
  CONSTRAINT `fk_AccidentHistory_has_Vehicle_Stops1`
    FOREIGN KEY (`idStop`)
    REFERENCES `Stops` (`idStops`)
    ON DELETE RESTRICT
    ON UPDATE CASCADE
) ENGINE = InnoDB;

-- -----------------------------------------------------
-- Table `MaintenanceEquipment`
-- -----------------------------------------------------
CREATE TABLE `MaintenanceEquipment` (
  `idMaintenanceEquipment` INT NOT NULL,
  `name` VARCHAR(45) NOT NULL,
  `type` VARCHAR(45) NOT NULL,
  `status` TINYINT NOT NULL,
  `cost` DECIMAL(10,2) NOT NULL,
  `idLastOperated` INT NULL,
  PRIMARY KEY (`idMaintenanceEquipment`),
  INDEX `fk_MaintanceEquipment_Vehicle1_idx` (`idLastOperated` ASC),
  CONSTRAINT `chk_MaintenanceEquipment_1` CHECK (`status` IN (0, 1)),
  CONSTRAINT `chk_MaintenanceEquipment_2` CHECK (`cost` >= 0),
  CONSTRAINT `fk_MaintanceEquipment_Vehicle1`
    FOREIGN KEY (`idLastOperated`)
    REFERENCES `Vehicle` (`idVehicle`)
    ON DELETE SET NULL
    ON UPDATE CASCADE
) ENGINE = InnoDB;

-- -----------------------------------------------------
-- Table `MaintenanceTask`
-- -----------------------------------------------------
CREATE TABLE `MaintenanceTask` (
  `idMaintenanceTask` INT NOT NULL,
  `requiredSpecialty` VARCHAR(45) NOT NULL,
  `issue` VARCHAR(45) NOT NULL,
  `priority` INT NOT NULL,
  `dateAssigned` DATETIME NULL,
  `dateCompleted` DATETIME NULL,
  `idVehicle` INT NOT NULL,
  PRIMARY KEY (`idMaintenanceTask`),
  INDEX `fk_MaintenanceTask_Vehicle1_idx` (`idVehicle` ASC),
  CONSTRAINT `chk_MaintenanceTask_1` CHECK (`priority` BETWEEN 1 AND 3),
  CONSTRAINT `chk_MaintenanceTask_2` CHECK (`dateCompleted` IS NULL OR `dateCompleted` >= `dateAssigned`),
  CONSTRAINT `fk_MaintenanceTask_Vehicle1`
    FOREIGN KEY (`idVehicle`)
    REFERENCES `Vehicle` (`idVehicle`)
    ON DELETE RESTRICT
    ON UPDATE CASCADE
) ENGINE = InnoDB;

-- -----------------------------------------------------
-- Table `MaintenanceTask_has_Parts`
-- -----------------------------------------------------
CREATE TABLE `MaintenanceTask_has_Parts` (
  `MaintenanceTask_idMaintenanceTask` INT NOT NULL,
  `Parts_idParts` INT NOT NULL,
  `quantityUsed` INT NULL,
  PRIMARY KEY (`MaintenanceTask_idMaintenanceTask`, `Parts_idParts`),
  INDEX `fk_MaintenanceTask_has_Parts_Parts1_idx` (`Parts_idParts` ASC),
  INDEX `fk_MaintenanceTask_has_Parts_MaintenanceTask1_idx` (`MaintenanceTask_idMaintenanceTask` ASC),
  CONSTRAINT `chk_MaintenanceTask_has_Parts_1` CHECK (`quantityUsed` > 0),
  CONSTRAINT `fk_MaintenanceTask_has_Parts_MaintenanceTask1`
    FOREIGN KEY (`MaintenanceTask_idMaintenanceTask`)
    REFERENCES `MaintenanceTask` (`idMaintenanceTask`)
    ON DELETE CASCADE
    ON UPDATE CASCADE,
  CONSTRAINT `fk_MaintenanceTask_has_Parts_Parts1`
    FOREIGN KEY (`Parts_idParts`)
    REFERENCES `Parts` (`idParts`)
    ON DELETE RESTRICT
    ON UPDATE CASCADE
) ENGINE = InnoDB;

-- -----------------------------------------------------
-- Table `Routes`
-- -----------------------------------------------------
CREATE TABLE `Routes` (
  `idRoutes` INT NOT NULL,
  `status` VARCHAR(45) NOT NULL DEFAULT 'Active',
  `routeNumber` VARCHAR(15) NOT NULL,
  `originStopId` INT NULL,
  `destinationStopId` INT NULL,
  PRIMARY KEY (`idRoutes`),
  INDEX `fk_Routes_Stops1_idx` (`originStopId` ASC),
  INDEX `fk_Routes_Stops2_idx` (`destinationStopId` ASC),
  CONSTRAINT `chk_Routes_1` CHECK (`status` IN ('Active', 'Suspended', 'Discontinued')),
  CONSTRAINT `fk_Routes_Stops1`
    FOREIGN KEY (`originStopId`)
    REFERENCES `Stops` (`idStops`)
    ON DELETE SET NULL
    ON UPDATE CASCADE,
  CONSTRAINT `fk_Routes_Stops2`
    FOREIGN KEY (`destinationStopId`)
    REFERENCES `Stops` (`idStops`)
    ON DELETE SET NULL
    ON UPDATE CASCADE
) ENGINE = InnoDB;

-- -----------------------------------------------------
-- Table `Routes_has_Stops`
-- -----------------------------------------------------
CREATE TABLE `Routes_has_Stops` (
  `idRoutes` INT NOT NULL,
  `idStops` INT NOT NULL,
  `stopSequence` VARCHAR(45) NOT NULL,
  PRIMARY KEY (`idRoutes`, `stopSequence`),
  INDEX `fk_Routes_has_Stops_Stops1_idx` (`idStops` ASC),
  INDEX `fk_Routes_has_Stops_Routes1_idx` (`idRoutes` ASC),
  CONSTRAINT `chk_Routes_has_Stops_1` CHECK (`stopSequence` REGEXP '^[0-9]+$'),
  CONSTRAINT `fk_Routes_has_Stops_Routes1`
    FOREIGN KEY (`idRoutes`)
    REFERENCES `Routes` (`idRoutes`)
    ON DELETE CASCADE
    ON UPDATE CASCADE,
  CONSTRAINT `fk_Routes_has_Stops_Stops1`
    FOREIGN KEY (`idStops`)
    REFERENCES `Stops` (`idStops`)
    ON DELETE RESTRICT
    ON UPDATE CASCADE
) ENGINE = InnoDB;

-- -----------------------------------------------------
-- Table `ShiftAssignment`
-- -----------------------------------------------------
CREATE TABLE `ShiftAssignment` (
  `idShiftAssignment` INT NOT NULL,
  `idOperator` INT NOT NULL,
  `shiftStart` DATETIME NOT NULL,
  `shiftEnd` DATETIME NOT NULL,
  `idRoutes` INT NOT NULL,
  `idVehicle` INT NOT NULL,
  `idMaintenanceTask` INT NULL,
  PRIMARY KEY (`idShiftAssignment`),
  INDEX `fk_ShiftAssignment_Operator1_idx` (`idOperator` ASC),
  INDEX `fk_ShiftAssignment_Routes1_idx` (`idRoutes` ASC),
  INDEX `fk_ShiftAssignment_Vehicle1_idx` (`idVehicle` ASC),
  INDEX `fk_ShiftAssignment_MaintenceTask1_idx` (`idMaintenanceTask` ASC),
  CONSTRAINT `chk_ShiftAssignment_1` CHECK (`shiftEnd` > `shiftStart`),
  CONSTRAINT `fk_ShiftAssignment_Operator1`
    FOREIGN KEY (`idOperator`)
    REFERENCES `Operator` (`idOperator`)
    ON DELETE RESTRICT
    ON UPDATE CASCADE,
  CONSTRAINT `fk_ShiftAssignment_Routes1`
    FOREIGN KEY (`idRoutes`)
    REFERENCES `Routes` (`idRoutes`)
    ON DELETE RESTRICT
    ON UPDATE CASCADE,
  CONSTRAINT `fk_ShiftAssignment_Vehicle1`
    FOREIGN KEY (`idVehicle`)
    REFERENCES `Vehicle` (`idVehicle`)
    ON DELETE RESTRICT
    ON UPDATE CASCADE,
  CONSTRAINT `fk_ShiftAssignment_MaintenceTask1`
    FOREIGN KEY (`idMaintenanceTask`)
    REFERENCES `MaintenanceTask` (`idMaintenanceTask`)
    ON DELETE SET NULL
    ON UPDATE CASCADE
) ENGINE = InnoDB;

-- -----------------------------------------------------
-- Table `TripScheduler`
-- -----------------------------------------------------
CREATE TABLE `TripScheduler` (
  `idTripScheduler` INT NOT NULL,
  `arrivalTime` DATETIME NULL,
  `departureTime` DATETIME NULL,
  `idRoutes` INT NOT NULL,
  `idVehicle` INT NOT NULL,
  PRIMARY KEY (`idTripScheduler`),
  INDEX `fk_TripScheduler_Routes1_idx` (`idRoutes` ASC),
  INDEX `fk_TripScheduler_Vehicle1_idx` (`idVehicle` ASC),
  CONSTRAINT `chk_TripScheduler_1` CHECK (`arrivalTime` > `departureTime`),
  CONSTRAINT `fk_TripScheduler_Routes1`
    FOREIGN KEY (`idRoutes`)
    REFERENCES `Routes` (`idRoutes`)
    ON DELETE RESTRICT
    ON UPDATE CASCADE,
  CONSTRAINT `fk_TripScheduler_Vehicle1`
    FOREIGN KEY (`idVehicle`)
    REFERENCES `Vehicle` (`idVehicle`)
    ON DELETE RESTRICT
    ON UPDATE CASCADE
) ENGINE = InnoDB;

-- -----------------------------------------------------
-- Table `MaintenanceCrew_has_ShiftAssignment`
-- -----------------------------------------------------
CREATE TABLE `MaintenanceCrew_has_ShiftAssignment` (
  `idMaintenanceCrew` INT NOT NULL,
  `idShiftAssignment` INT NOT NULL,
  `assignedTime` DATETIME NOT NULL,
  PRIMARY KEY (`idMaintenanceCrew`, `idShiftAssignment`),
  INDEX `fk_MaintenceCrew_has_ShiftAssignment_ShiftAssignment1_idx` (`idShiftAssignment` ASC),
  INDEX `fk_MaintenceCrew_has_ShiftAssignment_MaintenceCrew1_idx` (`idMaintenanceCrew` ASC),
  CONSTRAINT `fk_MaintenceCrew_has_ShiftAssignment_MaintenceCrew1`
    FOREIGN KEY (`idMaintenanceCrew`)
    REFERENCES `MaintenanceCrew` (`idMaintenanceCrew`)
    ON DELETE CASCADE
    ON UPDATE CASCADE,
  CONSTRAINT `fk_MaintenceCrew_has_ShiftAssignment_ShiftAssignment1`
    FOREIGN KEY (`idShiftAssignment`)
    REFERENCES `ShiftAssignment` (`idShiftAssignment`)
    ON DELETE CASCADE
    ON UPDATE CASCADE
) ENGINE = InnoDB;

-- -----------------------------------------------------
-- Table `MaintenanceEquipment_has_MaintenanceTask`
-- -----------------------------------------------------
CREATE TABLE `MaintenanceEquipment_has_MaintenanceTask` (
  `idMaintenanceEquipment` INT NOT NULL,
  `idMaintenanceTask` INT NOT NULL,
  `hoursUsed` TIME NOT NULL DEFAULT '01:00:00',
  PRIMARY KEY (`idMaintenanceEquipment`, `idMaintenanceTask`),
  INDEX `fk_MaintanceEquipment_has_MaintenceTask_MaintenceTask1_idx` (`idMaintenanceTask` ASC),
  INDEX `fk_MaintanceEquipment_has_MaintenceTask_MaintanceEquipment1_idx` (`idMaintenanceEquipment` ASC),
  CONSTRAINT `chk_MaintenanceEquipment_has_MaintenanceTask_1` CHECK (`hoursUsed` > '00:00:00'),
  CONSTRAINT `fk_MaintanceEquipment_has_MaintenceTask_MaintanceEquipment1`
    FOREIGN KEY (`idMaintenanceEquipment`)
    REFERENCES `MaintenanceEquipment` (`idMaintenanceEquipment`)
    ON DELETE CASCADE
    ON UPDATE CASCADE,
  CONSTRAINT `fk_MaintanceEquipment_has_MaintenceTask_MaintenceTask1`
    FOREIGN KEY (`idMaintenanceTask`)
    REFERENCES `MaintenanceTask` (`idMaintenanceTask`)
    ON DELETE CASCADE
    ON UPDATE CASCADE
) ENGINE = InnoDB;

-- -----------------------------------------------------
-- Table `OperationalHistory`
-- -----------------------------------------------------
CREATE TABLE `OperationalHistory` (
  `idOutage` INT NOT NULL,
  `idRoute` INT NOT NULL,
  `outageType` VARCHAR(45) NOT NULL,
  `severity` INT NOT NULL,
  `outageStart` DATETIME NULL,
  `outageEnd` DATETIME NULL,
  `description` VARCHAR(255) NULL,
  PRIMARY KEY (`idOutage`),
  INDEX `fk_OperationalHistory_Routes1_idx` (`idRoute` ASC),
  CONSTRAINT `chk_OperationalHistory_1` CHECK (`severity` BETWEEN 1 AND 5),
  CONSTRAINT `chk_OperationalHistory_2` CHECK (`outageEnd` IS NULL OR `outageEnd` >= `outageStart`),
  CONSTRAINT `fk_OperationalHistory_Routes1`
    FOREIGN KEY (`idRoute`)
    REFERENCES `Routes` (`idRoutes`)
    ON DELETE RESTRICT
    ON UPDATE CASCADE
) ENGINE = InnoDB;

-- -----------------------------------------------------
-- Table `Ticket`
-- -----------------------------------------------------
CREATE TABLE `Ticket` (
  `idTicket` INT NOT NULL,
  `idPassenger` INT NOT NULL,
  `idTripScheduler` INT NOT NULL,
  `startStopId` INT NOT NULL,
  `endStopId` INT NOT NULL,
  `purchaseTime` DATETIME NULL,
  `expirationTime` DATETIME NULL,
  PRIMARY KEY (`idTicket`),
  INDEX `fk_Ticket_Passenger1_idx` (`idPassenger` ASC),
  INDEX `fk_Ticket_TripScheduler1_idx` (`idTripScheduler` ASC),
  INDEX `fk_Ticket_Stops1_idx` (`startStopId` ASC),
  INDEX `fk_Ticket_Stops2_idx` (`endStopId` ASC),
  CONSTRAINT `chk_Ticket_1` CHECK (`expirationTime` IS NULL OR `expirationTime` > `purchaseTime`),
  CONSTRAINT `fk_Ticket_Passenger1`
    FOREIGN KEY (`idPassenger`)
    REFERENCES `Passenger` (`idPassenger`)
    ON DELETE RESTRICT
    ON UPDATE CASCADE,
  CONSTRAINT `fk_Ticket_TripScheduler1`
    FOREIGN KEY (`idTripScheduler`)
    REFERENCES `TripScheduler` (`idTripScheduler`)
    ON DELETE RESTRICT
    ON UPDATE CASCADE,
  CONSTRAINT `fk_Ticket_Stops1`
    FOREIGN KEY (`startStopId`)
    REFERENCES `Stops` (`idStops`)
    ON DELETE RESTRICT
    ON UPDATE CASCADE,
  CONSTRAINT `fk_Ticket_Stops2`
    FOREIGN KEY (`endStopId`)
    REFERENCES `Stops` (`idStops`)
    ON DELETE RESTRICT
    ON UPDATE CASCADE
) ENGINE = InnoDB;

-- -----------------------------------------------------
-- Table `TapIn`
-- -----------------------------------------------------
CREATE TABLE `TapIn` (
  `idTapIn` INT NOT NULL,
  `tapInTime` DATETIME NOT NULL,
  `idCardNumber` INT NULL,
  `idTicket` INT NULL,
  `idStartStop` INT NOT NULL,
  `idTripScheduler` INT NOT NULL,
  PRIMARY KEY (`idTapIn`),
  INDEX `fk_TapIn_TransitCard1_idx` (`idCardNumber` ASC),
  UNIQUE INDEX `idTicket_UNIQUE` (`idTicket` ASC),
  INDEX `fk_TapIn_Stops1_idx` (`idStartStop` ASC),
  INDEX `fk_TapIn_TripScheduler1_idx` (`idTripScheduler` ASC),
  CONSTRAINT `fk_TapIn_TransitCard1`
    FOREIGN KEY (`idCardNumber`)
    REFERENCES `TransitCard` (`cardNumber`)
    ON DELETE RESTRICT
    ON UPDATE CASCADE,
  CONSTRAINT `fk_TapIn_Ticket1`
    FOREIGN KEY (`idTicket`)
    REFERENCES `Ticket` (`idTicket`)
    ON DELETE RESTRICT
    ON UPDATE CASCADE,
  CONSTRAINT `fk_TapIn_Stops1`
    FOREIGN KEY (`idStartStop`)
    REFERENCES `Stops` (`idStops`)
    ON DELETE RESTRICT
    ON UPDATE CASCADE,
  CONSTRAINT `fk_TapIn_TripScheduler1`
    FOREIGN KEY (`idTripScheduler`)
    REFERENCES `TripScheduler` (`idTripScheduler`)
    ON DELETE RESTRICT
    ON UPDATE CASCADE
) ENGINE = InnoDB;

-- -----------------------------------------------------
-- Table `TapOut`
-- -----------------------------------------------------
CREATE TABLE `TapOut` (
  `idTapOut` INT NOT NULL,
  `idTapIn` INT NOT NULL,
  `tabOutTime` DATETIME NOT NULL,
  `distanceCharge` DECIMAL(10,2) NOT NULL,
  `finalFare` DECIMAL(10,2) NOT NULL,
  `idEndStop` INT NOT NULL,
  PRIMARY KEY (`idTapOut`),
  UNIQUE INDEX `idTapIn_UNIQUE` (`idTapIn` ASC),
  INDEX `fk_TapOut_Stops1_idx` (`idEndStop` ASC),
  CONSTRAINT `chk_TapOut_1` CHECK (`distanceCharge` >= 0),
  CONSTRAINT `chk_TapOut_2` CHECK (`finalFare` >= 0),
  CONSTRAINT `fk_TapOut_TapIn1`
    FOREIGN KEY (`idTapIn`)
    REFERENCES `TapIn` (`idTapIn`)
    ON DELETE CASCADE
    ON UPDATE CASCADE,
  CONSTRAINT `fk_TapOut_Stops1`
    FOREIGN KEY (`idEndStop`)
    REFERENCES `Stops` (`idStops`)
    ON DELETE RESTRICT
    ON UPDATE CASCADE
) ENGINE = InnoDB;


-- =====================================================================
-- 2. BUSINESS LOGIC (functions + triggers)
--    BL-1  Fare = base fare for the transit type + $0.25 per stop traveled,
--          minus the card discount. Rail $3.00, Bus $2.75, Ferry $4.50.
--    BL-2  A vehicle with an open priority-1 (high) maintenance task is out of
--          service: it can't be scheduled for trips or driving shifts.
--    BL-3  A vehicle can't run two trips at the same time.
--    BL-4  No overlapping shifts for the same operator or the same vehicle,
--          and only Active operators get shifts.
--    BL-5  A ticket's start and end stop must both be on the trip's route, in
--          order, and open; a trip can't sell past the vehicle's capacity.
--    BL-6  A passenger can only have one valid transit card at a time.
--    BL-7  A tap in uses exactly one of a valid card or an unexpired ticket for
--          that trip, at a stop on the route. A ticket is good for one ride.
--    BL-8  A tap out must be after the tap in, at a later stop on the route.
--          The fare is calculated here.
--    BL-9  A task can't use more parts than are in stock; stock goes down.
--    BL-10 Crew put on a maintenance shift must be available, have the
--          specialty the task needs, and not be on an overlapping shift.
-- =====================================================================
DELIMITER $$

-- position of a stop on a route (NULL if the route doesn't stop there)
CREATE FUNCTION fn_stop_position(p_route INT, p_stop INT) RETURNS INT
READS SQL DATA
BEGIN
  RETURN (SELECT MIN(CAST(stopSequence AS UNSIGNED)) FROM Routes_has_Stops
           WHERE idRoutes = p_route AND idStops = p_stop);
END$$

-- BL-1
CREATE FUNCTION fn_base_fare(p_trip INT) RETURNS DECIMAL(10,2)
READS SQL DATA
BEGIN
  RETURN (SELECT CASE tt.transitType WHEN 'Rail' THEN 3.00 WHEN 'Ferry' THEN 4.50 ELSE 2.75 END
            FROM TripScheduler t
            JOIN Vehicle v      ON v.idVehicle = t.idVehicle
            JOIN TransitType tt ON tt.idTransitType = v.idTransitType
           WHERE t.idTripScheduler = p_trip);
END$$

CREATE FUNCTION fn_fare(p_trip INT, p_start INT, p_end INT, p_discount DECIMAL(10,2)) RETURNS DECIMAL(10,2)
READS SQL DATA
BEGIN
  DECLARE v_route INT;
  SELECT idRoutes INTO v_route FROM TripScheduler WHERE idTripScheduler = p_trip;
  RETURN ROUND((fn_base_fare(p_trip)
               + 0.25 * (fn_stop_position(v_route, p_end) - fn_stop_position(v_route, p_start)))
               * (1 - COALESCE(p_discount, 0)), 2);
END$$

-- BL-2: 1 if the vehicle has an open priority-1 task at that moment
CREATE FUNCTION fn_out_of_service(p_vehicle INT, p_at DATETIME) RETURNS TINYINT
READS SQL DATA
BEGIN
  RETURN EXISTS (SELECT 1 FROM MaintenanceTask
                  WHERE idVehicle = p_vehicle AND priority = 1
                    AND dateAssigned <= p_at
                    AND (dateCompleted IS NULL OR dateCompleted > p_at));
END$$

-- riders already on a trip (tickets sold + card tap ins)
CREATE FUNCTION fn_riders(p_trip INT) RETURNS INT
READS SQL DATA
BEGIN
  RETURN (SELECT COUNT(*) FROM Ticket WHERE idTripScheduler = p_trip)
       + (SELECT COUNT(*) FROM TapIn  WHERE idTripScheduler = p_trip AND idCardNumber IS NOT NULL);
END$$

-- BL-2, BL-3
CREATE TRIGGER trg_trip_bi BEFORE INSERT ON TripScheduler FOR EACH ROW
BEGIN
  IF fn_out_of_service(NEW.idVehicle, NEW.departureTime) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'BL-2: vehicle is out of service (open high-priority task)';
  END IF;
  IF EXISTS (SELECT 1 FROM TripScheduler
              WHERE idVehicle = NEW.idVehicle
                AND departureTime < NEW.arrivalTime AND arrivalTime > NEW.departureTime) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'BL-3: vehicle already has a trip at that time';
  END IF;
END$$

-- BL-2, BL-4
CREATE TRIGGER trg_shift_bi BEFORE INSERT ON ShiftAssignment FOR EACH ROW
BEGIN
  IF (SELECT status FROM Operator WHERE idOperator = NEW.idOperator) <> 'Active' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'BL-4: operator is not active';
  END IF;
  IF NEW.idMaintenanceTask IS NULL AND fn_out_of_service(NEW.idVehicle, NEW.shiftStart) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'BL-2: vehicle is out of service (open high-priority task)';
  END IF;
  IF EXISTS (SELECT 1 FROM ShiftAssignment
              WHERE (idOperator = NEW.idOperator OR idVehicle = NEW.idVehicle)
                AND shiftStart < NEW.shiftEnd AND shiftEnd > NEW.shiftStart) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'BL-4: overlapping shift for this operator or vehicle';
  END IF;
END$$

-- BL-5
CREATE TRIGGER trg_ticket_bi BEFORE INSERT ON Ticket FOR EACH ROW
BEGIN
  DECLARE v_route INT; DECLARE v_s INT; DECLARE v_e INT; DECLARE v_cap INT; DECLARE v_arr DATETIME;
  SELECT t.idRoutes, v.maximumCapacity, t.arrivalTime INTO v_route, v_cap, v_arr
    FROM TripScheduler t JOIN Vehicle v ON v.idVehicle = t.idVehicle
   WHERE t.idTripScheduler = NEW.idTripScheduler;
  SET v_s = fn_stop_position(v_route, NEW.startStopId);
  SET v_e = fn_stop_position(v_route, NEW.endStopId);
  IF v_s IS NULL OR v_e IS NULL OR v_e <= v_s THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'BL-5: both stops must be on the route and the end stop after the start';
  END IF;
  IF EXISTS (SELECT 1 FROM Stops WHERE idStops IN (NEW.startStopId, NEW.endStopId) AND availability = 0) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'BL-5: one of the stops is closed';
  END IF;
  IF fn_riders(NEW.idTripScheduler) >= v_cap THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'BL-5: trip is full';
  END IF;
  IF NEW.purchaseTime IS NULL THEN SET NEW.purchaseTime = NOW(); END IF;
  IF NEW.expirationTime IS NULL THEN SET NEW.expirationTime = v_arr + INTERVAL 1 HOUR; END IF;
END$$

-- BL-6
CREATE TRIGGER trg_card_bi BEFORE INSERT ON TransitCard FOR EACH ROW
BEGIN
  IF COALESCE(NEW.cardValid, 1) = 1
     AND EXISTS (SELECT 1 FROM TransitCard WHERE idPassenger = NEW.idPassenger AND cardValid = 1) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'BL-6: passenger already has a valid transit card';
  END IF;
  IF NEW.cardValid IS NULL THEN SET NEW.cardValid = 1; END IF;
END$$

CREATE TRIGGER trg_card_bu BEFORE UPDATE ON TransitCard FOR EACH ROW
BEGIN
  IF NEW.cardValid = 1 AND OLD.cardValid = 0
     AND EXISTS (SELECT 1 FROM TransitCard WHERE idPassenger = NEW.idPassenger AND cardValid = 1
                  AND cardNumber <> NEW.cardNumber) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'BL-6: passenger already has a valid transit card';
  END IF;
END$$

-- BL-7
CREATE TRIGGER trg_tapin_bi BEFORE INSERT ON TapIn FOR EACH ROW
BEGIN
  DECLARE v_route INT; DECLARE v_cap INT;
  IF (NEW.idCardNumber IS NULL) = (NEW.idTicket IS NULL) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'BL-7: tap in needs exactly one of a card or a ticket';
  END IF;
  SELECT t.idRoutes, v.maximumCapacity INTO v_route, v_cap
    FROM TripScheduler t JOIN Vehicle v ON v.idVehicle = t.idVehicle
   WHERE t.idTripScheduler = NEW.idTripScheduler;
  IF fn_stop_position(v_route, NEW.idStartStop) IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'BL-7: stop is not on this trip''s route';
  END IF;
  IF NEW.idCardNumber IS NOT NULL THEN
    IF (SELECT cardValid FROM TransitCard WHERE cardNumber = NEW.idCardNumber) <> 1 THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'BL-7: transit card is not valid';
    END IF;
    IF fn_riders(NEW.idTripScheduler) >= v_cap THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'BL-5: trip is full';
    END IF;
  ELSEIF NOT EXISTS (SELECT 1 FROM Ticket
                      WHERE idTicket = NEW.idTicket AND idTripScheduler = NEW.idTripScheduler
                        AND startStopId = NEW.idStartStop
                        AND NEW.tapInTime <= expirationTime) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'BL-7: ticket is for another trip/stop or has expired';
  END IF;
END$$

-- BL-8 + BL-1 (fare)
CREATE TRIGGER trg_tapout_bi BEFORE INSERT ON TapOut FOR EACH ROW
BEGIN
  DECLARE v_trip INT; DECLARE v_route INT; DECLARE v_start INT; DECLARE v_time DATETIME;
  DECLARE v_card INT; DECLARE v_disc DECIMAL(10,2) DEFAULT 0;
  SELECT i.idTripScheduler, t.idRoutes, i.idStartStop, i.tapInTime, i.idCardNumber
    INTO v_trip, v_route, v_start, v_time, v_card
    FROM TapIn i JOIN TripScheduler t ON t.idTripScheduler = i.idTripScheduler
   WHERE i.idTapIn = NEW.idTapIn;
  IF NEW.tabOutTime <= v_time THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'BL-8: tap out must be after tap in';
  END IF;
  IF COALESCE(fn_stop_position(v_route, NEW.idEndStop), 0) <= fn_stop_position(v_route, v_start) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'BL-8: end stop must be a later stop on the route';
  END IF;
  IF v_card IS NOT NULL THEN
    SELECT COALESCE(discount, 0) INTO v_disc FROM TransitCard WHERE cardNumber = v_card;
  END IF;
  SET NEW.distanceCharge = 0.25 * (fn_stop_position(v_route, NEW.idEndStop) - fn_stop_position(v_route, v_start));
  SET NEW.finalFare      = fn_fare(v_trip, v_start, NEW.idEndStop, v_disc);
END$$

-- BL-9
CREATE TRIGGER trg_taskpart_bi BEFORE INSERT ON MaintenanceTask_has_Parts FOR EACH ROW
BEGIN
  IF NEW.quantityUsed > (SELECT quantity FROM Parts WHERE idParts = NEW.Parts_idParts) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'BL-9: not enough of this part in stock';
  END IF;
  UPDATE Parts SET quantity = quantity - NEW.quantityUsed WHERE idParts = NEW.Parts_idParts;
END$$

-- BL-10
CREATE TRIGGER trg_crewshift_bi BEFORE INSERT ON MaintenanceCrew_has_ShiftAssignment FOR EACH ROW
BEGIN
  DECLARE v_start DATETIME; DECLARE v_end DATETIME; DECLARE v_need VARCHAR(45);
  SELECT s.shiftStart, s.shiftEnd, m.requiredSpecialty INTO v_start, v_end, v_need
    FROM ShiftAssignment s LEFT JOIN MaintenanceTask m ON m.idMaintenanceTask = s.idMaintenanceTask
   WHERE s.idShiftAssignment = NEW.idShiftAssignment;
  IF (SELECT availability FROM MaintenanceCrew WHERE idMaintenanceCrew = NEW.idMaintenanceCrew) <> 1 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'BL-10: crew member is not available';
  END IF;
  IF v_need IS NOT NULL AND v_need <> (SELECT specialty FROM MaintenanceCrew WHERE idMaintenanceCrew = NEW.idMaintenanceCrew) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'BL-10: crew specialty does not match the task';
  END IF;
  IF EXISTS (SELECT 1 FROM MaintenanceCrew_has_ShiftAssignment x
               JOIN ShiftAssignment s ON s.idShiftAssignment = x.idShiftAssignment
              WHERE x.idMaintenanceCrew = NEW.idMaintenanceCrew
                AND s.shiftStart < v_end AND s.shiftEnd > v_start) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'BL-10: crew member is already on an overlapping shift';
  END IF;
END$$

DELIMITER ;

-- =====================================================================
-- 3. SAMPLE DATA
-- =====================================================================

-- Stops: 37 rows

INSERT INTO `Stops` (`idStops`, `stationName`, `latitude`, `longitude`, `availability`, `condition`, `transitTerrain`) VALUES
  (1, 'Northgate Station', 47.703, -122.328, 1, 'Fair', 'Elevated'),
  (2, 'Roosevelt Station', 47.6764, -122.316, 1, 'Fair', 'Underground'),
  (3, 'U District Station', 47.6603, -122.3141, 1, 'Good', 'Underground'),
  (4, 'University of Washington Station', 47.6496, -122.3038, 1, 'Good', 'Underground'),
  (5, 'Capitol Hill Station', 47.6192, -122.3203, 1, 'Fair', 'Underground'),
  (6, 'Westlake Station', 47.6114, -122.337, 1, 'Good', 'Underground'),
  (7, 'Symphony Station', 47.608, -122.3365, 1, 'Fair', 'Underground'),
  (8, 'Pioneer Square Station', 47.6025, -122.3316, 1, 'Poor', 'Underground'),
  (9, 'Intl District/Chinatown Station', 47.5983, -122.3279, 1, 'Good', 'Ground'),
  (10, 'SODO Station', 47.5806, -122.3271, 1, 'Good', 'Ground'),
  (11, 'Beacon Hill Station', 47.5791, -122.3115, 1, 'Fair', 'Underground'),
  (12, 'Mount Baker Station', 47.5765, -122.2977, 1, 'Fair', 'Elevated'),
  (13, 'Columbia City Station', 47.5597, -122.2924, 1, 'Good', 'Ground'),
  (14, 'Othello Station', 47.5379, -122.2815, 1, 'Good', 'Ground'),
  (15, 'Rainier Beach Station', 47.5223, -122.2794, 1, 'Good', 'Ground'),
  (16, 'Tukwila Intl Blvd Station', 47.4642, -122.2884, 1, 'Fair', 'Elevated'),
  (17, 'SeaTac/Airport Station', 47.445, -122.2967, 1, 'Good', 'Elevated'),
  (18, 'Angle Lake Station', 47.4224, -122.2977, 1, 'Poor', 'Elevated'),
  (19, 'Tacoma Dome Station', 47.2397, -122.428, 1, 'Good', 'Ground'),
  (20, 'Union Station/S 19th St', 47.2441, -122.4352, 1, 'Good', 'Ground'),
  (21, 'Convention Center/S 15th St', 47.2486, -122.4381, 1, 'Fair', 'Ground'),
  (22, 'Theater District/S 9th St', 47.2557, -122.44, 1, 'Good', 'Ground'),
  (23, 'Old City Hall', 47.2597, -122.441, 1, 'Poor', 'Ground'),
  (24, 'Stadium District', 47.2635, -122.4434, 1, 'Poor', 'Ground'),
  (25, 'Seattle Colman Dock', 47.6026, -122.3393, 1, 'Poor', 'Waterfront'),
  (26, 'Bainbridge Island Terminal', 47.6232, -122.5107, 1, 'Fair', 'Waterfront'),
  (27, 'Bremerton Terminal', 47.5622, -122.6247, 1, 'Poor', 'Waterfront'),
  (28, 'Fauntleroy Terminal', 47.523, -122.3967, 1, 'Good', 'Waterfront'),
  (29, 'Vashon Island Terminal', 47.5103, -122.4636, 1, 'Fair', 'Waterfront'),
  (30, 'Southworth Terminal', 47.5133, -122.4954, 1, 'Poor', 'Waterfront'),
  (31, 'Burien Transit Center', 47.469, -122.3393, 1, 'Good', 'Ground'),
  (32, 'Ambaum Blvd SW & SW 148th St', 47.472, -122.346, 1, 'Good', 'Ground'),
  (33, 'White Center', 47.516, -122.3555, 1, 'Good', 'Ground'),
  (34, 'Delridge Way SW & SW Andover St', 47.5672, -122.3634, 1, 'Fair', 'Ground'),
  (35, 'International Blvd & S 188th St', 47.4359, -122.2937, 1, 'Good', 'Ground'),
  (36, 'Kent-Des Moines Station', 47.387, -122.297, 1, 'Good', 'Ground'),
  (37, 'Federal Way Transit Center', 47.3176, -122.3047, 1, 'Good', 'Ground');

-- TransitType: 4 rows

INSERT INTO `TransitType` (`idTransitType`, `name`, `description`, `operatorAgency`, `transitType`, `Stops_idStops`) VALUES
  (1, 'Link Light Rail', 'Sound Transit light rail through Seattle, Tukwila and SeaTac', 'Sound Transit', 'Rail', 9),
  (2, 'Tacoma Link', 'Streetcar through downtown Tacoma', 'Sound Transit', 'Rail', 19),
  (3, 'WSF Ferry', 'Washington State Ferries passenger and car ferries on Puget Sound', 'WSDOT Ferries Division', 'Ferry', 25),
  (4, 'RapidRide', 'King County Metro bus rapid transit', 'King County Metro', 'Bus', 31);

-- Routes: 7 rows

INSERT INTO `Routes` (`idRoutes`, `status`, `routeNumber`, `originStopId`, `destinationStopId`) VALUES
  (1, 'Active', '1 Line', 1, 18),
  (2, 'Active', 'T Line', 19, 24),
  (3, 'Active', 'SEA-BAI', 25, 26),
  (4, 'Active', 'SEA-BRE', 25, 27),
  (5, 'Active', 'FAU-VAS-SOU', 28, 30),
  (6, 'Active', 'H Line', 31, 6),
  (7, 'Active', 'A Line', 16, 37);

-- Routes_has_Stops: 40 rows

INSERT INTO `Routes_has_Stops` (`idRoutes`, `idStops`, `stopSequence`) VALUES
  (1, 1, '1'),
  (1, 2, '2'),
  (1, 3, '3'),
  (1, 4, '4'),
  (1, 5, '5'),
  (1, 6, '6'),
  (1, 7, '7'),
  (1, 8, '8'),
  (1, 9, '9'),
  (1, 10, '10'),
  (1, 11, '11'),
  (1, 12, '12'),
  (1, 13, '13'),
  (1, 14, '14'),
  (1, 15, '15'),
  (1, 16, '16'),
  (1, 17, '17'),
  (1, 18, '18'),
  (2, 19, '1'),
  (2, 20, '2'),
  (2, 21, '3'),
  (2, 22, '4'),
  (2, 23, '5'),
  (2, 24, '6'),
  (3, 25, '1'),
  (3, 26, '2'),
  (4, 25, '1'),
  (4, 27, '2'),
  (5, 28, '1'),
  (5, 29, '2'),
  (5, 30, '3'),
  (6, 31, '1'),
  (6, 32, '2'),
  (6, 33, '3'),
  (6, 34, '4'),
  (6, 6, '5'),
  (7, 16, '1'),
  (7, 35, '2'),
  (7, 36, '3'),
  (7, 37, '4');

-- Operator: 19 rows

INSERT INTO `Operator` (`idOperator`, `firstName`, `lastName`, `licenceNumber`, `dateHired`, `status`, `role`) VALUES
  (1, 'Maria', 'Santos', 'WA-CDL-100237', '2013-02-04 09:00:00', 'Active', 'Train Operator'),
  (2, 'James', 'Okafor', 'WA-CDL-100274', '2014-03-07 09:00:00', 'Active', 'Train Operator'),
  (3, 'Linh', 'Tran', 'WA-CDL-100311', '2015-04-10 09:00:00', 'Active', 'Train Operator'),
  (4, 'Derek', 'Hall', 'WA-CDL-100348', '2016-05-13 09:00:00', 'Active', 'Train Operator'),
  (5, 'Priya', 'Nair', 'WA-CDL-100385', '2017-06-16 09:00:00', 'Active', 'Train Operator'),
  (6, 'Tom', 'Becker', 'WA-CDL-100422', '2018-07-19 09:00:00', 'Active', 'Train Operator'),
  (7, 'Erik', 'Lund', 'WA-CDL-100459', '2019-08-22 09:00:00', 'Active', 'Ferry Captain'),
  (8, 'Grace', 'Kim', 'WA-CDL-100496', '2020-09-25 09:00:00', 'Active', 'Ferry Captain'),
  (9, 'Samuel', 'Reyes', 'WA-CDL-100533', '2021-10-01 09:00:00', 'Active', 'Ferry Captain'),
  (10, 'Hana', 'Sato', 'WA-CDL-100570', '2022-11-04 09:00:00', 'Active', 'Ferry Captain'),
  (11, 'Marcus', 'Bell', 'WA-CDL-100607', '2023-12-07 09:00:00', 'Active', 'Bus Operator'),
  (12, 'Aisha', 'Yusuf', 'WA-CDL-100644', '2012-01-10 09:00:00', 'Active', 'Bus Operator'),
  (13, 'Kevin', 'Pham', 'WA-CDL-100681', '2013-02-13 09:00:00', 'Active', 'Bus Operator'),
  (14, 'Rosa', 'Delgado', 'WA-CDL-100718', '2014-03-16 09:00:00', 'Active', 'Bus Operator'),
  (15, 'Omar', 'Haddad', 'WA-CDL-100755', '2015-04-19 09:00:00', 'Active', 'Bus Operator'),
  (16, 'Nora', 'Fitz', 'WA-CDL-100792', '2016-05-22 09:00:00', 'Active', 'Yard Operator'),
  (17, 'Ben', 'Carter', 'WA-CDL-100829', '2017-06-25 09:00:00', 'Active', 'Yard Operator'),
  (18, 'Ivy', 'Chen', 'WA-CDL-100866', '2018-07-01 09:00:00', 'Active', 'Yard Operator'),
  (19, 'Frank', 'Moss', 'WA-CDL-100903', '2019-08-04 09:00:00', 'On Leave', 'Bus Operator');

-- MaintenanceCrew: 13 rows

INSERT INTO `MaintenanceCrew` (`idMaintenanceCrew`, `firstName`, `lastName`, `specialty`, `availability`) VALUES
  (1, 'Luis', 'Ortega', 'Electrical', 1),
  (2, 'Megan', 'Price', 'Electrical', 1),
  (3, 'Dan', 'Wu', 'Mechanical', 1),
  (4, 'Fatima', 'Ali', 'Mechanical', 1),
  (5, 'Josh', 'Reed', 'Brakes', 1),
  (6, 'Kelly', 'Ng', 'Brakes', 1),
  (7, 'Victor', 'Ruiz', 'HVAC', 1),
  (8, 'Amy', 'Park', 'HVAC', 0),
  (9, 'Chris', 'Dunn', 'Body', 1),
  (10, 'Sofia', 'Rossi', 'Body', 1),
  (11, 'Ray', 'Olsen', 'Marine Engine', 1),
  (12, 'Tess', 'Lam', 'Marine Engine', 1),
  (13, 'Paul', 'Ivers', 'Mechanical', 1);

-- Vehicle: 16 rows

INSERT INTO `Vehicle` (`idVehicle`, `model`, `year`, `manufacturer`, `maximumCapacity`, `vin`, `lastStopId`, `currentStopId`, `idTransitType`) VALUES
  (1, 'S70 LRV', 2020, 'Siemens', 194, '1JTKNYNGR21YG0001', NULL, NULL, 1),
  (2, 'S70 LRV', 2021, 'Siemens', 194, '1GS8CPN7B80AS0002', NULL, NULL, 1),
  (3, 'Series 2 LRV', 2019, 'Siemens', 194, '16N4SMS1N0EZ70003', NULL, NULL, 1),
  (4, 'Series 2 LRV', 2020, 'Siemens', 194, '1VJMCRHYK4VDM0004', NULL, NULL, 1),
  (5, 'Tacoma Link Streetcar', 2021, 'Brookville', 66, '16K2TSLAGUZF00005', NULL, NULL, 2),
  (6, 'Tacoma Link Streetcar', 2022, 'Brookville', 66, '1ZRA75SN7Z7KC0006', NULL, NULL, 2),
  (7, 'Jumbo Mark II (Wenatchee)', 1998, 'Todd Pacific', 2500, '1ZW7N410H129M0007', NULL, NULL, 3),
  (8, 'Jumbo Mark II (Tacoma)', 1997, 'Todd Pacific', 2500, '10NC248DNJ3HM0008', NULL, NULL, 3),
  (9, 'Issaquah Class (Kitsap)', 1980, 'Marine Power', 1200, '15283LUWYTR6R0009', NULL, NULL, 3),
  (10, 'Olympic Class (Suquamish)', 2018, 'Vigor', 1500, '146ED6XKNDKSE0010', NULL, NULL, 3),
  (11, 'XDE60', 2023, 'New Flyer', 120, '1ZGW2XLDYXCL20011', NULL, NULL, 4),
  (12, 'XDE60', 2020, 'New Flyer', 120, '1JF581KH3KGBB0012', NULL, NULL, 4),
  (13, 'XDE60', 2021, 'New Flyer', 120, '19BE7Z8C2WCB10013', NULL, NULL, 4),
  (14, 'XDE60', 2022, 'New Flyer', 120, '1L3KCS031LD2L0014', NULL, NULL, 4),
  (15, 'XDE60', 2023, 'New Flyer', 120, '1AW4812NAPZV30015', NULL, NULL, 4),
  (16, 'XDE60', 2020, 'New Flyer', 120, '17SENBG2L1XJT0016', NULL, NULL, 4);

-- MaintenanceTask: 82 rows

INSERT INTO `MaintenanceTask` (`idMaintenanceTask`, `requiredSpecialty`, `issue`, `priority`, `dateAssigned`, `dateCompleted`, `idVehicle`) VALUES
  (1, 'Body', 'Door sticking', 2, '2025-11-09 08:00:00', '2025-11-10 16:00:00', 10),
  (2, 'Mechanical', 'Suspension noise', 2, '2025-11-16 08:00:00', '2025-11-19 16:00:00', 15),
  (3, 'Marine Engine', 'Shaft seal leak', 3, '2025-11-17 08:00:00', '2025-11-18 16:00:00', 7),
  (4, 'Mechanical', 'Coolant leak', 3, '2025-11-20 08:00:00', '2025-11-20 16:00:00', 1),
  (5, 'Body', 'Graffiti cleanup', 1, '2025-11-20 08:00:00', '2025-11-25 16:00:00', 6),
  (6, 'HVAC', 'AC not cooling', 1, '2025-11-20 08:00:00', '2025-11-22 16:00:00', 12),
  (7, 'Body', 'Cracked window', 2, '2025-11-22 08:00:00', '2025-11-25 16:00:00', 13),
  (8, 'Electrical', 'Pantograph arcing', 3, '2025-11-23 08:00:00', '2025-11-23 16:00:00', 2),
  (9, 'Marine Engine', 'Shaft seal leak', 1, '2025-11-23 08:00:00', '2025-11-25 16:00:00', 8),
  (10, 'Electrical', 'Traction motor fault', 3, '2025-12-02 08:00:00', '2025-12-03 16:00:00', 16),
  (11, 'Electrical', 'Lighting failure', 1, '2025-12-04 08:00:00', '2025-12-10 16:00:00', 4),
  (12, 'Electrical', 'Pantograph arcing', 1, '2025-12-07 08:00:00', '2025-12-12 16:00:00', 5),
  (13, 'Marine Engine', 'Shaft seal leak', 1, '2025-12-10 08:00:00', '2025-12-12 16:00:00', 9),
  (14, 'Electrical', 'Pantograph arcing', 1, '2025-12-10 08:00:00', '2025-12-12 16:00:00', 11),
  (15, 'Body', 'Graffiti cleanup', 3, '2025-12-11 08:00:00', '2025-12-12 16:00:00', 14),
  (16, 'Brakes', 'Air brake pressure low', 1, '2025-12-13 08:00:00', '2025-12-19 16:00:00', 3),
  (17, 'Body', 'Door sticking', 2, '2026-01-04 08:00:00', '2026-01-05 16:00:00', 7),
  (18, 'HVAC', 'Filter replacement', 3, '2026-01-15 08:00:00', '2026-01-16 16:00:00', 13),
  (19, 'Marine Engine', 'Fuel injector fault', 3, '2026-01-18 08:00:00', '2026-01-18 16:00:00', 10),
  (20, 'HVAC', 'Filter replacement', 2, '2026-01-23 08:00:00', '2026-01-25 16:00:00', 6),
  (21, 'Marine Engine', 'Fuel injector fault', 3, '2026-01-29 08:00:00', '2026-01-29 16:00:00', 8),
  (22, 'Electrical', 'Lighting failure', 1, '2026-01-30 08:00:00', '2026-02-04 16:00:00', 14),
  (23, 'Electrical', 'Traction motor fault', 1, '2026-02-06 08:00:00', '2026-02-12 16:00:00', 4),
  (24, 'Body', 'Door sticking', 1, '2026-02-10 08:00:00', '2026-02-14 16:00:00', 11),
  (25, 'Body', 'Door sticking', 1, '2026-02-11 08:00:00', '2026-02-16 16:00:00', 3),
  (26, 'Body', 'Door sticking', 3, '2026-02-13 08:00:00', '2026-02-13 16:00:00', 2),
  (27, 'Electrical', 'Traction motor fault', 2, '2026-02-13 08:00:00', '2026-02-16 16:00:00', 15),
  (28, 'HVAC', 'Filter replacement', 2, '2026-02-20 08:00:00', '2026-02-21 16:00:00', 16),
  (29, 'Brakes', 'Air brake pressure low', 2, '2026-02-28 08:00:00', '2026-03-01 16:00:00', 12),
  (30, 'Electrical', 'Lighting failure', 1, '2026-03-02 08:00:00', '2026-03-05 16:00:00', 9),
  (31, 'HVAC', 'Filter replacement', 2, '2026-03-06 08:00:00', '2026-03-07 16:00:00', 1),
  (32, 'Brakes', 'Rotor scoring', 3, '2026-03-13 08:00:00', '2026-03-13 16:00:00', 5),
  (33, 'Marine Engine', 'Fuel injector fault', 2, '2026-03-22 08:00:00', '2026-03-24 16:00:00', 8),
  (34, 'Mechanical', 'Suspension noise', 2, '2026-03-23 08:00:00', '2026-03-25 16:00:00', 10),
  (35, 'HVAC', 'Filter replacement', 2, '2026-04-02 08:00:00', '2026-04-04 16:00:00', 14),
  (36, 'HVAC', 'Heater blower failure', 2, '2026-04-07 08:00:00', '2026-04-10 16:00:00', 16),
  (37, 'Brakes', 'Brake pads worn', 2, '2026-04-11 08:00:00', '2026-04-14 16:00:00', 6),
  (38, 'Mechanical', 'Engine overheating', 2, '2026-04-14 08:00:00', '2026-04-15 16:00:00', 13),
  (39, 'Body', 'Cracked window', 2, '2026-04-22 08:00:00', '2026-04-24 16:00:00', 7),
  (40, 'Electrical', 'Traction motor fault', 3, '2026-04-30 08:00:00', '2026-04-30 16:00:00', 12),
  (41, 'Mechanical', 'Suspension noise', 1, '2026-05-04 08:00:00', '2026-05-07 16:00:00', 11),
  (42, 'Body', 'Cracked window', 1, '2026-05-14 08:00:00', '2026-05-20 16:00:00', 9),
  (43, 'Body', 'Door sticking', 1, '2026-05-16 08:00:00', '2026-05-20 16:00:00', 1),
  (44, 'Brakes', 'Brake pads worn', 3, '2026-05-18 08:00:00', '2026-05-19 16:00:00', 2),
  (45, 'Mechanical', 'Coolant leak', 3, '2026-05-21 08:00:00', '2026-05-22 16:00:00', 15),
  (46, 'Mechanical', 'Oil change', 1, '2026-05-24 08:00:00', '2026-05-27 16:00:00', 3),
  (47, 'Body', 'Graffiti cleanup', 3, '2026-05-26 08:00:00', '2026-05-26 16:00:00', 4),
  (48, 'Mechanical', 'Engine overheating', 2, '2026-05-27 08:00:00', '2026-05-29 16:00:00', 14),
  (49, 'Electrical', 'Lighting failure', 1, '2026-06-03 08:00:00', '2026-06-09 16:00:00', 10),
  (50, 'Electrical', 'Traction motor fault', 1, '2026-06-12 08:00:00', '2026-06-16 16:00:00', 16),
  (51, 'Body', 'Door sticking', 3, '2026-06-26 08:00:00', '2026-06-26 16:00:00', 5),
  (52, 'Marine Engine', 'Engine vibration', 2, '2026-06-27 08:00:00', '2026-06-29 16:00:00', 8),
  (53, 'Brakes', 'Rotor scoring', 3, '2026-06-30 08:00:00', '2026-07-01 16:00:00', 2),
  (54, 'Body', 'Cracked window', 3, '2026-07-13 08:00:00', '2026-07-13 16:00:00', 15),
  (55, 'Electrical', 'Lighting failure', 3, '2026-07-14 08:00:00', '2026-07-15 16:00:00', 13),
  (56, 'Body', 'Graffiti cleanup', 2, '2026-07-17 08:00:00', '2026-07-18 16:00:00', 4),
  (57, 'Body', 'Door sticking', 3, '2026-07-17 08:00:00', '2026-07-18 16:00:00', 6),
  (58, 'Body', 'Cracked window', 1, '2026-07-21 08:00:00', '2026-07-26 16:00:00', 9),
  (59, 'Mechanical', 'Coolant leak', 2, '2026-07-21 08:00:00', '2026-07-22 16:00:00', 14),
  (60, 'Electrical', 'Traction motor fault', 2, '2026-07-26 08:00:00', '2026-07-28 16:00:00', 7),
  (61, 'Electrical', 'Traction motor fault', 1, '2026-08-02 08:00:00', '2026-08-05 16:00:00', 11),
  (62, 'Mechanical', 'Engine overheating', 2, '2026-08-08 08:00:00', '2026-08-11 16:00:00', 3),
  (63, 'Electrical', 'Battery not holding charge', 3, '2026-08-17 08:00:00', '2026-08-18 16:00:00', 12),
  (64, 'Brakes', 'Brake pads worn', 2, '2026-08-29 08:00:00', '2026-09-01 16:00:00', 1),
  (65, 'Body', 'Graffiti cleanup', 2, '2026-09-01 08:00:00', '2026-09-03 16:00:00', 6),
  (66, 'Mechanical', 'Oil change', 2, '2026-09-14 08:00:00', '2026-09-16 16:00:00', 10),
  (67, 'Body', 'Door sticking', 2, '2026-09-15 08:00:00', '2026-09-18 16:00:00', 14),
  (68, 'Body', 'Graffiti cleanup', 1, '2026-09-21 08:00:00', '2026-09-23 16:00:00', 9),
  (69, 'Brakes', 'Air brake pressure low', 1, '2026-09-26 08:00:00', '2026-09-30 16:00:00', 2),
  (70, 'Body', 'Cracked window', 2, '2026-09-26 08:00:00', '2026-09-29 16:00:00', 4),
  (71, 'Brakes', 'Rotor scoring', 1, '2026-09-28 08:00:00', '2026-10-04 16:00:00', 16),
  (72, 'Body', 'Door sticking', 3, '2026-10-03 08:00:00', '2026-10-04 16:00:00', 8),
  (73, 'Brakes', 'Brake pads worn', 2, '2026-10-04 08:00:00', '2026-10-07 16:00:00', 5),
  (74, 'Electrical', 'Pantograph arcing', 3, '2026-10-10 08:00:00', '2026-10-11 16:00:00', 7),
  (75, 'Brakes', 'Air brake pressure low', 3, '2026-10-16 08:00:00', '2026-10-17 16:00:00', 3),
  (76, 'Electrical', 'Battery not holding charge', 2, '2026-10-21 08:00:00', '2026-10-24 16:00:00', 13),
  (77, 'Brakes', 'Air brake pressure low', 3, '2026-10-25 08:00:00', '2026-10-25 16:00:00', 11),
  (78, 'HVAC', 'AC not cooling', 1, '2026-10-29 08:00:00', '2026-11-04 16:00:00', 15),
  (79, 'Brakes', 'Air brake pressure low', 1, '2026-11-21 08:00:00', NULL, 12),
  (80, 'Marine Engine', 'Engine vibration', 2, '2026-11-23 08:00:00', NULL, 9),
  (81, 'HVAC', 'AC not cooling', 3, '2026-11-24 08:00:00', NULL, 3),
  (82, 'Electrical', 'Pantograph arcing', 1, '2026-11-25 08:00:00', NULL, 5);

-- Parts: 14 rows

INSERT INTO `Parts` (`idParts`, `name`, `cost`, `quantity`, `quantityLastBought`) VALUES
  (1, 'Brake Pad Set', 145.0, 22, 6),
  (2, 'Brake Rotor', 320.0, 19, 12),
  (3, 'Air Brake Valve', 410.0, 17, 20),
  (4, 'Traction Motor Brush', 85.0, 43, 10),
  (5, 'Pantograph Carbon Strip', 260.0, 30, 4),
  (6, 'Battery Module', 1800.0, 13, 20),
  (7, 'Door Actuator', 540.0, 20, 12),
  (8, 'Window Glass Panel', 390.0, 55, 10),
  (9, 'HVAC Compressor', 2300.0, 7, 10),
  (10, 'Cabin Air Filter', 35.0, 55, 6),
  (11, 'Engine Oil (5 gal)', 95.0, 33, 6),
  (12, 'Coolant Pump', 610.0, 11, 20),
  (13, 'Marine Fuel Injector', 1250.0, 8, 20),
  (14, 'Propeller Shaft Seal', 980.0, 8, 20);

-- MaintenanceEquipment: 8 rows

INSERT INTO `MaintenanceEquipment` (`idMaintenanceEquipment`, `name`, `type`, `status`, `cost`, `idLastOperated`) VALUES
  (1, 'Vehicle Lift #1', 'Lift', 1, 48000.0, 11),
  (2, 'Diagnostic Scanner', 'Diagnostic', 1, 6500.0, 15),
  (3, 'Wheel Truing Lathe', 'Machining', 1, 210000.0, 11),
  (4, 'Brake Tester', 'Diagnostic', 1, 15000.0, 5),
  (5, 'Welding Rig', 'Fabrication', 1, 9000.0, 8),
  (6, 'Marine Engine Hoist', 'Lift', 1, 72000.0, 8),
  (7, 'HVAC Recovery Unit', 'HVAC', 0, 4200.0, 15),
  (8, 'Pressure Washer', 'Cleaning', 1, 2500.0, 8);

-- MaintenanceTask_has_Parts: 123 rows

INSERT INTO `MaintenanceTask_has_Parts` (`MaintenanceTask_idMaintenanceTask`, `Parts_idParts`, `quantityUsed`) VALUES
  (1, 8, 3),
  (2, 12, 1),
  (2, 11, 1),
  (3, 13, 1),
  (3, 14, 1),
  (4, 11, 1),
  (4, 12, 1),
  (5, 8, 3),
  (6, 9, 1),
  (7, 7, 1),
  (7, 8, 4),
  (8, 5, 2),
  (8, 4, 2),
  (9, 13, 1),
  (9, 14, 1),
  (10, 4, 3),
  (10, 5, 1),
  (11, 6, 1),
  (12, 5, 3),
  (12, 4, 1),
  (13, 13, 1),
  (14, 4, 1),
  (14, 6, 1),
  (15, 7, 1),
  (16, 3, 2),
  (16, 1, 4),
  (17, 8, 3),
  (17, 7, 1),
  (18, 10, 1),
  (19, 14, 1),
  (20, 9, 1),
  (20, 10, 3),
  (21, 14, 1),
  (22, 4, 4),
  (22, 6, 1),
  (23, 5, 2),
  (23, 4, 1),
  (24, 7, 1),
  (24, 8, 1),
  (25, 8, 4),
  (26, 7, 1),
  (27, 5, 4),
  (27, 4, 2),
  (28, 9, 1),
  (29, 1, 4),
  (30, 5, 4),
  (30, 6, 1),
  (31, 9, 1),
  (31, 10, 3),
  (32, 3, 3),
  (33, 13, 1),
  (33, 14, 1),
  (34, 12, 1),
  (35, 10, 3),
  (35, 9, 1),
  (36, 9, 1),
  (36, 10, 2),
  (37, 2, 2),
  (37, 1, 4),
  (38, 12, 1),
  (38, 11, 3),
  (39, 7, 1),
  (39, 8, 3),
  (40, 6, 1),
  (41, 11, 4),
  (41, 12, 1),
  (42, 8, 3),
  (42, 7, 1),
  (43, 8, 1),
  (44, 3, 1),
  (45, 11, 3),
  (45, 12, 1),
  (46, 11, 2),
  (46, 12, 1),
  (47, 8, 4),
  (48, 11, 1),
  (49, 4, 3),
  (50, 6, 1),
  (50, 5, 4),
  (51, 7, 1),
  (51, 8, 2),
  (52, 13, 1),
  (52, 14, 1),
  (53, 1, 2),
  (53, 3, 3),
  (54, 8, 4),
  (55, 6, 1),
  (56, 8, 4),
  (56, 7, 1),
  (57, 7, 1),
  (57, 8, 1),
  (58, 8, 1),
  (58, 7, 1),
  (59, 11, 4),
  (59, 12, 1),
  (60, 5, 3),
  (60, 6, 1),
  (61, 5, 3),
  (61, 6, 1),
  (62, 11, 1),
  (63, 4, 4),
  (63, 6, 1),
  (64, 2, 4),
  (64, 1, 4),
  (65, 7, 1),
  (66, 12, 1),
  (66, 11, 1),
  (67, 8, 4),
  (68, 7, 1),
  (68, 8, 3),
  (69, 2, 1),
  (70, 7, 1),
  (70, 8, 1),
  (71, 3, 1),
  (72, 8, 1),
  (73, 2, 2),
  (73, 1, 1),
  (74, 6, 1),
  (75, 3, 2),
  (76, 6, 1),
  (77, 3, 3),
  (77, 2, 1),
  (78, 10, 3);

-- MaintenanceEquipment_has_MaintenanceTask: 138 rows

INSERT INTO `MaintenanceEquipment_has_MaintenanceTask` (`idMaintenanceEquipment`, `idMaintenanceTask`, `hoursUsed`) VALUES
  (8, 1, '02:30:00'),
  (5, 1, '02:15:00'),
  (2, 2, '02:30:00'),
  (1, 2, '04:15:00'),
  (6, 3, '03:45:00'),
  (5, 3, '03:30:00'),
  (1, 4, '01:15:00'),
  (2, 4, '02:30:00'),
  (8, 5, '04:15:00'),
  (5, 5, '01:15:00'),
  (2, 6, '03:00:00'),
  (7, 6, '03:30:00'),
  (5, 7, '03:30:00'),
  (8, 7, '01:45:00'),
  (2, 8, '03:45:00'),
  (6, 9, '01:15:00'),
  (5, 9, '01:00:00'),
  (2, 10, '03:15:00'),
  (2, 11, '04:15:00'),
  (2, 12, '05:30:00'),
  (6, 13, '02:30:00'),
  (5, 13, '01:45:00'),
  (2, 14, '05:45:00'),
  (5, 15, '01:45:00'),
  (8, 15, '03:15:00'),
  (1, 16, '02:00:00'),
  (4, 16, '01:00:00'),
  (5, 17, '02:45:00'),
  (8, 17, '03:30:00'),
  (7, 18, '01:15:00'),
  (2, 18, '04:45:00'),
  (6, 19, '03:30:00'),
  (5, 19, '01:45:00'),
  (7, 20, '02:15:00'),
  (2, 20, '02:45:00'),
  (5, 21, '04:30:00'),
  (6, 21, '02:00:00'),
  (2, 22, '03:15:00'),
  (2, 23, '02:15:00'),
  (8, 24, '02:00:00'),
  (5, 24, '02:30:00'),
  (5, 25, '01:15:00'),
  (8, 25, '03:30:00'),
  (8, 26, '03:00:00'),
  (5, 26, '01:45:00'),
  (2, 27, '03:15:00'),
  (2, 28, '02:30:00'),
  (7, 28, '02:00:00'),
  (1, 29, '02:00:00'),
  (3, 29, '02:00:00'),
  (2, 30, '02:45:00'),
  (2, 31, '05:15:00'),
  (7, 31, '02:00:00'),
  (1, 32, '03:15:00'),
  (3, 32, '01:15:00'),
  (6, 33, '02:15:00'),
  (5, 33, '02:45:00'),
  (2, 34, '02:15:00'),
  (1, 34, '01:15:00'),
  (2, 35, '01:00:00'),
  (7, 35, '04:00:00'),
  (7, 36, '01:15:00'),
  (2, 36, '02:15:00'),
  (4, 37, '05:30:00'),
  (3, 37, '04:15:00'),
  (1, 38, '03:00:00'),
  (2, 38, '02:30:00'),
  (5, 39, '01:45:00'),
  (8, 39, '01:00:00'),
  (2, 40, '02:30:00'),
  (2, 41, '01:30:00'),
  (1, 41, '01:00:00'),
  (5, 42, '05:30:00'),
  (8, 42, '01:15:00'),
  (5, 43, '02:30:00'),
  (8, 43, '03:30:00'),
  (3, 44, '02:45:00'),
  (4, 44, '04:15:00'),
  (1, 45, '03:30:00'),
  (2, 45, '01:15:00'),
  (1, 46, '03:45:00'),
  (2, 46, '05:15:00'),
  (8, 47, '02:00:00'),
  (5, 47, '01:00:00'),
  (1, 48, '05:00:00'),
  (2, 48, '05:15:00'),
  (2, 49, '01:15:00'),
  (2, 50, '02:30:00'),
  (8, 51, '01:00:00'),
  (5, 51, '01:00:00'),
  (5, 52, '02:00:00'),
  (6, 52, '02:30:00'),
  (4, 53, '05:00:00'),
  (1, 53, '02:30:00'),
  (5, 54, '01:15:00'),
  (8, 54, '04:45:00'),
  (2, 55, '03:30:00'),
  (8, 56, '03:00:00'),
  (5, 56, '01:15:00'),
  (8, 57, '04:00:00'),
  (5, 57, '03:30:00'),
  (8, 58, '01:15:00'),
  (5, 58, '05:15:00'),
  (2, 59, '03:15:00'),
  (1, 59, '03:15:00'),
  (2, 60, '04:30:00'),
  (2, 61, '02:00:00'),
  (1, 62, '02:30:00'),
  (2, 62, '02:30:00'),
  (2, 63, '01:30:00'),
  (3, 64, '02:30:00'),
  (1, 64, '02:00:00'),
  (5, 65, '02:00:00'),
  (8, 65, '02:30:00'),
  (2, 66, '01:00:00'),
  (1, 66, '04:15:00'),
  (8, 67, '05:15:00'),
  (5, 67, '04:00:00'),
  (5, 68, '05:15:00'),
  (8, 68, '05:15:00'),
  (4, 69, '01:15:00'),
  (3, 69, '02:30:00'),
  (8, 70, '05:30:00'),
  (5, 70, '05:45:00'),
  (1, 71, '01:15:00'),
  (4, 71, '03:00:00'),
  (5, 72, '01:00:00'),
  (8, 72, '01:15:00'),
  (4, 73, '03:30:00'),
  (1, 73, '02:45:00'),
  (2, 74, '03:45:00'),
  (3, 75, '01:30:00'),
  (1, 75, '02:30:00'),
  (2, 76, '03:45:00'),
  (3, 77, '02:45:00'),
  (1, 77, '04:30:00'),
  (2, 78, '01:15:00'),
  (7, 78, '01:15:00');

-- VehicleServiceHistory: 78 rows

INSERT INTO `VehicleServiceHistory` (`idService`, `serviceDate`, `serviceCost`, `idVehicle`) VALUES
  (1, '2025-11-10 16:00:00', 1573.75, 10),
  (2, '2025-11-19 16:00:00', 1278.75, 15),
  (3, '2025-11-18 16:00:00', 2846.25, 7),
  (4, '2025-11-20 16:00:00', 1023.75, 1),
  (5, '2025-11-25 16:00:00', 1637.5, 6),
  (6, '2025-11-22 16:00:00', 2852.5, 12),
  (7, '2025-11-25 16:00:00', 2546.25, 13),
  (8, '2025-11-23 16:00:00', 1008.75, 2),
  (9, '2025-11-25 16:00:00', 2421.25, 8),
  (10, '2025-12-03 16:00:00', 791.25, 16),
  (11, '2025-12-10 16:00:00', 2161.25, 4),
  (12, '2025-12-12 16:00:00', 1332.5, 5),
  (13, '2025-12-12 16:00:00', 1611.25, 9),
  (14, '2025-12-12 16:00:00', 2373.75, 11),
  (15, '2025-12-12 16:00:00', 965.0, 14),
  (16, '2025-12-19 16:00:00', 1655.0, 3),
  (17, '2026-01-05 16:00:00', 2241.25, 7),
  (18, '2026-01-16 16:00:00', 545.0, 13),
  (19, '2026-01-18 16:00:00', 1426.25, 10),
  (20, '2026-01-25 16:00:00', 2830.0, 6),
  (21, '2026-01-29 16:00:00', 1532.5, 8),
  (22, '2026-02-04 16:00:00', 2416.25, 14),
  (23, '2026-02-12 16:00:00', 796.25, 4),
  (24, '2026-02-14 16:00:00', 1312.5, 11),
  (25, '2026-02-16 16:00:00', 1963.75, 3),
  (26, '2026-02-13 16:00:00', 943.75, 2),
  (27, '2026-02-16 16:00:00', 1486.25, 15),
  (28, '2026-02-21 16:00:00', 2682.5, 16),
  (29, '2026-03-01 16:00:00', 920.0, 12),
  (30, '2026-03-05 16:00:00', 3073.75, 9),
  (31, '2026-03-07 16:00:00', 3021.25, 1),
  (32, '2026-03-13 16:00:00', 1612.5, 5),
  (33, '2026-03-24 16:00:00', 2655.0, 8),
  (34, '2026-03-25 16:00:00', 907.5, 10),
  (35, '2026-04-04 16:00:00', 2830.0, 14),
  (36, '2026-04-10 16:00:00', 2667.5, 16),
  (37, '2026-04-14 16:00:00', 2048.75, 6),
  (38, '2026-04-15 16:00:00', 1362.5, 13),
  (39, '2026-04-24 16:00:00', 1943.75, 7),
  (40, '2026-04-30 16:00:00', 2012.5, 12),
  (41, '2026-05-07 16:00:00', 1202.5, 11),
  (42, '2026-05-20 16:00:00', 2283.75, 9),
  (43, '2026-05-20 16:00:00', 900.0, 1),
  (44, '2026-05-19 16:00:00', 1005.0, 2),
  (45, '2026-05-22 16:00:00', 1298.75, 15),
  (46, '2026-05-27 16:00:00', 1565.0, 3),
  (47, '2026-05-26 16:00:00', 1815.0, 4),
  (48, '2026-05-29 16:00:00', 966.25, 14),
  (49, '2026-06-09 16:00:00', 361.25, 10),
  (50, '2026-06-16 16:00:00', 3052.5, 16),
  (51, '2026-06-26 16:00:00', 1490.0, 5),
  (52, '2026-06-29 16:00:00', 2612.5, 8),
  (53, '2026-07-01 16:00:00', 2157.5, 2),
  (54, '2026-07-13 16:00:00', 2070.0, 15),
  (55, '2026-07-15 16:00:00', 2097.5, 13),
  (56, '2026-07-18 16:00:00', 2461.25, 4),
  (57, '2026-07-18 16:00:00', 1567.5, 6),
  (58, '2026-07-26 16:00:00', 1482.5, 9),
  (59, '2026-07-22 16:00:00', 1542.5, 14),
  (60, '2026-07-28 16:00:00', 2962.5, 7),
  (61, '2026-08-05 16:00:00', 2750.0, 11),
  (62, '2026-08-11 16:00:00', 520.0, 3),
  (63, '2026-08-18 16:00:00', 2267.5, 12),
  (64, '2026-09-01 16:00:00', 2242.5, 1),
  (65, '2026-09-03 16:00:00', 922.5, 6),
  (66, '2026-09-16 16:00:00', 1151.25, 10),
  (67, '2026-09-18 16:00:00', 2346.25, 14),
  (68, '2026-09-23 16:00:00', 2602.5, 9),
  (69, '2026-09-30 16:00:00', 638.75, 2),
  (70, '2026-09-29 16:00:00', 1886.25, 4),
  (71, '2026-10-04 16:00:00', 771.25, 16),
  (72, '2026-10-04 16:00:00', 581.25, 8),
  (73, '2026-10-07 16:00:00', 1316.25, 5),
  (74, '2026-10-11 16:00:00', 2118.75, 7),
  (75, '2026-10-17 16:00:00', 1160.0, 3),
  (76, '2026-10-24 16:00:00', 2118.75, 13),
  (77, '2026-10-25 16:00:00', 2166.25, 11),
  (78, '2026-11-04 16:00:00', 317.5, 15);

-- TripScheduler: 793 rows

INSERT INTO `TripScheduler` (`idTripScheduler`, `arrivalTime`, `departureTime`, `idRoutes`, `idVehicle`) VALUES
  (1, '2026-10-01 06:51:00', '2026-10-01 06:00:00', 1, 1),
  (2, '2026-10-01 18:21:00', '2026-10-01 17:30:00', 1, 2),
  (3, '2026-10-01 07:15:00', '2026-10-01 07:00:00', 2, 5),
  (4, '2026-10-01 16:15:00', '2026-10-01 16:00:00', 2, 6),
  (5, '2026-10-01 07:45:00', '2026-10-01 07:10:00', 3, 7),
  (6, '2026-10-01 18:05:00', '2026-10-01 17:30:00', 3, 8),
  (7, '2026-10-01 09:30:00', '2026-10-01 08:30:00', 4, 9),
  (8, '2026-10-01 07:20:00', '2026-10-01 06:40:00', 5, 10),
  (9, '2026-10-01 16:30:00', '2026-10-01 15:50:00', 5, 7),
  (10, '2026-10-01 07:02:00', '2026-10-01 06:30:00', 6, 11),
  (11, '2026-10-01 17:02:00', '2026-10-01 16:30:00', 6, 12),
  (12, '2026-10-01 06:39:00', '2026-10-01 06:15:00', 7, 13),
  (13, '2026-10-01 17:24:00', '2026-10-01 17:00:00', 7, 14),
  (14, '2026-10-02 06:51:00', '2026-10-02 06:00:00', 1, 3),
  (15, '2026-10-02 18:21:00', '2026-10-02 17:30:00', 1, 4),
  (16, '2026-10-02 07:15:00', '2026-10-02 07:00:00', 2, 5),
  (17, '2026-10-02 16:15:00', '2026-10-02 16:00:00', 2, 6),
  (18, '2026-10-02 07:45:00', '2026-10-02 07:10:00', 3, 8),
  (19, '2026-10-02 18:05:00', '2026-10-02 17:30:00', 3, 9),
  (20, '2026-10-02 09:30:00', '2026-10-02 08:30:00', 4, 10),
  (21, '2026-10-02 07:20:00', '2026-10-02 06:40:00', 5, 7),
  (22, '2026-10-02 16:30:00', '2026-10-02 15:50:00', 5, 8),
  (23, '2026-10-02 07:02:00', '2026-10-02 06:30:00', 6, 15),
  (24, '2026-10-02 17:02:00', '2026-10-02 16:30:00', 6, 11),
  (25, '2026-10-02 06:39:00', '2026-10-02 06:15:00', 7, 12),
  (26, '2026-10-02 17:24:00', '2026-10-02 17:00:00', 7, 13),
  (27, '2026-10-03 06:51:00', '2026-10-03 06:00:00', 1, 1),
  (28, '2026-10-03 18:21:00', '2026-10-03 17:30:00', 1, 2),
  (29, '2026-10-03 07:15:00', '2026-10-03 07:00:00', 2, 5),
  (30, '2026-10-03 16:15:00', '2026-10-03 16:00:00', 2, 6),
  (31, '2026-10-03 07:45:00', '2026-10-03 07:10:00', 3, 9),
  (32, '2026-10-03 18:05:00', '2026-10-03 17:30:00', 3, 10),
  (33, '2026-10-03 09:30:00', '2026-10-03 08:30:00', 4, 7),
  (34, '2026-10-03 07:20:00', '2026-10-03 06:40:00', 5, 10),
  (35, '2026-10-03 16:30:00', '2026-10-03 15:50:00', 5, 7),
  (36, '2026-10-03 07:02:00', '2026-10-03 06:30:00', 6, 14),
  (37, '2026-10-03 17:02:00', '2026-10-03 16:30:00', 6, 15),
  (38, '2026-10-03 06:39:00', '2026-10-03 06:15:00', 7, 11),
  (39, '2026-10-03 17:24:00', '2026-10-03 17:00:00', 7, 12),
  (40, '2026-10-04 06:51:00', '2026-10-04 06:00:00', 1, 3),
  (41, '2026-10-04 18:21:00', '2026-10-04 17:30:00', 1, 4),
  (42, '2026-10-04 07:15:00', '2026-10-04 07:00:00', 2, 6),
  (43, '2026-10-04 16:15:00', '2026-10-04 16:00:00', 2, 6),
  (44, '2026-10-04 07:45:00', '2026-10-04 07:10:00', 3, 8),
  (45, '2026-10-04 18:05:00', '2026-10-04 17:30:00', 3, 9),
  (46, '2026-10-04 09:30:00', '2026-10-04 08:30:00', 4, 10),
  (47, '2026-10-04 07:20:00', '2026-10-04 06:40:00', 5, 7),
  (48, '2026-10-04 16:30:00', '2026-10-04 15:50:00', 5, 8),
  (49, '2026-10-04 07:02:00', '2026-10-04 06:30:00', 6, 13),
  (50, '2026-10-04 17:02:00', '2026-10-04 16:30:00', 6, 14),
  (51, '2026-10-04 06:39:00', '2026-10-04 06:15:00', 7, 15),
  (52, '2026-10-04 17:24:00', '2026-10-04 17:00:00', 7, 16),
  (53, '2026-10-05 06:51:00', '2026-10-05 06:00:00', 1, 1),
  (54, '2026-10-05 18:21:00', '2026-10-05 17:30:00', 1, 2),
  (55, '2026-10-05 07:15:00', '2026-10-05 07:00:00', 2, 5),
  (56, '2026-10-05 16:15:00', '2026-10-05 16:00:00', 2, 6),
  (57, '2026-10-05 07:45:00', '2026-10-05 07:10:00', 3, 9),
  (58, '2026-10-05 18:05:00', '2026-10-05 17:30:00', 3, 10),
  (59, '2026-10-05 09:30:00', '2026-10-05 08:30:00', 4, 7),
  (60, '2026-10-05 07:20:00', '2026-10-05 06:40:00', 5, 8),
  (61, '2026-10-05 16:30:00', '2026-10-05 15:50:00', 5, 9),
  (62, '2026-10-05 07:02:00', '2026-10-05 06:30:00', 6, 11),
  (63, '2026-10-05 17:02:00', '2026-10-05 16:30:00', 6, 12),
  (64, '2026-10-05 06:39:00', '2026-10-05 06:15:00', 7, 13),
  (65, '2026-10-05 17:24:00', '2026-10-05 17:00:00', 7, 14),
  (66, '2026-10-06 06:51:00', '2026-10-06 06:00:00', 1, 3),
  (67, '2026-10-06 18:21:00', '2026-10-06 17:30:00', 1, 4),
  (68, '2026-10-06 07:15:00', '2026-10-06 07:00:00', 2, 5),
  (69, '2026-10-06 16:15:00', '2026-10-06 16:00:00', 2, 6),
  (70, '2026-10-06 07:45:00', '2026-10-06 07:10:00', 3, 10),
  (71, '2026-10-06 18:05:00', '2026-10-06 17:30:00', 3, 7),
  (72, '2026-10-06 09:30:00', '2026-10-06 08:30:00', 4, 8),
  (73, '2026-10-06 07:20:00', '2026-10-06 06:40:00', 5, 9),
  (74, '2026-10-06 16:30:00', '2026-10-06 15:50:00', 5, 10),
  (75, '2026-10-06 07:02:00', '2026-10-06 06:30:00', 6, 15),
  (76, '2026-10-06 17:02:00', '2026-10-06 16:30:00', 6, 16),
  (77, '2026-10-06 06:39:00', '2026-10-06 06:15:00', 7, 11),
  (78, '2026-10-06 17:24:00', '2026-10-06 17:00:00', 7, 12),
  (79, '2026-10-07 06:51:00', '2026-10-07 06:00:00', 1, 1),
  (80, '2026-10-07 18:21:00', '2026-10-07 17:30:00', 1, 2),
  (81, '2026-10-07 07:15:00', '2026-10-07 07:00:00', 2, 5),
  (82, '2026-10-07 16:15:00', '2026-10-07 16:00:00', 2, 6),
  (83, '2026-10-07 07:45:00', '2026-10-07 07:10:00', 3, 7),
  (84, '2026-10-07 18:05:00', '2026-10-07 17:30:00', 3, 8),
  (85, '2026-10-07 09:30:00', '2026-10-07 08:30:00', 4, 9),
  (86, '2026-10-07 07:20:00', '2026-10-07 06:40:00', 5, 10),
  (87, '2026-10-07 16:30:00', '2026-10-07 15:50:00', 5, 7),
  (88, '2026-10-07 07:02:00', '2026-10-07 06:30:00', 6, 13),
  (89, '2026-10-07 17:02:00', '2026-10-07 16:30:00', 6, 14),
  (90, '2026-10-07 06:39:00', '2026-10-07 06:15:00', 7, 15),
  (91, '2026-10-07 17:24:00', '2026-10-07 17:00:00', 7, 16),
  (92, '2026-10-08 06:51:00', '2026-10-08 06:00:00', 1, 3),
  (93, '2026-10-08 18:21:00', '2026-10-08 17:30:00', 1, 4),
  (94, '2026-10-08 07:15:00', '2026-10-08 07:00:00', 2, 5),
  (95, '2026-10-08 16:15:00', '2026-10-08 16:00:00', 2, 6),
  (96, '2026-10-08 07:45:00', '2026-10-08 07:10:00', 3, 8),
  (97, '2026-10-08 18:05:00', '2026-10-08 17:30:00', 3, 9),
  (98, '2026-10-08 09:30:00', '2026-10-08 08:30:00', 4, 10),
  (99, '2026-10-08 07:20:00', '2026-10-08 06:40:00', 5, 7),
  (100, '2026-10-08 16:30:00', '2026-10-08 15:50:00', 5, 8),
  (101, '2026-10-08 07:02:00', '2026-10-08 06:30:00', 6, 11),
  (102, '2026-10-08 17:02:00', '2026-10-08 16:30:00', 6, 12),
  (103, '2026-10-08 06:39:00', '2026-10-08 06:15:00', 7, 13),
  (104, '2026-10-08 17:24:00', '2026-10-08 17:00:00', 7, 14),
  (105, '2026-10-09 06:51:00', '2026-10-09 06:00:00', 1, 1),
  (106, '2026-10-09 18:21:00', '2026-10-09 17:30:00', 1, 2),
  (107, '2026-10-09 07:15:00', '2026-10-09 07:00:00', 2, 5),
  (108, '2026-10-09 16:15:00', '2026-10-09 16:00:00', 2, 6),
  (109, '2026-10-09 07:45:00', '2026-10-09 07:10:00', 3, 9),
  (110, '2026-10-09 18:05:00', '2026-10-09 17:30:00', 3, 10),
  (111, '2026-10-09 09:30:00', '2026-10-09 08:30:00', 4, 7),
  (112, '2026-10-09 07:20:00', '2026-10-09 06:40:00', 5, 8),
  (113, '2026-10-09 16:30:00', '2026-10-09 15:50:00', 5, 9),
  (114, '2026-10-09 07:02:00', '2026-10-09 06:30:00', 6, 15),
  (115, '2026-10-09 17:02:00', '2026-10-09 16:30:00', 6, 16),
  (116, '2026-10-09 06:39:00', '2026-10-09 06:15:00', 7, 11),
  (117, '2026-10-09 17:24:00', '2026-10-09 17:00:00', 7, 12),
  (118, '2026-10-10 06:51:00', '2026-10-10 06:00:00', 1, 3),
  (119, '2026-10-10 18:21:00', '2026-10-10 17:30:00', 1, 4),
  (120, '2026-10-10 07:15:00', '2026-10-10 07:00:00', 2, 5),
  (121, '2026-10-10 16:15:00', '2026-10-10 16:00:00', 2, 6),
  (122, '2026-10-10 07:45:00', '2026-10-10 07:10:00', 3, 10),
  (123, '2026-10-10 18:05:00', '2026-10-10 17:30:00', 3, 8),
  (124, '2026-10-10 09:30:00', '2026-10-10 08:30:00', 4, 9),
  (125, '2026-10-10 07:20:00', '2026-10-10 06:40:00', 5, 8),
  (126, '2026-10-10 16:30:00', '2026-10-10 15:50:00', 5, 9),
  (127, '2026-10-10 07:02:00', '2026-10-10 06:30:00', 6, 13),
  (128, '2026-10-10 17:02:00', '2026-10-10 16:30:00', 6, 14),
  (129, '2026-10-10 06:39:00', '2026-10-10 06:15:00', 7, 15),
  (130, '2026-10-10 17:24:00', '2026-10-10 17:00:00', 7, 16),
  (131, '2026-10-11 06:51:00', '2026-10-11 06:00:00', 1, 1),
  (132, '2026-10-11 18:21:00', '2026-10-11 17:30:00', 1, 2),
  (133, '2026-10-11 07:15:00', '2026-10-11 07:00:00', 2, 5),
  (134, '2026-10-11 16:15:00', '2026-10-11 16:00:00', 2, 6),
  (135, '2026-10-11 07:45:00', '2026-10-11 07:10:00', 3, 10),
  (136, '2026-10-11 18:05:00', '2026-10-11 17:30:00', 3, 7),
  (137, '2026-10-11 09:30:00', '2026-10-11 08:30:00', 4, 8),
  (138, '2026-10-11 07:20:00', '2026-10-11 06:40:00', 5, 9),
  (139, '2026-10-11 16:30:00', '2026-10-11 15:50:00', 5, 10),
  (140, '2026-10-11 07:02:00', '2026-10-11 06:30:00', 6, 11),
  (141, '2026-10-11 17:02:00', '2026-10-11 16:30:00', 6, 12),
  (142, '2026-10-11 06:39:00', '2026-10-11 06:15:00', 7, 13),
  (143, '2026-10-11 17:24:00', '2026-10-11 17:00:00', 7, 14),
  (144, '2026-10-12 06:51:00', '2026-10-12 06:00:00', 1, 3),
  (145, '2026-10-12 18:21:00', '2026-10-12 17:30:00', 1, 4),
  (146, '2026-10-12 07:15:00', '2026-10-12 07:00:00', 2, 5),
  (147, '2026-10-12 16:15:00', '2026-10-12 16:00:00', 2, 6),
  (148, '2026-10-12 07:45:00', '2026-10-12 07:10:00', 3, 7),
  (149, '2026-10-12 18:05:00', '2026-10-12 17:30:00', 3, 8),
  (150, '2026-10-12 09:30:00', '2026-10-12 08:30:00', 4, 9),
  (151, '2026-10-12 07:20:00', '2026-10-12 06:40:00', 5, 10),
  (152, '2026-10-12 16:30:00', '2026-10-12 15:50:00', 5, 7),
  (153, '2026-10-12 07:02:00', '2026-10-12 06:30:00', 6, 15),
  (154, '2026-10-12 17:02:00', '2026-10-12 16:30:00', 6, 16),
  (155, '2026-10-12 06:39:00', '2026-10-12 06:15:00', 7, 11),
  (156, '2026-10-12 17:24:00', '2026-10-12 17:00:00', 7, 12),
  (157, '2026-10-13 06:51:00', '2026-10-13 06:00:00', 1, 1),
  (158, '2026-10-13 18:21:00', '2026-10-13 17:30:00', 1, 2),
  (159, '2026-10-13 07:15:00', '2026-10-13 07:00:00', 2, 5),
  (160, '2026-10-13 16:15:00', '2026-10-13 16:00:00', 2, 6),
  (161, '2026-10-13 07:45:00', '2026-10-13 07:10:00', 3, 8),
  (162, '2026-10-13 18:05:00', '2026-10-13 17:30:00', 3, 9),
  (163, '2026-10-13 09:30:00', '2026-10-13 08:30:00', 4, 10),
  (164, '2026-10-13 07:20:00', '2026-10-13 06:40:00', 5, 7),
  (165, '2026-10-13 16:30:00', '2026-10-13 15:50:00', 5, 8),
  (166, '2026-10-13 07:02:00', '2026-10-13 06:30:00', 6, 13),
  (167, '2026-10-13 17:02:00', '2026-10-13 16:30:00', 6, 14),
  (168, '2026-10-13 06:39:00', '2026-10-13 06:15:00', 7, 15),
  (169, '2026-10-13 17:24:00', '2026-10-13 17:00:00', 7, 16),
  (170, '2026-10-14 06:51:00', '2026-10-14 06:00:00', 1, 3),
  (171, '2026-10-14 18:21:00', '2026-10-14 17:30:00', 1, 4),
  (172, '2026-10-14 07:15:00', '2026-10-14 07:00:00', 2, 5),
  (173, '2026-10-14 16:15:00', '2026-10-14 16:00:00', 2, 6),
  (174, '2026-10-14 07:45:00', '2026-10-14 07:10:00', 3, 9),
  (175, '2026-10-14 18:05:00', '2026-10-14 17:30:00', 3, 10),
  (176, '2026-10-14 09:30:00', '2026-10-14 08:30:00', 4, 7),
  (177, '2026-10-14 07:20:00', '2026-10-14 06:40:00', 5, 8),
  (178, '2026-10-14 16:30:00', '2026-10-14 15:50:00', 5, 9),
  (179, '2026-10-14 07:02:00', '2026-10-14 06:30:00', 6, 11),
  (180, '2026-10-14 17:02:00', '2026-10-14 16:30:00', 6, 12),
  (181, '2026-10-14 06:39:00', '2026-10-14 06:15:00', 7, 13),
  (182, '2026-10-14 17:24:00', '2026-10-14 17:00:00', 7, 14),
  (183, '2026-10-15 06:51:00', '2026-10-15 06:00:00', 1, 1),
  (184, '2026-10-15 18:21:00', '2026-10-15 17:30:00', 1, 2),
  (185, '2026-10-15 07:15:00', '2026-10-15 07:00:00', 2, 5),
  (186, '2026-10-15 16:15:00', '2026-10-15 16:00:00', 2, 6),
  (187, '2026-10-15 07:45:00', '2026-10-15 07:10:00', 3, 10),
  (188, '2026-10-15 18:05:00', '2026-10-15 17:30:00', 3, 7),
  (189, '2026-10-15 09:30:00', '2026-10-15 08:30:00', 4, 8),
  (190, '2026-10-15 07:20:00', '2026-10-15 06:40:00', 5, 9),
  (191, '2026-10-15 16:30:00', '2026-10-15 15:50:00', 5, 10),
  (192, '2026-10-15 07:02:00', '2026-10-15 06:30:00', 6, 15),
  (193, '2026-10-15 17:02:00', '2026-10-15 16:30:00', 6, 16),
  (194, '2026-10-15 06:39:00', '2026-10-15 06:15:00', 7, 11),
  (195, '2026-10-15 17:24:00', '2026-10-15 17:00:00', 7, 12),
  (196, '2026-10-16 06:51:00', '2026-10-16 06:00:00', 1, 4),
  (197, '2026-10-16 18:21:00', '2026-10-16 17:30:00', 1, 1),
  (198, '2026-10-16 07:15:00', '2026-10-16 07:00:00', 2, 5),
  (199, '2026-10-16 16:15:00', '2026-10-16 16:00:00', 2, 6),
  (200, '2026-10-16 07:45:00', '2026-10-16 07:10:00', 3, 7),
  (201, '2026-10-16 18:05:00', '2026-10-16 17:30:00', 3, 8),
  (202, '2026-10-16 09:30:00', '2026-10-16 08:30:00', 4, 9),
  (203, '2026-10-16 07:20:00', '2026-10-16 06:40:00', 5, 10),
  (204, '2026-10-16 16:30:00', '2026-10-16 15:50:00', 5, 7),
  (205, '2026-10-16 07:02:00', '2026-10-16 06:30:00', 6, 13),
  (206, '2026-10-16 17:02:00', '2026-10-16 16:30:00', 6, 14),
  (207, '2026-10-16 06:39:00', '2026-10-16 06:15:00', 7, 15),
  (208, '2026-10-16 17:24:00', '2026-10-16 17:00:00', 7, 16),
  (209, '2026-10-17 06:51:00', '2026-10-17 06:00:00', 1, 2),
  (210, '2026-10-17 18:21:00', '2026-10-17 17:30:00', 1, 3),
  (211, '2026-10-17 07:15:00', '2026-10-17 07:00:00', 2, 5),
  (212, '2026-10-17 16:15:00', '2026-10-17 16:00:00', 2, 6),
  (213, '2026-10-17 07:45:00', '2026-10-17 07:10:00', 3, 8),
  (214, '2026-10-17 18:05:00', '2026-10-17 17:30:00', 3, 9),
  (215, '2026-10-17 09:30:00', '2026-10-17 08:30:00', 4, 10),
  (216, '2026-10-17 07:20:00', '2026-10-17 06:40:00', 5, 7),
  (217, '2026-10-17 16:30:00', '2026-10-17 15:50:00', 5, 8),
  (218, '2026-10-17 07:02:00', '2026-10-17 06:30:00', 6, 11),
  (219, '2026-10-17 17:02:00', '2026-10-17 16:30:00', 6, 12),
  (220, '2026-10-17 06:39:00', '2026-10-17 06:15:00', 7, 13),
  (221, '2026-10-17 17:24:00', '2026-10-17 17:00:00', 7, 14),
  (222, '2026-10-18 06:51:00', '2026-10-18 06:00:00', 1, 4),
  (223, '2026-10-18 18:21:00', '2026-10-18 17:30:00', 1, 1),
  (224, '2026-10-18 07:15:00', '2026-10-18 07:00:00', 2, 5),
  (225, '2026-10-18 16:15:00', '2026-10-18 16:00:00', 2, 6),
  (226, '2026-10-18 07:45:00', '2026-10-18 07:10:00', 3, 9),
  (227, '2026-10-18 18:05:00', '2026-10-18 17:30:00', 3, 10),
  (228, '2026-10-18 09:30:00', '2026-10-18 08:30:00', 4, 7),
  (229, '2026-10-18 07:20:00', '2026-10-18 06:40:00', 5, 8),
  (230, '2026-10-18 16:30:00', '2026-10-18 15:50:00', 5, 9),
  (231, '2026-10-18 07:02:00', '2026-10-18 06:30:00', 6, 15),
  (232, '2026-10-18 17:02:00', '2026-10-18 16:30:00', 6, 16),
  (233, '2026-10-18 06:39:00', '2026-10-18 06:15:00', 7, 11),
  (234, '2026-10-18 17:24:00', '2026-10-18 17:00:00', 7, 12),
  (235, '2026-10-19 06:51:00', '2026-10-19 06:00:00', 1, 2),
  (236, '2026-10-19 18:21:00', '2026-10-19 17:30:00', 1, 3),
  (237, '2026-10-19 07:15:00', '2026-10-19 07:00:00', 2, 5),
  (238, '2026-10-19 16:15:00', '2026-10-19 16:00:00', 2, 6),
  (239, '2026-10-19 07:45:00', '2026-10-19 07:10:00', 3, 10),
  (240, '2026-10-19 18:05:00', '2026-10-19 17:30:00', 3, 7),
  (241, '2026-10-19 09:30:00', '2026-10-19 08:30:00', 4, 8),
  (242, '2026-10-19 07:20:00', '2026-10-19 06:40:00', 5, 9),
  (243, '2026-10-19 16:30:00', '2026-10-19 15:50:00', 5, 10),
  (244, '2026-10-19 07:02:00', '2026-10-19 06:30:00', 6, 13),
  (245, '2026-10-19 17:02:00', '2026-10-19 16:30:00', 6, 14),
  (246, '2026-10-19 06:39:00', '2026-10-19 06:15:00', 7, 15),
  (247, '2026-10-19 17:24:00', '2026-10-19 17:00:00', 7, 16),
  (248, '2026-10-20 06:51:00', '2026-10-20 06:00:00', 1, 4),
  (249, '2026-10-20 18:21:00', '2026-10-20 17:30:00', 1, 1),
  (250, '2026-10-20 07:15:00', '2026-10-20 07:00:00', 2, 5),
  (251, '2026-10-20 16:15:00', '2026-10-20 16:00:00', 2, 6),
  (252, '2026-10-20 07:45:00', '2026-10-20 07:10:00', 3, 7),
  (253, '2026-10-20 18:05:00', '2026-10-20 17:30:00', 3, 8),
  (254, '2026-10-20 09:30:00', '2026-10-20 08:30:00', 4, 9),
  (255, '2026-10-20 07:20:00', '2026-10-20 06:40:00', 5, 10),
  (256, '2026-10-20 16:30:00', '2026-10-20 15:50:00', 5, 7),
  (257, '2026-10-20 07:02:00', '2026-10-20 06:30:00', 6, 11),
  (258, '2026-10-20 17:02:00', '2026-10-20 16:30:00', 6, 12),
  (259, '2026-10-20 06:39:00', '2026-10-20 06:15:00', 7, 13),
  (260, '2026-10-20 17:24:00', '2026-10-20 17:00:00', 7, 14),
  (261, '2026-10-21 06:51:00', '2026-10-21 06:00:00', 1, 2),
  (262, '2026-10-21 18:21:00', '2026-10-21 17:30:00', 1, 3),
  (263, '2026-10-21 07:15:00', '2026-10-21 07:00:00', 2, 5),
  (264, '2026-10-21 16:15:00', '2026-10-21 16:00:00', 2, 6),
  (265, '2026-10-21 07:45:00', '2026-10-21 07:10:00', 3, 8),
  (266, '2026-10-21 18:05:00', '2026-10-21 17:30:00', 3, 9),
  (267, '2026-10-21 09:30:00', '2026-10-21 08:30:00', 4, 10),
  (268, '2026-10-21 07:20:00', '2026-10-21 06:40:00', 5, 7),
  (269, '2026-10-21 16:30:00', '2026-10-21 15:50:00', 5, 8),
  (270, '2026-10-21 07:02:00', '2026-10-21 06:30:00', 6, 15),
  (271, '2026-10-21 17:02:00', '2026-10-21 16:30:00', 6, 16),
  (272, '2026-10-21 06:39:00', '2026-10-21 06:15:00', 7, 11),
  (273, '2026-10-21 17:24:00', '2026-10-21 17:00:00', 7, 12),
  (274, '2026-10-22 06:51:00', '2026-10-22 06:00:00', 1, 4),
  (275, '2026-10-22 18:21:00', '2026-10-22 17:30:00', 1, 1),
  (276, '2026-10-22 07:15:00', '2026-10-22 07:00:00', 2, 5),
  (277, '2026-10-22 16:15:00', '2026-10-22 16:00:00', 2, 6),
  (278, '2026-10-22 07:45:00', '2026-10-22 07:10:00', 3, 9),
  (279, '2026-10-22 18:05:00', '2026-10-22 17:30:00', 3, 10),
  (280, '2026-10-22 09:30:00', '2026-10-22 08:30:00', 4, 7),
  (281, '2026-10-22 07:20:00', '2026-10-22 06:40:00', 5, 8),
  (282, '2026-10-22 16:30:00', '2026-10-22 15:50:00', 5, 9),
  (283, '2026-10-22 07:02:00', '2026-10-22 06:30:00', 6, 13),
  (284, '2026-10-22 17:02:00', '2026-10-22 16:30:00', 6, 14),
  (285, '2026-10-22 06:39:00', '2026-10-22 06:15:00', 7, 15),
  (286, '2026-10-22 17:24:00', '2026-10-22 17:00:00', 7, 16),
  (287, '2026-10-23 06:51:00', '2026-10-23 06:00:00', 1, 2),
  (288, '2026-10-23 18:21:00', '2026-10-23 17:30:00', 1, 3),
  (289, '2026-10-23 07:15:00', '2026-10-23 07:00:00', 2, 5),
  (290, '2026-10-23 16:15:00', '2026-10-23 16:00:00', 2, 6),
  (291, '2026-10-23 07:45:00', '2026-10-23 07:10:00', 3, 10),
  (292, '2026-10-23 18:05:00', '2026-10-23 17:30:00', 3, 7),
  (293, '2026-10-23 09:30:00', '2026-10-23 08:30:00', 4, 8),
  (294, '2026-10-23 07:20:00', '2026-10-23 06:40:00', 5, 9),
  (295, '2026-10-23 16:30:00', '2026-10-23 15:50:00', 5, 10),
  (296, '2026-10-23 07:02:00', '2026-10-23 06:30:00', 6, 11),
  (297, '2026-10-23 17:02:00', '2026-10-23 16:30:00', 6, 12),
  (298, '2026-10-23 06:39:00', '2026-10-23 06:15:00', 7, 13),
  (299, '2026-10-23 17:24:00', '2026-10-23 17:00:00', 7, 14),
  (300, '2026-10-24 06:51:00', '2026-10-24 06:00:00', 1, 4),
  (301, '2026-10-24 18:21:00', '2026-10-24 17:30:00', 1, 1),
  (302, '2026-10-24 07:15:00', '2026-10-24 07:00:00', 2, 5),
  (303, '2026-10-24 16:15:00', '2026-10-24 16:00:00', 2, 6),
  (304, '2026-10-24 07:45:00', '2026-10-24 07:10:00', 3, 7),
  (305, '2026-10-24 18:05:00', '2026-10-24 17:30:00', 3, 8),
  (306, '2026-10-24 09:30:00', '2026-10-24 08:30:00', 4, 9),
  (307, '2026-10-24 07:20:00', '2026-10-24 06:40:00', 5, 10),
  (308, '2026-10-24 16:30:00', '2026-10-24 15:50:00', 5, 7),
  (309, '2026-10-24 07:02:00', '2026-10-24 06:30:00', 6, 15),
  (310, '2026-10-24 17:02:00', '2026-10-24 16:30:00', 6, 16),
  (311, '2026-10-24 06:39:00', '2026-10-24 06:15:00', 7, 11),
  (312, '2026-10-24 17:24:00', '2026-10-24 17:00:00', 7, 12),
  (313, '2026-10-25 06:51:00', '2026-10-25 06:00:00', 1, 2),
  (314, '2026-10-25 18:21:00', '2026-10-25 17:30:00', 1, 3),
  (315, '2026-10-25 07:15:00', '2026-10-25 07:00:00', 2, 5),
  (316, '2026-10-25 16:15:00', '2026-10-25 16:00:00', 2, 6),
  (317, '2026-10-25 07:45:00', '2026-10-25 07:10:00', 3, 8),
  (318, '2026-10-25 18:05:00', '2026-10-25 17:30:00', 3, 9),
  (319, '2026-10-25 09:30:00', '2026-10-25 08:30:00', 4, 10),
  (320, '2026-10-25 07:20:00', '2026-10-25 06:40:00', 5, 7),
  (321, '2026-10-25 16:30:00', '2026-10-25 15:50:00', 5, 8),
  (322, '2026-10-25 07:02:00', '2026-10-25 06:30:00', 6, 13),
  (323, '2026-10-25 17:02:00', '2026-10-25 16:30:00', 6, 14),
  (324, '2026-10-25 06:39:00', '2026-10-25 06:15:00', 7, 15),
  (325, '2026-10-25 17:24:00', '2026-10-25 17:00:00', 7, 16),
  (326, '2026-10-26 06:51:00', '2026-10-26 06:00:00', 1, 4),
  (327, '2026-10-26 18:21:00', '2026-10-26 17:30:00', 1, 1),
  (328, '2026-10-26 07:15:00', '2026-10-26 07:00:00', 2, 5),
  (329, '2026-10-26 16:15:00', '2026-10-26 16:00:00', 2, 6),
  (330, '2026-10-26 07:45:00', '2026-10-26 07:10:00', 3, 9),
  (331, '2026-10-26 18:05:00', '2026-10-26 17:30:00', 3, 10),
  (332, '2026-10-26 09:30:00', '2026-10-26 08:30:00', 4, 7),
  (333, '2026-10-26 07:20:00', '2026-10-26 06:40:00', 5, 8),
  (334, '2026-10-26 16:30:00', '2026-10-26 15:50:00', 5, 9),
  (335, '2026-10-26 07:02:00', '2026-10-26 06:30:00', 6, 11),
  (336, '2026-10-26 17:02:00', '2026-10-26 16:30:00', 6, 12),
  (337, '2026-10-26 06:39:00', '2026-10-26 06:15:00', 7, 13),
  (338, '2026-10-26 17:24:00', '2026-10-26 17:00:00', 7, 14),
  (339, '2026-10-27 06:51:00', '2026-10-27 06:00:00', 1, 2),
  (340, '2026-10-27 18:21:00', '2026-10-27 17:30:00', 1, 3),
  (341, '2026-10-27 07:15:00', '2026-10-27 07:00:00', 2, 5),
  (342, '2026-10-27 16:15:00', '2026-10-27 16:00:00', 2, 6),
  (343, '2026-10-27 07:45:00', '2026-10-27 07:10:00', 3, 10),
  (344, '2026-10-27 18:05:00', '2026-10-27 17:30:00', 3, 7),
  (345, '2026-10-27 09:30:00', '2026-10-27 08:30:00', 4, 8),
  (346, '2026-10-27 07:20:00', '2026-10-27 06:40:00', 5, 9),
  (347, '2026-10-27 16:30:00', '2026-10-27 15:50:00', 5, 10),
  (348, '2026-10-27 07:02:00', '2026-10-27 06:30:00', 6, 15),
  (349, '2026-10-27 17:02:00', '2026-10-27 16:30:00', 6, 16),
  (350, '2026-10-27 06:39:00', '2026-10-27 06:15:00', 7, 11),
  (351, '2026-10-27 17:24:00', '2026-10-27 17:00:00', 7, 12),
  (352, '2026-10-28 06:51:00', '2026-10-28 06:00:00', 1, 4),
  (353, '2026-10-28 18:21:00', '2026-10-28 17:30:00', 1, 1),
  (354, '2026-10-28 07:15:00', '2026-10-28 07:00:00', 2, 5),
  (355, '2026-10-28 16:15:00', '2026-10-28 16:00:00', 2, 6),
  (356, '2026-10-28 07:45:00', '2026-10-28 07:10:00', 3, 7),
  (357, '2026-10-28 18:05:00', '2026-10-28 17:30:00', 3, 8),
  (358, '2026-10-28 09:30:00', '2026-10-28 08:30:00', 4, 9),
  (359, '2026-10-28 07:20:00', '2026-10-28 06:40:00', 5, 10),
  (360, '2026-10-28 16:30:00', '2026-10-28 15:50:00', 5, 7),
  (361, '2026-10-28 07:02:00', '2026-10-28 06:30:00', 6, 13),
  (362, '2026-10-28 17:02:00', '2026-10-28 16:30:00', 6, 14),
  (363, '2026-10-28 06:39:00', '2026-10-28 06:15:00', 7, 15),
  (364, '2026-10-28 17:24:00', '2026-10-28 17:00:00', 7, 16),
  (365, '2026-10-29 06:51:00', '2026-10-29 06:00:00', 1, 2),
  (366, '2026-10-29 18:21:00', '2026-10-29 17:30:00', 1, 3),
  (367, '2026-10-29 07:15:00', '2026-10-29 07:00:00', 2, 5),
  (368, '2026-10-29 16:15:00', '2026-10-29 16:00:00', 2, 6),
  (369, '2026-10-29 07:45:00', '2026-10-29 07:10:00', 3, 8),
  (370, '2026-10-29 18:05:00', '2026-10-29 17:30:00', 3, 9),
  (371, '2026-10-29 09:30:00', '2026-10-29 08:30:00', 4, 10),
  (372, '2026-10-29 07:20:00', '2026-10-29 06:40:00', 5, 7),
  (373, '2026-10-29 16:30:00', '2026-10-29 15:50:00', 5, 8),
  (374, '2026-10-29 07:02:00', '2026-10-29 06:30:00', 6, 11),
  (375, '2026-10-29 17:02:00', '2026-10-29 16:30:00', 6, 12),
  (376, '2026-10-29 06:39:00', '2026-10-29 06:15:00', 7, 13),
  (377, '2026-10-29 17:24:00', '2026-10-29 17:00:00', 7, 14),
  (378, '2026-10-30 06:51:00', '2026-10-30 06:00:00', 1, 4),
  (379, '2026-10-30 18:21:00', '2026-10-30 17:30:00', 1, 1),
  (380, '2026-10-30 07:15:00', '2026-10-30 07:00:00', 2, 5),
  (381, '2026-10-30 16:15:00', '2026-10-30 16:00:00', 2, 6),
  (382, '2026-10-30 07:45:00', '2026-10-30 07:10:00', 3, 9),
  (383, '2026-10-30 18:05:00', '2026-10-30 17:30:00', 3, 10),
  (384, '2026-10-30 09:30:00', '2026-10-30 08:30:00', 4, 7),
  (385, '2026-10-30 07:20:00', '2026-10-30 06:40:00', 5, 8),
  (386, '2026-10-30 16:30:00', '2026-10-30 15:50:00', 5, 9),
  (387, '2026-10-30 07:02:00', '2026-10-30 06:30:00', 6, 16),
  (388, '2026-10-30 17:02:00', '2026-10-30 16:30:00', 6, 11),
  (389, '2026-10-30 06:39:00', '2026-10-30 06:15:00', 7, 12),
  (390, '2026-10-30 17:24:00', '2026-10-30 17:00:00', 7, 13),
  (391, '2026-10-31 06:51:00', '2026-10-31 06:00:00', 1, 2),
  (392, '2026-10-31 18:21:00', '2026-10-31 17:30:00', 1, 3),
  (393, '2026-10-31 07:15:00', '2026-10-31 07:00:00', 2, 5),
  (394, '2026-10-31 16:15:00', '2026-10-31 16:00:00', 2, 6),
  (395, '2026-10-31 07:45:00', '2026-10-31 07:10:00', 3, 10),
  (396, '2026-10-31 18:05:00', '2026-10-31 17:30:00', 3, 7),
  (397, '2026-10-31 09:30:00', '2026-10-31 08:30:00', 4, 8),
  (398, '2026-10-31 07:20:00', '2026-10-31 06:40:00', 5, 9),
  (399, '2026-10-31 16:30:00', '2026-10-31 15:50:00', 5, 10),
  (400, '2026-10-31 07:02:00', '2026-10-31 06:30:00', 6, 14);

INSERT INTO `TripScheduler` (`idTripScheduler`, `arrivalTime`, `departureTime`, `idRoutes`, `idVehicle`) VALUES
  (401, '2026-10-31 17:02:00', '2026-10-31 16:30:00', 6, 16),
  (402, '2026-10-31 06:39:00', '2026-10-31 06:15:00', 7, 11),
  (403, '2026-10-31 17:24:00', '2026-10-31 17:00:00', 7, 12),
  (404, '2026-11-01 06:51:00', '2026-11-01 06:00:00', 1, 4),
  (405, '2026-11-01 18:21:00', '2026-11-01 17:30:00', 1, 1),
  (406, '2026-11-01 07:15:00', '2026-11-01 07:00:00', 2, 5),
  (407, '2026-11-01 16:15:00', '2026-11-01 16:00:00', 2, 6),
  (408, '2026-11-01 07:45:00', '2026-11-01 07:10:00', 3, 7),
  (409, '2026-11-01 18:05:00', '2026-11-01 17:30:00', 3, 8),
  (410, '2026-11-01 09:30:00', '2026-11-01 08:30:00', 4, 9),
  (411, '2026-11-01 07:20:00', '2026-11-01 06:40:00', 5, 10),
  (412, '2026-11-01 16:30:00', '2026-11-01 15:50:00', 5, 7),
  (413, '2026-11-01 07:02:00', '2026-11-01 06:30:00', 6, 13),
  (414, '2026-11-01 17:02:00', '2026-11-01 16:30:00', 6, 14),
  (415, '2026-11-01 06:39:00', '2026-11-01 06:15:00', 7, 16),
  (416, '2026-11-01 17:24:00', '2026-11-01 17:00:00', 7, 11),
  (417, '2026-11-02 06:51:00', '2026-11-02 06:00:00', 1, 2),
  (418, '2026-11-02 18:21:00', '2026-11-02 17:30:00', 1, 3),
  (419, '2026-11-02 07:15:00', '2026-11-02 07:00:00', 2, 5),
  (420, '2026-11-02 16:15:00', '2026-11-02 16:00:00', 2, 6),
  (421, '2026-11-02 07:45:00', '2026-11-02 07:10:00', 3, 8),
  (422, '2026-11-02 18:05:00', '2026-11-02 17:30:00', 3, 9),
  (423, '2026-11-02 09:30:00', '2026-11-02 08:30:00', 4, 10),
  (424, '2026-11-02 07:20:00', '2026-11-02 06:40:00', 5, 7),
  (425, '2026-11-02 16:30:00', '2026-11-02 15:50:00', 5, 8),
  (426, '2026-11-02 07:02:00', '2026-11-02 06:30:00', 6, 12),
  (427, '2026-11-02 17:02:00', '2026-11-02 16:30:00', 6, 13),
  (428, '2026-11-02 06:39:00', '2026-11-02 06:15:00', 7, 14),
  (429, '2026-11-02 17:24:00', '2026-11-02 17:00:00', 7, 16),
  (430, '2026-11-03 06:51:00', '2026-11-03 06:00:00', 1, 4),
  (431, '2026-11-03 18:21:00', '2026-11-03 17:30:00', 1, 1),
  (432, '2026-11-03 07:15:00', '2026-11-03 07:00:00', 2, 5),
  (433, '2026-11-03 16:15:00', '2026-11-03 16:00:00', 2, 6),
  (434, '2026-11-03 07:45:00', '2026-11-03 07:10:00', 3, 9),
  (435, '2026-11-03 18:05:00', '2026-11-03 17:30:00', 3, 10),
  (436, '2026-11-03 09:30:00', '2026-11-03 08:30:00', 4, 7),
  (437, '2026-11-03 07:20:00', '2026-11-03 06:40:00', 5, 8),
  (438, '2026-11-03 16:30:00', '2026-11-03 15:50:00', 5, 9),
  (439, '2026-11-03 07:02:00', '2026-11-03 06:30:00', 6, 11),
  (440, '2026-11-03 17:02:00', '2026-11-03 16:30:00', 6, 12),
  (441, '2026-11-03 06:39:00', '2026-11-03 06:15:00', 7, 13),
  (442, '2026-11-03 17:24:00', '2026-11-03 17:00:00', 7, 14),
  (443, '2026-11-04 06:51:00', '2026-11-04 06:00:00', 1, 2),
  (444, '2026-11-04 18:21:00', '2026-11-04 17:30:00', 1, 3),
  (445, '2026-11-04 07:15:00', '2026-11-04 07:00:00', 2, 5),
  (446, '2026-11-04 16:15:00', '2026-11-04 16:00:00', 2, 6),
  (447, '2026-11-04 07:45:00', '2026-11-04 07:10:00', 3, 10),
  (448, '2026-11-04 18:05:00', '2026-11-04 17:30:00', 3, 7),
  (449, '2026-11-04 09:30:00', '2026-11-04 08:30:00', 4, 8),
  (450, '2026-11-04 07:20:00', '2026-11-04 06:40:00', 5, 9),
  (451, '2026-11-04 16:30:00', '2026-11-04 15:50:00', 5, 10),
  (452, '2026-11-04 07:02:00', '2026-11-04 06:30:00', 6, 16),
  (453, '2026-11-04 17:02:00', '2026-11-04 16:30:00', 6, 11),
  (454, '2026-11-04 06:39:00', '2026-11-04 06:15:00', 7, 12),
  (455, '2026-11-04 17:24:00', '2026-11-04 17:00:00', 7, 13),
  (456, '2026-11-05 06:51:00', '2026-11-05 06:00:00', 1, 4),
  (457, '2026-11-05 18:21:00', '2026-11-05 17:30:00', 1, 1),
  (458, '2026-11-05 07:15:00', '2026-11-05 07:00:00', 2, 5),
  (459, '2026-11-05 16:15:00', '2026-11-05 16:00:00', 2, 6),
  (460, '2026-11-05 07:45:00', '2026-11-05 07:10:00', 3, 7),
  (461, '2026-11-05 18:05:00', '2026-11-05 17:30:00', 3, 8),
  (462, '2026-11-05 09:30:00', '2026-11-05 08:30:00', 4, 9),
  (463, '2026-11-05 07:20:00', '2026-11-05 06:40:00', 5, 10),
  (464, '2026-11-05 16:30:00', '2026-11-05 15:50:00', 5, 7),
  (465, '2026-11-05 07:02:00', '2026-11-05 06:30:00', 6, 14),
  (466, '2026-11-05 17:02:00', '2026-11-05 16:30:00', 6, 15),
  (467, '2026-11-05 06:39:00', '2026-11-05 06:15:00', 7, 16),
  (468, '2026-11-05 17:24:00', '2026-11-05 17:00:00', 7, 11),
  (469, '2026-11-06 06:51:00', '2026-11-06 06:00:00', 1, 2),
  (470, '2026-11-06 18:21:00', '2026-11-06 17:30:00', 1, 3),
  (471, '2026-11-06 07:15:00', '2026-11-06 07:00:00', 2, 5),
  (472, '2026-11-06 16:15:00', '2026-11-06 16:00:00', 2, 6),
  (473, '2026-11-06 07:45:00', '2026-11-06 07:10:00', 3, 8),
  (474, '2026-11-06 18:05:00', '2026-11-06 17:30:00', 3, 9),
  (475, '2026-11-06 09:30:00', '2026-11-06 08:30:00', 4, 10),
  (476, '2026-11-06 07:20:00', '2026-11-06 06:40:00', 5, 7),
  (477, '2026-11-06 16:30:00', '2026-11-06 15:50:00', 5, 8),
  (478, '2026-11-06 07:02:00', '2026-11-06 06:30:00', 6, 12),
  (479, '2026-11-06 17:02:00', '2026-11-06 16:30:00', 6, 13),
  (480, '2026-11-06 06:39:00', '2026-11-06 06:15:00', 7, 14),
  (481, '2026-11-06 17:24:00', '2026-11-06 17:00:00', 7, 15),
  (482, '2026-11-07 06:51:00', '2026-11-07 06:00:00', 1, 4),
  (483, '2026-11-07 18:21:00', '2026-11-07 17:30:00', 1, 1),
  (484, '2026-11-07 07:15:00', '2026-11-07 07:00:00', 2, 5),
  (485, '2026-11-07 16:15:00', '2026-11-07 16:00:00', 2, 6),
  (486, '2026-11-07 07:45:00', '2026-11-07 07:10:00', 3, 9),
  (487, '2026-11-07 18:05:00', '2026-11-07 17:30:00', 3, 10),
  (488, '2026-11-07 09:30:00', '2026-11-07 08:30:00', 4, 7),
  (489, '2026-11-07 07:20:00', '2026-11-07 06:40:00', 5, 8),
  (490, '2026-11-07 16:30:00', '2026-11-07 15:50:00', 5, 9),
  (491, '2026-11-07 07:02:00', '2026-11-07 06:30:00', 6, 16),
  (492, '2026-11-07 17:02:00', '2026-11-07 16:30:00', 6, 11),
  (493, '2026-11-07 06:39:00', '2026-11-07 06:15:00', 7, 12),
  (494, '2026-11-07 17:24:00', '2026-11-07 17:00:00', 7, 13),
  (495, '2026-11-08 06:51:00', '2026-11-08 06:00:00', 1, 2),
  (496, '2026-11-08 18:21:00', '2026-11-08 17:30:00', 1, 3),
  (497, '2026-11-08 07:15:00', '2026-11-08 07:00:00', 2, 5),
  (498, '2026-11-08 16:15:00', '2026-11-08 16:00:00', 2, 6),
  (499, '2026-11-08 07:45:00', '2026-11-08 07:10:00', 3, 10),
  (500, '2026-11-08 18:05:00', '2026-11-08 17:30:00', 3, 7),
  (501, '2026-11-08 09:30:00', '2026-11-08 08:30:00', 4, 8),
  (502, '2026-11-08 07:20:00', '2026-11-08 06:40:00', 5, 9),
  (503, '2026-11-08 16:30:00', '2026-11-08 15:50:00', 5, 10),
  (504, '2026-11-08 07:02:00', '2026-11-08 06:30:00', 6, 14),
  (505, '2026-11-08 17:02:00', '2026-11-08 16:30:00', 6, 15),
  (506, '2026-11-08 06:39:00', '2026-11-08 06:15:00', 7, 16),
  (507, '2026-11-08 17:24:00', '2026-11-08 17:00:00', 7, 11),
  (508, '2026-11-09 06:51:00', '2026-11-09 06:00:00', 1, 4),
  (509, '2026-11-09 18:21:00', '2026-11-09 17:30:00', 1, 1),
  (510, '2026-11-09 07:15:00', '2026-11-09 07:00:00', 2, 5),
  (511, '2026-11-09 16:15:00', '2026-11-09 16:00:00', 2, 6),
  (512, '2026-11-09 07:45:00', '2026-11-09 07:10:00', 3, 7),
  (513, '2026-11-09 18:05:00', '2026-11-09 17:30:00', 3, 8),
  (514, '2026-11-09 09:30:00', '2026-11-09 08:30:00', 4, 9),
  (515, '2026-11-09 07:20:00', '2026-11-09 06:40:00', 5, 10),
  (516, '2026-11-09 16:30:00', '2026-11-09 15:50:00', 5, 7),
  (517, '2026-11-09 07:02:00', '2026-11-09 06:30:00', 6, 12),
  (518, '2026-11-09 17:02:00', '2026-11-09 16:30:00', 6, 13),
  (519, '2026-11-09 06:39:00', '2026-11-09 06:15:00', 7, 14),
  (520, '2026-11-09 17:24:00', '2026-11-09 17:00:00', 7, 15),
  (521, '2026-11-10 06:51:00', '2026-11-10 06:00:00', 1, 2),
  (522, '2026-11-10 18:21:00', '2026-11-10 17:30:00', 1, 3),
  (523, '2026-11-10 07:15:00', '2026-11-10 07:00:00', 2, 5),
  (524, '2026-11-10 16:15:00', '2026-11-10 16:00:00', 2, 6),
  (525, '2026-11-10 07:45:00', '2026-11-10 07:10:00', 3, 8),
  (526, '2026-11-10 18:05:00', '2026-11-10 17:30:00', 3, 9),
  (527, '2026-11-10 09:30:00', '2026-11-10 08:30:00', 4, 10),
  (528, '2026-11-10 07:20:00', '2026-11-10 06:40:00', 5, 7),
  (529, '2026-11-10 16:30:00', '2026-11-10 15:50:00', 5, 8),
  (530, '2026-11-10 07:02:00', '2026-11-10 06:30:00', 6, 16),
  (531, '2026-11-10 17:02:00', '2026-11-10 16:30:00', 6, 11),
  (532, '2026-11-10 06:39:00', '2026-11-10 06:15:00', 7, 12),
  (533, '2026-11-10 17:24:00', '2026-11-10 17:00:00', 7, 13),
  (534, '2026-11-11 06:51:00', '2026-11-11 06:00:00', 1, 4),
  (535, '2026-11-11 18:21:00', '2026-11-11 17:30:00', 1, 1),
  (536, '2026-11-11 07:15:00', '2026-11-11 07:00:00', 2, 5),
  (537, '2026-11-11 16:15:00', '2026-11-11 16:00:00', 2, 6),
  (538, '2026-11-11 07:45:00', '2026-11-11 07:10:00', 3, 9),
  (539, '2026-11-11 18:05:00', '2026-11-11 17:30:00', 3, 10),
  (540, '2026-11-11 09:30:00', '2026-11-11 08:30:00', 4, 7),
  (541, '2026-11-11 07:20:00', '2026-11-11 06:40:00', 5, 8),
  (542, '2026-11-11 16:30:00', '2026-11-11 15:50:00', 5, 9),
  (543, '2026-11-11 07:02:00', '2026-11-11 06:30:00', 6, 14),
  (544, '2026-11-11 17:02:00', '2026-11-11 16:30:00', 6, 15),
  (545, '2026-11-11 06:39:00', '2026-11-11 06:15:00', 7, 16),
  (546, '2026-11-11 17:24:00', '2026-11-11 17:00:00', 7, 11),
  (547, '2026-11-12 06:51:00', '2026-11-12 06:00:00', 1, 2),
  (548, '2026-11-12 18:21:00', '2026-11-12 17:30:00', 1, 3),
  (549, '2026-11-12 07:15:00', '2026-11-12 07:00:00', 2, 5),
  (550, '2026-11-12 16:15:00', '2026-11-12 16:00:00', 2, 6),
  (551, '2026-11-12 07:45:00', '2026-11-12 07:10:00', 3, 10),
  (552, '2026-11-12 18:05:00', '2026-11-12 17:30:00', 3, 7),
  (553, '2026-11-12 09:30:00', '2026-11-12 08:30:00', 4, 8),
  (554, '2026-11-12 07:20:00', '2026-11-12 06:40:00', 5, 9),
  (555, '2026-11-12 16:30:00', '2026-11-12 15:50:00', 5, 10),
  (556, '2026-11-12 07:02:00', '2026-11-12 06:30:00', 6, 12),
  (557, '2026-11-12 17:02:00', '2026-11-12 16:30:00', 6, 13),
  (558, '2026-11-12 06:39:00', '2026-11-12 06:15:00', 7, 14),
  (559, '2026-11-12 17:24:00', '2026-11-12 17:00:00', 7, 15),
  (560, '2026-11-13 06:51:00', '2026-11-13 06:00:00', 1, 4),
  (561, '2026-11-13 18:21:00', '2026-11-13 17:30:00', 1, 1),
  (562, '2026-11-13 07:15:00', '2026-11-13 07:00:00', 2, 5),
  (563, '2026-11-13 16:15:00', '2026-11-13 16:00:00', 2, 6),
  (564, '2026-11-13 07:45:00', '2026-11-13 07:10:00', 3, 7),
  (565, '2026-11-13 18:05:00', '2026-11-13 17:30:00', 3, 8),
  (566, '2026-11-13 09:30:00', '2026-11-13 08:30:00', 4, 9),
  (567, '2026-11-13 07:20:00', '2026-11-13 06:40:00', 5, 10),
  (568, '2026-11-13 16:30:00', '2026-11-13 15:50:00', 5, 7),
  (569, '2026-11-13 07:02:00', '2026-11-13 06:30:00', 6, 16),
  (570, '2026-11-13 17:02:00', '2026-11-13 16:30:00', 6, 11),
  (571, '2026-11-13 06:39:00', '2026-11-13 06:15:00', 7, 12),
  (572, '2026-11-13 17:24:00', '2026-11-13 17:00:00', 7, 13),
  (573, '2026-11-14 06:51:00', '2026-11-14 06:00:00', 1, 2),
  (574, '2026-11-14 18:21:00', '2026-11-14 17:30:00', 1, 3),
  (575, '2026-11-14 07:15:00', '2026-11-14 07:00:00', 2, 5),
  (576, '2026-11-14 16:15:00', '2026-11-14 16:00:00', 2, 6),
  (577, '2026-11-14 07:45:00', '2026-11-14 07:10:00', 3, 8),
  (578, '2026-11-14 18:05:00', '2026-11-14 17:30:00', 3, 9),
  (579, '2026-11-14 09:30:00', '2026-11-14 08:30:00', 4, 10),
  (580, '2026-11-14 07:20:00', '2026-11-14 06:40:00', 5, 7),
  (581, '2026-11-14 16:30:00', '2026-11-14 15:50:00', 5, 8),
  (582, '2026-11-14 07:02:00', '2026-11-14 06:30:00', 6, 14),
  (583, '2026-11-14 17:02:00', '2026-11-14 16:30:00', 6, 15),
  (584, '2026-11-14 06:39:00', '2026-11-14 06:15:00', 7, 16),
  (585, '2026-11-14 17:24:00', '2026-11-14 17:00:00', 7, 11),
  (586, '2026-11-15 06:51:00', '2026-11-15 06:00:00', 1, 4),
  (587, '2026-11-15 18:21:00', '2026-11-15 17:30:00', 1, 1),
  (588, '2026-11-15 07:15:00', '2026-11-15 07:00:00', 2, 5),
  (589, '2026-11-15 16:15:00', '2026-11-15 16:00:00', 2, 6),
  (590, '2026-11-15 07:45:00', '2026-11-15 07:10:00', 3, 9),
  (591, '2026-11-15 18:05:00', '2026-11-15 17:30:00', 3, 10),
  (592, '2026-11-15 09:30:00', '2026-11-15 08:30:00', 4, 7),
  (593, '2026-11-15 07:20:00', '2026-11-15 06:40:00', 5, 8),
  (594, '2026-11-15 16:30:00', '2026-11-15 15:50:00', 5, 9),
  (595, '2026-11-15 07:02:00', '2026-11-15 06:30:00', 6, 12),
  (596, '2026-11-15 17:02:00', '2026-11-15 16:30:00', 6, 13),
  (597, '2026-11-15 06:39:00', '2026-11-15 06:15:00', 7, 14),
  (598, '2026-11-15 17:24:00', '2026-11-15 17:00:00', 7, 15),
  (599, '2026-11-16 06:51:00', '2026-11-16 06:00:00', 1, 2),
  (600, '2026-11-16 18:21:00', '2026-11-16 17:30:00', 1, 3),
  (601, '2026-11-16 07:15:00', '2026-11-16 07:00:00', 2, 5),
  (602, '2026-11-16 16:15:00', '2026-11-16 16:00:00', 2, 6),
  (603, '2026-11-16 07:45:00', '2026-11-16 07:10:00', 3, 10),
  (604, '2026-11-16 18:05:00', '2026-11-16 17:30:00', 3, 7),
  (605, '2026-11-16 09:30:00', '2026-11-16 08:30:00', 4, 8),
  (606, '2026-11-16 07:20:00', '2026-11-16 06:40:00', 5, 9),
  (607, '2026-11-16 16:30:00', '2026-11-16 15:50:00', 5, 10),
  (608, '2026-11-16 07:02:00', '2026-11-16 06:30:00', 6, 16),
  (609, '2026-11-16 17:02:00', '2026-11-16 16:30:00', 6, 11),
  (610, '2026-11-16 06:39:00', '2026-11-16 06:15:00', 7, 12),
  (611, '2026-11-16 17:24:00', '2026-11-16 17:00:00', 7, 13),
  (612, '2026-11-17 06:51:00', '2026-11-17 06:00:00', 1, 4),
  (613, '2026-11-17 18:21:00', '2026-11-17 17:30:00', 1, 1),
  (614, '2026-11-17 07:15:00', '2026-11-17 07:00:00', 2, 5),
  (615, '2026-11-17 16:15:00', '2026-11-17 16:00:00', 2, 6),
  (616, '2026-11-17 07:45:00', '2026-11-17 07:10:00', 3, 7),
  (617, '2026-11-17 18:05:00', '2026-11-17 17:30:00', 3, 8),
  (618, '2026-11-17 09:30:00', '2026-11-17 08:30:00', 4, 9),
  (619, '2026-11-17 07:20:00', '2026-11-17 06:40:00', 5, 10),
  (620, '2026-11-17 16:30:00', '2026-11-17 15:50:00', 5, 7),
  (621, '2026-11-17 07:02:00', '2026-11-17 06:30:00', 6, 14),
  (622, '2026-11-17 17:02:00', '2026-11-17 16:30:00', 6, 15),
  (623, '2026-11-17 06:39:00', '2026-11-17 06:15:00', 7, 16),
  (624, '2026-11-17 17:24:00', '2026-11-17 17:00:00', 7, 11),
  (625, '2026-11-18 06:51:00', '2026-11-18 06:00:00', 1, 2),
  (626, '2026-11-18 18:21:00', '2026-11-18 17:30:00', 1, 3),
  (627, '2026-11-18 07:15:00', '2026-11-18 07:00:00', 2, 5),
  (628, '2026-11-18 16:15:00', '2026-11-18 16:00:00', 2, 6),
  (629, '2026-11-18 07:45:00', '2026-11-18 07:10:00', 3, 8),
  (630, '2026-11-18 18:05:00', '2026-11-18 17:30:00', 3, 9),
  (631, '2026-11-18 09:30:00', '2026-11-18 08:30:00', 4, 10),
  (632, '2026-11-18 07:20:00', '2026-11-18 06:40:00', 5, 7),
  (633, '2026-11-18 16:30:00', '2026-11-18 15:50:00', 5, 8),
  (634, '2026-11-18 07:02:00', '2026-11-18 06:30:00', 6, 12),
  (635, '2026-11-18 17:02:00', '2026-11-18 16:30:00', 6, 13),
  (636, '2026-11-18 06:39:00', '2026-11-18 06:15:00', 7, 14),
  (637, '2026-11-18 17:24:00', '2026-11-18 17:00:00', 7, 15),
  (638, '2026-11-19 06:51:00', '2026-11-19 06:00:00', 1, 4),
  (639, '2026-11-19 18:21:00', '2026-11-19 17:30:00', 1, 1),
  (640, '2026-11-19 07:15:00', '2026-11-19 07:00:00', 2, 5),
  (641, '2026-11-19 16:15:00', '2026-11-19 16:00:00', 2, 6),
  (642, '2026-11-19 07:45:00', '2026-11-19 07:10:00', 3, 9),
  (643, '2026-11-19 18:05:00', '2026-11-19 17:30:00', 3, 10),
  (644, '2026-11-19 09:30:00', '2026-11-19 08:30:00', 4, 7),
  (645, '2026-11-19 07:20:00', '2026-11-19 06:40:00', 5, 8),
  (646, '2026-11-19 16:30:00', '2026-11-19 15:50:00', 5, 9),
  (647, '2026-11-19 07:02:00', '2026-11-19 06:30:00', 6, 16),
  (648, '2026-11-19 17:02:00', '2026-11-19 16:30:00', 6, 11),
  (649, '2026-11-19 06:39:00', '2026-11-19 06:15:00', 7, 12),
  (650, '2026-11-19 17:24:00', '2026-11-19 17:00:00', 7, 13),
  (651, '2026-11-20 06:51:00', '2026-11-20 06:00:00', 1, 2),
  (652, '2026-11-20 18:21:00', '2026-11-20 17:30:00', 1, 3),
  (653, '2026-11-20 07:15:00', '2026-11-20 07:00:00', 2, 5),
  (654, '2026-11-20 16:15:00', '2026-11-20 16:00:00', 2, 6),
  (655, '2026-11-20 07:45:00', '2026-11-20 07:10:00', 3, 10),
  (656, '2026-11-20 18:05:00', '2026-11-20 17:30:00', 3, 7),
  (657, '2026-11-20 09:30:00', '2026-11-20 08:30:00', 4, 8),
  (658, '2026-11-20 07:20:00', '2026-11-20 06:40:00', 5, 9),
  (659, '2026-11-20 16:30:00', '2026-11-20 15:50:00', 5, 10),
  (660, '2026-11-20 07:02:00', '2026-11-20 06:30:00', 6, 14),
  (661, '2026-11-20 17:02:00', '2026-11-20 16:30:00', 6, 15),
  (662, '2026-11-20 06:39:00', '2026-11-20 06:15:00', 7, 16),
  (663, '2026-11-20 17:24:00', '2026-11-20 17:00:00', 7, 11),
  (664, '2026-11-21 06:51:00', '2026-11-21 06:00:00', 1, 4),
  (665, '2026-11-21 18:21:00', '2026-11-21 17:30:00', 1, 1),
  (666, '2026-11-21 07:15:00', '2026-11-21 07:00:00', 2, 5),
  (667, '2026-11-21 16:15:00', '2026-11-21 16:00:00', 2, 6),
  (668, '2026-11-21 07:45:00', '2026-11-21 07:10:00', 3, 7),
  (669, '2026-11-21 18:05:00', '2026-11-21 17:30:00', 3, 8),
  (670, '2026-11-21 09:30:00', '2026-11-21 08:30:00', 4, 9),
  (671, '2026-11-21 07:20:00', '2026-11-21 06:40:00', 5, 10),
  (672, '2026-11-21 16:30:00', '2026-11-21 15:50:00', 5, 7),
  (673, '2026-11-21 07:02:00', '2026-11-21 06:30:00', 6, 13),
  (674, '2026-11-21 17:02:00', '2026-11-21 16:30:00', 6, 14),
  (675, '2026-11-21 06:39:00', '2026-11-21 06:15:00', 7, 15),
  (676, '2026-11-21 17:24:00', '2026-11-21 17:00:00', 7, 16),
  (677, '2026-11-22 06:51:00', '2026-11-22 06:00:00', 1, 2),
  (678, '2026-11-22 18:21:00', '2026-11-22 17:30:00', 1, 3),
  (679, '2026-11-22 07:15:00', '2026-11-22 07:00:00', 2, 5),
  (680, '2026-11-22 16:15:00', '2026-11-22 16:00:00', 2, 6),
  (681, '2026-11-22 07:45:00', '2026-11-22 07:10:00', 3, 8),
  (682, '2026-11-22 18:05:00', '2026-11-22 17:30:00', 3, 9),
  (683, '2026-11-22 09:30:00', '2026-11-22 08:30:00', 4, 10),
  (684, '2026-11-22 07:20:00', '2026-11-22 06:40:00', 5, 7),
  (685, '2026-11-22 16:30:00', '2026-11-22 15:50:00', 5, 8),
  (686, '2026-11-22 07:02:00', '2026-11-22 06:30:00', 6, 11),
  (687, '2026-11-22 17:02:00', '2026-11-22 16:30:00', 6, 13),
  (688, '2026-11-22 06:39:00', '2026-11-22 06:15:00', 7, 14),
  (689, '2026-11-22 17:24:00', '2026-11-22 17:00:00', 7, 15),
  (690, '2026-11-23 06:51:00', '2026-11-23 06:00:00', 1, 4),
  (691, '2026-11-23 18:21:00', '2026-11-23 17:30:00', 1, 1),
  (692, '2026-11-23 07:15:00', '2026-11-23 07:00:00', 2, 5),
  (693, '2026-11-23 16:15:00', '2026-11-23 16:00:00', 2, 6),
  (694, '2026-11-23 07:45:00', '2026-11-23 07:10:00', 3, 10),
  (695, '2026-11-23 18:05:00', '2026-11-23 17:30:00', 3, 7),
  (696, '2026-11-23 09:30:00', '2026-11-23 08:30:00', 4, 8),
  (697, '2026-11-23 07:20:00', '2026-11-23 06:40:00', 5, 7),
  (698, '2026-11-23 16:30:00', '2026-11-23 15:50:00', 5, 8),
  (699, '2026-11-23 07:02:00', '2026-11-23 06:30:00', 6, 16),
  (700, '2026-11-23 17:02:00', '2026-11-23 16:30:00', 6, 11),
  (701, '2026-11-23 06:39:00', '2026-11-23 06:15:00', 7, 13),
  (702, '2026-11-23 17:24:00', '2026-11-23 17:00:00', 7, 14),
  (703, '2026-11-24 06:51:00', '2026-11-24 06:00:00', 1, 2),
  (704, '2026-11-24 18:21:00', '2026-11-24 17:30:00', 1, 4),
  (705, '2026-11-24 07:15:00', '2026-11-24 07:00:00', 2, 5),
  (706, '2026-11-24 16:15:00', '2026-11-24 16:00:00', 2, 6),
  (707, '2026-11-24 07:45:00', '2026-11-24 07:10:00', 3, 9),
  (708, '2026-11-24 18:05:00', '2026-11-24 17:30:00', 3, 10),
  (709, '2026-11-24 09:30:00', '2026-11-24 08:30:00', 4, 7),
  (710, '2026-11-24 07:20:00', '2026-11-24 06:40:00', 5, 8),
  (711, '2026-11-24 16:30:00', '2026-11-24 15:50:00', 5, 9),
  (712, '2026-11-24 07:02:00', '2026-11-24 06:30:00', 6, 15),
  (713, '2026-11-24 17:02:00', '2026-11-24 16:30:00', 6, 16),
  (714, '2026-11-24 06:39:00', '2026-11-24 06:15:00', 7, 11),
  (715, '2026-11-24 17:24:00', '2026-11-24 17:00:00', 7, 13),
  (716, '2026-11-25 06:51:00', '2026-11-25 06:00:00', 1, 1),
  (717, '2026-11-25 18:21:00', '2026-11-25 17:30:00', 1, 2),
  (718, '2026-11-25 07:15:00', '2026-11-25 07:00:00', 2, 6),
  (719, '2026-11-25 16:15:00', '2026-11-25 16:00:00', 2, 6),
  (720, '2026-11-25 07:45:00', '2026-11-25 07:10:00', 3, 10),
  (721, '2026-11-25 18:05:00', '2026-11-25 17:30:00', 3, 7),
  (722, '2026-11-25 09:30:00', '2026-11-25 08:30:00', 4, 8),
  (723, '2026-11-25 07:20:00', '2026-11-25 06:40:00', 5, 9),
  (724, '2026-11-25 16:30:00', '2026-11-25 15:50:00', 5, 10),
  (725, '2026-11-25 07:02:00', '2026-11-25 06:30:00', 6, 14),
  (726, '2026-11-25 17:02:00', '2026-11-25 16:30:00', 6, 15),
  (727, '2026-11-25 06:39:00', '2026-11-25 06:15:00', 7, 16),
  (728, '2026-11-25 17:24:00', '2026-11-25 17:00:00', 7, 11),
  (729, '2026-11-26 06:51:00', '2026-11-26 06:00:00', 1, 3),
  (730, '2026-11-26 18:21:00', '2026-11-26 17:30:00', 1, 4),
  (731, '2026-11-26 07:15:00', '2026-11-26 07:00:00', 2, 6),
  (732, '2026-11-26 16:15:00', '2026-11-26 16:00:00', 2, 6),
  (733, '2026-11-26 07:45:00', '2026-11-26 07:10:00', 3, 7),
  (734, '2026-11-26 18:05:00', '2026-11-26 17:30:00', 3, 8),
  (735, '2026-11-26 09:30:00', '2026-11-26 08:30:00', 4, 9),
  (736, '2026-11-26 07:20:00', '2026-11-26 06:40:00', 5, 10),
  (737, '2026-11-26 16:30:00', '2026-11-26 15:50:00', 5, 7),
  (738, '2026-11-26 07:02:00', '2026-11-26 06:30:00', 6, 13),
  (739, '2026-11-26 17:02:00', '2026-11-26 16:30:00', 6, 14),
  (740, '2026-11-26 06:39:00', '2026-11-26 06:15:00', 7, 15),
  (741, '2026-11-26 17:24:00', '2026-11-26 17:00:00', 7, 16),
  (742, '2026-11-27 06:51:00', '2026-11-27 06:00:00', 1, 1),
  (743, '2026-11-27 18:21:00', '2026-11-27 17:30:00', 1, 2),
  (744, '2026-11-27 07:15:00', '2026-11-27 07:00:00', 2, 6),
  (745, '2026-11-27 16:15:00', '2026-11-27 16:00:00', 2, 6),
  (746, '2026-11-27 07:45:00', '2026-11-27 07:10:00', 3, 8),
  (747, '2026-11-27 18:05:00', '2026-11-27 17:30:00', 3, 9),
  (748, '2026-11-27 09:30:00', '2026-11-27 08:30:00', 4, 10),
  (749, '2026-11-27 07:20:00', '2026-11-27 06:40:00', 5, 7),
  (750, '2026-11-27 16:30:00', '2026-11-27 15:50:00', 5, 8),
  (751, '2026-11-27 07:02:00', '2026-11-27 06:30:00', 6, 11),
  (752, '2026-11-27 17:02:00', '2026-11-27 16:30:00', 6, 13),
  (753, '2026-11-27 06:39:00', '2026-11-27 06:15:00', 7, 14),
  (754, '2026-11-27 17:24:00', '2026-11-27 17:00:00', 7, 15),
  (755, '2026-11-28 06:51:00', '2026-11-28 06:00:00', 1, 3),
  (756, '2026-11-28 18:21:00', '2026-11-28 17:30:00', 1, 4),
  (757, '2026-11-28 07:15:00', '2026-11-28 07:00:00', 2, 6),
  (758, '2026-11-28 16:15:00', '2026-11-28 16:00:00', 2, 6),
  (759, '2026-11-28 07:45:00', '2026-11-28 07:10:00', 3, 9),
  (760, '2026-11-28 18:05:00', '2026-11-28 17:30:00', 3, 10),
  (761, '2026-11-28 09:30:00', '2026-11-28 08:30:00', 4, 7),
  (762, '2026-11-28 07:20:00', '2026-11-28 06:40:00', 5, 8),
  (763, '2026-11-28 16:30:00', '2026-11-28 15:50:00', 5, 9),
  (764, '2026-11-28 07:02:00', '2026-11-28 06:30:00', 6, 16),
  (765, '2026-11-28 17:02:00', '2026-11-28 16:30:00', 6, 11),
  (766, '2026-11-28 06:39:00', '2026-11-28 06:15:00', 7, 13),
  (767, '2026-11-28 17:24:00', '2026-11-28 17:00:00', 7, 14),
  (768, '2026-11-29 06:51:00', '2026-11-29 06:00:00', 1, 1),
  (769, '2026-11-29 18:21:00', '2026-11-29 17:30:00', 1, 2),
  (770, '2026-11-29 07:15:00', '2026-11-29 07:00:00', 2, 6),
  (771, '2026-11-29 16:15:00', '2026-11-29 16:00:00', 2, 6),
  (772, '2026-11-29 07:45:00', '2026-11-29 07:10:00', 3, 10),
  (773, '2026-11-29 18:05:00', '2026-11-29 17:30:00', 3, 7),
  (774, '2026-11-29 09:30:00', '2026-11-29 08:30:00', 4, 8),
  (775, '2026-11-29 07:20:00', '2026-11-29 06:40:00', 5, 9),
  (776, '2026-11-29 16:30:00', '2026-11-29 15:50:00', 5, 10),
  (777, '2026-11-29 07:02:00', '2026-11-29 06:30:00', 6, 15),
  (778, '2026-11-29 17:02:00', '2026-11-29 16:30:00', 6, 16),
  (779, '2026-11-29 06:39:00', '2026-11-29 06:15:00', 7, 11),
  (780, '2026-11-29 17:24:00', '2026-11-29 17:00:00', 7, 13),
  (781, '2026-11-30 06:51:00', '2026-11-30 06:00:00', 1, 3),
  (782, '2026-11-30 18:21:00', '2026-11-30 17:30:00', 1, 4),
  (783, '2026-11-30 07:15:00', '2026-11-30 07:00:00', 2, 6),
  (784, '2026-11-30 16:15:00', '2026-11-30 16:00:00', 2, 6),
  (785, '2026-11-30 07:45:00', '2026-11-30 07:10:00', 3, 7),
  (786, '2026-11-30 18:05:00', '2026-11-30 17:30:00', 3, 8),
  (787, '2026-11-30 09:30:00', '2026-11-30 08:30:00', 4, 9),
  (788, '2026-11-30 07:20:00', '2026-11-30 06:40:00', 5, 10),
  (789, '2026-11-30 16:30:00', '2026-11-30 15:50:00', 5, 7),
  (790, '2026-11-30 07:02:00', '2026-11-30 06:30:00', 6, 14),
  (791, '2026-11-30 17:02:00', '2026-11-30 16:30:00', 6, 15),
  (792, '2026-11-30 06:39:00', '2026-11-30 06:15:00', 7, 16),
  (793, '2026-11-30 17:24:00', '2026-11-30 17:00:00', 7, 11);

-- ShiftAssignment: 255 rows

INSERT INTO `ShiftAssignment` (`idShiftAssignment`, `idOperator`, `shiftStart`, `shiftEnd`, `idRoutes`, `idVehicle`, `idMaintenanceTask`) VALUES
  (1, 16, '2025-11-09 08:00:00', '2025-11-09 16:00:00', 3, 10, 1),
  (2, 16, '2025-11-16 08:00:00', '2025-11-16 16:00:00', 6, 15, 2),
  (3, 16, '2025-11-17 08:00:00', '2025-11-17 16:00:00', 3, 7, 3),
  (4, 16, '2025-11-20 08:00:00', '2025-11-20 16:00:00', 1, 1, 4),
  (5, 17, '2025-11-20 08:00:00', '2025-11-20 16:00:00', 2, 6, 5),
  (6, 18, '2025-11-20 08:00:00', '2025-11-20 16:00:00', 6, 12, 6),
  (7, 16, '2025-11-22 08:00:00', '2025-11-22 16:00:00', 6, 13, 7),
  (8, 16, '2025-11-23 08:00:00', '2025-11-23 16:00:00', 1, 2, 8),
  (9, 17, '2025-11-23 08:00:00', '2025-11-23 16:00:00', 3, 8, 9),
  (10, 16, '2025-12-02 08:00:00', '2025-12-02 16:00:00', 6, 16, 10),
  (11, 16, '2025-12-04 08:00:00', '2025-12-04 16:00:00', 1, 4, 11),
  (12, 16, '2025-12-07 08:00:00', '2025-12-07 16:00:00', 2, 5, 12),
  (13, 16, '2025-12-10 08:00:00', '2025-12-10 16:00:00', 3, 9, 13),
  (14, 17, '2025-12-10 08:00:00', '2025-12-10 16:00:00', 6, 11, 14),
  (15, 16, '2025-12-11 08:00:00', '2025-12-11 16:00:00', 6, 14, 15),
  (16, 16, '2025-12-13 08:00:00', '2025-12-13 16:00:00', 1, 3, 16),
  (17, 16, '2026-01-04 08:00:00', '2026-01-04 16:00:00', 3, 7, 17),
  (18, 16, '2026-01-15 08:00:00', '2026-01-15 16:00:00', 6, 13, 18),
  (19, 16, '2026-01-18 08:00:00', '2026-01-18 16:00:00', 3, 10, 19),
  (20, 16, '2026-01-23 08:00:00', '2026-01-23 16:00:00', 2, 6, 20),
  (21, 16, '2026-01-29 08:00:00', '2026-01-29 16:00:00', 3, 8, 21),
  (22, 16, '2026-01-30 08:00:00', '2026-01-30 16:00:00', 6, 14, 22),
  (23, 16, '2026-02-06 08:00:00', '2026-02-06 16:00:00', 1, 4, 23),
  (24, 16, '2026-02-10 08:00:00', '2026-02-10 16:00:00', 6, 11, 24),
  (25, 16, '2026-02-11 08:00:00', '2026-02-11 16:00:00', 1, 3, 25),
  (26, 16, '2026-02-13 08:00:00', '2026-02-13 16:00:00', 1, 2, 26),
  (27, 17, '2026-02-13 08:00:00', '2026-02-13 16:00:00', 6, 15, 27),
  (28, 16, '2026-02-20 08:00:00', '2026-02-20 16:00:00', 6, 16, 28),
  (29, 16, '2026-02-28 08:00:00', '2026-02-28 16:00:00', 6, 12, 29),
  (30, 16, '2026-03-02 08:00:00', '2026-03-02 16:00:00', 3, 9, 30),
  (31, 16, '2026-03-06 08:00:00', '2026-03-06 16:00:00', 1, 1, 31),
  (32, 16, '2026-03-13 08:00:00', '2026-03-13 16:00:00', 2, 5, 32),
  (33, 16, '2026-03-22 08:00:00', '2026-03-22 16:00:00', 3, 8, 33),
  (34, 16, '2026-03-23 08:00:00', '2026-03-23 16:00:00', 3, 10, 34),
  (35, 16, '2026-04-02 08:00:00', '2026-04-02 16:00:00', 6, 14, 35),
  (36, 16, '2026-04-07 08:00:00', '2026-04-07 16:00:00', 6, 16, 36),
  (37, 16, '2026-04-11 08:00:00', '2026-04-11 16:00:00', 2, 6, 37),
  (38, 16, '2026-04-14 08:00:00', '2026-04-14 16:00:00', 6, 13, 38),
  (39, 16, '2026-04-22 08:00:00', '2026-04-22 16:00:00', 3, 7, 39),
  (40, 16, '2026-04-30 08:00:00', '2026-04-30 16:00:00', 6, 12, 40),
  (41, 16, '2026-05-04 08:00:00', '2026-05-04 16:00:00', 6, 11, 41),
  (42, 16, '2026-05-14 08:00:00', '2026-05-14 16:00:00', 3, 9, 42),
  (43, 16, '2026-05-16 08:00:00', '2026-05-16 16:00:00', 1, 1, 43),
  (44, 16, '2026-05-18 08:00:00', '2026-05-18 16:00:00', 1, 2, 44),
  (45, 16, '2026-05-21 08:00:00', '2026-05-21 16:00:00', 6, 15, 45),
  (46, 16, '2026-05-24 08:00:00', '2026-05-24 16:00:00', 1, 3, 46),
  (47, 16, '2026-05-26 08:00:00', '2026-05-26 16:00:00', 1, 4, 47),
  (48, 16, '2026-05-27 08:00:00', '2026-05-27 16:00:00', 6, 14, 48),
  (49, 16, '2026-06-03 08:00:00', '2026-06-03 16:00:00', 3, 10, 49),
  (50, 16, '2026-06-12 08:00:00', '2026-06-12 16:00:00', 6, 16, 50),
  (51, 16, '2026-06-26 08:00:00', '2026-06-26 16:00:00', 2, 5, 51),
  (52, 16, '2026-06-27 08:00:00', '2026-06-27 16:00:00', 3, 8, 52),
  (53, 16, '2026-06-30 08:00:00', '2026-06-30 16:00:00', 1, 2, 53),
  (54, 16, '2026-07-13 08:00:00', '2026-07-13 16:00:00', 6, 15, 54),
  (55, 16, '2026-07-14 08:00:00', '2026-07-14 16:00:00', 6, 13, 55),
  (56, 16, '2026-07-17 08:00:00', '2026-07-17 16:00:00', 1, 4, 56),
  (57, 17, '2026-07-17 08:00:00', '2026-07-17 16:00:00', 2, 6, 57),
  (58, 16, '2026-07-21 08:00:00', '2026-07-21 16:00:00', 3, 9, 58),
  (59, 17, '2026-07-21 08:00:00', '2026-07-21 16:00:00', 6, 14, 59),
  (60, 16, '2026-07-26 08:00:00', '2026-07-26 16:00:00', 3, 7, 60),
  (61, 16, '2026-08-02 08:00:00', '2026-08-02 16:00:00', 6, 11, 61),
  (62, 16, '2026-08-08 08:00:00', '2026-08-08 16:00:00', 1, 3, 62),
  (63, 16, '2026-08-17 08:00:00', '2026-08-17 16:00:00', 6, 12, 63),
  (64, 16, '2026-08-29 08:00:00', '2026-08-29 16:00:00', 1, 1, 64),
  (65, 16, '2026-09-01 08:00:00', '2026-09-01 16:00:00', 2, 6, 65),
  (66, 16, '2026-09-14 08:00:00', '2026-09-14 16:00:00', 3, 10, 66),
  (67, 16, '2026-09-15 08:00:00', '2026-09-15 16:00:00', 6, 14, 67),
  (68, 16, '2026-09-21 08:00:00', '2026-09-21 16:00:00', 3, 9, 68),
  (69, 16, '2026-09-26 08:00:00', '2026-09-26 16:00:00', 1, 2, 69),
  (70, 17, '2026-09-26 08:00:00', '2026-09-26 16:00:00', 1, 4, 70),
  (71, 16, '2026-09-28 08:00:00', '2026-09-28 16:00:00', 6, 16, 71),
  (72, 16, '2026-10-03 08:00:00', '2026-10-03 16:00:00', 3, 8, 72),
  (73, 16, '2026-10-04 08:00:00', '2026-10-04 16:00:00', 2, 5, 73),
  (74, 16, '2026-10-10 08:00:00', '2026-10-10 16:00:00', 3, 7, 74),
  (75, 16, '2026-10-16 08:00:00', '2026-10-16 16:00:00', 1, 3, 75),
  (76, 16, '2026-10-21 08:00:00', '2026-10-21 16:00:00', 6, 13, 76),
  (77, 16, '2026-10-25 08:00:00', '2026-10-25 16:00:00', 6, 11, 77),
  (78, 16, '2026-10-29 08:00:00', '2026-10-29 16:00:00', 6, 15, 78),
  (79, 1, '2026-11-16 05:45:00', '2026-11-16 07:06:00', 1, 2, NULL),
  (80, 14, '2026-11-16 06:00:00', '2026-11-16 06:54:00', 7, 12, NULL),
  (81, 11, '2026-11-16 06:15:00', '2026-11-16 07:17:00', 6, 16, NULL),
  (82, 7, '2026-11-16 06:25:00', '2026-11-16 07:35:00', 5, 9, NULL),
  (83, 5, '2026-11-16 06:45:00', '2026-11-16 07:30:00', 2, 5, NULL),
  (84, 8, '2026-11-16 06:55:00', '2026-11-16 16:45:00', 3, 10, NULL),
  (85, 10, '2026-11-16 08:15:00', '2026-11-16 09:45:00', 4, 8, NULL),
  (86, 4, '2026-11-16 15:45:00', '2026-11-16 16:30:00', 2, 6, NULL),
  (87, 11, '2026-11-16 16:15:00', '2026-11-16 17:17:00', 6, 11, NULL),
  (88, 14, '2026-11-16 16:45:00', '2026-11-16 17:39:00', 7, 13, NULL),
  (89, 2, '2026-11-16 17:15:00', '2026-11-16 18:36:00', 1, 3, NULL),
  (90, 9, '2026-11-16 17:15:00', '2026-11-16 18:20:00', 3, 7, NULL),
  (91, 5, '2026-11-17 05:45:00', '2026-11-17 07:06:00', 1, 4, NULL),
  (92, 12, '2026-11-17 06:00:00', '2026-11-17 06:54:00', 7, 16, NULL),
  (93, 14, '2026-11-17 06:15:00', '2026-11-17 07:17:00', 6, 14, NULL),
  (94, 7, '2026-11-17 06:25:00', '2026-11-17 07:35:00', 5, 10, NULL),
  (95, 1, '2026-11-17 06:45:00', '2026-11-17 07:30:00', 2, 5, NULL),
  (96, 8, '2026-11-17 06:55:00', '2026-11-17 16:45:00', 3, 7, NULL),
  (97, 10, '2026-11-17 08:15:00', '2026-11-17 09:45:00', 4, 9, NULL),
  (98, 3, '2026-11-17 15:45:00', '2026-11-17 16:30:00', 2, 6, NULL),
  (99, 12, '2026-11-17 16:15:00', '2026-11-17 17:17:00', 6, 15, NULL),
  (100, 15, '2026-11-17 16:45:00', '2026-11-17 17:39:00', 7, 11, NULL),
  (101, 3, '2026-11-17 17:15:00', '2026-11-17 18:36:00', 1, 1, NULL),
  (102, 9, '2026-11-17 17:15:00', '2026-11-17 18:20:00', 3, 8, NULL),
  (103, 1, '2026-11-18 05:45:00', '2026-11-18 07:06:00', 1, 2, NULL),
  (104, 11, '2026-11-18 06:00:00', '2026-11-18 06:54:00', 7, 14, NULL),
  (105, 12, '2026-11-18 06:15:00', '2026-11-18 07:17:00', 6, 12, NULL),
  (106, 8, '2026-11-18 06:25:00', '2026-11-18 07:35:00', 5, 7, NULL),
  (107, 4, '2026-11-18 06:45:00', '2026-11-18 07:30:00', 2, 5, NULL),
  (108, 9, '2026-11-18 06:55:00', '2026-11-18 16:45:00', 3, 8, NULL),
  (109, 10, '2026-11-18 08:15:00', '2026-11-18 09:45:00', 4, 10, NULL),
  (110, 6, '2026-11-18 15:45:00', '2026-11-18 16:30:00', 2, 6, NULL),
  (111, 14, '2026-11-18 16:15:00', '2026-11-18 17:17:00', 6, 13, NULL),
  (112, 12, '2026-11-18 16:45:00', '2026-11-18 17:39:00', 7, 15, NULL),
  (113, 3, '2026-11-18 17:15:00', '2026-11-18 18:36:00', 1, 3, NULL),
  (114, 8, '2026-11-18 17:15:00', '2026-11-18 18:20:00', 3, 9, NULL),
  (115, 1, '2026-11-19 05:45:00', '2026-11-19 07:06:00', 1, 4, NULL),
  (116, 15, '2026-11-19 06:00:00', '2026-11-19 06:54:00', 7, 12, NULL),
  (117, 14, '2026-11-19 06:15:00', '2026-11-19 07:17:00', 6, 16, NULL),
  (118, 9, '2026-11-19 06:25:00', '2026-11-19 07:35:00', 5, 8, NULL),
  (119, 6, '2026-11-19 06:45:00', '2026-11-19 07:30:00', 2, 5, NULL),
  (120, 8, '2026-11-19 06:55:00', '2026-11-19 16:45:00', 3, 9, NULL),
  (121, 9, '2026-11-19 08:15:00', '2026-11-19 09:45:00', 4, 7, NULL),
  (122, 6, '2026-11-19 15:45:00', '2026-11-19 16:30:00', 2, 6, NULL),
  (123, 13, '2026-11-19 16:15:00', '2026-11-19 17:17:00', 6, 11, NULL),
  (124, 15, '2026-11-19 16:45:00', '2026-11-19 17:39:00', 7, 13, NULL),
  (125, 2, '2026-11-19 17:15:00', '2026-11-19 18:36:00', 1, 1, NULL),
  (126, 10, '2026-11-19 17:15:00', '2026-11-19 18:20:00', 3, 10, NULL),
  (127, 6, '2026-11-20 05:45:00', '2026-11-20 07:06:00', 1, 2, NULL),
  (128, 15, '2026-11-20 06:00:00', '2026-11-20 06:54:00', 7, 16, NULL),
  (129, 13, '2026-11-20 06:15:00', '2026-11-20 07:17:00', 6, 14, NULL),
  (130, 8, '2026-11-20 06:25:00', '2026-11-20 07:35:00', 5, 9, NULL),
  (131, 2, '2026-11-20 06:45:00', '2026-11-20 07:30:00', 2, 5, NULL),
  (132, 9, '2026-11-20 06:55:00', '2026-11-20 16:45:00', 3, 10, NULL),
  (133, 7, '2026-11-20 08:15:00', '2026-11-20 09:45:00', 4, 8, NULL),
  (134, 4, '2026-11-20 15:45:00', '2026-11-20 16:30:00', 2, 6, NULL),
  (135, 15, '2026-11-20 16:15:00', '2026-11-20 17:17:00', 6, 15, NULL),
  (136, 13, '2026-11-20 16:45:00', '2026-11-20 17:39:00', 7, 11, NULL),
  (137, 6, '2026-11-20 17:15:00', '2026-11-20 18:36:00', 1, 3, NULL),
  (138, 8, '2026-11-20 17:15:00', '2026-11-20 18:20:00', 3, 7, NULL),
  (139, 6, '2026-11-21 05:45:00', '2026-11-21 07:06:00', 1, 4, NULL),
  (140, 13, '2026-11-21 06:00:00', '2026-11-21 06:54:00', 7, 15, NULL),
  (141, 11, '2026-11-21 06:15:00', '2026-11-21 07:17:00', 6, 13, NULL),
  (142, 9, '2026-11-21 06:25:00', '2026-11-21 07:35:00', 5, 10, NULL),
  (143, 1, '2026-11-21 06:45:00', '2026-11-21 07:30:00', 2, 5, NULL),
  (144, 7, '2026-11-21 06:55:00', '2026-11-21 16:45:00', 3, 7, NULL),
  (145, 16, '2026-11-21 08:00:00', '2026-11-21 16:00:00', 6, 12, 79),
  (146, 8, '2026-11-21 08:15:00', '2026-11-21 09:45:00', 4, 9, NULL),
  (147, 1, '2026-11-21 15:45:00', '2026-11-21 16:30:00', 2, 6, NULL),
  (148, 12, '2026-11-21 16:15:00', '2026-11-21 17:17:00', 6, 14, NULL),
  (149, 15, '2026-11-21 16:45:00', '2026-11-21 17:39:00', 7, 16, NULL),
  (150, 4, '2026-11-21 17:15:00', '2026-11-21 18:36:00', 1, 1, NULL),
  (151, 9, '2026-11-21 17:15:00', '2026-11-21 18:20:00', 3, 8, NULL),
  (152, 5, '2026-11-22 05:45:00', '2026-11-22 07:06:00', 1, 2, NULL),
  (153, 14, '2026-11-22 06:00:00', '2026-11-22 06:54:00', 7, 14, NULL),
  (154, 13, '2026-11-22 06:15:00', '2026-11-22 07:17:00', 6, 11, NULL),
  (155, 8, '2026-11-22 06:25:00', '2026-11-22 07:35:00', 5, 7, NULL),
  (156, 3, '2026-11-22 06:45:00', '2026-11-22 07:30:00', 2, 5, NULL),
  (157, 10, '2026-11-22 06:55:00', '2026-11-22 16:45:00', 3, 8, NULL),
  (158, 8, '2026-11-22 08:15:00', '2026-11-22 09:45:00', 4, 10, NULL),
  (159, 1, '2026-11-22 15:45:00', '2026-11-22 16:30:00', 2, 6, NULL),
  (160, 15, '2026-11-22 16:15:00', '2026-11-22 17:17:00', 6, 13, NULL),
  (161, 11, '2026-11-22 16:45:00', '2026-11-22 17:39:00', 7, 15, NULL),
  (162, 6, '2026-11-22 17:15:00', '2026-11-22 18:36:00', 1, 3, NULL),
  (163, 9, '2026-11-22 17:15:00', '2026-11-22 18:20:00', 3, 9, NULL),
  (164, 1, '2026-11-23 05:45:00', '2026-11-23 07:06:00', 1, 4, NULL),
  (165, 12, '2026-11-23 06:00:00', '2026-11-23 06:54:00', 7, 13, NULL),
  (166, 13, '2026-11-23 06:15:00', '2026-11-23 07:17:00', 6, 16, NULL),
  (167, 10, '2026-11-23 06:25:00', '2026-11-23 18:20:00', 3, 7, NULL),
  (168, 4, '2026-11-23 06:45:00', '2026-11-23 07:30:00', 2, 5, NULL),
  (169, 9, '2026-11-23 06:55:00', '2026-11-23 08:00:00', 3, 10, NULL),
  (170, 16, '2026-11-23 08:00:00', '2026-11-23 16:00:00', 3, 9, 80),
  (171, 7, '2026-11-23 08:15:00', '2026-11-23 16:45:00', 4, 8, NULL),
  (172, 4, '2026-11-23 15:45:00', '2026-11-23 16:30:00', 2, 6, NULL),
  (173, 11, '2026-11-23 16:15:00', '2026-11-23 17:17:00', 6, 11, NULL),
  (174, 13, '2026-11-23 16:45:00', '2026-11-23 17:39:00', 7, 14, NULL),
  (175, 5, '2026-11-23 17:15:00', '2026-11-23 18:36:00', 1, 1, NULL),
  (176, 4, '2026-11-24 05:45:00', '2026-11-24 07:06:00', 1, 2, NULL),
  (177, 15, '2026-11-24 06:00:00', '2026-11-24 06:54:00', 7, 11, NULL),
  (178, 12, '2026-11-24 06:15:00', '2026-11-24 07:17:00', 6, 15, NULL),
  (179, 9, '2026-11-24 06:25:00', '2026-11-24 07:35:00', 5, 8, NULL),
  (180, 3, '2026-11-24 06:45:00', '2026-11-24 07:30:00', 2, 5, NULL),
  (181, 8, '2026-11-24 06:55:00', '2026-11-24 16:45:00', 3, 9, NULL),
  (182, 16, '2026-11-24 08:00:00', '2026-11-24 16:00:00', 1, 3, 81),
  (183, 9, '2026-11-24 08:15:00', '2026-11-24 09:45:00', 4, 7, NULL),
  (184, 3, '2026-11-24 15:45:00', '2026-11-24 16:30:00', 2, 6, NULL),
  (185, 14, '2026-11-24 16:15:00', '2026-11-24 17:17:00', 6, 16, NULL),
  (186, 12, '2026-11-24 16:45:00', '2026-11-24 17:39:00', 7, 13, NULL),
  (187, 6, '2026-11-24 17:15:00', '2026-11-24 18:36:00', 1, 4, NULL),
  (188, 10, '2026-11-24 17:15:00', '2026-11-24 18:20:00', 3, 10, NULL),
  (189, 2, '2026-11-25 05:45:00', '2026-11-25 07:06:00', 1, 1, NULL),
  (190, 15, '2026-11-25 06:00:00', '2026-11-25 06:54:00', 7, 16, NULL),
  (191, 12, '2026-11-25 06:15:00', '2026-11-25 07:17:00', 6, 14, NULL),
  (192, 8, '2026-11-25 06:25:00', '2026-11-25 07:35:00', 5, 9, NULL),
  (193, 5, '2026-11-25 06:45:00', '2026-11-25 16:30:00', 2, 6, NULL),
  (194, 10, '2026-11-25 06:55:00', '2026-11-25 16:45:00', 3, 10, NULL),
  (195, 16, '2026-11-25 08:00:00', '2026-11-25 16:00:00', 2, 5, 82),
  (196, 9, '2026-11-25 08:15:00', '2026-11-25 09:45:00', 4, 8, NULL),
  (197, 14, '2026-11-25 16:15:00', '2026-11-25 17:17:00', 6, 15, NULL),
  (198, 12, '2026-11-25 16:45:00', '2026-11-25 17:39:00', 7, 11, NULL),
  (199, 5, '2026-11-25 17:15:00', '2026-11-25 18:36:00', 1, 2, NULL),
  (200, 7, '2026-11-25 17:15:00', '2026-11-25 18:20:00', 3, 7, NULL),
  (201, 5, '2026-11-26 05:45:00', '2026-11-26 07:06:00', 1, 3, NULL),
  (202, 12, '2026-11-26 06:00:00', '2026-11-26 06:54:00', 7, 15, NULL),
  (203, 11, '2026-11-26 06:15:00', '2026-11-26 07:17:00', 6, 13, NULL),
  (204, 8, '2026-11-26 06:25:00', '2026-11-26 07:35:00', 5, 10, NULL),
  (205, 4, '2026-11-26 06:45:00', '2026-11-26 16:30:00', 2, 6, NULL),
  (206, 7, '2026-11-26 06:55:00', '2026-11-26 16:45:00', 3, 7, NULL),
  (207, 8, '2026-11-26 08:15:00', '2026-11-26 09:45:00', 4, 9, NULL),
  (208, 14, '2026-11-26 16:15:00', '2026-11-26 17:17:00', 6, 14, NULL),
  (209, 15, '2026-11-26 16:45:00', '2026-11-26 17:39:00', 7, 16, NULL),
  (210, 5, '2026-11-26 17:15:00', '2026-11-26 18:36:00', 1, 4, NULL),
  (211, 10, '2026-11-26 17:15:00', '2026-11-26 18:20:00', 3, 8, NULL),
  (212, 6, '2026-11-27 05:45:00', '2026-11-27 07:06:00', 1, 1, NULL),
  (213, 12, '2026-11-27 06:00:00', '2026-11-27 06:54:00', 7, 14, NULL),
  (214, 15, '2026-11-27 06:15:00', '2026-11-27 07:17:00', 6, 11, NULL),
  (215, 7, '2026-11-27 06:25:00', '2026-11-27 07:35:00', 5, 7, NULL),
  (216, 4, '2026-11-27 06:45:00', '2026-11-27 16:30:00', 2, 6, NULL),
  (217, 8, '2026-11-27 06:55:00', '2026-11-27 16:45:00', 3, 8, NULL),
  (218, 7, '2026-11-27 08:15:00', '2026-11-27 09:45:00', 4, 10, NULL),
  (219, 12, '2026-11-27 16:15:00', '2026-11-27 17:17:00', 6, 13, NULL),
  (220, 13, '2026-11-27 16:45:00', '2026-11-27 17:39:00', 7, 15, NULL),
  (221, 3, '2026-11-27 17:15:00', '2026-11-27 18:36:00', 1, 2, NULL),
  (222, 8, '2026-11-27 17:15:00', '2026-11-27 18:20:00', 3, 9, NULL),
  (223, 5, '2026-11-28 05:45:00', '2026-11-28 07:06:00', 1, 3, NULL),
  (224, 14, '2026-11-28 06:00:00', '2026-11-28 06:54:00', 7, 13, NULL),
  (225, 15, '2026-11-28 06:15:00', '2026-11-28 07:17:00', 6, 16, NULL),
  (226, 8, '2026-11-28 06:25:00', '2026-11-28 07:35:00', 5, 8, NULL),
  (227, 6, '2026-11-28 06:45:00', '2026-11-28 16:30:00', 2, 6, NULL),
  (228, 7, '2026-11-28 06:55:00', '2026-11-28 16:45:00', 3, 9, NULL),
  (229, 8, '2026-11-28 08:15:00', '2026-11-28 09:45:00', 4, 7, NULL),
  (230, 11, '2026-11-28 16:15:00', '2026-11-28 17:17:00', 6, 11, NULL),
  (231, 13, '2026-11-28 16:45:00', '2026-11-28 17:39:00', 7, 14, NULL),
  (232, 2, '2026-11-28 17:15:00', '2026-11-28 18:36:00', 1, 4, NULL),
  (233, 8, '2026-11-28 17:15:00', '2026-11-28 18:20:00', 3, 10, NULL),
  (234, 6, '2026-11-29 05:45:00', '2026-11-29 07:06:00', 1, 1, NULL),
  (235, 11, '2026-11-29 06:00:00', '2026-11-29 06:54:00', 7, 11, NULL),
  (236, 15, '2026-11-29 06:15:00', '2026-11-29 07:17:00', 6, 15, NULL),
  (237, 7, '2026-11-29 06:25:00', '2026-11-29 07:35:00', 5, 9, NULL),
  (238, 1, '2026-11-29 06:45:00', '2026-11-29 16:30:00', 2, 6, NULL),
  (239, 10, '2026-11-29 06:55:00', '2026-11-29 16:45:00', 3, 10, NULL),
  (240, 7, '2026-11-29 08:15:00', '2026-11-29 09:45:00', 4, 8, NULL),
  (241, 14, '2026-11-29 16:15:00', '2026-11-29 17:17:00', 6, 16, NULL),
  (242, 11, '2026-11-29 16:45:00', '2026-11-29 17:39:00', 7, 13, NULL),
  (243, 3, '2026-11-29 17:15:00', '2026-11-29 18:36:00', 1, 2, NULL),
  (244, 9, '2026-11-29 17:15:00', '2026-11-29 18:20:00', 3, 7, NULL),
  (245, 2, '2026-11-30 05:45:00', '2026-11-30 07:06:00', 1, 3, NULL),
  (246, 13, '2026-11-30 06:00:00', '2026-11-30 06:54:00', 7, 16, NULL),
  (247, 11, '2026-11-30 06:15:00', '2026-11-30 07:17:00', 6, 14, NULL),
  (248, 10, '2026-11-30 06:25:00', '2026-11-30 07:35:00', 5, 10, NULL),
  (249, 5, '2026-11-30 06:45:00', '2026-11-30 16:30:00', 2, 6, NULL),
  (250, 7, '2026-11-30 06:55:00', '2026-11-30 16:45:00', 3, 7, NULL),
  (251, 10, '2026-11-30 08:15:00', '2026-11-30 09:45:00', 4, 9, NULL),
  (252, 12, '2026-11-30 16:15:00', '2026-11-30 17:17:00', 6, 15, NULL),
  (253, 13, '2026-11-30 16:45:00', '2026-11-30 17:39:00', 7, 11, NULL),
  (254, 1, '2026-11-30 17:15:00', '2026-11-30 18:36:00', 1, 4, NULL),
  (255, 9, '2026-11-30 17:15:00', '2026-11-30 18:20:00', 3, 8, NULL);

-- MaintenanceCrew_has_ShiftAssignment: 116 rows

INSERT INTO `MaintenanceCrew_has_ShiftAssignment` (`idMaintenanceCrew`, `idShiftAssignment`, `assignedTime`) VALUES
  (9, 1, '2025-11-08 04:00:00'),
  (4, 2, '2025-11-15 06:00:00'),
  (3, 2, '2025-11-15 03:00:00'),
  (11, 3, '2025-11-16 08:00:00'),
  (12, 3, '2025-11-16 02:00:00'),
  (13, 4, '2025-11-19 05:00:00'),
  (9, 5, '2025-11-19 06:00:00'),
  (10, 5, '2025-11-19 05:00:00'),
  (7, 6, '2025-11-19 02:00:00'),
  (10, 7, '2025-11-21 03:00:00'),
  (9, 7, '2025-11-21 07:00:00'),
  (2, 8, '2025-11-22 07:00:00'),
  (1, 8, '2025-11-22 03:00:00'),
  (11, 9, '2025-11-22 05:00:00'),
  (12, 9, '2025-11-22 05:00:00'),
  (2, 10, '2025-12-01 07:00:00'),
  (1, 10, '2025-12-01 03:00:00'),
  (2, 11, '2025-12-03 08:00:00'),
  (2, 12, '2025-12-06 06:00:00'),
  (1, 12, '2025-12-06 06:00:00'),
  (11, 13, '2025-12-09 06:00:00'),
  (2, 14, '2025-12-09 08:00:00'),
  (1, 14, '2025-12-09 06:00:00'),
  (10, 15, '2025-12-10 06:00:00'),
  (9, 15, '2025-12-10 02:00:00'),
  (6, 16, '2025-12-12 08:00:00'),
  (5, 16, '2025-12-12 07:00:00'),
  (9, 17, '2026-01-03 02:00:00'),
  (7, 18, '2026-01-14 02:00:00'),
  (12, 19, '2026-01-17 03:00:00'),
  (11, 19, '2026-01-17 02:00:00'),
  (7, 20, '2026-01-22 02:00:00'),
  (11, 21, '2026-01-28 08:00:00'),
  (12, 21, '2026-01-28 02:00:00'),
  (1, 22, '2026-01-29 06:00:00'),
  (2, 22, '2026-01-29 07:00:00'),
  (2, 23, '2026-02-05 06:00:00'),
  (1, 23, '2026-02-05 06:00:00'),
  (9, 24, '2026-02-09 07:00:00'),
  (10, 25, '2026-02-10 02:00:00'),
  (9, 25, '2026-02-10 05:00:00'),
  (9, 26, '2026-02-12 07:00:00'),
  (2, 27, '2026-02-12 03:00:00'),
  (7, 28, '2026-02-19 06:00:00'),
  (6, 29, '2026-02-27 07:00:00'),
  (5, 29, '2026-02-27 02:00:00'),
  (2, 30, '2026-03-01 07:00:00'),
  (7, 31, '2026-03-05 03:00:00'),
  (5, 32, '2026-03-12 03:00:00'),
  (12, 33, '2026-03-21 03:00:00'),
  (13, 34, '2026-03-22 06:00:00'),
  (3, 34, '2026-03-22 06:00:00'),
  (7, 35, '2026-04-01 04:00:00'),
  (7, 36, '2026-04-06 07:00:00'),
  (5, 37, '2026-04-10 04:00:00'),
  (3, 38, '2026-04-13 05:00:00'),
  (9, 39, '2026-04-21 02:00:00'),
  (1, 40, '2026-04-29 08:00:00'),
  (3, 41, '2026-05-03 02:00:00'),
  (10, 42, '2026-05-13 08:00:00'),
  (10, 43, '2026-05-15 06:00:00'),
  (9, 43, '2026-05-15 06:00:00'),
  (6, 44, '2026-05-17 02:00:00'),
  (5, 44, '2026-05-17 05:00:00'),
  (13, 45, '2026-05-20 07:00:00'),
  (4, 46, '2026-05-23 08:00:00'),
  (13, 46, '2026-05-23 08:00:00'),
  (9, 47, '2026-05-25 07:00:00'),
  (4, 48, '2026-05-26 05:00:00'),
  (13, 48, '2026-05-26 03:00:00'),
  (2, 49, '2026-06-02 07:00:00'),
  (1, 50, '2026-06-11 08:00:00'),
  (10, 51, '2026-06-25 05:00:00'),
  (9, 51, '2026-06-25 03:00:00'),
  (11, 52, '2026-06-26 04:00:00'),
  (12, 52, '2026-06-26 05:00:00'),
  (6, 53, '2026-06-29 07:00:00'),
  (10, 54, '2026-07-12 06:00:00'),
  (9, 54, '2026-07-12 04:00:00'),
  (2, 55, '2026-07-13 07:00:00'),
  (1, 55, '2026-07-13 04:00:00'),
  (9, 56, '2026-07-16 05:00:00'),
  (10, 56, '2026-07-16 03:00:00'),
  (9, 58, '2026-07-20 02:00:00'),
  (4, 59, '2026-07-20 06:00:00'),
  (2, 60, '2026-07-25 06:00:00'),
  (2, 61, '2026-08-01 07:00:00'),
  (1, 61, '2026-08-01 06:00:00'),
  (13, 62, '2026-08-07 02:00:00'),
  (4, 62, '2026-08-07 04:00:00'),
  (1, 63, '2026-08-16 04:00:00'),
  (2, 63, '2026-08-16 04:00:00'),
  (5, 64, '2026-08-28 05:00:00'),
  (9, 65, '2026-08-31 04:00:00'),
  (13, 66, '2026-09-13 08:00:00'),
  (4, 66, '2026-09-13 08:00:00'),
  (9, 67, '2026-09-14 07:00:00'),
  (10, 67, '2026-09-14 02:00:00'),
  (10, 68, '2026-09-20 02:00:00'),
  (9, 68, '2026-09-20 03:00:00'),
  (6, 69, '2026-09-25 07:00:00'),
  (5, 69, '2026-09-25 08:00:00'),
  (9, 70, '2026-09-25 03:00:00'),
  (10, 70, '2026-09-25 07:00:00'),
  (5, 71, '2026-09-27 08:00:00'),
  (9, 72, '2026-10-02 08:00:00'),
  (6, 73, '2026-10-03 02:00:00'),
  (1, 74, '2026-10-09 04:00:00'),
  (2, 74, '2026-10-09 05:00:00'),
  (6, 75, '2026-10-15 02:00:00'),
  (5, 75, '2026-10-15 08:00:00'),
  (1, 76, '2026-10-20 02:00:00'),
  (2, 76, '2026-10-20 06:00:00'),
  (6, 77, '2026-10-24 02:00:00'),
  (5, 77, '2026-10-24 04:00:00'),
  (7, 78, '2026-10-28 05:00:00');

-- current / last stop of each vehicle

UPDATE `Vehicle` SET `lastStopId` = 17, `currentStopId` = 18 WHERE `idVehicle` = 1;

UPDATE `Vehicle` SET `lastStopId` = 17, `currentStopId` = 18 WHERE `idVehicle` = 2;

UPDATE `Vehicle` SET `lastStopId` = 17, `currentStopId` = 18 WHERE `idVehicle` = 3;

UPDATE `Vehicle` SET `lastStopId` = 17, `currentStopId` = 18 WHERE `idVehicle` = 4;

UPDATE `Vehicle` SET `lastStopId` = 23, `currentStopId` = 24 WHERE `idVehicle` = 5;

UPDATE `Vehicle` SET `lastStopId` = 23, `currentStopId` = 24 WHERE `idVehicle` = 6;

UPDATE `Vehicle` SET `lastStopId` = 25, `currentStopId` = 27 WHERE `idVehicle` = 7;

UPDATE `Vehicle` SET `lastStopId` = 25, `currentStopId` = 27 WHERE `idVehicle` = 8;

UPDATE `Vehicle` SET `lastStopId` = 29, `currentStopId` = 30 WHERE `idVehicle` = 9;

UPDATE `Vehicle` SET `lastStopId` = 25, `currentStopId` = 26 WHERE `idVehicle` = 10;

UPDATE `Vehicle` SET `lastStopId` = 36, `currentStopId` = 37 WHERE `idVehicle` = 11;

UPDATE `Vehicle` SET `lastStopId` = 36, `currentStopId` = 37 WHERE `idVehicle` = 12;

UPDATE `Vehicle` SET `lastStopId` = 36, `currentStopId` = 37 WHERE `idVehicle` = 13;

UPDATE `Vehicle` SET `lastStopId` = 34, `currentStopId` = 6 WHERE `idVehicle` = 14;

UPDATE `Vehicle` SET `lastStopId` = 34, `currentStopId` = 6 WHERE `idVehicle` = 15;

UPDATE `Vehicle` SET `lastStopId` = 36, `currentStopId` = 37 WHERE `idVehicle` = 16;

-- VehicleCondition: 16 rows

INSERT INTO `VehicleCondition` (`idVehicle`, `mileage`, `dateInspected`) VALUES
  (1, 360161, '2026-06-08 10:00:00'),
  (2, 269049, '2026-09-19 10:00:00'),
  (3, 132451, '2026-11-14 10:00:00'),
  (4, 223121, '2026-09-20 10:00:00'),
  (5, 182333, '2026-11-04 10:00:00'),
  (6, 141162, '2026-10-06 10:00:00'),
  (7, 1277285, '2026-09-12 10:00:00'),
  (8, 1759029, '2026-09-20 10:00:00'),
  (9, 1046896, '2026-06-01 10:00:00'),
  (10, 527448, '2026-09-09 10:00:00'),
  (11, 44408, '2026-11-01 10:00:00'),
  (12, 279958, '2026-08-08 10:00:00'),
  (13, 222416, '2026-06-12 10:00:00'),
  (14, 226656, '2026-08-18 10:00:00'),
  (15, 180445, '2026-07-15 10:00:00'),
  (16, 379363, '2026-10-10 10:00:00');

-- AccidentHistory: 9 rows

INSERT INTO `AccidentHistory` (`idAccidentHistory`, `incidentType`, `time`) VALUES
  (1, 'Collision', '2025-12-12 17:40:00'),
  (2, 'Passenger Fall', '2026-01-09 08:05:00'),
  (3, 'Door Malfunction', '2026-02-20 12:30:00'),
  (4, 'Docking Incident', '2026-03-14 07:45:00'),
  (5, 'Collision', '2026-05-02 16:50:00'),
  (6, 'Pedestrian Near-Miss', '2026-07-18 06:20:00'),
  (7, 'Passenger Fall', '2026-08-30 17:35:00'),
  (8, 'Docking Incident', '2026-10-04 15:55:00'),
  (9, 'Collision', '2026-11-03 07:10:00');

-- AccidentHistory_has_Vehicle: 10 rows

INSERT INTO `AccidentHistory_has_Vehicle` (`idAccidentHistory`, `idVehicle`, `passengerInjuryCount`, `report`, `idStop`) VALUES
  (1, 13, 0, 'Minor rear-end with a car at signal; bumper damage', 33),
  (2, 2, 1, 'Passenger slipped on wet platform while boarding', 6),
  (3, 3, 0, 'Door failed to close; train held 6 min', 5),
  (4, 8, 2, 'Hard landing at slip in high wind', 26),
  (5, 14, 1, 'Side-swipe between two buses in the bay', 36),
  (5, 15, 0, 'Struck while pulling out of the bay', 36),
  (6, 1, 0, 'Pedestrian crossed tracks against signal', 14),
  (7, 11, 1, 'Passenger fell during hard braking', 31),
  (8, 10, 0, 'Contact with wingwall, no damage to vessel', 29),
  (9, 5, 0, 'Car turned into streetcar path', 22);

-- OperationalHistory: 13 rows

INSERT INTO `OperationalHistory` (`idOutage`, `idRoute`, `outageType`, `severity`, `outageStart`, `outageEnd`, `description`) VALUES
  (1, 1, 'Signal Failure', 3, '2025-11-18 07:10:00', '2025-11-18 09:40:00', 'Signal fault between SODO and Beacon Hill'),
  (2, 3, 'Weather', 4, '2025-12-03 05:30:00', '2025-12-03 14:00:00', 'High winds, sailings cancelled'),
  (3, 6, 'Police Activity', 2, '2026-01-14 18:00:00', '2026-01-14 19:15:00', 'Reroute around Delridge'),
  (4, 1, 'Mechanical', 2, '2026-02-21 12:20:00', '2026-02-21 13:05:00', 'Disabled train at Capitol Hill'),
  (5, 5, 'Mechanical', 3, '2026-03-02 06:00:00', '2026-03-02 11:30:00', 'Vessel out of service, reduced schedule'),
  (6, 2, 'Construction', 1, '2026-04-11 20:00:00', '2026-04-12 05:00:00', 'Track work at Old City Hall'),
  (7, 7, 'Weather', 2, '2026-04-29 06:00:00', '2026-04-29 08:00:00', 'Flooding on International Blvd'),
  (8, 4, 'Low Tide', 3, '2026-06-14 06:00:00', '2026-06-14 10:00:00', 'Minus tide, sailings delayed'),
  (9, 1, 'Construction', 3, '2026-07-19 04:00:00', '2026-07-20 04:00:00', 'Weekend single-tracking downtown'),
  (10, 3, 'Mechanical', 2, '2026-08-08 16:30:00', '2026-08-08 18:45:00', 'Engine issue, one boat service'),
  (11, 6, 'Construction', 2, '2026-09-22 09:00:00', '2026-09-22 15:00:00', 'Lane closure at White Center'),
  (12, 1, 'Signal Failure', 4, '2026-10-27 06:45:00', '2026-10-27 10:10:00', 'Power loss at Tukwila Intl Blvd'),
  (13, 6, 'Construction', 3, '2026-11-17 05:00:00', NULL, 'Delridge stop closed for sidewalk rebuild');

-- Passenger: 60 rows

INSERT INTO `Passenger` (`idPassenger`, `firstName`, `lastName`, `phoneNumber`) VALUES
  (1, 'Chris', 'Kim', '253-555-1017'),
  (2, 'Ivan', 'Johnson', '253-555-1034'),
  (3, 'Kai', 'Davis', '253-555-1051'),
  (4, 'Sam', 'Young', '253-555-1068'),
  (5, 'Drew', 'Martinez', '253-555-1085'),
  (6, 'Kai', 'Nguyen', '253-555-1102'),
  (7, 'Hayden', 'Young', '253-555-1119'),
  (8, 'Zoe', 'Jackson', '253-555-1136'),
  (9, 'Ken', 'Patel', NULL),
  (10, 'Drew', 'Anderson', '253-555-1170'),
  (11, 'Mai', 'Lee', '253-555-1187'),
  (12, 'Elena', 'Clark', '253-555-1204'),
  (13, 'Chris', 'Brown', '253-555-1221'),
  (14, 'Noah', 'Smith', '253-555-1238'),
  (15, 'Tuan', 'Kim', '253-555-1255'),
  (16, 'Pat', 'Thomas', '253-555-1272'),
  (17, 'Riley', 'Johnson', '253-555-1289'),
  (18, 'Alex', 'Moore', NULL),
  (19, 'Ravi', 'Wilson', '253-555-1323'),
  (20, 'Hayden', 'Clark', '253-555-1340'),
  (21, 'Mai', 'Brown', '253-555-1357'),
  (22, 'Pat', 'Patel', '253-555-1374'),
  (23, 'Casey', 'Jackson', '253-555-1391'),
  (24, 'Ken', 'Lee', '253-555-1408'),
  (25, 'Sam', 'Patel', '253-555-1425'),
  (26, 'Jordan', 'Walker', '253-555-1442'),
  (27, 'Avery', 'Clark', NULL),
  (28, 'Zoe', 'Jackson', '253-555-1476'),
  (29, 'Mina', 'Brown', '253-555-1493'),
  (30, 'Yuki', 'Lopez', '253-555-1510'),
  (31, 'Pat', 'Walker', '253-555-1527'),
  (32, 'Ravi', 'Johnson', '253-555-1544'),
  (33, 'Mai', 'Smith', '253-555-1561'),
  (34, 'Diego', 'Smith', '253-555-1578'),
  (35, 'Sara', 'Young', '253-555-1595'),
  (36, 'Mina', 'Johnson', NULL),
  (37, 'Ivan', 'Moore', '253-555-1629'),
  (38, 'Sam', 'Young', '253-555-1646'),
  (39, 'Sara', 'Lopez', '253-555-1663'),
  (40, 'Ravi', 'Thomas', '253-555-1680'),
  (41, 'Elena', 'Young', '253-555-1697'),
  (42, 'Pat', 'Clark', '253-555-1714'),
  (43, 'Taylor', 'Anderson', '253-555-1731'),
  (44, 'Zoe', 'Young', '253-555-1748'),
  (45, 'Drew', 'Martinez', NULL),
  (46, 'Ken', 'Young', '253-555-1782'),
  (47, 'Drew', 'Anderson', '253-555-1799'),
  (48, 'Pat', 'Lopez', '253-555-1816'),
  (49, 'Ravi', 'Walker', '253-555-1833'),
  (50, 'Casey', 'Moore', '253-555-1850'),
  (51, 'Elena', 'Nguyen', '253-555-1867'),
  (52, 'Hayden', 'Nguyen', '253-555-1884'),
  (53, 'Lena', 'Jackson', '253-555-1901'),
  (54, 'Jordan', 'Jackson', NULL),
  (55, 'Ravi', 'Nguyen', '253-555-1935'),
  (56, 'Riley', 'Brown', '253-555-1952'),
  (57, 'Jamie', 'Jackson', '253-555-1969'),
  (58, 'Taylor', 'Young', '253-555-1986'),
  (59, 'Ivan', 'Moore', '253-555-2003'),
  (60, 'Ken', 'Thomas', '253-555-2020');

-- TransitCard: 45 rows

INSERT INTO `TransitCard` (`cardNumber`, `idPassenger`, `purchaseTime`, `discount`, `cardValid`) VALUES
  (100001, 1, '2025-06-04 09:00:00', 0.0, 1),
  (100002, 2, '2025-06-07 09:00:00', 0.0, 1),
  (100003, 3, '2025-06-10 09:00:00', 0.0, 1),
  (100004, 4, '2025-06-13 09:00:00', 0.0, 1),
  (100005, 5, '2025-06-16 09:00:00', 0.0, 1),
  (100006, 6, '2025-06-19 09:00:00', 0.1, 1),
  (100007, 7, '2025-06-22 09:00:00', 0.0, 1),
  (100008, 8, '2025-03-09 10:00:00', 0.0, 0),
  (100009, 8, '2025-06-25 09:00:00', 0.0, 1),
  (100010, 9, '2025-06-28 09:00:00', 0.0, 1),
  (100011, 10, '2025-07-01 09:00:00', 0.5, 1),
  (100012, 11, '2025-07-04 09:00:00', 0.0, 1),
  (100013, 12, '2025-07-07 09:00:00', 0.1, 1),
  (100014, 13, '2025-07-10 09:00:00', 0.0, 1),
  (100015, 14, '2025-07-13 09:00:00', 0.0, 1),
  (100016, 15, '2025-07-16 09:00:00', 0.0, 1),
  (100017, 16, '2025-03-17 10:00:00', 0.0, 0),
  (100018, 16, '2025-07-19 09:00:00', 0.0, 1),
  (100019, 17, '2025-07-22 09:00:00', 0.0, 1),
  (100020, 18, '2025-07-25 09:00:00', 0.1, 1),
  (100021, 19, '2025-07-28 09:00:00', 0.0, 1),
  (100022, 20, '2025-07-31 09:00:00', 0.5, 1),
  (100023, 21, '2025-08-03 09:00:00', 0.0, 1),
  (100024, 22, '2025-08-06 09:00:00', 0.0, 1),
  (100025, 23, '2025-08-09 09:00:00', 0.0, 1),
  (100026, 24, '2025-03-05 10:00:00', 0.0, 0),
  (100027, 24, '2025-08-12 09:00:00', 0.1, 1),
  (100028, 25, '2025-08-15 09:00:00', 0.0, 1),
  (100029, 26, '2025-08-18 09:00:00', 0.0, 1),
  (100030, 27, '2025-08-21 09:00:00', 0.0, 1),
  (100031, 28, '2025-08-24 09:00:00', 0.0, 1),
  (100032, 29, '2025-08-27 09:00:00', 0.0, 1),
  (100033, 30, '2025-08-30 09:00:00', 0.5, 1),
  (100034, 31, '2025-09-02 09:00:00', 0.0, 1),
  (100035, 32, '2025-03-13 10:00:00', 0.0, 0),
  (100036, 32, '2025-09-05 09:00:00', 0.0, 1),
  (100037, 33, '2025-09-08 09:00:00', 0.0, 1),
  (100038, 34, '2025-09-11 09:00:00', 0.0, 1),
  (100039, 35, '2025-09-14 09:00:00', 0.0, 1),
  (100040, 36, '2025-09-17 09:00:00', 0.1, 1),
  (100041, 37, '2025-09-20 09:00:00', 0.0, 1),
  (100042, 38, '2025-09-23 09:00:00', 0.0, 1),
  (100043, 39, '2025-09-26 09:00:00', 0.0, 1),
  (100044, 40, '2025-03-01 10:00:00', 0.0, 0),
  (100045, 40, '2025-09-29 09:00:00', 0.5, 1);

-- Ticket: 405 rows

INSERT INTO `Ticket` (`idTicket`, `idPassenger`, `idTripScheduler`, `startStopId`, `endStopId`, `purchaseTime`, `expirationTime`) VALUES
  (1, 53, 1, 11, 16, '2026-10-01 02:08:00', '2026-10-01 07:51:00'),
  (2, 58, 6, 25, 26, '2026-10-01 10:57:00', '2026-10-01 19:05:00'),
  (3, 20, 12, 16, 36, '2026-09-30 23:38:00', '2026-10-01 07:39:00'),
  (4, 55, 14, 16, 17, '2026-10-01 20:56:00', '2026-10-02 07:51:00'),
  (5, 59, 14, 1, 9, '2026-10-01 22:44:00', '2026-10-02 07:51:00'),
  (6, 50, 14, 15, 16, '2026-10-02 00:29:00', '2026-10-02 07:51:00'),
  (7, 23, 15, 9, 11, '2026-10-02 08:14:00', '2026-10-02 19:21:00'),
  (8, 19, 15, 1, 18, '2026-10-02 15:30:00', '2026-10-02 19:21:00'),
  (9, 19, 20, 25, 27, '2026-10-02 06:09:00', '2026-10-02 10:30:00'),
  (10, 46, 20, 25, 27, '2026-10-02 00:20:00', '2026-10-02 10:30:00'),
  (11, 12, 24, 33, 6, '2026-10-02 11:38:00', '2026-10-02 18:02:00'),
  (12, 50, 25, 35, 36, '2026-10-01 21:16:00', '2026-10-02 07:39:00'),
  (13, 2, 27, 12, 14, '2026-10-02 20:45:00', '2026-10-03 07:51:00'),
  (14, 42, 27, 3, 6, '2026-10-02 20:19:00', '2026-10-03 07:51:00'),
  (15, 8, 32, 25, 26, '2026-10-03 08:44:00', '2026-10-03 19:05:00'),
  (16, 51, 33, 25, 27, '2026-10-03 04:46:00', '2026-10-03 10:30:00'),
  (17, 43, 33, 25, 27, '2026-10-03 05:54:00', '2026-10-03 10:30:00'),
  (18, 43, 40, 4, 6, '2026-10-03 21:18:00', '2026-10-04 07:51:00'),
  (19, 30, 41, 10, 17, '2026-10-04 14:11:00', '2026-10-04 19:21:00'),
  (20, 26, 42, 20, 22, '2026-10-03 23:44:00', '2026-10-04 08:15:00'),
  (21, 12, 43, 19, 22, '2026-10-04 15:11:00', '2026-10-04 17:15:00'),
  (22, 45, 49, 33, 34, '2026-10-04 00:58:00', '2026-10-04 08:02:00'),
  (23, 41, 49, 31, 6, '2026-10-04 04:11:00', '2026-10-04 08:02:00'),
  (24, 50, 50, 34, 6, '2026-10-04 14:42:00', '2026-10-04 18:02:00'),
  (25, 35, 53, 13, 14, '2026-10-05 01:26:00', '2026-10-05 07:51:00'),
  (26, 51, 54, 11, 18, '2026-10-05 12:23:00', '2026-10-05 19:21:00'),
  (27, 54, 55, 19, 22, '2026-10-05 01:21:00', '2026-10-05 08:15:00'),
  (28, 34, 57, 25, 26, '2026-10-05 03:45:00', '2026-10-05 08:45:00'),
  (29, 41, 58, 25, 26, '2026-10-05 09:52:00', '2026-10-05 19:05:00'),
  (30, 52, 62, 31, 33, '2026-10-04 21:20:00', '2026-10-05 08:02:00'),
  (31, 55, 63, 33, 6, '2026-10-05 07:31:00', '2026-10-05 18:02:00'),
  (32, 16, 64, 36, 37, '2026-10-05 04:23:00', '2026-10-05 07:39:00'),
  (33, 48, 65, 16, 35, '2026-10-05 16:23:00', '2026-10-05 18:24:00'),
  (34, 15, 67, 15, 16, '2026-10-06 11:48:00', '2026-10-06 19:21:00'),
  (35, 23, 70, 25, 26, '2026-10-06 06:49:00', '2026-10-06 08:45:00'),
  (36, 52, 73, 28, 30, '2026-10-06 05:29:00', '2026-10-06 08:20:00'),
  (37, 59, 74, 28, 30, '2026-10-06 06:28:00', '2026-10-06 17:30:00'),
  (38, 35, 75, 34, 6, '2026-10-06 01:45:00', '2026-10-06 08:02:00'),
  (39, 59, 77, 35, 36, '2026-10-06 01:53:00', '2026-10-06 07:39:00'),
  (40, 12, 78, 16, 36, '2026-10-06 13:25:00', '2026-10-06 18:24:00'),
  (41, 30, 78, 35, 37, '2026-10-06 16:43:00', '2026-10-06 18:24:00'),
  (42, 48, 79, 2, 7, '2026-10-07 05:51:00', '2026-10-07 07:51:00'),
  (43, 41, 79, 7, 11, '2026-10-07 02:06:00', '2026-10-07 07:51:00'),
  (44, 39, 80, 11, 13, '2026-10-07 08:20:00', '2026-10-07 19:21:00'),
  (45, 58, 80, 10, 11, '2026-10-07 12:43:00', '2026-10-07 19:21:00'),
  (46, 31, 82, 21, 24, '2026-10-07 09:53:00', '2026-10-07 17:15:00'),
  (47, 51, 82, 22, 24, '2026-10-07 15:25:00', '2026-10-07 17:15:00'),
  (48, 5, 83, 25, 26, '2026-10-06 21:56:00', '2026-10-07 08:45:00'),
  (49, 45, 85, 25, 27, '2026-10-07 00:52:00', '2026-10-07 10:30:00'),
  (50, 32, 91, 16, 35, '2026-10-07 11:06:00', '2026-10-07 18:24:00'),
  (51, 48, 93, 10, 12, '2026-10-08 16:40:00', '2026-10-08 19:21:00'),
  (52, 41, 96, 25, 26, '2026-10-08 01:25:00', '2026-10-08 08:45:00'),
  (53, 55, 97, 25, 26, '2026-10-08 08:47:00', '2026-10-08 19:05:00'),
  (54, 57, 98, 25, 27, '2026-10-08 07:31:00', '2026-10-08 10:30:00'),
  (55, 54, 99, 29, 30, '2026-10-07 23:23:00', '2026-10-08 08:20:00'),
  (56, 43, 101, 32, 6, '2026-10-08 05:36:00', '2026-10-08 08:02:00'),
  (57, 23, 105, 8, 11, '2026-10-09 03:45:00', '2026-10-09 07:51:00'),
  (58, 34, 106, 5, 8, '2026-10-09 15:04:00', '2026-10-09 19:21:00'),
  (59, 51, 113, 28, 29, '2026-10-09 06:31:00', '2026-10-09 17:30:00'),
  (60, 54, 115, 31, 32, '2026-10-09 11:12:00', '2026-10-09 18:02:00'),
  (61, 3, 117, 36, 37, '2026-10-09 16:14:00', '2026-10-09 18:24:00'),
  (62, 32, 122, 25, 26, '2026-10-10 05:10:00', '2026-10-10 08:45:00'),
  (63, 5, 123, 25, 26, '2026-10-10 14:56:00', '2026-10-10 19:05:00'),
  (64, 53, 130, 35, 36, '2026-10-10 08:30:00', '2026-10-10 18:24:00'),
  (65, 23, 130, 36, 37, '2026-10-10 12:36:00', '2026-10-10 18:24:00'),
  (66, 35, 133, 19, 24, '2026-10-11 05:00:00', '2026-10-11 08:15:00'),
  (67, 56, 137, 25, 27, '2026-10-11 03:36:00', '2026-10-11 10:30:00'),
  (68, 45, 140, 32, 33, '2026-10-11 04:17:00', '2026-10-11 08:02:00'),
  (69, 13, 141, 32, 34, '2026-10-11 09:03:00', '2026-10-11 18:02:00'),
  (70, 25, 142, 16, 37, '2026-10-11 01:23:00', '2026-10-11 07:39:00'),
  (71, 32, 145, 8, 14, '2026-10-12 09:15:00', '2026-10-12 19:21:00'),
  (72, 45, 148, 25, 26, '2026-10-12 04:51:00', '2026-10-12 08:45:00'),
  (73, 39, 152, 28, 30, '2026-10-12 07:12:00', '2026-10-12 17:30:00'),
  (74, 44, 153, 33, 34, '2026-10-12 06:34:00', '2026-10-12 08:02:00'),
  (75, 53, 158, 2, 6, '2026-10-13 08:19:00', '2026-10-13 19:21:00'),
  (76, 48, 161, 25, 26, '2026-10-13 04:10:00', '2026-10-13 08:45:00'),
  (77, 59, 163, 25, 27, '2026-10-13 01:59:00', '2026-10-13 10:30:00'),
  (78, 35, 164, 29, 30, '2026-10-13 06:05:00', '2026-10-13 08:20:00'),
  (79, 38, 166, 31, 34, '2026-10-13 01:39:00', '2026-10-13 08:02:00'),
  (80, 31, 170, 14, 18, '2026-10-14 04:11:00', '2026-10-14 07:51:00'),
  (81, 48, 170, 8, 11, '2026-10-14 04:17:00', '2026-10-14 07:51:00'),
  (82, 44, 170, 7, 13, '2026-10-14 01:26:00', '2026-10-14 07:51:00'),
  (83, 56, 171, 1, 3, '2026-10-14 08:40:00', '2026-10-14 19:21:00'),
  (84, 60, 171, 17, 18, '2026-10-14 10:17:00', '2026-10-14 19:21:00'),
  (85, 51, 172, 20, 24, '2026-10-14 04:12:00', '2026-10-14 08:15:00'),
  (86, 41, 174, 25, 26, '2026-10-14 05:53:00', '2026-10-14 08:45:00'),
  (87, 50, 175, 25, 26, '2026-10-14 15:40:00', '2026-10-14 19:05:00'),
  (88, 59, 175, 25, 26, '2026-10-14 15:10:00', '2026-10-14 19:05:00'),
  (89, 29, 180, 32, 34, '2026-10-14 07:08:00', '2026-10-14 18:02:00'),
  (90, 29, 182, 16, 36, '2026-10-14 12:07:00', '2026-10-14 18:24:00'),
  (91, 11, 183, 5, 6, '2026-10-14 23:19:00', '2026-10-15 07:51:00'),
  (92, 53, 183, 9, 14, '2026-10-15 02:12:00', '2026-10-15 07:51:00'),
  (93, 58, 183, 4, 6, '2026-10-14 20:44:00', '2026-10-15 07:51:00'),
  (94, 44, 187, 25, 26, '2026-10-15 06:38:00', '2026-10-15 08:45:00'),
  (95, 11, 188, 25, 26, '2026-10-15 07:40:00', '2026-10-15 19:05:00'),
  (96, 56, 189, 25, 27, '2026-10-15 03:27:00', '2026-10-15 10:30:00'),
  (97, 23, 191, 29, 30, '2026-10-15 08:07:00', '2026-10-15 17:30:00'),
  (98, 7, 192, 32, 33, '2026-10-14 23:11:00', '2026-10-15 08:02:00'),
  (99, 6, 194, 35, 37, '2026-10-15 02:09:00', '2026-10-15 07:39:00'),
  (100, 53, 195, 35, 37, '2026-10-15 15:53:00', '2026-10-15 18:24:00'),
  (101, 8, 196, 1, 18, '2026-10-16 04:00:00', '2026-10-16 07:51:00'),
  (102, 6, 199, 23, 24, '2026-10-16 13:12:00', '2026-10-16 17:15:00'),
  (103, 54, 200, 25, 26, '2026-10-16 00:36:00', '2026-10-16 08:45:00'),
  (104, 50, 200, 25, 26, '2026-10-16 02:16:00', '2026-10-16 08:45:00'),
  (105, 51, 201, 25, 26, '2026-10-16 10:57:00', '2026-10-16 19:05:00'),
  (106, 41, 203, 29, 30, '2026-10-16 03:08:00', '2026-10-16 08:20:00'),
  (107, 1, 205, 34, 6, '2026-10-15 23:33:00', '2026-10-16 08:02:00'),
  (108, 54, 205, 32, 6, '2026-10-16 00:19:00', '2026-10-16 08:02:00'),
  (109, 56, 206, 33, 34, '2026-10-16 07:08:00', '2026-10-16 18:02:00'),
  (110, 58, 208, 35, 37, '2026-10-16 13:42:00', '2026-10-16 18:24:00'),
  (111, 31, 208, 35, 36, '2026-10-16 14:07:00', '2026-10-16 18:24:00'),
  (112, 53, 212, 21, 23, '2026-10-17 11:01:00', '2026-10-17 17:15:00'),
  (113, 43, 214, 25, 26, '2026-10-17 16:40:00', '2026-10-17 19:05:00'),
  (114, 41, 215, 25, 27, '2026-10-17 03:22:00', '2026-10-17 10:30:00'),
  (115, 21, 219, 34, 6, '2026-10-17 12:01:00', '2026-10-17 18:02:00'),
  (116, 41, 221, 16, 37, '2026-10-17 13:11:00', '2026-10-17 18:24:00'),
  (117, 53, 222, 10, 13, '2026-10-18 06:01:00', '2026-10-18 07:51:00'),
  (118, 27, 222, 5, 7, '2026-10-18 04:20:00', '2026-10-18 07:51:00'),
  (119, 48, 222, 13, 15, '2026-10-17 22:01:00', '2026-10-18 07:51:00'),
  (120, 59, 223, 1, 18, '2026-10-18 15:30:00', '2026-10-18 19:21:00'),
  (121, 47, 224, 19, 20, '2026-10-18 05:40:00', '2026-10-18 08:15:00'),
  (122, 51, 225, 22, 23, '2026-10-18 13:50:00', '2026-10-18 17:15:00'),
  (123, 60, 227, 25, 26, '2026-10-18 15:11:00', '2026-10-18 19:05:00'),
  (124, 8, 229, 29, 30, '2026-10-18 06:21:00', '2026-10-18 08:20:00'),
  (125, 47, 239, 25, 26, '2026-10-19 01:20:00', '2026-10-19 08:45:00'),
  (126, 49, 240, 25, 26, '2026-10-19 16:24:00', '2026-10-19 19:05:00'),
  (127, 47, 243, 29, 30, '2026-10-19 14:18:00', '2026-10-19 17:30:00'),
  (128, 59, 243, 28, 29, '2026-10-19 08:18:00', '2026-10-19 17:30:00'),
  (129, 32, 244, 33, 6, '2026-10-19 02:00:00', '2026-10-19 08:02:00'),
  (130, 50, 244, 32, 34, '2026-10-19 03:08:00', '2026-10-19 08:02:00'),
  (131, 60, 245, 32, 34, '2026-10-19 09:21:00', '2026-10-19 18:02:00'),
  (132, 47, 248, 3, 5, '2026-10-19 22:56:00', '2026-10-20 07:51:00'),
  (133, 21, 248, 3, 11, '2026-10-20 01:42:00', '2026-10-20 07:51:00'),
  (134, 57, 249, 3, 5, '2026-10-20 12:08:00', '2026-10-20 19:21:00'),
  (135, 11, 249, 16, 17, '2026-10-20 16:21:00', '2026-10-20 19:21:00'),
  (136, 47, 252, 25, 26, '2026-10-19 23:41:00', '2026-10-20 08:45:00'),
  (137, 56, 257, 34, 6, '2026-10-20 04:30:00', '2026-10-20 08:02:00'),
  (138, 35, 259, 36, 37, '2026-10-20 03:09:00', '2026-10-20 07:39:00'),
  (139, 2, 261, 11, 13, '2026-10-21 06:03:00', '2026-10-21 07:51:00'),
  (140, 55, 262, 4, 6, '2026-10-21 17:16:00', '2026-10-21 19:21:00'),
  (141, 1, 264, 19, 21, '2026-10-21 12:18:00', '2026-10-21 17:15:00'),
  (142, 56, 265, 25, 26, '2026-10-21 01:46:00', '2026-10-21 08:45:00'),
  (143, 47, 265, 25, 26, '2026-10-21 03:12:00', '2026-10-21 08:45:00'),
  (144, 49, 266, 25, 26, '2026-10-21 10:04:00', '2026-10-21 19:05:00'),
  (145, 52, 267, 25, 27, '2026-10-21 04:39:00', '2026-10-21 10:30:00'),
  (146, 48, 267, 25, 27, '2026-10-21 06:26:00', '2026-10-21 10:30:00'),
  (147, 24, 269, 28, 30, '2026-10-21 07:35:00', '2026-10-21 17:30:00'),
  (148, 32, 270, 34, 6, '2026-10-21 05:10:00', '2026-10-21 08:02:00'),
  (149, 9, 273, 35, 36, '2026-10-21 09:58:00', '2026-10-21 18:24:00'),
  (150, 48, 274, 1, 5, '2026-10-21 21:40:00', '2026-10-22 07:51:00'),
  (151, 45, 275, 2, 4, '2026-10-22 09:59:00', '2026-10-22 19:21:00'),
  (152, 50, 278, 25, 26, '2026-10-22 03:10:00', '2026-10-22 08:45:00'),
  (153, 43, 278, 25, 26, '2026-10-22 01:12:00', '2026-10-22 08:45:00'),
  (154, 46, 278, 25, 26, '2026-10-22 02:47:00', '2026-10-22 08:45:00'),
  (155, 46, 278, 25, 26, '2026-10-22 01:53:00', '2026-10-22 08:45:00'),
  (156, 44, 280, 25, 27, '2026-10-22 00:09:00', '2026-10-22 10:30:00'),
  (157, 59, 281, 29, 30, '2026-10-21 23:27:00', '2026-10-22 08:20:00'),
  (158, 46, 281, 29, 30, '2026-10-21 21:06:00', '2026-10-22 08:20:00'),
  (159, 58, 284, 34, 6, '2026-10-22 16:02:00', '2026-10-22 18:02:00'),
  (160, 33, 285, 35, 36, '2026-10-22 02:57:00', '2026-10-22 07:39:00'),
  (161, 51, 287, 15, 16, '2026-10-23 03:45:00', '2026-10-23 07:51:00'),
  (162, 47, 287, 17, 18, '2026-10-23 03:09:00', '2026-10-23 07:51:00'),
  (163, 7, 288, 17, 18, '2026-10-23 14:43:00', '2026-10-23 19:21:00'),
  (164, 42, 288, 15, 18, '2026-10-23 11:26:00', '2026-10-23 19:21:00'),
  (165, 28, 289, 23, 24, '2026-10-22 22:50:00', '2026-10-23 08:15:00'),
  (166, 24, 298, 36, 37, '2026-10-22 23:17:00', '2026-10-23 07:39:00'),
  (167, 49, 300, 2, 5, '2026-10-24 02:13:00', '2026-10-24 07:51:00'),
  (168, 32, 300, 1, 18, '2026-10-24 04:00:00', '2026-10-24 07:51:00'),
  (169, 52, 301, 13, 15, '2026-10-24 12:18:00', '2026-10-24 19:21:00'),
  (170, 39, 302, 22, 24, '2026-10-24 05:16:00', '2026-10-24 08:15:00'),
  (171, 39, 304, 25, 26, '2026-10-24 04:49:00', '2026-10-24 08:45:00'),
  (172, 30, 304, 25, 26, '2026-10-23 23:14:00', '2026-10-24 08:45:00'),
  (173, 57, 307, 28, 30, '2026-10-24 01:05:00', '2026-10-24 08:20:00'),
  (174, 12, 313, 5, 17, '2026-10-24 20:37:00', '2026-10-25 07:51:00'),
  (175, 24, 314, 2, 3, '2026-10-25 15:24:00', '2026-10-25 19:21:00'),
  (176, 10, 314, 7, 9, '2026-10-25 08:21:00', '2026-10-25 19:21:00'),
  (177, 47, 315, 20, 21, '2026-10-25 02:01:00', '2026-10-25 08:15:00'),
  (178, 51, 317, 25, 26, '2026-10-25 04:42:00', '2026-10-25 08:45:00'),
  (179, 57, 326, 9, 11, '2026-10-25 22:43:00', '2026-10-26 07:51:00'),
  (180, 41, 326, 17, 18, '2026-10-25 22:38:00', '2026-10-26 07:51:00'),
  (181, 58, 327, 15, 16, '2026-10-26 08:44:00', '2026-10-26 19:21:00'),
  (182, 55, 328, 19, 21, '2026-10-26 06:01:00', '2026-10-26 08:15:00'),
  (183, 28, 329, 22, 24, '2026-10-26 08:19:00', '2026-10-26 17:15:00'),
  (184, 17, 330, 25, 26, '2026-10-26 01:16:00', '2026-10-26 08:45:00'),
  (185, 56, 334, 29, 30, '2026-10-26 15:03:00', '2026-10-26 17:30:00'),
  (186, 14, 335, 34, 6, '2026-10-25 23:49:00', '2026-10-26 08:02:00'),
  (187, 17, 335, 32, 33, '2026-10-26 04:04:00', '2026-10-26 08:02:00'),
  (188, 24, 336, 32, 34, '2026-10-26 11:04:00', '2026-10-26 18:02:00'),
  (189, 47, 341, 22, 23, '2026-10-27 03:43:00', '2026-10-27 08:15:00'),
  (190, 43, 342, 19, 20, '2026-10-27 08:40:00', '2026-10-27 17:15:00'),
  (191, 57, 344, 25, 26, '2026-10-27 08:14:00', '2026-10-27 19:05:00'),
  (192, 53, 349, 31, 6, '2026-10-27 11:38:00', '2026-10-27 18:02:00'),
  (193, 59, 350, 35, 37, '2026-10-27 01:07:00', '2026-10-27 07:39:00'),
  (194, 9, 351, 35, 37, '2026-10-27 15:49:00', '2026-10-27 18:24:00'),
  (195, 27, 352, 8, 10, '2026-10-27 21:48:00', '2026-10-28 07:51:00'),
  (196, 19, 353, 12, 14, '2026-10-28 16:13:00', '2026-10-28 19:21:00'),
  (197, 24, 354, 19, 20, '2026-10-28 03:21:00', '2026-10-28 08:15:00'),
  (198, 50, 355, 20, 21, '2026-10-28 13:59:00', '2026-10-28 17:15:00'),
  (199, 26, 356, 25, 26, '2026-10-27 22:14:00', '2026-10-28 08:45:00'),
  (200, 44, 358, 25, 27, '2026-10-28 06:06:00', '2026-10-28 10:30:00'),
  (201, 45, 359, 28, 30, '2026-10-28 01:31:00', '2026-10-28 08:20:00'),
  (202, 56, 360, 29, 30, '2026-10-28 12:51:00', '2026-10-28 17:30:00'),
  (203, 37, 361, 31, 32, '2026-10-28 05:44:00', '2026-10-28 08:02:00'),
  (204, 45, 361, 32, 6, '2026-10-28 04:49:00', '2026-10-28 08:02:00'),
  (205, 47, 362, 32, 33, '2026-10-28 09:29:00', '2026-10-28 18:02:00'),
  (206, 15, 364, 16, 36, '2026-10-28 12:44:00', '2026-10-28 18:24:00'),
  (207, 41, 365, 5, 6, '2026-10-29 01:10:00', '2026-10-29 07:51:00'),
  (208, 58, 366, 2, 4, '2026-10-29 16:15:00', '2026-10-29 19:21:00'),
  (209, 43, 366, 1, 3, '2026-10-29 08:48:00', '2026-10-29 19:21:00'),
  (210, 34, 368, 22, 24, '2026-10-29 10:06:00', '2026-10-29 17:15:00'),
  (211, 41, 372, 29, 30, '2026-10-29 04:14:00', '2026-10-29 08:20:00'),
  (212, 6, 375, 31, 6, '2026-10-29 14:30:00', '2026-10-29 18:02:00'),
  (213, 60, 376, 35, 37, '2026-10-28 22:16:00', '2026-10-29 07:39:00'),
  (214, 24, 377, 16, 36, '2026-10-29 07:44:00', '2026-10-29 18:24:00'),
  (215, 60, 377, 35, 36, '2026-10-29 13:49:00', '2026-10-29 18:24:00'),
  (216, 4, 378, 3, 9, '2026-10-30 03:50:00', '2026-10-30 07:51:00'),
  (217, 51, 379, 17, 18, '2026-10-30 09:02:00', '2026-10-30 19:21:00'),
  (218, 21, 379, 9, 11, '2026-10-30 16:07:00', '2026-10-30 19:21:00'),
  (219, 59, 379, 1, 3, '2026-10-30 14:43:00', '2026-10-30 19:21:00'),
  (220, 45, 380, 21, 22, '2026-10-29 22:40:00', '2026-10-30 08:15:00'),
  (221, 57, 386, 29, 30, '2026-10-30 07:16:00', '2026-10-30 17:30:00'),
  (222, 8, 386, 29, 30, '2026-10-30 08:14:00', '2026-10-30 17:30:00'),
  (223, 43, 388, 32, 33, '2026-10-30 07:55:00', '2026-10-30 18:02:00'),
  (224, 60, 391, 3, 8, '2026-10-31 01:57:00', '2026-10-31 07:51:00'),
  (225, 59, 392, 17, 18, '2026-10-31 11:34:00', '2026-10-31 19:21:00'),
  (226, 33, 397, 25, 27, '2026-10-31 05:20:00', '2026-10-31 10:30:00'),
  (227, 47, 403, 36, 37, '2026-10-31 07:41:00', '2026-10-31 18:24:00'),
  (228, 32, 406, 23, 24, '2026-11-01 05:50:00', '2026-11-01 08:15:00'),
  (229, 55, 409, 25, 26, '2026-11-01 14:40:00', '2026-11-01 19:05:00'),
  (230, 55, 410, 25, 27, '2026-10-31 23:00:00', '2026-11-01 10:30:00'),
  (231, 43, 410, 25, 27, '2026-11-01 06:30:00', '2026-11-01 10:30:00'),
  (232, 49, 417, 16, 17, '2026-11-02 01:36:00', '2026-11-02 07:51:00'),
  (233, 45, 418, 17, 18, '2026-11-02 17:24:00', '2026-11-02 19:21:00'),
  (234, 42, 419, 20, 21, '2026-11-02 01:22:00', '2026-11-02 08:15:00'),
  (235, 45, 420, 21, 22, '2026-11-02 10:00:00', '2026-11-02 17:15:00'),
  (236, 42, 421, 25, 26, '2026-11-02 05:49:00', '2026-11-02 08:45:00'),
  (237, 38, 422, 25, 26, '2026-11-02 15:31:00', '2026-11-02 19:05:00'),
  (238, 56, 422, 25, 26, '2026-11-02 15:21:00', '2026-11-02 19:05:00'),
  (239, 15, 423, 25, 27, '2026-11-02 08:05:00', '2026-11-02 10:30:00'),
  (240, 36, 424, 29, 30, '2026-11-02 04:31:00', '2026-11-02 08:20:00'),
  (241, 50, 426, 34, 6, '2026-11-02 01:15:00', '2026-11-02 08:02:00'),
  (242, 25, 427, 34, 6, '2026-11-02 12:33:00', '2026-11-02 18:02:00'),
  (243, 47, 429, 16, 35, '2026-11-02 08:55:00', '2026-11-02 18:24:00'),
  (244, 29, 433, 19, 24, '2026-11-03 14:00:00', '2026-11-03 17:15:00'),
  (245, 60, 439, 34, 6, '2026-11-03 05:51:00', '2026-11-03 08:02:00'),
  (246, 29, 444, 2, 4, '2026-11-04 08:55:00', '2026-11-04 19:21:00'),
  (247, 43, 444, 5, 7, '2026-11-04 11:11:00', '2026-11-04 19:21:00'),
  (248, 45, 445, 20, 24, '2026-11-03 21:03:00', '2026-11-04 08:15:00'),
  (249, 47, 445, 20, 23, '2026-11-04 06:45:00', '2026-11-04 08:15:00'),
  (250, 8, 445, 22, 23, '2026-11-04 03:36:00', '2026-11-04 08:15:00'),
  (251, 23, 446, 20, 21, '2026-11-04 06:00:00', '2026-11-04 17:15:00'),
  (252, 55, 449, 25, 27, '2026-11-03 23:34:00', '2026-11-04 10:30:00'),
  (253, 44, 453, 32, 33, '2026-11-04 12:52:00', '2026-11-04 18:02:00'),
  (254, 16, 454, 36, 37, '2026-11-03 21:19:00', '2026-11-04 07:39:00'),
  (255, 47, 456, 12, 18, '2026-11-05 00:13:00', '2026-11-05 07:51:00'),
  (256, 58, 456, 4, 9, '2026-11-05 04:18:00', '2026-11-05 07:51:00'),
  (257, 23, 456, 13, 17, '2026-11-05 04:14:00', '2026-11-05 07:51:00'),
  (258, 25, 456, 8, 9, '2026-11-04 21:40:00', '2026-11-05 07:51:00'),
  (259, 18, 457, 14, 17, '2026-11-05 10:58:00', '2026-11-05 19:21:00'),
  (260, 8, 457, 17, 18, '2026-11-05 11:14:00', '2026-11-05 19:21:00'),
  (261, 47, 460, 25, 26, '2026-11-04 21:39:00', '2026-11-05 08:45:00'),
  (262, 55, 462, 25, 27, '2026-11-05 04:56:00', '2026-11-05 10:30:00'),
  (263, 54, 462, 25, 27, '2026-11-04 23:26:00', '2026-11-05 10:30:00'),
  (264, 13, 465, 33, 34, '2026-11-05 03:39:00', '2026-11-05 08:02:00'),
  (265, 41, 470, 16, 17, '2026-11-06 14:16:00', '2026-11-06 19:21:00'),
  (266, 55, 472, 22, 23, '2026-11-06 09:41:00', '2026-11-06 17:15:00'),
  (267, 47, 473, 25, 26, '2026-11-06 01:32:00', '2026-11-06 08:45:00'),
  (268, 42, 482, 2, 4, '2026-11-06 23:22:00', '2026-11-07 07:51:00'),
  (269, 56, 483, 4, 7, '2026-11-07 13:30:00', '2026-11-07 19:21:00'),
  (270, 55, 483, 5, 18, '2026-11-07 12:32:00', '2026-11-07 19:21:00'),
  (271, 49, 485, 19, 21, '2026-11-07 15:22:00', '2026-11-07 17:15:00'),
  (272, 58, 486, 25, 26, '2026-11-07 06:32:00', '2026-11-07 08:45:00'),
  (273, 35, 492, 31, 6, '2026-11-07 14:30:00', '2026-11-07 18:02:00'),
  (274, 54, 493, 36, 37, '2026-11-07 01:53:00', '2026-11-07 07:39:00'),
  (275, 60, 494, 35, 36, '2026-11-07 10:07:00', '2026-11-07 18:24:00'),
  (276, 25, 495, 1, 3, '2026-11-08 04:59:00', '2026-11-08 07:51:00'),
  (277, 7, 500, 25, 26, '2026-11-08 16:33:00', '2026-11-08 19:05:00'),
  (278, 1, 508, 11, 12, '2026-11-09 02:25:00', '2026-11-09 07:51:00'),
  (279, 46, 508, 9, 11, '2026-11-09 00:12:00', '2026-11-09 07:51:00'),
  (280, 58, 509, 15, 16, '2026-11-09 16:36:00', '2026-11-09 19:21:00'),
  (281, 42, 509, 9, 12, '2026-11-09 14:49:00', '2026-11-09 19:21:00'),
  (282, 43, 509, 14, 16, '2026-11-09 08:50:00', '2026-11-09 19:21:00'),
  (283, 45, 511, 23, 24, '2026-11-09 08:32:00', '2026-11-09 17:15:00'),
  (284, 51, 512, 25, 26, '2026-11-09 03:01:00', '2026-11-09 08:45:00'),
  (285, 55, 513, 25, 26, '2026-11-09 14:27:00', '2026-11-09 19:05:00'),
  (286, 13, 513, 25, 26, '2026-11-09 11:04:00', '2026-11-09 19:05:00'),
  (287, 49, 515, 28, 29, '2026-11-09 04:37:00', '2026-11-09 08:20:00'),
  (288, 36, 518, 33, 34, '2026-11-09 13:37:00', '2026-11-09 18:02:00'),
  (289, 10, 518, 33, 6, '2026-11-09 12:22:00', '2026-11-09 18:02:00'),
  (290, 40, 518, 33, 34, '2026-11-09 16:22:00', '2026-11-09 18:02:00'),
  (291, 23, 519, 36, 37, '2026-11-09 03:03:00', '2026-11-09 07:39:00'),
  (292, 45, 521, 12, 13, '2026-11-09 20:54:00', '2026-11-10 07:51:00'),
  (293, 46, 524, 19, 22, '2026-11-10 14:39:00', '2026-11-10 17:15:00'),
  (294, 56, 528, 28, 30, '2026-11-10 00:35:00', '2026-11-10 08:20:00'),
  (295, 59, 530, 32, 33, '2026-11-10 00:02:00', '2026-11-10 08:02:00'),
  (296, 16, 532, 16, 35, '2026-11-09 21:05:00', '2026-11-10 07:39:00'),
  (297, 41, 533, 16, 35, '2026-11-10 11:53:00', '2026-11-10 18:24:00'),
  (298, 46, 534, 6, 7, '2026-11-11 05:26:00', '2026-11-11 07:51:00'),
  (299, 45, 535, 5, 7, '2026-11-11 10:26:00', '2026-11-11 19:21:00'),
  (300, 39, 535, 4, 5, '2026-11-11 10:01:00', '2026-11-11 19:21:00'),
  (301, 22, 539, 25, 26, '2026-11-11 13:33:00', '2026-11-11 19:05:00'),
  (302, 28, 542, 28, 29, '2026-11-11 07:12:00', '2026-11-11 17:30:00'),
  (303, 24, 543, 32, 33, '2026-11-11 04:00:00', '2026-11-11 08:02:00'),
  (304, 17, 544, 31, 32, '2026-11-11 11:17:00', '2026-11-11 18:02:00'),
  (305, 58, 544, 31, 32, '2026-11-11 13:54:00', '2026-11-11 18:02:00'),
  (306, 58, 544, 31, 6, '2026-11-11 14:30:00', '2026-11-11 18:02:00'),
  (307, 53, 545, 35, 37, '2026-11-11 04:57:00', '2026-11-11 07:39:00'),
  (308, 59, 545, 36, 37, '2026-11-11 00:17:00', '2026-11-11 07:39:00'),
  (309, 43, 547, 14, 16, '2026-11-12 04:27:00', '2026-11-12 07:51:00'),
  (310, 7, 548, 12, 14, '2026-11-12 16:55:00', '2026-11-12 19:21:00'),
  (311, 42, 549, 20, 22, '2026-11-12 00:32:00', '2026-11-12 08:15:00'),
  (312, 47, 550, 23, 24, '2026-11-12 11:41:00', '2026-11-12 17:15:00'),
  (313, 32, 555, 28, 29, '2026-11-12 09:32:00', '2026-11-12 17:30:00'),
  (314, 46, 555, 28, 29, '2026-11-12 06:57:00', '2026-11-12 17:30:00'),
  (315, 48, 555, 29, 30, '2026-11-12 13:07:00', '2026-11-12 17:30:00'),
  (316, 47, 556, 33, 34, '2026-11-12 05:21:00', '2026-11-12 08:02:00'),
  (317, 56, 557, 32, 6, '2026-11-12 14:19:00', '2026-11-12 18:02:00'),
  (318, 40, 560, 8, 10, '2026-11-13 00:41:00', '2026-11-13 07:51:00'),
  (319, 55, 560, 1, 2, '2026-11-12 23:04:00', '2026-11-13 07:51:00'),
  (320, 19, 560, 15, 17, '2026-11-12 21:32:00', '2026-11-13 07:51:00'),
  (321, 49, 561, 3, 13, '2026-11-13 17:20:00', '2026-11-13 19:21:00'),
  (322, 29, 566, 25, 27, '2026-11-13 03:58:00', '2026-11-13 10:30:00'),
  (323, 49, 569, 32, 6, '2026-11-13 06:04:00', '2026-11-13 08:02:00'),
  (324, 55, 570, 33, 6, '2026-11-13 11:51:00', '2026-11-13 18:02:00'),
  (325, 56, 570, 32, 33, '2026-11-13 14:27:00', '2026-11-13 18:02:00'),
  (326, 60, 574, 13, 15, '2026-11-14 13:57:00', '2026-11-14 19:21:00'),
  (327, 21, 577, 25, 26, '2026-11-14 02:35:00', '2026-11-14 08:45:00'),
  (328, 49, 586, 1, 3, '2026-11-15 03:25:00', '2026-11-15 07:51:00'),
  (329, 44, 591, 25, 26, '2026-11-15 15:30:00', '2026-11-15 19:05:00'),
  (330, 34, 593, 29, 30, '2026-11-15 03:07:00', '2026-11-15 08:20:00'),
  (331, 60, 598, 36, 37, '2026-11-15 14:31:00', '2026-11-15 18:24:00'),
  (332, 56, 599, 13, 16, '2026-11-16 02:09:00', '2026-11-16 07:51:00'),
  (333, 14, 599, 17, 18, '2026-11-15 22:57:00', '2026-11-16 07:51:00'),
  (334, 59, 599, 7, 15, '2026-11-15 23:31:00', '2026-11-16 07:51:00'),
  (335, 53, 600, 4, 5, '2026-11-16 13:09:00', '2026-11-16 19:21:00'),
  (336, 32, 602, 21, 23, '2026-11-16 15:29:00', '2026-11-16 17:15:00'),
  (337, 30, 602, 19, 24, '2026-11-16 14:00:00', '2026-11-16 17:15:00'),
  (338, 60, 605, 25, 27, '2026-11-16 01:46:00', '2026-11-16 10:30:00'),
  (339, 8, 605, 25, 27, '2026-11-16 06:15:00', '2026-11-16 10:30:00'),
  (340, 6, 606, 29, 30, '2026-11-16 06:29:00', '2026-11-16 08:20:00'),
  (341, 55, 608, 34, 6, '2026-11-15 22:44:00', '2026-11-16 08:02:00'),
  (342, 32, 611, 35, 37, '2026-11-16 09:47:00', '2026-11-16 18:24:00'),
  (343, 45, 612, 11, 17, '2026-11-17 05:41:00', '2026-11-17 07:51:00'),
  (344, 33, 615, 22, 24, '2026-11-17 14:29:00', '2026-11-17 17:15:00'),
  (345, 35, 617, 25, 26, '2026-11-17 15:20:00', '2026-11-17 19:05:00'),
  (346, 38, 621, 32, 6, '2026-11-17 04:03:00', '2026-11-17 08:02:00'),
  (347, 43, 622, 33, 6, '2026-11-17 07:42:00', '2026-11-17 18:02:00'),
  (348, 13, 622, 31, 34, '2026-11-17 14:47:00', '2026-11-17 18:02:00'),
  (349, 53, 623, 35, 36, '2026-11-17 04:21:00', '2026-11-17 07:39:00'),
  (350, 23, 624, 35, 36, '2026-11-17 12:01:00', '2026-11-17 18:24:00'),
  (351, 59, 625, 2, 4, '2026-11-18 05:50:00', '2026-11-18 07:51:00'),
  (352, 56, 625, 10, 16, '2026-11-17 21:23:00', '2026-11-18 07:51:00'),
  (353, 42, 625, 11, 14, '2026-11-17 20:52:00', '2026-11-18 07:51:00'),
  (354, 7, 627, 19, 24, '2026-11-18 05:00:00', '2026-11-18 08:15:00'),
  (355, 41, 630, 25, 26, '2026-11-18 08:36:00', '2026-11-18 19:05:00'),
  (356, 42, 631, 25, 27, '2026-11-18 08:23:00', '2026-11-18 10:30:00'),
  (357, 47, 635, 33, 34, '2026-11-18 14:05:00', '2026-11-18 18:02:00'),
  (358, 58, 639, 3, 4, '2026-11-19 17:13:00', '2026-11-19 19:21:00'),
  (359, 29, 640, 21, 23, '2026-11-19 03:43:00', '2026-11-19 08:15:00'),
  (360, 15, 641, 23, 24, '2026-11-19 10:12:00', '2026-11-19 17:15:00'),
  (361, 58, 641, 19, 24, '2026-11-19 07:07:00', '2026-11-19 17:15:00'),
  (362, 50, 642, 25, 26, '2026-11-19 02:40:00', '2026-11-19 08:45:00'),
  (363, 41, 642, 25, 26, '2026-11-19 03:29:00', '2026-11-19 08:45:00'),
  (364, 21, 647, 32, 34, '2026-11-19 05:42:00', '2026-11-19 08:02:00'),
  (365, 60, 648, 32, 33, '2026-11-19 09:05:00', '2026-11-19 18:02:00'),
  (366, 46, 650, 35, 36, '2026-11-19 07:21:00', '2026-11-19 18:24:00'),
  (367, 50, 652, 1, 9, '2026-11-20 13:56:00', '2026-11-20 19:21:00'),
  (368, 52, 652, 6, 7, '2026-11-20 11:26:00', '2026-11-20 19:21:00'),
  (369, 49, 661, 32, 34, '2026-11-20 15:33:00', '2026-11-20 18:02:00'),
  (370, 4, 662, 35, 37, '2026-11-20 05:34:00', '2026-11-20 07:39:00'),
  (371, 36, 663, 36, 37, '2026-11-20 15:59:00', '2026-11-20 18:24:00'),
  (372, 29, 665, 8, 12, '2026-11-21 17:34:00', '2026-11-21 19:21:00'),
  (373, 8, 671, 29, 30, '2026-11-21 05:26:00', '2026-11-21 08:20:00'),
  (374, 11, 671, 28, 29, '2026-11-20 23:16:00', '2026-11-21 08:20:00'),
  (375, 58, 674, 33, 6, '2026-11-21 08:54:00', '2026-11-21 18:02:00'),
  (376, 58, 677, 3, 18, '2026-11-22 02:00:00', '2026-11-22 07:51:00'),
  (377, 53, 677, 10, 13, '2026-11-22 05:11:00', '2026-11-22 07:51:00'),
  (378, 47, 678, 8, 9, '2026-11-22 12:34:00', '2026-11-22 19:21:00'),
  (379, 58, 681, 25, 26, '2026-11-22 03:54:00', '2026-11-22 08:45:00'),
  (380, 56, 682, 25, 26, '2026-11-22 15:07:00', '2026-11-22 19:05:00'),
  (381, 11, 682, 25, 26, '2026-11-22 15:30:00', '2026-11-22 19:05:00'),
  (382, 52, 685, 29, 30, '2026-11-22 11:01:00', '2026-11-22 17:30:00'),
  (383, 42, 685, 28, 30, '2026-11-22 07:54:00', '2026-11-22 17:30:00'),
  (384, 49, 686, 34, 6, '2026-11-22 03:15:00', '2026-11-22 08:02:00'),
  (385, 3, 687, 32, 6, '2026-11-22 07:44:00', '2026-11-22 18:02:00'),
  (386, 24, 688, 35, 36, '2026-11-21 21:17:00', '2026-11-22 07:39:00'),
  (387, 28, 689, 35, 36, '2026-11-22 14:41:00', '2026-11-22 18:24:00'),
  (388, 25, 690, 17, 18, '2026-11-22 21:59:00', '2026-11-23 07:51:00'),
  (389, 41, 691, 2, 4, '2026-11-23 17:05:00', '2026-11-23 19:21:00'),
  (390, 57, 691, 7, 14, '2026-11-23 08:49:00', '2026-11-23 19:21:00'),
  (391, 19, 693, 19, 21, '2026-11-23 14:30:00', '2026-11-23 17:15:00'),
  (392, 53, 694, 25, 26, '2026-11-22 22:30:00', '2026-11-23 08:45:00'),
  (393, 23, 694, 25, 26, '2026-11-23 03:54:00', '2026-11-23 08:45:00'),
  (394, 42, 694, 25, 26, '2026-11-23 05:20:00', '2026-11-23 08:45:00'),
  (395, 57, 696, 25, 27, '2026-11-23 06:52:00', '2026-11-23 10:30:00'),
  (396, 59, 699, 34, 6, '2026-11-23 04:24:00', '2026-11-23 08:02:00'),
  (397, 4, 700, 32, 33, '2026-11-23 09:16:00', '2026-11-23 18:02:00'),
  (398, 38, 701, 16, 36, '2026-11-23 02:19:00', '2026-11-23 07:39:00'),
  (399, 55, 701, 35, 37, '2026-11-23 04:45:00', '2026-11-23 07:39:00'),
  (400, 52, 704, 3, 10, '2026-11-24 09:13:00', '2026-11-24 19:21:00');

INSERT INTO `Ticket` (`idTicket`, `idPassenger`, `idTripScheduler`, `startStopId`, `endStopId`, `purchaseTime`, `expirationTime`) VALUES
  (401, 55, 704, 1, 3, '2026-11-24 09:46:00', '2026-11-24 19:21:00'),
  (402, 54, 707, 25, 26, '2026-11-23 21:30:00', '2026-11-24 08:45:00'),
  (403, 56, 712, 32, 34, '2026-11-24 05:14:00', '2026-11-24 08:02:00'),
  (404, 45, 713, 33, 34, '2026-11-24 10:36:00', '2026-11-24 18:02:00'),
  (405, 57, 714, 36, 37, '2026-11-24 01:19:00', '2026-11-24 07:39:00');

-- TapIn: 718 rows

INSERT INTO `TapIn` (`idTapIn`, `tapInTime`, `idCardNumber`, `idTicket`, `idStartStop`, `idTripScheduler`) VALUES
  (1, '2026-10-01 06:19:00', 100002, NULL, 8, 1),
  (2, '2026-10-01 06:29:00', NULL, 1, 11, 1),
  (3, '2026-10-01 06:12:00', 100039, NULL, 5, 1),
  (4, '2026-10-01 17:39:00', 100033, NULL, 4, 2),
  (5, '2026-10-01 17:54:00', 100015, NULL, 10, 2),
  (6, '2026-10-01 07:06:00', 100014, NULL, 21, 3),
  (7, '2026-10-01 07:00:00', 100033, NULL, 20, 3),
  (8, '2026-10-01 16:06:00', 100010, NULL, 22, 4),
  (9, '2026-10-01 07:07:00', 100027, NULL, 25, 5),
  (10, '2026-10-01 17:28:00', NULL, 2, 25, 6),
  (11, '2026-10-01 06:52:00', 100029, NULL, 34, 10),
  (12, '2026-10-01 06:15:00', NULL, 3, 16, 12),
  (13, '2026-10-01 16:59:00', 100010, NULL, 16, 13),
  (14, '2026-10-02 06:43:00', NULL, 4, 16, 14),
  (15, '2026-10-02 06:00:00', NULL, 5, 1, 14),
  (16, '2026-10-02 06:40:00', NULL, 6, 15, 14),
  (17, '2026-10-02 17:53:00', NULL, 7, 9, 15),
  (18, '2026-10-02 07:09:00', 100011, NULL, 25, 18),
  (19, '2026-10-02 08:28:00', NULL, 9, 25, 20),
  (20, '2026-10-02 08:28:00', NULL, 10, 25, 20),
  (21, '2026-10-02 16:46:00', NULL, 11, 33, 24),
  (22, '2026-10-02 06:23:00', NULL, 12, 35, 25),
  (23, '2026-10-03 06:32:00', NULL, 13, 12, 27),
  (24, '2026-10-03 06:05:00', NULL, 14, 3, 27),
  (25, '2026-10-03 07:07:00', 100024, NULL, 22, 29),
  (26, '2026-10-03 16:11:00', 100036, NULL, 23, 30),
  (27, '2026-10-03 17:28:00', NULL, 15, 25, 32),
  (28, '2026-10-03 08:28:00', NULL, 16, 25, 33),
  (29, '2026-10-03 08:27:00', 100038, NULL, 25, 33),
  (30, '2026-10-03 08:28:00', NULL, 17, 25, 33),
  (31, '2026-10-03 06:59:00', 100009, NULL, 29, 34),
  (32, '2026-10-03 06:45:00', 100001, NULL, 33, 36),
  (33, '2026-10-03 06:38:00', 100023, NULL, 32, 36),
  (34, '2026-10-03 16:38:00', 100045, NULL, 32, 37),
  (35, '2026-10-03 17:07:00', 100042, NULL, 35, 39),
  (36, '2026-10-04 06:09:00', NULL, 18, 4, 40),
  (37, '2026-10-04 06:44:00', 100032, NULL, 16, 40),
  (38, '2026-10-04 06:33:00', 100009, NULL, 12, 40),
  (39, '2026-10-04 17:54:00', NULL, 19, 10, 41),
  (40, '2026-10-04 06:58:00', 100037, NULL, 19, 42),
  (41, '2026-10-04 07:02:00', NULL, 20, 20, 42),
  (42, '2026-10-04 15:57:00', NULL, 21, 19, 43),
  (43, '2026-10-04 06:45:00', NULL, 22, 33, 49),
  (44, '2026-10-04 06:27:00', NULL, 23, 31, 49),
  (45, '2026-10-04 16:52:00', NULL, 24, 34, 50),
  (46, '2026-10-04 16:43:00', 100040, NULL, 33, 50),
  (47, '2026-10-05 06:12:00', 100007, NULL, 5, 53),
  (48, '2026-10-05 06:34:00', NULL, 25, 13, 53),
  (49, '2026-10-05 17:57:00', NULL, 26, 11, 54),
  (50, '2026-10-05 06:58:00', NULL, 27, 19, 55),
  (51, '2026-10-05 07:10:00', NULL, 28, 25, 57),
  (52, '2026-10-05 17:28:00', 100022, NULL, 25, 58),
  (53, '2026-10-05 17:30:00', 100024, NULL, 25, 58),
  (54, '2026-10-05 17:30:00', NULL, 29, 25, 58),
  (55, '2026-10-05 08:28:00', 100037, NULL, 25, 59),
  (56, '2026-10-05 08:29:00', 100045, NULL, 25, 59),
  (57, '2026-10-05 15:50:00', 100013, NULL, 28, 61),
  (58, '2026-10-05 06:30:00', NULL, 30, 31, 62),
  (59, '2026-10-05 16:45:00', NULL, 31, 33, 63),
  (60, '2026-10-05 16:37:00', 100028, NULL, 32, 63),
  (61, '2026-10-05 06:30:00', NULL, 32, 36, 64),
  (62, '2026-10-05 06:14:00', 100033, NULL, 16, 64),
  (63, '2026-10-05 16:58:00', NULL, 33, 16, 65),
  (64, '2026-10-05 16:58:00', 100041, NULL, 16, 65),
  (65, '2026-10-06 06:33:00', 100038, NULL, 12, 66),
  (66, '2026-10-06 06:28:00', 100030, NULL, 11, 66),
  (67, '2026-10-06 18:10:00', NULL, 34, 15, 67),
  (68, '2026-10-06 07:08:00', 100005, NULL, 25, 70),
  (69, '2026-10-06 07:07:00', NULL, 35, 25, 70),
  (70, '2026-10-06 17:27:00', 100023, NULL, 25, 71),
  (71, '2026-10-06 06:39:00', NULL, 36, 28, 73),
  (72, '2026-10-06 15:47:00', NULL, 37, 28, 74),
  (73, '2026-10-06 06:54:00', NULL, 38, 34, 75),
  (74, '2026-10-06 06:21:00', NULL, 39, 35, 77),
  (75, '2026-10-06 17:00:00', NULL, 40, 16, 78),
  (76, '2026-10-06 17:07:00', NULL, 41, 35, 78),
  (77, '2026-10-07 06:02:00', NULL, 42, 2, 79),
  (78, '2026-10-07 06:17:00', NULL, 43, 7, 79),
  (79, '2026-10-07 06:28:00', 100025, NULL, 11, 79),
  (80, '2026-10-07 18:00:00', NULL, 44, 11, 80),
  (81, '2026-10-07 18:00:00', 100022, NULL, 11, 80),
  (82, '2026-10-07 17:56:00', NULL, 45, 10, 80),
  (83, '2026-10-07 16:05:00', NULL, 46, 21, 82),
  (84, '2026-10-07 16:09:00', NULL, 47, 22, 82),
  (85, '2026-10-07 07:07:00', 100029, NULL, 25, 83),
  (86, '2026-10-07 07:07:00', NULL, 48, 25, 83),
  (87, '2026-10-07 17:30:00', 100020, NULL, 25, 84),
  (88, '2026-10-07 08:27:00', NULL, 49, 25, 85),
  (89, '2026-10-07 06:28:00', 100005, NULL, 31, 88),
  (90, '2026-10-07 06:43:00', 100030, NULL, 33, 88),
  (91, '2026-10-07 06:21:00', 100027, NULL, 35, 90),
  (92, '2026-10-07 06:12:00', 100003, NULL, 16, 90),
  (93, '2026-10-07 16:57:00', NULL, 50, 16, 91),
  (94, '2026-10-08 17:55:00', NULL, 51, 10, 93),
  (95, '2026-10-08 17:30:00', 100038, NULL, 1, 93),
  (96, '2026-10-08 07:08:00', NULL, 52, 25, 96),
  (97, '2026-10-08 17:27:00', NULL, 53, 25, 97),
  (98, '2026-10-08 08:30:00', NULL, 54, 25, 98),
  (99, '2026-10-08 07:00:00', NULL, 55, 29, 99),
  (100, '2026-10-08 16:10:00', 100038, NULL, 29, 100),
  (101, '2026-10-08 06:38:00', NULL, 56, 32, 101),
  (102, '2026-10-08 06:30:00', 100019, NULL, 31, 101),
  (103, '2026-10-08 17:07:00', 100023, NULL, 35, 104),
  (104, '2026-10-09 06:18:00', NULL, 57, 8, 105),
  (105, '2026-10-09 18:15:00', 100038, NULL, 16, 106),
  (106, '2026-10-09 17:56:00', 100014, NULL, 10, 106),
  (107, '2026-10-09 17:40:00', NULL, 58, 5, 106),
  (108, '2026-10-09 17:45:00', 100014, NULL, 6, 106),
  (109, '2026-10-09 15:47:00', NULL, 59, 28, 113),
  (110, '2026-10-09 06:54:00', 100014, NULL, 34, 114),
  (111, '2026-10-09 16:27:00', NULL, 60, 31, 115),
  (112, '2026-10-09 16:44:00', 100022, NULL, 33, 115),
  (113, '2026-10-09 06:21:00', 100027, NULL, 35, 116),
  (114, '2026-10-09 17:16:00', NULL, 61, 36, 117),
  (115, '2026-10-10 07:08:00', 100005, NULL, 25, 122),
  (116, '2026-10-10 07:09:00', 100040, NULL, 25, 122),
  (117, '2026-10-10 17:29:00', NULL, 63, 25, 123),
  (118, '2026-10-10 17:07:00', NULL, 64, 35, 130),
  (119, '2026-10-10 17:14:00', NULL, 65, 36, 130),
  (120, '2026-10-11 06:40:00', 100014, NULL, 15, 131),
  (121, '2026-10-11 17:59:00', 100001, NULL, 11, 132),
  (122, '2026-10-11 15:57:00', 100021, NULL, 19, 134),
  (123, '2026-10-11 16:09:00', 100003, NULL, 23, 134),
  (124, '2026-10-11 07:08:00', 100039, NULL, 25, 135),
  (125, '2026-10-11 08:27:00', NULL, 67, 25, 137),
  (126, '2026-10-11 15:49:00', 100011, NULL, 28, 139),
  (127, '2026-10-11 06:35:00', NULL, 68, 32, 140),
  (128, '2026-10-11 16:37:00', NULL, 69, 32, 141),
  (129, '2026-10-11 16:53:00', 100018, NULL, 34, 141),
  (130, '2026-10-11 06:12:00', NULL, 70, 16, 142),
  (131, '2026-10-12 17:48:00', NULL, 71, 8, 145),
  (132, '2026-10-12 18:02:00', 100043, NULL, 12, 145),
  (133, '2026-10-12 16:00:00', 100015, NULL, 20, 147),
  (134, '2026-10-12 07:10:00', 100025, NULL, 25, 148),
  (135, '2026-10-12 07:07:00', NULL, 72, 25, 148),
  (136, '2026-10-12 07:07:00', 100027, NULL, 25, 148),
  (137, '2026-10-12 17:30:00', 100031, NULL, 25, 149),
  (138, '2026-10-12 15:47:00', NULL, 73, 28, 152),
  (139, '2026-10-12 06:53:00', 100010, NULL, 34, 153),
  (140, '2026-10-12 06:44:00', NULL, 74, 33, 153),
  (141, '2026-10-12 16:45:00', 100014, NULL, 33, 154),
  (142, '2026-10-12 17:07:00', 100039, NULL, 35, 156),
  (143, '2026-10-13 06:08:00', 100038, NULL, 4, 157),
  (144, '2026-10-13 17:30:00', NULL, 75, 2, 158),
  (145, '2026-10-13 07:03:00', 100036, NULL, 20, 159),
  (146, '2026-10-13 07:09:00', 100027, NULL, 23, 159),
  (147, '2026-10-13 07:09:00', 100002, NULL, 25, 161),
  (148, '2026-10-13 07:10:00', NULL, 76, 25, 161),
  (149, '2026-10-13 08:28:00', NULL, 77, 25, 163),
  (150, '2026-10-13 06:59:00', NULL, 78, 29, 164),
  (151, '2026-10-13 16:10:00', 100014, NULL, 29, 165),
  (152, '2026-10-13 06:30:00', NULL, 79, 31, 166),
  (153, '2026-10-14 06:37:00', NULL, 80, 14, 170),
  (154, '2026-10-14 06:19:00', NULL, 81, 8, 170),
  (155, '2026-10-14 06:16:00', NULL, 82, 7, 170),
  (156, '2026-10-14 17:27:00', NULL, 83, 1, 171),
  (157, '2026-10-14 17:30:00', 100009, NULL, 2, 171),
  (158, '2026-10-14 18:15:00', NULL, 84, 17, 171),
  (159, '2026-10-14 07:00:00', NULL, 85, 20, 172),
  (160, '2026-10-14 07:03:00', 100006, NULL, 20, 172),
  (161, '2026-10-14 16:00:00', 100045, NULL, 20, 173),
  (162, '2026-10-14 07:10:00', 100032, NULL, 25, 174),
  (163, '2026-10-14 07:10:00', NULL, 86, 25, 174),
  (164, '2026-10-14 17:30:00', NULL, 87, 25, 175),
  (165, '2026-10-14 17:29:00', NULL, 88, 25, 175),
  (166, '2026-10-14 08:30:00', 100016, NULL, 25, 176),
  (167, '2026-10-14 16:37:00', NULL, 89, 32, 180),
  (168, '2026-10-14 17:14:00', 100031, NULL, 36, 182),
  (169, '2026-10-14 16:57:00', NULL, 90, 16, 182),
  (170, '2026-10-15 06:12:00', NULL, 91, 5, 183),
  (171, '2026-10-15 06:24:00', NULL, 92, 9, 183),
  (172, '2026-10-15 06:08:00', NULL, 93, 4, 183),
  (173, '2026-10-15 18:03:00', 100039, NULL, 12, 184),
  (174, '2026-10-15 07:10:00', NULL, 94, 25, 187),
  (175, '2026-10-15 17:28:00', NULL, 95, 25, 188),
  (176, '2026-10-15 08:28:00', NULL, 96, 25, 189),
  (177, '2026-10-15 16:10:00', NULL, 97, 29, 191),
  (178, '2026-10-15 06:36:00', NULL, 98, 32, 192),
  (179, '2026-10-15 16:51:00', 100004, NULL, 34, 193),
  (180, '2026-10-15 06:23:00', NULL, 99, 35, 194),
  (181, '2026-10-15 17:06:00', NULL, 100, 35, 195),
  (182, '2026-10-16 06:46:00', 100023, NULL, 17, 196),
  (183, '2026-10-16 06:36:00', 100022, NULL, 14, 196),
  (184, '2026-10-16 17:35:00', 100045, NULL, 3, 197),
  (185, '2026-10-16 07:07:00', 100020, NULL, 22, 198),
  (186, '2026-10-16 07:03:00', 100041, NULL, 21, 198),
  (187, '2026-10-16 16:10:00', NULL, 102, 23, 199),
  (188, '2026-10-16 07:07:00', NULL, 103, 25, 200),
  (189, '2026-10-16 07:07:00', NULL, 104, 25, 200),
  (190, '2026-10-16 17:27:00', NULL, 105, 25, 201),
  (191, '2026-10-16 08:28:00', 100001, NULL, 25, 202),
  (192, '2026-10-16 07:00:00', 100001, NULL, 29, 203),
  (193, '2026-10-16 06:58:00', NULL, 106, 29, 203),
  (194, '2026-10-16 06:54:00', NULL, 107, 34, 205),
  (195, '2026-10-16 06:38:00', NULL, 108, 32, 205),
  (196, '2026-10-16 16:44:00', NULL, 109, 33, 206),
  (197, '2026-10-16 17:08:00', NULL, 110, 35, 208),
  (198, '2026-10-16 17:05:00', NULL, 111, 35, 208),
  (199, '2026-10-17 06:24:00', 100006, NULL, 10, 209),
  (200, '2026-10-17 18:12:00', 100043, NULL, 15, 210),
  (201, '2026-10-17 16:06:00', NULL, 112, 21, 212),
  (202, '2026-10-17 07:08:00', 100011, NULL, 25, 213),
  (203, '2026-10-17 17:27:00', NULL, 113, 25, 214),
  (204, '2026-10-17 08:28:00', NULL, 114, 25, 215),
  (205, '2026-10-17 06:53:00', 100024, NULL, 34, 218),
  (206, '2026-10-17 16:54:00', NULL, 115, 34, 219),
  (207, '2026-10-17 06:12:00', 100018, NULL, 16, 220),
  (208, '2026-10-17 06:31:00', 100037, NULL, 36, 220),
  (209, '2026-10-17 16:58:00', NULL, 116, 16, 221),
  (210, '2026-10-17 17:16:00', 100030, NULL, 36, 221),
  (211, '2026-10-18 06:27:00', NULL, 117, 10, 222),
  (212, '2026-10-18 06:12:00', NULL, 118, 5, 222),
  (213, '2026-10-18 06:33:00', NULL, 119, 13, 222),
  (214, '2026-10-18 06:59:00', NULL, 121, 19, 224),
  (215, '2026-10-18 16:09:00', NULL, 122, 22, 225),
  (216, '2026-10-18 07:07:00', 100031, NULL, 25, 226),
  (217, '2026-10-18 07:10:00', 100033, NULL, 25, 226),
  (218, '2026-10-18 17:27:00', NULL, 123, 25, 227),
  (219, '2026-10-18 06:57:00', NULL, 124, 29, 229),
  (220, '2026-10-19 17:51:00', 100014, NULL, 8, 236),
  (221, '2026-10-19 07:03:00', 100045, NULL, 20, 237),
  (222, '2026-10-19 16:04:00', 100018, NULL, 21, 238),
  (223, '2026-10-19 07:10:00', NULL, 125, 25, 239),
  (224, '2026-10-19 07:10:00', 100015, NULL, 25, 239),
  (225, '2026-10-19 17:30:00', NULL, 126, 25, 240),
  (226, '2026-10-19 08:29:00', 100024, NULL, 25, 241),
  (227, '2026-10-19 16:09:00', NULL, 127, 29, 243),
  (228, '2026-10-19 15:47:00', NULL, 128, 28, 243),
  (229, '2026-10-19 06:46:00', NULL, 129, 33, 244),
  (230, '2026-10-19 06:37:00', NULL, 130, 32, 244),
  (231, '2026-10-19 16:35:00', NULL, 131, 32, 245),
  (232, '2026-10-19 06:12:00', 100016, NULL, 16, 246),
  (233, '2026-10-20 05:59:00', 100034, NULL, 1, 248),
  (234, '2026-10-20 06:06:00', NULL, 132, 3, 248),
  (235, '2026-10-20 06:04:00', NULL, 133, 3, 248),
  (236, '2026-10-20 17:35:00', NULL, 134, 3, 249),
  (237, '2026-10-20 18:15:00', NULL, 135, 16, 249),
  (238, '2026-10-20 17:57:00', 100036, NULL, 10, 249),
  (239, '2026-10-20 16:00:00', 100003, NULL, 20, 251),
  (240, '2026-10-20 07:10:00', NULL, 136, 25, 252),
  (241, '2026-10-20 17:28:00', 100040, NULL, 25, 253),
  (242, '2026-10-20 08:29:00', 100019, NULL, 25, 254),
  (243, '2026-10-20 08:29:00', 100006, NULL, 25, 254),
  (244, '2026-10-20 16:10:00', 100022, NULL, 29, 256),
  (245, '2026-10-20 06:53:00', NULL, 137, 34, 257),
  (246, '2026-10-20 16:28:00', 100039, NULL, 31, 258),
  (247, '2026-10-20 16:28:00', 100020, NULL, 31, 258),
  (248, '2026-10-20 06:31:00', NULL, 138, 36, 259),
  (249, '2026-10-20 06:20:00', 100041, NULL, 35, 259),
  (250, '2026-10-21 06:13:00', 100001, NULL, 6, 261),
  (251, '2026-10-21 06:27:00', NULL, 139, 11, 261),
  (252, '2026-10-21 06:00:00', 100010, NULL, 2, 261),
  (253, '2026-10-21 17:29:00', 100021, NULL, 1, 262),
  (254, '2026-10-21 17:37:00', NULL, 140, 4, 262),
  (255, '2026-10-21 15:58:00', NULL, 141, 19, 264),
  (256, '2026-10-21 07:08:00', NULL, 142, 25, 265),
  (257, '2026-10-21 07:10:00', 100013, NULL, 25, 265),
  (258, '2026-10-21 07:09:00', NULL, 143, 25, 265),
  (259, '2026-10-21 17:28:00', NULL, 144, 25, 266),
  (260, '2026-10-21 08:30:00', NULL, 145, 25, 267),
  (261, '2026-10-21 08:29:00', NULL, 146, 25, 267),
  (262, '2026-10-21 15:48:00', NULL, 147, 28, 269),
  (263, '2026-10-21 06:51:00', NULL, 148, 34, 270),
  (264, '2026-10-21 16:54:00', 100029, NULL, 34, 271),
  (265, '2026-10-21 17:08:00', NULL, 149, 35, 273),
  (266, '2026-10-22 05:57:00', NULL, 150, 1, 274),
  (267, '2026-10-22 17:33:00', NULL, 151, 2, 275),
  (268, '2026-10-22 06:58:00', 100045, NULL, 19, 276),
  (269, '2026-10-22 07:09:00', NULL, 152, 25, 278),
  (270, '2026-10-22 07:10:00', NULL, 153, 25, 278),
  (271, '2026-10-22 07:10:00', NULL, 154, 25, 278),
  (272, '2026-10-22 07:07:00', NULL, 155, 25, 278),
  (273, '2026-10-22 17:27:00', 100031, NULL, 25, 279),
  (274, '2026-10-22 08:30:00', NULL, 156, 25, 280),
  (275, '2026-10-22 08:30:00', 100025, NULL, 25, 280),
  (276, '2026-10-22 08:29:00', 100010, NULL, 25, 280),
  (277, '2026-10-22 06:59:00', NULL, 157, 29, 281),
  (278, '2026-10-22 06:57:00', 100015, NULL, 29, 281),
  (279, '2026-10-22 07:00:00', NULL, 158, 29, 281),
  (280, '2026-10-22 16:54:00', NULL, 159, 34, 284),
  (281, '2026-10-22 06:20:00', NULL, 160, 35, 285),
  (282, '2026-10-23 06:39:00', 100020, NULL, 14, 287),
  (283, '2026-10-23 06:42:00', NULL, 161, 15, 287),
  (284, '2026-10-23 06:45:00', NULL, 162, 17, 287),
  (285, '2026-10-23 17:56:00', 100043, NULL, 10, 288),
  (286, '2026-10-23 17:51:00', 100022, NULL, 8, 288),
  (287, '2026-10-23 18:16:00', NULL, 163, 17, 288),
  (288, '2026-10-23 17:53:00', 100034, NULL, 9, 288),
  (289, '2026-10-23 18:12:00', NULL, 164, 15, 288),
  (290, '2026-10-23 07:12:00', NULL, 165, 23, 289),
  (291, '2026-10-23 17:28:00', 100010, NULL, 25, 292),
  (292, '2026-10-23 06:37:00', 100010, NULL, 32, 296),
  (293, '2026-10-23 06:28:00', 100004, NULL, 31, 296),
  (294, '2026-10-23 06:31:00', NULL, 166, 36, 298),
  (295, '2026-10-24 06:01:00', NULL, 167, 2, 300),
  (296, '2026-10-24 18:10:00', 100007, NULL, 15, 301),
  (297, '2026-10-24 18:03:00', NULL, 169, 13, 301),
  (298, '2026-10-24 07:06:00', NULL, 170, 22, 302),
  (299, '2026-10-24 07:08:00', 100021, NULL, 25, 304),
  (300, '2026-10-24 07:09:00', 100010, NULL, 25, 304),
  (301, '2026-10-24 07:08:00', NULL, 171, 25, 304),
  (302, '2026-10-24 07:07:00', NULL, 172, 25, 304),
  (303, '2026-10-24 17:29:00', 100002, NULL, 25, 305),
  (304, '2026-10-24 17:28:00', 100007, NULL, 25, 305),
  (305, '2026-10-24 06:40:00', NULL, 173, 28, 307),
  (306, '2026-10-24 16:09:00', 100003, NULL, 29, 308),
  (307, '2026-10-25 06:11:00', NULL, 174, 5, 313),
  (308, '2026-10-25 17:31:00', NULL, 175, 2, 314),
  (309, '2026-10-25 17:53:00', 100010, NULL, 9, 314),
  (310, '2026-10-25 17:47:00', NULL, 176, 7, 314),
  (311, '2026-10-25 07:09:00', 100045, NULL, 22, 315),
  (312, '2026-10-25 07:02:00', NULL, 177, 20, 315),
  (313, '2026-10-25 07:07:00', 100032, NULL, 25, 317),
  (314, '2026-10-25 07:08:00', NULL, 178, 25, 317),
  (315, '2026-10-25 17:30:00', 100042, NULL, 25, 318),
  (316, '2026-10-25 17:30:00', 100001, NULL, 25, 318),
  (317, '2026-10-25 15:49:00', 100002, NULL, 28, 321),
  (318, '2026-10-25 06:52:00', 100030, NULL, 34, 322),
  (319, '2026-10-25 16:59:00', 100040, NULL, 16, 325),
  (320, '2026-10-26 06:24:00', NULL, 179, 9, 326),
  (321, '2026-10-26 06:45:00', NULL, 180, 17, 326),
  (322, '2026-10-26 17:54:00', 100041, NULL, 9, 327),
  (323, '2026-10-26 18:12:00', NULL, 181, 15, 327),
  (324, '2026-10-26 06:59:00', NULL, 182, 19, 328),
  (325, '2026-10-26 16:06:00', NULL, 183, 22, 329),
  (326, '2026-10-26 15:58:00', 100038, NULL, 19, 329),
  (327, '2026-10-26 07:08:00', NULL, 184, 25, 330),
  (328, '2026-10-26 07:07:00', 100023, NULL, 25, 330),
  (329, '2026-10-26 08:29:00', 100021, NULL, 25, 332),
  (330, '2026-10-26 07:00:00', 100009, NULL, 29, 333),
  (331, '2026-10-26 16:10:00', NULL, 185, 29, 334),
  (332, '2026-10-26 06:54:00', NULL, 186, 34, 335),
  (333, '2026-10-26 06:38:00', NULL, 187, 32, 335),
  (334, '2026-10-26 06:46:00', 100038, NULL, 33, 335),
  (335, '2026-10-26 16:38:00', NULL, 188, 32, 336),
  (336, '2026-10-26 16:45:00', 100039, NULL, 33, 336),
  (337, '2026-10-26 16:54:00', 100028, NULL, 34, 336),
  (338, '2026-10-27 07:06:00', NULL, 189, 22, 341),
  (339, '2026-10-27 15:59:00', NULL, 190, 19, 342),
  (340, '2026-10-27 07:09:00', 100003, NULL, 25, 343),
  (341, '2026-10-27 17:27:00', NULL, 191, 25, 344),
  (342, '2026-10-27 17:28:00', 100011, NULL, 25, 344),
  (343, '2026-10-27 15:49:00', 100010, NULL, 28, 347),
  (344, '2026-10-27 16:30:00', NULL, 192, 31, 349),
  (345, '2026-10-27 06:23:00', NULL, 193, 35, 350),
  (346, '2026-10-27 17:08:00', NULL, 194, 35, 351),
  (347, '2026-10-27 16:57:00', 100028, NULL, 16, 351),
  (348, '2026-10-28 05:58:00', 100031, NULL, 1, 352),
  (349, '2026-10-28 06:19:00', NULL, 195, 8, 352),
  (350, '2026-10-28 18:02:00', NULL, 196, 12, 353),
  (351, '2026-10-28 17:29:00', 100029, NULL, 1, 353),
  (352, '2026-10-28 07:02:00', 100015, NULL, 20, 354),
  (353, '2026-10-28 06:57:00', NULL, 197, 19, 354),
  (354, '2026-10-28 07:10:00', 100037, NULL, 23, 354),
  (355, '2026-10-28 16:02:00', NULL, 198, 20, 355),
  (356, '2026-10-28 07:07:00', 100037, NULL, 25, 356),
  (357, '2026-10-28 07:07:00', NULL, 199, 25, 356),
  (358, '2026-10-28 17:30:00', 100022, NULL, 25, 357),
  (359, '2026-10-28 17:28:00', 100021, NULL, 25, 357),
  (360, '2026-10-28 08:30:00', NULL, 200, 25, 358),
  (361, '2026-10-28 06:38:00', NULL, 201, 28, 359),
  (362, '2026-10-28 06:37:00', 100042, NULL, 28, 359),
  (363, '2026-10-28 16:10:00', NULL, 202, 29, 360),
  (364, '2026-10-28 06:28:00', NULL, 203, 31, 361),
  (365, '2026-10-28 06:37:00', NULL, 204, 32, 361),
  (366, '2026-10-28 16:36:00', NULL, 205, 32, 362),
  (367, '2026-10-28 16:59:00', NULL, 206, 16, 364),
  (368, '2026-10-29 06:09:00', NULL, 207, 5, 365),
  (369, '2026-10-29 06:06:00', 100045, NULL, 4, 365),
  (370, '2026-10-29 17:33:00', NULL, 208, 2, 366),
  (371, '2026-10-29 17:28:00', NULL, 209, 1, 366),
  (372, '2026-10-29 16:06:00', NULL, 210, 22, 368),
  (373, '2026-10-29 17:28:00', 100021, NULL, 25, 370),
  (374, '2026-10-29 08:28:00', 100002, NULL, 25, 371),
  (375, '2026-10-29 07:00:00', NULL, 211, 29, 372),
  (376, '2026-10-29 06:51:00', 100015, NULL, 34, 374),
  (377, '2026-10-29 06:21:00', NULL, 213, 35, 376),
  (378, '2026-10-29 06:30:00', 100030, NULL, 36, 376),
  (379, '2026-10-29 17:00:00', NULL, 214, 16, 377),
  (380, '2026-10-29 17:08:00', NULL, 215, 35, 377),
  (381, '2026-10-30 06:04:00', NULL, 216, 3, 378),
  (382, '2026-10-30 18:17:00', NULL, 217, 17, 379),
  (383, '2026-10-30 17:54:00', NULL, 218, 9, 379),
  (384, '2026-10-30 17:52:00', 100041, NULL, 9, 379),
  (385, '2026-10-30 17:28:00', NULL, 219, 1, 379),
  (386, '2026-10-30 07:06:00', NULL, 220, 21, 380),
  (387, '2026-10-30 07:07:00', 100032, NULL, 25, 382),
  (388, '2026-10-30 07:08:00', 100020, NULL, 25, 382),
  (389, '2026-10-30 17:27:00', 100010, NULL, 25, 383),
  (390, '2026-10-30 08:28:00', 100042, NULL, 25, 384),
  (391, '2026-10-30 16:08:00', NULL, 221, 29, 386),
  (392, '2026-10-30 16:08:00', NULL, 222, 29, 386),
  (393, '2026-10-30 16:35:00', NULL, 223, 32, 388),
  (394, '2026-10-30 06:15:00', 100042, NULL, 16, 389),
  (395, '2026-10-30 17:15:00', 100020, NULL, 36, 390),
  (396, '2026-10-30 17:14:00', 100030, NULL, 36, 390),
  (397, '2026-10-30 16:58:00', 100032, NULL, 16, 390),
  (398, '2026-10-31 06:03:00', NULL, 224, 3, 391),
  (399, '2026-10-31 17:30:00', 100040, NULL, 2, 392),
  (400, '2026-10-31 18:16:00', NULL, 225, 17, 392);

INSERT INTO `TapIn` (`idTapIn`, `tapInTime`, `idCardNumber`, `idTicket`, `idStartStop`, `idTripScheduler`) VALUES
  (401, '2026-10-31 18:15:00', 100002, NULL, 16, 392),
  (402, '2026-10-31 06:59:00', 100019, NULL, 19, 393),
  (403, '2026-10-31 08:30:00', NULL, 226, 25, 397),
  (404, '2026-10-31 16:52:00', 100005, NULL, 34, 401),
  (405, '2026-10-31 17:13:00', NULL, 227, 36, 403),
  (406, '2026-11-01 07:10:00', NULL, 228, 23, 406),
  (407, '2026-11-01 07:08:00', 100009, NULL, 25, 408),
  (408, '2026-11-01 17:27:00', NULL, 229, 25, 409),
  (409, '2026-11-01 08:29:00', NULL, 230, 25, 410),
  (410, '2026-11-01 06:37:00', 100022, NULL, 32, 413),
  (411, '2026-11-01 17:05:00', 100029, NULL, 35, 416),
  (412, '2026-11-02 06:12:00', 100029, NULL, 6, 417),
  (413, '2026-11-02 06:48:00', 100038, NULL, 17, 417),
  (414, '2026-11-02 06:42:00', NULL, 232, 16, 417),
  (415, '2026-11-02 06:16:00', 100036, NULL, 7, 417),
  (416, '2026-11-02 17:51:00', 100031, NULL, 9, 418),
  (417, '2026-11-02 18:15:00', NULL, 233, 17, 418),
  (418, '2026-11-02 07:01:00', NULL, 234, 20, 419),
  (419, '2026-11-02 16:00:00', 100019, NULL, 19, 420),
  (420, '2026-11-02 16:05:00', NULL, 235, 21, 420),
  (421, '2026-11-02 07:07:00', 100041, NULL, 25, 421),
  (422, '2026-11-02 07:07:00', NULL, 236, 25, 421),
  (423, '2026-11-02 17:30:00', NULL, 237, 25, 422),
  (424, '2026-11-02 17:27:00', NULL, 238, 25, 422),
  (425, '2026-11-02 08:29:00', NULL, 239, 25, 423),
  (426, '2026-11-02 06:59:00', NULL, 240, 29, 424),
  (427, '2026-11-02 06:53:00', NULL, 241, 34, 426),
  (428, '2026-11-02 06:45:00', 100039, NULL, 33, 426),
  (429, '2026-11-02 16:51:00', NULL, 242, 34, 427),
  (430, '2026-11-02 16:59:00', NULL, 243, 16, 429),
  (431, '2026-11-02 17:08:00', 100029, NULL, 35, 429),
  (432, '2026-11-02 17:07:00', 100023, NULL, 35, 429),
  (433, '2026-11-03 16:02:00', 100015, NULL, 20, 433),
  (434, '2026-11-03 17:30:00', 100012, NULL, 25, 435),
  (435, '2026-11-03 06:52:00', NULL, 245, 34, 439),
  (436, '2026-11-03 16:43:00', 100037, NULL, 33, 440),
  (437, '2026-11-03 17:14:00', 100024, NULL, 36, 442),
  (438, '2026-11-04 06:06:00', 100040, NULL, 4, 443),
  (439, '2026-11-04 17:33:00', NULL, 246, 2, 444),
  (440, '2026-11-04 17:40:00', NULL, 247, 5, 444),
  (441, '2026-11-04 17:45:00', 100018, NULL, 6, 444),
  (442, '2026-11-04 07:02:00', NULL, 248, 20, 445),
  (443, '2026-11-04 07:00:00', 100010, NULL, 20, 445),
  (444, '2026-11-04 07:01:00', NULL, 249, 20, 445),
  (445, '2026-11-04 07:06:00', NULL, 250, 22, 445),
  (446, '2026-11-04 16:00:00', NULL, 251, 20, 446),
  (447, '2026-11-04 07:09:00', 100021, NULL, 25, 447),
  (448, '2026-11-04 17:27:00', 100022, NULL, 25, 448),
  (449, '2026-11-04 08:29:00', 100033, NULL, 25, 449),
  (450, '2026-11-04 08:27:00', NULL, 252, 25, 449),
  (451, '2026-11-04 08:27:00', 100014, NULL, 25, 449),
  (452, '2026-11-04 06:30:00', 100011, NULL, 31, 452),
  (453, '2026-11-04 16:36:00', NULL, 253, 32, 453),
  (454, '2026-11-04 16:36:00', 100028, NULL, 32, 453),
  (455, '2026-11-04 06:29:00', NULL, 254, 36, 454),
  (456, '2026-11-05 06:33:00', NULL, 255, 12, 456),
  (457, '2026-11-05 06:07:00', NULL, 256, 4, 456),
  (458, '2026-11-05 06:36:00', NULL, 257, 13, 456),
  (459, '2026-11-05 06:18:00', NULL, 258, 8, 456),
  (460, '2026-11-05 18:08:00', NULL, 259, 14, 457),
  (461, '2026-11-05 18:17:00', NULL, 260, 17, 457),
  (462, '2026-11-05 07:00:00', 100001, NULL, 19, 458),
  (463, '2026-11-05 07:07:00', 100014, NULL, 25, 460),
  (464, '2026-11-05 07:07:00', NULL, 261, 25, 460),
  (465, '2026-11-05 08:30:00', NULL, 262, 25, 462),
  (466, '2026-11-05 08:30:00', NULL, 263, 25, 462),
  (467, '2026-11-05 16:10:00', 100034, NULL, 29, 464),
  (468, '2026-11-05 06:27:00', 100018, NULL, 31, 465),
  (469, '2026-11-05 06:45:00', NULL, 264, 33, 465),
  (470, '2026-11-05 06:12:00', 100014, NULL, 16, 467),
  (471, '2026-11-06 06:28:00', 100006, NULL, 11, 469),
  (472, '2026-11-06 18:06:00', 100024, NULL, 14, 470),
  (473, '2026-11-06 17:40:00', 100029, NULL, 5, 470),
  (474, '2026-11-06 18:13:00', NULL, 265, 16, 470),
  (475, '2026-11-06 16:03:00', 100031, NULL, 20, 472),
  (476, '2026-11-06 16:08:00', NULL, 266, 22, 472),
  (477, '2026-11-06 07:08:00', NULL, 267, 25, 473),
  (478, '2026-11-06 17:28:00', 100011, NULL, 25, 474),
  (479, '2026-11-06 17:30:00', 100021, NULL, 25, 474),
  (480, '2026-11-06 17:29:00', 100006, NULL, 25, 474),
  (481, '2026-11-06 17:00:00', 100036, NULL, 16, 481),
  (482, '2026-11-07 06:03:00', NULL, 268, 2, 482),
  (483, '2026-11-07 06:31:00', 100001, NULL, 12, 482),
  (484, '2026-11-07 17:39:00', NULL, 269, 4, 483),
  (485, '2026-11-07 17:39:00', NULL, 270, 5, 483),
  (486, '2026-11-07 15:58:00', NULL, 271, 19, 485),
  (487, '2026-11-07 07:08:00', 100012, NULL, 25, 486),
  (488, '2026-11-07 07:07:00', NULL, 272, 25, 486),
  (489, '2026-11-07 06:37:00', 100018, NULL, 32, 491),
  (490, '2026-11-07 06:37:00', 100006, NULL, 32, 491),
  (491, '2026-11-07 16:54:00', 100011, NULL, 34, 492),
  (492, '2026-11-07 06:29:00', NULL, 274, 36, 493),
  (493, '2026-11-07 17:05:00', NULL, 275, 35, 494),
  (494, '2026-11-08 05:57:00', NULL, 276, 1, 495),
  (495, '2026-11-08 17:29:00', NULL, 277, 25, 500),
  (496, '2026-11-08 16:51:00', 100012, NULL, 34, 505),
  (497, '2026-11-08 16:57:00', 100005, NULL, 16, 507),
  (498, '2026-11-09 06:28:00', NULL, 278, 11, 508),
  (499, '2026-11-09 06:22:00', NULL, 279, 9, 508),
  (500, '2026-11-09 18:10:00', NULL, 280, 15, 509),
  (501, '2026-11-09 17:54:00', NULL, 281, 9, 509),
  (502, '2026-11-09 18:09:00', NULL, 282, 14, 509),
  (503, '2026-11-09 16:11:00', NULL, 283, 23, 511),
  (504, '2026-11-09 07:08:00', 100034, NULL, 25, 512),
  (505, '2026-11-09 07:08:00', NULL, 284, 25, 512),
  (506, '2026-11-09 07:07:00', 100032, NULL, 25, 512),
  (507, '2026-11-09 17:30:00', NULL, 285, 25, 513),
  (508, '2026-11-09 17:29:00', NULL, 286, 25, 513),
  (509, '2026-11-09 08:29:00', 100034, NULL, 25, 514),
  (510, '2026-11-09 06:57:00', 100019, NULL, 29, 515),
  (511, '2026-11-09 06:38:00', 100043, NULL, 28, 515),
  (512, '2026-11-09 06:39:00', NULL, 287, 28, 515),
  (513, '2026-11-09 16:45:00', NULL, 288, 33, 518),
  (514, '2026-11-09 16:46:00', NULL, 289, 33, 518),
  (515, '2026-11-09 16:46:00', NULL, 290, 33, 518),
  (516, '2026-11-09 06:30:00', NULL, 291, 36, 519),
  (517, '2026-11-10 06:46:00', 100042, NULL, 17, 521),
  (518, '2026-11-10 06:40:00', 100030, NULL, 15, 521),
  (519, '2026-11-10 06:32:00', NULL, 292, 12, 521),
  (520, '2026-11-10 18:15:00', 100015, NULL, 16, 522),
  (521, '2026-11-10 07:11:00', 100029, NULL, 23, 523),
  (522, '2026-11-10 15:59:00', NULL, 293, 19, 524),
  (523, '2026-11-10 06:39:00', NULL, 294, 28, 528),
  (524, '2026-11-10 15:50:00', 100031, NULL, 28, 529),
  (525, '2026-11-10 06:35:00', NULL, 295, 32, 530),
  (526, '2026-11-10 06:51:00', 100007, NULL, 34, 530),
  (527, '2026-11-10 06:14:00', NULL, 296, 16, 532),
  (528, '2026-11-10 06:14:00', 100003, NULL, 16, 532),
  (529, '2026-11-10 16:57:00', NULL, 297, 16, 533),
  (530, '2026-11-11 06:23:00', 100025, NULL, 9, 534),
  (531, '2026-11-11 06:18:00', 100043, NULL, 7, 534),
  (532, '2026-11-11 06:13:00', NULL, 298, 6, 534),
  (533, '2026-11-11 17:40:00', NULL, 299, 5, 535),
  (534, '2026-11-11 18:14:00', 100007, NULL, 16, 535),
  (535, '2026-11-11 17:36:00', NULL, 300, 4, 535),
  (536, '2026-11-11 07:09:00', 100001, NULL, 25, 538),
  (537, '2026-11-11 07:10:00', 100011, NULL, 25, 538),
  (538, '2026-11-11 17:30:00', 100010, NULL, 25, 539),
  (539, '2026-11-11 17:30:00', NULL, 301, 25, 539),
  (540, '2026-11-11 17:29:00', 100010, NULL, 25, 539),
  (541, '2026-11-11 08:30:00', 100016, NULL, 25, 540),
  (542, '2026-11-11 15:50:00', NULL, 302, 28, 542),
  (543, '2026-11-11 06:43:00', 100030, NULL, 33, 543),
  (544, '2026-11-11 06:37:00', NULL, 303, 32, 543),
  (545, '2026-11-11 16:30:00', NULL, 304, 31, 544),
  (546, '2026-11-11 16:30:00', NULL, 305, 31, 544),
  (547, '2026-11-11 16:44:00', 100028, NULL, 33, 544),
  (548, '2026-11-11 06:23:00', NULL, 307, 35, 545),
  (549, '2026-11-11 06:31:00', NULL, 308, 36, 545),
  (550, '2026-11-12 06:17:00', 100040, NULL, 7, 547),
  (551, '2026-11-12 06:24:00', 100003, NULL, 10, 547),
  (552, '2026-11-12 06:37:00', NULL, 309, 14, 547),
  (553, '2026-11-12 18:01:00', NULL, 310, 12, 548),
  (554, '2026-11-12 17:36:00', 100034, NULL, 3, 548),
  (555, '2026-11-12 17:52:00', 100018, NULL, 9, 548),
  (556, '2026-11-12 07:00:00', NULL, 311, 20, 549),
  (557, '2026-11-12 16:09:00', NULL, 312, 23, 550),
  (558, '2026-11-12 15:47:00', NULL, 313, 28, 555),
  (559, '2026-11-12 15:48:00', NULL, 314, 28, 555),
  (560, '2026-11-12 16:09:00', NULL, 315, 29, 555),
  (561, '2026-11-12 06:44:00', NULL, 316, 33, 556),
  (562, '2026-11-12 06:43:00', 100004, NULL, 33, 556),
  (563, '2026-11-12 16:36:00', NULL, 317, 32, 557),
  (564, '2026-11-12 16:36:00', 100038, NULL, 32, 557),
  (565, '2026-11-12 16:54:00', 100010, NULL, 34, 557),
  (566, '2026-11-12 17:07:00', 100009, NULL, 35, 559),
  (567, '2026-11-13 06:21:00', NULL, 318, 8, 560),
  (568, '2026-11-13 05:59:00', NULL, 319, 1, 560),
  (569, '2026-11-13 06:40:00', NULL, 320, 15, 560),
  (570, '2026-11-13 06:23:00', 100022, NULL, 9, 560),
  (571, '2026-11-13 18:15:00', 100032, NULL, 16, 561),
  (572, '2026-11-13 17:34:00', NULL, 321, 3, 561),
  (573, '2026-11-13 07:08:00', 100020, NULL, 22, 562),
  (574, '2026-11-13 07:10:00', 100012, NULL, 25, 564),
  (575, '2026-11-13 07:08:00', 100006, NULL, 25, 564),
  (576, '2026-11-13 08:28:00', NULL, 322, 25, 566),
  (577, '2026-11-13 06:36:00', NULL, 323, 32, 569),
  (578, '2026-11-13 16:43:00', NULL, 324, 33, 570),
  (579, '2026-11-13 16:38:00', NULL, 325, 32, 570),
  (580, '2026-11-13 17:13:00', 100001, NULL, 36, 572),
  (581, '2026-11-13 17:06:00', 100025, NULL, 35, 572),
  (582, '2026-11-14 06:26:00', 100001, NULL, 10, 573),
  (583, '2026-11-14 18:15:00', 100004, NULL, 16, 574),
  (584, '2026-11-14 18:06:00', NULL, 326, 13, 574),
  (585, '2026-11-14 07:07:00', NULL, 327, 25, 577),
  (586, '2026-11-14 06:43:00', 100023, NULL, 33, 582),
  (587, '2026-11-14 16:43:00', 100031, NULL, 33, 583),
  (588, '2026-11-15 06:00:00', NULL, 328, 1, 586),
  (589, '2026-11-15 17:36:00', 100029, NULL, 3, 587),
  (590, '2026-11-15 07:08:00', 100003, NULL, 25, 590),
  (591, '2026-11-15 06:58:00', NULL, 330, 29, 593),
  (592, '2026-11-15 15:47:00', 100040, NULL, 28, 594),
  (593, '2026-11-15 06:14:00', 100021, NULL, 16, 597),
  (594, '2026-11-15 17:14:00', NULL, 331, 36, 598),
  (595, '2026-11-16 06:36:00', NULL, 332, 13, 599),
  (596, '2026-11-16 06:48:00', NULL, 333, 17, 599),
  (597, '2026-11-16 06:37:00', 100036, NULL, 14, 599),
  (598, '2026-11-16 06:15:00', NULL, 334, 7, 599),
  (599, '2026-11-16 17:54:00', 100028, NULL, 10, 600),
  (600, '2026-11-16 17:37:00', NULL, 335, 4, 600),
  (601, '2026-11-16 07:12:00', 100001, NULL, 23, 601),
  (602, '2026-11-16 16:03:00', NULL, 336, 21, 602),
  (603, '2026-11-16 17:27:00', 100037, NULL, 25, 604),
  (604, '2026-11-16 08:27:00', NULL, 338, 25, 605),
  (605, '2026-11-16 08:28:00', NULL, 339, 25, 605),
  (606, '2026-11-16 06:58:00', NULL, 340, 29, 606),
  (607, '2026-11-16 06:53:00', NULL, 341, 34, 608),
  (608, '2026-11-16 17:08:00', NULL, 342, 35, 611),
  (609, '2026-11-17 06:08:00', 100027, NULL, 4, 612),
  (610, '2026-11-17 06:27:00', NULL, 343, 11, 612),
  (611, '2026-11-17 06:11:00', 100004, NULL, 5, 612),
  (612, '2026-11-17 05:58:00', 100016, NULL, 1, 612),
  (613, '2026-11-17 16:06:00', NULL, 344, 22, 615),
  (614, '2026-11-17 16:02:00', 100023, NULL, 20, 615),
  (615, '2026-11-17 17:28:00', 100033, NULL, 25, 617),
  (616, '2026-11-17 17:28:00', NULL, 345, 25, 617),
  (617, '2026-11-17 08:29:00', 100037, NULL, 25, 618),
  (618, '2026-11-17 15:49:00', 100029, NULL, 28, 620),
  (619, '2026-11-17 06:36:00', NULL, 346, 32, 621),
  (620, '2026-11-17 06:45:00', 100010, NULL, 33, 621),
  (621, '2026-11-17 16:45:00', NULL, 347, 33, 622),
  (622, '2026-11-17 16:35:00', 100045, NULL, 32, 622),
  (623, '2026-11-17 16:36:00', 100012, NULL, 32, 622),
  (624, '2026-11-17 16:29:00', NULL, 348, 31, 622),
  (625, '2026-11-17 06:15:00', 100015, NULL, 16, 623),
  (626, '2026-11-17 06:20:00', NULL, 349, 35, 623),
  (627, '2026-11-17 17:08:00', NULL, 350, 35, 624),
  (628, '2026-11-18 06:02:00', NULL, 351, 2, 625),
  (629, '2026-11-18 06:27:00', NULL, 352, 10, 625),
  (630, '2026-11-18 06:28:00', NULL, 353, 11, 625),
  (631, '2026-11-18 07:01:00', 100030, NULL, 20, 627),
  (632, '2026-11-18 16:08:00', 100005, NULL, 22, 628),
  (633, '2026-11-18 07:07:00', 100007, NULL, 25, 629),
  (634, '2026-11-18 07:08:00', 100024, NULL, 25, 629),
  (635, '2026-11-18 17:27:00', NULL, 355, 25, 630),
  (636, '2026-11-18 08:28:00', NULL, 356, 25, 631),
  (637, '2026-11-18 06:38:00', 100002, NULL, 28, 632),
  (638, '2026-11-18 06:54:00', 100027, NULL, 34, 634),
  (639, '2026-11-18 16:43:00', NULL, 357, 33, 635),
  (640, '2026-11-19 17:43:00', 100039, NULL, 6, 639),
  (641, '2026-11-19 17:33:00', NULL, 358, 3, 639),
  (642, '2026-11-19 18:07:00', 100031, NULL, 14, 639),
  (643, '2026-11-19 07:05:00', NULL, 359, 21, 640),
  (644, '2026-11-19 16:11:00', NULL, 360, 23, 641),
  (645, '2026-11-19 16:00:00', NULL, 361, 19, 641),
  (646, '2026-11-19 07:10:00', NULL, 362, 25, 642),
  (647, '2026-11-19 07:10:00', NULL, 363, 25, 642),
  (648, '2026-11-19 06:36:00', NULL, 364, 32, 647),
  (649, '2026-11-19 16:36:00', NULL, 365, 32, 648),
  (650, '2026-11-19 16:52:00', 100015, NULL, 34, 648),
  (651, '2026-11-19 06:31:00', 100021, NULL, 36, 649),
  (652, '2026-11-19 06:28:00', 100037, NULL, 36, 649),
  (653, '2026-11-19 17:07:00', NULL, 366, 35, 650),
  (654, '2026-11-20 06:11:00', 100006, NULL, 5, 651),
  (655, '2026-11-20 17:33:00', 100034, NULL, 3, 652),
  (656, '2026-11-20 17:29:00', NULL, 367, 1, 652),
  (657, '2026-11-20 17:44:00', NULL, 368, 6, 652),
  (658, '2026-11-20 17:27:00', 100019, NULL, 25, 656),
  (659, '2026-11-20 06:40:00', 100015, NULL, 28, 658),
  (660, '2026-11-20 16:35:00', NULL, 369, 32, 661),
  (661, '2026-11-20 06:20:00', NULL, 370, 35, 662),
  (662, '2026-11-20 17:14:00', NULL, 371, 36, 663),
  (663, '2026-11-21 17:50:00', NULL, 372, 8, 665),
  (664, '2026-11-21 17:37:00', 100006, NULL, 4, 665),
  (665, '2026-11-21 08:27:00', 100009, NULL, 25, 670),
  (666, '2026-11-21 07:00:00', NULL, 373, 29, 671),
  (667, '2026-11-21 06:37:00', NULL, 374, 28, 671),
  (668, '2026-11-21 16:43:00', NULL, 375, 33, 674),
  (669, '2026-11-22 06:04:00', NULL, 376, 3, 677),
  (670, '2026-11-22 06:25:00', NULL, 377, 10, 677),
  (671, '2026-11-22 17:49:00', NULL, 378, 8, 678),
  (672, '2026-11-22 07:10:00', NULL, 379, 25, 681),
  (673, '2026-11-22 07:07:00', 100022, NULL, 25, 681),
  (674, '2026-11-22 17:29:00', 100016, NULL, 25, 682),
  (675, '2026-11-22 17:28:00', 100005, NULL, 25, 682),
  (676, '2026-11-22 17:28:00', NULL, 380, 25, 682),
  (677, '2026-11-22 08:27:00', 100033, NULL, 25, 683),
  (678, '2026-11-22 16:07:00', NULL, 382, 29, 685),
  (679, '2026-11-22 15:49:00', NULL, 383, 28, 685),
  (680, '2026-11-22 06:53:00', NULL, 384, 34, 686),
  (681, '2026-11-22 16:38:00', NULL, 385, 32, 687),
  (682, '2026-11-22 16:38:00', 100042, NULL, 32, 687),
  (683, '2026-11-22 06:23:00', NULL, 386, 35, 688),
  (684, '2026-11-22 17:05:00', 100015, NULL, 35, 689),
  (685, '2026-11-22 17:05:00', NULL, 387, 35, 689),
  (686, '2026-11-23 06:47:00', NULL, 388, 17, 690),
  (687, '2026-11-23 06:20:00', 100037, NULL, 8, 690),
  (688, '2026-11-23 17:30:00', NULL, 389, 2, 691),
  (689, '2026-11-23 17:32:00', 100030, NULL, 2, 691),
  (690, '2026-11-23 17:48:00', NULL, 390, 7, 691),
  (691, '2026-11-23 07:06:00', 100043, NULL, 22, 692),
  (692, '2026-11-23 15:59:00', NULL, 391, 19, 693),
  (693, '2026-11-23 07:08:00', NULL, 392, 25, 694),
  (694, '2026-11-23 07:10:00', NULL, 393, 25, 694),
  (695, '2026-11-23 07:09:00', NULL, 394, 25, 694),
  (696, '2026-11-23 08:30:00', NULL, 395, 25, 696),
  (697, '2026-11-23 06:54:00', NULL, 396, 34, 699),
  (698, '2026-11-23 06:54:00', 100007, NULL, 34, 699),
  (699, '2026-11-23 16:35:00', 100011, NULL, 32, 700),
  (700, '2026-11-23 16:35:00', NULL, 397, 32, 700),
  (701, '2026-11-23 06:13:00', NULL, 398, 16, 701),
  (702, '2026-11-23 06:21:00', NULL, 399, 35, 701),
  (703, '2026-11-24 06:33:00', 100028, NULL, 12, 703),
  (704, '2026-11-24 17:33:00', NULL, 400, 3, 704),
  (705, '2026-11-24 17:49:00', 100024, NULL, 8, 704),
  (706, '2026-11-24 18:03:00', 100043, NULL, 12, 704),
  (707, '2026-11-24 17:29:00', NULL, 401, 1, 704),
  (708, '2026-11-24 07:10:00', 100031, NULL, 23, 705),
  (709, '2026-11-24 16:12:00', 100043, NULL, 23, 706),
  (710, '2026-11-24 07:10:00', NULL, 402, 25, 707),
  (711, '2026-11-24 06:36:00', NULL, 403, 32, 712),
  (712, '2026-11-24 06:43:00', 100016, NULL, 33, 712),
  (713, '2026-11-24 16:44:00', NULL, 404, 33, 713),
  (714, '2026-11-24 16:28:00', 100009, NULL, 31, 713),
  (715, '2026-11-24 16:54:00', 100011, NULL, 34, 713),
  (716, '2026-11-24 06:20:00', 100042, NULL, 35, 714),
  (717, '2026-11-24 06:30:00', NULL, 405, 36, 714),
  (718, '2026-11-24 17:13:00', 100010, NULL, 36, 715);

-- distanceCharge and finalFare are calculated by trg_tapout_bi (BL-1); 0 is a placeholder

-- TapOut: 718 rows

INSERT INTO `TapOut` (`idTapOut`, `idTapIn`, `tabOutTime`, `distanceCharge`, `finalFare`, `idEndStop`) VALUES
  (1, 1, '2026-10-01 06:45:00', 0, 0, 15),
  (2, 2, '2026-10-01 06:47:00', 0, 0, 16),
  (3, 3, '2026-10-01 06:21:00', 0, 0, 7),
  (4, 4, '2026-10-01 17:46:00', 0, 0, 6),
  (5, 5, '2026-10-01 18:11:00', 0, 0, 14),
  (6, 6, '2026-10-01 07:17:00', 0, 0, 24),
  (7, 7, '2026-10-01 07:12:00', 0, 0, 22),
  (8, 8, '2026-10-01 16:15:00', 0, 0, 23),
  (9, 9, '2026-10-01 07:48:00', 0, 0, 26),
  (10, 10, '2026-10-01 18:06:00', 0, 0, 26),
  (11, 11, '2026-10-01 07:04:00', 0, 0, 6),
  (12, 12, '2026-10-01 06:32:00', 0, 0, 36),
  (13, 13, '2026-10-01 17:17:00', 0, 0, 36),
  (14, 14, '2026-10-02 06:50:00', 0, 0, 17),
  (15, 15, '2026-10-02 06:25:00', 0, 0, 9),
  (16, 16, '2026-10-02 06:46:00', 0, 0, 16),
  (17, 17, '2026-10-02 18:02:00', 0, 0, 11),
  (18, 18, '2026-10-02 07:46:00', 0, 0, 26),
  (19, 19, '2026-10-02 09:33:00', 0, 0, 27),
  (20, 20, '2026-10-02 09:33:00', 0, 0, 27),
  (21, 21, '2026-10-02 17:05:00', 0, 0, 6),
  (22, 22, '2026-10-02 06:32:00', 0, 0, 36),
  (23, 23, '2026-10-03 06:42:00', 0, 0, 14),
  (24, 24, '2026-10-03 06:17:00', 0, 0, 6),
  (25, 25, '2026-10-03 07:17:00', 0, 0, 24),
  (26, 26, '2026-10-03 16:16:00', 0, 0, 24),
  (27, 27, '2026-10-03 18:08:00', 0, 0, 26),
  (28, 28, '2026-10-03 09:33:00', 0, 0, 27),
  (29, 29, '2026-10-03 09:32:00', 0, 0, 27),
  (30, 30, '2026-10-03 09:31:00', 0, 0, 27),
  (31, 31, '2026-10-03 07:22:00', 0, 0, 30),
  (32, 32, '2026-10-03 06:55:00', 0, 0, 34),
  (33, 33, '2026-10-03 06:55:00', 0, 0, 34),
  (34, 34, '2026-10-03 17:05:00', 0, 0, 6),
  (35, 35, '2026-10-03 17:19:00', 0, 0, 36),
  (36, 36, '2026-10-04 06:16:00', 0, 0, 6),
  (37, 37, '2026-10-04 06:49:00', 0, 0, 17),
  (38, 38, '2026-10-04 06:42:00', 0, 0, 14),
  (39, 39, '2026-10-04 18:20:00', 0, 0, 17),
  (40, 40, '2026-10-04 07:15:00', 0, 0, 23),
  (41, 41, '2026-10-04 07:12:00', 0, 0, 22),
  (42, 42, '2026-10-04 16:10:00', 0, 0, 22),
  (43, 43, '2026-10-04 06:56:00', 0, 0, 34),
  (44, 44, '2026-10-04 07:03:00', 0, 0, 6),
  (45, 45, '2026-10-04 17:04:00', 0, 0, 6),
  (46, 46, '2026-10-04 16:55:00', 0, 0, 34),
  (47, 47, '2026-10-05 06:21:00', 0, 0, 7),
  (48, 48, '2026-10-05 06:42:00', 0, 0, 14),
  (49, 49, '2026-10-05 18:24:00', 0, 0, 18),
  (50, 50, '2026-10-05 07:12:00', 0, 0, 22),
  (51, 51, '2026-10-05 07:48:00', 0, 0, 26),
  (52, 52, '2026-10-05 18:08:00', 0, 0, 26),
  (53, 53, '2026-10-05 18:06:00', 0, 0, 26),
  (54, 54, '2026-10-05 18:07:00', 0, 0, 26),
  (55, 55, '2026-10-05 09:31:00', 0, 0, 27),
  (56, 56, '2026-10-05 09:32:00', 0, 0, 27),
  (57, 57, '2026-10-05 16:11:00', 0, 0, 29),
  (58, 58, '2026-10-05 06:49:00', 0, 0, 33),
  (59, 59, '2026-10-05 17:05:00', 0, 0, 6),
  (60, 60, '2026-10-05 16:49:00', 0, 0, 33),
  (61, 61, '2026-10-05 06:40:00', 0, 0, 37),
  (62, 62, '2026-10-05 06:32:00', 0, 0, 36),
  (63, 63, '2026-10-05 17:11:00', 0, 0, 35),
  (64, 64, '2026-10-05 17:26:00', 0, 0, 37),
  (65, 65, '2026-10-06 06:50:00', 0, 0, 17),
  (66, 66, '2026-10-06 06:46:00', 0, 0, 16),
  (67, 67, '2026-10-06 18:16:00', 0, 0, 16),
  (68, 68, '2026-10-06 07:46:00', 0, 0, 26),
  (69, 69, '2026-10-06 07:46:00', 0, 0, 26),
  (70, 70, '2026-10-06 18:06:00', 0, 0, 26),
  (71, 71, '2026-10-06 07:22:00', 0, 0, 30),
  (72, 72, '2026-10-06 16:32:00', 0, 0, 30),
  (73, 73, '2026-10-06 07:03:00', 0, 0, 6),
  (74, 74, '2026-10-06 06:32:00', 0, 0, 36),
  (75, 75, '2026-10-06 17:17:00', 0, 0, 36),
  (76, 76, '2026-10-06 17:27:00', 0, 0, 37),
  (77, 77, '2026-10-07 06:20:00', 0, 0, 7),
  (78, 78, '2026-10-07 06:31:00', 0, 0, 11),
  (79, 79, '2026-10-07 06:41:00', 0, 0, 14),
  (80, 80, '2026-10-07 18:08:00', 0, 0, 13),
  (81, 81, '2026-10-07 18:24:00', 0, 0, 18),
  (82, 82, '2026-10-07 18:02:00', 0, 0, 11),
  (83, 83, '2026-10-07 16:17:00', 0, 0, 24),
  (84, 84, '2026-10-07 16:16:00', 0, 0, 24),
  (85, 85, '2026-10-07 07:46:00', 0, 0, 26),
  (86, 86, '2026-10-07 07:47:00', 0, 0, 26),
  (87, 87, '2026-10-07 18:07:00', 0, 0, 26),
  (88, 88, '2026-10-07 09:31:00', 0, 0, 27),
  (89, 89, '2026-10-07 06:57:00', 0, 0, 34),
  (90, 90, '2026-10-07 06:55:00', 0, 0, 34),
  (91, 91, '2026-10-07 06:41:00', 0, 0, 37),
  (92, 92, '2026-10-07 06:25:00', 0, 0, 35),
  (93, 93, '2026-10-07 17:10:00', 0, 0, 35),
  (94, 94, '2026-10-08 18:04:00', 0, 0, 12),
  (95, 95, '2026-10-08 17:36:00', 0, 0, 2),
  (96, 96, '2026-10-08 07:47:00', 0, 0, 26),
  (97, 97, '2026-10-08 18:06:00', 0, 0, 26),
  (98, 98, '2026-10-08 09:33:00', 0, 0, 27),
  (99, 99, '2026-10-08 07:22:00', 0, 0, 30),
  (100, 100, '2026-10-08 16:32:00', 0, 0, 30),
  (101, 101, '2026-10-08 07:03:00', 0, 0, 6),
  (102, 102, '2026-10-08 06:47:00', 0, 0, 33),
  (103, 103, '2026-10-08 17:27:00', 0, 0, 37),
  (104, 104, '2026-10-09 06:32:00', 0, 0, 11),
  (105, 105, '2026-10-09 18:23:00', 0, 0, 18),
  (106, 106, '2026-10-09 18:03:00', 0, 0, 11),
  (107, 107, '2026-10-09 17:52:00', 0, 0, 8),
  (108, 108, '2026-10-09 17:56:00', 0, 0, 9),
  (109, 109, '2026-10-09 16:12:00', 0, 0, 29),
  (110, 110, '2026-10-09 07:03:00', 0, 0, 6),
  (111, 111, '2026-10-09 16:40:00', 0, 0, 32),
  (112, 112, '2026-10-09 17:04:00', 0, 0, 6),
  (113, 113, '2026-10-09 06:33:00', 0, 0, 36),
  (114, 114, '2026-10-09 17:27:00', 0, 0, 37),
  (115, 115, '2026-10-10 07:48:00', 0, 0, 26),
  (116, 116, '2026-10-10 07:48:00', 0, 0, 26),
  (117, 117, '2026-10-10 18:08:00', 0, 0, 26),
  (118, 118, '2026-10-10 17:18:00', 0, 0, 36),
  (119, 119, '2026-10-10 17:25:00', 0, 0, 37),
  (120, 120, '2026-10-11 06:54:00', 0, 0, 18),
  (121, 121, '2026-10-11 18:06:00', 0, 0, 12),
  (122, 122, '2026-10-11 16:06:00', 0, 0, 20),
  (123, 123, '2026-10-11 16:18:00', 0, 0, 24),
  (124, 124, '2026-10-11 07:46:00', 0, 0, 26),
  (125, 125, '2026-10-11 09:32:00', 0, 0, 27),
  (126, 126, '2026-10-11 16:11:00', 0, 0, 29),
  (127, 127, '2026-10-11 06:47:00', 0, 0, 33),
  (128, 128, '2026-10-11 16:57:00', 0, 0, 34),
  (129, 129, '2026-10-11 17:03:00', 0, 0, 6),
  (130, 130, '2026-10-11 06:41:00', 0, 0, 37),
  (131, 131, '2026-10-12 18:11:00', 0, 0, 14),
  (132, 132, '2026-10-12 18:08:00', 0, 0, 13),
  (133, 133, '2026-10-12 16:10:00', 0, 0, 22),
  (134, 134, '2026-10-12 07:46:00', 0, 0, 26),
  (135, 135, '2026-10-12 07:48:00', 0, 0, 26),
  (136, 136, '2026-10-12 07:48:00', 0, 0, 26),
  (137, 137, '2026-10-12 18:08:00', 0, 0, 26),
  (138, 138, '2026-10-12 16:32:00', 0, 0, 30),
  (139, 139, '2026-10-12 07:04:00', 0, 0, 6),
  (140, 140, '2026-10-12 06:56:00', 0, 0, 34),
  (141, 141, '2026-10-12 16:56:00', 0, 0, 34),
  (142, 142, '2026-10-12 17:17:00', 0, 0, 36),
  (143, 143, '2026-10-13 06:15:00', 0, 0, 5),
  (144, 144, '2026-10-13 17:47:00', 0, 0, 6),
  (145, 145, '2026-10-13 07:08:00', 0, 0, 21),
  (146, 146, '2026-10-13 07:18:00', 0, 0, 24),
  (147, 147, '2026-10-13 07:47:00', 0, 0, 26),
  (148, 148, '2026-10-13 07:47:00', 0, 0, 26),
  (149, 149, '2026-10-13 09:33:00', 0, 0, 27),
  (150, 150, '2026-10-13 07:21:00', 0, 0, 30),
  (151, 151, '2026-10-13 16:32:00', 0, 0, 30),
  (152, 152, '2026-10-13 06:56:00', 0, 0, 34),
  (153, 153, '2026-10-14 06:54:00', 0, 0, 18),
  (154, 154, '2026-10-14 06:32:00', 0, 0, 11),
  (155, 155, '2026-10-14 06:39:00', 0, 0, 13),
  (156, 156, '2026-10-14 17:37:00', 0, 0, 3),
  (157, 157, '2026-10-14 17:41:00', 0, 0, 4),
  (158, 158, '2026-10-14 18:22:00', 0, 0, 18),
  (159, 159, '2026-10-14 07:17:00', 0, 0, 24),
  (160, 160, '2026-10-14 07:08:00', 0, 0, 21),
  (161, 161, '2026-10-14 16:08:00', 0, 0, 21),
  (162, 162, '2026-10-14 07:48:00', 0, 0, 26),
  (163, 163, '2026-10-14 07:46:00', 0, 0, 26),
  (164, 164, '2026-10-14 18:08:00', 0, 0, 26),
  (165, 165, '2026-10-14 18:07:00', 0, 0, 26),
  (166, 166, '2026-10-14 09:32:00', 0, 0, 27),
  (167, 167, '2026-10-14 16:55:00', 0, 0, 34),
  (168, 168, '2026-10-14 17:25:00', 0, 0, 37),
  (169, 169, '2026-10-14 17:19:00', 0, 0, 36),
  (170, 170, '2026-10-15 06:17:00', 0, 0, 6),
  (171, 171, '2026-10-15 06:40:00', 0, 0, 14),
  (172, 172, '2026-10-15 06:17:00', 0, 0, 6),
  (173, 173, '2026-10-15 18:22:00', 0, 0, 18),
  (174, 174, '2026-10-15 07:46:00', 0, 0, 26),
  (175, 175, '2026-10-15 18:06:00', 0, 0, 26),
  (176, 176, '2026-10-15 09:32:00', 0, 0, 27),
  (177, 177, '2026-10-15 16:33:00', 0, 0, 30),
  (178, 178, '2026-10-15 06:47:00', 0, 0, 33),
  (179, 179, '2026-10-15 17:04:00', 0, 0, 6),
  (180, 180, '2026-10-15 06:41:00', 0, 0, 37),
  (181, 181, '2026-10-15 17:25:00', 0, 0, 37),
  (182, 182, '2026-10-16 06:53:00', 0, 0, 18),
  (183, 183, '2026-10-16 06:47:00', 0, 0, 16),
  (184, 184, '2026-10-16 17:40:00', 0, 0, 4),
  (185, 185, '2026-10-16 07:16:00', 0, 0, 24),
  (186, 186, '2026-10-16 07:11:00', 0, 0, 22),
  (187, 187, '2026-10-16 16:16:00', 0, 0, 24),
  (188, 188, '2026-10-16 07:47:00', 0, 0, 26),
  (189, 189, '2026-10-16 07:46:00', 0, 0, 26),
  (190, 190, '2026-10-16 18:06:00', 0, 0, 26),
  (191, 191, '2026-10-16 09:32:00', 0, 0, 27),
  (192, 192, '2026-10-16 07:23:00', 0, 0, 30),
  (193, 193, '2026-10-16 07:21:00', 0, 0, 30),
  (194, 194, '2026-10-16 07:04:00', 0, 0, 6),
  (195, 195, '2026-10-16 07:04:00', 0, 0, 6),
  (196, 196, '2026-10-16 16:55:00', 0, 0, 34),
  (197, 197, '2026-10-16 17:27:00', 0, 0, 37),
  (198, 198, '2026-10-16 17:19:00', 0, 0, 36),
  (199, 199, '2026-10-17 06:54:00', 0, 0, 18),
  (200, 200, '2026-10-17 18:17:00', 0, 0, 16),
  (201, 201, '2026-10-17 16:13:00', 0, 0, 23),
  (202, 202, '2026-10-17 07:47:00', 0, 0, 26),
  (203, 203, '2026-10-17 18:06:00', 0, 0, 26),
  (204, 204, '2026-10-17 09:33:00', 0, 0, 27),
  (205, 205, '2026-10-17 07:04:00', 0, 0, 6),
  (206, 206, '2026-10-17 17:05:00', 0, 0, 6),
  (207, 207, '2026-10-17 06:33:00', 0, 0, 36),
  (208, 208, '2026-10-17 06:40:00', 0, 0, 37),
  (209, 209, '2026-10-17 17:27:00', 0, 0, 37),
  (210, 210, '2026-10-17 17:25:00', 0, 0, 37),
  (211, 211, '2026-10-18 06:39:00', 0, 0, 13),
  (212, 212, '2026-10-18 06:19:00', 0, 0, 7),
  (213, 213, '2026-10-18 06:45:00', 0, 0, 15),
  (214, 214, '2026-10-18 07:06:00', 0, 0, 20),
  (215, 215, '2026-10-18 16:14:00', 0, 0, 23),
  (216, 216, '2026-10-18 07:46:00', 0, 0, 26),
  (217, 217, '2026-10-18 07:47:00', 0, 0, 26),
  (218, 218, '2026-10-18 18:06:00', 0, 0, 26),
  (219, 219, '2026-10-18 07:22:00', 0, 0, 30),
  (220, 220, '2026-10-19 17:59:00', 0, 0, 10),
  (221, 221, '2026-10-19 07:11:00', 0, 0, 22),
  (222, 222, '2026-10-19 16:13:00', 0, 0, 23),
  (223, 223, '2026-10-19 07:48:00', 0, 0, 26),
  (224, 224, '2026-10-19 07:46:00', 0, 0, 26),
  (225, 225, '2026-10-19 18:06:00', 0, 0, 26),
  (226, 226, '2026-10-19 09:33:00', 0, 0, 27),
  (227, 227, '2026-10-19 16:32:00', 0, 0, 30),
  (228, 228, '2026-10-19 16:11:00', 0, 0, 29),
  (229, 229, '2026-10-19 07:04:00', 0, 0, 6),
  (230, 230, '2026-10-19 06:56:00', 0, 0, 34),
  (231, 231, '2026-10-19 16:56:00', 0, 0, 34),
  (232, 232, '2026-10-19 06:40:00', 0, 0, 37),
  (233, 233, '2026-10-20 06:13:00', 0, 0, 5),
  (234, 234, '2026-10-20 06:14:00', 0, 0, 5),
  (235, 235, '2026-10-20 06:32:00', 0, 0, 11),
  (236, 236, '2026-10-20 17:45:00', 0, 0, 5),
  (237, 237, '2026-10-20 18:21:00', 0, 0, 17),
  (238, 238, '2026-10-20 18:12:00', 0, 0, 14),
  (239, 239, '2026-10-20 16:10:00', 0, 0, 22),
  (240, 240, '2026-10-20 07:46:00', 0, 0, 26),
  (241, 241, '2026-10-20 18:06:00', 0, 0, 26),
  (242, 242, '2026-10-20 09:31:00', 0, 0, 27),
  (243, 243, '2026-10-20 09:31:00', 0, 0, 27),
  (244, 244, '2026-10-20 16:33:00', 0, 0, 30),
  (245, 245, '2026-10-20 07:04:00', 0, 0, 6),
  (246, 246, '2026-10-20 16:48:00', 0, 0, 33),
  (247, 247, '2026-10-20 16:47:00', 0, 0, 33),
  (248, 248, '2026-10-20 06:40:00', 0, 0, 37),
  (249, 249, '2026-10-20 06:33:00', 0, 0, 36),
  (250, 250, '2026-10-21 06:20:00', 0, 0, 7),
  (251, 251, '2026-10-21 06:37:00', 0, 0, 13),
  (252, 252, '2026-10-21 06:12:00', 0, 0, 4),
  (253, 253, '2026-10-21 17:47:00', 0, 0, 6),
  (254, 254, '2026-10-21 17:46:00', 0, 0, 6),
  (255, 255, '2026-10-21 16:07:00', 0, 0, 21),
  (256, 256, '2026-10-21 07:46:00', 0, 0, 26),
  (257, 257, '2026-10-21 07:47:00', 0, 0, 26),
  (258, 258, '2026-10-21 07:48:00', 0, 0, 26),
  (259, 259, '2026-10-21 18:06:00', 0, 0, 26),
  (260, 260, '2026-10-21 09:33:00', 0, 0, 27),
  (261, 261, '2026-10-21 09:31:00', 0, 0, 27),
  (262, 262, '2026-10-21 16:33:00', 0, 0, 30),
  (263, 263, '2026-10-21 07:05:00', 0, 0, 6),
  (264, 264, '2026-10-21 17:04:00', 0, 0, 6),
  (265, 265, '2026-10-21 17:18:00', 0, 0, 36),
  (266, 266, '2026-10-22 06:14:00', 0, 0, 5),
  (267, 267, '2026-10-22 17:40:00', 0, 0, 4),
  (268, 268, '2026-10-22 07:07:00', 0, 0, 21),
  (269, 269, '2026-10-22 07:48:00', 0, 0, 26),
  (270, 270, '2026-10-22 07:48:00', 0, 0, 26),
  (271, 271, '2026-10-22 07:48:00', 0, 0, 26),
  (272, 272, '2026-10-22 07:47:00', 0, 0, 26),
  (273, 273, '2026-10-22 18:06:00', 0, 0, 26),
  (274, 274, '2026-10-22 09:31:00', 0, 0, 27),
  (275, 275, '2026-10-22 09:33:00', 0, 0, 27),
  (276, 276, '2026-10-22 09:32:00', 0, 0, 27),
  (277, 277, '2026-10-22 07:21:00', 0, 0, 30),
  (278, 278, '2026-10-22 07:21:00', 0, 0, 30),
  (279, 279, '2026-10-22 07:22:00', 0, 0, 30),
  (280, 280, '2026-10-22 17:03:00', 0, 0, 6),
  (281, 281, '2026-10-22 06:34:00', 0, 0, 36),
  (282, 282, '2026-10-23 06:44:00', 0, 0, 15),
  (283, 283, '2026-10-23 06:46:00', 0, 0, 16),
  (284, 284, '2026-10-23 06:53:00', 0, 0, 18),
  (285, 285, '2026-10-23 18:08:00', 0, 0, 13),
  (286, 286, '2026-10-23 18:03:00', 0, 0, 11),
  (287, 287, '2026-10-23 18:22:00', 0, 0, 18),
  (288, 288, '2026-10-23 18:11:00', 0, 0, 14),
  (289, 289, '2026-10-23 18:24:00', 0, 0, 18),
  (290, 290, '2026-10-23 07:17:00', 0, 0, 24),
  (291, 291, '2026-10-23 18:07:00', 0, 0, 26),
  (292, 292, '2026-10-23 06:55:00', 0, 0, 34),
  (293, 293, '2026-10-23 06:47:00', 0, 0, 33),
  (294, 294, '2026-10-23 06:42:00', 0, 0, 37),
  (295, 295, '2026-10-24 06:13:00', 0, 0, 5),
  (296, 296, '2026-10-24 18:22:00', 0, 0, 18),
  (297, 297, '2026-10-24 18:13:00', 0, 0, 15),
  (298, 298, '2026-10-24 07:17:00', 0, 0, 24),
  (299, 299, '2026-10-24 07:46:00', 0, 0, 26),
  (300, 300, '2026-10-24 07:48:00', 0, 0, 26),
  (301, 301, '2026-10-24 07:47:00', 0, 0, 26),
  (302, 302, '2026-10-24 07:46:00', 0, 0, 26),
  (303, 303, '2026-10-24 18:07:00', 0, 0, 26),
  (304, 304, '2026-10-24 18:07:00', 0, 0, 26),
  (305, 305, '2026-10-24 07:21:00', 0, 0, 30),
  (306, 306, '2026-10-24 16:33:00', 0, 0, 30),
  (307, 307, '2026-10-25 06:51:00', 0, 0, 17),
  (308, 308, '2026-10-25 17:39:00', 0, 0, 3),
  (309, 309, '2026-10-25 18:00:00', 0, 0, 10),
  (310, 310, '2026-10-25 17:55:00', 0, 0, 9),
  (311, 311, '2026-10-25 07:15:00', 0, 0, 23),
  (312, 312, '2026-10-25 07:07:00', 0, 0, 21),
  (313, 313, '2026-10-25 07:48:00', 0, 0, 26),
  (314, 314, '2026-10-25 07:47:00', 0, 0, 26),
  (315, 315, '2026-10-25 18:06:00', 0, 0, 26),
  (316, 316, '2026-10-25 18:07:00', 0, 0, 26),
  (317, 317, '2026-10-25 16:32:00', 0, 0, 30),
  (318, 318, '2026-10-25 07:04:00', 0, 0, 6),
  (319, 319, '2026-10-25 17:26:00', 0, 0, 37),
  (320, 320, '2026-10-26 06:31:00', 0, 0, 11),
  (321, 321, '2026-10-26 06:52:00', 0, 0, 18),
  (322, 322, '2026-10-26 17:59:00', 0, 0, 10),
  (323, 323, '2026-10-26 18:18:00', 0, 0, 16),
  (324, 324, '2026-10-26 07:08:00', 0, 0, 21),
  (325, 325, '2026-10-26 16:16:00', 0, 0, 24),
  (326, 326, '2026-10-26 16:11:00', 0, 0, 22),
  (327, 327, '2026-10-26 07:48:00', 0, 0, 26),
  (328, 328, '2026-10-26 07:48:00', 0, 0, 26),
  (329, 329, '2026-10-26 09:32:00', 0, 0, 27),
  (330, 330, '2026-10-26 07:23:00', 0, 0, 30),
  (331, 331, '2026-10-26 16:33:00', 0, 0, 30),
  (332, 332, '2026-10-26 07:03:00', 0, 0, 6),
  (333, 333, '2026-10-26 06:48:00', 0, 0, 33),
  (334, 334, '2026-10-26 06:55:00', 0, 0, 34),
  (335, 335, '2026-10-26 16:56:00', 0, 0, 34),
  (336, 336, '2026-10-26 16:55:00', 0, 0, 34),
  (337, 337, '2026-10-26 17:05:00', 0, 0, 6),
  (338, 338, '2026-10-27 07:15:00', 0, 0, 23),
  (339, 339, '2026-10-27 16:04:00', 0, 0, 20),
  (340, 340, '2026-10-27 07:47:00', 0, 0, 26),
  (341, 341, '2026-10-27 18:07:00', 0, 0, 26),
  (342, 342, '2026-10-27 18:06:00', 0, 0, 26),
  (343, 343, '2026-10-27 16:11:00', 0, 0, 29),
  (344, 344, '2026-10-27 17:04:00', 0, 0, 6),
  (345, 345, '2026-10-27 06:40:00', 0, 0, 37),
  (346, 346, '2026-10-27 17:26:00', 0, 0, 37),
  (347, 347, '2026-10-27 17:10:00', 0, 0, 35),
  (348, 348, '2026-10-28 06:07:00', 0, 0, 3),
  (349, 349, '2026-10-28 06:28:00', 0, 0, 10),
  (350, 350, '2026-10-28 18:11:00', 0, 0, 14),
  (351, 351, '2026-10-28 18:16:00', 0, 0, 16),
  (352, 352, '2026-10-28 07:09:00', 0, 0, 21),
  (353, 353, '2026-10-28 07:06:00', 0, 0, 20),
  (354, 354, '2026-10-28 07:17:00', 0, 0, 24),
  (355, 355, '2026-10-28 16:08:00', 0, 0, 21),
  (356, 356, '2026-10-28 07:46:00', 0, 0, 26),
  (357, 357, '2026-10-28 07:46:00', 0, 0, 26),
  (358, 358, '2026-10-28 18:06:00', 0, 0, 26),
  (359, 359, '2026-10-28 18:07:00', 0, 0, 26),
  (360, 360, '2026-10-28 09:33:00', 0, 0, 27),
  (361, 361, '2026-10-28 07:23:00', 0, 0, 30),
  (362, 362, '2026-10-28 07:23:00', 0, 0, 30),
  (363, 363, '2026-10-28 16:33:00', 0, 0, 30),
  (364, 364, '2026-10-28 06:39:00', 0, 0, 32),
  (365, 365, '2026-10-28 07:05:00', 0, 0, 6),
  (366, 366, '2026-10-28 16:48:00', 0, 0, 33),
  (367, 367, '2026-10-28 17:19:00', 0, 0, 36),
  (368, 368, '2026-10-29 06:16:00', 0, 0, 6),
  (369, 369, '2026-10-29 06:15:00', 0, 0, 5),
  (370, 370, '2026-10-29 17:42:00', 0, 0, 4),
  (371, 371, '2026-10-29 17:37:00', 0, 0, 3),
  (372, 372, '2026-10-29 16:18:00', 0, 0, 24),
  (373, 373, '2026-10-29 18:06:00', 0, 0, 26),
  (374, 374, '2026-10-29 09:31:00', 0, 0, 27),
  (375, 375, '2026-10-29 07:21:00', 0, 0, 30),
  (376, 376, '2026-10-29 07:04:00', 0, 0, 6),
  (377, 377, '2026-10-29 06:42:00', 0, 0, 37),
  (378, 378, '2026-10-29 06:42:00', 0, 0, 37),
  (379, 379, '2026-10-29 17:18:00', 0, 0, 36),
  (380, 380, '2026-10-29 17:18:00', 0, 0, 36),
  (381, 381, '2026-10-30 06:26:00', 0, 0, 9),
  (382, 382, '2026-10-30 18:22:00', 0, 0, 18),
  (383, 383, '2026-10-30 18:02:00', 0, 0, 11),
  (384, 384, '2026-10-30 18:01:00', 0, 0, 11),
  (385, 385, '2026-10-30 17:37:00', 0, 0, 3),
  (386, 386, '2026-10-30 07:11:00', 0, 0, 22),
  (387, 387, '2026-10-30 07:46:00', 0, 0, 26),
  (388, 388, '2026-10-30 07:48:00', 0, 0, 26),
  (389, 389, '2026-10-30 18:06:00', 0, 0, 26),
  (390, 390, '2026-10-30 09:31:00', 0, 0, 27),
  (391, 391, '2026-10-30 16:32:00', 0, 0, 30),
  (392, 392, '2026-10-30 16:32:00', 0, 0, 30),
  (393, 393, '2026-10-30 16:49:00', 0, 0, 33),
  (394, 394, '2026-10-30 06:25:00', 0, 0, 35),
  (395, 395, '2026-10-30 17:27:00', 0, 0, 37),
  (396, 396, '2026-10-30 17:27:00', 0, 0, 37),
  (397, 397, '2026-10-30 17:17:00', 0, 0, 36),
  (398, 398, '2026-10-31 06:23:00', 0, 0, 8),
  (399, 399, '2026-10-31 17:38:00', 0, 0, 3),
  (400, 400, '2026-10-31 18:24:00', 0, 0, 18);

INSERT INTO `TapOut` (`idTapOut`, `idTapIn`, `tabOutTime`, `distanceCharge`, `finalFare`, `idEndStop`) VALUES
  (401, 401, '2026-10-31 18:23:00', 0, 0, 18),
  (402, 402, '2026-10-31 07:04:00', 0, 0, 20),
  (403, 403, '2026-10-31 09:31:00', 0, 0, 27),
  (404, 404, '2026-10-31 17:05:00', 0, 0, 6),
  (405, 405, '2026-10-31 17:27:00', 0, 0, 37),
  (406, 406, '2026-11-01 07:17:00', 0, 0, 24),
  (407, 407, '2026-11-01 07:47:00', 0, 0, 26),
  (408, 408, '2026-11-01 18:07:00', 0, 0, 26),
  (409, 409, '2026-11-01 09:33:00', 0, 0, 27),
  (410, 410, '2026-11-01 06:57:00', 0, 0, 34),
  (411, 411, '2026-11-01 17:26:00', 0, 0, 37),
  (412, 412, '2026-11-02 06:26:00', 0, 0, 9),
  (413, 413, '2026-11-02 06:53:00', 0, 0, 18),
  (414, 414, '2026-11-02 06:49:00', 0, 0, 17),
  (415, 415, '2026-11-02 06:29:00', 0, 0, 10),
  (416, 416, '2026-11-02 17:59:00', 0, 0, 10),
  (417, 417, '2026-11-02 18:24:00', 0, 0, 18),
  (418, 418, '2026-11-02 07:07:00', 0, 0, 21),
  (419, 419, '2026-11-02 16:07:00', 0, 0, 21),
  (420, 420, '2026-11-02 16:11:00', 0, 0, 22),
  (421, 421, '2026-11-02 07:47:00', 0, 0, 26),
  (422, 422, '2026-11-02 07:47:00', 0, 0, 26),
  (423, 423, '2026-11-02 18:06:00', 0, 0, 26),
  (424, 424, '2026-11-02 18:07:00', 0, 0, 26),
  (425, 425, '2026-11-02 09:33:00', 0, 0, 27),
  (426, 426, '2026-11-02 07:22:00', 0, 0, 30),
  (427, 427, '2026-11-02 07:04:00', 0, 0, 6),
  (428, 428, '2026-11-02 06:55:00', 0, 0, 34),
  (429, 429, '2026-11-02 17:05:00', 0, 0, 6),
  (430, 430, '2026-11-02 17:09:00', 0, 0, 35),
  (431, 431, '2026-11-02 17:18:00', 0, 0, 36),
  (432, 432, '2026-11-02 17:18:00', 0, 0, 36),
  (433, 433, '2026-11-03 16:11:00', 0, 0, 22),
  (434, 434, '2026-11-03 18:08:00', 0, 0, 26),
  (435, 435, '2026-11-03 07:03:00', 0, 0, 6),
  (436, 436, '2026-11-03 17:04:00', 0, 0, 6),
  (437, 437, '2026-11-03 17:27:00', 0, 0, 37),
  (438, 438, '2026-11-04 06:23:00', 0, 0, 8),
  (439, 439, '2026-11-04 17:40:00', 0, 0, 4),
  (440, 440, '2026-11-04 17:50:00', 0, 0, 7),
  (441, 441, '2026-11-04 17:53:00', 0, 0, 8),
  (442, 442, '2026-11-04 07:16:00', 0, 0, 24),
  (443, 443, '2026-11-04 07:07:00', 0, 0, 21),
  (444, 444, '2026-11-04 07:15:00', 0, 0, 23),
  (445, 445, '2026-11-04 07:13:00', 0, 0, 23),
  (446, 446, '2026-11-04 16:08:00', 0, 0, 21),
  (447, 447, '2026-11-04 07:46:00', 0, 0, 26),
  (448, 448, '2026-11-04 18:06:00', 0, 0, 26),
  (449, 449, '2026-11-04 09:31:00', 0, 0, 27),
  (450, 450, '2026-11-04 09:33:00', 0, 0, 27),
  (451, 451, '2026-11-04 09:31:00', 0, 0, 27),
  (452, 452, '2026-11-04 06:55:00', 0, 0, 34),
  (453, 453, '2026-11-04 16:49:00', 0, 0, 33),
  (454, 454, '2026-11-04 16:49:00', 0, 0, 33),
  (455, 455, '2026-11-04 06:40:00', 0, 0, 37),
  (456, 456, '2026-11-05 06:54:00', 0, 0, 18),
  (457, 457, '2026-11-05 06:27:00', 0, 0, 9),
  (458, 458, '2026-11-05 06:49:00', 0, 0, 17),
  (459, 459, '2026-11-05 06:26:00', 0, 0, 9),
  (460, 460, '2026-11-05 18:19:00', 0, 0, 17),
  (461, 461, '2026-11-05 18:23:00', 0, 0, 18),
  (462, 462, '2026-11-05 07:17:00', 0, 0, 24),
  (463, 463, '2026-11-05 07:46:00', 0, 0, 26),
  (464, 464, '2026-11-05 07:46:00', 0, 0, 26),
  (465, 465, '2026-11-05 09:32:00', 0, 0, 27),
  (466, 466, '2026-11-05 09:33:00', 0, 0, 27),
  (467, 467, '2026-11-05 16:31:00', 0, 0, 30),
  (468, 468, '2026-11-05 06:40:00', 0, 0, 32),
  (469, 469, '2026-11-05 06:57:00', 0, 0, 34),
  (470, 470, '2026-11-05 06:32:00', 0, 0, 36),
  (471, 471, '2026-11-06 06:53:00', 0, 0, 18),
  (472, 472, '2026-11-06 18:18:00', 0, 0, 16),
  (473, 473, '2026-11-06 17:46:00', 0, 0, 6),
  (474, 474, '2026-11-06 18:20:00', 0, 0, 17),
  (475, 475, '2026-11-06 16:13:00', 0, 0, 23),
  (476, 476, '2026-11-06 16:15:00', 0, 0, 23),
  (477, 477, '2026-11-06 07:47:00', 0, 0, 26),
  (478, 478, '2026-11-06 18:08:00', 0, 0, 26),
  (479, 479, '2026-11-06 18:08:00', 0, 0, 26),
  (480, 480, '2026-11-06 18:08:00', 0, 0, 26),
  (481, 481, '2026-11-06 17:17:00', 0, 0, 36),
  (482, 482, '2026-11-07 06:11:00', 0, 0, 4),
  (483, 483, '2026-11-07 06:45:00', 0, 0, 15),
  (484, 484, '2026-11-07 17:51:00', 0, 0, 7),
  (485, 485, '2026-11-07 18:23:00', 0, 0, 18),
  (486, 486, '2026-11-07 16:09:00', 0, 0, 21),
  (487, 487, '2026-11-07 07:46:00', 0, 0, 26),
  (488, 488, '2026-11-07 07:48:00', 0, 0, 26),
  (489, 489, '2026-11-07 06:48:00', 0, 0, 33),
  (490, 490, '2026-11-07 06:56:00', 0, 0, 34),
  (491, 491, '2026-11-07 17:05:00', 0, 0, 6),
  (492, 492, '2026-11-07 06:40:00', 0, 0, 37),
  (493, 493, '2026-11-07 17:18:00', 0, 0, 36),
  (494, 494, '2026-11-08 06:09:00', 0, 0, 3),
  (495, 495, '2026-11-08 18:08:00', 0, 0, 26),
  (496, 496, '2026-11-08 17:04:00', 0, 0, 6),
  (497, 497, '2026-11-08 17:18:00', 0, 0, 36),
  (498, 498, '2026-11-09 06:36:00', 0, 0, 12),
  (499, 499, '2026-11-09 06:31:00', 0, 0, 11),
  (500, 500, '2026-11-09 18:17:00', 0, 0, 16),
  (501, 501, '2026-11-09 18:06:00', 0, 0, 12),
  (502, 502, '2026-11-09 18:18:00', 0, 0, 16),
  (503, 503, '2026-11-09 16:16:00', 0, 0, 24),
  (504, 504, '2026-11-09 07:47:00', 0, 0, 26),
  (505, 505, '2026-11-09 07:48:00', 0, 0, 26),
  (506, 506, '2026-11-09 07:47:00', 0, 0, 26),
  (507, 507, '2026-11-09 18:07:00', 0, 0, 26),
  (508, 508, '2026-11-09 18:07:00', 0, 0, 26),
  (509, 509, '2026-11-09 09:31:00', 0, 0, 27),
  (510, 510, '2026-11-09 07:23:00', 0, 0, 30),
  (511, 511, '2026-11-09 07:03:00', 0, 0, 29),
  (512, 512, '2026-11-09 07:01:00', 0, 0, 29),
  (513, 513, '2026-11-09 16:55:00', 0, 0, 34),
  (514, 514, '2026-11-09 17:04:00', 0, 0, 6),
  (515, 515, '2026-11-09 16:55:00', 0, 0, 34),
  (516, 516, '2026-11-09 06:40:00', 0, 0, 37),
  (517, 517, '2026-11-10 06:53:00', 0, 0, 18),
  (518, 518, '2026-11-10 06:48:00', 0, 0, 16),
  (519, 519, '2026-11-10 06:38:00', 0, 0, 13),
  (520, 520, '2026-11-10 18:20:00', 0, 0, 17),
  (521, 521, '2026-11-10 07:17:00', 0, 0, 24),
  (522, 522, '2026-11-10 16:11:00', 0, 0, 22),
  (523, 523, '2026-11-10 07:21:00', 0, 0, 30),
  (524, 524, '2026-11-10 16:31:00', 0, 0, 30),
  (525, 525, '2026-11-10 06:47:00', 0, 0, 33),
  (526, 526, '2026-11-10 07:03:00', 0, 0, 6),
  (527, 527, '2026-11-10 06:26:00', 0, 0, 35),
  (528, 528, '2026-11-10 06:40:00', 0, 0, 37),
  (529, 529, '2026-11-10 17:11:00', 0, 0, 35),
  (530, 530, '2026-11-11 06:31:00', 0, 0, 11),
  (531, 531, '2026-11-11 06:33:00', 0, 0, 11),
  (532, 532, '2026-11-11 06:21:00', 0, 0, 7),
  (533, 533, '2026-11-11 17:49:00', 0, 0, 7),
  (534, 534, '2026-11-11 18:20:00', 0, 0, 17),
  (535, 535, '2026-11-11 17:43:00', 0, 0, 5),
  (536, 536, '2026-11-11 07:48:00', 0, 0, 26),
  (537, 537, '2026-11-11 07:48:00', 0, 0, 26),
  (538, 538, '2026-11-11 18:06:00', 0, 0, 26),
  (539, 539, '2026-11-11 18:07:00', 0, 0, 26),
  (540, 540, '2026-11-11 18:06:00', 0, 0, 26),
  (541, 541, '2026-11-11 09:31:00', 0, 0, 27),
  (542, 542, '2026-11-11 16:12:00', 0, 0, 29),
  (543, 543, '2026-11-11 07:05:00', 0, 0, 6),
  (544, 544, '2026-11-11 06:49:00', 0, 0, 33),
  (545, 545, '2026-11-11 16:40:00', 0, 0, 32),
  (546, 546, '2026-11-11 16:39:00', 0, 0, 32),
  (547, 547, '2026-11-11 16:55:00', 0, 0, 34),
  (548, 548, '2026-11-11 06:41:00', 0, 0, 37),
  (549, 549, '2026-11-11 06:42:00', 0, 0, 37),
  (550, 550, '2026-11-12 06:26:00', 0, 0, 9),
  (551, 551, '2026-11-12 06:32:00', 0, 0, 11),
  (552, 552, '2026-11-12 06:48:00', 0, 0, 16),
  (553, 553, '2026-11-12 18:11:00', 0, 0, 14),
  (554, 554, '2026-11-12 17:58:00', 0, 0, 10),
  (555, 555, '2026-11-12 17:59:00', 0, 0, 10),
  (556, 556, '2026-11-12 07:12:00', 0, 0, 22),
  (557, 557, '2026-11-12 16:18:00', 0, 0, 24),
  (558, 558, '2026-11-12 16:12:00', 0, 0, 29),
  (559, 559, '2026-11-12 16:12:00', 0, 0, 29),
  (560, 560, '2026-11-12 16:33:00', 0, 0, 30),
  (561, 561, '2026-11-12 06:56:00', 0, 0, 34),
  (562, 562, '2026-11-12 06:55:00', 0, 0, 34),
  (563, 563, '2026-11-12 17:03:00', 0, 0, 6),
  (564, 564, '2026-11-12 17:04:00', 0, 0, 6),
  (565, 565, '2026-11-12 17:03:00', 0, 0, 6),
  (566, 566, '2026-11-12 17:25:00', 0, 0, 37),
  (567, 567, '2026-11-13 06:28:00', 0, 0, 10),
  (568, 568, '2026-11-13 06:04:00', 0, 0, 2),
  (569, 569, '2026-11-13 06:51:00', 0, 0, 17),
  (570, 570, '2026-11-13 06:42:00', 0, 0, 14),
  (571, 571, '2026-11-13 18:19:00', 0, 0, 17),
  (572, 572, '2026-11-13 18:08:00', 0, 0, 13),
  (573, 573, '2026-11-13 07:16:00', 0, 0, 24),
  (574, 574, '2026-11-13 07:47:00', 0, 0, 26),
  (575, 575, '2026-11-13 07:46:00', 0, 0, 26),
  (576, 576, '2026-11-13 09:33:00', 0, 0, 27),
  (577, 577, '2026-11-13 07:04:00', 0, 0, 6),
  (578, 578, '2026-11-13 17:05:00', 0, 0, 6),
  (579, 579, '2026-11-13 16:48:00', 0, 0, 33),
  (580, 580, '2026-11-13 17:25:00', 0, 0, 37),
  (581, 581, '2026-11-13 17:19:00', 0, 0, 36),
  (582, 582, '2026-11-14 06:36:00', 0, 0, 12),
  (583, 583, '2026-11-14 18:24:00', 0, 0, 18),
  (584, 584, '2026-11-14 18:13:00', 0, 0, 15),
  (585, 585, '2026-11-14 07:48:00', 0, 0, 26),
  (586, 586, '2026-11-14 06:57:00', 0, 0, 34),
  (587, 587, '2026-11-14 16:57:00', 0, 0, 34),
  (588, 588, '2026-11-15 06:08:00', 0, 0, 3),
  (589, 589, '2026-11-15 17:48:00', 0, 0, 6),
  (590, 590, '2026-11-15 07:48:00', 0, 0, 26),
  (591, 591, '2026-11-15 07:23:00', 0, 0, 30),
  (592, 592, '2026-11-15 16:33:00', 0, 0, 30),
  (593, 593, '2026-11-15 06:24:00', 0, 0, 35),
  (594, 594, '2026-11-15 17:25:00', 0, 0, 37),
  (595, 595, '2026-11-16 06:47:00', 0, 0, 16),
  (596, 596, '2026-11-16 06:54:00', 0, 0, 18),
  (597, 597, '2026-11-16 06:47:00', 0, 0, 16),
  (598, 598, '2026-11-16 06:45:00', 0, 0, 15),
  (599, 599, '2026-11-16 18:09:00', 0, 0, 13),
  (600, 600, '2026-11-16 17:44:00', 0, 0, 5),
  (601, 601, '2026-11-16 07:18:00', 0, 0, 24),
  (602, 602, '2026-11-16 16:15:00', 0, 0, 23),
  (603, 603, '2026-11-16 18:06:00', 0, 0, 26),
  (604, 604, '2026-11-16 09:31:00', 0, 0, 27),
  (605, 605, '2026-11-16 09:31:00', 0, 0, 27),
  (606, 606, '2026-11-16 07:22:00', 0, 0, 30),
  (607, 607, '2026-11-16 07:04:00', 0, 0, 6),
  (608, 608, '2026-11-16 17:27:00', 0, 0, 37),
  (609, 609, '2026-11-17 06:43:00', 0, 0, 15),
  (610, 610, '2026-11-17 06:50:00', 0, 0, 17),
  (611, 611, '2026-11-17 06:32:00', 0, 0, 11),
  (612, 612, '2026-11-17 06:06:00', 0, 0, 2),
  (613, 613, '2026-11-17 16:16:00', 0, 0, 24),
  (614, 614, '2026-11-17 16:08:00', 0, 0, 21),
  (615, 615, '2026-11-17 18:08:00', 0, 0, 26),
  (616, 616, '2026-11-17 18:07:00', 0, 0, 26),
  (617, 617, '2026-11-17 09:32:00', 0, 0, 27),
  (618, 618, '2026-11-17 16:33:00', 0, 0, 30),
  (619, 619, '2026-11-17 07:05:00', 0, 0, 6),
  (620, 620, '2026-11-17 06:56:00', 0, 0, 34),
  (621, 621, '2026-11-17 17:03:00', 0, 0, 6),
  (622, 622, '2026-11-17 16:48:00', 0, 0, 33),
  (623, 623, '2026-11-17 17:05:00', 0, 0, 6),
  (624, 624, '2026-11-17 16:56:00', 0, 0, 34),
  (625, 625, '2026-11-17 06:33:00', 0, 0, 36),
  (626, 626, '2026-11-17 06:33:00', 0, 0, 36),
  (627, 627, '2026-11-17 17:17:00', 0, 0, 36),
  (628, 628, '2026-11-18 06:11:00', 0, 0, 4),
  (629, 629, '2026-11-18 06:46:00', 0, 0, 16),
  (630, 630, '2026-11-18 06:40:00', 0, 0, 14),
  (631, 631, '2026-11-18 07:10:00', 0, 0, 22),
  (632, 632, '2026-11-18 16:16:00', 0, 0, 24),
  (633, 633, '2026-11-18 07:47:00', 0, 0, 26),
  (634, 634, '2026-11-18 07:48:00', 0, 0, 26),
  (635, 635, '2026-11-18 18:06:00', 0, 0, 26),
  (636, 636, '2026-11-18 09:32:00', 0, 0, 27),
  (637, 637, '2026-11-18 07:02:00', 0, 0, 29),
  (638, 638, '2026-11-18 07:04:00', 0, 0, 6),
  (639, 639, '2026-11-18 16:55:00', 0, 0, 34),
  (640, 640, '2026-11-19 18:08:00', 0, 0, 13),
  (641, 641, '2026-11-19 17:40:00', 0, 0, 4),
  (642, 642, '2026-11-19 18:17:00', 0, 0, 16),
  (643, 643, '2026-11-19 07:14:00', 0, 0, 23),
  (644, 644, '2026-11-19 16:16:00', 0, 0, 24),
  (645, 645, '2026-11-19 16:17:00', 0, 0, 24),
  (646, 646, '2026-11-19 07:46:00', 0, 0, 26),
  (647, 647, '2026-11-19 07:48:00', 0, 0, 26),
  (648, 648, '2026-11-19 06:55:00', 0, 0, 34),
  (649, 649, '2026-11-19 16:47:00', 0, 0, 33),
  (650, 650, '2026-11-19 17:04:00', 0, 0, 6),
  (651, 651, '2026-11-19 06:41:00', 0, 0, 37),
  (652, 652, '2026-11-19 06:41:00', 0, 0, 37),
  (653, 653, '2026-11-19 17:18:00', 0, 0, 36),
  (654, 654, '2026-11-20 06:18:00', 0, 0, 6),
  (655, 655, '2026-11-20 17:41:00', 0, 0, 4),
  (656, 656, '2026-11-20 17:56:00', 0, 0, 9),
  (657, 657, '2026-11-20 17:50:00', 0, 0, 7),
  (658, 658, '2026-11-20 18:06:00', 0, 0, 26),
  (659, 659, '2026-11-20 07:01:00', 0, 0, 29),
  (660, 660, '2026-11-20 16:57:00', 0, 0, 34),
  (661, 661, '2026-11-20 06:41:00', 0, 0, 37),
  (662, 662, '2026-11-20 17:25:00', 0, 0, 37),
  (663, 663, '2026-11-21 18:05:00', 0, 0, 12),
  (664, 664, '2026-11-21 17:47:00', 0, 0, 6),
  (665, 665, '2026-11-21 09:31:00', 0, 0, 27),
  (666, 666, '2026-11-21 07:23:00', 0, 0, 30),
  (667, 667, '2026-11-21 07:02:00', 0, 0, 29),
  (668, 668, '2026-11-21 17:04:00', 0, 0, 6),
  (669, 669, '2026-11-22 06:53:00', 0, 0, 18),
  (670, 670, '2026-11-22 06:37:00', 0, 0, 13),
  (671, 671, '2026-11-22 17:56:00', 0, 0, 9),
  (672, 672, '2026-11-22 07:48:00', 0, 0, 26),
  (673, 673, '2026-11-22 07:46:00', 0, 0, 26),
  (674, 674, '2026-11-22 18:06:00', 0, 0, 26),
  (675, 675, '2026-11-22 18:06:00', 0, 0, 26),
  (676, 676, '2026-11-22 18:07:00', 0, 0, 26),
  (677, 677, '2026-11-22 09:32:00', 0, 0, 27),
  (678, 678, '2026-11-22 16:32:00', 0, 0, 30),
  (679, 679, '2026-11-22 16:32:00', 0, 0, 30),
  (680, 680, '2026-11-22 07:05:00', 0, 0, 6),
  (681, 681, '2026-11-22 17:05:00', 0, 0, 6),
  (682, 682, '2026-11-22 16:47:00', 0, 0, 33),
  (683, 683, '2026-11-22 06:34:00', 0, 0, 36),
  (684, 684, '2026-11-22 17:17:00', 0, 0, 36),
  (685, 685, '2026-11-22 17:19:00', 0, 0, 36),
  (686, 686, '2026-11-23 06:52:00', 0, 0, 18),
  (687, 687, '2026-11-23 06:29:00', 0, 0, 10),
  (688, 688, '2026-11-23 17:41:00', 0, 0, 4),
  (689, 689, '2026-11-23 17:38:00', 0, 0, 3),
  (690, 690, '2026-11-23 18:12:00', 0, 0, 14),
  (691, 691, '2026-11-23 07:15:00', 0, 0, 23),
  (692, 692, '2026-11-23 16:08:00', 0, 0, 21),
  (693, 693, '2026-11-23 07:47:00', 0, 0, 26),
  (694, 694, '2026-11-23 07:47:00', 0, 0, 26),
  (695, 695, '2026-11-23 07:48:00', 0, 0, 26),
  (696, 696, '2026-11-23 09:31:00', 0, 0, 27),
  (697, 697, '2026-11-23 07:05:00', 0, 0, 6),
  (698, 698, '2026-11-23 07:05:00', 0, 0, 6),
  (699, 699, '2026-11-23 17:04:00', 0, 0, 6),
  (700, 700, '2026-11-23 16:49:00', 0, 0, 33),
  (701, 701, '2026-11-23 06:32:00', 0, 0, 36),
  (702, 702, '2026-11-23 06:40:00', 0, 0, 37),
  (703, 703, '2026-11-24 06:44:00', 0, 0, 15),
  (704, 704, '2026-11-24 17:58:00', 0, 0, 10),
  (705, 705, '2026-11-24 18:04:00', 0, 0, 12),
  (706, 706, '2026-11-24 18:24:00', 0, 0, 18),
  (707, 707, '2026-11-24 17:39:00', 0, 0, 3),
  (708, 708, '2026-11-24 07:18:00', 0, 0, 24),
  (709, 709, '2026-11-24 16:16:00', 0, 0, 24),
  (710, 710, '2026-11-24 07:46:00', 0, 0, 26),
  (711, 711, '2026-11-24 06:57:00', 0, 0, 34),
  (712, 712, '2026-11-24 07:05:00', 0, 0, 6),
  (713, 713, '2026-11-24 16:56:00', 0, 0, 34),
  (714, 714, '2026-11-24 16:39:00', 0, 0, 32),
  (715, 715, '2026-11-24 17:05:00', 0, 0, 6),
  (716, 716, '2026-11-24 06:41:00', 0, 0, 37),
  (717, 717, '2026-11-24 06:41:00', 0, 0, 37),
  (718, 718, '2026-11-24 17:25:00', 0, 0, 37);

-- Delridge stop closed for construction (see outage 13)

UPDATE `Stops` SET `availability` = 0, `condition` = 'Under Repair' WHERE `idStops` = 34;

-- =====================================================================
-- 4. SCENARIOS (7)
-- =====================================================================

-- ---------------------------------------------------------------------
-- S1. Check Available Routes
--     A passenger checks routes without buying a ticket. Filter by transit
--     type (NULL = any), a stop the route has to pass through, and a time
--     window. Shows each upcoming trip, where the stop is on the route, and
--     the other routes you can transfer to at that stop.
-- ---------------------------------------------------------------------
SET @mode     = NULL;                          -- 'Rail' / 'Ferry' / 'Bus' / NULL = any
SET @stopName = 'Westlake Station';
SET @fromTime = '2026-11-26 06:00:00';
SET @toTime   = '2026-11-26 18:00:00';

SELECT  r.routeNumber,
        tt.name                                AS transitType,
        CAST(rs.stopSequence AS UNSIGNED)      AS stopPositionOnRoute,
        (SELECT COUNT(*) FROM Routes_has_Stops x WHERE x.idRoutes = r.idRoutes) AS totalStops,
        t.idTripScheduler                      AS tripId,
        t.departureTime,
        t.arrivalTime,
        so.stationName                         AS origin,
        sd.stationName                         AS destination,
        (SELECT GROUP_CONCAT(r2.routeNumber ORDER BY r2.routeNumber SEPARATOR ', ')
           FROM Routes_has_Stops rs2 JOIN Routes r2 ON r2.idRoutes = rs2.idRoutes
          WHERE rs2.idStops = rs.idStops AND r2.idRoutes <> r.idRoutes
            AND r2.status = 'Active')          AS transferTo
FROM Routes r
JOIN Routes_has_Stops rs ON rs.idRoutes        = r.idRoutes
JOIN Stops  s            ON s.idStops          = rs.idStops
JOIN TripScheduler t     ON t.idRoutes         = r.idRoutes
JOIN Vehicle v           ON v.idVehicle        = t.idVehicle
JOIN TransitType tt      ON tt.idTransitType   = v.idTransitType
JOIN Stops so            ON so.idStops         = r.originStopId
JOIN Stops sd            ON sd.idStops         = r.destinationStopId
WHERE r.status = 'Active'
  AND s.stationName = @stopName
  AND (@mode IS NULL OR tt.transitType = @mode)
  AND t.departureTime BETWEEN @fromTime AND @toTime
ORDER BY t.departureTime;

-- ---------------------------------------------------------------------
-- S2. Buy Spare Parts
--     A mechanic looks a part up by name, sees what's in stock and how much
--     was used this year, then orders more. quantity and quantityLastBought
--     are updated.
-- ---------------------------------------------------------------------
SET @partSearch = '%Brake%';
SET @buyPart    = 1;          -- Brake Pad Set
SET @buyQty     = 12;
SET @today      = '2026-11-25';

-- (a) look up the part
SELECT  p.idParts, p.name, p.cost, p.quantity AS inStock, p.quantityLastBought,
        COALESCE(SUM(CASE WHEN YEAR(m.dateAssigned) = YEAR(@today) THEN tp.quantityUsed END), 0) AS usedThisYear
FROM Parts p
LEFT JOIN MaintenanceTask_has_Parts tp ON tp.Parts_idParts = p.idParts
LEFT JOIN MaintenanceTask m            ON m.idMaintenanceTask = tp.MaintenanceTask_idMaintenanceTask
WHERE p.name LIKE @partSearch
GROUP BY p.idParts, p.name, p.cost, p.quantity, p.quantityLastBought;

-- (b) place the order
UPDATE Parts
   SET quantity           = quantity + @buyQty,
       quantityLastBought = @buyQty
 WHERE idParts = @buyPart;

-- (c) confirm
SELECT idParts, name, quantity AS inStock, quantityLastBought, ROUND(@buyQty * cost, 2) AS orderCost
FROM Parts WHERE idParts = @buyPart;

-- ---------------------------------------------------------------------
-- S3. Find a Stop
--     (a) search a stop by name and see every route that serves it
--     (b) pick a route and walk through all of its stops in order
-- ---------------------------------------------------------------------
SET @stopSearch = '%Burien%';
SET @routeNo    = 'H Line';

SELECT  s.stationName, s.latitude, s.longitude,
        IF(s.availability = 1, 'Open', 'Closed') AS availability,
        s.`condition`, s.transitTerrain,
        r.routeNumber, r.status AS routeStatus
FROM Stops s
JOIN Routes_has_Stops rs ON rs.idStops  = s.idStops
JOIN Routes r            ON r.idRoutes  = rs.idRoutes
WHERE s.stationName LIKE @stopSearch
ORDER BY s.stationName, r.routeNumber;

SELECT  CAST(rs.stopSequence AS UNSIGNED)        AS stopOrder,
        s.stationName,
        IF(s.availability = 1, 'Open', 'Closed') AS availability,
        s.`condition`,
        (SELECT GROUP_CONCAT(r2.routeNumber SEPARATOR ', ')
           FROM Routes_has_Stops x JOIN Routes r2 ON r2.idRoutes = x.idRoutes
          WHERE x.idStops = s.idStops AND r2.idRoutes <> r.idRoutes) AS alsoServedBy,
        (SELECT COUNT(*) FROM Vehicle v WHERE v.currentStopId = s.idStops) AS vehiclesHereNow
FROM Routes r
JOIN Routes_has_Stops rs ON rs.idRoutes = r.idRoutes
JOIN Stops s             ON s.idStops   = rs.idStops
WHERE r.routeNumber = @routeNo
ORDER BY stopOrder;

-- ---------------------------------------------------------------------
-- S4. Purchase a Ticket
--     The passenger picks a start stop, a destination and a trip. The trigger
--     (BL-5) checks both stops are on the route, in order and open, and that
--     the trip isn't full. The fare is base fare + $0.25 per stop (BL-1).
-- ---------------------------------------------------------------------
SET @passenger = 13;
SET @startStop = (SELECT idStops FROM Stops WHERE stationName = 'Westlake Station');
SET @endStop   = (SELECT idStops FROM Stops WHERE stationName = 'SeaTac/Airport Station');
SET @tripId    = (SELECT t.idTripScheduler FROM TripScheduler t JOIN Routes r ON r.idRoutes = t.idRoutes
                   WHERE r.routeNumber = '1 Line' AND t.departureTime > '2026-11-26 00:00:00'
                   ORDER BY t.departureTime LIMIT 1);
SET @newTicket = (SELECT COALESCE(MAX(idTicket), 0) + 1 FROM Ticket);

INSERT INTO Ticket (idTicket, idPassenger, idTripScheduler, startStopId, endStopId, purchaseTime, expirationTime)
VALUES (@newTicket, @passenger, @tripId, @startStop, @endStop, '2026-11-25 18:30:00', NULL);   -- expiration set by trigger

SELECT  tk.idTicket, CONCAT(p.firstName, ' ', p.lastName) AS passenger,
        r.routeNumber, t.departureTime,
        s1.stationName AS fromStop, s2.stationName AS toStop,
        fn_stop_position(r.idRoutes, tk.endStopId) - fn_stop_position(r.idRoutes, tk.startStopId) AS stops,
        fn_fare(tk.idTripScheduler, tk.startStopId, tk.endStopId, 0) AS fare,
        tk.purchaseTime, tk.expirationTime
FROM Ticket tk
JOIN Passenger p      ON p.idPassenger      = tk.idPassenger
JOIN TripScheduler t  ON t.idTripScheduler  = tk.idTripScheduler
JOIN Routes r         ON r.idRoutes         = t.idRoutes
JOIN Stops s1         ON s1.idStops         = tk.startStopId
JOIN Stops s2         ON s2.idStops         = tk.endStopId
WHERE tk.idTicket = @newTicket;

-- Rejected example (uncomment to see BL-5 fire): Bainbridge isn't on the 1 Line
-- INSERT INTO Ticket (idTicket, idPassenger, idTripScheduler, startStopId, endStopId, purchaseTime)
-- VALUES (@newTicket + 1, 13, @tripId, @startStop,
--         (SELECT idStops FROM Stops WHERE stationName = 'Bainbridge Island Terminal'), '2026-11-25 18:31:00');

-- ---------------------------------------------------------------------
-- S5. Find Available Mechanics (and assign one to a task)
--     For an open task, list crew who are available, have the specialty the
--     task needs and aren't on another shift at the same time. Least busy crew
--     this year first. Then put the top one on the task's maintenance shift
--     (BL-10 checks the assignment again).
-- ---------------------------------------------------------------------
SET @task  = (SELECT idMaintenanceTask FROM MaintenanceTask
               WHERE dateCompleted IS NULL AND issue = 'Pantograph arcing' LIMIT 1);
SET @shift = (SELECT idShiftAssignment FROM ShiftAssignment WHERE idMaintenanceTask = @task LIMIT 1);

SELECT  m.idMaintenanceTask, m.issue, m.requiredSpecialty, m.priority, m.dateAssigned,
        v.idVehicle, v.model, tt.name AS transitType,
        IF(fn_out_of_service(v.idVehicle, '2026-11-25 12:00:00'), 'Out of service', 'In service') AS vehicleStatus,
        s.shiftStart, s.shiftEnd
FROM MaintenanceTask m
JOIN Vehicle v          ON v.idVehicle = m.idVehicle
JOIN TransitType tt     ON tt.idTransitType = v.idTransitType
JOIN ShiftAssignment s  ON s.idShiftAssignment = @shift
WHERE m.idMaintenanceTask = @task;

SELECT  c.idMaintenanceCrew, CONCAT(c.firstName, ' ', c.lastName) AS mechanic, c.specialty,
        (SELECT COUNT(*) FROM MaintenanceCrew_has_ShiftAssignment x
           JOIN ShiftAssignment s2 ON s2.idShiftAssignment = x.idShiftAssignment
          WHERE x.idMaintenanceCrew = c.idMaintenanceCrew AND YEAR(s2.shiftStart) = 2026) AS shiftsThisYear
FROM MaintenanceCrew c
JOIN MaintenanceTask m ON m.idMaintenanceTask = @task
JOIN ShiftAssignment s ON s.idShiftAssignment = @shift
WHERE c.availability = 1
  AND c.specialty = m.requiredSpecialty
  AND NOT EXISTS (SELECT 1 FROM MaintenanceCrew_has_ShiftAssignment x
                    JOIN ShiftAssignment s2 ON s2.idShiftAssignment = x.idShiftAssignment
                   WHERE x.idMaintenanceCrew = c.idMaintenanceCrew
                     AND s2.shiftStart < s.shiftEnd AND s2.shiftEnd > s.shiftStart)
ORDER BY shiftsThisYear, c.idMaintenanceCrew;

-- assign the least busy one
INSERT INTO MaintenanceCrew_has_ShiftAssignment (idMaintenanceCrew, idShiftAssignment, assignedTime)
SELECT  c.idMaintenanceCrew, @shift, '2026-11-25 08:15:00'
FROM MaintenanceCrew c
JOIN MaintenanceTask m ON m.idMaintenanceTask = @task
JOIN ShiftAssignment s ON s.idShiftAssignment = @shift
WHERE c.availability = 1 AND c.specialty = m.requiredSpecialty
  AND NOT EXISTS (SELECT 1 FROM MaintenanceCrew_has_ShiftAssignment x
                    JOIN ShiftAssignment s2 ON s2.idShiftAssignment = x.idShiftAssignment
                   WHERE x.idMaintenanceCrew = c.idMaintenanceCrew
                     AND s2.shiftStart < s.shiftEnd AND s2.shiftEnd > s.shiftStart)
ORDER BY (SELECT COUNT(*) FROM MaintenanceCrew_has_ShiftAssignment x
            JOIN ShiftAssignment s2 ON s2.idShiftAssignment = x.idShiftAssignment
           WHERE x.idMaintenanceCrew = c.idMaintenanceCrew AND YEAR(s2.shiftStart) = 2026),
         c.idMaintenanceCrew
LIMIT 1;

SELECT  x.idShiftAssignment, CONCAT(c.firstName, ' ', c.lastName) AS mechanic, c.specialty, x.assignedTime,
        CONCAT(o.firstName, ' ', o.lastName) AS yardOperator
FROM MaintenanceCrew_has_ShiftAssignment x
JOIN MaintenanceCrew c  ON c.idMaintenanceCrew = x.idMaintenanceCrew
JOIN ShiftAssignment s  ON s.idShiftAssignment = x.idShiftAssignment
JOIN Operator o         ON o.idOperator        = s.idOperator
WHERE x.idShiftAssignment = @shift;

-- ---------------------------------------------------------------------
-- S6. Purchase a Transit Card (then ride with it)
--     A new passenger signs up and buys a card. Only one valid card per
--     passenger (BL-6). They tap in and tap out on the next 1 Line trip; the
--     trigger works out the fare with the card discount (BL-1, BL-7, BL-8).
-- ---------------------------------------------------------------------
INSERT INTO Passenger (firstName, lastName, phoneNumber) VALUES ('Avery', 'Nguyen', '253-555-0445');
SET @newPax  = LAST_INSERT_ID();
SET @newCard = (SELECT MAX(cardNumber) + 1 FROM TransitCard);

INSERT INTO TransitCard (cardNumber, idPassenger, purchaseTime, discount, cardValid)
VALUES (@newCard, @newPax, '2026-11-25 17:00:00', 0.10, 1);

SET @rideTrip = (SELECT t.idTripScheduler FROM TripScheduler t JOIN Routes r ON r.idRoutes = t.idRoutes
                  WHERE r.routeNumber = '1 Line' AND t.departureTime > '2026-11-26 00:00:00'
                  ORDER BY t.departureTime LIMIT 1);
SET @tapIn  = (SELECT MAX(idTapIn) + 1 FROM TapIn);
SET @tapOut = (SELECT MAX(idTapOut) + 1 FROM TapOut);

INSERT INTO TapIn (idTapIn, tapInTime, idCardNumber, idTicket, idStartStop, idTripScheduler)
SELECT @tapIn, t.departureTime + INTERVAL 45 MINUTE, @newCard, NULL,
       (SELECT idStops FROM Stops WHERE stationName = 'Tukwila Intl Blvd Station'), t.idTripScheduler
FROM TripScheduler t WHERE t.idTripScheduler = @rideTrip;

INSERT INTO TapOut (idTapOut, idTapIn, tabOutTime, distanceCharge, finalFare, idEndStop)
SELECT @tapOut, @tapIn, t.departureTime + INTERVAL 51 MINUTE, 0, 0,          -- fare filled in by trigger
       (SELECT idStops FROM Stops WHERE stationName = 'Angle Lake Station')
FROM TripScheduler t WHERE t.idTripScheduler = @rideTrip;

SELECT  c.cardNumber, CONCAT(p.firstName, ' ', p.lastName) AS passenger, c.discount,
        s1.stationName AS tappedIn, i.tapInTime, s2.stationName AS tappedOut, o.tabOutTime,
        o.distanceCharge, o.finalFare
FROM TransitCard c
JOIN Passenger p ON p.idPassenger  = c.idPassenger
JOIN TapIn  i    ON i.idCardNumber = c.cardNumber
JOIN TapOut o    ON o.idTapIn      = i.idTapIn
JOIN Stops s1    ON s1.idStops     = i.idStartStop
JOIN Stops s2    ON s2.idStops     = o.idEndStop
WHERE c.cardNumber = @newCard;

-- Rejected example (uncomment to see BL-6 fire): a second valid card for the same passenger
-- INSERT INTO TransitCard (cardNumber, idPassenger, purchaseTime, discount, cardValid)
-- VALUES (@newCard + 1, @newPax, '2026-11-25 17:05:00', 0, 1);

-- ---------------------------------------------------------------------
-- S7. Check Transit Type
--     Search a transit type by name; see the agency, its hub stop, the routes
--     its vehicles run and how many of its vehicles are in service right now.
-- ---------------------------------------------------------------------
SET @typeSearch = '%Ferr%';
SET @now        = '2026-11-25 12:00:00';

SELECT  tt.name, tt.transitType, tt.operatorAgency, tt.description,
        hub.stationName AS hubStop,
        (SELECT GROUP_CONCAT(DISTINCT r.routeNumber ORDER BY r.routeNumber SEPARATOR ', ')
           FROM TripScheduler t JOIN Vehicle v ON v.idVehicle = t.idVehicle
           JOIN Routes r ON r.idRoutes = t.idRoutes
          WHERE v.idTransitType = tt.idTransitType)                          AS routes,
        (SELECT COUNT(*) FROM Vehicle v WHERE v.idTransitType = tt.idTransitType) AS vehicles,
        (SELECT COUNT(*) FROM Vehicle v WHERE v.idTransitType = tt.idTransitType
            AND NOT fn_out_of_service(v.idVehicle, @now))                     AS vehiclesInService
FROM TransitType tt
JOIN Stops hub ON hub.idStops = tt.Stops_idStops
WHERE tt.name LIKE @typeSearch OR tt.transitType LIKE @typeSearch OR tt.description LIKE @typeSearch;


-- =====================================================================
-- 5. ANALYTICAL QUERIES (5)
-- =====================================================================

-- ---------------------------------------------------------------------
-- Q1. Operational availability per vehicle for a month
--     Availability % = days in the month the vehicle was NOT out of service
--     (out of service = an open priority-1 task, BL-2). Also shows days in the
--     shop for any task, services done and service cost that month.
--     A recursive calendar keeps overlapping tasks from being counted twice.
-- ---------------------------------------------------------------------
SET @monthStart = '2025-12-01';

WITH RECURSIVE cal AS (
        SELECT CAST(@monthStart AS DATE) AS d
        UNION ALL
        SELECT d + INTERVAL 1 DAY FROM cal WHERE d < LAST_DAY(@monthStart)
),
vehicle_days AS (
        SELECT  m.idVehicle,
                COUNT(DISTINCT CASE WHEN m.priority = 1 THEN c.d END) AS daysOutOfService,
                COUNT(DISTINCT c.d)                                    AS daysInShop
        FROM MaintenanceTask m
        JOIN cal c ON c.d BETWEEN DATE(m.dateAssigned)
                              AND COALESCE(DATE(m.dateCompleted), LAST_DAY(@monthStart))
        GROUP BY m.idVehicle
),
services AS (
        SELECT idVehicle, COUNT(*) AS servicesDone, SUM(serviceCost) AS serviceCost
        FROM VehicleServiceHistory
        WHERE serviceDate >= @monthStart AND serviceDate < LAST_DAY(@monthStart) + INTERVAL 1 DAY
        GROUP BY idVehicle
)
SELECT  v.idVehicle, v.model, tt.name AS transitType,
        DAY(LAST_DAY(@monthStart))               AS daysInMonth,
        COALESCE(vd.daysOutOfService, 0)         AS daysOutOfService,
        COALESCE(vd.daysInShop, 0)               AS daysInShop,
        ROUND(100 * (DAY(LAST_DAY(@monthStart)) - COALESCE(vd.daysOutOfService, 0))
                  /  DAY(LAST_DAY(@monthStart)), 1) AS availabilityPct,
        COALESCE(s.servicesDone, 0)              AS servicesDone,
        COALESCE(s.serviceCost, 0)               AS serviceCost
FROM Vehicle v
JOIN TransitType tt        ON tt.idTransitType = v.idTransitType
LEFT JOIN vehicle_days vd  ON vd.idVehicle     = v.idVehicle
LEFT JOIN services s       ON s.idVehicle      = v.idVehicle
ORDER BY availabilityPct, daysInShop DESC, v.idVehicle;

-- ---------------------------------------------------------------------
-- Q2. Stops traveled by card vs. by ticket, per week, per transit type
--     Weekly ridership volume (in stops traveled) split by how people paid,
--     and what share of it was on cards. Last 8 weeks.
-- ---------------------------------------------------------------------
SET @weeksBack = 8;
SET @asOf      = '2026-11-25';

WITH rides AS (
        SELECT  tt.transitType,
                DATE(i.tapInTime) - INTERVAL WEEKDAY(i.tapInTime) DAY AS weekStart,
                IF(i.idCardNumber IS NOT NULL, 'card', 'ticket')      AS paidWith,
                fn_stop_position(t.idRoutes, o.idEndStop)
                  - fn_stop_position(t.idRoutes, i.idStartStop)       AS stopsTraveled
        FROM TapOut o
        JOIN TapIn i          ON i.idTapIn         = o.idTapIn
        JOIN TripScheduler t  ON t.idTripScheduler = i.idTripScheduler
        JOIN Vehicle v        ON v.idVehicle       = t.idVehicle
        JOIN TransitType tt   ON tt.idTransitType  = v.idTransitType
        WHERE i.tapInTime >= @asOf - INTERVAL @weeksBack WEEK AND i.tapInTime < @asOf
)
SELECT  weekStart, transitType,
        SUM(paidWith = 'card')                                   AS cardRides,
        SUM(paidWith = 'ticket')                                 AS ticketRides,
        SUM(CASE WHEN paidWith = 'card'   THEN stopsTraveled ELSE 0 END) AS cardStops,
        SUM(CASE WHEN paidWith = 'ticket' THEN stopsTraveled ELSE 0 END) AS ticketStops,
        ROUND(100 * SUM(CASE WHEN paidWith = 'card' THEN stopsTraveled ELSE 0 END)
                  / SUM(stopsTraveled), 1)                       AS cardSharePct
FROM rides
GROUP BY weekStart, transitType
ORDER BY weekStart, transitType;

-- ---------------------------------------------------------------------
-- Q3. Average ride distance per route + most popular routes and stops
--     Distance uses the stops' latitude/longitude: each segment between two
--     stops in a row is measured with ST_Distance_Sphere, and a ride's
--     distance is the sum of the segments between its tap in and tap out.
--     (a) per route: rides, average miles and stops per ride, share of the
--         route ridden, popularity rank
--     (b) per stop: tap ins + tap outs, routes serving it, rank
-- ---------------------------------------------------------------------
WITH seq AS (
        SELECT  rs.idRoutes, CAST(rs.stopSequence AS UNSIGNED) AS pos, s.latitude, s.longitude
        FROM Routes_has_Stops rs JOIN Stops s ON s.idStops = rs.idStops
),
segs AS (   -- miles from the previous stop, then running total from the origin
        SELECT  idRoutes, pos,
                SUM(COALESCE(ST_Distance_Sphere(POINT(longitude, latitude), POINT(prevLon, prevLat)), 0) / 1609.344)
                    OVER (PARTITION BY idRoutes ORDER BY pos) AS milesFromOrigin
        FROM (SELECT seq.*, LAG(longitude) OVER w AS prevLon, LAG(latitude) OVER w AS prevLat
              FROM seq WINDOW w AS (PARTITION BY idRoutes ORDER BY pos)) x
),
ride AS (
        SELECT  t.idRoutes,
                e.milesFromOrigin - b.milesFromOrigin AS miles,
                e.pos - b.pos                         AS stops
        FROM TapOut o
        JOIN TapIn i          ON i.idTapIn         = o.idTapIn
        JOIN TripScheduler t  ON t.idTripScheduler = i.idTripScheduler
        JOIN segs b ON b.idRoutes = t.idRoutes AND b.pos = fn_stop_position(t.idRoutes, i.idStartStop)
        JOIN segs e ON e.idRoutes = t.idRoutes AND e.pos = fn_stop_position(t.idRoutes, o.idEndStop)
)
SELECT  r.routeNumber,
        COUNT(*)                                   AS rides,
        ROUND(AVG(ride.miles), 2)                  AS avgMilesPerRide,
        ROUND(AVG(ride.stops), 2)                  AS avgStopsPerRide,
        ROUND(MAX(len.routeMiles), 2)              AS routeLengthMiles,
        ROUND(100 * AVG(ride.miles) / MAX(len.routeMiles), 1) AS avgPctOfRouteRidden,
        RANK() OVER (ORDER BY COUNT(*) DESC)       AS popularityRank
FROM ride
JOIN Routes r ON r.idRoutes = ride.idRoutes
JOIN (SELECT idRoutes, MAX(milesFromOrigin) AS routeMiles FROM segs GROUP BY idRoutes) len
     ON len.idRoutes = r.idRoutes
GROUP BY r.idRoutes, r.routeNumber
ORDER BY popularityRank;

WITH taps AS (
        SELECT idStartStop AS idStops, 1 AS tapIn, 0 AS tapOut FROM TapIn
        UNION ALL
        SELECT idEndStop,              0,          1           FROM TapOut
)
SELECT  s.stationName,
        SUM(tp.tapIn)                              AS tapIns,
        SUM(tp.tapOut)                             AS tapOuts,
        COUNT(*)                                   AS totalTaps,
        (SELECT COUNT(*) FROM Routes_has_Stops rs WHERE rs.idStops = s.idStops) AS routesServing,
        DENSE_RANK() OVER (ORDER BY COUNT(*) DESC) AS stopRank
FROM taps tp
JOIN Stops s ON s.idStops = tp.idStops
GROUP BY s.idStops, s.stationName
ORDER BY stopRank, s.stationName
LIMIT 10;

-- ---------------------------------------------------------------------
-- Q4. Spare-part availability by type of work vs. how fast it's being used,
--     and the service time of the tasks that used those parts in the last
--     year. A part's "type" is the specialty of the tasks that use it.
--     monthsOfSupply = units in stock / average units used per month.
-- ---------------------------------------------------------------------
SET @yearEnd = '2026-11-25';

WITH usage_by_part AS (
        SELECT  tp.Parts_idParts AS idParts, m.requiredSpecialty AS workType,
                SUM(tp.quantityUsed)                                   AS unitsUsed,
                COUNT(DISTINCT m.idMaintenanceTask)                    AS tasks,
                SUM(TIMESTAMPDIFF(HOUR, m.dateAssigned, m.dateCompleted)) AS taskHoursOpen
        FROM MaintenanceTask_has_Parts tp
        JOIN MaintenanceTask m ON m.idMaintenanceTask = tp.MaintenanceTask_idMaintenanceTask
        WHERE m.dateCompleted IS NOT NULL
          AND m.dateAssigned >= @yearEnd - INTERVAL 1 YEAR
        GROUP BY tp.Parts_idParts, m.requiredSpecialty
),
equipment AS (
        SELECT  m.requiredSpecialty AS workType,
                ROUND(SUM(TIME_TO_SEC(me.hoursUsed)) / 3600, 1) AS equipmentHours
        FROM MaintenanceEquipment_has_MaintenanceTask me
        JOIN MaintenanceTask m ON m.idMaintenanceTask = me.idMaintenanceTask
        WHERE m.dateAssigned >= @yearEnd - INTERVAL 1 YEAR
        GROUP BY m.requiredSpecialty
)
SELECT  u.workType,
        p.name                                            AS part,
        p.quantity                                        AS unitsInStock,
        u.unitsUsed                                       AS unitsUsedLastYear,
        ROUND(p.quantity / (u.unitsUsed / 12), 1)         AS monthsOfSupply,
        ROUND(p.quantity * p.cost, 2)                     AS stockValue,
        u.tasks                                           AS tasksThatUsedIt,
        ROUND(u.taskHoursOpen / 24, 1)                    AS serviceDaysOfThoseTasks,
        e.equipmentHours                                  AS equipmentHoursForWorkType,
        CASE WHEN p.quantity / (u.unitsUsed / 12) < 1 THEN 'Reorder now'
             WHEN p.quantity / (u.unitsUsed / 12) < 3 THEN 'Reorder soon'
             ELSE 'OK' END                                AS stockStatus
FROM usage_by_part u
JOIN Parts p          ON p.idParts  = u.idParts
LEFT JOIN equipment e ON e.workType = u.workType
ORDER BY u.workType, monthsOfSupply;

-- ---------------------------------------------------------------------
-- Q5. Average weekly passenger revenue per route, for each month in the
--     period, to spot changes in commuting. Revenue = finalFare of every
--     completed ride (card and ticket).
--     seasonalIndex > 1.00 = busier than that route's average month.
-- ---------------------------------------------------------------------
SET @periodStart = '2026-10-01';
SET @periodEnd   = '2026-11-24';

WITH monthly AS (
        SELECT  t.idRoutes,
                DATE_FORMAT(i.tapInTime, '%Y-%m-01')                     AS monthStart,
                SUM(CASE WHEN i.idCardNumber IS NOT NULL THEN o.finalFare ELSE 0 END) AS cardRevenue,
                SUM(CASE WHEN i.idTicket     IS NOT NULL THEN o.finalFare ELSE 0 END) AS ticketRevenue,
                SUM(o.finalFare)                                        AS totalRevenue,
                COUNT(*)                                                AS rides
        FROM TapOut o
        JOIN TapIn i          ON i.idTapIn         = o.idTapIn
        JOIN TripScheduler t  ON t.idTripScheduler = i.idTripScheduler
        WHERE i.tapInTime >= @periodStart AND i.tapInTime < @periodEnd + INTERVAL 1 DAY
        GROUP BY t.idRoutes, monthStart
),
weekly AS (
        SELECT m.*, m.totalRevenue / (DAY(LAST_DAY(m.monthStart)) / 7) AS avgWeekly FROM monthly m
)
SELECT  r.routeNumber,
        DATE_FORMAT(w.monthStart, '%Y-%m')                                    AS month,
        w.rides,
        ROUND(w.cardRevenue, 2)                                               AS cardRevenue,
        ROUND(w.ticketRevenue, 2)                                             AS ticketRevenue,
        ROUND(w.avgWeekly, 2)                                                 AS avgWeeklyRevenue,
        ROUND(w.avgWeekly / AVG(w.avgWeekly) OVER (PARTITION BY w.idRoutes), 2) AS seasonalIndex,
        RANK() OVER (PARTITION BY w.idRoutes ORDER BY w.avgWeekly DESC)       AS monthRankForRoute
FROM weekly w
JOIN Routes r ON r.idRoutes = w.idRoutes
ORDER BY r.routeNumber, w.monthStart;
