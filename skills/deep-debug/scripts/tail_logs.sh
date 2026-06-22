#!/usr/bin/env bash
#
# tail_logs.sh
# Query helper for the deep-debug JSONL log file.
#
# Usage:
#   tail_logs.sh                  show last 50 entries
#   tail_logs.sh H1               show only H1-tagged entries
#   tail_logs.sh H1 H2            show H1 or H2 entries
#   tail_logs.sh --last-run       show only the most recent reproduction run
#   tail_logs.sh --summary        counts by hypothesis and by location
#   tail_logs.sh --count          total entry count
#
# Requires python3 (used for JSON parsing). Falls back to grep if python3
# is not available, with reduced functionality.

set -euo pipefail

WORKSPACE="$(pwd)"
LOG_FILE="$WORKSPACE/.deep-debug/session.log"

if [[ ! -f "$LOG_FILE" ]]; then
  echo "ERROR: no log file found at $LOG_FILE" >&2
  echo "Is a deep-debug session active? (Check .deep-debug/session.json)" >&2
  exit 1
fi

if [[ ! -s "$LOG_FILE" ]]; then
  echo "Log file is empty. Has the user reproduced the bug yet?"
  exit 0
fi

# --- Python path (preferred) --------------------------------------------------

if command -v python3 >/dev/null 2>&1; then
  python3 - "$LOG_FILE" "$@" <<'PY'
import json
import sys
from collections import Counter

log_path = sys.argv[1]
args = sys.argv[2:]

def load():
    entries = []
    with open(log_path, "r", encoding="utf-8") as f:
        for line in f:
            line = line.strip()
            if not line:
                continue
            try:
                entries.append(json.loads(line))
            except Exception:
                entries.append({"_unparseable": line})
    return entries

entries = load()
if not entries:
    print("Log file has no entries.")
    sys.exit(0)

def fmt(e):
    if "_unparseable" in e:
        return f"  [unparseable] {e['_unparseable'][:200]}"
    ts = e.get("timestamp", 0)
    loc = e.get("location", "?")
    h = e.get("hypothesisId", "?")
    msg = e.get("message", "")
    data = e.get("data", {})
    data_str = ", ".join(f"{k}={v}" for k, v in data.items()
                         if not str(k).endswith("IsNull"))
    return f"  [{h}] {loc} | {msg} | {data_str}"

# --- Mode dispatch ---

if "--count" in args:
    print(f"{len(entries)} entries")
    sys.exit(0)

if "--summary" in args:
    by_h = Counter()
    by_loc = Counter()
    by_run = Counter()
    for e in entries:
        h = e.get("hypothesisId", "?")
        for hid in str(h).split(","):
            by_h[hid.strip()] += 1
        by_loc[e.get("location", "?")] += 1
        by_run[e.get("runId", "?")] += 1
    print(f"Total entries: {len(entries)}")
    print(f"\nBy hypothesis:")
    for k, v in by_h.most_common():
        print(f"  {k}: {v}")
    print(f"\nBy location (top 10):")
    for k, v in by_loc.most_common(10):
        print(f"  {k}: {v}")
    print(f"\nBy runId:")
    for k, v in by_run.most_common():
        print(f"  {k}: {v}")
    sys.exit(0)

if "--last-run" in args:
    # Find the most recent runId (by timestamp).
    latest_run = None
    latest_ts = -1
    for e in entries:
        ts = e.get("timestamp", 0)
        if ts > latest_ts:
            latest_ts = ts
            latest_run = e.get("runId")
    filtered = [e for e in entries if e.get("runId") == latest_run]
    print(f"Most recent runId: {latest_run} ({len(filtered)} entries)")
    print("-" * 60)
    for e in filtered:
        print(fmt(e))
    sys.exit(0)

# Otherwise: filter by hypothesis IDs if any are given.
h_filters = [a for a in args if a.startswith("H")]
if h_filters:
    filtered = []
    for e in entries:
        h_raw = str(e.get("hypothesisId", ""))
        h_list = [x.strip() for x in h_raw.split(",")]
        if any(h in h_list for h in h_filters):
            filtered.append(e)
    print(f"Matching {' or '.join(h_filters)}: {len(filtered)} entries")
    print("-" * 60)
    for e in filtered:
        print(fmt(e))
    sys.exit(0)

# Default: last 50.
print(f"Last 50 of {len(entries)} entries:")
print("-" * 60)
for e in entries[-50:]:
    print(fmt(e))
PY
  exit $?
fi

# --- grep fallback (no python) ------------------------------------------------

echo "WARN: python3 not available; using grep-based fallback (limited)" >&2

case "${1:-}" in
  --count)
    wc -l <"$LOG_FILE"
    ;;
  --summary|--last-run)
    echo "ERROR: --summary and --last-run require python3" >&2
    exit 2
    ;;
  H*)
    if [[ ! "$1" =~ ^H[0-9]+$ ]]; then
      echo "ERROR: hypothesis ID must match H<number> (e.g., H1, H2)" >&2
      exit 2
    fi
    grep -E "\"hypothesisId\"[[:space:]]*:[[:space:]]*\"[^\"]*$1[^\"]*\"" "$LOG_FILE"
    ;;
  *)
    tail -n 50 "$LOG_FILE"
    ;;
esac
