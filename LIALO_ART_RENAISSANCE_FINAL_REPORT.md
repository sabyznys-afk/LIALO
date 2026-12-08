# LIALO v0.5.0 — Art Renaissance Final Report

**Status:** READY FOR REVIEW (human art-direction and playtest validation pending)
**Branch:** `art/v0.5.0-art-renaissance` from `release/v0.5.0-visual-renaissance @ 7879cfa`, isolated git worktree `D:\downpour-godot-art`
**Companion documents:** [`LIALO_ART_DIRECTION_MASTER.md`](LIALO_ART_DIRECTION_MASTER.md) · [`LIALO_CHARACTER_ART_AUDIT.md`](LIALO_CHARACTER_ART_AUDIT.md) · [`LIALO_COMIC_VISUAL_OVERHAUL_REPORT.md`](LIALO_COMIC_VISUAL_OVERHAUL_REPORT.md)
**Evidence:** [`docs/art_renaissance/`](docs/art_renaissance/) (committed before/after JPGs) · `screenshots/v050_art_renaissance/{before,after}/` (106 + 106 full-resolution OpenGL captures, gitignored; regenerate with `tools/capture_v050_art_renaissance.gd`)

---

## 1. Summary

| Area | Outcome | Evidence level |
| :--- | :--- | :--- |
| Art direction | Measurable standards for palette, type, rig tone, comic layout, materials, resolution | Implemented (doc) |
| Characters (top priority) | 8 off-style expansion rigs harmonized onto the core woodcut grade; neon ruby halos removed from Caesar and Cassius (rig + glow map + 3 comic cut-outs); all 29 rigs inspected in engine | Implemented, Visually Inspected |
| Comics (top priority) | Folio-page layout, readable typography (11–12 → 14–15 px), speaker nameplates, fitted balloons, narration-first reading order, per-panel art grade replacing the full-screen filter, scratch-line layer retired, clean frames and gutters, upcoming-panel outlines | Implemented, Tested, Visually Inspected |
| Lobby / environments | Three unreferenced off-style lobby images archived out of the build; press kit no longer ships the neon backdrop | Implemented |
| Cards, UI, campaign map | Audited; no changes in this pass (see §7) | Inspected |
| New painted artwork | **None.** No image generator is configured on this machine | — |
| Human validation | **Not done** | Unverified |

## 2. Phase 1 — visual audit (inventory)

Baseline numbers come from the Phase 0 register (`V050_ASSET_REGISTER.md`), re-checked against live usage:

| Category | Production path | Live usage | Finding |
| :--- | :--- | :--- | :--- |
| 2.5D rigs | `assets/characters/25d_multi/` (29 × 4 layers) | All loaded by `_spawn_25d_multi_puppet` | 21 core rigs consistent; 8 `exp_*` off-style (brighter, glossier, cleaner line); 2 neon ring halos |
| Legacy busts | `assets/characters/25d/*_body|_glow` (46) | **No game code loads them** | Dead weight (~42 MB); archive candidate |
| Comics | `assets/story/comics/` (27 scenes, 5 layers per panel) | `ComicCutscenePlayer` | Art strong; presentation weak (§4) |
| Comic sheets | `assets/story/sheets/` | Reference + one suite check | Consistent with rigs |
| Lobby | `assets/ui/lobby_tavern_handdrawn.png` live; `assets/lobby/menu_bg*.png`, `title_downpour.png` | Latter three unreferenced | Neon/legacy art only reachable via the press-kit script → archived |
| Cards | `assets/cards/` (53, 540×810) | Live | Cohesive; Era cards all show "X"; H/K portraits repeat across suits |
| Relics/shop | `assets/relics/`, `assets/shop/` | Live | ~27 clay-render icons clash with the engraved set |
| Battle environment | 3D tavern + era props | Live | Coherent candlelit tavern; same room shell across eras (era read via banners/props/rim light) |
| UI | `LialoTheme`, `LialoIcons` | Live | Mostly unified; comic player was the main outlier |

In-engine verification of every rig: `char_<id>_{1366x768,1920x1080}.png` (29 × 2, before and after).

## 3. Phase 3 — characters

See the character audit for the per-character tables. Key results:

| Rig | Mean luminance | p90 | Saturation |
| :--- | :--- | :--- | :--- |
| Core median (reference) | ≈ 0.24 | ≈ 0.57 | ≈ 0.32 |
| `exp_ptolemos` before → after | 0.482 → 0.273 | 0.874 → 0.561 | 0.414 → 0.360 |
| `exp_zdislava` | 0.400 → 0.219 | 0.931 → 0.601 | 0.328 → 0.348 |
| `exp_barnabas` | 0.301 → 0.212 | 0.668 → 0.484 | 0.650 → 0.438 |
| `exp_vexillus` | 0.414 → 0.230 | 0.873 → 0.577 | 0.395 → 0.349 |

Images: `docs/art_renaissance/characters_expansion_ingame_before_after.jpg`, `characters_rome_rings_before_after.jpg`.

## 4. Phase 4 — comics

Twelve presentation defects (C1–C12) fixed; details in the comic report. Images: `docs/art_renaissance/comic_*_before_after.jpg` (prologue first panel and all panels, Act I intro, Boss I cut-in, Act I win, Act II win flashback, Act IV win, Londinium).

## 5. Verification

### 5.1 Automated (headless, isolated `LIALO_TEST_PROFILE_DIR`)

| Suite | Result |
| :--- | :--- |
| `tools/verify_story_comics.gd` | ALL CHECKS PASSED |
| `tools/verify_i18n_ui.gd` (incl. DE comic centering, non-overlap, large text, CJK/RU overflow) | 46 passed, 0 failed |
| `tools/verify_alpha_readiness.gd` (incl. layered art on every comic panel) | 15 passed, 0 failed |
| `tools/verify_v050_character_state.gd` (Task 3) | 147 passed, 0 failed |
| `tools/verify_v050_phase5_motion.gd` | 164 passed, 0 failed |
| `tools/verify_v050_presentation_integration.gd` | 39 passed, 0 failed |

### 5.2 GPU captures (OpenGL 3.3, NVIDIA RTX 4060, driver 610.88)

`tools/capture_v050_art_renaissance.gd`, 53 frames per resolution, before and after, at **1366×768** and **1920×1080**: lobby, collection (cards, relics), deck builder, 7 comic scenes (first panel + all panels), 29 rigs on the battle table with the review camera, 6 era gameplay views.

| Check | Result |
| :--- | :--- |
| Missing textures / broken materials | None seen in 212 frames |
| Imports | All rig and comic PNGs reimported (`--headless --import`); in-engine "after" frames confirmed to show new art |
| Clipping | Comic foreground marks no longer cross frames; rig alpha unchanged |
| Resolution scaling | Comic layout and type scale cleanly 768p → 1080p (`canvas_items` stretch) |
| Text overflow | Balloons fit wrapped text; i18n suite reports 0 overflow across DE/RU/ZH/JA/KO |
| Character identity | Rig ↔ comic Caesar ring now match; expansion faces and props unchanged in shape |
| Lighting consistency | Expansion rigs no longer brighter than the candlelit room |

Not covered by captures: multiplayer table (crest seats, no character art changed), victory/defeat overlays (rig unchanged apart from tone; Task 3 GPU captures cover the presenter states), settings menu (no change).

### 5.3 Performance

Comic page (`COMIC_PROLOGUE_INTRO`, 4 panels revealed, vsync off, 240 frames):

| Path | 1366×768 mean / p95 | 1920×1080 mean / p95 |
| :--- | :--- | :--- |
| New per-layer grade | 0.728 / 0.968 ms | 0.721 / 0.968 ms |
| Legacy screen-wide filter | 0.820 / 1.050 ms | 0.807 / 1.073 ms |

About 11 % cheaper per frame. The legacy figure excludes the retired `L2_fx` layers, so the real saving is a little larger. Rig changes are same-size PNGs: no change in memory or draw cost.

## 6. Files

**Code / shaders**
- `scripts/ui/comic_cutscene_player.gd` — comic presentation (only gameplay-adjacent script touched; not in the Task 4 file list)
- `shaders/comic_panel_grade.gdshader` (+ `.uid`) — new

**Assets (modified)**
- `assets/characters/25d_multi/exp_{barnabas,barnacle_bob,ptolemos,tommy_twohats,unnamed_scribe,vaelen,vexillus,zdislava}/{L1_torso,L2_head,L3_prop}.png` (24 files)
- `assets/characters/25d_multi/rim_{caesar,cassius}/{L1_torso,glow}.png` (4 files)
- `assets/story/comics/COMIC_BOSS2_PHASE2/p1_L1_mid.png`, `COMIC_ERA2_INTRO/p2_L1_mid.png`, `COMIC_ERA2_WIN/p2_L1_mid.png`

**Assets (archived)** — `assets/lobby/{menu_bg,menu_bg_stredovek,title_downpour}.png` → `assets/_archive/lobby_legacy/` (+ `.gdignore`, README)

**Tools** — `tools/v050_character_harmonize.py` (new), `tools/capture_v050_art_renaissance.gd` (+ `.uid`, new), `tools/build_critics_press_kit.py` (key art source)

**Docs** — the four `LIALO_*` reports, `docs/art_renaissance/*.jpg`, `V050_PRODUCTION_TRACKER.md` (one row)

**Not touched:** `battle_table_3d.gd`, `mp_battle_table_3d.gd`, `mp_anim_fx.gd`, `ui_motion.gd`, `downpour_root.gd`, `lobby_card_choreographer.gd`, `regional_map_25d.gd` (Task 4 files); `CombatPresentationDirector`, `CharacterPresenter`, `character_rig_3d.gd`, game pace, rules, balance, MP authority, story content.

## 7. Remaining visual debt and asset specifications (unfinished)

No image-generation capability is configured here: no fal.ai key (`FAL_KEY` / `MRMAK_MCP_FAL_AUTHORIZATION` unset), no Higgsfield CLI, no Blender. Items needing new painted art are therefore **specified, not produced**.

### 7.1 Expansion rigs — waist-down repaint (P2)
8 rigs, 768×1024 RGBA, keep the harmonized `L2_head` and upper `L1_torso` unchanged. Repaint below the elbows: hands holding the signature prop at chest height, no desk slab or table props, lower body fading into walnut shadow by y ≈ 960. Ink contour 2–3 px `#120D08`, 1 px hatching on folds, tone targets per art direction §4.2. Props: Barnabas — goose-seal purse; Barnacle Bob — spyglass; Ptolemos — reading lens + scroll; Tommy — fanned cards; Scribe — quill (scroll with neutral hatching, no glyphs); Vaelen — tax ledger; Vexillus — gavel; Zdislava — alchemical flask.

### 7.2 Comic `L2_fx` replacement (P3)
53 layers, 1024×1280 RGBA: sparse ink-dust motes and two to five directional brush strokes that follow each panel's action, alpha ≤ 0.5, warm ink colour — or archive the layers once `verify_alpha_readiness.gd` counts only L0/L1.

### 7.3 Dark night panels (P2)
Prologue p1 and Act II win p3 read nearly black at 768p: add a moonlit rim and window light in `L0_bg` (keep composition).

### 7.4 Cards (P1/P2, from the Phase 0 register, still open)
Era power cards share the numeral "X" (confirm intended numbering with the creative director before repainting); `SPEC_ORACLE` corner patch; H/K portraits repeat across all four suits (8 new portraits).

### 7.5 Relic and shop icons (P1)
~27 clay-render icons → engraved brass/woodcut at 512×512 RGBA to match `REL_ALEMBIC`, `REL_FUJARA` etc.

### 7.6 Cleanup (P3)
Archive `assets/characters/25d/` legacy busts (unused); archive unused `ui/blender/*`, `ui/suits/*` after a reference check.

## 8. Recommended next steps

1. **Human review** of the comic prologue and one era win at 1366×768 on the target display, and a battle against `exp_zdislava` / `exp_ptolemos`, to sign off the grade.
2. Configure a generator (fal.ai key in the ignored `.env`) and produce §7.1 and §7.5 against these standards, then re-run `tools/capture_v050_art_renaissance.gd`.
3. Merge this branch into `release/v0.5.0-visual-renaissance` after Task 4 lands: the only shared-area file is `comic_cutscene_player.gd`, which Task 4 does not list.
