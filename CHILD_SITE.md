# Child Site Development Guide

## How Child Sites Relate to the Upstream

```
drupal-demo/upstream/  ──push──►  GitHub: YOUR-ORG/drupal-custom-upstream
                                              │
                                   Registered on Pantheon as Custom Upstream
                                              │
                              ┌───────────────┼───────────────┐
                              ▼               ▼               ▼
                         Child Site A    Child Site B    Child Site C
                         (Pantheon)      (Pantheon)      (Pantheon)
```

- The `upstream/` directory is pushed to its **own standalone repo** on GitHub.
- That repo is registered as a Custom Upstream on Pantheon.
- Each child site is **created by Pantheon** (not manually) — Pantheon forks the upstream into a new site with its own Git repo, database, file storage, and Dev/Test/Live environments.
- You **do not** create child site repos yourself.

---

## Creating a Child Site

### Via Terminus (CLI)

```bash
# Create the site
terminus site:create my-corporate-site "Corporate Site" $CUSTOM_UPSTREAM_ID \
  --org=$PANTHEON_ORG_ID

# Install Drupal
terminus drush my-corporate-site.dev -- site:install standard \
  --site-name="Corporate Site" --account-name=admin --yes

# Enable shared modules
terminus drush my-corporate-site.dev -- en \
  admin_toolbar admin_toolbar_tools \
  pathauto metatag redirect config_split \
  demo_shared --yes

terminus drush my-corporate-site.dev -- cache:rebuild
```

### Via Dashboard

1. Pantheon Dashboard → **Sites** → **Create New Site**
2. Select your Custom Upstream
3. Enter the site name → **Create Site**
4. Install Drupal via the web installer or Terminus

---

## Working on a Child Site's Code

Each child site has its own Git repo managed by Pantheon. Clone it and work on it like any project.

```bash
# 1. Get the repo URL
terminus connection:info my-corporate-site.dev --field=git_url

# 2. Clone it
git clone <pantheon-git-url> my-corporate-site
cd my-corporate-site

# 3. Set connection mode to Git (required for pushing code)
terminus connection:set my-corporate-site.dev git

# 4. Make changes, commit, push — deploys to Pantheon Dev
git push origin master
```

---

## Child Site Directory Structure

```
my-corporate-site/
├── web/
│   ├── modules/
│   │   └── custom/
│   │       └── corporate_tweaks/          ← Site-specific backend logic
│   │
│   └── themes/
│       └── custom/
│           ├── demo_theme/                ← From upstream (DON'T modify)
│           └── corporate_theme/           ← YOUR frontend code
│               ├── corporate_theme.info.yml
│               ├── corporate_theme.libraries.yml
│               ├── css/
│               │   └── style.css
│               ├── js/
│               │   └── main.js
│               ├── images/
│               └── templates/
│                   ├── layout/
│                   │   └── page.html.twig
│                   ├── node/
│                   │   ├── node--article--full.html.twig
│                   │   └── node--article--teaser.html.twig
│                   ├── field/
│                   ├── views/
│                   └── misc/
│                       └── html.html.twig
│
├── upstream-configuration/                ← From upstream (DON'T modify)
├── composer.json                          ← Can add site-specific dependencies
└── composer.lock                          ← Site-specific
```

---

## Custom Theming (Drupal as CMS + Custom Frontend)

All HTML, CSS, and JS for a traditional (non-headless) child site lives in a **Twig theme**. Drupal handles content management; the theme handles all visual output.

### 1. Create the Theme

**`corporate_theme.info.yml`**:

```yaml
name: 'Corporate Theme'
type: theme
description: 'Custom theme for the Corporate site.'
core_version_requirement: ^11
base theme: demo_theme

libraries:
  - corporate_theme/global-styling

regions:
  header: Header
  primary_menu: 'Primary menu'
  content: Content
  sidebar_first: 'First sidebar'
  footer: Footer
```

**`corporate_theme.libraries.yml`**:

```yaml
global-styling:
  version: 1.x
  css:
    theme:
      css/style.css: {}
  js:
    js/main.js: {}
  dependencies:
    - core/drupal
```

### 2. Write Twig Templates (Your HTML)

Twig is Drupal's templating engine. You write all HTML in `.html.twig` files with Twig variables for dynamic content.

**`templates/layout/page.html.twig`** — main page shell:

```twig
<div class="site-wrapper">
  <header class="site-header">
    <nav class="nav">
      <a href="/" class="logo">{{ site_name }}</a>
      {{ page.primary_menu }}
    </nav>
  </header>

  <main class="site-content">
    {{ page.content }}
  </main>

  <footer class="site-footer">
    <p>&copy; {{ "now"|date("Y") }} {{ site_name }}</p>
  </footer>
</div>
```

**`templates/node/node--article--full.html.twig`** — article detail page:

```twig
<article class="article">
  <h1 class="article__title">{{ label }}</h1>
  <time class="article__date">{{ date }}</time>

  {% if content.field_hero_image %}
    <figure class="article__hero">
      {{ content.field_hero_image }}
    </figure>
  {% endif %}

  <div class="article__body">
    {{ content.body }}
  </div>

  {% if content.field_tags %}
    <div class="article__tags">
      {{ content.field_tags }}
    </div>
  {% endif %}
</article>
```

### 3. Add JavaScript

**`js/main.js`**:

```js
(function (Drupal) {
  'use strict';
  Drupal.behaviors.corporateTheme = {
    attach: function (context, settings) {
      // Site-specific JS logic
    }
  };
})(Drupal);
```

### 4. Enable the Theme

```bash
terminus drush my-corporate-site.dev -- theme:enable corporate_theme
terminus drush my-corporate-site.dev -- config:set system.theme default corporate_theme -y
terminus drush my-corporate-site.dev -- cache:rebuild
```

---

## Adding Site-Specific Modules

```bash
cd my-corporate-site

# Add a contrib module only this site needs
composer require drupal/webform
git add composer.json composer.lock
git commit -m "feat: add webform module"
git push origin master

# Enable it
terminus drush my-corporate-site.dev -- en webform -y
```

---

## Local Development with DDEV

```bash
# Simulate a child site locally by copying the upstream
mkdir -p sites
cp -R upstream sites/corporate
cd sites/corporate

# Edit .ddev/config.yaml — change: name: drupal-corporate
ddev start
ddev composer install
ddev drush site:install standard \
  --site-name="Corporate Site" --account-name=admin --account-pass=admin --yes

# Enable and set your theme
ddev drush theme:enable corporate_theme -y
ddev drush config:set system.theme default corporate_theme -y

# Disable CSS/JS aggregation for development
ddev drush config:set system.performance css.preprocess 0 -y
ddev drush config:set system.performance js.preprocess 0 -y
ddev drush cache:rebuild
```

Your local site runs at: **https://drupal-corporate.ddev.site**

> **Note**: Twig template changes require `ddev drush cache:rebuild`. CSS/JS changes show immediately when aggregation is off.

---

## Pulling Upstream Updates

When the upstream repo is updated, child sites can pull those changes:

```bash
# Per site
terminus upstream:updates:apply my-corporate-site.dev --updatedb --yes

# Force refresh if updates aren't showing (can take up to 1 hour)
terminus site:upstream:clear-cache my-corporate-site
```

Updates are **not automatic** — they must be applied per site.

---

## Conflict Risk Guide

| What you do in the child site | Conflict risk on upstream update |
|-------------------------------|----------------------------------|
| Add themes in `web/themes/custom/` | None |
| Add modules in `web/modules/custom/` | None |
| Add dependencies via `composer.json` | Low–Medium |
| Use `config_split` for config differences | None |
| Modify `upstream-configuration/*` | Guaranteed conflicts |
| Modify `web/sites/default/settings.php` | Conflicts on every update |

**Golden rule: add, don't modify.** Keep site-specific code in directories the upstream doesn't touch.

---

## What Each Layer Is Responsible For

| Concern | Where | Who manages it |
|---------|-------|---------------|
| Drupal core, shared modules | Upstream repo | Upstream maintainer |
| Content types, fields, taxonomies | Drupal admin UI | Site editors/admins |
| Content (articles, pages, media) | Drupal admin UI | Site editors |
| HTML structure | `templates/*.html.twig` | Site developer |
| CSS/styling | `css/` | Site developer |
| JS/interactivity | `js/` | Site developer |
| URL patterns | Pathauto (from upstream) | Configured per site |
| SEO meta | Metatag (from upstream) | Configured per site |
| Site-specific modules | `composer.json` + `web/modules/custom/` | Site developer |
