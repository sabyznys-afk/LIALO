extends SceneTree
## LIALO Character Renaissance — Live OpenGL 3.3 BattleTable3D Capture & Performance Benchmark.
## Captures 1920x1080 and 1366x768 battle-table compositions, all 6 live animations
## (idle, thinking, attack, hit, victory, defeat), in-game close-ups, LOD0 vs LOD1
## parity, and isolates character-specific OpenGL 3.3 GPU/CPU cost from total scene cost.
##
## Run WITHOUT --headless using:
##   Godot_v4.7.2-stable_win64_console.exe --rendering-driver opengl3 --path D:\downpour-godot -s tools/character_renaissance/capture_ingame_comparison_gpu.gd

const OUT_RAW := "res://docs/character_renaissance/05_ingame_battle_table/raw"
const PERF_JSON := "res://docs/character_renaissance/06_performance_and_audit/godot_opengl3_perf_report.json"

const Catalog := preload("res://scripts/lialo_catalog.gd")
const LialoI18n := preload("res://scripts/core/lialo_i18n.gd")
const UiMotion := preload("res://scripts/ui/ui_motion.gd")
const BattleTable3DScript := preload("res://scripts/battle_table_3d.gd")
const CharacterState := preload("res://scripts/presentation/character_presentation_state.gd")
const CharacterRenaissanceRig := preload("res://scripts/battle/character_renaissance_rig.gd")


func _init() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("capture_ingame_comparison_gpu.gd requires --rendering-driver opengl3 (not --headless)")
		quit(2)
		return
	AudioServer.set_bus_mute(0, true)
	create_timer(115.0).timeout.connect(func():
		push_error("TIMEOUT in capture_ingame_comparison_gpu.gd")
		quit(124)
	)
	call_deferred("_run_all")


func _snap(file_name: String, settle_frames: int = 10) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_RAW))
	for _i in range(settle_frames):
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	if img != null:
		var abs_path := ProjectSettings.globalize_path(OUT_RAW + "/" + file_name)
		img.save_png(abs_path)
		print("SAVED_GPU: %s (%dx%d)" % [abs_path, img.get_width(), img.get_height()])


func _suppress_overlays(bt: Node) -> void:
	bt.tutorial_mode = false
	bt._match_unlock_tips_shown = 99
	bt._unlock_tip_queue.clear()
	for pname in ["tut_panel", "tut_nudge_panel", "_tut_hint_pill", "tutorial_overlay", "unlock_tip_panel", "intro_banner", "intro_title_grp", "round_banner_label3d"]:
		var n: Variant = bt.get(pname)
		if n is Control and is_instance_valid(n):
			(n as Control).visible = false
		elif n is Node3D and is_instance_valid(n):
			(n as Node3D).visible = false


func _sample_perf(samples: int = 45) -> Dictionary:
	for _w in range(20):
		await process_frame
	var t0_us := Time.get_ticks_usec()
	var dc_sum := 0.0
	var prim_sum := 0.0
	for _i in range(samples):
		await process_frame
		dc_sum += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		prim_sum += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
	var elapsed_s := maxf(0.001, float(Time.get_ticks_usec() - t0_us) / 1000000.0)
	var measured_fps := float(samples) / elapsed_s
	var vram_mb := Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / (1024.0 * 1024.0)
	return {
		"avg_fps": snapped(measured_fps, 0.1),
		"avg_frame_ms": snapped((elapsed_s * 1000.0) / float(samples), 0.01),
		"draw_calls": int(round(dc_sum / float(samples))),
		"primitives": int(round(prim_sum / float(samples))),
		"vram_mb": snapped(vram_mb, 0.2),
	}


func _measure_opp_screen_bounds(bt: Node) -> Dictionary:
	var cam: Camera3D = bt.cam
	var opp_root: Node3D = bt.opp_silhouette_root
	if not is_instance_valid(cam) or not is_instance_valid(opp_root):
		return {}
	var min_x := 99999.0
	var max_x := -99999.0
	var min_y := 99999.0
	var max_y := -99999.0
	var stack: Array[Node] = [opp_root]
	var mesh_cnt := 0
	while not stack.is_empty():
		var cur := stack.pop_back() as Node
		for ch in cur.get_children():
			stack.append(ch)
		if cur is MeshInstance3D and (cur as MeshInstance3D).visible:
			var mi := cur as MeshInstance3D
			var aabb := mi.get_aabb()
			if aabb.size.length_squared() < 1e-6:
				continue
			mesh_cnt += 1
			var xf := mi.global_transform
			for ix in [0.0, 1.0]:
				for iy in [0.0, 1.0]:
					for iz in [0.0, 1.0]:
						var wpt := xf * (aabb.position + Vector3(aabb.size.x * ix, aabb.size.y * iy, aabb.size.z * iz))
						if not cam.is_position_behind(wpt):
							var sp := cam.unproject_position(wpt)
							min_x = minf(min_x, sp.x)
							max_x = maxf(max_x, sp.x)
							min_y = minf(min_y, sp.y)
							max_y = maxf(max_y, sp.y)
	if mesh_cnt == 0 or max_y <= min_y:
		return {}
	var vp_h := float(root.size.y)
	var vp_w := float(root.size.x)
	return {
		"viewport": [root.size.x, root.size.y],
		"top_y_px": snapped(min_y, 0.1),
		"bottom_y_px": snapped(max_y, 0.1),
		"screen_height_px": snapped(max_y - min_y, 0.1),
		"screen_height_pct": snapped(100.0 * (max_y - min_y) / maxf(1.0, vp_h), 0.1),
		"screen_width_px": snapped(max_x - min_x, 0.1),
		"screen_width_pct": snapped(100.0 * (max_x - min_x) / maxf(1.0, vp_w), 0.1),
	}


func _start_char_match(bt: Node, is_theodoric: bool, prof: Dictionary, deck: Dictionary, use_new_3d: bool) -> void:
	bt.use_character_renaissance_prototypes = use_new_3d
	if is_theodoric:
		var era_boh := {"id": "stredovek", "name": "Medieval Bohemia", "suit": "CERVEN", "target": 200}
		bt.start_3d_battle(era_boh, deck, false, {
			"stage_data": {"stage_idx": 0, "city_name": "Tavern Practice"},
			"tutorial_lesson_id": "PRACTICE_DUEL",
			"is_practice_duel": true,
			"target_score": 200,
			"profile": prof,
			"language": "en",
		})
	else:
		var era_pro := {"id": "prohibicia", "name": "1929 Chicago", "suit": "TIME", "target": 360}
		bt.start_3d_battle(era_pro, deck, false, {
			"stage_data": {"stage_idx": 3, "city_name": "Chicago Penthouse", "is_boss": true},
			"target_score": 360,
			"profile": prof,
			"language": "en",
		})
	for _i in range(18):
		await process_frame
	if bt.intro_seq_tween and bt.intro_seq_tween.is_valid():
		bt.intro_seq_tween.kill()
	bt.intro_animating = false
	bt.busy_animating = false
	bt.is_player_turn = true
	bt.cards_tucked = false
	bt.cam_view_mode = bt.CameraViewMode.CARDS
	if is_instance_valid(bt.cam):
		bt.cam.position = Vector3(0.0, 1.78, 1.48)
		bt.cam.fov = 72.0
		bt.cam.rotation_degrees = Vector3(-31.0, 0.0, 0.0)
	bt._rebuild_all_3d_hands()
	_suppress_overlays(bt)
	for _j in range(16):
		await process_frame


func _swap_to_lod1(bt: Node, char_id: String, rim_col: Color) -> void:
	if not is_instance_valid(bt.opp_silhouette_root):
		return
	var opp_pres: Variant = bt._opp_presenter()
	if opp_pres != null:
		opp_pres.bind_pivots(null, null, null, null, null, null)
	bt.opp_torso_node = null
	for ch in bt.opp_silhouette_root.get_children():
		if "Renaissance" in ch.name:
			bt.opp_silhouette_root.remove_child(ch)
			ch.queue_free()
	var res := CharacterRenaissanceRig.spawn_prototype(bt.opp_silhouette_root, char_id, Callable(bt, "_load_glb_model"), rim_col, bt.opp_25d_mats, true)
	if not res.is_empty():
		bt._opp_renaissance_bridge = res.get("bridge", null)
		bt.opp_torso_node = res.get("torso", null) as Node3D
		if opp_pres != null:
			opp_pres.bind_pivots(bt.opp_torso_node, null, null, null, null, null)


func _calc_delta(target: Dictionary, baseline: Dictionary) -> Dictionary:
	return {
		"draw_calls_delta": int(target.get("draw_calls", 0)) - int(baseline.get("draw_calls", 0)),
		"primitives_delta": int(target.get("primitives", 0)) - int(baseline.get("primitives", 0)),
		"frame_ms_delta": snapped(float(target.get("avg_frame_ms", 0.0)) - float(baseline.get("avg_frame_ms", 0.0)), 0.01),
		"vram_mb_delta": snapped(float(target.get("vram_mb", 0.0)) - float(baseline.get("vram_mb", 0.0)), 0.2),
	}


func _run_all() -> void:
	LialoI18n.set_language("en")
	UiMotion.set_reduced_motion(false)
	UiMotion.set_game_pace("normal")
	var prof := Catalog.get_default_profile()
	prof["gold"] = 320
	prof["tutorial_done"] = true
	prof["seen_unlock_tips"] = [
		"unlock_first_duel", "unlock_table_relic", "unlock_boss_stage", "unlock_veto_and_bet",
		"unlock_edition_mage", "unlock_edition_knight", "unlock_edition_merchant", "unlock_edition_thief",
	]
	var deck := {"id": "CERVEN", "name": "Hearts", "back_tex": "res://assets/table/card_back.png"}

	var bt := BattleTable3DScript.new()
	root.add_child(bt)

	var perf_report := {
		"renderer": RenderingServer.get_video_adapter_name(),
		"driver": DisplayServer.get_name(),
		"measurements": {},
		"character_deltas": {},
		"screen_bounds": {},
	}

	# 1. THEODORIC — Original 2.5D vs New 3D LOD0 & LOD1 at 1920x1080 & 1366x768
	for res_tag in [["1920", Vector2i(1920, 1080)], ["1366", Vector2i(1366, 768)]]:
		root.size = res_tag[1]
		await _start_char_match(bt, true, prof, deck, false)
		if res_tag[0] == "1920":
			bt.opp_silhouette_root.visible = false
			perf_report["measurements"]["theodoric_empty_scene_1920"] = await _sample_perf(45)
			bt.opp_silhouette_root.visible = true
			perf_report["measurements"]["theodoric_orig_25d_1920"] = await _sample_perf(45)
		await _snap("theodoric_orig_%s.png" % res_tag[0], 8)

		await _start_char_match(bt, true, prof, deck, true)
		perf_report["screen_bounds"]["theodoric_new3d_" + res_tag[0]] = _measure_opp_screen_bounds(bt)
		if res_tag[0] == "1920":
			perf_report["measurements"]["theodoric_new_3d_lod0_1920"] = await _sample_perf(45)
		await _snap("theodoric_new3d_%s.png" % res_tag[0], 8)

		if res_tag[0] == "1920":
			_swap_to_lod1(bt, "theodoric", Color(0.28, 0.90, 0.92))
			perf_report["measurements"]["theodoric_new_3d_lod1_1920"] = await _sample_perf(45)
			await _snap("theodoric_lod1_1920.png", 6)

	# 2. AL CAPONE — Original 2.5D vs New 3D LOD0 & LOD1 at 1920x1080 & 1366x768
	for res_tag in [["1920", Vector2i(1920, 1080)], ["1366", Vector2i(1366, 768)]]:
		root.size = res_tag[1]
		await _start_char_match(bt, false, prof, deck, false)
		if res_tag[0] == "1920":
			bt.opp_silhouette_root.visible = false
			perf_report["measurements"]["capone_empty_scene_1920"] = await _sample_perf(45)
			bt.opp_silhouette_root.visible = true
			perf_report["measurements"]["capone_orig_25d_1920"] = await _sample_perf(45)
		await _snap("capone_orig_%s.png" % res_tag[0], 8)

		await _start_char_match(bt, false, prof, deck, true)
		perf_report["screen_bounds"]["capone_new3d_" + res_tag[0]] = _measure_opp_screen_bounds(bt)
		if res_tag[0] == "1920":
			perf_report["measurements"]["capone_new_3d_lod0_1920"] = await _sample_perf(45)
		await _snap("capone_new3d_%s.png" % res_tag[0], 8)

		if res_tag[0] == "1920":
			_swap_to_lod1(bt, "prohibicia_capone", Color(0.98, 0.72, 0.34))
			perf_report["measurements"]["capone_new_3d_lod1_1920"] = await _sample_perf(45)
			await _snap("capone_lod1_1920.png", 6)

	# Compute isolated character-specific cost deltas
	perf_report["character_deltas"]["theodoric_orig_25d"] = _calc_delta(perf_report["measurements"]["theodoric_orig_25d_1920"], perf_report["measurements"]["theodoric_empty_scene_1920"])
	perf_report["character_deltas"]["theodoric_new_3d_lod0"] = _calc_delta(perf_report["measurements"]["theodoric_new_3d_lod0_1920"], perf_report["measurements"]["theodoric_empty_scene_1920"])
	perf_report["character_deltas"]["theodoric_new_3d_lod1"] = _calc_delta(perf_report["measurements"]["theodoric_new_3d_lod1_1920"], perf_report["measurements"]["theodoric_empty_scene_1920"])
	perf_report["character_deltas"]["capone_orig_25d"] = _calc_delta(perf_report["measurements"]["capone_orig_25d_1920"], perf_report["measurements"]["capone_empty_scene_1920"])
	perf_report["character_deltas"]["capone_new_3d_lod0"] = _calc_delta(perf_report["measurements"]["capone_new_3d_lod0_1920"], perf_report["measurements"]["capone_empty_scene_1920"])
	perf_report["character_deltas"]["capone_new_3d_lod1"] = _calc_delta(perf_report["measurements"]["capone_new_3d_lod1_1920"], perf_report["measurements"]["capone_empty_scene_1920"])

	# 3. ALL 6 LIVE GAMEPLAY REACTIONS + IN-GAME CLOSE-UP in BattleTable3D (1920x1080)
	root.size = Vector2i(1920, 1080)
	for pair in [["theodoric", true], ["capone", false]]:
		var ctag: String = pair[0]
		var is_t: bool = pair[1]
		await _start_char_match(bt, is_t, prof, deck, true)
		await _snap("%s_react_idle.png" % ctag, 8)

		var opp_pres: Variant = bt._opp_presenter()
		if opp_pres != null:
			opp_pres.request(CharacterState.State.THINKING, 0.0)
			for _i in range(28):
				await process_frame
			_suppress_overlays(bt)
			await _snap("%s_react_thinking.png" % ctag, 2)

			opp_pres.request(CharacterState.State.ATTACK, 1.4)
			for _i in range(20):
				await process_frame
			_suppress_overlays(bt)
			await _snap("%s_react_attack.png" % ctag, 2)

			opp_pres.request(CharacterState.State.HIT, 0.9)
			for _i in range(7):
				await process_frame
			_suppress_overlays(bt)
			await _snap("%s_react_hit.png" % ctag, 2)

			opp_pres.request(CharacterState.State.VICTORY, 0.0)
			for _i in range(24):
				await process_frame
			_suppress_overlays(bt)
			await _snap("%s_react_victory.png" % ctag, 2)

			opp_pres.request(CharacterState.State.DEFEAT, 0.0)
			for _i in range(36):
				await process_frame
			_suppress_overlays(bt)
			await _snap("%s_react_defeat.png" % ctag, 2)

		# Reset back to idle and capture an in-game OpenGL 3.3 close-up across the battle table
		await _start_char_match(bt, is_t, prof, deck, true)
		bt.intro_animating = true
		if is_instance_valid(bt.cam):
			bt.cam.fov = 52.0
			bt.cam.position = Vector3(-0.22, 1.62, -0.34)
			bt.cam.look_at(bt.opp_silhouette_root.global_position + Vector3(0.0, 0.72, 0.08), Vector3.UP)
		_suppress_overlays(bt)
		await _snap("%s_closeup_1920.png" % ctag, 8)

	# Save OpenGL 3.3 perf report JSON
	var json_abs := ProjectSettings.globalize_path(PERF_JSON)
	DirAccess.make_dir_recursive_absolute(json_abs.get_base_dir())
	var f := FileAccess.open(json_abs, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(perf_report, "\t"))
		f.close()
	print("PERF_REPORT_SAVED: ", json_abs)
	quit(0)
