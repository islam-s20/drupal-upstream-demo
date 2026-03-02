#!/usr/bin/env bash
set -euo pipefail

# =============================================================================
# Reset DDEV projects to fresh Drupal installs
# =============================================================================
#
# Usage:
#   ./scripts/reset-ddev.sh           # Reset both upstream and corporate
#   ./scripts/reset-ddev.sh upstream   # Reset upstream only
#   ./scripts/reset-ddev.sh corporate  # Reset corporate only
#

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
UPSTREAM_DIR="$REPO_ROOT/upstream"
CORPORATE_DIR="$REPO_ROOT/sites/corporate"

declare -a RESET_SITES=()
declare -A SITE_URLS=()
declare -A SITE_PASSWORDS=()

reset_site() {
  local name="$1"
  local dir="$2"

  echo "=== Resetting $name ==="
  cd "$dir"

  ddev start
  local output
  output=$(ddev drush site:install -y 2>&1)
  echo "$output"

  local password
  password=$(echo "$output" | grep -oP 'User password: \K\S+')
  local url
  url=$(ddev describe -j 2>/dev/null | python3 -c "import sys,json; print(json.load(sys.stdin)['raw']['primary_url'])" 2>/dev/null || echo "unknown")

  RESET_SITES+=("$name")
  SITE_URLS["$name"]="$url"
  SITE_PASSWORDS["$name"]="${password:-unknown}"

  echo "$name reset complete."
  echo ""
}

target="${1:-all}"

case "$target" in
  upstream)
    reset_site "Upstream" "$UPSTREAM_DIR"
    ;;
  corporate)
    reset_site "Corporate" "$CORPORATE_DIR"
    ;;
  all)
    reset_site "Upstream" "$UPSTREAM_DIR"
    reset_site "Corporate" "$CORPORATE_DIR"
    ;;
  *)
    echo "Usage: $0 [upstream|corporate|all]"
    exit 1
    ;;
esac

echo ""
echo "Done. Fresh databases ready."
echo ""
printf "%-12s %-10s %-15s %s\n" "Site" "User" "Password" "URL"
printf "%-12s %-10s %-15s %s\n" "----" "----" "--------" "---"
for site in "${RESET_SITES[@]}"; do
  printf "%-12s %-10s %-15s %s\n" "$site" "admin" "${SITE_PASSWORDS[$site]}" "${SITE_URLS[$site]}"
done
