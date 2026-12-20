# LIALO — Phase 4: Runtime Integrity, Card Suit Identity & Player-Reported Regression Fixes Report

- **Branch:** `feat/ch1-bw-motion-comics` (local commit atop Phase 3 `551fa428d3f1efe056da3e6933d37b6509e95838`; **`origin/feat/ch1-bw-motion-comics` remains at `53dc5e45fe0bdbc483ad70f78e5b51ac27013453`** — NOT pushed, NOT merged to `main`)
- **Engine / Renderer:** Godot `4.7.2.stable`, `GL Compatibility` (`OpenGL 3.3`), Windows x64 Desktop
- **Date:** 2026-12-20
- **Exported QA Build:** `D:\downpour-godot\dist\qa\phase4\551fa42_p4\LIALO_Demo.exe` (**`773.11 MB`**)
- **Exported QA Archive:** `D:\downpour-godot\dist\qa\phase4\551fa42_p4\LIALO_Demo_phase4_551fa42.zip` (**`579.59 MB`**)
- **EXE SHA-256:** `392400B81024F2F4D53E214E435EFF88451B3D3C239430E556C669711D427795`
- **ZIP SHA-256:** `0A3FD64D6B77E354A7FD9D696E7E99E46448BAFE047BAEBEE2A7DD354078BE43`

---

## 1. Build & Version Integrity

### Root Cause of Stale Test Findings
Two older executables/archives remained on disk alongside Phase 3:
- `dist/demo/LIALO_Demo_Windows_x64.zip` (`511.06 MB`, earlier build)
- `build/windows/LIALO.exe` (2026-12-04)
- Remote branch `origin/feat/ch1-bw-motion-comics` was still at `53dc5e4` (Phase 1).

### Fix Implemented
- Added `tools/generate_build_manifest.py` → generates `assets/meta/build_manifest.json` from live Git state (`full_commit`, `short_commit`, `branch`, `remote_branch_commit`, `dirty`, `build_timestamp_utc`, `renderer`, `build_config`, `engine`).
- Added `scripts/core/build_identity.gd` (`class_name BuildIdentity`), wired into `scripts/downpour_root.gd` startup log & optional dev-only badge and `scripts/ui/alpha_diagnostics.gd`.
- Exported Phase 4 to unique directory `dist/qa/phase4/551fa42_p4/` without overwriting any prior build.
- Verified by **extracting the ZIP to a fresh folder and launching the extracted EXE** (exact SHA-256 match `EXTRACTED_EXE_MATCHES=True`):
  - Normal mode: `LIALO BUILD | 551fa42 | feat/ch1-bw-motion-comics | GL_COMPATIBILITY | DIRTY` / `[LIALO DEV_UNLOCK] active=false source=none`
  - Dev Unlock mode (`--dev-unlock-campaigns` + `LIALO_DEV_UNLOCK_CAMPAIGNS=1`): `LIALO BUILD | 551fa42 | feat/ch1-bw-motion-comics | GL_COMPATIBILITY | DIRTY | DEV_UNLOCK` / `[LIALO DEV_UNLOCK] active=true source=cmdline:--dev-unlock-campaigns`
  - Real non-headless OpenGL 3.3 window launch: `EXTRACTED_OPENGL3_WINDOW_ALIVE_AT_8S=True`

---

## 2. Official 4 Card Suit Symbols & Lobby Branding

- Copied the owner's 4 authoritative 512×512 RGBA suit artworks verbatim to `assets/ui/suits/official/{zalud,zelen,gula,cerven}.png` and 256×256 UI copies to `assets/ui/suits/suit_{zalud,zelen,gula,cerven}.png` (mapping: Acorn → `ZALUD`, Leaf → `ZELEN`, Bell → `GULA`, Heart → `CERVEN`).
- Added `scripts/core/suit_identity_registry.gd` (`class_name SuitIdentityRegistry`) as single source of truth; wired into `scripts/battle_table_3d.gd` (`_draw_suit_crest()`) and `scripts/downpour_root.gd` (Sculpt/Shop suit buttons & card pickers).
- Ran `tools/apply_official_suit_emblems.py` (backups under `art_src/backup_cards_pre_phase4/` & `art_src/backup_lobby_pre_phase4/`): updated all **32 standard cards** (`7/8/9/10` clean parchment interior + 11% watermark + crisp symmetrical official pips; `D/H/K/E` crisp corner suit badges preserving portraits) and **`assets/lobby/title_lialo.png`** (all 4 flanking heraldic shields replaced with official emblems).

---

## 3. Opening Comic Lore, Tall Chronometer Console & Modern Dialogue

### Lore & Dialogue Fixes
- Enforced `docs/story/LIALO_LORE_CANON.md`: Earth is completely normal before the machine; no apocalypse or pre-existing anomaly; the protagonist originates in the prehistoric past and is motivated by card competition.
- Rewrote all 8 panels in `scripts/campaign/campaign_story_data.gd` (EN + CS) in short, direct, modern gamer-friendly English/Czech (including removing `"apocalypse"` from `p6` → `"No end of the world. Just weird little time glitches firing into history."`).
- Scrubbed **50 stale `"2027"` entries** across all **10** `assets/i18n/*/story.json` locales (`en, cs, de, es, fr, pt_BR, ru, ja, ko, zh_CN`).

| Panel | Revised EN Narration (verbatim) | Dur | FX Profile |
|---|---|---|---|
| `p1` | Earth was completely fine. Just a normal planet doing its thing. | `6.0s` | `none` |
| `p2` | Naturally, someone asked: "What if we could mess with time?" | `5.9s` | `none` |
| `p3` | So they built an observatory on a mountain ridge — and put a tall time machine inside. | `6.3s` | `none` |
| `p4` | They flipped the switches and pulled the lever. It actually worked. | `5.8s` | `lens_sparks` |
| `p5` | Then it didn't. The dial snapped hard, kicking a glitch straight backwards. | `6.4s` | `dome_arc_pulse` |
| `p6` | No end of the world. Just weird little time glitches firing into history. | `6.4s` | `artwork_comets` |
| `p7` | One hit a guy in the prehistoric steppe. Now he sees cards a little differently. | `6.5s` | `none` |
| `p8` | Prehistoric Ukraine. You've got a deck, five rivals, and nothing to save. Let's play. | `7.2s` | `none` |

### Tall Time Machine Redesign (User Revision Applied)
Rejected the earlier small tabletop box (`time_machine_simple_ref`). Generated 4 matching monochrome Central European woodcut plates via Krea **`Nano Banana 3` (`0 CU`, `batch=1`)** and integrated them at `1920×1080` RGB PNG (32px letterbox bars trimmed, legacy mid/fx overlay layers cleared, backups in `art_src/backup_comic_pre_phase4/`):
- `assets/story/design/time_machine_observatory_ref.png` — tall (~2.8 m) upright freestanding riveted cast-iron & aged brass mechanical chronometer console **clearly taller than its operator**, stepped stone plinth, large upper circular time dial, chunky physical toggle switches, 2 glass indicator bulbs, spoked left flywheel, heavy right manual pull-lever, inside a stone mountain-top observatory dome. Zero floating rings, zero bunker.
- `assets/story/comics/COMIC_GLOBAL_OPENING/p2_composite.png` (+ `p2_L0_bg.png`) — calm inventor sketching clockwork gears beside an armillary globe and grandfather clock.
- `assets/story/comics/COMIC_GLOBAL_OPENING/p4_composite.png` (+ `p4_L0_bg.png`) — operator pulling the heavy right-side lever on the exact same tall console, two glowing warm indicator bulbs.
- `assets/story/comics/COMIC_GLOBAL_OPENING/p5_composite.png` (+ `p5_L0_bg.png`) — exact same tall console overloading, dial cracking/snapping backwards, crisp white-cyan electric ink arcs.

---

## 4. ElevenLabs Voiceover Preparation & Sword Sound Investigation

- **ElevenLabs prep (NO paid audio generated):** Ready-to-paste Option 1 (Deep Male Baritone) & Option 2 (Warm Female) Voice Design prompts, shared narration direction, and 8 panel `.txt` files saved under `docs/audio/elevenlabs_opening_comic/`. `scripts/ui/comic_cutscene_player.gd` auto-discovers `res://assets/audio/voice/comic_global_opening/p%02d_narration.{mp3,ogg,wav}` on the `VO` bus.
- **Sword sound investigation:** All 8 `COMIC_GLOBAL_OPENING` panels declare `"sfx": ""` and `"stamp": ""`. Added a hard guard in `scripts/ui/comic_cutscene_player.gd` blocking ALL legacy enter-style/stamp SFX (`comic_shing`, `comic_whoosh`, `comic_seal_crack`, `comic_wooden_slam`) whenever `_is_fullscreen_cinema == true`.
- **Caveat (Unverified):** `ffmpeg` is not installed locally, so `assets/audio/bgm_comic_global_opening.mp3` could not be spectrally decoded to rule out a baked-in metallic cymbal/swell transient around ~38–45s.

---

## 5. Prehistoric Ukraine 5× Expansion, Grass Fix, Rock Textures & 3D Birds

- **5 Functional Encounters (`25` total demo encounters):** Expanded `DEMO_ENCOUNTERS_BY_ERA["pravek_ua"]` in `scripts/campaign/campaign_encounter_atlas.gd` from 3 → **5 strictly Prehistoric stations** (`PRV_01_STEPPE_THRESHOLD`, `PRV_02_RIVER_CROSSING`, `PRV_03_IVORY_TRIAL`, `PRV_04_FOREST_EDGE`, `PRV_05_ELDER_BOSS`) and replaced hardcoded `9`/`10` clamps with dynamic `get_era_encounters(era_id).size()`.
- **~5.35× World Expansion:** `scripts/ui/regional_env_diorama_25d.gd` expands `pravek_ua` from `44×28` to **`100×66`** (`172×118` terrain, `96×64` mesh), 5 smooth West→East biomes, relocated Desna River (`x ≈ -21`), widened dirt trail (`half_w = 0.58`), scaled shadow frustum (`SHADOW_PARALLEL_2_SPLITS`, `165.0`), and fixed `_build_horizon_landforms()` to use `PRAVEK_WORLD_W`/`PRAVEK_WORLD_D` (discovered via GPU inspection — previously placed giant perimeter crags inside the expanded valley!).
- **Blue Marsh-Like Grass Fix (Egypt & Rome untouched):** Changed `ERA_TERRAIN_PALETTES["pravek_ua"]["water_bed"]` from blue-teal `Color(0.14, 0.24, 0.26)` to earthy loam `Color(0.30, 0.27, 0.19)` and tightened `bank_w` in `shaders/campaign_terrain_3d.gdshader`.
- **Prehistoric Rock Textures:** Rewrote `tools/generate_pravek_rock_textures.py` to domain-warped multi-octave organic FBM granite/limestone (zero bricks, zero Voronoi cells, zero horizontal stripes) → `assets/textures/terrain/pravek_steppe_rock_{albedo,normal}.png`, bound to Prehistoric terrain slopes, rocks, and waterfall.
- **2 Sculpted Blender 5.3 Prehistoric 3D Birds (`0 CU`):** `tools/blender_generate_pravek_birds.py` exported `assets/models/wildlife/prv_steppe_hawk.glb` and `prv_woodland_bird.glb` with pivoted `WingL`/`WingR` shoulder joints and overlapping primary feathers; wired into `scripts/world/campaign_ambient_wildlife.gd` (zero collisions).

---

## 6. Imperial Rome Bridge, Anchored Pins, Orientation & Krea 3D Opponents

- **Complete Tiber Stone Bridge:** `scripts/world/regional_river_bridge_builder.gd` keeps `CompletedBridge.visible = true` and `UnderConstructionBridge.visible = false`. During GPU visual inspection we caught and removed a duplicate floating `rome_stone_bridge` kit GLB behind `CompletedBridge` in `scripts/world/rome_campaign_world_builder.gd`.
- **Anchored Progression Pins:** Added `sync_camera_now(delta)` in `RegionalEnvDiorama25D` (called immediately before `_layout_pins()` in `RegionalMap25D._process()`), lowered `target_w` pedestal offset to `+0.14`, and centered `_pin_rings[i].pivot_offset = btn_sz * 0.5`.
- **Building Orientation:** All 9 land landmarks in `rome_campaign_world_builder.gd` now face Via Appia / nearby civic plazas / harbor waterfront. No new comic cutscenes were added to Imperial Rome.
- **Direct Dev Unlock:** Fixed `scripts/world/campaign_route_network.gd` to check `is_demo_era_unlocked()`, expanded flag parsing in `scripts/lialo_catalog.gd`, verified on fresh profile with DEV OFF & DEV ON and inside the **extracted exported EXE**.
- **Runtime Opponent Audit:** Added `[LIALO OPP_AUDIT]` log in `scripts/battle_table_3d.gd`. Verified both new Krea Roman models load with `fallback=false reason=none`:
  - `assets/models/opponents/rim_centurion.glb` (`18,000` polys, `2.34 MB`, decimated from `494,587` polys / `19.85 MB`) → `rim_flavius`, `rim_crixus`, `rim_cassius`
  - `assets/models/opponents/rim_caesar.glb` (`18,000` polys, `2.25 MB`, `has_own_boss_regalia=true`) → `rim_caesar`

---

## 7. Krea Credit Usage & Asset Provenance (`vyvazene` Approved)

Verified directly in `https://www.krea.ai/manage/usage` (evidence screenshot `final_step_39.png`):

| Asset | Tool / Model | Raw → Exported | Cost (CU) | Integration Path |
|---|---|---|---|---|
| `time_machine_tall_ref` | Krea `Nano Banana 3` (`batch=1`) | 1024×576 → 1920×1080 PNG | **`0 CU`** | `assets/story/design/time_machine_observatory_ref.png` |
| `p2_idea_woodcut` | Krea `Nano Banana 3` (`batch=1`) | 1024×576 → 1920×1080 PNG | **`0 CU`** | `assets/story/comics/COMIC_GLOBAL_OPENING/p2_{composite,L0_bg}.png` |
| `p4_tall_console_activate` | Krea `Nano Banana 3` (`batch=1`, ref-locked) | 1024×640 → 1920×1080 PNG | **`0 CU`** | `assets/story/comics/COMIC_GLOBAL_OPENING/p4_{composite,L0_bg}.png` |
| `p5_tall_console_glitch` | Krea `Nano Banana 3` (`batch=1`, ref-locked) | 1024×640 → 1920×1080 PNG | **`0 CU`** | `assets/story/comics/COMIC_GLOBAL_OPENING/p5_{composite,L0_bg}.png` |
| `krea_rim_centurion` | Krea `TRELLIS 2` (Text to 3D) | 494.6k → 18k polys (`2.34 MB` GLB) | **`222 CU`** | `assets/models/opponents/rim_centurion.glb` |
| `krea_rim_caesar` | Krea `TRELLIS 2` (Text to 3D) | raw → 18k polys (`2.25 MB` GLB) | **`222 CU`** | `assets/models/opponents/rim_caesar.glb` |
| `prv_steppe_hawk` | Local Blender 5.3 | Winged rig (`WingL`/`WingR`) GLB | **`0 CU`** | `assets/models/wildlife/prv_steppe_hawk.glb` |
| `prv_woodland_bird` | Local Blender 5.3 | Winged rig (`WingL`/`WingR`) GLB | **`0 CU`** | `assets/models/wildlife/prv_woodland_bird.glb` |

- **Total Phase 4 Krea Spend:** **`444 CU`**
- **Remaining Krea Balance:** **`15,294 / 20,000 CU`** (`24%` used, renews Jan 14)

---

## 8. Verification Summary

| Check | Mode | Result | Classification |
|---|---|---|---|
| `tools/verify_phase4_integrity.gd` | Headless (DEV OFF) | **78 passed, 0 failed** | Tested |
| `tools/verify_phase4_integrity.gd` | Headless (DEV ON) | **79 passed, 0 failed** | Tested |
| `tools/verify_global_opening_cinema.gd` | OpenGL 3.3 | **94 passed, 0 failed** | Tested (real audio BGM) |
| `tools/verify_phase3_polish.gd` | Headless (DEV OFF / ON) | **132/0** & **159/0** | Tested |
| `tools/verify_era_character_audit.gd` | Headless | **228 passed, 0 failed** | Tested (all 25 encounters) |
| `tools/verify_egypt_rome_campaigns.gd` | Headless | **229 passed, 0 failed** | Tested |
| `tools/verify_phase2_gameplay.gd` | Headless | **54 passed, 0 failed** | Tested |
| `tools/verify_demo_day1/2/3.gd` | Headless (isolated profile) | **16/0, 25/0, 23/0** | Tested |
| `tools/verify_ci_headless.gd` | Headless | **ALL PASSED** | Tested |
| `tools/ai_toolchain/verification/verify_toolchain.py --secret-scan` | Python | **PASS (0 leaks)** | Tested |
| `tools/capture_phase4_qa_gpu.gd` | OpenGL 3.3 (`1600×900`) | **7 screenshots inspected** | Visually Inspected |
| Extracted EXE (`normal`, `--dev-unlock-campaigns`, OpenGL 3.3 window) | Exported Binary | **Hash match + clean boot** | Tested |
| Owner hands-on playtest of `dist/qa/phase4/551fa42_p4/` | Foreground Windows | **Pending** | Human Tested (Pending) |

### Visual Artifacts Inspected (`docs/art_review/phase4_qa_gpu/`)
- `comic_p2_1600x900.png`, `comic_p4_1600x900.png`, `comic_p5_1600x900.png` — crisp tall chronometer console, zero letterbox bars, matching art across `p4` & `p5`.
- `map_pravek_ua_5x_1600x900.png` — open expanded valley, zero blue marsh grass, earthy riverbank loam, natural granite/limestone cliffs, timber bridge, mammoth-bone shelter, hide tents, soaring sculpted hawks & woodland birds.
- `map_rim_bridge_1600x900.png` — single complete stone Tiber bridge deck spanning bank to bank (duplicate kit removed), Colosseum, Aqueduct, Pantheon, Thermae, oriented toward Via Appia, anchored pins.
- `battle_rim_centurion_1600x900.png` — Krea Centurion (`fallback=false`) + official Heart suit emblem.
- `battle_rim_caesar_1600x900.png` — Krea Julius Caesar Boss (`fallback=false`) + official Bell suit emblem.

---

## 9. Remaining Issues / Notes
- **Human Playtest Pending:** Owner should launch `dist/qa/phase4/551fa42_p4/LIALO_Demo.exe` (both normally and with `--dev-unlock-campaigns` to jump directly into Egypt/Rome) and confirm subjective feel, audio balance, and the penultimate comic slide.
- **`ffmpeg` Not Installed Locally:** Could not spectrally scan `assets/audio/bgm_comic_global_opening.mp3` for a possible baked-in metallic transient around ~38–45s.
- **Minor TRELLIS 2 Detail on `rim_caesar.glb`:** Two tiny floating ribbon/tassel triangles sit near Caesar's left ear in the close-up Blender render; barely noticeable from the battle table camera.
- **Git Remote Divergence:** Local branch `feat/ch1-bw-motion-comics` is intentionally **ahead of `origin`** (Phase 2, Phase 3, and now Phase 4 committed locally only — no push, no merge to `main`).
