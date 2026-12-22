class_name PrehistoricLogTableBuilder
extends RefCounted

## Builds a primitive rough-logs & tree-trunks duel table for the Prehistoric Ukraine arena (P8-27).
## Preserves the exact flat playable card bed top at y=0.814 within r<=1.32 so every card,
## deck shoe, sword, relic, hitbox, shadow, and choreography slot works identically.

const Toon := preload("res://scripts/toon_style.gd")
const MeshBatchHelper := preload("res://scripts/core/mesh_batch_helper.gd")

const BARK_ALBEDO := "res://assets/textures/table/pravek_rough_bark_albedo.png"
const BARK_NORMAL := "res://assets/textures/table/pravek_rough_bark_normal.png"
const WOOD_FALLBACK := "res://assets/table/wood.png"
const HIDE_ALBEDO := "res://assets/gloves/glove_leather.png"


static func _make_bark_mat(tint: Color, scale_val: float = 0.85) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.roughness = 0.94
	m.metallic = 0.0
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_triplanar_sharpness = 3.2
	m.uv1_scale = Vector3(scale_val, scale_val, scale_val)
	var alb := Toon.tex(BARK_ALBEDO) if (ResourceLoader.exists(BARK_ALBEDO) or FileAccess.file_exists(BARK_ALBEDO)) else null
	if alb == null:
		alb = Toon.tex(WOOD_FALLBACK)
	if alb != null:
		m.albedo_texture = alb
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		m.albedo_color = Color.WHITE.lerp(tint, 0.58)
	else:
		m.albedo_color = tint
	var nrm := Toon.tex(BARK_NORMAL) if (ResourceLoader.exists(BARK_NORMAL) or FileAccess.file_exists(BARK_NORMAL)) else null
	if nrm != null:
		m.normal_enabled = true
		m.normal_texture = nrm
		m.normal_scale = 1.45
	return m


static func _make_endgrain_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.56, 0.41, 0.25)
	m.roughness = 0.90
	m.metallic = 0.0
	var tex := Toon.tex(WOOD_FALLBACK)
	if tex != null:
		m.albedo_texture = tex
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m


static func _make_rope_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.62, 0.48, 0.30)
	m.roughness = 0.96
	m.metallic = 0.0
	return m


static func _make_hide_mat() -> StandardMaterial3D:
	# Seamless weathered rawhide/timber center without medieval glove stitching seams
	var m := StandardMaterial3D.new()
	m.roughness = 0.94
	m.metallic = 0.0
	var tex := Toon.tex(WOOD_FALLBACK)
	if tex != null:
		m.albedo_texture = tex
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		m.uv1_scale = Vector3(3.2, 3.2, 3.2)
		m.albedo_color = Color(0.56, 0.42, 0.27)
	else:
		m.albedo_color = Color(0.46, 0.34, 0.21)
	var nrm := Toon.tex(BARK_NORMAL) if (ResourceLoader.exists(BARK_NORMAL) or FileAccess.file_exists(BARK_NORMAL)) else null
	if nrm != null:
		m.normal_enabled = true
		m.normal_texture = nrm
		m.normal_scale = 0.45
	return m


static func _add_rough_log(
	parent: Node3D,
	center: Vector3,
	axis_dir: Vector3,
	length: float,
	radius_a: float,
	radius_b: float,
	bark_mat: Material,
	cap_mat: Material,
	seed_val: int,
	flat_top: bool = false
) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var seg_r := 10
	var seg_l := 5
	var half_l := length * 0.5
	var rings: Array = []

	for li in range(seg_l + 1):
		var t := float(li) / float(seg_l)
		var y_ax := lerpf(-half_l, half_l, t)
		var rad_base := lerpf(radius_a, radius_b, t)
		# Slight organic trunk bend (crooked timber, never machined cylinder)
		var bend_x := sin(t * PI) * rng.randf_range(-0.018, 0.018)
		var bend_z := sin(t * PI) * rng.randf_range(-0.016, 0.016)
		var ring: Array[Vector3] = []
		for ri in range(seg_r):
			var a := float(ri) * TAU / float(seg_r)
			var lump := 1.0 + rng.randf_range(-0.085, 0.095)
			var px := cos(a) * rad_base * lump + bend_x
			var pz := sin(a) * rad_base * lump + bend_z
			if flat_top and pz < -rad_base * 0.22:
				pz = maxf(pz, -rad_base * 0.55)
			ring.append(Vector3(px, y_ax, pz))
		rings.append(ring)

	for li in range(seg_l):
		var r0: Array = rings[li]
		var r1: Array = rings[li + 1]
		var v0 := float(li) * 0.55
		var v1 := float(li + 1) * 0.55
		for ri in range(seg_r):
			var rn := (ri + 1) % seg_r
			var u0 := float(ri) / float(seg_r) * 2.0
			var u1 := float(ri + 1) / float(seg_r) * 2.0
			var p00: Vector3 = r0[ri]
			var p10: Vector3 = r0[rn]
			var p01: Vector3 = r1[ri]
			var p11: Vector3 = r1[rn]
			st.set_uv(Vector2(u0, v0)); st.add_vertex(p00)
			st.set_uv(Vector2(u1, v0)); st.add_vertex(p10)
			st.set_uv(Vector2(u1, v1)); st.add_vertex(p11)
			st.set_uv(Vector2(u0, v0)); st.add_vertex(p00)
			st.set_uv(Vector2(u1, v1)); st.add_vertex(p11)
			st.set_uv(Vector2(u0, v1)); st.add_vertex(p01)
	st.generate_normals()

	var log_node := Node3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = bark_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	log_node.add_child(mi)

	# Sawed/chopped pale end-grain caps (reads unmistakably as real tree trunks!)
	var cap_st := SurfaceTool.new()
	cap_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bot_ring: Array = rings[0]
	var top_ring: Array = rings[seg_l]
	var bot_c := Vector3(0.0, -half_l, 0.0)
	var top_c := Vector3(0.0, half_l, 0.0)
	for ri in range(seg_r):
		var rn := (ri + 1) % seg_r
		cap_st.set_uv(Vector2(0.5, 0.5)); cap_st.add_vertex(bot_c)
		cap_st.set_uv(Vector2(0.5 + cos(float(rn) * TAU / seg_r) * 0.45, 0.5 + sin(float(rn) * TAU / seg_r) * 0.45)); cap_st.add_vertex(bot_ring[rn])
		cap_st.set_uv(Vector2(0.5 + cos(float(ri) * TAU / seg_r) * 0.45, 0.5 + sin(float(ri) * TAU / seg_r) * 0.45)); cap_st.add_vertex(bot_ring[ri])

		cap_st.set_uv(Vector2(0.5, 0.5)); cap_st.add_vertex(top_c)
		cap_st.set_uv(Vector2(0.5 + cos(float(ri) * TAU / seg_r) * 0.45, 0.5 + sin(float(ri) * TAU / seg_r) * 0.45)); cap_st.add_vertex(top_ring[ri])
		cap_st.set_uv(Vector2(0.5 + cos(float(rn) * TAU / seg_r) * 0.45, 0.5 + sin(float(rn) * TAU / seg_r) * 0.45)); cap_st.add_vertex(top_ring[rn])
	cap_st.generate_normals()
	var cap_mi := MeshInstance3D.new()
	cap_mi.mesh = cap_st.commit()
	cap_mi.material_override = cap_mat
	cap_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	log_node.add_child(cap_mi)

	var dir_n := axis_dir.normalized()
	log_node.position = center
	var up_ref := Vector3.UP if absf(dir_n.dot(Vector3.UP)) < 0.96 else Vector3.FORWARD
	var x_ax := up_ref.cross(dir_n).normalized()
	var z_ax := dir_n.cross(x_ax).normalized()
	log_node.basis = Basis(x_ax, dir_n, z_ax)
	parent.add_child(log_node)


static func _add_lashing(parent: Node3D, pos: Vector3, axis_dir: Vector3, radius: float, rope_mat: Material) -> void:
	# Tight flat-wrapped sinew rope bands hugging the actual log radius (no oversized floating hoops!)
	var dir_n := axis_dir.normalized()
	var up_ref := Vector3.UP if absf(dir_n.dot(Vector3.UP)) < 0.95 else Vector3.FORWARD
	var x_ax := up_ref.cross(dir_n).normalized()
	var z_ax := dir_n.cross(x_ax).normalized()
	var basis_l := Basis(x_ax, dir_n, z_ax)
	for i in range(3):
		var mi := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = radius
		cm.bottom_radius = radius
		cm.height = 0.024
		cm.radial_segments = 12
		mi.mesh = cm
		mi.position = pos + dir_n * ((float(i) - 1.0) * 0.032)
		mi.basis = basis_l
		mi.material_override = rope_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mi)


static func build_table(parent: Node3D) -> Node3D:
	var root := Node3D.new()
	root.name = "PrehistoricLogTable"
	parent.add_child(root)

	var bark_dark := _make_bark_mat(Color(0.32, 0.21, 0.13), 0.92)
	var bark_warm := _make_bark_mat(Color(0.46, 0.31, 0.19), 0.80)
	var cap_mat := _make_endgrain_mat()
	var rope_mat := _make_rope_mat()
	var hide_mat := _make_hide_mat()

	var rng := RandomNumberGenerator.new()
	rng.seed = 8027

	# 1. Heavy uneven split-log deck planks spanning left-to-right (outer bark planks VISIBLE around the card bed!)
	var plank_count := 12
	for pi in range(plank_count):
		var t := float(pi) / float(plank_count - 1)
		var pz := lerpf(-1.32, 1.32, t)
		# Taper lengths gently like a round-ish hand-laid log raft table, with protruding rough ends
		var chord := sqrt(maxf(0.32, 1.56 * 1.56 - pz * pz)) * 2.0
		var plen := chord + rng.randf_range(0.18, 0.42)
		var r_a := rng.randf_range(0.105, 0.125)
		var r_b := rng.randf_range(0.102, 0.122)
		var px_off := rng.randf_range(-0.08, 0.08)
		var p_mat := bark_warm if (pi % 2 == 0) else bark_dark
		_add_rough_log(
			root,
			Vector3(px_off, 0.728 + rng.randf_range(-0.006, 0.006), pz),
			Vector3(1.0, rng.randf_range(-0.006, 0.006), rng.randf_range(-0.020, 0.020)),
			plen,
			r_a,
			r_b,
			p_mat,
			cap_mat,
			8100 + pi * 17,
			true
		)

	# 2. Rugged overlapping octagonal framing rim logs with projecting notched corners
	# Breaks the circular medieval tavern silhouette immediately from the live gameplay camera!
	var sides := 8
	var rim_r := 1.34
	for si in range(sides):
		var a0 := float(si) * TAU / float(sides) + 0.18
		var a1 := float(si + 1) * TAU / float(sides) + 0.18
		var p0 := Vector3(cos(a0) * rim_r, 0.0, sin(a0) * rim_r)
		var p1 := Vector3(cos(a1) * rim_r, 0.0, sin(a1) * rim_r)
		var mid := (p0 + p1) * 0.5
		var seg_dir := (p1 - p0).normalized()
		var seg_len := p0.distance_to(p1) + rng.randf_range(0.32, 0.48)
		# Keep the camera-facing front edge (z > 0.95) slightly lower so hand cards are never obscured
		var is_front := (mid.z > 0.95)
		var rad_l := 0.068 if is_front else rng.randf_range(0.095, 0.115)
		var y_c := 0.778 if is_front else (0.808 if (si % 2 == 0) else 0.826)
		_add_rough_log(
			root,
			Vector3(mid.x, y_c, mid.z),
			seg_dir,
			seg_len,
			rad_l * rng.randf_range(0.95, 1.06),
			rad_l * rng.randf_range(0.94, 1.08),
			bark_dark if (si % 2 == 0) else bark_warm,
			cap_mat,
			8300 + si * 23,
			false
		)
		# Tight flat sinew band wrapped snugly around the overlapping log end
		_add_lashing(root, Vector3(p0.x, y_c, p0.z), seg_dir, rad_l * 1.06, rope_mat)

	# 3. Two heavy transverse under-beams + 4 flared tree-stump legs + diagonal branch struts
	for sx in [-0.90, 0.90]:
		_add_rough_log(
			root,
			Vector3(sx, 0.59, 0.0),
			Vector3(0.0, 0.0, 1.0),
			2.72,
			0.115,
			0.125,
			bark_dark,
			cap_mat,
			8500 + int(sx * 100.0)
		)
	var leg_coords := [
		Vector3(-0.96, 0.35, -0.82),
		Vector3(0.96, 0.35, -0.82),
		Vector3(-0.96, 0.35, 0.82),
		Vector3(0.96, 0.35, 0.82),
	]
	for li in range(leg_coords.size()):
		var lc: Vector3 = leg_coords[li]
		# Thick irregular tree-stump leg wider at the ground
		_add_rough_log(
			root,
			lc,
			Vector3(rng.randf_range(-0.04, 0.04), 1.0, rng.randf_range(-0.04, 0.04)),
			0.72,
			0.21,
			0.145,
			bark_dark,
			cap_mat,
			8700 + li * 31
		)
		_add_lashing(root, Vector3(lc.x, 0.56, lc.z), Vector3.UP, 0.162, rope_mat)
		# Diagonal branch brace toward center beam
		var brace_end := Vector3(lc.x * 0.45, 0.60, lc.z * 0.95)
		var brace_start := Vector3(lc.x, 0.22, lc.z)
		_add_rough_log(
			root,
			(brace_start + brace_end) * 0.5,
			(brace_end - brace_start).normalized(),
			brace_start.distance_to(brace_end) + 0.08,
			0.055,
			0.062,
			bark_warm,
			cap_mat,
			8900 + li * 29
		)

	# 4. Flat weathered timber/rawhide central play mat (top y=0.814, r=1.10 so outer bark logs frame gameplay!)
	var hide_st := SurfaceTool.new()
	hide_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var h_segs := 32
	var hide_y := 0.814
	hide_st.set_uv(Vector2(0.5, 0.5)); hide_st.set_normal(Vector3.UP)
	var center_v := Vector3(0.0, hide_y, 0.0)
	for hi in range(h_segs):
		var a0 := float(hi) * TAU / float(h_segs)
		var a1 := float(hi + 1) * TAU / float(h_segs)
		# Slightly organic rough-cut pelt rim nestled inside the framing bark logs
		var r0 := 1.12 + sin(a0 * 5.0 + 0.4) * 0.026 + cos(a0 * 9.0) * 0.015
		var r1 := 1.12 + sin(a1 * 5.0 + 0.4) * 0.026 + cos(a1 * 9.0) * 0.015
		var p0 := Vector3(cos(a0) * r0, hide_y, sin(a0) * r0)
		var p1 := Vector3(cos(a1) * r1, hide_y, sin(a1) * r1)
		hide_st.set_uv(Vector2(0.5, 0.5)); hide_st.add_vertex(center_v)
		hide_st.set_uv(Vector2(0.5 + cos(a0) * 0.48, 0.5 + sin(a0) * 0.48)); hide_st.add_vertex(p0)
		hide_st.set_uv(Vector2(0.5 + cos(a1) * 0.48, 0.5 + sin(a1) * 0.48)); hide_st.add_vertex(p1)
	hide_st.generate_normals()
	var hide_mi := MeshInstance3D.new()
	hide_mi.name = "StretchedHidePlayBed"
	hide_mi.mesh = hide_st.commit()
	hide_mi.material_override = hide_mat
	hide_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(hide_mi)

	# Wooden peg studs securing the inner mat onto the split logs
	var peg_mat := _make_rope_mat()
	var peg_mesh := CylinderMesh.new()
	peg_mesh.top_radius = 0.013
	peg_mesh.bottom_radius = 0.016
	peg_mesh.height = 0.018
	peg_mesh.radial_segments = 6
	for pi2 in range(16):
		var pa := float(pi2) * TAU / 16.0
		var pr := 1.10 + sin(pa * 5.0 + 0.4) * 0.024
		var pmi := MeshInstance3D.new()
		pmi.mesh = peg_mesh
		pmi.position = Vector3(cos(pa) * pr, hide_y + 0.005, sin(pa) * pr)
		pmi.material_override = peg_mat
		pmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(pmi)

	# Inner bark log collar ring framing the playable hide mat cleanly
	var ring_mi := MeshInstance3D.new()
	var rtm := TorusMesh.new()
	rtm.inner_radius = 1.12
	rtm.outer_radius = 1.24
	rtm.rings = 24
	rtm.ring_segments = 6
	ring_mi.mesh = rtm
	ring_mi.position = Vector3(0.0, 0.806, 0.0)
	ring_mi.scale = Vector3(1.0, 0.36, 1.0)
	ring_mi.material_override = bark_dark
	ring_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(ring_mi)

	# Merge static log/lashing/peg meshes into minimal draw calls
	MeshBatchHelper.merge_static_meshes(root, false, "pravek_log_table_v1")
	return root
