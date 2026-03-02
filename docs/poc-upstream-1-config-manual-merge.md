# PoC: Upstream Config → Corporate Site Flow

Demonstrates the full lifecycle of Drupal config management between the upstream and a downstream (corporate) site using DDEV. Config created in the upstream flows to child sites, and subsequent upstream config changes are reflected downstream.

## What We Use as Config

A custom **content type called "Announcement"** with a "Priority Level" field — it's visual, easy to verify, and represents a real-world scenario (upstream ships a shared content type to all sites).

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

---

## Step 1: Create config in upstream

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

This populates `upstream/config/sync/` with YAML files including:

- `node.type.announcement.yml`
- `field.storage.node.body.yml`
- `field.field.node.announcement.body.yml`
- `core.entity_form_display.node.announcement.default.yml`
- `core.entity_view_display.node.announcement.default.yml`

## Step 2: Push config to corporate site

Simulate the "upstream update" by copying config from upstream to corporate, then importing.

### First-time setup: fix site UUID

Drupal requires the site UUID in `config/sync/system.site.yml` to match the target site. On the first import, update the corporate site's UUID to match the upstream config:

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

> This is only needed once. After the first import, subsequent config imports work without UUID issues.

### Copy and import

```bash
cd sites/corporate

# Copy ALL upstream config to corporate's config/sync
# (simulates what Pantheon does via git merge)
cp -f ../../upstream/config/sync/*.yml config/sync/

# Import the config into corporate's database
ddev drush config:import -y
```

### Verify

```bash
ddev drush php:eval '
$type = \Drupal\node\Entity\NodeType::load("announcement");
echo $type ? $type->label() . " exists" : "NOT FOUND";
'
```

Or in the browser: `ddev drush uli` → Content → Add content → "Announcement" should appear.

## Step 3: Edit config in upstream

Go back to upstream and add a new field (e.g., "Priority Level") to the Announcement type:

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

# Re-export config
ddev drush config:export -y
```

New/updated YAML files in `upstream/config/sync/`:

- `field.storage.node.field_priority.yml` (new)
- `field.field.node.announcement.field_priority.yml` (new)
- `core.entity_form_display.node.announcement.default.yml` (updated)
- `core.entity_view_display.node.announcement.default.yml` (updated)

## Step 4: Create site-specific config in corporate

Before pulling the next upstream update, create config that only exists in corporate — a "Press Release" content type that upstream doesn't have:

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

# Export corporate's config (now includes both upstream + corporate-only config)
ddev drush config:export -y
```

Corporate's `config/sync/` now has files that upstream doesn't:

- `node.type.press_release.yml`
- `field.field.node.press_release.body.yml`
- `core.entity_form_display.node.press_release.default.yml`
- `core.entity_view_display.node.press_release.default.yml`

## Step 5: Reflect upstream changes without losing site-specific config

Now pull the upstream changes (Priority Level field from Step 3) into corporate, which already has its own Press Release config.

Using `cp -f` here is **risky** — it overwrites shared files but won't delete corporate-only files. Below are three approaches:

### Option A: `cp -f` (simple but lossy)

```bash
cd sites/corporate

# This overwrites any corporate customizations to shared files
# but leaves corporate-only files (press_release) intact
cp -f ../../upstream/config/sync/*.yml config/sync/

ddev drush config:import -y
```

**Problem:** If corporate had customized `system.site.yml` (e.g., changed the site name), that change is silently lost.

### Option B: `rsync` (preserves corporate-only files, skips newer)

```bash
cd sites/corporate

# --update skips files newer on destination
# Corporate-only files are untouched since they don't exist in source
rsync -av ../../upstream/config/sync/*.yml config/sync/

ddev drush config:import -y
```

### Option C: File-level diff (most control)

```bash
cd sites/corporate

# See what upstream changed since last sync
diff -rq ../../upstream/config/sync/ config/sync/ | head -20

# Copy only files that differ (review before importing)
rsync -av --itemize-changes ../../upstream/config/sync/*.yml config/sync/

# Preview what config:import will do
ddev drush config:import --preview

# Import if it looks correct
ddev drush config:import -y
```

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

Both should pass — upstream updates are reflected and corporate-only config is preserved.

### How Pantheon handles this

On Pantheon, upstream updates arrive via **git merge**, not file copy. Git merge:

- Cleanly applies non-conflicting changes from both sides
- Raises **merge conflicts** when both upstream and downstream modify the same lines
- Preserves site-specific files that upstream doesn't touch

### Comparison of approaches

| Method                    | Preserves site config | Detects conflicts | Complexity            |
| ------------------------- | --------------------- | ----------------- | --------------------- |
| `cp -f` (Steps 2, 5)      | No                    | No                | Minimal               |
| `rsync`                   | Yes (existing files)  | No                | Low                   |
| `rsync --itemize-changes` | Yes                   | Shows changes     | Low                   |
| `git merge` (Pantheon)    | Yes                   | Yes               | Medium                |
| Config Split module       | Yes (by design)       | N/A (no overlap)  | Higher (module setup) |

For production multi-site setups, the [Config Split](https://www.drupal.org/project/config_split) module separates config into shared (upstream-managed) and site-specific (per-site) layers, avoiding conflicts entirely.

---

---

## Verification Checklist

| Check                                                              | After Step |
| ------------------------------------------------------------------ | ---------- |
| Corporate has "Announcement" content type with body field          | Step 2     |
| Corporate has site-specific "Press Release" type                   | Step 4     |
| Upstream update applied without losing "Press Release"             | Step 5     |
| Corporate has "Priority Level" dropdown (Low/Normal/High/Critical) | Step 5     |
| Both sites run independently with their own databases              | Always     |

## Key Takeaway

The `cp` + `ddev drush config:import` locally simulates what Pantheon does with `git merge` + `drush config:import` on deploy. In production, you'd use `terminus upstream:updates:apply` instead of manual copying.
