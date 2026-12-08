# LIALO Phase 5 — Implementation Blueprint

**Target:** Godot `4.7.2.stable`, `release/v0.5.0-visual-renaissance`  
**Objective:** Close accessibility and integration gaps, then deliver one readable, cancellable motion language across battle, multiplayer, lobby, and campaign.

## Guardrails

- Preserve the current dirty working tree. Make each task as a separate reviewable change; do not reset or stage unrelated files.
- Keep gameplay rules, scoring, damage, turn progression, and multiplayer authority independent from visual completion.
- Keep `CharacterMotionProfiles` as the shared profile source and `CharacterRig3D` as a rendering adapter.
- Use the existing MP VFX event seam. Do not broadcast transforms or wait for clients to finish animations.
- Preserve existing `READY FOR REVIEW` and `NOT STARTED` milestone meanings until evidence meets their gates.
- Do not add `AnimationTree` for current procedural 2.5D/assembled rigs.

## Ordered Work

### 0. Remove Phase-Number Ambiguity

**Existing files:** `TO-DO-LIST.md`, `V050_MASTER_PRODUCTION_PLAN.md`, `V050_PRODUCTION_TRACKER.md`, `docs/ai-studio/PROJECT_CONTEXT.md`.

**Change:** Mark the friend-integration Phase 5/animation Phase 6 block as historical or rename it so the active v0.5.0 Official Phase 5 has one unambiguous name. Keep the old integration history and current tracker statuses intact. Ensure the alpha gate still depends on the stated Phase 1–4 art lock and human playtest.

**Dependencies:** None. Complete before handing work to another agent.

**Risk:** Low code risk; medium coordination risk if historical records are rewritten instead of clearly labeled.

**Automated checks:** Repository link checks and the AI Studio report validator if the changed files are in its validation scope. Do not change implementation test results or milestone states as part of this cleanup.

**In-engine QA:** None.

**Acceptance:** Searching the active roadmap for “Phase 5” yields one active v0.5.0 definition; historical friend work remains discoverable; official status remains `READY FOR REVIEW` until review gates pass.

### 1. Close Reduced Motion Gaps in Multiplayer and Cinematics

**Existing files:** `scripts/mp/mp_anim_fx.gd`, `scripts/mp/mp_battle_table_3d.gd`, `scripts/cinematic_director.gd`, `scripts/ui/ui_motion.gd`, `tools/verify_v050_phase5_motion.gd`.

**Change:** Apply one Reduced Motion policy to card-flight, combo effects, seat recoil, MP camera shake, impact hitstop, camera FOV/roll, and active cinematic impact cues. Preserve static card placement, suit/target outlines, damage text, and audio so actions remain understandable. Ensure active effects settle safely when the option changes mid-event. Do not change event resolution or combat timing.

**Dependencies:** Task 0 is recommended for clean scope naming; otherwise none.

**Risk:** Medium visual risk: removing motion can erase important impact/target cues if the static alternative is too weak. Multiplayer-specific behavior is currently independent of the character profile layer.

**Automated checks:** Extend `verify_v050_phase5_motion.gd` to cover `MpAnimFx`, the MP event handler, and `CinematicDirector` impact behavior both with Reduced Motion on and off. Run `verify_v041_mp_integrity.gd` and `verify_progression_mp.gd` to protect host-authoritative flow. Isolate saves with `LIALO_TEST_PROFILE_DIR`.

**In-engine QA:** OpenGL 3.3 at `1366x768` and `1920x1080`; inspect an ordinary MP play, combo, hit, and cinematic impact with the option off and on. Toggle the option during a live effect and check that all affected nodes settle without residual shake or scale.

**Acceptance:** With Reduced Motion on, no MP camera shake, card spin/arc, elastic knockback, cinematic hitstop, or high-frequency motion occurs; card identity, target, damage, and result remain readable. Changing the option during an effect leaves no displaced transforms. With it off, existing MP cues remain present. All relevant suites pass with exact counts recorded.

### 2. Add a Scene-Local Presentation Director and Event Contract

**Existing files:** `scripts/battle_table_3d.gd`, `scripts/mp/mp_authority.gd`, `scripts/mp/mp_network.gd`, `scripts/mp/mp_battle_table_3d.gd`, `scripts/core/game_events.gd` (inspect; extend only if a real lifecycle signal is missing).

**New file:** `scripts/presentation/combat_presentation_director.gd`.

**Change:** Add a small coordinator that accepts validated semantic events, assigns/validates event IDs and scene generations, arbitrates priority, starts local visual handlers, and cancels/cleans event-owned work. Route singleplayer resolved action hooks and current MP VFX events through it. Keep `MpAuthority` as the authority and `GameEvents` focused on its current application/campaign lifecycle role. Use thin calls from monoliths; do not move scoring or validation into the new script.

**Dependencies:** Task 1 establishes the accessibility policy that the coordinator must observe.

**Risk:** High integration risk: `BattleTable3D` and MP event ordering have many existing responsibilities. Preserve every public method/signal and test state ordering across reconnect/scene transitions.

**Automated checks:** Add a focused SceneTree integration suite, preferably `tools/verify_v050_presentation_integration.gd`, for event validation, ordering, duplicate IDs, stale scene generation, cancellation, cleanup, and non-blocking gameplay. Add fixtures around `MpAuthority.broadcast_vfx_event` and `MpNetwork.vfx_event_received`; run `verify_v050_phase5_motion.gd`, `verify_v041_mp_integrity.gd`, and `verify_progression_mp.gd`.

**In-engine QA:** Exercise player play, rival play, multi-card combo, parry, hit, victory, defeat, skip, and scene exit. Repeat in MP with a host and at least one client; verify each peer presents the same semantic result locally without requiring frame-perfect synchronization.

**Acceptance:** Each accepted visual event is presented at most once per scene generation; stale/duplicate events do not replay; cancellation restores canonical transforms and removes transient nodes; turn state and input progression never await presentation completion; MP game state remains host-authoritative.

### 3. Formalize Character State Ownership and Profile Integration

**Existing files:** `scripts/battle/character_motion_profiles.gd`, `scripts/battle/character_rig_3d.gd`, `scripts/battle_table_3d.gd`, `scripts/mp/mp_battle_table_3d.gd`.

**Change:** Keep profile evaluation pure. Add explicit state entry/exit requests and priority handling through the director. Make hit interrupt attack, attack replace thinking, and outcome hold until match/scene reset. Keep the current planar 2.5D registration rules and expose adapter-level tests for both planar cutouts and assembled 3D pivots. Resolve transform ownership when a cinematic temporarily takes the rig. Replace frame-rate-dependent `speed * delta` smoothing with a frame-rate-independent blend or normalized timeline.

**Dependencies:** Task 2.

**Risk:** Medium-to-high visual risk because current 2.5D art has known pending polish. Keep pose amplitudes conservative until the Phase 2 art is locked.

**Automated checks:** Extend the existing suite for exact profile-key equality, fallback behavior, state priority, transition duration, interruption, outcome persistence, transform restoration, and deterministic evaluation at multiple time steps. Do not rely only on a single sampled pose.

**In-engine QA:** Compare at least one character from each of the six archetypes at `1366x768` and `1920x1080`; test attack interrupted by hit, cinematic ownership, defeat/victory hold, and return to idle.

**Acceptance:** All 29 supported IDs resolve to explicit profiles; unknown IDs are diagnosed or handled through a documented fallback; no 2.5D layer gains X/Y twist; interrupted states recover to the correct base/outcome state; equivalent elapsed time yields visually equivalent poses across frame rates.

### 4. Route Card Feedback Through Shared Semantic Timing

**Existing files:** `scripts/ui/ui_motion.gd`, `scripts/battle_table_3d.gd`, `scripts/mp/mp_battle_table_3d.gd`, `scripts/mp/mp_anim_fx.gd`, `scripts/downpour_root.gd`, `scripts/ui/lobby_card_choreographer.gd`, `scripts/ui/regional_map_25d.gd`.

**Change:** Route selection/staging, target feedback, card travel, attack, hit, damage, resolution, and return-to-idle through semantic helpers and the director. Integrate `pace_duration()` into actual action timelines, not hover/menu motion. Ensure repeated input cancels or replaces prior card tweens rather than competing on the same transform. Use local variants for 2D lobby choreography, campaign UI, 2.5D characters, and MP 3D while sharing timing, priorities, and accessibility rules.

**Dependencies:** Tasks 1–3.

**Risk:** High merge/conflict risk in `battle_table_3d.gd`; medium feel risk from over-smoothing or too much impact emphasis. Keep this work to the presentation hooks and leave card calculations untouched.

**Automated checks:** Verify staging/unstaging and target selection are reversible; card destination and discard state match the resolved result; `fast < normal < relaxed` timings are observed by production call sites; repeated clicks do not create stacked active tweens. Run the card/deck and tutorial regression suites listed in `.agents/skills/game-task-orchestrator/references/skill-routing-matrix.md` where their interfaces are affected.

**In-engine QA:** Test ordinary single-card play and 2x/3x/4x combo at all three game paces, across Reduced Motion on/off. Include target change, invalid/cancelled play, special card, and return-to-idle. Check campaign and lobby transitions for visual consistency without forcing battle effects into menus.

**Acceptance:** First input cue is visible within 50 ms; no legal action is delayed for animation; the visual action-to-impact timing follows the selected game pace; state changes remain legible; no duplicate, stranded, or conflicting tween remains after rapid selection/cancel/replay.

### 5. Replace Weak Evidence With Integration and Visual QA

**Existing files:** `tools/verify_v050_phase5_motion.gd`, `tools/capture_v050_phase5_gpu.gd`, `V050_IMPLEMENTATION_REPORT.md`, `screenshots/v050_phase5_qa/`.

**New file:** `tools/verify_v050_presentation_integration.gd` if Task 2’s event/lifecycle cases cannot remain clear in the existing motion suite.

**Change:** Make capture fixtures suppress tutorial overlays and use explicit deterministic event setup. Capture unobstructed states and temporal frames for selection, attack, impact, recovery, Reduced Motion, and victory/defeat. Save new evidence in a new review folder so existing screenshots are preserved. Report automated, GPU-inspected, interactive, and human evidence separately.

**Dependencies:** Tasks 1–4.

**Risk:** Medium: headless and static image checks cannot establish feel; GPU capture must run with OpenGL and avoid headless frame waits.

**Automated checks:** Run `verify_v050_phase5_motion.gd`, the presentation integration suite, `verify_engine_30.gd`, `verify_v043_player_experience.gd`, `verify_v041_mp_integrity.gd`, and `verify_progression_mp.gd`; run `verify_i18n.py --require-all-10` if player-facing text changes. Use isolated `LIALO_TEST_PROFILE_DIR` for every Godot process.

**In-engine QA:** Capture and inspect OpenGL 3.3 at `1366x768` and `1920x1080`; add `3440x1440` for multiplayer HUD/seat composition. Inspect unobstructed battle and campaign views with Reduced Motion both ways. Use consecutive frames or a short capture to verify movement and settling; a single still is not motion evidence.

**Acceptance:** All exact test counts and exits are recorded after the final code edit; no `SCRIPT ERROR`; all images are inspected; no tutorial panel obscures the reviewed action; no unresolved clipping or leftover motion; final foreground playtest is recorded as Human Tested only when a person actually performs it.

## Recommended Order and Gates

1. Remove roadmap naming ambiguity.
2. Close MP and cinematic Reduced Motion gaps.
3. Introduce event ownership and lifecycle tests.
4. Formalize character priority and transform ownership.
5. Route card beats through shared timing, then broaden lobby/campaign adapters.
6. Run full automated, GPU, interactive, and human gates. Keep Phase 5 at `READY FOR REVIEW` until the evidence is complete. Do not mark Phases 1–4 complete as a side effect; they remain separate alpha-gate dependencies.

## Exact First Implementation Task for Antigravity

> **Implement only Phase 5 Task 1: close Reduced Motion parity in multiplayer and cinematic impact cues.** First inspect the current dirty working tree and preserve every existing edit. Work only in `scripts/mp/mp_anim_fx.gd`, `scripts/mp/mp_battle_table_3d.gd`, `scripts/cinematic_director.gd`, `scripts/ui/ui_motion.gd` if a shared policy hook is needed, and `tools/verify_v050_phase5_motion.gd`. Do not change combat rules, score, damage, turn progression, or MP authority. When Reduced Motion is enabled, remove card-flight spin/arc, camera shake, elastic seat recoil, high-frequency motion, and cinematic impact hitstop; keep a stable card/result cue, target/impact outline, damage text, and existing audio. Ensure an effect started under Reduced Motion does not leave a displaced node or camera transform. Extend automated checks for MP and cinematic behavior with the setting on and off. Run the focused Phase 5 suite plus `verify_v041_mp_integrity.gd` and `verify_progression_mp.gd` under an isolated `LIALO_TEST_PROFILE_DIR`. Capture and inspect unobstructed OpenGL 3.3 MP and cinematic examples at `1366x768` and `1920x1080`. Report exact results and leave every unrelated dirty file untouched.

## Critical Self-Review

This sequence keeps the first fix bounded and reuses the existing policy and MP event path. It introduces only one coordinator file initially; a second event-data type is unnecessary until dictionary validation becomes unwieldy. The largest remaining risk is pulling too much choreography into one helper while `BattleTable3D` remains the state owner. Keep coordinator APIs narrow, prove non-blocking state progression, and stop extraction if it increases coupling or makes the event flow harder to test.
