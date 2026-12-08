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
const MpAnim := preload("res://scripts/mp/mp_anim_fx.gd")
const MpTable := preload("res://scripts/mp/mp_battle_table_3d.gd")
const MpAuthority := preload("res://scripts/mp/mp_authority.gd")
const MpConfig := preload("res://scripts/mp/mp_config.gd")
const CineDirector := CinematicDirector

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

	# Official Phase 5 Task 1: MP & Cinematic Reduced Motion Parity + Live Cancellation
	UiMotion.set_reduced_motion(false)
	Engine.time_scale = 1.0
	await _test_uimotion_policy_hook()
	await _test_mp_anim_fx_parity_and_cancel()
	await _test_mp_battle_table_parity_and_cancel()
	await _test_mp_authority_gameplay_parity()
	await _test_cinematic_director_parity_and_cancel()
	await _test_task4_shared_card_timing_and_dedup()

	UiMotion.set_reduced_motion(false)
	UiMotion.set_game_pace("normal")
	Engine.time_scale = 1.0
	MpAnim.clear_static_caches()
	CinematicDirector.clear_static_caches()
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


func _test_uimotion_policy_hook() -> void:
	var events: Array[bool] = []
	var cb := func(en: bool): events.append(en)
	UiMotion.register_reduced_motion_listener(cb)
	UiMotion.register_reduced_motion_listener(cb)
	UiMotion.set_reduced_motion(true)
	UiMotion.set_reduced_motion(true)
	UiMotion.set_reduced_motion(false)
	_check(events.size() == 2 and events[0] == true and events[1] == false, "UiMotion listener fires once per state change")
	UiMotion.unregister_reduced_motion_listener(cb)
	UiMotion.set_reduced_motion(true)
	_check(events.size() == 2, "Unregistered listener stops receiving events")
	UiMotion.set_reduced_motion(false)
	print("  OK 1: UiMotion shared policy hook verified")


func _test_mp_anim_fx_parity_and_cancel() -> void:
	var stage := Node3D.new()
	stage.name = "MpAnimTestStage"
	root.add_child(stage)
	await process_frame

	UiMotion.set_reduced_motion(false)
	var from_p := Vector3(0.0, 0.9, 1.1)
	var center := Vector3(0.0, 0.85, 0.0)
	var to_p := Vector3(0.0, 0.9, -1.1)
	MpAnim.play_card_flight_arc(stage, from_p, center, Color(0.92, 0.24, 0.26), 2)
	var flight_node := stage.get_node_or_null("MpCardFlightFx") as Node3D
	_check(flight_node != null, "MpCardFlightFx spawned when RM=false")
	for _f in range(6):
		await create_timer(0.025).timeout
	var rotated_mid := false
	if flight_node != null:
		for ch in flight_node.get_children():
			if ch is MeshInstance3D and (ch as MeshInstance3D).rotation_degrees.length() > 1.0:
				rotated_mid = true
	_check(rotated_mid, "RM=false card flight spins during arc")

	UiMotion.set_reduced_motion(true)
	var snapped_ok := true
	if flight_node != null:
		for ch in flight_node.get_children():
			if ch is MeshInstance3D and ch.has_meta("target_pos"):
				var tp := ch.get_meta("target_pos") as Vector3
				if ch.global_position.distance_to(tp) > 0.01 or ch.rotation_degrees.length() > 0.01:
					snapped_ok = false
	_check(snapped_ok, "Mid-flight RM=true snaps card slabs to canonical end_p with zero rotation")

	UiMotion.set_reduced_motion(false)
	var av := Node3D.new()
	av.position = Vector3(0.0, 0.0, 0.28)
	av.rotation_degrees = Vector3(0.0, 180.0, 0.0)
	stage.add_child(av)
	MpAnim.play_seat_hit_recoil(av, from_p, to_p, 1.3)
	for _f2 in range(3):
		await create_timer(0.02).timeout
	_check(av.position.distance_to(Vector3(0.0, 0.0, 0.28)) > 0.01, "RM=false seat recoil displaces avatar")
	UiMotion.set_reduced_motion(true)
	_check(av.position.distance_to(Vector3(0.0, 0.0, 0.28)) < 0.001, "Mid-recoil RM=true restores canonical avatar position")
	_check(av.rotation_degrees.distance_to(Vector3(0.0, 180.0, 0.0)) < 0.01, "Mid-recoil RM=true restores canonical avatar rotation")

	MpAnim.clear_static_caches()
	for ch in stage.get_children():
		if ch != av:
			ch.queue_free()
	await process_frame

	MpAnim.play_card_flight_arc(stage, from_p, center, Color(0.24, 0.56, 0.92), 3)
	var rm_flight := stage.get_node_or_null("MpCardFlightFx") as Node3D
	_check(rm_flight != null and bool(rm_flight.get_meta("reduced_motion", false)), "RM=true card flight tagged reduced_motion")
	var rm_flat := true
	if rm_flight != null:
		for ch in rm_flight.get_children():
			if ch is MeshInstance3D and ch.has_meta("target_pos"):
				var tp2 := ch.get_meta("target_pos") as Vector3
				if ch.global_position.distance_to(tp2) > 0.005 or ch.rotation_degrees.length() > 0.005:
					rm_flat = false
	_check(rm_flat, "RM=true card flight places slabs directly at end_p with zero rotation")

	MpAnim.play_seat_hit_recoil(av, from_p, to_p, 1.4)
	_check(av.position.distance_to(Vector3(0.0, 0.0, 0.28)) < 0.001, "RM=true seat hit recoil causes zero avatar displacement")

	MpAnim.play_combo_clash_volley(stage, from_p, center, to_p, Color.GOLD, 3)
	MpAnim.play_suit_shift_vortex(stage, center, Color.GREEN)
	MpAnim.play_parry_windup_arena(stage, to_p, center)
	MpAnim.play_shed_overdrive_nova(stage, from_p, center, [to_p])
	MpAnim.play_chronos_rewind_save(stage, from_p)
	MpAnim.play_bankai_arena_pillar(stage, from_p, Color.CYAN)
	var outline_count := 0
	for ch in stage.get_children():
		if bool(ch.get_meta("reduced_motion", false)) and ch != rm_flight:
			outline_count += 1
	_check(outline_count >= 7, "RM=true spawns static outline cues across MP FX (got %d)" % outline_count)

	stage.queue_free()
	await process_frame
	print("  OK 2: MpAnimFx Reduced Motion parity & mid-effect cancellation verified")


func _make_mock_public_state() -> Dictionary:
	return {
		"turn_seat": 0,
		"active_suit": "CERVEN",
		"pending_draw_stack": 0,
		"deck_count": 24,
		"match_over": false,
		"top_card": {"suit": "CERVEN", "rank": "9", "edition": "NORMAL"},
		"seats": [
			{"seat_idx": 0, "name": "Host", "hp": 120, "max_hp": 120, "shields": 3, "hand_count": 4, "deck_count": 24, "alive": true, "char_id": "CHAR_GUILLOTINE", "sword_skin": "SWORD_RUNE", "mist_cloaked": false},
			{"seat_idx": 1, "name": "Rival", "hp": 120, "max_hp": 120, "shields": 3, "hand_count": 4, "deck_count": 24, "alive": true, "char_id": "CHAR_MONARCH", "sword_skin": "SWORD_RUNE", "mist_cloaked": false},
		],
	}


func _test_mp_battle_table_parity_and_cancel() -> void:
	var tbl := MpTable.new()
	root.add_child(tbl)
	await process_frame
	tbl._on_public_state(_make_mock_public_state())
	await process_frame

	var sfx_heard: Array[String] = []
	tbl.play_sfx_requested.connect(func(s: String): sfx_heard.append(s))

	UiMotion.set_reduced_motion(false)
	Engine.time_scale = 1.0
	var play_evt := {
		"type": "CARD_PLAY",
		"from_seat": 0,
		"to_seat": 1,
		"cards": [
			{"suit": "CERVEN", "rank": "E", "edition": "KNIGHT"},
			{"suit": "ZALUD", "rank": "E", "edition": "NORMAL"},
			{"suit": "ZELEN", "rank": "E", "edition": "NORMAL"},
		],
		"dmg": 48,
		"combo_label": "Ace Trio",
		"has_sword": false,
		"is_knight": true,
		"pierce_shield": false,
	}
	tbl._on_vfx_event(play_evt)
	_check(tbl.cam_kick_shake > 0.1, "RM=false 3x CARD_PLAY triggers cam_kick_shake")
	_check(tbl.cam_spring.fov_vel < -1.0, "RM=false 3x CARD_PLAY triggers cam_spring recoil")
	_check(Engine.time_scale < 0.9, "RM=false 3x CARD_PLAY triggers hitstop time_scale")

	UiMotion.set_reduced_motion(true)
	_check(tbl.cam_kick_shake == 0.0, "Mid-effect RM=true clears cam_kick_shake")
	_check(tbl.cam_spring.pos_offset.length() == 0.0 and tbl.cam_spring.fov_offset == 0.0, "Mid-effect RM=true resets cam_spring")
	_check(is_equal_approx(Engine.time_scale, 1.0), "Mid-effect RM=true restores Engine.time_scale to 1.0")
	_check(absf(tbl.cam.rotation_degrees.z) < 0.01 and tbl.cam.h_offset == 0.0 and tbl.cam.v_offset == 0.0, "Mid-effect RM=true restores canonical camera roll/offsets")

	sfx_heard.clear()
	var log_before: int = tbl._combat_log_lines.size()
	tbl._on_vfx_event(play_evt)
	tbl._on_vfx_event({"type": "PARRY_DEFLECT", "from_seat": 1, "to_seat": 0, "dmg": 48})
	tbl._on_vfx_event({"type": "RAID_PHASE_SHIFT", "phase": 2, "telegraph": "INVERT_PULSE"})
	tbl._on_vfx_event({"type": "BANKAI_AWAKENING", "seat": 0, "build_id": "GUILLOTINE_ACES", "caster": "Host", "combo": []})
	tbl._play_mp_round_transition_anim(1, 2)
	tbl._process(0.016)

	_check(tbl.cam_kick_shake == 0.0, "RM=true combat events never set cam_kick_shake")
	_check(tbl.cam_spring.fov_vel == 0.0 and tbl.cam_spring.pos_vel.length() == 0.0, "RM=true combat events never trigger cam_spring recoil")
	_check(is_equal_approx(Engine.time_scale, 1.0), "RM=true combo slam never alters Engine.time_scale")
	_check("card_slam" in sfx_heard and "shield_reflect" in sfx_heard and "anim_combo_slam" in sfx_heard, "RM=true preserves MP combat audio cues")
	_check(tbl._combat_log_lines.size() >= log_before + 4, "RM=true preserves combat log entries")
	_check(is_instance_valid(tbl.calligraphic_banner_grp) and tbl.calligraphic_banner_grp.visible and tbl.calligraphic_banner_grp.scale.is_equal_approx(Vector2.ONE), "RM=true preserves readable banner at canonical scale (1,1)")
	_check(is_instance_valid(tbl.round_transition_ribbon) and tbl.round_transition_ribbon.scale.is_equal_approx(Vector2.ONE), "RM=true round transition ribbon avoids elastic scale")

	var has_dmg_label := false
	for ch in tbl.get_children():
		if ch is Label3D and ("+48" in (ch as Label3D).text or "MIRROR PARRY" in (ch as Label3D).text):
			has_dmg_label = true
			break
	_check(has_dmg_label, "RM=true preserves floating damage/callout Label3D text")

	tbl.queue_free()
	await process_frame
	print("  OK 3: MpBattleTable3D Reduced Motion parity & live cancellation verified")


func _run_deterministic_mp_duel(rm_enabled: bool) -> Dictionary:
	UiMotion.set_reduced_motion(rm_enabled)
	var auth := MpAuthority.new()
	var seats := [
		{"peer_id": 1, "name": "P1", "is_bot": false, "deck_cfg": {"char_id": "CHAR_GUILLOTINE"}},
		{"peer_id": -1, "name": "P2", "is_bot": true, "deck_cfg": {"char_id": "CHAR_MONARCH"}},
	]
	auth.setup_match(seats, {"game_mode": MpConfig.GAME_MODE_FFA})
	auth.active_suit = "CERVEN"
	auth.discard_pile = [{"suit": "CERVEN", "rank": "9", "pts": 9, "edition": "NORMAL"}]
	auth.seats[0]["hand"] = [
		{"suit": "CERVEN", "rank": "10", "pts": 10, "edition": "KNIGHT", "uid": 7001},
		{"suit": "GULA", "rank": "10", "pts": 10, "edition": "NORMAL", "uid": 7002},
	]
	auth.seats[1]["hand"] = [
		{"suit": "CERVEN", "rank": "8", "pts": 8, "edition": "NORMAL", "uid": 7003},
	]
	auth.turn_seat = 0
	auth.handle_play_cards(1, 0, [0, 1], 1, "")
	return {
		"p0_hp": int(auth.seats[0]["hp"]),
		"p1_hp": int(auth.seats[1]["hp"]),
		"p0_sh": int(auth.seats[0]["shields"]),
		"p1_sh": int(auth.seats[1]["shields"]),
		"p0_cards": (auth.seats[0]["hand"] as Array).size(),
		"turn_seat": int(auth.turn_seat),
		"discard_cnt": auth.discard_pile.size(),
	}


func _test_mp_authority_gameplay_parity() -> void:
	var res_off := _run_deterministic_mp_duel(false)
	var res_on := _run_deterministic_mp_duel(true)
	_check(res_off == res_on, "MpAuthority combat/scoring/turn progression identical with RM=false vs RM=true")
	print("  OK 4: MpAuthority gameplay parity verified")


func _test_cinematic_director_parity_and_cancel() -> void:
	var host := Node3D.new()
	host.name = "CineTestHost"
	root.add_child(host)

	var cam := Camera3D.new()
	cam.position = Vector3(0.0, 1.66, 1.52)
	cam.rotation_degrees = Vector3(-25.0, 0.0, 0.0)
	cam.fov = 60.0
	host.add_child(cam)
	var orig_tx := cam.transform
	var orig_fov := cam.fov

	var hud := Control.new()
	hud.size = Vector2(1280, 720)
	host.add_child(hud)

	var opp_root := Node3D.new()
	host.add_child(opp_root)
	var pivots := {}
	for pname in ["TorsoPivot", "HeadPivot", "ArmLPivot", "ArmRPivot", "EyeL", "EyeR"]:
		var pnode := Node3D.new()
		pnode.name = pname
		opp_root.add_child(pnode)
		pivots[pname] = pnode

	var director := CineDirector.new()
	host.add_child(director)
	director.setup(host, cam, hud, ThemeDB.fallback_font)
	director.set_opponent_rig(opp_root)

	var card_w := host.to_global(Vector3(0.14, 0.82, -0.02))
	var rival_w := host.to_global(Vector3(0.0, 0.95, -1.35))

	UiMotion.set_reduced_motion(true)
	var rm_state := {"impact": 0, "finished": 0, "sfx": []}
	director.sfx_requested.connect(func(k: String, _v: float, _p: float): rm_state["sfx"].append(k))
	director.play_special_card_cinematic("SPEC_PHOENIX", card_w, rival_w, false, func(): rm_state["impact"] += 1, func(): rm_state["finished"] += 1)

	var max_hitstop := 0.0
	var cam_moved := false
	var pivot_moved := false
	var steps := 0
	while director.is_playing() and steps < 90:
		director._process(0.10)
		max_hitstop = maxf(max_hitstop, director._hitstop_freeze_t)
		if not cam.transform.is_equal_approx(orig_tx) or absf(cam.fov - orig_fov) > 0.01:
			cam_moved = true
		if (pivots["TorsoPivot"] as Node3D).rotation_degrees.length() > 0.01:
			pivot_moved = true
		steps += 1

	_check(max_hitstop == 0.0, "RM=true SPEC_PHOENIX has zero hitstop freeze")
	_check(not cam_moved, "RM=true SPEC_PHOENIX keeps canonical Camera3D transform & FOV")
	_check(not pivot_moved, "RM=true SPEC_PHOENIX keeps opponent pivots at canonical transforms")
	_check(rm_state["impact"] == 1 and rm_state["finished"] == 1, "RM=true SPEC_PHOENIX fires impact & finished callbacks once")
	_check((rm_state["sfx"] as Array).size() >= 3, "RM=true SPEC_PHOENIX preserves cast/shift/impact/tail SFX stems")

	UiMotion.set_reduced_motion(false)
	var mid_state := {"impact": 0, "finished": 0}
	director.play_special_card_cinematic("SPEC_STORM", card_w, rival_w, false, func(): mid_state["impact"] += 1, func(): mid_state["finished"] += 1)
	var hit_seen := false
	for _i in range(60):
		if not director.is_playing():
			break
		director._process(0.10)
		if director._impact_fired:
			hit_seen = true
			_check(director._hitstop_freeze_t > 0.0, "RM=false SPEC_STORM sets _hitstop_freeze_t on impact")
			UiMotion.set_reduced_motion(true)
			break
	_check(hit_seen, "Mid-cutscene test reached impact timestamp")
	_check(director._hitstop_freeze_t == 0.0 and director._shake_amp == 0.0, "Mid-cutscene RM=true clears hitstop and shake immediately")
	_check(cam.transform.is_equal_approx(orig_tx) and absf(cam.fov - orig_fov) <= 0.01, "Mid-cutscene RM=true restores Camera3D immediately")
	_check((pivots["TorsoPivot"] as Node3D).rotation_degrees.length() < 0.01, "Mid-cutscene RM=true restores opponent TorsoPivot immediately")

	var rem_steps := 0
	while director.is_playing() and rem_steps < 60:
		director._process(0.10)
		rem_steps += 1
	_check(not director.is_playing() and mid_state["impact"] == 1 and mid_state["finished"] == 1, "Mid-cutscene toggled SPEC_STORM finishes cleanly with callbacks")

	var boss_state := {"impact": 0, "finished": 0}
	director.play_rival_turn_cinematic("stredovek", true, "KING'S DECREE", card_w, rival_w, false, func(): boss_state["impact"] += 1, func(): boss_state["finished"] += 1)
	var boss_steps := 0
	while director.is_playing() and boss_steps < 90:
		director._process(0.10)
		_check(cam.transform.is_equal_approx(orig_tx), "RM=true rival boss turn keeps canonical Camera3D")
		boss_steps += 1
	_check(boss_state["impact"] == 1 and boss_state["finished"] == 1, "RM=true rival boss turn completes callbacks cleanly")

	host.free()
	print("  OK 5: CinematicDirector Reduced Motion parity & mid-cutscene cancellation verified")


func _test_task4_shared_card_timing_and_dedup() -> void:
	# 6a. UiMotion global game pace + fast < normal < relaxed ordering
	UiMotion.set_game_pace("fast")
	var d_fast := UiMotion.card_travel_duration(0.40)
	var b_fast := UiMotion.card_beat_delay(0.20)
	UiMotion.set_game_pace("normal")
	var d_norm := UiMotion.card_travel_duration(0.40)
	var b_norm := UiMotion.card_beat_delay(0.20)
	UiMotion.set_game_pace("relaxed")
	var d_rel := UiMotion.card_travel_duration(0.40)
	var b_rel := UiMotion.card_beat_delay(0.20)
	_check(d_fast < d_norm and d_norm < d_rel, "UiMotion.card_travel_duration obeys fast < normal < relaxed")
	_check(b_fast < b_norm and b_norm < b_rel, "UiMotion.card_beat_delay obeys fast < normal < relaxed")
	UiMotion.set_game_pace("normal")

	# 6b. Production call sites observe fast < normal < relaxed: MpAnimFx & BattleTable3D
	var host := Node3D.new()
	root.add_child(host)
	UiMotion.set_reduced_motion(false)
	MpAnim.play_card_flight_arc(host, Vector3(-0.3, 0.2, 0.4), Vector3.ZERO, Color.RED, 2, "fast")
	var fx_fast := host.get_node("MpCardFlightFx")
	var mf_fast := float(fx_fast.get_meta("flight_dur", 0.0))
	fx_fast.name = "MpCardFlightFxFast"
	MpAnim.play_card_flight_arc(host, Vector3(-0.3, 0.2, 0.4), Vector3.ZERO, Color.RED, 2, "normal")
	var fx_norm := host.get_node("MpCardFlightFx")
	var mf_norm := float(fx_norm.get_meta("flight_dur", 0.0))
	fx_norm.name = "MpCardFlightFxNorm"
	MpAnim.play_card_flight_arc(host, Vector3(-0.3, 0.2, 0.4), Vector3.ZERO, Color.RED, 2, "relaxed")
	var fx_rel := host.get_node("MpCardFlightFx")
	var mf_rel := float(fx_rel.get_meta("flight_dur", 0.0))
	_check(mf_fast < mf_norm and mf_norm < mf_rel, "MpAnimFx.play_card_flight_arc observes fast < normal < relaxed")

	var av := Node3D.new()
	host.add_child(av)
	MpAnim.play_seat_hit_recoil(av, Vector3.ZERO, Vector3(0, 0, -1), 1.0, "fast")
	var mr_fast := float(av.get_meta("_mp_recoil_dur", 0.0))
	MpAnim.play_seat_hit_recoil(av, Vector3.ZERO, Vector3(0, 0, -1), 1.0, "normal")
	var mr_norm := float(av.get_meta("_mp_recoil_dur", 0.0))
	MpAnim.play_seat_hit_recoil(av, Vector3.ZERO, Vector3(0, 0, -1), 1.0, "relaxed")
	var mr_rel := float(av.get_meta("_mp_recoil_dur", 0.0))
	_check(mr_fast < mr_norm and mr_norm < mr_rel, "MpAnimFx.play_seat_hit_recoil observes fast < normal < relaxed")

	# 6c. Rapid tween replacement & zero Y-drift on card stage/hop
	var card_n := Node3D.new()
	card_n.position = Vector3(0.0, 0.25, 0.0)
	host.add_child(card_n)
	var t1 := UiMotion.stage_card_3d_feedback(card_n, true, Vector3.ONE, "fast")
	var t2 := UiMotion.stage_card_3d_feedback(card_n, false, Vector3.ONE, "fast")
	var t3 := UiMotion.stage_card_3d_feedback(card_n, true, Vector3.ONE, "fast")
	_check(t1 != null and not t1.is_valid(), "Rapid stage_card_3d_feedback kills prior tween #1")
	_check(t2 != null and not t2.is_valid(), "Rapid stage_card_3d_feedback kills prior tween #2")
	_check(t3 != null and t3.is_valid(), "Rapid stage_card_3d_feedback keeps only latest active tween #3")

	var h1 := UiMotion.hop_card_3d(card_n, 1.0, false, "fast")
	card_n.position.y = 0.99 # simulate mid-hop displacement before rapid second hop
	var h2 := UiMotion.hop_card_3d(card_n, -1.0, true, "fast")
	_check(h1 != null and not h1.is_valid(), "Rapid hop_card_3d kills prior hop tween")
	_check(h2 != null and h2.is_valid(), "Rapid hop_card_3d keeps latest hop tween")
	UiMotion.set_reduced_motion(true)
	UiMotion.hop_card_3d(card_n, 1.0, false, "fast")
	_check(absf(card_n.position.y - 0.25) < 0.001, "hop_card_3d preserves canonical base Y without upward drift")

	# 6d. LobbyCardChoreographer Reduced Motion calm tableau
	var choreo_script := preload("res://scripts/ui/lobby_card_choreographer.gd")
	var choreo := choreo_script.new()
	var ctrl_host := Control.new()
	host.add_child(ctrl_host)
	var changed_rm := choreo.advance(10.0, Vector2(1280, 720), ctrl_host)
	_check(not changed_rm, "LobbyCardChoreographer does not auto-cycle or churn physics under Reduced Motion")

	UiMotion.set_reduced_motion(false)
	MpAnim.clear_static_caches()
	host.queue_free()
	await process_frame
	print("  OK 6: Task 4 shared semantic timing, tween dedup, and Lobby calm mode verified")
