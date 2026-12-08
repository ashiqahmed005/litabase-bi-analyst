# Agensi listing draft — litabase-bi-analyst

## Title

Litabase BI Analyst — ask your database in plain English

## Price

Free (to start — distribution for Litabase, not revenue)

## Short description

Ask your PostgreSQL, MySQL or SQLite database in plain English, get a chart,
a dashboard, and a scheduled email report — using your own self-hosted
Litabase, running locally.

## What the buyer gets

- A BI analyst skill (`SKILL.md`) for Claude Code, Codex and Cursor
- Demo-first workflow: try it on the seeded shop database before touching a real DB
- Read-only guardrails: SELECT only, SQL shown before running, credentials stay local
- Dashboard building: bar, line, pie, scatter and table charts in Litabase
- Scheduled email reports (HTML + CSV) via Litabase, with a test run first

## What the buyer needs

- Litabase running locally: `git clone https://github.com/ashiqahmed005/litabase.git && ./dev.sh`
  (Node.js >= 20, Docker; frontend http://localhost:5173, backend http://localhost:3000)
- A read-only database user for any real database — never an admin account
- SMTP configured in Litabase only if they want scheduled email reports

## What it does NOT do

- It does not write to a database, change schema, or send credentials to Agensi or any third party.
- Litabase itself does not enforce SELECT-only (verified in testing) — the skill enforces it, and a read-only DB user is required. Do not claim otherwise in the listing.

## Proof

- Tested end-to-end against the real Litabase API, 2026-12-08 — see `TEST-RESULTS.md`
- Example outputs with real numbers: `litabase-bi-analyst/references/example-output.md`
- Revenue by category: 8 rows, Electronics 358,286.04 top
- Monthly revenue 2023: 12 rows, line chart

## Screenshots to add before listing

1. Litabase dashboard with the revenue-by-category bar chart
2. Monthly revenue line chart
3. The scheduled-report email (once SMTP is configured)

Take these from a real `./dev.sh` run on your Mac — do not use mockups.
