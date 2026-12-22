extends SceneTree
## Live OpenGL 3.3 1920x1080 Visual Screenshot Capture for LIALO Phase 5 Report.
## Captures: final intro comic panels (P2, P3, P4, P5, P8), Enter Duel SUIT_HERALDRY loading screen,
## 3 unique era battle arenas (Prehistoric Ukraine, Ancient Egypt, Imperial Rome), and Options 4-tier UI.

const MainScene := preload("res://scenes/main.tscn")
const Catalog := preload("res://scripts/lialo_catalog.gd")
const ComicPlayerScript := preload("res://scripts/ui/comic_cutscene_player.gd")
const SnakeLoadingScript := preload("res://scripts/ui/snake_loading_screen.gd")

const OUT_DIR := "res://docs/reports/phase5_screenshots"
const RES := Vector2i(1920, 1080)


func _init() -> void:
	create_timer(150.0).timeout.connect(func() -> void:
		push_error("TIMEOUT: capture_phase5_visuals.gd exceeded 150s")
		quit(124)
	)
	call_deferred("_run")


func _save_shot(fname: String) -> void:
	for _i in range(4):
		await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	var abs_p := ProjectSettings.globalize_path(OUT_DIR + "/" + fname)
	DirAccess.make_dir_recursive_absolute(abs_p.get_base_dir())
	var err := img.save_png(abs_p)
	print("SHOT %s err=%d size=%dx%d" % [fname, err, img.get_width(), img.get_height()])


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("capture_phase5_visuals.gd must run with OpenGL 3.3 window")
		quit(2)
		return

	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(RES)
	root.size = RES
	root.content_scale_size = RES
	for _i in range(4):
		await RenderingServer.frame_post_draw

	var app := MainScene.instantiate()
	root.add_child(app)
	await process_frame
	await process_frame
	var opts: Dictionary = app.get("game_options")
	opts["alpha_welcome_seen_v02"] = true
	opts["language"] = "en"
	opts["graphics_preset"] = "high"
	app.set("game_options", opts)
	if app.has_method("_apply_graphics_quality_all"):
		app.call("_apply_graphics_quality_all")
	if is_instance_valid(app.get("splash_intro_node")):
		app.get("splash_intro_node").call("skip_intro")
	app.set("splash_skipped", true)
	app.call("_switch_to", app.ScreenState.MAIN_MENU)
	app.call("_refresh_options_ui", true)
	await _save_shot("lobby_1080p.png")

	# 1. Options menu displaying 4-tier Graphics preset
	app.call("_open_options_modal")
	for _w in range(6):
		await RenderingServer.frame_post_draw
	await _save_shot("options_graphics_4tier.png")
	var opts_3d = app.get("options_3d")
	if is_instance_valid(opts_3d):
		opts_3d.call("close_3d")
	await process_frame

	# 2. Opening Comic panels (mount inside CanvasLayer above Lobby so rendered output matches real gameplay!)
	var comic_layer := CanvasLayer.new()
	comic_layer.layer = 96
	root.add_child(comic_layer)
	var comic := ComicPlayerScript.new() as Control
	comic_layer.add_child(comic)
	comic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	comic.call("play_scene", "COMIC_GLOBAL_OPENING", "en", false, false, false)
	for entry in [
		{"idx": 1, "file": "comic_p2_horologist.png"},
		{"idx": 2, "file": "comic_p3_observatory.png"},
		{"idx": 3, "file": "comic_p4_console_ink_fx.png"},
		{"idx": 4, "file": "comic_p5_sky_ink_fx.png"},
		{"idx": 7, "file": "comic_p8_continue_slate.png"},
	]:
		var tgt_idx := int(entry["idx"])
		while int(comic.get("_panel_idx")) < tgt_idx:
			comic.call("_reveal_next_panel")
		for _w in range(10):
			await RenderingServer.frame_post_draw
		await _save_shot(str(entry["file"]))
	comic.call("stop_scene")
	comic_layer.queue_free()
	await process_frame

	# 3. Enter Duel SUIT_HERALDRY Loading Screen (25% & 72% honest stages)
	var loader := SnakeLoadingScript.new()
	root.add_child(loader)
	loader.call("begin_loading", "Mammoth-Bone Camp  •  Steppe Scout", "Preparing battle arena...", false, "FUJIRA STUDIOS  •  LIALO")
	loader.call("update_progress", 0.25, "Preparing battle arena...", "Loading environment & lighting")
	for _w in range(18):
		await RenderingServer.frame_post_draw
	await _save_shot("loading_enter_duel_25.png")
	loader.call("update_progress", 0.72, "Binding opponent & cards...", "Entering duel")
	for _w in range(18):
		await RenderingServer.frame_post_draw
	await _save_shot("loading_enter_duel_72.png")
	loader.call("cancel_loading")
	loader.queue_free()
	await process_frame

	# 4. Three Unique Era Battle Environments (Prehistoric Ukraine, Ancient Egypt, Imperial Rome)
	var prof: Dictionary = Catalog.get_default_profile()
	prof["tutorial_done"] = true
	app.set("run_profile", prof)
	app.set("first_battle_tutorial_done", true)
	var bt = app.call("_ensure_battle_3d")
	var eras_data: Array = app.get("ERAS_DATA")
	var decks: Array = app.get("PLAYER_DECKS")
	var era_map := {}
	for e in eras_data:
		era_map[str((e as Dictionary).get("id", ""))] = e

	app.call("_switch_to", app.ScreenState.MATCH_3D)
	for b_case in [
		{"era": "pravek_ua", "file": "battle_arena_pravek_ua.png"},
		{"era": "antika", "file": "battle_arena_antika.png"},
		{"era": "rim", "file": "battle_arena_rim.png"},
	]:
		var e_id := str(b_case["era"])
		var era_d: Dictionary = era_map.get(e_id, eras_data[0])
		var loadout: Dictionary = app.call("_build_roguelite_loadout_for_era", era_d, false, 1)
		loadout["profile"] = prof.duplicate(true)
		bt.call("apply_options", opts)
		bt.call("start_3d_battle", era_d, decks[0], false, loadout)
		for _w in range(16):
			await RenderingServer.frame_post_draw
		await _save_shot(str(b_case["file"]))

	app.queue_free()
	await process_frame
	print("CAPTURE_PHASE5_VISUALS_DONE")
	quit(0)
