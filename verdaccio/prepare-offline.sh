#!/bin/bash
# G-YL verdaccio prepare-offline.sh — backward-compat wrapper
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
exec bash "$ROOT/scripts/macos/prepare-offline.sh" "$@"
