// components.jsx
// Shared building blocks used by every page: form fields, a results table,
// and the box that shows loading / errors / results.

/**
 * A labeled input. `hint` shows a short example under the field.
 * Pass type="select" with `options` for a dropdown.
 */
export function Field({ label, value, onChange, hint, type = 'text', options, required, ...rest }) {
  return (
    <label className="field">
      <span className="field-label">
        {label}
        {required && <span className="required"> *</span>}
      </span>
      {type === 'select' ? (
        <select value={value} onChange={(e) => onChange(e.target.value)} {...rest}>
          {options.map((o) => (
            <option key={o.value} value={o.value}>
              {o.label}
            </option>
          ))}
        </select>
      ) : (
        <input
          type={type}
          value={value}
          required={required}
          onChange={(e) => onChange(e.target.value)}
          {...rest}
        />
      )}
      {hint && <span className="field-hint">{hint}</span>}
    </label>
  );
}

/** Wraps a set of fields with a submit button. */
export function Form({ onSubmit, button, loading, children }) {
  return (
    <form
      className="form"
      onSubmit={(e) => {
        e.preventDefault(); // stop the browser from reloading the page
        onSubmit();
      }}
    >
      <div className="form-fields">{children}</div>
      <button type="submit" disabled={loading}>
        {loading ? 'Working…' : button}
      </button>
    </form>
  );
}

/** Turns a camelCase column name from SQL into a readable header. */
function prettyHeader(key) {
  return key.replace(/([a-z])([A-Z])/g, '$1 $2').replace(/^./, (c) => c.toUpperCase());
}

/**
 * Renders an array of row objects (what mysql2 returns) as an HTML table.
 * Columns come from the keys of the first row, so it works for any query.
 */
export function DataTable({ rows, empty = 'No rows returned.' }) {
  if (!rows || rows.length === 0) return <p className="muted">{empty}</p>;
  const columns = Object.keys(rows[0]);
  return (
    <div className="table-wrap">
      <table>
        <thead>
          <tr>
            {columns.map((c) => (
              <th key={c}>{prettyHeader(c)}</th>
            ))}
          </tr>
        </thead>
        <tbody>
          {rows.map((row, i) => (
            <tr key={i}>
              {columns.map((c) => (
                <td key={c}>{row[c] === null ? <span className="muted">—</span> : String(row[c])}</td>
              ))}
            </tr>
          ))}
        </tbody>
      </table>
    </div>
  );
}

/** Shows key/value pairs for a single record (e.g. the ticket that was just bought). */
export function Record({ title, record }) {
  if (!record) return null;
  return (
    <div className="record">
      {title && <h4>{title}</h4>}
      <dl>
        {Object.entries(record).map(([k, v]) => (
          <div key={k}>
            <dt>{prettyHeader(k)}</dt>
            <dd>{v === null ? '—' : String(v)}</dd>
          </div>
        ))}
      </dl>
    </div>
  );
}

/**
 * The output area under a form. Shows a spinner message while loading, the
 * server's error message in red (this is where business-rule rejections like
 * "BL-6: passenger already has a valid transit card" appear), or the children.
 */
export function Result({ loading, error, children }) {
  if (loading) return <p className="muted">Loading…</p>;
  if (error) return <p className="error">{error}</p>;
  return children ?? null;
}

/** Page header with the scenario / query number, title and a one-line description. */
export function PageHeader({ tag, title, children }) {
  return (
    <header className="page-header">
      <span className="tag">{tag}</span>
      <h2>{title}</h2>
      <p>{children}</p>
    </header>
  );
}
