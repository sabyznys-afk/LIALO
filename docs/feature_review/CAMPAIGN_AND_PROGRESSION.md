# Implemented Campaign, World Architecture & Persistence Systems

Evidence source: `scripts/campaign/campaign_stop_profiles.gd`, `scripts/campaign/campaign_expansion_data.gd`, `scripts/downpour_root.gd`, `scripts/core/save_store.gd`, `scripts/core/resource_streamer.gd`.

## 1. 5 Historical Eras, 20 Campaign Stops & Act VI

- **5 Historical Eras (`Catalog.ERA_ORDER`):** `antika`, `rim`, `stredovek`, `objavy`, `prohibicia` plus Act VI contract/epilogue support (`CampaignExpansionData.ACT_VI_CONTRACT`, `has_act_vi_contract = true`).
- **20 Differentiated Campaign Stops (`CampaignStopProfiles.STOP_PROFILES`):** 20 explicit `<era>:<stage>` profiles confirmed active via `verify_feature_usage_audit.gd`, mapping stop-specific encounter modifiers, opponent personalities, environment presets, and localized player hints.
- **Regional 2.5D Maps:** All 5 regional maps profiled under OpenGL 3.3 (`1366x768`):
  - `antika` (890.7 FPS, 133 dc), `rim` (862.2 FPS, 133 dc), `stredovek` (881.8 FPS, 133 dc), `prohibicia` (816.4 FPS, 133 dc), and `objavy` (575.0 FPS, 803 dc due to 3D `pirate_ocean_map_3d.gd`).

## 2. Side Contracts, Tavern Events & Resource Streaming

- **12 Side Contracts:** 10 core (`SIDE_CONTRACTS`) + 2 extra (`EXTRA_CONTRACTS`), total = 12 verified.
- **14 Tavern Events:** 10 core (`TAVERN_EVENTS`) + 4 extra (`EXTRA_EVENTS`), total = 14 verified.
- **Lazy `World3D` & `ResourceStreamer`:** `DownpourRoot._ready()` no longer blocks cold boot constructing `world_3d_root` synchronously; moving `_build_3d_world()` to lazy entry on `WORLD_3D` cut MainLobby cold boot from **27,252.2 ms -> 3,601.6 ms** median (86.8% reduction). `ResourceStreamer` verified instantiable and intact.

## 3. Atomic Persistence (`SaveStore` v3)

- **`Catalog.SAVE_SCHEMA_VERSION = 3`:** Atomic write + backup pattern (`SaveStore.save_config_atomic` / `save_json_atomic`) with `LIALO_TEST_PROFILE_DIR` override support verified via `verify_save_migration.gd` and `verify_progression_mp.gd` (PASS).
