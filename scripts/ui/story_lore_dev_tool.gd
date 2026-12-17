class_name StoryLoreDevTool
extends Control

## LIALO Dev Tool 2 — Story, Lore, Comics & Intro Inspector (F10 / DEV 2: LORE button)
## Dedicated inspector positioned above the original F9 Dev Tool in the Lobby:
## - Tab 0: All 22 Motion-Comic Scenes (live embedded/fullscreen playback, CZ/EN, Manual/Auto, script & layout telemetry)
## - Tab 1: Campaign Flow, 5 Historical Eras, 15 Opponents, Boss Phase 2/3 Cut-Ins & 60 Combat Barks
## - Tab 2: Lore, Five Seals Codex, Moral Interludes, Model Sheets, Logo Miniature & Fujira / Ouroboros Previews

signal closed()
signal sfx_requested(sfx_key: String)
signal comic_music_mute_requested(muted: bool)
signal fullscreen_comic_requested(scene_id: String, lang: String, auto_advance: bool)
signal reset_seen_comics_requested()

const Catalog := preload("res://scripts/lialo_catalog.gd")
const Toon := preload("res://scripts/toon_style.gd")
const LialoIcons := preload("res://scripts/ui/lialo_icons.gd")
const StoryData := preload("res://scripts/campaign/campaign_story_data.gd")
const ComicPlayerScript := preload("res://scripts/ui/comic_cutscene_player.gd")
const FujiraIntroScript := preload("res://scripts/ui/fujira_studio_intro.gd")
const SnakeLoadingScript := preload("res://scripts/ui/snake_loading_screen.gd")

const FONT_DISP_PATH := "res://assets/fonts/LialoDisplay.ttf"
const FONT_BODY_PATH := "res://assets/fonts/LialoBody.ttf"
const ERA_TITLES := {
	"pravek_ua": ["Prehistory (Ukraine)", "Pravěk (Ukrajina)"],
	"antika": ["Antiquity (Egypt)", "Starověk (Egypt)"],
	"rim": ["Ancient Rome", "Antický Řím"],
	"stredovek": ["Medieval Bohemia", "Středověké Čechy"],
	"objavy": ["Age of Voyages", "Zámořské Objevy"],
	"prohibicia": ["Prohibition 1929", "Prohibice 1929"],
}

var _is_headless: bool = false
var _font_disp: Font
var _font_body: Font
var _lang: String = "cs"
var _auto_advance: bool = false
var _active_tab: int = 0
var _comic_filter: String = "ALL"

var _tab_btns: Array[Button] = []
var _tab_pages: Array[Control] = []
var _lang_btn: Button
var _auto_btn: Button
var _status_lbl: Label

# Tab 0 — Comics & Animations
var _comic_filter_btns: Dictionary = {}
var _comic_list_vb: VBoxContainer
var _comic_item_btns: Dictionary = {}
var _selected_scene_id: String = "COMIC_PROLOGUE_INTRO"
var _comic_hdr_title: Label
var _comic_hdr_meta: Label
var _comic_stage_wrap: PanelContainer
var _comic_player: ComicCutscenePlayer
var _comic_script_lbl: RichTextLabel

# Tab 1 — Campaign, Bosses & Barks
var _camp_list_vb: VBoxContainer
var _camp_item_btns: Dictionary = {}
var _selected_era_id: String = "antika"
var _selected_stage_idx: int = 0
var _camp_hdr_lbl: Label
var _camp_desc_lbl: Label
var _camp_intro_btn: Button
var _camp_cutin_btn: Button
var _camp_win_btn: Button
var _camp_barks_lbl: RichTextLabel

# Tab 2 — Lore, Seals & Intros
var _lore_list_vb: VBoxContainer
var _lore_item_btns: Dictionary = {}
var _selected_lore_key: String = "intro_fujira"
var _lore_title_lbl: Label
var _lore_meta_lbl: Label
var _lore_replay_btn: Button
var _lore_stage_wrap: PanelContainer
var _lore_tex_rect: TextureRect
var _lore_rich: RichTextLabel
var _fujira_preview: FujiraStudioIntro = null
var _snake_preview: CanvasLayer = null
var _ouroboros_composite: HBoxContainer = null


func _ready() -> void:
	_is_headless = (DisplayServer.get_name() == "headless")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	z_index = 99

	_font_disp = load(FONT_DISP_PATH) as Font if ResourceLoader.exists(FONT_DISP_PATH) else ThemeDB.fallback_font
	_font_body = load(FONT_BODY_PATH) as Font if ResourceLoader.exists(FONT_BODY_PATH) else ThemeDB.fallback_font

	_build_ui()
	_populate_comic_list()
	_populate_campaign_list()
	_populate_lore_list()
	select_tab(0)


func _exit_tree() -> void:
	_stop_active_previews()


func open_tool(initial_lang: String = "cs") -> void:
	_lang = LialoI18n.normalize_language(initial_lang)
	visible = true
	_update_header_controls()
	_populate_comic_list()
	_populate_campaign_list()
	_populate_lore_list()
	if _active_tab == 0:
		select_comic(_selected_scene_id)
	elif _active_tab == 1:
		_select_campaign_stage(_selected_era_id, _selected_stage_idx)
	else:
		_select_lore_item(_selected_lore_key)


func close_tool() -> void:
	if not visible:
		return
	_stop_active_previews()
	visible = false
	closed.emit()


func set_status_feedback(msg: String) -> void:
	if is_instance_valid(_status_lbl):
		_status_lbl.text = msg


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo:
		var kc := (event as InputEventKey).keycode
		if kc == KEY_ESCAPE or kc == KEY_F10:
			close_tool()
			get_viewport().set_input_as_handled()


func _make_box(bg: Color, border: Color, bw: int = 2, rad: int = 8, pad: int = 10) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(rad)
	sb.set_content_margin_all(pad)
	return sb


func _make_btn(text_val: String, icon_key: String = "", min_w: float = 0.0, accent: bool = false) -> Button:
	var b := Button.new()
	b.text = text_val
	b.custom_minimum_size = Vector2(min_w, 32)
	b.add_theme_font_override("font", _font_body)
	b.add_theme_font_size_override("font_size", 13)
	b.add_theme_color_override("font_color", Color(1.0, 0.92, 0.68) if accent else Color(0.92, 0.86, 0.74))
	var bg := Color(0.22, 0.14, 0.07, 0.95) if accent else Color(0.11, 0.09, 0.07, 0.94)
	var bd := Color(0.92, 0.72, 0.28, 0.95) if accent else Color(0.42, 0.33, 0.20, 0.85)
	b.add_theme_stylebox_override("normal", _make_box(bg, bd, 1, 6, 6))
	b.add_theme_stylebox_override("hover", _make_box(bg.lightened(0.08), Color(1.0, 0.84, 0.36), 2, 6, 6))
	if icon_key != "":
		LialoIcons.apply_button_icon(b, icon_key, 15)
	return b


func _stop_active_previews() -> void:
	if is_instance_valid(_comic_player):
		_comic_player.stop_scene()
	if is_instance_valid(_fujira_preview):
		_fujira_preview.stop_intro()
	if is_instance_valid(_snake_preview):
		_snake_preview.queue_free()
		_snake_preview = null
	comic_music_mute_requested.emit(false)


func _build_ui() -> void:
	var backdrop := ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.02, 0.015, 0.014, 0.92)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(backdrop)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 16)
	add_child(margin)

	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", _make_box(Color(0.06, 0.048, 0.04, 0.98), Color(0.84, 0.62, 0.26, 0.94), 2, 12, 14))
	margin.add_child(frame)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 10)
	frame.add_child(root_vb)

	# Header
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 10)
	root_vb.add_child(hdr)

	hdr.add_child(LialoIcons.make_icon_rect("scroll", 22, Color(0.98, 0.80, 0.34)))

	var hdr_title := Label.new()
	hdr_title.text = "DEV TOOL 2 — ANIMACE, KOMIKSY & LORE  [F10]"
	hdr_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_title.add_theme_font_override("font", _font_disp)
	hdr_title.add_theme_font_size_override("font_size", 20)
	hdr_title.add_theme_color_override("font_color", Color(1.0, 0.90, 0.56))
	hdr.add_child(hdr_title)

	_lang_btn = _make_btn("Jazyk: CZ", "globe", 112.0, false)
	_lang_btn.pressed.connect(func():
		sfx_requested.emit("ui_click")
		_lang = LialoI18n.get_next_language(_lang)
		_update_header_controls()
		_populate_comic_list()
		_populate_campaign_list()
		_populate_lore_list()
		if _active_tab == 0:
			select_comic(_selected_scene_id)
		elif _active_tab == 1:
			_select_campaign_stage(_selected_era_id, _selected_stage_idx)
		else:
			_select_lore_item(_selected_lore_key)
	)
	hdr.add_child(_lang_btn)

	_auto_btn = _make_btn("Režim: Confirm", "cards", 136.0, false)
	_auto_btn.pressed.connect(func():
		sfx_requested.emit("ui_click")
		_auto_advance = not _auto_advance
		_update_header_controls()
		if _active_tab == 0:
			select_comic(_selected_scene_id)
	)
	hdr.add_child(_auto_btn)

	var reset_btn := _make_btn("Reset viděných komiksů", "redraw", 184.0, true)
	reset_btn.pressed.connect(func():
		sfx_requested.emit("ui_click")
		reset_seen_comics_requested.emit()
		set_status_feedback("Viděné komiksy resetovány — Prolog i akty se spustí v kampani znovu!")
	)
	hdr.add_child(reset_btn)

	var close_btn := _make_btn("Zavřít [F10 / ESC]", "cross", 148.0, false)
	close_btn.pressed.connect(func():
		sfx_requested.emit("ui_click")
		close_tool()
	)
	hdr.add_child(close_btn)

	# Tab Bar + Live Status
	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 8)
	root_vb.add_child(tab_row)

	var tab_defs := [
		["Komiksy & Animace (%d)" % StoryData.COMIC_ORDER.size(), "cards"],
		["Kampaň, Bosové & Barks (5 Ér)", "sword"],
		["Lore, Pečeti & Intra", "seal"],
	]
	for ti in range(tab_defs.size()):
		var td: Array = tab_defs[ti]
		var tb := _make_btn(str(td[0]), str(td[1]), 220.0, ti == 0)
		var idx_cap := ti
		tb.pressed.connect(func():
			sfx_requested.emit("ui_click")
			select_tab(idx_cap)
		)
		tab_row.add_child(tb)
		_tab_btns.append(tb)

	_status_lbl = Label.new()
	_status_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_status_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_status_lbl.add_theme_font_override("font", _font_body)
	_status_lbl.add_theme_font_size_override("font_size", 12)
	_status_lbl.add_theme_color_override("font_color", Color(0.62, 0.94, 0.72))
	tab_row.add_child(_status_lbl)

	# Main Tab Stack
	var stack := Control.new()
	stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vb.add_child(stack)

	var page0 := _build_tab_comics()
	var page1 := _build_tab_campaign()
	var page2 := _build_tab_lore()
	_tab_pages = [page0, page1, page2]
	for pg in _tab_pages:
		pg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		stack.add_child(pg)


func _update_header_controls() -> void:
	if is_instance_valid(_lang_btn):
		_lang_btn.text = LialoI18n.get_language_label(_lang)
	if is_instance_valid(_auto_btn):
		_auto_btn.text = "Režim: Auto ▶" if _auto_advance else "Režim: Confirm"


func select_tab(tab_idx: int) -> void:
	_active_tab = clampi(tab_idx, 0, _tab_pages.size() - 1)
	_stop_active_previews()
	for i in range(_tab_pages.size()):
		_tab_pages[i].visible = (i == _active_tab)
		var tb := _tab_btns[i]
		var act := (i == _active_tab)
		tb.add_theme_stylebox_override("normal", _make_box(
			Color(0.24, 0.16, 0.08, 0.98) if act else Color(0.10, 0.08, 0.06, 0.92),
			Color(0.96, 0.76, 0.28, 0.98) if act else Color(0.36, 0.28, 0.18, 0.80),
			2 if act else 1, 6, 6
		))
		tb.add_theme_color_override("font_color", Color(1.0, 0.92, 0.68) if act else Color(0.78, 0.72, 0.60))

	if _active_tab == 0:
		select_comic(_selected_scene_id)
	elif _active_tab == 1:
		_select_campaign_stage(_selected_era_id, _selected_stage_idx)
	else:
		_select_lore_item(_selected_lore_key)


# ============================================================================
# TAB 0 — COMICS & MOTION ANIMATIONS (22 SCENES)
# ============================================================================
func _build_tab_comics() -> Control:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)

	# Left sidebar
	var left_pan := PanelContainer.new()
	left_pan.custom_minimum_size = Vector2(330, 0)
	left_pan.add_theme_stylebox_override("panel", _make_box(Color(0.045, 0.036, 0.03, 0.96), Color(0.40, 0.31, 0.18, 0.80), 1, 8, 8))
	hb.add_child(left_pan)

	var left_vb := VBoxContainer.new()
	left_vb.add_theme_constant_override("separation", 6)
	left_pan.add_child(left_vb)

	var filter_row := HFlowContainer.new()
	filter_row.add_theme_constant_override("h_separation", 4)
	filter_row.add_theme_constant_override("v_separation", 4)
	left_vb.add_child(filter_row)

	for f_pair in [
		["ALL", "Vše (%d)" % StoryData.COMIC_ORDER.size()],
		["PRO_EPI", "Prolog/Epilog"],
		["ACTS", "Akt I–V"],
		["CITY", "Města (5) ★"],
		["BOSS", "Boss Cut-Iny"],
		["FLASH", "Flashbacky"],
	]:
		var fkey := str(f_pair[0])
		var fb := _make_btn(str(f_pair[1]), "", 0.0, fkey == _comic_filter)
		fb.custom_minimum_size = Vector2(0, 26)
		fb.add_theme_font_size_override("font_size", 11)
		fb.pressed.connect(func():
			sfx_requested.emit("ui_click")
			_comic_filter = fkey
			_populate_comic_list()
		)
		filter_row.add_child(fb)
		_comic_filter_btns[fkey] = fb

	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_vb.add_child(sc)

	_comic_list_vb = VBoxContainer.new()
	_comic_list_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_comic_list_vb.add_theme_constant_override("separation", 4)
	sc.add_child(_comic_list_vb)

	# Right preview + choreography script
	var right_vb := VBoxContainer.new()
	right_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_vb.add_theme_constant_override("separation", 8)
	hb.add_child(right_vb)

	var bar := PanelContainer.new()
	bar.add_theme_stylebox_override("panel", _make_box(Color(0.08, 0.064, 0.05, 0.96), Color(0.55, 0.42, 0.22, 0.80), 1, 8, 8))
	right_vb.add_child(bar)

	var bar_hb := HBoxContainer.new()
	bar_hb.add_theme_constant_override("separation", 8)
	bar.add_child(bar_hb)

	var title_col := VBoxContainer.new()
	title_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_col.add_theme_constant_override("separation", 2)
	bar_hb.add_child(title_col)

	_comic_hdr_title = Label.new()
	_comic_hdr_title.add_theme_font_override("font", _font_disp)
	_comic_hdr_title.add_theme_font_size_override("font_size", 16)
	_comic_hdr_title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.48))
	title_col.add_child(_comic_hdr_title)

	_comic_hdr_meta = Label.new()
	_comic_hdr_meta.add_theme_font_override("font", _font_body)
	_comic_hdr_meta.add_theme_font_size_override("font_size", 12)
	_comic_hdr_meta.add_theme_color_override("font_color", Color(0.76, 0.84, 0.92))
	title_col.add_child(_comic_hdr_meta)

	var prev_p_btn := _make_btn("◀ Panel", "", 84.0)
	prev_p_btn.pressed.connect(func():
		if is_instance_valid(_comic_player):
			_comic_player.prev_panel()
	)
	bar_hb.add_child(prev_p_btn)

	var next_p_btn := _make_btn("Panel ▶", "", 84.0)
	next_p_btn.pressed.connect(func():
		if is_instance_valid(_comic_player):
			_comic_player.advance_or_finish()
	)
	bar_hb.add_child(next_p_btn)

	var replay_btn := _make_btn("Přehrát znovu", "redraw", 132.0, true)
	replay_btn.pressed.connect(func():
		sfx_requested.emit("ui_click")
		select_comic(_selected_scene_id)
	)
	bar_hb.add_child(replay_btn)

	var fs_btn := _make_btn("Celá obrazovka", "star", 136.0, false)
	fs_btn.pressed.connect(func():
		sfx_requested.emit("ui_click")
		if is_instance_valid(_comic_player):
			_comic_player.stop_scene()
		fullscreen_comic_requested.emit(_selected_scene_id, _lang, _auto_advance)
	)
	bar_hb.add_child(fs_btn)

	_comic_stage_wrap = PanelContainer.new()
	_comic_stage_wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_comic_stage_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_comic_stage_wrap.clip_contents = true
	_comic_stage_wrap.add_theme_stylebox_override("panel", _make_box(Color(0.03, 0.025, 0.02, 1.0), Color(0.56, 0.44, 0.22, 0.85), 1, 8, 2))
	right_vb.add_child(_comic_stage_wrap)

	_comic_player = ComicPlayerScript.new()
	_comic_player.sfx_requested.connect(func(sk: String): sfx_requested.emit(sk))
	_comic_player.comic_music_mute_requested.connect(func(m: bool): comic_music_mute_requested.emit(m))
	_comic_stage_wrap.add_child(_comic_player)

	var script_pan := PanelContainer.new()
	script_pan.custom_minimum_size = Vector2(0, 126)
	script_pan.add_theme_stylebox_override("panel", _make_box(Color(0.048, 0.038, 0.032, 0.96), Color(0.38, 0.30, 0.18, 0.80), 1, 8, 8))
	right_vb.add_child(script_pan)

	_comic_script_lbl = RichTextLabel.new()
	_comic_script_lbl.bbcode_enabled = true
	_comic_script_lbl.fit_content = false
	_comic_script_lbl.add_theme_font_override("normal_font", _font_body)
	_comic_script_lbl.add_theme_font_size_override("normal_font_size", 12)
	script_pan.add_child(_comic_script_lbl)

	return hb


func _matches_comic_filter(sid: String) -> bool:
	match _comic_filter:
		"PRO_EPI":
			return sid.begins_with("COMIC_PROLOGUE") or sid.begins_with("COMIC_EPILOGUE")
		"ACTS":
			return sid.begins_with("COMIC_ERA")
		"CITY":
			return sid.begins_with("COMIC_CITY_")
		"BOSS":
			return sid.contains("_PHASE")
		"FLASH":
			return sid.begins_with("COMIC_FLASHBACK")
		_:
			return true


func _populate_comic_list() -> void:
	if not is_instance_valid(_comic_list_vb):
		return
	for fk in _comic_filter_btns.keys():
		var fb: Button = _comic_filter_btns[fk]
		var act := (str(fk) == _comic_filter)
		fb.add_theme_stylebox_override("normal", _make_box(
			Color(0.24, 0.16, 0.08) if act else Color(0.10, 0.08, 0.06),
			Color(0.95, 0.75, 0.28) if act else Color(0.35, 0.27, 0.16),
			2 if act else 1, 5, 4
		))
	for ch in _comic_list_vb.get_children():
		ch.queue_free()
	_comic_item_btns.clear()

	for sid in StoryData.COMIC_ORDER:
		if not _matches_comic_filter(sid):
			continue
		var sc: Dictionary = StoryData.get_comic_scene(sid)
		var has_art := ComicPlayerScript.has_layered_art(sid, 1)
		var is_city := sid.begins_with("COMIC_CITY_")
		var title_txt := LialoI18n.tr_field(sc, "title_en", "title_cs", _lang)
		if title_txt == "":
			title_txt = sid
		var tag_txt := "MĚSTO ★" if is_city else ("VRSTVY" if has_art else "KONCEPT")
		var b := Button.new()
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.clip_text = true
		b.custom_minimum_size = Vector2(0, 32)
		b.text = "[%s] %s" % [tag_txt, title_txt]
		b.add_theme_font_override("font", _font_body)
		b.add_theme_font_size_override("font_size", 12)
		var col := Color(0.96, 0.84, 0.44) if has_art else (Color(0.98, 0.78, 0.36) if is_city else Color(0.76, 0.72, 0.66))
		b.add_theme_color_override("font_color", col)
		var sid_cap := sid
		b.pressed.connect(func():
			sfx_requested.emit("ui_click")
			select_comic(sid_cap)
		)
		_comic_list_vb.add_child(b)
		_comic_item_btns[sid] = b


func select_comic(scene_id: String) -> void:
	_selected_scene_id = scene_id
	var sc: Dictionary = StoryData.get_comic_scene(scene_id)
	if sc.is_empty():
		return

	for sid_k in _comic_item_btns.keys():
		var b: Button = _comic_item_btns[sid_k]
		if not is_instance_valid(b):
			continue
		var sel := (str(sid_k) == scene_id)
		var has_art := ComicPlayerScript.has_layered_art(str(sid_k), 1)
		b.add_theme_stylebox_override("normal", _make_box(
			Color(0.24, 0.16, 0.08, 0.98) if sel else Color(0.08, 0.064, 0.05, 0.92),
			Color(0.98, 0.78, 0.30, 0.98) if sel else (Color(0.55, 0.42, 0.20, 0.70) if has_art else Color(0.28, 0.23, 0.18, 0.65)),
			2 if sel else 1, 5, 6
		))

	if is_instance_valid(_comic_hdr_title):
		var ctitle := LialoI18n.tr_field(sc, "title_en", "title_cs", _lang)
		_comic_hdr_title.text = "%s  (%s)" % [ctitle if ctitle != "" else scene_id, scene_id]
	if is_instance_valid(_comic_hdr_meta):
		_comic_hdr_meta.text = ComicPlayerScript.get_scene_layer_summary(scene_id)

	if is_instance_valid(_comic_script_lbl):
		var lines := PackedStringArray()
		var panels: Array = sc.get("panels", [])
		for pi in range(panels.size()):
			var p: Dictionary = panels[pi]
			var cap := LialoI18n.tr_field(p, "caption_en", "caption_cs", _lang)
			var bub := LialoI18n.tr_field(p, "bubble_en", "bubble_cs", _lang)
			var spk := str(p.get("speaker", ""))
			var ent := str(p.get("enter_style", "auto"))
			var shk := str(p.get("shake_style", "auto"))
			var line := "[color=#e8c468][b]P%d[/b][/color] [color=#88c8ff](%s / %s)[/color]: %s" % [pi + 1, ent, shk, cap]
			if bub != "":
				line += "   [color=#ffd27d]— %s: „%s“[/color]" % [spk, bub]
			lines.append(line)
		_comic_script_lbl.text = "\n".join(lines)

	if is_instance_valid(_comic_player) and _active_tab == 0 and visible:
		_comic_player.play_scene(scene_id, _lang, _auto_advance, true)


# ============================================================================
# TAB 1 — CAMPAIGN FLOW, BOSS CUT-INS & COMBAT BARKS
# ============================================================================
func _build_tab_campaign() -> Control:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)

	var left_pan := PanelContainer.new()
	left_pan.custom_minimum_size = Vector2(330, 0)
	left_pan.add_theme_stylebox_override("panel", _make_box(Color(0.045, 0.036, 0.03, 0.96), Color(0.40, 0.31, 0.18, 0.80), 1, 8, 8))
	hb.add_child(left_pan)

	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_pan.add_child(sc)

	_camp_list_vb = VBoxContainer.new()
	_camp_list_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_camp_list_vb.add_theme_constant_override("separation", 5)
	sc.add_child(_camp_list_vb)

	var right_vb := VBoxContainer.new()
	right_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_vb.add_theme_constant_override("separation", 10)
	hb.add_child(right_vb)

	var top_card := PanelContainer.new()
	top_card.add_theme_stylebox_override("panel", _make_box(Color(0.08, 0.064, 0.05, 0.96), Color(0.64, 0.48, 0.24, 0.85), 1, 8, 12))
	right_vb.add_child(top_card)

	var tc_vb := VBoxContainer.new()
	tc_vb.add_theme_constant_override("separation", 6)
	top_card.add_child(tc_vb)

	_camp_hdr_lbl = Label.new()
	_camp_hdr_lbl.add_theme_font_override("font", _font_disp)
	_camp_hdr_lbl.add_theme_font_size_override("font_size", 19)
	_camp_hdr_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.46))
	tc_vb.add_child(_camp_hdr_lbl)

	_camp_desc_lbl = Label.new()
	_camp_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_camp_desc_lbl.add_theme_font_override("font", _font_body)
	_camp_desc_lbl.add_theme_font_size_override("font_size", 13)
	_camp_desc_lbl.add_theme_color_override("font_color", Color(0.88, 0.84, 0.74))
	tc_vb.add_child(_camp_desc_lbl)

	var act_row := HBoxContainer.new()
	act_row.add_theme_constant_override("separation", 8)
	tc_vb.add_child(act_row)

	_camp_intro_btn = _make_btn("Přehrát Intro Éry", "scroll", 160.0, true)
	act_row.add_child(_camp_intro_btn)

	_camp_cutin_btn = _make_btn("Přehrát Boss Cut-In", "sword", 174.0, true)
	act_row.add_child(_camp_cutin_btn)

	_camp_win_btn = _make_btn("Přehrát Výhru Éry", "crown", 160.0, false)
	act_row.add_child(_camp_win_btn)

	var barks_pan := PanelContainer.new()
	barks_pan.size_flags_vertical = Control.SIZE_EXPAND_FILL
	barks_pan.add_theme_stylebox_override("panel", _make_box(Color(0.048, 0.038, 0.032, 0.96), Color(0.40, 0.31, 0.18, 0.80), 1, 8, 12))
	right_vb.add_child(barks_pan)

	_camp_barks_lbl = RichTextLabel.new()
	_camp_barks_lbl.bbcode_enabled = true
	_camp_barks_lbl.add_theme_font_override("normal_font", _font_body)
	_camp_barks_lbl.add_theme_font_size_override("normal_font_size", 14)
	barks_pan.add_child(_camp_barks_lbl)

	return hb


func _populate_campaign_list() -> void:
	if not is_instance_valid(_camp_list_vb):
		return
	for ch in _camp_list_vb.get_children():
		ch.queue_free()
	_camp_item_btns.clear()

	for ei in range(Catalog.ERA_ORDER.size()):
		var eid := Catalog.ERA_ORDER[ei]
		var title_pair: Array = ERA_TITLES.get(eid, [eid.to_upper(), eid.to_upper()])
		var era_lbl := Label.new()
		era_lbl.text = "AKT %d — %s" % [ei + 1, LialoI18n.tr_text(str(title_pair[0]), str(title_pair[1]), _lang).to_upper()]
		era_lbl.add_theme_font_override("font", _font_disp)
		era_lbl.add_theme_font_size_override("font_size", 13)
		era_lbl.add_theme_color_override("font_color", Color(0.96, 0.78, 0.38))
		_camp_list_vb.add_child(era_lbl)

		var stages: Array = Catalog.ERA_STAGES.get(eid, [])
		for si in range(stages.size()):
			var st: Dictionary = stages[si]
			var key := "%s_%d" % [eid, si]
			var sname := LialoI18n.tr_field(st, "stage_name", "stage_name_cs", _lang)
			if sname == "":
				sname = key
			var b := Button.new()
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.clip_text = true
			b.custom_minimum_size = Vector2(0, 30)
			b.text = "  %d. %s%s" % [si + 1, sname, " ★ BOSS" if si == stages.size() - 1 else ""]
			b.add_theme_font_override("font", _font_body)
			b.add_theme_font_size_override("font_size", 12)
			b.add_theme_color_override("font_color", Color(1.0, 0.76, 0.56) if si == stages.size() - 1 else Color(0.86, 0.82, 0.74))
			var eid_c := eid
			var si_c := si
			b.pressed.connect(func():
				sfx_requested.emit("ui_click")
				_select_campaign_stage(eid_c, si_c)
			)
			_camp_list_vb.add_child(b)
			_camp_item_btns[key] = b


func _jump_to_comic_tab(scene_id: String) -> void:
	_comic_filter = "ALL"
	_populate_comic_list()
	_selected_scene_id = scene_id
	select_tab(0)


func _select_campaign_stage(era_id: String, stage_idx: int) -> void:
	_selected_era_id = era_id
	var stages: Array = Catalog.ERA_STAGES.get(era_id, [])
	_selected_stage_idx = clampi(stage_idx, 0, maxi(0, stages.size() - 1))
	var sel_key := "%s_%d" % [era_id, _selected_stage_idx]
	for k in _camp_item_btns.keys():
		var b: Button = _camp_item_btns[k]
		if not is_instance_valid(b):
			continue
		var sel := (str(k) == sel_key)
		b.add_theme_stylebox_override("normal", _make_box(
			Color(0.24, 0.16, 0.08) if sel else Color(0.08, 0.064, 0.05),
			Color(0.96, 0.76, 0.28) if sel else Color(0.28, 0.23, 0.18),
			2 if sel else 1, 5, 5
		))

	var st: Dictionary = stages[_selected_stage_idx] if _selected_stage_idx < stages.size() else {}
	var boss_info: Dictionary = StoryData.get_boss_phase_info(era_id)
	var ei := Catalog.ERA_ORDER.find(era_id) + 1

	if is_instance_valid(_camp_hdr_lbl):
		var st_n := LialoI18n.tr_field(st, "stage_name", "stage_name_cs", _lang)
		_camp_hdr_lbl.text = "Akt %d • %s" % [ei, st_n if st_n != "" else sel_key]

	if is_instance_valid(_camp_desc_lbl):
		var bmod := str(st.get("boss_mod", ""))
		var bdesc := LialoI18n.tr_field(st, "boss_desc", "boss_desc_cs", _lang)
		var lines := PackedStringArray([
			"Odměna: %d zlaťáků  |  Násobič cíle: %.2fx  |  Modifikátor: %s" % [
				int(st.get("gold", 0)), float(st.get("target_mult", 1.0)), (bmod if bmod != "" else "Žádný")
			]
		])
		if bdesc != "":
			lines.append("Efekt souboje: " + bdesc)
		if not boss_info.is_empty():
			lines.append("Boss Fáze 2 (%s): %s" % [
				LialoI18n.tr_field(boss_info, "phase2_title_en", "phase2_title_cs", _lang),
				LialoI18n.tr_field(boss_info, "phase2_desc_en", "phase2_desc_cs", _lang)
			])
		_camp_desc_lbl.text = "\n".join(lines)

	var intro_map := {"antika": "COMIC_ERA1_INTRO", "rim": "COMIC_ERA2_INTRO", "stredovek": "COMIC_ERA3_INTRO", "objavy": "COMIC_ERA4_INTRO", "prohibicia": "COMIC_ERA5_INTRO"}
	var city_comic_map := {
		"antika_2": "COMIC_CITY_ALEXANDRIA",
		"rim_2": "COMIC_CITY_LONDINIUM",
		"stredovek_1": "COMIC_CITY_VENICE",
		"objavy_2": "COMIC_CITY_HMS_PEARL",
		"prohibicia_2": "COMIC_CITY_ALCATRAZ",
	}
	var win_map := {"antika": "COMIC_ERA1_WIN", "rim": "COMIC_ERA2_WIN", "stredovek": "COMIC_ERA3_WIN", "objavy": "COMIC_ERA4_WIN", "prohibicia": "COMIC_EPILOGUE_FINALE"}
	var intro_cid := str(city_comic_map.get(sel_key, intro_map.get(era_id, "COMIC_PROLOGUE_INTRO")))
	var cutin_cid := str(boss_info.get("phase2_comic", "COMIC_BOSS1_PHASE2"))
	var win_cid := str(win_map.get(era_id, "COMIC_EPILOGUE_FINALE"))
	if is_instance_valid(_camp_intro_btn):
		_camp_intro_btn.text = "Městský Komiks ★" if city_comic_map.has(sel_key) else "Úvod Aktu"

	for pair in [[_camp_intro_btn, intro_cid], [_camp_cutin_btn, cutin_cid], [_camp_win_btn, win_cid]]:
		var btn: Button = pair[0]
		var cid: String = str(pair[1])
		for conn in btn.pressed.get_connections():
			btn.pressed.disconnect(conn["callable"])
		btn.pressed.connect(func():
			sfx_requested.emit("ui_click")
			_jump_to_comic_tab(cid)
		)

	if is_instance_valid(_camp_barks_lbl):
		var bark_d: Dictionary = StoryData.COMBAT_BARKS.get(sel_key, {})
		var txt := PackedStringArray(["[color=#ffd966][b]COMBAT BARKS — %s[/b][/color]\n" % str(bark_d.get("speaker_cs", sel_key))])
		for trig in [
			["intro", "Úvod souboje"],
			["combo", "Po hráčově Kombu (2x+)"],
			["low_hp", "Nízké HP / blízko porážky"],
			["grand_seal", "Úder Velkou Pečetí (4x)"],
		]:
			var k := str(trig[0])
			txt.append("[color=#7fd8ff][b]%s[/b][/color]" % str(trig[1]))
			txt.append("  [color=#ffe39e]CZ:[/color] „%s“" % str(bark_d.get(k + "_cs", "")))
			txt.append("  [color=#b8c6d8]EN:[/color] \"%s\"\n" % str(bark_d.get(k + "_en", "")))
		_camp_barks_lbl.text = "\n".join(txt)


# ============================================================================
# TAB 2 — LORE, FIVE SEALS, MODEL SHEETS & INTROS
# ============================================================================
func _build_tab_lore() -> Control:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)

	var left_pan := PanelContainer.new()
	left_pan.custom_minimum_size = Vector2(330, 0)
	left_pan.add_theme_stylebox_override("panel", _make_box(Color(0.045, 0.036, 0.03, 0.96), Color(0.40, 0.31, 0.18, 0.80), 1, 8, 8))
	hb.add_child(left_pan)

	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_pan.add_child(sc)

	_lore_list_vb = VBoxContainer.new()
	_lore_list_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lore_list_vb.add_theme_constant_override("separation", 4)
	sc.add_child(_lore_list_vb)

	var right_vb := VBoxContainer.new()
	right_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_vb.add_theme_constant_override("separation", 8)
	hb.add_child(right_vb)

	var hdr_pan := PanelContainer.new()
	hdr_pan.add_theme_stylebox_override("panel", _make_box(Color(0.08, 0.064, 0.05, 0.96), Color(0.55, 0.42, 0.22, 0.80), 1, 8, 8))
	right_vb.add_child(hdr_pan)

	var hdr_hb := HBoxContainer.new()
	hdr_hb.add_theme_constant_override("separation", 8)
	hdr_pan.add_child(hdr_hb)

	var col_t := VBoxContainer.new()
	col_t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_hb.add_child(col_t)

	_lore_title_lbl = Label.new()
	_lore_title_lbl.add_theme_font_override("font", _font_disp)
	_lore_title_lbl.add_theme_font_size_override("font_size", 17)
	_lore_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.48))
	col_t.add_child(_lore_title_lbl)

	_lore_meta_lbl = Label.new()
	_lore_meta_lbl.add_theme_font_override("font", _font_body)
	_lore_meta_lbl.add_theme_font_size_override("font_size", 12)
	_lore_meta_lbl.add_theme_color_override("font_color", Color(0.76, 0.84, 0.92))
	col_t.add_child(_lore_meta_lbl)

	_lore_replay_btn = _make_btn("Spustit náhled ▶", "redraw", 168.0, true)
	_lore_replay_btn.pressed.connect(func():
		sfx_requested.emit("ui_click")
		_trigger_lore_action()
	)
	hdr_hb.add_child(_lore_replay_btn)

	_lore_stage_wrap = PanelContainer.new()
	_lore_stage_wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_lore_stage_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lore_stage_wrap.clip_contents = true
	_lore_stage_wrap.add_theme_stylebox_override("panel", _make_box(Color(0.036, 0.028, 0.024, 1.0), Color(0.56, 0.44, 0.22, 0.85), 1, 8, 10))
	right_vb.add_child(_lore_stage_wrap)

	_lore_tex_rect = TextureRect.new()
	_lore_tex_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_lore_tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_lore_tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_lore_tex_rect.visible = false
	_lore_stage_wrap.add_child(_lore_tex_rect)

	_lore_rich = RichTextLabel.new()
	_lore_rich.bbcode_enabled = true
	_lore_rich.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_lore_rich.add_theme_font_override("normal_font", _font_body)
	_lore_rich.add_theme_font_size_override("normal_font_size", 15)
	_lore_rich.visible = false
	_lore_stage_wrap.add_child(_lore_rich)

	return hb


func _add_lore_section_header(title: String) -> void:
	var lbl := Label.new()
	lbl.text = title
	lbl.add_theme_font_override("font", _font_disp)
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.add_theme_color_override("font_color", Color(0.96, 0.78, 0.38))
	_lore_list_vb.add_child(lbl)


func _add_lore_btn(key: String, label_txt: String) -> void:
	var b := Button.new()
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.clip_text = true
	b.custom_minimum_size = Vector2(0, 30)
	b.text = "  " + label_txt
	b.add_theme_font_override("font", _font_body)
	b.add_theme_font_size_override("font_size", 12)
	b.add_theme_color_override("font_color", Color(0.90, 0.86, 0.76))
	var k_cap := key
	b.pressed.connect(func():
		sfx_requested.emit("ui_click")
		_select_lore_item(k_cap)
	)
	_lore_list_vb.add_child(b)
	_lore_item_btns[key] = b


func _populate_lore_list() -> void:
	if not is_instance_valid(_lore_list_vb):
		return
	for ch in _lore_list_vb.get_children():
		ch.queue_free()
	_lore_item_btns.clear()

	_add_lore_section_header("INTRA & NAČÍTÁNÍ")
	_add_lore_btn("intro_fujira", "Fujira Studios Intro (Kriváň + Kamzíci)")
	_add_lore_btn("intro_ouroboros", "Úroborový Had (Loading Screen)")

	_add_lore_section_header("MODEL SHEETY & LOGO")
	_add_lore_btn("sheet_theodoric", "Mistr Theodorik (Model Sheet)")
	_add_lore_btn("logo_miniature", "Miniaturní Logo Hry (LIALO Icon)")

	_add_lore_section_header("PĚT PEČETÍ (CODEX)")
	for s_d in StoryData.SEALS_CODEX:
		var sid := str(s_d.get("era_id", ""))
		var s_nm := LialoI18n.tr_field(s_d, "name_en", "name_cs", _lang)
		_add_lore_btn("seal_" + sid, s_nm if s_nm != "" else sid)

	_add_lore_section_header("MEZIHRY & 3 KONCE")
	for eid in Catalog.ERA_ORDER:
		var ch_d := StoryData.get_interlude_choice(eid)
		var c_nm := LialoI18n.tr_field(ch_d, "title_en", "title_cs", _lang)
		_add_lore_btn("choice_" + eid, c_nm if c_nm != "" else eid)


func _hide_lore_stage_children() -> void:
	_lore_tex_rect.visible = false
	_lore_rich.visible = false
	_lore_replay_btn.visible = false
	if is_instance_valid(_fujira_preview):
		_fujira_preview.stop_intro()
		_fujira_preview.visible = false
	if is_instance_valid(_ouroboros_composite):
		_ouroboros_composite.visible = false
	if is_instance_valid(_snake_preview):
		_snake_preview.queue_free()
		_snake_preview = null


func _load_tex_direct(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		var t := Toon.tex(path)
		if t != null:
			return t
	if FileAccess.file_exists(path):
		var img := Image.new()
		if img.load(ProjectSettings.globalize_path(path)) == OK and not img.is_empty():
			return ImageTexture.create_from_image(img)
	return null


func _select_lore_item(key: String) -> void:
	_selected_lore_key = key
	for k in _lore_item_btns.keys():
		var b: Button = _lore_item_btns[k]
		if not is_instance_valid(b):
			continue
		var sel := (str(k) == key)
		b.add_theme_stylebox_override("normal", _make_box(
			Color(0.24, 0.16, 0.08) if sel else Color(0.08, 0.064, 0.05),
			Color(0.96, 0.76, 0.28) if sel else Color(0.28, 0.23, 0.18),
			2 if sel else 1, 5, 5
		))

	_hide_lore_stage_children()

	if key == "intro_fujira":
		_lore_title_lbl.text = "FUJIRA STUDIOS INTRO — TATRAN CHAMOIS EDITION"
		_lore_meta_lbl.text = "res://scripts/ui/fujira_studio_intro.gd  |  Kriváň 3D + 3× intro_chamois.glb + mlha & sníh"
		_lore_replay_btn.visible = true
		_lore_replay_btn.text = "Přehrát Intro znovu ▶"
		if not is_instance_valid(_fujira_preview):
			_fujira_preview = FujiraIntroScript.new()
			_fujira_preview.set("skippable", false)
			_fujira_preview.set("play_internal_audio", false)
			_lore_stage_wrap.add_child(_fujira_preview)
		_fujira_preview.visible = true
		if _active_tab == 2 and visible:
			_fujira_preview.start_intro(false, true)

	elif key == "intro_ouroboros":
		_lore_title_lbl.text = "ÚROBOROVÝ HAD — LOADING SCREEN v4"
		_lore_meta_lbl.text = "res://scripts/ui/snake_loading_screen.gd  |  Kreslené textury hlavy, šupin a ocasu + Pět Pečetí"
		_lore_replay_btn.visible = true
		_lore_replay_btn.text = "Spustit Hada (Celá obr.) ▶"
		if not is_instance_valid(_ouroboros_composite):
			_ouroboros_composite = HBoxContainer.new()
			_ouroboros_composite.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			_ouroboros_composite.alignment = BoxContainer.ALIGNMENT_CENTER
			_ouroboros_composite.add_theme_constant_override("separation", 18)
			_lore_stage_wrap.add_child(_ouroboros_composite)
			for p_path in [
				"res://assets/ui/ouroboros_head_open.png",
				"res://assets/ui/ouroboros_body_strip.png",
				"res://assets/ui/ouroboros_tail.png",
			]:
				var tr := TextureRect.new()
				tr.texture = _load_tex_direct(p_path)
				tr.custom_minimum_size = Vector2(220, 220)
				tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				_ouroboros_composite.add_child(tr)
		_ouroboros_composite.visible = true

	elif key == "sheet_theodoric":
		_lore_title_lbl.text = "MISTR THEODORIK — CHARACTER MODEL SHEET"
		_lore_meta_lbl.text = "res://assets/story/sheets/sheet_theodoric.png"
		_lore_tex_rect.texture = _load_tex_direct("res://assets/story/sheets/sheet_theodoric.png")
		_lore_tex_rect.visible = true

	elif key == "logo_miniature":
		_lore_title_lbl.text = "LIALO — MINIATURNÍ LOGO & IKONA HRY"
		_lore_meta_lbl.text = "res://assets/ui/lialo_logo_miniature.png  |  Navázáno také v project.godot jako res://icon.png"
		_lore_tex_rect.texture = _load_tex_direct("res://assets/ui/lialo_logo_miniature.png")
		_lore_tex_rect.visible = true

	elif key.begins_with("seal_"):
		var eid := key.trim_prefix("seal_")
		var found := {}
		for s_d in StoryData.SEALS_CODEX:
			if str(s_d.get("era_id", "")) == eid:
				found = s_d
				break
		var found_nm := LialoI18n.tr_field(found, "name_en", "name_cs", _lang)
		_lore_title_lbl.text = found_nm if found_nm != "" else eid
		_lore_meta_lbl.text = "Strážce: %s  |  Barva: %s" % [LialoI18n.tr_field(found, "keeper_en", "keeper_cs", _lang), str(found.get("suit", ""))]
		_lore_rich.visible = true
		_lore_rich.text = (
			"[color=#ffd966][b]%s[/b][/color]\n\n"
			+ "• [b]Éra:[/b] %s\n"
			+ "• [b]Strážce Pečetě (CZ / EN):[/b] %s / %s\n"
			+ "• [b]Symbolika:[/b] Barva %s\n\n"
			+ "[color=#b8d8ff]Po zlomení této Pečetě se odemyká související Flashback v galerii Kroniky a morální volba před další Érou.[/color]"
		) % [
			_lore_title_lbl.text, eid.to_upper(),
			str(found.get("keeper_cs", "")), str(found.get("keeper_en", "")),
			str(found.get("suit", ""))
		]

	elif key.begins_with("choice_"):
		var eid := key.trim_prefix("choice_")
		var ch_d := StoryData.get_interlude_choice(eid)
		var ch_nm := LialoI18n.tr_field(ch_d, "title_en", "title_cs", _lang)
		_lore_title_lbl.text = ch_nm if ch_nm != "" else eid
		_lore_meta_lbl.text = "ID volby: %s  |  Éra: %s" % [str(ch_d.get("id", "")), eid.to_upper()]
		_lore_rich.visible = true
		var lines := PackedStringArray([
			"[color=#ffe39e][b]CZ Prompt:[/b][/color] %s" % str(ch_d.get("prompt_cs", "")),
			"[color=#b8c6d8][b]EN Prompt:[/b][/color] %s\n" % str(ch_d.get("prompt_en", "")),
			"[color=#ffd966][b]Možnosti:[/b][/color]",
		])
		for opt_v in ch_d.get("options", []):
			var opt: Dictionary = opt_v
			lines.append("• [b]%s[/b]  ([color=#88e0a0]Tag: %s, Zlato: %+d[/color])\n  EN: %s" % [
				str(opt.get("label_cs", "")), str(opt.get("tag", "")), int(opt.get("gold_delta", 0)), str(opt.get("label_en", ""))
			])
		_lore_rich.text = "\n".join(lines)


func _trigger_lore_action() -> void:
	if _selected_lore_key == "intro_fujira" and is_instance_valid(_fujira_preview):
		_fujira_preview.start_intro(false, true)
	elif _selected_lore_key == "intro_ouroboros":
		if is_instance_valid(_snake_preview):
			_snake_preview.queue_free()
		_snake_preview = SnakeLoadingScript.new()
		_snake_preview.layer = 106
		_snake_preview.call("configure_transition", "OUROBOROS LOADING PREVIEW (KLIK / ESC = ZPĚT)", Callable(), 9.5, -6.0)
		add_child(_snake_preview)
		_snake_preview.finished.connect(func():
			if is_instance_valid(_snake_preview):
				_snake_preview.queue_free()
				_snake_preview = null
		)
