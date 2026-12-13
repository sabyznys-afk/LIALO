class_name GlobalCampaignAtlas2D
extends Control
## LIALO Visual Renaissance v0.5.1 — THE ANCIENT CHRONICLE ATLAS.
## Presents all 5 historical eras as an illuminated Renaissance papyrus manuscript
## journey through time (1250 BCE -> 44 BCE -> 1357 CE -> 1718 CE -> 1929 CE),
## connected by an illuminated golden chronology ribbon, astrolabe portals,
## animated chronos motes, bespoke 512x512 woodcut medallions, and smooth entry zoom.

const LialoTheme := preload("res://scripts/ui/lialo_theme.gd")
const LialoCatalog := preload("res://scripts/lialo_catalog.gd")
const CampaignEncounterAtlas := preload("res://scripts/campaign/campaign_encounter_atlas.gd")
const UiMotion := preload("res://scripts/ui/ui_motion.gd")
const LialoI18n := preload("res://scripts/core/lialo_i18n.gd")
const LialoIcons := preload("res://scripts/ui/lialo_icons.gd")
const Toon := preload("res://scripts/toon_style.gd")

signal era_selected(era_id: String)
signal era_enter_requested(era_id: String)
signal back_to_lobby_requested()
signal deck_requested()
signal shop_requested()
signal codex_requested()

const TEX_PAPYRUS_PATH := "res://assets/maps/chronicle_atlas_papyrus.png"
const TEX_PAPYRUS_FALLBACK := "res://assets/map/map_ground.png"

const ERA_SPECS := [
	{
		"id": "antika", "act": "I", "year": "c. 1250 BCE",
		"title_en": "Ancient Egypt & Greece", "title_cs": "Starověký Egypt a Řecko",
		"sub_en": "Nile Sanctums • Alexandria", "sub_cs": "Nilské svatyně • Alexandrie",
		"desc_en": "Cross Nubian temples, Karnak ledgers, and the Lighthouse of Pharos to shatter Pharaoh Ramesses's Scarab Seal.",
		"desc_cs": "Projdi núbijské chrámy, karnacké síně a alexandrijský Maják ke Zlaté pečeti Ramesse II.",
		"uv": Vector2(0.14, 0.56), "accent": Color(0.96, 0.76, 0.28),
		"medallion_path": "res://assets/maps/era_medallion_antika.png",
		"tex_path": "res://assets/maps/region_antika.png",
	},
	{
		"id": "rim", "act": "II", "year": "c. 44 BCE",
		"title_en": "Imperial Rome", "title_cs": "Římská říše",
		"sub_en": "Bosporus • Londinium • Roma", "sub_cs": "Bospor • Londinium • Řím",
		"desc_en": "Outmaneuver Bosporus customs, arena champions, and the Testudo shield wall before confronting Caesar.",
		"desc_cs": "Překonej celnice Bosporu, gladiátorskou arénu a římskou hradbu před samotným Caesarem.",
		"uv": Vector2(0.32, 0.36), "accent": Color(0.88, 0.34, 0.28),
		"medallion_path": "res://assets/maps/era_medallion_rim.png",
		"tex_path": "res://assets/maps/region_rim.png",
	},
	{
		"id": "stredovek", "act": "III", "year": "c. 1357 CE",
		"title_en": "Medieval Bohemia & Europe", "title_cs": "Středověká Evropa a Čechy",
		"sub_en": "Paris • Venice • Kutná Hora • Prague", "sub_cs": "Paříž • Benátky • Kutná Hora • Praha",
		"desc_en": "Ride the Crown Road past tourney pavilions and Karlštejn scaffolding into King Charles IV's silver vault.",
		"desc_cs": "Vydej se po Královské cestě přes Benátky a Karlštejn až do mincovní komory Karla IV.",
		"uv": Vector2(0.50, 0.58), "accent": Color(0.92, 0.72, 0.30),
		"medallion_path": "res://assets/maps/era_medallion_stredovek.png",
		"tex_path": "res://assets/maps/region_stredovek.png",
	},
	{
		"id": "objavy", "act": "IV", "year": "c. 1718 CE",
		"title_en": "Age of Piracy & Caribbean", "title_cs": "Věk pirátů a Karibiku",
		"sub_en": "Nassau • Tortuga • Port Royal", "sub_cs": "Nassau • Tortuga • Port Royal",
		"desc_en": "Sail hurricane reefs, smugglers' coves, and Royal Navy broadsides to challenge Pirate Queen Anne Bonny.",
		"desc_cs": "Propluj korálovými útesy, pirátskými zátokami a salvami flotily až k Anne Bonny.",
		"uv": Vector2(0.68, 0.36), "accent": Color(0.32, 0.74, 0.82),
		"medallion_path": "res://assets/maps/era_medallion_objavy.png",
		"tex_path": "res://assets/maps/region_objavy.png",
	},
	{
		"id": "prohibicia", "act": "V", "year": "c. 1929 CE",
		"title_en": "1920s Prohibition America", "title_cs": "Prohibice USA (1929)",
		"sub_en": "Brooklyn • Chicago • Alcatraz • Palm Island", "sub_cs": "Brooklyn • Chicago • Alcatraz • Palm Island",
		"desc_en": "Run midnight speakeasies, Outfit ledgers, and The Rock's lockdown to break Al Capone's Fifth Seal.",
		"desc_cs": "Proklouzni nočními bary, chicagským syndikátem a Alcatrazem k Páté pečeti Al Capona.",
		"uv": Vector2(0.86, 0.56), "accent": Color(0.76, 0.56, 0.86),
		"medallion_path": "res://assets/maps/era_medallion_prohibicia.png",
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
var _era_focus_blend: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]
var _entering_era_id: String = ""
var _entry_bloom_alpha: float = 0.0
var _entry_tween: Tween = null
var _dust_seeds: Array[Dictionary] = []

var _map_canvas: Control
var _parchment_tex_rect: TextureRect
var _parchment_tex: Texture2D = null
var _bloom_rect: ColorRect
var _era_btns: Array[Button] = []
var _era_thumb_cache: Dictionary = {}
var _lock_icon_tex: Texture2D = null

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
	_init_dust_motes()
	_preload_era_thumbs()
	_build_ui()


func _init_dust_motes() -> void:
	_dust_seeds.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1357
	for i in range(26):
		_dust_seeds.append({
			"u": rng.randf_range(0.06, 0.94),
			"v": rng.randf_range(0.14, 0.80),
			"spd": rng.randf_range(0.015, 0.042),
			"phase": rng.randf_range(0.0, TAU),
			"rad": rng.randf_range(1.4, 3.2),
		})


func _preload_era_thumbs() -> void:
	_parchment_tex = Toon.tex(TEX_PAPYRUS_PATH)
	if _parchment_tex == null:
		_parchment_tex = Toon.tex(TEX_PAPYRUS_FALLBACK)
	_lock_icon_tex = LialoIcons.get_icon("lock")
	for sp in ERA_SPECS:
		var mp := str(sp.get("medallion_path", ""))
		var tp := str(sp.get("tex_path", ""))
		var tex := Toon.tex(mp)
		if tex == null:
			tex = Toon.tex(tp)
		if tex != null:
			_era_thumb_cache[str(sp["id"])] = tex


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.08, 0.06, 0.04, 1.0)
	add_child(bg)

	_parchment_tex_rect = TextureRect.new()
	_parchment_tex_rect.name = "ChroniclePapyrusBackdrop"
	_parchment_tex_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_parchment_tex_rect.offset_left = -36.0
	_parchment_tex_rect.offset_top = -24.0
	_parchment_tex_rect.offset_right = 36.0
	_parchment_tex_rect.offset_bottom = 24.0
	_parchment_tex_rect.texture = _parchment_tex
	_parchment_tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_parchment_tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_parchment_tex_rect.modulate = Color(0.98, 0.94, 0.86, 1.0)
	_parchment_tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_parchment_tex_rect)

	var warm_wash := ColorRect.new()
	warm_wash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	warm_wash.color = Color(0.14, 0.09, 0.04, 0.14)
	warm_wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(warm_wash)

	_map_canvas = Control.new()
	_map_canvas.name = "AtlasArtCanvas"
	_map_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_map_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map_canvas.draw.connect(_draw_atlas_canvas)
	add_child(_map_canvas)

	# Interactive Era Medallion Hitboxes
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
			if _entering_era_id != "":
				return
			_hovered_idx = cap_i
			_focus_era(cap_i, false)
		)
		btn.mouse_exited.connect(func() -> void:
			if _hovered_idx == cap_i:
				_hovered_idx = -1
		)
		btn.pressed.connect(func() -> void:
			if _entering_era_id != "":
				return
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
	top_bar.offset_left = 22.0; top_bar.offset_top = 14.0
	top_bar.offset_right = -22.0; top_bar.offset_bottom = 60.0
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

	# Bottom-Center Era Chronicle Dossier Card
	_dossier_panel = PanelContainer.new()
	_dossier_panel.name = "AtlasEraDossier"
	_dossier_panel.anchor_left = 0.5; _dossier_panel.anchor_right = 0.5
	_dossier_panel.anchor_top = 1.0; _dossier_panel.anchor_bottom = 1.0
	_dossier_panel.offset_left = -380.0; _dossier_panel.offset_right = 380.0
	_dossier_panel.offset_top = -176.0; _dossier_panel.offset_bottom = -12.0
	_dossier_panel.add_theme_stylebox_override("panel", LialoTheme.make_panel_style(LialoTheme.BG_WALNUT_DEEP, LialoTheme.BORDER_GOLD, 3, 14, 20, 12))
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

	# Golden transition bloom overlay (used on smooth era entry)
	_bloom_rect = ColorRect.new()
	_bloom_rect.name = "EraEntryBloom"
	_bloom_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bloom_rect.color = Color(0.95, 0.82, 0.45, 0.0)
	_bloom_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bloom_rect.visible = false
	add_child(_bloom_rect)


func open_atlas(prof: Dictionary, lang: String = "en", preferred_era_idx: int = -1) -> void:
	_prof = prof
	_lang = lang
	_entering_era_id = ""
	_entry_bloom_alpha = 0.0
	if _entry_tween != null and _entry_tween.is_valid():
		_entry_tween.kill()
	if is_instance_valid(_bloom_rect):
		_bloom_rect.visible = false
	if preferred_era_idx >= 0:
		_selected_idx = clampi(preferred_era_idx, 0, ERA_SPECS.size() - 1)
	else:
		_selected_idx = 0
		var ec: Dictionary = _prof.get("era_cleared", {}) if _prof.get("era_cleared", {}) is Dictionary else {}
		for i in range(ERA_SPECS.size()):
			var eid := str(ERA_SPECS[i]["id"])
			if LialoCatalog.is_era_unlocked(_prof, eid) and not bool(ec.get(eid, false)):
				_selected_idx = i
				break
	for i in range(_era_focus_blend.size()):
		_era_focus_blend[i] = 1.0 if i == _selected_idx else 0.0
	_refresh_labels()
	_focus_era(_selected_idx, false)
	visible = true
	if is_instance_valid(_dossier_panel):
		UiMotion.open_panel(self, _dossier_panel)
	if is_instance_valid(_map_canvas):
		_map_canvas.queue_redraw()


func _refresh_labels() -> void:
	_lobby_btn.text = LialoI18n.tr_text("← LOBBY", "← MENU", _lang)
	_top_title_lbl.text = LialoI18n.tr_text("CHRONICLE OF THE FIVE SEALS — PAPYRUS ATLAS", "KRONIKA PĚTI PEČETÍ — PAPYROVÝ ATLAS", _lang)
	_deck_btn.text = LialoI18n.tr_text("DECK", "BALÍČEK", _lang)
	_shop_btn.text = LialoI18n.tr_text("SHOP", "OBCHOD", _lang)
	_codex_btn.text = LialoI18n.tr_text("CODEX", "KODEX", _lang)
	_hint_footer_lbl.text = LialoI18n.tr_text("Select an Epoch Seal (or [←/→] + [ENTER]) to journey across centuries", "Vyber pečeť epochy (nebo [←/→] + [ENTER]) pro cestu staletími", _lang)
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
	_cam_pan_target = Vector2(0.5 - uv.x, 0.48 - uv.y) * Vector2(44.0, 24.0)
	_cam_zoom_target = 1.03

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
		_dossier_progress_lbl.text = LialoI18n.tr_text("SEALED — Clear prior Era Boss", "ZAPEČETĚNO — Poraž bosse předchozí éry", _lang)
		_dossier_progress_lbl.add_theme_color_override("font_color", Color(0.90, 0.56, 0.44))

	_enter_era_btn.disabled = not unlocked
	_enter_era_btn.text = LialoI18n.tr_text("ENTER ERA ›", "VSTOUPIT DO ÉRY ›", _lang) if unlocked else LialoI18n.tr_text("SEALED", "ZAMČENO", _lang)
	if emit_sig:
		era_selected.emit(eid)
		if is_instance_valid(_dossier_panel):
			UiMotion.pulse_callout(_dossier_panel, Color(1.06, 1.03, 0.95), 1.015)
	if is_instance_valid(_map_canvas):
		_map_canvas.queue_redraw()


func _try_enter_selected_era() -> void:
	if _entering_era_id != "":
		return
	var sp: Dictionary = ERA_SPECS[_selected_idx]
	var eid := str(sp["id"])
	if not LialoCatalog.is_era_unlocked(_prof, eid):
		return
	var is_hl := (DisplayServer.get_name() == "headless") or ("--script" in OS.get_cmdline_args())
	if UiMotion.is_reduced_motion() or is_hl:
		era_enter_requested.emit(eid)
		return
	_entering_era_id = eid
	var uv: Vector2 = sp["uv"]
	_cam_pan_target = Vector2(0.5 - uv.x, 0.48 - uv.y) * Vector2(180.0, 96.0)
	_cam_zoom_target = 1.24
	if is_instance_valid(_bloom_rect):
		_bloom_rect.visible = true
		_bloom_rect.color.a = 0.0
	if _entry_tween != null and _entry_tween.is_valid():
		_entry_tween.kill()
	_entry_tween = create_tween()
	_entry_tween.tween_property(self, "_entry_bloom_alpha", 0.55, 0.30).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_entry_tween.tween_callback(func() -> void:
		var target_eid := _entering_era_id
		_entering_era_id = ""
		_entry_bloom_alpha = 0.0
		_cam_zoom_target = 1.03
		if is_instance_valid(_bloom_rect):
			_bloom_rect.visible = false
		era_enter_requested.emit(target_eid)
	)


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
		for i in range(_era_focus_blend.size()):
			_era_focus_blend[i] = 1.0 if (i == _selected_idx or i == _hovered_idx) else 0.0
	else:
		_cam_pan = _cam_pan.lerp(_cam_pan_target, clampf(delta * 5.2, 0.0, 1.0))
		_cam_zoom = lerpf(_cam_zoom, _cam_zoom_target, clampf(delta * 4.5, 0.0, 1.0))
		for i in range(_era_focus_blend.size()):
			var target_b := 1.0 if (i == _selected_idx or i == _hovered_idx) else 0.0
			_era_focus_blend[i] = lerpf(_era_focus_blend[i], target_b, clampf(delta * 8.0, 0.0, 1.0))

	if is_instance_valid(_bloom_rect) and _bloom_rect.visible:
		_bloom_rect.color.a = _entry_bloom_alpha
	if is_instance_valid(_parchment_tex_rect):
		_parchment_tex_rect.offset_left = -36.0 + _cam_pan.x * 0.42
		_parchment_tex_rect.offset_right = 36.0 + _cam_pan.x * 0.42
		_parchment_tex_rect.offset_top = -24.0 + _cam_pan.y * 0.42
		_parchment_tex_rect.offset_bottom = 24.0 + _cam_pan.y * 0.42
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
		btn.position = pt - Vector2(76.0, 76.0)
		btn.size = Vector2(152.0, 152.0)


func _era_screen_pt(idx: int, sz: Vector2) -> Vector2:
	var uv: Vector2 = ERA_SPECS[idx]["uv"]
	var center := sz * Vector2(0.5, 0.46)
	var raw := Vector2(lerpf(sz.x * 0.14, sz.x * 0.86, (uv.x - 0.14) / 0.72), (0.14 + uv.y * 0.56) * sz.y)
	return center + (raw - center) * _cam_zoom + _cam_pan * 0.55


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_LEFT or event.keycode == KEY_A or event.is_action_pressed("ui_left"):
			_focus_era((_selected_idx + ERA_SPECS.size() - 1) % ERA_SPECS.size(), true)
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_RIGHT or event.keycode == KEY_D or event.is_action_pressed("ui_right"):
			_focus_era((_selected_idx + 1) % ERA_SPECS.size(), true)
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_ENTER or event.keycode == KEY_SPACE or event.is_action_pressed("ui_accept"):
			_try_enter_selected_era()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_ESCAPE or event.is_action_pressed("ui_cancel"):
			back_to_lobby_requested.emit()
			get_viewport().set_input_as_handled()


func _draw_atlas_canvas() -> void:
	var sz := _map_canvas.size
	if sz.x < 120.0 or sz.y < 120.0:
		return
	var ink := Color(0.071, 0.051, 0.031, 0.88)
	var ink_soft := Color(0.24, 0.16, 0.08, 0.24)
	var gold := Color(0.84, 0.66, 0.28, 0.92)
	var gold_bright := Color(1.0, 0.86, 0.42, 0.96)
	var font_disp := LialoTheme.display_font()
	var font_body := LialoTheme.body_font()

	# Illuminated manuscript double border & subtle astronomical meridian arcs (not terrain grid)
	_map_canvas.draw_rect(Rect2(14.0, 70.0, sz.x - 28.0, sz.y - 84.0), ink, false, 2.2)
	_map_canvas.draw_rect(Rect2(20.0, 76.0, sz.x - 40.0, sz.y - 96.0), gold, false, 1.3)
	var center_celestial := sz * Vector2(0.5, 0.44) + _cam_pan * 0.28
	_map_canvas.draw_arc(center_celestial, minf(sz.x, sz.y) * 0.34, 0.0, TAU, 72, Color(0.78, 0.58, 0.22, 0.16), 1.4, true)
	_map_canvas.draw_arc(center_celestial, minf(sz.x, sz.y) * 0.43, 0.0, TAU, 84, Color(0.18, 0.12, 0.06, 0.12), 1.0, true)

	# Ambient drifting golden chronos parchment dust motes
	if not UiMotion.is_reduced_motion():
		for ds in _dust_seeds:
			var mu := fmod(float(ds["u"]) + _anim_t * float(ds["spd"]), 1.0)
			var mv := float(ds["v"]) + sin(_anim_t * 0.7 + float(ds["phase"])) * 0.018
			var mpos := Vector2(mu * sz.x, mv * sz.y)
			var ma := 0.22 + 0.18 * sin(_anim_t * 1.6 + float(ds["phase"]))
			_map_canvas.draw_circle(mpos, float(ds["rad"]) * 1.8, Color(0.96, 0.78, 0.34, ma * 0.35))
			_map_canvas.draw_circle(mpos, float(ds["rad"]), Color(1.0, 0.90, 0.56, ma))

	# Compute 5 Era Medallion screen points
	var pts: Array[Vector2] = []
	for i in range(ERA_SPECS.size()):
		pts.append(_era_screen_pt(i, sz))

	var ec: Dictionary = _prof.get("era_cleared", {}) if _prof.get("era_cleared", {}) is Dictionary else {}
	var highest_unlocked := 0
	for i in range(ERA_SPECS.size()):
		if LialoCatalog.is_era_unlocked(_prof, str(ERA_SPECS[i]["id"])):
			highest_unlocked = i

	# Illuminated Golden Chronology Ribbon connecting Era I -> II -> III -> IV -> V through time
	for seg in range(pts.size() - 1):
		var a := pts[seg]
		var b := pts[seg + 1]
		var arc_off := Vector2(0.0, -48.0 if seg % 2 == 0 else 48.0)
		var mid := (a + b) * 0.5 + arc_off
		var seg_unl := (seg < highest_unlocked)
		var steps := 26
		for st in range(steps):
			var t0 := float(st) / float(steps)
			var t1 := float(st + 1) / float(steps)
			var p0 := _quad_bezier(a, mid, b, t0)
			var p1 := _quad_bezier(a, mid, b, t1)
			var tan_v := (p1 - p0).normalized()
			var perp := Vector2(-tan_v.y, tan_v.x)
			if seg_unl:
				# Outer ink contour + golden illuminated ribbon + inner filigree ticks
				_map_canvas.draw_line(p0, p1, ink, 7.6, true)
				_map_canvas.draw_line(p0, p1, Color(0.68, 0.48, 0.16, 0.94), 4.8, true)
				_map_canvas.draw_line(p0 + perp * 1.1, p1 + perp * 1.1, gold_bright, 1.8, true)
				if st % 3 == 1:
					_map_canvas.draw_line(p0 - perp * 5.0, p0 + perp * 5.0, Color(0.14, 0.09, 0.05, 0.65), 1.2, true)
			else:
				if st % 2 == 0:
					_map_canvas.draw_line(p0, p1, ink_soft, 2.6, true)
					_map_canvas.draw_line(p0 + perp * 2.5, p1 + perp * 2.5, Color(0.62, 0.48, 0.24, 0.26), 1.0, true)

		# Midpoint Chronos Hourglass / Temporal Portal emblem between historical centuries
		var portal_pt := _quad_bezier(a, mid, b, 0.5)
		_draw_chronos_portal(portal_pt, seg_unl, seg)

	# Traveling illuminated golden chronos sparks gliding forward through unlocked centuries
	if highest_unlocked > 0 and not UiMotion.is_reduced_motion():
		for k in range(3):
			var seg_f := fmod(_anim_t * 0.34 + float(k) * (float(highest_unlocked) / 3.0), float(highest_unlocked))
			var si := clampi(int(floor(seg_f)), 0, highest_unlocked - 1)
			var frac := seg_f - float(si)
			var sa := pts[si]
			var sb := pts[si + 1]
			var smid := (sa + sb) * 0.5 + Vector2(0.0, -48.0 if si % 2 == 0 else 48.0)
			var cpos := _quad_bezier(sa, smid, sb, frac)
			_map_canvas.draw_circle(cpos, 10.0, Color(1.0, 0.82, 0.32, 0.26))
			_map_canvas.draw_circle(cpos, 4.6, Color(1.0, 0.92, 0.56, 0.96))
			_map_canvas.draw_arc(cpos, 6.8, 0.0, TAU, 18, ink, 1.4, true)

	# Draw the 5 Bespoke Illustrated Era Medallions
	for i in range(ERA_SPECS.size()):
		var sp: Dictionary = ERA_SPECS[i]
		var eid := str(sp["id"])
		var pt := pts[i]
		var unlocked := LialoCatalog.is_era_unlocked(_prof, eid)
		var cleared := bool(ec.get(eid, false))
		var done_cnt := CampaignEncounterAtlas.get_era_completion_count(_prof, eid)
		var is_sel := (i == _selected_idx)
		var focus_b := _era_focus_blend[i]
		var col: Color = sp["accent"]
		var rad := lerpf(54.0, 65.0, focus_b)

		# Rotating astronomical astrolabe halo behind selected / active era
		if focus_b > 0.05 or cleared:
			var rot := 0.0 if UiMotion.is_reduced_motion() else _anim_t * (0.28 if is_sel else 0.12)
			var halo_r := rad + 13.0 + (2.5 * sin(_anim_t * 3.0) if (is_sel and not UiMotion.is_reduced_motion()) else 0.0)
			var h_col := Color(1.0, 0.84, 0.34, 0.68 * maxf(focus_b, 0.45))
			_map_canvas.draw_arc(pt, halo_r, 0.0, TAU, 56, h_col, 2.2, true)
			_map_canvas.draw_arc(pt, halo_r + 7.0, 0.0, TAU, 56, Color(col.r, col.g, col.b, 0.32 * focus_b), 1.4, true)
			for tk in range(12):
				var ta := rot + float(tk) * TAU / 12.0
				var p_in := pt + Vector2.from_angle(ta) * (halo_r - 3.0)
				var p_out := pt + Vector2.from_angle(ta) * (halo_r + (7.0 if tk % 3 == 0 else 4.0))
				_map_canvas.draw_line(p_in, p_out, h_col, 1.8 if tk % 3 == 0 else 1.1, true)

		# Drop shadow + carved walnut bezel backing
		_map_canvas.draw_circle(pt + Vector2(4.0, 7.0), rad + 4.0, Color(0.05, 0.03, 0.02, 0.42))
		_map_canvas.draw_circle(pt, rad + 3.5, ink)
		_map_canvas.draw_circle(pt, rad + 1.0, Color(0.14, 0.10, 0.07, 0.98))

		# Circular bespoke 512x512 illustration texture
		var tex: Texture2D = _era_thumb_cache.get(eid, null)
		if tex != null:
			var img_sz := rad * 1.98
			var rect := Rect2(pt - Vector2(img_sz * 0.5, img_sz * 0.5), Vector2(img_sz, img_sz))
			var tint := Color.WHITE if unlocked else Color(0.58, 0.52, 0.44, 0.72)
			_map_canvas.draw_texture_rect(tex, rect, false, tint)

		# Illuminated gold/bronze outer bezel ring
		var rim_col := gold_bright if (is_sel or cleared) else (col.lerp(gold, 0.45) if unlocked else Color(0.46, 0.38, 0.28))
		_map_canvas.draw_arc(pt, rad + 1.5, 0.0, TAU, 56, rim_col, 3.2 if is_sel else 2.2, true)

		# Dignified antique wax-seal lock clasp on locked eras (never flat cloud blocks!)
		if not unlocked:
			_map_canvas.draw_circle(pt, rad * 0.96, Color(0.12, 0.09, 0.06, 0.34))
			var seal_pos := pt + Vector2(0.0, rad * 0.04)
			_map_canvas.draw_circle(seal_pos + Vector2(2.0, 3.0), 21.0, Color(0.04, 0.02, 0.01, 0.55))
			_map_canvas.draw_circle(seal_pos, 20.0, Color(0.50, 0.15, 0.12, 0.94))
			_map_canvas.draw_arc(seal_pos, 20.0, 0.0, TAU, 24, ink, 2.0, true)
			_map_canvas.draw_arc(seal_pos, 15.5, 0.0, TAU, 24, gold, 1.3, true)
			if _lock_icon_tex != null:
				_map_canvas.draw_texture_rect(_lock_icon_tex, Rect2(seal_pos - Vector2(10.0, 10.0), Vector2(20.0, 20.0)), false, Color(0.98, 0.88, 0.58))

		# Completed Era golden laurel crown accent
		if cleared:
			var star_pt := pt + Vector2(0.0, -rad - 26.0)
			_map_canvas.draw_circle(star_pt, 11.0, Color(0.12, 0.09, 0.05, 0.92))
			_map_canvas.draw_arc(star_pt, 11.0, 0.0, TAU, 20, gold_bright, 1.8, true)
			if font_body:
				_map_canvas.draw_string(font_body, star_pt + Vector2(-8.0, 5.0), "★", HORIZONTAL_ALIGNMENT_CENTER, 16.0, 14, gold_bright)

		# Epoch Date & Progress Pill above Medallion
		var st_txt := "%s • 10/10" % str(sp["year"]) if cleared else ("%s • %d/10" % [str(sp["year"]), done_cnt] if unlocked else str(sp["year"]))
		var b_w := 124.0
		var b_rect := Rect2(pt + Vector2(-b_w * 0.5, -rad - 24.0), Vector2(b_w, 21.0))
		_map_canvas.draw_rect(b_rect, Color(0.11, 0.08, 0.05, 0.94), true)
		_map_canvas.draw_rect(b_rect, rim_col, false, 1.5)
		if font_body:
			_map_canvas.draw_string(font_body, Vector2(b_rect.position.x + 4.0, b_rect.position.y + 15.0), st_txt, HORIZONTAL_ALIGNMENT_CENTER, b_w - 8.0, 11, gold_bright if cleared else Color(0.95, 0.90, 0.78))

		# Illuminated Scroll Nameplate Ribbon beneath Medallion
		var label_txt := "%s. %s" % [str(sp["act"]), LialoI18n.tr_field(sp, "title_en", "title_cs", _lang)]
		var r_w := 214.0
		var ribbon_rect := Rect2(pt + Vector2(-r_w * 0.5, rad + 10.0), Vector2(r_w, 28.0))
		_map_canvas.draw_rect(Rect2(ribbon_rect.position + Vector2(2.0, 3.0), ribbon_rect.size), Color(0.04, 0.03, 0.02, 0.45), true)
		_map_canvas.draw_rect(ribbon_rect, Color(0.10, 0.07, 0.05, 0.95), true)
		_map_canvas.draw_rect(ribbon_rect, rim_col, false, 1.8)
		if font_disp:
			_map_canvas.draw_string(font_disp, Vector2(ribbon_rect.position.x + 6.0, ribbon_rect.position.y + 19.0), label_txt, HORIZONTAL_ALIGNMENT_CENTER, r_w - 12.0, 12, Color(0.99, 0.91, 0.66) if unlocked else Color(0.72, 0.65, 0.54))


func _draw_chronos_portal(center: Vector2, unlocked: bool, seg_idx: int) -> void:
	var ink := Color(0.071, 0.051, 0.031, 0.88)
	var ring_col := Color(0.96, 0.78, 0.30, 0.94) if unlocked else Color(0.42, 0.34, 0.24, 0.62)
	var fill_col := Color(0.16, 0.11, 0.06, 0.94) if unlocked else Color(0.14, 0.11, 0.08, 0.72)
	var pulse := 1.0 if (not unlocked or UiMotion.is_reduced_motion()) else (1.0 + 0.08 * sin(_anim_t * 2.8 + float(seg_idx)))
	var rad := 12.0 * pulse
	_map_canvas.draw_circle(center, rad, fill_col)
	_map_canvas.draw_arc(center, rad, 0.0, TAU, 20, ring_col, 1.8, true)
	# Small engraved hourglass silhouette inside the temporal portal medallion
	var hg := 5.2
	var top_tri := PackedVector2Array([center + Vector2(-hg * 0.75, -hg), center + Vector2(hg * 0.75, -hg), center])
	var bot_tri := PackedVector2Array([center + Vector2(-hg * 0.75, hg), center + Vector2(hg * 0.75, hg), center])
	var sand_col := Color(0.98, 0.84, 0.36, 0.92) if unlocked else Color(0.56, 0.48, 0.36, 0.75)
	_map_canvas.draw_colored_polygon(top_tri, sand_col)
	_map_canvas.draw_colored_polygon(bot_tri, sand_col)
	_map_canvas.draw_line(center + Vector2(-hg, -hg), center + Vector2(hg, -hg), ink, 1.3)
	_map_canvas.draw_line(center + Vector2(-hg, hg), center + Vector2(hg, hg), ink, 1.3)


static func _quad_bezier(a: Vector2, c: Vector2, b: Vector2, t: float) -> Vector2:
	var u := 1.0 - t
	return u * u * a + 2.0 * u * t * c + t * t * b
