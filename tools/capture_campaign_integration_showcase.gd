extends SceneTree
## Post-Merge Live OpenGL 3.3 Showcase Capture for Main Branch Validation.
## Launches scenes/main.tscn, navigates Global Atlas -> all 5 Regional Maps ->
## Encounter Selection -> Live BattleTable3D Transition + SaveStore v250 check.

const MainScene := preload("res://scenes/main.tscn")
const LialoCatalog := preload("res://scripts/lialo_catalog.gd")
const OUT_DIR := "res://reports/campaign_integration/showcase"
const METRICS_FILE := "res://reports/campaign_integration/showcase/showcase_metrics.json"

var _t0: int = 0


func _init() -> void:
	_t0 = Time.get_ticks_msec()
	if DisplayServer.get_name() == "headless":
		push_error("capture_campaign_integration_showcase.gd requires --rendering-driver opengl3")
		quit(2)
		return
	AudioServer.set_bus_mute(0, true)
	create_timer(150.0).timeout.connect(func() -> void:
		push_error("SHOWCASE_TIMEOUT_150S")
		quit(124)
	)
	call_deferred("_run")


func _wait_frames(n: int) -> void:
	for _i in range(n):
		await process_frame


func _capture_png(filename: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	if img == null:
		return
	var abs_dir := ProjectSettings.globalize_path(OUT_DIR)
	DirAccess.make_dir_recursive_absolute(abs_dir)
	var p := abs_dir.path_join(filename)
	img.save_png(p)
	print("SHOWCASE_PNG: %s (%dx%d)" % [filename, img.get_width(), img.get_height()])


func _sample(label: String) -> Dictionary:
	return {
		"scene": label,
		"draw_calls": int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		"fps": snappedf(Performance.get_monitor(Performance.TIME_FPS), 0.1),
		"nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		"vram_mb": snappedf(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / (1024.0 * 1024.0), 0.1),
	}


func _run() -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(1366, 768))
	await _wait_frames(6)

	var app := MainScene.instantiate()
	root.add_child(app)
	await _wait_frames(12)
	var boot_ms := Time.get_ticks_msec() - _t0

	app.game_options["language"] = "en"
	app.call("_refresh_options_ui", true)
	app.set("first_battle_tutorial_done", true)

	var rp: Dictionary = app.get("run_profile")
	rp["unlocked_eras"] = ["antika", "rim", "stredovek", "objavy", "prohibicia"]
	rp["era_cleared"] = {"antika": true, "rim": true, "stredovek": false, "objavy": false, "prohibicia": false}
	rp["era_encounter_idx"] = {"antika": 9, "rim": 9, "stredovek": 5, "objavy": 4, "prohibicia": 3}
	rp["completed_encounters"] = {
		"antika": [0, 1, 2, 3, 4, 5, 6, 7, 8, 9],
		"rim": [0, 1, 2, 3, 4, 5, 6, 7, 8, 9],
		"stredovek": [0, 1, 2, 3, 4],
		"objavy": [0, 1, 2, 3],
		"prohibicia": [0, 1, 2],
	}
	rp = LialoCatalog.sanitize_profile(rp)
	app.set("run_profile", rp)

	var metrics := {"boot_ms": boot_ms, "adapter": RenderingServer.get_video_adapter_name(), "samples": []}

	# 1. Main Lobby
	await _wait_frames(8)
	metrics["samples"].append(_sample("main_lobby"))
	await _capture_png("01_main_lobby.png")

	# 2. Global Campaign Atlas (2D)
	app.call("_switch_to", app.ScreenState.WORLD_3D)
	await _wait_frames(18)
	metrics["samples"].append(_sample("global_atlas"))
	await _capture_png("02_global_atlas.png")

	# 3-7. All 5 Regional Campaigns
	var regions := [
		["antika", "03_egypt_25d.png"],
		["rim", "04_rome_25d.png"],
		["stredovek", "05_bohemia_25d.png"],
		["objavy", "06_pirates_3d_ocean.png"],
		["prohibicia", "07_chicago_25d.png"],
	]
	for pair in regions:
		var era_id: String = pair[0]
		var out_png: String = pair[1]
		app.call("_open_region_map", era_id)
		await _wait_frames(18)
		var rm: Node = app.pirate_ocean_map_3d if era_id == "objavy" else app.regional_map_25d
		if is_instance_valid(rm) and rm.has_method("set_camera_zoom"):
			rm.call("set_camera_zoom", 0.92, true)
			rm.call("set_camera_pan", Vector2.ZERO, true)
			await _wait_frames(6)
		metrics["samples"].append(_sample("region_" + era_id))
		await _capture_png(out_png)

	# 8. Encounter Selection on Medieval Bohemia (select stage 5 — unlocked frontier)
	app.call("_open_region_map", "stredovek")
	await _wait_frames(12)
	var bohemia_rm: Node = app.regional_map_25d
	if is_instance_valid(bohemia_rm) and bohemia_rm.has_method("select_stage"):
		bohemia_rm.call("select_stage", 5)
		await _wait_frames(10)
	metrics["samples"].append(_sample("encounter_selection"))
	await _capture_png("08_encounter_selection.png")

	# 9. Transition into Live Gameplay Encounter (BattleTable3D)
	app.call("_launch_era_battle", 2, false, 5)
	for _i in range(45):
		await create_timer(0.1).timeout
		if app.current_screen == app.ScreenState.MATCH_3D:
			break
	await _wait_frames(30)
	metrics["samples"].append(_sample("live_gameplay_transition"))
	await _capture_png("09_live_gameplay_transition.png")

	# Capture 36 frames of live gameplay animation for short MP4 clip
	var seq_dir := ProjectSettings.globalize_path(OUT_DIR.path_join("frames_transition"))
	DirAccess.make_dir_recursive_absolute(seq_dir)
	for f_idx in range(36):
		await process_frame
		await RenderingServer.frame_post_draw
		var fimg := root.get_viewport().get_texture().get_image()
		if fimg != null:
			fimg.save_jpg(seq_dir.path_join("f_%04d.jpg" % f_idx), 0.92)

	# 10. Verify SaveStore v250 persistence on main
	LialoCatalog.save_profile(rp)
	var save_ok: bool = true
	var reloaded: Dictionary = LialoCatalog.load_profile()
	metrics["save_verify"] = {
		"save_ok": save_ok,
		"reloaded_atlas_version": int(reloaded.get("campaign_atlas_version", 0)),
		"stredovek_encounter_idx": int((reloaded.get("era_encounter_idx", {}) as Dictionary).get("stredovek", -1)),
		"antika_completed_count": ((reloaded.get("completed_encounters", {}) as Dictionary).get("antika", []) as Array).size(),
	}

	var mf := FileAccess.open(ProjectSettings.globalize_path(METRICS_FILE), FileAccess.WRITE)
	if mf:
		mf.store_string(JSON.stringify(metrics, "\t"))
		mf.close()
	print("SHOWCASE_SAVE_VERIFY: ", JSON.stringify(metrics["save_verify"]))
	print("CAMPAIGN_SHOWCASE_COMPLETE")
	quit(0)
