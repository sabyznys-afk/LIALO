# LIALO v0.5.0 Visual Renaissance — Production Status Tracker

**Active Branch:** `main` (`v0.5.0` unified release)  
**Integration Baseline:** Phase 5 finalized on `integration/v050-friend-updates` at `3204a25`  
**Evidence reconciled through:** `V050_PHASE5_TASK4_TASK5_IMPLEMENTATION_REPORT.md` & `LIALO_ART_RENAISSANCE_FINAL_REPORT.md` (2026-12-08)  
**Allowed Statuses:** `NOT STARTED` | `IN PROGRESS` | `BLOCKED` | `READY FOR REVIEW` | `VERIFIED` | `DEFERRED`

---

## 1. Phase Milestone Dashboard

| Phase | Milestone / Gate | Status | Owner | Dependencies | Primary Artifacts / Evidence | Next Action |
| :--- | :--- | :---: | :---: | :--- | :--- | :--- |
| **Phase 0** | Complete Production Audit & Autonomous Plan | **VERIFIED** | Agent | Phase 5 integration baseline (`3204a25`) | [`tools/v050_asset_audit.py`](tools/v050_asset_audit.py), [`V050_ASSET_REGISTER.md`](V050_ASSET_REGISTER.md), [`V050_MASTER_PRODUCTION_PLAN.md`](V050_MASTER_PRODUCTION_PLAN.md) | Proceed to Phase 1 Vertical Slice |
| **Phase 1** | Visual Gold Standard Vertical Slice (12 Assets) | **NOT STARTED** | Agent + User Review | Phase 0 | `V050_VISUAL_GOLD_STANDARD.md` (to create) | Produce/calibrate 12 reference assets & inspect in sheet + OpenGL |
| **Phase 2** | Character Renaissance (29 `2.5D` Rigs) | **IN PROGRESS** | Agent | Phase 1 | `assets/characters/25d_multi/`, [`LIALO_CHARACTER_ART_AUDIT.md`](LIALO_CHARACTER_ART_AUDIT.md), [`tools/v050_character_harmonize.py`](tools/v050_character_harmonize.py) | Art Renaissance: 8 `exp_*` harmonized + Caesar/Cassius rings fixed (`READY FOR REVIEW`). Open: waist-down `exp_*` repaint without desk props, prune legacy `25d/` |
| **Phase 3** | Environment & World Renaissance (5 Eras + Act VI) | **IN PROGRESS** | Agent | Phase 1 | `assets/maps/`, `lobby/`, `ui/`, `scripts/battle/era_environment_director.gd` | Neon `menu_bg`/`menu_bg_stredovek`/`title_downpour` archived to `assets/_archive/` (Art Renaissance). Open: balance `region_antika` & era lighting |
| **Phase 4** | Card, Relic & UI Renaissance | **NOT STARTED** | Agent | Phase 1 | `assets/cards/`, `relics/`, `shop/`, `scripts/ui/lialo_theme.gd` | Fix `SPEC_*` cards + suit `H/K` variety + repaint 27 Clay relics/shop icons |
| **Phase 5** | Animation, Idle Personality & Card Combat Feel (`alpha` gate) | **READY FOR REVIEW** | Agent + User Playtest | Phases 2, 4 *(art lock still `NOT STARTED`; motion runs on existing 29 rigs & 53 cards)* | [`scripts/presentation/combat_presentation_director.gd`](scripts/presentation/combat_presentation_director.gd), [`scripts/battle/character_motion_profiles.gd`](scripts/battle/character_motion_profiles.gd), [`scripts/battle/character_rig_3d.gd`](scripts/battle/character_rig_3d.gd), [`scripts/ui/ui_motion.gd`](scripts/ui/ui_motion.gd), [`scripts/mp/mp_anim_fx.gd`](scripts/mp/mp_anim_fx.gd), [`scripts/mp/mp_battle_table_3d.gd`](scripts/mp/mp_battle_table_3d.gd), [`scripts/cinematic_director.gd`](scripts/cinematic_director.gd), [`tools/verify_v050_phase5_motion.gd`](tools/verify_v050_phase5_motion.gd), [`tools/verify_v050_presentation_integration.gd`](tools/verify_v050_presentation_integration.gd), [`V050_PHASE5_TASK1_IMPLEMENTATION_REPORT.md`](V050_PHASE5_TASK1_IMPLEMENTATION_REPORT.md), [`V050_PHASE5_TASK2_IMPLEMENTATION_REPORT.md`](V050_PHASE5_TASK2_IMPLEMENTATION_REPORT.md), [`scripts/presentation/character_presenter.gd`](scripts/presentation/character_presenter.gd), [`scripts/presentation/character_presentation_state.gd`](scripts/presentation/character_presentation_state.gd), [`tools/verify_v050_character_state.gd`](tools/verify_v050_character_state.gd), [`LIALO_PHASE5_TASK3_CHARACTER_STATE_REPORT.md`](LIALO_PHASE5_TASK3_CHARACTER_STATE_REPORT.md), [`V050_PHASE5_TASK4_TASK5_IMPLEMENTATION_REPORT.md`](V050_PHASE5_TASK4_TASK5_IMPLEMENTATION_REPORT.md) | Tasks 0–5 implemented (`READY FOR REVIEW`, unified headless + 768p/1080p/3440p OpenGL QA); Open: foreground human playtest |
| **Phase 6** | VFX, Shaders & Story Comic Polish | **IN PROGRESS** | Agent | Phases 3, 4 | `assets/vfx/`, `assets/story/`, [`scripts/ui/comic_cutscene_player.gd`](scripts/ui/comic_cutscene_player.gd), [`shaders/comic_panel_grade.gdshader`](shaders/comic_panel_grade.gdshader), [`LIALO_COMIC_VISUAL_OVERHAUL_REPORT.md`](LIALO_COMIC_VISUAL_OVERHAUL_REPORT.md) | Comic presentation overhaul `READY FOR REVIEW` (Art Renaissance). Open: `L2_fx` replacement, dark night panels, ember/ink VFX calibration |
| **Art Renaissance** | Cross-phase art direction, character & comic overhaul | **READY FOR REVIEW** | Agent + User Review | Phase 5 Tasks 1–3 | [`LIALO_ART_DIRECTION_MASTER.md`](LIALO_ART_DIRECTION_MASTER.md), [`LIALO_ART_RENAISSANCE_FINAL_REPORT.md`](LIALO_ART_RENAISSANCE_FINAL_REPORT.md), [`tools/capture_v050_art_renaissance.gd`](tools/capture_v050_art_renaissance.gd), [`docs/art_renaissance/`](docs/art_renaissance/) | Merged into `v0.5.0`; human review of comics + expansion rigs pending |
| **Phase 7** | Audio, Music & Soundscapes (4 Missing Tracks, `beta` gate) | **NOT STARTED** | Agent | Phase 0 (`SOUNDTRACK_AUDIT.md`) | `assets/audio/`, `scripts/core/game_audio.gd` | Produce `bgm_peddler_shop`, `bgm_comic_lore`, `bgm_victory_chalice`, `bgm_act_vi_scribe` |
| **Phase 8** | Full Automated Regression, GPU QA & Human Playtest | **NOT STARTED** | Agent + User | Phases 5, 6, 7 | `tools/verify_*.gd`, OpenGL `768p/1080p/UW` screenshots | Run all regression suites, ENet loopback, foreground user playtest |
| **Phase 9** | Performance, Memory Optimization & Windows Export | **NOT STARTED** | Agent | Phase 8 | `build/windows/v0.5.0/LIALO.exe`, `export_presets.cfg` | Archive confirmed orphans, optimize RAM, 10s OpenGL smoke launch |
| **Phase 10** | Release Candidate, Changelog & Final Report | **NOT STARTED** | Agent | Phase 9 | `V050_IMPLEMENTATION_REPORT.md`, `CHANGELOG.md` | Final audit checks, `validate_ai_studio.py`, push release tag |

---

## 2. Phase 5 Task Status & Review Gates

| Task | Scope | Status | Evidence and remaining gate |
| :--- | :--- | :---: | :--- |
| **Task 0** | Remove Phase 5 numbering ambiguity across roadmaps | **READY FOR REVIEW** | Disambiguated Historical Pre-Phase 5 (`integration/v050-friend-updates`) from Official Phase 5 in `TO-DO-LIST.md`, `V050_MASTER_PRODUCTION_PLAN.md`, `V050_PRODUCTION_TRACKER.md`, and `PROJECT_CONTEXT.md`. |
| **Task 1** | Reduced Motion parity across multiplayer VFX, table choreography, and cutscenes | **READY FOR REVIEW** | Verified in `verify_v050_phase5_motion.gd` (`175 passed, 0 failed`). Human playtesting remains open. |
| **Task 2** | Semantic presentation events and `CombatPresentationDirector` integration | **READY FOR REVIEW** | `verify_v050_presentation_integration.gd`: `46 passed, 0 failed`; `verify_v050_phase5_motion.gd`: `175 passed, 0 failed`. Multi-machine WAN/Steamworks transport and human playtesting were not verified. |
| **Task 3** | Character state ownership and SP/MP presentation integration | **READY FOR REVIEW** | `verify_v050_character_state.gd`: `147 passed, 0 failed`; GPU captures visually inspected. Real-time feel and human playtesting remain open. |
| **Tasks 4–5** | Shared semantic card timing, tween deduplication, and unobstructed temporal OpenGL QA | **READY FOR REVIEW** | `175/175` motion, `46/46` presentation integration, `147/147` character state, 14 unobstructed OpenGL 3.3 captures (`1366×768`, `1920×1080`, `3440×1440`) inspected. Foreground human playtest pending. |

Phase 5 remains **READY FOR REVIEW**, not **VERIFIED**, until human foreground playtest is completed.

---

## 3. Workstream Asset Breakdown (Target Counts from Phase 0 Audit)

| Workstream | Total Items Audited | Keep As-Is | Polish / Fix | Full Repaint / New | Archive / Prune | Status |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| **2.5D Characters (`25d_multi`)** | 29 rigs (`116` PNGs) | 15 | 6 (`amenhotep`, `hypatia`, `karel`, `caesar`, `cassius`, `bartholomew`) | 8 (`exp_*` desk-cutout NPCs) | 23 (`25d/*_glow.png`) | **IN PROGRESS** |
| **Power Cards (`SPEC_*`)** | 21 PNGs | 0 | 21 (`ERA_*` numeral `"X"`, `ORACLE` patch, `RA`/`GOLEM` frame, pips) | 0–2 (if `RA`/`GOLEM` vignette needs full regen) | 0 | **NOT STARTED** |
| **Suit Cards (`32`)** | 32 PNGs | 24 (`7..10, D, E`) | 0 | 8 (`H`/`K` differentiated poses × 4 suits) | 0 | **NOT STARTED** |
| **Relics & Shop Icons** | 49 PNGs (`39` relics + `10` shop) | ~22 engraved + 3 shop (`phial`,`scroll`,`urn`) | 0 | ~24–27 low-poly 3D Blender clay icons -> woodcut ink | 0 | **NOT STARTED** |
| **Maps & Backdrops** | 13 map + 15 lobby + 3 UI | `lobby_tavern_handdrawn`, `intro_krivan_handdrawn`, `mp_arena_bg`, 4 maps | `region_antika`, `title_lialo`, `map_frame` | 0–1 (Act VI backdrop tune) | 8 (`menu_bg`, `menu_bg_stredovek`, `title_downpour`, `era_icons`, `empty_*`) | **IN PROGRESS** |
| **Story Comics** | 342 PNGs (`27` folders) | ~334 (`1024×1280` core) | 8 (`896×1200`/`768×1024` crop/aspect check) | 0 (unless Chapter inspection flags defects in Phase 6) | `sheets/` review | **IN PROGRESS** |
| **Audio & BGM** | 145 files (`+4` missing) | 13 existing BGM/AMB + core SFX | Peak/LUFS normalize if needed | 4 missing `v0.5.0` BGM tracks | Dedupe 36 SHA-256 SFX groups safely in Phase 7 | **NOT STARTED** |
| **Historical Pre-Phase 5 (Legacy Phase 5a/5b, CLOSED)** | 6 items (`FR-001`..`006`) + Tutorial Polish | `FR-001`..`FR-003` (`VERIFIED` on `integration/v050-friend-updates`) | — | — | `FR-004`–`FR-006` remain `DEFERRED` post-`v0.5.0` | **DEFERRED** (`FR-004`–`006`) |

---

## 4. Mr. Mak Workspace Support Status

These reports describe the production tools and project context that support LIALO development.

- **Native project context:** `D:\downpour-godot` is reported as ready in Mr. Mak Chats, with 26 Skills and 9 Rules discovered. The runtime smoke test confirmed an `agy` process using the LIALO folder; it did not yet have a bound native session ID.
- **Studio coverage:** The completeness audit reports 1,832 indexed files and 1,990 explicitly classified exclusions, accounting for all 3,822 repository files with none unaccounted for. It also reports 21 of 21 sidebar categories verified.
- **Studio upgrade:** The upgrade report records 9 of 9 Project Hub tabs and its UI checks passing, with the production dashboard syncing read-only from this tracker and related production documents.
- **Tooling limitations:** The installed desktop binary was not rebuilt in that upgrade; compilation and live testing of the native Windows folder picker were not verified because Rust tools were unavailable; and a live two-account OAuth keyring switch remains unverified.

These tooling results do not change the game-production phase statuses above.
