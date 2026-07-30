#!/bin/bash
# G-YL unified macOS entry point
# Usage: ./run.sh <subsystem> <command> [args...]
#
# Subsystems:
#   verdaccio  — Verdaccio registry management
#   pnpm       — pnpm-airgap offline package management
#
# Examples:
#   ./run.sh verdaccio start
#   ./run.sh verdaccio status
#   ./run.sh pnpm Help
#   ./run.sh pnpm Wizard
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
SCRIPTS="$ROOT/scripts/macos"

show_help() {
  echo "G-YL Unified Scripts (macOS)"
  echo ""
  echo "Usage: ./run.sh <subsystem> <command> [args...]"
  echo ""
  echo "Subsystems:"
  echo "  verdaccio    Verdaccio private npm registry"
  echo "  pnpm         pnpm-airgap offline package management"
  echo ""
  echo "Verdaccio commands:"
  echo "  start                 Start Verdaccio registry"
  echo "  stop                  Stop Verdaccio registry"
  echo "  status                Check Verdaccio status"
  echo "  export [dir]          Export migration archive"
  echo "  import [archive]      Import migration archive"
  echo "  npm <args...>         npm proxy through Verdaccio"
  echo "  prepare-offline       Install Verdaccio dependencies"
  echo ""
  echo "pnpm-airgap commands:"
  echo "  Help                  Show usage"
  echo "  Wizard                Interactive wizard"
  echo "  Login                 Login to Verdaccio"
  echo "  Fetch <args...>       Download packages from source registry"
  echo "  Publish <args...>     Publish offline packages to Verdaccio"
  echo "  State <args...>       Export Verdaccio state"
  echo "  Prune <args...>       Clean stale Verdaccio versions"
  echo "  Info <args...>        View offline package info"
  echo "  PublishTool           Publish pnpm-airgap tool itself"
}

SUBSYSTEM="${1:-}"
COMMAND="${2:-}"

if [[ -z "$SUBSYSTEM" ]] || [[ "$SUBSYSTEM" == "help" ]] || [[ "$SUBSYSTEM" == "--help" ]] || [[ "$SUBSYSTEM" == "-h" ]]; then
  show_help
  exit 0
fi

case "$SUBSYSTEM" in
  verdaccio)
    if [[ -z "$COMMAND" ]]; then
      echo "Usage: ./run.sh verdaccio <command>" >&2
      echo "Commands: start | stop | status | export | import | npm | prepare-offline" >&2
      exit 1
    fi
    SCRIPT="$SCRIPTS/$COMMAND.sh"
    if [[ ! -f "$SCRIPT" ]]; then
      echo "Unknown verdaccio command: $COMMAND" >&2
      exit 1
    fi
    shift 2
    exec bash "$SCRIPT" "$@"
    ;;

  pnpm)
    shift
    exec bash "$SCRIPTS/pnpm-airgap.sh" "$@"
    ;;

  *)
    echo "Unknown subsystem: $SUBSYSTEM" >&2
    echo "Valid subsystems: verdaccio | pnpm" >&2
    exit 1
    ;;
esac
