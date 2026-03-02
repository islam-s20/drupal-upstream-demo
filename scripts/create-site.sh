#!/usr/bin/env bash
set -euo pipefail

# =============================================================================
# Create a new Pantheon site from the Custom Upstream
# =============================================================================
#
# Usage:
#   ./create-site.sh <site-name> <label> [headless]
#
# Examples:
#   ./create-site.sh corporate-site "Corporate Site"
#   ./create-site.sh headless-api "Headless API" headless
#
# Prerequisites:
#   - Terminus CLI installed and authenticated
#   - PANTHEON_ORG_ID env var set
#   - CUSTOM_UPSTREAM_ID env var set (find via: terminus upstream:list --org=<org>)
# =============================================================================

SITE_NAME="${1:?Usage: $0 <site-name> <label> [headless]}"
SITE_LABEL="${2:?Usage: $0 <site-name> <label> [headless]}"
SITE_TYPE="${3:-standard}" # "standard" or "headless"
ORG_ID="${PANTHEON_ORG_ID:?Set PANTHEON_ORG_ID env var}"
UPSTREAM_ID="${CUSTOM_UPSTREAM_ID:?Set CUSTOM_UPSTREAM_ID env var}"

echo "=============================================="
echo "  Creating Pantheon site: ${SITE_NAME}"
echo "  Label:    ${SITE_LABEL}"
echo "  Type:     ${SITE_TYPE}"
echo "  Upstream: ${UPSTREAM_ID}"
echo "=============================================="

# -----------------------------------------------
# 1. Create site from Custom Upstream
# -----------------------------------------------
echo ""
echo "==> [1/6] Creating site from Custom Upstream..."
terminus site:create "${SITE_NAME}" "${SITE_LABEL}" "${UPSTREAM_ID}" \
  --org="${ORG_ID}"

echo "    Waiting for site provisioning..."
terminus build:workflow:wait "${SITE_NAME}.dev" || true

# -----------------------------------------------
# 2. Install Drupal
# -----------------------------------------------
echo ""
echo "==> [2/6] Installing Drupal..."
terminus drush "${SITE_NAME}.dev" -- site:install standard \
  --site-name="${SITE_LABEL}" \
  --account-name=admin \
  --account-pass=admin \
  --yes

# -----------------------------------------------
# 3. Enable shared modules
# -----------------------------------------------
echo ""
echo "==> [3/6] Enabling shared modules..."
terminus drush "${SITE_NAME}.dev" -- en \
  admin_toolbar admin_toolbar_tools \
  pathauto metatag redirect \
  config_split \
  jsonapi jsonapi_extras \
  pantheon_advanced_page_cache \
  demo_shared \
  --yes

# -----------------------------------------------
# 4. Headless-specific setup (if applicable)
# -----------------------------------------------
if [ "${SITE_TYPE}" = "headless" ]; then
  echo ""
  echo "==> [4/6] Configuring headless modules..."
  terminus drush "${SITE_NAME}.dev" -- en \
    simple_oauth \
    consumers \
    --yes

  # Enable headless config split
  terminus drush "${SITE_NAME}.dev" -- config:set \
    config_split.config_split.headless status 1 --yes 2>/dev/null || true

  echo "    Headless modules enabled."
else
  echo ""
  echo "==> [4/6] Skipping headless setup (standard site)."

  # Remove headless settings file for standard sites
  terminus drush "${SITE_NAME}.dev" -- eval \
    "unlink(DRUPAL_ROOT . '/sites/default/settings.headless.php');" 2>/dev/null || true
fi

# -----------------------------------------------
# 5. Export initial config
# -----------------------------------------------
echo ""
echo "==> [5/6] Exporting initial configuration..."
terminus drush "${SITE_NAME}.dev" -- config:export --yes 2>/dev/null || true

# -----------------------------------------------
# 6. Clear caches
# -----------------------------------------------
echo ""
echo "==> [6/6] Clearing caches..."
terminus drush "${SITE_NAME}.dev" -- cache:rebuild

# -----------------------------------------------
# Summary
# -----------------------------------------------
SITE_URL="https://dev-${SITE_NAME}.pantheonsite.io"
echo ""
echo "=============================================="
echo "  Site created successfully!"
echo "=============================================="
echo ""
echo "  URL:       ${SITE_URL}"
echo "  Admin:     ${SITE_URL}/user/login"
echo "  Username:  admin"
echo "  Password:  admin"
echo ""
echo "  Dashboard: https://dashboard.pantheon.io/sites/$(terminus site:info "${SITE_NAME}" --field=id)"
echo ""

if [ "${SITE_TYPE}" = "headless" ]; then
  echo "  HEADLESS NEXT STEPS:"
  echo "  ─────────────────────"
  echo "  1. Create an OAuth consumer:"
  echo "     ${SITE_URL}/admin/config/services/consumer"
  echo ""
  echo "  2. Configure CORS in web/sites/default/services.yml:"
  echo "     Set cors.config.enabled: true"
  echo "     Add your Next.js domain to allowedOrigins"
  echo ""
  echo "  3. Configure the Next.js frontend:"
  echo "     cp frontend/.env.example frontend/.env.local"
  echo "     # Set NEXT_PUBLIC_DRUPAL_BASE_URL=${SITE_URL}"
  echo "     # Set DRUPAL_CLIENT_ID and DRUPAL_CLIENT_SECRET"
  echo ""
  echo "  4. Run the frontend:"
  echo "     cd frontend && npm install && npm run dev"
  echo ""
fi

echo "  IMPORTANT: Change the admin password before going live!"
echo ""
