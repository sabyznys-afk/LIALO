extends SceneTree

const GeographicLocator := preload("res://scripts/world/geographic_locator.gd")
const GlobeScript := preload("res://scripts/ui/global_world_globe_3d.gd")
const RegionalMapScript := preload("res://scripts/ui/regional_map_25d.gd")
const Catalog := preload("res://scripts/lialo_catalog.gd")
const UiMotion := preload("res://scripts/ui/ui_motion.gd")
const SHOTS_DIR := "C:/Users/lostv/.gemini/antigravity/brain/fb23e0e0-e78d-4666-9226-d1abfa3868fa/neon_globe_regional_shots"


func _init() -> void:
	create_timer(60.0).timeout.connect(func():
		printerr("TIMEOUT: capture_neon_globe_regional_qa exceeded 60s")
		quit(124)
	)
	call_deferred("_run")


func _wait_frames(n: int = 4) -> void:
	for _i in range(n):
		await process_frame


func _save_shot(name_png: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	DirAccess.make_dir_recursive_absolute(SHOTS_DIR)
	await _wait_frames(6)
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	var out_p := SHOTS_DIR + "/" + name_png
	img.save_png(out_p)
	print("Saved GPU shot: %s (%dx%d)" % [out_p, img.get_width(), img.get_height()])


func _set_res(w: int, h: int) -> void:
	root.size = Vector2i(w, h)
	DisplayServer.window_set_size(Vector2i(w, h))
	await _wait_frames(3)


func _make_cleared_prof() -> Dictionary:
	var p := Catalog.get_default_profile()
	p["unlocked_eras"] = ["antika", "rim", "stredovek"]
	p["visited_eras"] = ["antika", "rim"]
	p["era_cleared"] = {"antika": true, "rim": false}
	p["era_stage"] = {"antika": 9, "rim": 9}
	return p


func _make_stage0_prof() -> Dictionary:
	var p := Catalog.get_default_profile()
	p["unlocked_eras"] = ["antika"]
	p["visited_eras"] = ["antika"]
	p["era_cleared"] = {"antika": false}
	p["era_stage"] = {"antika": 0}
	return p


func _run() -> void:
	print("=== CAPTURE NEON GLOBE & REGIONAL QA ===")
	UiMotion.set_reduced_motion(true)
	var prof_built := _make_cleared_prof()
	var prof_stage0 := _make_stage0_prof()

	var globe := GlobeScript.new()
	root.add_child(globe)
	globe.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	globe.open_atlas(prof_built, "en")

	# Verify interactive anti-empty-void zoom clamp + hub steering (3 scrolls in mid-Atlantic void stays >= 44.0 and steers toward unlocked hub)
	globe.set("_cam_dist_target", 46.0)
	globe.set("_cam_dist", 46.0)
	globe.set("_cam_yaw_target", deg_to_rad(-38.0))
	globe.set("_cam_pitch_target", deg_to_rad(5.0))
	for _z in range(3):
		globe.zoom_scroll_step(-1.0)
	var void_dist := float(globe.get("_cam_dist_target"))
	var steered_lon_deg := rad_to_deg(float(globe.get("_cam_yaw_target")))
	print("CHECK anti_empty_void_zoom_dist=%.2f steered_lon=%.2f (expected >= 44.0 and > -38.0)" % [void_dist, steered_lon_deg])
	if void_dist < 44.0 or steered_lon_deg <= -38.0:
		printerr("FAIL: anti-empty-void zoom/steering failed (dist=%.2f, lon=%.2f)" % [void_dist, steered_lon_deg])
		quit(1)

	# 1. 1920x1080 Full Earth (Expanded Europe + Dense Africa/Asia Clouds)
	await _set_res(1920, 1080)
	globe.set("_cam_dist_target", 108.0)
	globe.set("_cam_dist", 108.0)
	globe.set("_cam_yaw_target", deg_to_rad(18.0))
	globe.set("_cam_yaw", deg_to_rad(18.0))
	globe.set("_cam_pitch_target", deg_to_rad(30.0))
	globe.set("_cam_pitch", deg_to_rad(30.0))
	globe.call("_update_camera_transform")
	globe.call("_sync_pin_positions")
	await _save_shot("1920x1080_01_globe_expanded_europe_full.png")

	# 2. 1920x1080 Close-Up Enlarged Europe & Italy (52 deg tilt + Zoom Detail Bloom)
	var w_eu := GeographicLocator.stylize_lat_lon(45.5, 13.5)
	globe.set("_cam_dist_target", 33.0)
	globe.set("_cam_dist", 33.0)
	globe.set("_cam_yaw_target", deg_to_rad(w_eu.y))
	globe.set("_cam_yaw", deg_to_rad(w_eu.y))
	globe.set("_cam_pitch_target", deg_to_rad(w_eu.x))
	globe.set("_cam_pitch", deg_to_rad(w_eu.x))
	globe.call("_update_camera_transform")
	globe.call("_sync_pin_positions")
	await _save_shot("1920x1080_02_globe_europe_zoomed_detail.png")

	# 3. 1920x1080 Egypt & Nile Bridge + Hover Dossier
	var w_eg := GeographicLocator.stylize_lat_lon(27.5, 30.8)
	globe.set("_cam_dist_target", 36.0)
	globe.set("_cam_dist", 36.0)
	globe.set("_cam_yaw_target", deg_to_rad(w_eg.y))
	globe.set("_cam_yaw", deg_to_rad(w_eg.y))
	globe.set("_cam_pitch_target", deg_to_rad(w_eg.x))
	globe.set("_cam_pitch", deg_to_rad(w_eg.x))
	globe.set("_hovered_idx", 0)
	globe.call("_focus_era", 0, false)
	globe.set("_cam_dist_target", 36.0)
	globe.set("_cam_dist", 36.0)
	globe.call("_reveal_dossier_panel")
	globe.call("_update_camera_transform")
	globe.call("_sync_pin_positions")
	await _save_shot("1920x1080_03_globe_egypt_bridge_hover.png")

	# 4. 1366x768 Globe Europe Overview
	await _set_res(1366, 768)
	globe.set("_hovered_idx", -1)
	globe.set("_keyboard_dossier_active", false)
	globe.call("_sync_hover_dossier_visibility")
	globe.set("_cam_dist_target", 52.0)
	globe.set("_cam_dist", 52.0)
	globe.set("_cam_yaw_target", deg_to_rad(w_eu.y))
	globe.set("_cam_yaw", deg_to_rad(w_eu.y))
	globe.set("_cam_pitch_target", deg_to_rad(w_eu.x))
	globe.set("_cam_pitch", deg_to_rad(w_eu.x))
	globe.call("_update_camera_transform")
	globe.call("_sync_pin_positions")
	await _save_shot("1366x768_01_globe_europe_overview.png")

	globe.close_atlas()
	globe.queue_free()
	await _wait_frames(3)

	# 3-5 & 7-8: Regional Maps (Egypt Built, Egypt Constructing, Rome Built)
	var rmap := RegionalMapScript.new()
	root.add_child(rmap)
	rmap.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	await _set_res(1920, 1080)
	rmap.open_region("antika", prof_built, "en")
	rmap.set_camera_zoom(1.15, true)
	await _wait_frames(6)
	await _save_shot("1920x1080_03_egypt_regional_built.png")

	rmap.open_region("antika", prof_stage0, "en")
	rmap.set_camera_zoom(1.15, true)
	await _wait_frames(6)
	await _save_shot("1920x1080_04_egypt_regional_constructing.png")

	rmap.open_region("rim", prof_built, "en")
	rmap.set_camera_zoom(1.15, true)
	await _wait_frames(6)
	await _save_shot("1920x1080_05_rome_regional_built.png")

	await _set_res(1366, 768)
	rmap.open_region("antika", prof_built, "en")
	rmap.set_camera_zoom(1.10, true)
	await _wait_frames(6)
	await _save_shot("1366x768_02_egypt_regional.png")

	rmap.open_region("rim", prof_built, "en")
	rmap.set_camera_zoom(1.10, true)
	await _wait_frames(6)
	await _save_shot("1366x768_03_rome_regional.png")

	rmap.queue_free()
	print("CAPTURE_NEON_QA_DONE")
	quit(0)
