# LIALO `v0.5.0` Visual Renaissance — Implementation Report (Official Phase 5)

**Branch:** `release/v0.5.0-visual-renaissance` (branched from `integration/v050-friend-updates` @ `3204a25`, Phase 0 @ `b19e2c9`)  
**Engine & Renderer:** Godot `4.7.2.stable` (`GL Compatibility` / OpenGL 3.3, NVIDIA GeForce RTX 4060)  
**Date:** 2026-12-08  
**Milestone Delivered:** **Official `v0.5.0` Phase 5 — Animation, Idle Personality & Card Combat Feel (Tasks 0–5, `READY FOR REVIEW`)**  
**Follow-Up Reports:** [`V050_PHASE5_TASK1_IMPLEMENTATION_REPORT.md`](V050_PHASE5_TASK1_IMPLEMENTATION_REPORT.md) · [`V050_PHASE5_TASK2_IMPLEMENTATION_REPORT.md`](V050_PHASE5_TASK2_IMPLEMENTATION_REPORT.md) · [`LIALO_PHASE5_TASK3_CHARACTER_STATE_REPORT.md`](LIALO_PHASE5_TASK3_CHARACTER_STATE_REPORT.md) · [`V050_PHASE5_TASK4_TASK5_IMPLEMENTATION_REPORT.md`](V050_PHASE5_TASK4_TASK5_IMPLEMENTATION_REPORT.md)

---

## 1. Phase 5 Dependency Audit & Honest Milestone State

Before writing code, all upstream `v0.5.0` milestones in [`V050_MASTER_PRODUCTION_PLAN.md`](V050_MASTER_PRODUCTION_PLAN.md) and [`V050_PRODUCTION_TRACKER.md`](V050_PRODUCTION_TRACKER.md) were audited:

| Phase | Milestone | Current Status | Impact on Phase 5 |
| :--- | :--- | :---: | :--- |
| **Phase 0** | Complete Production Audit & Asset Register | **VERIFIED** | Baseline inventory, contact sheets, and `tools/v050_asset_audit.py` verified. |
| **Phase 1** | Visual Gold Standard Vertical Slice (12 Assets) | **READY FOR REVIEW** | [`V050_VISUAL_GOLD_STANDARD.md`](V050_VISUAL_GOLD_STANDARD.md) locked & verified in sheets + OpenGL. |
| **Phase 2** | Character Renaissance (29 `2.5D` Rigs) | **READY FOR REVIEW** | All 8 `exp_*` desk slabs removed, 3 bottom wings tapered, Bartholomew glow warmed (`tools/v050_phase2_character_polish.py`). |
| **Phase 3** | Environment & World Renaissance (5 Eras + Act VI) | **READY FOR REVIEW** | `region_antika.png` parchment balanced; unused `era_icons.png` archived to `assets/_archive/misc_legacy/`. |
| **Phase 4** | Card, Relic & UI Renaissance | **READY FOR REVIEW** | `SPEC_ORACLE` & `SPEC_ERA_RA` fixed, `XVII..XXI` engraved, clay/neon `shop/*`, `REL_*`, `TRELIC_*` harmonized (`tools/v050_phase4_card_relic_polish.py`). |
| **Phase 5** | **Animation, Idle Personality & Card Combat Feel** | **READY FOR REVIEW** | Implemented as texture-agnostic modular systems running immediately across all 29 existing character rigs, 53 cards, Lobby duel sprites, and Campaign maps. Final `v0.5.0-alpha` Asset Lock gate remains contingent on Phases 1–4 art lock and foreground human playtest. |

---

## 2. Root-Cause Findings Fixed in Phase 5

1. **2.5D Prop & Head Cutout Planar Distortion Bug (`scripts/battle/character_rig_3d.gd`):**
   - `BattleTable3D._spawn_25d_multi_puppet` binds all 29 characters' 4-layer `768×1024` 2D cutout quads (`CharacterWoodcut25D`, `HeadLayer25D`, `PropLayer25D`) to `opp_torso_node`, `opp_head_node`, and `opp_arm_right_node`.
   - Previously, `CharacterRig3D.animate_character_rig` applied 3D sculpted shoulder angles (`Vector3(16.0 - reach * 34.0, -10.0, 8.0)`) to `arm_r`, pitching and yawing flat 2.5D `PropLayer25D` quads out of planar registration with `L1_torso`.
   - **Fix:** `CharacterRig3D.animate_character_rig` now automatically detects 2.5D multi-layer puppets vs True-3D sculpted GLB rigs. 2.5D puppets stay strictly planar (`arm_r.rotation_degrees.x == 0`, `y == 0`) and express motion through crisp 2.5D Z-roll, XY parallax, Z-depth pop, and shader `sway_amp` modulation, while True-3D GLB rigs retain full 3D shoulder/neck pitch, yaw, and roll.
2. **Uniform Movement Across All 29 Characters:**
   - Previously, all 29 rivals shared one hardcoded sine loop (`spd = 1.35`, `amp = 0.010`, `blink = 4.2s`) with no thinking anticipation, no victory/defeat postures, and no historical archetype personality.
3. **`Reduced Motion` Accessibility Gaps Across 3D Combat, Cinematics, Campaign & Lobby:**
   - `CameraRecoilSpring` previously applied 100% of camera shake, Z-roll (`±4.5°`), pitch kicks, and FOV zoom punches even when `Reduced Motion` was enabled.
   - `CinematicDirector` previously ran 88–95 Hz camera shake (`electric_jitter`, `shatter_snap`), Dutch roll, and 42–48 rad/s rig tremors regardless of `Reduced Motion`.
   - `BattleTable3D` previously ran `Engine.time_scale = 0.25` micro-hitstops, 36–48 rad/s recoil vibrations, and continuous HUD banner scale pulses under `Reduced Motion`.
   - `RegionalMap25D` and `DownpourRoot` lobby cutout duels previously ran continuous mouse parallax, pulsing pin rings, and duel recoil bounces under `Reduced Motion`.

---

## 3. Architecture & What Changed

### Created Modules & Suites
- [`scripts/battle/character_motion_profiles.gd`](scripts/battle/character_motion_profiles.gd) (`class_name CharacterMotionProfiles`):
  - Maps all **29** characters explicitly across **6** movement archetypes with deterministic per-character phase offsets (`get_phase_offset`), periodic signature idle quirks, double- vs single-blink curves, and full state transitions (`idle`, `is_nervous`, `is_thinking`, `play_anim_t` attack, `recoil_t` hit, `rival_victory`, `rival_defeat`):
    1. `spectral_sage` (`theodoric`, `exp_unnamed_scribe`) — slow ethereal float-breath (`1.06 Hz`), lantern/quill counterbalance, `5.1s` slow blink.
    2. `scholar_mystic` (`antika_khaemwaset`, `antika_amenhotep`, `antika_hypatia`, `stredovek_enrico`, `exp_ptolemos`, `exp_zdislava`, `exp_vaelen`) — contemplative head-cock scroll-reading quirk, attentive double-blinks when thinking.
    3. `imperial_sovereign` (`antika_ramesses`, `rim_flavius`, `rim_cassius`, `rim_caesar`, `stredovek_karel`, `objavy_norrington`, `exp_vexillus`) — chin-raised regal posture (`-2.2°`), minimal disciplined sway, authoritative decree slash.
    4. `martial_vanguard` (`rim_crixus`, `stredovek_bohus`, `stredovek_jindrich`, `prohibicia_warden`) — forward combat stance (`+5.2°`), athletic `1.48 Hz` breath, heavy shoulder-driven strike, braced guard recoil.
    5. `corsair_trickster` (`objavy_calico`, `objavy_bartholomew`, `objavy_anne_bonny`, `exp_barnabas`, `exp_barnacle_bob`) — rolling sea-legs Z-sway, jaunty wrist/cutlass flourish quirk, dramatic spin-back stagger.
    6. `syndicate_fixer` (`prohibicia_nitti`, `prohibicia_guzik`, `prohibicia_capone`, `exp_tommy_twohats`) — cool low-sway 1929 speakeasy composure, calculated side-eye scan, lapel/glasses micro-adjust, snapped wrist card-deal flick.
- [`tools/verify_v050_phase5_motion.gd`](tools/verify_v050_phase5_motion.gd): 61-assertion headless verification suite covering all 29 character mappings, 6 archetypes, 2.5D planar registration vs 3D articulation, combat reaction states, `UiMotion` timing/pace hierarchy, and cross-system `Reduced Motion` compliance.
- [`tools/capture_v050_phase5_gpu.gd`](tools/capture_v050_phase5_gpu.gd): Real-GPU OpenGL 3.3 visual QA capture suite (`1366×768` and `1920×1080`).

### Modified Core Scripts
- [`scripts/ui/ui_motion.gd`](scripts/ui/ui_motion.gd): Extended unified timing hierarchy (`DUR_MICRO = 0.11s`, `DUR_STAGE = 0.13s`, `DUR_PANEL_CLOSE = 0.15s`, `DUR_CARD = 0.16s`, `DUR_SLAM = 0.17s`, `DUR_TAB = 0.18s`, `DUR_DRAW = 0.20s`, `DUR_PANEL_OPEN = 0.22s`, `DUR_CALLOUT = 0.26s`, `DUR_REACTION = 0.28s`, `DUR_VICTORY = 0.36s`), added `motion_scale()`, `pace_duration()`, `pulse_callout()`, `stage_card_3d_feedback()`, and `hop_card_3d()`.
- [`scripts/camera_recoil_spring.gd`](scripts/camera_recoil_spring.gd): Enforced `UiMotion.is_reduced_motion()` parity across `trigger_slam_tap`, `trigger_score_recoil`, `step`, `apply_to_camera`, `get_pitch_kick`, and `get_fov_kick`.
- [`scripts/battle/character_rig_3d.gd`](scripts/battle/character_rig_3d.gd): Upgraded `animate_character_rig` to evaluate `CharacterMotionProfiles` with automatic 2.5D vs 3D hierarchy detection and backward-compatible parameters.
- [`scripts/battle_table_3d.gd`](scripts/battle_table_3d.gd): Wired `_opp_char_id`, rival `is_thinking`, and victory/defeat outcomes into `animate_character_rig` and `opp_silhouette_root`; modulated 2.5D shader `sway_amp` per archetype/accessibility; routed card staging and scoring hops through `UiMotion.stage_card_3d_feedback`, `UiMotion.pulse_callout`, and `UiMotion.hop_card_3d`; guarded micro-hitstop and recoil shakes under `Reduced Motion`.
- [`scripts/cinematic_director.gd`](scripts/cinematic_director.gd): Suppressed camera shake, Dutch roll, FOV punch, and 42–48 rad/s pose tremors under `UiMotion.is_reduced_motion()`.
- [`scripts/ui/regional_map_25d.gd`](scripts/ui/regional_map_25d.gd): Added `UiMotion.attach_hover_lift` to top-bar map controls and enforced `Reduced Motion` calm state across mouse parallax, pin rings, compass rose, clouds, and caravan trail dashes.
- [`scripts/downpour_root.gd`](scripts/downpour_root.gd): Enforced `UiMotion.is_reduced_motion()` calm state across main lobby cutout card duels.

---

## 4. Verification Evidence

All automated tests were executed under isolated `LIALO_TEST_PROFILE_DIR` (leaving `%APPDATA%\Godot\app_userdata\LIALO — Fujira Studios\` untouched) with `NotificationTimeoutSeconds <= 120`:

### Tested (Automated Headless & Validators)
- `tools/verify_v050_phase5_motion.gd`: **`61 passed, 0 failed`** (`EXIT_CODE = 0`)
- `tools/verify_engine_30.gd`: **`28 passed, 0 failed`** (`EXIT_CODE = 0`)
- `tools/verify_v043_player_experience.gd`: **`97 passed, 0 failed`** (`EXIT_CODE = 0`)
- `tools/verify_v0431_tutorial_recovery.gd`: **`49 passed, 0 failed`** (`EXIT_CODE = 0`)
- `tools/verify_phase5a_fr002_fr003.gd`: **`146 passed, 0 failed`** (`EXIT_CODE = 0`)
- `tools/verify_audio_mix.gd`: **`26 passed, 0 failed`** (`EXIT_CODE = 0`)
- `python tools/verify_i18n.py --require-all-10`: **`3,247` keys × `10` locales, `0` errors**
- `python tools/validate_ai_studio.py --require-report`: **`0` errors, `0` warnings**

### Visually Inspected (Real-GPU OpenGL 3.3, NVIDIA GeForce RTX 4060)
Captured via `Godot.exe --rendering-driver opengl3 -s tools/capture_v050_phase5_gpu.gd` and inspected directly via `read_file`:
1. `screenshots/v050_phase5_qa/01_phase5_battle_theodoric_staging_1366x768.png` (`1366×768`) — Theodoric (`spectral_sage`) 2.5D multi-layer rig seated cleanly behind table + staged paired Eights combo lift & HUD clearance.
2. `screenshots/v050_phase5_qa/02_phase5_battle_corsair_attack_1920x1080.png` (`1920×1080`) — Act IV Corsair (`corsair_trickster`) planar 2.5D card-play flourish without prop-layer twist distortion.
3. `screenshots/v050_phase5_qa/03_phase5_battle_bohemia_hit_recoil_1920x1080.png` (`1920×1080`) — Act III Bohemia Boss (`imperial_sovereign`) hit recoil & warm woodcut `hit_flash` at high player threat.
4. `screenshots/v050_phase5_qa/04_phase5_campaign_bohemia_reduced_motion_1920x1080.png` (`1920×1080`) — Bohemia `RegionalMap25D` with `Reduced Motion` enabled (steady non-bouncing city pin rings, zero parallax drift, crisp 1080p framing).

---

## 5. Human-Playtest Checklist (Required Before Final `v0.5.0-alpha` Sign-Off)

Because background automation cannot substitute for real human foreground mouse/keyboard game-feel evaluation, execute this 8-minute foreground desktop playtest in `D:\downpour-godot`:

- [ ] **1. Lobby & Options (`Reduced Motion` OFF -> ON):** Observe the main lobby woodcut card duel in normal mode, then toggle **Options -> Accessibility -> Reduced Motion ON** and confirm spectator card bobbing and clash shake immediately calm without hiding the cards or fighters.
- [ ] **2. Campaign Regional Map (`RegionalMap25D`):** Enter **Medieval Bohemia (Crown Road)**. Verify top-bar buttons (`← WORLD MAP`, `DECK`, `SHOP`, `CONTRACTS`) have crisp `UiMotion` hover lift with normal motion, and steady highlight-only hover + zero mouse-parallax drift when `Reduced Motion` is ON.
- [ ] **3. Archetype Idle Personality Comparison:**
  - Start **Practice Duel** against **Magister Theodoric** (`spectral_sage`): observe calm float-breathing and lantern poise.
  - Enter **Act II Rome (Caesar / Cassius — `imperial_sovereign`)** vs **Act IV Exploration (Calico Jack / Anne Bonny — `corsair_trickster`)**: confirm Caesar holds an upright, haughty chin-raised posture while Calico Jack exhibits rolling sea-legs swagger and jaunty prop flourishes.
- [ ] **4. Card Staging & Combo-Slam Feel (`1×`, `1.5×`, `2×` Pace):** Right-click / stage two Eights or two Aces; verify the snappy `UiMotion.stage_card_3d_feedback` pop and `stack_action_bar` callout pulse, then launch the Combo-Slam across `Relaxed`, `Normal`, and `Fast` game pace settings to confirm crisp impact without turn-cadence sluggishness.
- [ ] **5. Hit, Thinking & Victory/Defeat Reactions:** Observe the opponent's subtle thinking lean during their turn, backward recoil + wince on heavy Combo-Slam hits, and final bowed defeat (or triumphant victory) posture at match end.
- [ ] **6. Combat & Cutscene `Reduced Motion` Comfort Check:** Play one `SPEC_*` Power Card cutscene and one 2× Combo-Slam with **Reduced Motion ON**; confirm zero camera shake, zero FOV punch, zero `Engine.time_scale` hitch, and clear readable score/damage callouts.
