extends SceneTree
## LIALO v0.5.0 Official Phase 5 — Animation, Idle Personality & Card Combat Feel Verification Suite.
## Verifies all 29 character archetype profiles, 2.5D planar registration vs 3D articulation,
## idle/thinking/attack/hit/victory/defeat reactions, UiMotion timing & pace hierarchy,
## CameraRecoilSpring & RegionalMap25D Reduced Motion parity, and BattleTable3D motion integration.

const MotionProfiles := preload("res://scripts/battle/character_motion_profiles.gd")
const CharacterRig3D := preload("res://scripts/battle/character_rig_3d.gd")
const UiMotion := preload("res://scripts/ui/ui_motion.gd")
const CamSpring := preload("res://scripts/camera_recoil_spring.gd")
const RegionalMap25D := preload("res://scripts/ui/regional_map_25d.gd")
const CinematicDirector := preload("res://scripts/cinematic_director.gd")
const Catalog := preload("res://scripts/lialo_catalog.gd")

var _passed: int = 0
var _failed: int = 0
var _failures: Array[String] = []


func _check(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		_failures.append(label)
		push_error("[VERIFY_V050_PHASE5 FAIL] " + label)


func _initialize() -> void:
	print("=== LIALO v0.5.0 Phase 5 Motion, Idle Personality & Combat Feel Suite ===")
	var watchdog := create_timer(45.0)
	watchdog.timeout.connect(func() -> void:
		push_error("TIMEOUT: verify_v050_phase5_motion exceeded 45s")
		quit(2)
	)
	call_deferred("_run_all")


func _run_all() -> void:
	_test_all_29_character_archetypes()
	_test_25d_planar_registration_vs_3d_articulation()
	_test_reaction_states_idle_thinking_attack_hit_outcomes()
	_test_ui_motion_hierarchy_and_card_3d_helpers()
	_test_reduced_motion_parity_across_systems()

	UiMotion.set_reduced_motion(false)
	print("VERIFY_V050_PHASE5_SUMMARY: %d passed, %d failed" % [_passed, _failed])
	if _failed > 0:
		for f in _failures:
			print("  FAIL: " + f)
		quit(1)
	else:
		print("VERIFY_V050_PHASE5_ALL_PASSED")
		quit(0)


func _test_all_29_character_archetypes() -> void:
	var profile_keys := CharacterRig3D.CHARACTER_3D_PROFILES.keys()
	_check(profile_keys.size() == 29, "CharacterRig3D defines all 29 character profiles (got %d)" % profile_keys.size())
	_check(MotionProfiles.CHARACTER_ARCHETYPES.size() == 29, "CharacterMotionProfiles maps all 29 characters explicitly")

	var seen_archetypes := {}
	for cid in profile_keys:
		var arch := MotionProfiles.get_archetype(str(cid))
		_check(arch in MotionProfiles.ALL_ARCHETYPES, "Character '%s' resolves to valid archetype '%s'" % [str(cid), arch])
		seen_archetypes[arch] = int(seen_archetypes.get(arch, 0)) + 1

	_check(seen_archetypes.size() == 6, "All 6 historical/dramatic movement archetypes are populated across the 29 cast members")

	# Verify distinct posture & breathing parameters across archetypes
	var p_caesar := MotionProfiles.get_profile("rim_caesar")
	var p_calico := MotionProfiles.get_profile("objavy_calico")
	var p_jindrich := MotionProfiles.get_profile("stredovek_jindrich")
	var p_hypatia := MotionProfiles.get_profile("antika_hypatia")
	var p_capone := MotionProfiles.get_profile("prohibicia_capone")
	var p_theo := MotionProfiles.get_profile("theodoric")

	_check(float(p_caesar["base_head_pitch"]) < 0.0, "Imperial Sovereign (rim_caesar) holds chin-raised regal posture")
	_check(float(p_calico["root_sway_amp"]) > float(p_caesar["root_sway_amp"]) * 2.0, "Corsair Trickster (objavy_calico) sways noticeably wider than Imperial Sovereign")
	_check(float(p_jindrich["breath_hz"]) > float(p_theo["breath_hz"]), "Martial Vanguard (stredovek_jindrich) breathes at brisker athletic cadence than Spectral Sage")
	_check(bool(p_hypatia["double_blink"]) and not bool(p_caesar["double_blink"]), "Scholar Mystic uses attentive double-blinks while Imperial Sovereign uses slow single blinks")
	_check(float(p_capone["shader_sway_mult"]) < float(p_calico["shader_sway_mult"]), "Syndicate Fixer stays cooler/stiller than Corsair Trickster")


func _test_25d_planar_registration_vs_3d_articulation() -> void:
	UiMotion.set_reduced_motion(false)

	# Build a 2.5D puppet node hierarchy matching BattleTable3D._spawn_25d_multi_puppet
	var rig_25d := Node3D.new()
	var torso_25d := Node3D.new(); torso_25d.name = "TorsoPivot"; rig_25d.add_child(torso_25d)
	var body_q := MeshInstance3D.new(); body_q.name = "CharacterWoodcut25D"; torso_25d.add_child(body_q)
	var head_25d := Node3D.new(); head_25d.name = "HeadPivot"; torso_25d.add_child(head_25d)
	var arm_l_25d := Node3D.new(); arm_l_25d.name = "ArmLPivot"; torso_25d.add_child(arm_l_25d)
	var arm_r_25d := Node3D.new(); arm_r_25d.name = "ArmRPivot"; torso_25d.add_child(arm_r_25d)
	var prop_q := MeshInstance3D.new(); prop_q.name = "PropLayer25D"; arm_r_25d.add_child(prop_q)
	var eye_l_25d := Node3D.new(); var eye_r_25d := Node3D.new()
	head_25d.add_child(eye_l_25d); head_25d.add_child(eye_r_25d)
	root.add_child(rig_25d)

	var pose_25d := CharacterRig3D.animate_character_rig(
		torso_25d, head_25d, arm_l_25d, arm_r_25d, eye_l_25d, eye_r_25d,
		2.4, 0.10, false, 0.5, 0.0, "objavy_calico", {"is_thinking": false}
	)
	_check(bool(pose_25d.get("is_25d", false)), "CharacterRig3D automatically detects 2.5D multi-layer puppet hierarchy")
	_check(absf(arm_r_25d.rotation_degrees.x) < 0.001 and absf(arm_r_25d.rotation_degrees.y) < 0.001,
		"2.5D PropLayer25D stays strictly planar (zero X/Y 3D shoulder twist warping cutout registration)")
	_check(absf(arm_r_25d.rotation_degrees.z) > 0.1 or arm_r_25d.position.z > 0.005,
		"2.5D PropLayer25D expresses card-play flourish cleanly via planar Z-roll and Z-depth pop")

	# Build a True-3D rig hierarchy (no CharacterWoodcut25D / PropLayer25D)
	var rig_3d := Node3D.new()
	var torso_3d := Node3D.new(); rig_3d.add_child(torso_3d)
	var head_3d := Node3D.new(); torso_3d.add_child(head_3d)
	var arm_l_3d := Node3D.new(); torso_3d.add_child(arm_l_3d)
	var arm_r_3d := Node3D.new(); torso_3d.add_child(arm_r_3d)
	var eye_l_3d := Node3D.new(); var eye_r_3d := Node3D.new()
	head_3d.add_child(eye_l_3d); head_3d.add_child(eye_r_3d)
	root.add_child(rig_3d)

	var pose_3d := CharacterRig3D.animate_character_rig(
		torso_3d, head_3d, arm_l_3d, arm_r_3d, eye_l_3d, eye_r_3d,
		2.4, 0.25, false, 0.5, 0.0, "stredovek_jindrich", {}
	)
	_check(not bool(pose_3d.get("is_25d", true)), "CharacterRig3D distinguishes True-3D sculpted rig from 2.5D puppet")
	_check(absf((pose_3d["arm_r_rot_deg"] as Vector3).x) > 5.0 and absf((pose_3d["arm_r_rot_deg"] as Vector3).y) > 5.0,
		"True-3D rig retains full 3D shoulder pitch & yaw articulation during card-play strike")

	rig_25d.queue_free()
	rig_3d.queue_free()


func _test_reaction_states_idle_thinking_attack_hit_outcomes() -> void:
	UiMotion.set_reduced_motion(false)
	var idle_p := MotionProfiles.evaluate_pose("rim_caesar", 1.2, false, {}, false)
	var think_p := MotionProfiles.evaluate_pose("rim_caesar", 1.2, false, {"is_thinking": true}, false)
	var atk_p := MotionProfiles.evaluate_pose("rim_caesar", 1.2, false, {"play_anim_t": 0.5}, false)
	var hit_p := MotionProfiles.evaluate_pose("rim_caesar", 1.2, false, {"recoil_t": 0.78}, false)
	var win_p := MotionProfiles.evaluate_pose("rim_caesar", 1.2, false, {"outcome": "rival_victory"}, false)
	var lose_p := MotionProfiles.evaluate_pose("rim_caesar", 1.2, false, {"outcome": "rival_defeat"}, false)

	_check((think_p["head_rot_deg"] as Vector3).x != (idle_p["head_rot_deg"] as Vector3).x, "Thinking state shifts head posture vs idle")
	_check((atk_p["arm_r_rot_deg"] as Vector3).x < (idle_p["arm_r_rot_deg"] as Vector3).x - 20.0, "Attack state drives decisive forward arm strike")
	_check(float(hit_p["root_lean_z_off"]) < -0.10 and float(hit_p["eye_scale_y"]) <= 0.35, "Hit recoil staggers root backward and winces eyes")
	_check((win_p["head_rot_deg"] as Vector3).x < (lose_p["head_rot_deg"] as Vector3).x - 15.0, "Victory vs Defeat outcomes produce opposite triumphant vs bowed head postures")


func _test_ui_motion_hierarchy_and_card_3d_helpers() -> void:
	UiMotion.set_reduced_motion(false)
	_check(UiMotion.DUR_MICRO < UiMotion.DUR_STAGE and UiMotion.DUR_STAGE < UiMotion.DUR_CARD, "UiMotion micro < stage < card hierarchy")
	_check(UiMotion.DUR_CARD < UiMotion.DUR_SLAM and UiMotion.DUR_SLAM < UiMotion.DUR_DRAW, "UiMotion card < slam < draw hierarchy")
	_check(UiMotion.DUR_DRAW < UiMotion.DUR_PANEL_OPEN and UiMotion.DUR_PANEL_OPEN < UiMotion.DUR_CALLOUT, "UiMotion draw < panel_open < callout hierarchy")
	_check(UiMotion.DUR_CALLOUT < UiMotion.DUR_REACTION and UiMotion.DUR_REACTION < UiMotion.DUR_VICTORY, "UiMotion callout < reaction < victory hierarchy")

	var d_fast := UiMotion.pace_duration(0.20, "fast")
	var d_norm := UiMotion.pace_duration(0.20, "normal")
	var d_rel := UiMotion.pace_duration(0.20, "relaxed")
	_check(d_fast < d_norm and d_norm < d_rel, "UiMotion.pace_duration scales fast < normal < relaxed without stalling")

	var card3d := Node3D.new()
	root.add_child(card3d)
	UiMotion.stage_card_3d_feedback(card3d, true)
	UiMotion.hop_card_3d(card3d, 1.0, true)

	var pill := Control.new()
	pill.size = Vector2(180, 40)
	root.add_child(pill)
	UiMotion.pulse_callout(pill)
	_check(is_instance_valid(card3d) and is_instance_valid(pill), "UiMotion 3D card stage/hop & 2D callout helpers execute cleanly")
	card3d.queue_free()
	pill.queue_free()


func _test_reduced_motion_parity_across_systems() -> void:
	UiMotion.set_reduced_motion(true)
	_check(UiMotion.is_reduced_motion() and UiMotion.motion_scale() == 0.0, "UiMotion reports Reduced Motion active and motion_scale == 0.0")

	# 1. CameraRecoilSpring must suppress 100% of camera shake, roll, pitch kick, and FOV punch
	var spring := CamSpring.new()
	spring.trigger_slam_tap(0)
	spring.trigger_score_recoil(950, 5.0, 1.4)
	spring.step(0.016)
	var cam := Camera3D.new()
	cam.h_offset = 0.05
	cam.v_offset = -0.04
	cam.rotation_degrees.z = 3.2
	root.add_child(cam)
	spring.apply_to_camera(cam)
	_check(cam.h_offset == 0.0 and cam.v_offset == 0.0 and cam.rotation_degrees.z == 0.0,
		"CameraRecoilSpring zeroes h_offset, v_offset, and Z-roll when Reduced Motion is ON")
	_check(spring.get_pitch_kick() == 0.0 and spring.get_fov_kick() == 0.0,
		"CameraRecoilSpring zeroes pitch kick and FOV zoom punch when Reduced Motion is ON")
	cam.queue_free()

	# 2. CharacterMotionProfiles must suppress continuous sway, shader wave, and 36Hz hit tremor
	var rm_pose := MotionProfiles.evaluate_pose("objavy_calico", 3.7, true, {"is_nervous": true, "recoil_t": 0.65}, true)
	_check(float(rm_pose["root_sway_z"]) == 0.0 and float(rm_pose["shader_sway_mult"]) == 0.0,
		"CharacterMotionProfiles eliminates continuous sway and shader distortion when Reduced Motion is ON")
	_check(float(rm_pose["torso_scale_y"]) == 1.0,
		"CharacterMotionProfiles calms torso breathing bounce when Reduced Motion is ON")

	# 3. UiMotion 3D card helpers settle immediately without scale overshoot
	var rm_card := Node3D.new()
	root.add_child(rm_card)
	UiMotion.stage_card_3d_feedback(rm_card, true, Vector3.ONE)
	_check(rm_card.scale.is_equal_approx(Vector3.ONE * 1.065), "stage_card_3d_feedback sets steady target scale immediately under Reduced Motion")
	UiMotion.hop_card_3d(rm_card, 1.0, true)
	_check(rm_card.scale.is_equal_approx(Vector3(1.06, 1.06, 1.06)), "hop_card_3d skips vertical/rotational bounce under Reduced Motion")
	rm_card.queue_free()

	# 4. RegionalMap25D instantiates cleanly and keeps pin rings steady at 1.0 scale under Reduced Motion
	var rmap := RegionalMap25D.new()
	root.add_child(rmap)
	var def_prof := Catalog.get_default_profile()
	rmap.open_region("stredovek", def_prof, "en")
	rmap._process(0.05)
	var rings_steady := true
	for r_pan in rmap._pin_rings:
		if is_instance_valid(r_pan) and not r_pan.scale.is_equal_approx(Vector2.ONE):
			rings_steady = false
	_check(rings_steady, "RegionalMap25D keeps city pin rings steady at Vector2.ONE under Reduced Motion")
	rmap.close_region()
	rmap.queue_free()

	# 5. CinematicDirector preloads UiMotion and instantiates cleanly
	var cine := CinematicDirector.new()
	root.add_child(cine)
	_check(not cine.is_playing(), "CinematicDirector instantiates cleanly with UiMotion Reduced Motion integration")
	cine.queue_free()
