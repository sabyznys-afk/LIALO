# LIALO Campaign Overhaul — Production Status Tracker

**Branch:** `feat/campaign-overhaul-renaissance`  
**Base Performance Baseline:** `fix/performance-release-jan-2027` (`5b1be28`)  
**Imported Art Gallery Base:** `art/human-artist-review-gallery` (`aa905ea`)  
**Public `main`:** Untouched at `600325c`

---

## Phase Progress Dashboard

| Phase | Description | Status | Commit | Key Verification Evidence |
|---|---|---|---|---|
| **Phase 0** | Full Production Audit & Baseline Reports + PR #6 Import | **Complete** | `f99d048` | `tools/audit_campaign_overhaul_baseline.py` -> `reports/campaign_overhaul/baseline_audit.json` (`exit 0`) |
| **Phases 1–2** | Two-Level Map (`GlobalCampaignAtlas2D` + `RegionalEnvDiorama25D` + `RegionalMap25D` + `PirateOceanMap3D`) & 50-Encounter Campaign (`CampaignEncounterAtlas` + lossless `v250` save migration) | **Complete** | `79ede16` + final polish | `tools/verify_campaign_overhaul.gd` (**190/190 PASS**), `tools/verify_v042_world_identity.gd` (**134/134 PASS**), OpenGL 3.3 GPU captures inspected |
| **Phase 3** | Gameplay UX Overhaul (`GameplayVisualGrammar` procedural woodcut pictograms replacing 14/19–15/19 = 73.7–78.9% active HUD prose channels) | **Complete** | `a63373c` | `tools/verify_v0431_tutorial_recovery.gd` (**49/49 PASS**), `tools/verify_v050_phase5_motion.gd` (**175/175 PASS**) |
| **Phases 4–6** | `MusicDirector` (all 11 owner `bgm_*.mp3` + `amb_tavern.wav`), non-destructive `u_shadow_lift` comic grade, expanded GitHub Art Review Gallery (`29` chars, `6` maps, top `8` comic comparisons, Frozen Tabletop Relics lock) | **Complete** | `0f2fd9b` | `tools/verify_audio_mix.gd` (**26/26 PASS**), `tools/verify_v043_player_experience.gd` (**97/97 PASS**), `tools/build_art_review_expansion.py` (`exit 0`) |
| **Phase 7** | Mandatory Shared AI Development Toolchain (`AI_TOOLCHAIN.md`, `AI_TOOLCHAIN_REQUIRED.md`, `manifest.yaml`, `.env.example`, `setup_windows.ps1`, `verify_toolchain.py --secret-scan`) | **Complete** | `862df9e` | `python tools/ai_toolchain/verification/verify_toolchain.py --secret-scan` (`0` leaked secrets, `exit 0`) |
| **Phase 8** | Final Regression QA, Fast OpenGL 3.3 Capture/Perf Probe, `graphify update .`, & Push to `origin` | **Complete** | Final Step 6 commit | `gpu_capture_metrics.json` (`RTX 4060`, `OpenGL 3.3`), `01`–`08` PNGs visually inspected via `read_file` |

---

## Consolidated OpenGL 3.3 GPU Metrics (`3440x1440`, NVIDIA GeForce RTX 4060)

Recorded in `reports/campaign_overhaul/gpu_capture_metrics.json` (`boot_ms = 1416 ms`):

| Scene | Draw Calls | Load Time (ms) | Nodes | VRAM (MB) | Notes |
|---|---:|---:|---:|---:|---|
| `01_global_atlas_2d` | `142` | `313` | `1,333` | `468.3` | Under `450` dc target; visually inspected (`0` footer clip) |
| `region_antika` (`2.5D`) | `203` | `341` | `1,423` | `531.5` | `<= 8` active lights (`1` directional); subtle `0.34` parallax diorama |
| `region_rim` (`2.5D`) | `151` | `103` | `1,422` | `531.2` | Under `450` dc target |
| `region_stredovek` (`2.5D`) | `147` | `148` | `1,429` | `531.2` | Under `450` dc target |
| `region_objavy` (`3D Ocean`) | `1,074` | `166` | `1,888` | `568.3` | Pre-existing `PirateOceanMap3D` expanded to 10 positions; exceeds `450` dc 2D/2.5D map target (logged as remaining optimization candidate) |
| `region_prohibicia` (`2.5D`) | `145` | `99` | `1,881` | `568.3` | Under `450` dc target |
| `07_battle_ux_grammar` | `351` | `330` | `1,887` | `569.7` | Captured during Ouroboros progressive duel loader (`process_ms = 20.27 ms`) well below `900` battle dc target |
| `08_comic_clarity_sample` | `43` | — | `103` | `252.4` | `COMIC_ERA5_INTRO` live `u_shadow_lift` verified visually |

---

## Remaining Open Items (Honest Accounting)

1. **`tools/verify_campaign_g1.gd:95` Legacy Boot Check:** Fails only at line 95 (`Expected 5 era_storm_clouds, got 0`) because PR #5 deferred `_build_3d_world()` lazily out of `_ready()` to keep `MainLobby` boot under 5 seconds (33+ runtime checks in G1 still pass). Left intentionally unchanged so `< 5s` cold boot is preserved (`1.42s` observed).
2. **`region_objavy` (`PirateOceanMap3D`) Draw Calls (`1,074` dc):** Pre-existing full-3D ocean/ships map exceeds `450` dc; functional and visually clean (`05_region_objavy_3d.png`), queued for future static island/wave batching if needed.
3. **Human Art Paintovers:** Character/map/comic candidates in `docs/art_review/` remain staged for owner & human artist sign-off (`Ready for Owner Review` / `Needs Human Artist`); Tabletop Relics remain locked (`Approved`).
4. **Live Foreground Human Playtest:** Not yet performed across all 50 encounters end-to-end by a human player in foreground desktop execution.
