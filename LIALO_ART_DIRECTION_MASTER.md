# LIALO — Art Direction Master (v0.5.0 Art Renaissance)

**Status:** READY FOR REVIEW (human art-director sign-off pending)
**Supersedes for production use:** extends [`ART_DIRECTION_MASTER.md`](ART_DIRECTION_MASTER.md) (v0.4.3 style bible). Where the two differ, this document wins.
**Branch:** `art/v0.5.0-art-renaissance` (worktree `D:\downpour-godot-art`)

---

## 1. Identity in one sentence

LIALO is **a candlelit Central European woodcut printed on aged rag paper**: carved walnut-ink contours, hand-tinted muted washes, antique gold leaf, and a tabletop you could touch. Every era keeps that printmaker's hand; only the wash, light and props change.

Three tests for any new asset:

1. **Could it be a hand-coloured print?** Ink contour, visible tooth, no airbrushed gradients, no plastic gloss, no neon.
2. **Does it sit in candlelight?** Lights are warm parchment (`#F0E4CB`), never pure white; shadows are walnut ink (`#120D08`), never pure black.
3. **Does the era still read?** The era's accent wash and props, not a different drawing style, carry the difference.

---

## 2. Palette

### 2.1 Core (all eras) — tokens live in `scripts/ui/lialo_theme.gd`

| Role | Hex | Use |
| :--- | :--- | :--- |
| Walnut ink | `#120D08` | Contours, panel borders, deepest shadows. Never `#000`. |
| Deep walnut | `#0F0B08` / `#17110C` | Modals, HUD trays |
| Rag parchment | `#F0E4CB` | Lights, captions, card stock, comic page |
| Page parchment | `#E3D1B0` | Comic page ground (`Color(0.89, 0.82, 0.69)`) |
| Antique gold | `#D6A84C` | Borders, rules |
| Illuminated gold | `#FFE076` | Headers, active states only |
| Oxblood | `#782F17` | Speaker nameplates on parchment, seals |

### 2.2 Era washes (secondary palettes)

| Era | Accent wash | Light | Signature materials |
| :--- | :--- | :--- | :--- |
| I Antika (Egypt) | Nile amber `#D8A95B` | Low sun through dust | Sandstone, lapis collar, beaten gold |
| II Rím (Rome) | Roman crimson `#A94238` | Torch on marble | Red marble, lorica steel, wool toga |
| III Stredovek (Bohemia) | Bohemian hearth `#C98C4E` | Hearth + beeswax | Fur, brocade, gilt, oak |
| IV Objavy (Caribbean) | Salt-spray slate `#5E808A` | Storm grey + lantern | Tarred wood, brass, sea-worn leather |
| V Prohibícia (Chicago) | Noir brass `#8D7344` | Bare bulb, rain-glass | Pinstripe wool, nickel, bakelite |
| VI Threshold | Lantern teal `#80CCC8` (muted) | Moon + Theodoric's lantern | Smoked glass, ash |

Era washes are **accents**: border keylines, comic panel keylines, rim lights, glow maps. They never replace the ink/parchment base.

### 2.3 Banned

Pure white highlights, `#000` shadows, saturated cyan/purple/magenta glows, rainbow gradients, glossy specular blobs on 2D art, emissive "LED" dots on hands or jewellery.

---

## 3. Typography

| Face | File | Use | Sizes at 1366×768 base (`canvas_items` stretch scales up) |
| :--- | :--- | :--- | :--- |
| LialoDisplay | `assets/fonts/LialoDisplay.ttf` | Titles, act pills, speaker nameplates, buttons | Title 22 (26 large), nameplate 12, button 12–14 |
| LialoBody | `assets/fonts/LialoBody.ttf` | Dialogue, captions, descriptions | **Dialogue 15 (18 large), caption 14 (17 large)**; never below 13 for reading text |

Rules: reading text is LialoBody, dark ink on parchment or parchment on walnut, contrast ≥ 7:1. Display caps only for short labels (≤ 4 words). No outlines on body text; 3–5 px outlines only on display text over art.

---

## 4. Illustration and character design language

### 4.1 Rendering

- Outer contour 2–3 px walnut ink at 768×1024; interior hatching 1 px on shadow planes and fabric folds only.
- Washes are flat-ish and slightly mottled (printed tooth); midtones carry the colour, lights are warm parchment.
- Lower body settles into shadow toward the table line (rigs sit behind a real 3D table).

### 4.2 Measured tone targets for 2.5D rigs (opaque pixels of `L1_torso.png`)

Derived from the 20 core campaign rigs; enforced for the expansion rigs by `tools/v050_character_harmonize.py`.

| Metric | Core range | Target |
| :--- | :--- | :--- |
| Mean luminance | 0.15–0.39 (median ≈ 0.24) | 0.20–0.28 |
| 90th-percentile luminance | 0.41–0.87 (median ≈ 0.57) | ≤ 0.62 |
| Mean saturation | 0.20–0.49 (median ≈ 0.32) | ≤ 0.44, ideally ≈ 0.33 |

### 4.3 Character design

- **Silhouette first.** Each rig must be identifiable as a black shape: headgear (nemes, laurel, crown, tricorn, fedora, hood) is the primary differentiator and must not repeat inside an era.
- **One signature prop per character**, held in the hands at chest height (ankh, scroll, khopesh, orb, purse, spyglass, tommy gun, ledger). Props may glow only if the story says they are magical (scarab, lantern, alchemical flask); jewellery never glows.
- **Faces:** etched brows, a directional catch-light, period facial hair; 3/4 or frontal, eyes level with the player's eye line.
- **Proportions:** grounded heroic-historical, head ≈ 1/3 of visible bust height, shoulders at 55–70 % of canvas width.
- **Canvas:** 768×1024 RGBA, 4 layers (`L1_torso`, `L2_head`, `L3_prop`, `glow`), no desk slab extending sideways into alpha.

### 4.4 Consistency across representations

A character's rig layers are the **source of truth**. Comic `L1_mid` cut-outs, codex portraits and future victory/defeat art must be cut from or painted over the same rig art (same face, palette, headgear, signature prop). Any re-grade applies one transform to all of a character's layers together.

---

## 5. Comic visual language

The comic is LIALO's storytelling signature: **a printed folio page**, not floating cards.

| Element | Standard (implemented in `scripts/ui/comic_cutscene_player.gd`) |
| :--- | :--- |
| Page | Parchment `#E3D1B0`, 5 px walnut-ink border; battle cut-ins use a walnut page with era-accent border |
| Gutters | 14 px, even; panels settle square (0°). Only `MID_BATTLE_CUTIN` keeps a ±1.2° kick |
| Panel frame | 4 px walnut ink, 2 px corner radius, soft 3/4 px print shadow, one 1 px era-accent keyline inside. No rivets, ticks or corner dots |
| Reading order | **Narration box at the top of the panel → art → dialogue balloon at the foot** |
| Narration box | Parchment, ink border with 3 px bottom rule, LialoBody 14 |
| Balloon | Superellipse, 3 px ink stroke, tail toward the speaker; **speaker nameplate** in LialoDisplay caps (oxblood on parchment, smoked teal for Theodoric, gold for shouts) above the line; dialogue in curly quotes, LialoBody 15; height fits the wrapped text |
| Balloon styles | `normal` parchment; `ghost` (Theodoric) smoked-glass teal `#111B1C` with `#80CCC8` stroke; `shout` oxblood burst with gold stroke |
| Upcoming panels | Faint ink outline + sparse hatch in their final position, so the page composition is visible from the first panel |
| Art grade | Per-layer `shaders/comic_panel_grade.gdshader`: warm tint, light desaturation, sepia for flashbacks, read panels recede toward the page, impact flash inverts **art only** |
| Weather | Rain/sand/embers fall only inside revealed panels, never on the page or text |
| Retired | Screen-wide `comic_woodcut_post` filter (hatched over text); `p*_L2_fx` random speed-line layer (read as scratches) |

Character consistency in comics: the panel cut-outs (`L1_mid`) reuse rig art (e.g. Caesar in `COMIC_ERA2_WIN p2` is the `rim_caesar` rig), so identity holds by construction. New panels must follow §4.4.

---

## 6. Materials, lighting and shading

- **Key light** 2700–3200 K candle/hearth from upper left; **rim** in the era accent; **fill** only for Act VI (cool moonlight).
- **2.5D rigs** are lit by `shaders/character_25d_lit_puppet.gdshader`; glow maps drive the lantern pulse. Glow is reserved for story-magical objects.
- **Tabletop:** carved walnut, felt in era tint, brass hardware. Cards are physical stock: parchment face, walnut rule, gilt edge, soft contact shadow.
- **GL Compatibility rules:** prefer texture-space shaders over `SCREEN_TEXTURE`; no more than one screen-read pass active per scene; no per-frame image allocation.

---

## 7. Environment language

Three planes, always: high-contrast foreground (cards, hands, relics) → warm mid-plane (rig and table edge) → low-contrast atmospheric background (walls, windows, era backdrop). Backgrounds stay ≥ 2 stops darker than the rig's face so HUD text and the opponent read first. Lettering in environments must be legible real text or clean hatching — never AI pseudo-glyphs.

---

## 8. UI hierarchy

1. Active affordance (gold `#FFE076` border, LialoDisplay) — one per screen region.
2. Content panels: walnut `#17110C`, 2 px antique-gold border, 10 px radius, from `LialoTheme.make_panel_style`.
3. Reading surfaces: parchment with ink text.
4. Secondary chrome: muted gold at 45–60 % alpha.

Reuse `LialoTheme` styles; do not hand-build StyleBoxes with new colours.

---

## 9. Texture and resolution standards

| Asset | Canvas | Format | Import |
| :--- | :--- | :--- | :--- |
| 2.5D rig layer | 768×1024 | RGBA PNG | Lossless, mipmaps off, filter linear |
| Comic layer | 1024×1280 | RGB (L0) / RGBA (L1–L3) PNG | Lossless |
| Card face | 540×810 | RGBA PNG | Lossless |
| Region map / lobby | 1376×768 | RGB PNG | Lossless |
| Relic / shop icon | 512×512 (256 min) | RGBA PNG | Lossless |

Archived (not imported): `assets/_archive/` carries a `.gdignore`.

---

## 10. Provenance and process

Every changed or new asset records: source (git hash or generator + prompt), tool/script, manual edits, target path, verification (contact sheet + in-engine capture). Image generation is used only when a configured generator is available; otherwise an asset specification is written and the item stays marked **unfinished** (see `LIALO_ART_RENAISSANCE_FINAL_REPORT.md` §7).
