# Test results — litabase-bi-analyst skill

## Latest check — 2026-12-26 (documentation update)

Scope: updated `SKILL.md`, scripts, references and repository docs for current
Litabase behavior (bootstrap auth, sample project, ClickHouse support, enforced
read-only connectors, expanded charting, project/legacy boundaries and updated
schedule delivery messages).

Validation run locally:
- `python3 litabase-bi-analyst/scripts/validate-skill.py litabase-bi-analyst/SKILL.md` — **PASS**
- `bash -n litabase-bi-analyst/scripts/check-litabase.sh` — **PASS**
- `git diff --check` — **PASS**

Not run in this environment:
- Full end-to-end API/browser rerun — Docker daemon was unavailable on the
  update machine and no Litabase backend was listening on port 3000.
- SMTP delivery — no mail server configured here. Use `TESTING.md` on a machine
  running `./dev.sh` (and `./dev.sh --clickhouse` for the optional demo) before
  publishing a new listing claim or screenshot.

The current expected commands and outcomes are documented in `TESTING.md`.

---

## Historical baseline — 2026-12-08 (superseded)

This was an API-driven test of Litabase commit `c39efff` using the older
registration flow and demo credentials (`demo/demo`). It validated the original
demo flow end-to-end: register → login → demo connection → tables/columns →
revenue-by-category and monthly-revenue queries → saved queries → legacy
dashboard with bar + line widgets → schedule creation (SMTP delivery failed
because no SMTP was configured). It also found and fixed five early `SKILL.md`
gaps around wrong-email-domain validation, demo table ownership/no-tables
results, SQLite empty credential fields, generic HTTP 500 query errors, and
asynchronous schedule-run failures.

Several details from that run are now outdated and must not be treated as
current behavior:
- First-admin registration now requires the `BOOTSTRAP_TOKEN` code; later users
  need invitations.
- The demo login is now `demo_reader/demo`; connection creators need an explicit
  connection grant.
- Litabase now enforces read-only source access for PostgreSQL, MySQL, SQLite
  and ClickHouse.
- The seeded sample project and optional ClickHouse demo now exist.
- Chart/widget support has expanded beyond bar/line/pie/scatter/table.
- Project dashboards are private drafts and do not support schedules; legacy
  dashboards remain the scheduling path.
- Schedule test-run responses now read `"Schedule queued for delivery checks"`.
