# LIALO — Campaign Expansion Progress Report

**Branch:** `feat/major-content-expansion` (`D:\downpour-godot-wt-expansion`)  
**Base Commit (Tester Candidate, untouched):** `7f78dfbf7520d4c9264b8d0e9616b0ffd18ae34b` (`fix/tester-feedback-map-and-transition`)  
**Milestone Commits:** `2c15479` (Masterplan) → `2197831` (Stages C/D/E) → `ae46e95` (Stage F) → Stage G final docs/polish commit  

---

## 1. Milestone 1 Campaign Expansion Status

| Campaign ID | Status Before | Status After | Key Additions Completed This Cycle |
|---|---|---|---|
| `pravek_ua` | Playable (5 encounters) | **Playable (Expanded)** | Signature Power Card `SPEC_ERA_IVORY` (540×810 custom art), Relic `REL_ERA_BONE_TOTEM`, Living Table prehistoric props & bone-carved theme, updated unlock ladder, master timeline marked `"playable"`. |
| `antika` | Playable (10 encounters) | **Playable (Living Table + Perf)** | Living Table Egyptian scarab plinth / papyrus / lotus lamp / solar obelisk props; `CharacterRig3D` static pivot batching dropped `Battle_antika` draw calls **−43.2%** (`886 → 503` dc). |
| `rim` | Playable (10 encounters) | **Playable (Living Table)** | Living Table Imperial marble plinth / aquila stamp / senate scroll / incense cup props; `rim` clear now unlocks `vikings` while preserving legacy `stredovek` unlocks. |
| `vikings` | Planned / Stub | **Playable (NEW — 10 encounters)** | Full vertical slice: 10 linear West-to-East encounters (`VIK_01_BERGEN_FJORD`..`VIK_10_NIDAROS_BOSS`), DAG validated (`0` cycles, `0` intersections, span `0.879`), 2 new rules (`FJORD_RAID_TIDE`, `RUNESTONE_OATH`), `VIKING_JARL` personality, 4 Norse characters (`vikings_bjorn`, `vikings_skald_erik`, `vikings_ulf_berserker`, `vikings_astrid_jarl`), `SPEC_ERA_RUNE` + `REL_ERA_SUNSTONE`, bespoke Nordic Mead-Hall battle arena, bespoke 3D Nordic Fjord regional diorama (`VikingCampaignWorldBuilder`), custom circular fjord medallion (`era_medallion_vikings.png`), `GeographicLocator`, `WorldResourceManager` (100% imported GLBs), `MusicDirector`, `ERAS_DATA`, `battle_table_3d.gd` `era_opp_map`, and Globe cloud unlock clearance. |
| `stredovek` | Playable (10 encounters, tavern shell) | **Playable (Bespoke Arena + Living Table)** | Upgraded from shared tavern fallback to bespoke **Karlštejn Gothic Chapel** arena (`stredovek`) + Living Table scriptorium props. |
| `objavy` | Playable (10 encounters, tavern shell) | **Playable (Bespoke Arena + Living Table)** | Upgraded from shared tavern fallback to bespoke **Galleon Quarterdeck Gallery** arena (`objavy`) + Living Table nautical brass props. |
| `prohibicia` | Playable (10 encounters, tavern shell) | **Playable (Bespoke Arena + Living Table)** | Upgraded from shared tavern fallback to bespoke **1929 Art Deco Speakeasy** arena (`prohibicia`) + Living Table banker lamp/chips/chronometer/ledger props. |
| `inca`, `samurai`, `pacific`, `england_industrial`, `japan_1945`, `usa_2027` | Planned | **Planned (Table Themes Ready)** | Full `LivingTableConfig` perimeter prop themes registered & clearance-verified for all 6 upcoming campaigns (`usa_2027` uses canonical mountain-top stone Observatory-Temple chronometer per `docs/story/LIALO_LORE_CANON.md`). |
| `act_vi` | Epilogue | **Preserved** | Intentionally routes to `tavern` shell with `used_fallback=false` + dedicated Living Table epilogue props. |

---

## 2. Backward Compatibility & Save Migration

- **`SAVE_SCHEMA_VERSION`** remains **`3`** (zero destructive schema bump).
- `LialoCatalog.sanitize_profile()` safely initializes missing `era_cleared.vikings`, `era_encounter_idx.vikings`, and `completed_encounters.vikings` on older saves.
- `LialoCatalog.is_era_unlocked()` unlocks `stredovek` when **`vikings` OR `rim`** is cleared — players who already cleared Rome on prior builds never lose access to Medieval Bohemia.
- `CampaignEncounterAtlas.get_all_encounters()` continues iterating the legacy 5-era core (`50` encounters) to keep existing `verify_campaign_encounters.gd` invariants green (`695/695`).

---

## 3. Art Produced (Anti-AI Authenticity Gate)

All 3 newly generated assets were visually inspected via `read_file` with zero text/pseudo-text, alpha-masked cleanly, and sized to exact repository specs:
- [`assets/cards/SPEC_ERA_RUNE.png`](assets/cards/SPEC_ERA_RUNE.png) (`540×810` RGBA) — Norse knotwork runestone + dragon longship.
- [`assets/cards/SPEC_ERA_IVORY.png`](assets/cards/SPEC_ERA_IVORY.png) (`540×810` RGBA) — Prehistoric mammoth-ivory tusk totem + hearth fire.
- [`assets/maps/era_medallion_vikings.png`](assets/maps/era_medallion_vikings.png) (`512×512` RGBA, circular mask) — Nordic fjord, longship, sunstone diamond.
