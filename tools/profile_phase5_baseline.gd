extends SceneTree
## Comprehensive OpenGL 3.3 Performance Baseline & Comparison Profiler for LIALO Phase 5.
## Must run WITH GPU window (--rendering-driver opengl3, NO --headless) and isolated LIALO_TEST_PROFILE_DIR.
## Env vars:
##   LIALO_PROF_OUT            (default: res://reports/phase5_perf/baseline_before.json)
##   LIALO_PROF_PRESET         (optional: low | medium | high | ultra)
##   LIALO_PROF_INCLUDE_ARENAS (default: 1 — set 0 to skip arena-switch passes)
##   LIALO_PROF_SAMPLES        (default: 40)

const MainScene := preload("res://scenes/main.tscn")
const Catalog := preload("res://scripts/lialo_catalog.gd")
const ComicPlayerScript := preload("res://scripts/ui/comic_cutscene_player.gd")
const GraphicsQuality := preload("res://scripts/core/graphics_quality.gd")

const DEFAULT_OUT := "res://reports/phase5_perf/baseline_before.json"
const RES := Vector2i(1920, 1080)

var _sample_count: int = 40
var _include_arenas: bool = true
var _preset_override: String = ""
var _out_path: String = DEFAULT_OUT


func _init() -> void:
	create_timer(180.0).timeout.connect(func() -> void:
		push_error("TIMEOUT: profile_phase5_baseline.gd exceeded 180s")
		quit(124)
	)
	var env_out := OS.get_environment("LIALO_PROF_OUT")
	if env_out != "":
		_out_path = env_out
	_preset_override = OS.get_environment("LIALO_PROF_PRESET").strip_edges().to_lower()
	var env_ar := OS.get_environment("LIALO_PROF_INCLUDE_ARENAS")
	if env_ar == "0":
		_include_arenas = false
	var env_samp := OS.get_environment("LIALO_PROF_SAMPLES")
	if env_samp.is_valid_int():
		_sample_count = clampi(int(env_samp), 10, 120)
	call_deferred("_run")


func _pct(sorted_vals: Array[float], q: float) -> float:
	if sorted_vals.is_empty():
		return 0.0
	var idx := clampi(int(floor(float(sorted_vals.size() - 1) * q)), 0, sorted_vals.size() - 1)
	return sorted_vals[idx]


func _measure_window(label: String, load_ms: float = 0.0, warmup: int = 8, samples: int = -1, tick_cb: Callable = Callable()) -> Dictionary:
	var n := _sample_count if samples <= 0 else samples
	for w in range(warmup):
		if tick_cb.is_valid():
			tick_cb.call(float(w) / float(maxi(1, warmup)), true)
		await RenderingServer.frame_post_draw

	var frame_ms: Array[float] = []
	frame_ms.resize(n)
	var cpu_ms_acc := 0.0
	var phys_ms_acc := 0.0
	var max_dc := 0
	var max_objs := 0
	var max_prims := 0
	var max_nodes := 0

	var prev_us := Time.get_ticks_usec()
	for i in range(n):
		if tick_cb.is_valid():
			tick_cb.call(float(i) / float(maxi(1, n - 1)), false)
		await RenderingServer.frame_post_draw
		var now_us := Time.get_ticks_usec()
		frame_ms[i] = maxf(0.05, float(now_us - prev_us) / 1000.0)
		prev_us = now_us
		cpu_ms_acc += float(Performance.get_monitor(Performance.TIME_PROCESS)) * 1000.0
		phys_ms_acc += float(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)) * 1000.0
		max_dc = maxi(max_dc, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
		max_objs = maxi(max_objs, int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)))
		max_prims = maxi(max_prims, int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
		max_nodes = maxi(max_nodes, int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)))

	var sum := 0.0
	for v in frame_ms:
		sum += v
	var avg_ms := sum / float(maxi(1, n))
	var sorted := frame_ms.duplicate()
	sorted.sort()
	var med_ms := _pct(sorted, 0.50)
	var p95_ms := _pct(sorted, 0.95)
	var max_ms := float(sorted[sorted.size() - 1])
	var avg_fps := 1000.0 / maxf(0.05, avg_ms)
	var vram_mb := float(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)) / (1024.0 * 1024.0)
	var tex_mem_mb := float(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)) / (1024.0 * 1024.0)
	var ram_mb := float(OS.get_static_memory_usage()) / (1024.0 * 1024.0)

	print("P5_PROF [%s]: load=%.1fms | fps=%.1f | avg=%.2fms p50=%.2fms p95=%.2fms max=%.2fms | cpu=%.2fms phys=%.2fms | dc=%d objs=%d prims=%d | vram=%.1fMB tex=%.1fMB ram=%.1fMB" % [
		label, load_ms, avg_fps, avg_ms, med_ms, p95_ms, max_ms,
		cpu_ms_acc / float(n), phys_ms_acc / float(n),
		max_dc, max_objs, max_prims, vram_mb, tex_mem_mb, ram_mb
	])
	return {
		"label": label,
		"load_ms": snappedf(load_ms, 0.1),
		"avg_fps": snappedf(avg_fps, 0.1),
		"avg_ms": snappedf(avg_ms, 0.01),
		"p50_ms": snappedf(med_ms, 0.01),
		"p95_ms": snappedf(p95_ms, 0.01),
		"max_ms": snappedf(max_ms, 0.01),
		"cpu_process_ms": snappedf(cpu_ms_acc / float(n), 0.01),
		"physics_ms": snappedf(phys_ms_acc / float(n), 0.01),
		"draw_calls": max_dc,
		"objects": max_objs,
		"primitives": max_prims,
		"nodes": max_nodes,
		"vram_mb": snappedf(vram_mb, 0.1),
		"tex_mem_mb": snappedf(tex_mem_mb, 0.1),
		"ram_mb": snappedf(ram_mb, 0.1),
	}


func _count_tree(n: Node, out: Dictionary) -> void:
	if n == null:
		return
	out["nodes"] = int(out.get("nodes", 0)) + 1
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		if mi.is_visible_in_tree():
			out["mesh_instances"] = int(out.get("mesh_instances", 0)) + 1
			var sc := mi.mesh.get_surface_count() if mi.mesh != null else 0
			out["mesh_surfaces"] = int(out.get("mesh_surfaces", 0)) + sc
			if mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
				out["shadow_meshes"] = int(out.get("shadow_meshes", 0)) + 1
			var mat := mi.material_override if mi.material_override != null else (mi.get_active_material(0) if mi.mesh != null and sc > 0 else null)
			if mat is BaseMaterial3D and (mat as BaseMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
				out["transparent_meshes"] = int(out.get("transparent_meshes", 0)) + 1
			elif mat is ShaderMaterial:
				out["shader_meshes"] = int(out.get("shader_meshes", 0)) + 1
	elif n is MultiMeshInstance3D:
		var mmi := n as MultiMeshInstance3D
		if mmi.is_visible_in_tree():
			out["multimeshes"] = int(out.get("multimeshes", 0)) + 1
			var ic := mmi.multimesh.instance_count if mmi.multimesh != null else 0
			out["multimesh_instances"] = int(out.get("multimesh_instances", 0)) + ic
	elif n is Light3D:
		var l := n as Light3D
		if l.is_visible_in_tree():
			out["lights"] = int(out.get("lights", 0)) + 1
			if l.shadow_enabled:
				out["shadow_lights"] = int(out.get("shadow_lights", 0)) + 1
			var lnames: Array = out.get("light_names", [])
			lnames.append("%s(%s)" % [l.name, l.get_class()])
			out["light_names"] = lnames
	elif n is GPUParticles3D:
		var gp := n as GPUParticles3D
		if gp.is_visible_in_tree() and gp.emitting:
			out["particles"] = int(out.get("particles", 0)) + 1
			out["particle_amount"] = int(out.get("particle_amount", 0)) + gp.amount
	for ch in n.get_children():
		_count_tree(ch, out)


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("profile_phase5_baseline.gd requires OpenGL 3.3 window (omit --headless)")
		quit(2)
		return

	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(RES)
	root.size = RES
	root.content_scale_size = RES
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	for _i in range(4):
		await RenderingServer.frame_post_draw

	var hw := {
		"os": "%s %s" % [OS.get_name(), OS.get_version()],
		"cpu": OS.get_processor_name(),
		"threads": OS.get_processor_count(),
		"gpu": RenderingServer.get_video_adapter_name(),
		"vendor": RenderingServer.get_video_adapter_vendor(),
		"opengl": RenderingServer.get_video_adapter_api_version(),
		"godot": str(Engine.get_version_info().get("string", "4.7.2")),
		"resolution": "%dx%d" % [RES.x, RES.y],
		"vsync": "disabled_for_benchmark",
		"preset_override": _preset_override,
	}

	var results: Array[Dictionary] = []
	var transitions: Array[Dictionary] = []
	var diagnostics: Dictionary = {}

	# 1. Startup to Lobby
	var t_boot0 := Time.get_ticks_usec()
	var app := MainScene.instantiate()
	root.add_child(app)
	await process_frame
	await process_frame
	var opts: Dictionary = app.get("game_options")
	opts["alpha_welcome_seen_v02"] = true
	opts["language"] = "en"
	opts["vsync"] = false
	opts["fps_cap"] = 0
	if _preset_override != "":
		GraphicsQuality.apply_preset(root, opts, _preset_override)
		if app.has_method("_apply_graphics_quality_all"):
			app.call("_apply_graphics_quality_all")
	app.set("game_options", opts)
	if is_instance_valid(app.get("splash_intro_node")):
		app.get("splash_intro_node").call("skip_intro")
	app.set("splash_skipped", true)
	app.call("_switch_to", app.ScreenState.MAIN_MENU)
	app.call("_refresh_options_ui", true)
	await RenderingServer.frame_post_draw
	var startup_ms := float(Time.get_ticks_usec() - t_boot0) / 1000.0
	results.append(await _measure_window("Lobby", startup_ms, 10, _sample_count))

	# Profile setup (isolated dev unlock simulation via in-memory profile)
	var prof: Dictionary = Catalog.get_default_profile()
	prof["tutorial_done"] = true
	prof["unlocked_eras"] = ["pravek_ua", "antika", "rim", "stredovek", "objavy", "prohibicia"]
	prof["era_encounter_idx"] = {"pravek_ua": 4, "antika": 4, "rim": 4, "stredovek": 3, "objavy": 3, "prohibicia": 3}
	app.set("run_profile", prof)
	app.set("first_battle_tutorial_done", true)

	# 2. Opening Comic (COMIC_GLOBAL_OPENING)
	var t_c0 := Time.get_ticks_usec()
	var comic := ComicPlayerScript.new() as Control
	root.add_child(comic)
	comic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	comic.call("play_scene", "COMIC_GLOBAL_OPENING", "en", false, false, false)
	await RenderingServer.frame_post_draw
	var comic_load := float(Time.get_ticks_usec() - t_c0) / 1000.0
	results.append(await _measure_window("OpeningComic_P1", comic_load, 6, 30))
	while int(comic.get("_panel_idx")) < 3:
		comic.call("_reveal_next_panel")
	results.append(await _measure_window("OpeningComic_P4_FX", 0.0, 4, 25))
	while int(comic.get("_panel_idx")) < 4:
		comic.call("_reveal_next_panel")
	results.append(await _measure_window("OpeningComic_P5_SkyFX", 0.0, 4, 25))
	comic.call("stop_scene")
	comic.queue_free()
	await RenderingServer.frame_post_draw

	# 3. 3D Globe
	var t_g0 := Time.get_ticks_usec()
	app.call("_switch_to", app.ScreenState.WORLD_3D)
	await RenderingServer.frame_post_draw
	var globe_load := float(Time.get_ticks_usec() - t_g0) / 1000.0
	results.append(await _measure_window("Globe_3D", globe_load, 10, _sample_count))
	var cws = app.get("_campaign_world_system_inst")
	if is_instance_valid(cws) and is_instance_valid(cws.globe):
		var gd := {}
		_count_tree(cws.globe, gd)
		diagnostics["globe"] = gd

	# 4. Campaign Maps (pravek_ua, antika, rim) + pan/zoom
	var reg_map = app.get("regional_map_25d")
	for era_id in ["pravek_ua", "antika", "rim"]:
		var tr0 := Time.get_ticks_usec()
		app.call("_open_region_map", era_id)
		var max_frame_stall := 0.0
		var prev_us := Time.get_ticks_usec()
		var staged_frames := 0
		await RenderingServer.frame_post_draw
		var diorama = reg_map.get("_env_diorama") if is_instance_valid(reg_map) else null
		if is_instance_valid(diorama) and diorama.has_method("is_staged_build_complete"):
			for _f in range(60):
				if bool(diorama.call("is_staged_build_complete")):
					break
				var now_us := Time.get_ticks_usec()
				max_frame_stall = maxf(max_frame_stall, float(now_us - prev_us) / 1000.0)
				prev_us = now_us
				staged_frames += 1
				await RenderingServer.frame_post_draw
		var r_load_ms := float(Time.get_ticks_usec() - tr0) / 1000.0
		transitions.append({
			"label": "GlobeOrMap_to_" + era_id,
			"total_ms": snappedf(r_load_ms, 0.1),
			"max_stall_ms": snappedf(max_frame_stall, 0.1),
			"staged_frames": staged_frames,
		})
		results.append(await _measure_window("Region_%s_steady" % era_id, r_load_ms, 8, _sample_count))
		if is_instance_valid(diorama):
			var rd := {}
			_count_tree(diorama, rd)
			diagnostics["region_" + era_id] = rd
			var pan_cb := func(frac: float, is_warm: bool) -> void:
				if is_warm:
					return
				var z := lerpf(0.36, 1.05, 0.5 - 0.5 * cos(frac * TAU))
				var p := Vector2(sin(frac * TAU) * 10.0, cos(frac * TAU) * 5.0)
				if diorama.has_method("set_camera_zoom"):
					diorama.call("set_camera_zoom", z, false)
				if diorama.has_method("set_camera_pan"):
					diorama.call("set_camera_pan", p, false)
			results.append(await _measure_window("Region_%s_panzoom" % era_id, 0.0, 4, 30, pan_cb))
			if diorama.has_method("reset_camera"):
				diorama.call("reset_camera", true)

	# 5. Region -> Battle Transition + Battle across eras
	var t_bt0 := Time.get_ticks_usec()
	var bt = app.call("_ensure_battle_3d")
	var eras_data: Array = app.get("ERAS_DATA")
	var decks: Array = app.get("PLAYER_DECKS")
	var era_map := {}
	for e in eras_data:
		era_map[str((e as Dictionary).get("id", ""))] = e
	var battle_eras := ["pravek_ua", "antika", "rim"] if _include_arenas else ["antika"]
	var first_bt := true
	for b_era_id in battle_eras:
		var era_d: Dictionary = era_map.get(b_era_id, eras_data[0])
		var tb := Time.get_ticks_usec() if not first_bt else t_bt0
		var loadout: Dictionary = app.call("_build_roguelite_loadout_for_era", era_d, false, 1)
		loadout["profile"] = prof.duplicate(true)
		bt.call("apply_options", opts)
		bt.call("start_3d_battle", era_d, decks[0], false, loadout)
		app.call("_switch_to", app.ScreenState.MATCH_3D)
		await RenderingServer.frame_post_draw
		var b_load := float(Time.get_ticks_usec() - tb) / 1000.0
		if first_bt:
			transitions.append({
				"label": "Region_to_Battle_sync_cold",
				"total_ms": snappedf(b_load, 0.1),
			})
			first_bt = false
		results.append(await _measure_window("Battle_%s" % b_era_id, b_load, 10, _sample_count))
		var bd := {}
		_count_tree(bt, bd)
		diagnostics["battle_" + b_era_id] = bd

	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var out := {
		"timestamp": Time.get_datetime_string_from_system(true),
		"hardware": hw,
		"scenes": results,
		"transitions": transitions,
		"diagnostics": diagnostics,
		"orphans": orphans,
	}
	var abs_out := ProjectSettings.globalize_path(_out_path)
	DirAccess.make_dir_recursive_absolute(abs_out.get_base_dir())
	var f := FileAccess.open(abs_out, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(out, "  "))
		f.close()
	print("P5_PROFILE_DONE out=%s orphans=%d" % [abs_out, orphans])
	app.queue_free()
	await process_frame
	quit(0)
