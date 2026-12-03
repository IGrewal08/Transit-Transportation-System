import { Router } from 'express';
export const analyticalRouter = Router();

// Q1. Monthly ridership and revenue by transit type
analyticalRouter.get('/monthly-ridership', async (req, res, next) => {
  try {
    const { startDate, endDate } = req.query;
    const conditions = [];
    const params = [];

    if (startDate) {
      conditions.push('t.board_time >= ?');
      params.push(startDate);
    }
    if (endDate) {
      conditions.push('t.board_time <= ?');
      params.push(endDate);
    }

    const whereClause = conditions.length
      ? `WHERE ${conditions.join(' AND ')}`
      : '';

    const sql = `
      SELECT DATE_FORMAT(t.board_time, '%Y-%m') AS month,
             tt.name AS transit_type,
             COUNT(*) AS total_trips,
             COUNT(DISTINCT t.card_id) AS unique_cards,
             SUM(t.fare_charged) AS total_revenue,
             ROUND(AVG(t.fare_charged), 2) AS avg_fare
      FROM Trip t
      JOIN Route r ON r.route_id = t.route_id
      JOIN TransitType tt ON tt.transit_type_id = r.transit_type_id
      ${whereClause}
      GROUP BY month, tt.transit_type_id, tt.name
      ORDER BY month, total_revenue DESC
    `;

    const [rows] = await pool.query(sql, params);
    return res.json({ count: rows.length, data: rows });
  } catch (err) {
    return next(err);
  }
});

// Q2. Transit card vs. single-use ticket, per week
analyticalRouter.get('/card-vs-ticket-weekly', async (req, res, next) => {
  try {
    const sql = `
      SELECT YEARWEEK(t.board_time, 3) AS iso_week,
             CASE WHEN t.card_id IS NOT NULL
                  THEN 'Transit Card' ELSE 'Single-Use Ticket' END AS payment_type,
             COUNT(*) AS total_rides,
             SUM(ABS(rd.stop_order - ro.stop_order)) AS total_stops_traveled,
             ROUND(AVG(t.fare_charged), 2) AS avg_fare,
             SUM(t.discount_amount) AS total_discount
      FROM Trip t
      JOIN RouteStop ro ON ro.route_id = t.route_id AND ro.stop_id = t.origin_stop_id
      JOIN RouteStop rd ON rd.route_id = t.route_id AND rd.stop_id = t.dest_stop_id
      GROUP BY iso_week, payment_type
      ORDER BY iso_week, payment_type
    `;

    const [rows] = await pool.query(sql);
    return res.json({ count: rows.length, data: rows });
  } catch (err) {
    return next(err);
  }
});

// Q3. Top busiest origin -> destination corridors
analyticalRouter.get('/top-corridors', async (req, res, next) => {
  try {
    const rawLimit = Number(req.query.limit ?? 10);
    const limit =
      Number.isInteger(rawLimit) && rawLimit > 0 && rawLimit <= 100
        ? rawLimit
        : 10;

    const sql = `
      SELECT so.name AS origin_stop,
             sd.name AS dest_stop,
             COUNT(*) AS trip_volume,
             ROUND(AVG(ABS(rd.dist_from_start_km - ro.dist_from_start_km)), 2) AS avg_distance_km,
             SUM(t.fare_charged) AS total_revenue
      FROM Trip t
      JOIN Stop so ON so.stop_id = t.origin_stop_id
      JOIN Stop sd ON sd.stop_id = t.dest_stop_id
      JOIN RouteStop ro ON ro.route_id = t.route_id AND ro.stop_id = t.origin_stop_id
      JOIN RouteStop rd ON rd.route_id = t.route_id AND rd.stop_id = t.dest_stop_id
      GROUP BY t.origin_stop_id, t.dest_stop_id, so.name, sd.name
      ORDER BY trip_volume DESC, total_revenue DESC
      LIMIT ?
    `;

    const [rows] = await pool.query(sql, [limit]);
    return res.json({ count: rows.length, data: rows });
  } catch (err) {
    return next(err);
  }
});

// Q4. Maintenance bottlenecks by specialty and vehicle type
analyticalRouter.get('/maintenance-bottlenecks', async (req, res, next) => {
  try {
    const sql = `
      SELECT sp.name AS specialty,
             vt.name AS vehicle_type,
             SUM(mt.status = 'Completed') AS tasks_completed,
             ROUND(AVG(CASE WHEN mt.status = 'Completed'
                            THEN TIMESTAMPDIFF(HOUR, mt.opened_at, mt.closed_at) END), 1)
                                       AS avg_turnaround_hrs,
             SUM(mt.status <> 'Completed'
                 AND mt.opened_at < NOW() - INTERVAL 30 DAY)
                                       AS backlog_over_30_days
      FROM MaintenanceTask mt
      JOIN Specialty sp ON sp.specialty_id = mt.specialty_id
      JOIN Vehicle v ON v.vehicle_id = mt.vehicle_id
      JOIN VehicleType vt ON vt.vehicle_type_id = v.vehicle_type_id
      GROUP BY sp.specialty_id, sp.name, vt.vehicle_type_id, vt.name
      ORDER BY backlog_over_30_days DESC, avg_turnaround_hrs DESC
    `;

    const [rows] = await pool.query(sql);
    return res.json({ count: rows.length, data: rows });
  } catch (err) {
    return next(err);
  }
});

// Q5. Seasonal compute trends over 12 months
analyticalRouter.get('/seasonal-trends', async (req, res, next) => {
  try {
    const startDate = req.query.startDate || '2025-12-01';

    if (Number.isNaN(Date.parse(startDate))) {
      return res
        .status(400)
        .json({ error: 'Invalid startDate format. Use YYYY-MM-DD.' });
    }

    const sql = `
      WITH weekly AS (
        SELECT YEARWEEK(board_time, 3) AS iso_week,
               MIN(DATE(board_time)) AS week_start,
               COUNT(*) AS rides,
               SUM(fare_charged) AS revenue
        FROM Trip
        WHERE board_time >= ?
          AND board_time < DATE_ADD(?, INTERVAL 12 MONTH)
        GROUP BY iso_week
      )
      SELECT DATE_FORMAT(week_start, '%Y-%m') AS month,
             COUNT(*) AS weeks_in_month,
             ROUND(AVG(revenue), 2) AS avg_weekly_revenue,
             ROUND(AVG(rides), 0) AS avg_weekly_ridership,
             ROUND(SUM(revenue) / SUM(rides), 2) AS avg_revenue_per_trip
      FROM weekly
      GROUP BY month
      ORDER BY month
    `;

    const [rows] = await pool.query(sql, [startDate, startDate]);
    return res.json({ startDate, count: rows.length, data: rows });
  } catch (err) {
    return next(err);
  }
});
