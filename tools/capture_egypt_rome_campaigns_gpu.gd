extends SceneTree
## OpenGL 3.3 GPU Capture & Performance Benchmark for Egypt & Rome 3D Campaigns + Intact 3D Globe.
## Run WITHOUT --headless using --rendering-driver opengl3:
##   Godot --rendering-driver opengl3 --path D:\downpour-godot-wt-globe --script res://tools/capture_egypt_rome_campaigns_gpu.gd -- --res=1920x1080

const GlobalWorldGlobe3D := preload("res://scripts/ui/global_world_globe_3d.gd")
const RegionalMap25D := preload("res://scripts/ui/regional_map_25d.gd")
const RegionalEnvDiorama25D := preload("res://scripts/ui/regional_env_diorama_25d.gd")
const WorldResourceManager := preload("res://scripts/world/world_resource_manager.gd")

const PERF_JSON_PATH := "res://reports/egypt_rome_campaigns_perf.json"

var _res_w: int = 1920
var _res_h: int = 1080
var _out_dir: String = ""


func _init() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--res="):
			var parts := arg.substr(6).split("x")
			if parts.size() == 2:
				_res_w = clampi(int(parts[0]), 640, 3840)
				_res_h = clampi(int(parts[1]), 480, 2160)
	create_timer(110.0).timeout.connect(func() -> void:
		print("FAIL: capture_egypt_rome_campaigns_gpu timed out (110s)")
		quit(124)
	)
	call_deferred("_run")


func _wait_frames(n: int = 6) -> void:
	for _i in range(n):
		await process_frame
	await RenderingServer.frame_post_draw


func _save_shot(filename: String) -> void:
	await _wait_frames(8)
	var img := root.get_viewport().get_texture().get_image()
	if img == null or img.is_empty():
		push_error("Empty viewport image for " + filename)
		return
	var full_path := _out_dir.path_join(filename)
	var err := img.save_png(full_path)
	print("CAPTURE [%dx%d] %s -> err=%d" % [_res_w, _res_h, full_path, err])


func _measure_60_frames(label: String) -> Dictionary:
	var frame_ms: Array[float] = []
	var prev_us := Time.get_ticks_usec()
	for _i in range(60):
		await process_frame
		var now_us := Time.get_ticks_usec()
		var dt_ms := float(now_us - prev_us) / 1000.0
		prev_us = now_us
		frame_ms.append(maxf(0.1, dt_ms))
	var sorted := frame_ms.duplicate()
	sorted.sort()
	var sum_ms := 0.0
	for v in frame_ms:
		sum_ms += v
	var avg_ms := sum_ms / float(frame_ms.size())
	var p99_ms := float(sorted[mini(sorted.size() - 1, int(floor(float(sorted.size()) * 0.98)))])
	return {
		"label": label,
		"avg_fps": snappedf(1000.0 / maxf(0.01, avg_ms), 0.1),
		"p01_fps": snappedf(1000.0 / maxf(0.01, p99_ms), 0.1),
		"avg_frame_ms": snappedf(avg_ms, 0.01),
		"p99_frame_ms": snappedf(p99_ms, 0.01),
		"draw_calls": int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		"vram_mb": snappedf(float(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)) / (1024.0 * 1024.0), 0.1),
	}


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("capture_egypt_rome_campaigns_gpu requires OpenGL GPU driver (not headless)")
		quit(2)
		return

	DisplayServer.window_set_size(Vector2i(_res_w, _res_h))
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	root.content_scale_size = Vector2i(1366, 768)

	_out_dir = ProjectSettings.globalize_path("res://reports/egypt_rome_campaigns/%dx%d" % [_res_w, _res_h])
	DirAccess.make_dir_recursive_absolute(_out_dir)

	var prof := {
		"gold": 640,
		"visited_eras": ["antika", "rim"],
		"unlocked_eras": ["antika", "rim", "stredovek"],
		"era_cleared": {"antika": true, "rim": true},
		"era_encounter_idx": {"antika": 4, "rim": 4},
		"revealed_routes": ["antika_to_rim"],
		"difficulty": "traveler",
	}

	# --- 1. EGYPT CAMPAIGN (92x58, 13 archetypes) ---
	var rmap := RegionalMap25D.new()
	rmap.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(rmap)
	await _wait_frames(4)
	rmap.open_region("antika", prof, "en")
	rmap.select_stage(0, false)
	var diorama := rmap.get_node_or_null("TopDownEnvDiorama25D") as RegionalEnvDiorama25D
	await _wait_frames(12)

	diorama.set_camera_zoom(0.40, true)
	diorama.set_camera_pan(Vector2(2.0, 2.0), true)
	rmap._layout_pins()
	await _save_shot("02_egypt_linear_route_hud.png")

	if is_instance_valid(rmap._hud):
		rmap._hud.visible = false
	if is_instance_valid(rmap._pins_layer):
		rmap._pins_layer.visible = false
	if is_instance_valid(rmap._trail_canvas):
		rmap._trail_canvas.visible = false
	diorama.set_camera_zoom(0.35, true)
	diorama.set_camera_pan(Vector2(0.0, 0.0), true)
	await _save_shot("01_egypt_overview.png")
	var perf_egypt := await _measure_60_frames("egypt_%dx%d" % [_res_w, _res_h])

	diorama.set_camera_zoom(1.18, true)
	diorama.set_camera_pan(Vector2(30.0, -7.5), true)
	await _save_shot("03_egypt_giza_closeup.png")
	var egypt_metrics: Dictionary = diorama.get_world_metrics()

	# --- 2. ROME CAMPAIGN (92x58, 13 archetypes) ---
	if is_instance_valid(rmap._hud):
		rmap._hud.visible = true
	if is_instance_valid(rmap._pins_layer):
		rmap._pins_layer.visible = true
	if is_instance_valid(rmap._trail_canvas):
		rmap._trail_canvas.visible = true
	rmap.open_region("rim", prof, "en")
	rmap.select_stage(0, false)
	await _wait_frames(12)

	diorama.set_camera_zoom(0.40, true)
	diorama.set_camera_pan(Vector2(2.0, 1.5), true)
	rmap._layout_pins()
	await _save_shot("05_rome_linear_route_hud.png")

	if is_instance_valid(rmap._hud):
		rmap._hud.visible = false
	if is_instance_valid(rmap._pins_layer):
		rmap._pins_layer.visible = false
	if is_instance_valid(rmap._trail_canvas):
		rmap._trail_canvas.visible = false
	diorama.set_camera_zoom(0.35, true)
	diorama.set_camera_pan(Vector2(0.0, 0.0), true)
	await _save_shot("04_rome_overview.png")
	var perf_rome := await _measure_60_frames("rome_%dx%d" % [_res_w, _res_h])

	# Colosseum, Forum & Seven Hills close-up
	diorama.set_camera_zoom(1.22, true)
	diorama.set_camera_pan(Vector2(28.0, 3.0), true)
	await _save_shot("06_rome_colosseum_forum_closeup.png")

	# Tiber, Aqueduct & Stone Bridge close-up
	diorama.set_camera_zoom(1.38, true)
	diorama.set_camera_pan(Vector2(2.5, 4.5), true)
	await _save_shot("07_rome_tiber_aqueduct_closeup.png")
	var rome_metrics: Dictionary = diorama.get_world_metrics()

	rmap.close_region()
	rmap.queue_free()
	await _wait_frames(4)

	# --- 3. INTACT 5x MASSIVE 3D GLOBE VERIFICATION SHOT ---
	var globe := GlobalWorldGlobe3D.new()
	globe.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(globe)
	globe.prewarm_globe(prof, "en", 0)
	globe.visible = true
	globe.select_country_by_iso("EGY", 36.8)
	globe.set_camera_orbit_immediate(29.5, 28.0, 37.5)
	await _wait_frames(18)
	await _save_shot("08_globe_3d_intact.png")
	var perf_globe := await _measure_60_frames("globe_%dx%d" % [_res_w, _res_h])

	globe.queue_free()
	await _wait_frames(2)

	var perf_abs := ProjectSettings.globalize_path(PERF_JSON_PATH)
	DirAccess.make_dir_recursive_absolute(perf_abs.get_base_dir())
	var doc := {}
	if FileAccess.file_exists(PERF_JSON_PATH):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PERF_JSON_PATH))
		if parsed is Dictionary:
			doc = parsed as Dictionary
	doc["%dx%d" % [_res_w, _res_h]] = {
		"egypt": perf_egypt,
		"rome": perf_rome,
		"globe": perf_globe,
		"egypt_metrics": egypt_metrics,
		"rome_metrics": rome_metrics,
		"wrm_telemetry": WorldResourceManager.shared().get_telemetry(),
	}
	var f := FileAccess.open(PERF_JSON_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(doc, "\t"))
		f.close()

	print("PERF [%dx%d] egypt=%.1f fps (dc=%d) rome=%.1f fps (dc=%d) globe=%.1f fps (dc=%d)" % [
		_res_w, _res_h,
		float(perf_egypt["avg_fps"]), int(perf_egypt["draw_calls"]),
		float(perf_rome["avg_fps"]), int(perf_rome["draw_calls"]),
		float(perf_globe["avg_fps"]), int(perf_globe["draw_calls"]),
	])
	quit(0)
