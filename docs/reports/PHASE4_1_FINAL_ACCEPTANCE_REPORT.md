# LIALO — Phase 4.1 Final Acceptance Report

- **Branch:** `feat/ch1-bw-motion-comics`
- **Exported Source Commit:** `a34593c` (`a34593c49fc114e1f0e851a5527952b1b6ab4aaf`)
- **Build Manifest Status:** `dirty = false` (`demo-qa-phase4_1`, `0.5.0-demo-phase4.1`)
- **Engine / Renderer:** Godot `4.7.2.stable` — OpenGL 3.3 Compatibility (`GL_COMPATIBILITY`)
- **GitHub Push / Merge Policy:** Local commits on `feat/ch1-bw-motion-comics` only (`origin` untouched; `main` untouched).

---

## 1. Root Cause of the Prehistoric Encounter Routing Problem

- **File & Symbol:** [downpour_root.gd](file:///D:/downpour-godot/scripts/downpour_root.gd#L474-L558) (`const ERAS_DATA`) and [downpour_root.gd](file:///D:/downpour-godot/scripts/downpour_root.gd#L2784-L2843) (`_on_region_encounter_requested`, `_launch_era_encounter`).
- **Root Cause:** `ERAS_DATA` previously contained only the 5 legacy eras (`[0] antika`, `[1] rim`, `[2] stredovek`, `[3] objavy`, `[4] prohibicia`) and **omitted `"pravek_ua"`**.
- **Failure Chain:**
  1. Clicking any station on the Prehistoric Ukraine regional map emitted `encounter_requested("pravek_ua", enc_idx)`.
  2. `_on_region_encounter_requested()` initialized `var era_idx := 0`, looped through `ERAS_DATA` without matching `"pravek_ua"`, and silently left `era_idx = 0`.
  3. `_launch_era_encounter(0, enc_idx)` then loaded `ERAS_DATA[0]` (`"antika"` — Ancient Egypt), overwrote `e_id = "antika"`, fetched `CampaignEncounterAtlas.get_encounter("antika", enc_idx)`, and spawned **Egyptian opponent `antika_khaemwaset` (`ANT_01_ABU_SIMBEL`)** inside the Prehistoric campaign.
- **Why Phase 4 tests missed it:** Earlier audit scripts called `battle_3d.start_3d_battle(...)` directly instead of exercising `downpour_root._on_region_encounter_requested("pravek_ua", i)`.

---

## 2. Exact Fix in `scripts/downpour_root.gd`

1. Appended `"pravek_ua"` to `ERAS_DATA` at **index 5** (preserving legacy indices `0..4` for `antika..prohibicia`), with valid prehistoric boss, color, and position metadata.
2. Added `_find_era_data_idx(era_id: String) -> int` returning `-1` when an era is unknown (eliminating silent fallback to index `0`).
3. Hardened `_on_region_encounter_requested(era_id, enc_idx)` to abort with `push_error(...)` if `era_idx < 0` and pass `era_id` explicitly as `expected_era_id` to `_launch_era_encounter(era_idx, enc_idx, era_id)`.
4. Hardened `_launch_era_encounter()` to validate bounds and assert `e_id == expected_era_id` before launching, and use dynamic `CampaignEncounterAtlas.get_era_encounters(e_id).size()` for next-encounter preloading.
5. Preserved legacy Act VI / Endless seal check on the 5 main seals (`["antika", "rim", "stredovek", "objavy", "prohibicia"]`), fixed `try_resume_mid_battle()` to use `_find_era_data_idx()`, and fixed `open_globe()` to resolve `active_region_era_id` via `GeographicLocator.get_all_region_ids()` instead of passing an `ERAS_DATA` index into `GlobalWorldGlobe3D`.

---

## 3. End-to-End Results for All Five Prehistoric Encounters

Verified via [verify_phase4_1_acceptance.gd](file:///D:/downpour-godot/tools/verify_phase4_1_acceptance.gd) calling the **real player map-click path** `downpour_root._on_region_encounter_requested("pravek_ua", 0..4)` in OpenGL 3.3 Compatibility (plus headless):

| Index | Encounter ID | Resolved Era | Resolved Opponent (`char_25d_id`) | Loaded 3D GLB | Fallback | Egyptian Leakage | Result |
|---:|---|---|---|---|---|---|---|
| 0 | `PRV_01_STEPPE_THRESHOLD` | `pravek_ua` | `prv_steppe_scout` | `prv_steppe_scout.glb` | `false` (`reason=none`) | None | **PASS** (GPU screenshot inspected) |
| 1 | `PRV_02_RIVER_CROSSING` | `pravek_ua` | `prv_steppe_scout` | `prv_steppe_scout.glb` | `false` (`reason=none`) | None | **PASS** |
| 2 | `PRV_03_IVORY_TRIAL` | `pravek_ua` | `prv_young_spear_bearer` | `prv_young_spear_bearer.glb` | `false` (`reason=none`) | None | **PASS** (GPU screenshot inspected) |
| 3 | `PRV_04_FOREST_EDGE` | `pravek_ua` | `prv_young_spear_bearer` | `prv_young_spear_bearer.glb` | `false` (`reason=none`) | None | **PASS** |
| 4 | `PRV_05_ELDER_BOSS` | `pravek_ua` | `prv_elder_bone_carver` | `prv_elder_bone_carver.glb` | `false` (`reason=none`) | None | **PASS** (GPU screenshot inspected) |

Unknown era guard check: `_find_era_data_idx("nonexistent_era_xyz") == -1` and `_on_region_encounter_requested("nonexistent_era_xyz", 0)` aborts without launching Egypt.

---

## 4. Root Cause of the Egypt Developer-Access Problem

1. **Blocking 20-Second Cloud-Parting Route Queue & Save Mutation (`scripts/ui/global_world_globe_3d.gd`):** On a fresh save with `--dev-unlock-campaigns` or `LIALO_DEV_UNLOCK_CAMPAIGNS=1`, `CampaignRouteNetwork.evaluate_network()` flagged `"pravek_to_antika"` and `"antika_to_rim"` as `newly_unlocked_routes`. Under GPU rendering, `open_atlas()` enqueued two 10-second cloud-parting route animations (keeping Egypt/Rome obscured) and persisted `revealed_routes` via `LialoCatalog.save_profile(_prof)`.
2. **Save Mutation on Region Entry (`scripts/downpour_root.gd`, `_open_region_map`):** Entering Egypt or Rome appended the era to `run_profile["visited_eras"]` and saved it permanently to disk even in dev-unlock mode.
3. **Globe Focus & Return Index Mismatch:** `_focus_era()` checked `LialoCatalog.is_era_unlocked()` instead of `_is_era_unlocked_for_globe()` and hardcoded `"/10"`, while returning from a region map passed `ERAS_DATA` index (`selected_era_idx`) into `GlobalWorldGlobe3D.open_atlas()`, whose `_era_ids` ordering starts with `0=pravek_ua, 1=antika, 2=rim`.
4. **Travel Transition Styling:** Added `"pravek_ua"` to `ERA_WASH_COLORS` and `ERA_TITLES` in [globe_travel_transition.gd](file:///D:/downpour-godot/scripts/world/globe_travel_transition.gd#L28-L44).

---

## 5. Actual Egypt and Rome Navigation Test Results

- **Normal Mode (Fresh Save, Dev Unlock OFF):**
  - `pravek_ua` unlocked = `true`
  - `antika` (Ancient Egypt) unlocked = `false` (remains locked as intended)
  - `rim` (Imperial Rome) unlocked = `false` (remains locked as intended)
- **Developer Mode (`--dev-unlock-campaigns` or `LIALO_DEV_UNLOCK_CAMPAIGNS=1`, Fresh Save):**
  - Globe opens with `DEV: ALL CAMPAIGNS UNLOCKED` indicator, pins `1`, `2`, `3` immediately unlocked, `is_unlock_animation_playing() == false`.
  - Clicking `AtlasEraPin_pravek_ua` opens `pravek_ua`.
  - Returning to Globe and clicking `AtlasEraPin_antika` **directly opens Ancient Egypt (`antika`)** without completing Prehistory; entering Egypt encounter `0` launches `ANT_01_ABU_SIMBEL` with `antika_khaemwaset`.
  - Returning to Globe and clicking `AtlasEraPin_rim` **directly opens Imperial Rome (`rim`)**.
  - **Save Isolation Verified:** `era_cleared` (`{ "antika": false, "rim": false, "stredovek": false, "objavy": false, "prohibicia": false }`) and `visited_eras` (`["antika"]`) remained completely unmutated after opening Prehistory, Egypt, and Rome.

---

## 6. Build Identity Mismatch Explanation

In Phase 4, `tools/generate_build_manifest.py` ran *before* creating commit `17b10a5`, so `assets/meta/build_manifest.json` baked the prior commit (`551fa42`) with `"dirty": true` into `LIALO_Demo.exe`.

**Fix Implemented:**
- Updated [generate_build_manifest.py](file:///D:/downpour-godot/tools/generate_build_manifest.py#L28-L42) so `dirty` filters out `assets/meta/build_manifest.json` itself (while honestly reporting `dirty: true` for any modified tracked code or asset file) and defaults to `0.5.0-demo-phase4.1` / `demo-qa-phase4_1`.
- Fixed pipeline order: committed all Phase 4.1 code/asset/test changes **first** (`a34593c`), verified clean tracked status, generated `assets/meta/build_manifest.json` (`short_commit = a34593c`, `dirty = false`), refreshed imports, and exported directly from that exact state.

---

## 7. Corrected Build Manifest and Source Commit

Embedded [build_manifest.json](file:///D:/downpour-godot/assets/meta/build_manifest.json):
```json
{
  "game_version": "0.5.0-demo-phase4.1",
  "full_commit": "a34593c49fc114e1f0e851a5527952b1b6ab4aaf",
  "short_commit": "a34593c",
  "branch": "feat/ch1-bw-motion-comics",
  "remote_branch_commit": "53dc5e45fe0bdbc483ad70f78e5b51ac27013453",
  "dirty": false,
  "build_timestamp_utc": "2026-12-21T16:40:11Z",
  "renderer": "GL_COMPATIBILITY",
  "build_config": "demo-qa-phase4_1",
  "engine": "Godot 4.7.2.stable"
}
```
Verified verbatim from the **extracted exported Windows EXE** (`LIALO_Demo.exe`):
- **Normal mode:** `LIALO BUILD | a34593c | feat/ch1-bw-motion-comics | GL_COMPATIBILITY` + `[LIALO DEV_UNLOCK] active=false source=none`
- **Dev mode (`--dev-unlock-campaigns`):** `LIALO BUILD | a34593c | feat/ch1-bw-motion-comics | GL_COMPATIBILITY | DEV_UNLOCK` + `[LIALO DEV_UNLOCK] active=true source=cmdline:--dev-unlock-campaigns`

---

## 8. Card Suit Verification

- **Central Registry:** [suit_identity_registry.gd](file:///D:/downpour-godot/scripts/core/suit_identity_registry.gd) (note: located under `scripts/core/`, not `scripts/ui/`) maps all 4 internal suit IDs strictly to the 4 authoritative 512×512 RGBA transparent PNGs in `assets/ui/suits/official/`:
  - `CERVEN` → `assets/ui/suits/official/cerven.png` (Red Heart)
  - `ZELEN` → `assets/ui/suits/official/zelen.png` (Green Leaf)
  - `ZALUD` → `assets/ui/suits/official/zalud.png` (Acorn)
  - `GULA` → `assets/ui/suits/official/gula.png` (Bell)
- **Phase 4.1 Fixes Completed:**
  - Updated [lialo_icons.gd](file:///D:/downpour-godot/scripts/ui/lialo_icons.gd) so `get_icon("heart"|"leaves"|"acorn"|"bell")` and `get_suit_texture(...)` route directly through `SuitIdentityRegistry.get_emblem_tex(...)`.
  - Overwrote all legacy on-disk suit PNGs (`assets/ui/icons/icon_{heart,leaves,acorn,bell}.png` 128×128, `assets/ui/suits/parchment/suit_*_parchment.png` 256×256, `assets/ui/suits/suit_*.png` 256×256) directly from the 4 official 512×512 RGBA assets preserving transparency and aspect ratio.
  - Updated `downpour_root.gd` `suit_crest_cache` to load directly from `SuitIdentityRegistry.get_emblem_tex(sk, true)` and replaced legacy Unicode suit maps (`♥ ♠ ♣ ♦`) in `apply_alchemy_action` with `SuitIdentityRegistry.get_display_name(...)`.
- **Visually Verified:** Individual card faces (`CERVEN_E`, `ZELEN_K`, `ZALUD_H`, `GULA_7`), Deck Builder step 5 seal picker (all 16 suit buttons), Battle HUD active-suit badge (`Žaludy` / `Listí`), Peddler's Stall Shop, and Lobby shields.

---

## 9. Lobby Branding Verification

- Verified in OpenGL 3.3 ([p41_lobby_branding.png](file:///D:/downpour-godot/docs/reports/phase4_1_screenshots/p41_lobby_branding.png)):
  - Displays the crisp `LIALO` wordmark (`assets/lobby/title_lialo.png`) with `FUJIRA STUDIOS` beneath.
  - All four official suit emblems (Heart, Bell, Leaf, Acorn) sit inside symmetrical flanking shields integrated into the logo frame.
  - Widened `DevBuildIdentityBadge` (`offset_left = -620.0`, `offset_right = -14.0` in `downpour_root.gd`) after initial screenshot review caught slight right-edge clipping of `| DEV_UNLOCK`.

---

## 10. Opening Comic Audio Investigation

- **Direct Audio Audit (`assets/audio/bgm_comic_global_opening.mp3`, `03:17`):** Audited directly via multimodal `read_file`:
  - `00:00–00:39`: gentle ethereal piano and warm ambient strings.
  - `00:39–00:46`: smooth rising orchestral/synth crescendo with a soft low bass swell at `00:46` — **zero metallic sword/blade clash or shing sound exists anywhere in the MP3 track**.
  - `00:52–03:17`: rhythmic progression, solo cello build, and soft piano outro.
- **Data & Runtime Audit:**
  - Confirmed all 8 panels of `COMIC_GLOBAL_OPENING` in [campaign_story_data.gd](file:///D:/downpour-godot/scripts/campaign/campaign_story_data.gd#L74-L270) have `"sfx": ""` and `"stamp": ""`.
  - Confirmed [comic_cutscene_player.gd](file:///D:/downpour-godot/scripts/ui/comic_cutscene_player.gd#L2015-L2084) suppresses all stamp/enter-style legacy SFX (`comic_shing`, `comic_whoosh`) in fullscreen cinema mode.
  - Runtime verification in `verify_phase4_1_acceptance.gd` advanced through all 8 panels, replayed the comic, and exited: `sfx_requested` emitted **`0` events**, and `bgm_player` routed cleanly to the `"Music"` bus (leaving `_vo_player` on an independent stream for future ElevenLabs narration without conflict).

---

## 11. Automated Test Results

All 14 automated suites + credential secret scan passed with **0 failures**:

| Suite | Mode | Result |
|---|---|---|
| `tools/verify_phase4_1_acceptance.gd` | Headless (`DEV OFF`) | **15/15 PASS** |
| `tools/verify_phase4_1_acceptance.gd` | Headless (`DEV ON`) | **32/32 PASS** |
| `tools/verify_phase4_integrity.gd` | Headless (`DEV OFF`) | **78/78 PASS** |
| `tools/verify_phase4_integrity.gd` | Headless (`DEV ON`) | **79/79 PASS** |
| `tools/verify_era_character_audit.gd` | Headless | **228/228 PASS** |
| `tools/verify_phase2_gameplay.gd` | Headless | **54/54 PASS** |
| `tools/verify_phase3_polish.gd` | Headless (`DEV OFF`) | **132/132 PASS** |
| `tools/verify_phase3_polish.gd` | Headless (`DEV ON`) | **159/159 PASS** |
| `tools/verify_egypt_rome_campaigns.gd` | Headless | **229/229 PASS** |
| `tools/verify_global_opening_cinema.gd` | **OpenGL 3.3 GPU** | **94/94 PASS** |
| `tools/verify_ci_headless.gd` | Headless | **ALL PASSED** (18 core scripts) |
| `tools/verify_demo_day1.gd` | Headless | **16/16 PASS** |
| `tools/verify_demo_day2.gd` | Headless | **25/25 PASS** |
| `tools/verify_demo_day3.gd` | Headless | **23/23 PASS** |
| `tools/ai_toolchain/verification/verify_toolchain.py --secret-scan` | Python | **PASS (0 leaked credentials)** |

---

## 12. Actual OpenGL 3.3 Runtime Results

- **Device:** `NVIDIA GeForce RTX 4060` (`OpenGL API 3.3.0 NVIDIA 610.88 - Compatibility`)
- **Project OpenGL 3.3 Acceptance Run:** Verified Lobby, Globe (`DEV ON`), direct Egypt & Rome map navigation + save isolation, all 5 real-routed Prehistoric encounters, Deck Builder, Shop, 4-suit card showcase, and 8-panel opening comic audio.
- **Extracted Exported Windows EXE (`LIALO_Demo.exe`) Run:**
  - Extracted `LIALO_Demo_phase4_1_a34593c.zip` into an isolated temp directory; verified extracted EXE SHA-256 matched the built EXE byte-for-byte.
  - **Normal Mode (`--rendering-driver opengl3 --show-build-id`):** Alive at 7s, printed `LIALO BUILD | a34593c | feat/ch1-bw-motion-comics | GL_COMPATIBILITY` and `[LIALO DEV_UNLOCK] active=false source=none`, 0 script/parse errors.
  - **Developer Mode (`--rendering-driver opengl3 --dev-unlock-campaigns`):** Alive at 7s, printed `LIALO BUILD | a34593c | feat/ch1-bw-motion-comics | GL_COMPATIBILITY | DEV_UNLOCK` and `[LIALO DEV_UNLOCK] active=true source=cmdline:--dev-unlock-campaigns`, 0 script/parse errors.

---

## 13. Visually Inspected OpenGL 3.3 Screenshots

All 10 screenshots live in `docs/reports/phase4_1_screenshots/` and were inspected via `read_file`:

1. [p41_lobby_branding.png](file:///D:/downpour-godot/docs/reports/phase4_1_screenshots/p41_lobby_branding.png) — `LIALO` lobby branding with all 4 official suit shields & unclipped build badge
2. [p41_globe_dev_unlock.png](file:///D:/downpour-godot/docs/reports/phase4_1_screenshots/p41_globe_dev_unlock.png) — 3D globe with `DEV: ALL CAMPAIGNS UNLOCKED` pill and pins 1, 2, 3 immediately open
3. [p41_egypt_map_direct.png](file:///D:/downpour-godot/docs/reports/phase4_1_screenshots/p41_egypt_map_direct.png) — Ancient Egypt regional map opened directly from the globe on a fresh save
4. [p41_rome_map_direct.png](file:///D:/downpour-godot/docs/reports/phase4_1_screenshots/p41_rome_map_direct.png) — Imperial Rome regional map opened directly from the globe on a fresh save
5. [p41_prv_01_prv_steppe_scout.png](file:///D:/downpour-godot/docs/reports/phase4_1_screenshots/p41_prv_01_prv_steppe_scout.png) — `PRV_01_STEPPE_THRESHOLD` battle showing Steppe Scout 3D model
6. [p41_prv_03_prv_young_spear_bearer.png](file:///D:/downpour-godot/docs/reports/phase4_1_screenshots/p41_prv_03_prv_young_spear_bearer.png) — `PRV_03_IVORY_TRIAL` battle showing Young Spear-Bearer 3D model
7. [p41_prv_05_prv_elder_bone_carver.png](file:///D:/downpour-godot/docs/reports/phase4_1_screenshots/p41_prv_05_prv_elder_bone_carver.png) — `PRV_05_ELDER_BOSS` battle showing Elder Bone-Carver boss + official Green Leaf HUD icon
8. [p41_deck_builder_suits.png](file:///D:/downpour-godot/docs/reports/phase4_1_screenshots/p41_deck_builder_suits.png) — Deck Builder step 5 seal picker displaying all 4 official transparent suit emblems
9. [p41_shop_suits.png](file:///D:/downpour-godot/docs/reports/phase4_1_screenshots/p41_shop_suits.png) — 3D Peddler's Stall Shop
10. [p41_suit_cards_grid.png](file:///D:/downpour-godot/docs/reports/phase4_1_screenshots/p41_suit_cards_grid.png) — All 4 individual official suit cards (`CERVEN_E`, `ZELEN_K`, `ZALUD_H`, `GULA_7`) with 512px emblems

---

## 14. Final EXE and ZIP Sizes

- **Build Directory:** `D:\downpour-godot\dist\qa\phase4_1\a34593c\` (prior QA builds untouched, including `dist/qa/phase4/551fa42_p4/`).
- **`LIALO_Demo.exe`:** `810,886,640 bytes` (`773.32 MB`)
- **`LIALO_Demo_phase4_1_a34593c.zip`:** `607,969,549 bytes` (`579.80 MB`)

---

## 15. SHA-256 Hashes

| Artifact | SHA-256 |
|---|---|
| `dist/qa/phase4_1/a34593c/LIALO_Demo.exe` | `A79986A89B97FB3C0439FC8963BC674EDA88DBF36AB465AFF19A59ECA58408BC` |
| `dist/qa/phase4_1/a34593c/LIALO_Demo_phase4_1_a34593c.zip` | `CAE91354DAEE7583535137E1724EEE4134E411F8F4AF9E54994D9AE7D7E0685F` |

---

## 16. Remaining Known Issues & Honest Verification Notes

- **Human Playtest / Speakers Check (Pending User):** The opening comic audio track was audited via multimodal audio inspection and verified at runtime for zero stray SFX emissions, but final subjective listening on the user's speakers remains **Human Tested (pending)**.
- **Pre-Existing Non-Blocking Logs:**
  - `CinematicDirector._set_sibling_hud_hidden` (`scripts/cinematic_director.gd:617`) logged one freed-object cast when rapidly switching battle scenes in automated tests.
  - `EncounterIntegrityResolver` logged a clamping warning (`target_rounds (4) > max_rounds (3)`) during rapid automated scene switching.
  - Godot release shutdown logged `55 ObjectDB instances were leaked at exit` on abrupt `--quit-after` termination.
- **Note on Screenshot Build Badge:** The 10 OpenGL 3.3 screenshots in `docs/reports/phase4_1_screenshots/` were captured during pre-commit acceptance testing (so their tiny bottom-right badge still shows `551fa42 | DIRTY`); the **final exported and extracted EXE** was then verified cleanly after committing `a34593c` to print `LIALO BUILD | a34593c | feat/ch1-bw-motion-comics | GL_COMPATIBILITY` with `dirty = false`.
