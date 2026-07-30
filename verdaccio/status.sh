#!/bin/bash
# G-YL verdaccio status.sh — backward-compat wrapper
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
exec bash "$ROOT/scripts/macos/status.sh" "$@"
