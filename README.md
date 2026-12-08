# litabase-bi-analyst

A BI analyst skill for [Litabase](https://github.com/ashiqahmed005/litabase) — a lightweight self-hosted BI dashboard for PostgreSQL, MySQL and SQLite.

Ask a plain-English question, get a chart, a dashboard and a scheduled email report. The skill drives Litabase locally; it never sends database credentials to a third party.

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
./dev.sh
# Frontend http://localhost:5173, backend http://localhost:3000
```

## Try it (demo DB first)

```
Show me revenue by category from the demo shop database
```

Then:
```
Build a dashboard for monthly revenue in 2023, and email it every Monday at 9am
```

## Safety

- Read-only database user only. The skill refuses writes.
- SELECT only, with a LIMIT. SQL is shown before running on a real database.
- Credentials stay on your machine.

## Example output

Revenue by category, demo shop DB (verified 2026-12-08, see `TEST-RESULTS.md`):

![Revenue by category](docs/screenshots/revenue-by-category.png)

Monthly revenue 2023, completed orders only:

![Monthly revenue 2023](docs/screenshots/monthly-revenue-2023.png)

Full numbers: `litabase-bi-analyst/references/example-output.md`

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
