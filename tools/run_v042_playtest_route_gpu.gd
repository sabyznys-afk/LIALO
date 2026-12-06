extends SceneTree
## LIALO v0.4.2 Real-GPU 15-Step Player Test Route & Visual QA Screenshot Harness.
## Runs in OpenGL 3.3 Compatibility mode (omit --headless) and saves 13 PNG screenshots
## into d:\downpour-godot\screenshots\v042_world_identity\.

const SHOT_DIR := "d:/downpour-godot/screenshots/v042_world_identity"

const Catalog := preload("res://scripts/lialo_catalog.gd")
const CampaignEventDirector := preload("res://scripts/campaign/campaign_event_director.gd")
const CharacterRelationshipSystem := preload("res://scripts/campaign/character_relationship_system.gd")
const ChronicleCodexPanelScript := preload("res://scripts/ui/chronicle_codex_panel.gd")
const MpNetworkScript := preload("res://scripts/mp/mp_network.gd")
const MpTableScript := preload("res://scripts/mp/mp_battle_table_3d.gd")
const MpConfig := preload("res://scripts/mp/mp_config.gd")

var _steps_done: Array[String] = []


func _initialize() -> void:
	var watchdog := create_timer(95.0)
	watchdog.timeout.connect(func():
		push_error("TIMEOUT: run_v042_playtest_route_gpu.gd exceeded 95s")
		quit(124)
	)
	call_deferred("_run")


func _ensure_dir() -> void:
	DirAccess.make_dir_recursive_absolute(SHOT_DIR)


func _snap(filename: String, settle_frames: int = 8) -> void:
	for _i in range(settle_frames):
		await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var full_p := "%s/%s" % [SHOT_DIR, filename]
	var err := img.save_png(full_p)
	if err == OK:
		_steps_done.append(filename)
		print("SHOT_OK [%s] (%dx%d)" % [filename, img.get_width(), img.get_height()])
	else:
		push_error("SHOT_FAIL [%s] err=%d" % [filename, err])


func _launch_duel_for_shot(app: Node, era_idx: int, stage_idx: int) -> void:
	var era: Dictionary = app.get("ERAS_DATA")[era_idx]
	var e_id := str(era.get("id", "antika"))
	var prof: Dictionary = app.get("run_profile")
	if not prof.has("era_stage") or not (prof["era_stage"] is Dictionary):
		prof["era_stage"] = {}
	(prof["era_stage"] as Dictionary)[e_id] = stage_idx
	if not prof.has("era_hints_seen") or not (prof["era_hints_seen"] is Dictionary):
		prof["era_hints_seen"] = {}
	(prof["era_hints_seen"] as Dictionary)[e_id] = true
	var deck0: Dictionary = app.get("PLAYER_DECKS")[0]
	var loadout: Dictionary = app.call("_build_roguelite_loadout_for_era", era, false, stage_idx)
	loadout["profile"] = prof
	var bt = app.get("battle_3d")
	bt.call("apply_options", {"language": "en", "high_fx": true, "shadow_quality": 2, "game_pace": "fast", "turn_timer_sec": 0, "duel_tips_dismissed": true})
	bt.call("start_3d_battle", era, deck0, false, loadout)
	app.call("_switch_to", app.ScreenState.MATCH_3D)
	if is_instance_valid(bt) and bt.has_method("_dismiss_all_duel_tips"):
		bt.call("_dismiss_all_duel_tips")


func _capture_mp_scene(res: Vector2i, mode: String, seat_names: Array, filename: String) -> void:
	DisplayServer.window_set_size(res)
	root.size = res
	root.content_scale_size = res
	await process_frame
	await process_frame

	var mp_net := MpNetworkScript.new()
	root.add_child(mp_net)
	mp_net.call("host_room", 24888, String(seat_names[0]), {"game_mode": mode})
	for bi in range(1, seat_names.size()):
		mp_net.call("add_test_bot")
	if mp_net.lobby_seats is Array:
		for si in range(mini(seat_names.size(), mp_net.lobby_seats.size())):
			mp_net.lobby_seats[si]["name"] = String(seat_names[si])

	var mp_table := MpTableScript.new()
	mp_table.call("configure", mp_net, false, 80)
	root.add_child(mp_table)
	await process_frame
	mp_net.call("start_match")
	if is_instance_valid(mp_table.hud_root):
		mp_table.hud_root.size = Vector2(res.x, res.y)
	await RenderingServer.frame_post_draw
	if mode == MpConfig.GAME_MODE_KING and not mp_net.last_public_state.is_empty():
		var st := mp_net.last_public_state.duplicate(true)
		st["crown_seat"] = 1
		mp_table.call("_on_public_state", st)
	await _snap(filename, 10)

	mp_net.call("leave_room", false)
	mp_table.queue_free()
	mp_net.queue_free()
	await process_frame
	await process_frame


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("run_v042_playtest_route_gpu.gd requires a real OpenGL 3.3 GPU window (omit --headless)")
		quit(2)
		return

	_ensure_dir()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	root.size = Vector2i(1920, 1080)
	root.content_scale_size = Vector2i(1920, 1080)
	await process_frame
	await RenderingServer.frame_post_draw

	print("=== LIALO v0.4.2 Real-GPU 15-Step Playtest Route ===")

	var main_ps := load("res://scenes/main.tscn") as PackedScene
	var app := main_ps.instantiate()
	root.add_child(app)
	await process_frame
	await process_frame

	var opts: Dictionary = app.get("game_options")
	opts["alpha_welcome_seen_v02"] = true
	opts["language"] = "en"
	opts["tutorial_done"] = true
	opts["duel_tips_dismissed"] = true
	app.set("game_options", opts)
	LialoI18n.set_language("en")
	if is_instance_valid(app.get("splash_intro_node")):
		app.get("splash_intro_node").call("skip_intro")

	# Prepare rich veteran progression profile for campaign showcases
	var prof: Dictionary = Catalog.get_default_profile()
	prof["gold"] = 195
	prof["era_unlocked"] = {"antika": true, "rim": true, "stredovek": true, "objavy": true, "prohibicia": true}
	prof["completed_eras"] = ["antika", "rim", "stredovek"]
	prof["era_cleared"] = {"antika": true, "rim": true, "stredovek": true}
	prof["era_stage"] = {"antika": 0, "rim": 0, "stredovek": 1, "objavy": 0, "prohibicia": 0}
	prof["era_hints_seen"] = {"antika": true, "rim": true, "stredovek": true, "objavy": true, "prohibicia": true}
	prof["unlocked_lore"] = ["LORE_01", "LORE_02", "LORE_04", "LORE_07", "LORE_09", "LORE_14", "LORE_18", "LORE_22"]
	prof["faction_reputation"] = {"FAC_IRON_CURIA": -30, "FAC_TEMPEST_BRETHREN": 32, "FAC_BOHEMIAN_GUILD": 28, "FAC_BLACK_LEDGER": 20}
	prof["card_editions"] = {"c1": "MAGE", "c2": "MAGE", "c3": "KNIGHT", "c4": "THIEF"}
	prof["active_relics"] = ["REL_PHOENIX_ASH", "REL_GUILD_SEAL"]
	prof["campaign_act_vi_unlocked"] = true
	CharacterRelationshipSystem.adjust_affinity(prof, "WEALTHY_BARON", 30, 2, 2, 0)
	CharacterRelationshipSystem.adjust_affinity(prof, "BUREAUCRAT_FILIBUSTER", -28, 1, 0, 0)
	CampaignEventDirector.evaluate_post_duel_triggers(prof, {"era_id": "antika", "stage_idx": 0}, true)
	app.set("run_profile", prof)

	# Step 1-2: Preserved Main Lobby (v0.4.2)
	app.call("_switch_to", app.ScreenState.MAIN_MENU)
	app.call("_refresh_options_ui", true)
	await _snap("01_main_lobby.png", 12)

	# Step 3: World Map with MapDeckSynergyPill & Contextual Tavern Event Banner
	app.call("_switch_to", app.ScreenState.WORLD_3D)
	app.call("_refresh_map_roguelite_hud")
	app.call("refresh_contextual_event_banner", "")
	await _snap("02_world_map_synergy_event.png", 10)

	# Step 4: Regional Map Enriched Stop Identity (Bohemia - Karlstejn / Kutna Hora)
	app.call("_open_region_map", "stredovek")
	await _snap("03_regional_map_stop_identity.png", 10)
	if is_instance_valid(app.get("_regional_map_25d_inst")):
		app.get("_regional_map_25d_inst").call("close_region")

	# Step 5: Era 1 - Egypt (NILE_FLOOD_CYCLE + bespoke exp_ptolemos)
	_launch_duel_for_shot(app, 0, 0)
	await _snap("04_duel_antika_ptolemos.png", 12)

	# Step 6: Era 3 - Venice (FLORIN_BUYOUT + bespoke exp_barnabas + Patron -25% discount)
	_launch_duel_for_shot(app, 2, 1)
	await _snap("05_duel_venice_barnabas.png", 12)

	# Step 7: Era 4 - Piracy (POWDER_KEG_FUSE + bespoke exp_barnacle_bob)
	_launch_duel_for_shot(app, 3, 0)
	await _snap("06_duel_piracy_bob_keg.png", 12)

	# Step 8: Era 5 - 1929 Speakeasy (SPEAKEASY_CONTRABAND + bespoke exp_tommy_twohats)
	_launch_duel_for_shot(app, 4, 0)
	await _snap("07_duel_speakeasy_tommy.png", 12)

	# Step 9: Act VI Final Encounter (SIDE_ACT_VI_SCRIBES_DOOR + bespoke exp_unnamed_scribe)
	app.call("launch_side_contract", "SIDE_ACT_VI_SCRIBES_DOOR")
	await _snap("08_duel_act6_unnamed_scribe.png", 12)

	# Step 10: Contextual Tavern Event Modal
	app.call("_switch_to", app.ScreenState.WORLD_3D)
	app.call("open_tavern_event_for_era", "rim", "EVT_REP_CURIA_SUBPOENA")
	await _snap("09_contextual_tavern_event_modal.png", 8)
	if is_instance_valid(app.get("tavern_event_modal")):
		app.get("tavern_event_modal").queue_free()

	# Step 11: ChronicleCodexPanel Search & Relationship Standing
	app.set("almanac_tab_idx", 5)
	if app.get("almanac_modal") != null:
		app.get("almanac_modal").visible = true
		app.call("_rebuild_almanac_ui")
		await process_frame
		var codex_list = app.get("almanac_list_box")
		if is_instance_valid(codex_list):
			for ch in codex_list.get_children():
				if ch is ChronicleCodexPanelScript:
					(ch as ChronicleCodexPanelScript).set_active_tab(2)
					(ch as ChronicleCodexPanelScript).set_search_query("Barnabáš")
	await _snap("10_codex_search_and_relationships.png", 8)

	app.queue_free()
	await process_frame
	await process_frame

	# Step 12-14: Multiplayer Seat Nameplates at 1366x768, 1920x1080 (Raid), 3440x1440 (King)
	await _capture_mp_scene(
		Vector2i(1366, 768),
		MpConfig.GAME_MODE_FFA,
		["Tavern Host", "Prague Alchemist Master #01", "Pražský Alchymista Mistr 02", "Alexandrian Scribe Baron #3"],
		"11_mp_1366x768_long_names.png"
	)
	await _capture_mp_scene(
		Vector2i(1920, 1080),
		MpConfig.GAME_MODE_RAID,
		["Prague Tactician", "Venetian Guildmaster", "Port Royal Quartermaster", "Curia Raid Boss"],
		"12_mp_1920x1080_coop_raid.png"
	)
	await _capture_mp_scene(
		Vector2i(3440, 1440),
		MpConfig.GAME_MODE_KING,
		["Ultrawide Host", "Crowned Sovereign #1", "Kutná Hora Knight #2", "Manhattan Highroller #3"],
		"13_mp_3440x1440_king_ultrawide.png"
	)

	print("PLAYTEST_ROUTE_GPU_COMPLETE (%d screenshots saved)" % _steps_done.size())
	if _steps_done.size() == 13:
		quit(0)
	else:
		quit(1)
