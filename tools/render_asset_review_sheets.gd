extends SceneTree
## Renders 8 OpenGL 3.3 visual review contact sheets into docs/art_review/demo_reconstruction_sheets/
## showing every model grounded at consistent scale under neutral daylight & shadow lighting.

const AssetRegistry := preload("res://scripts/world/campaign_asset_registry.gd")

const OUT_DIR := "res://docs/art_review/demo_reconstruction_sheets"

func _init() -> void:
	create_timer(115.0).timeout.connect(func():
		printerr("TIMEOUT: render_asset_review_sheets")
		quit(124)
	)
	call_deferred("_run")

func _clear_stage(stage: Node3D) -> void:
	for c in stage.get_children():
		c.free()

func _make_sheet_env(world_root: Node3D, bg: Color, sun_col: Color, sun_energy: float, amb_energy: float) -> void:
	var old_e := world_root.get_node_or_null("SheetEnv")
	if old_e != null: old_e.free()
	var old_s := world_root.get_node_or_null("SheetSun")
	if old_s != null: old_s.free()
	var old_f := world_root.get_node_or_null("SheetFill")
	if old_f != null: old_f.free()

	var we := WorldEnvironment.new()
	we.name = "SheetEnv"
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = bg
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.95, 0.93, 0.88)
	env.ambient_light_energy = amb_energy
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 6.0
	env.tonemap_exposure = 0.98
	we.environment = env
	world_root.add_child(we)

	var sun := DirectionalLight3D.new()
	sun.name = "SheetSun"
	sun.rotation_degrees = Vector3(-34.0, 32.0, 0.0)
	sun.light_color = sun_col
	sun.light_energy = sun_energy
	sun.shadow_enabled = true
	world_root.add_child(sun)

	var fill := DirectionalLight3D.new()
	fill.name = "SheetFill"
	fill.rotation_degrees = Vector3(-18.0, -145.0, 0.0)
	fill.light_color = Color(0.76, 0.84, 0.96)
	fill.light_energy = 0.42
	world_root.add_child(fill)

func _build_label(txt: String, pos: Vector3) -> Label3D:
	var l := Label3D.new()
	l.text = txt
	l.font_size = 28
	l.pixel_size = 0.008
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.modulate = Color(0.98, 0.95, 0.88)
	l.outline_modulate = Color(0.05, 0.04, 0.03)
	l.outline_size = 8
	l.position = pos
	return l

func _capture_grid(world_root: Node3D, stage: Node3D, cam: Camera3D, items: Array, spacing: float, cols: int, cam_dist: float, cam_h: float, out_name: String, target_h: float = 0.0, scale_mul: float = 1.0) -> void:
	_clear_stage(stage)
	var rows := int(ceil(float(items.size()) / float(cols)))
	var floor_mi := MeshInstance3D.new()
	var fm := PlaneMesh.new()
	fm.size = Vector2(maxf(20.0, float(cols + 2) * spacing), maxf(16.0, float(rows + 2) * spacing))
	floor_mi.mesh = fm
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color(0.24, 0.22, 0.19)
	fmat.roughness = 0.95
	floor_mi.material_override = fmat
	stage.add_child(floor_mi)

	for i in range(items.size()):
		var res_p := str(items[i])
		var inst := AssetRegistry.load_glb_root(res_p)
		if inst == null:
			print("SHEET_SKIP_MISSING: ", res_p)
			continue
		var r := i / cols
		var c := i % cols
		var x := (float(c) - float(cols - 1) * 0.5) * spacing
		var z := (float(r) - float(rows - 1) * 0.5) * spacing
		inst.scale = Vector3.ONE * scale_mul
		if target_h > 0.0:
			var aabb := _compute_aabb(inst)
			if aabb.size.y > 0.01:
				var k := target_h / aabb.size.y
				inst.scale = Vector3.ONE * k
		var aabb2 := _compute_aabb(inst)
		inst.position = Vector3(x, -aabb2.position.y * inst.scale.y, z)
		stage.add_child(inst)
		stage.add_child(_build_label(res_p.get_file().get_basename().replace("_", " "), Vector3(x, maxf(0.4, (aabb2.end.y - aabb2.position.y) * inst.scale.y) + 0.35, z)))

	cam.position = Vector3(0.0, cam_h, cam_dist)
	cam.look_at(Vector3(0.0, cam_h * 0.28, 0.0), Vector3.UP)
	for _k in range(5):
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	var abs_p := ProjectSettings.globalize_path("%s/%s.png" % [OUT_DIR, out_name])
	img.save_png(abs_p)
	print("SHEET_SAVED: ", abs_p)

func _compute_aabb(node: Node3D) -> AABB:
	var has := false
	var res := AABB()
	var stack: Array[Dictionary] = [{"n": node, "xf": Transform3D.IDENTITY}]
	while not stack.is_empty():
		var item: Dictionary = stack.pop_back()
		var n: Node = item["n"]
		var xf: Transform3D = item["xf"]
		if n is Node3D and n != node:
			xf = xf * (n as Node3D).transform
		if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
			var b := xf * (n as MeshInstance3D).mesh.get_aabb()
			res = b if not has else res.merge(b)
			has = true
		for ch in n.get_children():
			stack.append({"n": ch, "xf": xf})
	return res if has else AABB(Vector3.ZERO, Vector3.ONE)

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("ERROR: render_asset_review_sheets requires OpenGL GPU display")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(1600, 900))
	await process_frame

	var world_root := Node3D.new()
	root.add_child(world_root)
	var stage := Node3D.new()
	world_root.add_child(stage)
	var cam := Camera3D.new()
	cam.fov = 38.0
	world_root.add_child(cam)
	cam.current = true

	# 1. Prehistoric Trees
	_make_sheet_env(world_root, Color(0.24, 0.28, 0.30), Color(1.0, 0.94, 0.84), 1.15, 0.45)
	await _capture_grid(world_root, stage, cam, AssetRegistry.get_category_paths("pravek_ua", "trees"), 3.0, 5, 11.8, 3.8, "sheet_01_pravek_trees")

	# 2. Prehistoric Buildings
	await _capture_grid(world_root, stage, cam, AssetRegistry.get_category_paths("pravek_ua", "buildings"), 2.7, 4, 10.6, 5.2, "sheet_02_pravek_buildings", 1.55)

	# 3. Prehistoric Characters (if present)
	var prv_chars: Array = []
	for cp in [
		"res://assets/models/opponents/prv_steppe_scout.glb",
		"res://assets/models/opponents/prv_young_spear_bearer.glb",
		"res://assets/models/opponents/prv_elder_bone_carver.glb",
	]:
		if FileAccess.file_exists(cp) or ResourceLoader.exists(cp):
			prv_chars.append(cp)
	if not prv_chars.is_empty():
		_make_sheet_env(world_root, Color(0.14, 0.12, 0.10), Color(1.0, 0.88, 0.72), 1.30, 0.55)
		await _capture_grid(world_root, stage, cam, prv_chars, 1.35, 3, 3.4, 1.25, "sheet_03_pravek_characters", 1.0)

	# 4. Egypt Trees
	_make_sheet_env(world_root, Color(0.32, 0.28, 0.22), Color(1.0, 0.92, 0.76), 1.12, 0.42)
	await _capture_grid(world_root, stage, cam, AssetRegistry.get_category_paths("antika", "trees"), 3.2, 5, 12.2, 4.0, "sheet_04_egypt_trees")

	# 5. Egypt Buildings (first 12)
	await _capture_grid(world_root, stage, cam, AssetRegistry.get_category_paths("antika", "buildings").slice(0, 12), 3.4, 4, 13.8, 6.8, "sheet_05_egypt_buildings", 1.8)

	# 6. Rome Trees
	_make_sheet_env(world_root, Color(0.28, 0.31, 0.33), Color(1.0, 0.92, 0.78), 1.12, 0.44)
	await _capture_grid(world_root, stage, cam, AssetRegistry.get_category_paths("rim", "trees"), 3.0, 6, 13.2, 4.1, "sheet_06_rome_trees")

	# 7. Rome Buildings (first 12)
	await _capture_grid(world_root, stage, cam, AssetRegistry.get_category_paths("rim", "buildings").slice(0, 12), 3.6, 4, 14.5, 7.2, "sheet_07_rome_buildings", 1.85)

	# 8. Vegetation & Rocks across Prehistory / Egypt / Rome
	var vr: Array = []
	for p in AssetRegistry.get_category_paths("pravek_ua", "rocks"): vr.append(p)
	for p in AssetRegistry.get_category_paths("antika", "rocks").slice(0, 3): vr.append(p)
	for p in AssetRegistry.get_category_paths("pravek_ua", "vegetation"): vr.append(p)
	for p in AssetRegistry.get_category_paths("antika", "vegetation").slice(0, 2): vr.append(p)
	await _capture_grid(world_root, stage, cam, vr, 1.9, 4, 9.8, 4.6, "sheet_08_veg_and_rocks", 0.9)

	print("ALL_SHEETS_DONE")
	quit(0)
