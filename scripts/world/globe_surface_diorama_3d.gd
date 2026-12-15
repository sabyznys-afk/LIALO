class_name GlobeSurfaceDiorama3D
extends Node3D

## LIALO Wave 5 High-Detail Living 3D Planet Diorama Layer.
## Combines 25 multi-material Blender 3D globe kits with legacy hero landmarks:
## - ~31 varied European & World hero 3D landmarks cleanly anchored inland
## - Dense interlocking multi-tree forest groves (~460 groves = ~3,500+ physical trees)
## - 5 distinct snow-capped 3D mountain formations across 11 global chains + volcanoes
## - 4 distinct desert formations (crescent dunes, canyon buttes, rock arches, oases)
## - 6 detailed 3D Caravels & Classical Galleys sailing maritime trade routes
## - 64 smoothed sculpted 3D Blender cumulus clouds casting real shadows

const GeographicLocator := preload("res://scripts/world/geographic_locator.gd")
const UiMotion := preload("res://scripts/ui/ui_motion.gd")
const Toon := preload("res://scripts/toon_style.gd")

const KREA_FOLIAGE_TEX := "res://assets/maps/krea_planet/krea_prop_foliage_canopy.png"
const KREA_ROCK_TEX := "res://assets/maps/krea_planet/krea_prop_alpine_rock.png"
const KREA_SHIP_TEX := "res://assets/maps/krea_planet/krea_prop_galleon_wood.png"
const KREA_TERRACOTTA_TEX := "res://assets/maps/krea_planet/krea_prop_terracotta_masonry.png"
const KREA_MOUNTAINS_TEX := "res://assets/maps/krea_planet/krea_biome_mountains_alps.png"
const KREA_DESERT_TEX := "res://assets/maps/krea_planet/krea_biome_desert_sahara.png"
const GLOBE_MASK_TEX := "res://assets/maps/globe_woodcut_mask.png"

const DIORAMA_DIR := "res://assets/models/globe_diorama/"
const ENVKIT_DIR := "res://assets/models/env_kits/"

const BLENDER_CLOUD_PATHS: Array[String] = [
	ENVKIT_DIR + "cloud_01.glb",
	ENVKIT_DIR + "cloud_02.glb",
	ENVKIT_DIR + "cloud_04.glb",
	ENVKIT_DIR + "cloud_06.glb",
]

const LANDMARK_SPECS: Array[Dictionary] = [
	# Ancient Egypt & Eastern Mediterranean
	{"path": ENVKIT_DIR + "env_egypt_pyramid.glb", "lat": 29.9, "lon": 31.1, "h": 0.115, "yaw": 18.0, "tint": Color(0.96, 0.88, 0.68), "style": "desert"},
	{"path": ENVKIT_DIR + "env_egypt_pyramid.glb", "lat": 29.2, "lon": 31.6, "h": 0.088, "yaw": 42.0, "tint": Color(0.94, 0.84, 0.64), "style": "desert"},
	{"path": ENVKIT_DIR + "env_egypt_lighthouse.glb", "lat": 31.1, "lon": 29.9, "h": 0.110, "yaw": 10.0, "tint": Color(0.96, 0.90, 0.74), "style": "desert"},
	{"path": ENVKIT_DIR + "env_egypt_temple.glb", "lat": 25.7, "lon": 32.6, "h": 0.090, "yaw": 25.0, "tint": Color(0.94, 0.84, 0.66), "style": "desert"},
	{"path": DIORAMA_DIR + "globe_landmark_minaret_citadel.glb", "lat": 30.1, "lon": 31.4, "h": 0.095, "yaw": -20.0, "tint": Color(0.95, 0.87, 0.70), "style": "desert"},
	{"path": DIORAMA_DIR + "globe_landmark_minaret_citadel.glb", "lat": 41.0, "lon": 29.0, "h": 0.098, "yaw": 15.0, "tint": Color(0.95, 0.88, 0.74), "style": "stone"},
	# Italy, Rome & Greece
	{"path": ENVKIT_DIR + "env_rome_colosseum.glb", "lat": 41.9, "lon": 12.6, "h": 0.095, "yaw": 15.0, "tint": Color(0.95, 0.89, 0.80), "style": "terracotta"},
	{"path": ENVKIT_DIR + "env_rome_aqueduct.glb", "lat": 42.5, "lon": 12.9, "h": 0.075, "yaw": -25.0, "tint": Color(0.93, 0.87, 0.78), "style": "terracotta"},
	{"path": ENVKIT_DIR + "env_rome_villa.glb", "lat": 43.7, "lon": 11.4, "h": 0.068, "yaw": 55.0, "tint": Color(0.94, 0.84, 0.74), "style": "terracotta"},
	{"path": DIORAMA_DIR + "globe_landmark_renaissance_palace.glb", "lat": 45.4, "lon": 11.9, "h": 0.095, "yaw": -12.0, "tint": Color(0.96, 0.88, 0.78), "style": "terracotta"},
	{"path": DIORAMA_DIR + "globe_landmark_acropolis.glb", "lat": 38.0, "lon": 23.6, "h": 0.088, "yaw": 22.0, "tint": Color(0.96, 0.92, 0.84), "style": "marble"},
	# Central & Western Europe (Rich Architectural Variety)
	{"path": DIORAMA_DIR + "globe_landmark_gothic_cathedral.glb", "lat": 50.1, "lon": 14.4, "h": 0.118, "yaw": 12.0, "tint": Color(0.92, 0.88, 0.82), "style": "stone"},
	{"path": DIORAMA_DIR + "globe_landmark_walled_town.glb", "lat": 49.9, "lon": 15.3, "h": 0.082, "yaw": -20.0, "tint": Color(0.94, 0.86, 0.78), "style": "terracotta"},
	{"path": ENVKIT_DIR + "env_medieval_castle.glb", "lat": 48.8, "lon": 16.2, "h": 0.105, "yaw": -28.0, "tint": Color(0.88, 0.84, 0.78), "style": "stone"},
	{"path": DIORAMA_DIR + "globe_landmark_gothic_cathedral.glb", "lat": 48.8, "lon": 2.4, "h": 0.110, "yaw": 30.0, "tint": Color(0.92, 0.88, 0.82), "style": "stone"},
	{"path": DIORAMA_DIR + "globe_landmark_walled_town.glb", "lat": 49.4, "lon": 11.1, "h": 0.085, "yaw": 40.0, "tint": Color(0.94, 0.86, 0.78), "style": "terracotta"},
	{"path": DIORAMA_DIR + "globe_landmark_walled_town.glb", "lat": 50.1, "lon": 19.9, "h": 0.085, "yaw": -15.0, "tint": Color(0.92, 0.86, 0.78), "style": "terracotta"},
	{"path": DIORAMA_DIR + "globe_landmark_watchtower_fortress.glb", "lat": 47.5, "lon": 19.1, "h": 0.092, "yaw": 18.0, "tint": Color(0.90, 0.86, 0.78), "style": "stone"},
	{"path": DIORAMA_DIR + "globe_landmark_watchtower_fortress.glb", "lat": 50.4, "lon": 30.5, "h": 0.096, "yaw": -32.0, "tint": Color(0.90, 0.86, 0.78), "style": "stone"},
	{"path": DIORAMA_DIR + "globe_landmark_windmill_hamlet.glb", "lat": 52.3, "lon": 5.2, "h": 0.088, "yaw": 24.0, "tint": Color(0.94, 0.88, 0.78), "style": "terracotta"},
	{"path": DIORAMA_DIR + "globe_landmark_windmill_hamlet.glb", "lat": 55.6, "lon": 9.8, "h": 0.084, "yaw": -18.0, "tint": Color(0.94, 0.88, 0.78), "style": "terracotta"},
	{"path": ENVKIT_DIR + "env_medieval_bridge.glb", "lat": 51.5, "lon": -0.2, "h": 0.072, "yaw": 55.0, "tint": Color(0.88, 0.84, 0.78), "style": "stone"},
	{"path": DIORAMA_DIR + "globe_landmark_gothic_cathedral.glb", "lat": 40.4, "lon": -3.7, "h": 0.105, "yaw": 15.0, "tint": Color(0.92, 0.88, 0.80), "style": "stone"},
	# Scandinavia (Strictly Inland Sweden & Norway)
	{"path": DIORAMA_DIR + "globe_landmark_viking_stave.glb", "lat": 59.8, "lon": 16.5, "h": 0.094, "yaw": 18.0, "tint": Color(0.90, 0.82, 0.70), "style": "wood"},
	{"path": DIORAMA_DIR + "globe_landmark_viking_stave.glb", "lat": 61.2, "lon": 9.5, "h": 0.090, "yaw": -28.0, "tint": Color(0.90, 0.82, 0.70), "style": "wood"},
	# Caribbean Sea & 1920s America
	{"path": ENVKIT_DIR + "env_pirate_fort.glb", "lat": 18.6, "lon": -72.3, "h": 0.098, "yaw": 15.0, "tint": Color(0.88, 0.80, 0.68), "style": "stone"},
	{"path": ENVKIT_DIR + "env_pirate_harbor.glb", "lat": 23.0, "lon": -82.1, "h": 0.082, "yaw": -35.0, "tint": Color(0.88, 0.76, 0.62), "style": "wood"},
	{"path": ENVKIT_DIR + "env_chicago_tower.glb", "lat": 41.9, "lon": -87.9, "h": 0.128, "yaw": 0.0, "tint": Color(0.80, 0.78, 0.76), "style": "stone"},
	{"path": ENVKIT_DIR + "env_chicago_tower.glb", "lat": 41.5, "lon": -88.2, "h": 0.102, "yaw": 25.0, "tint": Color(0.78, 0.76, 0.74), "style": "stone"},
	{"path": ENVKIT_DIR + "env_chicago_rail_bridge.glb", "lat": 42.3, "lon": -88.1, "h": 0.072, "yaw": 48.0, "tint": Color(0.72, 0.68, 0.64), "style": "stone"},
]

# Mountain range spines: [lat0, lon0, lat1, lon1, count, height_scale, archetype]
const MOUNTAIN_RANGES: Array = [
	[44.4, 7.0, 47.2, 15.2, 24, 0.072, "alpine"],    # Alps
	[49.2, 18.8, 45.4, 25.6, 16, 0.068, "ridge"],     # Carpathians
	[42.9, -1.8, 42.4, 3.0, 8, 0.066, "highland"],    # Pyrenees
	[31.0, -8.5, 36.2, 6.2, 16, 0.070, "highland"],   # Atlas Mountains
	[43.4, 40.0, 40.8, 48.5, 12, 0.076, "alpine"],    # Caucasus
	[7.0, 36.5, 13.5, 39.8, 10, 0.070, "highland"],   # Ethiopian Highlands
	[28.0, 76.0, 35.5, 95.0, 26, 0.096, "himalaya"],  # Himalayas & Tibetan Plateau
	[52.0, 58.0, 66.0, 61.0, 14, 0.062, "highland"],  # Urals
	[36.0, -112.0, 58.0, -126.0, 18, 0.080, "ridge"], # Rockies
	[-36.0, -70.0, -4.0, -76.0, 18, 0.082, "himalaya"], # Andes
	[60.2, 6.5, 68.0, 16.5, 12, 0.062, "highland"],   # Scandinavian Kjolen Range
]

const VOLCANO_SITES: Array = [
	[40.8, 14.4, 0.074],   # Vesuvius
	[37.7, 15.0, 0.078],   # Mount Etna
	[-3.1, 37.3, 0.088],   # Kilimanjaro
	[35.3, 138.7, 0.084],  # Mount Fuji
]

# Ocean shipping routes: [lat0, lon0, lat1, lon1, speed_hz, phase, kind]
const SHIP_LANES: Array = [
	[32.0, 29.0, 39.0, 15.2, 0.032, 0.12, "galley"],    # Alexandria -> Rome
	[37.2, 4.2, 36.0, -5.8, 0.028, 0.45, "galley"],     # Western Med -> Gibraltar
	[26.2, 35.0, 14.0, 42.2, 0.030, 0.72, "galley"],    # Red Sea trade route
	[24.5, -18.5, 18.5, -67.5, 0.024, 0.28, "caravel"], # Atlantic Crossing
	[19.5, -79.5, 13.8, -62.5, 0.034, 0.60, "caravel"], # Caribbean Sea lane
	[55.2, 5.2, 57.5, 10.8, 0.026, 0.50, "caravel"],    # North Sea / Skagerrak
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
var _mesh_cache: Dictionary = {}
var _tex_cache: Dictionary = {}
var _mats: Dictionary = {}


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


func _make_krea_mat(tex_path: String, tint: Color, roughness: float = 0.86, emission_boost: float = 0.08, vertex_tinted: bool = false) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	if tex_path != "":
		var tex := _acquire_krea_tex(tex_path)
		if tex != null:
			mat.albedo_texture = tex
	mat.albedo_color = tint
	mat.roughness = roughness
	mat.metallic = 0.02
	mat.vertex_color_use_as_albedo = vertex_tinted
	mat.emission_enabled = true
	mat.emission = tint * emission_boost
	mat.emission_energy_multiplier = 0.30
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return mat


func _init_materials() -> void:
	_mats["foliage"] = _make_krea_mat(KREA_FOLIAGE_TEX, Color(0.92, 0.98, 0.82), 0.86, 0.12, true)
	_mats["conifer"] = _make_krea_mat(KREA_FOLIAGE_TEX, Color(0.76, 0.90, 0.74), 0.88, 0.10, true)
	_mats["palm"] = _make_krea_mat(KREA_FOLIAGE_TEX, Color(0.88, 0.98, 0.68), 0.84, 0.12, true)
	_mats["trunk"] = _make_krea_mat(KREA_SHIP_TEX, Color(0.74, 0.60, 0.44), 0.90, 0.06, false)
	_mats["mtn_rock"] = _make_krea_mat(KREA_MOUNTAINS_TEX, Color(0.94, 0.90, 0.84), 0.92, 0.10, false)
	_mats["mtn_snow"] = _make_krea_mat("", Color(0.95, 0.96, 0.98), 0.78, 0.14, false)
	_mats["stone"] = _make_krea_mat(KREA_ROCK_TEX, Color(0.90, 0.86, 0.80), 0.86, 0.10, false)
	_mats["terracotta"] = _make_krea_mat(KREA_TERRACOTTA_TEX, Color(0.94, 0.86, 0.78), 0.84, 0.12, false)
	_mats["desert"] = _make_krea_mat(KREA_DESERT_TEX, Color(0.95, 0.85, 0.65), 0.92, 0.10, true)
	_mats["marble"] = _make_krea_mat("", Color(0.94, 0.90, 0.82), 0.68, 0.12, false)
	_mats["slate"] = _make_krea_mat("", Color(0.24, 0.28, 0.35), 0.74, 0.08, false)
	_mats["sail"] = _make_krea_mat("", Color(0.96, 0.92, 0.82), 0.86, 0.14, false)
	_mats["water"] = _make_krea_mat("", Color(0.14, 0.54, 0.64), 0.28, 0.10, false)
	var gold_m := StandardMaterial3D.new()
	gold_m.albedo_color = Color(0.92, 0.72, 0.24)
	gold_m.metallic = 0.82
	gold_m.roughness = 0.34
	gold_m.emission_enabled = true
	gold_m.emission = Color(0.84, 0.62, 0.18) * 0.25
	_mats["gold"] = gold_m


func _resolve_surface_mat(mesh_name: String, default_mat: Material) -> Material:
	var n := mesh_name.to_lower()
	if n.contains("snow"):
		return _mats["mtn_snow"]
	if n.contains("caldera") or n.contains("terracotta"):
		return _mats["terracotta"]
	if n.contains("palm") or n.contains("frond"):
		return _mats["palm"]
	if n.contains("conifer") or n.contains("pine"):
		return _mats["conifer"]
	if n.contains("canopy") or n.contains("bough") or n.contains("leaf") or n.contains("cypress") or n.contains("foliage"):
		return _mats["foliage"]
	if n.contains("trunk") or n.contains("stem") or n.contains("timber") or n.contains("wood") or n.contains("mast") or n.contains("hull"):
		return _mats["trunk"]
	if n.contains("sail"):
		return _mats["sail"]
	if n.contains("gold") or n.contains("ram"):
		return _mats["gold"]
	if n.contains("marble"):
		return _mats["marble"]
	if n.contains("slate"):
		return _mats["slate"]
	if n.contains("water"):
		return _mats["water"]
	if n.contains("desert") or n.contains("sand") or n.contains("mesa") or n.contains("strata") or n.contains("talus"):
		return _mats["desert"]
	if n.contains("mountain") or n.contains("rock"):
		return _mats["mtn_rock"]
	if n.contains("stone") or n.contains("tower") or n.contains("fortress"):
		return _mats["stone"]
	return default_mat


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


func _build_combined_mesh(res_path: String, default_mat: Material, smooth_normals: bool = false, force_default_mat: bool = false) -> Dictionary:
	var cache_key := res_path + ("|smooth" if smooth_normals else "|raw")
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
	for i in range(items.size()):
		var item := items[i]
		var m := item["mesh"] as Mesh
		var m_xf: Transform3D = item["xf"] as Transform3D
		var box := m_xf * m.get_aabb()
		total_aabb = box if i == 0 else total_aabb.merge(box)
		var mat := default_mat if force_default_mat else _resolve_surface_mat(str(item["name"]), default_mat)
		for s_idx in range(m.get_surface_count()):
			var surf_arr := m.surface_get_arrays(s_idx)
			var st := SurfaceTool.new()
			st.create_from_arrays(surf_arr)
			if smooth_normals:
				st.generate_normals()
			st.set_material(mat)
			st.commit(combined)

	scene_root.free()
	var info := {"mesh": combined, "aabb": total_aabb}
	_mesh_cache[cache_key] = info
	return info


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
		return 0.025
	var c := _sample_mask_pixel(lat_deg, lon_deg)
	if c.r < 0.45:
		return 0.0
	var inland_t := clampf((c.r - 0.48) * 4.5, 0.0, 1.0)
	return lerpf(0.004, 0.030, inland_t) + pow(clampf(c.g, 0.0, 1.0), 0.85) * 0.235


func _place_on_globe(lat_deg: float, lon_deg: float, radial_offset: float, scale_v: Vector3, yaw_deg: float = 0.0) -> Transform3D:
	var unit_n := GeographicLocator.lat_lon_to_vec3(lat_deg, lon_deg, 1.0).normalized()
	var rot_basis := GeographicLocator.get_tangent_basis(unit_n).rotated(unit_n, deg_to_rad(yaw_deg))
	var scaled_basis := rot_basis.scaled_local(scale_v)
	var pos := unit_n * (_planet_radius + radial_offset)
	return Transform3D(scaled_basis, pos)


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

	_init_materials()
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
	_build_desert_formations()
	_build_sailing_ships()
	_build_3d_cloud_puffs()


func _apply_style_to_landmark(node: Node, primary_mat: Material) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		var n_low := mi.name.to_lower()
		if n_low.contains("void") or n_low.contains("portal") or n_low.contains("flame") or n_low.contains("turquoise") or n_low.contains("banner") or n_low.contains("shield") or n_low.contains("water"):
			pass
		else:
			mi.material_override = _resolve_surface_mat(n_low, primary_mat)
	for ch in node.get_children():
		_apply_style_to_landmark(ch, primary_mat)


func _build_hero_landmarks() -> void:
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
		var terrain_alt := maxf(0.015, _sample_terrain_altitude(float(spec["lat"]), float(spec["lon"])))
		var radial_off := terrain_alt - 0.010 + base_sink

		var st_key: String = str(spec.get("style", "stone"))
		var primary_mat: Material = _mats.get(st_key, _mats["stone"]) as Material
		_apply_style_to_landmark(scene_root, primary_mat)

		scene_root.transform = _place_on_globe(float(spec["lat"]), float(spec["lon"]), radial_off, Vector3.ONE * norm_s, float(spec["yaw"]))
		_landmarks_root.add_child(scene_root)
		_landmark_count += 1


func _populate_multimesh_group(group_name: String, mesh: Mesh, xforms: Array[Transform3D], colors: Array[Color] = []) -> void:
	if mesh == null or xforms.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	if colors.size() == xforms.size():
		mm.use_colors = true
	mm.instance_count = xforms.size()
	mm.mesh = mesh
	for i in range(xforms.size()):
		mm.set_instance_transform(i, xforms[i])
		if colors.size() == xforms.size():
			mm.set_instance_color(i, colors[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = group_name
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(mmi)


func _build_mountain_ranges() -> void:
	var rock_m := _mats["mtn_rock"] as Material
	var m_paths := {
		"alpine": [DIORAMA_DIR + "globe_mtn_alpine_spire.glb", DIORAMA_DIR + "globe_mtn_ridge_massif.glb"],
		"ridge": [DIORAMA_DIR + "globe_mtn_ridge_massif.glb", DIORAMA_DIR + "globe_mtn_alpine_spire.glb"],
		"himalaya": [DIORAMA_DIR + "globe_mtn_himalaya_horn.glb", DIORAMA_DIR + "globe_mtn_alpine_spire.glb"],
		"highland": [DIORAMA_DIR + "globe_mtn_highland_crag.glb", DIORAMA_DIR + "globe_mtn_ridge_massif.glb"],
		"volcano": [DIORAMA_DIR + "globe_mtn_volcanic_peak.glb"],
	}
	var buckets := {}
	var infos := {}
	for arch in m_paths.keys():
		for p in m_paths[arch]:
			if not infos.has(p):
				infos[p] = _build_combined_mesh(p, rock_m)
			if not buckets.has(p):
				buckets[p] = [] as Array[Transform3D]

	for r_spec in MOUNTAIN_RANGES:
		var lat0 := float(r_spec[0])
		var lon0 := float(r_spec[1])
		var lat1 := float(r_spec[2])
		var lon1 := float(r_spec[3])
		var cnt := int(r_spec[4])
		var base_h := float(r_spec[5])
		var arch: String = str(r_spec[6])
		var options: Array = m_paths[arch]
		for i in range(cnt):
			var t := float(i) / maxf(1.0, float(cnt - 1))
			var lat := lerpf(lat0, lat1, t) + _rng.randf_range(-1.0, 1.0)
			var lon := lerpf(lon0, lon1, t) + _rng.randf_range(-1.2, 1.2)
			if _mask_img != null and _sample_mask_pixel(lat, lon).r < 0.50:
				continue
			var chosen_p: String = str(options[(i + _rng.randi_range(0, options.size() - 1)) % options.size()])
			var info: Dictionary = infos.get(chosen_p, {}) as Dictionary
			if info.is_empty():
				continue
			var aabb: AABB = info["aabb"] as AABB
			var raw_h := maxf(0.1, aabb.size.y)
			var bell := 0.72 + 0.48 * sin(t * PI)
			var peak_h := base_h * bell * _rng.randf_range(0.84, 1.16)
			var norm_s := peak_h / raw_h
			var xz_s := norm_s * _rng.randf_range(0.95, 1.25)
			var base_sink := -aabb.position.y * norm_s
			var t_alt := maxf(0.025, _sample_terrain_altitude(lat, lon))
			(buckets[chosen_p] as Array[Transform3D]).append(
				_place_on_globe(lat, lon, t_alt - 0.020 + base_sink, Vector3(xz_s, norm_s, xz_s), _rng.randf_range(0.0, 360.0))
			)

	var v_path: String = DIORAMA_DIR + "globe_mtn_volcanic_peak.glb"
	var v_info: Dictionary = infos.get(v_path, {}) as Dictionary
	if not v_info.is_empty():
		var v_aabb: AABB = v_info["aabb"] as AABB
		var v_rh := maxf(0.1, v_aabb.size.y)
		for vs in VOLCANO_SITES:
			var norm_s := float(vs[2]) / v_rh
			var t_alt := maxf(0.025, _sample_terrain_altitude(float(vs[0]), float(vs[1])))
			(buckets[v_path] as Array[Transform3D]).append(
				_place_on_globe(float(vs[0]), float(vs[1]), t_alt - 0.015 + (-v_aabb.position.y * norm_s), Vector3.ONE * norm_s, _rng.randf_range(0.0, 360.0))
			)

	var total_mtns := 0
	var b_idx := 0
	for p in buckets.keys():
		var xfs: Array[Transform3D] = buckets[p] as Array[Transform3D]
		var info: Dictionary = infos.get(p, {}) as Dictionary
		if not xfs.is_empty() and not info.is_empty():
			_populate_multimesh_group("MountainVariant_%d_MM" % b_idx, info["mesh"] as Mesh, xfs)
			total_mtns += xfs.size()
			b_idx += 1
	_mountain_count = total_mtns


func _build_continental_forests() -> void:
	var foliage_m := _mats["foliage"] as Material
	var grove_defs := {
		"broad_a": DIORAMA_DIR + "globe_forest_broadleaf_dense_a.glb",
		"broad_b": DIORAMA_DIR + "globe_forest_broadleaf_dense_b.glb",
		"pine_a": DIORAMA_DIR + "globe_forest_conifer_alpine_a.glb",
		"taiga_b": DIORAMA_DIR + "globe_forest_conifer_taiga_b.glb",
		"med": DIORAMA_DIR + "globe_forest_mediterranean_grove.glb",
		"palm": DIORAMA_DIR + "globe_forest_palm_oasis.glb",
	}
	var infos := {}
	var xfs_by_key := {}
	var cols_by_key := {}
	for k in grove_defs.keys():
		infos[k] = _build_combined_mesh(grove_defs[k], foliage_m)
		xfs_by_key[k] = [] as Array[Transform3D]
		cols_by_key[k] = [] as Array[Color]

	# Dense overlapping forest zones across Europe, Scandinavia, Eurasia & Americas
	# [clat, clon, rlat, rlon, count, kinds_arr, target_h]
	var zones := [
		# Dense Continuous Bohemian & Central European Forest Belts
		[49.7, 14.8, 1.4, 2.4, 58, ["broad_a", "broad_b", "pine_a"], 0.080], # Bohemia Ring (Sumava/Krusne/Vysocina)
		[48.2, 10.6, 1.5, 2.8, 52, ["pine_a", "broad_a", "broad_b"], 0.082], # Bavaria / Black Forest / Alpine Foothills
		[47.8, 21.8, 2.2, 3.8, 48, ["broad_b", "pine_a", "broad_a"], 0.078], # Carpathians & Hungary/Slovakia
		[51.4, 15.2, 2.2, 5.2, 56, ["broad_a", "broad_b", "pine_a"], 0.076], # Germany & Poland Woodlands
		[48.2, 3.8, 2.4, 4.2, 42, ["broad_a", "broad_b"], 0.074],           # France / Ardennes
		# Sweden, Norway & Finland — Strictly Inland Boreal Taiga
		[61.5, 16.5, 4.2, 6.0, 68, ["taiga_b", "pine_a"], 0.084],           # Dense Sweden & Norway Boreal Forest
		[63.2, 25.5, 3.0, 4.5, 38, ["taiga_b", "pine_a"], 0.080],           # Finland Lakelands Taiga
		# Northern Eurasia Taiga
		[57.5, 46.0, 4.8, 14.0, 48, ["taiga_b", "pine_a"], 0.080],
		# Mediterranean Italy & Greece Groves
		[42.4, 12.6, 1.9, 1.8, 24, ["med", "broad_a"], 0.070],
		[38.5, 22.4, 1.5, 1.8, 18, ["med"], 0.068],
		# Nile, Caribbean, Amazon & Great Lakes
		[28.2, 31.1, 2.8, 0.8, 26, ["palm"], 0.072],
		[19.2, -73.0, 2.8, 6.8, 26, ["palm"], 0.074],
		[-3.0, -60.0, 5.5, 10.0, 44, ["broad_b", "palm"], 0.082],
		[45.6, -84.0, 3.8, 7.5, 36, ["pine_a", "broad_a", "taiga_b"], 0.080],
	]

	for z in zones:
		var clat := float(z[0])
		var clon := float(z[1])
		var rlat := float(z[2])
		var rlon := float(z[3])
		var cnt := int(z[4])
		var kinds: Array = z[5] as Array
		var base_h := float(z[6])

		for i in range(cnt):
			var lat := clat
			var lon := clon
			var found_inland := false
			for _try in range(6):
				lat = clat + _rng.randf_range(-rlat, rlat)
				lon = clon + _rng.randf_range(-rlon, rlon)
				# Require r >= 0.58 so Baltic/Swedish fjords & coastlines remain crisp & tree-free
				if _mask_img == null or _sample_mask_pixel(lat, lon).r >= 0.58:
					found_inland = true
					break
			if not found_inland:
				continue

			var kind: String = str(kinds[(i + _rng.randi_range(0, kinds.size() - 1)) % kinds.size()])
			var info: Dictionary = infos.get(kind, {}) as Dictionary
			if info.is_empty():
				continue
			var aabb: AABB = info["aabb"] as AABB
			var raw_h := maxf(0.1, aabb.size.y)
			var h := base_h * _rng.randf_range(0.84, 1.20)
			var norm_s := h / raw_h
			var xz_s := norm_s * _rng.randf_range(1.12, 1.38) # Wide footprint overlaps neighboring groves
			var base_sink := -aabb.position.y * norm_s
			var t_alt := maxf(0.015, _sample_terrain_altitude(lat, lon))
			(xfs_by_key[kind] as Array[Transform3D]).append(
				_place_on_globe(lat, lon, t_alt - 0.010 + base_sink, Vector3(xz_s, norm_s, xz_s), _rng.randf_range(0.0, 360.0))
			)
			# Subtle organic seasonal canopy tint per grove
			var shade := Color(
				_rng.randf_range(0.82, 1.08),
				_rng.randf_range(0.88, 1.06),
				_rng.randf_range(0.76, 0.98)
			)
			(cols_by_key[kind] as Array[Color]).append(shade)

	var total_groves := 0
	for k in grove_defs.keys():
		var info: Dictionary = infos.get(k, {}) as Dictionary
		var xfs: Array[Transform3D] = xfs_by_key[k] as Array[Transform3D]
		var cols: Array[Color] = cols_by_key[k] as Array[Color]
		if not info.is_empty() and not xfs.is_empty():
			_populate_multimesh_group("ForestGrove_%s_MM" % k, info["mesh"] as Mesh, xfs, cols)
			total_groves += xfs.size()
	_tree_count = total_groves


func _build_desert_formations() -> void:
	var desert_m := _mats["desert"] as Material
	var d_defs := {
		"dune": DIORAMA_DIR + "globe_desert_dune_crescent.glb",
		"butte": DIORAMA_DIR + "globe_desert_canyon_butte.glb",
		"arch": DIORAMA_DIR + "globe_desert_rock_arch.glb",
		"oasis": DIORAMA_DIR + "globe_desert_oasis_palms.glb",
	}
	var infos := {}
	var xfs_by_k := {}
	for k in d_defs.keys():
		infos[k] = _build_combined_mesh(d_defs[k], desert_m)
		xfs_by_k[k] = [] as Array[Transform3D]

	var desert_boxes := [
		[22.5, 14.0, 7.2, 17.5, 42, ["dune", "dune", "butte", "arch", "oasis"]], # Sahara
		[24.0, 44.0, 5.0, 8.0, 18, ["dune", "butte", "arch"]],                  # Arabian Desert
		[35.5, -109.0, 3.8, 5.2, 14, ["butte", "arch"]],                        # Sonoran / Southwest US
	]
	for b in desert_boxes:
		var kinds: Array = b[5] as Array
		for i in range(int(b[4])):
			var lat := float(b[0])
			var lon := float(b[1])
			var found_inland := false
			for _try in range(6):
				lat = float(b[0]) + _rng.randf_range(-float(b[2]), float(b[2]))
				lon = float(b[1]) + _rng.randf_range(-float(b[3]), float(b[3]))
				if _mask_img == null or _sample_mask_pixel(lat, lon).r >= 0.56:
					found_inland = true
					break
			if not found_inland:
				continue
			var k: String = str(kinds[i % kinds.size()])
			var info: Dictionary = infos.get(k, {}) as Dictionary
			if info.is_empty():
				continue
			var aabb: AABB = info["aabb"] as AABB
			var raw_h := maxf(0.1, aabb.size.y)
			var norm_s := _rng.randf_range(0.042, 0.068) / raw_h
			var base_sink := -aabb.position.y * norm_s * 0.78
			var t_alt := maxf(0.020, _sample_terrain_altitude(lat, lon))
			(xfs_by_k[k] as Array[Transform3D]).append(
				_place_on_globe(lat, lon, t_alt - 0.014 + base_sink, Vector3(norm_s * 1.30, norm_s * 0.78, norm_s * 1.30), _rng.randf_range(0.0, 360.0))
			)

	var total_deserts := 0
	for k in d_defs.keys():
		var info: Dictionary = infos.get(k, {}) as Dictionary
		var xfs: Array[Transform3D] = xfs_by_k[k] as Array[Transform3D]
		if not info.is_empty() and not xfs.is_empty():
			_populate_multimesh_group("DesertForm_%s_MM" % k, info["mesh"] as Mesh, xfs)
			total_deserts += xfs.size()
	_mesa_count = total_deserts


func _build_sailing_ships() -> void:
	var wood_m := _mats["trunk"] as Material
	for i in range(SHIP_LANES.size()):
		var lane = SHIP_LANES[i]
		var kind: String = str(lane[6])
		var path := DIORAMA_DIR + ("globe_ship_galley.glb" if kind == "galley" else "globe_ship_caravel.glb")
		var ship := _instantiate_glb_root(path)
		if ship == null:
			continue
		var items: Array[Dictionary] = []
		for ch in ship.get_children():
			_collect_meshes(ch, Transform3D.IDENTITY, items)
		var total_aabb := AABB()
		for j in range(items.size()):
			var box: AABB = (items[j]["xf"] as Transform3D) * (items[j]["mesh"] as Mesh).get_aabb()
			total_aabb = box if j == 0 else total_aabb.merge(box)
		var norm_s := 0.065 / maxf(0.1, total_aabb.size.y)
		_apply_style_to_landmark(ship, wood_m)
		ship.name = "SailingVessel_%d" % i
		_ships_root.add_child(ship)
		_ships.append({
			"node": ship,
			"scale": norm_s,
			"base_sink": -total_aabb.position.y * norm_s,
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
	cloud_mat.albedo_color = Color(0.98, 0.95, 0.89, 0.64)
	cloud_mat.roughness = 0.96
	cloud_mat.metallic = 0.0
	cloud_mat.emission_enabled = true
	cloud_mat.emission = Color(0.96, 0.92, 0.84)
	cloud_mat.emission_energy_multiplier = 0.24

	var total_clouds := 0
	var per_variant := 16
	for v_idx in range(BLENDER_CLOUD_PATHS.size()):
		var c_path := BLENDER_CLOUD_PATHS[v_idx]
		var c_info := _build_combined_mesh(c_path, cloud_mat, true, true)
		if c_info.is_empty():
			continue
		var c_mesh := c_info["mesh"] as Mesh
		var c_aabb: AABB = c_info["aabb"] as AABB
		var raw_span := maxf(0.1, maxf(c_aabb.size.x, c_aabb.size.z))

		var xforms: Array[Transform3D] = []
		for _i in range(per_variant):
			var lat := 0.0
			var lon := 0.0
			for _try in range(6):
				lat = _rng.randf_range(-56.0, 56.0)
				lon = _rng.randf_range(-180.0, 180.0)
				# Keep primary European/Mediterranean/Egypt hero landmarks unobstructed
				var d_boh := Vector2(lat - 50.1, lon - 14.4).length()
				var d_rom := Vector2(lat - 41.9, lon - 12.5).length()
				var d_egy := Vector2(lat - 26.8, lon - 30.8).length()
				if d_boh > 8.0 and d_rom > 7.0 and d_egy > 8.0:
					break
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
		var sc: float = float(s.get("scale", 0.05))
		var bs: float = float(s.get("base_sink", 0.0))
		if is_instance_valid(ship_node):
			var b := Basis(-right_vec, n_pos, -fwd_vec).orthonormalized().scaled_local(Vector3.ONE * sc)
			ship_node.transform = Transform3D(b, n_pos * (_planet_radius - 0.002 + bs))


func get_diorama_telemetry() -> Dictionary:
	return {
		"landmarks": _landmark_count,
		"mountains": _mountain_count,
		"trees": _tree_count,
		"mesas": _mesa_count,
		"ships": _ship_count,
		"cloud_puffs_3d": _cloud_puff_count,
	}
