---
name: ux-tutorial-and-onboarding
description: Designs and polishes LIALO's interactive 4-lesson Tutorial Academy and first-time player flow using Show-Try-Short-Feedback principles, reading-time safety, and step-aware guided input.
---

# UX, Tutorial & Onboarding

## When to Use
- Maintaining or polishing **Lessons 1–4** (`TUT_1_FIRST_HAND`, `TUT_2_POWER_SPECIALS`, `TUT_3_COMBOS_SCORING`, `TUT_4_FIRST_DECK`), `PRACTICE_DUEL`, first-time HUD density, or **Phase 5b Tutorial Polish**.

## When NOT to Use
- Modifying normal campaign rules, multiplayer lobbies, or core Deck Builder economy formulas.

## LIALO Context & Key Files
- State & validation: `scripts/tutorial/tutorial_director.gd`
- Academy & table hooks: `scripts/ui/tutorial_academy_modal.gd`, `scripts/battle_table_3d.gd` (`_is_interactive_lesson`, `_sync_interactive_lesson_hud`, `_tut_feedback_timer`, `_on_tut_demo_pressed`), `scripts/ui/deck_builder_panel.gd`, `scripts/downpour_root.gd`
- Verification baseline: `LIALO_TUTORIAL_RECOVERY_REPORT.md`, `tools/verify_v0431_tutorial_recovery.gd`

## Workflow
1. **Apply Core Philosophy (`v0.4.3.1`+):** **SHOW -> LET THE PLAYER TRY -> GIVE SHORT FEEDBACK -> CONTINUE PLAYING**. Never replace active play with multi-paragraph modals or typewriter walls.
2. **Protect Reading Time (Phase 5b Focus):** Ensure instructional messages & consequence feedback never disappear prematurely; scale display duration by text length/importance or require explicit `Continue` for longer explanations, preserving timer/state across `Pause` and `Resume`.
3. **Enforce Step-Aware Allowlists Safely:** Define permitted actions per lesson step in `TutorialDirector` BEFORE mutating state — always allowing approved alternatives (e.g., Knight `♣ 8` and Merchant `♣ 10`, Wild Queen exploration, combo staging). Reject unrelated moves cleanly with anti-spam localized nudges while leaving hand/table state untouched.
4. **Preserve Non-Tutorial Freedom:** Guard all tutorial locks behind `_is_interactive_lesson()` / `tutorial_mode` so normal Campaign, Multiplayer, and `PRACTICE_DUEL` stay completely unrestricted.
5. **Keep Controls Working:** Preserve `Hint`, `Pause`/`Resume`, 3rd-mistake `Show Me`, and `Skip` (`0g` unearned-reward guard).

## Decision Criteria & Quality Checklist
- [ ] All 4 lessons playable start-to-finish on a clean profile (`+25 Fl` once each; Skip gives `0 Fl`).
- [ ] Compact walnut/gold top strip (`MOUSE_FILTER_PASS`, `<= 470px`) readable at `1920×1080` and `1366×768`.
- [ ] Zero input deadlocks, Suit Modal stalls, or `victory_summary_overlay` hijacks.

## Verification & Expected Output
- Run `verify_v0431_tutorial_recovery.gd`, `verify_v043_player_experience.gd`, `tools/verify_i18n.py --require-all-10`, plus OpenGL 3.3 screenshots at `1920×1080` and `1366×768`.
