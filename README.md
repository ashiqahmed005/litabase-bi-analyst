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

## Test checklist

See `TESTING.md`.
