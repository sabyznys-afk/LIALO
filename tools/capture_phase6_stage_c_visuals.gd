extends SceneTree

## Phase 6 Stage C Live OpenGL 3.3 (1920x1080) visual capture.
## Saves PNGs to D:\downpour-godot\docs\reports\phase6_screenshots\

const RegionalEnvDiorama25DScript := preload("res://scripts/ui/regional_env_diorama_25d.gd")
const CampaignEncounterAtlas := preload("res://scripts/campaign/campaign_encounter_atlas.gd")
const Toon := preload("res://scripts/toon_style.gd")
const CampaignAssetRegistry := preload("res://scripts/world/campaign_asset_registry.gd")

const OUT_DIR := "res://docs/reports/phase6_screenshots"


func _init() -> void:
	create_timer(110.0).timeout.connect(func() -> void:
		push_error("TIMEOUT: capture_phase6_stage_c_visuals.gd")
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

	# 1. Prehistoric Ukraine captures
	var dio := RegionalEnvDiorama25DScript.new()
	dio.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dio)
	await _wait_frames(2)
	dio.set_active_viewport(true)
	var prv_encs := CampaignEncounterAtlas.get_era_encounters("pravek_ua")
	dio.set_era("pravek_ua", prv_encs)
	dio.set_camera_pan(Vector2(0.0, -2.0), true)
	dio.set_camera_zoom(0.40, true)
	await _wait_frames(14)
	await _save("c_pravek_overview.png")

	# Direct after-comparison to b_cam_maxzoom_pravek.png centered on the river bridge!
	var br_pos: Vector3 = dio.get("_pravek_bridge_pos")
	dio.set_camera_pan(Vector2(br_pos.x, br_pos.z), true)
	dio.set_camera_zoom(0.78, true)
	await _wait_frames(10)
	await _save("c_pravek_bridge_closeup.png")

	# Elevated rolling hills, ridges & sunlit valleys
	dio.set_camera_pan(Vector2(4.0, -10.0), true)
	dio.set_camera_zoom(0.62, true)
	await _wait_frames(10)
	await _save("c_pravek_terrain_hills.png")

	# 2. Imperial Rome captures
	var rim_encs := CampaignEncounterAtlas.get_era_encounters("rim")
	dio.set_era("rim", rim_encs)
	dio.set_camera_pan(Vector2(-4.0, -1.0), true)
	dio.set_camera_zoom(0.40, true)
	await _wait_frames(14)
	await _save("c_rome_overview.png")

	# Northern Apennine irregular ridged mountains
	dio.set_camera_pan(Vector2(6.0, -13.0), true)
	dio.set_camera_zoom(0.56, true)
	await _wait_frames(10)
	await _save("c_rome_mountains.png")

	# Tyrrhenian Sea shader + sunlit drifting clouds
	dio.set_camera_pan(Vector2(-26.0, 2.0), true)
	dio.set_camera_zoom(0.52, true)
	await _wait_frames(10)
	await _save("c_rome_sea_and_clouds.png")

	dio.queue_free()
	Toon.clear_caches()
	CampaignAssetRegistry.clear_runtime_caches()
	await _wait_frames(2)
	print("DONE capture_phase6_stage_c_visuals.gd")
	quit(0)
