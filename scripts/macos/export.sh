#!/bin/bash
# macOS export script for Verdaccio migration (G-YL project)
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
source "$SCRIPT_DIR/../common/common.sh"

OUTPUT_DIR="${1:-$VERDACCIO_ROOT/migration}"
EXCLUDE_RUNTIME="${2:-false}"

if [[ "$EXCLUDE_RUNTIME" == "true" ]] || [[ "$EXCLUDE_RUNTIME" == "-ExcludeRuntime" ]]; then
  EXCLUDE_RUNTIME="true"
else
  EXCLUDE_RUNTIME="false"
fi

ensure_dir "$OUTPUT_DIR"

# Check for external registry
MANAGED_PID=$(get_owned_verdaccio_process 2>/dev/null || true)
WAS_RUNNING="false"
if [[ -n "$MANAGED_PID" ]]; then
  WAS_RUNNING="true"
fi

if test_verdaccio_endpoint && [[ "$WAS_RUNNING" != "true" ]]; then
  echo "A registry is running on port 4873 but is not managed by this project. Stop it before exporting." >&2
  exit 1
fi

TIMESTAMP=$(date +"%Y%m%d-%H%M%S")
STAGING_DIR="$OUTPUT_DIR/verdaccio-migration-$TIMESTAMP"
ARCHIVE_PATH="$OUTPUT_DIR/verdaccio-migration-$TIMESTAMP.zip"
ensure_dir "$STAGING_DIR"

# Stop temporarily for consistent snapshot
if [[ "$WAS_RUNNING" == "true" ]]; then
  echo "Stopping Verdaccio briefly to create a consistent snapshot..."
  stop_owned_verdaccio > /dev/null
fi

# Copy conf, storage, plugins
for dir in conf storage plugins; do
  src="$VERDACCIO_ROOT/$dir"
  dst="$STAGING_DIR/$dir"
  if [[ -d "$src" ]]; then
    cp -R "$src" "$dst"
  else
    ensure_dir "$dst"
  fi
done

# Runtime (zip) handling - macOS: skip if no zip present
RUNTIME_INCLUDED="false"
if [[ "$EXCLUDE_RUNTIME" != "true" ]]; then
  ARCHIVE_FILE=$(get_archive_path 2>/dev/null || true)
  if [[ -n "$ARCHIVE_FILE" && -f "$ARCHIVE_FILE" ]]; then
    EXPECTED_HASH=$(get_expected_archive_hash "$ARCHIVE_FILE" 2>/dev/null || true)
    if [[ -n "$EXPECTED_HASH" ]]; then
      ACTUAL_HASH=$(shasum -a 256 "$ARCHIVE_FILE" | awk '{print $1}' | tr '[:lower:]' '[:upper:]')
      if [[ "$ACTUAL_HASH" == "$EXPECTED_HASH" ]]; then
        RUNTIME_TARGET="$STAGING_DIR/runtime"
        ensure_dir "$RUNTIME_TARGET"
        cp "$ARCHIVE_FILE" "$RUNTIME_TARGET/"
        cp "${ARCHIVE_FILE}.sha256" "$RUNTIME_TARGET/"
        cp "$RUNTIME_SPEC_PATH" "$STAGING_DIR/"
        RUNTIME_INCLUDED="true"
      fi
    fi
  fi
fi

# Write manifest
MANIFEST=$(python3 -c "
import json, datetime
m = {
    'schemaVersion': 2,
    'type': 'verdaccio-native-node',
    'createdAt': datetime.datetime.now(datetime.timezone.utc).isoformat(),
    'directories': ['conf', 'storage', 'plugins'],
    'runtimeIncluded': $([ "$RUNTIME_INCLUDED" = "true" ] && echo "True" || echo "False")
}
print(json.dumps(m, indent=2))
")
write_json_file "$STAGING_DIR/manifest.json" "$MANIFEST"

# Compress
compress_dir_to_zip "$STAGING_DIR" "$ARCHIVE_PATH"

# Cleanup staging
rm -rf "$STAGING_DIR"

# Restart if was running
if [[ "$WAS_RUNNING" == "true" ]]; then
  echo "Restarting Verdaccio..."
  "$SCRIPT_DIR/start.sh"
fi

echo ""
echo "Verdaccio migration archive exported:"
echo "$ARCHIVE_PATH"
if [[ "$EXCLUDE_RUNTIME" == "true" ]]; then
  echo "WARNING: This is a data-only archive. The destination must already have an offline runtime." >&2
fi
