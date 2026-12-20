# Developer-Only Campaign Unlock Guide

For QA, playtesting, and visual inspection across **Prehistoric Ukraine (`pravek_ua`)**, **Ancient Egypt (`antika`)**, and **Imperial Rome (`rim`)** without replaying earlier encounters or modifying player save files.

## Safety Guarantee
- **Normal release builds preserve progression** — Egypt remains locked until Prehistoric Ukraine is cleared, and Rome remains locked until Ancient Egypt is cleared.
- **Saves are never mutated** — developer unlock only bypasses the runtime checks inside `LialoCatalog.is_demo_era_unlocked()`, `LialoCatalog.is_era_unlocked()`, `CampaignEncounterAtlas.is_encounter_unlocked()`, and `RegionalMap25D._is_stage_playable()`.
- When active, **both direct era entry AND every individual encounter** across `pravek_ua`, `antika`, and `rim` are unlocked even on a fresh save, a discreet `DEV: ALL CAMPAIGNS UNLOCKED` badge appears at the top of the 3D globe, and cloud cover clears over Egypt and Rome automatically.

## Ways to Enable

### 1. Command-line flag (Standalone EXE or Godot)
```powershell
.\LIALO_Demo.exe --dev-unlock-campaigns
```
or with Godot directly:
```powershell
Godot_v4.7.2-stable_win64_console.exe --path D:\downpour-godot -- --dev-unlock-campaigns
```

### 2. Environment variable
```powershell
$env:LIALO_DEV_UNLOCK_CAMPAIGNS = "1"
.\LIALO_Demo.exe
```
Accepted truthy values: `1`, `true`, `yes`, `on` (case-insensitive).

### 3. Editor-only ProjectSetting (ignored in exported release builds)
In `project.godot` (under `[lialo]`, guarded by `OS.has_feature("editor")`):
```ini
[lialo]
dev/unlock_all_campaigns=true
```

## How to Disable
- Launch `LIALO_Demo.exe` normally without `--dev-unlock-campaigns`.
- Clear the environment variable: `Remove-Item Env:LIALO_DEV_UNLOCK_CAMPAIGNS -ErrorAction SilentlyContinue`.
- Set `dev/unlock_all_campaigns=false` (or remove it) from `project.godot`.

## Implementation Reference
- `scripts/lialo_catalog.gd` → `is_dev_unlock_all_campaigns_enabled()` and `is_demo_era_unlocked()`
- `scripts/ui/global_world_globe_3d.gd` → `_sync_cloud_unlock_uniforms()` and `DevUnlockBadge`
