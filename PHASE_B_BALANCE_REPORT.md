# LIALO — Phase B Balance Report

## 1. Phase A vs Phase B — Core Duel Simulation (`simulate_gameplay_balance.gd`)

- **Phase A Baseline:** `210/270` completed matches (2 stale Prehistoric IDs skipped: `PRV_02_IVORY_TRIAL`, `PRV_03_ELDER_BOSS`).
- **Phase B Symmetrical Option A:** **`270/270` completed matches on every seed (`810/810` total across 3 independent seeds)**, **`0` softlocks, `0` invalid actions, `0` turn caps**.

| Difficulty | Metric | Phase A (`210/270`) | Phase B Seed `20260401` (`270/270`) | Phase B Seed `20260501` (`270/270`) | Phase B Seed `20260601` (`270/270`) |
| :--- | :--- | :---: | :---: | :---: | :---: |
| `traveler` | Win Rate | `85.7%` | `85.6%` | `90.0%` | `91.1%` |
| `traveler` | Avg Turns | `10.1` | `8.0` | `7.9` | `8.1` |
| `traveler` | Forced-Turn Rate | `62.6%` | `58.2%` | `55.3%` | `60.7%` |
| `traveler` | Avg Legal Actions | `1.31` | `1.39` | `1.48` | `1.37` |
| `traveler` | Dead-Draw 2+ | `2.9%` | `2.2%` | `0.0%` | `3.3%` |
| `traveler` | **Player Combo Rate** | **`5.1%`** | **`17.6%`** | **`18.5%`** | **`18.5%`** |
| `traveler` | AI Combo Rate | `23.7%` | `22.4%` | `27.5%` | `24.2%` |
| `traveler` | AI Queen Majority % | `92.9%` | `93.6%` | `93.9%` | `97.7%` |
| `classic` | Win Rate | `80.0%` | `83.3%` | `86.7%` | `78.9%` |
| `classic` | Avg Turns | `12.3` | `10.2` | `11.0` | `10.3` |
| `classic` | Forced-Turn Rate | `61.9%` | `59.4%` | `64.1%` | `62.4%` |
| `classic` | Avg Legal Actions | `1.28` | `1.36` | `1.27` | `1.35` |
| `classic` | Dead-Draw 2+ | `1.4%` | `0.0%` | `7.8%` | `2.2%` |
| `classic` | **Player Combo Rate** | **`3.7%`** | **`17.5%`** | **`17.9%`** | **`18.3%`** |
| `classic` | AI Combo Rate | `26.7%` | `20.8%` | `30.4%` | `28.2%` |
| `classic` | AI Queen Majority % | `93.5%` | `96.3%` | `96.1%` | `95.0%` |
| `master` | Win Rate | `77.1%` | `78.9%` | `78.9%` | `73.3%` |
| `master` | Avg Turns | `16.3` | `13.0` | `14.4` | `14.4` |
| `master` | Forced-Turn Rate | `67.7%` | `66.7%` | `66.4%` | `67.3%` |
| `master` | Avg Legal Actions | `1.19` | `1.20` | `1.17` | `1.18` |
| `master` | **Dead-Draw 2+** | **`21.4%`** | **`8.9%`** | **`12.2%`** | **`10.0%`** |
| `master` | **Player Combo Rate** | **`2.8%`** | **`17.6%`** | **`17.8%`** | **`17.8%`** |
| `master` | AI Combo Rate | `33.7%` | `32.7%` | `34.1%` | `25.0%` |
| `master` | AI Queen Majority % | `97.1%` | `97.2%` | `91.2%` | `96.1%` |

**Key Takeaways:**
- Player combo rate rose **3.5×–6.3×** purely by removing the unfair Option A player restriction (`2.8–5.1% -> 17.5–18.5%`).
- `master` 2+ dead-draw streak rate dropped from **`21.4%` -> `8.9–12.2%`** as matches finished faster (`16.3 -> 13.0–14.4` turns) with cleaner symmetrical combos.
- Forced-turn rate improved modestly in `traveler` (`62.6% -> 55.3–60.7%`) and remained structurally bound by *Prší* 32-card suit/rank matching (~58–67%).

---

## 2. 250-Run Economy & Archetype Telemetry (`sim_balance_telemetry.gd`, Seed `20260301`)

### Archetype Full-Clear Rates (50 runs each)

| Archetype | Phase A Clears | Phase B Clears | Delta |
| :--- | :---: | :---: | :---: |
| `MISTBLADE_DUELIST` | `66.0%` (`33/50`) | `82.0%` (`41/50`) | `+16.0 pp` |
| `MIRROR_MONARCH` | `44.0%` (`22/50`) | `68.0%` (`34/50`) | `+24.0 pp` |
| `GUILLOTINE_ACES` | `56.0%` (`28/50`) | `48.0%` (`24/50`) | `-8.0 pp` |
| **`MERCHANT_ECO`** | **`0.0%` (`0/50`)** | **`38.0%` (`19/50`)** | **`+38.0 pp`** |
| `CHAOS_JESTER` | `30.0%` (`15/50`) | `26.0%` (`13/50`) | `-4.0 pp` |

### Difficulty Preset Clear Rates

| Difficulty | Runs | Phase A | Phase B |
| :--- | :---: | :---: | :---: |
| `traveler` | `75` | `46.7%` (`35/75`) | `64.0%` (`48/75`) |
| `classic` | `125` | `39.2%` (`49/125`) | **`55.2%` (`69/125`)** *(in `[25%..65%]` band)* |
| `master` | `50` | `28.0%` (`14/50`) | `28.0%` (`14/50`) |

### Per-Era Win Rate, Tempo & Shop Gold Curve

| Era | Phase A Win % | Phase B Win % | Avg Turns (B) | Avg Gold Entering Shop (A -> B) |
| :--- | :---: | :---: | :---: | :---: |
| `antika` | `92.7%` | `93.4%` | `4.07` | `87 -> 87 Fl` |
| `rim` | `93.7%` | `96.3%` | `4.39` | `89 -> 90 Fl` |
| `stredovek` | `95.5%` | `97.7%` | `5.32` | `113 -> 112 Fl` |
| `objavy` | `97.9%` | **`98.8%`** *(outlier > 98.0%)* | `7.25` | `180 -> 170 Fl` |
| `prohibicia` | `97.4%` | `97.8%` | `7.95` | `251 -> 256 Fl` |

- **Max Single-Hand Combo Score:** dropped from `1,498 pts` -> **`1,267 pts`**.
- **`SPEC_MIDAS` Regression:** **RESOLVED** — cost raised `18 -> 26` (`bonus_gold = 10`, `bells_gold_bonus = 6`, `merchant_class = 10`; max single-play yield `26 Fl`, preventing infinite self-funding). Reconciled `tools/verify_phase2_gameplay.gd:144` accordingly.
- **Residual Flag (`TELEM_EXIT=1`):** `Era objavy duel win-rate out of safe band: 98.8%` (0.8 pp over 98.0% ceiling). An experiment raising `objavy`/`prohibicia` targets (`240->285`, `300->345`) lengthened duels (`7.25->8.32t`, `7.95->9.25t`) and *worsened* snowball (`objavy 98.7%`, `prohibicia 98.7% / 292 Fl`), so it was reverted. Address late-era relic scaling/gold sinks in Phase C rather than bloating turn counts.

---

## 3. Encounter Registry & Boss Tuning

- **`RIM_10_ROMA_BOSS`:** Restored `target_mult` from `0.96 -> 1.25`, passing `verify_campaign_encounters.gd` boss contract (`>= 1.25`).
- **21 Missing `ai_strategy` Rows:** Added explicit valid strategies (`strategic`, `defensive`, `aggressive`, `unpredictable`, `boss`) across all 55 Atlas encounters.
- **14 Legacy `boss_mod` IDs:** Unified in `EncounterRulesEngine.LEGACY_BOSS_MOD_META` so `get_rule_meta()` resolves 100% of Atlas rules.
- **3 Duplicate Mechanical Signatures Resolved:** Kept `OBJ_02_NASSAU` (`SHED_FIRST`, `unpredictable`); differentiated `RIM_08_HADRIAN` (`BOSPORUS_TOLL`, `defensive`) and `PRO_02_EAST_RIVER` (`SPEAKEASY_CONTRABAND`, `aggressive`) while preserving all 5 objective types in every era (`SCORE_RACE:25, GOLD_WAGER:7, EMPTY_HAND_FIRST:6, COMBO_CONTRACT:7, SURVIVE_ROUNDS:5`).
