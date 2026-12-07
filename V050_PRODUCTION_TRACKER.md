# LIALO v0.5.0 Visual Renaissance — Production Status Tracker

**Active Branch:** `release/v0.5.0-visual-renaissance`  
**Base Commit:** Phase 5 Finalized on `integration/v050-friend-updates` (`3204a25`)  
**Allowed Statuses:** `NOT STARTED` | `IN PROGRESS` | `BLOCKED` | `READY FOR REVIEW` | `VERIFIED` | `DEFERRED`

---

## 1. Phase Milestone Dashboard

| Phase | Milestone / Gate | Status | Owner | Dependencies | Primary Artifacts / Evidence | Next Action |
| :--- | :--- | :---: | :---: | :--- | :--- | :--- |
| **Phase 0** | Complete Production Audit & Autonomous Plan | **VERIFIED** | Agent | Phase 5 (`3204a25`) | [`tools/v050_asset_audit.py`](tools/v050_asset_audit.py), [`V050_ASSET_REGISTER.md`](V050_ASSET_REGISTER.md), [`V050_MASTER_PRODUCTION_PLAN.md`](V050_MASTER_PRODUCTION_PLAN.md) | Proceed to Phase 1 Vertical Slice |
| **Phase 1** | Visual Gold Standard Vertical Slice (12 Assets) | **NOT STARTED** | Agent + User Review | Phase 0 | `V050_VISUAL_GOLD_STANDARD.md` (to create) | Produce/calibrate 12 reference assets & inspect in sheet + OpenGL |
| **Phase 2** | Character Renaissance (29 `2.5D` Rigs) | **IN PROGRESS** | Agent | Phase 1 | `assets/characters/25d_multi/`, [`LIALO_CHARACTER_ART_AUDIT.md`](LIALO_CHARACTER_ART_AUDIT.md), [`tools/v050_character_harmonize.py`](tools/v050_character_harmonize.py) | Art Renaissance: 8 `exp_*` harmonized + Caesar/Cassius rings fixed (`READY FOR REVIEW`). Open: waist-down `exp_*` repaint without desk props (needs generator), prune legacy `25d/` |
| **Phase 3** | Environment & World Renaissance (5 Eras + Act VI) | **IN PROGRESS** | Agent | Phase 1 | `assets/maps/`, `lobby/`, `ui/`, `scripts/battle/era_environment_director.gd` | Neon `menu_bg`/`menu_bg_stredovek`/`title_downpour` archived to `assets/_archive/` (Art Renaissance). Open: balance `region_antika` & era lighting |
| **Phase 4** | Card, Relic & UI Renaissance | **NOT STARTED** | Agent | Phase 1 | `assets/cards/`, `relics/`, `shop/`, `scripts/ui/lialo_theme.gd` | Fix `SPEC_*` cards + suit `H/K` variety + repaint 27 Clay relics/shop icons |
| **Phase 5** | Animation, Idle Personality & Card Combat Feel (`alpha` gate) | **READY FOR REVIEW** | Agent + User Playtest | Phases 2, 4 *(art lock still `NOT STARTED`; motion runs on existing 29 rigs & 53 cards)* | [`scripts/presentation/combat_presentation_director.gd`](scripts/presentation/combat_presentation_director.gd), [`scripts/battle/character_motion_profiles.gd`](scripts/battle/character_motion_profiles.gd), [`scripts/battle/character_rig_3d.gd`](scripts/battle/character_rig_3d.gd), [`scripts/ui/ui_motion.gd`](scripts/ui/ui_motion.gd), [`scripts/mp/mp_anim_fx.gd`](scripts/mp/mp_anim_fx.gd), [`scripts/mp/mp_battle_table_3d.gd`](scripts/mp/mp_battle_table_3d.gd), [`scripts/cinematic_director.gd`](scripts/cinematic_director.gd), [`tools/verify_v050_phase5_motion.gd`](tools/verify_v050_phase5_motion.gd), [`tools/verify_v050_presentation_integration.gd`](tools/verify_v050_presentation_integration.gd), [`V050_PHASE5_TASK1_IMPLEMENTATION_REPORT.md`](V050_PHASE5_TASK1_IMPLEMENTATION_REPORT.md), [`V050_PHASE5_TASK2_IMPLEMENTATION_REPORT.md`](V050_PHASE5_TASK2_IMPLEMENTATION_REPORT.md), [`scripts/presentation/character_presenter.gd`](scripts/presentation/character_presenter.gd), [`scripts/presentation/character_presentation_state.gd`](scripts/presentation/character_presentation_state.gd), [`tools/verify_v050_character_state.gd`](tools/verify_v050_character_state.gd), [`LIALO_PHASE5_TASK3_CHARACTER_STATE_REPORT.md`](LIALO_PHASE5_TASK3_CHARACTER_STATE_REPORT.md) | Tasks 1–3 implemented (`READY FOR REVIEW`); Tasks 4 & 5 not started. Open: human playtest, rival framing/pose readability (Task 3 report §7.1), release verification |
| **Phase 6** | VFX, Shaders & Story Comic Polish | **IN PROGRESS** | Agent | Phases 3, 4 | `assets/vfx/`, `assets/story/`, [`scripts/ui/comic_cutscene_player.gd`](scripts/ui/comic_cutscene_player.gd), [`shaders/comic_panel_grade.gdshader`](shaders/comic_panel_grade.gdshader), [`LIALO_COMIC_VISUAL_OVERHAUL_REPORT.md`](LIALO_COMIC_VISUAL_OVERHAUL_REPORT.md) | Comic presentation overhaul `READY FOR REVIEW` (Art Renaissance). Open: `L2_fx` replacement, dark night panels, ember/ink VFX calibration |
| **Art Renaissance** | Cross-phase art direction, character & comic overhaul | **READY FOR REVIEW** | Agent + User Review | Phase 5 Tasks 1–3 | [`LIALO_ART_DIRECTION_MASTER.md`](LIALO_ART_DIRECTION_MASTER.md), [`LIALO_ART_RENAISSANCE_FINAL_REPORT.md`](LIALO_ART_RENAISSANCE_FINAL_REPORT.md), [`tools/capture_v050_art_renaissance.gd`](tools/capture_v050_art_renaissance.gd), [`docs/art_renaissance/`](docs/art_renaissance/) | Branch `art/v0.5.0-art-renaissance`; human review of comics + expansion rigs, then merge after Task 4 |
| **Phase 7** | Audio, Music & Soundscapes (4 Missing Tracks, `beta` gate) | **NOT STARTED** | Agent | Phase 0 (`SOUNDTRACK_AUDIT.md`) | `assets/audio/`, `scripts/core/game_audio.gd` | Produce `bgm_peddler_shop`, `bgm_comic_lore`, `bgm_victory_chalice`, `bgm_act_vi_scribe` |
| **Phase 8** | Full Automated Regression, GPU QA & Human Playtest | **NOT STARTED** | Agent + User | Phases 5, 6, 7 | `tools/verify_*.gd`, OpenGL `768p/1080p/UW` screenshots | Run all regression suites, ENet loopback, foreground user playtest |
| **Phase 9** | Performance, Memory Optimization & Windows Export | **NOT STARTED** | Agent | Phase 8 | `build/windows/v0.5.0/LIALO.exe`, `export_presets.cfg` | Archive confirmed orphans, optimize RAM, 10s OpenGL smoke launch |
| **Phase 10** | Release Candidate, Changelog & Final Report | **NOT STARTED** | Agent | Phase 9 | `V050_IMPLEMENTATION_REPORT.md`, `CHANGELOG.md` | Final audit checks, `validate_ai_studio.py`, push release tag |

---

## 2. Workstream Asset Breakdown (Target Counts from Phase 0 Audit)

| Workstream | Total Items Audited | Keep As-Is | Polish / Fix | Full Repaint / New | Archive / Prune | Status |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| **2.5D Characters (`25d_multi`)** | 29 rigs (`116` PNGs) | 15 | 6 (`amenhotep`, `hypatia`, `karel`, `caesar`, `cassius`, `bartholomew`) | 8 (`exp_*` desk-cutout NPCs) | 23 (`25d/*_glow.png`) | **NOT STARTED** |
| **Power Cards (`SPEC_*`)** | 21 PNGs | 0 | 21 (`ERA_*` numeral `"X"`, `ORACLE` patch, `RA`/`GOLEM` frame, pips) | 0–2 (if `RA`/`GOLEM` vignette needs full regen) | 0 | **NOT STARTED** |
| **Suit Cards (`32`)** | 32 PNGs | 24 (`7..10, D, E`) | 0 | 8 (`H`/`K` differentiated poses × 4 suits) | 0 | **NOT STARTED** |
| **Relics & Shop Icons** | 49 PNGs (`39` relics + `10` shop) | ~22 engraved + 3 shop (`phial`,`scroll`,`urn`) | 0 | ~24–27 low-poly 3D Blender clay icons -> woodcut ink | 0 | **NOT STARTED** |
| **Maps & Backdrops** | 13 map + 15 lobby + 3 UI | `lobby_tavern_handdrawn`, `intro_krivan_handdrawn`, `mp_arena_bg`, 4 maps | `region_antika`, `title_lialo`, `map_frame` | 0–1 (Act VI backdrop tune) | 8 (`menu_bg`, `menu_bg_stredovek`, `title_downpour`, `era_icons`, `empty_*`) | **NOT STARTED** |
| **Story Comics** | 342 PNGs (`27` folders) | ~334 (`1024×1280` core) | 8 (`896×1200`/`768×1024` crop/aspect check) | 0 (unless Chapter inspection flags defects in Phase 6) | `sheets/` review | **NOT STARTED** |
| **Audio & BGM** | 145 files (`+4` missing) | 13 existing BGM/AMB + core SFX | Peak/LUFS normalize if needed | 4 missing `v0.5.0` BGM tracks | Dedupe 36 SHA-256 SFX groups safely in Phase 7 | **NOT STARTED** |
| **Pre-Phase 5 Friend Updates (Reference)** | 6 items (`FR-001`..`006`) | `FR-001`..`FR-003` (`VERIFIED` in Phase 5) | — | — | `FR-004`–`FR-006` remain `DEFERRED` post-`v0.5.0` | **DEFERRED** (`FR-004`–`006`) |
