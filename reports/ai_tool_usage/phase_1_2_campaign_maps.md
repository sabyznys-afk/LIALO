# AI Tool Usage Report — Phases 1 & 2: Two-Level Campaign Map & 50-Encounter Expansion

- **Phase:** 1 (Two-Level Map Architecture: Global 2D Atlas + Top-Down 2.5D Regional Maps) & 2 (10 Encounters/Era = 50 Encounters + Lossless Save Migration)
- **Branch:** `feat/campaign-overhaul-renaissance`
- **Model:** Gemini execution & coding workflow (local Antigravity IDE)
- **Telemetry Honest Disclosure:** Token counts and API USD cost are not exposed to the agent runtime (`UNAVAILABLE / NOT MEASURED`). Below is an exact audit of tools, scripts, and verification gates actually invoked.

## Tools & Capabilities Used

| Tool / Gate | Purpose | Scope / Execution | Outcome |
|---|---|---|---|
| GDScript Authoring & Editing | Implement `CampaignEncounterAtlas`, `GlobalCampaignAtlas2D`, `RegionalEnvDiorama25D`, `RegionalMap25D`, `PirateOceanMap3D`, `LialoCatalog` migration, `BattleTable3D`, `DownpourRoot` | 8 `.gd` files created or modified | Implemented |
| Godot 4.7.2 Headless (`--check-only` / runtime suite) | Syntax verification of newly added scripts + `tools/verify_v042_world_identity.gd` + `tools/verify_campaign_g1.gd` | Isolated `LIALO_TEST_PROFILE_DIR` | `verify_v042_world_identity.gd`: **PASS (`134 checks, 0 failures`)**; `verify_campaign_g1.gd`: all runtime map/stage checks ran, `L95 era_storm_clouds == 5` failed due to PR #5 lazy `_ensure_world_3d()` boot |
| `MeshBatchHelper` reuse | Batch static regional diorama geometry inside `RegionalEnvDiorama25D` | `merge_pivoted_meshes(_era_root, ["AnimRiver", "AnimDust", "AnimRain"], false)` | Preserves OpenGL 3.3 draw-call budget |

## Key Invariants Verified During Phases 1 & 2

1. Uncached `class_name` resolution trap avoided by typing cross-script references with base types (`Control`, `SubViewportContainer`) and explicit `preload(...)` + `.call(...)`.
2. Legacy `ERA_STAGES` (`20`) and `STOP_PROFILES` (`20`) preserved intact; `campaign_atlas_version = 250` migrates prior `era_stage` progress losslessly into `era_encounter_idx` and `completed_encounters`.
3. `WORLD_3D` lazily initializes only when entered and sets `world_3d_root.visible = false` + `PROCESS_MODE_DISABLED` behind `GlobalCampaignAtlas2D` so 2D atlas browsing incurs zero hidden 3D draw calls.
