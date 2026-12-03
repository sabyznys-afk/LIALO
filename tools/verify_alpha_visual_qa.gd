extends SceneTree

const OUT_DIR := "res://screenshots/alpha_v02_qa"

var _catalog_script = load("res://scripts/lialo_catalog.gd")
var _battle_3d_script = load("res://scripts/battle_table_3d.gd")
var _deck_builder_script = load("res://scripts/ui/deck_builder_panel.gd")
var _regional_map_script = load("res://scripts/ui/regional_map_25d.gd")
var _rewards_script = load("res://scripts/campaign/campaign_rewards_modal.gd")
var _comic_script = load("res://scripts/ui/comic_cutscene_player.gd")
var _showcase_script = load("res://scripts/battle/power_card_vfx_showcase.gd")
var _main_ps = load("res://scenes/main.tscn")


func _init() -> void:
	create_timer(110.0).timeout.connect(func(): quit(124))
	call_deferred("_run_visuals")


func _snap(file_name: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	for _i in range(6):
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	if img != null:
		var abs_path := ProjectSettings.globalize_path(OUT_DIR + "/" + file_name)
		img.save_png(abs_path)
		print("SAVED: " + abs_path)


func _run_visuals() -> void:
	root.size = Vector2i(1440, 810)

	# 1. Lobby with Alpha watermark (skipping Fujira splash intro + dismissing welcome popup) & 2. World Map 3D
	var app = _main_ps.instantiate()
	root.add_child(app)
	await process_frame
	await process_frame
	var opts: Dictionary = app.get("game_options")
	opts["language"] = "cs"
	opts["alpha_welcome_seen_v02"] = true
	app.set("game_options", opts)
	if is_instance_valid(app.get("splash_intro_node")):
		var sp = app.get("splash_intro_node")
		sp.set("_warmup_frames", 0)
		sp.set("_time", 2.0)
		sp.call("_update_visuals")
		await create_timer(0.30).timeout
		await _snap("00_fujira_intro_minimal.png")
		sp.call("skip_intro")
	app.call("_switch_to", app.ScreenState.MAIN_MENU)
	app.call("_refresh_options_ui", true)
	await create_timer(0.45).timeout
	await _snap("01_lobby_alpha_watermark.png")

	app.call("_switch_to", app.ScreenState.WORLD_3D)
	await create_timer(0.55).timeout
	await _snap("02_world_map_3d.png")

	var prof: Dictionary = _catalog_script.get_default_profile()
	var db_prof := prof.duplicate(true)
	db_prof["custom_cards"] = ["SPEC_STORM", "SPEC_VAMPIRE", "SPEC_SHIELD"]
	db_prof["unlocked_power_cards"] = ["SPEC_STORM", "SPEC_VAMPIRE", "SPEC_SHIELD", "SPEC_MIDAS", "SPEC_ORACLE", "SPEC_JESTER"]

	# 6. Live 3D Battle with Hand-Inked 4-Layer 2.5D Opponent (Amenhotep) + Czech HUD
	var era0: Dictionary = app.get("ERAS_DATA")[0]
	var deck0: Dictionary = app.get("PLAYER_DECKS")[0]
	var loadout0: Dictionary = app.call("_build_roguelite_loadout_for_era", era0, false, 1)
	loadout0["profile"] = db_prof
	var bt = app.get("battle_3d")
	bt.call("apply_options", {"language": "cs", "high_fx": true, "shadow_quality": 2, "game_pace": "fast"})
	bt.call("start_3d_battle", era0, deck0, false, loadout0)
	app.call("_switch_to", app.ScreenState.MATCH_3D)
	await create_timer(0.95).timeout
	await _snap("06_live_battle_25d_opponent.png")

	# 11. Medieval Stredovek Battle (moonlight + warm Rembrandt candle shadows)
	var era2: Dictionary = app.get("ERAS_DATA")[2]
	var loadout2: Dictionary = app.call("_build_roguelite_loadout_for_era", era2, false, 1)
	loadout2["profile"] = db_prof
	bt.call("start_3d_battle", era2, deck0, false, loadout2)
	await create_timer(0.85).timeout
	await _snap("11_battle_medieval_moonlight.png")

	# 12. 3D Options Book (visual_mode removed, Shadows: Sharp, desk shadows)
	app.call("_switch_to", app.ScreenState.MAIN_MENU)
	app.call("_open_options_modal")
	await create_timer(0.55).timeout
	await _snap("12_options_3d_ultra_only.png")

	app.queue_free()
	await process_frame

	# 3 & 4. Remastered Rome & Medieval Regional Maps with new Woodcut Storm Clouds
	for pair in [["rim", "03_region_rim_remastered.png"], ["stredovek", "04_region_stredovek_remastered.png"]]:
		var rm: Control = _regional_map_script.new()
		root.add_child(rm)
		rm.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var ep := prof.duplicate(true)
		ep["era_stage"] = {pair[0]: 1}
		ep["city_stars"] = {"%s_0" % pair[0]: [true, true, false]}
		rm.call("open_region", pair[0], ep, "cs")
		await _snap(pair[1])
		rm.queue_free()
		await process_frame

	# 5. Full-rect Deck Builder Step 2 with muted heraldic class accents
	var db: Control = _deck_builder_script.new()
	root.add_child(db)
	db.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	db.call("setup_builder", db_prof, "cs")
	db.call("_go_to_step", 1)
	await _snap("05_deck_builder_fullrect.png")
	db.queue_free()
	await process_frame

	# 7. City Comic Alexandria (real layered woodcut graphic-novel art!)
	var cp: Control = _comic_script.new()
	root.add_child(cp)
	cp.call("play_scene", "COMIC_CITY_ALEXANDRIA", "cs", false, false, false)
	await create_timer(0.45).timeout
	await _snap("07_city_comic_alexandria.png")
	cp.queue_free()
	await process_frame

	# 8. Power Cards with De-Neoned Alchemical Foil Halos
	var env_root := Node3D.new()
	root.add_child(env_root)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.05, 0.04, 0.032)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.80, 0.74, 0.65)
	env.ambient_light_energy = 1.15
	we.environment = env
	env_root.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40.0, 26.0, 0.0)
	sun.light_energy = 1.6
	env_root.add_child(sun)
	var cam := Camera3D.new()
	cam.position = Vector3(0.0, 0.10, 0.95)
	cam.fov = 34.0
	env_root.add_child(cam)
	cam.look_at(Vector3(0.0, 0.02, 0.0), Vector3.UP)
	var bt_card = _battle_3d_script.new()
	var card_samples := ["SPEC_STORM", "SPEC_SHIELD", "SPEC_VAMPIRE", "SPEC_MIDAS"]
	for i in range(card_samples.size()):
		var pid: String = card_samples[i]
		var pdef: Dictionary = _catalog_script.get_power_card(pid)
		var card_d := {
			"deck_key": pid, "suit": "POWER", "rank": str(pdef.get("symbol", "★")),
			"pts": int(pdef.get("pts", 18)), "power_id": pid,
			"edition": str(pdef.get("edition", "MAGE")),
		}
		var cn: Node3D = bt_card.call("_build_3d_card_node", card_d, true, Color.GOLD, "")
		cn.position = Vector3((float(i) - 1.5) * 0.24, 0.0, 0.0)
		cn.rotation_degrees = Vector3(-4.0, (1.5 - float(i)) * 7.0, 0.0)
		env_root.add_child(cn)
	await _snap("08_power_cards_alchemical_halos.png")
	bt_card.free()
	env_root.queue_free()
	await process_frame

	# 9. SPEC_STORM Cutscene without neon cyan brick grid
	var sc_root := Node3D.new()
	root.add_child(sc_root)
	var sc_we := WorldEnvironment.new()
	var sc_env := Environment.new()
	sc_env.background_mode = Environment.BG_COLOR
	sc_env.background_color = Color(0.02, 0.02, 0.03)
	sc_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sc_env.ambient_light_color = Color(0.55, 0.52, 0.48)
	sc_env.ambient_light_energy = 0.85
	sc_we.environment = sc_env
	sc_root.add_child(sc_we)
	var sc_cam := Camera3D.new()
	sc_cam.position = Vector3(0.0, 1.38, 1.48)
	sc_cam.fov = 56.0
	sc_root.add_child(sc_cam)
	sc_cam.look_at(Vector3(0.0, 1.05, -0.5), Vector3.UP)
	var sc_wall_mat := ShaderMaterial.new()
	sc_wall_mat.shader = load("res://shaders/tavern_wall_shift.gdshader")
	sc_wall_mat.set_shader_parameter("shift_mode", 2)
	sc_wall_mat.set_shader_parameter("shift_amount", 0.92)
	sc_wall_mat.set_shader_parameter("dusk_amount", 0.72)
	sc_wall_mat.set_shader_parameter("use_stone_tex", false)
	var wall_m := MeshInstance3D.new()
	var wqm := BoxMesh.new()
	wqm.size = Vector3(5.2, 3.2, 0.2)
	wall_m.mesh = wqm
	wall_m.position = Vector3(0.0, 1.35, -1.65)
	wall_m.material_override = sc_wall_mat
	sc_root.add_child(wall_m)
	var sc_ov := Control.new()
	sc_ov.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sc_ov.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(sc_ov)
	var sh_node: Node3D = _showcase_script.new()
	sc_root.add_child(sh_node)
	sh_node.call("setup_fpv_preview", sc_cam, sc_ov, false, "SPEC_STORM")
	for _f in range(24):
		sc_wall_mat.set_shader_parameter("time_sec", float(_f) * 0.05)
		await process_frame
	await _snap("09_power_storm_cutscene_stone.png")
	sc_ov.queue_free()
	sc_root.queue_free()
	await process_frame

	# 10. Unified Rewards Modal (localized CERVEN_K, LialoIcons, zero raw emojis)
	var rew: CanvasLayer = _rewards_script.new()
	root.add_child(rew)
	rew.call("open_draft_rewards", prof, "antika", 1, "cs")
	await _snap("10_rewards_modal_unified.png")
	rew.queue_free()
	await process_frame

	quit(0)
