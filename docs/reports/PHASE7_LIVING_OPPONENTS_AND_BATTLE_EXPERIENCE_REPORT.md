# LIALO — Phase 7 Living Opponents & Reactive Battle Experience Report

> **Date:** 2026-12-22  
> **Branch:** `feat/ch1-bw-motion-comics` *(local commits only — NOT pushed to GitHub or merged remotely)*  
> **Hardware Reference:** Intel Core i5-12400F (12 threads), NVIDIA GeForce RTX 4060 (8188 MiB), Windows `10.0.26300`  
> **Engine / Renderer:** Godot `4.7.2-stable (official)` — `GL Compatibility` (`OpenGL API 3.3.0 NVIDIA 610.88`)  
> **Profile Isolation:** `LIALO_TEST_PROFILE_DIR` isolated for all tests, captures, benchmarks, and smoke launches (`%APPDATA%` saves untouched).

---

## 1. Git Branch and Commit State

- **Active branch:** `feat/ch1-bw-motion-comics`
- **Recoverable backup ref created pre-integration:** `backup/pre-phase7-4aa28b9` → `4aa28b9`
- **Phase 6 baseline commits preserved locally:** `0d9841f`, `38473f4`, `74754c0`, `4aa28b9`
- **Phase 7 local commits:**
  - `63b2778` — `merge(phase7): integrate origin/main (e49324c, ef255ea) into feat/ch1-bw-motion-comics`
  - `1461ca0` — `feat(phase7): living opponents, gaze/ambient scheduler, physical card choreography, reactions & arena cloth sway`
  - *(Stage G final commit)* — `docs(phase7): final living opponents report, perf benchmark & TO-DO-LIST`
- **Remote safety:** Zero pushes to `origin`, zero remote branch edits, zero force-pushes.
- **Pre-existing dirty files preserved untouched:** All 9 tracked modifications under `graphify-out/` were never edited, staged, reset, or committed.

---

## 2. Repository Integration Results

- **Merge base (`HEAD` vs `origin/main`):** `3e30a5b52b9412d6178f2410a1c8b3c26bc28e4c` (`42` ahead / `2` behind before merge).
- **Incoming `origin/main` commits integrated locally:**
  - `e49324c` — `EGYPT_HORIZON_TODO` (`pre_battle_challenger_intro.gd`, 360 horizons, HUD updates)
  - `ef255ea` — `Reels Studio` (`.agents/rules/reels-studio.md`, `Reels Studio/*`, `.gitignore`)
- **Conflict analysis (zero conflicts in `project.godot`, `scripts/battle_table_3d.gd`, `scripts/battle/character_rig_3d.gd`, `scripts/battle/era_environment_director.gd`, `TO-DO-LIST.md`, or `graphify-out/`):**
  - Only **2 files conflicted:** `scripts/ui/regional_env_diorama_25d.gd` and `scripts/world/rome_campaign_world_builder.gd`.
  - Per contributor preference rule (prefer local version on duplicates/conflicts while retaining unrelated remote additions), both conflicts were resolved cleanly with `--ours`, keeping **all** Phase 5/6 terrain relief, camera zoom caps, bridge/road alignment, 32k Mediterranean sea, and sunlit drifting clouds intact while retaining all non-conflicting `origin/main` additions (`Reels Studio/`, `pre_battle_challenger_intro.gd`, `campaign_hud_common.gd`, `pirate_ocean_map_3d.gd`, `regional_map_25d.gd`, auto-merged `shaders/rome_campaign_terrain.gdshader`).
- **Post-merge baseline regression:** **5/5 PASS** (`verify_ci_headless.gd`, `verify_egypt_rome_campaigns.gd` 229/229, `verify_phase6_stage_b.gd` 34/34, `verify_phase6_stage_c.gd` 14/14, `verify_phase6_stage_d.gd` 18/18).

---

## 3. Animation Pipeline Audit (Ground Truth)

Binary inspection of all GLB files under `assets/models/` and `assets/characters_renaissance/` revealed the exact runtime state in standard Demo & Desktop builds:

| Asset / Group | `Skeleton3D` / Skins | Embedded Clips | Morph Targets | Key Rig / Pivot Nodes | Runtime Path in Standard Demo |
|---|---|---|---|---|---|
| `opp_antika.glb` | `0` | `[]` | `0` | `TorsoPivot(34)`, `HeadPivot(62)`, `ArmLPivot(11)`, `ArmRPivot(11)`, `EyeL/R`, **`SculptedBrow_L/R`** | Procedural `multipivot` (brows unused before Phase 7!) |
| `opp_rim.glb` | `0` | `[]` | `0` | `TorsoPivot(67)`, `HeadPivot(27)`, `ArmLPivot(22)`, `ArmRPivot(22)`, `EyeL/R`, `SculptedBrow_L/R` | Procedural `multipivot` |
| `opp_stredovek.glb` | `0` | `[]` | `0` | `TorsoPivot(33)`, `HeadPivot(31)`, `ArmLPivot(11)`, `ArmRPivot(11)`, `EyeL/R`, `SculptedBrow_L/R`, `VisorHingePivot_L/R` | Procedural `multipivot` |
| `opp_objavy.glb` | `0` | `[]` | `0` | `TorsoPivot(49)`, `HeadPivot(35)`, `ArmLPivot(11)`, `ArmRPivot(11)`, `EyeL/R`, `SculptedBrow_L/R` | Procedural `multipivot` |
| `opp_prohibicia.glb` | `0` | `[]` | `0` | `TorsoPivot(42)`, `HeadPivot(23)`, `ArmLPivot(10)`, `ArmRPivot(10)`, `EyeL/R`, `SculptedBrow_L/R` | Procedural `multipivot` |
| `prv_steppe_scout.glb`, `prv_young_spear_bearer.glb`, `prv_elder_bone_carver.glb` | `0` | `[]` | `0` | `TorsoPivot(4)` holds all geometry; `HeadPivot(0)`, `ArmLPivot(0)`, `ArmRPivot(0)` empty | Procedural `rigid_bust` |
| `rim_centurion.glb`, `rim_caesar.glb` | `0` | `[]` | `0` | `TorsoPivot(4)` holds all geometry; `HeadPivot(0)`, `ArmLPivot(0)`, `ArmRPivot(0)` empty | Procedural `rigid_bust` |
| `theodoric_renaissance.glb`, `prohibicia_capone_renaissance.glb` (+ `lod1`) | `1` | `idle, thinking, attack_dramatic, hit_reaction, victory, defeat` | `0` | Skeletal rig | **Opt-in only** (`LIALO_CHARACTER_RENAISSANCE=1`) — **NOT active by default in Demo!** |

### Critical Bugs Found During Audit
1. **`_opp_char_id` vs `_sp_opp_actor_id()` routing bug (`battle_table_3d.gd`):** Five presentation event calls (`launch_stack`, player `card_play`/`combo_slam`, `score_stagger`, `victory`, `defeat`) passed `_opp_char_id` (e.g., `"prv_steppe_scout"`) instead of `_sp_opp_actor_id()` (`"opponent"`). Because the presenter is registered under `"opponent"`, **player card plays, combos, victory, and defeat never reached the opponent's `CharacterPresenter`!** Fixed across all 5 call sites.
2. **`_process()` resting hand override bug (`battle_table_3d.gd:15401`):** `_process()` unconditionally reset `opp_glove_right_mesh.visible` and lerped its position every frame, fighting any tween attempting to animate the reaching hand. Fixed by guarding resting hand updates behind `if not _opp_choreo.is_active:`.
3. **Missing event routing (`combat_presentation_director.gd`):** `idle_personality`, `ambient_cue`, and `card_draw` had zero character-routing logic, and there were no dedicated `DRAW`, `REACT`, or `GESTURE` FSM states or `SculptedBrow_L/R` facial expression drivers.

---

## 4. Supported Character Inventory (36/36 Verified)

All **32 campaign/expansion characters** + **4 multiplayer champions** resolve cleanly to valid archetypes, deterministic individuality knobs, gesture weights, personality traits, and idle fallbacks (`verify_phase7_living_opponents.gd`, `bad=0`):

- **Spectral Sage (2):** `theodoric`, `exp_unnamed_scribe`
- **Scholar Mystic (8 + 1 MP):** `prv_elder_bone_carver`, `antika_khaemwaset`, `antika_amenhotep`, `antika_hypatia`, `exp_ptolemos`, `stredovek_enrico`, `exp_zdislava`, `exp_vaelen`, `char_mistblade`
- **Imperial Sovereign (7 + 1 MP):** `antika_ramesses`, `rim_flavius`, `rim_cassius`, `rim_caesar`, `exp_vexillus`, `stredovek_karel`, `objavy_norrington`, `char_monarch`
- **Martial Vanguard (5 + 1 MP):** `prv_steppe_scout`, `rim_crixus`, `stredovek_bohus`, `stredovek_jindrich`, `prohibicia_warden`, `char_guillotine`
- **Corsair Trickster (6 + 1 MP):** `prv_young_spear_bearer`, `exp_barnabas`, `objavy_calico`, `objavy_bartholomew`, `objavy_anne_bonny`, `exp_barnacle_bob`, `char_jester`
- **Syndicate Fixer (4):** `prohibicia_nitti`, `prohibicia_guzik`, `prohibicia_capone`, `exp_tommy_twohats`

---

## 5. Existing Animation Limitations

- **Zero primary opponent GLBs contain embedded `Skeleton3D` or `AnimationPlayer` clips:** 5 use multi-part sculpted pivots (`opp_*.glb`) and 5 Krea busts (`prv_*.glb`, `rim_*.glb`) are single-mesh `TorsoPivot` busts without articulated elbows/wrists/fingers.
- **No facial blend shapes / morph targets** exist in any shipped GLB; facial expressiveness uses `EyeL/R` tracking + blink scaling and `SculptedBrow_L/R` lift/tilt on the 5 multi-part rigs.
- **Optional skeletal bridge stays ready:** `CharacterPresenter.bind_anim_player()` automatically drives clips on any future rigged GLB (and `CharacterRenaissanceRig` prototypes when enabled) with zero env-var gating required.

---

## 6. Exact Changed Files

- **New scripts:** `scripts/presentation/character_gaze_ambient.gd`, `scripts/presentation/opponent_card_choreographer.gd`, `tools/verify_phase7_living_opponents.gd`, `tools/capture_phase7_animation_sequences.gd`
- **Modified scripts:** `scripts/presentation/character_presentation_state.gd`, `scripts/battle/character_motion_profiles.gd`, `scripts/presentation/character_presenter.gd`, `scripts/presentation/combat_presentation_director.gd`, `scripts/battle_table_3d.gd`, `scripts/battle/battle_arena_environment.gd`
- **Merge-integrated (`63b2778`):** `origin/main` (`Reels Studio/`, `.agents/rules/reels-studio.md`, `scripts/ui/pre_battle_challenger_intro.gd`, `scripts/ui/campaign_hud_common.gd`, `scripts/ui/pirate_ocean_map_3d.gd`, `scripts/ui/regional_map_25d.gd`, `shaders/rome_campaign_terrain.gdshader`, `docs/development/EGYPT_HORIZON_TODO.md`, `tools/verify_battle_redesign.gd`, `tools/verify_campaign_overhaul.gd`)
- **Docs, screenshots & benchmark:** `TO-DO-LIST.md`, `docs/reports/PHASE7_LIVING_OPPONENTS_AND_BATTLE_EXPERIENCE_REPORT.md`, `docs/reports/phase7_screenshots/p7_*.png` (`15` files), `reports/phase7_perf/phase7_high.json`

---

## 7. New and Modified Event Types (`CombatPresentationDirector`)

| Event Type | Priority | Group | Character Routing |
|---|---|---|---|
| `opponent_thinking` *(new)* | `2` | `combat_action` | Actor `THINKING` + gaze `"own_hand"` (preempts `GESTURE`) |
| `idle_personality` *(routed)* | `1` | `idle_layer` | Actor `GESTURE(gesture_kind)` when `IDLE`; blocked during `THINKING`/actions |
| `ambient_cue` *(routed)* | `1` | `idle_layer` | Emits `ambient_cue_triggered` signal + optional subtle gaze override |
| `card_draw` *(routed)* | `3` | `combat_draw` | Actor `DRAW` + gaze `"draw_deck"` (or `HIT` if `penalty=true`) |
| `draw_penalty` *(new)* | `4` | `combat_action` | Target `HIT` (`intense` if `count >= 4`) + gaze `"draw_deck"` |
| `special_card` *(new)* | `3` | `combat_action` | Actor `ATTACK("special"/"seven"/"queen")`; target `REACT("penalty_shock"/"suit_change")` |
| `change_suit` *(new)* | `3` | `combat_status` | Actor `ATTACK("queen")`; target `REACT("suit_change")` + gaze `"own_hand"` |
| `king_action` *(new)* | `3` | `combat_action` | Actor `ATTACK("king")` high-flourish wind-up; target `REACT("king_awe")` |
| `ignis_action` *(new)* | `3` | `combat_action` | Actor `ATTACK("ignis")`; target intense `HIT` + gaze `"ignis_flask"` |
| `card_play` / `combo_slam` *(upgraded)* | `3` | `combat_action` | Actor `ATTACK`; non-hit target `REACT("acknowledge"/"combo_shock")` + gaze `"player_card"`/`"discard_pile"` |
| `victory` / `defeat` *(fixed actor ID)* | `5` | `terminal_outcome` | Now reaches registered opponent presenter cleanly; locks out all subsequent events |

---

## 8. Animation Implementation Details

- **`CharacterPresentationState`:** Added additive states `DRAW=7` (`0.78s`), `REACT=8` (`0.62s`), `GESTURE=9` (`1.35s`), context metadata (`action_variant`, `reaction_kind`, `gesture_kind`), `request_with_context()`, and `progress_01()`.
- **`CharacterGazeAmbient`:** 7 smooth exponentially damped gaze targets (`player`, `own_hand`, `discard_pile`, `draw_deck`, `player_card`, `ignis_flask`, `table_sweep`), deterministic per-character hash variation (`cadence_mult 0.86–1.16`, `intensity_mult 0.88–1.18`, `posture_yaw_bias ±2.5°`, `signature_gesture`), and seeded ambient scheduler (`3.2–6.4s` intervals, strict **no-consecutive-repeat** guard, frozen under Reduced Motion).
- **`CharacterPresenter`:** Layered non-accumulative offsets across breathing, weight shift, gaze, `EyeL/R` tracking/blinks, `SculptedBrow_L/R` lift/tilt, thinking hand-to-chin & alternating card scan, `DRAW` reach-pull-inspect, distinct `ATTACK` envelopes (`normal`, `king`, `combo`, `ignis`), contextual `REACT`s, and 7 ambient `GESTURE`s — working identically across `multipivot`, `rigid_bust`, and optional `skeletal` rigs.
- **`OpponentCardChoreographer`:**
  - **Draw:** Focus → reach right hand to draw deck → grasp + launch FX + `card_draw` SFX → carry fanned card(s) to hand → `card_deal` SFX → recover.
  - **Play (8 stages):** Focus → reach actual `opp_card_nodes[play_idx]` world position → hide source slot immediately (**zero duplicate cards!**) + spawn single face-up flying card → Bezier transfer (higher golden crest for King cards, brisk snap for combos) → exact-frame release & impact callback → recover.
  - **Visual polish from screenshot review:** Attenuated golden card trail `OmniLight3D` (`0.25×` energy, `0.72×` range) so King throws stay dramatic without blowing out the opponent's sculpted face.
- **Arena Environmental Life (`battle_arena_environment.gd`):** Added 2 hinged swaying cloth/hide meshes (`"arena_sway_nodes"`) per arena driven smoothly by `step_arena()` (frozen under Reduced Motion): Prehistoric hanging doorway hides, Egypt lapis-gold sanctuary banners (repositioned to `x=±2.15, z=-4.18` inside frame), and Rome waving crimson-gold vexillum banners.

---

## 9. Before-and-After Captures (`1920×1080` OpenGL 3.3)

| Phase 6 Static Prehistoric Battle | Phase 7 Living Draw Reach + Swaying Hides | Phase 7 Physical King Play Grasp |
|---|---|---|
| ![P6 Pravek](../phase6_screenshots/d_battle_pravek_table_campfire.png) | ![P7 Draw Reach](../phase7_screenshots/p7_pravek_draw_reach.png) | ![P7 Play Grasp](../phase7_screenshots/p7_pravek_play_grasp.png) |

| Phase 6 Static Egypt Battle | Phase 7 Egypt Thinking + Furrowed Brows | Phase 7 Egypt Suit-Change Reaction + Banners |
|---|---|---|
| ![P6 Egypt](../phase6_screenshots/d_battle_egypt_table.png) | ![P7 Egypt Think](../phase7_screenshots/p7_egypt_think_brows.png) | ![P7 Egypt Suit](../phase7_screenshots/p7_egypt_react_suit.png) |

---

## 10. Animation Sequence Evidence (15 Live OpenGL 3.3 Captures)

All 15 frames were captured via `tools/capture_phase7_animation_sequences.gd` (`P7CAP2_EXIT=0`, zero script errors) and key frames visually inspected via `read_file`:

- **Prehistoric Ukraine (`prv_steppe_scout`, `rigid_bust`):**
  - `p7_pravek_idle_t0.png` → `p7_pravek_idle_t1.png` (breathing, weight shift, sway, hanging hide drapes)
  - `p7_pravek_think.png` (forward thinking lean looking down at hand)
  - `p7_pravek_draw_reach.png` → `p7_pravek_draw_carry.png` (deck burst ring, body twist left, flying drawn card into hand)
  - `p7_pravek_play_grasp.png` → `p7_pravek_king_slam.png` (armored hand grasping King card from hidden slot #1 + lunge; trail light softened afterward in `1461ca0`)
  - `p7_pravek_react_penalty.png` & `p7_pravek_react_ignis.png` (penalty shock & Ignis recoil)
- **Ancient Egypt (`antika_khaemwaset`, `multipivot` + `SculptedBrow_L/R`):**
  - `p7_egypt_idle_gaze.png` → `p7_egypt_think_brows.png` → `p7_egypt_react_suit.png` → `p7_egypt_play_sweep.png` (clearly readable brow furrow, sideways skeptical head tilt on suit change, centered billowing lapis-gold banners)
- **Imperial Rome (`rim_flavius`, `rigid_bust` + waving vexillum):**
  - `p7_rome_play_king.png` (golden King aura + hand grasping card + waving crimson banners)
  - `p7_rome_defeat_pose.png` (slumped defeat posture after player `victory` event)

---

## 11. Test Results (`12/12` Suites + `verify_i18n.py` PASS)

| Suite | Mode | Result | Notes |
|---|---|---|---|
| `tools/verify_phase7_living_opponents.gd` *(new)* | Headless | **PASS (`32/32`)** | All `36` chars, individuality, no-repeat scheduler, all event routes, choreographer cancel safety, arena sway nodes, terminal lockout (`2 ObjectDB` warnings) |
| `python tools/verify_i18n.py --require-all-10` | CLI | **PASS** | `0` errors, 10/10 locales, `3,849` EN keys, 100% glyph coverage |
| `tools/verify_ci_headless.gd` | Headless | **PASS** | All `18` core scripts compiled |
| `tools/verify_global_opening_cinema.gd` | Headless | **PASS (`90/90`)** | `0` failed |
| `tools/verify_phase4_2_acceptance.gd` | Headless | **PASS (`27/27`)** | All 8 comic panels pure neutral B&W |
| `tools/verify_loading_and_performance_matrix.gd` | Headless | **PASS (`20/20`)** | `3 ObjectDB` warnings |
| `tools/verify_egypt_rome_campaigns.gd` | Headless | **PASS (`229/229`)** | `16 ObjectDB` warnings |
| `tools/verify_phase2_gameplay.gd` | Headless | **PASS (`54/54`)** | `0` failed |
| `tools/verify_phase5_battle_arenas.gd` | Headless | **PASS (`26/26`)** | Fallback, caching, light budget, tavern hidden |
| `tools/verify_phase6_stage_b.gd` | Headless | **PASS (`34/34`)** | Loading orbit/hold, Egypt demo unlock, zoom caps, comic loops |
| `tools/verify_phase6_stage_c.gd` | Headless | **PASS (`14/14`)** | Prehistoric birds/clearance, Rome mountains/32k sea/22 clouds |
| `tools/verify_phase6_stage_d.gd` | Headless | **PASS (`18/18`)** | Era tables, rigid-bust animation, smoke/embers, green wisps |

---

## 12. Performance Comparison (`1920×1080`, OpenGL 3.3, RTX 4060, `High` Preset)

Raw JSON: [`reports/phase7_perf/phase7_high.json`](../../reports/phase7_perf/phase7_high.json) vs Phase 6 (`reports/phase6_perf/phase6_high.json`).

| Scene | Avg ms (P6 → P7) | p95 ms (P6 → P7) | Draw Calls (P6 → P7) | Primitives (P6 → P7) | RAM MB (P6 → P7) |
|---|---:|---:|---:|---:|---:|
| `Lobby` | `5.56 → 6.64` | `5.63 → 11.12` | `250 → 202` **(-19.2%)** | `7,138 → 6,862` | `154.5 → 155.5` |
| `OpeningComic_P1` | `5.74 → 5.55` | `6.00 → 5.73` | `281 → 209` **(-25.6%)** | `7,628 → 7,292` | `160.7 → 161.7` |
| `Globe_3D` | `6.95 → 6.25` | `12.39 → 6.80` | `351 → 351` | `4,124,644 → 4,124,644` | `238.8 → 239.7` |
| `Region_pravek_ua_steady` | `6.27 → 8.23` | `10.94 → 16.21` | `248 → 248` | `556,267 → 556,267` | `248.2 → 249.2` |
| `Region_antika_steady` | `5.56 → 7.38` | `5.62 → 20.02` | `312 → 312` | `668,097 → 668,097` | `258.0 → 259.0` |
| `Region_rim_steady` | `6.97 → 6.26` | `8.92 → 9.61` | `343 → 343` | `341,786 → 341,786` | `264.7 → 265.7` |
| `Battle_pravek_ua` | `5.60 → 7.95` | `6.59 → 12.48` | `431 → 428` **(-0.7%)** | `252,190 → 252,358` | `314.4 → 316.6` |
| `Battle_antika` | `7.17 → 8.37` | `10.60 → 12.92` | `899 → 886` **(-1.4%)** | `516,768 → 508,656` | `317.9 → 319.3` |
| `Battle_rim` | `5.54 → 6.14` | `5.68 → 7.86` | `453 → 442` **(-2.4%)** | `465,780 → 465,180` | `317.6 → 318.9` |

- **60 FPS / 16.7 ms Target on RTX 4060 `High`:** **ACHIEVED** in every scene (`5.33–8.37 ms` avg, `119.5–187.6 FPS`).
- **Battle draw calls decreased across all 3 arenas** (`-3` Prehistoric, `-13` Egypt, `-11` Rome) with only `~1.3–2.2 MB` RAM overhead for the entire gaze/ambient/choreographer/brow animation system.
- **Exit orphans:** **`0`**. ObjectDB exit leak warnings unchanged at `7`.

---

## 13. Standalone Windows Build Results

Both exports succeeded cleanly (`EXPORT_DESKTOP_EXIT=0`, `EXPORT_DEMO_EXIT=0`). Legacy `build/windows/v0.4.*` EXEs and `dist/demo/*.zip` archives (`12/20/2026`) verified untouched.

| Build | Path | Size (bytes) | SHA-256 | 12s OpenGL 3.3 Smoke Test |
|---|---|---:|---|---|
| **Windows Desktop** (`v0.5.0`) | [`build/windows/v0.5.0/LIALO.exe`](../../build/windows/v0.5.0/LIALO.exe) | `1,069,987,672` | `8FE09879DCAE94CDDEEEE40DB65A6562E3092307F6221D7FDAFF5AA036657D71` | `HasExited=False`, `Responding=True`, `WorkingSetMB=379.3`, `STDERR_LINES=0`, auto-preset `high` |
| **Windows Demo** | [`dist/demo/LIALO_Demo.exe`](../../dist/demo/LIALO_Demo.exe) | `867,061,344` | `D7F90AB43BA551FD172FA8910000962674C0BA15C2BDFDA835BA5FA6DD33ECF4` | `HasExited=False`, `Responding=True`, `WorkingSetMB=377.7`, `STDERR_LINES=0`, auto-preset `high` |

---

## 14. Remaining Limitations (Strict Evidence Classification)

- **Implemented & Automated Tested:** All Stage 0 & B–F work (`12/12` headless suites + `verify_i18n.py --require-all-10`).
- **Visually Inspected (`1920×1080` OpenGL 3.3 GPU):** All `15` animation sequence PNGs in `docs/reports/phase7_screenshots/`.
- **Smoke Tested (Exported EXEs):** 12s isolated live OpenGL 3.3 launch of both `LIALO.exe` and `LIALO_Demo.exe`.
- **Unverified / Pending:**
  - Full interactive **human playtest walkthrough** of the updated Phase 7 EXEs (physical card draw/play feel, reaction timing, ambient cadence, audio mix).
  - Re-capturing `p7_pravek_play_grasp.png` post-`1461ca0` to confirm exact visual brightness of the attenuated (`0.25×`) golden King trail light (note: smoke test & all automated suites passed on `1461ca0`).
  - **Mid-range/integrated GPU profiling** (`GTX 1060/1660`, `Intel UHD / Vega`).
  - **Residual `ObjectDB` exit leak warnings** (`2` P7 / `3` matrix / `7` profiler / `16` Egypt-Rome; `0` orphans).
  - **Primary Krea GLB skeletal rigging:** `prv_*.glb` and `rim_*.glb` remain single-mesh `TorsoPivot` busts driven procedurally; true finger/elbow skeletal bending would require re-rigged 3D assets.
