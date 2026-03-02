# Pantheon Platform Limitations

Reference of Pantheon hosting constraints relevant to this Drupal 11 Custom Upstream project.

## Multisite

- **Pantheon does NOT support traditional Drupal multisite** (one codebase, multiple databases on one container)
- Each site gets exactly one codebase + one database
- Use [Custom Upstreams](https://docs.pantheon.io/guides/custom-upstream) to share code across sites
- Each child site has its own container, database, and file system

## Web Server

- Pantheon uses **nginx exclusively** — not Apache
- **`.htaccess` files are ignored** — nginx does not process them
- No `mod_rewrite` support
- No direct `nginx.conf` modifications
- Implement redirects via PHP in `settings.php` or use [Advanced Global CDN](https://docs.pantheon.io/guides/professional-services/advanced-global-cdn)

## File System

- Only three directories are writable: `/code`, `/files`, `/tmp`
- **256 MB** maximum file upload size
- Performance degrades at **50,000+ files** in a single directory; avoid exceeding 100,000
- Directories cannot be moved or renamed — create new, move contents, delete old
- The codebase is read-only in Test and Live environments (changes deploy via Git)

## Database

- **No stored procedures, triggers, or events** — MySQL limitation on Pantheon
- Database connections change frequently due to containerization
- Use Drupal's database abstraction layer (no direct connection strings)
- `drush sql-sync` does not work on **Live environments with multiple containers**
- `drush sql-cli` and `drush sql-query` are unsupported

## Cron

- Pantheon runs cron **once per hour** (within ~5–10 minutes after the half-hour mark)
- Maximum execution time: **180 seconds** (3 minutes)
- **Cron does NOT run on idle containers** — if no web traffic for 2+ hours, cron stops
- Workaround: Use external monitoring (Pingdom, New Relic Synthetics) to keep the site active
- For more frequent cron: Use external cron services (e.g., EasyCron)

## Environments

- Three standard environments: **Dev → Test → Live**
- Maximum **10 Multidev environments** per site (Elite plans can request more)
- Multidev environments spin down after ~60 minutes of inactivity
- Multidev requires Gold tier or above
- Branch names: max 11 characters, alphanumeric + hyphens only
- Reserved names: `master`, `settings`, `team`, `support`, `debug`, `multidev`, `files`, `tags`, `billing`

## Composer & Dependencies

- Pantheon uses **Integrated Composer** — dependencies are installed during build
- **Do NOT commit `composer.lock` to Custom Upstream repos** — causes merge conflicts with child sites
- Each child site generates its own `composer.lock` during build
- `composer.lock` should be committed in child site repos

## PHP & Runtime

- PHP 8.3 required for Drupal 11
- No Xdebug support (use New Relic for performance monitoring)
- No phpMyAdmin (security restriction)
- CSS preprocessors (LESS/Sass) must be pre-compiled before deployment

## Headless / Decoupled

- Node.js cannot run server-side on Pantheon's CMS hosting
- Headless frontends (Next.js) must be hosted separately:
  - Vercel, Netlify, or other static/SSR hosting
  - Pantheon Front-End Sites (if available on your plan)
- CORS must be configured at the **Drupal application level** (`services.yml`), not at the server level
- JSON:API is included in Drupal core and requires no additional modules for basic use

## Networking

- Pantheon does not provide static outbound IP addresses by default
- No direct SSH access to containers (use Terminus for remote commands)
- SFTP access available for Dev environments only

## Sources

- [Platform Considerations](https://docs.pantheon.io/guides/platform-considerations)
- [Known Limitations](https://docs.pantheon.io/guides/platform-considerations/platform-known-limitations)
- [Drupal Cron](https://docs.pantheon.io/drupal-cron)
- [Multidev Guide](https://docs.pantheon.io/guides/multidev)
- [Drush Known Limitations](https://docs.pantheon.io/guides/drush/drush-known-limitations)
- [Custom Upstreams](https://docs.pantheon.io/guides/custom-upstream)
