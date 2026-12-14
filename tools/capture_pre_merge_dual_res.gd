extends SceneTree

## Dual-Resolution OpenGL 3.3 Pre-Merge GPU Capture & Metrics (1366x768 & 1920x1080)
## Captures all 5 historical regional maps, Shader-On vs Shader-Free comic A/B,
## and post-load Battle Table + GameplayVisualGrammar HUD.

const MainScene := preload("res://scenes/main.tscn")
const ComicPlayerScript := preload("res://scripts/ui/comic_cutscene_player.gd")

const OUT_DIR := "res://docs/art_review/assets/pre_merge"
const METRICS_PATH := "res://reports/pre_merge/gpu_dual_res_metrics.json"

var _res_w: int = 1366
var _res_h: int = 768
var _include_extras: bool = true

func _init() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--w="):
			_res_w = int(a.substr(4))
		elif a.begins_with("--h="):
			_res_h = int(a.substr(4))
		elif a == "--maps-only":
			_include_extras = false
	create_timer(75.0).timeout.connect(func():
		push_error("DUAL_RES_GPU_FAILSAFE (75s)")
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
		img.save_png(out_p)
		print("SAVED_PNG: %s (%dx%d)" % [out_p, img.get_width(), img.get_height()])

func _sample(label: String, extra: Dictionary = {}) -> Dictionary:
	var d := {
		"scene": label,
		"res": "%dx%d" % [_res_w, _res_h],
		"fps": Performance.get_monitor(Performance.TIME_FPS),
		"draw_calls": int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		"primitives": int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),
		"nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		"vram_mb": snappedf(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / (1024.0 * 1024.0), 0.1),
	}
	for k in extra.keys():
		d[k] = extra[k]
	print("METRICS[%s @ %dx%d]: dc=%d nodes=%d vram=%.1fMB" % [label, _res_w, _res_h, d["draw_calls"], d["nodes"], d["vram_mb"]])
	return d

func _run() -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(_res_w, _res_h))
	await _wait_frames(4)

	var tag := "%dx%d" % [_res_w, _res_h]
	var t0 := Time.get_ticks_msec()
	var app := MainScene.instantiate()
	root.add_child(app)
	await _wait_frames(8)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(_res_w, _res_h))
	await _wait_frames(4)
	var boot_ms := Time.get_ticks_msec() - t0
	var samples: Array[Dictionary] = []

	var rp_init: Variant = app.get("run_profile")
	if rp_init is Dictionary:
		(rp_init as Dictionary)["era_cleared"] = {"antika": true, "rim": true, "stredovek": false, "objavy": false, "prohibicia": false}
		(rp_init as Dictionary)["era_encounter_idx"] = {"antika": 9, "rim": 9, "stredovek": 5, "objavy": 3, "prohibicia": 2}
		(rp_init as Dictionary)["completed_encounters"] = {"antika": [0,1,2,3,4,5,6,7,8,9], "rim": [0,1,2,3,4,5,6,7,8,9], "stredovek": [0,1,2,3,4], "objavy": [0,1,2], "prohibicia": [0,1]}
	app.call("_switch_to", app.ScreenState.WORLD_3D)
	await _wait_frames(10)
	samples.append(_sample("global_atlas", {"boot_ms": boot_ms}))

	for era_id in ["stredovek", "antika", "rim", "objavy", "prohibicia"]:
		var tr0 := Time.get_ticks_msec()
		app.call("_open_region_map", era_id)
		await _wait_frames(18)
		samples.append(_sample("region_" + era_id, {"load_ms": Time.get_ticks_msec() - tr0}))
		await _capture("%s_region_%s.png" % [tag, era_id])

	if _include_extras:
		# Launch live Era I encounter bypassing intro comic + wait past Ouroboros loader
		app.set("first_battle_tutorial_done", true)
		var rp: Variant = app.get("run_profile")
		if rp is Dictionary:
			(rp as Dictionary)["seen_comics"] = ["COMIC_ERA1_INTRO", "COMIC_ERA2_INTRO", "COMIC_ERA3_INTRO", "COMIC_ERA4_INTRO", "COMIC_ERA5_INTRO"]
		app.call("_launch_era_encounter", 0, 0)
		await create_timer(3.2).timeout
		for _w in range(95):
			await process_frame
			var bt_chk := app.get("_battle_3d_inst") as Node
			if is_instance_valid(bt_chk) and bt_chk.has_method("_setup_minimal_overlay_hud") and bt_chk.get("hud_root") != null and (bt_chk.get("hud_root") as Control).visible and not bool(app.get("_loading_music_muted")):
				break
		await _wait_frames(18)
		var bt := app.get("_battle_3d_inst") as Node
		if is_instance_valid(bt):
			var vg := bt.get("_visual_grammar") as Control
			if is_instance_valid(vg):
				vg.call("show_action_cue", "PLAY", 1, 24, "HEARTS", Color(0.95, 0.79, 0.34), 4.0)
				vg.call("show_combo_chain", 3, 2.5, Color(1.0, 0.89, 0.46))
				vg.call("show_power_crest", "MAGE", Color(0.45, 0.88, 1.0))
		await _wait_frames(8)
		samples.append(_sample("battle_live_ux"))
		await _capture("%s_battle_live_ux.png" % tag)

		# Free Main app cleanly so Comic captures sit unobstructed
		app.queue_free()
		await _wait_frames(5)

		for comic_id in ["COMIC_ERA5_INTRO", "COMIC_ERA2_WIN"]:
			# A: Shader-based baseline
			var c_on := ComicPlayerScript.new()
			c_on.call("set_shader_free_mode", false)
			root.add_child(c_on)
			c_on.call("play_scene", comic_id, "en", false, false, false)
			await create_timer(0.55).timeout
			await _wait_frames(6)
			samples.append(_sample("comic_shader_on_" + comic_id, {"shaders": c_on.call("get_active_shader_count")}))
			await _capture("%s_%s_shader_on.png" % [tag, comic_id])
			c_on.queue_free()
			await _wait_frames(4)

			# B: Shader-free presentation candidate
			var c_off := ComicPlayerScript.new()
			c_off.call("set_shader_free_mode", true)
			root.add_child(c_off)
			c_off.call("play_scene", comic_id, "en", false, false, false)
			await create_timer(0.55).timeout
			await _wait_frames(6)
			samples.append(_sample("comic_shader_free_" + comic_id, {"shaders": c_off.call("get_active_shader_count")}))
			await _capture("%s_%s_shader_free.png" % [tag, comic_id])
			c_off.queue_free()
			await _wait_frames(4)

	# Append or initialize gpu_dual_res_metrics.json cleanly
	var mpath := ProjectSettings.globalize_path(METRICS_PATH)
	DirAccess.make_dir_recursive_absolute(mpath.get_base_dir())
	var existing := {}
	if FileAccess.file_exists(mpath):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(mpath))
		if parsed is Dictionary:
			existing = parsed
	existing["adapter"] = RenderingServer.get_video_adapter_name()
	existing["driver"] = RenderingServer.get_current_rendering_driver_name()
	existing[tag] = {"boot_ms": boot_ms, "samples": samples}
	var f := FileAccess.open(mpath, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(existing, "\t"))
		f.close()
	print("DUAL_RES_CAPTURE_DONE_%s" % tag)
	quit(0)
