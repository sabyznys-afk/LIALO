---
name: animation-and-game-feel
description: Unifies LIALO UI tweens, card combat motion, camera recoil, and character idle/reaction personality through UiMotion, Reduced Motion compliance, and snappy timing hierarchies.
---

# Animation & Game Feel

## When to Use
- Auditing or standardizing UI transitions (`UiMotion`), card draw/stage/slam timings, `CameraRecoilSpring`, opponent reaction animations (idle, blink, surprise, hurt, victory, defeat, signature props), or environmental particles.

## When NOT to Use
- Static 2D sprite cleanup or combat rule calculation (`gameplay-system-design`).

## LIALO Context & Key Files
- UI motion & accessibility: `scripts/ui/ui_motion.gd` (`DUR_MICRO = 0.11s`, `DUR_CARD = 0.16s`, `DUR_TAB = 0.18s`, `DUR_PANEL_OPEN = 0.22s`, `DUR_PANEL_CLOSE = 0.15s`, `DUR_CALLOUT = 0.26s`, `set_reduced_motion`)
- 3D motion & VFX: `scripts/camera_recoil_spring.gd`, `scripts/blender_vfx_animator.gd`, `scripts/sword_card_animator.gd`, `scripts/battle/character_rig_3d.gd`

## Workflow
1. **Follow `UiMotion` Timing Hierarchy:** Route UI opens/closes, hovers, and callouts through `UiMotion` constants rather than random ad-hoc tween durations.
2. **Support `Reduced Motion` Universally:** Every new scale/shake/tilt tween must check `UiMotion` or `opts_reduced_motion` and substitute clean gentle fade/highlight feedback.
3. **Give Characters Distinct Life:** Drive subtle idle breathing, blink intervals, player-gaze tracking, card reactions, and signature quirks (e.g., merchant coin flick, scribe lens adjustment) via lightweight transforms/shaders rather than heavy skeletons.
4. **Keep Combat Snappy (`opts_game_pace`):** Respect battle speed multipliers (`1×`, `1.5×`, `2×`) and `_pace(...)`; animations must clarify impacts and combo slams without stalling turn cadence.

## Decision Criteria & Quality Checklist
- [ ] `Reduced Motion` toggle cleanly dampens motion without breaking visibility or click targets.
- [ ] Animations clarify turn state and hit feedback without slowing fast players.

## Verification & Expected Output
- Run `verify_v043_player_experience.gd`, `verify_engine_30.gd`, and `verify_cinematic_system.gd`; capture OpenGL motion checks where applicable.
