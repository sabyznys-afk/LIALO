# Wave H — Majestic Woodcut Craft, Lag-Free Intro/Loading & All-15 Power Card Out-Zoom Overhaul

## Overview
Wave H elevates visual craftsmanship, removes CPU frame-time bottlenecks in the studio intro and Ouroboros loading screen, unifies the cartographic woodcut aesthetic across every campaign map and comic panel, and fixes clipping/cramped framing across all 15 `SPEC_*` Power Cards.

## Implemented Pillars

### H1 — Remastered Cards & Unmistakable Class Visuals
- **Asset Remaster (`tools/remaster_cards_woodcut.py`):** Rebuilt all 32 standard cards at `540×810` RGBA from clean originals (`tools/backup_cards_orig_h1/`) with larger engraved corner ranks (`52–64px`), clean extracted hand-inked suit pips (`58px`), burin inner corner hatching, and subtle behind-ink filigree while preserving 100% of court/ace portraits.
- **Per-Class Material Craft (`shaders/card_fx.gdshader`, `shaders/card_class_halo.gdshader`, `scripts/battle_table_3d.gd`):**
  - **MAGE (`edition_id = 1`):** Arcane rune circles, glowing pulsing aura, and dual-sided outer `CardClassHalo` flame/rune quad.
  - **KNIGHT (`edition_id = 2`):** Brushed Damascus steel sheen, dual specular metal blades, beveled rim, 8 shader rivets + 4 physical 3D corner iron studs.
  - **THIEF (`edition_id = 4`):** FBM curling shadow-smoke tendrils, razor dagger glint streaks, and outer billowing `CardClassHalo` shadow smoke quad.
  - Enlarged `18px` class emblem badges (`✦ / ⚔ / ☽ / ◈`) and hover glow synchronization in `_process`.

### H2 — Unified Woodcut Maps & Living Architectural Cities
- **Unified Shader (`shaders/regional_map_woodcut.gdshader`):** Applies Sobel ink contour reinforcement, directional burin hatching, warm antique parchment grading, paper grain, and drifting mist across both 2D/2.5D regional maps (`scripts/ui/regional_map_25d.gd`) and the 3D Caribbean ocean map (`scripts/ui/pirate_ocean_map_3d.gd`).
- **Remastered Atlas & Living Cities (`tools/remaster_stredovek_map.py`, `regional_map_25d.gd`, `pirate_ocean_map_3d.gd`):** Unified `region_stredovek.png` warmth & double atlas border; added era-specific animated architectural silhouettes (`antika` pyramids/obelisks, `rim` basilicas/aqueducts, `prohibicia` art-deco spires, `stredovek` citadels), fluttering cloth banners, rising chimney smoke, flickering lanterns, a rotating woodcut compass rose, a traveling golden courier seal, ship pennants, and a sweeping Port Royal lighthouse cone.

### H3 — Hand-Drawn Woodcut Comics
- **`shaders/comic_woodcut_post.gdshader`:** Added 3×3 Sobel woodcut contour outlining, multi-tier burin crosshatching, 2.6 fps organic ink boil, and rag paper grain.
- **`scripts/ui/comic_cutscene_player.gd`:** Added double-ruled ink borders, burin border tick marks, corner clasps, ruled inner speech balloon trim, gentle idle layer parallax breathing, and richer procedural woodcut motifs.

### H4 — Pure Lag-Free Spinning-Eye Ouroboros Loading Screen
- **`shaders/ouroboros_eye_loading.gdshader` & `scripts/ui/snake_loading_screen.gd`:** Moved the rotating All-Seeing Eye, counter-rotating 5 Seals astrolabe ring, sun glory rays, and dark parchment grain into a single-pass fragment shader. Removed drifting/burning background cards and `Array.insert(0)` per-frame array shifting in favor of a fixed 36-segment pre-allocated buffer (`_seg_pos`, `_seg_dir`, `_seg_rad`) with clamped `dt <= 0.033`.

### H5 — Lag-Free Fujira Studio Intro
- **`shaders/fujira_sky_sun.gdshader` & `scripts/ui/fujira_studio_intro.gd`:** Replaced 44 per-frame CPU polygon draws in `_sky_canvas` with a single-pass GPU alpine dawn & astrolabe sky shader, tuned the 3D `SubViewport` to `960×340` `MSAA_2X`, pre-allocated foreground diamond geometry, absorbed 2 shader-warmup frames, and kept zero uppercase `LIALO` string references.

### H6 — Debug & Out-Zoom ALL 15 Power Cards
- **`scripts/cinematic_profiles.gd` & `scripts/cinematic_director.gd`:** Out-zoomed all 15 `SPEC_*` shot builders as well as rival/boss camera profiles into spacious `52°–64°` wide-angle framing with pulled-back camera positions (`pos.z` ~`1.02–2.02`), softened `fov_punch` (`-2.4` to `-4.2`), changed shot choreography drift to a gentle pull-back breathe, and clamped minimum FOV to `>= 48.0°`.
- **`scripts/battle/power_card_vfx_showcase.gd`:** Pulled back FPV preview base camera to `Vector3(0.0, 1.88, 2.08)` (`FOV 58.0°`), widened all 5 FPV camera modes to `52°–64°`, lifted `SPEC_VAMPIRE`, `SPEC_STORM`, `SPEC_PHOENIX`, and `SPEC_CHRONOS` above table clipping planes, fixed missing `visible` gating & scale-floor glitches on `SPEC_SHIELD` and `SPEC_GAMBLER`, and rescaled centerpiece props cleanly across all 15 cards.
