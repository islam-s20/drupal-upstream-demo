<?php

/**
 * @file
 * Composer scripts for the Custom Upstream.
 *
 * Based on pantheon-upstreams/drupal-composer-managed.
 */

namespace DrupalComposerManaged;

use Composer\Script\Event;

/**
 * Composer scripts for Custom Upstream management.
 */
class ComposerScripts {

  /**
   * Pre-update command callback.
   *
   * Ensures upstream-configuration dependencies are properly resolved.
   */
  public static function preUpdate(Event $event): void {
    // Intentionally left minimal for the demo.
    // In production, this would handle upstream dependency resolution.
  }

  /**
   * Add a dependency to the upstream-configuration/composer.json.
   *
   * Usage: composer upstream-require drupal/module_name
   */
  public static function upstreamRequire(Event $event): void {
    $args = $event->getArguments();
    if (empty($args)) {
      throw new \RuntimeException(
        'Usage: composer upstream-require drupal/module_name'
      );
    }

    $upstreamDir = dirname(__DIR__);
    $package = $args[0];

    $event->getIO()->write(
      sprintf('<info>Adding %s to upstream-configuration...</info>', $package)
    );

    // Run composer require in the upstream-configuration directory.
    $cmd = sprintf(
      'cd %s && composer require %s --no-update',
      escapeshellarg($upstreamDir),
      escapeshellarg($package)
    );

    passthru($cmd, $exitCode);
    if ($exitCode !== 0) {
      throw new \RuntimeException(
        sprintf('Failed to add %s to upstream configuration.', $package)
      );
    }

    $event->getIO()->write('<info>Done. Run "composer update" to install.</info>');
  }

}
