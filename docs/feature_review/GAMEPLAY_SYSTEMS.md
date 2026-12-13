# Implemented Gameplay Systems

Evidence source: `scripts/lialo_catalog.gd`, `scripts/core/encounter_rules_engine.gd`, `scripts/battle_table_3d.gd`, `tools/verify_power_25d_p2b.gd`, `tools/verify_feature_usage_audit.gd`.

## 1. Core Prší & Encounter Rules Engine

- **Combat & Scoring Core:** `BattleTable3D` (`scripts/battle_table_3d.gd`) drives card legality, Combo-Slam chaining, round progression, and 3D presentation via `BattleRulesEngine` and `ScoringEngine`.
- **17 Encounter Rules Modifiers (`EncounterRulesEngine.RULES_META`):** All 17 rule identifiers returned by `EncounterRulesEngine.get_all_rule_ids()` are live and integrated across campaign stops and side contracts:
  - `PAPYRUS_AUCTION`, `RANK_INVERSION_TIDE`, `SENATE_FILIBUSTER`, `ASH_COUNTDOWN`, `FLORIN_BUYOUT`, `ALCHEMIST_TRANSMUTE`, `SHED_FIRST`, `TEMPEST_COMBO_CONTRACT`, `DOUBLE_WAGER_STAKES`, `AUDITOR_INTEREST_TAX`, `ACT_VI_CAROUSEL`, `NILE_FLOOD_CYCLE`, `BOSPORUS_TOLL`, `TOURNEY_CHIVALRY`, `POWDER_KEG_FUSE`, `SPEAKEASY_CONTRABAND`, `SCRIBES_MARGINALIA`.
- **Headless Rule Verification:** Verified via `tools/verify_engine_30.gd` (PASS in extended suite) and `tools/verify_feature_usage_audit.gd` (17/17 count check PASS).

## 2. Power Cards, Relics & Tabletop Arms

- **20 Power Cards (`Catalog.POWER_CARDS`):** 15 core + 5 era signature power cards, all backed by True-3D FX rigs and 4 audio stems (`cast`, `shift`, `impact`, `tail`).
  - Verified cleanly via `tools/verify_power_25d_p2b.gd` (`ALL 15/15 TRUE-3D POWER CARDS VERIFIED` + 5 era power cards verified with zero null textures and 4/4 SFX stems each).
  - OpenGL cold & warm execution of `SPEC_STORM` verified in `profile_5x_summary.json` (`14.63 ms` cold 1st cast, `11.50 ms` warm at `1366x768`, zero frame hitches).
- **13 Passive Relics (`Catalog.RELICS`) & 10 Active Tabletop Relics (`Catalog.TABLE_RELICS`):** Sculpted GLB + living animation paths in `scripts/relic_mesh_factory.gd` and `scripts/battle/relic_living_fx.gd`.
- **5 Sword Skins (`Catalog.SWORD_SKINS`):** Forged variants rendered physically on both player and rival sides of `BattleTable3D` (`.glb` batching applied on `sword_oath.glb` and sword skins in `RelicMesh.build_sword_3d_mesh`).

## 3. Verification Status Summary

| Feature Group | Implementation Location | Verification Evidence | Status |
|---|---|---|---|
| 17 Encounter Modifiers | `scripts/core/encounter_rules_engine.gd` | `verify_feature_usage_audit.gd`, `verify_engine_30.gd` | VERIFIED |
| 20 Power Cards + 3D/2.5D VFX | `scripts/battle/power_card_vfx_showcase.gd` | `verify_power_25d_p2b.gd` + 5× OpenGL benchmark | VERIFIED |
| 13 Passive + 10 Tabletop Relics | `scripts/lialo_catalog.gd`, `scripts/relic_mesh_factory.gd` | `verify_feature_usage_audit.gd` + OpenGL `Battle_Idle` QA | VERIFIED |
| 5 Sword Skins | `scripts/lialo_catalog.gd`, `scripts/battle_table_3d.gd` | `verify_feature_usage_audit.gd` + `battle_idle.png` inspection | VERIFIED |
