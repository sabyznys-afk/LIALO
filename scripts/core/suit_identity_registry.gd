class_name SuitIdentityRegistry
extends RefCounted

## Single source of truth for LIALO's 4 official uploaded card suit emblems.
## Maps each internal suit ID strictly to the user's authoritative 512x512 RGBA artwork:
##   - ZALUD (Acorns) -> assets/ui/suits/official/zalud.png
##   - ZELEN (Leaves) -> assets/ui/suits/official/zelen.png
##   - CERVEN (Hearts) -> assets/ui/suits/official/cerven.png
##   - GULA (Bells) -> assets/ui/suits/official/gula.png

const SUIT_ORDER: Array[String] = ["CERVEN", "ZELEN", "ZALUD", "GULA"]

const SUIT_DEFS: Dictionary = {
	"CERVEN": {
		"id": "CERVEN",
		"name_en": "Hearts",
		"name_cs": "Srdce",
		"official_path": "res://assets/ui/suits/official/cerven.png",
		"ui_path": "res://assets/ui/suits/suit_cerven.png",
		"color": Color(0.84, 0.16, 0.24),
		"secondary_color": Color(0.56, 0.08, 0.14),
		"fallback_sym": "♥",
	},
	"ZELEN": {
		"id": "ZELEN",
		"name_en": "Leaves",
		"name_cs": "Listí",
		"official_path": "res://assets/ui/suits/official/zelen.png",
		"ui_path": "res://assets/ui/suits/suit_zelen.png",
		"color": Color(0.18, 0.56, 0.34),
		"secondary_color": Color(0.46, 0.34, 0.16),
		"fallback_sym": "♣",
	},
	"ZALUD": {
		"id": "ZALUD",
		"name_en": "Acorns",
		"name_cs": "Žaludy",
		"official_path": "res://assets/ui/suits/official/zalud.png",
		"ui_path": "res://assets/ui/suits/suit_zalud.png",
		"color": Color(0.78, 0.44, 0.16),
		"secondary_color": Color(0.48, 0.52, 0.22),
		"fallback_sym": "♠",
	},
	"GULA": {
		"id": "GULA",
		"name_en": "Bells",
		"name_cs": "Koule",
		"official_path": "res://assets/ui/suits/official/gula.png",
		"ui_path": "res://assets/ui/suits/suit_gula.png",
		"color": Color(0.92, 0.68, 0.20),
		"secondary_color": Color(0.20, 0.48, 0.28),
		"fallback_sym": "♦",
	},
}

static var _tex_cache: Dictionary = {}


static func clear_cache() -> void:
	_tex_cache.clear()


static func normalize_suit_id(suit_id: String) -> String:
	var s := suit_id.strip_edges().to_upper()
	if SUIT_DEFS.has(s):
		return s
	match s:
		"HEART", "HEARTS", "RED": return "CERVEN"
		"LEAF", "LEAVES", "GREEN": return "ZELEN"
		"ACORN", "ACORNS": return "ZALUD"
		"BELL", "BELLS", "YELLOW": return "GULA"
	return s


static func get_def(suit_id: String) -> Dictionary:
	var key := normalize_suit_id(suit_id)
	return SUIT_DEFS.get(key, {}) as Dictionary


static func get_display_name(suit_id: String, lang: String = "en") -> String:
	var d := get_def(suit_id)
	if d.is_empty():
		return suit_id
	return LialoI18n.tr_field(d, "name_en", "name_cs", lang)


static func get_color(suit_id: String) -> Color:
	var d := get_def(suit_id)
	return d.get("color", Color(0.92, 0.80, 0.48)) as Color


static func get_secondary_color(suit_id: String) -> Color:
	var d := get_def(suit_id)
	return d.get("secondary_color", Color(0.24, 0.18, 0.12)) as Color


static func get_emblem_path(suit_id: String, high_res: bool = false) -> String:
	var d := get_def(suit_id)
	if d.is_empty():
		return ""
	var primary := str(d.get("official_path" if high_res else "ui_path", ""))
	if primary != "" and (ResourceLoader.exists(primary) or FileAccess.file_exists(primary)):
		return primary
	return str(d.get("official_path", d.get("ui_path", "")))


static func get_emblem_tex(suit_id: String, high_res: bool = false) -> Texture2D:
	var key := "%s_%s" % [normalize_suit_id(suit_id), "hi" if high_res else "ui"]
	if _tex_cache.has(key):
		return _tex_cache[key] as Texture2D
	var p := get_emblem_path(suit_id, high_res)
	if p == "":
		return null
	var tex: Texture2D = null
	if ResourceLoader.exists(p):
		tex = load(p) as Texture2D
	if tex == null and FileAccess.file_exists(p):
		var img := Image.load_from_file(ProjectSettings.globalize_path(p))
		if img != null and not img.is_empty():
			tex = ImageTexture.create_from_image(img)
	_tex_cache[key] = tex
	return tex


static func make_suit_icon_rect(suit_id: String, size_px: float = 24.0, high_res: bool = false) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = get_emblem_tex(suit_id, high_res)
	tr.custom_minimum_size = Vector2(size_px, size_px)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr
