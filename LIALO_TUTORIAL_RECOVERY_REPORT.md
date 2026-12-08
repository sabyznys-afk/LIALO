# LIALO v0.4.3.1 — Tutorial Recovery & Complete Learning Experience Report

**Version:** `Chronicles Expansion v0.4.3.1`  
**Branch:** `fix/v0.4.3.1-tutorial-recovery` (branched off `main` / preserved `v0.4.3` baseline)  
**Target Build:** `build/windows/v0.4.3.1/LIALO.exe` (`544,831,896 bytes` / ~`519.6 MiB`)

---

## 1. Root Cause Analysis — Why the `v0.4.3` Tutorial Blocked Gameplay

Player feedback on `v0.4.3` identified two P0 defects: the tutorial did not let players play cards cleanly, and onboarding felt like reading a stack of modal text windows. Investigation of `scripts/battle_table_3d.gd`, `scripts/ui/tutorial_academy_modal.gd`, `scripts/tutorial/tutorial_director.gd`, `scripts/ui/deck_builder_panel.gd`, and `scripts/downpour_root.gd` uncovered four interconnected root causes:

1. **Legacy `tutorial_step = 0` Close-Up & Input Lock (`scripts/battle_table_3d.gd`):**
   - `start_3d_battle()` initialized `tutorial_step = 0` even when `req_lesson` was `"TUT_1_FIRST_HAND"`, `"TUT_2_POWER_SPECIALS"`, or `"TUT_3_COMBOS_SCORING"`.
   - Every legacy `if tutorial_mode and tutorial_step == 0` guard activated simultaneously: trapping the camera in Theodoric close-up (`is_ghost_closeup`), forcing `player_hand_anchor` into `HAND_POS_TUCKED`, swallowing `[SPACE]`/`[W]`/`[E]` and card clicks, hiding `quick_action_bar`, and anchoring a large `620px` `MOUSE_FILTER_STOP` bottom dialog panel.
2. **Legacy `tutorial_step` Effect & Win-Condition Clamps (`scripts/battle_table_3d.gd`):**
   - Legacy tutorial step guards blocked Knight Shield charges, Merchant bonus gold, and Power Card side effects below `tutorial_step >= 3`, blocked Ace HP strikes below `tutorial_step >= 5`, kept `ai_hp >= 1`, clamped `player_score < target_score - 10`, and let final-step Ace knockouts fall through into campaign `victory_summary_overlay`.
   - Additionally, `_score_fx_bolts` in `_update_combo_hud()` appended bolt dicts without a `pts` key (`SCRIPT ERROR` at `battle_table_3d.gd:6182` during combo slams), and `_sync_peek_ui_visibility()` cleared `draw_deck_beacon.visible` on freshly dealt interactive draw steps.
3. **Fade-Out Input Interception (`scripts/ui/tutorial_academy_modal.gd`):**
   - `TutorialAcademyModal.close_modal()` left `_root.mouse_filter = Control.MOUSE_FILTER_STOP` active throughout the close transition. Setting `_root.mouse_filter = Control.MOUSE_FILTER_IGNORE` immediately on close unblocks clicks reliably.
4. **Practice Duel & Lesson 4 Leakage (`scripts/downpour_root.gd`, `scripts/ui/deck_builder_panel.gd`):**
   - `PRACTICE_DUEL` called `_build_roguelite_loadout_for_era(era, false, 0)`, injecting Stage 0 Egypt's `NILE_FLOOD_CYCLE` modifier instead of a clean Theodoric test encounter.
   - `DeckBuilderPanel._skip_interactive_tutorial()` previously emitted `tutorial_completed` on skip (granting unearned completion), used bright cyan styling clashing with walnut/parchment/gold chrome, and bypassed the intended `inspect -> preset -> customize -> Practice Duel` progression.

---

## 2. Complete Redesign — Show -> Try -> Short Feedback -> Continue Playing

All four progressive lessons and the Practice Duel now follow a compact, action-first loop:

### Core Interaction Unblocking (`scripts/battle_table_3d.gd`)
- Introduced `_is_interactive_lesson()` and `_is_legacy_tutorial_intro_lock()` helpers to cleanly isolate interactive lessons (`TUT_1_FIRST_HAND`, `TUT_2_POWER_SPECIALS`, `TUT_3_COMBOS_SCORING`) from legacy `tutorial_step` locks (`tutorial_step = 2` on launch, raised hand `HAND_POS_UP`, normal seated camera, HP and score clamps removed).
- Card clicks, drags, `[W]` quick play, `[S]` / `[D]` / Draw Deck clicks, `[E]` / `Shift+Click` / multi-click combo staging, Slam Combo execution, Suit Modal choices, and `quick_action_bar` (`Play [W]` / `Draw [S]`, with distracting `VIEW TABLE` hidden in Lessons 1–3) are all live from frame 1 after the brief entrance tween.
- Added `var _opp_char_id: String = "theodoric"` so Practice Duel and Tutorial opponent identity is directly inspectable alongside the `OppWoodcut3D_theodoric` node.
- Added clean final-step KO and empty-hand win handling in `_check_win_or_redeal()` so Paired Aces knockouts transition straight into short victory feedback + `tutorial_lesson_completed` (`+25g`) without triggering campaign `victory_summary_overlay`.

### Minimal Contextual Top Strip & Adaptive Support
- Replaced blocking dialog boxes with a `470px` top-center contextual strip (`offset_top = 56.0`, `MOUSE_FILTER_PASS`, no typewriter delay, no quill animation, no redundant task sub-pill) rendered over dark walnut & gold chrome.
- Brief 1-line green consequence banners (`_tut_pending_consequence_text`) display what just happened and auto-advance smoothly after `1.45s` via `_tut_feedback_timer` (or immediately via `Next ▸` / `Finish (+25g) ▸` / `[SPACE]`).
- **Adaptive Mistake Handling (`TutorialDirector.validate_attempt`):**
  1. Mistake 1: Gentle non-blocking nudge explaining what fits right now.
  2. Mistake 2: Automatically reveals the contextual `Hint` line inside the top strip.
  3. Mistake 3+: Unlocks the optional `Show Me` (`_on_tut_demo_pressed()`) button so stuck players can watch the exact valid move executed cleanly.
- Includes `Pause` / `Resume` and `Skip` (exits cleanly with `0g` reward, preserving replayability).

---

## 3. Redesigned Four Lessons + Real Deck Practice Duel

| Lesson | Scope | Steps | Verification Highlights |
| :--- | :--- | :---: | :--- |
| **1. Learn to Play** (`TUT_1_FIRST_HAND`) | Match Suit (`♥ 10`), Match Rank (`♣ K` switching to `♣ Acorns`), Draw when blocked (`Draw Deck` / `[S]`), Finish Hand (`♦ 10` to reach 40 pts) | 4 | Immediate raised hand, Draw Deck beacon lighting, opponent turn responses, `+25g` completion |
| **2. Special Cards** (`TUT_2_POWER_SPECIALS`) | Seven Attack (`♥ 7` forces +2), Wild Queen (`♥ H` suit steering with flexible 2nd-try exploration), Tactical Choice (`♣ 8` Knight Shield vs `♣ 10` Merchant Gold), Power Card (`SPEC_ORACLE`) | 4 | Heart HP displays enabled, Knight Shield charge & Merchant gold unblocked, Suit Modal nudge + exploration verified |
| **3. Combos & Slams** (`TUT_3_COMBOS_SCORING`) | Stage & Slam Two Eights (`8 × 2`), Paired Aces Knockout (`♥ E + ♣ E` dropping Rival HP to `0`) | 2 | Combo HUD active, bolt VFX crash fixed, KO resolves without campaign overlay hijack |
| **4. Build Your First Deck** (`TUT_4_FIRST_DECK`) | Inside `DeckBuilderPanel`: Inspect Any Card (`from_user` gated) -> Pick Beginner Build -> Tweak Class / Power Card -> `⚔ Test Deck in Practice Duel` | 4 | Dark walnut + muted gold banner, skip reward exploit removed, clean Practice Duel (`target_score = 45`, Theodoric seated, zero Nile Flood, custom cards live) |

---

## 4. Localization (10 Languages, 100% Parity)

- Extracted all strings via `tools/extract_i18n.py` (`3,207` unique `EN`/`CS` keys across `ui`, `catalog`, `story`).
- Translated all `119` new `ui` keys and `1` `catalog` key cleanly across `de`, `es`, `fr`, `ja`, `ko`, `pt_BR`, `ru`, and `zh_CN` with preserved format placeholders and bundled-font-safe symbols (zero unsupported emojis).
- Verified with `python "tools/verify_i18n.py" --require-all-10`: **`0` errors, 100% key/placeholder parity and glyph coverage across all 10 locales**.

---

## 5. Verification, OpenGL 3.3 GPU Inspection & Release Packaging

All Godot checks ran under isolated `$env:LIALO_TEST_PROFILE_DIR` so personal user saves in `%APPDATA%\Godot\app_userdata\LIALO — Fujira Studios\` remained untouched (`lialo_profile.cfg` and `lialo_options.cfg` last modified before test runs, `2026-12-06 18:26:55` / `18:27:41`).

### Automated Test Results
- `tools/verify_v0431_tutorial_recovery.gd`: **49 passed, 0 failed** (`VERIFY_V0431_TUTORIAL_RECOVERY_ALL_PASSED`)
- `tools/verify_v043_player_experience.gd`: **97 passed, 0 failed**
- `tools/verify_alpha_readiness.gd`: **15 passed, 0 failed**
- `tools/verify_engine_30.gd`: **28 passed, 0 failed**
- `tools/verify_i18n_ui.gd`: **46 passed, 0 failed**
- `tools/verify_i18n_runtime.gd`: **28 passed, 0 failed**
- `tools/verify_audio_mix.gd`: **26 passed, 0 failed**
- `tools/verify_progression_mp.gd`: **ALL CHECKS PASSED** (`OK 1`–`OK 13`)
- `tools/verify_v041_campaign_integrity.gd`: **41 checks, 0 failures**
- `tools/verify_v041_mp_integrity.gd`: **22 checks, 0 failures**
- `tools/verify_v042_world_identity.gd`: **134 checks, 0 failures**
- `tools/verify_story_comics.gd`: **ALL CHECKS PASSED**
- `tools/verify_power_25d_p2b.gd`: **ALL 15/15 TRUE-3D POWER CARDS VERIFIED**

### Live OpenGL 3.3 GPU Visual QA (NVIDIA GeForce RTX 4060)
Rendered and inspected screenshots at both **`1920x1080`** and **`1366x768`**:
- Lessons 1, 2, 3: Confirmed raised player hand cards, single-target card borders & arrows, Heart HP displays, Combo HUD staging (`8 × 2 = +16 [W]`), and unobtrusive top contextual strip.
- Lesson 4 Deck Builder (`1920x1080` and `1366x768`): Confirmed walnut/gold Lesson 4 banner, card guide sync, `✓ Valid` indicator, and `⚔ Test Deck in Practice Duel` visibility with zero overflow or clipping.
- Practice Duel: Confirmed Theodoric opponent seating, `45`-pt goal, and zero Egypt modifier leakage.

### Human Playtest Environment Note
- This automated environment runs in a background Windows session without active interactive desktop window focus, so live OS hardware mouse/keyboard input cannot be delivered to a foreground desktop window here. Every input path (`_handle_card_click_or_drop`, `_try_quick_draw_action`, `_launch_staged_stack`, `suit_modal` buttons, Pause/Resume/Skip/Show Me, and Deck Builder triggers) was exercised directly via SceneTree API/signal simulation and visually inspected in OpenGL 3.3; final human feel-testing should use [LIALO_TUTORIAL_PLAYTEST_GUIDE.md](file:///d:/downpour-godot/LIALO_TUTORIAL_PLAYTEST_GUIDE.md).

### Export & Smoke Launch
- Exported via Godot `4.7.2.stable` `--export-release "Windows Desktop"` to [build/windows/v0.4.3.1/LIALO.exe](file:///d:/downpour-godot/build/windows/v0.4.3.1/LIALO.exe) (`544,831,896 bytes`).
- 10-second live OpenGL 3.3 smoke launch (`--rendering-driver opengl3`): process remained responsive (`SMOKE_EXITED=False`, `RESPONDING=True`, `WorkingSet64` ~`575 MB`, `STDERR_LINES=0`).
- Preserved legacy release EXEs (`v0.4.0`, `v0.4.1`, `v0.4.2`, `v0.4.3`) alongside `v0.4.3.1`.
