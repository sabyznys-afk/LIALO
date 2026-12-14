extends SceneTree
## OpenGL 3.3 GPU visual capture & performance telemetry script for Premium 3D Planet Globe.
## Captures 1920x1080 views (LOD 1 Global, LOD 2 Egypt borders, LOD 3 Alps relief patch, North Pole, Antarctica)
## plus 1366x768 responsive view, and records FPS/frame-time percentiles, draw calls, VRAM & cache stats.

const GlobalWorldGlobe3D := preload("res://scripts/ui/global_world_globe_3d.gd")

const OUT_DIR: String = "res://reports/premium_3d_planet"
const PERF_JSON_PATH: String = "res://reports/premium_3d_planet_perf.json"

var _globe: GlobalWorldGlobe3D = null


func _init() -> void:
	create_timer(90.0).timeout.connect(func() -> void:
		push_error("FAIL: capture_premium_planet_gpu timed out (90s)")
		quit(124)
	)
	call_deferred("_run")


func _ensure_dir(res_path: String) -> void:
	var abs_p := ProjectSettings.globalize_path(res_path)
	DirAccess.make_dir_recursive_absolute(abs_p)


func _pump_frames(n: int = 8, settle_tile_id: String = "") -> Dictionary:
	var frame_times_ms: Array[float] = []
	var elapsed: float = 0.0
	var min_frames: int = maxi(n, 6)
	var i: int = 0
	while i < min_frames or (settle_tile_id != "" and str(_globe.get_lod_telemetry().get("active_tile_id", "")) != settle_tile_id and elapsed < 4.5):
		var t0: int = Time.get_ticks_usec()
		await RenderingServer.frame_post_draw
		var t1: int = Time.get_ticks_usec()
		frame_times_ms.append(float(t1 - t0) / 1000.0)
		elapsed += float(t1 - t0) / 1000000.0
		i += 1
	frame_times_ms.sort()
	var sum_ms: float = 0.0
	for ft in frame_times_ms:
		sum_ms += ft
	var avg_ms: float = sum_ms / float(maxi(1, frame_times_ms.size()))
	var p95_idx: int = clampi(int(floor(float(frame_times_ms.size()) * 0.95)), 0, maxi(0, frame_times_ms.size() - 1))
	var p95_ms: float = frame_times_ms[p95_idx] if not frame_times_ms.is_empty() else 0.0
	var fps_est: float = (1000.0 / avg_ms) if avg_ms > 0.001 else 0.0
	return {
		"samples": frame_times_ms.size(),
		"avg_frame_ms": snapped(avg_ms, 0.01),
		"p95_frame_ms": snapped(p95_ms, 0.01),
		"fps_estimate": snapped(fps_est, 0.1),
		"draw_calls": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		"vram_bytes": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED),
	}


func _save_shot(filename: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	var abs_out := ProjectSettings.globalize_path(OUT_DIR.path_join(filename))
	var err := img.save_png(abs_out)
	if err != OK:
		push_error("Failed to save screenshot %s (err=%d)" % [abs_out, err])
	else:
		print("Saved screenshot: %s (%dx%d)" % [abs_out, img.get_width(), img.get_height()])


func _set_res(w: int, h: int) -> void:
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
	DisplayServer.window_set_size(Vector2i(w, h))
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	root.content_scale_size = Vector2i(1366, 768)


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("capture_premium_planet_gpu requires OpenGL GPU driver (not headless)")
		quit(2)
		return

	_ensure_dir(OUT_DIR)
	_globe = GlobalWorldGlobe3D.new()
	root.add_child(_globe)
	_set_res(1920, 1080)

	var prof := {
		"gold": 250,
		"visited_eras": ["antika", "rim"],
		"unlocked_eras": ["antika", "rim", "stredovek"],
		"era_cleared": {"antika": true},
		"encounter_wins": {},
	}
	_globe.prewarm_globe(prof, "en", 0)
	_globe.visible = true
	await RenderingServer.frame_post_draw

	var metrics := {
		"driver": RenderingServer.get_video_adapter_name(),
		"views": {},
	}

	# View 1: 1920x1080 LOD 1 Global Overview
	_globe.set_camera_orbit_immediate(22.0, 18.0, 11.4)
	metrics["views"]["01_lod1_global_overview"] = await _pump_frames(20)
	metrics["views"]["01_lod1_global_overview"]["telemetry"] = _globe.get_lod_telemetry()
	await _save_shot("01_lod1_global_overview.png")

	# View 2: 1920x1080 LOD 2 Egypt Selected + Crisp Borders + Nile Tile
	_globe.select_country_by_iso("EGY", 7.8)
	_globe.set_camera_orbit_immediate(26.8, 30.8, 7.8)
	metrics["views"]["02_lod2_egypt_regional"] = await _pump_frames(18, "egypt_nile")
	metrics["views"]["02_lod2_egypt_regional"]["telemetry"] = _globe.get_lod_telemetry()
	await _save_shot("02_lod2_egypt_regional.png")

	# View 3: 1920x1080 LOD 3 Alps / Central Europe Local Relief Patch
	_globe.select_country_by_iso("ITA", 6.22)
	_globe.set_camera_orbit_immediate(46.2, 11.8, 6.22)
	metrics["views"]["03_lod3_alps_local_relief"] = await _pump_frames(20, "bohemia_alps")
	metrics["views"]["03_lod3_alps_local_relief"]["telemetry"] = _globe.get_lod_telemetry()
	await _save_shot("03_lod3_alps_local_relief.png")

	# View 4: 1920x1080 North Pole & Solar Lighting
	_globe.set_camera_orbit_immediate(82.0, 15.0, 10.6)
	metrics["views"]["04_north_pole_space_sun"] = await _pump_frames(16)
	metrics["views"]["04_north_pole_space_sun"]["telemetry"] = _globe.get_lod_telemetry()
	await _save_shot("04_north_pole_space_sun.png")

	# View 5: 1920x1080 South Pole / Antarctica Polar Orbit
	_globe.set_camera_orbit_immediate(-82.0, 45.0, 10.6)
	metrics["views"]["05_polar_antarctica_view"] = await _pump_frames(16)
	metrics["views"]["05_polar_antarctica_view"]["telemetry"] = _globe.get_lod_telemetry()
	await _save_shot("05_polar_antarctica_view.png")

	# View 6: 1366x768 Europe LOD 2 (Bohemia/Czechia)
	_set_res(1366, 768)
	_globe.select_country_by_iso("CZE", 7.85)
	_globe.set_camera_orbit_immediate(49.8, 15.5, 7.85)
	metrics["views"]["06_1366x768_europe_lod2"] = await _pump_frames(18, "bohemia_alps")
	metrics["views"]["06_1366x768_europe_lod2"]["telemetry"] = _globe.get_lod_telemetry()
	await _save_shot("06_1366x768_europe_lod2.png")

	var abs_json := ProjectSettings.globalize_path(PERF_JSON_PATH)
	var jf := FileAccess.open(abs_json, FileAccess.WRITE)
	if jf != null:
		jf.store_string(JSON.stringify(metrics, "\t"))
		jf.close()
	print("Saved perf JSON: ", abs_json)
	quit(0)
