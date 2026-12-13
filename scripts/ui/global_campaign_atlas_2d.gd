class_name GlobalCampaignAtlas2D
extends Control
## LIALO Visual Renaissance — Global 2D Animated Historical Atlas.
## Displays all 5 historical eras as one cohesive illustrated Renaissance woodcut chronicle,
## connecting Ancient Egypt -> Imperial Rome -> Medieval Bohemia -> Age of Piracy -> 1920s Prohibition
## with smooth pan/zoom camera transitions, animated routes, completion seals, and keyboard/controller navigation.

const LialoTheme := preload("res://scripts/ui/lialo_theme.gd")
const LialoCatalog := preload("res://scripts/lialo_catalog.gd")
const CampaignEncounterAtlas := preload("res://scripts/campaign/campaign_encounter_atlas.gd")
const UiMotion := preload("res://scripts/ui/ui_motion.gd")
const LialoI18n := preload("res://scripts/core/lialo_i18n.gd")

signal era_selected(era_id: String)
signal era_enter_requested(era_id: String)
signal back_to_lobby_requested()
signal deck_requested()
signal shop_requested()
signal codex_requested()

const TEX_PARCHMENT := preload("res://assets/map/map_ground.png")
const TEX_CLOUD := preload("res://assets/map/woodcut_storm_cloud.png")

const ERA_SPECS := [
	{
		"id": "antika", "act": "I", "year": "c. 1250 BCE",
		"title_en": "Ancient Egypt & Greece", "title_cs": "Starověký Egypt a Řecko",
		"sub_en": "Nile Sanctums • Alexandria", "sub_cs": "Nilské svatyně • Alexandrie",
		"desc_en": "Cross Nubian temples, Karnak ledgers, and the Lighthouse of Pharos to shatter Pharaoh Ramesses's Scarab Seal.",
		"desc_cs": "Projdi núbijské chrámy, karnacké síně a alexandrijský Maják ke Zlaté pečeti Ramesse II.",
		"uv": Vector2(0.16, 0.62), "accent": Color(0.96, 0.76, 0.28),
		"tex_path": "res://assets/maps/region_antika.png",
	},
	{
		"id": "rim", "act": "II", "year": "c. 44 BCE",
		"title_en": "Imperial Rome", "title_cs": "Římská říše",
		"sub_en": "Bosporus • Londinium • Roma", "sub_cs": "Bospor • Londinium • Řím",
		"desc_en": "Outmaneuver Bosporus customs, arena champions, and the Testudo shield wall before confronting Caesar.",
		"desc_cs": "Překonej celnice Bosporu, gladiátorskou arénu a římskou hradbu před samotným Caesarem.",
		"uv": Vector2(0.33, 0.36), "accent": Color(0.88, 0.34, 0.28),
		"tex_path": "res://assets/maps/region_rim.png",
	},
	{
		"id": "stredovek", "act": "III", "year": "c. 1357 CE",
		"title_en": "Medieval Bohemia & Europe", "title_cs": "Středověká Evropa a Čechy",
		"sub_en": "Paris • Venice • Kutná Hora • Prague", "sub_cs": "Paříž • Benátky • Kutná Hora • Praha",
		"desc_en": "Ride the Crown Road past tourney pavilions and Karlštejn scaffolding into King Charles IV's silver vault.",
		"desc_cs": "Vydej se po Královské cestě přes Benátky a Karlštejn až do mincovní komory Karla IV.",
		"uv": Vector2(0.51, 0.58), "accent": Color(0.92, 0.72, 0.30),
		"tex_path": "res://assets/maps/region_stredovek.png",
	},
	{
		"id": "objavy", "act": "IV", "year": "c. 1718 CE",
		"title_en": "Age of Piracy & Caribbean", "title_cs": "Věk pirátů a Karibiku",
		"sub_en": "Nassau • Tortuga • Port Royal", "sub_cs": "Nassau • Tortuga • Port Royal",
		"desc_en": "Sail hurricane reefs, smugglers' coves, and Royal Navy broadsides to challenge Pirate Queen Anne Bonny.",
		"desc_cs": "Propluj korálovými útesy, pirátskými zátokami a salvami flotily až k Anne Bonny.",
		"uv": Vector2(0.68, 0.34), "accent": Color(0.32, 0.74, 0.82),
		"tex_path": "res://assets/maps/region_objavy.png",
	},
	{
		"id": "prohibicia", "act": "V", "year": "c. 1929 CE",
		"title_en": "1920s Prohibition America", "title_cs": "Prohibice USA (1929)",
		"sub_en": "Brooklyn • Chicago • Alcatraz • Palm Island", "sub_cs": "Brooklyn • Chicago • Alcatraz • Palm Island",
		"desc_en": "Run midnight speakeasies, Outfit ledgers, and The Rock's lockdown to break Al Capone's Fifth Seal.",
		"desc_cs": "Proklouzni nočními bary, chicagským syndikátem a Alcatrazem k Páté pečeti Al Capona.",
		"uv": Vector2(0.84, 0.60), "accent": Color(0.76, 0.56, 0.86),
		"tex_path": "res://assets/maps/region_prohibicia.png",
	},
]

var _lang: String = "en"
var _prof: Dictionary = {}
var _selected_idx: int = 0
var _hovered_idx: int = -1
var _anim_t: float = 0.0
var _cam_pan: Vector2 = Vector2.ZERO
var _cam_pan_target: Vector2 = Vector2.ZERO
var _cam_zoom: float = 1.0
var _cam_zoom_target: float = 1.0

var _map_canvas: Control
var _parchment_tex_rect: TextureRect
var _era_btns: Array[Button] = []
var _era_thumb_cache: Dictionary = {}

var _top_title_lbl: Label
var _gold_seals_lbl: Label
var _lobby_btn: Button
var _deck_btn: Button
var _shop_btn: Button
var _codex_btn: Button

var _dossier_panel: PanelContainer
var _dossier_act_lbl: Label
var _dossier_title_lbl: Label
var _dossier_progress_lbl: Label
var _dossier_desc_lbl: Label
var _enter_era_btn: Button
var _hint_footer_lbl: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_preload_era_thumbs()
	_build_ui()


func _preload_era_thumbs() -> void:
	for sp in ERA_SPECS:
		var tp := str(sp["tex_path"])
		if ResourceLoader.exists(tp):
			_era_thumb_cache[str(sp["id"])] = load(tp) as Texture2D


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.11, 0.08, 0.05, 1.0)
	add_child(bg)

	_parchment_tex_rect = TextureRect.new()
	_parchment_tex_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_parchment_tex_rect.offset_left = -28.0
	_parchment_tex_rect.offset_top = -22.0
	_parchment_tex_rect.offset_right = 28.0
	_parchment_tex_rect.offset_bottom = 22.0
	_parchment_tex_rect.texture = TEX_PARCHMENT
	_parchment_tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_parchment_tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_parchment_tex_rect.modulate = Color(0.96, 0.90, 0.78, 0.96)
	_parchment_tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_parchment_tex_rect)

	var sepia_tint := ColorRect.new()
	sepia_tint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sepia_tint.color = Color(0.18, 0.11, 0.05, 0.22)
	sepia_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sepia_tint)

	_map_canvas = Control.new()
	_map_canvas.name = "AtlasArtCanvas"
	_map_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_map_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map_canvas.draw.connect(_draw_atlas_canvas)
	add_child(_map_canvas)

	# Interactive Medallion Buttons
	for i in range(ERA_SPECS.size()):
		var cap_i := i
		var btn := Button.new()
		btn.name = "AtlasEraPin_%s" % str(ERA_SPECS[i]["id"])
		btn.flat = true
		btn.focus_mode = Control.FOCUS_ALL
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
		btn.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
		btn.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
		btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		btn.mouse_entered.connect(func() -> void:
			_hovered_idx = cap_i
			_focus_era(cap_i, false)
		)
		btn.mouse_exited.connect(func() -> void:
			if _hovered_idx == cap_i:
				_hovered_idx = -1
		)
		btn.pressed.connect(func() -> void:
			var was_sel := (_selected_idx == cap_i)
			_focus_era(cap_i, true)
			if was_sel:
				_try_enter_selected_era()
		)
		add_child(btn)
		_era_btns.append(btn)

	# Top Bar
	var top_bar := HBoxContainer.new()
	top_bar.anchor_left = 0.0; top_bar.anchor_right = 1.0
	top_bar.anchor_top = 0.0; top_bar.anchor_bottom = 0.0
	top_bar.offset_left = 22.0; top_bar.offset_top = 16.0
	top_bar.offset_right = -22.0; top_bar.offset_bottom = 62.0
	top_bar.add_theme_constant_override("separation", 12)
	add_child(top_bar)

	_lobby_btn = Button.new()
	_lobby_btn.custom_minimum_size = Vector2(138, 42)
	LialoTheme.apply_button(_lobby_btn, LialoTheme.BORDER_BRONZE, true, 14, 8)
	_lobby_btn.pressed.connect(func() -> void: back_to_lobby_requested.emit())
	top_bar.add_child(_lobby_btn)
	UiMotion.attach_hover_lift(_lobby_btn)

	var title_box := PanelContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.add_theme_stylebox_override("panel", LialoTheme.make_panel_style(LialoTheme.BG_WALNUT, LialoTheme.BORDER_GOLD, 2, 10, 14, 6))
	title_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_child(title_box)

	_top_title_lbl = Label.new()
	_top_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_top_title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	LialoTheme.apply_label(_top_title_lbl, 20, LialoTheme.TEXT_GOLD, true, 2)
	title_box.add_child(_top_title_lbl)

	var pill := PanelContainer.new()
	pill.add_theme_stylebox_override("panel", LialoTheme.make_panel_style(LialoTheme.BG_WALNUT, LialoTheme.BORDER_GOLD, 2, 10, 14, 6))
	top_bar.add_child(pill)
	_gold_seals_lbl = Label.new()
	_gold_seals_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_gold_seals_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	LialoTheme.apply_label(_gold_seals_lbl, 14, LialoTheme.TEXT_GOLD, true, 2)
	pill.add_child(_gold_seals_lbl)

	_deck_btn = Button.new()
	_deck_btn.custom_minimum_size = Vector2(96, 42)
	LialoTheme.apply_button(_deck_btn, LialoTheme.BORDER_GOLD, true, 14, 8)
	_deck_btn.pressed.connect(func() -> void: deck_requested.emit())
	top_bar.add_child(_deck_btn)
	UiMotion.attach_hover_lift(_deck_btn)

	_shop_btn = Button.new()
	_shop_btn.custom_minimum_size = Vector2(96, 42)
	LialoTheme.apply_button(_shop_btn, LialoTheme.BORDER_GOLD_BRIGHT, true, 14, 8)
	_shop_btn.pressed.connect(func() -> void: shop_requested.emit())
	top_bar.add_child(_shop_btn)
	UiMotion.attach_hover_lift(_shop_btn)

	_codex_btn = Button.new()
	_codex_btn.custom_minimum_size = Vector2(104, 42)
	LialoTheme.apply_button(_codex_btn, LialoTheme.BORDER_BRONZE, true, 14, 8)
	_codex_btn.pressed.connect(func() -> void: codex_requested.emit())
	top_bar.add_child(_codex_btn)
	UiMotion.attach_hover_lift(_codex_btn)

	# Bottom-Center / Right Era Dossier Card
	_dossier_panel = PanelContainer.new()
	_dossier_panel.name = "AtlasEraDossier"
	_dossier_panel.anchor_left = 0.5; _dossier_panel.anchor_right = 0.5
	_dossier_panel.anchor_top = 1.0; _dossier_panel.anchor_bottom = 1.0
	_dossier_panel.offset_left = -360.0; _dossier_panel.offset_right = 360.0
	_dossier_panel.offset_top = -170.0; _dossier_panel.offset_bottom = -18.0
	_dossier_panel.add_theme_stylebox_override("panel", LialoTheme.make_panel_style(LialoTheme.BG_WALNUT_DEEP, LialoTheme.BORDER_GOLD, 3, 14, 20, 14))
	add_child(_dossier_panel)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 18)
	_dossier_panel.add_child(hb)

	var info_vb := VBoxContainer.new()
	info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_vb.add_theme_constant_override("separation", 4)
	hb.add_child(info_vb)

	var hdr_hb := HBoxContainer.new()
	hdr_hb.add_theme_constant_override("separation", 10)
	info_vb.add_child(hdr_hb)

	_dossier_act_lbl = Label.new()
	LialoTheme.apply_label(_dossier_act_lbl, 13, Color(0.95, 0.78, 0.34), true, 2)
	hdr_hb.add_child(_dossier_act_lbl)

	_dossier_progress_lbl = Label.new()
	LialoTheme.apply_label(_dossier_progress_lbl, 13, Color(0.56, 0.92, 0.68), true, 2)
	hdr_hb.add_child(_dossier_progress_lbl)

	_dossier_title_lbl = Label.new()
	LialoTheme.apply_label(_dossier_title_lbl, 22, LialoTheme.TEXT_IVORY, true, 2)
	info_vb.add_child(_dossier_title_lbl)

	_dossier_desc_lbl = Label.new()
	_dossier_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	LialoTheme.apply_label(_dossier_desc_lbl, 13, Color(0.88, 0.83, 0.72), false, 1)
	info_vb.add_child(_dossier_desc_lbl)

	_hint_footer_lbl = Label.new()
	LialoTheme.apply_label(_hint_footer_lbl, 11, Color(0.76, 0.68, 0.54), false, 1)
	info_vb.add_child(_hint_footer_lbl)

	var cta_vb := VBoxContainer.new()
	cta_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_child(cta_vb)

	_enter_era_btn = Button.new()
	_enter_era_btn.custom_minimum_size = Vector2(204, 58)
	LialoTheme.apply_button(_enter_era_btn, LialoTheme.BORDER_GOLD_BRIGHT, true, 16, 10)
	_enter_era_btn.pressed.connect(_try_enter_selected_era)
	cta_vb.add_child(_enter_era_btn)
	UiMotion.attach_hover_lift(_enter_era_btn)


func open_atlas(prof: Dictionary, lang: String = "en", preferred_era_idx: int = -1) -> void:
	_prof = prof
	_lang = lang
	if preferred_era_idx >= 0:
		_selected_idx = clampi(preferred_era_idx, 0, ERA_SPECS.size() - 1)
	else:
		# Auto-focus highest unlocked un-cleared era
		_selected_idx = 0
		var ec: Dictionary = _prof.get("era_cleared", {}) if _prof.get("era_cleared", {}) is Dictionary else {}
		for i in range(ERA_SPECS.size()):
			var eid := str(ERA_SPECS[i]["id"])
			if LialoCatalog.is_era_unlocked(_prof, eid) and not bool(ec.get(eid, false)):
				_selected_idx = i
				break
	_refresh_labels()
	_focus_era(_selected_idx, false)
	visible = true
	if is_instance_valid(_map_canvas):
		_map_canvas.queue_redraw()


func _refresh_labels() -> void:
	_lobby_btn.text = LialoI18n.tr_text("← LOBBY", "← MENU", _lang)
	_top_title_lbl.text = LialoI18n.tr_text("CHRONICLE OF THE FIVE SEALS — WORLD ATLAS", "KRONIKA PĚTI PEČETÍ — SVĚTOVÝ ATLAS", _lang)
	_deck_btn.text = LialoI18n.tr_text("DECK", "BALÍČEK", _lang)
	_shop_btn.text = LialoI18n.tr_text("SHOP", "OBCHOD", _lang)
	_codex_btn.text = LialoI18n.tr_text("CODEX", "KODEX", _lang)
	_hint_footer_lbl.text = LialoI18n.tr_text("Click a Region Seal (or [←/→] + [ENTER]) to travel through history", "Klikni na pečeť éry (nebo [←/→] + [ENTER]) pro cestu dějinami", _lang)
	var total_done := 0
	var seals := 0
	var ec: Dictionary = _prof.get("era_cleared", {}) if _prof.get("era_cleared", {}) is Dictionary else {}
	for sp in ERA_SPECS:
		var eid := str(sp["id"])
		total_done += CampaignEncounterAtlas.get_era_completion_count(_prof, eid)
		if bool(ec.get(eid, false)):
			seals += 1
	var gold := int(_prof.get("gold", 0))
	_gold_seals_lbl.text = LialoI18n.tr_text("%d Fl  •  %d/5 Seals  •  %d/50", "%d Fl  •  %d/5 Pečetí  •  %d/50", _lang) % [gold, seals, total_done]


func _focus_era(idx: int, emit_sig: bool) -> void:
	_selected_idx = clampi(idx, 0, ERA_SPECS.size() - 1)
	var sp: Dictionary = ERA_SPECS[_selected_idx]
	var eid := str(sp["id"])
	var uv: Vector2 = sp["uv"]
	_cam_pan_target = Vector2(0.5 - uv.x, 0.52 - uv.y) * Vector2(46.0, 26.0)
	_cam_zoom_target = 1.035

	var unlocked := LialoCatalog.is_era_unlocked(_prof, eid)
	var ec: Dictionary = _prof.get("era_cleared", {}) if _prof.get("era_cleared", {}) is Dictionary else {}
	var cleared := bool(ec.get(eid, false))
	var done_cnt := CampaignEncounterAtlas.get_era_completion_count(_prof, eid)

	_dossier_act_lbl.text = LialoI18n.tr_text("ACT %s • %s", "AKT %s • %s", _lang) % [str(sp["act"]), str(sp["year"])]
	_dossier_title_lbl.text = LialoI18n.tr_field(sp, "title_en", "title_cs", _lang)
	_dossier_desc_lbl.text = LialoI18n.tr_field(sp, "desc_en", "desc_cs", _lang)
	if cleared:
		_dossier_progress_lbl.text = LialoI18n.tr_text("★ SEAL BROKEN (10/10)", "★ PEČEŤ ZLOMENA (10/10)", _lang)
		_dossier_progress_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.34))
	elif unlocked:
		_dossier_progress_lbl.text = LialoI18n.tr_text("● UNLOCKED (%d/10 Encounters)", "● ODEMČENO (%d/10 Střetnutí)", _lang) % done_cnt
		_dossier_progress_lbl.add_theme_color_override("font_color", Color(0.56, 0.92, 0.68))
	else:
		_dossier_progress_lbl.text = LialoI18n.tr_text("🔒 SEALED — Clear prior Era Boss", "🔒 ZAPEČETĚNO — Poraž bosse předchozí éry", _lang)
		_dossier_progress_lbl.add_theme_color_override("font_color", Color(0.90, 0.56, 0.44))

	_enter_era_btn.disabled = not unlocked
	_enter_era_btn.text = LialoI18n.tr_text("ENTER ERA ›", "VSTOUPIT DO ÉRY ›", _lang) if unlocked else LialoI18n.tr_text("SEALED", "ZAMČENO", _lang)
	if emit_sig:
		era_selected.emit(eid)
	if is_instance_valid(_map_canvas):
		_map_canvas.queue_redraw()


func _try_enter_selected_era() -> void:
	var eid := str(ERA_SPECS[_selected_idx]["id"])
	if LialoCatalog.is_era_unlocked(_prof, eid):
		era_enter_requested.emit(eid)


func select_era(era_id: String) -> void:
	for i in range(ERA_SPECS.size()):
		if str(ERA_SPECS[i]["id"]) == era_id:
			_focus_era(i, false)
			return


func get_selected_era_id() -> String:
	return str(ERA_SPECS[_selected_idx]["id"])


func _process(delta: float) -> void:
	if not visible:
		return
	var mscale := UiMotion.motion_scale()
	_anim_t += delta * mscale
	if UiMotion.is_reduced_motion():
		_cam_pan = _cam_pan_target
		_cam_zoom = 1.0
	else:
		_cam_pan = _cam_pan.lerp(_cam_pan_target, clampf(delta * 5.0, 0.0, 1.0))
		_cam_zoom = lerpf(_cam_zoom, _cam_zoom_target, clampf(delta * 4.0, 0.0, 1.0))
	if is_instance_valid(_parchment_tex_rect):
		_parchment_tex_rect.offset_left = -28.0 + _cam_pan.x * 0.45
		_parchment_tex_rect.offset_right = 28.0 + _cam_pan.x * 0.45
		_parchment_tex_rect.offset_top = -22.0 + _cam_pan.y * 0.45
		_parchment_tex_rect.offset_bottom = 22.0 + _cam_pan.y * 0.45
	_sync_button_rects()
	if is_instance_valid(_map_canvas):
		_map_canvas.queue_redraw()


func _sync_button_rects() -> void:
	var sz := size
	if sz.x < 100.0 or sz.y < 100.0:
		return
	for i in range(_era_btns.size()):
		var pt := _era_screen_pt(i, sz)
		var btn := _era_btns[i]
		btn.position = pt - Vector2(68.0, 68.0)
		btn.size = Vector2(136.0, 136.0)


func _era_screen_pt(idx: int, sz: Vector2) -> Vector2:
	var uv: Vector2 = ERA_SPECS[idx]["uv"]
	var center := sz * Vector2(0.5, 0.48)
	var raw := Vector2(uv.x * sz.x, (0.14 + uv.y * 0.62) * sz.y)
	return center + (raw - center) * _cam_zoom + _cam_pan * 0.55


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_LEFT or event.keycode == KEY_A:
			_focus_era((_selected_idx + ERA_SPECS.size() - 1) % ERA_SPECS.size(), true)
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_RIGHT or event.keycode == KEY_D:
			_focus_era((_selected_idx + 1) % ERA_SPECS.size(), true)
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_ENTER or event.keycode == KEY_SPACE:
			_try_enter_selected_era()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_ESCAPE:
			back_to_lobby_requested.emit()
			get_viewport().set_input_as_handled()


func _draw_atlas_canvas() -> void:
	var sz := _map_canvas.size
	if sz.x < 120.0 or sz.y < 120.0:
		return
	var ink := Color(0.071, 0.051, 0.031, 0.85)
	var ink_soft := Color(0.18, 0.12, 0.07, 0.34)
	var gold := Color(0.84, 0.66, 0.28, 0.90)

	# Double-ruled antique cartographic folio border + faint latitude rhumb grid
	_map_canvas.draw_rect(Rect2(14.0, 74.0, sz.x - 28.0, sz.y - 90.0), ink, false, 2.4)
	_map_canvas.draw_rect(Rect2(20.0, 80.0, sz.x - 40.0, sz.y - 102.0), gold, false, 1.3)
	for gx in range(1, 6):
		var px := lerpf(24.0, sz.x - 24.0, float(gx) / 6.0)
		_map_canvas.draw_line(Vector2(px, 82.0), Vector2(px, sz.y - 24.0), Color(0.12, 0.08, 0.04, 0.08), 1.0)
	for gy in range(1, 4):
		var py := lerpf(82.0, sz.y - 24.0, float(gy) / 4.0)
		_map_canvas.draw_line(Vector2(24.0, py), Vector2(sz.x - 24.0, py), Color(0.12, 0.08, 0.04, 0.08), 1.0)

	# Decorative compass rose in bottom-left atlas margin
	_draw_compass_rose(Vector2(88.0, sz.y - 118.0), 42.0)

	# Curved historical journey routes connecting Era 0 -> 1 -> 2 -> 3 -> 4
	var pts: Array[Vector2] = []
	for i in range(ERA_SPECS.size()):
		pts.append(_era_screen_pt(i, sz))

	var ec: Dictionary = _prof.get("era_cleared", {}) if _prof.get("era_cleared", {}) is Dictionary else {}
	var highest_unlocked := 0
	for i in range(ERA_SPECS.size()):
		if LialoCatalog.is_era_unlocked(_prof, str(ERA_SPECS[i]["id"])):
			highest_unlocked = i

	for seg in range(pts.size() - 1):
		var a := pts[seg]
		var b := pts[seg + 1]
		var mid := (a + b) * 0.5 + Vector2(0.0, -34.0 if seg % 2 == 0 else 34.0)
		var seg_unl := (seg < highest_unlocked)
		var steps := 18
		for st in range(steps):
			var t0 := float(st) / float(steps)
			var t1 := float(st + 1) / float(steps)
			var p0 := _quad_bezier(a, mid, b, t0)
			var p1 := _quad_bezier(a, mid, b, t1)
			if seg_unl:
				_map_canvas.draw_line(p0, p1, Color(0.12, 0.08, 0.04, 0.80), 4.2, true)
				if st % 2 == 0:
					_map_canvas.draw_line(p0, p1, Color(0.92, 0.72, 0.26, 0.92), 2.2, true)
			else:
				if st % 2 == 0:
					_map_canvas.draw_line(p0, p1, ink_soft, 2.0, true)

	# Traveling brass courier seal gliding along unlocked chronicle route
	if highest_unlocked > 0 and not UiMotion.is_reduced_motion():
		var seg_f := fmod(_anim_t * 0.35, float(highest_unlocked))
		var si := clampi(int(floor(seg_f)), 0, highest_unlocked - 1)
		var frac := seg_f - float(si)
		var sa := pts[si]
		var sb := pts[si + 1]
		var smid := (sa + sb) * 0.5 + Vector2(0.0, -34.0 if si % 2 == 0 else 34.0)
		var cpos := _quad_bezier(sa, smid, sb, frac)
		_map_canvas.draw_circle(cpos, 8.5, Color(1.0, 0.80, 0.28, 0.32))
		_map_canvas.draw_circle(cpos, 4.4, Color(0.98, 0.86, 0.38, 0.96))
		_map_canvas.draw_arc(cpos, 6.4, 0.0, TAU, 16, ink, 1.5, true)

	# Draw the 5 Illustrated Era Medallions
	var font_disp := LialoTheme.display_font()
	var font_body := LialoTheme.body_font()
	for i in range(ERA_SPECS.size()):
		var sp: Dictionary = ERA_SPECS[i]
		var eid := str(sp["id"])
		var pt := pts[i]
		var unlocked := LialoCatalog.is_era_unlocked(_prof, eid)
		var cleared := bool(ec.get(eid, false))
		var done_cnt := CampaignEncounterAtlas.get_era_completion_count(_prof, eid)
		var is_sel := (i == _selected_idx)
		var is_hov := (i == _hovered_idx)
		var col: Color = sp["accent"]
		var rad := 56.0 if (is_sel or is_hov) else 49.0

		# Outer pulsing halo on selected/active medallion
		if is_sel:
			var pulse := 1.0 + 0.08 * sin(_anim_t * 3.5)
			_map_canvas.draw_arc(pt, (rad + 10.0) * pulse, 0.0, TAU, 44, Color(1.0, 0.84, 0.34, 0.62), 2.5, true)
			_map_canvas.draw_arc(pt, rad + 16.0, 0.0, TAU, 44, Color(col.r, col.g, col.b, 0.35), 1.6, true)

		# Shadow + walnut medallion backing
		_map_canvas.draw_circle(pt + Vector2(3.0, 6.0), rad + 4.0, Color(0.05, 0.03, 0.02, 0.45))
		_map_canvas.draw_circle(pt, rad + 4.0, ink)
		_map_canvas.draw_circle(pt, rad + 1.5, Color(0.14, 0.10, 0.07, 0.96))

		# Regional miniature preview inset clipped in square + circular bezel
		var tex: Texture2D = _era_thumb_cache.get(eid, null)
		if tex != null:
			var inner_sz := rad * 1.48
			var rect := Rect2(pt - Vector2(inner_sz * 0.5, inner_sz * 0.5), Vector2(inner_sz, inner_sz))
			var tint := Color.WHITE if unlocked else Color(0.45, 0.40, 0.36, 0.72)
			_map_canvas.draw_texture_rect(tex, rect, false, tint)
			_map_canvas.draw_rect(rect, ink, false, 1.8)

		# Gold/bronze framing ring
		var rim_col := Color(1.0, 0.84, 0.32) if (is_sel or cleared) else (col if unlocked else Color(0.44, 0.38, 0.30))
		_map_canvas.draw_arc(pt, rad + 2.0, 0.0, TAU, 44, rim_col, 3.0 if is_sel else 2.2, true)

		# Locked woodcut storm cloud veil
		if not unlocked and TEX_CLOUD != null:
			var drift := sin(_anim_t * 0.8 + float(i)) * 3.5
			_map_canvas.draw_texture_rect(TEX_CLOUD, Rect2(pt + Vector2(-62.0 + drift, -44.0), Vector2(124.0, 88.0)), false, Color(0.92, 0.86, 0.76, 0.88))

		# Small parchment name ribbon beneath medallion
		var label_txt := "%s. %s" % [str(sp["act"]), LialoI18n.tr_field(sp, "title_en", "title_cs", _lang)]
		var ribbon_rect := Rect2(pt + Vector2(-92.0, rad + 8.0), Vector2(184.0, 26.0))
		_map_canvas.draw_rect(ribbon_rect, Color(0.10, 0.07, 0.05, 0.92), true)
		_map_canvas.draw_rect(ribbon_rect, rim_col, false, 1.6)
		if font_disp:
			_map_canvas.draw_string(font_disp, pt + Vector2(-86.0, rad + 25.0), label_txt, HORIZONTAL_ALIGNMENT_CENTER, 172.0, 12, Color(0.98, 0.90, 0.66) if unlocked else Color(0.70, 0.64, 0.54))

		# Completion pill badge above medallion (★ / X/10)
		var st_txt := "★ 10/10" if cleared else ("%d/10" % done_cnt if unlocked else "🔒")
		var b_rect := Rect2(pt + Vector2(-34.0, -rad - 18.0), Vector2(68.0, 20.0))
		_map_canvas.draw_rect(b_rect, Color(0.12, 0.09, 0.06, 0.94), true)
		_map_canvas.draw_rect(b_rect, rim_col, false, 1.4)
		if font_body:
			_map_canvas.draw_string(font_body, pt + Vector2(-32.0, -rad - 4.0), st_txt, HORIZONTAL_ALIGNMENT_CENTER, 64.0, 11, Color(1.0, 0.88, 0.36) if cleared else Color(0.92, 0.88, 0.76))


func _draw_compass_rose(center: Vector2, radius: float) -> void:
	var ink := Color(0.08, 0.05, 0.03, 0.86)
	var parchment := Color(0.92, 0.83, 0.62, 0.80)
	var gold := Color(0.88, 0.68, 0.24, 0.92)
	_map_canvas.draw_circle(center, radius + 3.0, Color(0.06, 0.04, 0.02, 0.30))
	_map_canvas.draw_arc(center, radius, 0.0, TAU, 40, ink, 2.0, true)
	_map_canvas.draw_arc(center, radius * 0.78, 0.0, TAU, 32, gold, 1.2, true)
	var rot := 0.0 if UiMotion.is_reduced_motion() else (_anim_t * 0.08 + sin(_anim_t * 0.55) * 0.05)
	for pt_i in range(8):
		var a := rot + float(pt_i) * TAU / 8.0
		var tip := center + Vector2.from_angle(a) * (radius * (0.94 if pt_i % 2 == 0 else 0.64))
		var left := center + Vector2.from_angle(a - 0.28) * (radius * 0.20)
		var right := center + Vector2.from_angle(a + 0.28) * (radius * 0.20)
		_map_canvas.draw_colored_polygon(PackedVector2Array([center, tip, left]), gold if pt_i == 0 else ink)
		_map_canvas.draw_colored_polygon(PackedVector2Array([center, tip, right]), parchment)


static func _quad_bezier(a: Vector2, c: Vector2, b: Vector2, t: float) -> Vector2:
	var u := 1.0 - t
	return u * u * a + 2.0 * u * t * c + t * t * b
