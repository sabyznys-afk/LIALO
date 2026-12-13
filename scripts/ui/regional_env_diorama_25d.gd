class_name RegionalEnvDiorama25D
extends SubViewportContainer
## LIALO v0.5.1 — Large Explorable 2.5D Historical Landscape & Landmark Diorama.
## Features a 44x28 world-unit sculpted relief terrain textured with bespoke
## 2560x1440 hand-painted Renaissance woodcut+gouache terrain art, smooth
## Catmull-Rom cartographic roads, detailed multi-part era landmarks,
## native-resolution MSAA_4X SubViewport, and smooth pan/zoom camera controls.

const MeshBatchHelper := preload("res://scripts/core/mesh_batch_helper.gd")
const UiMotion := preload("res://scripts/ui/ui_motion.gd")
const Toon := preload("res://scripts/toon_style.gd")

const WORLD_W := 44.0
const WORLD_D := 28.0
const MIN_LANDMARK_SEP := 4.8

const MIN_ZOOM := 0.68
const MAX_ZOOM := 1.75
const DEFAULT_ZOOM := 1.16

const BASE_CAM_HEIGHT := 13.8
const BASE_CAM_Z_BACK := 11.2

const TERRAIN_TEX_PATHS := {
	"antika": "res://assets/maps/terrain_antika.png",
	"rim": "res://assets/maps/terrain_rim.png",
	"stredovek": "res://assets/maps/terrain_stredovek.png",
	"prohibicia": "res://assets/maps/terrain_prohibicia.png",
}

const BOSS_GLB_PATHS := {
	"antika": "res://assets/models/map/landmark_antika.glb",
	"rim": "res://assets/models/map/landmark_rim.glb",
	"stredovek": "res://assets/models/map/landmark_stredovek.glb",
	"prohibicia": "res://assets/models/map/landmark_prohibicia.glb",
}

var _viewport: SubViewport
var _world_root: Node3D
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
	# SubViewportContainer.stretch = true automatically syncs _viewport.size to physical resolution (1366x768 or 1920x1080).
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

	_env = Environment.new()
	_env.background_mode = Environment.BG_COLOR
	_env.background_color = Color(0.11, 0.09, 0.06)
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = Color(0.88, 0.82, 0.72)
	_env.ambient_light_energy = 0.72
	_env.tonemap_mode = Environment.TONE_MAPPER_ACES
	_env.fog_enabled = true
	_env.fog_light_color = Color(0.66, 0.58, 0.46)
	_env.fog_density = 0.0045
	_world_env = WorldEnvironment.new()
	_world_env.environment = _env
	_world_root.add_child(_world_env)

	_sun = DirectionalLight3D.new()
	_sun.rotation_degrees = Vector3(-52.0, 26.0, 0.0)
	_sun.light_energy = 1.05
	_sun.shadow_enabled = true
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	_sun.directional_shadow_max_distance = 62.0
	_sun.shadow_blur = 1.6
	_sun.shadow_opacity = 0.52
	_world_root.add_child(_sun)

	_focus_light = OmniLight3D.new()
	_focus_light.light_color = Color(1.0, 0.86, 0.52)
	_focus_light.light_energy = 1.35
	_focus_light.omni_range = 6.2
	_focus_light.shadow_enabled = false
	_focus_light.position = Vector3(0.0, 2.4, 0.0)
	_world_root.add_child(_focus_light)

	_cam = Camera3D.new()
	_cam.fov = 42.0
	_world_root.add_child(_cam)
	_apply_camera_transform()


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

	var pts := _compute_world_points(era_id, encounters)
	_build_relief_terrain(era_id)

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

	MeshBatchHelper.merge_static_meshes(_static_env, false, "diorama_static_v3_" + era_id)
	reset_camera(true)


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

	# Deterministic repulsion pass guaranteeing >= MIN_LANDMARK_SEP separation across large world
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
	var h := 0.16 + 0.14 * sin(x * 0.22) * cos(z * 0.26)
	var edge_d := maxf(absf(x) / (WORLD_W * 0.52), absf(z) / (WORLD_D * 0.52))
	var rim_ridge := smoothstep(0.72, 1.05, edge_d) * (1.35 + 0.40 * absf(sin(x * 0.4 + z * 0.35)))
	h += rim_ridge

	if era_id == "stredovek":
		var rx := _river_center_x(era_id, z)
		var rdist := absf(x - rx)
		if rdist < 1.8:
			h -= (1.0 - smoothstep(0.45, 1.8, rdist)) * 0.46
		h += 0.38 * smoothstep(-3.0, -10.5, z) + 0.18 * maxf(0.0, sin(x * 0.38 - 0.6) * cos(z * 0.34))
		h = maxf(-0.22, h)
	elif era_id == "antika":
		var rx := _river_center_x(era_id, z)
		var rdist := absf(x - rx)
		if rdist < 1.7:
			h -= (1.0 - smoothstep(0.42, 1.7, rdist)) * 0.42
		if z < -8.8:
			h -= smoothstep(-8.8, -12.5, z) * 0.36
		h += 0.24 * sin(x * 0.42 + z * 0.26)
		h = maxf(-0.22, h)
	elif era_id == "rim":
		if x < -9.2:
			h -= smoothstep(-9.2, -16.0, x) * 0.52
		h += 0.42 * smoothstep(5.0, 15.0, x) + 0.20 * maxf(0.0, sin(x * 0.28) * sin(z * 0.30))
		h = maxf(-0.24, h)
	elif era_id == "prohibicia":
		h = 0.22 + 0.10 * smoothstep(-6.0, -11.5, z)
		if (x > 10.2 and z > -2.5) or z > 8.2:
			h -= 0.40
		h = maxf(-0.20, h)
	return h


func _build_relief_terrain(era_id: String) -> void:
	var cols := 112
	var rows := 72
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	for r in range(rows):
		var v0 := float(r) / float(rows)
		var v1 := float(r + 1) / float(rows)
		var z0 := (v0 - 0.5) * WORLD_D
		var z1 := (v1 - 0.5) * WORLD_D
		for c in range(cols):
			var u0 := float(c) / float(cols)
			var u1 := float(c + 1) / float(cols)
			var x0 := (u0 - 0.5) * WORLD_W
			var x1 := (u1 - 0.5) * WORLD_W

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
	terrain.name = "PaintedReliefTerrain"
	terrain.mesh = st.commit()
	var tmat := StandardMaterial3D.new()
	var tex_p := str(TERRAIN_TEX_PATHS.get(era_id, "res://assets/maps/terrain_stredovek.png"))
	var t_tex := Toon.tex(tex_p)
	if t_tex != null:
		tmat.albedo_texture = t_tex
		tmat.albedo_color = Color(0.98, 0.96, 0.92)
		tmat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	else:
		tmat.albedo_color = Color(0.55, 0.48, 0.34)
	tmat.roughness = 0.88
	tmat.metallic = 0.0
	terrain.material_override = tmat
	_era_root.add_child(terrain)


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
			p.y = maxf(0.06, _sample_terrain_h(era_id, p.x, p.z) + 0.04)
			road_samples.append(p)
	var last_p := pts[pts.size() - 1]
	last_p.y = maxf(0.06, _sample_terrain_h(era_id, last_p.x, last_p.z) + 0.04)
	road_samples.append(last_p)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half_w := 0.24
	var stone_mat := Toon.mat(Color(0.62, 0.56, 0.46), "", 0.0)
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
		st.add_vertex(p0 - perp); st.add_vertex(p0 + perp); st.add_vertex(p1 + perp)
		st.add_vertex(p0 - perp); st.add_vertex(p1 + perp); st.add_vertex(p1 - perp)

		if with_bridges and bridge_cooldown <= 0 and absf(p0.x - _river_center_x(era_id, p0.z)) < 0.72:
			bridge_cooldown = 8
			var yaw := atan2(dir.x, dir.z)
			var deck := MeshInstance3D.new()
			var bm := BoxMesh.new(); bm.size = Vector3(1.85, 0.16, 0.68)
			deck.mesh = bm; deck.material_override = stone_mat
			deck.position = Vector3(p0.x, 0.18, p0.z)
			deck.rotation.y = yaw + PI * 0.5
			_static_env.add_child(deck)
			for px in [-0.66, 0.66]:
				var pier := MeshInstance3D.new()
				var pm := BoxMesh.new(); pm.size = Vector3(0.28, 0.34, 0.66)
				pier.mesh = pm; pier.material_override = stone_mat
				pier.position = Vector3(p0.x, 0.04, p0.z) + Vector3(px, 0.0, 0.0).rotated(Vector3.UP, yaw + PI * 0.5)
				_static_env.add_child(pier)
		elif bridge_cooldown > 0:
			bridge_cooldown -= 1

	st.generate_normals()
	var road_mi := MeshInstance3D.new()
	road_mi.name = "SmoothCatmullRoad"
	road_mi.mesh = st.commit()
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = road_col
	rmat.roughness = 0.90
	road_mi.material_override = rmat
	road_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_era_root.add_child(road_mi)


func _build_river_band(era_id: String, water_col: Color) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 44
	var z_min := -WORLD_D * 0.48
	var z_max := WORLD_D * 0.48
	var hw := 1.05
	for i in range(segs):
		var z0 := lerpf(z_min, z_max, float(i) / float(segs))
		var z1 := lerpf(z_min, z_max, float(i + 1) / float(segs))
		var x0 := _river_center_x(era_id, z0)
		var x1 := _river_center_x(era_id, z1)
		st.add_vertex(Vector3(x0 - hw, 0.0, z0))
		st.add_vertex(Vector3(x0 + hw, 0.0, z0))
		st.add_vertex(Vector3(x1 + hw, 0.0, z1))
		st.add_vertex(Vector3(x0 - hw, 0.0, z0))
		st.add_vertex(Vector3(x1 + hw, 0.0, z1))
		st.add_vertex(Vector3(x1 - hw, 0.0, z1))
	st.generate_normals()
	var river := MeshInstance3D.new()
	river.name = "AnimRiver"
	river.mesh = st.commit()
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(water_col.r, water_col.g, water_col.b, 0.56)
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.roughness = 0.14
	rmat.metallic = 0.24
	river.material_override = rmat
	river.position.y = -0.02
	_era_root.add_child(river)
	_anim_water.append(river)


func _is_clear_of_landmarks(x: float, z: float, pts: Array[Vector3], min_d: float) -> bool:
	for p in pts:
		if Vector2(x, z).distance_to(Vector2(p.x, p.z)) < min_d:
			return false
	return true


func _build_stredovek_world(pts: Array[Vector3], encounters: Array) -> void:
	_sun.light_color = Color(1.0, 0.91, 0.76)
	_sun.light_energy = 1.02
	_env.ambient_light_color = Color(0.76, 0.72, 0.62)
	_env.background_color = Color(0.14, 0.12, 0.09)
	_env.fog_light_color = Color(0.72, 0.68, 0.58)

	_build_river_band("stredovek", Color(0.18, 0.38, 0.48))
	_build_smooth_catmull_roads("stredovek", pts, Color(0.68, 0.60, 0.45), true)

	var rng := RandomNumberGenerator.new()
	rng.seed = 1348
	var spruce_xforms: Array[Transform3D] = []
	var oak_xforms: Array[Transform3D] = []
	var rock_xforms: Array[Transform3D] = []
	var village_xforms: Array[Transform3D] = []
	var roof_xforms: Array[Transform3D] = []

	for _ti in range(420):
		var tx := rng.randf_range(-19.5, 19.5)
		var tz := rng.randf_range(-11.8, 11.8)
		if absf(tx - _river_center_x("stredovek", tz)) < 1.55:
			continue
		if not _is_clear_of_landmarks(tx, tz, pts, 2.0):
			continue
		var ty := _sample_terrain_h("stredovek", tx, tz)
		if ty > 1.05:
			var sc_r := rng.randf_range(0.32, 0.72)
			rock_xforms.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc_r, sc_r * 0.75, sc_r)), Vector3(tx, ty + sc_r * 0.25, tz)))
			continue
		var sc := rng.randf_range(0.28, 0.56)
		var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc, sc * rng.randf_range(1.4, 2.1), sc))
		if rng.randf() < 0.65:
			spruce_xforms.append(Transform3D(b, Vector3(tx, ty + sc * 0.85, tz)))
		else:
			oak_xforms.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc * 1.15, sc * 0.95, sc * 1.15)), Vector3(tx, ty + sc * 0.52, tz)))

	for _vi in range(36):
		var vx := rng.randf_range(-16.0, 16.0)
		var vz := rng.randf_range(-9.5, 9.5)
		if absf(vx - _river_center_x("stredovek", vz)) < 1.65 or not _is_clear_of_landmarks(vx, vz, pts, 2.1):
			continue
		var vy := _sample_terrain_h("stredovek", vx, vz)
		if vy < 0.70:
			var rot_y := rng.randf() * TAU
			village_xforms.append(Transform3D(Basis(Vector3.UP, rot_y).scaled(Vector3(0.34, 0.28, 0.26)), Vector3(vx, vy + 0.14, vz)))
			roof_xforms.append(Transform3D(Basis(Vector3.UP, rot_y + PI * 0.25).scaled(Vector3(0.36, 0.24, 0.36)), Vector3(vx, vy + 0.36, vz)))

	_spawn_multimesh(spruce_xforms, _cone_mesh(0.05, 0.48, 1.25, Color(0.14, 0.30, 0.16), 7))
	_spawn_multimesh(oak_xforms, _cone_mesh(0.22, 0.46, 0.72, Color(0.24, 0.42, 0.18), 8))
	_spawn_multimesh(rock_xforms, _cone_mesh(0.28, 0.68, 0.92, Color(0.46, 0.43, 0.39), 6))
	_spawn_multimesh(village_xforms, _box_mesh(Vector3(1.0, 1.0, 1.0), Color(0.82, 0.76, 0.64)))
	_spawn_multimesh(roof_xforms, _cone_mesh(0.04, 0.78, 0.9, Color(0.66, 0.24, 0.18), 4))

	for fx in [-12.0, -3.5, 5.5, 13.0]:
		var fog := MeshInstance3D.new()
		fog.name = "AnimFog"
		var fm := PlaneMesh.new(); fm.size = Vector2(5.6, 2.0)
		fog.mesh = fm
		var fmat := StandardMaterial3D.new()
		fmat.albedo_color = Color(0.94, 0.90, 0.82, 0.12)
		fmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		fog.material_override = fmat
		fog.position = Vector3(fx, 1.05, -8.8)
		_era_root.add_child(fog)
		_anim_fog.append(fog)

	for i in range(pts.size()):
		var eid := str((encounters[i] as Dictionary).get("id", "")) if i < encounters.size() else ""
		_build_era_landmark("stredovek", i, eid, pts[i])


func _build_antika_world(pts: Array[Vector3], encounters: Array) -> void:
	_sun.light_color = Color(1.0, 0.88, 0.64)
	_sun.light_energy = 1.0
	_env.ambient_light_color = Color(0.76, 0.66, 0.50)
	_env.background_color = Color(0.20, 0.16, 0.09)
	_env.fog_light_color = Color(0.84, 0.72, 0.50)

	_build_river_band("antika", Color(0.14, 0.46, 0.52))
	_build_smooth_catmull_roads("antika", pts, Color(0.78, 0.65, 0.42), true)

	var rng := RandomNumberGenerator.new()
	rng.seed = 2050
	var palm_trunks: Array[Transform3D] = []
	var palm_tops: Array[Transform3D] = []
	var rocks: Array[Transform3D] = []
	for _i in range(190):
		var px := rng.randf_range(-19.0, 19.0)
		var pz := rng.randf_range(-11.2, 11.2)
		if not _is_clear_of_landmarks(px, pz, pts, 2.0):
			continue
		var py := _sample_terrain_h("antika", px, pz)
		var rdist := absf(px - _river_center_x("antika", pz))
		if rdist > 1.35 and rdist < 4.4:
			var sc := rng.randf_range(0.30, 0.52)
			palm_trunks.append(Transform3D(Basis().scaled(Vector3(sc * 0.16, sc * 1.45, sc * 0.16)), Vector3(px, py + sc * 0.65, pz)))
			palm_tops.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc * 0.95, sc * 0.36, sc * 0.95)), Vector3(px, py + sc * 1.28, pz)))
		elif rdist > 4.8 and rng.randf() < 0.35:
			var sr := rng.randf_range(0.26, 0.58)
			rocks.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sr, sr * 0.68, sr)), Vector3(px, py + sr * 0.25, pz)))

	_spawn_multimesh(palm_trunks, _cone_mesh(0.35, 0.65, 1.0, Color(0.44, 0.28, 0.16), 6))
	_spawn_multimesh(palm_tops, _cone_mesh(0.06, 0.68, 0.55, Color(0.22, 0.48, 0.20), 6))
	_spawn_multimesh(rocks, _cone_mesh(0.26, 0.72, 0.85, Color(0.72, 0.56, 0.34), 5))

	for i in range(pts.size()):
		var eid := str((encounters[i] as Dictionary).get("id", "")) if i < encounters.size() else ""
		_build_era_landmark("antika", i, eid, pts[i])


func _build_rim_world(pts: Array[Vector3], encounters: Array) -> void:
	_sun.light_color = Color(1.0, 0.90, 0.72)
	_sun.light_energy = 1.02
	_env.ambient_light_color = Color(0.76, 0.70, 0.58)
	_env.background_color = Color(0.16, 0.13, 0.09)
	_env.fog_light_color = Color(0.78, 0.70, 0.56)

	var sea := MeshInstance3D.new()
	sea.name = "AnimRiver"
	var sm := PlaneMesh.new(); sm.size = Vector2(12.5, WORLD_D)
	sea.mesh = sm
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.14, 0.36, 0.48, 0.52)
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.roughness = 0.16
	sea.material_override = smat
	sea.position = Vector3(-16.0, -0.02, 0.0)
	_era_root.add_child(sea)
	_anim_water.append(sea)

	_build_smooth_catmull_roads("rim", pts, Color(0.68, 0.62, 0.54), false)

	var marble := Toon.mat(Color(0.88, 0.84, 0.76), "", 0.0)
	var terracotta := Toon.mat(Color(0.74, 0.32, 0.22), "", 0.0)
	for ai in range(10):
		var pier := MeshInstance3D.new()
		var pm := BoxMesh.new(); pm.size = Vector3(0.30, 1.05, 0.32)
		pier.mesh = pm; pier.material_override = marble
		pier.position = Vector3(-8.5 + float(ai) * 0.95, 0.56, -8.2)
		_static_env.add_child(pier)
	var aq_top := MeshInstance3D.new()
	var atm := BoxMesh.new(); atm.size = Vector3(9.4, 0.22, 0.38)
	aq_top.mesh = atm; aq_top.material_override = terracotta; aq_top.position = Vector3(-4.2, 1.14, -8.2)
	_static_env.add_child(aq_top)

	var rng := RandomNumberGenerator.new()
	rng.seed = 44
	var cyp_xforms: Array[Transform3D] = []
	var villa_xforms: Array[Transform3D] = []
	var vroof_xforms: Array[Transform3D] = []
	for _i in range(210):
		var cx := rng.randf_range(-8.8, 18.8)
		var cz := rng.randf_range(-11.2, 11.2)
		if not _is_clear_of_landmarks(cx, cz, pts, 2.0):
			continue
		var cy := _sample_terrain_h("rim", cx, cz)
		var sc := rng.randf_range(0.28, 0.52)
		if rng.randf() < 0.80:
			cyp_xforms.append(Transform3D(Basis().scaled(Vector3(sc * 0.45, sc * 2.3, sc * 0.45)), Vector3(cx, cy + sc * 0.82, cz)))
		else:
			var r_y := rng.randf() * TAU
			villa_xforms.append(Transform3D(Basis(Vector3.UP, r_y).scaled(Vector3(0.40, 0.26, 0.32)), Vector3(cx, cy + 0.13, cz)))
			vroof_xforms.append(Transform3D(Basis(Vector3.UP, r_y + PI * 0.25).scaled(Vector3(0.42, 0.20, 0.42)), Vector3(cx, cy + 0.34, cz)))
	_spawn_multimesh(cyp_xforms, _cone_mesh(0.10, 0.42, 1.0, Color(0.18, 0.34, 0.18), 7))
	_spawn_multimesh(villa_xforms, _box_mesh(Vector3(1.0, 1.0, 1.0), Color(0.88, 0.82, 0.70)))
	_spawn_multimesh(vroof_xforms, _cone_mesh(0.04, 0.78, 0.85, Color(0.72, 0.30, 0.20), 4))

	for i in range(pts.size()):
		var eid := str((encounters[i] as Dictionary).get("id", "")) if i < encounters.size() else ""
		_build_era_landmark("rim", i, eid, pts[i])


func _build_prohibicia_world(pts: Array[Vector3], encounters: Array) -> void:
	_sun.light_color = Color(0.78, 0.82, 0.96)
	_sun.light_energy = 1.04
	_env.ambient_light_color = Color(0.56, 0.58, 0.66)
	_env.background_color = Color(0.07, 0.08, 0.11)
	_env.fog_light_color = Color(0.24, 0.26, 0.34)

	var lake := MeshInstance3D.new()
	lake.name = "AnimRiver"
	var lm := PlaneMesh.new(); lm.size = Vector2(WORLD_W, WORLD_D)
	lake.mesh = lm
	var lmat := StandardMaterial3D.new()
	lmat.albedo_color = Color(0.09, 0.15, 0.24, 0.48)
	lmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	lmat.roughness = 0.14
	lmat.metallic = 0.26
	lake.material_override = lmat
	lake.position = Vector3(0.0, -0.02, 0.0)
	_era_root.add_child(lake)
	_anim_water.append(lake)

	_build_smooth_catmull_roads("prohibicia", pts, Color(0.28, 0.27, 0.30), false)

	var rng := RandomNumberGenerator.new()
	rng.seed = 1929
	var towers: Array[Transform3D] = []
	var lamps: Array[Transform3D] = []
	for _i in range(118):
		var bx := rng.randf_range(-17.8, 9.6)
		var bz := rng.randf_range(-10.2, 7.2)
		if not _is_clear_of_landmarks(bx, bz, pts, 2.0):
			continue
		var by := _sample_terrain_h("prohibicia", bx, bz)
		if by < 0.06:
			continue
		var h := rng.randf_range(0.45, 1.38)
		towers.append(Transform3D(Basis().scaled(Vector3(rng.randf_range(0.38, 0.68), h, rng.randf_range(0.38, 0.68))), Vector3(bx, by + h * 0.5, bz)))
		if rng.randf() < 0.45:
			lamps.append(Transform3D(Basis().scaled(Vector3(0.09, 0.09, 0.09)), Vector3(bx + 0.30, by + 0.22, bz)))

	_spawn_multimesh(towers, _box_mesh(Vector3(1.0, 1.0, 1.0), Color(0.24, 0.23, 0.28)))
	var lamp_m := _sphere_mesh(0.55, Color(1.0, 0.80, 0.34))
	var lamp_mat := StandardMaterial3D.new()
	lamp_mat.albedo_color = Color(1.0, 0.82, 0.38); lamp_mat.emission_enabled = true; lamp_mat.emission = Color(1.0, 0.72, 0.22)
	lamp_m.surface_set_material(0, lamp_mat)
	_spawn_multimesh(lamps, lamp_m)

	for i in range(pts.size()):
		var eid := str((encounters[i] as Dictionary).get("id", "")) if i < encounters.size() else ""
		_build_era_landmark("prohibicia", i, eid, pts[i])


func _build_era_landmark(era_id: String, idx: int, _enc_id: String, wpos: Vector3) -> void:
	var root := Node3D.new()
	root.name = "Landmark_%d" % idx
	root.position = wpos
	_landmarks_root.add_child(root)

	# Carved stone foundation plaza flush on the terrain slope
	var plinth := MeshInstance3D.new()
	var pm := CylinderMesh.new(); pm.top_radius = 0.86; pm.bottom_radius = 1.02; pm.height = 0.24; pm.radial_segments = 12
	plinth.mesh = pm
	plinth.material_override = Toon.pbr(Color(0.48, 0.44, 0.38) if era_id != "prohibicia" else Color(0.26, 0.26, 0.30), "", 0.84, 0.05)
	plinth.position = Vector3(0.0, 0.04, 0.0)
	root.add_child(plinth)

	# Burnished gold/emerald ground selection aura ring
	var ring := MeshInstance3D.new()
	var rm := TorusMesh.new(); rm.inner_radius = 0.94; rm.outer_radius = 1.12; rm.rings = 28; rm.ring_segments = 6
	ring.mesh = rm; ring.scale.y = 0.35; ring.position = Vector3(0.0, 0.08, 0.0)
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(1.0, 0.84, 0.32, 0.85)
	rmat.emission_enabled = true; rmat.emission = Color(1.0, 0.74, 0.24); rmat.emission_energy_multiplier = 1.2
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring.material_override = rmat
	root.add_child(ring)

	var model_height := 1.45
	var mon := Node3D.new()
	mon.name = "MonumentStatic"
	root.add_child(mon)
	if idx == 9 and ResourceLoader.exists(str(BOSS_GLB_PATHS.get(era_id, ""))):
		var packed := load(str(BOSS_GLB_PATHS[era_id])) as PackedScene
		if packed:
			var glb := packed.instantiate()
			glb.scale = Vector3.ONE * 0.56
			glb.position = Vector3(0.0, 0.16, 0.0)
			mon.add_child(glb)
			model_height = 2.20
		else:
			model_height = _build_compound_monument(mon, era_id, idx)
	else:
		model_height = _build_compound_monument(mon, era_id, idx)
	MeshBatchHelper.merge_static_meshes(mon, false, "landmark_mon_v3_%s_%d" % [era_id, idx])

	# Heraldic banner pole
	var pole := MeshInstance3D.new()
	var pom := CylinderMesh.new(); pom.top_radius = 0.025; pom.bottom_radius = 0.036; pom.height = 1.02; pom.radial_segments = 6
	pole.mesh = pom; pole.material_override = Toon.mat(Color(0.24, 0.16, 0.10), "", 0.0)
	pole.position = Vector3(0.56, 0.52, 0.40)
	root.add_child(pole)

	var flag := MeshInstance3D.new()
	var flm := BoxMesh.new(); flm.size = Vector3(0.46, 0.22, 0.04)
	flag.mesh = flm
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color(0.84, 0.20, 0.16); fmat.emission_enabled = true; fmat.emission = Color(0.32, 0.08, 0.06)
	flag.material_override = fmat
	flag.position = Vector3(0.78, 0.88, 0.40)
	root.add_child(flag)
	_anim_flags.append(flag)

	# Grounded warm architectural brazier lantern beside entrance (never a floating white sphere!)
	var brazier_stand := MeshInstance3D.new()
	var bsm := CylinderMesh.new(); bsm.top_radius = 0.08; bsm.bottom_radius = 0.12; bsm.height = 0.34; bsm.radial_segments = 6
	brazier_stand.mesh = bsm; brazier_stand.material_override = Toon.pbr(Color(0.28, 0.22, 0.16), "", 0.55, 0.45)
	brazier_stand.position = Vector3(-0.56, 0.24, 0.42)
	root.add_child(brazier_stand)

	var beacon := MeshInstance3D.new()
	var bm := CylinderMesh.new(); bm.top_radius = 0.11; bm.bottom_radius = 0.06; bm.height = 0.14; bm.radial_segments = 6
	beacon.mesh = bm
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(1.0, 0.82, 0.34); bmat.emission_enabled = true; bmat.emission = Color(1.0, 0.68, 0.22)
	beacon.material_override = bmat
	beacon.position = Vector3(-0.56, 0.46, 0.42)
	root.add_child(beacon)

	var veil := MeshInstance3D.new()
	var vm := SphereMesh.new(); vm.radius = 0.82; vm.height = 1.15; vm.radial_segments = 14; vm.rings = 6
	veil.mesh = vm
	var vmat := StandardMaterial3D.new()
	vmat.albedo_color = Color(0.18, 0.15, 0.12, 0.34); vmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; vmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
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


func _build_compound_monument(root: Node3D, era_id: String, idx: int) -> float:
	var stone := Toon.pbr(Color(0.64, 0.59, 0.50), "", 0.84, 0.04)
	var roof := Toon.pbr(Color(0.68, 0.24, 0.18), "", 0.72, 0.05)
	var timber := Toon.pbr(Color(0.46, 0.30, 0.18), "res://assets/table/wood.png", 0.76, 0.04)
	var gold_m := Toon.pbr(Color(0.92, 0.74, 0.28), "", 0.28, 0.78)
	var marble := Toon.pbr(Color(0.88, 0.84, 0.76), "", 0.64, 0.04)
	var dark_stone := Toon.pbr(Color(0.24, 0.24, 0.29), "", 0.76, 0.12)

	if era_id == "stredovek":
		match idx:
			0: # Paris Twin-Spire Cathedral
				_add_box(root, Vector3(0.82, 0.70, 0.64), Vector3(0, 0.50, 0), stone)
				for sx in [-0.28, 0.28]:
					_add_box(root, Vector3(0.24, 0.92, 0.24), Vector3(sx, 0.96, 0.10), stone)
					_add_cone(root, 0.02, 0.20, 0.54, Vector3(sx, 1.66, 0.10), dark_stone, 4)
				return 1.92
			1: # Nuremberg Imperial Bastion
				_add_box(root, Vector3(0.88, 0.58, 0.72), Vector3(0, 0.44, 0), timber)
				_add_cone(root, 0.04, 0.56, 0.50, Vector3(0, 0.96, 0), roof, 4)
				_add_cyl(root, 0.20, 0.22, 1.16, Vector3(0.34, 0.74, -0.22), stone, 8)
				_add_cone(root, 0.02, 0.26, 0.44, Vector3(0.34, 1.50, -0.22), roof, 8)
				return 1.72
			2: # Barnabas Velvet Counting House
				_add_box(root, Vector3(0.92, 0.54, 0.66), Vector3(0, 0.42, 0), timber)
				_add_cone(root, 0.06, 0.64, 0.48, Vector3(0, 0.92, 0), roof, 4)
				_add_box(root, Vector3(0.24, 0.32, 0.24), Vector3(-0.36, 0.30, 0.24), gold_m)
				return 1.32
			3: # Venice Bell Campanile & Quay
				_add_box(root, Vector3(0.68, 0.36, 0.60), Vector3(0, 0.34, 0), stone)
				_add_box(root, Vector3(0.28, 1.28, 0.28), Vector3(-0.14, 0.84, 0), roof)
				_add_cone(root, 0.02, 0.24, 0.48, Vector3(-0.14, 1.68, 0), marble, 4)
				return 1.92
			4: # Danube Riverside Tavern
				_add_box(root, Vector3(0.86, 0.50, 0.62), Vector3(0, 0.40, 0), timber)
				_add_cone(root, 0.04, 0.60, 0.44, Vector3(0, 0.88, 0), roof, 4)
				_add_cyl(root, 0.28, 0.28, 0.16, Vector3(0.48, 0.38, 0.0), timber, 10).rotation_degrees.z = 90.0
				return 1.26
			5: # Kutna Hora Alchemist Tower
				_add_cyl(root, 0.34, 0.40, 1.10, Vector3(0, 0.70, 0), stone, 8)
				_add_sphere(root, 0.34, Vector3(0, 1.28, 0), gold_m)
				_add_cyl(root, 0.14, 0.16, 0.56, Vector3(0.34, 0.46, 0.22), dark_stone, 6)
				return 1.66
			6: # Vienna / Vysehrad Fortress Gate
				for tx in [-0.34, 0.34]:
					_add_box(root, Vector3(0.30, 1.00, 0.30), Vector3(tx, 0.66, 0), stone)
					_add_cone(root, 0.03, 0.24, 0.38, Vector3(tx, 1.32, 0), roof, 4)
				_add_box(root, Vector3(0.68, 0.44, 0.22), Vector3(0, 0.58, 0), stone)
				return 1.56
			7: # Karlstejn Royal Keep
				_add_box(root, Vector3(0.88, 0.76, 0.76), Vector3(0, 0.56, 0), stone)
				_add_box(root, Vector3(0.44, 1.20, 0.44), Vector3(-0.14, 0.88, -0.10), stone)
				_add_cone(root, 0.03, 0.38, 0.58, Vector3(-0.14, 1.72, -0.10), roof, 4)
				return 2.02
			8: # Prague Stone Bridge Gatehouse
				_add_box(root, Vector3(1.22, 0.26, 0.46), Vector3(0, 0.28, 0), stone)
				_add_box(root, Vector3(0.36, 0.96, 0.40), Vector3(0.30, 0.70, 0), stone)
				_add_cone(root, 0.02, 0.30, 0.50, Vector3(0.30, 1.42, 0), dark_stone, 4)
				return 1.70
			_:
				_add_box(root, Vector3(1.00, 0.90, 0.90), Vector3(0, 0.60, 0), stone)
				_add_cone(root, 0.04, 0.58, 0.88, Vector3(0, 1.46, 0), roof, 4)
				return 2.00
	elif era_id == "antika":
		var sand_s := Toon.pbr(Color(0.82, 0.67, 0.40), "", 0.84, 0.04)
		match idx:
			0, 8: # Abu Simbel / Sphinx Pylon
				for sx in [-0.36, 0.36]:
					_add_box(root, Vector3(0.34, 0.96, 0.46), Vector3(sx, 0.64, 0), sand_s)
				_add_box(root, Vector3(0.80, 0.30, 0.40), Vector3(0, 1.00, 0), gold_m)
				return 1.32
			1, 5: # Obelisk / Sundial
				_add_cone(root, 0.06, 0.18, 1.44, Vector3(0, 0.88, 0), sand_s, 4)
				_add_cone(root, 0.0, 0.09, 0.24, Vector3(0, 1.68, 0), gold_m, 4)
				return 1.82
			6: # Alexandria Pharos Lighthouse
				_add_box(root, Vector3(0.68, 0.62, 0.68), Vector3(0, 0.48, 0), marble)
				_add_cyl(root, 0.20, 0.26, 0.76, Vector3(0, 1.12, 0), marble, 8)
				_add_cyl(root, 0.14, 0.16, 0.30, Vector3(0, 1.62, 0), gold_m, 8)
				return 1.80
			_: # Colonnade / Pyramid Shrine
				_add_box(root, Vector3(0.88, 0.18, 0.76), Vector3(0, 0.24, 0), sand_s)
				for px in [-0.28, 0.0, 0.28]:
					_add_cyl(root, 0.07, 0.09, 0.72, Vector3(px, 0.66, 0.20), marble, 8)
				_add_cone(root, 0.04, 0.60, 0.56, Vector3(0, 1.26, -0.05), sand_s, 4)
				return 1.56
	elif era_id == "rim":
		match idx:
			3: # Capua Arena
				var ring := MeshInstance3D.new()
				var tm := TorusMesh.new(); tm.inner_radius = 0.38; tm.outer_radius = 0.62; tm.rings = 20; tm.ring_segments = 6
				ring.mesh = tm; ring.material_override = marble; ring.position = Vector3(0, 0.38, 0); ring.scale.y = 1.65
				root.add_child(ring)
				return 0.92
			4: # Vesuvius Villa
				_add_cone(root, 0.18, 0.70, 0.96, Vector3(-0.18, 0.64, -0.18), dark_stone, 8)
				_add_box(root, Vector3(0.60, 0.36, 0.48), Vector3(0.24, 0.34, 0.20), marble)
				_add_cone(root, 0.04, 0.36, 0.26, Vector3(0.24, 0.62, 0.20), roof, 4)
				return 1.20
			_: # Marble Temple / Aqueduct / Castrum
				_add_box(root, Vector3(0.88, 0.22, 0.72), Vector3(0, 0.26, 0), marble)
				for cx in [-0.30, 0.0, 0.30]:
					_add_cyl(root, 0.07, 0.09, 0.70, Vector3(cx, 0.68, 0.20), marble, 8)
				_add_cone(root, 0.05, 0.58, 0.38, Vector3(0, 1.18, 0), roof, 4)
				return 1.46
	else:
		# Prohibicia Art Deco Towers / Speakeasies / Docks / Alcatraz
		var deco := dark_stone
		if idx == 6 or idx == 7:
			_add_box(root, Vector3(0.92, 0.44, 0.76), Vector3(0, 0.38, 0), stone)
			_add_cyl(root, 0.15, 0.20, 1.18, Vector3(0.24, 0.80, -0.12), marble, 8)
			return 1.44
		var h := 0.98 + float(idx % 3) * 0.34
		_add_box(root, Vector3(0.80, h, 0.72), Vector3(0, 0.18 + h * 0.5, 0), deco)
		_add_box(root, Vector3(0.46, h * 0.48, 0.44), Vector3(0, 0.18 + h + h * 0.22, 0), gold_m if idx == 2 else deco)
		return 0.24 + h * 1.50


func _add_box(p: Node3D, sz: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var m := BoxMesh.new(); m.size = sz
	mi.mesh = m; mi.material_override = mat; mi.position = pos
	p.add_child(mi)
	return mi


func _add_cyl(p: Node3D, rt: float, rb: float, h: float, pos: Vector3, mat: Material, segs: int = 8) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var m := CylinderMesh.new(); m.top_radius = rt; m.bottom_radius = rb; m.height = h; m.radial_segments = segs
	mi.mesh = m; mi.material_override = mat; mi.position = pos
	p.add_child(mi)
	return mi


func _add_cone(p: Node3D, rt: float, rb: float, h: float, pos: Vector3, mat: Material, segs: int = 4) -> MeshInstance3D:
	var mi := _add_cyl(p, rt, rb, h, pos, mat, segs)
	if segs == 4:
		mi.rotation_degrees.y = 45.0
	return mi


func _add_sphere(p: Node3D, rad: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var m := SphereMesh.new(); m.radius = rad; m.height = rad * 2.0
	mi.mesh = m; mi.material_override = mat; mi.position = pos
	p.add_child(mi)
	return mi


func _box_mesh(sz: Vector3, col: Color) -> BoxMesh:
	var m := BoxMesh.new(); m.size = sz
	m.surface_set_material(0, Toon.mat(col, "", 0.0))
	return m


func _cone_mesh(rt: float, rb: float, h: float, col: Color, segs: int = 6) -> CylinderMesh:
	var m := CylinderMesh.new(); m.top_radius = rt; m.bottom_radius = rb; m.height = h; m.radial_segments = segs
	m.surface_set_material(0, Toon.mat(col, "", 0.0))
	return m


func _sphere_mesh(rad: float, col: Color) -> SphereMesh:
	var m := SphereMesh.new(); m.radius = rad; m.height = rad * 2.0
	m.surface_set_material(0, Toon.mat(col, "", 0.0))
	return m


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
