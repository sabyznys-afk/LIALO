extends SceneTree

## LIALO Final Visual Polish — OpenGL 3.3 GPU Screenshot Capture
## Uses env var LIALO_POLISH_TAG (default "before") to write screenshots under
## res://docs/art_review/final_polish_gpu/<tag>/

const MainScene := preload("res://scenes/main.tscn")
const BattleTableScript := preload("res://scripts/battle_table_3d.gd")

func _init() -> void:
	create_timer(110.0).timeout.connect(func():
		printerr("TIMEOUT: capture_final_polish_gpu exceeded 110s")
		quit(124)
	)
	call_deferred("_run")

func _snap(out_dir: String, shot_name: String) -> void:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	if img != null and not img.is_empty():
		var p := "%s/%s.png" % [out_dir, shot_name]
		img.save_png(p)
		print("SAVED: %s (%dx%d)" % [p, img.get_width(), img.get_height()])
	else:
		printerr("FAIL_SNAP: %s" % shot_name)

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("ERROR: capture_final_polish_gpu requires OpenGL 3.3 GPU renderer")
		quit(1)
		return

	var tag := OS.get_environment("LIALO_POLISH_TAG").strip_edges()
	if tag.is_empty():
		tag = "before"
	var out_dir := ProjectSettings.globalize_path("res://docs/art_review/final_polish_gpu/" + tag)
	DirAccess.make_dir_recursive_absolute(out_dir)

	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(1366, 768))
	await create_timer(0.25).timeout

	# --- 1 & 2: MAIN LOBBY (real main.tscn) ---
	var main_inst := MainScene.instantiate()
	root.add_child(main_inst)
	await create_timer(0.35).timeout
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(1366, 768))
	main_inst.set("splash_skipped", true)
	main_inst.call("_switch_to", 1) # ScreenState.MAIN_MENU
	main_inst.set("lobby_intro_active", false)
	main_inst.set("lobby_intro_time", 4.0)
	var dv = main_inst.get("lobby_dark_veil")
	if is_instance_valid(dv):
		dv.visible = false
	for modal_prop in ["first_launch_overlay", "first_launch_modal", "quick_setup_overlay", "quick_start_modal"]:
		var mp = main_inst.get(modal_prop)
		if is_instance_valid(mp):
			mp.visible = false
	var awl = main_inst.get("_alpha_welcome_layer")
	if is_instance_valid(awl):
		awl.visible = false
	for ch in main_inst.find_children("*", "Control", true, false):
		if ch.name.to_lower().find("first") >= 0 or ch.name.to_lower().find("quicksetup") >= 0 or ch.name.to_lower().find("quick_setup") >= 0:
			ch.visible = false
	await create_timer(0.65).timeout
	await _snap(out_dir, "01_lobby_main")

	# Shot 2: Lobby close-up crop / full with Options highlighted (same view after animation tick)
	var opt_btn = main_inst.get("lobby_options_btn")
	if is_instance_valid(opt_btn):
		opt_btn.grab_focus()
	await create_timer(0.35).timeout
	await _snap(out_dir, "02_lobby_options_view")

	main_inst.queue_free()
	await process_frame
	await process_frame

	# --- 3..7: TAVERN, TABLE, LIGHTING, PROPS, HUD, SCORE ---
	var bt := BattleTableScript.new()
	root.add_child(bt)
	bt.opts_language = "en"
	var era_d := {
		"id": "stredovek",
		"boss": "Sir Vitus of Kutna Hora",
		"border_col": Color(0.76, 0.62, 0.30),
		"glove_col": Color(0.35, 0.26, 0.20),
	}
	var test_deck := {
		"name": "Traveler's Deck",
		"use_iron": false,
		"glove_col": Color(0.45, 0.30, 0.18),
		"border_col": Color(0.85, 0.68, 0.26),
	}
	bt.call("start_3d_battle", era_d, test_deck, false, {
		"player_gold": 120,
		"wager_type": "GOLD",
		"campaign_difficulty": "traveler",
		"active_relics": ["REL_ROYAL"],
		"active_table_relics": ["TRELIC_EMBER"],
		"stage_data": {"stage_idx": 0, "stage_name": "Kutna Hora"},
	})
	bt.intro_animating = false
	bt.busy_animating = false
	bt.hud_score_revealed = true
	bt.player_score = 42
	bt.display_player_score = 42.0
	bt.target_score = 90
	bt.player_shields = 1
	bt.player_knight_shield_charge = 2
	bt.player_hp = 8
	bt.player_max_hp = 10
	bt.ai_hp = 6
	bt.ai_max_hp = 10
	bt.ai_shields = 1
	if is_instance_valid(bt.player_hp_heart):
		bt.player_hp_heart.call("set_hp_with_status", 8, 10, 1, "", false, 2)
	if is_instance_valid(bt.rival_hp_heart):
		bt.rival_hp_heart.call("set_hp_with_status", 6, 10, 1, "", false, 0)
	if is_instance_valid(bt.player_score_lbl):
		bt.player_score_lbl.visible = true
		bt.player_score_lbl.text = "SCORE: 42 / 90 (47%)"
	if is_instance_valid(bt.score_goal_bar_ctrl):
		bt.score_goal_bar_ctrl.queue_redraw()
	if is_instance_valid(bt.player_hand_anchor):
		bt.player_hand_anchor.position = bt.HAND_POS_UP
	await create_timer(0.40).timeout

	# Shot 6: Battle HUD (normal gameplay camera, hearts + shields + score)
	bt.cam_view_mode = bt.CameraViewMode.CARDS
	if is_instance_valid(bt.cam):
		bt.cam.position = Vector3(0.0, 1.48, 1.24)
		bt.cam.rotation_degrees = Vector3(-31.6, 0.0, 0.0)
		bt.cam.fov = 52.0
	await create_timer(0.25).timeout
	await _snap(out_dir, "06_battle_hud_hearts_shields")

	# Shot 7: Score update pulse test
	bt.player_score = 68
	bt.display_player_score = 68.0
	bt.player_hp = 7
	if is_instance_valid(bt.player_hp_heart):
		bt.player_hp_heart.call("set_hp_with_status", 7, 10, 2, "", true, 1)
	if is_instance_valid(bt.player_score_lbl):
		bt.player_score_lbl.text = "SCORE: 68 / 90 (76%)"
	if is_instance_valid(bt.score_goal_bar_ctrl):
		bt.score_goal_bar_ctrl.queue_redraw()
	await create_timer(0.20).timeout
	await _snap(out_dir, "07_score_hud_updated")

	# Hide HUD cleanly to inspect 3D tavern, props, lighting & table
	bt.set_process(false)
	var hud_node := bt.get_node_or_null("HudRoot")
	if hud_node == null and "hud_root" in bt:
		hud_node = bt.hud_root
	if is_instance_valid(hud_node):
		hud_node.visible = false

	# Shot 3: Tavern Overview (wide pulled-back view)
	if is_instance_valid(bt.cam):
		bt.cam.position = Vector3(0.0, 2.35, 3.65)
		bt.cam.look_at(Vector3(0.0, 1.45, -2.5), Vector3.UP)
		bt.cam.fov = 62.0
	await create_timer(0.18).timeout
	await _snap(out_dir, "03_tavern_overview")

	# Shot 4: Tavern lighting, bar counter, shelf & glossy multi-part bottles close-up
	if is_instance_valid(bt.cam):
		bt.cam.position = Vector3(2.35, 1.92, -1.70)
		bt.cam.look_at(Vector3(5.05, 1.78, -2.25), Vector3.UP)
		bt.cam.fov = 52.0
	await create_timer(0.18).timeout
	await _snap(out_dir, "04_tavern_lighting_props")

	# Shot 5: Tavern central card table hero angle
	if is_instance_valid(bt.cam):
		bt.cam.position = Vector3(-1.60, 1.54, 1.60)
		bt.cam.look_at(Vector3(0.0, 0.78, -0.05), Vector3.UP)
		bt.cam.fov = 50.0
	await create_timer(0.18).timeout
	await _snap(out_dir, "05_tavern_table")

	bt.queue_free()
	await process_frame
	print("CAPTURE_FINAL_POLISH_DONE tag=%s" % tag)
	quit(0)
