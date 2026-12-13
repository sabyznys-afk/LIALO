# LIALO Post-Merge Technical Findings & Architecture Investigation

## 1. Graphify `graph.json` "112,268-Line Deletion" Root Cause

Inspected git object blobs directly comparing `main` (`600325c`), PR #5 (`5b1be28`), and `HEAD`:

| Snapshot | Blob Size (bytes) | Physical Lines | Nodes | Edges / Links | Formatting |
|---|---:|---:|---:|---:|---|
| `600325c:graphify-out/graph.json` | `3,889,338` | **`112,268`** | `3,253` | `8,437` | Pretty-printed (`indent=2`) |
| `5b1be28` & `908dc9e` (`HEAD`) | `4,032,803` | **`1`** | **`3,752`** | **`8,772`** | Compact single-line JSON |

**Conclusion:** **Zero graph knowledge was lost.** PR #5 regenerated `graphify-out/graph.json` cleanly across the expanded codebase (`+499` nodes, `+335` edges, `+143 KB`), switching serialization to compact single-line JSON (`1` line). `git diff --stat 5b1be28..HEAD -- graphify-out/` remains **0 files**.

---

## 2. Four Campaign Progression Defects Discovered & Fixed (`downpour_root.gd`, `campaign_encounter_atlas.gd`)

1. **`city_stars` 10-Encounter Key Collision (`d9888f7`):**  
   `_on_match_won_details()` wrote star bounties under legacy `won_stage_idx` (`0..3`) while maps read `enc_idx` (`0..9`). Keyed `city_stars` by `encounter_idx` when `>= 0`.
2. **Tutorial Match Leaking Into Campaign Progression (`d9888f7`):**  
   Guarded trailing progression mutation with `elif not is_tut_match:`.
3. **Boss Replay Re-Trigger & Ascension Reset Stale Counters (`d9888f7`):**  
   Captured `was_era_already_cleared` pre-mutation so replays return to the map cleanly while genuine Ascension resets `era_cleared`, `era_encounter_idx = 0`, and `completed_encounters = []` across all 5 eras.
4. **Optional-Stop Progression Soft-Lock Across All 5 Eras (`2cb4abb`):**  
   Discovered via the new `tools/verify_campaign_encounters.gd` validator (`30` reachability failures before fix): winning mandatory encounters `0` and `1` set `era_encounter_idx = 2`; because encounter `2` in each era has `is_optional: true`, winning it never incremented `era_encounter_idx`, locking encounters `3..9` permanently. Added `CampaignEncounterAtlas.next_main_encounter_idx(era_id, cur_enc_idx)`, defensive skip in `is_encounter_unlocked()`, and wired `downpour_root.gd:1922`. Re-verified: **695 passed, 0 failed**.

---

## 3. Automated Verifier & `.NET` Audit (`tools/verify_*.gd`)

- **`tools/verify_campaign_g1.gd` (`d9888f7` — Repaired):** Verified both lazy `world_3d_root` boot deferral (`era_storm_clouds.size() == 0`) AND full `5`-cloud initialization upon `ScreenState.WORLD_3D`.
- **`tools/verify_gameplay_overhaul.gd` (`2d05ff3` — Repaired & Enabled):** Repaired fixed 35-frame headless camera settle wait with a bounded 180-frame settle loop while keeping the exact `-74.0 ± 3.0` pitch assertion -> **`ALL 7 GROUPS & 6 SCREENSHOTS PASSED`**, now `confirmed_headless: true` in `EXTENDED_REGISTRY`.
- **`tools/verify_master_overhaul.gd` (Kept `confirmed_headless: false`):** Fails only on 7 obsolete assertions expecting retired `GhostShroudGLB`/`GhostSkullGLB`/`GhostJawGLB` instead of active `25d_multi/theodoric/`. Intentionally left disabled rather than loosening checks.
- **`.NET Contracts` (`N/A`):** Checked repository tree recursively — **`0` `.csproj` or `.sln` files exist**; LIALO is pure GDScript.
- **`tools/run_all_verifiers_headless.gd`:** Registers `6` CORE checks (`6/6 PASS`) and `16` EXTENDED checks (`15` enabled & `PASS`, `1` `master-overhaul` disabled intentionally).

---

## 4. Architecture & Batching Integrity Review

- **All 5 Regional Maps `< 450` Draw Calls (`35af0c9`):** `MonumentStatic` (`MeshBatchHelper.merge_static_meshes`) and `MultiMeshInstance3D` batch static geometry while keeping `PortRoyalLighthousePivot` (`no_batch`) and `LivingPennant_*` animated. No rendering code changed after `35af0c9`.
- **No Unwired Atlas Modifiers:** Verified **`30` unique `boss_mod` keys across `50` encounters, `0` empty strings, and `30/30` wired** in `EncounterRulesEngine` or `BattleTable3D`.
- **Suit Mask Algorithm Upgrade (`88e902f`):** Replaced square `MaxFilter(11)` dilation in `tools/human_art_ingest.py` (`build_enclosed_interior_mask`) with smooth circular Gaussian dilation (`GaussianBlur(4.2) > 68.0`) plus `< 80px` speckle removal, cleanly filling both `cerven` hearts and `gula` bells with zero corner artifacts.
- **Multiplayer & Steamworks Boundaries:** `MpConfig` / `MpAuthority` pass localhost/headless suites; untracked `scripts/core/steam_service.gd` and `tools/verify_steam_service.gd` remain isolated outside git commits until Partner AppID, tax verification, and native GodotSteam binaries are ready.
