extends SceneTree
## OpenGL 3.3 visual capture harness for Phase 8:
##   P8-13: Prehistoric Ukraine northern waterfall & southern canyon river exit
##   P8-22: Character-free environmental opening comic panels P2, P3, P4, P5
##   P8-06: Opening comic panel P8 seamless monochrome steppe wind loop
##
## Usage:
##   Godot --rendering-driver opengl3 --path D:\downpour-godot --resolution 1600x900 \
##     -s tools/capture_phase8_comics_waterfall_visuals.gd -- --mode=before|after --groups=river,comic

const RegionalMap25DScript := preload("res://scripts/ui/regional_map_25d.gd")
const ComicPlayerScript := preload("res://scripts/ui/comic_cutscene_player.gd")
const CampaignEncounterAtlas := preload("res://scripts/campaign/campaign_encounter_atlas.gd")

const OUT_DIR := "res://docs/reports/phase8_screenshots/comics_waterfall"

var _mode := "before"
var _groups: Array[String] = ["river", "comic"]


func _init() -> void:
	create_timer(150.0).timeout.connect(func() -> void:
		push_error("TIMEOUT: capture_phase8_comics_waterfall_visuals.gd")
		quit(124)
	)
	for a in OS.get_cmdline_user_args():
		var s := String(a)
		if s.begins_with("--mode="):
			_mode = s.substr(7).strip_edges()
		elif s.begins_with("--groups="):
			_groups.clear()
			for g in s.substr(9).split(",", false):
				_groups.append(g.strip_edges())
	call_deferred("_run")


func _wait_frames(n: int = 8) -> void:
	for _i in range(n):
		await process_frame
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw


func _snap(abs_dir: String, fname: String) -> Image:
	await _wait_frames(8)
	var img := root.get_viewport().get_texture().get_image()
	if img != null and not img.is_empty():
		img.save_png(abs_dir.path_join(fname))
		print("  [SAVED] %s (%dx%d)" % [fname, img.get_width(), img.get_height()])
	return img


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("SKIP: OpenGL 3.3 required for capture")
		quit(0)
		return
	var abs_dir := ProjectSettings.globalize_path(OUT_DIR)
	DirAccess.make_dir_recursive_absolute(abs_dir)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(1600, 900))
	await _wait_frames(6)

	print("=== CAPTURE PHASE 8 COMICS & WATERFALL (mode=%s, groups=%s) ===" % [_mode, str(_groups)])
	if "river" in _groups:
		await _capture_river(abs_dir)
	if "comic" in _groups:
		await _capture_comic(abs_dir)
	print("=== CAPTURE PHASE 8 COMICS & WATERFALL DONE ===")
	quit(0)


func _capture_river(abs_dir: String) -> void:
	var rmap := RegionalMap25DScript.new()
	rmap.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(rmap)
	await _wait_frames(4)
	var encs := CampaignEncounterAtlas.get_era_encounters("pravek_ua")
	rmap.open_region("pravek_ua", {"era_cleared": {}}, "en")
	var diorama := rmap.get("_env_diorama") as Control
	var t_wait := 0.0
	while t_wait < 8.0:
		var sb = diorama.get("_staged_building") if is_instance_valid(diorama) else null
		if is_instance_valid(diorama) and not (sb is bool and sb):
			break
		await create_timer(0.2).timeout
		t_wait += 0.2
	await create_timer(1.2).timeout

	if is_instance_valid(diorama):
		# 1. Northern waterfall overview (strategic default zoom)
		diorama.call("set_camera_zoom", 0.42, true)
		diorama.call("set_camera_pan", Vector2(-21.5, -15.0), true)
		await _wait_frames(10)
		await _snap(abs_dir, "%s_river_wf_overview.png" % _mode)

		# 2. Northern waterfall close-up (max allowed zoom + scenic angled camera directly facing chute & plunge pool)
		diorama.call("set_camera_zoom", 0.52, true)
		diorama.call("set_camera_pan", Vector2(-22.5, -18.5), true)
		await _wait_frames(10)
		await _snap(abs_dir, "%s_river_wf_closeup.png" % _mode)

		# 2b. Direct scenic waterfall hero angle using real era camera temporarily overridden
		var cam := diorama.find_child("MapCamera", true, false) as Camera3D
		var svp := diorama.find_child("SubViewport", true, false) as SubViewport
		if is_instance_valid(cam):
			var prev_xf := cam.transform
			var wf := diorama.find_child("PrehistoricRiverWaterfall", true, false) as Node3D
			var wf_p := wf.global_position if is_instance_valid(wf) else Vector3(-24.8, 1.5, -20.0)
			cam.position = wf_p + Vector3(-5.5, 6.2, 13.5)
			cam.look_at(wf_p + Vector3(0.0, 1.0, -2.5), Vector3.UP)
			await _wait_frames(10)
			await _snap(abs_dir, "%s_river_wf_hero.png" % _mode)
			cam.transform = prev_xf

		# 3. Southern river exit
		diorama.call("set_camera_zoom", 0.34, true)
		diorama.call("set_camera_pan", Vector2(-18.0, 26.0), true)
		await _wait_frames(10)
		await _snap(abs_dir, "%s_river_south_exit.png" % _mode)

		# 4. Full river at min_zoom (0.34)
		diorama.call("set_camera_zoom", 0.34, true)
		diorama.call("set_camera_pan", Vector2(-21.0, 2.0), true)
		await _wait_frames(10)
		await _snap(abs_dir, "%s_river_full_minzoom.png" % _mode)

		# 5. Full river at default_zoom (0.42)
		diorama.call("set_camera_zoom", 0.42, true)
		diorama.call("set_camera_pan", Vector2(-21.0, 2.0), true)
		await _wait_frames(10)
		await _snap(abs_dir, "%s_river_full_default.png" % _mode)

		# 6. Bridge & both riverbanks (max_zoom 0.52)
		diorama.call("set_camera_zoom", 0.52, true)
		diorama.call("set_camera_pan", Vector2(-21.2, 2.6), true)
		await _wait_frames(10)
		await _snap(abs_dir, "%s_river_bridge_banks.png" % _mode)

	rmap.close_region()
	rmap.queue_free()
	await _wait_frames(4)


func _capture_comic(abs_dir: String) -> void:
	var cp := ComicPlayerScript.new()
	root.add_child(cp)
	await _wait_frames(4)
	cp.play_scene("COMIC_GLOBAL_OPENING", "en", true, false, false)
	await create_timer(0.8).timeout

	var panel_imgs: Array[Image] = []
	for pi in range(8):
		await _wait_frames(8)
		var img := await _snap(abs_dir, "%s_comic_p%d.png" % [_mode, pi + 1])
		if img != null and not img.is_empty():
			panel_imgs.append(img.duplicate())
		if pi == 7:
			# Capture 4 evenly spaced phases of the 24-frame P8 loop (f00, f06, f12, f18)
			var loops: Dictionary = cp.get("_cinema_fullframe_loops")
			if loops.has(7):
				var ld: Dictionary = loops[7]
				var fps := float(ld.get("fps", 14.0))
				for fi in [0, 6, 12, 18]:
					cp.set("_fx_time", (float(fi) + 0.1) / maxf(1.0, fps))
					await _wait_frames(6)
					await _snap(abs_dir, "%s_comic_p8_f%02d.png" % [_mode, fi])
		if pi < 7:
			cp.set("_advance_cooldown", 0.0)
			cp.advance_or_finish()
			await create_timer(0.45).timeout

	if panel_imgs.size() == 8:
		var tw := 480
		var th := 270
		var sheet := Image.create(tw * 4, th * 2, false, Image.FORMAT_RGBA8)
		for i in range(8):
			var im := panel_imgs[i].duplicate()
			im.convert(Image.FORMAT_RGBA8)
			im.resize(tw, th, Image.INTERPOLATE_LANCZOS)
			sheet.blit_rect(im, Rect2i(0, 0, tw, th), Vector2i((i % 4) * tw, (i / 4) * th))
		var sp_out := abs_dir.path_join("%s_comic_contact_sheet.png" % _mode)
		sheet.save_png(sp_out)
		print("  [SAVED] %s_comic_contact_sheet.png (%dx%d)" % [_mode, sheet.get_width(), sheet.get_height()])

	cp.stop_scene()
	cp.queue_free()
	await _wait_frames(4)
