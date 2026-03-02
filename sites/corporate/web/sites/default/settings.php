<?php

/**
 * @file
 * Drupal site configuration — Custom Upstream.
 *
 * This settings.php ships to all child sites via the Custom Upstream.
 * It handles:
 *  - Pantheon environment detection
 *  - Config split activation (dev/stage/live)
 *  - Headless site opt-in
 *  - Local development overrides
 */

/**
 * Load services definition file.
 */
$settings['container_yamls'][] = __DIR__ . '/services.yml';

/**
 * Include the Pantheon-specific settings file.
 *
 * n.b. The settings.pantheon.php file makes some changes that affect
 * all environments that this site runs on. Always check to see if
 * the Pantheon-specific changes are applicable to your use case.
 */
include __DIR__ . "/settings.pantheon.php";

/**
 * Skipping permissions hardening speeds up scaffolding during deploy.
 */
$settings['skip_permissions_hardening'] = TRUE;

/**
 * Configuration sync directory.
 *
 * Relative to the Drupal root (web/). Maps to /code/config/sync on Pantheon.
 */
$settings['config_sync_directory'] = '../config/sync';

/**
 * Config Split — environment-based activation.
 *
 * Activates the appropriate config split based on the Pantheon environment.
 * Each split can contain environment-specific module settings, permissions,
 * or feature flags.
 *
 * Create these splits via Drush or the Config Split UI:
 *   - config_split.config_split.dev
 *   - config_split.config_split.stage
 *   - config_split.config_split.live
 */
if (defined('PANTHEON_ENVIRONMENT')) {
  switch (PANTHEON_ENVIRONMENT) {
    case 'live':
      $config['config_split.config_split.dev']['status'] = FALSE;
      $config['config_split.config_split.stage']['status'] = FALSE;
      $config['config_split.config_split.live']['status'] = TRUE;
      break;

    case 'test':
      $config['config_split.config_split.dev']['status'] = FALSE;
      $config['config_split.config_split.stage']['status'] = TRUE;
      $config['config_split.config_split.live']['status'] = FALSE;
      break;

    default:
      // Dev and Multidev environments.
      $config['config_split.config_split.dev']['status'] = TRUE;
      $config['config_split.config_split.stage']['status'] = FALSE;
      $config['config_split.config_split.live']['status'] = FALSE;
      break;
  }
}

/**
 * Headless site opt-in.
 *
 * If settings.headless.php exists, this site is configured as a headless
 * (decoupled) backend. Each child site can choose to be headless by keeping
 * this file in its site-specific repo.
 *
 * Standard (non-headless) sites should remove or not include this file.
 */
$headless_settings = __DIR__ . '/settings.headless.php';
if (file_exists($headless_settings)) {
  include $headless_settings;
}

/**
 * Local development settings override.
 *
 * Keep this file out of version control (.gitignore).
 * Use it for local database credentials and debug settings.
 */
$local_settings = __DIR__ . '/settings.local.php';
if (file_exists($local_settings)) {
  include $local_settings;
}

// Automatically generated include for settings managed by ddev.
$ddev_settings = __DIR__ . '/settings.ddev.php';
if (getenv('IS_DDEV_PROJECT') == 'true' && is_readable($ddev_settings)) {
  require $ddev_settings;
}
