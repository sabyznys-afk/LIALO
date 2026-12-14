# LIALO World & Globe Overhaul — Living Status Tracker

**Last Updated:** 2026-12-14  
**Implementation Branch:** `feat/world-globe-overhaul` (branched from `planning/world-globe-overhaul` @ `056f8da`)  
**Target Renderer:** Godot `4.7.2.stable` · `GL Compatibility` (`OpenGL 3.3`) · `1366×768` & `1920×1080`

## Phase Matrix

| Phase | Name | Status | Verification Evidence |
|---|---|---|---|
| **Phase 0** | Full Project Audit & World Architecture | **Tested & Complete** | Inspected `DownpourRoot`, `GlobalCampaignAtlas2D`, `RegionalMap25D`, `RegionalEnvDiorama25D`, `PirateOceanMap3D`, `CampaignEncounterAtlas`, `ResourceStreamer`, 25 `env_kits/*.glb`, shaders. |
| **Phase 1** | 3D Global Globe (`GlobalWorldGlobe3D`) | **Implemented, Tested & Visually Inspected** | `scripts/world/geographic_locator.gd`, `shaders/globe_{earth,atmosphere,clouds}.gdshader`, `scripts/ui/global_world_globe_3d.gd`; `tools/verify_world_globe_3d.gd` (`EXIT=0`); OpenGL 3.3 `1920×1080` (`143.9 FPS`, `76` draw calls, `55.1 MB` VRAM) & `1366×768` inspected via `read_file`. |
| **Phase 2** | Cinematic Regional Travel (`GlobeTravelTransition`) | **Implemented, Tested & Visually Inspected** | `scripts/world/globe_travel_transition.gd` (`ALIGN -> DIVE -> CLOUD_PASS -> REVEAL -> SETTLED`, cancel recovery, `0.320s` Reduced Motion path); `tools/verify_world_streaming_and_travel.gd` (`EXIT=0`); mid-dive & woodcut cloud pass inspected via `read_file`. |
| **Phase 3** | Streaming & Tiered Caching (`WorldResourceManager`) | **Implemented & Tested** | `scripts/world/world_resource_manager.gd` (4-tier cache, threaded loading, LRU eviction) + `scripts/core/resource_streamer.gd` facade; cold `84.522 ms` vs. cached `0.008 ms` headless; `antika` cold `232.4 ms` vs. revisit `92.3 ms` in OpenGL 3.3 GPU run. |
| **Phase 4** | Ancient Egypt Vertical Slice (`antika`, 10 encounters) | **Implemented, Tested & Visually Inspected** | `scripts/world/encounter_location_3d.gd`, `scripts/world/region_weather_controller.gd`, `scripts/ui/regional_env_diorama_25d.gd`; OpenGL 3.3 `1920×1080` (`144.2 FPS`, `224` draw calls, `166.1 MB` VRAM) + wide/temple/oasis/desert-battlefield shots inspected via `read_file`. |
| **Phase 5** | Remaining 4 Regions (`rim`, `stredovek`, `objavy`, `prohibicia`, 40 encounters) | **Implemented, Tested & Visually Inspected** | All 50 `EncounterLocation3D` vignettes & 5 `RegionWeatherController` presets active; `rim` (`122.7 FPS`), `stredovek` (`143.8 FPS`), `objavy` (`144.0 FPS`), `prohibicia` (`143.6 FPS`) at `1920×1080` inspected via `read_file`. |
| **Phase 6** | Shared Campaign HUD (`CampaignHudCommon`) | **Implemented, Tested & Visually Inspected** | `scripts/ui/campaign_hud_common.gd` mounted in both `RegionalMap25D` and `PirateOceanMap3D`; `tools/verify_campaign_hud_and_narrative.gd` (`EXIT=0`); non-overlapping layout inspected at `1366×768` & `1920×1080`. |
| **Phase 7** | Narrative Continuity & Comic Pilot (`CampaignNarrativeDirector`) | **Implemented, Tested & Visually Inspected** | `scripts/campaign/campaign_narrative_director.gd` (5-era arc, 50 encounter whispers, Codex sync, `antika_intro` / `act_1_transition` folio pilot wired in `ComicCutscenePlayer`); `COMIC_ERA1_INTRO` shot inspected via `read_file`. |
| **Phase 8** | Full World QA, Dual-Res Captures & Performance Sign-Off | **Tested & Visually Inspected** | All 7 headless suites + `verify_i18n.py --require-all-10` + `verify_toolchain.py --secret-scan` passed (`EXIT=0`); 16 OpenGL 3.3 screenshots inspected; metrics saved in `reports/world_overhaul/gpu_world_overhaul_metrics.json`. |

## 50-Encounter Preservation Status
- **Ancient Egypt (`antika`):** 10/10 encounters preserved (`695/695` in `verify_campaign_encounters.gd`) with `EncounterLocation3D` vignettes & warm desert weather.
- **Imperial Rome (`rim`):** 10/10 preserved with aqueduct/villa/Colosseum/temple vignettes & Mediterranean sunbeams.
- **Medieval Europe (`stredovek`):** 10/10 preserved with castle/bridge/mine/village vignettes & valley mist/rain.
- **Age of Piracy (`objavy`):** 10/10 preserved in `PirateOceanMap3D` unified with `CampaignHudCommon`, `EncounterLocation3D`, and tropical sea-spray.
- **Prohibition America (`prohibicia`):** 10/10 preserved with speakeasy/warehouse/rail-bridge/tower vignettes & 1920s night rain.
