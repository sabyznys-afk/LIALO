class_name LialoTheme
extends RefCounted
## Unified Antique Chronicle & Ink-Woodcut Design Tokens for LIALO UI.
## Single source of truth for walnut/parchment/brass StyleBoxes, Heraldic Class accents,
## typography loaders, and localized playing-card ID formatters.

const FONT_DISPLAY_PATH := "res://assets/fonts/LialoDisplay.ttf"
const FONT_CAMPAIGN_TITLE_PATH := "res://assets/fonts/LialoCampaignTitle.ttf"
const FONT_BODY_PATH := "res://assets/fonts/LialoBody.ttf"
const FONT_FALLBACK_SERIF_PATH := "res://assets/fonts/fallbacks/NotoSerif-Regular.ttf"
const FONT_FALLBACK_SC_PATH := "res://assets/fonts/fallbacks/NotoSerifSC-Regular.otf"
const FONT_FALLBACK_JP_PATH := "res://assets/fonts/fallbacks/NotoSerifJP-Regular.otf"
const FONT_FALLBACK_KR_PATH := "res://assets/fonts/fallbacks/NotoSerifKR-Regular.otf"
const FONT_FALLBACK_SYM2_PATH := "res://assets/fonts/fallbacks/NotoSansSymbols2-Regular.ttf"
const FONT_FALLBACK_SYM_PATH := "res://assets/fonts/fallbacks/NotoSansSymbols-Regular.ttf"

# Core Walnut & Aged Parchment Surfaces
const BG_BACKDROP := Color(0.025, 0.020, 0.016, 0.86)
const BG_WALNUT := Color(0.085, 0.066, 0.048, 0.96)
const BG_WALNUT_DEEP := Color(0.055, 0.042, 0.032, 0.96)
const BG_CARD_SLOT := Color(0.115, 0.088, 0.064, 0.95)
const BG_PARCHMENT := Color(0.84, 0.76, 0.61, 1.0)

# Engraved Brass & Woodcut Ink Borders
const BORDER_GOLD := Color(0.80, 0.62, 0.28, 0.92)
const BORDER_GOLD_BRIGHT := Color(0.92, 0.76, 0.36, 0.96)
const BORDER_BRONZE := Color(0.48, 0.36, 0.21, 0.86)
const BORDER_INK := Color(0.12, 0.09, 0.06, 0.92)

# Typography Colors
const TEXT_GOLD := Color(0.96, 0.82, 0.42, 1.0)
const TEXT_IVORY := Color(0.95, 0.90, 0.80, 1.0)
const TEXT_MUTED := Color(0.74, 0.67, 0.56, 1.0)
const TEXT_INK := Color(0.14, 0.10, 0.07, 1.0)

# Refined Heraldic Class Accents (zero neon cyberpunk glow)
const CLASS_MAGE := Color(0.46, 0.44, 0.76, 1.0)
const CLASS_KNIGHT := Color(0.68, 0.73, 0.78, 1.0)
const CLASS_THIEF := Color(0.28, 0.58, 0.46, 1.0)
const CLASS_MERCHANT := Color(0.84, 0.65, 0.26, 1.0)
const ACCENT_CRIMSON := Color(0.72, 0.24, 0.20, 1.0)

static var _cached_fonts: Dictionary = {}
static var _active_lang: String = "cs"


static func clear_cache() -> void:
	_cached_fonts.clear()


static func _load_raw_font(path: String) -> Font:
	if _cached_fonts.has(path):
		return _cached_fonts[path] as Font
	var f: Font = null
	if ResourceLoader.exists(path):
		f = load(path) as Font
	if f != null:
		_cached_fonts[path] = f
	return f


static func _build_fallback_array(include_body: bool, lang_code: String) -> Array[Font]:
	var out: Array[Font] = []
	if include_body:
		var bf := _load_raw_font(FONT_BODY_PATH)
		if bf != null:
			out.append(bf)
	var latin_cyr := _load_raw_font(FONT_FALLBACK_SERIF_PATH)
	if latin_cyr != null:
		out.append(latin_cyr)
	var cjk_paths: Array[String] = [FONT_FALLBACK_SC_PATH, FONT_FALLBACK_JP_PATH, FONT_FALLBACK_KR_PATH]
	if lang_code == "ja":
		cjk_paths = [FONT_FALLBACK_JP_PATH, FONT_FALLBACK_SC_PATH, FONT_FALLBACK_KR_PATH]
	elif lang_code == "ko":
		cjk_paths = [FONT_FALLBACK_KR_PATH, FONT_FALLBACK_SC_PATH, FONT_FALLBACK_JP_PATH]
	for p in cjk_paths + [FONT_FALLBACK_SYM2_PATH, FONT_FALLBACK_SYM_PATH]:
		var cf := _load_raw_font(p)
		if cf != null and not (cf in out):
			out.append(cf)
	return out


static func _apply_fallbacks_to_font(path: String, f: Font) -> void:
	if f is FontFile:
		var is_disp := (path == FONT_DISPLAY_PATH or path == FONT_CAMPAIGN_TITLE_PATH)
		(f as FontFile).fallbacks = _build_fallback_array(is_disp, _active_lang)


static func refresh_font_fallbacks(lang_code: String) -> void:
	_active_lang = lang_code if lang_code != "" else "cs"
	for p in [FONT_BODY_PATH, FONT_DISPLAY_PATH, FONT_CAMPAIGN_TITLE_PATH]:
		var f := _load_raw_font(p)
		if f != null:
			_apply_fallbacks_to_font(p, f)


static func _get_font(path: String) -> Font:
	var already := _cached_fonts.has(path)
	var f := _load_raw_font(path)
	if f == null:
		f = ThemeDB.fallback_font
		_cached_fonts[path] = f
		return f
	if not already and (path == FONT_DISPLAY_PATH or path == FONT_BODY_PATH or path == FONT_CAMPAIGN_TITLE_PATH):
		_apply_fallbacks_to_font(path, f)
	return f


static func display_font() -> Font:
	return _get_font(FONT_DISPLAY_PATH)


static func campaign_title_font() -> Font:
	return _get_font(FONT_CAMPAIGN_TITLE_PATH)


static func body_font() -> Font:
	return _get_font(FONT_BODY_PATH)


static func mute_accent(col: Color, weight: float = 0.36) -> Color:
	## Softens overly saturated colors toward antique brass-bronze so UI cards never look neon.
	return col.lerp(BORDER_GOLD, clampf(weight, 0.0, 1.0))


static func make_panel_style(
	bg: Color = BG_WALNUT,
	border: Color = BORDER_GOLD,
	border_w: int = 2,
	radius: int = 10,
	pad_h: int = 14,
	pad_v: int = 12
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	sb.shadow_color = Color(0.02, 0.015, 0.01, 0.45)
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(0, 3)
	return sb


static func make_button_style(state: String = "normal", accent: Color = BORDER_GOLD, radius: int = 8) -> StyleBoxFlat:
	var bg := Color(0.16, 0.12, 0.08, 0.96)
	var brd := accent
	var bw := 2
	match state:
		"hover":
			bg = Color(0.24, 0.175, 0.11, 0.98)
			brd = accent.lightened(0.18)
		"pressed":
			bg = Color(0.11, 0.08, 0.05, 0.98)
			brd = accent.darkened(0.12)
		"disabled":
			bg = Color(0.08, 0.065, 0.055, 0.72)
			brd = BORDER_BRONZE * Color(1, 1, 1, 0.45)
			bw = 1
	var sb := make_panel_style(bg, brd, bw, radius, 12, 7)
	sb.shadow_size = 3
	sb.shadow_offset = Vector2(0, 2)
	return sb


static func make_pill_style(
	bg: Color = BG_WALNUT_DEEP,
	border: Color = BORDER_BRONZE,
	radius: int = 8,
	pad_h: int = 10,
	pad_v: int = 5
) -> StyleBoxFlat:
	var sb := make_panel_style(bg, border, 1, radius, pad_h, pad_v)
	sb.shadow_size = 2
	sb.shadow_offset = Vector2(0, 1)
	return sb


static func make_card_slot_style(selected: bool = false, accent: Color = BORDER_GOLD, radius: int = 10) -> StyleBoxFlat:
	var bg := Color(0.16, 0.12, 0.08, 0.96) if selected else BG_CARD_SLOT
	var brd := accent if selected else BORDER_BRONZE
	var bw := 3 if selected else 2
	return make_panel_style(bg, brd, bw, radius, 10, 8)


static func apply_panel(
	panel: PanelContainer,
	bg: Color = BG_WALNUT,
	border: Color = BORDER_GOLD,
	border_w: int = 2,
	radius: int = 10,
	pad_h: int = 14,
	pad_v: int = 12
) -> void:
	if not is_instance_valid(panel):
		return
	panel.add_theme_stylebox_override("panel", make_panel_style(bg, border, border_w, radius, pad_h, pad_v))


static func apply_label(
	lbl: Label,
	font_size: int = 14,
	col: Color = TEXT_IVORY,
	is_display: bool = false,
	outline: int = 3
) -> void:
	if not is_instance_valid(lbl):
		return
	lbl.add_theme_font_override("font", display_font() if is_display else body_font())
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", col)
	if outline > 0:
		lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.015, 0.92))
		lbl.add_theme_constant_override("outline_size", outline)


static func apply_slider(slider: HSlider, accent: Color = BORDER_GOLD) -> void:
	if not is_instance_valid(slider):
		return
	var rail := StyleBoxFlat.new()
	rail.bg_color = BG_WALNUT_DEEP
	rail.border_color = BORDER_BRONZE
	rail.set_border_width_all(1)
	rail.set_corner_radius_all(4)
	rail.content_margin_top = 4
	rail.content_margin_bottom = 4
	var fill := StyleBoxFlat.new()
	fill.bg_color = accent
	fill.set_corner_radius_all(4)
	var grab := StyleBoxFlat.new()
	grab.bg_color = TEXT_GOLD
	grab.border_color = BORDER_INK
	grab.set_border_width_all(1)
	grab.set_corner_radius_all(6)
	grab.content_margin_left = 6
	grab.content_margin_right = 6
	grab.content_margin_top = 8
	grab.content_margin_bottom = 8
	slider.add_theme_stylebox_override("slider", rail)
	slider.add_theme_stylebox_override("grabber_area", fill)
	slider.add_theme_stylebox_override("grabber_area_highlight", fill)
	slider.add_theme_stylebox_override("grabber", grab)


static func apply_button(btn: Button, accent: Color = BORDER_GOLD, is_display: bool = true, font_size: int = 14, radius: int = 8) -> void:
	if not is_instance_valid(btn):
		return
	btn.add_theme_font_override("font", display_font() if is_display else body_font())
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_color_override("font_color", TEXT_IVORY)
	btn.add_theme_color_override("font_hover_color", Color(1.0, 0.95, 0.78))
	btn.add_theme_color_override("font_pressed_color", TEXT_GOLD)
	btn.add_theme_color_override("font_disabled_color", TEXT_MUTED * Color(1, 1, 1, 0.6))
	btn.add_theme_stylebox_override("normal", make_button_style("normal", accent, radius))
	btn.add_theme_stylebox_override("hover", make_button_style("hover", accent, radius))
	btn.add_theme_stylebox_override("pressed", make_button_style("pressed", accent, radius))
	btn.add_theme_stylebox_override("disabled", make_button_style("disabled", accent, radius))


static func format_card_id(card_id: String, lang: String = "cs") -> String:
	## Formats internal card keys (e.g. CERVEN_K, ZALUD_D, GULA_10) into localized human names.
	var parts := card_id.strip_edges().to_upper().split("_")
	if parts.size() != 2:
		return card_id
	var s := parts[0]
	var r := parts[1]
	var is_cs := (lang == "cs")

	if is_cs:
		var suit_adj := ""
		var is_fem := (r in ["7", "8", "9", "10"])
		var is_neut := (r == "E")
		match s:
			"CERVEN":
				suit_adj = "Srdcové" if is_neut else ("Srdcová" if is_fem else "Srdcový")
			"ZELEN", "LISTY":
				suit_adj = "Zelené" if is_neut else ("Zelená" if is_fem else "Zelený")
			"ZALUD":
				suit_adj = "Žaludové" if is_neut else ("Žaludová" if is_fem else "Žaludový")
			"GULA", "KULE":
				suit_adj = "Kulové" if is_neut else ("Kulová" if is_fem else "Kulový")
			_:
				return card_id
		var rank_cs := ""
		match r:
			"7": rank_cs = "Sedma"
			"8": rank_cs = "Osma"
			"9": rank_cs = "Devítka"
			"10": rank_cs = "Desítka"
			"D": rank_cs = "Spodek"
			"H": rank_cs = "Svršek"
			"K": rank_cs = "Král"
			"E": rank_cs = "Eso"
			_: return card_id
		return "%s %s" % [suit_adj, rank_cs]
	elif lang != "en":
		var norm := LialoI18n.normalize_language(lang)
		if norm != "en" and norm != "cs":
			var suit_k := "hearts"
			match s:
				"CERVEN": suit_k = "hearts"
				"ZELEN", "LISTY": suit_k = "leaves"
				"ZALUD": suit_k = "acorns"
				"GULA", "KULE": suit_k = "bells"
				_: return card_id
			var valid_ranks := ["7", "8", "9", "10", "D", "H", "K", "E"]
			if not (r in valid_ranks):
				return card_id
			var s_en := "Hearts" if suit_k == "hearts" else ("Leaves" if suit_k == "leaves" else ("Acorns" if suit_k == "acorns" else "Bells"))
			var r_en_map := {"7": "7", "8": "8", "9": "9", "10": "10", "D": "Jack", "H": "Queen", "K": "King", "E": "Ace"}
			var s_tr := LialoI18n.tr_key_lang(norm, "ui.cards.suit." + suit_k, {}, s_en)
			var r_tr := LialoI18n.tr_key_lang(norm, "ui.cards.rank." + r, {}, str(r_en_map[r]))
			return LialoI18n.tr_key_lang(norm, "ui.cards.format", {"rank": r_tr, "suit": s_tr}, "%s of %s" % [r_tr, s_tr])
	var suit_en := ""
	match s:
		"CERVEN": suit_en = "Hearts"
		"ZELEN", "LISTY": suit_en = "Leaves"
		"ZALUD": suit_en = "Acorns"
		"GULA", "KULE": suit_en = "Bells"
		_: return card_id
	var rank_en := ""
	match r:
		"7": rank_en = "7"
		"8": rank_en = "8"
		"9": rank_en = "9"
		"10": rank_en = "10"
		"D": rank_en = "Jack"
		"H": rank_en = "Queen"
		"K": rank_en = "King"
		"E": rank_en = "Ace"
		_: return card_id
	return "%s of %s" % [rank_en, suit_en]
