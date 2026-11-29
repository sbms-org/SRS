#!/usr/bin/env bash
# =============================================================================
# ServiceBook — Export Live Supabase Database
# =============================================================================
# Connects to the live Supabase PostgreSQL database and dumps the schema
# (and optionally data) to timestamped SQL files in ../db-export/.
#
# Usage:
#   bash scripts/export-supabase-db.sh            # schema + data
#   bash scripts/export-supabase-db.sh --schema-only  # schema only
#
# Prerequisites:
#   - supabase CLI (npm install -g supabase) or Docker (if using --docker)
#   - DATABASE_URL set in .env or ENV file
# =============================================================================

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
TIMESTAMP="$(date +%Y-%m-%d-%H%M%S)"
EXPORT_DIR="${PROJECT_DIR}/db-export"

# --- Parse flags ---
SCHEMA_ONLY=false
USE_DOCKER=false

for arg in "$@"; do
  case "$arg" in
    --schema-only) SCHEMA_ONLY=true ;;
    --docker)      USE_DOCKER=true ;;
  esac
done

# --- Load .env ---
if [ -f "${PROJECT_DIR}/.env" ]; then
  set -a
  source "${PROJECT_DIR}/.env"
  set +a
elif [ -n "${DATABASE_URL:-}" ]; then
  : # already set in environment
else
  echo "ERROR: No .env file found and DATABASE_URL is not set."
  echo "Copy .env.example to .env and update DATABASE_URL."
  exit 1
fi

# --- Ensure export directory exists ---
mkdir -p "$EXPORT_DIR"

# --- Build output filenames ---
if [ "$SCHEMA_ONLY" = true ]; then
  SUFFIX="schema-only"
  EXTRA_ARGS="--schema-only"
else
  SUFFIX="full"
  EXTRA_ARGS=""
fi

OUTPUT_FILE="${EXPORT_DIR}/export-${TIMESTAMP}-${SUFFIX}.sql"
echo "Output: $OUTPUT_FILE"

# --- Run export ---
if [ "$USE_DOCKER" = true ]; then
  echo "Using Docker..."
  docker run --rm \
    -v "${EXPORT_DIR}:/workspace" \
    -e DATABASE_URL="$DATABASE_URL" \
    supabase/cli:latest \
    db dump --db-url "$DATABASE_URL" $EXTRA_ARGS \
    --file "/workspace/$(basename "$OUTPUT_FILE")"
else
  echo "Using supabase CLI..."
  if command -v supabase &>/dev/null; then
    supabase db dump --db-url "$DATABASE_URL" $EXTRA_ARGS --file "$OUTPUT_FILE"
  else
    echo "supabase CLI not found locally, trying npx..."
    npx -y supabase db dump --db-url "$DATABASE_URL" $EXTRA_ARGS --file "$OUTPUT_FILE"
  fi
fi

echo ""
echo "=== Export complete ==="
echo "  File:  $OUTPUT_FILE"
echo "  Size:  $(wc -c < "$OUTPUT_FILE") bytes"
echo "  Lines: $(wc -l < "$OUTPUT_FILE")"

# --- Create a symlink to the latest export ---
LATEST_LINK="${EXPORT_DIR}/export-latest-${SUFFIX}.sql"
ln -sf "$(basename "$OUTPUT_FILE")" "$LATEST_LINK"
echo "  Link:  $LATEST_LINK"
