extends SceneTree
## v0.4.1 Multiplayer Integrity Verification Suite:
## Verifies 3-phase Co-op Raid Boss AI, fair neutral King of the Table,
## genuine CHAOS_INVERT_RANKS scoring, Woodcut shader application on MP meshes,
## duplicate [BOT] prevention, and localized VFX event handlers.

const MpAuthority := preload("res://scripts/mp/mp_authority.gd")
const MpConfig := preload("res://scripts/mp/mp_config.gd")
const MpTable := preload("res://scripts/mp/mp_battle_table_3d.gd")
const MpNet := preload("res://scripts/mp/mp_network.gd")
const MpLobby := preload("res://scripts/mp/mp_lobby_overlay.gd")

var _failures: Array[String] = []
var _checks_run: int = 0

func _check(cond: bool, msg: String) -> void:
	_checks_run += 1
	if not cond:
		_failures.append(msg)
		push_error("[VERIFY_V041_MP FAIL] " + msg)

func _initialize() -> void:
	print("=== LIALO v0.4.1 Multiplayer Integrity Verification ===")
	call_deferred("_run_all")

func _run_all() -> void:
	_test_raid_boss_scaling_and_phases()
	_test_fair_neutral_king_of_table()
	_test_real_chaos_invert_ranks()
	_test_woodcut_mesh_and_no_double_bot()
	await process_frame
	_check(_checks_run >= 20, "Expected >= 20 checks (got %d)" % _checks_run)

	if _failures.is_empty():
		print("ALL_V041_MP_INTEGRITY_PASS (%d checks, 0 failures)" % _checks_run)
		quit(0)
	else:
		print("V041_MP_INTEGRITY_FAILED: %d failure(s)" % _failures.size())
		for f in _failures:
			print("  - " + f)
		quit(1)

func _make_seats(n: int) -> Array:
	var out := []
	for i in range(n):
		out.append({"peer_id": 1 if i == 0 else -i, "name": "P%d" % (i + 1), "is_bot": (i > 0), "deck_cfg": {}})
	return out

func _test_raid_boss_scaling_and_phases() -> void:
	var a2 := MpAuthority.new()
	a2.setup_match(_make_seats(2), {"game_mode": MpConfig.GAME_MODE_RAID})
	_check(int(a2.seats[1]["hp"]) == 200, "2-seat Raid Boss scales to 200 HP")

	var a4 := MpAuthority.new()
	a4.setup_match(_make_seats(4), {"game_mode": MpConfig.GAME_MODE_RAID})
	_check(int(a4.seats[3]["hp"]) == 320, "4-seat Raid Boss scales to 320 HP")

	var events: Array[String] = []
	a4.broadcast_vfx_event.connect(func(e: Dictionary): events.append(str(e.get("type", ""))))
	_check(a4.raid_phase == 1 and a4.raid_telegraph == "TEMPEST_SWEEP", "Raid starts in Phase 1 with TEMPEST_SWEEP telegraph")
	# Drop boss to 60% HP -> Phase 2
	a4._apply_damage(a4.seats[0], a4.seats[3], 160)
	_check(a4.raid_phase == 2 and a4.raid_telegraph == "INVERT_PULSE", "Raid shifts to Phase 2 at <=65% HP")
	# Drop boss below 30% HP -> Phase 3
	a4._apply_damage(a4.seats[0], a4.seats[3], 130)
	_check(a4.raid_phase == 3 and a4.raid_telegraph == "EXECUTION_GAZE", "Raid shifts to Phase 3 at <=30% HP")
	_check("RAID_PHASE_SHIFT" in events, "Raid phase shifts emit RAID_PHASE_SHIFT VFX events")

func _test_fair_neutral_king_of_table() -> void:
	var ak := MpAuthority.new()
	ak.setup_match(_make_seats(3), {"game_mode": MpConfig.GAME_MODE_KING})
	_check(ak.crown_seat == -1, "KING_OF_TABLE starts neutral with crown_seat == -1")
	for s in ak.seats:
		_check(int(s["shields"]) == MpConfig.START_SHIELDS, "Seat %d starts with equal %d shields" % [int(s["seat_idx"]), MpConfig.START_SHIELDS])

	ak._apply_damage(ak.seats[0], ak.seats[1], 14)
	_check(ak.crown_seat == -1, "< 18 dmg must not claim the neutral Crown")
	ak._apply_damage(ak.seats[2], ak.seats[1], 19)
	_check(ak.crown_seat == 2, "18+ dmg claims the neutral Crown")
	var gold_before := int(ak.seats[1]["gold"])
	var sh_before := int(ak.seats[1]["shields"])
	ak._apply_damage(ak.seats[1], ak.seats[2], 24)
	_check(ak.crown_seat == 1, ">= 22 dmg usurps the Crown")
	_check(int(ak.seats[1]["gold"]) >= gold_before + 30 and int(ak.seats[1]["shields"]) >= sh_before + 10, "Usurping Crown grants +30 Fl & +10 Shd regicide bounty")

func _test_real_chaos_invert_ranks() -> void:
	var ac := MpAuthority.new()
	ac.setup_match(_make_seats(2), {"game_mode": MpConfig.GAME_MODE_FFA, "chaos_events": true})
	ac.active_suit = "CERVEN"
	ac.discard_pile = [{"suit": "CERVEN", "rank": "9", "pts": 9, "edition": "NORMAL"}]
	ac.seats[0]["hand"] = [
		{"suit": "CERVEN", "rank": "7", "pts": 7, "edition": "NORMAL", "uid": 9001},
		{"suit": "CERVEN", "rank": "E", "pts": 20, "edition": "NORMAL", "uid": 9002},
		{"suit": "GULA", "rank": "10", "pts": 10, "edition": "NORMAL", "uid": 9003},
		{"suit": "ZALUD", "rank": "10", "pts": 10, "edition": "NORMAL", "uid": 9004},
	]
	ac.seats[1]["hp"] = 500
	ac.seats[1]["max_hp"] = 500
	ac.seats[1]["shields"] = 0
	ac.chaos_invert_turns = 2
	ac.turn_seat = 0
	ac.handle_play_cards(1, 0, [0], 1, "")
	var dmg_7 := 500 - int(ac.seats[1]["hp"])

	ac.seats[1]["hp"] = 500
	ac.seats[1]["shields"] = 0
	ac.turn_seat = 0
	ac.pending_draw_stack = 0
	ac.active_suit = "CERVEN"
	ac.handle_play_cards(1, 0, [0], 1, "")
	var dmg_e := 500 - int(ac.seats[1]["hp"])
	_check(dmg_7 > dmg_e, "CHAOS_INVERT_RANKS makes Rank 7 (%d dmg) hit harder than Rank E (%d dmg)" % [dmg_7, dmg_e])

func _test_woodcut_mesh_and_no_double_bot() -> void:
	var tbl := MpTable.new()
	root.add_child(tbl)
	var n := tbl._load_mp_character_glb("CHAR_GUILLOTINE", Color.GOLD)
	var found_woodcut := false
	var stack := [n]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is MeshInstance3D:
			var mi := cur as MeshInstance3D
			if mi.material_override is ShaderMaterial and (mi.material_override as ShaderMaterial).shader == tbl.CHAR_WOODCUT_SHADER:
				found_woodcut = true
		for ch in cur.get_children():
			stack.append(ch)
	_check(found_woodcut, "_load_mp_character_glb applies character_3d_woodcut_gouache.gdshader to MP character meshes")
	# Exercise new VFX event handlers cleanly inside tree without errors
	tbl._on_vfx_event({"type": "CHAOS_EVENT", "chaos_id": "CHAOS_INVERT_RANKS"})
	tbl._on_vfx_event({"type": "RAID_PHASE_SHIFT", "phase": 2, "telegraph": "INVERT_PULSE"})
	tbl._on_vfx_event({"type": "CROWN_USURPED", "name": "Host", "claimed": true})
	_check(tbl.combat_log_rtl.text.length() > 0, "New MP VFX event handlers log localized entries")
	n.queue_free()
	tbl.queue_free()

	var net := MpNet.new()
	root.add_child(net)
	net.host_room(24799, "HostBotCheck", {})
	net.add_test_bot()
	_check(net.lobby_seats.size() == 2 and not str(net.lobby_seats[1]["name"]).contains("[BOT]"), "add_test_bot stores clean bot name without baked [BOT] tag")
	net.leave_room()
	net.queue_free()

	# Also verify Raid Bot turns & Bot inverted rank priority
	var ar := MpAuthority.new()
	ar.setup_match(_make_seats(3), {"game_mode": MpConfig.GAME_MODE_RAID})
	ar.turn_seat = 2
	var hp0_before := int(ar.seats[0]["hp"]) + int(ar.seats[0]["shields"])
	ar._perform_bot_turn(ar.seats[2])
	var hp0_after := int(ar.seats[0]["hp"]) + int(ar.seats[0]["shields"])
	_check(hp0_after < hp0_before, "Raid Boss executes Tempest Sweep AoE during its turn")

	# Verify MpLobbyOverlay renders without [BOT] [BOT] duplication
	var net2 := MpNet.new()
	root.add_child(net2)
	net2.host_room(24798, "LobbyHost", {})
	net2.add_test_bot()
	var ml := MpLobby.new()
	ml.configure(net2)
	root.add_child(ml)
	ml._render_4_seats(net2.lobby_seats, net2.room_settings)
	var dup_bot := false
	for ch in ml._seats_grid.get_children():
		for sub in ch.find_children("*", "Label", true, false):
			if (sub as Label).text.find("[BOT]  [BOT]") >= 0:
				dup_bot = true
	_check(not dup_bot, "MpLobbyOverlay never renders duplicate [BOT] [BOT] tags")
	_check(is_instance_valid(ml._social_backdrop) and ml._social_backdrop.visible == false, "MpLobbyOverlay wraps social modal in centered backdrop")
	net2.leave_room(false)
	ml.queue_free()
	net2.queue_free()
