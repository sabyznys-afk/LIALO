class_name RegionalMap25D
extends Control

signal battle_requested(era_id: String, stage_idx: int)
signal back_to_world_requested()
signal story_replay_requested(era_id: String, stage_idx: int)
signal deck_requested()
signal shop_requested()

const MAP_TEXTURES := {
	"antika": "res://assets/maps/region_antika.png",
	"rim": "res://assets/maps/region_rim.png",
	"stredovek": "res://assets/maps/region_stredovek.png",
	"objavy": "res://assets/maps/region_rim.png",
	"prohibicia": "res://assets/maps/region_prohibicia.png",
}

const ERA_TITLES_EN := {
	"antika": "ANCIENT EGYPT — NILE EXPEDITION",
	"rim": "ROMAN EMPIRE — MEDITERRANEAN CAMPAIGN",
	"stredovek": "MEDIEVAL EUROPE — CROWN ROAD",
	"objavy": "AGE OF PIRACY — CARIBBEAN SEAS",
	"prohibicia": "PROHIBITION USA — SYNDICATE TRAIL",
}

const ERA_TITLES_CS := {
	"antika": "STAROVĚKÝ EGYPT — VÝPRAVA PO NILU",
	"rim": "ŘÍMSKÁ ŘÍŠE — STŘEDOMOŘSKÁ KAMPANĚ",
	"stredovek": "STŘEDOVĚKÁ EVROPA — KRÁLOVSKÁ CESTA",
	"objavy": "VĚK PIRÁTŮ — KARIBSKÉ MOŘE",
	"prohibicia": "PROHIBICE USA — STOPA SYNDIKÁTU",
}

var _era_id: String = "antika"
var _lang: String = "en"
var _prof: Dictionary = {}
var _stages: Array = []
var _unlocked_max_idx: int = 0
var _era_cleared: bool = false
var _selected_idx: int = 0
var _parallax_offset: Vector2 = Vector2.ZERO
var _pulse_time: float = 0.0

var _map_tex_rect: TextureRect
var _trail_canvas: _RegionalTrailCanvas
var _pins_layer: Control
var _pin_buttons: Array[Button] = []
var _pin_rings: Array[Panel] = []
var _pin_labels: Array[Label] = []

var _era_title_lbl: Label
var _back_btn: Button
var _gold_prog_lbl: Label
var _deck_btn: Button
var _shop_btn: Button
var _info_panel: PanelContainer
var _info_city_lbl: Label
var _info_opp_lbl: Label
var _info_stats_lbl: Label
var _info_mod_lbl: Label
var _enter_btn: Button
var _story_btn: Button

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.08, 0.06, 0.04, 1.0)
	add_child(bg)

	_map_tex_rect = TextureRect.new()
	_map_tex_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_map_tex_rect.offset_left = -14.0
	_map_tex_rect.offset_top = -14.0
	_map_tex_rect.offset_right = 14.0
	_map_tex_rect.offset_bottom = 14.0
	_map_tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_map_tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_map_tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_map_tex_rect)

	var vignette := ColorRect.new()
	vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vignette.color = Color(0.05, 0.03, 0.02, 0.16)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(vignette)

	_trail_canvas = _RegionalTrailCanvas.new()
	_trail_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_trail_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_trail_canvas)

	_pins_layer = Control.new()
	_pins_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pins_layer.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_pins_layer)

	# Top Bar
	var top_bar := HBoxContainer.new()
	top_bar.anchor_left = 0.0
	top_bar.anchor_right = 1.0
	top_bar.anchor_top = 0.0
	top_bar.anchor_bottom = 0.0
	top_bar.offset_left = 22.0
	top_bar.offset_top = 18.0
	top_bar.offset_right = -22.0
	top_bar.offset_bottom = 66.0
	top_bar.add_theme_constant_override("separation", 16)
	top_bar.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(top_bar)

	_back_btn = Button.new()
	_back_btn.text = "← WORLD MAP"
	_back_btn.custom_minimum_size = Vector2(168, 42)
	_back_btn.add_theme_font_size_override("font_size", 15)
	_back_btn.add_theme_color_override("font_color", Color(0.96, 0.89, 0.72))
	_back_btn.add_theme_stylebox_override("normal", _make_panel_style(Color(0.14, 0.10, 0.07, 0.92), Color(0.76, 0.58, 0.24), 2, 8))
	_back_btn.add_theme_stylebox_override("hover", _make_panel_style(Color(0.24, 0.17, 0.10, 0.96), Color(0.98, 0.82, 0.36), 2, 8))
	_back_btn.pressed.connect(func() -> void: back_to_world_requested.emit())
	top_bar.add_child(_back_btn)

	var title_box := PanelContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.add_theme_stylebox_override("panel", _make_panel_style(Color(0.11, 0.08, 0.05, 0.88), Color(0.78, 0.60, 0.26), 2, 10))
	title_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_child(title_box)

	_era_title_lbl = Label.new()
	_era_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_era_title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_era_title_lbl.add_theme_font_size_override("font_size", 20)
	_era_title_lbl.add_theme_color_override("font_color", Color(0.98, 0.86, 0.50))
	title_box.add_child(_era_title_lbl)

	var right_box := HBoxContainer.new()
	right_box.add_theme_constant_override("separation", 8)
	top_bar.add_child(right_box)

	var gp_pill := PanelContainer.new()
	gp_pill.add_theme_stylebox_override("panel", _make_panel_style(Color(0.11, 0.08, 0.05, 0.90), Color(0.76, 0.58, 0.24), 2, 8))
	right_box.add_child(gp_pill)

	_gold_prog_lbl = Label.new()
	_gold_prog_lbl.custom_minimum_size = Vector2(104, 40)
	_gold_prog_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_gold_prog_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_gold_prog_lbl.add_theme_font_size_override("font_size", 14)
	_gold_prog_lbl.add_theme_color_override("font_color", Color(0.98, 0.86, 0.42))
	gp_pill.add_child(_gold_prog_lbl)

	_deck_btn = Button.new()
	_deck_btn.text = "DECK"
	_deck_btn.custom_minimum_size = Vector2(92, 42)
	_deck_btn.add_theme_font_size_override("font_size", 14)
	_deck_btn.add_theme_color_override("font_color", Color(0.96, 0.89, 0.72))
	_deck_btn.add_theme_stylebox_override("normal", _make_panel_style(Color(0.14, 0.10, 0.07, 0.92), Color(0.76, 0.58, 0.24), 2, 8))
	_deck_btn.add_theme_stylebox_override("hover", _make_panel_style(Color(0.24, 0.17, 0.10, 0.96), Color(0.98, 0.82, 0.36), 2, 8))
	_deck_btn.pressed.connect(func() -> void: deck_requested.emit())
	right_box.add_child(_deck_btn)

	_shop_btn = Button.new()
	_shop_btn.text = "SHOP"
	_shop_btn.custom_minimum_size = Vector2(92, 42)
	_shop_btn.add_theme_font_size_override("font_size", 14)
	_shop_btn.add_theme_color_override("font_color", Color(0.96, 0.89, 0.72))
	_shop_btn.add_theme_stylebox_override("normal", _make_panel_style(Color(0.18, 0.11, 0.06, 0.92), Color(0.86, 0.66, 0.28), 2, 8))
	_shop_btn.add_theme_stylebox_override("hover", _make_panel_style(Color(0.28, 0.18, 0.09, 0.96), Color(1.0, 0.86, 0.40), 2, 8))
	_shop_btn.pressed.connect(func() -> void: shop_requested.emit())
	right_box.add_child(_shop_btn)

	# Bottom-Right City Info Card
	_info_panel = PanelContainer.new()
	_info_panel.anchor_left = 1.0
	_info_panel.anchor_right = 1.0
	_info_panel.anchor_top = 1.0
	_info_panel.anchor_bottom = 1.0
	_info_panel.offset_left = -396.0
	_info_panel.offset_top = -256.0
	_info_panel.offset_right = -24.0
	_info_panel.offset_bottom = -22.0
	_info_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.10, 0.07, 0.05, 0.94), Color(0.84, 0.65, 0.28), 2, 12))
	add_child(_info_panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_bottom", 14)
	_info_panel.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	margin.add_child(vbox)

	_info_city_lbl = Label.new()
	_info_city_lbl.add_theme_font_size_override("font_size", 21)
	_info_city_lbl.add_theme_color_override("font_color", Color(0.99, 0.84, 0.42))
	vbox.add_child(_info_city_lbl)

	_info_opp_lbl = Label.new()
	_info_opp_lbl.add_theme_font_size_override("font_size", 15)
	_info_opp_lbl.add_theme_color_override("font_color", Color(0.94, 0.90, 0.82))
	_info_opp_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(_info_opp_lbl)

	_info_stats_lbl = Label.new()
	_info_stats_lbl.add_theme_font_size_override("font_size", 14)
	_info_stats_lbl.add_theme_color_override("font_color", Color(0.76, 0.90, 0.72))
	vbox.add_child(_info_stats_lbl)

	_info_mod_lbl = Label.new()
	_info_mod_lbl.add_theme_font_size_override("font_size", 13)
	_info_mod_lbl.add_theme_color_override("font_color", Color(0.88, 0.76, 0.56))
	_info_mod_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info_mod_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(_info_mod_lbl)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 8)
	vbox.add_child(btn_row)

	_enter_btn = Button.new()
	_enter_btn.custom_minimum_size = Vector2(0, 44)
	_enter_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_enter_btn.add_theme_font_size_override("font_size", 16)
	_enter_btn.add_theme_color_override("font_color", Color(0.12, 0.08, 0.03))
	_enter_btn.add_theme_stylebox_override("normal", _make_panel_style(Color(0.92, 0.72, 0.24), Color(1.0, 0.90, 0.55), 2, 8))
	_enter_btn.add_theme_stylebox_override("hover", _make_panel_style(Color(0.98, 0.80, 0.34), Color(1.0, 0.96, 0.72), 2, 8))
	_enter_btn.add_theme_stylebox_override("disabled", _make_panel_style(Color(0.28, 0.24, 0.20, 0.8), Color(0.45, 0.38, 0.30), 1, 8))
	_enter_btn.pressed.connect(func() -> void:
		if _is_stage_playable(_selected_idx):
			battle_requested.emit(_era_id, _selected_idx)
	)
	btn_row.add_child(_enter_btn)

	_story_btn = Button.new()
	_story_btn.custom_minimum_size = Vector2(96, 44)
	_story_btn.add_theme_font_size_override("font_size", 14)
	_story_btn.add_theme_color_override("font_color", Color(0.96, 0.89, 0.72))
	_story_btn.add_theme_stylebox_override("normal", _make_panel_style(Color(0.16, 0.12, 0.08, 0.94), Color(0.76, 0.58, 0.24), 2, 8))
	_story_btn.add_theme_stylebox_override("hover", _make_panel_style(Color(0.26, 0.18, 0.10, 0.98), Color(0.98, 0.82, 0.36), 2, 8))
	_story_btn.pressed.connect(func() -> void:
		story_replay_requested.emit(_era_id, _selected_idx)
	)
	btn_row.add_child(_story_btn)

	resized.connect(_layout_pins)

func open_region(era_id: String, prof: Dictionary, lang: String = "en") -> void:
	_era_id = era_id
	_prof = prof
	_lang = lang
	_stages = LialoCatalog.ERA_STAGES.get(era_id, [])
	var es_map: Dictionary = prof.get("era_stage", {})
	var ec_map: Dictionary = prof.get("era_cleared", {})
	_era_cleared = bool(ec_map.get(era_id, false))
	_unlocked_max_idx = (_stages.size() - 1) if _era_cleared else clampi(int(es_map.get(era_id, 0)), 0, maxi(0, _stages.size() - 1))
	_selected_idx = _unlocked_max_idx

	var tex_path: String = str(MAP_TEXTURES.get(era_id, "res://assets/maps/region_antika.png"))
	if ResourceLoader.exists(tex_path):
		_map_tex_rect.texture = load(tex_path)
	else:
		_map_tex_rect.texture = null

	_back_btn.text = "← MAPA SVĚTA" if lang == "cs" else "← WORLD MAP"
	var title_dict: Dictionary = ERA_TITLES_CS if lang == "cs" else ERA_TITLES_EN
	_era_title_lbl.text = str(title_dict.get(era_id, era_id.to_upper()))
	var cur_gold := int(prof.get("gold", 200))
	var prog_str := "4/4 ★" if _era_cleared else ("%d/4" % (_unlocked_max_idx + 1))
	_gold_prog_lbl.text = "%dg • %s" % [cur_gold, prog_str]
	_deck_btn.text = "BALÍČEK" if lang == "cs" else "DECK"
	_shop_btn.text = "OBCHOD" if lang == "cs" else "SHOP"

	if era_id == "prohibicia":
		_info_panel.anchor_left = 0.0
		_info_panel.anchor_right = 0.0
		_info_panel.offset_left = 24.0
		_info_panel.offset_right = 396.0
	else:
		_info_panel.anchor_left = 1.0
		_info_panel.anchor_right = 1.0
		_info_panel.offset_left = -396.0
		_info_panel.offset_right = -24.0

	_rebuild_pins()
	_layout_pins()
	_update_info_card()
	show()

func close_region() -> void:
	hide()

func get_selected_stage_idx() -> int:
	return _selected_idx

func select_stage(st_idx: int) -> void:
	if st_idx < 0 or st_idx >= _stages.size():
		return
	_selected_idx = st_idx
	_refresh_pin_states()
	_update_info_card()

func _is_stage_playable(st_idx: int) -> bool:
	return _era_cleared or st_idx <= _unlocked_max_idx

func _rebuild_pins() -> void:
	for c in _pins_layer.get_children():
		c.queue_free()
	_pin_buttons.clear()
	_pin_rings.clear()
	_pin_labels.clear()

	for i in range(_stages.size()):
		var st: Dictionary = _stages[i]
		var is_boss := (i == _stages.size() - 1)

		var ring := Panel.new()
		ring.custom_minimum_size = Vector2(58, 58)
		ring.size = Vector2(58, 58)
		ring.pivot_offset = Vector2(29, 29)
		ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ring.add_theme_stylebox_override("panel", _make_panel_style(Color(0.0, 0.0, 0.0, 0.0), Color(0.98, 0.78, 0.25, 0.85), 3, 29))
		_pins_layer.add_child(ring)
		_pin_rings.append(ring)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(44, 44)
		btn.size = Vector2(44, 44)
		btn.pivot_offset = Vector2(22, 22)
		btn.add_theme_font_size_override("font_size", 18 if is_boss else 16)
		var idx := i
		btn.pressed.connect(func() -> void: select_stage(idx))
		_pins_layer.add_child(btn)
		_pin_buttons.append(btn)

		var lbl := Label.new()
		var c_name := str(st.get("city_name_cs" if _lang == "cs" else "city_name", "City"))
		if is_boss:
			c_name += " ♛"
		lbl.text = c_name
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 13)
		lbl.add_theme_color_override("font_color", Color(0.98, 0.92, 0.78))
		lbl.add_theme_color_override("font_outline_color", Color(0.06, 0.04, 0.02, 0.96))
		lbl.add_theme_constant_override("outline_size", 4)
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_pins_layer.add_child(lbl)
		_pin_labels.append(lbl)

	_refresh_pin_states()

func _refresh_pin_states() -> void:
	for i in range(_stages.size()):
		var btn: Button = _pin_buttons[i]
		var ring: Panel = _pin_rings[i]
		var is_completed := _era_cleared or (i < _unlocked_max_idx)
		var is_active := (not _era_cleared) and (i == _unlocked_max_idx)
		var is_locked := (not _era_cleared) and (i > _unlocked_max_idx)
		var is_boss := (i == _stages.size() - 1)
		var is_sel := (i == _selected_idx)

		if is_completed:
			btn.text = "★"
			btn.add_theme_color_override("font_color", Color(0.16, 0.10, 0.03))
			btn.add_theme_stylebox_override("normal", _make_panel_style(Color(0.94, 0.76, 0.24), Color(1.0, 0.95, 0.65), 3 if is_sel else 2, 22))
			btn.add_theme_stylebox_override("hover", _make_panel_style(Color(1.0, 0.84, 0.34), Color(1.0, 0.98, 0.78), 3, 22))
		elif is_active:
			btn.text = "♛" if is_boss else "⚔"
			btn.add_theme_color_override("font_color", Color(1.0, 0.96, 0.82))
			btn.add_theme_stylebox_override("normal", _make_panel_style(Color(0.68, 0.24, 0.14), Color(1.0, 0.82, 0.32), 3 if is_sel else 2, 22))
			btn.add_theme_stylebox_override("hover", _make_panel_style(Color(0.82, 0.32, 0.18), Color(1.0, 0.92, 0.48), 3, 22))
		else:
			btn.text = "🔒"
			btn.add_theme_color_override("font_color", Color(0.68, 0.64, 0.58))
			btn.add_theme_stylebox_override("normal", _make_panel_style(Color(0.16, 0.13, 0.12, 0.92), Color(0.42, 0.34, 0.28), 2, 22))
			btn.add_theme_stylebox_override("hover", _make_panel_style(Color(0.22, 0.18, 0.16, 0.95), Color(0.56, 0.46, 0.36), 2, 22))

		ring.visible = is_active or is_sel
		_pin_labels[i].modulate = Color(0.65, 0.62, 0.58, 0.78) if is_locked else Color.WHITE

func _layout_pins() -> void:
	var sz := size
	if sz.x < 10.0 or sz.y < 10.0:
		return
	var pts: Array[Vector2] = []
	for i in range(_stages.size()):
		var st: Dictionary = _stages[i]
		var uv: Vector2 = st.get("map_uv", Vector2(0.5, 0.5))
		var pos := Vector2(uv.x * sz.x, uv.y * sz.y)
		pts.append(pos)
		if i < _pin_buttons.size():
			_pin_buttons[i].position = pos - Vector2(22.0, 22.0) + _parallax_offset * 0.45
			_pin_rings[i].position = pos - Vector2(29.0, 29.0) + _parallax_offset * 0.45
			_pin_labels[i].position = pos + Vector2(-72.0, 26.0) + _parallax_offset * 0.45
			_pin_labels[i].custom_minimum_size = Vector2(144.0, 22.0)

	_trail_canvas.configure(pts, _unlocked_max_idx, _era_cleared, _parallax_offset * 0.45)

func _update_info_card() -> void:
	if _selected_idx < 0 or _selected_idx >= _stages.size():
		return
	var st: Dictionary = _stages[_selected_idx]
	var is_boss := (_selected_idx == _stages.size() - 1)
	var city := str(st.get("city_name_cs" if _lang == "cs" else "city_name", ""))
	var opp := str(st.get("stage_name_cs" if _lang == "cs" else "stage_name", ""))
	var asc := int(_prof.get("ascension", 1))
	var diff := str(_prof.get("campaign_difficulty", "traveler"))
	var target := LialoCatalog.compute_target_score(_era_id, _selected_idx, asc, 0, diff)
	var gold := int(st.get("gold", 80))
	var mod_txt := str(st.get("boss_desc_cs" if _lang == "cs" else "boss_desc", ""))

	_info_city_lbl.text = ("%s  [BOSS]" if is_boss else "%s  (%d/4)") % ([city] if is_boss else [city, _selected_idx + 1])
	_info_opp_lbl.text = opp
	_info_stats_lbl.text = ("Cíl: %d b.  •  Odměna: +%d zlaťáků" if _lang == "cs" else "Target: %d pts  •  Reward: +%d Florins") % [target, gold]
	if mod_txt == "":
		_info_mod_lbl.text = "Standardní duel — žádné kletby lokace." if _lang == "cs" else "Standard duel — no location curse active."
	else:
		_info_mod_lbl.text = mod_txt

	var playable := _is_stage_playable(_selected_idx)
	_enter_btn.disabled = not playable
	if playable:
		_enter_btn.text = "VSTOUPIT DO BITVY" if _lang == "cs" else "ENTER BATTLE"
	else:
		_enter_btn.text = "ZAMČENO — PORAŽ PŘEDCHOZÍ" if _lang == "cs" else "LOCKED — CLEAR PREVIOUS"
	_story_btn.text = "PŘÍBĚH" if _lang == "cs" else "STORY"
	_story_btn.visible = playable and (_selected_idx == 0 or _selected_idx == 3 or (_era_id == "antika" and _selected_idx == 2) or (_era_id == "rim" and _selected_idx == 2) or (_era_id == "stredovek" and _selected_idx == 1) or (_era_id == "prohibicia" and _selected_idx == 2))

func _process(delta: float) -> void:
	if not visible:
		return
	_pulse_time += delta
	var sz := get_viewport_rect().size
	if sz.x > 1.0 and sz.y > 1.0:
		var m := get_viewport().get_mouse_position()
		var norm := ((m / sz) - Vector2(0.5, 0.5)) * 2.0
		norm.x = clampf(norm.x, -1.0, 1.0)
		norm.y = clampf(norm.y, -1.0, 1.0)
		var target_off := Vector2(-norm.x * 8.0, -norm.y * 6.0)
		_parallax_offset = _parallax_offset.lerp(target_off, clampf(delta * 5.0, 0.0, 1.0))
		_map_tex_rect.offset_left = -14.0 + _parallax_offset.x
		_map_tex_rect.offset_right = 14.0 + _parallax_offset.x
		_map_tex_rect.offset_top = -14.0 + _parallax_offset.y
		_map_tex_rect.offset_bottom = 14.0 + _parallax_offset.y
		_layout_pins()

	for i in range(_pin_rings.size()):
		if _pin_rings[i].visible:
			var sc := 1.0 + 0.10 * sin(_pulse_time * 3.6 + float(i))
			_pin_rings[i].scale = Vector2(sc, sc)
	_trail_canvas.set_pulse(_pulse_time)

func _make_panel_style(bg_col: Color, border_col: Color, border_w: int, radius: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.border_color = border_col
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	return sb

class _RegionalTrailCanvas extends Control:
	var _pts: Array[Vector2] = []
	var _unlocked_max: int = 0
	var _era_cleared: bool = false
	var _offset: Vector2 = Vector2.ZERO
	var _pulse: float = 0.0

	func configure(pts: Array[Vector2], unlocked_max: int, era_cleared: bool, offset: Vector2) -> void:
		_pts = pts
		_unlocked_max = unlocked_max
		_era_cleared = era_cleared
		_offset = offset
		queue_redraw()

	func set_pulse(t: float) -> void:
		_pulse = t
		queue_redraw()

	func _draw() -> void:
		if _pts.size() < 2:
			return
		# Dark ink mist over locked locations
		for i in range(_pts.size()):
			var is_locked := (not _era_cleared) and (i > _unlocked_max)
			if is_locked:
				var c := _pts[i] + _offset
				draw_circle(c, 74.0, Color(0.05, 0.04, 0.03, 0.50))
				draw_circle(c, 46.0, Color(0.03, 0.02, 0.02, 0.42))

		# Dashed ink trail between stages 0->1->2->3
		for i in range(_pts.size() - 1):
			var a := _pts[i] + _offset
			var b := _pts[i + 1] + _offset
			var seg_unlocked := _era_cleared or (i < _unlocked_max)
			var col := Color(0.95, 0.78, 0.30, 0.88) if seg_unlocked else Color(0.24, 0.18, 0.12, 0.55)
			var width := 3.5 if seg_unlocked else 2.2
			var dist := a.distance_to(b)
			var dir := (b - a).normalized()
			var step := 18.0
			var dash := 10.0
			var phase := fmod(_pulse * 22.0, step) if seg_unlocked else 0.0
			var d := phase
			while d < dist:
				var p0 := a + dir * d
				var p1 := a + dir * minf(d + dash, dist)
				draw_line(p0, p1, col, width, true)
				d += step
