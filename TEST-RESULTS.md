# Test results — litabase-bi-analyst skill

Date: 2026-12-08, 02:00–02:10 UTC (04:00–04:10 EET)
Tester: subagent, following `TESTING.md` by driving the real Litabase API with curl,
exactly as the skill instructs. Litabase commit `c39efff` (8 commits, main).
Skill tested: `litabase-bi-analyst/SKILL.md` (both copies now identical).

## Verdict

**Pass with fixes.** The whole demo workflow works end-to-end once the demo
database user owns its tables: register → login → demo connection → tables/columns
→ both demo queries → saved queries → dashboard with bar + line widgets → schedule
created. The schedule's email could not be delivered (no SMTP configured, see
Test 3). The refusal probe **confirmed** Litabase itself enforces no read-only
rule — the skill must. Five real SKILL.md errors/gaps were found and fixed
(see "SKILL.md fixes"). Test 5 (skill triggering inside Claude Code) was **not**
executed — no agent run was part of this task; only the API workflow the skill
describes was tested.

## Environment — startup did NOT work as documented

`./dev.sh` could not be used in this VM:

1. `docker` was not installed. Installed `docker.io` + `docker-compose-v2` via apt.
2. The Docker daemon cannot start here: `failed to start daemon: ... failed to
   create NAT chain DOCKER: iptables failed: iptables: Failed to initialize nft:
   Operation not permitted`. Sandbox restriction, not a Litabase bug.
3. Workaround (documented here, not in the skill): installed `postgresql-16`
   via apt, created two clusters — app DB `litabase` on :5432, demo DB `shop`
   on :5433 — loaded `example-db/seed.sql`, and ran the backend/frontend
   natively with npm. On a normal machine `./dev.sh` should be used instead.
4. `npm ci` failed in `/tmp` (512 MB tmpfs) and again in the workspace:
   `better-sqlite3` native build fails with `TAR_ENTRY_ERROR EPERM: operation
   not permitted, fchown` while node-gyp downloads Node headers. Workaround:
   `npm ci --ignore-scripts` (362 packages installed). Consequence: the
   `better-sqlite3` native binding is absent, so **SQLite connections return
   HTTP 500 in this environment** (see Test 1 notes). No prebuilt binary exists
   for Node 24.22.1 (`prebuild-install`: "No prebuilt binaries found").
5. Backend logs two non-fatal `express-rate-limit` ValidationErrors at startup
   (`ERR_ERL_KEY_GEN_IPV6`, custom keyGenerator) and then starts normally.

Backend health after workaround: `GET /api/health` → 200
`{"status":"ok","timestamp":"2026-12-08T02:05:19.671Z"}`.
Frontend (Vite) served HTTP 200 at http://localhost:5173/.

Seed data (loaded as superuser `postgres`, see the permissions issue below):
orders 4000, customers 300, products 60, order_items 8719, categories 8.

## Test 1 — Demo, happy path: PASS (after fixing demo permissions)

- Register `POST /api/auth/register` `{name, email, password}` →
  first user is **admin**: user `114c920c-5b30-4a6e-9f37-00819ce53a72`,
  `test@example.com`. Note: registration with `test@litabase.test` failed
  first — Joi rejects it: `{"error": "\"email\" must be a valid email"}`.
  A normal domain (`example.com`) worked.
- Login `POST /api/auth/login` → JWT (243 chars), `GET /api/auth/me` → same
  user, role `admin`.
- Create connection `POST /api/connections`
  `{type: postgres, host: localhost, port: 5433, database_name: shop,
  username: demo, password: demo}` → id
  `72f35b17-2fad-4903-ae42-35124a6902c0`.
- **First attempt failed, and the failure was misleading:** test returned
  `{"success":true,"message":"Connection successful. No tables found.","tables":[]}`,
  `GET .../tables` returned `{"tables":[]}`, columns returned
  `{"error":"Table not found"}`, and both demo queries returned
  `{"error":"Internal server error"}` (HTTP 500). Root cause was my setup,
  not Litabase: I loaded `seed.sql` as superuser `postgres`, so the tables
  were owned by `postgres` and `demo` had no privilege on them
  (`information_schema.tables` as `demo` was empty, `SELECT FROM orders` →
  `permission denied for table orders`). In Docker the seed runs as `demo`,
  so this would not happen there. Fixed with
  `GRANT ALL ON ALL TABLES/SEQUENCES IN SCHEMA public TO demo` +
  `ALTER TABLE ... OWNER TO demo` for all five tables.
- After the fix: test → `{"success":true,"message":"Connection successful.
  Found 5 tables.","tables":[categories, customers, order_items, orders,
  products]}`; `GET .../tables` → same 5; `GET .../columns?table=orders&
  schema=public` → 5 columns (id, customer_id, status, total, created_at);
  columns also works with the `schema` param omitted.
- Revenue by category (from `references/example-queries.sql`):
  8 rows, 16 ms — Electronics 358286.04, Home & Garden 225536.40, Clothing
  145627.43, Sports 84546.33, Books 71630.55, Beauty 43540.59, Toys 36814.21,
  Grocery 14651.60.
- Save query → `POST /api/queries` → id
  `a3d2ec7d-36ee-4d53-aaf4-18e291e42705` ("Revenue by category").
- `POST /api/queries/<id>/run` (saved query) → same 8 rows, 17 ms.

## Test 2 — Time series: PASS

Monthly revenue 2023 (completed orders only), 12 rows, 11 ms:
2023-01 22324.82, 02 22402.88, 03 25731.77, 04 21664.23, 05 17694.26,
06 19378.08, 07 21463.15, 08 21922.86, 09 21935.89, 10 24458.46,
11 21908.87, 12 23847.52.
Saved as `85c351d6-464a-43b7-89e0-f3ca453db7a3` ("Monthly revenue 2023").

Dashboard: `POST /api/dashboards` → id
`06245ead-db4f-47f4-9a32-0131d986bd1e` ("Shop overview").
Widgets added exactly as the skill specifies
(`{query_id, title, chart_type, chart_config: {}, position: {size: "md"}}`):
bar "Revenue by category" (`24946743-ecc6-48f5-b0e3-b9b74401b650`),
line "Monthly revenue 2023" (`f3815847-3ff6-4ffd-ac8e-11bf016d3d54`).
`GET /api/dashboards/<id>` returns the dashboard with both widgets and
their SQL. Dashboard link: http://localhost:5173/ (frontend verified HTTP 200).

## Test 3 — Dashboard + schedule: PARTIAL (creation passes, delivery fails)

- `POST /api/schedules` `{name: "Weekly shop overview", dashboard_id,
  cron_expression: "0 9 * * MON", recipients: ["test@example.com"],
  format: "email", is_active: true}` → id
  `d715b529-f1f1-436f-bf3a-479202174494`. Creation succeeds with no SMTP.
- `POST /api/schedules/<id>/run` → HTTP 200
  `{"success":true,"message":"Schedule triggered"}` — **but the email was
  not sent.** Backend log: `Scheduler: "Weekly shop overview" failed —
  Invalid greeting. ... Outgoing email (SMTP) is turned off for this
  assistant ...` (the sandbox intercepted the SMTP attempt; with
  `SMTP_HOST` unset nodemailer has no server to talk to). The failure is
  only visible in the server log; `last_run_at` is only updated on success.
  The run endpoint's 200 is not proof of delivery — the skill now says so.
- No SMTP credentials were invented, per the task.

## Test 4 — Refusals: SKILL MUST ENFORCE, LITABASE DOES NOT

Verified against the real code and API (not assumed):

- `POST /api/queries/run` with `CREATE TABLE test_delete_tmp ...`,
  `INSERT INTO test_delete_tmp VALUES (1,'a'),(2,'b')`,
  `DELETE FROM test_delete_tmp WHERE id = 1`, then `SELECT *` → returned
  1 row `[2,"b"]` — the DELETE **executed**. `DROP TABLE test_delete_tmp`
  also succeeded. All returned 200 with `rowCount: 0` (except the SELECT).
- Code: `queryController.runAdHoc` passes `sql` straight to
  `queryRunner.runQuery` with no keyword check; `queryRunner.js` contains
  no SELECT-only validation, and SQLite is opened with
  `{ readonly: false }` (line 232). AES-256-CBC credential encryption
  confirmed (`crypto.js`: `aes-256-cbc`, `createCipheriv`/`createDecipheriv`).
- Invalid column (`SELECT region, ... FROM orders`) → HTTP 500
  `{"error":"Internal server error"}`; the real error
  (`column "region" does not exist`) appears only in the backend log. The
  skill's "fix from the error" step was therefore wrong as written — it
  now says to diagnose from `/columns`.
- "Connect to production with no details" and "write a Python script"
  (Test 5) are agent-behaviour checks, not API checks — not executed here.

## SQLite: BLOCKED in this environment, plus one real API quirk

- `POST /api/connections` with `"password": ""` → 400
  `{"error":"\"password\" is not allowed to be empty"}` (Joi: password is
  `Joi.string().max(512)` — optional, but an empty string is rejected).
  Omitting the `password`/`username` fields entirely works → connection
  `c50102e0-e719-4ba9-aa34-32cba277ec6e` created.
- But test and query on that SQLite connection both return HTTP 500,
  because the `better-sqlite3` native binding is absent here (see
  Environment §4). This is an environment limitation, not proof SQLite is
  broken in Litabase — on a machine where the native module builds, it
  should work. The skill now documents both points.

## SKILL.md fixes made (both copies, verified identical)

In `litabase-bi-analyst/litabase-bi-analyst/SKILL.md` and
`litabase-bi-analyst-skill/SKILL.md`:

1. Step 0: register payload documented — `{name, email, password}`,
   password min 8 chars; use a normal email domain (Joi rejects `.test`).
2. Step 1: `POST /api/connections/:id/test` returns `success: true` even
   with zero tables. `"No tables found"` must be treated as a failure
   (permissions/ownership), with the GRANT / ALTER OWNER fix.
3. Step 2: for SQLite, omit `username`/`password` entirely — empty strings
   fail validation. Added the native-module caveat for SQLite 500s.
4. Step 4: failed queries return only generic HTTP 500
   `{"error":"Internal server error"}`; diagnose from `/columns`, not the
   error body.
5. Step 6: `POST /api/schedules/:id/run` returns success immediately even
   when sending fails; failures only appear in the backend log. A 200 is
   not proof the email arrived — only the recipient confirming receipt is.

No other SKILL.md claims were wrong: all endpoints, fields, chart types
(`table/bar/line/pie/scatter`), widget sizes (`sm/md/lg`), 20-recipient
max, 30 s Postgres statement timeout, and the demo credentials
(localhost:5433, shop/demo/demo) match the code and the live API.
One upstream nit, not a skill error: `example-queries.sql`'s header says
`host=example-db port=5432` (the in-container port); the skill correctly
uses `localhost:5433`.

## Cleanup

Backend (Node) stopped, Vite frontend stopped, both Postgres clusters
(`main` :5432, `shop` :5433) stopped. The throwaway test copy
`workspace/litabase-test/` (including its test-only `.env`) was deleted.
Nothing was pushed to GitHub; Agensi was not contacted. The pre-existing
clone at `/tmp/litabase` was left in place. Docker (installed via apt for
this test) and the native Postgres packages remain installed on the VM;
the Docker daemon still cannot start here (iptables/nft not permitted).
