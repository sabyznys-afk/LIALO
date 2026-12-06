# LIALO `v0.4.2` — Art Direction & Visual Identity Guide

> **Canonical Aesthetic:** Hand-engraved European woodcut inkwork combined with translucent historical gouache washes inside a warm, candlelit 14th-century Bohemian tavern setting.
> **Baseline Assets Preserved:** `assets/characters/25d_multi/*`, `CharacterRig3D` woodcut/gouache 3D shaders (`shaders/character_3d_woodcut_gouache.gdshader`), antique parchment & walnut UI (`LialoTheme`).

---

## 1. Core Visual Pillars
1. **Woodcut Ink Contour & Crosshatching:** Crisp outer silhouette ink outlines (`#150D08`), burin crosshatching across folded velvet, leather, linen, and shadow planes.
2. **Candlelit Rim Separation:** Characters emerge from deep nocturnal tavern shadows (`#0E0A08` – `#18120E`), caught on one shoulder and brow by warm hearth amber (`#FFAE4A`) and cool sapphire/lantern reflections (`#4BE0F5` for Theodoric/Archival spirits).
3. **Historical Silhouette Authenticity:** Each character must be instantly recognizable from neck-to-waist shadow alone—hats, laurel circlets, spectacles, veils, cowls, cloaks, and signature props (`goblet`, `abacus`, `magnifying lens`, `quill nib`, `stamped scroll`, `alembic`, `herring cask`, `double hats`).
4. **No Generic Modern Fantasy:** Avoid glowing sci-fi neon grids, plastic anime shading, oversaturated cyber-gradients, or smooth airbrushed mobile-RPG renders.

---

## 2. Palette & Lighting Rules by Historical Era (`EraEnvironmentDirector`)
| Era | Wall / Backdrop Mood | Key Rim Accent | Tabletop Storytelling Props |
|---|---|---|---|
| **Antika (`antika`)** | Limestone dust & warm torch ochre | `#F5B848` Torch Amber | Sandstone oil lamp, linen scroll, lapis scarab seal |
| **Imperial Rome (`rim`)** | Curia slate & brazier crimson | `#F26B46` Ember Vermilion | Wax diptych tablet, bronze senate signet, stacked denarii |
| **Medieval Europe (`stredovek`)** | Bohemian oak hearth & parchment gold | `#F6C84C` Hearth Gold | Pewter tankard, wax-sealed charter, Kutná Hora silver ingot |
| **Age of Discovery (`objavy`)** | Salt-spray nocturnal indigo & lantern brass | `#4ED6B8` Sea-Lantern Teal | Brass compass rose, hemp rope coil, dark rum bottle |
| **1929 Prohibition (`prohibicia`)** | Jazz speakeasy mahogany & amber bulb | `#FF9642` Tungsten Amber | Art-deco table lamp, brass pocket watch, clay poker stacks |
| **Act VI (`act_vi`)** | Deep cellar ultramarine & gold leaf illumination | `#FFCC44` Page Zero Gold | Floating golden Ouroboros astrolabe & charred ledger |

---

## 3. Bespoke 2.5D Puppet Technical Specification (`assets/characters/25d_multi/<id>/`)
All puppets spawned by `BattleTable3D._spawn_25d_multi_puppet()` strictly adhere to the **4-Layer `768×1024` RGBA PNG** format:
- **`L1_torso.png` (`768×1024` RGBA):** Chest, cloak, shoulders, seated arms/hands — `alpha == 0` outside character contour, cleanly feathered `1.5 px` ink edge, bottom edge aligned cleanly to tabletop resting plane (`y >= 880 px`).
- **`L2_head.png` (`768×1024` RGBA):** Head, neck collar, signature headgear/spectacles/hood — overlaps cleanly with `L1_torso` neck seam to allow natural breathing bob & head tilt animation.
- **`L3_prop.png` (`768×1024` RGBA):** Signature hand/tabletop prop positioned beside/in front of torso (`scales`, `abacus`, `lens & scroll`, `nib`, `gavel`, `alembic`, `spyglass/cask`, `cards tucked in bowler hatband`).
- **`glow.png` (`768×1024` RGBA Additive Emissive):** Selective warm highlights (eyes, spectacle rims, lanterns, alembic liquid, gold trim) rendered over dark `0,0,0,0` pixels (`blend_mode = ADD` in shader).

### 8 Expansion Characters Introduced in `v0.4.2`
1. `exp_barnabas` — Lord Barnabáš of the Golden Goose (`WEALTHY_BARON`)
2. `exp_vaelen` — Auditor Vaelen (`UNINVITED_TAXMAN`)
3. `exp_ptolemos` — Scribe Ptolemos (`NEARSIGHTED_SCRIBE`)
4. `exp_unnamed_scribe` — The Unnamed Scribe (`UNNAMED_SCRIBE`)
5. `exp_vexillus` — Senator Marcus Vexillus (`BUREAUCRAT_FILIBUSTER`)
6. `exp_zdislava` — Lady Zdislava of Kutná Hora (`ALCHEMIST_SAVANT`)
7. `exp_barnacle_bob` — First Mate Barnacle Bob (`SMUGGLER_RACER`)
8. `exp_tommy_twohats` — Tommy 'Two-Hats' McGinty (`CLUMSY_HIGHROLLER`)

---

## 4. Multiplayer HUD & Seat Label Legibility Standard
- Seat cards & opponent nameplates must never intersect:
  - the 3D Golden Crown / head region,
  - the Top-Center Turn & Suit HUD bar, or
  - neighboring player seat plates across **`1366×768` (16:9)**, **`1920×1080` (16:9)**, and **`3440×1440` (21:9)**.
- Solution (`v0.4.2`): Screen-space projected & clamped 2D HUD Seat Nameplates (`_seat_nameplates`) docked cleanly at seat-torso level with collision avoidance against `top_panel` and `crown_prop`.
