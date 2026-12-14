extends SceneTree
## OpenGL 3.3 Multi-Distance Capture & Performance Audit for Stage 1 Egypt Prototype.
## Run WITHOUT --headless using `--rendering-driver opengl3`.

const PREVIEW_SCENE_PATH := "res://scenes/experimental/egypt_stage1_preview.tscn"
const OUT_DIR := "res://reports/world_renaissance_stage1_egypt"
const PERF_JSON_PATH := "res://reports/world_renaissance_stage1_egypt_perf.json"

var _failures: Array[String] = []
var _metrics: Dictionary = {}


func _assert_true(cond: bool, msg: String) -> void:
	if not cond:
		_failures.append(msg)
		push_error("[FAIL] " + msg)
		print("[FAIL] " + msg)


func _init() -> void:
	create_timer(120.0).timeout.connect(func() -> void:
		push_error("[TIMEOUT] capture_egypt_stage1_preview_gpu timed out (120s)")
		quit(124)
	)
	call_deferred("_run")


func _wait_frames(n: int) -> void:
	for _i in range(n):
		await process_frame


func _set_res(w: int, h: int) -> void:
	var win := get_root()
	if win.mode != Window.MODE_WINDOWED:
		win.mode = Window.MODE_WINDOWED
	win.size = Vector2i(w, h)
	await _wait_frames(4)
	await RenderingServer.frame_post_draw


func _capture(res_tag: String, filename: String) -> void:
	await RenderingServer.frame_post_draw
	var win := get_root()
	var tex := win.get_texture()
	_assert_true(tex != null and tex.get_width() > 0, "Invalid viewport texture for %s/%s" % [res_tag, filename])
	if tex == null:
		return
	var img := tex.get_image()
	_assert_true(img != null and not img.is_empty(), "Empty image for %s/%s" % [res_tag, filename])
	if img == null or img.is_empty():
		return
	var d := "%s/%s" % [OUT_DIR, res_tag]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(d))
	var path := "%s/%s" % [d, filename]
	var err := img.save_png(path)
	_assert_true(err == OK, "Save PNG failed: %s" % path)
	print("[STAGE1_SHOT] %s/%s (%dx%d)" % [res_tag, filename, img.get_width(), img.get_height()])


func _sample_perf(frames_count: int = 60, warmup: int = 10) -> Dictionary:
	await _wait_frames(warmup)
	var times: Array[float] = []
	times.resize(frames_count)
	var prev_u := Time.get_ticks_usec()
	for i in range(frames_count):
		await process_frame
		var nu := Time.get_ticks_usec()
		times[i] = float(nu - prev_u) / 1000.0
		prev_u = nu
	var sorted := times.duplicate()
	sorted.sort()
	var sum := 0.0
	for v in times:
		sum += v
	var avg := sum / maxf(1.0, float(times.size()))
	var low_cnt := maxi(1, int(ceil(float(sorted.size()) * 0.01)))
	var low_sum := 0.0
	for j in range(sorted.size() - low_cnt, sorted.size()):
		low_sum += sorted[j]
	var low1 := low_sum / float(low_cnt)
	var p95_idx := clampi(int(ceil(float(sorted.size()) * 0.95)) - 1, 0, sorted.size() - 1)
	var p99_idx := clampi(int(ceil(float(sorted.size()) * 0.99)) - 1, 0, sorted.size() - 1)

	var vp := get_root()
	var vis_dc := int(vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))
	var sh_dc := int(vp.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))
	var tot_dc := int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	var vram_mb := float(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)) / (1024.0 * 1024.0)
	var static_mb := float(OS.get_static_memory_usage()) / (1024.0 * 1024.0)

	return {
		"avg_fps": roundf((1000.0 / maxf(0.01, avg)) * 10.0) / 10.0,
		"low_1pct_fps": roundf((1000.0 / maxf(0.01, low1)) * 10.0) / 10.0,
		"avg_frame_ms": roundf(avg * 100.0) / 100.0,
		"p95_frame_ms": roundf(sorted[p95_idx] * 100.0) / 100.0,
		"p99_frame_ms": roundf(sorted[p99_idx] * 100.0) / 100.0,
		"max_frame_ms": roundf(sorted[sorted.size() - 1] * 100.0) / 100.0,
		"visible_draw_calls": vis_dc,
		"shadow_draw_calls": sh_dc,
		"total_draw_calls": tot_dc,
		"vram_mb": roundf(vram_mb * 10.0) / 10.0,
		"static_mb": roundf(static_mb * 10.0) / 10.0,
	}


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Run with --rendering-driver opengl3, not --headless")
		quit(2)
		return

	var vram0 := float(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)) / (1024.0 * 1024.0)
	var t0 := Time.get_ticks_usec()
	var ps := load(PREVIEW_SCENE_PATH) as PackedScene
	_assert_true(ps != null, "Failed loading " + PREVIEW_SCENE_PATH)
	var scene: Node3D = ps.instantiate() as Node3D
	get_root().add_child(scene)
	await _wait_frames(8)
	var scene_ready_ms := float(Time.get_ticks_usec() - t0) / 1000.0

	_metrics["gpu_adapter"] = RenderingServer.get_video_adapter_name()
	_metrics["gpu_vendor"] = RenderingServer.get_video_adapter_vendor()
	_metrics["vram_baseline_mb"] = roundf(vram0 * 10.0) / 10.0
	_metrics["scene_total_boot_ms"] = roundf(scene_ready_ms * 10.0) / 10.0
	_metrics["cold_load_ms"] = roundf(float(scene.get("_cold_load_ms")) * 10.0) / 10.0
	_metrics["prewarm_ms"] = roundf(float(scene.get("_prewarm_ms")) * 10.0) / 10.0

	var shots := [
		[0, "01_regional_overview.png", "overview_1080p", false],
		[1, "02_nile_valley_mid.png", "", false],
		[2, "03_giza_sphinx_hero.png", "hero_1080p", false],
		[3, "04_closeup_terrain_dunes.png", "closeup_terrain_1080p", false],
		[4, "05_closeup_nile_water_quay.png", "", false],
		[0, "06_overview_with_hud.png", "", true],
	]

	for s in shots:
		var p_idx: int = int(s[0])
		var fname: String = String(s[1])
		var metric_key: String = String(s[2])
		var hud_on: bool = bool(s[3])

		scene.call("apply_camera_preset", p_idx)
		scene.call("set_hud_visible", hud_on)
		await _set_res(1920, 1080)
		if metric_key != "":
			var m := await _sample_perf(60, 10)
			_metrics[metric_key] = m
			_assert_true(int(m.get("visible_draw_calls", 0)) >= 4, "Expected >= 4 visible draw calls in %s, got %d" % [metric_key, int(m.get("visible_draw_calls", 0))])
		else:
			await _wait_frames(6)
		await _capture("1920x1080", fname)

		await _set_res(1366, 768)
		await _wait_frames(4)
		await _capture("1366x768", fname)

	_metrics["failures"] = _failures
	var pf := FileAccess.open(PERF_JSON_PATH, FileAccess.WRITE)
	if pf != null:
		pf.store_string(JSON.stringify(_metrics, "\t"))
		pf.close()

	print("[STAGE1_PERF] ", JSON.stringify(_metrics))
	if _failures.is_empty():
		print("=== EGYPT STAGE 1 PROTOTYPE GPU VERIFY: PASS ===")
		quit(0)
	else:
		print("=== EGYPT STAGE 1 PROTOTYPE GPU VERIFY: FAIL (%d) ===" % _failures.size())
		quit(1)
