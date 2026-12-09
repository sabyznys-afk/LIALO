# LIALO `v0.5.0` Final QA & Verification Report

**Branch:** `main` (local pre-push candidate)  
**Engine & Renderer:** Godot `4.7.2.stable` (`GL Compatibility`, OpenGL 3.3, NVIDIA GeForce RTX 4050 Laptop GPU)  
**Profile Isolation:** All runs executed with `LIALO_TEST_PROFILE_DIR` isolated to `%TEMP%\lialo_v050_goal_test` / `%TEMP%\lialo_v050_smoke_test`.  
**Date:** 2026-12-09

---

## 1. Automated Headless Verification (22 / 22 Suites Passed, `EXIT=0`)

| Suite | Result | Exit Code |
| :--- | :--- | :---: |
| `tools/verify_ci_headless.gd` | 18 core scripts compiled — ALL PASSED | `0` |
| `tools/verify_audit_closure.gd` | 9 passed, 0 failed (`F-01`, `F-MP1`, `F-MP2`, `C-02`, `C-04`, `C-06`) | `0` |
| `tools/verify_texture_cache_recovery.gd` | 7 passed, 0 failed | `0` |
| `tools/verify_audio_wav_isolation.gd` | 7 passed, 0 failed | `0` |
| `tools/verify_alpha_readiness.gd` | 15 passed, 0 failed | `0` |
| `tools/verify_story_comics.gd` | ALL CHECKS PASSED (27 comics, 80 panels) | `0` |
| `tools/verify_i18n_ui.gd` | 46 passed, 0 failed (10 locales × 3,250 keys, zero overflow) | `0` |
| `tools/verify_audio_mix.gd` | 26 passed, 0 failed (5-bus mixer, limiter, MP arena) | `0` |
| `tools/verify_v050_phase5_motion.gd` | 175 passed, 0 failed | `0` |
| `tools/verify_v050_presentation_integration.gd` | 46 passed, 0 failed | `0` |
| `tools/verify_v050_character_state.gd` | 147 passed, 0 failed | `0` |
| `tools/verify_engine_30.gd` | 28 passed, 0 failed | `0` |
| `tools/verify_v043_player_experience.gd` | 97 passed, 0 failed | `0` |
| `tools/verify_v0431_tutorial_recovery.gd` | 49 passed, 0 failed | `0` |
| `tools/verify_phase5b_tutorial_polish.gd` | 37 passed, 0 failed | `0` |
| `tools/verify_phase5a_fr002_fr003.gd` | ALL PASSED | `0` |
| `tools/verify_v041_mp_integrity.gd` | 22 passed, 0 failed | `0` |
| `tools/verify_progression_mp.gd` | ALL CHECKS PASSED (13 check groups) | `0` |
| `tools/verify_cinematic_system.gd` | VERIFY_CINEMATIC_SYSTEM_ALL_PASSED | `0` |
| `tools/verify_power_25d_p2b.gd` | 15/15 base + 5/5 era Power Cards verified | `0` |
| `tools/art_generation/verify_import.gd` | 4 ok, 0 failed | `0` |
| `python tools/validate_ai_studio.py --require-report` | 0 error(s), 0 warning(s) | `0` |

---

## 2. Real-GPU OpenGL 3.3 Visual QA & Windows Desktop Release Export

- **OpenGL 3.3 Captures (`--rendering-driver opengl3`):**
  - `tools/capture_v050_art_renaissance.gd` -> `ART_RENAISSANCE_CAPTURES_COMPLETE` (`EXIT=0`) across `1366×768` and `1920×1080`.
  - `tools/capture_v050_phase5_gpu.gd` -> `PHASE5_TASK5_GPU_CAPTURES_COMPLETE` (`EXIT=0`, 14 captures across `1366×768`, `1920×1080`, `3440×1440`).
  - Visually inspected via `read_file`: `01a_sp_rest_1366x768.png`, `02a_sp_attack_1920x1080.png`, `05a_mp_play_normal_1366x768.png`, `08a_campaign_normal_1920x1080.png`, plus character/card/relic contact sheets and updated PNGs.
- **Windows Desktop Export (`build/windows/v0.5.0/LIALO.exe`):**
  - Command: `Godot_v4.7.2-stable_win64_console.exe --headless --path . --export-release "Windows Desktop" "build/windows/v0.5.0/LIALO.exe"` -> `EXPORT_EXIT=0`.
  - Artifact size: `543,406,792` bytes (`~518.23 MB` embedded PCK).
- **10-Second Isolated OpenGL 3.3 Smoke Launch:**
  - `SMOKE_ALIVE_10S=True | EXIT_CODE=STILL_ALIVE` under `LIALO_TEST_PROFILE_DIR=%TEMP%\lialo_v050_smoke_test`.
  - `STDERR`: empty (0 errors/warnings).

---

## 3. Remaining Items / Known Limitations

1. **4 Bespoke Composer BGM Stems (`Phase 7`):** `bgm_peddler_shop`, `bgm_comic_lore`, `bgm_victory_chalice`, `bgm_act_vi_scribe` remain missing composer deliverables per [`SOUNDTRACK_AUDIT.md`](SOUNDTRACK_AUDIT.md) (gameplay audio uses existing bus-mixed fallback tracks without error).
2. **`tools/verify_i18n.py` (`fontTools` dependency):** System Python lacks the optional `fontTools` package for offline TTF glyph coverage inspection; in-engine localization & overflow checks passed `46/46` via `tools/verify_i18n_ui.gd`.
3. **Human Foreground Playtest Pending:** Phase 5 & release-candidate status remains `READY FOR REVIEW` pending foreground human playtest on `build/windows/v0.5.0/LIALO.exe`.
4. **Multi-Machine WAN / Steamworks MP:** Not verified in automated localhost/loopback suites (`LAN/VPN` ENet localhost validated).
