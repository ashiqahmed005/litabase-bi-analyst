# Agensi listing draft — litabase-bi-analyst

## Title

Litabase BI Analyst — ask your database in plain English

## Price

Free (to start — distribution for Litabase, not revenue)

## Short description

Ask your PostgreSQL, MySQL, SQLite or ClickHouse database in plain English, get
a chart, a dashboard, and an optional scheduled email report — using your own
self-hosted Litabase, running locally.

## What the buyer gets

- A BI analyst skill (`SKILL.md`) for Claude Code, Codex and Cursor
- No-setup sample project smoke test plus a demo shop database and optional ClickHouse analytics demo
- Read-only guardrails: SELECT only, SQL shown before running, credentials stay local; Litabase also enforces read-only source logins
- Dashboard building: bar, line, area, combo, pie, funnel, treemap, scatter, bubble, histogram, waterfall, radar, heatmap, cohort heatmap, sankey, boxplot, gauge, table, metric and text cards
- Scheduled email/CSV reports (legacy dashboards) via Litabase, with delivery caveats and a test run

## What the buyer needs

- Litabase running locally: `git clone https://github.com/ashiqahmed005/litabase.git && ./dev.sh`
  (Node.js >= 20, Docker; frontend http://localhost:5173, backend http://localhost:3000)
- A bootstrap setup code for the first administrator, or an invitation for later accounts
- A read-only database user for any real database — never an admin account
- SMTP configured in Litabase only if they want scheduled email reports
- Optional ClickHouse demo: run `./dev.sh --clickhouse`

## What it does NOT do

- It does not write to a database, change schema, or send credentials to Agensi or any third party.
- It does not schedule project dashboards: schedules belong to legacy dashboards. Project dashboards are private drafts published to project members.

## Proof

- Updated for the current Litabase API and product boundaries (2026-12-26); see `TEST-RESULTS.md` for the latest static validation and the historical baseline.
- Historical end-to-end API run (2026-12-08, older Litabase commit) — see `TEST-RESULTS.md`
- Example outputs with real numbers: `litabase-bi-analyst/references/example-output.md`
- Revenue by category: 8 rows, Electronics 358,286.04 top
- Monthly revenue 2023: 12 rows, line chart

## Screenshots to add before listing

1. Litabase sample project dashboard (new screen capture recommended)
2. Litabase dashboard with the revenue-by-category bar chart
3. Monthly revenue line chart
4. The scheduled-report email (once SMTP is configured)

Take these from a real `./dev.sh` run on your Mac — do not use mockups.
