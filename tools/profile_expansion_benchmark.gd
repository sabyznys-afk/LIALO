extends SceneTree
## Expansion OpenGL 3.3 Performance Benchmark & Diagnostics Suite (Stage F).
## Runs WITH GPU window (--rendering-driver opengl3, NO --headless) and isolated LIALO_TEST_PROFILE_DIR.
## Env vars:
##   LIALO_PROF_OUT     (default: res://reports/expansion_perf/after_run.json)
##   LIALO_PROF_PRESET  (default: high)
##   LIALO_PROF_SAMPLES (default: 40)
##   LIALO_PROF_GLOBE_BREAKDOWN (default: 1 — logs per-node triangle counts inside Globe_3D)
##   LIALO_PROF_SWITCH_CYCLES   (default: 5 — repeated arena/campaign switch memory drift check)

const MainScene := preload("res://scenes/main.tscn")
const Catalog := preload("res://scripts/lialo_catalog.gd")
const GraphicsQuality := preload("res://scripts/core/graphics_quality.gd")

const DEFAULT_OUT := "res://reports/expansion_perf/after_run.json"
const RES := Vector2i(1920, 1080)

var _sample_count: int = 40
var _preset_override: String = "high"
var _out_path: String = DEFAULT_OUT
var _globe_breakdown: bool = true
var _switch_cycles: int = 5


func _init() -> void:
	create_timer(240.0).timeout.connect(func() -> void:
		push_error("TIMEOUT: profile_expansion_benchmark.gd exceeded 240s")
		quit(124)
	)
	var env_out := OS.get_environment("LIALO_PROF_OUT")
	if env_out != "":
		_out_path = env_out
	var env_preset := OS.get_environment("LIALO_PROF_PRESET").strip_edges().to_lower()
	if env_preset != "":
		_preset_override = env_preset
	var env_samp := OS.get_environment("LIALO_PROF_SAMPLES")
	if env_samp.is_valid_int():
		_sample_count = clampi(int(env_samp), 10, 120)
	if OS.get_environment("LIALO_PROF_GLOBE_BREAKDOWN") == "0":
		_globe_breakdown = false
	var env_cyc := OS.get_environment("LIALO_PROF_SWITCH_CYCLES")
	if env_cyc.is_valid_int():
		_switch_cycles = clampi(int(env_cyc), 0, 12)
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

	print("EXP_PROF [%s]: load=%.1fms | fps=%.1f | avg=%.2fms p50=%.2fms p95=%.2fms max=%.2fms | dc=%d objs=%d prims=%d | vram=%.1fMB tex=%.1fMB ram=%.1fMB" % [
		label, load_ms, avg_fps, avg_ms, med_ms, p95_ms, max_ms,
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
		"draw_calls": max_dc,
		"objects": max_objs,
		"primitives": max_prims,
		"nodes": max_nodes,
		"vram_mb": snappedf(vram_mb, 0.1),
		"tex_mem_mb": snappedf(tex_mem_mb, 0.1),
		"ram_mb": snappedf(ram_mb, 0.1),
	}


func _mesh_tri_count(mesh: Mesh) -> int:
	if mesh == null:
		return 0
	var tris := 0
	for si in range(mesh.get_surface_count()):
		var arr := mesh.surface_get_arrays(si)
		if arr.size() <= Mesh.ARRAY_VERTEX:
			continue
		var idxs = arr[Mesh.ARRAY_INDEX] if arr.size() > Mesh.ARRAY_INDEX else null
		if idxs is PackedInt32Array and (idxs as PackedInt32Array).size() > 0:
			tris += (idxs as PackedInt32Array).size() / 3
		elif arr[Mesh.ARRAY_VERTEX] is PackedVector3Array:
			tris += (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
	return tris


func _collect_globe_breakdown(root_n: Node, out_rows: Array[Dictionary]) -> void:
	if root_n is MultiMeshInstance3D:
		var mmi := root_n as MultiMeshInstance3D
		if mmi.multimesh != null and mmi.multimesh.mesh != null:
			var mesh_tris := _mesh_tri_count(mmi.multimesh.mesh)
			var insts := mmi.multimesh.instance_count
			out_rows.append({
				"node": str(mmi.name),
				"type": "MultiMesh",
				"visible": mmi.is_visible_in_tree(),
				"shadow": mmi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
				"instances": insts,
				"mesh_tris": mesh_tris,
				"total_tris": mesh_tris * insts,
			})
	elif root_n is MeshInstance3D:
		var mi := root_n as MeshInstance3D
		if mi.mesh != null:
			var tris := _mesh_tri_count(mi.mesh)
			if tris >= 500:
				out_rows.append({
					"node": str(mi.name),
					"type": "Mesh",
					"visible": mi.is_visible_in_tree(),
					"shadow": mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
					"instances": 1,
					"mesh_tris": tris,
					"total_tris": tris,
				})
	for ch in root_n.get_children():
		_collect_globe_breakdown(ch, out_rows)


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
	for ch in n.get_children():
		_count_tree(ch, out)


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("profile_expansion_benchmark.gd requires OpenGL 3.3 window (omit --headless)")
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
		"opengl": RenderingServer.get_video_adapter_api_version(),
		"godot": str(Engine.get_version_info().get("string", "4.7.2")),
		"resolution": "%dx%d" % [RES.x, RES.y],
		"preset": _preset_override,
		"profile_dir": OS.get_environment("LIALO_TEST_PROFILE_DIR"),
	}

	var results: Array[Dictionary] = []
	var diagnostics: Dictionary = {}
	var globe_rows: Array[Dictionary] = []
	var switch_samples: Array[Dictionary] = []

	# 1. Boot -> Lobby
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
	var boot_ms := float(Time.get_ticks_usec() - t_boot0) / 1000.0
	results.append(await _measure_window("Lobby", boot_ms, 8, _sample_count))

	var prof: Dictionary = Catalog.get_default_profile()
	prof["tutorial_done"] = true
	prof["unlocked_eras"] = ["pravek_ua", "antika", "rim", "vikings", "stredovek", "objavy", "prohibicia"]
	prof["era_encounter_idx"] = {"pravek_ua": 4, "antika": 4, "rim": 4, "vikings": 2, "stredovek": 3, "objavy": 3, "prohibicia": 3}
	app.set("run_profile", prof)
	app.set("first_battle_tutorial_done", true)

	# 2. Globe_3D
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
		if _globe_breakdown:
			_collect_globe_breakdown(cws.globe, globe_rows)
			globe_rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
				return int(a["total_tris"]) > int(b["total_tris"])
			)
			print("GLOBE_BREAKDOWN_TOP12:")
			for ri in range(mini(12, globe_rows.size())):
				var row := globe_rows[ri]
				print("  %02d. %s (%s) vis=%s shd=%s inst=%d mesh_tris=%d total_tris=%d" % [
					ri + 1, row["node"], row["type"], str(row["visible"]), str(row["shadow"]),
					int(row["instances"]), int(row["mesh_tris"]), int(row["total_tris"])
				])

	# 3. Regions (pravek_ua, antika, rim, vikings)
	var reg_map = app.get("regional_map_25d")
	for era_id in ["pravek_ua", "antika", "rim", "vikings"]:
		var tr0 := Time.get_ticks_usec()
		app.call("_open_region_map", era_id)
		await RenderingServer.frame_post_draw
		var diorama = reg_map.get("_env_diorama") if is_instance_valid(reg_map) else null
		if is_instance_valid(diorama) and diorama.has_method("is_staged_build_complete"):
			for _f in range(60):
				if bool(diorama.call("is_staged_build_complete")):
					break
				await RenderingServer.frame_post_draw
		var r_load := float(Time.get_ticks_usec() - tr0) / 1000.0
		results.append(await _measure_window("Region_%s" % era_id, r_load, 8, _sample_count))
		if is_instance_valid(diorama):
			var rd := {}
			_count_tree(diorama, rd)
			diagnostics["region_" + era_id] = rd

	# 4. Battles across ALL 7 playable eras
	var bt = app.call("_ensure_battle_3d")
	var eras_data: Array = app.get("ERAS_DATA")
	var decks: Array = app.get("PLAYER_DECKS")
	var era_map := {}
	for e in eras_data:
		era_map[str((e as Dictionary).get("id", ""))] = e
	var battle_eras := ["pravek_ua", "antika", "rim", "vikings", "stredovek", "objavy", "prohibicia"]
	for b_era_id in battle_eras:
		var era_d: Dictionary = era_map.get(b_era_id, eras_data[0])
		var tb := Time.get_ticks_usec()
		var loadout: Dictionary = app.call("_build_roguelite_loadout_for_era", era_d, false, 1)
		loadout["profile"] = prof.duplicate(true)
		bt.call("apply_options", opts)
		bt.call("start_3d_battle", era_d, decks[0], false, loadout)
		app.call("_switch_to", app.ScreenState.MATCH_3D)
		await RenderingServer.frame_post_draw
		var b_load := float(Time.get_ticks_usec() - tb) / 1000.0
		results.append(await _measure_window("Battle_%s" % b_era_id, b_load, 8, _sample_count))
		var bd := {}
		_count_tree(bt, bd)
		diagnostics["battle_" + b_era_id] = bd

	# 5. Repeated arena/campaign switch memory drift test
	if _switch_cycles > 0:
		for cyc in range(_switch_cycles):
			var cyc_era: String = battle_eras[cyc % battle_eras.size()]
			var era_d: Dictionary = era_map.get(cyc_era, eras_data[0])
			var tc0 := Time.get_ticks_usec()
			var loadout: Dictionary = app.call("_build_roguelite_loadout_for_era", era_d, false, 1)
			loadout["profile"] = prof.duplicate(true)
			bt.call("start_3d_battle", era_d, decks[0], false, loadout)
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var sw_ms := float(Time.get_ticks_usec() - tc0) / 1000.0
			var ram_mb := float(OS.get_static_memory_usage()) / (1024.0 * 1024.0)
			var vram_mb := float(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)) / (1024.0 * 1024.0)
			var n_cnt := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
			var orph := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
			switch_samples.append({
				"cycle": cyc + 1,
				"era": cyc_era,
				"switch_ms": snappedf(sw_ms, 0.1),
				"ram_mb": snappedf(ram_mb, 0.1),
				"vram_mb": snappedf(vram_mb, 0.1),
				"nodes": n_cnt,
				"orphans": orph,
			})
			print("EXP_SWITCH [%d/%d %s]: %.1fms | ram=%.1fMB vram=%.1fMB nodes=%d orphans=%d" % [
				cyc + 1, _switch_cycles, cyc_era, sw_ms, ram_mb, vram_mb, n_cnt, orph
			])

	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var out := {
		"timestamp": Time.get_datetime_string_from_system(true),
		"hardware": hw,
		"scenes": results,
		"diagnostics": diagnostics,
		"globe_breakdown": globe_rows.slice(0, mini(25, globe_rows.size())),
		"switch_stress": switch_samples,
		"orphans": orphans,
	}
	var abs_out := ProjectSettings.globalize_path(_out_path)
	DirAccess.make_dir_recursive_absolute(abs_out.get_base_dir())
	var f := FileAccess.open(abs_out, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(out, "  "))
		f.close()
	print("EXP_PROFILE_DONE out=%s orphans=%d" % [abs_out, orphans])
	app.queue_free()
	await process_frame
	quit(0)
