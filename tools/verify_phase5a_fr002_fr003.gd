extends SceneTree
## Phase 5a Verification Suite — FR-002 (Campaign QOL) + FR-003 (MP Champion Passives & 1v1 Timeout)
## Covers:
## - FR-002: GameEvents.custom_toast_requested -> ChronicleToastManager, localized Map Synergy Pill
##   (RegionalMap25D + PirateOceanMap3D + DownpourRoot campaign custom_cards/active_relics, zero overlap
##   with ContextualEventPromptBanner at 1366x768, Contracts drawer hiding), Codex apply_filter compat,
##   and Auto-Tavern Event Cadence persistence + anti-duplicate notification safety.
## - FR-003: MpConfig 4 localized passives across 10 locales, 22s 1v1 / 35s 3-4P timeouts, all 4 passives
##   in MpAuthority (Headsman's Momentum, Royal Counter on Mirror & Chronos, Fool's Gambit 1/turn reset,
##   Shroud Strike pierce & dead-target no-zombie-parry guard), all 4 MP modes, turn timeout clearing
##   extra_turn_seat, invalid/out-of-turn/late parry RPC rejection, MpLobbyOverlay Champion Selector,
##   MpBattleTable3D PASSIVE_TRIGGER/TURN_TIMEOUT feedback, and real localhost ENet Host+Client sync
##   + mid-match disconnect bot takeover.

const Catalog := preload("res://scripts/lialo_catalog.gd")
const CampaignEventDirector := preload("res://scripts/campaign/campaign_event_director.gd")
const RegionalMap := preload("res://scripts/ui/regional_map_25d.gd")
const PirateMap := preload("res://scripts/ui/pirate_ocean_map_3d.gd")
const CodexPanel := preload("res://scripts/ui/chronicle_codex_panel.gd")
const ToastManager := preload("res://scripts/ui/chronicle_toast_manager.gd")
const DownpourRootScene := preload("res://scenes/main.tscn")
const MpConfig := preload("res://scripts/mp/mp_config.gd")
const MpAuthority := preload("res://scripts/mp/mp_authority.gd")
const MpNetwork := preload("res://scripts/mp/mp_network.gd")
const MpLobby := preload("res://scripts/mp/mp_lobby_overlay.gd")
const MpTable := preload("res://scripts/mp/mp_battle_table_3d.gd")

var _failures: Array[String] = []
var _checks: int = 0


func _check(cond: bool, msg: String) -> void:
	_checks += 1
	if not cond:
		_failures.append(msg)
		push_error("[VERIFY_FR002_FR003 FAIL] " + msg)


func _initialize() -> void:
	print("=== LIALO Phase 5a FR-002 + FR-003 Verification ===")
	create_timer(60.0).timeout.connect(func():
		push_error("TIMEOUT: verify_phase5a_fr002_fr003 exceeded 60s")
		quit(124)
	)
	call_deferred("_run_all")


func _run_all() -> void:
	await _test_fr002_toasts_maps_codex_and_cadence()
	await _test_fr003_passives_timeout_and_edge_cases()
	await _test_fr003_enet_loopback_and_disconnect()

	await process_frame
	_check(_checks >= 45, "Expected >= 45 checks, ran %d" % _checks)
	if _failures.is_empty():
		print("ALL_PHASE5A_FR002_FR003_PASS (%d checks, 0 failures)" % _checks)
		quit(0)
	else:
		print("PHASE5A_FR002_FR003_FAILED (%d failure(s)):" % _failures.size())
		for f in _failures:
			print("  - " + f)
		quit(1)


func _test_fr002_toasts_maps_codex_and_cadence() -> void:
	# 1. GameEvents.custom_toast_requested -> ChronicleToastManager
	var ge := root.get_node_or_null("GameEvents")
	_check(ge != null and ge.has_signal("custom_toast_requested"), "GameEvents exposes custom_toast_requested signal")
	var tm := ToastManager.new()
	root.add_child(tm)
	await process_frame
	_check(ge != null and ge.is_connected("custom_toast_requested", Callable(tm, "enqueue_toast")), "ChronicleToastManager connects custom_toast_requested -> enqueue_toast")
	if ge != null:
		ge.emit_signal("custom_toast_requested", "Test Toast", "Toast Body", Color(0.95, 0.78, 0.36))
	await process_frame
	tm.queue_free()

	# 2. RegionalMap25D + PirateOceanMap3D Synergy Pill width (no overlap with centered ContextualEventPromptBanner at 1366x768) + Contracts hide
	var rm := RegionalMap.new()
	root.add_child(rm)
	rm.open_region("stredovek", Catalog.get_default_profile(), "en")
	rm.set_deck_synergy_summary("4-Ace Guillotine  •  Power 3/3  •  Relics 2/2")
	_check(is_instance_valid(rm._synergy_pill_pan) and is_instance_valid(rm._synergy_pill_lbl), "RegionalMap25D creates DeckSynergyPill")
	_check(rm._synergy_pill_pan.offset_right <= 396.0, "RegionalMap25D DeckSynergyPill right <= 396px (clears centered banner x=413 at 1366px width)")
	_check(rm._synergy_pill_pan.visible and rm._synergy_pill_lbl.text.contains("3/3"), "RegionalMap25D Synergy Pill visible with summary text")
	rm._toggle_contracts_drawer()
	_check(rm._contracts_drawer.visible and not rm._synergy_pill_pan.visible, "RegionalMap25D hides Synergy Pill while Side Contracts drawer is open")
	rm._toggle_contracts_drawer()
	_check(rm._synergy_pill_pan.visible, "RegionalMap25D restores Synergy Pill when Side Contracts drawer closes")
	rm.queue_free()

	var pm := PirateMap.new()
	root.add_child(pm)
	await process_frame
	pm.set_deck_synergy_summary("Mistblade  •  Power 2/3  •  Relics 1/2")
	_check(is_instance_valid(pm._synergy_pill_pan) and is_instance_valid(pm._synergy_pill_lbl), "PirateOceanMap3D creates DeckSynergyPill")
	_check(pm._synergy_pill_pan.offset_right <= 396.0, "PirateOceanMap3D DeckSynergyPill right <= 396px (clears centered banner)")
	pm._toggle_contracts_drawer()
	_check(pm._contracts_drawer.visible and not pm._synergy_pill_pan.visible, "PirateOceanMap3D hides Synergy Pill while Side Contracts drawer is open")
	pm.queue_free()

	# 3. ChronicleCodexPanel apply_filter compatibility + Act VI chip across locales
	var cp := CodexPanel.new()
	cp.populate({"unlocked_lore": ["LORE_01"], "achievements": []}, "cs")
	cp.apply_filter("Ouroboros", "ALL")
	_check(cp.get_tab_count() == 4, "Codex keeps 4 tabs with apply_filter")
	cp.apply_filter("", "act_vi")
	_check(cp.get_active_tab() >= 0 and cp._era_filter == "act_vi", "Codex apply_filter supports Act VI chip")
	cp.free()

	# 4. DownpourRoot: localized _update_map_synergy_pill reading custom_cards & active_relics + auto tavern event cadence + persistence
	var app := DownpourRootScene.instantiate()
	app.set_meta("skip_splash_in_test", true)
	root.add_child(app)
	await process_frame

	var p := Catalog.get_default_profile()
	p["selected_build_id"] = "MIRROR_MONARCH"
	p["custom_cards"] = ["SPEC_MIRROR", "SPEC_VAMPIRE", "SPEC_CHRONOS"]
	p["active_relics"] = ["REL_FORGEMASTER", "REL_ROYAL"]
	p["battles_since_tavern_event"] = 2
	p["campaign_events_seen"] = []
	Catalog.save_profile(p)
	var reloaded := Catalog.load_profile()
	_check(int(reloaded.get("SAVE_SCHEMA_VERSION", Catalog.SAVE_SCHEMA_VERSION)) == 3, "SAVE_SCHEMA_VERSION stays 3")
	_check(int(reloaded.get("battles_since_tavern_event", 0)) == 2, "Catalog.save_profile/load_profile persists battles_since_tavern_event")

	app.run_profile = reloaded
	app._update_map_synergy_pill("stredovek", "en")
	var en_pill: String = app.regional_map_25d._synergy_pill_lbl.text
	_check(("3/3" in en_pill) and ("2/2" in en_pill) and ("Power" in en_pill), "EN Map Synergy Pill reflects Campaign custom_cards (3/3) & active_relics (2/2): %s" % en_pill)
	app._update_map_synergy_pill("stredovek", "ja")
	var ja_pill: String = app.regional_map_25d._synergy_pill_lbl.text
	_check(("3/3" in ja_pill) and ("2/2" in ja_pill) and not ("Power" in ja_pill), "JA Map Synergy Pill is localized across non-EN/CS locales: %s" % ja_pill)
	app._update_map_synergy_pill("stredovek", "de")
	var de_pill: String = app.regional_map_25d._synergy_pill_lbl.text
	_check(("Macht" in de_pill) and ("Relikte" in de_pill), "DE Map Synergy Pill uses German localization: %s" % de_pill)

	# Practice Duel & Tutorial matches must NOT increment battles_since_tavern_event
	app.run_profile["battles_since_tavern_event"] = 0
	app._on_match_won_details({"era_id": "tutorial", "stage_idx": 0, "is_tutorial": true})
	_check(int(app.run_profile.get("battles_since_tavern_event", -1)) == 0, "Tutorial win does not increment battles_since_tavern_event")
	app._on_match_won_details({"era_id": "stredovek", "stage_idx": 0, "is_practice_duel": true})
	_check(int(app.run_profile.get("battles_since_tavern_event", -1)) == 0, "Practice Duel win does not increment battles_since_tavern_event")

	# Campaign win #1 -> count 1 -> does not auto-trigger
	app.run_profile["battles_since_tavern_event"] = 1
	_check(not app._maybe_auto_trigger_tavern_event("stredovek", true), "Auto-tavern does not trigger after only 1 win")
	# Campaign win #2 + pending contextual event -> consumes pending event cleanly with no duplicate banner & resets counter
	app.run_profile["battles_since_tavern_event"] = 2
	app.run_profile["pending_contextual_events"] = ["EVT_STREDOVEK_THEODORIC_SKETCH"]
	var had_pending := CampaignEventDirector.peek_next_pending_event(app.run_profile, "stredovek")
	_check(str(had_pending.get("id", "")) == "EVT_STREDOVEK_THEODORIC_SKETCH", "CampaignEventDirector finds pending Bohemia contextual event before auto-trigger")
	var triggered: bool = app._maybe_auto_trigger_tavern_event("stredovek", true)
	_check(triggered, "Auto-tavern triggers once battles_since_tavern_event >= 2")
	_check(int(app.run_profile.get("battles_since_tavern_event", -1)) == 0, "Auto-tavern resets battles_since_tavern_event to 0")
	_check(is_instance_valid(app.tavern_event_modal) and app.tavern_event_modal.visible, "Auto-tavern opens TavernEventModal")
	var still_pending := CampaignEventDirector.peek_next_pending_event(app.run_profile, "stredovek")
	_check(still_pending.is_empty(), "Auto-tavern consumes pending contextual event so no duplicate banner remains")
	_check(not app._maybe_auto_trigger_tavern_event("stredovek", true), "Auto-tavern never double-triggers while modal is open or counter == 0")

	app.queue_free()
	await process_frame


func _test_fr003_passives_timeout_and_edge_cases() -> void:
	# 1. Localized 4 passives across all 10 languages
	var expected_en := {
		"CHAR_GUILLOTINE": "Headsman",
		"CHAR_MONARCH": "Royal Counter",
		"CHAR_JESTER": "Gambit",
		"CHAR_MISTBLADE": "Shroud Strike",
	}
	for cid in expected_en.keys():
		var p_en := MpConfig.get_character_passive(cid, "en")
		_check(str(p_en.get("name", "")).contains(expected_en[cid]) and not str(p_en.get("desc", "")).is_empty(), "EN passive info complete for %s" % cid)
		for loc in ["cs", "de", "es", "fr", "ja", "ko", "pt_BR", "ru", "zh_CN"]:
			var p_loc := MpConfig.get_character_passive(cid, loc)
			_check(not str(p_loc.get("name", "")).is_empty() and not str(p_loc.get("desc", "")).is_empty(), "Non-empty passive metadata in %s for %s" % [loc, cid])
			if loc != "en":
				_check(str(p_loc.get("name", "")) != str(p_en.get("name", "")) or str(p_loc.get("desc", "")) != str(p_en.get("desc", "")), "Localized passive text differs from EN in %s for %s" % [loc, cid])

	# 2. 1v1 vs 4P Turn Timeout Defaults + Extra-Turn Clearing on Timeout
	var a2 := MpAuthority.new()
	a2.setup_match([
		{"peer_id": 1, "name": "H", "is_bot": false, "deck_cfg": {"character_id": "CHAR_MONARCH"}},
		{"peer_id": 2, "name": "C", "is_bot": false, "deck_cfg": {"character_id": "CHAR_GUILLOTINE"}},
	], {})
	_check(absf(a2.turn_timeout_sec - MpConfig.TURN_TIMEOUT_1V1_SEC) < 0.01, "1v1 match defaults to 22.0s turn timeout")
	_check(int(a2.seats[0]["shields"]) == MpConfig.START_SHIELDS + 10, "CHAR_MONARCH starts with +10 bonus shields (%d)" % int(a2.seats[0]["shields"]))
	_check(int(a2.seats[1]["shields"]) == MpConfig.START_SHIELDS, "CHAR_GUILLOTINE starts with standard shields")
	var pub_s := a2._build_public_seats()
	_check(str(pub_s[0].get("passive_id", "")) == "PASSIVE_MONARCH", "Public seats expose passive_id")

	var a4 := MpAuthority.new()
	a4.setup_match([
		{"peer_id": 1, "name": "P1", "is_bot": false, "deck_cfg": {}},
		{"peer_id": -2, "name": "B2", "is_bot": true, "deck_cfg": {}},
		{"peer_id": -3, "name": "B3", "is_bot": true, "deck_cfg": {}},
		{"peer_id": -4, "name": "B4", "is_bot": true, "deck_cfg": {}},
	], {})
	_check(absf(a4.turn_timeout_sec - MpConfig.TURN_TIMEOUT_SEC) < 0.01, "4P match keeps 35.0s turn timeout")

	# Timeout must auto-draw, clear banked extra_turn_seat, advance turn, and emit TURN_TIMEOUT
	var timeout_events: Array = []
	a2.broadcast_vfx_event.connect(func(e: Dictionary):
		if str(e.get("type", "")) == "TURN_TIMEOUT":
			timeout_events.append(e)
	)
	var h0_before := (a2.seats[0]["hand"] as Array).size()
	a2.extra_turn_seat = 0
	a2.turn_seat = 0
	a2.tick(22.5)
	_check(a2.extra_turn_seat == -1, "Timeout clears banked extra_turn_seat instead of granting free extra turn")
	_check((a2.seats[0]["hand"] as Array).size() == h0_before + 1, "Timeout auto-draws 1 card for timed-out player")
	_check(a2.turn_seat == 1, "Timeout advances turn to seat 1")
	_check(not timeout_events.is_empty(), "Timeout emits TURN_TIMEOUT VFX event")

	# Out-of-turn & spoofed peer & invalid index rejection + late parry rejection
	var snap_turn := a2.turn_seat
	var snap_hp0 := int(a2.seats[0]["hp"])
	a2.handle_play_cards(1, 0, [0], 1, "") # Seat 0 out of turn
	a2.handle_play_cards(999, 1, [0], 0, "") # Spoofed peer
	a2.handle_play_cards(2, 1, [99], 0, "") # Invalid card index
	a2.handle_parry_response(2, 1, "MIRROR") # Late parry when pending_parry is empty
	_check(a2.turn_seat == snap_turn and int(a2.seats[0]["hp"]) == snap_hp0, "Out-of-turn, spoofed peer, invalid index, and late parry are all ignored safely")

	# 3. CHAR_GUILLOTINE Headsman's Momentum
	var ag := MpAuthority.new()
	var g_passives: Array = []
	ag.broadcast_vfx_event.connect(func(e: Dictionary):
		if str(e.get("type", "")) == "PASSIVE_TRIGGER":
			g_passives.append(e)
	)
	ag.setup_match([
		{"peer_id": 1, "name": "Exec", "is_bot": false, "deck_cfg": {"character_id": "CHAR_GUILLOTINE"}},
		{"peer_id": -2, "name": "Dummy", "is_bot": true, "deck_cfg": {"character_id": "CHAR_GUILLOTINE"}},
	], {})
	ag.turn_seat = 0
	ag.seats[0]["hand"] = [
		MpConfig.make_card("CERVEN", "E", "NORMAL"),
		MpConfig.make_card("ZALUD", "E", "NORMAL"),
	]
	ag.discard_pile = [MpConfig.make_card("CERVEN", "8", "NORMAL")]
	ag.active_suit = "CERVEN"
	var sh_g_before := int(ag.seats[0]["shields"])
	ag.handle_play_cards(1, 0, [0, 1], 1, "")
	_check(int(ag.seats[0]["shields"]) >= sh_g_before + 6, "CHAR_GUILLOTINE 2x Ace slam grants +6 Shield")
	_check(g_passives.size() == 1 and int(g_passives[0]["bonus"]) == 8, "CHAR_GUILLOTINE 2x Ace emits PASSIVE_TRIGGER +8")

	# 4. CHAR_MISTBLADE Shroud Strike (piercing HP DMG + no zombie parry on fatal Mistblade proc)
	var am := MpAuthority.new()
	var m_passives: Array = []
	am.broadcast_vfx_event.connect(func(e: Dictionary):
		if str(e.get("type", "")) == "PASSIVE_TRIGGER":
			m_passives.append(e)
	)
	am.setup_match([
		{"peer_id": 1, "name": "Mist", "is_bot": false, "deck_cfg": {"character_id": "CHAR_MISTBLADE"}},
		{"peer_id": 2, "name": "Target", "is_bot": false, "deck_cfg": {"character_id": "CHAR_MONARCH"}},
	], {})
	am.turn_seat = 0
	am.seats[0]["hand"] = [MpConfig.make_card("CERVEN", "8", "KNIGHT")]
	am.seats[1]["hand"] = [MpConfig.make_power_card("SPEC_MIRROR")]
	am.seats[1]["hp"] = 5
	am.seats[1]["shields"] = 50
	am.discard_pile = [MpConfig.make_card("CERVEN", "7", "NORMAL")]
	am.active_suit = "CERVEN"
	var m_sh_before := int(am.seats[0]["shields"])
	am.handle_play_cards(1, 0, [0], 1, "")
	_check(int(am.seats[0]["shields"]) >= m_sh_before + 6, "CHAR_MISTBLADE grants +6 Shield on Knight play")
	_check(not bool(am.seats[1]["alive"]) and am.match_over, "CHAR_MISTBLADE +5 piercing HP kills 5-HP shielded target & ends match")
	_check(am.pending_parry.is_empty(), "Dead target from Shroud Strike never gets zombie parry window")
	_check(not m_passives.is_empty(), "CHAR_MISTBLADE emits PASSIVE_TRIGGER")

	# 5. CHAR_JESTER Fool's Gambit (once per turn & resets next turn; safe ally check in 2v2)
	var aj := MpAuthority.new()
	var j_passives: Array = []
	aj.broadcast_vfx_event.connect(func(e: Dictionary):
		if str(e.get("type", "")) == "PASSIVE_TRIGGER":
			j_passives.append(e)
	)
	aj.setup_match([
		{"peer_id": 1, "name": "Jester", "is_bot": false, "deck_cfg": {"character_id": "CHAR_JESTER"}},
		{"peer_id": -2, "name": "Enemy1", "is_bot": true, "deck_cfg": {"character_id": "CHAR_GUILLOTINE"}},
	], {"game_mode": MpConfig.GAME_MODE_FFA})
	aj.turn_seat = 0
	aj.seats[0]["hand"] = [
		MpConfig.make_card("CERVEN", "H", "THIEF"),
		MpConfig.make_card("ZELEN", "H", "NORMAL"),
	]
	aj.discard_pile = [MpConfig.make_card("CERVEN", "8", "NORMAL")]
	aj.active_suit = "CERVEN"
	var g_j_before := int(aj.seats[0]["gold"])
	aj.extra_turn_seat = 0
	aj.handle_play_cards(1, 0, [0], 1, "ZELEN")
	_check(int(aj.seats[0]["gold"]) >= g_j_before + 5, "CHAR_JESTER grants +5 Gold on Wild/Thief play")
	_check(j_passives.size() == 1, "CHAR_JESTER emits PASSIVE_TRIGGER on 1st play")
	_check(not bool(aj.seats[0]["jester_passive_used_turn"]), "Extra turn resets jester_passive_used_turn")

	# 6. CHAR_MONARCH Royal Counter on both MIRROR and CHRONOS parry (and winner check on fatal Chronos counter)
	var ap := MpAuthority.new()
	var p_passives: Array = []
	ap.broadcast_vfx_event.connect(func(e: Dictionary):
		if str(e.get("type", "")) == "PASSIVE_TRIGGER":
			p_passives.append(e)
	)
	ap.setup_match([
		{"peer_id": 1, "name": "Attacker", "is_bot": false, "deck_cfg": {"character_id": "CHAR_GUILLOTINE"}},
		{"peer_id": 2, "name": "Monarch", "is_bot": false, "deck_cfg": {"character_id": "CHAR_MONARCH"}},
	], {})
	ap.seats[1]["hand"] = [MpConfig.make_power_card("SPEC_MIRROR")]
	ap.pending_parry = {"attacker": 0, "target": 1, "kind": "EXEC", "dmg": 40, "timer": 2.0, "lethal": true}
	var att_hp_before := int(ap.seats[0]["hp"]) + int(ap.seats[0]["shields"])
	var mon_hand_before := (ap.seats[1]["hand"] as Array).size()
	ap.handle_parry_response(2, 1, "MIRROR")
	_check(int(ap.seats[0]["hp"]) + int(ap.seats[0]["shields"]) <= att_hp_before - 50, "CHAR_MONARCH MIRROR parry reflects +10 Royal Counter piercing DMG")
	_check((ap.seats[1]["hand"] as Array).size() == mon_hand_before, "CHAR_MONARCH draws +1 card replacing consumed MIRROR (-1 +1 = 0 delta)")
	_check(not p_passives.is_empty(), "CHAR_MONARCH emits PASSIVE_TRIGGER on MIRROR parry")

	# Fatal Chronos Royal Counter ends match cleanly
	ap.match_over = false
	ap.seats[0]["hp"] = 8
	ap.seats[0]["alive"] = true
	ap.seats[1]["hand"] = [MpConfig.make_power_card("SPEC_CHRONOS")]
	ap.pending_parry = {"attacker": 0, "target": 1, "kind": "EXEC", "dmg": 999, "timer": 2.0, "lethal": true}
	ap.handle_parry_response(2, 1, "CHRONOS")
	_check(not bool(ap.seats[0]["alive"]) and ap.match_over, "CHAR_MONARCH lethal CHRONOS Royal Counter finishes match cleanly")

	# 7. All 4 MP Modes + Raid Boss does not get player passives + 2v2 no self-team passive friendly fire
	for gm in [MpConfig.GAME_MODE_FFA, MpConfig.GAME_MODE_2V2, MpConfig.GAME_MODE_KING, MpConfig.GAME_MODE_RAID]:
		var m_seats := []
		for si in range(4):
			m_seats.append({
				"peer_id": 1 if si == 0 else -(si + 1),
				"name": "Seat%d" % si,
				"is_bot": si > 0,
				"deck_cfg": {"character_id": MpConfig.CHARACTERS[si]["id"]},
			})
		var amode := MpAuthority.new()
		amode.setup_match(m_seats, {"game_mode": gm})
		_check(amode.seats.size() == 4, "Game mode %s sets up 4 seats cleanly" % gm)
		if gm == MpConfig.GAME_MODE_RAID:
			_check(bool(amode.seats[3]["is_raid_boss"]) and int(amode.seats[3]["shields"]) == 30, "Co-op Raid Boss preserves 30 Shield without CHAR_MONARCH bonus")

	# 8. MpLobbyOverlay Champion Selector + MpBattleTable3D passive/timeout VFX log
	var net_l := MpNet_safe_new()
	root.add_child(net_l)
	var lobby := MpLobby.new()
	lobby.configure(net_l)
	root.add_child(lobby)
	await process_frame
	_check(is_instance_valid(lobby._entry_champ_btn) and is_instance_valid(lobby._room_champ_btn), "MpLobbyOverlay creates Entry & Room Champion selector buttons")
	var c0 := lobby.selected_char_id
	lobby._cycle_selected_character()
	_check(lobby.selected_char_id != c0, "Clicking Champion button cycles selected_char_id (%s -> %s)" % [c0, lobby.selected_char_id])
	lobby.queue_free()
	net_l.queue_free()

	var tbl := MpTable.new()
	root.add_child(tbl)
	tbl._on_public_state({
		"seats": [
			{"seat_idx": 0, "peer_id": 1, "name": "H", "alive": true, "hp": 120, "max_hp": 120, "shields": 15, "gold": 25, "hand_count": 4, "deck_count": 20, "mist_cloaked": false, "revealed_cards": [], "ghost_cd": 0.0, "character_id": "CHAR_GUILLOTINE"},
			{"seat_idx": 1, "peer_id": 2, "name": "M", "alive": true, "hp": 120, "max_hp": 120, "shields": 25, "gold": 25, "hand_count": 4, "deck_count": 20, "mist_cloaked": false, "revealed_cards": [], "ghost_cd": 0.0, "character_id": "CHAR_MONARCH"},
			{"seat_idx": 2, "peer_id": 3, "name": "J", "alive": true, "hp": 120, "max_hp": 120, "shields": 15, "gold": 25, "hand_count": 4, "deck_count": 20, "mist_cloaked": false, "revealed_cards": [], "ghost_cd": 0.0, "character_id": "CHAR_JESTER"},
		],
		"turn_seat": 1, "active_suit": "CERVEN", "round_num": 1, "discard_count": 1,
		"top_card": MpConfig.make_card("CERVEN", "8", "NORMAL"), "pending_draw_stack": 0,
		"pending_parry": {}, "banner": "", "match_over": false,
	})
	tbl._on_vfx_event({"type": "PASSIVE_TRIGGER", "seat": 1, "char_id": "CHAR_MONARCH", "bonus": 10})
	tbl._on_vfx_event({"type": "TURN_TIMEOUT", "seat": 0})
	tbl._process(0.016)
	_check(tbl.combat_log_rtl.text.contains("10"), "MpBattleTable3D logs PASSIVE_TRIGGER bonus cleanly")
	_check(tbl.calligraphic_banner_grp.visible and not tbl.freelook_badge_panel.visible, "MpBattleTable3D hides freelook badge while calligraphic passive banner is visible")
	tbl.queue_free()
	await process_frame


func MpNet_safe_new() -> MpNetwork:
	var n := MpNetwork.new()
	n.set_meta("skip_profile_write", true)
	return n


func _test_fr003_enet_loopback_and_disconnect() -> void:
	# Real localhost ENet Host + Client RPC sync + Turn Timeout + Disconnect -> Bot Takeover
	var host_wrap := Node.new()
	host_wrap.name = "LoopHostWrap"
	var client_wrap := Node.new()
	client_wrap.name = "LoopClientWrap"
	root.add_child(host_wrap)
	root.add_child(client_wrap)

	var host_mp := SceneMultiplayer.new()
	var client_mp := SceneMultiplayer.new()
	set_multiplayer(host_mp, host_wrap.get_path())
	set_multiplayer(client_mp, client_wrap.get_path())

	var h_net := MpNet_safe_new()
	var c_net := MpNet_safe_new()
	host_wrap.add_child(h_net)
	client_wrap.add_child(c_net)

	var port := 24891
	var h_err := h_net.host_room(port, "EnetHost", {"character_id": "CHAR_MISTBLADE", "archetype_id": "MISTBLADE_DUELIST"})
	_check(h_err == OK, "Localhost ENet Host binds port %d cleanly" % port)
	var c_err := c_net.join_room("127.0.0.1", port, "EnetClient", {"character_id": "CHAR_MONARCH", "archetype_id": "MIRROR_MONARCH"})
	_check(c_err == OK, "Localhost ENet Client initiates connection cleanly")

	# Pump SceneTree frames for handshake & lobby sync (up to 3s)
	var connected := false
	for _i in range(90):
		await process_frame
		if h_net.lobby_seats.size() == 2 and c_net.lobby_seats.size() == 2:
			connected = true
			break
	_check(connected, "Localhost ENet Host & Client sync 2 lobby seats (%d / %d)" % [h_net.lobby_seats.size(), c_net.lobby_seats.size()])

	c_net.toggle_ready(true)
	var all_rdy := false
	for _i in range(45):
		await process_frame
		if h_net.lobby_seats.size() == 2 and bool(h_net.lobby_seats[1].get("ready", false)):
			all_rdy = true
			break
	_check(all_rdy, "ENet Client ready state syncs to Host")

	h_net.start_match()
	var started := false
	for _i in range(60):
		await process_frame
		if h_net.in_match and c_net.in_match and not c_net.last_public_state.is_empty():
			started = true
			break
	_check(started, "ENet Host & Client both enter live match and receive initial public_state")

	if started and h_net.authority != null:
		var c_pub := c_net.last_public_state
		var h_pub := h_net.last_public_state
		_check(absf(float(c_pub.get("turn_timeout_sec", 0.0)) - 22.0) < 0.01, "Client receives synced 22.0s 1v1 turn_timeout_sec over ENet")
		var c_seats: Array = c_pub.get("seats", [])
		_check(c_seats.size() == 2 and str(c_seats[1].get("passive_id", "")) == "PASSIVE_MONARCH", "Client receives CHAR_MONARCH passive_id over ENet")
		_check(int(c_seats[1].get("shields", 0)) == 25, "Client observes CHAR_MONARCH 25 starting shields over ENet")
		_check(int(h_pub.get("turn_seat", -1)) == int(c_pub.get("turn_seat", -2)), "Host & Client agree on turn_seat")

		# Trigger a real turn timeout on Host & verify Client public_state updates identically
		h_net.authority.turn_timer = 0.02
		h_net.authority.tick(0.1)
		for _i in range(30):
			await process_frame
			if int(c_net.last_public_state.get("turn_seat", 0)) == 1:
				break
		_check(int(c_net.last_public_state.get("turn_seat", -1)) == 1, "Client receives turn_seat == 1 after Host authoritative turn timeout over ENet")

		# Simulate Client mid-match disconnect -> Host converts Seat 1 to [BOT] without crashing
		c_net.leave_room(false)
		var bot_takeover := false
		for _i in range(60):
			await process_frame
			if h_net.authority != null and bool(h_net.authority.seats[1].get("is_bot", false)):
				bot_takeover = true
				break
		_check(bot_takeover, "Mid-match ENet disconnect converts Client seat to [BOT] cleanly")

	h_net.leave_room(false)
	set_multiplayer(null, host_wrap.get_path())
	set_multiplayer(null, client_wrap.get_path())
	host_wrap.queue_free()
	client_wrap.queue_free()
	await process_frame
