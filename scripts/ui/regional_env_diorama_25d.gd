class_name RegionalEnvDiorama25D
extends SubViewportContainer
## Full-Bleed Top-Down 2.5D Historical Landscape & Landmark Diorama.
## Replaces flat parchment+floating primitives with sculpted relief terrain,
## multi-tier MultiMesh forests/cities, arched stone bridges, stone roads,
## and 10 unique interactive 3D encounter landmarks per era (<= 2 lights, OpenGL 3.3 safe).

const MeshBatchHelper := preload("res://scripts/core/mesh_batch_helper.gd")
const UiMotion := preload("res://scripts/ui/ui_motion.gd")
const Toon := preload("res://scripts/toon_style.gd")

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
var _focus_light_target: Vector3 = Vector3(0.0, 2.2, 0.0)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	modulate = Color.WHITE
	_build_viewport()


func _build_viewport() -> void:
	_viewport = SubViewport.new()
	_viewport.own_world_3d = true
	_viewport.transparent_bg = false
	_viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	_viewport.msaa_3d = Viewport.MSAA_2X
	_viewport.physics_object_picking = false
	add_child(_viewport)

	_world_root = Node3D.new()
	_viewport.add_child(_world_root)

	_env = Environment.new()
	_env.background_mode = Environment.BG_COLOR
	_env.background_color = Color(0.14, 0.11, 0.08)
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = Color(0.86, 0.78, 0.64)
	_env.ambient_light_energy = 0.62
	_env.tonemap_mode = Environment.TONE_MAPPER_ACES
	_env.fog_enabled = true
	_env.fog_light_color = Color(0.62, 0.54, 0.42)
	_env.fog_density = 0.009
	_world_env = WorldEnvironment.new()
	_world_env.environment = _env
	_world_root.add_child(_world_env)

	_sun = DirectionalLight3D.new()
	_sun.rotation_degrees = Vector3(-48.0, 28.0, 0.0)
	_sun.light_energy = 1.25
	_sun.shadow_enabled = true
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	_sun.directional_shadow_max_distance = 45.0
	_sun.shadow_blur = 1.8
	_sun.shadow_opacity = 0.62
	_world_root.add_child(_sun)

	_focus_light = OmniLight3D.new()
	_focus_light.light_color = Color(1.0, 0.84, 0.48)
	_focus_light.light_energy = 1.5
	_focus_light.omni_range = 4.6
	_focus_light.shadow_enabled = false
	_focus_light.position = Vector3(0.0, 2.2, 0.0)
	_world_root.add_child(_focus_light)

	_cam = Camera3D.new()
	_cam.position = Vector3(0.0, 12.6, 9.4)
	_cam.fov = 44.0
	_world_root.add_child(_cam)
	_cam.look_at(Vector3(0.0, 0.1, 0.25), Vector3.UP)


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
	_build_relief_terrain(era_id, pts)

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

	MeshBatchHelper.merge_static_meshes(_static_env, false, "diorama_static_" + era_id)


func get_landmark_screen_pos(enc_idx: int) -> Vector2:
	if not is_instance_valid(_cam) or _viewport == null:
		return Vector2(-1000.0, -1000.0)
	if enc_idx < 0 or enc_idx >= _landmark_entries.size():
		return Vector2(-1000.0, -1000.0)
	var wpos: Vector3 = _landmark_entries[enc_idx]["world_pos"]
	var target_w := wpos + Vector3(0.0, 0.45, 0.0)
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
		var target_scale := 1.14 if is_hov else (1.07 if is_sel else (1.0 if is_unlocked else 0.94))
		root.scale = Vector3.ONE * target_scale
		root.position.y = base_y + (0.08 if is_hov else (0.04 if is_sel else 0.0))

		if is_instance_valid(ring):
			ring.visible = is_hov or is_sel or (is_active and not is_optional)
			var rmat := ring.material_override as StandardMaterial3D
			if rmat:
				if is_completed:
					rmat.albedo_color = Color(0.95, 0.78, 0.28, 0.92 if (is_hov or is_sel) else 0.55)
					rmat.emission = Color(0.95, 0.75, 0.22)
				elif is_optional and is_unlocked:
					rmat.albedo_color = Color(0.32, 0.88, 0.66, 0.90)
					rmat.emission = Color(0.28, 0.82, 0.58)
				else:
					rmat.albedo_color = Color(1.0, 0.84, 0.32, 0.95 if (is_hov or is_sel) else 0.72)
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
			beacon.visible = is_unlocked or is_hov
			var bmat := beacon.material_override as StandardMaterial3D
			if bmat:
				if is_completed:
					bmat.albedo_color = Color(1.0, 0.90, 0.38)
					bmat.emission = Color(1.0, 0.82, 0.26)
					bmat.emission_energy_multiplier = 1.6
				elif is_active:
					bmat.albedo_color = Color(1.0, 0.68, 0.26)
					bmat.emission = Color(1.0, 0.52, 0.16)
					bmat.emission_energy_multiplier = 1.35 if (is_hov or is_sel) else 0.95
				else:
					bmat.albedo_color = Color(0.45, 0.42, 0.36)
					bmat.emission = Color(0.18, 0.16, 0.12)
					bmat.emission_energy_multiplier = 0.2

		if is_instance_valid(veil):
			veil.visible = not is_unlocked

	var focus_idx := hovered_idx if (hovered_idx >= 0 and hovered_idx < _landmark_entries.size()) else selected_idx
	if focus_idx >= 0 and focus_idx < _landmark_entries.size():
		_focus_light_target = (_landmark_entries[focus_idx]["world_pos"] as Vector3) + Vector3(0.0, 2.3, 0.6)


func _compute_world_points(era_id: String, encounters: Array) -> Array[Vector3]:
	var pts: Array[Vector3] = []
	for i in range(encounters.size()):
		var st: Dictionary = encounters[i]
		var uv: Vector2 = st.get("map_uv", Vector2(0.15 + float(i) * 0.08, 0.5))
		var wx := (uv.x - 0.5) * 18.4
		var wz := (uv.y - 0.52) * 10.6
		var wy := _sample_terrain_h(era_id, wx, wz)
		pts.append(Vector3(wx, wy, wz))
	return pts


func _river_center_x(era_id: String, z: float) -> float:
	if era_id == "stredovek":
		return 1.85 + sin(z * 0.36 + 0.4) * 1.45
	if era_id == "antika":
		return 1.35 + cos(z * 0.32) * 1.15
	if era_id == "rim":
		return -7.8 + sin(z * 0.25) * 1.2
	return 8.2 + sin(z * 0.28) * 0.8


func _sample_terrain_h(era_id: String, x: float, z: float) -> float:
	var h := 0.12 + 0.14 * sin(x * 0.34) * cos(z * 0.42)
	var edge_d := maxf(absf(x) / 13.5, absf(z) / 7.8)
	var rim_ridge := smoothstep(0.66, 1.05, edge_d) * (1.25 + 0.45 * absf(sin(x * 0.6 + z * 0.5)))
	h += rim_ridge

	if era_id == "stredovek":
		var rx := _river_center_x(era_id, z)
		var rdist := absf(x - rx)
		if rdist < 1.25:
			h -= (1.0 - smoothstep(0.35, 1.25, rdist)) * 0.48
		# Bohemian highlands & northern Sudeten slopes
		h += 0.32 * smoothstep(-1.5, -5.5, z) + 0.18 * maxf(0.0, sin(x * 0.55 - 0.8) * cos(z * 0.48))
		h = maxf(-0.26, h)
	elif era_id == "antika":
		var rx := _river_center_x(era_id, z)
		var rdist := absf(x - rx)
		if rdist < 1.30:
			h -= (1.0 - smoothstep(0.38, 1.30, rdist)) * 0.44
		# Rolling dunes west, limestone plateau northeast
		h += 0.22 * sin(x * 0.68 + z * 0.35)
		h = maxf(-0.24, h)
	elif era_id == "rim":
		# Western Tyrrhenian sea shelf + Appenine spine
		if x < -5.8:
			h -= smoothstep(-5.8, -9.2, x) * 0.55
		h += 0.28 * maxf(0.0, sin(x * 0.42) * sin(z * 0.45))
		h = maxf(-0.26, h)
	elif era_id == "prohibicia":
		# Flattened urban waterfront blocks with Lake Michigan / East River harbor east/south
		h = 0.18 + 0.08 * smoothstep(-4.0, -7.2, z)
		if (x > 6.6 and z > -1.0) or z > 4.6:
			h -= 0.42
		h = maxf(-0.24, h)
	return h


func _vertex_color_for_terrain(era_id: String, x: float, y: float, z: float) -> Color:
	if era_id == "stredovek":
		if y < 0.02:
			return Color(0.28, 0.34, 0.26)
		if y > 0.72:
			return Color(0.48, 0.44, 0.39)
		var n := 0.5 + 0.5 * sin(x * 0.72 + z * 0.58)
		return Color(0.42, 0.48, 0.28).lerp(Color(0.56, 0.52, 0.34), n * 0.65)
	elif era_id == "antika":
		if y < 0.02:
			return Color(0.36, 0.44, 0.26)
		if y > 0.75:
			return Color(0.70, 0.54, 0.32)
		var d := 0.5 + 0.5 * sin(x * 0.6 + z * 0.4)
		return Color(0.84, 0.71, 0.45).lerp(Color(0.76, 0.62, 0.38), d)
	elif era_id == "rim":
		if y < 0.02:
			return Color(0.32, 0.40, 0.34)
		if y > 0.74:
			return Color(0.62, 0.58, 0.52)
		var r := 0.5 + 0.5 * cos(x * 0.55 - z * 0.45)
		return Color(0.54, 0.56, 0.34).lerp(Color(0.76, 0.68, 0.48), r * 0.7)
	else:
		if y < 0.02:
			return Color(0.18, 0.22, 0.26)
		return Color(0.26, 0.25, 0.24).lerp(Color(0.36, 0.33, 0.29), 0.5 + 0.5 * sin(x * 0.8 + z * 0.8))


func _build_relief_terrain(era_id: String, _pts: Array[Vector3]) -> void:
	var cols := 52
	var rows := 34
	var w := 27.0
	var d := 16.4
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	for r in range(rows):
		var z0 := (float(r) / float(rows) - 0.5) * d
		var z1 := (float(r + 1) / float(rows) - 0.5) * d
		for c in range(cols):
			var x0 := (float(c) / float(cols) - 0.5) * w
			var x1 := (float(c + 1) / float(cols) - 0.5) * w

			var y00 := _sample_terrain_h(era_id, x0, z0)
			var y10 := _sample_terrain_h(era_id, x1, z0)
			var y01 := _sample_terrain_h(era_id, x0, z1)
			var y11 := _sample_terrain_h(era_id, x1, z1)

			var c00 := _vertex_color_for_terrain(era_id, x0, y00, z0)
			var c10 := _vertex_color_for_terrain(era_id, x1, y10, z0)
			var c01 := _vertex_color_for_terrain(era_id, x0, y01, z1)
			var c11 := _vertex_color_for_terrain(era_id, x1, y11, z1)

			st.set_color(c00); st.add_vertex(Vector3(x0, y00, z0))
			st.set_color(c10); st.add_vertex(Vector3(x1, y10, z0))
			st.set_color(c11); st.add_vertex(Vector3(x1, y11, z1))

			st.set_color(c00); st.add_vertex(Vector3(x0, y00, z0))
			st.set_color(c11); st.add_vertex(Vector3(x1, y11, z1))
			st.set_color(c01); st.add_vertex(Vector3(x0, y01, z1))

	st.generate_normals()
	var terrain := MeshInstance3D.new()
	terrain.mesh = st.commit()
	var tmat := StandardMaterial3D.new()
	tmat.vertex_color_use_as_albedo = true
	tmat.roughness = 0.92
	terrain.material_override = tmat
	_era_root.add_child(terrain)


func _build_winding_roads_and_bridges(era_id: String, pts: Array[Vector3], road_col: Color, with_bridges: bool) -> void:
	if pts.size() < 2:
		return
	var road_mat := Toon.mat(road_col, "", 0.0)
	var stone_mats := Toon.mat(Color(0.58, 0.54, 0.48), "", 0.0)
	var road_xforms: Array[Transform3D] = []

	for i in range(pts.size() - 1):
		var a := pts[i]
		var b := pts[i + 1]
		var dist := a.distance_to(b)
		var steps := maxi(4, int(dist * 2.8))
		for s in range(steps):
			var t := (float(s) + 0.5) / float(steps)
			var p := a.lerp(b, t)
			var curve_off := sin(t * PI) * (0.35 if i % 2 == 0 else -0.35)
			var dir := (b - a).normalized()
			var perp := Vector3(-dir.z, 0.0, dir.x)
			var wp := p + perp * curve_off
			wp.y = maxf(0.06, _sample_terrain_h(era_id, wp.x, wp.z) + 0.03)
			var yaw := atan2(dir.x, dir.z)
			var basis := Basis(Vector3.UP, yaw).scaled(Vector3(0.32, 0.05, 0.44))
			road_xforms.append(Transform3D(basis, wp))

			# Place arched stone bridge crossing if road crosses the river bed
			if with_bridges and absf(wp.x - _river_center_x(era_id, wp.z)) < 0.55 and s % 2 == 0:
				var bridge := MeshInstance3D.new()
				var bm := BoxMesh.new(); bm.size = Vector3(1.55, 0.14, 0.58)
				bridge.mesh = bm; bridge.material_override = stone_mats
				bridge.position = Vector3(wp.x, 0.12, wp.z)
				bridge.rotation.y = yaw + PI * 0.5
				_static_env.add_child(bridge)
				for px in [-0.52, 0.52]:
					var pier := MeshInstance3D.new()
					var pm := BoxMesh.new(); pm.size = Vector3(0.24, 0.26, 0.56)
					pier.mesh = pm; pier.material_override = stone_mats
					pier.position = Vector3(wp.x, 0.02, wp.z) + Vector3(px, 0.0, 0.0).rotated(Vector3.UP, yaw + PI * 0.5)
					_static_env.add_child(pier)

	if not road_xforms.is_empty():
		var mm_inst := MeshInstance3D.new()
		mm_inst.queue_free() # replaced by MultiMesh below
		var mmi := MultiMeshInstance3D.new()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		var slab := BoxMesh.new(); slab.size = Vector3(1.0, 1.0, 1.0)
		slab.surface_set_material(0, road_mat)
		mm.mesh = slab
		mm.instance_count = road_xforms.size()
		for k in range(road_xforms.size()):
			mm.set_instance_transform(k, road_xforms[k])
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_era_root.add_child(mmi)


func _build_river_band(era_id: String, water_col: Color) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 28
	var z_min := -8.0
	var z_max := 8.0
	var hw := 0.85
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
	rmat.albedo_color = water_col
	rmat.roughness = 0.16
	rmat.metallic = 0.18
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
	_sun.light_color = Color(1.0, 0.90, 0.72)
	_sun.light_energy = 1.28
	_env.ambient_light_color = Color(0.84, 0.79, 0.66)
	_env.background_color = Color(0.16, 0.14, 0.10)
	_env.fog_light_color = Color(0.68, 0.64, 0.54)

	_build_river_band("stredovek", Color(0.18, 0.36, 0.44))
	_build_winding_roads_and_bridges("stredovek", pts, Color(0.66, 0.58, 0.44), true)

	# 3-Tier MultiMesh Medieval Forest (~210 varied trees: dark spruce cones, tiered alpines, broad oaks)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1348
	var spruce_xforms: Array[Transform3D] = []
	var oak_xforms: Array[Transform3D] = []
	var rock_xforms: Array[Transform3D] = []
	var village_xforms: Array[Transform3D] = []

	for _ti in range(280):
		var tx := rng.randf_range(-11.4, 11.4)
		var tz := rng.randf_range(-6.6, 6.6)
		if absf(tx - _river_center_x("stredovek", tz)) < 1.35:
			continue
		if not _is_clear_of_landmarks(tx, tz, pts, 1.35):
			continue
		var ty := _sample_terrain_h("stredovek", tx, tz)
		if ty > 0.95:
			var sc_r := rng.randf_range(0.28, 0.65)
			rock_xforms.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc_r, sc_r * 0.75, sc_r)), Vector3(tx, ty + sc_r * 0.25, tz)))
			continue
		var sc := rng.randf_range(0.30, 0.58)
		var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc, sc * rng.randf_range(1.4, 2.2), sc))
		if rng.randf() < 0.62:
			spruce_xforms.append(Transform3D(b, Vector3(tx, ty + sc * 0.85, tz)))
		else:
			oak_xforms.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc * 1.15, sc * 0.95, sc * 1.15)), Vector3(tx, ty + sc * 0.55, tz)))

	# Village cottage clusters scattered near midlands
	for _vi in range(24):
		var vx := rng.randf_range(-8.8, 8.8)
		var vz := rng.randf_range(-5.2, 5.2)
		if absf(vx - _river_center_x("stredovek", vz)) < 1.4 or not _is_clear_of_landmarks(vx, vz, pts, 1.45):
			continue
		var vy := _sample_terrain_h("stredovek", vx, vz)
		if vy < 0.62:
			village_xforms.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(0.32, 0.28, 0.24)), Vector3(vx, vy + 0.14, vz)))

	_spawn_multimesh(spruce_xforms, _cone_mesh(0.06, 0.52, 1.2, Color(0.14, 0.30, 0.16), 7))
	_spawn_multimesh(oak_xforms, _sphere_mesh(0.42, Color(0.24, 0.40, 0.18)))
	_spawn_multimesh(rock_xforms, _cone_mesh(0.32, 0.68, 0.95, Color(0.46, 0.43, 0.39), 6))
	_spawn_multimesh(village_xforms, _box_mesh(Vector3(1.0, 1.0, 1.0), Color(0.76, 0.70, 0.58)))

	# Soft drifting Carpathian mist wisps along distant ridge
	for fx in [-6.5, 0.5, 6.8]:
		var fog := MeshInstance3D.new()
		fog.name = "AnimFog"
		var fm := PlaneMesh.new(); fm.size = Vector2(4.2, 1.6)
		fog.mesh = fm
		var fmat := StandardMaterial3D.new()
		fmat.albedo_color = Color(0.92, 0.89, 0.82, 0.14)
		fmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		fog.material_override = fmat
		fog.position = Vector3(fx, 0.92, -4.8)
		_era_root.add_child(fog)
		_anim_fog.append(fog)

	for i in range(pts.size()):
		var eid := str((encounters[i] as Dictionary).get("id", "")) if i < encounters.size() else ""
		_build_era_landmark("stredovek", i, eid, pts[i])


func _build_antika_world(pts: Array[Vector3], encounters: Array) -> void:
	_sun.light_color = Color(1.0, 0.86, 0.58)
	_sun.light_energy = 1.35
	_env.ambient_light_color = Color(0.95, 0.80, 0.52)
	_env.background_color = Color(0.24, 0.18, 0.10)
	_env.fog_light_color = Color(0.84, 0.70, 0.46)

	_build_river_band("antika", Color(0.14, 0.42, 0.48))
	_build_winding_roads_and_bridges("antika", pts, Color(0.74, 0.62, 0.40), true)

	var rng := RandomNumberGenerator.new()
	rng.seed = 2050
	var palm_trunks: Array[Transform3D] = []
	var palm_tops: Array[Transform3D] = []
	var rocks: Array[Transform3D] = []
	for _i in range(110):
		var px := rng.randf_range(-11.0, 11.0)
		var pz := rng.randf_range(-6.2, 6.2)
		if not _is_clear_of_landmarks(px, pz, pts, 1.35):
			continue
		var py := _sample_terrain_h("antika", px, pz)
		var rdist := absf(px - _river_center_x("antika", pz))
		if rdist > 1.15 and rdist < 3.2:
			var sc := rng.randf_range(0.32, 0.55)
			palm_trunks.append(Transform3D(Basis().scaled(Vector3(sc * 0.18, sc * 1.4, sc * 0.18)), Vector3(px, py + sc * 0.6, pz)))
			palm_tops.append(Transform3D(Basis().scaled(Vector3(sc * 0.85, sc * 0.35, sc * 0.85)), Vector3(px, py + sc * 1.25, pz)))
		elif rdist > 3.5 and rng.randf() < 0.38:
			var sr := rng.randf_range(0.24, 0.52)
			rocks.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sr, sr * 0.7, sr)), Vector3(px, py + sr * 0.25, pz)))

	_spawn_multimesh(palm_trunks, _cone_mesh(0.4, 0.7, 1.0, Color(0.44, 0.28, 0.16), 6))
	_spawn_multimesh(palm_tops, _sphere_mesh(0.65, Color(0.22, 0.48, 0.20)))
	_spawn_multimesh(rocks, _cone_mesh(0.28, 0.72, 0.85, Color(0.72, 0.56, 0.34), 5))

	for i in range(pts.size()):
		var eid := str((encounters[i] as Dictionary).get("id", "")) if i < encounters.size() else ""
		_build_era_landmark("antika", i, eid, pts[i])


func _build_rim_world(pts: Array[Vector3], encounters: Array) -> void:
	_sun.light_color = Color(1.0, 0.88, 0.68)
	_sun.light_energy = 1.28
	_env.ambient_light_color = Color(0.90, 0.80, 0.64)
	_env.background_color = Color(0.18, 0.14, 0.10)
	_env.fog_light_color = Color(0.78, 0.68, 0.54)

	# Tyrrhenian Sea shelf on western edge
	var sea := MeshInstance3D.new()
	sea.name = "AnimRiver"
	var sm := PlaneMesh.new(); sm.size = Vector2(7.0, 17.0)
	sea.mesh = sm
	var smat := StandardMaterial3D.new(); smat.albedo_color = Color(0.14, 0.34, 0.46); smat.roughness = 0.18
	sea.material_override = smat; sea.position = Vector3(-9.2, -0.02, 0.0)
	_era_root.add_child(sea)
	_anim_water.append(sea)

	_build_winding_roads_and_bridges("rim", pts, Color(0.62, 0.58, 0.52), false)

	# Northern Aqueduct colonnade + Vesuvius mountain cone + Cypress groves
	var marble := Toon.mat(Color(0.86, 0.82, 0.74), "", 0.0)
	var terracotta := Toon.mat(Color(0.74, 0.32, 0.22), "", 0.0)
	for ai in range(7):
		var pier := MeshInstance3D.new()
		var pm := BoxMesh.new(); pm.size = Vector3(0.26, 0.85, 0.28)
		pier.mesh = pm; pier.material_override = marble
		pier.position = Vector3(-5.8 + float(ai) * 0.82, 0.48, -4.6)
		_static_env.add_child(pier)
	var aq_top := MeshInstance3D.new()
	var atm := BoxMesh.new(); atm.size = Vector3(5.6, 0.18, 0.34)
	aq_top.mesh = atm; aq_top.material_override = terracotta; aq_top.position = Vector3(-3.3, 0.96, -4.6)
	_static_env.add_child(aq_top)

	var rng := RandomNumberGenerator.new()
	rng.seed = 44
	var cyp_xforms: Array[Transform3D] = []
	var villa_xforms: Array[Transform3D] = []
	for _i in range(130):
		var cx := rng.randf_range(-6.0, 11.0)
		var cz := rng.randf_range(-6.2, 6.2)
		if not _is_clear_of_landmarks(cx, cz, pts, 1.35):
			continue
		var cy := _sample_terrain_h("rim", cx, cz)
		var sc := rng.randf_range(0.28, 0.52)
		if rng.randf() < 0.82:
			cyp_xforms.append(Transform3D(Basis().scaled(Vector3(sc * 0.5, sc * 2.2, sc * 0.5)), Vector3(cx, cy + sc * 0.8, cz)))
		else:
			villa_xforms.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(0.36, 0.24, 0.28)), Vector3(cx, cy + 0.12, cz)))
	_spawn_multimesh(cyp_xforms, _cone_mesh(0.12, 0.44, 1.0, Color(0.18, 0.34, 0.18), 7))
	_spawn_multimesh(villa_xforms, _box_mesh(Vector3(1.0, 1.0, 1.0), Color(0.86, 0.78, 0.64)))

	for i in range(pts.size()):
		var eid := str((encounters[i] as Dictionary).get("id", "")) if i < encounters.size() else ""
		_build_era_landmark("rim", i, eid, pts[i])


func _build_prohibicia_world(pts: Array[Vector3], encounters: Array) -> void:
	_sun.light_color = Color(0.64, 0.74, 0.96)
	_sun.light_energy = 1.05
	_env.ambient_light_color = Color(0.30, 0.34, 0.44)
	_env.background_color = Color(0.08, 0.09, 0.12)
	_env.fog_light_color = Color(0.22, 0.25, 0.34)

	var lake := MeshInstance3D.new()
	lake.name = "AnimRiver"
	var lm := PlaneMesh.new(); lm.size = Vector2(28.0, 17.0)
	lake.mesh = lm
	var lmat := StandardMaterial3D.new(); lmat.albedo_color = Color(0.08, 0.14, 0.22); lmat.roughness = 0.14; lmat.metallic = 0.28
	lake.material_override = lmat; lake.position = Vector3(0.0, -0.02, 0.0)
	_era_root.add_child(lake)
	_anim_water.append(lake)

	_build_winding_roads_and_bridges("prohibicia", pts, Color(0.24, 0.24, 0.28), false)

	var rng := RandomNumberGenerator.new()
	rng.seed = 1929
	var towers: Array[Transform3D] = []
	var lamps: Array[Transform3D] = []
	for _i in range(72):
		var bx := rng.randf_range(-10.5, 6.2)
		var bz := rng.randf_range(-5.8, 3.8)
		if not _is_clear_of_landmarks(bx, bz, pts, 1.35):
			continue
		var by := _sample_terrain_h("prohibicia", bx, bz)
		if by < 0.05:
			continue
		var h := rng.randf_range(0.45, 1.35)
		towers.append(Transform3D(Basis().scaled(Vector3(rng.randf_range(0.35, 0.62), h, rng.randf_range(0.35, 0.62))), Vector3(bx, by + h * 0.5, bz)))
		if rng.randf() < 0.45:
			lamps.append(Transform3D(Basis().scaled(Vector3(0.10, 0.10, 0.10)), Vector3(bx + 0.28, by + 0.22, bz)))

	_spawn_multimesh(towers, _box_mesh(Vector3(1.0, 1.0, 1.0), Color(0.20, 0.21, 0.26)))
	var lamp_m := _sphere_mesh(0.6, Color(1.0, 0.80, 0.34))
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

	# Grounded plinth / foundation stone so every landmark sits flush on the slope
	var plinth := MeshInstance3D.new()
	var pm := CylinderMesh.new(); pm.top_radius = 0.78; pm.bottom_radius = 0.92; pm.height = 0.26; pm.radial_segments = 10
	plinth.mesh = pm
	plinth.material_override = Toon.mat(Color(0.46, 0.42, 0.36) if era_id != "prohibicia" else Color(0.24, 0.24, 0.28), "", 0.0)
	plinth.position = Vector3(0.0, 0.05, 0.0)
	root.add_child(plinth)

	# Grounded selection aura disk (replaces ugly 2D UI circle buttons!)
	var ring := MeshInstance3D.new()
	var rm := TorusMesh.new(); rm.inner_radius = 0.84; rm.outer_radius = 1.02; rm.rings = 24; rm.ring_segments = 6
	ring.mesh = rm; ring.scale.y = 0.35; ring.position = Vector3(0.0, 0.08, 0.0)
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(1.0, 0.84, 0.32, 0.85)
	rmat.emission_enabled = true; rmat.emission = Color(1.0, 0.74, 0.24); rmat.emission_energy_multiplier = 1.2
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring.material_override = rmat
	root.add_child(ring)

	# Build unique architectural monument per encounter idx 0..9 + era
	var model_height := 1.45
	var mon := Node3D.new()
	mon.name = "MonumentStatic"
	root.add_child(mon)
	if idx == 9 and ResourceLoader.exists(str(BOSS_GLB_PATHS.get(era_id, ""))):
		var packed := load(str(BOSS_GLB_PATHS[era_id])) as PackedScene
		if packed:
			var glb := packed.instantiate()
			glb.scale = Vector3.ONE * 0.48
			glb.position = Vector3(0.0, 0.16, 0.0)
			mon.add_child(glb)
			model_height = 2.05
		else:
			model_height = _build_compound_monument(mon, era_id, idx)
	else:
		model_height = _build_compound_monument(mon, era_id, idx)
	MeshBatchHelper.merge_static_meshes(mon, false, "landmark_mon_%s_%d" % [era_id, idx])

	# Integrated world-language banner pole + emissive beacon crystal
	var pole := MeshInstance3D.new()
	var pom := CylinderMesh.new(); pom.top_radius = 0.025; pom.bottom_radius = 0.035; pom.height = 0.95; pom.radial_segments = 6
	pole.mesh = pom; pole.material_override = Toon.mat(Color(0.24, 0.16, 0.10), "", 0.0)
	pole.position = Vector3(0.45, 0.48, 0.35)
	root.add_child(pole)

	var flag := MeshInstance3D.new()
	var flm := BoxMesh.new(); flm.size = Vector3(0.42, 0.22, 0.04)
	flag.mesh = flm
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color(0.84, 0.20, 0.16); fmat.emission_enabled = true; fmat.emission = Color(0.32, 0.08, 0.06)
	flag.material_override = fmat
	flag.position = Vector3(0.66, 0.82, 0.35)
	root.add_child(flag)
	_anim_flags.append(flag)

	var beacon := MeshInstance3D.new()
	var bm := SphereMesh.new(); bm.radius = 0.14; bm.height = 0.28
	beacon.mesh = bm
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(1.0, 0.84, 0.36); bmat.emission_enabled = true; bmat.emission = Color(1.0, 0.72, 0.22)
	beacon.material_override = bmat
	beacon.position = Vector3(0.0, model_height + 0.18, 0.0)
	root.add_child(beacon)

	var veil := MeshInstance3D.new()
	var vm := CylinderMesh.new(); vm.top_radius = 0.62; vm.bottom_radius = 0.78; vm.height = 0.55; vm.radial_segments = 10
	veil.mesh = vm
	var vmat := StandardMaterial3D.new()
	vmat.albedo_color = Color(0.18, 0.16, 0.15, 0.48); vmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; vmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	veil.material_override = vmat; veil.position = Vector3(0.0, 0.42, 0.0)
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
	var stone := Toon.mat(Color(0.62, 0.57, 0.49), "", 0.0)
	var roof := Toon.mat(Color(0.68, 0.22, 0.16), "", 0.0)
	var timber := Toon.mat(Color(0.46, 0.30, 0.18), "", 0.0)
	var gold_m := Toon.pbr(Color(0.92, 0.74, 0.26), "", 0.28, 0.78)
	var marble := Toon.mat(Color(0.88, 0.84, 0.76), "", 0.0)
	var dark_stone := Toon.mat(Color(0.22, 0.22, 0.27), "", 0.0)

	if era_id == "stredovek":
		match idx:
			0: # Paris Twin-Spire Cathedral
				_add_box(root, Vector3(0.75, 0.65, 0.60), Vector3(0, 0.48, 0), stone)
				for sx in [-0.26, 0.26]:
					_add_box(root, Vector3(0.22, 0.85, 0.22), Vector3(sx, 0.90, 0.10), stone)
					_add_cone(root, 0.02, 0.18, 0.48, Vector3(sx, 1.54, 0.10), dark_stone, 4)
				return 1.80
			1: # Nuremberg Imperial Bastion
				_add_box(root, Vector3(0.84, 0.55, 0.70), Vector3(0, 0.42, 0), timber)
				_add_cone(root, 0.04, 0.52, 0.48, Vector3(0, 0.92, 0), roof, 4)
				_add_cyl(root, 0.18, 0.20, 1.10, Vector3(0.32, 0.70, -0.20), stone, 8)
				_add_cone(root, 0.02, 0.24, 0.42, Vector3(0.32, 1.44, -0.20), roof, 8)
				return 1.65
			2: # Barnabas Velvet Counting House
				_add_box(root, Vector3(0.88, 0.52, 0.62), Vector3(0, 0.42, 0), timber)
				_add_cone(root, 0.06, 0.60, 0.45, Vector3(0, 0.90, 0), roof, 4)
				_add_box(root, Vector3(0.22, 0.30, 0.22), Vector3(-0.34, 0.30, 0.24), gold_m)
				return 1.25
			3: # Venice Bell Campanile & Quay
				_add_box(root, Vector3(0.62, 0.34, 0.56), Vector3(0, 0.32, 0), stone)
				_add_box(root, Vector3(0.26, 1.22, 0.26), Vector3(-0.14, 0.80, 0), roof)
				_add_cone(root, 0.02, 0.22, 0.46, Vector3(-0.14, 1.62, 0), marble, 4)
				return 1.85
			4: # Danube Riverside Tavern
				_add_box(root, Vector3(0.82, 0.48, 0.58), Vector3(0, 0.40, 0), timber)
				_add_cone(root, 0.04, 0.58, 0.42, Vector3(0, 0.86, 0), roof, 4)
				_add_cyl(root, 0.26, 0.26, 0.14, Vector3(0.46, 0.38, 0.0), timber, 10).rotation_degrees.z = 90.0
				return 1.20
			5: # Kutna Hora Alchemist Tower
				_add_cyl(root, 0.32, 0.38, 1.05, Vector3(0, 0.68, 0), stone, 8)
				_add_sphere(root, 0.34, Vector3(0, 1.24, 0), gold_m)
				_add_cyl(root, 0.12, 0.14, 0.52, Vector3(0.32, 0.44, 0.22), dark_stone, 6)
				return 1.60
			6: # Vienna / Vysehrad Fortress Gate
				for tx in [-0.32, 0.32]:
					_add_box(root, Vector3(0.28, 0.95, 0.28), Vector3(tx, 0.64, 0), stone)
					_add_cone(root, 0.03, 0.22, 0.36, Vector3(tx, 1.28, 0), roof, 4)
				_add_box(root, Vector3(0.65, 0.42, 0.20), Vector3(0, 0.56, 0), stone)
				return 1.50
			7: # Karlstejn Royal Keep
				_add_box(root, Vector3(0.82, 0.72, 0.72), Vector3(0, 0.54, 0), stone)
				_add_box(root, Vector3(0.42, 1.15, 0.42), Vector3(-0.14, 0.85, -0.10), stone)
				_add_cone(root, 0.03, 0.36, 0.55, Vector3(-0.14, 1.68, -0.10), roof, 4)
				return 1.95
			8: # Prague Stone Bridge Gatehouse
				_add_box(root, Vector3(1.15, 0.24, 0.42), Vector3(0, 0.28, 0), stone)
				_add_box(root, Vector3(0.34, 0.92, 0.38), Vector3(0.28, 0.68, 0), stone)
				_add_cone(root, 0.02, 0.28, 0.48, Vector3(0.28, 1.38, 0), dark_stone, 4)
				return 1.65
			_:
				_add_box(root, Vector3(0.95, 0.85, 0.85), Vector3(0, 0.58, 0), stone)
				_add_cone(root, 0.04, 0.55, 0.85, Vector3(0, 1.42, 0), roof, 4)
				return 1.95
	elif era_id == "antika":
		var sand_s := Toon.mat(Color(0.82, 0.66, 0.38), "", 0.0)
		match idx:
			0, 8: # Abu Simbel / Sphinx Pylon
				for sx in [-0.34, 0.34]:
					_add_box(root, Vector3(0.32, 0.92, 0.44), Vector3(sx, 0.62, 0), sand_s)
				_add_box(root, Vector3(0.75, 0.28, 0.38), Vector3(0, 0.96, 0), gold_m)
				return 1.25
			1, 5: # Obelisk / Sundial
				_add_cone(root, 0.05, 0.16, 1.38, Vector3(0, 0.86, 0), sand_s, 4)
				_add_cone(root, 0.0, 0.08, 0.22, Vector3(0, 1.64, 0), gold_m, 4)
				return 1.75
			6: # Alexandria Pharos Lighthouse
				_add_box(root, Vector3(0.62, 0.58, 0.62), Vector3(0, 0.46, 0), marble)
				_add_cyl(root, 0.18, 0.24, 0.72, Vector3(0, 1.08, 0), marble, 8)
				_add_cyl(root, 0.12, 0.14, 0.28, Vector3(0, 1.56, 0), gold_m, 8)
				return 1.72
			_: # Colonnade / Pyramid Shrine
				_add_box(root, Vector3(0.82, 0.16, 0.72), Vector3(0, 0.24, 0), sand_s)
				for px in [-0.26, 0.0, 0.26]:
					_add_cyl(root, 0.07, 0.09, 0.68, Vector3(px, 0.64, 0.18), marble, 8)
				_add_cone(root, 0.04, 0.56, 0.52, Vector3(0, 1.22, -0.05), sand_s, 4)
				return 1.50
	elif era_id == "rim":
		match idx:
			3: # Capua Arena
				var ring := MeshInstance3D.new()
				var tm := TorusMesh.new(); tm.inner_radius = 0.34; tm.outer_radius = 0.56; tm.rings = 18; tm.ring_segments = 6
				ring.mesh = tm; ring.material_override = marble; ring.position = Vector3(0, 0.36, 0); ring.scale.y = 1.6
				root.add_child(ring)
				return 0.85
			4: # Vesuvius Villa
				_add_cone(root, 0.16, 0.66, 0.92, Vector3(-0.18, 0.62, -0.18), dark_stone, 8)
				_add_box(root, Vector3(0.56, 0.34, 0.46), Vector3(0.22, 0.32, 0.20), marble)
				_add_cone(root, 0.04, 0.34, 0.24, Vector3(0.22, 0.60, 0.20), roof, 4)
				return 1.15
			_: # Marble Temple / Aqueduct / Castrum
				_add_box(root, Vector3(0.84, 0.20, 0.68), Vector3(0, 0.26, 0), marble)
				for cx in [-0.28, 0.0, 0.28]:
					_add_cyl(root, 0.07, 0.08, 0.66, Vector3(cx, 0.66, 0.20), marble, 8)
				_add_cone(root, 0.05, 0.54, 0.36, Vector3(0, 1.14, 0), roof, 4)
				return 1.40
	else:
		# Prohibicia Art Deco Towers / Speakeasies / Docks / Alcatraz
		var deco := dark_stone
		if idx == 6 or idx == 7:
			_add_box(root, Vector3(0.88, 0.42, 0.72), Vector3(0, 0.38, 0), stone)
			_add_cyl(root, 0.14, 0.18, 1.12, Vector3(0.22, 0.76, -0.12), marble, 8)
			return 1.38
		var h := 0.95 + float(idx % 3) * 0.32
		_add_box(root, Vector3(0.76, h, 0.68), Vector3(0, 0.18 + h * 0.5, 0), deco)
		_add_box(root, Vector3(0.44, h * 0.48, 0.42), Vector3(0, 0.18 + h + h * 0.22, 0), gold_m if idx == 2 else deco)
		return 0.22 + h * 1.48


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
