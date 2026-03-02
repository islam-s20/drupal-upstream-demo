# Pantheon Custom Upstream — Drupal 11 Multisite Guide

## Table of Contents

1. [Architecture Overview](#1-architecture-overview)
2. [Prerequisites](#2-prerequisites)
3. [Local Development Setup (DDEV)](#3-local-development-setup-ddev)
4. [Setting Up the Custom Upstream on Pantheon](#4-setting-up-the-custom-upstream-on-pantheon)
5. [Creating a New Site](#5-creating-a-new-site)
6. [Setting Up a Headless Site with Next.js](#6-setting-up-a-headless-site-with-nextjs)
7. [Applying Upstream Updates](#7-applying-upstream-updates)
8. [Configuration Management with config_split](#8-configuration-management-with-config_split)
9. [Admin and Role Management Across Sites](#9-admin-and-role-management-across-sites)
10. [Domain Configuration](#10-domain-configuration)
11. [CI/CD with GitHub Actions](#11-cicd-with-github-actions)
12. [Pantheon Limitations](#12-pantheon-limitations)
13. [Troubleshooting](#13-troubleshooting)

---

## 1. Architecture Overview

### Why NOT Traditional Drupal Multisite?

Pantheon **does not support traditional Drupal multisite**. More importantly, traditional multisite has inherent risks:

- **Single point of failure**: One site's traffic spike impacts all sites
- **Security risk**: A compromise on one site exposes all sites
- **Update paralysis**: Core/module updates must work across ALL sites simultaneously
- **Snowflake problem**: Site-specific customizations make shared code fragile

### Custom Upstreams: The Better Alternative

Pantheon Custom Upstreams provide the same benefits (shared codebase, synced versions) without the downsides:

```
Pantheon Core Upstream (drupal-composer-managed)
  │
  └── Your Custom Upstream (GitHub/GitLab/Bitbucket)
        │   Contains: shared modules, themes, config, settings.php
        │
        ├── Child Site A: "Corporate Site"
        │   Own repo, DB, container, Dev/Test/Live pipeline
        │
        ├── Child Site B: "Marketing Site"
        │   Own repo, DB, container, Dev/Test/Live pipeline
        │
        └── Child Site C: "Headless API"
            Own repo, DB, container, Dev/Test/Live pipeline
            └── JSON:API ──> Next.js Frontend
```

**Key properties of each child site:**

| Property | Shared via Upstream | Site-specific |
|----------|-------------------|---------------|
| Drupal core | Yes | No |
| Contrib modules | Yes | Can add more |
| Custom modules | Yes (upstream/) | Can add own |
| Theme | Yes (base) | Can override |
| Database | No | Own DB |
| Files | No | Own files |
| Admin users | No | Own admins |
| Config | Base config shared | Overrides via config_split |
| Deployment | Shared upstream updates | Own Dev/Test/Live |

### Dependency Flow

```
upstream-configuration/composer.json    ← Shared modules for ALL sites
        ↓
Root composer.json                      ← Project scaffolding (Drupal core, Drush)
        ↓
Child site composer.json                ← Can add site-specific modules
```

---

## 2. Prerequisites

### Required Software

| Tool | Version | Install |
|------|---------|---------|
| Terminus CLI | 4.x | `brew install terminus` (macOS) |
| PHP | 8.3+ | `brew install php@8.3` |
| Composer | 2.x | `brew install composer` |
| Git | 2.x+ | `brew install git` |
| Node.js | 20+ | `brew install node` (for headless frontend) |

### Required Accounts

- **Pantheon account**: Enterprise Gold+ (for Custom Upstreams)
- **Git hosting**: GitHub, GitLab, or Bitbucket (for the upstream repo)

### Terminus Authentication

```bash
# Generate a Machine Token at:
# https://dashboard.pantheon.io/machine-token/create

terminus auth:login --machine-token=YOUR_TOKEN
```

---

## 3. Local Development Setup (DDEV)

DDEV provides a Docker-based local development environment that matches Pantheon's infrastructure. This ensures what works locally works on Pantheon.

### Pantheon Compatibility

DDEV is configured to match Pantheon's stack exactly:

| Setting | DDEV (Local) | Pantheon (Production) |
|---------|-------------|----------------------|
| PHP | 8.3 | 8.3 |
| Database | MariaDB 10.6 | MariaDB 10.6 |
| Web server | nginx | nginx |
| Composer | 2.x (Integrated) | 2.x (Integrated Composer) |
| Drush | 13.x | 13.x |

DDEV also has built-in Pantheon integration — you can pull databases and files from any Pantheon site with `ddev pull pantheon`.

### Initial Setup

```bash
# 1. Navigate to the upstream directory
cd upstream

# 2. Configure DDEV (already done if you cloned this repo)
ddev config --project-type=drupal --docroot=web \
  --php-version=8.3 --project-name=drupal-upstream-demo \
  --database=mariadb:10.6

# 3. Start DDEV
ddev start

# 4. Install Composer dependencies
ddev composer install

# 5. Install Drupal
ddev drush site:install standard \
  --site-name="Drupal Upstream Demo" \
  --account-name=admin \
  --account-pass=admin \
  --yes

# 6. Enable shared modules
ddev drush en \
  admin_toolbar admin_toolbar_tools \
  pathauto metatag redirect config_split \
  jsonapi jsonapi_extras \
  simple_oauth consumers \
  pantheon_advanced_page_cache \
  --yes

# 7. (Optional) Create sample content
ddev composer require drupal/devel --dev
ddev drush en devel_generate --yes
ddev drush devel-generate:content 5 --bundles=article --yes

# 8. Clear caches
ddev drush cache:rebuild
```

Your Headless API site is now running at: **https://drupal-upstream-demo.ddev.site**

### Setting Up Additional Sites Locally

To demonstrate the Custom Upstreams pattern, you can run multiple Drupal sites simultaneously. Each site is a separate DDEV project with its own database — just like on Pantheon.

#### Corporate Site (Standard Drupal)

```bash
# 1. Create a child site by copying the upstream (simulates Pantheon fork)
mkdir -p sites
cp -R upstream sites/corporate

# 2. Reconfigure DDEV for the new site
cd sites/corporate
# Edit .ddev/config.yaml — change the project name:
#   name: drupal-corporate

# 3. Remove headless config (Corporate is a standard Drupal site)
rm -f web/sites/default/settings.headless.php
rm -f web/sites/default/services.local.yml

# 4. Start and install
ddev start
ddev drush site:install standard \
  --site-name="Corporate Site" \
  --account-name=admin \
  --account-pass=admin \
  --yes

# 5. Enable shared modules (excluding headless-only modules)
ddev drush en \
  admin_toolbar admin_toolbar_tools \
  pathauto metatag redirect config_split \
  demo_shared \
  --yes

# 6. Create sample content
ddev drush cache:rebuild
```

Corporate site runs at: **https://drupal-corporate.ddev.site**

#### Managing Multiple Sites

```bash
# List all running DDEV sites
ddev list

# Work with a specific site — cd into its directory first
cd upstream            # Headless API site
cd sites/corporate     # Corporate site

# Or use the project flag
ddev drush --project=drupal-upstream-demo status
ddev drush --project=drupal-corporate status

# Stop/start all sites
ddev poweroff          # Stop all DDEV projects
ddev start             # Start the project in your current directory
```

#### Local Site URLs

| Site | URL | Admin URL | Type |
|------|-----|-----------|------|
| Headless API | https://drupal-upstream-demo.ddev.site | https://drupal-upstream-demo.ddev.site/admin | Decoupled (→ Next.js) |
| Corporate | https://drupal-corporate.ddev.site | https://drupal-corporate.ddev.site/admin | Standard Drupal |
| Next.js Frontend | http://localhost:3000 | — | Consumes Headless API |

Login to any site: `ddev drush uli` (run from the site's directory)

### Enable CORS for Local Frontend Development

Create `web/sites/default/services.local.yml` (gitignored):

```yaml
parameters:
  cors.config:
    enabled: true
    allowedHeaders:
      - Content-Type
      - Access-Control-Allow-Headers
      - Authorization
      - X-CSRF-Token
    allowedMethods: [GET, POST, PATCH, DELETE, OPTIONS]
    allowedOrigins:
      - http://localhost:3000
      - https://drupal-upstream-demo.ddev.site
    exposedHeaders: false
    maxAge: 1000
    supportsCredentials: true
```

Then rebuild the cache: `ddev drush cache:rebuild`

### Running the Next.js Frontend Locally

```bash
# 1. Configure environment variables
cd frontend
cp .env.example .env.local

# 2. Edit .env.local — set the DDEV URL:
#    NEXT_PUBLIC_DRUPAL_BASE_URL=https://drupal-upstream-demo.ddev.site
#    NEXT_IMAGE_DOMAIN=drupal-upstream-demo.ddev.site

# 3. Install dependencies and start
ni        # auto-detects package manager (npm/yarn/pnpm)
nr dev    # runs "dev" script
```

> **Note**: This project uses [ni](https://github.com/antfu-collective/ni) for package management. If you don't have it installed, `npm install` and `npm run dev` work too.

Visit **http://localhost:3000** — you should see articles from the local Drupal.

### Pulling Data from Pantheon (Existing Sites)

If you have an existing site on Pantheon, DDEV can pull its database and files:

```bash
# 1. Add your Pantheon Machine Token to DDEV global config
# Edit ~/.ddev/global_config.yaml:
#   web_environment:
#     - TERMINUS_MACHINE_TOKEN=your_token

# 2. Configure the Pantheon provider in your project
# Edit .ddev/providers/pantheon.yaml:
#   environment_variables:
#     project: your-site-name
#     environment: dev

# 3. Pull database and files
ddev pull pantheon

# 4. Or just the database (faster)
ddev pull pantheon --skip-files
```

### Common DDEV Commands

```bash
ddev start              # Start containers
ddev stop               # Stop containers
ddev restart            # Restart (needed after config changes)
ddev drush <command>    # Run Drush commands
ddev composer <command> # Run Composer commands
ddev ssh                # SSH into the web container
ddev launch             # Open site in browser
ddev describe           # Show project URLs and info
ddev pull pantheon      # Pull DB/files from Pantheon
```

---

## 4. Setting Up the Custom Upstream on Pantheon

### Step 1: Push the Upstream Repository

Push the `upstream/` directory to your Git hosting provider:

```bash
cd upstream
git init
git add .
git commit -m "feat: initial Custom Upstream with shared modules"
git remote add origin https://github.com/YOUR-ORG/drupal-custom-upstream.git
git push -u origin main
```

### Step 2: Register the Upstream on Pantheon

1. Go to **Pantheon Dashboard** → your Workspace
2. Navigate to **Settings** → **Upstreams**
3. Click **Add Custom Upstream**
4. Enter the repository URL
5. For private repos, provide a GitHub Personal Access Token
   - Token needs `repo` scope
   - Use alphanumeric tokens only (no special characters)
6. Set **Default Connection Mode** to **Git** (recommended)
7. Click **Create**

Pantheon will test the connection. If successful, the upstream appears in the list.

### Step 3: Verify

```bash
# List your upstreams
terminus upstream:list --org=YOUR_ORG_ID

# Note the upstream ID — you'll need it for site creation
```

---

## 5. Creating a New Site

### Option A: Dashboard (Manual)

1. Go to **Pantheon Dashboard** → **Sites** → **Create New Site**
2. Select your Custom Upstream
3. Enter the site name
4. Choose a geographic region
5. Click **Create Site**
6. Once provisioned, install Drupal:
   - Visit the site URL and complete the web installer, OR
   - Use Terminus: `terminus drush <site>.dev -- site:install`

### Option B: Terminus (CLI)

```bash
# Set environment variables
export PANTHEON_ORG_ID="your-org-uuid"
export CUSTOM_UPSTREAM_ID="your-upstream-uuid"

# Create the site
terminus site:create my-new-site "My New Site" $CUSTOM_UPSTREAM_ID \
  --org=$PANTHEON_ORG_ID

# Install Drupal
terminus drush my-new-site.dev -- site:install standard \
  --site-name="My New Site" \
  --account-name=admin \
  --yes

# Enable shared modules
terminus drush my-new-site.dev -- en \
  admin_toolbar admin_toolbar_tools \
  pathauto metatag redirect config_split \
  jsonapi jsonapi_extras \
  pantheon_advanced_page_cache \
  demo_shared \
  --yes

# Clear cache
terminus drush my-new-site.dev -- cache:rebuild
```

### Option C: Automated Script

```bash
# Standard site
./scripts/create-site.sh my-corporate-site "Corporate Site"

# Headless site
./scripts/create-site.sh my-headless-api "Headless API" headless
```

### Post-Creation Checklist

- [ ] Change the default admin password
- [ ] Configure the site name and slogan
- [ ] Set up URL aliases (Pathauto patterns)
- [ ] Configure metatags
- [ ] Set up config splits for the environment
- [ ] Export initial configuration: `terminus drush <site>.dev -- config:export`
- [ ] Assign custom domains (see [Section 9](#9-domain-configuration))

---

## 6. Setting Up a Headless Site with Next.js

### Backend Setup (Drupal)

#### 1. Create the site with headless flag

```bash
./scripts/create-site.sh headless-api "Headless API" headless
```

This enables: `jsonapi`, `jsonapi_extras`, `simple_oauth`, `consumers`.

#### 2. Create an OAuth Consumer

1. Visit `/admin/config/services/consumer` on your Drupal site
2. Click **Add Consumer**
3. Fill in:
   - **Label**: `Next.js Frontend`
   - **Client ID**: (auto-generated — copy this)
   - **New Secret**: (set a secret — copy this)
   - **Is Confidential**: Yes
   - **Scopes/Roles**: Assign appropriate role (e.g., Content Editor)
4. Save

#### 3. Configure CORS

Edit `web/sites/default/services.yml` on your Drupal site (via SFTP or Git):

```yaml
parameters:
  cors.config:
    enabled: true
    allowedHeaders:
      - Content-Type
      - Authorization
      - X-CSRF-Token
      - Access-Control-Allow-Headers
    allowedMethods:
      - GET
      - POST
      - PATCH
      - DELETE
      - OPTIONS
    allowedOrigins:
      - 'https://your-nextjs-domain.vercel.app'
      - 'http://localhost:3000'
    exposedHeaders: false
    maxAge: 1000
    supportsCredentials: true
```

#### 4. Verify the JSON:API endpoint

```bash
curl https://dev-headless-api.pantheonsite.io/jsonapi/node/article | python3 -m json.tool
```

### Frontend Setup (Next.js)

#### 1. Configure environment variables

```bash
cd frontend
cp .env.example .env.local
```

Edit `.env.local`:

```
NEXT_PUBLIC_DRUPAL_BASE_URL=https://dev-headless-api.pantheonsite.io
NEXT_IMAGE_DOMAIN=dev-headless-api.pantheonsite.io
DRUPAL_CLIENT_ID=<client-id-from-step-2>
DRUPAL_CLIENT_SECRET=<secret-from-step-2>
DRUPAL_REVALIDATE_SECRET=<random-string>
```

#### 2. Install and run

```bash
npm install
npm run dev
```

Visit `http://localhost:3000` — you should see articles from Drupal.

#### 3. Deploy the frontend

Deploy to Vercel, Netlify, or any Node.js hosting:

```bash
# Vercel example
npx vercel --prod
```

Set the same environment variables in your hosting provider's dashboard.

### How Data Flows

```
Browser ──> Next.js (SSR/ISR) ──> Drupal JSON:API ──> Database
                                        ↓
                              Cache (pantheon_advanced_page_cache)
```

- **Server-side rendering**: Articles are fetched at build/request time
- **Incremental Static Regeneration**: Pages revalidate on a schedule
- **On-demand revalidation**: Drupal can trigger Next.js to rebuild specific pages via the `/api/revalidate` endpoint
- **Draft mode**: Content editors can preview unpublished content via `/api/draft`

---

## 7. Applying Upstream Updates

### How Updates Flow

1. Push changes to the Custom Upstream repo (main branch)
2. Within **~1 hour**, updates appear in each child site's Dashboard
3. Each site can apply updates independently

### Updating the Upstream

```bash
cd upstream

# Create a feature branch
git checkout -b feat/add-webform-module

# Add a module to the shared upstream
# Edit upstream-configuration/composer.json to add the dependency
# Bump the version number

git add .
git commit -m "feat: add webform module to upstream"

# Test on a canary site first
git push origin feat/add-webform-module
# Create a Multidev on a test site, verify everything works

# Merge to main when ready
git checkout main
git merge feat/add-webform-module
git push origin main
```

### Applying Updates to Child Sites

**Dashboard (per site):**
Navigate to **Code** tab → click **Apply Updates**

**Terminus (per site):**
```bash
terminus upstream:updates:apply my-site.dev --updatedb --yes
```

**Batch (all sites):**
```bash
./scripts/apply-updates.sh              # Interactive
./scripts/apply-updates.sh --auto-resolve  # Auto-resolve conflicts
./scripts/apply-updates.sh --dry-run       # Check without applying
```

### Handling Conflicts

If a child site has modified files that the upstream also changed:

```bash
# Auto-resolve favoring upstream (overwrites site-specific changes)
terminus upstream:updates:apply my-site.dev --accept-upstream

# Or resolve manually
cd my-site-local-clone
git pull upstream main
# Fix conflicts, commit, push
```

---

## 8. Configuration Management with config_split

### Environment-Based Splits

The `settings.php` in the upstream automatically activates config splits based on the Pantheon environment:

| Environment | Active Split |
|-------------|-------------|
| Dev / Multidev | `dev` |
| Test | `stage` |
| Live | `live` |

### Headless Split

Sites with `settings.headless.php` present also activate the `headless` config split, which can contain:
- JSON:API resource exposure settings
- OAuth consumer configuration
- Build hook settings
- CORS-related module config

### Creating a Config Split

```bash
# Via Drush
terminus drush my-site.dev -- config-split:create dev \
  --label="Development" \
  --folder="../config/splits/dev"

terminus drush my-site.dev -- config-split:create stage \
  --label="Staging" \
  --folder="../config/splits/stage"

terminus drush my-site.dev -- config-split:create live \
  --label="Production" \
  --folder="../config/splits/live"
```

### Workflow

1. Configure the split in Drupal admin (`/admin/config/development/configuration/config-split`)
2. Assign modules or config to each split
3. Export config: `drush config:export`
4. Commit the config changes
5. The appropriate split activates automatically per environment

---

## 9. Admin and Role Management Across Sites

### Pantheon Access Levels

Pantheon has two layers of access control:

#### Workspace-Level Roles

| Role | Create Sites | Dev Access | Test/Live Deploy | Delete Sites |
|------|-------------|------------|-----------------|-------------|
| Administrator | Yes | Yes | Yes | Yes |
| Team Member | Yes | Yes | Yes (not Live) | No |
| Developer | Yes | Yes (Dev only) | No | No |
| Contributor | Yes | Limited | No | No |

#### Site-Level Roles

| Role | Dev | Test | Live | Domains |
|------|-----|------|------|---------|
| Owner/Org Admin | Full | Full | Full | Manage |
| Team Member | Full | Deploy | Deploy | Manage |
| Developer | Full | No | No | No |

### Strategy for Multi-Site Admin

**Centralized team (maintains the upstream):**
- Add to the Workspace as Team Members or Administrators
- They can access ALL sites and manage upstream updates

**Site-specific admins:**
- Add to individual sites as Team Members
- They can only access their assigned site
- Cannot modify the upstream or other sites

**Using Supporting Workspaces:**
1. Create a Professional Workspace for a team
2. Add it as a "Supporting Workspace" to specific sites
3. All members of that workspace get access to those sites

### Drupal Admin Users

Each child site has its own Drupal admin users — they are NOT shared:

```bash
# Create an admin on a specific site
terminus drush my-site.dev -- user:create editor \
  --mail="editor@example.com" \
  --password="secure-password"

terminus drush my-site.dev -- user:role:add editor content_editor
```

---

## 10. Domain Configuration

### Default Domains

Every Pantheon site gets a platform domain: `dev-<site-name>.pantheonsite.io`

### Custom Domains

1. Register your domain with a registrar
2. Add it in Pantheon Dashboard → **Domains/HTTPS**
3. Configure DNS:
   - **A record**: Point to Pantheon's load balancer IP
   - **CNAME**: For subdomains, point to `<env>-<site-name>.pantheonsite.io`
4. Pantheon provides free automated HTTPS (Let's Encrypt)

### Multi-Site Domain Strategy

| Site | Domain | Type |
|------|--------|------|
| Corporate Site | `www.example.com` | Standard Drupal |
| Marketing Site | `marketing.example.com` | Standard Drupal |
| Headless API | `api.example.com` | Decoupled backend |
| Frontend | `blog.example.com` | Next.js (hosted externally) |

Each site's domain is managed independently in its own Pantheon Dashboard.

### Redirects

Since Pantheon uses nginx (no `.htaccess`), implement redirects in PHP:

```php
// In settings.php (child site level)
if (isset($_SERVER['PANTHEON_ENVIRONMENT']) &&
    php_sapi_name() !== 'cli') {
  // Redirect HTTP to HTTPS
  if (!isset($_SERVER['HTTP_X_SSL']) || $_SERVER['HTTP_X_SSL'] !== 'ON') {
    header('HTTP/1.0 301 Moved Permanently');
    header('Location: https://' . $_SERVER['HTTP_HOST'] . $_SERVER['REQUEST_URI']);
    exit();
  }
}
```

---

## 11. CI/CD with GitHub Actions

This project includes two GitHub Actions workflows for static analysis.

### PHP Analysis (`php-analysis.yml`)

Runs on changes to `upstream/`:

- **PHPStan** (level 6): Static type analysis with Drupal-aware rules via `mglaman/phpstan-drupal`
- **PHP_CodeSniffer**: Enforces Drupal coding standards (`Drupal` + `DrupalPractice`)

### Frontend Analysis (`frontend-analysis.yml`)

Runs on changes to `frontend/`:

- **ESLint**: TypeScript-aware linting via `typescript-eslint` and Next.js config
- **TypeScript**: Full type checking with `tsc --noEmit`
- **Build**: Verifies the Next.js app compiles successfully

### Running Locally

```bash
# PHP (from upstream/)
composer install
vendor/bin/phpstan analyse --configuration=phpstan.neon
vendor/bin/phpcs --standard=phpcs.xml.dist

# Frontend (from frontend/)
npm install
npx eslint .
npx tsc --noEmit
```

---

## 12. Pantheon Limitations

See [docs/limitations.md](docs/limitations.md) for the full reference. Key items:

- **No traditional multisite** — use Custom Upstreams instead
- **nginx only** — no `.htaccess` support
- **No `composer.lock` in upstream** — causes merge conflicts
- **Cron runs hourly** with 180s timeout, doesn't run on idle containers
- **256MB file upload limit**
- **No Node.js server-side** — headless frontends must be hosted elsewhere
- **Max 10 Multidev environments** per site

---

## 13. Troubleshooting

### "Upstream updates not showing"

- Updates take up to 1 hour to propagate after pushing to the upstream repo
- Force refresh: `terminus site:upstream:clear-cache <site>`
- Verify the upstream is connected: `terminus site:info <site> --field=upstream`

### "Merge conflicts when applying updates"

- Use `--accept-upstream` to auto-resolve favoring the upstream
- Or clone the site locally, resolve conflicts manually, and push

### "JSON:API returns 403"

- Check that CORS is enabled in `services.yml`
- Verify the OAuth consumer has appropriate scopes/roles
- Check Drupal permissions for anonymous/authenticated users on JSON:API resources

### "Next.js can't connect to Drupal"

- Verify `NEXT_PUBLIC_DRUPAL_BASE_URL` is correct and accessible
- Check that the Drupal site is not in maintenance mode
- Test the endpoint directly: `curl <drupal-url>/jsonapi`
- For draft mode: verify OAuth client ID/secret are correct

### "Next.js images not loading locally"

- DDEV domains (e.g., `drupal-upstream-demo.ddev.site`) resolve to `127.0.0.1` (private IP)
- Next.js blocks `next/image` optimization for private IPs by default
- The `next.config.ts` already includes `dangerouslyAllowLocalIP: isDev` which fixes this in development
- If images still don't load, restart the dev server: kill it and run `nr dev` again
- Verify the `NEXT_IMAGE_DOMAIN` in `.env.local` matches your DDEV hostname

### "Composer.lock conflicts"

- **Never commit `composer.lock` to the upstream repo**
- Add it to `.gitignore` in the upstream
- Each child site manages its own lock file
