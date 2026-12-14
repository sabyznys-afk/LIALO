extends SceneTree
## OpenGL 3.3 Performance Release Profiler for LIALO (Jan 2027 Release Recovery).
## Launch WITHOUT --headless, WITH --rendering-driver opengl3 and isolated LIALO_TEST_PROFILE_DIR.

const Catalog := preload("res://scripts/lialo_catalog.gd")
const DeckBuilderScript := preload("res://scripts/ui/deck_builder_panel.gd")
const RegionalMapScript := preload("res://scripts/ui/regional_map_25d.gd")
const ComicPlayerScript := preload("res://scripts/ui/comic_cutscene_player.gd")
const MpNetworkScript := preload("res://scripts/mp/mp_network.gd")
const MpTableScript := preload("res://scripts/mp/mp_battle_table_3d.gd")

const OUT_JSON := "res://reports/performance_implementation/profile_release_results.json"


func _init() -> void:
	create_timer(150.0).timeout.connect(func():
		push_error("TIMEOUT: profile_performance_release.gd exceeded 150s")
		quit(124)
	)
	call_deferred("_run")


func _pct(sorted_vals: Array[float], q: float) -> float:
	if sorted_vals.is_empty():
		return 0.0
	var idx := clampi(int(floor(float(sorted_vals.size() - 1) * q)), 0, sorted_vals.size() - 1)
	return sorted_vals[idx]


func _measure_window(label: String, load_ms: float, warmup: int = 10, samples: int = 45) -> Dictionary:
	for _w in range(warmup):
		await RenderingServer.frame_post_draw

	var frame_ms: Array[float] = []
	frame_ms.resize(samples)
	var max_draw_calls := 0
	var max_objects := 0
	var max_nodes := 0

	var prev_us := Time.get_ticks_usec()
	for i in range(samples):
		await RenderingServer.frame_post_draw
		var now_us := Time.get_ticks_usec()
		frame_ms[i] = maxf(0.1, float(now_us - prev_us) / 1000.0)
		prev_us = now_us
		max_draw_calls = maxi(max_draw_calls, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
		max_objects = maxi(max_objects, int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)))
		max_nodes = maxi(max_nodes, int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)))

	var sum := 0.0
	for v in frame_ms:
		sum += v
	var avg_ms := sum / float(samples)
	var sorted := frame_ms.duplicate()
	sorted.sort()
	var med_ms := _pct(sorted, 0.50)
	var p95_ms := _pct(sorted, 0.95)
	var p99_ms := _pct(sorted, 0.99)
	var max_ms := float(sorted[sorted.size() - 1])
	var avg_fps := 1000.0 / maxf(0.1, avg_ms)
	var vram_mb := float(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)) / (1024.0 * 1024.0)
	var ram_mb := float(OS.get_static_memory_usage()) / (1024.0 * 1024.0)

	print("GPU_PROF [%s]: load=%.1fms | avg=%.1f FPS (%.2fms) | med=%.2fms | p95=%.2fms | p99=%.2fms | max=%.2fms | dc=%d | objs=%d | nodes=%d | VRAM=%.1fMB | RAM=%.1fMB" % [
		label, load_ms, avg_fps, avg_ms, med_ms, p95_ms, p99_ms, max_ms, max_draw_calls, max_objects, max_nodes, vram_mb, ram_mb
	])
	return {
		"label": label,
		"load_ms": snappedf(load_ms, 0.1),
		"avg_fps": snappedf(avg_fps, 0.1),
		"avg_ms": snappedf(avg_ms, 0.01),
		"median_ms": snappedf(med_ms, 0.01),
		"p95_ms": snappedf(p95_ms, 0.01),
		"p99_ms": snappedf(p99_ms, 0.01),
		"max_ms": snappedf(max_ms, 0.01),
		"draw_calls": max_draw_calls,
		"rendered_objects": max_objects,
		"active_nodes": max_nodes,
		"vram_mb": snappedf(vram_mb, 0.1),
		"ram_mb": snappedf(ram_mb, 0.1),
	}


func _measure_action(label: String, action_cb: Callable) -> Dictionary:
	await RenderingServer.frame_post_draw
	var t0 := Time.get_ticks_usec()
	action_cb.call()
	var sync_ms := float(Time.get_ticks_usec() - t0) / 1000.0
	var t1 := Time.get_ticks_usec()
	await RenderingServer.frame_post_draw
	var frame_ms := float(Time.get_ticks_usec() - t1) / 1000.0
	print("GPU_ACTION [%s]: sync=%.2fms | next_frame=%.2fms | total=%.2fms" % [label, sync_ms, frame_ms, sync_ms + frame_ms])
	return {
		"label": label,
		"sync_ms": snappedf(sync_ms, 0.01),
		"next_frame_ms": snappedf(frame_ms, 0.01),
		"total_ms": snappedf(sync_ms + frame_ms, 0.01),
	}


func _count_tree_breakdown(n: Node, out: Dictionary) -> void:
	out["nodes"] = int(out.get("nodes", 0)) + 1
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		if mi.is_visible_in_tree():
			out["mesh_instances"] = int(out.get("mesh_instances", 0)) + 1
			var surf_cnt := mi.mesh.get_surface_count() if mi.mesh != null else 0
			out["mesh_surfaces"] = int(out.get("mesh_surfaces", 0)) + surf_cnt
			if mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
				out["shadow_meshes"] = int(out.get("shadow_meshes", 0)) + 1
			var p_grp := _top_child_name(n)
			var g_map: Dictionary = out.get("_groups", {})
			g_map[p_grp] = int(g_map.get(p_grp, 0)) + maxi(1, surf_cnt)
			out["_groups"] = g_map
	elif n is MultiMeshInstance3D:
		var mm := n as MultiMeshInstance3D
		if mm.is_visible_in_tree():
			out["multimeshes"] = int(out.get("multimeshes", 0)) + 1
	elif n is Light3D:
		var l := n as Light3D
		if l.is_visible_in_tree():
			out["lights"] = int(out.get("lights", 0)) + 1
			var l_arr: Array = out.get("_light_names", [])
			l_arr.append(str(l.name) + "@" + (str(l.get_parent().name) if l.get_parent() else ""))
			out["_light_names"] = l_arr
			if l.shadow_enabled:
				out["shadow_lights"] = int(out.get("shadow_lights", 0)) + 1
	elif n is GPUParticles3D:
		if (n as GPUParticles3D).is_visible_in_tree():
			out["particles"] = int(out.get("particles", 0)) + 1
	for ch in n.get_children():
		_count_tree_breakdown(ch, out)


func _top_child_name(n: Node) -> String:
	var cur := n
	for _i in range(4):
		if cur.get_parent() == null:
			break
		if cur.get_parent().get_parent() == null:
			break
		if cur.get_parent().name in ["BattleTable3D", "DownpourRoot", "World3D"]:
			break
		cur = cur.get_parent()
	return str(cur.name) + ":" + str(n.name)


func _set_res(res: Vector2i) -> void:
	DisplayServer.window_set_size(res)
	root.size = res
	root.content_scale_size = res
	await process_frame
	await RenderingServer.frame_post_draw


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("profile_performance_release.gd must run with OpenGL 3.3 GPU window (omit --headless)")
		quit(2)
		return

	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0

	var hw := {
		"os": "%s %s" % [OS.get_name(), OS.get_version()],
		"cpu": OS.get_processor_name(),
		"threads": OS.get_processor_count(),
		"gpu": RenderingServer.get_video_adapter_name(),
		"vendor": RenderingServer.get_video_adapter_vendor(),
		"opengl": RenderingServer.get_video_adapter_api_version(),
		"godot": str(Engine.get_version_info().get("string", "4.7.2")),
	}
	var all_scenes: Array[Dictionary] = []
	var all_actions: Array[Dictionary] = []
	var diagnostics: Dictionary = {}

	for res in [Vector2i(1366, 768), Vector2i(1920, 1080)]:
		var tag := "%dx%d" % [res.x, res.y]
		await _set_res(res)

		# 1. Main Lobby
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
		var lobby_load := float(Time.get_ticks_usec() - t0) / 1000.0
		all_scenes.append(await _measure_window("MainLobby_" + tag, lobby_load, 12, 45))

		# 2. 3D World Map
		var t1 := Time.get_ticks_usec()
		app.call("_switch_to", app.ScreenState.WORLD_3D)
		await RenderingServer.frame_post_draw
		all_scenes.append(await _measure_window("WorldMap3D_" + tag, float(Time.get_ticks_usec() - t1) / 1000.0, 10, 45))
		if res.x == 1366:
			var wm_diag := {}
			_count_tree_breakdown(app.get("world_3d_root"), wm_diag)
			diagnostics["world_map"] = wm_diag

		# 3. Campaign Regions (hide world_3d_root via proper Region state transition)
		var prof: Dictionary = Catalog.get_default_profile()
		prof["gold"] = 300
		prof["tutorial_done"] = true
		prof["era_stage"] = {"antika": 3, "rim": 3, "stredovek": 3, "objavy": 3, "prohibicia": 3}
		app.set("run_profile", prof)
		var regions := ["antika", "rim", "stredovek", "objavy", "prohibicia"] if res.x == 1366 else ["antika", "objavy"]
		for reg_id in regions:
			var tr := Time.get_ticks_usec()
			app.call("_open_region_map", reg_id)
			await RenderingServer.frame_post_draw
			all_scenes.append(await _measure_window("Region_%s_%s" % [reg_id, tag], float(Time.get_ticks_usec() - tr) / 1000.0, 8, 30))

		# 4. Deck Builder
		app.call("_switch_to", app.ScreenState.MAIN_MENU)
		await process_frame
		var td := Time.get_ticks_usec()
		var db := DeckBuilderScript.new() as Control
		root.add_child(db)
		db.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		db.call("setup_builder", prof, "cs")
		await RenderingServer.frame_post_draw
		all_scenes.append(await _measure_window("DeckBuilder_" + tag, float(Time.get_ticks_usec() - td) / 1000.0, 8, 35))
		db.queue_free()
		await process_frame

		# 5. Comic Cutscene
		var tc := Time.get_ticks_usec()
		var comic := ComicPlayerScript.new() as Control
		root.add_child(comic)
		comic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		comic.call("play_scene", "COMIC_PROLOGUE_INTRO", "cs", false, false, false)
		await RenderingServer.frame_post_draw
		all_scenes.append(await _measure_window("Comic_Prologue_" + tag, float(Time.get_ticks_usec() - tc) / 1000.0, 8, 35))
		comic.queue_free()
		await process_frame

		# 6. Battle Table + Power VFX
		var tb := Time.get_ticks_usec()
		var era0: Dictionary = app.get("ERAS_DATA")[0]
		var deck0: Dictionary = app.get("PLAYER_DECKS")[0]
		var loadout0: Dictionary = app.call("_build_roguelite_loadout_for_era", era0, false, 1)
		loadout0["profile"] = prof.duplicate(true)
		var bt = app.get("battle_3d")
		bt.call("apply_options", {"language": "cs", "high_fx": true, "shadow_quality": 2, "game_pace": "fast", "turn_timer_sec": 0})
		bt.call("start_3d_battle", era0, deck0, false, loadout0)
		app.call("_switch_to", app.ScreenState.MATCH_3D)
		await RenderingServer.frame_post_draw
		all_scenes.append(await _measure_window("Battle_Idle_" + tag, float(Time.get_ticks_usec() - tb) / 1000.0, 12, 45))
		if res.x == 1366:
			var bt_diag := {}
			_count_tree_breakdown(bt, bt_diag)
			diagnostics["battle"] = bt_diag

		all_actions.append(await _measure_action("Battle_RefreshHand_FastPath_" + tag, func(): bt.call("_rebuild_all_3d_hands")))
		all_actions.append(await _measure_action("Battle_StructuralRebuildHands_" + tag, func():
			bt.set("_last_hand_struct_sig", "__force_rebuild__")
			bt.call("_rebuild_all_3d_hands")
		))
		all_actions.append(await _measure_action("Battle_SortHand_" + tag, func(): bt.call("_sort_player_hand", "suit")))
		all_actions.append(await _measure_action("Battle_PowerVFX_Storm_1st_" + tag, func():
			var vfx_cards: Array[Dictionary] = [{"deck_key": "SPEC_STORM", "rank": "★", "suit": "GULA", "power_id": "SPEC_STORM", "edition": "MAGE"}]
			bt.call("_spawn_signature_play_vfx", vfx_cards, Vector3(0.0, 0.85, 0.0), 2, false)
		))
		all_scenes.append(await _measure_window("Battle_DuringVFX_" + tag, 0.0, 2, 35))
		all_actions.append(await _measure_action("Battle_PowerVFX_Storm_Warm_" + tag, func():
			var vfx_cards: Array[Dictionary] = [{"deck_key": "SPEC_STORM", "rank": "★", "suit": "GULA", "power_id": "SPEC_STORM", "edition": "MAGE"}]
			bt.call("_spawn_signature_play_vfx", vfx_cards, Vector3(0.0, 0.85, 0.0), 2, false)
		))

		# Peddler Shop modal
		var ts := Time.get_ticks_usec()
		app.call("_open_shop_modal", false)
		await RenderingServer.frame_post_draw
		all_scenes.append(await _measure_window("PeddlerShop_" + tag, float(Time.get_ticks_usec() - ts) / 1000.0, 8, 35))
		app.call("_close_peddler_stall")
		await process_frame

		app.queue_free()
		await process_frame
		await process_frame

		# 7. Multiplayer Arena
		var tm := Time.get_ticks_usec()
		var mp_net := MpNetworkScript.new()
		root.add_child(mp_net)
		mp_net.call("host_room", 24794, "AuditHost", {})
		mp_net.call("add_test_bot")
		mp_net.call("add_test_bot")
		mp_net.call("add_test_bot")
		mp_net.call("start_match")
		var mp_table := MpTableScript.new()
		mp_table.call("configure", mp_net, true, 0)
		root.add_child(mp_table)
		await RenderingServer.frame_post_draw
		all_scenes.append(await _measure_window("MP_Arena_4P_" + tag, float(Time.get_ticks_usec() - tm) / 1000.0, 10, 40))
		if res.x == 1366:
			var mp_diag := {}
			_count_tree_breakdown(mp_table, mp_diag)
			diagnostics["mp_arena"] = mp_diag
		mp_net.call("leave_room", false)
		mp_table.queue_free()
		mp_net.queue_free()
		await process_frame
		await process_frame

	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var out := {
		"hardware": hw,
		"scenes": all_scenes,
		"actions": all_actions,
		"diagnostics": diagnostics,
		"exit_orphan_nodes": orphans,
	}
	var abs_out := ProjectSettings.globalize_path(OUT_JSON)
	DirAccess.make_dir_recursive_absolute(abs_out.get_base_dir())
	var f := FileAccess.open(abs_out, FileAccess.WRITE)
	f.store_string(JSON.stringify(out, "  "))
	f.close()
	print("DIAGNOSTICS=" + JSON.stringify(diagnostics))
	print("PROFILE_RELEASE_DONE orphans=%d out=%s" % [orphans, abs_out])
	quit(0)
