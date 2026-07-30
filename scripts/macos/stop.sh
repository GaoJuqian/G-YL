#!/bin/bash
# macOS stop script for Verdaccio (G-YL project)
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
source "$SCRIPT_DIR/../common/common.sh"

if stop_owned_verdaccio; then
  echo ""
  echo "Verdaccio stopped. Registry data was not deleted."
  exit 0
fi

if test_verdaccio_endpoint; then
  echo "A registry is listening on port 4873, but it was not started by this project. It was not stopped." >&2
  exit 1
fi

echo "Verdaccio is already stopped."
