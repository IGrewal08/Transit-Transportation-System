# Frontend (React + Vite)

The web UI for the Transit Transportation System. See the main [README](../README.md) for how to set up
the database and backend first.

```
npm install
npm run dev      # http://localhost:5173, forwards /api to the backend on port 3000
npm run build    # production build in dist/
```

Code layout:

- `src/App.jsx` – sidebar and page switching (the URL hash picks the page, e.g. `#s4`)
- `src/pages/scenarios.jsx` – S1 to S7, one component each
- `src/pages/analytics.jsx` – Q1 to Q5, one component each
- `src/api.js` – every request to the backend goes through here
- `src/useApi.js` – hook that tracks loading / result / error for a request
- `src/components.jsx` – shared form fields, results table and record view
