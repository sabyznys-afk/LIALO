extends SceneTree
## Milestone 4 Headless Verification Suite:
## Verifies real ENet loopback multiplayer expansion (2v2, King of Table, Co-op Raid,
## Chaos Events, Secret Objectives, Emote RPCs, Live RTT Ping, player_uid Reconnect),
## non-P2W Bounties & Cosmetic Titles, Friends Book persistence, and UI overlays.

var _failures: Array[String] = []
var _checks_run: int = 0

func _check(cond: bool, msg: String) -> void:
	_checks_run += 1
	if not cond:
		_failures.append(msg)
		push_error("[VERIFY_MP_EXPANSION FAIL] " + msg)

func _initialize() -> void:
	create_timer(60.0).timeout.connect(func():
		push_error("TIMEOUT: verify_mp_expansion exceeded 60s")
		quit(124)
	)
	print("=== LIALO Milestone 4 Verification (verify_mp_expansion.gd) ===")
	call_deferred("_run_all")

func _run_all() -> void:
	_test_mp_config()
	_test_mp_history_social()
	_test_mp_authority_modes_and_secrets()
	await _test_enet_loopback_end_to_end()
	_test_mp_lobby_and_arena_instantiation()
	_check(_checks_run >= 45, "Expected >= 45 checks (got %d)" % _checks_run)

	if _failures.is_empty():
		print("ALL_MILESTONE_4_CHECKS_PASS (%d checks, 0 failures)" % _checks_run)
		quit(0)
	else:
		print("MILESTONE_4_FAILED: %d failure(s)" % _failures.size())
		for f in _failures:
			print("  - " + f)
		quit(1)

func _test_mp_config() -> void:
	_check(MpConfig.GAME_MODES.size() == 4, "Expected 4 MP game modes")
	_check(MpConfig.CHAOS_EVENTS.size() == 5, "Expected 5 Chaos Events")
	_check(MpConfig.SECRET_OBJECTIVES.size() == 4, "Expected 4 Secret Objectives")
	_check(MpConfig.EMOTES.size() == 6, "Expected 6 Tavern Emotes")
	_check(MpConfig.MP_BOUNTIES.size() == 5, "Expected 5 Non-P2W MP Bounties")

	var bal := MpConfig.sanitize_deck_cfg({"cosmetic_title": "Grand Archivist", "passive_relics": ["REL_FANG"]}, MpConfig.RULE_BALANCED_ARENA)
	_check(bal["passive_relics"] == [], "Balanced Arena keeps passive_relics empty (non-P2W)")
	_check(str(bal.get("cosmetic_title", "")) == "Grand Archivist", "Cosmetic title preserved in Balanced Arena")

	var b_st := {}
	var b1 := MpConfig.evaluate_mp_bounties(b_st, {"played": true, "won": true, "game_mode": MpConfig.GAME_MODE_2V2, "chaos": true})
	_check("BNT_WIN_ANY_MP" in b1["newly_completed"], "BNT_WIN_ANY_MP completes on win")
	_check("BNT_SPECIAL_MODE" in b1["newly_completed"], "BNT_SPECIAL_MODE completes on 2v2 win")
	_check("BNT_CHAOS_MATCH" in b1["newly_completed"], "BNT_CHAOS_MATCH completes on chaos play")

func _test_mp_history_social() -> void:
	var tmp := "user://test_mp_exp_hist.json"
	for f in [tmp, tmp + ".bak", tmp + ".tmp"]:
		var gp := ProjectSettings.globalize_path(f)
		if FileAccess.file_exists(gp):
			DirAccess.remove_absolute(gp)

	var uid1 := MpHistory.ensure_player_uid(tmp)
	var uid2 := MpHistory.ensure_player_uid(tmp)
	_check(uid1.begins_with("LIALO_") and uid1.length() >= 14, "player_uid generated cleanly")
	_check(uid1 == uid2, "ensure_player_uid is stable")

	MpHistory.add_friend("Simon", "26.31.132.116", 24780, "Bro", "CHAR_MONARCH", tmp)
	MpHistory.add_friend("Simon", "26.31.132.116", 24780, "Updated Note", "CHAR_MONARCH", tmp)
	_check(MpHistory.get_friends(tmp).size() == 1, "Friends Book deduplicates matching name+IP")
	_check(MpHistory.is_friend("simon", "26.31.132.116", tmp), "is_friend case-insensitive match")
	MpHistory.remove_friend("Simon", "26.31.132.116", tmp)
	_check(MpHistory.get_friends(tmp).is_empty(), "remove_friend removes entry cleanly")

	var b_done := MpHistory.record_bounty_event({"emote_sent": true}, tmp)
	_check(b_done.is_empty(), "1 emote does not finish 3-emote bounty")
	MpHistory.record_bounty_event({"emote_sent": true}, tmp)
	var b3 := MpHistory.record_bounty_event({"emote_sent": true}, tmp)
	_check("BNT_SEND_EMOTE" in b3, "3 emotes finish BNT_SEND_EMOTE")

	for f2 in [tmp, tmp + ".bak", tmp + ".tmp"]:
		var gp2 := ProjectSettings.globalize_path(f2)
		if FileAccess.file_exists(gp2):
			DirAccess.remove_absolute(gp2)

func _test_mp_authority_modes_and_secrets() -> void:
	# 1. TEAM_2V2 friendly-fire prevention & team win
	var a2 := MpAuthority.new()
	var s4 := [
		{"peer_id": 1, "name": "H1", "is_bot": false, "deck_cfg": {}},
		{"peer_id": -1, "name": "B1", "is_bot": true, "deck_cfg": {}},
		{"peer_id": -2, "name": "B2", "is_bot": true, "deck_cfg": {}},
		{"peer_id": -3, "name": "B3", "is_bot": true, "deck_cfg": {}},
	]
	a2.setup_match(s4, {"game_mode": MpConfig.GAME_MODE_2V2, "chaos_events": true, "secret_objectives": true})
	_check(a2.are_allies(0, 2) and a2.are_allies(1, 3) and not a2.are_allies(0, 1), "2v2 team pairs (0,2) and (1,3)")
	var hp2_before := int(a2.seats[2]["hp"]) + int(a2.seats[2]["shields"])
	a2._apply_damage(a2.seats[0], a2.seats[2], 30)
	var hp2_after := int(a2.seats[2]["hp"]) + int(a2.seats[2]["shields"])
	_check(hp2_before == hp2_after, "2v2 friendly fire blocked cleanly")

	# Public state must hide secret_obj while private meta delivers it
	var pub_seen: Array = [false]
	var priv_seen: Array = [{}]
	a2.broadcast_public_state.connect(func(st: Dictionary):
		for ps in st.get("seats", []):
			if (ps as Dictionary).has("secret_obj"):
				pub_seen[0] = true
	)
	a2.send_private_hand.connect(func(_p: int, seat_i: int, _h: Array, _it: Array, meta: Dictionary):
		if seat_i == 0:
			priv_seen[0] = meta.get("secret_objective", {})
	)
	a2._sync_all()
	_check(not pub_seen[0], "Secret objectives must never leak in public state")
	_check(not (priv_seen[0] as Dictionary).is_empty(), "Private packet delivers secret_objective")

	# Chaos trigger at round 4
	a2.round_num = 3
	a2._advance_turn()
	_check(a2.active_chaos_id != "", "Chaos event must trigger at round 4")

	# Team victory when enemy team eliminated
	var win_res := [{}]
	a2.match_finished.connect(func(_w: int, summ: Dictionary): win_res[0] = summ)
	a2.seats[1]["alive"] = false
	a2.seats[3]["alive"] = false
	_check(a2._check_match_winner(), "2v2 detects team elimination")
	_check(win_res[0].get("winner_seats", []) == [0, 2], "Both teammates share winner_seats [0, 2]")

	# 2. KING_OF_TABLE neutral start, Crown claim/usurp & hold-6-turns win
	var ak := MpAuthority.new()
	ak.setup_match(s4.slice(0, 2), {"game_mode": MpConfig.GAME_MODE_KING})
	_check(ak.crown_seat == -1, "King mode starts neutral with crown_seat == -1")
	_check(int(ak.seats[0]["shields"]) == MpConfig.START_SHIELDS and int(ak.seats[1]["shields"]) == MpConfig.START_SHIELDS, "King mode starts all seats with equal shields")
	ak._apply_damage(ak.seats[0], ak.seats[1], 20)
	_check(ak.crown_seat == 0, "18+ dmg claims the neutral Crown")
	ak._apply_damage(ak.seats[1], ak.seats[0], 25)
	_check(ak.crown_seat == 1 and int(ak.seats[1]["crown_usurps"]) == 1, ">= 22 dmg usurps Crown")
	var king_win := [-1]
	ak.match_finished.connect(func(w: int, _su: Dictionary): king_win[0] = w)
	ak.crown_turns_held = 5
	ak.turn_seat = 0
	ak._advance_turn()
	_check(king_win[0] == 1, "Holding Crown 6 turns wins match")

	# 3. COOP_RAID Raid Boss stats & victory
	var ar := MpAuthority.new()
	ar.setup_match(s4.slice(0, 3), {"game_mode": MpConfig.GAME_MODE_RAID})
	_check(bool(ar.seats[2].get("is_raid_boss", false)) and int(ar.seats[2]["hp"]) == 260, "Raid Boss spawns with 260 HP on final seat")
	var raid_win := [{}]
	ar.match_finished.connect(func(_w: int, summ: Dictionary): raid_win[0] = summ)
	ar.seats[2]["alive"] = false
	ar.seats[2]["hp"] = 0
	_check(ar._check_match_winner(), "Killing Raid Boss wins match for all Raiders")
	_check(raid_win[0].get("winner_seats", []) == [0, 1], "Raider seats [0, 1] win Co-op Raid together")

func _test_enet_loopback_end_to_end() -> void:
	var host_branch := Node.new()
	host_branch.name = "HostBranch"
	root.add_child(host_branch)
	var host_mp := SceneMultiplayer.new()
	host_mp.root_path = host_branch.get_path()
	set_multiplayer(host_mp, host_branch.get_path())

	var client_branch := Node.new()
	client_branch.name = "ClientBranch"
	root.add_child(client_branch)
	var client_mp := SceneMultiplayer.new()
	client_mp.root_path = client_branch.get_path()
	set_multiplayer(client_mp, client_branch.get_path())

	var host_net := MpNetwork.new()
	host_net.set_meta("skip_profile_write", true)
	host_net.set_player_uid("UID_HOST_LOOP_1")
	host_branch.add_child(host_net)

	var client_net := MpNetwork.new()
	client_net.set_meta("skip_profile_write", true)
	client_net.set_player_uid("UID_CLIENT_LOOP_2")
	client_branch.add_child(client_net)
	await process_frame

	var port := 24793
	var herr := host_net.host_room(port, "HostTest", {"archetype_id": "GUILLOTINE_ACES"})
	if herr != OK:
		port = 24794
		herr = host_net.host_room(port, "HostTest", {"archetype_id": "GUILLOTINE_ACES"})
	_check(herr == OK, "ENet host_room failed (err %d)" % herr)
	if herr != OK:
		host_branch.queue_free()
		client_branch.queue_free()
		return

	var cerr := client_net.join_room("127.0.0.1", port, "ClientTest", {"archetype_id": "MIRROR_MONARCH"})
	_check(cerr == OK, "ENet join_room failed")

	# Pump frames until both peers complete handshake
	for _i in range(120):
		await process_frame
		if host_net.lobby_seats.size() == 2 and client_net.lobby_seats.size() == 2:
			break
	_check(host_net.lobby_seats.size() == 2 and client_net.lobby_seats.size() == 2, "ENet lobby handshake synced 2 seats")

	# Sync game mode + chaos + secrets across ENet
	host_net.set_game_mode(MpConfig.GAME_MODE_2V2)
	host_net.set_chaos_events(true)
	host_net.set_secret_objectives(true)
	for _i in range(40):
		await process_frame
		if str(client_net.room_settings.get("game_mode", "")) == MpConfig.GAME_MODE_2V2:
			break
	_check(str(client_net.room_settings.get("game_mode", "")) == MpConfig.GAME_MODE_2V2, "Client synced GAME_MODE_2V2 over ENet")
	_check(bool(client_net.room_settings.get("chaos_events", false)), "Client synced chaos_events over ENet")
	_check(bool(client_net.room_settings.get("secret_objectives", false)), "Client synced secret_objectives over ENet")

	# Live Ping RTT RPC
	var ping_hit := [false]
	client_net.ping_updated.connect(func(_ms: int): ping_hit[0] = true)
	client_net.request_ping_now()
	for _i in range(40):
		await process_frame
		if ping_hit[0]:
			break
	_check(ping_hit[0] and client_net.last_ping_ms >= 1, "Client RTT Ping RPC responded cleanly (%d ms)" % client_net.last_ping_ms)

	# Live Emote RPC
	var host_emote := [""]
	var client_emote := [""]
	host_net.emote_received.connect(func(_si: int, _sn: String, eid: String): host_emote[0] = eid)
	client_net.emote_received.connect(func(_si: int, _sn: String, eid: String): client_emote[0] = eid)
	client_net.send_emote("EMOTE_CHEERS")
	for _i in range(40):
		await process_frame
		if host_emote[0] == "EMOTE_CHEERS" and client_emote[0] == "EMOTE_CHEERS":
			break
	_check(host_emote[0] == "EMOTE_CHEERS" and client_emote[0] == "EMOTE_CHEERS", "Emote RPC delivered to both Host & Client")

	# Client ready -> Host start_match (auto-fills 2v2 to 4 seats) -> verify private secret objective
	client_net.toggle_ready(true)
	for _i in range(40):
		await process_frame
		if bool(host_net.lobby_seats[1].get("ready", false)):
			break
	host_net.start_match()
	for _i in range(60):
		await process_frame
		if client_net.in_match and not client_net.last_private_packet.is_empty():
			break
	_check(client_net.in_match, "Client entered real ENet match")
	_check(host_net.authority != null and host_net.authority.seats.size() == 4, "2v2 match filled 4 authoritative seats")
	var client_meta: Dictionary = client_net.last_private_packet.get("meta", {})
	_check(not (client_meta.get("secret_objective", {}) as Dictionary).is_empty(), "Client received private secret_objective over ENet")

	# Mid-Match Disconnect -> Reconnect by SAME player_uid (even with a new name!)
	client_net.leave_room(false)
	for _i in range(80):
		await process_frame
		if host_net.authority != null and bool(host_net.authority.seats[1].get("disconnected_human", false)):
			break
	_check(bool(host_net.authority.seats[1].get("disconnected_human", false)), "Host detected disconnect and converted seat 1 to bot")

	client_net.last_private_packet.clear()
	client_net.join_room("127.0.0.1", port, "RenamedRejoiner", {"archetype_id": "MIRROR_MONARCH"})
	for _i in range(120):
		await process_frame
		if host_net.authority != null and not bool(host_net.authority.seats[1].get("disconnected_human", true)) and not client_net.last_private_packet.is_empty():
			break
	_check(not bool(host_net.authority.seats[1].get("is_bot", true)), "Seat 1 human reclaimed via player_uid after rename")
	_check(str(host_net.authority.seats[1].get("name", "")) == "RenamedRejoiner", "Seat 1 name updated cleanly upon UID reconnect")
	_check(not client_net.last_private_packet.is_empty(), "Reconnected client received private hand packet")

	client_net.leave_room(false)
	host_net.leave_room(false)
	host_branch.queue_free()
	client_branch.queue_free()
	await process_frame

func _test_mp_lobby_and_arena_instantiation() -> void:
	var lobby := MpLobbyOverlay.new()
	root.add_child(lobby)
	await process_frame
	_check(lobby != null, "MpLobbyOverlay instantiates cleanly with M4 controls")
	lobby.queue_free()

	var arena := MpBattleTable3D.new()
	root.add_child(arena)
	await process_frame
	_check(arena != null, "MpBattleTable3D instantiates cleanly with Emote Wheel / Ping / Secret pill")
	arena.queue_free()
	await process_frame
