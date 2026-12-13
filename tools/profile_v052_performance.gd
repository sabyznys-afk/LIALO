extends SceneTree
## Multi-frame OpenGL 3.3 performance & load-time profiler for LIALO v0.5.2.
## Outputs `reports/finalization/perf_profile_v052.json` with cold transition ms,
## draw calls, VRAM (MB), median (p50) and p95 frame time (ms) across all core views.

const MainScene := preload("res://scenes/main.tscn")
const OUT_PATH := "res://reports/finalization/perf_profile_v052.json"

var _res_w := 1920
var _res_h := 1080


func _init() -> void:
	create_timer(110.0).timeout.connect(func() -> void:
		push_error("PERF_PROFILE_TIMEOUT_110S")
		quit(124)
	)
	call_deferred("_run")


func _measure_steady_frames(sample_count: int = 35) -> Dictionary:
	var times: Array[float] = []
	for _w in range(4):
		await process_frame
	for _i in range(sample_count):
		var t0 := Time.get_ticks_usec()
		await process_frame
		var dt_ms := float(Time.get_ticks_usec() - t0) / 1000.0
		times.append(dt_ms)
	times.sort()
	var n := times.size()
	var p50 := times[n / 2] if n > 0 else 0.0
	var p95 := times[mini(n - 1, int(ceil(float(n) * 0.95)) - 1)] if n > 0 else 0.0
	var avg := 0.0
	for v in times:
		avg += v
	avg /= float(maxi(1, n))
	return {
		"p50_ms": snappedf(p50, 0.01),
		"p95_ms": snappedf(p95, 0.01),
		"avg_ms": snappedf(avg, 0.01),
		"fps": snappedf(Performance.get_monitor(Performance.TIME_FPS), 0.1),
		"draw_calls": int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		"vram_mb": snappedf(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / (1024.0 * 1024.0), 0.1),
	}


func _run() -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(_res_w, _res_h))
	for _i in range(4):
		await process_frame

	var app := MainScene.instantiate()
	root.add_child(app)
	for _i in range(6):
		await process_frame

	app.game_options["language"] = "en"
	app.call("_refresh_options_ui", true)
	app.set("first_battle_tutorial_done", true)
	var rp: Dictionary = app.get("run_profile")
	rp["unlocked_eras"] = ["antika", "rim", "stredovek", "objavy", "prohibicia"]
	rp["era_encounter_idx"] = {"antika": 5, "rim": 6, "stredovek": 5, "objavy": 4, "prohibicia": 4}

	var rows: Array[Dictionary] = []

	var t_m0 := Time.get_ticks_usec()
	app.set("splash_skipped", true)
	app.call("_switch_to", app.ScreenState.MAIN_MENU)
	await process_frame
	var m_menu := await _measure_steady_frames(35)
	m_menu["scene"] = "MainMenu"
	m_menu["load_ms"] = snappedf(float(Time.get_ticks_usec() - t_m0) / 1000.0 - m_menu["avg_ms"] * 39.0, 0.1)
	rows.append(m_menu)

	var t_o0 := Time.get_ticks_usec()
	app.call("_open_options_modal")
	await process_frame
	var m_opt := await _measure_steady_frames(30)
	m_opt["scene"] = "OptionsModal"
	m_opt["load_ms"] = snappedf(maxf(0.0, float(Time.get_ticks_usec() - t_o0) / 1000.0 - m_opt["avg_ms"] * 34.0), 0.1)
	rows.append(m_opt)
	var opts_3d = app.get("options_3d")
	if is_instance_valid(opts_3d):
		opts_3d.call("close_3d")
	await process_frame

	var t_a0 := Time.get_ticks_usec()
	app.call("_switch_to", app.ScreenState.WORLD_3D)
	await process_frame
	var m_atlas := await _measure_steady_frames(35)
	m_atlas["scene"] = "GlobalAtlas"
	m_atlas["load_ms"] = snappedf(maxf(0.0, float(Time.get_ticks_usec() - t_a0) / 1000.0 - m_atlas["avg_ms"] * 39.0), 0.1)
	rows.append(m_atlas)

	for era_id in ["antika", "rim", "stredovek", "objavy", "prohibicia"]:
		var t_r0 := Time.get_ticks_usec()
		app.call("_open_region_map", era_id)
		await process_frame
		var m_r := await _measure_steady_frames(35)
		m_r["scene"] = "Region_" + era_id
		m_r["load_ms"] = snappedf(maxf(0.0, float(Time.get_ticks_usec() - t_r0) / 1000.0 - m_r["avg_ms"] * 39.0), 0.1)
		rows.append(m_r)

	var bt := app.call("_ensure_battle_3d") as Node
	var era_b: Dictionary = app.ERAS_DATA[0]
	var t_b0 := Time.get_ticks_usec()
	bt.call("start_3d_battle", era_b, app.PLAYER_DECKS[app.selected_deck_idx], false, {"profile": rp, "stage_data": {"era_id": "antika", "stage_idx": 0}})
	app.call("_switch_to", app.ScreenState.MATCH_3D)
	await process_frame
	var m_b := await _measure_steady_frames(35)
	m_b["scene"] = "BattleActive"
	m_b["load_ms"] = snappedf(maxf(0.0, float(Time.get_ticks_usec() - t_b0) / 1000.0 - m_b["avg_ms"] * 39.0), 0.1)
	rows.append(m_b)

	var t_t0 := Time.get_ticks_usec()
	bt.call("start_3d_battle", era_b, app.PLAYER_DECKS[app.selected_deck_idx], true, {"tutorial_lesson_id": "TUT_1_FIRST_HAND"})
	await process_frame
	var m_t := await _measure_steady_frames(35)
	m_t["scene"] = "TutorialColdEntry"
	m_t["load_ms"] = snappedf(maxf(0.0, float(Time.get_ticks_usec() - t_t0) / 1000.0 - m_t["avg_ms"] * 39.0), 0.1)
	rows.append(m_t)

	for r in rows:
		print("PERF[%s]: p50=%.2fms p95=%.2fms fps=%.1f dc=%d vram=%.1fMB" % [r["scene"], r["p50_ms"], r["p95_ms"], r["fps"], r["draw_calls"], r["vram_mb"]])

	var abs_p := ProjectSettings.globalize_path(OUT_PATH)
	DirAccess.make_dir_recursive_absolute(abs_p.get_base_dir())
	var f := FileAccess.open(abs_p, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(rows, "\t"))
		f.close()
		print("SAVED_PERF_PROFILE:", abs_p)

	app.queue_free()
	quit(0)
