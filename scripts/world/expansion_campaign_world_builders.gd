class_name ExpansionCampaignWorldBuilders
extends RefCounted
## Dedicated OpenGL 3.3 safe 3D Regional Diorama Builders for the 6 expansion campaigns:
##   inca, samurai, pacific, england_industrial, japan_1945, usa_2027.
## Strictly spawns ZERO Light3D nodes and produces distinct historical geography, water,
## landmarks, bridges, foliage, and canonical USA 2027 Observatory-Temple silhouette.

const WORLD_W := 66.0
const WORLD_D := 42.0
const SUPPORTED_ERAS := ["inca", "samurai", "pacific", "england_industrial", "japan_1945", "usa_2027"]


static func supports_era(era_id: String) -> bool:
	return era_id in SUPPORTED_ERAS


static func sample_height(era_id: String, x: float, z: float) -> float:
	match era_id:
		"inca":
			# Dramatic Andean valley rising into stepped Machu Picchu ridges
			var valley := absf(z - sin(x * 0.08) * 4.5)
			var step_h := floorf(clampf(valley / 3.4, 0.0, 4.0)) * 1.65
			var ridge := sin(x * 0.14 + 0.5) * cos(z * 0.17) * 1.4
			return clampf(-0.4 + step_h + maxf(0.0, ridge) * (0.4 + valley * 0.05), -0.5, 11.2)
		"samurai":
			# Kyoto basin flanking Lake Biwa channel rising toward forested mountain shrines
			var lake_d := absf(z - cos(x * 0.085) * 4.8)
			if lake_d < 5.2:
				return lerpf(-1.25, 0.28, (lake_d / 5.2) * (lake_d / 5.2))
			var slope := clampf((lake_d - 5.2) / 14.0, 0.0, 1.0)
			return clampf(0.35 + slope * slope * 6.4 + sin(x * 0.22) * cos(z * 0.18) * 0.9, 0.2, 8.8)
		"pacific":
			# Turquoise lagoon ringed by twin volcanic peaks & barrier coral reef
			var r_center := Vector2(x * 0.72, z).length()
			var peak_w := exp(-Vector2(x + 14.0, z + 7.5).length_squared() / 68.0) * 6.8
			var peak_e := exp(-Vector2(x - 16.0, z - 6.0).length_squared() / 74.0) * 6.2
			var atoll := maxf(0.0, 1.0 - absf(r_center - 16.5) / 5.2) * 1.15
			return clampf(-1.45 + atoll + peak_w + peak_e + sin(x * 0.18) * cos(z * 0.2) * 0.25, -1.5, 7.8)
		"england_industrial":
			# Thames curving gently past brick embankment walls & rolling hills
			var river_z := sin(x * 0.075 - 0.3) * 4.6
			var dist := absf(z - river_z)
			if dist < 5.4:
				return lerpf(-1.1, 0.15, (dist / 5.4) * (dist / 5.4))
			var bank := clampf((dist - 5.4) / 14.0, 0.0, 1.0)
			return clampf(0.85 + bank * 2.8 + sin(x * 0.15) * 0.35, 0.2, 5.2)
		"japan_1945":
			# Quiet Seto Inland Sea terraced cove rising softly to dusk pine ridge
			var cove_z := -6.0 + sin(x * 0.09) * 3.2
			var t_sea := clampf((z - cove_z) / 14.0, -1.0, 1.0)
			if t_sea < 0.0:
				return lerpf(-1.3, 0.2, clampf(1.0 + t_sea, 0.0, 1.0))
			return clampf(0.35 + t_sea * t_sea * 5.8 + sin(x * 0.19) * 0.65, -1.3, 7.4)
		"usa_2027":
			# Canonical alpine mountain ridge ascending terraced steps to Observatory-Temple plateau
			var climb := clampf((x + 30.0) / 58.0, 0.0, 1.0)
			var plateau := smoothstep_val(0.72, 0.92, climb) * 3.4
			var ridge_z := absf(z) / 16.0
			var peak := (1.0 - clampf(ridge_z, 0.0, 1.0)) * 2.2
			return clampf(0.4 + climb * 4.2 + plateau + peak + sin(x * 0.22 + z * 0.25) * 0.65, 0.2, 9.8)
	return 0.4


static func smoothstep_val(e0: float, e1: float, x: float) -> float:
	var t := clampf((x - e0) / maxf(0.0001, e1 - e0), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


static func build_world(
	era_id: String,
	static_root: Node3D,
	water_list: Array[Node3D],
	pts: Array[Vector3],
	load_glb_cb: Callable,
	river_shader: Shader,
	ocean_shader: Shader
) -> Dictionary:
	var metrics := {
		"era_id": era_id,
		"world_w": WORLD_W,
		"world_d": WORLD_D,
		"water_mesh_count": 0,
		"landmarks": 0,
		"foliage_count": 0,
	}
	match era_id:
		"inca":
			_build_inca(static_root, water_list, pts, load_glb_cb, river_shader, metrics)
		"samurai":
			_build_samurai(static_root, water_list, pts, load_glb_cb, river_shader, metrics)
		"pacific":
			_build_pacific(static_root, water_list, pts, load_glb_cb, ocean_shader, metrics)
		"england_industrial":
			_build_england_industrial(static_root, water_list, pts, load_glb_cb, river_shader, metrics)
		"japan_1945":
			_build_japan_1945(static_root, water_list, pts, load_glb_cb, river_shader, metrics)
		"usa_2027":
			_build_usa_2027(static_root, water_list, pts, load_glb_cb, river_shader, metrics)
	return metrics


static func _mat(col: Color, rough: float = 0.85, metal: float = 0.05, em: Color = Color.BLACK, em_e: float = 0.0, tex_p: String = "") -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	if em_e > 0.0:
		m.emission_enabled = true
		m.emission = em
		m.emission_energy_multiplier = em_e
	if tex_p != "" and ResourceLoader.exists(tex_p):
		m.albedo_texture = ResourceLoader.load(tex_p) as Texture2D
		m.uv1_triplanar = true
		m.uv1_scale = Vector3(0.45, 0.45, 0.45)
	return m


static func _add_box(p: Node3D, sz: Vector3, pos: Vector3, rot_d: Vector3, m: Material) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.position = pos
	mi.rotation_degrees = rot_d
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(mi)


static func _add_cyl(p: Node3D, rt: float, rb: float, h: float, segs: int, pos: Vector3, m: Material, rot_d: Vector3 = Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = rt
	cm.bottom_radius = rb
	cm.height = h
	cm.radial_segments = segs
	mi.mesh = cm
	mi.position = pos
	mi.rotation_degrees = rot_d
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(mi)


static func _add_water_sheet(era_id: String, static_root: Node3D, water_list: Array[Node3D], shader: Shader, y_level: float, cols: Dictionary, metrics: Dictionary) -> void:
	const NX := 42
	const NZ := 28
	var hw := WORLD_W * 0.85
	var hd := WORLD_D * 0.85
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var verts: Array[Vector3] = []
	var uvs: Array[Vector2] = []
	var vcols: Array[Color] = []
	verts.resize((NX + 1) * (NZ + 1))
	uvs.resize((NX + 1) * (NZ + 1))
	vcols.resize((NX + 1) * (NZ + 1))
	for iz in range(NZ + 1):
		var tz := float(iz) / float(NZ)
		var z := lerpf(-hd, hd, tz)
		for ix in range(NX + 1):
			var tx := float(ix) / float(NX)
			var x := lerpf(-hw, hw, tx)
			var h := sample_height(era_id, x, z)
			var depth_t := clampf((y_level - h) / 1.5, 0.0, 1.0)
			var shore_t := clampf(1.0 - maxf(0.0, y_level - h) / 0.55, 0.0, 1.0)
			var idx := iz * (NX + 1) + ix
			verts[idx] = Vector3(x, 0.0, z)
			uvs[idx] = Vector2(tx * 4.0, tz * 2.5)
			vcols[idx] = Color(depth_t, shore_t, 0.0, 1.0)
	for iz in range(NZ):
		for ix in range(NX):
			var a := iz * (NX + 1) + ix
			var b := a + 1
			var c := a + (NX + 1)
			var d := c + 1
			for vi in [a, b, d, a, d, c]:
				st.set_normal(Vector3.UP)
				st.set_uv(uvs[vi])
				st.set_color(vcols[vi])
				st.add_vertex(verts[vi])
	var wmi := MeshInstance3D.new()
	wmi.name = "Water_" + era_id
	wmi.mesh = st.commit()
	wmi.position = Vector3(0.0, y_level, 0.0)
	if shader != null:
		var sm := ShaderMaterial.new()
		sm.shader = shader
		for k in cols.keys():
			sm.set_shader_parameter(str(k), cols[k])
		wmi.material_override = sm
	else:
		wmi.material_override = _mat(Color(0.08, 0.28, 0.36), 0.25, 0.08)
	wmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	static_root.add_child(wmi)
	water_list.append(wmi)
	metrics["water_mesh_count"] = int(metrics["water_mesh_count"]) + 1


static func _build_inca(static_root: Node3D, water_list: Array[Node3D], pts: Array[Vector3], load_glb_cb: Callable, river_shader: Shader, metrics: Dictionary) -> void:
	var stone := _mat(Color(0.56, 0.50, 0.40), 0.88, 0.04, Color.BLACK, 0.0, "res://assets/table/stone_floor.png")
	var gold := _mat(Color(0.88, 0.68, 0.22), 0.34, 0.82, Color(0.75, 0.56, 0.14), 0.22)
	var moss := _mat(Color(0.24, 0.38, 0.22), 0.90, 0.02)
	var rope := _mat(Color(0.58, 0.44, 0.26), 0.92, 0.0)
	_add_water_sheet("inca", static_root, water_list, river_shader, 0.05, {
		"col_shallow": Color(0.14, 0.44, 0.40, 1.0),
		"col_mid": Color(0.06, 0.28, 0.36, 1.0),
		"col_deep": Color(0.03, 0.16, 0.26, 1.0),
		"col_sky_ref": Color(0.62, 0.66, 0.62, 1.0),
		"col_foam": Color(0.82, 0.84, 0.78, 1.0),
	}, metrics)
	for i in range(pts.size()):
		var p: Vector3 = pts[i]
		var side := -1.0 if i % 2 == 0 else 1.0
		var lx := p.x
		var lz := p.z + side * 4.8
		var ly := sample_height("inca", lx, lz)
		if i == 9:
			# Machu Picchu Sun Temple + Intihuatana sundial ridge (sculpted step pyramid GLB + seated golden finial)
			var pyr := load_glb_cb.call("res://assets/models/globe_diorama/globe_landmark_step_pyramid.glb") as Node3D
			if pyr != null:
				pyr.position = Vector3(lx, ly - 0.15, lz)
				pyr.scale = Vector3.ONE * 2.25
				for m_n in pyr.find_children("*", "MeshInstance3D", true, false):
					(m_n as MeshInstance3D).material_override = stone
				static_root.add_child(pyr)
				_add_cyl(static_root, 0.28, 0.48, 1.3, 6, Vector3(lx, ly + 2.45, lz), gold)
			else:
				_add_box(static_root, Vector3(6.2, 2.2, 5.2), Vector3(lx, ly + 1.0, lz), Vector3.ZERO, stone)
				_add_box(static_root, Vector3(4.2, 1.6, 3.6), Vector3(lx, ly + 2.8, lz), Vector3.ZERO, stone)
				_add_cyl(static_root, 0.35, 0.62, 2.0, 4, Vector3(lx, ly + 4.5, lz), gold)
		else:
			var sc := 0.8 + float(i % 3) * 0.25
			_add_box(static_root, Vector3(3.4 * sc, 1.1, 2.6 * sc), Vector3(lx, ly + 0.5, lz), Vector3(0, float(i * 19), 0), stone)
			_add_box(static_root, Vector3(2.8 * sc, 0.22, 2.1 * sc), Vector3(lx, ly + 1.12, lz), Vector3(0, float(i * 19), 0), moss)
			if i % 3 == 0:
				_add_cyl(static_root, 0.22, 0.32, 1.4, 6, Vector3(lx, ly + 1.8, lz), gold)
		metrics["landmarks"] = int(metrics["landmarks"]) + 1
	# Woven rope bridge spanning gorge near midpoint
	_add_box(static_root, Vector3(1.6, 0.24, 14.0), Vector3(0.0, 1.55, 0.0), Vector3.ZERO, rope)
	for sx in [-0.75, 0.75]:
		_add_box(static_root, Vector3(0.14, 0.85, 14.0), Vector3(sx, 2.05, 0.0), Vector3.ZERO, rope)
	# Sculpted Andean peaks, terraced foliage & high-altitude cloud wisps
	var rng := RandomNumberGenerator.new(); rng.seed = 1460
	for ci in range(16):
		var cx := rng.randf_range(-28, 28)
		var cz := (1.0 if ci % 2 == 0 else -1.0) * rng.randf_range(11.0, 19.0)
		var cy := sample_height("inca", cx, cz)
		var m_path := "res://assets/models/globe_diorama/globe_mtn_himalaya_horn.glb" if ci % 3 == 0 else "res://assets/models/globe_diorama/globe_mtn_highland_crag.glb"
		var crag := load_glb_cb.call(m_path) as Node3D
		if crag != null:
			crag.position = Vector3(cx, cy - 0.5, cz)
			crag.rotation_degrees.y = rng.randf_range(0.0, 360.0)
			crag.scale = Vector3.ONE * rng.randf_range(1.6, 2.8)
			static_root.add_child(crag)
		else:
			_add_cyl(static_root, 0.8, 2.6, 5.2, 6, Vector3(cx, cy + 1.8, cz), stone)
		metrics["foliage_count"] = int(metrics["foliage_count"]) + 1
	for fi in range(10):
		var fx := rng.randf_range(-24, 24)
		var fz := (1.0 if fi % 2 == 0 else -1.0) * rng.randf_range(6.0, 12.0)
		var fy := sample_height("inca", fx, fz)
		var grove := load_glb_cb.call("res://assets/models/globe_diorama/globe_forest_broadleaf_dense_a.glb") as Node3D
		if grove != null:
			grove.position = Vector3(fx, fy - 0.1, fz)
			grove.scale = Vector3.ONE * rng.randf_range(1.1, 1.8)
			static_root.add_child(grove)
	for wi in range(3):
		var cl := load_glb_cb.call("res://assets/models/env_kits/cloud_01.glb") as Node3D
		if cl != null:
			cl.position = Vector3(-16.0 + float(wi) * 16.0, 8.8 + float(wi % 2) * 1.4, -14.0 + float(wi) * 4.0)
			cl.scale = Vector3.ONE * 1.25
			static_root.add_child(cl)


static func _build_samurai(static_root: Node3D, water_list: Array[Node3D], pts: Array[Vector3], load_glb_cb: Callable, river_shader: Shader, metrics: Dictionary) -> void:
	var vermilion := _mat(Color(0.68, 0.16, 0.12), 0.66, 0.08)
	var dark_wood := _mat(Color(0.20, 0.15, 0.12), 0.82, 0.04)
	var slate := _mat(Color(0.28, 0.30, 0.34), 0.80, 0.08)
	var sakura := _mat(Color(0.86, 0.58, 0.64), 0.88, 0.0)
	var paper := _mat(Color(0.92, 0.86, 0.72), 0.74, 0.0, Color(0.98, 0.78, 0.42), 0.38)
	_add_water_sheet("samurai", static_root, water_list, river_shader, 0.05, {
		"col_shallow": Color(0.14, 0.34, 0.36, 1.0),
		"col_mid": Color(0.06, 0.20, 0.30, 1.0),
		"col_deep": Color(0.03, 0.11, 0.20, 1.0),
		"col_sky_ref": Color(0.66, 0.56, 0.58, 1.0),
		"col_foam": Color(0.84, 0.80, 0.78, 1.0),
	}, metrics)
	for i in range(pts.size()):
		var p: Vector3 = pts[i]
		var lz := p.z + (-4.4 if i % 2 == 0 else 4.4)
		var ly := sample_height("samurai", p.x, lz)
		if i % 2 == 0:
			# Vermilion Torii Gate
			for sx in [-1.15, 1.15]:
				_add_cyl(static_root, 0.16, 0.18, 3.2, 8, Vector3(p.x + sx, ly + 1.6, lz), vermilion)
			_add_box(static_root, Vector3(3.6, 0.26, 0.34), Vector3(p.x, ly + 3.2, lz), Vector3.ZERO, vermilion)
			_add_box(static_root, Vector3(2.8, 0.16, 0.24), Vector3(p.x, ly + 2.65, lz), Vector3.ZERO, dark_wood)
		else:
			# Tiered Tenshu / Shrine Keep
			_add_box(static_root, Vector3(3.2, 1.8, 3.2), Vector3(p.x, ly + 0.9, lz), Vector3.ZERO, paper)
			_add_box(static_root, Vector3(4.1, 0.36, 4.1), Vector3(p.x, ly + 1.95, lz), Vector3.ZERO, slate)
			if i == 9:
				_add_box(static_root, Vector3(2.2, 1.6, 2.2), Vector3(p.x, ly + 2.9, lz), Vector3.ZERO, paper)
				_add_box(static_root, Vector3(3.0, 0.36, 3.0), Vector3(p.x, ly + 3.85, lz), Vector3.ZERO, slate)
		metrics["landmarks"] = int(metrics["landmarks"]) + 1
	var rng := RandomNumberGenerator.new(); rng.seed = 1600
	var s_bridge := load_glb_cb.call("res://assets/models/globe_diorama/globe_bridge_arch_span.glb") as Node3D
	if s_bridge != null:
		s_bridge.position = Vector3(0.0, 0.45, 0.0)
		s_bridge.rotation_degrees.y = 90.0
		s_bridge.scale = Vector3(1.5, 1.1, 1.2)
		static_root.add_child(s_bridge)
	for mi in range(8):
		var mx := -24.0 + float(mi) * 6.8
		var mz := (1.0 if mi % 2 == 0 else -1.0) * 16.5
		var my := sample_height("samurai", mx, mz)
		var mtn := load_glb_cb.call("res://assets/models/globe_diorama/globe_mtn_ridge_massif.glb") as Node3D
		if mtn != null:
			mtn.position = Vector3(mx, my - 0.8, mz)
			mtn.rotation_degrees.y = rng.randf_range(0.0, 360.0)
			mtn.scale = Vector3.ONE * rng.randf_range(1.6, 2.5)
			static_root.add_child(mtn)
	for si in range(22):
		var sx := rng.randf_range(-27, 27)
		var sz := (1.0 if si % 2 == 0 else -1.0) * rng.randf_range(6.8, 16.5)
		var sy := sample_height("samurai", sx, sz)
		if si % 3 == 0:
			var tr := load_glb_cb.call("res://assets/models/globe_diorama/globe_forest_conifer_alpine_a.glb" if si % 2 == 0 else "res://assets/models/globe_diorama/globe_forest_broadleaf_dense_b.glb") as Node3D
			if tr != null:
				tr.position = Vector3(sx, sy - 0.1, sz)
				tr.scale = Vector3.ONE * rng.randf_range(1.1, 1.7)
				static_root.add_child(tr)
			else:
				_add_cyl(static_root, 0.14, 0.20, 1.6, 6, Vector3(sx, sy + 0.8, sz), dark_wood)
				_add_cyl(static_root, 0.15, 1.15, 1.35, 7, Vector3(sx, sy + 2.0, sz), sakura)
		else:
			_add_cyl(static_root, 0.14, 0.20, 1.6, 6, Vector3(sx, sy + 0.8, sz), dark_wood)
			_add_cyl(static_root, 0.15, 1.15, 1.35, 7, Vector3(sx, sy + 2.0, sz), sakura)
		metrics["foliage_count"] = int(metrics["foliage_count"]) + 1


static func _build_pacific(static_root: Node3D, water_list: Array[Node3D], pts: Array[Vector3], load_glb_cb: Callable, ocean_shader: Shader, metrics: Dictionary) -> void:
	var koa := _mat(Color(0.42, 0.26, 0.16), 0.84, 0.04)
	var thatch := _mat(Color(0.68, 0.56, 0.34), 0.92, 0.0)
	var jade := _mat(Color(0.16, 0.50, 0.38), 0.42, 0.16)
	var basalt := _mat(Color(0.24, 0.25, 0.28), 0.90, 0.04)
	var palm_mat := _mat(Color(0.20, 0.42, 0.22), 0.88, 0.02)
	_add_water_sheet("pacific", static_root, water_list, ocean_shader, 0.05, {
		"deep_col": Color(0.03, 0.14, 0.24, 1.0),
		"shallow_col": Color(0.10, 0.42, 0.44, 1.0),
		"crest_col": Color(0.24, 0.56, 0.58, 1.0),
		"foam_col": Color(0.86, 0.88, 0.84, 1.0),
		"wave_amp": 0.08,
	}, metrics)
	for i in range(pts.size()):
		var p: Vector3 = pts[i]
		var ly := maxf(0.18, sample_height("pacific", p.x, p.z))
		if i % 3 == 0:
			# Double-hulled Waka canoe
			for sx in [-0.48, 0.48]:
				_add_box(static_root, Vector3(0.32, 0.28, 2.8), Vector3(p.x + sx, 0.24, p.z + 2.4), Vector3(0, 12.0 * i, 0), koa)
			_add_box(static_root, Vector3(1.5, 0.12, 0.85), Vector3(p.x, 0.40, p.z + 2.4), Vector3(0, 12.0 * i, 0), thatch)
		else:
			# Carved Wharenui meeting hall
			_add_box(static_root, Vector3(2.8, 1.4, 2.2), Vector3(p.x, ly + 0.7, p.z - 2.6), Vector3.ZERO, koa)
			_add_box(static_root, Vector3(3.4, 0.45, 2.6), Vector3(p.x, ly + 1.55, p.z - 2.6), Vector3(0, 0, 12), thatch)
			if i == 9:
				_add_box(static_root, Vector3(0.9, 2.4, 0.45), Vector3(p.x + 1.8, ly + 1.2, p.z - 2.6), Vector3.ZERO, jade)
		metrics["landmarks"] = int(metrics["landmarks"]) + 1
	# Twin sculpted volcanic peaks + voyaging vessels + palm oasis ring
	for vcfg in [{"pos": Vector3(-14.0, 0.2, -7.5), "sc": 2.9}, {"pos": Vector3(16.0, 0.2, 6.0), "sc": 2.6}]:
		var vp := load_glb_cb.call("res://assets/models/globe_diorama/globe_mtn_volcanic_peak.glb") as Node3D
		if vp != null:
			vp.position = vcfg["pos"] as Vector3
			vp.scale = Vector3.ONE * float(vcfg["sc"])
			static_root.add_child(vp)
		else:
			_add_cyl(static_root, 1.6, 8.2, 7.6, 10, (vcfg["pos"] as Vector3) + Vector3(0.0, 2.0, 0.0), basalt)
	for sh in [{"pos": Vector3(-4.0, 0.14, 4.5), "yaw": 28.0}, {"pos": Vector3(9.5, 0.14, -5.2), "yaw": -142.0}]:
		var ship := load_glb_cb.call("res://assets/models/globe_diorama/globe_ship_galley.glb") as Node3D
		if ship != null:
			ship.position = sh["pos"] as Vector3
			ship.rotation_degrees.y = float(sh["yaw"])
			ship.scale = Vector3.ONE * 1.1
			static_root.add_child(ship)
	var rng := RandomNumberGenerator.new(); rng.seed = 1770
	for pi in range(22):
		var ang := float(pi) / 22.0 * TAU
		var rr := rng.randf_range(13.5, 19.0)
		var px := cos(ang) * rr * 1.35
		var pz := sin(ang) * rr
		var py := maxf(0.2, sample_height("pacific", px, pz))
		var p_path := "res://assets/models/globe_diorama/globe_forest_palm_oasis.glb" if pi % 3 == 0 else "res://assets/models/env_kits/env_palm_tree.glb"
		var palm := load_glb_cb.call(p_path) as Node3D
		if palm != null:
			palm.position = Vector3(px, py, pz)
			palm.scale = Vector3.ONE * rng.randf_range(0.95, 1.45)
			static_root.add_child(palm)
		else:
			_add_cyl(static_root, 0.12, 0.18, 2.4, 6, Vector3(px, py + 1.2, pz), koa)
			_add_cyl(static_root, 0.12, 1.25, 0.65, 6, Vector3(px, py + 2.5, pz), palm_mat)
		metrics["foliage_count"] = int(metrics["foliage_count"]) + 1


static func _build_england_industrial(static_root: Node3D, water_list: Array[Node3D], pts: Array[Vector3], load_glb_cb: Callable, river_shader: Shader, metrics: Dictionary) -> void:
	var brick := _mat(Color(0.46, 0.24, 0.18), 0.88, 0.05, Color.BLACK, 0.0, "res://assets/table/stone_floor.png")
	var iron := _mat(Color(0.18, 0.19, 0.22), 0.44, 0.82)
	var brass := _mat(Color(0.80, 0.62, 0.26), 0.30, 0.88, Color(0.76, 0.56, 0.18), 0.24)
	var lamp := _mat(Color(0.98, 0.80, 0.42), 0.35, 0.1, Color(0.98, 0.74, 0.28), 1.05)
	_add_water_sheet("england_industrial", static_root, water_list, river_shader, 0.05, {
		"col_shallow": Color(0.16, 0.20, 0.19, 1.0),
		"col_mid": Color(0.08, 0.12, 0.14, 1.0),
		"col_deep": Color(0.04, 0.07, 0.09, 1.0),
		"col_sky_ref": Color(0.56, 0.50, 0.42, 1.0),
		"col_foam": Color(0.70, 0.68, 0.62, 1.0),
	}, metrics)
	for i in range(pts.size()):
		var p: Vector3 = pts[i]
		var lz := p.z + (-5.2 if i % 2 == 0 else 5.2)
		var ly := sample_height("england_industrial", p.x, lz)
		if i == 9:
			# Grand Victorian Chronometer Clocktower
			_add_box(static_root, Vector3(3.6, 8.2, 3.6), Vector3(p.x, ly + 4.1, lz), Vector3.ZERO, brick)
			_add_cyl(static_root, 1.15, 1.15, 0.35, 18, Vector3(p.x, ly + 6.8, lz + 1.8), lamp, Vector3(90, 0, 0))
			_add_cyl(static_root, 0.12, 2.35, 2.8, 4, Vector3(p.x, ly + 9.6, lz), iron)
		else:
			_add_box(static_root, Vector3(3.8, 2.4, 2.8), Vector3(p.x, ly + 1.2, lz), Vector3.ZERO, brick)
			_add_cyl(static_root, 0.38, 0.52, 5.2 + float(i % 3) * 1.1, 8, Vector3(p.x + 1.2, ly + 3.4, lz - 0.6), brick)
			_add_cyl(static_root, 0.16, 0.16, 0.35, 8, Vector3(p.x - 1.5, ly + 1.8, lz + 1.5), lamp)
		metrics["landmarks"] = int(metrics["landmarks"]) + 1
	# Sculpted iron rail bridge, brick warehouses, cathedral & clocktower skyline + fog wisps
	var rbridge := load_glb_cb.call("res://assets/models/env_kits/env_chicago_rail_bridge.glb") as Node3D
	if rbridge != null:
		rbridge.position = Vector3(0.0, 0.65, 0.0)
		rbridge.rotation_degrees.y = 90.0
		rbridge.scale = Vector3(1.15, 1.05, 1.15)
		static_root.add_child(rbridge)
	else:
		_add_box(static_root, Vector3(2.2, 0.45, 18.0), Vector3(0.0, 2.6, 0.0), Vector3.ZERO, iron)
		for pz in [-6.5, -2.0, 2.5, 7.0]:
			_add_box(static_root, Vector3(1.8, 3.2, 0.9), Vector3(0.0, 1.0, pz), Vector3.ZERO, brick)
	for wh_p in [Vector3(-12.0, 1.1, -9.5), Vector3(10.0, 1.1, 10.5)]:
		var wh := load_glb_cb.call("res://assets/models/env_kits/env_chicago_warehouse.glb") as Node3D
		if wh != null:
			wh.position = wh_p
			wh.scale = Vector3.ONE * 1.15
			static_root.add_child(wh)
	var cath := load_glb_cb.call("res://assets/models/globe_diorama/globe_landmark_gothic_cathedral.glb") as Node3D
	if cath != null:
		cath.position = Vector3(-18.5, sample_height("england_industrial", -18.5, -11.5), -11.5)
		cath.scale = Vector3.ONE * 1.85
		static_root.add_child(cath)
	var twr := load_glb_cb.call("res://assets/models/globe_diorama/globe_landmark_chicago_tower.glb") as Node3D
	if twr != null:
		twr.position = Vector3(16.0, sample_height("england_industrial", 16.0, -11.0), -11.0)
		twr.scale = Vector3.ONE * 1.55
		static_root.add_child(twr)
	var steam_cl := load_glb_cb.call("res://assets/models/env_kits/cloud_02.glb") as Node3D
	if steam_cl != null:
		steam_cl.position = Vector3(4.0, 6.2, -13.0)
		steam_cl.scale = Vector3.ONE * 1.3
		static_root.add_child(steam_cl)
	_add_cyl(static_root, 1.6, 1.6, 0.25, 16, Vector3(24.0, 4.2, -9.0), brass, Vector3(90, 0, 0))
	metrics["foliage_count"] = 10


static func _build_japan_1945(static_root: Node3D, water_list: Array[Node3D], pts: Array[Vector3], load_glb_cb: Callable, river_shader: Shader, metrics: Dictionary) -> void:
	var cedar := _mat(Color(0.28, 0.22, 0.18), 0.88, 0.02)
	var stone := _mat(Color(0.46, 0.46, 0.44), 0.90, 0.02, Color.BLACK, 0.0, "res://assets/table/stone_floor.png")
	var lantern := _mat(Color(0.96, 0.78, 0.46), 0.42, 0.0, Color(0.94, 0.68, 0.32), 0.88)
	var pine := _mat(Color(0.18, 0.27, 0.22), 0.92, 0.0)
	_add_water_sheet("japan_1945", static_root, water_list, river_shader, 0.05, {
		"col_shallow": Color(0.14, 0.22, 0.28, 1.0),
		"col_mid": Color(0.08, 0.14, 0.22, 1.0),
		"col_deep": Color(0.04, 0.08, 0.14, 1.0),
		"col_sky_ref": Color(0.60, 0.50, 0.46, 1.0),
		"col_foam": Color(0.76, 0.74, 0.72, 1.0),
	}, metrics)
	for i in range(pts.size()):
		var p: Vector3 = pts[i]
		var lz := maxf(1.5, p.z + 2.8)
		var ly := sample_height("japan_1945", p.x, lz)
		# Solemn stone lantern & cedar watchtower/pavilion
		_add_box(static_root, Vector3(0.48, 1.35, 0.48), Vector3(p.x - 1.2, ly + 0.65, lz - 1.2), Vector3.ZERO, stone)
		_add_box(static_root, Vector3(0.38, 0.34, 0.38), Vector3(p.x - 1.2, ly + 1.48, lz - 1.2), Vector3.ZERO, lantern)
		_add_box(static_root, Vector3(0.76, 0.20, 0.76), Vector3(p.x - 1.2, ly + 1.72, lz - 1.2), Vector3.ZERO, stone)
		if i == 0 or i == 4 or i == 9:
			_add_box(static_root, Vector3(3.2, 2.0, 2.8), Vector3(p.x, ly + 1.0, lz + 1.6), Vector3.ZERO, cedar)
			_add_box(static_root, Vector3(4.0, 0.34, 3.5), Vector3(p.x, ly + 2.15, lz + 1.6), Vector3.ZERO, stone)
		metrics["landmarks"] = int(metrics["landmarks"]) + 1
	var rng := RandomNumberGenerator.new(); rng.seed = 1945
	var j_bridge := load_glb_cb.call("res://assets/models/globe_diorama/globe_bridge_arch_span.glb") as Node3D
	if j_bridge != null:
		j_bridge.position = Vector3(-4.0, 0.45, -4.5)
		j_bridge.rotation_degrees.y = 82.0
		j_bridge.scale = Vector3(1.4, 1.0, 1.15)
		static_root.add_child(j_bridge)
	for ci in range(8):
		var cx := -24.0 + float(ci) * 6.8
		var cz := 16.5 if ci % 2 == 0 else -14.5
		var cy := sample_height("japan_1945", cx, cz)
		var hill := load_glb_cb.call("res://assets/models/globe_diorama/globe_mtn_highland_crag.glb") as Node3D
		if hill != null:
			hill.position = Vector3(cx, cy - 0.6, cz)
			hill.rotation_degrees.y = rng.randf_range(0.0, 360.0)
			hill.scale = Vector3.ONE * rng.randf_range(1.6, 2.3)
			static_root.add_child(hill)
	for pi in range(22):
		var px := rng.randf_range(-27, 27)
		var pz := rng.randf_range(3.0, 16.5)
		var py := sample_height("japan_1945", px, pz)
		var pine_p := "res://assets/models/globe_diorama/globe_forest_conifer_taiga_b.glb" if pi % 2 == 0 else "res://assets/models/env_kits/env_bohemia_pine.glb"
		var tr := load_glb_cb.call(pine_p) as Node3D
		if tr != null:
			tr.position = Vector3(px, py - 0.1, pz)
			tr.scale = Vector3.ONE * rng.randf_range(0.95, 1.5)
			static_root.add_child(tr)
		else:
			_add_cyl(static_root, 0.14, 0.20, 1.4, 6, Vector3(px, py + 0.7, pz), cedar)
			_add_cyl(static_root, 0.12, 1.05, 2.1, 7, Vector3(px, py + 2.2, pz), pine)
		metrics["foliage_count"] = int(metrics["foliage_count"]) + 1


static func _build_usa_2027(static_root: Node3D, _water_list: Array[Node3D], pts: Array[Vector3], load_glb_cb: Callable, _river_shader: Shader, metrics: Dictionary) -> void:
	# Canonical mountain-ridge stone Observatory-Temple housing upright ~2.8m chronometer console (no apocalypse)
	var stone := _mat(Color(0.50, 0.50, 0.54), 0.88, 0.06, Color.BLACK, 0.0, "res://assets/table/stone_floor.png")
	var brass := _mat(Color(0.82, 0.66, 0.30), 0.28, 0.88, Color(0.76, 0.58, 0.20), 0.22)
	var dial := _mat(Color(0.78, 0.88, 0.96), 0.18, 0.32, Color(0.46, 0.78, 0.96), 0.85)
	var slate := _mat(Color(0.24, 0.26, 0.30), 0.74, 0.25)
	for i in range(pts.size()):
		var p: Vector3 = pts[i]
		var ly := sample_height("usa_2027", p.x, p.z)
		if i == 9:
			# Observatory-Temple dome & canonical upright chronometer console landmark
			_add_box(static_root, Vector3(6.8, 1.2, 6.2), Vector3(p.x, ly + 0.5, p.z), Vector3.ZERO, stone)
			_add_cyl(static_root, 2.6, 2.9, 2.8, 14, Vector3(p.x, ly + 2.4, p.z), stone)
			_add_cyl(static_root, 0.6, 2.8, 2.2, 14, Vector3(p.x, ly + 4.8, p.z), slate)
			# Upright chronometer console silhouette on stone plinth
			_add_box(static_root, Vector3(1.1, 2.8, 0.72), Vector3(p.x - 3.6, ly + 2.0, p.z), Vector3.ZERO, brass)
			_add_cyl(static_root, 0.44, 0.44, 0.20, 16, Vector3(p.x - 3.6, ly + 2.55, p.z + 0.42), dial, Vector3(90, 0, 0))
		else:
			# Terraced alpine stone steps & brass instrument plinths
			_add_box(static_root, Vector3(3.4, 0.8, 3.0), Vector3(p.x, ly + 0.3, p.z), Vector3.ZERO, stone)
			_add_cyl(static_root, 0.28, 0.34, 1.8, 8, Vector3(p.x, ly + 1.4, p.z - 2.6), brass)
			_add_cyl(static_root, 0.22, 0.22, 0.14, 12, Vector3(p.x, ly + 2.35, p.z - 2.6), dial)
		metrics["landmarks"] = int(metrics["landmarks"]) + 1
	var rng := RandomNumberGenerator.new(); rng.seed = 2027
	for ci in range(14):
		var cx := rng.randf_range(-28, 28)
		var cz := (1.0 if ci % 2 == 0 else -1.0) * rng.randf_range(9.5, 18.0)
		var cy := sample_height("usa_2027", cx, cz)
		var m_p := "res://assets/models/globe_diorama/globe_mtn_alpine_spire.glb" if ci % 2 == 0 else "res://assets/models/globe_diorama/globe_mtn_himalaya_horn.glb"
		var crag := load_glb_cb.call(m_p) as Node3D
		if crag != null:
			crag.position = Vector3(cx, cy - 0.5, cz)
			crag.rotation_degrees.y = rng.randf_range(0.0, 360.0)
			crag.scale = Vector3.ONE * rng.randf_range(1.8, 3.0)
			static_root.add_child(crag)
		else:
			_add_cyl(static_root, 0.7, 2.8, 5.4, 6, Vector3(cx, cy + 1.8, cz), slate)
		metrics["foliage_count"] = int(metrics["foliage_count"]) + 1
	for ti in range(10):
		var tx := rng.randf_range(-24, 20)
		var tz := (1.0 if ti % 2 == 0 else -1.0) * rng.randf_range(5.5, 10.5)
		var ty := sample_height("usa_2027", tx, tz)
		var tr := load_glb_cb.call("res://assets/models/globe_diorama/globe_forest_conifer_alpine_a.glb") as Node3D
		if tr != null:
			tr.position = Vector3(tx, ty - 0.1, tz)
			tr.scale = Vector3.ONE * rng.randf_range(0.95, 1.45)
			static_root.add_child(tr)
	for wi in range(2):
		var cl := load_glb_cb.call("res://assets/models/env_kits/cloud_04.glb") as Node3D
		if cl != null:
			cl.position = Vector3(-12.0 + float(wi) * 24.0, 9.2, -13.0)
			cl.scale = Vector3.ONE * 1.35
			static_root.add_child(cl)
