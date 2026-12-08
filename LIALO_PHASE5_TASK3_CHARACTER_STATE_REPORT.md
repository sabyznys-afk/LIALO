# LIALO v0.5.0 — Phase 5 Task 3: Character State Ownership & Presentation Integration

**Status:** `READY FOR REVIEW` (not release-verified; no human playtest has happened)
**Branch:** `release/v0.5.0-visual-renaissance`, built on `1053a79` (Task 2)
**Engine:** Godot 4.7.2, GL Compatibility / OpenGL 3.3

Evidence tags: **Implemented**, **Tested** (headless automated), **Visually Inspected** (GPU
screenshots), **Unverified**. Nothing here is Interactively Tested or Human Tested.

---

## 1. Initial architecture findings (state at `1053a79`)

### 1.1 Architecture map before this task

| Concern | What existed |
| --- | --- |
| State ownership | None. SP derived a "state" each frame from `opp_play_anim_t`, `opp_recoil_time`, turn flag and overlay visibility. MP had no states. |
| Animation entry points | SP: `animate_character_rig` (pivots), a second `evaluate_pose` call (root), finisher tween, `CinematicDirector`. MP: a sine idle in `_process`, `MpAnim.play_seat_hit_recoil`. |
| Director | Observation only. No handler or `track_*` call existed in production, and callers animated even when an event was rejected. |
| Interruption | Timers overlapped; flash tweens stacked; nothing cancelled superseded effects. |
| MP sync boundary | Host `broadcast_vfx_event` to client `_on_vfx_event` (sound, unchanged). |
| Reduced Motion | `UiMotion` listener; some SP camera and rival tweens ignored it. |

### 1.2 Defects found, and their root causes

1. **SP never completed director events.** After the first `hit` (priority 4), every later `card_play` / `combo_slam` (priority 3) in `combat_action` was rejected until a terminal event or new battle. Existing tests passed because they never submitted a card play after a hit.
2. **`opp_play_anim_t` was decremented twice per frame**, so the attack ran at about double speed.
3. **`opp_hands_anchor.position` had two writers per frame**; the hit shake was largely overwritten.
4. **VICTORY / DEFEAT came from overlay visibility**, 2 to 4 s late, and the finisher froze the root so the rival's victory pose never showed.
5. **Two pose evaluations per frame with different inputs**, using frame-rate-dependent `speed * delta` smoothing.
6. **Hit flash tweens stacked**; the fire-phial flash never decayed.
7. **`set_active(false)` left the finisher tween** and a partly collapsed rival.
8. **The rival "attacked" at turn start**, before choosing anything; there was no event for its card, item or shield block.
9. **Reduced Motion bypasses:** finisher camera sweep, rival collapse tween, execution blade, fire-phial camera choreography, defeat camera roll.
10. **MP had no ATTACK / THINKING / PARRY / outcome presentation**, never restored an eliminated seat's 0.72 scale on the same table, and treated only one seat as winner in team modes.
11. **`MpAnimFx` cast freed references** before checking them (introduced in `1bfd505`). After one MP table was freed, effects on the next threw script errors.

## 2. State transition architecture (Implemented, Tested)

`CombatPresentationDirector` remains the only coordinator. It now also holds a registry of
`CharacterPresenter` objects and routes accepted events to them.

```
host / SP rules ──> semantic event ──> CombatPresentationDirector
                    (validate, generation, dedup, terminal lock)
                          │ accepted only
                          v
                    CharacterPresenter (one per character)
                          ├─ CharacterPresentationState  (rules + timers, no nodes)
                          └─ CharacterMotionProfiles     (pure pose evaluation)
                          v
                    rig pivots / rival root / elimination scale
```

| State | Priority | Lifetime |
| --- | :---: | --- |
| IDLE | 1 | base |
| THINKING | 2 | base, while it is that character's turn |
| ATTACK | 3 | 0.45 s |
| HIT | 4 | 0.48 s, 0.82 s intense, 0.36 s under Reduced Motion |
| PARRY | 4 | 0.60 s, or the host's `PARRY_WINDOW_SEC` on a windup |
| VICTORY / DEFEAT | 5 | locked until the scene generation changes |

- A reaction is accepted when its priority is at least the running one, so the newest of HIT/PARRY wins and ATTACK cannot cut into either.
- A base-state change never cuts off a reaction; the character resumes the latest base when it ends.
- An eliminated MP seat finishes its HIT, then rests in DEFEAT and ignores new reactions.
- Every state entry bumps an `epoch`, so a deferred callback can detect that it has been superseded.
- Time only advances through `delta`; the director and presenters have no `_process` and create no tweens.

Event records still arbitrate event-owned effects. Character animation priority is decided by
the character's own timed state machine, because only it knows how long a reaction lasts.

### 2.1 Event routing (shared by both modes)

| Event | Actor | Target |
| --- | --- | --- |
| `card_play`, `combo_slam` | ATTACK | HIT when `target_hit` (MP) |
| `hit`, `blood_draw` | — | HIT |
| `execution_kill` | ATTACK | HIT |
| `item_cast`, `bankai_awakening`, `ghost_act` | ATTACK | — |
| `shed_overdrive` | ATTACK | `hit_ids` HIT |
| `parry_windup` | ATTACK | PARRY |
| `parry_deflect` | PARRY | HIT |
| `chronos_save` | — | PARRY |
| `interruption` | — | back to base |
| `victory`, `defeat`, `match_ended` | winners VICTORY | everyone else DEFEAT |

Round, chaos, crown, raid and staging events drive no character state.

### 2.2 Transform ownership

| Property | Single owner | Temporary borrower |
| --- | --- | --- |
| Torso / head / arm / eye pivots | `CharacterPresenter` | `CinematicDirector`, through `claim_pivots` |
| SP rival root position / rotation / scale | `CharacterPresenter` | execution finisher, through `claim_root` (revoked on reset or Reduced Motion) |
| MP avatar position / rotation | `MpAnimFx` knockback | — |
| MP avatar scale (elimination) | `CharacterPresenter` | — |
| `opp_hands_anchor.position` | one composed write: smoothed rest + shake | — |
| Cameras | scene code, never the presenter | cutscene tweens, skipped under Reduced Motion |

Poses are written as *authored transform + state offset*, never accumulated. Authored
transforms are recorded once per node, so a re-bind cannot capture a mid-animation pose.
Smoothing is `1 - exp(-rate * delta)`.

## 3. Implementation details and files changed

| File | Change |
| --- | --- |
| `scripts/presentation/character_presentation_state.gd` (new) | Pure state machine. |
| `scripts/presentation/character_presenter.gd` (new) | Sole writer of a character's transforms; claims, restoration, Reduced Motion settling. |
| `scripts/presentation/combat_presentation_director.gd` | Character registry, event routing, lifecycle reset. Existing contract unchanged. |
| `scripts/battle/character_motion_profiles.gd` | Allocation-free `evaluate_pose_into`, PARRY pose, separate archetype table for the 4 MP champions (the 29-entry cast table is unchanged). |
| `scripts/battle/character_rig_3d.gd` | `animate_character_rig` is now a one-shot adapter over the presenter. |
| `scripts/battle_table_3d.gd` | One presentation step per frame; events for rival card, item, shield block and phial hit; events completed at once; tracked flash tween; finisher claims the root; cleanup on leaving; Reduced Motion gating. `opp_play_anim_t` / `opp_recoil_time` are now views of the state. |
| `scripts/mp/mp_battle_table_3d.gd` | Presenters per seat replace the sine idle; turn and alive come from the host's public state; adapter adds `target_hit`, `intense`, `hold_sec`, `hit_ids`, `winner_ids`; knockback is cancelled by a newer state. |
| `scripts/mp/mp_anim_fx.gd` | Validity check before casting tracked references. |
| `tools/verify_v050_character_state.gd` (new) | 147-check suite. |
| `tools/capture_v050_character_state_gpu.gd` (new) | GPU capture of the QA scenarios. |

**Behaviour changes a reviewer should know about**

- The rival's attack flourish now fires when it commits a card or item, not at turn start, and not when it only draws.
- Attacks now last the intended 0.45 s (about twice as long as before).
- `MpAuthority`, game rules, damage and turn flow were not modified.

## 4. SP / MP parity evidence (Tested)

Both modes submit the same semantic events to the same director class and use the same state
machine and pose evaluator. SP checks call real `BattleTable3D` entry points
(`_apply_ai_card_play_state`, `_apply_hp_damage`, `_show_*_summary_overlay`, the finisher). MP
checks wire a real `MpAuthority` into a real `MpBattleTable3D` (`handle_play_cards`,
`_open_parry_window`, `_finalize_pending_parry_execution`, `_check_shedding_refill`,
`_check_match_winner`).

**Authority:** presentation events change neither host state nor the client's public state;
an event carrying `authoritative_override` is rejected; replayed and previous-generation events
change no character.

Intentional differences: the local MP seat has no avatar mesh; MP rigs are posed relative to
their authored transforms with arm motion at 60 %.

## 5. Reduced Motion verification (Tested; static poses Visually Inspected)

One implementation (`UiMotion`). Each state has one static pose. Switching it on mid-ATTACK
or mid-HIT settles at once, shortens the hit, drops shake, cancels MP knockback and revokes
the finisher collapse. The phial throw and execution finisher leave the camera still.

## 6. Automated test results

Run headless with an isolated profile directory, 0 script errors in every suite.

| Suite | Result |
| --- | --- |
| `verify_v050_character_state` (new) | 147 / 0 |
| `verify_v050_presentation_integration` | 39 / 0 |
| `verify_v050_phase5_motion` | 164 / 0 |
| `verify_v041_mp_integrity` | 22 / 0 |
| `verify_progression_mp` | all passed |
| `verify_cinematic_system` | all passed |
| `verify_v043_player_experience` | 97 / 0 |
| `verify_blender_vfx` | all passed |
| `verify_v0431_tutorial_recovery` | 49 / 0 |
| `verify_phase5a_fr002_fr003` | 146 / 0 |
| `verify_phase5b_tutorial_polish` | 37 / 0 |
| `python tools/validate_ai_studio.py --require-report` | 0 errors, 0 warnings |
| `verify_master_overhaul` | **7 failures, pre-existing**: the same 7 occur with the six modified sources reverted to `1053a79` (Theodoric / ghost GLB expectations) |

Not run: the other `tools/verify_*.gd` suites in the repository.

The new suite covers: all seven states, valid/invalid transitions, priority, interruption,
canonical restoration, repeated events, stale generations, scene exit mid-animation, Reduced
Motion mid-transition, SP and MP integration, authority boundaries, frame-rate independence.

## 7. Visual QA (Visually Inspected)

`godot --rendering-driver opengl3 -s res://tools/capture_v050_character_state_gpu.gd` on an
RTX 4060, at 1366x768 and 1920x1080. Frames are in `screenshots/v050_phase5_task3/`
(git-ignored, local only). State is logged with each frame. Reviewed as contact sheets plus
selected full frames, so fine detail was not checked in every single image.

| Scenario | Frames | Result |
| --- | --- | --- |
| Idle, attack, attack → hit, hit → parry | `sp01`–`sp04` | Correct state; rig intact |
| Rapid changes, then settle | `sp05` | Back to idle, no offset |
| Reduced Motion idle and hit | `sp06`, `sp07`, `mp05` | Static pose; hit flash still readable |
| Attack → victory / defeat | `sp08`, `sp09`, `mp06` | Correct state |
| Finisher owns root; exit mid-collapse; re-entry | `sp10`, `sp11` | Fully restored |
| Six motion archetypes × idle/attack/hit/parry/defeat | `arch_*` | No layer separation or twist seen |
| MP seats from the player view | `mp01`–`mp06` | States logged correctly; poses barely readable |
| MP rig close-up, six poses | `mpclose_*` | Assembled rig stays intact |

Pose frames use a **review camera with the HUD hidden**. `sp00_gameplay_view` is the only
game-camera singleplayer frame.

### 7.1 Remaining visual defects and observations

1. **The rival is barely visible in the game-camera frame**: only a sliver above the card fan, partly under the suit banner. This task changes neither that camera nor the rival's resting position, but it limits how much of any character animation a player sees. The camera follows the mouse, so this needs a human check. *(Unverified against `1053a79`.)*
2. **PARRY and VICTORY are subtle** on 2.5D puppets; PARRY is hard to tell from IDLE in a still frame.
3. **MP poses are hard to read** from the player seat: nameplates cover the characters and the motion is small.
4. **MP hand cards do not follow the arms**, so a hand visibly leaves the card fan in ATTACK / PARRY.
5. **SP gloves drop below the card fan during an attack**; more noticeable now that the attack runs at full length.
6. **2.5D HIT recoil exposes the cut-off lower edge** of some puppets above the table (existing recoil amplitudes, unchanged).
7. The execution finisher VFX can cover much of the frame (existing effect).

No motion was judged in real time; timing and feel are **Unverified** until someone plays it.

## 8. Remaining limitations and technical debt

- A non-lethal parry-window strike emits no host event, so the defender holds PARRY until the window ends and shows no HIT. Adding the event is a host change, out of scope here.
- The player has no on-screen character in SP, so only the rival is presented.
- `battle_table_3d.gd` and `mp_battle_table_3d.gd` remain very large; no refactor was attempted.
- Camera effects other than those listed in 1.2 were not re-audited.
- Game Pace does not scale the character state durations (Task 4 territory).
- Tasks 4 and 5 were not started.

## 9. Commit

Implementation, tests and tracker: `114e60f6614e76aab093445de347ccb3cb2a80f5`.
(This line was added in the documentation commit that follows it.)
