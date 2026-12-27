# LIALO — Phase B Implementation Report (*Make One Duel Excellent*)

## 1. Starting Repository State

- **Repository:** `https://github.com/sabyznys-afk/LIALO`
- **Source Audit Branch & SHA:** `origin/audit/core-gameplay-phase-a` @ `2c3b50f09c9d5c010ac11f06f805c9edd3c15205`
- **Original Feature Baseline SHA:** `8f4978425c3fcd3265845670bf8eec735da02fd5` (`feat/ch1-bw-motion-comics`)
- **Other Untouched Baselines:** `main` (`ef255ea094ab0b345efd5449eb02efbba21e6c28`), `release/v0.5.0-rc` (`bf79379`)
- **Phase B Worktree & Branch:** `D:\downpour-godot-wt-core-gameplay-phase-b` on `feat/core-gameplay-phase-b`
- **Isolated Test Profile:** `LIALO_TEST_PROFILE_DIR` pointing to scratch directory (user `%APPDATA%` saves untouched)
- **Phase A Audit Preservation:** All 4 Phase A markdown/CSV deliverables and `reports/phase_a_gameplay_audit/*` remain 100% untouched.

## 2. Implementation Summary

Phase B turned LIALO's existing card-duel systems into one coherent, symmetrical, honest, and readable experience **without adding new cards, relics, classes, or encounters**:

1. **Authoritative Symmetrical Combo System (Option A):** Created `scripts/battle/combo_rules_engine.gd` (`class_name ComboRulesEngine`) as the single source of truth shared by player staging validation, combo-partner discovery, AI action enumeration/selection/execution, `ScoringEngine`, UI pre-commit previews, and simulations.
2. **Honest Scoring & Merchant Identity:** Kept LIALO's exact linear scoring contract (`sum of card values`, matching `verify_gameplay_overhaul.gd`), removed misleading `×2`/`×3`/`×4` slam labels on linear sums, fixed `RANK_INVERSION_TIDE` player/AI parity, raised `SPEC_MIDAS` cost `18 -> 26` to prevent self-funding, and implemented **Gilded Leverage** for `MERCHANT` cards (`+8 + min(20, floor(gold/15))` pts, `×1.25` at `>= 60 Fl`) — lifting `MERCHANT_ECO` from `0.0% (0/50)` to `38.0% (19/50)`.
3. **Deterministic RNG & Encounter Registry Hygiene:** Seeded `objavy` Phase 2 wind-suit rolls in `BattleRulesEngine.apply_phase2_turn_rule(..., battle_rng)`. Added `LEGACY_BOSS_MOD_META` (14 entries) to `EncounterRulesEngine` so `get_rule_meta()` covers all 55 Atlas encounters. Added explicit `ai_strategy` to all 21 missing Atlas rows, differentiated the 3 duplicate mechanical signatures (`RIM_08_HADRIAN`, `OBJ_02_NASSAU`, `PRO_02_EAST_RIVER`), restored `RIM_10_ROMA_BOSS` `target_mult` `0.96 -> 1.25`, and aligned `evaluate_objective_status()` defaults (`4, 2`) with `EncounterIntegrityResolver`.
4. **Reference Duel & UX Polish (`ANT_03_PTOLEMOS`):**
   - Repositioned `intro_title_grp` to upper-center (`anchor_top = 0.14`, dividers at `y = 4` / `sz.y - 4`, `font_size = 24`) — zero overlap with discard card, Hearts, or divider lines.
   - Enlarged and enabled `no_depth_test` on `OppRelicTag` (`RIVAL SIGIL`) and `PufLabel` (`IGNIS (20)`).
   - Replaced flat black coasters on `Zone4RelicRail` with warm inlaid walnut, antique brass rims, inner rings, and etched `RELIC` glyphs.
   - Warmed discard ring glow in `shaders/table_cloth.gdshader` and `astrolabe_glow_mat` to eliminate magenta/pink saturation on Hearts.
   - Fixed Lesson 1 `quick_action_bar` visibility (restoring `verify_v0431_tutorial_recovery.gd` to `49/0`).
   - Removed dead `if _is_interactive_lesson():` branch inside `if out_res.won:` (`battle_table_3d.gd`).
5. **Deck Wizard Step 1 & Preset Fix:** Replaced invalid `SPEC_ROYAL` with `SPEC_CROWN` in `PRESET_GOLD_RELIC` and redesigned `_build_step_0_archetype()` with informative Quick Starter Preset buttons (`[MIDAS • LEECH • CROWN]`) plus a rich **Selected Loadout Dossier** eliminating the ~60% empty dark void.
6. **Simulation & Verifier Repair:** Fixed stale `PRV_02_IVORY_TRIAL`/`PRV_03_ELDER_BOSS` IDs -> `PRV_03_IVORY_TRIAL`/`PRV_05_ELDER_BOSS`, added `--seed` CLI flag and Option A validation to `tools/simulate_gameplay_balance.gd` (`810/810` matches across 3 seeds), repaired all 6 original verifiers (`EXIT=0`), and added `tools/verify_phase_b_combo_and_presets.gd` (`80/0`, `EXIT=0`).

## 3. Key Architectural Decisions

- **Option A Symmetrical Linear Combos:** Both player and AI play 2–3 matching ranks (`8` up to 4, `E` up to 3, `PWR` up to 4). Keeping the linear sum (`COMBO_SYNERGY_MULT = 1.0`) preserves `verify_gameplay_overhaul.gd`'s contract (`1×8=8..4×8=32, 2×E=40`) and avoids compounding late-era snowballing while making stacked rank effects, hand shedding, relics, and Class Resonance the real combo reward.
- **`SPEC_MIDAS` Cost Reconciliation:** `verify_phase2_gameplay.gd:144` asserted `cost == 18`, while `sim_balance_telemetry.gd:428` asserted `cost >= 25`. Because max single-play yield is `10 base + 6 Bells/Combo + 10 Merchant = 26 Fl`, setting `cost = 26` resolves the contradiction truthfully and prevents self-funding exploits.
- **No Counterproductive Target Bloat:** An experiment raising `objavy`/`prohibicia` base targets lengthened duels (`7.25->8.32t`, `7.95->9.25t`) and actually *increased* win rates/gold snowball (`prohibicia 97.8%/256 Fl -> 98.7%/292 Fl`). That tweak was reverted; late-era economy/relic-cap tuning is deferred cleanly to Phase C.

## 4. Files Changed

- **New:** `scripts/battle/combo_rules_engine.gd`, `tools/verify_phase_b_combo_and_presets.gd`, `reports/phase_b_gameplay/*`, `PHASE_B_IMPLEMENTATION_REPORT.md`, `PHASE_B_COMBO_RULES.md`, `PHASE_B_BALANCE_REPORT.md`, `PHASE_B_QA_REPORT.md`, `PHASE_B_HUMAN_PLAYTEST.md`.
- **Modified (Code & Shaders):** `scripts/scoring_engine.gd`, `scripts/battle/battle_rules_engine.gd`, `scripts/core/encounter_rules_engine.gd`, `scripts/campaign/campaign_encounter_atlas.gd`, `scripts/lialo_catalog.gd`, `scripts/battle_table_3d.gd`, `scripts/ui/deck_builder_panel.gd`, `shaders/table_cloth.gdshader`.
- **Modified (Simulators & Verifiers):** `tools/simulate_gameplay_balance.gd`, `tools/sim_balance_telemetry.gd`, `tools/verify_phase2_gameplay.gd`, `tools/verify_battle_redesign.gd`, `tools/verify_pre_playtest_gameplay.gd`.

## 5. Problems Intentionally Left Unchanged / Remaining Risks

- **`opp_antika.glb.import` embedded image handling (`=1` extract):** Emits missing `opp_antika_diffuse/orm/normal.png` errors when untracked extracted textures are cleaned from git. Fix (`gltf/embedded_image_handling=2`) deferred so Phase B does not touch unrelated `.import` files.
- **Residual `verify_pre_playtest_gameplay.gd` exit leaks:** Clearing 12 static caches (incl. `WorldResourceManager.reset_shared_for_test()`) still leaves `227` ObjectDB / `11` resources (3 orphaned `Label3D` nodes holding font/shader/`ZALUD_9.png` refs).
- **Late-era telemetry outlier (`objavy 98.8%` vs `98.0%` band):** Honest residual caused by compounding relics/Power Cards vs simple linear AI inside `sim_balance_telemetry.gd`.
- **Human playtesting:** Still **Pending user testing**.

## 6. Commit SHA

See `PHASE_B_QA_REPORT.md` / final handoff report for the pushed `feat/core-gameplay-phase-b` commit SHA (branch based on `2c3b50f09c9d5c010ac11f06f805c9edd3c15205`).
