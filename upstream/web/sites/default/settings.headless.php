<?php

/**
 * @file
 * Headless (decoupled) site settings.
 *
 * This file is included by settings.php when present, configuring this
 * Drupal site as a headless CMS backend serving JSON:API to a frontend
 * application (e.g., Next.js).
 *
 * To make a site headless:
 *   1. Keep this file in the site's repo (it ships with the upstream)
 *   2. Configure CORS in services.yml for your frontend domain
 *   3. Set up an OAuth consumer at /admin/config/services/consumer
 *
 * To make a site standard (non-headless):
 *   Remove this file from the site's repo.
 */

/**
 * Activate the headless config split.
 *
 * This enables headless-specific configuration such as:
 *   - JSON:API resource exposure settings
 *   - Decoupled preview configuration
 *   - Build hooks for frontend deployments
 *   - OAuth/Simple OAuth settings
 */
$config['config_split.config_split.headless']['status'] = TRUE;

/**
 * JSON:API write operations.
 *
 * By default, JSON:API allows read/write. For production headless sites,
 * consider enabling read-only mode for security:
 *
 * @code
 * $config['jsonapi.settings']['read_only'] = TRUE;
 * @endcode
 */
