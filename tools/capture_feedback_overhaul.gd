extends SceneTree
## Captures OpenGL 3.3 GPU screenshots & FPS/frame-time metrics for Player Feedback Overhaul.
## Usage:
##   Godot --rendering-driver opengl3 --path D:\downpour-godot --script res://tools/capture_feedback_overhaul.gd -- --mode=before --res=1600x900
##   Godot --rendering-driver opengl3 --path D:\downpour-godot --script res://tools/capture_feedback_overhaul.gd -- --mode=after --res=1600x900
##   Godot --rendering-driver opengl3 --path D:\downpour-godot --script res://tools/capture_feedback_overhaul.gd -- --mode=after --res=1366x768

const GlobalWorldGlobe3D := preload("res://scripts/ui/global_world_globe_3d.gd")
const RegionalMap25D := preload("res://scripts/ui/regional_map_25d.gd")
const RegionalEnvDiorama25D := preload("res://scripts/ui/regional_env_diorama_25d.gd")

var _mode: String = "before"
var _res_w: int = 1600
var _res_h: int = 900
var _out_dir: String = ""
var _perf_path: String = ""


func _init() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--mode="):
			_mode = arg.substr(7).strip_edges().to_lower()
		elif arg.begins_with("--res="):
			var parts := arg.substr(6).split("x")
			if parts.size() == 2:
				_res_w = clampi(int(parts[0]), 640, 3840)
				_res_h = clampi(int(parts[1]), 480, 2160)
	create_timer(115.0).timeout.connect(func() -> void:
		printerr("TIMEOUT: capture_feedback_overhaul")
		quit(124)
	)
	call_deferred("_run")


func _wait_frames(n: int = 6) -> void:
	for _i in range(n):
		await process_frame
	await RenderingServer.frame_post_draw


func _save(name: String) -> void:
	await _wait_frames(6)
	var img := root.get_viewport().get_texture().get_image()
	if img == null or img.is_empty():
		push_error("Empty viewport image: " + name)
		return
	var path := _out_dir.path_join(name)
	var err := img.save_png(path)
	print("SAVED [%dx%d] %s (err=%d)" % [_res_w, _res_h, path, err])


func _bench(label: String, frames: int = 45) -> Dictionary:
	var samples: Array[float] = []
	var prev_us := Time.get_ticks_usec()
	for _i in range(frames):
		await process_frame
		var now_us := Time.get_ticks_usec()
		samples.append(maxf(0.1, float(now_us - prev_us) / 1000.0))
		prev_us = now_us
	samples.sort()
	var sum := 0.0
	for s in samples:
		sum += s
	var avg_ms := sum / float(samples.size())
	var p95_ms := float(samples[mini(samples.size() - 1, int(floor(float(samples.size()) * 0.95)))])
	return {
		"label": label,
		"resolution": "%dx%d" % [_res_w, _res_h],
		"frames": frames,
		"avg_fps": snappedf(1000.0 / maxf(0.01, avg_ms), 0.1),
		"p05_fps": snappedf(1000.0 / maxf(0.01, p95_ms), 0.1),
		"avg_frame_ms": snappedf(avg_ms, 0.01),
		"p95_frame_ms": snappedf(p95_ms, 0.01),
		"draw_calls": int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		"primitives": int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),
		"vram_mb": snappedf(float(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)) / (1024.0 * 1024.0), 0.1),
	}


func _focus_cam(rmap: Node, diorama: Node, pan: Vector2, zoom: float) -> void:
	diorama.call("set_camera_zoom", zoom, true)
	diorama.call("set_camera_pan", pan, true)
	rmap.call("_layout_pins")


func _set_overlays(rmap: Node, show_ui: bool) -> void:
	if rmap.get("_hud") != null and is_instance_valid(rmap.get("_hud")):
		rmap.get("_hud").visible = show_ui
	if rmap.get("_pins_layer") != null and is_instance_valid(rmap.get("_pins_layer")):
		rmap.get("_pins_layer").visible = show_ui
	if rmap.get("_trail_canvas") != null and is_instance_valid(rmap.get("_trail_canvas")):
		rmap.get("_trail_canvas").visible = show_ui


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("capture_feedback_overhaul requires OpenGL GPU driver")
		quit(2)
		return

	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(_res_w, _res_h))
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	root.content_scale_size = Vector2i(1366, 768)

	var base_dir := "res://docs/art_review/feedback_overhaul_gpu"
	_out_dir = ProjectSettings.globalize_path(base_dir.path_join(_mode))
	DirAccess.make_dir_recursive_absolute(_out_dir)
	var tag := "%dx%d" % [_res_w, _res_h]
	_perf_path = ProjectSettings.globalize_path(base_dir.path_join("perf_%s_%s.json" % [_mode, tag]))

	var prof := {
		"gold": 250,
		"visited_eras": ["pravek_ua", "antika", "rim"],
		"unlocked_eras": ["pravek_ua", "antika", "rim"],
		"era_cleared": {"pravek_ua": true, "antika": true, "rim": false},
		"era_encounter_idx": {"pravek_ua": 3, "antika": 2, "rim": 2},
		"revealed_routes": ["pravek_to_antika", "antika_to_rim"],
		"difficulty": "traveler",
	}

	var perf_rows: Array[Dictionary] = []

	# 1. Global Globe
	var globe := GlobalWorldGlobe3D.new()
	globe.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(globe)
	globe.call("open_atlas", prof, "en")
	await _wait_frames(8)
	if _res_w == 1600:
		await _save("00_globe_%s.png" % tag)
	globe.queue_free()
	await _wait_frames(2)

	# 2. Prehistoric Ukraine
	var rmap := RegionalMap25D.new()
	rmap.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(rmap)
	await _wait_frames(4)
	rmap.open_region("pravek_ua", prof, "en")
	rmap.select_stage(0, false)
	var diorama := rmap.get_node_or_null("TopDownEnvDiorama25D") as RegionalEnvDiorama25D
	await _wait_frames(10)

	_focus_cam(rmap, diorama, Vector2(0.0, 0.0), 0.72)
	perf_rows.append(await _bench("pravek_overview"))
	await _save("01_pravek_overview_hud_%s.png" % tag)

	if _res_w == 1600:
		_set_overlays(rmap, false)
		# Cracked Tusk Clearing (stage 1)
		_focus_cam(rmap, diorama, Vector2(-2.2, 0.0), 0.34)
		await _save("02_pravek_cracked_tusk_clearing_%s.png" % tag)
		# River bridge closeup (center river)
		_focus_cam(rmap, diorama, Vector2(0.0, 1.5), 0.30)
		await _save("03_pravek_bridge_closeup_%s.png" % tag)
		# Grass & trees closeup
		_focus_cam(rmap, diorama, Vector2(5.5, -2.5), 0.28)
		await _save("04_pravek_trees_grass_closeup_%s.png" % tag)
		_set_overlays(rmap, true)

	# 3. Ancient Egypt
	rmap.open_region("antika", prof, "en")
	rmap.select_stage(0, false)
	diorama = rmap.get_node_or_null("TopDownEnvDiorama25D") as RegionalEnvDiorama25D
	await _wait_frames(10)
	_focus_cam(rmap, diorama, Vector2(2.0, 2.0), 0.42)
	perf_rows.append(await _bench("egypt_overview"))
	await _save("05_egypt_overview_hud_%s.png" % tag)
	if _res_w == 1600:
		_set_overlays(rmap, false)
		_focus_cam(rmap, diorama, Vector2(4.0, -3.0), 0.26)
		await _save("06_egypt_foliage_buildings_closeup_%s.png" % tag)
		_set_overlays(rmap, true)

	# 4. Imperial Rome
	rmap.open_region("rim", prof, "en")
	rmap.select_stage(0, false)
	diorama = rmap.get_node_or_null("TopDownEnvDiorama25D") as RegionalEnvDiorama25D
	await _wait_frames(10)
	_focus_cam(rmap, diorama, Vector2(0.0, 0.0), 0.48)
	perf_rows.append(await _bench("rome_overview"))
	await _save("07_rome_overview_hud_%s.png" % tag)
	if _res_w == 1600:
		_set_overlays(rmap, false)
		# Northern mountains (brick texture check!)
		_focus_cam(rmap, diorama, Vector2(0.0, -14.5), 0.36)
		await _save("08_rome_north_mountains_%s.png" % tag)
		# Western Tyrrhenian Sea
		_focus_cam(rmap, diorama, Vector2(-18.0, 2.0), 0.38)
		await _save("09_rome_sea_coast_%s.png" % tag)
		# Urban Roma / trees / buildings closeup
		_focus_cam(rmap, diorama, Vector2(2.0, 1.5), 0.28)
		await _save("10_rome_city_trees_closeup_%s.png" % tag)
		_set_overlays(rmap, true)

	rmap.queue_free()
	await _wait_frames(2)

	var report := {
		"mode": _mode,
		"resolution": tag,
		"gpu": RenderingServer.get_video_adapter_name(),
		"renderer": RenderingServer.get_current_rendering_method(),
		"benchmarks": perf_rows,
	}
	var f := FileAccess.open(_perf_path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(report, "\t"))
		f.close()
	print("PERF SAVED: ", _perf_path)
	quit(0)
