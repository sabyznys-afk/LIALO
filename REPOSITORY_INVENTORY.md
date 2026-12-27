# LIALO — Repository Inventory (`release/v0.5.0-rc`)

**Baseline SHA:** `ef255ea094ab0b345efd5449eb02efbba21e6c28` (`origin/main`)  
**Worktree:** `D:\downpour-godot-wt-release-v050-rc`  
**Audit Date:** 2026-12-27  
**Total Tracked Files:** `4,705` (`1,524,406,548` bytes / **`1.42 GB`** on disk; `0` missing from working tree)

---

## 1. Tracked Content by Top-Level Directory

| Top-Level Directory | Files | Size | Share | Primary Role |
| :--- | ---: | ---: | ---: | :--- |
| `assets/` | `2,913` | `907.94 MB` | `62.4%` | Game runtime assets (+ `_archive/`, `_generated/`, `source/`, `characters_renaissance/src/`) |
| `reports/` | `167` | `283.82 MB` | `19.5%` | Historical audit JSONs & PNG captures (**missing `.gdignore` and missing from `exclude_filter`**) |
| `docs/` | `434` | `186.37 MB` | `12.8%` | Lore, AI studio docs, press kit audio, art review & character renaissance images |
| `tools/` | `548` | `35.18 MB` | `2.4%` | Verification GDScripts, capture harnesses, Python pipelines, Blender UI tools |
| `art_src/` | `30` | `22.83 MB` | `1.6%` | Source art references (`.gdignore` present) |
| `graphify-out/` | `212` | `12.17 MB` | `0.8%` | Knowledge graph index & cache |
| `scripts/` | `192` | `4.49 MB` | `0.3%` | Runtime GDScript architecture (`106` `.gd` + `.uid` files) |
| `(root)` | `19` | `525.54 KB` | `<0.1%` | `project.godot`, `export_presets.cfg`, `README.md`, `TO-DO-LIST.md`, `.bat` launchers, `icon.png` |
| `shaders/` | `132` | `284.31 KB` | `<0.1%` | `71` `.gdshader` shaders (+ `.uid` files) |
| `.agents/` | `45` | `94.27 KB` | `<0.1%` | Antigravity rules, skills, and hooks |
| `html/` | `1` | `61.79 KB` | `<0.1%` | Static HTML companion / marketing playbook |
| `Reels Studio/` | `8` | `21.18 KB` | `<0.1%` | Short-form video tooling configs (`.gdignore` present; `.venv`/media gitignored) |
| `.github/` | `1` | `9.77 KB` | `<0.1%` | GitHub Actions workflow (`lialo-validation.yml`) |
| `scenes/` | `3` | `4.53 KB` | `<0.1%` | `main.tscn` & experimental showcase scenes |

---

## 2. Classification Into Six Release Buckets

| Bucket | Tracked Files | Size | Included Contents |
| :--- | ---: | ---: | :--- |
| **1. Shipped game runtime code & assets** | `3,218` | `901.54 MB` | `scenes/`, `scripts/`, `shaders/`, `assets/` (excl. `_archive/`, `_generated/`), `project.godot`, `export_presets.cfg`, `default_bus_layout.tres`, `icon.png` |
| **2. Automated tests & developer tools** | `555` | `35.15 MB` | `tools/` (`110` `.gd` incl. `73` `verify_*.gd` scripts, Python scripts, Blender tools), `.github/`, root `*.bat`, `.gitattributes`, `.gitignore` |
| **3. Documentation / press kit / reports** | `608` | `470.36 MB` | `docs/`, `reports/`, `html/`, `README.md`, `TO-DO-LIST.md`, `LEGAL_NOTICE.md`, `ART_DIRECTION_MASTER.md`, `AGENTS.md`, `GEMINI.md` |
| **4. Generated assets & source art** | `57` | `34.41 MB` | `art_src/` (`30` files), `assets/_archive/` (`14` files), `assets/_generated/` (`13` files) *(Note: `3` `.blend` files also reside under `assets/source/` & `assets/characters_renaissance/src/`, protected by `.gdignore`)* |
| **5. Reels Studio / AI tooling / unrelated dev utilities** | `267` | `12.33 MB` | `Reels Studio/` (`8` files), `.agents/` (`45` files), `graphify-out/` (`212` files), plus any tracked AI/Jarvis utilities |
| **6. Credentials, secrets, private data & local-only outputs** | `0` *(tracked)* | `0 B` | No `.env`, private keys, `ledger.jsonl`, or `assets_raw_human/` tracked. Only `.env.example` templates exist (`tools/ai_toolchain/setup/.env.example`, `tools/art_generation/.env.example`). |

---

## 3. `assets/` Subdirectory Breakdown

| Subdirectory | Files | Size | Notes |
| :--- | ---: | ---: | :--- |
| `assets/story/` | `684` | `233.11 MB` | `342` comic images (+ `.import`) across `comics/` and `sheets/` |
| `assets/characters/` | `324` | `118.22 MB` | `25d/` (`46` images) + `25d_multi/` (`29` character folders, `116` PNGs) |
| `assets/characters_renaissance/` | `165` | `105.97 MB` | 4 Option C GLBs (`theodoric`, `capone` + LOD1), textures, and `src/*.blend` |
| `assets/textures/` | `236` | `93.80 MB` | Environment/regional PBR & woodcut textures |
| `assets/maps/` | `104` | `83.59 MB` | Regional terrain maps, globe albedo, `planet_lod/` |
| `assets/audio/` | `296` | `52.13 MB` | `148` audio files (`11` BGM, `2` ambience, `135` SFX) + `.import` |
| `assets/cards/` | `106` | `47.52 MB` | `53` card face images + `.import` |
| `assets/models/` | `471` | `43.83 MB` | `253` GLB models across `env_kits/`, `globe_diorama/`, `power_heroes/`, `relics/`, `opponents/`, etc. |
| `assets/fonts/` | `20` | `28.14 MB` | `3` primary TTF + `6` fallback TTF/OTF (CJK + NotoSerif + Symbols) + `CINZEL_OFL.txt` + `OFL.txt` |
| `assets/vfx/` | `80` | `26.61 MB` | Sword-card cel/impact sheets & VFX textures |
| `assets/ui/` | `197` | `15.77 MB` | UI chrome, suit icons, frames |
| `assets/table/` | `24` | `14.56 MB` | Table surface textures |
| `assets/map/` | `14` | `9.55 MB` | Legacy/ground map textures |
| `assets/lobby/` | `24` | `7.24 MB` | Lobby backdrop textures |
| `assets/_archive/` | `14` | `6.80 MB` | Archived assets (`.gdignore` + excluded) |
| `assets/_generated/` | `13` | `4.78 MB` | Generated test assets + `manifest.jsonl` (excluded) |
| `assets/video/` | `2` | `3.89 MB` | `1` `.ogv` video (`4.08 MB`) + `.import` |
| `assets/relics/` | `83` | `3.84 MB` | Relic icons/textures |
| `assets/i18n/` | `30` | `3.08 MB` | `10` locales × `3` packs (`catalog.json`, `story.json`, `ui.json`) |
| `assets/gloves/` | `4` | `2.59 MB` | Hand/glove textures |
| `assets/source/` | `2` | `2.53 MB` | `egypt_stage1_prototype.blend` (`.gdignore` present) |
| `assets/shop/` | `20` | `404.84 KB` | Peddler shop assets |

---

## 4. `README.md` Claims vs Actual `main` (`ef255ea`) Tree

| Claim in `README.md` | Actual Observed on `ef255ea` | Status |
| :--- | :--- | :--- |
| Version: `Closed Beta v0.3.0` | `ALPHA_VERSION := "Visual Renaissance v0.5.0"`, `export_presets.cfg` = `0.5.0` | **MISMATCH** — fix in Phase 1 |
| `55` GDScript files | `106` `.gd` in `scripts/` (`217` total incl. `110` in `tools/`) | **STALE** |
| `144` GLB 3D assets | **`257` `.glb`** tracked (`253` in `assets/models/` + `4` in `assets/characters_renaissance/models/`) | **STALE** |
| `51` custom shaders | **`71` `.gdshader`** in `shaders/` | **STALE** |
| `21` 4-layer 2.5D characters | **`29`** directories in `assets/characters/25d_multi/` (`116` PNGs) + `46` images in `assets/characters/25d/` | **STALE** |
| `20` Power Cards (`SPEC_*`) | `21` `SPEC_*` IDs in `lialo_catalog.gd`, minus `1` archived (`SPEC_PRISM`) = **`20` active** | **MATCH** (verify QA in Phase 3) |
| `13` Passive Relics | `29` `REL_*` IDs in `lialo_catalog.gd`, minus `16` archived = **`13` active** | **MATCH** (verify QA in Phase 3) |
| `10` Interactive 3D Tabletop Relics | `10` `TRELIC_*` IDs in `lialo_catalog.gd` | **MATCH** |
| `5` Forged Swords | `5` `SWORD_*` IDs in `lialo_catalog.gd` | **MATCH** |
| `7` Elixirs | **`7` active `ALCHEMY_ITEMS`** in `scripts/lialo_catalog.gd:540` (`ALC_REMOVE`, `ALC_CLONE`, `ALC_CONVERT_SUIT`, `ALC_INFUSE_MAGE/KNIGHT/MERCHANT/THIEF`) | **MATCH** (verify QA in Phase 3) |
| `13` BGM/ambience tracks & `134` SFX | **`11` BGM + `2` Ambience = `13`**, and **`135` SFX** (`148` total in `assets/audio/`) | **CLOSE** (4 bespoke BGM still missing!) |
| 4 missing BGM (`bgm_peddler_shop`, `bgm_comic_lore`, `bgm_victory_chalice`, `bgm_act_vi_scribe`) | **All 4 confirmed ABSENT** on `ef255ea` | **MISSING** (Phase 5) |
| `2,103` i18n keys × `10` locales | **`3,766` keys per locale** (`1,205` catalog + `797` story + `1,764` ui) × `10` locales | **STALE** |
| `TO-DO-LIST.md`: 37 checked / 27 unchecked (64 total) | **`37` checked / `27` unchecked (`64` total)** | **MATCH** |
| `1366×768` viewport, `canvas_items`, `expand`, GL Compatibility | Matches `project.godot` on `ef255ea` (`1366×768`, `canvas_items`, `expand`, `gl_compatibility`) | **MATCH** |

---

## 5. Maintainability Hotspots — Largest GDScript Files

| Script | Lines | Risk Note |
| :--- | ---: | :--- |
| `scripts/battle_table_3d.gd` | `22,366` | High conflict & regression risk; no wholesale rewrite |
| `scripts/downpour_root.gd` | `10,389` | Root coordinator; extract only behind tests if needed |
| `scripts/battle/power_card_vfx_showcase.gd` | `4,244` | Power Card VFX showcase |
| `scripts/mp/mp_battle_table_3d.gd` | `3,830` | Multiplayer 3D arena |
| `scripts/lialo_catalog.gd` | `2,778` | Master catalog & save bridge |
| `scripts/campaign/campaign_story_data.gd` | `2,133` | Story/comic narrative data |
| `scripts/ui/global_world_globe_3d.gd` | `2,121` | 3D world globe |
| `scripts/mp/mp_lobby_overlay.gd` | `1,944` | MP lobby UI |
| `scripts/ui/comic_cutscene_player.gd` | `1,938` | Motion-comic player |
| `scripts/world/egypt_campaign_world_builder.gd` | `1,910` | Egypt 3D campaign world |

---

## 6. Largest Tracked Files (Top 20)

| Size | Path | Notes |
| ---: | :--- | :--- |
| `11.09 MB` | `assets/fonts/fallbacks/NotoSerifSC-Regular.otf` | Runtime CJK font (OFL-1.1) |
| `9.96 MB` | `assets/characters_renaissance/models/theodoric_renaissance.glb` | Option C 3D model |
| `9.26 MB` | `assets/characters_renaissance/models/prohibicia_capone_renaissance.glb` | Option C 3D model |
| `9.23 MB` | `assets/characters_renaissance/src/theodoric_renaissance.blend` | Source `.blend` (`.gdignore` present) |
| `8.77 MB` | `assets/characters_renaissance/models/theodoric_renaissance_lod1.glb` | Option C LOD1 |
| `8.63 MB` | `assets/characters_renaissance/src/capone_renaissance.blend` | Source `.blend` (`.gdignore` present) |
| `8.13 MB` | `assets/characters_renaissance/models/prohibicia_capone_renaissance_lod1.glb` | Option C LOD1 |
| `7.31 MB` | `assets/fonts/fallbacks/NotoSerifKR-Regular.otf` | Runtime CJK font (OFL-1.1) |
| `7.29 MB` | `docs/art_review/assets/overhaul/06_region_prohibicia_25d.png` | Non-runtime doc image (in `docs/*` exclude, **no `.gdignore`**) |
| `7.02 MB` | `assets/textures/regional_env/egypt_desert_sand_normal.png` | Runtime PBR normal |
| `6.82 MB` | `assets/maps/terrain_stredovek.png` | Runtime terrain map |
| `6.46 MB` | `docs/art_review/assets/overhaul/02_region_antika_25d.png` | Non-runtime doc image |
| `6.31 MB` | `assets/maps/terrain_rim.png` | Runtime terrain map |
| `6.18 MB` | `reports/campaign_integration/showcase/06_pirates_3d_ocean.png` | Non-runtime report (**NOT excluded, NO `.gdignore`**) |
| `6.18 MB` | `docs/art_review/assets/overhaul/03_region_rim_25d.png` | Non-runtime doc image |
| `6.01 MB` | `docs/art_review/assets/overhaul/05_region_objavy_3d.png` | Non-runtime doc image |
| `5.92 MB` | `assets/fonts/fallbacks/NotoSerifJP-Regular.otf` | Runtime CJK font (OFL-1.1) |
| `5.84 MB` | `assets/vfx/sword_card/impact_sigil_sheet.png` | Runtime VFX sheet |
| `5.83 MB` | `docs/art_review/assets/overhaul/04_region_stredovek_25d.png` | Non-runtime doc image |
| `5.76 MB` | `assets/map/map_ground.png` | Runtime/legacy map texture |

*Note: Full Git packfile history rewrite was NOT performed, per Phase 0 rules.*

---

## 7. File-Type Summary (Top 10 by Size)

| Extension | Files | Size |
| :--- | ---: | ---: |
| `.png` | `1,440` | `1.15 GB` |
| `.glb` | `257` | `79.61 MB` |
| `.jpg` | `252` | `48.59 MB` |
| `.mp3` | `139` | `48.58 MB` |
| `.otf` | `3` | `24.32 MB` |
| `.blend` | `4` | `21.17 MB` |
| `.json` | `307` | `15.99 MB` |
| `.gif` | `5` | `11.33 MB` |
| `.wav` | `13` | `6.75 MB` |
| `.gd` | `217` | `5.54 MB` |

---

## 8. Non-Runtime Content Flagged for Export Exclusion (Phase 1 Fix)

1. **`reports/` (`167` files, `283.82 MB`)** — **HIGH PRIORITY:** Neither `.gdignore` nor `export_presets.cfg` `exclude_filter` excludes it! Currently gets scanned during `--import` and bundled into desktop exports.
2. **`.github/`** — missing from `exclude_filter`.
3. **`.agents/`** — in `exclude_filter`, no `.gdignore`.
4. **`docs/art_review/`** — in `docs/*` `exclude_filter`, no `.gdignore` (causes unnecessary editor/CI import work).
5. **`assets/characters/25d/` (`46` PNGs)** — currently **IN** `exclude_filter`, YET referenced by `scripts/ui/pre_battle_challenger_intro.gd:453` (`res://assets/characters/25d/%s_body.png`) and `scripts/experimental/character_renaissance_showcase.gd:96`! Confirm in Phase 1/3 whether fallback path should be updated to `25d_multi/` or un-excluded.
6. **Note on `assets/characters/25d_multi/` (`29` dirs, `116` PNGs):** Confirmed separate directory path; NOT matched by `assets/characters/25d/*` glob, actively referenced in `battle_table_3d.gd`, `downpour_root.gd`, `resource_streamer.gd`, `tutorial_academy_modal.gd`, and `world_resource_manager.gd`.
