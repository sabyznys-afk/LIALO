# LIALO — Creative Expansion Report (`Chronicles Expansion v0.4.0`)

**Ideation Corpus:** [CREATIVE_IDEA_CATALOGUE.md](file:///d:/downpour-godot/docs/CREATIVE_IDEA_CATALOGUE.md) (**100 original concepts across 7 categories**, `LOC`/`CHR`/`MOD`/`EVT`/`FUN`/`MP`/`TW`)  
**Canonical Bible:** [LORE_BIBLE.md](file:///d:/downpour-godot/docs/LORE_BIBLE.md)  
**Target Branch & Tag:** `expansion/v0.4.0-chronicles` -> `v0.4.0-chronicles`

---

## 1. All New Campaign Locations & Side Contract Stops

Eleven curated playable stops were added inside [campaign_expansion_data.gd](file:///d:/downpour-godot/scripts/campaign/campaign_expansion_data.gd) — two contrasting Side Contracts inside each historical era plus the secret Sixth Door finale (`act_vi`):

| ID | Location Name | Era | Boss / Rival | Rule & Objective |
| :--- | :--- | :--- | :--- | :--- |
| `SIDE_ANTIKA_PTOLEMOS` | **Archive Annex IV** | `antika` | Scribe Ptolemos | `PAPYRUS_AUCTION` • `SCORE_RACE` |
| `SIDE_ANTIKA_TIDE` | **Sundial Courtyard** | `antika` | Auditor Vaelen | `RANK_INVERSION_TIDE` • `SCORE_RACE` |
| `SIDE_RIM_VEXILLUS` | **Subcommittee Rotunda** | `rim` | Senator Marcus Vexillus | `SENATE_FILIBUSTER` • `COMBO_CONTRACT` |
| `SIDE_RIM_ASH` | **Ember Hypocaust** | `rim` | Ash Praetorian | `ASH_COUNTDOWN` • `SURVIVE_ROUNDS` |
| `SIDE_STREDOVEK_BARNABAS` | **Golden Goose Counting House** | `stredovek` | Lord Barnabáš of the Golden Goose | `FLORIN_BUYOUT` • `GOLD_WAGER` |
| `SIDE_STREDOVEK_ZDISLAVA` | **Kutná Hora Alembic Loft** | `stredovek` | Lady Zdislava of Kutná Hora | `ALCHEMIST_TRANSMUTE` • `SCORE_RACE` |
| `SIDE_OBJAVY_BOB` | **Herring Hold Cove** | `objavy` | First Mate Barnacle Bob | `SHED_FIRST` • `EMPTY_HAND_FIRST` |
| `SIDE_OBJAVY_TEMPEST` | **Squall's Crow's Nest** | `objavy` | Quartermaster Squall | `TEMPEST_COMBO_CONTRACT` • `COMBO_CONTRACT` |
| `SIDE_PROHIBICIA_TOMMY` | **Two-Hat Speakeasy Backroom** | `prohibicia` | Tommy 'Two-Hats' McGinty | `DOUBLE_WAGER_STAKES` • `GOLD_WAGER` |
| `SIDE_PROHIBICIA_VAELEN` | **Vault Accounting Cellar** | `prohibicia` | Auditor Vaelen | `AUDITOR_INTEREST_TAX` • `SCORE_RACE` |
| `SIDE_ACT_VI_SCRIBES_DOOR` | **The Cellar Below Page Zero** | `act_vi` | The Unnamed Scribe | `ACT_VI_CAROUSEL` • `SCORE_RACE` |

Players open the **Side Contracts Drawer** directly from any Regional Map (`RegionalMap25D` or `PirateOceanMap3D`) or teleport between unlocked chapters and Act VI through the **Chapter Navigator Modal**.

---

## 2. All New Characters & Unique Mechanical Behavior

Eight eccentric AI personalities implemented in [encounter_rules_engine.gd](file:///d:/downpour-godot/scripts/core/encounter_rules_engine.gd) — complemented by **20 Character Dossiers** in [lore_codex_data.gd](file:///d:/downpour-godot/scripts/campaign/lore_codex_data.gd) — express character through actual match mechanics rather than static flavor text:

1. **`WEALTHY_BARON` — Lord Barnabáš of the Golden Goose:** Boasts absurd Kutná Hora silver wealth (`bribe_cost: 35 Fl`). Players can click the live mid-duel **Bribe** button to convert `35 Fl -> +140 Score & -1 Enemy Shield` directly, or defeat him bribe-free to earn the secret `ACH_NO_BRIBE_BARON` (*Velvet Refusal*) achievement.
2. **`UNINVITED_TAXMAN` — Auditor Vaelen:** Spans multiple eras (`antika` & `prohibicia`), audits players holding `>= 120 Fl` on match intro, penalizes bloated end-of-round hands (`AUDITOR_INTEREST_TAX`), and settles mid-duel for `25 Fl -> +75 Score & +10 Reputation` (`ACH_VAELEN_AUDIT`).
3. **`NEARSIGHTED_SCRIBE` — Scribe Ptolemos:** Squints through misfiled rock-crystal spectacles; `20 Fl` ("Hold Torch") bribes him into accidentally exposing 2 AI cards plus `+80 Score`.
4. **`BUREAUCRAT_FILIBUSTER` — Senator Marcus Vexillus:** Levies a `-35%` red-tape penalty against solo numbered plays while rewarding legal loopholes (2+ card combos). Bribeable for `30 Fl`.
5. **`SMUGGLER_RACER` — First Mate Barnacle Bob:** Rejects slow scoring grids in favor of frantic hand-emptying (`EMPTY_HAND_FIRST`). Convinced seagulls work for the Iron Curia; bribeable (`22 Fl`) via Tavern Favor (`+70 Score & -1 Shield`).
6. **`CLUMSY_HIGHROLLER` — Tommy 'Two-Hats' McGinty:** Wears a spare fedora under his trench coat. Aces and Eights rain windfall Florins (`DOUBLE_WAGER_STAKES`), and stunning Tommy spills a double-hat bonus (`15 Fl` "Double-Hat Bet").
7. **`ALCHEMIST_SAVANT` — Lady Zdislava of Kutná Hora:** Distills unstable ink every 2 rounds, rotating the table's active suit clockwise and testing adaptability across mixed decks (`28 Fl` bribe).
8. **`UNNAMED_SCRIBE` — The Unnamed Scribe (`act_vi`):** Presides beneath the Tavern with rotating global laws (`ACT_VI_CAROUSEL`). Explicitly enforces `Oath Unbribable` — clicking Bribe refuses all coin (`bribe_cost: 999`, `"available": false`), forcing tactical mastery.

---

## 3. All Newly Implemented Gameplay Rules & Modifiers

`EncounterRulesEngine` powers **11 distinct rule modifiers** integrated directly into [scoring_engine.gd](file:///d:/downpour-godot/scripts/scoring_engine.gd) and [battle_table_3d.gd](file:///d:/downpour-godot/scripts/battle_table_3d.gd):

- **`PAPYRUS_AUCTION`:** `GULA` (Bells) cards mint `+12 Fl` and `+20` score; drawing from the stock incurs a `4 Fl` scroll fee.
- **`RANK_INVERSION_TIDE`:** Inverts rank math inside `ScoringEngine`: low `7s` strike for `20` base chips while towering `Aces` score only `7`.
- **`SENATE_FILIBUSTER`:** Solo numeric plays lose `-35%` to filing tariffs; `2+` card volleys gain `+30` bonus chips.
- **`ASH_COUNTDOWN`:** Escalates round scores by `+15%/round`, while scorched ash deals `2` hearth damage per round past Round 5.
- **`FLORIN_BUYOUT`:** Turns accumulated Florin treasury directly into duel leverage and shield-breaking Bribe turns.
- **`ALCHEMIST_TRANSMUTE`:** Every 2 rounds, mutates `active_suit_id` clockwise (`CERVEN -> ZELEN -> GULA -> ZALUD`) with an in-match banner cue.
- **`SHED_FIRST`:** Replaces score-target victory with classic *Prší* pure shedding speed (`EMPTY_HAND_FIRST`).
- **`TEMPEST_COMBO_CONTRACT`:** Multi-card combinations gain a `×1.35` gale multiplier.
- **`DOUBLE_WAGER_STAKES`:** Aces and Eights trigger `+15 Fl` windfalls; stun turns spill extra gold from Tommy.
- **`AUDITOR_INTEREST_TAX`:** Carrying `> 5` cards across round boundaries triggers Vaelen's `-6 Fl` interest deduction.
- **`ACT_VI_CAROUSEL`:** Cycles round laws every turn across `Inverted Ranks -> Tempest Combo -> Ash Countdown`.

These pair cleanly with **5 explicit HUD objectives**: `SCORE_RACE`, `EMPTY_HAND_FIRST`, `SURVIVE_ROUNDS`, `COMBO_CONTRACT`, and `GOLD_WAGER`.

---

## 4. All Special Encounters & Branching Tavern Events

Ten branching **Tavern Events** live in [campaign_expansion_data.gd](file:///d:/downpour-godot/scripts/campaign/campaign_expansion_data.gd) and play through [tavern_event_modal.gd](file:///d:/downpour-godot/scripts/ui/tavern_event_modal.gd):

1. `EVT_ANTIKA_SPECTACLES` (*The Misfiled Crystal Lenses*) — Help Ptolemos locate his glasses (`ACH_SPECTACLES_FOUND`) or barter for solar ink.
2. `EVT_ANTIKA_VAELEN` (*An Uninvited Bead-Count in Karnak*) — Sets persistent `npc_memory["vaelen_met"]`, later echoed directly in cross-era UI hints.
3. `EVT_RIM_ZONING` (*Zoning Clause 19-B Dispute*) — Out-bureaucracy Senator Vexillus or pay the municipal seal fee.
4. `EVT_RIM_SPIRKO_APRON` (*The Legend of the Missing Body*) — Reveals lore behind Spirko's skeletal apron (`FAC_IRON_CURIA` vs tavern rumor).
5. `EVT_STREDOVEK_SWAN_BARGE` (*Seven Velvet Cloaks & A Swan Mortgage*) — Co-sign Barnabáš's absurd gilded Vltava swan barge (`npc_memory["barnabas_deal"]`) or refuse politely for lore.
6. `EVT_STREDOVEK_BRUSH` (*The Unburned Sable Brush*) — Delves into Theodoric and Zdislava's 1357 ink experiments.
7. `EVT_OBJAVY_SEAGULL_COURT` (*Trial of the Toga Seagull*) — Indulge Barnacle Bob's nautical paranoia or exploit the confusion.
8. `EVT_OBJAVY_PEDDLER_INVOICE` (*Scorched Handwriting on the Wagon Invoice*) — Exposes clues about Page Zero's missing debtor.
9. `EVT_PROHIBICIA_SOUP_DEED` (*The Clam Chowder Deed Accident*) — Clean soup off Tommy McGinty's vault deed or buy a dubious Syndicate tip.
10. `EVT_PROHIBICIA_VAELEN_FINAL` (*3,200 Years of Accrued Interest*) — Climax thread reconciling Vaelen's cross-era audits before the Sixth Door.

---

## 5. All Humorous, Absurd & Unexpected Elements

Inspired by pillar 3 of the creative directive (with original character absurdities free of real-world ethnic or religious stereotypes):
- **Lord Barnabáš's Swan Barge & Velvet Cloaks:** Wears seven velvet cloaks indoors, scoffs at low-stakes *Prší*, and happily lets rivals buy his shields away with cash bribes — while awarding a tongue-in-cheek achievement (*Velvet Refusal*) if you beat him while keeping your wallet shut.
- **Ptolemos & the Radish Illusion:** Scribe Ptolemos insists your Gula Bell cards are ceremonial Egyptian radishes until someone actually holds a torch over the table (`Hold Torch` bribe).
- **Tommy 'Two-Hats' McGinty:** Keeps an emergency second fedora hidden beneath his jacket purely in case prohibition agents seize the first one, dumping Florins whenever stunned.
- **Trial of the Toga Seagull:** Barnacle Bob prosecutes a harbor gull for espionage on behalf of the Roman Senate.
- **Auditor Vaelen's Uninvited Pocket Audits:** Opens dialogue by immediately snitching on your exact carried Florin count (`%d Fl audited!`).
- **Live MP Bot Emote Banter:** AI bots actively react in real time when human hosts fire emotes like `Misread my lenses!` or `Spare my Florins!`.

---

## 6. All New Narrative Content, Lore Bible & 100-Concept Catalogue

- **[LORE_BIBLE.md](file:///d:/downpour-godot/docs/LORE_BIBLE.md):** Establishes the cosmology of *The Law of Matching Marks*, the Ouroboros Ledger, Five Seals, Four Tavern Classes, canonical terminology rules, and **3 Core Unanswered Mysteries** (*The Smudged Name on Page Zero*, *The Sixth Locked Door*, and *Why Vaelen Knows Your Coin Count*).
- **[CREATIVE_IDEA_CATALOGUE.md](file:///d:/downpour-godot/docs/CREATIVE_IDEA_CATALOGUE.md):** Authored **100 structured concepts (`LOC-01..20`, `CHR-01..20`, `MOD-01..15`, `EVT-01..15`, `FUN-01..10`, `MP-01..10`, `TW-01..10`)**, each with 7 specification fields (**700 documented design points**), paired with an explicit `v0.4.0` vs. `v0.5+` implementation matrix.
- **Act VI Resolution:** Unlocking 15 Lore Fragments or clearing all 5 Seals opens **The Cellar Below Page Zero**, directly confronting The Unnamed Scribe (`ACT_VI_CAROUSEL`, unbribable oath).

---

## 7. All Multiplayer Additions

Implemented across `mp_config.gd`, `mp_authority.gd`, `mp_network.gd`, `mp_history.gd`, `mp_lobby_overlay.gd`, and `mp_battle_table_3d.gd` (`MP_PROTOCOL_VERSION = "0.9.4-chronicles"`):
- **Game Modes:** `Free-For-All`, `2v2 Team Pact` (diagonal allies, anti-friendly-fire enforcement, shared victory), `King of the Table` (crown transfer on heavy strikes, 6-turn hold win condition), and `Co-op Boss Raid` (260 HP Keepers).
- **Round-4 Chaos Events (`CHAOS_EVENTS`):** `Storm Shift`, `Iron Rain`, `Jester's Swap`, `Inverted Tide`, `Ledger Tariff`.
- **Private Secret Objectives (`SECRET_OBJECTIVES`):** `Play 2 Aces`, `Hold 55+ Gold`, `Reach 28+ Shields`, `Hold <= 2 Cards in Hand` (strictly filtered per peer ID in state sync).
- **Tavern Social & Reconnect Layer:** 6 localized Emotes + AI bot replies, live RTT Ping HUD display, `player_uid` identity persistence enabling seamless seat reclaim across player name changes, local Friends Book (`IP:Port` quick-save), and 5 cosmetic `MP_BOUNTIES`.

---

## 8. Tutorial, Onboarding & Pacing Improvements

- **Non-Intrusive Pacing:** Tutorial mode (`tutorial_mode == true`) remains cleanly guarded so newcomers learn vanilla *Prší* rhythm via `Spirko` (`tutorial_ghost_3d`) before hitting any custom `EncounterRulesEngine` barks or Chaos rules.
- **Clarity at a Glance:** Every modified duel surfaces both its active rule and objective in the dedicated `_encounter_rule_pill` HUD badge, accompanied by mid-duel Bribe cost/effect previews and a full itemized post-match telemetry summary.
- **Frictionless Era Switching:** Chapter Navigator eliminates blind hunting across regional maps by summarizing seals, side contracts (`x/2`), events (`x/2`), and Act VI progress in one modal.

---

## 9. New Technical Systems & Architecture

- **`EncounterRulesEngine`:** Decoupled rule metadata + personality registry keeping special duel hooks clean and data-driven rather than hardcoding per-level switches in `battle_table_3d.gd`.
- **`LoreCodexData` & `AchievementManager`:** Static pure-data registries verified independently under headless Godot without SceneTree fragility, cleanly emitting updates over `GameEvents`.
- **`LialoI18n` Extraction Sync:** All expansion strings use `LialoI18n.tr_text`, `tr_field`, and `tr_key` and are indexed deterministically via [extract_i18n.py](file:///d:/downpour-godot/tools/extract_i18n.py) across `ui.json`, `catalog.json`, and `story.json`.

---

## 10. All Created & Modified Project Files

- **Created (`20` files):** `docs/LORE_BIBLE.md`, `docs/CREATIVE_IDEA_CATALOGUE.md`, `EXPANSION_REPORT.md`, `CREATIVE_EXPANSION_REPORT.md`, `scripts/campaign/lore_codex_data.gd(.uid)`, `scripts/campaign/campaign_expansion_data.gd(.uid)`, `scripts/core/encounter_rules_engine.gd(.uid)`, `scripts/core/achievement_manager.gd(.uid)`, `scripts/ui/tavern_event_modal.gd(.uid)`, `tools/verify_lore_and_codex.gd(.uid)`, `tools/verify_campaign_expansion.gd(.uid)`, `tools/verify_mp_expansion.gd`, `tools/capture_v040_expansion_qa.gd`.
- **Modified (`48` files):** `scripts/lialo_catalog.gd`, `scripts/core/game_events.gd`, `scripts/scoring_engine.gd`, `scripts/battle_table_3d.gd`, `scripts/downpour_root.gd`, `scripts/ui/chronicle_codex_panel.gd`, `scripts/ui/regional_map_25d.gd`, `scripts/ui/pirate_ocean_map_3d.gd`, `scripts/mp/{mp_config,mp_history,mp_authority,mp_network,mp_lobby_overlay,mp_battle_table_3d}.gd`, `export_presets.cfg`, `tools/extract_i18n.py`, `tools/verify_alpha_readiness.gd`, `docs/press_kit/BENCHMARK_GPU_REPORT.md`, and all `30` JSON packs across `assets/i18n/{cs,en,zh_CN,es,de,fr,pt_BR,ru,ja,ko}/`.

---

## 11. Testing Results, GPU FPS Benchmarks & Visual QA Evidence

- **Localization QA (`tools/verify_i18n.py --require-all-10`):** **ALL CHECKS PASSED (`0` errors)** across `2,642` keys × `10` locales (`100%` placeholder & FontTools glyph coverage, zero binary `'cs'` comparisons).
- **All 11 Godot Headless Verification Suites:** **0 failures across all 11 suites** (`verify_i18n_runtime` 28/28, `verify_i18n_ui` 46/46, `verify_lore_and_codex` PASS, `verify_campaign_expansion` 98/98, `verify_mp_expansion` 46/46 w/ real `127.0.0.1` ENet UDP loopback, `verify_progression_mp` 13/13, `verify_alpha_readiness` 15/15, `verify_save_migration` 12/12, `verify_engine_overhaul` 47/47, `verify_story_comics` PASS, `verify_hud_and_controls` 27/27).
- **Real OpenGL 3.3 GPU Benchmark (`1920×1080`, RTX 4060):** Lobby `507.9 FPS`, World Map `109.2 FPS`, Regional Map `107.0 FPS`, Active Battle + 3D VFX `61.8 FPS`, 4-Player MP `59.6 FPS`; Ultrawide `3440×1440` `19/19` panels PASS; `0` orphan nodes.
- **Visual QA Screenshots (`1366×768` GPU captures):**
  - [01_codex_factions_and_lore.png](file:///d:/downpour-godot/screenshots/v040_expansion/01_codex_factions_and_lore.png) — 4-Tab Chronicle Codex displaying Factions & 20 Character Dossiers
  - [02_tavern_event_barnabas.png](file:///d:/downpour-godot/screenshots/v040_expansion/02_tavern_event_barnabas.png) — Branching `TavernEventModal` with Lord Barnabáš & live `npc_memory` callback
  - [03_regional_map_side_contracts.png](file:///d:/downpour-godot/screenshots/v040_expansion/03_regional_map_side_contracts.png) — Egypt Regional Map with open Side Contracts Drawer
  - [04_mp_lobby_modes_and_social.png](file:///d:/downpour-godot/screenshots/v040_expansion/04_mp_lobby_modes_and_social.png) — 4-Seat MP Lobby with Mode/Chaos/Secrets bar & Friends/Bounties/Titles popover
- **Standalone Export:** [LIALO.exe](file:///d:/downpour-godot/build/windows/v0.4.0/LIALO.exe) (`529,720,880` bytes / `505.18 MB`).

---

## 12. Incomplete or Unverified Features

1. **Backlog Concepts Intentionally Deferred (`v0.5+`):** As catalogued in `CREATIVE_IDEA_CATALOGUE.md` Section H (`LOC-03, 04, 07, 08, 11, 14, 17, 19, 20`, `CHR-09..13, 15, 17, 18`, `MOD-12, 13, 15`, `EVT-11..15`, `MP-10`), `45` secondary concepts remain reserved for future post-`v0.4.0` updates so every shipped `v0.4.0` mechanic could be fully wired and regression-tested.
2. **Wide-Area Internet Load Testing:** ENet UDP loopback (`127.0.0.1`) and 4-seat local simulation were verified cleanly; cross-continent NAT/packet-loss stress tests over ZeroTier/Radmin depend on external player networks.

---

## 13. Strongest Creative Decisions

1. **Personality Through Economy & Rules (`FLORIN_BUYOUT`, `NEARSIGHTED_SCRIBE`, `UNNAMED_SCRIBE`):** Giving Barnabáš cash-for-shields bribery, Ptolemos hand-revealing torch deals, and The Unnamed Scribe an explicit unbribable refusal turns lore directly into tactical player agency.
2. **Dual Unlock Path to Act VI:** Allowing *The Sixth Locked Door* to open via either mastering all 5 campaign Seal Keepers **or** excavating 15+ Lore Fragments respects both aggressive speedrunners and curiosity-driven explorers.
3. **Rule-Breaking Side Contracts Inside Preserved Regional Hubs:** Keeping the main ladder completely intact while hanging transformative rule-tweaks (`Topsy-Turvy Tide`, `True Prší Dash`) off a clean collapsible Side Contracts drawer delivered maximum variety with zero risk to onboarding pacing.

---

## 14. Additional Ideas Worth Exploring Next

High-leverage picks from the `v0.5+` matrix in [CREATIVE_IDEA_CATALOGUE.md](file:///d:/downpour-godot/docs/CREATIVE_IDEA_CATALOGUE.md):
- **`CHR-19` Grosz the Spectacled Mule:** Traveling neutral event merchant who randomly swaps 1 Relic between players mid-match for comedic chaos.
- **`MOD-12` Pacifist Vow (`VOW_OF_VELVET`) & `MOD-13` Blind Top-Card Gambit:** Extreme challenge contracts for veteran Ascension grinders.
- **`MP-10` Midnight Rain Sudden Death:** Multiplayer sudden-death tiebreaker escalating hearth damage if two tables stall past Turn 18.
- **`TW-10` Ledger Accountant Ending Whisper:** Special Act VI post-victory variation triggered only when heavy Throne choices coincide with high Bribe counts.
