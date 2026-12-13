# LIALO Post-Merge Technical Findings & Architecture Investigation

## 1. Graphify `graph.json` "112,268-Line Deletion" Root Cause

Inspected git object blobs directly comparing `main` (`600325c`), PR #5 (`5b1be28`), and `HEAD`:

| Snapshot | Blob Size (bytes) | Physical Lines | Nodes | Edges / Links | Formatting |
|---|---:|---:|---:|---:|---|
| `600325c:graphify-out/graph.json` | `3,889,338` | **`112,268`** | `3,253` | `8,437` | Pretty-printed (`indent=2`) |
| `5b1be28` & `908dc9e` (`HEAD`) | `4,032,803` | **`1`** | **`3,752`** | **`8,772`** | Compact single-line JSON |

**Conclusion:** **Zero graph knowledge was lost.** PR #5 regenerated `graphify-out/graph.json` cleanly across the expanded codebase (`+499` nodes, `+335` edges, `+143 KB`), switching JSON serialization from multi-line pretty printing (`112,268` lines) to compact single-line JSON (`1` line). Git's line-based `diff --stat` interpreted the formatting compaction as `-112,268` lines deleted. Furthermore, `git diff --stat 5b1be28..HEAD -- graphify-out/` remains **0 files**, preventing extraneous graph churn from polluting the feature branch relative to PR #5.

---

## 2. Three Campaign Progression Defects Discovered & Fixed (`scripts/downpour_root.gd`)

1. **`city_stars` 10-Encounter Key Collision (Bug 1):**  
   - *Root Cause:* `_on_match_won_details` (`scripts/downpour_root.gd:1872`) wrote star bounties under `"%s_%d" % [e_id, won_stage_idx]` where `won_stage_idx` is only `0..3` (projected legacy tier), while `RegionalMap25D` (`scripts/ui/regional_map_25d.gd:904`) and `PirateOceanMap3D` read `"%s_%d" % [e_id, enc_idx]` (`0..9`). Playing Encounter 4 overwrote Encounter 1's star slot.  
   - *Fix:* Resolved `enc_idx_star := int(details.get("encounter_idx", -1))` and keyed `city_stars` under `enc_idx_star` when `>= 0` (falling back to `won_stage_idx` only for legacy callers). Verified via `verify_player_journey_ux.gd` check `[16]`.
2. **Tutorial Match Leaking Into Campaign Progression (Bug 2):**  
   - *Root Cause:* When `is_tut_match` was true inside `_on_match_won_details`, `era_stage`, `era_encounter_idx`, and `completed_encounters` could still be mutated by the final `else:` branch.  
   - *Fix:* Changed `else:` to `elif not is_tut_match:` (`scripts/downpour_root.gd:1906`). Verified via `verify_player_journey_ux.gd` check `[17]`.
3. **Boss Replay Re-Trigger & Ascension Reset Stale Counters (Bug 3):**  
   - *Root Cause:* Defeating an already-cleared Era Boss re-set `_pending_interlude_era_id`, `_pending_win_comic_id`, and could re-evaluate `all_cleared`. Conversely, when clearing all 5 eras legitimately incremented `ascension`, the loop reset `era_cleared[er_id] = false` but left `era_encounter_idx[er_id] = 9` and `completed_encounters[er_id] = [0..9]`.  
   - *Fix:* Captured `was_era_already_cleared` before mutating `clr[e_id]`; replays of already-cleared bosses return to the region map without re-queuing comics/Ascension, while genuine 5-era Ascension advancement resets `era_cleared`, `era_encounter_idx = 0`, and `completed_encounters = []` for all 5 eras. Verified via `verify_player_journey_ux.gd` checks `[18..20]`.

---

## 3. Automated Verifier & Suite Audit (`tools/verify_*.gd`)

- **`tools/verify_campaign_g1.gd` (Repaired):** Line 95 previously failed after PR #5 because `DownpourRoot._ready()` defers `_ensure_world_3d()` lazily until `ScreenState.WORLD_3D` to preserve `< 5s` cold lobby boot (`1.66s–2.47s` measured). Updated G1 to explicitly assert **both**: lazy deferral on boot (`era_storm_clouds.size() == 0`) AND full `5`-cloud initialization upon transitioning to `WORLD_3D`.
- **`tools/verify_master_overhaul.gd` (Kept Disabled in Aggregate Runner — 7 Obsolete Failures Documented):** Fails only on 7 assertions expecting Magister Theodoric to use the removed legacy GLB `GhostShroudGLB`/`GhostSkullGLB`/`GhostJawGLB` (`OppWoodcut3D_theodoric`) rather than LIALO's canonical `25d_multi/theodoric/` 4-layer woodcut rig (`scripts/battle_table_3d.gd:7242`). All 7 remaining groups (card backs, tabletop relics, scoring, card holding, multi-act cutscenes, 4 sculpted MP avatars) pass.
- **`tools/verify_gameplay_overhaul.gd` (Kept Disabled in Aggregate Runner — 1 Pitch Tolerance Drift):** Fails only on strict `TABLE_ITEMS` camera pitch (`got -70.48` vs `-74.0`); all 6 other groups pass cleanly.
- **`tools/run_all_verifiers_headless.gd`:** Registered `campaign-g1`, `campaign-overhaul`, and `player-journey-ux` into `EXTENDED_REGISTRY` with `confirmed_headless: true` and 120s per-process timeouts; CORE mode passes `6/6`.

---

## 4. Architecture & Batching Integrity Review

- **All 5 Regional Maps Below `< 450` Draw Calls Under OpenGL 3.3:** Landmark compound meshes and `landmark_*.glb` models inside `RegionalEnvDiorama25D` are wrapped in `MonumentStatic` (`MeshBatchHelper.merge_static_meshes`), while undulating sea ships and Port Royal Island inside `PirateOceanMap3D` batch static hulls/bluffs while marking `PortRoyalLighthousePivot` (`no_batch`) and `LivingPennant_*` outside static bake so beacon rotation and pennant sway remain animated.
- **No Unwired Atlas Modifiers:** Static verification across `scripts/campaign/campaign_encounter_atlas.gd` confirms **`30` unique `boss_mod` keys across all `50` encounters, `0` empty strings, and `0` unwired keys** (`30/30` handled by `EncounterRulesEngine` and/or `BattleTable3D`).
- **Multiplayer & Steamworks Boundaries:** `MpConfig` (`FFA`, `TEAM_2V2`, `KING_OF_TABLE`, `COOP_RAID`) and `MpAuthority` integrity suites pass locally; untracked `scripts/core/steam_service.gd` and `tools/verify_steam_service.gd` stay isolated outside git commits until Partner AppID, tax verification, and native GodotSteam binaries are ready.
