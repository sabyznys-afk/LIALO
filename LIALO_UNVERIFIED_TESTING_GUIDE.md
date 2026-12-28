# LIALO — Manual Testing Guide for Unverified Checklist Items

Every unchecked checkbox from `D:\d tes.docx` (`0.5.0-demo-phase8` / `ca161e8`) is listed below. An unchecked item does **not** mean the feature is broken — it means the external tester had not yet verified it or was unsure how to test it. None of these items are marked as human-verified here.

---

## UNVERIFIED TEST ITEMS

### 1. Startup

#### 1.1 Main menu appears correctly
- **Implementation:** `scripts/downpour_root.gd` (`_build_main_menu`, `_populate_menu_signs`, `ScreenState.MAIN_MENU`)
- **Exists in current code:** Yes (verified in codebase and visually rendered in `06_battle_table_seated_clear.png` backdrop).
- **Automated test possible:** Partial (layout/node existence headless; visual comfort requires human review).
- **Manual test steps:**
  1. Launch LIALO normally and let the 3D Fujira Studios intro finish (or click to skip).
  2. Confirm the `LIALO` emblem and four wood-carved menu buttons (`CAMPAIGN`, `ARSENAL`, `TUTORIAL`, `PEDDLER'S SHOP` / localized equivalents) appear centered without overlapping or clipping.
  3. Hover over each button and confirm subtle visual response and readable text.

#### 1.2 Audio works across music and sound effects without clipping
- **Implementation:** `scripts/core/game_audio.gd`, `default_bus_layout.tres` (5 buses + `AudioEffectLimiter` on `Master`).
- **Exists in current code:** Yes (5-bus layout and enabled Master limiter verified by `verify_pre_playtest_gameplay.gd`).
- **Automated test possible:** Partial (bus/limiter check headless; audible clipping/balance requires human ears).
- **Manual test steps:**
  1. Put on headphones or turn speakers to a comfortable level.
  2. Confirm music fades in smoothly on the lobby, changes smoothly entering Campaign/Battle, and card-play / button-click / victory sounds play without harsh distortion, crackling, or sudden volume spikes.
  3. Open Settings and toggle Music/SFX sliders up and down to verify each bus responds cleanly.

---

### 2. Ancient Egypt

#### 2.1 Nile river and oasis remain intact
- **Implementation:** `scripts/world/egypt_campaign_world_builder.gd` (`nile_center_x`, `OASIS_SITES`), `shaders/egypt_stage1_nile_water.gdshader`.
- **Exists in current code:** Yes (visually captured in `after_05_egypt_nile_oasis.png` and `after_03_egypt_south_border.png`).
- **Automated test possible:** Yes for geometry presence/height; visual water flow requires human inspection.
- **Manual test steps:**
  1. Enter Ancient Egypt from the World Globe.
  2. Pan along the Nile from south (near Abu Simbel) north toward the delta canyon; confirm water flows smoothly with no holes, missing water patches, or floating boats.
  3. Zoom into each green palm oasis and confirm water pools stay nested inside their sandy depressions and palm trees stay grounded around the edges.

---

### 3. Opening Comic (`COMIC_GLOBAL_OPENING`)

#### 3.1 Watch all 8 panels from start to finish
- **Implementation:** `scripts/campaign/campaign_story_data.gd` (`COMIC_GLOBAL_OPENING`), `scripts/ui/comic_cutscene_player.gd`.
- **Exists in current code:** Yes.
- **Automated test possible:** Partial (`verify_global_opening_cinema.gd` checks data/structure; full visual watch requires human playback).
- **Manual test steps:**
  1. Reset/use a clean test profile and click `CAMPAIGN` from the Main Menu.
  2. Press `Space` (or click Next) slowly through all 8 panels, waiting 2–3 seconds on each panel to confirm subtitles/captions read cleanly and none skip prematurely.
  3. On Panel 8, press `Space` / `Continue to Campaign` and confirm the game transitions directly to the 3D World Globe with **zero** Main Menu flash.

#### 3.2 Redesigned P2, P3, P4, and P5 show wide character-free monochrome woodcut landscapes
- **Implementation:** `assets/story/` + `COMIC_GLOBAL_OPENING` panel definitions in `scripts/campaign/campaign_story_data.gd`.
- **Exists in current code:** Yes.
- **Automated test possible:** No (artistic subject verification requires human eyes).
- **Manual test steps:**
  1. While watching Panels 2, 3, 4, and 5, check that each is a wide monochrome woodcut landscape composition.
  2. Confirm none show close-up human faces, awkward hands, or old clockwork-box artwork.

#### 3.3 P1, P6, P7, and P8 base illustrations are intact
- **Implementation:** `COMIC_GLOBAL_OPENING` in `scripts/campaign/campaign_story_data.gd`.
- **Exists in current code:** Yes.
- **Automated test possible:** Partial (file existence check; visual integrity requires human review).
- **Manual test steps:**
  1. Inspect Panels 1, 6, 7, and 8 for crisp lines, no black boxes, no stretched framing, and no missing textures.

#### 3.4 P8 uses smooth horizontal wind/breeze animation instead of snowfall
- **Implementation:** `scripts/ui/comic_cutscene_player.gd` (`_cinema_fullframe_loops` / `fx_profile`) + P8 loop frames.
- **Exists in current code:** Yes (implemented in `de042a5`).
- **Automated test possible:** No (motion feel requires human observation).
- **Manual test steps:**
  1. Pause on Panel 8 for 5–8 seconds without advancing.
  2. Confirm the motion consists of smooth horizontal wind/breeze streaks drifting across the steppe rather than falling snow dots.

#### 3.5 Report any old artwork, missing images, or animation glitches
- **Implementation:** `scripts/ui/comic_cutscene_player.gd`.
- **Manual test steps:**
  1. Note the panel number (1–8) and take a screenshot (or press `F9` / `F12` bug report) if any panel flickers, appears blurry, repeats an old image, or pauses audio abruptly.

---

### 4. Gameplay

#### 4.1 Test at least one Power Card
- **Implementation:** `scripts/battle_table_3d.gd`, `scripts/battle/power_card_vfx_showcase.gd`, `scripts/lialo_catalog.gd`.
- **Exists in current code:** Yes (all 20 Power Cards implemented; 6 art upgrades installed in `fd40c84`).
- **Automated test possible:** Yes (`verify_pre_playtest_gameplay.gd` checks `SPEC_ORACLE` and `SPEC_CHRONOS`; VFX readability requires human play).
- **Manual test steps:**
  1. Enter any duel with a preset or deck containing a Power Card (e.g., `Oracle`, `Chronos`, `Shield`, or `Phoenix`).
  2. Play the Power Card on your turn.
  3. Confirm its effect resolves accurately, its card animation plays smoothly, and it does **not** obscure the opponent's face or lock input.

#### 4.2 Confirm the opponent visibly reacts, thinks, draws, and plays cards
- **Implementation:** `scripts/battle_table_3d.gd`, `scripts/battle/character_motion_profiles.gd`, `scripts/presentation/opponent_card_choreographer.gd`.
- **Exists in current code:** Yes.
- **Automated test possible:** Partial (`verify_battle_redesign.gd` checks rigs & cinematics; personality feel requires human play).
- **Manual test steps:**
  1. Play 3–4 turns in any duel.
  2. Watch the opponent during their turn: confirm brief thinking pause, visible card draw/play choreography, subtle head/torso/arm movement, and clear reaction when damaged or forced to draw.

---

### 5. Stability

#### 5.1 Resize the window (e.g., `1366×768` ↔ `1920×1080` or fullscreen)
- **Implementation:** `project.godot` (`canvas_items`, `expand`), `scripts/ui/regional_map_25d.gd`, `scripts/ui/fujira_studio_intro.gd`.
- **Exists in current code:** Yes (loading screen and regional maps verified across `1366×768` and `1920×1080`).
- **Automated test possible:** Partial (anchor bounds checked headless; window-manager transitions require human testing).
- **Manual test steps:**
  1. While in the Main Menu, Campaign Map, and Battle Table, resize the game window between smaller (`1366×768`) and larger (`1920×1080` / `2560×1440`) sizes and toggle Fullscreen (`Alt+Enter` or Settings).
  2. Confirm HUD buttons stay inside the frame, Egypt camera bounds still block border cliffs, and mouse clicks align with cards and map pins.

#### 5.2 Check performance and note any stuttering or loading glitches
- **Implementation:** `scripts/downpour_root.gd`, `scripts/core/resource_streamer.gd`, `scripts/core/graphics_quality.gd`.
- **Automated test possible:** Partial (headless `perf_probe.gd` measures load times, not real GPU frame pacing).
- **Manual test steps:**
  1. Note any noticeable hitch (>0.5s freeze) when launching, clicking Campaign, opening Prehistoric Ukraine / Egypt / Rome, and entering the first duel.
  2. Record your storage type (SSD vs HDD), resolution, and GPU preset (Low/Medium/High).

#### 5.3 Exit normally and relaunch the game cleanly
- **Implementation:** `scripts/core/save_store.gd` (`SAVE_SCHEMA_VERSION = 3`), `scripts/downpour_root.gd`.
- **Automated test possible:** Yes for save serialization (`verify_campaign_progression_e2e.gd`); OS process shutdown requires human testing.
- **Manual test steps:**
  1. Complete one duel or change one setting (e.g., volume/language), then click **Quit Game**.
  2. Confirm the window closes within 2 seconds with no crash dialog or lingering background process in Task Manager.
  3. Relaunch LIALO and verify your setting/progress persisted cleanly.
