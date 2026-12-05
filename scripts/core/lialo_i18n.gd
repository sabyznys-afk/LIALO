class_name LialoI18n
extends RefCounted
## Central 10-Language Localization Engine for LIALO.
## Loads data-driven JSON packs from res://assets/i18n/<lang>/{ui,catalog,story}.json,
## supports keyed lookups, parameterized interpolation, CLDR plurals, and transparent
## bridging of legacy EN/CS inline strings across all 10 supported global languages.

const I18N_DIR := "res://assets/i18n"
const DOMAINS: Array[String] = ["ui", "catalog", "story"]

const SUPPORTED_LANGUAGES: Array[Dictionary] = [
	{"code": "cs",    "label": "Čeština"},
	{"code": "en",    "label": "English"},
	{"code": "zh_CN", "label": "简体中文"},
	{"code": "es",    "label": "Español"},
	{"code": "de",    "label": "Deutsch"},
	{"code": "fr",    "label": "Français"},
	{"code": "pt_BR", "label": "Português (Brasil)"},
	{"code": "ru",    "label": "Русский"},
	{"code": "ja",    "label": "日本語"},
	{"code": "ko",    "label": "한국어"},
]

static var _current_lang: String = "cs"
static var _packs: Dictionary = {}       # lang_code -> Dictionary[key, value]
static var _en_to_key: Dictionary = {}   # exact en_text -> key


static func normalize_language(code: String) -> String:
	var clean := code.strip_edges().to_lower().replace("-", "_")
	match clean:
		"cs", "cz", "cs_cz":
			return "cs"
		"en", "en_us", "en_gb":
			return "en"
		"zh_cn", "zh", "zh_hans", "zh_sg":
			return "zh_CN"
		"es", "es_es", "es_419", "es_mx":
			return "es"
		"de", "de_de", "de_at", "de_ch":
			return "de"
		"fr", "fr_fr", "fr_ca":
			return "fr"
		"pt_br", "pt", "pt_pt":
			return "pt_BR"
		"ru", "ru_ru":
			return "ru"
		"ja", "jp", "ja_jp":
			return "ja"
		"ko", "kr", "ko_kr":
			return "ko"
		_:
			return "en"


static func get_supported_languages() -> Array[Dictionary]:
	return SUPPORTED_LANGUAGES.duplicate(true)


static func get_language_codes() -> Array[String]:
	var out: Array[String] = []
	for item in SUPPORTED_LANGUAGES:
		out.append(str(item.get("code", "en")))
	return out


static func get_language_label(code: String) -> String:
	var norm := normalize_language(code)
	for item in SUPPORTED_LANGUAGES:
		if str(item.get("code", "")) == norm:
			return str(item.get("label", norm))
	return norm


static func get_next_language(code: String) -> String:
	var codes := get_language_codes()
	if codes.is_empty():
		return "en"
	var norm := normalize_language(code)
	var idx := codes.find(norm)
	if idx < 0:
		return codes[0]
	return codes[(idx + 1) % codes.size()]


static func get_language() -> String:
	return _current_lang


static func reload_packs() -> void:
	_packs.clear()
	_en_to_key.clear()


static func set_language(code: String) -> String:
	var norm := normalize_language(code)
	var changed := (norm != _current_lang)
	_current_lang = norm
	_ensure_pack_loaded("en")
	_ensure_pack_loaded(norm)
	LialoTheme.refresh_font_fallbacks(norm)
	if changed:
		var ml := Engine.get_main_loop() as SceneTree
		if ml != null and is_instance_valid(ml.root):
			var ge := ml.root.get_node_or_null("GameEvents")
			if ge != null and ge.has_signal("language_changed"):
				ge.language_changed.emit(norm)
	return _current_lang


static func get_pack_key_count(lang: String = "") -> int:
	var norm := normalize_language(lang) if lang != "" else _current_lang
	var pack := _ensure_pack_loaded(norm)
	return pack.size()


static func has_key(key: String, lang: String = "") -> bool:
	var norm := normalize_language(lang) if lang != "" else _current_lang
	var pack := _ensure_pack_loaded(norm)
	return pack.has(key) and str(pack[key]) != ""


static func _flatten_dict(src: Dictionary, prefix: String, out: Dictionary) -> void:
	for k in src.keys():
		var full_k := str(k) if prefix == "" else ("%s.%s" % [prefix, str(k)])
		var v: Variant = src[k]
		if v is Dictionary:
			_flatten_dict(v as Dictionary, full_k, out)
		elif v != null:
			out[full_k] = str(v)


static func _load_json_dict(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var txt := FileAccess.get_file_as_string(path)
	if txt.strip_edges() == "":
		return {}
	var parsed: Variant = JSON.parse_string(txt)
	if parsed is Dictionary:
		return parsed as Dictionary
	return {}


static func _ensure_pack_loaded(lang: String) -> Dictionary:
	var norm := normalize_language(lang)
	if _packs.has(norm):
		return _packs[norm] as Dictionary
	var flat: Dictionary = {}
	for dom in DOMAINS:
		var p := "%s/%s/%s.json" % [I18N_DIR, norm, dom]
		var data := _load_json_dict(p)
		if not data.is_empty():
			_flatten_dict(data, "", flat)
	_packs[norm] = flat
	if norm == "en":
		_rebuild_en_reverse_index(flat)
	return flat


static func _rebuild_en_reverse_index(en_flat: Dictionary) -> void:
	_en_to_key.clear()
	var keys := en_flat.keys()
	keys.sort()
	# Priority order so UI keys win over catalog/story if two domains share identical EN text.
	for prefix in ["ui.", "catalog.", "story.", ""]:
		for k_v in keys:
			var k := str(k_v)
			if prefix != "" and not k.begins_with(prefix):
				continue
			var txt := str(en_flat[k])
			if txt != "" and not _en_to_key.has(txt):
				_en_to_key[txt] = k


static func format_params(txt: String, params: Dictionary = {}) -> String:
	if params.is_empty() or not txt.contains("{"):
		return txt
	var res := txt
	for pk in params.keys():
		res = res.replace("{" + str(pk) + "}", str(params[pk]))
	return res


static func tr_key(key: String, params: Dictionary = {}, fallback: String = "") -> String:
	return tr_key_lang(_current_lang, key, params, fallback)


static func tr_key_lang(lang_code: String, key: String, params: Dictionary = {}, fallback: String = "") -> String:
	var lang := normalize_language(lang_code) if lang_code != "" else _current_lang
	var en_pack := _ensure_pack_loaded("en")
	var cur_pack := _ensure_pack_loaded(lang)
	var raw := ""
	if cur_pack.has(key) and str(cur_pack[key]) != "":
		raw = str(cur_pack[key])
	elif en_pack.has(key) and str(en_pack[key]) != "":
		raw = str(en_pack[key])
	elif fallback != "":
		raw = fallback
	else:
		raw = key
	return format_params(raw, params)


static func _plural_category(lang: String, count: int) -> String:
	var n := absi(count)
	match lang:
		"zh_CN", "ja", "ko":
			return "other"
		"cs":
			if n == 1:
				return "one"
			elif n >= 2 and n <= 4:
				return "few"
			return "other"
		"ru":
			var m10 := n % 10
			var m100 := n % 100
			if m10 == 1 and m100 != 11:
				return "one"
			elif m10 >= 2 and m10 <= 4 and (m100 < 12 or m100 > 14):
				return "few"
			return "many"
		"fr", "pt_BR":
			return "one" if (n == 0 or n == 1) else "other"
		_:
			return "one" if n == 1 else "other"


static func tr_plural(key_base: String, count: int, params: Dictionary = {}, lang_override: String = "") -> String:
	var lang := normalize_language(lang_override) if lang_override != "" else _current_lang
	var en_pack := _ensure_pack_loaded("en")
	var pack := _ensure_pack_loaded(lang)
	var merged := params.duplicate()
	if not merged.has("count"):
		merged["count"] = count
	var cat := _plural_category(lang, count)
	var candidate_keys: Array[String] = [
		"%s.%s" % [key_base, cat],
		"%s.other" % key_base,
	]
	for ck in candidate_keys:
		if pack.has(ck) and str(pack[ck]) != "":
			return format_params(str(pack[ck]), merged)
	var en_cat := _plural_category("en", count)
	for ek in ["%s.%s" % [key_base, en_cat], "%s.other" % key_base]:
		if en_pack.has(ek) and str(en_pack[ek]) != "":
			return format_params(str(en_pack[ek]), merged)
	return format_params(key_base, merged)


static func tr_text(en_text: String, cs_text: String = "", lang_override: String = "") -> String:
	var lang := normalize_language(lang_override) if lang_override != "" else _current_lang
	if en_text == "":
		return cs_text if (lang == "cs" and cs_text != "") else ""
	if lang == "en":
		return en_text
	_ensure_pack_loaded("en")
	if lang == "cs":
		if cs_text != "":
			return cs_text
		var cs_pack := _ensure_pack_loaded("cs")
		var mapped_k := str(_en_to_key.get(en_text, ""))
		if mapped_k != "" and cs_pack.has(mapped_k) and str(cs_pack[mapped_k]) != "":
			return str(cs_pack[mapped_k])
		return en_text
	var lang_pack := _ensure_pack_loaded(lang)
	var key := str(_en_to_key.get(en_text, ""))
	if key != "" and lang_pack.has(key) and str(lang_pack[key]) != "":
		return str(lang_pack[key])
	return en_text


static func tr_field(dict: Dictionary, field_en: String, field_cs: String = "", lang_override: String = "") -> String:
	var en_val := str(dict.get(field_en, ""))
	var cs_val := str(dict.get(field_cs, "")) if field_cs != "" else ""
	return tr_text(en_val, cs_val, lang_override)
