class_name RegionWeatherController
extends Node3D
## OpenGL 3.3 GL Compatibility safe atmospheric weather layer for LIALO 3D regions.
## Uses MultiMeshInstance3D motes/streaks and drifting haze/sunbeam wisps
## (zero FogVolumes, zero extra Light3Ds) and respects UiMotion.is_reduced_motion().

const UiMotion := preload("res://scripts/ui/ui_motion.gd")

const ERA_WEATHER_PRESETS := {
	"pravek_ua": {
		"mote_count": 70,
		"mote_color": Color(1.0, 0.94, 0.74, 0.34),
		"mote_size": Vector3(0.08, 0.08, 0.08),
		"mote_vel": Vector3(0.48, 0.14, 0.22),
		"mote_is_streak": false,
		"wisp_count": 10,
		"wisp_color": Color(0.98, 0.92, 0.78, 0.08),
		"wisp_size": Vector2(8.5, 2.8),
		"wisp_vel": Vector3(0.32, 0.0, 0.12),
		"wisp_tilt": 0.0,
	},
	"antika": {
		"mote_count": 240,
		"mote_color": Color(0.98, 0.84, 0.48, 0.46),
		"mote_size": Vector3(0.13, 0.11, 0.13),
		"mote_vel": Vector3(1.15, 0.14, 0.34),
		"mote_is_streak": false,
		"wisp_count": 24,
		"wisp_color": Color(0.92, 0.74, 0.42, 0.13),
		"wisp_size": Vector2(11.5, 4.0),
		"wisp_vel": Vector3(0.75, 0.0, 0.18),
		"wisp_tilt": 0.0,
	},
	"rim": {
		"mote_count": 90,
		"mote_color": Color(1.0, 0.92, 0.62, 0.42),
		"mote_size": Vector3(0.09, 0.09, 0.09),
		"mote_vel": Vector3(0.42, 0.16, 0.18),
		"mote_is_streak": false,
		"wisp_count": 12,
		"wisp_color": Color(1.0, 0.90, 0.64, 0.10),
		"wisp_size": Vector2(5.2, 7.2),
		"wisp_vel": Vector3(0.18, 0.0, 0.08),
		"wisp_tilt": 0.52,
	},
	"vikings": {
		"mote_count": 135,
		"mote_color": Color(0.86, 0.94, 1.0, 0.44),
		"mote_size": Vector3(0.08, 0.08, 0.08),
		"mote_vel": Vector3(0.75, -1.65, 0.28),
		"mote_is_streak": false,
		"wisp_count": 18,
		"wisp_color": Color(0.72, 0.86, 0.96, 0.13),
		"wisp_size": Vector2(8.8, 3.0),
		"wisp_vel": Vector3(0.55, 0.0, 0.16),
		"wisp_tilt": 0.0,
	},
	"stredovek": {
		"mote_count": 120,
		"mote_color": Color(0.84, 0.88, 0.94, 0.34),
		"mote_size": Vector3(0.025, 0.42, 0.025),
		"mote_vel": Vector3(-0.65, -4.8, 0.22),
		"mote_is_streak": true,
		"wisp_count": 18,
		"wisp_color": Color(0.90, 0.88, 0.82, 0.12),
		"wisp_size": Vector2(7.0, 2.6),
		"wisp_vel": Vector3(0.32, 0.0, 0.10),
		"wisp_tilt": 0.0,
	},
	"objavy": {
		"mote_count": 115,
		"mote_color": Color(0.86, 0.96, 1.0, 0.38),
		"mote_size": Vector3(0.09, 0.14, 0.09),
		"mote_vel": Vector3(1.15, 0.28, 0.45),
		"mote_is_streak": false,
		"wisp_count": 16,
		"wisp_color": Color(0.78, 0.90, 0.96, 0.11),
		"wisp_size": Vector2(6.8, 2.4),
		"wisp_vel": Vector3(0.78, 0.0, 0.24),
		"wisp_tilt": 0.0,
	},
	"prohibicia": {
		"mote_count": 140,
		"mote_color": Color(0.76, 0.82, 0.92, 0.38),
		"mote_size": Vector3(0.024, 0.54, 0.024),
		"mote_vel": Vector3(-0.85, -6.2, 0.30),
		"mote_is_streak": true,
		"wisp_count": 16,
		"wisp_color": Color(0.94, 0.68, 0.32, 0.11),
		"wisp_size": Vector2(6.2, 3.0),
		"wisp_vel": Vector3(0.28, 0.0, 0.12),
		"wisp_tilt": 0.0,
	},
	"inca": {
		"mote_count": 110,
		"mote_color": Color(1.0, 0.88, 0.54, 0.34),
		"mote_size": Vector3(0.09, 0.09, 0.09),
		"mote_vel": Vector3(0.55, 0.22, 0.18),
		"mote_is_streak": false,
		"wisp_count": 20,
		"wisp_color": Color(0.94, 0.92, 0.86, 0.12),
		"wisp_size": Vector2(9.5, 3.2),
		"wisp_vel": Vector3(0.45, 0.0, 0.14),
		"wisp_tilt": 0.0,
	},
	"samurai": {
		"mote_count": 125,
		"mote_color": Color(0.96, 0.72, 0.78, 0.44),
		"mote_size": Vector3(0.08, 0.05, 0.08),
		"mote_vel": Vector3(0.85, -0.75, 0.30),
		"mote_is_streak": false,
		"wisp_count": 16,
		"wisp_color": Color(0.92, 0.86, 0.84, 0.10),
		"wisp_size": Vector2(8.0, 2.8),
		"wisp_vel": Vector3(0.38, 0.0, 0.12),
		"wisp_tilt": 0.0,
	},
	"pacific": {
		"mote_count": 100,
		"mote_color": Color(0.76, 0.96, 0.92, 0.34),
		"mote_size": Vector3(0.08, 0.08, 0.08),
		"mote_vel": Vector3(1.10, 0.20, 0.40),
		"mote_is_streak": false,
		"wisp_count": 14,
		"wisp_color": Color(0.84, 0.94, 0.94, 0.10),
		"wisp_size": Vector2(7.6, 2.6),
		"wisp_vel": Vector3(0.68, 0.0, 0.22),
		"wisp_tilt": 0.0,
	},
	"england_industrial": {
		"mote_count": 130,
		"mote_color": Color(0.78, 0.74, 0.66, 0.34),
		"mote_size": Vector3(0.025, 0.40, 0.025),
		"mote_vel": Vector3(-0.45, -3.8, 0.18),
		"mote_is_streak": true,
		"wisp_count": 22,
		"wisp_color": Color(0.72, 0.66, 0.56, 0.14),
		"wisp_size": Vector2(9.2, 3.4),
		"wisp_vel": Vector3(0.34, 0.0, 0.14),
		"wisp_tilt": 0.0,
	},
	"japan_1945": {
		"mote_count": 90,
		"mote_color": Color(0.98, 0.84, 0.56, 0.38),
		"mote_size": Vector3(0.08, 0.08, 0.08),
		"mote_vel": Vector3(0.28, 0.12, 0.14),
		"mote_is_streak": false,
		"wisp_count": 16,
		"wisp_color": Color(0.80, 0.76, 0.74, 0.11),
		"wisp_size": Vector2(8.4, 2.8),
		"wisp_vel": Vector3(0.24, 0.0, 0.08),
		"wisp_tilt": 0.0,
	},
	"usa_2027": {
		"mote_count": 115,
		"mote_color": Color(0.74, 0.90, 1.0, 0.42),
		"mote_size": Vector3(0.07, 0.07, 0.07),
		"mote_vel": Vector3(0.34, 0.16, 0.16),
		"mote_is_streak": false,
		"wisp_count": 14,
		"wisp_color": Color(0.76, 0.86, 0.98, 0.09),
		"wisp_size": Vector2(9.0, 2.8),
		"wisp_vel": Vector3(0.30, 0.0, 0.10),
		"wisp_tilt": 0.0,
	},
}

var _era_id: String = ""
var _world_w: float = 48.0
var _world_d: float = 32.0
var _time: float = 0.0

var _mote_mmi: MultiMeshInstance3D
var _wisp_mmi: MultiMeshInstance3D
var _mote_states: Array[Dictionary] = []
var _wisp_states: Array[Dictionary] = []
var _mote_base_vel: Vector3 = Vector3.ZERO
var _wisp_base_vel: Vector3 = Vector3.ZERO
var _mote_is_streak: bool = false
var _wisp_tilt: float = 0.0


func configure_era(era_id: String, world_w: float = 48.0, world_d: float = 32.0) -> void:
	_era_id = era_id
	_world_w = maxf(12.0, world_w)
	_world_d = maxf(12.0, world_d)
	_time = 0.0
	_mote_states.clear()
	_wisp_states.clear()

	for ch in get_children():
		ch.queue_free()

	var preset: Dictionary = ERA_WEATHER_PRESETS.get(era_id, ERA_WEATHER_PRESETS["stredovek"])
	_mote_base_vel = preset["mote_vel"]
	_wisp_base_vel = preset["wisp_vel"]
	_mote_is_streak = bool(preset["mote_is_streak"])
	_wisp_tilt = float(preset["wisp_tilt"])

	var rng := RandomNumberGenerator.new()
	rng.seed = era_id.hash() + 901

	# 1. Primary Motes / Rain Streaks
	var mote_count := int(preset["mote_count"])
	var mote_mesh := BoxMesh.new()
	mote_mesh.size = preset["mote_size"]
	var mote_mat := StandardMaterial3D.new()
	mote_mat.albedo_color = preset["mote_color"]
	mote_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mote_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mote_mat.no_depth_test = false
	mote_mesh.surface_set_material(0, mote_mat)

	_mote_mmi = MultiMeshInstance3D.new()
	_mote_mmi.name = "WeatherMotes"
	_mote_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mm_mote := MultiMesh.new()
	mm_mote.transform_format = MultiMesh.TRANSFORM_3D
	mm_mote.mesh = mote_mesh
	mm_mote.instance_count = mote_count
	_mote_mmi.multimesh = mm_mote
	add_child(_mote_mmi)

	var half_w := _world_w * 0.54
	var half_d := _world_d * 0.54
	for i in range(mote_count):
		var pos := Vector3(
			rng.randf_range(-half_w, half_w),
			rng.randf_range(0.35, 7.2),
			rng.randf_range(-half_d, half_d)
		)
		var speed_mul := rng.randf_range(0.75, 1.35)
		var sc := rng.randf_range(0.75, 1.35)
		var phase := rng.randf_range(0.0, TAU)
		_mote_states.append({"pos": pos, "mul": speed_mul, "scale": sc, "phase": phase})
		mm_mote.set_instance_transform(i, _make_mote_xform(pos, sc, phase))

	# 2. Secondary Atmospheric Wisps / Sunbeams / Soft Feathered Fog Sheets
	var wisp_count := int(preset["wisp_count"])
	var wisp_mesh := PlaneMesh.new()
	wisp_mesh.size = preset["wisp_size"]
	var wisp_mat := StandardMaterial3D.new()
	var w_col: Color = preset["wisp_color"]
	w_col.a = minf(w_col.a, 0.16)
	wisp_mat.albedo_color = w_col
	wisp_mat.albedo_texture = _get_soft_radial_wisp_tex()
	wisp_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wisp_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wisp_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	wisp_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	wisp_mesh.surface_set_material(0, wisp_mat)

	_wisp_mmi = MultiMeshInstance3D.new()
	_wisp_mmi.name = "WeatherWisps"
	_wisp_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mm_wisp := MultiMesh.new()
	mm_wisp.transform_format = MultiMesh.TRANSFORM_3D
	mm_wisp.mesh = wisp_mesh
	mm_wisp.instance_count = wisp_count
	_wisp_mmi.multimesh = mm_wisp
	add_child(_wisp_mmi)

	for j in range(wisp_count):
		var wpos := Vector3(
			rng.randf_range(-half_w, half_w),
			rng.randf_range(1.1, 3.8) if _wisp_tilt == 0.0 else rng.randf_range(2.6, 4.6),
			rng.randf_range(-half_d, half_d)
		)
		var wmul := rng.randf_range(0.7, 1.3)
		var wsc := rng.randf_range(0.85, 1.25)
		var wphase := rng.randf_range(0.0, TAU)
		_wisp_states.append({"pos": wpos, "mul": wmul, "scale": wsc, "phase": wphase})
		mm_wisp.set_instance_transform(j, _make_wisp_xform(wpos, wsc, wphase))


func step_weather(delta: float) -> void:
	if UiMotion.is_reduced_motion():
		return
	if delta <= 0.0:
		return
	_time += delta

	var half_w := _world_w * 0.56
	var half_d := _world_d * 0.56

	if is_instance_valid(_mote_mmi) and _mote_mmi.multimesh != null:
		var mm := _mote_mmi.multimesh
		for i in range(_mote_states.size()):
			var st := _mote_states[i]
			var pos: Vector3 = st["pos"]
			var mul: float = float(st["mul"])
			var phase: float = float(st["phase"])
			pos += _mote_base_vel * mul * delta
			if not _mote_is_streak:
				pos.y += sin(_time * 1.4 + phase) * 0.18 * delta
			if pos.x > half_w:
				pos.x -= half_w * 2.0
			elif pos.x < -half_w:
				pos.x += half_w * 2.0
			if pos.z > half_d:
				pos.z -= half_d * 2.0
			elif pos.z < -half_d:
				pos.z += half_d * 2.0
			if pos.y < 0.2:
				pos.y = 7.2
			elif pos.y > 7.4:
				pos.y = 0.35
			st["pos"] = pos
			mm.set_instance_transform(i, _make_mote_xform(pos, float(st["scale"]), phase))

	if is_instance_valid(_wisp_mmi) and _wisp_mmi.multimesh != null:
		var wmm := _wisp_mmi.multimesh
		for j in range(_wisp_states.size()):
			var wst := _wisp_states[j]
			var wpos: Vector3 = wst["pos"]
			var wmul: float = float(wst["mul"])
			var wphase: float = float(wst["phase"])
			wpos += _wisp_base_vel * wmul * delta
			if wpos.x > half_w:
				wpos.x -= half_w * 2.0
			elif wpos.x < -half_w:
				wpos.x += half_w * 2.0
			if wpos.z > half_d:
				wpos.z -= half_d * 2.0
			elif wpos.z < -half_d:
				wpos.z += half_d * 2.0
			wst["pos"] = wpos
			wmm.set_instance_transform(j, _make_wisp_xform(wpos, float(wst["scale"]), wphase))


func _make_mote_xform(pos: Vector3, sc: float, phase: float) -> Transform3D:
	var b := Basis()
	if _mote_is_streak:
		b = b.rotated(Vector3.FORWARD, 0.14)
	else:
		b = b.rotated(Vector3.UP, phase + _time * 0.35)
	b = b.scaled(Vector3.ONE * sc)
	return Transform3D(b, pos)


func _make_wisp_xform(pos: Vector3, sc: float, phase: float) -> Transform3D:
	var b := Basis()
	if _wisp_tilt != 0.0:
		b = b.rotated(Vector3.RIGHT, _wisp_tilt)
		b = b.rotated(Vector3.UP, 0.35)
	else:
		b = b.rotated(Vector3.UP, sin(phase) * 0.25)
	b = b.scaled(Vector3(sc, 1.0, sc))
	return Transform3D(b, pos)


static var _soft_wisp_tex: ImageTexture = null


static func _get_soft_radial_wisp_tex() -> ImageTexture:
	if _soft_wisp_tex != null:
		return _soft_wisp_tex
	var sz := 64
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var c := float(sz - 1) * 0.5
	for y in range(sz):
		for x in range(sz):
			var dx := (float(x) - c) / c
			var dy := (float(y) - c) / c
			var r2 := dx * dx + dy * dy
			var a := clampf(pow(maxf(0.0, 1.0 - r2), 2.2), 0.0, 1.0)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	_soft_wisp_tex = ImageTexture.create_from_image(img)
	return _soft_wisp_tex
