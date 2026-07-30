#!/bin/bash
# G-YL verdaccio stop.sh — backward-compat wrapper
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
exec bash "$ROOT/scripts/macos/stop.sh" "$@"
