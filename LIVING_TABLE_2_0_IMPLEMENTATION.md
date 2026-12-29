# LIALO — Living Table 2.0 Implementation Report

**Branch:** `feat/major-content-expansion` (`D:\downpour-godot-wt-expansion`)  
**Core Files:**  
- [`scripts/battle/living_table_config.gd`](scripts/battle/living_table_config.gd)  
- [`scripts/battle/living_table_director.gd`](scripts/battle/living_table_director.gd)  
- [`scripts/battle/era_wager_anchor_builder.gd`](scripts/battle/era_wager_anchor_builder.gd)  
- [`shaders/living_table_surface_blend.gdshader`](shaders/living_table_surface_blend.gdshader)  
- [`shaders/table_cloth.gdshader`](shaders/table_cloth.gdshader)  
- [`scripts/battle_table_3d.gd`](scripts/battle_table_3d.gd)  
- [`tools/verify_milestone2_parity.gd`](tools/verify_milestone2_parity.gd)  
- [`tools/verify_living_table_transitions.gd`](tools/verify_living_table_transitions.gd)  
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
- **Smooth Material/Texture Crossfades & Interrupted-Transition Safety (`4004a50`):**
  - Replaced abrupt texture swaps with GL Compatibility triplanar PBR crossfades (`shaders/living_table_surface_blend.gdshader`) for wood and leather, plus `prev_use_oxblood_tex` / `prev_era_style` / `era_blend` blending inside `shaders/table_cloth.gdshader`.
  - Mid-flight interruptions snapshot current interpolated values into `*_a` / `prev_*` before launching the new tween and reset hidden pool transforms cleanly so zero props duplicate, clip, or pop.
- **13 Campaign-Specific Blood Oath Wager Anchors (`4004a50`):**
  - `hide_tavern_props = true` hides `opp_sword_root` and `tavern_mug_root` off-medieval while `scripts/battle/era_wager_anchor_builder.gd` swaps `player_sword_root` across 13 distinct historical silhouettes (e.g. khopesh, rune axe, tumi, jade patu, brass caliper, chronometer+hanko, key-blade) preserving click/hover/skin interaction and `0` added lights.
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
- `tools/verify_milestone2_parity.gd`: **270/270 checks PASSED** (15 Krea GLBs, 13 eras/arenas/wager anchors, 54 props, 0 added lights, tavern-prop visibility toggle, victory cascade, 13-era pool caching).
- `tools/verify_living_table_transitions.gd`: **42/42 checks PASSED** (real timed `instant=false` crossfades across `rim`, `vikings`, `samurai`, `usa_2027` + mid-flight interrupted chain `vikings -> inca -> usa_2027 -> vikings`).
- `tools/verify_major_expansion.gd`: **253/253 checks PASSED**.
- **Live OpenGL 3.3 Video & Screenshots Inspected:** Timed non-instant Living Table 2.0 morph clip (`clip_living_table_morph.mp4`), Tier 0 vs Tier 3 Vikings, Bohemia, Discovery, Prohibition, Egypt (khopesh), Inca (tumi), Samurai, Pacific (jade patu), Industrial England (brass caliper), Japan 1945 (chronometer + hanko), and USA 2027 (key-blade).
