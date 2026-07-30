#!/bin/bash
# macOS import script for Verdaccio migration (G-YL project)
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
source "$SCRIPT_DIR/../common/common.sh"

ARCHIVE_PATH="${1:-}"

# Auto-detect latest migration archive
if [[ -z "$ARCHIVE_PATH" ]]; then
  DEFAULT_DIR="$VERDACCIO_ROOT/migration"
  LATEST=$(ls -t "$DEFAULT_DIR"/verdaccio-migration-*.zip 2>/dev/null | head -1 || true)
  if [[ -z "$LATEST" ]]; then
    echo "No migration archive provided or found under $DEFAULT_DIR" >&2
    exit 1
  fi
  ARCHIVE_PATH="$LATEST"
fi

ARCHIVE_PATH="$(cd "$(dirname "$ARCHIVE_PATH")" && pwd)/$(basename "$ARCHIVE_PATH")"

if [[ ! -f "$ARCHIVE_PATH" ]]; then
  echo "Migration archive not found: $ARCHIVE_PATH" >&2
  exit 1
fi

TIMESTAMP=$(date +"%Y%m%d-%H%M%S")
EXTRACT_DIR="$VERDACCIO_ROOT/import-tmp-$TIMESTAMP"
BACKUP_DIR="$VERDACCIO_ROOT/backup-before-import-$TIMESTAMP"
CHANGED_DIRS=()
WAS_RUNNING="false"
IMPORT_STARTED="false"

ensure_dir "$EXTRACT_DIR"

cleanup_extract() {
  rm -rf "$EXTRACT_DIR" 2>/dev/null || true
}

trap cleanup_extract EXIT

# Extract archive
if [[ "$ARCHIVE_PATH" == *.tar.gz ]]; then
  tar -xzf "$ARCHIVE_PATH" -C "$EXTRACT_DIR" --exclude 'verdaccio-image.tar' 2>/dev/null || {
    echo "Legacy migration archive extraction failed: $ARCHIVE_PATH" >&2
    exit 1
  }
  echo "Legacy Docker migration detected. The Docker image was skipped."
else
  unzip -qo "$ARCHIVE_PATH" -d "$EXTRACT_DIR"
fi

# Handle nested directory (zip wrapper directory)
CONTENT_ITEMS=$(ls -1 "$EXTRACT_DIR" 2>/dev/null | wc -l | tr -d ' ')
if [[ "$CONTENT_ITEMS" -eq 1 ]] && [[ -d "$EXTRACT_DIR/$(ls -1 "$EXTRACT_DIR")" ]]; then
  WRAPPER_DIR="$EXTRACT_DIR/$(ls -1 "$EXTRACT_DIR")"
  for item in "$WRAPPER_DIR"/* "$WRAPPER_DIR"/.*; do
    base=$(basename "$item")
    if [[ "$base" == "." || "$base" == ".." ]]; then continue; fi
    mv "$item" "$EXTRACT_DIR/" 2>/dev/null || true
  done
  rmdir "$WRAPPER_DIR" 2>/dev/null || true
fi

# Validate archive content
HAS_DATA="false"
for dir in conf storage plugins; do
  if [[ -d "$EXTRACT_DIR/$dir" ]]; then
    HAS_DATA="true"
    break
  fi
done
if [[ "$HAS_DATA" != "true" ]]; then
  echo "The migration archive does not contain conf, storage, or plugins data." >&2
  exit 1
fi

# Check running status
MANAGED_PID=$(get_owned_verdaccio_process 2>/dev/null || true)
if [[ -n "$MANAGED_PID" ]]; then
  WAS_RUNNING="true"
fi
if test_verdaccio_endpoint && [[ "$WAS_RUNNING" != "true" ]]; then
  echo "A registry is running on port 4873 but is not managed by this project. Stop it before importing." >&2
  exit 1
fi

if [[ "$WAS_RUNNING" == "true" ]]; then
  stop_owned_verdaccio > /dev/null
fi

ensure_dir "$BACKUP_DIR"
IMPORT_STARTED="true"

# Backup and replace directories
for dir in conf storage plugins; do
  imported="$EXTRACT_DIR/$dir"
  if [[ ! -d "$imported" ]]; then
    continue
  fi

  current="$VERDACCIO_ROOT/$dir"
  backup_target="$BACKUP_DIR/$dir"
  if [[ -d "$current" ]]; then
    mv "$current" "$backup_target"
  fi
  CHANGED_DIRS+=("$dir")
  cp -R "$imported" "$current"
done

# Fix config paths (Docker -> relative)
CONFIG_PATH="$VERDACCIO_ROOT/conf/config.yaml"
if [[ -f "$CONFIG_PATH" ]]; then
  sed -i '' 's|/verdaccio/storage|../storage|g' "$CONFIG_PATH" 2>/dev/null || true
  sed -i '' 's|/verdaccio/plugins|../plugins|g' "$CONFIG_PATH" 2>/dev/null || true
fi

# Restart if was running before import
if [[ "$WAS_RUNNING" == "true" ]]; then
  echo "Restarting Verdaccio with imported data..."
  "$SCRIPT_DIR/start.sh"
fi

echo ""
echo "Verdaccio migration archive imported without Docker."
echo "Backup of previous local files: $BACKUP_DIR"
echo "URL: http://localhost:4873"
