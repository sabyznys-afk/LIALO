# LIALO Phase 5 — Animation Architecture

## Design Goal

Use one presentation contract across campaign, lobby, singleplayer battle, and multiplayer. Gameplay systems decide what happened. A local presentation layer decides how to show it. The same character profile and timing policy should feed different render adapters without moving combat rules into animation code.

The current `CharacterMotionProfiles` data and `CharacterRig3D` adapter are useful foundations. Keep the procedural approach for layered 2.5D cutouts and current assembled 3D rigs. Use `AnimationPlayer` for authored GLB or skeletal clips where those assets actually exist. Do not add `AnimationTree` until the project has skeletal characters with locomotion blends that need it.

## Proposed Flow

```mermaid
flowchart LR
  I[Input / authoritative game result] --> D[Gameplay rules and state]
  D --> E[Semantic presentation event]
  E --> P[Scene-local Presentation Director]
  P --> C[Character profile + state arbitration]
  P --> K[Card motion]
  P --> F[Hit, score, and effect cues]
  P --> U[HUD callouts / audio requests]
  C --> A[2.5D / assembled 3D / authored clip adapter]
  M[UiMotion policy: Reduced Motion + semantic timing] --> P
  M --> C
  M --> K
  N[Host-authoritative MP event] --> E
```

`Presentation Director` is local to the active scene. It is not an autoload and cannot change gameplay state. It accepts semantic events, resolves visual priorities, starts or replaces visual work, and cleans up scene-owned effects. In singleplayer it consumes confirmed battle outcomes. In multiplayer it adapts the existing host event stream. Lobby and campaign can use the same semantic motion helpers for their own local interactions.

## System Responsibilities

| Component | Owns | Must not own |
| --- | --- | --- |
| Combat rules / `MpAuthority` | Validation, scoring, damage, turn state, authoritative result | Tween duration, camera transforms, animation completion |
| Semantic presentation event | Event kind, actor/target IDs, resolved result, unique sequence ID, optional visual-only metadata | Gameplay commands, transforms, client-authoritative damage |
| Scene-local presentation director | Event queue, priorities, deduplication, cancellation groups, visual cleanup, scene-generation guard | Combat state or turn progression |
| `CharacterMotionProfiles` | Shared archetype parameters and normalized pose evaluation | Node lookup, networking, timers, gameplay decisions |
| `CharacterRig3D` | Apply poses to 2.5D planar layers or current assembled 3D pivots | Choosing whether an action hit or won |
| `UiMotion` | Shared semantic durations, Reduced Motion policy, simple UI/card helper behavior | Authoritative battle timing or game rules |
| `MpAnimFx` / future FX adapter | Construct and dispose multiplayer-specific effects using semantic events | Deciding whether a target took damage |
| `AnimationPlayer` | Play authored imported clips on matching assets | Simultaneous control of the same transforms by procedural code |

Keep the current event sources: singleplayer battle resolution hooks and `MpAuthority.broadcast_vfx_event` → `MpNetwork.vfx_event_received` → `MpBattleTable3D._on_vfx_event()`. Add a validated semantic presentation seam around them. Do not make `GameEvents` a catch-all animation bus; its current signals cover application, campaign, audio, and lifecycle concerns.

For multiplayer, add a monotonically increasing presentation sequence or event ID to host events. Clients deduplicate and discard stale events after a new match/scene generation. Transmit the outcome needed to render, not frame-by-frame pose values, tween progress, or transforms. Keep the host authoritative and keep cosmetic motion local to each client.

## Character State and Priority Rules

Maintain a small state model per visible character. `CharacterMotionProfiles` remains the data evaluator; the presentation director owns the active request and its lifetime.

| Priority | State | Transition rule |
| --- | --- | --- |
| 5 | Defeat / victory outcome | Terminal until the scene resets or the match ends; a scene exit cancels it. |
| 4 | Hit / parry / interruption reaction | Interrupts attack or thinking; returns to the current eligible base state after its short recovery. |
| 3 | Attack | Interrupts thinking; enters on a confirmed play and exits on a normalized timeline. |
| 2 | Thinking / anticipation | Replaces idle while the rival considers or resolves a turn; never blocks input. |
| 1 | Idle personality | Continuous, low-amplitude pose and profile-specific signature timing. |

A cinematic that takes ownership of a rig has an explicit exclusive token. The ordinary rig driver suspends while that token is held and resumes from a known pose when it is released. New higher-priority requests invalidate lower-priority tween/timeline tokens. Repeated events with the same ID do not replay.

The profile map currently gives 29 IDs six shared archetypes with per-character phase offsets. Preserve that simple scale. Add individual character overrides only when visual review shows a clear need; do not create 29 nearly identical animation classes.

## Card-Combat Feedback Language

The timing values below are proposed targets. `UiMotion` constants are a starting point, not proof that actions currently use these timings. Game Pace scales action and resolution timelines; it does not slow hover cues, menus, or accessibility feedback.

| Beat | Feedback contract | Target |
| --- | --- | --- |
| Select / hover | Immediate readable border or warm ink highlight; subtle lift for selection; no sound spam on hover. | First cue within 50 ms; settle in 110–160 ms. |
| Stage a combo card | Card lifts and shifts to an ordered staged row; selected state remains visible; action bar appears once. | 130–180 ms; no repeated stacking tweens on rapid toggles. |
| Choose a target | Persistent target rim and directional card/arrow cue; keep damage, range, and legal-target information legible. | Immediate on target change; no camera movement required. |
| Commit play | Input locks only if existing rules require it. A card leaves the hand and travels toward the table/target while the character anticipates. | First movement within 50 ms; primary travel about 180–260 ms. |
| Attack / combo | Character performs a short archetype-specific strike; combo cards arrive in a clear, ordered cadence. Increase impact weight by combo tier, not by adding simultaneous effects. | One readable wind-up and one impact; ordinary play about 250–400 ms total. |
| Hit / damage | Target recoils briefly; one localized ink/gold hit cue and a readable damage number; SFX reinforces impact. Camera shake is optional and disabled by Reduced Motion. | Impact cue within 1 frame after confirmed result; recovery about 180–280 ms. |
| Resolve | Score, HP, shield, and status changes appear as persistent state/callout. Card moves to discard or its resolved destination. | Gameplay state updates independently of visual completion. |
| Return | Clear transient effects, release rig ownership, and blend to the eligible idle/thinking/outcome pose. | 150–250 ms; never leave a card, transform, shader, or camera offset stranded. |

For normal motion, cap a common action at one primary movement and one supporting cue. Reserve broad screen effects, hitstop, and long camera moves for authored special-card or match-ending moments. Use localized marks and the existing woodcut ink, parchment, walnut, and antique-gold palette to keep the visual language consistent with `ART_DIRECTION_MASTER.md`.

## Reduced Motion and Game Pace

Reduced Motion changes presentation only. It must not delay or alter card rules, damage, input availability, host authority, or match state.

- Replace travel, bob, shake, camera punch, fast oscillation, hitstop, and elastic recoil with an immediate stable card placement, target/impact outline, short luminance change, icon, text, and existing audio cue.
- If the option changes during an active event, cancel motion owned by that event and settle its visual targets to canonical transforms. Do not leave an in-flight tween running until the next round.
- Apply the same policy in `MpAnimFx`, `MpBattleTable3D`, `CinematicDirector`, battle helpers, lobby choreography, and campaign map motion.
- Preserve essential state changes and card identity. Do not rely on color alone for target, hit, or selection feedback.
- Game Pace affects only action/combat presentation durations. The `fast` setting never skips a state update; it shortens the visual interval. `relaxed` never adds a gameplay wait.

## Multiplayer Contract

The host remains the source of truth for accepted plays and resolved outcomes. A presentation event carries stable semantics such as `event_id`, event type, actor and target seats, resolved cards, damage/effect category, and match generation. It contains no client transforms or authoritative animation-clock decisions.

The client presentation director:

1. Rejects duplicate or stale IDs.
2. Maps the event to local card, character, FX, callout, and audio cues.
3. Uses local Reduced Motion and local render timing.
4. Cancels transient presentation on scene/match teardown or replacement state.
5. Never blocks `MpAuthority`, turn progression, reconnect snapshots, or user input waiting for a tween.

Keep events small and additive. If event semantics become incompatible across clients, update and test the protocol version rather than assuming old clients interpret new cues correctly.

## Performance and Maintainability

- Evaluate active visible rigs only. Avoid traversing scene trees or creating transient dictionaries/arrays for every hidden character each frame.
- Use frame-rate-independent smoothing for continuous pose following. Event phases use normalized elapsed time, not accumulated frame-dependent interpolation.
- Give each target/property channel one owner at a time. Store and cancel tween/timeline handles; do not layer multiple tweens against the same transform.
- Reuse existing instancing/caching patterns for GLB VFX and keep per-event nodes on a cleanup path.
- Measure the current OpenGL 3.3 scene at the same camera, resolution, and effects before and after the integration. No performance regression is claimed by this design review.

## Critical Review of This Proposal

This architecture deliberately adds one small scene-local coordinator, not an animation framework or a new autoload. It reuses `CharacterMotionProfiles`, `CharacterRig3D`, `UiMotion`, the multiplayer host event path, and existing `AnimationPlayer` clips. It fits Godot because the current characters are layered cutouts and assembled pivots; an `AnimationTree` would not solve event priority, cross-mode ownership, or Reduced Motion by itself.

The main risk is over-centralizing the already large `BattleTable3D`. Keep the coordinator in a new small script, leave rules and public battle methods in place, and route through thin calls at the event boundaries. The other risk is a lowest-common-denominator look. Share state semantics, priority, accessibility, and timing rules; allow per-adapter visual treatment to respect the difference between 2.5D portraits, assembled 3D characters, cards, and map UI.

This should scale to expansions by adding profile data or an authored clip on a compatible rig. It should not require animation assets for every character. It is testable through pure pose evaluation, event queue tests, fake node adapters, and a small set of OpenGL integration captures. It leaves network authority independent and keeps maintenance practical for a small studio.
