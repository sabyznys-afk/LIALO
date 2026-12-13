# LIALO — Implemented Feature Usage & Integration Audit Report

**Audit Date:** 2026-12-13  
**Branch:** `fix/performance-release-jan-2027`  
**Audit Method:** Direct code inspection, `graphify` structural index, live headless verification (`tools/verify_feature_usage_audit.gd` -> `reports/feature_review/feature_audit_results.json`), regression suites, and OpenGL 3.3 visual QA screenshots.

## Executive Findings

1. **Zero Hollow / Orphaned Core Gameplay Systems:** All 17 `EncounterRulesEngine` modifiers, 20 `CampaignStopProfiles` stops, 12 side contracts, 14 tavern events, Act VI gauntlet, 20 Power Cards (15 core + 5 era), 13 passive relics, 10 tabletop relics, 5 sword skins, 4 tutorial lessons, and 4 multiplayer modes are instantiated and wired to live game state.
2. **Performance Changes Preserved Feature Parity:**
   - WorldMap `MultiMeshInstance3D` batching kept swaying/wind animation curves and clickable era landmarks intact (verified visually in `world_map_3d.png`).
   - `BattleTable3D` & `RelicMesh` static batching excluded `RelicLivingFx` articulated parts and `IgnitedPlume` so animated relics and hellfire plumes keep their shader/living motion (`battle_idle.png`, zero orphan nodes across 5 runs).
   - `PowerCardShowcase` pooling preserved peak 3D/2.5D VFX fidelity (`Battle_PowerVFX_Storm_1st` cold execution `14.63 ms` at `1366x768`, down from `1,207.53 ms`).
   - Initial extended suite caught two regressions we introduced in multiplayer (`verify_audio_mix.gd` expecting `>= 3` `_mp_candle_lights`, and `verify_v041_mp_integrity.gd` inspecting per-mesh `ShaderMaterial` `material_override` on `mp_char_*.glb`). Both were immediately repaired and re-verified (`verify_audio_mix.gd` 26/26 PASS; `verify_v041_mp_integrity.gd` 22/22 PASS).
3. **Clean Workspace Hygiene & Unfinished Boundaries:**
   - Pre-existing untracked `scripts/core/steam_service.gd` and `tools/verify_steam_service.gd` were kept outside the performance branch so Steam integration remains isolated from release performance work.
   - `Region_objavy` (`pirate_ocean_map_3d.gd`) renders at `575.0 FPS` (`1.67 ms` median) with `803` draw calls (highest among regional maps, not blocking 60 FPS; optional future MultiMesh pass documented in backlog).
   - Extended aggregate runner leaves 2 legacy checks (`gameplay-overhaul`, `master-overhaul`) disabled because their internal fail-safe headless quit timers are unconfirmed by code read.

Full feature docs are organized under [docs/feature_review/README.md](../../docs/feature_review/README.md).
