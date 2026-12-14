# LIALO — Final Visual Renaissance, World Map Redesign & Player Experience Polish Report

**Branch:** `feat/post-merge-milestone-v051` (base `main` untouched)  
**Repository:** `sabyznys-afk/LIALO`  
**Engine & Renderer:** Godot `4.7.2.stable` — `GL Compatibility` (`OpenGL 3.3`, NVIDIA GeForce RTX 4060 verified)

---

## 1. STATUS

**Completed** — All deliverables for the Visual Renaissance milestone have been implemented, verified across headless regression suites and dual-resolution (`1366×768` & `1920×1080`) live OpenGL 3.3 GPU captures, visually inspected, and committed in atomic commits on `feat/post-merge-milestone-v051`.

---

## 2. WHAT NEEDS MY ATTENTION

- **Owner Art Review — Dark Comic Brightening Candidates:** All `37` dark/low-readability comic panels (out of `80` total panels across `27` comics) have non-destructive **Proposed Shadow-Lift Previews** generated alongside the untouched originals inside [COMICS_GALLERY.md](../../docs/art_review/comics/COMICS_GALLERY.md). Production files under `assets/story/comics/` remain strictly unmodified pending your sign-off.
- **Owner Art Review — High-Symmetry Character Rigs:** [CHARACTER_GALLERY.md](../../docs/art_review/characters/CHARACTER_GALLERY.md) surfaces every active character (`29/29`), flagging symmetric rigs (`antika_hypatia`, `stredovek_enrico`, `exp_*`) for optional manual artist paintover.
- **Foreground Human Playtest:** Automated headless checks and live OpenGL 3.3 GPU screenshots are complete; subjective mouse-feel panning/zooming, audio mixing, and full live playthroughs await human playtesting in Godot / desktop export (**Human Tested: pending user session**).

---

## 3. WHAT CHANGED

### 3.1 Implemented Systems & Polish
1. **Ancient Papyrus Chronicle Atlas (`f27e1f3`):**
   - Replaced the terrain-like global map in [`scripts/ui/global_campaign_atlas_2d.gd`](../../scripts/ui/global_campaign_atlas_2d.gd) with a bespoke illustrated manuscript timeline (`c. 1250 BCE` → `c. 44 BCE` → `c. 1357 CE` → `c. 1718 CE` → `c. 1929 CE`) connected by a golden chronology ribbon, animated hourglass chronos portals, astrolabe halos, wax-seal locks, completion stars, subtle floating gold particles, and Reduced-Motion support.
2. **All Five Rebuilt Explorable Regional Dioramas (`a898b6b`, `3a51d81`):**
   - Rebuilt [`scripts/ui/regional_env_diorama_25d.gd`](../../scripts/ui/regional_env_diorama_25d.gd), [`scripts/ui/regional_map_25d.gd`](../../scripts/ui/regional_map_25d.gd), and [`scripts/ui/pirate_ocean_map_3d.gd`](../../scripts/ui/pirate_ocean_map_3d.gd) as large navigable worlds (`44×28` / `46×30`) with smooth Catmull-Rom roads, separated 10-landmark placement, mouse-drag panning (6px click-vs-drag guard), mouse-wheel zoom (`0.68×–1.75×`), pan clamping, camera easing, compact 10-landmark discovery pills, and keyboard/controller focus synchronization.
   - Removed coarse green river ribbon overlays and raw black box tower scatter spotted during first-pass GPU review so the custom painterly terrain relief shines clearly across all five historical eras.
3. **Anti-Pixelation & Texture Filtering (`f27e1f3`):**
   - Removed the screen-space `sin(FRAGCOORD.x * 0.16) * cos(FRAGCOORD.y * 0.15)` checkerboard pattern and snapped `floor()` noise in [`shaders/regional_map_woodcut.gdshader`](../../shaders/regional_map_woodcut.gdshader).
   - Added automatic mipmap generation (`img.generate_mipmaps()`) in `Toon.tex()` ([`scripts/toon_style.gd`](../../scripts/toon_style.gd)) for PNGs loaded via `Image.load_from_file()`.
   - Raised stretched `SubViewportContainer` rendering to native resolution with `MSAA_4X` across maps.
4. **HUD Cleanup, Automatic Background Rotation & Options Dropdowns (`70f06e0`):**
   - Removed the top-right HUD audio pill and bottom-left manual background button from [`scripts/downpour_root.gd`](../../scripts/downpour_root.gd).
   - Enabled 12-second auto-rotating card choreography in [`scripts/ui/lobby_card_choreographer.gd`](../../scripts/ui/lobby_card_choreographer.gd) (`PHASE_DUR = 12.0`).
   - Upgraded [`scripts/lobby_options_3d.gd`](../../scripts/lobby_options_3d.gd) discrete selectors (`language` across all 10 locales, `difficulty`, `game_pace`, `turn_timer_sec`, `shadow_quality`, `fps_cap`) from confusing click-cyclers to styled `OptionButton` dropdowns while keeping audio controls intact inside Options and preserving 3D prop compatibility.
5. **Original Friend-Provided Suit Symbols (`2dc113b`):**
   - Integrated all 4 original suit symbols (`cerven`, `zelen`, `zalud`, `gula`) from `assets_raw_human/suits/` (via [`tools/integrate_human_suits.py`](../../tools/integrate_human_suits.py)) into `512×512` masters, `128×128` dark-UI and parchment variants, and `64×64` icons; wired into [`scripts/ui/lialo_icons.gd`](../../scripts/ui/lialo_icons.gd), [`scripts/ui/gameplay_visual_grammar.gd`](../../scripts/ui/gameplay_visual_grammar.gd), and [`scripts/ui/deck_builder_panel.gd`](../../scripts/ui/deck_builder_panel.gd).
   - Documented usage in [`docs/art_review/suits/SYMBOL_USAGE_MAP.md`](../../docs/art_review/suits/SYMBOL_USAGE_MAP.md).
6. **First-Load Hitch Elimination, Guided Tutorial Redesign & Animation Polish (`bd9ba41`, `3a51d81`):**
   - Added `configure_staged_transition()` to [`scripts/ui/snake_loading_screen.gd`](../../scripts/ui/snake_loading_screen.gd) and non-blocking frame-spread `_tick_idle_prewarm()` in [`scripts/downpour_root.gd`](../../scripts/downpour_root.gd) (triggering early when opening Tutorial Academy and spreading card-face preload, `BattleTable3D` setup, and shader prewarm behind the curtain).
   - Added Reduced-Motion-safe helpers (`stagger_children_in`, `animate_counter_label`, `pulse_gold_glow`, `slide_banner_in`) to [`scripts/ui/ui_motion.gd`](../../scripts/ui/ui_motion.gd).
   - Upgraded [`scripts/ui/tutorial_academy_modal.gd`](../../scripts/ui/tutorial_academy_modal.gd) and [`scripts/battle_table_3d.gd`](../../scripts/battle_table_3d.gd) with cropped Magister Theodoric portrait framing, 4-seal progress trail, animated focus halos, traveling guidance beads, and dashed card-to-discard target arcs while preserving all 4 lessons and campaign isolation.
   - Polished UI motion in [`scripts/ui/deck_builder_panel.gd`](../../scripts/ui/deck_builder_panel.gd), [`scripts/ui/peddler_stall_3d.gd`](../../scripts/ui/peddler_stall_3d.gd), [`scripts/campaign/campaign_rewards_modal.gd`](../../scripts/campaign/campaign_rewards_modal.gd), and [`scripts/ui/comic_cutscene_player.gd`](../../scripts/ui/comic_cutscene_player.gd).
7. **Complete GitHub Comics & Character Review Galleries (`12e12d0`):**
   - Built via [`tools/build_complete_art_galleries.py`](../../tools/build_complete_art_galleries.py) (originals strictly read-only):
     - [`docs/art_review/comics/COMICS_GALLERY.md`](../../docs/art_review/comics/COMICS_GALLERY.md) + `27` sequence pages covering all `80` panels / `334` PNG layers, with `37` dark panels flagged and paired with Original vs. Proposed brightening previews.
     - [`docs/art_review/characters/CHARACTER_GALLERY.md`](../../docs/art_review/characters/CHARACTER_GALLERY.md) + `29` profile sheets covering all 29 active `2.5D` character rigs with portraits, 4-layer breakdowns, asset refs, and asymmetry/hatching notes.
     - Updated [`docs/art_review/README.md`](../../docs/art_review/README.md) and root [`README.md`](../../README.md).

### 3.2 Created / Integrated Visual Assets
- `assets/maps/chronicle_atlas_papyrus.png` (`2048×1152`)
- `assets/maps/era_medallion_{antika,rim,stredovek,objavy,prohibicia}.png` (`512×512` circular RGBA)
- `assets/maps/terrain_{antika,rim,stredovek,objavy,prohibicia}.png` (`2560×1440` painterly relief art)
- `assets/ui/suits/master/suit_*_master.png`, `assets/ui/suits/suit_*.png`, `assets/ui/suits/parchment/`, `assets/ui/icons/icon_{heart,leaves,acorn,bell}.png`
- `docs/art_review/assets/comics_gallery/` (`175` total compressed gallery previews across comics & characters, max `308.4 KB`)
- `docs/art_review/assets/v051_final/` (`18` OpenGL 3.3 dual-resolution QA screenshots)

---

## 4. VERIFICATION

### 4.1 Tested (Automated Headless — After Final Code Edit)
- **Visual Renaissance v0.5.1 Suite (`tools/verify_visual_renaissance_v051.gd`):** **87 passed, 0 failed (`EXIT: 0`)** — covers Atlas nav & lock states, all 5 regional maps × 10 landmarks + zoom/pan clamping, anti-pixelation shader/HD terrain checks, HUD cleanup, `LobbyCardChoreographer` rotation, 10-language & 5 discrete OptionButton dropdowns, suit master/parchment/dark textures, Reduced Motion toggling, Academy open, and gallery integrity.
- **Aggregate `CORE` Suite (`tools/run_all_verifiers_headless.gd`):** **6 / 6 PASS (`EXIT: 0`)** — `ci-smoke`, `tex-cache-regression`, `wav-isolation-regression`, `audit-closure`, `audio-mix`, `progression-mp`.
- **Extended Regression Suites (`EXTENDED_REGISTRY`, run in 2 headless batches under 120s watchdog):** **16 / 16 PASS (`EXIT: 0`)**:
  - `verify_gameplay_overhaul.gd` (7/7 groups PASS), `verify_engine_30.gd` (28/28 PASS), `verify_save_migration.gd` (12/12 PASS), `verify_v041_mp_integrity.gd` (22/22 PASS), `verify_mp_expansion.gd` (48/48 PASS), `verify_v050_character_state.gd` (147/147 PASS), `verify_v050_phase5_motion.gd` (175/175 PASS), `verify_v050_presentation_integration.gd` (46/46 PASS), `verify_i18n_runtime.gd` (28/28 PASS), `verify_i18n_ui.gd` (46/46 PASS), `verify_v0431_tutorial_recovery.gd` (49/49 PASS), `verify_campaign_encounters.gd` (PASS), `verify_campaign_g1.gd` (PASS), `verify_campaign_overhaul.gd` (215/215 PASS), `verify_player_journey_ux.gd` (33/33 PASS), `verify_visual_renaissance_v051.gd` (87/87 PASS). *(Note: `verify_master_overhaul.gd` remains `confirmed_headless: false` in the registry by upstream design.)*
- **Localization Coverage (`python tools/verify_i18n.py`):** **ALL CHECKS PASSED** (`3250` EN keys × `10` locales = 100% key, placeholder, and CJK/Cyrillic glyph coverage).
- **Toolchain & Secret Scan (`python tools/ai_toolchain/verification/verify_toolchain.py --secret-scan`):** **PASS** (`0` leaked credentials).
- **Gallery Link & File Size Audit:** **`549` links verified (`0` missing)**; `175` gallery previews (`max 308.4 KB`); `18` final GPU captures (`118.4 KB – 648.6 KB`).
- **Tutorial Entry Profiling (`tools/profile_tutorial_entry.gd`):**
  - Initial un-cached cold launch (`task-316`): `3,084 ms` (`ensure_battle_3d_ms=1902`, `start_3d_battle_ms=1182`).
  - OS-warmed un-prewarmed (`COLD_RAW`): `790 ms` (`821 ms` w/ 1st frame).
  - **Prewarmed first click (`PREWARMED_FIRST_CLICK`):** **`76 ms` (`93 ms` w/ 1st frame)**, eliminating the ~1s hitch (`WARM_SECOND_ENTRY = 33 ms`).

### 4.2 Visually Inspected (OpenGL 3.3 GPU — NVIDIA RTX 4060 at `1366×768` & `1920×1080`)
All `18` captures generated by `tools/capture_visual_renaissance_qa.gd` (`EXIT: 0`) were read directly via `read_file` and compared against the two user baseline screenshots:

| View | `1366×768` | `1920×1080` | Observed Metrics (`1080p`) & Inspection Verdict |
|---|---|---|---|
| **Global Papyrus Chronicle Atlas** | [`1366x768_01_global_atlas.jpg`](../../docs/art_review/assets/v051_final/1366x768_01_global_atlas.jpg) | [`1920x1080_01_global_atlas.jpg`](../../docs/art_review/assets/v051_final/1920x1080_01_global_atlas.jpg) | `246` dc, `394.3 MB` VRAM — Bespoke papyrus chronicle timeline, gold chronology ribbon, circular medallions, wax-seal locks, zero top-right audio clutter. |
| **Egypt Regional Map** | [`1366x768_02_region_antika.jpg`](../../docs/art_review/assets/v051_final/1366x768_02_region_antika.jpg) | [`1920x1080_02_region_antika.jpg`](../../docs/art_review/assets/v051_final/1920x1080_02_region_antika.jpg) | `266` dc, `463.5 MB` VRAM — Zero checkerboard/pixelation vs. baseline #2; rich Nile painterly terrain, balanced sandstone sun lighting, crisp 10 landmarks. |
| **Imperial Rome Map** | [`1366x768_03_region_rim.jpg`](../../docs/art_review/assets/v051_final/1366x768_03_region_rim.jpg) | [`1920x1080_03_region_rim.jpg`](../../docs/art_review/assets/v051_final/1920x1080_03_region_rim.jpg) | `251` dc, `479.8 MB` VRAM — Mediterranean coast, terracotta aqueduct, Colosseum, cypresses, compact numbered pin pills. |
| **Medieval Bohemia Map** | [`1366x768_04_region_stredovek.jpg`](../../docs/art_review/assets/v051_final/1366x768_04_region_stredovek.jpg) | [`1920x1080_04_region_stredovek.jpg`](../../docs/art_review/assets/v051_final/1920x1080_04_region_stredovek.jpg) | `225` dc, `494.1 MB` VRAM — Bohemian fields, conifer woods, Prague castle & silver mines cleanly readable without flat river strip. |
| **Pirate Caribbean Map** | [`1366x768_05_region_objavy.jpg`](../../docs/art_review/assets/v051_final/1366x768_05_region_objavy.jpg) | [`1920x1080_05_region_objavy.jpg`](../../docs/art_review/assets/v051_final/1920x1080_05_region_objavy.jpg) | `179` dc, `524.9 MB` VRAM — Translucent ocean waves over painted archipelago, tall ships, lantern buoys, clear dashed routes. |
| **Prohibition Chicago Map** | [`1366x768_06_region_prohibicia.jpg`](../../docs/art_review/assets/v051_final/1366x768_06_region_prohibicia.jpg) | [`1920x1080_06_region_prohibicia.jpg`](../../docs/art_review/assets/v051_final/1920x1080_06_region_prohibicia.jpg) | `195` dc, `525.1 MB` VRAM — Crisp 1920s brick cityscape & harbor, warm streetlamp lights, clear syndicate landmarks after removing stray block scatter. |
| **Tutorial Academy** | [`1366x768_07a_tutorial_academy.jpg`](../../docs/art_review/assets/v051_final/1366x768_07a_tutorial_academy.jpg) | [`1920x1080_07a_tutorial_academy.jpg`](../../docs/art_review/assets/v051_final/1920x1080_07a_tutorial_academy.jpg) | `298` dc, `576.4 MB` VRAM — Cropped Theodoric portrait, 4-seal progress ribbon, clean CTA hierarchy. |
| **Guided Tutorial Lesson 1** | [`1366x768_07b_tutorial_guided.jpg`](../../docs/art_review/assets/v051_final/1366x768_07b_tutorial_guided.jpg) | [`1920x1080_07b_tutorial_guided.jpg`](../../docs/art_review/assets/v051_final/1920x1080_07b_tutorial_guided.jpg) | `946` dc, `779.1 MB` VRAM — Theodoric compact guide banner, integrated Heart/Leaf/Acorn card suits, non-blocking hand interaction. |
| **Options & Language Menu** | [`1366x768_08_options_language.jpg`](../../docs/art_review/assets/v051_final/1366x768_08_options_language.jpg) | [`1920x1080_08_options_language.jpg`](../../docs/art_review/assets/v051_final/1920x1080_08_options_language.jpg) | `1552` dc, `572.1 MB` VRAM — Open 10-language dropdown rendering Latin, Cyrillic, and CJK scripts cleanly atop the 3D tavern options book. |
| **Comics & Character Galleries** | — | Sample previews inspected | Sampled [`p2_original.jpg`](../../docs/art_review/assets/comics_gallery/COMIC_ERA5_INTRO/p2_original.jpg) vs [`p2_proposed.jpg`](../../docs/art_review/assets/comics_gallery/COMIC_ERA5_INTRO/p2_proposed.jpg), [`theodoric_portrait.jpg`](../../docs/art_review/assets/characters_gallery/theodoric_portrait.jpg), and [`antika_ramesses_layers.jpg`](../../docs/art_review/assets/characters_gallery/antika_ramesses_layers.jpg). |

### 4.3 Interactively Tested
- Simulated keyboard (`KEY_RIGHT`, `KEY_LEFT`), camera pan (`pan_by_screen_delta`, `set_camera_pan`), zoom clamping (`set_camera_zoom`), `OptionButton.select()` hot language switching (`ja` / `en`), Tutorial Academy modal blocking/unblocking, and Lesson 1–4 interactive card plays inside headless `SceneTree` harnesses.

### 4.4 Human Tested / Unverified
- **Human Tested:** None yet in this automated session — awaits owner foreground playtest of mouse-drag map feel, live audio transitions, and full 5-era run.
- **Unverified:** Remote WAN multiplayer across separate physical machines (only local deterministic `MpAuthority` protocol verified).

---

## 5. REMAINING ISSUES

1. Windows Desktop `.exe` release export was not re-built in this milestone branch (`v0.4.*` EXEs remain untouched per preservation rules; build via `build-release-delivery` when owner approves merging into release).
2. `37` dark comic panels and high-symmetry character rigs are documented for optional artist paintover in the GitHub galleries without overwriting original assets.
