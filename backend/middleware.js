// Input checks for the 7 scenarios. Each one cleans up the request and puts
// what the route needs on req.scenarioData. Business rules themselves (BL-1 to
// BL-10) are enforced by the triggers in db/schema.sql; a trigger rejection
// comes back as a 400 from the error handler in server.js.

const DATE_RE = /^\d{4}-\d{2}-\d{2}$/;
const DATETIME_RE = /^\d{4}-\d{2}-\d{2}[ T]\d{2}:\d{2}(:\d{2})?$/;
const MODES = ['Rail', 'Ferry', 'Bus'];

function badRequest(res, message) {
  return res.status(400).json({ error: message });
}

function isBlank(v) {
  return v === undefined || v === null || String(v).trim() === '';
}

function text(v) {
  return isBlank(v) ? null : String(v).trim();
}

// positive integer or null; NaN if it was given but isn't one
function id(v) {
  if (isBlank(v)) return null;
  const n = Number(v);
  return Number.isInteger(n) && n > 0 ? n : NaN;
}

// 'YYYY-MM-DD HH:MM[:SS]' or 'YYYY-MM-DD' -> MySQL DATETIME string, or null; false if bad
function datetime(v) {
  if (isBlank(v)) return null;
  const s = String(v).trim();
  if (DATE_RE.test(s)) return `${s} 00:00:00`;
  if (!DATETIME_RE.test(s)) return false;
  const t = s.replace('T', ' ');
  return t.length === 16 ? `${t}:00` : t;
}

// S1. Check Available Routes  GET /routes?stopName=&mode=&from=&to=
export function validateRoute(req, res, next) {
  const { stopName, mode, from, to } = req.query;
  const fromTime = datetime(from);
  const toTime = datetime(to);

  if (fromTime === false || toTime === false) {
    return badRequest(res, 'from/to must be YYYY-MM-DD or YYYY-MM-DD HH:MM.');
  }
  const m = text(mode);
  const modeName = m && MODES.find((x) => x.toLowerCase() === m.toLowerCase());
  if (m && !modeName) {
    return badRequest(res, `mode must be one of ${MODES.join(', ')}.`);
  }

  req.scenarioData = {
    stopName: text(stopName),
    mode: modeName || null,
    fromTime,
    toTime,
  };
  return next();
}

// S2a. Look up a part  GET /parts?search=&asOf=
export function validatePartSearch(req, res, next) {
  const asOf = datetime(req.query.asOf);
  if (asOf === false) return badRequest(res, 'asOf must be YYYY-MM-DD.');
  req.scenarioData = {
    search: text(req.query.search),
    asOf: asOf ? asOf.slice(0, 10) : null,
  };
  return next();
}

// S2b. Buy spare parts  POST /parts/purchase { idParts | partName, quantity }
export function validatePartPurchase(req, res, next) {
  const { idParts, partName, quantity } = req.body ?? {};
  const partId = id(idParts);
  const qty = Number(quantity);

  if (Number.isNaN(partId)) return badRequest(res, 'idParts must be a positive integer.');
  if (partId === null && !text(partName)) {
    return badRequest(res, 'Provide idParts or partName.');
  }
  if (!Number.isInteger(qty) || qty <= 0) {
    return badRequest(res, 'quantity must be a positive integer.');
  }

  req.scenarioData = { idParts: partId, partName: text(partName), quantity: qty };
  return next();
}

// S3. Find a Stop  GET /stops?stopName=  or  GET /stops?routeNumber= | idRoutes=
export function validateStopSearch(req, res, next) {
  const { stopName, routeNumber, idRoutes } = req.query;
  const routeId = id(idRoutes);

  if (Number.isNaN(routeId)) return badRequest(res, 'idRoutes must be a positive integer.');
  if (!text(stopName) && !text(routeNumber) && routeId === null) {
    return badRequest(res, 'Provide stopName, or routeNumber / idRoutes.');
  }

  req.scenarioData = {
    stopName: text(stopName),
    routeNumber: text(routeNumber),
    idRoutes: routeId,
  };
  return next();
}

// S4. Purchase a Ticket
// POST /tickets/purchase { idPassenger, idTripScheduler, startStopId, endStopId, purchaseTime? }
export function validateTicketPurchase(req, res, next) {
  const body = req.body ?? {};
  const fields = ['idPassenger', 'idTripScheduler', 'startStopId', 'endStopId'];
  const data = {};

  for (const f of fields) {
    data[f] = id(body[f]);
    if (data[f] === null || Number.isNaN(data[f])) {
      return badRequest(res, `${f} is required and must be a positive integer.`);
    }
  }
  if (data.startStopId === data.endStopId) {
    return badRequest(res, 'startStopId and endStopId must be different stops.');
  }
  const purchaseTime = datetime(body.purchaseTime);
  if (purchaseTime === false) {
    return badRequest(res, 'purchaseTime must be YYYY-MM-DD HH:MM.');
  }

  req.scenarioData = { ...data, purchaseTime };
  return next();
}

// S5a. Find Available Mechanics  GET /mechanics?taskId=  or  ?specialty=&available=
export function validateMechanicSearch(req, res, next) {
  const { taskId, specialty, available } = req.query;
  const task = id(taskId);

  if (Number.isNaN(task)) return badRequest(res, 'taskId must be a positive integer.');
  let avail = null;
  if (!isBlank(available)) {
    const a = String(available).toLowerCase();
    if (['1', 'true', 'yes'].includes(a)) avail = 1;
    else if (['0', 'false', 'no'].includes(a)) avail = 0;
    else return badRequest(res, 'available must be true or false.');
  }

  req.scenarioData = { taskId: task, specialty: text(specialty), available: avail };
  return next();
}

// S5b. Assign a mechanic  POST /mechanics/assign { taskId, idMaintenanceCrew?, assignedTime? }
export function validateMechanicAssign(req, res, next) {
  const body = req.body ?? {};
  const task = id(body.taskId);
  const crew = id(body.idMaintenanceCrew);
  const assignedTime = datetime(body.assignedTime);

  if (task === null || Number.isNaN(task)) {
    return badRequest(res, 'taskId is required and must be a positive integer.');
  }
  if (Number.isNaN(crew)) return badRequest(res, 'idMaintenanceCrew must be a positive integer.');
  if (assignedTime === false) return badRequest(res, 'assignedTime must be YYYY-MM-DD HH:MM.');

  req.scenarioData = { taskId: task, idMaintenanceCrew: crew, assignedTime };
  return next();
}

// S6a. Purchase a Transit Card
// POST /card/purchase { idPassenger } or { firstName, lastName, phoneNumber? }, plus discount? purchaseTime?
export function validateCardPurchase(req, res, next) {
  const body = req.body ?? {};
  const passenger = id(body.idPassenger);
  const discount = isBlank(body.discount) ? 0 : Number(body.discount);
  const purchaseTime = datetime(body.purchaseTime);

  if (Number.isNaN(passenger)) return badRequest(res, 'idPassenger must be a positive integer.');
  if (passenger === null && (!text(body.firstName) || !text(body.lastName))) {
    return badRequest(res, 'Provide idPassenger, or firstName and lastName for a new passenger.');
  }
  if (Number.isNaN(discount) || discount < 0 || discount > 1) {
    return badRequest(res, 'discount must be between 0 and 1 (0.10 = 10% off).');
  }
  if (purchaseTime === false) return badRequest(res, 'purchaseTime must be YYYY-MM-DD HH:MM.');

  req.scenarioData = {
    idPassenger: passenger,
    firstName: text(body.firstName),
    lastName: text(body.lastName),
    phoneNumber: text(body.phoneNumber),
    discount: Number(discount.toFixed(2)),
    purchaseTime,
  };
  return next();
}

// S6b. Ride with a card (tap in + tap out)
// POST /card/ride { cardNumber, idTripScheduler, startStopId, endStopId, tapInTime?, tapOutTime? }
export function validateCardRide(req, res, next) {
  const body = req.body ?? {};
  const data = {};
  for (const f of ['cardNumber', 'idTripScheduler', 'startStopId', 'endStopId']) {
    data[f] = id(body[f]);
    if (data[f] === null || Number.isNaN(data[f])) {
      return badRequest(res, `${f} is required and must be a positive integer.`);
    }
  }
  const tapInTime = datetime(body.tapInTime);
  const tapOutTime = datetime(body.tapOutTime);
  if (tapInTime === false || tapOutTime === false) {
    return badRequest(res, 'tapInTime/tapOutTime must be YYYY-MM-DD HH:MM.');
  }

  req.scenarioData = { ...data, tapInTime, tapOutTime };
  return next();
}

// S7. Check Transit Type  GET /transit/type?name=&now=
export function validateTransitType(req, res, next) {
  const now = datetime(req.query.now);
  if (now === false) return badRequest(res, 'now must be YYYY-MM-DD HH:MM.');
  req.scenarioData = { name: text(req.query.name), now };
  return next();
}

// shared by the analytical routes: ?asOf=2026-11-25 style date params
export function dateParam(value, fallback) {
  if (isBlank(value)) return fallback;
  const s = String(value).trim();
  return DATE_RE.test(s) ? s : false;
}
