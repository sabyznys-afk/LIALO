# LIALO — Phase 8 Human Playtest Roadmap & Power-Card Flagship Overhaul

> **Status:** `BATCH 1 (P0: P8-01..03), BATCH A (P8-23..25, P8-27, P8-30), BATCH B (P8-26, P8-28, P8-29, P8-31, P8-32), & COMICS/WATERFALL (P8-13, P8-22, P8-06) IMPLEMENTED, AUTOMATED, GPU & EXPORTED DEMO VERIFIED — PENDING HUMAN PLAYTEST` | **`P8-04..05`, `P8-07..09`, `P8-11..12`, `P8-14..15`, `P8-17..21`, `P8-33` NOT STARTED**  
> **Batch 1 Commits:** `867030e` (`P8-01`), `0ade11a` (`P8-02`), `4193109` (`P8-03`) • **Batch A Commits:** `4dab8ae`, `1930781`, `5f42848`, `6e040a9`, `abfbf1c` • **Batch B Commits:** `d8e6f99` (`TD-09`), `6a78464` (`P8-26`), `af47fb3` (`P8-28`), `c61f016` (`P8-29`), `eae2d66` (`P8-31`), `60d529f` (`P8-32`), `9f00249` • **Comics & Waterfall Commits:** `0e5c076`/`9e3804d` (`P8-13`), `f1d0ef6` (`P8-22`), `de042a5` (`P8-06`), `ca161e8` (verifiers/Demo QA) on `feat/ch1-bw-motion-comics`  
> **Source:** Post-Phase 7 Human Playtest Feedback (`feat/ch1-bw-motion-comics`)  
> **Parent Branch:** `feat/ch1-bw-motion-comics` (atop published Phase 7 HEAD `31146e3`)  
> **Renderer Target:** Godot `4.7.2.stable`, `GL Compatibility` (`OpenGL 3.3`), Windows x64 Desktop & Demo  
> **Linked Tracker:** [`TO-DO-LIST.md`](../../TO-DO-LIST.md)

---

## Executive Summary & Status Classification

This document turns the latest human playtest feedback (after Phase 7) into an actionable, deduplicated engineering roadmap. It **strictly separates**:

1. **Completed Work** (Phases 5, 6, and 7 — implemented & verified in headless/GPU suites, pending final human live playtest).
2. **Previously Planned / Deduplicated Work** (existing `P5-*`, `P6-*`, and `P7-*` items cross-referenced rather than duplicated).
3. **Newly Requested Work (`P8-01` through `P8-21`)** — ALL **unchecked / NOT STARTED**, prioritized `P0 → P3`.

> [!IMPORTANT]
> **Power-Card Presentation (`P8-04` + `P8-07`)** is treated as a **flagship dedicated development phase** with its own scalable per-card cinematic architecture — NOT a color-swapped generic VFX template.
>
> **World-Map Expansion (`P8-19`–`P8-21`)** documents destination placement, visual identity, unlock/visibility behavior, and future campaign integration hooks ONLY. Full campaign stories, encounters, and opponent rosters are **intentionally deferred**.

---

## A. Completed Work (Baseline Context — Phases 5, 6 & 7)

Do **not** re-implement or revert the following verified foundations:

| Phase | Key Commits | Completed Deliverables |
|---|---|---|
| **Phase 5** | `efe90ff`, `5258d4b`, `24772df` | 4-tier `GraphicsQuality` (`Low/Medium/High/Ultra`), asset caching & LOD, Obsidian Slate `LialoTheme`, `SUIT_HERALDRY` loading screen (`snake_loading_screen.gd`), B&W opening comic overhaul (`p2–p5` + hand-inked FX), modular 3-era 3D battle arenas (`BattleArenaEnvironment`), RTX 4060 OpenGL 3.3 baseline & report. |
| **Phase 6** | `0d9841f`, `38473f4`, `74754c0`, `4aa28b9` | Loading-screen freeze fix, Ancient Egypt (`antika`) Demo unlock without save mutation, shared `CampaignCameraConfig` zoom caps, `p5` woodcut rework & `p4/p5/p8` loop PNGs, Prehistoric sunny weather + `144×96` terrain relief + irregular boulder bridge abutments + aligned road + banked birds, Rome irregular mountains + `64×84` Mediterranean sea + 22 sunlit drifting clouds, era-specific battle tables, campfire smoke plume + green odor wisps, SFX deduplication. |
| **Phase 7** | `63b2778`, `1461ca0`, `4ee23ff`, `31146e3` | Local merge of `origin/main` (`e49324c`, `ef255ea`) + restoration of Bohemia/Chicago/Rome 360° horizons & sync of `verify_campaign_overhaul.gd` (`214/214 PASS`); `CharacterPresentationState` (`DRAW/REACT/GESTURE`), `CharacterGazeAmbient` (7 gaze targets, no-repeat ambient scheduler), `CharacterMotionProfiles` traits/weights, `CharacterPresenter` skeletal bridge + `SculptedBrow_L/R` facial expressions + Reduced Motion parity, `CombatPresentationDirector` expanded routing (`opponent_thinking`, `change_suit`, `draw_penalty`, `special_card`, `king_action`, `ignis_action`), `OpponentCardChoreographer` (physical multi-stage draw & 8-stage play, zero duplicates), restrained era-specific arena cloth/banner sway. Full report: [`docs/reports/PHASE7_LIVING_OPPONENTS_AND_BATTLE_EXPERIENCE_REPORT.md`](../reports/PHASE7_LIVING_OPPONENTS_AND_BATTLE_EXPERIENCE_REPORT.md). |

---

## B. Previously Planned / Deduplicated Items

Instead of duplicating existing backlog rows in `TO-DO-LIST.md`, overlapping playtest items map cleanly as follows:

| Existing ID | Status | Mapping to Phase 8 |
|---|---|---|
| `P5-12` | Open (`[ ]`) | **Deduplicated into `P8-18`** — smooth non-flickering hover animation on the `"Prehistory of Ukraine"` campaign title (extended beyond first station to cover Obsidian Slate UI title polish). |
| `P5-14` | Open (`[ ]`) | **Extended/superseded in surface visibility by `P8-11`** — Prehistoric grass graininess + ~3× stronger terrain-surface detail readability at normal camera distance while keeping Phase 6 shader improvements. |
| `P5-25` | Open (`[ ]`) | **Subsumed in scope for Power Cards by `P8-04` & `P8-07`** — `P5-25` retains standard card-impact & 2×–4× combo fireworks; Power Card cinematics now belong to the dedicated flagship Phase 8 track. |
| `P6-16` / `P7-11` | Open (`[ ]`) | **Remain open** — full human live playtest walkthroughs of exported Phase 6/7 EXEs are still pending alongside future Phase 8 QA. |
| `P5-26` / `P6-11` | Partial / Done | `P6-11` unlocked rigid-bust sway; **`P8-09`** specifically replaces repetitive whole-body vertical leaning with articulated independent head/neck, arm, and shoulder motion. |

---

## C. Newly Requested Work (`P8-01`–`P8-21` — ALL `NOT STARTED`)

Every task below includes all 10 mandatory planning fields: **Task ID**, **Priority**, **Problem Description**, **Proposed Solution**, **Exact Project Files / Scenes / Systems**, **Dependencies**, **Acceptance Criteria**, **Automated Test Requirements**, **Manual Playtest Steps**, and **Asset Requirements**.

---

### P0 — Critical Testing & Gameplay Blockers

#### `P8-01` — Unlock ALL Demo Campaign Locations (Including Imperial Rome) Without Progression or Save Mutation `[x] DONE (867030e) — Pending Human Playtest`
- **Task ID:** `P8-01`
- **Status:** `IMPLEMENTED & AUTOMATED/GPU VERIFIED` (`867030e`) — `verify_phase8_p0_batch1.gd` + `verify_phase6_stage_b.gd` PASS, fresh Demo EXE exported & 10s smoke-tested (`STDERR_LINES=0`, zero campaign save files created). Human live playtest pending.
- **Priority:** `P0` (Critical Testing Blocker)
- **Problem Description:** In the Demo build (`OS.has_feature("demo")` / `LialoCatalog.is_demo_build()`), Phase 6 (`P6-02`) unlocked `pravek_ua` and `antika` immediately, while Imperial Rome (`rim`) still requires clearing `antika` (`era_cleared["antika"] == true`) in `LialoCatalog.is_demo_era_unlocked()`. Playtesters cannot reach or test Rome without playing through Egypt or using developer CLI flags.
- **Proposed Solution:** Extend Demo-build gating so every era in `DEMO_CAMPAIGN_ORDER` (`["pravek_ua", "antika", "rim"]`) — and every globe-selectable Demo hub — returns `true` when `is_demo_build()` is active, without mutating `SaveStore` (`era_cleared`) and without unlocking non-Demo full-game eras. Update route-state evaluation in `CampaignRouteNetwork` so `pravek_to_antika` and `antika_to_rim` render as `UNLOCKED`/`AVAILABLE` in Demo mode while keeping `is_era_unlocked()` / normal release progression 100% unchanged.
- **Exact Project Files / Scenes / Systems:**
  - `scripts/lialo_catalog.gd` (`DEMO_CAMPAIGN_ORDER`, `is_demo_build()`, `is_demo_era_unlocked()` at line ~1575, `is_era_unlocked()` at line ~1591)
  - `scripts/world/campaign_route_network.gd` (`ROUTE_SPECS`: `pravek_to_antika`, `antika_to_rim`, route/destination state evaluator)
  - `scripts/ui/global_world_globe_3d.gd` (pin clickability / lock badge rendering)
  - `scripts/ui/regional_map_25d.gd` (verify unlocked entry & encounter-card flow)
- **Dependencies:** None (must land first so QA can inspect all 3 Demo campaigns).
- **Acceptance Criteria:**
  - Fresh Demo profile (`era_cleared = {}`) can directly click and enter `pravek_ua`, `antika`, **and** `rim` from the 3D globe.
  - Zero writes to `era_cleared` or player progression occur simply from opening the globe or entering Rome in Demo.
  - Non-Demo / Release mode (`is_demo_build() == false`) still strictly requires sequential progression (`pravek_ua` → `antika` → `rim`).
  - No developer CLI flag (`--dev-unlock-campaigns`) or env var is required.
- **Automated Test Requirements:**
  - Headless test extending `verify_phase6_stage_b.gd` (or new `verify_phase8_p0.gd`) asserting: (a) with `_demo_build_override = 1` and empty profile, `is_demo_era_unlocked` is `true` for `pravek_ua`, `antika`, `rim` and route states are unlocked; (b) `SaveStore` / profile dict remains unmodified; (c) with `_demo_build_override = 0`, `antika` and `rim` remain locked when `era_cleared` is empty; (d) `verify_campaign_overhaul.gd` and `verify_egypt_rome_campaigns.gd` remain `PASS`.
- **Manual Playtest Steps:**
  1. Launch standalone `LIALO_Demo.exe` with a fresh/deleted test profile directory (`LIALO_TEST_PROFILE_DIR`).
  2. Enter Campaign Globe → confirm Prehistoric Ukraine, Ancient Egypt, and Imperial Rome are all selectable without lock badges.
  3. Click Imperial Rome → enter map → start `RIM_01_KONSTANTINOPLE` → enter duel arena.
  4. Exit and inspect save file to confirm `era_cleared` was not altered.
- **Asset Requirements:** None.

---

#### `P8-02` — Fix Intermittent Loading-Screen Rotation/Shifting & Campaign-Entry Visual Glitches `[x] DONE (0ade11a) — Pending Human Playtest`
- **Task ID:** `P8-02`
- **Status:** `IMPLEMENTED & AUTOMATED/GPU VERIFIED` (`0ade11a`) — continuous `ALIGN→DIVE` handoff (`pos_gap=0.00000, look_gap=0.00000`), draw-based centered spinner, delta clamp `<=0.05` + `_error_visible` opacity guard, `RegionalMap25D` zoom-pop removed, overlay overlap guards, 24 transition cycles & 12 resize cycles PASS, 1366/1920/travel-mid GPU screenshots inspected. Human live playtest pending.
- **Priority:** `P0` (Critical Stability / UX Blocker)
- **Problem Description:** During human playtesting, the loading screen (`snake_loading_screen.gd`) intermittently exhibited unexpected rotation/shifting jumps and visual glitches when entering a campaign or transitioning between the 3D globe and regional maps.
- **Proposed Solution:** Trace and eliminate transform/pivot/layout races across `SnakeLoadingScreen`, `SceneLoadingCoordinator`, `GlobeTravelTransition`, `RegionalMap25D`, and `DownpourRoot`. Enforce centered pivot updates on `NOTIFICATION_RESIZED` and every visibility show, reset orbiting suit-emblem phase/transform deterministically on `show_loading()` (no stale delta spikes after synchronous loads), clamp frame `delta` (`minf(delta, 0.05)`), guard against overlapping concurrent transition overlays or double-fades, and defer first visible frame swap until viewport size & camera transform are finalized (`sync_camera_now`).
- **Exact Project Files / Scenes / Systems:**
  - `scripts/ui/snake_loading_screen.gd`
  - `scripts/core/scene_loading_coordinator.gd`
  - `scripts/world/globe_travel_transition.gd`
  - `scripts/ui/regional_map_25d.gd`
  - `scripts/downpour_root.gd`
- **Dependencies:** None.
- **Acceptance Criteria:**
  - 20 consecutive Globe ↔ Regional Map and Map ↔ Battle transitions show zero sudden rotation jumps, off-center shifts, stretched frames, black flashes, or leftover transition overlays.
  - Orbiting suit emblems remain centered around the emblem ring across `1366×768`, `1920×1080`, and ultrawide viewports.
  - Large frame-time hitches during resource commit do not cause emblem angle teleports.
- **Automated Test Requirements:**
  - Headless soak test cycling `SnakeLoadingScreen` show/update/hide with simulated `delta = 0.5` spikes and resize events, asserting finite centered pivots, monotonic clamped emblem angles, zero stale nodes, and clean state reset.
  - OpenGL 3.3 GPU frame-burst capture across Globe → `pravek_ua`, Globe → `antika`, Globe → `rim`, and Map → Battle verifying zero shifted/rotated/blank frames.
- **Manual Playtest Steps:**
  1. Launch `LIALO_Demo.exe` at `1920×1080` and `1366×768`.
  2. Enter and exit Prehistoric Ukraine, Egypt, and Rome repeatedly (10+ cycles).
  3. Watch the loading ring and campaign entry for any tilt, jump, offset, or flash.
  4. Enter a duel from each era and return to the map.
- **Asset Requirements:** None.

---

#### `P8-03` — Audit & Fix All Floating Objects on the Prehistoric Ukraine Campaign Map `[x] DONE (4193109) — Pending Human Playtest`
- **Task ID:** `P8-03`
- **Status:** `IMPLEMENTED & AUTOMATED/GPU VERIFIED` (`4193109`) — pad-order fix, GLB local AABB pivot normalization, footprint slope grounding, bridge rocks & ramp sills, 8-sample horizon crag burying; `verify_phase8_p0_batch1.gd` audited `checked=737, exempt=41, floating_count=0`, 9 OpenGL 3.3 RTX 4060 screenshots visually inspected (including low-angle `PRV_04_FOREST_EDGE`, `PRV_03_IVORY_TRIAL`, and bridge rocks). Human live playtest pending.
- **Priority:** `P0` (Critical Visual / World Integrity Blocker)
- **Problem Description:** Following the Phase 6 terrain relief increase (`144×96`, `span=14.21`), multiple props, trees, boulders, structures, and/or encounter vignettes across the Prehistoric Ukraine map (`pravek_ua`) float above the sloped terrain surface or clip unevenly.
- **Proposed Solution:** Perform a deterministic automated & visual grounding audit over every child node and `MultiMeshInstance3D` transform placed in `pravek_ua`. Ensure every placed prop/vignette/building queries the exact final sculpted terrain height (`_sample_terrain_h("pravek_ua", x, z)`), computes footprint min-corner height (sampling center + 4 bounding corners for wide meshes), applies an embedded grounding skirt/sink offset (`min_corner_y - sink`), and respects road/river clearance masks.
- **Exact Project Files / Scenes / Systems:**
  - `scripts/ui/regional_env_diorama_25d.gd` (`_build_pravek_world`, `_sample_terrain_h`, `_spawn_encounter_vignette`)
  - `scripts/world/campaign_biome_populator.gd`
  - `scripts/world/encounter_location_3d.gd`
  - `scripts/world/regional_river_bridge_builder.gd`
  - `scripts/campaign/campaign_encounter_atlas.gd` (`PRV_01`..`PRV_05`)
- **Dependencies:** Coordinate with `P8-12` (building removal) and `P8-15` (stop 4 levitation fix).
- **Acceptance Criteria:**
  - Zero `MultiMesh` instances or `EncounterLocation3D` / building props have `base_y > terrain_h(x, z) + 0.06` across the entire playable `pravek_ua` map.
  - All structures sit flush into slopes via buried skirt/corner-min placement with zero daylight gaps beneath bases from low-angle side cameras.
  - Automated grounding audit logs `floating_count = 0`.
- **Automated Test Requirements:**
  - Headless script iterating every `Node3D` prop and `MultiMesh` instance transform inside `pravek_ua`, comparing world AABB bottom against `_sample_terrain_h("pravek_ua", x, z)` across center and footprint corners; fail if any object floats above tolerance.
  - Low-angle OpenGL 3.3 verification screenshots around each stop and slope zone.
- **Manual Playtest Steps:**
  1. Open Prehistoric Ukraine map in `LIALO_Demo.exe`.
  2. Pan across the steppe, river crossing, slopes, northern ridge foot, and all 5 encounter stops.
  3. Confirm no trees, rocks, fences, tents, huts, or markers visibly hover or cast detached shadows.
- **Asset Requirements:** None (optional skirt geometry adjustments only if an imported GLB pivot is off-bottom).

---

#### `P8-04` — Flagship Power-Card Presentation System Overhaul (Dedicated Phase Architecture)
- **Task ID:** `P8-04`
- **Priority:** `P0` (Major Gameplay Presentation Priority — Own Development Phase)
- **Problem Description:** Current Power-Card presentation (`power_card_vfx_showcase.gd` is 4,243 lines with 4 hardwired flagship cards: `SPEC_STORM`, `SPEC_VAMPIRE`, `SPEC_PHOENIX`, `SPEC_CHRONOS`) is tightly coupled, does not provide a clean scalable registry for all 20 Power Cards (`15` core + `5` era), and cannot uniformly choreograph dynamic camera moves, opponent facial reactions, and cancel-safe arena-wide environmental takeovers.
- **Proposed Solution:** Architect a modular, data-driven **Power-Card Cinematic Pipeline** as its own dedicated development phase:
  - Define a `PowerCardCinematicSpec` registry mapping each `card_id` → camera keyframes, focal target, opponent reaction cue, arena environment FX preset, audio cues, duration, and safe cancel/skip policy.
  - Decouple camera ownership cleanly via a priority lock over `CameraRecoilSpring` / battle camera with guaranteed smooth restore on completion, skip, interrupt, or scene teardown.
  - Guarantee authoritative gameplay separation: card effect resolution in `BattleRulesEngine`/`ScoringEngine` never stalls, duplicates, or corrupts if the player cancels/skips a cinematic or Reduced Motion is enabled.
  - Keep OpenGL 3.3 Compatibility budget (`<= 8` active lights, zero Vulkan-only features).
- **Exact Project Files / Scenes / Systems:**
  - `scripts/battle/power_card_vfx_showcase.gd`
  - `scripts/battle/tavern_reality_shift.gd`
  - `scripts/battle/bankai_fx.gd`
  - `scripts/battle_table_3d.gd`
  - `scripts/presentation/combat_presentation_director.gd`
  - `scripts/core/camera_recoil_spring.gd`
  - *(Proposed new cohesive seam)* `scripts/battle/power_card_cinematic_director.gd` + per-card spec resource/data table
- **Dependencies:** None (blocks `P8-07`).
- **Acceptance Criteria:**
  - Every Power Card resolves through a single unified cinematic dispatcher with a clean Reduced Motion / instant-skip path.
  - Camera always returns smoothly to the exact pre-cinematic transform (`eps < 0.01`) after normal completion, forced cancel, or early match end.
  - Zero duplicate VFX nodes, leaked lights, or stuck arena fog/tint overrides after cancellation.
  - Gameplay state (hand count, score, HP, turn order) is identical whether cinematic plays in full, is skipped mid-flight, or runs under Reduced Motion.
- **Automated Test Requirements:**
  - Headless state-machine test verifying: registry coverage for all 20 Power Cards, deterministic cancel at `0% / 25% / 50% / 90%` progress, camera transform restoration, arena tint/fog rollback, Reduced Motion fast-path, and match-end interruption safety.
  - Regression: `verify_power_and_relic_animations.gd`, `verify_phase7_living_opponents.gd`, `verify_ci_headless.gd`.
- **Manual Playtest Steps:**
  1. Trigger multiple Power Cards during duels in Prehistoric Ukraine, Egypt, and Rome.
  2. Test both full playback and mid-animation skip/cancel (click/Space/Esc) and Reduced Motion toggle.
  3. Confirm smooth camera return, intact turn order, and clean lighting/fog reset afterward.
- **Asset Requirements:** Architecture phase requires no new art; coordinates asset needs for `P8-07`.

---

### P1 — Major Gameplay Presentation

#### `P8-05` — Cinematic Campaign-Entry Transition Before Opening Comic
- **Task ID:** `P8-05`
- **Priority:** `P1`
- **Problem Description:** Entering a campaign from the lobby/globe jumps too abruptly into the opening comic sequence without a deliberate cinematic bridge that establishes mood, pacing, and visual continuity.
- **Proposed Solution:** Add a short (`~1.2–2.0s`), skippable cinematic campaign-entry bridge before `ComicCutscenePlayer` opens: fade/veil in Obsidian Slate atmosphere, subtle camera settle/drift or animated heraldic title emblem, synchronized ambient/audio swell on `GameAudio`, then cross-dissolve seamlessly into Panel 1 of the opening comic. Respect Reduced Motion (instant short cross-fade).
- **Exact Project Files / Scenes / Systems:**
  - `scripts/downpour_root.gd`
  - `scripts/world/globe_travel_transition.gd`
  - `scripts/ui/comic_cutscene_player.gd`
  - `scripts/ui/snake_loading_screen.gd`
  - `scripts/ui/lialo_theme.gd`
- **Dependencies:** `P8-02` (loading/transition stability).
- **Acceptance Criteria:**
  - No hard cut or flash frame between Start/Campaign button, loading handoff, and opening comic Panel 1.
  - Click/Space/Esc skips the bridge smoothly without locking input or muting comic BGM.
  - Audio cross-fades cleanly without clipping or overlapping lobby music.
- **Automated Test Requirements:**
  - Headless transition lifecycle test confirming state progression `entry_bridge → comic_panel_1`, skip handling, Reduced Motion short-path, and zero orphaned overlays.
- **Manual Playtest Steps:**
  1. Launch `LIALO_Demo.exe` with a fresh profile and start the campaign.
  2. Observe the transition from lobby into opening comic Panel 1 (timing, audio swell, fade quality).
  3. Restart and test skipping immediately during the transition.
- **Asset Requirements:** Reuse existing Obsidian Slate theme, `LIALO` emblem, and `SuitIdentityRegistry` icons; optional subtle monochrome ink vignette texture if needed.

---

#### `P8-06` — Replace Falling Snow in Opening Comic Final Frame (`p8`) with Breeze/Wind Effect
- **Task ID:** `P8-06`
- **Priority:** `P1`
- **Problem Description:** The final panel of the opening comic (`p8`) currently uses falling snow loop frames (`p8_loop_00..23.png`), which does not match the artistic intent requested in the latest human playtest — a subtle atmospheric breeze/wind fits the illustration far better.
- **Proposed Solution:** Replace the falling-snow synthesis in `p8` with a seamless looping monochrome woodcut-matched **breeze/wind** animation integrated directly into the illustrated frame (gentle horizontal wind streaks, soft drifting air currents, subtle swaying cloak/grass/dust wisps consistent with the B&W ink style — no detached overlay artifacts and no snow dots). Regenerate `p8_loop_00..23.png` and `p8_loop_meta.json` locally using `tools/process_phase6_comic_animation.py`. Preserve the approved base `p8` artwork itself unchanged.
- **Exact Project Files / Scenes / Systems:**
  - `assets/story/comics/COMIC_GLOBAL_OPENING/anim_layers/p8_loop_00.png` .. `p8_loop_23.png`
  - `assets/story/comics/COMIC_GLOBAL_OPENING/anim_layers/p8_loop_meta.json`
  - `tools/process_phase6_comic_animation.py`
  - `scripts/ui/comic_cutscene_player.gd`
- **Dependencies:** None.
- **Acceptance Criteria:**
  - Falling snow particles are completely removed from `p8`.
  - Replacement breeze/wind visibly moves laterally/organically across the illustrated scene with pure B&W ink aesthetics.
  - Seamless loop (`frame 23 → frame 0` shows no pop/flicker); underlying artwork stays crisp and stable.
  - `p1–p7` and comic audio/timing remain unaffected.
- **Automated Test Requirements:**
  - Update/run `verify_global_opening_cinema.gd` and loop-seam diff check confirming 24 valid pure-grayscale PNGs, valid `p8_loop_meta.json`, and smooth frame-to-frame luminance delta.
- **Manual Playtest Steps:**
  1. Play the opening comic through to Panel 8 in `LIALO_Demo.exe`.
  2. Watch 3 full loops of Panel 8 to verify natural breeze/wind motion, zero snow, and zero loop seam pops.
- **Asset Requirements:** Local procedural frame generation via Python (`process_phase6_comic_animation.py`) — **zero paid generation credits**.
- **Status Note (2026-12-23):** Implemented in `de042a5`: regenerated 24 seamless pure-monochrome wind frames (`p8_loop_00..23.png`, `14 fps`, `fx_type: "wind"`, `snow_removed: true`, `max_chroma=0`, `avg_adj_MAE=1.687`, `seam_MAE=1.621`, `ratio=0.96`). Verified in `verify_global_opening_cinema.gd` (`121/121`, Reduced Motion locks frame `0`), RTX 4060 GPU captures, and live exported `LIALO_Demo.exe` (`ca161e8`, `STDERR_LINES=0`). Human playtest pending.

---

#### `P8-07` — Bespoke Per-Card Power-Card Cinematics (Camera, Facial Reactions & Arena Takeover)
- **Task ID:** `P8-07`
- **Priority:** `P1` (Flagship Feature)
- **Problem Description:** Power Cards must feel like unforgettable, signature moments connected directly to each card's gameplay mechanic — not one generic table animation recolored across cards.
- **Proposed Solution:** Using the `P8-04` pipeline, author distinct, mechanic-driven cinematic performances for Power Cards featuring:
  - Dynamic camera angles, dramatic zooms, and hero/card close-ups.
  - Synchronized opponent facial reactions (`SculptedBrow_L/R`, gaze, shock/anger/awe via `CharacterPresenter`) and character-specific body animations.
  - Environmental effects extending **beyond the table** into the surrounding arena (e.g., card-stealing arcs pulled across the table, cards visibly received/summoned into hand, **freezing the entire surrounding environment/arena lighting & frost haze** for freeze/Chronos-type effects, storm strikes rattling the arena sky/walls, crimson siphons crossing the camp).
  - Smooth damped camera return to standard battle framing.
  - Safe skip/cancellation without breaking card resolution, turn ownership, or table state.
- **Exact Project Files / Scenes / Systems:**
  - `scripts/battle/power_card_vfx_showcase.gd`
  - `scripts/battle/tavern_reality_shift.gd`
  - `scripts/battle/battle_arena_environment.gd`
  - `scripts/presentation/character_presenter.gd`
  - `scripts/presentation/combat_presentation_director.gd`
  - `scripts/battle_table_3d.gd`
  - `assets/models/power_heroes/` (existing hero GLBs: `power_vampire_chalice.glb`, `power_storm_spear.glb`, `power_ash_phoenix.glb`, `power_chronos_astrolabe.glb`, etc.)
- **Dependencies:** `P8-04` (flagship cinematic architecture).
- **Acceptance Criteria:**
  - Distinct cinematic sequences for core archetype Power Cards (steal, receive/draw, freeze environment, storm/burn, drain, mirror/shield) — visibly unique in camera path, arena effect, and opponent reaction (not color-swaps).
  - Environmental takeover clearly extends outside the table bounds and cleanly reverses when finished.
  - Opponent reacts visibly during impact beats (using `P8-09` articulated rig improvements where available).
  - OpenGL 3.3 `1080p High` performance remains responsive with no shader-compile stall after prewarm.
- **Automated Test Requirements:**
  - Per-archetype GPU screenshot sequence captures (intro angle, peak environmental effect beyond table, opponent reaction beat, settled return frame).
  - Headless verification asserting unique cinematic spec IDs, non-duplicate card transfers, and full arena FX rollback on completion & cancel.
- **Manual Playtest Steps:**
  1. Play Power Cards covering stealing, receiving, freezing, storm, drain, and shield in Prehistoric, Egypt, and Rome arenas.
  2. Verify camera drama, opponent reaction readability, arena-wide effects, audio sync, and smooth return to normal play.
- **Asset Requirements:** Reuse existing `assets/models/power_heroes/*.glb` and hand-drawn shaders first; audit any missing hero prop/audio stems before proposing paid assets (none authorized without approval).

---

#### `P8-08` — Distinct Visual Identities & Silhouettes for Mage, Thief & Knight Card Classes
- **Task ID:** `P8-08`
- **Priority:** `P1`
- **Problem Description:** Cards of the `MAGE`, `THIEF`, and `KNIGHT` editions/classes are not instantly distinguishable at a glance by silhouette and visual identity on the 3D battle table and in the Deck Builder.
- **Proposed Solution:** Give each class an unmistakable visual language combining silhouette framing, crest/emblem iconography, corner motif, and restrained shader halo treatment (while preserving standard Prší suit/rank readability and LIALO's Woodcut Renaissance palette):
  - **Mage:** Arcane arched/pointed crest, sigil corners, cool astral/indigo-ink shimmer.
  - **Thief:** Sharp asymmetric notched/dagger silhouette motif, sleek dark bronze/emerald accents, angled corner cuts.
  - **Knight:** Heavy heraldic heater-shield crest, riveted antique-iron/crimson-gold border geometry.
  Ensure consistency across 3D table cards (`_build_3d_card_node`), hover zoom, and `DeckBuilderPanel` cards.
- **Exact Project Files / Scenes / Systems:**
  - `scripts/lialo_catalog.gd` (`edition`: `MAGE`, `THIEF`, `KNIGHT`, `MERCHANT`, `NORMAL`)
  - `shaders/card_class_halo.gdshader`
  - `scripts/battle_table_3d.gd` (`_build_3d_card_node` at line ~5381)
  - `scripts/ui/deck_builder_panel.gd`
  - `assets/cards/`, `assets/ui/`
- **Dependencies:** None.
- **Acceptance Criteria:**
  - In grayscale/silhouette inspection at normal battle distance (`1366×768` & `1920×1080`), players can reliably tell Mage, Thief, and Knight apart without reading tooltip text.
  - Suit and rank readability are NOT degraded.
  - Visual identity matches between 3D battle cards and 2D Deck Builder UI.
- **Automated Test Requirements:**
  - GPU side-by-side contact-sheet capture of Mage, Thief, Knight, Merchant, and Normal cards (color + grayscale readability check) on table and in `DeckBuilderPanel`.
  - Headless assertion that every edition maps to a distinct frame/crest/halo configuration.
- **Manual Playtest Steps:**
  1. Open Deck Builder and inspect Mage, Thief, and Knight cards side by side.
  2. Start a Practice Duel with a mixed deck and verify instant class recognition in hand and on the discard pile.
- **Asset Requirements:** Woodcut-ink silhouette frame overlays / class crest icons (local vector/Blender/ink workflow; zero AI pseudo-text; follow `ART_DIRECTION_MASTER.md`).

---

#### `P8-09` — Articulated Independent Head/Neck, Arm & Shoulder Movement for Opponents
- **Task ID:** `P8-09`
- **Priority:** `P1`
- **Problem Description:** Phase 7 significantly improved living opponent behavior, timing, and multi-part brow/arm articulation (`opp_*.glb`). However, the single-mesh Krea rigid-bust GLBs (`assets/models/opponents/prv_*.glb`, `rim_*.glb`) still share one `TorsoPivot`, so idle breathing/thinking/reactions can read as repetitive whole-body vertical leaning instead of independent head/neck, shoulder, and arm motion.
- **Proposed Solution:** Upgrade the opponent rigging & presenter pipeline so campaign opponents gain genuinely independent upper-body articulation:
  - Audit and split/rig priority Demo opponent meshes (`prv_*`, `rim_*`) into articulated head/neck, torso, shoulder, and upper/forearm pivot groups (or clean `Skeleton3D` weights where practical) while maintaining the existing `multipivot` interface and safe fallback in `CharacterPresenter`.
  - Replace repetitive whole-body vertical lean sine waves with decoupled layered phases: breathing chest lift, subtle independent shoulder roll, asynchronous head/neck gaze tracking, and purposeful arm/hand gestures.
  - Preserve Reduced Motion parity and Phase 7's `OpponentCardChoreographer` hand-ownership contracts.
- **Exact Project Files / Scenes / Systems:**
  - `scripts/presentation/character_presenter.gd`
  - `scripts/battle/character_motion_profiles.gd`
  - `scripts/battle/character_rig_3d.gd`
  - `scripts/battle/character_renaissance_rig.gd`
  - `assets/models/opponents/prv_*.glb` & `assets/models/opponents/rim_*.glb`
- **Dependencies:** Builds directly on Phase 7 (`CharacterPresenter`, `CharacterGazeAmbient`, `OpponentCardChoreographer`).
- **Acceptance Criteria:**
  - Primary Prehistoric and Roman opponents visibly move head/neck independently from torso and articulate shoulders/arms during idle, thinking, draw, play, and reactions (no repetitive whole-body teetering).
  - Zero mesh tearing/seams visible at normal battle camera distance.
  - `verify_phase7_living_opponents.gd` passes with zero regressions.
- **Automated Test Requirements:**
  - Headless assertion checking non-zero independent delta transforms for head/neck vs torso vs arm pivots during idle, thinking, and play states on Prehistoric, Egypt, and Rome opponents.
  - Multi-frame GPU motion-sequence strip comparison (idle → think → draw → play → react).
- **Manual Playtest Steps:**
  1. Watch Prehistoric (`prv_steppe_scout`), Egypt (`antika_khaemwaset`), and Rome (`rim_flavius`) opponents during idle for 15+ seconds each.
  2. Confirm natural decoupled head, shoulder, and arm movement rather than full-body rocking.
- **Asset Requirements:** Local Blender mesh separation / pivot rigging of existing `prv_*.glb` and `rim_*.glb` (zero paid external generation credits; preserve original GLB backups in `art_src/`).

---

### P2 — Campaign Map, Prehistoric Duel Arena & UI Improvements

#### `P8-10` — Reduce Prehistoric Ukraine Camera Max Zoom-In (~50% or Less)
- **Task ID:** `P8-10`
- **Priority:** `P2`
- **Problem Description:** Even after Phase 6's `CampaignCameraConfig` pass, `pravek_ua` still allows zooming too close (`min_zoom = 0.36`, `default_zoom = 0.54`, `max_zoom = 0.78`), exposing close-up terrain/prop imperfections that should stay viewed from a cinematic strategic distance.
- **Proposed Solution:** Cut the zoom-in range of `pravek_ua` roughly in half or less in `CampaignCameraConfig` (e.g., narrow `max_zoom` from `0.78` down to `~0.54–0.58`, adjust `default_zoom` / `min_cam_y` / `min_terrain_clearance` accordingly while preserving comfortable zoom-out overview and smooth lerp transitions). Confirm camera never clips hills or northern massif.
- **Exact Project Files / Scenes / Systems:**
  - `scripts/world/campaign_camera_config.gd` (`ERA_CAMERA_CONFIGS["pravek_ua"]` lines 9–16)
  - `scripts/ui/regional_env_diorama_25d.gd` (`_apply_camera_transform`)
- **Dependencies:** None.
- **Acceptance Criteria:**
  - Maximum allowed zoom-in distance on `pravek_ua` is reduced to ≤ 50% of the prior zoom-in allowance above default/overview.
  - All 5 encounter landmarks remain easily clickable and readable at both default and max zoom.
  - Smooth zoom transitions with zero terrain clipping.
- **Automated Test Requirements:**
  - Assert new `pravek_ua` `max_zoom` and clearance floor in headless camera bounds test; update `verify_phase6_stage_b.gd` threshold only where intentionally tightened.
  - GPU screenshots at `min_zoom`, `default_zoom`, and `max_zoom`.
- **Manual Playtest Steps:**
  1. Enter Prehistoric Ukraine map, scroll fully out and fully in.
  2. Verify zoom feels deliberate and cinematic without exposing awkward close-up detail.
- **Asset Requirements:** None.

---

#### `P8-11` — Boost Prehistoric Ukraine Terrain-Surface Detail Visibility (~3× Stronger)
- **Task ID:** `P8-11` *(extends/supersedes `P5-14` surface visibility)*
- **Priority:** `P2`
- **Problem Description:** At the normal strategic camera distance on Prehistoric Ukraine, terrain surface detail (grass, soil, strata, steppe micro-relief, cross-hatching ink grain) reads too softly/uniformly and loses crisp texture definition.
- **Proposed Solution:** Strengthen surface detail readability roughly **3×** at strategic camera distance by tuning macro/micro triplanar blend weights, normal strength (`normal_strength`), albedo micro-contrast, slope-rock transitions, and ink/grain scaling in `shaders/campaign_terrain_3d.gdshader` and `pravek_ua` material bindings — **preserving** Phase 6's existing sunny lighting, domain-warped relief, and good shader improvements. Avoid shimmering/aliasing via proper mipmaps & anisotropic filtering.
- **Exact Project Files / Scenes / Systems:**
  - `shaders/campaign_terrain_3d.gdshader`
  - `scripts/ui/regional_env_diorama_25d.gd` (Prehistoric terrain material params)
  - `assets/textures/regional_env/` *(verify mipmaps/anisotropy only)*
- **Dependencies:** `P8-10` (evaluate detail visibility at the final tightened camera distance).
- **Acceptance Criteria:**
  - Surface strata, steppe grass tufts, mud/dirt variation, and rock slopes read distinctly (~3× clearer contrast/frequency balance) at default & min zoom.
  - Zero distracting high-frequency moiré or pixel shimmering during camera pan/zoom.
  - Existing Phase 6 lighting/shadow-acne improvements remain intact.
- **Automated Test Requirements:**
  - Before/after OpenGL 3.3 GPU screenshots at `default_zoom` and `min_zoom`, plus shader compile check in headless/compatibility mode.
- **Manual Playtest Steps:**
  1. Pan and zoom smoothly across Prehistoric Ukraine.
  2. Confirm crisp, painterly terrain texture at strategic distance without noisy shimmering.
- **Asset Requirements:** None expected (reuse existing PBR/woodcut terrain maps with mipmaps & anisotropy).

---

#### `P8-12` — Remove Out-of-Place Building on Prehistoric Ukraine Map
- **Task ID:** `P8-12`
- **Priority:** `P2`
- **Problem Description:** Human playtesting identified an out-of-place building on the Prehistoric Ukraine map (`pravek_ua`) that breaks historical immersion and visual consistency with the Paleolithic mammoth-steppe camp aesthetic.
- **Proposed Solution:** Audit every building/kit spawned across `pravek_ua` (`regional_env_diorama_25d.gd`, `campaign_biome_populator.gd`, `encounter_location_3d.gd`, and `assets/campaigns/pravek_ua/environment/buildings/`), confirm the exact offending mesh/instance from playtest captures/user confirmation, remove or replace it with a historically authentic Paleolithic element, and verify no broken references remain.
- **Exact Project Files / Scenes / Systems:**
  - `scripts/ui/regional_env_diorama_25d.gd`
  - `scripts/world/campaign_biome_populator.gd`
  - `scripts/world/encounter_location_3d.gd`
  - `scripts/campaign/campaign_encounter_atlas.gd`
  - `assets/campaigns/pravek_ua/environment/buildings/`
- **Dependencies:** Pairs cleanly with `P8-03` (grounding audit).
- **Acceptance Criteria:**
  - The out-of-place building no longer spawns anywhere on `pravek_ua`.
  - No empty floating marker or broken road endpoint is left behind.
  - No missing resource warnings appear in Godot console.
- **Automated Test Requirements:**
  - Scene-tree node listing assertion on `pravek_ua` verifying only approved Paleolithic building archetypes exist; run `verify_phase6_stage_c.gd`.
- **Manual Playtest Steps:**
  1. Inspect all regions and encounter stops of Prehistoric Ukraine in `LIALO_Demo.exe`.
  2. Confirm the offending building is gone and the surrounding terrain looks natural.
- **Asset Requirements:** None (removal, or reuse existing `pravek_ua` rock/camp props if fill is needed).

---

#### `P8-13` — Natural Prehistoric Ukraine River Entry & Exit (Waterfall or Seamless Continuation)
- **Task ID:** `P8-13`
- **Priority:** `P2`
- **Problem Description:** The Desna river on the Prehistoric Ukraine map currently ends or meets map edges abruptly rather than entering and exiting the landscape naturally.
- **Proposed Solution:** Shape the upstream and downstream river terminations so the river either emerges from a rocky northern gorge waterfall/spring basin and exits seamlessly off-screen/around a canyon bend beyond the camera frustum at min zoom, matching terrain height and river water shader foam/flow direction.
- **Exact Project Files / Scenes / Systems:**
  - `scripts/world/regional_river_bridge_builder.gd`
  - `scripts/ui/regional_env_diorama_25d.gd` (`_build_river_band`, `_build_pravek_world`)
  - `shaders/` (existing water/river shaders — keep OpenGL 3.3 compatible)
- **Dependencies:** `P8-10` (verify invisibility of river ends at final `min_zoom`).
- **Acceptance Criteria:**
  - At both `min_zoom` and `default_zoom` across full pan limits, neither river end terminates in a flat clipped quad or floating edge.
  - Waterfall/headwater rocks and foam (if used) sit flush with terrain with zero gaps.
  - Existing aligned bridge crossing & boulder abutments remain intact.
- **Automated Test Requirements:**
  - GPU screenshots specifically framing the northern river entry and southern river exit at `min_zoom` and max pan.
  - Verify `verify_phase6_stage_c.gd` bridge & terrain checks remain `PASS`.
- **Manual Playtest Steps:**
  1. Zoom all the way out on Prehistoric Ukraine and pan north/south along the river.
  2. Confirm both ends read as natural landscape continuation or grounded waterfall/gorge.
- **Asset Requirements:** Reuse existing rock/cliff meshes and river foam shader; optional lightweight waterfall ribbon mesh (OpenGL 3.3 safe, zero extra lights).
- **Status Note (2026-12-23):** Implemented in `0e5c076` + `9e3804d` (excluded `PrehistoricRiverWaterfall` from `MeshBatchHelper` static batching): sculpted elevated northern highland stream (`UpperRiverStream`), parabolic animated waterfall (`WaterfallCascade` + `WaterfallSideStream`), concentric plunge foam (`WaterfallPlungeFoam`, `min_y=-0.460m`), feathered mist, real GLB boulders (`zero SphereMesh`), and SE canyon exit (`z_max=58.89m`, `delta=5.83m`). Preserved `P8-25` bridge flush (`0.030m` / `0.025m`) and `floating_count=0` (`741` checked). Verified via `verify_phase8_comics_and_waterfall.gd` (`19/19`), `verify_phase8_p0_batch1.gd` (`30/30`), RTX 4060 captures, and live exported `LIALO_Demo.exe` (`ca161e8`). Human playtest pending.

---

#### `P8-14` — Differentiate Prehistoric Stops 2 & 3 (`PRV_02`, `PRV_03`) from Stop 1 (`PRV_01`)
- **Task ID:** `P8-14`
- **Priority:** `P2`
- **Problem Description:** Campaign stops 2 (`PRV_02_RIVER_CROSSING` — Desna Timber Crossing) and 3 (`PRV_03_IVORY_TRIAL` — Cracked Tusk Clearing) visually read as copies of stop 1 (`PRV_01_STEPPE_THRESHOLD` — Mammoth Steppe) instead of having distinct textures, silhouettes, and environmental storytelling.
- **Proposed Solution:** Give stops 2 and 3 bespoke material tinting/texture differentiation, unique landmark props, and silhouette variation matching their atlas metadata:
  - `PRV_02_RIVER_CROSSING`: wet darkened timber, mossy river stones, reed/ford stakes, toll rack & canoe/fishing gear.
  - `PRV_03_IVORY_TRIAL`: pale carved mammoth-tusk arch, cracked sparking tusk relic plinth, cleared ash-circle ring & bone totems.
  Keep `PRV_01_STEPPE_THRESHOLD` intact as the familiar mammoth-hide camp threshold.
- **Exact Project Files / Scenes / Systems:**
  - `scripts/campaign/campaign_encounter_atlas.gd` (`PRV_01_STEPPE_THRESHOLD`, `PRV_02_RIVER_CROSSING`, `PRV_03_IVORY_TRIAL`)
  - `scripts/world/encounter_location_3d.gd`
  - `scripts/ui/regional_env_diorama_25d.gd`
  - `assets/campaigns/pravek_ua/`
- **Dependencies:** `P8-03` (grounding rules), `P8-12` (remove out-of-place building).
- **Acceptance Criteria:**
  - Stops 1, 2, and 3 are immediately distinguishable by shape, palette/texture, and prop composition in a single side-by-side contact sheet.
  - All 3 stops sit grounded flush on terrain with clickable pin hitboxes aligned to 3D anchors.
- **Automated Test Requirements:**
  - Headless assertion that `PRV_01`, `PRV_02`, and `PRV_03` produce distinct mesh/material fingerprints in `EncounterLocation3D`.
  - GPU close-up & overview screenshots of stops 1, 2, and 3.
- **Manual Playtest Steps:**
  1. Open Prehistoric Ukraine map and inspect stops 1, 2, and 3 consecutively.
  2. Confirm each stop reads like its own memorable landmark matching its hover title & description.
- **Asset Requirements:** Reuse & re-compose existing Paleolithic props/textures first; create lightweight custom bone/tusk/ford prop variants in Blender locally if needed (zero paid credits).

---

#### `P8-15` — Fix Levitating Fourth Prehistoric Campaign Location (`PRV_04_FOREST_EDGE`) *(Pad & skirt fixed by `P8-03` `4193109`; pending separate human confirmation)*
- **Task ID:** `P8-15`
- **Priority:** `P2`
- **Problem Description:** The fourth Prehistoric campaign location (`PRV_04_FOREST_EDGE` — Birch Ridge Outpost) visibly levitates above the terrain on the elevated ridge slope.
- **Proposed Solution:** Snap `PRV_04_FOREST_EDGE` root placement and all child props to the minimum corner terrain elevation under its footprint on `birch_ridge`, add a grounded rocky/timber foundation skirt extending safely below the slope (`-0.6` to `-1.2` depth), and ensure its map pin anchor tracks the corrected 3D world position.
- **Exact Project Files / Scenes / Systems:**
  - `scripts/campaign/campaign_encounter_atlas.gd` (`PRV_04_FOREST_EDGE`, `map_uv = Vector2(0.72, 0.44)`)
  - `scripts/world/encounter_location_3d.gd`
  - `scripts/ui/regional_env_diorama_25d.gd`
- **Dependencies:** `P8-03` (shared grounding audit helper).
- **Acceptance Criteria:**
  - `PRV_04_FOREST_EDGE` sits solidly embedded on Birch Ridge from every camera angle (front, left, right, low elevation) with zero daylight gap underneath.
  - Clicking the pin still launches/opens the contextual card accurately.
- **Automated Test Requirements:**
  - Automated multi-corner terrain clearance check specifically asserting `PRV_04_FOREST_EDGE` AABB bottom ≤ min corner terrain height.
  - Low-angle GPU screenshot proving flush contact.
- **Manual Playtest Steps:**
  1. Pan to stop 4 (`Birch Ridge Outpost`) on Prehistoric Ukraine map and zoom in to max allowed zoom.
  2. Confirm solid grounding with surrounding birch/pine ridge.
- **Asset Requirements:** None (foundation skirt can reuse existing rock/timber materials).

---

#### `P8-16` — Redesign Prehistoric Duel Arena Battle Table as Primitive Rough Logs & Tree Trunks
- **Task ID:** `P8-16`
- **Priority:** `P2`
- **Problem Description:** The Prehistoric duel arena battle table still reads too much like a refined crafted wooden table rather than an authentic Paleolithic surface built from rough logs and tree trunks.
- **Proposed Solution:** Redesign the `pravek_ua` table presentation in `apply_era_table_theme` / `BattleArenaEnvironment` to read clearly as rough split logs, unworked tree-trunk supports, lashings/sinew rope, and raw hide mat inset — keeping the exact playable card grid plane, card dimensions, lighting readability, and preserved campfire/odor effects untouched.
- **Exact Project Files / Scenes / Systems:**
  - `scripts/battle/battle_arena_environment.gd` (`_build_prehistoric_camp`)
  - `scripts/battle_table_3d.gd` (`apply_era_table_theme` at line ~6995)
  - `shaders/table_cloth.gdshader`
- **Dependencies:** None.
- **Acceptance Criteria:**
  - Prehistoric duel table unmistakably reads as primitive rough logs & tree trunks (bark edges, irregular trunk legs, lashed beams).
  - Card placement plane stays perfectly flat/aligned with zero Z-fighting, clipping, or readability loss.
  - Egypt (`antika`) and Rome (`rim`) tables remain completely unaffected.
  - Improved campfire flame/smoke and opponent odor wisps are preserved.
- **Automated Test Requirements:**
  - `verify_phase5_battle_arenas.gd`, `verify_phase6_stage_d.gd`, and `verify_phase7_living_opponents.gd` pass; OpenGL 3.3 GPU screenshots of `pravek_ua` battle arena from gameplay camera.
- **Manual Playtest Steps:**
  1. Start a duel in Prehistoric Ukraine.
  2. Confirm rough-log table silhouette matches the mammoth-bone tent camp and keeps all cards crisp and easy to read.
- **Asset Requirements:** Procedural/Blender rough-log & bark trim meshes + woodcut bark/grain PBR maps (local workflow, zero paid credits).

---

#### `P8-17` — Improve Prehistoric Duel Arena Right-Side Parchment Table/Furnishing & Tent Entrance Gates
- **Task ID:** `P8-17`
- **Priority:** `P2`
- **Problem Description:** Playtesting flagged the right-side parchment table/furnishing and the tent entrance gates in the Prehistoric duel arena as weak visually compared with the improved campfire and opponent atmosphere.
- **Proposed Solution:** Upgrade the right-side furnishing (cruder mammoth-bone/hide side rack or stone slab with lashed fur parchment tools consistent with `pravek_ua`) and replace the entrance gates with richer layered mammoth-tusk / timber pole portal framing, draped stitched hides, and grounded stone bases — keeping protected gameplay clearance (`PROTECTED_MIN`/`PROTECTED_MAX`) clear and preserving the campfire, smoke plume, and green odor wisps.
- **Exact Project Files / Scenes / Systems:**
  - `scripts/battle/battle_arena_environment.gd` (`_build_prehistoric_camp`, `PROTECTED_MIN`/`PROTECTED_MAX`)
  - `scripts/battle_table_3d.gd`
- **Dependencies:** Coordinate visually with `P8-16` (matching rough-log & bone material language).
- **Acceptance Criteria:**
  - Right-side furnishing and entrance gates visibly match the Paleolithic aesthetic and sit grounded flush on the arena floor.
  - Zero intrusion into card play space or HUD elements.
  - Light budget stays `<= 7` total scene lights (OpenGL 3.3 GL Compatibility safe).
  - Improved campfire & green odor wisps remain preserved.
- **Automated Test Requirements:**
  - `verify_phase5_battle_arenas.gd` clearance & light-count assertions + GPU side/gameplay-angle screenshots of `pravek_ua` arena.
- **Manual Playtest Steps:**
  1. Enter a Prehistoric duel and inspect the right-side prop zone and rear tent entrance gates throughout the match.
  2. Confirm improved craft quality and zero HUD overlap at `1366×768` and `1920×1080`.
- **Asset Requirements:** Local Blender/procedural Paleolithic bone, timber & hide prop tweaks (zero paid credits).

---

#### `P8-18` — Polished Hover Animation for `"Prehistory of Ukraine"` Title *(Deduplicated with `P5-12`)*
- **Task ID:** `P8-18` *(deduplicates/supersedes open task `P5-12`)*
- **Priority:** `P2`
- **Problem Description:** Hovering the `"Prehistory of Ukraine"` campaign title (and first station title reveal) lacks a polished, flicker-free animation consistent with the Obsidian Slate `LialoTheme` and `UiMotion` timing hierarchy.
- **Proposed Solution:** Implement a crisp, non-flickering hover animation (smooth reveal / gentle letter-tracking or gold underline sweep + restrained scale/alpha lift via `UiMotion`, zero layout jitter, zero re-trigger flicker on hitbox edges, instant static fallback under Reduced Motion). Route all title text through `LialoI18n` across all 10 locales.
- **Exact Project Files / Scenes / Systems:**
  - `scripts/ui/regional_map_25d.gd`
  - `scripts/ui/campaign_hud_common.gd`
  - `scripts/ui/lialo_theme.gd`
  - `scripts/ui/ui_motion.gd`
- **Dependencies:** None (reuses `P5-07` Obsidian Slate theme).
- **Acceptance Criteria:**
  - Moving the pointer rapidly across the title/first station triggers smooth animation without flickering, text wrapping jumps, or clipped glyphs across all 10 locales.
  - Reduced Motion disables elastic/motion flourishes cleanly.
- **Automated Test Requirements:**
  - Headless hover enter/exit rapid-toggle test checking zero tween leaks and stable bounding rect; `python tools/verify_i18n.py --require-all-10`.
- **Manual Playtest Steps:**
  1. Enter Prehistoric Ukraine map, hover over `"Prehistory of Ukraine"` slowly and rapidly.
  2. Verify smooth, refined Obsidian Slate animation and switch language (e.g., CS/DE/JA) to confirm no clipping.
- **Asset Requirements:** None.

---

### P3 — World-Map Expansion *(Destination Specs Only — Full Campaign Content Deferred)*

> [!NOTE]
> Per roadmap requirements, `P8-19`–`P8-21` define **positioning, visual identity, unlock/visibility behavior, and future campaign integration hooks only**. Do NOT invent full campaign stories, encounters, or bosses yet.

#### `P8-19` — World Globe Destination: **Siberia, Russia** *(Visible Geographical Pin)*
- **Task ID:** `P8-19`
- **Priority:** `P3` (Future World-Map Expansion)
- **Problem Description:** The 3D World Globe (`REGION_GEO_SPECS` currently holds 13 eras) lacks a northern Eurasian destination point representing **Siberia, Russia**.
- **Proposed Solution:** Add a non-playable visible geographical destination entry (`siberia`) to `GeographicLocator.REGION_GEO_SPECS` and globe pin rendering:
  - **Positioning:** Approx. Central/East Siberia plateau (`lat ≈ 62.0° N, lon ≈ 105.0° E`), verified clear of Europe-warped overlaps and existing hub pins.
  - **Visual Identity:** Frost-slate / birch-taiga cold accent (`Color(0.66, 0.78, 0.88)`), woodcut pine/snowflake-seal marker icon consistent with `LialoTheme` — reads distinctly as harsh boreal wilderness.
  - **Unlock / Visibility Behavior:** **Visible** on the globe as a distant sealed / `"Coming Soon"` geographical pin (never blocks current Demo/Campaign progression, not counted in `DEMO_CAMPAIGN_ORDER` or `ERA_ORDER` completion).
  - **Future Campaign Integration Hook:** Optional overland route hook from `pravek_ua` or future Act II/III branch in `CampaignRouteNetwork` (`ROUTE_SPECS`), guarded behind `playable: false` until full campaign content is authored.
- **Exact Project Files / Scenes / Systems:**
  - `scripts/world/geographic_locator.gd` (`REGION_GEO_SPECS`)
  - `scripts/ui/global_world_globe_3d.gd` (`RICH_POPULATED_HUBS`, pin/label rendering)
  - `scripts/world/campaign_route_network.gd` (`ROUTE_SPECS` — optional dormant link hook)
  - `scripts/lialo_catalog.gd` (ensure Demo/ERA progression unaffected)
- **Dependencies:** None (keep `playable: false` until campaign authoring phase).
- **Acceptance Criteria:**
  - Pin renders cleanly on the northern Eurasian landmass at correct warped spherical coordinates without overlapping existing pins.
  - Hover/click displays localized `"Siberia"` / `"Coming Soon"` tooltip (zero errors, does not try to load a missing regional scene).
  - Zero impact on Demo or Chapter 1 progression checks.
- **Automated Test Requirements:**
  - Headless check on `GeographicLocator.REGION_GEO_SPECS` verifying unique coordinates, valid unit-sphere projection, `playable == false`, and `verify_world_globe_3d.gd` + `verify_i18n.py --require-all-10`.
- **Manual Playtest Steps:**
  1. Rotate 3D World Globe to northern Eurasia.
  2. Confirm Siberia pin sits cleanly on land, displays readable tooltip, and cannot soft-lock by entering an empty scene.
- **Asset Requirements:** Small monochrome woodcut pin/medallion icon (optional reuse of existing globe pin shader until campaign art starts).

---

#### `P8-20` — World Globe Destination: **Secret Arctic / Agartha** *(Hidden Lower-Map Location)*
- **Task ID:** `P8-20`
- **Priority:** `P3` (Future World-Map Expansion)
- **Problem Description:** The lower polar area of the existing 3D world map lacks the planned hidden mystery destination (**Secret Arctic / Agartha**) tied to the world's secret lore region.
- **Proposed Solution:** Add a **hidden / secret** destination specification (`agartha_secret`) in the **lower polar area** of the existing world globe:
  - **Positioning:** Lower polar cap / deep southern-polar region of the current world-map projection (`lat ≈ -82.0°` or exact lower-map Agartha landmark coordinate matching the existing globe texture — verify visually on `globe_earth.gdshader` before locking exact `lat/lon`).
  - **Visual Identity:** Subtle pale-silver / muted-cyan ink rune & veiled compass glyph hidden against ice contours; NO loud golden beacon until discovered/unlocked.
  - **Unlock / Visibility Behavior:** **Hidden by default** from normal globe UI and route lines. Revealed only when a future secret discovery flag (`SaveStore` meta/codex flag or secret camera zoom/click easter egg) is met; strictly non-blocking for normal progression and Demo builds.
  - **Future Campaign Integration Hook:** Standalone secret-era ID (`playable: false`) ready to connect to a secret map/Act VI codex hook without altering `ERA_ORDER` or `DEMO_CAMPAIGN_ORDER`.
- **Exact Project Files / Scenes / Systems:**
  - `scripts/world/geographic_locator.gd` (`REGION_GEO_SPECS`)
  - `scripts/ui/global_world_globe_3d.gd` (secret visibility gating & lower-map click/hover handling)
  - `scripts/lialo_catalog.gd` (feature/secret flag schema stub only — no save migration break)
  - `shaders/globe_earth.gdshader` (optional subtle frost/glyph shimmer near lower pole)
- **Dependencies:** None (verify polar warp math in `GeographicLocator` so pin stays well-behaved near `|lat| → 90°`).
- **Acceptance Criteria:**
  - Hidden in default fresh profile (no tooltip clutter or obvious marker spoiling the secret).
  - Becomes inspectable when secret visibility flag is toggled during testing, seated accurately on the lower-map Agartha region.
  - Save compatibility (`SAVE_SCHEMA_VERSION = 3`) remains intact.
- **Automated Test Requirements:**
  - Headless test confirming hidden state on fresh save, safe projection math (no NaN/zero-length normal near pole), revealed state when flag set, and `verify_world_globe_3d.gd`.
- **Manual Playtest Steps:**
  1. Rotate globe downward on a fresh save → confirm secret location stays discreet/hidden.
  2. Toggle secret flag in test harness → confirm marker appears cleanly in the lower Agartha zone with localized mystery label.
- **Asset Requirements:** Subtle monochrome rune/glyph seal icon (no paid generation credits).

---

#### `P8-21` — World Globe Destination: **Moon** *(Orbital Destination Point)*
- **Task ID:** `P8-21`
- **Priority:** `P3` (Future World-Map Expansion)
- **Problem Description:** The world-map experience has no celestial **Moon** destination point to tease long-term expansion beyond terrestrial eras.
- **Proposed Solution:** Add a small orbiting **Moon** 3D sphere destination in the globe viewport space (`global_world_globe_3d.gd`), decoupled cleanly from terrestrial lat/lon pin math:
  - **Positioning:** Off-globe orbital anchor (e.g., upper-right/distant tilted orbital plane clear of UI panels, globe rim, and title header at `1366×768` and `1920×1080`). Gentle slow orbit or subtle tidal rotation (frozen under Reduced Motion).
  - **Visual Identity:** Immediately reads as the **Moon** — cratered monochrome rag-parchment / silver-ash woodcut sphere with directional sunlight terminator matching the globe key light, subtle ink rim halo, and no neon/sci-fi glow.
  - **Unlock / Visibility Behavior:** Visually present as a distant celestial landmark; **locked / non-playable (`playable: false`)** until a future late-game unlock condition is defined (hover shows concise localized `"The Moon"` / `"Locked"` teaser; never interferes with globe drag/zoom or existing campaign pins).
  - **Future Campaign Integration Hook:** Registered celestial destination ID (`moon`) outside terrestrial `ROUTE_SPECS`, exposing a future signal hook on `GlobalWorldGlobe3D` so a later expansion can attach camera fly-to & campaign scene loading cleanly.
- **Exact Project Files / Scenes / Systems:**
  - `scripts/ui/global_world_globe_3d.gd` (orbital Moon node, raycast hover/click, camera framing clearance)
  - `scripts/world/geographic_locator.gd` (optional celestial metadata registry entry)
  - `scripts/lialo_catalog.gd` (keep terrestrial `ERA_ORDER` / `DEMO_CAMPAIGN_ORDER` unchanged)
- **Dependencies:** None (must preserve existing globe visual look — approved invariant).
- **Acceptance Criteria:**
  - Moon visibly orbits/sits cleanly outside the globe silhouette without overlapping HUD buttons, corner title, or globe rim at `1366×768` and `1920×1080`.
  - Immediately recognizable as the Moon (crater shading + lit crescent/terminator).
  - Globe dragging/zooming remains unobstructed; clicking Moon does not crash or load a missing scene.
- **Automated Test Requirements:**
  - Headless bounding/viewport check ensuring Moon node stays clear of terrestrial pin raycasts and `verify_world_globe_3d.gd` passes.
  - GPU screenshots of Globe view at `1366×768` and `1920×1080`.
- **Manual Playtest Steps:**
  1. Open the 3D World Globe and confirm the Moon reads clearly beside Earth without distracting from active hubs.
  2. Drag/zoom the globe around all continents, then hover/click the Moon to verify clean locked tooltip.
- **Asset Requirements:** Low-poly `SphereMesh` + monochrome hand-tinted/cratered Moon albedo & bump texture (public-domain/local procedural texture, OpenGL 3.3 safe, zero paid credits).

---

## Execution Order Summary

1. **Wave 1 (`P0` Unblockers):** `P8-01` `[x]` → `P8-02` `[x]` → `P8-03` `[x]` *(Batch 1 automated/GPU verified — pending human playtest)*
2. **Wave 2 (`P0/P1` Flagship Power Cards):** `P8-04` (architecture) → `P8-07` (bespoke per-card cinematics)
3. **Wave 3 (`P1` Presentation & Character Craft):** `P8-05`, `P8-06`, `P8-08`, `P8-09`
4. **Wave 4 (`P2` Prehistoric Map, Arena & UI Polish):** `P8-10` *(→ `P8-24`)* → `P8-11`, `P8-12`, `P8-13`, `P8-14`, `P8-15`, `P8-16` *(→ `P8-27`)*, `P8-17`, `P8-18`
5. **Wave 5 (`P3` Future World-Map Destinations):** `P8-19`, `P8-20`, `P8-21`

---

## D. Post-Batch-1 Human Playtest Review (`P8-22`–`P8-33`)

> **Added:** 2026-12-23 following human playtest of Batch 1 EXEs (`5d275a6`).  
> **Phased Execution Strategy (§14):**
> - **Batch A (Immediate Visible Defects — `[x]` Implemented & Automated/GPU Verified, Pending Human Playtest):** `P8-23`, `P8-24`, `P8-25`, `P8-27`, `P8-30`
> - **Batch B (Environment & Character Quality — Audited, Awaiting Batch A Sign-Off):** `P8-26`, `P8-28`, `P8-29`, `P8-31`, `P8-32`
> - **Batch C (Major Creative & World Redesign — Proposal/Prototype First):** `P8-22`, `P8-33`
>
> **Deduplication Mapping:**
> - `P8-24` deduplicates & tightens `P8-10` (further Prehistoric zoom-in reduction).
> - `P8-27` deduplicates & elevates `P8-16` to `P0` (real primitive rough-log duel table geometry).
> - `P8-30` deduplicates & elevates `P5-21` (continuous mitered Roman roads + polygonal basalt texture).
> - **Paid Credit Rule:** `$0` spent. No Krea/Magnific/external paid generation credits may be spent without explicit user approval.

---

### `P8-22` — Character-Free Environmental Opening Comic Art Direction *(Implemented, Exported Demo Verified — Pending Human Playtest)*
- **Task ID:** `P8-22`
- **Priority:** `Major Art Direction` (`Batch C` — requires approval of panel-by-panel proposal before replacing artwork)
- **Problem Description:** Current opening comic panels `p2`, `p4`, and `p5` rely on close-up human faces, detailed hands, and a complex riveted clockwork machine. Across panels the inventor's face, beard, and proportions visibly drift (`p2` bearded elder in fur cloak vs `p4` clean-shaven apprentice vs `p5` bearded man holding a hammer), producing uncanny AI anatomy and inconsistent visual storytelling. By contrast, wide environmental panels like `p7_composite.png` (aerial view over parting clouds and tiny silhouettes around mammoth huts) feel cohesive and cinematic.
- **Proposed Solution (Panel-by-Panel Proposal — Awaiting Approval Before Editing Artwork):**

| Panel | Story Beat (`campaign_story_data.gd`) | Current Failure | Proposed Character-Free Composition | Reuse / Rework |
|---|---|---|---|---|
| `p1` (`earth_space`) | Earth was completely fine. | None — approved style reference. | Keep wide monochrome woodcut globe in quiet starfield. | **KEEP AS-IS** |
| `p2` (`time_travel_idea`) | "What if we could mess with time?" | Close-up bearded elder with uncanny hands drafting gears (`p2_composite.png`). | Wide night hilltop vista overlooking a stone terrace where **tiny anonymous hooded silhouettes** gather around a flickering brazier and chalked celestial sundial/astrolabe ring on the ground. Zero close-up faces or tabletop clockwork. | **REWORK** |
| `p3` (`observatory_temple`) | Built an observatory on a mountain ridge. | Inappropriate building silhouette; still references tall interior machine. | Dramatic wide establishing shot of a stark mountain-ridge stone observatory dome backlit by stars and mist, lanterns glowing along a winding path with distant ant-sized figures carrying timber. | **REWORK** |
| `p4` (`machine_active`) | "Flipped the switches... it actually worked." | Clean-shaven worker pulling lever on detailed riveted box (`p4_composite.png`). | Exterior/interior super-wide silhouette shot looking across the observatory courtyard: the dome aperture blazes with a stark radial white light shaft punching into clouds, tiny dark silhouettes recoiling along the parapet. Zero lever close-ups or complex gears. | **REWORK** |
| `p5` (`shockwave_history`) | "Then it didn't. The dial snapped hard..." | Bearded man wincing with hammer beside exploding riveted dial (`p5_composite.png`). | Keep **no foreground human**. Super-wide dramatic woodcut of the mountain observatory dome cracking with radiating ink shockwave rings across the swirling sky and blowing ridge smoke (echoes the approved full-sky composition direction). | **REWORK** |
| `p6` (`particles_scatter`) | Time glitches firing into history. | None — approved wide cosmic scatter. | Keep wide monochrome sky bursting with inked comet streaks. | **KEEP AS-IS** |
| `p7` (`descent_steppe`) | One hit the prehistoric steppe. | None — exemplary environmental storytelling (`p7_composite.png`). | Keep wide cloud-framed aerial steppe view with tiny camp silhouettes and distant mammoth ridge. | **KEEP AS-IS** |
| `p8` (`steppe_arrival`) | Prehistoric Ukraine arrival. | Approved artwork; snow FX swap tracked in `P8-06`. | Keep wide steppe landscape; replace falling snow with subtle breeze/wind motion per `P8-06`. | **KEEP ART** (`P8-06` FX) |

- **Exact Project Files / Scenes / Systems:**
  - `assets/story/comics/COMIC_GLOBAL_OPENING/` (`p2_*`, `p3_*`, `p4_*`, `p5_*` composite/layers)
  - `scripts/campaign/campaign_story_data.gd` (`COMIC_SCENES["COMIC_GLOBAL_OPENING"]`)
  - `scripts/ui/comic_cutscene_player.gd` (layer/loop playback)
- **Dependencies:** User approval of the panel-by-panel proposal above; `P8-06` (breeze effect on `p8`).
- **Acceptance Criteria:**
  - Zero close-up faces, detailed hands, or complex riveted machinery across `p1`–`p8`.
  - Narrative reads cleanly through wide monochrome woodcut landscapes, architecture, silhouettes, smoke, and light.
  - Consistent ink lineweight matching `p1`, `p6`, `p7`, `p8`.
- **Automated Test Requirements:**
  - Verify all 8 panels load with valid dimensions and seamless alpha/monochrome checks.
  - Capture contact sheet (`p1`–`p8`) in OpenGL 3.3 and inspect via `read_file`.
- **Manual Playtest Steps:**
  1. Launch fresh campaign intro and watch `COMIC_GLOBAL_OPENING` end-to-end.
  2. Verify story flow reads clearly with dry humor intact and zero uncanny characters/machines.
- **Asset Requirements & Estimated Generation Cost:** 4 reworked monochrome woodcut panels (`p2`, `p3`, `p4`, `p5`). Local Blender silhouette/line-art + PIL halftone option = **`$0`**. Optional external AI image generation (e.g., Krea/Nano Banana) = requires separate cost estimate & explicit approval before spending any credits.
- **Status Note (2026-12-23):** Implemented in `f1d0ef6` at **`$0`** (built-in `image-generator` + `tools/process_phase6_comic_animation.py`): replaced `P2–P5` with pure B&W Doré woodcut environmental engravings (zero close-up faces/hands/clockwork), removed obsolete `p5_L1_mid.png` (`.import`) & `p5_L2_fg.png`, regenerated `P4` (12 frames) & `P5` (16 frames) loops, preserved `P1/P6/P7/P8` bit-identically (SHA-256 locked in `comic_redesign_manifest.json`). Verified via `verify_global_opening_cinema.gd` (`121/121`), RTX 4060 captures, and live exported `LIALO_Demo.exe` (`ca161e8`). Human playtest pending.

---

### `P8-23` — Diagnose & Optimize Long Prehistoric Ukraine Campaign Loading Delay `[x] DONE (4dab8ae) — Pending Human Playtest`
- **Task ID:** `P8-23`
- **Priority:** `P0` (Stability & UX — `Batch A`)
- **Problem Description:** Baseline profiling on RTX 4060 OpenGL 3.3 measured **`15,448.57 ms` cold** (`WRM queued=0`, `step 1 terrain+horizon = 4,751.99 ms`, `step 2 _build_pravek_world = 10,642.14 ms`) and **`2,512.61 ms` warm** after `close_region()` destroyed `_era_root` and `_glb_template_cache`.
- **Proposed Solution:**
  1. Add `pravek_ua` manifest GLBs, ground textures, bridge GLB, and terrain shader to `WorldResourceManager._build_era_asset_paths("pravek_ua")` so assets preload asynchronously during orbital dive.
  2. Teach `CampaignAssetRegistry.load_glb_root()` to hit `WorldResourceManager.shared().get_cached()` before calling synchronous `load()`, bound `_scene_cache` (`max=64`), and eliminate double GLB instantiation inside `build_split_multimesh_parts()`.
  3. Retain the single most recently visited regional `_era_root` warm in `RegionalEnvDiorama25D` on `close_region()` (pause viewport instead of destroying it; free previous era only when switching to a different era or explicit `release_era_cache()`). Fix freed-object errors in `_process()` by clearing actor/water/fog/landmark arrays on release.
  4. Slice `_build_pravek_world()` into frame-yielded steps in `_build_era_step_list()` and optimize `_build_relief_terrain("pravek_ua")` vertex height evaluation without sacrificing ridge sharpness.
- **Exact Project Files / Scenes / Systems:**
  - `scripts/world/world_resource_manager.gd`
  - `scripts/world/campaign_asset_registry.gd`
  - `scripts/ui/regional_map_25d.gd`
  - `scripts/ui/regional_env_diorama_25d.gd`
- **Dependencies:** `P8-02` (stable loading overlay).
- **Acceptance Criteria:**
  - `WorldResourceManager` queues real `pravek_ua` assets (`queued > 0` on cold entry).
  - Measurable reduction in cold build time (and eliminated main-thread stall per frame).
  - Warm re-entry into `pravek_ua` completes in **`< 50 ms`** (vs `2,512 ms` baseline).
  - Zero freed-object script errors on `close_region()` + re-enter; memory remains bounded within `224 MB` budget.
- **Automated Test Requirements:**
  - Before/after timing breakdown recorded in `verify_phase8_batch_a.gd` & `verify_loading_and_performance_matrix.gd`.
- **Manual Playtest Steps:**
  1. From the 3D globe, enter Prehistoric Ukraine cold and observe loading time & spinner smoothness.
  2. Return to globe and re-enter Prehistoric Ukraine; verify near-instant transition with zero glitching.
- **Asset Requirements & Estimated Generation Cost:** None (`$0`).

---

### `P8-24` — Further Reduce Prehistoric Ukraine Map Zoom-In Range `[x] DONE (1930781) — Pending Human Playtest`
- **Task ID:** `P8-24` (deduplicates & tightens `P8-10`)
- **Priority:** `P0` (Camera Composition — `Batch A`)
- **Problem Description:** At `max_zoom = 0.78` (`before_pravek_max_zoom.png`), the camera still zooms far too close to individual willow trees and terrain grass texels instead of holding an intentional strategic overview distance.
- **Proposed Solution:** Tighten `CampaignCameraConfig.ERA_CAMERA_CONFIGS["pravek_ua"]` from `min=0.36 / default=0.54 / max=0.78` (span `0.42`) to `min=0.34 / default=0.42 / max=0.52` (span `0.18`, **-57%** zoom-in range), with `zoom_step=0.045`, `min_terrain_clearance=9.0`, and `min_cam_y=18.0`. Verify all camera/pan/reset/wheel paths clamp via `CampaignCameraConfig`.
- **Exact Project Files / Scenes / Systems:**
  - `scripts/world/campaign_camera_config.gd`
  - `scripts/ui/regional_env_diorama_25d.gd`
- **Dependencies:** None.
- **Acceptance Criteria:**
  - `pravek_ua` zoom span `<= 0.21` (half or less of old `0.42` span); `max_zoom <= 0.55`.
  - Complete map readable at `min_zoom`; all landmarks accessible & clearly framed at `default_zoom` and `max_zoom`.
- **Automated Test Requirements:**
  - `verify_phase8_batch_a.gd` + `verify_phase6_stage_b.gd` verifying clamp limits & safe camera heights.
  - OpenGL 3.3 screenshots at `min_zoom`, `default_zoom`, and `max_zoom`.
- **Manual Playtest Steps:**
  1. Scroll mouse wheel all the way in and out on Prehistoric Ukraine; verify no extreme grass close-up and full-map overview works.
- **Asset Requirements & Estimated Generation Cost:** None (`$0`).

---

### `P8-25` — Fix Prehistoric Ukraine Bridge & Road Connection `[x] DONE (5f42848) — Pending Human Playtest`
- **Task ID:** `P8-25`
- **Priority:** `P1` (World Integrity — `Batch A`)
- **Problem Description:** Baseline probe & `before_pravek_bridge.png` proved both bridge approaches rise sharply (`terrain_h = +0.674m..+0.980m` at `along = ±2.9..±3.5m`) while `road_samples` drop to `y = 0.16m` (burying the west road underground beneath the bank!) and stop at `along = 2.22m`, whereas `prv_river_timber_bridge.glb`'s scaled end planks (`wood_plank_0/15`) sit at `x = ±2.15m`, `y = 0.255m`. Result: wide visible gap on the west bank and sideways timber sill sticking out of the east bank.
- **Proposed Solution:**
  1. Precompute `_pravek_bridge_pos`, `_pravek_bridge_dir`, and `_pravek_bridge_deck_y` in step 0 **before** `_build_relief_terrain("pravek_ua")`.
  2. Grade smooth approach embankments into `_sample_terrain_h("pravek_ua", x, z)` flanking both bridge ends (`absf(along) ∈ [1.95, 8.2]`, `absf(perp) <= 3.8`) flush to `_pravek_bridge_deck_y` while preserving the sunken Desna river channel beneath `absf(along) < 1.95`.
  3. Align `prv_river_timber_bridge.glb` deck lip height (`y = 0.24m`), remove the `0.095m` step & horizontal gap in `_build_smooth_catmull_roads()` (road runs continuously to `along = 2.08m` right into the deck edge with mitered shared vertices & `-0.14m` edge skirts), and re-ground `PrehistoricBridgeRocks` cleanly alongside the shoulders.
- **Exact Project Files / Scenes / Systems:**
  - `scripts/ui/regional_env_diorama_25d.gd` (`_compute_pravek_bridge_anchor`, `_sample_terrain_h`, `_build_smooth_catmull_roads`, `_spawn_prehistoric_log_ford`)
- **Dependencies:** `P8-03` (zero-float grounding preserved).
- **Acceptance Criteria:**
  - Both west and east dirt roads stay visibly above terrain and join the timber bridge deck flush (`|delta_y| <= 0.10m`, zero horizontal gap).
  - Neither bridge end is buried by a cliff bank.
  - `floating_count = 0` preserved across grounded bridge rocks.
- **Automated Test Requirements:**
  - `verify_phase8_batch_a.gd` sampling terrain & road vertices at both bridge ends.
  - OpenGL 3.3 close-up & overview screenshots of both bridge approaches.
- **Manual Playtest Steps:**
  1. Pan over the Desna river crossing in Prehistoric Ukraine and confirm both sides form one continuous road across the bridge.
- **Asset Requirements & Estimated Generation Cost:** None (`$0`).

---

### `P8-26` — Add Distinct Prehistoric Ukraine Building Variation `[x] DONE (6a78464) — Exported Demo + GPU Visually Verified (Pending Human Playtest)`
- **Task ID:** `P8-26`
- **Priority:** `P1` (`Batch B` — `IMPLEMENTED, AUTOMATED, GPU & EXPORTED DEMO VERIFIED`; pending human playtest)
- **Status Note (2026-12-23):** Placed grounded `UniqueBldg_Curated_ShamanDomeLodge` (`prv_shaman_dome_lodge.glb`, `grounding_category="unique_bldg"`, corner-min terrain sampling) in `regional_env_diorama_25d.gd` and diversified `PRV_02_RIVER_CROSSING` (`prv_pelts_workshop_awning.glb`) & `PRV_04_FOREST_EDGE` (`prv_watch_mound_cairn.glb`) vignettes in `encounter_location_3d.gd`. Verified via `verify_phase8_p0_batch1.gd` (`30/30`, `floating_count=0`), `verify_phase8_batch_b.gd` (`24/24`), RTX 4060 after-captures, and live exported `LIALO_Demo.exe` (`demo_pravek_map.png`). Human live playtest pending.
- **Problem Description:** A cluster of huts on the Prehistoric Ukraine map reads as visually repetitive.
- **Proposed Solution:** Inspect the live clustered area and place one distinct prehistoric structure variation (reusing an under-utilized asset from `assets/campaigns/pravek_ua/environment/buildings/`, e.g., `prv_shaman_dome_lodge.glb` or `prv_pelts_workshop_awning.glb`, or a clean timber/bone variant) properly grounded via corner-min sampling without duplicating an adjacent silhouette.
- **Exact Project Files / Scenes / Systems:**
  - `scripts/world/campaign_biome_populator.gd`
  - `assets/campaigns/pravek_ua/environment/manifest.json`
- **Dependencies:** `P8-03`, `P8-24`.
- **Acceptance Criteria:**
  - Cluster visibly displays an additional distinct building silhouette, zero clutter, `floating_count = 0`.
- **Automated Test Requirements:**
  - Grounding audit PASS + OpenGL 3.3 cluster close-up capture.
- **Manual Playtest Steps:**
  1. Inspect the Prehistoric settlement clusters from default and max zoom to confirm visual variety.
- **Asset Requirements & Estimated Generation Cost:** Reuse existing local GLB (`$0`).

---

### `P8-27` — Primitive Rough-Logs & Tree-Trunks Prehistoric Duel Table Redesign `[x] DONE (6e040a9) — Pending Human Playtest`
- **Task ID:** `P8-27` (deduplicates & elevates `P8-16` to `P0`)
- **Priority:** `P0` (Missed Playtest Requirement — `Batch A`)
- **Problem Description:** Root-cause audit confirmed `P8-16` was **never implemented** in Batch 1 (it was only listed unchecked in the roadmap). `BattleTable3D.apply_era_table_theme("pravek_ua")` only recolored the existing carved oak/brass/bolstered-leather `battle_table.glb` material slots and toggled `table_felt_mat` `era_style=1.0`, leaving the exact same ornate medieval tavern table visible in `before_pravek_table.png`.
- **Proposed Solution:**
  1. Create modular `scripts/battle/prehistoric_log_table_builder.gd` (`PrehistoricLogTableBuilder.build_table(parent)`) generating a genuinely primitive rough-log & tree-trunk table assembly:
     - 9 heavy uneven split-log deck planks overhanging irregularly around the rim (`r ≈ 1.42–1.62`).
     - 8 thick unpeeled crooked bark perimeter framing logs with overlapping notched log-cabin corner joints (front edge kept low `y <= 0.835` to preserve card/hand visibility).
     - 4 flared irregular tree-stump legs with cross-logs, diagonal sapling braces, and rawhide/sinew lashings.
     - Flat stretched weathered-hide central play bed aligned at exact **`y = 0.804`** so every card, deck shoe, relic, sword, shadow, and hitbox remains 100% functional & readable.
     - Seamless local `512×512` rough bark albedo + normal PNGs (`assets/textures/table/pravek_rough_bark_*.png`).
  2. In `BattleTable3D.apply_era_table_theme()`, hide `BattleTableGLB`, `table_felt_mesh`, and ornate outer brass astrolabe rings during `pravek_ua` while showing `PrehistoricLogTable`; restore everything identically for `antika`, `rim`, and `tavern`.
- **Exact Project Files / Scenes / Systems:**
  - `scripts/battle/prehistoric_log_table_builder.gd` *(new)*
  - `scripts/battle_table_3d.gd` (`_setup_3d_table_and_props`, `apply_era_table_theme`, `_build_suit_astrolabe_and_rim`)
  - `assets/textures/table/pravek_rough_bark_albedo.png` & `pravek_rough_bark_normal.png` *(new local `$0`)*
- **Dependencies:** None.
- **Acceptance Criteria:**
  - In `pravek_ua` duels, the primitive rough-log & tree-trunk table is unmistakably visible from the normal gameplay camera, and `BattleTableGLB` is hidden.
  - Cards remain completely flat, unclipped, well-lit, and interactive.
  - `antika`, `rim`, and default `tavern` tables remain completely unchanged.
  - Verified inside exported Demo EXE.
- **Automated Test Requirements:**
  - `verify_phase8_batch_a.gd` asserting visibility swap across `pravek_ua`, `antika`, `rim`, `tavern`.
  - OpenGL 3.3 live gameplay & angled screenshots.
- **Manual Playtest Steps:**
  1. Launch a Prehistoric Ukraine duel from the exported Demo EXE and confirm the table is visibly constructed from rough logs, bark, and stump legs.
  2. Switch to an Egypt or Rome duel and confirm their tables are unchanged.
- **Asset Requirements & Estimated Generation Cost:** Local procedural Python/PIL `512×512` bark albedo + normal textures (`$0`).

---

### `P8-28` — Improve Ancient Egypt Desert Dunes `[x] DONE (af47fb3) — Exported Demo + GPU Visually Verified (Pending Human Playtest)`
- **Task ID:** `P8-28`
- **Priority:** `P1` (`Batch B` — `IMPLEMENTED, AUTOMATED, GPU & EXPORTED DEMO VERIFIED`; pending human playtest)
- **Status Note (2026-12-23):** Sculpted asymmetric wind-carved barchan/transverse dune ridges across West/South/East ergs in `egypt_campaign_world_builder.gd` with flat Western Pyramid plinth mask (`spread=0.411m <= 0.45m`, erg `span=3.14m`) and directional wind-ripple / leeward slip-face shading in `shaders/egypt_campaign_terrain.gdshader`. Verified via `verify_egypt_rome_campaigns.gd` (`231/0`), `verify_phase8_batch_b.gd` (`24/24`), RTX 4060 after-captures, and live exported `LIALO_Demo.exe` (`demo_egypt_map.png`). Human live playtest pending.
- **Problem Description:** Surrounding rocks, Nile river, oasis, and Egyptian architecture read well, but large open desert expanses feel visually flat and empty.
- **Proposed Solution:** Refine `EgyptCampaignWorldBuilder.sample_height()` wind-carved barchan/ridge dune profiles with smoother asymmetric crest silhouettes and gentle sunlight/shadow normal relief, plus sparse wind-rippled sand shader variation while preserving the oasis, river, rock ring, and open desert feel (no prop clutter).
- **Exact Project Files / Scenes / Systems:**
  - `scripts/world/egypt_campaign_world_builder.gd`
  - `shaders/egypt_campaign_terrain.gdshader`
- **Dependencies:** None.
- **Acceptance Criteria:**
  - Open desert dunes show clean curved light/shadow crests at normal camera height without cluttering or disturbing oasis/river/monument grounding.
- **Automated Test Requirements:**
  - `verify_egypt_rome_campaigns.gd` + OpenGL 3.3 before/after captures.
- **Manual Playtest Steps:**
  1. Pan across the Western & Eastern Deserts in Ancient Egypt and confirm smoother sculpted dunes.
- **Asset Requirements & Estimated Generation Cost:** Shader/height math only (`$0`).

---

### `P8-29` — Redesign 3D Egyptian Character to Match Prehistoric Art Style `[x] DONE (c61f016) — Exported Demo + GPU Visually Verified (Pending Human Playtest)`
- **Task ID:** `P8-29`
- **Priority:** `P1` (`Batch B` — `IMPLEMENTED, AUTOMATED, GPU & EXPORTED DEMO VERIFIED`; **`$0` local Blender rebuild**; pending human playtest)
- **Status Note (2026-12-23):** Replaced primitive `opp_antika.glb` locally (`$0`) via `tools/build_egypt_opponent_bust.py` (Blender 5.3 + existing `art_src/krea_samples/ramesses_rodin_v25_fast.glb`, `23,353` verts, `1024×1024` matte woodcut PBR textures, limestone plinth, antique bronze belt `roughness=0.68`, pleated linen wrap, full `Torso/Head/ArmL/ArmR/EyeL/EyeR` pivots). Updated `character_rig_3d.gd` (`preserve_pbr_textures`, `has_own_boss_regalia`) and guarded `TypedArray` eye nodes in `battle_table_3d.gd:8368-8375`. Verified via `verify_phase7_living_opponents.gd` (`32/32`, 0 errors), `verify_phase8_batch_b.gd` (`24/24`), side-by-side & arena GPU captures, and live exported `LIALO_Demo.exe` (`demo_egypt_duel.png`, `fallback=false`). Human live playtest pending.
- **Problem Description:** Side-by-side OpenGL 3.3 comparison (`docs/reports/phase8_screenshots/batch_a/audit_egypt_vs_pravek_chars.png`) revealed a stark style mismatch:
  - **Egypt (`opp_antika.glb`):** Procedural primitive spheres/cylinders/toruses with **100+ untextured glossy plastic materials (`tex=false, nrm=false, rough=0.20–0.44`)**, detached floating shoulder tubes, barrel-shaped torso, and uncanny flat eyes/brows.
  - **Prehistoric (`prv_steppe_scout.glb`):** Unified `22,019`-vert stylized character mesh with **single hand-inked PBR texture set (`tex=true, nrm=true, rough=1.00`)**, cohesive stylized proportions, crisp matte shading, and woodcut detail.
- **Proposed Solution:** Replace `opp_antika.glb` with a cohesive stylized Egyptian bust matching `prv_steppe_scout.glb`'s proportion language, matte hand-inked PBR texture treatment (`~15k–24k` verts, unified albedo/normal/roughness map), and warm Egyptian identity (nemes headdress, linen kilt, broad beaded collar, bronze bracers — zero plastic gloss, zero floating cylinder arms), keeping compatibility with `CharacterPresenter`.
- **Exact Project Files / Scenes / Systems:**
  - `assets/models/opponents/opp_antika.glb`
  - `scripts/presentation/character_presenter.gd`
  - `scripts/lialo_catalog.gd`
- **Dependencies:** Approval of asset production approach before spending any paid generation credits.
- **Acceptance Criteria:**
  - Direct side-by-side screenshot with `prv_steppe_scout.glb` shows cohesive stylization, material roughness, lighting response, and proportion quality while retaining unmistakable Egyptian identity.
- **Automated Test Requirements:**
  - `verify_phase7_living_opponents.gd` + OpenGL 3.3 side-by-side render.
- **Manual Playtest Steps:**
  1. Start an Ancient Egypt duel and confirm the opponent visually belongs to the same game as Prehistoric scouts.
- **Asset Requirements & Estimated Generation Cost:** 1 stylized 3D Egyptian bust GLB (`~15k–24k` verts, 1024–2048 PBR albedo/normal/roughness). Local Blender re-sculpt/re-bake = **`$0`** (high effort). Optional external 3D generation (e.g., Tripo/Meshy/Krea) = **requires separate cost approval before spending any credits**.

---

### `P8-30` — Completely Rebuild Roman Roads as Continuous Mitered Spline Geometry `[x] DONE (abfbf1c) — Pending Human Playtest`
- **Task ID:** `P8-30` (deduplicates & elevates `P5-21`)
- **Priority:** `P1` (World Integrity — `Batch A`)
- **Problem Description:** `before_rome_roads.png` confirmed Roman Via Appia roads visually break into disconnected rotated rectangles along every curve. Root cause in `rome_campaign_world_builder.gd:585-620`: each loop segment computed its own independent perpendicular `nrm_perp` without sharing mitered vertices across consecutive points, opening pie-slice gaps on outer bends, overlapping triangles on inner bends, stretching UVs unevenly (`float(i) * 0.25`), and applying a pale repeating travertine wall texture.
- **Proposed Solution:**
  1. Generate local `$0` seamless `1024×1024` Roman polygonal basalt (*selce*) flagstone + sandy mortar + pale travertine curb textures (`rome_via_appia_cobble_albedo.png` & `rome_via_appia_cobble_normal.png`).
  2. Rewrite `RomeCampaignWorldBuilder._build_via_appia_roads()`:
     - Uniformly resample Catmull-Rom curves (`~0.60m` spacing) and split cleanly into contiguous non-bridge runs.
     - Compute clamped mitered perpendiculars (`1 / maxf(0.55, cos_half)`) and cumulative arc-length `v` UVs (`arc_v * 0.42`).
     - Emit a **single shared continuous 5-vertex cross-section strip** (left skirt, left curb, center crown, right curb, right skirt) where every vertex conforms smoothly to `sample_height()` and meets Tiber bridge abutments flush (`s0`/`s1`).
     - Add terrain-conforming circular paved plaza aprons at encounter waypoints so curves terminate cleanly into landmarks.
  3. Add the 2 new textures to `WorldResourceManager._build_era_asset_paths("rim")`.
- **Exact Project Files / Scenes / Systems:**
  - `scripts/world/rome_campaign_world_builder.gd` (`_build_via_appia_roads`)
  - `scripts/world/world_resource_manager.gd`
  - `assets/textures/regional_env/rome_via_appia_cobble_albedo.png` & `rome_via_appia_cobble_normal.png` *(new local `$0`)*
- **Dependencies:** None.
- **Acceptance Criteria:**
  - Zero disconnected rotated rectangles, zero curve gaps, zero overlapping corner spikes, crisp Roman basalt flagstones + travertine curbs with anisotropic mipmaps.
  - Tiber bridge ends meet the road seamlessly.
- **Automated Test Requirements:**
  - `verify_phase8_batch_a.gd` + `verify_egypt_rome_campaigns.gd` validating mesh bounds, finite normals, and cobble texture binding.
  - OpenGL 3.3 overview & curve close-up screenshots.
- **Manual Playtest Steps:**
  1. Pan along Via Appia curves, hills, and Tiber bridge approaches in Imperial Rome; confirm continuous paved roads.
- **Asset Requirements & Estimated Generation Cost:** Local procedural Python/PIL `1024×1024` albedo + normal textures (`$0`).

---

### `P8-31` — Audit & Prioritize Roman Buildings & Landmarks `[x] DONE (eae2d66) — Exported Demo + GPU Visually Verified (Pending Human Playtest)`
- **Task ID:** `P8-31`
- **Priority:** `P1` (`Batch B` — `IMPLEMENTED, AUTOMATED, GPU & EXPORTED DEMO VERIFIED`; pending human playtest)
- **Status Note (2026-12-23):** Fixed all 5 audited Imperial Rome building issues in `tools/blender_build_rome_architecture_kit.py` (regenerated 5 changed GLBs only), `regional_env_diorama_25d.gd` (muted Tuscan terracotta/roof/brick/banner), and `rome_campaign_world_builder.gd`: (1) Harbor deep seawall skirt (`min_y=-0.850`) + inland grounding at `(-32.8, 2.2)`; (2) Insulae recessed `mat_dark_arch` windows + sloped `mat_travertine` canvas awnings; (3) Pantheon tall hemispherical dome, travertine attic, portico rotated to face road (`3.26`); (4) Villa `VillaGlow` replaced by `VillaWindowRecess`/`VillaShutters` + muted terracotta; (5) Aqueduct deep pier footings (`min_y=-0.560`) relocated to open meadow `(17.2, 2.8)` (`min_dist=8.03m` from all waypoints). Verified via `verify_egypt_rome_campaigns.gd` (`231/0`), `verify_phase8_batch_b.gd` (`24/24`), RTX 4060 after-captures, and live exported `LIALO_Demo.exe` (`demo_rome_map.png`, `demo_rome_buildings.png`). Human live playtest pending.
- **Problem Description:** Live overview (`docs/reports/phase8_screenshots/batch_a/audit_rome_buildings_mountains.png` & `before_rome_roads.png`) identified prioritized structure defects (while trees, birds, and Tiber bridge look solid):
  1. **Bosporus Harbor / Lighthouse (west coast):** Plinth edge overhangs the sloping coastline slightly.
  2. **Insulae Market:** Flat bright white rectangular window quads and simple red awning cones look overly toy-like.
  3. **Pantheon Rotunda:** Squat proportions with high-contrast red/cream banding.
  4. **Villa & Thermae roofs:** Saturated bright orange-red terracotta stands out slightly harshly against dark Tuscan grass.
  5. **Aqueduct Span:** Crosses directly atop the road pin turn east of the Tiber; check clearance/angle.
- **Proposed Solution:** Prioritize grounding skirt on Harbor/Lighthouse, tone terracotta saturation/roughness toward muted woodcut ochre-terracotta, recess/darken Insulae windows, refine Pantheon dome proportions, and shift Aqueduct placement slightly clear of the road turn. Preserve Roman trees, birds, and Tiber bridge.
- **Exact Project Files / Scenes / Systems:**
  - `scripts/world/rome_campaign_world_builder.gd`
  - `assets/models/env_kits/rome/*.glb`
- **Dependencies:** `P8-30` (roads final first).
- **Acceptance Criteria:**
  - All 5 prioritized items visibly improved; trees, birds, and Tiber bridge preserved intact.
- **Automated Test Requirements:**
  - `verify_egypt_rome_campaigns.gd` + OpenGL 3.3 close-ups of each updated landmark.
- **Manual Playtest Steps:**
  1. Inspect Harbor, Insulae, Pantheon, Villa/Thermae, and Aqueduct from normal strategic camera height.
- **Asset Requirements & Estimated Generation Cost:** Local Blender/material tweaks (`$0`).

---

### `P8-32` — Sharpen Distant Northern Roman Mountains `[x] DONE (60d529f) — Exported Demo + GPU Visually Verified (Pending Human Playtest)`
- **Task ID:** `P8-32`
- **Priority:** `P1` (`Batch B` — `IMPLEMENTED, AUTOMATED, GPU & EXPORTED DEMO VERIFIED`; pending human playtest)
- **Status Note (2026-12-23):** Created `tools/generate_rome_mountain_textures.py` (`$0`) producing strictly periodic seamless `1024×1024` `rome_apennine_rock_{albedo,normal}.png`. Replaced `egypt_bedrock_strata` orange mesas in `rome_campaign_world_builder.gd` with `rome_apennine_rock` and broad craggy Apennine limestone ridge silhouettes (`top_taper=0.22..0.42`, `66` instances in `RomeDistantApennines_MM`, `span=14.31m`); boosted rock detail/normal depth & softened Tiber gorge cross-hatching in `shaders/rome_campaign_terrain.gdshader`. Verified via `verify_egypt_rome_campaigns.gd` (`231/0`), `verify_phase8_batch_b.gd` (`24/24`), RTX 4060 after-captures, and live exported `LIALO_Demo.exe` (`demo_rome_map.png`). Human live playtest pending.
- **Problem Description:** `audit_rome_buildings_mountains.png` shows the northern Apennine mountain wall as soft, blurry low-contrast beige slopes with visible UV stretching, a faint vertical crease east of the Tiber gorge, and mismatched orange-striped flat-topped mesa pillars far top-left.
- **Proposed Solution:** Increase northern ridge sharpness in `RomeCampaignWorldBuilder._raw_height()` (sharper ridged crests, scree/talus folds, remove vertical seam/mesa mismatch), upgrade rock-face triplanar PBR texture contrast/resolution (`1024×1024` + mipmaps + anisotropy) inside `shaders/rome_campaign_terrain.gdshader` using slope-masked cliff strata — NOT global screen-wide sharpening. Preserve trees & birds.
- **Exact Project Files / Scenes / Systems:**
  - `scripts/world/rome_campaign_world_builder.gd`
  - `shaders/rome_campaign_terrain.gdshader`
  - `assets/textures/terrain/rome_apennine_rock_*.png`
- **Dependencies:** None.
- **Acceptance Criteria:**
  - Crisp ridge silhouettes & sharp rock-face strata readable from normal camera distance without shimmer or horizon artifact pillars.
- **Automated Test Requirements:**
  - `verify_egypt_rome_campaigns.gd` + OpenGL 3.3 northern overview screenshot.
- **Manual Playtest Steps:**
  1. Pan toward the northern Apennines in Imperial Rome and confirm sharp rocky crests without blurring.
- **Asset Requirements & Estimated Generation Cost:** Local procedural rock texture / shader tuning (`$0`).

---

### `P8-33` — Expand Roman Campaign Map Playable Footprint ~5× *(Batch C — Prototype Required First)*
- **Task ID:** `P8-33`
- **Priority:** `P1` (`Batch C` — **Prototype & Perf Evaluation Required Before Full Rebuild**)
- **Problem Description:** Current `RomeCampaignWorldBuilder` playable footprint is `WORLD_W = 92.0 × WORLD_D = 58.0` (**`5,336` sq units**; skirt `192×132 = 25,344` sq units, grid `192×132`). The world feels cramped around its 13 landmark archetypes compared to a sweeping imperial Italian peninsula.
- **Proposed Solution:** Target **~5× playable area** (`~26,680` sq units) by expanding linear dimensions by **`√5 ≈ 2.236×`**:
  - **Target `WORLD_W ≈ 206.0`, `WORLD_D ≈ 130.0`** (do **NOT** scale trees, buildings, or roads 5× — preserve real human/monument scale!).
  - **Target skirt `TERRAIN_W ≈ 360.0`, `TERRAIN_D ≈ 240.0`**.
  - **Prototyping phase before rebuild:** Measure vertex count (`GRID_COLS/ROWS` with distance-ring outer mesh vs single dense grid), `MultiMesh` chunking + visibility ranges, OpenGL 3.3 draw calls, shadow cascade distance (`directional_shadow_max_distance`), terrain texture tiling/memory, and cold build ms on RTX 4060.
- **Exact Project Files / Scenes / Systems:**
  - `scripts/world/rome_campaign_world_builder.gd`
  - `scripts/world/campaign_camera_config.gd`
  - `scripts/ui/regional_env_diorama_25d.gd`
- **Dependencies:** `P8-30`, `P8-31`, `P8-32` completed first so road/building/mountain foundations are clean.
- **Acceptance Criteria:**
  - Prototype benchmark verifies stable `>= 60 FPS` (`<= 16.7 ms`) at 1080p High OpenGL 3.3 with bounded VRAM and acceptable cold load time before full map rebuild begins.
- **Automated Test Requirements:**
  - Headless footprint metric + RTX 4060 OpenGL 3.3 perf JSON comparing `92×58` vs `206×130`.
- **Manual Playtest Steps:**
  1. Pan from Ostia harbor across Latium, Tiber Valley, and Northern Apennines; verify genuine geographic scale and smooth frame pacing.
- **Asset Requirements & Estimated Generation Cost:** Reuse existing Roman GLB kit + procedural terrain/chunking (`$0`).

---

## E. Phased Execution Summary (Updated 2026-12-23)

1. **Completed Batch 1 (`P0`, Exported Demo + GPU Verified, Pending Human Playtest):** `P8-01` `[x]`, `P8-02` `[x]`, `P8-03` `[x]`
2. **Completed Batch A (Immediate Visible Defects — `[x]` Automated/GPU/Demo Verified, Pending Human Playtest):** `P8-23` (`4dab8ae`), `P8-24` (`1930781`), `P8-25` (`5f42848`), `P8-27` (`6e040a9`), `P8-30` (`abfbf1c`)
3. **Completed Batch B (Environment & Character Quality — `[x]` Automated/GPU/Exported Demo Verified, Pending Human Playtest):** `P8-26` (`6a78464`), `P8-28` (`af47fb3`), `P8-29` (`c61f016`), `P8-31` (`eae2d66`), `P8-32` (`60d529f`) + `TD-09` (`d8e6f99`) & QA harness (`9f00249`). Full report: [`docs/reports/PHASE8_BATCH_B_REPORT.md`](../reports/PHASE8_BATCH_B_REPORT.md)
4. **Completed Comics & Waterfall Batch (`[x]` Automated/GPU/Exported Demo Verified, Pending Human Playtest):** `P8-13` (`0e5c076`, `9e3804d`), `P8-22` (`f1d0ef6`), `P8-06` (`de042a5`) + QA/verifiers (`ca161e8`). Full report: [`docs/reports/PHASE8_COMICS_AND_WATERFALL_REPORT.md`](../reports/PHASE8_COMICS_AND_WATERFALL_REPORT.md)
5. **Remaining Batch C (Not Started):** `P8-33` (5× Roman footprint prototype)
