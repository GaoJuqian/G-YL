#!/bin/bash
# macOS npm proxy script for Verdaccio (G-YL project)
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
source "$SCRIPT_DIR/../common/common.sh"

NPM_CACHE="$RUN_DIR/npm-cache"
ensure_dir "$NPM_CACHE"
export npm_config_cache="$NPM_CACHE"

NPM_PATH=$(get_npm_path)
exec "$NPM_PATH" "$@"
