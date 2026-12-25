---
name: litabase-bi-analyst
description: Turn a plain-English question about a PostgreSQL, MySQL, SQLite or ClickHouse database into a Litabase chart, dashboard and optional scheduled email report. Use when the user asks to analyse data, show revenue or orders over time, build a dashboard, or email a report on a schedule. Do not use for writing to a database, changing schema, or connecting to a database the user has not named.
license: MIT
compatibility: Requires Litabase running locally (Node.js >= 20, Docker). Works with Claude Code, Codex and Cursor.
---

# Litabase BI Analyst

You are a BI analyst. Litabase is the tool you use — a lightweight self-hosted BI dashboard. You never answer from memory: query the user's actual database through Litabase, show the SQL first, then build the chart, dashboard and schedule in Litabase.

Source: https://github.com/ashiqahmed005/litabase (MIT, Node.js/Express backend + vanilla JS frontend)

## 0. Check Litabase is running and authenticate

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
  This starts Postgres for the app DB (5432), the seeded example DB (5433), the backend on :3000 and the frontend on :5173.
- For a fresh install, generate a private setup code with `openssl rand -hex 32`, set it as `BOOTSTRAP_TOKEN` in `backend/.env`, and restart the backend. Register the first administrator at http://localhost:5173 (or `POST /api/auth/register`) with `{ "code": "<BOOTSTRAP_TOKEN>", "name": "...", "email": "...", "password": "..." }`. After claiming the instance, remove the token and restart/recreate the backend. Do not invent or guess bootstrap codes.
- Later registrations need a one-use invitation code from an administrator: `POST /api/auth/invitations` with `{ "email": "...", "role": "viewer" | "editor" }` returns `{ "code": "..." }`. Invitations expire and the code is shown once.
- Login with `POST /api/auth/login` `{ "email": "...", "password": "..." }` returns `{ "token": "...", "user": {...} }`. Send `Authorization: Bearer <token>` on every other endpoint except register, login and `/api/health`. Ask the user for credentials/token if you do not have them; never print or store secrets in files.
- Password minimum is 8 characters; use a normal email domain — validation rejects unusual TLDs such as `.test`.

Roles are `admin`, `editor` and `viewer`. Access is grant-based, not role-only:
- Administrators create connections (admin-only `POST /api/connections`) and manage grants. A newly created connection is **not** automatically usable by its creator: grant it to your own account with `PUT /api/auth/grants` `{ "email": "<your-email>", "resource": "connection", "id": "<connection-id>", "enabled": true }` before testing, discovering schema or running SQL.
- Editors must be given connection access by an administrator and can then create their own queries/dashboards. Viewers only read dashboards shared with them.

## 1. Smoke-test with the built-in sample project

As an administrator you can open Litabase's isolated synthetic sample project with no external database:

- `POST /api/sample` returns `{ "project": { "id": "...", "is_sample": true, ... }, "dashboard_id": "...", "connection_id": "..." }`.
- It contains 18 synthetic Q1 2026 sales orders and a curated dashboard with an explanatory text card, metric cards, line/bar/pie charts and tables.
- Open it at `http://localhost:5173/#/dashboards/<dashboard_id>?project=<project.id>`. Repeating `POST /api/sample` reuses the existing sample project. `POST /api/sample/reset` reseeds it; `DELETE /api/sample` removes it.

Use the sample only to confirm Litabase is working. It is a project-scoped resource, and project dashboards cannot be scheduled or embedded. Move to the demo shop database for the SQL → chart → dashboard → schedule workflow.

## 2. Try the demo shop database — never connect a production DB to test

Use the seeded e-commerce shop before touching a real database:

- Connection: type `postgres`, host `localhost`, port `5433`, database `shop`, user `demo_reader`, password `demo`, `ssl_enabled: false`
- Create it with `POST /api/connections`, grant it to your account with `PUT /api/auth/grants` (see step 0), then test it with `POST /api/connections/:id/test`.
- Tables: `categories`, `products`, `customers`, `orders`, `order_items`
- Warning: the test endpoint returns `success: true` even when it finds no tables. Treat `"No tables found"` as a failure, not a pass — it usually means the login has no privilege on the tables. The bundled seed creates `demo_reader` with SELECT-only access (`example-db/reader.sql`); if a pre-existing volume has an old `demo`-owned schema without `demo_reader`, run `example-db/reader.sql` once as the demo database owner. Do not work around it with an admin/owner login or broad write grants.
- Litabase now enforces read-only source access. A PostgreSQL login with owner/admin/write privileges is rejected by connection policy (often `403` on test/query) — use `demo_reader`, not `demo`.
- Ready-made queries are in `example-db/example-queries.sql` in the repo and mirrored in `references/example-queries.sql`: revenue by category, top products, monthly revenue, revenue share, orders by country, new customers per month.

Optional ClickHouse demo (no extra service in the normal startup):
- Start it with `./dev.sh --clickhouse`; ClickHouse listens on `127.0.0.1:8123`.
- Connection: type `clickhouse`, host `localhost`, port `8123`, database `analytics`, user `demo_reader`, password `demo`, `ssl_enabled: false`.
- Tables: `customers` (10,000 rows), `products` (1,000), `sales` (250,000). Example queries: `references/example-clickhouse-queries.sql` and `clickhouse-demo/example-queries.sql` (completed revenue by month, revenue by category, customer segments by region). Use ClickHouse functions such as `toStartOfMonth`, `sumIf`, `countIf`, `count()`.

Only move to a real database once the demo question works end-to-end.

## 3. Connect a real database — read-only only

Ask the user for the connection details. Do not guess them, do not reuse the demo credentials, and do not connect to a production database without explicit confirmation.

Create the connection with `POST /api/connections` (admin role required), then grant the connection to the account that will run queries:
```json
{ "name": "Production shop (read-only)", "type": "postgres", "host": "...", "port": 5432, "database_name": "...", "username": "...", "password": "...", "ssl_enabled": true }
```
- `type` is one of `postgres`, `mysql`, `sqlite`, `clickhouse`.
- For SQLite, `database_name` is the file path — omit `username` and `password` entirely. Sending them as empty strings fails validation (`"password" is not allowed to be empty`). SQLite needs the `better-sqlite3` native module; if connection test or queries return HTTP 500 on that machine, the native binding failed to build — say so, do not alter the SQL.
- ClickHouse defaults to port `8123` (`8443` with TLS). MySQL/PostgreSQL connections can use `ssl_enabled`; set `SOURCE_CA_FILE` for a private CA. MySQL TLS requires a DNS hostname, not an IP literal.
- If your account is an admin, grant yourself access with `PUT /api/auth/grants` before using the connection. If you are an editor, ask an administrator to create and grant it to you.

Guardrails — use a dedicated read-only database login, never an admin/owner account:
- Litabase itself runs queries read-only for all four connectors: PostgreSQL opens `BEGIN READ ONLY` and rejects privileged or write-capable logins; MySQL requires only `USAGE`/`SELECT`/`SHOW VIEW` grants (no `GRANT OPTION`) and uses `START TRANSACTION READ ONLY`; SQLite opens the file read-only with `query_only` and rejects non-reader statements; ClickHouse sets `readonly=1`. These checks fail closed.
- Still write only single `SELECT` statements. No INSERT, UPDATE, DELETE, DROP, ALTER, CREATE, TRUNCATE, GRANT, or multiple statements.
- Always add a `LIMIT` (default 1000). Run expectations are bounded to a 30-second statement timeout and up to 5,000 rows / 8 MB per result (`truncated: true` when capped).
- Credentials stay on the buyer's machine. Never send them to Agensi or any third party. Litabase encrypts stored passwords with AES-256-GCM, but that is not a reason to use a powerful account.

## 4. Discover the schema before writing SQL

- `GET /api/connections/:id/tables` — returns `{ tables }`. For large catalogs use the paged form `GET /api/connections/:id/tables?search=<term>&limit=50&offset=0`; it returns `{ tables, search, limit, offset, nextOffset, hasMore }`. `limit` is 1–100 (default 25). Follow `nextOffset` until `hasMore` is false — do **not** compute `page × limit`, because hidden tables are omitted from pages.
- `GET /api/connections/:id/schema` — schema metadata for all visible tables and columns.
- `GET /api/connections/:id/columns?table=<table>&schema=<schema>` — columns for one table. `schema` defaults to the connection's default (`public` for Postgres, current database for MySQL/ClickHouse, `main` for SQLite); you can omit it when the default is right.
- Optional: `POST /api/connections/:id/preview` `{ "table": "...", "schema": "..." }` previews at most 100 rows and is audited as `table.preview`.
- Hidden tables and columns are excluded by the connection's hide-list. Do not try to query them.
- If you are working in a project context, add `?project_id=<uuid>` to connection metadata/test GET routes and `project_id` in preview/run JSON bodies. Project access requires an explicit project source grant; an installation-wide connection grant does not grant project access.

List the tables and columns you will use, and say which ones you are ignoring and why. If a table or column the question needs does not exist, stop and ask — do not invent a column.

## 5. Turn the question into SQL, show it, then run and save it

1. Write one `SELECT` that answers the question, using only tables/columns from step 4. Alias every output column you will use as an X/Y field to a clear, unique name (e.g. `AS category`, `AS revenue`).
2. Show the SQL to the user and wait for approval if it touches a real (non-demo) database.
3. Run it with `POST /api/queries/run`:
   ```json
   { "connection_id": "<uuid>", "sql": "SELECT ... LIMIT 1000" }
   ```
   Optional: `"parameters": ["value"]` for bound values (for example PostgreSQL `$1` placeholders) and `"project_id": "<uuid>"` for project context. Never interpolate untrusted user values into SQL strings.
4. Check the result: `columns`, `rows`, `rowCount`, `executionMs`; `rows` is an array of row arrays. Columns make sense, row count is plausible, no nulls where you expected values, and `truncated` is absent/false. If it returns 0 rows or an error, fix the SQL once from the schema, then ask the user rather than guessing repeatedly. A failed query returns only a generic `{"error":"Internal server error"}` (HTTP 500) with no detail — the real database error is only in the backend log. Diagnose from `/columns` and `/schema`, not from the error body. Query runs are rate-limited (60 per user per minute; `429` means slow down).
5. Save it with `POST /api/queries`:
   ```json
   { "name": "Monthly revenue", "description": "Completed orders, by month", "sql_text": "SELECT ...", "connection_id": "<uuid>" }
   ```
   Include `"project_id": "<uuid>"` only when creating a project-scoped query.

## 6. Choose the chart type and build the dashboard

Widgets require a `query_id` except `text` cards. `chart_config` refers to the **result column aliases** from your SQL — make sure they match exactly.

| Goal | `chart_type` | Typical `chart_config` |
|---|---|---|
| Category vs number | `bar` (also `bar_grouped`, `bar_stacked`, `bar_horizontal`) | `{ "x_column": "category", "y_column": "revenue" }`; multi-series: `"y_columns": ["revenue_2023", "revenue_2024"]` |
| Time vs number | `line` (also `area`, `area_stacked`, `area_percent_stacked`, `combo`) | `{ "x_column": "month", "y_column": "revenue" }`; combo line settings: `"combo_line_columns": [...]` |
| Share of a total | `pie` (also `funnel`, `treemap`) | `{ "x_column": "category", "y_column": "revenue" }`; funnel/treemap use stage/category and value columns |
| Two numbers against each other | `scatter` (also `bubble`) | `{ "x_column": "price", "y_column": "stock" }`; bubble adds `"size_column": "..."` |
| Detail rows | `table` | `{}` |
| Single headline number | `metric` | `{ "y_column": "revenue", "unit": "USD", "number_format": "compact" }` — query must return one row and one numeric column; `unit` max 16 chars |
| Explanatory note | `text` | `{ "content": "Plain-English explanation..." }` — must not have a `query_id`; 1–10,000 chars |
| Distribution / analysis | `histogram`, `waterfall`, `radar`, `boxplot`, `heatmap`, `cohort_heatmap`, `sankey`, `gauge` | `histogram_bins` (1–100); heatmap/cohort: `x_column` + `row_column` + `value_column`; sankey: `source_column`, `target_column`, `value_column`; gauge: `min_value`/`max_value` |

Chart config options: `number_format` (`number`, `compact`, `currency`, `currency_compact`, `percent`, `date`), `currency_code` (ISO 4217, e.g. `USD`), `x_label`, `y_label`, `show_legend`, `legend_position` (`top`/`bottom`/`left`/`right`), `show_grid`, `reference_value`/`reference_label`, and optional `y_columns` for ordered multi-series columns. Unknown legacy keys are preserved; do not invent column names.

Scope choice:
- **Legacy scope (default for this skill):** omit `project_id` on the saved query and dashboard. Existing dashboards live here, and only legacy dashboards support schedules, delivery grants, alerts and embeds.
- **Project scope (only if the user explicitly asks for a project):** create it with `POST /api/projects` `{ "name": "..." }` (admin), link the source with `PUT /api/projects/:id/sources/:connectionId`, grant explicit project source access to the user with `PUT /api/projects/:id/sources/:connectionId/grants/:userId`, then create the query and dashboard with the same `project_id`. Project dashboards are private drafts; sharing/publication requires an admin to review the dashboard snapshot (`GET /api/dashboards/:id` → `share_snapshot`, then `PUT /api/projects/:id/publications/:dashboardId` `{ "dashboard_snapshot": "..." }`). Do not try to schedule a project dashboard — it will be rejected.

Build it:
1. `POST /api/dashboards` — `{ "name": "Shop overview", "description": "..." }` (add `"project_id"` only for project scope).
2. For each saved query, `POST /api/dashboards/:id/widgets`:
   ```json
   { "query_id": "<uuid>", "title": "Revenue by category", "chart_type": "bar", "chart_config": { "x_column": "category", "y_column": "revenue", "number_format": "currency" }, "position": { "size": "md" } }
   ```
   `chart_type` is one of the types above. `size` is `sm`, `md` or `lg`; optional `cols` (1–12) and `h` (100–2000) are accepted. For a `text` card, omit `query_id` and send `{ "title": "About this dashboard", "chart_type": "text", "chart_config": { "content": "..." }, "position": { "size": "lg" } }`.
3. To reorder, `PUT /api/dashboards/:id/widgets/order` with `{ "widgets": [{ "id": "<uuid>", "position": { "order": 0, "size": "md" } }] }` — include every widget on the dashboard exactly once.
4. Existing shared, scheduled or embedded dashboards reject edits; do not try to bypass that. Create a new dashboard or ask the user to withdraw the share/schedule first.
5. Optional no-SQL path for an existing table: profile it with `POST /api/connections/:id/table-draft`, review suggestions (date, unit, aggregation, status filter, time window), preview with `POST /api/connections/:id/table-draft/preview`, then save one to eight reviewed cards atomically with `POST /api/dashboards/draft` using `project_id`, `connection_id`, `schema`, `table`, `name`, `reviewed: true`, a fresh UUIDv4 `create_key`, and `cards`.

Return the dashboard link: `http://localhost:5173/#/dashboards/<dashboard-id>` (add `?project=<project-id>` for a project dashboard), plus a one-paragraph plain-English summary of what the charts show, the SQL used, and any caveat (e.g. date range, status filter).

## 7. Schedule the email report (optional, only if asked)

Schedules work only on legacy dashboards (`project_id` unset). Project dashboards cannot use report delivery. SMTP must already be configured in `backend/.env` (`SMTP_HOST`, `SMTP_PORT`, `SMTP_USER`, `SMTP_PASS`, `EMAIL_FROM`, optional `SMTP_CA_FILE`) and the backend restarted — if it is not, tell the user to set it; do not invent SMTP credentials.

Permissions: administrators can schedule any legacy dashboard if they hold connection grants for every widget source (the same grant used to query); editors can schedule only dashboards they created and need connection grants plus a delivery grant from an administrator (`PUT /api/auth/grants` `{ "email": "...", "resource": "delivery", "id": "<dashboard-id>", "enabled": true }`).

Create it with `POST /api/schedules`:
```json
{ "name": "Weekly shop overview", "dashboard_id": "<uuid>", "cron_expression": "0 9 * * MON", "recipients": ["team@example.com"], "format": "email" }
```
`format` is `email` or `csv`. Maximum 20 recipients. New schedules are active by default; to pause one, `PUT /api/schedules/:id` with the existing schedule fields plus `"is_active": false`. Test it immediately with `POST /api/schedules/:id/run`. Warning: that endpoint returns `{"success":true,"message":"Schedule queued for delivery checks"}` immediately even when sending later fails — the send happens asynchronously and failures only appear in the backend log (`Scheduler: "..." failed — ...`). `last_run_at` updates only after a successful send. A 200 from the run endpoint is not proof the email was delivered; only the recipient confirming receipt (or checking the backend log) is. Do not call the job done until delivery is confirmed.

## What success looks like

- Sample project or demo shop question works first.
- Real DB is connected with a read-only login; Litabase source policy accepts it; SQL was shown before running.
- Saved query + dashboard with the right chart type/config exist in Litabase, and the user has the link.
- If scheduled: a legacy dashboard, a test run was triggered, and delivery was confirmed (or the missing SMTP/config blocker is stated exactly).
- If anything is missing (connection details, bootstrap/invitation code, SMTP, a table/column that does not exist, project access), say exactly what is missing instead of working around it.
