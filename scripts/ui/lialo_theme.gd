class_name LialoTheme
extends RefCounted
## Unified Obsidian Slate & Suit-Heraldry Design Tokens for LIALO UI.
## Single source of truth for slate/pewter/ivory StyleBoxes, Official Suit-Heraldry accents,
## typography loaders, and localized playing-card ID formatters.
## (Legacy walnut/gold constant names remain aliased to Obsidian Slate tokens for compatibility.)

const FONT_DISPLAY_PATH := "res://assets/fonts/LialoDisplay.ttf"
const FONT_CAMPAIGN_TITLE_PATH := "res://assets/fonts/LialoCampaignTitle.ttf"
const FONT_BODY_PATH := "res://assets/fonts/LialoBody.ttf"
const FONT_FALLBACK_SERIF_PATH := "res://assets/fonts/fallbacks/NotoSerif-Regular.ttf"
const FONT_FALLBACK_SC_PATH := "res://assets/fonts/fallbacks/NotoSerifSC-Regular.otf"
const FONT_FALLBACK_JP_PATH := "res://assets/fonts/fallbacks/NotoSerifJP-Regular.otf"
const FONT_FALLBACK_KR_PATH := "res://assets/fonts/fallbacks/NotoSerifKR-Regular.otf"
const FONT_FALLBACK_SYM2_PATH := "res://assets/fonts/fallbacks/NotoSansSymbols2-Regular.ttf"
const FONT_FALLBACK_SYM_PATH := "res://assets/fonts/fallbacks/NotoSansSymbols-Regular.ttf"

# ---------------------------------------------------------------------------
# Obsidian Slate & Suit-Heraldry Palette (Canonical P5-07 Tokens)
# ---------------------------------------------------------------------------
const BG_VOID := Color(0.039, 0.047, 0.059, 0.88)        # #0A0C0F — scrim / modal backdrop
const BG_SLATE := Color(0.078, 0.094, 0.118, 0.96)       # #14181E — primary panel & card surface
const BG_SLATE_DEEP := Color(0.051, 0.063, 0.078, 0.96)  # #0D1014 — inset slots, tracks, recessed pills
const BG_SLATE_ELEV := Color(0.118, 0.141, 0.176, 0.98)  # #1E242D — standard button / elevated tooltip
const BG_SLATE_HOVER := Color(0.157, 0.188, 0.235, 0.98) # #28303C — hover surface

const BORDER_PEWTER := Color(0.231, 0.263, 0.314, 0.90)  # #3B4350 — default subtle hairline
const BORDER_SILVER := Color(0.557, 0.600, 0.659, 0.94)  # #8E99A8 — hover / focus / active chrome

const TEXT_IVORY := Color(0.949, 0.937, 0.914, 1.00)       # #F2EFE9 — primary readable text
const TEXT_SLATE_MUTED := Color(0.639, 0.675, 0.729, 1.00) # #A3ACBA — secondary labels (WCAG AA >= 4.5:1)
const TEXT_DISABLED := Color(0.373, 0.408, 0.467, 1.00)    # #5F6877 — disabled / locked labels

# Official Suit-Heraldry Accents (derived from assets/ui/suits/official/*.png)
const SUIT_HEART := Color(0.788, 0.231, 0.231, 1.00) # #C93B3B — primary combat / HP / urgent CTA
const SUIT_LEAF := Color(0.239, 0.600, 0.412, 1.00)  # #3D9969 — unlocked / success / optional pact
const SUIT_ACORN := Color(0.561, 0.416, 0.290, 1.00) # #8F6A4A — subtle earth / craft / deck tag
const SUIT_BELL := Color(0.788, 0.643, 0.298, 1.00)  # #C9A44C — sparing highlight / focus (<10% UI area)

# Semantic State Surfaces
const BG_DISABLED := Color(0.063, 0.075, 0.094, 0.70)    # #101318 @ 70%
const BORDER_DISABLED := Color(0.149, 0.173, 0.208, 0.90) # #262C35
const BG_CTA_CRIMSON := Color(0.659, 0.176, 0.176, 0.98) # #A82D2D — high-signal duel / danger CTA
const BG_DEV_BADGE := Color(0.086, 0.106, 0.133, 0.85)   # #161B22 @ 85%
const TEXT_DEV_GREEN := Color(0.498, 0.820, 0.639, 1.00) # #7FD1A3 — subtle dev-badge readout

# Standardized Corner Radii & Typography Scale (P5-07 §6.3)
const RADIUS_PANEL := 10
const RADIUS_BUTTON := 6
const RADIUS_PILL := 999

const FONT_SIZE_DISPLAY := 30
const FONT_SIZE_HEADING := 20
const FONT_SIZE_CTA := 14
const FONT_SIZE_BODY := 13
const FONT_SIZE_BADGE := 11

# Legacy Walnut & Brass Aliases (mapped to Obsidian Slate tokens for zero-break compatibility)
const BG_BACKDROP := BG_VOID
const BG_WALNUT := BG_SLATE
const BG_WALNUT_DEEP := BG_SLATE_DEEP
const BG_CARD_SLOT := BG_SLATE_DEEP
const BG_PARCHMENT := TEXT_IVORY

const BORDER_GOLD := BORDER_PEWTER
const BORDER_GOLD_BRIGHT := BORDER_SILVER
const BORDER_BRONZE := BORDER_PEWTER
const BORDER_INK := Color(0.039, 0.047, 0.059, 0.94)

const TEXT_GOLD := SUIT_BELL
const TEXT_PARCHMENT := TEXT_IVORY
const TEXT_MUTED := TEXT_SLATE_MUTED
const TEXT_INK := BG_SLATE_DEEP

# Refined Heraldic Class Accents (zero neon cyberpunk glow)
const CLASS_MAGE := Color(0.46, 0.44, 0.76, 1.0)
const CLASS_KNIGHT := Color(0.68, 0.73, 0.78, 1.0)
const CLASS_THIEF := SUIT_LEAF
const CLASS_MERCHANT := SUIT_BELL
const ACCENT_CRIMSON := SUIT_HEART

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
	## Softens overly saturated colors toward pewter-slate so UI cards never look neon or muddy.
	return col.lerp(BORDER_PEWTER, clampf(weight, 0.0, 1.0))


static func make_panel_style(
	bg: Color = BG_SLATE,
	border: Color = BORDER_PEWTER,
	border_w: int = 1,
	radius: int = RADIUS_PANEL,
	pad_h: int = 16,
	pad_v: int = 14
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
	sb.shadow_color = Color(0.015, 0.020, 0.028, 0.52)
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(0, 3)
	return sb


static func make_button_style(state: String = "normal", accent: Color = BORDER_PEWTER, radius: int = RADIUS_BUTTON) -> StyleBoxFlat:
	## Builds semantic Obsidian Slate button/control StyleBoxes covering:
	## normal, hover, pressed, disabled, locked, focus, primary_cta, secondary_cta, danger, dev_badge.
	var bg := BG_SLATE_ELEV
	var brd := accent
	var bw := 1
	var pad_h := 14
	var pad_v := 9
	match state:
		"hover":
			bg = BG_SLATE_HOVER
			brd = BORDER_SILVER if accent == BORDER_PEWTER else accent.lightened(0.18)
			bw = 1
		"pressed":
			bg = BG_SLATE_DEEP
			brd = SUIT_BELL if accent == BORDER_PEWTER else accent.darkened(0.12)
			bw = 2
		"disabled", "locked":
			bg = BG_DISABLED
			brd = BORDER_DISABLED
			bw = 1
		"focus":
			bg = Color(0.0, 0.0, 0.0, 0.0)
			brd = SUIT_BELL
			bw = 2
		"primary_cta":
			bg = TEXT_IVORY
			brd = SUIT_BELL
			bw = 1
		"primary_cta_hover":
			bg = Color(1.0, 0.99, 0.97, 1.0)
			brd = SUIT_BELL.lightened(0.14)
			bw = 2
		"primary_cta_pressed":
			bg = Color(0.86, 0.84, 0.80, 1.0)
			brd = SUIT_BELL
			bw = 2
		"secondary_cta":
			bg = BG_SLATE_ELEV
			brd = BORDER_PEWTER if accent == BORDER_PEWTER else accent
			bw = 1
		"danger":
			bg = BG_CTA_CRIMSON
			brd = SUIT_HEART.lightened(0.18)
			bw = 1
		"danger_hover":
			bg = BG_CTA_CRIMSON.lightened(0.12)
			brd = TEXT_IVORY * Color(1, 1, 1, 0.90)
			bw = 1
		"danger_pressed":
			bg = BG_CTA_CRIMSON.darkened(0.16)
			brd = SUIT_BELL
			bw = 2
		"dev_badge":
			bg = BG_DEV_BADGE
			brd = SUIT_LEAF if accent == BORDER_PEWTER else accent
			bw = 1
			pad_h = 10
			pad_v = 4
	var sb := make_panel_style(bg, brd, bw, radius, pad_h, pad_v)
	if state == "focus":
		sb.draw_center = false
		sb.shadow_size = 0
		sb.content_margin_left = 0
		sb.content_margin_right = 0
		sb.content_margin_top = 0
		sb.content_margin_bottom = 0
	elif state == "disabled" or state == "locked":
		sb.shadow_size = 0
	else:
		sb.shadow_size = 3
		sb.shadow_offset = Vector2(0, 2)
	return sb


static func make_focus_style(radius: int = RADIUS_BUTTON) -> StyleBoxFlat:
	return make_button_style("focus", SUIT_BELL, radius)


static func make_dev_badge_style(border: Color = SUIT_LEAF, radius: int = RADIUS_PILL) -> StyleBoxFlat:
	return make_button_style("dev_badge", border, radius)


static func make_pill_style(
	bg: Color = BG_SLATE_DEEP,
	border: Color = BORDER_PEWTER,
	radius: int = RADIUS_PILL,
	pad_h: int = 12,
	pad_v: int = 5
) -> StyleBoxFlat:
	var sb := make_panel_style(bg, border, 1, radius, pad_h, pad_v)
	sb.shadow_size = 2
	sb.shadow_offset = Vector2(0, 1)
	return sb


static func make_card_slot_style(selected: bool = false, accent: Color = SUIT_BELL, radius: int = RADIUS_PANEL) -> StyleBoxFlat:
	var bg := BG_SLATE_ELEV if selected else BG_SLATE_DEEP
	var brd := accent if selected else BORDER_PEWTER
	var bw := 2 if selected else 1
	return make_panel_style(bg, brd, bw, radius, 12, 10)


static func apply_panel(
	panel: PanelContainer,
	bg: Color = BG_SLATE,
	border: Color = BORDER_PEWTER,
	border_w: int = 1,
	radius: int = RADIUS_PANEL,
	pad_h: int = 16,
	pad_v: int = 14
) -> void:
	if not is_instance_valid(panel):
		return
	panel.add_theme_stylebox_override("panel", make_panel_style(bg, border, border_w, radius, pad_h, pad_v))


static func apply_label(
	lbl: Label,
	font_size: int = FONT_SIZE_BODY,
	col: Color = TEXT_IVORY,
	is_display: bool = false,
	outline: int = 2
) -> void:
	if not is_instance_valid(lbl):
		return
	lbl.add_theme_font_override("font", display_font() if is_display else body_font())
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", col)
	if outline > 0:
		lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.025, 0.032, 0.92))
		lbl.add_theme_constant_override("outline_size", outline)


static func apply_slider(slider: HSlider, accent: Color = BORDER_SILVER) -> void:
	if not is_instance_valid(slider):
		return
	var rail := StyleBoxFlat.new()
	rail.bg_color = BG_SLATE_DEEP
	rail.border_color = BORDER_PEWTER
	rail.set_border_width_all(1)
	rail.set_corner_radius_all(4)
	rail.content_margin_top = 4
	rail.content_margin_bottom = 4
	var fill := StyleBoxFlat.new()
	fill.bg_color = accent
	fill.set_corner_radius_all(4)
	var grab := StyleBoxFlat.new()
	grab.bg_color = TEXT_IVORY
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


static func apply_button(
	btn: Button,
	accent: Color = BORDER_PEWTER,
	is_display: bool = true,
	font_size: int = FONT_SIZE_CTA,
	radius: int = RADIUS_BUTTON
) -> void:
	if not is_instance_valid(btn):
		return
	btn.add_theme_font_override("font", display_font() if is_display else body_font())
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_color_override("font_color", TEXT_IVORY)
	btn.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0, 1.0))
	btn.add_theme_color_override("font_pressed_color", TEXT_IVORY)
	btn.add_theme_color_override("font_disabled_color", TEXT_DISABLED)
	btn.add_theme_stylebox_override("normal", make_button_style("normal", accent, radius))
	btn.add_theme_stylebox_override("hover", make_button_style("hover", accent, radius))
	btn.add_theme_stylebox_override("pressed", make_button_style("pressed", accent, radius))
	btn.add_theme_stylebox_override("disabled", make_button_style("disabled", accent, radius))
	btn.add_theme_stylebox_override("focus", make_button_style("focus", SUIT_BELL, radius))


static func apply_semantic_button(
	btn: Button,
	role: String = "secondary_cta",
	is_display: bool = true,
	font_size: int = FONT_SIZE_CTA,
	radius: int = RADIUS_BUTTON
) -> void:
	## Applies semantic P5-07 button styling for primary_cta, secondary_cta, danger, locked, dev_badge.
	if not is_instance_valid(btn):
		return
	btn.add_theme_font_override("font", display_font() if is_display else body_font())
	btn.add_theme_font_size_override("font_size", font_size)
	match role:
		"primary_cta":
			btn.add_theme_color_override("font_color", BG_SLATE_DEEP)
			btn.add_theme_color_override("font_hover_color", BG_SLATE_DEEP)
			btn.add_theme_color_override("font_pressed_color", BG_SLATE_DEEP)
			btn.add_theme_color_override("font_disabled_color", TEXT_DISABLED)
			btn.add_theme_stylebox_override("normal", make_button_style("primary_cta", SUIT_BELL, radius))
			btn.add_theme_stylebox_override("hover", make_button_style("primary_cta_hover", SUIT_BELL, radius))
			btn.add_theme_stylebox_override("pressed", make_button_style("primary_cta_pressed", SUIT_BELL, radius))
			btn.add_theme_stylebox_override("disabled", make_button_style("disabled", BORDER_DISABLED, radius))
			btn.add_theme_stylebox_override("focus", make_button_style("focus", SUIT_BELL, radius))
		"danger":
			btn.add_theme_color_override("font_color", TEXT_IVORY)
			btn.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0, 1.0))
			btn.add_theme_color_override("font_pressed_color", TEXT_IVORY)
			btn.add_theme_color_override("font_disabled_color", TEXT_DISABLED)
			btn.add_theme_stylebox_override("normal", make_button_style("danger", SUIT_HEART, radius))
			btn.add_theme_stylebox_override("hover", make_button_style("danger_hover", SUIT_HEART, radius))
			btn.add_theme_stylebox_override("pressed", make_button_style("danger_pressed", SUIT_HEART, radius))
			btn.add_theme_stylebox_override("disabled", make_button_style("disabled", BORDER_DISABLED, radius))
			btn.add_theme_stylebox_override("focus", make_button_style("focus", SUIT_BELL, radius))
		"locked":
			btn.add_theme_color_override("font_color", TEXT_DISABLED)
			btn.add_theme_color_override("font_hover_color", TEXT_DISABLED)
			btn.add_theme_color_override("font_pressed_color", TEXT_DISABLED)
			btn.add_theme_color_override("font_disabled_color", TEXT_DISABLED)
			btn.add_theme_stylebox_override("normal", make_button_style("locked", BORDER_DISABLED, radius))
			btn.add_theme_stylebox_override("hover", make_button_style("locked", BORDER_DISABLED, radius))
			btn.add_theme_stylebox_override("pressed", make_button_style("locked", BORDER_DISABLED, radius))
			btn.add_theme_stylebox_override("disabled", make_button_style("locked", BORDER_DISABLED, radius))
			btn.add_theme_stylebox_override("focus", make_button_style("focus", SUIT_BELL, radius))
		"dev_badge":
			btn.add_theme_color_override("font_color", TEXT_DEV_GREEN)
			btn.add_theme_color_override("font_hover_color", TEXT_IVORY)
			btn.add_theme_color_override("font_pressed_color", TEXT_DEV_GREEN)
			btn.add_theme_color_override("font_disabled_color", TEXT_DISABLED)
			btn.add_theme_stylebox_override("normal", make_button_style("dev_badge", SUIT_LEAF, radius))
			btn.add_theme_stylebox_override("hover", make_button_style("dev_badge", BORDER_SILVER, radius))
			btn.add_theme_stylebox_override("pressed", make_button_style("pressed", SUIT_LEAF, radius))
			btn.add_theme_stylebox_override("disabled", make_button_style("disabled", BORDER_DISABLED, radius))
			btn.add_theme_stylebox_override("focus", make_button_style("focus", SUIT_BELL, radius))
		_:
			apply_button(btn, BORDER_PEWTER, is_display, font_size, radius)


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
