# LIALO — Playtest Polish Overhaul Report

**Branch:** `feat/playtest-polish-overhaul`  
**Base Commit:** `9a4763db658c3f4627c29513642208de5c94ca82` (`feat/playtest-telemetry`)  
**Worktree:** `D:\downpour-godot-wt-playtest-telemetry`  
**Engine:** Godot `4.7.2.stable.official.ed1daf0bf` (`GL Compatibility` / OpenGL 3.3, `1366×768`)  
**Date:** 2026-12-28

---

## 1. Repository Safety & Scope Preservation

- Branched cleanly into `feat/playtest-polish-overhaul` from `9a4763db658c3f4627c29513642208de5c94ca82`.
- **Untouched:** `feat/playtest-telemetry` (`9a4763db`), `main`, `release/v0.5.0-rc`, PR #8, PR #9, `D:\downpour-godot`, real user saves (`%APPDATA%\Godot\app_userdata\LIALO — Fujira Studios` — all tests used isolated `LIALO_TEST_PROFILE_DIR`), and untracked `docs/phase_c_roadmap/`.
- **Preserved Mechanics:** Zero changes to card costs, scoring formulas, combo rules, Relics, Ledger, or campaign era count. Prehistoric Ukraine's waterfall, fire, wooden bridge, and natural atmosphere were preserved intact.

---

## 2. Issues Found, Root Causes & Implemented Fixes

### WS-1 — Performance, Intro, Loading Screen & Rotating Planet
| Issue | Verified Root Cause | Fix Implemented |
|---|---|---|
| Intro stutter / soft visual detail | `scripts/downpour_root.gd:29` preloaded `fujira_video_intro.gd` playing a compressed `1280×720` 30fps Ogg Theora video (`fujira_studios_intro.ogv`). | Switched to native real-time 3D `scripts/ui/fujira_studio_intro.gd` with dynamic native-resolution `SubViewport` sizing, `MSAA_4X`, and `minf(delta, 0.05)` clamping. |
| Lobby lag / background CPU contention | `_tick_idle_prewarm` ran even off the main menu; battle init/shader prewarm executed in larger blocking bursts. | Guarded `_tick_idle_prewarm` strictly to `current_screen == ScreenState.MAIN_MENU` and sliced battle init/shader prewarm via `step_initial_setup()` + `_prewarm_battle_shaders_and_fx_chunk()`. |
| ~5s Campaign transition delay | `start_campaign_entry_flow()` always re-entered `COMIC_PROLOGUE_INTRO` even when already seen. | Skips auto-playing `COMIC_PROLOGUE_INTRO` once seen for instant Campaign entry. |
| Cluttered loading screen (4 orbiting characters) | `scripts/ui/snake_loading_screen.gd` loaded and drew 4 side medallions inside `_draw_heraldry_ring()`. | Removed the 4 side medallions and unused texture loading; retained the clean central `LIALO` emblem, ring, and progress bar. |
| Slightly uneven planet rotation | Frame-rate-dependent lerp damping on the 3D globe. | Switched `scripts/ui/global_world_globe_3d.gd` to frame-rate-independent exponential damping (`1.0 - exp(-damp_spd * dt_g)`) and smooth continuous auto-orbit. |

### WS-2 — Prehistoric Ukraine Environment & Wildlife
- **Birds:** Upgraded flight choreography in `scripts/world/campaign_ambient_wildlife.gd` with blended flap-and-glide cadence (`smoothstep`), organic figure-8 thermal paths, and improved scale/count balance.
- **Trees & Foliage:** Replaced flat `assets/map/tree_foliage.png` with a seamless `512×512` cosine-blended woodcut oak/pine/fern foliage texture (`681 KB`, replacing `246 KB`).
- **Distant Mammoth Background Event:** The legacy `assets/story/animations/mammoth_walk_silhouette/frame_00..07.png` assets were crude black-circle silhouettes; added a subtle, non-interactive articulated 3D woolly mammoth walker (`_spawn_distant_mammoth`) along the far steppe ridge in `campaign_ambient_wildlife.gd` (zero shadows, zero collision, Reduced Motion safe). Fixed strict-type Variant inference (`var ear: MeshInstance3D = add_part.call(...)`).
- **Preserved:** Waterfall, fire, wooden bridge, and natural atmosphere untouched.

### WS-3 — Battle Table, Camera Perspective, Props & Character Motion
- **Seated Player Perspective:** Adjusted camera in `scripts/battle_table_3d.gd` from standing `-31.0°` to seated `Vector3(0.0, 1.48, 1.50)`, `pitch = -22.5°`, `fov = 64.0`.
- **Grounded Card Hand:** Lowered `HAND_POS_UP` to `(0.0, 1.12, 1.02)` and `HAND_ROT_UP` to `(-19.0, 0.0, 0.0)`.
- **Contextual Table Clutter Tucking:** Non-critical tavern props (`mug`, `bell`, `coins`, `dice`) smoothly tuck `-0.145m` below the table rim during normal card play and rise in during `TABLE_ITEMS` camera mode, hover, shop/peddler context, or active opening-wager selection (`active_wager_type == "GOLD" and wager_gold_amount > 0 and _can_change_opening_wager()`). Fixed undefined `wager_amount` identifier and explicit `clutter_wanted: bool` typing at `battle_table_3d.gd:8898`.
- **Opponent Face VFX Clearance:** In `scripts/battle/power_card_vfx_showcase.gd`, clamped `_rival_pos.y <= impact_pos.y + 0.16` and lowered `_hand_pos` to `impact_pos + Vector3(0.0, 0.14, 0.66)` in both `setup_battle_fx` and `recycle_for_battle_fx`.
- **Expressive Character Motion:** Increased layered head/neck/shoulder/arm/torso motion amplitudes (~35–45%) for `SPECTRAL_SAGE` and `SCHOLAR_MYSTIC` in `scripts/battle/character_motion_profiles.gd`.

### WS-4 — Victory Presentation, Spoils, Mammoth's Deep Bug & Story Flow
- **Mammoth's Deep (`PRV_01_STEPPE_THRESHOLD`) Progression Bug (Root Cause Confirmed):** `scripts/lialo_catalog.gd` looped over `ERA_ORDER`, which omitted `pravek_ua`, across `get_reached_era_index`, `get_item_era_index`, `get_unlock_source_label`, `claim_stage_unlocks`, and `load_profile()` migration/clamping. Fixed all sites to use `ALL_PLAYABLE_ERAS` and added **lossless recovery** in `sanitize_profile()` so existing saves carrying `city_stars["pravek_ua_0"]` automatically recover completion and unlock stop 1 (`PRV_02_RIVER_CROSSING`).
- **Dev-Only Campaign Unlock Guard:** Restricted `lialo/dev/unlock_all_campaigns` strictly to `OS.has_feature("editor") or OS.is_debug_build()`, never active in Release builds.
- **Win-by-Points & Duplicate Summary Removal:** Triggered `p_defeat.fsm.request(CharacterState.State.DEFEAT)` in `_play_chalice_score_victory_cinematic`, polished `victory_summary_overlay` (`820×512`, `"CLAIM SPOILS ›"`), and removed the duplicate `open_match_summary_modal` popup on **victory** (routes straight to Epilogue / Victory Spoils / Field Camp; defeat retains summary).
- **Redesigned Victory Spoils:** Updated `scripts/campaign/campaign_rewards_modal.gd` (`960×524`, choice cards `272×294`, `separation = 8` after GPU screenshot inspection caught tight bottom text padding on `250px` cards) with `_get_era_spoils_lore(era_id)` era-specific trophy lore.
- **Optional Story Choice & Cleaner Full-Screen Story:** Added `_show_encounter_story_choice` modal (`READ STORY` vs `SKIP STORY / PLAY`) in `downpour_root.gd` for unseen encounter comics. In `scripts/ui/comic_cutscene_player.gd`, tightened non-embedded, non-cutin story margins (`4/4/6/6`), slimmed decorative page border (`5` → `2`), and hid `_act_pill` badge chrome while preserving navigation controls and `_is_fullscreen_cinema`.

### WS-5 — Power Cards, Botanical Sway, Deck Backs & Deck Selection UI
- **6 Weakest Power Cards Upgraded** (composited inside original floral woodcut frames, suit medallions, and walnut plaques; all 15 other Power Cards untouched):
  - `assets/cards/SPEC_ERA_GOLEM.png`
  - `assets/cards/SPEC_GAMBLER.png` *(outer border cropped; top die pips repaired to valid `3/4/5`)*
  - `assets/cards/SPEC_HEX.png` *(zero neon blue)*
  - `assets/cards/SPEC_JESTER.png`
  - `assets/cards/SPEC_ORACLE.png`
  - `assets/cards/SPEC_VAMPIRE.png`
- **Subtle Botanical Border Shader:** Created `shaders/card_botanical_sway.gdshader` (GPU `TIME`-driven border-only vine/rose sway, interior art/medallion/plaque protected, zero CPU cost, Reduced Motion safe), attached in `_build_collection_card_slot` with staggered `u_phase`.
- **2 Cloned Deck Backs Replaced:** Replaced recolored `rim` clones with original Woodcut Renaissance artwork:
  - `assets/table/deck_back_astral.png` (indigo leather + silver/brass astrolabe)
  - `assets/table/deck_back_obsidian.png` (oxblood/charcoal leather + golden ouroboros/hourglass/dagger)
- **Redesigned Choose Deck UI:** Upgraded `collection_tab_idx == 2` in `downpour_root.gd` into 3-column walnut-and-gold horizontal deck cards with art preview, bonus tags, and `EQUIP DECK` / `✦ EQUIPPED` actions.

---

## 3. Changed & Added Files (24 Task Files)

**Modified scripts (11):**
- `scripts/battle/character_motion_profiles.gd`
- `scripts/battle/power_card_vfx_showcase.gd`
- `scripts/battle_table_3d.gd`
- `scripts/campaign/campaign_rewards_modal.gd`
- `scripts/downpour_root.gd`
- `scripts/lialo_catalog.gd`
- `scripts/ui/comic_cutscene_player.gd`
- `scripts/ui/fujira_studio_intro.gd`
- `scripts/ui/global_world_globe_3d.gd`
- `scripts/ui/snake_loading_screen.gd`
- `scripts/world/campaign_ambient_wildlife.gd`

**Modified test (1):**
- `tools/verify_gameplay_overhaul.gd` *(updated obsolete `-31.0°` camera pitch assertion to `-22.5°` for intentional WS-3 seated camera redesign; all drift/stability assertions preserved)*

**New files (3):**
- `shaders/card_botanical_sway.gdshader`
- `tools/verify_campaign_progression_e2e.gd`
- `PLAYTEST_POLISH_OVERHAUL_REPORT.md`

**Replaced art assets (9):**
- `assets/cards/SPEC_ERA_GOLEM.png`
- `assets/cards/SPEC_GAMBLER.png`
- `assets/cards/SPEC_HEX.png`
- `assets/cards/SPEC_JESTER.png`
- `assets/cards/SPEC_ORACLE.png`
- `assets/cards/SPEC_VAMPIRE.png`
- `assets/map/tree_foliage.png`
- `assets/table/deck_back_astral.png`
- `assets/table/deck_back_obsidian.png`

*(Stray aborted-import temp file `tools/verify_phase6_stage_d.gd.uid143753647.tmp` was removed. Untracked `docs/phase_c_roadmap/` and `*.uid` files were left uncommitted.)*

---

## 4. Performance Measurements (`perf_probe.gd`, Headless Dummy Renderer)

| Metric | BEFORE (ms) | AFTER (ms) | Delta |
|---|---:|---:|---:|
| `main_tscn_load_ms` | 7,705 | 6,740 | -965 ms (-12.5%) |
| `main_ready_ms` | 65,577 | 856 | -64,721 ms* |
| `campaign_globe_ms` | 23,532 | 1,605 | -21,927 ms* |
| `comic_pravek_load_ms` | 0 | 0 | n/a (uses `motif`/`anim_overlays`, not `art_path`/`img`) |
| `battle_3d_init_ms` | 18,775 | 768 | -18,007 ms* |
| `first_duel_start_ms` | 8,988 | 416 | -8,572 ms* |
| `pravek_map_open_ms` | 10,930 | 2,106 | -8,824 ms* |
| **`total_ms`** | **135,507** | **12,491** | **-123,016 ms*** |

> **Honest measurement caveat (`*`):** The project lives on an external USB HDD (`D:`). The BEFORE run hit a cold OS file cache, while the AFTER run benefited from warm OS disk caching in addition to our structural improvements (menu-guarded `_tick_idle_prewarm`, sliced battle init/shader prewarm, native 3D intro replacing 720p Theora video, skipping already-seen prologue comic, and removed loading-screen side medallions). Do **not** attribute the entire `65.5s → 0.86s` delta purely to code changes; real frame-time and GPU loading gains should also be confirmed in a cold launch by a human tester on target storage.  
> **Exit note:** `perf_probe.gd` logged `10 ObjectDB instances leaked` on its abrupt `queue_free()` exit; `verify_pre_playtest_gameplay.gd` exited cleanly (`39/0`).

---

## 5. Verification Status Matrix

### Automated Headless Verification (**Tested — ALL PASS**)
| Suite | Result | Exit Code |
|---|---|---:|
| `tools/verify_campaign_progression_e2e.gd` | **30 passed, 0 failed** (lossless `pravek_ua` recovery, sequential stops 0–4, `antika` unlock, save/load, dev-unlock off, all 10 new asset/shader paths) | `0` |
| `tools/verify_pre_playtest_gameplay.gd` | **39 passed, 0 failed** | `0` |
| `tools/verify_gameplay_overhaul.gd` | **ALL 7 GROUPS PASSED** (camera assertion updated `-31.0° → -22.5°`) | `0` |
| `tools/verify_v0431_tutorial_recovery.gd` | **PASS** | `0` |
| `tools/verify_battle_redesign.gd` | **ALL CHECKS PASSED** | `0` |
| `tools/verify_phase2_gameplay.gd` | **54 passed, 0 failed** | `0` |
| `tools/verify_phase_b_combo_and_presets.gd` | **90 passed, 0 failed** | `0` |
| `tools/verify_campaign_encounters.gd` | **695 passed, 0 failed** | `0` |
| `tools/verify_playtest_telemetry.gd` | **PASS** | `0` |
| `python tools/verify_i18n.py --require-all-10` | **0 errors, 100% key/placeholder parity & glyph coverage** (`3,849` EN keys, 10 locales) | `0` |
| `python tools/ai_toolchain/verification/verify_toolchain.py --secret-scan` | **0 leaked credentials** | `0` |
| `--check-only` syntax checks | `EXIT=0` on `campaign_ambient_wildlife.gd`, `battle_table_3d.gd`, `downpour_root.gd`, `power_card_vfx_showcase.gd`, `comic_cutscene_player.gd`, `campaign_rewards_modal.gd`, `lialo_catalog.gd`, `fujira_studio_intro.gd`, `snake_loading_screen.gd`, `global_world_globe_3d.gd` | `0` |

### Visual Inspection (**Visually Inspected — OpenGL 3.3 RTX 4060 & Contact Sheets**)
All captures generated in isolated scratch folders and read via `read_file`:
- **Full 21-card contact sheet (`sheet_all_21_cards_after.png`):** All 6 upgraded Power Cards match the original 15 Central European Woodcut Renaissance floral frames cleanly (zero pseudo-text, valid dice pips `3/4/5` on `SPEC_GAMBLER`, clean 5-finger anatomy, zero neon blue on `SPEC_HEX`).
- **Full 8-deck contact sheet (`sheet_all_8_decks_after.png`):** All 8 deck backs are now distinct designs (`astral` and `obsidian` no longer clone `rim`).
- **Intro 3D (`01_intro_3d.png` + full `FUJIRA STUDIOS` frame):** Crisp native-resolution `MSAA_4X` woodcut mountain peak, warm rim lighting, zero Theora compression artifacts.
- **Loading Screen (`02_loading_screen.png`):** Clean minimalist central `LIALO` emblem, concentric rings, progress bar — zero 4 side medallions.
- **Collection — Choose Deck (`03_collection_decks.png`):** Clean 3-column walnut-and-gold horizontal deck cards with art, descriptions, bonus tags, and `VYBRAT BALÍČEK` / `✦ VYBRANO`.
- **Collection — Power Cards (`04_collection_power_cards.png`):** Clean fan and card layout; zero shader errors.
- **Prehistoric Ukraine Map (`05_pravek_map.png`):** Waterfall, river, wooden bridge, teepees, birch/pine trees, and `Mammoth Steppe` pin render harmoniously.
- **Battle Table Seated (`06_battle_table_seated_clear.png`):** Seated camera perspective (`-22.5°`) across the prehistoric log table feels grounded and intimate; hearth fire, brass compass ring, discard card, and Steppe Scout torso/hands visible. Opening intro banner was still fading at frame 45; opening-wager coins/dice visible pre-Turn-1 while `bell`/`mug` tuck smoothly.
- **Victory Spoils (`07_victory_spoils.png`):** Initial capture revealed tight bottom padding on `250px` choice cards; bumped modal to `960×524`, cards to `272×294`, `separation = 8`, re-captured, and verified clean balanced margins with era-tied bone-carver lore.

### Strictly Pending / Not Yet Claimed
- **Human Playtest:** Pending — real mouse/keyboard feel evaluation of intro smoothness, seated camera comfort, distant mammoth cadence, victory-to-spoils pacing, and story choice flow has **not** yet occurred.
- **Live Full-Campaign Playthrough & Release Export:** Not re-exported in this polish branch; full `--headless --import` on fast local SSD timed out (`>120s`) over the USB HDD `D:` scan (existing `.import` files remain intact for all overwritten PNGs).

---

## 6. Remaining Known Issues & Items for Human Review

1. **Cold Launch & Full Import on SSD:** Re-run Godot `--headless --import` and a fresh Windows Release export from an internal SSD before distributing the updated playtest build. Verify `dev/unlock_all_campaigns` remains `false` in Release.
2. **Prehistoric Battle Opening Banner Timing:** At frame 45 post-`skip_intro`, the fading `Steppe Scout` title banner briefly passes near the opponent's eyes before clearing. Human playtest should confirm whether banner fade duration/position feels comfortable.
3. **Small 3D Prop Labels (`IGNIS (2x)`, `RIVAL SIGIL`):** Still small legacy `Label3D` tags; suitable for a focused Phase C/E readability pass.
4. **Distant Mammoth Sighting Cadence:** `cycle_sec = 52.0`, `walk_sec = 30.0` — verify visually during real play whether the sighting feels appropriately subtle.
5. **Comic Cutscene Pre-Fetching:** `comic_cutscene_player.gd` margins and badge chrome were cleaned up, but threaded panel pre-fetching was not modified in this pass to keep scope tight.
6. **Prehistoric Building Material Unification:** `prv_*.glb` houses were not re-textured in this pass; evaluate in human playtest alongside the new foliage.
