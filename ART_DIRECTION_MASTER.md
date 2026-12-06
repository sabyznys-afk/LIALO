# LIALO v0.4.3 — Visual Style Bible & Art Direction Master

## 1. Visual Pillar
LIALO combines **hand-drawn Central European woodcut inkwork**, **warm candlelit parchment wash**, and **tactile 3D tabletop craft** in a restrained, legible fantasy-historical presentation.

---

## 2. Core Design Specifications (11 Master Rules)

### 1. Color Palettes (`scripts/ui/lialo_theme.gd`)
| Token | Role | Hex / RGB Basis |
| :--- | :--- | :--- |
| Deep Walnut Panel | Modal & HUD backing | `BG_WALNUT` / `BG_WALNUT_DEEP` (`#17110C` / `#0F0B08`) |
| Illuminated Gold Ink | Primary headers, active borders | `TEXT_GOLD` / `BORDER_GOLD` (`#FFE076` / `#D6A84C`) |
| Warm Aged Parchment | Cards, Codex pages, captions | `TEXT_IVORY` (`#F0E4CB`), subtle muted brown wash |
| Ink Linework | Silhouettes, woodcut hatches | `#120D08` (outer contours `2–3px`), warm sepia hatching |
| Class Accents | Knight / Mage / Thief / Merchant | Steel `#ADBACA`, Indigo `#7570C2`, Jade `#479475`, Bullion `#D6A642` |
| Era Lighting Tints | Progression atmosphere across 5 Acts | Nile Amber (`#D8A95B`) → Roman Crimson (`#A94238`) → Bohemian Hearth (`#C98C4E`) → Salt-Spray Slate (`#5E808A`) → Noir Brass (`#8D7344`) |

### 2. Ink & Outline Thickness
- **Character & Card Primary Contours:** Crisp `2–3px` outer silhouette weight in deep ink (`#120D08`).
- **Interior Cross-Hatching:** Fine `1px` parallel/hatching lines clustered strictly on shadow planes and fabric folds.
- **UI Containers:** Precision `1px`–`2px` bronze/gold mitered borders with subtle dark inner bevels; zero neon glows.

### 3. Illustration Style
- Central European woodcut engraving fused with muted, hand-tinted watercolor/parchment washes.
- Visible tactile tooth on paper/stone surfaces without photorealistic plastic smoothness.

### 4. Shading Principles
- Form is sculpted via directional woodcut hatching plus layered warm sepia/umber washes (`multiply` feel).
- Never use smooth airbrushed gradients or glossy spherical plastic specular highlights on 2D art.

### 5. Material Treatment
- Aged rag paper (`SPEC_*` and suit cards), carved dark walnut (lobby & UI trays), hammered brass/gold leaf medallions (Power Cards & Chalice), wax seals, and coarse woven linen/wool garments.

### 6. Lighting
- Primary key light evokes tavern hearth and beeswax candlelight (`2700K–3200K` warm amber falloff).
- Cool moonlit/indigo fill and rim separation reserved strictly for deep-chamber encounters and Act VI thresholds.

### 7. Character Proportions
- Grounded heroic-historical human proportions (`7–7.5` heads tall) with plausible shoulder/skull ratios.
- **Clean Alpha Silhouettes for 2.5D Portraits (`768x1024` RGBA):** Busts sitting behind the 3D tavern table must never include protruding horizontal "desk horizon wings" extending left or right into empty alpha space.

### 8. Facial Design
- Expressive etched brows, clear directional eye catchlights, period-authentic wrinkles, facial hair, and headgear.
- Reject distorted extra digits, uncanny glossy symmetry, and unreadable pupil artifacts.

### 9. Environmental Illustration Style
- Architectural woodcut perspective (`region_*.png`, `menu_bg*.png`) with grounded masonry, beams, and banners.
- **No Unreadable Faux-Text / AI Gibberish:** Any stone lintel, signboard, map cartouche, or held scroll must carry intentional legible lettering, neutral woodcut rules, or clean ink hatchwork — never garbled glyph hallucinations.

### 10. Background Depth
- Clear 3-plane visual hierarchy:
  1. **Foreground:** High-contrast tabletop cards, relics, and crisp active hand affordances.
  2. **Mid-Plane:** 2.5D opponent rig & table edge under warm key lighting.
  3. **Background:** Lower-contrast, atmospheric tavern walls or historical backdrop so HUD text stays effortless to read.

### 11. UI Visual Language
- `LialoTheme` walnut/gold frames paired with `LialoDisplay` + `LialoBody` typography (`LialoTheme.refresh_font_fallbacks`), `LialoIcons` vector/woodcut iconography, `UiMotion` subtle non-blocking transitions (respecting `Reduced Motion`), and progressive tutorial HUD disclosure.

---

## 3. Production Framing & Symmetric Card Rules
1. **Symmetric Card Ornamentation (`540x810` RGBA):** Corner ornaments and inner double-rule borders on `SPEC_*.png` Power Cards must remain balanced and free of off-model corner twigs/specks.
2. **Legible Spatial Hierarchy:** Combat bark banners sit top-center away from left/right score & chalice clusters; tutorial callouts disclose HUD pills progressively so first-time players focus only on active affordances.

---

## 4. Ranked Asset Category Audit & v0.4.3 Actions

| Priority | Category | Asset Count / Spec | Inspected Samples | Verdict & Actions Taken in v0.4.3 | Deferred to v0.5.0 |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **P1 (Fixed)** | **Regional Campaign Maps** | `assets/maps/` (`1376x768` RGB, 5 Era Maps) | `region_antika.png`, `region_rim.png`, `region_stredovek.png`, `region_objavy.png`, `region_prohibicia.png` | 4/5 clean ink engravings; **Cleaned** Abu Simbel lintel `"umuuenes"` AI gibberish on `region_antika.png` | Interactive animated harbor water/weather overlays |
| **P1 (Fixed)** | **Main Lobby Backdrops** | `assets/lobby/` (`1376x768` RGB) | `menu_bg_stredovek.png`, `menu_bg.png` | **Cleaned** stray stone `"10480"` digits (`menu_bg_stredovek.png`) and `"Tou Weicpting Goflfe"` tavern door signboard (`menu_bg.png`) | Repainting floating fantasy cards in `menu_bg.png` into pure candlelit parchment style |
| **P1 (Fixed)** | **2.5D Expansion Characters** | `assets/characters/25d/` (`768x1024` RGBA, 16 files / 8 bosses) | `exp_unnamed_scribe_body.png`, `exp_ptolemos_body.png`, `exp_vaelen_body.png`, `exp_*` | Crisp woodcut shading & lighting; **Cleaned** protruding desk horizon wings on `exp_unnamed_scribe_body`, `exp_ptolemos_body`, `exp_vaelen_body` & removed upside-down scroll gibberish on `exp_unnamed_scribe_body` | Full bust silhouette re-paint / multi-frame pose sprites |
| **P1 (Fixed)** | **Suit & Royal Cards** | `assets/cards/` (`540x810` RGBA, 53 PNGs) | Standard suits + `SPEC_ORACLE.png`, `SPEC_*` | Strong woodcut cohesion; **Cleaned** stray top-left twig fragment on `SPEC_ORACLE.png` via symmetric corner/border restoration | Optional foil shader normal maps across base ranks |
| **P2 (Good)** | **UI Icons & Badges** | `assets/ui/` | `UiMotion`, Deck Builder, Tutorial Academy | Consistent 1px/2px bronze/gold iconography (`LialoIcons`) | High-DPI vector SVG upgrade for 4K displays |
| **P2 (Good)** | **Motion Comics** | `assets/story/` (342 PNGs) | `ComicCutscenePlayer` (`verify_i18n_ui`, `verify_story_comics`) | Well-centered folio framing (`1366x768+`); zero overlap verified | Per-panel multi-layer parallax pass |

---

## 5. Deferred `v0.5.0` Full Graphical Overhaul Roadmap
1. **Tavern & Lobby Hero Repaint (`menu_bg.png`):** Replace stylized floating multicolor spell cards with grounded candlelit parchment cards matching in-match `SPEC_*` woodcuts.
2. **2.5D Boss Multi-Frame Expressive Rigs:** Add subtle anticipation/reaction upper-body frames for expansion bosses and Era Seal Guardians.
3. **4K Vector Iconography Pass (`LialoIcons`):** Upgrade raster UI badges to crisp signed-distance/SVG icons at `3840x2160`.
4. **Card Surface Normal & Foil Pass:** Subtle paper-grain bump and gilt-edge catchlight shaders across unlocked Power Cards.
