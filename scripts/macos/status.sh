#!/bin/bash
# macOS status script for Verdaccio (G-YL project)
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
source "$SCRIPT_DIR/../common/common.sh"

PID=$(get_owned_verdaccio_process 2>/dev/null || true)
REACHABLE="false"
if test_verdaccio_endpoint; then
  REACHABLE="true"
fi

ARCHIVE_READY="false"
ARCHIVE_PATH=$(get_archive_path 2>/dev/null || true)
if [[ -n "$ARCHIVE_PATH" && -f "$ARCHIVE_PATH" ]]; then
  ACTUAL_HASH=$(shasum -a 256 "$ARCHIVE_PATH" | awk '{print $1}' | tr '[:lower:]' '[:upper:]')
  EXPECTED_HASH=$(get_expected_archive_hash "$ARCHIVE_PATH" 2>/dev/null || true)
  if [[ -n "$EXPECTED_HASH" && "$ACTUAL_HASH" == "$EXPECTED_HASH" ]]; then
    ARCHIVE_READY="true"
  fi
fi

echo "Service reachable: $REACHABLE"
if [[ -n "$PID" ]]; then
  echo "Managed process: running (PID $PID)"
else
  echo "Managed process: stopped"
fi
echo "Runtime extracted: N/A (macOS uses system Node + local npm)"
echo "Offline archive valid: $ARCHIVE_READY"
echo "URL: $DEFAULT_REGISTRY_URL"

if [[ "$REACHABLE" == "true" && -z "$PID" ]]; then
  echo "WARNING: The service on port 4873 is not managed by this project." >&2
fi
