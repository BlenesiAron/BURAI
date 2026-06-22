#!/usr/bin/env bash
#
# cleanup.sh
# Mechanically removes every sentinel-marked instrumentation block from the
# repo. Walks all files in the workspace (respecting .gitignore if git is
# available) and strips any lines between a "#region DEBUG" and
# "#endregion DEBUG" marker, inclusive.
#
# Supports all comment prefixes used in instrumentation-patterns.md:
#   //   #region DEBUG  ... //   #endregion DEBUG
#   #    #region DEBUG  ... #    #endregion DEBUG
#   --   #region DEBUG  ... --   #endregion DEBUG
#   <!-- #region DEBUG --> ... <!-- #endregion DEBUG -->
#
# Usage:
#   cleanup.sh             run cleanup on the current workspace
#   cleanup.sh --dry-run   show what would be changed without writing
#   cleanup.sh --check     exit 1 if any sentinels remain (for verification)
#
# Exit codes:
#   0  clean (or cleanup completed successfully)
#   1  --check found remaining sentinels
#   2  bad arguments

set -euo pipefail

WORKSPACE="$(pwd)"
MODE="run"

case "${1:-}" in
  "")           MODE="run" ;;
  --dry-run)    MODE="dry" ;;
  --check)      MODE="check" ;;
  -h|--help)
    sed -n '2,20p' "$0" | sed 's/^# \{0,1\}//'
    exit 0
    ;;
  *)
    echo "ERROR: unknown argument: $1" >&2
    echo "Usage: cleanup.sh [--dry-run|--check]" >&2
    exit 2
    ;;
esac

# --- Enumerate files -----------------------------------------------------------

list_files() {
  # If in a git repo, use git to respect .gitignore and skip binaries.
  if git -C "$WORKSPACE" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    git -C "$WORKSPACE" ls-files --cached --others --exclude-standard -z \
      | while IFS= read -r -d '' f; do echo "$WORKSPACE/$f"; done
  else
    # Fallback: find, skipping common vendor/build dirs.
    find "$WORKSPACE" \
      -type d \( \
        -name node_modules -o \
        -name .git -o \
        -name .venv -o \
        -name venv -o \
        -name __pycache__ -o \
        -name dist -o \
        -name build -o \
        -name target -o \
        -name .deep-debug \
      \) -prune -o \
      -type f -print
  fi
}

# --- Sentinel regex ------------------------------------------------------------
# Matches any of:
#   //   #region DEBUG
#   #    #region DEBUG
#   --   #region DEBUG
#   <!-- #region DEBUG -->
# (with any leading whitespace). Same for #endregion.

REGION_OPEN_REGEX='^[[:space:]]*(//|#|--|<!--)[[:space:]]*#region[[:space:]]+DEBUG([[:space:]]+-->)?[[:space:]]*$'
REGION_CLOSE_REGEX='^[[:space:]]*(//|#|--|<!--)[[:space:]]*#endregion[[:space:]]+DEBUG([[:space:]]+-->)?[[:space:]]*$'

# --- Check-only mode ----------------------------------------------------------

if [[ "$MODE" == "check" ]]; then
  remaining=0
  while IFS= read -r file; do
    [[ -z "$file" ]] && continue
    [[ ! -f "$file" ]] && continue
    # Skip non-text files.
    if ! file "$file" 2>/dev/null | grep -q text; then
      continue
    fi
    count=$(grep -Ec "$REGION_OPEN_REGEX|$REGION_CLOSE_REGEX" "$file" 2>/dev/null || echo 0)
    if [[ "$count" -gt 0 ]]; then
      echo "  $file: $count sentinel line(s) remaining"
      remaining=$((remaining + count))
    fi
  done < <(list_files)
  if [[ $remaining -gt 0 ]]; then
    echo "FAIL: $remaining sentinel line(s) still present." >&2
    exit 1
  fi
  echo "OK: no sentinel markers found."
  exit 0
fi

# --- Strip function (AWK-based, portable) -------------------------------------
# Reads a file on stdin, writes cleaned version to stdout.
# Counting is done separately by grep for clarity and portability.

strip_regions() {
  awk '
    BEGIN { inside = 0 }
    /^[[:space:]]*(\/\/|#|--|<!--)[[:space:]]*#region[[:space:]]+DEBUG([[:space:]]+-->)?[[:space:]]*$/ {
      inside = 1
      next
    }
    /^[[:space:]]*(\/\/|#|--|<!--)[[:space:]]*#endregion[[:space:]]+DEBUG([[:space:]]+-->)?[[:space:]]*$/ {
      inside = 0
      next
    }
    { if (!inside) print }
  '
}

# --- Main loop ----------------------------------------------------------------

total_files=0
total_blocks=0

while IFS= read -r file; do
  [[ -z "$file" ]] && continue
  [[ ! -f "$file" ]] && continue
  # Skip non-text files (binaries).
  if ! file "$file" 2>/dev/null | grep -q text; then
    continue
  fi
  stripped_count="$(grep -Ec "$REGION_OPEN_REGEX" "$file" 2>/dev/null || echo 0)"
  stripped_count="${stripped_count//[^0-9]/}"
  stripped_count="${stripped_count:-0}"
  if [[ "$stripped_count" -eq 0 ]]; then
    continue
  fi

  if [[ "$MODE" == "dry" ]]; then
    echo "[dry-run] would strip $stripped_count block(s) from $file"
  else
    tmp="$(mktemp)"
    if ! strip_regions < "$file" > "$tmp"; then
      rm -f "$tmp"
      echo "WARN: failed to process $file" >&2
      continue
    fi
    cat "$tmp" > "$file" && rm -f "$tmp"
    echo "stripped $stripped_count block(s) from $file"
  fi

  total_files=$((total_files + 1))
  total_blocks=$((total_blocks + stripped_count))
done < <(list_files)

if [[ "$MODE" == "dry" ]]; then
  echo "[dry-run] $total_blocks block(s) in $total_files file(s) would be stripped."
else
  echo "Done. Stripped $total_blocks block(s) across $total_files file(s)."
fi
