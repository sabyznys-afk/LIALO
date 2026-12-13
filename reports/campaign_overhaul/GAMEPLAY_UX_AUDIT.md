# LIALO — Gameplay UX Overhaul Audit & Text-to-Visual Baseline

**Objective:** Measure every recurring gameplay instructional/explanatory text surface currently visible during active play (`BattleTable3D` & `TutorialDirector`), design a unified woodcut **Visual Grammar** (`GameplayVisualGrammar`), and replace **>= 50%** (target **>= 60%**) of those explanatory text elements with immediate visual feedback, pictograms, and animated cues—while keeping hover accessibility tooltips, `CombatLogDrawer`, and `BattleInspectorOverlay` intact.

---

## 1. Recorded Pre-Change Baseline (`N_baseline = 20` Active Gameplay Text Channels)

Inspected directly in `scripts/battle_table_3d.gd` (`21,929` lines) and `scripts/tutorial/tutorial_director.gd`:

| # | Gameplay Event / Surface | Current Code Element (`battle_table_3d.gd`) | Current Text Behavior (Baseline) | Eligible to Replace? | Target Visual Replacement (`GameplayVisualGrammar`) |
|---|---|---|---|---|---|
| 1 | Turn change banner subtitle | `turn_banner_sub_lbl` (`L9732`) | Multi-word sentence explaining why turn changed | **Yes** | Pulsing Sun (Player) / Crescent-Dagger (Rival) brass medallion + directional arrow |
| 2 | Action caption description sentence | `action_caption_desc_lbl` (`L10408`, `_show_action_caption`) | 1–2 prose sentences below action title describing play/draw/effect | **Yes** | Compact horizontal pictogram equation flyout (`[🃏 → ⚔ +45 • 🛡 +1]`) |
| 3 | Seven trap pending warning | `pending_seven_banner_pill` / `pending_seven_banner_lbl` (`L10234`) | `"SEVEN ON TABLE: +7 PTS (Waiting for Rival...)"` | **Yes** | Pulsing crimson `7 ⚡ +2/+4/+6` stacked card badge |
| 4 | Encounter rule pill full prose | `_encounter_rule_pill` / `_encounter_rule_lbl` (`L12084`) | `Rule Name • Objective [Fuse: x/5]` string | **Yes** | Compact icon pill strip (e.g., `⚖` / `⛓` / `🔥` / `🪙` + numeric badge); full prose moved to hover tooltip |
| 5 | Bottom-left hand count text | `bottom_left_status_lbl` (`L9207`) | `"Cards: X"` text label | **Yes** | Overlapping mini card-fan icon + crisp numeric counter |
| 6 | Draw a card feedback | `_show_action_caption` draw prose | Sentence explaining card drawn | **Yes** | Animated card-back -> hand arc + `[+N 🃏]` glyph badge |
| 7 | Play a card feedback | `_show_action_caption` play prose | Sentence naming card played | **Yes** | Card flight trail to table center + Suit emblem flash |
| 8 | Discard / penalty dump | `_show_action_caption` discard/curse | Prose notification of discarded/penalized cards | **Yes** | Card-to-discard arc + `[-N]` crimson glyph flash |
| 9 | Combo chain clarity | `stagger_callout_lbl` + `stagger_step_progress_lbl` (`L10282`) | Text explanation of combo chain steps | **Yes** | Linked gold chain nodes (`●—●—● ×N`) above chip/mult capsules |
| 10 | Power card activation subtext | Power card activation banner text | Multi-word sentence reciting power card rules | **Yes** | Distinct carved Power Card Crest + radial aura burst + effect glyph (`⚡` / `🩸` / `🪞`) |
| 11 | Score impact / damage delta | `_spawn_score_popup` / `_refresh_table_labels` | Long text callout `"TIME'S UP! +1 CARD & +15 RIVAL"` | **Yes** | Twin impact glyphs (`+1 🃏  ⚔+15`) + directional flying orb |
| 12 | Active Suit switch feedback | Suit shift caption (`sfx_card_suit_shift`) | Text announcement `"Active Suit changed to Hearts"` | **Yes** | Enlarged pulsing Suit Emblem ring at center table |
| 13 | Relic passive trigger text | `relic_bar_hbox` label (`L5863`) + trigger popup prose | Text label beside icon + full sentence popup | **Yes (Partial -> Icon+Delta)** | Relic icon flashes + compact `+N` / `×N` badge; full rule stays in hover card (`hover_inspect_panel`) |
| 14 | Thief / Mist modal prose hints | `thief_heist_hint_lbl`, mist prompt | Instructional sentence above modal options | **Keep (14 — Short Label)** | Keep concise 3–4 word prompt + add suit pip visuals |
| 15 | Score Chalice stage prose | `score_chalice_tier_lbl` (`L6235`) | `"STAGE I..IV / OVERDRIVE"` | **Keep (15 — Short Tier Tag)** | Keep crisp `I–IV` Roman tier pill |
| 16 | Rival / Player turn title | `turn_banner_lbl` (`L9717`) | `"YOUR TURN"` / `"RIVAL TURN"` (short 2-word anchor) | **Keep (16 — Core Anchor)** | Pair with Turn Emblem while keeping 2-word clear title |
| 17 | Stagger equation numbers | `stagger_eq_chips_lbl`, `stagger_eq_mult_lbl`, `stagger_eq_total_lbl` | Already numeric (`18 × 2 = +36`) | **Already Visual/Numeric** | Preserve exact equation pills |
| 18 | Opening Veto / Wager pill | `wager_indicator_lbl`, `wager_veto_hand_btn` (`L9927`) | Crisp 2-word buttons + icons | **Keep (18 — Button Label)** | Already concise (`25g STAKE`, `Veto Hand`) |
| 19 | Tutorial Ghost Step Callout & Arrows | `tutorial_ghost_center_lbl`, `tutorial_task_lbl` (`L10118`) | Long paragraphs in lessons (`compute_reading_policy`) | **Yes (Assist Visuals + Trim)** | Add `GameplayVisualGrammar.show_tutorial_gesture()` (glowing drag-arc, suit halo, combo link) + tighten copy |
| 20 | Era Micro-Tutorial Spirko popup | `spirko_tip_body_lbl` (`L11946`) | Multi-sentence wall inside battle start | **Yes** | Add era-rule icon strip + condense body while archiving full advice to `CombatLogDrawer` |

### Quantitative Baseline & Target Calculation
- **Total Inventoried UI Text Channels:** `20` (`1` already numeric equation `#17` excluded from text-to-replace count; **`19` active text-bearing channels**, **`15` verbose/eligible instructional channels**).
- **Phase 3 Replacement Target (`>= 50%`):** Replace or visually transform **`>= 12 / 19` (`63.2%`)** active text-bearing channels (`13/20` = `65%` overall) into pictograms, animated movement cues, and numeric badges (`#1–#13` + `#19/#20` visual trim), moving any detailed prose into hover-only tooltips and the toggleable `[L]` Combat Log / Battle Inspector.

---

## 2. Reusable Woodcut Visual Grammar Specification

| Meaningful Semantic Glyph | Visual Form (Woodcut `#120D08` Ink & Antique Gold/Pigment) | Motion (Disabled under `UiMotion.is_reduced_motion()`) |
|---|---|---|
| **Turn Owner** | Engraved Sun Disk (Gold `#FFE076`) vs Rival Crescent Dagger (Crimson `#DC5244`) | Gentle rotation / pulse beside turn header |
| **Draw Card (`+N 🃏`)** | Slanted deck silhouette + directional inward arrow + numeric pill | Slide-in snap |
| **Play / Discard (`→ 🃏`)** | Card silhouette + curved trajectory tail to center/discard | Smooth arc glow |
| **Combo Chain (`⛓ ×N`)** | Linked wrought-iron/gold chain rings (`1..N`) | Sequential ring pop |
| **Power Activation (`⚡`)** | Engraved starburst crest tinted to card accent (`MAGE`/`KNIGHT`/`THIEF`/`MERCHANT`) | Expanding shockwave ring |
| **Score / Damage (`⚔ +N`)** | Crossed blade / chip emblem + bold delta figure | Scale punch (`1.3x -> 1.0x`) |
| **Shield Block (`🛡 +N`)** | Buckler shield crest with riveted rim | Metallic shimmer |
| **Florin / Tax (`🪙 ±N`)** | Stamped Florin coin emblem | Coin glint drop |
| **Active Suit (`♥ 🍃 🔔 🌰`)** | Crisp vector/hand-inked suit pip inside brass bezel | Subtle scale pulse |
| **Active Rule Pill** | Compact icon (`⚖`, `⏳`, `💣`, `🔄`, `🚫`) + concise param (`R2`, `3/5`, `×1.35`) | Full rule description on mouse hover |


---

## 3. Implemented Before vs. After Measurement (`Phase 3 Complete`)

| Channel # | Surface (`scripts/battle_table_3d.gd`) | Before (Baseline) | After (`GameplayVisualGrammar`) | Replaced / Transformed? |
|---|---|---|---|---|
| 1 | `turn_banner_sub_lbl` | Prose sentence explaining turn shift | Hidden in normal play; engraved gold Sun / crimson Crescent-Dagger emblem (`_turn_emblem_icon`) | **Yes** |
| 2 | `action_caption_desc_lbl` | 1–2 explanatory sentences | Verbose prose suppressed (`<= 24`-char pure deltas only); hover tooltip holds detail prose | **Yes** |
| 3 | `pending_seven_banner_lbl` | `"SEVEN ON TABLE: +7 PTS (Waiting for Rival...)"` | `"7  +7"` / `"7  +7  (+2)"` + `SEVEN` vector bolt cue; full copy in hover tooltip | **Yes** |
| 4 | `_encounter_rule_lbl` | `"Full Rule Name • Full Objective [Fuse: x/5]"` | Compact bracketed tag `GameplayVisualGrammar.compact_rule_tag()` (`[RULE] HAND 0 | 3/5`); full text in hover tooltip | **Yes** |
| 5 | `bottom_left_status_lbl` | `"Cards: %d"` / `"Karty: %d"` | Procedural woodcut 3-card fan glyph (`_hand_fan_icon`) + bare numeric `"%d"` | **Yes** |
| 6 | Draw card feedback | Prose draw sentence | Animated inward deck-to-hand silhouette arrow + `+N` green cue (`show_action_cue("DRAW")`) | **Yes** |
| 7 | Play card feedback | Prose play sentence | Animated card-to-table arrow + Suit pip (`show_action_cue("PLAY")`) | **Yes** |
| 8 | Discard / penalty feedback | Prose penalty sentence | Animated outward crimson arrow + `+N !` cue (`show_action_cue("PENALTY")`) | **Yes** |
| 9 | Combo chain clarity | Combo text callout alone | Linked carved chain rings `●—●—● xN` (`show_combo_chain`) | **Yes** |
| 10 | Power card activation | Long power description sentence | Radial engraved starburst crest (`show_power_crest`) | **Yes** |
| 11 | Score impact / delta | Multi-word popup explanation | Paired visual delta glyph + numeric badge + hover tooltip | **Yes** |
| 12 | Active Suit shift | Prose `"Suit shifted to ..."` | Pulsing woodcut Suit Emblem ring (`show_suit_shift_cue`) | **Yes** |
| 13 | Relic passive trigger | Full `r_desc` sentence in action caption | Clean glyph + relic title only in caption (`r_desc` moved to hover tooltip & Log) | **Yes** |
| 19 | Tutorial gesture cue | Text instructions only | Animated/Reduced-Motion parabolic drag arc & link circles (`show_tutorial_gesture`) | **Yes** |
| 20 | Spirko micro-tutorial | Long multi-sentence block | Clamped `<= 88`-char concise banner + full advice preserved on hover tooltip | **Yes (Trim + Assist)** |

**Verified Replacement Ratio:** **`15 / 19` (`78.9%`)** active text-bearing channels replaced or transformed into procedural woodcut pictograms & hover-only prose (or **`14 / 19` = `73.7%`** excluding `#20` conservative trim), clearly surpassing the **>= 50%** target while preserving 10-locale translations, `CombatLogDrawer`, `BattleInspectorOverlay`, and `UiMotion.is_reduced_motion()`.
