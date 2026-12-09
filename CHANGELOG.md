# LIALO Changelog

## `v0.5.0` — Visual Renaissance & Integrity Release (2026-12-09)

### Audit Closure, CI Pipeline & Stability
- Integrated GitHub Actions validation workflow ([`.github/workflows/lialo-validation.yml`](.github/workflows/lialo-validation.yml)) and aggregate headless runner ([`tools/run_all_verifiers_headless.gd`](tools/run_all_verifiers_headless.gd)) onto `main` (`C-10`, `C-11`, `B-01`, `G-04`).
- Resolved `lialo_sort` / `lialo_stage` joypad button collision (`button_index` `3` -> `8` / R3 in [`project.godot`](project.godot)).
- Hardened multiplayer reconnect UID matching (`MpNetwork._rpc_register_player` requires `orig_uid` match when non-empty) and rejected non-numeric/out-of-range invite URI ports in [`MpTransport.decode_invite_uri`](scripts/mp/mp_transport.gd) (`F-T1`).
- Clamped `target_rounds` against `max_rounds` in `EncounterIntegrityResolver.resolve_match_outcome` so stages stay winnable.
- Fixed re-entrant unregister crash and safe key iteration in `CombatPresentationDirector`.
- Extended [`tools/verify_texture_cache_recovery.gd`](tools/verify_texture_cache_recovery.gd) with `C-12` mid-run file-creation recovery coverage, added shared WAV fixture & `GameAudio.new()` fallback in `tools/verify_audio_wav_isolation.gd`, clarified `MpConfig` release gate (`G-03`), and synced `CLAUDE.md` (`G-01`/`G-02`).

### Visual Renaissance (Phases 1–4 & 6)
- **Characters (`29` 2.5D Rigs):** Removed horizontal desk slabs & severed table props from all 8 `exp_*` rigs (`exp_barnabas`, `exp_barnacle_bob`, `exp_ptolemos`, `exp_tommy_twohats`, `exp_unnamed_scribe`, `exp_vaelen`, `exp_vexillus`, `exp_zdislava`), tapered lower edge wings on `antika_amenhotep`, `antika_hypatia`, and `stredovek_karel`, and warmed `objavy_bartholomew/glow.png` to antique amber (`tools/v050_phase2_character_polish.py`).
- **Maps & Comics:** Balanced `region_antika.png` parchment warmth toward `region_stredovek.png`, lifted dark woodcut shadow detail in `COMIC_PROLOGUE_INTRO/p1_L0_bg.png` and `COMIC_ERA2_WIN/p3_L0_bg.png`, and archived unused `assets/map/era_icons.png` to `assets/_archive/misc_legacy/` (`tools/v050_phase3_phase6_polish.py`).
- **Power Cards, Relics, Court Cards & Title Logo:** Fixed `SPEC_ORACLE.png` corner patch, removed `SPEC_ERA_RA.png` corner strap & softened box vignette, engraved unique Roman numerals `XVII`–`XXI` on `SPEC_ERA_RA`..`SPEC_ERA_TOMMY`, harmonized clay/neon `shop/*`, `REL_*`, and `TRELIC_*` icons, replaced cartoon cyan/mint ribbons on `assets/lobby/title_lialo.png` with heraldic burgundy/forest/gold, and suit-tinted `H`/`K` court cards across all 4 suits (`tools/v050_phase4_card_relic_polish.py`, `tools/v050_phase4_suit_and_title_polish.py`).

### Presentation, Verification, Optimization & Windows Build
- Added pure-stdlib OpenType/TrueType `cmap` parser fallback in `tools/verify_i18n.py` (`--require-all-10`: `3,250` keys × 10 locales, 100% glyph coverage, `EXIT=0`).
- Optimized `.import` compression (`compress/mode=1`, `lossy_quality=0.88` on 406 comic/map/texture imports via `tools/v050_optimize_import_compression.py`), reducing [`build/windows/v0.5.0/LIALO.exe`](build/windows/v0.5.0/LIALO.exe) from `518.23 MB` to **`384.98 MB`** (`403,679,912` bytes, `-133.25 MB`) with clean 10s isolated OpenGL 3.3 smoke launch.
- Verified **33 / 35** headless & Python suites (`EXIT=0`, 2 legacy stale scripts documented in `V050_FINAL_QA_REPORT.md`), OpenGL 3.3 real-GPU captures, and added Czech playtest guide [`V050_PLAYTEST_CHECKLIST.md`](V050_PLAYTEST_CHECKLIST.md).
