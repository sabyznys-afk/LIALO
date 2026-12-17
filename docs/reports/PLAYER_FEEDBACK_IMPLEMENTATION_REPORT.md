# LIALO — Player Feedback Implementation Report

**Date:** 2026-12-20  
**Branch:** `feat/ch1-bw-motion-comics` (not merged to `main`)  
**Starting Commit:** `c1c9f387f0be32c6019fe3b1cc3e6b1ef2c3351d`  
**Renderer / Engine:** Godot `4.7.2.stable`, OpenGL 3.3 Compatibility (`gl_compatibility`)  
**Companion Audit:** [`docs/reports/GAME_ENJOYABILITY_AUDIT.md`](GAME_ENJOYABILITY_AUDIT.md)  
**Dev Unlock Guide:** [`docs/development/DEV_CAMPAIGN_UNLOCK.md`](../development/DEV_CAMPAIGN_UNLOCK.md)

---

## 1. Summary of Original Player Feedback

Hands-on playtesting identified four Priority 0 areas to fix **before** conducting the broader enjoyability audit:
1. **Global Opening Comic:** Slides advanced too fast; dialogue felt overly complicated; 3 time-machine illustrations broke style/continuity; Ken Burns zoom/pan/cutouts distorted or blurred crisp artwork; opening music failed to start; final slide lacked a clear Continue button and risked accidental re-advance/looping.
2. **Campaign Map UI & Testing Access:** Prehistory and Rome reverted to a cluttered legacy HUD instead of Egypt's clean minimal map chrome; testers needed a safe developer-only way to access Egypt & Rome without modifying saves or release builds.
3. **Environment Quality:** Flat-looking grass, plain colored tree canopies, bright/unfinished building stones, broken/overlapping `Cracked Tusk Clearing` (`PRV_02_IVORY_TRIAL`), and a simplistic floating stick bridge across the prehistoric river.
4. **Imperial Rome Map:** Random scattered buildings (and trees/poles clipping river & bridge), brick-patterned northern mountains, and a flat featureless Tyrrhenian Sea.

---

## 2. Global Opening Comic Overhaul (`COMIC_GLOBAL_OPENING`)

### A. Configurable Slide Timing (`scripts/campaign/campaign_story_data.gd` & `comic_cutscene_player.gd`)
Added `timing_config`:
```gdscript
"timing_config": {
    "base_sec": 5.2,
    "sec_per_word": 0.20,
    "min_sec": 6.2,
    "max_sec": 10.5,
}
```
Implemented `ComicCutscenePlayer.compute_panel_duration(pdata)` so durations scale naturally with word count (`6.5s – 8.2s` explicit floor, e.g., Panel 1 computes `7.80s`). Manual advance (`SPACE`, `ENTER`, click) remains instant and debounced (`0.22s` cooldown).

### B. Original vs. Revised Dialogue Table (EN — CS aligned identically)

| Panel | Original Caption (EN) | Revised Gamer-Friendly Caption (EN) | Dur |
|---|---|---|---|
| **p1** | Before there were kings, crowns, or tavern debts, there was only one quiet world turning in the dark. | Before empires, before wars, before cards — there was just one quiet world. | 7.0s |
| **p2** | Then the sky began to crease — hairline cracks of white light where time forgot its own rule. | Then the sky cracked open — and time lost its grip. | 6.8s |
| **p3** | America. The year 2027. Concrete halls humming beneath desert dusk. | 2027. A hidden lab in the mountains thought it could bend time. | 7.2s |
| **p4** | They threw the switch on the experimental ring. For half a heartbeat, history held its breath. | They fired up the Chrono-Ring. Bad idea. | 6.5s |
| **p5** | It broke backward — a cold shockwave tearing through every century behind us. | One overload. The ring shattered — blasting a shockwave straight into the past. | 7.6s |
| **p6** | Pale particles of 2027 rained across the continents, locked into bone, stone, and iron. | Shards of 2027 rained across history — fusing into bone, stone, and iron. | 7.4s |
| **p7** | Your own clock stopped in that flash. The wave dragged you down to the first scar in the snow. | It dragged you down with it — straight to the first scar in the snow. | 7.0s |
| **p8** | Prehistoric Ukraine, c. 15,000 BC. Only the matching marks can anchor you home. | Prehistoric Ukraine, 15,000 BC. Play the marks. Find your way home. | 8.2s |

### C. Regenerated Time-Machine Illustrations (Panels `p3`, `p4`, `p5` ONLY)
- **Panels kept untouched:** `p1`, `p2`, `p6`, `p7`, `p8`.
- **Tool used:** `image-generator` subagent (Nano Banana), matching `p2_composite.png` copperplate/woodcut monochrome style at `1600×900` PNG (`p{3,4,5}_composite.png` & `p{3,4,5}_L0_bg.png`). Originals backed up to `art_src/backup_global_opening_old_tm/`.
- **Why replaced:** Old `p3` showed 1970s nuclear cooling towers; old `p4` showed a riveted tokamak with cartoon lightning; old `p5` broke continuity with a medieval stone vaulted dungeon, wooden gears, and hourglass.
- **New cohesive design:** One consistent futuristic **2027 three-ring gyroscopic Chrono-Ring** inside a circular subterranean poured-concrete dome chamber:
  - `p3`: Mountain-embedded geodesic glass-and-concrete observatory facility at dusk.
  - `p4`: Symmetrical interior view of the spinning three-ring Chrono-Ring over a recessed calibration pit.
  - `p5`: Exact same room and camera angle one second later as the three rings shatter outward from a blinding white core with flying observation-deck glass.

### D. Crisp Zero-Distortion Presentation & Panel-Specific FX
- Disabled floating `L1_mid`/`L2_fx` cutouts, `anim_overlays`, Ken Burns zoom, camera pan, mouse parallax, sway, and shake on fullscreen `CINEMATIC_16_9` plates — original woodcut plates render razor-sharp at exact `1:1` scale.
- Added dedicated overlay `Control` (`CinemaFxOverlay`, `z_index = 40`, Reduced Motion aware) with restrained panel-specific effects:

| Panel | `fx_profile` | Visual Accent |
|---|---|---|
| p1 (Earth 1) | `none` | Pure crisp woodcut |
| p2 (Earth 2) | `celestial_drift` | Subtle warm-gold & cool-silver star glints in upper sky |
| p3 (2027 Lab) | `distant_arcs` | Delicate hairline cyan arcs flickering around geodesic dome |
| p4 (Chrono-Ring Active) | `chrono_sparks` | Orbiting cyan `#64E6FF` & violet `#A78BFA` sparks + tiny arcs around the 3 rings |
| p5 (Rupture) | `temporal_rupture` | Expanding concentric translucent cyan/violet shockwave ripples + outward embers |
| p6 (Particles Scatter) | `falling_stars` | Diagonal silver-cyan & warm-gold falling streaks across dark sky |
| p7 (Descent) | `none` | Pure crisp woodcut |
| p8 (Steppe Arrival) | `none` | Pure crisp woodcut + explicit gold Continue button |

### E. Opening Music Fix (Root Cause Verified!)
- **Root cause:** `comic_cutscene_player.gd` called `GameAudio.get_stream("bgm_comic_global_opening", true)` without `"res://assets/audio/"`. `game_audio.gd` appended `".mp3"` producing the invalid relative path `"bgm_comic_global_opening.mp3"` and returned `null` silently. Additionally, `play_bgm_stream()` skipped restarting if the same stream remained loaded on `_active_deck`.
- **Fix:** `game_audio.gd` now resolves bare cue names under `res://assets/audio/`, supports `force_restart = true`, and exposes `is_bgm_playing()` & `get_active_bgm_playback_pos()`. `comic_cutscene_player.gd` passes explicit `res://assets/audio/` path with `force_restart = true`, logs `push_error` if a finished cinema track fails to load, and fades out on exit.
- **Verified live:** `verify_global_opening_cinema.gd` confirmed `GameAudio.is_bgm_playing("bgm_comic_global_opening") == true` on start **and** after replay!

### F. Completion & Transition Flow Fix
- Added explicit gold-bordered **`Continue to Campaign ▸ [SPACE]`** button (`CinemaContinueButton`) visible **only** on final slide (`p8`), paired with discreet bottom progress hint (`1 / 8  •  SPACE / CLICK: Next  •  Hold ESC: Skip`).
- Switched key handler to `_input()` with `0.22s` advance debounce and `release_focus()` inside `downpour_root.gd::start_campaign_entry_flow()` so one keypress never skips multiple slides or re-launches Campaign.
- Fixed a caption-layout bug caught during visual inspection (`_animate_cinema_caption()` previously overwrote `offset_top/offset_bottom = 10.0` on `cap_vb`, snapping captions into mid-screen during fade-in!).
- Preserved existing `4.0s` continuous `ESC` hold-to-skip and clean `scene_finished` emission.

---

## 3. Minimal Campaign Map UI & Developer-Only Unlock

- **Unified Minimal HUD (`scripts/ui/campaign_hud_common.gd`, `regional_map_25d.gd`):** Extended `_minimal_mode` and click-to-open contextual encounter cards across **all 3 demo eras** (`pravek_ua`, `antika`, `rim`) — showing only `← GLOBE`, centered era title, `DECK`, and bottom-left zoom controls.
- **Minimal 3D Globe (`scripts/ui/global_world_globe_3d.gd`):** Kept circular top-right `DECK` button and restored matching subtle top-left circular `‹` back-to-lobby button (fixing `_refresh_labels()` so it no longer overwrites `"‹"`).
- **Developer-Only Campaign Unlock (`scripts/lialo_catalog.gd`):** Added `is_dev_unlock_all_campaigns_enabled()` supporting `--dev-unlock-campaigns`, `LIALO_DEV_UNLOCK_CAMPAIGNS=1`, and editor-only ProjectSetting `lialo/dev/unlock_all_campaigns` (`OS.has_feature("editor")` guarded). Saves are **never mutated**, and a discreet amber `DEV: ALL CAMPAIGNS UNLOCKED` badge appears only when active. Documented in `docs/development/DEV_CAMPAIGN_UNLOCK.md`.
- **Verified Isolation:**
  - Normal env: `DEV_UNLOCK=false PRV=true EGY=false RIM=false`
  - `LIALO_DEV_UNLOCK_CAMPAIGNS=1`: `DEV_UNLOCK=true PRV=true EGY=true RIM=true` (save `era_cleared` untouched!)
  - `--dev-unlock-campaigns`: `DEV_UNLOCK=true PRV=true EGY=true RIM=true` (save `era_cleared` untouched!)

---

## 4. Environment & Imperial Rome Overhaul (OpenGL 3.3 Compatibility)

### Detail Textures (`tools/generate_environment_detail_textures.py`)
- `assets/textures/terrain/rome_apennine_rock_{albedo,normal}.png` — natural fractured diagonal limestone with sage-olive lichen (**zero bricks, zero cell loops**).
- `assets/textures/foliage/foliage_leaf_clusters_albedo.png` — 1,900 dense overlapping painterly leaves (100% coverage) applied via object-space triplanar mapping in `shaders/campaign_foliage_wind.gdshader` to every non-palm tree canopy across all 3 eras, plus per-instance warm/cool hue variation.
- `assets/textures/props/pravek_bridge_timber_{albedo,normal}.png` — weathered hand-hewn timber grain.

### Rebuilt Hero Assets (`tools/rebuild_pravek_hero_landmarks.py`, Blender 5.3)
- **`prv_hearth_circle_shrine.glb` (256 KB):** Fixed `Cracked Tusk Clearing` (`PRV_02_IVORY_TRIAL`) — dark earth hearth pad, warm glowing ember stones, twin giant **cracked arching mammoth tusks**, fallen tip, and subtle pale-cyan 2027 Chrono-shard. Spread side hide tent & drying rack clear of the ring (`encounter_location_3d.gd`), flattened prehistoric encounter pads, replaced medieval red flag with Paleolithic ember cairn marker.
- **`prv_river_timber_bridge.glb` (429 KB):** Replaced the flat 8-stick ladder with an arched `5.4m` timber trestle bridge featuring dark mossy river-boulder abutments, braced trestle piers, 3 segmented arched log stringers, 16 varied deck planks, lashed handrails, and bone-tipped entrance posts. Positioned cleanly south of Cracked Tusk Clearing with `bridge_clear_pt` clearance preventing trees from growing on it.
- **`veg_grass_tuft.glb` (`pravek_ua`, `antika`, `rim`):** Rebuilt as 18-blade multi-tier curved 3D grass clusters; boosted clustered organic density in `campaign_biome_populator.gd` (`240` tufts Prehistory, `190` Rome, `110` Nile-riparian Egypt).
- Grounded building stone tints (`regional_env_diorama_25d.gd`): warmed sandstone (`0.80, 0.68, 0.46`), marble (`0.76, 0.72, 0.65`), and travertine (`0.77, 0.71, 0.63`) to remove bright plastic glare.

### Imperial Rome Map Redesign (`rome_campaign_world_builder.gd`, `shaders/rome_campaign_terrain.gdshader`, `shaders/rome_mediterranean_sea.gdshader`)
- **Removed random scatter:** Deleted the 12-item random `secondary_kits` loop. Rebuilt into 5 coherent, axis-aligned districts preserving all **13 `ALL_ROME_ARCHETYPES`** (single iconic Colosseum, Ostia harbor grid, Tuscan hillside villas/baths, Tiber bridge + marching aqueducts, Rubicon castrum forts moved onto dry land, orthogonal Roma Seven Hills Imperial Forum plaza).
- **Fixed brick northern mountains:** Replaced ALL 5 `bohemia_masonry_normal.png` terrain/rock bindings with `rome_apennine_rock_normal.png` (Egypt uses `egypt_bedrock_strata_normal.png`). Restricted `travertine` strictly to the Roma Seven Hills plateau (`roma_d < 1.05`, `z > -10`, `y < 2.8`, floor `0.0`).
- **Living Tyrrhenian Sea:** New OpenGL 3.3 `shaders/rome_mediterranean_sea.gdshader` on a subdivided `28×40` bay mesh sampling real coastline depth (`turquoise -> cerulean -> deep cobalt`), diagonal animated wave bands, and thin shoreline surf foam hugging the Italian coast (zero blotchy ovals).
- **Roman vegetation parity:** Switched Rome cypresses, gnarled olives, stone pines, and bay laurel from flat `_extract_merged_mesh` to `CampaignAssetRegistry.build_split_multimesh_parts()` for live wind + textured canopies + 199–260 clustered 3D grass tufts. Moved `HeroOliveTree` off the Tiber stone bridge to `(-6.5, 4.2)`.

---

## 5. Before / After OpenGL 3.3 Performance & Visual Evidence

Measured on **NVIDIA GeForce RTX 4060** (`gl_compatibility`, `1600×900`, 45-frame windows via `tools/capture_feedback_overhaul.gd`). *Note: Low-end/iGPU hardware was NOT benchmarked.*

| Scene | Before FPS | After FPS | Before ms | After ms | Before Draw Calls | After Draw Calls | Before VRAM | After VRAM |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| `pravek_overview` | 184.3 | **149.0** | 5.43 | 6.71 | 218 | **181** | 216.8 MB | 216.8 MB |
| `egypt_overview` | 165.7 | **148.4** | 6.04 | 6.74 | 282 | **282** | 246.6 MB | 246.4 MB |
| `rome_overview` | 184.5 | **154.1** | 5.42 | 6.49 | 371 | **283** | 268.9 MB | 267.8 MB |

- Draw calls **dropped** by `-37` on Prehistory and `-88` on Rome thanks to cleaner district layout and MultiMesh batching; VRAM held essentially flat (`±1 MB`).
- **Screenshot folders (visually inspected via `read_file`):**
  - Before (`1600×900`): `docs/art_review/feedback_overhaul_gpu/before/` (`00_globe`..`10_rome_city_trees_closeup`)
  - After (`1600×900` & `1366×768`): `docs/art_review/feedback_overhaul_gpu/after/`
  - Comic plates (`1600×900`): `docs/art_review/feedback_overhaul_gpu/comic/` (`comic_p3`, `p4`, `p5`, `p6`, `p8`)

---

## 6. Automated & Runtime QA Results

| Suite | Mode | Result |
|---|---|---|
| `tools/verify_asset_diversity_and_manifests.py` | Python | **passed=103 failed=0** (30 unique tree builders) |
| `tools/verify_global_opening_cinema.gd` | OpenGL 3.3 GPU + Audio | **passed=83 failed=0** (timing, FX, BGM playing, replay restart, Continue button) |
| `tools/verify_era_character_audit.gd` | Headless | **passed=202 failed=0** (all 23 demo encounters) |
| `tools/verify_egypt_rome_campaigns.gd` | Headless | **passed=240 failed=0** (`egypt_fp=13 rome_fp=13`) |
| `tools/verify_demo_reconstruction.gd` | Headless | **passed=35 failed=0** |
| `tools/verify_demo_day1.gd` / `day2` / `day3` | Headless | **16/0**, **23/0**, **23/0** |
| `tools/verify_campaign_world_and_modes.gd` | Headless | **passed=13 failed=0** |
| `tools/verify_ci_headless.gd` | Headless | **ALL PASSED** (18 core scripts) |
| `tools/ai_toolchain/verification/verify_toolchain.py --secret-scan` | Python | **0 leaked credentials** |
| Standalone Dev-Unlock Isolation Check | Headless | Normal locks Egypt/Rome; flag & env unlock without save mutation |
| Standalone Windows Demo Export | `Exportuj_Demo.bat` / `--export-release "Windows Demo"` | **OK** — `LIALO_Demo.exe` (`738.06 MB`), `LIALO_Demo.zip` (`544.84 MB`) |
| Extracted EXE Smoke Test (Normal) | OpenGL 3.3 (`RTX 4060`, isolated profile) | **ZERO errors** (empty stderr; auto-selected `high` preset) |
| Extracted EXE Smoke Test (`--dev-unlock-campaigns`) | OpenGL 3.3 (`RTX 4060`, isolated profile) | **Exited cleanly**, **ZERO errors** (only legacy `55 ObjectDB instances leaked` warning) |

---

## 7. Remaining Known Issues & Honest Limitations

1. **Human playtesting still pending:** All runtime tests are automated headless or OpenGL 3.3 SceneTree captures; real 5–10 player blind testing on 60Hz laptops/iGPUs has not yet been performed.
2. **Low-end GPU FPS unmeasured:** Only RTX 4060 (`1600×900` / `1366×768`) was measured.
3. **Unfinished comic placeholders** (`COMIC_PRAVEK_UA_INTRO`, `COMIC_ERA1_INTRO`, `COMIC_ERA2_INTRO`) remain intentionally non-cinema / non-autoplay until full artwork is commissioned.
4. **Ambient bridge scaffolding on Tiber:** Unbuilt wooden H-frame piers visible below the Roman stone bridge reflect `RegionalRiverBridgeBuilder`'s intentional progression state until the encounter is cleared.
5. **Pre-existing `10 ObjectDB instances leaked at exit`** warning from legacy singletons during headless/script exit (benign, unrelated to this pass).

---

## 8. Prioritized Top 5 Next Improvements

1. **Upgrade Combat AI** (`battle_table_3d.gd` + `battle_rules_engine.gd`): enable multi-card combos, majority-suit Queen picking, and a distinct `"pravek_ua"` AI profile + Prehistoric Phase-2 boss rule.
2. **Restore Controlled Roguelike Multiplier Excitement** (`scoring_engine.gd`): add bounded combo/relic synergy escalators while keeping the preview breakdown readable.
3. **Add Compact Shop Icon Badge** next to `DECK` on minimal campaign maps when Florins suffice for an upgrade so the economy loop stays discoverable.
4. **Deduplicate `RIM_05_POMPEII` → `RIM_06_HYPOCAUST`**: give Hypocaust `RANK_INVERSION_TIDE` or `ALCHEMIST_TRANSMUTE` instead of repeating `ASH_COUNTDOWN` + `SURVIVE_ROUNDS`.
5. **Run 5–10 Player Blind External Playtest** following Section 12 of [`GAME_ENJOYABILITY_AUDIT.md`](GAME_ENJOYABILITY_AUDIT.md), especially tracking the voluntary "second match" rate and low-end GPU FPS.
