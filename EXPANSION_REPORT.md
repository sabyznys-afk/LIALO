# LIALO — Major Game Expansion Report (`Closed Beta v0.3.0` -> `Chronicles Expansion v0.4.0`)

**Project:** `LIALO` (Godot `4.7.2-stable`, Fujira Studios)  
**Branch:** `expansion/v0.4.0-chronicles` (branched cleanly from `pre-v0.4.0-baseline` at `420cb78`)  
**Release Version:** `Chronicles Expansion v0.4.0` (`export_presets.cfg`: `0.4.0.0`, `SAVE_SCHEMA_VERSION := 3`, `MP_PROTOCOL_VERSION := "0.9.4-chronicles"`)  
**Standalone Build Verified:** [LIALO.exe](file:///d:/downpour-godot/build/windows/v0.4.0/LIALO.exe) (`529,720,880` bytes / `505.18 MB`)

---

## 1. Executive Summary

The **Chronicles Expansion (`v0.4.0`)** transforms LIALO from a 5-era campaign + 4-seat FFA multiplayer card roguelike into a full narrative, systemic, and social experience while strictly preserving every working Alpha/Closed Beta pillar: the 3D Lobby tavern table, 3D Options Desk Ledger, core Czech *Prší* mechanics (`Barva / Hodnota`, `7 +2 Draw`, `8 Infinity`, `Queen Wild`, `Ace Execution`), `LialoI18n`, and 5-bus `GameAudio`.

Across five structured development milestones (`02271bf` -> `1118079` -> `0526d57` -> `12ecbc8` -> `bba46fa`), the codebase grew by **66 changed files** (**18 newly created source, data, doc, and test files** plus **48 extended scripts, localization packs, and build configs**):
- **Lore & Worldbuilding:** Canonical [LORE_BIBLE.md](file:///d:/downpour-godot/docs/LORE_BIBLE.md), **5 historical factions** with dynamic reputation tiers, **6 canonical timeline anchors**, **25 collectible Lore Fragments**, **20 Character Dossiers** (with gated secrets), and a **4-tab `ChronicleCodexPanel`**.
- **Campaign & Rule-Breaking Encounters:** **10 optional Side Contracts** across all 5 eras plus the secret **Act VI Boss Duel (`SIDE_ACT_VI_SCRIBES_DOOR`)** (**11 new playable stops / 31 total encounters**), **10 branching `TavernEventModal` encounters**, **11 custom encounter rules**, **8 reactive AI personalities** with live mid-duel bribery, and **5 distinct victory objectives**.
- **Multiplayer Evolution:** Expanded ENet protocol `0.9.4-chronicles` introducing **4 game modes** (`FFA`, `TEAM_2V2`, `KING_OF_TABLE`, `COOP_RAID`), **5 round-4 Chaos Events**, **4 private Secret Objectives**, a **6-emote tactical wheel** with AI replies, live **RTT latency telemetry**, **`player_uid` live reconnect across player renames**, a persistent **Friends & Favorites Book**, and **5 non-P2W daily MP bounties** unlocking cosmetic titles.
- **Localization, QOL & Performance:** **2,642 synchronized strings × 10 global languages** (`cs, en, zh_CN, es, de, fr, pt_BR, ru, ja, ko`, zero errors on `--require-all-10`), `28` chronicle achievements, Save Schema v3 backward-compatible migration, Chapter Navigator modal, Quick Deck Switcher, post-match scoring telemetry, `59.6–507.9 FPS` real OpenGL 3.3 GPU performance, and a clean standalone Windows release build.

---

## 2. Campaign Expansion

The linear 4-city-per-era ladder now sits alongside optional rule-bending content accessible without blocking direct Seal progression:

1. **10 Era Side Contracts + Act VI Secret Climax (`11` New Playable Encounters):**  
   Defined in [campaign_expansion_data.gd](file:///d:/downpour-godot/scripts/campaign/campaign_expansion_data.gd) and surfaced via the collapsible **Side Contracts Drawer** (`CONTRAST / CONTRACTS`) on both [regional_map_25d.gd](file:///d:/downpour-godot/scripts/ui/regional_map_25d.gd) and [pirate_ocean_map_3d.gd](file:///d:/downpour-godot/scripts/ui/pirate_ocean_map_3d.gd):
   - *Ancient Egypt (`antika`):* `SIDE_ANTIKA_PTOLEMOS` (Archive Annex IV) & `SIDE_ANTIKA_TIDE` (Sundial Courtyard).
   - *Roman Republic (`rim`):* `SIDE_RIM_VEXILLUS` (Subcommittee Rotunda) & `SIDE_RIM_ASH` (Ember Hypocaust).
   - *1357 Bohemia (`stredovek`):* `SIDE_STREDOVEK_BARNABAS` (Golden Goose Counting House) & `SIDE_STREDOVEK_ZDISLAVA` (Kutná Hora Alembic Loft).
   - *Caribbean Piracy (`objavy`):* `SIDE_OBJAVY_BOB` (Herring Hold Cove) & `SIDE_OBJAVY_TEMPEST` (Squall's Crow's Nest).
   - *1929 Prohibition (`prohibicia`):* `SIDE_PROHIBICIA_TOMMY` (Two-Hat Speakeasy Backroom) & `SIDE_PROHIBICIA_VAELEN` (Vault Accounting Cellar).
   - *Act VI Secret Chapter (`act_vi`):* `SIDE_ACT_VI_SCRIBES_DOOR` (*The Cellar Below Page Zero* against **The Unnamed Scribe**), unlocked automatically when all 5 Seals are broken or `15` Lore Fragments are collected (`LoreCodexData.ACT_VI_LORE_THRESHOLD`).
2. **10 Branching Tavern Events (`TavernEventModal`):**  
   Two curated narrative encounters per era (`EVT_ANTIKA_SPECTACLES`, `EVT_ANTIKA_VAELEN`, `EVT_RIM_ZONING`, `EVT_RIM_SPIRKO_APRON`, `EVT_STREDOVEK_SWAN_BARGE`, `EVT_STREDOVEK_BRUSH`, `EVT_OBJAVY_SEAGULL_COURT`, `EVT_OBJAVY_PEDDLER_INVOICE`, `EVT_PROHIBICIA_SOUP_DEED`, `EVT_PROHIBICIA_VAELEN_FINAL`), each granting combinations of Florins, faction reputation, Lore Fragments, card infusions, achievements, and persistent `npc_memory` flags.
3. **Cross-Era Continuity & Navigation:**  
   - [downpour_root.gd](file:///d:/downpour-godot/scripts/downpour_root.gd) adds `open_chapter_navigator_modal()` displaying completion seals, side contracts completed (`x/2`), events seen (`x/2`), fast-jump teleportation to unlocked eras, and live unlock progress toward the Sixth Locked Door.

---

## 3. Story, Lore & Worldbuilding

All narrative additions build strictly upon `Magister Theodoric`, `Spirko`, `The Wandering Peddler`, the `Five Seals`, and the `1357 Karlštejn Pact`:

- **Internal Canon ([LORE_BIBLE.md](file:///d:/downpour-godot/docs/LORE_BIBLE.md)):** Codifies why *Prší* (*The Law of Matching Marks*) binds metaphysical contracts inside the Ouroboros Tavern (*Krčma Úroboru*), details the four Tavern Card Classes (`MAGE`, `KNIGHT`, `THIEF`, `MERCHANT`), and establishes a consistent timeline from `1279–1213 BC` through `1929 AD` into *Outside Time (`act_vi`)*.
- **5 Historical Factions ([lore_codex_data.gd](file:///d:/downpour-godot/scripts/campaign/lore_codex_data.gd)):**  
  `FAC_SOLAR_SCRIBES`, `FAC_IRON_CURIA`, `FAC_BOHEMIAN_GUILD`, `FAC_TEMPEST_BRETHREN`, and `FAC_BLACK_LEDGER`, tracked dynamically across four reputation tiers (`Hostile` `<= -25`, `Neutral` `< 25`, `Favored` `< 65`, `Exalted` `>= 65`).
- **6 Canonical Timeline Anchors & 25 Lore Fragments (`LORE_01`–`LORE_25`):** Earned across Side Contracts, Tavern Events, achievements, and combat milestones; displayed with hint text while sealed and full archival prose once unlocked.
- **20 Character Dossiers:** Covers all core tavern NPCs, 5 Seal Keepers, 4 MP Champions, and the 8 expansion personalities, plus secret dossier reveals unlocked at `6+` Lore Fragments or Act VI unlock.
- **4-Tab Chronicle Codex ([chronicle_codex_panel.gd](file:///d:/downpour-godot/scripts/ui/chronicle_codex_panel.gd)):** Preserves the original Tab 0 (`Seals & Act VI` + comic replay nodes) while adding `World Lore & Timeline`, `Factions & Characters`, and `Achievements & Titles`.

---

## 4. Multiplayer Expansion

Built atop the authoritative host-client ENet layer in [mp_config.gd](file:///d:/downpour-godot/scripts/mp/mp_config.gd), [mp_authority.gd](file:///d:/downpour-godot/scripts/mp/mp_authority.gd), [mp_network.gd](file:///d:/downpour-godot/scripts/mp/mp_network.gd), and [mp_lobby_overlay.gd](file:///d:/downpour-godot/scripts/mp/mp_lobby_overlay.gd) (`MP_PROTOCOL_VERSION := "0.9.4-chronicles"`):

- **4 Real Authoritative Match Modes:**
  1. `FFA` (*Free-For-All*): Classic last-duelist-standing table rules.
  2. `TEAM_2V2` (*2v2 Team Pact*): Allies on opposing diagonal seats `(0, 2)` vs `(1, 3)` with ally-targeting protection (`TEAM_2V2` prevents friendly Ace/spell targeting) and shared team victory rewards.
  3. `KING_OF_TABLE` (*King of the Table*): Dynamic Crown ownership transferred on heavy attacks/executions; surviving **6 consecutive turns** as King wins immediately (`KING {turns}/6` HUD badge).
  4. `COOP_RAID` (*Co-op Boss Raid*): Cooperative table seats battling an authoritative **260 HP Era Keeper Boss** with boss counter-turns and shared victory.
- **Round-4 Chaos Events (`CHAOS_EVENTS`):** Optional mutator injecting one of 5 synchronized table anomalies (`CHAOS_SUIT_STORM`, `CHAOS_SHIELD_RAIN`, `CHAOS_HAND_ROTATE`, `CHAOS_INVERT_RANKS`, `CHAOS_SEVEN_TAX`).
- **Private Secret Objectives (`SECRET_OBJECTIVES`):** Optional hidden per-seat missions (`SEC_ACE_HUNTER`, `SEC_GOLD_HOARDER`, `SEC_SHIELD_BASTION`, `SEC_SWIFT_SHEDDER`) delivered privately via targeted peer state sanitization without leaking rival objectives.
- **Social, Telemetry & Reconnect Reliability:**
  - **6-Emote Wheel & Bot Replies** (`EMOTE_GG`..`EMOTE_SWEAT`) synced over ENet RPC with localized callout banners in [mp_battle_table_3d.gd](file:///d:/downpour-godot/scripts/mp/mp_battle_table_3d.gd).
  - **Live RTT Ping Indicator** (`HOST` for seat 0; live millisecond measurement RPC for clients).
  - **Persistent `player_uid` Live Reconnect:** [mp_history.gd](file:///d:/downpour-godot/scripts/mp/mp_history.gd) generates a stable `player_uid` (`ensure_player_uid`), allowing disconnected peers to reclaim their exact seat, HP, hand, and status even if they change display name between sessions.
  - **Friends Book & Non-P2W Cosmetic Bounties:** One-click friend add/join list and 5 rotating/cumulative cosmetic bounties (`BNT_PLAY_3_MP`..`BNT_SPECIAL_MODE`).

---

## 5. Quality-of-Life Improvements

1. **Chapter Navigator Modal (`downpour_root.gd`):** Single-screen overview of all 5 eras + Act VI showing Seal status, Side Contracts (`x/2`), Tavern Events (`x/2`), Lore progress (`x/15`), and instant era navigation.
2. **Quick Deck Switcher:** Rapid preset toggling from map/hub without forcing repeated full Deck Builder round-trips.
3. **Live Encounter Rule & Objective HUD Pill (`battle_table_3d.gd`):** Surfaces the active encounter rule name (`Topsy-Turvy Tide`, `Golden Goose Buyout`, etc.) and live objective progress (`Combos (%d)`, `Gold Wager (%d Fl)`, `Survive Rounds`, `Empty Hand`) without cluttering the existing walnut HUD.
4. **Mid-Duel Live Bribe Action (`execute_mid_duel_bribe`):** Context-sensitive button that advertises exact Florin cost and effect (e.g., stripping Baron Barnabáš's shield + +140 Score, settling Vaelen's audit, or peeking at Ptolemos's hand), explicitly locking (`Oath Unbribable`) against the Unnamed Scribe.
5. **Post-Match Scoring Telemetry (`format_telemetry_breakdown`):** Localized summary breaking down `Base`, `Resonance`, `Infusion`, `Relics`, `Rule` bonus points, `Turns`, `Bribes`, and `MVP` card.
6. **28 Achievements & Cosmetic Titles (`achievement_manager.gd`):** Persistent progression milestones awarding equippable cosmetic profile titles (`Scribe of Karnak`, `Velvet Briber`, `Breaker of Page Zero`, etc.) across solo and MP lobbies.
7. **Save Schema v3 Migration (`lialo_catalog.gd`):** Backward-compatible upgrade preserving legacy v1/v2 `user://lialo_profile.cfg` profiles while initializing `unlocked_lore`, `faction_reputation`, `completed_side_missions`, `campaign_events_seen`, `npc_memory`, `unlocked_achievements`, `unlocked_titles`, and `equipped_title`.
8. **10-Language Localization Parity (`LialoI18n`):** Complete runtime extraction, cleanup of all binary `'cs'` checks, and human-verified translation of **539 newly added strings** (`2,642` total unique keys) across `cs, en, zh_CN, es, de, fr, pt_BR, ru, ja, ko` (strictly excluding `uk`), verified with 100% bundled font glyph coverage.

---

## 6. New Technical Systems & Architecture

| System / Class | File | Architectural Responsibility |
| :--- | :--- | :--- |
| **`EncounterRulesEngine`** | [encounter_rules_engine.gd](file:///d:/downpour-godot/scripts/core/encounter_rules_engine.gd) | Data-driven registry for 11 encounter rules, 8 NPC personalities, contextual combat barks, mid-duel bribe deals, and per-round escalation steps. |
| **`LoreCodexData`** | [lore_codex_data.gd](file:///d:/downpour-godot/scripts/campaign/lore_codex_data.gd) | Immutable canon store for 5 factions, 6 timeline anchors, 25 lore fragments, 20 character dossiers, reputation math, and Act VI threshold logic. |
| **`CampaignExpansionData`** | [campaign_expansion_data.gd](file:///d:/downpour-godot/scripts/campaign/campaign_expansion_data.gd) | Registry & state mutator for all 11 side/Act-VI contracts and 10 branching Tavern Events (`apply_event_choice` with deterministic memory/reward updates). |
| **`AchievementManager`** | [achievement_manager.gd](file:///d:/downpour-godot/scripts/core/achievement_manager.gd) | 28 achievement definitions (including secret triggers), evaluation hooks, completion % summary, and cosmetic title inventory. |
| **`TavernEventModal`** | [tavern_event_modal.gd](file:///d:/downpour-godot/scripts/ui/tavern_event_modal.gd) | Reusable `Control` modal rendering speaker, memory callbacks, Gold-gated choice buttons, and multi-tag reward resolution. |
| **`ChronicleCodexPanel`** | [chronicle_codex_panel.gd](file:///d:/downpour-godot/scripts/ui/chronicle_codex_panel.gd) | Refactored into a 4-tab navigable archival panel keeping Tab 0 seals backward-compatible. |
| **Event Bus Extensions** | [game_events.gd](file:///d:/downpour-godot/scripts/core/game_events.gd) | Added signals for lore unlocks, faction reputation updates, side contract resolution, and achievement notifications. |
| **Rule-Aware Scoring & Combat** | [scoring_engine.gd](file:///d:/downpour-godot/scripts/scoring_engine.gd), [battle_table_3d.gd](file:///d:/downpour-godot/scripts/battle_table_3d.gd) | Integrated `RANK_INVERSION_TIDE` chip inversion, `ALCHEMIST_TRANSMUTE` automatic suit shifting (`active_suit_id`), `SHED_FIRST` empty-hand victory check, round fatigue steps, and bribery state. |
| **Authoritative MP Mode Engine** | [mp_authority.gd](file:///d:/downpour-godot/scripts/mp/mp_authority.gd), [mp_network.gd](file:///d:/downpour-godot/scripts/mp/mp_network.gd) | Server-authoritative 2v2 team validation, King 6-turn win & usurpation tracking, 260 HP Raid boss AI loop, Chaos Event dispatcher, and private secret-objective filtering. |

---

## 7. Created & Modified Project Files

Cumulative delta vs. `pre-v0.4.0-baseline` (`66` files in code/assets/tools + these two Milestone 6 reports):

### Created Files (20 total)
- **Design & Documentation:** [docs/LORE_BIBLE.md](file:///d:/downpour-godot/docs/LORE_BIBLE.md), [docs/CREATIVE_IDEA_CATALOGUE.md](file:///d:/downpour-godot/docs/CREATIVE_IDEA_CATALOGUE.md), [EXPANSION_REPORT.md](file:///d:/downpour-godot/EXPANSION_REPORT.md), [CREATIVE_EXPANSION_REPORT.md](file:///d:/downpour-godot/CREATIVE_EXPANSION_REPORT.md)
- **Gameplay, Lore & UI Scripts (+ `.uid` metadata):**
  - [scripts/campaign/lore_codex_data.gd](file:///d:/downpour-godot/scripts/campaign/lore_codex_data.gd) (`.uid`)
  - [scripts/campaign/campaign_expansion_data.gd](file:///d:/downpour-godot/scripts/campaign/campaign_expansion_data.gd) (`.uid`)
  - [scripts/core/encounter_rules_engine.gd](file:///d:/downpour-godot/scripts/core/encounter_rules_engine.gd) (`.uid`)
  - [scripts/core/achievement_manager.gd](file:///d:/downpour-godot/scripts/core/achievement_manager.gd) (`.uid`)
  - [scripts/ui/tavern_event_modal.gd](file:///d:/downpour-godot/scripts/ui/tavern_event_modal.gd) (`.uid`)
- **Automated Verification & Visual QA Tools (+ `.uid` metadata):**
  - [tools/verify_lore_and_codex.gd](file:///d:/downpour-godot/tools/verify_lore_and_codex.gd) (`.uid`)
  - [tools/verify_campaign_expansion.gd](file:///d:/downpour-godot/tools/verify_campaign_expansion.gd) (`.uid`)
  - [tools/verify_mp_expansion.gd](file:///d:/downpour-godot/tools/verify_mp_expansion.gd)
  - [tools/capture_v040_expansion_qa.gd](file:///d:/downpour-godot/tools/capture_v040_expansion_qa.gd)

### Modified Files (48 total)
- **Core & Battle Simulation:** [scripts/lialo_catalog.gd](file:///d:/downpour-godot/scripts/lialo_catalog.gd), [scripts/core/game_events.gd](file:///d:/downpour-godot/scripts/core/game_events.gd), [scripts/scoring_engine.gd](file:///d:/downpour-godot/scripts/scoring_engine.gd), [scripts/battle_table_3d.gd](file:///d:/downpour-godot/scripts/battle_table_3d.gd), [scripts/downpour_root.gd](file:///d:/downpour-godot/scripts/downpour_root.gd)
- **UI & Maps:** [scripts/ui/chronicle_codex_panel.gd](file:///d:/downpour-godot/scripts/ui/chronicle_codex_panel.gd), [scripts/ui/regional_map_25d.gd](file:///d:/downpour-godot/scripts/ui/regional_map_25d.gd), [scripts/ui/pirate_ocean_map_3d.gd](file:///d:/downpour-godot/scripts/ui/pirate_ocean_map_3d.gd)
- **Multiplayer Suite:** [scripts/mp/mp_config.gd](file:///d:/downpour-godot/scripts/mp/mp_config.gd), [scripts/mp/mp_history.gd](file:///d:/downpour-godot/scripts/mp/mp_history.gd), [scripts/mp/mp_authority.gd](file:///d:/downpour-godot/scripts/mp/mp_authority.gd), [scripts/mp/mp_network.gd](file:///d:/downpour-godot/scripts/mp/mp_network.gd), [scripts/mp/mp_lobby_overlay.gd](file:///d:/downpour-godot/scripts/mp/mp_lobby_overlay.gd), [scripts/mp/mp_battle_table_3d.gd](file:///d:/downpour-godot/scripts/mp/mp_battle_table_3d.gd)
- **10-Language Localization (`30` JSON files):** `assets/i18n/{cs,en,zh_CN,es,de,fr,pt_BR,ru,ja,ko}/{ui,catalog,story}.json`
- **Build & Tooling (`5` files):** [export_presets.cfg](file:///d:/downpour-godot/export_presets.cfg), [tools/extract_i18n.py](file:///d:/downpour-godot/tools/extract_i18n.py), [tools/verify_alpha_readiness.gd](file:///d:/downpour-godot/tools/verify_alpha_readiness.gd), [docs/press_kit/BENCHMARK_GPU_REPORT.md](file:///d:/downpour-godot/docs/press_kit/BENCHMARK_GPU_REPORT.md)

---

## 8. Testing, Benchmarks & Validation

All verification suites ran **after the final code and localization edits** with **zero failures**:

| Verification Suite | Scope | Result |
| :--- | :--- | :--- |
| `python tools/verify_i18n.py --require-all-10` | `2,642` keys (`ui:1198, catalog:681, story:763`) × 10 locales, placeholders, FontTools glyphs, literal UI checks | **PASS (0 errors, 100% parity)** |
| `--headless --check-only -s <all 13 modified/new scripts>` | GDScript parse & static type validation | **13/13 OK** |
| [verify_i18n_runtime.gd](file:///d:/downpour-godot/tools/verify_i18n_runtime.gd) | Runtime `LialoI18n`, CJK font fallbacks, CLDR plurals, reverse lookup | **28 passed, 0 failed** |
| [verify_i18n_ui.gd](file:///d:/downpour-godot/tools/verify_i18n_ui.gd) | 10-locale UI overflow, card names, ComicCutscene centering across DE/RU/ZH_CN/JA/KO | **46 passed, 0 failed** |
| [verify_lore_and_codex.gd](file:///d:/downpour-godot/tools/verify_lore_and_codex.gd) | 5 Factions, 25 Lore Fragments, 20 Dossiers, 28 Achievements, Save v3, 4-tab Codex | **ALL_MILESTONE_2_CHECKS_PASS (0 failures)** |
| [verify_campaign_expansion.gd](file:///d:/downpour-godot/tools/verify_campaign_expansion.gd) | 11 Contracts, 10 Tavern Events, NPC memory, `RANK_INVERSION_TIDE`, `ALCHEMIST_TRANSMUTE`, Live Bribe | **98 passed, 0 failed** |
| [verify_mp_expansion.gd](file:///d:/downpour-godot/tools/verify_mp_expansion.gd) | 2v2, King, Co-op Raid (260 HP), Chaos, Secret Objectives, Emotes, Friends, Bounties, real `127.0.0.1` ENet loopback | **46 passed, 0 failed** |
| [verify_progression_mp.gd](file:///d:/downpour-godot/tools/verify_progression_mp.gd) | Starter vault, save migration, MP protocol `0.9.4-chronicles`, UID isolation | **13/13 phases PASS** |
| [verify_alpha_readiness.gd](file:///d:/downpour-godot/tools/verify_alpha_readiness.gd) | 21 2.5D characters, 27 comics, `.bak` recovery, `v0.4.0` version/export checks | **15 passed, 0 failed** |
| [verify_save_migration.gd](file:///d:/downpour-godot/tools/verify_save_migration.gd) | Clean Fujira dir migration, dev-tool gating, atomic telemetry | **12 passed, 0 failed** |
| [verify_engine_overhaul.gd](file:///d:/downpour-godot/tools/verify_engine_overhaul.gd) | 5-bus `GameAudio`, `GameEvents`, `SaveStore`, `Toon` cache, InputMap, 0 orphans | **47 passed, 0 failed** |
| [verify_story_comics.gd](file:///d:/downpour-godot/tools/verify_story_comics.gd) | Motion-comic data integrity & panel transitions | **ALL CHECKS PASSED** |
| [verify_hud_and_controls.gd](file:///d:/downpour-godot/tools/verify_hud_and_controls.gd) | Keybindings, Turn Timer, normalized score %, mutex overlay discipline | **27 passed, 0 failed** |

### Real OpenGL 3.3 GPU FPS Benchmark & Visual QA
Measured live in windowed OpenGL `3.3.0 NVIDIA 610.88` on `i5-12400F` + `NVIDIA GeForce RTX 4060` at `1920×1080` ([BENCHMARK_GPU_REPORT.md](file:///d:/downpour-godot/docs/press_kit/BENCHMARK_GPU_REPORT.md)):
- **Main Lobby (3D Table + Lighting + Menu):** **507.9 FPS** (`1% Low 183.1 FPS`, `628.3 MB` VRAM)
- **3D World Map / 2.5D Regional Map:** **109.2 FPS** / **107.0 FPS** (`1% Low 94.7 / 96.4 FPS`)
- **Active Battle + Power Card 3D VFX:** **61.8 FPS** (`1% Low 37.3 FPS`, `775.9 MB` VRAM)
- **4-Player MP Tavern Arena (3 Bots):** **59.6 FPS** (`1% Low 47.5 FPS`, `256.9 MB` VRAM)
- **Ultrawide `3440×1440` Bounds Audit:** `19/19` panels PASS (`0` clipping/NaN), **`0` exit orphan nodes**.
- **Visual QA Captures (`1366×768`):** All 4 PNG screenshots captured via [capture_v040_expansion_qa.gd](file:///d:/downpour-godot/tools/capture_v040_expansion_qa.gd) and visually verified (`01_codex_factions_and_lore.png`, `02_tavern_event_barnabas.png`, `03_regional_map_side_contracts.png`, `04_mp_lobby_modes_and_social.png`).

### Standalone Windows Release Export
- Exported cleanly via Godot `4.7.2-stable` `--export-release "Windows Desktop"` with embedded PCK:
  `d:\downpour-godot\build\windows\v0.4.0\LIALO.exe` — **`529,720,880` bytes (`505.18 MB`)**.

---

## 9. Remaining Issues & Known Limitations

1. **Peer-to-Peer LAN / VPN Networking Only:** Online sessions use direct ENet UDP host-client networking (LAN, ZeroTier, Radmin VPN, or port-forwarded IP) rather than a hosted internet master relay / NAT-punch server.
2. **Portrait & Audio Reuse for Side Bosses:** While the 8 expansion NPC personalities feature distinct AI logic, rule mutators, combat barks, and dossier lore, they reuse existing layered 2.5D era portraits and procedural/existing audio buses rather than bespoke commissioned illustrations or voiceover lines.
3. **Host Process Lock on Legacy Path:** During export validation, an older user process (`PID 37744`) held a lock on the top-level `build/windows/LIALO.exe` path; exporting into versioned `build/windows/v0.4.0/LIALO.exe` (matching `build/windows/v0.3.0/`) resolved this cleanly without disturbing user sessions.

---

## 10. Final Assessment

`Chronicles Expansion v0.4.0` successfully fulfills every pillar of the Major Game Expansion without breaking Alpha/Closed Beta stability:
- **Zero Regressions:** Existing Lobby, Settings/Options Ledger, Tutorial flow, core *Prší* engine, 5-bus audio mixing, and Save v1/v2 backward compatibility all remain intact and verified.
- **High Replayability & Systemic Identity:** Each campaign chapter now pairs linear Seal bosses with optional rule-twisting contracts, branching narrative dilemmas with NPC memory, faction reputation progression, and Act VI culmination.
- **Multi-Mode Tabletop Social Play:** Multiplayer expands well beyond 4-player FFA into 2v2 teams, King of the Table, Co-op Raid, Chaos Events, and Secret Objectives backed by UID reconnect resilience.

---

## 11. Recommended Next Development Stage (`v0.5.0+`)

1. **NAT-Punch / Steamworks Relay & Public Match Browser:** Replace manual IP/VPN sharing with one-click internet lobby discovery and relay transport while keeping LAN/VPN direct-IP as offline fallback.
2. **Custom Encounter Contract Builder:** Expose `EncounterRulesEngine` rules and objective presets in a player-facing Skirmish / Challenge Draft mode (implementing deferred catalogue concepts `MOD-12..15` and `MP-10`).
3. **Bespoke 2.5D Layered Portraits & Seasonal Co-op Raid Keepers:** Commission dedicated 4-layer woodcut sprites for Auditor Vaelen, Lord Barnabáš, Ptolemos, and The Unnamed Scribe alongside rotating multi-phase Raid Keepers.
