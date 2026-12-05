extends SceneTree

const REPORT_PATH := "res://docs/press_kit/BENCHMARK_GPU_REPORT.md"

const Catalog := preload("res://scripts/lialo_catalog.gd")
const LobbyOptionsScript := preload("res://scripts/lobby_options_3d.gd")
const DeckBuilderScript := preload("res://scripts/ui/deck_builder_panel.gd")
const MpLobbyScript := preload("res://scripts/mp/mp_lobby_overlay.gd")
const MpNetworkScript := preload("res://scripts/mp/mp_network.gd")
const MpTableScript := preload("res://scripts/mp/mp_battle_table_3d.gd")


func _init() -> void:
	create_timer(110.0).timeout.connect(func():
		push_error("TIMEOUT: benchmark_gpu_fps.gd exceeded 110s")
		quit(124)
	)
	call_deferred("_run")


func _percentile_sorted(sorted_vals: Array[float], q: float) -> float:
	if sorted_vals.is_empty():
		return 0.0
	var idx := clampi(int(floor(float(sorted_vals.size() - 1) * q)), 0, sorted_vals.size() - 1)
	return sorted_vals[idx]


func _measure_scene(label: String, load_ms: float, warmup_frames: int = 18, sample_frames: int = 90) -> Dictionary:
	for _w in range(warmup_frames):
		await RenderingServer.frame_post_draw

	var frame_us: Array[float] = []
	frame_us.resize(sample_frames)
	var prev_us := Time.get_ticks_usec()
	for i in range(sample_frames):
		await RenderingServer.frame_post_draw
		var now_us := Time.get_ticks_usec()
		frame_us[i] = maxf(100.0, float(now_us - prev_us))
		prev_us = now_us

	var sum_us := 0.0
	for v in frame_us:
		sum_us += v
	var avg_us := sum_us / float(frame_us.size())
	var avg_ms := avg_us / 1000.0
	var avg_fps := 1000000.0 / avg_us

	var sorted_us := frame_us.duplicate()
	sorted_us.sort()
	var p95_us := _percentile_sorted(sorted_us, 0.95)
	var p99_us := _percentile_sorted(sorted_us, 0.99)
	var p5_low_fps := 1000000.0 / maxf(100.0, p95_us)
	var p1_low_fps := 1000000.0 / maxf(100.0, p99_us)

	var vram_mb := float(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)) / (1024.0 * 1024.0)
	var ram_mb := float(OS.get_static_memory_usage()) / (1024.0 * 1024.0)

	print("BENCH_GPU [%s]: load=%.1fms | avg=%.1f FPS (%.2fms) | 5%%Low=%.1f FPS | 1%%Low=%.1f FPS | VRAM=%.1f MB | RAM=%.1f MB" % [
		label, load_ms, avg_fps, avg_ms, p5_low_fps, p1_low_fps, vram_mb, ram_mb
	])
	return {
		"label": label,
		"load_ms": load_ms,
		"avg_fps": avg_fps,
		"avg_ms": avg_ms,
		"p5_low_fps": p5_low_fps,
		"p1_low_fps": p1_low_fps,
		"vram_mb": vram_mb,
		"ram_mb": ram_mb,
	}


func _audit_ultrawide_panel(label: String, ui_node: Control, vp_size: Vector2i, post_mount_cb: Callable = Callable()) -> Dictionary:
	var svc := SubViewportContainer.new()
	svc.stretch = false
	svc.size = Vector2(float(vp_size.x), float(vp_size.y))
	var svp := SubViewport.new()
	svp.size = vp_size
	svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svc.add_child(svp)
	svp.add_child(ui_node)
	root.add_child(svc)

	ui_node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if post_mount_cb.is_valid():
		post_mount_cb.call(ui_node)
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw

	var issues: Array[String] = []
	var root_r := ui_node.get_global_rect()
	if is_nan(root_r.size.x) or is_nan(root_r.size.y) or root_r.size.x < float(vp_size.x) - 2.0 or root_r.size.y < float(vp_size.y) - 2.0:
		issues.append("root rect collapsed/mismatch: %s" % str(root_r))

	var checked := 0
	var stack: Array[Node] = [ui_node]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is ScrollContainer:
			var sc := cur as ScrollContainer
			if sc.visible:
				var sr := sc.get_global_rect()
				if sr.position.x < -4.0 or sr.position.y < -4.0 or sr.end.x > float(vp_size.x) + 4.0 or sr.end.y > float(vp_size.y) + 4.0:
					issues.append("ScrollContainer out of 3440x1440 bounds (%s): %s" % [sc.name, str(sr)])
		if cur is Control:
			var c := cur as Control
			if c.visible and (c is PanelContainer or c is Panel):
				var gr := c.get_global_rect()
				var in_scroll := false
				var anc := c.get_parent()
				while anc != null and anc != ui_node:
					if anc is ScrollContainer:
						in_scroll = true
						break
					anc = anc.get_parent()
				checked += 1
				if is_nan(gr.position.x) or is_nan(gr.position.y) or is_nan(gr.size.x) or is_nan(gr.size.y):
					issues.append("NaN rect on %s" % c.name)
				elif gr.size.x <= 0.0 or gr.size.y <= 0.0:
					issues.append("Non-positive rect on %s: %s" % [c.name, str(gr)])
				elif gr.position.x < -4.0 or gr.end.x > float(vp_size.x) + 4.0 or (not in_scroll and (gr.position.y < -4.0 or gr.end.y > float(vp_size.y) + 4.0)):
					issues.append("Panel out of 3440x1440 bounds (%s): %s" % [c.name, str(gr)])
		for ch in cur.get_children():
			stack.append(ch)

	svc.queue_free()
	await process_frame
	await process_frame

	var passed := issues.is_empty() and checked >= 1
	print("ULTRAWIDE_3440x1440 [%s]: checked=%d panels | passed=%s | issues=%s" % [label, checked, str(passed), str(issues)])
	return {"label": label, "checked": checked, "passed": passed, "issues": issues}


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("benchmark_gpu_fps.gd must run with real OpenGL 3.3 GPU window (omit --headless)")
		quit(2)
		return

	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	root.size = Vector2i(1920, 1080)
	root.content_scale_size = Vector2i(1920, 1080)
	await process_frame
	await RenderingServer.frame_post_draw

	var win_actual := DisplayServer.window_get_size()
	var gpu_name := RenderingServer.get_video_adapter_name()
	var gpu_vendor := RenderingServer.get_video_adapter_vendor()
	var gpu_api := RenderingServer.get_video_adapter_api_version()
	var cpu_name := OS.get_processor_name()
	var cpu_cores := OS.get_processor_count()
	var os_str := "%s %s" % [OS.get_name(), OS.get_version()]
	var godot_ver := str(Engine.get_version_info().get("string", "4.7.2"))

	print("=== LIALO v0.3.0 REAL OPENGL 3.3 GPU FPS BENCHMARK ===")
	print("HW: %s | %s (%d threads) | %s (%s, OpenGL %s) | Target=1920x1080 (Window=%dx%d)" % [
		os_str, cpu_name, cpu_cores, gpu_name, gpu_vendor, gpu_api, win_actual.x, win_actual.y
	])

	var results: Array[Dictionary] = []

	# 1. Main Lobby (3D Table + Lighting + Menu)
	var t0 := Time.get_ticks_usec()
	var main_ps := load("res://scenes/main.tscn") as PackedScene
	var app := main_ps.instantiate()
	root.add_child(app)
	await process_frame
	await process_frame
	var opts: Dictionary = app.get("game_options")
	opts["alpha_welcome_seen_v02"] = true
	opts["language"] = "cs"
	app.set("game_options", opts)
	if is_instance_valid(app.get("splash_intro_node")):
		app.get("splash_intro_node").call("skip_intro")
	app.call("_switch_to", app.ScreenState.MAIN_MENU)
	app.call("_refresh_options_ui", true)
	await RenderingServer.frame_post_draw
	var load1_ms := float(Time.get_ticks_usec() - t0) / 1000.0
	results.append(await _measure_scene("1. Main Lobby (3D Table + Lighting + Menu)", load1_ms, 20, 90))

	# 2. 3D World Map + 2.5D Regional Map
	var t1 := Time.get_ticks_usec()
	app.call("_switch_to", app.ScreenState.WORLD_3D)
	await RenderingServer.frame_post_draw
	var load2a_ms := float(Time.get_ticks_usec() - t1) / 1000.0
	var res_w3d := await _measure_scene("2a. 3D World Map (Chronicle Atlas)", load2a_ms, 15, 60)

	var t2 := Time.get_ticks_usec()
	var reg_map := load("res://scripts/ui/regional_map_25d.gd").new() as Control
	root.add_child(reg_map)
	reg_map.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var prof: Dictionary = Catalog.get_default_profile()
	prof["era_stage"] = {"antika": 2}
	prof["city_stars"] = {"antika_0": [true, true, true], "antika_1": [true, true, false]}
	reg_map.call("open_region", "antika", prof, "cs")
	await RenderingServer.frame_post_draw
	var load2b_ms := float(Time.get_ticks_usec() - t2) / 1000.0
	var res_reg := await _measure_scene("2b. 2.5D Regional Map (Egypt & Greece)", load2b_ms, 15, 60)
	reg_map.call("close_region")
	reg_map.queue_free()
	await process_frame

	results.append({
		"label": "2. 3D World Map + 2.5D Regional Map",
		"load_ms": (load2a_ms + load2b_ms) * 0.5,
		"avg_fps": (float(res_w3d["avg_fps"]) + float(res_reg["avg_fps"])) * 0.5,
		"avg_ms": (float(res_w3d["avg_ms"]) + float(res_reg["avg_ms"])) * 0.5,
		"p5_low_fps": minf(float(res_w3d["p5_low_fps"]), float(res_reg["p5_low_fps"])),
		"p1_low_fps": minf(float(res_w3d["p1_low_fps"]), float(res_reg["p1_low_fps"])),
		"vram_mb": maxf(float(res_w3d["vram_mb"]), float(res_reg["vram_mb"])),
		"ram_mb": maxf(float(res_w3d["ram_mb"]), float(res_reg["ram_mb"])),
	})

	# 3. Active Battle + Power Card 3D VFX Showcase
	var t3 := Time.get_ticks_usec()
	var full_prof := prof.duplicate(true)
	full_prof["gold"] = 200
	full_prof["tutorial_done"] = true
	full_prof["era_hints_seen"] = {"antika": true}
	var era0: Dictionary = app.get("ERAS_DATA")[0]
	var deck0: Dictionary = app.get("PLAYER_DECKS")[0]
	var loadout0: Dictionary = app.call("_build_roguelite_loadout_for_era", era0, false, 1)
	loadout0["profile"] = full_prof
	var bt = app.get("battle_3d")
	bt.call("apply_options", {"language": "cs", "high_fx": true, "shadow_quality": 2, "game_pace": "fast", "turn_timer_sec": 0})
	bt.call("start_3d_battle", era0, deck0, false, loadout0)
	app.call("_switch_to", app.ScreenState.MATCH_3D)
	await process_frame
	var vfx_cards: Array[Dictionary] = [{
		"deck_key": "SPEC_STORM",
		"rank": "★",
		"suit": "GULA",
		"power_id": "SPEC_STORM",
		"edition": "MAGE",
	}]
	bt.call("_spawn_signature_play_vfx", vfx_cards, Vector3(0.0, 0.85, 0.0), 2, false)
	await RenderingServer.frame_post_draw
	var load3_ms := float(Time.get_ticks_usec() - t3) / 1000.0
	results.append(await _measure_scene("3. Active Battle + Power Card 3D VFX", load3_ms, 18, 90))

	app.queue_free()
	await process_frame
	await process_frame

	# 4. 4-Player Multiplayer Arena with 3 AI Bots
	var t4 := Time.get_ticks_usec()
	var mp_net := MpNetworkScript.new()
	root.add_child(mp_net)
	mp_net.call("host_room", 24791, "BenchHost", {})
	mp_net.call("add_test_bot")
	mp_net.call("add_test_bot")
	mp_net.call("add_test_bot")
	mp_net.call("start_match")
	var mp_table := MpTableScript.new()
	mp_table.call("configure", mp_net, true, 0)
	root.add_child(mp_table)
	await RenderingServer.frame_post_draw
	var load4_ms := float(Time.get_ticks_usec() - t4) / 1000.0
	results.append(await _measure_scene("4. 4-Player MP Tavern Arena (3 Bots)", load4_ms, 18, 90))

	mp_net.call("leave_room", false)
	mp_table.queue_free()
	mp_net.queue_free()
	await process_frame
	await process_frame

	# 5. Ultrawide 3440x1440 UI Anchoring Verification
	var uw_size := Vector2i(3440, 1440)
	var uw_results: Array[Dictionary] = []

	var opt_ui := LobbyOptionsScript.new() as Control
	uw_results.append(await _audit_ultrawide_panel("LobbyOptions3D", opt_ui, uw_size, func(n: Control):
		n.call("open_3d")
		n.set("_cam_open_blend", 1.0)
	))

	var db_ui := DeckBuilderScript.new() as Control
	uw_results.append(await _audit_ultrawide_panel("DeckBuilderPanel", db_ui, uw_size, func(n: Control):
		n.call("setup_builder", full_prof, "cs")
	))

	var mpl_ui := MpLobbyScript.new() as Control
	mpl_ui.call("configure", null)
	uw_results.append(await _audit_ultrawide_panel("MpLobbyOverlay", mpl_ui, uw_size))

	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))

	# Write Markdown Report
	var md: Array[String] = []
	md.append("# LIALO v0.3.0 — Real OpenGL 3.3 GPU FPS Benchmark & Ultrawide Audit\n")
	md.append("> Generated by `tools/benchmark_gpu_fps.gd` in live OpenGL 3.3 window mode (`VSync OFF`, `Engine.max_fps = 0`).\n")
	md.append("## 1. Test Hardware & Environment\n")
	md.append("| Parameter | Measured Value |")
	md.append("| :--- | :--- |")
	md.append("| **Operating System** | `%s` |" % os_str)
	md.append("| **CPU** | `%s` (%d logical threads) |" % [cpu_name, cpu_cores])
	md.append("| **GPU Adapter** | `%s` (%s) |" % [gpu_name, gpu_vendor])
	md.append("| **Graphics API / Engine** | OpenGL `%s` (`gl_compatibility`) • Godot `%s` |" % [gpu_api, godot_ver])
	md.append("| **Target Viewport / Window** | `1920×1080` (`root.content_scale_size = 1920×1080`, Window `=%dx%d`) |" % [win_actual.x, win_actual.y])
	md.append("| **Measurement Sample** | 18 warmup frames + 90 timed frames per scene (120 frames combined for Map) |\n")

	md.append("## 2. 4-Scene Real GPU Performance Results (`1920×1080`)\n")
	md.append("| Scene | Load Time | Avg FPS | Avg Frame | 5% Low FPS | 1% Low FPS | VRAM Used | Static RAM |")
	md.append("| :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |")
	for row in results:
		md.append("| **%s** | %.1f ms | **%.1f FPS** | %.2f ms | %.1f FPS | %.1f FPS | %.1f MB | %.1f MB |" % [
			str(row["label"]),
			float(row["load_ms"]),
			float(row["avg_fps"]),
			float(row["avg_ms"]),
			float(row["p5_low_fps"]),
			float(row["p1_low_fps"]),
			float(row["vram_mb"]),
			float(row["ram_mb"]),
		])
	md.append("")
	md.append("- *Sub-scene Map Breakdown:* **3D World Map** `%.1f FPS` (`1%% Low %.1f FPS`), **2.5D Regional Map** `%.1f FPS` (`1%% Low %.1f FPS`).\n" % [
		float(res_w3d["avg_fps"]), float(res_w3d["p1_low_fps"]), float(res_reg["avg_fps"]), float(res_reg["p1_low_fps"])
	])

	md.append("## 3. Ultrawide `3440×1440` UI Anchoring Audit\n")
	md.append("| UI Module | Containers Checked | Bounds & Layout Status |")
	md.append("| :--- | ---: | :--- |")
	var all_uw_ok := true
	for ur in uw_results:
		var ok := bool(ur["passed"])
		if not ok:
			all_uw_ok = false
		md.append("| `%s` | %d | %s |" % [str(ur["label"]), int(ur["checked"]), "PASS (0 clipping/NaN)" if ok else ("FAIL: " + str(ur["issues"]))])
	md.append("")
	md.append("- **Exit Orphan Node Count (`OBJECT_ORPHAN_NODE_COUNT`):** `%d`\n" % orphans)

	var abs_rep := ProjectSettings.globalize_path(REPORT_PATH)
	var f := FileAccess.open(abs_rep, FileAccess.WRITE)
	if f == null:
		push_error("Failed to write report: " + abs_rep)
		quit(1)
		return
	f.store_string("\n".join(md) + "\n")
	f.close()
	print("SAVED GPU BENCHMARK REPORT: %s" % abs_rep)

	var ok_all := all_uw_ok and results.size() == 4
	for row in results:
		if float(row["avg_fps"]) <= 0.0:
			ok_all = false
	if ok_all:
		print("BENCHMARK_GPU_FPS_ALL_PASSED")
		quit(0)
	else:
		push_error("BENCHMARK_GPU_FPS_FAILED")
		quit(1)
