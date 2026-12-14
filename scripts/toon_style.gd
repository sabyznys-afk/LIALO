extends RefCounted
## Pomocník na vytváranie kreslených (cel-shaded) materiálov s atramentovým obrysom.
## Použitie:  const Toon = preload("res://scripts/toon_style.gd")
##            mesh.material_override = Toon.mat(Color(...), "res://assets/table/wood.png", 0.01)

const TOON := preload("res://shaders/toon.gdshader")
const OUTLINE := preload("res://shaders/outline.gdshader")

static var _tex_cache: Dictionary = {}
static var _outline_cache: Dictionary = {}
static var _mat_cache: Dictionary = {}
static var _pbr_cache: Dictionary = {}

static func _get_outline_pass(outline: float) -> ShaderMaterial:
	var q: int = roundi(outline * 10000.0)
	if _outline_cache.has(q):
		return _outline_cache[q] as ShaderMaterial
	var o := ShaderMaterial.new()
	o.shader = OUTLINE
	o.set_shader_parameter("thickness", outline)
	_outline_cache[q] = o
	return o

static func _color_key(c: Color) -> String:
	return "%d,%d,%d,%d" % [roundi(c.r * 1000.0), roundi(c.g * 1000.0), roundi(c.b * 1000.0), roundi(c.a * 1000.0)]

static func mat(color: Color, tex_path: String = "", outline: float = 0.01, uv_scale: Vector2 = Vector2.ONE, emission: Color = Color.BLACK, unique: bool = false) -> ShaderMaterial:
	var cache_key := ""
	if not unique:
		cache_key = "%s|%s|%d|%d,%d|%s" % [_color_key(color), tex_path, roundi(outline * 10000.0), roundi(uv_scale.x * 100.0), roundi(uv_scale.y * 100.0), _color_key(emission)]
		if _mat_cache.has(cache_key):
			return _mat_cache[cache_key] as ShaderMaterial
	var m := ShaderMaterial.new()
	m.shader = TOON
	m.set_shader_parameter("albedo", color)
	m.set_shader_parameter("uv_scale", uv_scale)
	m.set_shader_parameter("emission_color", emission)
	if tex_path != "":
		var loaded_tex := tex(tex_path)
		if loaded_tex != null:
			m.set_shader_parameter("albedo_tex", loaded_tex)
			m.set_shader_parameter("use_texture", true)
			m.set_shader_parameter("albedo", Color(1, 1, 1, 1).lerp(color, 0.25))
	if outline > 0.0:
		if unique:
			var o := ShaderMaterial.new()
			o.shader = OUTLINE
			o.set_shader_parameter("thickness", outline)
			m.next_pass = o
		else:
			m.next_pass = _get_outline_pass(outline)
	if not unique:
		_mat_cache[cache_key] = m
	return m

static func pbr(color: Color, tex_path: String = "", roughness: float = 0.52, metallic: float = 0.0, uv_scale: Vector2 = Vector2.ONE, emission: Color = Color.BLACK, em_energy: float = 1.0, unique: bool = false) -> StandardMaterial3D:
	var cache_key := ""
	if not unique:
		cache_key = "%s|%s|%d|%d|%d,%d|%s|%d" % [_color_key(color), tex_path, roundi(roughness * 1000.0), roundi(metallic * 1000.0), roundi(uv_scale.x * 100.0), roundi(uv_scale.y * 100.0), _color_key(emission), roundi(em_energy * 100.0)]
		if _pbr_cache.has(cache_key):
			return _pbr_cache[cache_key] as StandardMaterial3D
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = clampf(roughness, 0.04, 1.0)
	m.metallic = clampf(metallic, 0.0, 1.0)
	m.uv1_scale = Vector3(uv_scale.x, uv_scale.y, 1.0)
	if tex_path != "":
		var t := tex(tex_path)
		if t:
			m.albedo_texture = t
			m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			m.albedo_color = Color(1, 1, 1, 1).lerp(color, 0.42)
	if emission != Color.BLACK:
		m.emission_enabled = true
		m.emission = emission
		m.emission_energy_multiplier = em_energy
	if not unique:
		_pbr_cache[cache_key] = m
	return m

static func tex(path: String) -> Texture2D:
	if path == "":
		return null
	if _tex_cache.has(path):
		return _tex_cache[path] as Texture2D
	var result: Texture2D = null
	if ResourceLoader.exists(path):
		result = load(path) as Texture2D
	elif FileAccess.file_exists(path):
		var img := Image.load_from_file(ProjectSettings.globalize_path(path))
		if img and not img.is_empty():
			if not img.has_mipmaps():
				img.generate_mipmaps()
			result = ImageTexture.create_from_image(img)
	# Never cache a failed load as null: a texture can miss once (transient IO or
	# not-yet-imported asset) yet exist on a later request. Caching only successes
	# lets a recovered file load on retry instead of being permanently poisoned.
	if result != null:
		_tex_cache[path] = result
	return result

static func evict_texture(path: String) -> int:
	if _tex_cache.has(path):
		_tex_cache.erase(path)
		return 1
	return 0

static func evict_textures_by_prefix(prefix: String) -> int:
	if prefix == "":
		return 0
	var to_drop: Array[String] = []
	for k in _tex_cache.keys():
		if String(k).begins_with(prefix):
			to_drop.append(String(k))
	for k in to_drop:
		_tex_cache.erase(k)
	return to_drop.size()

static func clear_era_textures(keep_era: String = "") -> int:
	var keep_low := keep_era.to_lower()
	var removed := 0
	var keys := _tex_cache.keys()
	for k_v in keys:
		var k := str(k_v)
		var kl := k.to_lower()
		var is_heavy := ("assets/story/comics/" in kl) or ("assets/maps/" in kl) or ("assets/characters/25d" in kl)
		if is_heavy and (keep_low == "" or not (keep_low in kl)):
			_tex_cache.erase(k_v)
			removed += 1
	return removed

static func trim_texture_cache(max_entries: int = 96) -> int:
	if _tex_cache.size() <= max_entries:
		return 0
	var removed := 0
	var keys := _tex_cache.keys()
	for k_v in keys:
		if _tex_cache.size() <= max_entries:
			break
		var kl := str(k_v).to_lower()
		if ("assets/story/comics/" in kl) or ("assets/maps/" in kl) or ("assets/characters/25d" in kl):
			_tex_cache.erase(k_v)
			removed += 1
	return removed

static func get_cached_texture_keys() -> Array:
	return _tex_cache.keys()

static func get_tex_cache_count() -> int:
	return _tex_cache.size()

static func clear_caches() -> void:
	_mat_cache.clear()
	_pbr_cache.clear()
	_outline_cache.clear()
	_tex_cache.clear()

static func get_cache_stats() -> Dictionary:
	return {
		"mat": _mat_cache.size(),
		"pbr": _pbr_cache.size(),
		"outline": _outline_cache.size(),
		"tex": _tex_cache.size(),
	}
