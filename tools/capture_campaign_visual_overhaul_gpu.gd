extends SceneTree
## Dual-Resolution OpenGL 3.3 Visual Acceptance & Performance Profiler for Campaign Visual Quality Overhaul.
## Captures BEFORE/AFTER comparison screenshots at BOTH 1920x1080 and 1366x768 under
## res://reports/campaign_visual_overhaul/after/<res>/ and writes reports/campaign_visual_overhaul_perf.json.

const OUT_DIR := "res://reports/campaign_visual_overhaul/after"
const PERF_JSON_PATH := "res://reports/campaign_visual_overhaul_perf.json"

const WorldResourceManager := preload("res://scripts/world/world_resource_manager.gd")
const SceneLoadingCoordinator := preload("res://scripts/core/scene_loading_coordinator.gd")
const GlobalWorldGlobe3D := preload("res://scripts/ui/global_world_globe_3d.gd")
const LialoCatalog := preload("res://scripts/lialo_catalog.gd")

var _root_scene: Node = null
var _failures: Array[String] = []
var _metrics: Dictionary = {}
var _vram_baseline_mb: float = 0.0


func _assert_true(cond: bool, msg: String) -> void:
	if not cond:
		_failures.append(msg)
		push_error("[FAIL] " + msg)
		print("[FAIL] " + msg)


func _init() -> void:
	create_timer(150.0).timeout.connect(func() -> void:
		push_error("[TIMEOUT] capture_campaign_visual_overhaul_gpu exceeded 150s")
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
	win.content_scale_size = Vector2i(1366, 768)
	await _wait_frames(4)
	await RenderingServer.frame_post_draw


func _wait_globe_settled(globe: Control) -> void:
	for _i in range(120):
		await process_frame
		var dy := absf(wrapf(float(globe.get("_cam_yaw_target")) - float(globe.get("_cam_yaw")), -PI, PI))
		var dp := absf(float(globe.get("_cam_pitch_target")) - float(globe.get("_cam_pitch")))
		var dd := absf(float(globe.get("_cam_dist_target")) - float(globe.get("_cam_dist")))
		if dy < 0.015 and dp < 0.015 and dd < 0.04:
			break
	await _wait_frames(4)


func _capture(res_tag: String, filename: String) -> void:
	await RenderingServer.frame_post_draw
	var win := get_root()
	if win.size.x < 64 or win.size.y < 64:
		await _wait_frames(4)
		await RenderingServer.frame_post_draw
	var tex := win.get_texture()
	if tex == null or tex.get_width() <= 0 or tex.get_height() <= 0:
		_assert_true(false, "Invalid viewport texture for %s/%s" % [res_tag, filename])
		return
	var img := tex.get_image()
	if img == null or img.is_empty():
		_assert_true(false, "Empty screenshot for %s/%s" % [res_tag, filename])
		return
	var dir_path := "%s/%s" % [OUT_DIR, res_tag]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir_path))
	var path := "%s/%s" % [dir_path, filename]
	var err := img.save_png(path)
	_assert_true(err == OK, "Failed saving %s (err=%d)" % [path, err])
	print("[SHOT] %s/%s (%dx%d)" % [res_tag, filename, img.get_width(), img.get_height()])


func _capture_dual(filename: String) -> void:
	await _set_res(1920, 1080)
	await _capture("1920x1080", filename)
	await _set_res(1366, 768)
	await _capture("1366x768", filename)


func _sample_perf(sub_vp: SubViewport, frames_to_sample: int = 75, warmup_frames: int = 10) -> Dictionary:
	await _wait_frames(warmup_frames)
	var times_ms: Array[float] = []
	times_ms.resize(frames_to_sample)
	var prev_us := Time.get_ticks_usec()
	for i in range(frames_to_sample):
		await process_frame
		var now_us := Time.get_ticks_usec()
		times_ms[i] = float(now_us - prev_us) / 1000.0
		prev_us = now_us

	var sorted := times_ms.duplicate()
	sorted.sort()
	var sum_ms := 0.0
	for v in times_ms:
		sum_ms += v
	var avg_ms := sum_ms / maxf(1.0, float(times_ms.size()))
	var low_cnt := maxi(1, int(ceil(float(sorted.size()) * 0.01)))
	var low_sum := 0.0
	for j in range(sorted.size() - low_cnt, sorted.size()):
		low_sum += sorted[j]
	var low1_ms := low_sum / float(low_cnt)
	var p95_idx := clampi(int(ceil(float(sorted.size()) * 0.95)) - 1, 0, sorted.size() - 1)
	var p99_idx := clampi(int(ceil(float(sorted.size()) * 0.99)) - 1, 0, sorted.size() - 1)

	var total_dc := int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	var scene_dc := total_dc
	if is_instance_valid(sub_vp):
		var vis_dc := int(sub_vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))
		var sh_dc := int(sub_vp.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))
		scene_dc = vis_dc + sh_dc
	var vram_mb := float(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)) / (1024.0 * 1024.0)
	var static_mb := float(OS.get_static_memory_usage()) / (1024.0 * 1024.0)

	return {
		"avg_fps": roundf((1000.0 / maxf(0.01, avg_ms)) * 10.0) / 10.0,
		"low_1pct_fps": roundf((1000.0 / maxf(0.01, low1_ms)) * 10.0) / 10.0,
		"avg_frame_ms": roundf(avg_ms * 100.0) / 100.0,
		"p95_frame_ms": roundf(sorted[p95_idx] * 100.0) / 100.0,
		"p99_frame_ms": roundf(sorted[p99_idx] * 100.0) / 100.0,
		"max_frame_ms": roundf(sorted[sorted.size() - 1] * 100.0) / 100.0,
		"scene_3d_draw_calls": scene_dc,
		"total_draw_calls": total_dc,
		"vram_mb": roundf(vram_mb * 10.0) / 10.0,
		"vram_delta_mb": roundf((vram_mb - _vram_baseline_mb) * 10.0) / 10.0,
		"static_mb": roundf(static_mb * 10.0) / 10.0,
	}


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Must run with --rendering-driver opengl3, not --headless")
		quit(2)
		return

	print("=== LIALO Campaign Visual Quality Overhaul GPU Verification ===")
	var main_ps := load("res://scenes/main.tscn") as PackedScene
	_assert_true(main_ps != null, "scenes/main.tscn failed to load")
	_root_scene = main_ps.instantiate()
	get_root().add_child(_root_scene)
	await _wait_frames(8)

	_metrics["gpu_adapter"] = RenderingServer.get_video_adapter_name()
	_metrics["gpu_vendor"] = RenderingServer.get_video_adapter_vendor()
	_root_scene.set("first_battle_tutorial_done", true)
	var g_opts: Dictionary = _root_scene.get("game_options") as Dictionary
	g_opts["language"] = "en"
	g_opts["alpha_welcome_seen_v02"] = true
	_root_scene.call("_switch_to", 1)
	_root_scene.call("_dismiss_alpha_welcome_modal")
	await _wait_frames(6)
	_vram_baseline_mb = float(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)) / (1024.0 * 1024.0)
	_metrics["vram_baseline_mb"] = roundf(_vram_baseline_mb * 10.0) / 10.0

	var mgr := WorldResourceManager.shared()
	mgr.preload_tier1_globe()

	# Setup rich progression profile showing unlocked & locked routes cleanly
	var prof: Dictionary = _root_scene.get("run_profile") as Dictionary
	prof["gold"] = 1280
	prof["era_cleared"] = {"antika": true, "rim": true, "stredovek": true, "objavy": true, "prohibicia": false}
	prof["era_encounter_idx"] = {"antika": 9, "rim": 9, "stredovek": 9, "objavy": 9, "prohibicia": 4}
	prof["completed_encounters"] = {
		"antika": [0, 1, 2, 3, 4, 5, 6, 7, 8, 9],
		"rim": [0, 1, 2, 3, 4, 5, 6, 7, 8, 9],
		"stredovek": [0, 1, 2, 3, 4, 5, 6, 7, 8, 9],
		"objavy": [0, 1, 2, 3, 4, 5, 6, 7, 8, 9],
		"prohibicia": [0, 1, 2, 3],
	}
	prof["revealed_routes"] = ["antika_to_rim", "rim_to_stredovek", "stredovek_to_objavy", "objavy_to_prohibicia"]
	prof["visited_eras"] = ["antika", "rim", "stredovek", "objavy", "prohibicia"]
	LialoCatalog.save_profile(prof)
	_root_scene.set("run_profile", prof)

	var lc: SceneLoadingCoordinator = _root_scene.call("_ensure_loading_coordinator")
	var t_g0 := Time.get_ticks_usec()
	_root_scene.call("_switch_to", 2)
	await _wait_frames(12)
	_metrics["globe_open_ms"] = roundf((float(Time.get_ticks_usec() - t_g0) / 1000.0) * 10.0) / 10.0

	var cws: Node = _root_scene.call("_ensure_campaign_world_system")
	var globe: Control = cws.get("globe") as Control
	var globe_vp: SubViewport = globe.get("_viewport") as SubViewport
	var space_env: Node = globe.call("get_space_environment")
	_assert_true(space_env != null, "Missing GlobeSpaceEnvironment")

	# 1. Massive Planet Overview (CAM_DIST_DEFAULT, Mediterranean/Europe + deep space)
	globe.call("select_era", "rim")
	await _wait_globe_settled(globe)
	await _set_res(1920, 1080)
	_metrics["globe_massive_1080p"] = await _sample_perf(globe_vp, 75, 10)
	await _capture("1920x1080", "01_globe_massive_overview.png")
	await _set_res(1366, 768)
	await _capture("1366x768", "01_globe_massive_overview.png")

	# 2. Medium Zoom Mediterranean / Alps / Aegean Mountains & Coastlines
	globe.set("_cam_dist_target", 7.35)
	globe.set("_cam_yaw_target", deg_to_rad(18.0))
	globe.set("_cam_pitch_target", deg_to_rad(38.0))
	await _wait_globe_settled(globe)
	await _capture_dual("02_globe_zoom_mediterranean.png")

	# 3. Extreme Zoom Coastline Test (CAM_DIST_MIN = 6.55) verifying razor-sharp SDF coastline boundaries
	globe.set("_cam_dist_target", GlobalWorldGlobe3D.CAM_DIST_MIN)
	globe.set("_cam_yaw_target", deg_to_rad(14.5))
	globe.set("_cam_pitch_target", deg_to_rad(41.2))
	await _wait_globe_settled(globe)
	await _set_res(1920, 1080)
	_metrics["globe_extreme_zoom_1080p"] = await _sample_perf(globe_vp, 60, 8)
	await _capture("1920x1080", "03_globe_zoom_extreme_coastline.png")
	await _set_res(1366, 768)
	await _capture("1366x768", "03_globe_zoom_extreme_coastline.png")

	# 4. 5 Orbit Scroll Steps Europe -> Asia calibration test
	globe.set("_cam_dist_target", GlobalWorldGlobe3D.CAM_DIST_DEFAULT)
	globe.set("_cam_yaw", deg_to_rad(14.0))
	globe.set("_cam_yaw_target", deg_to_rad(14.0))
	globe.set("_cam_pitch_target", deg_to_rad(36.0))
	await _wait_frames(3)
	for _s in range(5):
		globe.call("orbit_scroll_step", 1.0)
	await _wait_globe_settled(globe)
	await _capture_dual("04_globe_orbit_5scroll_asia.png")

	# 5. Deep Space + Aurora + Meteor Shower showcase
	globe.set("_cam_dist_target", 10.8)
	globe.set("_cam_yaw_target", deg_to_rad(35.0))
	globe.set("_cam_pitch_target", deg_to_rad(56.0))
	await _wait_globe_settled(globe)
	if space_env != null and space_env.has_method("trigger_meteor_shower_now"):
		space_env.call("trigger_meteor_shower_now")
	await _wait_frames(18)
	await _capture_dual("05_globe_space_meteor_aurora.png")

	# 6. Egypt & Rome Regional Overhaul (Overview + Close-up) & Remaining Regions
	var reg_specs := [
		{"era": "antika", "shot": "06_region_egypt_overview.png", "closeup": "07_region_egypt_closeup.png", "c_pan": Vector2(1.4, -1.8), "c_zoom": 1.62},
		{"era": "rim", "shot": "08_region_rome_overview.png", "closeup": "09_region_rome_closeup.png", "c_pan": Vector2(-0.8, 0.2), "c_zoom": 1.60},
		{"era": "stredovek", "shot": "10_region_bohemia.png"},
		{"era": "objavy", "shot": "11_region_caribbean.png"},
		{"era": "prohibicia", "shot": "12_region_chicago.png"},
	]
	for spec in reg_specs:
		var eid: String = String(spec["era"])
		var sw := mgr.switch_active_region_async(eid, "overhaul_" + eid)
		var bid := String(sw.get("batch_id", ""))
		var bguard := 0
		while int(mgr.get_batch_status(bid).get("pending", 0)) > 0 and bguard < 240:
			await process_frame
			bguard += 1
		var t_open0 := Time.get_ticks_usec()
		_root_scene.call("_open_region_map", eid)
		var open_ms := float(Time.get_ticks_usec() - t_open0) / 1000.0
		_metrics["%s_open_ms" % eid] = roundf(open_ms * 10.0) / 10.0
		await _set_res(1920, 1080)
		await _wait_frames(8)

		var active_vp: SubViewport = null
		var diorama: Control = null
		if eid == "objavy":
			var pm: Control = _root_scene.get("_pirate_ocean_map_3d_inst") as Control
			if is_instance_valid(pm):
				active_vp = pm.get("_viewport") as SubViewport
		else:
			var rm: Control = _root_scene.get("_regional_map_25d_inst") as Control
			if is_instance_valid(rm):
				diorama = rm.get("_env_diorama") as Control
				if is_instance_valid(diorama):
					active_vp = diorama.get("_viewport") as SubViewport

		_metrics["%s_1080p" % eid] = await _sample_perf(active_vp, 75, 10)
		await _capture("1920x1080", String(spec["shot"]))
		await _set_res(1366, 768)
		await _capture("1366x768", String(spec["shot"]))

		if spec.has("closeup") and is_instance_valid(diorama):
			diorama.set("_cam_pan", spec["c_pan"])
			diorama.set("_cam_pan_target", spec["c_pan"])
			diorama.set("_cam_zoom", float(spec["c_zoom"]))
			diorama.set("_cam_zoom_target", float(spec["c_zoom"]))
			diorama.call("_apply_camera_transform")
			await _wait_frames(6)
			await _capture_dual(String(spec["closeup"]))

	# Check live loading responsiveness during async batch
	mgr.inject_debug_pending_path("res://assets/maps/terrain_antika.png", 1800)
	lc.start_load_job({
		"title": "PREPARING CAMPAIGN WORLD",
		"phase_loading": "Verifying non-blocking stream...",
		"paths": ["res://assets/maps/terrain_antika.png"],
		"critical_paths": ["res://assets/maps/terrain_antika.png"],
	})
	await _wait_frames(4)
	var load_ms: Array[float] = []
	var prev_u := Time.get_ticks_usec()
	for _i in range(30):
		await process_frame
		var nu := Time.get_ticks_usec()
		load_ms.append(float(nu - prev_u) / 1000.0)
		prev_u = nu
	var ls := 0.0
	for v in load_ms:
		ls += v
	_metrics["loading_live_avg_fps"] = roundf((1000.0 / maxf(0.01, ls / float(load_ms.size()))) * 10.0) / 10.0
	lc.cancel_active_job()
	mgr.clear_debug_hooks()

	_metrics["world_resource_telemetry"] = mgr.get_telemetry()
	_metrics["failures"] = _failures
	var pf := FileAccess.open(PERF_JSON_PATH, FileAccess.WRITE)
	if pf != null:
		pf.store_string(JSON.stringify(_metrics, "\t"))
		pf.close()

	print("[OVERHAUL_PERF_JSON] ", JSON.stringify(_metrics))
	if _failures.is_empty():
		print("=== CAMPAIGN VISUAL OVERHAUL GPU CAPTURE: PASS ===")
		quit(0)
	else:
		print("=== CAMPAIGN VISUAL OVERHAUL GPU CAPTURE: FAIL (%d) ===" % _failures.size())
		quit(1)
