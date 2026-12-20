# LIALO — Full Game Enjoyability Audit

**Date:** 2026-12-20  
**Scope:** Windows Demo (`pravek_ua`, `antika`, `rim` — 23 encounters)  
**Branch:** `feat/ch1-bw-motion-comics`  
**Evidence Basis:** Direct static inspection of live GDScript source (`battle_rules_engine.gd`, `scoring_engine.gd`, `encounter_rules_engine.gd`, `encounter_integrity_resolver.gd`, `campaign_encounter_atlas.gd`, `battle_table_3d.gd`, `campaign_hud_common.gd`). **Human playtesting is explicitly separated** from code-verified facts throughout.

> **Central Enjoyability Standard:**  
> *A player finishes a match, has no obligation to continue, receives no immediate reward for continuing, and nevertheless genuinely wants to play another match.*

---

## 1. Executive Summary

LIALO has an **unusually strong systemic foundation** for a historical card roguelike: 8 distinct rank identities built on classic Central European *Prší*, 4 card-class resonances (`MAGE`, `KNIGHT`, `THIEF`, `MERCHANT`), 5 blacksmith infusions, 5 distinct victory objectives, and 17 rule-bending encounter modifiers. Visually and thematically, the reconstructed Prehistoric Ukraine, Ancient Egypt, and Imperial Rome worlds now provide genuinely appealing presentation and historical identity.

However, **code inspection reveals that the demo does not yet reliably pass the "voluntary second match" bar** for experienced card-game players. Three confirmed engineering issues hold back the moment-to-moment thrill:

1. **The AI plays a fundamentally simpler game than the player** — it can only play **1 card per turn** (never multi-card combos), picks `ai_hand[0]["suit"]` blindly when playing a wild Queen, and has **no `"pravek_ua"` AI branch** (`battle_rules_engine.gd:474–494`).
2. **Scoring was simplified down to flat `Card value × Count`** (`scoring_engine.gd:4`), removing multiplicative relic/stack chains (`PRSI_7_MULT = 0.0`, `SEVEN_GRIMOIRE_STEP = 0.0`, `SLAM_BASE_CHIPS = 0`) that create "one more run" dopamine spikes in roguelike deckbuilders.
3. **Campaign economy loops became harder to discover** after stripping `SHOP`/`CONTRACTS`/`EVENT`/`CODEX` from the minimal campaign map HUD (`campaign_hud_common.gd`), leaving players accumulating `Florins` and `Merchant Resonance 20% Shop Off` buffs with limited obvious signposting on the regional map.

**Overall Demo Enjoyability Verdict (Phase 2 Post-Implementation Estimate, Pending Human Playtest): `7.6 / 10`** *(was `6.6 / 10` in Phase 1)* — *Multi-card AI, smart Queen selection, fixed Hard Mode (`master`), Prehistoric `P2_BONE_TALLY`, Power Card fixes, snappier pacing, and visible `SHOP` loop resolved the biggest code-verified blockers. Full Phase 2 evidence & simulation numbers live in [`docs/reports/GAMEPLAY_IMPROVEMENT_IMPLEMENTATION_REPORT.md`](GAMEPLAY_IMPROVEMENT_IMPLEMENTATION_REPORT.md).*

---

## 2. Gameplay Architecture Analysis

| System | Source File | Status | Key Observation |
|---|---|---|---|
| Core rules & AI | `scripts/battle/battle_rules_engine.gd` | Confirmed | Clean, deterministic, includes `Class Resonance`, `Infusions`, `Boss Intent`, `Phase-2` table rules, and mid-battle JSON snapshot save. |
| Scoring formula | `scripts/scoring_engine.gd` | Confirmed | Intentionally flattened to `Card value × Number of cards played` for clarity; legacy combo/volley bonus constants are zeroed out. |
| Encounter modifiers | `scripts/core/encounter_rules_engine.gd` | Confirmed | 17 distinct rules + 8 NPC personalities with contextual barks; rich design space. |
| Objective resolver | `scripts/battle/encounter_integrity_resolver.gd` | Confirmed | Properly enforces `SCORE_RACE`, `EMPTY_HAND_FIRST`, `SURVIVE_ROUNDS`, `COMBO_CONTRACT`, `GOLD_WAGER` without bypass bugs. |
| AI turn execution | `scripts/battle_table_3d.gd:18816–18900` | Confirmed | Single-card play only; naive Queen suit selection; silent `mercy` rubber-banding on non-classic difficulty. |
| Demo encounter atlas | `scripts/campaign/campaign_encounter_atlas.gd` | Confirmed | 3 Prehistory + 10 Egypt + 10 Rome = **23 encounters** across 6 encounter types (`DUEL`, `TACTICAL_TRIAL`, `SIDE_CONTRACT`, `EVENT_PACT`, `ELITE`, `BOSS`). |

---

## 3. Core Card-Game Analysis

### Strengths (Confirmed)
- **Instant familiarity + immediate depth:** Matching suit/rank/*Prší* staples (`7` draw stack, `H` wild Queen suit change, `E` Ace stun) lowers onboarding time dramatically compared to inventing a completely new grammar.
- **Every rank has a clear job (`scoring_engine.gd:48–105`):**
  - `7`: +2 Draw barrage (stackable)
  - `8`: Infinite chain (`8 × count`)
  - `9`: +1 Mage Charge + +1 Redraw
  - `10`: +5 Florins bullion
  - `D` (Jack): +1 Shield guard
  - `H` (Queen): Wild suit change
  - `K` (King): 1–3 HP attack + Curse (blockable with `K`)
  - `E` (Ace): 1/4/6 HP strike + Stun (`3×` = KO)
- **Clear unplayable-card tooltips (`get_unplayable_reason`):** Prevents frustrating "why can't I play this?" moments.
- **Smart combo partner discovery (`find_combo_partners`):** Highlights pairable cards in hand right away.

### Weaknesses & Decision-Depth Risks (Confirmed + Assumption)
- **Forced-play turns (*Assumption — Needs Human Playtest*):** In classic 4-suit *Prší* with small hands (4–6 cards), roughly 25–35% of turns typically offer **only 1 legal card or forced draw**. Without an active "spend redraw / play power card / bribe" outlet always ready, those turns feel autopilot.
- **Flattened multiplicative ceiling (*Confirmed*):** With `SLAM_BASE_MULT = {1:1, 2:2, 3:3, 4:4}` and zeroed legacy bonuses (`PRSI_7_MULT = 0.0`, `SEVEN_GRIMOIRE_STEP = 0.0`), the difference between an ordinary `Double Combo` and a crafted relic build feels narrower than in top roguelike card games.
- **Right-click combo friction (*Assumption — Needs Human Playtest*):** `P2_SENATE_TAX` tells players *"Right-click to pair 2+ cards into Combos"*. Some laptop trackpad or casual mouse players miss right-click pairing unless left-click/drag or a prominent combo toggle button reinforces it.

---

## 4. AI Opponent Analysis

**Score: `4.5 / 10` (Confirmed Weakest System)**

| Finding | Evidence | Impact |
|---|---|---|
| **Single-card play only** | `battle_table_3d.gd:18875–18891` removes & scores `[c]` (array of length 1). | AI **cannot execute multi-card combos**, undermining `COMBO_CONTRACT`, `TESTUDO_PHALANX`, `SENATE_FILIBUSTER`, `PHARAOH_SEAL`, and `CAESAR_TRIBUTE`. |
| **Naive Queen suit choice** | `battle_table_3d.gd:18882` sets `active_suit_id = ai_hand[0]["suit"]`. | AI frequently shifts into a suit it only holds 1 copy of instead of pressing its majority suit or starving the player. |
| **Missing `"pravek_ua"` AI profile** | `battle_rules_engine.gd:474–494` only matches `antika`, `rim`, `stredovek`, `objavy`, `prohibicia`. | All 3 Prehistoric encounters fall back to plain raw `pts` maximization with zero personality difference between Steppe Scout, Spear-Bearer, and Elder Bone-Carver. |
| **Silent `mercy` rubber-banding** | `battle_table_3d.gd:18851–18860` forces AI to skip `7`/`E` whenever `ai_score >= 72%` and `player_score < 45%` on non-classic difficulty. | Protects newcomers from blowouts, but risks making victories feel subtly handed over rather than earned. |
| **Good bright spot: Personality & King-block hooks** | `EncounterRulesEngine.score_ai_card_for_personality()` + explicit King-curse blocking (`L18818–18829`). | The architecture for smart, memorable AI already exists — it just needs combo play and suit counting! |

---

## 5. All 23 Demo Encounter Evaluations

### Campaign I — Prehistoric Ukraine (`pravek_ua`)
| # | ID | Opponent (Resolved Model) | Type / Objective | Rule Modifier | Evaluation |
|---|---|---|---|---|---|
| 1 | `PRV_01_STEPPE_THRESHOLD` | Steppe Scout (`prv_steppe_scout.glb`) | `DUEL` / `SCORE_RACE` (0.72×) | None | Clean gentle opener. **Weakness:** Zero custom AI behavior; identical feel to tutorial practice duel. |
| 2 | `PRV_02_IVORY_TRIAL` | Young Spear-Bearer (`prv_young_spear_bearer.glb`) | `TACTICAL_TRIAL` / `COMBO_CONTRACT` (2 combos, 0.88×) | `TEMPEST_COMBO_CONTRACT` | Good early teaching moment for multi-card combos (×1.35 gale). **Risk:** AI never combos back. |
| 3 | `PRV_03_ELDER_BOSS` | Elder Bone-Carver (`prv_elder_bone_carver.glb`) | `BOSS` / `SCORE_RACE` (1.08×) | `ASH_COUNTDOWN` | Strong visual boss climax & clear Egypt unlock. **Weakness:** `ASH_COUNTDOWN` is reused 3 more times later; no Prehistory-specific Phase-2 rule in `get_phase2_table_rule()`. |

### Campaign II — Ancient Egypt (`antika`)
| # | ID | Opponent (Resolved) | Type / Objective | Rule Modifier | Evaluation |
|---|---|---|---|---|---|
| 4 | `ANT_01_ABU_SIMBEL` | Khaemwaset (`antika_khaemwaset`) | `DUEL` / `SCORE_RACE` (0.78×) | `NILE_FLOOD_CYCLE` | Excellent thematic rule (odd Hearts/Leaves, even Bells→gold). |
| 5 | `ANT_02_CATARACT` | Khaemwaset (`antika_khaemwaset`) | `TACTICAL_TRIAL` / `GOLD_WAGER` (55 Fl, 0.85×) | `PAPYRUS_AUCTION` | Strong resource tension (4 Fl draw tax). Repeats Khaemwaset immediately. |
| 6 | `ANT_03_PTOLEMOS` | Scribe Ptolemos (`exp_ptolemos`) | `SIDE_CONTRACT` (opt.) / `SCORE_RACE` (0.92×) | `PAPYRUS_AUCTION` | Charming comic personality (radish joke), generous 65 Fl reward. Same rule as stop 2. |
| 7 | `ANT_04_LUXOR` | Amenhotep (`antika_amenhotep`) | `DUEL` / `SCORE_RACE` (0.94×) | `SCROLL_TAX` | Clear suit-flow incentive. |
| 8 | `ANT_05_SIWA_OASIS` | Amenhotep (`antika_amenhotep`) | `EVENT_PACT` / `EMPTY_HAND_FIRST` (1.00×) | `ALCHEMIST_TRANSMUTE` | Standout variety spike! Pure shedding race + rotating suits feels crisp. |
| 9 | `ANT_06_SUNDIAL_VAELEN` | Auditor Vaelen (`exp_vaelen`) | `SIDE_CONTRACT` (opt.) / `SCORE_RACE` (1.05×) | `RANK_INVERSION_TIDE` | **Best single gimmick in Egypt!** Flipping `7` = 20 pts & `Ace` = 7 pts forces immediate mental re-evaluation. |
| 10 | `ANT_07_ALEXANDRIA` | Hypatia (`antika_hypatia`) | `DUEL` / `SCORE_RACE` (1.12×) | `SCRIBES_MARGINALIA` | Dynamic highlighted rank per round keeps turns reactive. |
| 11 | `ANT_08_SERAPEUM` | Hypatia (`antika_hypatia`) | `TACTICAL_TRIAL` / `COMBO_CONTRACT` (2, 1.16×) | `TEMPEST_COMBO_CONTRACT` | Solid escalation, though repeats `PRV_02`'s exact contract. |
| 12 | `ANT_09_SPHINX_GATE` | Khaemwaset (`antika_khaemwaset`) | `ELITE` / `SURVIVE_ROUNDS` (4, 1.24×) | `ASH_COUNTDOWN` | Great change of pace (`SURVIVE_ROUNDS` prevents premature score-win skip via Survival Surge). Reuses Khaemwaset a 3rd time. |
| 13 | `ANT_10_GIZA_BOSS` | Ramesses II (`antika_ramesses`) | `BOSS` / `SCORE_RACE` (1.35×) | `PHARAOH_SEAL` | Climactic boss with distinct `P2_SANDSTORM` mist mechanic in Phase II. |

### Campaign III — Imperial Rome (`rim`)
| # | ID | Opponent (Resolved) | Type / Objective | Rule Modifier | Evaluation |
|---|---|---|---|---|---|
| 14 | `RIM_01_KONSTANTINOPLE` | Flavius (`rim_flavius`) | `DUEL` / `SCORE_RACE` (0.78×) | `BOSPORUS_TOLL` | Fun suit-rotation dance! Punishes mindlessly hammering one suit. |
| 15 | `RIM_02_OSTIA` | Flavius (`rim_flavius`) | `TACTICAL_TRIAL` / `GOLD_WAGER` (65 Fl, 0.86×) | `AUDITOR_INTEREST_TAX` | Smart anti-hoarding rule (>5 cards = -6 Fl). |
| 16 | `RIM_03_VEXILLUS` | Senator Vexillus (`exp_vexillus`) | `SIDE_CONTRACT` (opt.) / `COMBO_CONTRACT` (2, 1.00×) | `SENATE_FILIBUSTER` | Memorable bureaucratic flavor + huge 80 Fl bounty. |
| 17 | `RIM_04_CARTHAGO` | Crixus (`rim_crixus`) | `DUEL` / `SCORE_RACE` (0.94×) | `IRON_WALL` | Fast aggressive deficit (+15 AI lead) creates immediate urgency. |
| 18 | `RIM_05_POMPEII` | Crixus (`rim_crixus`) | `EVENT_PACT` / `SURVIVE_ROUNDS` (4, 1.04×) | `ASH_COUNTDOWN` | Thematic Vesuvius endurance fight. |
| 19 | `RIM_06_HYPOCAUST` | Ash Praetorian (`exp_vexillus`) | `SIDE_CONTRACT` (opt.) / `SURVIVE_ROUNDS` (4, 1.10×) | `ASH_COUNTDOWN` | **Weakest stop for novelty** — repeats both `SURVIVE_ROUNDS` AND `ASH_COUNTDOWN` immediately after Pompeii! |
| 20 | `RIM_07_LONDINIUM` | Centurion Cassius (`rim_cassius`) | `DUEL` / `SCORE_RACE` (1.12×) | `TESTUDO_PHALANX` | Strong counterplay prompt (break shield wall with 3+ combos or Knights). |
| 21 | `RIM_08_HADRIAN` | Cassius (`rim_cassius`) | `TACTICAL_TRIAL` / `EMPTY_HAND_FIRST` (1.15×) | `SHED_FIRST` | High-adrenaline pure *Prší* sprint! |
| 22 | `RIM_09_RUBICON` | Flavius (`rim_flavius`) | `ELITE` / `COMBO_CONTRACT` (3, 1.24×) | `SENATE_FILIBUSTER` | Strong thematic prelude requiring 3 combos to cross the Rubicon. |
| 23 | `RIM_10_ROMA_BOSS` | Julius Caesar (`rim_caesar`) | `BOSS` / `SCORE_RACE` (1.35×) | `CAESAR_TRIBUTE` | Strong finale (`+4` solo tax, `+25` combo strike, Phase II seals wild Queens). |

---

## 6. Match Pacing & Game Feel

- **Opening Flow:** Now **significantly stronger** — crisp 8-panel B&W Chrono-Ring comic with 6.5–8.2s readable slides, working soundtrack, restrained cyan/violet/gold accents, and clear `Continue to Campaign` finale.
- **Target Match Length (*Assumption — Needs Human Playtest*):** `target_mult` ramps cleanly (`0.72× → 1.08×` in Prehistory, `0.78× → 1.35×` in Egypt/Rome), keeping matches punchy and snackable (~2–5 min estimated).
- **Audio/Visual Juice:** Card hover lift, combo previews, boss intents, and bark reactions add personality. Exact perceived snappy feel requires live human playtesting on a standard 60Hz laptop display.

---

## 7. Campaign Progression & Rewards

- **Difficulty Curve (Confirmed):** Linear escalation across `0.72× → 1.35×` `target_mult`, mixing in `GOLD_WAGER` (`55 Fl`, `65 Fl`), `COMBO_CONTRACT` (`2`, `3`), `EMPTY_HAND_FIRST`, and `SURVIVE_ROUNDS` (`4`).
- **Tension Point — Minimal Map HUD vs. Economy Visibility (Confirmed):** Hiding `SHOP`, `CONTRACTS`, `EVENT`, and `CODEX` on all 3 demo maps makes the maps look **10× cleaner**, *but* players can easily forget where to spend `Florins` (which are central to `10` bullion, `GOLD_WAGER`, `PAPYRUS_AUCTION`, and `Merchant Resonance`). Consider surfacing a tiny compact `SHOP` icon badge next to `DECK` ONLY when a player holds enough Florins to buy an upgrade.
- **Character Reuse (Confirmed):** Prehistory has 3/3 unique characters (great!). Egypt repeats `Khaemwaset` 3× and `Amenhotep`/`Hypatia` 2× across 10 stops; Rome repeats `Flavius` 3× and `Crixus`/`Cassius`/`Vexillus` 2×. Adding small visual rank/helm variations or shorter 6–7 stop demo arcs would reduce repetition.

---

## 8. Replayability

- **Strengths (Confirmed):** 4 class resonances + 5 blacksmith infusions + 17 encounter modifiers + seeded RNG snapshots + 3 distinct opening campaigns + side contracts.
- **Weaknesses (Confirmed):**
  - Demo campaign has no visible Endless/Challenge modifier selector after beating Caesar unless exposed.
  - Because `ScoringEngine` flattens multipliers to `Card value × Count`, divergent deck archetypes ("broken 7-stack burn build" vs "infinite 8 chain" vs "pure Merchant bribe engine") feel less dramatically different on replay.

---

## 9. Player Experience Scorecard (Honest 1–10)

| Category | Score | Basis |
|---|---|---|
| Core Rules Clarity & Onboarding | **8.0 / 10** | Confirmed (clean *Prší* grammar, tooltips, comic flow) |
| Opening Presentation & Atmosphere | **8.5 / 10** | Visually Inspected (Chrono-Ring comic, music, minimal UI, lighting) |
| World & Environmental Identity | **7.8 / 10** | Visually Inspected (3 distinct biomes, fixed Apennines, sea, bridge, tusk clearing) |
| Encounter Rule Variety | **8.0 / 10** | Confirmed (17 modifiers, 5 objectives, standout `RANK_INVERSION_TIDE`) |
| Tactical Decision Depth | **6.0 / 10** | Confirmed + Playtest Needed (flattened scoring ceiling, small-hand forced turns) |
| AI Challenge & Personality | **4.5 / 10** | **Confirmed weak** (1-card only, naive Queen suit, missing `pravek_ua`, silent mercy) |
| Roguelike "One More Match" Hook | **5.5 / 10** | Confirmed + Playtest Needed (low multiplier fireworks, hidden map Shop loop) |
| Pacing & Match Variety | **7.0 / 10** | Confirmed (good objective cadence; minor Pompeii→Hypocaust repeat) |
| **Overall Demo Enjoyability** | **6.6 / 10** | *Strong foundation ready for a focused gameplay-depth polish pass* |

---

## 10. Top Gameplay Problems — Phase 2 Status Tracker

1. **[RESOLVED] AI cannot play multi-card combos** (`battle_table_3d.gd` + `battle_rules_engine.gd:choose_ai_play_plan()`; verified `ai_combo_rate`: `0.0% → 24.1% / 27.1% / 31.6%` in `sim_after.json`).
2. **[RESOLVED] Naive Queen suit selection (`ai_hand[0]["suit"]`)** (`choose_ai_queen_suit()`; verified `ai_queen_majority_suit_pct`: `53.8%–65.2% → 94.1%–97.6%`, plus fixed Queen action caption).
3. **[RESOLVED] Missing `"pravek_ua"` AI profile & Phase-2 rule** (added `pravek_scout`, `pravek_spear`, `pravek_elder` personalities + `P2_BONE_TALLY` in `battle_rules_engine.gd`).
4. **[PARTIALLY RESOLVED] Flattened scoring ceiling & Power Card niches** (fixed `SPEC_ERA_KRAKEN` `+4 Draw` bug, differentiated `SPEC_HEX`/`SPEC_MIDAS`/`SPEC_ORACLE`; broader multiplicative relic overhaul remains deferred pending human playtesting).
5. **[RESOLVED] Economy/Shop discoverability gap** (surfaced compact `SHOP • %d Fl` button beside `DECK` on minimal campaign HUD with gold accent when `gold >= 15 Fl`).
6. **[RESOLVED] Silent `mercy` rubber-banding & inverted `"master"` difficulty** (fixed all 8 `active_campaign_difficulty` checks — zero mercy on `classic` and `master`; `sim_after.json` now monotonic `87.8% > 81.1% > 77.8%`).
7. **[RESOLVED] Repeated rule pairs** (`RIM_06_HYPOCAUST` changed from duplicate `ASH_COUNTDOWN`/`SURVIVE_ROUNDS` to `RANK_INVERSION_TIDE`/`COMBO_CONTRACT`/`strategic`).
8. **[UNRESOLVED — NEXT PRIORITY] Classic small-hand forced-turn frequency & long `RIM_10_ROMA_BOSS` matches** (`forced_player_turn_pct` remains `59.9%–67.8%` in simulation; `RIM_10` avg `27.0` turns — evaluate after 5–10 human playtests).

---

## 11. Prioritized Recommendations

| Priority | Action | Expected Impact | Effort |
|---|---|---|---|
| **P0** | Enable **multi-card combo plays & majority-suit Queen picking** in `BattleTable3D` AI | Instantly doubles tactical tension and makes `COMBO_CONTRACT` / `CAESAR_TRIBUTE` / `PHARAOH_SEAL` feel real. | Medium (1 day) |
| **P0** | Add **`"pravek_ua"` AI profile + Prehistoric Phase-2 rule** (e.g. *Mammoth Hide* or *Bone-Carver's Tally*) | Makes the very first 10 minutes — what 100% of external testers play — feel unforgettable. | Low (0.5 day) |
| **P1** | Restore **bounded roguelike combo/rank multipliers** (e.g., `×1.25` 7-stack volley, `+15%` per relic synergy) while keeping tooltip preview crystal clear | Turns "nice combo" into "WHOA!" screenshot-worthy moments. | Medium (1 day) |
| **P1** | Add a **single subtle Shop icon pill** (next to `DECK` on globe/maps) with pulse badge when player can afford an infusion/card | Connects card-play rewards (`10` bullion, `GOLD_WAGER`) back to deckbuilding without re-cluttering the HUD. | Low (0.5 day) |
| **P2** | Swap `RIM_06_HYPOCAUST`'s rule to `RANK_INVERSION_TIDE` or `ALCHEMIST_TRANSMUTE` | Eliminates the back-to-back Pompeii→Hypocaust repetition. | Trivial (15 min) |

---

## 12. External Testing Plan (5–10 Players)

**Target Mix:** 3 casual/non-deckbuilder players, 3 *Prší*/traditional card players, 2–4 *Slay the Spire*/*Balatro* roguelike veterans.  
**Build:** Clean exported `LIALO_Demo.exe` (normal progression; NO `--dev-unlock-campaigns` for first 30 min).

### Unassisted Observation Checklist
1. **Minutes 0–2 (Comic):** Do testers watch `COMIC_GLOBAL_OPENING` through or hold ESC to skip? Do they immediately understand what happened in 2027 and notice the `Continue to Campaign` button on panel 8?
2. **Minutes 2–5 (Map & UI):** Without hints, how long does it take to launch `PRV_01_STEPPE_THRESHOLD`? Do they understand the minimal globe + `DECK`?
3. **Minutes 5–15 (Combat):** Do they discover right-click combo pairing organically? How many turns feel like "only 1 legal card, zero choice"? Do they notice/use rank abilities (`7`, `8`, `9`, `10`, `D`, `H`, `K`, `E`)?
4. **The Central Test (After defeating `PRV_03_ELDER_BOSS` or losing):** Pause the session and say *"Feel free to close it or keep playing."* Count how many **voluntarily click into Ancient Egypt or replay a duel immediately without prompting**.

### Post-Session Questions (1–10 + Open Text)
- *"When you won or lost, did you feel it was because of your decisions or luck?"*
- *"Which opponent felt the most memorable, and why?"*
- *"Did you feel tempted to play another match immediately? What would have made you hit Replay?"*
- *"Was there any screen where you felt confused about what to click next?"*
- *"Any moment that dragged, looked unfinished, or lagged on your machine?"*

---

## 13. Phase 3 Status Addendum (Lore, Presentation & World Polish)

- **Lore Canon Corrected:** Authoritative canon established in [`docs/story/LIALO_LORE_CANON.md`](../story/LIALO_LORE_CANON.md) — protagonist is native to Prehistoric Ukraine (~15,000 BC), zero pre-existing apocalypse, Time Machine built inside an eccentric mountain-top observatory-temple caused temporal glitches, motivation centered on card competition.
- **Comic & Onboarding Clarity:** Larger readable captions (`27px` + `6px` ink outline), `-0.5s` pacing polish, zero distracting `Next`/`Back` hints on fullscreen cinema slides, artwork-integrated woodcut comet & lens-arc animations (`p2`, `p4`, `p5`, `p6`), and `Continue to Campaign ▸` preserved cleanly on `p8`.
- **In-Battle Help & Controls Restored:** Repositioned `Veto Hand [V]` / `Veto Game` beneath bottom-left `YOUR TURN`, reconnected `?` button to Actions & Help drawer (`Settings & Options` inside), and fixed a **collapsed `CardGuideModal` bug** so **Section 0: How to Play — Basics & Controls** renders full-size and scrollable.
- **World Polish & Performance:** Compact map header pill, calm cubic root-locked wind, zero-collision ambient wildlife on all 3 demo eras, prehistoric waterfall headwall & road-integrated timber bridge, **Roman duplicate building elimination** (`EncounterLocation3D._build_rim_vignette()`, reducing Rome primitives `472,237 → 336,105`, `-29%`), and direct `--dev-unlock-campaigns` testing access with zero save mutation.
- **Phase 2 Gameplay Systems Unchanged & Verified:** `verify_phase2_gameplay.gd` (`50/50`), `verify_demo_reconstruction.gd` (`35/35`), `verify_era_character_audit.gd` (`202/202`), and `verify_egypt_rome_campaigns.gd` (`229/229`) all pass cleanly. Human playtesting with 5–10 external testers remains **pending**.
