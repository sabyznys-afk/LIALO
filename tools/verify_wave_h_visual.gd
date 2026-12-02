extends SceneTree

const SAVE_DIR := "res://screenshots/wave_h_qa"

func _initialize() -> void:
	call_deferred("_capture")


func _ensure_dir() -> void:
	var abs_dir := ProjectSettings.globalize_path(SAVE_DIR)
	DirAccess.make_dir_recursive_absolute(abs_dir)


func _snap(filename: String) -> void:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if img != null:
		var abs_path := ProjectSettings.globalize_path(SAVE_DIR + "/" + filename)
		img.save_png(abs_path)
		print("SAVED: " + abs_path)


func _capture() -> void:
	_ensure_dir()
	root.size = Vector2i(1280, 720)

	# 1. 3D Remastered Cards with MAGE (1), KNIGHT (2), THIEF (4) Class Shaders + Halos + Studs
	var scene3d := Node3D.new()
	root.add_child(scene3d)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.055, 0.042, 0.032)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.95, 0.88, 0.76)
	env.ambient_light_energy = 1.05
	var we := WorldEnvironment.new()
	we.environment = env
	scene3d.add_child(we)

	var key_light := DirectionalLight3D.new()
	key_light.rotation_degrees = Vector3(-35.0, 26.0, 0.0)
	key_light.light_energy = 1.65
	scene3d.add_child(key_light)

	var cam := Camera3D.new()
	cam.position = Vector3(0.0, 0.10, 1.38)
	cam.fov = 42.0
	scene3d.add_child(cam)
	cam.look_at(Vector3.ZERO, Vector3.UP)

	var card_fx_sh := load("res://shaders/card_fx.gdshader") as Shader
	var halo_sh := load("res://shaders/card_class_halo.gdshader") as Shader
	var specs := [
		{"tex": "res://assets/cards/CERVEN_7.png", "ed": 1, "x": -0.44, "halo": true, "col": Color(0.24, 0.72, 1.0), "accent": Color(0.28, 0.82, 1.0)},
		{"tex": "res://assets/cards/ZELEN_K.png",  "ed": 2, "x":  0.00, "halo": false, "col": Color(0.84, 0.88, 0.94), "accent": Color(0.92, 0.94, 0.98)},
		{"tex": "res://assets/cards/GULA_E.png",   "ed": 4, "x":  0.44, "halo": true, "col": Color(0.16, 0.92, 0.48), "accent": Color(0.22, 0.96, 0.56)},
	]
	for sp in specs:
		var holder := Node3D.new()
		holder.position = Vector3(float(sp["x"]), 0.0, 0.0)
		scene3d.add_child(holder)

		var q := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(0.32, 0.48)
		q.mesh = qm
		var mat := ShaderMaterial.new()
		mat.shader = card_fx_sh
		mat.set_shader_parameter("use_texture", true)
		mat.set_shader_parameter("albedo_tex", load(str(sp["tex"])) as Texture2D)
		mat.set_shader_parameter("edition_id", int(sp["ed"]))
		mat.set_shader_parameter("hover_glow", 0.55)
		mat.set_shader_parameter("accent_color", sp["accent"] as Color)
		q.material_override = mat
		holder.add_child(q)

		if bool(sp["halo"]):
			var hq := MeshInstance3D.new()
			var hqm := QuadMesh.new()
			hqm.size = Vector2(0.41, 0.58)
			hq.mesh = hqm
			hq.position = Vector3(0.0, 0.0, -0.006)
			var hmat := ShaderMaterial.new()
			hmat.shader = halo_sh
			hmat.set_shader_parameter("class_mode", int(sp["ed"]))
			hmat.set_shader_parameter("hover_boost", 0.6)
			hmat.set_shader_parameter("aura_color", sp["col"] as Color)
			hq.material_override = hmat
			holder.add_child(hq)
		elif int(sp["ed"]) == 2:
			for sx in [-0.145, 0.145]:
				for sy in [-0.225, 0.225]:
					var stud := MeshInstance3D.new()
					var sm := CylinderMesh.new()
					sm.top_radius = 0.011; sm.bottom_radius = 0.013; sm.height = 0.012
					stud.mesh = sm
					stud.rotation_degrees = Vector3(90.0, 0.0, 0.0)
					stud.position = Vector3(sx, sy, 0.005)
					var smat := StandardMaterial3D.new()
					smat.albedo_color = Color(0.84, 0.86, 0.90)
					smat.metallic = 0.95; smat.roughness = 0.24
					stud.material_override = smat
					holder.add_child(stud)

	await _snap("01_cards_classes.png")
	scene3d.queue_free()
	await process_frame

	# 2. Unified Woodcut Regional Map + Living Architectural Cities
	var rmap: Control = load("res://scripts/ui/regional_map_25d.gd").new()
	root.add_child(rmap)
	rmap.call("open_region", "rim", {"era_stage": {"rim": 2}, "era_cleared": {}}, "cs")
	await _snap("02_map_unified_cities.png")
	rmap.queue_free()
	await process_frame

	# 3. Pure Lag-Free Spinning-Eye Ouroboros Loading Screen
	var snake: CanvasLayer = load("res://scripts/ui/snake_loading_screen.gd").new()
	root.add_child(snake)
	snake.configure_transition("KAPITOLA III — KRÁLOVSKÁ CESTA", Callable(), 4.0, -40.0)
	for _i in range(28):
		snake._process(0.03)
	await _snap("03_loading_spinning_eye.png")
	snake.queue_free()
	await process_frame

	# 4. Out-Zoomed Power Cards (SPEC_STORM & SPEC_VAMPIRE)
	var pv_scene := Node3D.new()
	root.add_child(pv_scene)
	var pv_cam := Camera3D.new()
	pv_scene.add_child(pv_cam)
	var pv_overlay := Control.new()
	pv_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(pv_overlay)

	for pair in [["SPEC_STORM", "04_power_storm_outzoom.png"], ["SPEC_VAMPIRE", "05_power_vampire_outzoom.png"], ["SPEC_PHOENIX", "06_power_phoenix_outzoom.png"]]:
		var sc: Node3D = load("res://scripts/battle/power_card_vfx_showcase.gd").new()
		pv_scene.add_child(sc)
		sc.setup_fpv_preview(pv_cam, pv_overlay, false, str(pair[0]))
		sc.set_playing(false)
		sc.set("_t", 2.05)
		sc._apply_animation_state(2.05)
		await _snap(str(pair[1]))
		sc.queue_free()
		await process_frame

	pv_overlay.queue_free()
	pv_scene.queue_free()
	quit(0)
