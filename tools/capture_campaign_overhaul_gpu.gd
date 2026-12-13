extends SceneTree

## Fast ONE-PASS OpenGL 3.3 GPU Capture & Performance Probe for LIALO Overhaul
## Captures 8 screenshots into docs/art_review/assets/overhaul/ + reports/campaign_overhaul/gpu_capture_metrics.json

const MainScene := preload("res://scenes/main.tscn")
const ComicPlayerScript := preload("res://scripts/ui/comic_cutscene_player.gd")

const OUT_DIR := "res://docs/art_review/assets/overhaul"
const METRICS_JSON := "res://reports/campaign_overhaul/gpu_capture_metrics.json"

func _init() -> void:
	create_timer(60.0).timeout.connect(func():
		push_error("GPU_CAPTURE FAILSAFE TIMEOUT (60s)")
		quit(124)
	)
	call_deferred("_run")

func _wait_frames(n: int) -> void:
	for _i in range(n):
		await process_frame

func _capture_png(rel_name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	if img != null:
		var abs_dir := ProjectSettings.globalize_path(OUT_DIR)
		DirAccess.make_dir_recursive_absolute(abs_dir)
		var out_path := abs_dir.path_join(rel_name)
		img.save_png(out_path)
		print("SAVED_PNG: %s (%dx%d)" % [out_path, img.get_width(), img.get_height()])

func _sample_perf(label: String, extra: Dictionary = {}) -> Dictionary:
	var d := {
		"scene": label,
		"fps": Performance.get_monitor(Performance.TIME_FPS),
		"process_ms": snappedf(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, 0.01),
		"draw_calls": int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		"primitives": int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),
		"nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		"vram_mb": snappedf(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / (1024.0 * 1024.0), 0.1),
	}
	for k in extra.keys():
		d[k] = extra[k]
	print("PERF[%s]: fps=%.1f dc=%d nodes=%d vram=%.1fMB" % [label, d["fps"], d["draw_calls"], d["nodes"], d["vram_mb"]])
	return d

func _run() -> void:
	var t0 := Time.get_ticks_msec()
	var app := MainScene.instantiate()
	root.add_child(app)
	await _wait_frames(8)
	var boot_ms := Time.get_ticks_msec() - t0
	var samples: Array[Dictionary] = []

	# 1. Global Historical Atlas 2D
	var t_atlas := Time.get_ticks_msec()
	app.call("_switch_to", app.ScreenState.WORLD_3D)
	await _wait_frames(12)
	samples.append(_sample_perf("01_global_atlas_2d", {"load_ms": Time.get_ticks_msec() - t_atlas, "boot_ms": boot_ms}))
	await _capture_png("01_global_atlas_2d.png")

	# 2-6. All 5 Regional Maps (2.5D Dioramas for Eras 1,2,3,5 + Ocean 3D for Era 4)
	var regions := [
		["antika", "02_region_antika_25d.png"],
		["rim", "03_region_rim_25d.png"],
		["stredovek", "04_region_stredovek_25d.png"],
		["objavy", "05_region_objavy_3d.png"],
		["prohibicia", "06_region_prohibicia_25d.png"],
	]
	for pair in regions:
		var era_id: String = pair[0]
		var fname: String = pair[1]
		var tr0 := Time.get_ticks_msec()
		app.call("_open_region_map", era_id)
		await _wait_frames(14)
		samples.append(_sample_perf("region_" + era_id, {"load_ms": Time.get_ticks_msec() - tr0}))
		await _capture_png(fname)

	# 7. Real Battle Table + GameplayVisualGrammar HUD (skip intro comic so live table & HUD capture)
	var tb0 := Time.get_ticks_msec()
	app.set("first_battle_tutorial_done", true)
	var rp: Variant = app.get("run_profile")
	if rp is Dictionary:
		var seen: Array = (rp as Dictionary).get("seen_comics", [])
		for cid in ["COMIC_ERA1_INTRO", "COMIC_ERA2_INTRO", "COMIC_ERA3_INTRO", "COMIC_ERA4_INTRO", "COMIC_ERA5_INTRO"]:
			if not (cid in seen):
				seen.append(cid)
		(rp as Dictionary)["seen_comics"] = seen
	app.call("_launch_era_encounter", 0, 0)
	await _wait_frames(24)
	var bt := app.get("_battle_3d_inst") as Node
	if is_instance_valid(bt):
		var vg := bt.get("_visual_grammar") as Control
		if is_instance_valid(vg):
			vg.call("show_action_cue", "PLAY", 1, 28, "HEARTS", Color(0.95, 0.79, 0.34), 4.0)
			vg.call("show_combo_chain", 3, 2.5, Color(1.0, 0.89, 0.46))
			vg.call("show_power_crest", "MAGE", Color(0.45, 0.88, 1.0))
	await _wait_frames(10)
	samples.append(_sample_perf("07_battle_ux_grammar", {"load_ms": Time.get_ticks_msec() - tb0}))
	await _capture_png("07_battle_ux_grammar.png")

	# 8. Comic Cutscene Player (isolated front layer) with live u_shadow_lift shader
	app.queue_free()
	await _wait_frames(4)
	var comic := ComicPlayerScript.new()
	root.add_child(comic)
	comic.call("play_scene", "COMIC_ERA5_INTRO", "en", false, false, false)
	await _wait_frames(18)
	samples.append(_sample_perf("08_comic_clarity_sample"))
	await _capture_png("08_comic_clarity_sample.png")
	comic.queue_free()

	var report := {
		"driver": RenderingServer.get_current_rendering_driver_name(),
		"adapter": RenderingServer.get_video_adapter_name(),
		"resolution": [root.get_viewport().size.x, root.get_viewport().size.y],
		"boot_ms": boot_ms,
		"samples": samples,
	}
	var mpath := ProjectSettings.globalize_path(METRICS_JSON)
	var f := FileAccess.open(mpath, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(report, "\t"))
		f.close()
	print("GPU_CAPTURE_DONE")
	quit(0)
