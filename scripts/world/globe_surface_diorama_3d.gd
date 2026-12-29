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
const VOLUMETRIC_CLOUD_SHADER := preload("res://shaders/globe_volumetric_cloud.gdshader")

const KREA_FOLIAGE_TEX := "res://assets/maps/krea_planet/krea_prop_foliage_canopy.png"
const KREA_ROCK_TEX := "res://assets/maps/krea_planet/krea_prop_alpine_rock.png"
const KREA_SHIP_TEX := "res://assets/maps/krea_planet/krea_prop_galleon_wood.png"
const KREA_TERRACOTTA_TEX := "res://assets/maps/krea_planet/krea_prop_terracotta_masonry.png"
const KREA_MOUNTAINS_TEX := "res://assets/maps/krea_planet/krea_biome_mountains_alps.png"
const KREA_DESERT_TEX := "res://assets/maps/krea_planet/krea_biome_desert_sahara.png"
const KREA_DETAIL_NORM_TEX := "res://assets/maps/krea_planet/krea_terrain_detail_normal.png"
const EGYPT_LIMESTONE_ALB_TEX := "res://assets/textures/regional_env/egypt_limestone_blocks_albedo.png"
const EGYPT_LIMESTONE_NRM_TEX := "res://assets/textures/regional_env/egypt_limestone_blocks_normal.png"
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
	# Ancient Egypt: Hero Great Pyramid built procedurally in _build_egypt_orbital_dunes_and_oases(); Karnak & Alexandria placed cleanly along the Nile
	{"path": DIORAMA_DIR + "globe_landmark_karnak_temple.glb", "lat": 25.40, "lon": 32.55, "h": 0.28, "yaw": -15.0, "tint": Color(0.98, 0.90, 0.74), "style": "limestone_egypt", "sink": 0.04},
	{"path": DIORAMA_DIR + "globe_landmark_alexandria_lighthouse.glb", "lat": 31.20, "lon": 29.85, "h": 0.44, "yaw": 10.0, "tint": Color(0.98, 0.92, 0.78), "style": "limestone_egypt", "sink": 0.03},
	# Italy, Rome & Greece (strictly inland, compact proportions matching Italian peninsula)
	{"path": DIORAMA_DIR + "globe_landmark_colosseum.glb", "lat": 41.90, "lon": 12.55, "h": 0.40, "yaw": 15.0, "tint": Color(0.95, 0.89, 0.80), "style": "terracotta", "sink": 0.03},
	{"path": DIORAMA_DIR + "globe_landmark_rome_villa.glb", "lat": 43.35, "lon": 11.75, "h": 0.24, "yaw": 35.0, "tint": Color(0.94, 0.86, 0.76), "style": "terracotta", "sink": 0.03},
	{"path": DIORAMA_DIR + "globe_landmark_acropolis.glb", "lat": 38.25, "lon": 23.05, "h": 0.34, "yaw": 22.0, "tint": Color(0.96, 0.92, 0.84), "style": "marble", "sink": 0.03},
	{"path": DIORAMA_DIR + "globe_landmark_minaret_citadel.glb", "lat": 41.05, "lon": 28.95, "h": 0.44, "yaw": 15.0, "tint": Color(0.95, 0.88, 0.74), "style": "stone", "sink": 0.03},
	# Central & Western Europe (Cleanly spaced across 5x enlarged continent)
	{"path": DIORAMA_DIR + "globe_landmark_gothic_cathedral.glb", "lat": 50.10, "lon": 14.42, "h": 0.52, "yaw": 12.0, "tint": Color(0.92, 0.88, 0.82), "style": "stone", "sink": 0.03},
	{"path": DIORAMA_DIR + "globe_landmark_walled_town.glb", "lat": 49.45, "lon": 16.45, "h": 0.40, "yaw": -20.0, "tint": Color(0.94, 0.86, 0.78), "style": "terracotta", "sink": 0.03},
	{"path": DIORAMA_DIR + "globe_landmark_medieval_castle.glb", "lat": 48.35, "lon": 15.80, "h": 0.48, "yaw": -28.0, "tint": Color(0.88, 0.84, 0.78), "style": "stone", "sink": 0.03},
	{"path": DIORAMA_DIR + "globe_landmark_gothic_cathedral.glb", "lat": 48.85, "lon": 2.35, "h": 0.48, "yaw": 30.0, "tint": Color(0.92, 0.88, 0.82), "style": "stone", "sink": 0.03},
	{"path": DIORAMA_DIR + "globe_landmark_walled_town.glb", "lat": 49.45, "lon": 10.95, "h": 0.38, "yaw": 40.0, "tint": Color(0.94, 0.86, 0.78), "style": "terracotta", "sink": 0.03},
	{"path": DIORAMA_DIR + "globe_landmark_walled_town.glb", "lat": 50.10, "lon": 19.95, "h": 0.38, "yaw": -15.0, "tint": Color(0.92, 0.86, 0.78), "style": "terracotta", "sink": 0.03},
	{"path": DIORAMA_DIR + "globe_landmark_watchtower_fortress.glb", "lat": 47.50, "lon": 19.10, "h": 0.42, "yaw": 18.0, "tint": Color(0.90, 0.86, 0.78), "style": "stone", "sink": 0.03},
	{"path": DIORAMA_DIR + "globe_landmark_watchtower_fortress.glb", "lat": 50.45, "lon": 30.52, "h": 0.44, "yaw": -32.0, "tint": Color(0.90, 0.86, 0.78), "style": "stone", "sink": 0.03},
	{"path": DIORAMA_DIR + "globe_landmark_windmill_hamlet.glb", "lat": 52.35, "lon": 5.15, "h": 0.40, "yaw": 24.0, "tint": Color(0.94, 0.88, 0.78), "style": "terracotta", "sink": 0.03},
	{"path": DIORAMA_DIR + "globe_landmark_medieval_bridge.glb", "lat": 51.50, "lon": -0.15, "h": 0.36, "yaw": 55.0, "tint": Color(0.88, 0.84, 0.78), "style": "stone", "sink": 0.03},
	{"path": DIORAMA_DIR + "globe_landmark_gothic_cathedral.glb", "lat": 40.42, "lon": -3.70, "h": 0.46, "yaw": 15.0, "tint": Color(0.92, 0.88, 0.80), "style": "stone", "sink": 0.03},
	# Scandinavia (Strictly Inland Sweden & Norway)
	{"path": DIORAMA_DIR + "globe_landmark_viking_stave.glb", "lat": 59.85, "lon": 16.50, "h": 0.44, "yaw": 18.0, "tint": Color(0.90, 0.82, 0.70), "style": "wood", "sink": 0.03},
	{"path": DIORAMA_DIR + "globe_landmark_viking_stave.glb", "lat": 61.35, "lon": 9.45, "h": 0.42, "yaw": -28.0, "tint": Color(0.90, 0.82, 0.70), "style": "wood", "sink": 0.03},
	# Caribbean Sea & 1920s America
	{"path": DIORAMA_DIR + "globe_landmark_pirate_fort.glb", "lat": 18.60, "lon": -72.30, "h": 0.46, "yaw": 15.0, "tint": Color(0.88, 0.80, 0.68), "style": "stone", "sink": 0.03},
	{"path": DIORAMA_DIR + "globe_landmark_pirate_harbor.glb", "lat": 23.05, "lon": -82.10, "h": 0.38, "yaw": -35.0, "tint": Color(0.88, 0.76, 0.62), "style": "wood", "sink": 0.03},
	{"path": DIORAMA_DIR + "globe_landmark_chicago_tower.glb", "lat": 41.90, "lon": -87.90, "h": 0.56, "yaw": 0.0, "tint": Color(0.80, 0.78, 0.76), "style": "stone", "sink": 0.03},
	{"path": DIORAMA_DIR + "globe_landmark_chicago_tower.glb", "lat": 41.45, "lon": -88.45, "h": 0.46, "yaw": 25.0, "tint": Color(0.78, 0.76, 0.74), "style": "stone", "sink": 0.03},
]

# Mountain range spines: [lat0, lon0, lat1, lon1, count, height_scale, archetype]
const MOUNTAIN_RANGES: Array = [
	[44.4, 7.0, 47.2, 15.2, 22, 0.32, "alpine"],    # Alps
	[49.2, 18.8, 45.4, 25.6, 16, 0.30, "ridge"],     # Carpathians
	[42.9, -1.8, 42.4, 3.0, 8, 0.28, "highland"],    # Pyrenees
	[31.0, -8.5, 36.2, 6.2, 16, 0.30, "highland"],   # Atlas Mountains
	[22.6, 4.2, 24.8, 8.2, 8, 0.25, "highland"],     # Hoggar (Ahaggar) Mountains, Sahara
	[19.4, 16.0, 21.6, 19.4, 8, 0.27, "highland"],   # Tibesti Mountains, Sahara
	[43.4, 40.0, 40.8, 48.5, 12, 0.33, "alpine"],    # Caucasus
	[7.0, 36.5, 13.5, 39.8, 10, 0.30, "highland"],   # Ethiopian Highlands
	[-30.5, 28.0, -25.2, 30.8, 10, 0.28, "ridge"],   # Drakensberg Mountains, Southern Africa
	[28.0, 76.0, 35.5, 95.0, 26, 0.42, "himalaya"],  # Himalayas & Tibetan Plateau
	[52.0, 58.0, 66.0, 61.0, 14, 0.27, "highland"],  # Urals
	[36.0, -112.0, 58.0, -126.0, 18, 0.34, "ridge"], # Rockies
	[-36.0, -70.0, -4.0, -76.0, 18, 0.36, "himalaya"], # Andes
	[60.2, 6.5, 68.0, 16.5, 12, 0.27, "highland"],   # Scandinavian Kjolen Range
]

const VOLCANO_SITES: Array = [
	[40.8, 14.4, 0.32],   # Vesuvius
	[37.7, 15.0, 0.34],   # Mount Etna
	[-3.1, 37.3, 0.38],   # Kilimanjaro
	[35.3, 138.7, 0.36],  # Mount Fuji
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

var _planet_radius: float = 27.0
var _rng := RandomNumberGenerator.new()

var _landmarks_root: Node3D
var _ships_root: Node3D
var _closeup_root: Node3D
var _cloud_mms: Array[MultiMeshInstance3D] = []
var _closeup_batches: Array[Dictionary] = []
var _closeup_bloom: float = 0.0
var _closeup_applied_bloom: float = -1.0
var _closeup_count: int = 0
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
var _unlocked_regions: Dictionary = {"antika": true}
var _cloud_unlock_sig: String = ""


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


func _make_krea_mat(tex_path: String, tint: Color, roughness: float = 0.86, emission_boost: float = 0.08, vertex_tinted: bool = false, norm_path: String = "", norm_scale: float = 0.65, uv_scale: float = 3.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	if tex_path != "":
		var tex := _acquire_krea_tex(tex_path)
		if tex != null:
			mat.albedo_texture = tex
	if norm_path != "":
		var ntex := _acquire_krea_tex(norm_path)
		if ntex != null:
			mat.normal_enabled = true
			mat.normal_texture = ntex
			mat.normal_scale = norm_scale
	mat.uv1_scale = Vector3(uv_scale, uv_scale, uv_scale)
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
	_mats["foliage"] = _make_krea_mat(KREA_FOLIAGE_TEX, Color(0.92, 0.98, 0.82), 0.84, 0.12, true, KREA_DETAIL_NORM_TEX, 0.48, 2.4)
	_mats["conifer"] = _make_krea_mat(KREA_FOLIAGE_TEX, Color(0.76, 0.90, 0.74), 0.86, 0.10, true, KREA_DETAIL_NORM_TEX, 0.48, 2.4)
	_mats["palm"] = _make_krea_mat(KREA_FOLIAGE_TEX, Color(0.88, 0.98, 0.68), 0.82, 0.12, true, KREA_DETAIL_NORM_TEX, 0.45, 2.4)
	_mats["trunk"] = _make_krea_mat(KREA_SHIP_TEX, Color(0.74, 0.60, 0.44), 0.90, 0.06, false, KREA_DETAIL_NORM_TEX, 0.50, 2.2)
	_mats["mtn_rock"] = _make_krea_mat(KREA_MOUNTAINS_TEX, Color(0.86, 0.82, 0.79), 0.90, 0.10, false, KREA_DETAIL_NORM_TEX, 0.88, 3.2)
	_mats["mtn_snow"] = _make_krea_mat(KREA_MOUNTAINS_TEX, Color(0.95, 0.97, 1.0), 0.80, 0.24, false, KREA_DETAIL_NORM_TEX, 0.38, 2.6)
	_mats["stone"] = _make_krea_mat(KREA_ROCK_TEX, Color(0.72, 0.67, 0.60), 0.92, 0.08, false, KREA_DETAIL_NORM_TEX, 0.68, 3.0)
	_mats["terracotta"] = _make_krea_mat(KREA_TERRACOTTA_TEX, Color(0.74, 0.65, 0.54), 0.90, 0.09, false, KREA_DETAIL_NORM_TEX, 0.62, 3.0)
	_mats["desert"] = _make_krea_mat(KREA_DESERT_TEX, Color(0.88, 0.78, 0.58), 0.92, 0.10, false, KREA_DETAIL_NORM_TEX, 0.56, 2.8)
	_mats["sand_pale"] = _make_krea_mat(KREA_DESERT_TEX, Color(0.88, 0.80, 0.62), 0.92, 0.10, false, KREA_DETAIL_NORM_TEX, 0.52, 2.8)
	_mats["sandstone_red"] = _make_krea_mat(KREA_TERRACOTTA_TEX, Color(0.76, 0.42, 0.26), 0.90, 0.10, false, KREA_DETAIL_NORM_TEX, 0.74, 3.0)
	_mats["limestone_egypt"] = _make_krea_mat(EGYPT_LIMESTONE_ALB_TEX, Color(0.78, 0.70, 0.56), 0.88, 0.12, false, EGYPT_LIMESTONE_NRM_TEX, 0.74, 3.4)
	_mats["marble"] = _make_krea_mat(KREA_ROCK_TEX, Color(0.80, 0.76, 0.68), 0.84, 0.10, false, KREA_DETAIL_NORM_TEX, 0.50, 3.0)
	_mats["slate"] = _make_krea_mat(KREA_ROCK_TEX, Color(0.30, 0.35, 0.44), 0.76, 0.08, false, KREA_DETAIL_NORM_TEX, 0.55, 3.2)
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
	if n.contains("sandpale") or n.contains("dune"):
		return _mats["sand_pale"]
	if n.contains("sandstone") or n.contains("butte") or n.contains("arch") or n.contains("strata"):
		return _mats["sandstone_red"]
	if n.contains("limestone") or n.contains("pyramid") or n.contains("sphinx") or n.contains("temple") or n.contains("pylon"):
		return _mats["limestone_egypt"]
	if n.contains("desert") or n.contains("sand") or n.contains("mesa") or n.contains("talus"):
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
	var above_aabb := AABB()
	var has_above := false
	for i in range(items.size()):
		var item := items[i]
		var m := item["mesh"] as Mesh
		var m_xf: Transform3D = item["xf"] as Transform3D
		var box := m_xf * m.get_aabb()
		total_aabb = box if i == 0 else total_aabb.merge(box)
		var nm_low := str(item["name"]).to_lower()
		if not nm_low.begins_with("plinth_") and not nm_low.begins_with("foundation_"):
			above_aabb = box if not has_above else above_aabb.merge(box)
			has_above = true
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
	var info := {"mesh": combined, "aabb": above_aabb if has_above else total_aabb}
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


static func _geo_stylize(geo_lat: float, geo_lon: float) -> Vector2:
	return GeographicLocator.stylize_lat_lon(geo_lat, geo_lon)


static func _geo_angular_dist_deg(a: Vector2, b: Vector2) -> float:
	var lat1 := deg_to_rad(clampf(a.x, -90.0, 90.0))
	var lat2 := deg_to_rad(clampf(b.x, -90.0, 90.0))
	var dlon := deg_to_rad(b.y - a.y)
	var cos_ang := clampf(sin(lat1) * sin(lat2) + cos(lat1) * cos(lat2) * cos(dlon), -1.0, 1.0)
	return rad_to_deg(acos(cos_ang))


func _sample_mask_pixel(geo_lat: float, geo_lon: float) -> Color:
	if _mask_img == null or _mask_w <= 0 or _mask_h <= 0:
		return Color(1.0, 0.0, 0.0, 0.0)
	var w_ll := _geo_stylize(geo_lat, geo_lon)
	var u := fposmod((w_ll.y + 180.0) / 360.0, 1.0)
	var v := clampf((90.0 - w_ll.x) / 180.0, 0.002, 0.998)
	var px := clampi(int(round(u * float(_mask_w - 1))), 0, _mask_w - 1)
	var py := clampi(int(round(v * float(_mask_h - 1))), 0, _mask_h - 1)
	return _mask_img.get_pixel(px, py)


static func _smoothstep(edge0: float, edge1: float, x: float) -> float:
	var t := clampf((x - edge0) / maxf(1e-5, edge1 - edge0), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


func _sample_terrain_altitude(lat_deg: float, lon_deg: float) -> float:
	if _mask_img == null:
		return 0.08
	var c := _sample_mask_pixel(lat_deg, lon_deg)
	var skirt := lerpf(-0.095, 0.0, _smoothstep(0.32, 0.50, c.r))
	var inland := _smoothstep(0.50, 0.70, c.r) * 0.095
	var mtn := pow(clampf(c.g, 0.0, 1.0), 0.85) * 0.720 * _smoothstep(0.54, 0.72, c.r)
	return skirt + inland + mtn


func _sample_footprint_altitude(lat_deg: float, lon_deg: float, footprint_deg: float = 0.40) -> Dictionary:
	var h_center := _sample_terrain_altitude(lat_deg, lon_deg)
	var min_h := h_center
	var max_h := h_center
	var sum_h := h_center
	var all_land := (_mask_img == null) or (_sample_mask_pixel(lat_deg, lon_deg).r >= 0.50)
	var cos_lat := maxf(0.28, cos(deg_to_rad(lat_deg)))
	var lon_step := footprint_deg / cos_lat
	for k in range(8):
		var ang := float(k) * TAU / 8.0
		var s_lat := lat_deg + sin(ang) * footprint_deg
		var s_lon := lon_deg + cos(ang) * lon_step
		var sh := _sample_terrain_altitude(s_lat, s_lon)
		min_h = minf(min_h, sh)
		max_h = maxf(max_h, sh)
		sum_h += sh
		if _mask_img != null and _sample_mask_pixel(s_lat, s_lon).r < 0.48:
			all_land = false
	return {
		"min_h": min_h,
		"max_h": max_h,
		"avg_h": sum_h / 9.0,
		"slope": max_h - min_h,
		"all_land": all_land,
	}


func _is_near_landmark(lat_deg: float, lon_deg: float, min_deg: float = 1.45) -> bool:
	for sp in LANDMARK_SPECS:
		var d_lat: float = absf(lat_deg - float(sp["lat"]))
		var d_lon: float = absf(wrapf(lon_deg - float(sp["lon"]), -180.0, 180.0))
		if d_lat < min_deg and d_lon < (min_deg * 1.25):
			return true
	return false


func _place_on_globe(lat_deg: float, lon_deg: float, radial_offset: float, scale_v: Vector3, yaw_deg: float = 0.0) -> Transform3D:
	var unit_n := GeographicLocator.lat_lon_to_vec3(lat_deg, lon_deg, 1.0).normalized()
	var rot_basis := GeographicLocator.get_tangent_basis(unit_n).rotated(unit_n, deg_to_rad(yaw_deg))
	var scaled_basis := rot_basis.scaled_local(scale_v)
	var pos := unit_n * (_planet_radius + radial_offset)
	return Transform3D(scaled_basis, pos)


func setup(planet_radius: float = 27.0) -> void:
	_planet_radius = maxf(1.0, planet_radius)
	_rng.seed = 1492

	for ch in get_children():
		ch.queue_free()
	_ships.clear()
	_cloud_mms.clear()
	_closeup_batches.clear()
	_closeup_bloom = 0.0
	_closeup_applied_bloom = -1.0
	_closeup_count = 0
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

	_closeup_root = Node3D.new()
	_closeup_root.name = "ZoomCloseupDetails3D"
	_closeup_root.visible = false
	add_child(_closeup_root)

	_build_hero_landmarks()
	_build_mountain_ranges()
	_build_continental_forests()
	_build_desert_formations()
	_build_egypt_orbital_dunes_and_oases()
	_build_sailing_ships()
	_build_3d_cloud_puffs()
	_build_closeup_details()


func _apply_style_to_landmark(node: Node, primary_mat: Material, preserve_native_mats: bool = false, native_tint: Color = Color.WHITE) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if preserve_native_mats:
			if mi.mesh != null:
				for s_idx in range(mi.mesh.get_surface_count()):
					var surf_mat := mi.mesh.surface_get_material(s_idx)
					if surf_mat is StandardMaterial3D:
						var sm := (surf_mat as StandardMaterial3D).duplicate() as StandardMaterial3D
						sm.metallic = clampf(sm.metallic, 0.0, 0.06)
						sm.roughness = maxf(sm.roughness, 0.78)
						sm.albedo_color = sm.albedo_color * native_tint
						if sm.normal_texture == null:
							var dn := _acquire_krea_tex(KREA_DETAIL_NORM_TEX)
							if dn != null:
								sm.normal_enabled = true
								sm.normal_texture = dn
								sm.normal_scale = 0.42
						mi.set_surface_override_material(s_idx, sm)
		else:
			var n_low := mi.name.to_lower()
			if n_low.contains("void") or n_low.contains("portal") or n_low.contains("flame") or n_low.contains("turquoise") or n_low.contains("banner") or n_low.contains("shield") or n_low.contains("water"):
				pass
			else:
				mi.material_override = _resolve_surface_mat(n_low, primary_mat)
	for ch in node.get_children():
		_apply_style_to_landmark(ch, primary_mat, preserve_native_mats, native_tint)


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
		var above_aabb := AABB()
		var has_above := false
		for i in range(items.size()):
			var box: AABB = (items[i]["xf"] as Transform3D) * (items[i]["mesh"] as Mesh).get_aabb()
			total_aabb = box if i == 0 else total_aabb.merge(box)
			var nm_low := str(items[i]["name"]).to_lower()
			if not nm_low.begins_with("plinth_") and not nm_low.begins_with("foundation_"):
				above_aabb = box if not has_above else above_aabb.merge(box)
				has_above = true

		var ref_aabb := above_aabb if has_above else total_aabb
		var raw_h := maxf(0.1, ref_aabb.size.y)
		var norm_s := float(spec["h"]) / raw_h
		var base_sink := -ref_aabb.position.y * norm_s
		var fp := _sample_footprint_altitude(float(spec["lat"]), float(spec["lon"]), 0.42)
		var terrain_alt := maxf(0.01, float(fp["min_h"]))
		var extra_sink := float(spec.get("sink", 0.03))
		var radial_off := terrain_alt - extra_sink + base_sink

		var st_key: String = str(spec.get("style", "stone"))
		var primary_mat: Material = _mats.get(st_key, _mats["stone"]) as Material
		var preserve_native: bool = bool(spec.get("native_mats", false))
		var native_tint: Color = spec.get("tint", Color.WHITE) as Color
		_apply_style_to_landmark(scene_root, primary_mat, preserve_native, native_tint)

		if bool(spec.get("add_plinth", false)):
			var plinth_m := CylinderMesh.new()
			plinth_m.top_radius = maxf(ref_aabb.size.x, ref_aabb.size.z) * 0.56
			plinth_m.bottom_radius = plinth_m.top_radius * 1.24
			plinth_m.height = raw_h * 0.65
			plinth_m.radial_segments = 8
			var pm_inst := MeshInstance3D.new()
			pm_inst.name = "Plinth_AutoBedrock"
			pm_inst.mesh = plinth_m
			pm_inst.material_override = primary_mat
			pm_inst.position = Vector3(ref_aabb.get_center().x, ref_aabb.position.y - plinth_m.height * 0.42, ref_aabb.get_center().z)
			scene_root.add_child(pm_inst)

		scene_root.transform = _place_on_globe(float(spec["lat"]), float(spec["lon"]), radial_off, Vector3.ONE * norm_s, float(spec["yaw"]))
		_landmarks_root.add_child(scene_root)
		_landmark_count += 1


func _populate_multimesh_group(group_name: String, mesh: Mesh, xforms: Array[Transform3D], colors: Array[Color] = [], cast_shadows: bool = true) -> void:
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
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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
			var xz_s := norm_s * _rng.randf_range(1.12, 1.42)
			var base_sink := -aabb.position.y * norm_s * 0.55
			var t_alt := maxf(0.08, _sample_terrain_altitude(lat, lon))
			if _is_near_landmark(lat, lon, 1.35):
				continue
			(buckets[chosen_p] as Array[Transform3D]).append(
				_place_on_globe(lat, lon, t_alt - 0.085 + base_sink, Vector3(xz_s, norm_s, xz_s), _rng.randf_range(0.0, 360.0))
			)

	var v_path: String = DIORAMA_DIR + "globe_mtn_volcanic_peak.glb"
	var v_info: Dictionary = infos.get(v_path, {}) as Dictionary
	if not v_info.is_empty():
		var v_aabb: AABB = v_info["aabb"] as AABB
		var v_rh := maxf(0.1, v_aabb.size.y)
		for vs in VOLCANO_SITES:
			var norm_s := float(vs[2]) / v_rh
			var t_alt := maxf(0.08, _sample_terrain_altitude(float(vs[0]), float(vs[1])))
			(buckets[v_path] as Array[Transform3D]).append(
				_place_on_globe(float(vs[0]), float(vs[1]), t_alt - 0.075 + (-v_aabb.position.y * norm_s * 0.55), Vector3.ONE * norm_s, _rng.randf_range(0.0, 360.0))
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

	# Spacious, natural forest regions scaled cleanly to 5x massive planet (zero landmark smothering)
	# [clat, clon, rlat, rlon, count, kinds_arr, target_h]
	var zones := [
		# Central European Woodlands (Bohemia / Bavaria / Carpathians / Poland)
		[49.8, 14.8, 1.6, 2.8, 42, ["broad_a", "broad_b", "pine_a"], 0.175], # Bohemia Ring
		[48.2, 10.6, 1.6, 3.0, 38, ["pine_a", "broad_a", "broad_b"], 0.180], # Bavaria / Black Forest
		[47.8, 22.0, 2.3, 4.0, 38, ["broad_b", "pine_a", "broad_a"], 0.172], # Carpathians
		[51.8, 16.0, 2.2, 5.4, 42, ["broad_a", "broad_b", "pine_a"], 0.168], # Germany / Poland Plains
		[48.0, 3.8, 2.4, 4.2, 34, ["broad_a", "broad_b"], 0.165],            # France / Ardennes
		# Prehistoric Ukraine Dense Woodland Borders (naturally framing Desna Mammoth Steppe)
		[52.6, 30.8, 1.9, 3.8, 48, ["pine_a", "taiga_b", "broad_a"], 0.182], # Northern Polesia / Desna Pines
		[50.4, 26.2, 2.1, 2.8, 42, ["broad_a", "broad_b", "pine_a"], 0.176], # Western Volhynia Forests
		[51.4, 36.2, 2.4, 3.6, 44, ["taiga_b", "pine_a", "broad_b"], 0.178], # Eastern Steppe Fringe
		[48.0, 29.4, 1.8, 3.2, 36, ["broad_b", "broad_a", "pine_a"], 0.168], # Southern Riverine Woods
		# Sweden, Norway & Finland — Inland Boreal Taiga
		[61.6, 16.4, 4.2, 5.8, 52, ["taiga_b", "pine_a"], 0.185],            # Scandinavia Boreal Forest
		[63.2, 25.5, 3.0, 4.5, 32, ["taiga_b", "pine_a"], 0.180],            # Finland Lakelands Taiga
		# Northern Eurasia Taiga
		[57.5, 46.0, 4.8, 14.0, 44, ["taiga_b", "pine_a"], 0.180],
		# Mediterranean Italy & Greece Groves
		[42.4, 12.6, 1.8, 1.6, 18, ["med", "broad_a"], 0.155],
		[38.5, 22.4, 1.5, 1.8, 14, ["med"], 0.150],
		# Nile Delta & River Palms + Caribbean, Amazon & Great Lakes
		[28.2, 31.3, 2.8, 0.7, 24, ["palm"], 0.165],
		[19.2, -73.0, 2.8, 6.8, 24, ["palm"], 0.168],
		[-3.0, -60.0, 5.5, 10.0, 42, ["broad_b", "palm"], 0.185],
		[45.6, -84.0, 3.8, 7.5, 34, ["pine_a", "broad_a", "taiga_b"], 0.180],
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
				if (_mask_img == null or _sample_mask_pixel(lat, lon).r >= 0.58) and not _is_near_landmark(lat, lon, 1.45):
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
			var h := base_h * _rng.randf_range(0.84, 1.18)
			var norm_s := h / raw_h
			var xz_s := norm_s * _rng.randf_range(0.95, 1.18)
			var base_sink := -aabb.position.y * norm_s
			var t_alt := maxf(0.05, _sample_terrain_altitude(lat, lon))
			(xfs_by_key[kind] as Array[Transform3D]).append(
				_place_on_globe(lat, lon, t_alt - 0.035 + base_sink, Vector3(xz_s, norm_s, xz_s), _rng.randf_range(0.0, 360.0))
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
			_populate_multimesh_group("ForestGrove_%s_MM" % k, info["mesh"] as Mesh, xfs, cols, false)
			total_groves += xfs.size()
	_tree_count = total_groves


func _build_desert_formations() -> void:
	var desert_m := _mats["sand_pale"] as Material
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
		[24.0, 44.0, 5.0, 8.0, 14, ["dune", "butte", "arch"]],                  # Arabian Desert
		[35.5, -109.0, 3.8, 5.2, 12, ["butte", "arch"]],                        # Sonoran / Southwest US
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
				if lat >= 22.0 and lat <= 32.0 and lon >= 22.0 and lon <= 35.5:
					continue
				if (_mask_img == null or _sample_mask_pixel(lat, lon).r >= 0.56) and not _is_near_landmark(lat, lon, 1.50):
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
			var norm_s := _rng.randf_range(0.17, 0.27) / raw_h
			var base_sink := -aabb.position.y * norm_s * 0.60
			var t_alt := maxf(0.06, _sample_terrain_altitude(lat, lon))
			(xfs_by_k[k] as Array[Transform3D]).append(
				_place_on_globe(lat, lon, t_alt - 0.065 + base_sink, Vector3(norm_s * 1.26, norm_s * 0.85, norm_s * 1.26), _rng.randf_range(0.0, 360.0))
			)

	var total_deserts := 0
	for k in d_defs.keys():
		var info: Dictionary = infos.get(k, {}) as Dictionary
		var xfs: Array[Transform3D] = xfs_by_k[k] as Array[Transform3D]
		if not info.is_empty() and not xfs.is_empty():
			_populate_multimesh_group("DesertForm_%s_MM" % k, info["mesh"] as Mesh, xfs)
			total_deserts += xfs.size()
	_mesa_count = total_deserts


func _build_egypt_orbital_dunes_and_oases() -> void:
	# 1) ONE monumental sculpted 4-sided Great Pyramid of Khufu on eastern Giza plateau (no boxy plinth overlap)
	var pyr_node := Node3D.new()
	pyr_node.name = "EgyptHeroGreatPyramid3D"
	var hw := 0.48
	var h_apex := 0.66
	var cap_y := h_apex * 0.82
	var hw_cap := hw * (1.0 - 0.82)
	var skirt_y := -0.14
	var corners := [
		Vector3(-hw, 0.0, -hw),
		Vector3(hw, 0.0, -hw),
		Vector3(hw, 0.0, hw),
		Vector3(-hw, 0.0, hw),
	]
	var skirt_corners := [
		Vector3(-hw * 1.08, skirt_y, -hw * 1.08),
		Vector3(hw * 1.08, skirt_y, -hw * 1.08),
		Vector3(hw * 1.08, skirt_y, hw * 1.08),
		Vector3(-hw * 1.08, skirt_y, hw * 1.08),
	]
	var cap_corners := [
		Vector3(-hw_cap, cap_y, -hw_cap),
		Vector3(hw_cap, cap_y, -hw_cap),
		Vector3(hw_cap, cap_y, hw_cap),
		Vector3(-hw_cap, cap_y, hw_cap),
	]
	var apex_pt := Vector3(0.0, h_apex, 0.0)

	var st_body := SurfaceTool.new()
	st_body.begin(Mesh.PRIMITIVE_TRIANGLES)
	for fi in range(4):
		var c0: Vector3 = corners[fi]
		var c1: Vector3 = corners[(fi + 1) % 4]
		var k0: Vector3 = cap_corners[fi]
		var k1: Vector3 = cap_corners[(fi + 1) % 4]
		var s0: Vector3 = skirt_corners[fi]
		var s1: Vector3 = skirt_corners[(fi + 1) % 4]
		st_body.set_uv(Vector2(0.0, 0.0)); st_body.add_vertex(c0)
		st_body.set_uv(Vector2(1.0, 0.0)); st_body.add_vertex(c1)
		st_body.set_uv(Vector2(0.58, 0.82)); st_body.add_vertex(k1)
		st_body.set_uv(Vector2(0.0, 0.0)); st_body.add_vertex(c0)
		st_body.set_uv(Vector2(0.58, 0.82)); st_body.add_vertex(k1)
		st_body.set_uv(Vector2(0.42, 0.82)); st_body.add_vertex(k0)
		# Anchoring limestone bedrock skirt so pyramid sits flush on globe curvature
		st_body.set_uv(Vector2(0.0, 0.0)); st_body.add_vertex(s0)
		st_body.set_uv(Vector2(1.0, 0.0)); st_body.add_vertex(s1)
		st_body.set_uv(Vector2(1.0, 0.18)); st_body.add_vertex(c1)
		st_body.set_uv(Vector2(0.0, 0.0)); st_body.add_vertex(s0)
		st_body.set_uv(Vector2(1.0, 0.18)); st_body.add_vertex(c1)
		st_body.set_uv(Vector2(0.0, 0.18)); st_body.add_vertex(c0)
	st_body.generate_normals()
	var pyr_body_m := st_body.commit()
	if pyr_body_m != null:
		var body_mi := MeshInstance3D.new()
		body_mi.mesh = pyr_body_m
		body_mi.material_override = _mats["limestone_egypt"] as Material
		body_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		pyr_node.add_child(body_mi)

	var st_cap := SurfaceTool.new()
	st_cap.begin(Mesh.PRIMITIVE_TRIANGLES)
	for fi in range(4):
		var k0: Vector3 = cap_corners[fi]
		var k1: Vector3 = cap_corners[(fi + 1) % 4]
		st_cap.set_uv(Vector2(0.0, 0.0)); st_cap.add_vertex(k0)
		st_cap.set_uv(Vector2(1.0, 0.0)); st_cap.add_vertex(k1)
		st_cap.set_uv(Vector2(0.5, 1.0)); st_cap.add_vertex(apex_pt)
	st_cap.generate_normals()
	var pyr_cap_m := st_cap.commit()
	if pyr_cap_m != null:
		var cap_mi := MeshInstance3D.new()
		cap_mi.mesh = pyr_cap_m
		cap_mi.material_override = _mats["gold"] as Material
		cap_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		pyr_node.add_child(cap_mi)

	var pyr_alt := maxf(0.06, _sample_terrain_altitude(26.90, 28.05))
	pyr_node.transform = _place_on_globe(26.90, 28.05, pyr_alt - 0.045, Vector3.ONE, -14.0)
	if is_instance_valid(_landmarks_root):
		_landmarks_root.add_child(pyr_node)
		_landmark_count += 1
	else:
		add_child(pyr_node)

	# 2) Four geometrically distinct sculpted Sahara dune archetypes across West Egypt (zero cloned repetition, no orbital oases)
	var build_dune_variant := func(variant: int) -> ArrayMesh:
		var st_d := SurfaceTool.new()
		st_d.begin(Mesh.PRIMITIVE_TRIANGLES)
		var u_steps := 14
		var v_steps := 12
		for iv in range(v_steps):
			var v0 := float(iv) / float(v_steps) - 0.5
			var v1 := float(iv + 1) / float(v_steps) - 0.5
			for iu in range(u_steps):
				var u0 := float(iu) / float(u_steps) - 0.5
				var u1 := float(iu + 1) / float(u_steps) - 0.5
				var eval_pt := func(u: float, v: float) -> Vector3:
					var px := u * 1.45
					var pz := v * 1.45
					var h_d := 0.0
					var edge_fade := sin((u + 0.5) * PI) * sin((v + 0.5) * PI)
					if variant == 0:
						pz = v * 1.55
						px = u * 1.35 + (v * v) * 0.65
						var ub := clampf((u + 0.5) * 1.15, 0.0, 1.0)
						h_d = pow(sin(ub * PI), 0.75) * 0.16
					elif variant == 1:
						pz = v * 1.65
						px = u * 1.25 + sin(v * 5.0) * 0.22
						var ridge := maxf(0.0, 1.0 - absf(u * 2.2))
						h_d = pow(ridge, 0.80) * (0.85 + 0.15 * cos(v * 6.0)) * 0.15
					elif variant == 2:
						var ang := atan2(v, u)
						var rad := sqrt(u * u + v * v) * 2.0
						var arms := 0.75 + 0.25 * cos(ang * 3.0 + 0.4)
						h_d = maxf(0.0, (1.0 - rad / (0.88 * arms + 0.12))) * 0.17
						px = u * 1.50
						pz = v * 1.50
					else:
						pz = v * 1.50
						px = u * 1.50 + v * 0.18
						var r1 := exp(-pow((u + 0.18) * 4.5, 2.0)) * 0.15
						var r2 := exp(-pow((u - 0.20) * 4.8, 2.0)) * 0.12
						h_d = (r1 + r2)
					var y_fin := lerpf(-0.075, h_d * edge_fade + 0.02, smoothstep(0.0, 0.35, edge_fade))
					return Vector3(px, y_fin, pz)
				var p00: Vector3 = eval_pt.call(u0, v0)
				var p10: Vector3 = eval_pt.call(u1, v0)
				var p01: Vector3 = eval_pt.call(u0, v1)
				var p11: Vector3 = eval_pt.call(u1, v1)
				st_d.set_uv(Vector2(u0 + 0.5, v0 + 0.5)); st_d.add_vertex(p00)
				st_d.set_uv(Vector2(u1 + 0.5, v0 + 0.5)); st_d.add_vertex(p10)
				st_d.set_uv(Vector2(u1 + 0.5, v1 + 0.5)); st_d.add_vertex(p11)
				st_d.set_uv(Vector2(u0 + 0.5, v0 + 0.5)); st_d.add_vertex(p00)
				st_d.set_uv(Vector2(u1 + 0.5, v1 + 0.5)); st_d.add_vertex(p11)
				st_d.set_uv(Vector2(u0 + 0.5, v1 + 0.5)); st_d.add_vertex(p01)
		st_d.generate_normals()
		var dm := st_d.commit()
		if dm != null:
			dm.surface_set_material(0, _mats["desert"] as Material)
		return dm

	var dune_clusters := {
		0: [
			{"lat": 27.1, "lon": 21.8, "sc": Vector3(0.95, 0.80, 0.98), "yaw": 24.0, "col": Color(1.0, 0.94, 0.80)},
			{"lat": 23.6, "lon": 24.8, "sc": Vector3(0.88, 0.78, 0.92), "yaw": 48.0, "col": Color(0.95, 0.88, 0.72)},
		],
		1: [
			{"lat": 28.4, "lon": 24.6, "sc": Vector3(0.92, 0.76, 1.02), "yaw": -18.0, "col": Color(0.98, 0.90, 0.74)},
			{"lat": 25.0, "lon": 26.2, "sc": Vector3(0.86, 0.74, 0.96), "yaw": 62.0, "col": Color(0.94, 0.86, 0.68)},
		],
		2: [
			{"lat": 25.2, "lon": 22.8, "sc": Vector3(0.96, 0.82, 0.94), "yaw": 12.0, "col": Color(0.99, 0.91, 0.76)},
		],
		3: [
			{"lat": 27.2, "lon": 25.4, "sc": Vector3(0.90, 0.76, 0.95), "yaw": 34.0, "col": Color(0.97, 0.91, 0.78)},
		],
	}
	for v_id in dune_clusters.keys():
		var dm: ArrayMesh = build_dune_variant.call(int(v_id))
		if dm == null:
			continue
		var specs: Array = dune_clusters[v_id] as Array
		var dxfs: Array[Transform3D] = []
		var dcols: Array[Color] = []
		for ds in specs:
			var t_alt := maxf(0.06, _sample_terrain_altitude(float(ds["lat"]), float(ds["lon"])))
			dxfs.append(_place_on_globe(float(ds["lat"]), float(ds["lon"]), t_alt - 0.052, ds["sc"] as Vector3, float(ds["yaw"])))
			dcols.append(ds["col"] as Color)
		_populate_multimesh_group("EgyptOrbitalDunes_V%d_MM" % int(v_id), dm, dxfs, dcols)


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
		var norm_s := 0.24 / maxf(0.1, total_aabb.size.y)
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


func set_unlocked_regions(unlocked: Dictionary) -> void:
	var norm_unlocked := {
		"antika": bool(unlocked.get("antika", false)),
		"rim": bool(unlocked.get("rim", false)),
		"vikings": bool(unlocked.get("vikings", false)),
		"stredovek": bool(unlocked.get("stredovek", false)),
		"objavy": bool(unlocked.get("objavy", unlocked.get("pirati", false))),
		"prohibicia": bool(unlocked.get("prohibicia", false)),
	}
	var sig_parts: PackedStringArray = []
	for k in ["antika", "rim", "vikings", "stredovek", "objavy", "prohibicia"]:
		sig_parts.append("%s:%d" % [k, 1 if bool(norm_unlocked.get(k, false)) else 0])
	var new_sig := "|".join(sig_parts)
	if new_sig == _cloud_unlock_sig and not _cloud_mms.is_empty():
		return
	_unlocked_regions = norm_unlocked
	_cloud_unlock_sig = new_sig
	_build_3d_cloud_puffs()


func _is_clear_of_unlocked(lat_deg: float, lon_deg: float, unlocked_centers: Array[Vector2], min_deg: float = 9.0) -> bool:
	var pt := Vector2(lat_deg, lon_deg)
	var w_pt := _geo_stylize(lat_deg, lon_deg)
	for uc in unlocked_centers:
		if _geo_angular_dist_deg(pt, uc) < min_deg:
			return false
		var w_uc := _geo_stylize(uc.x, uc.y)
		if _geo_angular_dist_deg(w_pt, w_uc) < maxf(8.5, min_deg - 0.4):
			return false
	return true


func _build_3d_cloud_puffs() -> void:
	for old_mm in _cloud_mms:
		if is_instance_valid(old_mm):
			if old_mm.get_parent() != null:
				old_mm.get_parent().remove_child(old_mm)
			old_mm.free()
	_cloud_mms.clear()

	var cloud_mat := ShaderMaterial.new()
	cloud_mat.shader = VOLUMETRIC_CLOUD_SHADER
	cloud_mat.set_shader_parameter("cloud_density", 0.94)
	cloud_mat.set_shader_parameter("cloud_tint", Color(0.99, 0.97, 0.92))
	cloud_mat.set_shader_parameter("shadow_tint", Color(0.42, 0.48, 0.60))
	set_meta("cloud_3d_mat", cloud_mat)

	var region_centers := {
		"antika": Vector2(26.8, 30.8),
		"rim": Vector2(41.9, 12.5),
		"vikings": Vector2(60.4, 5.3),
		"stredovek": Vector2(50.1, 14.4),
		"objavy": Vector2(18.5, -72.3),
		"prohibicia": Vector2(41.9, -87.6),
	}
	var locked_zones: Array[Vector2] = []
	var unlocked_centers: Array[Vector2] = []
	for eid in region_centers.keys():
		var is_open := bool(_unlocked_regions.get(eid, false))
		if is_open:
			unlocked_centers.append(region_centers[eid])
		else:
			locked_zones.append(region_centers[eid])
	# Keep full Nile / Aegean / Western Europe / Italian corridor clear when corresponding acts are unlocked
	if bool(_unlocked_regions.get("antika", false)):
		unlocked_centers.append(Vector2(30.4, 30.8))
		unlocked_centers.append(Vector2(38.0, 24.0))
	if bool(_unlocked_regions.get("rim", false)):
		unlocked_centers.append(Vector2(44.2, 11.8))
	if bool(_unlocked_regions.get("stredovek", false)):
		unlocked_centers.append(Vector2(48.5, 7.5))

	# Dense post-game frontier cloud banks: [clat, clon, rlat, rlon, count, alt_lo, alt_hi, w_lo, w_hi]
	var frontier_banks := [
		# Sub-Saharan, West, Sahel, Central, Horn & Southern Africa
		[11.5, -3.5, 5.2, 12.5, 12, 1.10, 1.85, 1.95, 3.25],
		[1.5, 22.0, 7.5, 12.0, 14, 1.10, 1.90, 2.05, 3.45],
		[4.5, 41.5, 6.5, 8.0, 10, 1.15, 1.88, 1.90, 3.15],
		[-20.0, 24.0, 9.8, 11.0, 12, 1.12, 1.85, 2.00, 3.35],
		# Middle East, Persia & Central Asia
		[24.5, 50.5, 8.8, 11.8, 14, 1.15, 1.92, 1.95, 3.25],
		[43.5, 68.5, 8.0, 15.0, 14, 1.20, 1.98, 2.05, 3.35],
		# South Asia, India, SE Asia & Maritime Archipelago
		[19.0, 79.0, 9.2, 10.5, 14, 1.12, 1.88, 2.00, 3.35],
		[6.0, 108.0, 12.5, 16.0, 16, 1.10, 1.90, 2.10, 3.45],
		# East Asia & Siberia
		[34.5, 116.0, 11.0, 20.0, 18, 1.18, 1.96, 2.05, 3.50],
		[61.0, 84.0, 8.0, 24.0, 16, 1.22, 2.02, 2.10, 3.55],
		[60.0, 136.0, 8.5, 24.0, 12, 1.22, 2.02, 2.10, 3.45],
		# South America, Australia & Far North America
		[-4.5, -61.0, 10.0, 15.0, 14, 1.12, 1.88, 2.00, 3.40],
		[-28.0, -63.0, 13.5, 10.0, 10, 1.18, 1.90, 1.95, 3.25],
		[-24.0, 134.0, 10.0, 18.0, 14, 1.15, 1.88, 2.00, 3.40],
		[57.0, -112.0, 8.0, 28.0, 12, 1.22, 1.98, 2.05, 3.35],
	]

	var cld_rng := RandomNumberGenerator.new()
	cld_rng.seed = 4096
	var placements: Array[Dictionary] = []

	for b in frontier_banks:
		var clat := float(b[0])
		var clon := float(b[1])
		var rlat := float(b[2])
		var rlon := float(b[3])
		var cnt := int(round(float(b[4]) * 0.78))
		for _i in range(cnt):
			for _try in range(8):
				var lat := clampf(clat + cld_rng.randf_range(-rlat, rlat), -72.0, 74.0)
				var lon := wrapf(clon + cld_rng.randf_range(-rlon, rlon), -180.0, 180.0)
				if _is_clear_of_unlocked(lat, lon, unlocked_centers, 9.0):
					var core_alt := cld_rng.randf_range(float(b[5]), float(b[6]))
					var core_w := cld_rng.randf_range(float(b[7]), float(b[8])) * 1.12
					placements.append({
						"lat": lat,
						"lon": lon,
						"alt": core_alt,
						"w": core_w,
						"yaw": cld_rng.randf_range(0.0, 360.0),
						"sx": cld_rng.randf_range(1.30, 2.55),
						"sy": cld_rng.randf_range(0.80, 1.55),
						"sz": cld_rng.randf_range(0.95, 1.55),
						"tilt": cld_rng.randf_range(-8.0, 8.0),
					})
					# Add 0-1 ragged satellite wisps around each core so clouds form organic irregular banks without excess geometry
					var wisp_n := cld_rng.randi_range(0, 1)
					for _wi in range(wisp_n):
						var w_lat := clampf(lat + cld_rng.randf_range(-2.6, 2.6), -72.0, 74.0)
						var w_lon := wrapf(lon + cld_rng.randf_range(-3.6, 3.6), -180.0, 180.0)
						if _is_clear_of_unlocked(w_lat, w_lon, unlocked_centers, 8.5):
							placements.append({
								"lat": w_lat,
								"lon": w_lon,
								"alt": core_alt + cld_rng.randf_range(-0.18, 0.22),
								"w": core_w * cld_rng.randf_range(0.48, 0.84),
								"yaw": cld_rng.randf_range(0.0, 360.0),
								"sx": cld_rng.randf_range(1.10, 2.60),
								"sy": cld_rng.randf_range(0.75, 1.45),
								"sz": cld_rng.randf_range(0.85, 1.40),
								"tilt": cld_rng.randf_range(-9.0, 9.0),
							})
					break

	if not locked_zones.is_empty():
		var locked_extra := mini(locked_zones.size() * 5, 18)
		for li in range(locked_extra):
			var lz := locked_zones[li % locked_zones.size()]
			for _try in range(8):
				var lat := clampf(lz.x + cld_rng.randf_range(-6.5, 6.5), -68.0, 68.0)
				var lon := wrapf(lz.y + cld_rng.randf_range(-8.5, 8.5), -180.0, 180.0)
				if _is_clear_of_unlocked(lat, lon, unlocked_centers, 9.0):
					placements.append({
						"lat": lat,
						"lon": lon,
						"alt": cld_rng.randf_range(1.18, 1.95),
						"w": cld_rng.randf_range(1.75, 3.25),
						"yaw": cld_rng.randf_range(0.0, 360.0),
						"sx": cld_rng.randf_range(0.76, 1.88),
						"sy": cld_rng.randf_range(0.60, 1.36),
						"sz": cld_rng.randf_range(0.44, 0.88),
						"tilt": cld_rng.randf_range(-8.0, 8.0),
					})
					break

	var num_variants := BLENDER_CLOUD_PATHS.size()
	var variant_buckets: Array = []
	var variant_infos: Array = []
	for v_idx in range(num_variants):
		variant_buckets.append([] as Array[Transform3D])
		variant_infos.append(_build_combined_mesh(BLENDER_CLOUD_PATHS[v_idx], cloud_mat, true, true))

	for p_idx in range(placements.size()):
		var v_idx := p_idx % num_variants
		var c_info: Dictionary = variant_infos[v_idx] as Dictionary
		if c_info.is_empty():
			continue
		var c_aabb: AABB = c_info["aabb"] as AABB
		# cloud_01..06.glb are authored with broad X/Y faces and Z thickness in [-1.0..0.06];
		# lay them horizontally (+90 deg around local X) so the domed cap faces outward (+Y).
		var raw_span := maxf(0.1, maxf(c_aabb.size.x, c_aabb.size.y))
		var pl := placements[p_idx]
		var target_w := float(pl["w"])
		var norm_s := target_w / raw_span
		var unit_n := GeographicLocator.lat_lon_to_vec3(float(pl["lat"]), float(pl["lon"]), 1.0).normalized()
		var yaw_b := GeographicLocator.get_tangent_basis(unit_n).rotated(unit_n, deg_to_rad(float(pl["yaw"])))
		var flat_b := yaw_b * Basis(Vector3.RIGHT, PI * 0.5 + deg_to_rad(float(pl.get("tilt", 0.0))))
		var sc_vec := Vector3(norm_s * float(pl.get("sx", 1.18)), norm_s * float(pl.get("sy", 1.08)), norm_s * float(pl.get("sz", 0.72)))
		var pos := unit_n * (_planet_radius + float(pl["alt"]))
		(variant_buckets[v_idx] as Array[Transform3D]).append(Transform3D(flat_b.scaled_local(sc_vec), pos))

	var total_clouds := 0
	for v_idx in range(num_variants):
		var c_info: Dictionary = variant_infos[v_idx] as Dictionary
		var xfs: Array[Transform3D] = variant_buckets[v_idx] as Array[Transform3D]
		if c_info.is_empty() or xfs.is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.instance_count = xfs.size()
		mm.mesh = c_info["mesh"] as Mesh
		for i in range(xfs.size()):
			mm.set_instance_transform(i, xfs[i])

		var mmi := MultiMeshInstance3D.new()
		mmi.name = "VolumetricBlenderClouds3D_MM_%d" % v_idx
		mmi.multimesh = mm
		mmi.material_override = cloud_mat
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mmi)
		_cloud_mms.append(mmi)
		total_clouds += xfs.size()

	_cloud_puff_count = total_clouds


func _build_closeup_details() -> void:
	if not is_instance_valid(_closeup_root):
		return
	var c_rng := RandomNumberGenerator.new()
	c_rng.seed = 2026

	var foliage_m := _mats["foliage"] as Material
	var stone_m := _mats["stone"] as Material
	var terra_m := _mats["terracotta"] as Material
	var rock_m := _mats["mtn_rock"] as Material
	var lime_m := _mats["limestone_egypt"] as Material

	var defs := {
		"broad_a": {"path": DIORAMA_DIR + "globe_forest_broadleaf_dense_a.glb", "mat": foliage_m, "tinted": true, "sink": 0.032},
		"broad_b": {"path": DIORAMA_DIR + "globe_forest_broadleaf_dense_b.glb", "mat": foliage_m, "tinted": true, "sink": 0.032},
		"pine_a": {"path": DIORAMA_DIR + "globe_forest_conifer_alpine_a.glb", "mat": foliage_m, "tinted": true, "sink": 0.032},
		"med": {"path": DIORAMA_DIR + "globe_forest_mediterranean_grove.glb", "mat": foliage_m, "tinted": true, "sink": 0.030},
		"palm": {"path": DIORAMA_DIR + "globe_forest_palm_oasis.glb", "mat": foliage_m, "tinted": true, "sink": 0.028},
		"oasis": {"path": DIORAMA_DIR + "globe_desert_oasis_palms.glb", "mat": _mats["sand_pale"] as Material, "tinted": false, "sink": 0.040},
		"windmill": {"path": DIORAMA_DIR + "globe_landmark_windmill_hamlet.glb", "mat": terra_m, "tinted": false, "sink": 0.044, "is_building": true},
		"watchtower": {"path": DIORAMA_DIR + "globe_landmark_watchtower_fortress.glb", "mat": stone_m, "tinted": false, "sink": 0.044, "is_building": true},
		"town": {"path": DIORAMA_DIR + "globe_landmark_walled_town.glb", "mat": terra_m, "tinted": false, "sink": 0.044, "is_building": true},
		"villa": {"path": DIORAMA_DIR + "globe_landmark_rome_villa.glb", "mat": terra_m, "tinted": false, "sink": 0.044, "is_building": true},
		"egypt_vil": {"path": DIORAMA_DIR + "globe_landmark_egypt_village.glb", "mat": lime_m, "tinted": false, "sink": 0.046, "is_building": true},
		"spire": {"path": DIORAMA_DIR + "globe_mtn_alpine_spire.glb", "mat": rock_m, "tinted": false, "sink": 0.072},
		"massif": {"path": DIORAMA_DIR + "globe_mtn_ridge_massif.glb", "mat": rock_m, "tinted": false, "sink": 0.072},
	}

	var infos := {}
	var items_by_k := {}
	var cols_by_k := {}
	for k in defs.keys():
		var d: Dictionary = defs[k] as Dictionary
		infos[k] = _build_combined_mesh(str(d["path"]), d["mat"] as Material)
		items_by_k[k] = [] as Array[Dictionary]
		cols_by_k[k] = [] as Array[Color]

	# [clat, clon, rlat, rlon, count, kinds, h_lo, h_hi, xz_lo, xz_hi, min_lm_deg]
	var zones := [
		# Extra European & Alpine Forest Groves
		[49.8, 14.8, 2.0, 3.0, 48, ["broad_a", "broad_b", "pine_a"], 0.115, 0.165, 0.92, 1.15, 0.85],
		[47.8, 10.6, 2.2, 3.8, 52, ["pine_a", "broad_a", "broad_b"], 0.120, 0.175, 0.92, 1.16, 0.85],
		[47.8, 3.6, 2.8, 4.2, 42, ["broad_a", "broad_b"], 0.115, 0.160, 0.92, 1.14, 0.85],
		[48.4, 20.8, 2.2, 3.8, 42, ["broad_b", "pine_a"], 0.115, 0.165, 0.92, 1.15, 0.85],
		# Close-up Prehistoric Ukraine Woodland Perimeter (varied conifer/broadleaf framing)
		[52.4, 30.8, 2.0, 4.0, 46, ["pine_a", "broad_a", "broad_b"], 0.118, 0.172, 0.90, 1.18, 0.95],
		[49.8, 26.8, 2.2, 2.6, 36, ["broad_a", "broad_b", "pine_a"], 0.112, 0.162, 0.92, 1.15, 0.95],
		[50.6, 35.8, 2.4, 3.2, 38, ["pine_a", "broad_b"], 0.115, 0.168, 0.90, 1.16, 0.95],
		# Italian, Dalmatian & Aegean Mediterranean Groves
		[42.8, 12.2, 2.8, 2.2, 36, ["med", "broad_a"], 0.110, 0.155, 0.92, 1.14, 0.80],
		[39.0, 21.8, 2.2, 3.2, 26, ["med"], 0.105, 0.148, 0.92, 1.12, 0.80],
		# Extra Nile Palm Clusters & Western Desert Oases
		[28.6, 31.2, 3.2, 0.9, 36, ["palm"], 0.115, 0.162, 0.92, 1.15, 0.72],
		[27.2, 27.6, 2.6, 2.4, 18, ["oasis", "palm"], 0.125, 0.175, 0.96, 1.18, 0.80],
		# Medieval Hamlets, Windmills, Watchtowers, Roman Villas & Nile Villages
		[49.8, 11.2, 3.2, 8.8, 18, ["windmill"], 0.17, 0.24, 0.96, 1.08, 0.95],
		[47.6, 15.2, 2.8, 8.5, 16, ["watchtower"], 0.16, 0.23, 0.96, 1.06, 0.95],
		[48.8, 11.0, 3.4, 9.6, 14, ["town"], 0.18, 0.24, 0.98, 1.08, 1.05],
		[42.6, 12.2, 3.4, 3.2, 18, ["villa"], 0.10, 0.14, 0.96, 1.06, 0.82],
		[27.8, 31.3, 3.4, 0.8, 16, ["egypt_vil"], 0.16, 0.22, 0.98, 1.08, 0.75],
		# Extra Alpine Spires & Foothill Massifs (Alps, Apennines, Carpathians, Pyrenees)
		[46.1, 10.8, 1.4, 4.4, 38, ["spire", "massif"], 0.21, 0.30, 1.08, 1.32, 0.95],
		[47.2, 22.0, 2.0, 3.4, 22, ["spire", "massif"], 0.19, 0.27, 1.08, 1.28, 0.95],
		[42.8, 1.0, 0.8, 2.4, 14, ["spire", "massif"], 0.18, 0.25, 1.08, 1.26, 0.95],
		[42.6, 13.4, 2.2, 1.2, 14, ["massif", "spire"], 0.17, 0.24, 1.08, 1.25, 0.85],
	]

	for z in zones:
		var clat := float(z[0])
		var clon := float(z[1])
		var rlat := float(z[2])
		var rlon := float(z[3])
		var cnt := int(z[4])
		var kinds: Array = z[5] as Array
		var min_lm := float(z[10])
		for i in range(cnt):
			var lat := clat
			var lon := clon
			var ok := false
			for _try in range(7):
				lat = clat + c_rng.randf_range(-rlat, rlat)
				lon = clon + c_rng.randf_range(-rlon, rlon)
				if (_mask_img == null or _sample_mask_pixel(lat, lon).r >= 0.56) and not _is_near_landmark(lat, lon, min_lm):
					ok = true
					break
			if not ok:
				continue
			var k: String = str(kinds[(i + c_rng.randi_range(0, kinds.size() - 1)) % kinds.size()])
			var info: Dictionary = infos.get(k, {}) as Dictionary
			if info.is_empty():
				continue
			var d_spec: Dictionary = defs[k] as Dictionary
			var t_alt := maxf(0.02, _sample_terrain_altitude(lat, lon))
			if bool(d_spec.get("is_building", false)):
				if _mask_img != null and _sample_mask_pixel(lat, lon).r < 0.64:
					continue
				var fp := _sample_footprint_altitude(lat, lon, 0.45)
				if not bool(fp["all_land"]) or float(fp["slope"]) > 0.16:
					continue
				t_alt = maxf(0.01, float(fp["min_h"]))
			var aabb: AABB = info["aabb"] as AABB
			var raw_h := maxf(0.1, aabb.size.y)
			var target_h := c_rng.randf_range(float(z[6]), float(z[7]))
			var norm_s := target_h / raw_h
			var xz_s := norm_s * c_rng.randf_range(float(z[8]), float(z[9]))
			var base_sink := -aabb.position.y * norm_s * 0.65
			var unit_n := GeographicLocator.lat_lon_to_vec3(lat, lon, 1.0).normalized()
			var rot_b := GeographicLocator.get_tangent_basis(unit_n).rotated(unit_n, deg_to_rad(c_rng.randf_range(0.0, 360.0)))
			var radial_off := t_alt - float(d_spec["sink"]) + base_sink
			var pos := unit_n * (_planet_radius + radial_off)
			(items_by_k[k] as Array[Dictionary]).append({
				"pos": pos,
				"basis": rot_b,
				"scale": Vector3(xz_s, norm_s, xz_s),
				"normal": unit_n,
				"rise": target_h * 0.65,
				"stagger": c_rng.randf_range(0.0, 0.35),
			})
			if bool(d_spec.get("tinted", false)):
				(cols_by_k[k] as Array[Color]).append(Color(
					c_rng.randf_range(0.84, 1.08),
					c_rng.randf_range(0.88, 1.06),
					c_rng.randf_range(0.76, 0.98)
				))

	var total_closeup := 0
	for k in defs.keys():
		var info: Dictionary = infos.get(k, {}) as Dictionary
		var items: Array[Dictionary] = items_by_k[k] as Array[Dictionary]
		if info.is_empty() or items.is_empty():
			continue
		var cols: Array[Color] = cols_by_k[k] as Array[Color]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		if cols.size() == items.size():
			mm.use_colors = true
		mm.instance_count = items.size()
		mm.mesh = info["mesh"] as Mesh
		for i in range(items.size()):
			var it := items[i]
			mm.set_instance_transform(i, Transform3D((it["basis"] as Basis).scaled_local(Vector3.ONE * 0.001), it["pos"] as Vector3))
			if cols.size() == items.size():
				mm.set_instance_color(i, cols[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "CloseupDetail_%s_MM" % k
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_closeup_root.add_child(mmi)
		_closeup_batches.append({"mmi": mmi, "items": items})
		total_closeup += items.size()

	_closeup_count = total_closeup
	update_zoom_detail(48.0)


func update_zoom_detail(cam_dist: float) -> void:
	var bloom := clampf((54.0 - cam_dist) / (54.0 - 31.0), 0.0, 1.0)
	bloom = bloom * bloom * (3.0 - 2.0 * bloom)
	_closeup_bloom = bloom
	if not is_instance_valid(_closeup_root):
		return
	_closeup_root.visible = bloom > 0.02
	if not _closeup_root.visible:
		return
	if absf(bloom - _closeup_applied_bloom) < 0.02:
		return
	_closeup_applied_bloom = bloom
	for batch in _closeup_batches:
		var mmi := batch["mmi"] as MultiMeshInstance3D
		if not is_instance_valid(mmi) or mmi.multimesh == null:
			continue
		var mm := mmi.multimesh
		var items: Array = batch["items"] as Array
		for i in range(items.size()):
			var it: Dictionary = items[i] as Dictionary
			var stag: float = float(it["stagger"])
			var lb := clampf((bloom - stag) / maxf(0.15, 1.0 - stag), 0.0, 1.0)
			lb = lb * lb * (3.0 - 2.0 * lb)
			var sc_f := maxf(0.001, lb)
			var t_sc: Vector3 = (it["scale"] as Vector3) * sc_f
			var b: Basis = (it["basis"] as Basis).scaled_local(t_sc)
			var n_dir: Vector3 = it["normal"] as Vector3
			var p: Vector3 = (it["pos"] as Vector3) - n_dir * (float(it["rise"]) * (1.0 - lb))
			mm.set_instance_transform(i, Transform3D(b, p))


func update_atmosphere(time_sec: float, sun_dir: Vector3, norm_alt: float) -> void:
	if has_meta("cloud_3d_mat"):
		var cmat := get_meta("cloud_3d_mat") as ShaderMaterial
		if cmat != null:
			cmat.set_shader_parameter("time_sec", time_sec)
			cmat.set_shader_parameter("sun_dir", sun_dir)
			cmat.set_shader_parameter("cam_altitude", norm_alt)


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
		"closeup_props": _closeup_count,
		"closeup_bloom": _closeup_bloom,
	}
