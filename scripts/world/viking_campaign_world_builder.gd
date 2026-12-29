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
	snow_mat.albedo_color = Color(0.82, 0.87, 0.92)
	snow_mat.roughness = 0.82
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

	# 1. Deep glacial fjord water plane
	var water_mi := MeshInstance3D.new()
	water_mi.name = "VikingFjordWater"
	var wp := PlaneMesh.new()
	wp.size = Vector2(WORLD_W * 1.75, WORLD_D * 1.75)
	wp.subdivide_width = 32
	wp.subdivide_depth = 20
	water_mi.mesh = wp
	water_mi.position = Vector3(0.0, 0.08, 0.0)
	if water_shader != null:
		var wm := ShaderMaterial.new()
		wm.shader = water_shader
		water_mi.material_override = wm
	else:
		var wf := StandardMaterial3D.new()
		wf.albedo_color = Color(0.08, 0.20, 0.28, 0.94)
		wf.roughness = 0.22
		wf.metallic = 0.12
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
