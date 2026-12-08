extends SceneTree
## Official v0.5.0 Phase 5 Task 2 Verification Suite:
## Covers all 16 Semantic Presentation Event & CombatPresentationDirector integration tests
## across CombatPresentationDirector, BattleTable3D, MpAuthority, MpNetwork, and MpBattleTable3D.

const DirectorScript := preload("res://scripts/presentation/combat_presentation_director.gd")
const BattleTable := preload("res://scripts/battle_table_3d.gd")
const MpTable := preload("res://scripts/mp/mp_battle_table_3d.gd")
const MpAuthority := preload("res://scripts/mp/mp_authority.gd")
const MpNetwork := preload("res://scripts/mp/mp_network.gd")
const MpConfig := preload("res://scripts/mp/mp_config.gd")
const UiMotion := preload("res://scripts/ui/ui_motion.gd")
const Catalog := preload("res://scripts/lialo_catalog.gd")

var _passed: int = 0
var _failed: int = 0
var _failures: Array[String] = []


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		_failures.append(msg)
		push_error("[VERIFY_V050_PRESENTATION FAIL] " + msg)


func _initialize() -> void:
	create_timer(90.0).timeout.connect(func():
		UiMotion.set_reduced_motion(false)
		Engine.time_scale = 1.0
		printerr("TIMEOUT: verify_v050_presentation_integration exceeded 90s")
		quit(124)
	)
	print("=== LIALO v0.5.0 Phase 5 Task 2: CombatPresentationDirector Integration Suite ===")
	call_deferred("_run_all")


func _run_all() -> void:
	UiMotion.set_reduced_motion(false)
	Engine.time_scale = 1.0

	await _test_contract_validation_dedup_and_stale()
	await _test_priority_interruption_terminal_cleanup_and_teardown()
	await _test_reduced_motion_and_rapid_events()
	await _test_singleplayer_nonblocking_integration()
	await _test_multiplayer_authority_dedup_and_reconnect()
	await _test_task4_sp_mp_card_timing_and_target_flow()

	UiMotion.set_reduced_motion(false)
	Engine.time_scale = 1.0
	await process_frame

	print("VERIFY_V050_PRESENTATION_SUMMARY: %d passed, %d failed" % [_passed, _failed])
	if _failed > 0:
		for f in _failures:
			print("  FAIL: " + f)
		quit(1)
	else:
		print("ALL_V050_PRESENTATION_INTEGRATION_PASS (%d checks, 0 failures)" % _passed)
		quit(0)


func _test_contract_validation_dedup_and_stale() -> void:
	var dir := DirectorScript.new()
	dir.configure("test_arena", 1)
	root.add_child(dir)
	await process_frame

	var log_order: Array[String] = []
	dir.set_fallback_handler(func(evt: Dictionary, _eid: String):
		log_order.append(str(evt["event_id"]))
	)

	# 1. Valid event acceptance
	var e1 := dir.make_event("card_play", "p1", "boss", {"dmg": 15}, {"suit": "CERVEN"}, "ev_1", 1)
	var r1 := dir.submit_event(e1)
	_check(bool(r1.get("accepted", false)), "1. Valid semantic event is accepted")
	_check(dir.has_seen_event("ev_1"), "1b. Accepted event_id is recorded")

	# 2. Invalid event rejection (empty, missing fields, forbidden transform/tween fields)
	_check(not bool(dir.submit_event({}).get("accepted", true)), "2a. Empty event rejected")
	_check(not bool(dir.submit_event({"event_id": "bad", "event_type": "unknown_xyz", "scene_generation": 1, "actor_id": "a", "target_id": "b", "resolved_result": {}, "visual_metadata": {}}).get("accepted", true)), "2b. Unknown event_type rejected")
	var e_forbid := dir.make_event("card_play", "p1", "boss", {}, {}, "ev_forbid", 1)
	e_forbid["tween_progress"] = 0.5
	var r_forbid := dir.submit_event(e_forbid)
	_check(not bool(r_forbid.get("accepted", true)) and str(r_forbid.get("category", "")) == "invalid", "2c. Event containing tween_progress is rejected")
	var e_tx := dir.make_event("card_play", "p1", "boss", {}, {}, "ev_tx", 1)
	e_tx["client_transform"] = Transform3D.IDENTITY
	_check(not bool(dir.submit_event(e_tx).get("accepted", true)), "2d. Event containing client_transform is rejected")

	# 3. Duplicate event deduplication
	var r1_dup := dir.submit_event(e1)
	_check(not bool(r1_dup.get("accepted", true)) and str(r1_dup.get("category", "")) == "duplicate", "3. Duplicate event_id is rejected and does not replay")
	_check(log_order.size() == 1, "3b. Handler ran exactly once for ev_1")

	# 4. Stale generation rejection
	var new_gen := dir.advance_scene_generation()
	_check(new_gen == 2, "4a. advance_scene_generation increments to 2")
	var e_stale := dir.make_event("card_play", "p1", "boss", {}, {}, "ev_stale", 1)
	var r_stale := dir.submit_event(e_stale)
	_check(not bool(r_stale.get("accepted", true)) and str(r_stale.get("category", "")) == "stale", "4b. Stale generation event is rejected")

	# 5. Event ordering
	var e2a := dir.make_event("stage_card", "p1", "hand", {}, {}, "ord_1", 2)
	var e2b := dir.make_event("card_play", "p1", "boss", {}, {}, "ord_2", 2)
	dir.submit_event(e2a)
	dir.submit_event(e2b)
	_check(log_order == ["ev_1", "ord_1", "ord_2"], "5. Accepted events dispatch in deterministic submission order")

	dir.queue_free()
	await process_frame
	print("  OK 1: Contract validation, deduplication, stale rejection & ordering verified")


func _test_priority_interruption_terminal_cleanup_and_teardown() -> void:
	var host := Node3D.new()
	root.add_child(host)
	var dir := DirectorScript.new()
	dir.configure("prio_arena", 1)
	host.add_child(dir)
	await process_frame

	var rig := Node3D.new()
	rig.position = Vector3(1.0, 2.0, -3.0)
	rig.rotation_degrees = Vector3(0.0, 15.0, 0.0)
	rig.scale = Vector3.ONE
	host.add_child(rig)

	var cancelled_ids: Array[String] = []
	dir.presentation_event_cancelled.connect(func(eid: String, _r: String): cancelled_ids.append(eid))

	# 6. Priority arbitration & 7. Attack interrupted by hit + 9/10. Cancellation & tween/node cleanup
	var e_atk := dir.make_event("card_play", "p1", "boss", {"dmg": 20}, {}, "atk_1", 1, "combat_action")
	dir.submit_event(e_atk)
	var tw := rig.create_tween()
	tw.tween_property(rig, "position:x", 4.5, 1.0)
	var transient := Node3D.new()
	host.add_child(transient)
	dir.track_tween("atk_1", tw)
	dir.track_node("atk_1", transient)
	dir.track_canonical_target("atk_1", rig)

	# Lower-priority event in same group must be rejected while atk_1 is active
	var e_think := dir.make_event("thinking", "boss", "p1", {}, {}, "think_low", 1, "combat_action")
	var r_low := dir.submit_event(e_think)
	_check(not bool(r_low.get("accepted", true)) and str(r_low.get("category", "")) == "priority", "6. Lower-priority event rejected while Attack active")

	# Higher-priority hit interrupts atk_1, kills tween, frees transient node, restores canonical target
	var e_hit := dir.make_event("hit", "boss", "p1", {"dmg": 30}, {}, "hit_1", 1, "combat_action")
	var r_hit := dir.submit_event(e_hit)
	_check(bool(r_hit.get("accepted", false)), "7a. Priority 4 Hit interrupts Priority 3 Attack")
	_check("atk_1" in cancelled_ids, "7b. Interrupted attack emitted cancellation signal")
	_check(not tw.is_valid(), "10a. Cancelled attack tween killed")
	_check(rig.position.is_equal_approx(Vector3(1.0, 2.0, -3.0)), "9. Cancelled attack restored canonical target transform")
	await process_frame
	_check(not is_instance_valid(transient), "10b. Cancelled attack transient node freed")

	# 8. Victory and defeat persistence (terminal Priority 5 blocks lower priority events)
	var e_vic := dir.make_event("victory", "p1", "boss", {"gold": 50}, {}, "vic_1", 1, "terminal_outcome")
	var r_vic := dir.submit_event(e_vic)
	_check(bool(r_vic.get("accepted", false)) and dir.is_terminal_outcome_active(), "8a. Victory enters persistent terminal state")
	_check("hit_1" in cancelled_ids, "8b. Terminal Victory preempts active Hit")
	var e_after := dir.make_event("hit", "boss", "p1", {}, {}, "hit_after_vic", 1, "combat_action")
	var r_after := dir.submit_event(e_after)
	_check(not bool(r_after.get("accepted", true)) and str(r_after.get("category", "")) == "terminal", "8c. Lower-priority event cannot overwrite terminal outcome")

	# 11. Scene teardown cleans active events & transient nodes
	var tw2 := rig.create_tween()
	tw2.tween_property(rig, "rotation_degrees:y", 90.0, 1.0)
	var temp_vic_node := Node3D.new()
	host.add_child(temp_vic_node)
	dir.track_tween("vic_1", tw2)
	dir.track_node("vic_1", temp_vic_node)
	dir.track_canonical_target("vic_1", rig)
	host.queue_free()
	await process_frame
	_check(not is_instance_valid(temp_vic_node) and not tw2.is_valid(), "11. Scene teardown cancels active presentation tweens and cleans nodes")
	print("  OK 2: Priority arbitration, Hit interrupt, Victory persistence & scene teardown verified")


func _test_reduced_motion_and_rapid_events() -> void:
	var dir := DirectorScript.new()
	dir.configure("rm_arena", 1)
	root.add_child(dir)
	var box := Node3D.new()
	box.position = Vector3(0.0, 1.0, 0.0)
	root.add_child(box)
	await process_frame

	# 12. Reduced Motion mid-event toggle settles targets and keeps terminal state intact
	UiMotion.set_reduced_motion(false)
	for i in range(12):
		var ev := dir.make_event("card_play", "p1", "boss", {"idx": i}, {}, "rapid_%d" % i, 1, "combat_action")
		dir.submit_event(ev)
	var active_ids := dir.get_active_event_ids()
	_check(active_ids.size() == 1 and active_ids[0] == "rapid_11", "12a. Rapid burst replaces lower/equal event in group cleanly (no stacked owners)")

	var tw := box.create_tween()
	tw.tween_property(box, "position:y", 5.0, 1.0)
	dir.track_tween("rapid_11", tw)
	dir.track_canonical_target("rapid_11", box)
	box.position = Vector3(0.0, 3.5, 0.0)

	UiMotion.set_reduced_motion(true)
	_check(not tw.is_valid(), "12b. Mid-event Reduced Motion toggle kills active director tween")
	_check(box.position.is_equal_approx(Vector3(0.0, 1.0, 0.0)), "12c. Mid-event Reduced Motion toggle restores canonical target transform")

	UiMotion.set_reduced_motion(false)
	dir.queue_free()
	box.queue_free()
	await process_frame
	print("  OK 3: Reduced Motion interaction & rapid event bursts verified")


func _test_singleplayer_nonblocking_integration() -> void:
	# 13. Non-blocking gameplay progression on real BattleTable3D
	var tbl := BattleTable.new()
	root.add_child(tbl)
	await process_frame

	var dir := tbl.get_presentation_director()
	_check(dir != null and is_instance_valid(dir), "13a. BattleTable3D owns scene-local CombatPresentationDirector")

	tbl.player_hand = [
		{"suit": "CERVEN", "rank": "8", "pts": 8, "edition": "NORMAL", "rname": "Eight"},
		{"suit": "ZALUD", "rank": "8", "pts": 8, "edition": "NORMAL", "rname": "Eight"},
	]
	tbl.active_suit_id = "CERVEN"
	tbl.discard_pile = [{"suit": "CERVEN", "rank": "9", "pts": 9, "edition": "NORMAL"}]
	tbl.is_player_turn = true
	tbl.busy_animating = false
	tbl.cards_tucked = false
	tbl.player_card_nodes.clear()
	for _i in range(2):
		var cn := Node3D.new()
		tbl.add_child(cn)
		tbl.player_card_nodes.append(cn)

	tbl._toggle_stage_card(0)
	_check(0 in tbl.staged_card_indices, "13b. Staging card updates BattleTable3D state immediately")
	_check(dir.get_metrics()["accepted"] >= 1, "13c. Staging card recorded semantic event in BattleTable3D director")

	tbl._trigger_boss_recoil_stagger(true)
	var m_hit := dir.get_metrics()
	_check(m_hit["accepted"] >= 2, "13d. Boss recoil stagger submits Priority 4 hit event")

	tbl.queue_free()
	await process_frame
	print("  OK 4: Singleplayer BattleTable3D non-blocking semantic integration verified")


func _test_multiplayer_authority_dedup_and_reconnect() -> void:
	# 14, 15, 16. Host-authoritative MpAuthority -> MpBattleTable3D deduplication & stale generation rejection
	var auth := MpAuthority.new()
	var seats := [
		{"peer_id": 1, "name": "Host", "is_bot": false, "deck_cfg": {"char_id": "CHAR_GUILLOTINE"}},
		{"peer_id": -1, "name": "Bot", "is_bot": true, "deck_cfg": {"char_id": "CHAR_MONARCH"}},
	]
	auth.setup_match(seats, {"game_mode": MpConfig.GAME_MODE_FFA})
	_check(auth.match_generation == 1, "15a. MpAuthority starts match_generation == 1")

	var emitted_evts: Array[Dictionary] = []
	auth.broadcast_vfx_event.connect(func(e: Dictionary): emitted_evts.append(e))

	var tbl := MpTable.new()
	root.add_child(tbl)
	await process_frame
	tbl._on_public_state({
		"match_generation": 1,
		"turn_seat": 0,
		"active_suit": "CERVEN",
		"pending_draw_stack": 0,
		"deck_count": 24,
		"match_over": false,
		"top_card": {"suit": "CERVEN", "rank": "9", "edition": "NORMAL"},
		"seats": [
			{"seat_idx": 0, "name": "Host", "hp": 120, "max_hp": 120, "shields": 3, "hand_count": 2, "deck_count": 24, "alive": true, "char_id": "CHAR_GUILLOTINE", "sword_skin": "SWORD_RUNE", "mist_cloaked": false},
			{"seat_idx": 1, "name": "Bot", "hp": 120, "max_hp": 120, "shields": 3, "hand_count": 1, "deck_count": 24, "alive": true, "char_id": "CHAR_MONARCH", "sword_skin": "SWORD_RUNE", "mist_cloaked": false},
		],
	})
	await process_frame

	auth.active_suit = "CERVEN"
	auth.discard_pile = [{"suit": "CERVEN", "rank": "9", "pts": 9, "edition": "NORMAL"}]
	auth.seats[0]["hand"] = [{"suit": "CERVEN", "rank": "10", "pts": 10, "edition": "KNIGHT", "uid": 8001}]
	auth.seats[1]["hand"] = [{"suit": "CERVEN", "rank": "8", "pts": 8, "edition": "NORMAL", "uid": 8002}]
	auth.turn_seat = 0
	auth.handle_play_cards(1, 0, [0], 1, "")
	_check(not emitted_evts.is_empty(), "15b. MpAuthority emits semantic event with event_id and match_generation")

	var ev0 := emitted_evts[0]
	_check(str(ev0.get("event_id", "")).begins_with("mp_1_"), "15c. Host event carries mp_1_* event_id")
	_check(int(ev0.get("scene_generation", 0)) == 1, "15d. Host event carries scene_generation == 1")
	_check(not ev0.has("tween_progress") and not ev0.has("client_transform"), "15e. Host event contains zero transforms or tween progress")

	# 14. Duplicate replay on client MpBattleTable3D must only present once!
	var mp_dir := tbl.get_presentation_director()
	var log_before := tbl._combat_log_lines.size()
	tbl._on_vfx_event(ev0)
	tbl._on_vfx_event(ev0)
	_check(tbl._combat_log_lines.size() == log_before + 1, "14a. Duplicate MP event only logs/presents once")
	_check(int(mp_dir.get_metrics().get("rejected_duplicate", 0)) == 1, "14b. Duplicate MP event counted in director metrics")

	# 16. Match replacement / reconnect advances match_generation and rejects stale gen-1 events
	auth.setup_match(seats, {"game_mode": MpConfig.GAME_MODE_FFA})
	_check(auth.match_generation == 2, "16a. Rematch/replacement advances MpAuthority match_generation to 2")
	tbl._on_public_state({
		"match_generation": 2,
		"turn_seat": 0,
		"active_suit": "CERVEN",
		"pending_draw_stack": 0,
		"deck_count": 24,
		"match_over": false,
		"top_card": {"suit": "CERVEN", "rank": "9", "edition": "NORMAL"},
		"seats": [
			{"seat_idx": 0, "name": "Host", "hp": 120, "max_hp": 120, "shields": 3, "hand_count": 2, "deck_count": 24, "alive": true, "char_id": "CHAR_GUILLOTINE", "sword_skin": "SWORD_RUNE", "mist_cloaked": false},
			{"seat_idx": 1, "name": "Bot", "hp": 120, "max_hp": 120, "shields": 3, "hand_count": 1, "deck_count": 24, "alive": true, "char_id": "CHAR_MONARCH", "sword_skin": "SWORD_RUNE", "mist_cloaked": false},
		],
	})
	_check(mp_dir.get_scene_generation() == 2, "16b. MpBattleTable3D syncs director scene_generation to 2")
	var log_before_stale := tbl._combat_log_lines.size()
	var stale_ev := ev0.duplicate(true)
	stale_ev["event_id"] = "mp_1_999"
	tbl._on_vfx_event(stale_ev)
	_check(tbl._combat_log_lines.size() == log_before_stale, "16c. Stale gen-1 MP event rejected after gen-2 match replacement")
	_check(int(mp_dir.get_metrics().get("rejected_stale", 0)) >= 1, "16d. Stale MP event recorded in director metrics")

	tbl.queue_free()
	await process_frame


func _test_task4_sp_mp_card_timing_and_target_flow() -> void:
	# 17. Task 4: SP BattleTable3D _pace, staging/unstaging reversibility, and MP target_select/stage flow
	var BtScript := preload("res://scripts/battle_table_3d.gd")
	var bt := BtScript.new()
	root.add_child(bt)
	bt.start_3d_battle(
		{"id": "stredovek", "name": "Bohemia", "suit": "CERVEN", "target": 180},
		{"id": "CERVEN", "name": "Hearts", "back_tex": "res://assets/table/card_back.png"},
		false,
		{"stage_data": {"stage_idx": 0, "city_name": "Prague"}, "target_score": 180, "language": "en"}
	)
	await process_frame
	bt.tutorial_mode = false
	bt.is_practice_duel = false
	bt.intro_animating = false
	bt.busy_animating = false
	bt.is_player_turn = true
	bt.cards_tucked = false
	bt.cam_view_mode = bt.CameraViewMode.CARDS

	bt.apply_options({"game_pace": "fast", "language": "en"})
	var sp_fast: float = bt._pace(0.40)
	bt.apply_options({"game_pace": "normal", "language": "en"})
	var sp_norm: float = bt._pace(0.40)
	bt.apply_options({"game_pace": "relaxed", "language": "en"})
	var sp_rel: float = bt._pace(0.40)
	_check(sp_fast < sp_norm and sp_norm < sp_rel, "17a. BattleTable3D._pace observes fast < normal < relaxed")

	if bt.player_hand.size() >= 2:
		bt.player_hand[0]["suit"] = bt.active_suit_id
		bt.player_hand[0]["rank"] = "8"
		bt.player_hand[1]["suit"] = bt.active_suit_id
		bt.player_hand[1]["rank"] = "8"
		bt._toggle_stage_card(0)
		_check(0 in bt.staged_card_indices, "17b. SP _toggle_stage_card stages card 0")
		bt._toggle_stage_card(0)
		_check(not (0 in bt.staged_card_indices), "17c. SP _toggle_stage_card unstages card 0 cleanly (reversible)")

	bt.queue_free()
	await process_frame

	# MP stage + target_select through MpPresentationDirector
	var tbl := MpTable.new()
	root.add_child(tbl)
	await process_frame
	tbl._on_public_state({
		"match_generation": 1,
		"turn_seat": 0,
		"active_suit": "CERVEN",
		"pending_draw_stack": 0,
		"deck_count": 24,
		"match_over": false,
		"top_card": {"suit": "CERVEN", "rank": "9", "edition": "NORMAL"},
		"seats": [
			{"seat_idx": 0, "name": "Host", "hp": 120, "max_hp": 120, "shields": 3, "hand_count": 2, "deck_count": 24, "alive": true, "char_id": "CHAR_GUILLOTINE", "sword_skin": "SWORD_RUNE", "mist_cloaked": false},
			{"seat_idx": 1, "name": "Bot1", "hp": 120, "max_hp": 120, "shields": 3, "hand_count": 2, "deck_count": 24, "alive": true, "char_id": "CHAR_MONARCH", "sword_skin": "SWORD_RUNE", "mist_cloaked": false},
			{"seat_idx": 2, "name": "Bot2", "hp": 120, "max_hp": 120, "shields": 3, "hand_count": 2, "deck_count": 24, "alive": true, "char_id": "CHAR_JESTER", "sword_skin": "SWORD_RUNE", "mist_cloaked": false},
		],
	})
	tbl.my_seat = 0
	tbl.my_hand = [
		{"suit": "CERVEN", "rank": "8", "pts": 8, "edition": "NORMAL", "uid": 9101},
		{"suit": "GULA", "rank": "8", "pts": 8, "edition": "NORMAL", "uid": 9102},
	]
	tbl._rebuild_local_hand_ui()
	tbl._toggle_mp_stage_card(0)
	_check(0 in tbl.selected_indices, "17d. MP _toggle_mp_stage_card stages card 0")
	tbl._toggle_mp_stage_card(0)
	_check(tbl.selected_indices.is_empty(), "17e. MP _toggle_mp_stage_card unstages card 0 cleanly")
	tbl.select_mp_target(2)
	_check(tbl.selected_target == 2, "17f. MP select_mp_target updates selected_target to 2")
	var mp_dir := tbl.get_presentation_director()
	_check(int(mp_dir.get_metrics().get("accepted", 0)) >= 3 and mp_dir.get_active_event_ids().is_empty(), "17g. MP stage & target_select events accepted and completed non-blockingly")

	tbl.queue_free()
	await process_frame
	print("  OK 5: Multiplayer host authority, deduplication & stale generation rejection verified")
