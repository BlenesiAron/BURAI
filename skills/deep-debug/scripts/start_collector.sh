#!/usr/bin/env bash
#
# start_collector.sh
# Starts the deep-debug HTTP log collector in the background.
#
# - Auto-detects Python 3 or Node.js (prefers Python if both available).
# - Auto-picks a free port on 127.0.0.1.
# - Writes session metadata to .deep-debug/session.json.
# - Appends collector logs to .deep-debug/archive/.
#
# Exit codes:
#   0  started successfully
#   1  neither Python 3 nor Node.js available
#   2  could not pick a free port
#   3  collector failed to start within timeout
#   4  previous session still active (refuses to start a second one)

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
SKILL_DIR="$(dirname "$SCRIPT_DIR")"
# Workspace = current working directory of whoever invoked this script.
# This is intentional: skill files may live anywhere, but session state lives
# with the project being debugged.
WORKSPACE="$(pwd)"
STATE_DIR="$WORKSPACE/.deep-debug"
SESSION_FILE="$STATE_DIR/session.json"
LOG_FILE="$STATE_DIR/session.log"

mkdir -p "$STATE_DIR"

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

# --- Refuse to start if a session is already active ---------------------------

if [[ -f "$SESSION_FILE" ]]; then
  existing_pid="$(grep -oE '"pid"[[:space:]]*:[[:space:]]*[0-9]+' "$SESSION_FILE" | grep -oE '[0-9]+$' || true)"
  if [[ -n "${existing_pid:-}" ]] && kill -0 "$existing_pid" 2>/dev/null && is_collector_process "$existing_pid"; then
    echo "ERROR: a deep-debug session is already running (pid=$existing_pid)." >&2
    echo "Run stop_collector.sh first, or cleanup.sh to end the prior session." >&2
    exit 4
  fi
  # Stale session file — archive it and continue.
  ts="$(date +%Y%m%d-%H%M%S)"
  mkdir -p "$STATE_DIR/archive/$ts"
  mv "$SESSION_FILE" "$STATE_DIR/archive/$ts/session.json" 2>/dev/null || true
  if [[ -f "$LOG_FILE" ]]; then
    mv "$LOG_FILE" "$STATE_DIR/archive/$ts/session.log" 2>/dev/null || true
  fi
fi

# --- Detect runtime -----------------------------------------------------------

RUNTIME=""
if command -v python3 >/dev/null 2>&1; then
  RUNTIME="python"
elif command -v node >/dev/null 2>&1; then
  RUNTIME="node"
else
  echo "ERROR: neither python3 nor node available on PATH." >&2
  exit 1
fi

# --- Pick a free port ---------------------------------------------------------

pick_free_port() {
  # Ask the OS for an ephemeral free port via a short-lived socket bind.
  if [[ "$RUNTIME" == "python" ]]; then
    python3 - <<'PY'
import socket
s = socket.socket()
s.bind(("127.0.0.1", 0))
print(s.getsockname()[1])
s.close()
PY
  else
    node -e 'const s=require("net").createServer();s.listen(0,"127.0.0.1",()=>{console.log(s.address().port);s.close();});'
  fi
}

PORT="$(pick_free_port 2>/dev/null || true)"
if [[ -z "${PORT:-}" ]]; then
  echo "ERROR: could not pick a free port." >&2
  exit 2
fi

# --- Session metadata ---------------------------------------------------------

SESSION_ID="dbg_$(date +%s)_$RANDOM"
URL="http://127.0.0.1:$PORT"

# --- Start collector ----------------------------------------------------------

if [[ "$RUNTIME" == "python" ]]; then
  COLLECTOR="$SCRIPT_DIR/collector.py"
  nohup python3 "$COLLECTOR" "$PORT" "$LOG_FILE" "$SESSION_ID" \
    >"$STATE_DIR/collector.stdout" 2>"$STATE_DIR/collector.stderr" &
else
  COLLECTOR="$SCRIPT_DIR/collector.js"
  nohup node "$COLLECTOR" "$PORT" "$LOG_FILE" "$SESSION_ID" \
    >"$STATE_DIR/collector.stdout" 2>"$STATE_DIR/collector.stderr" &
fi
COLLECTOR_PID=$!

# Wait up to 3 seconds for READY line on stdout.
ready=false
for _ in $(seq 1 30); do
  if grep -q "^READY" "$STATE_DIR/collector.stdout" 2>/dev/null; then
    ready=true
    break
  fi
  # Also fail fast if the process died.
  if ! kill -0 "$COLLECTOR_PID" 2>/dev/null; then
    break
  fi
  sleep 0.1
done

if ! $ready; then
  echo "ERROR: collector did not become ready within 3s." >&2
  echo "--- stdout ---" >&2
  cat "$STATE_DIR/collector.stdout" >&2 || true
  echo "--- stderr ---" >&2
  cat "$STATE_DIR/collector.stderr" >&2 || true
  kill "$COLLECTOR_PID" 2>/dev/null || true
  exit 3
fi

# --- Write session.json -------------------------------------------------------

STARTED_AT="$(date +%s)"
if [[ "$RUNTIME" == "python" ]]; then
  python3 -c "
import json, sys
json.dump({
    'sessionId': sys.argv[1],
    'runtime': sys.argv[2],
    'port': int(sys.argv[3]),
    'url': sys.argv[4],
    'pid': int(sys.argv[5]),
    'logPath': sys.argv[6],
    'startedAt': int(sys.argv[7]),
    'workspace': sys.argv[8]
}, open(sys.argv[9], 'w'), indent=2)
" "$SESSION_ID" "$RUNTIME" "$PORT" "$URL" "$COLLECTOR_PID" "$LOG_FILE" "$STARTED_AT" "$WORKSPACE" "$SESSION_FILE"
else
  node -e "
const fs = require('fs');
fs.writeFileSync(process.argv[1], JSON.stringify({
  sessionId: process.argv[2],
  runtime: process.argv[3],
  port: parseInt(process.argv[4]),
  url: process.argv[5],
  pid: parseInt(process.argv[6]),
  logPath: process.argv[7],
  startedAt: parseInt(process.argv[8]),
  workspace: process.argv[9]
}, null, 2));
" "$SESSION_FILE" "$SESSION_ID" "$RUNTIME" "$PORT" "$URL" "$COLLECTOR_PID" "$LOG_FILE" "$STARTED_AT" "$WORKSPACE"
fi

echo "Collector started."
echo "  sessionId: $SESSION_ID"
echo "  runtime:   $RUNTIME"
echo "  url:       $URL"
echo "  pid:       $COLLECTOR_PID"
echo "  logPath:   $LOG_FILE"
echo "  session:   $SESSION_FILE"
