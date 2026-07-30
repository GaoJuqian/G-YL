#!/bin/bash
# macOS common functions for G-YL Verdaccio management
set -euo pipefail

# Ensure homebrew and common paths are available
export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"

VERDACCIO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../verdaccio" && pwd)"
RUNTIME_ROOT="$VERDACCIO_ROOT/runtime"
RUNTIME_CURRENT="$RUNTIME_ROOT/current"
RUNTIME_SPEC_PATH="$VERDACCIO_ROOT/runtime-version.json"
RUN_DIR="$VERDACCIO_ROOT/run"
PID_FILE="$RUN_DIR/verdaccio.json"
LOG_DIR="$VERDACCIO_ROOT/logs"
DEFAULT_REGISTRY_URL="http://127.0.0.1:4873"
DEFAULT_LISTEN_ADDRESS="0.0.0.0:4873"

# ---------------------------------------------------------------------------
# Utility functions
# ---------------------------------------------------------------------------

ensure_dir() {
  local dir="$1"
  mkdir -p "$dir"
}

read_json_file() {
  local path="$1"
  if [[ ! -f "$path" ]]; then
    echo "JSON file not found: $path" >&2
    return 1
  fi
  cat "$path"
}

write_json_file() {
  local path="$1"
  local value="$2"
  printf '%s\n' "$value" > "$path"
}

# ---------------------------------------------------------------------------
# Runtime layout (macOS uses system Node + local npm-installed verdaccio)
# ---------------------------------------------------------------------------

get_runtime_spec() {
  if [[ ! -f "$RUNTIME_SPEC_PATH" ]]; then
    echo "Runtime spec not found: $RUNTIME_SPEC_PATH" >&2
    return 1
  fi
  cat "$RUNTIME_SPEC_PATH"
}

get_verdaccio_cli_path() {
  # On macOS, verdaccio is installed via npm in verdaccio/node_modules
  local cli="$VERDACCIO_ROOT/node_modules/.bin/verdaccio"
  if [[ -x "$cli" ]]; then
    echo "$cli"
    return 0
  fi
  echo "Verdaccio CLI not found at $cli" >&2
  return 1
}

get_node_path() {
  local node_path
  node_path="$(command -v node 2>/dev/null || true)"
  if [[ -z "$node_path" ]]; then
    echo "Node.js not found in PATH" >&2
    return 1
  fi
  echo "$node_path"
}

get_npm_path() {
  local npm_path
  npm_path="$(command -v npm 2>/dev/null || true)"
  if [[ -z "$npm_path" ]]; then
    echo "npm not found in PATH" >&2
    return 1
  fi
  echo "$npm_path"
}

# ---------------------------------------------------------------------------
# Verdaccio endpoint testing
# ---------------------------------------------------------------------------

test_verdaccio_endpoint() {
  local url="${1:-$DEFAULT_REGISTRY_URL}"
  local timeout="${2:-2}"
  local ping_url="${url%/}/-/ping"
  curl -s --max-time "$timeout" "$ping_url" > /dev/null 2>&1
}

# ---------------------------------------------------------------------------
# Process management
# ---------------------------------------------------------------------------

get_owned_verdaccio_process() {
  if [[ ! -f "$PID_FILE" ]]; then
    return 1
  fi

  local pid
  pid=$(python3 -c "import json,sys; d=json.load(open('$PID_FILE')); print(d.get('pid',''))" 2>/dev/null || true)
  if [[ -z "$pid" ]]; then
    return 1
  fi

  # Check if process exists and is a node/verdaccio process
  if ! kill -0 "$pid" 2>/dev/null; then
    return 1
  fi

  local pname
  pname=$(ps -p "$pid" -o comm= 2>/dev/null || true)
  if [[ "$pname" != *"node"* ]] && [[ "$pname" != *"Verdaccio"* ]]; then
    return 1
  fi

  echo "$pid"
  return 0
}

remove_stale_pid_file() {
  if [[ -f "$PID_FILE" ]]; then
    if ! get_owned_verdaccio_process > /dev/null 2>&1; then
      rm -f "$PID_FILE"
    fi
  fi
}

stop_owned_verdaccio() {
  local timeout="${1:-15}"
  local pid

  pid=$(get_owned_verdaccio_process 2>/dev/null || true)
  if [[ -z "$pid" ]]; then
    remove_stale_pid_file
    return 1
  fi

  kill "$pid" 2>/dev/null || true

  local deadline
  deadline=$(python3 -c "import time; print(time.time() + $timeout)")

  while true; do
    if ! kill -0 "$pid" 2>/dev/null; then
      break
    fi
    if python3 -c "import sys,time; sys.exit(0 if time.time() > $deadline else 1)" 2>/dev/null; then
      echo "Verdaccio did not stop within ${timeout}s (PID $pid), force killing..." >&2
      kill -9 "$pid" 2>/dev/null || true
      break
    fi
    sleep 0.25
  done

  rm -f "$PID_FILE"
  return 0
}

# ---------------------------------------------------------------------------
# Export / Import helpers
# ---------------------------------------------------------------------------

get_archive_path() {
  local spec
  spec=$(get_runtime_spec) || return 1
  local archive
  archive=$(python3 -c "import json,sys; print(json.loads('''$spec''')['archive'])" 2>/dev/null)
  echo "$RUNTIME_ROOT/$archive"
}

get_expected_archive_hash() {
  local archive_path="$1"
  local hash_file="${archive_path}.sha256"
  if [[ ! -f "$hash_file" ]]; then
    echo "Checksum file not found: $hash_file" >&2
    return 1
  fi
  head -1 "$hash_file" | awk '{print $1}' | tr '[:lower:]' '[:upper:]'
}

compress_dir_to_zip() {
  local src="$1"
  local dst="$2"
  (cd "$(dirname "$src")" && zip -rq "$dst" "$(basename "$src")")
}

expand_zip_archive() {
  local archive="$1"
  local dest="$2"
  ensure_dir "$dest"
  unzip -qo "$archive" -d "$dest"
}
