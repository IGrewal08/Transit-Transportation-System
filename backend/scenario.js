// The 7 scenarios from db/queries.sql, as API routes.
// SQL is the approved version; @variables became :named placeholders.
import { Router } from 'express';
import pool from './db.js';
import {
  validateRoute,
  validatePartSearch,
  validatePartPurchase,
  validateStopSearch,
  validateTicketPurchase,
  validateMechanicSearch,
  validateMechanicAssign,
  validateCardPurchase,
  validateCardRide,
  validateTransitType,
} from './middleware.js';

export const scenarioRouter = Router();

// runs fn(conn) inside one transaction on its own connection
async function withTransaction(fn) {
  const conn = await pool.getConnection();
  try {
    await conn.beginTransaction();
    const result = await fn(conn);
    await conn.commit();
    return result;
  } catch (err) {
    await conn.rollback();
    throw err;
  } finally {
    conn.release();
  }
}

class NotFound extends Error {
  constructor(message) {
    super(message);
    this.status = 404;
  }
}

// ---------------------------------------------------------------------
// S1. Check Available Routes
// GET /api/scenario/routes?stopName=Westlake&mode=Rail&from=2026-11-26 06:00&to=2026-11-26 18:00
// Upcoming trips that pass through a stop, where the stop is on the route,
// and the other routes you can transfer to there. Every filter is optional.
// ---------------------------------------------------------------------
scenarioRouter.get('/routes', validateRoute, async (req, res) => {
  const [rows] = await pool.query(
    `SELECT  r.idRoutes,
             r.routeNumber,
             tt.name                                AS transitType,
             s.idStops,
             s.stationName                          AS stop,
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
     JOIN Routes_has_Stops rs ON rs.idRoutes      = r.idRoutes
     JOIN Stops  s            ON s.idStops        = rs.idStops
     JOIN TripScheduler t     ON t.idRoutes       = r.idRoutes
     JOIN Vehicle v           ON v.idVehicle      = t.idVehicle
     JOIN TransitType tt      ON tt.idTransitType = v.idTransitType
     JOIN Stops so            ON so.idStops       = r.originStopId
     JOIN Stops sd            ON sd.idStops       = r.destinationStopId
     WHERE r.status = 'Active'
       AND (:stopName IS NULL OR s.stationName LIKE CONCAT('%', :stopName, '%'))
       AND (:mode     IS NULL OR tt.transitType = :mode)
       AND (:fromTime IS NULL OR t.departureTime >= :fromTime)
       AND (:toTime   IS NULL OR t.departureTime <= :toTime)
     ORDER BY t.departureTime, r.routeNumber, stopPositionOnRoute
     LIMIT 500`,
    req.scenarioData,
  );
  res.json({ count: rows.length, trips: rows });
});

// ---------------------------------------------------------------------
// S2. Buy Spare Parts
// (a) GET  /api/scenario/parts?search=brake      stock + how much was used this year
// (b) POST /api/scenario/parts/purchase { idParts | partName, quantity }
// ---------------------------------------------------------------------
scenarioRouter.get('/parts', validatePartSearch, async (req, res) => {
  const [rows] = await pool.query(
    `SELECT  p.idParts, p.name, p.cost, p.quantity AS inStock, p.quantityLastBought,
             COALESCE(SUM(CASE WHEN YEAR(m.dateAssigned) = YEAR(COALESCE(:asOf, CURDATE()))
                               THEN tp.quantityUsed END), 0) AS usedThisYear
     FROM Parts p
     LEFT JOIN MaintenanceTask_has_Parts tp ON tp.Parts_idParts = p.idParts
     LEFT JOIN MaintenanceTask m            ON m.idMaintenanceTask = tp.MaintenanceTask_idMaintenanceTask
     WHERE :search IS NULL OR p.name LIKE CONCAT('%', :search, '%')
     GROUP BY p.idParts, p.name, p.cost, p.quantity, p.quantityLastBought
     ORDER BY p.name`,
    req.scenarioData,
  );
  res.json({ count: rows.length, parts: rows });
});

scenarioRouter.post('/parts/purchase', validatePartPurchase, async (req, res) => {
  const { idParts, partName, quantity } = req.scenarioData;

  const result = await withTransaction(async (conn) => {
    const [found] = await conn.query(
      `SELECT idParts, name, quantity FROM Parts
        WHERE (:idParts IS NOT NULL AND idParts = :idParts)
           OR (:idParts IS NULL AND LOWER(name) = LOWER(:partName))
        LIMIT 1 FOR UPDATE`,
      { idParts, partName },
    );
    if (found.length === 0) throw new NotFound(`Part '${idParts ?? partName}' not found.`);
    const part = found[0];

    await conn.query(
      `UPDATE Parts
          SET quantity = quantity + :qty, quantityLastBought = :qty
        WHERE idParts = :id`,
      { qty: quantity, id: part.idParts },
    );
    const [rows] = await conn.query(
      `SELECT idParts, name, quantity AS inStock, quantityLastBought,
              ROUND(:qty * cost, 2) AS orderCost
         FROM Parts WHERE idParts = :id`,
      { qty: quantity, id: part.idParts },
    );
    return { previousStock: part.quantity, ...rows[0] };
  });

  res.status(201).json({ message: 'Order placed.', part: result });
});

// ---------------------------------------------------------------------
// S3. Find a Stop
// (a) GET /api/scenario/stops?stopName=Burien          stop + every route that serves it
// (b) GET /api/scenario/stops?routeNumber=H Line       all stops on a route, in order
//     (or ?idRoutes=6)
// ---------------------------------------------------------------------
scenarioRouter.get('/stops', validateStopSearch, async (req, res) => {
  const { stopName, routeNumber, idRoutes } = req.scenarioData;

  if (routeNumber || idRoutes) {
    const [rows] = await pool.query(
      `SELECT  r.idRoutes, r.routeNumber,
               CAST(rs.stopSequence AS UNSIGNED)        AS stopOrder,
               s.idStops, s.stationName,
               IF(s.availability = 1, 'Open', 'Closed') AS availability,
               s.\`condition\`,
               (SELECT GROUP_CONCAT(r2.routeNumber SEPARATOR ', ')
                  FROM Routes_has_Stops x JOIN Routes r2 ON r2.idRoutes = x.idRoutes
                 WHERE x.idStops = s.idStops AND r2.idRoutes <> r.idRoutes) AS alsoServedBy,
               (SELECT COUNT(*) FROM Vehicle v WHERE v.currentStopId = s.idStops) AS vehiclesHereNow
       FROM Routes r
       JOIN Routes_has_Stops rs ON rs.idRoutes = r.idRoutes
       JOIN Stops s             ON s.idStops   = rs.idStops
       WHERE (:idRoutes IS NOT NULL AND r.idRoutes = :idRoutes)
          OR (:idRoutes IS NULL AND r.routeNumber = :routeNumber)
       ORDER BY stopOrder`,
      { idRoutes, routeNumber },
    );
    return res.json({ count: rows.length, stops: rows });
  }

  const [rows] = await pool.query(
    `SELECT  s.idStops, s.stationName, s.latitude, s.longitude,
             IF(s.availability = 1, 'Open', 'Closed') AS availability,
             s.\`condition\`, s.transitTerrain,
             r.idRoutes, r.routeNumber, r.status AS routeStatus
     FROM Stops s
     JOIN Routes_has_Stops rs ON rs.idStops = s.idStops
     JOIN Routes r            ON r.idRoutes = rs.idRoutes
     WHERE s.stationName LIKE CONCAT('%', :stopName, '%')
     ORDER BY s.stationName, r.routeNumber`,
    { stopName },
  );
  return res.json({ count: rows.length, stops: rows });
});

// ---------------------------------------------------------------------
// S4. Purchase a Ticket
// POST /api/scenario/tickets/purchase
//   { idPassenger, idTripScheduler, startStopId, endStopId, purchaseTime? }
// trg_ticket_bi (BL-5) checks both stops are on the trip's route, in order,
// open, and that the trip isn't full; it also sets expirationTime.
// Fare = base fare + $0.25 per stop (BL-1).
// ---------------------------------------------------------------------
scenarioRouter.post('/tickets/purchase', validateTicketPurchase, async (req, res) => {
  const data = req.scenarioData;

  const ticket = await withTransaction(async (conn) => {
    const [[pax]] = await conn.query(
      'SELECT idPassenger FROM Passenger WHERE idPassenger = :idPassenger',
      data,
    );
    if (!pax) throw new NotFound(`Passenger ${data.idPassenger} not found.`);

    // the trigger sets expirationTime = arrival + 1 hour, and chk_Ticket_1 needs it
    // after purchaseTime, so a trip that already ran can't be sold
    const [[trip]] = await conn.query(
      `SELECT arrivalTime,
              COALESCE(:purchaseTime, NOW()) >= arrivalTime + INTERVAL 1 HOUR AS tooLate
         FROM TripScheduler WHERE idTripScheduler = :idTripScheduler`,
      data,
    );
    if (!trip) throw new NotFound(`Trip ${data.idTripScheduler} not found.`);
    if (trip.tooLate) {
      const err = new Error(`Trip ${data.idTripScheduler} already arrived at ${trip.arrivalTime}.`);
      err.status = 400;
      throw err;
    }

    // idTicket is not AUTO_INCREMENT in the approved schema
    const [[{ nextId }]] = await conn.query(
      'SELECT COALESCE(MAX(idTicket), 0) + 1 AS nextId FROM Ticket FOR UPDATE',
    );
    await conn.query(
      `INSERT INTO Ticket (idTicket, idPassenger, idTripScheduler, startStopId, endStopId,
                           purchaseTime, expirationTime)
       VALUES (:nextId, :idPassenger, :idTripScheduler, :startStopId, :endStopId,
               COALESCE(:purchaseTime, NOW()), NULL)`,
      { ...data, nextId },
    );
    const [[row]] = await conn.query(
      `SELECT  tk.idTicket, CONCAT(p.firstName, ' ', p.lastName) AS passenger,
               r.routeNumber, t.departureTime,
               s1.stationName AS fromStop, s2.stationName AS toStop,
               fn_stop_position(r.idRoutes, tk.endStopId)
                 - fn_stop_position(r.idRoutes, tk.startStopId) AS stops,
               fn_fare(tk.idTripScheduler, tk.startStopId, tk.endStopId, 0) AS fare,
               tk.purchaseTime, tk.expirationTime
       FROM Ticket tk
       JOIN Passenger p     ON p.idPassenger     = tk.idPassenger
       JOIN TripScheduler t ON t.idTripScheduler = tk.idTripScheduler
       JOIN Routes r        ON r.idRoutes        = t.idRoutes
       JOIN Stops s1        ON s1.idStops        = tk.startStopId
       JOIN Stops s2        ON s2.idStops        = tk.endStopId
       WHERE tk.idTicket = :nextId`,
      { nextId },
    );
    return row;
  });

  res.status(201).json({ message: 'Ticket purchased.', ticket });
});

// ---------------------------------------------------------------------
// S5. Find Available Mechanics (and assign one to a task)
// (a) GET  /api/scenario/mechanics?taskId=82
//       crew who are available, have the specialty the task needs and aren't
//       on an overlapping shift; least busy this year first
//     GET  /api/scenario/mechanics?specialty=Brakes&available=true
//       plain crew list when there's no task
// (b) POST /api/scenario/mechanics/assign { taskId, idMaintenanceCrew?, assignedTime? }
//       puts the given crew member (or the least busy candidate) on the
//       task's maintenance shift; trg_crewshift_bi (BL-10) checks it again
// ---------------------------------------------------------------------
const CANDIDATES_SQL = `
  SELECT  c.idMaintenanceCrew, CONCAT(c.firstName, ' ', c.lastName) AS mechanic, c.specialty,
          (SELECT COUNT(*) FROM MaintenanceCrew_has_ShiftAssignment x
             JOIN ShiftAssignment s2 ON s2.idShiftAssignment = x.idShiftAssignment
            WHERE x.idMaintenanceCrew = c.idMaintenanceCrew
              AND YEAR(s2.shiftStart) = YEAR(s.shiftStart)) AS shiftsThisYear
  FROM MaintenanceCrew c
  JOIN MaintenanceTask m ON m.idMaintenanceTask = :taskId
  JOIN ShiftAssignment s ON s.idShiftAssignment = :shiftId
  WHERE c.availability = 1
    AND c.specialty = m.requiredSpecialty
    AND NOT EXISTS (SELECT 1 FROM MaintenanceCrew_has_ShiftAssignment x
                      JOIN ShiftAssignment s2 ON s2.idShiftAssignment = x.idShiftAssignment
                     WHERE x.idMaintenanceCrew = c.idMaintenanceCrew
                       AND s2.shiftStart < s.shiftEnd AND s2.shiftEnd > s.shiftStart)
  ORDER BY shiftsThisYear, c.idMaintenanceCrew`;

async function findTaskShift(conn, taskId) {
  const [[task]] = await conn.query(
    `SELECT  m.idMaintenanceTask, m.issue, m.requiredSpecialty, m.priority,
             m.dateAssigned, m.dateCompleted,
             v.idVehicle, v.model, tt.name AS transitType,
             IF(fn_out_of_service(v.idVehicle, NOW()), 'Out of service', 'In service') AS vehicleStatus
     FROM MaintenanceTask m
     JOIN Vehicle v      ON v.idVehicle = m.idVehicle
     JOIN TransitType tt ON tt.idTransitType = v.idTransitType
     WHERE m.idMaintenanceTask = :taskId`,
    { taskId },
  );
  if (!task) throw new NotFound(`Maintenance task ${taskId} not found.`);

  const [[shift]] = await conn.query(
    `SELECT idShiftAssignment, shiftStart, shiftEnd FROM ShiftAssignment
      WHERE idMaintenanceTask = :taskId ORDER BY shiftStart LIMIT 1`,
    { taskId },
  );
  if (!shift) throw new NotFound(`Task ${taskId} has no maintenance shift scheduled yet.`);
  return { task, shift };
}

scenarioRouter.get('/mechanics', validateMechanicSearch, async (req, res) => {
  const { taskId, specialty, available } = req.scenarioData;

  if (taskId) {
    const { task, shift } = await findTaskShift(pool, taskId);
    const [candidates] = await pool.query(CANDIDATES_SQL, {
      taskId,
      shiftId: shift.idShiftAssignment,
    });
    return res.json({ task: { ...task, ...shift }, count: candidates.length, candidates });
  }

  const [rows] = await pool.query(
    `SELECT  c.idMaintenanceCrew, CONCAT(c.firstName, ' ', c.lastName) AS mechanic,
             c.specialty, c.availability,
             (SELECT COUNT(*) FROM MaintenanceCrew_has_ShiftAssignment x
                JOIN ShiftAssignment s2 ON s2.idShiftAssignment = x.idShiftAssignment
               WHERE x.idMaintenanceCrew = c.idMaintenanceCrew
                 AND YEAR(s2.shiftStart) = YEAR(CURDATE())) AS shiftsThisYear
     FROM MaintenanceCrew c
     WHERE (:specialty IS NULL OR c.specialty LIKE CONCAT('%', :specialty, '%'))
       AND (:available IS NULL OR c.availability = :available)
     ORDER BY c.specialty, shiftsThisYear, c.idMaintenanceCrew`,
    { specialty, available },
  );
  return res.json({ count: rows.length, mechanics: rows });
});

scenarioRouter.post('/mechanics/assign', validateMechanicAssign, async (req, res) => {
  const { taskId, idMaintenanceCrew, assignedTime } = req.scenarioData;

  const crew = await withTransaction(async (conn) => {
    const { shift } = await findTaskShift(conn, taskId);
    let crewId = idMaintenanceCrew;

    if (!crewId) {
      const [candidates] = await conn.query(CANDIDATES_SQL, {
        taskId,
        shiftId: shift.idShiftAssignment,
      });
      if (candidates.length === 0) {
        const err = new Error('No available mechanic with the right specialty for this shift.');
        err.status = 409;
        throw err;
      }
      crewId = candidates[0].idMaintenanceCrew;
    }

    await conn.query(
      `INSERT INTO MaintenanceCrew_has_ShiftAssignment (idMaintenanceCrew, idShiftAssignment, assignedTime)
       VALUES (:crewId, :shiftId, COALESCE(:assignedTime, NOW()))`,
      { crewId, shiftId: shift.idShiftAssignment, assignedTime },
    );
    const [rows] = await conn.query(
      `SELECT  x.idShiftAssignment, x.idMaintenanceCrew,
               CONCAT(c.firstName, ' ', c.lastName) AS mechanic, c.specialty, x.assignedTime,
               CONCAT(o.firstName, ' ', o.lastName) AS yardOperator
       FROM MaintenanceCrew_has_ShiftAssignment x
       JOIN MaintenanceCrew c ON c.idMaintenanceCrew = x.idMaintenanceCrew
       JOIN ShiftAssignment s ON s.idShiftAssignment = x.idShiftAssignment
       JOIN Operator o        ON o.idOperator        = s.idOperator
       WHERE x.idShiftAssignment = :shiftId`,
      { shiftId: shift.idShiftAssignment },
    );
    return rows;
  });

  res.status(201).json({ message: 'Mechanic assigned.', shiftCrew: crew });
});

// ---------------------------------------------------------------------
// S6. Purchase a Transit Card (then ride with it)
// (a) POST /api/scenario/card/purchase
//       { idPassenger } or { firstName, lastName, phoneNumber? }, discount?, purchaseTime?
//       a new passenger is created when no idPassenger is given.
//       trg_card_bi (BL-6): one valid card per passenger.
// (b) POST /api/scenario/card/ride
//       { cardNumber, idTripScheduler, startStopId, endStopId, tapInTime?, tapOutTime? }
//       tap in + tap out; trg_tapout_bi works out the fare with the card
//       discount (BL-1, BL-7, BL-8). Times default to the trip's departure/arrival.
// ---------------------------------------------------------------------
scenarioRouter.post('/card/purchase', validateCardPurchase, async (req, res) => {
  const data = req.scenarioData;

  const card = await withTransaction(async (conn) => {
    let paxId = data.idPassenger;
    if (paxId) {
      const [[pax]] = await conn.query(
        'SELECT idPassenger FROM Passenger WHERE idPassenger = :paxId',
        { paxId },
      );
      if (!pax) throw new NotFound(`Passenger ${paxId} not found.`);
    } else {
      const [ins] = await conn.query(
        'INSERT INTO Passenger (firstName, lastName, phoneNumber) VALUES (:firstName, :lastName, :phoneNumber)',
        data,
      );
      paxId = ins.insertId;
    }

    // cardNumber is not AUTO_INCREMENT in the approved schema
    const [[{ nextCard }]] = await conn.query(
      'SELECT COALESCE(MAX(cardNumber), 100000) + 1 AS nextCard FROM TransitCard FOR UPDATE',
    );
    await conn.query(
      `INSERT INTO TransitCard (cardNumber, idPassenger, purchaseTime, discount, cardValid)
       VALUES (:nextCard, :paxId, COALESCE(:purchaseTime, NOW()), :discount, 1)`,
      { nextCard, paxId, purchaseTime: data.purchaseTime, discount: data.discount },
    );
    const [[row]] = await conn.query(
      `SELECT  c.cardNumber, c.idPassenger, CONCAT(p.firstName, ' ', p.lastName) AS passenger,
               p.phoneNumber, c.purchaseTime, c.discount, c.cardValid
       FROM TransitCard c JOIN Passenger p ON p.idPassenger = c.idPassenger
       WHERE c.cardNumber = :nextCard`,
      { nextCard },
    );
    return row;
  });

  res.status(201).json({ message: 'Transit card issued.', card });
});

scenarioRouter.post('/card/ride', validateCardRide, async (req, res) => {
  const data = req.scenarioData;

  const ride = await withTransaction(async (conn) => {
    const [[trip]] = await conn.query(
      'SELECT departureTime, arrivalTime FROM TripScheduler WHERE idTripScheduler = :idTripScheduler',
      data,
    );
    if (!trip) throw new NotFound(`Trip ${data.idTripScheduler} not found.`);

    // idTapIn / idTapOut are not AUTO_INCREMENT in the approved schema
    const [[{ tapInId }]] = await conn.query(
      'SELECT COALESCE(MAX(idTapIn), 0) + 1 AS tapInId FROM TapIn FOR UPDATE',
    );
    const [[{ tapOutId }]] = await conn.query(
      'SELECT COALESCE(MAX(idTapOut), 0) + 1 AS tapOutId FROM TapOut FOR UPDATE',
    );

    await conn.query(
      `INSERT INTO TapIn (idTapIn, tapInTime, idCardNumber, idTicket, idStartStop, idTripScheduler)
       VALUES (:tapInId, :tapInTime, :cardNumber, NULL, :startStopId, :idTripScheduler)`,
      { ...data, tapInId, tapInTime: data.tapInTime ?? trip.departureTime },
    );
    await conn.query(
      `INSERT INTO TapOut (idTapOut, idTapIn, tabOutTime, distanceCharge, finalFare, idEndStop)
       VALUES (:tapOutId, :tapInId, :tapOutTime, 0, 0, :endStopId)`, // fare filled in by trigger
      { ...data, tapOutId, tapInId, tapOutTime: data.tapOutTime ?? trip.arrivalTime },
    );
    const [[row]] = await conn.query(
      `SELECT  c.cardNumber, CONCAT(p.firstName, ' ', p.lastName) AS passenger, c.discount,
               s1.stationName AS tappedIn, i.tapInTime, s2.stationName AS tappedOut, o.tabOutTime,
               o.distanceCharge, o.finalFare
       FROM TapIn i
       JOIN TapOut o       ON o.idTapIn     = i.idTapIn
       JOIN TransitCard c  ON c.cardNumber  = i.idCardNumber
       JOIN Passenger p    ON p.idPassenger = c.idPassenger
       JOIN Stops s1       ON s1.idStops    = i.idStartStop
       JOIN Stops s2       ON s2.idStops    = o.idEndStop
       WHERE i.idTapIn = :tapInId`,
      { tapInId },
    );
    return row;
  });

  res.status(201).json({ message: 'Ride recorded.', ride });
});

// ---------------------------------------------------------------------
// S7. Check Transit Type
// GET /api/scenario/transit/type?name=ferr&now=2026-11-25 12:00
// Agency, hub stop, routes its vehicles run, and how many vehicles are in
// service right now (not out of service under BL-2).
// ---------------------------------------------------------------------
scenarioRouter.get('/transit/type', validateTransitType, async (req, res) => {
  const [rows] = await pool.query(
    `SELECT  tt.idTransitType, tt.name, tt.transitType, tt.operatorAgency, tt.description,
             hub.stationName AS hubStop,
             (SELECT GROUP_CONCAT(DISTINCT r.routeNumber ORDER BY r.routeNumber SEPARATOR ', ')
                FROM TripScheduler t JOIN Vehicle v ON v.idVehicle = t.idVehicle
                JOIN Routes r ON r.idRoutes = t.idRoutes
               WHERE v.idTransitType = tt.idTransitType)                      AS routes,
             (SELECT COUNT(*) FROM Vehicle v WHERE v.idTransitType = tt.idTransitType) AS vehicles,
             (SELECT COUNT(*) FROM Vehicle v WHERE v.idTransitType = tt.idTransitType
                 AND NOT fn_out_of_service(v.idVehicle, COALESCE(:now, NOW())))  AS vehiclesInService
     FROM TransitType tt
     JOIN Stops hub ON hub.idStops = tt.Stops_idStops
     WHERE :name IS NULL
        OR tt.name        LIKE CONCAT('%', :name, '%')
        OR tt.transitType LIKE CONCAT('%', :name, '%')
        OR tt.description LIKE CONCAT('%', :name, '%')
     ORDER BY tt.name`,
    req.scenarioData,
  );
  res.json({ count: rows.length, transitTypes: rows });
});
