// The 5 analytical queries from db/queries.sql, as API routes.
// SQL is the approved version; @variables became :named placeholders.
// Default dates match the ones used in db/queries.sql (the sample data covers
// maintenance Nov 2025 - Nov 2026 and rides Oct - Nov 2026).
import { Router } from 'express';
import pool from './db.js';
import { dateParam } from './middleware.js';

export const analyticalRouter = Router();

function badDate(res, name) {
  return res.status(400).json({ error: `${name} must be YYYY-MM-DD.` });
}

// ---------------------------------------------------------------------
// Q1. Operational availability per vehicle for a month
// GET /api/analytical/vehicle-availability?month=2025-12-01
// Availability % = days the vehicle was NOT out of service (open priority-1
// task, BL-2). Also days in the shop, services done and service cost.
// ---------------------------------------------------------------------
analyticalRouter.get('/vehicle-availability', async (req, res) => {
  const month = dateParam(req.query.month, '2025-12-01');
  if (month === false) return badDate(res, 'month');
  const monthStart = `${month.slice(0, 7)}-01`; // any day in the month works

  const [rows] = await pool.query(
    `WITH RECURSIVE cal AS (
             SELECT CAST(:monthStart AS DATE) AS d
             UNION ALL
             SELECT d + INTERVAL 1 DAY FROM cal WHERE d < LAST_DAY(:monthStart)
     ),
     vehicle_days AS (
             SELECT  m.idVehicle,
                     COUNT(DISTINCT CASE WHEN m.priority = 1 THEN c.d END) AS daysOutOfService,
                     COUNT(DISTINCT c.d)                                    AS daysInShop
             FROM MaintenanceTask m
             JOIN cal c ON c.d BETWEEN DATE(m.dateAssigned)
                                   AND COALESCE(DATE(m.dateCompleted), LAST_DAY(:monthStart))
             GROUP BY m.idVehicle
     ),
     services AS (
             SELECT idVehicle, COUNT(*) AS servicesDone, SUM(serviceCost) AS serviceCost
             FROM VehicleServiceHistory
             WHERE serviceDate >= :monthStart AND serviceDate < LAST_DAY(:monthStart) + INTERVAL 1 DAY
             GROUP BY idVehicle
     )
     SELECT  v.idVehicle, v.model, tt.name AS transitType,
             DAY(LAST_DAY(:monthStart))               AS daysInMonth,
             COALESCE(vd.daysOutOfService, 0)         AS daysOutOfService,
             COALESCE(vd.daysInShop, 0)               AS daysInShop,
             ROUND(100 * (DAY(LAST_DAY(:monthStart)) - COALESCE(vd.daysOutOfService, 0))
                       /  DAY(LAST_DAY(:monthStart)), 1) AS availabilityPct,
             COALESCE(s.servicesDone, 0)              AS servicesDone,
             COALESCE(s.serviceCost, 0)               AS serviceCost
     FROM Vehicle v
     JOIN TransitType tt        ON tt.idTransitType = v.idTransitType
     LEFT JOIN vehicle_days vd  ON vd.idVehicle     = v.idVehicle
     LEFT JOIN services s       ON s.idVehicle      = v.idVehicle
     ORDER BY availabilityPct, daysInShop DESC, v.idVehicle`,
    { monthStart },
  );
  res.json({ monthStart, count: rows.length, data: rows });
});

// ---------------------------------------------------------------------
// Q2. Stops traveled by card vs. by ticket, per week, per transit type
// GET /api/analytical/card-vs-ticket?asOf=2026-11-25&weeks=8
// ---------------------------------------------------------------------
analyticalRouter.get('/card-vs-ticket', async (req, res) => {
  const asOf = dateParam(req.query.asOf, '2026-11-25');
  if (asOf === false) return badDate(res, 'asOf');
  const rawWeeks = Number(req.query.weeks ?? 8);
  const weeksBack = Number.isInteger(rawWeeks) && rawWeeks > 0 && rawWeeks <= 52 ? rawWeeks : 8;

  const [rows] = await pool.query(
    `WITH rides AS (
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
             WHERE i.tapInTime >= :asOf - INTERVAL :weeksBack WEEK AND i.tapInTime < :asOf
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
     ORDER BY weekStart, transitType`,
    { asOf, weeksBack },
  );
  res.json({ asOf, weeks: weeksBack, count: rows.length, data: rows });
});

// ---------------------------------------------------------------------
// Q3. Average ride distance per route + most popular routes and stops
// GET /api/analytical/ride-distance?topStops=10
// Distance from the stops' latitude/longitude (ST_Distance_Sphere), summed
// segment by segment between tap in and tap out.
// ---------------------------------------------------------------------
analyticalRouter.get('/ride-distance', async (req, res) => {
  const rawTop = Number(req.query.topStops ?? 10);
  const topStops = Number.isInteger(rawTop) && rawTop > 0 && rawTop <= 100 ? rawTop : 10;

  const [routes] = await pool.query(
    `WITH seq AS (
             SELECT  rs.idRoutes, CAST(rs.stopSequence AS UNSIGNED) AS pos, s.latitude, s.longitude
             FROM Routes_has_Stops rs JOIN Stops s ON s.idStops = rs.idStops
     ),
     segs AS (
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
     ORDER BY popularityRank`,
  );

  const [stops] = await pool.query(
    `WITH taps AS (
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
     LIMIT :topStops`,
    { topStops },
  );
  res.json({ routes, topStops: stops });
});

// ---------------------------------------------------------------------
// Q4. Spare-part supply by type of work vs. how fast it's being used
// GET /api/analytical/parts-supply?asOf=2026-11-25
// monthsOfSupply = units in stock / average units used per month (last year).
// ---------------------------------------------------------------------
analyticalRouter.get('/parts-supply', async (req, res) => {
  const yearEnd = dateParam(req.query.asOf, '2026-11-25');
  if (yearEnd === false) return badDate(res, 'asOf');

  const [rows] = await pool.query(
    `WITH usage_by_part AS (
             SELECT  tp.Parts_idParts AS idParts, m.requiredSpecialty AS workType,
                     SUM(tp.quantityUsed)                                   AS unitsUsed,
                     COUNT(DISTINCT m.idMaintenanceTask)                    AS tasks,
                     SUM(TIMESTAMPDIFF(HOUR, m.dateAssigned, m.dateCompleted)) AS taskHoursOpen
             FROM MaintenanceTask_has_Parts tp
             JOIN MaintenanceTask m ON m.idMaintenanceTask = tp.MaintenanceTask_idMaintenanceTask
             WHERE m.dateCompleted IS NOT NULL
               AND m.dateAssigned >= :yearEnd - INTERVAL 1 YEAR
             GROUP BY tp.Parts_idParts, m.requiredSpecialty
     ),
     equipment AS (
             SELECT  m.requiredSpecialty AS workType,
                     ROUND(SUM(TIME_TO_SEC(me.hoursUsed)) / 3600, 1) AS equipmentHours
             FROM MaintenanceEquipment_has_MaintenanceTask me
             JOIN MaintenanceTask m ON m.idMaintenanceTask = me.idMaintenanceTask
             WHERE m.dateAssigned >= :yearEnd - INTERVAL 1 YEAR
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
     ORDER BY u.workType, monthsOfSupply`,
    { yearEnd },
  );
  res.json({ asOf: yearEnd, count: rows.length, data: rows });
});

// ---------------------------------------------------------------------
// Q5. Average weekly passenger revenue per route, for each month
// GET /api/analytical/weekly-revenue?start=2026-10-01&end=2026-11-24
// seasonalIndex > 1.00 = busier than that route's average month.
// ---------------------------------------------------------------------
analyticalRouter.get('/weekly-revenue', async (req, res) => {
  const periodStart = dateParam(req.query.start, '2026-10-01');
  const periodEnd = dateParam(req.query.end, '2026-11-24');
  if (periodStart === false) return badDate(res, 'start');
  if (periodEnd === false) return badDate(res, 'end');

  const [rows] = await pool.query(
    `WITH monthly AS (
             SELECT  t.idRoutes,
                     DATE_FORMAT(i.tapInTime, '%Y-%m-01')                     AS monthStart,
                     SUM(CASE WHEN i.idCardNumber IS NOT NULL THEN o.finalFare ELSE 0 END) AS cardRevenue,
                     SUM(CASE WHEN i.idTicket     IS NOT NULL THEN o.finalFare ELSE 0 END) AS ticketRevenue,
                     SUM(o.finalFare)                                        AS totalRevenue,
                     COUNT(*)                                                AS rides
             FROM TapOut o
             JOIN TapIn i          ON i.idTapIn         = o.idTapIn
             JOIN TripScheduler t  ON t.idTripScheduler = i.idTripScheduler
             WHERE i.tapInTime >= :periodStart AND i.tapInTime < :periodEnd + INTERVAL 1 DAY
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
     ORDER BY r.routeNumber, w.monthStart`,
    { periodStart, periodEnd },
  );
  res.json({ start: periodStart, end: periodEnd, count: rows.length, data: rows });
});
