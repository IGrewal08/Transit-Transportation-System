// useApi.js
// A small React hook that every page uses to run one API call and keep track of
// its state (loading, the data that came back, or the error message).

import { useCallback, useState } from 'react';

/**
 * Usage:
 *   const { run, data, error, loading } = useApi();
 *   run(() => api.get('/scenario/stops', { stopName }));
 *
 * run() clears the previous result, waits for the call, then stores either the
 * response (data) or the error message (error).
 */
export function useApi() {
  const [data, setData] = useState(null);
  const [error, setError] = useState(null);
  const [loading, setLoading] = useState(false);

  const run = useCallback(async (call) => {
    setLoading(true);
    setError(null);
    setData(null);
    try {
      const result = await call();
      setData(result);
      return result;
    } catch (err) {
      setError(err.message);
      return null;
    } finally {
      setLoading(false);
    }
  }, []);

  return { run, data, error, loading };
}
