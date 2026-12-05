#!/usr/bin/env bash
# Replays the store day by day on DuckDB, so you can watch incremental loads and snapshots work.
# Usage: scripts/replay_local.sh [start] [end]   (default 2020-11-09..16; orders begin 11-11)
set -euo pipefail
cd "$(dirname "$0")/../dbt_local"
export DBT_PROFILES_DIR=.
start=${1:-2020-11-09}; end=${2:-2020-11-16}
rm -f local.duckdb                      # start clean
d=$start
while [[ "$d" < "$end" || "$d" == "$end" ]]; do
  dbt build --quiet --vars "{replay_date: '$d'}"
  ../.venv/bin/python - "$d" <<'PY'
import duckdb, sys
c = duckdb.connect("local.duckdb", read_only=True)
q = lambda s: c.execute(s).fetchone()[0]
sessions = q("select count(*) from main.inc_sessions")
buyers = q("select count(*) from main.user_status where is_buyer")
snap = q("select count(*) from main.snap_user_status")
changed = q("select count(*) from main.snap_user_status where dbt_valid_to is not null")
print(f"{sys.argv[1]}  sessions loaded: {sessions:>7,}  buyers: {buyers:>5,}  snapshot rows: {snap:>7,}  closed (changed) rows: {changed:>4,}")
PY
  d=$(date -j -v+1d -f "%Y-%m-%d" "$d" +%Y-%m-%d)
done
