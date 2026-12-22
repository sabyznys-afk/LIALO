extends SceneTree
## OpenGL 3.3 GPU visual capture script for Phase 8 Batch 1 (P0: P8-01, P8-02, P8-03).
## Writes PNG screenshots to docs/reports/phase8_b1_screenshots/.

const LialoCatalog := preload("res://scripts/lialo_catalog.gd")
const CampaignEncounterAtlas := preload("res://scripts/campaign/campaign_encounter_atlas.gd")
const GlobalWorldGlobe3DScript := preload("res://scripts/ui/global_world_globe_3d.gd")
const GlobeTravelTransitionScript := preload("res://scripts/world/globe_travel_transition.gd")
const SnakeLoadingScreenScript := preload("res://scripts/ui/snake_loading_screen.gd")
const RegionalMap25DScript := preload("res://scripts/ui/regional_map_25d.gd")
const RegionalEnvDiorama25DScript := preload("res://scripts/ui/regional_env_diorama_25d.gd")
const UiMotion := preload("res://scripts/ui/ui_motion.gd")

const OUT_DIR := "res://docs/reports/phase8_b1_screenshots"


func _init() -> void:
	create_timer(90.0).timeout.connect(func() -> void:
		push_error("TIMEOUT: capture_phase8_p0_visuals.gd exceeded 90s")
		quit(124)
	)
	call_deferred("_run")


func _save_shot(fname: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if img != null and not img.is_empty():
		var full := ProjectSettings.globalize_path(OUT_DIR + "/" + fname)
		img.save_png(full)
		print("  [SAVED] %s (%dx%d)" % [fname, img.get_width(), img.get_height()])


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("SKIP: capture_phase8_p0_visuals.gd requires GPU renderer")
		quit(0)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	UiMotion.set_reduced_motion(false)
	LialoCatalog._demo_build_override = 1
	var fresh_prof := LialoCatalog.get_default_profile()

	root.size = Vector2i(1366, 768)

	# 1. P8-01 Demo Globe showing pravek_ua, antika, rim ALL unlocked & Rome selected
	var globe := GlobalWorldGlobe3DScript.new()
	globe.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(globe)
	await process_frame
	globe.open_atlas(fresh_prof, "en", 2)  # select Imperial Rome (rim)
	for _i in range(6):
		await process_frame
	await _save_shot("p8_01_demo_globe_rome_unlocked.png")

	# 2. P8-02 Travel transition mid-cloud-pass spinner centered
	var tt := GlobeTravelTransitionScript.new()
	tt.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(tt)
	tt.start_travel("rim", globe, "en", null, "")
	for _i in range(18):
		tt.step_transition(0.05)
	for _i in range(3):
		await process_frame
	await _save_shot("p8_02_travel_mid.png")
	tt.cancel_transition()
	tt.queue_free()
	globe.queue_free()
	await process_frame

	# 3. P8-02 Loading screen at 1366x768 and 1920x1080
	var scr: SnakeLoadingScreen = SnakeLoadingScreenScript.new()
	root.add_child(scr)
	await process_frame
	scr.begin_loading("IMPERIAL ROME", "Preparing opponent...", false, "FUJIRA STUDIOS  •  LIALO")
	scr.update_progress(0.62, "Building arena & opponent...")
	for _i in range(8):
		await process_frame
	await _save_shot("p8_02_loading_1366.png")

	root.size = Vector2i(1920, 1080)
	for _i in range(6):
		await process_frame
	await _save_shot("p8_02_loading_1920.png")
	scr.cancel_loading()
	scr.queue_free()
	root.size = Vector2i(1366, 768)
	await process_frame

	# 4. P8-01 Rome regional map entered directly from fresh Demo profile
	var rmap := RegionalMap25DScript.new()
	rmap.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(rmap)
	await process_frame
	rmap.open_region("rim", fresh_prof, "en")
	for _i in range(8):
		await process_frame
	await _save_shot("p8_01_rome_map_entered.png")

	# 5. P8-02 & P8-03 Prehistoric Ukraine normal overview
	rmap.open_region("pravek_ua", fresh_prof, "en")
	for _i in range(8):
		await process_frame
	await _save_shot("p8_03_pravek_overview.png")

	# 6. P8-03 Low-angle close-ups directly on the diorama camera
	var diorama := rmap.get("_env_diorama") as Node
	if diorama != null:
		var cam := diorama.get("_cam") as Camera3D
		var pts: Array[Vector3] = diorama.call("get_landmark_world_positions")
		# Disable diorama _process temporarily so camera holds exact close-up angles
		diorama.set_process(false)
		if is_instance_valid(cam) and pts.size() >= 4:
			# PRV_04_FOREST_EDGE low-angle (clear of foreground boulders)
			var p4 := pts[3]
			cam.position = p4 + Vector3(-2.6, 3.6, 6.2)
			cam.look_at(p4 + Vector3(0.0, 0.35, 0.0), Vector3.UP)
			await _save_shot("p8_03_prv04_low_angle.png")

			# Bridge rocks & ramp sills low-angle
			var br_pos: Vector3 = diorama.get("_pravek_bridge_pos")
			if br_pos.x > -500.0:
				cam.position = br_pos + Vector3(4.5, 2.0, 5.2)
				cam.look_at(br_pos + Vector3(0.0, 0.3, 0.0), Vector3.UP)
				await _save_shot("p8_03_bridge_rocks_low_angle.png")

			# PRV_03_IVORY_TRIAL + nearby sloped terrain low-angle
			var p3 := pts[2]
			cam.position = p3 + Vector3(4.8, 2.1, 5.4)
			cam.look_at(p3 + Vector3(0.0, 0.45, 0.0), Vector3.UP)
			await _save_shot("p8_03_props_low_angle.png")

	rmap.close_region()
	rmap.queue_free()
	await process_frame
	print("=== capture_phase8_p0_visuals.gd COMPLETE ===")
	quit(0)
