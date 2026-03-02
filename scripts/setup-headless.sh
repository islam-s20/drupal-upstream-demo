#!/usr/bin/env bash
set -euo pipefail

# =============================================================================
# Configure an existing Pantheon site for headless operation
# =============================================================================
#
# Usage:
#   ./setup-headless.sh <site-name> <frontend-url>
#
# Example:
#   ./setup-headless.sh headless-api https://my-frontend.vercel.app
#
# Prerequisites:
#   - Terminus CLI installed and authenticated
#   - Site already exists on Pantheon
# =============================================================================

SITE_NAME="${1:?Usage: $0 <site-name> <frontend-url>}"
FRONTEND_URL="${2:?Usage: $0 <site-name> <frontend-url>}"

echo "=============================================="
echo "  Configuring ${SITE_NAME} for headless"
echo "  Frontend URL: ${FRONTEND_URL}"
echo "=============================================="
echo ""

# -----------------------------------------------
# 1. Enable headless modules
# -----------------------------------------------
echo "==> [1/3] Enabling headless modules..."
terminus drush "${SITE_NAME}.dev" -- en \
  jsonapi jsonapi_extras \
  simple_oauth consumers \
  --yes

echo "    Modules enabled."

# -----------------------------------------------
# 2. Enable headless config split
# -----------------------------------------------
echo ""
echo "==> [2/3] Activating headless config split..."
terminus drush "${SITE_NAME}.dev" -- config:set \
  config_split.config_split.headless status 1 --yes 2>/dev/null || \
  echo "    Note: headless config split may need to be created first."

# -----------------------------------------------
# 3. Generate sample content (if devel available)
# -----------------------------------------------
echo ""
echo "==> [3/3] Generating sample content..."
terminus drush "${SITE_NAME}.dev" -- en devel_generate --yes 2>/dev/null && \
  terminus drush "${SITE_NAME}.dev" -- devel-generate:content 5 \
    --bundles=article --yes 2>/dev/null || \
  echo "    Note: devel_generate not available. Create content manually."

# -----------------------------------------------
# Summary
# -----------------------------------------------
SITE_URL="https://dev-${SITE_NAME}.pantheonsite.io"
echo ""
echo "=============================================="
echo "  Headless configuration complete!"
echo "=============================================="
echo ""
echo "  MANUAL STEPS REQUIRED:"
echo ""
echo "  1. Create an OAuth consumer:"
echo "     ${SITE_URL}/admin/config/services/consumer"
echo "     - Set a label (e.g., 'Next.js Frontend')"
echo "     - Note the Client ID and Client Secret"
echo "     - Grant 'Content editor' or appropriate role"
echo ""
echo "  2. Configure CORS (edit via SFTP or Terminus):"
echo "     File: web/sites/default/services.yml"
echo "     ─────────────────────────────────────────"
echo "     parameters:"
echo "       cors.config:"
echo "         enabled: true"
echo "         allowedHeaders:"
echo "           - Content-Type"
echo "           - Authorization"
echo "           - X-CSRF-Token"
echo "         allowedMethods: [GET, POST, PATCH, DELETE, OPTIONS]"
echo "         allowedOrigins:"
echo "           - '${FRONTEND_URL}'"
echo "           - 'http://localhost:3000'"
echo "         supportsCredentials: true"
echo "     ─────────────────────────────────────────"
echo ""
echo "  3. Set up the Next.js frontend:"
echo "     cp frontend/.env.example frontend/.env.local"
echo "     # Edit frontend/.env.local:"
echo "     NEXT_PUBLIC_DRUPAL_BASE_URL=${SITE_URL}"
echo "     NEXT_IMAGE_DOMAIN=dev-${SITE_NAME}.pantheonsite.io"
echo "     DRUPAL_CLIENT_ID=<from step 1>"
echo "     DRUPAL_CLIENT_SECRET=<from step 1>"
echo ""
echo "  4. Run the frontend:"
echo "     cd frontend && npm install && npm run dev"
echo ""
echo "  5. Verify the JSON:API endpoint:"
echo "     curl ${SITE_URL}/jsonapi/node/article"
echo ""
