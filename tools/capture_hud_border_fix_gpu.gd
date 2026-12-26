extends SceneTree

const Catalog = preload("res://scripts/lialo_catalog.gd")
const RegionalMap25D = preload("res://scripts/ui/regional_map_25d.gd")
const GlobalWorldGlobe3D = preload("res://scripts/ui/global_world_globe_3d.gd")

var _out_dir := "res://docs/reports/hud_border_fix_screenshots"

func _init() -> void:
	create_timer(90.0).timeout.connect(func() -> void:
		push_error("[TIMEOUT] capture_hud_border_fix_gpu timed out")
		quit(124)
	)
	call_deferred("_run")

func _wait_frames(n: int) -> void:
	for _i in range(n):
		await process_frame
		await RenderingServer.frame_post_draw

func _save_shot(filename: String) -> void:
	await _wait_frames(6)
	var img := root.get_texture().get_image()
	var abs_dir := ProjectSettings.globalize_path(_out_dir)
	DirAccess.make_dir_recursive_absolute(abs_dir)
	var abs_path := abs_dir.path_join(filename)
	var err := img.save_png(abs_path)
	print("[SHOT] %s (%dx%d) err=%d" % [abs_path, img.get_width(), img.get_height(), err])

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("[SKIP] GPU capture requires non-headless display server")
		quit(0)
		return
	var prof := Catalog.get_default_profile()
	prof["gold"] = 1139

	# 1. Prehistoric Ukraine at 1366x768
	DisplayServer.window_set_size(Vector2i(1366, 768))
	var rm := RegionalMap25D.new()
	root.add_child(rm)
	rm.open_region("pravek_ua", prof, "cs")
	await _save_shot("pravek_ua_1366x768.png")

	# 2. Prehistoric Ukraine at 1920x1080
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	rm._layout_pins()
	await _save_shot("pravek_ua_1920x1080.png")
	rm.queue_free()

	# 3. 3D Globe with all 6 playable eras unlocked at 1366x768
	DisplayServer.window_set_size(Vector2i(1366, 768))
	var globe := GlobalWorldGlobe3D.new()
	root.add_child(globe)
	globe.open_atlas(prof, "cs")
	await _save_shot("globe_6eras_unlocked_1366x768.png")
	globe.queue_free()

	quit(0)
