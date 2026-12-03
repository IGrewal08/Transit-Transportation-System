// pages/scenarios.jsx
// One component per scenario (S1-S7). Each one is a form that calls the matching
// Express route in backend/scenario.js, which runs the SQL from le_tin_Queries.sql.
//
// Default values in the forms are taken from the sample data so every page
// returns something on the first click. Trips in the sample data run
// Oct 1 - Nov 30 2026, which is why the date fields default to late November.

import { useState } from 'react';
import { api } from '../api.js';
import { useApi } from '../useApi.js';
import { DataTable, Field, Form, PageHeader, Record, Result } from '../components.jsx';

const MODE_OPTIONS = [
  { value: '', label: 'Any' },
  { value: 'Rail', label: 'Rail' },
  { value: 'Bus', label: 'Bus' },
  { value: 'Ferry', label: 'Ferry' },
];

// ---------------------------------------------------------------------------
// S1. Check Available Routes
// A rider picks a stop (and optionally a mode and time window) and sees the
// trips that pass through it, plus which other routes they can transfer to.
// API: GET /api/scenario/routes
// ---------------------------------------------------------------------------
export function CheckRoutes() {
  const [stopName, setStopName] = useState('Westlake');
  const [mode, setMode] = useState('');
  const [from, setFrom] = useState('2026-11-26T06:00');
  const [to, setTo] = useState('2026-11-26T18:00');
  const { run, data, error, loading } = useApi();

  return (
    <section>
      <PageHeader tag="S1" title="Check Available Routes">
        Upcoming trips through a stop, where the stop falls on each route, and transfers.
      </PageHeader>
      <Form loading={loading} button="Search trips"
        onSubmit={() => run(() => api.get('/scenario/routes', { stopName, mode, from, to }))}>
        <Field label="Stop name" value={stopName} onChange={setStopName} hint="Part of a name works, e.g. Westlake" />
        <Field label="Mode" type="select" value={mode} onChange={setMode} options={MODE_OPTIONS} />
        <Field label="Departing after" type="datetime-local" value={from} onChange={setFrom} />
        <Field label="Departing before" type="datetime-local" value={to} onChange={setTo} />
      </Form>
      <Result loading={loading} error={error}>
        {data && (
          <>
            <p className="muted">{data.count} trip(s) found. Use the Trip Id and Id Stops values to buy a ticket (S4).</p>
            <DataTable rows={data.trips} />
          </>
        )}
      </Result>
    </section>
  );
}

// ---------------------------------------------------------------------------
// S2. Buy Spare Parts
// A maintenance manager looks up a part (stock + how many were used this year)
// and orders more. Ordering adds to Parts.quantity and records quantityLastBought.
// API: GET /api/scenario/parts, POST /api/scenario/parts/purchase
// ---------------------------------------------------------------------------
export function BuyParts() {
  const [search, setSearch] = useState('brake');
  const [partName, setPartName] = useState('Brake Pad Set');
  const [quantity, setQuantity] = useState('12');
  const lookup = useApi();
  const order = useApi();

  // after an order, refresh the lookup so the new stock level shows up
  async function placeOrder() {
    const ok = await order.run(() => api.post('/scenario/parts/purchase', { partName, quantity }));
    if (ok) lookup.run(() => api.get('/scenario/parts', { search }));
  }

  return (
    <section>
      <PageHeader tag="S2" title="Buy Spare Parts">
        Check stock and this year's usage for a part, then place an order.
      </PageHeader>

      <h3>1. Look up a part</h3>
      <Form loading={lookup.loading} button="Look up"
        onSubmit={() => lookup.run(() => api.get('/scenario/parts', { search }))}>
        <Field label="Part name contains" value={search} onChange={setSearch} hint="Leave blank to list every part" />
      </Form>
      <Result loading={lookup.loading} error={lookup.error}>
        {lookup.data && <DataTable rows={lookup.data.parts} />}
      </Result>

      <h3>2. Order more</h3>
      <Form loading={order.loading} button="Place order" onSubmit={placeOrder}>
        <Field label="Exact part name" value={partName} onChange={setPartName} required />
        <Field label="Quantity" type="number" min="1" value={quantity} onChange={setQuantity} required />
      </Form>
      <Result loading={order.loading} error={order.error}>
        {order.data && <Record title={order.data.message} record={order.data.part} />}
      </Result>
    </section>
  );
}

// ---------------------------------------------------------------------------
// S3. Find a Stop
// Search by stop name (shows every route serving it), or by route (shows the
// route's stops in order, with open/closed status and transfers).
// API: GET /api/scenario/stops
// ---------------------------------------------------------------------------
export function FindStop() {
  const [by, setBy] = useState('stop'); // 'stop' or 'route'
  const [stopName, setStopName] = useState('Burien');
  const [routeNumber, setRouteNumber] = useState('H Line');
  const { run, data, error, loading } = useApi();

  const search = () =>
    run(() => api.get('/scenario/stops', by === 'stop' ? { stopName } : { routeNumber }));

  return (
    <section>
      <PageHeader tag="S3" title="Find a Stop">
        Find a stop and the routes that serve it, or list every stop on a route in order.
      </PageHeader>
      <Form loading={loading} button="Search" onSubmit={search}>
        <Field label="Search by" type="select" value={by} onChange={setBy}
          options={[{ value: 'stop', label: 'Stop name' }, { value: 'route', label: 'Route number' }]} />
        {by === 'stop' ? (
          <Field label="Stop name" value={stopName} onChange={setStopName} hint="e.g. Burien, Westlake, Colman" required />
        ) : (
          <Field label="Route number" value={routeNumber} onChange={setRouteNumber} hint="e.g. 1 Line, H Line, SEA-BAI" required />
        )}
      </Form>
      <Result loading={loading} error={error}>
        {data && <DataTable rows={data.stops} empty="No matching stops." />}
      </Result>
    </section>
  );
}

// ---------------------------------------------------------------------------
// S4. Purchase a Ticket
// A passenger buys a one-ride ticket for a specific trip between two stops.
// The fare is the base fare for the transit type + $0.25 per stop (BL-1).
// The database trigger (BL-5) rejects stops that aren't on the route or are in
// the wrong order, closed stops, and full trips.
// API: POST /api/scenario/tickets/purchase
// ---------------------------------------------------------------------------
export function PurchaseTicket() {
  const [idPassenger, setIdPassenger] = useState('13');
  const [idTripScheduler, setTrip] = useState('729');
  const [startStopId, setStart] = useState('6');
  const [endStopId, setEnd] = useState('17');
  const [purchaseTime, setPurchaseTime] = useState('2026-11-25T18:30');
  const { run, data, error, loading } = useApi();

  return (
    <section>
      <PageHeader tag="S4" title="Purchase a Ticket">
        Buy a one-ride ticket for a trip. Get trip and stop IDs from Check Available Routes (S1) or Find a Stop (S3).
      </PageHeader>
      <Form loading={loading} button="Buy ticket"
        onSubmit={() => run(() => api.post('/scenario/tickets/purchase',
          { idPassenger, idTripScheduler, startStopId, endStopId, purchaseTime }))}>
        <Field label="Passenger ID" type="number" min="1" value={idPassenger} onChange={setIdPassenger} required />
        <Field label="Trip ID" type="number" min="1" value={idTripScheduler} onChange={setTrip} required
          hint="729 = 1 Line, Nov 26 6:00 AM" />
        <Field label="From stop ID" type="number" min="1" value={startStopId} onChange={setStart} required
          hint="6 = Westlake Station" />
        <Field label="To stop ID" type="number" min="1" value={endStopId} onChange={setEnd} required
          hint="17 = SeaTac/Airport Station" />
        <Field label="Purchase time" type="datetime-local" value={purchaseTime} onChange={setPurchaseTime}
          hint="Blank = now (sample trips are in Oct-Nov 2026)" />
      </Form>
      <Result loading={loading} error={error}>
        {data && <Record title={data.message} record={data.ticket} />}
      </Result>
    </section>
  );
}

// ---------------------------------------------------------------------------
// S5. Find Available Mechanics
// For a maintenance task: list crew who are available, have the specialty the
// task needs, and aren't on an overlapping shift (least busy first), then
// assign one. The trigger (BL-10) checks the same rules on insert.
// API: GET /api/scenario/mechanics, POST /api/scenario/mechanics/assign
// ---------------------------------------------------------------------------
export function FindMechanics() {
  const [taskId, setTaskId] = useState('82');
  const [crewId, setCrewId] = useState('');
  const [assignedTime, setAssignedTime] = useState('2026-11-25T08:15');
  const search = useApi();
  const assign = useApi();

  async function doAssign() {
    const ok = await assign.run(() => api.post('/scenario/mechanics/assign',
      { taskId, idMaintenanceCrew: crewId, assignedTime }));
    if (ok) search.run(() => api.get('/scenario/mechanics', { taskId })); // refresh candidates
  }

  return (
    <section>
      <PageHeader tag="S5" title="Find Available Mechanics">
        See who can work a maintenance task, then put them on the task's shift.
      </PageHeader>

      <h3>1. Candidates for a task</h3>
      <Form loading={search.loading} button="Find mechanics"
        onSubmit={() => search.run(() => api.get('/scenario/mechanics', { taskId }))}>
        <Field label="Maintenance task ID" type="number" min="1" value={taskId} onChange={setTaskId} required
          hint="82 = pantograph arcing on the Tacoma Link streetcar" />
      </Form>
      <Result loading={search.loading} error={search.error}>
        {search.data && (
          <>
            <Record title="Task" record={search.data.task} />
            <h4>Available mechanics ({search.data.count})</h4>
            <DataTable rows={search.data.candidates} empty="Nobody available with that specialty for this shift." />
          </>
        )}
      </Result>

      <h3>2. Assign</h3>
      <Form loading={assign.loading} button="Assign to shift" onSubmit={doAssign}>
        <Field label="Task ID" type="number" min="1" value={taskId} onChange={setTaskId} required />
        <Field label="Crew ID" type="number" min="1" value={crewId} onChange={setCrewId}
          hint="Blank = least busy candidate" />
        <Field label="Assigned time" type="datetime-local" value={assignedTime} onChange={setAssignedTime} />
      </Form>
      <Result loading={assign.loading} error={assign.error}>
        {assign.data && (
          <>
            <p className="success">{assign.data.message}</p>
            <DataTable rows={assign.data.shiftCrew} />
          </>
        )}
      </Result>
    </section>
  );
}

// ---------------------------------------------------------------------------
// S6. Purchase a Transit Card (then ride with it)
// Sign up a new passenger and issue a card (one valid card per passenger, BL-6),
// then record a ride: tap in + tap out. The tap-out trigger (BL-8) works out
// the fare: base fare + $0.25 per stop, minus the card's discount.
// API: POST /api/scenario/card/purchase, POST /api/scenario/card/ride
// ---------------------------------------------------------------------------
export function PurchaseCard() {
  const [idPassenger, setIdPassenger] = useState(''); // blank = sign up a new passenger
  const [firstName, setFirstName] = useState('Avery');
  const [lastName, setLastName] = useState('Nguyen');
  const [phoneNumber, setPhone] = useState('');
  const [discount, setDiscount] = useState('0.10');
  const [cardNumber, setCardNumber] = useState('');
  const [idTripScheduler, setTrip] = useState('729');
  const [startStopId, setStart] = useState('16');
  const [endStopId, setEnd] = useState('18');
  const buy = useApi();
  const ride = useApi();

  async function buyCard() {
    // with a passenger ID the card goes to that existing passenger (the name
    // fields are ignored); without one, a new passenger is created first
    const body = idPassenger
      ? { idPassenger, discount }
      : { firstName, lastName, phoneNumber, discount };
    const result = await buy.run(() => api.post('/scenario/card/purchase', body));
    if (result) setCardNumber(String(result.card.cardNumber)); // fill in step 2 for the user
  }

  return (
    <section>
      <PageHeader tag="S6" title="Purchase a Transit Card">
        Sign up a passenger and issue a card, then ride with it to see the discounted fare.
      </PageHeader>

      <h3>1. Buy a card</h3>
      <Form loading={buy.loading} button="Issue card" onSubmit={buyCard}>
        <Field label="Existing passenger ID" type="number" min="1" value={idPassenger} onChange={setIdPassenger}
          hint="Blank = new passenger from the name fields" />
        <Field label="First name" value={firstName} onChange={setFirstName} required={!idPassenger} />
        <Field label="Last name" value={lastName} onChange={setLastName} required={!idPassenger} />
        <Field label="Phone" value={phoneNumber} onChange={setPhone} hint="Optional, must be unique" />
        <Field label="Discount" type="number" step="0.01" min="0" max="1" value={discount} onChange={setDiscount}
          hint="0.10 = 10% off (e.g. reduced fare)" />
      </Form>
      <Result loading={buy.loading} error={buy.error}>
        {buy.data && <Record title={buy.data.message} record={buy.data.card} />}
      </Result>

      <h3>2. Ride with the card</h3>
      <Form loading={ride.loading} button="Tap in + tap out"
        onSubmit={() => ride.run(() => api.post('/scenario/card/ride',
          { cardNumber, idTripScheduler, startStopId, endStopId }))}>
        <Field label="Card number" type="number" value={cardNumber} onChange={setCardNumber} required />
        <Field label="Trip ID" type="number" value={idTripScheduler} onChange={setTrip} required />
        <Field label="Tap in at stop ID" type="number" value={startStopId} onChange={setStart} required
          hint="16 = Tukwila Intl Blvd" />
        <Field label="Tap out at stop ID" type="number" value={endStopId} onChange={setEnd} required
          hint="18 = Angle Lake" />
      </Form>
      <Result loading={ride.loading} error={ride.error}>
        {ride.data && <Record title={ride.data.message} record={ride.data.ride} />}
      </Result>
    </section>
  );
}

// ---------------------------------------------------------------------------
// S7. Check Transit Type
// Look up a transit type (Link light rail, RapidRide, ferries ...): agency,
// hub stop, the routes its vehicles run, and how many vehicles are in service.
// A vehicle is out of service while it has an open priority-1 task (BL-2).
// API: GET /api/scenario/transit/type
// ---------------------------------------------------------------------------
export function CheckTransitType() {
  const [name, setName] = useState('');
  const [now, setNow] = useState('2026-11-25T12:00');
  const { run, data, error, loading } = useApi();

  return (
    <section>
      <PageHeader tag="S7" title="Check Transit Type">
        Agency, hub stop, routes and how many vehicles are in service for each transit type.
      </PageHeader>
      <Form loading={loading} button="Look up" onSubmit={() => run(() => api.get('/scenario/transit/type', { name, now }))}>
        <Field label="Name, mode or description" value={name} onChange={setName} hint="e.g. ferry, rail, RapidRide. Blank = all" />
        <Field label="As of" type="datetime-local" value={now} onChange={setNow} hint="Blank = now" />
      </Form>
      <Result loading={loading} error={error}>
        {data && <DataTable rows={data.transitTypes} />}
      </Result>
    </section>
  );
}
