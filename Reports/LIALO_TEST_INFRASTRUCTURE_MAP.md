# LIALO — Test Infrastructure Map (static repository audit, 2026-12-09; CI results added Session 9)

> Built from the committed repo only. "Designed to detect" comes from script names,
> headers and the two verifier sources read in full (`verify_ci_headless.gd`,
> `verify_audio_mix.gd`). **Existence ≠ execution.** The only executions recorded here are
> the four checks that passed in GitHub Actions run #10 (ID `48385831774`, commit `7bf2f51`);
> everything else remains unexecuted.

## 1. Aggregate Entry Points

| Entry point | Type | Scope | Notes |
|---|---|---|---|
| `tools/verify_ci_headless.gd` | Headless smoke | Compile-loads 18 core scripts (catalog, scoring, monoliths, MP set, UI panels) | 30 s self-timeout; quits 0/1. **Wired into CI (`headless-core`); PASS, 18 scripts, run #10.** |
| `tools/run_all_verifiers_headless.gd` | Headless aggregate | Sequential verifier execution with per-suite timeout, SKIP vs FAIL distinction, exit-code summary | Added in Session 5 on the audit branch. **Never executed** (the extended job was skipped in run #10). |
| `tools/verify_i18n.py` + `extract_i18n.py` | Python | 10-locale pack completeness; `--require-all-10` is a documented post-merge gate (git-collaboration rule §5) | `verify_i18n.py --require-all-10` PASS in CI run #10 (`i18n-static`). |
| `Spusti_Hru.bat`, `Otvor_Godot_Editor.bat`, `Exportuj_Hru.bat` | Windows wrappers | Local run/editor/export convenience | Expected Godot location probed locally |

**Finding C-10 (Session 4 report: C-01):** originally no `.github/` tree. The Session 5 workflow `.github/workflows/lialo-validation.yml` exists on the audit branch and its push-validation gates passed in run #10. It is not on `main`.
**Finding C-11 (Session 4 report: C-02):** no full-suite aggregate runner. The runner now exists but has never executed, so full-suite automation is still unproven.

## 2. Headless Logic Verifiers (`tools/verify_*.gd`; `extends SceneTree` convention)

Inventory by domain (from committed `tools/` listing; individual assertions **not inspected** unless noted):

| Domain | Scripts |
|---|---|
| Gameplay/rules | `verify_gameplay_overhaul.gd`, `verify_engine_30.gd`, `verify_engine_overhaul.gd`, `verify_battle_redesign.gd`, `verify_master_overhaul.gd`, `sim_balance_telemetry.gd` |
| Campaign/integrity | `verify_campaign_g1..g4`, `verify_campaign_expansion.gd`, `verify_v041_campaign_integrity.gd`, `verify_lore_and_codex.gd`, `verify_story_comics.gd`, `verify_catalog_cleanup.gd` |
| Save/locale | `verify_save_migration.gd`, `verify_i18n_runtime.gd`, `verify_i18n_ui.gd` |
| Multiplayer | `verify_progression_mp.gd`, `verify_v041_mp_integrity.gd`, `verify_mp_expansion.gd` |
| Phases 4–5 / v0.5.0 | `verify_v043_player_experience.gd`, `verify_v0431_tutorial_recovery.gd`, `verify_v042_world_identity.gd`, `verify_phase5a_fr002_fr003.gd`, `verify_phase5b_tutorial_polish.gd`, `verify_v050_character_state.gd`, `verify_v050_phase5_motion.gd`, `verify_v050_presentation_integration.gd` |
| Content waves | `verify_wave_e5_e6_m5.gd`, `verify_wave_f.gd`, `verify_wave_h.gd` (+ `_visual` variants) |
| Assets/3D | `verify_hearts_3d.gd`, `verify_hero_table_props.gd`, `verify_era_opponents.gd`, `verify_characters_e3_gpu.gd`, `verify_map_landmarks_e4_gpu.gd`, `verify_power_e2_all15_gpu.gd`, `verify_power_25d_p2b.gd`, `verify_intro_lobby_3d.gd`, `verify_blender_vfx.gd` |
| HUD/audio/perf | `verify_hud_and_controls.gd`, `verify_audio_mix.gd` **(read in full)**, `verify_alpha_readiness.gd`, `verify_alpha_visual_qa.gd`, `benchmark_engine.gd`, `benchmark_gpu_fps.gd` |
| **Added by this audit** | `verify_texture_cache_recovery.gd` (committed 725b8e7; **executed in CI run #10: 7 assertions PASS, limited coverage, C-12**), `verify_audio_wav_isolation.gd` (committed 725b8e7, corrected in e8fec1f and 7bf2f51; **executed in CI run #10: 14 passed, 0 failed**), `run_all_verifiers_headless.gd` (Session 5; never executed) |

Mandatory-after-`scripts/mp/`-edit suites per `.agents/rules/multiplayer-safety.md` §5: `verify_progression_mp.gd`, `verify_v041_mp_integrity.gd` (+ `verify_v042_world_identity.gd` when seat HUD changes).

## 3. GPU / Capture Tools (must NOT run `--headless`)

`capture_full_game_audit.gd`, `capture_visual_overhaul_qa.gd`, `capture_v0198_3d_qa_sheet.gd`, `capture_v040_expansion_qa.gd`, `capture_v041_integrity_qa.gd`, `capture_v050_*.gd` (3 files), `capture_25d_and_shield_sheet.gd`, `capture_all_relics_sheet.gd`, `capture_relic_screenshot.gd`, `render_glb_icons.gd`, `run_v042_playtest_route_gpu.gd`. Rule: `--rendering-driver opengl3`, capture 1920×1080 + 1366×768, inspect images via tool; `frame_post_draw` hangs under `--headless` (GEMINI.md). These are not part of CI.

## 4. Python Tooling (non-runtime QA)

`extract_i18n.py`, `verify_i18n.py`, `v050_asset_audit.py`, `v050_character_harmonize.py`, art-pipeline generators (`blender_generate_*.py`, `generate_*.py`, `medievalize_cards.py`, `remaster_*.py`), `setup_ai_studio.py`, `validate_ai_studio.py`, `ai_studio_inspect.py`.

## 5. Conventions Confirmed

- Headless: `$env:LIALO_TEST_PROFILE_DIR` scratch dir mandatory (`SaveStore.resolve_path` honors it); timeout ≤120 s; internal quit-timer required (new tests comply, 30 s).
- Verdict labels: Tested / Visually Inspected / Interactively Tested / Human Tested / Unverified.
- `.gd.uid` companions missing for `verify_phase5a_fr002_fr003.gd`, `verify_phase5b_tutorial_polish.gd` (and 2 battle scripts) — editor regenerates; hygiene only.
- CI invocation: Godot 4.7.2 console wrapper under its original filename (never renamed), two `--import` passes before any script run.

## 6. Gaps & Recommended CI Improvements

1. **Hosted CI** → implemented (`lialo-validation.yml`, audit branch) and passing for the headless core gate in run #10. GPU suites stay local/manual. Remaining: merge path to `main` (B-01).
2. **Aggregate runner** → implemented, never executed. Dispatch the extended job once and fix what it reveals.
3. Suite ages: several `verify_wave_*`/`verify_v0198/v040`-era scripts may be stale relative to v0.5.0 systems — mark each PASS/FAIL/STALE at the next local run and archive stale ones to `tools/legacy/` (do not delete silently).
4. MP suites cover lobby + progression well; no verifier exercises a **malformed-RPC host robustness** case (relates to F-MP2) — add one after `_validate_play` is reviewed.
5. Audit tests: the WAV test's guessed-fixture weakness is **resolved** (real fixture `sfx_ui_click.wav`, hard failure if missing). The texture test's failed-then-recovered gap remains (C-12).

## 7. Execution Status

Executed and passing in CI run #10 (headless, Windows, Godot 4.7.2.stable): `verify_i18n.py --require-all-10`, `verify_ci_headless.gd` (18 scripts), `verify_texture_cache_recovery.gd` (7 assertions), `verify_audio_wav_isolation.gd` (14/14).

Every other suite in this map is **UNVERIFIED as of 2026-12-09** — inclusion documents
existence and intent only. Remaining runtime results belong to the local session (see checklist).
