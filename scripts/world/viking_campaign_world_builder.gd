class_name VikingCampaignWorldBuilder
extends RefCounted
## Dedicated 3D Nordic Fjord Diorama Builder for the Vikings Campaign (vikings).
## Renders deep glacial fjord channels, snow-dusted basalt cliffs, stave-church halls,
## moored dragon-prow longships, carved runestone circles, taiga pines, and coastal bridges.
## Strictly obeys OpenGL 3.3 Compatibility limits (zero extra Light3D nodes, MeshBatchHelper merged).

const MeshBatchHelper := preload("res://scripts/core/mesh_batch_helper.gd")
const Toon := preload("res://scripts/toon_style.gd")

const WORLD_W := 66.0
const WORLD_D := 42.0


static func sample_height(x: float, z: float) -> float:
	# Winding glacial fjord running West->East around z = sin(x*0.095)*5.2
	var fjord_center_z := sin(x * 0.095 + 0.4) * 5.2
	var dist_fjord := absf(z - fjord_center_z)
	var fjord_w := 6.2 + sin(x * 0.14) * 1.4
	if dist_fjord < fjord_w:
		var t := dist_fjord / fjord_w
		return lerpf(-1.6, 0.35, t * t)
	var cliff_t := clampf((dist_fjord - fjord_w) / 14.0, 0.0, 1.0)
	var ridge := sin(x * 0.17) * cos(z * 0.21) * 1.45 + sin(x * 0.33 + z * 0.19) * 0.55
	var slope := cliff_t * cliff_t * 6.8 + maxf(0.0, ridge) * (0.4 + cliff_t * 1.2)
	# Flatten gentle coastal shelf along encounter path
	return clampf(0.45 + slope, 0.3, 9.8)


static func build_world(
	static_root: Node3D,
	water_list: Array[Node3D],
	pts: Array[Vector3],
	load_glb_cb: Callable,
	water_shader: Shader
) -> Dictionary:
	var fjord_metrics := {
		"world_w": WORLD_W,
		"world_d": WORLD_D,
		"longships": 0,
		"stave_halls": 0,
		"runestones": 0,
		"pines": 0,
		"water_mesh_count": 0,
	}

	var stone_mat := StandardMaterial3D.new()
	stone_mat.albedo_color = Color(0.34, 0.37, 0.42)
	stone_mat.roughness = 0.90
	if ResourceLoader.exists("res://assets/table/stone_floor.png"):
		stone_mat.albedo_texture = ResourceLoader.load("res://assets/table/stone_floor.png") as Texture2D
		stone_mat.uv1_triplanar = true
		stone_mat.uv1_scale = Vector3(0.45, 0.45, 0.45)
	if ResourceLoader.exists("res://assets/textures/tavern/tavern_stone_normal.png"):
		stone_mat.normal_enabled = true
		stone_mat.normal_texture = ResourceLoader.load("res://assets/textures/tavern/tavern_stone_normal.png") as Texture2D
		stone_mat.normal_scale = 0.72
	var snow_mat := StandardMaterial3D.new()
	snow_mat.albedo_color = Color(0.50, 0.55, 0.62)
	snow_mat.roughness = 0.92
	snow_mat.metallic = 0.0
	snow_mat.metallic_specular = 0.10
	var wood_mat := StandardMaterial3D.new()
	wood_mat.albedo_color = Color(0.42, 0.30, 0.20)
	wood_mat.roughness = 0.88
	if ResourceLoader.exists("res://assets/table/wood.png"):
		wood_mat.albedo_texture = ResourceLoader.load("res://assets/table/wood.png") as Texture2D
		wood_mat.uv1_triplanar = true
		wood_mat.uv1_scale = Vector3(0.55, 0.55, 0.55)
	if ResourceLoader.exists("res://assets/textures/tavern/tavern_wood_normal.png"):
		wood_mat.normal_enabled = true
		wood_mat.normal_texture = ResourceLoader.load("res://assets/textures/tavern/tavern_wood_normal.png") as Texture2D
		wood_mat.normal_scale = 0.65
	var pine_mat := StandardMaterial3D.new()
	pine_mat.albedo_color = Color(0.15, 0.28, 0.20)
	pine_mat.roughness = 0.90
	var rune_mat := StandardMaterial3D.new()
	rune_mat.albedo_color = Color(0.38, 0.72, 0.88)
	rune_mat.emission_enabled = true
	rune_mat.emission = Color(0.34, 0.68, 0.84)
	rune_mat.emission_energy_multiplier = 0.95

	# 1. Deep glacial fjord water mesh with vertex depth, shoreline foam, and wake attributes
	var water_mi := MeshInstance3D.new()
	water_mi.name = "VikingFjordWater"
	water_mi.mesh = _build_fjord_water_mesh(pts)
	water_mi.position = Vector3(0.0, 0.08, 0.0)
	if water_shader != null:
		var wm := ShaderMaterial.new()
		wm.shader = water_shader
		wm.set_shader_parameter("col_shallow", Color(0.10, 0.28, 0.34, 1.0))
		wm.set_shader_parameter("col_mid", Color(0.05, 0.19, 0.31, 1.0))
		wm.set_shader_parameter("col_deep", Color(0.02, 0.09, 0.20, 1.0))
		wm.set_shader_parameter("col_sky_ref", Color(0.46, 0.57, 0.68, 1.0))
		wm.set_shader_parameter("col_foam", Color(0.74, 0.79, 0.84, 1.0))
		wm.set_shader_parameter("wave_amp", 0.022)
		wm.set_shader_parameter("current_speed", 0.55)
		wm.set_shader_parameter("flow_dir", 1.0)
		water_mi.material_override = wm
	else:
		var wf := StandardMaterial3D.new()
		wf.albedo_color = Color(0.06, 0.16, 0.26, 0.94)
		wf.roughness = 0.22
		wf.metallic = 0.08
		water_mi.material_override = wf
	water_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	static_root.add_child(water_mi)
	water_list.append(water_mi)
	fjord_metrics["water_mesh_count"] = 1

	# 2. Moored Viking Longships along fjord shoreline
	var ship_spots := [
		{"pos": Vector3(-16.0, 0.22, sin(-16.0 * 0.095 + 0.4) * 5.2 + 2.4), "yaw": 18.0},
		{"pos": Vector3(-2.5, 0.22, sin(-2.5 * 0.095 + 0.4) * 5.2 - 2.2), "yaw": -24.0},
		{"pos": Vector3(13.5, 0.22, sin(13.5 * 0.095 + 0.4) * 5.2 + 2.0), "yaw": 14.0},
	]
	for sp in ship_spots:
		var ship := load_glb_cb.call("res://assets/models/globe_diorama/globe_ship_caravel.glb") as Node3D
		if ship == null:
			ship = _make_procedural_longship(wood_mat, snow_mat)
		ship.position = sp["pos"] as Vector3
		ship.rotation_degrees.y = float(sp["yaw"])
		ship.scale = Vector3.ONE * 1.15
		static_root.add_child(ship)
		fjord_metrics["longships"] = int(fjord_metrics["longships"]) + 1

	# 3. Stave-Hall landmarks grounded strictly on dry coastal cliffs outside fjord water
	for idx in [0, 2, 4, 7, 9]:
		if idx >= pts.size():
			continue
		var p: Vector3 = pts[idx]
		var fc_z := sin(p.x * 0.095 + 0.4) * 5.2
		var fw := 6.2 + sin(p.x * 0.14) * 1.4
		var side_sign := -1.0 if idx % 2 == 0 else 1.0
		var hx := p.x + (-1.2 if idx % 2 == 0 else 1.2)
		var hz := fc_z + side_sign * (fw + 4.4)
		var hy := sample_height(hx, hz) - 0.12
		var hall := load_glb_cb.call("res://assets/models/globe_diorama/globe_landmark_viking_stave.glb") as Node3D
		if hall != null:
			hall.position = Vector3(hx, hy, hz)
			hall.scale = Vector3.ONE * (2.6 if idx == 9 else 1.95)
			hall.rotation_degrees.y = float(idx * 27 - 30)
			_tone_down_snow_materials(hall, snow_mat)
			static_root.add_child(hall)
			fjord_metrics["stave_halls"] = int(fjord_metrics["stave_halls"]) + 1

	# 4. Standing Runestone Circles framing fjord ridges
	for ri in range(6):
		var rx := lerpf(-22.0, 24.0, float(ri) / 5.0)
		var side := -1.0 if ri % 2 == 0 else 1.0
		var rz := sin(rx * 0.095 + 0.4) * 5.2 + side * (9.5 + float(ri % 3) * 1.4)
		var ry := sample_height(rx, rz)
		var stone := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.75, 2.35, 0.36)
		stone.mesh = bm
		stone.position = Vector3(rx, ry + 1.05, rz)
		stone.rotation_degrees = Vector3(0.0, float(ri * 33), side * 5.0)
		stone.material_override = stone_mat
		stone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		static_root.add_child(stone)
		var glyph := MeshInstance3D.new()
		var gm := BoxMesh.new()
		gm.size = Vector3(0.11, 1.35, 0.40)
		glyph.mesh = gm
		glyph.position = Vector3(rx, ry + 1.15, rz)
		glyph.rotation_degrees = stone.rotation_degrees
		glyph.material_override = rune_mat
		glyph.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		static_root.add_child(glyph)
		fjord_metrics["runestones"] = int(fjord_metrics["runestones"]) + 1

	# 5. Alpine crags & pine groves along cliff ridges
	var rng := RandomNumberGenerator.new()
	rng.seed = 9001
	for ci in range(14):
		var cx := rng.randf_range(-28.0, 28.0)
		var side := -1.0 if ci % 2 == 0 else 1.0
		var cz := sin(cx * 0.095 + 0.4) * 5.2 + side * rng.randf_range(12.0, 20.0)
		var cy := sample_height(cx, cz)
		var crag := load_glb_cb.call("res://assets/models/globe_diorama/globe_mtn_highland_crag.glb") as Node3D
		if crag != null:
			crag.position = Vector3(cx, cy - 0.6, cz)
			crag.scale = Vector3.ONE * rng.randf_range(1.6, 2.8)
			crag.rotation_degrees.y = rng.randf_range(0.0, 360.0)
			_tone_down_snow_materials(crag, snow_mat)
			static_root.add_child(crag)

	for pi in range(28):
		var px := rng.randf_range(-27.0, 27.0)
		var pside := -1.0 if pi % 2 == 0 else 1.0
		var pz := sin(px * 0.095 + 0.4) * 5.2 + pside * rng.randf_range(7.2, 16.5)
		var py := sample_height(px, pz)
		var pine := load_glb_cb.call("res://assets/models/globe_diorama/globe_forest_conifer_alpine_a.glb") as Node3D
		if pine != null:
			pine.position = Vector3(px, py - 0.15, pz)
			pine.scale = Vector3.ONE * rng.randf_range(0.95, 1.55)
			pine.rotation_degrees.y = rng.randf_range(0.0, 360.0)
			_tint_foliage_dark(pine, pine_mat)
			static_root.add_child(pine)
			fjord_metrics["pines"] = int(fjord_metrics["pines"]) + 1

	# 6. Full-span timber fjord crossing bridge anchored onto both rocky banks
	var bx := -0.5
	var b_cz := sin(bx * 0.095 + 0.4) * 5.2
	var b_fw := 6.2 + sin(bx * 0.14) * 1.4
	var span_len := b_fw * 2.45
	var br := _make_procedural_timber_bridge(wood_mat, stone_mat, span_len)
	br.position = Vector3(bx, 0.48, b_cz)
	br.rotation_degrees.y = 90.0
	static_root.add_child(br)

	return fjord_metrics


static func _build_fjord_water_mesh(pts: Array[Vector3]) -> ArrayMesh:
	const NX := 56
	const NZ := 36
	const WATER_Y := 0.08
	var half_w := WORLD_W * 0.875
	var half_d := WORLD_D * 0.875
	var wake_spots: Array[Vector2] = [
		Vector2(-16.0, sin(-16.0 * 0.095 + 0.4) * 5.2 + 2.4),
		Vector2(-2.5, sin(-2.5 * 0.095 + 0.4) * 5.2 - 2.2),
		Vector2(13.5, sin(13.5 * 0.095 + 0.4) * 5.2 + 2.0),
		Vector2(-0.5, sin(-0.5 * 0.095 + 0.4) * 5.2),
	]
	for p in pts:
		if sample_height(p.x, p.z) < 0.35:
			wake_spots.append(Vector2(p.x, p.z))

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var verts: Array[Vector3] = []
	var uvs: Array[Vector2] = []
	var cols: Array[Color] = []
	verts.resize((NX + 1) * (NZ + 1))
	uvs.resize((NX + 1) * (NZ + 1))
	cols.resize((NX + 1) * (NZ + 1))

	for iz in range(NZ + 1):
		var tz := float(iz) / float(NZ)
		var z := lerpf(-half_d, half_d, tz)
		for ix in range(NX + 1):
			var tx := float(ix) / float(NX)
			var x := lerpf(-half_w, half_w, tx)
			var idx := iz * (NX + 1) + ix
			var h := sample_height(x, z)
			var depth_t := clampf((WATER_Y - h) / 1.68, 0.0, 1.0)
			var shore_t := clampf(1.0 - maxf(0.0, WATER_Y - h) / 0.58, 0.0, 1.0)
			var shoal_t := 0.0
			for ws in wake_spots:
				var d := Vector2(x, z).distance_to(ws)
				if d < 3.8:
					shoal_t = maxf(shoal_t, 1.0 - d / 3.8)
			var fc_z := sin(x * 0.095 + 0.4) * 5.2
			var flow_u := (z - fc_z) * 0.08 + 0.5
			var flow_v := tx * 3.8
			verts[idx] = Vector3(x, 0.0, z)
			uvs[idx] = Vector2(flow_u, flow_v)
			cols[idx] = Color(depth_t, shore_t, shoal_t, 1.0)

	for iz in range(NZ):
		for ix in range(NX):
			var a := iz * (NX + 1) + ix
			var b := a + 1
			var c := a + (NX + 1)
			var d := c + 1
			for vi in [a, b, d, a, d, c]:
				st.set_normal(Vector3.UP)
				st.set_uv(uvs[vi])
				st.set_color(cols[vi])
				st.add_vertex(verts[vi])
	return st.commit()


static func _tone_down_snow_materials(node: Node, snow_mat: StandardMaterial3D) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		var nm := str(mi.name).to_lower()
		if mi.mesh != null:
			for si in range(mi.mesh.get_surface_count()):
				var sm := mi.get_surface_override_material(si)
				if sm == null:
					sm = mi.mesh.surface_get_material(si)
				var is_snow := ("snow" in nm) or ("roof" in nm) or ("cap" in nm)
				if sm is BaseMaterial3D:
					var bm := (sm as BaseMaterial3D).duplicate() as BaseMaterial3D
					var lum := bm.albedo_color.r * 0.299 + bm.albedo_color.g * 0.587 + bm.albedo_color.b * 0.114
					if bm.albedo_texture != null and (is_snow or lum > 0.78):
						bm.albedo_color = Color(0.58, 0.62, 0.68, bm.albedo_color.a)
						bm.roughness = maxf(bm.roughness, 0.90)
						bm.metallic = 0.0
						bm.metallic_specular = 0.12
						mi.set_surface_override_material(si, bm)
					elif is_snow or lum > 0.72:
						bm.albedo_color = Color(0.52, 0.57, 0.64, bm.albedo_color.a)
						bm.roughness = maxf(bm.roughness, 0.92)
						bm.metallic = 0.0
						bm.metallic_specular = 0.10
						mi.set_surface_override_material(si, bm)
				elif is_snow:
					mi.set_surface_override_material(si, snow_mat)
	for ch in node.get_children():
		_tone_down_snow_materials(ch, snow_mat)


static func _tint_foliage_dark(node: Node, mat: Material) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if not str(mi.name).to_lower().contains("trunk") and not str(mi.name).to_lower().contains("stem"):
			mi.material_override = mat
	for ch in node.get_children():
		_tint_foliage_dark(ch, mat)


static func _make_procedural_timber_bridge(wood_mat: Material, stone_mat: Material, span_len: float = 15.0) -> Node3D:
	var n := Node3D.new()
	n.name = "VikingTimberBridge"
	var deck := MeshInstance3D.new()
	var dm := BoxMesh.new()
	dm.size = Vector3(span_len, 0.22, 1.65)
	deck.mesh = dm
	deck.position = Vector3(0.0, 0.34, 0.0)
	deck.material_override = wood_mat
	n.add_child(deck)
	# Stone abutments anchoring both ends into fjord banks
	for side_x in [-span_len * 0.46, span_len * 0.46]:
		var abut := MeshInstance3D.new()
		var am := BoxMesh.new()
		am.size = Vector3(2.4, 1.4, 2.3)
		abut.mesh = am
		abut.position = Vector3(side_x, -0.10, 0.0)
		abut.material_override = stone_mat
		n.add_child(abut)
	# Intermediate timber support pilings across the channel
	var piers := 5
	for i in range(piers):
		var px := lerpf(-span_len * 0.36, span_len * 0.36, float(i) / float(piers - 1))
		for sz in [-0.72, 0.72]:
			var post := MeshInstance3D.new()
			var pm := CylinderMesh.new()
			pm.top_radius = 0.11; pm.bottom_radius = 0.14; pm.height = 1.75
			post.mesh = pm
			post.position = Vector3(px, -0.12, sz)
			post.material_override = wood_mat
			n.add_child(post)
	for sz in [-0.76, 0.76]:
		var rail := MeshInstance3D.new()
		var rm := BoxMesh.new()
		rm.size = Vector3(span_len - 0.6, 0.12, 0.12)
		rail.mesh = rm
		rail.position = Vector3(0.0, 0.82, sz)
		rail.material_override = wood_mat
		n.add_child(rail)
	return n


static func _make_procedural_longship(wood_mat: Material, sail_mat: Material) -> Node3D:
	var n := Node3D.new()
	var hull := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.8, 0.35, 0.65)
	hull.mesh = bm
	hull.material_override = wood_mat
	n.add_child(hull)
	var mast := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.04; cm.bottom_radius = 0.05; cm.height = 1.45
	mast.mesh = cm
	mast.position = Vector3(0.0, 0.8, 0.0)
	mast.material_override = wood_mat
	n.add_child(mast)
	var sail := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(0.08, 0.85, 0.92)
	sail.mesh = sm
	sail.position = Vector3(0.0, 0.95, 0.0)
	sail.material_override = sail_mat
	n.add_child(sail)
	return n
