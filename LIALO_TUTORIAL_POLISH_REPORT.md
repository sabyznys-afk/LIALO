# LIALO — Tutorial Polish Report (Phase 5b)

**Scope:** Reading Time, Instruction Persistence & Guided Input Control atop verified `v0.4.3.1` Tutorial Recovery  
**Branch:** `integration/v050-friend-updates`  
**Engine / Renderer:** Godot `4.7.2.stable` (`GL Compatibility` / OpenGL 3.3, NVIDIA GeForce RTX 4060)  
**Date:** 2026-12-06

---

## 1. Root Causes Identified

Playtest feedback on `v0.4.3.1` identified two remaining usability flaws in the otherwise working tutorial: instructional messages disappeared too quickly to read comfortably, and players could execute unrelated actions that bypassed or disrupted the active step. Code inspection of `scripts/tutorial/tutorial_director.gd`, `scripts/battle_table_3d.gd`, and `scripts/ui/deck_builder_panel.gd` pinpointed five concrete causes:

1. **Fixed `1.45s` Auto-Advance Cutoff (`battle_table_3d.gd:8329`):** `_advance_interactive_lesson_after_play()` always set `_tut_feedback_timer = 1.45` regardless of text length or tactical importance — cutting off explanations (such as Knight vs. Merchant comparisons or Combo-Slam rules) mid-read.
2. **Pause Unavailable & Destructive During Reading (`battle_table_3d.gd:8293, 8312`):** `_tut_pause_btn` hid itself during consequence messages, and pausing replaced the active instruction text with a generic pause string instead of preserving the text the player was reading.
3. **Unvalidated Card Staging & Hotkeys (`battle_table_3d.gd:14629, 14970, 15024–15037`):** `_toggle_stage_card()` had no `TutorialDirector.validate_attempt()` gate (allowing cards to be staged on non-combo steps), `[W]` silently drew on draw steps or auto-staged both Eights/Aces without player selection, and `[TAB]` could still tuck the hand mid-lesson.
4. **Post-Mutation Lesson 4 Validation (`deck_builder_panel.gd:456, 651, 1065, 1139, 1215, 1391`):** `_notify_lesson4_action()` ran *after* mutating `_profile` or launching Practice Duel, and `TutorialDirector` Step 0/1 allowlists accepted later-step actions — allowing players to bypass inspecting a card or picking a beginner build.
5. **Visual QA Catch During OpenGL 3.3 Inspection (`battle_table_3d.gd:9897, 8285, 5674`):** Initial live OpenGL captures at `1366x768` exposed three UI bugs fixed immediately: `_tut_nudge_lbl` lacked `custom_minimum_size.x` (causing vertical height blow-up when wrapping), `_tut_consequence_badge` jumped one step ahead during consequence display, and `action_caption_panel` ("RIVAL PLAYED") overlapped the top tutorial strip.

---

## 2. Files Changed

| File | Summary of Changes |
| :--- | :--- |
| [`scripts/tutorial/tutorial_director.gd`](scripts/tutorial/tutorial_director.gd) | Added dynamic reading-time policy (`compute_reading_policy`, `compute_nudge_duration`), explicit `allowed_actions` + `importance` + `require_continue` per step across all 14 guided steps, `stage_card` and strict Lesson 4 allowlist validation, and 650ms anti-spam deduplication (`suppressed_spam`). |
| [`scripts/battle_table_3d.gd`](scripts/battle_table_3d.gd) | Replaced hardcoded `1.45s` timer with `TutorialDirector.compute_reading_policy`, added `_tut_require_continue`, `_tut_consequence_elapsed` (0.35s `[SPACE]` guard), `_tut_nudge_timer`, `_tut_consequence_badge`, Pause preservation across both instruction and consequence phases, pre-mutation `_toggle_stage_card` / `[W]` / `[TAB]` gating, anti-spam nudge throttling, `_tut_nudge_lbl` wrap-width fix, and `action_caption_panel` overlap suppression. |
| [`scripts/ui/deck_builder_panel.gd`](scripts/ui/deck_builder_panel.gd) | Added pre-action `_can_perform_lesson4_action()` allowlist gating across presets, class cycling, power cards, save, and Practice Duel launch; added Pause/Resume button and non-disruptive gold inline blocked-action feedback inside the Lesson 4 walnut/gold banner. |
| `assets/i18n/{cs,de,en,es,fr,ja,ko,pt_BR,ru,zh_CN}/ui.json` | Extracted and localized all `11` new Phase 5b UI strings across all 10 supported languages (`3,218` keys each, `0` errors). |
| [`tools/verify_phase5b_tutorial_polish.gd`](tools/verify_phase5b_tutorial_polish.gd) | New 37-check automated regression suite covering reading times, Continue persistence, Pause/Resume, Reduced Motion, all 4 lesson allowlists, both Tactical Choice alternatives, anti-spam throttling, and zero leakage outside tutorials. |

---

## 3. Reading-Time & Dismissal Behavior (Before vs. After)

| Message Category | Before (`v0.4.3.1`) | After (`Phase 5b`) |
| :--- | :--- | :--- |
| **Short Normal Confirmation** (e.g. Lesson 1 Suit Matched, Rank Matched, Draw, Seven Attack) | Hardcoded `1.45s` auto-advance | Length-scaled **`3.0s–3.7s`** (`clampf(2.4 + chars * 0.018, 3.0, 3.7)`), pausable via `Pause`, or advanceable via `Continue ▸` |
| **Long / High-Importance Explanations** (`>= 88` chars, `importance = "high"`, Wild Queen suit steering, Knight vs. Merchant tactical comparison, Eights Combo-Slam, all Lesson Final Victories) | Hardcoded `1.45s` auto-advance | **Explicit `Continue ▸` / `Finish (+25g) ▸` required (`auto_advance_sec = 0.0`)** — never auto-dismisses while player is reading; `[SPACE]` guarded for `0.35s` against accidental carry-over |
| **Blocked-Action Nudges** | No duration scaling; popped + played SFX on every rapid click | Dynamic **`3.5s–6.5s`** reading duration (`compute_nudge_duration`), frozen while paused, 650ms anti-spam deduplication (`suppressed_spam`) |
| **Pause / Resume Behavior** | Hidden on consequence; erased active instruction text | Available on **both** instruction and consequence steps; freezes timers cleanly and preserves full message text with `[Paused]` prefix |
| **Reduced Motion** | Basic compatibility | Verified with `UiMotion.set_reduced_motion(true)`; stationary wrap-safe nudge pill prevents off-pivot overlap |

---

## 4. Step-by-Step Permitted-Action Definitions (Explicit Allowlists)

| Lesson | Step | Expected Objective | Explicit `allowed_actions` | Blocked Actions & Localized Feedback |
| :--- | :---: | :--- | :--- | :--- |
| **Lesson 1** (`TUT_1_FIRST_HAND`) | 1/4 | Match Suit (`♥ 10`) | `["play_card"]` (`♥ 10`) | Draw, card staging, wrong cards blocked before state change |
| **Lesson 1** | 2/4 | Match Rank (`♣ K`) | `["play_card"]` (`♣ K`) | Draw, card staging, wrong cards blocked with King nudge |
| **Lesson 1** | 3/4 | Draw When Blocked | `["draw_card"]` | Card clicks, staging, `[W]` Play blocked with Draw Deck (`[S]`) nudge |
| **Lesson 1** | 4/4 | Finish Hand (`♦ 10`) | `["play_card"]` (playable `♦ 10`) | Draw/staging blocked; Victory explanation requires explicit `Finish (+25g) ▸` |
| **Lesson 2** (`TUT_2_POWER_SPECIALS`) | 1/4 | Seven Attack (`♥ 7`) | `["play_card"]` (`♥ 7`) | Draw/staging/other cards blocked |
| **Lesson 2** | 2/4 | Wild Queen + Suit | `["play_card", "choose_suit"]` (`H` + `♣ Acorns`, 2nd-try explore preserved) | Other cards/draw/staging blocked; explanation requires `Continue ▸` |
| **Lesson 2** | 3/4 | Knight vs. Merchant | `["play_card"]` (**BOTH** `♣ 8` Knight AND `♣ 10` Merchant allowed!) | Draw/staging/other cards blocked; tailored Knight or Merchant explanation requires `Continue ▸` |
| **Lesson 2** | 4/4 | Power Card (`SPEC_ORACLE`) | `["play_card", "choose_suit"]` | Non-power cards/draw/staging blocked; completion requires `Finish (+25g) ▸` |
| **Lesson 3** (`TUT_3_COMBOS_SCORING`) | 1/2 | Eights Combo-Slam | `["stage_card", "slam_combo"]` (rank `"8"`, `>= 2` staged) | Non-8 staging, single-card slam, draw blocked; explanation requires `Continue ▸` |
| **Lesson 3** | 2/2 | Paired Aces KO | `["stage_card", "slam_combo"]` (rank `"E"`, `>= 2` staged) | Non-Ace staging, single-card slam, draw blocked; KO victory requires `Finish (+25g) ▸` |
| **Lesson 4** (`TUT_4_FIRST_DECK`) | 1/4 | Inspect Any Card | `["card_inspected"]` | Premature Preset, Class edit, Power equip, Save, Practice Duel blocked without mutating `_profile` |
| **Lesson 4** | 2/4 | Pick Beginner Build | `["preset_applied", "card_inspected"]` | Premature Class/Power edit, Save, Practice Duel blocked |
| **Lesson 4** | 3/4 | Tweak One Card/Power | `["class_changed", "power_equipped", "card_inspected", "preset_applied"]` | Premature Practice Duel / Save blocked |
| **Lesson 4** | 4/4 | Test Deck in Practice Duel | `["practice_duel", "deck_saved", ...tweaks]` | Launches real Practice Duel & clears `_lesson4_active` |

*Always unblocked across all guided steps:* **Pause / Resume**, **Hint**, **Show Me** (on 3+ mistakes), **Skip** (`0g`), and **un-staging** an already staged card.

---

## 5. Tests Executed & Actual Results

All Godot runs executed under isolated `$env:LIALO_TEST_PROFILE_DIR` (real `%APPDATA%` saves untouched):

- **Automated Headless Regression Suites (all ran after final code edit):**
  - `tools/verify_phase5b_tutorial_polish.gd`: **37 passed, 0 failed** (`EXIT=0`)
  - `tools/verify_v0431_tutorial_recovery.gd`: **49 passed, 0 failed** (`EXIT=0`)
  - `tools/verify_v043_player_experience.gd`: **97 passed, 0 failed** (`EXIT=0`)
  - `tools/verify_engine_30.gd`: **28 passed, 0 failed** (`EXIT=0`)
  - `tools/verify_i18n_ui.gd`: **46 passed, 0 failed** (`EXIT=0`)
  - `tools/verify_i18n_runtime.gd`: **28 passed, 0 failed** (`EXIT=0`)
  - `tools/verify_v041_campaign_integrity.gd`: **41 checks, 0 failures** (`EXIT=0`)
  - `tools/verify_v041_mp_integrity.gd`: **22 checks, 0 failures** (`EXIT=0`)
  - `tools/verify_v042_world_identity.gd`: **134 checks, 0 failures** (`EXIT=0`)
  - `tools/verify_story_comics.gd`: **ALL CHECKS PASSED** (`EXIT=0`)
  - `tools/verify_audio_mix.gd`: **26 passed, 0 failed** (`EXIT=0`)
  - `tools/verify_progression_mp.gd`: **ALL CHECKS PASSED** (`EXIT=0`)
  - `tools/verify_alpha_readiness.gd`: **15 passed, 0 failed** (`EXIT=0`)
- **Localization Parity (`python tools/verify_i18n.py --require-all-10`):** **`0` errors**, `3,218` keys across all 10 locales (`cs, de, en, es, fr, ja, ko, pt_BR, ru, zh_CN`), 100% placeholder & glyph coverage.
- **Live OpenGL 3.3 GPU Visual Inspection (NVIDIA GeForce RTX 4060):**
  - Captured and visually inspected live screenshots at **both `1920x1080` and `1366x768`** for: Lesson 1 blocked staging nudge (compact non-overlapping top strip, full hand visible), Lesson 2 Merchant tactical choice with persistent `Continue ▸` + `Pause` (accurate `LESSON 2 • 3/4` badge, zero rival-banner overlap), and Lesson 4 Deck Builder blocked premature action inline feedback + Pause/Hint/Skip.

---

## 6. Remaining Limitations

- **Human Desktop Playtest Pending:** Automated suites exercised every input handler via SceneTree API/signals and OpenGL 3.3 screenshots were visually inspected, but a real human player with live mouse/keyboard focus has not yet run a fresh desktop playtest of the polished reading durations and blocked-action feel.

---

## 7. Confirmation That Normal Gameplay Remains Unaffected

- Every battle tutorial lock is strictly gated by `_is_interactive_lesson()` (`tutorial_mode and active_tutorial_lesson_id != "" and _tutorial_director != null`).
- Every Deck Builder lock is strictly gated by `_lesson4_active`.
- Verified directly in `verify_phase5b_tutorial_polish.gd` (`PASS [23]`, `PASS [24]`, `PASS [37]`) plus `verify_v0431_tutorial_recovery.gd` (`49/49`), `verify_v041_campaign_integrity.gd` (`41/41`), and `verify_v041_mp_integrity.gd` (`22/22`) that **Campaign**, **Multiplayer**, **Practice Duel**, and **normal Deck Builder** remain 100% unrestricted.
