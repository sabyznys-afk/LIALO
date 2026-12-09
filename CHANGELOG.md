# LIALO Changelog

## `v0.5.0` — Visual Renaissance & Integrity Release (2026-12-09)

### Audit Closure & Stability
- Resolved `lialo_sort` / `lialo_stage` joypad button collision (`button_index` `3` -> `8` / R3 in [`project.godot`](project.godot)).
- Hardened multiplayer reconnect UID matching (`MpNetwork._rpc_register_player` requires `orig_uid` match when non-empty).
- Clamped `target_rounds` against `max_rounds` in `EncounterIntegrityResolver.resolve_match_outcome` so stages stay winnable.
- Fixed re-entrant unregister crash and safe key iteration in `CombatPresentationDirector`.
- Added shared WAV fixture & `GameAudio.new()` fallback in `tools/verify_audio_wav_isolation.gd`.

### Visual Renaissance (Phases 1–4 & 6)
- **Characters (`29` 2.5D Rigs):** Removed horizontal desk slabs & severed table props from all 8 `exp_*` rigs (`exp_barnabas`, `exp_barnacle_bob`, `exp_ptolemos`, `exp_tommy_twohats`, `exp_unnamed_scribe`, `exp_vaelen`, `exp_vexillus`, `exp_zdislava`), tapered lower edge wings on `antika_amenhotep`, `antika_hypatia`, and `stredovek_karel`, and warmed `objavy_bartholomew/glow.png` to antique amber (`tools/v050_phase2_character_polish.py`).
- **Maps & Comics:** Balanced `region_antika.png` parchment warmth toward `region_stredovek.png`, lifted dark woodcut shadow detail in `COMIC_PROLOGUE_INTRO/p1_L0_bg.png` and `COMIC_ERA2_WIN/p3_L0_bg.png`, and archived unused `assets/map/era_icons.png` to `assets/_archive/misc_legacy/` (`tools/v050_phase3_phase6_polish.py`).
- **Power Cards, Relics & Shop Icons:** Fixed `SPEC_ORACLE.png` corner patch, removed `SPEC_ERA_RA.png` corner strap & softened box vignette, engraved unique Roman numerals `XVII`–`XXI` on `SPEC_ERA_RA`..`SPEC_ERA_TOMMY`, and harmonized clay/neon `shop/*`, `REL_*`, and `TRELIC_*` icons to aged woodcut brass/ink (`tools/v050_phase4_card_relic_polish.py`).

### Presentation, Verification & Windows Build
- Verified all **22** automated headless regression & validation suites (`EXIT=0`), OpenGL 3.3 real-GPU captures (`1366×768`, `1920×1080`, `3440×1440`), and Windows Desktop export [`build/windows/v0.5.0/LIALO.exe`](build/windows/v0.5.0/LIALO.exe) (`543,406,792` bytes, 10s isolated OpenGL smoke launch clean).
