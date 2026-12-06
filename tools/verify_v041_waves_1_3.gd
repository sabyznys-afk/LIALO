extends SceneTree
## Comprehensive verification suite for LIALO v0.4.1 Waves 1-3:
## - MpDraftEngine (Triple Draft 7 rounds + Mega Draft bans & snake counter-picking)
## - All 4 MP Character Passives & 22s 1v1 Turn Timer in MpAuthority
## - SteamMpBridge fallback, ELO window widening & 30s bot backfill
## - MpHistory ELO math, 6 Rank Divisions, shared Florins & milestone unlocks
## - 4 new 2.5D Boss multi-layer puppets & BattleTable3D portrait resolution
## - Toon RAM cache eviction, Codex search/era filters & Map Synergy Pill

const MpConfig := preload("res://scripts/mp/mp_config.gd")
const MpDraftEngine := preload("res://scripts/mp/mp_draft_engine.gd")
const MpAuthority := preload("res://scripts/mp/mp_authority.gd")
const SteamMpBridge := preload("res://scripts/mp/steam_mp_bridge.gd")
const MpHistory := preload("res://scripts/mp/mp_history.gd")
const Toon := preload("res://scripts/toon_style.gd")
const BattleTable3D := preload("res://scripts/battle_table_3d.gd")
const CodexPanel := preload("res://scripts/ui/chronicle_codex_panel.gd")
const RegionalMap := preload("res://scripts/ui/regional_map_25d.gd")
const PirateMap := preload("res://scripts/ui/pirate_ocean_map_3d.gd")

var _failures: Array[String] = []
var _checks: int = 0

func _check(cond: bool, msg: String) -> void:
	_checks += 1
	if not cond:
		_failures.append(msg)
		push_error("[VERIFY_WAVES_1_3 FAIL] " + msg)

func _initialize() -> void:
	print("=== LIALO v0.4.1 Waves 1-3 Verification ===")
	create_timer(60.0).timeout.connect(func(): quit(124))
	call_deferred("_run_all")

func _run_all() -> void:
	_test_triple_draft()
	_test_mega_draft()
	_test_character_passives_and_1v1_timer()
	_test_steam_bridge_and_ranked_history()
	_test_boss_portraits_and_ram_eviction()
	_test_campaign_qol_widgets()
	await process_frame
	_check(_checks >= 30, "Expected >= 30 checks, ran %d" % _checks)
	if _failures.is_empty():
		print("ALL_V041_WAVES_1_3_PASS (%d checks, 0 failures)" % _checks)
		quit(0)
	else:
		print("V041_WAVES_1_3_FAILED (%d failure(s)):" % _failures.size())
		for f in _failures:
			print("  - " + f)
		quit(1)

func _test_triple_draft() -> void:
	var de := MpDraftEngine.new()
	var completed_cfgs := {}
	de.draft_completed.connect(func(out: Dictionary): completed_cfgs.merge(out, true))
	var seats := [
		{"seat_idx": 0, "peer_id": 1, "name": "Host", "is_bot": false},
		{"seat_idx": 1, "peer_id": -2, "name": "Bot", "is_bot": true},
	]
	de.start_draft(MpConfig.DRAFT_TRIPLE, seats, 4242)
	_check(de.active and de.phase == "TRIPLE_ROUND", "Triple Draft should start active in TRIPLE_ROUND")
	for _r in range(MpDraftEngine.TRIPLE_TOTAL_ROUNDS):
		var offers := de.get_private_choices(0)
		_check(offers.size() == 3, "Triple Draft round must offer 3 choices (got %d)" % offers.size())
		var ok := de.submit_pick(0, str(offers[0]["id"]))
		_check(ok, "Triple Draft pick should succeed for seat 0")
	_check(not de.active and de.phase == "DONE", "Triple Draft should complete after 7 rounds")
	_check(completed_cfgs.has(0) and completed_cfgs.has(1), "Triple Draft must output deck_cfg for both seats")
	_check((completed_cfgs[0]["power_cards"] as Array).size() == 3, "Triple Draft seat 0 should draft 3 Power Cards")
	_check((completed_cfgs[0]["table_relics"] as Array).size() == 2, "Triple Draft seat 0 should draft 2 Items")

func _test_mega_draft() -> void:
	var de := MpDraftEngine.new()
	var completed_cfgs := {}
	de.draft_completed.connect(func(out: Dictionary): completed_cfgs.merge(out, true))
	var seats := [
		{"seat_idx": 0, "peer_id": 1, "name": "Host", "is_bot": false},
		{"seat_idx": 1, "peer_id": -2, "name": "Bot", "is_bot": true},
	]
	de.start_draft(MpConfig.DRAFT_MEGA, seats, 7777)
	_check(de.phase == "MEGA_CHAR", "Mega Draft starts in MEGA_CHAR")
	_check(de.submit_pick(0, "CHAR_MONARCH"), "Seat 0 selects CHAR_MONARCH in MEGA_CHAR")
	_check(de.phase == "MEGA_BAN", "Mega Draft transitions to MEGA_BAN")
	var ban_id := str(de.mega_pool[0]["id"])
	_check(de.submit_ban(0, ban_id), "Seat 0 bans first open card")
	var banned_cnt := 0
	for e in de.mega_pool:
		if str(e["status"]) == "BANNED":
			banned_cnt += 1
	_check(banned_cnt == 2, "Both seat 0 and bot seat 1 must ban 1 card each (got %d)" % banned_cnt)
	_check(de.phase == "MEGA_PICK", "Mega Draft transitions to MEGA_PICK")
	var guard := 0
	while de.active and de.phase == "MEGA_PICK" and guard < 20:
		guard += 1
		if de.current_actor_seat == 0:
			var rec0: Dictionary = de.seat_records[0]
			var picked := false
			for e in de.mega_pool:
				if str(e["status"]) == "OPEN" and de._can_seat_take_mega_entry(rec0, e):
					picked = de.submit_pick(0, str(e["id"]))
					break
			_check(picked, "Seat 0 should always find a valid Mega Draft pick")
	_check(not de.active and completed_cfgs.has(0) and completed_cfgs.has(1), "Mega Draft finishes with valid decks")
	_check(str(completed_cfgs[0]["character_id"]) == "CHAR_MONARCH", "Mega Draft preserves selected character")

func _test_character_passives_and_1v1_timer() -> void:
	var a := MpAuthority.new()
	var seats := [
		{"peer_id": 1, "name": "MonarchP", "is_bot": false, "deck_cfg": {"character_id": "CHAR_MONARCH", "archetype_id": "MIRROR_MONARCH"}},
		{"peer_id": -2, "name": "MistBot", "is_bot": true, "deck_cfg": {"character_id": "CHAR_MISTBLADE", "archetype_id": "MISTBLADE_DUELIST"}},
	]
	a.setup_match(seats, {})
	_check(is_equal_approx(a.turn_timeout_sec, MpConfig.TURN_TIMEOUT_1V1_SEC), "1v1 turn timeout defaults to 22.0s")
	_check(int(a.seats[0]["shields"]) == MpConfig.START_SHIELDS + 10, "CHAR_MONARCH starts with +10 bonus Shield")

	# Test CHAR_MISTBLADE passive on Knight play
	var passive_events: Array = []
	a.broadcast_vfx_event.connect(func(e: Dictionary):
		if str(e.get("type", "")) == "PASSIVE_TRIGGER":
			passive_events.append(e)
	)
	a.turn_seat = 1
	a.seats[1]["hand"] = [{"id": "CERVEN_8", "suit": "CERVEN", "rank": "8", "pts": 8, "edition": "KNIGHT", "power_id": ""}]
	a.discard_pile = [{"id": "CERVEN_7", "suit": "CERVEN", "rank": "7", "pts": 7, "edition": "NORMAL", "power_id": ""}]
	a.active_suit = "CERVEN"
	var sh_before := int(a.seats[1]["shields"])
	a.handle_play_cards(1, 1, [0], 0, "CERVEN")
	_check(int(a.seats[1]["shields"]) >= sh_before + 6, "CHAR_MISTBLADE grants +6 Shield on Knight play")
	_check(not passive_events.is_empty(), "PASSIVE_TRIGGER VFX event emitted on passive activation")

	# Test CHAR_JESTER passive
	var aj := MpAuthority.new()
	aj.setup_match([
		{"peer_id": 1, "name": "JesterP", "is_bot": false, "deck_cfg": {"character_id": "CHAR_JESTER"}},
		{"peer_id": -2, "name": "Dummy", "is_bot": true, "deck_cfg": {"character_id": "CHAR_GUILLOTINE"}},
	], {})
	aj.turn_seat = 0
	aj.seats[0]["hand"] = [{"id": "CERVEN_H", "suit": "CERVEN", "rank": "H", "pts": 16, "edition": "THIEF", "power_id": ""}]
	aj.discard_pile = [{"id": "ZELEN_7", "suit": "ZELEN", "rank": "7", "pts": 7, "edition": "NORMAL", "power_id": ""}]
	aj.active_suit = "ZELEN"
	var g_before := int(aj.seats[0]["gold"])
	aj.handle_play_cards(1, 0, [0], 1, "CERVEN")
	_check(int(aj.seats[0]["gold"]) >= g_before + 5, "CHAR_JESTER grants +5 Gold on Wild/Thief play")

func _test_steam_bridge_and_ranked_history() -> void:
	var sb := SteamMpBridge.new()
	_check(SteamMpBridge.get_current_elo_window(5.0) == SteamMpBridge.ELO_WINDOW_INITIAL, "ELO window starts at 150")
	_check(SteamMpBridge.get_current_elo_window(18.0) == SteamMpBridge.ELO_WINDOW_WIDE, "ELO window widens to 400 at 18s")
	_check(SteamMpBridge.get_current_elo_window(30.0) == 0, "ELO window opens to Any at 30s")
	sb.start_random_1v1_matchmaking(1120, MpConfig.DRAFT_TRIPLE, true)
	_check(sb.matchmaking_active, "Matchmaking becomes active")
	sb.tick(31.0)
	_check(sb.matchmaking_bot_ready, "Smart bot backfill becomes ready after 30s")
	sb.cancel_matchmaking()
	_check(not sb.matchmaking_active, "Matchmaking cancels cleanly")

	_check(MpHistory.compute_elo_delta(1000, 1000, true, 28) == 14, "Equal ELO win yields +14")
	_check(str(MpHistory.get_rank_division(900)["id"]) == "IRON", "900 ELO -> IRON")
	_check(str(MpHistory.get_rank_division(1000)["id"]) == "BRONZE", "1000 ELO -> BRONZE")
	_check(str(MpHistory.get_rank_division(1150)["id"]) == "SILVER", "1150 ELO -> SILVER")
	_check(str(MpHistory.get_rank_division(1300)["id"]) == "GOLD", "1300 ELO -> GOLD")
	_check(str(MpHistory.get_rank_division(1450)["id"]) == "OBSIDIAN", "1450 ELO -> OBSIDIAN")
	_check(str(MpHistory.get_rank_division(1650)["id"]) == "SOVEREIGN", "1650 ELO -> SOVEREIGN")

	var test_path := "user://verify_waves_1_3_mp_tmp.json"
	if FileAccess.file_exists(test_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(test_path))
	var rew := MpHistory.evaluate_mp_rewards(true, true, true, 1000, false, test_path)
	_check(int(rew["florins_earned"]) == 75, "First PvP Draft win earns 35+15+25=75 Florins (got %d)" % int(rew["florins_earned"]))
	_check(int(rew["new_elo"]) == 1014, "PvP Ranked win updates ELO to 1014")
	if FileAccess.file_exists(test_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(test_path))

func _test_boss_portraits_and_ram_eviction() -> void:
	var bt := BattleTable3D.new()
	_check(bt._resolve_opponent_character_25d_id("stredovek", 1, "WEALTHY_BARON") == "exp_barnabas", "WEALTHY_BARON -> exp_barnabas")
	_check(bt._resolve_opponent_character_25d_id("prohibicia", 1, "UNINVITED_TAXMAN") == "exp_vaelen", "UNINVITED_TAXMAN -> exp_vaelen")
	_check(bt._resolve_opponent_character_25d_id("antika", 1, "NEARSIGHTED_SCRIBE") == "exp_ptolemos", "NEARSIGHTED_SCRIBE -> exp_ptolemos")
	_check(bt._resolve_opponent_character_25d_id("act_vi", 3, "UNNAMED_SCRIBE") == "exp_unnamed_scribe", "UNNAMED_SCRIBE -> exp_unnamed_scribe")
	bt.free()

	for cid in ["exp_barnabas", "exp_vaelen", "exp_ptolemos", "exp_unnamed_scribe"]:
		for layer in ["L1_torso.png", "L2_head.png", "L3_prop.png", "glow.png"]:
			var fp := "res://assets/characters/25d_multi/%s/%s" % [cid, layer]
			_check(FileAccess.file_exists(fp), "Missing 2.5D multi layer: %s" % fp)

	Toon._tex_cache["res://assets/story/comics/COMIC_CITY_VENICE/p1_L0_bg.png"] = null
	Toon._tex_cache["res://assets/maps/region_antika.png"] = null
	var evicted := Toon.clear_era_textures("antika")
	_check(evicted >= 1, "Toon.clear_era_textures('antika') evicts non-antika heavy textures")

func _test_campaign_qol_widgets() -> void:
	var cp := CodexPanel.new()
	cp.populate({"unlocked_lore": ["LORE_01"], "achievements": []}, "en")
	cp.apply_filter("barnabas", "ALL")
	_check(cp.get_tab_count() == 4, "Codex keeps 4 tabs with search/filter bar")
	cp.free()

	var rm := RegionalMap.new()
	rm.set_deck_synergy_summary("4-Ace Guillotine • Power 3/3")
	_check(is_instance_valid(rm._synergy_pill_lbl) and rm._synergy_pill_lbl.text.contains("Guillotine"), "RegionalMap25D Synergy Pill updates cleanly")
	rm.free()

	var pm := PirateMap.new()
	root.add_child(pm)
	pm.set_deck_synergy_summary("Mistblade • Power 2/3")
	_check(is_instance_valid(pm._synergy_pill_lbl) and pm._synergy_pill_lbl.text.contains("Mistblade"), "PirateOceanMap3D Synergy Pill updates cleanly")
	pm.queue_free()
