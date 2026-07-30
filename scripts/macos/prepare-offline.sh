#!/bin/bash
# macOS prepare-offline script for G-YL Verdaccio runtime
# On macOS, this installs Verdaccio dependencies locally using npm
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
source "$SCRIPT_DIR/../common/common.sh"

FORCE="${1:-}"
if [[ "$FORCE" == "-Force" ]] || [[ "$FORCE" == "--force" ]]; then
  FORCE="true"
else
  FORCE="false"
fi

# Check if verdaccio is already installed
VERDACCIO_CLI="$VERDACCIO_ROOT/node_modules/.bin/verdaccio"
if [[ -x "$VERDACCIO_CLI" && "$FORCE" != "true" ]]; then
  INSTALLED_VERSION=$(node -e "console.log(require('$VERDACCIO_ROOT/node_modules/verdaccio/package.json').version)" 2>/dev/null || echo "unknown")
  echo "Verdaccio $INSTALLED_VERSION is already installed."
  echo "CLI: $VERDACCIO_CLI"
  echo "No rebuild is needed. Run ./start.sh to start Verdaccio."
  echo "Use --force to reinstall dependencies."
  exit 0
fi

NPM_PATH=$(get_npm_path)

echo "Installing Verdaccio dependencies..."
cd "$VERDACCIO_ROOT"

# Install production dependencies
"$NPM_PATH" install --omit=dev --no-audit --no-fund

if [[ ! -x "$VERDACCIO_CLI" ]]; then
  echo "Verdaccio CLI not found after installation: $VERDACCIO_CLI" >&2
  exit 1
fi

INSTALLED_VERSION=$(node -e "console.log(require('$VERDACCIO_ROOT/node_modules/verdaccio/package.json').version)" 2>/dev/null || echo "unknown")
echo ""
echo "Verdaccio $INSTALLED_VERSION is ready."
echo "CLI: $VERDACCIO_CLI"
echo "The runtime uses the system Node.js and local npm-installed Verdaccio on macOS."
