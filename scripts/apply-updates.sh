#!/usr/bin/env bash
set -euo pipefail

# =============================================================================
# Apply Custom Upstream updates to all child sites
# =============================================================================
#
# Usage:
#   ./apply-updates.sh                    # Interactive (pauses on conflicts)
#   ./apply-updates.sh --auto-resolve     # Auto-resolve conflicts favoring upstream
#   ./apply-updates.sh --dry-run          # Check for updates without applying
#
# Prerequisites:
#   - Terminus CLI installed and authenticated
#   - PANTHEON_ORG_ID env var set
# =============================================================================

MODE="${1:-}"
ORG_ID="${PANTHEON_ORG_ID:?Set PANTHEON_ORG_ID env var}"

echo "=============================================="
echo "  Applying Upstream Updates"
echo "  Mode: ${MODE:-interactive}"
echo "=============================================="
echo ""

# Fetch all sites in the organization
echo "==> Fetching sites in organization..."
SITES=$(terminus org:site:list "${ORG_ID}" --format=list --field=name 2>/dev/null)

if [ -z "${SITES}" ]; then
  echo "    No sites found in organization."
  exit 0
fi

TOTAL=0
UPDATED=0
SKIPPED=0
FAILED=0

for SITE in ${SITES}; do
  TOTAL=$((TOTAL + 1))
  echo ""
  echo "--- ${SITE} ---"

  # Check if upstream updates are available
  STATUS=$(terminus upstream:updates:status "${SITE}.dev" 2>/dev/null || echo "error")

  if [ "${STATUS}" = "current" ]; then
    echo "    [SKIP] Already up to date."
    SKIPPED=$((SKIPPED + 1))
    continue
  fi

  if [ "${STATUS}" = "error" ]; then
    echo "    [FAIL] Could not check update status."
    FAILED=$((FAILED + 1))
    continue
  fi

  # Dry run mode — just report
  if [ "${MODE}" = "--dry-run" ]; then
    echo "    [INFO] Updates available (dry run, not applying)."
    continue
  fi

  echo "    Applying upstream updates..."

  if [ "${MODE}" = "--auto-resolve" ]; then
    if terminus upstream:updates:apply "${SITE}.dev" --accept-upstream --yes 2>/dev/null; then
      echo "    Updates applied (auto-resolved conflicts)."
    else
      echo "    [FAIL] Could not apply updates."
      FAILED=$((FAILED + 1))
      continue
    fi
  else
    if terminus upstream:updates:apply "${SITE}.dev" --yes 2>/dev/null; then
      echo "    Updates applied."
    else
      echo "    [FAIL] Could not apply updates (conflicts may need manual resolution)."
      FAILED=$((FAILED + 1))
      continue
    fi
  fi

  # Wait for build to complete
  echo "    Waiting for build..."
  terminus build:workflow:wait "${SITE}.dev" 2>/dev/null || true

  # Run database updates
  echo "    Running database updates..."
  terminus drush "${SITE}.dev" -- updatedb --yes 2>/dev/null || true

  # Clear caches
  terminus drush "${SITE}.dev" -- cache:rebuild 2>/dev/null || true

  echo "    [OK] ${SITE} updated successfully."
  UPDATED=$((UPDATED + 1))
done

echo ""
echo "=============================================="
echo "  Summary"
echo "=============================================="
echo "  Total sites:   ${TOTAL}"
echo "  Updated:       ${UPDATED}"
echo "  Skipped:       ${SKIPPED}"
echo "  Failed:        ${FAILED}"
echo "=============================================="
