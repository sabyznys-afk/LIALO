extends RefCounted
## Runtime static & pivoted mesh-batching helper for LIALO OpenGL 3.3 draw-call reduction.
## Merges multi-node GLB / procedural static meshes into minimal ArrayMesh surfaces grouped
## by Material, while preserving non-mesh nodes (Area3D, Light3D, Label3D, GPUParticles3D).

static var _MERGED_MESH_CACHE: Dictionary = {}


static func merge_static_meshes(root: Node3D, cast_shadows: bool = true, cache_key: String = "") -> MeshInstance3D:
	if not is_instance_valid(root):
		return null
	if cache_key != "" and _MERGED_MESH_CACHE.has(cache_key):
		var cached_mesh := _MERGED_MESH_CACHE[cache_key] as ArrayMesh
		if cached_mesh != null:
			_strip_static_meshes(root, [], true)
			return _attach_batched_mi(root, cached_mesh, cast_shadows)

	var entries: Array[Dictionary] = []
	_collect_mesh_entries(root, root, Transform3D.IDENTITY, PackedStringArray(), entries)
	if entries.size() <= 1:
		if entries.size() == 1 and not cast_shadows:
			(entries[0]["node"] as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		return null

	var built := _build_combined_mesh(entries)
	if built == null or built.get_surface_count() == 0:
		return null

	if cache_key != "":
		_MERGED_MESH_CACHE[cache_key] = built

	_strip_static_meshes(root, entries, false)
	return _attach_batched_mi(root, built, cast_shadows)


static func merge_pivoted_meshes(root: Node3D, pivot_names: Array[String], cast_shadows: bool = true) -> void:
	if not is_instance_valid(root):
		return
	var stop_set := PackedStringArray(pivot_names)
	# Merge meshes owned directly by root outside named pivots
	_merge_subtree_excluding(root, stop_set, cast_shadows)
	# Merge meshes inside each named pivot independently so pivot animations stay intact
	for pname in pivot_names:
		var piv := root.find_child(pname, true, false) as Node3D
		if is_instance_valid(piv):
			var child_stop := PackedStringArray()
			for other_name in pivot_names:
				if other_name != pname:
					child_stop.append(other_name)
			_merge_subtree_excluding(piv, child_stop, cast_shadows)


static func merge_named_subtrees(parent_container: Node3D, subtree_name: String, batch_host: Node3D, cast_shadows: bool = true, cache_key: String = "") -> MeshInstance3D:
	if not is_instance_valid(parent_container) or not is_instance_valid(batch_host):
		return null
	var sub_roots: Array[Node3D] = []
	for ch in parent_container.get_children():
		if not (ch is Node3D):
			continue
		var sub := (ch as Node).get_node_or_null(subtree_name) as Node3D
		if is_instance_valid(sub):
			sub_roots.append(sub)
	if sub_roots.is_empty():
		return null

	if cache_key != "" and _MERGED_MESH_CACHE.has(cache_key):
		var cached_mesh := _MERGED_MESH_CACHE[cache_key] as ArrayMesh
		if cached_mesh != null:
			for sr in sub_roots:
				_strip_static_meshes(sr, [], true)
			return _attach_batched_mi(batch_host, cached_mesh, cast_shadows)

	var entries: Array[Dictionary] = []
	for sr in sub_roots:
		var par3d := sr.get_parent() as Node3D
		var base_xf := par3d.transform * sr.transform if is_instance_valid(par3d) else sr.transform
		_collect_mesh_entries(sr, sr, base_xf, PackedStringArray(), entries)
	if entries.is_empty():
		return null

	var built := _build_combined_mesh(entries)
	if built == null or built.get_surface_count() == 0:
		return null

	if cache_key != "":
		_MERGED_MESH_CACHE[cache_key] = built

	for sr in sub_roots:
		_strip_static_meshes(sr, [], true)
	return _attach_batched_mi(batch_host, built, cast_shadows)


static func clear_cache() -> void:
	_MERGED_MESH_CACHE.clear()


static func _merge_subtree_excluding(sub_root: Node3D, stop_names: PackedStringArray, cast_shadows: bool) -> void:
	var entries: Array[Dictionary] = []
	_collect_mesh_entries(sub_root, sub_root, Transform3D.IDENTITY, stop_names, entries)
	if entries.size() <= 1:
		if entries.size() == 1 and not cast_shadows:
			(entries[0]["node"] as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		return
	var built := _build_combined_mesh(entries)
	if built == null or built.get_surface_count() == 0:
		return
	_strip_static_meshes(sub_root, entries, false)
	_attach_batched_mi(sub_root, built, cast_shadows)


static func _collect_mesh_entries(root: Node3D, cur: Node, accum_xform: Transform3D, stop_names: PackedStringArray, out_entries: Array[Dictionary]) -> void:
	for ch in cur.get_children():
		if not (ch is Node3D):
			continue
		var ch3d := ch as Node3D
		if stop_names.size() > 0 and str(ch3d.name) in stop_names:
			continue
		if ch3d.get_meta("no_batch", false):
			continue
		var ch_xform := accum_xform * ch3d.transform
		if ch3d is MeshInstance3D:
			var mi := ch3d as MeshInstance3D
			if mi.visible and mi.mesh != null:
				out_entries.append({"node": mi, "xform": ch_xform})
		_collect_mesh_entries(root, ch3d, ch_xform, stop_names, out_entries)


static func _resolve_surface_material(mi: MeshInstance3D, surf_idx: int) -> Material:
	if mi.material_override != null:
		return mi.material_override
	var ov := mi.get_surface_override_material(surf_idx)
	if ov != null:
		return ov
	return mi.mesh.surface_get_material(surf_idx)


static func _material_group_key(mat: Material) -> String:
	if mat == null:
		return "null"
	if mat is StandardMaterial3D:
		var sm := mat as StandardMaterial3D
		var np_sh := ""
		if sm.next_pass is ShaderMaterial and (sm.next_pass as ShaderMaterial).shader != null:
			np_sh = (sm.next_pass as ShaderMaterial).shader.resource_path
		elif sm.next_pass != null:
			np_sh = str(sm.next_pass.get_instance_id())
		return "STD|%s|%.2f|%.2f|%d|%d|%d|%d|%d|%s|%.2f|%d|%s|%s|%s|%s|%s|%d" % [
			sm.albedo_color.to_html(true),
			snappedf(sm.roughness, 0.02),
			snappedf(sm.metallic, 0.02),
			sm.shading_mode,
			sm.transparency,
			sm.blend_mode,
			sm.cull_mode,
			1 if sm.emission_enabled else 0,
			sm.emission.to_html(false) if sm.emission_enabled else "",
			snappedf(sm.emission_energy_multiplier, 0.05) if sm.emission_enabled else 0.0,
			1 if sm.uv1_triplanar else 0,
			str(sm.uv1_scale),
			sm.albedo_texture.resource_path if sm.albedo_texture != null else "",
			sm.normal_texture.resource_path if sm.normal_texture != null else "",
			sm.ao_texture.resource_path if sm.ao_texture != null else "",
			np_sh,
			sm.depth_draw_mode,
		]
	return str(mat.get_instance_id())


static func _build_combined_mesh(entries: Array[Dictionary]) -> ArrayMesh:
	var buckets: Array[Dictionary] = []
	var mat_to_bucket: Dictionary = {}

	for ent in entries:
		var mi := ent["node"] as MeshInstance3D
		var xform: Transform3D = ent["xform"]
		var m := mi.mesh
		if m == null:
			continue
		for s_i in range(m.get_surface_count()):
			if m is ArrayMesh and (m as ArrayMesh).surface_get_primitive_type(s_i) != Mesh.PRIMITIVE_TRIANGLES:
				continue
			var mat := _resolve_surface_material(mi, s_i)
			var m_key := _material_group_key(mat)
			var b_idx := int(mat_to_bucket.get(m_key, -1))
			if b_idx < 0:
				b_idx = buckets.size()
				mat_to_bucket[m_key] = b_idx
				buckets.append({"mat": mat, "items": []})
			(buckets[b_idx]["items"] as Array).append({"mesh": m, "surf": s_i, "xform": xform})

	if buckets.is_empty():
		return null

	var combined := ArrayMesh.new()
	for b in buckets:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var items: Array = b["items"]
		var appended_any := false
		for it in items:
			var sm: Mesh = it["mesh"]
			var s_idx: int = int(it["surf"])
			var xf: Transform3D = it["xform"]
			st.append_from(sm, s_idx, xf)
			appended_any = true
		if not appended_any:
			continue
		var before_cnt := combined.get_surface_count()
		st.commit(combined)
		if combined.get_surface_count() > before_cnt and b["mat"] != null:
			combined.surface_set_material(before_cnt, b["mat"] as Material)
	return combined


static func _strip_static_meshes(root: Node3D, entries: Array[Dictionary], all_meshes: bool) -> void:
	var targets: Array[MeshInstance3D] = []
	if all_meshes:
		var collected: Array[Dictionary] = []
		_collect_mesh_entries(root, root, Transform3D.IDENTITY, PackedStringArray(), collected)
		for ent in collected:
			targets.append(ent["node"] as MeshInstance3D)
	else:
		for ent in entries:
			targets.append(ent["node"] as MeshInstance3D)

	for mi in targets:
		if not is_instance_valid(mi):
			continue
		# Preserve any non-mesh children (e.g. Area3D, Light3D, Label3D) attached under a MeshInstance3D
		var children := mi.get_children()
		for ch in children:
			if ch is Node3D:
				var c3 := ch as Node3D
				var preserved_xf := mi.transform * c3.transform
				mi.remove_child(c3)
				c3.owner = null
				var par := mi.get_parent()
				if par != null:
					par.add_child(c3)
					c3.transform = preserved_xf
		var p := mi.get_parent()
		if p != null:
			p.remove_child(mi)
		mi.free()


static func _attach_batched_mi(root: Node3D, combined: ArrayMesh, cast_shadows: bool) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "BatchedStaticMesh"
	mi.mesh = combined
	if combined != null and combined.get_surface_count() == 1:
		var m0 := combined.surface_get_material(0)
		if m0 != null:
			mi.material_override = m0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	return mi
