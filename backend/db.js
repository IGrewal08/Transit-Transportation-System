import 'dotenv/config';
import mysql from 'mysql2/promise';

// one shared connection pool for the whole app
// namedPlaceholders: queries can use :name instead of ? (the analytical
//   queries reuse the same value several times)
// dateStrings: DATETIME columns come back as 'YYYY-MM-DD HH:MM:SS' strings,
//   not JS Dates shifted to the server's time zone
const pool = mysql.createPool({
  host: process.env.DB_HOST || 'localhost',
  port: Number(process.env.DB_PORT) || 3306,
  user: process.env.DB_USER,
  password: process.env.DB_PASSWORD,
  database: process.env.DB_NAME || 'le_tin_db',
  waitForConnections: true,
  connectionLimit: 10,
  namedPlaceholders: true,
  dateStrings: true,
});

export default pool;
