extends SceneTree

## Phase 7 — Living Opponents & Reactive Battle Experience Automated Acceptance Suite.
## Headless safe (zero frame_post_draw), 60s internal watchdog.

const MotionProfiles := preload("res://scripts/battle/character_motion_profiles.gd")
const StateEnum := preload("res://scripts/presentation/character_presentation_state.gd")
const PresenterScript := preload("res://scripts/presentation/character_presenter.gd")
const GazeAmbientScript := preload("res://scripts/presentation/character_gaze_ambient.gd")
const DirectorScript := preload("res://scripts/presentation/combat_presentation_director.gd")
const ChoreoScript := preload("res://scripts/presentation/opponent_card_choreographer.gd")
const ArenaEnv := preload("res://scripts/battle/battle_arena_environment.gd")
const UiMotion := preload("res://scripts/ui/ui_motion.gd")
const BattleTable3DScript := preload("res://scripts/battle_table_3d.gd")
const CampaignEncounterAtlas := preload("res://scripts/campaign/campaign_encounter_atlas.gd")
const LialoCatalog := preload("res://scripts/lialo_catalog.gd")
const Toon := preload("res://scripts/toon_style.gd")

var _passed: int = 0
var _failed: int = 0


func _init() -> void:
	create_timer(60.0).timeout.connect(func() -> void:
		push_error("TIMEOUT: verify_phase7_living_opponents.gd")
		quit(124)
	)
	call_deferred("_run")


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("  [PASS] " + msg)
	else:
		_failed += 1
		print("  [FAIL] " + msg)


func _wait_frames(n: int) -> void:
	for _i in range(n):
		await process_frame


func _run() -> void:
	UiMotion.set_reduced_motion(false)
	print("=== VERIFY PHASE 7: LIVING OPPONENTS & REACTIVE BATTLE ===")

	# 1. Coverage across ALL 29 characters + 4 MP champions
	var all_chars: Array = MotionProfiles.CHARACTER_ARCHETYPES.keys()
	for mp_k in MotionProfiles.MP_CHARACTER_ARCHETYPES.keys():
		all_chars.append(mp_k)
	var bad_cov := 0
	for cid in all_chars:
		var s := str(cid)
		var arch := MotionProfiles.get_archetype(s)
		var prof := MotionProfiles.get_profile(s)
		var traits := MotionProfiles.get_archetype_traits(s)
		var gw := MotionProfiles.get_gesture_weights(s)
		var p := PresenterScript.new("test_" + s, s)
		if arch == "" or prof.is_empty() or traits.is_empty() or gw.is_empty():
			bad_cov += 1
		if not p.fsm.request_with_context(StateEnum.State.GESTURE, 1.0, {"gesture_kind": "glance_player"}):
			bad_cov += 1
		p.reset()
	_check(bad_cov == 0 and all_chars.size() >= 33, "All %d characters resolve valid archetypes, traits, weights & idle fallback (bad=%d)" % [all_chars.size(), bad_cov])

	# 2. Deterministic individuality within same archetype
	var g1 := GazeAmbientScript.new()
	g1.set_character("antika_khaemwaset")
	var g2 := GazeAmbientScript.new()
	g2.set_character("antika_amenhotep")
	_check(g1.archetype == g2.archetype, "Khaemwaset & Amenhotep share archetype (%s)" % g1.archetype)
	var differs := (absf(g1.cadence_mult - g2.cadence_mult) > 0.001) or (absf(g1.intensity_mult - g2.intensity_mult) > 0.001) or (g1.signature_gesture != g2.signature_gesture) or (absf(g1.posture_yaw_bias - g2.posture_yaw_bias) > 0.001)
	_check(differs, "Same-archetype characters have distinct deterministic cadence/intensity/signature")

	# No consecutive repeat check on ambient scheduler
	var repeats := 0
	var prev_g := ""
	for _i in range(25):
		var cur_g := g1.pick_next_gesture_now()
		if cur_g == prev_g:
			repeats += 1
		prev_g = cur_g
	_check(repeats == 0, "Ambient gesture scheduler never repeats consecutively (25 draws, repeats=%d)" % repeats)

	# 3. Director routing & actor/target reaction suite
	var dir := DirectorScript.new()
	dir.configure("p7_test", 1)
	root.add_child(dir)
	var amb_seen := [0]
	dir.ambient_cue_triggered.connect(func(_e: Dictionary) -> void: amb_seen[0] += 1)

	var dummy_root := Node3D.new()
	var d_torso := Node3D.new()
	var d_head := Node3D.new()
	var d_brow_l := Node3D.new(); d_brow_l.name = "SculptedBrow_L"
	var d_brow_r := Node3D.new(); d_brow_r.name = "SculptedBrow_R"
	var d_arm_l := Node3D.new()
	var d_arm_r := Node3D.new()
	var d_eye_l := Node3D.new()
	var d_eye_r := Node3D.new()
	d_head.add_child(d_brow_l)
	d_head.add_child(d_brow_r)
	d_head.add_child(d_eye_l)
	d_head.add_child(d_eye_r)
	dummy_root.add_child(d_torso)
	dummy_root.add_child(d_head)
	dummy_root.add_child(d_arm_l)
	dummy_root.add_child(d_arm_r)
	root.add_child(dummy_root)

	var opp_p := PresenterScript.new("opponent", "antika_khaemwaset")
	opp_p.bind_pivots(d_torso, d_head, d_arm_l, d_arm_r, d_eye_l, d_eye_r)
	dir.register_character("opponent", opp_p)
	_check(opp_p.get_rig_mode() == "multipivot", "Multi-part GLB rig mode detected (got %s)" % opp_p.get_rig_mode())

	# Test missing AnimationPlayer clips do not crash
	var ap := AnimationPlayer.new()
	dummy_root.add_child(ap)
	opp_p.bind_anim_player(ap, null)
	opp_p.tick(0.05, 1.0)
	_check(opp_p.get_rig_mode() == "multipivot", "Empty AnimationPlayer falls back safely to multipivot")

	# idle_personality works in IDLE
	var r_idle := dir.submit_event(dir.make_event("idle_personality", "opponent", "opponent", {"gesture": "inspect_hand"}, {}, "", -1, "idle_layer"))
	_check(bool(r_idle["accepted"]) and opp_p.fsm.state == StateEnum.State.GESTURE and opp_p.fsm.gesture_kind == "inspect_hand", "idle_personality triggers GESTURE(inspect_hand)")

	# ambient_cue emits signal & sets gaze
	var r_amb := dir.submit_event(dir.make_event("ambient_cue", "opponent", "opponent", {}, {"gaze": "ignis_flask"}, "", -1, "idle_layer"))
	_check(bool(r_amb["accepted"]) and amb_seen[0] == 1 and opp_p.get_gaze_target() == "ignis_flask", "ambient_cue emits signal and updates gaze")

	# opponent_thinking preempts GESTURE cleanly
	dir.submit_event(dir.make_event("opponent_thinking", "opponent", "player", {}, {}, "", -1, "combat_action"))
	_check(opp_p.fsm.state == StateEnum.State.THINKING, "opponent_thinking preempts GESTURE -> THINKING")

	# idle_personality rejected while THINKING
	var r_idle2 := dir.submit_event(dir.make_event("idle_personality", "opponent", "opponent", {"gesture": "weight_shift"}, {}, "", -1, "idle_layer"))
	_check(opp_p.fsm.state == StateEnum.State.THINKING and not (r_idle2["character_states"] as Dictionary).has("opponent"), "idle_personality blocked during THINKING")

	# card_draw routes to DRAW + draw_deck gaze
	dir.submit_event(dir.make_event("card_draw", "opponent", "opponent", {"count": 1, "penalty": false}, {}, "", -1, "combat_draw"))
	_check(opp_p.fsm.state == StateEnum.State.DRAW and opp_p.get_gaze_target() == "draw_deck", "card_draw triggers DRAW + draw_deck gaze")

	# Player plays normal -> REACT(acknowledge)
	opp_p.fsm.cancel_reaction()
	dir.submit_event(dir.make_event("card_play", "player", "opponent", {"rank": "8", "suit": "CERVEN", "count": 1}, {}, "", -1, "combat_action"))
	_check(opp_p.fsm.state == StateEnum.State.REACT and opp_p.fsm.reaction_kind == "acknowledge", "Player normal play triggers opponent REACT(acknowledge)")

	# Player plays Seven -> REACT(penalty_shock)
	dir.submit_event(dir.make_event("special_card", "player", "opponent", {"rank": "7", "is_seven": true, "count": 1}, {}, "", -1, "combat_action"))
	_check(opp_p.fsm.state == StateEnum.State.REACT and opp_p.fsm.reaction_kind == "penalty_shock", "Player Seven triggers opponent REACT(penalty_shock)")

	# Player plays Queen / change_suit -> REACT(suit_change) + own_hand gaze
	dir.submit_event(dir.make_event("change_suit", "player", "opponent", {"chosen_suit": "ZELEN"}, {}, "", -1, "combat_status"))
	_check(opp_p.fsm.state == StateEnum.State.REACT and opp_p.fsm.reaction_kind == "suit_change" and opp_p.get_gaze_target() == "own_hand", "Player Queen/change_suit triggers REACT(suit_change) + own_hand gaze")

	# Player plays King -> REACT(king_awe)
	dir.submit_event(dir.make_event("king_action", "player", "opponent", {"rank": "K", "is_king": true}, {}, "", -1, "combat_action"))
	_check(opp_p.fsm.state == StateEnum.State.REACT and opp_p.fsm.reaction_kind == "king_awe", "Player King triggers opponent REACT(king_awe)")

	# Player throws Ignis -> HIT (intense) + ignis_flask gaze
	dir.submit_event(dir.make_event("ignis_action", "player", "opponent", {"item": "IGNIS", "intense": true}, {}, "", -1, "combat_action"))
	_check(opp_p.fsm.state == StateEnum.State.HIT and opp_p.get_gaze_target() == "ignis_flask", "Player Ignis triggers intense HIT + ignis_flask gaze")

	# Opponent King action -> ATTACK(king)
	opp_p.fsm.cancel_reaction()
	dir.submit_event(dir.make_event("king_action", "opponent", "player", {"rank": "K", "is_king": true}, {}, "", -1, "combat_action"))
	_check(opp_p.fsm.state == StateEnum.State.ATTACK and opp_p.fsm.action_variant == "king", "Opponent King triggers ATTACK(king)")

	# Verify SculptedBrow + Head + Arm transforms actually move during tick
	var b_start_y := d_brow_l.position.y
	var h_start_rot := d_head.rotation_degrees
	var a_start_rot := d_arm_r.rotation_degrees
	for _i in range(12):
		opp_p.tick(0.04, 2.0 + float(_i) * 0.04)
	_check(d_brow_l.position.y != b_start_y or d_head.rotation_degrees.distance_to(h_start_rot) > 0.5 or d_arm_r.rotation_degrees.distance_to(a_start_rot) > 0.5, "Multi-part rig brows, head, and arm articulate visibly")

	# Terminal victory locks out subsequent events
	dir.submit_event(dir.make_event("victory", "player", "opponent", {"player_score": 80}, {}, "", -1, "terminal_outcome"))
	_check(opp_p.fsm.state == StateEnum.State.DEFEAT, "Player victory sets opponent to DEFEAT")
	var r_post := dir.submit_event(dir.make_event("card_play", "opponent", "player", {"rank": "8"}, {}, "", -1, "combat_action"))
	_check(not bool(r_post["accepted"]), "No presentation events accepted after terminal outcome")

	# Reduced motion freezes ambient scheduler
	UiMotion.set_reduced_motion(true)
	opp_p.reset()
	_check(opp_p.step_ambient_scheduler(10.0) == "" and not opp_p.trigger_ambient_gesture("weight_shift"), "Reduced Motion freezes ambient gesture scheduler")
	UiMotion.set_reduced_motion(false)

	# 4. Choreographer cancel safety (no hidden slots left stuck, no leaks)
	var choreo := ChoreoScript.new()
	var test_slot := Node3D.new()
	var test_hand := Node3D.new()
	var test_anchor := Node3D.new()
	dummy_root.add_child(test_slot)
	dummy_root.add_child(test_hand)
	dummy_root.add_child(test_anchor)
	choreo.play_opponent_card({
		"table": dummy_root, "card_dict": {"suit": "CERVEN", "rank": "8"}, "play_idx": 0,
		"opp_card_nodes": [test_slot], "hand_mesh": test_hand, "hands_anchor": test_anchor,
		"discard_pos": Vector3.ZERO, "presenter": opp_p, "reduced_motion": false,
		"rig_has_own_hands": true,
	}, Callable())
	choreo.cancel()
	_check(not choreo.is_active and test_slot.visible and not test_hand.visible, "Choreographer cancel() restores slot & hand visibility cleanly")

	# 5. Live BattleTable3D integration across Prehistoric (rigid_bust) + Egypt (multipivot) + Rome (rigid_bust)
	var bt: BattleTable3D = BattleTable3DScript.new()
	root.add_child(bt)
	await _wait_frames(3)
	var deck := {"name": "Traveler Deck", "cards": []}
	var prof := LialoCatalog.get_default_profile()

	for era in ["pravek_ua", "antika", "rim"]:
		var enc := CampaignEncounterAtlas.get_encounter(era, 0)
		bt.start_3d_battle({"id": era, "name": era, "boss": enc.get("stage_name", "Rival")}, deck, false, {"stage_data": enc, "target_score": 80, "player_gold": 100, "profile": prof})
		await _wait_frames(2)
		var pres := bt._opp_presenter()
		_check(pres != null and pres.has_rig(), "BattleTable3D binds presenter for era=%s (mode=%s)" % [era, pres.get_rig_mode() if pres else "null"])
		var shell := bt.era_arena_mount.get_node_or_null("ArenaShell_" + era) as Node3D
		var sways: Array = shell.get_meta("arena_sway_nodes", []) if is_instance_valid(shell) else []
		_check(sways.size() >= 2, "Arena %s has >= 2 animated sway nodes (got %d)" % [era, sways.size()])
		if sways.size() >= 1:
			var sn := (sways[0] as Dictionary).get("node") as Node3D
			var r0 := sn.rotation_degrees
			ArenaEnv.step_arena(shell, 1.4)
			var r1 := sn.rotation_degrees
			_check(r0.distance_to(r1) > 0.05, "Arena %s sway node rotates smoothly in step_arena()" % era)

	# Verify victory event reaches actual registered opponent actor ID
	bt._show_victory_summary_overlay(0, 50, 0.1)
	_check(bt._opp_presenter().fsm.state == StateEnum.State.DEFEAT, "BattleTable3D victory overlay transitions opponent presenter to DEFEAT")

	bt.queue_free()
	dir.queue_free()
	dummy_root.queue_free()
	Toon.clear_caches()
	await _wait_frames(2)
	print("=== verify_phase7_living_opponents.gd: %d passed, %d failed ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
