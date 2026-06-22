#!/usr/bin/env bash
#
# stop_collector.sh
# Terminates the running deep-debug collector. Preserves the log file.
#
# Reads PID from .deep-debug/session.json. Sends SIGTERM, waits up to 2s,
# then SIGKILL. Archives the session under .deep-debug/archive/<timestamp>/.
#
# Exit codes:
#   0  stopped (or already stopped)
#   1  no session file found
#   2  session file unreadable

set -euo pipefail

WORKSPACE="$(pwd)"
STATE_DIR="$WORKSPACE/.deep-debug"
SESSION_FILE="$STATE_DIR/session.json"
LOG_FILE="$STATE_DIR/session.log"

# --- Verify a PID belongs to a collector process ------------------------------

is_collector_process() {
  local check_pid="$1"
  if [[ -f "/proc/$check_pid/cmdline" ]]; then
    local cmdline
    cmdline="$(tr '\0' ' ' < "/proc/$check_pid/cmdline" 2>/dev/null || true)"
    [[ "$cmdline" == *"collector.py"* || "$cmdline" == *"collector.js"* ]]
  else
    local cmd
    cmd="$(ps -p "$check_pid" -o command= 2>/dev/null || true)"
    [[ "$cmd" == *"collector.py"* || "$cmd" == *"collector.js"* ]]
  fi
}

if [[ ! -f "$SESSION_FILE" ]]; then
  echo "No active session (no $SESSION_FILE). Nothing to do."
  exit 0
fi

# Extract PID.
pid="$(grep -oE '"pid"[[:space:]]*:[[:space:]]*[0-9]+' "$SESSION_FILE" | grep -oE '[0-9]+$' || true)"

if [[ -z "${pid:-}" ]]; then
  echo "ERROR: could not read pid from $SESSION_FILE" >&2
  exit 2
fi

if kill -0 "$pid" 2>/dev/null; then
  if ! is_collector_process "$pid"; then
    echo "WARNING: pid=$pid is not a collector process (PID may have been recycled). Skipping kill." >&2
  else
    kill -TERM "$pid" 2>/dev/null || true
    # Wait up to 2s for graceful shutdown.
    for _ in $(seq 1 20); do
      if ! kill -0 "$pid" 2>/dev/null; then
        break
      fi
      sleep 0.1
    done
    # Force-kill if still alive.
    if kill -0 "$pid" 2>/dev/null; then
      kill -KILL "$pid" 2>/dev/null || true
    fi
    echo "Collector stopped (pid=$pid)."
  fi
else
  echo "Collector process not running (pid=$pid). Cleaning up session files."
fi

# Archive session.
ts="$(date +%Y%m%d-%H%M%S)"
archive_dir="$STATE_DIR/archive/$ts"
mkdir -p "$archive_dir"
mv "$SESSION_FILE" "$archive_dir/session.json" 2>/dev/null || true
if [[ -f "$LOG_FILE" ]]; then
  mv "$LOG_FILE" "$archive_dir/session.log" 2>/dev/null || true
fi
# Also move collector stdout/stderr for debugging the debugger.
for f in collector.stdout collector.stderr; do
  if [[ -f "$STATE_DIR/$f" ]]; then
    mv "$STATE_DIR/$f" "$archive_dir/$f" 2>/dev/null || true
  fi
done

echo "Session archived under $archive_dir"
