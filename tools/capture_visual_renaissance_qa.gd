extends SceneTree
## Dual-Resolution OpenGL 3.3 Visual Renaissance (v0.5.1) GPU Capture & Perf Sampler.
## Captures 1366x768 & 1920x1080 live OpenGL 3.3 screenshots of:
##   1. Global Papyrus Chronicle Atlas
##   2. All 5 rebuilt Regional Maps (Egypt, Rome, Medieval, Pirate, Prohibition)
##   3. Guided Tutorial Academy & Interactive Lesson 1
##   4. Options Book with selectable 10-Language Dropdown open

const MainScene := preload("res://scenes/main.tscn")
const OUT_DIR := "res://docs/art_review/assets/v051_final"
const METRICS_PATH := "res://reports/finalization/gpu_dual_res_v051_metrics.json"

var _res_w: int = 1366
var _res_h: int = 768


func _init() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--w="):
			_res_w = int(a.substr(4))
		elif a.begins_with("--h="):
			_res_h = int(a.substr(4))
	create_timer(90.0).timeout.connect(func() -> void:
		push_error("V051_CAPTURE_FAILSAFE_90S")
		quit(124)
	)
	call_deferred("_run")


func _wait_frames(n: int) -> void:
	for _i in range(n):
		await process_frame


func _capture(rel_name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	if img != null:
		var abs_dir := ProjectSettings.globalize_path(OUT_DIR)
		DirAccess.make_dir_recursive_absolute(abs_dir)
		var out_p := abs_dir.path_join(rel_name)
		img.save_jpg(out_p, 0.90)
		print("SAVED_JPG: %s (%dx%d)" % [out_p, img.get_width(), img.get_height()])


func _sample(label: String) -> Dictionary:
	var d := {
		"scene": label,
		"res": "%dx%d" % [_res_w, _res_h],
		"fps": Performance.get_monitor(Performance.TIME_FPS),
		"draw_calls": int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		"vram_mb": snappedf(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / (1024.0 * 1024.0), 0.1),
	}
	print("METRICS[%s @ %dx%d]: dc=%d fps=%.1f vram=%.1fMB" % [label, _res_w, _res_h, d["draw_calls"], d["fps"], d["vram_mb"]])
	return d


func _run() -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(_res_w, _res_h))
	await _wait_frames(4)

	var tag := "%dx%d" % [_res_w, _res_h]
	var app := MainScene.instantiate()
	root.add_child(app)
	await _wait_frames(8)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(_res_w, _res_h))
	await _wait_frames(6)

	var samples: Array[Dictionary] = []

	# Configure English UI + realistic progression state matching before-screenshot context (Era 1 done, Era 2 6/10)
	app.game_options["language"] = "en"
	app.call("_refresh_options_ui", true)
	var rp: Dictionary = app.get("run_profile")
	rp["unlocked_eras"] = ["antika", "rim"]
	rp["era_cleared"] = {"antika": true, "rim": false, "stredovek": false, "objavy": false, "prohibicia": false}
	rp["era_encounter_idx"] = {"antika": 9, "rim": 6, "stredovek": 0, "objavy": 0, "prohibicia": 0}
	rp["completed_encounters"] = {
		"antika": [0, 1, 2, 3, 4, 5, 6, 7, 8, 9],
		"rim": [0, 1, 2, 3, 4, 5],
		"stredovek": [],
		"objavy": [],
		"prohibicia": [],
	}
	app.set("first_battle_tutorial_done", true)

	# 1. Global Papyrus Chronicle Atlas
	app.call("_switch_to", app.ScreenState.WORLD_3D)
	await _wait_frames(18)
	samples.append(_sample("global_atlas"))
	await _capture("%s_01_global_atlas.jpg" % tag)

	# 2-6. All 5 Regional Maps (unlock all visually so roads, completed & frontier pins render clearly)
	rp["unlocked_eras"] = ["antika", "rim", "stredovek", "objavy", "prohibicia"]
	rp["era_encounter_idx"] = {"antika": 5, "rim": 6, "stredovek": 5, "objavy": 4, "prohibicia": 4}
	rp["completed_encounters"] = {
		"antika": [0, 1, 2, 3, 4],
		"rim": [0, 1, 2, 3, 4, 5],
		"stredovek": [0, 1, 2, 3, 4],
		"objavy": [0, 1, 2, 3],
		"prohibicia": [0, 1, 2, 3],
	}
	var map_names := {
		"antika": "02_region_antika",
		"rim": "03_region_rim",
		"stredovek": "04_region_stredovek",
		"objavy": "05_region_objavy",
		"prohibicia": "06_region_prohibicia",
	}
	for era_id in ["antika", "rim", "stredovek", "objavy", "prohibicia"]:
		app.call("_open_region_map", era_id)
		await _wait_frames(20)
		var rm: Node = app.pirate_ocean_map_3d if era_id == "objavy" else app.regional_map_25d
		if is_instance_valid(rm) and rm.has_method("set_camera_zoom"):
			rm.call("set_camera_zoom", 0.92, true)
			rm.call("set_camera_pan", Vector2.ZERO, true)
			await _wait_frames(6)
		samples.append(_sample("region_" + era_id))
		await _capture("%s_%s.jpg" % [tag, map_names[era_id]])

	# 7a. Options & Language Dropdown
	app.call("_switch_to", app.ScreenState.MAIN_MENU)
	await _wait_frames(8)
	app.call("_open_options_modal")
	await _wait_frames(18)
	var opts_3d: Node = app.get("options_3d")
	if is_instance_valid(opts_3d):
		var lang_dd := opts_3d.call("get_station_button", "language") as OptionButton
		if lang_dd != null:
			lang_dd.show_popup()
			await _wait_frames(4)
	samples.append(_sample("options_language"))
	await _capture("%s_08_options_language.jpg" % tag)
	if is_instance_valid(opts_3d):
		var lang_dd2 := opts_3d.call("get_station_button", "language") as OptionButton
		if lang_dd2 != null and lang_dd2.get_popup():
			lang_dd2.get_popup().hide()
		opts_3d.call("close_3d")
	await _wait_frames(8)

	# 7b. Tutorial Academy Modal
	app.call("_open_tutorial_academy", true)
	await _wait_frames(18)
	samples.append(_sample("tutorial_academy"))
	await _capture("%s_07a_tutorial_academy.jpg" % tag)
	var ac_modal: Node = app.get("_tutorial_academy_modal")
	if is_instance_valid(ac_modal):
		ac_modal.call("close_modal")
		await _wait_frames(10)

	# 7c. Guided Interactive Tutorial Lesson 1
	var bt := app.call("_ensure_battle_3d") as Node
	bt.call("start_3d_battle", app.ERAS_DATA[0], app.PLAYER_DECKS[app.selected_deck_idx], true, {"tutorial_lesson_id": "TUT_1_FIRST_HAND"})
	app.call("_switch_to", app.ScreenState.MATCH_3D)
	await _wait_frames(30)
	var cont_btn := bt.get("tutorial_continue_btn") as Button
	if is_instance_valid(cont_btn) and cont_btn.visible:
		cont_btn.pressed.emit()
	await _wait_frames(25)
	samples.append(_sample("tutorial_guided"))
	await _capture("%s_07b_tutorial_guided.jpg" % tag)

	var abs_m := ProjectSettings.globalize_path(METRICS_PATH)
	DirAccess.make_dir_recursive_absolute(abs_m.get_base_dir())
	var f := FileAccess.open(abs_m, FileAccess.WRITE)
	if f:
		var existing: Array = []
		if FileAccess.file_exists(METRICS_PATH):
			var raw_m := FileAccess.get_file_as_string(METRICS_PATH).strip_edges()
			if raw_m != "":
				var prev = JSON.parse_string(raw_m)
				if prev is Array:
					existing = prev
		var out_rows: Array = existing.filter(func(x): return x is Dictionary and str(x.get("res", "")) != tag)
		for s in samples:
			out_rows.append(s)
		f.store_string(JSON.stringify(out_rows, "\t"))
		f.close()

	app.queue_free()
	quit(0)
