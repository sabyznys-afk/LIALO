class_name RegionalRiverBridgeBuilder
extends RefCounted

## LIALO Neon Upscale — Shared Architectural 3D River Bridge & Progressive Construction Builder.
## Builds both CompletedBridge (arched stone deck, spandrels, beveled parapets, stone bollards,
## chamfered cutwater piers) and UnderConstructionBridge (stone abutments + timber scaffolding
## beams & plank catwalk) for Nile & Tiber crossings without duplicating geometry logic.


static func build_bridge_group(
	era_root: Node3D,
	group_name: String,
	all_samples: Array[Vector3],
	s0: int,
	s1: int,
	unlock_stage_idx: int,
	stone_mat: Material,
	timber_mat: Material
) -> Node3D:
	var grp := Node3D.new()
	grp.name = group_name
	grp.set_meta("unlock_stage_idx", unlock_stage_idx)
	era_root.add_child(grp)

	var completed := Node3D.new()
	completed.name = "CompletedBridge"
	grp.add_child(completed)

	var under_con := Node3D.new()
	under_con.name = "UnderConstructionBridge"
	under_con.visible = false
	grp.add_child(under_con)

	var span_len := s1 - s0
	var deck_hw := 0.58
	var curb_hw := 0.72
	var wall_t := 0.14
	var wall_h := 0.36
	var arch_depth := 0.38

	# --- 1. Completed Bridge: Paved Deck + Curved Arch Spandrels + Parapets ---
	var dst := SurfaceTool.new()
	dst.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in range(s0, s1):
		var q0 := all_samples[k]
		var q1 := all_samples[k + 1]
		var d := q1 - q0
		d.y = 0.0
		if d.length_squared() < 0.0001:
			continue
		d = d.normalized()
		var np := Vector3(-d.z, 0.0, d.x)
		var p_in := np * deck_hw
		var p_out := np * curb_hw
		var uv0 := float(k) * 0.25
		var uv1 := float(k + 1) * 0.25

		# Paved stone carriageway (+Y upward normal in Godot CW front-face winding)
		dst.set_uv(Vector2(0.0, uv0)); dst.add_vertex(q0 - p_in)
		dst.set_uv(Vector2(1.0, uv1)); dst.add_vertex(q1 + p_in)
		dst.set_uv(Vector2(1.0, uv0)); dst.add_vertex(q0 + p_in)
		dst.set_uv(Vector2(0.0, uv0)); dst.add_vertex(q0 - p_in)
		dst.set_uv(Vector2(0.0, uv1)); dst.add_vertex(q1 - p_in)
		dst.set_uv(Vector2(1.0, uv1)); dst.add_vertex(q1 + p_in)

		# Curved arch underside soffit (-Y downward normal)
		var soff0 := Vector3(0.0, -arch_depth, 0.0)
		var soff1 := Vector3(0.0, -arch_depth, 0.0)
		dst.set_uv(Vector2(0.0, uv0)); dst.add_vertex(q0 - p_in + soff0)
		dst.set_uv(Vector2(1.0, uv0)); dst.add_vertex(q0 + p_in + soff0)
		dst.set_uv(Vector2(1.0, uv1)); dst.add_vertex(q1 + p_in + soff1)
		dst.set_uv(Vector2(0.0, uv0)); dst.add_vertex(q0 - p_in + soff0)
		dst.set_uv(Vector2(1.0, uv1)); dst.add_vertex(q1 + p_in + soff1)
		dst.set_uv(Vector2(0.0, uv1)); dst.add_vertex(q1 - p_in + soff1)

		# Parapets & deep spandrel side walls (explicit CW normals outward/up/inward)
		for side in [-1.0, 1.0]:
			var sf := float(side)
			var in_v := np * (curb_hw - wall_t) * sf
			var out_v := np * curb_hw * sf
			var v_lo := in_v if sf > 0.0 else out_v
			var v_hi := out_v if sf > 0.0 else in_v
			var top_y := Vector3(0.0, wall_h, 0.0)
			var bot_y := Vector3(0.0, -arch_depth, 0.0)
			# Coping top (+Y upward normal)
			dst.set_uv(Vector2(0.0, uv0)); dst.add_vertex(q0 + v_lo + top_y)
			dst.set_uv(Vector2(0.3, uv1)); dst.add_vertex(q1 + v_hi + top_y)
			dst.set_uv(Vector2(0.3, uv0)); dst.add_vertex(q0 + v_hi + top_y)
			dst.set_uv(Vector2(0.0, uv0)); dst.add_vertex(q0 + v_lo + top_y)
			dst.set_uv(Vector2(0.0, uv1)); dst.add_vertex(q1 + v_lo + top_y)
			dst.set_uv(Vector2(0.3, uv1)); dst.add_vertex(q1 + v_hi + top_y)
			# Outer spandrel wall (+side * np outward normal)
			if sf > 0.0:
				dst.set_uv(Vector2(0.0, uv0)); dst.add_vertex(q0 + out_v + bot_y)
				dst.set_uv(Vector2(1.0, uv1)); dst.add_vertex(q1 + out_v + top_y)
				dst.set_uv(Vector2(1.0, uv0)); dst.add_vertex(q0 + out_v + top_y)
				dst.set_uv(Vector2(0.0, uv0)); dst.add_vertex(q0 + out_v + bot_y)
				dst.set_uv(Vector2(1.0, uv1)); dst.add_vertex(q1 + out_v + bot_y)
				dst.set_uv(Vector2(1.0, uv0)); dst.add_vertex(q1 + out_v + top_y)
				# Inner parapet wall (-np normal)
				dst.set_uv(Vector2(0.0, uv0)); dst.add_vertex(q0 + in_v + top_y)
				dst.set_uv(Vector2(0.5, uv1)); dst.add_vertex(q1 + in_v)
				dst.set_uv(Vector2(0.5, uv0)); dst.add_vertex(q0 + in_v)
				dst.set_uv(Vector2(0.0, uv0)); dst.add_vertex(q0 + in_v + top_y)
				dst.set_uv(Vector2(0.5, uv1)); dst.add_vertex(q1 + in_v + top_y)
				dst.set_uv(Vector2(0.5, uv0)); dst.add_vertex(q1 + in_v)
			else:
				dst.set_uv(Vector2(0.0, uv0)); dst.add_vertex(q0 + out_v + bot_y)
				dst.set_uv(Vector2(1.0, uv0)); dst.add_vertex(q0 + out_v + top_y)
				dst.set_uv(Vector2(1.0, uv1)); dst.add_vertex(q1 + out_v + top_y)
				dst.set_uv(Vector2(0.0, uv0)); dst.add_vertex(q0 + out_v + bot_y)
				dst.set_uv(Vector2(1.0, uv1)); dst.add_vertex(q1 + out_v + top_y)
				dst.set_uv(Vector2(1.0, uv1)); dst.add_vertex(q1 + out_v + bot_y)
				# Inner parapet wall (+np normal)
				dst.set_uv(Vector2(0.0, uv0)); dst.add_vertex(q0 + in_v + top_y)
				dst.set_uv(Vector2(0.5, uv0)); dst.add_vertex(q0 + in_v)
				dst.set_uv(Vector2(0.5, uv1)); dst.add_vertex(q1 + in_v)
				dst.set_uv(Vector2(0.0, uv0)); dst.add_vertex(q0 + in_v + top_y)
				dst.set_uv(Vector2(0.5, uv1)); dst.add_vertex(q1 + in_v)
				dst.set_uv(Vector2(0.5, uv1)); dst.add_vertex(q1 + in_v + top_y)

	dst.generate_normals()
	var bridge_mi := MeshInstance3D.new()
	bridge_mi.name = "BridgeDeckAndParapets"
	bridge_mi.mesh = dst.commit()
	bridge_mi.material_override = stone_mat
	bridge_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	completed.add_child(bridge_mi)

	# Stone bollard posts along parapets
	var bollard_mesh := BoxMesh.new()
	bollard_mesh.size = Vector3(0.20, 0.22, 0.20)
	var b_step := maxi(2, span_len / 5)
	for k in range(s0, s1 + 1, b_step):
		var qp := all_samples[k]
		var fdir := _sample_dir(all_samples, k, s0, s1)
		var np := Vector3(-fdir.z, 0.0, fdir.x)
		var yaw := atan2(fdir.x, fdir.z)
		for side in [-1.0, 1.0]:
			var post := MeshInstance3D.new()
			post.mesh = bollard_mesh
			post.material_override = stone_mat
			post.position = qp + np * (curb_hw - wall_t * 0.5) * float(side) + Vector3(0.0, wall_h + 0.09, 0.0)
			post.rotation.y = yaw
			post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			completed.add_child(post)

	# Chamfered cutwater piers + plinth bases rooted into riverbed
	var pier_count := maxi(2, mini(5, span_len / 3))
	var pier_shaft := CylinderMesh.new()
	pier_shaft.top_radius = 0.28
	pier_shaft.bottom_radius = 0.34
	pier_shaft.height = 2.4
	pier_shaft.radial_segments = 6
	var pier_cap := BoxMesh.new()
	pier_cap.size = Vector3(1.56, 0.24, 0.54)
	for pi in range(pier_count + 1):
		var idx := clampi(s0 + int(round(float(pi) / float(pier_count) * float(span_len))), s0, s1)
		var qp := all_samples[idx]
		var fdir := _sample_dir(all_samples, idx, s0, s1)
		var np := Vector3(-fdir.z, 0.0, fdir.x)
		var yaw := atan2(fdir.x, fdir.z)
		for side in [-0.52, 0.52]:
			var shaft := MeshInstance3D.new()
			shaft.mesh = pier_shaft
			shaft.material_override = stone_mat
			shaft.position = Vector3(qp.x, qp.y - 1.32, qp.z) + np * float(side)
			shaft.rotation.y = yaw
			shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			completed.add_child(shaft)
		var cap := MeshInstance3D.new()
		cap.mesh = pier_cap
		cap.material_override = stone_mat
		cap.position = Vector3(qp.x, qp.y - 0.30, qp.z)
		cap.rotation.y = yaw
		completed.add_child(cap)

	# Solid stone approach abutment blocks seated into both riverbanks so Via Appia joins seamlessly
	var comp_abut_box := BoxMesh.new()
	comp_abut_box.size = Vector3(1.66, 1.8, 1.45)
	for end_idx in [s0, s1]:
		var ae := clampi(end_idx, s0, s1)
		var qp := all_samples[ae]
		var fdir := _sample_dir(all_samples, ae, s0, s1)
		var abut := MeshInstance3D.new()
		abut.name = "BridgeApproachAbutment_%d" % end_idx
		abut.mesh = comp_abut_box
		abut.material_override = stone_mat
		abut.position = Vector3(qp.x, qp.y - 0.92, qp.z)
		abut.rotation.y = atan2(fdir.x, fdir.z)
		abut.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		completed.add_child(abut)

	# --- 2. Under-Construction Bridge: Stone Abutments + Timber Scaffolding ---
	var abut_box := BoxMesh.new()
	abut_box.size = Vector3(1.62, 1.8, 1.35)
	for end_idx in [s0 + 1, s1 - 1]:
		var ae := clampi(end_idx, s0, s1)
		var qp := all_samples[ae]
		var fdir := _sample_dir(all_samples, ae, s0, s1)
		var abut := MeshInstance3D.new()
		abut.mesh = abut_box
		abut.material_override = stone_mat
		abut.position = Vector3(qp.x, qp.y - 0.92, qp.z)
		abut.rotation.y = atan2(fdir.x, fdir.z)
		abut.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		under_con.add_child(abut)

	# Timber scaffolding beams & plank catwalk across river gap
	var tst := SurfaceTool.new()
	tst.begin(Mesh.PRIMITIVE_TRIANGLES)
	var plank_hw := 0.36
	for k in range(s0, s1):
		var q0 := all_samples[k]
		var q1 := all_samples[k + 1]
		var d := q1 - q0
		d.y = 0.0
		if d.length_squared() < 0.0001:
			continue
		d = d.normalized()
		var np := Vector3(-d.z, 0.0, d.x)
		var p_off := np * plank_hw
		var drop0 := Vector3(0.0, -0.18, 0.0)
		var uv0 := float(k) * 0.4
		var uv1 := float(k + 1) * 0.4
		tst.set_uv(Vector2(0.0, uv0)); tst.add_vertex(q0 - p_off + drop0)
		tst.set_uv(Vector2(1.0, uv1)); tst.add_vertex(q1 + p_off + drop0)
		tst.set_uv(Vector2(1.0, uv0)); tst.add_vertex(q0 + p_off + drop0)
		tst.set_uv(Vector2(0.0, uv0)); tst.add_vertex(q0 - p_off + drop0)
		tst.set_uv(Vector2(0.0, uv1)); tst.add_vertex(q1 - p_off + drop0)
		tst.set_uv(Vector2(1.0, uv1)); tst.add_vertex(q1 + p_off + drop0)
	tst.generate_normals()
	var catwalk := MeshInstance3D.new()
	catwalk.name = "TimberScaffoldingCatwalk"
	catwalk.mesh = tst.commit()
	catwalk.material_override = timber_mat
	catwalk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	under_con.add_child(catwalk)

	var post_mesh := BoxMesh.new()
	post_mesh.size = Vector3(0.11, 1.9, 0.11)
	var rail_mesh := BoxMesh.new()
	rail_mesh.size = Vector3(0.86, 0.09, 0.09)
	for k in range(s0 + 1, s1, maxi(2, span_len / 4)):
		var qp := all_samples[k]
		var fdir := _sample_dir(all_samples, k, s0, s1)
		var np := Vector3(-fdir.z, 0.0, fdir.x)
		var yaw := atan2(fdir.x, fdir.z)
		for side in [-1.0, 1.0]:
			var pole := MeshInstance3D.new()
			pole.mesh = post_mesh
			pole.material_override = timber_mat
			pole.position = qp + np * (plank_hw + 0.06) * float(side) + Vector3(0.0, -0.55, 0.0)
			pole.rotation.y = yaw
			under_con.add_child(pole)
		var cross_b := MeshInstance3D.new()
		cross_b.mesh = rail_mesh
		cross_b.material_override = timber_mat
		cross_b.position = qp + Vector3(0.0, -0.24, 0.0)
		cross_b.rotation.y = yaw
		under_con.add_child(cross_b)

	return grp


static func apply_bridge_progress(root: Node, unlocked_max_idx: int, era_cleared: bool) -> void:
	if not is_instance_valid(root):
		return
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var cur := stack.pop_back() as Node
		if cur is Node3D and cur.has_meta("unlock_stage_idx"):
			var req_idx := int(cur.get_meta("unlock_stage_idx"))
			var built := era_cleared or (unlocked_max_idx >= req_idx)
			var comp := cur.get_node_or_null("CompletedBridge") as Node3D
			var ucon := cur.get_node_or_null("UnderConstructionBridge") as Node3D
			if is_instance_valid(comp):
				comp.visible = true
			if is_instance_valid(ucon):
				ucon.visible = false
			if built:
				pass  # Preserve completed state read while always rendering full Tiber stone bridge deck
		for ch in cur.get_children():
			stack.append(ch)


static func _sample_dir(samples: Array[Vector3], idx: int, s0: int, s1: int) -> Vector3:
	var p_next := samples[mini(s1, idx + 1)]
	var p_prev := samples[maxi(s0, idx - 1)]
	var d := p_next - p_prev
	d.y = 0.0
	return d.normalized() if d.length_squared() > 0.0001 else Vector3.FORWARD
