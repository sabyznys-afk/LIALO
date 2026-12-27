# LIALO — Core Gameplay Audit (`Phase A` / `Gate A`)

**Candidate Branch & SHA:** `origin/feat/ch1-bw-motion-comics` @ `8f4978425c3fcd3265845670bf8eec735da02fd5` (`2026-12-26 14:07:29 +0100`, `feat(phase5): Wave 4 - modular helpers (P5-32), 16/16 QA Gate & Phase 5 cleanup report`)  
**Audit Branch & Worktree:** `audit/core-gameplay-phase-a` (`D:\downpour-godot-wt-core-gameplay`)  
**Audit Date:** 2026-12-27  
**Engine / Viewport:** Godot `4.7.2.stable.official.ed1daf0bf`, `GL Compatibility` (`OpenGL 3.3`), `1600×900` base viewport (`canvas_items`, `aspect="keep"`), `NVIDIA GeForce RTX 4060`, `i5-12400F`, `31.79 GB RAM`  
**Isolated Test Profile:** `LIALO_TEST_PROFILE_DIR` set for every Godot run (normal `%APPDATA%` saves untouched)

> **Scope Rule:** Zero gameplay code, scenes, shaders, configs, or assets were modified in Phase A. All findings below reflect the exact checked-out `8f49784` tree.

---

## 1. Companion Phase A Artifacts

- [`CARD_AND_BUILD_BALANCE_MATRIX.csv`](CARD_AND_BUILD_BALANCE_MATRIX.csv) (`77` rows: 20 Power Cards, 13 Main Relics, 10 Table Relics, 7 Alchemy Items, 5 Sword Skins, 4 Deck Build Presets, 3 Beginner Presets, 4 Card Classes, 5 Infusions, 6 AI Strategies)
- [`ENCOUNTER_QUALITY_MATRIX.csv`](ENCOUNTER_QUALITY_MATRIX.csv) (`55` rows: complete `CampaignEncounterAtlas.DEMO_ENCOUNTERS_BY_ERA` audit with rule registry, AI strategy, personality, asset type, duplicates, and flags)
- [`PLAYER_FRICTION_LOG.md`](PLAYER_FRICTION_LOG.md) (prioritized `P0`/`P1`/`P2` friction register + Human Playtest Route)
- [`reports/phase_a_gameplay_audit/`](reports/phase_a_gameplay_audit/) (`sim_gameplay_balance_baseline.json`, `sim_gameplay_balance_baseline.log`, `sim_balance_telemetry_baseline.log`, `headless_verifiers_baseline.log`)

---

## 2. Duel State Machine & Turn Sequence (`scripts/battle_table_3d.gd`, `23,695` lines)

```text
start_3d_battle()
  └─ TurnStage.ITEM_REVIEW  (non-tutorial opening: inspect table relics / place Sword or Gold wager)
       └─ [switch view to CARDS / commit] ──► TurnStage.CARD_PLAY
            ├─ _can_play(card)            : legal move check (sealed suit → pending 7/Phoenix → pending E/Chronos → Hollow Mask → H/Wild → PWR-on-PWR → suit/rank match)
            ├─ _toggle_stage_card(idx)    : stage/unstage up to 4 cards (trackpad "Pair ×N" pill or RMB)
            ├─ _is_staged_slam_valid()    : ONLY allows multi-card stacking of 8, E (max 3), PWR, or Wilds!
            ├─ _launch_staged_stack()     : opens Suit Picker if H / SPEC_ORACLE / echoed Mirror, else plays
            ├─ _redraw_staged_cards()     : redraws staged (or auto-picked unplayable normal) cards via [M]
            └─ _player_draw_from_3d_deck(): draws pending penalty or 1; 2+ forced empty draws grant +1 Redraw [M]
                 └─ TurnStage.RESOLVING
                      ├─ ScoringEngine.calculate_hand_score() + Class Resonance + Infusions + Power FX + Boss Mods
                      ├─ _check_win_or_redeal() → IntegrityResolver.resolve_match_outcome()
                      └─ _start_ai_3d_turn() → _choose_ai_play_plan() → _apply_ai_cards_play_state() → _finish_ai_3d_turn() → TurnStage.CARD_PLAY
```

**State-Machine Findings (Source Audit):**
- **Dead branch in `_check_win_or_redeal()` (`battle_table_3d.gd:22382`):** Checks `if _is_interactive_lesson():` inside `if bool(out_res.get("won", false)):`, yet `EncounterIntegrityResolver.resolve_match_outcome()` (`encounter_integrity_resolver.gd:58`) unconditionally returns `won = false` when `tutorial_mode == true`.
- **Two separate objective evaluators:** `EncounterIntegrityResolver.resolve_match_outcome()` is the live runtime path (default `target_rounds = 4`, `target_combos = 2`); `EncounterRulesEngine.evaluate_objective_status()` (`encounter_rules_engine.gd:690`) has **zero callers** in `battle_table_3d.gd` and uses different defaults (`target_rounds = 6`, `target_combos = 3`).
- **Dual-purpose staging without pre-commit type preview:** Outside tutorial, `_toggle_stage_card()` lets players stage any up to 4 cards (for either `8`/`E`/`PWR` slam or `[M]` Redraw), creating ambiguity when attempting non-`8`/`E` pairs.
- **Unseeded RNG in Phase 2 `objavy` rule:** `BattleRulesEngine.apply_phase2_turn_rule()` (`battle_rules_engine.gd:483`) uses global `randi()` instead of seeded RNG, breaking deterministic replay for Age of Piracy Phase 2 bosses.

---

## 3. Core *Prší* Rules & Scoring Audit (`scripts/scoring_engine.gd`, `scripts/battle/battle_rules_engine.gd`)

- **Base Formula (Simplified Linear):**
  - `BASE_CARD_CHIPS`: `7:7, 8:8, 9:9, 10:10, D:12, H:16, K:18, E:20`.
  - When all played cards share the same value, `base_subtotal = lead_val * cnt` (otherwise sum of values).
  - **Note on Slam Labels vs Math:** `get_slam_name()` displays `Double Combo (×2)`, `Triple Combo (×3)`, `Quad Combo (×4)`, while `SLAM_BASE_CHIPS` = `0` and legacy *Prší* constants (`PRSI_7_CHIPS`, `PRSI_7_MULT`, `PRSI_ACE_CHIPS`, `SEVEN_GRIMOIRE_STEP`, `MERCHANT_LEDGER_CHIP_STEP`) are all zeroed (`0` / `0.0` / `1.0`). Two `10`s display as `10 × 2 = 20` (linear count), **not** `(10+10) × 2 = 40`.
  - Soft cap on `x_mult_product` above `6.0×`: `6.0 + (x_mult_product - 6.0) * 0.35`.
- **Rank Abilities (`ScoringEngine.RANK_ABILITY_INFO`):**
  - `7`: +2 rival draw (stackable, countered by `7` or `SPEC_PHOENIX`)
  - `8`: ∞ chain linker
  - `9`: +1 Mage Charge & +1 Redraw (disabled in tutorial steps < 3)
  - `10`: +5 Florins
  - `D` (Jack): +1 Shield
  - `H` (Queen): Wild suit change
  - `K` (King): 1–3 ♥ HP damage + King Curse (blockable with K)
  - `E` (Ace): 1/4/6 ♥ HP damage (for 1/2/3 Aces; max 3) + Turn Lock (countered by `E` or `SPEC_CHRONOS`)
- **4 Card Classes & Class Resonance (`BattleRulesEngine.evaluate_class_resonance`):**
  - `MAGE` (+5 base, 2/2 charge -> +20, ×2.0, -12 rival), `KNIGHT` (+10, ×1.5, Mist trap), `THIEF` (+10, heist trigger), `MERCHANT` (skips rank ability for +8 pts & +10g).
  - Resonance triggers on **2+ cards of same class** OR **chaining `prev_class`** from prior turn (`MAGE` 2× charge/×1.25, `KNIGHT` +1 Shd/+12, `THIEF` steal 12 + reveal, `MERCHANT` +15g/20% shop off).
- **5 Infusions (`INF_EMBER`, `INF_SWIFT`, `INF_GILDED`, `INF_ECHO`, `INF_WARD`):** All 5 implemented and wired across `ScoringEngine` and `BattleRulesEngine`.

---

## 4. Critical Rule Asymmetry & Preset Defects Found

| Severity | Finding | Exact Location | Evidence |
| :---: | :--- | :--- | :--- |
| **P0** | **Player vs AI Combo-Rule Asymmetry:** Player `_is_staged_slam_valid()` ONLY allows multi-card combos of `8`, `E` (max 3), `PWR`, or Wilds. Yet `BattleRulesEngine.choose_ai_play_plan()` AND `_apply_ai_cards_play_state()` allow AI to execute **2–3 card combos of ANY same rank** (`7`, `9`, `10`, `D`, `H`, `K`), AND `find_combo_partners()` suggests those illegal pairs to the player! | `battle_table_3d.gd:16053,16345,19777,19941` & `battle_rules_engine.gd:225,653` | Source Audit |
| **P0** | **Broken Power Card ID `SPEC_ROYAL`:** Beginner preset `PRESET_GOLD_RELIC` (*Gold & Relic Tempo*) equips `"SPEC_ROYAL"`, which does NOT exist in `POWER_CARDS` (`SPEC_CROWN` / `REL_ROYAL` exist). | `scripts/ui/deck_builder_panel.gd:91` | Source Audit |
| **P1** | **AI Ignores `RANK_INVERSION_TIDE` During Scoring:** `_apply_ai_cards_play_state()` builds `ai_ctx` without `encounter_rule`, `boss_mod`, or `round_num`, so the AI still scores inverted ranks at normal values (`E=20, 7=7`) even though its AI weights prioritize `7/8/9`. | `battle_table_3d.gd:19980` | Source Audit |
| **P1** | **AI Combo Score Overestimation:** `choose_ai_play_plan()` estimates `pts * cnt * (1.0 + 0.35*(cnt-1))`, inflating combo EV above `ScoringEngine`'s linear `lead_val * cnt` base. | `battle_rules_engine.gd:682` | Source Audit |
| **P1** | **Split Rule Registry (`16` Atlas Encounters):** `EncounterRulesEngine.RULES_META` holds `17` rules, while `13` legacy `boss_mod` IDs live only in `ScoringEngine` + `battle_table_3d.gd` (`CROWN_DECREE` also inline at line 19996). `get_rule_meta()` returns `{}` for `16` atlas encounters. | `campaign_encounter_atlas.gd`; `encounter_rules_engine.gd` | Source Audit |

---

## 5. Content Inventory & Runtime Wiring Audit (`8f49784`)

| Category | Source Count | Archived | Wiring Status |
| :--- | ---: | ---: | :--- |
| **Power Cards (`SPEC_*`)** | `20` | `0` | `20/20` wired (`7–14` refs each outside catalog) |
| **Main Relics (`REL_*`)** | `13` | `0` | `13/13` wired (`REL_ERA_SCARAB`, `ASTRONOMICAL`, `COMPASS`, `LEDGER` have only `1` ref each — verify shop/unlock reachability in Phase C) |
| **Table Relics (`TRELIC_*`)** | `10` | `0` | `10/10` wired (`4–8` refs each; 3 uses / overcharge cost 2 via `TableRelicManager`) |
| **Alchemy Items (`ALC_*`)** | `7` | `0` | `7/7` loaded via `Catalog.ALCHEMY_ITEMS` loop (`downpour_root.gd:9114`) |
| **Sword Skins (`SWORD_*`)** | `5` | `0` | `5/5` loaded via `Catalog.SWORD_SKINS` (`downpour_root.gd:5086,9128`) |
| **Deck Build Presets (`DECK_BUILDS`)** | `4` | `0` | `4/4` active (`GUILLOTINE_ACES`, `MIRROR_MONARCH`, `CHAOS_JESTER`, `MISTBLADE_DUELIST`) |
| **Beginner Presets (`BEGINNER_PRESETS`)** | `3` | `0` | `2` valid, **`1` broken (`SPEC_ROYAL` in `PRESET_GOLD_RELIC`)** |
| **Atlas Encounters** | `55` | — | `pravek_ua`: `5`, `antika`: `10`, `rim`: `10`, `stredovek`: `10`, `objavy`: `10`, `prohibicia`: `10` |
| **Encounter Types (`6`)** | `55` | — | `DUEL`: `17`, `TACTICAL_TRIAL`: `11`, `SIDE_CONTRACT`: `10`, `ELITE`: `6`, `BOSS`: `6`, `EVENT_PACT`: `5` |
| **Objectives (`5`)** | `55` | — | `SCORE_RACE`: `28`, `COMBO_CONTRACT`: `8`, `EMPTY_HAND_FIRST`: `7`, `GOLD_WAGER`: `7`, `SURVIVE_ROUNDS`: `5` |
| **AI Strategies (`6`)** | `6` | — | `34` explicit (`learner:2, defensive:8, aggressive:7, strategic:7, unpredictable:7, boss:3`); **`21` omit explicit `ai_strategy`** (inferred fallback) |
| **Personalities** | `11` | — | `8` uppercase expansion + `3` lowercase `pravek_*` — all valid |
| **Pravek 3D Assets** | `5` enc | — | All 5 `pravek_ua` encounters use 3D GLBs in `assets/models/opponents/*.glb` (not `25d_multi/`) |
| **Duplicate Mechanical Signatures** | `1` group | — | `RIM_08_HADRIAN`, `OBJ_02_NASSAU`, `PRO_02_EAST_RIVER` share identical `(TACTICAL_TRIAL, EMPTY_HAND_FIRST, SHED_FIRST, SHED_FIRST, unpredictable)` |

---

## 6. Baseline Simulation & Automated Verification Results

### A. Headless Import (`--headless --import --quit`)
- **`EXIT=0`**, `11,246` log lines, **`0` ERROR / `0` WARNING** (`9m 51s` cold cache).

### B. `tools/simulate_gameplay_balance.gd` (`EXIT=0`, `1.48s`)
- **Stale sample IDs:** `WARNING: Encounter not found: PRV_02_IVORY_TRIAL`, `PRV_03_ELDER_BOSS` (actual IDs are `PRV_03_IVORY_TRIAL` and `PRV_05_ELDER_BOSS`). Only **`210`** matches ran (`7/9` sample encounters; `0` softlocks, `0` invalid, `0` turn caps).

| Difficulty | Win Rate | Avg Turns | Forced Turns (0–1 legal) | Dead 2+ Turns | AI Combo % | AI Queen Maj % | Avg Player Legal Actions |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| `traveler` | `85.7%` | `10.1` | **`62.6%`** | `2.9%` | `23.7%` | `92.9%` | **`1.31`** |
| `classic` | `80.0%` | `12.3` | **`61.9%`** | `1.4%` | `26.7%` | `93.5%` | **`1.28`** |
| `master` | `77.1%` | `16.3` | **`67.7%`** | **`21.4%`** | `33.7%` | `97.1%` | **`1.19`** |

### C. `tools/sim_balance_telemetry.gd` (`EXIT=1`, `3.39s`, 250 runs, seed `20260301`)
- **Failed check (1):** `ERROR: SPEC_MIDAS self-funding regression: cost=18 yield=10`
- **Archetype Full-Clear Rates (extreme spread):** `MISTBLADE_DUELIST` **`66.0%`** (`33/50`), `GUILLOTINE_ACES` **`56.0%`** (`28/50`), `MIRROR_MONARCH` **`44.0%`** (`22/50`), `CHAOS_JESTER` **`30.0%`** (`15/50`), **`MERCHANT_ECO` `0.0%` (`0/50`)**
- **Difficulty Clear Rates:** `traveler` `46.7%` (`35/75`), `classic` `39.2%` (`49/125`), `master` `28.0%` (`14/50`)
- **Inverted Era Difficulty & Gold Snowball:** `antika` `92.7%` (`4.00` turns, `87 Fl`) → `rim` `93.7%` (`4.56` turns, `89 Fl`) → `stredovek` `95.5%` (`5.83` turns, `113 Fl`) → `objavy` `97.9%` (`7.53` turns, `180 Fl`) → `prohibicia` `97.4%` (`8.47` turns, `251 Fl`). Max single-hand combo: `1,498 pts`.

### D. Core Headless Gameplay Verifiers (`reports/phase_a_gameplay_audit/headless_verifiers_baseline.log`)

| Verifier | Exit | Elapsed | Result & Notes |
| :--- | :---: | :---: | :--- |
| `verify_phase2_gameplay.gd` | `0` | `1.1s` | **PASS** (`54 passed, 0 failed`) |
| `verify_pre_playtest_gameplay.gd` | `0` | `10.4s` | **PASS** *(emits RID / 11 resources leaked at exit)* |
| `verify_gameplay_overhaul.gd` | `0` | `12.1s` | **PASS** (all 7 groups & 6 checks) |
| `verify_campaign_encounters.gd` | `1` | `0.9s` | **FAIL** (`694 passed, 1 failed`: `RIM_10_ROMA_BOSS target_mult >= 1.25 (got 0.96)`) |
| `verify_v0431_tutorial_recovery.gd` | `1` | `39.1s` | **FAIL** (`48 passed, 1 failed`: `Lesson 1 shows quick Play/Draw bar without VIEW TABLE distraction`) |
| `verify_battle_redesign.gd` | `1` | `5.6s` | **FAIL** (`3` errors: `[antika]`/`[rim]` `opp_eye_nodes`, `veto_standalone_panel` relocated in Wave 1) |

---

## 7. OpenGL 3.3 GPU Baseline Visual Inspection (`RTX 4060`, `8.57s`, `EXIT=0`)

Four fresh frames rendered directly from `8f49784` and inspected via `read_file` (stored in scratch, not committed as multi-MB PNGs):
- `1600x900_battle_active_hand.png` & `1366x768_battle_active_hand.png` — Egyptian temple & Pharaoh Ramesses bust render cleanly; HUD corners (`SCORE`, `Hearts`, `ROUND 1/3`, `RIVAL`, `HP/Shield`, `YOUR TURN`, `?`) are crisp. **Defects:** (1) opening overview camera kept player hand off-screen (hand-fan close-up remains unverified in this capture), (2) `"Pharaoh Ramesses"` / `"Deck: Guillotine Aces • Goal: 90 pts | 10 ♥ HP"` overlaps the center discard card and `"Hearts"` label, (3) 3D prop labels (`IGNIS (2x)`, `RIVAL SIGIL`) are microscopic/illegible, (4) empty black circular relic sockets lack labels/affordances.
- `1600x900_battle_staged_8s.png` — Same overview; bright pink/magenta concentric glow ring under the discard pile clashes with the warm candlelit woodcut palette.
- `1600x900_deck_builder.png` — Crisp Obsidian Slate + antique gold `DECK WIZARD` chrome (`Step 1/5 — Pick your Deck Archetype`). **Defects:** ~60% of the vertical viewport is empty dark space; archetype cards show only 1-line blurbs with no starter relic/class/Grand Seal/Turn-1 preview; top `Quick Presets` lack tooltips/descriptions (and `Gold & Relic Tempo` references broken `SPEC_ROYAL`).

---

## 8. Gate A Verdict

**Status:** **CONDITIONAL PASS (Ready for Phase B Bug-Fix & Single-Duel Polish Planning)**  
We now have exact source-level knowledge of the duel state machine, rules, asymmetries, defects, dead-turn metrics, balance outliers, and encounter atlas. **Human mouse/keyboard playtesting remains `Unverified`** (route documented in [`PLAYER_FRICTION_LOG.md`](PLAYER_FRICTION_LOG.md)). Do **not** expand campaign content or add new cards/relics until Phase B resolves the P0 combo asymmetry, `SPEC_ROYAL` preset defect, dead-turn agency, and HUD legibility collisions.
