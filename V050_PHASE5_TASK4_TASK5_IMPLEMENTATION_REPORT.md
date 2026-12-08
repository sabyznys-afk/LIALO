# LIALO `v0.5.0` Official Phase 5 — Tasks 0, 4 & 5 Implementation Report

**Branch:** `release/v0.5.0-visual-renaissance`  
**Engine & Renderer:** Godot `4.7.2.stable`, `GL Compatibility` (`OpenGL 3.3`, NVIDIA GeForce RTX 4050 Laptop GPU)  
**Date:** 2026-12-08  
**Status:** **`READY FOR REVIEW`** *(Official Phase 5 Tasks 0–5 complete in code, automated tests, and OpenGL 3.3 visual QA; final `v0.5.0-alpha` lock awaits Phases 1–4 art merge and foreground human playtest)*

---

## 1. Summary & Evidence Classification

- **Implemented:**
  - **Task 0 (Roadmap & Naming Clarity):** Disambiguated **Official `v0.5.0` Phase 5 (Animation, Idle Personality & Card Combat Feel)** from closed **Historical Pre-Phase 5 (`integration/v050-friend-updates` @ `3204a25`)** across `TO-DO-LIST.md`, `V050_MASTER_PRODUCTION_PLAN.md`, `V050_PRODUCTION_TRACKER.md`, and `docs/ai-studio/PROJECT_CONTEXT.md`.
  - **Task 4 (Shared Semantic Card Timing & Tween Deduplication):**
    - `scripts/ui/ui_motion.gd`: Added global game pace state (`normalize_game_pace`, `set_game_pace`, `get_game_pace`), `card_travel_duration()`, `card_beat_delay()`, per-node slot-based tween deduplication (`replace_tween`, `kill_tween`, `has_active_tween`), <50 ms initial stage snap (`minf(0.048, ...)`), and canonical Y/Z base preservation in `hop_card_3d` so rapid double-hops never drift upward.
    - `scripts/presentation/combat_presentation_director.gd`: Registered `"target_select"` (`PRIORITY_ANTICIPATION`, group `"target_select"`).
    - `scripts/downpour_root.gd` & `scripts/ui/lobby_card_choreographer.gd`: Synced `UiMotion.set_game_pace(...)` from options, deduplicated transition curtain tweens (`_play_transition_to`), and added a calm symmetric static woodcut tableau in `LobbyCardChoreographer` when Reduced Motion is active.
    - `scripts/battle_table_3d.gd`: Routed `_pace()` through `UiMotion.pace_duration`, forwarded `opts_game_pace` to `stage_card_3d_feedback`, `pulse_callout`, and `hop_card_3d`, and deduplicated card inspect/travel tweens (`UiMotion.replace_tween(fn, "card_travel")`, `arc_h = 0.0` under Reduced Motion).
    - `scripts/mp/mp_anim_fx.gd`: Scaled all MP action timelines via `UiMotion.pace_duration(...)` and recorded `flight_dur` / `_mp_recoil_dur` metadata for verification.
    - `scripts/mp/mp_battle_table_3d.gd`: Routed `_toggle_mp_stage_card` and `select_mp_target` through `MpPresentationDirector`, added `UiMotion.stage_card_3d_feedback` and target callout pulse, deduplicated `mp_banner` and `mp_prop` tweens, and prevented hover scale lerp from overwriting active `card_stage` snaps.
    - `scripts/ui/regional_map_25d.gd`: Added `UiMotion.pulse_callout` / `pop_feedback` on `select_stage`, panel open/close transitions on `_toggle_contracts_drawer` with immediate `_closing` state sync for the Synergy Pill, and frame-rate-independent parallax lerp (`1.0 - exp(-5.0 * delta)`).
  - **Task 5 (Unobstructed Temporal OpenGL 3.3 QA):** Upgraded `tools/capture_v050_phase5_gpu.gd` to suppress tutorial/unlock-tip popups and capture 14 temporal/accessibility/resolution frames in `screenshots/v050_phase5_task5_qa/` (`1366×768`, `1920×1080`, `3440×1440`).
- **Tested (Automated Headless, Isolated `LIALO_TEST_PROFILE_DIR`):** All 13 Godot headless/validator suites passed with `EXIT=0` after the final code edit (see §2).
- **Visually Inspected (OpenGL 3.3 GPU Captures):** All 14 Task 5 captures generated (`EXIT=0`) and inspected via `read_file` with zero tutorial/unlock-tip obstruction and zero HUD clipping across `1366×768`, `1920×1080`, and `3440×1440` (see §3).
- **Human Tested:** **Pending** — foreground desktop playtest by a human player has not yet been executed on this branch.

---

## 2. Post-Edit Automated Verification Results

All Godot processes ran with isolated `LIALO_TEST_PROFILE_DIR` and `NotificationTimeoutSeconds <= 120`:

| Suite / Tool | Scope | Result | Exit Code |
| :--- | :--- | :---: | :---: |
| `tools/verify_v050_phase5_motion.gd` | 29 archetypes, 2.5D registration, RM parity, Task 4 shared pace & tween dedup | **175 passed, 0 failed** | `0` |
| `tools/verify_v050_presentation_integration.gd` | Event contract, dedup, stale gen, SP/MP stage & `target_select` flow | **46 passed, 0 failed** | `0` |
| `tools/verify_v050_character_state.gd` | Character state ownership & presenter transitions | **147 passed, 0 failed** | `0` |
| `tools/verify_engine_30.gd` | 30-item engine, HUD, ScoringEngine, AI & options | **28 passed, 0 failed** | `0` |
| `tools/verify_v043_player_experience.gd` | Player experience & onboarding baseline | **97 passed, 0 failed** | `0` |
| `tools/verify_v0431_tutorial_recovery.gd` | Tutorial Academy Lessons 1–4 + Practice Duel | **49 passed, 0 failed** | `0` |
| `tools/verify_phase5b_tutorial_polish.gd` | Reading time, per-step allowlist, feedback throttling | **37 passed, 0 failed** | `0` |
| `tools/verify_phase5a_fr002_fr003.gd` | Campaign QOL, Synergy Pill, MP Champion Passives | **146 passed, 0 failed** | `0` |
| `tools/verify_v041_mp_integrity.gd` | Host-authoritative MP rules & parity | **22 checks, 0 failures** | `0` |
| `tools/verify_progression_mp.gd` | Progression, saves, MP config & 13 overhaul sections | **13 sections, 0 failures** | `0` |
| `tools/verify_cinematic_system.gd` | 8 cinematic GLBs + 15 SPEC + 5 era profiles | **ALL PASSED** | `0` |
| `tools/verify_power_25d_p2b.gd` | 20 True-3D Power Cards & SFX stems | **ALL PASSED** | `0` |
| `tools/verify_i18n_ui.gd` | 10-locale parity (3,250 keys), plurals, comic & UI overflow | **46 passed, 0 failed** | `0` |
| `python tools/validate_ai_studio.py --require-report` | AI Studio rules, skills, docs & links | **0 error(s), 0 warning(s)** | `0` |

*Note on `python tools/verify_i18n.py --require-all-10`:* Not runnable in this environment because `fontTools` is not installed (`ModuleNotFoundError: No module named 'fontTools'`, `EXIT=1`); 10-locale key parity and UI/CJK/Cyrillic overflow were verified via `tools/verify_i18n_ui.gd` (**46 passed, 0 failed**, `3,250` keys per locale), and Tasks 0/4/5 added zero new player-facing strings.

---

## 3. Visually Inspected OpenGL 3.3 Captures (`screenshots/v050_phase5_task5_qa/`)

Captured via `Godot_v4.7.2-stable_win64_console.exe --rendering-driver opengl3 --path . -s res://tools/capture_v050_phase5_gpu.gd` (`EXIT=0`):

- **SP Selection / Staging (`1366×768`):** `01a_sp_rest_1366x768.png` -> `01b_sp_staged_1366x768.png` — unobstructed table, paired Eights staged (`PLAY: +16 pts (x2.0)` bottom bar and `PREVIEW 8 x 2 = +16` score capsule).
- **SP Attack -> Impact -> Recovery (`1920×1080`):** `02a_sp_attack_1920x1080.png` -> `02b_sp_impact_1920x1080.png` -> `02c_sp_recovery_1920x1080.png` — clean temporal progression from King Charles IV attack flourish, to golden `hit_flash` recoil + chalice glow, to canonical resting recovery with 3D hand visible.
- **SP Reduced Motion Impact (`1920×1080`):** `03_sp_impact_rm_1920x1080.png` — upright calm pose, static outline ring, zero camera shake/offset.
- **SP Victory & Defeat (`1920×1080`):** `04a_sp_victory_1920x1080.png`, `04b_sp_defeat_1920x1080.png` — terminal outcome poses held cleanly.
- **MP Play Normal vs Reduced Motion (`1366×768`), Combo (`1920×1080`), Ultrawide 4-Seat (`3440×1440`):** `05a_mp_play_normal_1366x768.png`, `05b_mp_play_rm_1366x768.png`, `06_mp_combo_1920x1080.png`, `07_mp_arena_3440x1440.png` — static outline rings under Reduced Motion, clean 4-seat nameplate spacing and right-hand target plaques at `3440×1440`.
- **Campaign `RegionalMap25D` Normal vs Reduced Motion (`1920×1080`):** `08a_campaign_normal_1920x1080.png`, `08b_campaign_rm_1920x1080.png` — zero parallax drift and crisp pin selection.

---

## 4. Remaining Limitations

1. **Human Desktop Playtest:** Automated and GPU frame checks do not replace real mouse/keyboard feel validation across `fast`, `normal`, and `relaxed` paces.
2. **Phases 1–4 Art Lock (`art/v0.5.0-art-renaissance`):** Still separate from `release/v0.5.0-visual-renaissance`; Official Phase 5 remains **`READY FOR REVIEW`** until art integration and human playtest sign-off.
3. **WAN Multiplayer:** Verified via deterministic SceneTree/ENet authority checks on localhost; live internet peer-to-peer latency remains unverified.
