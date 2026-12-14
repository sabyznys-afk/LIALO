extends SceneTree
## Phase 8 OpenGL 3.3 Dual-Resolution Visual & Performance Capture for World Overhaul.
## Run with: Godot_v4.7.2-stable_win64_console.exe --rendering-driver opengl3 --path . --script res://tools/capture_world_overhaul_gpu.gd

const GlobalWorldGlobe3DScript := preload("res://scripts/ui/global_world_globe_3d.gd")
const GlobeTravelTransitionScript := preload("res://scripts/world/globe_travel_transition.gd")
const WorldResourceManagerScript := preload("res://scripts/world/world_resource_manager.gd")
const RegionalMap25DScript := preload("res://scripts/ui/regional_map_25d.gd")
const PirateOceanMap3DScript := preload("res://scripts/ui/pirate_ocean_map_3d.gd")
const ComicCutscenePlayerScript := preload("res://scripts/ui/comic_cutscene_player.gd")
const Catalog := preload("res://scripts/lialo_catalog.gd")

var _out_dir := "C:/Users/lostv/.gemini/antigravity/brain/fb23e0e0-e78d-4666-9226-d1abfa3868fa/world_overhaul_shots"
var _metrics := {}


func _init() -> void:
	create_timer(90.0).timeout.connect(func() -> void:
		printerr("[FAIL-SAFE] capture_world_overhaul_gpu timed out at 90s")
		quit(124)
	)


func _initialize() -> void:
	call_deferred("_run_captures")


func _wait_frames(n: int = 4) -> void:
	for _i in range(n):
		await process_frame


func _capture(filename: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if img != null:
		DirAccess.make_dir_recursive_absolute(_out_dir)
		var path := _out_dir.path_join(filename)
		img.save_png(path)
		print("[SHOT] ", path)


func _set_res(w: int, h: int) -> void:
	DisplayServer.window_set_size(Vector2i(w, h))
	root.size = Vector2i(w, h)
	await _wait_frames(4)


func _sample_fps(frames: int = 24) -> Dictionary:
	var t0 := Time.get_ticks_usec()
	for _i in range(frames):
		await process_frame
	var dt := maxf(0.0001, float(Time.get_ticks_usec() - t0) / 1000000.0)
	return {
		"fps": roundf(float(frames) / dt * 10.0) / 10.0,
		"vram_mb": roundf(float(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)) / (1024.0 * 1024.0) * 10.0) / 10.0,
		"draw_calls": int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
	}


func _run_captures() -> void:
	var prof: Dictionary = {
		"gold": 320,
		"era_cleared": {"antika": true, "rim": false, "stredovek": false, "objavy": false, "prohibicia": false},
		"era_stage": {"antika": 3, "rim": 1, "stredovek": 0, "objavy": 0, "prohibicia": 0},
		"era_encounter": {"antika": 9, "rim": 4, "stredovek": 0, "objavy": 0, "prohibicia": 0},
		"selected_build_id": "GUILLOTINE_ACES",
		"custom_cards": [],
		"active_relics": [],
	}

	var host := Control.new()
	host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(host)

	# 1. GlobalWorldGlobe3D captures at 1920x1080 & 1366x768
	await _set_res(1920, 1080)
	var globe: Control = GlobalWorldGlobe3DScript.new()
	host.add_child(globe)
	globe.call("open_atlas", prof, "en", 0)
	await _wait_frames(18)
	_metrics["globe_1080p"] = await _sample_fps(24)
	await _capture("01_globe_overview_1920.png")

	globe.call("select_era", "rim")
	await _wait_frames(22)
	await _capture("02_globe_rim_unlocked_1920.png")

	globe.call("select_era", "prohibicia")
	await _wait_frames(22)
	await _capture("03_globe_prohibicia_locked_1920.png")

	await _set_res(1366, 768)
	globe.call("select_era", "antika")
	await _wait_frames(18)
	await _capture("01b_globe_overview_1366.png")

	# 2. GlobeTravelTransition mid-dive, cloud-pass, reveal
	await _set_res(1920, 1080)
	var travel: Control = GlobeTravelTransitionScript.new()
	host.add_child(travel)
	travel.call("start_travel", "antika", globe, "en")
	# Step to DIVE (~0.45s)
	for _s in range(15):
		travel.call("step_transition", 0.03)
	await _wait_frames(2)
	await _capture("04_travel_mid_dive.png")

	# Step to CLOUD_PASS (~0.85s)
	for _s in range(14):
		travel.call("step_transition", 0.03)
	await _wait_frames(2)
	await _capture("05_travel_cloud_pass.png")

	globe.visible = false
	globe.process_mode = Node.PROCESS_MODE_DISABLED

	# 3. Ancient Egypt vertical slice + 3 vignette close-ups
	var reg := RegionalMap25DScript.new()
	host.add_child(reg)
	host.move_child(travel, host.get_child_count() - 1)
	var t_cold0 := Time.get_ticks_usec()
	WorldResourceManagerScript.shared().switch_active_region("antika")
	reg.open_region("antika", prof, "en")
	var cold_ms := float(Time.get_ticks_usec() - t_cold0) / 1000.0
	await _wait_frames(12)
	_metrics["antika_cold_ms"] = roundf(cold_ms * 10.0) / 10.0
	_metrics["antika_1080p"] = await _sample_fps(24)

	# Step into REVEAL over Ancient Egypt
	for _s in range(14):
		travel.call("step_transition", 0.03)
	await _wait_frames(2)
	await _capture("06_travel_reveal_antika.png")

	travel.queue_free()
	await _wait_frames(4)
	await _capture("07_antika_wide_1920.png")

	# Temple/settlement vignette (Luxor idx 3)
	reg.select_stage(3, true)
	reg.set_camera_zoom(1.38, true)
	await _wait_frames(10)
	await _capture("08_antika_temple_vignette.png")

	# Oasis vignette (Siwa Oasis idx 4)
	reg.select_stage(4, true)
	reg.set_camera_zoom(1.42, true)
	await _wait_frames(10)
	await _capture("09_antika_oasis_vignette.png")

	# Desert battlefield vignette (Sphinx Gate idx 8)
	reg.select_stage(8, true)
	reg.set_camera_zoom(1.38, true)
	await _wait_frames(10)
	await _capture("10_antika_desert_battlefield.png")

	# 4. Rome, Medieval, Prohibition wide shots
	reg.open_region("rim", prof, "en")
	reg.reset_camera(true)
	await _wait_frames(12)
	_metrics["rim_1080p"] = await _sample_fps(20)
	await _capture("11_rim_wide_1920.png")

	reg.open_region("stredovek", prof, "en")
	reg.reset_camera(true)
	await _wait_frames(12)
	_metrics["stredovek_1080p"] = await _sample_fps(20)
	await _capture("12_stredovek_wide_1920.png")

	reg.open_region("prohibicia", prof, "en")
	reg.reset_camera(true)
	await _wait_frames(12)
	_metrics["prohibicia_1080p"] = await _sample_fps(20)
	await _capture("14_prohibicia_wide_1920.png")

	# 5. HUD 1366x768 check on Ancient Egypt
	await _set_res(1366, 768)
	var t_warm0 := Time.get_ticks_usec()
	WorldResourceManagerScript.shared().switch_active_region("antika")
	reg.open_region("antika", prof, "en")
	reg.reset_camera(true)
	var warm_ms := float(Time.get_ticks_usec() - t_warm0) / 1000.0
	await _wait_frames(10)
	_metrics["antika_revisit_ms"] = roundf(warm_ms * 10.0) / 10.0
	await _capture("15_hud_1366.png")

	reg.close_region()
	reg.visible = false
	reg.process_mode = Node.PROCESS_MODE_DISABLED

	# 6. Pirate Ocean Map 3D (Era IV)
	await _set_res(1920, 1080)
	var pirate := PirateOceanMap3DScript.new()
	host.add_child(pirate)
	pirate.open_region("objavy", prof, "en")
	await _wait_frames(12)
	_metrics["objavy_1080p"] = await _sample_fps(20)
	await _capture("13_objavy_wide_1920.png")
	pirate.close_region()
	pirate.visible = false
	pirate.process_mode = Node.PROCESS_MODE_DISABLED

	# 7. Phase 7 Comic Pilot (COMIC_ERA1_INTRO)
	var comic: Control = ComicCutscenePlayerScript.new()
	host.add_child(comic)
	comic.call("play_scene", "COMIC_ERA1_INTRO", "en", false, false, false)
	await _wait_frames(10)
	await _capture("16_comic_pilot_antika_intro.png")

	var f := FileAccess.open("res://reports/world_overhaul/gpu_world_overhaul_metrics.json", FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(_metrics, "\t"))
		f.close()
	print("[METRICS] ", JSON.stringify(_metrics))
	print("=== GPU CAPTURE COMPLETE ===")
	quit(0)
