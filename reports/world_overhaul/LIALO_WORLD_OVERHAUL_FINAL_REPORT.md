# LIALO — 3D World Globe Selective Integration Report (`integration/world-globe-overhaul`)

## 1. STATUS
- **Integration Branch:** `integration/world-globe-overhaul` (branched from `origin/main` @ `186cbc0e64863b4c1d589cac89976da9a74051f3`; selectively integrated `origin/feat/world-globe-overhaul` @ `6a53975459c1e3fdfe8d19ec60a93e32a394697e`, `merge-base = 908dc9e833582684975636947e4749325ec699fe`). **`main` has not been merged yet** pending independent human visual sign-off and PR review.
- **Verification Status:** **Implemented**, **Tested** (all 12 post-final-edit headless Godot/Python checks + `--secret-scan` exit `0`), **Internally Visually Reviewed** (all 25 OpenGL 3.3 GPU screenshots in `reports/world_overhaul/integration_review/` at `1920×1080` and `1366×768`), and **Export Smoke-Launched** (`build/windows/v0.5.4/LIALO.exe`, `489.37 MB`, 10s OpenGL 3.3 run with `0` errors).
- **Human Tested:** **Pending** — interactive real-player playthrough and independent human creative approval have not yet been executed.

## 2. WHAT NEEDS MY ATTENTION
- Perform independent human visual review of `reports/world_overhaul/integration_review/` and live desktop playtest of `build/windows/v0.5.4/LIALO.exe` (mouse/keyboard globe orbit across both hemispheres, globe-to-region dive transitions, regional diorama exploration, encounter launch, and save/reload continuity) before approving merge into `main`.
- Confirm native translation polish for newly added encounter whisper strings in non-EN/CS locales (`de, es, fr, ja, ko, pt_BR, ru, zh_CN`) ahead of localization lock.

## 3. WHAT CHANGED BEYOND `feat/world-globe-overhaul`
- **Woodcut Cartography & 3D Globe Upgrade (`tools/generate_globe_cartography.py`, `assets/maps/globe_woodcut_{albedo,mask}.png`, `shaders/globe_{earth,clouds,atmosphere}.gdshader`, `scripts/ui/global_world_globe_3d.gd`):**
  - Replaced procedural landmass noise with Natural Earth 50m woodcut cartography (`2048×1024`), engraved coastlines, rivers, Great Lakes, mountain hachures, and oceanic compass roses (5/5 destinations verified on landmass).
  - Added camera-tracking warm museum-lamp key lighting so the Americas (`objavy`, `prohibicia`) illuminate evenly alongside Europe/Egypt (`antika`, `rim`, `stredovek`).
  - Added brass armillary meridian cradle, tapered ribbon chronology arcs, horizon-aware leader-line pin label de-overlap, `get_camera_pose()` API, keyboard zoom + gamepad right-stick orbit, `SubViewportContainer.stretch` disablement when hidden, and dossier auto-hide during travel.
- **Zero-Jump Dive Transition & Flow Guards (`shaders/travel_cloud_pass.gdshader`, `scripts/world/globe_travel_transition.gd`, `scripts/world/campaign_world_system.gd`, `scripts/world/world_resource_manager.gd`, `scripts/downpour_root.gd`):**
  - Replaced blurry cloud textures and stripe rects with a resolution-independent radial woodcut cloud shader (`travel_cloud_pass.gdshader`), styled the progress bar with `LialoTheme`, captured exact `get_camera_pose()` at dive start, added `is_traveling()` re-entry guards + `Esc` cancel recovery, and guarded legacy `WORLD_3D` handlers in `DownpourRoot` (eliminating `Nil` `cam_pivot`/`cam_3d` script errors).
- **Regional Batching, Shadow & VRAM Optimization (`scripts/core/mesh_batch_helper.gd`, `scripts/world/encounter_location_3d.gd`, `scripts/ui/regional_env_diorama_25d.gd`, `scripts/ui/regional_map_25d.gd`, `scripts/ui/pirate_ocean_map_3d.gd`):**
  - Added `MeshBatchHelper.merge_named_subtrees()`, merged all static diorama vignettes into single batches (`LandmarksStaticBatch` / `OceanVignettesStaticBatch`), disabled redundant shadows on non-ambient terrain/water/UI rings with `positional_shadow_atlas_size = 0`, cached repeated woodcut materials, and verified `ResourceStreamer` cleanup.

## 4. VERIFICATION
- **Post-Final-Edit Headless Suites (Godot `4.7.2.stable`, isolated `LIALO_TEST_PROFILE_DIR`):**
  - `tools/verify_world_globe_3d.gd`: PASS (`EXIT=0`)
  - `tools/verify_world_streaming_and_travel.gd`: PASS (`EXIT=0`; cold `88.492 ms`, cached `0.007 ms`, LRU eviction `3`, Reduced Motion `0.320s`)
  - `tools/verify_campaign_hud_and_narrative.gd`: PASS (`EXIT=0`)
  - `tools/verify_campaign_encounters.gd`: PASS (`695 passed, 0 failed`, all 50 encounters)
  - `tools/verify_campaign_overhaul.gd`: PASS (`215 passed, 0 failed`)
  - `tools/verify_v053_playtest_overhaul.gd`: PASS (`29 passed, 0 failed`)
  - `tools/verify_alpha_readiness.gd`: PASS (`15 passed, 0 failed`)
  - `tools/verify_startup_shop_campaign_preload.gd`: PASS (`prewarm_total=195.37 ms`, `shop_open=10.45 ms`, `campaign_entry=414.15 ms`, `raw_campaign_switch=6.89 ms`)
  - `tools/verify_master_overhaul.gd`: PASS (`ALL 7 GROUPS PASSED`; 5 GPU screenshots skipped under headless as expected)
  - `tools/verify_audio_mix.gd`: PASS (`26 passed, 0 failed`)
  - `python tools/verify_i18n.py --require-all-10`: PASS (`0 errors`, `3765` keys × `10` locales)
  - `python tools/ai_toolchain/verification/verify_toolchain.py --secret-scan`: PASS (`0` leaked credentials)
- **Live OpenGL 3.3 Runtime Benchmark & Review (`tools/capture_world_globe_integration_review.gd`, NVIDIA GeForce RTX 4060, `1920×1080`, `vram_menu_baseline_mb = 693.7 MB`, metrics in `reports/world_overhaul/integration_review/performance_metrics.json`):**
  - `globe_1080p`: `180.0 FPS`, `p95=5.69 ms`, `p99=5.77 ms`, `scene_3d_draw_calls=9` (`total=81`), `vram=617.7 MB` (`delta=-76.0 MB`)
  - `antika_1080p`: `179.9 FPS`, `p95=6.10 ms`, `p99=6.74 ms`, `scene_3d_draw_calls=48` (`total=168`), `vram=686.7 MB` (`delta=-7.0 MB`), `cold=224.3 ms`, `revisit=105.7 ms`
  - `rim_1080p`: `180.0 FPS`, `p95=5.65 ms`, `p99=5.79 ms`, `scene_3d_draw_calls=57` (`total=193`), `vram=691.2 MB` (`delta=-2.5 MB`), `cold=130.7 ms`
  - `stredovek_1080p`: `180.0 FPS`, `p95=5.75 ms`, `p99=6.32 ms`, `scene_3d_draw_calls=53` (`total=187`), `vram=708.9 MB` (`delta=+15.3 MB`), `cold=232.7 ms`
  - `objavy_1080p`: `180.0 FPS`, `p95=5.69 ms`, `p99=5.77 ms`, `scene_3d_draw_calls=108` (`total=221`), `vram=732.6 MB` (`delta=+38.9 MB`), `cold=181.3 ms`
  - `prohibicia_1080p`: `180.0 FPS`, `p95=5.70 ms`, `p99=5.74 ms`, `scene_3d_draw_calls=52` (`total=180`), `vram=748.2 MB` (`delta=+54.5 MB`), `cold=165.1 ms`
  - 2-cycle 5-region revisit leak check: Cycle 1 `733.6 MB` (`static 221.0 MB`) vs. Cycle 2 `733.6 MB` (`static 221.0 MB`) — `0.0 MB` growth.
  - Runtime flows verified (`failures=[]`): `mouse_orbit_and_zoom=true`, `keyboard_navigation=true`, `travel_cancel_recovery=true`, `encounter_launch_match_3d=true`, `save_reload_persistence=true`.
- **Windows Desktop Export:**
  - `build/windows/v0.5.4/LIALO.exe` (`513136936` bytes / `489.37 MB`, `EXPORT_EXIT=0`), 10s OpenGL 3.3 smoke launch `ALIVE_AFTER_10S=True`, clean stdout, empty stderr.

## 5. REMAINING ISSUES
- Human playtest & independent human visual approval are still required before merging `integration/world-globe-overhaul` into `main`.
- Non-EN/CS translations for newly added encounter whispers (`de, es, fr, ja, ko, pt_BR, ru, zh_CN`) use EN text awaiting native localization pass.
- Note on draw-call measurement: `scene_3d_draw_calls` is `9`–`108` (`<= 100` globe, `<= 150` regions); `total_draw_calls` (`168`–`221`) includes static 2D walnut-and-gold HUD cards, buttons, and bitmap glyphs rendered cleanly at `180.0 FPS`.
