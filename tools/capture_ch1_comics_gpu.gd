extends SceneTree

## OpenGL 3.3 GPU visual capture for LIALO Chapter 1 B&W Motion Comics.
## Captures real Godot rendered frames at 1366x768 and 1920x1080.
## Skips pixel capture under --headless (never awaits frame_post_draw on dummy renderer).

const ComicPlayerScript := preload("res://scripts/ui/comic_cutscene_player.gd")
const OUT_DIR := "res://docs/art_review/ch1_bw_gpu_captures"

var _is_headless := false


func _init() -> void:
	_is_headless = (DisplayServer.get_name() == "headless")
	create_timer(60.0).timeout.connect(func():
		printerr("CAPTURE_CH1_COMICS_GPU TIMEOUT")
		quit(124)
	)
	call_deferred("_run")


func _ensure_dir() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))


func _snap(filename: String) -> void:
	if _is_headless:
		print("SKIP capture (headless): ", filename)
		return
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if img != null and not img.is_empty():
		var out_p := ProjectSettings.globalize_path(OUT_DIR + "/" + filename)
		var err := img.save_png(out_p)
		print("SAVED ", filename, " (", img.get_width(), "x", img.get_height(), ") err=", err)


func _run() -> void:
	_ensure_dir()
	var cp := ComicPlayerScript.new() as Control
	root.add_child(cp)
	await process_frame

	var targets := [
		["COMIC_GLOBAL_OPENING", 0, "global_open_p1"],
		["COMIC_GLOBAL_OPENING", 3, "global_open_p4"],
		["COMIC_GLOBAL_OPENING", 4, "global_open_p5_polished"],
		["COMIC_PRAVEK_UA_INTRO", 1, "pravek_p2_mammoths"],
		["COMIC_PRAVEK_UA_INTRO", 3, "pravek_p4_camp_polished"],
		["COMIC_PRAVEK_UA_INTRO", 4, "pravek_p5_elder"],
		["COMIC_PRAVEK_UA_WIN", 0, "pravek_win_p1_polished"],
		["COMIC_ERA1_INTRO", 3, "egypt_p4_ramesses"],
		["COMIC_ERA1_INTRO", 5, "egypt_p6_table_polished"],
		["COMIC_ERA1_WIN", 0, "egypt_win_p1_polished"],
		["COMIC_ERA2_INTRO", 5, "rome_p6_caesar_table"],
	]

	for res in [Vector2i(1366, 768), Vector2i(1920, 1080)]:
		if not _is_headless:
			DisplayServer.window_set_size(res)
			await process_frame
			await process_frame
		for item in targets:
			var sid: String = item[0]
			var target_p: int = int(item[1])
			var tag: String = item[2]
			cp.call("play_scene", sid, "en", false, false, false)
			for _k in range(target_p):
				# Skip typewriter before advancing so we land cleanly on exact target_p
				cp.call("advance_or_finish")
				if int(cp.get("_panel_idx")) < _k + 1:
					cp.call("advance_or_finish")
			# Reveal full bubble text if present without advancing panel
			var p_nodes: Array = cp.get("_panel_nodes")
			var pidx: int = int(cp.get("_panel_idx"))
			if pidx >= 0 and pidx < p_nodes.size():
				var bl := (p_nodes[pidx] as Dictionary).get("bubble_lbl", null) as Label
				if is_instance_valid(bl):
					bl.visible_characters = bl.get_total_character_count()
			cp.call("_process", 0.35)
			await _snap("%s_%dx%d.png" % [tag, res.x, res.y])
			cp.call("stop_scene")

	cp.queue_free()
	await process_frame
	print("CAPTURE_CH1_COMICS_GPU DONE")
	quit(0)
