#!/bin/bash
# G-YL pnpm-airgap — backward-compat wrapper
ROOT="$(cd "$(dirname "$0")" && pwd)"
exec bash "$ROOT/scripts/macos/pnpm-airgap.sh" "$@"
