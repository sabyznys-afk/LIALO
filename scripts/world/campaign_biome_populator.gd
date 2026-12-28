class_name CampaignBiomePopulator
extends RefCounted
## Populates any campaign era's 3D world directly from its dedicated asset pack
## (`res://assets/campaigns/{era_id}/environment/manifest.json`).
## Ensures every era displays:
##   - ALL 5 distinct tree species (with live per-instance wind ShaderMaterial!)
##   - ALL 5 distinct rock/stone types (grounded static MultiMeshes)
##   - ALL 6 distinct grass/shrub/reed/fern/flower/log props (wind-animated!)
##   - ALL distinct building designs (placed uniquely, zero repeated copies!)
## NEVER merges wind-animated foliage into StaticBatch so animations always run!

const Registry := preload("res://scripts/world/campaign_asset_registry.gd")


static func _sample_footprint_min_h(sample_h: Callable, x: float, z: float, half_ext: Vector2) -> float:
	var h_min := float(sample_h.call(x, z))
	if half_ext.x > 0.15 or half_ext.y > 0.15:
		for sx in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				h_min = minf(h_min, float(sample_h.call(x + float(sx) * half_ext.x, z + float(sz) * half_ext.y)))
	return h_min


static func _make_mmi(node_name: String, mesh: Mesh, xforms: Array[Transform3D], cast_shadows: bool = false, ground_cat: String = "") -> MultiMeshInstance3D:
	if mesh == null or xforms.is_empty():
		return null
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i in range(xforms.size()):
		mm.set_instance_transform(i, xforms[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if ground_cat != "":
		mmi.set_meta("grounding_xforms", xforms)
		mmi.set_meta("grounding_category", ground_cat)
	return mmi


static func populate_era_ecosystem(
	era_id: String,
	animated_parent: Node3D,
	static_parent: Node3D,
	landmark_pts: Array[Vector3],
	sample_h: Callable,
	water_center_x: Callable,
	bounds: Rect2,
	opts: Dictionary = {}
) -> Dictionary:
	## Places all 5 trees, 5 rocks, 6 vegetation props, and (optionally) 10 unique buildings.
	## Returns metrics dict + Array[ShaderMaterial] under "wind_mats".
	var rng := RandomNumberGenerator.new()
	rng.seed = int(opts.get("seed", era_id.hash()))

	var tree_paths := Registry.get_category_paths(era_id, "trees")
	var rock_paths := Registry.get_category_paths(era_id, "rocks")
	var veg_paths := Registry.get_category_paths(era_id, "vegetation")
	var bldg_paths := Registry.get_category_paths(era_id, "buildings")

	var wind_mats: Array[ShaderMaterial] = []
	var river_pad := float(opts.get("river_clearance", 2.2))
	var lm_pad := float(opts.get("landmark_clearance", 2.1))
	var foliage_mult := clampf(float(opts.get("foliage_density_mult", 1.0)), 0.25, 1.5)
	var draw_dist_mult := clampf(float(opts.get("draw_dist_mult", 1.0)), 0.5, 1.5)
	var shadow_quality := clampi(int(opts.get("shadow_quality", 2)), 0, 3)
	var trees_per_species := maxi(4, int(round(float(opts.get("trees_per_species", 22)) * foliage_mult)))
	var rocks_per_type := maxi(2, int(round(float(opts.get("rocks_per_type", 10)) * foliage_mult)))
	var veg_per_type := maxi(4, int(round(float(opts.get("veg_per_type", 24)) * foliage_mult)))
	var spawn_buildings := bool(opts.get("spawn_buildings", false))
	var tree_scale_range: Vector2 = opts.get("tree_scale", Vector2(0.55, 0.88))
	var rock_scale_range: Vector2 = opts.get("rock_scale", Vector2(0.45, 0.92))
	var veg_scale_range: Vector2 = opts.get("veg_scale", Vector2(0.55, 0.95))
	var bldg_scale_range: Vector2 = opts.get("bldg_scale", Vector2(0.58, 0.78))
	var border_ring := bool(opts.get("woodland_border", false))
	var desert_riparian := bool(opts.get("desert_riparian_only", false))
	var road_polys: Array = opts.get("road_polylines", [])
	var bldg_clearances: Array[Dictionary] = []
	for ec_v in opts.get("extra_building_clearances", []):
		if ec_v is Dictionary:
			bldg_clearances.append(ec_v as Dictionary)

	var is_clear_of_roads := func(x: float, z: float, min_rd: float) -> bool:
		if road_polys.is_empty():
			return true
		var p2 := Vector2(x, z)
		for seg_v in road_polys:
			for rp_v in (seg_v as Array):
				var rp: Vector3 = rp_v
				if p2.distance_to(Vector2(rp.x, rp.z)) < min_rd:
					return false
		return true

	var is_clear_of_buildings := func(x: float, z: float, pad_extra: float) -> bool:
		var p2 := Vector2(x, z)
		for bc in bldg_clearances:
			var bp: Vector2 = bc["pos"]
			var br: float = float(bc["radius"])
			if p2.distance_to(bp) < (br + pad_extra):
				return false
		return true

	var is_clear := func(x: float, z: float, extra_lm: float = 0.0, bldg_pad: float = 0.70) -> bool:
		for p in landmark_pts:
			if Vector2(x, z).distance_to(Vector2(p.x, p.z)) < (lm_pad + extra_lm):
				return false
		if opts.has("bridge_clear_pt"):
			var bpt: Vector3 = opts["bridge_clear_pt"]
			var br: float = float(opts.get("bridge_clear_radius", 3.6))
			if Vector2(x, z).distance_to(Vector2(bpt.x, bpt.z)) < maxf(0.5, br + extra_lm):
				return false
		if bldg_pad >= 0.0 and not is_clear_of_buildings.call(x, z, bldg_pad):
			return false
		if water_center_x.is_valid():
			var wx := float(water_center_x.call(z))
			if absf(x - wx) < river_pad:
				return false
		return true

	# --- 0. UNIQUE BUILDINGS FIRST (BUG-03 fix: record footprints before placing trees/rocks/veg!) ---
	var bldg_total := 0
	if spawn_buildings:
		var placed_pts: Array[Vector2] = []
		for ec_init in bldg_clearances:
			placed_pts.append(ec_init["pos"] as Vector2)
		for bi in range(bldg_paths.size()):
			var bpath := bldg_paths[bi]
			var binst := Registry.load_glb_root(bpath)
			if binst == null:
				continue
			var bname := bpath.get_file().get_basename()
			var placed := false
			for _bt in range(96):
				var bx := rng.randf_range(bounds.position.x * 0.78, bounds.end.x * 0.78)
				var bz := rng.randf_range(bounds.position.y * 0.78, bounds.end.y * 0.78)
				if not is_clear.call(bx, bz, 0.55, 0.0):
					continue
				if not is_clear_of_roads.call(bx, bz, 2.35):
					continue
				var too_close := false
				for pp in placed_pts:
					if pp.distance_to(Vector2(bx, bz)) < 4.2:
						too_close = true
						break
				if too_close:
					continue
				var by := float(sample_h.call(bx, bz))
				if by < 0.02 or by > 1.85:
					continue
				var sc := rng.randf_range(bldg_scale_range.x, bldg_scale_range.y)
				var b_aabb := Registry.get_glb_local_aabb(bpath)
				var half_ext := Vector2(b_aabb.size.x, b_aabb.size.z) * 0.5 * sc
				var min_corner_y := _sample_footprint_min_h(sample_h, bx, bz, half_ext)
				binst.name = "UniqueBldg_%s" % bname
				binst.position = Vector3(bx, min_corner_y - b_aabb.position.y * sc - 0.08, bz)
				binst.rotation.y = rng.randf() * TAU
				binst.scale = Vector3.ONE * sc
				binst.set_meta("grounding_source_glb", bpath)
				binst.set_meta("grounding_local_aabb", b_aabb)
				# Warm aged-ivory bone material tint so prv_bone_totem_shelter never reads as stark white glitch
				if "bone_totem_shelter" in bname:
					binst.set_meta("no_batch", true)
					_tint_bone_materials_aged_ivory(binst)
				static_parent.add_child(binst)
				var fp_rad := maxf(0.95, maxf(half_ext.x, half_ext.y))
				placed_pts.append(Vector2(bx, bz))
				bldg_clearances.append({"pos": Vector2(bx, bz), "radius": fp_rad, "name": bname})
				bldg_total += 1
				placed = true
				break
			if not placed:
				binst.free()

	# --- 1. ALL 5 DISTINCT TREE SPECIES (Split Static Trunk + Live Wind Foliage) ---
	var tree_total := 0
	for ti in range(tree_paths.size()):
		var tpath := tree_paths[ti]
		var is_willow_or_reed := ("willow" in tpath or "mangrove" in tpath or "palm" in tpath)
		var parts := Registry.build_split_multimesh_parts(tpath, era_id, 1.15 if ("palm" in tpath) else 1.0, false)
		if parts.is_empty():
			continue
		if parts.get("wind_mat") != null:
			wind_mats.append(parts["wind_mat"] as ShaderMaterial)
		var t_aabb: AABB = parts.get("local_aabb", AABB())
		var xfs: Array[Transform3D] = []
		var tries := 0
		while xfs.size() < trees_per_species and tries < trees_per_species * 12:
			tries += 1
			var x := rng.randf_range(bounds.position.x, bounds.end.x)
			var z := rng.randf_range(bounds.position.y, bounds.end.y)
			# Prehistoric Ukraine: natural woodland border framing open steppe center!
			if border_ring and not is_willow_or_reed:
				var nx := (x - bounds.get_center().x) / maxf(1.0, bounds.size.x * 0.5)
				var nz := (z - bounds.get_center().y) / maxf(1.0, bounds.size.y * 0.5)
				var rad := sqrt(nx * nx + nz * nz)
				if rad < 0.42 and rng.randf() < 0.85:
					continue
			if is_willow_or_reed and water_center_x.is_valid():
				# Favor riverbanks & oases for willows/palms/mangroves
				var wx := float(water_center_x.call(z))
				var bank_side := -1.0 if rng.randf() < 0.5 else 1.0
				x = wx + bank_side * rng.randf_range(river_pad + 0.15, river_pad + 5.8)
				if x < bounds.position.x or x > bounds.end.x:
					continue
			elif desert_riparian and water_center_x.is_valid():
				# Ancient Egypt: sycamore clusters near fertile Nile banks; acacia/tamarisk stay sparse near valley fringe
				var is_riparian_tree := ("sycamore" in tpath)
				var wx_d := float(water_center_x.call(z))
				var side_d := -1.0 if rng.randf() < 0.5 else 1.0
				var band_max := 9.5 if is_riparian_tree else 19.5
				x = wx_d + side_d * rng.randf_range(river_pad + 0.5, river_pad + band_max)
				if x < bounds.position.x or x > bounds.end.x:
					continue
			if not is_clear.call(x, z, 0.0, 1.95):
				continue
			var y_c := float(sample_h.call(x, z))
			if y_c < -0.05 or y_c > 3.2:
				continue
			var sc := rng.randf_range(tree_scale_range.x, tree_scale_range.y)
			var y_ground := _sample_footprint_min_h(sample_h, x, z, Vector2(0.18, 0.18) * sc)
			var yaw := rng.randf() * TAU
			var tilt := rng.randf_range(-0.04, 0.04)
			var b := Basis().rotated(Vector3.UP, yaw).rotated(Vector3.RIGHT, tilt).scaled(Vector3.ONE * sc)
			xfs.append(Transform3D(b, Vector3(x, y_ground - 0.06, z)))
		var base_n := tpath.get_file().get_basename()
		var m_st := _make_mmi("TreeStatic_%s" % base_n, parts.get("static_mesh") as Mesh, xfs, shadow_quality >= 1, "tree_trunk")
		if m_st != null:
			m_st.visibility_range_end = 135.0 * draw_dist_mult
			m_st.visibility_range_end_margin = 16.0
			animated_parent.add_child(m_st)
		var m_wi := _make_mmi("TreeWind_%s" % base_n, parts.get("wind_mesh") as Mesh, xfs, shadow_quality >= 2, "tree_canopy")
		if m_wi != null:
			m_wi.visibility_range_end = 135.0 * draw_dist_mult
			m_wi.visibility_range_end_margin = 16.0
			m_wi.set_meta("grounding_exempt", "tree_canopy_attached_to_trunk")
			animated_parent.add_child(m_wi)
		tree_total += xfs.size()

	# --- 2. ALL 5 DISTINCT ROCK/STONE TYPES ---
	var rock_total := 0
	for ri in range(rock_paths.size()):
		var rpath := rock_paths[ri]
		var rparts := Registry.build_split_multimesh_parts(rpath, era_id, 0.0, false)
		var rmesh := rparts.get("static_mesh") as Mesh
		if rmesh == null:
			continue
		var r_aabb: AABB = rparts.get("local_aabb", AABB())
		var rxfs: Array[Transform3D] = []
		var tries_r := 0
		while rxfs.size() < rocks_per_type and tries_r < rocks_per_type * 10:
			tries_r += 1
			var x := rng.randf_range(bounds.position.x, bounds.end.x)
			var z := rng.randf_range(bounds.position.y, bounds.end.y)
			if not is_clear.call(x, z, -0.4, 0.85):
				continue
			var y_c := float(sample_h.call(x, z))
			if y_c < -0.10:
				continue
			var sc := rng.randf_range(rock_scale_range.x, rock_scale_range.y)
			var sx := sc * rng.randf_range(0.85, 1.2)
			var sy := sc * rng.randf_range(0.75, 1.15)
			var sz := sc * rng.randf_range(0.85, 1.2)
			var half_ext := Vector2(r_aabb.size.x * sx * 0.45, r_aabb.size.z * sz * 0.45)
			var y_ground := _sample_footprint_min_h(sample_h, x, z, half_ext)
			var b := Basis().rotated(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sx, sy, sz))
			rxfs.append(Transform3D(b, Vector3(x, y_ground - 0.08, z)))
		var m_r := _make_mmi("Rock_%s" % rpath.get_file().get_basename(), rmesh, rxfs, false, "rock")
		if m_r != null:
			m_r.visibility_range_end = 105.0 * draw_dist_mult
			m_r.visibility_range_end_margin = 12.0
			static_parent.add_child(m_r)
		rock_total += rxfs.size()

	# --- 3. ALL 6 DISTINCT VEGETATION PROPS (Wind-animated, dense organic 3D grass clusters!) ---
	var veg_total := 0
	var grass_boost := maxi(16, int(round(float(opts.get("grass_density_count", 220 if not desert_riparian else 110)) * foliage_mult)))
	for vi in range(veg_paths.size()):
		var vpath := veg_paths[vi]
		var is_log := ("fallen_branch" in vpath)
		var is_reed := ("reed" in vpath)
		var is_grass := ("grass_tuft" in vpath)
		var target_cnt := grass_boost if is_grass else veg_per_type
		var vparts := Registry.build_split_multimesh_parts(vpath, era_id, 1.35 if is_reed else (0.0 if is_log else 1.25), not is_log)
		if vparts.is_empty():
			continue
		if vparts.get("wind_mat") != null and not is_log:
			wind_mats.append(vparts["wind_mat"] as ShaderMaterial)
		var vxfs: Array[Transform3D] = []
		var tries_v := 0
		var max_tries_v := target_cnt * 12
		# Generate cluster seeds for organic patchy distribution (zero uniform stamps!)
		var cluster_centers: Array[Vector2] = []
		if is_grass:
			for _ci in range(18):
				cluster_centers.append(Vector2(rng.randf_range(bounds.position.x, bounds.end.x), rng.randf_range(bounds.position.y, bounds.end.y)))
		while vxfs.size() < target_cnt and tries_v < max_tries_v:
			tries_v += 1
			var x := rng.randf_range(bounds.position.x, bounds.end.x)
			var z := rng.randf_range(bounds.position.y, bounds.end.y)
			if is_grass and not cluster_centers.is_empty() and rng.randf() < 0.72:
				var cc: Vector2 = cluster_centers[rng.randi() % cluster_centers.size()]
				var cang := rng.randf() * TAU
				var crad := rng.randf_range(0.3, 4.6)
				x = clampf(cc.x + cos(cang) * crad, bounds.position.x, bounds.end.x)
				z = clampf(cc.y + sin(cang) * crad, bounds.position.y, bounds.end.y)
			if is_reed and water_center_x.is_valid():
				var wx := float(water_center_x.call(z))
				var side := -1.0 if rng.randf() < 0.5 else 1.0
				x = wx + side * rng.randf_range(maxf(0.4, river_pad - 0.8), river_pad + 1.8)
				if x < bounds.position.x or x > bounds.end.x:
					continue
			elif desert_riparian and water_center_x.is_valid() and not is_log:
				# Egypt: no uniform green grass/ferns/flowers across open desert dunes!
				var is_desert_scrub := ("shrub" in vpath)
				var wx_v := float(water_center_x.call(z))
				var side_v := -1.0 if rng.randf() < 0.5 else 1.0
				var max_v := 16.0 if is_desert_scrub else 8.8
				x = wx_v + side_v * rng.randf_range(maxf(0.8, river_pad - 0.4), river_pad + max_v)
				if x < bounds.position.x or x > bounds.end.x:
					continue
			elif not is_clear.call(x, z, -0.5, 0.75):
				continue
			var y_c := float(sample_h.call(x, z))
			if y_c < (-0.18 if is_reed else -0.02) or y_c > 2.4:
				continue
			var sc := rng.randf_range(veg_scale_range.x, veg_scale_range.y)
			if is_grass:
				sc *= rng.randf_range(0.85, 1.42)
			var v_aabb: AABB = vparts.get("local_aabb", AABB())
			var y_ground := _sample_footprint_min_h(sample_h, x, z, Vector2(v_aabb.size.x, v_aabb.size.z) * sc * 0.35)
			var b := Basis().rotated(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc, sc * (rng.randf_range(0.82, 1.32) if is_grass else 1.0), sc))
			vxfs.append(Transform3D(b, Vector3(x, y_ground - 0.05, z)))
		var vbase := vpath.get_file().get_basename()
		var veg_vis_end := (68.0 if is_grass else 92.0) * draw_dist_mult
		var ms := _make_mmi("VegStatic_%s" % vbase, vparts.get("static_mesh") as Mesh, vxfs, false, "veg")
		if ms != null:
			ms.visibility_range_end = veg_vis_end
			ms.visibility_range_end_margin = 10.0
			animated_parent.add_child(ms)
		var mw := _make_mmi("VegWind_%s" % vbase, vparts.get("wind_mesh") as Mesh, vxfs, false, "veg_wind" if ms != null else "veg")
		if mw != null:
			mw.visibility_range_end = veg_vis_end
			mw.visibility_range_end_margin = 10.0
			if ms != null:
				mw.set_meta("grounding_exempt", "veg_top_attached_to_base")
			animated_parent.add_child(mw)
		veg_total += vxfs.size()

	return {
		"era_id": era_id,
		"tree_species_count": tree_paths.size(),
		"tree_instances": tree_total,
		"rock_types_count": rock_paths.size(),
		"rock_instances": rock_total,
		"veg_types_count": veg_paths.size(),
		"veg_instances": veg_total,
		"unique_buildings_placed": bldg_total,
		"building_clearances": bldg_clearances,
		"wind_mats": wind_mats,
	}


static func _tint_bone_materials_aged_ivory(root: Node) -> void:
	var stk: Array[Node] = [root]
	while not stk.is_empty():
		var cur: Node = stk.pop_back()
		if cur is MeshInstance3D:
			var mi := cur as MeshInstance3D
			if mi.mesh != null and ("bone" in mi.name.to_lower() or "accent_" in mi.name.to_lower()):
				for si in range(mi.mesh.get_surface_count()):
					var src_m: Material = mi.get_surface_override_material(si)
					if src_m == null:
						src_m = mi.mesh.surface_get_material(si)
					var dup := (src_m.duplicate() as StandardMaterial3D) if src_m is StandardMaterial3D else StandardMaterial3D.new()
					dup.albedo_color = Color(0.56, 0.48, 0.36, 1.0)
					dup.roughness = 0.88
					mi.set_surface_override_material(si, dup)
					mi.material_override = dup
		for ch in cur.get_children():
			stk.append(ch)
