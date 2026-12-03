// api.js
// Every call the UI makes to the database goes through here.
//
// The browser never talks to MySQL directly. The flow is:
//   React page -> fetch('/api/...') -> Express backend (backend/) -> MySQL (le_tin_db)
// In development, Vite forwards /api/* to http://localhost:3000 (see vite.config.js),
// so the frontend and backend can run on different ports without CORS setup.

/**
 * Turn an object into a query string, skipping empty values.
 * { stopName: 'Westlake', mode: '' } -> '?stopName=Westlake'
 */
function toQueryString(params = {}) {
  const parts = Object.entries(params)
    .filter(([, v]) => v !== undefined && v !== null && String(v).trim() !== '')
    .map(([k, v]) => `${encodeURIComponent(k)}=${encodeURIComponent(String(v).trim())}`);
  return parts.length ? `?${parts.join('&')}` : '';
}

/**
 * Send a request and return the parsed JSON body.
 * If the server answers with an error status (400 from a validation check or a
 * business-rule trigger, 404, 500 ...) this throws an Error carrying the
 * server's message, so pages can show it to the user.
 */
async function request(method, path, { params, body } = {}) {
  const res = await fetch(`/api${path}${toQueryString(params)}`, {
    method,
    headers: body ? { 'Content-Type': 'application/json' } : undefined,
    body: body ? JSON.stringify(body) : undefined,
  });

  let data;
  try {
    data = await res.json();
  } catch {
    // the backend always sends JSON; if it didn't, the server is probably down
    throw new Error(`Server returned ${res.status} with no JSON. Is the backend running?`);
  }
  if (!res.ok) {
    throw new Error(data?.error || `Request failed with status ${res.status}`);
  }
  return data;
}

export const api = {
  get: (path, params) => request('GET', path, { params }),
  post: (path, body) => request('POST', path, { body }),
};
