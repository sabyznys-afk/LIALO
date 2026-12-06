# LIALO `v0.4.0` (*Chronicles of the Eternal Table*) — Independent AAA-Level Gameplay & Expansion Audit

**Audit Methodology:** Read-only code, data, asset, build, telemetry, and screenshot evaluation (**70% critical / 30% realistically optimistic**).  
**Target Build Inspected:** [LIALO.exe](file:///d:/downpour-godot/build/windows/v0.4.0/LIALO.exe) (`529,720,880` bytes / `505.18 MB`, Godot `4.7.2-stable`, OpenGL `3.3.0 Compatibility`)  
**Repository State:** Branch `expansion/v0.4.0-chronicles` at commit `f93a89f` (untouched; zero project files altered during this audit).

---

## 1. Executive Summary

**Core Audit Question:** *If an independent player downloaded LIALO `v0.4.0` today, would they genuinely enjoy the experience, remember it, and want to keep playing?*

**Verdict:** **They would be intrigued during their first 30 minutes, entertained by the novelty for an hour or two, and noticeably disillusioned once the systemic cracks show through.**

LIALO possesses a rare, genuine hook: pairing traditional Central European *Prší* (*Barva / Hodnota*, `7 +2 Draw`, `8 Infinity`, `Queen Wild`, `Ace Execution`) with a moody, candlelit woodcut tavern table and deckbuilder synergies (`MAGE` / `KNIGHT` / `THIEF` / `MERCHANT`, card infusions, table relics, and physical 3D sword wagers). Unlike generic roguelike clones, the *feel* of slamming three Aces across an oak table at a 2.5D ink-illustrated Pharaoh has real personality.

However, the **`v0.4.0` Chronicles Expansion** falls straight into **width-over-depth expansion syndrome**. The previous development team prioritized checking quantity boxes—adding dozens of JSON strings, static data tables, mode badges, and isolated unit assertions—over verifying whether those mechanics actually alter play end-to-end. Beneath the surface, critical wiring bugs quietly break alternate campaign objectives (`battle_table_3d.gd:19237`), mis-time tax penalties (`battle_table_3d.gd:19358`), silently swallow unlock events (`achievement_manager.gd`, `lore_codex_data.gd`) with zero UI feedback, leave `13` of `28` achievements permanently dead, run a "Co-op Raid Boss" on standard bot AI (`mp_authority.gd:1348`), and bloat two monolithic scripts (`battle_table_3d.gd` and `downpour_root.gd`) to nearly `30,000` lines combined.

The foundation deserves preservation; the `v0.4.0` layer needs triage, wiring fixes, and genuine mechanical depth before adding a single new chapter.

---

## 2. Project and Build Verification

### Development Claims vs. Actual Implementation Audit

| Claimed Addition | What Actually Exists on Disk | Honest Reality Check |
| :--- | :--- | :--- |
| **25 collectible Lore Fragments** | Confirmed: `LORE_01`..`LORE_25` in [lore_codex_data.gd](file:///d:/downpour-godot/scripts/campaign/lore_codex_data.gd); all `25` reachable via `sync_progression_lore()` or [campaign_expansion_data.gd](file:///d:/downpour-godot/scripts/campaign/campaign_expansion_data.gd). | Mechanically obtainable, **zero in-game unlock notifications**, passive Codex cards only. |
| **5 historical Factions** | Confirmed: `FAC_SOLAR_SCRIBES`, `FAC_IRON_CURIA`, `FAC_BOHEMIAN_GUILD`, `FAC_TEMPEST_BRETHREN`, `FAC_BLACK_LEDGER`. | Numeric reputation meters exist (`get_faction_rep`), **zero gameplay impact** outside achievement checks and tab 2 text. |
| **11 character profiles** | Actually **`20` Character Dossiers** in `LoreCodexData.CHARACTER_DOSSIERS` + **`8` NPC personalities** in [encounter_rules_engine.gd](file:///d:/downpour-godot/scripts/core/encounter_rules_engine.gd). | Rich flavor dossiers, but **all 8 expansion bosses share the exact same generic combat AI loop**. |
| **10 optional Side Missions + Character Contracts** | Confirmed: `10` Side Contracts (`SIDE_ANTIKA_PTOLEMOS`..`SIDE_PROHIBICIA_VAELEN`) in [campaign_expansion_data.gd](file:///d:/downpour-godot/scripts/campaign/campaign_expansion_data.gd). | Good rule ideas (`RANK_INVERSION_TIDE`, `FLORIN_BUYOUT`), **critically undermined by objective/rule wiring bugs**. |
| **10 interactive branching Story Events** | Confirmed: `10` events (`EVT_ANTIKA_SPECTACLES`..`EVT_PROHIBICIA_VAELEN_FINAL`) via [tavern_event_modal.gd](file:///d:/downpour-godot/scripts/ui/tavern_event_modal.gd). | Clean modal UX and `npc_memory` tracking, limited to static 2-choice popups on map button clicks. |
| **Act VI epilogue** | `SIDE_ACT_VI_SCRIBES_DOOR` vs. The Unnamed Scribe (`ACT_VI_CAROUSEL`). | **Anti-climactic:** reuses the medieval (`stredovek`) visual arena; awards no bespoke comic, cutscene, or ending screen. |
| **3 additional Multiplayer modes** | Confirmed: `TEAM_2V2`, `KING_OF_TABLE`, `COOP_RAID` alongside `FFA` in [mp_config.gd](file:///d:/downpour-godot/scripts/mp/mp_config.gd) & [mp_authority.gd](file:///d:/downpour-godot/scripts/mp/mp_authority.gd). | `TEAM_2V2` ally protection works; `KING_OF_TABLE` and `COOP_RAID` are shallow rule stubs lacking bespoke AI or UI. |
| **24 achievements** | Actually **`28` achievements** in [achievement_manager.gd](file:///d:/downpour-godot/scripts/core/achievement_manager.gd). | All `28` have evaluation paths (`15` via direct `unlock()` calls across scripts and `13` inside `evaluate_profile_milestones()`), **yet `0` UI listeners subscribe to `achievement_unlocked`**—unlocks happen invisibly with no toast feedback. |
| **Campaign navigation & QOL** | Chapter Navigator modal (`downpour_root.gd:2010`), Quick Deck Switcher (`downpour_root.gd:6048`), Side Contracts drawer, `telemetry_summary`. | Chapter Navigator & Drawer work cleanly; **`telemetry_summary` is computed at `downpour_root.gd:1719, 1782` and never displayed in any UI overlay**. |
| **10-language localization** | `2,642` keys × `10` locales (`cs, en, zh_CN, es, de, fr, pt_BR, ru, ja, ko`), passing `tools/verify_i18n.py --require-all-10`. | JSON packs are complete, **but live gameplay leaks untranslated English strings** in MP lobby, server banners, and non-literal `_tr()` calls. |
| **Automated verification** | `11` headless Godot suites + Python i18n check + GPU benchmark. | Suites test isolated functions and pass—exposing a false sense of security because integration bugs escaped every suite. |

### Standalone Windows Binary Execution Verification
Launching [LIALO.exe](file:///d:/downpour-godot/build/windows/v0.4.0/LIALO.exe) directly from disk confirmed:
- **Boot & Renderer:** Initialized cleanly (`PID=12052`, `Alive=True` after 6s) under `Godot Engine v4.7.2.stable.official` on `OpenGL 3.3.0 NVIDIA 610.88` (`NVIDIA GeForce RTX 4060`) with **zero `STDERR` errors**.
- **Real OS Memory Footprint vs. Internal Metric:** At idle startup, Windows Task/Process counters measured **`684.1 MB` Working Set** and **`1,249.7 MB` Private Memory Commit**, sharply higher than the `218.6 MB` static memory figure cited in [BENCHMARK_GPU_REPORT.md](file:///d:/downpour-godot/docs/press_kit/BENCHMARK_GPU_REPORT.md). For an indie 2D/low-poly 3D card game at idle, a `1.25 GB` private commit footprint is heavy.

---

## 3. Actual Gameplay Evaluation

### What Works Well
- **Core *Prší* Combo-Slam Loop ([battle_table_3d.gd](file:///d:/downpour-godot/scripts/battle_table_3d.gd), [scoring_engine.gd](file:///d:/downpour-godot/scripts/scoring_engine.gd)):** Traditional Czech rules translate surprisingly well into roguelike combat. Holding `8` chains or bluffing a `7` draw-stack while lining up 3–4 matching Aces creates genuine tension, amplified by Knight shields, Thief card steals/peeks, Mage charge stacking, and physical table props.
- **Physical Table Identity:** Sword wagering, 3D card placement, candlestick lighting, and challenge animations give solo matches tactile charm that purely flat 2D card games lack.

### Critical Combat & Rule Bugs Verified in Code
1. **`SCORE_RACE` Silently Bypasses All 4 Alternate Objectives (`battle_table_3d.gd:19237`):**  
   In `_check_match_end()`, even when `active_objective_type` is `EMPTY_HAND_FIRST`, `SURVIVE_ROUNDS`, `COMBO_CONTRACT`, or `GOLD_WAGER`, the victory branch checks:
   ```gdscript
   if ko_win or player_score >= target_score or time_up_win or obj_win:
   ```
   Because `player_score >= target_score` remains active unconditionally, a player in **True Prší Dash** (`"Forget score! Empty your hand cleanly!"`) or **Survive 4 Rounds** still wins automatically by scoring normal points—or conversely can ignore the stated contract entirely! Worse, `obj_loss` only triggers when `EMPTY_HAND_FIRST` sees `ai_hand <= 0`; losing by failing `COMBO_CONTRACT` or `GOLD_WAGER` is impossible.
2. **`AUDITOR_INTEREST_TAX` Taxes Newly Dealt Hands Instead of Leftover Cards (`battle_table_3d.gd:19358–19363`):**  
   In `_check_match_end()`, when someone empties their hand, `_deal_new_3d_round()` runs *first* (resetting `player_hand` to a fresh round hand), and `EncounterRulesEngine.step_round_rule("AUDITOR_INTEREST_TAX", ..., {"player_hand_size": player_hand.size()})` runs *afterward*. As a result, Vaelen never measures whether the player hoarded `> 5` cards at round end—it measures the freshly dealt hand!
3. **`PAPYRUS_AUCTION` Draw Tax Is Missing (`encounter_rules_engine.gd:24`):**  
   The rule tooltip promises *"Gula (Bells) plays mint +12 Fl and +20 Score; draw piles charge a 4 Fl scroll tax"*. Searching all calls to `EncounterRulesEngine`, the `-4 Fl` draw-pile penalty is **never implemented anywhere** when drawing from the deck. Only the positive `+12 Fl` / `+20 Score` payout runs.
4. **Incomplete Bribe Effects & Unchecked Victory Threshold (`battle_table_3d.gd:11136–11151`):**  
   - `execute_mid_duel_bribe()` grants `score_gain`, `ai_shields` reduction, and `rival_cards_revealed_turns`, **completely ignoring** `rep_gain` (`Settle Audit: +10 Rep` for Auditor Vaelen never adds faction reputation!) and **completely ignoring** `stun_bonus` (`Double-Hat Bet: +90 Score & Stun Jackpot` never stuns or grants bonus jackpot!).
   - Calling `execute_mid_duel_bribe()` increments `player_score` without calling `_check_match_end()`, leaving a bribed lethal score hanging awkwardly until the player makes another play or passes.
5. **Duel Gold Loss Disconnect (`downpour_root.gd:1729–1732`):**  
   When the player spends Florins mid-duel via bribes or gets taxed (`duel_gold_delta < 0`) and **loses** the match, `_on_match_lost_details()` awards `consolation_gold` without applying `duel_gold_delta`, meaning players can bribe recklessly on doomed runs and lose zero campaign Florins upon defeat!

---

## 4. Campaign Audit

Is the campaign genuinely varied, or is it the same card battle wearing different hats? **Mostly the latter, with isolated flashes of cleverness.**

- **Era Identity (Visual vs. Mechanical):** Visually, Ancient Egypt, Rome, 1357 Bohemia, Pirate Caribbean, and 1929 Chicago look distinct across maps ([03_regional_map_side_contracts.png](file:///d:/downpour-godot/screenshots/v040_expansion/03_regional_map_side_contracts.png)) and 2.5D portraits. Mechanically, however, the **20 main campaign stages** mostly swap `target_score`, starting HP, and one `boss_mod`. Once you build a strong 3-Ace or Queen-heavy combo deck in `DeckBuilderPanel`, 80% of main encounters play identically.
- **Side Contracts (`10` stops):** Conceptually, `v0.4.0` identified the exact right cure—rule-bending stops like `RANK_INVERSION_TIDE` (making `7s` worth `20` and `Aces` worth `7`) and `ALCHEMIST_TRANSMUTE` (rotating the active suit every 2 rounds). In practice, only `RANK_INVERSION_TIDE`, `SENATE_FILIBUSTER`, `ASH_COUNTDOWN`, `ALCHEMIST_TRANSMUTE`, and `DOUBLE_WAGER_STAKES` tangibly alter tactical decisions during play. The remaining contracts break or flatten out because of the `player_score >= target_score` objective bypass (`SHED_FIRST`, `SURVIVE_ROUNDS`, `COMBO_CONTRACT`, `GOLD_WAGER`), missing draw tax (`PAPYRUS_AUCTION`), and mistimed hand tax (`AUDITOR_INTEREST_TAX`).
- **Tavern Events (`10` encounters):** `TavernEventModal` ([02_tavern_event_barnabas.png](file:///d:/downpour-godot/screenshots/v040_expansion/02_tavern_event_barnabas.png)) adds welcome levity and cross-era continuity (`vaelen_met`, `barnabas_deal` callbacks). Yet mechanically every event is a self-contained static 2-button transaction clicked from a top-bar `EVENT` button on the regional map—never triggered naturally at campaign nodes, never multi-step, and rarely altering the upcoming fight itself beyond flat Florins/infusions.
- **Act VI Epilogue (`SIDE_ACT_VI_SCRIBES_DOOR`):** **Major disappointment.** Reaching `15` Lore Fragments or clearing all 5 Seals unlocks *The Sixth Locked Door*. Instead of a bespoke cellar table, unique audio/lighting shift, dramatic confrontation comic, and true final ending epilogue, the encounter simply launches a `stredovek` Side Contract (`target_mult: 1.50`), sets `_return_to_region_after_match = false`, and routes victory through the same post-match victory screen (`ACH_SIXTH_DOOR`) with **no bespoke cutscene or story resolution** for The Unnamed Scribe or Page Zero.

---

## 5. Story and Lore Audit

### Genuine Narrative Strengths
- **Coherent High Concept ([LORE_BIBLE.md](file:///d:/downpour-godot/docs/LORE_BIBLE.md)):** Framing *Prší*'s rules (`Law of Matching Marks`) as cosmic debt law binding sovereigns inside an out-of-time five-hearth tavern is genuinely clever. Ties between `King Charles IV`, `Magister Theodoric`, the `1357 Karlštejn Pact`, and the `Scribe of Page Zero` give the Central European roots real literary flavor.
- **Central Mysteries:** Who signed Page Zero, why Auditor Vaelen stalks all five eras tracking your Florins, and why Theodoric is trapped between Dawn and Throne create legitimate curiosity.

### Severe Narrative Weaknesses
1. **Zero Systemic Consequence for Faction Reputation:** Searching all 62 scripts shows `LoreCodexData.get_faction_rep()` is called in **one single place** ([chronicle_codex_panel.gd:96](file:///d:/downpour-godot/scripts/ui/chronicle_codex_panel.gd#L96)) to render text (`[Neutral: +0]`). Reaching *Exalted (+65)* or *Hostile (-25)* with `The Iron Curia`, `Bohemian Guild`, or `Black Ledger Syndicate` alters **zero prices in the Peddler shop, zero card drafts, zero rival dialogues, and zero campaign endings**.
2. **Lore Locked in a Menu Reading Room:** Unlocking Lore Fragments or Faction Reputation emits `GameEvents.lore_unlocked` / `faction_rep_changed`—to **zero UI subscribers**. Players aren't told in the moment that a fragment unlocked, why it matters, or what shifted. Reading 25 plain wall-of-text cards inside a scrollable panel (`01_codex_factions_and_lore.png`) feels like homework, not environmental storytelling.
3. **Unresolved Plot Payoffs:** *LORE_BIBLE.md* builds up Page Zero and Auditor Vaelen as major mysteries, yet Act VI offers zero dialogue epilogue answering Page Zero, and Vaelen behaves identically whether you owe him money, paid him in Egypt, or cheated him in Chicago.

---

## 6. Character Audit

### Standout Personalities (Thematically)
- **Magister Theodoric & Spirko:** Grounded core framing duo with consistent cynical-painter vs. impatient-skull banter.
- **Lord Barnabáš of the Golden Goose & Tommy "Two-Hats" McGinty:** Genuinely funny, original historical caricatures—Barnabáš mortgaging a gilded swan barge on the Vltava while buying shields in cash, and Tommy wearing a backup fedora in case Prohibition enforcers seize his first hat—avoiding lazy clichés.
- **Auditor Vaelen & Scribe Ptolemos:** Strong comic premises (auditing the player's actual Florin total; mistaking Bell coins for radishes without spectacles).

### Critical Shortcoming: Personality Ends at the Bark Box
Aside from a one-off `CLUMSY_HIGHROLLER` check granting `+20 Fl` when the player plays an Ace (`battle_table_3d.gd:15350`), `starting_shield`, and the `Bribe` label, **none of the 8 expansion NPCs actually *plays* differently**:
- Scribe Ptolemos does **not** misread suits/ranks or expose his own cards organically when blinding glare hits—he runs the identical campaign AI.
- Senator Marcus Vexillus does **not** cast filibuster counter-decrees or prioritize defense—his rule penalty runs passively regardless of who sits opposite you.
- First Mate Barnacle Bob runs normal battle AI rather than aggressively racing to empty his hand (`SHED_FIRST` checks `ai_hand.is_empty()` only incidentally).
- Furthermore, side bosses reuse the base 2.5D era opponent art (`Amenhotep`, `Caesar`, `Charles IV`, etc.), creating cognitive dissonance when "Lady Zdislava" or "The Unnamed Scribe" appears on screen using an older male king's portrait.

---

## 7. Multiplayer Audit

Multiplayer (`MP_PROTOCOL_VERSION = "0.9.4-chronicles"`) is **technically earnest**—authoritative host resolution, real ENet UDP peer management, active 3-bot tabletop turns, and a solid `player_uid` reconnect path (`mp_network.gd:687–711`) all work at the protocol level. **As a standalone game product, however, `v0.4.0` multiplayer feels half-baked and visually jarring.**

### Mode-by-Mode Breakdown
- **Tavern Brawl (`FFA`):** Playable core with crisp Ace execution / Witch-Glass mirror parries and Ghost-turn hexes (`_bot_ghost_act`). Weakened by visual disconnect and stale bot AI (`_perform_bot_turn` ignores tactical targeting nuances beyond picking highest-HP non-ally).
- **2v2 Tavern Pact (`TEAM_2V2`):** `are_allies()` prevents friendly damage (`mp_authority.gd:848, 926`) and declares shared team victory (`mp_authority.gd:1299`). **Failings:** Zero teammate indicator pills on the 3D table (`13b_mp_arena.png` gives no hint who your partner is), no shared card/shield passing or combo assist mechanics, and bots have zero cooperative strategy beyond not hitting their partner.
- **King of the Table (`KING_OF_TABLE`):** Seat 0 (the Host!) starts as King **by default** (`mp_authority.gd:54`) with `+20` bonus starting shields and a `+25%` damage multiplier (`mp_authority.gd:95, 930`), needing only `6` turns alive to win (`mp_authority.gd:1285`). Wait—because players deal damage infrequently in defensive hands, **starting the Host with 35 Shields + 25% extra damage creates heavy Seat-0 bias**, there is **zero bonus bounty** for dethroning the King, `mode_badge_lbl` displays `"KING 0/6"` without naming *which seat holds the Crown*, and no 3D crown model or glow marks the King at the table.
- **Co-op Seal Raid (`COOP_RAID`):** **Severely underdeveloped ("UI & stat scaling disguised as a mode").** Seat 3 is renamed `"The Keeper [RAID BOSS]"`, given `260 HP` (`30 Shields`), flagged `team_id = 1`, and then... **runs the exact same 45-line `_perform_bot_turn()` (`mp_authority.gd:1348`) as every regular bot**, using standard MP decks and normal card draws. There are no multi-phase Seal Boss mechanics, no boss attack telegraphs, no AoE attacks, and no dedicated Raid Boss health frame. Winning grants a plain `"Raiders Victory"` banner with zero campaign Seal lore tie-in.

### Chaos, Secret Objectives, Emotes & Social Polish
- **Dead `CHAOS_EVENT` VFX & Mislabeled Effect:** `mp_authority.gd:918` emits `{"type": "CHAOS_EVENT", ...}`, yet `mp_battle_table_3d.gd` never handles `"CHAOS_EVENT"` in VFX playback; banners broadcast hardcoded English text to non-English clients; and `CHAOS_INVERT_RANKS` (`"Inverted Tide"`) **does not invert ranks at all**—it lazily adds `+6` flat damage (`mp_authority.gd:932–933`).
- **`cosmetic_title` Ghost Feature:** You can unlock 28 titles and cycle `_selected_cosmetic_title` in the MP lobby, and `MpAuthority` stores `"cosmetic_title"` inside `seats`—**but `mp_battle_table_3d.gd` and `mp_lobby_overlay.gd` seat cards never display rival players' cosmetic titles**.
- **UI & Bug Slips Visible in Captures:**
  - Double `[BOT] [BOT]` tag bug (`04_mp_lobby_modes_and_social.png`): `mp_network.gd:441` embeds `[BOT]` into the bot's name, and `mp_lobby_overlay.gd:1560–1561` appends `[BOT]` a second time (`"Baron Černý [BOT] [BOT]"`).
  - Opening the Social Popover ([04_mp_lobby_modes_and_social.png](file:///d:/downpour-godot/screenshots/v040_expansion/04_mp_lobby_modes_and_social.png)) covers the host status pill, `"COPY CODE"` button, and top-right seat ready button.
  - LAN/VPN/ZeroTier/Radmin manual IP entry remains a high barrier to casual play.

---

## 8. Quality of Life and Player Experience

The Alpha Lobby (`02_lobby.png`), 3D Settings Desk, and `.bak` save protection remain clean and should **not** be rebuilt. Outside them, `v0.4.0` introduces real UX friction:

1. **Silent Progress / Notification Vacuum:** `GameEvents` defines `achievement_unlocked`, `lore_unlocked`, and `faction_rep_changed`—and **nothing subscribes to them**. Completing an achievement mid-run or unlocking a Lore Fragment gives **zero visual toast or celebratory chime** until you manually dig into the Chronicle Codex.
2. **Orphaned Post-Match Telemetry (`telemetry_summary`):** [downpour_root.gd:1719, 1782](file:///d:/downpour-godot/scripts/downpour_root.gd#L1719) computes `BattleTable3DScript.format_telemetry_breakdown()` (Base/Resonance/Infusion/Relics/Rule/Turns/Bribes/MVP) and assigns it to `_last_match_details["telemetry_summary"]`—which **nothing reads or renders on any victory or defeat screen**.
3. **Un-equippable Cosmetic Titles in Solo Codex:** [chronicle_codex_panel.gd:126](file:///d:/downpour-godot/scripts/ui/chronicle_codex_panel.gd#L126) shows a `*` beside `equipped_title`, with zero button to actually *change* `equipped_title` inside the Codex. Players can only cycle titles inside the MP Social popover!
4. **Live HUD Clipping & Clutter Observed in Screenshots:**
   - [07_battle_egypt_hud_props.png](file:///d:/downpour-godot/screenshots/overhaul_qa/07_battle_egypt_hud_props.png): Top-left sub-header `"Výhra: Cíl bodů NEBO Prázdná ruka..."` vertically clips the bottom edge; the tilted 3D desk plaque for Amenhotep is unreadable at camera angle.
   - [13b_mp_arena.png](file:///d:/downpour-godot/screenshots/overhaul_qa/13b_mp_arena.png): `Sestra Mlh [BOT]`'s 3D floating seat text overlaps her fanned cards, card edition badges on the right (`KNIGHT`) clip horizontally to `KNIGH`, and the player's `TVŮJ TAH: 35s` bottom-left panel shows heavy frame stacking.
   - [02_lobby.png](file:///d:/downpour-godot/screenshots/overhaul_qa/02_lobby.png): Displays `Closed Beta v0.3.0` watermark on older capture and renders subtle `azS` hotkey hints dimly across dark plank buttons.
   - [01_codex_factions_and_lore.png](file:///d:/downpour-godot/screenshots/v040_expansion/01_codex_factions_and_lore.png): Functional dark walnut cards, clean typography, good contrast, though scrolling 5 huge cards + 20 dossiers in one flat VBox lacks search, filters, or jump anchors.

---

## 9. Technical and Visual Audit

### Godot Architecture & Maintainability
- **Critical Monolith Problem:** Two scripts dominate the `77,186`-line codebase: [battle_table_3d.gd](file:///d:/downpour-godot/scripts/battle_table_3d.gd) (**`20,377` lines**) and [downpour_root.gd](file:///d:/downpour-godot/scripts/downpour_root.gd) (**`8,860` lines**)—accounting for **`37.9%` of all code across `62` scripts**. That monolithic coupling directly explains why `AUDITOR_INTEREST_TAX`, `execute_mid_duel_bribe()`, `telemetry_summary`, and `obj_win` suffered integration misses despite clean helper modules (`EncounterRulesEngine`, `LoreCodexData`).
- **Positives:** `SaveStore` atomic `.bak` recovery, strict `--dev` gating (`verify_save_migration.gd`), backward-compatible Save v3 normalization (`lialo_catalog.gd`), and `Toon` shader/material caching are genuinely well-engineered.

### Performance & Memory
- **Frame-Time Reality ([BENCHMARK_GPU_REPORT.md](file:///d:/downpour-godot/docs/press_kit/BENCHMARK_GPU_REPORT.md)):** While the Lobby hits `507.9 FPS` on an **RTX 4060** at `1080p`, **Active Battle drops to `61.8 FPS` (`1% Low 37.3 FPS`)** and **4-Player MP sits at `59.6 FPS` (`1% Low 47.5 FPS`)**. On a desktop RTX 4060, hovering right at `60 FPS` means laptops, Steam Deck, or integrated GPUs will drop into choppy `25–40 FPS` territory during VFX-heavy turns.
- **RAM Budget:** `1,249.7 MB` OS private memory commit at idle boot is disproportionately large and signals eager scene/texture residency or uncompressed asset buffers.

### Localization Quality Across 10 Languages
While `python tools/verify_i18n.py --require-all-10` passes (`2,642` keys × `10` locales, `100%` glyph coverage across bundled serif/CJK/Cyrillic/symbol fonts), our string audit uncovered genuine runtime cracks:
1. **Hardcoded English Leaks in Runtime MP & UI:** `mp_lobby_overlay.gd:1507` (`"Rules: Balanced Arena"`), `1580` (`"%s • %d Power • %d Relics"`), `mp_authority.gd` (`banner_text` chaos/usurp/victory/disconnect strings), and `[HOST]`/`[PLAYER]`/`[BOT]` tags ignore `LialoI18n`.
2. **Mixed-Language Card/Stat Badges:** In Czech `13b_mp_arena.png`, the HUD simultaneously displays Czech `ŠT 15 / Karty 6` in 3D space alongside English `SH 6C / +20 pts` in the top-right seat list and `Tavern Brawl Begun!` banner.
3. **59 Flagged Non-Literal `_tr()` Calls & Untranslated Keys:** `extract_i18n.py` flagged `59` dynamic `_tr()` calls not present in JSON packs; non-trivial English strings also remain untranslated in localized packs (`de/ui.json` contains `"Phase 2 in %d HP: %s"` and `"AUDIO & GAMEPLAY"`, while `fr`/`es`/`pt_BR` have `14–29` strings `>= 12 chars` identical to English—mostly format templates like `"+5 pts • +15g"`).
4. **Long-Locale Expansion:** `fr` (`2.50x`), `es` (`2.40x`), `ru` (`2.25x`), and `pt_BR` (`2.20x`) stretch short labels significantly, explaining minor tight fits though `verify_i18n_ui.gd` reports `0` container overflow faults across DE/RU/ZH_CN/JA/KO.

### Visual Consistency
- **Jarring Cross-Mode Art Clash:** Solo battles (`07_battle_egypt_hud_props.png`) and Regional Maps (`03_regional_map_side_contracts.png`) showcase cohesive, hand-inked parchment woodcut illustrations paired with warm brass/walnut UI. By contrast, Multiplayer (`13b_mp_arena.png`) places glossy, chunky low-poly 3D plastic mannequins (`CHAR_MONARCH`, `CHAR_JESTER`, `CHAR_MISTBLADE`) at the same tavern table, looking like two different games glued together.

---

## 10. Features vs. Quality Assessment

Automated unit tests verified isolated helper functions (`EncounterRulesEngine`, `LoreCodexData`, `MpAuthority`), **not integrated real gameplay**: none of the `98` checks in `verify_campaign_expansion.gd` launched an actual `BattleTable3D` match end-to-end to notice that `player_score >= target_score` overrides `EMPTY_HAND_FIRST`, or noticed that `telemetry_summary` never renders on screen.

| Feature | Exists in code | Functionally verified | Actual gameplay quality | Assessment |
| :--- | :--- | :--- | :--- | :--- |
| **Core *Prší* Combo-Slam Combat** | Yes (`battle_table_3d.gd`, `scoring_engine.gd`) | Yes (live boot + `verify_progression_mp`, `verify_hud_and_controls`) | High strategic charm, sluggish FPS floor (`37.3 FPS` 1% low on 4060) | **1. Fully implemented and genuinely valuable.** |
| **Regional 2.5D Maps + Side Contracts Drawer** | Yes (`regional_map_25d.gd`, `pirate_ocean_map_3d.gd`) | Yes (`03_regional_map_side_contracts.png`, `verify_campaign_expansion`) | Clean cartography UI, smooth contract access | **1. Fully implemented and genuinely valuable.** |
| **`RANK_INVERSION_TIDE` & `ALCHEMIST_TRANSMUTE` Rules** | Yes (`scoring_engine.gd`, `encounter_rules_engine.gd`) | Yes (`verify_campaign_expansion`) | Genuinely alters card evaluation & deck rhythm | **1. Fully implemented and genuinely valuable.** |
| **UID Reconnect & RTT Ping (`player_uid`)** | Yes (`mp_network.gd`, `mp_history.gd`) | Yes (`verify_mp_expansion` loopback) | Solves disconnects reliably, LAN/VPN friction remains | **1. Fully implemented and genuinely valuable.** |
| **Branching `TavernEventModal` (10 Events)** | Yes (`tavern_event_modal.gd`, `campaign_expansion_data.gd`) | Yes (`02_tavern_event_barnabas.png`, `verify_campaign_expansion`) | Funny & readable, but isolated menu popups w/ light stakes | **3. Implemented but repetitive or shallow.** |
| **4-Tab Chronicle Codex Panel** | Yes (`chronicle_codex_panel.gd`) | Yes (`01_codex_factions_and_lore.png`, `verify_lore_and_codex`) | Functional archive, lacks search/filters & title equipping | **3. Implemented but repetitive or shallow.** |
| **Chapter Navigator & Quick Deck Switcher** | Yes (`downpour_root.gd:1993–2110`) | Partial (menu calls only, no full UI visual capture) | Useful navigation shortcut; deck button lacks active deck preview | **1. Fully implemented and genuinely valuable.** |
| **5 Historical Factions & Reputation** | Yes (`lore_codex_data.gd`) | Yes (`verify_lore_and_codex`) | Zero gameplay/shop/ending impact anywhere in the game | **3. Implemented but repetitive or shallow.** |
| **8 Expansion NPC Personalities** | Yes (`encounter_rules_engine.gd`) | Yes (`verify_lore_and_codex`, `verify_campaign_expansion`) | Great writing, virtually zero unique AI play behavior | **3. Implemented but repetitive or shallow.** |
| **Live Mid-Duel Bribe Mechanic** | Yes (`battle_table_3d.gd:11126`) | Partial (`score_gain`/shields tested; rep, stun & loss delta broken) | Fun concept hampered by dropped rep/stun & un-triggered win check | **4. Partially implemented.** |
| **4 Alternate Victory Objectives (`EMPTY_HAND_FIRST`, etc.)** | Yes (`encounter_rules_engine.gd`) | No true integration test | Bypassed by `player_score >= target_score` in `battle_table_3d.gd:19237` | **6. Broken or unreliable.** |
| **`AUDITOR_INTEREST_TAX` & `PAPYRUS_AUCTION` Draw Tax** | Partial (`encounter_rules_engine.gd`) | No true integration test | Hand tax checks freshly dealt cards; 4 Fl draw tax missing completely | **6. Broken or unreliable.** |
| **Act VI Epilogue (`SIDE_ACT_VI_SCRIBES_DOOR`)** | Yes (`campaign_expansion_data.gd:242`) | Partial (`unlock` logic verified, ending flow shallow) | Standard duel in reused `stredovek` arena w/ zero comic/epilogue | **3. Implemented but repetitive or shallow.** |
| **28 Achievements & Cosmetic Titles** | Yes (`achievement_manager.gd`) | Yes (`verify_lore_and_codex`) | Unlock silently (`0` toast listeners); titles invisible in MP battle | **4. Partially implemented.** |
| **Post-Match Telemetry Breakdown (`telemetry_summary`)** | Partial (`downpour_root.gd:1719`) | Helper string only | Computed and stored, never displayed in any UI modal | **4. Partially implemented.** |
| **2v2 Tavern Pact (`TEAM_2V2`)** | Yes (`mp_authority.gd`) | Yes (`verify_mp_expansion`) | Ally block works, zero team HUD/partner visual cues or synergy | **3. Implemented but repetitive or shallow.** |
| **King of the Table (`KING_OF_TABLE`)** | Yes (`mp_authority.gd`) | Yes (`verify_mp_expansion`) | Snowballing Seat-0 advantage, zero King name/crown indicator in HUD | **2. Implemented but poorly designed.** |
| **Co-op Seal Raid (`COOP_RAID`)** | Yes (`mp_authority.gd`) | Yes (`verify_mp_expansion`) | Plain 260 HP bot running standard AI—no boss phases/mechanics | **2. Implemented but poorly designed.** |
| **Round-4 Chaos Events & Secret Objectives** | Yes (`mp_authority.gd`) | Yes (`verify_mp_expansion`) | `CHAOS_INVERT_RANKS` doesn't invert ranks; missing VFX; English-only banners | **4. Partially implemented.** |
| **MP Friends Book & 5 Cosmetic Bounties** | Yes (`mp_history.gd`, `mp_lobby_overlay.gd`) | Yes (`04_mp_lobby_modes_and_social.png`) | Working CRUD/counters; popover overlaps lobby seat controls & `[BOT] [BOT]` bug | **2. Implemented but poorly designed.** |
| **10-Language Localization (`LialoI18n`)** | Yes (`2,642` keys × 10 JSONs) | Yes (`verify_i18n.py`, `verify_i18n_runtime/ui`) | Strong core packs, leaked English MP banners & mixed badges in live UI | **4. Partially implemented.** |

---

## 11. Professional Game Critic Scoring

| Category | Score | Justification Backed by Direct Evidence |
| :--- | :---: | :--- |
| **Core Gameplay** | **7.0 / 10** | Traditional Czech *Prší* Combo-Slam enhanced with Class Resonances, Relics, and 3D Sword Wagers is punchy and distinctive, though crippled in `v0.4.0` stops by scoring/objective bugs. |
| **Gameplay Depth** | **6.0 / 10** | Good card-class and deckbuilding depth (`DeckBuilderPanel`, infusions, 15 power cards), held back by expansion bosses and MP modes failing to push tactical adaptation beyond standard score racing. |
| **Campaign Design** | **5.0 / 10** | Solid 5-era structure and cartography maps, dragged down by repetitive base stages, bypassed alternate objectives (`battle_table_3d.gd:19237`), and an anti-climactic Act VI contract reuse. |
| **Story and Lore** | **5.5 / 10** | `LORE_BIBLE.md` has a standout premise (Ouroboros Debt Ledger + 1357 Prague Pact), yet the game delivers it as passive Codex reading cards with zero faction reactivity and no Act VI narrative resolution. |
| **Character Design** | **5.0 / 10** | Fun writing (Barnabáš, Tommy Two-Hats, Ptolemos, Vaelen) undermined by generic shared AI loops across all 8 expansion characters and recycled 2.5D boss portraits. |
| **Mission Variety** | **4.5 / 10** | Great variety *on paper* (11 rule modifiers, 5 objectives), heavily compromised in practice by `player_score >= target_score` overriding `EMPTY_HAND_FIRST` / `SURVIVE_ROUNDS`, broken `AUDITOR_INTEREST_TAX`, and missing `PAPYRUS_AUCTION` draw tax. |
| **Multiplayer** | **4.5 / 10** | Authoritative ENet sync and `player_uid` reconnect work reliably, yet 2v2 lacks team indicators, King has Host snowballing with no King indicator, Raid Boss is a 260 HP normal bot, Chaos lacks VFX/rank-inversion, and LAN/VPN barriers lock out casual play. |
| **Replayability** | **5.5 / 10** | 10 Ascension levels, Endless mode, Deck archetypes, and optional Side Contracts add legs, though lack of functional faction consequences, thin MP modes, and silent progression weaken long-term pull. |
| **Progression** | **5.0 / 10** | Save v3 safely tracks unlocks, titles, and achievements—but `telemetry_summary` is orphaned, achievements trigger with zero toast UI, titles aren't equippable in the Codex, and Faction Rep does nothing. |
| **QOL and UX** | **5.5 / 10** | Chapter Navigator, Side Contracts Drawer, and `.bak` save recovery are welcome; double `[BOT] [BOT]` tags, overlapping `_social_panel`, missing unlock alerts, and clipped HUD sub-labels create rough edges. |
| **Visual Presentation** | **6.0 / 10** | Solo woodcut parchment illustrations, regional maps, and candlelit 3D props look genuinely distinctive (`03_regional_map_side_contracts.png`), sharply contrasted against jarring glossy low-poly MP mannequins (`13b_mp_arena.png`). |
| **Audio and Atmosphere** | **7.0 / 10** | Well-isolated 5-bus `GameAudio` (`Master` + Limiter, `Music`, `SFX`, `Ambience`, `UI`), era-themed BGMs, tavern rain ambience, and punchy card/sword audio cleanly support the nocturnal inn mood. |
| **Technical Quality** | **5.0 / 10** | Atomic save backup and zero headless errors are positives, but `20k`-line / `8.8k`-line GDScript monoliths, `1.25 GB` idle RAM commit, `37–47 FPS` 1% lows on an RTX 4060, and bypassed integration bugs drag engineering health down. |
| **Overall Game Identity** | **6.5 / 10** | Few indie deckbuilders look or play like a Czech woodcut tavern *Prší* duel—LIALO's core soul is unmistakable even when its `v0.4.0` systems underdeliver on that promise. |

---

## 12. The 20 Most Important Improvements

### Why the Top 5 Deserve Highest Priority
Fixing Ranks **#1–#5** immediately transforms *already-built* content from broken or invisible into genuinely satisfying gameplay—without designing new art or bloated systems. Right now, a player opening `v0.4.0` literally cannot experience alternate mission rules cleanly (#1), sees silent empty progression (#2), fights a Fake Raid Boss (#3), faces generic AI clones despite rich character writing (#4), and hits a flat Act VI wall (#5).

---

#### Rank 1 — Fix Objective & Rule Engine Enforcement in `BattleTable3D`
- **Current problem:** Alternate objectives (`EMPTY_HAND_FIRST`, `SURVIVE_ROUNDS`, `COMBO_CONTRACT`, `GOLD_WAGER`) are bypassed by `player_score >= target_score`; `AUDITOR_INTEREST_TAX` evaluates freshly dealt cards; `PAPYRUS_AUCTION` draw tax doesn't exist; `execute_mid_duel_bribe()` drops rep/stun/win-checks; defeat drops `duel_gold_delta`.
- **Concrete evidence:** `scripts/battle_table_3d.gd:11136–11151`, `19218–19237`, `19358–19363`; `scripts/downpour_root.gd:1729–1732`.
- **Recommended solution:** Gate `player_score >= target_score` strictly inside `SCORE_RACE`; capture leftover `player_hand.size()` *before* `_deal_new_3d_round()`; apply `-4 Fl` in deck draw handler for `PAPYRUS_AUCTION`; wire `rep_gain`, `stun_bonus`, and `_check_match_end()` into `execute_mid_duel_bribe()`; apply `duel_gold_delta` on defeat.
- **Expected player-facing improvement:** Every Side Contract actually enforces its promised ruleset and stakes.
- **Estimated effort:** `M`
- **Priority:** `Critical`
- **Technical dependencies:** `BattleTable3D`, `EncounterRulesEngine`, `DownpourRoot`.
- **Measurable acceptance criteria:** Automated integration test inside `BattleTable3D` proves `player_score > target_score` does NOT trigger early win in `EMPTY_HAND_FIRST`/`SURVIVE_ROUNDS`, `-6 Fl` fires accurately on `6+` leftover cards pre-deal, and `-4 Fl` deducts on `PAPYRUS_AUCTION` draws.

#### Rank 2 — Wire Live Unlock Notifications, `telemetry_summary` Display & Codex Title Equipping
- **Current problem:** `achievement_unlocked`, `lore_unlocked`, and `faction_rep_changed` have 0 UI subscribers; `telemetry_summary` is computed but never shown; `equipped_title` cannot be changed in `ChronicleCodexPanel`.
- **Concrete evidence:** `scripts/core/game_events.gd:22–26`, `scripts/downpour_root.gd:1719, 1782`, `scripts/ui/chronicle_codex_panel.gd:126`.
- **Recommended solution:** Add a queued non-blocking Corner Toast banner subscribed to `GameEvents`; render `_last_match_details["telemetry_summary"]` on Victory/Defeat overlays; turn each unlocked title row in Codex Tab 3 into an `Equip` button updating `run_profile["equipped_title"]`.
- **Expected player-facing improvement:** Instant dopamine feedback for discoveries/achievements and transparent post-match tactical breakdowns.
- **Estimated effort:** `S`
- **Priority:** `Critical`
- **Technical dependencies:** `GameEvents`, `DownpourRoot`, `ChronicleCodexPanel`.
- **Measurable acceptance criteria:** Unlocking any lore/achievement spawns a visible localized toast within 0.5s; post-match overlay displays `MVP` and score breakdown string; clicking `Equip` in Codex persists `equipped_title` across save/reload.

#### Rank 3 — Overhaul `COOP_RAID` Boss AI & `KING_OF_TABLE` Mechanics + HUD
- **Current problem:** Raid Boss is a `260 HP` regular bot (`_perform_bot_turn()`); King gives Host Seat 0 `+20` shields/`+25%` dmg snowball, zero usurper reward, and no indicator of who holds the Crown.
- **Concrete evidence:** `scripts/mp/mp_authority.gd:54, 92–108, 930, 962–967, 1348`; `scripts/mp/mp_battle_table_3d.gd:1662`.
- **Recommended solution:** Give `COOP_RAID` Boss a two-phase Seal Keeper AI (e.g., telegraphed Phase-2 `All-Seat Tax` at 50% HP, AoE Seven Stack, dedicated top Raid HP bar); in `KING_OF_TABLE`, start the Crown **unclaimed** on Round 1 (first `25+` hit or kill claims it), award `+35 Fl` + Relic refill to usurpers, and put a pulsing golden Crown badge directly on the King's 3D seat & top HUD.
- **Expected player-facing improvement:** Transforms both headline MP modes from generic bot matches into distinct social events.
- **Estimated effort:** `L`
- **Priority:** `Critical`
- **Technical dependencies:** `MpAuthority`, `MpBattleTable3D`.
- **Measurable acceptance criteria:** Raid Boss executes >= 2 unique multi-target phase actions in headless loop; King matches start neutral and visually highlight Crown holder seat across all clients.

#### Rank 4 — Give the 8 Expansion NPCs Genuine AI Behavioral Overrides
- **Current problem:** All 8 expansion bosses share generic battle AI; characters like Ptolemos, Vexillus, and Barnacle Bob don't actually *play* according to their quirks.
- **Concrete evidence:** `scripts/core/encounter_rules_engine.gd:112–300` vs. single trigger at `scripts/battle_table_3d.gd:15350`.
- **Recommended solution:** Add an `EncounterRulesEngine.filter_ai_play()` / `score_ai_move()` hook in BattleTable3D: `SMUGGLER_RACER` prioritizes low-point fast hand-emptying over score slams; `NEARSIGHTED_SCRIBE` plays 15% suboptimal off-suit errors when flashed; `WEALTHY_BARON` auto-buys extra shields when wealthy; `UNNAMED_SCRIBE` holds Aces to punish combos.
- **Expected player-facing improvement:** Players learn and counter each rival's actual personality at the table instead of just reading flavor quotes.
- **Estimated effort:** `M`
- **Priority:** `Critical`
- **Technical dependencies:** `EncounterRulesEngine`, `BattleTable3D` AI turn selector.
- **Measurable acceptance criteria:** Simulated 100-turn benchmarks show statistically distinct AI card choice distributions between `SMUGGLER_RACER` (fastest shed) and `BUREAUCRAT_FILIBUSTER` (highest combo hold).

#### Rank 5 — Build a Worthy Act VI Climax & Narrative Epilogue
- **Current problem:** Act VI launches a plain `stredovek` Side Contract with zero bespoke visual atmosphere, comic cutscene, or Page Zero narrative conclusion.
- **Concrete evidence:** `scripts/campaign/campaign_expansion_data.gd:242–263`, `scripts/downpour_root.gd:1636, 2110`.
- **Recommended solution:** Add a moody ink-flooded table lighting preset (`act_vi` reality tint in `TavernRealityShift`), a short 3-panel `COMIC_ACT_VI_CELLAR` outro choice settling *Page Zero* (referencing `The Wandering Peddler`, `Vaelen`, and `Theodoric`), and unlock a unique cellar epilogue badge.
- **Expected player-facing improvement:** Gives 100% of lore hunters and campaign finishers a memorable finale instead of a flat menu return.
- **Estimated effort:** `M`
- **Priority:** `Critical`
- **Technical dependencies:** `CampaignStoryData`, `ComicCutscenePlayer`, `DownpourRoot`, `TavernRealityShift`.
- **Measurable acceptance criteria:** Defeating `SIDE_ACT_VI_SCRIBES_DOOR` triggers bespoke audio/visual atmosphere during battle and plays the Act VI Page Zero resolution sequence on win.

#### Rank 6 — Make Faction Reputation Matter Gameplay-Wise
- **Current problem:** Reputation (`-100..+100`) changes in `TavernEventModal` & Contracts have zero effect outside a number on Codex Tab 2.
- **Concrete evidence:** `LoreCodexData.get_faction_rep` called only at `chronicle_codex_panel.gd:96`.
- **Recommended solution:** Grant tangible tier perks/penalties tied to the active era's faction: *Favored (+25)* gives `-15%` Peddler shop discount & `+10` starting Florins in that era; *Exalted (+65)* lets players draft an exclusive faction card infusion; *Hostile (-25)* triggers hostile ambush tariffs (`+1` starting enemy shield).
- **Expected player-facing improvement:** Narrative dialogue choices gain real economic and tactical weight.
- **Estimated effort:** `M`
- **Priority:** `High`
- **Technical dependencies:** `LoreCodexData`, `LialoCatalog` shop generator, `DownpourRoot` loadout builder.
- **Measurable acceptance criteria:** Reaching `>= 25` rep measurably reduces shop prices in that era (`verify_campaign_expansion.gd`).

#### Rank 7 — Fix MP Chaos Events (`CHAOS_INVERT_RANKS` + VFX Handler + Localized Banners)
- **Current problem:** `CHAOS_INVERT_RANKS` merely adds `+6` damage; `mp_battle_table_3d.gd` ignores `CHAOS_EVENT` VFX; `banner_text` broadcasts English strings from host.
- **Concrete evidence:** `scripts/mp/mp_authority.gd:895–918, 932–933`.
- **Recommended solution:** Actually invert base card point values during `CHAOS_INVERT_RANKS` (`7` = high damage/draw, `Ace` nerfed); render a stylized screen-edge Chaos Storm flash + banner in `MpBattleTable3D`; send `{chaos_id}` tokens over RPC so each client localizes banners via `LialoI18n`.
- **Expected player-facing improvement:** Chaos turns feel dramatic, readable, and properly localized for every player at the table.
- **Estimated effort:** `M`
- **Priority:** `High`
- **Technical dependencies:** `MpAuthority`, `MpBattleTable3D`, `LialoI18n`.
- **Measurable acceptance criteria:** Each client renders `CHAOS_EVENT` banner in its own selected locale and `CHAOS_INVERT_RANKS` reverses card damage weights.

#### Rank 8 — Add 2v2 Partner Indicators, Rival Cosmetic Titles & Fix Social Popover / `[BOT] [BOT]` Bugs
- **Current problem:** Teammates in `TEAM_2V2` have no visual team indicator; `cosmetic_title` is invisible in MP; bot names show `[BOT] [BOT]`; `_social_panel` covers lobby host controls & seats.
- **Concrete evidence:** `04_mp_lobby_modes_and_social.png`, `13b_mp_arena.png`, `scripts/mp/mp_network.gd:441`, `scripts/mp/mp_lobby_overlay.gd:1000–1006, 1561`.
- **Recommended solution:** Color-code 2v2 team banners (`Azure Pact` vs `Crimson Pact`) on seat labels; render `<Name> — «Title»` under 3D MP seat badges; strip redundant `[BOT]` suffix formatting; turn `_social_panel` into a centered modal overlay with dimmed backdrop instead of floating off the top-right corner.
- **Expected player-facing improvement:** Instant visual clarity in team games and clean, overlap-free MP lobby social navigation.
- **Estimated effort:** `S`
- **Priority:** `High`
- **Technical dependencies:** `MpLobbyOverlay`, `MpBattleTable3D`, `MpNetwork`.
- **Measurable acceptance criteria:** Zero `[BOT] [BOT]` strings, `0` panel rect intersections on `_social_panel` open, and visible 2v2 team badges on seat headers.

#### Rank 9 — Refactor `battle_table_3d.gd` (`20,377` lines) & `downpour_root.gd` (`8,860` lines)
- **Current problem:** `37.9%` of the entire project's GDScript lives in two monolith files, causing repeated integration bugs and fragile edits.
- **Concrete evidence:** File size scan: `battle_table_3d.gd` (`20,377`), `downpour_root.gd` (`8,860`).
- **Recommended solution:** Extract focused cohesive subsystems (`BattleHudController`, `BattleAiController`, `BattleEndResolver`, `CampaignNavigatorController`) into `scripts/battle/` and `scripts/campaign/` while keeping signal interfaces intact.
- **Expected player-facing improvement:** Fewer regression bugs, faster feature iteration, and cleaner bug triage.
- **Estimated effort:** `XL`
- **Priority:** `High`
- **Technical dependencies:** Existing 11 headless verification suites as regression safety net.
- **Measurable acceptance criteria:** Reduce `battle_table_3d.gd` below `8,000` lines and `downpour_root.gd` below `4,500` lines while all 11 test suites remain 100% green.

#### Rank 10 — Optimize Battle FPS (`1% Low`) & Idle Memory (`1,250 MB` Private Commit)
- **Current problem:** Active Battle averages `61.8 FPS` (`37.3 FPS` 1% low) on an RTX 4060 at 1080p, and idle RAM commit reaches `1,249.7 MB`.
- **Concrete evidence:** `BENCHMARK_GPU_REPORT.md`, live `build/windows/v0.4.0/LIALO.exe` Windows memory measurement (`WorkingSet=684.1 MB`, `Private=1249.7 MB`).
- **Recommended solution:** Profile draw calls and shadow-casting lights in `BattleTable3D` & `MpBattleTable3D`; switch non-essential flickering tavern candles/props off shadow-casting, pool 3D card meshes & VFX bursts instead of instantiating per turn, and audit textures loaded eagerly into memory at boot (`ERAS_DATA` portraits / comic frames).
- **Expected player-facing improvement:** Smooth `100+ FPS` battles on mid-range GPUs (`< 650 MB` RAM) with zero turn-transition hitches.
- **Estimated effort:** `L`
- **Priority:** `High`
- **Technical dependencies:** `BattleTable3D`, `TavernSceneBuilder`, `benchmark_gpu_fps.gd`.
- **Measurable acceptance criteria:** `benchmark_gpu_fps.gd` Battle & MP `1% Low` rises above `60 FPS` on RTX 4060 and idle OS private commit drops by `>= 30%`.

#### Rank 11 — Unify Multiplayer Visual Art Direction (Replace Plastic Mannequins or Stylized 2.5D)
- **Current problem:** Glossy low-poly MP mannequins (`13b_mp_arena.png`) clash harshly with the atmospheric hand-inked 2.5D woodcut aesthetic (`07_battle_egypt_hud_props.png`).
- **Concrete evidence:** Side-by-side inspection of `13b_mp_arena.png` vs `07_battle_egypt_hud_props.png` & `03_regional_map_side_contracts.png`.
- **Recommended solution:** Either apply LIALO's woodcut/crosshatch toon outline shader consistently with parchment-muted PBR roughness values across MP character rigs, OR mount 2.5D layered ink standees on carved wooden bases around the 3D MP table.
- **Expected player-facing improvement:** Multiplayer immediately looks like part of the same cohesive high-craft world.
- **Estimated effort:** `L`
- **Priority:** `Medium`
- **Technical dependencies:** `Toon`, MP `.glb` materials / character standees.
- **Measurable acceptance criteria:** Visual QA capture of `13b_mp_arena.png` matches solo battle shader/lighting palette without plastic specular highlights.

#### Rank 12 — Fix Live Mixed-Language Leaks & Extract Remaining 59 Dynamic `_tr()` Calls
- **Current problem:** MP UI mixes English and Czech simultaneously (`13b_mp_arena.png`), `mp_lobby_overlay.gd:1507, 1580` bypass `LialoI18n`, `59` dynamic `_tr()` calls sit unextracted, and `de/ui.json` retains raw English strings (`AUDIO & GAMEPLAY`).
- **Concrete evidence:** `extract_i18n.py` warning log (`59` calls), `13b_mp_arena.png`, `verify_i18n` identical-string audit.
- **Recommended solution:** Localize `mp_lobby_overlay.gd` rules/power labels, replace MP authority server banner strings with i18n keys, fix remaining untranslated strings in `de`/`fr`/`es`/`pt_BR`, and upgrade `extract_i18n.py` to fail CI on accidental leaks in battle/MP banners.
- **Expected player-facing improvement:** Clean single-language immersion across all 10 supported languages in both Solo and MP.
- **Estimated effort:** `M`
- **Priority:** `Medium`
- **Technical dependencies:** `LialoI18n`, `MpAuthority`, `MpBattleTable3D`, `MpLobbyOverlay`, `extract_i18n.py`.
- **Measurable acceptance criteria:** Zero English strings visible in a full Czech/German/Japanese MP match capture; `59` unextracted call warnings reduced to `<= 5`.

#### Rank 13 — Fix Live HUD Clipping (`07_battle_egypt_hud_props.png`, `13b_mp_arena.png`)
- **Current problem:** Victory sub-condition text clips bottom border in solo battle HUD; MP card `KNIGH` edition badge truncates; 3D seat names collide with held cards.
- **Concrete evidence:** `07_battle_egypt_hud_props.png` (top-left), `13b_mp_arena.png` (seat 2 & right-hand card badge).
- **Recommended solution:** Increase top-left score header vertical container cushion by `8 px`, use compact icon + tooltip or widened `KNIGHT` badge chip, and raise/offset 3D seat nameplates `+0.18m` above fanned hands.
- **Expected player-facing improvement:** Crisp, legible HUD geometry at 1080p, `1366×768`, and ultrawide resolutions.
- **Estimated effort:** `S`
- **Priority:** `Medium`
- **Technical dependencies:** `BattleTable3D`, `MpBattleTable3D`.
- **Measurable acceptance criteria:** Zero clipped glyphs or text-over-card intersections in updated `07_battle_egypt_hud_props.png` and `13b_mp_arena.png` screenshots.

#### Rank 14 — Replace Duplicate Base Portraits on Expansion Bosses With Distinct 2.5D Ink Silhouettes/Tints
- **Current problem:** Fighting Lady Zdislava, Scribe Ptolemos, and Lord Barnabáš reuses older Seal Keeper/stage portraits, hurting character memorability.
- **Concrete evidence:** `CampaignExpansionData` reuses existing `visual_era_id` / stage templates without distinct 4-layer PNG entries (`verify_alpha_readiness` checks only 21 original 2.5D figures).
- **Recommended solution:** Create at minimum custom 2.5D layered woodcut portraits for the **4 most prominent new characters** (Barnabáš, Vaelen, Ptolemos, Unnamed Scribe), reusing the existing 4-layer parallax shader rig.
- **Expected player-facing improvement:** Major expansion bosses feel like real new characters when sitting across the table.
- **Estimated effort:** `L`
- **Priority:** `Medium`
- **Technical dependencies:** `assets/characters/25d/`, `BattleTable3D` portrait loader.
- **Measurable acceptance criteria:** Each of the 4 signature expansion NPCs loads a distinct 4-layer portrait verified in `verify_alpha_readiness.gd`.

#### Rank 15 — Build End-to-End SceneTree Gameplay Integration Tests (`BattleTable3D` + Full Loop)
- **Current problem:** Existing tests validate isolated dictionaries and pass `98/98` while missing broken win conditions, mistimed taxes, and invisible UI telemetry.
- **Concrete evidence:** `verify_campaign_expansion.gd` tests `EncounterRulesEngine.evaluate_objective_status()` directly rather than ticking `BattleTable3D._check_match_end()`.
- **Recommended solution:** Add `tools/verify_e2e_gameplay.gd` that instantiates `BattleTable3D` with real decks for `EMPTY_HAND_FIRST`, `AUDITOR_INTEREST_TAX`, `FLORIN_BUYOUT`, and `COOP_RAID`, simulates actual plays/bribes/round ends, and asserts HUD label text, gold totals, and match outcomes.
- **Expected player-facing improvement:** Stops silent gameplay regressions from ever shipping past QA.
- **Estimated effort:** `M`
- **Priority:** `High`
- **Technical dependencies:** `BattleTable3D`, `MpAuthority`, `DownpourRoot`.
- **Measurable acceptance criteria:** Script catches injected regressions in `EMPTY_HAND_FIRST`, `AUDITOR_INTEREST_TAX`, and Bribe win triggers automatically.

#### Rank 16 — Rebalance Main Campaign Stages With Unique Location Hooks & Relic Synergies
- **Current problem:** The 20 main stages vary primarily by `target_score` and a minor `boss_mod`, feeling repetitive compared to the Side Contracts concept.
- **Concrete evidence:** `ERAS_DATA` stages in `lialo_catalog.gd` vs `CampaignExpansionData` contract variety.
- **Recommended solution:** Assign lightweight, clearly communicated local mechanics or pre-event hooks to non-boss city stops (e.g., Nile market gold swings in Luxor, Legion shield formation in Rome) so main progression shares the creative energy of Side Contracts.
- **Expected player-facing improvement:** Eliminates mid-campaign fatigue between Era bosses.
- **Estimated effort:** `M`
- **Priority:** `Medium`
- **Technical dependencies:** `LialoCatalog`, `EncounterRulesEngine`, `BattleTable3D`.
- **Measurable acceptance criteria:** Each era's 4 main stops feature at least 2 distinct rule/modifier profiles verified via HUD badge.

#### Rank 17 — Make Tavern Events Organic Map/Post-Match Encounters Instead of a Static Top-Bar Button
- **Current problem:** Clicking a green `EVENT` button in the top-right toolbar triggers branching lore randomly out of sequence rather than weaving choices into journey beats.
- **Concrete evidence:** `03_regional_map_side_contracts.png` top-right toolbar `EVENT` button & `downpour_root.gd:1972`.
- **Recommended solution:** Auto-present era events cleanly upon arriving at Stage 2 or completing a Side Contract (with option to defer), letting choices award immediate next-battle modifiers (`starting_shields`, `free_bribe_token`, `starting_infusion`).
- **Expected player-facing improvement:** Branching events feel like natural narrative crossroads with immediate tactical consequences.
- **Estimated effort:** `S`
- **Priority:** `Medium`
- **Technical dependencies:** `RegionalMap25D`, `PirateOceanMap3D`, `TavernEventModal`.
- **Measurable acceptance criteria:** At least 1 event prompts naturally per era progression milestone and writes a verifiable next-match buff read by `BattleTable3D`.

#### Rank 18 — Upgrade Chronicle Codex With Filters, Search, and Quick Jump Tabs
- **Current problem:** Codex Tab 2 stacks 5 Faction panels + 20 Character Dossiers into one long scroll list (`01_codex_factions_and_lore.png`), making navigation tedious.
- **Concrete evidence:** `scripts/ui/chronicle_codex_panel.gd:91–120` & `01_codex_factions_and_lore.png`.
- **Recommended solution:** Add compact Era filter pills (`All`, `Egypt`, `Rome`, `Bohemia`, `Caribbean`, `1929`, `Unseen`) and a jump-to-section header toggle (`Factions` / `Dossiers`).
- **Expected player-facing improvement:** Players can actually find specific character hints and lore without endless scrolling.
- **Estimated effort:** `S`
- **Priority:** `Low`
- **Technical dependencies:** `ChronicleCodexPanel`.
- **Measurable acceptance criteria:** Filtering by `antika` shows only Egypt factions/dossiers cleanly with 0 layout errors.

#### Rank 19 — Display Active Quick-Deck Name & Key Synergy Tags on Map HUD
- **Current problem:** Clicking `Deck Switch` (`Balíčky`) cycles presets blindly with only a fleeting toast (`downpour_root.gd:2006`), truncating names to 14 characters.
- **Concrete evidence:** `scripts/downpour_root.gd:1993–2008`, `6048–6057`.
- **Recommended solution:** Show the active preset's full name, primary class icon (`MAGE`/`KNIGHT`), and quick power-card count directly on a compact pill beside `DECK`.
- **Expected player-facing improvement:** Confident deck swapping before entering counter-rule Side Contracts.
- **Estimated effort:** `S`
- **Priority:** `Low`
- **Technical dependencies:** `DownpourRoot`, `LialoCatalog`.
- **Measurable acceptance criteria:** Map HUD always reflects the active saved deck preset name immediately on load and switch.

#### Rank 20 — Internet Lobby Discovery & NAT-Traversal (Steamworks / WebRTC Master Server)
- **Current problem:** Manual IP/ZeroTier/Radmin setup effectively restricts MP to dedicated friend groups willing to configure VPN tunnels.
- **Concrete evidence:** `ui.mp_lobby.lan_tip` (`extract_i18n.py:215`), `MpNetwork` ENet direct socket calls.
- **Recommended solution:** Implement an opt-in Steamworks P2P/Relay or lightweight WebRTC signaling room browser using short 6-character join codes without changing core `MpAuthority` game logic.
- **Expected player-facing improvement:** Unlocks spontaneous public matchmaking—essential for commercial MP viability.
- **Estimated effort:** `XL`
- **Priority:** `Medium` (post-fix/post-MP-mode overhaul)
- **Technical dependencies:** `MpNetwork`, `MpLobbyOverlay`, platform SDK/relay backend.
- **Measurable acceptance criteria:** Two clients behind separate consumer NATs join a 6-character room code cleanly without port forwarding or external VPNs.

---

## 13. DO NOT PURSUE YET

To avoid compounding `v0.4.0`'s bloat-over-quality problem, **do not develop any of the following right now**:

1. **The 45 Remaining Backlog Concepts in `CREATIVE_IDEA_CATALOGUE.md` (`LOC-03, 04, 07, 08...`, `EVT-11..15`, `MOD-12..15`):** Adding *more* half-wired contracts or events while current ones bypass objectives and break taxes actively lowers average quality.
2. **Acts VII+ or New Historical Eras:** Five historical eras + Act VI is already plenty of scope. Fix Act VI's missing payoff and make the existing 31 stops shine first.
3. **Full Voice Acting (VO) Across Characters:** Expensive, heavy on package size (`LIALO.exe` is already `505.18 MB`), and premature while side bosses don't even have bespoke portraits or AI behavior yet.
4. **Competitive Ranked MMR Ladders, Seasons, or Battle Passes:** Ranked progression is meaningless over manual-IP LAN/VPN lobbies where host Seat 0 still starts King of the Table with `+20` shields.
5. **Rebuilding the Lobby, Settings Desk, or Core *Prší* Rules:** Alpha foundations (`02_lobby.png`, 3D Options Ledger, Save v3 backup) already work reliably; touching them wastes precious bandwidth.
6. **Custom Skirmish / Modding Workshop Editor (`v0.5+` pitch):** Exposing `EncounterRulesEngine` in a custom editor before fixing `EncounterRulesEngine` integration bugs would only let players assemble broken rule combinations.

---

## 14. Development Roadmap

### NOW (Stabilize, Fix Broken Promises & Connect UI Feedback)
1. **Fix `BattleTable3D` & `DownpourRoot` Combat Truthfulness (Rank #1):** Enforce the 4 alternate objectives cleanly, fix `AUDITOR_INTEREST_TAX` pre-deal timing, add `PAPYRUS_AUCTION` `-4 Fl` draw tax, complete Bribe effects + lethal win checks, and carry `duel_gold_delta` on loss.
2. **Wire Feedback & Orphaned Telemetry (Ranks #2, #8, #13):** Connect `GameEvents` unlock toasts, display `telemetry_summary`, allow Codex title equipping, fix `[BOT] [BOT]` + `_social_panel` overlap + HUD clipping.
3. **Build E2E SceneTree Verification (Rank #15):** Lock down all fixes with true simulated `BattleTable3D` & `MpAuthority` integration tests.

### NEXT (Turn Shallow Expansion Systems Into Real Gameplay Depth)
1. **Differentiate NPC AI & Faction Consequences (Ranks #4, #6, #17):** Make each expansion rival actually play uniquely via `EncounterRulesEngine` AI scoring, bind Faction Reputation tiers to shop discounts/drafts/tariffs, and weave Tavern Events into campaign milestones.
2. **Rescue `COOP_RAID`, `KING_OF_TABLE`, & `CHAOS_EVENTS` (Ranks #3, #7):** Give the Raid Boss real phase attacks/telegraphs, fix King Seat-0 snowball + HUD badges, implement true rank inversion on `CHAOS_INVERT_RANKS` with real VFX, and localize MP banners cleanly.
3. **Deliver the Act VI Climax & Split Monoliths (Ranks #5, #9, #10, #12):** Add Act VI visual/comic/story resolution, optimize Battle/MP 1% low FPS (`> 60 FPS`) and RAM commit, finish localization cleanup, and begin decomposing `battle_table_3d.gd` (`20.3k` lines).

### LATER (Scale Polish & Commercial Distribution)
1. **Art Unification & New Boss Portraits (Ranks #11, #14):** Unify MP character shaders/models with the woodcut 2.5D tavern identity and illustrate bespoke portraits for Barnabáš, Vaelen, Ptolemos, and The Unnamed Scribe.
2. **Online Relay Matchmaking (Rank #20) & Main-Stop Enrichment (Rank #16):** Add zero-VPN NAT-punch room codes for commercial Steam release and enrich remaining vanilla main campaign cities.

---

## 15. Final Verdict

1. **Is `v0.4.0` a genuinely successful expansion?**  
   **No — not yet.** It is an ambitious *content scaffolding* expansion (`25` lore texts, `28` achievements, `11` rules, `4` MP modes), but broken win conditions, shallow mode implementations, invisible progression triggers, and zero-consequence faction numbers leave the actual played experience far weaker than its changelog suggests.
2. **Is the campaign worth playing from beginning to end?**  
   **Partially.** The core 5-era journey and *Prší* deckbuilding carry strong momentum for several hours, but repetitive mid-era stops, bugged side-contract rules, and a flat Act VI climax cause fatigue well before finishing.
3. **Is the lore sufficiently interesting to support future expansions?**  
   **Yes.** *The Law of Matching Marks*, the 1357 Karlštejn Pact, Theodoric's split soul, and Page Zero are legitimately original and compelling—if future updates deliver lore through live decisions rather than wall-of-text tabs.
4. **Are the characters memorable?**  
   **On paper, yes; in gameplay, barely.** Barnabáš, Tommy Two-Hats, and Vaelen have great dialogue and premises, yet once cards hit the table, they fight almost identically to every other bot.
5. **Is multiplayer genuinely engaging?**  
   **For one chaotic LAN evening with friends, yes; as a long-term MP product, no.** Core `FFA` duels with Ace parries and Ghost curses are fun in person, while `2v2`, `King of the Table`, `Co-op Raid`, and manual-VPN setup fall short of modern commercial standards.
6. **Does the game have a recognizable identity?**  
   **Yes — strongly.** Hand-inked Czech woodcut tavern *Prší* roguelike combat has clear, standout visual and mechanical personality on Steam/PC storefronts (outside the mismatched MP mannequins).
7. **What is the weakest part of the current game?**  
   **Integration follow-through:** Features built in isolation without verifying real gameplay impact (bypassed objectives, fake Raid Boss AI, dead faction rep, zero-toast progression, `20k`-line monolith code).
8. **What is the strongest part?**  
   **Core *Prší* Combo-Slam combat paired with the woodcut 2.5D tavern presentation & audio atmosphere.**
9. **What would prevent the game from succeeding commercially?**  
   Shipping to Steam players with **broken alternate contract win conditions**, **passive unrewarding MP modes lacking online matchmaking**, **HUD clipping/mixed-language UI leaks**, **choppy 37–47 FPS 1% lows / 1.25 GB idle RAM for a card game**, and **a `v0.4.0` bloat reputation** from promising more than actually works in live matches.
10. **What should the developer focus on for the next major version?**  
   **Zero new eras or bloat — ruthlessly fix combat/objective bugs, connect progression feedback UI, make Raid/King/NPC AI genuinely dynamic, build an Act VI payoff, optimize battle frame-times/RAM, and unify MP visuals.**

**Final Answer to the Core Question:**  
*If an independent player downloaded LIALO `v0.4.0` today, they would remember the novel Czech Prší woodcut tavern hook for a few sessions, hit frustrating objective bugs, shallow MP modes, and invisible unlocks after a couple of hours, and likely shelf it before seeing Act VI—unless those integration gaps are fixed.*

---

## 16. Testing Limitations and Evidence

### Verified Facts (Directly Observed From Disk & Live Process Execution)
- File structures, exact line counts (`77,186` lines / `62` scripts), symbol cross-references, and i18n JSON statistics verified directly on disk across `d:\downpour-godot\`.
- Standalone Windows binary [LIALO.exe](file:///d:/downpour-godot/build/windows/v0.4.0/LIALO.exe) (`529,720,880` bytes) launched cleanly on local Windows 10/11 + RTX 4060 (`OpenGL 3.3.0 NVIDIA 610.88`, `PID=12052`, `WorkingSet=684.1 MB`, `Private=1249.7 MB`, `0` stderr errors).
- Visual defects and strengths observed directly across inspected captures: [01_codex_factions_and_lore.png](file:///d:/downpour-godot/screenshots/v040_expansion/01_codex_factions_and_lore.png), [02_tavern_event_barnabas.png](file:///d:/downpour-godot/screenshots/v040_expansion/02_tavern_event_barnabas.png), [03_regional_map_side_contracts.png](file:///d:/downpour-godot/screenshots/v040_expansion/03_regional_map_side_contracts.png), [04_mp_lobby_modes_and_social.png](file:///d:/downpour-godot/screenshots/v040_expansion/04_mp_lobby_modes_and_social.png), [02_lobby.png](file:///d:/downpour-godot/screenshots/overhaul_qa/02_lobby.png), [07_battle_egypt_hud_props.png](file:///d:/downpour-godot/screenshots/overhaul_qa/07_battle_egypt_hud_props.png), and [13b_mp_arena.png](file:///d:/downpour-godot/screenshots/overhaul_qa/13b_mp_arena.png).
- GPU FPS numbers (`507.9` Lobby / `61.8` Battle / `59.6` MP) corroborated via [BENCHMARK_GPU_REPORT.md](file:///d:/downpour-godot/docs/press_kit/BENCHMARK_GPU_REPORT.md).

### Testing Limitations Stated Transparently
- **Non-Interactive Mouse/Keyboard Playthrough Limitation:** While `LIALO.exe` booted and initialized graphics cleanly, a multi-hour human mouse-driven playthrough across all 31 campaign stops and live multi-PC ZeroTier/Radmin internet sessions was **not executed interactively** in this automated shell environment. All gameplay pacing, AI behavior, objective bypasses, and MP mode evaluations rely on **exhaustive line-by-line source inspection**, **automated test audit**, **live process launch verification**, and **captured visual frame inspection** rather than subjective multi-hour manual clicking.
- **No Modifications Made:** Strictly adhered to read-only reviewer constraints—`0` source files, configs, assets, or git history were modified.
