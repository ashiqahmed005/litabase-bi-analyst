# litabase-bi-analyst

A BI analyst skill for [Litabase](https://github.com/ashiqahmed005/litabase) — a lightweight self-hosted BI dashboard for PostgreSQL, MySQL, SQLite and ClickHouse.

Ask a plain-English question, get a chart, a dashboard and an optional scheduled email report. The skill drives Litabase locally; it never sends database credentials to a third party.

## Install

Claude Code:
```bash
cp -r litabase-bi-analyst ~/.claude/skills/
```

Codex / other agents:
```bash
cp -r litabase-bi-analyst ~/.agents/skills/
```

Or in a project:
```bash
cp -r litabase-bi-analyst .claude/skills/
```

## Prerequisite

Litabase running locally:
```bash
git clone https://github.com/ashiqahmed005/litabase.git
cd litabase
chmod +x dev.sh
./dev.sh
# Frontend http://localhost:5173, backend http://localhost:3000
```

For a fresh install, generate a private setup code with `openssl rand -hex 32`, set it as `BOOTSTRAP_TOKEN` in `backend/.env`, restart the backend, then register the first administrator at http://localhost:5173 with that code. Remove the token after claiming the instance. Later accounts need an administrator invitation.

The demo e-commerce database starts with the dev stack at `localhost:5433` (`db=shop`, read-only user `demo_reader`, password `demo`). Litabase now enforces read-only source logins, so use `demo_reader` — not an owner/admin login.

Optional ClickHouse analytics demo:
```bash
./dev.sh --clickhouse
# ClickHouse localhost:8123, db=analytics, user=demo_reader, pass=demo
```

## Try it

1. Smoke-test the built-in sample project: as an admin, open **Sample project** in Litabase (or call `POST /api/sample`). It needs no external database and returns a curated synthetic sales dashboard.
2. Try the demo shop database:
   ```
   Show me revenue by category from the demo shop database
   ```
3. Build a dashboard and schedule:
   ```
   Build a dashboard for monthly revenue in 2023, and email it every Monday at 9am
   ```
   Scheduled reports work on legacy dashboards (created without `project_id`). Project dashboards are private drafts and are published to project members instead of scheduled.

ClickHouse example prompt:
```
Show monthly completed sales revenue from the ClickHouse analytics demo
```

## What's covered

- Bootstrap-code first-admin registration and invitation-based accounts
- Isolated synthetic sample project for a no-setup smoke test
- Demo shop database (PostgreSQL) and optional ClickHouse analytics demo
- Read-only database connections for PostgreSQL, MySQL, SQLite and ClickHouse
- Schema discovery, including bounded/paged table search and hide-lists
- Ad-hoc parameterized queries, saved queries, dashboard filters and project context
- Expanded charting: bars, lines, areas, combo, pie, funnel, treemap, scatter, bubble, histogram, waterfall, radar, heatmaps, cohort heatmap, sankey, boxplot, gauge, table, metric and text cards; number/currency/percent/date formatting
- Public/private project scoping and the legacy-vs-project schedule boundary
- Cron email/CSV reports with manual test triggers and delivery caveats

## Safety

- Use a dedicated read-only database user. Litabase enforces read-only connections at the source layer for all supported databases; the skill also refuses writes and DDL.
- SELECT only, with a LIMIT. SQL is shown before running on a real database. Results are capped at 5,000 rows / 8 MB with a 30-second statement timeout.
- Credentials and tokens stay on your machine. Never ask the agent to paste secrets into shared files or third-party tools.
- Litabase encrypts stored connection passwords (AES-256-GCM).

## Example output

Revenue by category, demo shop DB (recorded 2026-12-08 on an earlier Litabase commit; see `TEST-RESULTS.md` for current status):

![Revenue by category](docs/screenshots/revenue-by-category.png)

Monthly revenue 2023, completed orders only:

![Monthly revenue 2023](docs/screenshots/monthly-revenue-2023.png)

Full numbers: `litabase-bi-analyst/references/example-output.md`

## Reference queries

- `litabase-bi-analyst/references/example-queries.sql` — demo shop (PostgreSQL)
- `litabase-bi-analyst/references/example-clickhouse-queries.sql` — ClickHouse analytics demo (also `clickhouse-demo/example-queries.sql` in Litabase)

## Check Litabase is running

```bash
./litabase-bi-analyst/scripts/check-litabase.sh
# OK: Litabase is running (backend http://localhost:3000, frontend http://localhost:5173)
```

## Validate the skill

```bash
python3 litabase-bi-analyst/scripts/validate-skill.py litabase-bi-analyst/SKILL.md
```

CI runs the same check on every push to `main` (`.github/workflows/validate-skill.yml`).

## Test checklist

See `TESTING.md`.

## Listing on Agensi

Draft listing copy (title, price, what buyers get / need): `docs/agensi-listing.md`
Suggested price to start: free, for distribution.

## License

MIT — see `LICENSE`.
