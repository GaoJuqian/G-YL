#!/bin/bash
# macOS pnpm-airgap wrapper script (G-YL project)
# Equivalent to scripts/pnpm-airgap.ps1 on Windows
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
CLI_PATH="$ROOT/package/dist/cli.cjs"

MODE="Help"
REGISTRY="http://localhost:4873"
SOURCE_REGISTRY="https://registry.npmjs.org"
PACKAGES_DIR=""
OUTPUT_DIR=""
LOCKFILE=""
STATE_FILE=""
REGISTRY_STATE_FILE=""
TOOL_PACKAGE=""
CONCURRENCY=3
DRY_RUN="false"
SKIP_OPTIONAL="false"
NO_SKIP_EXISTING="false"
NO_START_REGISTRY="false"
SKIP_AUTH_CHECK="false"
YES="false"
DEBUG="false"
STARTED_FROM_WIZARD="false"

# ---------------------------------------------------------------------------
# Parse arguments
# ---------------------------------------------------------------------------
parse_args() {
  while [[ $# -gt 0 ]]; do
    case "$1" in
      Help|Wizard|State|Fetch|Login|Publish|Prune|Info|PublishTool)
        MODE="$1"; shift ;;
      -Registry) REGISTRY="$2"; shift 2 ;;
      -SourceRegistry) SOURCE_REGISTRY="$2"; shift 2 ;;
      -PackagesDir) PACKAGES_DIR="$2"; shift 2 ;;
      -OutputDir) OUTPUT_DIR="$2"; shift 2 ;;
      -Lockfile) LOCKFILE="$2"; shift 2 ;;
      -StateFile) STATE_FILE="$2"; shift 2 ;;
      -RegistryStateFile) REGISTRY_STATE_FILE="$2"; shift 2 ;;
      -ToolPackage) TOOL_PACKAGE="$2"; shift 2 ;;
      -Concurrency) CONCURRENCY="$2"; shift 2 ;;
      -DryRun) DRY_RUN="true"; shift ;;
      -SkipOptional) SKIP_OPTIONAL="true"; shift ;;
      -NoSkipExisting) NO_SKIP_EXISTING="true"; shift ;;
      -NoStartRegistry) NO_START_REGISTRY="true"; shift ;;
      -SkipAuthCheck) SKIP_AUTH_CHECK="true"; shift ;;
      -Yes) YES="true"; shift ;;
      -Debug) DEBUG="true"; shift ;;
      *) shift ;;
    esac
  done
}

parse_args "$@"

# Default paths
if [[ -z "$PACKAGES_DIR" ]]; then
  PACKAGES_DIR="$ROOT/airgap-packages"
fi
if [[ -z "$OUTPUT_DIR" ]]; then
  OUTPUT_DIR="$ROOT/airgap-packages"
fi
if [[ -z "$LOCKFILE" ]]; then
  LOCKFILE="$ROOT/pnpm-lock.yaml"
fi
if [[ -z "$STATE_FILE" ]]; then
  STATE_FILE="$ROOT/registry-state.json"
fi
if [[ -z "$TOOL_PACKAGE" ]]; then
  TOOL_PACKAGE="$ROOT/pnpm-airgap-2.3.0.tgz"
fi

# ---------------------------------------------------------------------------
# Helper functions
# ---------------------------------------------------------------------------

show_usage() {
  echo "pnpm-airgap macOS helper script"
  echo ""
  echo "Usage:"
  echo "  ./pnpm-airgap.sh Help"
  echo "  ./pnpm-airgap.sh Wizard"
  echo "  ./pnpm-airgap.sh Login"
  echo "  ./pnpm-airgap.sh State -StateFile ./registry-state.json"
  echo "  ./pnpm-airgap.sh Fetch -Lockfile /path/to/pnpm-lock.yaml -OutputDir ./airgap-packages"
  echo "  ./pnpm-airgap.sh Publish -PackagesDir ./airgap-packages"
  echo "  ./pnpm-airgap.sh Prune -Lockfile /path/to/pnpm-lock.yaml"
  echo "  ./pnpm-airgap.sh Info -PackagesDir ./airgap-packages"
  echo "  ./pnpm-airgap.sh PublishTool"
  echo ""
  echo "Details: see pnpm-airgap-使用说明.md"
}

read_wizard_value() {
  local prompt="$1"
  local default="$2"
  if [[ -n "$default" ]]; then
    printf "%s [%s]: " "$prompt" "$default"
    read -r value
    if [[ -z "$value" ]]; then
      echo "$default"
    else
      echo "$value"
    fi
  else
    printf "%s: " "$prompt"
    read -r value
    echo "$value"
  fi
}

read_wizard_yes_no() {
  local prompt="$1"
  local default="${2:-false}"
  local default_text
  if [[ "$default" == "true" ]]; then
    default_text="Y/n"
  else
    default_text="y/N"
  fi
  printf "%s [%s]: " "$prompt" "$default_text"
  read -r value
  if [[ -z "$value" ]]; then
    if [[ "$default" == "true" ]]; then echo "true"; else echo "false"; fi
    return
  fi
  case "$value" in
    y|Y|yes|YES|Yes|是) echo "true" ;;
    *) echo "false" ;;
  esac
}

test_registry() {
  local url="$1"
  curl -s --max-time 5 "${url%/}/-/ping" > /dev/null 2>&1
}

ensure_registry() {
  if test_registry "$REGISTRY"; then
    return 0
  fi

  local start_script="$ROOT/scripts/macos/start.sh"
  if [[ "$NO_START_REGISTRY" != "true" && -f "$start_script" ]]; then
    echo "Registry is not reachable. Starting local Verdaccio..."
    bash "$start_script"
    for i in $(seq 1 20); do
      if test_registry "$REGISTRY"; then
        return 0
      fi
      sleep 1
    done
  fi

  echo "Registry is not reachable: $REGISTRY" >&2
  exit 1
}

ensure_registry_auth() {
  if [[ "$SKIP_AUTH_CHECK" == "true" ]]; then
    return 0
  fi
  if ! npm whoami --registry "$REGISTRY" > /dev/null 2>&1; then
    echo "Not logged in to registry: $REGISTRY. Run: npm adduser --registry $REGISTRY --auth-type=legacy" >&2
    exit 1
  fi
}

ensure_pnpm_airgap_cli() {
  if [[ -f "$CLI_PATH" ]]; then
    return 0
  fi

  # Extract from tgz if available
  local tgz
  tgz=$(ls -t "$ROOT"/pnpm-airgap-*.tgz 2>/dev/null | head -1 || true)
  if [[ -z "$tgz" ]]; then
    echo "pnpm-airgap CLI not found, and no pnpm-airgap-*.tgz file exists under: $ROOT" >&2
    exit 1
  fi

  tar -xzf "$tgz" -C "$ROOT"
  if [[ ! -f "$CLI_PATH" ]]; then
    echo "pnpm-airgap CLI not found after extraction: $CLI_PATH" >&2
    exit 1
  fi
}

invoke_cli() {
  local args=("$@")
  if [[ "$DEBUG" == "true" ]]; then
    echo "Running: node $CLI_PATH ${args[*]}" >&2
  fi
  node "$CLI_PATH" "${args[@]}"
}

resolve_existing_path() {
  local path="$1"
  local desc="$2"
  if [[ ! -e "$path" ]]; then
    echo "$desc not found: $path" >&2
    exit 1
  fi
  echo "$(cd "$(dirname "$path")" && pwd)/$(basename "$path")"
}

resolve_packages_dir() {
  if [[ -d "$PACKAGES_DIR" ]]; then
    echo "$(cd "$PACKAGES_DIR" && pwd)"
    return 0
  fi
  echo "airgap packages directory not found: $PACKAGES_DIR" >&2
  echo ""
  echo "You need to provide a downloaded package directory."
  echo ""
  echo "Online machine:"
  echo "  ./pnpm-airgap.sh Fetch -Lockfile /path/to/pnpm-lock.yaml -OutputDir ./airgap-packages"
  echo ""
  echo "Offline machine:"
  echo "  ./pnpm-airgap.sh Publish -PackagesDir ./airgap-packages"
  exit 1
}

invoke_verdaccio_login() {
  ensure_registry

  local current_user
  current_user=$(npm whoami --registry "$REGISTRY" 2>/dev/null || true)
  if [[ -n "$current_user" ]]; then
    echo "Already logged in to Verdaccio: $current_user"
    return 0
  fi

  echo "Logging in to Verdaccio: $REGISTRY"
  echo "If the user does not exist, Verdaccio will prompt to create a new user."
  npm adduser --registry "$REGISTRY" --auth-type=legacy
}

invoke_publish_packages() {
  ensure_registry
  ensure_registry_auth

  local resolved_packages
  resolved_packages=$(resolve_packages_dir)

  local cli_args=(
    "publish"
    "-p" "$resolved_packages"
    "-r" "$REGISTRY"
    "--concurrency" "$CONCURRENCY"
  )

  if [[ "$NO_SKIP_EXISTING" == "true" ]]; then
    cli_args+=("--no-skip-existing")
  fi
  if [[ "$DRY_RUN" == "true" ]]; then
    cli_args+=("--dry-run")
  fi
  if [[ "$DEBUG" == "true" ]]; then
    cli_args+=("--debug")
  fi

  invoke_cli "${cli_args[@]}"
}

show_fetch_complete_hint() {
  echo ""
  echo "Online dependency packages fetched."
  echo "Offline packages directory: $OUTPUT_DIR"
  if [[ -n "$REGISTRY_STATE_FILE" ]]; then
    echo "Incremental state file: $REGISTRY_STATE_FILE"
  fi
  echo ""
  if [[ -n "$REGISTRY_STATE_FILE" ]]; then
    echo "Next: copy the packages dir and state file to the offline environment, then publish:"
  else
    echo "Next: copy the packages dir to the offline environment, then publish:"
  fi
  echo "  ./pnpm-airgap.sh Login"
  echo "  ./pnpm-airgap.sh Publish -PackagesDir \"$OUTPUT_DIR\""
}

invoke_post_fetch_wizard() {
  show_fetch_complete_hint

  if [[ "$STARTED_FROM_WIZARD" != "true" ]]; then
    return 0
  fi

  local cont
  cont=$(read_wizard_yes_no "Continue to offline publish to Verdaccio?" "false")
  if [[ "$cont" != "true" ]]; then
    return 0
  fi

  local publish_default="$OUTPUT_DIR"
  REGISTRY=$(read_wizard_value "Target Verdaccio address" "$REGISTRY")
  PACKAGES_DIR=$(read_wizard_value "Offline packages directory" "$publish_default")
  CONCURRENCY=$(read_wizard_value "Publish concurrency" "$CONCURRENCY")
  DRY_RUN=$(read_wizard_yes_no "Preview only (dry-run)?" "false")
  SKIP_AUTH_CHECK=$(read_wizard_yes_no "Skip npm login check?" "false")

  if [[ "$SKIP_AUTH_CHECK" != "true" ]]; then
    local do_login
    do_login=$(read_wizard_yes_no "Login to Verdaccio first?" "true")
    if [[ "$do_login" == "true" ]]; then
      invoke_verdaccio_login
    fi
  fi

  invoke_publish_packages
}

start_chinese_wizard() {
  echo ""
  echo "pnpm-airgap Chinese Wizard"
  echo ""
  echo "1. Login to Verdaccio"
  echo "2. Export Verdaccio state"
  echo "3. Online download dependencies"
  echo "4. Publish offline packages to Verdaccio"
  echo "5. Clean stale Verdaccio versions"
  echo "6. View offline package info"
  echo "7. Publish pnpm-airgap tool to Verdaccio"
  echo "0. Exit"
  echo ""

  local choice
  choice=$(read_wizard_value "Select operation" "")

  case "$choice" in
    1)
      MODE="Login"
      REGISTRY=$(read_wizard_value "Verdaccio address" "$REGISTRY")
      return 0
      ;;
    2)
      MODE="State"
      REGISTRY=$(read_wizard_value "Verdaccio address" "$REGISTRY")
      STATE_FILE=$(read_wizard_value "State file output path" "$STATE_FILE")
      return 0
      ;;
    3)
      MODE="Fetch"
      LOCKFILE=$(read_wizard_value "pnpm-lock.yaml path" "$LOCKFILE")
      OUTPUT_DIR=$(read_wizard_value "Download output directory" "$OUTPUT_DIR")
      SOURCE_REGISTRY=$(read_wizard_value "Source registry address" "$SOURCE_REGISTRY")

      local state_default=""
      if [[ -n "$REGISTRY_STATE_FILE" ]]; then
        state_default="$REGISTRY_STATE_FILE"
      elif [[ -f "$STATE_FILE" ]]; then
        state_default="$STATE_FILE"
      fi

      local state_prompt
      if [[ -n "$state_default" ]]; then
        state_prompt="Incremental state file path (enter 'none' to skip)"
      else
        state_prompt="Incremental state file path (leave blank to skip)"
      fi
      local state_value
      state_value=$(read_wizard_value "$state_prompt" "$state_default")
      case "$state_value" in
        none|NONE|无|不用|不使用) REGISTRY_STATE_FILE="" ;;
        *) REGISTRY_STATE_FILE="$state_value" ;;
      esac

      CONCURRENCY=$(read_wizard_value "Download concurrency" "$CONCURRENCY")
      SKIP_OPTIONAL=$(read_wizard_yes_no "Skip optionalDependencies?" "false")
      return 0
      ;;
    4)
      MODE="Publish"
      REGISTRY=$(read_wizard_value "Target Verdaccio address" "$REGISTRY")
      PACKAGES_DIR=$(read_wizard_value "Offline packages directory" "$PACKAGES_DIR")
      CONCURRENCY=$(read_wizard_value "Publish concurrency" "$CONCURRENCY")
      DRY_RUN=$(read_wizard_yes_no "Preview only (dry-run)?" "false")
      SKIP_AUTH_CHECK=$(read_wizard_yes_no "Skip npm login check?" "false")
      return 0
      ;;
    5)
      MODE="Prune"
      REGISTRY=$(read_wizard_value "Verdaccio address" "$REGISTRY")
      LOCKFILE=$(read_wizard_value "pnpm-lock.yaml path for keeping versions" "$LOCKFILE")
      CONCURRENCY=$(read_wizard_value "Prune concurrency" "$CONCURRENCY")
      YES=$(read_wizard_yes_no "Really delete? Selecting no = preview only" "false")
      return 0
      ;;
    6)
      MODE="Info"
      PACKAGES_DIR=$(read_wizard_value "Offline packages directory" "$PACKAGES_DIR")
      return 0
      ;;
    7)
      MODE="PublishTool"
      REGISTRY=$(read_wizard_value "Target Verdaccio address" "$REGISTRY")
      TOOL_PACKAGE=$(read_wizard_value "pnpm-airgap tgz file path" "$TOOL_PACKAGE")
      SKIP_AUTH_CHECK=$(read_wizard_yes_no "Skip npm login check?" "false")
      return 0
      ;;
    0)
      echo "Exited."
      return 1
      ;;
    *)
      echo "Unrecognized selection. Exited."
      return 1
      ;;
  esac
}

# ---------------------------------------------------------------------------
# Main
# ---------------------------------------------------------------------------

if [[ "$MODE" == "Help" ]]; then
  show_usage
  exit 0
fi

if [[ "$MODE" == "Wizard" ]]; then
  STARTED_FROM_WIZARD="true"
  if ! start_chinese_wizard; then
    exit 0
  fi
fi

if [[ "$MODE" == "Login" ]]; then
  invoke_verdaccio_login
  exit 0
fi

# Ensure CLI is available
if ! command -v node &> /dev/null; then
  echo "Node.js is required but not found in PATH." >&2
  exit 1
fi

ensure_pnpm_airgap_cli

# Dispatch by mode
case "$MODE" in
  Fetch)
    resolved_lockfile=$(resolve_existing_path "$LOCKFILE" "pnpm lockfile")
    cli_args=(
      "fetch"
      "-l" "$resolved_lockfile"
      "-o" "$OUTPUT_DIR"
      "-r" "$SOURCE_REGISTRY"
      "--concurrency" "$CONCURRENCY"
    )

    if [[ -n "$REGISTRY_STATE_FILE" ]]; then
      resolved_state=$(resolve_existing_path "$REGISTRY_STATE_FILE" "registry state file")
      cli_args+=("--registry-state" "$resolved_state")
    fi
    if [[ "$SKIP_OPTIONAL" == "true" ]]; then
      cli_args+=("--skip-optional")
    fi
    if [[ "$DEBUG" == "true" ]]; then
      cli_args+=("--debug")
    fi

    invoke_cli "${cli_args[@]}"
    invoke_post_fetch_wizard
    ;;

  Publish)
    invoke_publish_packages
    ;;

  State)
    ensure_registry
    invoke_cli "registry-state" "export" "-r" "$REGISTRY" "-o" "$STATE_FILE"
    ;;

  Prune)
    ensure_registry
    ensure_registry_auth
    resolved_lockfile=$(resolve_existing_path "$LOCKFILE" "pnpm lockfile")
    cli_args=(
      "prune"
      "-l" "$resolved_lockfile"
      "-r" "$REGISTRY"
      "--concurrency" "$CONCURRENCY"
    )
    if [[ "$YES" == "true" ]]; then
      cli_args+=("--yes")
    fi
    if [[ "$DEBUG" == "true" ]]; then
      cli_args+=("--debug")
    fi
    invoke_cli "${cli_args[@]}"
    ;;

  Info)
    resolved_packages=$(resolve_packages_dir)
    invoke_cli "info" "$resolved_packages"
    ;;

  PublishTool)
    ensure_registry
    ensure_registry_auth
    resolved_tool=$(resolve_existing_path "$TOOL_PACKAGE" "pnpm-airgap package tarball")
    npm publish "$resolved_tool" --registry "$REGISTRY"
    ;;
esac
