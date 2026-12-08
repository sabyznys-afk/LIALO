# LIALO Phase 5 — Independent Technical Review

**Project:** LIALO — Chronicles of the Eternal Table  
**Branch inspected:** `release/v0.5.0-visual-renaissance`  
**Engine target:** Godot `4.7.2.stable`, GL Compatibility / OpenGL 3.3  
**Review date:** 2026-12-07  
**Review scope:** Official v0.5.0 Phase 5 — Animation, Idle Personality & Card Combat Feel

## Executive Assessment

**Production readiness: 5/10.** The current working tree contains a promising procedural singleplayer animation slice: six archetype profiles, a 2.5D/3D pose adapter, improved card staging feedback, and Reduced Motion checks in several systems. It is not yet a cohesive animation system across battle, multiplayer, lobby, and campaign. Multiplayer has a separate, unguarded VFX implementation; interruption and ownership rules are implicit; the new game-pace helper has no production caller; and the checked-in tests do not exercise complete live event flows.

The implementation is **ready for critical review**, consistent with the tracker’s current `READY FOR REVIEW` status. It is not independently verified by this review. The active `V050_IMPLEMENTATION_REPORT.md` claims 61 passing assertions and OpenGL captures; I did not run tests or regenerate captures.

## Evidence and Scope

- Read the project’s `AGENTS.md`, `GEMINI.md`, `docs/ai-studio/PROJECT_CONTEXT.md`, `TO-DO-LIST.md`, `V050_MASTER_PRODUCTION_PLAN.md`, `V050_PRODUCTION_TRACKER.md`, `V050_ASSET_REGISTER.md`, and `ART_DIRECTION_MASTER.md`.
- Queried Graphify for the system map and cross-checked findings against current source. Its 3,254-node index does not include the untracked `scripts/battle/character_motion_profiles.gd`, so that file and the modified call sites were inspected directly.
- The branch has pre-existing modified and untracked Phase 5 code, tests, capture scripts, and reports. This review treats that working tree as the subject. It does not claim those changes were made or verified in this review.
- Inspected the four existing Phase 5 PNGs. Two battle captures show large tutorial overlays over the center of the action; the map capture is a still and cannot establish absence of motion. The images therefore do not prove the full motion or Reduced Motion claims in the report.

### Evidence Labels

| Area | Observed state |
| --- | --- |
| Implemented | Present in the working tree; see source map and findings below. |
| Tested (automated) | `tools/verify_v050_phase5_motion.gd` exists. The implementation report claims 61/61; this review did not execute it. Its assertions are mostly profile math, helper behavior, and synthetic node fixtures. |
| Visually inspected | Existing PNGs were inspected. Their framing is insufficient to validate animated transitions or the claimed combat beats. |
| Interactively tested | No live interaction was performed during this review. |
| Human tested | The implementation report leaves foreground game-feel playtesting outstanding. |
| Unverified | Runtime integration, multiplayer Reduced Motion behavior, active-tween cancellation, real action-to-impact pacing, and performance under representative scenes. |

## Verified Architecture

| System | Verified implementation | Review consequence |
| --- | --- | --- |
| Character profiles | `CharacterMotionProfiles.evaluate_pose()` produces procedural poses for 29 IDs and six shared archetypes. Per-character phase offsets vary timing, but the profiles are archetype-level rather than 29 individually authored signatures. | Good low-cost data seam; not a state machine or event scheduler. |
| Character rig | `CharacterRig3D.animate_character_rig()` applies transforms and detects planar 2.5D layers versus 3D rigs. The battle table supplies thinking, attack, hit, and outcome state. | The character layer currently serves the singleplayer battle rig; other modes do not consume the profile system. |
| Singleplayer combat | `BattleTable3D` owns input, staged-card state, gameplay resolution, and much of its visual timeline in a roughly 21k-line coordinator. New helpers handle staged scale, callout pulse, and scored-card hop. | Visual state and gameplay sequencing remain tightly coupled in a high-conflict file. |
| Multiplayer combat | `MpAuthority` emits dictionary VFX events; `MpNetwork` relays them through reliable RPC; `MpBattleTable3D._on_vfx_event()` maps them to `MpAnimFx` and camera effects. | This is a useful existing event seam, but it has a separate motion vocabulary and no `UiMotion` policy checks in `MpAnimFx`. |
| Lobby and campaign | `DownpourRoot` owns custom card-duel drawing and transitions. `RegionalMap25D` has its own update/draw motion and some `UiMotion` calls. | Shared timing/accessibility exists, but shared choreography and cancellation do not. |
| Animation assets | Character motion is procedural transform animation. `AnimationPlayer` is discovered and played for animated GLB/VFX and asset preview; no `AnimationTree` use was found in the inspected scripts/scenes. | Do not introduce an `AnimationTree` abstraction for current flat puppets. Reserve authored clips for actual skeletal/GLB content. |
| Global events | `GameEvents` exposes application, battle lifecycle, audio, campaign, and toast signals; no presentation-motion event is defined there. | Use the battle/MP presentation seams, not gameplay rule code, to add visual event coordination. |
| Reduced Motion | `UiMotion` holds a static setting updated by `DownpourRoot` and `LobbyOptions3D`. Character, campaign, camera, cinematic, and selected battle effects consult it. | Coverage is uneven; existing `MpAnimFx` is an explicit gap. |

### Combat and Card-Play Path

In singleplayer, `BattleTable3D` receives card selection/staging and play input, resolves card actions, updates animation state, and runs its own visual timelines. The key integration points include `_toggle_stage_card()`, `_launch_staged_stack()`, `_play_player_cards_3d()`, `_execute_balatro_stagger_timeline()`, and the per-frame opponent pose updates. This is a valuable seam for presentation requests, but the underlying card rules and animation lifecycle currently meet inside the same coordinator.

In multiplayer, the client submits a play request to the authority. The authority emits a `CARD_PLAY` dictionary with seats, played cards, damage, and combo data; the network layer broadcasts it; the multiplayer table selects card-flight, hit, and special-effect routines. Keep this host-authoritative flow. Send semantic results and derive each client’s visuals locally; never replicate tween transforms or let visuals decide combat results.

## Findings

Severity uses the repository’s review convention: **P1** is a user-facing correctness, accessibility, or synchronization issue; **P2** is maintainability, coverage, or presentation quality.

### P1 — Multiplayer motion bypasses Reduced Motion

`MpAnimFx.play_card_flight_arc()` creates spinning, arcing card motion, and `play_seat_hit_recoil()` applies positional and rotational knockback with elastic recovery. `MpBattleTable3D._on_vfx_event()` also applies camera shake and other effect calls. These paths do not consult `UiMotion.is_reduced_motion()`. This contradicts the claimed universal parity and leaves the multiplayer portion of the official Phase 5 scope incomplete.

### P1 — Cinematic hitstop remains active with Reduced Motion

`CinematicDirector._process()` sets `_hitstop_freeze_t` to `0.080` at impact without a Reduced Motion guard. Its camera shake, roll, FOV punch, and rig tremors have guards, but the impact freeze itself does not. The current test only checks that `CinematicDirector` instantiates; it does not assert impact behavior under the setting.

### P1 — No shared event ownership or interruption contract

The profile evaluator returns target transforms, and `CharacterRig3D` applies them each frame. The battle table decides the state and separately coordinates camera, card, cinematic, and effects. The cinematic director temporarily owns the rig through caller-side gating. The helpers create new tweens without a shared per-target cancellation/priority contract. Rapid state changes, a hit during an attack, scene teardown, or a motion-setting change therefore lack one verified rule for which animation wins and how the previous one settles.

### P1 — Four presentation paths remain materially different

The new profile layer is wired into the singleplayer battle rig. Multiplayer uses `MpAnimFx`; the lobby draws its duel independently; campaign map motion is procedural in `RegionalMap25D`. `UiMotion` shares a few durations and Reduced Motion behavior, but it does not currently make these systems one coherent animation language. This is the largest architecture gap against the roadmap.

### P2 — Game Pace does not scale the new motion timings

`UiMotion.pace_duration()` is referenced by the Phase 5 test and its own definition, but no production caller was found. Battle options already provide `relaxed`, `normal`, and `fast`; the new stage, callout, reaction, and victory constants therefore do not yet follow that preference. The test validates the helper’s arithmetic, not integration with actual actions.

### P2 — Tests prove pose samples, not transitions or real events

The new suite checks archetype mappings, synthetic 2.5D/3D node fixtures, point samples of reaction poses, timing constants, and several Reduced Motion values. It does not instantiate the full battle presentation path, exercise multiplayer VFX events, verify cancellation/priority, or measure input-to-feedback and resolution-to-idle timing. The cinematic check is only an instantiation check.

### P2 — Current screenshots do not prove the report’s animation claims

The Corsair and boss images show large tutorial overlays that cover the principal action area. The Reduced Motion map image is a single frame, so it cannot demonstrate zero drift or steady pins over time. Capture code explicitly starts battles with tutorial-oriented setup and takes one frame per scenario. Re-capture clean, unobstructed scenarios and inspect temporal sequences or short clips.

### P2 — Official Phase numbering conflicts in `TO-DO-LIST.md`

The earlier roadmap block labels friend integration as Phase 5 and animation as Phase 6. The current v0.5.0 block and tracker label animation as Official Phase 5. This is understandable history, but leaves two live interpretations of “Phase 5” in the same source document and risks misrouting future implementation work.

### P2 — Smoothing is frame-rate dependent

The character rig uses `clampf(speed * delta, 0, 1)` as a linear interpolation weight. This produces different damping at different frame rates. It is not a blocker for the current prototype, but motion should use a frame-rate-independent exponential coefficient or a normalized transition timeline before timing is tuned by feel.

## Dependencies and Blockers

1. **Production gate:** Phases 1–4 remain `NOT STARTED` in the tracker. Phase 5 can be reviewed on the existing art, but the v0.5.0 alpha asset-lock gate cannot be called complete until its stated upstream art gate is met.
2. **Human feel gate:** The project report itself leaves the foreground playtest outstanding. Static checks do not establish responsiveness, comfort, or perceived character personality.
3. **Technical accessibility gap:** Multiplayer effects and cinematic impact hitstop need explicit Reduced Motion behavior and regression assertions.
4. **Review evidence gap:** Existing captures need unobstructed, state-labeled, temporal evidence for motion and accessibility claims.
5. **Planning ambiguity:** Resolve the old Phase 5/6 numbering in the task list before asking another agent to act on “Phase 5.”

No missing character animation asset blocks a code review: current character motion is generated procedurally. Final art changes in Phase 2 can still change silhouette, prop placement, and safe motion limits, so the profiles require visual retuning after art lock.

## Five Highest-Priority Improvements

1. Apply Reduced Motion consistently to multiplayer VFX and all cinematic impact effects, including hitstop; preserve clear static impact cues.
2. Introduce one scene-local presentation coordinator with explicit priority, cancellation, deduplication, and cleanup rules; adapt the existing battle and multiplayer event flows to it.
3. Make game-pace scaling affect actual combat timelines, while keeping hover and menu affordances independent of battle pace.
4. Add integration tests for real action events, interruptions, scene exit, multiplayer event presentation, and Reduced Motion; measure the input-to-cue path.
5. Replace obstructed still captures with clean, multi-resolution temporal QA and complete a human game-feel pass after the relevant art is locked.

## Overall Decision

Keep the tracker at **`READY FOR REVIEW`**, not `VERIFIED`. The next code change should be a bounded accessibility correction in multiplayer and cinematic impacts. Then add lifecycle ownership and event-level integration coverage before expanding the same choreography to additional modes. The implementation order and Antigravity handoff are in [LIALO_PHASE5_IMPLEMENTATION_BLUEPRINT.md](LIALO_PHASE5_IMPLEMENTATION_BLUEPRINT.md).

The current role instruction ranks Interactive Asset Studio as Priority 1 and Phase 5 as Priority 2. This document completes the requested Phase 5 audit. A separate Studio review should build on the existing [`scripts/ui/dev_asset_inspector.gd`](scripts/ui/dev_asset_inspector.gd), which already includes GLB animation controls, audio preview, and 2D zoom; waveform inspection and AI revision-history flows were not evidenced in that script during this review.
