# Friend-Provided Original Suit Symbols — Asset Usage Map

All four suit symbols (**Hearts / Červeň**, **Bells / Guľa**, **Acorns / Žaluď**, **Leaves / Zeleň**) were derived deterministically from the untouched friend-provided pencil drawings in `assets_raw_human/suits/` via `tools/integrate_human_suits.py` (using `tools/human_art_ingest.py` reflectance shadow removal, `#120D08` ink extraction, and closed interior watercolor washes).

Original prior placeholder PNGs were preserved non-destructively under `tools/backup_suits_orig/`.

## 1. Source Provenance & Derived Assets

| Suit | Original Source (Read-Only) | Source SHA-256 Prefix | Clean Master (`512×512`) | Dark-UI Variant (`128×128`) | Light-Parchment Variant (`128×128`) | Small UI Icon (`64×64`) |
|---|---|---|---|---|---|---|
| **Hearts (`Červeň`)** | `assets_raw_human/suits/cerven_raw.jpg` | `2ce108f4cc154c4f` | `assets/ui/suits/master/suit_cerven_master.png` | `assets/ui/suits/suit_cerven.png` | `assets/ui/suits/parchment/suit_cerven_parchment.png` | `assets/ui/icons/icon_heart.png` |
| **Bells (`Guľa`)** | `assets_raw_human/suits/gula_raw.jpg` | `57e79fce5e7c630e` | `assets/ui/suits/master/suit_gula_master.png` | `assets/ui/suits/suit_gula.png` | `assets/ui/suits/parchment/suit_gula_parchment.png` | `assets/ui/icons/icon_bell.png` |
| **Acorns (`Žaluď`)** | `assets_raw_human/suits/zalud_raw.jpg` | `ca9e8b4de94007c2` | `assets/ui/suits/master/suit_zalud_master.png` | `assets/ui/suits/suit_zalud.png` | `assets/ui/suits/parchment/suit_zalud_parchment.png` | `assets/ui/icons/icon_acorn.png` |
| **Leaves (`Zeleň`)** | `assets_raw_human/suits/zelen_raw.jpg` | `b3fd2633cce82e3b` | `assets/ui/suits/master/suit_zelen_master.png` | `assets/ui/suits/suit_zelen.png` | `assets/ui/suits/parchment/suit_zelen_parchment.png` | `assets/ui/icons/icon_leaves.png` |

## 2. In-Game Integration Locations

| System / Screen | Script & Symbol Hook | Variant Used | Purpose |
|---|---|---|---|
| **Icon & Suit Registry** | `scripts/ui/lialo_icons.gd` (`get_icon`, `get_suit_texture`) | `icon_*.png` / `suit_*.png` / `parchment/*` | Central cached loader for all suit emblems & small icons |
| **3D Singleplayer Battle HUD** | `scripts/battle_table_3d.gd:11306` | `assets/ui/suits/suit_%s.png` | Active Trump Suit indicator & Queen suit-picker modal buttons |
| **Multiplayer 4-Seat Arena HUD** | `scripts/mp/mp_battle_table_3d.gd:1535` | `assets/ui/suits/suit_%s.png` | Multiplayer Trump Suit selector & HUD suit badge |
| **Collection & Card Inspector** | `scripts/downpour_root.gd:1584` | `assets/ui/suits/suit_%s.png` | Suit filter tabs & card classification badges |
| **Visual Combat Grammar** | `scripts/ui/gameplay_visual_grammar.gd` (`_draw_suit_pip`) | `LialoIcons.get_suit_texture(..., false)` | Live suit-shift rings & action cues over the battle table |
| **Deck Builder Panel** | `scripts/ui/deck_builder_panel.gd` | `LialoIcons` (`heart`, `leaves`, `acorn`, `bell`) | Suit badges across deck stats & Grand Seal Combo slot picker |

> **Preservation Note:** The 53 bespoke card face illustrations (`assets/cards/*.png`) retain their existing hand-engraved card art untouched per asset preservation policy.
