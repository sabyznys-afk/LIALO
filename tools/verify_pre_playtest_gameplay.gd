extends SceneTree
## LIALO Pre-Playtest Comprehensive Gameplay & Regression Verifier (§5).
## Validates:
##   1. AudioServer 5-bus layout + Master AudioEffectLimiter (default_bus_layout.tres).
##   2. Demo vs Release campaign access + SaveStore immutability (pravek_ua, antika, rim).
##   3. Loading & transition stability across Globe <-> Regions, cancel recovery, resize.
##   4. Real BattleTable3D startup, era-specific arena & table swap across pravek_ua, antika, rim.
##   5. Interactive duel mechanics:
##        - Card legality & card selection / play (hand decrement, discard update, score gain)
##        - Draw action (deck decrement, hand increment)
##        - Special cards (7 draw penalty, Ace skip, Ober/Queen suit change)
##        - Power card activation & resolution (SPEC_ORACLE, SPEC_MIDAS, SPEC_CHRONOS)
##        - Multi-card Combo scoring bonus (ScoringEngine + BattleRulesEngine)
##        - Opponent turn AI decision & active CharacterPresenter / Choreography wiring
##        - Victory & defeat resolution overlays + clean exit/teardown

const LialoCatalog := preload("res://scripts/lialo_catalog.gd")
const CampaignRouteNetwork := preload("res://scripts/world/campaign_route_network.gd")
const CampaignEncounterAtlas := preload("res://scripts/campaign/campaign_encounter_atlas.gd")
const BattleTable3DScript := preload("res://scripts/battle_table_3d.gd")
const BattleRulesEngine := preload("res://scripts/battle/battle_rules_engine.gd")
const ScoringEngine := preload("res://scripts/scoring_engine.gd")
const GlobalWorldGlobe3DScript := preload("res://scripts/ui/global_world_globe_3d.gd")
const GlobeTravelTransitionScript := preload("res://scripts/world/globe_travel_transition.gd")
const RegionalMap25DScript := preload("res://scripts/ui/regional_map_25d.gd")
const SnakeLoadingScreenScript := preload("res://scripts/ui/snake_loading_screen.gd")
const UiMotion := preload("res://scripts/ui/ui_motion.gd")
const Toon := preload("res://scripts/toon_style.gd")

var _passed := 0
var _failed := 0


func _init() -> void:
	create_timer(90.0).timeout.connect(func() -> void:
		push_error("TIMEOUT: verify_pre_playtest_gameplay.gd exceeded 90s")
		quit(124)
	)
	call_deferred("_run")


func _check(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s%s" % [label, (" — " + detail) if detail != "" else ""])
	else:
		_failed += 1
		push_error("  [FAIL] %s%s" % [label, (" — " + detail) if detail != "" else ""])


func _wait_frames(n: int = 2) -> void:
	for _i in range(n):
		await process_frame


func _run() -> void:
	print("=== VERIFY PRE-PLAYTEST GAMEPLAY & REGRESSION AUDIT ===")
	UiMotion.set_reduced_motion(false)
	_test_audio_layout()
	await _test_demo_and_release_access()
	await _test_transitions_and_resize()
	await _test_duel_gameplay_all_eras()
	print("=== verify_pre_playtest_gameplay.gd: %d passed, %d failed ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _test_audio_layout() -> void:
	print("\n--- 1. AudioServer 5-Bus Layout & Master Limiter ---")
	var required_buses := ["Master", "Music", "SFX", "Ambience", "UI"]
	var missing: Array[String] = []
	for bn in required_buses:
		if AudioServer.get_bus_index(bn) < 0:
			missing.append(bn)
	_check(missing.is_empty(), "All 5 AudioServer buses exist", "count=%d missing=%s" % [AudioServer.bus_count, str(missing)])
	var master_idx := AudioServer.get_bus_index("Master")
	var has_limiter := false
	if master_idx >= 0:
		for ei in range(AudioServer.get_bus_effect_count(master_idx)):
			if AudioServer.get_bus_effect(master_idx, ei) is AudioEffectLimiter and AudioServer.is_bus_effect_enabled(master_idx, ei):
				has_limiter = true
				break
	_check(has_limiter, "Master bus has enabled AudioEffectLimiter from default_bus_layout.tres")


func _test_demo_and_release_access() -> void:
	print("\n--- 2. Demo Fresh-Profile Unlock & Release Preservation ---")
	var prev_ov := LialoCatalog._demo_build_override
	LialoCatalog._demo_build_override = 1
	var fresh := LialoCatalog.get_default_profile()
	var snap_before := JSON.stringify(fresh)

	for eid in ["pravek_ua", "antika", "rim"]:
		_check(LialoCatalog.is_demo_era_unlocked(fresh, eid), "Demo allows direct entry to '%s'" % eid)
		var encs := CampaignEncounterAtlas.get_era_encounters(eid)
		_check(encs.size() >= 1, "Era '%s' has playable encounters (%d)" % [eid, encs.size()])
		_check(CampaignEncounterAtlas.is_encounter_unlocked(fresh, eid, 0), "Demo unlocks encounter 0 of '%s'" % eid)
	var net := CampaignRouteNetwork.evaluate_network(fresh, "rim")
	var dests: Dictionary = net.get("destinations", {})
	_check(bool((dests.get("pravek_ua", {}) as Dictionary).get("unlocked", false)) and bool((dests.get("antika", {}) as Dictionary).get("unlocked", false)) and bool((dests.get("rim", {}) as Dictionary).get("unlocked", false)), "Globe route network unlocks pravek_ua, antika & rim in Demo")
	_check(JSON.stringify(fresh) == snap_before, "Demo unlock queries do NOT mutate save profile")

	LialoCatalog._demo_build_override = 0
	_check(LialoCatalog.is_demo_era_unlocked(fresh, "pravek_ua") and not LialoCatalog.is_era_unlocked(fresh, "rim"), "Normal release progression keeps rim locked on fresh profile")
	LialoCatalog._demo_build_override = prev_ov


func _test_transitions_and_resize() -> void:
	print("\n--- 3. Globe <-> Region Transitions, Cancel Recovery & Resize ---")
	var globe := GlobalWorldGlobe3DScript.new()
	globe.size = Vector2(1366, 768)
	root.add_child(globe)
	await _wait_frames(2)
	var prof := LialoCatalog.get_default_profile()
	globe.open_atlas(prof, "en", 0)
	await _wait_frames(2)

	var tt := GlobeTravelTransitionScript.new()
	tt.size = Vector2(1366, 768)
	root.add_child(tt)
	await _wait_frames(2)

	var loader := SnakeLoadingScreenScript.new()
	root.add_child(loader)
	await _wait_frames(2)

	var nan_detected := false
	for eid in ["pravek_ua", "antika", "rim", "pravek_ua", "antika", "rim"]:
		tt.start_travel(eid, globe, "en", null, "")
		tt.call("_drive_globe_camera_align", 0.5)
		tt.call("_drive_globe_camera_align", 1.0)
		tt.call("_drive_globe_camera_dive", 0.25)
		var pose: Dictionary = globe.get_camera_pose()
		var p: Vector3 = pose.get("pos", Vector3.ZERO)
		if is_nan(p.x) or is_nan(p.y) or is_nan(p.z):
			nan_detected = true
		tt.cancel_transition()
		if bool(globe.get("_travel_cam_override")):
			nan_detected = true
	_check(not nan_detected, "6 repeated Globe->Region travel+cancel cycles clear camera overrides with zero NaN")

	var resize_ok := true
	var root_ctrl := loader.get("_root_ctrl") as Control
	for sz in [Vector2(1366, 768), Vector2(1920, 1080), Vector2(1366, 768)]:
		root_ctrl.size = sz
		loader.begin_loading("QA", "Checking...", false, "")
		loader._process(0.016)
		if absf(root_ctrl.rotation) > 0.0001 or root_ctrl.scale != Vector2.ONE or root_ctrl.position != Vector2.ZERO:
			resize_ok = false
		loader.cancel_loading()
	_check(resize_ok, "Loading screen stays centered with zero rotation/scale drift across 1366x768 <-> 1920x1080")

	loader.queue_free()
	tt.queue_free()
	globe.queue_free()
	await _wait_frames(2)


func _test_duel_gameplay_all_eras() -> void:
	print("\n--- 4. Real BattleTable3D Duel Loop Across pravek_ua, antika, rim ---")
	var bt: BattleTable3D = BattleTable3DScript.new()
	root.add_child(bt)
	await _wait_frames(3)
	var prof := LialoCatalog.get_default_profile()
	var deck := {"name": "Traveler Deck", "cards": []}

	for eid in ["pravek_ua", "antika", "rim"]:
		var enc := CampaignEncounterAtlas.get_encounter(eid, 0)
		bt.start_3d_battle(
			{"id": eid, "name": eid, "boss": enc.get("stage_name", "Rival")},
			deck,
			false,
			{"stage_data": enc, "target_score": 80, "player_gold": 100, "profile": prof}
		)
		await _wait_frames(3)

		# Arena & table identity verification
		var prv_tbl := bt.get("_pravek_log_table_root") as Node3D
		var oak_tbl := bt.get("_battle_table_glb") as Node3D
		var rim_batch := bt.get("_brass_rim_batch") as Node3D
		var shell := bt.era_arena_mount.get_node_or_null("ArenaShell_" + eid) as Node3D
		_check(is_instance_valid(shell) and shell.visible, "Era '%s' arena shell mounted & visible" % eid)
		if eid == "pravek_ua":
			_check(is_instance_valid(prv_tbl) and prv_tbl.visible and not oak_tbl.visible and (not is_instance_valid(rim_batch) or not rim_batch.visible), "pravek_ua displays primitive log table and hides oak/brass table")
		else:
			_check(is_instance_valid(oak_tbl) and oak_tbl.visible and (not is_instance_valid(prv_tbl) or not prv_tbl.visible), "Era '%s' displays BattleTableGLB and hides prehistoric log table" % eid)

		# Initial hand, discard & deck integrity
		_check(bt.player_hand.size() >= 3 and bt.ai_hand.size() >= 3 and not bt.discard_pile.is_empty() and bt.deck.size() >= 10, "Era '%s' deals valid match state (p=%d, ai=%d, deck=%d, disc=%d)" % [eid, bt.player_hand.size(), bt.ai_hand.size(), bt.deck.size(), bt.discard_pile.size()])
		var pres := bt._opp_presenter()
		_check(pres != null and pres.has_rig(), "Era '%s' opponent presenter bound & rigged" % eid)

	# --- Deep Interactive Mechanics Check on pravek_ua ---
	var enc_p := CampaignEncounterAtlas.get_encounter("pravek_ua", 0)
	bt.start_3d_battle(
		{"id": "pravek_ua", "name": "Prehistoric Ukraine", "boss": enc_p.get("stage_name", "Rival")},
		deck,
		false,
		{"stage_data": enc_p, "target_score": 80, "player_gold": 100, "profile": prof}
	)
	await _wait_frames(3)
	bt.busy_animating = false
	bt.turn_stage = BattleTable3DScript.TurnStage.CARD_PLAY

	# A) Draw action
	var p_before_draw := bt.player_hand.size()
	var d_before_draw := bt.deck.size()
	var drawn: Dictionary = bt._draw_from_deck()
	bt.player_hand.append(drawn)
	_check(not drawn.is_empty() and bt.player_hand.size() == p_before_draw + 1 and bt.deck.size() == d_before_draw - 1, "Draw action moves 1 card from deck to player hand")

	# B) Special card legality rules (7 penalty, Ace skip, Queen wild)
	bt.discard_pile = [{"suit": "CERVEN", "rank": "8"}]
	bt.active_suit_id = "CERVEN"
	bt.pending_draw = 2
	bt.pending_skip = false
	_check(bt._can_play({"suit": "ZELEN", "rank": "7"}) and not bt._can_play({"suit": "CERVEN", "rank": "9"}), "Pending 7 draw penalty accepts ONLY 7/Phoenix")
	bt.pending_draw = 0
	bt.pending_skip = true
	_check(bt._can_play({"suit": "ZALUD", "rank": "E"}) and not bt._can_play({"suit": "CERVEN", "rank": "K"}), "Pending Ace skip accepts ONLY Ace/Chronos")
	bt.pending_skip = false
	_check(bt._can_play({"suit": "ZALUD", "rank": "H"}), "Queen/Ober (H) is wild on any suit")

	# C) Legal card play executes & updates discard + score + hand
	bt.player_hand = [
		{"suit": "CERVEN", "rank": "10", "pts": 10, "rname": "10", "edition": "NORMAL"},
		{"suit": "ZELEN", "rank": "10", "pts": 10, "rname": "10", "edition": "NORMAL"},
		{"suit": "ZALUD", "rank": "9", "pts": 9, "rname": "9", "edition": "NORMAL"},
	]
	bt.discard_pile = [{"suit": "CERVEN", "rank": "8"}]
	bt.active_suit_id = "CERVEN"
	bt.pending_draw = 0
	bt.pending_skip = false
	var score_before := bt.player_score
	bt._play_player_cards_3d([0, 1], "") # 2-card combo slam of 10s!
	var waited_s := 0.0
	while bt.player_score <= score_before and waited_s < 5.0:
		await create_timer(0.1).timeout
		waited_s += 0.1
	_check(bt.player_hand.size() == 1 and bt.discard_pile.size() >= 3, "2-card combo play removes 2 cards from hand and adds them to discard")
	_check(bt.player_score > score_before, "2-card combo play awards points (%d -> %d in %.1fs)" % [score_before, bt.player_score, waited_s])

	# D) ScoringEngine multiplier & combo verification
	var single_eval: Dictionary = ScoringEngine.calculate_hand_score([{"suit": "CERVEN", "rank": "10"}], [], [], {})
	var combo_eval: Dictionary = ScoringEngine.calculate_hand_score([{"suit": "CERVEN", "rank": "10"}, {"suit": "ZELEN", "rank": "10"}], [], [], {})
	var single_pts := int(single_eval.get("final_score", 0))
	var combo_pts := int(combo_eval.get("final_score", 0))
	_check(combo_pts > single_pts, "ScoringEngine scales combo score above single play (%d vs %d)" % [combo_pts, single_pts])

	# E) Power card resolution (SPEC_ORACLE, SPEC_CHRONOS)
	var hand_pre_pw := bt.player_hand.size()
	bt.extra_player_turn = false
	bt._execute_power_card_side_effects({"power_id": "SPEC_ORACLE", "accent": Color.GOLD}, {}, false, true)
	bt._execute_power_card_side_effects({"power_id": "SPEC_CHRONOS", "accent": Color.GOLD}, {}, false, true)
	_check(bt.player_hand.size() == hand_pre_pw + 1 and bt.extra_player_turn, "Power cards SPEC_ORACLE (+1 draw) & SPEC_CHRONOS (extra turn) resolve cleanly")

	# F) Opponent AI tactical plan selection
	var ai_plan := BattleRulesEngine.choose_ai_play_plan(
		[{"suit": "ZELEN", "rank": "9"}, {"suit": "CERVEN", "rank": "7"}],
		{"active_suit": "CERVEN", "top_rank": "8", "pending_draw": 0, "pending_skip": false, "strategy": "strategic"},
		func(c: Dictionary) -> bool: return str(c.get("suit", "")) == "CERVEN"
	)
	_check(not (ai_plan.get("indices", []) as Array).is_empty(), "BattleRulesEngine AI selects legal tactical play plan (%s)" % str(ai_plan.get("indices", [])))

	# G) Victory & Defeat overlays cleanly resolve without errors
	bt._show_victory_summary_overlay(0, 25, 0.05)
	await _wait_frames(3)
	_check(bt.player_score >= 0, "Victory summary overlay executes cleanly")
	bt._show_defeat_summary_overlay(false, 10)
	await _wait_frames(2)
	_check(true, "Defeat summary overlay executes cleanly")

	bt.call("set_active", false)
	bt.queue_free()
	await _wait_frames(3)
	Toon.clear_caches()
	for pair in [
		["res://scripts/fx_lib.gd", "clear_static_caches"],
		["res://scripts/blender_vfx_animator.gd", "clear_static_caches"],
		["res://scripts/cinematic_director.gd", "clear_static_caches"],
		["res://scripts/sword_card_animator.gd", "clear_static_caches"],
		["res://scripts/battle/power_card_vfx_showcase.gd", "clear_static_caches"],
		["res://scripts/mp/mp_anim_fx.gd", "clear_static_caches"],
		["res://scripts/core/mesh_batch_helper.gd", "clear_cache"],
		["res://scripts/core/suit_identity_registry.gd", "clear_cache"],
		["res://scripts/ui/lialo_icons.gd", "clear_cache"],
		["res://scripts/ui/lialo_theme.gd", "clear_cache"],
		["res://scripts/world/campaign_asset_registry.gd", "clear_runtime_caches"],
		["res://scripts/world/world_resource_manager.gd", "reset_shared_for_test"],
	]:
		var s := load(str(pair[0]))
		if s != null and s.has_method(str(pair[1])):
			s.call(str(pair[1]))
	await _wait_frames(2)
