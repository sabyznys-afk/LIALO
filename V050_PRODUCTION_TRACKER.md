# LIALO v0.5.0 Visual Renaissance — Production Status Tracker

**Active Branch:** `release/v0.5.0-visual-renaissance`  
**Integration Baseline:** Phase 5 finalized on `integration/v050-friend-updates` at `3204a25`  
**Evidence reconciled through:** `LIALO_PHASE5_TASK3_CHARACTER_STATE_REPORT.md` (2026-12-07, 21:14 CET)  
**Allowed Statuses:** `NOT STARTED` | `IN PROGRESS` | `BLOCKED` | `READY FOR REVIEW` | `VERIFIED` | `DEFERRED`

---

## 1. Phase Milestone Dashboard

| Phase | Milestone / Gate | Status | Owner | Dependencies | Primary Artifacts / Evidence | Next Action |
| :--- | :--- | :---: | :---: | :--- | :--- | :--- |
| **Phase 0** | Complete Production Audit & Autonomous Plan | **VERIFIED** | Agent | Phase 5 integration baseline (`3204a25`) | [`tools/v050_asset_audit.py`](tools/v050_asset_audit.py), [`V050_ASSET_REGISTER.md`](V050_ASSET_REGISTER.md), [`V050_MASTER_PRODUCTION_PLAN.md`](V050_MASTER_PRODUCTION_PLAN.md) | Proceed to Phase 1 Vertical Slice |
| **Phase 1** | Visual Gold Standard Vertical Slice (12 Assets) | **NOT STARTED** | Agent + User Review | Phase 0 | `V050_VISUAL_GOLD_STANDARD.md` (to create) | Produce/calibrate 12 reference assets & inspect in sheet + OpenGL |
| **Phase 2** | Character Renaissance (29 `2.5D` Rigs) | **NOT STARTED** | Agent | Phase 1 | `assets/characters/25d_multi/`, `25d/` | Rebuild 8 `exp_*` rigs, fix 6 P1 rigs, prune legacy `*_glow.png` |
| **Phase 3** | Environment & World Renaissance (5 Eras + Act VI) | **NOT STARTED** | Agent | Phase 1 | `assets/maps/`, `lobby/`, `ui/`, `scripts/battle/era_environment_director.gd` | Archive neon `menu_bg`/`title_downpour`, balance `region_antika` & era lighting |
| **Phase 4** | Card, Relic & UI Renaissance | **NOT STARTED** | Agent | Phase 1 | `assets/cards/`, `relics/`, `shop/`, `scripts/ui/lialo_theme.gd` | Fix `SPEC_*` cards + suit `H/K` variety + repaint 27 Clay relics/shop icons |
| **Phase 5** | Animation, Idle Personality & Card Combat Feel (`alpha` gate) | **READY FOR REVIEW** | Agent + User Playtest | Phases 2, 4 *(art lock still `NOT STARTED`; motion runs on existing 29 rigs & 53 cards)* | [`scripts/presentation/combat_presentation_director.gd`](scripts/presentation/combat_presentation_director.gd), [`scripts/battle/character_motion_profiles.gd`](scripts/battle/character_motion_profiles.gd), [`scripts/battle/character_rig_3d.gd`](scripts/battle/character_rig_3d.gd), [`scripts/ui/ui_motion.gd`](scripts/ui/ui_motion.gd), [`scripts/mp/mp_anim_fx.gd`](scripts/mp/mp_anim_fx.gd), [`scripts/mp/mp_battle_table_3d.gd`](scripts/mp/mp_battle_table_3d.gd), [`scripts/cinematic_director.gd`](scripts/cinematic_director.gd), [`tools/verify_v050_phase5_motion.gd`](tools/verify_v050_phase5_motion.gd), [`tools/verify_v050_presentation_integration.gd`](tools/verify_v050_presentation_integration.gd), [`V050_PHASE5_TASK1_IMPLEMENTATION_REPORT.md`](V050_PHASE5_TASK1_IMPLEMENTATION_REPORT.md), [`V050_PHASE5_TASK2_IMPLEMENTATION_REPORT.md`](V050_PHASE5_TASK2_IMPLEMENTATION_REPORT.md), [`scripts/presentation/character_presenter.gd`](scripts/presentation/character_presenter.gd), [`scripts/presentation/character_presentation_state.gd`](scripts/presentation/character_presentation_state.gd), [`tools/verify_v050_character_state.gd`](tools/verify_v050_character_state.gd), [`LIALO_PHASE5_TASK3_CHARACTER_STATE_REPORT.md`](LIALO_PHASE5_TASK3_CHARACTER_STATE_REPORT.md) | Tasks 1–3 implemented and `READY FOR REVIEW`; Tasks 4 and 5 are `NOT STARTED`. Remaining gates: human playtest, rival framing and pose-readability review (Task 3, §7.1), and release verification |
| **Phase 6** | VFX, Shaders & Story Comic Polish | **NOT STARTED** | Agent | Phases 3, 4 | `assets/vfx/`, `assets/story/`, `shaders/` | Uniform comic panel ratios/gutters + woodcut ink/ember shaders |
| **Phase 7** | Audio, Music & Soundscapes (4 Missing Tracks, `beta` gate) | **NOT STARTED** | Agent | Phase 0 (`SOUNDTRACK_AUDIT.md`) | `assets/audio/`, `scripts/core/game_audio.gd` | Produce `bgm_peddler_shop`, `bgm_comic_lore`, `bgm_victory_chalice`, `bgm_act_vi_scribe` |
| **Phase 8** | Full Automated Regression, GPU QA & Human Playtest | **NOT STARTED** | Agent + User | Phases 5, 6, 7 | `tools/verify_*.gd`, OpenGL `768p/1080p/UW` screenshots | Run all regression suites, ENet loopback, foreground user playtest |
| **Phase 9** | Performance, Memory Optimization & Windows Export | **NOT STARTED** | Agent | Phase 8 | `build/windows/v0.5.0/LIALO.exe`, `export_presets.cfg` | Archive confirmed orphans, optimize RAM, 10s OpenGL smoke launch |
| **Phase 10** | Release Candidate, Changelog & Final Report | **NOT STARTED** | Agent | Phase 9 | `V050_IMPLEMENTATION_REPORT.md`, `CHANGELOG.md` | Final audit checks, `validate_ai_studio.py`, push release tag |

---

## 2. Phase 5 Task Status & Review Gates

| Task | Scope | Status | Evidence and remaining gate |
| :--- | :--- | :---: | :--- |
| **Task 1** | Reduced Motion parity across multiplayer VFX, table choreography, and cutscenes | **READY FOR REVIEW** | The latest `verify_v050_phase5_motion.gd` result is 164 passed, 0 failed. Human playtesting remains open. |
| **Task 2** | Semantic presentation events and `CombatPresentationDirector` integration | **READY FOR REVIEW** | `verify_v050_presentation_integration.gd`: 39 passed, 0 failed; the motion suite: 164 passed, 0 failed. Multi-machine WAN/Steamworks transport and human playtesting were not verified. |
| **Task 3** | Character state ownership and SP/MP presentation integration | **READY FOR REVIEW** | `verify_v050_character_state.gd`: 147 passed, 0 failed; GPU captures were visually inspected. The report records 7 `verify_master_overhaul` failures as pre-existing and reproduced at `1053a79`; the other `tools/verify_*.gd` suites were not run. Real-time timing, feel, and human playtesting remain unverified. |
| **Tasks 4–5** | Remaining Phase 5 work | **NOT STARTED** | Start after review of Tasks 1–3. |

Phase 5 remains **READY FOR REVIEW**, not **VERIFIED**. Before verification, complete the human playtest and review the visual observations in the Task 3 report, including rival framing and pose readability. Complete release verification after those review gates.

---
## 3. Workstream Asset Breakdown (Target Counts from Phase 0 Audit)

| Workstream | Total Items Audited | Keep As-Is | Polish / Fix | Full Repaint / New | Archive / Prune | Status |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| **2.5D Characters (`25d_multi`)** | 29 rigs (`116` PNGs) | 15 | 6 (`amenhotep`, `hypatia`, `karel`, `caesar`, `cassius`, `bartholomew`) | 8 (`exp_*` desk-cutout NPCs) | 23 (`25d/*_glow.png`) | **NOT STARTED** |
| **Power Cards (`SPEC_*`)** | 21 PNGs | 0 | 21 (`ERA_*` numeral `"X"`, `ORACLE` patch, `RA`/`GOLEM` frame, pips) | 0–2 (if `RA`/`GOLEM` vignette needs full regen) | 0 | **NOT STARTED** |
| **Suit Cards (`32`)** | 32 PNGs | 24 (`7..10, D, E`) | 0 | 8 (`H`/`K` differentiated poses × 4 suits) | 0 | **NOT STARTED** |
| **Relics & Shop Icons** | 49 PNGs (`39` relics + `10` shop) | ~22 engraved + 3 shop (`phial`,`scroll`,`urn`) | 0 | ~24–27 low-poly 3D Blender clay icons -> woodcut ink | 0 | **NOT STARTED** |
| **Maps & Backdrops** | 13 map + 15 lobby + 3 UI | `lobby_tavern_handdrawn`, `intro_krivan_handdrawn`, `mp_arena_bg`, 4 maps | `region_antika`, `title_lialo`, `map_frame` | 0–1 (Act VI backdrop tune) | 8 (`menu_bg`, `menu_bg_stredovek`, `title_downpour`, `era_icons`, `empty_*`) | **NOT STARTED** |
| **Story Comics** | 342 PNGs (`27` folders) | ~334 (`1024×1280` core) | 8 (`896×1200`/`768×1024` crop/aspect check) | 0 (unless Chapter inspection flags defects in Phase 6) | `sheets/` review | **NOT STARTED** |
| **Audio & BGM** | 145 files (`+4` missing) | 13 existing BGM/AMB + core SFX | Peak/LUFS normalize if needed | 4 missing `v0.5.0` BGM tracks | Dedupe 36 SHA-256 SFX groups safely in Phase 7 | **NOT STARTED** |
| **Pre-Phase 5 Friend Updates (Reference)** | 6 items (`FR-001`..`006`) | `FR-001`–`FR-003` verified | — | — | `FR-004`–`FR-006` remain `DEFERRED` post-`v0.5.0` | **DEFERRED** (`FR-004`–`006`) |

## 4. Mr. Mak Workspace Support Status

These reports describe the production tools and project context that support LIALO development.

- **Native project context:** `D:\downpour-godot` is reported as ready in Mr. Mak Chats, with 26 Skills and 9 Rules discovered. The runtime smoke test confirmed an `agy` process using the LIALO folder; it did not yet have a bound native session ID.
- **Studio coverage:** The completeness audit reports 1,832 indexed files and 1,990 explicitly classified exclusions, accounting for all 3,822 repository files with none unaccounted for. It also reports 21 of 21 sidebar categories verified.
- **Studio upgrade:** The upgrade report records 9 of 9 Project Hub tabs and its UI checks passing, with the production dashboard syncing read-only from this tracker and related production documents.
- **Tooling limitations:** The installed desktop binary was not rebuilt in that upgrade; compilation and live testing of the native Windows folder picker were not verified because Rust tools were unavailable; and a live two-account OAuth keyring switch remains unverified.

These tooling results do not change the game-production phase statuses above.



