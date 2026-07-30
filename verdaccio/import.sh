#!/bin/bash
# G-YL verdaccio import.sh — backward-compat wrapper
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
exec bash "$ROOT/scripts/macos/import.sh" "$@"
