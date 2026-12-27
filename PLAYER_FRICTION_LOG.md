# LIALO — Player Friction & Defect Log (`Phase A` / `Gate A`)

**Candidate SHA:** `8f4978425c3fcd3265845670bf8eec735da02fd5` (`origin/feat/ch1-bw-motion-comics`)  
**Audit Branch:** `audit/core-gameplay-phase-a`  
**Audit Date:** 2026-12-27

Every entry lists its exact evidence tag: `Source Audit`, `Simulated`, `Tested (Automated)`, or `Visually Inspected (OpenGL GPU)`. Human foreground desktop playtesting is explicitly tracked as `Unverified` in Section 4.

---

## 1. P0 — Critical Gameplay Integrity & Broken Paths

| ID | Friction / Defect | Impact on Player | Evidence | Recommended Phase |
| :--- | :--- | :--- | :--- | :--- |
| **F-P0-01** | **Player vs AI Combo-Rule Asymmetry:** `_is_staged_slam_valid()` (`battle_table_3d.gd:16345`) blocks players from staging pairs of `7`, `9`, `10`, `D`, `H`, or `K`, yet `BattleRulesEngine.choose_ai_play_plan()` (`battle_rules_engine.gd:653`) + `_apply_ai_cards_play_state()` (`battle_table_3d.gd:19941`) let AI execute 2–3 card combos of ANY same rank. Worse, `find_combo_partners()` (`battle_rules_engine.gd:225`) suggests those blocked pairs to the player! | Feels deeply unfair and confusing: UI highlights pairs the player cannot play, while the rival plays combos the player is forbidden from making. | `Source Audit` | **Phase B** (decide single shared rule: either allow all same-rank combos for both sides, or restrict AI & `find_combo_partners` to `8`/`E`/`PWR` only) |
| **F-P0-02** | **Non-existent `SPEC_ROYAL` Power Card in Beginner Preset:** `PRESET_GOLD_RELIC` (*Gold & Relic Tempo*, `scripts/ui/deck_builder_panel.gd:91`) specifies `"powers": ["SPEC_MIDAS", "SPEC_VAMPIRE", "SPEC_ROYAL"]`. `SPEC_ROYAL` does not exist in `LialoCatalog.POWER_CARDS`. | New players picking the 3rd Quick Preset silently miss a Power Card slot or get sanitized to an unexpected fallback. | `Source Audit` | **Phase B / C** (replace with `SPEC_CROWN` or intended card + add preset-validity test) |

---

## 2. P1 — High-Impact Agency, Balance, Rules & HUD Friction

| ID | Friction / Defect | Impact on Player | Evidence | Recommended Phase |
| :--- | :--- | :--- | :--- | :--- |
| **F-P1-01** | **High Forced / Dead-Turn Rate:** Players average only **`1.19–1.31` legal actions/turn**; **`61.9%–67.7%`** of turns are forced (0–1 legal moves), and **`21.4%`** of `master` matches hit 2+ consecutive dead turns. | Players often feel spectators of *Prší* draw luck rather than making tactical decisions. | `Simulated` (`simulate_gameplay_balance.gd`, 210 matches) | **Phase B** (evaluate combo rule unification, hand size / Redraw tuning, or suit-flex cards — measure before/after) |
| **F-P1-02** | **`MERCHANT_ECO` `0.0%` Full-Clear Rate & Wide Archetype Spread:** `MISTBLADE_DUELIST` `66.0%` vs `GUILLOTINE_ACES` `56.0%` vs `MIRROR_MONARCH` `44.0%` vs `CHAOS_JESTER` `30.0%` vs **`MERCHANT_ECO` `0.0%` (`0/50`)**; plus `SPEC_MIDAS` fails self-funding check (`cost=18, yield=10`). | Merchant/gold economy archetype appears unviable in full 5-era runs; `SPEC_MIDAS` under-delivers vs its cost. | `Simulated` (`sim_balance_telemetry.gd`, `EXIT=1`, 250 runs) | **Phase C** |
| **F-P1-03** | **AI Scoring Ignores `RANK_INVERSION_TIDE`:** `_apply_ai_cards_play_state()` (`battle_table_3d.gd:19980`) omits `encounter_rule`, `boss_mod`, and `round_num` in `ai_ctx`. | During *Topsy-Turvy Tide*, player Aces drop to `7` pts while AI Aces still score `20` pts! | `Source Audit` | **Phase B** |
| **F-P1-04** | **Inverted Era Difficulty & Gold Snowball:** Duel win-rate rises from `92.7%` (`antika`) to `97.9%` (`objavy`) / `97.4%` (`prohibicia`) as shop gold inflates `87 Fl → 251 Fl`. | Late-era encounters lose tension while early-era feels harder than endgame. | `Simulated` (`sim_balance_telemetry.gd`) | **Phase C / D** |
| **F-P1-05** | **Split Rule Registry (`16` Encounters):** `EncounterRulesEngine.RULES_META` (`17` rules) excludes `13` legacy `boss_mod` IDs (`SCROLL_TAX`, `PHARAOH_SEAL`, `IRON_WALL`, `TESTUDO_PHALANX`, `CAESAR_TRIBUTE`, `IRON_JOUST`, `GUILD_CHARTER`, `SHIFTING_WINDS`, `BROADSIDE_SALVO`, `PLUNDER`, `SYNDICATE_CUT`, `CELLBLOCK_LOCKDOWN`, `DON_RACKETEER`, plus inline `CROWN_DECREE`). | Tooltips/validators calling `get_rule_meta()` get `{}` for `16` atlas encounters; harder to balance and telegraph rules consistently. | `Source Audit` | **Phase D** |
| **F-P1-06** | **Battle Center-Table Text Collision:** `"Pharaoh Ramesses"` / `"Deck: Guillotine Aces • Goal: 90 pts | 10 ♥ HP"` overlaps the center discard pile card and `"Hearts"` label on `1600×900` and `1366×768`. | Obscures the top card during duel opening. | `Visually Inspected (OpenGL GPU)` | **Phase B** |
| **F-P1-07** | **Deck Wizard Empty Space & Sparse Archetype Cards:** `DECK WIZARD` Step 1 (`1600×900`) leaves ~60% dark empty viewport space; Archetype cards & Quick Presets omit starter relics, class synergy, Grand Seal, and Turn-1 example. | New players cannot compare how the 4 decks actually play before starting a duel. | `Visually Inspected (OpenGL GPU)` | **Phase C** |
| **F-P1-08** | **Failed Core Gameplay Verifiers (`3/6` red on `8f49784`):** `verify_v0431_tutorial_recovery.gd` (`48/49`, Lesson 1 quick bar vs `VIEW TABLE`), `verify_campaign_encounters.gd` (`694/1`, `RIM_10_ROMA_BOSS` `target_mult` `0.96 < 1.25`), `verify_battle_redesign.gd` (`3` errors: `antika`/`rim` `opp_eye_nodes`, `veto_standalone_panel`). | Regressions and stale assertions blur CI signal — cannot tell real tutorial regressions from intentional Wave 1–3 changes. | `Tested (Automated)` | **Phase B** |

---

## 3. P2 — Clarity, Determinism, Hygiene & Polish Items

| ID | Friction / Defect | Impact | Evidence | Recommended Phase |
| :--- | :--- | :--- | :--- | :--- |
| **F-P2-01** | **Unseeded `randi()` in Piracy Phase 2 Rule (`objavy`):** `BattleRulesEngine.apply_phase2_turn_rule()` (`battle_rules_engine.gd:483`) breaks deterministic seeded replay. | Replays & seeded balance sims diverge on Piracy bosses. | `Source Audit` | **Phase B / E** |
| **F-P2-02** | **Stale Encounter IDs in `tools/simulate_gameplay_balance.gd`:** References `PRV_02_IVORY_TRIAL` & `PRV_03_ELDER_BOSS` instead of `PRV_03_IVORY_TRIAL` & `PRV_05_ELDER_BOSS`. | Prehistoric Trial & Boss excluded from balance sim (`210` of `270` matches). | `Simulated` + `Source Audit` | **Phase B** |
| **F-P2-03** | **Slam Multiplier Labeling Ambiguity:** UI calls 2-card play `Double Combo (×2)` while `base_subtotal` is linear (`lead_val * 2`, e.g., `10 × 2 = 20`, not `40`). | Players from *Balatro*/deckbuilders may expect squared/doubled sum rather than linear count. | `Source Audit` | **Phase B** |
| **F-P2-04** | **AI Combo EV Overestimation:** `choose_ai_play_plan()` uses `pts * cnt * (1 + 0.35*(cnt-1))` despite linear base scoring. | AI occasionally mis-ranks combo plays relative to single-card utility. | `Source Audit` | **Phase B** |
| **F-P2-05** | **3 Mechanically Duplicate Encounters & 21 Implicit `ai_strategy` Rows:** `RIM_08_HADRIAN`, `OBJ_02_NASSAU`, and `PRO_02_EAST_RIVER` share identical `(TACTICAL_TRIAL, EMPTY_HAND_FIRST, SHED_FIRST, SHED_FIRST, unpredictable)`. `21` atlas rows omit explicit `ai_strategy`. | Reduced encounter variety across mid/late eras. | `Source Audit` | **Phase D** |
| **F-P2-06** | **Dead Code & Duplicate Resolvers:** Unused `EncounterRulesEngine.evaluate_objective_status()` with conflicting defaults (`target_rounds=6/combos=3` vs `4/2`), zeroed legacy constants in `ScoringEngine`, and dead `if _is_interactive_lesson():` branch in `battle_table_3d.gd:22382`. | Maintenance confusion and risk of editing the wrong helper. | `Source Audit` | **Phase B / D** |
| **F-P2-07** | **Microscopic 3D Prop Labels & Unlabeled Relic Sockets:** Floating labels (`IGNIS (2x)`, `RIVAL SIGIL`) are tiny/hard to read; empty black table relic sockets give no hint of their purpose. | Clutters table without aiding decisions. | `Visually Inspected (OpenGL GPU)` | **Phase B / F** |
| **F-P2-08** | **Neon Pink Discard Ring:** Saturated pink glow under the discard pile in `1600x900_battle_staged_8s.png` clashes with the warm candlelit woodcut palette. | Minor art-direction mismatch. | `Visually Inspected (OpenGL GPU)` | **Phase F** |
| **F-P2-09** | **RID / Resource Leaks on Exit in `verify_pre_playtest_gameplay.gd`:** `3` shaders, `9` meshes, `55` textures, `12` instances, `11` resources leaked on teardown. | Potential memory churn across long play sessions. | `Tested (Automated)` | **Phase F** |

---

## 4. Human Mouse & Keyboard Playtest Route (`Unverified — Pending Human Playtest`)

Per `LIALO_CORE_GAMEPLAY_AND_CONTENT_PLAN.md` §§9 & 12, **do not claim Phase B/Gate G complete without foreground playtesting across these 4 cohorts** on a clean profile (`LIALO_TEST_PROFILE_DIR` or fresh save):

1. **Cohorts:** (a) Complete card-game beginner, (b) Experienced *Prší* player, (c) Roguelike deckbuilder player, (d) Strategy gamer unfamiliar with LIALO.
2. **Protocol (observe without coaching unless blocked by a P0 defect):**
   - Launch → Lobby → Start Tutorial Lesson 1 → complete Lesson 1–4 using mouse & keyboard (`W`, `E`, `D`/`S`, `R`, `M`, `I`, `TAB`, `ESC`).
   - Build a deck in `DECK WIZARD` (explicitly test `Gold & Relic Tempo` preset after `SPEC_ROYAL` fix!).
   - Play `PRV_01_STEPPE_THRESHOLD` → `PRV_03_IVORY_TRIAL` → `PRV_05_ELDER_BOSS`, plus one `RANK_INVERSION_TIDE` encounter and one `EMPTY_HAND_FIRST` encounter.
   - Test hovering blocked non-`8`/`E` pairs, right-click staging, `Pair ×N` pill, Redraw `[M]`, Power Card cast + skip/cancel, Reduced Motion mode, pause/resume, and lose/retry.
3. **6 Mandatory Comprehension Checks (§9):**
   - *What am I trying to achieve in this duel?*
   - *Why can I play this card?*
   - *What will happen if I play it?*
   - *What makes my deck different?*
   - *Why did I win or lose?*
   - *What do I want to try next?*
