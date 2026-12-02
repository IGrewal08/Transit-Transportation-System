import 'dotenv/config';
import express from 'express';
import pool from './db.js';

const app = express();
const PORT = process.env.PORT || 3000;
app.use(express.json());

// quick check that the server is up
app.get('/', (req, res) => {
  res.json({ status: 'ok' });
});

// quick check that the database connection works
app.get('/api/health', async (req, res) => {
  try {
    const [rows] = await pool.query('SELECT 1 AS ok');
    res.json({ db: rows[0].ok === 1 ? 'connected' : 'unknown' });
  } catch (err) {
    res.status(500).json({ db: 'error', message: err.message });
  }
});

// Scenario 1: check available routes by vehicleType, stopName, or scheduleTime
app.get('/routes', validateRoute, async (req, res, next) => {
  const { vehicleType, stopName, scheduleTime } = req.scenarioData;
  try {
    let sql = `
      SELECT DISTINCT
        r.idRoutes,
        r.routeName,
        tt.typeName AS transitType,
        v.idVehicle,
        s.idStops,
        s.stopName,
        ts.departureTime,
        ts.arrivalTime
      FROM \`mydb\`.\`Routes\` r
      LEFT JOIN \`mydb\`.\`TripScheduler\` ts ON r.idRoutes = ts.idRoutes
      LEFT JOIN \`mydb\`.\`Vehicle\` v ON ts.idVehicle = v.idVehicle
      LEFT JOIN \`mydb\`.\`TransitType\` tt ON v.idTransitType = tt.idTransitType
      LEFT JOIN \`mydb\`.\`RouteStops\` rs ON r.idRoutes = rs.idRoutes
      LEFT JOIN \`mydb\`.\`Stops\` s ON rs.idStops = s.idStops
      WHERE 1 = 1
    `;
    const params = [];

    if (vehicleType) {
      sql += ' AND LOWER(tt.typeName) LIKE LOWER(?)';
      params.push(`%${vehicleType}%`);
    }
    if (stopName) {
      sql += ' AND LOWER(s.stopName) LIKE LOWER(?)';
      params.push(`%${stopName}%`);
    }
    if (scheduleTime) {
      sql += ' AND (TIME(ts.departureTime) >= ? OR ts.departureTime LIKE ?)';
      params.push(scheduleTime, `%${scheduleTime}%`);
    }

    const [rows] = await pool.query(sql, params);
    return res.json({ count: rows.length, routes: rows });
  } catch (err) {
    return next(err);
  }
});

// Scenario 2: Buy spare parts, return previous & updated stockQty, lastOrderDate, lastOrderQty
router.post('/parts/purchase', validatePartPurchase, async (req, res, next) => {
  const { part, quantity } = req.scenarioData;
  const conn = await pool.getConnection();

  try {
    await conn.beginTransaction();

    // Adjust column names (stockQty, lastOrderDate, lastOrderQty, idParts) if your Parts table differs
    const partId = part.idParts ?? part.idPart ?? part.id;
    const currentStock = Number(part.stockQty ?? 0);
    const newStock = currentStock + quantity;

    await conn.query(
      `UPDATE \`mydb\`.\`Parts\`
       SET \`stockQty\` = ?,
           \`lastOrderDate\` = NOW(),
           \`lastOrderQty\` = ?
       WHERE \`idParts\` = ?`,
      [newStock, quantity, partId],
    );

    const [updatedRows] = await conn.query(
      'SELECT * FROM `mydb`.`Parts` WHERE `idParts` = ? LIMIT 1',
      [partId],
    );

    await conn.commit();
    return res.status(201).json({
      message: 'Spare part order recorded.',
      previousStockQty: currentStock,
      purchasedQuantity: quantity,
      part: updatedRows[0],
    });
  } catch (err) {
    await conn.rollback();
    return next(err);
  } finally {
    conn.release();
  }
});

app.listen(PORT, () => {
  console.log(`Express server listening on port ${PORT}`);
});
