# LIALO — Consolidated Findings Register (Sessions 1–4 + CI Sessions 5–9, updated 2026-12-09)

> Statuses: CONFIRMED / SUSPECTED / UNVERIFIED / DISPROVEN / FIXED / DEFERRED.
> FIXED means code committed & read-back verified on the audit branch. The **Runtime**
> column is a separate axis: it is updated only where a headless CI run (run #10, ID
> `48385831774`, commit `7bf2f51`) actually executed a relevant test. A passing test is
> not treated as closing a finding unless it covers the finding.
>
> ID note: the Session 4 report calls the missing-CI and missing-aggregate-runner findings
> C-01/C-02; in this register they are **C-10/C-11** (C-01/C-02 here are rules-engine items).

| ID | Pri | Session | Area | Finding | Evidence | Status | Fix | Runtime |
|---|---|---|---|---|---|---|---|---|
| F-01 | P1 | S1→S4 | Input | Joypad button 3 bound to both `lialo_stage` and `lialo_sort`; keyboard defaults are distinct (E/R) and `KeyRemapModal` remaps keycodes only → collision is non-user-fixable | `project.godot`; `key_remap_modal.gd` full read | CONFIRMED (config alias); handler context-gating UNVERIFIED (monolith unreadable) | pending local evidence; candidate rebind `lialo_sort` → button 8 (R3) | UNVERIFIED (not covered by CI) |
| F-02 | P3 | S1→S2 | Streaming | `ResourceStreamer.on_battle_exited` hardcodes `theodoric` cache carve-out | `resource_streamer.gd`; `toon_style.gd` eviction semantics | CONFIRMED intentional-pending-profiling (hero is in every battle; keeps textures warm) | doc comment PROPOSED — DEFERRED, no source modification packaged | n/a |
| F-03 | P2 | S1 | Architecture | `battle_table_3d.gd` 1 MB / `downpour_root.gd` 401 KB god-objects | directory listing; AGENTS.md acknowledges | CONFIRMED (structural); no blind refactor by rule | none (correct) | n/a |
| F-04 | P3 | S1 | Hygiene | Missing `.gd.uid` on several scripts | directory listings | CONFIRMED cosmetic; editor regenerates | none | n/a |
| F-05 | P3 | S1 | SaveStore | `_atomic_replace` remove-then-rename crash window | `save_store.gd` full read | CONFIRMED minuscule-risk edge; atomic guarantee preserved | DEFERRED (don't touch) | n/a |
| FX-1 | P2 | S2→S3 | Texture cache | Failed loads cached as permanent null → unrecoverable this session | `toon_style.gd::tex` | FIXED | 725b8e7 + `verify_texture_cache_recovery.gd` | CI headless: 7/7 assertions PASS (run #10). Failed-load-then-reload recovery is NOT proven by the test (see C-12); in-game behavior unverified. |
| FX-2 | P2 | S2→S3 | Audio | Shared `AudioStreamWAV` mutated in place (loop flags) unlike duplicated MP3 path | `game_audio.gd::_load_wav` | FIXED | 725b8e7 + `verify_audio_wav_isolation.gd` (test corrected in e8fec1f, 7bf2f51) | CI headless: 14 passed, 0 failed (run #10), real fixture `sfx_ui_click.wav`, no skip. Audible/in-game behavior unverified. |
| C-01 | P3 | S2 | Rules engine | Suspected parse-breaking dedent in `apply_infusion_play_effects` | identical blob SHA at v0.4.3 + clean re-fetch | **DISPROVEN** | — | n/a |
| C-02 | P1-risk | S2→S4 | Infusions | Possible double application: `calculate_hand_score` includes infusions AND `apply_infusion_play_effects` aggregates separately | scoring engines read; aggregation does no state mutation itself | UNVERIFIED (caller in monolith) — local grep plan in checklist | pending | UNVERIFIED (not covered by CI) |
| C-03 | P3 | S2→S4 | Determinism | `apply_phase2_turn_rule` "objavy" uses global `randi()` | battle rules read; MP authority uses host rng + replication | DOWNGRADED to P3 seeding-consistency note (no MP desync path; SP replay determinism only) | none | n/a |
| C-04 | P3 | S2 | Encounter cfg | `SURVIVE_ROUNDS` with `target_rounds > max_rounds` in stage data = unwinnable, no config validation | `encounter_integrity_resolver.gd` | SUSPECTED | local: add config assertion | UNVERIFIED |
| C-05 | — | S2 | Scoring | `MIRROR_MONARCH` bankai grants +18 flat even with 0 court cards (`maxi(1, court_cnt)`) | `scoring_engine.gd` | DESIGN QUESTION (not a defect) | none | n/a |
| C-06 | — | S2 | Presentation | dict mutation during `tick_characters` iteration if callback unregisters | `combat_presentation_director.gd` | UNVERIFIED speculative watch item | none | UNVERIFIED |
| F-MP1 | P2 | S4 | MP reconnect | Seat reclaim accepts name-match OR uid-match; names unauthenticated | `mp_network.gd::_rpc_register_player` | CONFIRMED (static), low practical risk (LAN/VPN), hardening recommended | pending approved MP window | UNVERIFIED (not covered by CI) |
| F-MP2 | P1-risk | S4 | MP validation | `_validate_play` internal handling of out-of-range/duplicate card indices unreadable remotely | `mp_authority.gd` visible code trusts it | UNVERIFIED → local read (top of checklist) | pending | UNVERIFIED (not covered by CI) |
| C-10 | P2 | S4 | CI | No `.github/` CI; all verification manual | root listing | FIXED on the audit branch (workflow added); push-validation gates verified by run #10 — scope-limited, workflow not on `main` | Session 5 `lialo-validation.yml` + CI fixes 4be848c, 31a1acb, f434f30 | run #10 SUCCESS (ID `48385831774`); extended job never run |
| C-11 | P2 | S4 | Test infra | No full-suite aggregate runner; only 18-script compile smoke | `verify_ci_headless.gd` full read | PARTIALLY ADDRESSED: runner added in Session 5 but **never executed** (extended job skipped); compile smoke now runs in CI | Session 5 `run_all_verifiers_headless.gd` | OUTSTANDING (aggregate); compile smoke PASS in run #10 |
| C-12 | P3 | S9 | Test coverage | Texture regression passes 7 assertions but does not prove failed-load-then-successful-reload of the same path (output: `test fixture path is absent`) | run #10 output; `verify_texture_cache_recovery.gd`; Session 4 report §7 | CONFIRMED (coverage limitation) | pending: deterministic fixture that appears mid-run, as a separate focused change | n/a |
| C-13 | P3 | S9 | Test hygiene | WAV test comment says `--script` runs do not instantiate autoloads; run #10 log shows `GameAudio` was reached via the autoload, so the local-instance fallback was not exercised in CI | run #10 WAV log; `verify_audio_wav_isolation.gd` | CONFIRMED (comment inaccuracy, harmless) | comment fix deferred to a later test-touching change | n/a |
| G-04 | P3 | S9 | Docs/labels | Run numbering is inconsistent in history: `7bf2f51` message calls run `48384254648` "run #7" (owner inspection: #8); workflow header comment numbers runs imprecisely | commit messages; workflow header | CONFIRMED; run IDs are authoritative; history not rewritten | next workflow-touching change | n/a |
| B-01 | P2 | S9 | Branch state | `main` is `85d39ed`, the merge of PR #2 (2026-12-09T16:31:32Z), which added the same four files as `725b8e7`. Session 4 recorded `main` as `0b67f89`. The CI workflow, aggregate runner, corrected WAV test and reports are on the audit branch only. | GitHub commit `85d39ed`; branch list | CONFIRMED | decide merge of the audit branch via PR; whether `main`'s test copies equal the pre-fix `725b8e7` versions has not been byte-compared | CI has not run on `main` |
| G-01 | P3 | S4 | Docs | Stale branch names in CLAUDE.md / AGENTS.md / git rules | remote branch list vs docs | CONFIRMED documentation drift | next docs touch | n/a |
| G-02 | P3 | S4 | Docs | Godot binary path differs between CLAUDE.md and GEMINI.md | both files read | CONFIRMED | checklist probes both | n/a |
| G-03 | P3 | S4 | MP gate | `REQUIRE_NON_RELEASE_BUILD := false` contradicts "hide in release templates" comment | `mp_config.gd` | CONFIRMED (static) — resolve at next release decision | none | n/a |
| F-D1 | P3 | S4 | Tutorial | Dead spec ids in `validate_attempt` | `tutorial_director.gd` | CONFIRMED (static), harmless | P3 cleanup later | n/a |
| F-T1 | P3 | S4 | Transport | Non-numeric invite port silently clamps to 1024 | `mp_transport.gd::decode_invite_uri` | CONFIRMED (static), robustness nit | P3 | n/a |

## Positive Verifications (code reviewed and found sound)

`save_store.gd` (atomic writes/backup recovery/migration), `game_events.gd`, `lialo_i18n.gd` (CLDR plurals correct), `battle_rules_engine.gd` (all sections), `encounter_integrity_resolver.gd`, all three `scripts/presentation/*` (ownership, epoch guards, claims), `key_remap_modal.gd`, `mp_transport.gd`, `mp_config.gd` (remote input sanitization), MP lobby RPC boundary up to the documented truncation points.

## Headless CI Results (run #10, `7bf2f51`)

Executed and passing: `tools/verify_i18n.py --require-all-10` (10 locales); `verify_ci_headless.gd` (18 core scripts compile); `verify_texture_cache_recovery.gd` (7 assertions, limited coverage, C-12); `verify_audio_wav_isolation.gd` (14/14). These do not close any P1/P1-risk finding. Open and visible: F-01, C-02, F-MP2 (P1/P1-risk), F-MP1, and every item marked UNVERIFIED.
