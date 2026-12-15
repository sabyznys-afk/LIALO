class_name GlobeSurfaceDiorama3D
extends Node3D

## LIALO 3D Living Planet Diorama Layer.
## Populates the curved 3D Earth sphere with:
## - Hero 3D historical landmarks (Pyramids, Colosseum, Aqueduct, Castles, Towers, Forts)
## - Batched MultiMesh 3D mountain crag chains, pine/oak/palm/cypress forests, and desert mesas
## - Krea-textured 3D caravel sailing ships moving along historical ocean routes
## - 3D drifting volumetric cumulus cloud puffs casting real spatial silhouettes

const GeographicLocator := preload("res://scripts/world/geographic_locator.gd")
const UiMotion := preload("res://scripts/ui/ui_motion.gd")
const Toon := preload("res://scripts/toon_style.gd")

const KREA_FOLIAGE_TEX := "res://assets/maps/krea_planet/krea_prop_foliage_canopy.png"
const KREA_ROCK_TEX := "res://assets/maps/krea_planet/krea_prop_alpine_rock.png"
const KREA_SHIP_TEX := "res://assets/maps/krea_planet/krea_prop_galleon_wood.png"
const KREA_TERRACOTTA_TEX := "res://assets/maps/krea_planet/krea_prop_terracotta_masonry.png"
const KREA_MOUNTAINS_TEX := "res://assets/maps/krea_planet/krea_biome_mountains_alps.png"
const KREA_DESERT_TEX := "res://assets/maps/krea_planet/krea_biome_desert_sahara.png"
const KREA_CLOUDS_TEX := "res://assets/maps/krea_planet/krea_clouds_volumetric.png"
const GLOBE_MASK_TEX := "res://assets/maps/globe_woodcut_mask.png"

const BLENDER_CLOUD_PATHS: Array[String] = [
	"res://assets/models/env_kits/cloud_01.glb",
	"res://assets/models/env_kits/cloud_02.glb",
	"res://assets/models/env_kits/cloud_04.glb",
	"res://assets/models/env_kits/cloud_06.glb",
]

const LANDMARK_SPECS: Array[Dictionary] = [
	# Egypt & Nile Valley
	{"path": "res://assets/models/env_kits/env_egypt_pyramid.glb", "lat": 29.9, "lon": 31.1, "h": 0.115, "yaw": 18.0, "tint": Color(0.96, 0.88, 0.68), "use_desert": true},
	{"path": "res://assets/models/env_kits/env_egypt_pyramid.glb", "lat": 29.2, "lon": 31.6, "h": 0.090, "yaw": 42.0, "tint": Color(0.94, 0.84, 0.64), "use_desert": true},
	{"path": "res://assets/models/env_kits/env_egypt_pyramid.glb", "lat": 28.5, "lon": 30.8, "h": 0.075, "yaw": -12.0, "tint": Color(0.92, 0.82, 0.62), "use_desert": true},
	{"path": "res://assets/models/env_kits/env_egypt_lighthouse.glb", "lat": 31.2, "lon": 29.8, "h": 0.120, "yaw": 10.0, "tint": Color(0.96, 0.90, 0.74), "use_desert": true},
	{"path": "res://assets/models/env_kits/env_egypt_temple.glb", "lat": 25.7, "lon": 32.6, "h": 0.095, "yaw": 25.0, "tint": Color(0.94, 0.84, 0.66), "use_desert": true},
	{"path": "res://assets/models/env_kits/env_egypt_village.glb", "lat": 27.2, "lon": 31.2, "h": 0.068, "yaw": -35.0, "tint": Color(0.90, 0.80, 0.62), "use_desert": true},
	# Italy & Imperial Rome
	{"path": "res://assets/models/env_kits/env_rome_colosseum.glb", "lat": 41.9, "lon": 12.5, "h": 0.100, "yaw": 15.0, "tint": Color(0.95, 0.89, 0.80), "use_terracotta": true},
	{"path": "res://assets/models/env_kits/env_rome_aqueduct.glb", "lat": 42.5, "lon": 12.9, "h": 0.080, "yaw": -25.0, "tint": Color(0.93, 0.87, 0.78), "use_terracotta": true},
	{"path": "res://assets/models/env_kits/env_rome_temple.glb", "lat": 40.8, "lon": 14.3, "h": 0.088, "yaw": 40.0, "tint": Color(0.96, 0.90, 0.82), "use_terracotta": true},
	{"path": "res://assets/models/env_kits/env_rome_villa.glb", "lat": 43.8, "lon": 11.2, "h": 0.068, "yaw": 60.0, "tint": Color(0.94, 0.84, 0.74), "use_terracotta": true},
	{"path": "res://assets/models/env_kits/env_rome_villa.glb", "lat": 37.9, "lon": 23.7, "h": 0.072, "yaw": -40.0, "tint": Color(0.95, 0.88, 0.78), "use_terracotta": true},
	# Medieval Bohemia & Central Europe
	{"path": "res://assets/models/env_kits/env_medieval_castle.glb", "lat": 50.1, "lon": 14.4, "h": 0.120, "yaw": 12.0, "tint": Color(0.88, 0.84, 0.78), "use_rock": true},
	{"path": "res://assets/models/env_kits/env_medieval_castle.glb", "lat": 48.8, "lon": 16.0, "h": 0.098, "yaw": -28.0, "tint": Color(0.86, 0.82, 0.76), "use_rock": true},
	{"path": "res://assets/models/env_kits/env_medieval_bridge.glb", "lat": 49.9, "lon": 14.8, "h": 0.068, "yaw": 55.0, "tint": Color(0.85, 0.80, 0.72), "use_rock": true},
	{"path": "res://assets/models/env_kits/env_medieval_village.glb", "lat": 50.4, "lon": 13.6, "h": 0.068, "yaw": 20.0, "tint": Color(0.92, 0.86, 0.78), "use_ship": true},
	{"path": "res://assets/models/env_kits/env_medieval_village.glb", "lat": 49.2, "lon": 17.5, "h": 0.068, "yaw": -50.0, "tint": Color(0.92, 0.86, 0.78), "use_ship": true},
	# Caribbean Sea & Exploration
	{"path": "res://assets/models/env_kits/env_pirate_fort.glb", "lat": 18.5, "lon": -72.3, "h": 0.098, "yaw": 15.0, "tint": Color(0.86, 0.78, 0.66), "use_rock": true},
	{"path": "res://assets/models/env_kits/env_pirate_harbor.glb", "lat": 23.1, "lon": -82.3, "h": 0.080, "yaw": -35.0, "tint": Color(0.84, 0.72, 0.56), "use_ship": true},
	# 1920s Chicago & Great Lakes
	{"path": "res://assets/models/env_kits/env_chicago_tower.glb", "lat": 41.9, "lon": -87.6, "h": 0.130, "yaw": 0.0, "tint": Color(0.78, 0.76, 0.74), "use_rock": true},
	{"path": "res://assets/models/env_kits/env_chicago_tower.glb", "lat": 41.6, "lon": -88.0, "h": 0.105, "yaw": 25.0, "tint": Color(0.76, 0.74, 0.72), "use_rock": true},
	{"path": "res://assets/models/env_kits/env_chicago_rail_bridge.glb", "lat": 42.3, "lon": -87.8, "h": 0.072, "yaw": 48.0, "tint": Color(0.70, 0.66, 0.62), "use_rock": true},
]

# Mountain range spines: [lat0, lon0, lat1, lon1, count, height_scale]
const MOUNTAIN_RANGES: Array = [
	[44.4, 7.0, 47.2, 15.2, 22, 0.072],   # Alps
	[49.2, 18.8, 45.4, 25.6, 14, 0.068],  # Carpathians
	[42.9, -1.8, 42.4, 3.0, 8, 0.066],    # Pyrenees
	[31.0, -8.5, 36.2, 6.2, 16, 0.070],   # Atlas Mountains
	[43.4, 40.0, 40.8, 48.5, 12, 0.076],  # Caucasus
	[7.0, 36.5, 13.5, 39.8, 10, 0.070],   # Ethiopian Highlands
	[28.0, 76.0, 35.5, 95.0, 26, 0.095],  # Himalayas & Tibetan Plateau
	[52.0, 58.0, 66.0, 61.0, 12, 0.062],  # Urals
	[36.0, -112.0, 58.0, -126.0, 18, 0.080], # Rockies
	[-36.0, -70.0, -4.0, -76.0, 18, 0.082],  # Andes
	[59.0, 5.5, 68.5, 17.5, 10, 0.064],   # Scandinavian Alps
]

# Ocean shipping routes: [lat0, lon0, lat1, lon1, speed_hz, phase]
const SHIP_LANES: Array = [
	[31.5, 29.5, 39.5, 14.5, 0.032, 0.10],   # Alexandria -> Rome
	[36.5, 4.0, 35.8, -6.5, 0.028, 0.45],    # Western Med -> Gibraltar
	[26.5, 34.8, 13.5, 42.5, 0.030, 0.72],   # Red Sea trade route
	[24.5, -18.0, 18.5, -68.0, 0.024, 0.28], # Atlantic Crossing
	[19.5, -80.0, 13.5, -62.5, 0.034, 0.60], # Caribbean Sea lane
]

var _planet_radius: float = 5.4
var _rng := RandomNumberGenerator.new()

var _landmarks_root: Node3D
var _ships_root: Node3D
var _cloud_mms: Array[MultiMeshInstance3D] = []
var _mask_img: Image = null
var _mask_w: int = 0
var _mask_h: int = 0

var _landmark_count: int = 0
var _mountain_count: int = 0
var _tree_count: int = 0
var _mesa_count: int = 0
var _ship_count: int = 0
var _cloud_puff_count: int = 0

var _ships: Array[Dictionary] = []
var _mesh_cache: Dictionary = {}  ## path -> { "mesh": Mesh, "aabb": AABB }
var _tex_cache: Dictionary = {}


func _acquire_krea_tex(res_path: String) -> Texture2D:
	if _tex_cache.has(res_path):
		return _tex_cache[res_path] as Texture2D
	var tex: Texture2D = null
	if ResourceLoader.exists(res_path):
		var r := ResourceLoader.load(res_path)
		if r is Texture2D:
			tex = r as Texture2D
	if tex == null:
		tex = Toon.tex(res_path)
	if tex != null:
		_tex_cache[res_path] = tex
	return tex


func _instantiate_glb_root(res_path: String) -> Node3D:
	if ResourceLoader.exists(res_path):
		var packed := ResourceLoader.load(res_path)
		if packed is PackedScene:
			return (packed as PackedScene).instantiate() as Node3D
	var abs_path := ProjectSettings.globalize_path(res_path)
	if FileAccess.file_exists(abs_path):
		var doc := GLTFDocument.new()
		var st := GLTFState.new()
		if doc.append_from_file(abs_path, st) == OK:
			return doc.generate_scene(st) as Node3D
	return null


func _collect_meshes(node: Node, rel_xf: Transform3D, out: Array[Dictionary]) -> void:
	var xf := rel_xf
	if node is Node3D:
		xf = rel_xf * (node as Node3D).transform
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			out.append({"mi": mi, "mesh": mi.mesh, "xf": xf, "name": mi.name})
	for ch in node.get_children():
		_collect_meshes(ch, xf, out)


func _build_combined_mesh(res_path: String, foliage_mat: Material, trunk_mat: Material, rock_mat: Material, desert_mat: Material, smooth_normals: bool = false) -> Dictionary:
	var cache_key := res_path + ("|combined_smooth" if smooth_normals else "|combined")
	if _mesh_cache.has(cache_key):
		return _mesh_cache[cache_key] as Dictionary
	var scene_root := _instantiate_glb_root(res_path)
	if scene_root == null:
		return {}
	var items: Array[Dictionary] = []
	for ch in scene_root.get_children():
		_collect_meshes(ch, Transform3D.IDENTITY, items)
	if items.is_empty() and scene_root is MeshInstance3D:
		_collect_meshes(scene_root, Transform3D.IDENTITY, items)
	if items.is_empty():
		scene_root.free()
		return {}

	var combined := ArrayMesh.new()
	var total_aabb := AABB()
	var has_aabb := false
	for item in items:
		var m := item["mesh"] as Mesh
		var m_xf: Transform3D = item["xf"] as Transform3D
		var m_name: String = str(item["name"]).to_lower()
		var local_box := m_xf * m.get_aabb()
		if not has_aabb:
			total_aabb = local_box
			has_aabb = true
		else:
			total_aabb = total_aabb.merge(local_box)

		var target_mat: Material = rock_mat
		if m_name.contains("trunk") or m_name.contains("stem") or m_name.contains("mast"):
			target_mat = trunk_mat
		elif m_name.contains("bough") or m_name.contains("canopy") or m_name.contains("leaf") or m_name.contains("palm") or m_name.contains("cypress") or m_name.contains("foliage"):
			target_mat = foliage_mat
		elif m_name.contains("sand") or m_name.contains("mesa") or m_name.contains("strata") or m_name.contains("talus"):
			target_mat = desert_mat

		for s_idx in range(m.get_surface_count()):
			var surf_arr := m.surface_get_arrays(s_idx)
			var st := SurfaceTool.new()
			st.create_from_arrays(surf_arr)
			if smooth_normals:
				st.generate_normals()
			st.set_material(target_mat)
			st.commit(combined)

	scene_root.free()
	var info := {"mesh": combined, "aabb": total_aabb}
	_mesh_cache[cache_key] = info
	return info


func _place_on_globe(lat_deg: float, lon_deg: float, radial_offset: float, scale_v: Vector3, yaw_deg: float = 0.0) -> Transform3D:
	var unit_n := GeographicLocator.lat_lon_to_vec3(lat_deg, lon_deg, 1.0).normalized()
	# GeographicLocator.get_tangent_basis returns X=East, Y=OutwardNormal, Z=South.
	var rot_basis := GeographicLocator.get_tangent_basis(unit_n).rotated(unit_n, deg_to_rad(yaw_deg))
	var scaled_basis := rot_basis.scaled_local(scale_v)
	var pos := unit_n * (_planet_radius + radial_offset)
	return Transform3D(scaled_basis, pos)


func _make_krea_mat(tex_path: String, tint: Color, roughness: float = 0.86, emission_boost: float = 0.08) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	var tex := _acquire_krea_tex(tex_path)
	if tex != null:
		mat.albedo_texture = tex
	mat.albedo_color = tint
	mat.roughness = roughness
	mat.metallic = 0.02
	mat.emission_enabled = true
	mat.emission = tint * emission_boost
	mat.emission_energy_multiplier = 0.35
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return mat


func _load_mask_image() -> void:
	_mask_img = null
	_mask_w = 0
	_mask_h = 0
	if ResourceLoader.exists(GLOBE_MASK_TEX):
		var tex := ResourceLoader.load(GLOBE_MASK_TEX) as Texture2D
		if tex != null:
			var im := tex.get_image()
			if im != null and not im.is_empty():
				if im.is_compressed():
					im.decompress()
				_mask_img = im
				_mask_w = im.get_width()
				_mask_h = im.get_height()
				return
	var abs_p := ProjectSettings.globalize_path(GLOBE_MASK_TEX)
	if FileAccess.file_exists(abs_p):
		var im := Image.load_from_file(abs_p)
		if im != null and not im.is_empty():
			_mask_img = im
			_mask_w = im.get_width()
			_mask_h = im.get_height()


func _sample_mask_pixel(lat_deg: float, lon_deg: float) -> Color:
	if _mask_img == null or _mask_w <= 0 or _mask_h <= 0:
		return Color(1.0, 0.0, 0.0, 0.0)
	var u := fposmod((lon_deg + 180.0) / 360.0, 1.0)
	var v := clampf((90.0 - lat_deg) / 180.0, 0.002, 0.998)
	var px := clampi(int(round(u * float(_mask_w - 1))), 0, _mask_w - 1)
	var py := clampi(int(round(v * float(_mask_h - 1))), 0, _mask_h - 1)
	return _mask_img.get_pixel(px, py)


func _sample_terrain_altitude(lat_deg: float, lon_deg: float) -> float:
	if _mask_img == null:
		return 0.040
	var c := _sample_mask_pixel(lat_deg, lon_deg)
	if c.r < 0.45:
		return 0.0
	return 0.040 + pow(clampf(c.g, 0.0, 1.0), 0.88) * 0.240


func setup(planet_radius: float = 5.4) -> void:
	_planet_radius = maxf(1.0, planet_radius)
	_rng.seed = 1492

	for ch in get_children():
		ch.queue_free()
	_ships.clear()
	_cloud_mms.clear()
	_landmark_count = 0
	_mountain_count = 0
	_tree_count = 0
	_mesa_count = 0
	_ship_count = 0
	_cloud_puff_count = 0

	_load_mask_image()

	_landmarks_root = Node3D.new()
	_landmarks_root.name = "HeroLandmarks3D"
	add_child(_landmarks_root)

	_ships_root = Node3D.new()
	_ships_root.name = "SailingCaravels3D"
	add_child(_ships_root)

	_build_hero_landmarks()
	_build_mountain_ranges()
	_build_continental_forests()
	_build_desert_mesas()
	_build_sailing_ships()
	_build_3d_cloud_puffs()


func _apply_krea_to_landmark(node: Node, krea_mat: Material, wood_mat: Material) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		var n_low := mi.name.to_lower()
		# Preserve dark portals, golden capstones, green banners, and glowing crystals; enrich masonry/wood with Krea textures.
		if n_low.contains("timber") or n_low.contains("wood") or n_low.contains("roof") or n_low.contains("mast") or n_low.contains("hull") or n_low.contains("ship") or n_low.contains("bridge") or n_low.contains("beam"):
			mi.material_override = wood_mat
		elif n_low.contains("void") or n_low.contains("portal") or n_low.contains("gold") or n_low.contains("flame") or n_low.contains("turquoise") or n_low.contains("banner") or n_low.contains("shield") or n_low.contains("water"):
			pass
		else:
			mi.material_override = krea_mat
	for ch in node.get_children():
		_apply_krea_to_landmark(ch, krea_mat, wood_mat)


func _build_hero_landmarks() -> void:
	var wood_mat := _make_krea_mat(KREA_SHIP_TEX, Color(0.88, 0.78, 0.66), 0.84, 0.10)
	for spec in LANDMARK_SPECS:
		var path: String = str(spec["path"])
		var scene_root := _instantiate_glb_root(path)
		if scene_root == null:
			continue
		var items: Array[Dictionary] = []
		for ch in scene_root.get_children():
			_collect_meshes(ch, Transform3D.IDENTITY, items)
		if items.is_empty() and scene_root is MeshInstance3D:
			_collect_meshes(scene_root, Transform3D.IDENTITY, items)
		if items.is_empty():
			scene_root.free()
			continue

		var total_aabb := AABB()
		for i in range(items.size()):
			var box: AABB = (items[i]["xf"] as Transform3D) * (items[i]["mesh"] as Mesh).get_aabb()
			total_aabb = box if i == 0 else total_aabb.merge(box)

		var raw_h := maxf(0.1, total_aabb.size.y)
		var norm_s := float(spec["h"]) / raw_h
		var base_sink := -total_aabb.position.y * norm_s
		var terrain_alt := maxf(0.040, _sample_terrain_altitude(float(spec["lat"]), float(spec["lon"])))
		var radial_off := terrain_alt - 0.012 + base_sink

		var tex_p := KREA_ROCK_TEX
		if bool(spec.get("use_desert", false)):
			tex_p = KREA_DESERT_TEX
		elif bool(spec.get("use_terracotta", false)):
			tex_p = KREA_TERRACOTTA_TEX
		elif bool(spec.get("use_ship", false)):
			tex_p = KREA_SHIP_TEX
		var krea_mat := _make_krea_mat(tex_p, spec["tint"] as Color, 0.84, 0.12)
		_apply_krea_to_landmark(scene_root, krea_mat, wood_mat)

		scene_root.transform = _place_on_globe(float(spec["lat"]), float(spec["lon"]), radial_off, Vector3.ONE * norm_s, float(spec["yaw"]))
		_landmarks_root.add_child(scene_root)
		_landmark_count += 1


func _populate_multimesh_group(group_name: String, mesh: Mesh, xforms: Array[Transform3D]) -> void:
	if mesh == null or xforms.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.instance_count = xforms.size()
	mm.mesh = mesh
	for i in range(xforms.size()):
		mm.set_instance_transform(i, xforms[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = group_name
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(mmi)


func _build_mountain_ranges() -> void:
	var foliage_m := _make_krea_mat(KREA_FOLIAGE_TEX, Color(0.86, 0.94, 0.78), 0.88, 0.10)
	var trunk_m := _make_krea_mat(KREA_SHIP_TEX, Color(0.76, 0.62, 0.48), 0.90, 0.08)
	var rock_m := _make_krea_mat(KREA_MOUNTAINS_TEX, Color(0.96, 0.92, 0.86), 0.90, 0.10)
	var desert_m := _make_krea_mat(KREA_DESERT_TEX, Color(0.95, 0.84, 0.64), 0.92, 0.10)
	var info := _build_combined_mesh("res://assets/models/env_kits/env_alpine_crag.glb", foliage_m, trunk_m, rock_m, desert_m)
	if info.is_empty():
		return
	var mesh := info["mesh"] as Mesh
	var aabb: AABB = info["aabb"] as AABB
	var raw_h := maxf(0.1, aabb.size.y)

	var xforms: Array[Transform3D] = []
	for r_spec in MOUNTAIN_RANGES:
		var lat0 := float(r_spec[0])
		var lon0 := float(r_spec[1])
		var lat1 := float(r_spec[2])
		var lon1 := float(r_spec[3])
		var cnt := int(r_spec[4])
		var base_h := float(r_spec[5])
		for i in range(cnt):
			var t := float(i) / maxf(1.0, float(cnt - 1))
			var lat := lerpf(lat0, lat1, t) + _rng.randf_range(-1.1, 1.1)
			var lon := lerpf(lon0, lon1, t) + _rng.randf_range(-1.3, 1.3)
			var bell := 0.72 + 0.48 * sin(t * PI)
			var peak_h := base_h * bell * _rng.randf_range(0.84, 1.16)
			var norm_s := peak_h / raw_h
			var xz_s := norm_s * _rng.randf_range(0.92, 1.24)
			var base_sink := -aabb.position.y * norm_s
			var t_alt := maxf(0.045, _sample_terrain_altitude(lat, lon))
			xforms.append(_place_on_globe(lat, lon, t_alt - 0.024 + base_sink, Vector3(xz_s, norm_s, xz_s), _rng.randf_range(0.0, 360.0)))

	_populate_multimesh_group("MountainRanges3D_MM", mesh, xforms)
	_mountain_count = xforms.size()


func _build_continental_forests() -> void:
	var boreals_mat := _make_krea_mat(KREA_FOLIAGE_TEX, Color(0.82, 0.94, 0.78), 0.88, 0.12)
	var oak_mat := _make_krea_mat(KREA_FOLIAGE_TEX, Color(0.92, 0.96, 0.74), 0.88, 0.12)
	var palm_mat := _make_krea_mat(KREA_FOLIAGE_TEX, Color(0.88, 0.96, 0.72), 0.86, 0.14)
	var trunk_mat := _make_krea_mat(KREA_SHIP_TEX, Color(0.68, 0.54, 0.38), 0.90, 0.08)
	var rock_m := _make_krea_mat(KREA_ROCK_TEX, Color(0.90, 0.88, 0.84), 0.90, 0.08)
	var desert_m := _make_krea_mat(KREA_DESERT_TEX, Color(0.95, 0.84, 0.64), 0.92, 0.10)

	var pine_info := _build_combined_mesh("res://assets/models/env_kits/env_bohemia_pine.glb", boreals_mat, trunk_mat, boreals_mat, desert_m)
	var oak_info := _build_combined_mesh("res://assets/models/env_kits/env_bohemia_oak.glb", oak_mat, trunk_mat, oak_mat, desert_m)
	var palm_info := _build_combined_mesh("res://assets/models/env_kits/env_palm_tree.glb", palm_mat, trunk_mat, palm_mat, desert_m)
	var cyp_info := _build_combined_mesh("res://assets/models/env_kits/env_cypress_tree.glb", boreals_mat, trunk_mat, rock_m, desert_m)

	var pine_xf: Array[Transform3D] = []
	var oak_xf: Array[Transform3D] = []
	var palm_xf: Array[Transform3D] = []
	var cyp_xf: Array[Transform3D] = []

	# Forest biome clusters: [center_lat, center_lon, lat_rad, lon_rad, count, kind]
	var zones := [
		[49.6, 14.8, 3.2, 5.2, 46, "oak"],   # Bohemia & Central Europe
		[47.8, 10.5, 2.2, 4.0, 34, "pine"],  # Alpine Foothills / Bavaria
		[50.2, 21.5, 3.0, 5.5, 30, "oak"],   # Poland & Carpathian basin
		[61.5, 16.0, 4.5, 8.5, 42, "pine"],  # Scandinavia
		[57.0, 46.0, 5.0, 14.0, 38, "pine"], # Taiga / Northern Eurasia
		[42.2, 12.6, 2.2, 2.2, 28, "cyp"],   # Italian Peninsula Cypress
		[38.5, 22.8, 1.8, 2.0, 18, "cyp"],   # Greece Cypress
		[28.2, 31.0, 3.0, 0.9, 32, "palm"],  # Nile Valley Palms
		[19.2, -73.0, 3.2, 7.5, 32, "palm"], # Caribbean Islands
		[-3.0, -60.0, 5.5, 10.0, 36, "oak"], # Amazon Basin
		[45.5, -84.0, 4.0, 8.0, 30, "pine"], # Great Lakes / North America
	]

	for z in zones:
		var clat := float(z[0])
		var clon := float(z[1])
		var rlat := float(z[2])
		var rlon := float(z[3])
		var cnt := int(z[4])
		var kind: String = str(z[5])

		var chosen_info: Dictionary = pine_info
		var target_arr := pine_xf
		var target_h := 0.064
		if kind == "oak":
			chosen_info = oak_info
			target_arr = oak_xf
			target_h = 0.060
		elif kind == "palm":
			chosen_info = palm_info
			target_arr = palm_xf
			target_h = 0.066
		elif kind == "cyp":
			chosen_info = cyp_info
			target_arr = cyp_xf
			target_h = 0.064

		if chosen_info.is_empty():
			continue
		var aabb: AABB = chosen_info["aabb"] as AABB
		var raw_h := maxf(0.1, aabb.size.y)

		for _i in range(cnt):
			var lat := clat
			var lon := clon
			var found_land := false
			for _try in range(4):
				lat = clat + _rng.randf_range(-rlat, rlat)
				lon = clon + _rng.randf_range(-rlon, rlon)
				if _mask_img == null or _sample_mask_pixel(lat, lon).r >= 0.45:
					found_land = true
					break
			if not found_land:
				continue
			var h := target_h * _rng.randf_range(0.82, 1.24)
			var norm_s := h / raw_h
			var base_sink := -aabb.position.y * norm_s
			var t_alt := maxf(0.040, _sample_terrain_altitude(lat, lon))
			target_arr.append(_place_on_globe(lat, lon, t_alt - 0.010 + base_sink, Vector3.ONE * norm_s, _rng.randf_range(0.0, 360.0)))

	if not pine_info.is_empty():
		_populate_multimesh_group("ForestPines3D_MM", pine_info["mesh"] as Mesh, pine_xf)
	if not oak_info.is_empty():
		_populate_multimesh_group("ForestOaks3D_MM", oak_info["mesh"] as Mesh, oak_xf)
	if not palm_info.is_empty():
		_populate_multimesh_group("ForestPalms3D_MM", palm_info["mesh"] as Mesh, palm_xf)
	if not cyp_info.is_empty():
		_populate_multimesh_group("ForestCypress3D_MM", cyp_info["mesh"] as Mesh, cyp_xf)

	_tree_count = pine_xf.size() + oak_xf.size() + palm_xf.size() + cyp_xf.size()


func _build_desert_mesas() -> void:
	var desert_mat := _make_krea_mat(KREA_DESERT_TEX, Color(0.95, 0.84, 0.64), 0.92, 0.12)
	var rock_mat := _make_krea_mat(KREA_ROCK_TEX, Color(0.88, 0.78, 0.64), 0.92, 0.10)
	var trunk_mat := _make_krea_mat(KREA_SHIP_TEX, Color(0.76, 0.62, 0.48), 0.90, 0.08)
	var info := _build_combined_mesh("res://assets/models/env_kits/env_sandstone_mesa.glb", desert_mat, trunk_mat, desert_mat, desert_mat)
	if info.is_empty():
		return
	var mesh := info["mesh"] as Mesh
	var aabb: AABB = info["aabb"] as AABB
	var raw_h := maxf(0.1, aabb.size.y)

	var xforms: Array[Transform3D] = []
	var desert_boxes := [
		[22.5, 14.0, 7.5, 18.0, 32],  # Sahara
		[24.0, 44.0, 5.5, 8.5, 16],   # Arabian Desert
		[35.5, -109.0, 4.0, 5.5, 12], # Sonoran / Southwest US
	]
	for b in desert_boxes:
		for _i in range(int(b[4])):
			var lat := float(b[0])
			var lon := float(b[1])
			var found_land := false
			for _try in range(4):
				lat = float(b[0]) + _rng.randf_range(-float(b[2]), float(b[2]))
				lon = float(b[1]) + _rng.randf_range(-float(b[3]), float(b[3]))
				if _mask_img == null or _sample_mask_pixel(lat, lon).r >= 0.45:
					found_land = true
					break
			if not found_land:
				continue
			var norm_s := _rng.randf_range(0.038, 0.060) / raw_h
			var base_sink := -aabb.position.y * norm_s * 0.75
			var t_alt := maxf(0.040, _sample_terrain_altitude(lat, lon))
			xforms.append(_place_on_globe(lat, lon, t_alt - 0.016 + base_sink, Vector3(norm_s * 1.38, norm_s * 0.75, norm_s * 1.38), _rng.randf_range(0.0, 360.0)))

	_populate_multimesh_group("DesertMesas3D_MM", mesh, xforms)
	_mesa_count = xforms.size()


func _build_caravel_node(hull_mat: Material, sail_mat: Material) -> Node3D:
	var ship := Node3D.new()
	var hull := MeshInstance3D.new()
	var hull_m := PrismMesh.new()
	hull_m.size = Vector3(0.026, 0.018, 0.068)
	hull.mesh = hull_m
	hull.material_override = hull_mat
	hull.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	hull.rotation_degrees = Vector3(180.0, 0.0, 0.0)
	hull.position = Vector3(0.0, 0.009, 0.0)
	ship.add_child(hull)

	var mast := MeshInstance3D.new()
	var mast_m := CylinderMesh.new()
	mast_m.top_radius = 0.002
	mast_m.bottom_radius = 0.003
	mast_m.height = 0.056
	mast.mesh = mast_m
	mast.material_override = hull_mat
	mast.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	mast.position = Vector3(0.0, 0.032, 0.0)
	ship.add_child(mast)

	var sail := MeshInstance3D.new()
	var sail_m := BoxMesh.new()
	sail_m.size = Vector3(0.042, 0.032, 0.004)
	sail.mesh = sail_m
	sail.material_override = sail_mat
	sail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	sail.position = Vector3(0.0, 0.040, 0.004)
	ship.add_child(sail)
	return ship


func _build_sailing_ships() -> void:
	var hull_mat := _make_krea_mat(KREA_SHIP_TEX, Color(0.74, 0.56, 0.36), 0.78, 0.15)
	var sail_mat := _make_krea_mat(KREA_SHIP_TEX, Color(0.98, 0.94, 0.84), 0.84, 0.22)

	for i in range(SHIP_LANES.size()):
		var lane = SHIP_LANES[i]
		var ship := _build_caravel_node(hull_mat, sail_mat)
		ship.name = "SailingCaravel_%d" % i
		_ships_root.add_child(ship)
		_ships.append({
			"node": ship,
			"lat0": float(lane[0]),
			"lon0": float(lane[1]),
			"lat1": float(lane[2]),
			"lon1": float(lane[3]),
			"speed": float(lane[4]),
			"phase": float(lane[5]),
		})
	_ship_count = _ships.size()
	step(0.0)


func _build_3d_cloud_puffs() -> void:
	var cloud_mat := StandardMaterial3D.new()
	cloud_mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	cloud_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cloud_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	cloud_mat.albedo_color = Color(0.98, 0.95, 0.89, 0.66)
	cloud_mat.roughness = 0.96
	cloud_mat.metallic = 0.0
	cloud_mat.emission_enabled = true
	cloud_mat.emission = Color(0.96, 0.92, 0.84)
	cloud_mat.emission_energy_multiplier = 0.24

	var total_clouds := 0
	var per_variant := 16
	for v_idx in range(BLENDER_CLOUD_PATHS.size()):
		var c_path := BLENDER_CLOUD_PATHS[v_idx]
		var c_info := _build_combined_mesh(c_path, cloud_mat, cloud_mat, cloud_mat, cloud_mat, true)
		if c_info.is_empty():
			continue
		var c_mesh := c_info["mesh"] as Mesh
		var c_aabb: AABB = c_info["aabb"] as AABB
		var raw_span := maxf(0.1, maxf(c_aabb.size.x, c_aabb.size.z))

		var xforms: Array[Transform3D] = []
		for _i in range(per_variant):
			var lat := _rng.randf_range(-56.0, 56.0)
			var lon := _rng.randf_range(-180.0, 180.0)
			var alt := _rng.randf_range(0.36, 0.45)
			var target_w := _rng.randf_range(0.28, 0.48)
			var norm_s := target_w / raw_span
			var base_sink := -c_aabb.position.y * norm_s * 0.60
			xforms.append(_place_on_globe(lat, lon, alt + base_sink, Vector3(norm_s * 1.15, norm_s * 0.60, norm_s * 0.95), _rng.randf_range(0.0, 360.0)))

		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.instance_count = xforms.size()
		mm.mesh = c_mesh
		for i in range(xforms.size()):
			mm.set_instance_transform(i, xforms[i])

		var mmi := MultiMeshInstance3D.new()
		mmi.name = "VolumetricBlenderClouds3D_MM_%d" % v_idx
		mmi.multimesh = mm
		mmi.material_override = cloud_mat
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		add_child(mmi)
		_cloud_mms.append(mmi)
		total_clouds += xforms.size()

	_cloud_puff_count = total_clouds


func step(delta: float) -> void:
	var motion_on := not UiMotion.is_reduced_motion()
	if motion_on:
		for c_mm in _cloud_mms:
			if is_instance_valid(c_mm):
				c_mm.rotation.y += delta * 0.012

	for s in _ships:
		if motion_on:
			s["phase"] = fmod(float(s["phase"]) + delta * float(s["speed"]), 2.0)
		var ph: float = float(s["phase"])
		var forward := ph <= 1.0
		var u := ph if forward else (2.0 - ph)
		var su := u * u * (3.0 - 2.0 * u)
		var lat := lerpf(float(s["lat0"]), float(s["lat1"]), su)
		var lon := lerpf(float(s["lon0"]), float(s["lon1"]), su)
		var n_pos := GeographicLocator.lat_lon_to_vec3(lat, lon, 1.0).normalized()
		var lat_next := lerpf(float(s["lat0"]), float(s["lat1"]), clampf(su + (0.02 if forward else -0.02), 0.0, 1.0))
		var lon_next := lerpf(float(s["lon0"]), float(s["lon1"]), clampf(su + (0.02 if forward else -0.02), 0.0, 1.0))
		var n_next := GeographicLocator.lat_lon_to_vec3(lat_next, lon_next, 1.0).normalized()
		var fwd_vec := (n_next - n_pos)
		fwd_vec = (fwd_vec - n_pos * fwd_vec.dot(n_pos))
		if fwd_vec.length_squared() < 1e-6:
			fwd_vec = GeographicLocator.get_tangent_basis(n_pos).x
		else:
			fwd_vec = fwd_vec.normalized()
		var right_vec := fwd_vec.cross(n_pos).normalized()
		var ship_node := s["node"] as Node3D
		if is_instance_valid(ship_node):
			ship_node.transform = Transform3D(Basis(right_vec, n_pos, fwd_vec).orthonormalized(), n_pos * (_planet_radius + 0.008))


func get_diorama_telemetry() -> Dictionary:
	return {
		"landmarks": _landmark_count,
		"mountains": _mountain_count,
		"trees": _tree_count,
		"mesas": _mesa_count,
		"ships": _ship_count,
		"cloud_puffs_3d": _cloud_puff_count,
	}
