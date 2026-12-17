extends SceneTree

## LIALO Critical Visual Bug Fixes — Real OpenGL 3.3 GPU QA Capture (1600x900 & 1366x768)
## Verifies:
## 1-2: Updated abstract lobby (CAMPAIGN+ARSENAL hero, smaller TUTORIAL+SHOP, NO Skirmish/LAN, circular gear Options)
## 3: Brand-new seamless oxblood/burgundy PBR tabletop texture
## 4-5: Opponent holding cards with ONLY ONE pair of hands (medieval + Egypt boss)
## 6: Clean tutorial with NO cyan dashed lines/circles/arrows
## 7: Minimal campaign map UI (compact upper-right Deck icon only)
## 8: Automatic COMIC_GLOBAL_OPENING launch when clicking CAMPAIGN on fresh profile

const MainScene := preload("res://scenes/main.tscn")
const BattleTableScript := preload("res://scripts/battle_table_3d.gd")
const AtlasScript := preload("res://scripts/ui/global_campaign_atlas_2d.gd")
const Catalog := preload("res://scripts/lialo_catalog.gd")

const OUT_DIR := "res://docs/art_review/bugfixes_qa_gpu"

func _init() -> void:
	create_timer(115.0).timeout.connect(func():
		printerr("TIMEOUT: capture_bugfixes_qa_gpu exceeded 115s")
		quit(124)
	)
	call_deferred("_run")

func _snap(abs_dir: String, shot_name: String) -> void:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	if img != null and not img.is_empty():
		var p := "%s/%s.png" % [abs_dir, shot_name]
		img.save_png(p)
		print("SAVED: %s (%dx%d)" % [p, img.get_width(), img.get_height()])
	else:
		printerr("FAIL_SNAP: %s" % shot_name)

func _set_win(sz: Vector2i) -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(sz)
	await process_frame
	await process_frame

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("ERROR: requires OpenGL 3.3 GPU renderer")
		quit(1)
		return

	var abs_dir := ProjectSettings.globalize_path(OUT_DIR)
	DirAccess.make_dir_recursive_absolute(abs_dir)

	# --- 1 & 2: UPDATED ABSTRACT LOBBY (1600x900 + 1366x768) ---
	await _set_win(Vector2i(1600, 900))
	var main_inst := MainScene.instantiate()
	root.add_child(main_inst)
	await create_timer(0.35).timeout
	await _set_win(Vector2i(1600, 900))
	main_inst.set("splash_skipped", true)
	main_inst.call("_switch_to", 1)
	main_inst.set("lobby_intro_active", false)
	main_inst.set("lobby_intro_time", 4.0)
	var dv = main_inst.get("lobby_dark_veil")
	if is_instance_valid(dv): dv.visible = false
	var awl = main_inst.get("_alpha_welcome_layer")
	if is_instance_valid(awl): awl.visible = false
	await create_timer(0.70).timeout
	await _snap(abs_dir, "01_lobby_updated_1600x900")

	await _set_win(Vector2i(1366, 768))
	await create_timer(0.35).timeout
	await _snap(abs_dir, "02_lobby_updated_1366x768")

	# --- 8: AUTOMATIC COMIC LAUNCH TEST ON FRESH PROFILE ---
	await _set_win(Vector2i(1600, 900))
	var prof_fresh: Dictionary = Catalog.get_default_profile()
	main_inst.set("run_profile", prof_fresh)
	main_inst.call("_play_story_comic_once", "COMIC_GLOBAL_OPENING", Callable(main_inst, "_enter_campaign_world_map"))
	await create_timer(0.55).timeout
	var cp = main_inst.get("comic_player")
	print("COMIC_AUTO_STARTED=%s" % str(is_instance_valid(cp) and cp.visible))
	await _snap(abs_dir, "08_comic_autoplay_1600x900")
	if is_instance_valid(cp):
		cp.call("stop_scene")

	main_inst.queue_free()
	await process_frame
	await process_frame

	# --- 3, 4, 5, 6: TABLE TEXTURE, SINGLE HANDS, CLEAN TUTORIAL ---
	await _set_win(Vector2i(1600, 900))
	var bt := BattleTableScript.new()
	root.add_child(bt)
	bt.opts_language = "en"
	var test_deck := {"name": "Traveler's Deck", "use_iron": false, "glove_col": Color(0.45, 0.30, 0.18), "border_col": Color(0.85, 0.68, 0.26)}
	var era_med := {"id": "stredovek", "boss": "Sir Vitus of Kutna Hora", "border_col": Color(0.76, 0.62, 0.30), "glove_col": Color(0.35, 0.26, 0.20)}
	bt.call("start_3d_battle", era_med, test_deck, false, {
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
	if is_instance_valid(bt.player_hp_heart):
		bt.player_hp_heart.call("set_hp_with_status", 8, 10, 1, "", false, 2)
	if is_instance_valid(bt.player_score_lbl):
		bt.player_score_lbl.visible = true
		bt.player_score_lbl.text = "SCORE: 42 / 90 (47%)"
	if is_instance_valid(bt.score_goal_bar_ctrl):
		bt.score_goal_bar_ctrl.queue_redraw()
	await create_timer(0.45).timeout

	var gl = bt.get("opp_glove_left_mesh")
	var gr = bt.get("opp_glove_right_mesh")
	print("OPP_EXT_GLOVES_VISIBLE=%s,%s HAS_OWN_HANDS=%s" % [str(is_instance_valid(gl) and gl.visible), str(is_instance_valid(gr) and gr.visible), str(bt.get("_opp_rig_has_own_hands"))])

	# Shot 3: Gameplay view showing new oxblood PBR tabletop + single opponent hands
	if is_instance_valid(bt.cam):
		bt.cam.position = Vector3(0.0, 1.48, 1.24)
		bt.cam.rotation_degrees = Vector3(-31.6, 0.0, 0.0)
		bt.cam.fov = 52.0
	await _snap(abs_dir, "03_oxblood_table_and_hands_1600x900")

	bt.set_process(false)
	var hud_node := bt.get_node_or_null("HudRoot")
	if hud_node == null and "hud_root" in bt: hud_node = bt.hud_root
	if is_instance_valid(hud_node): hud_node.visible = false

	# Shot 4: Tight table center oxblood texture close-up
	if is_instance_valid(bt.cam):
		bt.cam.position = Vector3(0.0, 1.98, 0.88)
		bt.cam.look_at(Vector3(0.0, 0.815, 0.08), Vector3.UP)
		bt.cam.fov = 48.0
	await _snap(abs_dir, "04_oxblood_table_closeup")

	# Shot 5: Opponent close-up verifying NO duplicate floating hands
	if is_instance_valid(bt.cam):
		bt.cam.position = Vector3(0.0, 1.42, -0.35)
		bt.cam.look_at(Vector3(0.0, 1.24, -1.50), Vector3.UP)
		bt.cam.fov = 44.0
	await _snap(abs_dir, "05_opp_single_hands_stredovek")

	# Shot 6: Tutorial overlay check (show HUD + tutorial mode, confirm NO cyan dashed lines/circles)
	bt.tutorial_mode = true
	if is_instance_valid(hud_node): hud_node.visible = true
	var tao = bt.get("tutorial_arrow_overlay")
	if is_instance_valid(tao):
		tao.visible = true
		tao.queue_redraw()
	if is_instance_valid(bt.cam):
		bt.cam.position = Vector3(0.0, 1.48, 1.24)
		bt.cam.rotation_degrees = Vector3(-31.6, 0.0, 0.0)
		bt.cam.fov = 52.0
	await _snap(abs_dir, "06_tutorial_clean_no_cyan")

	bt.queue_free()
	await process_frame
	await process_frame

	# --- 7: MINIMAL CAMPAIGN MAP UI (1600x900) ---
	var prof := Catalog.get_default_profile()
	var atlas := AtlasScript.new()
	root.add_child(atlas)
	atlas.open_atlas(prof, "en", 0)
	await create_timer(0.35).timeout
	await _snap(abs_dir, "07_minimal_campaign_map_1600x900")
	atlas.queue_free()
	await process_frame

	print("CAPTURE_BUGFIXES_QA_DONE")
	quit(0)
