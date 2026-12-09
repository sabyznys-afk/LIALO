# LIALO — Remote Static Audit, Session 4 (2026-12-09)

> Evidence labels follow `.agents/rules/testing-and-evidence.md`:
> Inspected = fully read source; Partially = truncated/unreachable portions exist;
> Unverified = no runtime execution performed anywhere this session.
> **No Godot execution occurred in this session. No test result is a runtime result.**
>
> *Session 9 note: this report is a historical Session 4 record and its body is unchanged. Later CI runs and corrections are in §10 and in `LIALO_CI_IMPLEMENTATION_REPORT.md`.*

## 1. Repository & Branch Verification

- Repo: `sabyznys-afk/LIALO` (LIALO — Chronicles of the Eternal Table; confirmed not Terrible Transit).
- Working branch: `audit/lialo-independent-review-20261209`, head **725b8e7** (audit fixes), parent **0b67f89** (`main`, v0.5.0 release 2026-12-08).
- `main` and `future-update` untouched all session. No force operations, no history rewrites.
- Environment: browser/GitHub-only. No local clone, no Godot, no PowerShell — declared limitation, not worked around.

## 2. Files Inspected This Session (complete reads)

| File | Scope | Verdict |
|---|---|---|
| `scripts/mp/mp_transport.gd` | Invite URIs, ENet/Steam adapters | Clean; P3 port-parse note (F-T1) |
| `scripts/mp/mp_network.gd` (~85%) | Lobby, reconnect, RPC boundary | F-MP1 confirmed; tail unread |
| `scripts/mp/mp_authority.gd` (~65%) | Host authority, validation, combat | Validation sound so far; `_validate_play` internal bounds unread (F-MP2) |
| `scripts/mp/mp_config.gd` | Deck sanitize, archetypes, items | Strong remote-input sanitization; test-gate note G-03 |
| `scripts/tutorial/tutorial_director.gd` (~90%) | Lesson specs & validation | Clean; P3 dead spec ids (F-D1) |
| `CLAUDE.md`, `GEMINI.md`, `.agents/rules/*` (6 of 9), `.agents/skills/` listing | Governance | Documented drift G-01/G-02 |

Carried from Session 2 (complete reads): `battle_rules_engine.gd`, `toon_style.gd`, `game_audio.gd`, `lialo_i18n.gd`, `encounter_integrity_resolver.gd`, all three `scripts/presentation/*`, `key_remap_modal.gd`. Session 1: `project.godot`, `AGENTS.md`, `save_store.gd`, `game_events.gd`, `resource_streamer.gd`.

## 3. Files Only Partially Accessible (connector ~40 KB read ceiling)

`scoring_engine.gd` (~70%), `encounter_rules_engine.gd` (~85%), `lialo_catalog.gd` (~40%), `mp_network.gd` tail, `mp_authority.gd` tail, `tutorial_director.gd` tail.

## 4. Files Not Inspected (exceed remote limits — honest boundary)

`battle_table_3d.gd` (1 MB), `downpour_root.gd` (401 KB), `mp_battle_table_3d.gd` (169 KB), `comic_cutscene_player.gd`, `deck_builder_panel.gd`, `campaign_story_data.gd`, `lore_codex_data.gd`, `campaign_expansion_data.gd`, all `.tscn` scenes, all binary assets. Every finding that depends on these remains UNVERIFIED and is routed to `LIALO_LOCAL_VERIFICATION_CHECKLIST.md`.

## 5. New Findings This Session

| ID | Pri | Status | Finding |
|---|---|---|---|
| F-MP1 | P2 | CONFIRMED (static) | Reconnect reclaim in `mp_network.gd::_rpc_register_player` accepts `uid_match OR name_match`. Display names are unauthenticated and client-controlled; a same-named peer can reclaim a disconnected human's seat mid-match (hand/score context). LAN/VPN scope lowers practical risk; hardening: require UID match, or gate name-fallback behind host confirmation. Does not violate `multiplayer-safety.md` §2 (it protects UID recovery), but the OR-fallback widens it. |
| F-MP2 | P1-risk | UNVERIFIED | `MpAuthority._validate_play` internal handling of out-of-range/duplicate `card_indices` is past the read limit; the removal loop (`s["hand"][cidx]`) trusts it entirely. If bounds are unchecked, a malformed RPC crashes the host. Must be read locally. |
| C-01 | P2 | CONFIRMED (structural) | **No `.github/` directory exists.** Zero CI automation: `verify_ci_headless.gd` and all 60+ verifiers run only by hand. Release v0.5.0 shipped without automated CI gating. |
| C-02 | P2 | CONFIRMED (structural) | `verify_ci_headless.gd` only compile-loads 18 core scripts; there is **no full-suite aggregate runner** in the repo. The heavy verifiers are discoverable only by convention. (Fixed in Session 5 CI work — see `tools/run_all_verifiers_headless.gd`.) |
| G-01 | P3 | CONFIRMED | `CLAUDE.md` documents branches `release/v0.5.0-visual-renaissance` / `art/v0.5.0-art-renaissance`; `AGENTS.md` + `git-collaboration.md` reference `integration/v050-friend-updates`. None of these exist on the remote (branch set: `main`, `future-update`, two backups, now the audit branch). Documentation drift after the v0.5.0 unification. |
| G-02 | P3 | CONFIRMED | Godot binary documented inconsistently: `CLAUDE.md` → `C:\Users\arnos\Godot\Godot.exe`; `GEMINI.md` → `Godot_v4.7.2-stable_win64_console.exe`. Local checklist must probe both. |
| G-03 | P3 | CONFIRMED (static) | `mp_config.gd`: `REQUIRE_NON_RELEASE_BUILD := false`, so test-MP ships in release exports; the header comment says to flip flags before public launch. Current v0.5.0 shipped with MP enabled — intentional per docs, but the comment/flag drift should be resolved at next release decision. |
| F-D1 | P3 | CONFIRMED (static) | `tutorial_director.gd::validate_attempt` matches spec ids (`deck_select_preset_or_class`, `deck_check_relic_or_seal`) that `get_current_step_spec` never returns — dead branches from an older lesson version. |
| F-T1 | P3 | CONFIRMED (static) | `mp_transport.gd::decode_invite_uri`: non-numeric port input clamps silently to 1024 instead of rejecting. |

## 6. Session 2 Candidate Re-Evaluations (with MP authority now read)

- **Infusion double-application**: still UNVERIFIED. Evidence gathered: `ScoringEngine.calculate_hand_score` fully *includes* infusions in score computation; `BattleRulesEngine.apply_infusion_play_effects` returns an aggregation dictionary but performs **no state mutation itself**. Double application is only possible if a caller both (a) scores via `calculate_hand_score` and (b) separately applies the returned aggregation as extra state. Caller lives in the unreadable monolith → routed to local checklist (exact grep plan included).
- **Global `randi()` ("objavy" wind suit)**: materially downgraded. `MpAuthority` owns all MP randomness on the host (`rng`, `rng.randomize()` in `setup_match`, deck shuffles, thief steals) and transmits results; the Phase-2 function runs on the SP battle path where no peer sync exists. Residual concern is only SP replay-determinism vs the "#30 seeded RNG" ethos → reclassified **P3 seeding-consistency note**, not a desync bug.
- **SURVIVE_ROUNDS config edge**: SUSPECTED P3 stands (no validation that `target_rounds <= max_rounds` in stage data; objective becomes unreachable). Local: add config assertion to an existing campaign verifier.

## 7. Review of Committed Fix 725b8e7 (per session mandate)

- `toon_style.gd::tex` — correct: only successful loads cached; `evict_*`/`trim_*`/`clear_era_textures` unaffected; failed paths are not logged-spammed (existing behavior unchanged: null return per call). No edge regression identified statically.
- `game_audio.gd::_load_wav` — correct: duplication precedes mutation; fallback path (duplicate returns null) preserves prior behavior; `get_stream` caching key (stem|loop) matches what the isolation test asserts.
- `tools/verify_texture_cache_recovery.gd` — SceneTree convention correct (timeout, `_check`, `quit(0/1)`). Weakness on record: "recovery when the file appears later" cannot be simulated without filesystem mutation mid-run; the test asserts absence-of-negative-cache (which is the enabler) rather than an actual after-fix successful reload. Acceptable statically; local session may extend it.
- `tools/verify_audio_wav_isolation.gd` — SceneTree convention correct. Weaknesses on record: fixtures are guessed paths (`sfx_card_slam.wav`, `sfx_ui_click.wav`); if neither exists the test soft-skips (`quit 0`) and proves nothing. Local session must substitute a real WAV path from `assets/audio/` (or ship a tiny fixture). Also `GameAudio.get_stream` is an instance method — the non-autoload fallback (`GameAudio.get_stream(...)`) would not execute as written and is dead weight; autoload path is the real one.

**None of the above is runtime-verified.** Execution remains outstanding.

## 8. Limitations

No runtime, no scenes, no monoliths, no full-score/encounter tails, code search unindexed for this repo, raw URLs unreachable from this environment.

## 9. Recommendations (no production rewrites from browser)

1. Local session runs the checklist end-to-end first (baseline before any further edits).
2. Add a full-suite headless aggregate runner and a GitHub Actions workflow for `verify_ci_headless.gd` on every push (C-01/C-02) — **implemented in Session 5 CI work** on the audit branch.
3. Harden reconnect reclaim per F-MP1 during the next approved MP change window.
4. Fix documentation drift G-01/G-02/G-03 when CLAUDE.md/GEMINI.md are next touched.

## 10. Session 9 Addendum (CI evidence and corrections; added 2026-12-09)

The sections above are the original Session 4 record. Later evidence changes their status as follows.

- **CI findings (C-01 / C-02 in this report; C-10 / C-11 in the findings register):** the workflow `.github/workflows/lialo-validation.yml` was added in Session 5 and its push-validation gates succeeded on run #10 (run ID `48385831774`, commit `7bf2f51`). The aggregate runner was added but has never executed. See `LIALO_CI_IMPLEMENTATION_REPORT.md` §3 for the full failure history.
- **§7, texture test weakness:** confirmed by run #10. The test passes 7 assertions, and its output reports that the fixture path is absent. A failed-then-successful reload of the same path remains unproven (finding C-12).
- **§7, WAV test weaknesses:** resolved in `e8fec1f` and `7bf2f51`. The fixture is the real `res://assets/audio/sfx_ui_click.wav`, a missing fixture now fails, and the test passed 14/14 in run #10.
- **§7, severity correction:** the static call `GameAudio.get_stream(...)` described above as "dead weight" was in fact a GDScript parse error, which failed the whole WAV test script at load (run #6, ID `48376291272`). The Session 4 static read understated it. A second defect, `AudioStreamWAV.is_valid()` (nonexistent), failed run #8 (ID `48384254648`) after 13 assertions.
- **§1, branch state:** `main` is no longer `0b67f89`. It is `85d39ed`, the merge of PR #2 (2026-12-09T16:31:32Z), which added the same four files as `725b8e7`. The workflow, aggregate runner, corrected WAV test and later reports are on the audit branch only (finding B-01).
- **Still unverified:** every runtime claim for F-01, C-02, F-MP1, F-MP2 and every suite outside the four CI-executed checks.
