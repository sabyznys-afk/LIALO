extends SceneTree

## Phase 6 Stage B Live OpenGL 3.3 (1920x1080) multi-frame visual capture.
## Saves PNGs to D:\downpour-godot\docs\reports\phase6_screenshots\

const LialoCatalog := preload("res://scripts/lialo_catalog.gd")
const SnakeLoadingScreenScript := preload("res://scripts/ui/snake_loading_screen.gd")
const SceneLoadingCoordinatorScript := preload("res://scripts/core/scene_loading_coordinator.gd")
const GlobalWorldGlobe3DScript := preload("res://scripts/ui/global_world_globe_3d.gd")
const ComicCutscenePlayerScript := preload("res://scripts/ui/comic_cutscene_player.gd")
const RegionalEnvDiorama25DScript := preload("res://scripts/ui/regional_env_diorama_25d.gd")
const CampaignEncounterAtlas := preload("res://scripts/campaign/campaign_encounter_atlas.gd")
const CampaignCameraConfig := preload("res://scripts/world/campaign_camera_config.gd")
const SuitIdentityRegistry := preload("res://scripts/core/suit_identity_registry.gd")
const LialoIcons := preload("res://scripts/ui/lialo_icons.gd")
const Toon := preload("res://scripts/toon_style.gd")
const WorldResourceManager := preload("res://scripts/world/world_resource_manager.gd")

const OUT_DIR := "res://docs/reports/phase6_screenshots"


func _init() -> void:
	create_timer(110.0).timeout.connect(func() -> void:
		push_error("TIMEOUT: capture_phase6_stage_b_visuals.gd")
		quit(124)
	)
	call_deferred("_run")


func _wait_frames(n: int) -> void:
	for _i in range(n):
		await process_frame


func _save(fname: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	if img != null and not img.is_empty():
		var full := ProjectSettings.globalize_path("%s/%s" % [OUT_DIR, fname])
		img.save_png(full)
		print("SAVED %s (%dx%d)" % [fname, img.get_width(), img.get_height()])


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	await _wait_frames(4)

	# 1. Loading Screen multi-frame animation proof (t0 -> t1 -> t2)
	var coord: SceneLoadingCoordinator = SceneLoadingCoordinatorScript.new()
	root.add_child(coord)
	await _wait_frames(2)
	var scr := coord.get_loading_screen()
	scr.begin_loading("ENTERING DUEL — ANCIENT EGYPT", "Building arena & opponent...", false, "Sandbox capture")
	await _wait_frames(12)
	scr.update_progress(0.24, "Preparing cards & arena...", "Step 1 / 4", false)
	await _wait_frames(2)
	await _save("b_loading_t0.png")
	for _i in range(18):
		scr._process(0.05)
	scr.update_progress(0.58, "Warming battle shaders...", "Step 2 / 4", false)
	await _wait_frames(2)
	await _save("b_loading_t1.png")
	for _i in range(22):
		scr._process(0.05)
	scr.update_progress(0.92, "Finalizing duel...", "Step 4 / 4", false)
	await _wait_frames(2)
	await _save("b_loading_t2.png")
	scr.cancel_loading()
	coord.queue_free()
	await _wait_frames(2)

	# 2. Demo Unlock: Fresh profile on 3D Globe with Ancient Egypt unlocked
	LialoCatalog._demo_build_override = 1
	var fresh_prof := LialoCatalog.get_default_profile()
	var globe := GlobalWorldGlobe3DScript.new()
	globe.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(globe)
	await _wait_frames(3)
	globe.open_atlas(fresh_prof, "en", -1)
	if globe.has_method("focus_era"):
		globe.call("focus_era", "antika", true)
	await _wait_frames(12)
	await _save("b_demo_globe_egypt_unlocked.png")
	globe.queue_free()
	LialoCatalog._demo_build_override = -1
	await _wait_frames(2)

	# 3. Opening Comic P5 & P8 multi-frame captures (inside CanvasLayer layer=96)
	var cl := CanvasLayer.new()
	cl.layer = 96
	root.add_child(cl)
	var cp := ComicCutscenePlayerScript.new()
	cl.add_child(cp)
	await _wait_frames(2)
	cp.play_scene("COMIC_GLOBAL_OPENING", "en", true, false, false)
	await _wait_frames(4)
	# Step to P5 (idx 4)
	for _i in range(4):
		cp.call("_reveal_next_panel")
		await _wait_frames(2)
	cp.set("_fx_time", 0.0)
	await _wait_frames(3)
	await _save("b_comic_p5_f0.png")
	cp.set("_fx_time", 0.8) # frame 8 @ 10 fps
	await _wait_frames(3)
	await _save("b_comic_p5_f8.png")
	# Step to P8 (idx 7)
	for _i in range(3):
		cp.call("_reveal_next_panel")
		await _wait_frames(2)
	cp.set("_fx_time", 0.0) # frame 0
	await _wait_frames(3)
	await _save("b_comic_p8_f0.png")
	cp.set("_fx_time", 8.0 / 14.0) # frame 8 @ 14 fps
	await _wait_frames(3)
	await _save("b_comic_p8_f8.png")
	cp.set("_fx_time", 16.0 / 14.0) # frame 16 @ 14 fps
	await _wait_frames(3)
	await _save("b_comic_p8_f16.png")
	cp.stop_scene()
	cl.queue_free()
	await _wait_frames(2)

	# 4. Global Campaign Camera Max Zoom-In across all 3 eras
	for eid in ["pravek_ua", "antika", "rim"]:
		var dio := RegionalEnvDiorama25DScript.new()
		dio.set_anchors_preset(Control.PRESET_FULL_RECT)
		root.add_child(dio)
		await _wait_frames(2)
		dio.set_active_viewport(true)
		var encs := CampaignEncounterAtlas.get_era_encounters(eid)
		dio.set_era(eid, encs)
		dio.focus_landmark(0, true)
		dio.set_camera_zoom(99.0, true) # clamps to restricted max_zoom
		await _wait_frames(10)
		var fname := "b_cam_maxzoom_%s.png" % ("pravek" if eid == "pravek_ua" else eid)
		await _save(fname)
		dio.queue_free()
		await _wait_frames(2)

	Toon.clear_caches()
	SuitIdentityRegistry.clear_cache()
	LialoIcons.clear_cache()
	WorldResourceManager.reset_shared_for_test()
	await _wait_frames(2)
	print("DONE capture_phase6_stage_b_visuals.gd")
	quit(0)
