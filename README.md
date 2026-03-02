# Drupal 11 Multisite Demo — Pantheon Custom Upstreams

A demo project showing how to manage multiple Drupal 11 sites with a shared codebase using [Pantheon Custom Upstreams](https://docs.pantheon.io/guides/custom-upstream), including a headless site consumed by a Next.js frontend.

## What's Inside

| Directory | Description |
|-----------|-------------|
| `upstream/` | Custom Upstream repository — the shared Drupal codebase for all sites |
| `frontend/` | Next.js headless frontend consuming Drupal's JSON:API |
| `scripts/` | Terminus automation scripts for site creation and updates |
| `.github/workflows/` | CI pipelines — PHPStan, PHPCS, ESLint, TypeScript checking |
| `docs/` | Pantheon limitations reference |

## Architecture

```
Pantheon Core (drupal-composer-managed)
  └── Custom Upstream (upstream/)
        ├── Site A: "Corporate Site"     (standard Drupal)
        ├── Site B: "Marketing Site"     (standard Drupal)
        └── Site C: "Headless API"       (decoupled) ──JSON:API──> Next.js (frontend/)
```

Each child site gets its own Git repo, database, file system, and Dev/Test/Live pipeline while sharing modules, themes, and configuration from the upstream.

## Quick Start

1. Read the [full guide](GUIDE.md)
2. Review [Pantheon limitations](docs/limitations.md)
3. Set up the Custom Upstream on Pantheon
4. Create sites using `scripts/create-site.sh`
5. For headless sites, configure the Next.js frontend

## Prerequisites

- [Terminus CLI](https://docs.pantheon.io/terminus/install) installed and authenticated
- Pantheon Enterprise Gold+ account (for Custom Upstreams)
- PHP 8.3+, Composer 2.x
- Node.js 20+ (for the headless frontend)

## Static Analysis

**PHP** (upstream): PHPStan (level 6) + PHP_CodeSniffer (Drupal standards)
**TypeScript** (frontend): ESLint with typescript-eslint + `tsc --noEmit`

Both run automatically via GitHub Actions on push/PR.
