import { Router } from 'express';
import {
  validateRoute,
  validatePartPurchase,
  validateStopSearch,
  validateTicketPurchase,
  validateMechanicSearch,
  validateCardPurchase,
  validateTransitType,
} from './middleware';
export const scenarioRouter = Router();

// Scenario 1: check available routes by vehicleType, stopName, or scheduleTime
scenarioRouter.get('/routes', validateRoute, async (req, res, next) => {
  const { vehicleType, stopName, scheduleTime } = req.scenarioData;
  try {
    let sql = `
      SELECT DISTINCT
        r.route_id,
        r.name,
        tt.name AS transitType,
        v.vehicle_id,
        s.stop_id,
        s.name,
        ts.departure_time,
      FROM Route AS r
      LEFT JOIN Schedule AS ts ON r.route_id = ts.route_id
      LEFT JOIN Vehicle AS v ON ts.vehicle_id = v.vehicle_id
      LEFT JOIN TransitType AS tt ON v.vehicle_type_id = tt.transit_type_id
      LEFT JOIN RouteStop AS rs ON r.route_id = rs.route_id
      LEFT JOIN Stop AS s ON rs.stop_id = s.stop_id
      WHERE 1 = 1
    `;
    const params = [];

    if (vehicleType) {
      sql += ' AND LOWER(tt.name) LIKE LOWER(?)';
      params.push(`%${vehicleType}%`);
    }
    if (stopName) {
      sql += ' AND LOWER(s.name) LIKE LOWER(?)';
      params.push(`%${stopName}%`);
    }
    if (scheduleTime) {
      sql += ' AND (TIME(ts.departure_time) >= ? OR ts.departure_time LIKE ?)';
      params.push(scheduleTime, `%${scheduleTime}%`);
    }

    const [rows] = await pool.query(sql, params);
    return res.json({ count: rows.length, routes: rows });
  } catch (err) {
    return next(err);
  }
});

// Scenario 2: Buy spare parts, return previous & updated stockQty, lastOrderDate, lastOrderQty
scenarioRouter.post(
  '/parts/purchase',
  validatePartPurchase,
  async (req, res, next) => {
    const { part, quantity, taskId, supplierId, markReceived } =
      req.scenarioData;
    const conn = await pool.getConnection();

    try {
      await conn.beginTransaction();

      const partId = part.part_id;
      const previousStockQty = Number(part.qty_in_stock ?? 0);
      const status = markReceived ? 'Received' : 'Ordered';
      const receivedDateSql = markReceived ? 'CURDATE()' : 'NULL';

      const [orderResult] = await conn.query(
        `INSERT INTO PartOrder (part_id, supplier_id, task_id, quantity, order_date, received_date, status)
       VALUES (?, ?, ?, ?, CURDATE(), ${receivedDateSql}, ?)`,
        [partId, supplierId, taskId, quantity, status],
      );

      const newStockQty = markReceived
        ? previousStockQty + quantity
        : previousStockQty;

      if (markReceived) {
        await conn.query('UPDATE Part SET qty_in_stock = ? WHERE part_id = ?', [
          newStockQty,
          partId,
        ]);
      }

      const [updatedPartRows] = await conn.query(
        'SELECT * FROM Part WHERE part_id = ? LIMIT 1',
        [partId],
      );

      const [latestOrderRows] = await conn.query(
        `SELECT order_id, order_date, quantity, status
       FROM PartOrder
       WHERE part_id = ?
       ORDER BY order_date DESC, order_id DESC
       LIMIT 1`,
        [partId],
      );

      await conn.commit();

      const latestOrder = latestOrderRows[0];

      return res.status(201).json({
        message: 'Spare part order recorded.',
        orderId: orderResult.insertId,
        previousStockQty,
        newStockQty,
        lastOrderDate: latestOrder ? latestOrder.order_date : null,
        lastOrderQty: latestOrder ? latestOrder.quantity : null,
        part: updatedPartRows[0],
        latestOrder,
      });
    } catch (err) {
      await conn.rollback();
      return next(err);
    } finally {
      conn.release();
    }
  },
);

// Scenario 3: Find a stop by stopName or list all stops along idRoutes
scenarioRouter.get('/stops', validateStopSearch, async (req, res, next) => {
  const { stopName, idRoutes } = req.scenarioData;

  try {
    if (idRoutes) {
      const [rows] = await pool.query(
        `SELECT
           s.stop_id,
           s.name,
           rs.stopOrder,
           r.route_id,
           r.name
         FROM RouteStop AS rs
         JOIN Stop AS s ON rs.idStops = s.idStops
         JOIN Route AS r ON rs.route_id = r.route_id
         WHERE rs.idRoutes = ?
         ORDER BY rs.stopOrder ASC, s.stop_id ASC`,
        [idRoutes],
      );
      return res.json({ count: rows.length, stops: rows });
    }

    const [rows] = await pool.query(
      `SELECT
         s.stop_id,
         s.name,
         GROUP_CONCAT(DISTINCT r.name ORDER BY r.name SEPARATOR ', ') AS intersectingRoutes
       FROM Stop AS s
       LEFT JOIN RouteStop AS rs ON s.stop_id = rs.stop_id
       LEFT JOIN Route AS r ON rs.route_id = r.route_id
       WHERE LOWER(s.name) LIKE LOWER(?)
       GROUP BY s.stop_id, s.name`,
      [`%${stopName}%`],
    );
    return res.json({ count: rows.length, stops: rows });
  } catch (err) {
    return next(err);
  }
});

// Scenario 4: Purchase a ticket by idRoutes or by startStopId + endStopId on a single connecting route
scenarioRouter.post(
  '/tickets/purchase',
  validateTicketPurchase,
  async (req, res, next) => {
    const { idPassenger, idRoutes, startStopId, endStopId } = req.scenarioData;
    const conn = await pool.getConnection();

    try {
      await conn.beginTransaction();

      let resolvedRouteId = idRoutes;

      if (!resolvedRouteId) {
        const [connectingRoutes] = await conn.query(
          `SELECT r1.route_id
         FROM RouteStop AS r1
         JOIN RouteStop AS r2
           ON r1.route_id = r2.route_id
         WHERE r1.route_id = ?
           AND r2.route_id = ?
           AND r1.stop_order < r2.stop_order
         LIMIT 1`,
          [startStopId, endStopId],
        );

        if (connectingRoutes.length === 0) {
          await conn.rollback();
          return res.status(400).json({
            error:
              'No single route connects startStopId to endStopId in forward order.',
          });
        }
        resolvedRouteId = connectingRoutes[0].idRoutes;
      }

      const [result] = await conn.query(
        `INSERT INTO Ticket (rider_id, route_id, purchase_time)
       VALUES (?, ?, NOW())`,
        [idPassenger, resolvedRouteId],
      );

      await conn.commit();
      return res.status(201).json({
        message: 'Ticket purchased successfully.',
        ticketId: result.insertId,
        idPassenger,
        idRoutes: resolvedRouteId,
        startStopId,
        endStopId,
      });
    } catch (err) {
      await conn.rollback();
      return next(err);
    } finally {
      conn.release();
    }
  },
);

// Scenario 5: Search available mechanics by specialty and/or status
scenarioRouter.get(
  '/mechanics',
  validateMechanicSearch,
  async (req, res, next) => {
    const { specialty, status } = req.scenarioData;

    try {
      let sql = `
      SELECT *
      FROM Mechanic
      WHERE 1 = 1
    `;
      const params = [];

      if (specialty) {
        sql += ' AND LOWER(specialty_id) LIKE LOWER(?)';
        params.push(`%${specialty}%`);
      }
      if (status) {
        sql += ' AND LOWER(is_active) = LOWER(?)';
        params.push(status);
      }

      const [rows] = await pool.query(sql, params);
      return res.json({ count: rows.length, mechanics: rows });
    } catch (err) {
      return next(err);
    }
  },
);

// Scenario 6: Issue a TransitCard for a rider (or anonymous card) with balance, fare_type_id, and issued_date
scenarioRouter.post(
  '/card/purchase',
  validateCardPurchase,
  async (req, res, next) => {
    const { riderId, fareTypeId, initialBalance, cardNumber } =
      req.scenarioData;

    try {
      const [result] = await pool.query(
        `INSERT INTO TransitCard (card_number, rider_id, fare_type_id, balance, status, issued_date)
         VALUES (?, ?, ?, ?, 'Active', CURDATE())`,
        [cardNumber, riderId, fareTypeId, initialBalance],
      );

      const [cardRows] = await pool.query(
        'SELECT * FROM TransitCard WHERE card_id = ? LIMIT 1',
        [result.insertId],
      );

      return res.status(201).json({
        message: 'Transit card issued.',
        insertId: result.insertId,
        card: cardRows[0],
      });
    } catch (err) {
      if (err.code === 'ER_DUP_ENTRY') {
        return res.status(409).json({
          error:
            'A transit card with that card number or rider assignment already exists.',
        });
      }
      return next(err);
    }
  },
);

// Scenario 7: Search transit types (bus, ferries/boat, rail) by name
scenarioRouter.get(
  '/transit/type',
  validateTransitType,
  async (req, res, next) => {
    const { name } = req.scenarioData;

    try {
      let sql = `
      SELECT
        tt.transit_type_id,
        tt.name,
        COUNT(DISTINCT v.idVehicle) AS vehicleCount
      FROM TransitType AS tt
      LEFT JOIN VehicleType AS vt ON tt.transit_type_id = vt.transit_type_id
      WHERE 1 = 1
    `;
      const params = [];

      if (name) {
        sql += ' AND LOWER(tt.name) LIKE LOWER(?)';
        params.push(`%${name}%`);
      }

      sql += ' GROUP BY tt.transit_type_id, tt.name ORDER BY tt.name ASC';

      const [rows] = await pool.query(sql, params);
      return res.json({ count: rows.length, transitTypes: rows });
    } catch (err) {
      return next(err);
    }
  },
);
