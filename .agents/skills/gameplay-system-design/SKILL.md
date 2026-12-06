---
name: gameplay-system-design
description: Designs and tunes LIALO combat mechanics, ScoringEngine formulas, the 17 EncounterRulesEngine modifiers, BattleRulesEngine legality, and player decision depth without breaking core Prsi identity.
---

# Gameplay & Combat System Design

## When to Use
- Modifying or extending core *Prší* mechanics, Combo-Slams, Heart HP damage, Shield/Burn/Curse rules, `EncounterRulesEngine`, or AI duel evaluation.
- Auditing whether a proposed system improves tactical agency or merely adds UI clutter.

## When NOT to Use
- Pure UI layout work (`godot-scene-and-ui-engineering`), Deck Builder screen layout, or 2D card artwork swaps.

## LIALO Context & Key Files
- Scoring & rules: `scripts/scoring_engine.gd`, `scripts/battle/battle_rules_engine.gd`, `scripts/battle/encounter_integrity_resolver.gd`
- Rule-bending encounters: `scripts/core/encounter_rules_engine.gd` (`17` rules across 5 objectives: `SCORE_RACE`, `COMBO_CONTRACT`, `GOLD_WAGER`, `EMPTY_HAND_FIRST`, `SURVIVE_ROUNDS`)
- Duel host: `scripts/battle_table_3d.gd`

## Workflow
1. **Verify Existing Rule Set First:** Read relevant sections in `EncounterRulesEngine` and `ScoringEngine`; never duplicate a rule mechanic that already exists.
2. **Design Real Gameplay Consequence:** Every rule, enemy trait, or relic must visibly alter card-play choices, tempo, or resource economy — never just display a badge.
3. **Preserve 17 Baseline Rules & Balance:** Keep `SCORE_RACE` / `EMPTY_HAND_FIRST` / `COMBO_CONTRACT` / `GOLD_WAGER` / `SURVIVE_ROUNDS` edge cases (e.g., boss immunity guards, 3-Ace cap) consistent in `EncounterIntegrityResolver`.
4. **Update AI Counterplay & Hints:** Pair any new rule with opponent AI weighting, concise localized tooltip hints, and opponent clear delays (`opts_game_pace`).
5. **Test Deterministically:** Seed battle RNG cleanly via `BattleRulesEngine.create_seeded_rng` in headless suites.

## Decision Criteria & Quality Checklist
- [ ] Tactical tradeoffs remain readable in 1 glance during live turns.
- [ ] Core *Prší* rules (`7 = +2`, `8 = repeat/combo`, `H = Wild suit`, `E = Ace Strike/KO`) preserved.
- [ ] Zero leaks from tutorial clamps into Campaign, Multiplayer, or Practice Duel.

## Verification & Expected Output
- Run `verify_engine_30.gd`, `verify_v041_campaign_integrity.gd`, and `verify_v042_world_identity.gd` under `LIALO_TEST_PROFILE_DIR`.
