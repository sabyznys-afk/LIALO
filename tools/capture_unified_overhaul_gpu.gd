extends SceneTree
## Phase 7 & 9 — Live OpenGL 3.3 GPU Profiling & Dual-Resolution Visual Acceptance Suite.
## Run WITHOUT --headless using `--rendering-driver opengl3`.
## Captures 16 key scenes at BOTH 1920x1080 and 1366x768 and records real GPU/CPU telemetry
## into reports/unified_overhaul_perf_report.json.

const OUT_DIR := "res://reports/unified_overhaul_captures"
const PERF_JSON_PATH := "res://reports/unified_overhaul_perf_report.json"

const WorldResourceManager := preload("res://scripts/world/world_resource_manager.gd")
const SceneLoadingCoordinator := preload("res://scripts/core/scene_loading_coordinator.gd")
const SnakeLoadingScreen := preload("res://scripts/ui/snake_loading_screen.gd")
const GlobeTravelTransition := preload("res://scripts/world/globe_travel_transition.gd")
const CharacterRenaissanceRig := preload("res://scripts/battle/character_renaissance_rig.gd")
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
		push_error("[TIMEOUT] capture_unified_overhaul_gpu exceeded 150s")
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
		if dy < 0.015 and dp < 0.015:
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


func _sample_perf(sub_vp: SubViewport, frames_to_sample: int = 90, warmup_frames: int = 12) -> Dictionary:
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
	# 1% low FPS uses the average of the slowest 1% frames (or slowest frame if < 100)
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


func _capture_dual(filename: String) -> void:
	await _set_res(1920, 1080)
	await _capture("1920x1080", filename)
	await _set_res(1366, 768)
	await _capture("1366x768", filename)


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Must run with --rendering-driver opengl3, not --headless")
		quit(2)
		return

	print("=== LIALO Unified Overhaul GPU Benchmark & Dual-Res Visual Capture ===")
	var t_boot0 := Time.get_ticks_usec()
	var main_ps := load("res://scenes/main.tscn") as PackedScene
	_assert_true(main_ps != null, "scenes/main.tscn failed to load")
	_root_scene = main_ps.instantiate()
	get_root().add_child(_root_scene)
	await _wait_frames(8)
	_metrics["startup_boot_ms"] = roundf((float(Time.get_ticks_usec() - t_boot0) / 1000.0) * 10.0) / 10.0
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
	_metrics["vram_menu_baseline_mb"] = roundf(_vram_baseline_mb * 10.0) / 10.0

	# Preload Theodoric & Capone cleanly via WorldResourceManager before entering scenes
	WorldResourceManager.shared().preload_tier1_globe()
	WorldResourceManager.shared().preload_character_renaissance("theodoric", true, "gpu_char_theo")
	WorldResourceManager.shared().preload_character_renaissance("prohibicia_capone", true, "gpu_char_cap")

	# 1. Loading Screen Live Ouroboros & Static Fallback captures during simulated active async batch
	var lc: SceneLoadingCoordinator = _root_scene.call("_ensure_loading_coordinator")
	var mgr := WorldResourceManager.shared()
	mgr.inject_debug_pending_path("res://assets/maps/terrain_antika.png", 3500)
	var load_frame_times: Array[float] = []
	lc.start_load_job({
		"title": "PREPARING CAMPAIGN WORLD",
		"phase_loading": "Loading globe & regional horizons...",
		"detail_text": "Streaming woodcut cartography & Renaissance seals",
		"paths": ["res://assets/maps/terrain_antika.png", "res://assets/maps/globe_woodcut_albedo.png"],
		"critical_paths": ["res://assets/maps/terrain_antika.png"],
	})
	# Warm 3 frames so loading shader compilation doesn't skew steady-state animation FPS
	await _wait_frames(3)
	var prev_l_us := Time.get_ticks_usec()
	for _lf in range(36):
		await process_frame
		var now_l_us := Time.get_ticks_usec()
		load_frame_times.append(float(now_l_us - prev_l_us) / 1000.0)
		prev_l_us = now_l_us
	var l_sorted := load_frame_times.duplicate()
	l_sorted.sort()
	var l_sum := 0.0
	for fv in load_frame_times:
		l_sum += fv
	var l_p95_idx := clampi(int(ceil(float(l_sorted.size()) * 0.95)) - 1, 0, l_sorted.size() - 1)
	var l_p99_idx := clampi(int(ceil(float(l_sorted.size()) * 0.99)) - 1, 0, l_sorted.size() - 1)
	_metrics["loading_live_avg_fps"] = roundf((1000.0 / maxf(0.01, l_sum / float(load_frame_times.size()))) * 10.0) / 10.0
	_metrics["loading_live_p95_frame_ms"] = roundf(l_sorted[l_p95_idx] * 100.0) / 100.0
	_metrics["loading_live_p99_frame_ms"] = roundf(l_sorted[l_p99_idx] * 100.0) / 100.0
	_metrics["loading_live_max_frame_ms"] = roundf(l_sorted[l_sorted.size() - 1] * 100.0) / 100.0
	_metrics["loading_render_frames_ticked"] = lc.get_loading_screen().get_render_frame_count()
	await _capture_dual("14_loading_live_ouroboros.png")

	lc.get_loading_screen().set_visual_mode(SnakeLoadingScreen.VisualMode.STATIC_FALLBACK)
	await _wait_frames(4)
	await _capture_dual("15_loading_static_fallback.png")
	lc.get_loading_screen().set_visual_mode(SnakeLoadingScreen.VisualMode.LIVE_OUROBOROS)
	lc.cancel_active_job()
	mgr.clear_debug_hooks()

	# 2. Campaign Profile with Acts I-III unlocked, Act IV-V locked (shows locked vs unlocked routes & pins)
	var prof: Dictionary = _root_scene.get("run_profile") as Dictionary
	prof["gold"] = 840
	prof["era_cleared"] = {"antika": true, "rim": true, "stredovek": false, "objavy": false, "prohibicia": false}
	prof["era_encounter_idx"] = {"antika": 9, "rim": 9, "stredovek": 3, "objavy": 0, "prohibicia": 0}
	prof["completed_encounters"] = {
		"antika": [0, 1, 2, 3, 4, 5, 6, 7, 8, 9],
		"rim": [0, 1, 2, 3, 4, 5, 6, 7, 8, 9],
		"stredovek": [0, 1, 2],
		"objavy": [],
		"prohibicia": [],
	}
	prof["revealed_routes"] = ["antika_to_rim", "rim_to_stredovek"]
	prof["visited_eras"] = ["antika", "rim", "stredovek"]
	LialoCatalog.save_profile(prof)
	_root_scene.set("run_profile", prof)

	var t_globe0 := Time.get_ticks_usec()
	_root_scene.call("_switch_to", 2)
	await _wait_frames(12)
	_metrics["globe_open_ms"] = roundf((float(Time.get_ticks_usec() - t_globe0) / 1000.0) * 10.0) / 10.0

	var cws: Node = _root_scene.call("_ensure_campaign_world_system")
	var globe: Control = cws.get("globe") as Control
	var globe_vp: SubViewport = globe.get("_viewport") as SubViewport
	globe.call("select_era", "rim")
	await _wait_globe_settled(globe)
	await _set_res(1920, 1080)
	_metrics["globe_1080p"] = await _sample_perf(globe_vp, 90, 12)
	await _capture("1920x1080", "01_globe_overview.png")
	await _set_res(1366, 768)
	await _capture("1366x768", "01_globe_overview.png")

	# Close-up on European/Mediterranean mountain ranges & ocean bathymetry
	globe.set("_cam_dist_target", 3.65)
	globe.set("_cam_yaw_target", deg_to_rad(14.0))
	globe.set("_cam_pitch_target", deg_to_rad(43.0))
	await _wait_globe_settled(globe)
	await _capture_dual("02_globe_terrain_closeup.png")

	# Route unlock animation mid-construction + cloud parting capture
	globe.call("set_unlock_anim_override_for_capture", "rim_to_stredovek", 0.56)
	await _wait_frames(4)
	await _capture_dual("04_globe_route_unlock_anim.png")
	globe.call("set_unlock_anim_override_for_capture", "", 1.0)

	# Unlock all 5 for Americas close-up & all 5 regions
	prof["era_cleared"] = {"antika": true, "rim": true, "stredovek": true, "objavy": true, "prohibicia": false}
	prof["revealed_routes"] = ["antika_to_rim", "rim_to_stredovek", "stredovek_to_objavy", "objavy_to_prohibicia"]
	globe.call("open_atlas", prof, "en", 3)
	globe.set("_cam_dist_target", 4.1)
	globe.set("_cam_yaw_target", deg_to_rad(-76.0))
	globe.set("_cam_pitch_target", deg_to_rad(26.0))
	await _wait_globe_settled(globe)
	await _capture_dual("03_globe_americas_closeup.png")

	# 3. Cloud Travel Dive Transition capture
	cws.call("begin_travel_to_region", "antika", "en", func(e_id: String) -> void:
		_root_scene.call("_open_region_map", e_id)
	)
	var tt: Control = cws.get("travel_transition") as Control
	var guard := 0
	while int(tt.call("get_state")) != GlobeTravelTransition.TravelState.DIVE and guard < 120:
		await process_frame
		guard += 1
	await _wait_frames(8)
	await _capture_dual("16_travel_cloud_transition.png")
	guard = 0
	while tt.call("is_active") and guard < 240:
		await process_frame
		guard += 1
	await _wait_frames(8)

	# 4. All 5 Regional Environments + GPU FPS metrics
	var region_configs := [
		["antika", "05_region_egypt.png"],
		["rim", "06_region_rome.png"],
		["stredovek", "07_region_bohemia.png"],
		["objavy", "08_region_caribbean.png"],
		["prohibicia", "09_region_chicago.png"],
	]
	for rc in region_configs:
		var eid: String = rc[0]
		var shot_name: String = rc[1]
		var sw := mgr.switch_active_region_async(eid, "gpu_" + eid)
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
		if eid == "objavy":
			var pm: Control = _root_scene.get("_pirate_ocean_map_3d_inst") as Control
			if is_instance_valid(pm):
				active_vp = pm.get("_viewport") as SubViewport
		else:
			var rm: Control = _root_scene.get("_regional_map_25d_inst") as Control
			if is_instance_valid(rm):
				active_vp = (rm.get("_env_diorama") as Control).get("_viewport") as SubViewport
		_metrics["%s_1080p" % eid] = await _sample_perf(active_vp, 75, 10)
		await _capture("1920x1080", shot_name)
		await _set_res(1366, 768)
		await _capture("1366x768", shot_name)

	# 5. Revisit all 5 regions + measure cached switch & memory stability
	var mem_cycle0 := float(OS.get_static_memory_usage()) / (1024.0 * 1024.0)
	for rc in region_configs:
		var eid: String = rc[0]
		var t_re0 := Time.get_ticks_usec()
		_root_scene.call("_open_region_map", eid)
		await _wait_frames(3)
		if eid == "antika":
			_metrics["antika_cached_revisit_ms"] = roundf((float(Time.get_ticks_usec() - t_re0) / 1000.0) * 10.0) / 10.0
	var mem_cycle1 := float(OS.get_static_memory_usage()) / (1024.0 * 1024.0)
	_metrics["revisit_static_delta_mb"] = roundf((mem_cycle1 - mem_cycle0) * 10.0) / 10.0

	# 6. Battle Table 3D: Magister Theodoric (Option C 3D) idle + reaction
	await _set_res(1920, 1080)
	_root_scene.call("_launch_tutorial_lesson", "PRACTICE_DUEL", false)
	guard = 0
	while (int(_root_scene.get("current_screen")) != 4 or lc.is_busy()) and guard < 360:
		await process_frame
		guard += 1
	var bt: Node3D = _root_scene.get("_battle_3d_inst") as Node3D
	_assert_true(is_instance_valid(bt), "BattleTable3D must exist")
	guard = 0
	while is_instance_valid(bt) and bool(bt.get("intro_animating")) and guard < 240:
		await process_frame
		guard += 1
	bt.call("set_camera_view_mode", 0, false)
	await _wait_frames(28)
	var bt_vp: SubViewport = bt.get_viewport() as SubViewport
	_metrics["battle_theodoric_1080p"] = await _sample_perf(bt_vp, 90, 12)
	await _capture_dual("10_battle_theodoric_idle.png")
	var bridge_t: Variant = bt.get("_opp_renaissance_bridge")
	if is_instance_valid(bridge_t) and bridge_t.has_method("play_clip"):
		bridge_t.call("play_clip", "attack_dramatic", true)
		var ap_t: AnimationPlayer = bridge_t.get("anim_player") as AnimationPlayer
		if ap_t != null:
			ap_t.advance(0.45)
	await _wait_frames(4)
	await _capture_dual("11_battle_theodoric_reaction.png")

	# 7. Battle Table 3D: Al Capone (Option C 3D) idle + reaction
	await _set_res(1920, 1080)
	_root_scene.call("_launch_era_encounter", 4, 9)
	guard = 0
	while lc.is_busy() and guard < 360:
		await process_frame
		guard += 1
	guard = 0
	while is_instance_valid(bt) and bool(bt.get("intro_animating")) and guard < 240:
		await process_frame
		guard += 1
	bt.call("set_camera_view_mode", 0, false)
	await _wait_frames(28)
	_metrics["battle_capone_1080p"] = await _sample_perf(bt_vp, 90, 12)
	await _capture_dual("12_battle_capone_idle.png")
	var bridge_c: Variant = bt.get("_opp_renaissance_bridge")
	if is_instance_valid(bridge_c) and bridge_c.has_method("play_clip"):
		bridge_c.call("play_clip", "attack_dramatic", true)
		var ap_c: AnimationPlayer = bridge_c.get("anim_player") as AnimationPlayer
		if ap_c != null:
			ap_c.advance(0.45)
	await _wait_frames(4)
	await _capture_dual("13_battle_capone_reaction.png")

	_metrics["world_resource_telemetry"] = mgr.get_telemetry()
	_metrics["failures"] = _failures

	var pf := FileAccess.open(PERF_JSON_PATH, FileAccess.WRITE)
	if pf != null:
		pf.store_string(JSON.stringify(_metrics, "\t"))
		pf.close()

	print("[PERF_JSON] ", JSON.stringify(_metrics))
	if _failures.is_empty():
		print("=== UNIFIED OVERHAUL GPU CAPTURE & PROFILING: PASS ===")
		quit(0)
	else:
		print("=== UNIFIED OVERHAUL GPU CAPTURE & PROFILING: FAIL (%d) ===" % _failures.size())
		quit(1)
