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

app.listen(PORT, () => {
  console.log(`Express server listening on port ${PORT}`);
});
