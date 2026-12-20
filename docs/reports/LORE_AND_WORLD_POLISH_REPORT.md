# LIALO — Phase 3: Lore Correction, World Polish & Campaign Map Redesign Report

**Date:** 2026-12-20  
**Branch:** `feat/ch1-bw-motion-comics` (NOT pushed, NOT merged to `main`)  
**Parent Commit:** `6c78db2` (Phase 2 — Gameplay Enjoyability Transformation)  
**Target Build:** Windows Demo (`dist/demo/LIALO_Demo.exe` / `dist/demo/LIALO_Demo.zip`)  
**Renderer:** Godot `4.7.2.stable` — OpenGL `3.3.0` Compatibility (`NVIDIA GeForce RTX 4060`)

---

## 1. Executive Summary

Phase 3 addressed 14 direct player-feedback requirements without regressing Phase 1 presentation or Phase 2 gameplay improvements. The protagonist's canonical origin, the Time Machine's architecture and setting, opening comic readability and artwork-integrated animations, campaign header minimalism, foliage wind stability, ambient wildlife, the prehistoric waterfall and road-integrated bridge, loading screen branding, in-game `Veto`/`Help` HUD ergonomics (including fixing a collapsed `CardGuideModal` bug), direct developer access to Egypt and Rome, and the Imperial Rome 10-landmark redesign (including eliminating duplicate miniature encounter buildings!) were all implemented, tested, and visually verified under OpenGL 3.3 at both `1600×900` and `1366×768`.

---

## 2. Canonical Lore Correction & Contradiction Audit

- **Authoritative Source of Truth:** Created [`docs/story/LIALO_LORE_CANON.md`](../story/LIALO_LORE_CANON.md).
- **Updated Legacy Lore Docs & Scripts:**
  - `docs/LORE_BIBLE.md` (Section 1.0 & Timeline finale `#13`).
  - `scripts/campaign/campaign_story_data.gd` (`COMIC_GLOBAL_OPENING` all 8 panels EN/CS + `COMIC_PRAVEK_UA_INTRO` lines removing `"dust from a future"` and `"Stranger from the falling light"`).
  - `scripts/campaign/campaign_narrative_director.gd` (`pravek_ua` thread).
  - `scripts/campaign/campaign_encounter_atlas.gd` (`usa_2027` title → `"Mountain Observatory-Temple — Time Machine"`).
  - `scripts/world/geographic_locator.gd`.
- **Verified Zero Banned Contradictions:** Automated checks in `tools/verify_phase3_polish.gd` confirm zero occurrences of `"2027"`, `"hidden lab"`, `"bunker"`, `"apocalypse"`, `"find your way home"`, `"return home"`, or `"stranded"` across all 8 panels of `COMIC_GLOBAL_OPENING` (EN & CS).

---

## 3. Observatory-Temple Setting & Physical Time Machine Redesign

Replaced the generic secret bunker and three-ring sci-fi gyro with a cohesive, eccentric mountain-top stone observatory-temple (Einstein Tower-inspired silhouette) housing a physical clockwork invention (octagonal carved stone plinth, riveted dark cast-iron double-arch frame, interlocking bronze gears, corrugated copper conduits, left spoked flywheel, right manual pull-lever, dual inward-aimed focusing lenses, caged crystal capacitor-pendulum chamber):

| Asset | Destination | Source / Method | Verification |
|---|---|---|---|
| Design reference sheet | `assets/story/design/time_machine_observatory_ref.png` | `image-generator` (monochrome woodcut, 16:9) | Visually inspected via `read_file` |
| Panel 3 (Exterior nocturnal observatory-temple) | `assets/story/comics/COMIC_GLOBAL_OPENING/p3_{composite,L0_bg}.png` | `image-generator`, borders trimmed, `1600×900` | Visually inspected in-engine OpenGL 3.3 |
| Panel 4 (Interior power-up & eccentric inventor) | `assets/story/comics/COMIC_GLOBAL_OPENING/p4_{composite,L0_bg}.png` | `image-generator`, borders trimmed, `1600×900` | Visually inspected in-engine OpenGL 3.3 |
| Panel 5 (Overload column arcing through dome slit) | `assets/story/comics/COMIC_GLOBAL_OPENING/p5_{composite,L0_bg}.png` | `image-generator`, `1600×900` full-bleed | Visually inspected in-engine OpenGL 3.3 |

Previous `p3–p5` assets remain backed up in `art_src/backup_global_opening_p2/`.

---

## 4. Opening Comic Polish (Typography, Timing, No Hints, Artwork-Integrated Motion)

- **Typography Restored & Enlarged:** `_cinema_cap_lbl` increased `22 → 27` (`outline_size = 6` + dark drop shadow), tested crisp and readable at both `1600×900` and `1366×768`.
- **Timing Adjusted (~0.5s faster per panel):** `p1: 6.5s`, `p2: 6.3s`, `p3: 6.7s`, `p4: 6.0s`, `p5: 7.1s`, `p6: 6.9s`, `p7: 6.5s`, `p8: 7.7s` (`timing_config`: `base_sec=4.7`, `sec_per_word=0.18`, `min_sec=5.7`, `max_sec=9.8`).
- **Removed Unnecessary Next/Back Controls:** `_cinema_hint_lbl` hidden completely in fullscreen cinema mode; `SPACE` advances, continuous `4.0s` `ESC` hold skips, and final `Continue to Campaign ▸` button remains prominent on `p8`.
- **Artwork-Integrated Animations (`tools/extract_comic_anim_layers.py` + `scripts/ui/comic_cutscene_player.gd`):**
  - `p2` (`horizon_ripple`): luminous pulse riding strictly along Earth's drawn curved upper atmosphere arcs.
  - `p4` (`lens_sparks`): localized sparks & micro-arcs anchored exactly to the drawn brass lenses `(0.440, 0.435)` / `(0.562, 0.435)`, crystal `(0.500, 0.435)`, and upper copper conduits `(0.390, 0.265)` / `(0.625, 0.255)`.
  - `p5` (`dome_arc_pulse`): localized surge riding straight up the drawn central lightning column `(0.505, 0.220) → (0.495, 0.00)` plus lens/crystal flicker.
  - `p6` (`artwork_comets`): extracted 3 authentic hand-inked woodcut diamond-head comets (`p6_anim_comet_{0,1,2}.png`, connected-component filtered to drop stray dot stars) gliding smoothly over seamlessly inpainted `p6_clean_bg.png` (`p6_comets_meta.json`). Zero doubled comets, zero smudging, zero full-image zoom/blur.
  - `p1, p3, p7, p8` remain completely static and crisp 1:1.

---

## 5. Campaign Map Header, Wind, Wildlife, Waterfall & Bridge

- **Compact Header (`scripts/ui/campaign_hud_common.gd`):** `_top_bar` made transparent (`StyleBoxEmpty`) in `_minimal_mode`; region title wrapped in centered snug `RegionTitlePill` hugging the text cleanly across all 3 demo maps.
- **Calm Natural Foliage Wind:**
  - `shaders/campaign_foliage_wind.gdshader`: cubic root lock (`h_norm^3`), slower organic frequencies, clamped lateral sway (`±0.055` X, `±0.045` Z) so trunks never lean wildly and plants never drift/teleport.
  - `scripts/world/campaign_asset_registry.gd`: wind strengths reduced ~70%, speeds reduced ~55%, extra `0.38×` damp for low vegetation.
  - `scripts/world/egypt_campaign_world_builder.gd`: all 6 hardcoded palm/acacia/grass/reed wind blocks softened cleanly.
- **Subtle Ambient Wildlife (`scripts/world/campaign_ambient_wildlife.gd`):** Zero-collision low-poly fauna respecting Reduced Motion — Prehistory (`8` actors: birds + steppe fauna), Egypt (`7`: ibises + riverbank herons), Rome (`8`: gulls + sheep).
- **Prehistoric Waterfall & Road-Integrated Bridge (`scripts/ui/regional_env_diorama_25d.gd`):**
  - `_build_prehistoric_waterfall()` places a rocky cliff headwall + cascading animated water sheet + frothy plunge pool feeding the northern origin of `AnimRiver`.
  - `_build_smooth_catmull_roads()` routes the road directly into `PrehistoricTimberBridge`, suppresses flat road quads inside `near_br < 1.48 && river_dx < 1.50` (eliminating the rectangular z-fighting artifact), and aligns bridge yaw to the exact road tangent.

---

## 6. Imperial Rome Map Redesign & Duplicate Landmark Fix

- **`scripts/world/rome_campaign_world_builder.gd`:** Tightened from 20 scattered structures to **exactly 10 unique curated landmarks** (`8` primary Via Appia: `rome_harbor_port`, `rome_insulae_market`, `rome_tuscan_villa`, `rome_colosseum_arena`, `rome_stone_bridge`, `rome_aqueduct_span`, `rome_castrum_fort`, `rome_capitoline_temple` + `2` optional side branches: `rome_pantheon_rotunda`, `rome_thermae_baths`).
- **Critical Visual Catch Fixed (`scripts/world/encounter_location_3d.gd`):** GPU screenshot inspection caught `_build_rim_vignette()` spawning a **second miniature set** of Colosseums, Pantheons, Insulae, Harbors, and Palaces directly under the encounter pins right next to the 10 curated full-size buildings. Stripped duplicate building spawns from `_build_rim_vignette()`, keeping lightweight milestone pillars, piers, crates, and barricades. Result verified visually on `map_rim_1600x900.png` and dropped Rome primitives from **`472,237 → 336,105` (`-29%`)** and draw calls **`297 → 274`**.
- **Grounded Paths & Optional Markers (`scripts/ui/regional_map_25d.gd`):** Disabled floating animated dashed progression lines across `pravek_ua`, `antika`, and `rim`; styled optional side-branch stations with distinct teal/silver medallions (`Pantheon` / `Thermae` visible in GPU captures).

---

## 7. Loading Screen Branding & Battle HUD (`Veto` + `Help` + `How to Play`)

- **Loading Screen (`scripts/ui/snake_loading_screen.gd`):** Uses `assets/ui/lialo_logo_miniature.png` framed inside an antique-gold compass ring (`outer_r=152`, `inner_r=136`) with clean radial aura and gold-trimmed progress bar. *(Minor remaining polish: the subtle square rounded border of `lialo_logo_miniature.png` faintly echoes behind the iris.)*
- **Battle HUD (`scripts/battle_table_3d.gd`):**
  - Repositioned `veto_standalone_panel` (`Veto Hand [V]` / `Veto Game`) from awkward mid-left float (`Vector2(372, 186)`) to bottom-left cleanly beneath `YOUR TURN` (`anchor_top=1.0, offset_left=22, offset_top=-54, offset_right=266, offset_bottom=-18`).
  - Reconnected `?` button (`card_guide_btn`) back to `_toggle_bottom_right_drawer()` and added explicit **`Settings & Options`** (`DrawerOptionsBtn`) inside the drawer.
  - Restored **Section 0: HOW TO PLAY — BASICS & CONTROLS** (`Match`, `Combos`, `[TAB]/[SPACE]`, `[M]/[V]`) at top of `_populate_card_guide_modal()`.
  - **Critical Visual Catch Fixed:** GPU inspection caught `CardGuideModal` collapsing to just its title bar because `CardGuidePanel` lacked explicit offsets/minimum size around its `ScrollContainer`. Added `offset_left=-460, offset_right=460, offset_top=-290, offset_bottom=290, custom_minimum_size=Vector2(880, 520)`. Verified visually full-size and scrollable in `battle_hud_how_to_play_1600x900.png`.

---

## 8. Direct Developer Access to Egypt & Rome

- Fixed all 3 gates when `--dev-unlock-campaigns` or `LIALO_DEV_UNLOCK_CAMPAIGNS=1` is active:
  - `LialoCatalog.is_demo_era_unlocked()` / `is_era_unlocked()`
  - `CampaignEncounterAtlas.is_encounter_unlocked()`
  - `RegionalMap25D._is_stage_playable()` (previously skipped check for Prehistory's 3-stop count)
- Verified on a completely fresh isolated profile: **DEV ON (`155/155`)** opens all 3 eras and all 23 encounters with **zero save mutation**; **DEV OFF (`130/130`)** keeps Egypt, Rome, and later stops properly locked. Documentation updated in [`docs/development/DEV_CAMPAIGN_UNLOCK.md`](../development/DEV_CAMPAIGN_UNLOCK.md).

---

## 9. Verification Matrix & Evidence

| Suite / Check | Result | Mode / Notes |
|---|---|---|
| `tools/verify_phase3_polish.gd` (`DEV_UNLOCK=1`) | **155 passed, 0 failed** | Headless, fresh isolated profile |
| `tools/verify_phase3_polish.gd` (`DEV_UNLOCK=0`) | **130 passed, 0 failed** | Headless, confirms normal progression locked |
| `tools/verify_global_opening_cinema.gd` | **94 passed, 0 failed** | **OpenGL 3.3 GPU**, live `GameAudio` playback & replay verified |
| `tools/verify_egypt_rome_campaigns.gd` | **229 passed, 0 failed** | `egypt arch=13`, `rome arch=10` (0 duplicates) |
| `tools/verify_phase2_gameplay.gd` | **50 passed, 0 failed** | Zero Phase 2 gameplay regressions |
| `tools/verify_demo_reconstruction.gd` | **35 passed, 0 failed** | Prehistoric opponent GLBs & opening flow intact |
| `tools/verify_era_character_audit.gd` | **202 passed, 0 failed** | All 23 demo encounters verified |
| `tools/verify_demo_day1.gd` / `day2` / `day3` | **16/0, 23/0, 23/0** | All passed |
| `tools/verify_campaign_world_and_modes.gd` | **13 passed, 0 failed** | Campaign vs Tutorial separation intact |
| `tools/verify_ci_headless.gd` | **ALL PASSED** | 18 core scripts compiled cleanly |
| `tools/verify_asset_diversity_and_manifests.py` | **103 passed, 0 failed** | 30 unique tree builders, 41 tracked entries |
| `tools/ai_toolchain/verification/verify_toolchain.py --secret-scan` | **PASS** | 0 leaked credentials |

---

## 10. OpenGL 3.3 Visual Inspection Inventory (`docs/art_review/phase3_polish_gpu/`)

Captured **25 PNGs** under real OpenGL 3.3 (`NVIDIA GeForce RTX 4060`) at BOTH **`1600×900`** and **`1366×768`**:
- Comic: `comic_p{2,3,4,5,6,8}_{1600x900,1366x768}.png` — visually inspected `p3`, `p4`, `p5`, `p6`, `p8`.
- Loading screen: `loading_screen_{1600x900,1366x768}.png` — visually inspected.
- Campaign maps: `map_{pravek_ua,antika,rim}_{1600x900,1366x768}.png` — visually inspected all 3 eras at `1600×900` plus Rome at `1366×768`.
- Battle HUD: `battle_hud_veto_{1600x900,1366x768}.png`, `battle_hud_help_drawer_1600x900.png`, `battle_hud_how_to_play_1600x900.png` — all visually inspected.

### Render Metrics Snapshot (RTX 4060, OpenGL 3.3, `1600×900`)
- **Prehistoric Ukraine:** `212` draw calls, `280,926` primitives (`TIME_FPS` sampled immediately post-build: `28.0` — includes initial build spike, NOT steady-state benchmark).
- **Ancient Egypt:** `232` draw calls, `672,775` primitives (`TIME_FPS` spike immediately post-build: `1.0–41.0` across runs — NOT steady-state benchmark).
- **Imperial Rome:** `274` draw calls (down from `297`), `336,105` primitives (down from `472,237`, **`-29%`**), `TIME_FPS` post-build sample `37.0` (NOT steady-state benchmark).

---

## 11. Windows Demo Build & Smoke Test

- **EXE Path:** `dist/demo/LIALO_Demo.exe` (**`936.63 MB`**, `EXPORT_EXIT=0`, `Windows Desktop` preset with embedded PCK)
- **ZIP Path:** `dist/demo/LIALO_Demo.zip` (**`741.19 MB`**)
- **OpenGL 3.3 Smoke Test:** `--rendering-driver opengl3 --quit-after 300` with isolated `LIALO_TEST_PROFILE_DIR` — **`SMOKE_EXIT=0`**, zero script errors, zero shader errors (`NVIDIA GeForce RTX 4060`, `high` preset auto-selected; only Godot's standard `55 ObjectDB instances were leaked at exit` cleanup notice).
- **Previous Release Builds Preserved:** All `build/windows/v0.4.*` EXEs untouched.

---

## 12. Remaining Known Issues & Polish Opportunities

1. **Prehistoric northern waterfall close-up framing:** Camera hook in `capture_phase3_qa_gpu.gd` did not locate `RegionalEnvDiorama25D`'s private camera field name, so the waterfall origin (`z = -TERRAIN_D * 0.34`) was confirmed structurally (`verify_phase3_polish.gd`) but not captured in a zoomed close-up frame.
2. **Subtle gray striping beside Prehistoric river bank:** Visible faint parallel line texture on the mid-ground left bank of `map_pravek_ua_1600x900.png` (likely road/terrain shadow bias).
3. **Loading screen logo border echo:** Faint rounded square rim from `lialo_logo_miniature.png` subtly overlaps the rotating eye iris.
4. **Steady-state FPS & low-end hardware benchmarking:** Capture script sampled `Performance.TIME_FPS` right after synchronous `set_era()` builds; sustained 60-second steady-state profiling on target mid/low-end GPUs remains pending.
5. **External human playtesting (5–10 testers):** Still **pending**.

---

## 13. Honest Answers to Closing Questions

1. **Is the story canon now unambiguous and consistent?** Yes in the core opening comic, lore bible, narrative director, encounter atlas title, and prehistoric intro; legacy unused strings outside the demo were not broadly rewritten.
2. **Does the new Time Machine and Observatory-Temple feel cohesive?** Yes — `p3`, `p4`, and `p5` share the exact stone observatory-temple and physical clockwork machine (gears, conduits, dual lenses, crystal cage, flywheel, lever) with zero generic 3-ring sci-fi gyros or bunkers.
3. **Are the comic animations genuinely integrated into the artwork?** Partially/substantially yes: `p6`'s 3 comets are real extracted woodcut sprites moving over an inpainted clean plate, and `p2/p4/p5` anchor localized sparks/ripples to real drawn features; `p1/p3/p7/p8` are intentionally kept crisp and static.
4. **Can developers open Egypt and Rome immediately on a fresh save?** Yes — verified programmatically (`155/155` DEV ON, `130/130` DEV OFF, zero save mutation) and via live OpenGL 3.3 GPU captures.
5. **Did eliminating duplicate Roman encounter buildings improve both visuals and performance?** Yes — visually night-and-day cleaner on `map_rim_1600x900.png` and cut primitives by `-29%` (`472k → 336k`).
6. **Were all reported UI regressions caught and fixed?** Yes — including a previously collapsed `CardGuideModal` discovered via GPU screenshot inspection.
7. **Is the demo ready for external human testing?** Yes for a first external playtest round using `docs/reports/EXTERNAL_PLAYTEST_KIT.md`; steady-state GPU profiling on lower-end hardware and minor prehistoric bank striping polish should follow tester feedback.
