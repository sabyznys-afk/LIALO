class_name CampaignAssetRegistry
extends RefCounted
## Data-driven loader for LIALO era-specific 3D environmental asset packs:
##   res://assets/campaigns/{era_id}/environment/manifest.json
## Preserves strict era separation (trees, buildings, rocks, vegetation, ground)
## and automatically binds `campaign_foliage_wind.gdshader` to foliage surfaces
## while keeping trunks, stones, and architecture grounded & static.

const WIND_SHADER_PATH := "res://shaders/campaign_foliage_wind.gdshader"
const LEAF_CLUSTER_TEX_PATH := "res://assets/textures/foliage/foliage_leaf_clusters_albedo.png"

static var _manifest_cache: Dictionary = {}
static var _scene_cache: Dictionary = {}
static var _scene_cache_order: Array[String] = []
const MAX_SCENE_CACHE_ENTRIES := 64
static var _split_parts_cache: Dictionary = {}
static var _aabb_cache: Dictionary = {}
static var _wind_shader: Shader = null
static var _leaf_cluster_tex: Texture2D = null


static func clear_runtime_caches() -> void:
	_split_parts_cache.clear()
	_aabb_cache.clear()
	_scene_cache.clear()
	_scene_cache_order.clear()
	_manifest_cache.clear()


static func _cache_packed_scene(res_path: String, packed: PackedScene) -> void:
	if packed == null:
		return
	if not _scene_cache.has(res_path):
		_scene_cache_order.append(res_path)
		while _scene_cache_order.size() > MAX_SCENE_CACHE_ENTRIES:
			var oldest: String = _scene_cache_order.pop_front()
			_scene_cache.erase(oldest)
	_scene_cache[res_path] = packed


static func get_glb_local_aabb(res_path: String) -> AABB:
	if res_path == "":
		return AABB()
	if _aabb_cache.has(res_path):
		return _aabb_cache[res_path] as AABB
	var inst := load_glb_root(res_path)
	if inst == null:
		return AABB()
	var has_any := false
	var combined := AABB()
	var stack: Array[Dictionary] = [{"node": inst, "xf": Transform3D.IDENTITY}]
	while not stack.is_empty():
		var item: Dictionary = stack.pop_back()
		var n: Node = item["node"]
		var xf: Transform3D = item["xf"]
		if n is Node3D and n != inst:
			xf = xf * (n as Node3D).transform
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			if mi.mesh != null:
				var ma := mi.mesh.get_aabb()
				for ix in [0, 1]:
					for iy in [0, 1]:
						for iz in [0, 1]:
							var corner := xf * (ma.position + Vector3(ma.size.x * float(ix), ma.size.y * float(iy), ma.size.z * float(iz)))
							if not has_any:
								combined = AABB(corner, Vector3.ZERO)
								has_any = true
							else:
								combined = combined.expand(corner)
		for ch in n.get_children():
			stack.append({"node": ch, "xf": xf})
	inst.free()
	if has_any:
		_aabb_cache[res_path] = combined
	return combined


static func get_leaf_cluster_tex() -> Texture2D:
	if _leaf_cluster_tex == null and ResourceLoader.exists(LEAF_CLUSTER_TEX_PATH):
		_leaf_cluster_tex = load(LEAF_CLUSTER_TEX_PATH) as Texture2D
	return _leaf_cluster_tex


static func get_era_wind_profile(era_id: String) -> Dictionary:
	match era_id:
		"pravek_ua":
			return {"strength": 0.042, "speed": 0.62, "gust_scale": 0.18}
		"antika":
			return {"strength": 0.048, "speed": 0.72, "gust_scale": 0.16}
		"rim":
			return {"strength": 0.038, "speed": 0.58, "gust_scale": 0.20}
		"objavy":
			return {"strength": 0.068, "speed": 0.82, "gust_scale": 0.16}
		"prohibicia":
			return {"strength": 0.034, "speed": 0.56, "gust_scale": 0.22}
		_:
			return {"strength": 0.042, "speed": 0.62, "gust_scale": 0.18}


static func get_manifest(era_id: String) -> Dictionary:
	var key := era_id if era_id != "" else "stredovek"
	if _manifest_cache.has(key):
		return _manifest_cache[key] as Dictionary
	var mpath := "res://assets/campaigns/%s/environment/manifest.json" % key
	if not FileAccess.file_exists(mpath):
		return {}
	var txt := FileAccess.get_file_as_string(mpath)
	var parsed: Variant = JSON.parse_string(txt)
	if parsed is Dictionary:
		_manifest_cache[key] = parsed
		return parsed as Dictionary
	return {}


static func get_category_paths(era_id: String, category: String) -> Array[String]:
	var m := get_manifest(era_id)
	var out: Array[String] = []
	var raw = m.get(category, [])
	if raw is Array:
		for p in raw:
			var s := str(p)
			if s != "":
				out.append(s)
	return out


static func get_ground_texture(era_id: String, slot: String) -> Texture2D:
	var m := get_manifest(era_id)
	var ground: Dictionary = m.get("ground", {}) if m.get("ground", {}) is Dictionary else {}
	var p := str(ground.get(slot, ""))
	if p != "" and ResourceLoader.exists(p):
		return load(p) as Texture2D
	return null


static func load_glb_root(res_path: String) -> Node3D:
	if res_path == "":
		return null
	if _scene_cache.has(res_path):
		var cached := _scene_cache[res_path] as PackedScene
		if cached != null:
			var inst := cached.instantiate()
			return inst as Node3D if inst is Node3D else null
	# Hit WorldResourceManager threaded preload cache first to avoid synchronous disk I/O
	var wrm_cls := load("res://scripts/world/world_resource_manager.gd")
	if wrm_cls != null and wrm_cls.has_method("shared"):
		var wrm_inst = wrm_cls.call("shared")
		if wrm_inst != null and wrm_inst.has_method("get_cached"):
			var pre_res: Resource = wrm_inst.call("get_cached", res_path, false)
			if pre_res is PackedScene:
				_cache_packed_scene(res_path, pre_res as PackedScene)
				var pre_node := (pre_res as PackedScene).instantiate()
				return pre_node as Node3D if pre_node is Node3D else null
	if ResourceLoader.exists(res_path):
		var packed := load(res_path) as PackedScene
		if packed != null:
			_cache_packed_scene(res_path, packed)
			var inst := packed.instantiate()
			return inst as Node3D if inst is Node3D else null
	if FileAccess.file_exists(res_path):
		var gltf := GLTFDocument.new()
		var state := GLTFState.new()
		if gltf.append_from_file(ProjectSettings.globalize_path(res_path), state) == OK:
			var gen := gltf.generate_scene(state)
			if gen is Node3D:
				return gen as Node3D
	return null


static func get_wind_shader() -> Shader:
	if _wind_shader == null and ResourceLoader.exists(WIND_SHADER_PATH):
		_wind_shader = load(WIND_SHADER_PATH) as Shader
	return _wind_shader


static func _is_foliage_surface(node_name: String, mat_name: String) -> bool:
	var comb := (node_name + " " + mat_name).to_lower()
	for kw in ["foliage", "frond", "leaf", "leaves", "blade", "grass", "reed", "papyrus", "fern", "shrub", "vine", "moss", "canopy", "plume", "stem", "crown", "drape"]:
		if kw in comb:
			return true
	return false


static func _extract_surface_color(src_mat: Material, fallback: Color) -> Color:
	if src_mat is StandardMaterial3D:
		return (src_mat as StandardMaterial3D).albedo_color
	if src_mat is BaseMaterial3D:
		return (src_mat as BaseMaterial3D).albedo_color
	return fallback


static func make_wind_material(era_id: String, base_color: Color, anchor_y: float, height_span: float, extra_strength: float = 1.0, albedo_tex: Texture2D = null) -> ShaderMaterial:
	var sh := get_wind_shader()
	if sh == null:
		return null
	var wp := get_era_wind_profile(era_id)
	var sm := ShaderMaterial.new()
	sm.shader = sh
	sm.set_shader_parameter("albedo_tint", base_color)
	sm.set_shader_parameter("wind_strength", float(wp["strength"]) * extra_strength)
	sm.set_shader_parameter("wind_speed", float(wp["speed"]))
	sm.set_shader_parameter("gust_scale", float(wp["gust_scale"]))
	sm.set_shader_parameter("anchor_y", anchor_y)
	sm.set_shader_parameter("height_span", maxf(0.30, height_span))
	sm.set_shader_parameter("reduced_motion", 0.0)
	if albedo_tex != null:
		sm.set_shader_parameter("use_tex", 1.0)
		sm.set_shader_parameter("albedo_tex", albedo_tex)
	return sm


static func apply_wind_to_instance(root_node: Node3D, era_id: String, extra_strength: float = 1.0, is_low_veg: bool = false, out_wind_mats: Array[ShaderMaterial] = []) -> void:
	if not is_instance_valid(root_node):
		return
	var wp := get_era_wind_profile(era_id)
	var sh := get_wind_shader()
	if sh == null:
		return
	var stack: Array[Node] = [root_node]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			if mi.mesh != null:
				var aabb := mi.mesh.get_aabb()
				var anchor := 0.02 if is_low_veg else maxf(0.0, aabb.position.y * 0.65)
				var span := maxf(0.32, aabb.size.y * (1.0 if is_low_veg else 1.2))
				for si in range(mi.mesh.get_surface_count()):
					var src_m := mi.get_surface_override_material(si)
					if src_m == null:
						src_m = mi.mesh.surface_get_material(si)
					var m_name := src_m.resource_name if src_m != null else ""
					if is_low_veg or _is_foliage_surface(mi.name, m_name):
						var col := _extract_surface_color(src_m, Color(0.32, 0.48, 0.22))
						var tex: Texture2D = (src_m as StandardMaterial3D).albedo_texture if (src_m is StandardMaterial3D) else null
						var sm := make_wind_material(era_id, col, anchor, span, extra_strength, tex)
						if sm != null:
							mi.set_surface_override_material(si, sm)
							out_wind_mats.append(sm)
		for ch in n.get_children():
			stack.append(ch)


static func build_split_multimesh_parts(res_path: String, era_id: String, extra_strength: float = 1.0, is_low_veg: bool = false) -> Dictionary:
	## Returns {"static_mesh": ArrayMesh|null, "wind_mesh": ArrayMesh|null, "wind_mat": ShaderMaterial|null}
	## Splits a GLB into grounded static parts (trunk/rock/wood) and wind-animated foliage parts
	## so MultiMeshInstance3D can draw hundreds of independent animated instances in 2 draw calls!
	var cache_key := "%s|%s|%.2f|%s" % [res_path, era_id, extra_strength, "1" if is_low_veg else "0"]
	if _split_parts_cache.has(cache_key):
		return _split_parts_cache[cache_key] as Dictionary
	var inst := load_glb_root(res_path)
	if inst == null:
		return {}
	var static_st := SurfaceTool.new()
	static_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wind_st := SurfaceTool.new()
	wind_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var has_static := false
	var has_wind := false
	var w_min_y := 999.0
	var w_max_y := -999.0

	# Pre-pass: compute true combined unscaled AABB so non-zero GLB model-space
	# bottom offsets (e.g. rocks/shrubs/willows at y=+0.63..+1.20) normalize cleanly to y=0.
	var has_bounds := false
	var raw_aabb := AABB()
	var scan_stack: Array[Dictionary] = [{"node": inst, "xf": Transform3D.IDENTITY}]
	while not scan_stack.is_empty():
		var sit: Dictionary = scan_stack.pop_back()
		var sn: Node = sit["node"]
		var sxf: Transform3D = sit["xf"]
		if sn is Node3D and sn != inst:
			sxf = sxf * (sn as Node3D).transform
		if sn is MeshInstance3D:
			var smi := sn as MeshInstance3D
			if smi.mesh != null:
				var ma := smi.mesh.get_aabb()
				for ix in [0, 1]:
					for iy in [0, 1]:
						for iz in [0, 1]:
							var corner := sxf * (ma.position + Vector3(ma.size.x * float(ix), ma.size.y * float(iy), ma.size.z * float(iz)))
							if not has_bounds:
								raw_aabb = AABB(corner, Vector3.ZERO)
								has_bounds = true
							else:
								raw_aabb = raw_aabb.expand(corner)
		for ch in sn.get_children():
			scan_stack.append({"node": ch, "xf": sxf})
	var y_shift := raw_aabb.position.y if (has_bounds and raw_aabb.position.y > 0.02) else 0.0
	var norm_aabb := AABB(Vector3(raw_aabb.position.x, raw_aabb.position.y - y_shift, raw_aabb.position.z), raw_aabb.size) if has_bounds else AABB()
	if has_bounds and not _aabb_cache.has(res_path):
		_aabb_cache[res_path] = raw_aabb

	var stack: Array[Dictionary] = [{"node": inst, "xf": Transform3D.IDENTITY}]
	while not stack.is_empty():
		var item: Dictionary = stack.pop_back()
		var n: Node = item["node"]
		var xf: Transform3D = item["xf"]
		if n is Node3D and n != inst:
			xf = xf * (n as Node3D).transform
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			if mi.mesh != null:
				for si in range(mi.mesh.get_surface_count()):
					var src_m := mi.get_surface_override_material(si)
					if src_m == null:
						src_m = mi.mesh.surface_get_material(si)
					var m_name := src_m.resource_name if src_m != null else ""
					var is_w := is_low_veg or _is_foliage_surface(mi.name, m_name)
					var arrays := mi.mesh.surface_get_arrays(si)
					if arrays.is_empty():
						continue
					var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
					var norms: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL] if arrays[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
					var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV] if arrays[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
					var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
					var col := _extract_surface_color(src_m, Color(0.32, 0.48, 0.22) if is_w else Color(0.42, 0.34, 0.24))
					var target_st := wind_st if is_w else static_st
					var n_basis := xf.basis.inverse().transposed()
					var count := indices.size() if not indices.is_empty() else verts.size()
					for k in range(count):
						var idx := indices[k] if not indices.is_empty() else k
						var wp := xf * verts[idx]
						wp.y -= y_shift
						if is_w:
							w_min_y = minf(w_min_y, wp.y)
							w_max_y = maxf(w_max_y, wp.y)
						target_st.set_color(col)
						target_st.set_normal((n_basis * norms[idx]).normalized() if idx < norms.size() else Vector3.UP)
						target_st.set_uv(uvs[idx] if idx < uvs.size() else Vector2.ZERO)
						target_st.add_vertex(wp)
					if is_w:
						has_wind = true
					else:
						has_static = true
		for ch in n.get_children():
			stack.append({"node": ch, "xf": xf})
	inst.free()

	var static_mesh: ArrayMesh = null
	if has_static:
		static_st.generate_normals()
		static_mesh = static_st.commit()
		var smat := StandardMaterial3D.new()
		smat.vertex_color_use_as_albedo = true
		# BaseMaterial3D.albedo_color is already stored in linear space when imported from glTF;
		# leaving vertex_color_is_srgb=false prevents double-brightening rocks, bone & trunks to white!
		smat.vertex_color_is_srgb = false
		smat.albedo_color = Color(0.84, 0.82, 0.79)
		smat.roughness = 0.92
		smat.metallic = 0.0
		static_mesh.surface_set_material(0, smat)

	var wind_mesh: ArrayMesh = null
	var wind_mat: ShaderMaterial = null
	if has_wind:
		wind_st.generate_normals()
		wind_mesh = wind_st.commit()
		var anchor := maxf(0.08, w_min_y + (w_max_y - w_min_y) * 0.22) if is_low_veg else maxf(0.0, w_min_y * 0.85)
		var span := maxf(0.35, (w_max_y - w_min_y) * (0.95 if is_low_veg else 1.15))
		var eff_strength := extra_strength * (0.38 if is_low_veg else 1.0)
		var sh := get_wind_shader()
		if sh != null:
			var wp_cfg := get_era_wind_profile(era_id)
			wind_mat = ShaderMaterial.new()
			wind_mat.shader = sh
			wind_mat.set_shader_parameter("albedo_tint", Color.WHITE)
			wind_mat.set_shader_parameter("use_vertex_color", 1.0)
			wind_mat.set_shader_parameter("wind_strength", float(wp_cfg["strength"]) * eff_strength)
			wind_mat.set_shader_parameter("wind_speed", float(wp_cfg["speed"]))
			wind_mat.set_shader_parameter("gust_scale", float(wp_cfg["gust_scale"]))
			wind_mat.set_shader_parameter("anchor_y", anchor)
			wind_mat.set_shader_parameter("height_span", span)
			wind_mat.set_shader_parameter("reduced_motion", 0.0)
			var is_palm_like := ("palm" in res_path.to_lower())
			var ltex := get_leaf_cluster_tex()
			if not is_low_veg and ltex != null and not is_palm_like:
				wind_mat.set_shader_parameter("albedo_tex", ltex)
				wind_mat.set_shader_parameter("use_leaf_triplanar", 1.0)
				wind_mat.set_shader_parameter("leaf_tex_scale", 0.72)
				wind_mat.set_shader_parameter("leaf_detail_strength", 0.72)
			# Vertex colors carry per-surface species hues cleanly inside shader via ALBEDO
			wind_mesh.surface_set_material(0, wind_mat)

	var result := {
		"static_mesh": static_mesh,
		"wind_mesh": wind_mesh,
		"wind_mat": wind_mat,
		"local_aabb": norm_aabb,
		"y_shift_applied": y_shift,
	}
	_split_parts_cache[cache_key] = result
	return result
