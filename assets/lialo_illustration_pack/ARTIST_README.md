# LIALO Illustration Pack — Artist Guide

This branch (`art/lialo-illustration-pack`) is **exclusively for manually created game art assets** for **LIALO**.  
Do not modify game code, scenes, gameplay, settings, or existing assets on this branch.

---

## Folder Structure

Place your finished artwork in the corresponding folder under `assets/lialo_illustration_pack/`:

| Folder | Contents |
| :--- | :--- |
| `comic_cards_and_illustrations/` | Comic cards and standalone illustrations |
| `card_artwork/` | Playing card and Power Card face/frame artwork |
| `class_symbols_and_emblems/` | Class crests, symbols, and emblems (Knight, Mage, Thief, Merchant) |
| `faction_icons/` | Historical faction icons and seals |
| `relics_and_artifacts/` | Relics, coats of arms, and artifact items |
| `swords_weapons_and_equipment/` | Swords, weapons, armor, and gear |
| `potions_and_consumables/` | Potions, flasks, tinctures, and consumables |
| `character_portraits/` | Character busts and portraits (see 2.5D specs below) |
| `story_panels/` | Narrative/cutscene story panels |
| `ui_icons_and_decorative_artwork/` | UI icons, borders, dividers, and decorative elements |
| `backgrounds/` | Tavern, campaign map, and era/menu backgrounds |

---

## Existing Art Locations in This Repo

Before creating new assets, check these existing folders in `assets/` to match the style and avoid duplicates:

- **Cards & Card Art:** `assets/cards/`, `assets/textures/power_c4/`, `assets/textures/power_heroes/`
- **Characters & Portraits:** `assets/characters/25d/`, `assets/characters/25d_multi/`, `assets/textures/characters_3d/`
- **Story & Comics:** `assets/story/comics/`, `assets/story/sheets/`
- **Relics & Shop:** `assets/relics/`, `assets/textures/relics/`, `assets/shop/`
- **UI, Suits & Icons:** `assets/ui/icons/`, `assets/ui/suits/`, `assets/ui/blender/`
- **Maps & Backgrounds:** `assets/map/`, `assets/maps/`, `assets/textures/map_landmarks/`, `assets/textures/tavern/`, `assets/lobby/`, `assets/lobby/duel_sprites/`, `assets/table/`
- **Gloves & VFX:** `assets/gloves/`, `assets/vfx/power_25d/`, `assets/vfx/sword_card/`

---

## Art Style Summary

LIALO uses a **Central European Woodcut Renaissance** style:
- **Linework:** Crisp `2–3px` outer contours in deep ink (`#120D08`), with fine `1px` cross-hatching on shadow planes and fabric folds.
- **Palette:** Dark walnut (`#17110C`), antique gold (`#D6A84C` / `#FFE076`), aged rag parchment (`#F0E4CB`), and muted hand-tinted watercolor/sepia washes.
- **Lighting:** Warm candlelit/hearth ambience (`2700K–3200K`). Avoid neon glows, plastic specular highlights, or smooth airbrushed gradients.
- **No Faux-Text:** Do not include garbled or unreadable pseudo-text on scrolls, signs, or lintels.

---

## Required Formats & Technical Specs

- **File Format:** `.png` (lossless, sRGB). Use `.png` with clean **RGBA transparency** for portraits, icons, relics, weapons, potions, and UI elements.
- **Character Portraits (`character_portraits/`):** `768×1024` RGBA. Keep silhouettes clean at the bottom/sides (no protruding horizontal table/desk wings into empty alpha).
- **Icons & Emblems (`class_symbols_and_emblems/`, `faction_icons/`, `ui_icons_and_decorative_artwork/`):** Square power-of-two sizes (`128×128`, `256×256`, or `512×512`) with transparent background.
- **Items (`relics_and_artifacts/`, `swords_weapons_and_equipment/`, `potions_and_consumables/`):** `256×256` or `512×512` RGBA, centered with consistent padding.
- **Card Artwork (`card_artwork/`):** Vertical `2:3` or `3:4` aspect ratio (e.g., `512×768` or `768×1024`).
- **Backgrounds & Story Panels (`backgrounds/`, `story_panels/`):** `1920×1080` or `1366×768` (16:9), opaque `.png`.
- **Naming:** Use `lowercase_snake_case.png` (no spaces or special characters).
