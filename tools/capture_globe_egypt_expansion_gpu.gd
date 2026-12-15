extends SceneTree
## OpenGL 3.3 GPU Capture & Performance Benchmark for World Globe + Egypt Expansion.
## Run WITHOUT --headless using --rendering-driver opengl3:
##   Godot --rendering-driver opengl3 --path D:\downpour-godot --script res://tools/capture_globe_egypt_expansion_gpu.gd -- --res=1920x1080

const GlobalWorldGlobe3D := preload("res://scripts/ui/global_world_globe_3d.gd")
const RegionalMap25D := preload("res://scripts/ui/regional_map_25d.gd")
const RegionalEnvDiorama25D := preload("res://scripts/ui/regional_env_diorama_25d.gd")
const EgyptCampaignWorldBuilder := preload("res://scripts/world/egypt_campaign_world_builder.gd")
const WorldResourceManager := preload("res://scripts/world/world_resource_manager.gd")

const PERF_JSON_PATH := "res://reports/globe_egypt_expansion_perf.json"

var _res_w: int = 1920
var _res_h: int = 1080
var _out_dir: String = ""


func _init() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--res="):
			var parts := arg.substr(6).split("x")
			if parts.size() == 2:
				_res_w = clampi(int(parts[0]), 640, 3840)
				_res_h = clampi(int(parts[1]), 480, 2160)
	create_timer(110.0).timeout.connect(func() -> void:
		print("FAIL: capture_globe_egypt_expansion_gpu timed out (110s)")
		quit(124)
	)
	call_deferred("_run")


func _wait_frames(n: int = 6) -> void:
	for _i in range(n):
		await process_frame
	await RenderingServer.frame_post_draw


func _save_shot(filename: String) -> void:
	await _wait_frames(8)
	var img := root.get_viewport().get_texture().get_image()
	if img == null or img.is_empty():
		push_error("Empty viewport image for " + filename)
		return
	var full_path := _out_dir.path_join(filename)
	var err := img.save_png(full_path)
	print("CAPTURE [%dx%d] %s -> err=%d" % [_res_w, _res_h, full_path, err])


func _measure_60_frames(label: String) -> Dictionary:
	var frame_ms: Array[float] = []
	var prev_us := Time.get_ticks_usec()
	for _i in range(60):
		await process_frame
		var now_us := Time.get_ticks_usec()
		var dt_ms := float(now_us - prev_us) / 1000.0
		prev_us = now_us
		frame_ms.append(maxf(0.1, dt_ms))
	var sorted := frame_ms.duplicate()
	sorted.sort()
	var sum_ms := 0.0
	for v in frame_ms:
		sum_ms += v
	var avg_ms := sum_ms / float(frame_ms.size())
	var p99_ms := float(sorted[mini(sorted.size() - 1, int(floor(float(sorted.size()) * 0.98)))])
	var avg_fps := 1000.0 / maxf(0.01, avg_ms)
	var p01_fps := 1000.0 / maxf(0.01, p99_ms)
	return {
		"label": label,
		"avg_fps": snappedf(avg_fps, 0.1),
		"p01_fps": snappedf(p01_fps, 0.1),
		"avg_frame_ms": snappedf(avg_ms, 0.01),
		"p99_frame_ms": snappedf(p99_ms, 0.01),
		"draw_calls": int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		"vram_mb": snappedf(float(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)) / (1024.0 * 1024.0), 0.1),
	}


func _capture_archetype_showcase() -> void:
	var sub := Control.new()
	sub.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(sub)

	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.12, 0.09, 0.06, 1.0)
	sub.add_child(bg)

	var svc := SubViewportContainer.new()
	svc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	svc.stretch = true
	sub.add_child(svc)

	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svc.add_child(vp)

	var world_root := Node3D.new()
	vp.add_child(world_root)

	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.24, 0.36, 0.56)
	sky_mat.sky_horizon_color = Color(0.92, 0.78, 0.54)
	sky_mat.ground_horizon_color = Color(0.84, 0.68, 0.44)
	sky_mat.ground_bottom_color = Color(0.45, 0.32, 0.18)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.75
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	var wenv := WorldEnvironment.new()
	wenv.environment = env
	world_root.add_child(wenv)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-34.0, 32.0, 0.0)
	sun.light_color = Color(1.0, 0.91, 0.72)
	sun.light_energy = 1.45
	sun.shadow_enabled = true
	world_root.add_child(sun)

	var floor_mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(36.0, 24.0)
	floor_mi.mesh = pm
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color(0.76, 0.62, 0.40)
	fmat.roughness = 0.90
	if ResourceLoader.exists("res://assets/textures/environments/egypt_stage1/egypt_dune_sand_albedo.png"):
		fmat.albedo_texture = ResourceLoader.load("res://assets/textures/environments/egypt_stage1/egypt_dune_sand_albedo.png") as Texture2D
		fmat.uv1_scale = Vector3(10.0, 8.0, 1.0)
	floor_mi.material_override = fmat
	world_root.add_child(floor_mi)

	var cam := Camera3D.new()
	cam.fov = 36.0
	cam.position = Vector3(0.0, 12.6, 22.8)
	world_root.add_child(cam)
	cam.look_at(Vector3(0.0, 0.3, 0.3), Vector3.UP)

	var label_overlay := Control.new()
	label_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sub.add_child(label_overlay)

	var title := Label.new()
	title.text = "EGYPTIAN ARCHITECTURAL ARCHETYPES (13 DISTINCT KITS)"
	title.position = Vector2(28, 16)
	title.add_theme_font_size_override("font_size", 24 if _res_w >= 1600 else 18)
	title.add_theme_color_override("font_color", Color(0.96, 0.85, 0.52))
	title.add_theme_color_override("font_outline_color", Color(0.08, 0.05, 0.03))
	title.add_theme_constant_override("outline_size", 4)
	label_overlay.add_child(title)

	# Temporary material helper via Diorama instance
	var mat_helper := RegionalEnvDiorama25D.new()
	mat_helper.visible = false
	root.add_child(mat_helper)

	var rows := [
		["egypt_residential_house", "egypt_admin_palace", "egypt_temple_complex", "egypt_pyramid_complex"],
		["egypt_step_pyramid", "egypt_obelisk_precinct", "egypt_tomb_complex", "egypt_marketplace", "egypt_granary_complex"],
		["egypt_fortress_tower", "egypt_oasis_settlement", "egypt_river_port", "egypt_monumental_gateway"],
	]
	var row_z := [-4.6, 0.2, 5.0]
	var idx_num := 0

	for ri in range(rows.size()):
		var row: Array = rows[ri]
		var spacing := 3.65
		var start_x := -0.5 * float(row.size() - 1) * spacing
		for ci in range(row.size()):
			idx_num += 1
			var arch := String(row[ci])
			var glb_path := "%s%s.glb" % [EgyptCampaignWorldBuilder.EGYPT_KIT_DIR, arch]
			var px := start_x + float(ci) * spacing
			var pz := float(row_z[ri])
			var pos3 := Vector3(px, 0.0, pz)
			if ResourceLoader.exists(glb_path):
				var packed := ResourceLoader.load(glb_path) as PackedScene
				if packed != null:
					var inst := packed.instantiate() as Node3D
					inst.position = pos3
					inst.rotation.y = -0.35 if arch == "egypt_tomb_complex" else 0.42
					inst.scale = Vector3.ONE * 1.08
					mat_helper._apply_woodcut_kit_materials(inst, "antika", Color(0.92, 0.78, 0.44))
					world_root.add_child(inst)
			# Small sandy plinth beneath each archetype
			var pl := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 1.22; cm.bottom_radius = 1.32; cm.height = 0.08; cm.radial_segments = 16
			pl.mesh = cm
			var pmat := StandardMaterial3D.new()
			pmat.albedo_color = Color(0.64, 0.50, 0.34)
			pmat.roughness = 0.88
			pl.material_override = pmat
			pl.position = Vector3(px, 0.02, pz)
			world_root.add_child(pl)

			var short_name := arch.replace("egypt_", "").replace("_", " ").capitalize()
			var l3d := Label3D.new()
			l3d.text = "%d. %s" % [idx_num, short_name]
			l3d.font_size = 64
			l3d.pixel_size = 0.0046
			l3d.modulate = Color(0.99, 0.93, 0.76)
			l3d.outline_modulate = Color(0.06, 0.04, 0.02, 0.96)
			l3d.outline_size = 14
			l3d.no_depth_test = true
			l3d.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			l3d.position = pos3 + Vector3(0.0, 0.15, 1.42)
			world_root.add_child(l3d)

	await _save_shot("09_egypt_architecture_archetypes_showcase.png")
	mat_helper.queue_free()
	sub.queue_free()
	await _wait_frames(3)


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(_res_w, _res_h))
	root.size = Vector2i(_res_w, _res_h)
	_out_dir = ProjectSettings.globalize_path("res://reports/globe_egypt_expansion/%dx%d" % [_res_w, _res_h])
	DirAccess.make_dir_recursive_absolute(_out_dir)

	var prof := {
		"gold": 640,
		"era_cleared": {"antika": true, "rim": true},
		"era_encounter_idx": {"antika": 3},
		"revealed_routes": ["antika_to_rim"],
		"difficulty": "traveler",
	}

	# --- PART A: WORLD GLOBE & SPACE ENVIRONMENT ---
	var globe := GlobalWorldGlobe3D.new()
	globe.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(globe)
	await _wait_frames(4)

	globe.open_atlas(prof, "en", -1)
	globe.select_era("antika")
	globe._cam_yaw = globe._cam_yaw_target
	globe._cam_pitch = globe._cam_pitch_target
	globe._cam_dist = GlobalWorldGlobe3D.CAM_DIST_DEFAULT
	globe._cam_dist_target = GlobalWorldGlobe3D.CAM_DIST_DEFAULT
	globe._update_camera_transform()
	globe._sync_pin_positions()
	await _wait_frames(10)

	await _save_shot("01_globe_full_in_space.png")
	var perf_globe := await _measure_60_frames("globe_space_%dx%d" % [_res_w, _res_h])

	# 02: Celestial background unobstructed (wide orbital angle highlighting Moon, Sun corona, galaxies, nebulae, asteroids)
	if is_instance_valid(globe._dossier_panel):
		globe._dossier_panel.visible = false
	globe._zoom_locked_to_selection = false
	globe._cam_dist = 20.2
	globe._cam_dist_target = 20.2
	globe._cam_yaw = globe._cam_yaw_target - 0.48
	globe._cam_yaw_target = globe._cam_yaw
	globe._cam_pitch = 0.24
	globe._cam_pitch_target = 0.24
	globe._update_camera_transform()
	globe._sync_pin_positions()
	await _save_shot("02_globe_celestial_background.png")

	# 03: Globe close-up zoom onto Egypt with GIS LOD tile + Nano Banana detail textures (Mediterranean + Nile + Red Sea + curvature)
	globe.zoom_to_region("antika", 7.85, true)
	await _wait_frames(18)
	var lod_s = globe.get_planet_lod_streamer()
	var lod_telemetry := lod_s.get_telemetry() if lod_s != null else {}
	await _save_shot("03_globe_zoom_closeup_egypt.png")

	globe.close_atlas()
	globe.queue_free()
	await _wait_frames(4)

	# --- PART B: EGYPT CAMPAIGN VISUAL EXPANSION ---
	var rmap := RegionalMap25D.new()
	rmap.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(rmap)
	await _wait_frames(4)
	rmap.open_region("antika", prof, "en")
	rmap.select_stage(0, false)
	var diorama := rmap.get_node_or_null("TopDownEnvDiorama25D") as RegionalEnvDiorama25D
	await _wait_frames(12)

	# 05: Linear campaign route WITH full HUD, pins, chevrons & START/FINAL badges
	diorama.set_camera_zoom(0.40, true)
	diorama.set_camera_pan(Vector2(2.0, 2.0), true)
	rmap._layout_pins()
	await _save_shot("05_egypt_linear_route.png")

	# 04: Unobstructed Egypt Campaign wide multi-biome overview (HUD, pins, and trail hidden)
	if is_instance_valid(rmap._hud):
		rmap._hud.visible = false
	if is_instance_valid(rmap._pins_layer):
		rmap._pins_layer.visible = false
	if is_instance_valid(rmap._trail_canvas):
		rmap._trail_canvas.visible = false
	diorama.set_camera_zoom(0.35, true)
	diorama.set_camera_pan(Vector2(0.0, 0.0), true)
	await _save_shot("04_egypt_campaign_overview.png")
	var perf_egypt := await _measure_60_frames("egypt_campaign_%dx%d" % [_res_w, _res_h])

	# 06: Dunes, sandstone cliffs & dry wadi close-up (distinct from oasis)
	diorama.set_camera_zoom(1.45, true)
	diorama.set_camera_pan(Vector2(-32.0, 15.0), true)
	await _save_shot("06_egypt_terrain_dunes_cliffs_closeup.png")

	# 07: Depressed Oasis close-up
	diorama.set_camera_zoom(2.10, true)
	diorama.set_camera_pan(Vector2(-24.2, -12.0), true)
	await _save_shot("07_egypt_oasis_closeup.png")

	# 08: Pyramid Complex & Necropolis Plateau close-up
	diorama.set_camera_zoom(1.18, true)
	diorama.set_camera_pan(Vector2(30.0, -7.5), true)
	await _save_shot("08_egypt_pyramid_complex_closeup.png")

	# 10: High-zoom Nile port, settlement & material detail close-up
	diorama.set_camera_zoom(2.55, true)
	diorama.set_camera_pan(Vector2(-8.2, 1.5), true)
	await _save_shot("10_egypt_closeup_zoom_quality.png")

	var egypt_metrics := diorama.get_egypt_world_metrics()
	rmap.close_region()
	rmap.queue_free()
	await _wait_frames(4)

	# 09: Dedicated 13-Archetype Side-by-Side Architecture Showcase
	await _capture_archetype_showcase()

	# Save benchmark telemetry
	var perf_abs := ProjectSettings.globalize_path(PERF_JSON_PATH)
	DirAccess.make_dir_recursive_absolute(perf_abs.get_base_dir())
	var doc := {}
	if FileAccess.file_exists(PERF_JSON_PATH):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PERF_JSON_PATH))
		if parsed is Dictionary:
			doc = parsed as Dictionary
	doc["%dx%d" % [_res_w, _res_h]] = {
		"globe": perf_globe,
		"egypt": perf_egypt,
		"lod_streamer": lod_telemetry,
		"wrm_telemetry": WorldResourceManager.shared().get_telemetry(),
		"egypt_metrics": egypt_metrics,
	}
	var f := FileAccess.open(PERF_JSON_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(doc, "\t"))
		f.close()

	print("PERF [%dx%d] globe=%.1f fps (p01=%.1f, dc=%d) egypt=%.1f fps (p01=%.1f, dc=%d)" % [
		_res_w, _res_h,
		float(perf_globe["avg_fps"]), float(perf_globe["p01_fps"]), int(perf_globe["draw_calls"]),
		float(perf_egypt["avg_fps"]), float(perf_egypt["p01_fps"]), int(perf_egypt["draw_calls"]),
	])
	quit(0)
