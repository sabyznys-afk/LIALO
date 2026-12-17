extends SceneTree
## Real OpenGL 3.3 GPU visual capture for the redesigned fullscreen Global Opening Comic.

const ComicPlayer := preload("res://scripts/ui/comic_cutscene_player.gd")
const OUT_DIR := "res://docs/art_review/global_opening_cinema_gpu"

func _init() -> void:
	create_timer(60.0).timeout.connect(func(): quit(124))
	call_deferred("_run")

func _save_shot(fname: String) -> void:
	await create_timer(0.85).timeout
	for _i in range(4):
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if img != null and not img.is_empty():
		var path := OUT_DIR.path_join(fname)
		img.save_png(ProjectSettings.globalize_path(path))
		print("SAVED GPU SHOT: ", path, " (", img.get_width(), "x", img.get_height(), ")")

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	var cp := ComicPlayer.new()
	root.add_child(cp)

	for res in [Vector2i(1920, 1080), Vector2i(1366, 768)]:
		DisplayServer.window_set_size(res)
		root.size = res
		cp.play_scene("COMIC_GLOBAL_OPENING", "en", true, false, false)
		await _save_shot("p1_earth_%dx%d.png" % [res.x, res.y])
		# Jump to panel 4 (ring activation)
		cp.advance_or_finish(); cp.advance_or_finish(); cp.advance_or_finish()
		await _save_shot("p4_ring_%dx%d.png" % [res.x, res.y])
		# Advance to panel 5 (fracture climax)
		cp.advance_or_finish()
		await _save_shot("p5_fracture_%dx%d.png" % [res.x, res.y])
		# Advance to panel 8 (steppe arrival)
		cp.advance_or_finish(); cp.advance_or_finish(); cp.advance_or_finish()
		await _save_shot("p8_steppe_%dx%d.png" % [res.x, res.y])
		cp.stop_scene()

	cp.queue_free()
	print("GPU_CAPTURE_DONE")
	quit(0)
