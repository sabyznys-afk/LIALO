# LIALO v0.5.0 Visual Renaissance — Production Asset Register

**Audit Tool:** [`tools/v050_asset_audit.py`](tools/v050_asset_audit.py)  
**Branch Baseline:** `release/v0.5.0-visual-renaissance` (branched from `integration/v050-friend-updates` @ `3204a25`)  
**Visual Evidence:** Audited across 5 composited checkerboard contact sheets (`sheet_01_characters_29.jpg` through `sheet_05_relics_and_ui.jpg`), individual flagged inspections, `ART_DIRECTION_MASTER.md`, and `SOUNDTRACK_AUDIT.md`.

---

## 1. Executive Repository Inventory (`assets/`)

Total scanned corpus: **1,172 non-import asset files** (**596.84 MB**) + **1,140 `.import` sidecars**.

| Category | Files | Size (MB) | Format / Canvas | Unreferenced (Script/Scene Scan) | Priority | Disposition | Effort |
| :--- | ---: | ---: | :--- | ---: | :---: | :--- | :---: |
| `characters/25d_multi` | 116 (29 dirs × 4) | ~75.0 | `768×1024 RGBA` (`L1/L2/L3/glow`) | 0 dirs | **P0/P1** | `REPAINT` (8 `exp_*`) / `POLISH` (6) / `KEEP` (15) | **L** |
| `characters/25d` | 46 | ~41.8 | `768×1024 RGBA` (`*_body` + legacy `*_glow`) | 23 legacy `*_glow.png` | **P2** | `POLISH` (sync `25d/*_body` ↔ `25d_multi`) / `ARCHIVE` (`*_glow`) | **M** |
| `cards/` | 53 PNG + 1 MD | 37.07 | `540×810 RGBA` | 1 (`AKO_NAHRAT_KARTY.md`) | **P1** | `POLISH` (21 `SPEC_*` + `H`/`K` suit variety) | **M** |
| `maps/` & `map/` | 13 PNG | 19.67 | `1376×768 RGB` + tiles (`512..2048`) | 1 (`map/era_icons.png`) | **P1/P2** | `POLISH` (`region_antika` tone + `era_icons` cleanup) | **M** |
| `lobby/` | 15 PNG | 11.54 | `1376×768`, `1024×1024` sprites, banners | 7 (`menu_bg`, `title_downpour`, `empty_*`) | **P0/P1** | `ARCHIVE` legacy neon `menu_bg`/`title_downpour`; `POLISH` `title_lialo` | **S** |
| `ui/` | 89 PNG | 12.33 | Mixed (`256..1920`) | 13 (`ui/blender/*`, `ouroboros_head_closed`, `ui/suits/*`) | **P1/P2** | `KEEP` `lobby_tavern_handdrawn` & `intro_krivan_handdrawn`; `POLISH` HUD & icons | **M** |
| `relics/` | 39 PNG | 3.52 | `512×512` (36), `256×256` (3) RGBA | 0 | **P1** | `REPAINT` ~18 low-poly 3D Blender relics into woodcut ink; `KEEP` brass/engraved set | **M** |
| `shop/` | 10 PNG | 0.39 | `256×256 RGBA` | 0 | **P1** | `REPAINT` saturated 3D shop icons (`mirror`, `gauntlet`, `eye`) to woodcut | **S** |
| `story/` | 342 PNG | 206.19 | `1024×1280` (334), `896×1200` (6), `768×1024` (2) | 0 (27 `COMIC_*` + `sheets/`) | **P2** | `POLISH` typography/panel gutters & aspect alignment (`Phase 6`) | **M** |
| `table/` | 12 PNG | 12.99 | `540×810`–`2048×2048` | 0 | **P2** | `KEEP` (`card_back.png` inspected clean); era felt/wood grading (`Phase 3`) | **S** |
| `textures/` | 66 PNG | 40.18 | Subfolders (`characters_3d`, `map_landmarks`, `power_c4`, `power_heroes`, `relics`, `tavern`) | 10 (`power_c4/*`, `ghost_*`, `gallows_timber_ink`) | **P2** | `POLISH` 3D ink shaders & archive orphan `textures/` (`Phase 3/9`) | **S** |
| `models/` | 144 GLB | 30.45 | `.glb` meshes | 19 (`boss_*_torso`, `hat_*`, `helm_*`, `landmark_*`, `heart_*`) | **P3** | Verify dynamic/fallback vs dead `.glb`s before any removal | **S** |
| `vfx/` | 40 PNG | 26.57 | Sprite sheets / decals | 0 | **P2** | `POLISH` ink-splatter & ember palette calibration (`Phase 6`) | **S** |
| `audio/` | 145 (135 MP3 + 10 WAV) | 45.90 | `SFX_*`, `BGM_*`, `AMB_*` | 68 by static stem scan (dynamic `sfx_%s`), 36 SHA-256 dup groups | **P1/P2** | Produce 4 missing `v0.5.0` BGMs (`Phase 7`); dedupe safely per `SOUNDTRACK_AUDIT.md` | **M** |
| `fonts/` & `i18n/` & `gloves/` | 41 files | 33.25 | 8 fonts + `OFL.txt`, 30 i18n JSONs, 2 gloves | 1 (`OFL.txt`) | **P3** | `KEEP` (ensure `verify_i18n.py --require-all-10` stays 0 errors) | **S** |

---

## 2. Detailed Visual Inspection Register

### 2.1 Characters — All 29 `2.5D` Cutout Rigs (`Sheet 01 — characters_29`)

Standard format: `768×1024 RGBA`, 4 layers (`L1_torso.png`, `L2_head.png`, `L3_prop.png`, `glow.png`) bound in [`scripts/battle_table_3d.gd`](scripts/battle_table_3d.gd#L6759-L6858). Zero missing layers (`29/29` complete), zero wrong resolutions.

| Group / ID | Bot Span (`L1`) | Observed Visual Quality & Defects | Style Match | Priority | Disposition |
| :--- | :---: | :--- | :---: | :---: | :--- |
| `theodoric` | 340px | Lantern glow + deep cross-hatching, clean dark taper at bottom. Top Gold Standard benchmark. | Excellent | — | **KEEP** |
| `stredovek_enrico`, `stredovek_jindrich`, `stredovek_bohus` | 279–369px | Strong woodcut silhouette & ink linework. `bohus`/`jindrich` have minor bright orange orb dot. | High | P2 | **KEEP / MINOR POLISH** |
| `stredovek_karel` | 501px | Rich royal woodcut; wide lower cloak silhouette (`501px` bottom span) risks wide shadow quad edge. | High | P2 | **POLISH** (soften bottom taper) |
| `antika_amenhotep`, `antika_hypatia` | **551px / 605px** `[WING]` | Flagged by bottom-strip detector (`>520px`). Crisp upper woodcut, but wide opaque lower robe band near `y=1023`. | High | **P1** | **POLISH** (taper lower robe alpha silhouette) |
| `antika_khaemwaset`, `antika_ramesses` | 58–253px | Clean tapered bottom. `ramesses` has intense glowing amber scarab hotspot on chest (acceptable boss glow, check contrast). | High | P2 | **KEEP** |
| `rim_caesar`, `rim_cassius`, `rim_crixus`, `rim_flavius` | 104–448px | Crisp engraving & historical costume (`flavius` `[MULTI]` looks great). **Defect:** `caesar` & `cassius` show bright crimson glowing ring/finger dots (`P1`). | High (barring LED dot) | **P1** | **POLISH** (remove neon red finger/ring hotspots on Caesar & Cassius) |
| `objavy_anne_bonny`, `objavy_bartholomew`, `objavy_calico`, `objavy_norrington` | 82–486px | Strong painterly woodcut silhouettes (`norrington` `[MULTI]` flagship quality). `bartholomew` compass glow slightly neon cyan. | High | P2 | **KEEP / MINOR POLISH** |
| `prohibicia_capone`, `prohibicia_guzik`, `prohibicia_nitti`, `prohibicia_warden` | 203–463px | Gritty charcoal/ink 1929 noir woodcut (`warden` `[MULTI]` crisp). Clean waist tapers. | High | — | **KEEP** |
| **`exp_barnabas`, `exp_barnacle_bob`, `exp_ptolemos`, `exp_tommy_twohats`, `exp_unnamed_scribe`, `exp_vaelen`, `exp_vexillus`, `exp_zdislava`** (8 bespoke NPCs) | 0–119px | **2 Systematic P0/P1 Defects Observed:** (1) All 8 render a **flat horizontal desk/table slab** cutting across their forearms above `y~880..980`, colliding visually with the real 3D table (`exp_vaelen` & `exp_zdislava` especially stark). (2) Art style shifts to smooth clean modern comic/storybook vector ink rather than LIALO's etched cross-hatching. (3) `exp_unnamed_scribe` shows **visible flat rectangular tan patch edits** covering scroll markings at the bottom. | Low (Off-Style) | **P0** | **REPAINT / REBUILD** (matching woodcut hatching + desk-free tapered torso silhouettes in Phase 2) |

### 2.2 Cards — Suit Deck (32) & Power Cards (21 `SPEC_*`) (`Sheets 02 & 03`)

All **53 PNGs** verified `540×810 RGBA`.

- **Power Cards (`Sheet 02` — 21 `SPEC_*.png`):**
  - **All 5 Era cards** (`SPEC_ERA_AQUILA`, `SPEC_ERA_GOLEM`, `SPEC_ERA_KRAKEN`, `SPEC_ERA_RA`, `SPEC_ERA_TOMMY`) display identical top numeral **`X`** (`P1` typography/numeral inconsistency vs `I..XVI` sequence).
  - **`SPEC_ERA_RA` (`P1`)** & **`SPEC_ERA_GOLEM` (`P2`)**: Encased inside rectangular vignette frames rather than floating cleanly on aged rag parchment like the other 19 Power Cards.
  - **`SPEC_ORACLE` (`P1`)**: Visible lighter rectangular cover patch in the upper-left corner inside the frame.
  - **Corner pip inconsistency (`P1`)**: `SPEC_MIRROR`, `SPEC_PHOENIX`, `SPEC_PRISM`, `SPEC_VAMPIRE` carry small red heart pips in top-right; `SPEC_ORACLE`, `SPEC_PLAGUE`, `SPEC_STORM` carry green diamond pips; remaining 14 have bronze rivets on both corners. Empty nameplate banners & cost hexes must also be verified against runtime overlay typography in Phase 4.
- **Standard Suit Cards (`Sheet 03` — `7, 8, 9, 10, D, H, K, E` × 4 suits):**
  - Clean woodcut borders, crisp corner suit glyphs (`CERVEN`, `GULA`, `ZELEN`, `ZALUD`), strong readability on green/walnut cloth -> **KEEP base template**.
  - **Repetition Defect (`P1`):** All 4 `H` (`Horník`) cards and all 4 `K` (`Král`) cards reuse the exact same character illustration with only the suit pip swapped. Differentiating pose/vestment details per suit is queued for Phase 4.

### 2.3 Maps, Lobby & Environment Backdrops (`Sheet 04` + UI Backdrops)

- **`lobby/menu_bg.png` (`1376×768`, UNREFERENCED) — `P0 ARCHIVE`:** Bright neon blue/purple stormy sky with glowing floating modern poker cards; severe Anti-AI direction violation. Unreferenced legacy file — remove/archive in Phase 1/3 cleanup.
- **`lobby/title_downpour.png` (`1149×321`, UNREFERENCED) — `P1 ARCHIVE`:** Neon cyan/purple legacy `"DOWNPOUR"` comic title logo. Archive.
- **`lobby/menu_bg_stredovek.png` (`1376×768`, UNREFERENCED) — `P2 ARCHIVE`:** Redundant with active [`assets/ui/lobby_tavern_handdrawn.png`](assets/ui/lobby_tavern_handdrawn.png).
- **`ui/lobby_tavern_handdrawn.png` (`1376×768`) & `ui/intro_krivan_handdrawn.png` (`1376×768`) — `KEEP`:** Visually inspected directly via `read_file`; benchmark Central European pen-and-ink watercolor authenticity.
- **`lobby/title_lialo.png` (`1230×296`, DIRECT_REF) — `P1 POLISH`:** Crisp and high-contrast, slightly glossy 3D metallic bevel vs etched brass woodcut (`Phase 4`).
- **`maps/region_{antika,rim,stredovek,objavy,prohibicia}.png` (`5 × 1376×768`, DIRECT_REF) — `P1 POLISH`:** Cohesive parchment cartography; calibrate `region_antika.png` brightness/warmth so it blends uniformly inside `map/map_frame.png`.
- **`ui/mp_arena_bg.png` (`1920×1080`, DIRECT_REF) — `KEEP`:** Cohesive dark candlelit vaulted stone hall.
- **`map/era_icons.png` & `lobby/duel_sprites/empty_*.png` (UNREFERENCED) — `P2 ARCHIVE`:** Candidate cleanup/reclamation (~2 MB).

### 2.4 Relics, Shop Icons & UI Systems (`Sheet 05` + `scripts/ui/`)

- **Split Visual Language (`P1`):**
  - **Engraved Woodcut/Brass Tier (`KEEP`):** Top-row relics (`REL_ALEMBIC`, `REL_CHAMOIS`, `REL_CHRONO_P`, `REL_COURT_SOVEREIGN`, `REL_CRIMSON_CHOIR`, `REL_FANG`, `REL_FINAL_TOLL`, `REL_FORGEMASTER`, `REL_FUJARA`, `REL_GREED`, `REL_HEX_DOLL`), all 5 `SWORD_*` icons, and `table/card_back.png`.
  - **Low-Poly Blender Clay/Plastic Tier (`REPAINT` — Phase 4):** `REL_GREEN_CANOPY`, `REL_KNUCKLE`, `REL_MERCHANT_LEDGER`, `REL_OVERCHARGE`, `REL_PHOENIX_F`, `REL_PRISM_ORB`, `REL_PRSI_PURIST`, `REL_RED_SEAL`, `REL_ROYAL`, `REL_SEVEN_GRIMOIRE`, `REL_STORMCAP`, `REL_WOODCUTTER`, plus `TRELIC_*` (8) and `shop/*.png` (`mirror` cyan portal glow, `gauntlet`, `eye`, `bell`, `chalice`, `key`, `phial`, `scroll`, `urn`, `whetstone`). Converting these ~27 icons to matching engraved brass/woodcut ink eliminates the worst UI art dissonance outside characters.
- **Unreferenced `ui/blender/ui_*_3d.png` (8 files) & `ui/suits/suit_*.png` (4 files):** Audit usage vs [`scripts/ui/lialo_icons.gd`](scripts/ui/lialo_icons.gd) and archive unused Blender plaques.

### 2.5 Story Comics (`342` PNGs), Animation & Audio Inventory

- **Story Comics (`27` `COMIC_*` folders + `sheets/`, `206.19 MB`):** `334` panels at `1024×1280`, `6` at `896×1200`, `2` at `768×1024`. Requires full sequential typography/panel inspection and compression/aspect audit in **Phase 6**.
- **Character & UI Animation Systems (`scripts/`):**
  - 3D/2.5D Puppet animation in [`scripts/battle/character_rig_3d.gd`](scripts/battle/character_rig_3d.gd#L1034-L1087) (`animate_character_rig`: torso breath scaling, head recoil, lantern/quill sway, 4.2s periodic eye-blink) + shader cloth/lantern wobble (`shaders/character_25d_lit_puppet.gdshader`, `_spawn_25d_multi_puppet` in [`scripts/battle_table_3d.gd`](scripts/battle_table_3d.gd#L6759-L6858)). Currently lacks distinct per-character idle/hurt/victory reaction profiles (`Phase 5` character feel).
  - UI tweening centralized cleanly in [`scripts/ui/ui_motion.gd`](scripts/ui/ui_motion.gd#L13-L160) (`attach_hover_lift`, `attach_card_tilt_hover`, `pop_feedback`, `flip_card`, `open_panel`, `close_panel`, `transition_tab`) with full `_reduced_motion_enabled` compliance (`Phase 6` juice & timing tuning).
- **Audio & Soundtrack ([`SOUNDTRACK_AUDIT.md`](SOUNDTRACK_AUDIT.md) + [`scripts/core/game_audio.gd`](scripts/core/game_audio.gd)):**
  - `145` files (`135` MP3, `10` WAV, `45.90 MB`), `16`-voice SFX pool, 5-bus mixer (`Master`, `Music`, `SFX`, `UI`, `Ambience`) with auto-ducking (`duck_bgm`).
  - **4 Missing `v0.5.0` Bespoke Music Tracks (`P1`, Phase 7):** `bgm_peddler_shop`, `bgm_comic_lore`, `bgm_victory_chalice`, `bgm_act_vi_scribe`.
  - **36 SHA-256 Duplicate SFX Groups:** Preserved intentionally until Phase 7 deduplication because `verify_power_25d_p2b.gd` and `verify_story_comics.gd` assert `FileAccess.file_exists(...)` on individual card paths.

---

## 3. Priority Action Queue Summary

- **P0 (Blocks Visual Gold Standard / Immediate Cleanups):** Archive neon `lobby/menu_bg.png`; rebuild 8 off-style desk-cutout `exp_*` characters (`exp_unnamed_scribe` tan patch, `exp_vaelen`/`exp_zdislava` desk slabs, style mismatch) under a locked Woodcut Renaissance canon.
- **P1 (Major Style Coherence):** Fix `antika_amenhotep`/`antika_hypatia` bottom alpha spans, remove red finger/ring LEDs (`rim_caesar`, `rim_cassius`), fix `SPEC_ORACLE` corner patch + `SPEC_ERA_*` duplicate `"X"` numerals & vignette mismatches + corner pip inconsistencies, repaint Blender clay/plastic `REL_*`/`TRELIC_*`/`shop/*` icons, produce the 4 missing `v0.5.0` BGM stems, and polish `title_lialo.png` / `region_antika.png`.
- **P2 (Polish & Cleanup):** Differentiate `H`/`K` suit portraits across 4 suits, taper `stredovek_karel` cloak bottom, standardize `story/` panel crops/sizes (`896×1200`/`768×1024`), clean unreferenced legacy UI/texture clutter, tune per-character reaction curves.
- **P3 (Optimization / Deferred Candidates):** Audit 19 unreferenced `.glb`s, deduplicate SFX safely with manifest alias fallback (`Phase 7`), font/OFL packaging check (`Phase 9`).
