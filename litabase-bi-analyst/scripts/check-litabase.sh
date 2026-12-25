#!/usr/bin/env bash
# check-litabase.sh — verify Litabase is running before the skill starts.
# Usage: ./scripts/check-litabase.sh [backend_url] [frontend_url]
# Exit 0 if healthy, 1 otherwise. No credentials needed.
set -euo pipefail

BACKEND="${1:-http://localhost:3000}"
FRONTEND="${2:-http://localhost:5173}"

fail() { echo "FAIL: $*" >&2; exit 1; }

echo "Checking backend $BACKEND/api/health ..."
BODY="$(curl -fsS --max-time 5 "$BACKEND/api/health" 2>/dev/null)" \
  || fail "backend not reachable at $BACKEND — start it with ./dev.sh in the litabase repo"
echo "$BODY" | grep -q '"status":"ok"' \
  || fail "backend health check did not return status ok: $BODY"

echo "Checking frontend $FRONTEND ..."
curl -fsS --max-time 5 -o /dev/null "$FRONTEND" \
  || fail "frontend not reachable at $FRONTEND"

echo "OK: Litabase is running (backend $BACKEND, frontend $FRONTEND)"
echo "Next: open the sample project as an admin, or connect the read-only demo shop DB (localhost:5433, shop/demo_reader/demo) or your own read-only database."
echo "Optional ClickHouse demo: start with ./dev.sh --clickhouse, then connect localhost:8123 analytics/demo_reader/demo."
