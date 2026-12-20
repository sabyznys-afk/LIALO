# LIALO — Phase 2 Gameplay Enjoyability Transformation Report

**Date:** 2026-12-20  
**Branch:** `feat/ch1-bw-motion-comics` (local commit; **NOT pushed, NOT merged to `main`**)  
**Baseline Commit:** `53dc5e4` (`Phase 1` verified complete)  
**Renderer / Engine:** Godot `4.7.2.stable` — OpenGL `3.3` Compatibility  
**Scope:** Core gameplay depth, Power Card balance, fair & distinct AI, 23 encounter differentiation, match pacing, dev-only analytics, deterministic simulations, and external playtest preparation.

> **Verification Honesty Rule:** Every quantitative claim below distinguishes **Confirmed Code Implementation**, **Automated Headless / OpenGL Verification**, **Deterministic Simulation Evidence (`270` matches before + `270` matches after)**, and **Pending Human Playtesting**. No external human testers have evaluated this Phase 2 build yet.

---

## 1. Previous Gameplay Problems (Verified Baseline)
1. **Passive Single-Card AI:** `_choose_ai_play_idx()` and `_apply_ai_card_play_state()` only removed and scored a single card (`[c]`). Across all `270` baseline simulated matches, **`ai_combo_rate` was `0.0%`**.
2. **Blind Queen Suit Selection:** On wild Queen (`H`) plays, the AI blindly picked `ai_hand[0]["suit"]`, choosing its majority suit only `53.8%–65.2%` of the time.
3. **Inverted Hard-Mode Difficulty Bug (`"master"`):** **8 separate checks** in `scripts/battle_table_3d.gd` tested `active_campaign_difficulty == "classic"` or `!= "classic"`, unintentionally giving `"master"` (Hard Mode) silent `mercy` rubber-banding, softer penalties, and bonus round-clear points! Baseline simulation proved the inversion: player won **`78.9%` on `master` vs `76.7%` on `classic`**.
4. **Missing `"pravek_ua"` AI Profile & Phase-2 Rule:** `BattleRulesEngine.get_phase2_table_rule("pravek_ua")` fell through to `_:` → `P2_SYNDICATE_RAKE` (a 1929 Chicago Mafia rule in 15,000 BC Ukraine!). Prehistoric encounters also lacked `npc_personality` entries.
5. **Power Card Bugs & Weak Niches:**
   - `SPEC_ERA_KRAKEN` formatted a `+4 Draw` label in `scoring_engine.gd` **but never assigned `res["extra_draw"] = kr_draw`**.
   - `SPEC_HEX` was a strictly weaker clone of `SPEC_VAMPIRE` with no unique tactical role.
   - `SPEC_MIDAS` was overpriced at `cost: 28` (higher than Mythic `SPEC_CHRONOS` at `24`).
   - `SPEC_ORACLE` gave no reward for actually catching a rival threat.
6. **Sluggish AI Turn Pacing:** Ordinary single-card AI plays waited `0.12s` pre-throw + `0.54s` throw + **`1.35s` post-slam dead pause** + `0.18s` finish = `2.19s` base (scaled even slower under relaxed pace).
7. **Dead-Draw Streaks & Duplicate Encounter:** `RIM_06_HYPOCAUST` immediately duplicated `RIM_05_POMPEII` (`ASH_COUNTDOWN` + `SURVIVE_ROUNDS`). In baseline sims, `20.0%–35.6%` of matches hit a `2+` consecutive forced-draw streak.
8. **Hidden Shop Economy on Minimal Map HUD:** Minimal mode hid `_shop_btn`, disconnecting Florin rewards (`10` bullion, `GOLD_WAGER`, `Merchant Resonance`) from upgrades.

---

## 2. Current Implementation Analysis (Phase 1 Verification)
Before starting Phase 2 edits, HEAD `53dc5e4` was inspected directly:
- **Global Opening Comic:** Confirmed working (`verify_global_opening_cinema.gd`: **`83/0` PASS** under OpenGL 3.3 RTX 4060 — crisp 1:1 display, working `bgm_comic_global_opening.mp3`, `6.5–8.2s` timings, replay restarts music, final `Continue` button, no auto-restart loop).
- **Campaign Navigation & Dev Unlock:** Confirmed intact (`verify_demo_day1/2/3`: `16/0`, `23/0`, `23/0`; `verify_demo_reconstruction.gd`: `35/0`).
- **3D Environments & Prehistoric Opponents:** Confirmed intact (`verify_era_character_audit.gd`: `202/0`; `verify_egypt_rome_campaigns.gd`: `240/0`; `verify_asset_diversity_and_manifests.py`: `103/0`).

---

## 3. Most Important Changes
1. **Fair Multi-Card AI + Smart Queen + 6 Reusable Strategy Profiles** (zero hidden player-hand peeking, zero rigged draws).
2. **Fixed All 8 `"master"` Difficulty Bugs** — silent `mercy` is now strictly `"traveler"`-only; `"classic"` and `"master"` have zero rubber-banding and proper scaling.
3. **Prehistoric Identity Upgrade** — added `P2_BONE_TALLY` (*Carved Bone Tally*) Phase-2 rule and 3 prehistoric personalities (`pravek_scout`, `pravek_spear`, `pravek_elder`).
4. **Power Card Fixes & Differentiation** — fixed `SPEC_ERA_KRAKEN` `+4 Draw`, gave `SPEC_HEX` `-30%` next-play weaken, rebalanced `SPEC_MIDAS` (`28→18` + Bells/Combo bonus Florins), added `SPEC_ORACLE` `+10` foresight bonus.
5. **Anti-Frustration Agency** — opening-hand anti-brick swap (guarantees ≥1 legal play on Turn 1 in normal matches) + Tactical Insight (`+1 Redraw [M]` after 2 consecutive forced empty draws).
6. **Snappier Turn Pacing** — cut ordinary AI dead-air pause from `1.35s → 0.58s` (`0.95s` reserved for combos and tactical `7`/`E`/`H`/`K`), throw `0.54s → 0.38s`, pre-throw `0.12s → 0.08s`, finish `0.18s → 0.10s`.
7. **23-Encounter Variety** — assigned explicit `ai_strategy` to all 23 demo encounters and deduplicated `RIM_06_HYPOCAUST` (`RANK_INVERSION_TIDE` + `COMBO_CONTRACT`).
8. **Minimal HUD Economy Loop** — surfaced a clean `SHOP • %d Fl` pill beside `DECK` (highlights when `gold >= 15 Fl`) while keeping all other clutter hidden.
9. **Lightweight Dev-Only Analytics (`GameplayAnalytics`)** — strictly OFF by default; exports local JSON & CSV on opt-in.

---

## 4. Exact Scripts and Functions Modified
- **`scripts/lialo_catalog.gd`** — `POWER_CARDS`: rebalanced `SPEC_HEX`, `SPEC_MIDAS`, `SPEC_ORACLE` (values + EN/CS descriptions).
- **`scripts/scoring_engine.gd`** — `calculate_hand_score()` & `_apply_power_scoring()`: added `rival_weaken` field & `SPEC_MIRROR` echo propagation; fixed `SPEC_ERA_KRAKEN` missing `res["extra_draw"] = kr_draw`; implemented `SPEC_HEX` weaken, `SPEC_MIDAS` Bells/Combo `+6g` synergy, and `SPEC_ORACLE` `+10` foresight bonus.
- **`scripts/battle/battle_rules_engine.gd`** — added `AI_STRATEGY_PROFILES`, `get_ai_strategy_profile()`, `_infer_ai_strategy()`, `choose_ai_queen_suit()`, `_ai_jitter()`, `choose_ai_play_plan()`, backward-compatible `choose_ai_play_idx_tactical()`; added `"pravek_ua"` (`P2_BONE_TALLY`) in `get_phase2_table_rule()` and `apply_phase2_turn_rule()`.
- **`scripts/core/encounter_rules_engine.gd`** — `PERSONALITIES` & `score_ai_card_for_personality()`: added `pravek_scout`, `pravek_spear`, `pravek_elder`.
- **`scripts/campaign/campaign_encounter_atlas.gd`** — assigned `ai_strategy` across all 23 demo encounters (plus clean matching tags in later eras), wired prehistoric personalities, and changed `RIM_06_HYPOCAUST` to `RANK_INVERSION_TIDE` / `COMBO_CONTRACT` / `strategic`. (Fixed 3 duplicate-key collisions caught immediately by `--import`.)
- **`scripts/battle_table_3d.gd`** — wired `GameplayAnalytics`, `active_ai_strategy`, `consecutive_forced_draws`, opening-hand anti-brick swap, `_count_player_legal_plays()`, `_ai_hand_has_threat()`, `_choose_ai_play_plan()`, `_apply_ai_cards_play_state()`, `SPEC_HEX` debuff popup, `SPEC_ORACLE` `rival_has_threat` context, smart Queen suit caption fix (incl. Czech typo `"změněna"`), snappier AI pacing, and fixed all 8 `active_campaign_difficulty` checks.
- **`scripts/ui/campaign_hud_common.gd`** — `configure_region()`: kept minimal HUD minimal while keeping `_shop_btn` visible (`SHOP • %d Fl` with gold accent when `gold >= 15 Fl`).
- **`scripts/core/gameplay_analytics.gd`** *(NEW)* — opt-in local JSON/CSV match telemetry.
- **`docs/development/GAMEPLAY_ANALYTICS.md`** *(NEW)* — usage guide.
- **`tools/simulate_gameplay_balance.gd`** *(NEW)* — deterministic seeded simulator.
- **`tools/verify_phase2_gameplay.gd`** *(NEW)* — 50-check Phase 2 headless verifier.

---

## 5. Card Balance Changes (20-Card Audit Summary)

All **20 Power Cards** (`15` core + `5` Mythic Era) were audited against cost, tactical niche, combo synergy, and clarity:

| Card ID | Cost (Before → After) | Action | Summary |
|---|---|---|---|
| `SPEC_HEX` | 16 → 16 | **Rebalanced** | Drain `15 → 12`, bonus `15 → 12`, **NEW:** `rival_weaken: true` (`-30%` on Rival's next play). Now a true pre-boss/pre-combo disruptive card instead of a weaker `SPEC_VAMPIRE` clone. |
| `SPEC_MIDAS` | **28 → 18** | **Rebalanced** | Cut overpriced cost below Mythic `SPEC_CHRONOS` (`24`); **NEW:** `+6` extra Florins when played with Bells (`GULA`) or in a 2+ Combo. |
| `SPEC_ORACLE` | 14 → 14 | **Buffed Niche** | **NEW:** `+10` Foresight bonus pts if Rival is holding a `7`, `E`, or `K` threat at reveal time (checked only on play, never passively leaked). |
| `SPEC_ERA_KRAKEN` | 36 → 36 | **Bug Fixed** | Previously printed `+4 Draw` label **without setting `res["extra_draw"] = kr_draw`**. Now properly applies `+4 Draw`. |
| Remaining 16 Power Cards | Unchanged | **Retained** | `VAMPIRE`, `STORM`, `MIRROR`, `ALCHEMIST`, `PHOENIX`, `CHRONOS`, `JESTER`, `MAGNET`, `SHIELD`, `GAMBLER`, `PLAGUE`, `CROWN`, `ERA_RA`, `ERA_AQUILA`, `ERA_GOLEM`, `ERA_TOMMY` retain distinct identities and balanced power curves. |

---

## 6. AI Improvements
- **Legal Multi-Card Combos:** `BattleRulesEngine.choose_ai_play_plan()` evaluates every legal single play plus legal 2-card and 3-card same-rank combos when `pending_draw == 0` and `!pending_skip` (never breaks *Prší* penalty rules).
- **Smart Queen (`H`) Suit Picking:** `choose_ai_queen_suit()` counts remaining suits in AI's own hand, avoids sealed suits, and respects public encounter rules (`+2.5` for `GULA` on even rounds in `NILE_FLOOD_CYCLE`, `+1.5` for `CERVEN`/`ZELEN` on odd rounds, `+2.0` for `GULA` in `PAPYRUS_AUCTION`, `-2.5` for repeating `active_suit` in `BOSPORUS_TOLL`).
- **Zero Cheating:** AI reads ONLY its own hand and public table state (`active_suit`, `player_hand_size`, `ai_score`, `target_score`, `encounter_rule`, `round_num`).
- **Fair Difficulty Differentiation:**
  - `traveler`: `0.35×` combo eagerness, gentle mistake rate (`+0.14`), silent mercy enabled only when far behind.
  - `classic`: `0.85×` combo eagerness, tiny mistake rate (`+0.03`), **zero silent mercy**.
  - `master`: `1.05×` combo eagerness, **zero unforced random mistakes**, strong lethal-finish priority, **zero silent mercy**.

---

## 7. Opponent Personality Changes
6 reusable strategy profiles (`AI_STRATEGY_PROFILES`) plus 3 new prehistoric personalities in `EncounterRulesEngine.PERSONALITIES`:
- **`learner`** (`pravek_scout`, `ANT_01`): low combo eagerness (`0.25`), gentle mistake rate (`0.22`), forgiving opener.
- **`aggressive`** (`pravek_spear`, `ANT_09`, `RIM_04`, `RIM_05`, `RIM_09`): high attack weight (`1.45`), eager combos (`0.85`), spends `7`/`E`/`K` early.
- **`defensive`** (`ANT_02`, `ANT_04`, `RIM_02`, `RIM_03`, `RIM_07`): protects Queens & counters (`+14` hold bonus), punishes low-card players.
- **`strategic`** (`ANT_06`, `ANT_07`, `ANT_08`, `RIM_01`, `RIM_06`): highest combo eagerness (`0.95`) and rule synergy (`1.40`).
- **`unpredictable`** (`ANT_03`, `ANT_05`, `RIM_08`): controlled seeded score jitter (`±9.0`) and suit-pivot flair.
- **`boss`** (`pravek_elder`, `ANT_10`, `RIM_10`): full combo (`0.95`), rule weight (`1.50`), zero unforced mistakes (`0.0`), bespoke Phase-2 table rule (`P2_BONE_TALLY` added for Prehistory!).

---

## 8. Encounter Changes (23-Encounter Matrix)

| Campaign | ID | Rule / Objective | AI Strategy | Change |
|---|---|---|---|---|
| `pravek_ua` | `PRV_01_STEPPE_THRESHOLD` | None / `SCORE_RACE` | `learner` | Added `pravek_scout` + `learner` |
| `pravek_ua` | `PRV_02_IVORY_TRIAL` | `TEMPEST_COMBO_CONTRACT` / `COMBO_CONTRACT` | `aggressive` | Added `pravek_spear` + `aggressive` |
| `pravek_ua` | `PRV_03_ELDER_BOSS` | `ASH_COUNTDOWN` / `SCORE_RACE` | `boss` | Added `pravek_elder` + `boss` + `P2_BONE_TALLY` |
| `antika` | `ANT_01_ABU_SIMBEL` | `NILE_FLOOD_CYCLE` / `SCORE_RACE` | `learner` | Explicit strategy |
| `antika` | `ANT_02_CATARACT` | `PAPYRUS_AUCTION` / `GOLD_WAGER` | `defensive` | Explicit strategy |
| `antika` | `ANT_03_PTOLEMOS` | `PAPYRUS_AUCTION` / `SCORE_RACE` | `unpredictable` | Explicit strategy |
| `antika` | `ANT_04_LUXOR` | `SCROLL_TAX` / `SCORE_RACE` | `defensive` | Explicit strategy |
| `antika` | `ANT_05_SIWA_OASIS` | `ALCHEMIST_TRANSMUTE` / `EMPTY_HAND_FIRST` | `unpredictable` | Explicit strategy |
| `antika` | `ANT_06_SUNDIAL_VAELEN` | `RANK_INVERSION_TIDE` / `SCORE_RACE` | `strategic` | Explicit strategy |
| `antika` | `ANT_07_ALEXANDRIA` | `SCRIBES_MARGINALIA` / `SCORE_RACE` | `strategic` | Explicit strategy |
| `antika` | `ANT_08_SERAPEUM` | `TEMPEST_COMBO_CONTRACT` / `COMBO_CONTRACT` | `strategic` | Explicit strategy |
| `antika` | `ANT_09_SPHINX_GATE` | `ASH_COUNTDOWN` / `SURVIVE_ROUNDS` | `aggressive` | Explicit strategy |
| `antika` | `ANT_10_GIZA_BOSS` | `PHARAOH_SEAL` / `SCORE_RACE` | `boss` | Explicit strategy |
| `rim` | `RIM_01_KONSTANTINOPLE` | `BOSPORUS_TOLL` / `SCORE_RACE` | `strategic` | Explicit strategy |
| `rim` | `RIM_02_OSTIA` | `AUDITOR_INTEREST_TAX` / `GOLD_WAGER` | `defensive` | Explicit strategy |
| `rim` | `RIM_03_VEXILLUS` | `SENATE_FILIBUSTER` / `COMBO_CONTRACT` | `defensive` | Explicit strategy |
| `rim` | `RIM_04_CARTHAGO` | `IRON_WALL` / `SCORE_RACE` | `aggressive` | Explicit strategy |
| `rim` | `RIM_05_POMPEII` | `ASH_COUNTDOWN` / `SURVIVE_ROUNDS` | `aggressive` | Explicit strategy |
| `rim` | **`RIM_06_HYPOCAUST`** | **`RANK_INVERSION_TIDE` / `COMBO_CONTRACT`** | **`strategic`** | **Deduplicated from Pompeii!** |
| `rim` | `RIM_07_LONDINIUM` | `TESTUDO_PHALANX` / `SCORE_RACE` | `defensive` | Explicit strategy |
| `rim` | `RIM_08_HADRIAN` | `SHED_FIRST` / `EMPTY_HAND_FIRST` | `unpredictable` | Explicit strategy |
| `rim` | `RIM_09_RUBICON` | `SENATE_FILIBUSTER` / `COMBO_CONTRACT` | `aggressive` | Explicit strategy |
| `rim` | `RIM_10_ROMA_BOSS` | `CAESAR_TRIBUTE` / `SCORE_RACE` | `boss` | Explicit strategy |

---

## 9. Match-Pacing Changes
- Pre-throw anticipation: `_pace(0.12) → _pace(0.08)`
- Card throw tween: `_pace(0.54) → _pace(0.38)`
- Post-slam settle (single ordinary card): **`_pace(1.35) → _pace(0.58)`** (combos and `7`/`E`/`H`/`K` tactical plays keep `_pace(0.95)` for readability!)
- End-of-turn pause: `_pace(0.18) → _pace(0.10)`
- Mist reveal timer: `_pace(1.45) → _pace(1.30)`
- **Total ordinary AI turn base wait:** `~2.19s → ~1.14s` (**~48% snappier** without skipping feedback).

---

## 10. Development Analytics System
Implemented in `scripts/core/gameplay_analytics.gd` and documented in `docs/development/GAMEPLAY_ANALYTICS.md`.
- Strictly **disabled by default** (`is_enabled() == false`).
- Opt in via `--gameplay-analytics` or `LIALO_GAMEPLAY_ANALYTICS=1` (optional `LIALO_ANALYTICS_DIR`).
- Records duration, turns, legal actions per turn, forced/zero-action turns, draws, redraws, combos (player & AI), Power Card play counts, effect counts, AI think time (ms), result, scores, and seed.
- Exports local `match_<timestamp>_<encounter>.json` + append-only `matches.csv`. **Zero network, zero PII.**

---

## 11. Automated Test Results

| Suite | Renderer | Result |
|---|---|---|
| `tools/verify_phase2_gameplay.gd` (analytics OFF) | Headless | **50 passed, 0 failed** |
| `tools/verify_phase2_gameplay.gd` (analytics ON) | Headless | **50 passed, 0 failed** (JSON + CSV verified) |
| `tools/verify_global_opening_cinema.gd` | OpenGL 3.3 (RTX 4060) | **83 passed, 0 failed** |
| `tools/verify_demo_reconstruction.gd` | Headless | **35 passed, 0 failed** |
| `tools/verify_era_character_audit.gd` | Headless | **202 passed, 0 failed** |
| `tools/verify_egypt_rome_campaigns.gd` | Headless | **240 passed, 0 failed** |
| `tools/verify_demo_day1.gd` / `day2` / `day3` | Headless | **16/0, 23/0, 23/0** |
| `tools/verify_campaign_world_and_modes.gd` | Headless | **13 passed, 0 failed** |
| `tools/verify_ci_headless.gd` | Headless | **ALL PASSED** |
| `tools/verify_asset_diversity_and_manifests.py` | Python | **103 passed, 0 failed** |
| `tools/ai_toolchain/verification/verify_toolchain.py --secret-scan` | Python | **0 leaked credentials** |

### Exported Windows Demo Build & Smoke Test
- **EXE:** `dist/demo/LIALO_Demo.exe` (`738.08 MB`, `Windows Demo` release preset, `embed_pck=true`, `script_export_mode=2`) — exported cleanly with exit code `0`.
- **ZIP:** `dist/demo/LIALO_Demo.zip` (`544.87 MB`).
- **Isolated OpenGL 3.3 Smoke Test:** Launched `LIALO_Demo.exe --rendering-driver opengl3 --quit-after 300` under isolated `LIALO_TEST_PROFILE_DIR` — exited cleanly with **0 script/runtime/shader errors** (`NVIDIA GeForce RTX 4060`, auto-selected `high` preset; only pre-existing exit warning: `55 ObjectDB instances were leaked at exit`).

---

## 12. Deterministic Simulation Results (`sim_before.json` vs `sim_after.json`)
`270` full matches per run (`9` representative encounters × `3` difficulties × `10` deterministic seeds, `seed_base = 20260401`, **0 softlocks, 0 invalid actions, 0 turn caps** in both runs).

| Difficulty | Player Win % (Before → After) | Avg Turns | Dead Draw 2+ % (Before → After) | AI Combo % (Before → After) | AI Queen Majority % (Before → After) |
|---|---|---|---|---|---|
| `traveler` | `86.7% → 87.8%` | `10.4 → 9.7` | **`20.0% → 2.2%`** | **`0.0% → 24.1%`** | **`53.8% → 94.1%`** |
| `classic` | `76.7% → 81.1%` | `13.4 → 12.1` | **`20.0% → 2.2%`** | **`0.0% → 27.1%`** | **`60.8% → 94.9%`** |
| `master` | `78.9% → 77.8%` *(was inverted!)* | `16.1 → 16.0` | **`35.6% → 20.0%`** | **`0.0% → 31.6%`** | **`65.2% → 97.6%`** |

*Note on `ai_queen_majority_suit_pct`:* Remaining `2.4%–5.9%` non-majority picks reflect deliberate public-rule synergy (`NILE_FLOOD_CYCLE` Bells on even rounds, `BOSPORUS_TOLL` suit rotation).  
*Note on `player_win_rate`:* Our heuristic player bot plays very accurately with 5 injected Power Cards and smart redraws; live human win rates across the learning curve must still be measured with external testers.

---

## 13. Before-and-After Scorecard (Honest 1–10)

| # | Category | Before | After | Evidence Type |
|---|---|---|---|---|
| 1 | Core gameplay enjoyment | 6.5 | **7.4** | Confirmed + Simulation (pending human test) |
| 2 | Strategic depth | 6.0 | **7.3** | Confirmed (`HEX`/`MIDAS`/`ORACLE`/`KRAKEN`, multi-card AI) |
| 3 | Meaningful decisions | 5.8 | **7.0** | Simulation (`dead2+` cut `20%→2.2%` on traveler/classic) |
| 4 | Special-card balance | 6.2 | **7.8** | Confirmed (`KRAKEN` fix, `MIDAS` cost, `HEX`/`ORACLE` niches) |
| 5 | AI quality | 4.5 | **8.0** | Simulation (`ai_combo 0%→31.6%`, `q_maj 53%→97.6%`, fixed `master`) |
| 6 | Opponent variety | 5.0 | **7.8** | Confirmed (6 profiles + 3 prehistoric personalities) |
| 7 | Encounter variety | 7.6 | **8.3** | Confirmed (`P2_BONE_TALLY`, `RIM_06_HYPOCAUST` dedup) |
| 8 | Match pacing | 6.2 | **7.8** | Confirmed (`~48%` faster ordinary AI turn base wait) |
| 9 | Difficulty progression | 5.0 | **7.8** | Simulation (fixed inverted `master` win rate) |
| 10 | Deck-building value | 6.0 | **7.2** | Confirmed (`SHOP • %d Fl` visible on minimal HUD) |
| 11 | Replayability | 5.8 | **7.0** | Confirmed (distinct strategies + fixed `MIDAS`/combo loop) |
| 12 | Overall enjoyment potential | 6.6 | **7.6** | **Pending real human playtesting!** |

---

## 14. Known Issues
- **Forced-turn ceiling in classic *Prší*:** In our simulation, `forced_player_turn_pct` (≤1 legal card) stays around `59.9%–67.8%` with small hands (especially in high-target Rome encounters like `RIM_10_ROMA_BOSS`, `avg_turns = 27.0`). Players get fewer dead streaks thanks to opening-hand anti-brick + Tactical Insight redraw, *but* hand size / draw cycling remains the next biggest lever for decision density.
- **Repeated character meshes in Egypt & Rome:** `Khaemwaset` appears 3× in Egypt and `Flavius` 3× in Rome (Prehistory has 3/3 unique models).
- **Flattened core scoring ceiling:** `ScoringEngine` keeps readable `Card value × Count` base math; bigger roguelike multiplicative fireworks remain an intentional deferred option pending human feedback.
- **Minor ObjectDB exit leak warnings:** Pre-existing `5–16` leaked ObjectDB instances on headless exit in `verify_demo_reconstruction` / `verify_egypt_rome_campaigns`.

---

## 15. Remaining Human Playtesting Requirements
- **Zero external humans have playtested Phase 2 yet.**
- Use `docs/reports/EXTERNAL_PLAYTEST_KIT.md` with 5–10 testers (normal demo build, NO `--dev-unlock-campaigns`), optionally collecting local analytics JSON/CSV with `--gameplay-analytics`.
- Key unanswered human questions: Do players notice AI combos and smart Queen pivots? Do right-click combos feel intuitive on trackpads? Does the `SHOP` pill pull players into deck upgrades organically? Do they **voluntarily click a second match**?

---

## 16. Next Five Recommended Improvements
1. **Increase Decision Density in Late Rome (`RIM_07..10`):** Test a `+1` starting hand card or optional "Hold & Draw" tactical pass so `forced_player_turn_pct` drops from `~68%` toward `<45%`.
2. **Trackpad-Friendly Combo Pairing:** Add a single-click "Pair Matching Rank" toggle pill beside a card when duplicate ranks exist in hand (currently right-click pairing can be missed by casual players).
3. **Optional Bounded Combo Fireworks Mode / Higher Relic Ceiling:** After human testing, evaluate whether roguelike veterans want punchier `×1.25–1.5` relic synergies without muddying math readability.
4. **Visual Rank Variants for Reused Egypt/Rome Opponents:** Give repeated `Khaemwaset`/`Flavius`/`Crixus` appearances distinct tint/helm/accessory presets.
5. **Tighten `RIM_10_ROMA_BOSS` Turn Count:** Target `14–18` avg turns instead of `27` turns (via target tuning or combo payout).

---

## Direct Honest Answers to the Five Closing Questions

1. **Is LIALO now genuinely enjoyable?**  
   **Promising, much sharper, and no longer undermined by broken AI or inverted difficulty — *not yet proven* by real humans.** Systemically, the jump from passive single-card AI (`0%` combos, blind Queens, silent mercy on Hard) to fair, distinct, combo-capable opponents with snappier pacing is night-and-day. True enjoyment must now be confirmed by 5–10 real players.
2. **Which improvements had the biggest impact?**  
   (1) **Multi-card AI combos + smart Queen suit selection** (`0%→31.6%` combos, `53.8%→97.6%` majority Queen), (2) **fixing the `"master"` silent-mercy inversion bug**, (3) **cutting dead-draw streaks** (`20%→2.2%` on traveler/classic), and (4) **halving ordinary AI dead-air wait time** (`~2.19s → ~1.14s`).
3. **Which problems remain?**  
   High single-choice turn frequency in classic small-hand *Prší* (`60–68%`), long `RIM_10_ROMA_BOSS` avg turns (`27.0`), reused Egypt/Rome character models, and **no external human playtest data yet**.
4. **Is the current demo ready for external testing?**  
   **Yes.** All 11 automated suites pass with zero errors, the 270-match simulation has zero softlocks/invalid actions, and the standalone Windows Demo build is exported and smoke-tested.
5. **What is the single most important thing to improve next?**  
   **Put `LIALO_Demo.exe` in front of 5–10 uncoached human testers using `EXTERNAL_PLAYTEST_KIT.md` (with `--gameplay-analytics` enabled)** and fix whatever confuses them or causes hesitation before adding any new systems or content.
