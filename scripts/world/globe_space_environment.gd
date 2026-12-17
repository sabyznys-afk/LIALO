class_name GlobeSpaceEnvironment
extends Node3D

## LIALO 3D Space Environment — Ten Layered, Staggered-Rarity Ambient Animations.
## Compatible with OpenGL 3.3 GL Compatibility using MultiMeshInstance3D batching and shaders.
## Honors UiMotion.is_reduced_motion().

const UiMotion := preload("res://scripts/ui/ui_motion.gd")
const Toon := preload("res://scripts/toon_style.gd")
const SHADER_AURORA_PATH := "res://shaders/globe_aurora.gdshader"
const KREA_MOON_TEX_PATH := "res://assets/maps/krea_planet/krea_celestial_moon.png"
const KREA_SUN_TEX_PATH := "res://assets/maps/krea_planet/krea_celestial_sun.png"
const KREA_GAS_GIANT_TEX_PATH := "res://assets/maps/krea_planet/krea_celestial_gas_giant.png"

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

var _planet_radius: float = 27.0
var _scale_factor: float = 5.0
var _space_mat: ShaderMaterial = null
var _earth_mat: ShaderMaterial = null
var _clouds_mat: ShaderMaterial = null
var _atmos_mat: ShaderMaterial = null
var _sun_light: DirectionalLight3D = null

var _stars_inner_mm: MultiMeshInstance3D
var _stars_outer_mm: MultiMeshInstance3D
var _dust_mm: MultiMeshInstance3D
var _aurora_inst: MeshInstance3D
var _aurora_mat: ShaderMaterial
var _moon_pivot: Node3D
var _moon_inst: MeshInstance3D
var _ringed_pivot: Node3D
var _ringed_planet: MeshInstance3D
var _sun_inst: MeshInstance3D
var _sun_corona_inst: MeshInstance3D
var _sun_outer_glow_inst: MeshInstance3D
var _comet_node: Node3D
var _comet_active: bool = false
var _comet_age: float = 0.0
var _comet_life: float = 9.0
var _comet_start: Vector3 = Vector3.ZERO
var _comet_vel: Vector3 = Vector3.ZERO
var _next_comet_t: float = 14.0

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


static func get_ambient_system_names() -> Array[String]:
	return AMBIENT_SYSTEM_NAMES.duplicate()


func setup(
	p_planet_radius: float,
	p_space_mat: ShaderMaterial,
	p_earth_mat: ShaderMaterial,
	p_clouds_mat: ShaderMaterial,
	p_atmos_mat: ShaderMaterial,
	p_sun_light: DirectionalLight3D,
) -> void:
	_planet_radius = p_planet_radius
	_scale_factor = maxf(1.0, _planet_radius / 5.4)
	_space_mat = p_space_mat
	_earth_mat = p_earth_mat
	_clouds_mat = p_clouds_mat
	_atmos_mat = p_atmos_mat
	_sun_light = p_sun_light
	_rng.seed = 1571

	_build_drifting_stars()
	_build_cosmic_dust()
	_build_polar_aurora()
	_build_distant_celestials()
	_build_meteor_pool()


func _build_drifting_stars() -> void:
	var star_mesh := SphereMesh.new()
	star_mesh.radius = 0.042 * _scale_factor
	star_mesh.height = 0.084 * _scale_factor
	star_mesh.radial_segments = 10
	star_mesh.rings = 5
	var star_mat := StandardMaterial3D.new()
	star_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	star_mat.vertex_color_use_as_albedo = true
	star_mesh.surface_set_material(0, star_mat)

	var inner_mm := MultiMesh.new()
	inner_mm.transform_format = MultiMesh.TRANSFORM_3D
	inner_mm.use_colors = true
	inner_mm.mesh = star_mesh
	inner_mm.instance_count = 720
	for i in range(720):
		var u := _rng.randf_range(-1.0, 1.0)
		var phi := _rng.randf_range(0.0, TAU)
		var s := sqrt(maxf(0.0, 1.0 - u * u))
		var r := _rng.randf_range(34.0, 46.0) * _scale_factor
		var pos := Vector3(s * cos(phi), u, s * sin(phi)) * r
		var sc := _rng.randf_range(0.45, 1.45)
		inner_mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * sc), pos))
		var tint := Color(0.95, 0.89, 0.72) if (i % 3 == 0) else (Color(0.76, 0.86, 1.0) if (i % 5 == 0) else Color(0.96, 0.94, 0.90))
		tint *= _rng.randf_range(0.55, 1.15)
		tint.a = 1.0
		inner_mm.set_instance_color(i, tint)

	_stars_inner_mm = MultiMeshInstance3D.new()
	_stars_inner_mm.name = "DriftingStarsInner"
	_stars_inner_mm.multimesh = inner_mm
	_stars_inner_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_stars_inner_mm)

	var outer_mm := MultiMesh.new()
	outer_mm.transform_format = MultiMesh.TRANSFORM_3D
	outer_mm.use_colors = true
	outer_mm.mesh = star_mesh
	outer_mm.instance_count = 480
	for i in range(480):
		var u := _rng.randf_range(-1.0, 1.0)
		var phi := _rng.randf_range(0.0, TAU)
		var s := sqrt(maxf(0.0, 1.0 - u * u))
		var r := _rng.randf_range(46.0, 58.0) * _scale_factor
		var pos := Vector3(s * cos(phi), u, s * sin(phi)) * r
		var sc := _rng.randf_range(0.75, 2.05)
		outer_mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * sc), pos))
		var warm := Color(1.0, 0.86, 0.62) if (i % 4 == 0) else Color(0.84, 0.90, 1.0)
		warm *= _rng.randf_range(0.65, 1.25)
		warm.a = 1.0
		outer_mm.set_instance_color(i, warm)

	_stars_outer_mm = MultiMeshInstance3D.new()
	_stars_outer_mm.name = "DriftingStarsOuter"
	_stars_outer_mm.multimesh = outer_mm
	_stars_outer_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_stars_outer_mm)


func _build_cosmic_dust() -> void:
	var dust_mesh := SphereMesh.new()
	dust_mesh.radius = 0.026 * _scale_factor
	dust_mesh.height = 0.052 * _scale_factor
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
	mm.instance_count = 180
	for i in range(180):
		var ang := _rng.randf_range(0.0, TAU)
		var rad := _rng.randf_range(15.0, 30.0) * _scale_factor
		var elev := _rng.randf_range(-4.5, 4.5) * _scale_factor
		var pos := Vector3(cos(ang) * rad, elev + sin(ang * 2.0) * 1.4 * _scale_factor, sin(ang) * rad)
		var sc := _rng.randf_range(0.55, 1.35)
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * sc), pos))
		var dc := Color(0.88, 0.78, 0.56, _rng.randf_range(0.22, 0.48)) if (i % 2 == 0) else Color(0.58, 0.74, 0.92, _rng.randf_range(0.20, 0.44))
		mm.set_instance_color(i, dc)

	_dust_mm = MultiMeshInstance3D.new()
	_dust_mm.name = "CosmicDustBand"
	_dust_mm.multimesh = mm
	_dust_mm.rotation_degrees = Vector3(14.0, 0.0, -18.0)
	_dust_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_dust_mm)


func _build_polar_aurora() -> void:
	var aur_mesh := SphereMesh.new()
	var aur_r := _planet_radius + 0.16 * _scale_factor
	aur_mesh.radius = aur_r
	aur_mesh.height = aur_r * 2.0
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


func _load_krea_tex(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		var res := ResourceLoader.load(path)
		if res is Texture2D:
			return res as Texture2D
	return Toon.tex(path)


func _build_distant_celestials() -> void:
	# 1) Sculpted Crescent Moon (with Krea woodcut lunar surface texture)
	_moon_pivot = Node3D.new()
	_moon_pivot.name = "MoonOrbitPivot"
	_moon_pivot.rotation_degrees = Vector3(11.0, -42.0, 6.0)
	add_child(_moon_pivot)

	var moon_m := SphereMesh.new()
	moon_m.radius = 0.62 * _scale_factor
	moon_m.height = 1.24 * _scale_factor
	moon_m.radial_segments = 24
	moon_m.rings = 14
	var moon_mat := StandardMaterial3D.new()
	var moon_tex := _load_krea_tex(KREA_MOON_TEX_PATH)
	if moon_tex != null:
		moon_mat.albedo_texture = moon_tex
		moon_mat.albedo_color = Color(0.95, 0.91, 0.82)
	else:
		moon_mat.albedo_color = Color(0.86, 0.80, 0.68)
	moon_mat.roughness = 0.92
	moon_mat.emission_enabled = true
	moon_mat.emission = Color(0.32, 0.29, 0.24)
	moon_mat.emission_energy_multiplier = 0.25
	_moon_inst = MeshInstance3D.new()
	_moon_inst.name = "DistantMoon"
	_moon_inst.mesh = moon_m
	_moon_inst.material_override = moon_mat
	_moon_inst.position = Vector3(-18.5, 8.2, -16.0) * _scale_factor
	_moon_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_moon_pivot.add_child(_moon_inst)

	# 2) Distant Ringed Golden Planetoid (with Krea gas giant atmosphere texture)
	_ringed_pivot = Node3D.new()
	_ringed_pivot.name = "RingedPlanetoidPivot"
	_ringed_pivot.rotation_degrees = Vector3(-9.0, 128.0, 14.0)
	add_child(_ringed_pivot)

	var p_m := SphereMesh.new()
	p_m.radius = 0.48 * _scale_factor
	p_m.height = 0.96 * _scale_factor
	p_m.radial_segments = 20
	p_m.rings = 12
	var p_mat := StandardMaterial3D.new()
	var gg_tex := _load_krea_tex(KREA_GAS_GIANT_TEX_PATH)
	if gg_tex != null:
		p_mat.albedo_texture = gg_tex
		p_mat.albedo_color = Color(0.96, 0.90, 0.80)
	else:
		p_mat.albedo_color = Color(0.76, 0.62, 0.40)
	p_mat.roughness = 0.78
	p_mat.emission_enabled = true
	p_mat.emission = Color(0.35, 0.28, 0.16)
	p_mat.emission_energy_multiplier = 0.34
	_ringed_planet = MeshInstance3D.new()
	_ringed_planet.name = "DistantRingedPlanetoid"
	_ringed_planet.mesh = p_m
	_ringed_planet.material_override = p_mat
	_ringed_planet.position = Vector3(24.0, -5.5, -24.0) * _scale_factor
	_ringed_planet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ringed_pivot.add_child(_ringed_planet)

	var r_mesh := TorusMesh.new()
	r_mesh.inner_radius = 0.72 * _scale_factor
	r_mesh.outer_radius = 0.96 * _scale_factor
	r_mesh.rings = 32
	r_mesh.ring_segments = 6
	var r_mat := StandardMaterial3D.new()
	r_mat.albedo_color = Color(0.84, 0.70, 0.42, 0.72)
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

	# 3) Clearly Visible 3D Sun aligned with active sun_dir + native radial billboard corona bloom
	var sun_mesh := SphereMesh.new()
	sun_mesh.radius = 1.85 * _scale_factor
	sun_mesh.height = 3.70 * _scale_factor
	sun_mesh.radial_segments = 24
	sun_mesh.rings = 14
	var sun_mat := StandardMaterial3D.new()
	sun_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var sun_tex := _load_krea_tex(KREA_SUN_TEX_PATH)
	if sun_tex != null:
		sun_mat.albedo_texture = sun_tex
		sun_mat.albedo_color = Color(1.0, 0.94, 0.80)
	else:
		sun_mat.albedo_color = Color(1.0, 0.86, 0.46)
	_sun_inst = MeshInstance3D.new()
	_sun_inst.name = "VisibleSun"
	_sun_inst.mesh = sun_mesh
	_sun_inst.material_override = sun_mat
	_sun_inst.position = Vector3(0.55, 0.45, 0.70).normalized() * (48.0 * _scale_factor)
	_sun_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_sun_inst)

	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.24, 0.52, 0.82, 1.0])
	grad.colors = PackedColorArray([
		Color(1.0, 0.96, 0.78, 0.92),
		Color(1.0, 0.84, 0.44, 0.62),
		Color(1.0, 0.64, 0.22, 0.24),
		Color(0.95, 0.48, 0.14, 0.05),
		Color(0.90, 0.40, 0.10, 0.0),
	])
	var corona_tex := GradientTexture2D.new()
	corona_tex.width = 256
	corona_tex.height = 256
	corona_tex.fill = GradientTexture2D.FILL_RADIAL
	corona_tex.fill_from = Vector2(0.5, 0.5)
	corona_tex.fill_to = Vector2(0.5, 0.0)
	corona_tex.gradient = grad

	var corona_mesh := QuadMesh.new()
	corona_mesh.size = Vector2(18.0 * _scale_factor, 18.0 * _scale_factor)
	var corona_mat := StandardMaterial3D.new()
	corona_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	corona_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	corona_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	corona_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	corona_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	corona_mat.billboard_keep_scale = true
	corona_mat.albedo_texture = corona_tex
	corona_mat.albedo_color = Color(1.0, 0.92, 0.72, 1.0)
	_sun_corona_inst = MeshInstance3D.new()
	_sun_corona_inst.name = "VisibleSunCorona"
	_sun_corona_inst.mesh = corona_mesh
	_sun_corona_inst.material_override = corona_mat
	_sun_corona_inst.position = Vector3.ZERO
	_sun_corona_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sun_inst.add_child(_sun_corona_inst)
	_sun_outer_glow_inst = null

	# 4) Graceful occasional comet with luminous coma + tapered ion/dust tail
	_comet_node = Node3D.new()
	_comet_node.name = "GracefulComet"
	_comet_node.visible = false
	add_child(_comet_node)
	var coma_m := SphereMesh.new()
	coma_m.radius = 0.11 * _scale_factor
	coma_m.height = 0.22 * _scale_factor
	var coma_mat := StandardMaterial3D.new()
	coma_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	coma_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	coma_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	coma_mat.albedo_color = Color(0.92, 0.96, 1.0, 0.92)
	var coma_i := MeshInstance3D.new()
	coma_i.mesh = coma_m
	coma_i.material_override = coma_mat
	coma_i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_comet_node.add_child(coma_i)

	var tail_m := CylinderMesh.new()
	tail_m.top_radius = 0.004 * _scale_factor
	tail_m.bottom_radius = 0.095 * _scale_factor
	tail_m.height = 3.2 * _scale_factor
	tail_m.radial_segments = 8
	var tail_mat := StandardMaterial3D.new()
	tail_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tail_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tail_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	tail_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	tail_mat.albedo_color = Color(0.68, 0.84, 1.0, 0.44)
	var tail_i := MeshInstance3D.new()
	tail_i.mesh = tail_m
	tail_i.material_override = tail_mat
	tail_i.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	tail_i.position = Vector3(0.0, 0.0, 1.65 * _scale_factor)
	tail_i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_comet_node.add_child(tail_i)


func _build_meteor_pool() -> void:
	for i in range(6):
		var streak := CylinderMesh.new()
		streak.top_radius = 0.002 * _scale_factor
		streak.bottom_radius = 0.026 * _scale_factor
		streak.height = 1.65 * _scale_factor
		streak.radial_segments = 6
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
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
			var r_shell := _rng.randf_range(16.0, 26.0) * _scale_factor
			var start_p := base_dir * r_shell
			var tangent := shower_dir if shower_dir.length_squared() > 0.1 else base_dir.cross(Vector3(_rng.randf_range(-0.6, 0.6), 1.0, _rng.randf_range(-0.6, 0.6))).normalized()
			var speed := (_rng.randf_range(15.0, 24.0) if is_shower else _rng.randf_range(11.0, 18.0)) * _scale_factor
			m["active"] = true
			m["age"] = 0.0
			m["life"] = _rng.randf_range(0.75, 1.25)
			m["start"] = start_p
			m["vel"] = tangent * speed
			m["shower_style"] = is_shower
			mi.position = start_p
			mi.look_at(start_p + tangent, Vector3.UP)
			mi.rotate_object_local(Vector3.RIGHT, PI * 0.5)
			mat.albedo_color = Color(0.78, 0.92, 1.0, 0.90) if is_shower else Color(1.0, 0.88, 0.60, 0.92)
			mi.visible = true
			_active_meteors_spawned += 1
			return true
	return false


func step(delta: float, time_sec: float, sun_dir: Vector3, sun_visual_dir: Vector3 = Vector3.ZERO) -> void:
	var motion_on := not UiMotion.is_reduced_motion()
	if motion_on:
		_elapsed += delta
	var sky_sun_dir := sun_visual_dir.normalized() if sun_visual_dir.length_squared() > 0.001 else sun_dir.normalized()

	# 2. Slowly drifting distant stars (differential parallax)
	if motion_on:
		if is_instance_valid(_stars_inner_mm):
			_stars_inner_mm.rotation.y += delta * 0.0042
		if is_instance_valid(_stars_outer_mm):
			_stars_outer_mm.rotation.y -= delta * 0.0022
		# 4. Distant cosmic dust drift
		if is_instance_valid(_dust_mm):
			_dust_mm.rotation.y += delta * 0.011
		# 7. Distant celestial objects subtle orbital motion
		if is_instance_valid(_moon_pivot):
			_moon_pivot.rotation.y += delta * 0.009
		if is_instance_valid(_ringed_pivot):
			_ringed_pivot.rotation.y -= delta * 0.0055
			if is_instance_valid(_ringed_planet):
				_ringed_planet.rotation.y += delta * 0.06

	# 5. Atmospheric light pulses & 9. Solar activity variations
	var pulse_atmos := 0.92 + 0.14 * (0.5 + 0.5 * sin(time_sec * 0.65))
	var solar_mod := 1.0 + 0.04 * sin(time_sec * 0.42) + 0.018 * cos(time_sec * 1.15)

	if is_instance_valid(_sun_inst):
		_sun_inst.position = sky_sun_dir * (48.0 * _scale_factor)
		if motion_on:
			_sun_inst.rotation.y += delta * 0.035
		if is_instance_valid(_sun_corona_inst):
			var s_scale := 0.96 + 0.06 * sin(time_sec * 0.85)
			_sun_corona_inst.scale = Vector3(s_scale, s_scale, s_scale)
	if is_instance_valid(_sun_light):
		_sun_light.light_energy = 1.62 * solar_mod
		_sun_light.light_color = Color(1.0, 0.92 + 0.02 * sin(time_sec * 0.42), 0.78)
		_sun_light.look_at_from_position(sun_dir.normalized() * (24.0 * _scale_factor), Vector3.ZERO, Vector3.UP)

	# Graceful slow occasional comet pass (every ~20-32s, never constant or frantic)
	if motion_on and is_instance_valid(_comet_node):
		if not _comet_active:
			_next_comet_t -= delta
			if _next_comet_t <= 0.0:
				_comet_active = true
				_comet_age = 0.0
				_comet_life = _rng.randf_range(7.5, 10.5)
				var c_base := Vector3(_rng.randf_range(-0.9, 0.9), _rng.randf_range(-0.35, 0.55), -1.0).normalized()
				_comet_start = c_base * (28.0 * _scale_factor)
				var c_dir := c_base.cross(Vector3(0.25, 1.0, -0.15)).normalized()
				_comet_vel = c_dir * (3.8 * _scale_factor)
				_comet_node.position = _comet_start
				_comet_node.look_at(_comet_start + c_dir, Vector3.UP)
				_comet_node.visible = true
				_next_comet_t = _rng.randf_range(20.0, 32.0)
		else:
			_comet_age += delta
			var cf := clampf(_comet_age / maxf(0.5, _comet_life), 0.0, 1.0)
			if cf >= 1.0:
				_comet_active = false
				_comet_node.visible = false
			else:
				_comet_node.position = _comet_start + _comet_vel * _comet_age
				var sc_c := sin(cf * PI)
				_comet_node.scale = Vector3.ONE * lerpf(0.45, 1.0, sc_c)

	# 3, 6, 9, 10. Shader time & irradiance synchronization
	if _space_mat != null:
		_space_mat.set_shader_parameter("time_sec", time_sec)
		_space_mat.set_shader_parameter("sun_dir", sky_sun_dir)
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
			_next_single_meteor_t = _rng.randf_range(3.5, 7.5)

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
		"has_stars": is_instance_valid(_stars_inner_mm) and is_instance_valid(_stars_outer_mm),
		"has_dust": is_instance_valid(_dust_mm),
		"has_aurora": is_instance_valid(_aurora_inst),
		"has_celestials": is_instance_valid(_moon_inst) and is_instance_valid(_ringed_planet),
		"has_sun": is_instance_valid(_sun_inst),
	}
