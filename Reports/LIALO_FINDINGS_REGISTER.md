# LIALO — Consolidated Findings Register (Sessions 1–4, updated 2026-12-09)

> Statuses: CONFIRMED / SUSPECTED / UNVERIFIED / DISPROVEN / FIXED / DEFERRED.
> FIXED means code committed & read-back verified on the audit branch — **runtime
> verification is a separate column and is outstanding everywhere.**

| ID | Pri | Session | Area | Finding | Evidence | Status | Fix | Runtime |
|---|---|---|---|---|---|---|---|---|
| F-01 | P1 | S1→S4 | Input | Joypad button 3 bound to both `lialo_stage` and `lialo_sort`; keyboard defaults are distinct (E/R) and `KeyRemapModal` remaps keycodes only → collision is non-user-fixable | `project.godot`; `key_remap_modal.gd` full read | CONFIRMED (config alias); handler context-gating UNVERIFIED (monolith unreadable) | pending local evidence; candidate rebind `lialo_sort` → button 8 (R3) | UNVERIFIED |
| F-02 | P3 | S1→S2 | Streaming | `ResourceStreamer.on_battle_exited` hardcodes `theodoric` cache carve-out | `resource_streamer.gd`; `toon_style.gd` eviction semantics | CONFIRMED intentional-pending-profiling (hero is in every battle; keeps textures warm) | doc comment PROPOSED — DEFERRED, no source modification packaged | n/a |
| F-03 | P2 | S1 | Architecture | `battle_table_3d.gd` 1 MB / `downpour_root.gd` 401 KB god-objects | directory listing; AGENTS.md acknowledges | CONFIRMED (structural); no blind refactor by rule | none (correct) | n/a |
| F-04 | P3 | S1 | Hygiene | Missing `.gd.uid` on several scripts | directory listings | CONFIRMED cosmetic; editor regenerates | none | n/a |
| F-05 | P3 | S1 | SaveStore | `_atomic_replace` remove-then-rename crash window | `save_store.gd` full read | CONFIRMED minuscule-risk edge; atomic guarantee preserved | DEFERRED (don't touch) | n/a |
| FX-1 | P2 | S2→S3 | Texture cache | Failed loads cached as permanent null → unrecoverable this session | `toon_style.gd::tex` | FIXED | 725b8e7 + `verify_texture_cache_recovery.gd` | OUTSTANDING |
| FX-2 | P2 | S2→S3 | Audio | Shared `AudioStreamWAV` mutated in place (loop flags) unlike duplicated MP3 path | `game_audio.gd::_load_wav` | FIXED | 725b8e7 + `verify_audio_wav_isolation.gd` | OUTSTANDING |
| C-01 | P3 | S2 | Rules engine | Suspected parse-breaking dedent in `apply_infusion_play_effects` | identical blob SHA at v0.4.3 + clean re-fetch | **DISPROVEN** | — | n/a |
| C-02 | P1-risk | S2→S4 | Infusions | Possible double application: `calculate_hand_score` includes infusions AND `apply_infusion_play_effects` aggregates separately | scoring engines read; aggregation does no state mutation itself | UNVERIFIED (caller in monolith) — local grep plan in checklist | pending | UNVERIFIED |
| C-03 | P3 | S2→S4 | Determinism | `apply_phase2_turn_rule` "objavy" uses global `randi()` | battle rules read; MP authority uses host rng + replication | DOWNGRADED to P3 seeding-consistency note (no MP desync path; SP replay determinism only) | none | n/a |
| C-04 | P3 | S2 | Encounter cfg | `SURVIVE_ROUNDS` with `target_rounds > max_rounds` in stage data = unwinnable, no config validation | `encounter_integrity_resolver.gd` | SUSPECTED | local: add config assertion | UNVERIFIED |
| C-05 | — | S2 | Scoring | `MIRROR_MONARCH` bankai grants +18 flat even with 0 court cards (`maxi(1, court_cnt)`) | `scoring_engine.gd` | DESIGN QUESTION (not a defect) | none | n/a |
| C-06 | — | S2 | Presentation | dict mutation during `tick_characters` iteration if callback unregisters | `combat_presentation_director.gd` | UNVERIFIED speculative watch item | none | UNVERIFIED |
| F-MP1 | P2 | S4 | MP reconnect | Seat reclaim accepts name-match OR uid-match; names unauthenticated | `mp_network.gd::_rpc_register_player` | CONFIRMED (static), low practical risk (LAN/VPN), hardening recommended | pending approved MP window | UNVERIFIED |
| F-MP2 | P1-risk | S4 | MP validation | `_validate_play` internal handling of out-of-range/duplicate card indices unreadable remotely | `mp_authority.gd` visible code trusts it | UNVERIFIED → local read (top of checklist) | pending | UNVERIFIED |
| C-10 | P2 | S4 | CI | No `.github/` CI; all verification manual | root listing | CONFIRMED (structural) | Session 5 adds `lialo-validation.yml` (audit branch) | workflow run OUTSTANDING |
| C-11 | P2 | S4 | Test infra | No full-suite aggregate runner; only 18-script compile smoke | `verify_ci_headless.gd` full read | CONFIRMED (structural) | Session 5 adds `run_all_verifiers_headless.gd` | OUTSTANDING |
| G-01 | P3 | S4 | Docs | Stale branch names in CLAUDE.md / AGENTS.md / git rules | remote branch list vs docs | CONFIRMED documentation drift | next docs touch | n/a |
| G-02 | P3 | S4 | Docs | Godot binary path differs between CLAUDE.md and GEMINI.md | both files read | CONFIRMED | checklist probes both | n/a |
| G-03 | P3 | S4 | MP gate | `REQUIRE_NON_RELEASE_BUILD := false` contradicts "hide in release templates" comment | `mp_config.gd` | CONFIRMED (static) — resolve at next release decision | none | n/a |
| F-D1 | P3 | S4 | Tutorial | Dead spec ids in `validate_attempt` | `tutorial_director.gd` | CONFIRMED (static), harmless | P3 cleanup later | n/a |
| F-T1 | P3 | S4 | Transport | Non-numeric invite port silently clamps to 1024 | `mp_transport.gd::decode_invite_uri` | CONFIRMED (static), robustness nit | P3 | n/a |

## Positive Verifications (code reviewed and found sound)

`save_store.gd` (atomic writes/backup recovery/migration), `game_events.gd`, `lialo_i18n.gd` (CLDR plurals correct), `battle_rules_engine.gd` (all sections), `encounter_integrity_resolver.gd`, all three `scripts/presentation/*` (ownership, epoch guards, claims), `key_remap_modal.gd`, `mp_transport.gd`, `mp_config.gd` (remote input sanitization), MP lobby RPC boundary up to the documented truncation points.
