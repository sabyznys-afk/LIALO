---
name: card-and-deckbuilder-design
description: Governs LIALO card classes, 20 Power Cards, Relics, Grand Seal combos, Florin economy balance, and the 3-pillar DeckBuilderPanel UX leading into Practice Duel.
---

# Card, Economy & Deck Builder Design

## When to Use
- Adjusting Card Classes (`NORMAL`, `KNIGHT`, `MAGE`, `THIEF`, `MERCHANT`), `SPEC_*` Power Cards, Relics, difficulty/Florin balance, or `DeckBuilderPanel` UX/presets.

## When NOT to Use
- Repainting `assets/cards/*.png` woodcut art (`image-generation-and-asset-production`) or combat 3D card throw tweens.

## LIALO Context & Key Files
- Registry & economy: `scripts/lialo_catalog.gd` (`POWER_CARDS`, `CARD_CLASSES`, `RELICS`, `MAX_POWER_CARDS`, `MAX_ACTIVE_RELICS`)
- Synergy summaries: `scripts/campaign/campaign_stop_profiles.gd`
- UI & presets: `scripts/ui/deck_builder_panel.gd` (`BEGINNER_PRESETS`, `start_guided_lesson_4`, `practice_duel_requested`)

## Workflow
1. **Check Real Catalog Balances:** Inspect card values, Florin payouts, Knight shield charges (`3/3` -> `+1 Shield`), and unlock thresholds in `lialo_catalog.gd` before tuning numbers.
2. **Maintain Plain-Language Clarity:** Keep `DeckBuilderPanel`'s 3-pillar flow intact (**Available Cards** -> **Selected Card Guide** -> **Current Deck & Strategy**) with real deck legality (`✓ Valid (32 + N/3)`) and zero fake numeric "Power Scores".
3. **Sync Loadouts Across Modes:** Ensure edits in `run_profile` flow into `DownpourRoot._build_roguelite_loadout_for_era()`, `PRACTICE_DUEL`, and `mp_loadout`.
4. **Validate Unlock & Save Safety:** Keep legacy profiles safe via `_sanitize_local_loadout()` and keep skip buttons from awarding unearned lesson completion.

## Decision Criteria & Quality Checklist
- [ ] All `20` Power Cards (`15` core + `5` era) load with localized guides in EN/CS and all 10 packs.
- [ ] Beginner Presets remain valid (`32 + <=3 Power Cards`) for fresh profiles.
- [ ] Changes carry smoothly into `PRACTICE_DUEL` without era modifier pollution.

## Verification & Expected Output
- Run `verify_v043_player_experience.gd`, `verify_v0431_tutorial_recovery.gd`, `verify_power_25d_p2b.gd`, and `verify_progression_mp.gd`.
