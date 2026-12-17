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

const TEX_WORLD_MAP_2D := "res://assets/maps/world_chronicle_map_2d.png"
const TEX_PAPYRUS_PATH := "res://assets/maps/chronicle_atlas_papyrus.png"
const TEX_PAPYRUS_FALLBACK := "res://assets/map/map_ground.png"

const ERA_SPECS := [
	{
		"id": "pravek_ua", "act": "0", "year": "c. 15,000 BCE",
		"title_en": "Prehistoric Ukraine", "title_cs": "Pravěk — Ukrajina",
		"sub_en": "Mammoth Steppe • Mezin", "sub_cs": "Mamutí step • Mezin",
		"desc_en": "Face tribal hunters and the Elder Bone-Carver across the frozen Mammoth Steppe to earn the first carved deck.",
		"desc_cs": "Postav se lovcům a stařešinovi řezbáři na zamrzlé mamutí stepi a získej první vyřezaný balíček.",
		"uv": Vector2(0.420, 0.240), "accent": Color(0.27, 0.78, 0.84),
		"medallion_path": "res://assets/maps/era_medallion_antika.png",
		"tex_path": "res://assets/maps/region_antika.png",
	},
	{
		"id": "antika", "act": "I", "year": "c. 1250 BCE",
		"title_en": "Ancient Egypt & Greece", "title_cs": "Starověký Egypt a Řecko",
		"sub_en": "Nile Sanctums • Alexandria", "sub_cs": "Nilské svatyně • Alexandrie",
		"desc_en": "Cross Nubian temples, Karnak ledgers, and the Lighthouse of Pharos to shatter Pharaoh Ramesses's Scarab Seal.",
		"desc_cs": "Projdi núbijské chrámy, karnacké síně a alexandrijský Maják ke Zlaté pečeti Ramesse II.",
		"uv": Vector2(0.155, 0.700), "accent": Color(0.96, 0.76, 0.28),
		"medallion_path": "res://assets/maps/era_medallion_antika.png",
		"tex_path": "res://assets/maps/region_antika.png",
	},
	{
		"id": "rim", "act": "II", "year": "c. 44 BCE",
		"title_en": "Imperial Rome", "title_cs": "Římská říše",
		"sub_en": "Bosporus • Londinium • Roma", "sub_cs": "Bospor • Londinium • Řím",
		"desc_en": "Outmaneuver Bosporus customs, arena champions, and the Testudo shield wall before confronting Caesar.",
		"desc_cs": "Překonej celnice Bosporu, gladiátorskou arénu a římskou hradbu před samotným Caesarem.",
		"uv": Vector2(0.265, 0.435), "accent": Color(0.88, 0.34, 0.28),
		"medallion_path": "res://assets/maps/era_medallion_rim.png",
		"tex_path": "res://assets/maps/region_rim.png",
	},
	{
		"id": "stredovek", "act": "III", "year": "c. 1357 CE",
		"title_en": "Medieval Bohemia & Europe", "title_cs": "Středověká Evropa a Čechy",
		"sub_en": "Paris • Venice • Kutná Hora • Prague", "sub_cs": "Paříž • Benátky • Kutná Hora • Praha",
		"desc_en": "Ride the Crown Road past tourney pavilions and Karlštejn scaffolding into King Charles IV's silver vault.",
		"desc_cs": "Vydej se po Královské cestě přes Benátky a Karlštejn až do mincovní komory Karla IV.",
		"uv": Vector2(0.490, 0.310), "accent": Color(0.92, 0.72, 0.30),
		"medallion_path": "res://assets/maps/era_medallion_stredovek.png",
		"tex_path": "res://assets/maps/region_stredovek.png",
	},
	{
		"id": "objavy", "act": "IV", "year": "c. 1718 CE",
		"title_en": "Age of Piracy & Caribbean", "title_cs": "Věk pirátů a Karibiku",
		"sub_en": "Nassau • Tortuga • Port Royal", "sub_cs": "Nassau • Tortuga • Port Royal",
		"desc_en": "Sail hurricane reefs, smugglers' coves, and Royal Navy broadsides to challenge Pirate Queen Anne Bonny.",
		"desc_cs": "Propluj korálovými útesy, pirátskými zátokami a salvami flotily až k Anne Bonny.",
		"uv": Vector2(0.795, 0.735), "accent": Color(0.32, 0.74, 0.82),
		"medallion_path": "res://assets/maps/era_medallion_objavy.png",
		"tex_path": "res://assets/maps/region_objavy.png",
	},
	{
		"id": "prohibicia", "act": "V", "year": "c. 1929 CE",
		"title_en": "1920s Prohibition America", "title_cs": "Prohibice USA (1929)",
		"sub_en": "Brooklyn • Chicago • Alcatraz • Palm Island", "sub_cs": "Brooklyn • Chicago • Alcatraz • Palm Island",
		"desc_en": "Run midnight speakeasies, Outfit ledgers, and The Rock's lockdown to break Al Capone's Fifth Seal.",
		"desc_cs": "Proklouzni nočními bary, chicagským syndikátem a Alcatrazem k Páté pečeti Al Capona.",
		"uv": Vector2(0.905, 0.440), "accent": Color(0.76, 0.56, 0.86),
		"medallion_path": "res://assets/maps/era_medallion_prohibicia.png",
		"tex_path": "res://assets/maps/region_prohibicia.png",
	},
]

const ROUTE_ARC_OFFSETS := [
	Vector2(34.0, -16.0),
	Vector2(-16.0, -24.0),
	Vector2(-38.0, 58.0),
	Vector2(48.0, 10.0),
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
	_parchment_tex = Toon.tex(TEX_WORLD_MAP_2D)
	if _parchment_tex != null:
		set_meta("parchment_source_path", TEX_WORLD_MAP_2D)
	if _parchment_tex == null:
		_parchment_tex = Toon.tex(TEX_PAPYRUS_PATH)
		if _parchment_tex != null:
			set_meta("parchment_source_path", TEX_PAPYRUS_PATH)
	if _parchment_tex == null:
		_parchment_tex = Toon.tex(TEX_PAPYRUS_FALLBACK)
	_lock_icon_tex = LialoIcons.get_icon("lock")
	for sp in get_active_era_specs():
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
	_parchment_tex_rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_parchment_tex_rect.modulate = Color(0.99, 0.96, 0.90, 1.0)
	_parchment_tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_parchment_tex_rect)

	var warm_wash := ColorRect.new()
	warm_wash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	warm_wash.color = Color(0.14, 0.09, 0.04, 0.06)
	warm_wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(warm_wash)

	_map_canvas = Control.new()
	_map_canvas.name = "AtlasArtCanvas"
	_map_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_map_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map_canvas.draw.connect(_draw_atlas_canvas)
	add_child(_map_canvas)

	# Interactive Era Medallion Hitboxes
	var active_specs := get_active_era_specs()
	for i in range(active_specs.size()):
		var cap_i := i
		var btn := Button.new()
		btn.name = "AtlasEraPin_%s" % str(active_specs[i]["id"])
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

	# Clean minimalist map UI: compact circular Deck icon (upper-right), tiny back arrow (upper-left)
	_lobby_btn = Button.new()
	_lobby_btn.name = "AtlasBackBtn"
	_lobby_btn.text = "‹"
	_lobby_btn.tooltip_text = "Lobby"
	_lobby_btn.focus_mode = Control.FOCUS_NONE
	_lobby_btn.anchor_left = 0.0; _lobby_btn.anchor_right = 0.0
	_lobby_btn.anchor_top = 0.0; _lobby_btn.anchor_bottom = 0.0
	_lobby_btn.offset_left = 14.0; _lobby_btn.offset_top = 14.0
	_lobby_btn.offset_right = 52.0; _lobby_btn.offset_bottom = 52.0
	var bk_sb := LialoTheme.make_panel_style(Color(0.09, 0.07, 0.05, 0.86), LialoTheme.BORDER_BRONZE, 2, 19, 0, 0)
	var bk_hv := bk_sb.duplicate() as StyleBoxFlat
	bk_hv.bg_color = Color(0.16, 0.12, 0.08, 0.94)
	bk_hv.border_color = LialoTheme.BORDER_GOLD
	_lobby_btn.add_theme_stylebox_override("normal", bk_sb)
	_lobby_btn.add_theme_stylebox_override("hover", bk_hv)
	_lobby_btn.add_theme_stylebox_override("pressed", bk_hv)
	_lobby_btn.add_theme_font_size_override("font_size", 22)
	_lobby_btn.pressed.connect(func() -> void: back_to_lobby_requested.emit())
	add_child(_lobby_btn)
	UiMotion.attach_hover_lift(_lobby_btn)

	# Keep hidden references intact so localization/refresh helpers stay null-safe
	var top_bar := HBoxContainer.new()
	top_bar.visible = false
	add_child(top_bar)

	var title_box := PanelContainer.new()
	title_box.visible = false
	top_bar.add_child(title_box)

	_top_title_lbl = Label.new()
	_top_title_lbl.visible = false
	title_box.add_child(_top_title_lbl)

	var pill := PanelContainer.new()
	pill.visible = false
	top_bar.add_child(pill)
	_gold_seals_lbl = Label.new()
	_gold_seals_lbl.visible = false
	pill.add_child(_gold_seals_lbl)

	_deck_btn = Button.new()
	_deck_btn.name = "AtlasCompactDeckBtn"
	_deck_btn.text = ""
	_deck_btn.tooltip_text = "Deck"
	_deck_btn.focus_mode = Control.FOCUS_NONE
	_deck_btn.anchor_left = 1.0; _deck_btn.anchor_right = 1.0
	_deck_btn.anchor_top = 0.0; _deck_btn.anchor_bottom = 0.0
	_deck_btn.offset_left = -60.0; _deck_btn.offset_top = 14.0
	_deck_btn.offset_right = -14.0; _deck_btn.offset_bottom = 60.0
	var dk_ic := LialoIcons.make_icon_rect("cards", 20, Color(0.98, 0.88, 0.56))
	dk_ic.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	dk_ic.offset_left = -10; dk_ic.offset_top = -10
	dk_ic.offset_right = 10; dk_ic.offset_bottom = 10
	dk_ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_deck_btn.add_child(dk_ic)
	var dk_sb := LialoTheme.make_panel_style(Color(0.09, 0.07, 0.05, 0.90), LialoTheme.BORDER_GOLD, 2, 23, 0, 0)
	var dk_hv := dk_sb.duplicate() as StyleBoxFlat
	dk_hv.bg_color = Color(0.18, 0.135, 0.085, 0.96)
	dk_hv.border_color = LialoTheme.BORDER_GOLD_BRIGHT
	_deck_btn.add_theme_stylebox_override("normal", dk_sb)
	_deck_btn.add_theme_stylebox_override("hover", dk_hv)
	_deck_btn.add_theme_stylebox_override("pressed", dk_hv)
	_deck_btn.pressed.connect(func() -> void: deck_requested.emit())
	add_child(_deck_btn)
	UiMotion.attach_hover_lift(_deck_btn)

	_shop_btn = Button.new()
	_shop_btn.visible = false
	_shop_btn.pressed.connect(func() -> void: shop_requested.emit())
	top_bar.add_child(_shop_btn)

	_codex_btn = Button.new()
	_codex_btn.visible = false
	_codex_btn.pressed.connect(func() -> void: codex_requested.emit())
	top_bar.add_child(_codex_btn)

	# Compact floating selection pill (bottom-center, minimal map footprint)
	_dossier_panel = PanelContainer.new()
	_dossier_panel.name = "AtlasEraDossier"
	_dossier_panel.anchor_left = 0.5; _dossier_panel.anchor_right = 0.5
	_dossier_panel.anchor_top = 1.0; _dossier_panel.anchor_bottom = 1.0
	_dossier_panel.offset_left = -190.0; _dossier_panel.offset_right = 190.0
	_dossier_panel.offset_top = -74.0; _dossier_panel.offset_bottom = -20.0
	_dossier_panel.custom_minimum_size = Vector2(380, 54)
	_dossier_panel.add_theme_stylebox_override("panel", LialoTheme.make_panel_style(Color(0.08, 0.06, 0.04, 0.90), LialoTheme.BORDER_GOLD, 2, 27, 18, 6))
	add_child(_dossier_panel)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 14)
	_dossier_panel.add_child(hb)

	var info_vb := VBoxContainer.new()
	info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	info_vb.add_theme_constant_override("separation", 2)
	hb.add_child(info_vb)

	var hdr_hb := HBoxContainer.new()
	hdr_hb.add_theme_constant_override("separation", 10)
	info_vb.add_child(hdr_hb)

	_dossier_act_lbl = Label.new()
	LialoTheme.apply_label(_dossier_act_lbl, 12, Color(0.95, 0.78, 0.34), true, 2)
	hdr_hb.add_child(_dossier_act_lbl)

	_dossier_progress_lbl = Label.new()
	LialoTheme.apply_label(_dossier_progress_lbl, 12, Color(0.56, 0.92, 0.68), true, 2)
	hdr_hb.add_child(_dossier_progress_lbl)

	_dossier_title_lbl = Label.new()
	LialoTheme.apply_label(_dossier_title_lbl, 19, LialoTheme.TEXT_IVORY, true, 2)
	info_vb.add_child(_dossier_title_lbl)

	_dossier_desc_lbl = Label.new()
	_dossier_desc_lbl.visible = false
	info_vb.add_child(_dossier_desc_lbl)

	_hint_footer_lbl = Label.new()
	_hint_footer_lbl.visible = false
	info_vb.add_child(_hint_footer_lbl)

	var cta_vb := VBoxContainer.new()
	cta_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_child(cta_vb)

	_enter_era_btn = Button.new()
	_enter_era_btn.custom_minimum_size = Vector2(124, 36)
	LialoTheme.apply_button(_enter_era_btn, LialoTheme.BORDER_GOLD_BRIGHT, true, 13, 18)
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
	var active_specs := get_active_era_specs()
	if preferred_era_idx >= 0:
		_selected_idx = clampi(preferred_era_idx, 0, active_specs.size() - 1)
	else:
		_selected_idx = 0
		var ec: Dictionary = _prof.get("era_cleared", {}) if _prof.get("era_cleared", {}) is Dictionary else {}
		for i in range(active_specs.size()):
			var eid := str(active_specs[i]["id"])
			if _is_era_unlocked_for_ui(_prof, eid) and not bool(ec.get(eid, false)):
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
	_lobby_btn.text = "‹"
	_lobby_btn.tooltip_text = LialoI18n.tr_text("Lobby", "Menu", _lang)
	_top_title_lbl.text = LialoI18n.tr_text("CHRONICLE OF THE FIVE SEALS — PAPYRUS ATLAS", "KRONIKA PĚTI PEČETÍ — PAPYROVÝ ATLAS", _lang)
	_deck_btn.text = ""
	_deck_btn.tooltip_text = LialoI18n.tr_text("Deck", "Balíček", _lang)
	_shop_btn.text = LialoI18n.tr_text("SHOP", "OBCHOD", _lang)
	_codex_btn.text = LialoI18n.tr_text("CODEX", "KODEX", _lang)
	_hint_footer_lbl.text = LialoI18n.tr_text("Select an Epoch Seal (or [←/→] + [ENTER]) to journey across centuries", "Vyber pečeť epochy (nebo [←/→] + [ENTER]) pro cestu staletími", _lang)
	var total_done := 0
	var seals := 0
	var ec: Dictionary = _prof.get("era_cleared", {}) if _prof.get("era_cleared", {}) is Dictionary else {}
	for sp in get_active_era_specs():
		var eid := str(sp["id"])
		total_done += CampaignEncounterAtlas.get_era_completion_count(_prof, eid)
		if bool(ec.get(eid, false)):
			seals += 1
	var gold := int(_prof.get("gold", 0))
	var active_cnt := get_active_era_specs().size()
	var total_enc := get_total_active_encounters()
	_gold_seals_lbl.text = LialoI18n.tr_text("%d Fl  •  %d/%d Seals  •  %d/%d", "%d Fl  •  %d/%d Pečetí  •  %d/%d", _lang) % [gold, seals, active_cnt, total_done, total_enc]


static func is_demo_order_active() -> bool:
	return true


static func get_active_era_specs() -> Array:
	if not is_demo_order_active():
		return ERA_SPECS
	var out: Array = []
	for demo_id in LialoCatalog.DEMO_CAMPAIGN_ORDER:
		for sp in ERA_SPECS:
			if str(sp["id"]) == demo_id:
				out.append(sp)
				break
	return out


static func get_total_active_encounters() -> int:
	var total := 0
	for sp in get_active_era_specs():
		total += CampaignEncounterAtlas.get_era_encounters(str(sp["id"])).size()
	return total


static func _is_era_unlocked_for_ui(prof: Dictionary, era_id: String) -> bool:
	if is_demo_order_active():
		if not (era_id in LialoCatalog.DEMO_CAMPAIGN_ORDER):
			return false
		return LialoCatalog.is_demo_era_unlocked(prof, era_id)
	return LialoCatalog.is_era_unlocked(prof, era_id)


func _focus_era(idx: int, emit_sig: bool) -> void:
	var active_specs := get_active_era_specs()
	_selected_idx = clampi(idx, 0, active_specs.size() - 1)
	var sp: Dictionary = active_specs[_selected_idx]
	var eid := str(sp["id"])
	var uv: Vector2 = sp["uv"]
	_cam_pan_target = Vector2(0.5 - uv.x, 0.5 - uv.y) * Vector2(26.0, 14.0)
	_cam_zoom_target = 1.0

	var unlocked := _is_era_unlocked_for_ui(_prof, eid)
	var ec: Dictionary = _prof.get("era_cleared", {}) if _prof.get("era_cleared", {}) is Dictionary else {}
	var cleared := bool(ec.get(eid, false))
	var done_cnt := CampaignEncounterAtlas.get_era_completion_count(_prof, eid)
	var total_cnt := maxi(1, CampaignEncounterAtlas.get_era_encounters(eid).size())

	_dossier_act_lbl.text = LialoI18n.tr_text("ACT %s • %s", "AKT %s • %s", _lang) % [str(sp["act"]), str(sp["year"])]
	_dossier_title_lbl.text = LialoI18n.tr_field(sp, "title_en", "title_cs", _lang)
	if cleared:
		_dossier_progress_lbl.text = "★ %d/%d" % [total_cnt, total_cnt]
		_dossier_progress_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.34))
	elif unlocked:
		_dossier_progress_lbl.text = "● %d/%d" % [done_cnt, total_cnt]
		_dossier_progress_lbl.add_theme_color_override("font_color", Color(0.56, 0.92, 0.68))
	else:
		_dossier_progress_lbl.text = LialoI18n.tr_text("LOCKED", "ZAMČENO", _lang)
		_dossier_progress_lbl.add_theme_color_override("font_color", Color(0.90, 0.56, 0.44))

	_enter_era_btn.disabled = not unlocked
	_enter_era_btn.text = LialoI18n.tr_text("ENTER ERA ›", "VSTOUPIT DO ÉRY ›", _lang) if unlocked else LialoI18n.tr_text("LOCKED", "ZAMČENO", _lang)
	if emit_sig:
		era_selected.emit(eid)
		if is_instance_valid(_dossier_panel):
			UiMotion.pulse_callout(_dossier_panel, Color(1.06, 1.03, 0.95), 1.015)
	if is_instance_valid(_map_canvas):
		_map_canvas.queue_redraw()


func _try_enter_selected_era() -> void:
	if _entering_era_id != "":
		return
	var active_specs := get_active_era_specs()
	var sp: Dictionary = active_specs[_selected_idx]
	var eid := str(sp["id"])
	if not _is_era_unlocked_for_ui(_prof, eid):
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
		_cam_zoom_target = 1.0
		if is_instance_valid(_bloom_rect):
			_bloom_rect.visible = false
		era_enter_requested.emit(target_eid)
	)


func select_era(era_id: String) -> void:
	var active_specs := get_active_era_specs()
	for i in range(active_specs.size()):
		if str(active_specs[i]["id"]) == era_id:
			_focus_era(i, false)
			return


func get_selected_era_id() -> String:
	var active_specs := get_active_era_specs()
	return str(active_specs[clampi(_selected_idx, 0, active_specs.size() - 1)]["id"])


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
		_parchment_tex_rect.pivot_offset = _parchment_tex_rect.size * 0.5
		_parchment_tex_rect.scale = Vector2.ONE * _cam_zoom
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
		btn.position = pt - Vector2(58.0, 38.0)
		btn.size = Vector2(116.0, 76.0)


func _get_map_draw_rect(sz: Vector2) -> Rect2:
	# [v0.5.3 Phase D] Exact STRETCH_KEEP_ASPECT_COVERED projection matching _parchment_tex_rect so pins lock onto landmarks across resolutions
	var r_sz := sz + Vector2(72.0, 48.0)
	var tex_sz := _parchment_tex.get_size() if _parchment_tex != null else Vector2(1920.0, 1080.0)
	if tex_sz.x <= 0.0 or tex_sz.y <= 0.0:
		tex_sz = Vector2(1920.0, 1080.0)
	var cover_scale := maxf(r_sz.x / tex_sz.x, r_sz.y / tex_sz.y)
	var base_drawn := tex_sz * cover_scale
	var base_origin := Vector2(-36.0, -24.0) + _cam_pan * 0.42 + (r_sz - base_drawn) * 0.5
	var pivot := Vector2(-36.0, -24.0) + _cam_pan * 0.42 + r_sz * 0.5
	var zoomed_origin := pivot + (base_origin - pivot) * _cam_zoom
	return Rect2(zoomed_origin, base_drawn * _cam_zoom)


func _era_screen_pt(idx: int, sz: Vector2) -> Vector2:
	var active_specs := get_active_era_specs()
	var uv: Vector2 = active_specs[clampi(idx, 0, active_specs.size() - 1)]["uv"]
	var mr := _get_map_draw_rect(sz)
	return mr.position + Vector2(mr.size.x * uv.x, mr.size.y * uv.y)


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var n_specs := get_active_era_specs().size()
		if event.keycode == KEY_LEFT or event.keycode == KEY_A or event.is_action_pressed("ui_left"):
			_focus_era((_selected_idx + n_specs - 1) % n_specs, true)
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_RIGHT or event.keycode == KEY_D or event.is_action_pressed("ui_right"):
			_focus_era((_selected_idx + 1) % n_specs, true)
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

	# Subtle outer parchment framing lines (keeps full geographic coastline completely visible)
	_map_canvas.draw_rect(Rect2(12.0, 66.0, sz.x - 24.0, sz.y - 78.0), Color(0.14, 0.09, 0.05, 0.45), false, 1.8)
	_map_canvas.draw_rect(Rect2(17.0, 71.0, sz.x - 34.0, sz.y - 88.0), Color(0.84, 0.66, 0.28, 0.42), false, 1.1)

	# Ambient drifting golden chronos parchment dust motes
	if not UiMotion.is_reduced_motion():
		for ds in _dust_seeds:
			var mu := fmod(float(ds["u"]) + _anim_t * float(ds["spd"]), 1.0)
			var mv := float(ds["v"]) + sin(_anim_t * 0.7 + float(ds["phase"])) * 0.018
			var mpos := Vector2(mu * sz.x, mv * sz.y)
			var ma := 0.18 + 0.14 * sin(_anim_t * 1.6 + float(ds["phase"]))
			_map_canvas.draw_circle(mpos, float(ds["rad"]) * 1.6, Color(0.96, 0.78, 0.34, ma * 0.30))
			_map_canvas.draw_circle(mpos, float(ds["rad"]) * 0.85, Color(1.0, 0.90, 0.56, ma))

	# Compute 5 Connected Geographic Era Landmark Screen Points
	var pts: Array[Vector2] = []
	var active_specs := get_active_era_specs()
	for i in range(active_specs.size()):
		pts.append(_era_screen_pt(i, sz))

	var ec: Dictionary = _prof.get("era_cleared", {}) if _prof.get("era_cleared", {}) is Dictionary else {}
	var highest_unlocked := 0
	for i in range(active_specs.size()):
		if _is_era_unlocked_for_ui(_prof, str(active_specs[i]["id"])):
			highest_unlocked = i

	# Illuminated Hand-Inked Chronological Expedition Route across Egypt -> Rome -> Bohemia -> Caribbean -> America
	for seg in range(pts.size() - 1):
		var a := pts[seg]
		var b := pts[seg + 1]
		var arc_off: Vector2 = ROUTE_ARC_OFFSETS[seg] if seg < ROUTE_ARC_OFFSETS.size() else Vector2(0.0, -32.0)
		var mid := (a + b) * 0.5 + arc_off
		var seg_unl := (seg < highest_unlocked)
		var steps := 28
		for st in range(steps):
			var t0 := float(st) / float(steps)
			var t1 := float(st + 1) / float(steps)
			var p0 := _quad_bezier(a, mid, b, t0)
			var p1 := _quad_bezier(a, mid, b, t1)
			var tan_v := (p1 - p0).normalized()
			var perp := Vector2(-tan_v.y, tan_v.x)
			if seg_unl:
				_map_canvas.draw_line(p0, p1, ink, 5.2, true)
				_map_canvas.draw_line(p0, p1, Color(0.76, 0.24, 0.14, 0.92), 3.0, true)
				_map_canvas.draw_line(p0 + perp * 0.7, p1 + perp * 0.7, gold_bright, 1.3, true)
				if st % 4 == 1:
					_map_canvas.draw_line(p0 - perp * 4.0, p0 + perp * 4.0, Color(0.14, 0.09, 0.05, 0.55), 1.0, true)
			else:
				if st % 2 == 0:
					_map_canvas.draw_line(p0, p1, Color(0.22, 0.14, 0.08, 0.44), 2.2, true)
					_map_canvas.draw_line(p0 + perp * 1.8, p1 + perp * 1.8, Color(0.72, 0.56, 0.26, 0.34), 1.0, true)

		var portal_pt := _quad_bezier(a, mid, b, 0.5)
		_draw_chronos_portal(portal_pt, seg_unl, seg)

	# Traveling illuminated golden expedition spark gliding along unlocked centuries
	if highest_unlocked > 0 and not UiMotion.is_reduced_motion():
		for k in range(3):
			var seg_f := fmod(_anim_t * 0.34 + float(k) * (float(highest_unlocked) / 3.0), float(highest_unlocked))
			var si := clampi(int(floor(seg_f)), 0, highest_unlocked - 1)
			var frac := seg_f - float(si)
			var sa := pts[si]
			var sb := pts[si + 1]
			var s_off: Vector2 = ROUTE_ARC_OFFSETS[si] if si < ROUTE_ARC_OFFSETS.size() else Vector2(0.0, -32.0)
			var smid := (sa + sb) * 0.5 + s_off
			var cpos := _quad_bezier(sa, smid, sb, frac)
			_map_canvas.draw_circle(cpos, 8.0, Color(1.0, 0.82, 0.32, 0.30))
			_map_canvas.draw_circle(cpos, 3.8, Color(1.0, 0.92, 0.56, 0.96))
			_map_canvas.draw_arc(cpos, 5.4, 0.0, TAU, 16, ink, 1.3, true)

	# Draw the 5 Flat 2D Cartographic Region Pins (never covering landforms with circular photos)
	for i in range(active_specs.size()):
		var sp: Dictionary = active_specs[i]
		var eid := str(sp["id"])
		var pt := pts[i]
		var unlocked := _is_era_unlocked_for_ui(_prof, eid)
		var cleared := bool(ec.get(eid, false))
		var done_cnt := CampaignEncounterAtlas.get_era_completion_count(_prof, eid)
		var is_sel := (i == _selected_idx)
		var focus_b := _era_focus_blend[i]
		var col: Color = sp["accent"]
		var rad := lerpf(16.0, 21.0, focus_b)

		# Subtle rotating compass focus ring around selected / hovered region pin
		if focus_b > 0.05 or cleared:
			var rot := 0.0 if UiMotion.is_reduced_motion() else _anim_t * (0.34 if is_sel else 0.14)
			var halo_r := rad + 7.5 + (2.0 * sin(_anim_t * 3.0) if (is_sel and not UiMotion.is_reduced_motion()) else 0.0)
			var h_col := Color(1.0, 0.84, 0.34, 0.78 * maxf(focus_b, 0.45))
			_map_canvas.draw_arc(pt, halo_r, 0.0, TAU, 40, h_col, 2.0, true)
			_map_canvas.draw_arc(pt, halo_r + 4.5, 0.0, TAU, 40, Color(col.r, col.g, col.b, 0.38 * focus_b), 1.2, true)
			for tk in range(8):
				var ta := rot + float(tk) * TAU / 8.0
				_map_canvas.draw_line(pt + Vector2.from_angle(ta) * (halo_r - 2.5), pt + Vector2.from_angle(ta) * (halo_r + (5.0 if tk % 2 == 0 else 3.0)), h_col, 1.5, true)

		# Flat illuminated wax/brass cartographer seal pin
		_map_canvas.draw_circle(pt + Vector2(2.0, 4.0), rad + 2.0, Color(0.04, 0.02, 0.01, 0.38))
		_map_canvas.draw_circle(pt, rad + 2.2, ink)
		var pin_fill := Color(0.18, 0.12, 0.07, 0.96) if unlocked else Color(0.32, 0.12, 0.10, 0.92)
		if cleared:
			pin_fill = Color(0.24, 0.16, 0.06, 0.98)
		_map_canvas.draw_circle(pt, rad, pin_fill)

		var rim_col := gold_bright if (is_sel or cleared) else (col.lerp(gold, 0.48) if unlocked else Color(0.56, 0.44, 0.32))
		_map_canvas.draw_arc(pt, rad, 0.0, TAU, 32, rim_col, 2.6 if is_sel else 1.8, true)
		_map_canvas.draw_arc(pt, rad - 3.5, 0.0, TAU, 28, Color(rim_col.r, rim_col.g, rim_col.b, 0.45), 1.0, true)

		if not unlocked and _lock_icon_tex != null:
			_map_canvas.draw_texture_rect(_lock_icon_tex, Rect2(pt - Vector2(8.0, 8.0), Vector2(16.0, 16.0)), false, Color(0.96, 0.84, 0.56))
		elif font_disp:
			var glyph := "★" if cleared else str(sp["act"])
			_map_canvas.draw_string(font_disp, pt + Vector2(-12.0, 5.5), glyph, HORIZONTAL_ALIGNMENT_CENTER, 24.0, 15, gold_bright if (cleared or is_sel) else Color(0.96, 0.90, 0.72))

		# Compact date & progress pill above pin
		var tot_cnt := maxi(1, CampaignEncounterAtlas.get_era_encounters(eid).size())
		var st_txt := "%s • %d/%d" % [str(sp["year"]), tot_cnt, tot_cnt] if cleared else ("%s • %d/%d" % [str(sp["year"]), done_cnt, tot_cnt] if unlocked else str(sp["year"]))
		var b_w := 106.0
		var b_rect := Rect2(pt + Vector2(-b_w * 0.5, -rad - 23.0), Vector2(b_w, 18.0))
		_map_canvas.draw_rect(b_rect, Color(0.11, 0.08, 0.05, 0.90), true)
		_map_canvas.draw_rect(b_rect, rim_col, false, 1.3)
		if font_body:
			_map_canvas.draw_string(font_body, Vector2(b_rect.position.x + 3.0, b_rect.position.y + 13.0), st_txt, HORIZONTAL_ALIGNMENT_CENTER, b_w - 6.0, 10, gold_bright if cleared else Color(0.95, 0.90, 0.78))

		# Compact parchment banner nameplate below pin
		var label_txt := "%s. %s" % [str(sp["act"]), LialoI18n.tr_field(sp, "title_en", "title_cs", _lang)]
		var r_w := 178.0
		var ribbon_rect := Rect2(pt + Vector2(-r_w * 0.5, rad + 7.0), Vector2(r_w, 22.0))
		_map_canvas.draw_rect(Rect2(ribbon_rect.position + Vector2(1.5, 2.5), ribbon_rect.size), Color(0.04, 0.03, 0.02, 0.36), true)
		_map_canvas.draw_rect(ribbon_rect, Color(0.10, 0.07, 0.05, 0.92), true)
		_map_canvas.draw_rect(ribbon_rect, rim_col, false, 1.5)
		if font_disp:
			_map_canvas.draw_string(font_disp, Vector2(ribbon_rect.position.x + 4.0, ribbon_rect.position.y + 15.0), label_txt, HORIZONTAL_ALIGNMENT_CENTER, r_w - 8.0, 11, Color(0.99, 0.91, 0.66) if unlocked else Color(0.76, 0.68, 0.56))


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
