extends SceneTree

const Toon := preload("res://scripts/toon_style.gd")
const LANDMARK_WOODCUT := preload("res://shaders/character_3d_woodcut_gouache.gdshader")
const LANDMARK_OUTLINE := preload("res://shaders/handdrawn_outline_3d.gdshader")
const MAP_PARCHMENT := preload("res://shaders/map_parchment.gdshader")

const OUT_PATH := "d:/downpour-godot/screenshots/verify_e4_landmarks_closeup.png"

const LANDMARKS := [
	{"id": "antika", "title": "ERA I · EGYPT — Great Pyramid, Sphinx, Pylon & Palms", "col": Color(0.96, 0.74, 0.26)},
	{"id": "rim", "title": "ERA II · ROME — 3-Story Arched Colosseum & Cavea", "col": Color(0.91, 0.44, 0.32)},
	{"id": "stredovek", "title": "ERA III · BOHEMIA — Gothic Karlstejn Keep & Towers", "col": Color(0.58, 0.83, 0.69)},
	{"id": "objavy", "title": "ERA IV · AGE OF SAIL — Pirate Bastion, Lighthouse & Galleon", "col": Color(0.30, 0.78, 0.94)},
	{"id": "prohibicia", "title": "ERA V · CHICAGO 1929 — Art-Deco Skyscraper & Speakeasy", "col": Color(0.78, 0.49, 1.0)},
]

var _frames := 0


func _apply_woodcut_style(root: Node3D, accent_col: Color) -> void:
	var tex_stone := Toon.tex("res://assets/textures/map_landmarks/map_stone_woodcut_ink.png")
	var tex_roof := Toon.tex("res://assets/textures/map_landmarks/map_roof_woodcut_ink.png")
	var tex_wood := Toon.tex("res://assets/textures/map_landmarks/map_wood_woodcut_ink.png")
	var tex_deco := Toon.tex("res://assets/textures/map_landmarks/map_deco_facade_ink.png")

	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var cur: Node = stack.pop_back() as Node
		for ch in cur.get_children():
			stack.append(ch)
		if not (cur is MeshInstance3D):
			continue
		var mi := cur as MeshInstance3D
		var low := str(mi.name).to_lower()
		if "windowglow" in low:
			var glow_m := StandardMaterial3D.new()
			glow_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			glow_m.albedo_color = Color(1.0, 0.85, 0.42)
			mi.material_override = glow_m
			continue

		var src_mat := mi.get_active_material(0)
		var orig_col := Color(0.76, 0.70, 0.58)
		if src_mat is BaseMaterial3D:
			orig_col = (src_mat as BaseMaterial3D).albedo_color

		var tex_res: Texture2D = tex_stone
		var tint := orig_col
		var sh_tint := Color(0.14, 0.10, 0.08)
		var metal_sh := 0.0
		var ol_thick := 0.015

		if "gold" in low:
			tex_res = tex_deco if tex_deco else tex_stone
			tint = Color(0.95, 0.76, 0.28); sh_tint = Color(0.24, 0.14, 0.05); metal_sh = 0.72; ol_thick = 0.011
		elif "water" in low:
			tex_res = tex_deco if tex_deco else tex_stone
			tint = Color(0.18, 0.46, 0.54); sh_tint = Color(0.06, 0.16, 0.22); metal_sh = 0.35; ol_thick = 0.0
		elif "sail" in low:
			tex_res = tex_deco if tex_deco else tex_wood
			tint = Color(0.92, 0.87, 0.76); sh_tint = Color(0.28, 0.22, 0.16); ol_thick = 0.010
		elif "banner" in low:
			tex_res = tex_deco if tex_deco else tex_roof
			tint = Color(0.78, 0.18, 0.16); sh_tint = Color(0.22, 0.06, 0.06); ol_thick = 0.008
		elif "roofslate" in low:
			tex_res = tex_roof if tex_roof else tex_stone
			tint = Color(0.28, 0.34, 0.38); sh_tint = Color(0.08, 0.09, 0.11)
		elif "roof" in low:
			tex_res = tex_roof if tex_roof else tex_stone
			tint = Color(0.62, 0.24, 0.19); sh_tint = Color(0.18, 0.07, 0.06)
		elif "brick" in low:
			tex_res = tex_roof if tex_roof else tex_stone
			tint = Color(0.48, 0.22, 0.19); sh_tint = Color(0.14, 0.06, 0.06)
		elif "wood" in low or "palmtrunk" in low:
			tex_res = tex_wood if tex_wood else tex_stone
			tint = Color(0.48, 0.31, 0.18); sh_tint = Color(0.14, 0.08, 0.05)
		elif "palmleaf" in low:
			tex_res = tex_deco if tex_deco else tex_wood
			tint = Color(0.32, 0.48, 0.25); sh_tint = Color(0.10, 0.16, 0.08); ol_thick = 0.008
		elif "iron" in low:
			tex_res = tex_stone
			tint = Color(0.24, 0.25, 0.28); sh_tint = Color(0.06, 0.06, 0.08); metal_sh = 0.45; ol_thick = 0.008
		elif "sandstonedark" in low:
			tex_res = tex_stone
			tint = Color(0.70, 0.56, 0.36); sh_tint = Color(0.22, 0.15, 0.09)
		elif "sandstone" in low:
			tex_res = tex_stone
			tint = Color(0.88, 0.74, 0.46); sh_tint = Color(0.28, 0.19, 0.10)
		elif "marble" in low:
			tex_res = tex_deco if ("pilaster" in low or "cavea" in low) else tex_stone
			tint = orig_col.lerp(Color(0.90, 0.85, 0.76), 0.35); sh_tint = Color(0.22, 0.18, 0.15)
		elif "stonedeco" in low:
			tex_res = tex_deco if tex_deco else tex_stone
			tint = Color(0.74, 0.66, 0.55); sh_tint = Color(0.18, 0.14, 0.11)
		elif "stonedark" in low:
			tex_res = tex_stone
			tint = Color(0.38, 0.35, 0.32); sh_tint = Color(0.10, 0.09, 0.09)
		else:
			tex_res = tex_stone
			tint = Color(0.62, 0.58, 0.52); sh_tint = Color(0.15, 0.13, 0.12)

		var smat := ShaderMaterial.new()
		smat.shader = LANDMARK_WOODCUT
		smat.set_shader_parameter("albedo_tex", tex_res)
		smat.set_shader_parameter("use_texture", tex_res != null)
		smat.set_shader_parameter("albedo_tint", tint)
		smat.set_shader_parameter("shadow_tint", sh_tint)
		smat.set_shader_parameter("highlight_tint", Color(1.0, 0.94, 0.80))
		smat.set_shader_parameter("ink_color", Color(0.035, 0.022, 0.018, 1.0))
		smat.set_shader_parameter("rim_color", accent_col)
		smat.set_shader_parameter("triplanar_scale", 1.45)
		smat.set_shader_parameter("hatch_strength", 0.58)
		smat.set_shader_parameter("hatch_density", 22.0)
		smat.set_shader_parameter("contour_ink_strength", 0.52)
		smat.set_shader_parameter("gouache_warmth", 0.42)
		smat.set_shader_parameter("metallic_sheen", metal_sh)
		smat.set_shader_parameter("rim_strength", 0.34)
		smat.set_shader_parameter("ao_ink_strength", 0.46)

		if ol_thick > 0.001:
			var ol := ShaderMaterial.new()
			ol.shader = LANDMARK_OUTLINE
			ol.set_shader_parameter("outline_color", Color(0.032, 0.020, 0.016, 1.0))
			ol.set_shader_parameter("thickness", ol_thick)
			ol.set_shader_parameter("dist_scale", 0.0011)
			smat.next_pass = ol
		mi.material_override = smat


func _spawn_plinth_and_landmark(world: Node3D, entry: Dictionary, at_pos: Vector3) -> void:
	var m_root := Node3D.new()
	m_root.position = at_pos
	world.add_child(m_root)

	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 2.08; torus.outer_radius = 2.22
	ring.mesh = torus
	ring.position = Vector3(0, 0.06, 0)
	ring.material_override = Toon.mat(entry["col"], "", 0.0, Vector2.ONE, entry["col"] * 0.28)
	m_root.add_child(ring)

	var base := MeshInstance3D.new()
	var bc := CylinderMesh.new()
	bc.top_radius = 1.68; bc.bottom_radius = 1.88; bc.height = 0.28; bc.radial_segments = 8
	base.mesh = bc
	base.material_override = Toon.mat(Color(0.46, 0.41, 0.34), "res://assets/table/stone_floor.png", 0.035, Vector2(2.0, 2.0))
	base.position = Vector3(0, 0.14, 0)
	m_root.add_child(base)

	var p := "res://assets/models/map/landmark_%s.glb" % str(entry["id"])
	var packed := load(p) as PackedScene
	if packed != null:
		var lm := packed.instantiate() as Node3D
		lm.position = Vector3(0.0, 0.26, 0.0)
		_apply_woodcut_style(lm, entry["col"])
		m_root.add_child(lm)
	else:
		printerr("Missing landmark GLB: ", p)


func _setup_world_lighting(world: Node3D) -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.055, 0.044, 0.036, 1.0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.58, 0.50, 0.42)
	env.ambient_light_energy = 0.90
	we.environment = env
	world.add_child(we)

	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.93, 0.80)
	sun.light_energy = 1.25
	sun.rotation_degrees = Vector3(-48.0, 32.0, 0.0)
	sun.shadow_enabled = true
	world.add_child(sun)

	var moon := DirectionalLight3D.new()
	moon.light_color = Color(0.68, 0.78, 0.96)
	moon.light_energy = 0.65
	moon.rotation_degrees = Vector3(-28.0, -138.0, 0.0)
	world.add_child(moon)

	var gnd := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2(26.0, 26.0)
	gnd.mesh = pl
	var gm := ShaderMaterial.new()
	gm.shader = MAP_PARCHMENT
	var gtex := Toon.tex("res://assets/map/map_ground.png")
	if gtex:
		gm.set_shader_parameter("map_tex", gtex)
	gm.set_shader_parameter("uv_scale", Vector2.ONE)
	gm.set_shader_parameter("is_outer", false)
	gm.set_shader_parameter("map_half_size", 13.0)
	gm.set_shader_parameter("hatch_strength", 0.45)
	gm.set_shader_parameter("grid_strength", 0.25)
	gnd.material_override = gm
	world.add_child(gnd)


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	create_timer(60.0).timeout.connect(func():
		printerr("TIMEOUT verify_map_landmarks_e4_gpu.gd")
		quit(124)
	)
	DirAccess.make_dir_recursive_absolute("d:/downpour-godot/screenshots")
	var root := get_root()
	root.size = Vector2i(1920, 1180)

	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.042, 0.032, 0.026, 1.0)
	root.add_child(bg)

	var outer := VBoxContainer.new()
	outer.set_anchors_preset(Control.PRESET_FULL_RECT)
	outer.offset_left = 10; outer.offset_right = -10; outer.offset_top = 8; outer.offset_bottom = -8
	outer.add_theme_constant_override("separation", 6)
	root.add_child(outer)

	var hdr := Label.new()
	hdr.text = "LIALO Wave E4.1 — Sculpted Blender 3D Map Landmarks in Woodcut & Gouache"
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_size_override("font_size", 20)
	hdr.add_theme_color_override("font_color", Color(0.98, 0.86, 0.46))
	outer.add_child(hdr)

	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	outer.add_child(grid)

	for i in range(6):
		var is_wide := (i == 5)
		var col: Color = LANDMARKS[i]["col"] if not is_wide else Color(0.98, 0.86, 0.46)
		var title: String = LANDMARKS[i]["title"] if not is_wide else "CAMPAIGN ATLAS OVERVIEW — All 5 Era Monuments"

		var pan := PanelContainer.new()
		pan.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pan.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.075, 0.056, 0.046, 1.0)
		sb.border_color = col
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(6)
		pan.add_theme_stylebox_override("panel", sb)
		grid.add_child(pan)

		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 2)
		pan.add_child(vb)

		var lbl := Label.new()
		lbl.text = title
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 13)
		lbl.add_theme_color_override("font_color", col)
		vb.add_child(lbl)

		var svc := SubViewportContainer.new()
		svc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		svc.size_flags_vertical = Control.SIZE_EXPAND_FILL
		svc.stretch = true
		vb.add_child(svc)

		var vp := SubViewport.new()
		vp.own_world_3d = true
		vp.msaa_3d = Viewport.MSAA_4X
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		svc.add_child(vp)

		var world := Node3D.new()
		vp.add_child(world)
		_setup_world_lighting(world)

		var cam := Camera3D.new()
		cam.fov = 40.0
		world.add_child(cam)
		if not is_wide:
			_spawn_plinth_and_landmark(world, LANDMARKS[i], Vector3.ZERO)
			cam.look_at_from_position(Vector3(1.85, 3.65, 4.25), Vector3(0.0, 1.25, 0.0), Vector3.UP)
		else:
			var offsets := [
				Vector3(-4.4, 0.0, 3.2),
				Vector3(-5.0, 0.0, -2.6),
				Vector3(0.0, 0.0, -4.4),
				Vector3(4.8, 0.0, -2.2),
				Vector3(4.2, 0.0, 3.2),
			]
			for li in range(5):
				_spawn_plinth_and_landmark(world, LANDMARKS[li], offsets[li])
			cam.look_at_from_position(Vector3(0.0, 9.5, 11.2), Vector3(0.0, 0.4, -0.4), Vector3.UP)

	process_frame.connect(_on_frame)


func _on_frame() -> void:
	_frames += 1
	if _frames >= 12:
		var img := get_root().get_texture().get_image()
		img.save_png(OUT_PATH)
		print("Saved Wave E4 Landmarks GPU QA -> ", OUT_PATH)
		quit(0)
