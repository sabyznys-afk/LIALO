class_name TavernRealityShiftController
extends RefCounted

## Deterministically transforms the surrounding 3D Tavern Environment (stone walls,
## ambient twilight/dusk, hearth/window lights, and fog) during Power Card manifestations.
## Cleanly resets everything to baseline when deactivated or cancelled.

const WALL_SHIFT_SHADER := preload("res://shaders/tavern_wall_shift.gdshader")

const MODE_IDS := {
	"SPEC_VAMPIRE": 1,
	"SPEC_STORM": 2,
	"SPEC_MIRROR": 3,
	"SPEC_ALCHEMIST": 4,
	"SPEC_PHOENIX": 5,
	"SPEC_MIDAS": 6,
	"SPEC_CHRONOS": 7,
	"SPEC_ORACLE": 8,
	"SPEC_JESTER": 9,
	"SPEC_HEX": 10,
	"SPEC_MAGNET": 11,
	"SPEC_SHIELD": 12,
	"SPEC_GAMBLER": 13,
	"SPEC_PLAGUE": 14,
	"SPEC_CROWN": 15,
	"SPEC_ERA_RA": 16,
	"SPEC_ERA_AQUILA": 17,
	"SPEC_ERA_GOLEM": 18,
	"SPEC_ERA_KRAKEN": 19,
	"SPEC_ERA_TOMMY": 20,
	"SPEC_ERA_RUNE": 21,
	"SPEC_ERA_IVORY": 22,
}

const TAKEOVER_PRESETS := {
	"frost": {"accent": Color(0.56, 0.88, 1.0), "dusk": 0.78, "hearth_mul": 0.16, "fog": Color(0.06, 0.14, 0.22), "fog_density": 0.062},
	"storm": {"accent": Color(0.30, 0.86, 1.0), "dusk": 0.82, "hearth_mul": 0.22, "fog": Color(0.03, 0.07, 0.16), "fog_density": 0.058},
	"crimson_siphon": {"accent": Color(0.94, 0.12, 0.20), "dusk": 0.90, "hearth_mul": 0.18, "fog": Color(0.16, 0.02, 0.04), "fog_density": 0.060},
	"solar_burn": {"accent": Color(1.0, 0.58, 0.14), "dusk": 0.44, "hearth_mul": 1.65, "fog": Color(0.20, 0.08, 0.02), "fog_density": 0.052},
	"mirror_aura": {"accent": Color(0.68, 0.94, 1.0), "dusk": 0.58, "hearth_mul": 0.42, "fog": Color(0.08, 0.14, 0.22), "fog_density": 0.050},
	"arcane_veil": {"accent": Color(0.66, 0.30, 0.98), "dusk": 0.84, "hearth_mul": 0.20, "fog": Color(0.09, 0.03, 0.16), "fog_density": 0.058},
}

const SHIFT_PRESETS := {
	"SPEC_VAMPIRE": {"accent": Color(0.92, 0.08, 0.16), "dusk": 0.90, "hearth_mul": 0.18, "fog": Color(0.14, 0.02, 0.04)},
	"SPEC_STORM": {"accent": Color(0.32, 0.92, 1.0), "dusk": 0.78, "hearth_mul": 0.25, "fog": Color(0.03, 0.08, 0.16)},
	"SPEC_MIRROR": {"accent": Color(0.68, 0.94, 1.0), "dusk": 0.62, "hearth_mul": 0.35, "fog": Color(0.08, 0.14, 0.22)},
	"SPEC_ALCHEMIST": {"accent": Color(0.46, 0.98, 0.42), "dusk": 0.56, "hearth_mul": 0.48, "fog": Color(0.04, 0.14, 0.06)},
	"SPEC_PHOENIX": {"accent": Color(1.0, 0.46, 0.10), "dusk": 0.48, "hearth_mul": 1.65, "fog": Color(0.18, 0.05, 0.02)},
	"SPEC_MIDAS": {"accent": Color(1.0, 0.84, 0.22), "dusk": 0.45, "hearth_mul": 1.20, "fog": Color(0.16, 0.12, 0.02)},
	"SPEC_CHRONOS": {"accent": Color(0.76, 0.82, 0.92), "dusk": 0.72, "hearth_mul": 0.20, "fog": Color(0.08, 0.08, 0.10)},
	"SPEC_ORACLE": {"accent": Color(0.38, 0.94, 0.80), "dusk": 0.70, "hearth_mul": 0.32, "fog": Color(0.03, 0.12, 0.12)},
	"SPEC_JESTER": {"accent": Color(0.96, 0.32, 0.82), "dusk": 0.64, "hearth_mul": 0.55, "fog": Color(0.14, 0.03, 0.14)},
	"SPEC_HEX": {"accent": Color(0.62, 0.24, 0.96), "dusk": 0.88, "hearth_mul": 0.15, "fog": Color(0.08, 0.02, 0.14)},
	"SPEC_MAGNET": {"accent": Color(0.42, 0.82, 1.0), "dusk": 0.65, "hearth_mul": 0.40, "fog": Color(0.04, 0.09, 0.16)},
	"SPEC_SHIELD": {"accent": Color(0.84, 0.78, 0.42), "dusk": 0.42, "hearth_mul": 0.85, "fog": Color(0.09, 0.08, 0.06)},
	"SPEC_GAMBLER": {"accent": Color(0.98, 0.64, 0.22), "dusk": 0.74, "hearth_mul": 0.55, "fog": Color(0.10, 0.06, 0.02)},
	"SPEC_PLAGUE": {"accent": Color(0.46, 0.92, 1.0), "dusk": 0.75, "hearth_mul": 0.22, "fog": Color(0.05, 0.12, 0.18)},
	"SPEC_CROWN": {"accent": Color(1.0, 0.86, 0.28), "dusk": 0.38, "hearth_mul": 1.30, "fog": Color(0.14, 0.10, 0.03)},
	"SPEC_ERA_RA": {"accent": Color(1.0, 0.84, 0.22), "dusk": 0.42, "hearth_mul": 1.70, "fog": Color(0.20, 0.10, 0.02)},
	"SPEC_ERA_AQUILA": {"accent": Color(0.98, 0.28, 0.22), "dusk": 0.52, "hearth_mul": 1.10, "fog": Color(0.16, 0.04, 0.04)},
	"SPEC_ERA_GOLEM": {"accent": Color(0.96, 0.56, 0.18), "dusk": 0.62, "hearth_mul": 0.95, "fog": Color(0.14, 0.07, 0.03)},
	"SPEC_ERA_KRAKEN": {"accent": Color(0.18, 0.88, 0.78), "dusk": 0.80, "hearth_mul": 0.24, "fog": Color(0.02, 0.11, 0.14)},
	"SPEC_ERA_TOMMY": {"accent": Color(1.0, 0.34, 0.28), "dusk": 0.74, "hearth_mul": 0.52, "fog": Color(0.15, 0.04, 0.04)},
	"SPEC_ERA_RUNE": {"accent": Color(0.46, 0.86, 1.0), "dusk": 0.72, "hearth_mul": 0.32, "fog": Color(0.04, 0.10, 0.18)},
	"SPEC_ERA_IVORY": {"accent": Color(0.96, 0.74, 0.36), "dusk": 0.48, "hearth_mul": 1.35, "fog": Color(0.16, 0.10, 0.05)},
}

var _wall_mats: Array[ShaderMaterial] = []
var _env: Environment = null
var _base_ambient_col: Color = Color(0.10, 0.09, 0.12)
var _base_ambient_energy: float = 0.72
var _base_fog_col: Color = Color(0.025, 0.032, 0.055)
var _base_fog_density: float = 0.024
var _base_bg_col: Color = Color(0.020, 0.028, 0.055)

var _lights: Array[Dictionary] = []
var _storm_win_lights: Array[Dictionary] = []
var _window_glass_mats: Array[ShaderMaterial] = []
var _shift_active: bool = false


func register_wall_material(mat: ShaderMaterial) -> void:
	if mat != null and not (mat in _wall_mats):
		_wall_mats.append(mat)


func attach_next_pass_overlay_to_stone_material(base_mat: Material) -> ShaderMaterial:
	if base_mat == null:
		return null
	var ov := ShaderMaterial.new()
	ov.shader = WALL_SHIFT_SHADER
	ov.set_shader_parameter("overlay_only", true)
	ov.set_shader_parameter("shift_mode", 0)
	ov.set_shader_parameter("shift_amount", 0.0)
	ov.set_shader_parameter("dusk_amount", 0.0)
	base_mat.next_pass = ov
	register_wall_material(ov)
	return ov


func register_environment(env: Environment) -> void:
	if _shift_active:
		reset()
	_env = env
	if _env != null:
		_base_ambient_col = _env.ambient_light_color
		_base_ambient_energy = _env.ambient_light_energy
		_base_fog_col = _env.fog_light_color
		_base_fog_density = _env.fog_density
		_base_bg_col = _env.background_color


func register_tavern_light(light: Light3D) -> void:
	if is_instance_valid(light):
		_lights.append({
			"node": light,
			"base_col": light.light_color,
			"base_energy": light.light_energy,
		})


func register_window_flash_light(light: Light3D) -> void:
	if is_instance_valid(light):
		_storm_win_lights.append({
			"node": light,
			"base_col": light.light_color,
			"base_energy": light.light_energy,
		})


func register_window_glass_material(mat: ShaderMaterial) -> void:
	if mat != null and not (mat in _window_glass_mats):
		_window_glass_mats.append(mat)


func apply_shift(card_id: String, amount: float, t: float) -> void:
	var a := clampf(amount, 0.0, 1.0)
	_shift_active = (a > 0.01 and card_id != "")
	var mode_id := int(MODE_IDS.get(card_id, 0)) if _shift_active else 0
	var preset: Dictionary = SHIFT_PRESETS.get(card_id, {})
	var accent: Color = preset.get("accent", Color(0.9, 0.7, 0.3))
	var dusk: float = float(preset.get("dusk", 0.5)) * a
	var hearth_mul: float = lerpf(1.0, float(preset.get("hearth_mul", 0.45)), a)
	var fog_col: Color = preset.get("fog", _base_fog_col)

	for wm in _wall_mats:
		if is_instance_valid(wm):
			wm.set_shader_parameter("shift_mode", mode_id)
			wm.set_shader_parameter("shift_amount", a if _shift_active else 0.0)
			wm.set_shader_parameter("dusk_amount", dusk if _shift_active else 0.0)
			wm.set_shader_parameter("time_sec", t)
			wm.set_shader_parameter("accent_color", accent)

	if _env != null:
		_env.ambient_light_color = _base_ambient_col.lerp(accent * 0.24, a * 0.78)
		_env.ambient_light_energy = lerpf(_base_ambient_energy, maxf(0.18, _base_ambient_energy * (1.0 - dusk * 0.65)), a)
		_env.fog_light_color = _base_fog_col.lerp(fog_col, a * 0.88)
		_env.fog_density = lerpf(_base_fog_density, maxf(_base_fog_density, 0.055), a * 0.85)
		_env.background_color = _base_bg_col.lerp(fog_col * 0.65, a * 0.82)

	for ld in _lights:
		var lt := ld.get("node") as Light3D
		if is_instance_valid(lt):
			var b_col: Color = ld["base_col"]
			var b_en: float = float(ld["base_energy"])
			lt.light_color = b_col.lerp(accent, a * 0.65)
			lt.light_energy = b_en * hearth_mul

	var storm_flash := 0.0
	if card_id == "SPEC_STORM" and a > 0.05:
		storm_flash = pow(maxf(0.0, sin(t * 11.5) * cos(t * 17.3)), 4.0) * a
	for wd in _storm_win_lights:
		var wl := wd.get("node") as Light3D
		if is_instance_valid(wl):
			var w_col: Color = wd["base_col"]
			var w_en: float = float(wd["base_energy"])
			wl.light_color = w_col.lerp(accent, a * 0.85)
			wl.light_energy = w_en + storm_flash * 14.0 + (a * 1.4 if card_id in ["SPEC_VAMPIRE", "SPEC_PHOENIX", "SPEC_MIRROR"] else 0.0)


func apply_takeover_preset(preset_id: String, intensity: float, t: float) -> void:
	var a := clampf(intensity, 0.0, 1.0)
	if a <= 0.01 or not TAKEOVER_PRESETS.has(preset_id):
		if a <= 0.01 and _shift_active:
			reset()
		return
	_shift_active = true
	var preset: Dictionary = TAKEOVER_PRESETS[preset_id]
	var accent: Color = preset.get("accent", Color(0.9, 0.7, 0.3))
	var dusk: float = float(preset.get("dusk", 0.55)) * a
	var hearth_mul: float = lerpf(1.0, float(preset.get("hearth_mul", 0.35)), a)
	var fog_col: Color = preset.get("fog", _base_fog_col)
	var fog_den: float = float(preset.get("fog_density", 0.056))
	var mode_id := 14 if preset_id == "frost" else (2 if preset_id == "storm" else (1 if preset_id == "crimson_siphon" else (5 if preset_id == "solar_burn" else (3 if preset_id == "mirror_aura" else 10))))

	for wm in _wall_mats:
		if is_instance_valid(wm):
			wm.set_shader_parameter("shift_mode", mode_id)
			wm.set_shader_parameter("shift_amount", a)
			wm.set_shader_parameter("dusk_amount", dusk)
			wm.set_shader_parameter("time_sec", t)
			wm.set_shader_parameter("accent_color", accent)

	if _env != null:
		_env.ambient_light_color = _base_ambient_col.lerp(accent * 0.28, a * 0.80)
		_env.ambient_light_energy = lerpf(_base_ambient_energy, maxf(0.18, _base_ambient_energy * (1.0 - dusk * 0.62)), a)
		_env.fog_light_color = _base_fog_col.lerp(fog_col, a * 0.90)
		_env.fog_density = lerpf(_base_fog_density, maxf(_base_fog_density, fog_den), a * 0.88)
		_env.background_color = _base_bg_col.lerp(fog_col * 0.65, a * 0.82)

	for ld in _lights:
		var lt := ld.get("node") as Light3D
		if is_instance_valid(lt):
			var b_col: Color = ld["base_col"]
			var b_en: float = float(ld["base_energy"])
			lt.light_color = b_col.lerp(accent, a * 0.72)
			lt.light_energy = b_en * hearth_mul

	var storm_flash := 0.0
	if preset_id == "storm" and a > 0.05:
		storm_flash = pow(maxf(0.0, sin(t * 11.5) * cos(t * 17.3)), 4.0) * a
	for wd in _storm_win_lights:
		var wl := wd.get("node") as Light3D
		if is_instance_valid(wl):
			var w_col: Color = wd["base_col"]
			var w_en: float = float(wd["base_energy"])
			wl.light_color = w_col.lerp(accent, a * 0.85)
			wl.light_energy = w_en + storm_flash * 14.0


func reset() -> void:
	_shift_active = false
	apply_shift("", 0.0, 0.0)
	if _env != null:
		_env.ambient_light_color = _base_ambient_col
		_env.ambient_light_energy = _base_ambient_energy
		_env.fog_light_color = _base_fog_col
		_env.fog_density = _base_fog_density
		_env.background_color = _base_bg_col
	for ld in _lights:
		var lt := ld.get("node") as Light3D
		if is_instance_valid(lt):
			lt.light_color = ld["base_col"]
			lt.light_energy = float(ld["base_energy"])
	for wd in _storm_win_lights:
		var wl := wd.get("node") as Light3D
		if is_instance_valid(wl):
			wl.light_color = wd["base_col"]
			wl.light_energy = float(wd["base_energy"])
