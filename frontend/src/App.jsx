// App.jsx
// The app shell: a sidebar listing the 7 scenarios and 5 analytical queries,
// and the selected page on the right. A status dot shows whether the backend
// can reach the MySQL database (GET /api/health).

import { useEffect, useState } from 'react';
import './App.css';
import {
  BuyParts,
  CheckRoutes,
  CheckTransitType,
  FindMechanics,
  FindStop,
  PurchaseCard,
  PurchaseTicket,
} from './pages/scenarios.jsx';
import {
  CardVsTicket,
  PartsSupply,
  RideDistance,
  VehicleAvailability,
  WeeklyRevenue,
} from './pages/analytics.jsx';

// Every page in the app. `id` is also used in the URL hash (#s1, #q3 ...) so a
// page can be bookmarked or reloaded.
const PAGES = [
  { group: 'Scenarios', id: 's1', label: 'S1 · Check Available Routes', Component: CheckRoutes },
  { group: 'Scenarios', id: 's2', label: 'S2 · Buy Spare Parts', Component: BuyParts },
  { group: 'Scenarios', id: 's3', label: 'S3 · Find a Stop', Component: FindStop },
  { group: 'Scenarios', id: 's4', label: 'S4 · Purchase a Ticket', Component: PurchaseTicket },
  { group: 'Scenarios', id: 's5', label: 'S5 · Find Available Mechanics', Component: FindMechanics },
  { group: 'Scenarios', id: 's6', label: 'S6 · Purchase a Transit Card', Component: PurchaseCard },
  { group: 'Scenarios', id: 's7', label: 'S7 · Check Transit Type', Component: CheckTransitType },
  { group: 'Analytical queries', id: 'q1', label: 'Q1 · Vehicle Availability', Component: VehicleAvailability },
  { group: 'Analytical queries', id: 'q2', label: 'Q2 · Card vs. Ticket', Component: CardVsTicket },
  { group: 'Analytical queries', id: 'q3', label: 'Q3 · Ride Distance', Component: RideDistance },
  { group: 'Analytical queries', id: 'q4', label: 'Q4 · Spare-Part Supply', Component: PartsSupply },
  { group: 'Analytical queries', id: 'q5', label: 'Q5 · Weekly Revenue', Component: WeeklyRevenue },
];

/** Reads the page id from the URL hash, falling back to the first page. */
function pageFromHash() {
  const id = window.location.hash.replace('#', '');
  return PAGES.some((p) => p.id === id) ? id : PAGES[0].id;
}

/** Small indicator that asks the backend whether the database is connected. */
function DbStatus() {
  const [status, setStatus] = useState('checking');

  useEffect(() => {
    fetch('/api/health')
      .then((res) => res.json())
      .then((body) => setStatus(body.db === 'connected' ? 'connected' : 'error'))
      .catch(() => setStatus('error'));
  }, []);

  const text = {
    checking: 'Checking database…',
    connected: 'Connected to le_tin_db',
    error: 'Database not reachable (is the backend running?)',
  }[status];
  return <div className={`db-status ${status}`}>{text}</div>;
}

export default function App() {
  const [current, setCurrent] = useState(pageFromHash);

  // keep the selected page in sync with the back/forward buttons
  useEffect(() => {
    const onHash = () => setCurrent(pageFromHash());
    window.addEventListener('hashchange', onHash);
    return () => window.removeEventListener('hashchange', onHash);
  }, []);

  const page = PAGES.find((p) => p.id === current);
  const groups = [...new Set(PAGES.map((p) => p.group))];

  return (
    <div className="app">
      <aside className="sidebar">
        <h1>Transit Transportation System</h1>
        <p className="subtitle">TCSS 445 · Tin Le, Inderdeep Grewal</p>
        <DbStatus />
        {groups.map((g) => (
          <nav key={g}>
            <h2>{g}</h2>
            {PAGES.filter((p) => p.group === g).map((p) => (
              <a key={p.id} href={`#${p.id}`} className={p.id === current ? 'active' : ''}>
                {p.label}
              </a>
            ))}
          </nav>
        ))}
      </aside>
      <main className="content">
        {/* key={page.id} resets the page's form state when you switch pages */}
        <page.Component key={page.id} />
      </main>
    </div>
  );
}
