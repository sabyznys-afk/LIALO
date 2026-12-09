# LIALO — Local Verification Checklist for the Next Claude Code Session

> Everything here is built from committed docs/scripts, not invented output.
> Fill in actual exit codes and logs; label claims per `.agents/rules/testing-and-evidence.md`.
>
> **Session 9 note:** four headless checks already passed in GitHub Actions run #10 (ID `48385831774`, commit `7bf2f51`): `verify_i18n.py --require-all-10`, `verify_ci_headless.gd`, `verify_texture_cache_recovery.gd`, `verify_audio_wav_isolation.gd`. A local baseline is still required because CI is Windows-hosted, headless-only and does not exercise the local profile, GPU or gameplay paths.

## 0. Environment Probe

- [ ] Repo worktree: `D:\downpour-godot` (per CLAUDE.md) → `git status`, `git branch --show-current`.
- [ ] `git fetch --all` then checkout `audit/lialo-independent-review-20261209` (head must be ≥ `7bf2f51` + the Session 9 documentation commit). Note `main` is `85d39ed` (PR #2 merge, finding B-01); do not assume the audit branch contains it.
- [ ] Preserve uncommitted work (treat as someone else's WIP — CLAUDE.md).
- [ ] Godot: probe `C:\Users\arnos\Godot\Godot.exe` and `Godot_v4.7.2-stable_win64_console.exe`; require `--version` = 4.7.2.stable (CLAUDE.md path vs GEMINI.md name — G-02). Never rename the console wrapper.
- [ ] Every Godot invocation: `$env:LIALO_TEST_PROFILE_DIR = <scratch>`; timeout ≤ 120 s; never touch real saves.

## 1. Baseline (BEFORE any new edits)

- [ ] `Godot --headless --path . --import` (refresh class cache; do NOT commit `*.import` churn).
- [ ] `Godot --headless --path . --script tools/verify_ci_headless.gd` → record PASS/FAIL + log. (CI: PASS, 18 scripts.)
- [ ] `Godot --headless --path . --script tools/verify_texture_cache_recovery.gd` (FX-1). (CI: PASS, 7 assertions; recovery-after-failed-load not proven, C-12.)
- [ ] `Godot --headless --path . --script tools/verify_audio_wav_isolation.gd` (FX-2). (CI: 14 passed, 0 failed. The fixture is now `res://assets/audio/sfx_ui_click.wav`; a missing fixture fails the test instead of skipping.)

## 2. Outstanding Investigations (ordered)

### 2.1 F-MP2 — host robustness (P1-risk, read-only)
- [ ] Open `scripts/mp/mp_authority.gd` → `_validate_play`: confirm bounds (0 ≤ idx < hand.size) and duplicate-index rejection for `card_indices`. Confirm `_apply_damage` handles an empty-attacker Dictionary (timeout blood tax passes `{}`), and `_check_match_winner`/`_resolve_target_seat` contracts. If unchecked: smallest host-side guard + malformed-RPC test.

### 2.2 C-02 — infusion double-application (P1-risk, read-only)
- [ ] In `scripts/battle_table_3d.gd`: grep `apply_infusion_play_effects` AND `calculate_hand_score`. For one card play, record: who calls each, who applies returned aggregation to game state, MP path equivalents. If both mutate the same play's score/pts: fix at the caller (single source of truth), add scored test. If one is presentation-only: document and close as false positive.

### 2.3 F-01 — joypad stage/sort alias (P1)
- [ ] In `scripts/battle_table_3d.gd` + `downpour_root.gd`: find handlers of `lialo_sort` and `lialo_stage`; determine if both can trigger from the same physical press in the same UI context (event consumption, mode guards).
- [ ] If alias active: rebind `lialo_sort` joypad button 3 → **button 8 (R3)** (verified free: used = 0,1,2,3,4,6,9,10,11,13,14), in `project.godot` AND the default-keybinding source in `scripts/lialo_catalog.gd` tail (`get_default_keybindings` lives past the remote read limit — read it locally and check whether it stores joypad events; `KeyRemapModal` is keyboard-only).
- [ ] Verify saved-user-settings path can't silently restore the collision (`apply_keybindings` behavior on old saves).
- [ ] Regression: InputMap assertion script (both actions respond, no shared physical event); document tutorial hint text that references buttons.
- [ ] Separately evaluate `lialo_confirm`/`lialo_play` button-0 overlap — do not change without context evidence.

### 2.4 C-04 — SURVIVE_ROUNDS config assertion
- [ ] Add validation (stage load or campaign verifier): reject/warn when `target_rounds > max_rounds` in stage data = unwinnable, no config validation.

### 2.5 F-02 — memory measurement (optional)
- [ ] Confirm Theodoric carve-out cost via `ResourceStreamer.capture_memory_snapshot()` across an era switch; only re-tune if profiling shows real retention cost. A short explanatory comment remains PROPOSED (deferred).

### 2.6 CI follow-ups (Session 9)
- [ ] Dispatch `LIALO Validation` with `extended=true` once and record the real result of `run_all_verifiers_headless.gd` (never executed so far).
- [ ] C-12: design a deterministic failed-then-succeeded texture fixture for `verify_texture_cache_recovery.gd` (separate focused change).
- [ ] B-01: decide how the audit branch reaches `main` (PR review); do not merge without a green run on the PR.

## 3. Regression & Suite Order (after investigations, log every exit code)

1. [ ] `tools/verify_ci_headless.gd`
2. [ ] New regression tests (above).
3. [ ] Gameplay: `verify_gameplay_overhaul.gd`, `verify_engine_30.gd`, `verify_master_overhaul.gd`, `verify_save_migration.gd`, `verify_battle_redesign.gd`.
4. [ ] MP (mandatory per multiplayer-safety §5 if any `scripts/mp/` changed): `verify_progression_mp.gd`, `verify_v041_mp_integrity.gd`, `verify_mp_expansion.gd`.
5. [ ] v0.5.0 presentation: `verify_v050_character_state.gd`, `verify_v050_phase5_motion.gd`, `verify_v050_presentation_integration.gd`, `verify_phase5a_fr002_fr003.gd`, `verify_phase5b_tutorial_polish.gd`, `verify_v0431_tutorial_recovery.gd`.
6. [ ] Locale: `python tools/verify_i18n.py --require-all-10` (CI: PASS), `verify_i18n_runtime.gd`, `verify_i18n_ui.gd`.
7. [ ] Audio: `tools/verify_audio_mix.gd` (5 buses, limiter ceiling ≤ -0.49 dB, throttle, duck reset).
8. [ ] GPU (NOT --headless, `--rendering-driver opengl3`, 1920×1080 + 1366×768): relevant `capture_v050_*.gd` + inspect captures.

## 4. Evidence Requirements

- [ ] Save logs to `Reports/Logs/` (do not overwrite existing), exact exit codes recorded.
- [ ] Baseline-vs-final diff (`git diff` scoped to task files; never `git add -A`).
- [ ] Report with the 5 headers of `docs/ai-studio/OUTPUT_AND_REVIEW_STANDARD.md`.
- [ ] Human-tagged gameplay smoke: tutorial lesson 1 (suit/rank/draw/finish), one campaign duel with an infused card (C-02), one local 2-seat MP match incl. a disconnect/reconnect (F-MP1/F-MP2), joypad stage+sort (F-01).

## 5. Current Verification State (updated Session 9)

The fixes on the audit branch (`725b8e7`) are code-committed and read-back verified. Two have
headless CI evidence from run #10 (ID `48385831774`, commit `7bf2f51`): FX-1 (7 assertions,
limited coverage) and FX-2 (14/14). **No local Godot execution, no GPU run, no multiplayer run
and no human playtest has occurred.** The P1/P1-risk items (F-01, C-02, F-MP2) have no
runtime evidence. This checklist is the exact plan to close those gaps.
