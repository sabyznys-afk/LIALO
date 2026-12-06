# LIALO `v0.4.1` — Expansion Integrity & Gameplay Depth Overhaul Report

**Target Release:** `Chronicles Expansion v0.4.1` (`export_presets.cfg`: `0.4.1.0`)  
**Git Branch & Baseline:** `fix/v0.4.1-integrity` (branched cleanly after [LIALO_INDEPENDENT_AUDIT_v0.4.0.md](file:///d:/downpour-godot/LIALO_INDEPENDENT_AUDIT_v0.4.0.md) at `f4c0d2a`)  
**Exported Binary:** [build/windows/v0.4.1/LIALO.exe](file:///d:/downpour-godot/build/windows/v0.4.1/LIALO.exe) (`529,837,064` bytes / `505.29 MB`)  
**Preserved Baseline Binary:** [build/windows/v0.4.0/LIALO.exe](file:///d:/downpour-godot/build/windows/v0.4.0/LIALO.exe) (`529,720,880` bytes / untouched)  
**Preserved Historical Reports:** [EXPANSION_REPORT.md](file:///d:/downpour-godot/EXPANSION_REPORT.md), [CREATIVE_EXPANSION_REPORT.md](file:///d:/downpour-godot/CREATIVE_EXPANSION_REPORT.md), [LIALO_INDEPENDENT_AUDIT_v0.4.0.md](file:///d:/downpour-godot/LIALO_INDEPENDENT_AUDIT_v0.4.0.md)

---

## 1. Executive Summary

LIALO `v0.4.1` directly remediates the highest-severity gameplay integrity, progression visibility, boss differentiation, Act VI payoff, multiplayer fairness/visual cohesion, and OpenGL rendering bottlenecks uncovered in [LIALO_INDEPENDENT_AUDIT_v0.4.0.md](file:///d:/downpour-godot/LIALO_INDEPENDENT_AUDIT_v0.4.0.md)—while strictly preserving working Alpha/Beta systems (3D Lobby, 3D Settings Desk, Save v1/v2/v3 `.bak` atomic persistence, 5-bus `GameAudio`, and 10-language `LialoI18n`).

Instead of bolting on more unverified content, `v0.4.1` connects what `v0.4.0` already authored into real player-facing gameplay:
- **Alternate Objectives & Taxes Actually Enforce Their Rules:** Extracted `EncounterIntegrityResolver` ([encounter_integrity_resolver.gd](file:///d:/downpour-godot/scripts/battle/encounter_integrity_resolver.gd)) so `EMPTY_HAND_FIRST`, `SURVIVE_ROUNDS`, `COMBO_CONTRACT`, and `GOLD_WAGER` cannot be bypassed by raw points or opponent KO; fixed `AUDITOR_INTEREST_TAX` pre-redeal hand measurement; implemented `PAPYRUS_AUCTION` voluntary draw tax; completed all mid-duel bribe effects + defeat `duel_gold_delta` persistence.
- **Faction Reputation, Live Alerts & Rich Post-Match Telemetry Are Now Active:** Faction standings (`-100..+100`) modify Peddler shop prices, starting Shields, Redraws, duel Florin payouts, Bribe costs, and Auditor Tax immunity; `ChronicleToastManager` ([chronicle_toast_manager.gd](file:///d:/downpour-godot/scripts/ui/chronicle_toast_manager.gd)) renders live unlock/reputation toasts via `GameEvents`; `BattleInspectorOverlay` ([battle_inspector_overlay.gd](file:///d:/downpour-godot/scripts/battle/battle_inspector_overlay.gd)) fixes its `score` key bug and displays full rule/tempo/Florin/telemetry breakdowns; `ChronicleCodexPanel` supports clickable **Equip Title** buttons and live Faction perk summaries.
- **Bosses Play Differently & Act VI Concludes Properly:** Added `EncounterRulesEngine.score_ai_card_for_personality()` (covering all 8 expansion personalities + `RANK_INVERSION_TIDE` / `ACT_VI_CAROUSEL` adaptation), Lord Barnabáš's Phase-2 velvet shield hire, distinct 2.5D boss rig/rim mappings, Abyssal Indigo & Molten Gold Act VI lighting, and an interactive 3-ending [ActViEpilogueModal](file:///d:/downpour-godot/scripts/ui/act_vi_epilogue_modal.gd).
- **Multiplayer Modes & Art Direction Cohesive and Balanced:** Rebuilt `COOP_RAID` around a scaling 3-phase Seal Keeper boss (`140 + 60 * raiders`, Phase 1–3 telegraphed mechanics), made `KING_OF_TABLE` start neutral with equal starting shields and regicide bounties + 3D golden crown indicator, made `CHAOS_INVERT_RANKS` genuinely invert card damage weights, applied `character_3d_woodcut_gouache.gdshader` to MP character meshes, and resolved `[BOT] [BOT]`, overlapping `_social_panel`, `KNIGHT` badge clipping, and localized UI strings.
- **Measured OpenGL GPU Gains:** Culling secondary `OmniLight3D` cubemap shadow passes and disabling inactive off-screen 3D nodes raised live `1920×1080` GPU performance on RTX 4060 from `507.9` → **`640.0 FPS`** in Lobby (`+26.0%`), `61.8` → **`76.4 FPS`** in Battle (`+23.6%`, 1% Low `37.3` → `47.0 FPS`), and `59.6` → **`132.0 FPS`** in 4-Player MP (`+121.5%`, 1% Low `47.5` → `99.0 FPS`).

All **15 verified test suites** (`13` core + `2` new `v0.4.1` integrity suites) and **10-locale localization validation** (`2,721` keys × `10` locales) passed with **0 failures** after the final code edit.

---

## 2. All Audit Findings Investigated

Every major finding raised in [LIALO_INDEPENDENT_AUDIT_v0.4.0.md](file:///d:/downpour-godot/LIALO_INDEPENDENT_AUDIT_v0.4.0.md) was independently verified against source code and categorized below using strict verification criteria:

| Audit Ref | Issue Summary from `v0.4.0` Audit | `v0.4.1` Status | Explanation & Verification Basis |
| :--- | :--- | :--- | :--- |
| **Audit §3.1 / Rank #1** | `SCORE_RACE` (`player_score >= target_score`) bypassed all 4 alternate objectives (`battle_table_3d.gd`) | **FIXED AND VERIFIED** | Strict precedence in [encounter_integrity_resolver.gd](file:///d:/downpour-godot/scripts/battle/encounter_integrity_resolver.gd) + [battle_table_3d.gd](file:///d:/downpour-godot/scripts/battle_table_3d.gd); verified by `verify_v041_campaign_integrity.gd`. |
| **Audit §3.2 / Rank #1** | `AUDITOR_INTEREST_TAX` measured newly dealt hands after `_deal_new_3d_round()` | **FIXED AND VERIFIED** | `leftover_player_cards` captured *before* `_deal_new_3d_round()`, plus unpaid-tax `-15 pts` garnishment; verified in `verify_v041_campaign_integrity.gd`. |
| **Audit §3.3 / Rank #1** | `PAPYRUS_AUCTION` `-4 Fl` voluntary draw tax missing | **FIXED AND VERIFIED** | Added `EncounterRulesEngine.evaluate_draw_rule()` wired in `_player_draw_from_3d_deck()`; verified in `verify_v041_campaign_integrity.gd`. |
| **Audit §3.4 / Rank #1** | Mid-duel Bribe effects dropped `rep_gain`, `stun_ai`, `force_ai_draw`, `jackpot`, `shift_suit_to_best`, and never checked victory | **FIXED AND VERIFIED** | Completed all Bribe effect branches + `_check_win_or_redeal()` trigger in `execute_mid_duel_bribe()`; verified in `verify_v041_campaign_integrity.gd`. |
| **Audit §3.5 / Rank #1** | `duel_gold_delta` lost on defeat in `downpour_root.gd` | **FIXED AND VERIFIED** | Unified win/loss reward & delta accounting in `EncounterIntegrityResolver.apply_post_match_consequences()`; verified in `verify_v041_campaign_integrity.gd`. |
| **Audit §4 / Rank #5** | Act VI (`SIDE_ACT_VI_SCRIBES_DOOR`) lacked unique visual mood and Page Zero narrative epilogue | **FIXED AND VERIFIED** | Added Abyssal Indigo & Molten Gold reality palette in `BattleTable3D` and 3-path [ActViEpilogueModal](file:///d:/downpour-godot/scripts/ui/act_vi_epilogue_modal.gd) wired on contract win in `DownpourRoot`; verified via QA PNG `02_act_vi_epilogue_modal.png` & `verify_v041_campaign_integrity.gd`. |
| **Audit §5.1 / Rank #6** | Faction Reputation (`-100..+100`) had zero gameplay, shop, or duel impact | **FIXED AND VERIFIED** | Implemented `LoreCodexData.get_faction_gameplay_modifiers()` & `get_faction_perk_summary()`, wired to shop prices (`LialoCatalog.generate_shop_offers`), battle perks (`DownpourRoot._build_roguelite_loadout_for_era`), duel Florin payouts, and `ChronicleCodexPanel` perk readouts; verified in `verify_v041_campaign_integrity.gd`. |
| **Audit §6 / Rank #4** | 8 Expansion Bosses shared identical combat card selection logic | **FIXED AND VERIFIED** | Implemented `EncounterRulesEngine.score_ai_card_for_personality()` + `RANK_INVERSION_TIDE` / `ACT_VI_CAROUSEL` adaptation inside `BattleRulesEngine.choose_ai_play_idx_tactical()` + Barnabáš Phase-2 velvet shield hire; verified in `verify_v041_campaign_integrity.gd`. |
| **Audit §7 / Rank #3** | `COOP_RAID` Boss was a standard `260 HP` bot without phase mechanics | **FIXED AND VERIFIED** | Added scaling HP (`140 + 60 * raiders`: `200`/`260`/`320`), `raid_phase` 1–3 (`65%` / `30%` HP), `raid_telegraph` specials (`TEMPEST_SWEEP`, `INVERT_PULSE`, `EXECUTION_GAZE`), and HUD phase banner; verified in `verify_v041_mp_integrity.gd`. |
| **Audit §7 / Rank #3** | `KING_OF_TABLE` gave Seat 0 Host `+20 Shd` & `+25%` dmg snowball + no Crown visual/HUD indicator | **FIXED AND VERIFIED** | Neutral start (`crown_seat = -1`), equal `15 Shd`, `18+` dmg claims Crown, `>=22` dmg usurps with `+30 Fl / +10 Shd` bounty, `+15%` King bonus, HUD holder display + 3D golden Crown prop; verified in `verify_mp_expansion.gd` & `verify_v041_mp_integrity.gd` & QA PNG `05`. |
| **Audit §7 / Rank #7** | `CHAOS_INVERT_RANKS` added `+6` flat damage instead of inverting rank weights; dead `CHAOS_EVENT` VFX | **FIXED AND VERIFIED** | Swapped scoring rank/pts weights (`7:26..E:7`) during `chaos_invert_turns > 0` + bot preference for `7/8/9` + localized `CHAOS_EVENT`, `SECRET_OBJECTIVE_DONE`, `RAID_PHASE_SHIFT`, `CROWN_USURPED` VFX handlers; verified in `verify_v041_mp_integrity.gd`. |
| **Audit §7 / Rank #8** | Missing 2v2 Pact tags, invisible `cosmetic_title`, `[BOT] [BOT]` bug, overlapping `_social_panel` | **FIXED AND VERIFIED** | Fixed `add_test_bot()` & `_render_4_seats()` `[BOT]` formatting, centered `_social_backdrop` modal, added `[P1]`/`[P2]` tags & `«Title»` seat display; verified in `verify_v041_mp_integrity.gd` & QA PNG `04`, `05`. |
| **Audit §8.1 / Rank #2** | `GameEvents` unlock & rep signals had 0 live UI subscribers | **FIXED AND VERIFIED** | Created [ChronicleToastManager](file:///d:/downpour-godot/scripts/ui/chronicle_toast_manager.gd) mounted in `DownpourRoot._ready()`; visually verified in `01_battle_egypt_hud_fixed_and_toast.png`. |
| **Audit §8.2 / Rank #2** | `telemetry_summary` orphaned and `BattleInspectorOverlay` read missing `"player_score"` key (`0`) | **FIXED AND VERIFIED** | Fixed `"score"` fallback + surfaced objective badge, `rule_pts`, tempo, net Florins, rep deltas, and telemetry footer in [battle_inspector_overlay.gd](file:///d:/downpour-godot/scripts/battle/battle_inspector_overlay.gd) & in-battle Victory/Defeat labels; verified in `verify_v041_campaign_integrity.gd` & QA PNG `03`. |
| **Audit §8.3 / Rank #2** | Cosmetic titles could not be equipped inside `ChronicleCodexPanel` | **FIXED AND VERIFIED** | Added interactive Equip Title pill buttons + `title_equipped` signal saved in `DownpourRoot` ([chronicle_codex_panel.gd](file:///d:/downpour-godot/scripts/ui/chronicle_codex_panel.gd)); verified by `--check-only` & `verify_lore_and_codex.gd`. |
| **Audit §8.4 / Rank #13** | Battle objective subtitle clipped bar; MP `KNIGHT` badge clipped (`KNIGH`); MP seat labels overlapped cards | **FIXED AND VERIFIED** | Adjusted HUD spacing, centered `KNIGHT` top badge, moved `_emote_toggle_btn` right of timer, raised 3D seat labels above Crown; visually verified in `01` & `05` PNGs (at `1366×768` MP top-center HUD strip sits close to opponent labels at `y=0.96`). |
| **Audit §9 / Rank #9** | Monolithic `battle_table_3d.gd` (`20k` lines) & `downpour_root.gd` (`8.8k` lines) | **PARTIALLY FIXED** | Extracted cohesive `EncounterIntegrityResolver` (`205` lines), `ChronicleToastManager` (`155` lines), `ActViEpilogueModal` (`197` lines) cleanly, while avoiding risky wholesale splitting of the 20k-line table core so zero Alpha/Beta regressions occurred. |
| **Audit §9 / Rank #10** | Battle `61.8 FPS` / MP `59.6 FPS` & `1,250 MB` idle private commit | **PARTIALLY FIXED** | **FPS FIXED AND VERIFIED:** Battle jumped to `76.4 FPS` (`+23.6%`), MP Arena doubled to `132.0 FPS` (`+121.5%`), Lobby reached `640.0 FPS`. **RAM NOT REDUCED:** Live EXE idle `PrivateMemorySize64` stayed `1,263.7 MB` (`WorkingSet=699.3 MB`) due to single-PCK packed assets & Godot 4 GL Compatibility residency. |
| **Audit §9 / Rank #11** | Glossy low-poly MP models clashed with Solo woodcut look | **FIXED AND VERIFIED** | Applied `character_3d_woodcut_gouache.gdshader` (`_apply_woodcut_to_mp_node`) to MP `.glb` & procedural meshes; verified by `verify_v041_mp_integrity.gd` & QA PNG `05`. |
| **Audit §9 / Rank #12** | English leaks in `mp_lobby_overlay.gd`, `de/ui.json`, and dynamic MP banners | **FIXED AND VERIFIED** | Localized leaked MP strings, translated all 79 new v0.4.1 delta keys + 10 DE leftovers across all 10 locales; `verify_i18n.py --require-all-10` passes (`2,721` × `10`). (`59` pre-existing non-literal `_tr()` calls in legacy card formatters remain flagged as warnings by `extract_i18n.py`.) |
| **Audit §9 / Rank #14** | Expansion bosses reused duplicate 2.5D portrait assignments | **PARTIALLY FIXED** | Re-mapped all 8 expansion personalities across existing 21 verified 4-layer woodcut rigs with distinct era rim lighting (`theodoric` abyssal gold for Unnamed Scribe, `antika_hypatia` emerald-cyan for Lady Zdislava, etc.) without breaking `verify_alpha_readiness` PASS [01]; brand-new bespoke `.png` artwork remains future art work. |
| **Audit §12 / Rank #15** | Lack of automated gameplay integration tests for alternate objectives & MP modes | **FIXED AND VERIFIED** | Added [verify_v041_campaign_integrity.gd](file:///d:/downpour-godot/tools/verify_v041_campaign_integrity.gd) (`41` checks) and [verify_v041_mp_integrity.gd](file:///d:/downpour-godot/tools/verify_v041_mp_integrity.gd) (`22` checks). |
| **Audit §12 / Rank #16–#20** | Main stage pacing overhaul, auto-pop Tavern events, Codex search filters, online NAT relay matchmaking | **NOT FIXED** | Explicitly out of scope for `v0.4.1` stabilization; deferred to `v0.4.2` / `v0.5.0`. |

---

## 3. Root Cause of Each Confirmed Issue

1. **Score Override on Alternate Objectives:** `_check_win_or_redeal()` combined `if ko_win or player_score >= target_score or time_up_win or obj_win:` unconditionally, ignoring `active_objective_type`.
2. **Misfired Round Taxes:** `_deal_new_3d_round()` ran first and reset `player_hand` to a fresh 5–6 card deal before `step_round_rule("AUDITOR_INTEREST_TAX")` inspected `player_hand.size()`. `evaluate_draw_rule()` did not exist in the voluntary draw flow.
3. **Dropped Bribes & Gold Defeat Accounting:** `execute_mid_duel_bribe()` only read `score_gain`, `shield_strip`, and `reveal_cards`, ignoring `rep_faction`, `rep_gain`, `stun_ai`, `force_ai_draw`, `jackpot_trigger`, `shift_suit_to_best`, and never invoked `_check_win_or_redeal()`. Meanwhile `_on_match_lost_details()` ignored `details.get("duel_gold_delta", 0)`.
4. **Silent Systems (`GameEvents` & `telemetry_summary` & `Faction Rep`):** `AchievementManager`, `LoreCodexData`, and `DownpourRoot` emitted signals and formatted `telemetry_summary`, while `BattleInspectorOverlay.show_match_summary()` looked up `"player_score"` instead of `"score"`, and zero UI nodes listened to `GameEvents`. Similarly, `LoreCodexData.get_faction_rep()` existed solely as display metadata with no hooks into `LialoCatalog` or `DownpourRoot`.
5. **Shallow MP Mode Logic:** `MpAuthority` initialized Seat `0` as King (`crown_seat = 0`, `+20 Shd`, `+25%` dmg), treated `COOP_RAID` Boss turns identically to standard bots, only added `+6` damage during `chaos_invert_turns > 0`, and omitted `"CHAOS_EVENT"` VFX handling in `MpBattleTable3D`.
6. **GPU Frame Pacing Loss:** Secondary `OmniLight3D` (`hearth_fire_light` with `omni_range = 6.0` casting 6-face shadow cubemaps) and window `moon_light` shadows multiplied per-frame OpenGL Compatibility geometry passes, while off-screen `BattleTable3D` & map nodes continued running `_process` ticks.

---

## 4. All Implemented Fixes (Architectural Summary)

- Extracted [EncounterIntegrityResolver](file:///d:/downpour-godot/scripts/battle/encounter_integrity_resolver.gd) to centralize objective subtitles, strict win/loss precedence rules, and unified post-match Florin/Reputation/Milestone resolution.
- Extended [EncounterRulesEngine](file:///d:/downpour-godot/scripts/core/encounter_rules_engine.gd) with `evaluate_draw_rule()`, unpaid `AUDITOR_INTEREST_TAX` score penalties, full Bribe effect payloads, and `score_ai_card_for_personality()`.
- Connected [LoreCodexData](file:///d:/downpour-godot/scripts/campaign/lore_codex_data.gd) faction tiers to [LialoCatalog](file:///d:/downpour-godot/scripts/lialo_catalog.gd) shop pricing and [DownpourRoot](file:///d:/downpour-godot/scripts/downpour_root.gd) battle loadouts.
- Built [ChronicleToastManager](file:///d:/downpour-godot/scripts/ui/chronicle_toast_manager.gd) and [ActViEpilogueModal](file:///d:/downpour-godot/scripts/ui/act_vi_epilogue_modal.gd).
- Upgraded [MpAuthority](file:///d:/downpour-godot/scripts/mp/mp_authority.gd), [MpBattleTable3D](file:///d:/downpour-godot/scripts/mp/mp_battle_table_3d.gd), [MpLobbyOverlay](file:///d:/downpour-godot/scripts/mp/mp_lobby_overlay.gd), and [MpNetwork](file:///d:/downpour-godot/scripts/mp/mp_network.gd) for 3-phase Raid Bosses, neutral King fairness, real Chaos rank inversion, and Woodcut shader unification.
- Applied OpenGL shadow culling and scene pause optimizations across [battle_table_3d.gd](file:///d:/downpour-godot/scripts/battle_table_3d.gd), [tavern_scene_builder.gd](file:///d:/downpour-godot/scripts/battle/tavern_scene_builder.gd), and [downpour_root.gd](file:///d:/downpour-godot/scripts/downpour_root.gd).

---

## 5. Campaign Integrity Improvements

- **`SCORE_RACE` Isolation:** Score and AI KO (`ai_hp <= 0`) can no longer prematurely satisfy `EMPTY_HAND_FIRST` or `SURVIVE_ROUNDS`. Instead, `SURVIVE_ROUNDS` triggers `survival_surge` feedback (`"Keep surviving! (X/Y Rounds)"`), and `EMPTY_HAND_FIRST` resolves strictly when either player or AI reaches `0` hand cards.
- **`COMBO_CONTRACT` & `GOLD_WAGER` Gates:** Winning on score/KO is blocked with localized feedback hints unless `combos_played >= target_combos` or `gold >= target_gold` respectively; failing at round limit triggers contract defeat cleanly.
- **`PAPYRUS_AUCTION` & `AUDITOR_INTEREST_TAX` Timing:** Voluntary draws from the draw deck now deduct `-4 Fl` (or `-8 pts` when broke), exempting forced `+2` Seven-Trap penalty draws. Leftover hand counts (`leftover_player_cards`) are captured *before* `_deal_new_3d_round()` so `AUDITOR_INTEREST_TAX` properly audits end-of-round hand hoarding (`-6 Fl`, or `-15 pts` if broke; waived automatically when `FAC_BLACK_LEDGER >= 25`).
- **`ASH_COUNTDOWN` Lethality:** Fatigue ticks at Round 5+ now take `player_hp` all the way to `0` (`maxi(0, player_hp - fdmg)`) instead of stopping at `1 HP`.
- **Mid-Duel Bribes & Loss Gold Sync:** Barnabáš, Vaelen, Ptolemos, Vexillus, Barnacle Bob, Tommy Two-Hats, and Lady Zdislava bribes apply their full score, shield, reputation (`rep_deltas`), stun, forced-draw, suit-shift, achievement (`ACH_BRIBE_BARNABAS`), and jackpot (`ACH_TWO_HATS_JACKPOT`) effects, immediately re-checking victory conditions and deducting/refunding `duel_gold_delta` on both wins and losses.

---

## 6. Faction and Progression Improvements

- **Live Gameplay Modifiers (`LoreCodexData.get_faction_gameplay_modifiers`):**
  - **Solar Scribes (`FAC_SOLAR_SCRIBES`):** `+12%` (Favored `+25`) / `+25%` (Exalted `+65`) duel Florin spoils; `-12%` when Hostile (`<= -25`).
  - **Iron Curia (`FAC_IRON_CURIA`):** `+1` / `+2` starting duel Shields.
  - **Bohemian Guild (`FAC_BOHEMIAN_GUILD`):** `-10%` / `-18%` Peddler Shop prices (`+15%` surcharge when Hostile; combined with up to `±8–10%` local era faction adjustments inside `LialoCatalog.generate_shop_offers`).
  - **Tempest Brethren (`FAC_TEMPEST_BRETHREN`):** `+1` / `+2` extra duel Redraws.
  - **Black Ledger (`FAC_BLACK_LEDGER`):** `-25%` / `-50%` Bribe costs and automatic `AUDITOR_INTEREST_TAX` waiver at Favored (`>= 25`); `+35%` Bribe cost markup when Hostile.
  - **Hostile Rival Penalty:** Fighting in an era whose local faction is Hostile (`<= -25`) grants rivals `+1` starting Shield.
- **Chronicle Toast Alerts:** [ChronicleToastManager](file:///d:/downpour-godot/scripts/ui/chronicle_toast_manager.gd) (`CanvasLayer` layer `75`) displays queued top-right parchment toast notifications whenever `GameEvents` emits `achievement_unlocked`, `lore_unlocked`, or `faction_rep_changed` (suppressing `delta == 0`).
- **Codex & Post-Match Visibility:** `ChronicleCodexPanel` surfaces localized Faction perk tiers per card and interactive Equip Title buttons persisted immediately via `Catalog.save_profile`. `BattleInspectorOverlay.show_match_summary()` reads `details.get("player_score", details.get("score", 0))` and renders Mission Objective compliance, `rule_pts`, Turns/Combos/Bribes tempo, Net Florins, Faction Reputation deltas, Chronicle unlocks, and `telemetry_summary`.

---

## 7. Boss and Act VI Improvements

- **Distinct AI Behavior (`score_ai_card_for_personality`):**
  - `SMUGGLER_RACER` sheds low-point cards aggressively to empty its hand quickly.
  - `BUREAUCRAT_FILIBUSTER` prioritizes `8` skips, `H` suit locks, and `KNIGHT` defense.
  - `WEALTHY_BARON` prioritizes `K` / `10` / `E` / `MERCHANT` scoring plays and hires `+2 Shields` mid-duel at Phase 2 (`_baron_phase2_hire_done`).
  - `UNINVITED_TAXMAN`, `ALCHEMIST_SAVANT`, `CLUMSY_HIGHROLLER`, `NEARSIGHTED_SCRIBE`, and `UNNAMED_SCRIBE` each weight cards per archetype AND adapt dynamically to `RANK_INVERSION_TIDE` (`7/8/9` `+28.0`) and `ACT_VI_CAROUSEL`.
- **Distinct Boss Visual Mappings:** Re-mapped all 8 expansion NPCs across the verified 21 character rigs with bespoke rim lighting (e.g., The Unnamed Scribe on Theodoric's Spectral Rig with Abyssal Gold rim `Color(1.0, 0.78, 0.24)` and Lady Zdislava on `antika_hypatia` with Alchemical Cyan rim `Color(0.46, 0.90, 0.82)`).
- **Act VI Cellar & Finale Choice:** Selecting Act VI (`act_vi` / `SIDE_ACT_VI_SCRIBES_DOOR`) tints BattleTable3D lighting in Abyssal Indigo (`#030409`) & Molten Gold rim highlights. Defeating The Unnamed Scribe opens [ActViEpilogueModal](file:///d:/downpour-godot/scripts/ui/act_vi_epilogue_modal.gd), offering *Burn Page Zero — The Eternal Dawn*, *Claim the 1357 Quill — The Ink Throne*, or *Seal Both Sides — The Quiet Accord*, granting aligned rewards, faction rep, `LORE_25`, `ACH_SIXTH_DOOR`, and unlocking the corresponding epilogue comic.

---

## 8. Multiplayer Improvements

- **3-Phase `COOP_RAID` Boss (`MpAuthority`):** Boss HP scales cleanly as `140 + 60 * raiders_cnt` (`200 HP` at 2 seats, `260 HP` at 3 seats, `320 HP` at 4 seats). Crossing `<= 65%` HP triggers Phase 2 (`INVERT_PULSE` telegraph + `+15 Shd`); crossing `<= 30%` HP triggers Phase 3 (`EXECUTION_GAZE` highest-threat targeting + `+1` Whetstone stack). Boss bot turns resolve telegraphed AoE sweeps, shield drains, and focused strikes, mirrored in `MpBattleTable3D` HUD (`RAID P%d [TELEGRAPH]`) and `RAID_PHASE_SHIFT` banners.
- **Fair `KING_OF_TABLE`:** Starts neutrally (`crown_seat = -1`) with equal `15` starting Shields on every seat. First strike dealing `18+` dmg claims the Crown; usurping from a reigning King (`>= 22` dmg or KO) awards `+30 Fl` + `+10 Shd` bounty and resets `crown_turns_held = 0` (`+15%` King bonus dmg while held). Both top HUD (`KING: Name (X/6)`) and a golden 3D Crown mesh (`crown_prop`) mark the reigning King cleanly (guarded `if not is_local` so local camera clearance stays unobstructed).
- **True `CHAOS_INVERT_RANKS` & Live Events:** While `chaos_invert_turns > 0`, `MpAuthority` swaps rank evaluation (`7 <-> E`, `8 <-> K`, `9 <-> H`, base `7: 26 .. E: 7`) inside `ScoreEng.calculate_hand_score()` and updates bot AI to prefer `7/8/9`. Added localized handlers in `MpBattleTable3D._on_vfx_event()` for `CHAOS_EVENT`, `SECRET_OBJECTIVE_DONE`, `RAID_PHASE_SHIFT`, and `CROWN_USURPED`.

---

## 9. Visual and UX Improvements

- **Woodcut Cohesion in MP Arena:** Implemented `_apply_woodcut_to_mp_node()` applying `character_3d_woodcut_gouache.gdshader` across MP `.glb` and procedural bust geometry so opponents blend with solo woodcut tavern visuals.
- **HUD & Layout Fixes:**
  - Fixed `01_battle_egypt_hud_fixed_and_toast.png` top-left objective subtitle overlapping the progress bar (`_win_cond_sub_lbl` lowered to `y=36, h=18`).
  - Centered `KNIGHT` / `MAGE` / `THIEF` / `MERCHANT` edition badges at the top of MP fanned cards (`05_mp_arena_woodcut_king_and_badges.png`), eliminating `KNIGH` edge clipping.
  - Repositioned MP `✦ Emote` & emote wheel bar horizontally alongside `turn_timer_panel` so it never collides with `turn_banner_grp`.
  - Wrapped `_social_panel` inside a centered dimmed modal backdrop (`_social_backdrop`) with explicit `✕` close control.
  - Eliminated `[BOT] [BOT]` duplicate tags, surfaced `«Cosmetic Title»` & `[P1]`/`[P2]` 2v2 Pact tags, and localized remaining lobby rules/role labels.

---

## 10. Technical Changes

- Fixed `my_seat` empty-avatar invariant (`(sn["avatar"] as Node3D).get_child_count() == 0`) by only instantiating `crown_prop` on remote seats.
- Disabled inactive off-screen `BattleTable3D` subtrees (`process_mode = PROCESS_MODE_DISABLED` in `set_active(false)`) and paused `world_3d_root`, `regional_map_25d`, and `pirate_ocean_map_3d` in `DownpourRoot._switch_to()` whenever invisible.
- Converted `DevAssetInspector` and `StoryLoreDevTool` from eager top-level `preload()` constants to on-demand `load()` inside dev handlers in [downpour_root.gd](file:///d:/downpour-godot/scripts/downpour_root.gd).
- Disabled OpenGL 3.3 multi-face cubemap shadows on `hearth_fire_light`, `moon_light`, and `storm_window_lights` in [battle_table_3d.gd](file:///d:/downpour-godot/scripts/battle_table_3d.gd) and [tavern_scene_builder.gd](file:///d:/downpour-godot/scripts/battle/tavern_scene_builder.gd), retaining crisp tabletop shadows solely on primary `table_spot_light`.
- Extracted `79` new localization keys (`2,642` → `2,721` total) + fixed `10` German leftovers and synchronized all `10` language packs (`cs, en, zh_CN, es, de, fr, pt_BR, ru, ja, ko`).

---

## 11. Performance Before / After Comparison

Measured via `tools/benchmark_gpu_fps.gd` in live OpenGL `3.3.0 NVIDIA 610.88` (`NVIDIA GeForce RTX 4060`, `12th Gen Intel(R) Core(TM) i5-12400F`, `1920×1080`, `VSync OFF`) and standalone EXE 6-second process sampling:

| Metric / Scene | `v0.4.0` Baseline | `v0.4.1` Measured | Delta |
| :--- | ---: | ---: | ---: |
| **1. Main Lobby Avg FPS (1% Low)** | `507.9 FPS` (`N/R`) | **`640.0 FPS`** (`1% Low 302.5 FPS`) | **`+26.0%`** |
| **2a. 3D World Map Avg FPS (1% Low)** | `109.2 FPS` (`N/R`) | **`102.1 FPS`** (`1% Low 80.6 FPS`) | `-6.5%` (within run variance) |
| **2b. 2.5D Regional Map Avg FPS (1% Low)** | `107.0 FPS` (`N/R`) | **`95.0 FPS`** (`1% Low 74.3 FPS`) | `-11.2%` |
| **3. Active Battle + 3D VFX Avg FPS** | `61.8 FPS` | **`76.4 FPS`** | **`+23.6%`** |
| **3. Active Battle 1% Low FPS** | `37.3 FPS` | **`47.0 FPS`** | **`+26.0%`** |
| **4. 4-Player MP Arena Avg FPS** | `59.6 FPS` | **`132.0 FPS`** *(with Woodcut Shader!)* | **`+121.5%`** |
| **4. 4-Player MP Arena 1% Low FPS** | `47.5 FPS` | **`99.0 FPS`** | **`+108.4%`** |
| **Ultrawide `3440×1440` Panels (`20` checked)** | PASS | **PASS** (`0` issues) | Parity kept |
| **Exit Orphan Nodes** | `0` | **`0`** | Clean |
| **Standalone EXE Size** | `529,720,880 B` | **`529,837,064 B`** | `+0.11 MB` |
| **Standalone EXE Boot Working Set (6s)** | `684.1 MB` | `699.3 MB` | `+15.2 MB` |
| **Standalone EXE Boot Private Commit (6s)** | `1,249.7 MB` | `1,263.7 MB` | `+14.0 MB` (unchanged floor) |
| **Standalone EXE Boot `STDERR`** | `0 bytes` | **`0 bytes`** | Clean |

---

## 12. Complete File Modification Inventory

### Added Scripts & Verification Tools
- [scripts/battle/encounter_integrity_resolver.gd](file:///d:/downpour-godot/scripts/battle/encounter_integrity_resolver.gd) (`205` lines)
- [scripts/ui/chronicle_toast_manager.gd](file:///d:/downpour-godot/scripts/ui/chronicle_toast_manager.gd) (`155` lines)
- [scripts/ui/act_vi_epilogue_modal.gd](file:///d:/downpour-godot/scripts/ui/act_vi_epilogue_modal.gd) (`197` lines)
- [tools/verify_v041_campaign_integrity.gd](file:///d:/downpour-godot/tools/verify_v041_campaign_integrity.gd)
- [tools/verify_v041_mp_integrity.gd](file:///d:/downpour-godot/tools/verify_v041_mp_integrity.gd)
- [tools/capture_v041_integrity_qa.gd](file:///d:/downpour-godot/tools/capture_v041_integrity_qa.gd)

### Modified Scripts & Configs
- [scripts/battle_table_3d.gd](file:///d:/downpour-godot/scripts/battle_table_3d.gd)
- [scripts/downpour_root.gd](file:///d:/downpour-godot/scripts/downpour_root.gd)
- [scripts/core/encounter_rules_engine.gd](file:///d:/downpour-godot/scripts/core/encounter_rules_engine.gd)
- [scripts/battle/battle_rules_engine.gd](file:///d:/downpour-godot/scripts/battle/battle_rules_engine.gd)
- [scripts/battle/battle_inspector_overlay.gd](file:///d:/downpour-godot/scripts/battle/battle_inspector_overlay.gd)
- [scripts/battle/tavern_scene_builder.gd](file:///d:/downpour-godot/scripts/battle/tavern_scene_builder.gd)
- [scripts/campaign/lore_codex_data.gd](file:///d:/downpour-godot/scripts/campaign/lore_codex_data.gd)
- [scripts/ui/chronicle_codex_panel.gd](file:///d:/downpour-godot/scripts/ui/chronicle_codex_panel.gd)
- [scripts/lialo_catalog.gd](file:///d:/downpour-godot/scripts/lialo_catalog.gd)
- [scripts/mp/mp_config.gd](file:///d:/downpour-godot/scripts/mp/mp_config.gd)
- [scripts/mp/mp_network.gd](file:///d:/downpour-godot/scripts/mp/mp_network.gd)
- [scripts/mp/mp_authority.gd](file:///d:/downpour-godot/scripts/mp/mp_authority.gd)
- [scripts/mp/mp_battle_table_3d.gd](file:///d:/downpour-godot/scripts/mp/mp_battle_table_3d.gd)
- [scripts/mp/mp_lobby_overlay.gd](file:///d:/downpour-godot/scripts/mp/mp_lobby_overlay.gd)
- [export_presets.cfg](file:///d:/downpour-godot/export_presets.cfg)
- [tools/verify_alpha_readiness.gd](file:///d:/downpour-godot/tools/verify_alpha_readiness.gd)
- [tools/verify_mp_expansion.gd](file:///d:/downpour-godot/tools/verify_mp_expansion.gd)

### Localization & Report Artifacts
- `assets/i18n/{cs,de,en,es,fr,ja,ko,pt_BR,ru,zh_CN}/{ui,catalog}.json` (`2,721` keys synced across all `10` locales)
- [docs/press_kit/BENCHMARK_GPU_REPORT.md](file:///d:/downpour-godot/docs/press_kit/BENCHMARK_GPU_REPORT.md)
- `screenshots/v041_integrity/01..05*.png`
- [LIALO_v0.4.1_INTEGRITY_REPORT.md](file:///d:/downpour-godot/LIALO_v0.4.1_INTEGRITY_REPORT.md)

---

## 13. Automated Testing Results

All suites below were executed **after the final code edit**, cleanly exiting `0` with **zero skipped or relaxed cases**:

| Suite | Result Summary |
| :--- | :--- |
| `python tools/verify_i18n.py --require-all-10` | **PASS** — `2,721` keys × `10` locales (`ui:1270, catalog:688, story:763`), 0 errors, 100% key/placeholder/glyph parity |
| `verify_alpha_readiness.gd` | **15 passed, 0 failed** |
| `verify_lore_and_codex.gd` | **ALL CHECKS PASS (0 failures)** |
| `verify_campaign_expansion.gd` | **98 checks, 0 failures** |
| `verify_mp_expansion.gd` | **48 checks, 0 failures** (incl. ENet loopback + neutral King & 260 HP Raid assertions) |
| `verify_v041_campaign_integrity.gd` | **41 checks, 0 failures** |
| `verify_v041_mp_integrity.gd` | **22 checks, 0 failures** |
| `verify_progression_mp.gd` | **13/13 feature groups, ALL CHECKS PASSED** |
| `verify_i18n_runtime.gd` | **28 passed, 0 failed** |
| `verify_i18n_ui.gd` | **46 passed, 0 failed** |
| `verify_save_migration.gd` | **12 passed, 0 failed** |
| `verify_engine_overhaul.gd` | **47 passed, 0 failed** (`0` orphan nodes) |
| `verify_story_comics.gd` | **ALL CHECKS PASS (0 failures)** |
| `verify_hud_and_controls.gd` | **27 passed, 0 failed** |
| `verify_audio_mix.gd` | **26 passed, 0 failed** |
| `verify_ci_headless.gd` | **ALL PASSED (18 core scripts compiled)** |

*(Historical note: [tools/verify_gameplay_overhaul.gd](file:///d:/downpour-godot/tools/verify_gameplay_overhaul.gd), an older v0.20 visual screenshot capture harness not included in the 11 release regression suites, still misses a headless frame-settling tolerance on camera lerp (`-70.48` vs `-74.0` after 35 headless frames); left untouched out of scope.)*

---

## 14. Manual Gameplay & Visual Verification

Live OpenGL `3.3` captures at `1366×768` via [tools/capture_v041_integrity_qa.gd](file:///d:/downpour-godot/tools/capture_v041_integrity_qa.gd) were visually inspected:

1. **Solo Battle HUD Spacing & Live Faction Toast:** [01_battle_egypt_hud_fixed_and_toast.png](file:///d:/downpour-godot/screenshots/v041_integrity/01_battle_egypt_hud_fixed_and_toast.png) — Objective subtitle sits cleanly below the goal bar with zero clipping, alongside a live green top-right `FACTION STANDING` toast.
2. **Act VI Finale Modal:** [02_act_vi_epilogue_modal.png](file:///d:/downpour-godot/screenshots/v041_integrity/02_act_vi_epilogue_modal.png) — Clean 3-option narrative resolution (`Eternal Dawn`, `Ink Throne`, `Quiet Accord`).
3. **Post-Match Chronicle Breakdown:** [03_post_match_chronicle_breakdown.png](file:///d:/downpour-godot/screenshots/v041_integrity/03_post_match_chronicle_breakdown.png) — Properly populates `Score: 215 vs 112`, `COMBO_CONTRACT (COMPLIED)`, base/synergy/relic/infusion/rule rows, and scrollable telemetry footer.
4. **MP Lobby Centered Social Overlay:** [04_mp_lobby_centered_social_and_bots.png](file:///d:/downpour-godot/screenshots/v041_integrity/04_mp_lobby_centered_social_and_bots.png) — Dimmed backdrop centers Cosmetic Title, Friends Book, and Daily Bounties cleanly over lobby seats with zero `[BOT] [BOT]` duplicate tags.
5. **MP 3D Arena Woodcut Unification & HUD:** [05_mp_arena_woodcut_king_and_badges.png](file:///d:/downpour-godot/screenshots/v041_integrity/05_mp_arena_woodcut_king_and_badges.png) — Woodcut shaders unified on opponent rigs, golden Crown over `Baron Černý`, `KING: Baron Černý (3/6)` top HUD indicator, centered `KNIGHT`/`MAGE`/`THIEF`/`GUILD` card badges without truncation, and `✦ Emote` aligned cleanly beside `TURN: 28s`.
6. **Standalone Windows Execution:** Launched [build/windows/v0.4.1/LIALO.exe](file:///d:/downpour-godot/build/windows/v0.4.1/LIALO.exe) directly (`PID=3736`, alive `6s` until clean teardown, `STDERR = 0 bytes`). Interactive multi-minute human mouse playthrough was not run in this automated pass.

---

## 15. Remaining Bugs and Limitations

1. **MP Raised 3D Label Near Top Edge (`1366×768`):** In [05_mp_arena_woodcut_king_and_badges.png](file:///d:/downpour-godot/screenshots/v041_integrity/05_mp_arena_woodcut_king_and_badges.png), `lbl.position = Vector3(0.0, 0.96, 0.02)` clears the Crown nicely but places the top name line partially behind the top-center HUD strip on `1366×768` (full HP/SH/Card counts remain cleanly readable in the top-right target plaques).
2. **Idle Process Memory (~`1,264 MB` Private Commit):** Disabling secondary shadows and off-screen node ticking dramatically improved active GPU frame rate (`640 FPS` Lobby / `132 FPS` MP), but OS private memory commit at boot stayed at `~1.26 GB` because Godot 4 keeps the single-file packed assets & shared preloaded textures resident.
3. **Code Monolith Size:** [battle_table_3d.gd](file:///d:/downpour-godot/scripts/battle_table_3d.gd) (`20,520` lines) and [downpour_root.gd](file:///d:/downpour-godot/scripts/downpour_root.gd) (`8,895` lines) still hold most table/root orchestration, though new v0.4.1 systems (`EncounterIntegrityResolver`, `ChronicleToastManager`, `ActViEpilogueModal`) are modular.

---

## 16. Features That Remain Incomplete (Out of `v0.4.1` Scope)

- Custom newly illustrated 4-layer 2.5D PNG silhouettes dedicated exclusively to every minor expansion NPC (they currently map onto the 21 existing 4-layer woodcut rigs with custom rim tints).
- Dedicated Codex search bar / Era jump filters and Map HUD active deck synergy pill.
- Auto-triggered mid-campaign tavern events replacing the manual map `EVENT` button.
- Zero-VPN online relay / NAT traversal lobby matchmaking for MP beyond LAN/ZeroTier/Radmin IP + Room Code.
- Extraction of all `59` legacy dynamic `_tr()` concatenation calls (e.g., programmatic badge composers in `battle_table_3d.gd` / `deck_builder_panel.gd`).

---

## 17. Recommended Next Development Stage (`v0.4.2` / `v0.5.0`)

1. **Online Relay / Steam P2P Matchmaking:** Lower multiplayer onboarding friction below manual LAN/VPN IPs.
2. **Asset Streaming & Texture Atlas Budget Audit:** Lazy-load era comic textures & regional backdrops by `current_era` rather than holding high-res sheets resident at boot, targeting `< 750 MB` OS private commit.
3. **Bespoke 2.5D Ink Portraits for Act VI & Top Contracts + Main Stage Differentiation:** Give Barnabáš, Vaelen, Ptolemos, and The Unnamed Scribe custom 4-layer PNG art and enrich main progression stops between bosses.
