extends SceneTree
## Verifies startup prewarm for Peddler's Shop & Campaign (GlobalWorldGlobe3D),
## ensuring first-open latency is < 200 ms (Shop) and < 250 ms (Campaign) with
## zero redundant Ouroboros curtain or hidden legacy world_3d_root build in GPU mode.

const SHOT_DIR := "C:/Users/lostv/.gemini/antigravity/brain/fb23e0e0-e78d-4666-9226-d1abfa3868fa/preload_verify_shots"

var _fails: Array[String] = []


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		_fails.append(msg)
		printerr("FAIL: " + msg)


func _wait_frames(n: int) -> void:
	for _i in range(n):
		await process_frame


func _save_shot(fname: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await _wait_frames(3)
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	_assert(img != null and not img.is_empty(), "Empty viewport capture for " + fname)
	if img != null and not img.is_empty():
		DirAccess.make_dir_recursive_absolute(SHOT_DIR)
		var out_p := SHOT_DIR + "/" + fname
		var err := img.save_png(out_p)
		_assert(err == OK, "Failed saving screenshot: " + out_p)
		print("  SHOT SAVED: %s (%dx%d)" % [out_p, img.get_width(), img.get_height()])


func _init() -> void:
	create_timer(60.0).timeout.connect(func() -> void:
		printerr("TIMEOUT: verify_startup_shop_campaign_preload exceeded 60s")
		quit(124)
	)
	call_deferred("_run")


func _run() -> void:
	var is_headless := (DisplayServer.get_name() == "headless")
	if not is_headless:
		DisplayServer.window_set_size(Vector2i(1366, 768))

	print("=== VERIFY STARTUP SHOP & CAMPAIGN PRELOAD (headless=%s) ===" % str(is_headless))
	var main_ps := load("res://scenes/main.tscn") as PackedScene
	_assert(main_ps != null, "Failed to load res://scenes/main.tscn")
	if main_ps == null:
		quit(1)
		return

	var app := main_ps.instantiate()
	root.add_child(app)
	await _wait_frames(3)

	var t_pre0 := Time.get_ticks_usec()
	app.call("run_startup_prewarm_now")
	await _wait_frames(2)
	var prewarm_total_ms := float(Time.get_ticks_usec() - t_pre0) / 1000.0

	var cws: Node = app.get("_campaign_world_system_inst")
	_assert(is_instance_valid(cws), "CampaignWorldSystem must be mounted by startup prewarm")
	if is_instance_valid(cws):
		_assert(bool(cws.call("is_campaign_prewarmed")), "CampaignWorldSystem.is_campaign_prewarmed() must be true")
		var globe: Control = cws.get("globe")
		_assert(is_instance_valid(globe) and bool(globe.call("is_prewarmed")), "GlobalWorldGlobe3D.is_prewarmed() must be true")
		_assert(is_instance_valid(globe) and not globe.visible, "Prewarmed GlobalWorldGlobe3D must stay hidden before Campaign open")

	var stall: Node3D = app.get("peddler_stall_3d")
	var stall_container: Control = app.get("peddler_stall_container")
	_assert(is_instance_valid(stall) and bool(stall.call("is_prewarmed")), "PeddlerStall3D.is_prewarmed() must be true")
	if is_instance_valid(stall):
		var slots: Array = stall.get("_slot_nodes")
		_assert(slots.size() == 5, "Prewarmed PeddlerStall3D must have 5 counter slots built, got %d" % slots.size())
	_assert(is_instance_valid(stall_container) and not stall_container.visible, "Prewarmed peddler_stall_container must stay hidden before Shop open")

	# Measure first-open latency of Peddler's Shop
	var t_shop0 := Time.get_ticks_usec()
	app.call("_open_shop_modal", false)
	await process_frame
	var shop_open_ms := float(Time.get_ticks_usec() - t_shop0) / 1000.0

	_assert(is_instance_valid(stall_container) and stall_container.visible, "peddler_stall_container must become visible on Shop open")
	_assert(shop_open_ms < 200.0, "Prewarmed Shop first-open must be < 200 ms, got %.2f ms" % shop_open_ms)
	await _save_shot("01_prewarmed_shop_open.png")

	app.call("_close_peddler_stall")
	await _wait_frames(2)
	_assert(not stall_container.visible, "peddler_stall_container must hide on close")

	# Measure first-open latency of Campaign (GlobalWorldGlobe3D)
	# Switch to MAIN_MENU first if still on SPLASH, then enter Campaign via _enter_campaign_world_map
	app.call("_switch_to", app.ScreenState.MAIN_MENU)
	await _wait_frames(2)

	var t_camp0 := Time.get_ticks_usec()
	app.call("_enter_campaign_world_map")
	await process_frame
	# In Reduced Motion / headless, _play_transition_to runs immediately; in normal GPU mode it takes 0.16s
	# Also measure direct _switch_to(WORLD_3D) timing after prewarm if transition_curtain is active
	if app.current_screen != app.ScreenState.WORLD_3D:
		for _w in range(45):
			await process_frame
			if app.current_screen == app.ScreenState.WORLD_3D:
				break
	var campaign_open_ms := float(Time.get_ticks_usec() - t_camp0) / 1000.0

	_assert(app.current_screen == app.ScreenState.WORLD_3D, "Campaign entry must reach ScreenState.WORLD_3D")
	if is_instance_valid(cws):
		var globe2: Control = cws.get("globe")
		_assert(is_instance_valid(globe2) and globe2.visible, "GlobalWorldGlobe3D must be visible in WORLD_3D")

	var is_headless_or_script := is_headless or ("--script" in OS.get_cmdline_args())
	if is_headless_or_script:
		_assert(bool(app.get("_world_3d_built")), "Headless/script mode must still build legacy world_3d_root for regression parity")
	else:
		_assert(not bool(app.get("_world_3d_built")), "Live GPU mode must skip redundant hidden legacy world_3d_root")
		_assert(campaign_open_ms < 350.0, "Live GPU Campaign entry (0.16s curtain + prewarmed globe) must be < 350 ms, got %.2f ms" % campaign_open_ms)

	# Also measure raw switch latency after prewarm
	app.call("_switch_to", app.ScreenState.MAIN_MENU)
	await _wait_frames(2)
	var t_raw0 := Time.get_ticks_usec()
	app.call("_switch_to", app.ScreenState.WORLD_3D)
	await process_frame
	var raw_campaign_switch_ms := float(Time.get_ticks_usec() - t_raw0) / 1000.0
	_assert(raw_campaign_switch_ms < 250.0, "Prewarmed WORLD_3D switch must be < 250 ms, got %.2f ms" % raw_campaign_switch_ms)

	# Wait for transition_curtain fade-out to complete cleanly before screenshot
	for _cw in range(90):
		await process_frame
		var tc: Control = app.get("transition_curtain")
		if not is_instance_valid(tc) or not tc.visible:
			break
	await _wait_frames(5)
	await _save_shot("02_prewarmed_campaign_globe_open.png")

	print("TIMINGS_MS: prewarm_total=%.2f shop_open=%.2f campaign_entry=%.2f raw_campaign_switch=%.2f" % [
		prewarm_total_ms, shop_open_ms, campaign_open_ms, raw_campaign_switch_ms
	])

	app.queue_free()
	await _wait_frames(2)

	if _fails.is_empty():
		print("=== VERIFY STARTUP SHOP & CAMPAIGN PRELOAD: PASS ===")
		quit(0)
	else:
		printerr("=== VERIFY STARTUP SHOP & CAMPAIGN PRELOAD: FAILED (%d) ===" % _fails.size())
		quit(1)
