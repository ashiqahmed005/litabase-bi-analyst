#!/usr/bin/env python3
"""Validate litabase-bi-analyst/SKILL.md frontmatter and structure.

Usage: python3 scripts/validate-skill.py [path/to/SKILL.md]
Exit 0 if valid, 1 with a clear error otherwise.
Checks: YAML frontmatter exists; name is kebab-case, 1-64 chars, and
matches the parent folder name; description is 1-1024 chars; body
mentions the required workflow topics (demo, read-only, SELECT, schema,
dashboard, schedule, sample, ClickHouse, bootstrap).
"""
import re
import sys
from pathlib import Path

def fail(msg):
    print(f"FAIL: {msg}", file=sys.stderr)
    sys.exit(1)

path = Path(sys.argv[1] if len(sys.argv) > 1 else "litabase-bi-analyst/SKILL.md")
text = path.read_text(encoding="utf-8")

m = re.match(r"^---\n(.*?)\n---\n", text, re.DOTALL)
if not m:
    fail("SKILL.md must start with YAML frontmatter between --- lines")
front = m.group(1)

def field(name):
    mm = re.search(rf"^{name}:\s*(.+)$", front, re.MULTILINE)
    return mm.group(1).strip() if mm else None

name = field("name")
desc = field("description")
if not name:
    fail("frontmatter: missing 'name'")
if not re.fullmatch(r"[a-z0-9]+(?:-[a-z0-9]+)*", name) or len(name) > 64:
    fail(f"frontmatter: 'name' must be kebab-case, 1-64 chars, got {name!r}")
if name != path.parent.name:
    fail(f"frontmatter: 'name' {name!r} must match folder name {path.parent.name!r}")
if not desc:
    fail("frontmatter: missing 'description'")
if not 1 <= len(desc) <= 1024:
    fail(f"frontmatter: 'description' must be 1-1024 chars, got {len(desc)}")

body = text[m.end():]
for required in ("demo", "read-only", "SELECT", "schema", "dashboard", "schedule", "sample", "ClickHouse", "bootstrap"):
    if required.lower() not in body.lower():
        fail(f"body: missing required topic {required!r}")

print(f"OK: {name} — description {len(desc)} chars, folder matches, required topics present")
