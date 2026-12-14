# LIALO Changelog

## `v0.5.1` — Campaign Overhaul, Performance & Art Gallery Integration (`main`, 2026-12-14)

### Integrated Branches & PRs
- Merged **PR #5 (`fix/performance-release-jan-2027` @ `5b1be28`)** and **`feat/campaign-overhaul-renaissance` @ `908dc9e`** (incorporating expanded **PR #6 `art/human-artist-review-gallery`**) cleanly into `main` (`bbfb7f9`).

### Global Atlas, 2.5D Regional Dioramas & 50-Encounter Campaign
- Added illustrated **Global 2D Historical Atlas** ([`scripts/ui/global_campaign_atlas_2d.gd`](scripts/ui/global_campaign_atlas_2d.gd)) linking all 5 historical eras.
- Rebuilt regional maps with sculpted top-down **2.5D environmental dioramas** ([`scripts/ui/regional_env_diorama_25d.gd`](scripts/ui/regional_env_diorama_25d.gd)), batched **3D Pirate Ocean** ([`scripts/ui/pirate_ocean_map_3d.gd`](scripts/ui/pirate_ocean_map_3d.gd), [`scripts/core/mesh_batch_helper.gd`](scripts/core/mesh_batch_helper.gd)), and direct interactive landmarks (`151–186` draw calls under OpenGL 3.3).
- Expanded campaign progression from 20 stops to **50 unique encounters** (`5 × 10`) in [`scripts/campaign/campaign_encounter_atlas.gd`](scripts/campaign/campaign_encounter_atlas.gd) with lossless `SaveStore` `v250` save migration.

### Gameplay Visual Grammar, Music Pools, Comic Clarity & Toolchain
- Integrated [`GameplayVisualGrammar`](scripts/ui/gameplay_visual_grammar.gd) woodcut pictograms (`66.7%` visual replacement / `60.0%` prose replacement across `15` HUD channels).
- Wired [`MusicDirector`](scripts/core/music_director.gd) non-repeating era/trial/boss pools across all 11 owner `bgm_*.mp3` + `amb_tavern.wav`, and defaulted [`ComicCutscenePlayer`](scripts/ui/comic_cutscene_player.gd) to `shader_free_mode = true`.
- Published portable AI toolchain docs/secret-scan ([`docs/development/AI_TOOLCHAIN_REQUIRED.md`](docs/development/AI_TOOLCHAIN_REQUIRED.md)) and live post-merge validation showcase ([`reports/campaign_integration/FINAL_MERGE_AND_CAMPAIGN_REPORT.md`](reports/campaign_integration/FINAL_MERGE_AND_CAMPAIGN_REPORT.md)).

## `v0.5.0` — Post-Playtest UX Overhaul (2026-12-10)

### World Map Cleanup & 3-Second Era Card
- Simplified the World Map top bar (`← Menu | Balíček | Obchod | Gold | Audio`), removed the redundant `Wayfinder`, `Seal 1`, `Kapitoly`, `Balíčky`, `Duel Laws`, and floating `PEDDLER'S SHOP` wooden plaque in [`scripts/downpour_root.gd`](scripts/downpour_root.gd).
- Resized the bottom-left `campaign_card_panel` to a compact `390×144 px` card showing a 1-line summary + `Vstoupit` + `Příběh`, auto-hiding after `3.0s` (paused while hovered) and reappearing on era click/hover.

### Unified 5-Step Deck Builder Wizard (SP, MP & Tutorial)
- Refactored [`scripts/ui/deck_builder_panel.gd`](scripts/ui/deck_builder_panel.gd) from the 2-column 32-card grid into a single-column **5-Step Wizard** (`1. Archetype → 2. Class → 3. Power Cards → 4. Relics → 5. Seal & Done`) with Quick Build presets, live header summary, and `← Back | Step X of 5 | Next → / ✓ Save & Play`.
- Wired [`scripts/downpour_root.gd`](scripts/downpour_root.gd) (`_open_deck_wizard_modal`), [`scripts/mp/mp_lobby_overlay.gd`](scripts/mp/mp_lobby_overlay.gd) (`setup_builder(..., true)`), and [`scripts/tutorial/tutorial_director.gd`](scripts/tutorial/tutorial_director.gd) (`TUT_4_FIRST_DECK` copy) to the unified Wizard.

### Comic Speech Bubbles & Adaptive Shadow Lift
- Added `_get_bubble_safe_insets`, tightened `"shout"` / `"ghost"` polygon radii, enabled `clip_contents = true` on bubble margins, and added automatic font step-down (down to `12 px`) in [`scripts/ui/comic_cutscene_player.gd`](scripts/ui/comic_cutscene_player.gd) so dialogue never overflows its balloon.
- Created [`tools/v051_comic_brightness_polish.py`](tools/v051_comic_brightness_polish.py) and brightened **98** dark comic `*_L0_bg.png` / `*_L1_mid.png` layers (`mean_lum < 48.0`) while preserving `#120D08` woodcut ink contours.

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
