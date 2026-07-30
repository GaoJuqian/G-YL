#!/bin/bash
# G-YL verdaccio start.sh — backward-compat wrapper
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
exec bash "$ROOT/scripts/macos/start.sh" "$@"
