# LIALO — Phase 5: Player Experience, Art Direction & World Quality To-Do List

> **Planning-Only Baseline:** 2026-12-22  
> **Repository / Branch:** `sabyznys-afk/LIALO` (`D:\downpour-godot`) — `feat/ch1-bw-motion-comics`  
> **Inspected Local HEAD:** `e2009df` *(8 commits ahead of `origin/feat/ch1-bw-motion-comics` `53dc5e4`; exported QA baseline `a8dae19`, SHA-256 `474C7A6ECB3745D48378FB3AB694FE0C3A4E20418412EE1D1B3940B084DDEBE6`, `dirty=false`, Godot `4.7.2.stable`, `GL_COMPATIBILITY`)*  
> **Companion Design Report:** [`docs/reports/PHASE5_PLAYER_EXPERIENCE_PLANNING_REPORT.md`](../reports/PHASE5_PLAYER_EXPERIENCE_PLANNING_REPORT.md)  
> **Canonical Index:** Linked from root [`TO-DO-LIST.md`](../../TO-DO-LIST.md)  
> **Total Tasks:** **32** (`P0`: 9 | `P1`: 14 | `P2`: 6 | `P3`: 3) — **28 Current Demo** / **4 Final Release** *(27 Demo-required + 1 optional stretch `P5-28` tagged Final Release / Optional Demo Stretch; 3 P3 Final Release)*

> **Scope Guardrail:** Every task below is **planned, NOT implemented**. Do **not** redesign the 3D Global World Globe visuals, the 3D Battle Table geometry, standard card fronts, official 4 suit emblems (`SuitIdentityRegistry`), Lobby `LIALO` logo, Phase 2 AI/difficulty fixes, or Phase 4.2 CW `+Y` Tiber bridge deck / 25/25 opponent GLB mappings / canonical lore / comic BGM (`bgm_comic_global_opening.mp3`). Do **not** change battle environments in the current external demo (`P5-30` is strictly Final Release).

---

## P0 — Critical Correctness & Player-Facing Bugs (9 Tasks — All Current Demo)

### P5-01 — End-to-End Egypt Developer Access Restoration & Fresh-Save Exported-EXE Verification
1. **Task ID:** `P5-01`
2. **Priority:** `P0`
3. **Area:** Egypt Access & Navigation
4. **Current observed problem:** The project owner still reports being unable to access Ancient Egypt despite prior Phase 4.1/4.2 boolean-flag fixes. Contributing causes verified in source/disk: stale pre-Phase-4 archives remain in `dist/demo/` (and `Windows\Recent\LIALO_Demo_Windows_x64.lnk`), double-clicking `LIALO_Demo.exe` without `--dev-unlock-campaigns` leaves Egypt locked, clicking Egypt's globe landmass is a silent no-op (`global_world_globe_3d.gd:2013`), `zoom_scroll_step()` checks `LialoCatalog.is_era_unlocked()` directly (`L1475`) instead of `_is_era_unlocked_for_globe()`, and `GlobeTravelTransition._abort_failed()` silently bounces back on batch timeout/failure without telling the player why.
5. **Intended result:** On a fresh save launched with `--dev-unlock-campaigns` (or `LIALO_DEV_UNLOCK_CAMPAIGNS=1`), a real player can visibly identify the correct EXE, open the Globe, click Egypt (`AtlasEraPin_antika` or optional safe landmass-to-pin nudge/tooltip hint), enter Ancient Egypt immediately with zero cloud-queue stall and zero save mutation (`era_cleared`, `visited_eras`, `revealed_routes`), enter an Egypt encounter, return to the Globe, and enter Rome. On any travel load failure, a clear localized error toast/recovery action is shown instead of silent bounce-back.
6. **Suggested implementation approach:**
   - Unify all globe unlock checks on `_is_era_unlocked_for_globe()` (fix `zoom_scroll_step()` at `L1475`).
   - Add an unmistakable non-destructive dev-launcher script or shortcut doc pointing **only** to the verified Phase 5 QA EXE (while preserving old `dist/demo/*` archives per policy).
   - Provide subtle clickable-pin affordance or tooltip when clicking directly on an unlocked era's landmass instead of silent no-op at `L2013`.
   - Wire `GlobeTravelTransition.transition_failed` in `CampaignWorldSystem` / `DownpourRoot` to display a visible error state with Retry / Return to Globe.
   - Re-verify the exact full click route inside the extracted exported `LIALO_Demo.exe` on a clean `LIALO_TEST_PROFILE_DIR` (both normal mode = Egypt locked, and dev mode = Egypt & Rome open directly).
7. **Relevant scripts, scenes, assets, or systems:** `scripts/ui/global_world_globe_3d.gd` (`L580–603`, `L933–946`, `L1329–1398`, `L1475`, `L2013`), `scripts/world/campaign_world_system.gd` (`L51–55`, `L98–127`), `scripts/world/globe_travel_transition.gd` (`L269–274`), `scripts/downpour_root.gd` (`_open_region_map` `L3112–3134`), `scripts/lialo_catalog.gd` (`L1565–1594`), `scripts/core/qa_runtime_driver.gd`.
8. **Dependencies:** `None`
9. **Estimated complexity:** `Medium`
10. **Acceptance criteria:**
    - Normal fresh-save launch keeps `antika` and `rim` locked.
    - Dev-unlock fresh-save launch opens `pravek_ua` → Globe → `antika` (Egypt map) → `ANT_01_ABU_SIMBEL` → Globe → `rim` (Rome map) with `0` seconds of cloud-parting wait.
    - `era_cleared`, `visited_eras`, and `revealed_routes` remain byte-identical before and after browsing.
    - `transition_failed` displays visible UI feedback instead of silent cancellation.
11. **Verification method:** Live click-through in extracted exported `LIALO_Demo.exe` (OpenGL 3.3, `1600×900` & `1366×768`) with `--dev-unlock-campaigns`, plus `verify_phase4_1_acceptance.gd`, `verify_phase4_2_acceptance.gd`, and `verify_egypt_rome_campaigns.gd`. Capture `globe_dev_unlock.png`, `egypt_map.png`, `egypt_opponent.png`, and `rome_map.png` from the extracted EXE.
12. **Release target:** `Current Demo (External Testing)`

---

### P5-02 — Fix Floating/Drifting Roman Progression Buttons & Align Station Hitboxes to 3D Anchors
1. **Task ID:** `P5-02`
2. **Priority:** `P0`
3. **Area:** Rome Map — Navigation & Pin Projection
4. **Current observed problem:** Roman progression markers/buttons visually float and lag behind the terrain during pan/zoom. Root causes verified in code: (a) `RegionalEnvDiorama25D.get_camera_state()` (`L846–857`) omits `"default_zoom"`, causing `RegionalMap25D._layout_pins()` (`L541`) to fall back to `def_zoom = 1.0` instead of `0.56` and mis-scale hitboxes; (b) parent `RegionalMap25D._process()` updates 2D pin screen positions one frame ahead of child `SubViewport` rendering during damped camera lerps; (c) Roman station `pts[i]` sample terrain height before pad flattening (`sample_height(x, z, [])`) and sit on empty road coordinates detached from the 9 hardcoded buildings in `rome_campaign_world_builder.gd:656–669`; (d) 2D medallions and `+32px` labels visually drift relative to 3D `TorusMesh` rings (`EncounterLocation3D`).
5. **Intended result:** Every Roman (and Prehistoric/Egypt) progression marker stays pixel-locked to its exact 3D ground station/plinth across all pan, zoom, and window-resize states, with click hitboxes matching visible medallions and zero 1-frame rubber-banding.
6. **Suggested implementation approach:**
   - Add `"default_zoom": _default_zoom()` to `RegionalEnvDiorama25D.get_camera_state()`.
   - Synchronize `_layout_pins()` immediately **after** `sync_camera_now(delta)` updates `_cam` inside the same frame (or drive projection from a `camera_updated` signal emitted after `_apply_camera_transform()`).
   - Sample finalized flattened terrain heights (`sample_height(x, z, pts)`) for `EncounterLocation3D` placement and project from the exact same `world_pos` anchor used by the 3D plinth.
   - Anchor Roman landmark buildings cleanly adjacent to their corresponding station pads (preserving the compact 10-landmark / 9-land + bridge layout) so markers visibly belong to recognizable places rather than empty road tiles.
   - Clamp hover label offset proportionally to zoom so `+32px` never detaches visually from the scaled medallion.
7. **Relevant scripts, scenes, assets, or systems:** `scripts/ui/regional_map_25d.gd` (`L530–624`), `scripts/ui/regional_env_diorama_25d.gd` (`L846–857`, `L919–942`, `L1006–1012`, `L1903–1921`), `scripts/world/rome_campaign_world_builder.gd` (`L148–160`, `L656–669`), `scripts/world/encounter_location_3d.gd` (`L218–260`).
8. **Dependencies:** `None`
9. **Estimated complexity:** `High`
10. **Acceptance criteria:**
    - `get_camera_state()["default_zoom"]` matches `_default_zoom(era_id)`.
    - During active damped pan and zoom sweeps across Rome (`0.34 → 1.15`), pin-to-3D-plinth screen delta stays `<= 1.0 px` on every frame (zero 1-frame lag).
    - Clicking anywhere inside a visible medallion opens its exact encounter; clicking outside does not misfire.
    - Every Roman station visually anchors to a logical road plaza or landmark entrance.
11. **Verification method:** Frame-by-frame pan/zoom projection telemetry test in extracted EXE (`1600×900` & `1366×768`) asserting max drift `<= 1.0 px`, plus inspected close-up/overview screenshots at `zoom = 0.34`, `0.56`, and `1.0`.
12. **Release target:** `Current Demo (External Testing)`

---

### P5-03 — Opening Comic Art Direction Unification — Redesign Panels 2, 3 & 4 + 8-Panel Contact Sheet
1. **Task ID:** `P5-03`
2. **Priority:** `P0`
3. **Area:** Opening Comic Art Direction
4. **Current observed problem:** Side-by-side inspection of `docs/reports/phase4_2_screenshots/1600x900/comic_overview_p1_p8.png` confirms that while `p1`, `p6`, `p7`, and `p8` share cohesive deep-black chiaroscuro engraving/cinematic contrast, `p2` (bright daylight Renaissance scholar + grandfather clock), `p3` (bright storybook Victorian telescope tower on white snow — disconnected building style), and `p4` (bright flat-lit stone brick interior) break visual unity across the 8-panel sequence.
5. **Intended result:** All 8 panels look drawn by the **same artist in the same B&W cinematic woodcut engraving film**, using `p1`, `p6`, and `p8` as primary visual references (deep blacks, crisp white highlights, consistent linework, atmospheric framing, zero sepia, zero book borders). `p2`, `p3`, and `p4` accurately tell the canonical normal-Earth → eccentric stone observatory-temple → tall ~2.8m upright mechanical time-machine console story (`docs/story/LIALO_LORE_CANON.md`).
6. **Suggested implementation approach:**
   - Do **not** regenerate approved panels `p1`, `p6`, `p8` (or `p7` once parity-checked in `P5-05`).
   - Author locked art-direction briefs referencing `p1_L0_bg.png`, `p6_L0_bg.png`, `p8_L0_bg.png` for `p2`, `p3`, and `p4` (and verify `p5` consistency with redesigned `p4`, since `p4` & `p5` share the exact same observatory chamber & ~2.8m upright console).
   - Redesign `p3` exterior as a stark, brooding, dramatic high-contrast mountain-ridge stone observatory-temple (matching `LIALO_LORE_CANON.md` §3 — carved curved dome, arched stone windows, terraced stairs rising out of deep nocturnal black sky, NOT a cozy Victorian storybook tower).
   - Produce a **mandatory 8-panel contact sheet** (`16:9` tiles, zero borders, pure grayscale `max_chroma = 0`) for explicit owner approval **before** integrating into `assets/story/COMIC_GLOBAL_OPENING/`.
   - Note: Asset generation is deferred to implementation phase after approval (zero paid credits in planning phase).
7. **Relevant scripts, scenes, assets, or systems:** `docs/story/LIALO_LORE_CANON.md`, `assets/story/comics/COMIC_GLOBAL_OPENING/p1_L0_bg.png..p8_L0_bg.png`, `docs/reports/phase4_2_screenshots/1600x900/comic_overview_p1_p8.png`, `scripts/campaign/campaign_story_data.gd` (`L74–270`), `tools/unify_opening_comic_bw.py`.
8. **Dependencies:** `None`
9. **Estimated complexity:** `High`
10. **Acceptance criteria:**
    - `p1`, `p6`, `p8` preserved unmodified as master references.
    - Redesigned `p2`, `p3`, `p4` (and `p4`/`p5` console continuity) pass side-by-side 8-panel contact-sheet review with owner sign-off.
    - All 8 panels achieve pure neutral B&W (`max_chroma == 0`), matching shadow density (no daylight flat-grey panels next to ink-black cosmic panels), zero pseudo-text, zero book borders.
11. **Verification method:** Generate 4×2 8-panel contact sheet + live extracted-EXE playback screenshot capture (`comic_overview_p1_p8.png`, `comic_p2.png`, `comic_p3.png`, `comic_p4.png`, `comic_p5.png`) and visual approval via `read_file` + human review.
12. **Release target:** `Current Demo (External Testing)`

---

### P5-04 — Replace Procedural Cyan Comic Lightning Overlays with Hand-Inked Frame-by-Frame B&W FX
1. **Task ID:** `P5-04`
2. **Priority:** `P0`
3. **Area:** Opening Comic VFX
4. **Current observed problem:** `scripts/ui/comic_cutscene_player.gd` (`L927–1047`) draws smooth procedural cyan `draw_circle()` glows and `draw_polyline()` lightning/sparks (`Color(0.74, 0.94, 1.0, ...)`) in `_draw_cinema_fx()` for `"lens_sparks"` (P4) and `"dome_arc_pulse"` (P5), anchored to legacy observatory UV coordinates (`0.440, 0.435`, `0.505, 0.220`). They visibly sit on top of the monochrome artwork as detached generic engine overlays.
5. **Intended result:** Every electrical arc, spark, lever flash, and temporal snap looks hand-inked and engraved directly inside the B&W illustration — white/bone-ivory jagged ink strokes with deep black outer halo framing, animated in stepped frame-by-frame comic cadence (`8–12 fps` aesthetic) interacting naturally with the console casing, dial, and operator.
6. **Suggested implementation approach:**
   - Deprecate the smooth cyan procedural `draw_circle` / `draw_polyline` overlays for `COMIC_GLOBAL_OPENING` (`lens_sparks`, `dome_arc_pulse`).
   - Author a 4–6 frame hand-inked B&W transparent overlay sprite sequence (or masked inked emissive frame pack under `assets/story/comics/COMIC_GLOBAL_OPENING/anim_layers/`) registered precisely to the finalized `P5-03` console dial/switch/lever coordinates.
   - Drive playback via stepped frame swapping inside `ComicCutscenePlayer` (mirroring the clean `artwork_comets` pattern already working on P6), respecting `UiMotion.is_reduced_motion()`.
   - Remove all cyan/blue neon tinting from monochrome opening comic FX (reserve zero off-palette glow layers).
7. **Relevant scripts, scenes, assets, or systems:** `scripts/ui/comic_cutscene_player.gd` (`L911–1048`, `L1559–1588`, `L1690–1735`), `scripts/campaign/campaign_story_data.gd` (`L171`, `L193`), `assets/story/comics/COMIC_GLOBAL_OPENING/anim_layers/`.
8. **Dependencies:** `P5-03`
9. **Estimated complexity:** `Medium`
10. **Acceptance criteria:**
    - Zero cyan/blue procedural `draw_circle()` or smooth `draw_polyline()` arcs appear over P4 or P5.
    - Electrical arcs anchor accurately to the actual drawn dial/switches/lever in the redesigned `P5-03` artwork (zero floating UV offset).
    - Stepped B&W ink FX visually blend seamlessly with surrounding cross-hatching at `1600×900` and `1366×768`.
    - Reduced Motion displays a clean static keyframe without strobing.
11. **Verification method:** Frame-by-frame screenshot strip of P4 & P5 inside extracted `LIALO_Demo.exe` (`t=0.0, 0.5, 1.5, 3.0s`) + `verify_global_opening_cinema.gd` + human visual check.
12. **Release target:** `Current Demo (External Testing)`

---

### P5-05 — Panel 5 Full-Sky Illustrated Animation Overhaul (& Panel 7 Parity Check)
1. **Task ID:** `P5-05`
2. **Priority:** `P0`
3. **Area:** Opening Comic Animation
4. **Current observed problem:** `assets/story/comics/COMIC_GLOBAL_OPENING/p5_L1_mid.png` and `p5_L2_fx.png` are **76-byte blank placeholders**, while `p5_emissive.png` (`397 KB`) only pulses isolated static fragments over `p5_L0_bg.png`. The sky feels like disconnected flickering patches rather than a cohesive animated illustrated sky. Meanwhile, `p7` (`p7_L1_mid.png`, `2.39 MB`) needs a formal parity check against approved `p1`, `p6`, and `p8`.
5. **Intended result:** Panel 5 displays a coherent, living, full-sky atmospheric animation — drifting engraved clouds, subtle celestial arc/light sweep through the observatory arch/sky opening, and unified tonal pulse — while keeping foreground console, lever, and operator crisp and unblurred. Panel 7 is formally audited and preserved unchanged if style-consistent.
6. **Suggested implementation approach:**
   - Separate Panel 5 into genuine clean layers: `p5_L0_bg.png` (full seamless scrolling/breathing sky plate), `p5_L1_mid.png` (moving illustrated cloud/star/energy bands with feathered alpha), and `p5_L2_fg.png` (static crisp foreground observatory dome ribs, console, and operator).
   - Animate the sky layer continuously (horizontal parallax drift + subtle illustrated light sweep across the whole sky opening, masked cleanly behind dome masonry) inside `ComicCutscenePlayer` with OpenGL 3.3 Compatibility shaders or dual-layer cross-panning.
   - Visually compare `p7` alongside `p1`, `p6`, and `p8` in the `P5-03` contact sheet; preserve `p7` as-is unless a minor tonal/contrast level match is needed.
7. **Relevant scripts, scenes, assets, or systems:** `assets/story/comics/COMIC_GLOBAL_OPENING/p5_*.png`, `p7_*.png`, `scripts/ui/comic_cutscene_player.gd` (`L484–500`, `L1559–1620`, `L2270–2310`).
8. **Dependencies:** `P5-03`
9. **Estimated complexity:** `Medium`
10. **Acceptance criteria:**
    - `p5_L1_mid.png` is a genuine layered cloud/sky asset (not a 76-byte blank file).
    - Full sky area moves cohesively behind foreground dome masonry with zero isolated flickering patches and zero bleeding over the operator/console.
    - `p7` parity status documented (preserved or minor levels match logged).
    - Respects `Reduced Motion` (freezes sky parallax cleanly).
11. **Verification method:** Live animated video/frame-strip capture (`t=0s, 2s, 4s, 6s`) from extracted `LIALO_Demo.exe` + `verify_global_opening_cinema.gd` + human visual review.
12. **Release target:** `Current Demo (External Testing)`

---

### P5-06 — Eliminate Main-Thread Loading Spinner Freezes Across Globe→Region & Map→Battle Transitions
1. **Task ID:** `P5-06`
2. **Priority:** `P0`
3. **Area:** Performance & Loading Lifecycle
4. **Current observed problem:** Players see the loading indicator freeze solid and then suddenly jump forward. Verified root causes:
   - **Globe → Region (`globe_travel_transition.gd:225–236`):** `cloud_peak_reached.emit()` calls `DownpourRoot._open_region_map()` → `RegionalEnvDiorama25D.set_era()` synchronously on the main thread in **one frame** (terrain mesh generation + 10–13 GLBs + MultiMesh population + `MeshBatchHelper.merge_static_meshes()`), halting `_spinner.rotation`.
   - **Map → Battle (`downpour_root.gd:2413–2464`, `scene_loading_coordinator.gd:244–268`):** Only 4 coarse activation steps exist, executing giant synchronous blocks (`_ensure_battle_3d()` for the 21.4k-line scene, `_prewarm_battle_shaders_and_fx()`, and `start_battle_cb.call()`).
5. **Intended result:** Smooth, continuously animating loading UI from click to playable screen on every transition (Globe → Region, Map → Battle, Lobby → Globe, Shop), with honest phase progress and zero multi-hundred-millisecond main-thread stalls that freeze the spinner.
6. **Suggested implementation approach:**
   - Refactor `RegionalEnvDiorama25D.set_era()` into a staged builder returning incremental frame-budgeted steps (1: terrain mesh, 2: water/roads, 3: GLB kits batched 2–3/frame, 4: biome MultiMesh population, 5: vignettes/wildlife, 6: `MeshBatchHelper.merge_static_meshes()`), executed via `SceneLoadingCoordinator` while `GlobeTravelTransition` keeps stepping `_spinner`.
   - Split Map → Battle activation in `_launch_battle_async()` into finer incremental steps (instantiate scene shell, build table, load opponent GLB from async batch, compile shaders in small chunks, populate cards/HUD, bind encounter state).
   - Add per-step wall-clock telemetry (`max_step_stall_ms` already tracked in `SceneLoadingCoordinator:259–260`) to log any step exceeding `33 ms` on RTX 4060 / `50 ms` on mid-range hardware.
   - Ensure `GlobeTravelTransition` never drops `_spinner` animation ticks during `CLOUD_PASS` (drive rotation continuously until `REVEAL` begins).
7. **Relevant scripts, scenes, assets, or systems:** `scripts/world/globe_travel_transition.gd` (`L178–243`, `L438–491`), `scripts/world/campaign_world_system.gd` (`L98–127`), `scripts/core/scene_loading_coordinator.gd` (`L202–268`), `scripts/ui/regional_env_diorama_25d.gd` (`L600–677`), `scripts/downpour_root.gd` (`L2345–2465`, `L3112–3134`).
8. **Dependencies:** `None`
9. **Estimated complexity:** `High`
10. **Acceptance criteria:**
    - Zero skipped/frozen frames >`100 ms` on spinner during Globe → Prehistoric/Egypt/Rome and Map → Battle transitions on RTX 4060 (target max single-step stall `< 33 ms`).
    - Loading indicator visibly ticks on every rendered frame throughout the transition (`render_frames_during_job` increases smoothly without sudden multi-second pauses).
    - Cancel/Escape during `ALIGN`/`DIVE`/`CLOUD_PASS` safely rolls back without orphaned nodes or broken state.
11. **Verification method:** Instrumentation log of `SceneLoadingCoordinator.get_last_job_metrics()` (`max_step_stall_ms`, `render_frames_during_job`) across cold-boot Globe → Prehistory → Battle, Globe → Egypt → Battle, and Globe → Rome → Battle in extracted `LIALO_Demo.exe`.
12. **Release target:** `Current Demo (External Testing)`

---

### P5-07 — Establish New LIALO Global UI Color Palette & Typography System in `LialoTheme`
1. **Task ID:** `P5-07`
2. **Priority:** `P0`
3. **Area:** UI Design System (Palette & Typography)
4. **Current observed problem:** The interface is overly brown and yellow across buttons, contextual panels, encounter cards, loading screens, and `Continue to Campaign`, driven by `LialoTheme` (`BG_WALNUT #17110C`, `BORDER_GOLD #D6A84C`, `TEXT_GOLD #FFE076`) plus duplicated hardcoded brown/gold constants in `campaign_hud_common.gd:27–30`, `regional_map_25d.gd:509–524`, `comic_cutscene_player.gd:358`, `globe_travel_transition.gd:399`, and `snake_loading_screen.gd`.
5. **Intended result:** A cohesive, modern, premium **Obsidian Slate & Suit-Heraldry** design system documented with exact hex/RGBA tokens and implemented in `LialoTheme` as the single source of truth — neutral deep-charcoal surfaces, crisp aged-ivory typography, restrained steel/pewter hairlines, accents derived from the 4 official card suit emblems (Heart crimson, Leaf forest jade, Acorn warm umber, Bell antique brass used sparingly), and a clear Display/Heading/Body/Button typographic hierarchy respecting all 10 locales.
6. **Suggested implementation approach:**
   - Replace brown-heavy defaults in `scripts/ui/lialo_theme.gd` with the documented **Obsidian Slate & Suit-Heraldry** tokens (see Report §6).
   - Provide reusable state builders in `LialoTheme` covering `normal`, `hover`, `pressed`, `disabled`, `locked`, `focus`, `primary_cta`, `secondary_cta`, `danger`, and `dev_badge`.
   - Define standardized font roles, sizes, outline thicknesses, letter spacing, and padding tokens while keeping `refresh_font_fallbacks()` intact for CJK/Cyrillic/Symbols across all 10 locales.
   - Remove hardcoded local walnut/gold constants in UI widgets so future palette tweaks happen in one file.
   - Explicitly **exclude** the 3D Globe appearance, 3D Battle Table wood/cloth, and standard playing-card faces.
7. **Relevant scripts, scenes, assets, or systems:** `scripts/ui/lialo_theme.gd` (`L1–336`), `scripts/ui/ui_motion.gd`, `scripts/ui/lialo_icons.gd`, `assets/fonts/LialoDisplay.ttf`, `assets/fonts/LialoCampaignTitle.ttf`, `assets/fonts/LialoBody.ttf`, `assets/ui/suits/official/*.png`.
8. **Dependencies:** `None` (owner sign-off on final Obsidian Slate mockup before implementation — see Report §19)
9. **Estimated complexity:** `Medium`
10. **Acceptance criteria:**
    - All semantic UI palette tokens and 10 button/panel states centralized in `LialoTheme`.
    - WCAG AA contrast ratio (`>= 4.5:1`) verified for primary/secondary body text and button labels across dark slate surfaces.
    - Zero brown/yellow dominance in core UI tokens; antique brass reserved strictly for high-signal focus/selected states (`< 10%` visual surface area).
    - All 10 locales render cleanly with zero missing glyphs (`verify_i18n.py --require-all-10`).
11. **Verification method:** Automated contrast & theme-token audit script, `verify_i18n.py`, and style-guide preview capture rendered in OpenGL 3.3 showing every button/panel/badge state at `1600×900` & `1366×768`.
12. **Release target:** `Current Demo (External Testing)`

---

### P5-08 — Redesign Enter Duel & Reusable Transition Loading Screen Around LIALO Logo & Official Suit Emblems
1. **Task ID:** `P5-08`
2. **Priority:** `P0`
3. **Area:** Loading Screen & Transitions
4. **Current observed problem:** `SnakeLoadingScreen` (`scripts/ui/snake_loading_screen.gd`) uses the old dark-brown/yellow Ouroboros styling and visually clashes with the desired modern premium transition when clicking **Enter Duel**. Additionally, `GlobeTravelTransition` maintains its own separate mini walnut progress box (`globe_travel_transition.gd:388–457`).
5. **Intended result:** A distinct, polished, reusable transition loading screen used cleanly across Enter Duel (and harmonized with Globe → Region / Shop transitions), featuring the official `LIALO` logo (`title_lialo.png`), subtle animated composition incorporating the 4 official suit emblems (`cerven`, `zelen`, `zalud`, `gula`), Obsidian Slate & Ivory styling from `P5-07`, honest non-blocking progress bar + phase label, and smooth fade-out directly onto the battle table. Separate clearly from the startup intro video (`Fujira Studios`).
6. **Suggested implementation approach:**
   - Extend `SnakeLoadingScreen` with a new cohesive visual mode (`SUIT_HERALDRY` / default for Enter Duel) using `title_lialo.png`, subtle dark-slate vignette background, gently orbiting/pulsing 4 official transparent suit emblems (`SuitIdentityRegistry`), crisp progress bar, and localized phase text (e.g., `"Preparing opponent..."`, `"Setting the table..."`).
   - Route `GlobeTravelTransition`'s HUD panel and spinner through the same `LialoTheme` Obsidian Slate tokens & shared progress-bar component so there are no duplicate visual languages.
   - Keep `SnakeLoadingScreen` decoupled from startup intro playback.
   - Verify honest progress updates fed by `P5-06`'s incremental coordinator steps and zero visual flash on completion.
7. **Relevant scripts, scenes, assets, or systems:** `scripts/ui/snake_loading_screen.gd` (`L1–679`), `scripts/world/globe_travel_transition.gd` (`L370–491`), `scripts/core/scene_loading_coordinator.gd`, `scripts/core/suit_identity_registry.gd`, `assets/lobby/title_lialo.png`, `assets/ui/suits/official/*.png`, `shaders/ouroboros_eye_loading.gdshader`.
8. **Dependencies:** `P5-06`, `P5-07`
9. **Estimated complexity:** `Medium`
10. **Acceptance criteria:**
    - Enter Duel loading screen is visually distinct from main menu and clearly branded with `LIALO` + 4 official suit emblems.
    - Matches `P5-07` Obsidian Slate palette (zero heavy brown/yellow boxes).
    - Progress bar and animated emblem loop update continuously with zero freezes across Enter Duel and Globe → Region transitions.
    - Reduced Motion disables orbiting/sweeping motion cleanly while preserving readable progress.
11. **Verification method:** Live mid-load screenshot capture (`t = 25%, 60%, 95%`) + frame-continuity log from extracted `LIALO_Demo.exe` at `1600×900` & `1366×768`.
12. **Release target:** `Current Demo (External Testing)`

---

### P5-09 — Repair Audio Playback Bugs & Unify Competing BGM/Ambience Pipelines
1. **Task ID:** `P5-09`
2. **Priority:** `P0`
3. **Area:** Audio System Architecture & Bug Fixes
4. **Current observed problem:** Audio occasionally behaves inconsistently across transitions. Verified architectural defects in source:
   - **Dual competing BGM engines:** `GameAudio` (`_bgm_decks` crossfade engine) fights with `DownpourRoot`'s separate `bgm_player`, `battle_bgm_players`, and `power_bgm_player` (`downpour_root.gd:1088–1165`), issuing hard `ga.call("stop_bgm")` cuts mid-transition.
   - **Detuned region map audio:** `downpour_root.gd:1139` hardcodes `bgm_player.pitch_scale = 0.93` on regional maps, distorting tracks noticeably.
   - **Missing Prehistoric music config:** `MusicDirector.ERA_POOL_CONFIG` (`scripts/core/music_director.gd:30–85`) omits `"pravek_ua"` entirely.
   - **Broken comic cue name:** `campaign_story_data.gd:282` (`COMIC_PRAVEK_UA_INTRO`) references non-existent `"ambient_steppe"`.
   - **Double volume/mute paths:** `GameAudio` manages Music/Ambience/SFX/UI bus levels while `DownpourRoot._calc_vol_db()` applies redundant per-player attenuation.
5. **Intended result:** One authoritative BGM/Ambience playback path through `GameAudio` + `MusicDirector`, smooth crossfades across Lobby ↔ Comic ↔ Globe ↔ Region ↔ Battle ↔ Victory/Defeat, zero pitch distortion, zero overlapping tracks, zero audio lingering after scene exit, and valid music cues for `pravek_ua` and `COMIC_PRAVEK_UA_INTRO`.
6. **Suggested implementation approach:**
   - Migrate `DownpourRoot`'s BGM playback calls onto `GameAudio.play_bgm_stream()` (using its dual-deck crossfade) and retire redundant hard `stop_bgm()` cuts except on intentional silence/quit.
   - Remove the hardcoded `pitch_scale = 0.93` warp on region maps.
   - Add `"pravek_ua"` entry to `MusicDirector.ERA_POOL_CONFIG` and `VERIFIED_BGM_PATHS` (routing cleanly to an existing verified track until a bespoke prehistoric stem exists — zero paid audio in this phase).
   - Fix `"ambient_steppe"` in `campaign_story_data.gd:282` to reference an existing verified track or explicit empty string.
   - Standardize volume control exclusively at the `AudioServer` bus layer (`Master`, `Music`, `SFX`, `Ambience`, `UI`), keeping per-track dB strictly as relative mastering trim.
   - Ensure `comic_cutscene_player.gd` cleanly hands BGM ownership back on skip, finish, or replay (zero double-start).
7. **Relevant scripts, scenes, assets, or systems:** `scripts/core/game_audio.gd` (`L1–378`), `scripts/core/music_director.gd` (`L1–168`), `scripts/downpour_root.gd` (`L658–666`, `L1088–1165`, `L1845–1955`, `L2584`), `scripts/ui/comic_cutscene_player.gd` (`L806–825`), `scripts/campaign/campaign_story_data.gd` (`L282`).
8. **Dependencies:** `None`
9. **Estimated complexity:** `High`
10. **Acceptance criteria:**
    - Single active BGM player during every screen transition (`active_bgm_players <= 1` excluding brief crossfade `<= 0.9s`).
    - Zero audio lingering after exiting comic/battle/shop back to Lobby or Globe.
    - Zero `pitch_scale != 1.0` detuning on region maps.
    - `MusicDirector` resolves valid existing audio files for `pravek_ua`, `antika`, `rim`, and `COMIC_PRAVEK_UA_INTRO` with zero missing-cue errors.
    - `LIALO_AUDIO_DIAG=1` confirms clean bus levels and active players across full playthrough.
11. **Verification method:** Automated transition audit script checking active players + `LIALO_AUDIO_DIAG=1` log across Lobby → Comic → Replay → Skip → Globe → Prehistory → Battle → Victory → Egypt → Rome → Defeat → Lobby, plus mandatory human speaker listening pass on extracted `LIALO_Demo.exe`.
12. **Release target:** `Current Demo (External Testing)`

---

## P1 — High-Impact Presentation Improvements (14 Tasks — All Current Demo)

### P5-10 — Roll Out New UI Palette & Typography Across Campaign HUD, `Continue to Campaign`, Map Pills, Modals & Dev Badges
1. **Task ID:** `P5-10`
2. **Priority:** `P1`
3. **Area:** UI Redesign — Global Rollout
4. **Current observed problem:** Even after updating `LialoTheme`, brown/yellow remains hardcoded in `campaign_hud_common.gd` (`WALNUT_HEX`, `GOLD_HEX`), `regional_map_25d.gd` (`L509–524` hover pills), `comic_cutscene_player.gd:358` (`Continue to Campaign` button), `global_world_globe_3d.gd` (`DevUnlockBadge` & top corner pills — preserve the globe sphere itself!), and lobby wood/gold accents.
5. **Intended result:** Every non-preserved UI surface — `Continue to Campaign`, campaign top bars, `← GLOBE` / `DECK` / `SHOP`, zoom dock, hover station pills, focus indicators, locked/unlocked states, and `DEV` badges — shares the refined `P5-07` Obsidian Slate & Suit-Heraldry aesthetic consistently.
6. **Suggested implementation approach:**
   - Replace hardcoded `WALNUT_HEX`, `PARCHMENT_HEX`, `GOLD_HEX`, and `Color(0.11, 0.075, 0.045, ...)` literals across `campaign_hud_common.gd`, `regional_map_25d.gd`, `comic_cutscene_player.gd`, and `global_world_globe_3d.gd` UI chrome with `LialoTheme` tokens.
   - Restyle `Continue to Campaign` on comic Panel 8 with crisp high-contrast Obsidian Slate + ivory typography + subtle brass/crimson accent rim (zero brown plank).
   - Update locked/unlocked/hover/pressed/disabled/focus indicators across all campaign HUD buttons and modal popups.
   - Do **not** alter the 3D Globe shaders/continents/clouds or standard battle table/cards.
7. **Relevant scripts, scenes, assets, or systems:** `scripts/ui/campaign_hud_common.gd` (`L27–30`, `L113–575`), `scripts/ui/regional_map_25d.gd` (`L505–525`, `L831–857`), `scripts/ui/comic_cutscene_player.gd` (`L354–366`), `scripts/ui/global_world_globe_3d.gd` (`L964–1167`, `L2140–2192`), `scripts/downpour_root.gd` (DevBuildIdentityBadge).
8. **Dependencies:** `P5-07`
9. **Estimated complexity:** `High`
10. **Acceptance criteria:**
    - Zero stray brown/yellow hardcoded panel/button colors remain in `campaign_hud_common.gd`, `regional_map_25d.gd`, or `Continue to Campaign`.
    - Consistent padding, corner radii, typography hierarchy, and readable contrast across `1600×900` and `1366×768`.
    - 3D Globe visual look unchanged.
11. **Verification method:** Side-by-side before/after screenshots from extracted `LIALO_Demo.exe` (Comic P8, Globe HUD chrome, Prehistoric/Egypt/Rome maps, Deck Builder, Shop) + `grep` check for legacy `#17110C`/`#D6A84C` overrides.
12. **Release target:** `Current Demo (External Testing)`

---

### P5-11 — Redesign Encounter Selection & Contextual Intro Panels (`Mammoth Steppe` & All Stops)
1. **Task ID:** `P5-11`
2. **Priority:** `P1`
3. **Area:** Encounter Selection UI
4. **Current observed problem:** The contextual intro panel (`_context_intro_card` in `campaign_hud_common.gd:412–498`) and permanent `_encounter_card` (`L292–385`) feel generic and overly brown/yellow when selecting `Mammoth Steppe` (note: owner confirmed keeping the encounter name and description, just elevating presentation).
5. **Intended result:** A deliberate, sleek, scannable encounter card and contextual intro panel aligned with `P5-07`: crisp Obsidian Slate backing, clear typographic hierarchy (location title → encounter-type badge → opponent name → short flavor/rule summary), generous spacing, strong **Enter Duel** primary CTA, subtle secondary **Story** button, and smooth hover/open motion.
6. **Suggested implementation approach:**
   - Restyle `_context_intro_card` and `_encounter_card` using `LialoTheme` tokens and clear visual zoning (header band, metadata pill strip, body description, bottom CTA bar).
   - Color-code encounter-type badges cleanly (`DUEL`, `TRIAL`, `CONTRACT`, `EVENT`, `ELITE`, `BOSS`) using muted official suit-heraldry accents instead of harsh yellow.
   - Make `Enter Duel` the unmistakable primary button (crisp contrast, subtle hover lift via `UiMotion.attach_hover_lift`).
   - Preserve exact encounter names, localized descriptions, whisper lines, and objective rules.
   - *(Note: User wrote "Mammoth Steep" in feedback; canonical UI string is `Mammoth Steppe` — double-check CS/EN strings for any typo.)*
7. **Relevant scripts, scenes, assets, or systems:** `scripts/ui/campaign_hud_common.gd` (`L292–499`, `L590–660`), `scripts/ui/regional_map_25d.gd` (`L348–371`), `scripts/campaign/campaign_encounter_atlas.gd`.
8. **Dependencies:** `P5-07`, `P5-10`
9. **Estimated complexity:** `Medium`
10. **Acceptance criteria:**
    - Encounter name, opponent, badge, description, and `Enter Duel` remain immediately readable at `1600×900`, `1366×768`, and Large Text accessibility mode.
    - Zero brown/yellow dominance; clear primary vs secondary button hierarchy.
    - Opens/closes cleanly on marker click, outside-click, or `✕` button with zero stuck focus.
11. **Verification method:** Exported-EXE screenshots of `Mammoth Steppe` (Prehistory), `Abu Simbel` (Egypt), and `Bosporus Harbor` / `Roma` (Rome) in normal and hover states at `1600×900` & `1366×768`.
12. **Release target:** `Current Demo (External Testing)`

---

### P5-12 — Implement Smooth Non-Flickering Typewriter Hover Title (`Prehistoric Ukraine`) on First Prehistoric Station
1. **Task ID:** `P5-12`
2. **Priority:** `P1`
3. **Area:** Campaign Map Interaction
4. **Current observed problem:** Hovering over the first Prehistoric Ukraine encounter point displays a static label pill (`Mammoth Steppe`) rather than introducing the campaign title `Prehistoric Ukraine` with a polished letter-by-letter typewriter reveal.
5. **Intended result:** Hovering over the first Prehistoric station smoothly reveals `Prehistoric Ukraine` (localized via `LialoI18n`) character-by-character with clean typography, zero flicker, zero text overlap, natural cancel/reset on mouse-exit, and zero per-frame restarts.
6. **Suggested implementation approach:**
   - Add a small reusable typewriter controller state (`_tw_target_text`, `_tw_elapsed`, `_tw_char_idx`, `_tw_active`) inside `RegionalMap25D` (avoiding per-frame re-triggers by guarding on `_hovered_idx != _prev_tw_idx`).
   - Use Godot's `Label.visible_characters` (never mutating `Label.text` length to prevent horizontal layout jitter/re-centering!).
   - Tune pacing around `~28–36 ms` per character (`~0.55–0.70s` total) with instant full-text reveal under `Reduced Motion`.
   - On `mouse_exited`, gracefully fade out and reset state; reserve the campaign typewriter subtitle strictly for station index `0` on `pravek_ua` (never obscuring the encounter's own name pill).
7. **Relevant scripts, scenes, assets, or systems:** `scripts/ui/regional_map_25d.gd` (`L435–446`, `L471–529`, `L609–624`), `scripts/ui/campaign_hud_common.gd` (`ERA_TITLES`), `scripts/ui/ui_motion.gd`.
8. **Dependencies:** `P5-10`
9. **Estimated complexity:** `Low`
10. **Acceptance criteria:**
    - Hovering station `0` on `pravek_ua` types `Prehistoric Ukraine` cleanly with zero box resizing, zero flicker, and zero overlap with `Mammoth Steppe`.
    - Keeping the cursor stationary does NOT restart the animation.
    - Moving away cleanly cancels/resets; re-hovering replays once from character `0`.
    - Reduced Motion shows the complete string instantly.
11. **Verification method:** Interactive hover-in / hold / hover-out / re-hover test in extracted `LIALO_Demo.exe` with frame captures at `t=0.1s, 0.35s, 0.8s` and Reduced Motion toggle check.
12. **Release target:** `Current Demo (External Testing)`

---

### P5-13 — Sculpt Multi-Zone 3D Terrain Elevation Across the 5× Prehistoric Ukraine Map
1. **Task ID:** `P5-13`
2. **Priority:** `P1`
3. **Area:** Prehistoric Ukraine — Terrain Elevation
4. **Current observed problem:** Inspected `pravek_overview.png` shows that despite the northern mountain ridge, the playable Prehistoric steppe floor (`regional_env_diorama_25d.gd:1037–1066`) still reads too flat (`±0.23` height undulation with flattened pads clamped to `[0.28, 1.35]`).
5. **Intended result:** Clearly legible topographic storytelling from West to East across the 5 biomes: broad river valley depression, sculpted riverbank bluffs, rolling steppe hills, elevated rocky highland plateau (`PRV_03_IVORY_TRIAL`), descending forest-edge terraces (`PRV_04`), and sheltered woodland clearing (`PRV_05`).
6. **Suggested implementation approach:**
   - Replace low-amplitude sine noise in `_sample_terrain_h("pravek_ua", ...)` with deliberate sculpted elevation zones (`valley`, `steppe_hills`, `riverbank_bluff`, `highland_plateau`, `forest_terrace`, `northern_ridge`) spanning ~`0.0 m` riverbed up to `~3.2 m` playable highland overlook and `~7.0 m` northern backdrop peaks.
   - Flatten only tight local station pads (radius `3.4–4.2`) **at each biome's natural elevation** (instead of clamping everything down to `[0.28, 1.35]`).
   - Re-verify road slope continuity across the river bridge approach and update all `CampaignBiomePopulator` / `EncounterLocation3D` / wildlife height queries to use the same finalized height function.
7. **Relevant scripts, scenes, assets, or systems:** `scripts/ui/regional_env_diorama_25d.gd` (`L1037–1066`, `L1126–1218`), `scripts/world/campaign_biome_populator.gd`, `scripts/world/encounter_location_3d.gd`.
8. **Dependencies:** `None`
9. **Estimated complexity:** `Medium`
10. **Acceptance criteria:**
    - Elevation difference between Desna riverbed, steppe floor, highland overlook, and northern peaks clearly reads in both overview and oblique close-up shots (`height_stddev` measurably increased over Phase 4.2 baseline).
    - Zero floating huts, trees, rocks, or encounter plinths; all 5 encounter markers remain fully visible and clickable.
    - Dirt road climbs hills smoothly without z-fighting or sharp clipping.
11. **Verification method:** Overview, side-oblique, highland, and riverbank screenshots from extracted `LIALO_Demo.exe` at `1600×900` & `1366×768` + automated height-range & prop-grounding audit.
12. **Release target:** `Current Demo (External Testing)`

---

### P5-14 — Fix Prehistoric Grass Close-Up Graininess & Sharpen Rock Silhouettes / Waterfall Cliffs
1. **Task ID:** `P5-14`
2. **Priority:** `P1`
3. **Area:** Prehistoric Ukraine — Materials, Rocks & Cliffs
4. **Current observed problem:** Ground grass appears excessively grainy when zooming in, and rock/waterfall forms look slightly soft. Verified root causes:
   - `pravek_ua_steppe_grass.png` (`1024×1024`), `pravek_ua_forest_soil.png` (`1024×1024`), `pravek_steppe_rock_{albedo,normal}.png` (`1024×1024`), and `rome_tuscan_grass_normal.png` (`512×512`) **all have `mipmaps/generate=false`**.
   - `shaders/campaign_terrain_3d.gdshader:4–9` lacks `filter_linear_mipmap_anisotropic`, boosts contrast via `tex_l * 1.28`, pairs mismatched `rome_tuscan_grass_normal.png` (`normal_strength = 0.85`, `tex_scale = 0.14`) onto steppe grass, and has zero distance-based macro/micro detail blend.
   - Prehistoric waterfall cliffs (`regional_env_diorama_25d.gd:1436`) use smooth `SphereMesh` blobs instead of crisp rocky cliff geometry.
5. **Intended result:** Crisp, natural steppe grass at both overview and zoomed close-up cameras (zero noisy shimmering/grain), sharper faceted rock silhouettes and coherent roughness/normal maps, and real rocky waterfall cliff geometry.
6. **Suggested implementation approach:**
   - Enable `mipmaps/generate=true` (and appropriate VRAM compression) in `.import` configs for `pravek_ua_steppe_grass.png`, `pravek_ua_forest_soil.png`, and `pravek_steppe_rock_{albedo,normal}.png`.
   - Update `shaders/campaign_terrain_3d.gdshader` to use `filter_linear_mipmap_anisotropic` and add dual-scale distance-blended sampling (broader macro grass variation at overview + softened micro blade detail close-up, toned down `tex_l` multiplier and matched normal strength `0.42–0.55`).
   - Author/generate a matched normal map for `pravek_ua_steppe_grass.png` (stop reusing `rome_tuscan_grass_normal.png`!).
   - Replace `SphereMesh` waterfall cliffs (`L1436`) with existing angular rock GLBs (`rock_cluster_c.glb` / `rock_spire_d.glb` / `crag`) plus subtle normal/roughness tuning for sharper rock edges.
7. **Relevant scripts, scenes, assets, or systems:** `assets/campaigns/pravek_ua/environment/ground/pravek_ua_steppe_grass.png(.import)`, `pravek_ua_forest_soil.png(.import)`, `assets/textures/terrain/pravek_steppe_rock_{albedo,normal}.png(.import)`, `shaders/campaign_terrain_3d.gdshader` (`L4–103`), `scripts/ui/regional_env_diorama_25d.gd` (`L1189–1216`, `L1412–1498`), `assets/campaigns/pravek_ua/environment/rocks/*.glb`.
8. **Dependencies:** `P5-13`
9. **Estimated complexity:** `Medium`
10. **Acceptance criteria:**
    - `mipmaps/generate=true` verified on all Prehistoric ground/rock `.import` files.
    - Close-up grass zoom (`zoom = 1.24`) shows clean natural tufts with zero high-frequency salt-and-pepper grain or harsh tiling grid.
    - Waterfall headwall uses angular rock meshes (zero `SphereMesh` boulders) with crisp lighting edges.
    - OpenGL 3.3 Compatibility frame time unchanged or improved.
11. **Verification method:** Close-up (`zoom = 1.24`) and overview (`zoom = 0.56`) screenshots of grass, rock outcrops, and waterfall headwall from extracted `LIALO_Demo.exe`, plus `.import` mipmap check.
12. **Release target:** `Current Demo (External Testing)`

---

### P5-15 — Rebuild Prehistoric Bridge Stone/Wood Abutments to Replace Flat Grey Blocks
1. **Task ID:** `P5-15`
2. **Priority:** `P1`
3. **Area:** Prehistoric Ukraine — Timber Bridge
4. **Current observed problem:** Visually inspected `docs/reports/phase4_2_screenshots/1600x900/pravek_bridge.png` clearly shows two flat, blocky, untextured light-grey rectangular abutment blocks sitting awkwardly at both ends of `prv_river_timber_bridge.glb`.
5. **Intended result:** Convincing Paleolithic timber-and-fieldstone river crossing — irregular stacked dry-stone bank buttresses with textured stone/earth materials, embedded lashings/timber posts meeting compacted dirt approaches organically, zero grey cubes, and preserved exact bridge/road alignment.
6. **Suggested implementation approach:**
   - Replace the flat rectangular abutment slabs in `prv_river_timber_bridge.glb` (via Blender source edit + GLB export, preserving exact bounding span, pivot, and road join height) with sculpted stacked river stones, splayed earth-berm shoulders, and weathered log cribwork.
   - Apply textured `pravek_steppe_rock_albedo/normal` (with mipmaps from `P5-14`) and `pravek_bridge_timber_albedo.png` (no flat untextured grey material).
   - Blend embankment ends naturally into the terrain heightfield & dirt road approach without leaving straight geometric edges.
7. **Relevant scripts, scenes, assets, or systems:** `assets/campaigns/pravek_ua/environment/buildings/prv_river_timber_bridge.glb`, `prv_river_timber_bridge_pravek_bridge_timber_albedo.png`, `scripts/ui/regional_env_diorama_25d.gd` (`L1328–1388`), `assets/textures/terrain/pravek_steppe_rock_*.png`.
8. **Dependencies:** `None` *(pair visually with `P5-14` rock texture mipmaps)*
9. **Estimated complexity:** `Medium`
10. **Acceptance criteria:**
    - Zero flat light-grey rectangular cubes at either end of the Prehistoric bridge.
    - Dirt road connects flush to timber deck on both riverbanks with zero gap or water bleed-through.
    - Stones display irregular natural silhouettes and textured rock shading at close-up zoom.
11. **Verification method:** Close-up (`zoom = 1.20`) and overview screenshots of `pravek_bridge.png` from extracted `LIALO_Demo.exe` at `1600×900` & `1366×768`.
12. **Release target:** `Current Demo (External Testing)`

---

### P5-16 — Fix Prehistoric Backwards-Flying Birds (`sign(spd)` Bug), Population, Speed & Obstacle Clearance
1. **Task ID:** `P5-16`
2. **Priority:** `P1`
3. **Area:** Prehistoric Ukraine — Wildlife
4. **Current observed problem:** Verified exact bug in `scripts/world/campaign_ambient_wildlife.gd`: line `139` multiplies odd-indexed birds' angular speed by `-1.0` (`speed * (1.0 if i % 2 == 0 else -1.0)`), **but lines `66–67` compute velocity `dx = -sin(ang) * rx`, `dz = cos(ang) * rz` WITHOUT multiplying by `sign(spd)`** — so **half of all birds (4 of 8 in Prehistory) fly 180° backwards tail-first!** Additionally, `8` birds is visually crowded, speed `0.14 / 0.20` feels sluggish, and there is no clearance against terrain/trees/pins.
5. **Intended result:** Fewer birds (`3–4` total on Prehistory: e.g., `2` steppe hawks + `2` woodland birds), noticeably brisker natural soaring speed, **100% forward-facing flight along actual velocity tangent**, smooth curved banking turns, verified wing orientation/flapping, and altitudes safely clear of trees, mountain peaks, huts, and clickable station pins.
6. **Suggested implementation approach:**
   - Multiply tangent vector by `signf(spd)`: `dx = -sin(ang) * rx * dir_s`, `dz = cos(ang) * rz * dir_s` before `atan2(dx, dz)` (also verify same fix covers Egypt & Rome soaring birds sharing line `68`).
   - Confirm exported GLB forward axis in `prv_steppe_hawk.glb` and `prv_woodland_bird.glb` matches `inst.rotation.y = PI` (`L123`) visually while flying along `+X`, `+Z`, `-X`, `-Z`.
   - Reduce `pravek_ua` bird counts (`4 + 4 → 2 + 2` or `2 + 1`), raise speeds moderately (`0.14 → 0.28`, `0.20 → 0.34`), add gentle bank tilt (`rotation.z` proportional to curvature), and sample minimum altitude `max(base_y, height_fn(px, pz) + 4.8)` so birds never clip mountains or trees.
   - Route wildlife orbit count through `P5-29` graphics quality scaling when implemented.
7. **Relevant scripts, scenes, assets, or systems:** `scripts/world/campaign_ambient_wildlife.gd` (`L27–39`, `L54–75`, `L98–143`), `assets/models/wildlife/prv_steppe_hawk.glb`, `assets/models/wildlife/prv_woodland_bird.glb`.
8. **Dependencies:** `P5-13` *(to clear raised highland peaks cleanly)*
9. **Estimated complexity:** `Low`
10. **Acceptance criteria:**
    - Dot product between bird world forward vector and instantaneous velocity vector is `>= 0.99` for **every** bird across a full `360°` orbit (zero backwards flight).
    - Prehistoric bird count reduced from `8` to `3–4`.
    - Minimum clearance `>= 2.5` units above highest terrain/tree canopy underneath path; zero overlap with clickable pin medallions.
    - Flight speed feels brisk and organic without frantic buzzing.
11. **Verification method:** Automated unit test asserting `forward.dot(vel.normalized()) >= 0.99` for all birds on all eras + multi-frame video/screenshot sequence from extracted `LIALO_Demo.exe`.
12. **Release target:** `Current Demo (External Testing)`

---

### P5-17 — Add Selective OpenGL 3.3-Safe Atmospheric Cloud Layers to Campaign Maps
1. **Task ID:** `P5-17`
2. **Priority:** `P1`
3. **Area:** Campaign Map Atmosphere
4. **Current observed problem:** Prehistoric Ukraine lacks atmospheric depth/cloud framing across high valleys and horizon edges, while campaign map overviews can benefit from restrained, drifting clouds that never obstruct gameplay markers.
5. **Intended result:** Cohesive, subtle, translucent drifting clouds and valley mist placed selectively **only where they add atmospheric framing** (outer horizon perimeter, distant northern mountain ridge flanks, optional high-altitude wisps moving softly across unused corners) — zero obstruction over roads, bridges, or encounter pins, and zero clutter on dense urban maps or battle screens.
6. **Suggested implementation approach:**
   - Implement a lightweight reusable horizon/high-altitude cloud band component using soft feathered alpha quads or `egypt_cloud_bank.glb` with OpenGL 3.3-safe unshaded transparent shader, respecting `Reduced Motion`.
   - Follow explicit placement matrix from Report §7.7:
     - **Add value:** Prehistoric Ukraine northern peaks/perimeter & distant valley haze; Egypt far desert horizon; Rome Apennine horizon & western sea edge.
     - **Keep minimal / skip:** Direct center above active roads, timber/stone bridges, clickable pin hitboxes, tight encounter close-ups, and all Battle Table views.
   - Expose cloud density toggle to `P5-29` graphics quality presets (`0` on Low if needed for fill-rate).
7. **Relevant scripts, scenes, assets, or systems:** `scripts/ui/regional_env_diorama_25d.gd`, `scripts/world/rome_campaign_world_builder.gd` (`L960–979`), `scripts/world/egypt_campaign_world_builder.gd`, `assets/map/woodcut_storm_cloud.png`.
8. **Dependencies:** `P5-13`
9. **Estimated complexity:** `Medium`
10. **Acceptance criteria:**
    - Clouds never cover any station marker, bridge, or road center at default or zoomed-out overview camera angles.
    - Subtle slow drift stops cleanly when `Reduced Motion` is enabled.
    - Zero visible hard card-edge clipping against mountain silhouettes; `< 0.4 ms` GPU cost in OpenGL 3.3 Compatibility.
11. **Verification method:** Overview screenshots at default and min-zoom across Prehistory, Egypt, and Rome from extracted `LIALO_Demo.exe` + GPU timing check.
12. **Release target:** `Current Demo (External Testing)`

---

### P5-18 — Battle HUD Cleanup — Remove `LOG` Button/Container, Move `Veto Hand [V]` into `?` Help Drawer & Polish `?` Button Animation
1. **Task ID:** `P5-18`
2. **Priority:** `P1`
3. **Area:** Battle HUD
4. **Current observed problem:** Inspected `mixed_suit_hand.png` confirms: (a) the top-right `LOG` button (`MiniRelicChargePill` / `CombatLogDrawer.log_toggle_btn` at `combat_log_drawer.gd:25–47`) still occupies screen space; (b) `Veto Hand [V]` (`VetoStandalonePanel`, `battle_table_3d.gd:10298–10342`) still sits independently at bottom-left instead of inside the `?` Help drawer (`CardGuideBtn`, `L10926`); (c) the `?` Help button needs refined hover/click animation and visual alignment with the `P5-07` UI system.
5. **Intended result:** Cleaner battle frame with zero empty UI container left where `LOG` was, `Veto Hand [V]` cleanly accessible inside the `?` Actions & Help drawer alongside preserved How to Play / Controls / Settings content (confirming whether `Veto Game` moves alongside it — see Report §19), and a crisp, subtly animated `?` icon button styled to `P5-07`.
6. **Suggested implementation approach:**
   - Remove/hide `MiniRelicChargePill` and `log_toggle_btn` from the battle HUD (`combat_log_drawer.gd`) cleanly without leaving an empty `PanelContainer` (keep internal log data array optionally available via debug `[L]` shortcut or dev tools without blocking HUD chrome).
   - Remove standalone `VetoStandalonePanel` from bottom-left (`battle_table_3d.gd:10298–10342`) and relocate the `Veto Hand [V]` action row (and clarify `Veto Game` placement per owner sign-off) into the `?` Actions & Help drawer, preserving opening-turn disable/tooltip logic and hotkey `[V]`.
   - Update tutorial highlight target at `battle_table_3d.gd:22041` so nothing references the removed panel.
   - Restyle `CardGuideBtn` (`?`) using `P5-07` tokens with refined hover scale (`1.0 → 1.07`), gentle rim glow transition, crisp pressed compression, and Reduced Motion fallback.
7. **Relevant scripts, scenes, assets, or systems:** `scripts/battle/combat_log_drawer.gd` (`L20–62`, `L162–166`), `scripts/battle_table_3d.gd` (`L10298–10342`, `L10926–10960`, `L12985–12987`, `L16857–16862`, `L22041`), `scripts/ui/lialo_theme.gd`, `scripts/ui/ui_motion.gd`.
8. **Dependencies:** `P5-07`
9. **Estimated complexity:** `Medium`
10. **Acceptance criteria:**
    - Zero `LOG` button and zero empty container in upper-right battle HUD.
    - Zero standalone `Veto Hand` panel sitting independently at bottom-left.
    - `Veto Hand [V]` works cleanly inside `?` Help drawer before Turn 1, disables cleanly after Turn 1 or use, and all How to Play / Settings content remains intact.
    - `?` button hover/press feedback is crisp, restrained, and legible at `1600×900` & `1366×768`.
11. **Verification method:** Live battle interaction check in extracted `LIALO_Demo.exe` (open `?` drawer, trigger `Veto Hand`, verify redraw, verify How to Play scroll, verify `LOG` gone), screenshot inspection, and `verify_phase2_gameplay.gd` / `verify_ci_headless.gd`.
12. **Release target:** `Current Demo (External Testing)`

---

### P5-19 — Replace Legacy Player HP Crest with Official Red Heart Suit Emblem Health Indicator
1. **Task ID:** `P5-19`
2. **Priority:** `P1`
3. **Area:** Battle HUD — Health Indicator
4. **Current observed problem:** `HeartbeatHpDisplay` (`scripts/heartbeat_hp_display.gd:16–20`) still loads legacy `assets/ui/heart_2d_player.png` instead of tying player vitality visually to the official transparent red heart suit emblem (`assets/ui/suits/official/cerven.png`).
5. **Intended result:** Player HP indicator cleanly adapts the authoritative official red heart suit emblem into a crisp small-size health badge with clear contrast, Shield readability, and dynamic visual state feedback on damage, low HP, and healing — with **zero** changes to HP math or gameplay rules.
6. **Suggested implementation approach:**
   - Wire `SuitIdentityRegistry.get_emblem_tex("CERVEN", true)` as the base visual source for the player HP heart display (creating a clean derived/masked companion texture if needed for fracture crack overlays in `heart_2d_living.gdshader`, leaving the official master PNG untouched).
   - Tune contrast rim, numeric readout plaque (`10 / 10`), Shield badge alignment, and damage/heal pulse states for instant readability at `1366×768` & `1600×900`.
   - Keep `player_hp`, `player_max_hp`, `player_shields`, and all combat calculations 100% untouched.
7. **Relevant scripts, scenes, assets, or systems:** `scripts/heartbeat_hp_display.gd` (`L12–25`, `L126–250`), `scripts/core/suit_identity_registry.gd`, `assets/ui/suits/official/cerven.png`, `shaders/heart_2d_living.gdshader`.
8. **Dependencies:** `P5-07`
9. **Estimated complexity:** `Low`
10. **Acceptance criteria:**
    - Player health icon visually derives directly from official `cerven.png` (no legacy `heart_2d_player.png` on player HUD).
    - Damage, low-HP heartbeat acceleration, heal pulse, and Shield overlay remain clear and readable at `1366×768` and `1600×900`.
    - Zero gameplay/HP-rule regression.
11. **Verification method:** Live battle screenshots at full HP (`10/10`), damaged HP (`4/10`), and shielded state from extracted `LIALO_Demo.exe`, plus `verify_phase2_gameplay.gd`.
12. **Release target:** `Current Demo (External Testing)`

---

### P5-20 — Fix Lobby Card 0.78s Pop-In Bug & Coordinate Staggered Card Arrival Entrance
1. **Task ID:** `P5-20`
2. **Priority:** `P1`
3. **Area:** Lobby Animation
4. **Current observed problem:** Verified exact bug in `scripts/downpour_root.gd:5616–5676`: `lobby_intro_active` switches to `false` at **`0.78s`**, while line `5675` multiplies choreographer card `fade` by `clampf((lobby_intro_time - 1.90) / 0.85, 0.0, 1.0)` (which stays **`0.0`** right up until `0.78s`), causing the lobby cards to **snap instantaneously from `0.0 → ~0.66` alpha** on a single frame after the lobby has already appeared.
5. **Intended result:** Smooth, intentional, staggered arrival where lobby branding, buttons, and floating cards enter together cleanly over `~0.6–0.9s` with zero abrupt pop-in and zero extra delay before player interaction.
6. **Suggested implementation approach:**
   - Fix the mismatched timer threshold (`0.78s` vs `1.90s`) in `_update_lobby_card_animations()` / `_draw_lobby_card_showcase()` so the choreographer fade ramp completes monotonically **before or across** `lobby_intro_active` ending — never gated by `if lobby_intro_active:` cutting off an unfinished ramp.
   - Replace the abrupt switch with a short staggered slide + ease-out fade entrance synced to the lobby veil opening (`0.0s → 0.75s`).
   - Keep lobby buttons immediately clickable (no input lock) and snap directly to settled resting state under `Reduced Motion`.
   - Preserve the existing Lobby `LIALO` logo and 4 suit shields unchanged.
7. **Relevant scripts, scenes, assets, or systems:** `scripts/downpour_root.gd` (`L5524–5548`, `L5603–5677`), `scripts/ui/ui_motion.gd`.
8. **Dependencies:** `None`
9. **Estimated complexity:** `Low`
10. **Acceptance criteria:**
    - Alpha delta of lobby showcase cards between consecutive frames stays smooth (`<= 0.12` per frame at 60 FPS — zero `0.0 → 0.66` jump).
    - Cards arrive visibly synchronized with the lobby unveiling (`0.0s → 0.8s`).
    - Buttons remain responsive immediately on lobby load; zero flicker on returning from Globe/Battle/Options.
11. **Verification method:** Frame-by-frame capture (`t=0.1, 0.3, 0.5, 0.75, 0.9, 1.2s`) from extracted `LIALO_Demo.exe` + automated alpha continuity check.
12. **Release target:** `Current Demo (External Testing)`

---

### P5-21 — Replace Segmented Rectangular Roman Roads with Continuous Mitered Spline Mesh & Add Road Foliage Clearance
1. **Task ID:** `P5-21`
2. **Priority:** `P1`
3. **Area:** Rome Map — Road Network
4. **Current observed problem:** `_build_via_appia_roads()` in `scripts/world/rome_campaign_world_builder.gd` (`L527–563`) generates disconnected, non-mitered quads per segment using each edge's own `nrm_perp` vector — causing overlapping rectangular tiles, sharp pinch seams, and visible corner gaps on curved bends (visible in `rome_map.png` & `rome_bridge.png`). In addition, `_populate_mediterranean_foliage()` (`L817–828`) never checks distance against `road_polylines`, allowing cypresses and grass tufts to sprout directly inside the road.
5. **Intended result:** A continuous, seamless, miter-joined Roman Via Appia cobblestone road mesh (plus short logical spurs to the 2 optional side-branch landmarks) with consistent width, smooth curves, flush terrain contact, clean bridge-abutment join, and zero trees/grass spawning through the paving.
6. **Suggested implementation approach:**
   - Compute smoothed shared vertex normals/tangents `(dir_prev + dir_next).normalized()` at every Catmull-Rom sample point to generate a **single continuous triangle-strip road ribbon** with shared left/right carriageway and beveled curb vertices (CW `+Y` upward normals preserved!).
   - Accumulate continuous arc-length V UVs so cobblestone blocks flow uniformly along curves without stretching or resetting per segment.
   - Add road-corridor clearance check (`dist_to_polyline >= road_half_w + 1.35`) inside `_populate_mediterranean_foliage()` and `CampaignBiomePopulator` for `rim`.
   - Ensure spurs cleanly meet the Pantheon Rotunda and Thermae Baths side entrances using rounded T-junction pads (zero overlapping square slabs).
7. **Relevant scripts, scenes, assets, or systems:** `scripts/world/rome_campaign_world_builder.gd` (`L468–593`, `L808–948`), `scripts/world/regional_river_bridge_builder.gd`, `scripts/world/campaign_biome_populator.gd`.
8. **Dependencies:** `P5-02`
9. **Estimated complexity:** `High`
10. **Acceptance criteria:**
    - Zero disconnected quad corners, overlap z-fighting, or UV reset seams along the entire Via Appia curve and bridge joins.
    - Zero trees, cypresses, boulders, or grass tufts intersecting the paved road surface.
    - Preserved CW `+Y` front-face winding (verified in OpenGL 3.3 and automated winding test).
11. **Verification method:** Close-up bend screenshots, bridge-join close-up, and full Rome overview from extracted `LIALO_Demo.exe` + automated road-winding & foliage-clearance assertions.
12. **Release target:** `Current Demo (External Testing)`

---

### P5-22 — Upgrade Roman Landmark Silhouettes, Material Quality (`512→1024` + Mipmaps) & Replace Blocky Sheep
1. **Task ID:** `P5-22`
2. **Priority:** `P1`
3. **Area:** Rome Map — Buildings, Materials & Fauna
4. **Current observed problem:**
   - **Blocky Minecraft-like sheep:** `campaign_ambient_wildlife.gd:38–40, 218–290` spawns 3 Roman sheep built from 6 raw `BoxMesh` cubes (`body_m`, `neck_m`, 4× `leg_m`) sliding sideways along `+X` regardless of facing `rotation.y`.
   - **Low-res mipmap-less Roman textures:** All 6 Roman texture pairs (`rome_brick_opus`, `rome_marble_fluted`, `rome_terracotta_roof`, `rome_travertine`, `rome_tuscan_grass`, `rome_apennine_rock` — albedo & normal) are **`512×512` with `mipmaps/generate=false`**, and `rim_mediterranean_earth.png` (`1024×1024`) also has **`mipmaps/generate=false`**.
   - **Building readability & placement:** Compact 9-land + bridge layout in `rome_campaign_world_builder.gd:656–669` needs crisp architectural silhouettes, accurate road-facing orientation, and sharper surface definition without clutter.
5. **Intended result:** Recognizable, well-proportioned Roman landmarks facing Via Appia plazas cleanly, sharper `1024×1024` mipmapped Roman stone/terracotta/marble/grass/rock textures with anisotropic filtering, and charming stylized 3D animated sheep (idle, forward walking, grazing head dip) integrated cleanly into Tuscan pastures.
6. **Suggested implementation approach:**
   - Audit every Roman asset (table in Report §8.5); upgrade/upscale+refine key `512×512` pairs to crisp `1024×1024` seamless textures and enable `mipmaps/generate=true` on all 7 Roman texture sets (incl. `rim_mediterranean_earth.png`).
   - Replace the 6-`BoxMesh` sheep builder with a stylized low-poly rounded `rim_sheep.glb` (natural wool body silhouette, snout/ears, tapered legs, soft wool texture, rigged/pivoted head & legs) animated via forward-aligned walk/idle/graze state loop (zero sideways sliding!).
   - Adjust the 9 Roman landmark transforms (`rot`, `sc`, grounded foundation skirt) so each building reads clearly at overview & close-up, faces its spur/plaza, and never clips roads or bridges. Do **not** add comic cutscenes or extra random buildings.
7. **Relevant scripts, scenes, assets, or systems:** `scripts/world/rome_campaign_world_builder.gd` (`L656–701`), `scripts/world/campaign_ambient_wildlife.gd` (`L36–40`, `L218–290`), `assets/models/env_kits/rome/*.glb`, `assets/textures/regional_env/rome_*.png(.import)`, `assets/textures/terrain/rome_apennine_rock_*.png(.import)`, `assets/campaigns/rim/environment/ground/rim_mediterranean_earth.png(.import)`, new `assets/models/wildlife/rim_sheep.glb`.
8. **Dependencies:** `P5-21`
9. **Estimated complexity:** `High`
10. **Acceptance criteria:**
    - Zero `BoxMesh` cube sheep anywhere in Rome; sheep animate smoothly (idle/walk/graze) along their facing vector.
    - All 7 Roman texture sets have `mipmaps/generate=true` and crisp close-up texel fidelity (`1024×1024` on primary ground/road/travertine/terracotta/rock surfaces).
    - All 9 curated Roman buildings + Tiber bridge are grounded, road-oriented, non-overlapping, and silhouette-distinct.
11. **Verification method:** Close-up screenshots of sheep, Colosseum, Capitoline Temple, Pantheon, Harbor Port, and Via Appia stone surface from extracted `LIALO_Demo.exe` at `1600×900` & `1366×768` + `.import` audit.
12. **Release target:** `Current Demo (External Testing)`

---

### P5-23 — Ancient Egypt Map Visual, Road, Material & Runtime Interaction Audit & Fixes
1. **Task ID:** `P5-23`
2. **Priority:** `P1`
3. **Area:** Egypt Map Quality & Audit
4. **Current observed problem:** Because the owner couldn't access Egypt reliably earlier, it has not received the same visual quality pass as Prehistory/Rome. Inspection of `docs/reports/phase4_2_screenshots/1600x900/egypt_map.png` immediately surfaces: oversized harsh canyon cliffs framing the outer border, a segmented dark-grey stone strip road lined with repetitive small rocks, sparse mid-desert composition (`GEO_SCALE = 2.85`, `264×168` playable world), `antika_desert_sand.png` (`mipmaps/generate=false`), and `512×512` architectural textures (`egypt_limestone_blocks`, `egypt_mudbrick`, `egypt_nile_fertile`, `egypt_sandstone_frieze`).
5. **Intended result:** Ancient Egypt meets the same visual craft bar as Prehistory and Rome — cohesive sweeping dunes and refined horizon escarpments, continuous sandy caravan road blended into terrain (zero dark segmented strip + pebble spam), stronger Nile/oasis landmark framing around Abu Simbel → Giza, crisp mipmapped textures, anchored non-drifting pins, and smooth loading.
6. **Suggested implementation approach:**
   - Complete an end-to-end live walkthrough of all 10 Egypt stops inside extracted `LIALO_Demo.exe` once `P5-01` lands.
   - Replace/smooth Egypt's segmented dark-grey road geometry with continuous mitered spline sandstone/caravan track matching terrain tone (same helper architecture as `P5-21`).
   - Reduce oversized border cliff harshness and tighten mid-desert vista composition between Abu Simbel, Luxor, Alexandria, and Giza pyramids.
   - Enable `mipmaps/generate=true` on `antika_desert_sand.png` and review the 4 `512×512` `regional_env/egypt_*` sets (upgrade to existing higher-res `1024×1024` `egypt_stage1/` counterparts where already present on disk — zero redundant asset generation!).
   - Verify pin anchor alignment (`max_drift <= 1.0 px`) and Nile heron wildlife (`campaign_ambient_wildlife.gd:35` currently uses `BoxMesh` herons — swap/polish during Egypt pass if distracting).
7. **Relevant scripts, scenes, assets, or systems:** `scripts/world/egypt_campaign_world_builder.gd` (`L1–1909`), `assets/campaigns/antika/environment/ground/antika_desert_sand.png(.import)`, `assets/textures/regional_env/egypt_*.png`, `assets/textures/environments/egypt_stage1/egypt_*.png`, `scripts/world/campaign_ambient_wildlife.gd` (`L33–35`, `L293–338`), `docs/reports/phase4_2_screenshots/1600x900/egypt_map.png`.
8. **Dependencies:** `P5-01`
9. **Estimated complexity:** `High`
10. **Acceptance criteria:**
    - Continuous desert road with zero dark segmented rectangles or pebble spam.
    - Balanced horizon cliffs & richer oasis/Nile sightlines in `egypt_map.png`.
    - Zero `mip=false` Egypt terrain/ground textures; duplicate `512` textures swapped to existing `1024` `egypt_stage1` assets where compatible.
    - All 10 Egypt pins stay anchored (`<= 1.0 px` drift) and launch valid Egypt encounters.
11. **Verification method:** Full overview + Abu Simbel + Nile + Giza + close-up road screenshots from extracted `LIALO_Demo.exe` at `1600×900` & `1366×768` + `verify_egypt_rome_campaigns.gd`.
12. **Release target:** `Current Demo (External Testing)`

---

## P2 — Gameplay Enjoyment, Audio Integration & Scalability (6 Tasks)

### P5-24 — Increase Match Tactical Agency (Trackpad-Friendly Combo Pairing, Forced-Turn Relief & `RIM_10` Turn-Count Tuning)
1. **Task ID:** `P5-24`
2. **Priority:** `P2`
3. **Area:** Gameplay Enjoyability — Decisions & Pacing
4. **Current observed problem:** Phase 2 simulation (`docs/reports/GAMEPLAY_IMPROVEMENT_IMPLEMENTATION_REPORT.md` §14, `sim_after.json`) shows `forced_player_turn_pct` (≤1 legal card) remains high at **`59.9%–67.8%`** in classic small-hand *Prší*, `RIM_10_ROMA_BOSS` averages **`27.0` turns**, and right-click combo pairing can be missed by laptop trackpad/casual players.
5. **Intended result:** Every match gives players more meaningful tactical choices, intuitive one-click combo discovery even on trackpads, fewer autopilot single-card turns, and punchier Caesar boss matches (`~14–18` avg turns instead of `27`).
6. **Suggested implementation approach:**
   - Add a compact contextual `"Pair ×N"` one-click pill directly beside selected/hovered duplicate-rank cards in hand (keeping right-click staging intact for veterans).
   - Prototype and simulate (`tools/simulate_gameplay_balance.gd`, 270+ deterministic matches) either a **+1 starting hand card (`5 → 6`)** in Act II/III **or** an optional tactical `"Bank & Draw"` pass (preserving pure *Prší* penalty rules on `7`/`E`). Adopt only if simulation improves decision density without spiking win rate.
   - Tune `RIM_10_ROMA_BOSS` target score / combo payout (`CAESAR_TRIBUTE`) to tighten average duration from `27.0` toward `14–18` turns while keeping Caesar menacing.
7. **Relevant scripts, scenes, assets, or systems:** `scripts/battle_table_3d.gd`, `scripts/battle/battle_rules_engine.gd`, `scripts/campaign/campaign_encounter_atlas.gd`, `scripts/scoring_engine.gd`, `tools/simulate_gameplay_balance.gd`.
8. **Dependencies:** `None`
9. **Estimated complexity:** `Medium`
10. **Acceptance criteria:**
    - Trackpad/left-click players can discover and stage a 2+ card combo without ever needing right-click.
    - Deterministic 270-match sim shows `forced_player_turn_pct` drops meaningfully (target `< 48%`) and `RIM_10_ROMA_BOSS` averages `14–19` turns, with monotonic difficulty win rates (`traveler > classic > master`) and `0` softlocks.
11. **Verification method:** `tools/simulate_gameplay_balance.gd` before/after comparison JSON + `verify_phase2_gameplay.gd` + human playtest observation checklist (`EXTERNAL_PLAYTEST_KIT.md`).
12. **Release target:** `Current Demo (External Testing)`

---

### P5-25 — Upgrade Card Impact & Combo Fireworks Feedback (Escalating 2×–4× Audio/Visual Cadence & Power Card Clarity)
1. **Task ID:** `P5-25`
2. **Priority:** `P2`
3. **Area:** Gameplay Enjoyability — Game Feel & Juice
4. **Current observed problem:** Ordinary singles and big 3×–4× Combo-Slams or Mythic Power Cards still feel somewhat close in perceived impact because scoring visuals stay understated and Power Card `shift`/`tail` audio stems are unwired.
5. **Intended result:** Playing a `2×`, `3×`, or `4×` combo or a key Power Card (`SPEC_CHRONOS`, `SPEC_HEX`, `SPEC_ERA_RA`, etc.) delivers unmistakable escalating tactile satisfaction — snappy anticipation beat, crisp hit-stop, camera spring micro-recoil, escalating suit-accent ink flash, and clear floating effect readout — without slowing ordinary turn rhythm or muddying math readability.
6. **Suggested implementation approach:**
   - Tie combo tier (`1/2/3/4+`) cleanly to escalating `CameraRecoilSpring` impulse, brief `25–55 ms` impact hit-stop (skipped under `Reduced Motion`), card-slam dust/ink burst tint matched to official suit color, and stepped pitch/audio intensity.
   - Ensure Power Card outcomes (`SPEC_HEX` `-30%`, `SPEC_ORACLE` `+10`, `SPEC_MIDAS` `+6 Fl`, `SPEC_ERA_KRAKEN` `+4 Draw`) display a crisp 1-line icon-backed effect chip beside the table score pulse so the player immediately feels *why* their crafted card mattered.
   - Wire `shift`/`tail` SFX stages from `P5-27` into key Power Card animations.
7. **Relevant scripts, scenes, assets, or systems:** `scripts/battle_table_3d.gd`, `scripts/battle/power_card_vfx_showcase.gd`, `scripts/camera_recoil_spring.gd`, `scripts/fx_lib.gd`, `scripts/ui/ui_motion.gd`.
8. **Dependencies:** `P5-24`, `P5-27`
9. **Estimated complexity:** `Medium`
10. **Acceptance criteria:**
    - Distinct visual/audio escalation clearly separates single plays, `2×`, `3×`, and `4×` Combo-Slams.
    - Ordinary single-card turn pacing stays snappy (`<= 1.15s` AI turnaround).
    - Respects `Reduced Motion` (zero camera shake/hit-stop).
11. **Verification method:** Live battle playback check across single/double/triple/Power Card plays in extracted `LIALO_Demo.exe` + `verify_power_and_relic_animations.gd`.
12. **Release target:** `Current Demo (External Testing)`

---

### P5-26 — Expand Opponent Personality & Reactive Contextual Barks/Rig Gestures Without Text Clutter
1. **Task ID:** `P5-26`
2. **Priority:** `P2`
3. **Area:** Gameplay Enjoyability — Opponent Personality
4. **Current observed problem:** Outside bosses, opponents can still feel passive between plays; Egypt (`Khaemwaset` 3×) and Rome (`Flavius` 3×) reuse characters across multiple stops without visual/behavioral cues reflecting the duel's momentum.
5. **Intended result:** Every key play (player steals lead with `7`-stack, counters a `K` curse, triggers `SPEC_HEX`/`SPEC_ORACLE`, hits `Phase II`, or drops rival to low HP) earns a snappy, character-appropriate reaction — short punchy 1-line bark + subtle 3D rig lean/recoil/nod — keeping encounters personal and memorable without interrupting match flow or adding text walls.
6. **Suggested implementation approach:**
   - Hook existing `EncounterRulesEngine` personality bark tables into 5 high-signal event triggers (big player combo, successful `K` block, wild Queen pivot against rival's suit, rival `Phase II` transition, final lethal turn).
   - Pair barks with short procedural 3D character rig motions (`character_motion_profiles.gd` — lean back on damage, lean forward/glare on `7`/`E` attack, smug nod on Queen pivot).
   - Add minor non-destructive visual rank variations (accent tint / trim metadata) for repeated `Khaemwaset`/`Flavius`/`Crixus` appearances where clean.
   - Keep dialogue strictly aligned with `docs/story/LIALO_LORE_CANON.md` and localized via `LialoI18n`.
7. **Relevant scripts, scenes, assets, or systems:** `scripts/core/encounter_rules_engine.gd`, `scripts/battle/character_motion_profiles.gd`, `scripts/battle/character_rig_3d.gd`, `scripts/battle_table_3d.gd`, `docs/story/LIALO_LORE_CANON.md`.
8. **Dependencies:** `P5-24`
9. **Estimated complexity:** `Medium`
10. **Acceptance criteria:**
    - Key duel momentum swings trigger contextual short barks (auto-dismiss `<= 2.2s`, non-blocking, max 1 per 2 turns to avoid spam) and subtle rig reaction motions.
    - Zero contradiction with `LIALO_LORE_CANON.md`; zero missing localization keys.
11. **Verification method:** Live duel checks across `PRV_01`, `PRV_05`, `ANT_01`, `RIM_10` + `verify_era_character_audit.gd` + `verify_i18n.py`.
12. **Release target:** `Current Demo (External Testing)`

---

### P5-27 — Full Audio Asset Wiring (Unused Power Stems, Combos, Reactions, Ambience) & Safe Deduplication Plan
1. **Task ID:** `P5-27`
2. **Priority:** `P2`
3. **Area:** Audio Asset Integration
4. **Current observed problem:** Audio inventory scan of `assets/audio/` (`149` total files: `12` BGM, `137` SFX) proves that while `power_card_vfx_showcase.gd:1830–1832` dynamically loads `cast` and `impact` for all 20 Power Cards (`40` stems total, 6 literally named + 34 dynamic), **all `40` `sfx_power_*_{shift,tail}.mp3` stems are completely unused**, and **`36` SHA-256 identical duplicate SFX groups** bloat the archive (e.g., `sfx_power_era_kraken_*` duplicates `sfx_power_storm_*`, `sfx_power_era_golem_*` duplicates `sfx_power_midas_*`, `sfx_power_era_tommy_*` duplicates `sfx_power_chronos_*`).
5. **Intended result:** Every suitable existing audio asset is intentionally mapped to a meaningful gameplay event (`cast → shift → impact → tail` Power Card arcs, combo tier cues, rival reactions, UI clicks, win/loss transitions) with cooldown/deduplication preventing overlap, and a verified alias-map plan removes duplicate MP3 weight safely later without breaking tests. **Zero new audio generated/purchased in this phase.**
6. **Suggested implementation approach:**
   - Wire `shift` and `tail` stems into `power_card_vfx_showcase.gd`'s timeline (gated behind cooldown & ducking so they enrich Power Cards without clipping or drowning dialogue/music).
   - Audit every UI click/hover, combo slam, draw, redraw, shield block, veto, and victory/defeat trigger so each fires exactly once per event on the proper bus (`UI` vs `SFX` vs `Ambience`).
   - Document the 36 SHA-256 duplicate groups into an explicit alias map (`sfx_alias_map.json` or `GameAudio` lookup table) so duplicate bytes can be trimmed safely once legacy test assertions referencing duplicate filenames are migrated.
7. **Relevant scripts, scenes, assets, or systems:** `assets/audio/*.mp3`, `scripts/battle/power_card_vfx_showcase.gd` (`L473`, `L545`, `L573`, `L1810–1836`), `scripts/core/game_audio.gd`, `scripts/battle_table_3d.gd`.
8. **Dependencies:** `P5-09`
9. **Estimated complexity:** `Medium`
10. **Acceptance criteria:**
    - Power Card `shift`/`tail` cues play cleanly in rhythm with VFX showcase phases without clipping or lingering past card finish.
    - Zero duplicate/stacked SFX bursts (`GameAudio.get_throttled_count()` verified clean).
    - Complete documented alias table for all 36 duplicate hash groups ready for safe pruning.
11. **Verification method:** Live speaker listening pass across Lobby, Map, Power Card showcase, Combos, Victory/Defeat in extracted `LIALO_Demo.exe`, plus Python audio usage scan showing intentional assignment of all 40 `shift`/`tail` stems.
12. **Release target:** `Current Demo (External Testing)`

---

### P5-28 — Add Post-Boss Replay Appeal Hooks (Optional Challenge Mutators & Archetype Discovery Nudges)
1. **Task ID:** `P5-28`
2. **Priority:** `P2`
3. **Area:** Gameplay Enjoyability — Replayability
4. **Current observed problem:** After defeating an era boss (Elder Bone-Carver / Ramesses II / Julius Caesar), players have limited visible prompting to replay duels with different class synergies, Power Cards, or optional challenge rules — reducing the "one more run" loop.
5. **Intended result:** Crisp, opt-in replay appeal hooks — compact post-victory deck-archetype nudge (e.g., try `Merchant` Florin engine or `Knight` Shield Wall), clean optional Challenge Mutator toggle on replayed stops, and clear mastery badge — without adding grind, random loot bloat, or unrelated mini-games.
6. **Suggested implementation approach:**
   - Surface 3 compact optional replay mutators (reusing existing `EncounterRulesEngine` modifiers — e.g., `RANK_INVERSION_TIDE`, `TEMPEST_COMBO_CONTRACT`, `IRON_WALL`) on cleared stops inside the redesigned `P5-11` encounter card.
   - Add a 1-line post-victory summary showing best combo, Florins earned, and an alternate deck-preset teaser linking cleanly to Deck Builder.
   - Preserve normal first-clear campaign progression unchanged.
7. **Relevant scripts, scenes, assets, or systems:** `scripts/ui/campaign_hud_common.gd`, `scripts/core/encounter_rules_engine.gd`, `scripts/campaign/campaign_encounter_atlas.gd`, `scripts/downpour_root.gd`.
8. **Dependencies:** `P5-24`
9. **Estimated complexity:** `Medium`
10. **Acceptance criteria:**
    - Cleared encounters expose optional mutator replay cleanly without complicating first-time progression.
    - Replaying with a mutator activates the real rule modifier and records completion badge without corrupting first-clear flags.
11. **Verification method:** Automated replay/mutator test + post-victory flow walkthrough in extracted EXE.
12. **Release target:** `Final Release (Optional Demo Stretch)`

---

### P5-29 — Implement 4-Tier Hardware Scalability (`Low`/`Medium`/`High`/`Ultra`) Extending `GraphicsQuality` + Multi-GPU OpenGL 3.3 Profiling
1. **Task ID:** `P5-29`
2. **Priority:** `P2`
3. **Area:** Performance & Scalability
4. **Current observed problem:** `scripts/core/graphics_quality.gd` only defines 3 presets (`low`, `medium`, `high` — no `ultra`), scales only `render_scale` / `shadow_quality` / `high_fx` / `screen_vfx` / `vsync` / `fps_cap`, and does **not** scale foliage density, ambient wildlife count, draw distances, anisotropic filtering, or `RegionalEnvDiorama25D`'s hardcoded `msaa_3d = MSAA_DISABLED` (`L270`) and shadow atlas.
5. **Intended result:** Cohesive 4-tier graphics scaling (`Low`, `Medium`, `High`, `Ultra` + `Auto`) preserving crisp native-res 2D UI/cards across all tiers, keeping OpenGL 3.3 Compatibility 100% safe, and backed by **measured** benchmarks on modern, mid-range, and integrated GPUs (no guessed FPS promises).
6. **Suggested implementation approach:**
   - Extend `GraphicsQuality.PRESET_VALUES` to `low` / `medium` / `high` / `ultra` with parameters for: `render_scale`, `shadow_quality`, `foliage_density_mult`, `wildlife_count_mult`, `cloud_layers`, `particle_budget_mult`, `draw_dist_mult`, `anisotropy_level`, `msaa_3d`, and `high_fx`/`screen_vfx`.
   - Wire `RegionalEnvDiorama25D`, `CampaignBiomePopulator`, `CampaignAmbientWildlife`, and `BattleTable3D` to read the active preset cleanly on change/load.
   - Add an opt-in `--perf-bench` capture outputting JSON metrics (`avg_fps`, `p95_frame_ms`, `draw_calls`, `primitives`, `vram_mb`, `startup_ms`) across Lobby, Globe, Prehistory, Egypt, Rome, and Battle.
   - Execute profiling on RTX 4060 locally, and record clear benchmark instructions for mid-range (`GTX 1060/1660`) and integrated (`Intel UHD / Vega`) test machines.
7. **Relevant scripts, scenes, assets, or systems:** `scripts/core/graphics_quality.gd` (`L1–88`), `scripts/ui/regional_env_diorama_25d.gd` (`L264–310`, `L1569–1712`), `scripts/world/campaign_biome_populator.gd`, `scripts/world/campaign_ambient_wildlife.gd`, `scripts/lobby_options_3d.gd`, `scripts/downpour_root.gd`.
8. **Dependencies:** `P5-06`, `P5-14`
9. **Estimated complexity:** `High`
10. **Acceptance criteria:**
    - Switching between `Low` / `Medium` / `High` / `Ultra` updates 3D rendering, foliage, wildlife, shadows, clouds, and anisotropy cleanly with zero shader errors in OpenGL 3.3 Compatibility.
    - 2D UI text and cards remain native razor-sharp on every preset (`scaling_3d_scale` only).
    - Verified RTX 4060 JSON benchmark report recorded; mid-range/integrated targets clearly marked `Unverified until measured on target hardware`.
11. **Verification method:** Live preset-switch screenshot & JSON telemetry run in extracted `LIALO_Demo.exe` (`--rendering-driver opengl3`) on RTX 4060 + Options menu visual check.
12. **Release target:** `Current Demo (External Testing)`

---

## P3 — Future Release Features & Architectural Modernization (3 Tasks — All Final Release)

### P5-30 — Modular Multi-Environment Battle Arena Architecture (Prehistoric Tent, Egypt Pyramid Chamber, Imperial Rome Chamber)
1. **Task ID:** `P5-30`
2. **Priority:** `P3`
3. **Area:** Future Release — Unique Battle Environments
4. **Current observed problem:** All battles currently share the same tavern tabletop backdrop with only lighting/fog color tints changed by `EraEnvironmentDirector` (`scripts/battle/era_environment_director.gd`). **Per explicit owner directive, do NOT change the battle environment in the current external demo.**
5. **Intended result:** For the final release, each historical era (and select boss encounters) hosts a distinctive, atmospheric 3D battle environment loaded cleanly around the **preserved** core `BattleTable3D` gameplay rig — zero duplication of combat scripts:
   - **Prehistoric Ukraine:** Hide-and-mammoth-rib shelter interior, warm crackling campfire key light, carved bone totems, stone hearth, woven hides.
   - **Ancient Egypt:** Sandstone pyramid chamber, hieroglyphic carved wall panels (clean woodcut artwork, zero AI pseudo-text), oil braziers, lapis/gold inlays, dust shafts.
   - **Imperial Rome:** Civic marble/travertine military chamber or atrium, fluted columns, imperial crimson banners, bronze brazier lighting, arched colonnade backdrop.
   - **Per-opponent / Boss hooks:** Optional arena overrides for Elder Bone-Carver, Ramesses II, and Julius Caesar.
6. **Suggested implementation approach:**
   - Design a data-driven `BattleArenaEnvironment` manifest (`era_id`, optional `encounter_id`/`char_id` override, `scene_path`, `lighting_preset`, `ambience_cue`, `prop_slots`).
   - Mount swappable arena shell scenes as a child node behind/around the existing table/camera rig inside `TavernSceneBuilder` + `EraEnvironmentDirector`, keeping card physics, camera presets, and HUD untouched.
   - Enforce strict OpenGL 3.3 Compatibility draw-call/VRAM budgets (`<= 1` shadow-casting key light + baked/emissive accents) using `P5-29` preset scaling.
7. **Relevant scripts, scenes, assets, or systems:** `scripts/battle/era_environment_director.gd` (`L1–104`), `scripts/battle/tavern_scene_builder.gd`, `scripts/battle_table_3d.gd` (table mount point only), `scripts/core/resource_streamer.gd`.
8. **Dependencies:** `P5-29`
9. **Estimated complexity:** `High`
10. **Acceptance criteria:**
    - Zero changes shipped in the current external demo.
    - Single `BattleTable3D` instance seamlessly swaps Prehistoric / Egypt / Rome / Boss arena shells via `WorldResourceManager` with zero duplicate combat code.
    - OpenGL 3.3 Compatibility performance stays within `P5-29` budgets on Low/Medium/High/Ultra.
11. **Verification method:** Architecture prototype & arena-swap GPU capture test on a separate post-demo feature branch (only after external demo sign-off).
12. **Release target:** `Final Release — Strictly Deferred from Demo`

---

### P5-31 — Feature-Gate Temporary Lobby Tutorial Button for Final Release
1. **Task ID:** `P5-31`
2. **Priority:** `P3`
3. **Area:** Lobby & Onboarding Configuration
4. **Current observed problem:** The main Lobby `TUTORIAL` button (`scripts/downpour_root.gd:5315–5328`) is intentionally kept visible for current development and external demo testing, but is considered temporary for the final public release layout.
5. **Intended result:** Tutorial Academy system remains 100% preserved and functional, while Lobby `TUTORIAL` button visibility is cleanly controlled by an explicit build/config feature flag (ON in dev/demo/QA builds, easily toggled OFF for final release if desired — Options → Replay Tutorial remains intact).
6. **Suggested implementation approach:**
   - Introduce a central flag (e.g., `FeatureFlags.show_lobby_tutorial_btn()` / `OS.has_feature("demo")` or `project.godot` config override) checked when constructing `tut_sign` in `downpour_root.gd:5315–5328`.
   - Re-center `PEDDLER'S SHOP` gracefully inside `sub_row` when `tut_sign.visible == false`.
   - Never delete `TutorialDirector`, `TutorialAcademyModal`, or Lesson 1–4 scenes/tests.
7. **Relevant scripts, scenes, assets, or systems:** `scripts/downpour_root.gd` (`L5310–5343`, `L3940–3971`), `scripts/tutorial/tutorial_director.gd`, `scripts/ui/tutorial_academy_modal.gd`, `scripts/lobby_options_3d.gd`.
8. **Dependencies:** `P5-10`
9. **Estimated complexity:** `Low`
10. **Acceptance criteria:**
    - Flag `true` (default in dev/demo): Lobby displays `TUTORIAL` cleanly alongside `PEDDLER'S SHOP`.
    - Flag `false` (final release mode): Lobby hides `TUTORIAL` cleanly with balanced centered layout; Tutorial Academy remains reachable via Options/Campaign prompt.
11. **Verification method:** Dual-mode screenshot check (flag `true` vs `false`) + `verify_v0431_tutorial_recovery.gd` / `verify_ci_headless.gd`.
12. **Release target:** `Final Release`

---

### P5-32 — Safe Monolith Modularization (`battle_table_3d.gd` & `downpour_root.gd`) + Shutdown `ObjectDB` Leak Cleanup
1. **Task ID:** `P5-32`
2. **Priority:** `P3`
3. **Area:** Software Architecture & Tech Debt
4. **Current observed problem:** Core coordinators have grown very large (`battle_table_3d.gd`: `21,365` lines; `downpour_root.gd`: `9,872` lines; `power_card_vfx_showcase.gd`: `3,930` lines; `mp_battle_table_3d.gd`: `3,522` lines), raising merge-conflict cost, compile/parse time, and cognitive load. Additionally, Godot emits a pre-existing `WARNING: 55 ObjectDB instances were leaked at exit` on `--quit-after` shutdown.
5. **Intended result:** Cohesive, low-risk extracted helper modules along real responsibility boundaries (no blind line-count splitting!), zero behavior regressions, cleaner lifecycle teardown eliminating the `55` leaked `ObjectDB` instances, and improved maintainability for post-demo expansion.
6. **Suggested implementation approach:**
   - Extract cohesive self-contained subsystems incrementally (one verified PR/commit per seam, preserving exact public signals/methods):
     1. From `downpour_root.gd`: `LobbyCardShowcase` (lines `5514–6050+`), `AudioRoutingController` (after `P5-09`), and `ModalOrchestrator`.
     2. From `battle_table_3d.gd`: `BattleAiTurnController`, `BattleHudBuilder`, and `BattleTutorialBridge`.
   - Deduplicate `regional_map_25d.gd` vs `pirate_ocean_map_3d.gd` shared pin-projection helpers into a common helper.
   - Audit `--verbose` exit leak diagnostics to free cached/unparented `RefCounted`/nodes cleanly inside `_exit_tree()`.
7. **Relevant scripts, scenes, assets, or systems:** `scripts/battle_table_3d.gd` (`21,365` L), `scripts/downpour_root.gd` (`9,872` L), `scripts/battle/power_card_vfx_showcase.gd` (`3,930` L), `scripts/mp/mp_battle_table_3d.gd` (`3,522` L), `scripts/ui/regional_map_25d.gd`, `scripts/ui/pirate_ocean_map_3d.gd`.
8. **Dependencies:** `P5-06`, `P5-09`
9. **Estimated complexity:** `High`
10. **Acceptance criteria:**
    - Extracted modules compile cleanly with zero circular dependencies and full headless/OpenGL regression parity across all suites.
    - Shutdown `ObjectDB` leak warning reduced to `0` (or documented engine-only baseline).
    - Zero gameplay/UI behavioral changes.
11. **Verification method:** Full regression sweep (`verify_ci_headless.gd`, `verify_phase2_gameplay.gd`, `verify_phase3_polish.gd`, `verify_phase4_2_acceptance.gd`, `verify_egypt_rome_campaigns.gd`, `verify_global_opening_cinema.gd`) + `--verbose` exit leak check after each extracted seam.
12. **Release target:** `Final Release`

---

## Quick Count Verification

| Priority | Task IDs | Count | Release Scope |
|---|---|---:|---|
| **P0** | `P5-01` – `P5-09` | **9** | 9 Current Demo |
| **P1** | `P5-10` – `P5-23` | **14** | 14 Current Demo |
| **P2** | `P5-24` – `P5-29` | **6** | 5 Current Demo + 1 Final Release (Optional Demo Stretch: `P5-28`) |
| **P3** | `P5-30` – `P5-32` | **3** | 3 Final Release |
| **TOTAL** | **`P5-01` – `P5-32`** | **32** | **28 Current Demo / 4 Final Release** |
