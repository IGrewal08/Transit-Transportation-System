import pool from './db';

function badRequest(res, message, details = null) {
  return res
    .status(400)
    .json({ error: message, ...(details ? { details } : {}) });
}

// 1. Check Available Route (filter by vehicleType, stopName, or scheduleTime HH:MM / DATETIME)
export async function validateRoute(req, res, next) {
  const { vehicleType, stopName, scheduleTime } = req.query;

  if (
    scheduleTime &&
    Number.isNaN(Date.parse(scheduleTime)) &&
    !/^\d{2}:\d{2}(:\d{2})?$/.test(scheduleTime)
  ) {
    return badRequest(
      res,
      'Invalid scheduleTime format. Use ISO datetime or HH:MM.',
    );
  }

  req.scenarioData = {
    vehicleType: vehicleType ? String(vehicleType).trim() : null,
    stopName: stopName ? String(stopName).trim() : null,
    scheduleTime: scheduleTime ? String(scheduleTime).trim() : null,
  };
  return next();
}

// 2. Buy Spare Parts (mechanic purchases part by name + quantity, checks stock & last order)
export async function validatePartPurchase(req, res, next) {
  const { partName, quantity, taskId, supplierId, markReceived } = req.body;
  const qty = Number(quantity);

  if (!partName || typeof partName !== 'string' || !partName.trim()) {
    return res.status(400).json({ error: 'partName is required.' });
  }
  if (!Number.isInteger(qty) || qty <= 0) {
    return res
      .status(400)
      .json({ error: 'quantity must be a positive integer.' });
  }

  try {
    const [rows] = await pool.query(
      'SELECT * FROM Part WHERE LOWER(name) = LOWER(?) LIMIT 1',
      [partName.trim()],
    );

    if (rows.length === 0) {
      return res
        .status(404)
        .json({ error: `Part '${partName.trim()}' not found.` });
    }

    req.scenarioData = {
      part: rows[0],
      quantity: qty,
      taskId: taskId ? Number(taskId) : null,
      supplierId: supplierId ? Number(supplierId) : rows[0].supplier_id,
      markReceived: markReceived !== undefined ? Boolean(markReceived) : true,
    };
    return next();
  } catch (err) {
    return next(err);
  }
}

// 3. Find a Stop (by stopName or by idRoutes)
export async function validateStopSearch(req, res, next) {
  const { stopName, idRoutes } = req.query;

  if (!stopName && !idRoutes) {
    return badRequest(
      res,
      'Provide either name or route_id to search for stops.',
    );
  }

  if (
    idRoutes !== undefined &&
    idRoutes !== '' &&
    (!Number.isInteger(Number(idRoutes)) || Number(idRoutes) <= 0)
  ) {
    return badRequest(res, 'route_id must be a positive integer.');
  }

  req.scenarioData = {
    stopName: stopName ? String(stopName).trim() : null,
    idRoutes: idRoutes ? Number(idRoutes) : null,
  };
  return next();
}

// 4. Purchase a Ticket (by idRoutes OR startStop + endStop connected on a single route)
export async function validateTicketPurchase(req, res, next) {
  const { idPassenger, idRoutes, startStopId, endStopId } = req.body;
  const passengerId = Number(idPassenger);

  if (!Number.isInteger(passengerId) || passengerId <= 0) {
    return badRequest(res, 'Valid rider_id is required.');
  }

  const hasRoute =
    idRoutes !== undefined && idRoutes !== null && idRoutes !== '';
  const hasStops =
    startStopId !== undefined &&
    startStopId !== null &&
    startStopId !== '' &&
    endStopId !== undefined &&
    endStopId !== null &&
    endStopId !== '';

  if (!hasRoute && !hasStops) {
    return badRequest(
      res,
      'Provide either route_id or both start_stop_id and end_stop_id.',
    );
  }

  if (hasStops && Number(startStopId) === Number(endStopId)) {
    return badRequest(
      res,
      'startStopId and endStopId must be different stops.',
    );
  }

  try {
    const [pax] = await pool.query(
      'SELECT rider_id FROM Rider WHERE rider_id = ? LIMIT 1',
      [passengerId],
    );
    if (pax.length === 0) {
      return res
        .status(404)
        .json({ error: `Passenger ${passengerId} not found.` });
    }

    req.scenarioData = {
      idPassenger: passengerId,
      idRoutes: hasRoute ? Number(idRoutes) : null,
      startStopId: hasStops ? Number(startStopId) : null,
      endStopId: hasStops ? Number(endStopId) : null,
    };
    return next();
  } catch (err) {
    return next(err);
  }
}

// 5. Find Available Mechanics (by specialty and/or availability status)
export async function validateMechanicSearch(req, res, next) {
  const { specialty, status } = req.query;

  req.scenarioData = {
    specialty: specialty ? String(specialty).trim() : null,
    status: status ? String(status).trim() : null,
  };
  return next();
}

// 6. Purchase a Card (one card per passenger, balance, expirationDate)
export async function validateCardPurchase(req, res, next) {
  const { riderId, fareTypeId, initialBalance, cardNumber } = req.body;
  const parsedRiderId =
    riderId !== undefined && riderId !== null && riderId !== ''
      ? Number(riderId)
      : null;
  const parsedFareTypeId = Number(fareTypeId ?? 1);
  const balance = Number(initialBalance ?? 0);

  if (
    parsedRiderId !== null &&
    (!Number.isInteger(parsedRiderId) || parsedRiderId <= 0)
  ) {
    return res
      .status(400)
      .json({ error: 'rider_id must be a positive integer or omitted.' });
  }
  if (!Number.isInteger(parsedFareTypeId) || parsedFareTypeId <= 0) {
    return res.status(400).json({ error: 'Valid fareTypeId is required.' });
  }
  if (Number.isNaN(balance) || balance < 0) {
    return res
      .status(400)
      .json({ error: 'initialBalance must be 0 or greater.' });
  }

  try {
    if (parsedRiderId !== null) {
      const [riderRows] = await pool.query(
        'SELECT rider_id FROM Rider WHERE rider_id = ? LIMIT 1',
        [parsedRiderId],
      );
      if (riderRows.length === 0) {
        return res
          .status(404)
          .json({ error: `Rider ${parsedRiderId} not found.` });
      }

      const [existingCards] = await pool.query(
        'SELECT card_id, card_number, status, balance FROM TransitCard WHERE rider_id = ? LIMIT 1',
        [parsedRiderId],
      );
      if (existingCards.length > 0) {
        return res.status(409).json({
          error: `Rider ${parsedRiderId} already has a transit card.`,
          existingCard: existingCards[0],
        });
      }
    }

    const [fareRows] = await pool.query(
      'SELECT fare_type_id FROM FareType WHERE fare_type_id = ? LIMIT 1',
      [parsedFareTypeId],
    );
    if (fareRows.length === 0) {
      return res
        .status(404)
        .json({ error: `FareType ${parsedFareTypeId} not found.` });
    }

    const generatedCardNumber =
      cardNumber && String(cardNumber).trim()
        ? String(cardNumber).trim().padEnd(16, '0').slice(0, 16)
        : String(
            Math.floor(1000000000000000 + Math.random() * 9000000000000000),
          );

    req.scenarioData = {
      riderId: parsedRiderId,
      fareTypeId: parsedFareTypeId,
      initialBalance: Number(balance.toFixed(2)),
      cardNumber: generatedCardNumber,
    };
    return next();
  } catch (err) {
    return next(err);
  }
}

// 7. Check Transit Type (search by transit type name: bus, ferry/boat, rail)
export async function validateTransitType(req, res, next) {
  const { name } = req.query;
  req.scenarioData = {
    name: name ? String(name).trim() : null,
  };
  return next();
}
