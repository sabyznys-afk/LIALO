---
name: godot-scene-and-ui-engineering
description: Designs and fixes LIALO Control hierarchies, responsive HUD anchors, LialoTheme walnut-and-gold panels, UiMotion transitions, and non-blocking mouse_filter behavior across 1366x768, 1920x1080, and ultrawide layouts.
---

# Godot Scene & UI Engineering

## When to Use
- Building or fixing `Control` panels, modals, buttons, HUD counters, scroll containers, tooltips, or font sizing across LIALO UI modules.
- Resolving layout clipping, HUD overlap, or stolen mouse clicks.

## When NOT to Use
- Changing card scoring rules, shader materials, or standalone 2D illustration art.

## LIALO Context & Key Files
- Design system: `scripts/ui/lialo_theme.gd` (`BG_WALNUT`, `TEXT_GOLD`, `BORDER_GOLD`, `TEXT_IVORY`)
- Motion & accessibility: `scripts/ui/ui_motion.gd`, `scripts/lobby_options_3d.gd` (`Large Text`, `Reduced Motion`, `Colorblind Suits`)
- Key panels: `deck_builder_panel.gd`, `tutorial_academy_modal.gd`, `mp_battle_table_3d.gd`, `chronicle_codex_panel.gd`, `battle_inspector_overlay.gd`

## Workflow
1. **Reuse `LialoTheme` & `LialoIcons`:** Style buttons/panels through shared tokens (`BG_WALNUT`, `BORDER_GOLD`, `LialoDisplay`/`LialoBody`) — never invent clashing neon/cyan palettes.
2. **Enforce `mouse_filter` Hygiene:**
   - Decorative banners, highlights, and overlays MUST use `MOUSE_FILTER_IGNORE` or `MOUSE_FILTER_PASS` unless actively capturing input.
   - Modals must clear `_root.mouse_filter = MOUSE_FILTER_IGNORE` immediately on close before fade tweens finish.
3. **Test Multi-Resolution Fit:** Design around `1366×768` (`canvas_items`, `expand`) AND `1920×1080` (`mp_battle_table_3d` also checks `3440×1440`), enabling `AUTOWRAP_WORD_SMART` and ellipsis clipping where strings vary across 10 languages.
4. **Respect Motion & Font Settings:** Wire modal/button animations through `UiMotion` (`DUR_MICRO`..`DUR_CALLOUT`) and test `set_large_text_mode(true)` where applicable.

## Decision Criteria & Quality Checklist
- [ ] Matches walnut/parchment/gold visual language across all screens.
- [ ] No overlapping HUD pills, clipped multi-language buttons, or dead overlay click-catchers.
- [ ] Verified in BOTH `1920×1080` and `1366×768` under `--rendering-driver opengl3`.

## Verification & Expected Output
- Run `verify_i18n_ui.gd` and capture OpenGL screenshots at `1920×1080` and `1366×768`, inspecting them via `read_file`.
