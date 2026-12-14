extends SceneTree
## Comprehensive OpenGL 3.3 Dual-Resolution Visual Review, Live DownpourRoot Flow,
## Input/Persistence Validation, and RTX 4060 GPU Performance Benchmark.
## Run WITHOUT --headless using `--rendering-driver opengl3`.

const OUT_DIR := "res://reports/world_overhaul/integration_review"
const GeographicLocator := preload("res://scripts/world/geographic_locator.gd")
const GlobeTravelTransition := preload("res://scripts/world/globe_travel_transition.gd")
const WorldResourceManager := preload("res://scripts/world/world_resource_manager.gd")

var _root_scene: Node = null
var _failures: Array[String] = []
var _checks: Dictionary = {}
var _metrics: Dictionary = {}
var _vram_baseline_mb: float = 0.0


func _assert_true(cond: bool, msg: String) -> void:
	if not cond:
		_failures.append(msg)
		push_error("[FAIL] " + msg)
		print("[FAIL] " + msg)


func _init() -> void:
	create_timer(160.0).timeout.connect(func() -> void:
		push_error("[TIMEOUT] capture_world_globe_integration_review exceeded 160s")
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
	for _i in range(150):
		await process_frame
		var dy := absf(wrapf(float(globe.get("_cam_yaw_target")) - float(globe.get("_cam_yaw")), -PI, PI))
		var dp := absf(float(globe.get("_cam_pitch_target")) - float(globe.get("_cam_pitch")))
		if dy < 0.015 and dp < 0.015:
			break
	await _wait_frames(4)


func _capture(filename: String) -> void:
	await RenderingServer.frame_post_draw
	var win := get_root()
	if win.size.x < 64 or win.size.y < 64:
		await _wait_frames(4)
		await RenderingServer.frame_post_draw
	var tex := win.get_texture()
	if tex == null or tex.get_width() <= 0 or tex.get_height() <= 0:
		_assert_true(false, "Invalid viewport texture for " + filename)
		return
	var img := tex.get_image()
	if img == null or img.is_empty():
		_assert_true(false, "Empty screenshot for " + filename)
		return
	var abs_dir := ProjectSettings.globalize_path(OUT_DIR)
	DirAccess.make_dir_recursive_absolute(abs_dir)
	var path := "%s/%s" % [OUT_DIR, filename]
	var err := img.save_png(path)
	_assert_true(err == OK, "Failed to save %s (err=%d)" % [path, err])
	print("[SHOT] %s (%dx%d)" % [filename, img.get_width(), img.get_height()])


func _sample_perf(sub_vp: SubViewport, frames_to_sample: int = 120, warmup_frames: int = 20) -> Dictionary:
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
		"avg_frame_ms": roundf(avg_ms * 100.0) / 100.0,
		"p95_frame_ms": roundf(sorted[p95_idx] * 100.0) / 100.0,
		"p99_frame_ms": roundf(sorted[p99_idx] * 100.0) / 100.0,
		"max_frame_ms": roundf(sorted[sorted.size() - 1] * 100.0) / 100.0,
		"scene_3d_draw_calls": scene_dc,
		"total_draw_calls": total_dc,
		"vram_mb": roundf(vram_mb * 10.0) / 10.0,
		"scene_vram_delta_mb": roundf((vram_mb - _vram_baseline_mb) * 10.0) / 10.0,
		"static_mb": roundf(static_mb * 10.0) / 10.0,
	}


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Must run with --rendering-driver opengl3, not --headless")
		quit(2)
		return

	print("=== LIALO 3D World Globe Live Runtime Review & Benchmark ===")
	var main_ps := load("res://scenes/main.tscn") as PackedScene
	_assert_true(main_ps != null, "scenes/main.tscn failed to load")
	_root_scene = main_ps.instantiate()
	get_root().add_child(_root_scene)

	await _wait_frames(8)
	_root_scene.set("first_battle_tutorial_done", true)
	var g_opts: Dictionary = _root_scene.get("game_options") as Dictionary
	g_opts["language"] = "en"
	g_opts["alpha_welcome_seen_v02"] = true
	_root_scene.call("_switch_to", 1) # ScreenState.MAIN_MENU
	_root_scene.call("_dismiss_alpha_welcome_modal")
	await _wait_frames(6)
	_vram_baseline_mb = float(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)) / (1024.0 * 1024.0)
	_metrics["vram_menu_baseline_mb"] = roundf(_vram_baseline_mb * 10.0) / 10.0

	_root_scene.call("_switch_to", 2) # ScreenState.WORLD_3D (real 3D Globe entry)
	await _wait_frames(16)

	var cws: Node = _root_scene.call("_ensure_campaign_world_system")
	var globe: Control = cws.get("globe") as Control
	var globe_vp: SubViewport = globe.get("_viewport") as SubViewport
	_assert_true(is_instance_valid(globe) and globe.visible, "WORLD_3D must display GlobalWorldGlobe3D")
	_assert_true(not is_instance_valid(_root_scene.get("_global_atlas_2d_inst")) or not (_root_scene.get("_global_atlas_2d_inst") as Control).visible, "Old 2D atlas must NOT be active")

	# 1. Starter profile check (locked pins) & 1366x768 overview + 1920x1080 globe benchmark
	await _set_res(1366, 768)
	await _wait_globe_settled(globe)
	await _capture("01b_globe_overview_1366.png")

	await _set_res(1920, 1080)
	await _wait_globe_settled(globe)
	_metrics["globe_1080p"] = await _sample_perf(globe_vp, 120, 20)
	await _capture("01_globe_overview_1920.png")

	# 2. Mouse orbit, wheel zoom, keyboard navigation, and travel cancel recovery tests
	var pose_before: Dictionary = globe.call("get_camera_pose")
	var mb_down := InputEventMouseButton.new()
	mb_down.button_index = MOUSE_BUTTON_LEFT
	mb_down.pressed = true
	mb_down.position = Vector2(960, 540)
	globe._gui_input(mb_down)
	var mm := InputEventMouseMotion.new()
	mm.relative = Vector2(90, -35)
	globe._gui_input(mm)
	var mb_up := InputEventMouseButton.new()
	mb_up.button_index = MOUSE_BUTTON_LEFT
	mb_up.pressed = false
	globe._gui_input(mb_up)
	var wheel_in := InputEventMouseButton.new()
	wheel_in.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel_in.pressed = true
	globe._gui_input(wheel_in)
	await _wait_frames(14)
	var pose_after: Dictionary = globe.call("get_camera_pose")
	var orbit_moved := (pose_before["pos"] as Vector3).distance_to(pose_after["pos"] as Vector3) > 0.05
	_assert_true(orbit_moved, "Mouse orbit + wheel zoom must move 3D globe camera")
	_checks["mouse_orbit_and_zoom"] = orbit_moved

	# Keyboard navigation test (Right -> rim, Left -> antika)
	var k_right := InputEventKey.new()
	k_right.keycode = KEY_RIGHT
	k_right.pressed = true
	globe._unhandled_input(k_right)
	await _wait_frames(6)
	_assert_true(globe.call("get_selected_era_id") == "rim", "KEY_RIGHT must select rim")
	var k_left := InputEventKey.new()
	k_left.keycode = KEY_LEFT
	k_left.pressed = true
	globe._unhandled_input(k_left)
	await _wait_globe_settled(globe)
	_assert_true(globe.call("get_selected_era_id") == "antika", "KEY_LEFT must return to antika")
	_checks["keyboard_navigation"] = true

	# Travel cancellation recovery via Escape during DIVE
	cws.call("begin_travel_to_region", "antika", "en", func(e_id: String) -> void:
		_root_scene.call("_open_region_map", e_id)
	)
	var tt: Control = cws.get("travel_transition") as Control
	await _wait_frames(22) # ~0.36s -> enters DIVE
	var esc_ev := InputEventKey.new()
	esc_ev.keycode = KEY_ESCAPE
	esc_ev.pressed = true
	tt._unhandled_input(esc_ev)
	await _wait_frames(4)
	_assert_true(int(tt.call("get_state")) == GlobeTravelTransition.TravelState.IDLE, "Esc during travel must reset TravelState to IDLE")
	_assert_true(int(_root_scene.get("current_screen")) == 2, "Cancelled travel must stay on WORLD_3D")
	_assert_true(not bool(globe.get("_travel_cam_override")), "Cancelled travel must release globe camera override")
	_checks["travel_cancel_recovery"] = true

	# 3. Live Travel Sequence Captures (ALIGN -> DIVE -> CLOUD_PASS -> REVEAL -> SETTLED) into antika
	globe.call("select_era", "prohibicia")
	await _wait_globe_settled(globe)
	var t_ant_cold0 := Time.get_ticks_usec()
	cws.call("begin_travel_to_region", "antika", "en", func(e_id: String) -> void:
		var t_open0 := Time.get_ticks_usec()
		_root_scene.call("_open_region_map", e_id)
		_metrics["antika_cold_ms"] = roundf((float(Time.get_ticks_usec() - t_open0) / 1000.0) * 10.0) / 10.0
	)
	await _wait_frames(4)
	await _capture("03_travel_align_1920.png")

	var guard := 0
	while int(tt.call("get_state")) != GlobeTravelTransition.TravelState.DIVE and guard < 180:
		await process_frame
		guard += 1
	await _wait_frames(4)
	await _capture("04_travel_dive_1920.png")

	guard = 0
	while int(tt.call("get_state")) != GlobeTravelTransition.TravelState.CLOUD_PASS and guard < 240:
		await process_frame
		guard += 1
	await _wait_frames(2)
	await _capture("05_travel_cloud_pass_1920.png")

	guard = 0
	while int(tt.call("get_state")) != GlobeTravelTransition.TravelState.REVEAL and guard < 240:
		await process_frame
		guard += 1
	await _wait_frames(18)
	await _capture("06_travel_reveal_antika_1920.png")

	guard = 0
	while int(tt.call("get_state")) != GlobeTravelTransition.TravelState.SETTLED and guard < 240:
		await process_frame
		guard += 1
	await _wait_frames(10)
	_assert_true(int(_root_scene.get("current_screen")) == 3, "Completed travel must arrive at REGION_MAP")

	# 4. Antika Regional Captures & HUD/Contracts Drawer
	var rm: Control = _root_scene.get("_regional_map_25d_inst") as Control
	var diorama_vp: SubViewport = (rm.get("_env_diorama") as Control).get("_viewport") as SubViewport
	_metrics["antika_1080p"] = await _sample_perf(diorama_vp, 120, 20)
	await _capture("07_antika_wide_1920.png")

	rm.call("select_stage", 3, true)
	rm.call("set_camera_zoom", 1.40, true)
	await _wait_frames(10)
	await _capture("08_antika_luxor_vignette_1920.png")
	rm.call("reset_camera", true)

	await _set_res(1366, 768)
	await _wait_frames(8)
	await _capture("07b_antika_wide_1366.png")

	var hud_common: Control = rm.get("_hud") as Control
	if is_instance_valid(hud_common) and hud_common.has_method("_toggle_contracts_drawer"):
		hud_common.call("_toggle_contracts_drawer")
		await _wait_frames(6)
		await _capture("09_hud_contracts_drawer_1366.png")
		hud_common.call("_toggle_contracts_drawer")
		await _wait_frames(4)

	# 5. Unlock all 5 eras for full 5-destination Globe & 5-region GPU Benchmark (prior to battle_3d load)
	await _set_res(1920, 1080)
	var prof: Dictionary = _root_scene.get("run_profile") as Dictionary
	prof["gold"] = 777
	prof["era_cleared"] = {"antika": true, "rim": true, "stredovek": true, "objavy": true, "prohibicia": false}
	prof["era_stage"] = {"antika": 9, "rim": 9, "stredovek": 9, "objavy": 9, "prohibicia": 4}
	prof["era_encounter_idx"] = {"antika": 9, "rim": 9, "stredovek": 9, "objavy": 9, "prohibicia": 4}
	prof["completed_encounters"] = {
		"antika": [0, 1, 2, 3, 4, 5, 6, 7, 8, 9],
		"rim": [0, 1, 2, 3, 4, 5, 6, 7, 8, 9],
		"stredovek": [0, 1, 2, 3, 4, 5, 6, 7, 8, 9],
		"objavy": [0, 1, 2, 3, 4, 5, 6, 7, 8, 9],
		"prohibicia": [0, 1, 2, 3],
	}
	var cat := load("res://scripts/lialo_catalog.gd")
	cat.call("save_profile", prof)
	var reloaded: Dictionary = cat.call("load_profile")
	_assert_true(int(reloaded.get("gold", 0)) == 777, "Reloaded profile must preserve gold=777")
	_assert_true(int((reloaded.get("era_encounter_idx", {}) as Dictionary).get("prohibicia", -1)) == 4, "Reloaded profile must preserve era_encounter_idx.prohibicia=4")
	_root_scene.set("run_profile", reloaded)
	_checks["save_reload_persistence"] = (int(reloaded.get("gold", 0)) == 777 and int((reloaded.get("era_encounter_idx", {}) as Dictionary).get("prohibicia", -1)) == 4)

	# Capture all 5 Globe destination views
	_root_scene.call("_switch_to", 2)
	for era_tag in [
		["antika", "02a_globe_antika_1920.png"],
		["rim", "02b_globe_rim_1920.png"],
		["stredovek", "02c_globe_stredovek_1920.png"],
		["objavy", "02d_globe_objavy_1920.png"],
		["prohibicia", "02e_globe_prohibicia_1920.png"],
	]:
		globe.call("select_era", era_tag[0])
		await _wait_globe_settled(globe)
		await _capture(era_tag[1])

	# Benchmark & Dual-Res Capture for rim, stredovek, objavy, prohibicia
	for era_cfg in [
		["rim", "11_rim_wide_1920.png", "11b_rim_wide_1366.png"],
		["stredovek", "12_stredovek_wide_1920.png", "12b_stredovek_wide_1366.png"],
		["objavy", "13_objavy_wide_1920.png", "13b_objavy_wide_1366.png"],
		["prohibicia", "14_prohibicia_wide_1920.png", "14b_prohibicia_wide_1366.png"],
	]:
		var e_id: String = era_cfg[0]
		await _set_res(1920, 1080)
		var t_c0 := Time.get_ticks_usec()
		WorldResourceManager.shared().switch_active_region(e_id)
		_root_scene.call("_open_region_map", e_id)
		var cold_ms := float(Time.get_ticks_usec() - t_c0) / 1000.0
		_metrics["%s_cold_ms" % e_id] = roundf(cold_ms * 10.0) / 10.0
		await _wait_frames(2)
		var active_vp: SubViewport = diorama_vp
		if e_id == "objavy":
			var pm: Control = _root_scene.get("_pirate_ocean_map_3d_inst") as Control
			active_vp = pm.get("_viewport") as SubViewport
		else:
			rm = _root_scene.get("_regional_map_25d_inst") as Control
			active_vp = (rm.get("_env_diorama") as Control).get("_viewport") as SubViewport
		_metrics["%s_1080p" % e_id] = await _sample_perf(active_vp, 120, 20)
		await _capture(era_cfg[1])

		await _set_res(1366, 768)
		await _wait_frames(8)
		await _capture(era_cfg[2])

	# 6. Return to Globe + Revisit Cycle Memory Stability Check (Cycle 1 & Cycle 2)
	await _set_res(1920, 1080)
	_root_scene.call("_switch_to", 2)
	await _wait_globe_settled(globe)
	await _capture("15_return_to_globe_1920.png")

	var cycle_stats: Array[Dictionary] = []
	for cyc in range(2):
		for e_id in ["antika", "rim", "stredovek", "objavy", "prohibicia"]:
			var t0 := Time.get_ticks_usec()
			WorldResourceManager.shared().switch_active_region(e_id)
			_root_scene.call("_open_region_map", e_id)
			await _wait_frames(4)
			var dt_ms := float(Time.get_ticks_usec() - t0) / 1000.0
			if cyc == 1 and e_id == "antika":
				_metrics["antika_revisit_ms"] = roundf(dt_ms * 10.0) / 10.0
		_root_scene.call("_switch_to", 2)
		await _wait_frames(6)
		cycle_stats.append({
			"cycle": cyc + 1,
			"vram_mb": roundf((float(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)) / (1024.0 * 1024.0)) * 10.0) / 10.0,
			"static_mb": roundf((float(OS.get_static_memory_usage()) / (1024.0 * 1024.0)) * 10.0) / 10.0,
		})
	_metrics["revisit_cycles"] = cycle_stats

	# 7. Real Encounter Battle Launch from Regional Map -> MATCH_3D -> Return to Globe
	_root_scene.call("_open_region_map", "antika")
	await _wait_frames(6)
	_root_scene.call("_launch_era_encounter", 0, 1)
	guard = 0
	while int(_root_scene.get("current_screen")) != 4 and guard < 360:
		await process_frame
		guard += 1
	_assert_true(int(_root_scene.get("current_screen")) == 4, "Encounter launch must enter MATCH_3D")
	guard = 0
	while guard < 360:
		var has_loader := false
		for ch in _root_scene.get_children():
			if ch is SnakeLoadingScreen:
				has_loader = true
				break
		if not has_loader:
			break
		await process_frame
		guard += 1
	await _wait_frames(24)
	await _capture("10_encounter_battle_1920.png")
	_checks["encounter_launch_match_3d"] = (int(_root_scene.get("current_screen")) == 4)

	_root_scene.call("_switch_to", 2)
	await _wait_frames(8)
	_assert_true(int(_root_scene.get("current_screen")) == 2 and globe.visible, "Return from battle to WORLD_3D must restore Globe")

	_metrics["runtime_checks"] = _checks
	_metrics["failures"] = _failures

	var f := FileAccess.open("%s/performance_metrics.json" % OUT_DIR, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(_metrics, "\t"))
		f.close()

	print("[METRICS] ", JSON.stringify(_metrics))
	if _failures.is_empty():
		print("=== LIVE RUNTIME INTEGRATION REVIEW: PASS ===")
		quit(0)
	else:
		print("=== LIVE RUNTIME INTEGRATION REVIEW: FAIL (%d) ===" % _failures.size())
		quit(1)
