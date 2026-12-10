# LIALO `v0.5.0` Final QA & Verification Report

**Branch:** `main` (local pre-push candidate)  
**Engine & Renderer:** Godot `4.7.2.stable` (`GL Compatibility`, OpenGL 3.3, NVIDIA GeForce RTX 4050 Laptop GPU)  
**Profile Isolation:** All runs executed with `LIALO_TEST_PROFILE_DIR` isolated to `%TEMP%\lialo_v050_goal_test` / `%TEMP%\lialo_v050_smoke_test`.  
**Date:** 2026-12-09

---

## 1. Automated Headless Verification (34 / 35 Suites Passed, `EXIT=0`)

| Suite | Result | Exit Code |
| :--- | :--- | :---: |
| `tools/verify_ci_headless.gd` | 18 core scripts compiled — ALL PASSED | `0` |
| `tools/verify_audit_closure.gd` | 12 passed, 0 failed (`F-01`, `F-MP1`, `F-MP2`, `C-02`, `C-04`, `C-06`, `F-T1`) | `0` |
| `tools/verify_texture_cache_recovery.gd` | 12 passed, 0 failed (incl. `C-12` failed->create->reload recovery) | `0` |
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
| `python tools/verify_i18n.py --require-all-10` | 3,250 keys × 10 locales, 100% glyph coverage (`stdlib cmap`) | `0` |
| `tools/verify_save_migration.gd` | 12 passed, 0 failed | `0` |
| `tools/verify_v041_campaign_integrity.gd` | 41 passed, 0 failed | `0` |
| `tools/verify_v042_world_identity.gd` | 134 passed, 0 failed | `0` |
| `tools/verify_campaign_expansion.gd` | 98 passed, 0 failed | `0` |
| `tools/verify_lore_and_codex.gd` | ALL_MILESTONE_2_CHECKS_PASS (0 failures) | `0` |
| `tools/verify_mp_expansion.gd` | 48 passed, 0 failed | `0` |
| `tools/verify_hud_and_controls.gd` | 27 passed, 0 failed | `0` |
| `tools/verify_i18n_runtime.gd` | 28 passed, 0 failed | `0` |
| `tools/verify_era_opponents.gd` | 5/5 Era 3D models passed (0 failures) | `0` |
| `tools/verify_hero_table_props.gd` | VERIFY_HERO_TABLE_PROPS_ALL_PASSED | `0` |
| `tools/verify_intro_lobby_3d.gd` | ALL CHECKS PASSED | `0` |
| `tools/verify_battle_redesign.gd` *(legacy)* | 4 stale Rival-Turn cutscene assertions (`EXIT=1`) | `1` |
| `tools/verify_catalog_cleanup.gd` | ALL CHECKS PASSED (fixed `SaveStore.resolve_path` ADR-004 isolation) | `0` |

---

## 2. Real-GPU OpenGL 3.3 Visual QA & Windows Desktop Release Export

- **OpenGL 3.3 Captures (`--rendering-driver opengl3`):**
  - `tools/capture_v050_art_renaissance.gd` -> `ART_RENAISSANCE_CAPTURES_COMPLETE` (`EXIT=0`) across `1366×768` and `1920×1080`.
  - `tools/capture_v050_phase5_gpu.gd` -> `PHASE5_TASK5_GPU_CAPTURES_COMPLETE` (`EXIT=0`, 14 captures across `1366×768`, `1920×1080`, `3440×1440`).
  - Visually inspected via `read_file`: `01a_sp_rest_1366x768.png`, `02a_sp_attack_1920x1080.png`, `05a_mp_play_normal_1366x768.png`, `08a_campaign_normal_1920x1080.png`, plus character/card/relic contact sheets and updated PNGs.
- **Windows Desktop Export (`build/windows/v0.5.0/LIALO.exe`):**
  - Command: `Godot_v4.7.2-stable_win64_console.exe --headless --path . --export-release "Windows Desktop" "build/windows/v0.5.0/LIALO.exe"` -> `EXPORT_EXIT=0`.
  - Artifact size (optimized WebP `q=0.88` on comics/maps/textures + 4 dead textures archived): `403,209,408` bytes (`384.53 MB`, down from `543,406,792` bytes / `518.23 MB` — **133.70 MB saved**).
- **10-Second Isolated OpenGL 3.3 Smoke Launch:**
  - `SMOKE_ALIVE_10S=True | EXIT_CODE=STILL_ALIVE` under `LIALO_TEST_PROFILE_DIR=%TEMP%\lialo_v050_smoke_test`.
  - `STDERR`: empty (0 errors/warnings).

---

## 3. Remaining Items / Known Limitations

1. **4 Bespoke Composer BGM Stems (`Phase 7`):** `bgm_peddler_shop`, `bgm_comic_lore`, `bgm_victory_chalice`, `bgm_act_vi_scribe` remain missing composer deliverables per [`SOUNDTRACK_AUDIT.md`](SOUNDTRACK_AUDIT.md) (gameplay audio uses existing bus-mixed fallback tracks without error).
2. **Legacy Historical Script (`verify_battle_redesign.gd`):** Exited `1` with 4 assertions expecting always-on Rival Turn cutscenes (later intentionally narrowed for battle pacing).
3. **Human Foreground Playtest Pending:** Phase 5 & release-candidate status remains `READY FOR REVIEW` pending foreground human playtest via [`V050_PLAYTEST_CHECKLIST.md`](V050_PLAYTEST_CHECKLIST.md) on `build/windows/v0.5.0/LIALO.exe`.
4. **Multi-Machine WAN / Steamworks MP:** Not verified in automated localhost/loopback suites (`LAN/VPN` ENet localhost validated).

---

## Post-Playtest UX Overhaul Verification (2026-12-10)

### Automated Headless & Python Suites (Isolated `LIALO_TEST_PROFILE_DIR`)
- `tools/run_all_verifiers_headless.gd -- --extended`: **16 PASS, 0 FAIL, 0 SKIP, 0 TIMEOUT** (`2 DISABLED` pre-existing: `gameplay-overhaul`, `master-overhaul`), `EXIT=0`.
- `tools/verify_v043_player_experience.gd`: **97 passed, 0 failed**, `EXIT=0` (updated 2 DeckBuilder pillar assertions to match the 5-Step Wizard tabs/summary).
- `tools/verify_v0431_tutorial_recovery.gd`: **49 passed, 0 failed**, `EXIT=0`.
- `tools/verify_story_comics.gd`: **ALL CHECKS PASSED**, `EXIT=0`.
- `tools/verify_i18n_ui.gd`: **46 passed, 0 failed**, `EXIT=0`.
- `python tools/verify_i18n.py --require-all-10`: **ALL CHECKS PASSED** (`3,250` keys × 10 locales, 0 errors), `EXIT=0`.
- `python tools/validate_ai_studio.py --require-report`: **0 error(s), 0 warning(s)**, `EXIT=0`.

### OpenGL 3.3 Visual QA & Windows Desktop Export
- Captured and inspected **10** OpenGL 3.3 screenshots at `1366×768` (`01_map_with_card.png` .. `10_comic_hms_pearl.png`): confirmed clean World Map top bar, absence of the floating `PEDDLER'S SHOP` plaque, 3.0s auto-hide of `campaign_card_panel`, all 5 Wizard steps fitting cleanly without overlap, speech bubble text contained inside stylized balloons, and brightened dark comic layers (`98` `L0_bg` / `L1_mid` PNGs via `tools/v051_comic_brightness_polish.py`).
- Exported `build/windows/v0.5.0/LIALO.exe` (`EXIT=0`) and verified a clean **10-second** isolated OpenGL 3.3 smoke launch (`ALIVE_AFTER_10S=True`, zero errors).
