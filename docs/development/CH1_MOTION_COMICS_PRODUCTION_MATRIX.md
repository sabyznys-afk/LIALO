# LIALO — Chapter 1 Black & White Motion Comics Production Matrix (Phase A)

> **Milestone:** Chapter 1 First Three Campaigns + Global Opening Cinematic  
> **Branch:** `feat/ch1-bw-motion-comics`  
> **Visual Direction:** Pure Black & White Illustrated Historical Motion Comic (black ink on white/off-white rag paper, woodcut & copperplate cross-hatching, **no sepia, no color, no gold grading**)  
> **Target Aspect & Output:** 16:9 widescreen (`1600×900` production plates + transparent RGBA layers)  
> **Image Generator:** Krea Native Browser Interface → **Nano Banana 3 Unlimited** (`count=1`, `16:9`, reference-anchored)

---

## 1. Existing Repository Audit Summary

### 1.1 Existing Comic Scenes (27 total prior to this milestone)
- **Existing layout/format:** All 27 existing scenes use 1024×1280 portrait panels (`RGB`/`RGBA` **color** woodcuts with ochre/gold/amber palettes).
- **Backup created:** Original color folders backed up under `art_src/backup_story_comics_color/`:
  - `COMIC_ERA1_INTRO` (13 PNGs, color 1024×1280)
  - `COMIC_ERA1_WIN` (14 PNGs, color 1024×1280)
  - `COMIC_ERA2_INTRO` (13 PNGs, color 1024×1280)
  - `COMIC_ERA2_WIN` (14 PNGs, color 1024×1280)
- **Preserved untouched:** `COMIC_PROLOGUE_INTRO` (Tavern prologue with Magister Theodoric — remains intact and accessible), plus Acts III–V, boss phase cut-ins, flashbacks, city comics, and epilogues (all 23 other scenes).
- **Audio audit:**
  - `sfx_comic_ink_brush.mp3`, `sfx_comic_seal_crack.mp3`, `sfx_comic_shing.mp3`, `sfx_comic_whoosh.mp3`, `sfx_comic_wooden_slam.mp3` **exist** in `assets/audio/`.
  - `bgm_comic_lore` **does NOT exist** in `assets/audio/`. Existing music cues (`bgm_campaign_map.mp3`, `bgm_era1_egypt.mp3`, `bgm_era2_rome.mp3`, etc.) are preserved; VO audio files (`assets/audio/vo/`) are not yet generated — integration hooks and EN/CS scripts are prepared instead.
- **Shaders audited:**
  - `shaders/comic_ink_reveal.gdshader` — reusable as-is (brush ink reveal edge).
  - `shaders/comic_woodcut_post.gdshader` — screen-wide legacy filter; bypassed in `CINEMATIC_16_9` monochrome mode so subtitles stay crisp.
  - `shaders/comic_puppet_sway.gdshader` — reusable for gentle top-weighted breathing/cloak sway on `L1_mid`.
  - `shaders/comic_panel_grade.gdshader` — per-layer grade shader (`u_desat`, `u_tint`, `u_sepia`, `u_contrast`, `u_shadow_lift`) — ideal for strict monochrome grading without touching UI subtitles.

### 1.2 Reusable Reference Assets Found
| Domain | Canonical Path | Dimensions / Notes |
|---|---|---|
| **Earth / Globe** | `D:\AI_PRODUCTION\LIALO\BATCH_01\05_WORLD_GLOBE\05_central_europe_globe_sample_preview.png` | Globe composition reference staged as `ref_earth_globe.png` |
| **Earth Albedo** | `assets/maps/globe_woodcut_albedo.png` | Woodcut continents texture |
| **Prehistoric Ukraine** | `assets/maps/planet_lod/tile_ukraine_steppe_albedo.png` | Desna/steppe terrain reference |
| **Egypt Map** | `assets/maps/region_antika.png`, `assets/maps/terrain_antika.png` | Nile valley & Karnak landmark reference (`ref_egypt_map.png`) |
| **Ramesses II** | `assets/story/sheets/sheet_ramesses.png`, `assets/characters/25d/antika_ramesses_body.png` | 896×1200 model sheet (`ref_ramesses.png`) |
| **Rome Map** | `assets/maps/region_rim.png`, `assets/maps/terrain_rim.png` | Rome & aqueducts/colosseum reference (`ref_rome_map.png`) |
| **Julius Caesar** | `assets/story/sheets/sheet_caesar.png`, `assets/characters/25d/rim_caesar_body.png` | 896×1200 model sheet (`ref_caesar.png`) |
| **Theodoric** | `assets/story/sheets/sheet_theodoric.png` | Canonical narrator visual reference |

---

## 2. Gold Standard Anchors (Phase B — 4 Images)

| ID | Output Source Path | Purpose / Continuity Role | Reference Used |
|---|---|---|---|
| `gold_01` | `assets/story/source/gold_standard/gold_01_earth_space.png` | Master B&W linework & Earth-from-space visual anchor | `ref_earth_globe.png` |
| `gold_02` | `assets/story/source/gold_standard/gold_02_elder_bone_carver.png` | Canonical Elder Bone-Carver design (historically grounded Mezin shaman) | — |
| `gold_03` | `assets/story/source/gold_standard/gold_03_ramesses_bw.png` | Canonical B&W Pharaoh Ramesses II design | `ref_ramesses.png` |
| `gold_04` | `assets/story/source/gold_standard/gold_04_caesar_bw.png` | Canonical B&W Gaius Julius Caesar design | `ref_caesar.png` |

---

## 3. Complete Scene & Panel Production Matrix (Phase C–G)

Total scenes in this milestone: **7** (`3` new + `4` upgraded to B&W `CINEMATIC_16_9`).  
Total panels: **33** (`8 + 7 + 2 + 6 + 2 + 6 + 2`).

### 3.1 `COMIC_GLOBAL_OPENING` (NEW — 8 Panels, Global Earth → 2027 Fracture → Prehistoric Ukraine)
| Panel | Title / Beat | Camera Motion | Selective Animation (1–3) | Weather | VO Speaker | Dur |
|---|---|---|---|---|---|---|
| `p1` | Earth floating in space | Slow zoom in `1.00 → 1.07` | `temporal_motes` subtle drift | `temporal_particles` | Theodoric | 4.2s |
| `p2` | Subtle temporal anomalies / polar ripples | Pan left→right | `aurora_veil`, `temporal_motes` | `aurora` | Theodoric | 3.8s |
| `p3` | American research facility (2027) at dusk | Slow zoom in `1.00 → 1.06` | `smoke_rise` | `bw_smoke` | Theodoric | 4.0s |
| `p4` | Experimental Time Machine ring activates | Punch zoom `1.00 → 1.12` | `carving_spark`, `temporal_motes` | `temporal_particles` | Theodoric | 4.0s |
| `p5` | Backward spacetime shockwave rings | Zoom out `1.12 → 1.00` | `temporal_motes` | `temporal_particles` | Theodoric | 4.2s |
| `p6` | Monochrome temporal particles scatter across Earth | Gentle pan | `temporal_motes` | `temporal_particles` | Theodoric | 3.8s |
| `p7` | Descent through snow clouds to Mammoth Steppe | Slow vertical tilt down | `aurora_veil` | `snow` | Theodoric | 4.0s |
| `p8` | Traveler arrives on frozen steppe near campfires | Slow zoom in `1.00 → 1.06` | `fire_flicker`, `smoke_rise` | `snow` | Theodoric | 4.5s |

### 3.2 `COMIC_PRAVEK_UA_INTRO` (NEW — 7 Panels, Campaign 01: Prehistory Ukraine, ~15,000 BC)
| Panel | Title / Beat | Camera Motion | Selective Animation (1–3) | Weather | VO Speaker | Dur |
|---|---|---|---|---|---|---|
| `p1` | Epic Mammoth Steppe establishing shot (Mezin) | Slow pan left→right | `aurora_veil` | `snow` | Theodoric | 4.0s |
| `p2` | Woolly mammoths crossing frozen ridge | Gentle track right | `mammoth_walk_silhouette` | `snow` | Theodoric | 4.2s |
| `p3` | Arrival of time-displaced traveler | Slow zoom in `1.00 → 1.08` | `temporal_motes` | `snow` | Theodoric | 3.8s |
| `p4` | Mezin mammoth-bone shelter settlement | Slow zoom in `1.00 → 1.05` | `fire_flicker`, `smoke_rise` | `snow` | Theodoric | 4.0s |
| `p5` | Elder Bone-Carver character portrait | Subtle push in `1.00 → 1.07` | `fire_flicker` | `bw_smoke` | Elder Bone-Carver | 4.4s |
| `p6` | Close-up: hands carving first bone cards | Tight zoom in `1.00 → 1.09` | `carving_spark`, `temporal_motes` | `temporal_particles` | Theodoric | 4.2s |
| `p7` | First card encounter on stretched hide | Slow zoom in `1.00 → 1.06` | `fire_flicker`, `temporal_motes` | `snow` | Elder Bone-Carver | 4.5s |

### 3.3 `COMIC_PRAVEK_UA_WIN` (NEW — 2 Panels, Campaign 01 Victory & Transition)
| Panel | Title / Beat | Camera Motion | Selective Animation (1–3) | Weather | VO Speaker | Dur |
|---|---|---|---|---|---|---|
| `p1` | Matching bone marks resonate; Elder nods | Slow zoom in `1.00 → 1.06` | `temporal_motes` | `temporal_particles` | Elder Bone-Carver | 4.0s |
| `p2` | Particles drift south toward Egyptian desert | Pan down/right | `temporal_motes` | `snow` | Theodoric | 4.2s |

### 3.4 `COMIC_ERA1_INTRO` (UPGRADE TO B&W 16:9 — 6 Panels, Campaign 02: Ancient Egypt, ~1279–1213 BC)
| Panel | Title / Beat | Camera Motion | Selective Animation (1–3) | Weather | VO Speaker | Dur |
|---|---|---|---|---|---|---|
| `p1` | Epic Nile valley & colossal temple pylons | Slow pan left→right | `nile_shimmer`, `smoke_rise` | `bw_sand` | Theodoric | 4.0s |
| `p2` | Hypostyle Hall of Karnak | Slow zoom in `1.00 → 1.07` | `fire_flicker`, `smoke_rise` | `bw_smoke` | Theodoric | 3.8s |
| `p3` | Sweeping desert dunes & sandstone obelisk | Pan right→left | `banner_wave` | `bw_sand` | Theodoric | 3.8s |
| `p4` | Pharaoh Ramesses II reveal with Solar Scribes | Slow push in `1.00 → 1.08` | `fire_flicker` | `bw_sand` | Ramesses II | 4.4s |
| `p5` | First Seal macro: the Sun Scarab | Tight zoom in `1.00 → 1.10` | `temporal_motes` | `temporal_particles` | Theodoric | 4.0s |
| `p6` | Pharaoh's limestone card-table encounter | Slow zoom in `1.00 → 1.06` | `fire_flicker`, `banner_wave` | `bw_sand` | Ramesses II | 4.5s |

### 3.5 `COMIC_ERA1_WIN` (UPGRADE TO B&W 16:9 — 2 Panels, First Seal Victory & Transition)
| Panel | Title / Beat | Camera Motion | Selective Animation (1–3) | Weather | VO Speaker | Dur |
|---|---|---|---|---|---|---|
| `p1` | Sun Scarab Seal fractures cleanly | Zoom punch `1.00 → 1.09` | `carving_spark`, `temporal_motes` | `temporal_particles` | Ramesses II | 4.2s |
| `p2` | Particles cross Mediterranean toward Rome | Slow pan left→right | `temporal_motes` | `bw_sand` | Theodoric | 4.2s |

### 3.6 `COMIC_ERA2_INTRO` (UPGRADE TO B&W 16:9 — 6 Panels, Campaign 03: Imperial Rome, 49–44 BC)
| Panel | Title / Beat | Camera Motion | Selective Animation (1–3) | Weather | VO Speaker | Dur |
|---|---|---|---|---|---|---|
| `p1` | Panoramic view of ancient Rome & aqueducts | Slow pan left→right | `smoke_rise` | `bw_smoke` | Theodoric | 4.0s |
| `p2` | Roman legion marching through triumphal arch | Subtle track right | `legion_march_distant`, `banner_wave` | `bw_smoke` | Theodoric | 4.2s |
| `p3` | Colosseum/Curia arches lit by iron braziers | Slow zoom in `1.00 → 1.06` | `fire_flicker`, `smoke_rise` | `bw_sparks` | Theodoric | 3.8s |
| `p4` | Gaius Julius Caesar reveal in Iron Curia | Slow push in `1.00 → 1.08` | `banner_wave`, `fire_flicker` | `bw_smoke` | Caesar | 4.4s |
| `p5` | Second Seal macro: the Iron Laurel | Tight zoom in `1.00 → 1.10` | `carving_spark`, `temporal_motes` | `bw_sparks` | Theodoric | 4.0s |
| `p6` | Caesar at marble table over smoky battlefield | Slow pan & zoom `1.00 → 1.06` | `horses_gallop_distant`, `smoke_rise` | `bw_sparks` | Caesar | 4.5s |

### 3.7 `COMIC_ERA2_WIN` (UPGRADE TO B&W 16:9 — 2 Panels, Second Seal Victory & Transition)
| Panel | Title / Beat | Camera Motion | Selective Animation (1–3) | Weather | VO Speaker | Dur |
|---|---|---|---|---|---|---|
| `p1` | Iron Laurel Seal shatters over cracked marble | Zoom punch `1.00 → 1.09` | `carving_spark`, `smoke_rise` | `bw_sparks` | Caesar | 4.2s |
| `p2` | Road north toward rain-swept Gothic Prague | Slow pan upward | `smoke_rise` | `rain` | Theodoric | 4.2s |

---

## 4. Legacy ID & Save Compatibility Mapping

| Campaign Era ID | Intro Scene ID | Win Scene ID | Notes |
|---|---|---|---|
| *(Global Intro)* | `COMIC_GLOBAL_OPENING` | — | Plays once before campaign entry; `COMIC_PROLOGUE_INTRO` preserved |
| `pravek_ua` | `COMIC_PRAVEK_UA_INTRO` | `COMIC_PRAVEK_UA_WIN` | New prehistoric Ukraine campaign slot (Order 0) |
| `antika` | `COMIC_ERA1_INTRO` | `COMIC_ERA1_WIN` | Existing IDs preserved (Order 1) |
| `rim` | `COMIC_ERA2_INTRO` | `COMIC_ERA2_WIN` | Existing IDs preserved (Order 2) |
| `stredovek` | `COMIC_ERA3_INTRO` | `COMIC_ERA3_WIN` | Unchanged legacy color comic (Order 3) |
| `objavy` | `COMIC_ERA4_INTRO` | `COMIC_ERA4_WIN` | Unchanged legacy color comic (Order 4) |
| `prohibicia` | `COMIC_ERA5_INTRO` | `COMIC_EPILOGUE_FINALE` | Unchanged legacy color comic (Order 5) |
