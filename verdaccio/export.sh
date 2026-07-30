#!/bin/bash
# G-YL verdaccio export.sh — backward-compat wrapper
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
exec bash "$ROOT/scripts/macos/export.sh" "$@"
