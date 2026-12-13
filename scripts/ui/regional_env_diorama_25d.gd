class_name RegionalEnvDiorama25D
extends SubViewportContainer
## LIALO v0.5.2 — True 3D Navigable Historical Landscape Diorama.
## Renders 112x78 world-unit sculpted 3D relief terrain shaded via world-space
## triplanar `campaign_terrain_3d.gdshader`, procedural golden-hour sky & fog,
## 25 sculpted Blender woodcut-textured architecture & foliage kits, smooth
## Catmull-Rom roads, native MSAA_4X SubViewport, and pan/zoom camera controls.

const MeshBatchHelper := preload("res://scripts/core/mesh_batch_helper.gd")
const UiMotion := preload("res://scripts/ui/ui_motion.gd")
const Toon := preload("res://scripts/toon_style.gd")

const WORLD_W := 44.0
const WORLD_D := 28.0
const TERRAIN_W := 114.0
const TERRAIN_D := 78.0
const MIN_LANDMARK_SEP := 4.8

const MIN_ZOOM := 0.68
const MAX_ZOOM := 1.75
const DEFAULT_ZOOM := 1.00

const BASE_CAM_HEIGHT := 11.4
const BASE_CAM_Z_BACK := 13.4

const CAMPAIGN_TERRAIN_SHADER := preload("res://shaders/campaign_terrain_3d.gdshader")
const OCEAN_WATER_SHADER := preload("res://shaders/pirate_ocean_water.gdshader")

const BOSS_GLB_PATHS := {
	"antika": "res://assets/models/map/landmark_antika.glb",
	"rim": "res://assets/models/map/landmark_rim.glb",
	"stredovek": "res://assets/models/map/landmark_stredovek.glb",
	"prohibicia": "res://assets/models/map/landmark_prohibicia.glb",
}

const KIT_PATHS := {
	"palm": "res://assets/models/env_kits/env_palm_tree.glb",
	"cypress": "res://assets/models/env_kits/env_cypress_tree.glb",
	"pine": "res://assets/models/env_kits/env_bohemia_pine.glb",
	"oak": "res://assets/models/env_kits/env_bohemia_oak.glb",
	"mesa": "res://assets/models/env_kits/env_sandstone_mesa.glb",
	"crag": "res://assets/models/env_kits/env_alpine_crag.glb",
	"egypt_pyramid": "res://assets/models/env_kits/env_egypt_pyramid.glb",
	"egypt_temple": "res://assets/models/env_kits/env_egypt_temple.glb",
	"egypt_lighthouse": "res://assets/models/env_kits/env_egypt_lighthouse.glb",
	"egypt_village": "res://assets/models/env_kits/env_egypt_village.glb",
	"rome_aqueduct": "res://assets/models/env_kits/env_rome_aqueduct.glb",
	"rome_colosseum": "res://assets/models/env_kits/env_rome_colosseum.glb",
	"rome_temple": "res://assets/models/env_kits/env_rome_temple.glb",
	"rome_villa": "res://assets/models/env_kits/env_rome_villa.glb",
	"medieval_castle": "res://assets/models/env_kits/env_medieval_castle.glb",
	"medieval_village": "res://assets/models/env_kits/env_medieval_village.glb",
	"medieval_bridge": "res://assets/models/env_kits/env_medieval_bridge.glb",
	"medieval_mine": "res://assets/models/env_kits/env_medieval_mine.glb",
	"chicago_tower": "res://assets/models/env_kits/env_chicago_tower.glb",
	"chicago_warehouse": "res://assets/models/env_kits/env_chicago_warehouse.glb",
	"chicago_speakeasy": "res://assets/models/env_kits/env_chicago_speakeasy.glb",
	"chicago_rail": "res://assets/models/env_kits/env_chicago_rail_bridge.glb",
}

const ERA_TERRAIN_PALETTES := {
	"antika": {
		"sky_top": Color(0.18, 0.28, 0.44),
		"sky_horizon": Color(0.86, 0.68, 0.42),
		"fog": Color(0.76, 0.61, 0.41),
		"sun": Color(1.0, 0.88, 0.66),
		"sun_energy": 1.02,
		"ambient_energy": 0.58,
		"water_bed": Color(0.16, 0.24, 0.20),
		"low": Color(0.76, 0.63, 0.39),
		"mid": Color(0.42, 0.52, 0.24),
		"high": Color(0.62, 0.46, 0.28),
		"slope": Color(0.46, 0.33, 0.22),
		"road": Color(0.72, 0.58, 0.36),
		"roof_tint": Color(0.72, 0.32, 0.18),
		"stone_tint": Color(0.76, 0.64, 0.44),
		"foliage_tint": Color(0.28, 0.48, 0.20),
	},
	"rim": {
		"sky_top": Color(0.18, 0.34, 0.56),
		"sky_horizon": Color(0.86, 0.74, 0.56),
		"fog": Color(0.72, 0.66, 0.55),
		"sun": Color(1.0, 0.90, 0.72),
		"sun_energy": 1.04,
		"ambient_energy": 0.60,
		"water_bed": Color(0.11, 0.26, 0.34),
		"low": Color(0.60, 0.54, 0.40),
		"mid": Color(0.40, 0.50, 0.26),
		"high": Color(0.56, 0.51, 0.43),
		"slope": Color(0.42, 0.37, 0.32),
		"road": Color(0.64, 0.58, 0.48),
		"roof_tint": Color(0.74, 0.30, 0.18),
		"stone_tint": Color(0.80, 0.74, 0.64),
		"foliage_tint": Color(0.22, 0.39, 0.18),
	},
	"stredovek": {
		"sky_top": Color(0.15, 0.24, 0.38),
		"sky_horizon": Color(0.76, 0.64, 0.46),
		"fog": Color(0.64, 0.59, 0.50),
		"sun": Color(1.0, 0.90, 0.74),
		"sun_energy": 1.12,
		"ambient_energy": 0.62,
		"water_bed": Color(0.14, 0.22, 0.24),
		"low": Color(0.32, 0.46, 0.23),
		"mid": Color(0.24, 0.38, 0.19),
		"high": Color(0.52, 0.48, 0.42),
		"slope": Color(0.34, 0.31, 0.28),
		"road": Color(0.62, 0.52, 0.38),
		"roof_tint": Color(0.68, 0.22, 0.16),
		"stone_tint": Color(0.72, 0.67, 0.60),
		"foliage_tint": Color(0.20, 0.38, 0.18),
	},
	"prohibicia": {
		"sky_top": Color(0.06, 0.10, 0.20),
		"sky_horizon": Color(0.56, 0.38, 0.26),
		"fog": Color(0.24, 0.23, 0.28),
		"sun": Color(0.96, 0.88, 0.78),
		"sun_energy": 1.18,
		"ambient_energy": 0.74,
		"water_bed": Color(0.09, 0.14, 0.21),
		"low": Color(0.30, 0.29, 0.32),
		"mid": Color(0.36, 0.34, 0.35),
		"high": Color(0.42, 0.39, 0.40),
		"slope": Color(0.24, 0.22, 0.25),
		"road": Color(0.44, 0.40, 0.38),
		"roof_tint": Color(0.46, 0.24, 0.20),
		"stone_tint": Color(0.70, 0.64, 0.56),
		"foliage_tint": Color(0.24, 0.34, 0.20),
	},
}

var _glb_template_cache: Dictionary = {}
var _kit_mat_cache: Dictionary = {}

var _viewport: SubViewport
var _world_root: Node3D
var _sky_mat: ProceduralSkyMaterial
var _env: Environment
var _world_env: WorldEnvironment
var _sun: DirectionalLight3D
var _focus_light: OmniLight3D
var _cam: Camera3D

var _current_era_id: String = ""
var _era_root: Node3D
var _static_env: Node3D
var _landmarks_root: Node3D
var _anim_water: Array[Node3D] = []
var _anim_flags: Array[Node3D] = []
var _anim_fog: Array[Node3D] = []
var _landmark_entries: Array[Dictionary] = []
var _time: float = 0.0
var _focus_light_target: Vector3 = Vector3(0.0, 2.4, 0.0)

var _cam_pan: Vector2 = Vector2.ZERO
var _cam_pan_target: Vector2 = Vector2.ZERO
var _cam_zoom: float = DEFAULT_ZOOM
var _cam_zoom_target: float = DEFAULT_ZOOM


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	modulate = Color.WHITE
	_build_viewport()
	resized.connect(_sync_viewport_resolution)
	_sync_viewport_resolution()


func _sync_viewport_resolution() -> void:
	if not is_instance_valid(_viewport):
		return
	stretch_shrink = 1


func _build_viewport() -> void:
	_viewport = SubViewport.new()
	_viewport.own_world_3d = true
	_viewport.transparent_bg = false
	_viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	_viewport.msaa_3d = Viewport.MSAA_4X
	_viewport.physics_object_picking = false
	add_child(_viewport)

	_world_root = Node3D.new()
	_viewport.add_child(_world_root)

	_sky_mat = ProceduralSkyMaterial.new()
	_sky_mat.sky_top_color = Color(0.15, 0.24, 0.38)
	_sky_mat.sky_horizon_color = Color(0.76, 0.64, 0.46)
	_sky_mat.ground_bottom_color = Color(0.12, 0.10, 0.08)
	_sky_mat.ground_horizon_color = Color(0.56, 0.48, 0.36)
	var sky := Sky.new()
	sky.sky_material = _sky_mat

	_env = Environment.new()
	_env.background_mode = Environment.BG_SKY
	_env.sky = sky
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	_env.ambient_light_energy = 0.64
	_env.tonemap_mode = Environment.TONE_MAPPER_ACES
	_env.fog_enabled = true
	_env.fog_light_color = Color(0.66, 0.58, 0.46)
	_env.fog_density = 0.0085
	_world_env = WorldEnvironment.new()
	_world_env.environment = _env
	_world_root.add_child(_world_env)

	_sun = DirectionalLight3D.new()
	_sun.rotation_degrees = Vector3(-44.0, 28.0, 0.0)
	_sun.light_energy = 1.15
	_sun.shadow_enabled = true
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	_sun.directional_shadow_max_distance = 72.0
	_sun.shadow_bias = 0.03
	_sun.shadow_normal_bias = 0.8
	_sun.shadow_blur = 1.4
	_sun.shadow_opacity = 0.58
	_world_root.add_child(_sun)

	_focus_light = OmniLight3D.new()
	_focus_light.light_color = Color(1.0, 0.86, 0.52)
	_focus_light.light_energy = 1.45
	_focus_light.omni_range = 6.8
	_focus_light.shadow_enabled = false
	_focus_light.position = Vector3(0.0, 2.4, 0.0)
	_world_root.add_child(_focus_light)

	_cam = Camera3D.new()
	_cam.fov = 42.0
	_world_root.add_child(_cam)
	_apply_camera_transform()


func _exit_tree() -> void:
	for k in _glb_template_cache.keys():
		var nd = _glb_template_cache[k]
		if is_instance_valid(nd):
			(nd as Node).free()
	_glb_template_cache.clear()
	_kit_mat_cache.clear()


func _load_glb_kit(res_path: String) -> Node3D:
	if res_path.is_empty():
		return null
	if _glb_template_cache.has(res_path):
		var cached: Node3D = _glb_template_cache[res_path]
		if is_instance_valid(cached):
			return cached.duplicate()
	var inst: Node3D = null
	if ResourceLoader.exists(res_path):
		var packed := ResourceLoader.load(res_path) as PackedScene
		if packed != null:
			inst = packed.instantiate() as Node3D
	if inst == null:
		var abs_path := ProjectSettings.globalize_path(res_path)
		if FileAccess.file_exists(abs_path):
			var doc := GLTFDocument.new()
			var st := GLTFState.new()
			if doc.append_from_file(abs_path, st) == OK:
				inst = doc.generate_scene(st) as Node3D
	if inst != null:
		_glb_template_cache[res_path] = inst
		return inst.duplicate()
	return null


func _get_woodcut_mat_for_slot(slot_name: String, era_id: String, accent_col: Color) -> Material:
	var pal: Dictionary = ERA_TERRAIN_PALETTES.get(era_id, ERA_TERRAIN_PALETTES["stredovek"])
	var low_n := slot_name.to_lower()
	var key := "%s|%s|%s" % [era_id, low_n, accent_col.to_html(false)]
	if _kit_mat_cache.has(key):
		return _kit_mat_cache[key]

	var mat := StandardMaterial3D.new()
	mat.roughness = 0.84
	mat.metallic = 0.02
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

	if "window_glow" in low_n or "beacon" in low_n or "glow" in low_n:
		mat.albedo_color = Color(1.0, 0.84, 0.42)
		mat.emission_enabled = true
		mat.emission = Color(1.0, 0.72, 0.24)
		mat.emission_energy_multiplier = 1.75
		mat.roughness = 0.35
	elif "gold" in low_n:
		mat.albedo_color = Color(0.92, 0.74, 0.28)
		mat.metallic = 0.76
		mat.roughness = 0.32
	elif "steel" in low_n:
		mat.albedo_color = Color(0.32, 0.35, 0.40)
		mat.metallic = 0.68
		mat.roughness = 0.44
	elif "foliage" in low_n:
		mat.albedo_texture = Toon.tex("res://assets/map/tree_foliage.png")
		mat.albedo_color = (pal.get("foliage_tint", Color(0.24, 0.44, 0.20)) as Color).lightened(0.45)
		mat.uv1_scale = Vector3(2.2, 2.2, 2.2)
		mat.roughness = 0.88
	elif "roof" in low_n:
		mat.albedo_texture = Toon.tex("res://assets/textures/map_landmarks/map_roof_woodcut_ink.png")
		mat.albedo_color = (pal.get("roof_tint", Color(0.68, 0.24, 0.18)) as Color).lightened(0.38)
		mat.uv1_scale = Vector3(2.0, 2.0, 2.0)
	elif "wood" in low_n:
		mat.albedo_texture = Toon.tex("res://assets/textures/map_landmarks/map_wood_woodcut_ink.png")
		mat.albedo_color = Color(0.64, 0.46, 0.30)
		mat.uv1_scale = Vector3(2.0, 2.0, 2.0)
	elif "rock" in low_n or "crag" in low_n:
		mat.albedo_texture = Toon.tex("res://assets/map/mountain_rock.png")
		mat.albedo_color = (pal.get("slope", Color(0.44, 0.40, 0.36)) as Color).lightened(0.48)
		mat.uv1_scale = Vector3(2.0, 2.0, 2.0)
		mat.roughness = 0.92
	elif "sand" in low_n and not ("sandstone" in low_n):
		mat.albedo_texture = Toon.tex("res://assets/table/stone_floor.png")
		mat.albedo_color = Color(0.84, 0.72, 0.48)
		mat.uv1_scale = Vector3(3.4, 3.4, 3.4)
	elif "brick" in low_n:
		mat.albedo_texture = Toon.tex("res://assets/textures/map_landmarks/map_stone_woodcut_ink.png")
		mat.albedo_color = Color(0.68, 0.38, 0.30)
		mat.uv1_scale = Vector3(3.8, 3.8, 3.8)
	elif "sandstone" in low_n or "marble" in low_n or "stone" in low_n:
		mat.albedo_texture = Toon.tex("res://assets/table/stone_floor.png")
		mat.albedo_color = (pal.get("stone_tint", Color(0.76, 0.68, 0.56)) as Color).lerp(accent_col, 0.08)
		mat.uv1_scale = Vector3(3.6, 3.6, 3.6)
	else:
		mat.albedo_texture = Toon.tex("res://assets/textures/map_landmarks/map_deco_woodcut_ink.png")
		mat.albedo_color = accent_col.lightened(0.28)
		mat.uv1_scale = Vector3(2.0, 2.0, 2.0)

	_kit_mat_cache[key] = mat
	return mat


func _apply_woodcut_kit_materials(node: Node, era_id: String, accent_col: Color) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			var scount := mi.mesh.get_surface_count()
			for si in range(scount):
				var surf_mat := mi.get_active_material(si)
				var sname := surf_mat.resource_name if surf_mat != null else ""
				if sname.is_empty():
					sname = mi.name
				mi.set_surface_override_material(si, _get_woodcut_mat_for_slot(sname, era_id, accent_col))
	for ch in node.get_children():
		_apply_woodcut_kit_materials(ch, era_id, accent_col)


func _spawn_kit(kit_key: String, pos: Vector3, rot_y: float, sc: Vector3, parent_n: Node3D, era_id: String, accent_col: Color = Color(0.92, 0.78, 0.44)) -> Node3D:
	var path := str(KIT_PATHS.get(kit_key, ""))
	var inst := _load_glb_kit(path)
	if inst == null:
		return null
	inst.position = pos
	inst.rotation.y = rot_y
	inst.scale = sc
	_apply_woodcut_kit_materials(inst, era_id, accent_col)
	parent_n.add_child(inst)
	return inst


func set_era(era_id: String, encounters: Array = []) -> void:
	var enc_sig := "%s|%d" % [era_id, encounters.size()]
	if _current_era_id == enc_sig and is_instance_valid(_era_root):
		return
	_current_era_id = enc_sig
	_anim_water.clear()
	_anim_flags.clear()
	_anim_fog.clear()
	_landmark_entries.clear()
	if is_instance_valid(_era_root):
		_era_root.queue_free()

	_era_root = Node3D.new()
	_era_root.name = "EraDiorama_%s" % era_id
	_world_root.add_child(_era_root)

	_static_env = Node3D.new()
	_static_env.name = "StaticEnv"
	_era_root.add_child(_static_env)

	_landmarks_root = Node3D.new()
	_landmarks_root.name = "LandmarksRoot"
	_era_root.add_child(_landmarks_root)

	_apply_era_atmosphere(era_id)
	var pts := _compute_world_points(era_id, encounters)
	_build_relief_terrain(era_id)
	_build_horizon_landforms(era_id, pts)

	match era_id:
		"antika":
			_build_antika_world(pts, encounters)
		"rim":
			_build_rim_world(pts, encounters)
		"stredovek":
			_build_stredovek_world(pts, encounters)
		"prohibicia":
			_build_prohibicia_world(pts, encounters)
		_:
			_build_stredovek_world(pts, encounters)

	MeshBatchHelper.merge_static_meshes(_static_env, false, "diorama_static_v4_" + era_id)
	reset_camera(true)


func _apply_era_atmosphere(era_id: String) -> void:
	var pal: Dictionary = ERA_TERRAIN_PALETTES.get(era_id, ERA_TERRAIN_PALETTES["stredovek"])
	if _sky_mat != null:
		_sky_mat.sky_top_color = pal["sky_top"]
		_sky_mat.sky_horizon_color = pal["sky_horizon"]
		_sky_mat.ground_horizon_color = (pal["fog"] as Color)
		_sky_mat.ground_bottom_color = (pal["low"] as Color).darkened(0.55)
	if _env != null:
		_env.fog_light_color = pal["fog"]
		_env.ambient_light_energy = float(pal["ambient_energy"])
	if _sun != null:
		_sun.light_color = pal["sun"]
		_sun.light_energy = float(pal["sun_energy"])


func get_pan_bounds(zoom_val: float = -1.0) -> Rect2:
	var z := _cam_zoom_target if zoom_val < 0.0 else zoom_val
	var half_vis_x := clampf(11.5 / maxf(0.55, z), 5.0, 17.5)
	var half_vis_z := clampf(6.8 / maxf(0.55, z), 3.0, 11.0)
	var max_x := maxf(2.5, WORLD_W * 0.48 - half_vis_x)
	var max_z := maxf(2.0, WORLD_D * 0.46 - half_vis_z)
	return Rect2(-max_x, -max_z, max_x * 2.0, max_z * 2.0)


func _clamp_pan(p: Vector2, zoom_val: float) -> Vector2:
	var b := get_pan_bounds(zoom_val)
	return Vector2(clampf(p.x, b.position.x, b.end.x), clampf(p.y, b.position.y, b.end.y))


func pan_by_screen_delta(delta_px: Vector2) -> void:
	var sz := size
	var vw := maxf(640.0, sz.x if sz.x > 64.0 else 1366.0)
	var world_per_px := (24.0 / maxf(0.55, _cam_zoom)) / vw
	var next_p := _cam_pan_target - Vector2(delta_px.x, delta_px.y) * world_per_px * 1.15
	_cam_pan_target = _clamp_pan(next_p, _cam_zoom_target)
	if UiMotion.is_reduced_motion():
		_cam_pan = _cam_pan_target
		_apply_camera_transform()


func zoom_by_step(steps: float) -> void:
	set_camera_zoom(_cam_zoom_target + steps * 0.14, UiMotion.is_reduced_motion())


func set_camera_zoom(z: float, instant: bool = false) -> void:
	_cam_zoom_target = clampf(z, MIN_ZOOM, MAX_ZOOM)
	_cam_pan_target = _clamp_pan(_cam_pan_target, _cam_zoom_target)
	if instant or UiMotion.is_reduced_motion():
		_cam_zoom = _cam_zoom_target
		_cam_pan = _cam_pan_target
		_apply_camera_transform()


func set_camera_pan(pan: Vector2, instant: bool = false) -> void:
	_cam_pan_target = _clamp_pan(pan, _cam_zoom_target)
	if instant or UiMotion.is_reduced_motion():
		_cam_pan = _cam_pan_target
		_apply_camera_transform()


func focus_landmark(enc_idx: int, instant: bool = false) -> void:
	if enc_idx < 0 or enc_idx >= _landmark_entries.size():
		return
	var wpos: Vector3 = _landmark_entries[enc_idx]["world_pos"]
	set_camera_pan(Vector2(wpos.x, wpos.z), instant)


func reset_camera(instant: bool = false) -> void:
	_cam_zoom_target = DEFAULT_ZOOM
	_cam_pan_target = Vector2.ZERO
	if instant or UiMotion.is_reduced_motion():
		_cam_zoom = _cam_zoom_target
		_cam_pan = _cam_pan_target
		_apply_camera_transform()


func get_camera_state() -> Dictionary:
	return {
		"pan": _cam_pan,
		"pan_target": _cam_pan_target,
		"zoom": _cam_zoom,
		"zoom_target": _cam_zoom_target,
		"min_zoom": MIN_ZOOM,
		"max_zoom": MAX_ZOOM,
		"bounds": get_pan_bounds(_cam_zoom_target),
	}


func get_landmark_world_positions() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for e in _landmark_entries:
		out.append(e["world_pos"] as Vector3)
	return out


func _apply_camera_transform() -> void:
	if not is_instance_valid(_cam):
		return
	var z := maxf(0.45, _cam_zoom)
	var look_pt := Vector3(_cam_pan.x, 0.25, _cam_pan.y)
	_cam.position = look_pt + Vector3(0.0, BASE_CAM_HEIGHT / z, BASE_CAM_Z_BACK / z)
	_cam.look_at(look_pt, Vector3.UP)


func get_landmark_screen_pos(enc_idx: int) -> Vector2:
	if not is_instance_valid(_cam) or _viewport == null:
		return Vector2(-1000.0, -1000.0)
	if enc_idx < 0 or enc_idx >= _landmark_entries.size():
		return Vector2(-1000.0, -1000.0)
	var wpos: Vector3 = _landmark_entries[enc_idx]["world_pos"]
	var target_w := wpos + Vector3(0.0, 0.55, 0.0)
	if _cam.is_position_behind(target_w):
		return Vector2(-1000.0, -1000.0)
	var vp_sz := Vector2(_viewport.size)
	if vp_sz.x <= 1.0 or vp_sz.y <= 1.0:
		return Vector2(-1000.0, -1000.0)
	var sp := _cam.unproject_position(target_w)
	var my_sz := size
	if my_sz.x > 1.0 and my_sz.y > 1.0:
		return Vector2(sp.x * (my_sz.x / vp_sz.x), sp.y * (my_sz.y / vp_sz.y))
	return sp


func update_landmark_visuals(hovered_idx: int, selected_idx: int, states: Array) -> void:
	for i in range(_landmark_entries.size()):
		var entry: Dictionary = _landmark_entries[i]
		var root: Node3D = entry["root"]
		var ring: MeshInstance3D = entry["ring"]
		var flag: MeshInstance3D = entry["flag"]
		var beacon: MeshInstance3D = entry["beacon"]
		var veil: MeshInstance3D = entry["veil"]
		var st: Dictionary = states[i] if i < states.size() and states[i] is Dictionary else {}
		var is_completed := bool(st.get("completed", false))
		var is_unlocked := bool(st.get("unlocked", i == 0))
		var is_optional := bool(st.get("optional", false))
		var is_active := is_unlocked and not is_completed
		var is_sel := (i == selected_idx)
		var is_hov := (i == hovered_idx)

		var base_y: float = float(entry["base_y"])
		var target_scale := 1.13 if is_hov else (1.07 if is_sel else (1.0 if is_unlocked else 0.94))
		root.scale = Vector3.ONE * target_scale
		root.position.y = base_y + (0.08 if is_hov else (0.04 if is_sel else 0.0))

		if is_instance_valid(ring):
			ring.visible = is_hov or is_sel or is_active or is_completed
			var rmat := ring.material_override as StandardMaterial3D
			if rmat:
				if is_completed:
					rmat.albedo_color = Color(0.95, 0.78, 0.28, 0.92 if (is_hov or is_sel) else 0.58)
					rmat.emission = Color(0.95, 0.75, 0.22)
				elif is_optional and is_unlocked:
					rmat.albedo_color = Color(0.32, 0.88, 0.66, 0.90)
					rmat.emission = Color(0.28, 0.82, 0.58)
				else:
					rmat.albedo_color = Color(1.0, 0.84, 0.32, 0.96 if (is_hov or is_sel) else 0.72)
					rmat.emission = Color(0.98, 0.62, 0.20)

		if is_instance_valid(flag):
			flag.visible = is_unlocked
			var fmat := flag.material_override as StandardMaterial3D
			if fmat:
				if is_completed:
					fmat.albedo_color = Color(0.96, 0.78, 0.24)
					fmat.emission = Color(0.55, 0.42, 0.10)
				elif is_optional:
					fmat.albedo_color = Color(0.20, 0.72, 0.52)
					fmat.emission = Color(0.08, 0.35, 0.24)
				else:
					fmat.albedo_color = Color(0.84, 0.20, 0.16)
					fmat.emission = Color(0.38, 0.08, 0.06)

		if is_instance_valid(beacon):
			beacon.visible = is_unlocked
			var bmat := beacon.material_override as StandardMaterial3D
			if bmat:
				if is_completed:
					bmat.albedo_color = Color(1.0, 0.88, 0.36)
					bmat.emission = Color(1.0, 0.80, 0.24)
					bmat.emission_energy_multiplier = 1.65
				else:
					bmat.albedo_color = Color(1.0, 0.70, 0.28)
					bmat.emission = Color(1.0, 0.56, 0.18)
					bmat.emission_energy_multiplier = 1.45 if (is_hov or is_sel) else 1.05

		if is_instance_valid(veil):
			veil.visible = not is_unlocked

	var focus_idx := hovered_idx if (hovered_idx >= 0 and hovered_idx < _landmark_entries.size()) else selected_idx
	if focus_idx >= 0 and focus_idx < _landmark_entries.size():
		_focus_light_target = (_landmark_entries[focus_idx]["world_pos"] as Vector3) + Vector3(0.0, 2.5, 0.7)


func _compute_world_points(era_id: String, encounters: Array) -> Array[Vector3]:
	var pts2d: Array[Vector2] = []
	for i in range(encounters.size()):
		var st: Dictionary = encounters[i]
		var uv: Vector2 = st.get("map_uv", Vector2(0.15 + float(i) * 0.08, 0.5))
		var wx := (uv.x - 0.5) * 35.0
		var wz := (uv.y - 0.50) * 20.5
		pts2d.append(Vector2(wx, wz))

	for _it in range(8):
		for i in range(pts2d.size()):
			for j in range(i + 1, pts2d.size()):
				var diff := pts2d[j] - pts2d[i]
				var d := diff.length()
				if d < MIN_LANDMARK_SEP:
					var push_dir := diff.normalized() if d > 0.01 else Vector2(1.0, 0.35).normalized()
					var overlap := (MIN_LANDMARK_SEP - d) * 0.52
					pts2d[i] -= push_dir * overlap
					pts2d[j] += push_dir * overlap
			pts2d[i].x = clampf(pts2d[i].x, -17.2, 17.2)
			pts2d[i].y = clampf(pts2d[i].y, -10.0, 10.0)

	var pts: Array[Vector3] = []
	for p2 in pts2d:
		var wy := _sample_terrain_h(era_id, p2.x, p2.y)
		pts.append(Vector3(p2.x, wy, p2.y))
	return pts


func _river_center_x(era_id: String, z: float) -> float:
	if era_id == "stredovek":
		return 1.6 + sin(z * 0.24 + 0.4) * 2.2
	if era_id == "antika":
		return 0.4 + cos(z * 0.20) * 1.9
	if era_id == "rim":
		return -12.6 + sin(z * 0.18) * 1.6
	return 13.8 + sin(z * 0.18) * 1.2


func _sample_terrain_h(era_id: String, x: float, z: float) -> float:
	var h := 0.22 + 0.15 * sin(x * 0.20) * cos(z * 0.24) + 0.08 * cos(x * 0.45 - z * 0.35)
	var edge_d := maxf(absf(x) / (WORLD_W * 0.52), absf(z) / (WORLD_D * 0.52))
	var rim_ridge := smoothstep(0.78, 1.35, edge_d) * (2.6 + 0.75 * absf(sin(x * 0.32 + z * 0.28)))
	h += rim_ridge

	if era_id == "stredovek":
		var rx := _river_center_x(era_id, z)
		var rdist := absf(x - rx)
		if rdist < 1.85:
			h -= (1.0 - smoothstep(0.45, 1.85, rdist)) * 0.52
		h += 0.45 * smoothstep(-3.0, -14.0, z) + 0.22 * maxf(0.0, sin(x * 0.38 - 0.6) * cos(z * 0.34))
		h = maxf(-0.26, h)
	elif era_id == "antika":
		var rx := _river_center_x(era_id, z)
		var rdist := absf(x - rx)
		if rdist < 1.9:
			h -= (1.0 - smoothstep(0.45, 1.9, rdist)) * 0.50
		if z < -9.5:
			h -= smoothstep(-9.5, -15.5, z) * 0.42
		h += 0.30 * sin(x * 0.32 + z * 0.22) + 0.14 * absf(sin(x * 0.55))
		h = maxf(-0.26, h)
	elif era_id == "rim":
		if x < -9.0:
			h -= smoothstep(-9.0, -18.0, x) * 0.64
		h += 0.52 * smoothstep(5.0, 18.0, x) + 0.22 * maxf(0.0, sin(x * 0.28) * sin(z * 0.30))
		h = maxf(-0.28, h)
	elif era_id == "prohibicia":
		h = 0.24 + 0.12 * smoothstep(-6.0, -14.0, z)
		if (x > 10.0 and z > -2.5) or z > 8.6:
			h -= 0.44
		h = maxf(-0.24, h)
	return h


func _build_relief_terrain(era_id: String) -> void:
	var cols := 116
	var rows := 78
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	for r in range(rows):
		var v0 := float(r) / float(rows)
		var v1 := float(r + 1) / float(rows)
		var z0 := (v0 - 0.5) * TERRAIN_D
		var z1 := (v1 - 0.5) * TERRAIN_D
		for c in range(cols):
			var u0 := float(c) / float(cols)
			var u1 := float(c + 1) / float(cols)
			var x0 := (u0 - 0.5) * TERRAIN_W
			var x1 := (u1 - 0.5) * TERRAIN_W

			var y00 := _sample_terrain_h(era_id, x0, z0)
			var y10 := _sample_terrain_h(era_id, x1, z0)
			var y01 := _sample_terrain_h(era_id, x0, z1)
			var y11 := _sample_terrain_h(era_id, x1, z1)

			st.set_uv(Vector2(u0, v0)); st.add_vertex(Vector3(x0, y00, z0))
			st.set_uv(Vector2(u1, v0)); st.add_vertex(Vector3(x1, y10, z0))
			st.set_uv(Vector2(u1, v1)); st.add_vertex(Vector3(x1, y11, z1))

			st.set_uv(Vector2(u0, v0)); st.add_vertex(Vector3(x0, y00, z0))
			st.set_uv(Vector2(u1, v1)); st.add_vertex(Vector3(x1, y11, z1))
			st.set_uv(Vector2(u0, v1)); st.add_vertex(Vector3(x0, y01, z1))

	st.generate_normals()
	var terrain := MeshInstance3D.new()
	terrain.name = "TriplanarReliefTerrain"
	terrain.mesh = st.commit()

	var pal: Dictionary = ERA_TERRAIN_PALETTES.get(era_id, ERA_TERRAIN_PALETTES["stredovek"])
	var tmat := ShaderMaterial.new()
	tmat.shader = CAMPAIGN_TERRAIN_SHADER
	tmat.set_shader_parameter("tex_low", Toon.tex("res://assets/map/map_ground.png"))
	tmat.set_shader_parameter("tex_mid", Toon.tex("res://assets/map/outer_grass.png"))
	tmat.set_shader_parameter("tex_slope", Toon.tex("res://assets/map/mountain_rock.png"))
	tmat.set_shader_parameter("col_water_bed", pal["water_bed"])
	tmat.set_shader_parameter("col_low", pal["low"])
	tmat.set_shader_parameter("col_mid", pal["mid"])
	tmat.set_shader_parameter("col_high", pal["high"])
	tmat.set_shader_parameter("col_slope", pal["slope"])
	tmat.set_shader_parameter("tex_scale", 0.14)
	tmat.set_shader_parameter("water_level", 0.02)
	tmat.set_shader_parameter("ridge_height", 1.55)
	tmat.set_shader_parameter("ink_strength", 0.14 if era_id != "prohibicia" else 0.08)
	terrain.material_override = tmat
	_era_root.add_child(terrain)


func _build_horizon_landforms(era_id: String, _pts: Array[Vector3]) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = era_id.hash() + 77
	var ring_spots: Array[Vector2] = []
	for i in range(20):
		var a := float(i) * TAU / 20.0 + rng.randf_range(-0.08, 0.08)
		var rx := cos(a) * rng.randf_range(24.0, 34.0)
		var rz := sin(a) * rng.randf_range(16.0, 23.0)
		if era_id == "rim" and rx < -13.0:
			continue
		if era_id == "prohibicia" and rx > 14.0 and rz > 2.0:
			continue
		ring_spots.append(Vector2(rx, rz))

	for idx in range(ring_spots.size()):
		var p2 := ring_spots[idx]
		var hy := _sample_terrain_h(era_id, p2.x, p2.y) - 0.18
		if era_id == "antika":
			var sc := rng.randf_range(1.6, 2.7)
			_spawn_kit("mesa", Vector3(p2.x, hy, p2.y), rng.randf() * TAU, Vector3(sc, sc * rng.randf_range(0.9, 1.35), sc), _static_env, era_id)
		elif era_id == "prohibicia":
			if p2.y < -4.0 or p2.x < -14.0:
				var th := rng.randf_range(1.4, 2.3)
				_spawn_kit("chicago_tower", Vector3(p2.x, hy, p2.y), rng.randf_range(-0.3, 0.3), Vector3(1.1, th, 1.1), _static_env, era_id)
		else:
			var sc_c := rng.randf_range(1.8, 3.0)
			_spawn_kit("crag", Vector3(p2.x, hy, p2.y), rng.randf() * TAU, Vector3(sc_c, sc_c * rng.randf_range(1.0, 1.5), sc_c), _static_env, era_id)


func _build_smooth_catmull_roads(era_id: String, pts: Array[Vector3], road_col: Color, with_bridges: bool) -> void:
	if pts.size() < 2:
		return
	var road_samples: Array[Vector3] = []
	for i in range(pts.size() - 1):
		var a := pts[i]
		var b := pts[i + 1]
		var p_prev := pts[maxi(0, i - 1)]
		var p_next := pts[mini(pts.size() - 1, i + 2)]
		var segs := maxi(10, int(a.distance_to(b) * 3.0))
		for s in range(segs):
			var t := float(s) / float(segs)
			var p := _catmull_rom(p_prev, a, b, p_next, t)
			p.y = maxf(0.08, _sample_terrain_h(era_id, p.x, p.z) + 0.045)
			road_samples.append(p)
	var last_p := pts[pts.size() - 1]
	last_p.y = maxf(0.08, _sample_terrain_h(era_id, last_p.x, last_p.z) + 0.045)
	road_samples.append(last_p)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half_w := 0.28
	var bridge_cooldown := 0

	for i in range(road_samples.size() - 1):
		var p0 := road_samples[i]
		var p1 := road_samples[i + 1]
		var dir := (p1 - p0)
		dir.y = 0.0
		if dir.length_squared() < 0.0001:
			continue
		dir = dir.normalized()
		var perp := Vector3(-dir.z, 0.0, dir.x) * half_w
		st.set_uv(Vector2(0.0, float(i) * 0.25)); st.add_vertex(p0 - perp)
		st.set_uv(Vector2(1.0, float(i) * 0.25)); st.add_vertex(p0 + perp)
		st.set_uv(Vector2(1.0, float(i + 1) * 0.25)); st.add_vertex(p1 + perp)
		st.set_uv(Vector2(0.0, float(i) * 0.25)); st.add_vertex(p0 - perp)
		st.set_uv(Vector2(1.0, float(i + 1) * 0.25)); st.add_vertex(p1 + perp)
		st.set_uv(Vector2(0.0, float(i + 1) * 0.25)); st.add_vertex(p1 - perp)

		if with_bridges and bridge_cooldown <= 0 and absf(p0.x - _river_center_x(era_id, p0.z)) < 0.85:
			bridge_cooldown = 10
			var yaw := atan2(dir.x, dir.z) + PI * 0.5
			var b_kit := "chicago_rail" if era_id == "prohibicia" else "medieval_bridge"
			_spawn_kit(b_kit, Vector3(p0.x, -0.04, p0.z), yaw, Vector3(0.75, 0.72, 0.72), _static_env, era_id)
		elif bridge_cooldown > 0:
			bridge_cooldown -= 1

	st.generate_normals()
	var road_mi := MeshInstance3D.new()
	road_mi.name = "SmoothCatmullRoad"
	road_mi.mesh = st.commit()
	var rmat := StandardMaterial3D.new()
	rmat.albedo_texture = Toon.tex("res://assets/textures/map_landmarks/map_stone_woodcut_ink.png")
	rmat.albedo_color = road_col.lightened(0.24)
	rmat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	rmat.roughness = 0.88
	road_mi.material_override = rmat
	road_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_era_root.add_child(road_mi)


func _build_river_band(era_id: String, deep_col: Color, shallow_col: Color) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 64
	var z_min := -TERRAIN_D * 0.48
	var z_max := TERRAIN_D * 0.48
	var hw := 1.45
	for i in range(segs):
		var z0 := lerpf(z_min, z_max, float(i) / float(segs))
		var z1 := lerpf(z_min, z_max, float(i + 1) / float(segs))
		var x0 := _river_center_x(era_id, z0)
		var x1 := _river_center_x(era_id, z1)
		st.set_uv(Vector2(0.0, float(i) * 0.1)); st.add_vertex(Vector3(x0 - hw, 0.0, z0))
		st.set_uv(Vector2(1.0, float(i) * 0.1)); st.add_vertex(Vector3(x0 + hw, 0.0, z0))
		st.set_uv(Vector2(1.0, float(i + 1) * 0.1)); st.add_vertex(Vector3(x1 + hw, 0.0, z1))
		st.set_uv(Vector2(0.0, float(i) * 0.1)); st.add_vertex(Vector3(x0 - hw, 0.0, z0))
		st.set_uv(Vector2(1.0, float(i + 1) * 0.1)); st.add_vertex(Vector3(x1 + hw, 0.0, z1))
		st.set_uv(Vector2(0.0, float(i + 1) * 0.1)); st.add_vertex(Vector3(x1 - hw, 0.0, z1))
	st.generate_normals()
	var river := MeshInstance3D.new()
	river.name = "AnimRiver"
	river.mesh = st.commit()
	var rmat := ShaderMaterial.new()
	rmat.shader = OCEAN_WATER_SHADER
	rmat.set_shader_parameter("deep_col", deep_col)
	rmat.set_shader_parameter("shallow_col", shallow_col)
	rmat.set_shader_parameter("wave_amp", 0.03)
	rmat.set_shader_parameter("wave_freq", 0.65)
	river.material_override = rmat
	river.position.y = -0.02
	_era_root.add_child(river)
	_anim_water.append(river)


func _is_clear_of_landmarks(x: float, z: float, pts: Array[Vector3], min_d: float) -> bool:
	for p in pts:
		if Vector2(x, z).distance_to(Vector2(p.x, p.z)) < min_d:
			return false
	return true


func _build_antika_world(pts: Array[Vector3], encounters: Array) -> void:
	_build_river_band("antika", Color(0.06, 0.24, 0.30, 1.0), Color(0.14, 0.42, 0.44, 1.0))
	_build_smooth_catmull_roads("antika", pts, Color(0.74, 0.60, 0.38), false)

	var rng := RandomNumberGenerator.new()
	rng.seed = 2050
	for _i in range(74):
		var px := rng.randf_range(-20.0, 20.0)
		var pz := rng.randf_range(-12.5, 12.5)
		if not _is_clear_of_landmarks(px, pz, pts, 2.0):
			continue
		var py := _sample_terrain_h("antika", px, pz)
		var rdist := absf(px - _river_center_x("antika", pz))
		if rdist > 1.30 and rdist < 4.8:
			var sc := rng.randf_range(0.42, 0.66)
			_spawn_kit("palm", Vector3(px, py - 0.04, pz), rng.randf() * TAU, Vector3.ONE * sc, _static_env, "antika")
		elif rdist > 5.4 and rng.randf() < 0.24:
			var sm := rng.randf_range(0.36, 0.62)
			_spawn_kit("mesa", Vector3(px, py - 0.06, pz), rng.randf() * TAU, Vector3(sm, sm * 0.82, sm), _static_env, "antika")

	for _vi in range(8):
		var vx := rng.randf_range(-15.5, 15.5)
		var vz := rng.randf_range(-9.5, 9.5)
		var rdist := absf(vx - _river_center_x("antika", vz))
		if rdist < 2.2 or rdist > 6.5 or not _is_clear_of_landmarks(vx, vz, pts, 2.5):
			continue
		var vy := _sample_terrain_h("antika", vx, vz)
		_spawn_kit("egypt_village", Vector3(vx, vy - 0.04, vz), rng.randf() * TAU, Vector3.ONE * rng.randf_range(0.34, 0.46), _static_env, "antika")

	for i in range(pts.size()):
		var eid := str((encounters[i] as Dictionary).get("id", "")) if i < encounters.size() else ""
		_build_era_landmark("antika", i, eid, pts[i])


func _build_rim_world(pts: Array[Vector3], encounters: Array) -> void:
	# Western Mediterranean Sea
	var sea := MeshInstance3D.new()
	sea.name = "AnimRiver"
	var sm := PlaneMesh.new()
	sm.size = Vector2(36.0, TERRAIN_D)
	sm.subdivide_width = 24
	sm.subdivide_depth = 32
	sea.mesh = sm
	var smat := ShaderMaterial.new()
	smat.shader = OCEAN_WATER_SHADER
	smat.set_shader_parameter("deep_col", Color(0.05, 0.18, 0.30, 1.0))
	smat.set_shader_parameter("shallow_col", Color(0.14, 0.38, 0.46, 1.0))
	smat.set_shader_parameter("wave_amp", 0.06)
	sea.material_override = smat
	sea.position = Vector3(-28.0, -0.02, 0.0)
	_era_root.add_child(sea)
	_anim_water.append(sea)

	_build_smooth_catmull_roads("rim", pts, Color(0.68, 0.62, 0.54), false)

	# Monumental Aqueduct spanning northern valley
	for ai in range(3):
		var ax := -6.2 + float(ai) * 2.55
		var az := -6.8
		var ay := _sample_terrain_h("rim", ax, az) - 0.08
		_spawn_kit("rome_aqueduct", Vector3(ax, ay, az), 0.08, Vector3.ONE * 0.78, _static_env, "rim")

	var rng := RandomNumberGenerator.new()
	rng.seed = 44
	for _i in range(86):
		var cx := rng.randf_range(-9.5, 20.5)
		var cz := rng.randf_range(-12.5, 12.5)
		if not _is_clear_of_landmarks(cx, cz, pts, 2.0):
			continue
		var cy := _sample_terrain_h("rim", cx, cz)
		if rng.randf() < 0.84:
			var sc := rng.randf_range(0.38, 0.64)
			_spawn_kit("cypress", Vector3(cx, cy - 0.04, cz), rng.randf() * TAU, Vector3(sc, sc * 1.15, sc), _static_env, "rim")
		else:
			var sv := rng.randf_range(0.34, 0.46)
			_spawn_kit("rome_villa", Vector3(cx, cy - 0.04, cz), rng.randf() * TAU, Vector3.ONE * sv, _static_env, "rim")

	for i in range(pts.size()):
		var eid := str((encounters[i] as Dictionary).get("id", "")) if i < encounters.size() else ""
		_build_era_landmark("rim", i, eid, pts[i])


func _build_stredovek_world(pts: Array[Vector3], encounters: Array) -> void:
	_build_river_band("stredovek", Color(0.06, 0.16, 0.24, 1.0), Color(0.14, 0.30, 0.36, 1.0))
	_build_smooth_catmull_roads("stredovek", pts, Color(0.64, 0.54, 0.40), true)

	var rng := RandomNumberGenerator.new()
	rng.seed = 1348
	for _ti in range(118):
		var tx := rng.randf_range(-20.5, 20.5)
		var tz := rng.randf_range(-12.5, 12.5)
		if absf(tx - _river_center_x("stredovek", tz)) < 1.65:
			continue
		if not _is_clear_of_landmarks(tx, tz, pts, 2.0):
			continue
		var ty := _sample_terrain_h("stredovek", tx, tz)
		if ty > 1.25:
			var scr := rng.randf_range(0.45, 0.85)
			_spawn_kit("crag", Vector3(tx, ty - 0.06, tz), rng.randf() * TAU, Vector3(scr, scr * 0.85, scr), _static_env, "stredovek")
			continue
		var sc := rng.randf_range(0.36, 0.58)
		var kit_t := "pine" if rng.randf() < 0.68 else "oak"
		_spawn_kit(kit_t, Vector3(tx, ty - 0.04, tz), rng.randf() * TAU, Vector3.ONE * sc, _static_env, "stredovek")

	for _vi in range(10):
		var vx := rng.randf_range(-16.0, 16.0)
		var vz := rng.randf_range(-9.5, 9.5)
		if absf(vx - _river_center_x("stredovek", vz)) < 1.85 or not _is_clear_of_landmarks(vx, vz, pts, 2.3):
			continue
		var vy := _sample_terrain_h("stredovek", vx, vz)
		if vy < 0.85:
			_spawn_kit("medieval_village", Vector3(vx, vy - 0.04, vz), rng.randf() * TAU, Vector3.ONE * rng.randf_range(0.34, 0.44), _static_env, "stredovek")

	for fx in [-12.0, -3.5, 5.5, 13.0]:
		var fog := MeshInstance3D.new()
		fog.name = "AnimFog"
		var fm := PlaneMesh.new(); fm.size = Vector2(6.2, 2.2)
		fog.mesh = fm
		var fmat := StandardMaterial3D.new()
		fmat.albedo_color = Color(0.94, 0.90, 0.82, 0.11)
		fmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		fog.material_override = fmat
		fog.position = Vector3(fx, 1.25, -9.2)
		_era_root.add_child(fog)
		_anim_fog.append(fog)

	for i in range(pts.size()):
		var eid := str((encounters[i] as Dictionary).get("id", "")) if i < encounters.size() else ""
		_build_era_landmark("stredovek", i, eid, pts[i])


func _build_prohibicia_world(pts: Array[Vector3], encounters: Array) -> void:
	# Lake Michigan & Chicago Harbor water
	var lake := MeshInstance3D.new()
	lake.name = "AnimRiver"
	var lm := PlaneMesh.new()
	lm.size = Vector2(TERRAIN_W, TERRAIN_D)
	lm.subdivide_width = 24
	lm.subdivide_depth = 20
	lake.mesh = lm
	var lmat := ShaderMaterial.new()
	lmat.shader = OCEAN_WATER_SHADER
	lmat.set_shader_parameter("deep_col", Color(0.04, 0.08, 0.15, 1.0))
	lmat.set_shader_parameter("shallow_col", Color(0.10, 0.18, 0.28, 1.0))
	lmat.set_shader_parameter("foam_col", Color(0.55, 0.60, 0.68, 1.0))
	lmat.set_shader_parameter("wave_amp", 0.04)
	lake.material_override = lmat
	lake.position = Vector3(0.0, -0.02, 0.0)
	_era_root.add_child(lake)
	_anim_water.append(lake)

	_build_smooth_catmull_roads("prohibicia", pts, Color(0.28, 0.27, 0.30), true)

	var rng := RandomNumberGenerator.new()
	rng.seed = 1929
	# Surrounding 1920s brick city district blocks & skyscrapers
	var block_kits := ["chicago_warehouse", "chicago_speakeasy", "chicago_tower"]
	for _bi in range(28):
		var bx := rng.randf_range(-18.5, 9.8)
		var bz := rng.randf_range(-10.8, 7.6)
		if not _is_clear_of_landmarks(bx, bz, pts, 2.25):
			continue
		var by := _sample_terrain_h("prohibicia", bx, bz)
		if by < 0.06:
			continue
		var kit_c: String = block_kits[rng.randi() % block_kits.size()]
		var sc := rng.randf_range(0.38, 0.54)
		_spawn_kit(kit_c, Vector3(bx, by - 0.03, bz), float(rng.randi() % 4) * (PI * 0.5), Vector3.ONE * sc, _static_env, "prohibicia")

	# Elevated L-train steel truss spans across downtown North
	for ri in range(3):
		var rx := -12.0 + float(ri) * 5.2
		var rz := -7.2
		var ry := _sample_terrain_h("prohibicia", rx, rz) - 0.04
		if _is_clear_of_landmarks(rx, rz, pts, 1.8):
			_spawn_kit("chicago_rail", Vector3(rx, ry, rz), 0.12, Vector3.ONE * 0.72, _static_env, "prohibicia")

	# Warm golden 1920s avenue streetlamp globes illuminating boulevards
	var lamp_mesh := SphereMesh.new(); lamp_mesh.radius = 0.09; lamp_mesh.height = 0.18
	var lamp_mat := StandardMaterial3D.new()
	lamp_mat.albedo_color = Color(1.0, 0.86, 0.42); lamp_mat.emission_enabled = true
	lamp_mat.emission = Color(1.0, 0.76, 0.24); lamp_mat.emission_energy_multiplier = 2.0
	lamp_mesh.surface_set_material(0, lamp_mat)
	var post_mesh := CylinderMesh.new(); post_mesh.top_radius = 0.025; post_mesh.bottom_radius = 0.04; post_mesh.height = 0.42; post_mesh.radial_segments = 6
	post_mesh.surface_set_material(0, _get_woodcut_mat_for_slot("mat_steel", "prohibicia", Color.WHITE))
	var lamp_xf: Array[Transform3D] = []
	var post_xf: Array[Transform3D] = []
	for _li in range(42):
		var lx := rng.randf_range(-17.8, 9.5)
		var lz := rng.randf_range(-10.2, 7.2)
		if not _is_clear_of_landmarks(lx, lz, pts, 1.45):
			continue
		var ly := _sample_terrain_h("prohibicia", lx, lz)
		if ly < 0.06:
			continue
		post_xf.append(Transform3D(Basis(), Vector3(lx, ly + 0.21, lz)))
		lamp_xf.append(Transform3D(Basis(), Vector3(lx, ly + 0.45, lz)))
	_spawn_multimesh(post_xf, post_mesh)
	_spawn_multimesh(lamp_xf, lamp_mesh)

	for i in range(pts.size()):
		var eid := str((encounters[i] as Dictionary).get("id", "")) if i < encounters.size() else ""
		_build_era_landmark("prohibicia", i, eid, pts[i])


func _build_era_landmark(era_id: String, idx: int, _enc_id: String, wpos: Vector3) -> void:
	var root := Node3D.new()
	root.name = "Landmark_%d" % idx
	root.position = wpos
	_landmarks_root.add_child(root)

	var accent := Color(0.92, 0.76, 0.36) if era_id != "prohibicia" else Color(0.84, 0.68, 0.38)
	var is_boss := (idx == 9)

	# Carved stone foundation plaza flush on terrain
	var plinth := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 1.05 if is_boss else 0.88
	pm.bottom_radius = 1.24 if is_boss else 1.04
	pm.height = 0.24
	pm.radial_segments = 16
	plinth.mesh = pm
	plinth.material_override = _get_woodcut_mat_for_slot("mat_stone", era_id, accent)
	plinth.position = Vector3(0.0, 0.04, 0.0)
	root.add_child(plinth)

	# Burnished gold selection aura ring
	var ring := MeshInstance3D.new()
	var rm := TorusMesh.new()
	rm.inner_radius = 1.08 if is_boss else 0.94
	rm.outer_radius = 1.26 if is_boss else 1.12
	rm.rings = 32
	rm.ring_segments = 8
	ring.mesh = rm; ring.scale.y = 0.35; ring.position = Vector3(0.0, 0.09, 0.0)
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(1.0, 0.84, 0.32, 0.85)
	rmat.emission_enabled = true; rmat.emission = Color(1.0, 0.74, 0.24); rmat.emission_energy_multiplier = 1.2
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring.material_override = rmat
	root.add_child(ring)

	var model_height := 1.65
	var mon := Node3D.new()
	mon.name = "MonumentStatic"
	root.add_child(mon)

	var kit_choice := _pick_landmark_kit(era_id, idx)
	if is_boss:
		var boss_glb := _load_glb_kit(str(BOSS_GLB_PATHS.get(era_id, "")))
		if boss_glb != null:
			boss_glb.scale = Vector3.ONE * 0.60
			boss_glb.position = Vector3(0.0, 0.16, 0.0)
			_apply_woodcut_kit_materials(boss_glb, era_id, accent)
			mon.add_child(boss_glb)
			model_height = 2.45
		else:
			_spawn_kit(kit_choice, Vector3(0.0, 0.15, 0.0), 0.2, Vector3.ONE * 0.85, mon, era_id, accent)
	else:
		var sc_l := 0.74 if kit_choice in ["egypt_lighthouse", "chicago_tower", "rome_colosseum", "medieval_castle"] else 0.78
		var yaw_l := float((idx * 37) % 100) * 0.02 - 0.8
		_spawn_kit(kit_choice, Vector3(0.0, 0.14, 0.0), yaw_l, Vector3.ONE * sc_l, mon, era_id, accent)

	# Heraldic banner pole + subtle brazier lantern
	var pole := MeshInstance3D.new()
	var pom := CylinderMesh.new(); pom.top_radius = 0.025; pom.bottom_radius = 0.036; pom.height = 1.05; pom.radial_segments = 6
	pole.mesh = pom; pole.material_override = Toon.mat(Color(0.24, 0.16, 0.10), "", 0.0)
	pole.position = Vector3(0.64, 0.54, 0.46)
	root.add_child(pole)

	var flag := MeshInstance3D.new()
	var flm := BoxMesh.new(); flm.size = Vector3(0.46, 0.22, 0.04)
	flag.mesh = flm
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color(0.84, 0.20, 0.16); fmat.emission_enabled = true; fmat.emission = Color(0.32, 0.08, 0.06)
	flag.material_override = fmat
	flag.position = Vector3(0.86, 0.90, 0.46)
	root.add_child(flag)
	_anim_flags.append(flag)

	var brazier_stand := MeshInstance3D.new()
	var bsm := CylinderMesh.new(); bsm.top_radius = 0.08; bsm.bottom_radius = 0.12; bsm.height = 0.34; bsm.radial_segments = 6
	brazier_stand.mesh = bsm; brazier_stand.material_override = Toon.pbr(Color(0.28, 0.22, 0.16), "", 0.55, 0.45)
	brazier_stand.position = Vector3(-0.62, 0.24, 0.46)
	root.add_child(brazier_stand)

	var beacon := MeshInstance3D.new()
	var bm := CylinderMesh.new(); bm.top_radius = 0.11; bm.bottom_radius = 0.06; bm.height = 0.14; bm.radial_segments = 6
	beacon.mesh = bm
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(1.0, 0.82, 0.34); bmat.emission_enabled = true; bmat.emission = Color(1.0, 0.68, 0.22)
	beacon.material_override = bmat
	beacon.position = Vector3(-0.62, 0.46, 0.46)
	root.add_child(beacon)

	var veil := MeshInstance3D.new()
	var vm := SphereMesh.new(); vm.radius = 0.86; vm.height = 1.25; vm.radial_segments = 14; vm.rings = 6
	veil.mesh = vm
	var vmat := StandardMaterial3D.new()
	vmat.albedo_color = Color(0.18, 0.15, 0.12, 0.30); vmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; vmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	veil.material_override = vmat; veil.position = Vector3(0.0, maxf(0.45, model_height * 0.42), 0.0)
	veil.visible = false
	root.add_child(veil)

	_landmark_entries.append({
		"root": root,
		"ring": ring,
		"flag": flag,
		"beacon": beacon,
		"veil": veil,
		"world_pos": wpos,
		"base_y": wpos.y,
	})


func _pick_landmark_kit(era_id: String, idx: int) -> String:
	match era_id:
		"antika":
			var opts_a := ["egypt_village", "egypt_temple", "egypt_village", "egypt_temple", "egypt_pyramid", "egypt_lighthouse", "egypt_temple", "egypt_village", "egypt_lighthouse", "egypt_pyramid"]
			return opts_a[idx % opts_a.size()]
		"rim":
			var opts_r := ["rome_villa", "rome_temple", "rome_aqueduct", "rome_villa", "rome_temple", "rome_aqueduct", "rome_colosseum", "rome_temple", "rome_villa", "rome_colosseum"]
			return opts_r[idx % opts_r.size()]
		"stredovek":
			var opts_s := ["medieval_village", "medieval_bridge", "medieval_village", "medieval_mine", "medieval_castle", "medieval_village", "medieval_bridge", "medieval_mine", "medieval_castle", "medieval_castle"]
			return opts_s[idx % opts_s.size()]
		"prohibicia":
			var opts_p := ["chicago_speakeasy", "chicago_warehouse", "chicago_speakeasy", "chicago_rail", "chicago_tower", "chicago_warehouse", "chicago_speakeasy", "chicago_rail", "chicago_tower", "chicago_tower"]
			return opts_p[idx % opts_p.size()]
		_:
			return "medieval_castle"


func _spawn_multimesh(xforms: Array[Transform3D], mesh: Mesh) -> void:
	if xforms.is_empty():
		return
	var mmi := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i in range(xforms.size()):
		mm.set_instance_transform(i, xforms[i])
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_era_root.add_child(mmi)


func _process(delta: float) -> void:
	if not visible:
		return
	if UiMotion.is_reduced_motion():
		_cam_pan = _cam_pan_target
		_cam_zoom = _cam_zoom_target
	else:
		var k := 1.0 - exp(-9.0 * delta)
		_cam_pan = _cam_pan.lerp(_cam_pan_target, k)
		_cam_zoom = lerpf(_cam_zoom, _cam_zoom_target, k)
	_apply_camera_transform()

	if is_instance_valid(_focus_light):
		_focus_light.position = _focus_light.position.lerp(_focus_light_target, clampf(delta * 8.0, 0.0, 1.0))
	if UiMotion.is_reduced_motion():
		return
	_time += delta
	for w in _anim_water:
		if is_instance_valid(w):
			w.position.y = -0.02 + sin(_time * 1.4) * 0.012
	for fi in range(_anim_flags.size()):
		var fl := _anim_flags[fi]
		if is_instance_valid(fl) and fl.visible:
			fl.rotation.y = sin(_time * 4.2 + float(fi) * 1.3) * 0.22
	for fgi in range(_anim_fog.size()):
		var fg := _anim_fog[fgi]
		if is_instance_valid(fg):
			fg.position.x += sin(_time * 0.3 + float(fgi)) * 0.002


static func _catmull_rom(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, t: float) -> Vector3:
	var t2 := t * t
	var t3 := t2 * t
	return 0.5 * (
		(2.0 * p1) +
		(-p0 + p2) * t +
		(2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 +
		(-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3
	)
