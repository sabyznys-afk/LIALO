---
name: campaign-and-level-design
description: Designs and maintains LIALO's 5 historical eras, 20 differentiated campaign stops, 12 side contracts, 14 tavern events, faction perks, Act VI gauntlet, and regional map pacing.
---

# Campaign & Level Design

## When to Use
- Editing stops across Eras I–V (`antika`, `rim`, `stredovek`, `objavy`, `prohibicia`), Act VI, Side Contracts, Tavern Events, Bribes, or Faction bonuses.

## When NOT to Use
- Modifying individual card class formulas or onboarding tutorial scripts.

## LIALO Context & Key Files
- Stop identities: `scripts/campaign/campaign_stop_profiles.gd` (`20` stops, zero redundant `npc_personality` noise on main stops)
- Expansion content: `scripts/campaign/campaign_expansion_data.gd` (`12` contracts, `14` tavern events)
- Post-duel triggers & rewards: `scripts/campaign/campaign_event_director.gd`, `scripts/campaign/campaign_rewards_modal.gd`
- Maps & Peddler: `scripts/ui/regional_map_25d.gd`, `scripts/ui/pirate_ocean_map_3d.gd`, `scripts/ui/peddler_stall_3d.gd`

## Workflow
1. **Verify Distinct Encounter Identity:** Every stop must pair a clear rule/objective (`CampaignStopProfiles`), localized subtitle, tactical counterplay tip, and `EraEnvironmentDirector` preset (`env_preset`).
2. **Respect Difficulty Curve & Bribe Balance:** Validate `Catalog.compute_target_score` scaling (`classic`, `traveler`, Seals ascension) and `CharacterRelationshipSystem` Patron/Grudge modifiers (`-25%` bribe vs `+1` Shield / `+18 Fl`).
3. **Preserve Optionality & Flow:** Keep side contracts (`12`) and reactive tavern events (`14`) cleanly optional alongside the 4-city-per-era ladder so direct campaign runs never feel bogged down.
4. **Gate Act VI & Stage 3 Bosses:** Verify Stage 3 Seal Guardians and `SIDE_ACT_VI_SCRIBES_DOOR` route correctly into boss audio, phases, and the 3 epilogue endings.

## Decision Criteria & Quality Checklist
- [ ] All `20` stops + `12` contracts + `14` events stay synchronized in EN, CS, and all 10 locales.
- [ ] Every stop exposes accurate counterplay hints (no stale `npc_personality` tags on main ladder).
- [ ] Campaign progression, star bounties, and unlocks persist cleanly across rounds.

## Verification & Expected Output
- Run `verify_v041_campaign_integrity.gd`, `verify_v042_world_identity.gd`, and `verify_engine_30.gd`.
