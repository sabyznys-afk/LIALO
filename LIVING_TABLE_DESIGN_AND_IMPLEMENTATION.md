# LIALO — Living Game Table Design & Implementation

## 1. Architecture Overview

Instead of hardcoding campaign props inside `battle_table_3d.gd`, the living tabletop is implemented as a data-driven, pooled, zero-extra-light subsystem:

- **[`scripts/battle/living_table_config.gd`](scripts/battle/living_table_config.gd)** (`LivingTableConfig`): Declarative configuration dictionary covering **all 13 Chapter 1 campaigns + `act_vi` + `tavern`** (`15` themes total). Defines cloth tint, brass/trim tint, ambient pulse color, and up to 4 stage-tiered perimeter props per era (`tier 0..3`).
  - **Protected Clearance Invariant:** `check_prop_clearance()` mathematically guarantees every prop sits strictly outside the central play mat, deck shoe, Ignis flask, and Relic medallions. Verified across all themes in `verify_major_expansion.gd` (`109/109`).
- **[`scripts/battle/living_table_director.gd`](scripts/battle/living_table_director.gd)** (`LivingTableDirector`): Runtime controller mounted inside `BattleTable3D`.
  - **Material & Color Transitions:** Smooth `0.42s` transitions of tabletop shader/material tints on era switch (instant when `instant=true` or Reduced Motion enabled).
  - **Pooled Era Props:** Props are created once per era and cached (`cached_eras`); switching eras hides old props smoothly and drops in new tier props staggered by stage tier `0..3` without repeated allocations.
  - **Dynamic Turn & Event Ring (`TableLivingPulseRing`):** Emits subtle turn-owner breathing and spikes on gameplay events: `card_play`, `combo_slam`, `seven_curse`, `ace_strike`, `suit_change`, `power_card`, `boss_phase_two`, `victory`, `defeat`.
  - **Zero-Light Budget:** Spawns **`0` `Light3D` nodes**, preserving GL Compatibility's 1-pass `<= 8` active light ceiling across all 7 bespoke arenas.
  - **Zero-Alloc `step(delta, t)` & Clean Teardown:** `cleanup()` frees pooled nodes cleanly in `_exit_tree()`.

---

## 2. Bespoke 3D Battle Arenas (`scripts/battle/battle_arena_environment.gd`)

Expanded from **3 → 7 bespoke arenas**, all `MeshBatchHelper`-merged with swaying banners and strictly **`active lights == 8`** (`<= 8` OpenGL 3.3 Compatibility 1-pass budget):

| Arena ID | Environment Identity | Active Lights | Fallback Flag |
|---|---|---|---|
| `pravek_ua` | Mammoth-Bone Camp (hide tent & hearth) | `8` | `false` |
| `antika` | Sandstone Temple Sanctum | `8` | `false` |
| `rim` | Imperial Praetorium Atrium | `8` | `false` |
| `vikings` | **Norse Timber Mead-Hall** *(NEW)* | `8` *(trimmed from 9)* | `false` |
| `stredovek` | **Karlštejn Gothic Chapel** *(NEW)* | `8` | `false` |
| `objavy` | **Galleon Quarterdeck Gallery** *(NEW)* | `8` *(trimmed from 9)* | `false` |
| `prohibicia` | **1929 Art Deco Speakeasy** *(NEW)* | `8` | `false` |
| `act_vi` | Preserved Medieval Tavern | `11` (tavern legacy) | `false` |
| unknown IDs | Preserved Medieval Tavern | `10` (tavern legacy) | `true` |

---

## 3. Visual Polish Applied After Live GPU Review

During Stage G live OpenGL 3.3 screenshot inspection:
- **Norse Mead-Hall (`vikings`):** Darkened rear fjord twilight backdrop from bright cyan (`0.16, 0.36, 0.46`) to moody arctic night (`0.045, 0.105, 0.165`), refined pillar runes from thick bright white crosses into subtle carved antique ice-blue chevrons (`emission=0.72`), and muted wall shield reds/blues to woodcut tones.
- **Galleon Quarterdeck (`objavy`):** Deepened ocean horizon backdrop from mid-blue to stormy Caribbean night (`0.035, 0.105, 0.155`) and aged canvas sails (`0.58, 0.52, 0.40`).
- **Tavern Reality Shift (`scripts/battle/tavern_reality_shift.gd`):** Registered `SPEC_ERA_RUNE` (`21`) and `SPEC_ERA_IVORY` (`22`) reality-shift presets so new era Power Cards trigger coordinated tabletop visual shifts.
