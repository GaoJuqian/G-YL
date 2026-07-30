#!/bin/bash
# macOS start script for Verdaccio (G-YL project)
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
source "$SCRIPT_DIR/../common/common.sh"

LISTEN="${1:-$DEFAULT_LISTEN_ADDRESS}"
PUBLIC_URL="${2:-http://localhost:4873}"
TIMEOUT="${3:-30}"

# Already running?
if test_verdaccio_endpoint "$PUBLIC_URL"; then
  echo "Verdaccio is already running."
  echo "URL: $PUBLIC_URL"
  exit 0
fi

# Check for orphaned process
if get_owned_verdaccio_process > /dev/null 2>&1; then
  echo "Verdaccio process exists but is not responding. Check $LOG_DIR." >&2
  exit 1
fi
remove_stale_pid_file

# Get paths
NODE_PATH=$(get_node_path)
VERDACCIO_CLI=$(get_verdaccio_cli_path)
CONFIG_PATH="$VERDACCIO_ROOT/conf/config.yaml"

if [[ ! -f "$CONFIG_PATH" ]]; then
  echo "Verdaccio config not found: $CONFIG_PATH" >&2
  exit 1
fi

# Ensure directories
for dir in "$VERDACCIO_ROOT/storage" "$VERDACCIO_ROOT/plugins" "$RUN_DIR" "$LOG_DIR"; do
  ensure_dir "$dir"
done

STDOUT_LOG="$LOG_DIR/verdaccio.log"
STDERR_LOG="$LOG_DIR/verdaccio-error.log"
LAUNCHER="$VERDACCIO_ROOT/scripts/launch.cjs"

echo "Starting Verdaccio..."

# Use launch.cjs for daemonized start (same as Windows)
LAUNCHER_OUTPUT=$("$NODE_PATH" "$LAUNCHER" \
  "$NODE_PATH" \
  "$VERDACCIO_CLI" \
  "$CONFIG_PATH" \
  "$LISTEN" \
  "$PUBLIC_URL" \
  "$VERDACCIO_ROOT" \
  "$STDOUT_LOG" \
  "$STDERR_LOG" 2>&1)

if [[ $? -ne 0 ]] || [[ ! "$LAUNCHER_OUTPUT" =~ ^[0-9]+$ ]]; then
  echo "Failed to launch Verdaccio: $LAUNCHER_OUTPUT" >&2
  exit 1
fi

PID="$LAUNCHER_OUTPUT"

# Write PID record
STARTED_AT=$(python3 -c "import datetime; print(datetime.datetime.now(datetime.timezone.utc).isoformat())")
write_json_file "$PID_FILE" "{\"pid\":$PID,\"startedAt\":\"$STARTED_AT\",\"node\":\"$NODE_PATH\",\"listen\":\"$LISTEN\",\"publicUrl\":\"$PUBLIC_URL\"}"

# Wait for service to become ready
DEADLINE=$(python3 -c "import time; print(time.time() + $TIMEOUT)")
while true; do
  if ! kill -0 "$PID" 2>/dev/null; then
    break
  fi
  if test_verdaccio_endpoint "$PUBLIC_URL"; then
    echo ""
    echo "Verdaccio started without Docker."
    echo "PID: $PID"
    echo "URL: $PUBLIC_URL"
    echo "Logs: $LOG_DIR"
    exit 0
  fi
  if python3 -c "import sys,time; sys.exit(0 if time.time() > $DEADLINE else 1)" 2>/dev/null; then
    break
  fi
  sleep 0.5
done

# Failed to start
if kill -0 "$PID" 2>/dev/null; then
  kill "$PID" 2>/dev/null || true
fi
rm -f "$PID_FILE"

echo "Verdaccio failed to start within ${TIMEOUT}s." >&2
if [[ -f "$STDERR_LOG" ]]; then
  echo "--- Last 20 lines of stderr ---" >&2
  tail -20 "$STDERR_LOG" >&2
fi
if [[ -f "$STDOUT_LOG" ]]; then
  echo "--- Last 20 lines of stdout ---" >&2
  tail -20 "$STDOUT_LOG" >&2
fi
exit 1
