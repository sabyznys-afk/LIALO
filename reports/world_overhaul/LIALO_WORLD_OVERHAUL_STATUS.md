# LIALO World & Globe Overhaul — Living Status Tracker

**Last Updated:** 2026-12-14  
**Integration Branch:** `integration/world-globe-overhaul` (branched from `origin/main` @ `186cbc0e64863b4c1d589cac89976da9a74051f3`; selectively integrating `origin/feat/world-globe-overhaul` @ `6a53975459c1e3fdfe8d19ec60a93e32a394697e`, `merge-base = 908dc9e833582684975636947e4749325ec699fe`)  
**Target Renderer:** Godot `4.7.2.stable` · `GL Compatibility` (`OpenGL 3.3`) · `1366×768` & `1920×1080` · Verified on **NVIDIA GeForce RTX 4060**

## Phase Matrix

| Phase | Name | Status | Verification Evidence |
|---|---|---|---|
| **Phase 0** | Selective Audit & Main Preservation | **Tested & Complete** | Verified all 17 `main`-only changes after `908dc9e` (`CHANGELOG.md`, `PLAY_LIALO.bat`, `docs/MEME_WAVE_01_TODO.md`, `docs/ai-studio/PROJECT_CONTEXT.md`, `reports/campaign_integration/*`, `tools/capture_campaign_integration_showcase.gd`) preserved untouched. |
| **Phase 1** | Woodcut Cartography & 3D Globe (`GlobalWorldGlobe3D`) | **Implemented, Tested & Internally Visually Reviewed** | Natural Earth 50m `2048×1024` woodcut cartography (`globe_woodcut_albedo.png`, `globe_woodcut_mask.png`), camera-tracking warm museum-lamp key light across both hemispheres, brass armillary meridian cradle, tapered ribbon routes, horizon leader-line de-overlap, GPU metrics (`180.0 FPS`, `9` 3D / `81` total draw calls, `-76.0 MB` VRAM delta). |
| **Phase 2** | Seamless Orbital Travel (`GlobeTravelTransition`) | **Implemented, Tested & Internally Visually Reviewed** | Exact `get_camera_pose()` zero-jump handoff (`ALIGN -> DIVE -> CLOUD_PASS -> REVEAL -> SETTLED`), resolution-independent woodcut `shaders/travel_cloud_pass.gdshader`, `LialoTheme` ProgressBar, `Esc`/`ui_cancel` cancel recovery, Reduced Motion `0.320s` fast path; `verify_world_streaming_and_travel.gd` (`EXIT=0`). |
| **Phase 3** | Streaming & Tiered Caching (`WorldResourceManager`) | **Implemented & Tested** | 4-tier ref-counted cache with LRU eviction & `ResourceStreamer` cleanup on region close; headless cold `88.492 ms` vs. cached `0.007 ms`; GPU `antika` cold `224.3 ms` vs. revisit `105.7 ms`; `0.0 MB` growth across 2 full 5-region cycles. |
| **Phase 4** | Ancient Egypt Vertical Slice (`antika`, 10 encounters) | **Implemented, Tested & Internally Visually Reviewed** | `EncounterLocation3D` + `MeshBatchHelper.merge_named_subtrees()` (`48` 3D / `168` total draw calls, `179.9 FPS`, `-7.0 MB` VRAM delta vs menu baseline). |
| **Phase 5** | Remaining 4 Regions (`rim`, `stredovek`, `objavy`, `prohibicia`, 40 encounters) | **Implemented, Tested & Internally Visually Reviewed** | All 50 `EncounterLocation3D` vignettes & 5 `RegionWeatherController` presets active; `rim` (`57` 3D / `193` total, `180.0 FPS`), `stredovek` (`53` 3D / `187` total, `180.0 FPS`), `objavy` (`108` 3D / `221` total, `180.0 FPS`), `prohibicia` (`52` 3D / `180` total, `180.0 FPS`). |
| **Phase 6** | Shared Campaign HUD & Flow Isolation (`CampaignHudCommon`, `DownpourRoot`) | **Implemented, Tested & Internally Visually Reviewed** | Guarded legacy `WORLD_3D` input/`_process()` in `DownpourRoot` (0 `SCRIPT ERROR` in runtime review); toggled `SubViewportContainer.stretch` on inactive globes/maps; `verify_campaign_hud_and_narrative.gd` (`EXIT=0`). |
| **Phase 7** | Narrative Continuity & Localization Parity | **Implemented & Tested** | `CampaignNarrativeDirector` (50 encounter whispers, Codex sync, `antika_intro` / `act_1_transition`); 3765 EN keys × 10 locales verified (`verify_i18n.py --require-all-10`, `EXIT=0`). |
| **Phase 8** | Integration QA, Export & Smoke Verification | **Tested & Exported** (Human playtest pending) | All 11 Godot/Python test suites passed after final edit; 25 OpenGL 3.3 dual-res screenshots in `reports/world_overhaul/integration_review/`; `build/windows/v0.5.4/LIALO.exe` (`489.37 MB`) smoke-launched cleanly for 10s under OpenGL 3.3. |

## 50-Encounter Preservation Status
- **Ancient Egypt (`antika`):** 10/10 encounters preserved (`695/695` in `verify_campaign_encounters.gd`) with `EncounterLocation3D` vignettes & warm desert weather.
- **Imperial Rome (`rim`):** 10/10 preserved with aqueduct/villa/Colosseum/temple vignettes & Mediterranean sunlight.
- **Medieval Europe (`stredovek`):** 10/10 preserved with castle/bridge/mine/village vignettes & valley mist/rain (without rectangular billboard planes).
- **Age of Piracy (`objavy`):** 10/10 preserved in `PirateOceanMap3D` unified with `CampaignHudCommon`, `EncounterLocation3D`, and cached woodcut materials.
- **Prohibition America (`prohibicia`):** 10/10 preserved with speakeasy/warehouse/rail-bridge/tower vignettes & 1920s night rain.
