# LIALO World & Globe Overhaul — QA & Visual Acceptance Gates

**Target Renderer:** `GL Compatibility` (`OpenGL 3.3`, Godot `4.7.2.stable`)  
**Target Resolutions:** `1366×768` and `1920×1080`  
**Isolated Test Profile:** `LIALO_TEST_PROFILE_DIR=D:\downpour-godot\.tmp_test_prof_check`

---

## 1. Mandatory Regression Gates (Every Phase)
- `tools/verify_campaign_encounters.gd` -> 695/695 checks across all 50 encounters (`EXIT=0`).
- `tools/verify_campaign_overhaul.gd` -> 215+ checks (`EXIT=0`).
- `tools/verify_alpha_readiness.gd` -> `SaveStore` v3 migration & backup recovery (`EXIT=0`).
- `tools/i18n/verify_i18n.py --require-all-10` -> 100% parity & glyph coverage across all 10 locales.
- `tools/ai_toolchain/verification/verify_toolchain.py --secret-scan` -> 0 leaked secrets.

## 2. World Overhaul Automated Gates (Phases 1–8)
- **Phase 1 (`GlobalWorldGlobe3D`):** Spherical `GeographicLocator` distance accuracy, 5 region pins clickable/focusable, lock/clear visuals, keyboard/controller navigation, FPS >= 60 on RTX 4060.
- **Phase 2 (`GlobeTravelTransition`):** State machine transitions (`IDLE -> ALIGN -> DIVE -> CLOUD_PASS -> REVEAL -> SETTLED`), safe cancel/recovery mid-dive, `UiMotion.is_reduced_motion()` fast path.
- **Phase 3 (`WorldResourceManager`):** Cold-load vs. cached-revisit timing delta, Tier 4 LRU eviction under synthetic budget, zero dangling references after 5 consecutive era switches.
- **Phases 4–6 (Regions & `CampaignHudCommon`):** All 50 `EncounterLocation3D` instances valid, non-overlapping HUD bounds at `1366×768` & `1920×1080`, `PirateOceanMap3D` unified without feature loss.

## 3. Mandatory Visual Inspection Matrix (OpenGL 3.3 GPU + `read_file`)
1. Global 3D Earth overview (continents, ocean specular, atmospheric rim, cloud layer).
2. Global 3D Earth showing all 5 geographically localized destinations.
3. Highlighted destination state (unlocked vs. locked vs. cleared).
4. Camera mid-approach toward target coordinates.
5. Volumetric/layered cloud transition pass.
6. Regional 3D reveal settling into elevated oblique view.
7. Ancient Egypt wide strategic view (Nile, dunes, ridges, monuments).
8. Egyptian temple/settlement encounter vignette.
9. Egyptian oasis encounter vignette.
10. Egyptian desert battlefield vignette.
11. Representative elevated captures for Rome, Medieval Europe, Caribbean, Prohibition America.
12. At least 1 representative `EncounterLocation3D` close-mid capture per region + `CampaignHudCommon` at `1366×768` & `1920×1080`.
