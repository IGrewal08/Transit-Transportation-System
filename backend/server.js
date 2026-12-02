import 'dotenv/config';
import express from 'express';

const app = express();
const PORT = process.env.PORT;
app.use(express.json());

app.get('/', (req, res) => {});

app.listen(PORT, () => {
  console.log(`Express server listening on port ${POST}`);
});
