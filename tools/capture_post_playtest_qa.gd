extends SceneTree
## Dual-Resolution OpenGL 3.3 Post-Playtest Quality Restoration QA Capture.
## Supports `--before-only` (standard gameplay HUD + background baseline) and full 12-view capture.

const MainScene := preload("res://scenes/main.tscn")
const OUT_DIR := "res://docs/art_review/assets/v052_restoration"
const METRICS_PATH := "res://reports/finalization/gpu_post_playtest_v052_metrics.json"

var _res_w: int = 1366
var _res_h: int = 768
var _before_only: bool = false
var _battle_only: bool = false


func _init() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--w="):
			_res_w = int(a.substr(4))
		elif a.begins_with("--h="):
			_res_h = int(a.substr(4))
		elif a == "--before-only":
			_before_only = true
		elif a == "--battle-only":
			_battle_only = true
	create_timer(110.0).timeout.connect(func() -> void:
		push_error("V052_CAPTURE_FAILSAFE_110S")
		quit(124)
	)
	call_deferred("_run")


func _wait_frames(n: int) -> void:
	for _i in range(n):
		await process_frame


func _capture(rel_name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	if img != null:
		var abs_dir := ProjectSettings.globalize_path(OUT_DIR)
		DirAccess.make_dir_recursive_absolute(abs_dir)
		var out_p := abs_dir.path_join(rel_name)
		img.save_jpg(out_p, 0.90)
		print("SAVED_JPG: %s (%dx%d)" % [out_p, img.get_width(), img.get_height()])


func _sample(label: String) -> Dictionary:
	var d := {
		"scene": label,
		"res": "%dx%d" % [_res_w, _res_h],
		"fps": Performance.get_monitor(Performance.TIME_FPS),
		"draw_calls": int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		"vram_mb": snappedf(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / (1024.0 * 1024.0), 0.1),
	}
	print("METRICS[%s @ %dx%d]: dc=%d fps=%.1f vram=%.1fMB" % [label, _res_w, _res_h, d["draw_calls"], d["fps"], d["vram_mb"]])
	return d


func _run() -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(_res_w, _res_h))
	await _wait_frames(4)

	var tag := "%dx%d" % [_res_w, _res_h]
	var app := MainScene.instantiate()
	root.add_child(app)
	await _wait_frames(8)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(_res_w, _res_h))
	await _wait_frames(6)

	app.game_options["language"] = "en"
	app.call("_refresh_options_ui", true)
	app.set("first_battle_tutorial_done", true)

	var rp: Dictionary = app.get("run_profile")
	rp["unlocked_eras"] = ["antika", "rim", "stredovek", "objavy", "prohibicia"]
	rp["era_cleared"] = {"antika": true, "rim": false, "stredovek": false, "objavy": false, "prohibicia": false}
	rp["era_encounter_idx"] = {"antika": 5, "rim": 6, "stredovek": 5, "objavy": 4, "prohibicia": 4}
	rp["completed_encounters"] = {
		"antika": [0, 1, 2, 3, 4],
		"rim": [0, 1, 2, 3, 4, 5],
		"stredovek": [0, 1, 2, 3, 4],
		"objavy": [0, 1, 2, 3],
		"prohibicia": [0, 1, 2, 3],
	}

	if _before_only or _battle_only:
		var bt0 := app.call("_ensure_battle_3d") as Node
		var era0: Dictionary = app.ERAS_DATA[0]
		var st0: Dictionary = (era0.get("stages", []) as Array)[0] if not (era0.get("stages", []) as Array).is_empty() else {}
		var ld0 := {
			"profile": rp,
			"stage_data": st0.merged({"era_id": "antika", "stage_idx": 0, "encounter_idx": 0, "encounter_rule": "NILE_FLOOD_CYCLE", "boss_mod": "SOLO_TAX", "boss_desc": "Minor tax on weak plays"}),
		}
		bt0.call("start_3d_battle", era0, app.PLAYER_DECKS[app.selected_deck_idx], false, ld0)
		app.call("_switch_to", app.ScreenState.MATCH_3D)
		await _wait_frames(95)
		await _capture(("before_%s_battle_hud.jpg" if _before_only else "after_p1_%s_battle_hud.jpg") % tag)
		if _battle_only:
			bt0.call("start_3d_battle", era0, app.PLAYER_DECKS[app.selected_deck_idx], true, {"tutorial_lesson_id": "TUT_1_FIRST_HAND"})
			await _wait_frames(30)
			var cb0 := bt0.get("tutorial_continue_btn") as Button
			if is_instance_valid(cb0) and cb0.visible:
				cb0.pressed.emit()
			await _wait_frames(20)
			await _capture("after_p1_%s_battle_tutorial.jpg" % tag)
		app.queue_free()
		quit(0)
		return

	var samples: Array[Dictionary] = []

	# 1. Main Menu / Tavern Lobby
	app.set("splash_skipped", true)
	app.call("_switch_to", app.ScreenState.MAIN_MENU)
	await _wait_frames(52)
	samples.append(_sample("lobby_main_menu"))
	await _capture("%s_01_lobby_menu.jpg" % tag)

	# 2. Global Papyrus Chronicle Atlas
	app.call("_switch_to", app.ScreenState.WORLD_3D)
	await _wait_frames(18)
	samples.append(_sample("global_atlas"))
	await _capture("%s_02_global_atlas.jpg" % tag)

	# 3-7. All 5 Regional 3D Environments
	var era_map_tags := {
		"antika": "03_env_antika",
		"rim": "04_env_rim",
		"stredovek": "05_env_stredovek",
		"objavy": "06_env_objavy",
		"prohibicia": "07_env_prohibicia",
	}
	for era_id in ["antika", "rim", "stredovek", "objavy", "prohibicia"]:
		app.call("_open_region_map", era_id)
		await _wait_frames(20)
		var rm: Node = app.pirate_ocean_map_3d if era_id == "objavy" else app.regional_map_25d
		if is_instance_valid(rm) and rm.has_method("reset_camera"):
			rm.call("reset_camera", true)
			await _wait_frames(8)
		samples.append(_sample("region_" + era_id))
		await _capture("%s_%s.jpg" % [tag, era_map_tags[era_id]])

	# 8-9. Standard Active Battle HUD (plus Victory Summary state)
	var bt := app.call("_ensure_battle_3d") as Node
	var era_b: Dictionary = app.ERAS_DATA[0]
	var ld_b := {
		"profile": rp,
		"stage_data": {
			"era_id": "antika",
			"stage_idx": 3,
			"encounter_idx": 3,
			"stage_name": "Amenhotep, High Scribe",
			"stage_name_cs": "Amenhotep, Vrchní písař",
			"encounter_rule": "NILE_FLOOD_CYCLE",
			"boss_mod": "NILE_FLOOD_CYCLE",
			"boss_desc": "Odd turns amplify Hearts & Leaves; even turns amplify Bells.",
			"target_score": 68,
		},
	}
	bt.call("start_3d_battle", era_b, app.PLAYER_DECKS[app.selected_deck_idx], false, ld_b)
	app.call("_switch_to", app.ScreenState.MATCH_3D)
	await _wait_frames(95)
	samples.append(_sample("battle_active"))
	await _capture("%s_08_battle_active_hud.jpg" % tag)

	# Switch to clean mid-turn hand view (dismiss any intro popup if open via confirm)
	if bt.get("victory_summary_overlay") != null:
		bt.call("_show_victory_summary_overlay", 84, 56, 40)
		await _wait_frames(15)
		samples.append(_sample("battle_victory"))
		await _capture("%s_09_battle_victory.jpg" % tag)
		var vo := bt.get("victory_summary_overlay") as Control
		if is_instance_valid(vo):
			vo.visible = false

	# 10. Guided Tutorial Battle Table
	bt.call("start_3d_battle", era_b, app.PLAYER_DECKS[app.selected_deck_idx], true, {"tutorial_lesson_id": "TUT_1_FIRST_HAND"})
	await _wait_frames(30)
	var cont_btn := bt.get("tutorial_continue_btn") as Button
	if is_instance_valid(cont_btn) and cont_btn.visible:
		cont_btn.pressed.emit()
	await _wait_frames(20)
	samples.append(_sample("battle_tutorial"))
	await _capture("%s_10_battle_tutorial.jpg" % tag)

	# 11. Deck Builder
	app.call("_switch_to", app.ScreenState.MAIN_MENU)
	await _wait_frames(6)
	app.call("_open_collection_modal", 4)
	await _wait_frames(18)
	samples.append(_sample("deck_builder"))
	await _capture("%s_11_deck_builder.jpg" % tag)
	var dm := app.get("deck_modal") as Control
	if is_instance_valid(dm):
		dm.visible = false

	# 12. Peddler Shop
	app.call("_switch_to", app.ScreenState.WORLD_3D)
	await _wait_frames(8)
	app.call("_open_shop_modal", false)
	await _wait_frames(22)
	samples.append(_sample("peddler_shop"))
	await _capture("%s_12_peddler_shop.jpg" % tag)

	var abs_m := ProjectSettings.globalize_path(METRICS_PATH)
	DirAccess.make_dir_recursive_absolute(abs_m.get_base_dir())
	var f := FileAccess.open(abs_m, FileAccess.WRITE)
	if f:
		var existing: Array = []
		if FileAccess.file_exists(METRICS_PATH):
			var raw_m := FileAccess.get_file_as_string(METRICS_PATH).strip_edges()
			if raw_m != "":
				var prev = JSON.parse_string(raw_m)
				if prev is Array:
					existing = prev
		var out_rows: Array = existing.filter(func(x): return x is Dictionary and str(x.get("res", "")) != tag)
		for s in samples:
			out_rows.append(s)
		f.store_string(JSON.stringify(out_rows, "\t"))
		f.close()

	app.queue_free()
	quit(0)
