// pages/analytics.jsx
// One component per analytical query (Q1-Q5). Each calls the matching route in
// backend/analytical.js, which runs the SQL from le_tin_Queries.sql with the
// parameters entered here. Defaults match the values used in the SQL file.

import { useState } from 'react';
import { api } from '../api.js';
import { useApi } from '../useApi.js';
import { DataTable, Field, Form, PageHeader, Result } from '../components.jsx';

// ---------------------------------------------------------------------------
// Q1. Operational availability per vehicle for a month
// Availability % = days in the month the vehicle was NOT out of service
// (had no open priority-1 task), plus days in the shop and service cost.
// ---------------------------------------------------------------------------
export function VehicleAvailability() {
  const [month, setMonth] = useState('2025-12');
  const { run, data, error, loading } = useApi();

  return (
    <section>
      <PageHeader tag="Q1" title="Vehicle Availability by Month">
        Which vehicles spent the most days out of service, and what servicing them cost. Worst first.
      </PageHeader>
      <Form loading={loading} button="Run query"
        onSubmit={() => run(() => api.get('/analytical/vehicle-availability', { month: `${month}-01` }))}>
        <Field label="Month" type="month" value={month} onChange={setMonth} required
          hint="Maintenance data covers Nov 2025 - Nov 2026" />
      </Form>
      <Result loading={loading} error={error}>
        {data && <DataTable rows={data.data} />}
      </Result>
    </section>
  );
}

// ---------------------------------------------------------------------------
// Q2. Stops traveled by card vs. by ticket, per week, per transit type
// Shows how much riding is paid with transit cards versus one-ride tickets.
// ---------------------------------------------------------------------------
export function CardVsTicket() {
  const [asOf, setAsOf] = useState('2026-11-25');
  const [weeks, setWeeks] = useState('8');
  const { run, data, error, loading } = useApi();

  return (
    <section>
      <PageHeader tag="Q2" title="Card vs. Ticket Riding">
        Rides and stops traveled each week, split by how the rider paid, for each transit type.
      </PageHeader>
      <Form loading={loading} button="Run query"
        onSubmit={() => run(() => api.get('/analytical/card-vs-ticket', { asOf, weeks }))}>
        <Field label="Up to (not including)" type="date" value={asOf} onChange={setAsOf} required />
        <Field label="Weeks back" type="number" min="1" max="52" value={weeks} onChange={setWeeks} required />
      </Form>
      <Result loading={loading} error={error}>
        {data && <DataTable rows={data.data} />}
      </Result>
    </section>
  );
}

// ---------------------------------------------------------------------------
// Q3. Average ride distance per route + most popular routes and stops
// Distance comes from each stop's latitude/longitude, added up segment by
// segment between where the rider tapped in and tapped out.
// ---------------------------------------------------------------------------
export function RideDistance() {
  const [topStops, setTopStops] = useState('10');
  const { run, data, error, loading } = useApi();

  return (
    <section>
      <PageHeader tag="Q3" title="Ride Distance and Popular Stops">
        How far people ride on each route, how much of the route that is, and the busiest stops.
      </PageHeader>
      <Form loading={loading} button="Run query"
        onSubmit={() => run(() => api.get('/analytical/ride-distance', { topStops }))}>
        <Field label="How many top stops" type="number" min="1" max="100" value={topStops} onChange={setTopStops} />
      </Form>
      <Result loading={loading} error={error}>
        {data && (
          <>
            <h4>Routes by popularity</h4>
            <DataTable rows={data.routes} />
            <h4>Busiest stops</h4>
            <DataTable rows={data.topStops} />
          </>
        )}
      </Result>
    </section>
  );
}

// ---------------------------------------------------------------------------
// Q4. Spare-part supply vs. how fast it's being used, by type of work
// monthsOfSupply = units in stock / average units used per month last year.
// Under 1 month = "Reorder now", under 3 = "Reorder soon".
// ---------------------------------------------------------------------------
export function PartsSupply() {
  const [asOf, setAsOf] = useState('2026-11-25');
  const { run, data, error, loading } = useApi();

  return (
    <section>
      <PageHeader tag="Q4" title="Spare-Part Supply">
        Months of stock left for each part based on last year's usage, grouped by type of repair work.
      </PageHeader>
      <Form loading={loading} button="Run query"
        onSubmit={() => run(() => api.get('/analytical/parts-supply', { asOf }))}>
        <Field label="As of" type="date" value={asOf} onChange={setAsOf} required hint="Looks at the year before this date" />
      </Form>
      <Result loading={loading} error={error}>
        {data && <DataTable rows={data.data} />}
      </Result>
    </section>
  );
}

// ---------------------------------------------------------------------------
// Q5. Average weekly passenger revenue per route, for each month
// seasonalIndex > 1.00 means that month was busier than the route's average.
// ---------------------------------------------------------------------------
export function WeeklyRevenue() {
  const [start, setStart] = useState('2026-10-01');
  const [end, setEnd] = useState('2026-11-24');
  const { run, data, error, loading } = useApi();

  return (
    <section>
      <PageHeader tag="Q5" title="Weekly Revenue by Route">
        Average fare revenue per week for each route and month, split into card and ticket revenue.
      </PageHeader>
      <Form loading={loading} button="Run query"
        onSubmit={() => run(() => api.get('/analytical/weekly-revenue', { start, end }))}>
        <Field label="From" type="date" value={start} onChange={setStart} required />
        <Field label="To" type="date" value={end} onChange={setEnd} required hint="Ride data covers Oct - Nov 2026" />
      </Form>
      <Result loading={loading} error={error}>
        {data && <DataTable rows={data.data} />}
      </Result>
    </section>
  );
}
