# LIALO — Canonical Gameplay UX Overhaul Audit & Text-to-Visual Metric

**Methodology Standard (Single Unified Denominator Across All Docs & Tests):**
- **What counts as one UI channel:** One distinct recurring HUD panel, banner, pill, or overlay element visible during active duel or tutorial play in `scripts/battle_table_3d.gd`. *(Multi-trigger dispatch functions such as `_show_action_caption` count **once** as their owning HUD channel—never double-counted per trigger type.)*
- **Eligible text vs. Excluded:** Any channel rendering prose, instructional sentences, or labeled status prefixes counts as **eligible text (`N_eligible = 15`)**. Purely numeric equation displays (`#16 stagger_eq_*`: `18 x 2 = +36`) are **excluded** from the text-to-replace denominator.
- **Definitions:**
  - **Replaced (`R`)**: Explanatory prose removed/hidden from the primary HUD surface and replaced by procedural woodcut pictograms (`GameplayVisualGrammar`) or bare symbolic glyphs/numbers, with prose relegated solely to optional mouse hover tooltips or `[L]` Combat Log.
  - **Visually Transformed (`V`)**: Animated visual communication added directly on top of a condensed prompt/label (e.g. directional drag-arc gesture + tight prompt).
  - **Shortened Only (`S`)**: Text shortened without a pictogram replacement (counts as shortened, NOT replaced).
  - **Kept (`K`)**: Concise 1–3 word anchors intentionally retained for clarity and localization accessibility.

---

## 1. Canonical 16-Surface Battle & Tutorial Inventory (`15` Eligible Text-Bearing Channels)

| # | Distinct HUD Surface (`scripts/battle_table_3d.gd`) | Baseline Behavior | Pre-Merge Repair Classification | Post-Implementation Behavior (`GameplayVisualGrammar`) |
|---|---|---|---|---|
| 1 | `turn_banner_sub_lbl` (turn shift subtitle) | Multi-word sentence explaining turn change | **Replaced (`R`)** | Hidden in normal play; engraved Gold Sun / Crimson Crescent emblem (`_turn_emblem_icon`) |
| 2 | `action_caption_desc_lbl` (`_show_action_caption`) | 1–2 explanatory sentences covering draw/play/penalty/suit/score triggers | **Replaced (`R`)** | Prose suppressed (`tooltip_text`-only); top-center vector icon strip (`DRAW`/`PLAY`/`PENALTY`/`SEVEN`) |
| 3 | `pending_seven_banner_lbl` (Seven threat warning) | `"SEVEN ON TABLE: +7 PTS (Waiting for Rival...)"` | **Replaced (`R`)** | Symbolic counter `"7  +7"` + bolt icon cue; full explanation on hover tooltip |
| 4 | `_encounter_rule_lbl` (encounter modifier pill) | `"Full Rule Name • Full Objective [Fuse: x/5]"` | **Replaced (`R`)** | Compact bracketed tag `compact_rule_tag()` (`[POWDER] x2 \| 3/5`); full rule text in hover tooltip |
| 5 | `bottom_left_status_lbl` (hand count badge) | `"Cards: %d"` / `"Karty: %d"` text prefix | **Replaced (`R`)** | Woodcut 3-card fan vector icon (`_hand_fan_icon`) + bare numeric `"%d"` |
| 6 | `stagger_callout_*` / combo chain indicator | Prose explaining chain multipliers | **Replaced (`R`)** | Linked gold chain ring nodes `●—●—● xN` (`show_combo_chain`) |
| 7 | Power Card activation callout banner | Multi-word power rule prose | **Replaced (`R`)** | Radial starburst crest emblem (`show_power_crest`) + brief class title |
| 8 | Center active-suit shift indicator | Prose `"Active Suit changed to ..."` | **Replaced (`R`)** | Pulsing center suit pip bezel ring (`show_suit_shift_cue`) |
| 9 | Relic trigger caption subtext (`_pulse_relic_trigger`) | Full `r_desc` sentence printed in HUD banner | **Replaced (`R`)** | Empty `detail_txt` in HUD (`r_desc` moved to hover tooltip & Combat Log) + visual aura pulse |
| 10 | Tutorial Ghost callout (`tutorial_ghost_center_lbl`) | Text instructions without table motion guides | **Visually Transformed (`V`)** | Parabolic card-drag arc & stack link rings (`show_tutorial_gesture`) paired with concise copy |
| 11 | Spirko Era Micro-Tutorial (`spirko_tip_body_lbl`) | Long multi-sentence tip modal at duel start | **Shortened Only (`S`)** | Clamped `<= 88`-char sentence (`tooltip_text` keeps full tip) — **excluded from R+V count** |
| 12 | `turn_banner_lbl` (turn anchor header) | `"YOUR TURN"` / `"RIVAL TURN"` (2 words) | **Kept (`K`)** | Preserved 2-word anchor alongside Turn Emblem |
| 13 | `score_chalice_tier_lbl` | Crisp `"I–IV"` / `"OVERDRIVE"` tier tag | **Kept (`K`)** | Preserved concise Roman tier label |
| 14 | Thief / Mist modal short prompts | Concise 3–4 word modal title | **Kept (`K`)** | Preserved short accessibility prompt |
| 15 | `wager_indicator_lbl` / `wager_veto_hand_btn` | Crisp `"25g STAKE"`, `"Veto Hand"` buttons | **Kept (`K`)** | Preserved concise interactive button labels |
| 16 | `stagger_eq_chips_lbl` / `mult` / `total` | Numeric `18 × 2 = +36` | **Excluded (Numeric)** | Excluded from `N_eligible = 15` denominator |

---

## 2. Canonical Summary Result (`10 / 15 = 66.7%`)

- **Eligible Text-Bearing HUD Channels (`N_eligible`):** **`15`**
- **Replaced into Pictograms / Hover Tooltips (`R`):** **`9 / 15` (`60.0%`)** (`#1–#9`)
- **Replaced + Visually Transformed (`R + V`):** **`10 / 15` (`66.7%`)** (`#1–#10`) — passes the **`>= 50%`** requirement even strictly counting `R` alone (`60.0%`).
- **Shortened Only (`S`, not counted as visual replacement):** **`1 / 15`** (`#11`)
- **Kept Concise Labels (`K`):** **`4 / 15`** (`#12–#15`)
- **Excluded Numeric Surface:** **`1`** (`#16`)
- **Preservation:** All 10 locales (`LialoI18n`), hover tooltips, `CombatLogDrawer`, `BattleInspectorOverlay`, and `UiMotion.is_reduced_motion()` remain intact.
