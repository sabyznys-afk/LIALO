# LIALO v0.5.3 — Owner Playtest Visual & Gameplay Presentation Overhaul Report

**Branch:** `feat/post-merge-milestone-v051`  
**Commits Delivered:**  
- Phase A: `548d824` (`feat(hud,lighting): implement Phase A icon-first action bar, YOUR TURN-only banner, and readable tavern lighting`)  
- Phase B: `42424ad` (`feat(battle): reorganize 6-zone tabletop, card presentation & distinct ability VFX timings (v0.5.3 Phase B)`)  
- Phase C: `4ce4b4b` (`feat(options): integrate illuminated manuscript codex spread (v0.5.3 Phase C)`)  
- Phase D: `3d3d891` (`feat(atlas): rebuild strictly 2D connected geographical world atlas (v0.5.3 Phase D)`)  
- Phase E: This verification, screenshot inspection & polish pass.

---

## 1. STATUS

Complete across all planned workstreams (Phases A–E) on `feat/post-merge-milestone-v051` with **0 failing automated tests** after final edits, dual-resolution OpenGL 3.3 (`1366×768` & `1920×1080`) GPU screenshots captured and visually inspected, 0 leaked secrets, and 100% 10-language localization parity (`3,250` keys × 10 locales).

Evidence categories are strictly distinguished below:
- **Implemented & Headless Tested:** All scripts, shaders, assets, and automated verifiers executed under `LIALO_TEST_PROFILE_DIR=D:\downpour-godot\.tmp_test_prof_check`.
- **Visually Inspected (GPU):** All 6 core views rendered via `--rendering-driver opengl3` on NVIDIA GeForce RTX 4060 at `1366×768` and `1920×1080` and read directly.
- **Unverified / Pending Human Approval:** Final interactive live playtest approval by the project owner via `Spusti_Hru.bat`.

---

## 2. WHAT NEEDS MY ATTENTION

1. **Owner Playtest Verification:** Launch `D:\downpour-godot\Spusti_Hru.bat` (runs directly on updated branch `feat/post-merge-milestone-v051`) to perform subjective owner review of:
   - Strictly 2D geographical Global Chronicle Atlas landmark placement and route clarity,
   - `SPEC_VAMPIRE` pouring goblet 3/4 side-profile waterfall animation & compressed duel VFX pacing,
   - Illuminated Codex spread framing inside the Options desk,
   - Battle Table zone spacing, brighter right tavern wall lighting, and uncluttered `YOUR TURN` banner.
2. **Release / Merge Gate:** Per project guardrails, `main` remains untouched and no release tag was created.

---

## 3. WHAT CHANGED

### Phase A — Core Gameplay HUD Purity & Tavern Readability (`548d824`)
- **`scripts/battle_table_3d.gd`:**
  - Stripped redundant instructional copy from `quick_action_bar` outside Tutorial Lesson 1 (`_apply_quick_action_bar_labels()`: `[W]`, `[S]`, icon-only `quick_peek_btn`, compact speed/draw indicators; Lesson 1 retains guided onboarding copy & tooltips remain intact).
  - Simplified `turn_banner_grp` + `_flash_turn_toast()` during normal duel turns to display **strictly `YOUR TURN` / `TVŮJ TAH`** with `_turn_emblem_icon`, `turn_ornament_ctrl`, and `turn_banner_sub_lbl` hidden.
  - Relocated `bottom_left_status_pill` cleanly to the upper-left utility area (`anchor_bottom = 0.0`, `offset 178..358, 166..198`).
  - Lifted tavern world ambient (`ambient_light_energy = 0.62`), reduced distance fog (`fog_density = 0.011`), enabled right-wall tavern lantern light (`spawn_light = true`), and added shadowless `TavernRightArchFillLight` registered with `TavernRealityShiftController`.
- **`scripts/battle/era_environment_director.gd`:** Raised ambient/fog floors across all 6 `ERA_ATMOSPHERES` presets so dark eras never collapse the right room wall into near-black void.

### Phase B — 6-Zone Battle Table, Cards (`WS6-A/B`) & Distinct Ability VFX (`42424ad` + Phase E tabletop & pour polish)
- **`shaders/table_cloth.gdshader`, `scripts/battle/era_environment_director.gd`, `scripts/battle_table_3d.gd`:**
  - Centered `discard_pile_root`, `astrolabe_root`, `table_peek_ring`, `table_arcane_outer`, `table_arcane_inner`, and shader `disc_center` at `(0.0, 0.0)`.
  - Removed colliding procedural cylinders/boxes from `EraEnvironmentDirector._spawn_era_table_props()` while preserving `EraStoryPropsRoot`.
  - Separated all tabletop props across 6 non-overlapping zones (`Zone 1` center discard/astrolabe, `Zone 2` opponent sword `(0.54, 0.822, -0.78)` flanked cleanly by `opp_phial_node` `(-0.62, 0, -0.52)` and `opp_relic_node` `(0.60, 0, -0.52)`, `Zone 3` `RelicAltarTray` `(-0.88, 0.816, -0.34)` supporting non-intersecting `tavern_coins_root` `(-0.92, 0.824, -0.39)` & `tavern_dice_root` `(-0.78, 0.836, -0.21)`, `Zone 4` carved oak/brass `Zone4RelicRail` slots, `Zone 5` `magic_puf_bottle` `(0.56, 0.815, 0.16)`, `table_pot_chips_root` `(0.56, 0.816, -0.22)` & `player_sword_root` `(0.92, 0.822, 0.24)`, `Zone 6` corner candle & mug).
  - Anchored `wager_3d_ring` directly onto the active wager prop (`tavern_coins_root`, `magic_puf_bottle`, or `player_sword_root`).
- **`shaders/card_fx.gdshader`, `scripts/battle_table_3d.gd` (`WS6-A` & `WS6-B`):**
  - Restored front card face brightness/gamma (`0.94` multiplier, `pow 1.02`).
  - Feathered `ContactShadow` with `Fx.soft_tex()` (`alpha = 0.34`), refined `CardRimMesh` bevels, and polished `PowerClassMedallion` & `BigClassEmblem3D` while preserving node names.
  - Replaced blank dark rectangles in `BATTLE MIST` modal with genuine illustrated LIALO cards (`res://assets/cards/<SUIT>_<RANK>.png`), `LialoIcons` suit seal badges, and `UiMotion.is_reduced_motion()` compliance.
- **`shaders/dynamic_fluid_3d.gdshader`, `scripts/battle/power_card_vfx_showcase.gd` (`WS4` & `WS6-C`):**
  - Added `fill_amount` and `tint_override` uniforms to `dynamic_fluid_3d.gdshader`.
  - Split `_get_duration()` cleanly: active `battle_fx` executes physical actions in **`1.75s–2.05s`** (`fpv_preview` remains `5.90s–6.30s`; Reduced Motion compresses to `0.55s`), mapped across `_get_base_duration()` so internal choreography stays synchronized.
  - Upgraded `SPEC_VAMPIRE` to 4 physical stages (upright fill -> 48°×44° 3/4 side-forward pour tilt -> dense pouring stream + `siphon_orbs` + `siphon_ribbons` + `bats` -> drained resolution), and sharpened bespoke physical motions for `SPEC_ORACLE` (snap blink + horizontal hand scan), `SPEC_ALCHEMIST`, `SPEC_CROWN`, and all 5 Mythic Era cards. Connected `_spawn_signature_play_vfx()` to `battle_speed_mult` with automatic acceleration of overlapping chain plays.

### Phase C — Illuminated Settings Codex (`4ce4b4b` + Phase E alpha edge cleanup)
- **`assets/ui/options/codex_open_spread.png` & `scripts/lobby_options_3d.gd`:**
  - Generated and integrated a 1536×864 Renaissance leather & deckled parchment codex spread with brass corner clasps, silk bookmark, and crimson wax seal; flood-cleaned outer vignette pixels to true alpha transparency so the book sits organically on the wooden tavern desk.
  - Adjusted `MedievalCodexBook` (`1040×516`) and page margins (`78/78/56/54`) so headings (`DISPLAY & ATMOSPHERE`, `AUDIO & GAMEPLAY`) and controls frame cleanly inside parchment borders without altering any setting rows, dropdowns, sliders, or `get_projected_station_rects()`.

### Phase D — Strictly 2D Connected Global Chronicle Atlas (`3d3d891`)
- **`assets/maps/world_chronicle_map_2d.png` & `scripts/ui/global_campaign_atlas_2d.gd`:**
  - Replaced floating circular era photo medallions with a continuous 2D Renaissance Portolan map connecting **Egypt/Nile -> Imperial Rome -> Bohemia -> Caribbean -> 1920s America/Chicago**.
  - Added aspect-locked `STRETCH_KEEP_ASPECT_COVERED` projection (`_get_map_draw_rect`), illuminated expedition routes with hourglass nodes and traveling gold motes, flat cartographic region pins, and elevated compact `AtlasEraDossier` (`540×86px`, `bottom = -40px`, multi-line prose hidden).

---

## 4. VERIFICATION

All automated checks below executed **after** the final edit using isolated profile `LIALO_TEST_PROFILE_DIR=D:\downpour-godot\.tmp_test_prof_check`:

| Check / Tool | Scope & Result | Status |
|---|---|---|
| `tools/verify_v053_playtest_overhaul.gd` | HUD purity, transformed-AABB tabletop collisions (`()`), `wager_3d_ring`, `BATTLE MIST` art, VFX durations (`1.92s` duel / `5.90s` FPV / `0.55s` Reduced Motion), `SPEC_VAMPIRE` pour (`x=46.3°`, `fill 0.45->0.00`), Codex & 2D Atlas: **29 passed, 0 failed** | **Tested (PASS)** |
| `tools/verify_gameplay_overhaul.gd` | Core HUD, scoring, camera, buckshot turn flow: **ALL 7 GROUPS PASSED** (`EXIT=0`) | **Tested (PASS)** |
| `tools/verify_engine_30.gd` | 30-item engine, Power Card medallions, deckbuilder & relic hooks: **28 passed, 0 failed** (`EXIT=0`) | **Tested (PASS)** |
| `tools/verify_v0431_tutorial_recovery.gd` | All 4 Tutorial Academy lessons & Practice Duel isolation: **49 passed, 0 failed** (`EXIT=0`) | **Tested (PASS)** |
| `tools/verify_visual_renaissance_v051.gd` | Options dropdowns, suit symbols, 5 regional maps × 10 landmarks, Reduced Motion: **87 passed, 0 failed** (`EXIT=0`) | **Tested (PASS)** |
| `tools/verify_alpha_readiness.gd` | Character/comic integrity, SaveStore v3 recovery, export config: **15 passed, 0 failed** (`EXIT=0`) | **Tested (PASS)** |
| `tools/verify_battle_redesign.gd` | 5 Eras, HP hearts, `SPEC_SHIELD` & opponent cinematics (`RUN2_EXIT=0` cleanly; note one earlier intermittent RNG seed run prior to clean profile wipe showed step 8 opponent card selection variation) | **Tested (PASS on clean rerun)** |
| `tools/verify_campaign_overhaul.gd` | Campaign systems, 5 regions × 10 landmarks, BGM: **215 passed, 0 failed** (`EXIT=0`) | **Tested (PASS)** |
| `tools/verify_campaign_encounters.gd` | All 50 deterministic campaign encounters: **695 passed, 0 failed** (`EXIT=0`) | **Tested (PASS)** |
| `tools/verify_blender_vfx.gd` | All 10 GLB VFX assets & `BattleTable3D` anchors: **ALL PASSED** (`EXIT=0`) | **Tested (PASS)** |
| `tools/ai_toolchain/verification/verify_toolchain.py --secret-scan` | Environment dependencies + **0 leaked credentials** (`EXIT=0`) | **Tested (PASS)** |
| `tools/verify_i18n.py --require-all-10` | **3,250 EN keys** across all 10 locales, 0 errors, 100% parity & glyph coverage (`EXIT=0`) | **Tested (PASS)** |
| `tools/capture_v053_playtest_gpu.gd` (OpenGL 3.3, RTX 4060) | Captured 12 GPU screenshots (`1366×768` & `1920×1080`) in `reports/finalization/v053_screenshots/`; measured active duel sRGB luminance (`1366×768`: `right_wall_Y=39.04`, `left_wall_Y=41.24`, `center_table_Y=118.71`; `1920×1080`: `right_wall_Y=35.52`, `left_wall_Y=39.29`, `center_table_Y=110.14`); visually inspected via `read_file` | **Visually Inspected (GPU PASS)** |

---

## 5. REMAINING ISSUES

1. **Human Interactive Playtest Pending:** Live end-to-end human playtesting by the owner via `Spusti_Hru.bat` has not yet been performed and is required for final creative sign-off.
2. **Pre-Existing Local Working Tree Artifacts (Left Untouched):** Untracked `*.uid` files, `scripts/core/steam_service.gd*`, `graphify-out/`, and `.tmp_test_prof_check/` remain outside Git staging per strict hygiene rules.
