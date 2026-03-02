# PoC: Config Split — Zero-Conflict Upstream/Site Config

Builds on the [first PoC](poc-upstream-config-flow.md) by using the **Config Split** module to eliminate merge conflicts by design. Upstream-shared and site-specific config live in separate directories and never overlap.

## How Config Split Solves the Problem

| Directory             | Owner                | Contents                                                             |
| --------------------- | -------------------- | -------------------------------------------------------------------- |
| `config/sync/`        | Upstream             | Shared config (Announcement type, shared fields, modules)            |
| `config/splits/site/` | Each downstream site | Site-specific config (Press Release type, site name overrides, etc.) |

- Upstream updates only touch `config/sync/` — they never reach `config/splits/site/`
- `drush config:import` merges both directories automatically
- No merge conflicts, no `cp -f` risk

This directly addresses the conflict scenario in [GUIDE.md § Handling Conflicts](../GUIDE.md#handling-conflicts). Without Config Split, upstream updates force a choice between `--accept-upstream` (overwrites site changes) or manual git conflict resolution. With Config Split, there's nothing to conflict — the two config sets live in separate directories by design.

## How This Maps to Pantheon

On Pantheon, upstream updates arrive via `git merge` instead of `cp -f`. The Config Split approach works the same way:

1. `config/sync/` is committed to the upstream repo — merges flow downstream automatically
2. `config/splits/site/` is committed to each child site's repo — upstream merges never touch it
3. On deploy, `drush config:import` reads both directories and applies the merged result
4. The `settings.php` environment wiring (lines 53–74) handles dev/stage/live splits separately

The "site" split is orthogonal to the environment splits described in [GUIDE.md § Configuration Management with config_split](../GUIDE.md#8-configuration-management-with-config_split) — both can be active simultaneously. The environment splits (dev/stage/live) control _which_ modules and settings are active per environment; the site split controls _which_ config belongs to the upstream vs. the individual site.

## Key Difference from First PoC

| Aspect                        | PoC 1 (rsync)           | PoC 2 (Config Split)                    |
| ----------------------------- | ----------------------- | --------------------------------------- |
| Site-specific config location | Mixed in `config/sync/` | Isolated in `config/splits/site/`       |
| Upstream sync method          | rsync + manual care     | Copy `config/sync/` only (safe)         |
| Conflict risk                 | Medium (same dir)       | None (separate dirs)                    |
| Complexity                    | Low                     | Medium (module setup)                   |
| Scalability                   | Risky with many sites   | Clean — each site manages its own split |

## Prerequisites

Both DDEV projects must be running with fresh databases:

```bash
./scripts/reset-ddev.sh
```

Or manually:

```bash
cd upstream && ddev start && ddev drush site:install -y
cd sites/corporate && ddev start && ddev drush site:install -y
```

| Project   | URL                                    |
| --------- | -------------------------------------- |
| Upstream  | https://drupal-upstream-demo.ddev.site |
| Corporate | https://drupal-corporate.ddev.site     |

Config Split module is already available via `upstream-configuration` (installed at `web/modules/contrib/config_split/`). The `settings.php` already has environment-based split wiring (lines 53–74) for Pantheon's dev/stage/live splits. Our "site" split is different — it's always active, controlled by its own YAML status flag.

---

## Step 1: Enable Config Split + create "site" split in upstream

```bash
cd upstream

# Enable the module
ddev drush en config_split -y

# Create a "site" split — always active, folder-based storage
ddev drush php:eval '
$split = \Drupal\config_split\Entity\ConfigSplitEntity::create([
  "id" => "site",
  "label" => "Site",
  "description" => "Site-specific configuration — never flows to/from upstream.",
  "weight" => 0,
  "status" => TRUE,
  "storage" => "folder",
  "folder" => "../config/splits/site",
]);
$split->save();
echo "Created split: " . $split->label() . " (" . $split->id() . ")\n";
'

# Create the split directory
mkdir -p config/splits/site

# Export config — writes config_split.config_split.site.yml to config/sync/
ddev drush config:export -y
```

After export, `config/sync/` now contains:

- `config_split.config_split.site.yml` — the split definition (status: true, folder: `../config/splits/site`)
- Updated `core.extension.yml` — includes `config_split` module

The split directory `config/splits/site/` is empty — upstream has no site-specific config.

## Step 2: Create shared config in upstream

Create the Announcement content type (same as the first PoC). This is shared config that flows to all downstream sites.

```bash
cd upstream

# Create "Announcement" content type with a body field
ddev drush php:eval '
$type = \Drupal\node\Entity\NodeType::create([
  "type" => "announcement",
  "name" => "Announcement",
  "description" => "A announcement content type shared from upstream.",
]);
$type->save();
node_add_body_field($type);
'

# Export config to config/sync/
ddev drush config:export -y
```

New files in `config/sync/`:

- `node.type.announcement.yml`
- `field.storage.node.body.yml`
- `field.field.node.announcement.body.yml`
- `core.entity_form_display.node.announcement.default.yml`
- `core.entity_view_display.node.announcement.default.yml`

## Step 3: Push shared config to corporate (first-time init)

### Fix site UUID

Drupal requires the site UUID in `system.site.yml` to match the target site:

```bash
cd sites/corporate

# Get the UUID from upstream's exported config
grep 'uuid:' ../../upstream/config/sync/system.site.yml
# e.g. uuid: 3654b6dd-6b11-4c23-b334-10ffa8dfe844

# Set corporate's UUID to match
ddev drush config:set system.site uuid <upstream-uuid> -y

# Delete conflicting entities from the fresh install
ddev drush entity:delete shortcut_set default -y
ddev drush php:eval '
$nids = \Drupal::entityQuery("node")->condition("type", "page")->accessCheck(FALSE)->execute();
if ($nids) {
  $storage = \Drupal::entityTypeManager()->getStorage("node");
  $storage->delete($storage->loadMultiple($nids));
}
'
```

> Only needed once. After the first import, subsequent imports work without UUID changes.

### Copy config, create split directory, and import

```bash
cd sites/corporate

# Copy upstream's shared config
cp -f ../../upstream/config/sync/*.yml config/sync/

# Create the site split directory (empty for now)
mkdir -p config/splits/site

# Enable config_split FIRST — needed so import understands split config
ddev drush en config_split -y

# Import config (includes Announcement type + config_split setup)
ddev drush config:import -y
```

### Verify

```bash
ddev drush php:eval '
$type = \Drupal\node\Entity\NodeType::load("announcement");
echo "Announcement: " . ($type ? $type->label() . " exists" : "NOT FOUND") . "\n";

$split = \Drupal::entityTypeManager()->getStorage("config_split")->load("site");
echo "Site split: " . ($split ? "active (folder: " . $split->get("folder") . ")" : "NOT FOUND") . "\n";
'
```

Expected output:

```
Announcement: Announcement exists
Site split: active (folder: ../config/splits/site)
```

## Step 4: Create site-specific config in corporate

Create a "Press Release" content type that only exists in the corporate site, then assign it to the site split so it never ends up in `config/sync/`.

### Create the content type

```bash
cd sites/corporate

ddev drush php:eval '
$type = \Drupal\node\Entity\NodeType::create([
  "type" => "press_release",
  "name" => "Press Release",
  "description" => "Corporate-only content type for press releases.",
]);
$type->save();
node_add_body_field($type);
'
```

### Assign Press Release configs to the site split

Tell Config Split that all Press Release-related config belongs in the site split:

```bash
ddev drush php:eval '
$split = \Drupal::entityTypeManager()->getStorage("config_split")->load("site");

$complete_list = [
  "node.type.press_release",
  "field.field.node.press_release.body",
  "core.entity_form_display.node.press_release.default",
  "core.entity_view_display.node.press_release.default",
  "core.entity_view_display.node.press_release.teaser",
];

$split->set("complete_list", $complete_list);
$split->save();

echo "Assigned " . count($complete_list) . " config items to site split\n";
'
```

> **Note:** We don't split `field.storage.node.body` — it's shared with Announcement and other content types. Only Press Release-specific configs go into the split.

### Export config

```bash
ddev drush config:export -y
```

After export, check where files landed:

```bash
# Press Release configs are in the SPLIT directory (site-specific)
ls config/splits/site/
```

Expected:

```
core.entity_form_display.node.press_release.default.yml
core.entity_view_display.node.press_release.default.yml
core.entity_view_display.node.press_release.teaser.yml
field.field.node.press_release.body.yml
node.type.press_release.yml
```

```bash
# Confirm Press Release is NOT in config/sync/ (shared)
ls config/sync/node.type.press_release.yml 2>/dev/null && echo "FAIL: found in sync" || echo "OK: not in sync"
```

This is the key insight: Press Release config lives exclusively in `config/splits/site/`. Upstream will never see it.

## Step 5: Pull upstream update without conflicts

### Add a new field in upstream

```bash
cd upstream

ddev drush php:eval '
use Drupal\field\Entity\FieldStorageConfig;
use Drupal\field\Entity\FieldConfig;

// Create field storage
FieldStorageConfig::create([
  "field_name" => "field_priority",
  "entity_type" => "node",
  "type" => "list_string",
  "settings" => [
    "allowed_values" => [
      "low" => "Low",
      "normal" => "Normal",
      "high" => "High",
      "critical" => "Critical",
    ],
  ],
])->save();

// Attach to Announcement content type
FieldConfig::create([
  "field_name" => "field_priority",
  "entity_type" => "node",
  "bundle" => "announcement",
  "label" => "Priority Level",
  "required" => TRUE,
])->save();

// Add to form display
$form_display = \Drupal::service("entity_display.repository")
  ->getFormDisplay("node", "announcement");
$form_display->setComponent("field_priority", [
  "type" => "options_select",
  "weight" => 5,
])->save();

// Add to view display
$view_display = \Drupal::service("entity_display.repository")
  ->getViewDisplay("node", "announcement");
$view_display->setComponent("field_priority", [
  "type" => "list_default",
  "weight" => 5,
])->save();
'

ddev drush config:export -y
```

### Copy only `config/sync/` to corporate (the safe part)

```bash
cd sites/corporate

# Copy ONLY the shared config directory — this is safe because
# site-specific config lives in config/splits/site/, not here
cp -f ../../upstream/config/sync/*.yml config/sync/

# Import merges shared (config/sync/) + site-specific (config/splits/site/) automatically
ddev drush config:import -y
```

Key point: `config/splits/site/` was **never touched** by the copy.

### Verify

```bash
ddev drush php:eval '
// Upstream field should be present
$field = \Drupal\field\Entity\FieldConfig::loadByName("node", "announcement", "field_priority");
if ($field) {
  echo "Priority Level: " . $field->label() . "\n";
  $values = $field->getFieldStorageDefinition()->getSetting("allowed_values");
  echo "Values: " . implode(", ", array_values($values)) . "\n";
}

// Corporate-only type should still exist
$pr = \Drupal\node\Entity\NodeType::load("press_release");
echo "Press Release: " . ($pr ? "exists" : "MISSING") . "\n";
'
```

Expected output:

```
Priority Level: Priority Level
Values: Low, Normal, High, Critical
Press Release: exists
```

Both shared and site-specific config coexist without conflict.

## Step 6: Verify isolation

### File-level proof

```bash
cd sites/corporate

echo "=== Site split directory (site-specific config) ==="
ls config/splits/site/

echo ""
echo "=== Press Release in config/sync/? (should be empty) ==="
ls config/sync/*press_release* 2>/dev/null || echo "(none — correct)"

echo ""
echo "=== Press Release in upstream? (should be empty) ==="
ls ../../upstream/config/sync/*press_release* 2>/dev/null || echo "(none — correct)"

echo ""
echo "=== Shared Announcement in config/sync/? ==="
ls config/sync/node.type.announcement.yml
```

Expected:

```
=== Site split directory (site-specific config) ===
core.entity_form_display.node.press_release.default.yml
core.entity_view_display.node.press_release.default.yml
core.entity_view_display.node.press_release.teaser.yml
field.field.node.press_release.body.yml
node.type.press_release.yml

=== Press Release in config/sync/? (should be empty) ===
(none — correct)

=== Press Release in upstream? (should be empty) ===
(none — correct)

=== Shared Announcement in config/sync/? ===
config/sync/node.type.announcement.yml
```

### Database-level proof

```bash
cd sites/corporate

ddev drush php:eval '
// List all content types
$types = \Drupal::entityTypeManager()->getStorage("node_type")->loadMultiple();
echo "Content types in corporate:\n";
foreach ($types as $type) {
  echo "  - " . $type->label() . " (" . $type->id() . ")\n";
}
'
```

Expected: both Announcement and Press Release are listed.

---

## Verification Checklist

| Check                                                   | After Step |
| ------------------------------------------------------- | ---------- |
| Config Split module enabled, "site" split active        | Step 1     |
| Upstream has Announcement in `config/sync/`             | Step 2     |
| Corporate has Announcement (from upstream import)       | Step 3     |
| Press Release configs are in `config/splits/site/` only | Step 4     |
| Press Release is NOT in `config/sync/`                  | Step 4     |
| Upstream Priority Level field arrives in corporate      | Step 5     |
| Press Release survives the upstream update              | Step 5     |
| Upstream has no trace of Press Release                  | Step 6     |
