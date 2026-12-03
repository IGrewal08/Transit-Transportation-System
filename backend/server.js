import 'dotenv/config';
import express from 'express';
import pool from './db.js';
import { analyticalRouter } from './analytical.js';
import { scenarioRouter } from './scenario.js';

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

app.use('/api/analytical', analyticalRouter);
app.use('/api/scenario', scenarioRouter);

// MySQL errors that mean "bad request", not "server broke"
const CLIENT_ERRORS = {
  ER_CHECK_CONSTRAINT_VIOLATED: 400, // a CHECK in schema.sql failed
  ER_NO_REFERENCED_ROW_2: 400, // foreign key points at a row that doesn't exist
  ER_ROW_IS_REFERENCED_2: 409, // row is still used somewhere else
  ER_DUP_ENTRY: 409,
};

app.use((err, req, res, next) => {
  // SIGNAL SQLSTATE '45000' from a business-logic trigger (BL-1 to BL-10)
  const status =
    err.status ||
    (err.sqlState === '45000' ? 400 : CLIENT_ERRORS[err.code]) ||
    500;
  if (status === 500) console.error(err);
  res.status(status).json({
    error: err.sqlMessage || err.message || 'Internal server error',
    code: err.code || undefined,
  });
});

app.listen(PORT, (err) => {
  // Express 5 passes startup errors here instead of throwing them
  if (err) {
    console.error(
      err.code === 'EADDRINUSE'
        ? `Port ${PORT} is already in use. Another backend is probably running: close it, or change PORT in .env.`
        : err,
    );
    process.exit(1);
  }
  console.log(`Express server listening on port ${PORT}`);
});
