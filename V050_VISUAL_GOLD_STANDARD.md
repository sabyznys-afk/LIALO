# LIALO `v0.5.0` Visual Gold Standard & Asset Renaissance Benchmark

**Version:** `v0.5.0` (`Visual Renaissance`)  
**Engine & Renderer:** Godot `4.7.2.stable`, `GL Compatibility` (`OpenGL 3.3`), `1366×768` base viewport (`canvas_items`, `expand`)  
**Updated:** 2026-12-09

---

## 1. Visual Identity & Non-Negotiable Rules

1. **Central European Woodcut Renaissance:**
   - Carved dark ink contours (`#120D08`, `2–3px` primary, `1px` cross-hatching).
   - Hand-tinted muted washes over aged rag parchment (`#F0E4CB`), dark walnut UI frames (`#17110C`), and antique gold accents (`#D6A84C` / `#FFE076`).
   - Candlelit `2700K–3200K` table ambience; strictly zero plastic neon gradients, cyan/magenta glow blooms, or flat 3D clay shading.
2. **2.5D Character Cutouts (`assets/characters/25d_multi/`, 29 Rigs):**
   - Exact `768×1024` RGBA 4-layer stacks (`L1_torso.png`, `L2_head.png`, `L3_prop.png`, `glow.png`).
   - Zero protruding horizontal desk slabs, severed table-top mugs/inkwells, or bottom-edge wing artifacts.
   - Verified in [`tools/v050_phase2_character_polish.py`](tools/v050_phase2_character_polish.py) and visually inspected across `sheet_01_characters_29.jpg`.
3. **Power Cards, Relics & Shop Icons (`assets/cards/`, `assets/relics/`, `assets/shop/`):**
   - `540×810` RGBA engraved fronts/backs; `SPEC_ERA_RA..TOMMY` sealed with unique engraved Roman numerals `XVII`–`XXI` (resolving duplicate `"X"` placeholders).
   - Harmonized brass/parchment palette with dark `#120D08` ink edge definition across `shop/*`, `REL_*`, and `TRELIC_*` icons via [`tools/v050_phase4_card_relic_polish.py`](tools/v050_phase4_card_relic_polish.py).
4. **Maps & Story Comics (`assets/maps/`, `assets/story/comics/`):**
   - Warm sepia/ochre parchment parity across regional maps (`region_antika.png` balanced to `region_stredovek.png`) while preserving crisp dark ink topography.
   - Readable candlelit dark midtones on `COMIC_PROLOGUE_INTRO/p1_L0_bg.png` and `COMIC_ERA2_WIN/p3_L0_bg.png` via [`tools/v050_phase3_phase6_polish.py`](tools/v050_phase3_phase6_polish.py).
   - Confirmed unused legacy `assets/map/era_icons.png` archived to `assets/_archive/misc_legacy/`.
