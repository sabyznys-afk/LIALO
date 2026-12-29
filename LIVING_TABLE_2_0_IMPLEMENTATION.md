# LIALO — Living Table 2.0 Implementation Report

**Branch:** `feat/major-content-expansion` (`D:\downpour-godot-wt-expansion`)  
**Core Files:**  
- [`scripts/battle/living_table_config.gd`](scripts/battle/living_table_config.gd)  
- [`scripts/battle/living_table_director.gd`](scripts/battle/living_table_director.gd)  
- [`scripts/battle_table_3d.gd`](scripts/battle_table_3d.gd)  
- [`tools/verify_milestone2_parity.gd`](tools/verify_milestone2_parity.gd)  
- [`tools/verify_major_expansion.gd`](tools/verify_major_expansion.gd)

---

## 1. Architecture Overview
Living Table 2.0 upgrades the tabletop from color/material swaps to a **fully data-driven, animated, 13-campaign + `act_vi` physical prop system** running under a strict **`0` added dynamic `Light3D` budget** (`GL Compatibility` single-pass safe).

- **54 Distinct Campaign Props (`13 campaigns × 4 stage tiers + act_vi`):** Every era defines 4 physical props keyed to progression tiers `0..3`, with verified clearance outside the central play zone and fixed anchor zones (`LivingTableConfig.check_prop_clearance()` passed 54/54).
- **15 Newly Sculpted Procedural Prop Archetypes:**
  `mammoth_tusk_arch`, `laurel_trophy`, `dragon_prow_cleat`, `poker_chip_rack`, `inti_sundial`, `quipu_cord`, `katana_stand`, `tea_censer`, `stone_lantern`, `pounamu_tiki`, `conch_horn`, `steam_gauge`, `telegraph_key`, `origami_crane`, `chrono_prism`.
- **Two-Phase Animated Campaign Transitions:**
  1. Retreat phase: outgoing era props lift, twist, and shrink cleanly away.
  2. Material crossfade: felt, wood, leather, brass, and iron palettes transition smoothly.
  3. Arrival phase: incoming era props drop in staggered (`transition_stagger`) with yaw settle and `TRANS_BACK` easing (honors `Reduced Motion`).
- **Progressive Tier Evolution (`0..3`):**
  - Tier `0` (Opener): sparse table surface with baseline materials (visually verified in `vikings_bjorn_tier0.png`).
  - Tiers `1–3`: additional campaign artifacts unlock with progressive emissive glow scaling and ambient motion (visually verified in `vikings_astrid_tier3.png`, `inca_yupanqui.png`, `samurai_kageyama.png`, `usa_2027_horologist.png`, etc.).
- **Campaign-Specific Event Reactions & Victory Cascade:**
  Hooks into `combo_slam`, `card_play`, `seven_curse`, `suit_change`, `power_card`, `victory`, and `defeat` via `reaction_style`, without distracting from cards or slowing play.
- **Anachronistic Opponent Tavern Prop Hiding:**
  `hide_tavern_props = true` on all eras except `stredovek` / `tavern`, cleanly hiding `opp_sword_root` (opponent dagger) and `tavern_mug_root` (beer mug) while preserving the interactive **Blood Oath wager sword (`player_sword_root`)**. *(Swapping `player_sword_root`'s silhouette per era is queued for M3.)*
- **Zero Duplicate / Zero Leak Pooling:**
  All 13 era prop pools are cached cleanly by `era_id` (`cached_eras == 13`, zero duplicates after rapid switching, `orphans == 16` flat across 5 full battle-switch cycles).

---

## 2. Campaign Prop Roster (Summary)

| Era ID | Hide Tavern Props | Tier 0–3 Props (4 Each) |
|---|---|---|
| `pravek_ua` | Yes | Flint stones, Ivory peg, Herb pouch, Bone talisman |
| `antika` | Yes | Scarab plinth, Lotus oil lamp, Papyrus & ink, Solar obelisk |
| `rim` | Yes | Marble plinth, Aquila stamp, Senate scroll, Incense cup |
| `vikings` | Yes | Runestone, Sunstone dial, Drinking horn rest, Dragon prow cleat |
| `stredovek` | **No** | Folio stand, Silver stack, Wax seal, Astrolabe |
| `inca` | Yes | Inti sundial, Quipu cord, Gold coins, Sun obelisk |
| `objavy` | Yes | Compass, Spyglass, Rope cleat, Doubloons |
| `samurai` | Yes | Tea censer/incense, Katana stand, Scroll, Stone lantern |
| `pacific` | Yes | Star dial, Pounamu tiki, Conch horn, Totem |
| `england_industrial` | Yes | Steam gauge, Telegraph key, Pocketwatch, Ledger |
| `prohibicia` | Yes | Banker lamp, Poker chip rack, Chronometer, Syndicate ledger |
| `japan_1945` | Yes | Stone lantern, Origami crane, Tea censer, Archive |
| `usa_2027` | Yes | Chronometer, Chrono prism, Gauge, Console key |

---

## 3. Automated & Visual Verification
- `tools/verify_milestone2_parity.gd`: **204/204 checks PASSED** (all 54 clearances, 0 added lights, tavern-prop visibility toggle across all 13 eras, victory cascade, 13-era pool caching).
- `tools/verify_major_expansion.gd`: **127/127 checks PASSED**.
- **Live OpenGL 3.3 Screenshots Inspected:** Tier 0 vs Tier 3 Vikings (`vikings_bjorn_tier0.png` vs `vikings_astrid_tier3.png`), Bohemia (`stredovek_karel.png` — tavern mug & dagger visible), Discovery, Prohibition (poker chips + banker lamp), Egypt (scarab + solar obelisk), Inca (Inti sundial + quipu), Samurai, Pacific (tiki + conch), Industrial England (gauge + telegraph key), Japan 1945 (origami crane + stone lantern), and USA 2027 (chronometer + prism + key).
