class_name GlobeSpaceEnvironment
extends Node3D

## LIALO 3D Space Environment — Ten Layered, Staggered-Rarity Ambient Animations,
## Luminous Sun + Corona, Cratered Moon, 2,600 Multi-Distance Parallax Stars,
## Galaxies, Nebulae, and 24 Floating 3D Asteroids.
## Compatible with OpenGL 3.3 GL Compatibility using MultiMeshInstance3D batching and shaders.
## Honors UiMotion.is_reduced_motion().

const UiMotion := preload("res://scripts/ui/ui_motion.gd")
const SHADER_AURORA_PATH := "res://shaders/globe_aurora.gdshader"
const SHADER_SUN_PATH := "res://shaders/globe_sun.gdshader"
const SHADER_SUN_CORONA_PATH := "res://shaders/globe_sun_corona.gdshader"
const SHADER_MOON_PATH := "res://shaders/globe_moon.gdshader"
const SHADER_STAR_TWINKLE_PATH := "res://shaders/globe_star_twinkle.gdshader"

const AMBIENT_SYSTEM_NAMES: Array[String] = [
	"shooting_stars",
	"drifting_stars",
	"nebula_motion",
	"cosmic_dust",
	"atmospheric_pulses",
	"polar_aurora",
	"distant_celestials",
	"meteor_showers",
	"solar_activity",
	"cloud_shadows_and_atmosphere",
]

var _planet_radius: float = 5.4
var _space_mat: ShaderMaterial = null
var _earth_mat: ShaderMaterial = null
var _clouds_mat: ShaderMaterial = null
var _atmos_mat: ShaderMaterial = null
var _sun_light: DirectionalLight3D = null

var _stars_inner_mm: MultiMeshInstance3D
var _stars_mid_mm: MultiMeshInstance3D
var _stars_outer_mm: MultiMeshInstance3D
var _star_mat: ShaderMaterial
var _dust_mm: MultiMeshInstance3D
var _aurora_inst: MeshInstance3D
var _aurora_mat: ShaderMaterial

var _sun_root: Node3D
var _sun_inst: MeshInstance3D
var _sun_mat: ShaderMaterial
var _sun_corona_inst: MeshInstance3D
var _sun_corona_mat: ShaderMaterial
var _sun_world_pos: Vector3 = Vector3(3.6, -6.8, -37.1)

var _moon_pivot: Node3D
var _moon_inst: MeshInstance3D
var _moon_mat: ShaderMaterial
var _ringed_pivot: Node3D
var _ringed_planet: MeshInstance3D

var _asteroid_mms: Array[MultiMeshInstance3D] = []
var _asteroid_states: Array[Array] = []  ## per MM: Array of {base_pos, axis, orbit_r, orbit_y, angle, orbit_spd, spin_spd, scale}
var _total_asteroids: int = 0
var _total_stars: int = 0

# Shooting stars & rare meteor shower pool
var _meteors: Array[Dictionary] = []
var _next_single_meteor_t: float = 1.6
var _next_shower_t: float = 28.0
var _shower_burst_left: int = 0
var _shower_gap_t: float = 0.0
var _rng := RandomNumberGenerator.new()

var _elapsed: float = 0.0
var _active_meteors_spawned: int = 0
var _active_showers_triggered: int = 0
var _reduced_motion_override: int = -1  ## -1 = follow UiMotion, 0 = off, 1 = forced on


static func get_ambient_system_names() -> Array[String]:
	return AMBIENT_SYSTEM_NAMES.duplicate()


func get_active_system_names() -> PackedStringArray:
	return PackedStringArray(AMBIENT_SYSTEM_NAMES)


func set_reduced_motion(enabled: bool) -> void:
	_reduced_motion_override = 1 if enabled else 0


func is_reduced_motion_active() -> bool:
	if _reduced_motion_override == 1:
		return true
	if _reduced_motion_override == 0:
		return UiMotion.is_reduced_motion()
	return UiMotion.is_reduced_motion()


func get_sun_visual_direction() -> Vector3:
	return _sun_world_pos.normalized()


func setup(
	p_planet_radius: float,
	p_space_mat: ShaderMaterial,
	p_earth_mat: ShaderMaterial,
	p_clouds_mat: ShaderMaterial,
	p_atmos_mat: ShaderMaterial,
	p_sun_light: DirectionalLight3D,
) -> void:
	_planet_radius = p_planet_radius
	_space_mat = p_space_mat
	_earth_mat = p_earth_mat
	_clouds_mat = p_clouds_mat
	_atmos_mat = p_atmos_mat
	_sun_light = p_sun_light
	_rng.seed = 1571

	_build_drifting_stars()
	_build_cosmic_dust()
	_build_polar_aurora()
	_build_sun_assembly()
	_build_distant_celestials()
	_build_floating_asteroids()
	_build_meteor_pool()


func _make_star_multimesh(node_name: String, star_mesh: Mesh, count: int, r_min: float, r_max: float, sc_min: float, sc_max: float, bright_bias: float) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = star_mesh
	mm.instance_count = count
	for i in range(count):
		var u := _rng.randf_range(-1.0, 1.0)
		var phi := _rng.randf_range(0.0, TAU)
		var s := sqrt(maxf(0.0, 1.0 - u * u))
		var r := _rng.randf_range(r_min, r_max)
		var pos := Vector3(s * cos(phi), u, s * sin(phi)) * r
		var sc := _rng.randf_range(sc_min, sc_max)
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * sc), pos))
		var tint: Color
		var mod_i := i % 7
		if mod_i == 0:
			tint = Color(1.0, 0.88, 0.64)  # Antique gold K-star
		elif mod_i == 2 or mod_i == 5:
			tint = Color(0.74, 0.86, 1.0)  # Blue-white B/A-star
		elif mod_i == 4:
			tint = Color(1.0, 0.80, 0.68)  # Warm amber giant
		else:
			tint = Color(0.97, 0.95, 0.90) # Ivory F/G-star
		tint *= _rng.randf_range(0.55, 1.18) * bright_bias
		tint.a = 1.0
		mm.set_instance_color(i, tint)

	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	_total_stars += count
	return mmi


func _build_drifting_stars() -> void:
	_total_stars = 0
	var star_mesh := SphereMesh.new()
	star_mesh.radius = 0.044
	star_mesh.height = 0.088
	star_mesh.radial_segments = 8
	star_mesh.rings = 4

	if ResourceLoader.exists(SHADER_STAR_TWINKLE_PATH):
		_star_mat = ShaderMaterial.new()
		_star_mat.shader = load(SHADER_STAR_TWINKLE_PATH)
		star_mesh.surface_set_material(0, _star_mat)
	else:
		var fb_mat := StandardMaterial3D.new()
		fb_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		fb_mat.vertex_color_use_as_albedo = true
		star_mesh.surface_set_material(0, fb_mat)

	_stars_inner_mm = _make_star_multimesh("DriftingStarsInner", star_mesh, 1000, 34.0, 46.0, 0.40, 1.25, 1.05)
	_stars_mid_mm = _make_star_multimesh("DriftingStarsMid", star_mesh, 900, 48.0, 62.0, 0.65, 1.75, 1.00)
	_stars_outer_mm = _make_star_multimesh("DriftingStarsOuter", star_mesh, 700, 64.0, 82.0, 0.85, 2.25, 0.92)


func _build_cosmic_dust() -> void:
	var dust_mesh := SphereMesh.new()
	dust_mesh.radius = 0.026
	dust_mesh.height = 0.052
	dust_mesh.radial_segments = 8
	dust_mesh.rings = 4
	var dust_mat := StandardMaterial3D.new()
	dust_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dust_mat.vertex_color_use_as_albedo = true
	dust_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dust_mesh.surface_set_material(0, dust_mat)

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = dust_mesh
	mm.instance_count = 240
	for i in range(240):
		var ang := _rng.randf_range(0.0, TAU)
		var rad := _rng.randf_range(12.5, 31.0)
		var elev := _rng.randf_range(-5.5, 5.5)
		var pos := Vector3(cos(ang) * rad, elev + sin(ang * 2.0) * 1.6, sin(ang) * rad)
		var sc := _rng.randf_range(0.50, 1.35)
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * sc), pos))
		var dc := Color(0.90, 0.78, 0.56, _rng.randf_range(0.18, 0.42)) if (i % 2 == 0) else Color(0.58, 0.74, 0.94, _rng.randf_range(0.16, 0.38))
		mm.set_instance_color(i, dc)

	_dust_mm = MultiMeshInstance3D.new()
	_dust_mm.name = "CosmicDustBand"
	_dust_mm.multimesh = mm
	_dust_mm.rotation_degrees = Vector3(14.0, 0.0, -18.0)
	_dust_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_dust_mm)


func _build_polar_aurora() -> void:
	var aur_mesh := SphereMesh.new()
	aur_mesh.radius = _planet_radius + 0.16
	aur_mesh.height = (_planet_radius + 0.16) * 2.0
	aur_mesh.radial_segments = 64
	aur_mesh.rings = 24
	_aurora_mat = ShaderMaterial.new()
	if ResourceLoader.exists(SHADER_AURORA_PATH):
		_aurora_mat.shader = load(SHADER_AURORA_PATH)
	_aurora_inst = MeshInstance3D.new()
	_aurora_inst.name = "PolarAuroraShell"
	_aurora_inst.mesh = aur_mesh
	_aurora_inst.material_override = _aurora_mat
	_aurora_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_aurora_inst)


func _build_sun_assembly() -> void:
	_sun_root = Node3D.new()
	_sun_root.name = "SunAssembly"
	_sun_root.position = _sun_world_pos
	add_child(_sun_root)

	var sun_sphere := SphereMesh.new()
	sun_sphere.radius = 1.90
	sun_sphere.height = 3.80
	sun_sphere.radial_segments = 32
	sun_sphere.rings = 16
	_sun_mat = ShaderMaterial.new()
	if ResourceLoader.exists(SHADER_SUN_PATH):
		_sun_mat.shader = load(SHADER_SUN_PATH)
	_sun_inst = MeshInstance3D.new()
	_sun_inst.name = "LuminousSun"
	_sun_inst.mesh = sun_sphere
	_sun_inst.material_override = _sun_mat
	_sun_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sun_root.add_child(_sun_inst)

	var corona_quad := QuadMesh.new()
	corona_quad.size = Vector2(11.6, 11.6)
	_sun_corona_mat = ShaderMaterial.new()
	if ResourceLoader.exists(SHADER_SUN_CORONA_PATH):
		_sun_corona_mat.shader = load(SHADER_SUN_CORONA_PATH)
	_sun_corona_inst = MeshInstance3D.new()
	_sun_corona_inst.name = "SunCoronaHalo"
	_sun_corona_inst.mesh = corona_quad
	_sun_corona_inst.material_override = _sun_corona_mat
	_sun_corona_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sun_root.add_child(_sun_corona_inst)


func _build_distant_celestials() -> void:
	# 1) Detailed Cratered 3D Moon (left space margin with natural shadows & craters)
	_moon_pivot = Node3D.new()
	_moon_pivot.name = "MoonOrbitPivot"
	_moon_pivot.rotation_degrees = Vector3.ZERO
	add_child(_moon_pivot)

	var moon_m := SphereMesh.new()
	moon_m.radius = 1.05
	moon_m.height = 2.10
	moon_m.radial_segments = 48
	moon_m.rings = 24
	_moon_mat = ShaderMaterial.new()
	if ResourceLoader.exists(SHADER_MOON_PATH):
		_moon_mat.shader = load(SHADER_MOON_PATH)
	_moon_inst = MeshInstance3D.new()
	_moon_inst.name = "DistantMoon"
	_moon_inst.mesh = moon_m
	_moon_inst.material_override = _moon_mat
	_moon_inst.position = Vector3(-15.2, -1.1, -1.0)
	_moon_inst.rotation_degrees = Vector3(12.0, 24.0, -8.0)
	_moon_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_moon_pivot.add_child(_moon_inst)

	# 2) Distant Ringed Golden Planetoid
	_ringed_pivot = Node3D.new()
	_ringed_pivot.name = "RingedPlanetoidPivot"
	_ringed_pivot.rotation_degrees = Vector3(-8.0, 22.0, 10.0)
	add_child(_ringed_pivot)

	var p_m := SphereMesh.new()
	p_m.radius = 0.56
	p_m.height = 1.12
	p_m.radial_segments = 24
	p_m.rings = 14
	var p_mat := StandardMaterial3D.new()
	p_mat.albedo_color = Color(0.76, 0.62, 0.42)
	p_mat.roughness = 0.78
	p_mat.emission_enabled = true
	p_mat.emission = Color(0.42, 0.33, 0.18)
	p_mat.emission_energy_multiplier = 0.36
	_ringed_planet = MeshInstance3D.new()
	_ringed_planet.name = "DistantRingedPlanetoid"
	_ringed_planet.mesh = p_m
	_ringed_planet.material_override = p_mat
	_ringed_planet.position = Vector3(-16.5, -11.5, -24.0)
	_ringed_planet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ringed_pivot.add_child(_ringed_planet)

	var r_mesh := TorusMesh.new()
	r_mesh.inner_radius = 0.84
	r_mesh.outer_radius = 1.16
	r_mesh.rings = 36
	r_mesh.ring_segments = 6
	var r_mat := StandardMaterial3D.new()
	r_mat.albedo_color = Color(0.84, 0.70, 0.44, 0.70)
	r_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	r_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var ring_inst := MeshInstance3D.new()
	ring_inst.name = "PlanetoidRing"
	ring_inst.mesh = r_mesh
	ring_inst.material_override = r_mat
	ring_inst.scale = Vector3(1.0, 0.16, 1.0)
	ring_inst.rotation_degrees = Vector3(24.0, 0.0, -16.0)
	ring_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ringed_planet.add_child(ring_inst)


func _build_craggy_asteroid_mesh(variant_idx: int) -> ArrayMesh:
	var base := SphereMesh.new()
	base.radius = 0.5
	base.height = 1.0
	base.radial_segments = 14
	base.rings = 8
	var mdt := MeshDataTool.new()
	var arr := base.get_mesh_arrays()
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	mdt.create_from_surface(am, 0)

	var stretch := Vector3(1.25, 0.82, 0.95) if variant_idx == 0 else (Vector3(0.88, 1.18, 0.76) if variant_idx == 1 else Vector3(1.38, 0.72, 1.12))
	var seed_off := float(variant_idx) * 3.71
	for vi in range(mdt.get_vertex_count()):
		var v := mdt.get_vertex(vi)
		var dir := v.normalized()
		var n1 := sin(dir.x * 4.3 + seed_off) * cos(dir.y * 3.9 - seed_off) * 0.18
		var n2 := sin(dir.z * 6.7 + dir.x * 5.1 + seed_off) * 0.11
		var crater := maxf(0.0, dir.dot(Vector3(0.4, 0.7, 0.5).normalized()) - 0.55) * 0.28
		var rad := 0.5 * (1.0 + n1 + n2 - crater)
		mdt.set_vertex(vi, dir * stretch * rad)

	am.clear_surfaces()
	mdt.commit_to_surface(am)
	# Recompute normals cleanly
	var st := SurfaceTool.new()
	st.create_from(am, 0)
	st.generate_normals()
	var out_mesh := st.commit()
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(0.54, 0.47, 0.39) if variant_idx == 0 else (Color(0.46, 0.44, 0.42) if variant_idx == 1 else Color(0.60, 0.50, 0.38))
	rmat.roughness = 0.92
	rmat.metallic = 0.10
	out_mesh.surface_set_material(0, rmat)
	return out_mesh


func _build_floating_asteroids() -> void:
	_asteroid_mms.clear()
	_asteroid_states.clear()
	_total_asteroids = 0

	# Curated hero asteroids framed in left/right cosmic margins + scattered outer belt
	var hero_positions: Array[Vector3] = [
		Vector3(-10.8, 3.4, -3.2),
		Vector3(-12.4, -4.6, -4.8),
		Vector3(-13.8, 5.2, -9.5),
		Vector3(11.6, -3.8, -5.4),
		Vector3(13.2, 4.4, -8.2),
		Vector3(10.5, -5.8, 1.2),
	]

	var per_variant := 8
	for v_idx in range(3):
		var a_mesh := _build_craggy_asteroid_mesh(v_idx)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = a_mesh
		mm.instance_count = per_variant

		var state_list: Array = []
		for i in range(per_variant):
			var g_idx := v_idx * per_variant + i
			var pos: Vector3
			if g_idx < hero_positions.size():
				pos = hero_positions[g_idx]
			else:
				var ang := float(g_idx) * (TAU / 18.0) + _rng.randf_range(-0.18, 0.18)
				var rad := _rng.randf_range(12.2, 24.0)
				var elev := _rng.randf_range(-6.5, 6.5)
				pos = Vector3(cos(ang) * rad, elev, sin(ang) * rad - 4.0)
			var sc := _rng.randf_range(0.16, 0.34) if g_idx < hero_positions.size() else _rng.randf_range(0.11, 0.28)
			var axis := Vector3(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 1.0)).normalized()
			var spin_spd := _rng.randf_range(0.08, 0.28)
			var orbit_spd := _rng.randf_range(0.008, 0.022)
			var angle := atan2(pos.z, pos.x)
			var orbit_r := Vector2(pos.x, pos.z).length()
			var xform := Transform3D(Basis(axis, _rng.randf() * TAU).scaled(Vector3.ONE * sc), pos)
			mm.set_instance_transform(i, xform)
			state_list.append({
				"orbit_r": orbit_r,
				"orbit_y": pos.y,
				"angle": angle,
				"orbit_spd": orbit_spd,
				"axis": axis,
				"spin_angle": _rng.randf() * TAU,
				"spin_spd": spin_spd,
				"scale": sc,
			})
			_total_asteroids += 1

		var mmi := MultiMeshInstance3D.new()
		mmi.name = "FloatingAsteroids_%d" % v_idx
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mmi)
		_asteroid_mms.append(mmi)
		_asteroid_states.append(state_list)


func _build_meteor_pool() -> void:
	for i in range(6):
		var streak := CylinderMesh.new()
		streak.top_radius = 0.002
		streak.bottom_radius = 0.028
		streak.height = 1.85
		streak.radial_segments = 6
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(1.0, 0.90, 0.64, 0.92)
		var mi := MeshInstance3D.new()
		mi.name = "ShootingStar_%d" % i
		mi.mesh = streak
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		add_child(mi)
		_meteors.append({
			"node": mi,
			"mat": mat,
			"active": false,
			"age": 0.0,
			"life": 1.1,
			"start": Vector3.ZERO,
			"vel": Vector3.ZERO,
			"shower_style": false,
		})


func trigger_meteor_shower_now(count: int = 5) -> void:
	_active_showers_triggered += 1
	_shower_burst_left = maxi(1, count)
	_shower_gap_t = 0.0


func _spawn_meteor(shower_dir: Vector3 = Vector3.ZERO, is_shower: bool = false) -> bool:
	for m in _meteors:
		if not bool(m["active"]):
			var mi := m["node"] as MeshInstance3D
			var mat := m["mat"] as StandardMaterial3D
			var base_dir := Vector3(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-0.6, 0.8), _rng.randf_range(-1.0, 1.0)).normalized()
			var r_shell := _rng.randf_range(17.0, 28.0)
			var start_p := base_dir * r_shell
			var tangent := shower_dir if shower_dir.length_squared() > 0.1 else base_dir.cross(Vector3(_rng.randf_range(-0.6, 0.6), 1.0, _rng.randf_range(-0.6, 0.6))).normalized()
			var speed := _rng.randf_range(15.0, 24.0) if is_shower else _rng.randf_range(11.0, 18.0)
			m["active"] = true
			m["age"] = 0.0
			m["life"] = _rng.randf_range(0.75, 1.25)
			m["start"] = start_p
			m["vel"] = tangent * speed
			m["shower_style"] = is_shower
			mi.position = start_p
			mi.look_at(start_p + tangent, Vector3.UP)
			mi.rotate_object_local(Vector3.RIGHT, PI * 0.5)
			mat.albedo_color = Color(0.78, 0.92, 1.0, 0.92) if is_shower else Color(1.0, 0.88, 0.60, 0.92)
			mi.visible = true
			_active_meteors_spawned += 1
			return true
	return false


func step(delta: float, time_sec: float, sun_dir: Vector3) -> void:
	var motion_on := not is_reduced_motion_active()
	if motion_on:
		_elapsed += delta

	# 2. Slowly drifting distant stars (3-layer differential parallax)
	if motion_on:
		if is_instance_valid(_stars_inner_mm):
			_stars_inner_mm.rotation.y += delta * 0.0038
		if is_instance_valid(_stars_mid_mm):
			_stars_mid_mm.rotation.y -= delta * 0.0020
		if is_instance_valid(_stars_outer_mm):
			_stars_outer_mm.rotation.y += delta * 0.0010
		# 4. Distant cosmic dust drift
		if is_instance_valid(_dust_mm):
			_dust_mm.rotation.y += delta * 0.009
		# 7. Distant celestial objects subtle orbital motion
		if is_instance_valid(_moon_pivot):
			_moon_pivot.rotation.y += delta * 0.0055
		if is_instance_valid(_ringed_pivot):
			_ringed_pivot.rotation.y -= delta * 0.0045
			if is_instance_valid(_ringed_planet):
				_ringed_planet.rotation.y += delta * 0.05
		# Floating asteroid gentle tumbling & orbit
		for vi in range(_asteroid_mms.size()):
			var mmi := _asteroid_mms[vi]
			if not is_instance_valid(mmi) or mmi.multimesh == null:
				continue
			var states: Array = _asteroid_states[vi]
			for ai in range(states.size()):
				var st: Dictionary = states[ai]
				var ang := float(st["angle"]) + delta * float(st["orbit_spd"])
				var spin := float(st["spin_angle"]) + delta * float(st["spin_spd"])
				st["angle"] = ang
				st["spin_angle"] = spin
				var r := float(st["orbit_r"])
				var pos := Vector3(cos(ang) * r, float(st["orbit_y"]) + sin(ang * 2.0) * 0.25, sin(ang) * r)
				var b := Basis(st["axis"] as Vector3, spin).scaled(Vector3.ONE * float(st["scale"]))
				mmi.multimesh.set_instance_transform(ai, Transform3D(b, pos))

	# 5. Atmospheric light pulses & 9. Solar activity variations
	var pulse_atmos := 0.92 + 0.12 * (0.5 + 0.5 * sin(time_sec * 0.65))
	var solar_mod := 1.0 + 0.04 * sin(time_sec * 0.42) + 0.018 * cos(time_sec * 1.15)

	if is_instance_valid(_sun_light):
		_sun_light.light_energy = 1.56 * solar_mod
		_sun_light.light_color = Color(1.0, 0.92 + 0.02 * sin(time_sec * 0.42), 0.78)

	# 3, 6, 9, 10. Shader time & irradiance synchronization
	if _star_mat != null:
		_star_mat.set_shader_parameter("time_sec", time_sec)
		_star_mat.set_shader_parameter("motion_enabled", 1.0 if motion_on else 0.0)
	if _sun_mat != null:
		_sun_mat.set_shader_parameter("time_sec", time_sec)
		_sun_mat.set_shader_parameter("solar_activity", solar_mod)
	if _sun_corona_mat != null:
		_sun_corona_mat.set_shader_parameter("time_sec", time_sec)
		_sun_corona_mat.set_shader_parameter("solar_activity", solar_mod)
	if _moon_mat != null:
		_moon_mat.set_shader_parameter("sun_dir", sun_dir)
	if _space_mat != null:
		_space_mat.set_shader_parameter("time_sec", time_sec)
		_space_mat.set_shader_parameter("sun_dir", sun_dir)
		_space_mat.set_shader_parameter("sun_visual_dir", get_sun_visual_direction())
		_space_mat.set_shader_parameter("solar_activity", solar_mod)
	if _earth_mat != null:
		_earth_mat.set_shader_parameter("time_sec", time_sec)
		_earth_mat.set_shader_parameter("solar_pulse", solar_mod)
		_earth_mat.set_shader_parameter("cloud_shadow_strength", 0.21 + 0.03 * sin(time_sec * 0.30))
	if _clouds_mat != null:
		_clouds_mat.set_shader_parameter("time_sec", time_sec)
	if _atmos_mat != null:
		_atmos_mat.set_shader_parameter("time_sec", time_sec)
		_atmos_mat.set_shader_parameter("pulse_strength", pulse_atmos)
	if _aurora_mat != null:
		_aurora_mat.set_shader_parameter("time_sec", time_sec)
		_aurora_mat.set_shader_parameter("sun_dir", sun_dir)

	# 1 & 8. Shooting stars & rare meteor showers
	if motion_on:
		_next_single_meteor_t -= delta
		if _next_single_meteor_t <= 0.0:
			_spawn_meteor(Vector3.ZERO, false)
			_next_single_meteor_t = _rng.randf_range(3.2, 6.8)

		if _shower_burst_left <= 0:
			_next_shower_t -= delta
			if _next_shower_t <= 0.0:
				trigger_meteor_shower_now(5)
				_next_shower_t = _rng.randf_range(28.0, 42.0)
		else:
			_shower_gap_t -= delta
			if _shower_gap_t <= 0.0:
				var shower_dir := Vector3(-0.78, -0.45, 0.42).normalized()
				_spawn_meteor(shower_dir, true)
				_shower_burst_left -= 1
				_shower_gap_t = 0.22

	for m in _meteors:
		if not bool(m["active"]):
			continue
		var mi := m["node"] as MeshInstance3D
		var mat := m["mat"] as StandardMaterial3D
		if not motion_on:
			continue
		m["age"] = float(m["age"]) + delta
		var life := float(m["life"])
		var frac := clampf(float(m["age"]) / maxf(0.05, life), 0.0, 1.0)
		if frac >= 1.0:
			m["active"] = false
			mi.visible = false
			continue
		mi.position = (m["start"] as Vector3) + (m["vel"] as Vector3) * float(m["age"])
		var fade := sin(frac * PI)
		var c := mat.albedo_color
		c.a = fade * 0.92
		mat.albedo_color = c
		mi.scale = Vector3(1.0, 0.6 + fade * 0.9, 1.0)


func get_active_telemetry() -> Dictionary:
	return {
		"system_count": AMBIENT_SYSTEM_NAMES.size(),
		"systems": AMBIENT_SYSTEM_NAMES.duplicate(),
		"elapsed_sec": _elapsed,
		"meteors_spawned": _active_meteors_spawned,
		"showers_triggered": _active_showers_triggered,
		"star_count": _total_stars,
		"asteroid_count": _total_asteroids,
		"has_sun": is_instance_valid(_sun_inst) and is_instance_valid(_sun_corona_inst),
		"has_moon": is_instance_valid(_moon_inst),
		"has_stars": is_instance_valid(_stars_inner_mm) and is_instance_valid(_stars_mid_mm) and is_instance_valid(_stars_outer_mm),
		"has_dust": is_instance_valid(_dust_mm),
		"has_aurora": is_instance_valid(_aurora_inst),
		"has_celestials": is_instance_valid(_moon_inst) and is_instance_valid(_ringed_planet) and is_instance_valid(_sun_inst),
		"has_galaxies": _space_mat != null,
	}
