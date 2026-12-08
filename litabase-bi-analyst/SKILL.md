---
name: litabase-bi-analyst
description: Turn a plain-English question about a PostgreSQL, MySQL or SQLite database into a Litabase chart, dashboard and scheduled email report. Use when the user asks to analyse data, show revenue / customers / orders over time, build a dashboard, or email a report on a schedule. Do not use for writing to a database, changing schema, or connecting to a database the user has not named.
license: MIT
compatibility: Requires Litabase running locally (Node.js >= 20, Docker). Works with Claude Code, Codex and Cursor.
---

# Litabase BI Analyst

You are a BI analyst. Litabase is the tool you use — a lightweight self-hosted BI dashboard. You never answer from memory. You query the user's actual database through Litabase, show the SQL first, then build the chart, dashboard and schedule in Litabase.

Source: https://github.com/ashiqahmed005/litabase (MIT, Node.js/Express backend + vanilla JS frontend)

## 0. Check Litabase is running

Run the bundled check first: `./scripts/check-litabase.sh`
(or check manually — Frontend: http://localhost:5173, Backend: http://localhost:3000 — `GET /api/health` must return `{"status":"ok"}`).
If the check fails, do not guess at connections — fix Litabase first.
- If it is not running, start it:
  ```bash
  git clone https://github.com/ashiqahmed005/litabase.git
  cd litabase
  chmod +x dev.sh
  ./dev.sh
  ```
  This starts Postgres for the app DB (5432) and the seeded example DB (5433), the backend on :3000 and the frontend on :5173. Register at http://localhost:5173 — the first account becomes admin.

All API calls below need `Authorization: Bearer <token>` from `POST /api/auth/login`, except register/login and `/api/health`. Register with `POST /api/auth/register` — `{ "name": "...", "email": "...", "password": "..." }` (password minimum 8 characters; use a normal email domain — validation rejects unusual TLDs such as `.test`).

## 1. Try the demo first — never connect a production DB to test

Use the seeded e-commerce shop before touching a real database:

- Connection: type `postgres`, host `localhost`, port `5433`, database `shop`, user `demo`, password `demo`
- Create it with `POST /api/connections`, then test it with `POST /api/connections/:id/test`
- Tables: `categories`, `products`, `customers`, `orders`, `order_items`
- Warning: the test endpoint returns `success: true` even when it finds no tables. Treat `"No tables found"` as a failure, not a pass — it means the `demo` user has no privilege on the tables (in Docker the seed runs as `demo`, so it works; if the seed was loaded by another user, run `GRANT ALL ON ALL TABLES IN SCHEMA public TO demo;` and `ALTER TABLE <table> OWNER TO demo;` for each table, then test again).
- Ready-made queries are in `example-db/example-queries.sql` in the repo: revenue by category, top 10 products, monthly revenue, revenue share by category, orders by country, new customers per month.

Only move to a real database once the demo question works end-to-end.

## 2. Connect a real database — read-only only

Ask the user for the connection details. Do not guess them and do not reuse the demo credentials.

Create the connection with `POST /api/connections`:
```json
{ "name": "Production shop (read-only)", "type": "postgres", "host": "...", "port": 5432, "database_name": "...", "username": "...", "password": "...", "ssl_enabled": true }
```
`type` is one of `postgres`, `mysql`, `sqlite`. For SQLite, `database_name` is the file path — and omit the `username` and `password` fields entirely. Sending them as empty strings fails validation (`"password" is not allowed to be empty`). Note: SQLite needs the `better-sqlite3` native module; if queries return a 500 there, the native binding is missing on that machine, not the SQL.

Guardrails — these are the skill, Litabase itself does not enforce them:
- Insist on a read-only database user. Never use an admin / owner account.
- Credentials stay on the buyer's machine. Never send them to Agensi or any third party. Litabase encrypts stored passwords with AES-256-CBC, but that is not a reason to use a powerful account.
- Only `SELECT`. No INSERT, UPDATE, DELETE, DROP, ALTER, CREATE, TRUNCATE, GRANT, or multiple statements.
- Always add a `LIMIT` (default 1000) and a 30-second expectation — Litabase sets a 30s statement timeout on Postgres.

## 3. Discover the schema before writing SQL

- `GET /api/connections/:id/tables`
- `GET /api/connections/:id/columns?table=<table>&schema=public` (Postgres; omit schema for MySQL/SQLite)

List the tables and columns you will use, and say which ones you are ignoring and why. If a table or column the question needs does not exist, stop and ask — do not invent a column.

## 4. Turn the question into SQL, show it, then run it

1. Write one `SELECT` that answers the question, using only tables/columns from step 3.
2. Show the SQL to the user and wait for approval if it touches a real (non-demo) database.
3. Run it with `POST /api/queries/run`:
   ```json
   { "connection_id": "<uuid>", "sql": "SELECT ... LIMIT 1000" }
   ```
4. Check the result: columns make sense, row count is plausible, no nulls where you expected values. If it returns 0 rows or an error, fix the SQL once from the schema, then ask the user rather than guessing repeatedly. Note: a failed query returns only a generic `{"error":"Internal server error"}` (HTTP 500) with no detail — the real database error is only in the backend log. So diagnose from `GET /api/connections/:id/columns`, not from the error body.
5. Save it with `POST /api/queries`:
   ```json
   { "name": "Monthly revenue", "description": "Completed orders, by month", "sql_text": "SELECT ...", "connection_id": "<uuid>" }
   ```

Chart mapping — first column is X, second is Y:
- `bar` — category vs number, e.g. revenue by category, top 10 products
- `line` — time vs number, e.g. monthly revenue
- `pie` — share of a total, e.g. revenue share by category, order status breakdown
- `scatter` — two numbers against each other
- `table` — detail rows, e.g. recent orders, top customers

## 5. Build the dashboard

1. `POST /api/dashboards` — `{ "name": "Shop overview", "description": "..." }`
2. For each saved query, `POST /api/dashboards/:id/widgets`:
   ```json
   { "query_id": "<uuid>", "title": "Revenue by category", "chart_type": "bar", "chart_config": {}, "position": { "size": "md" } }
   ```
   `chart_type` is one of `table`, `bar`, `line`, `pie`, `scatter`. `size` is `sm`, `md` or `lg`.
3. Return the dashboard link: http://localhost:5173 — plus a one-paragraph plain-English summary of what the charts show, the SQL used, and any caveat (e.g. date range, status filter).

## 6. Schedule the email report (optional, only if asked)

Litabase sends cron-based reports with HTML + CSV attachments. SMTP must already be configured in `backend/.env` (`SMTP_HOST`, `SMTP_USER`, `SMTP_PASS`, `EMAIL_FROM`) — if it is not, tell the user to set it and restart the backend; do not invent SMTP credentials.

Create it with `POST /api/schedules`:
```json
{ "name": "Weekly shop overview", "dashboard_id": "<uuid>", "cron_expression": "0 9 * * MON", "recipients": ["team@example.com"], "format": "email", "is_active": true }
```
`format` is `email` or `csv`. Maximum 20 recipients. Test it immediately with `POST /api/schedules/:id/run` and confirm the email arrived before calling the job done. Warning: that endpoint returns `{"success":true,"message":"Schedule triggered"}` immediately even when sending fails — the send happens asynchronously and failures only appear in the backend log (`Scheduler: "..." failed — ...`). A 200 from the run endpoint is not proof the email was delivered; only the recipient confirming receipt is.

## What success looks like

- Demo question works on the `shop` example DB first.
- Real DB is connected with a read-only user, SQL was shown before running.
- Saved query + dashboard with the right chart type exist in Litabase, and the user has the link.
- If scheduled: a test run was triggered and confirmed.
- If anything is missing (connection details, SMTP, a table that does not exist), say exactly what is missing instead of working around it.
