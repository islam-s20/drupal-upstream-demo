# Project Summary

Drupal 11 multisite demo using **Pantheon Custom Upstreams** — a shared codebase where each child site gets its own repo, database, and Dev/Test/Live pipeline.

## Structure

```
drupal-demo/
├── upstream/                 # Shared Drupal codebase (Custom Upstream repo)
├── sites/corporate/          # Child site: SBF Corporate (forked from upstream)
├── frontend/                 # Next.js headless frontend (consumes Headless API)
├── scripts/                  # Terminus automation (create-site, apply-updates)
├── .github/workflows/        # CI: PHPStan + PHPCS, ESLint + tsc
├── GUIDE.md                  # Full operations guide (13 sections)
├── CHILD_SITE.md             # Child site development guide
└── docs/limitations.md       # Pantheon constraints reference
```

## Running Locally

| Site | URL | Type |
|------|-----|------|
| Headless API | https://drupal-upstream-demo.ddev.site | Decoupled Drupal → Next.js |
| SBF Corporate | https://drupal-corporate.ddev.site | Standard Drupal (SBF-branded) |
| Next.js Frontend | http://localhost:3000 | Consumes Headless API |

Login: `ddev drush uli` from the site's directory.

## Key Documents

### README.md — Project Overview

Intro to the project. Custom Upstreams let child sites share modules/themes from one upstream while maintaining independent repos, databases, and deployments. CI runs PHPStan + PHPCS on PHP, ESLint + tsc on TypeScript. Requires Terminus CLI and Pantheon Enterprise Gold+.

### GUIDE.md — Operations Guide

| Section | Covers |
|---------|--------|
| Architecture | Custom Upstreams vs traditional multisite — isolation, security, independent deploys |
| Prerequisites | Terminus, PHP 8.3+, Composer 2, Node 20+ |
| Local Dev | DDEV matching Pantheon stack (PHP 8.3, MariaDB 10.6, nginx), multi-site setup, CORS |
| Upstream Setup | Push repo → register in Pantheon Dashboard → verify |
| Creating Sites | Dashboard, Terminus, or automated script |
| Headless + Next.js | OAuth consumer, CORS, env vars, draft mode, ISR |
| Upstream Updates | Push to upstream → apply per-site (one-click or batch) |
| Config Management | `config_split` for per-environment and per-site overrides |
| Admin/Roles | Workspace-level vs site-level permissions |
| Domains | Custom domains per site, HTTPS via Let's Encrypt |
| CI/CD | GitHub Actions for PHP + TypeScript static analysis |
| Limitations | nginx only, no multisite, hourly cron, 256MB uploads, no server-side Node.js |
| Troubleshooting | Updates not showing, CORS 403s, image loading, lock conflicts |

### CHILD_SITE.md — Child Site Development

How to work on individual sites forked from the upstream:

- **Create sites** via Terminus or Dashboard — Pantheon creates the fork
- **Custom theming** — Twig sub-theme with `page.html.twig` + CSS + JS
- **Site-specific modules** — `composer require` in the child site's repo
- **Local dev** — copy upstream to `sites/<name>/`, change DDEV project name, install
- **Upstream updates** — `terminus upstream:updates:apply` per site (not automatic)
- **Conflict rule** — add themes/modules = safe; modify `settings.php` or `upstream-configuration/` = conflicts
