class_name StoryInterludeModal
extends PanelContainer

## M5: Post-Boss Interlude Choice Modal for Campaign Story v2.0.
## Reads INTERLUDE_CHOICES from CampaignStoryData, persists player path (Dawn vs Throne),
## grants Florin rewards / Codex seals / Endings, and emits choice_made().

signal choice_made(era_id: String, choice_id: String, option: Dictionary)
signal sfx_requested(sfx_key: String)

const Catalog := preload("res://scripts/lialo_catalog.gd")
const StoryData := preload("res://scripts/campaign/campaign_story_data.gd")
const Icons := preload("res://scripts/ui/lialo_icons.gd")

var _title_lbl: Label
var _prompt_lbl: Label
var _options_box: HBoxContainer
var _font_disp: Font
var _font_body: Font
var _active_era: String = ""
var _active_choice_id: String = ""
var _active_profile: Dictionary = {}
var _active_lang: String = "en"


func _init() -> void:
	visible = false
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_font_disp = load("res://assets/fonts/LialoDisplay.ttf") as Font if ResourceLoader.exists("res://assets/fonts/LialoDisplay.ttf") else ThemeDB.fallback_font
	_font_body = load("res://assets/fonts/LialoBody.ttf") as Font if ResourceLoader.exists("res://assets/fonts/LialoBody.ttf") else ThemeDB.fallback_font
	_build_ui()


func _make_sb(bg: Color, border: Color, bw: int = 2, rad: int = 12, pad: int = 16) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(rad)
	sb.content_margin_left = pad
	sb.content_margin_right = pad
	sb.content_margin_top = pad
	sb.content_margin_bottom = pad
	return sb


func _build_ui() -> void:
	add_theme_stylebox_override("panel", _make_sb(Color(0.015, 0.012, 0.014, 0.88), Color(0.0, 0.0, 0.0, 0.0), 0, 0, 0))

	var cen := CenterContainer.new()
	cen.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(cen)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(780, 0)
	card.add_theme_stylebox_override("panel", _make_sb(Color(0.08, 0.06, 0.045, 0.98), Color(0.92, 0.72, 0.28, 0.96), 3, 14, 24))
	cen.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 16)
	card.add_child(vb)

	var hdr_hb := HBoxContainer.new()
	hdr_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hdr_hb.add_theme_constant_override("separation", 10)
	hdr_hb.add_child(Icons.make_icon_rect("seal", 26, Color(1.0, 0.86, 0.34)))

	_title_lbl = Label.new()
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_override("font", _font_disp)
	_title_lbl.add_theme_font_size_override("font_size", 24)
	_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.44))
	hdr_hb.add_child(_title_lbl)
	vb.add_child(hdr_hb)

	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(0, 2)
	sep.color = Color(0.76, 0.58, 0.24, 0.55)
	vb.add_child(sep)

	_prompt_lbl = Label.new()
	_prompt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_prompt_lbl.custom_minimum_size = Vector2(700, 0)
	_prompt_lbl.add_theme_font_override("font", _font_body)
	_prompt_lbl.add_theme_font_size_override("font_size", 16)
	_prompt_lbl.add_theme_color_override("font_color", Color(0.95, 0.90, 0.80))
	vb.add_child(_prompt_lbl)

	_options_box = HBoxContainer.new()
	_options_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_options_box.add_theme_constant_override("separation", 18)
	vb.add_child(_options_box)


func open_for_era(era_id: String, lang: String, run_profile: Dictionary) -> bool:
	var ch: Dictionary = StoryData.get_interlude_choice(era_id)
	if ch.is_empty():
		return false
	_active_era = era_id
	_active_choice_id = str(ch.get("id", "choice_" + era_id))
	_active_profile = run_profile
	_active_lang = lang
	var is_cs: bool = (lang == "cs")

	_title_lbl.text = str(ch.get("title_cs" if is_cs else "title_en", era_id.to_upper()))
	_prompt_lbl.text = str(ch.get("prompt_cs" if is_cs else "prompt_en", ""))

	for child in _options_box.get_children():
		child.queue_free()

	var opts: Array = ch.get("options", []) as Array
	for o_raw in opts:
		if not (o_raw is Dictionary):
			continue
		var opt: Dictionary = (o_raw as Dictionary).duplicate()
		var tag_s: String = str(opt.get("tag", "dawn"))
		var is_throne: bool = (tag_s == "throne")
		var gold_d: int = int(opt.get("gold_delta", 0))
		var lbl_s: String = str(opt.get("label_cs" if is_cs else "label_en", ""))

		var opt_card := PanelContainer.new()
		opt_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		opt_card.custom_minimum_size = Vector2(320, 134)
		var border_col := Color(0.96, 0.42, 0.28, 0.92) if is_throne else Color(0.36, 0.88, 0.82, 0.92)
		var bg_col := Color(0.15, 0.08, 0.07, 0.95) if is_throne else Color(0.07, 0.13, 0.14, 0.95)
		opt_card.add_theme_stylebox_override("panel", _make_sb(bg_col, border_col, 2, 10, 14))
		_options_box.add_child(opt_card)

		var ovb := VBoxContainer.new()
		ovb.add_theme_constant_override("separation", 10)
		opt_card.add_child(ovb)

		var path_row := HBoxContainer.new()
		path_row.alignment = BoxContainer.ALIGNMENT_CENTER
		path_row.add_theme_constant_override("separation", 8)
		path_row.add_child(Icons.make_icon_rect("crown" if is_throne else "star", 18, border_col))
		var path_lbl := Label.new()
		path_lbl.text = ("CESTA TRŮNU" if is_cs else "PATH OF THRONE") if is_throne else ("CESTA ÚSVITU" if is_cs else "PATH OF DAWN")
		path_lbl.add_theme_font_override("font", _font_disp)
		path_lbl.add_theme_font_size_override("font_size", 14)
		path_lbl.add_theme_color_override("font_color", border_col.lightened(0.2))
		path_row.add_child(path_lbl)
		ovb.add_child(path_row)

		var desc := Label.new()
		desc.text = lbl_s
		desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
		desc.add_theme_font_override("font", _font_body)
		desc.add_theme_font_size_override("font_size", 14)
		desc.add_theme_color_override("font_color", Color(0.96, 0.92, 0.84))
		ovb.add_child(desc)

		var btn := Button.new()
		var gold_tag: String = (" (+%dg)" % gold_d) if gold_d > 0 else ""
		btn.text = ("ZPEČETIT VOLBU" if is_cs else "SEAL CHOICE") + gold_tag
		Icons.apply_button_icon(btn, "crown" if is_throne else "check", 15)
		btn.custom_minimum_size = Vector2(0, 38)
		btn.add_theme_stylebox_override("normal", _make_sb(Color(0.24, 0.12, 0.08, 0.96) if is_throne else Color(0.10, 0.22, 0.22, 0.96), border_col, 2, 8, 8))
		btn.pressed.connect(func(): _on_option_chosen(opt))
		ovb.add_child(btn)

	visible = true
	return true


func _on_option_chosen(opt: Dictionary) -> void:
	sfx_requested.emit("ui_click")
	var opt_id: String = str(opt.get("id", "mercy"))
	Catalog.record_story_choice(_active_profile, _active_choice_id, opt_id)
	Catalog.unlock_codex_entry(_active_profile, "seal_" + _active_era)
	var gold_d: int = int(opt.get("gold_delta", 0))
	if gold_d > 0:
		_active_profile["gold"] = maxi(0, int(_active_profile.get("gold", 0)) + gold_d)
	if _active_era == "prohibicia":
		var tag_s: String = str(opt.get("tag", "dawn"))
		Catalog.unlock_ending(_active_profile, "ending_throne" if tag_s == "throne" else "ending_dawn")
	Catalog.save_profile(_active_profile)
	visible = false
	choice_made.emit(_active_era, _active_choice_id, opt)
