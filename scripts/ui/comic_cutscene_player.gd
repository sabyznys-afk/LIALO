class_name ComicCutscenePlayer
extends Control

## Animated Hand-Inked Woodcut Motion-Comic Engine v2.1 for LIALO.
## Features:
## - 7 Cinematic Layouts including Multi-Row Stacked Grids (STACKED_SPLIT_4,
##   SPLASH_HERO, FLASHBACK_TORN 2-row, STAIRCASE_4, TRIPTYCH_TALL, DIAGONAL_SLASH, MID_BATTLE_CUTIN)
## - 6 Choreographed Entrances (slide_left, drop_top, slash_right, rise_bottom, zoom_punch, ink_bloom)
## - 4 Directional Screen/Page Shake Profiles (horizontal_jolt, vertical_slam, diagonal_slash_kick, subtle_tremor)
## - Hand-Inked Comic Speech Balloons with Pointed Tails & Manual Confirm Button (SFX-only, no BGM)

signal scene_finished(scene_id: String)
signal sfx_requested(sfx_key: String)
signal comic_music_mute_requested(muted: bool)

const StoryData := preload("res://scripts/campaign/campaign_story_data.gd")
const Toon := preload("res://scripts/toon_style.gd")

const FONT_DISP_PATH := "res://assets/fonts/LialoDisplay.ttf"
const FONT_BODY_PATH := "res://assets/fonts/LialoBody.ttf"
const FONT_QUILL_PATH := "res://assets/fonts/LialoQuill.ttf"

const SHADER_INK_REVEAL := "res://shaders/comic_ink_reveal.gdshader"
const SHADER_WOODCUT_POST := "res://shaders/comic_woodcut_post.gdshader"
const SHADER_PUPPET_SWAY := "res://shaders/comic_puppet_sway.gdshader"

const DEFAULT_ENTERS := ["slide_left", "drop_top", "slash_right", "rise_bottom", "zoom_punch"]
const DEFAULT_SHAKES := ["horizontal_jolt", "vertical_slam", "diagonal_slash_kick", "subtle_tremor"]

var _font_disp: Font
var _font_body: Font
var _font_quill: Font

var _sh_ink_reveal: Shader
var _sh_woodcut_post: Shader
var _sh_puppet_sway: Shader

var _scene_id: String = ""
var _scene: Dictionary = {}
var _lang: String = "en"
var _auto_advance: bool = false
var _embedded: bool = false
var _dev_controls: bool = false
var _playing: bool = false
var _panel_idx: int = -1
var _panel_timer: float = 0.0
var _fx_time: float = 0.0
var _is_headless: bool = false
var _shake_timer: float = 0.0
var _shake_amp: float = 0.0
var _shake_style: String = "horizontal_jolt"
var _impact_timer: float = 0.0
var _slash_fx_timer: float = 0.0
var _slash_rect: Rect2 = Rect2()
var _bubble_tween: Tween

var _bg_rect: ColorRect
var _page_pan: PanelContainer
var _page_base_pos: Vector2 = Vector2.ZERO
var _act_pill: Label
var _title_lbl: Label
var _progress_lbl: Label
var _confirm_btn: Button
var _prev_btn: Button
var _next_btn: Button
var _auto_btn: Button
var _skip_btn: Button
var _stage_area: Control
var _weather_ctrl: Control
var _post_rect: ColorRect
var _post_mat: ShaderMaterial

var _panel_nodes: Array[Dictionary] = []
var _weather_pts: Array[Dictionary] = []
var _burst_pts: Array[Dictionary] = []
var _sway_mats: Array[ShaderMaterial] = []
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_is_headless = (DisplayServer.get_name() == "headless")
	_rng.seed = 90211
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false

	_font_disp = load(FONT_DISP_PATH) as Font if ResourceLoader.exists(FONT_DISP_PATH) else ThemeDB.fallback_font
	_font_body = load(FONT_BODY_PATH) as Font if ResourceLoader.exists(FONT_BODY_PATH) else ThemeDB.fallback_font
	_font_quill = load(FONT_QUILL_PATH) as Font if ResourceLoader.exists(FONT_QUILL_PATH) else _font_body

	if ResourceLoader.exists(SHADER_INK_REVEAL):
		_sh_ink_reveal = load(SHADER_INK_REVEAL) as Shader
	if ResourceLoader.exists(SHADER_WOODCUT_POST):
		_sh_woodcut_post = load(SHADER_WOODCUT_POST) as Shader
	if ResourceLoader.exists(SHADER_PUPPET_SWAY):
		_sh_puppet_sway = load(SHADER_PUPPET_SWAY) as Shader

	_build_shell()


func _build_shell() -> void:
	_bg_rect = ColorRect.new()
	_bg_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg_rect.color = Color(0.055, 0.044, 0.036, 0.96)
	_bg_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_bg_rect)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 16)
	add_child(margin)

	_page_pan = PanelContainer.new()
	var page_sb := StyleBoxFlat.new()
	page_sb.bg_color = Color(0.095, 0.075, 0.056, 0.98)
	page_sb.border_color = Color(0.86, 0.68, 0.28, 0.94)
	page_sb.set_border_width_all(3)
	page_sb.set_corner_radius_all(12)
	page_sb.set_content_margin_all(14)
	_page_pan.add_theme_stylebox_override("panel", page_sb)
	margin.add_child(_page_pan)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	_page_pan.add_child(vb)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 8)
	vb.add_child(hdr)

	_act_pill = Label.new()
	_act_pill.custom_minimum_size = Vector2(150, 30)
	_act_pill.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_act_pill.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_act_pill.add_theme_font_override("font", _font_disp)
	_act_pill.add_theme_font_size_override("font_size", 12)
	_act_pill.add_theme_color_override("font_color", Color(0.96, 0.86, 0.56))
	var ap_sb := StyleBoxFlat.new()
	ap_sb.bg_color = Color(0.16, 0.11, 0.07, 0.95)
	ap_sb.border_color = Color(0.84, 0.66, 0.28, 0.85)
	ap_sb.set_border_width_all(1)
	ap_sb.set_corner_radius_all(6)
	ap_sb.set_content_margin_all(5)
	_act_pill.add_theme_stylebox_override("normal", ap_sb)
	hdr.add_child(_act_pill)

	_title_lbl = Label.new()
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_lbl.add_theme_font_override("font", _font_disp)
	_title_lbl.add_theme_font_size_override("font_size", 22)
	_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.46))
	_title_lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.02))
	_title_lbl.add_theme_constant_override("outline_size", 5)
	hdr.add_child(_title_lbl)

	_prev_btn = _make_hdr_btn("◄", Vector2(36, 32), func(): prev_panel())
	hdr.add_child(_prev_btn)

	_auto_btn = _make_hdr_btn("MANUAL", Vector2(76, 32), func(): toggle_autoplay())
	hdr.add_child(_auto_btn)

	_next_btn = _make_hdr_btn("►", Vector2(36, 32), func(): advance_or_finish())
	hdr.add_child(_next_btn)

	_skip_btn = _make_hdr_btn("Skip [ESC]", Vector2(126, 32), func(): stop_scene())
	hdr.add_child(_skip_btn)

	_stage_area = Control.new()
	_stage_area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stage_area.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stage_area.clip_contents = false
	_stage_area.resized.connect(_layout_panels)
	vb.add_child(_stage_area)

	# Bottom Confirmation Bar — lets player read bubbles & captions at leisure and explicitly Confirm
	var footer_hb := HBoxContainer.new()
	footer_hb.add_theme_constant_override("separation", 12)
	vb.add_child(footer_hb)

	_progress_lbl = Label.new()
	_progress_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_progress_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_progress_lbl.add_theme_font_override("font", _font_body)
	_progress_lbl.add_theme_font_size_override("font_size", 13)
	_progress_lbl.add_theme_color_override("font_color", Color(0.86, 0.78, 0.62))
	footer_hb.add_child(_progress_lbl)

	_confirm_btn = Button.new()
	_confirm_btn.custom_minimum_size = Vector2(232, 38)
	_confirm_btn.text = "Pokračovat ▸ [SPACE]"
	_confirm_btn.add_theme_font_override("font", _font_disp)
	_confirm_btn.add_theme_font_size_override("font_size", 14)
	_confirm_btn.add_theme_color_override("font_color", Color(1.0, 0.94, 0.74))
	var csb := StyleBoxFlat.new()
	csb.bg_color = Color(0.24, 0.16, 0.08, 0.98)
	csb.border_color = Color(0.96, 0.78, 0.30, 0.98)
	csb.set_border_width_all(2)
	csb.set_corner_radius_all(8)
	csb.set_content_margin_all(6)
	_confirm_btn.add_theme_stylebox_override("normal", csb)
	var chsb := csb.duplicate() as StyleBoxFlat
	chsb.bg_color = Color(0.36, 0.24, 0.11, 1.0)
	chsb.border_color = Color(1.0, 0.90, 0.46, 1.0)
	_confirm_btn.add_theme_stylebox_override("hover", chsb)
	_confirm_btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	_confirm_btn.pressed.connect(advance_or_finish)
	footer_hb.add_child(_confirm_btn)

	_weather_ctrl = Control.new()
	_weather_ctrl.set_anchors_preset(Control.PRESET_FULL_RECT)
	_weather_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_weather_ctrl.draw.connect(_draw_weather)
	add_child(_weather_ctrl)

	if _sh_woodcut_post != null and not _is_headless:
		_post_rect = ColorRect.new()
		_post_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		_post_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_post_mat = ShaderMaterial.new()
		_post_mat.shader = _sh_woodcut_post
		_post_mat.set_shader_parameter("u_comic_ink", 0.72)
		_post_rect.material = _post_mat
		add_child(_post_rect)


func _make_hdr_btn(txt: String, min_sz: Vector2, on_press: Callable) -> Button:
	var btn := Button.new()
	btn.text = txt
	btn.custom_minimum_size = min_sz
	btn.add_theme_font_override("font", _font_disp)
	btn.add_theme_font_size_override("font_size", 12)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.18, 0.11, 0.08, 0.95)
	sb.border_color = Color(0.84, 0.64, 0.28, 0.90)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(7)
	btn.add_theme_stylebox_override("normal", sb)
	var hsb := sb.duplicate() as StyleBoxFlat
	hsb.bg_color = Color(0.28, 0.17, 0.10, 0.98)
	hsb.border_color = Color(1.0, 0.84, 0.36, 1.0)
	btn.add_theme_stylebox_override("hover", hsb)
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	btn.pressed.connect(on_press)
	return btn


static func _load_comic_tex(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		var res := Toon.tex(path)
		if res != null:
			return res
	if FileAccess.file_exists(path):
		var img := Image.new()
		var abs_path := ProjectSettings.globalize_path(path)
		if img.load(abs_path) == OK and not img.is_empty():
			return ImageTexture.create_from_image(img)
	return null


static func has_layered_art(scene_id: String, panel_idx_1based: int = 1) -> bool:
	var dir_p := "res://assets/story/comics/%s" % scene_id
	for sfx_name in ["L0_bg.png", "L1_mid.png"]:
		var full := "%s/p%d_%s" % [dir_p, panel_idx_1based, sfx_name]
		if ResourceLoader.exists(full) or FileAccess.file_exists(full):
			return true
	var flat_a := "%s/p%d.png" % [dir_p, panel_idx_1based]
	var flat_b := "res://assets/story/comics/%s_p%d.png" % [scene_id, panel_idx_1based]
	return ResourceLoader.exists(flat_a) or FileAccess.file_exists(flat_a) or ResourceLoader.exists(flat_b) or FileAccess.file_exists(flat_b)


static func get_scene_layer_summary(scene_id: String) -> String:
	var sc: Dictionary = StoryData.get_comic_scene(scene_id)
	var panels: Array = sc.get("panels", [])
	var tpl := str(sc.get("template", "STACKED_SPLIT_4"))
	var layered_cnt := 0
	for i in range(panels.size()):
		if has_layered_art(scene_id, i + 1):
			layered_cnt += 1
	return "Template: %s | Panels: %d | Detailed Layered PNGs: %d/%d" % [tpl, panels.size(), layered_cnt, panels.size()]


func play_scene(scene_id: String, lang: String = "en", auto_advance: bool = true, embedded: bool = false, dev_controls: bool = false) -> void:
	var data: Dictionary = StoryData.get_comic_scene(scene_id)
	if data.is_empty():
		visible = false
		scene_finished.emit(scene_id)
		return
	_scene_id = scene_id
	_scene = data
	_lang = lang
	_embedded = embedded
	_dev_controls = dev_controls or embedded
	_auto_advance = auto_advance if _dev_controls else true
	_playing = true
	_panel_idx = -1
	_panel_timer = 0.0
	_fx_time = 0.0
	_shake_timer = 0.0
	_slash_fx_timer = 0.0
	_impact_timer = 0.0
	_burst_pts.clear()
	visible = true

	# Silence BGM while comic plays (SFX remain active)
	comic_music_mute_requested.emit(true)

	var tpl := str(data.get("template", "STACKED_SPLIT_4"))
	var is_cutin := (tpl == "MID_BATTLE_CUTIN")
	var pal: Dictionary = data.get("palette", {})
	var bg_col: Color = pal.get("bg", Color(0.06, 0.05, 0.05))
	var accent: Color = pal.get("accent", Color(1.0, 0.82, 0.34))

	if is_cutin:
		_bg_rect.color = Color(0.02, 0.015, 0.02, 0.56)
	else:
		_bg_rect.color = Color(bg_col.r, bg_col.g, bg_col.b, 0.88 if embedded else 0.96)

	var psb := _page_pan.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
	if is_cutin:
		psb.bg_color = Color(bg_col.r * 0.85, bg_col.g * 0.85, bg_col.b * 0.85, 0.94)
		psb.border_color = accent
	elif tpl == "FLASHBACK_TORN":
		psb.bg_color = Color(0.14, 0.11, 0.075, 0.98)
		psb.border_color = Color(0.56, 0.42, 0.24, 0.92)
	else:
		psb.bg_color = Color(0.095, 0.075, 0.056, 0.98)
		psb.border_color = accent
	_page_pan.add_theme_stylebox_override("panel", psb)

	var margin_node := _page_pan.get_parent() as MarginContainer
	if margin_node != null:
		if is_cutin:
			var vp_h := maxf(480.0, get_viewport_rect().size.y)
			var pad_v := int(vp_h * 0.17)
			margin_node.add_theme_constant_override("margin_top", pad_v)
			margin_node.add_theme_constant_override("margin_bottom", pad_v)
			margin_node.add_theme_constant_override("margin_left", 72)
			margin_node.add_theme_constant_override("margin_right", 72)
		else:
			margin_node.add_theme_constant_override("margin_top", 16)
			margin_node.add_theme_constant_override("margin_bottom", 16)
			margin_node.add_theme_constant_override("margin_left", 28)
			margin_node.add_theme_constant_override("margin_right", 28)

	_act_pill.text = str(data.get("act_tag_cs" if lang == "cs" else "act_tag_en", "STORY"))
	_title_lbl.text = str(data.get("title_cs" if lang == "cs" else "title_en", scene_id))
	_skip_btn.text = "Přeskočit [ESC]" if lang == "cs" else "Skip [ESC]"
	if is_instance_valid(_prev_btn):
		_prev_btn.visible = _dev_controls
	if is_instance_valid(_auto_btn):
		_auto_btn.visible = _dev_controls
	if is_instance_valid(_next_btn):
		_next_btn.visible = _dev_controls
	if is_instance_valid(_skip_btn):
		_skip_btn.visible = _dev_controls
	if is_instance_valid(_progress_lbl):
		_progress_lbl.visible = _dev_controls
	_update_auto_btn_label()

	if is_instance_valid(_post_rect):
		_post_rect.visible = (not embedded) and (not _is_headless)
	if is_instance_valid(_post_mat):
		var sep_val := float(data.get("sepia", 0.0))
		_post_mat.set_shader_parameter("u_sepia", sep_val)
		_post_mat.set_shader_parameter("u_impact_invert", 0.0)
		_post_mat.set_shader_parameter("u_comic_ink", 0.74)
		_post_mat.set_shader_parameter("u_strength", 0.0 if (is_cutin or embedded) else (0.34 + sep_val * 0.42))
		_post_mat.set_shader_parameter("u_tint", Color(1.0, 0.94, 0.84) if sep_val > 0.1 else Color(1.0, 0.97, 0.93))

	_init_weather(str(data.get("weather", "rain")))
	_rebuild_panels()
	_layout_panels()
	_reveal_next_panel()


func _update_auto_btn_label() -> void:
	if is_instance_valid(_auto_btn):
		_auto_btn.text = ("AUTO ▶" if _auto_advance else "MANUAL")


func _update_confirm_footer() -> void:
	var panels: Array = _scene.get("panels", [])
	var total := maxi(1, panels.size())
	var cur := clampi(_panel_idx + 1, 1, total)
	var is_last := (_panel_idx >= total - 1)
	if is_instance_valid(_progress_lbl):
		_progress_lbl.visible = _dev_controls
		if _dev_controls:
			var nav_hint := "[KLIK / SPACE] Další  •  [←/→] Listovat  •  [ESC] Zavřít" if _lang == "cs" else "[CLICK / SPACE] Next  •  [←/→] Browse  •  [ESC] Skip"
			_progress_lbl.text = "Panel %d / %d    •    %s" % [cur, total, nav_hint]
	if is_instance_valid(_confirm_btn):
		if not _dev_controls:
			_confirm_btn.visible = is_last
			_confirm_btn.text = "OK"
			_confirm_btn.custom_minimum_size = Vector2(148.0, 42.0)
		else:
			_confirm_btn.visible = true
			_confirm_btn.custom_minimum_size = Vector2(0.0, 0.0)
			if _lang == "cs":
				_confirm_btn.text = "Dokončit ⚔ [SPACE]" if is_last else "Pokračovat ▸ [SPACE]"
			else:
				_confirm_btn.text = "Finish ⚔ [SPACE]" if is_last else "Continue ▸ [SPACE]"


func toggle_autoplay() -> void:
	_auto_advance = not _auto_advance
	_update_auto_btn_label()


func stop_scene() -> void:
	if not _playing and not visible:
		return
	_playing = false
	visible = false
	if _bubble_tween and _bubble_tween.is_valid():
		_bubble_tween.kill()
	comic_music_mute_requested.emit(false)
	var finished_id := _scene_id
	_clear_panels()
	scene_finished.emit(finished_id)


func advance_or_finish() -> void:
	if not _playing:
		return
	if _panel_idx >= 0 and _panel_idx < _panel_nodes.size():
		var cur: Dictionary = _panel_nodes[_panel_idx]
		var blbl: Label = cur.get("bubble_lbl", null) as Label
		if is_instance_valid(blbl) and int(blbl.visible_characters) >= 0:
			var total := blbl.get_total_character_count()
			if blbl.visible_characters < total:
				if _bubble_tween and _bubble_tween.is_valid():
					_bubble_tween.kill()
				blbl.visible_characters = total
				return
	var panels: Array = _scene.get("panels", [])
	if _panel_idx + 1 < panels.size():
		_reveal_next_panel()
	else:
		stop_scene()


func prev_panel() -> void:
	if not _playing or _panel_idx <= 0:
		return
	var cur := _panel_nodes[_panel_idx]
	var cur_card := cur["card"] as PanelContainer
	if is_instance_valid(cur_card):
		cur_card.modulate.a = 0.0
	_panel_idx -= 1
	_focus_panel_visuals(_panel_idx)
	_update_confirm_footer()


func _clear_panels() -> void:
	_panel_nodes.clear()
	_sway_mats.clear()
	if is_instance_valid(_stage_area):
		for ch in _stage_area.get_children():
			ch.queue_free()


static func _localize_speaker(spk: String, lang: String) -> String:
	if lang != "cs":
		return spk
	match spk:
		"Theodoric": return "Mistr Theodorik"
		"Ramesses II": return "Ramesse II."
		"Charles IV": return "Karel IV."
		"Ashen Dealer": return "Převozník Popela"
		_: return spk


func _draw_comic_speech_balloon(b_ctrl: Control, b_style: String, tail_dir: String) -> void:
	var s := b_ctrl.size
	if s.x < 30.0 or s.y < 24.0:
		return
	var r_body := Rect2(Vector2(2.0, 12.0), Vector2(s.x - 6.0, s.y - 16.0))
	var fill := Color(0.96, 0.91, 0.80, 0.97)
	var border := Color(0.05, 0.03, 0.02, 1.0)
	if b_style == "ghost":
		fill = Color(0.06, 0.11, 0.14, 0.95)
		border = Color(0.42, 0.90, 1.0, 0.96)
	elif b_style == "shout":
		fill = Color(0.20, 0.05, 0.05, 0.97)
		border = Color(1.0, 0.72, 0.24, 1.0)

	# Drop ink shadow behind balloon
	var sh_rect := Rect2(r_body.position + Vector2(3.0, 3.0), r_body.size)
	b_ctrl.draw_rect(sh_rect, Color(0.02, 0.015, 0.015, 0.65), true)

	# Main comic speech balloon body with hand-ruled inner woodcut filigree line
	b_ctrl.draw_rect(r_body, fill, true)
	b_ctrl.draw_rect(r_body, border, false, 2.8)
	var inner_col := Color(border.r, border.g, border.b, 0.30)
	b_ctrl.draw_rect(Rect2(r_body.position + Vector2(3.5, 3.5), r_body.size - Vector2(7.0, 7.0)), inner_col, false, 1.0)
	for hk in range(4):
		var hx := r_body.end.x - 16.0 + float(hk) * 3.5
		b_ctrl.draw_line(Vector2(hx, r_body.end.y - 3.0), Vector2(hx + 3.0, r_body.end.y - 7.0), inner_col, 1.0)
	if b_style == "ghost":
		b_ctrl.draw_rect(Rect2(r_body.position + Vector2(3, 3), r_body.size - Vector2(6, 6)), Color(1.0, 0.86, 0.42, 0.35), false, 1.0)
	elif b_style == "shout":
		# Spiky dramatic outer notches for shout bursts
		for k in range(4):
			var px := lerpf(r_body.position.x + 18.0, r_body.end.x - 18.0, float(k) / 3.0)
			b_ctrl.draw_line(Vector2(px, r_body.position.y), Vector2(px - 4.0, r_body.position.y - 5.0), border, 2.0)

	# Pointed triangular speech tail aimed toward speaker
	var tx := s.x * 0.50
	if tail_dir == "up_left":
		tx = s.x * 0.26
	elif tail_dir == "up_right":
		tx = s.x * 0.74
	var tail_tip := Vector2(tx - 6.0, 1.0)
	var tail_l := Vector2(tx - 11.0, r_body.position.y + 1.5)
	var tail_r := Vector2(tx + 9.0, r_body.position.y + 1.5)
	b_ctrl.draw_colored_polygon(PackedVector2Array([tail_tip, tail_l, tail_r]), fill)
	b_ctrl.draw_line(tail_l, tail_tip, border, 2.6, true)
	b_ctrl.draw_line(tail_tip, tail_r, border, 2.6, true)


func _rebuild_panels() -> void:
	_clear_panels()
	var panels: Array = _scene.get("panels", [])
	var pal: Dictionary = _scene.get("palette", {})
	var accent: Color = pal.get("accent", Color(1.0, 0.82, 0.34))
	var tpl := str(_scene.get("template", "STACKED_SPLIT_4"))
	var is_stacked := (tpl in ["STACKED_SPLIT_4", "FLASHBACK_TORN", "SPLASH_HERO"])

	for pi in range(panels.size()):
		var p: Dictionary = panels[pi]
		var card := PanelContainer.new()
		card.modulate.a = 0.0
		card.z_index = pi
		var csb := StyleBoxFlat.new()
		csb.bg_color = Color(0.075, 0.062, 0.050, 1.0)
		csb.border_color = Color(0.76, 0.58, 0.24, 0.96) if tpl == "FLASHBACK_TORN" else Color(0.03, 0.025, 0.02, 1.0)
		csb.set_border_width_all(4 if tpl != "FLASHBACK_TORN" else 3)
		csb.set_corner_radius_all(6 if tpl != "TRIPTYCH_TALL" else 14)
		csb.set_content_margin_all(6)
		card.add_theme_stylebox_override("panel", csb)
		_stage_area.add_child(card)

		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 5)
		card.add_child(vb)

		var art_holder := Control.new()
		art_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
		art_holder.clip_contents = false
		vb.add_child(art_holder)

		var art_clip := Control.new()
		art_clip.set_anchors_preset(Control.PRESET_FULL_RECT)
		art_clip.clip_contents = true
		art_holder.add_child(art_clip)

		var layer_stack: Array[Dictionary] = _build_panel_art_stack(art_clip, art_holder, p, accent, pi)

		var glint_ctrl := Control.new()
		glint_ctrl.set_anchors_preset(Control.PRESET_FULL_RECT)
		glint_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var pi_cap := pi
		glint_ctrl.draw.connect(func(): _draw_panel_ornament_and_glint(glint_ctrl, accent, pi_cap))
		art_clip.add_child(glint_ctrl)

		var stamp_txt := str(p.get("stamp", ""))
		var stamp_lbl: Label = null
		if stamp_txt != "":
			stamp_lbl = Label.new()
			stamp_lbl.text = stamp_txt
			stamp_lbl.anchor_left = 1.0; stamp_lbl.anchor_right = 1.0
			stamp_lbl.anchor_top = 0.0; stamp_lbl.anchor_bottom = 0.0
			stamp_lbl.offset_left = -130; stamp_lbl.offset_right = -10
			stamp_lbl.offset_top = 10; stamp_lbl.offset_bottom = 46
			stamp_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			stamp_lbl.rotation_degrees = -9.0
			stamp_lbl.scale = Vector2(0.2, 0.2)
			stamp_lbl.add_theme_font_override("font", _font_disp)
			stamp_lbl.add_theme_font_size_override("font_size", 22)
			stamp_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.28))
			stamp_lbl.add_theme_color_override("font_outline_color", Color(0.05, 0.01, 0.02))
			stamp_lbl.add_theme_constant_override("outline_size", 7)
			art_holder.add_child(stamp_lbl)

		# Hand-Inked Comic Speech Balloon with Pointed Tail
		var spk := str(p.get("speaker", ""))
		var b_txt := str(p.get("bubble_cs" if _lang == "cs" else "bubble_en", ""))
		var b_style := str(p.get("bubble_style", "normal"))
		var tail_dir := str(p.get("tail_dir", "up_left" if (pi % 2 == 0) else "up_center"))
		var blbl: Label = null
		if b_txt != "":
			var bpan := Control.new()
			bpan.anchor_left = 0.04; bpan.anchor_right = 0.96
			bpan.anchor_top = 1.0; bpan.anchor_bottom = 1.0
			bpan.offset_top = -78 if not is_stacked else -72
			bpan.offset_bottom = -4
			bpan.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var bs_cap := b_style
			var td_cap := tail_dir
			bpan.draw.connect(func(): _draw_comic_speech_balloon(bpan, bs_cap, td_cap))

			var bmargin := MarginContainer.new()
			bmargin.set_anchors_preset(Control.PRESET_FULL_RECT)
			bmargin.add_theme_constant_override("margin_left", 10)
			bmargin.add_theme_constant_override("margin_right", 10)
			bmargin.add_theme_constant_override("margin_top", 16)
			bmargin.add_theme_constant_override("margin_bottom", 8)
			bpan.add_child(bmargin)

			blbl = Label.new()
			var spk_loc := _localize_speaker(spk, _lang)
			blbl.text = ("%s: \"%s\"" % [spk_loc, b_txt]) if spk_loc != "" else b_txt
			blbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			blbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			blbl.visible_characters = 0
			blbl.add_theme_font_override("font", _font_body)
			blbl.add_theme_font_size_override("font_size", 11 if is_stacked else 12)
			var b_text_col := Color(0.86, 0.97, 1.0) if b_style == "ghost" else (Color(1.0, 0.92, 0.80) if b_style == "shout" else Color(0.09, 0.06, 0.04))
			blbl.add_theme_color_override("font_color", b_text_col)
			bmargin.add_child(blbl)
			art_clip.add_child(bpan)

		# Narrator Caption Strip
		var cap_pan := PanelContainer.new()
		var cap_sb := StyleBoxFlat.new()
		cap_sb.bg_color = Color(0.13, 0.095, 0.06, 0.96)
		cap_sb.border_color = Color(accent.r, accent.g, accent.b, 0.75)
		cap_sb.set_border_width_all(1)
		cap_sb.set_corner_radius_all(4)
		cap_sb.set_content_margin_all(6)
		cap_pan.add_theme_stylebox_override("panel", cap_sb)
		vb.add_child(cap_pan)

		var cap_lbl := Label.new()
		cap_lbl.text = str(p.get("caption_cs" if _lang == "cs" else "caption_en", ""))
		cap_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cap_lbl.custom_minimum_size = Vector2(180, 38 if is_stacked else 44)
		cap_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cap_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		cap_lbl.add_theme_font_override("font", _font_quill if tpl == "FLASHBACK_TORN" else _font_body)
		cap_lbl.add_theme_font_size_override("font_size", 11 if is_stacked else 12)
		cap_lbl.add_theme_color_override("font_color", Color(0.95, 0.90, 0.78))
		cap_pan.add_child(cap_lbl)

		var ink_cover: ColorRect = null
		var ink_mat: ShaderMaterial = null
		if _sh_ink_reveal != null and not _is_headless:
			ink_cover = ColorRect.new()
			ink_cover.set_anchors_preset(Control.PRESET_FULL_RECT)
			ink_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
			ink_mat = ShaderMaterial.new()
			ink_mat.shader = _sh_ink_reveal
			ink_mat.set_shader_parameter("u_progress", 0.0)
			ink_mat.set_shader_parameter("u_direction", pi % 4)
			ink_mat.set_shader_parameter("u_edge_col", accent)
			ink_cover.material = ink_mat
			card.add_child(ink_cover)

		_panel_nodes.append({
			"card": card,
			"layers": layer_stack,
			"glint": glint_ctrl,
			"stamp": stamp_lbl,
			"bubble_lbl": blbl,
			"ink_cover": ink_cover,
			"ink_mat": ink_mat,
			"data": p,
			"base_rect": Rect2(),
		})


func _build_panel_art_stack(art_clip: Control, art_holder: Control, p: Dictionary, accent: Color, pi: int) -> Array[Dictionary]:
	var stack: Array[Dictionary] = []
	var pnum := pi + 1
	var dir_p := "res://assets/story/comics/%s" % _scene_id
	var l0_tex := _load_comic_tex("%s/p%d_L0_bg.png" % [dir_p, pnum])
	var l1_tex := _load_comic_tex("%s/p%d_L1_mid.png" % [dir_p, pnum])
	var l2_tex := _load_comic_tex("%s/p%d_L2_fx.png" % [dir_p, pnum])
	var em_tex := _load_comic_tex("%s/p%d_emissive.png" % [dir_p, pnum])
	var l3_tex := _load_comic_tex("%s/p%d_L3_fg.png" % [dir_p, pnum])

	if l0_tex == null:
		l0_tex = _load_comic_tex("%s/p%d.png" % [dir_p, pnum])
	if l0_tex == null:
		l0_tex = _load_comic_tex("res://assets/story/comics/%s_p%d.png" % [_scene_id, pnum])

	if l0_tex != null:
		var tr0 := _make_layer_tex_rect(l0_tex, false)
		art_clip.add_child(tr0)
		stack.append({"node": tr0, "depth": 0.35, "base_pos": Vector2.ZERO, "kb_zoom": 1.045, "kind": "L0"})

		if l1_tex != null:
			var tr1 := _make_layer_tex_rect(l1_tex, false)
			if _sh_puppet_sway != null and not _is_headless:
				var sm := ShaderMaterial.new()
				sm.shader = _sh_puppet_sway
				sm.set_shader_parameter("u_amp", 0.0042)
				sm.set_shader_parameter("u_speed", 1.7 + float(pi) * 0.2)
				tr1.material = sm
				_sway_mats.append(sm)
			art_clip.add_child(tr1)
			stack.append({"node": tr1, "depth": 0.72, "base_pos": Vector2.ZERO, "kb_zoom": 1.08, "kind": "L1"})

		for fx_tex in [l2_tex, em_tex]:
			if fx_tex != null:
				var tr2 := _make_layer_tex_rect(fx_tex, true)
				tr2.modulate = Color(1.0, 1.0, 1.0, 0.74)
				art_clip.add_child(tr2)
				stack.append({"node": tr2, "depth": 0.88, "base_pos": Vector2.ZERO, "kb_zoom": 1.07, "kind": "L2"})

		if l3_tex != null:
			var tr3 := _make_layer_tex_rect(l3_tex, false)
			tr3.offset_left = -10.0; tr3.offset_right = 10.0
			tr3.offset_top = -10.0; tr3.offset_bottom = 10.0
			art_holder.add_child(tr3)
			stack.append({"node": tr3, "depth": 1.25, "base_pos": Vector2(-10.0, -10.0), "kb_zoom": 1.03, "kind": "L3"})
	else:
		var cv := Control.new()
		cv.set_anchors_preset(Control.PRESET_FULL_RECT)
		var motif_cap: String = str(p.get("motif", "theodoric_lantern"))
		var idx_cap: int = pi
		cv.draw.connect(func(): _draw_comic_motif(cv, motif_cap, accent, idx_cap))
		art_clip.add_child(cv)
		stack.append({"node": cv, "depth": 0.45, "base_pos": Vector2.ZERO, "kb_zoom": 1.06, "kind": "PROC"})

	return stack


func _make_layer_tex_rect(tex: Texture2D, additive: bool) -> TextureRect:
	var tr := TextureRect.new()
	tr.set_anchors_preset(Control.PRESET_FULL_RECT)
	tr.texture = tex
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if additive:
		var cmat := CanvasItemMaterial.new()
		cmat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		tr.material = cmat
	return tr


func _compute_panel_rects(tpl: String, count: int, area: Vector2) -> Array[Rect2]:
	var rects: Array[Rect2] = []
	if count <= 0 or area.x < 40.0 or area.y < 40.0:
		return rects
	var gap := 10.0

	match tpl:
		"STACKED_SPLIT_4":
			if count == 4:
				var w_side := area.x * 0.29
				var w_mid := area.x - w_side * 2.0 - gap * 2.0
				var h_half := (area.y - gap) * 0.50
				rects.append(Rect2(Vector2(0.0, 0.0), Vector2(w_side, area.y)))
				rects.append(Rect2(Vector2(w_side + gap, 0.0), Vector2(w_mid, h_half)))
				rects.append(Rect2(Vector2(w_side + gap, h_half + gap), Vector2(w_mid, h_half)))
				rects.append(Rect2(Vector2(w_side + gap + w_mid + gap, 0.0), Vector2(w_side, area.y)))
			else:
				var w := (area.x - gap * float(count - 1)) / float(count)
				for i in range(count):
					rects.append(Rect2(Vector2(float(i) * (w + gap), 0.0), Vector2(w, area.y)))
		"SPLASH_HERO":
			if count == 3:
				var w_hero := area.x * 0.56
				var w_side := area.x - w_hero - gap
				var h_half := (area.y - gap) * 0.50
				rects.append(Rect2(Vector2.ZERO, Vector2(w_hero, area.y)))
				rects.append(Rect2(Vector2(w_hero + gap, 0.0), Vector2(w_side, h_half)))
				rects.append(Rect2(Vector2(w_hero + gap, h_half + gap), Vector2(w_side, h_half)))
			elif count == 2:
				var w_hero2 := area.x * 0.60
				var w_side2 := area.x - w_hero2 - gap
				rects.append(Rect2(Vector2.ZERO, Vector2(w_hero2, area.y)))
				rects.append(Rect2(Vector2(w_hero2 + gap, 0.0), Vector2(w_side2, area.y)))
			else:
				rects.append(Rect2(Vector2.ZERO, area))
		"FLASHBACK_TORN":
			if count == 5:
				var h_row := (area.y - gap) * 0.50
				var w_top := (area.x - gap * 2.0) / 3.0
				for ti in range(3):
					rects.append(Rect2(Vector2(float(ti) * (w_top + gap), 0.0), Vector2(w_top, h_row)))
				var w_bot := (area.x - gap) * 0.50
				for bi in range(2):
					rects.append(Rect2(Vector2(float(bi) * (w_bot + gap), h_row + gap), Vector2(w_bot, h_row)))
			elif count == 3:
				var w_l := area.x * 0.48
				var w_r := area.x - w_l - gap
				var h_h := (area.y - gap) * 0.50
				rects.append(Rect2(Vector2.ZERO, Vector2(w_l, area.y)))
				rects.append(Rect2(Vector2(w_l + gap, 0.0), Vector2(w_r, h_h)))
				rects.append(Rect2(Vector2(w_l + gap, h_h + gap), Vector2(w_r, h_h)))
			else:
				var w := (area.x - gap * float(count - 1)) / float(count)
				for i in range(count):
					rects.append(Rect2(Vector2(float(i) * (w + gap), 0.0), Vector2(w, area.y)))
		"STAIRCASE_4":
			var w := (area.x - gap * float(count - 1)) / float(count)
			for i in range(count):
				var frac := float(i + 1) / float(maxi(1, count))
				var h := area.y * lerpf(0.84, 1.0, frac)
				var y := (area.y - h) * (0.55 - 0.35 * frac)
				rects.append(Rect2(Vector2(float(i) * (w + gap), y), Vector2(w, h)))
		"DIAGONAL_SLASH":
			var w := (area.x - gap * float(count - 1)) / float(count)
			for i in range(count):
				var y_off := 0.0 if (i % 2 == 0) else 8.0
				rects.append(Rect2(Vector2(float(i) * (w + gap), y_off), Vector2(w, area.y - 10.0)))
		"MID_BATTLE_CUTIN":
			var w := (area.x - gap * float(count - 1)) / float(count)
			for i in range(count):
				rects.append(Rect2(Vector2(float(i) * (w + gap), 0.0), Vector2(w, area.y)))
		_:
			var w := (area.x - gap * float(count - 1)) / float(count)
			for i in range(count):
				rects.append(Rect2(Vector2(float(i) * (w + gap), 0.0), Vector2(w, area.y)))
	return rects


func _layout_panels() -> void:
	if not is_instance_valid(_stage_area) or _panel_nodes.is_empty():
		return
	var area := _stage_area.size
	if area.x < 40.0 or area.y < 40.0:
		return
	var tpl := str(_scene.get("template", "STACKED_SPLIT_4"))
	var rects := _compute_panel_rects(tpl, _panel_nodes.size(), area)
	for i in range(mini(rects.size(), _panel_nodes.size())):
		var r := rects[i]
		var card := _panel_nodes[i]["card"] as PanelContainer
		if is_instance_valid(card):
			card.position = r.position
			card.size = r.size
			card.pivot_offset = r.size * 0.5
		_panel_nodes[i]["base_rect"] = r
	if is_instance_valid(_page_pan):
		_page_base_pos = _page_pan.position


func _reveal_next_panel() -> void:
	_panel_idx += 1
	var panels: Array = _scene.get("panels", [])
	if _panel_idx >= _panel_nodes.size() or _panel_idx >= panels.size():
		stop_scene()
		return
	var entry: Dictionary = _panel_nodes[_panel_idx]
	var card: PanelContainer = entry["card"] as PanelContainer
	var stamp: Label = entry.get("stamp", null) as Label
	var blbl: Label = entry.get("bubble_lbl", null) as Label
	var ink_mat: ShaderMaterial = entry.get("ink_mat", null) as ShaderMaterial
	var pdata: Dictionary = entry["data"]
	var base_r: Rect2 = entry.get("base_rect", Rect2(card.position, card.size))
	_panel_timer = float(pdata.get("dur", 3.0))

	var sfx_k := str(pdata.get("sfx", ""))
	if not _is_headless:
		if sfx_k != "":
			sfx_requested.emit(sfx_k)
		var stamp_u := str(pdata.get("stamp", "")).to_upper()
		if "CRACK" in stamp_u or "SHATTER" in stamp_u or "BREAK" in stamp_u:
			sfx_requested.emit("comic_seal_crack")
		elif "SHING" in stamp_u or "CLINK" in stamp_u or "CLANG" in stamp_u:
			sfx_requested.emit("comic_shing")
		elif "SLAM" in stamp_u or "THUD" in stamp_u or "DEAL" in stamp_u:
			sfx_requested.emit("comic_wooden_slam")

	_focus_panel_visuals(_panel_idx)
	_update_confirm_footer()

	var tpl := str(_scene.get("template", "STACKED_SPLIT_4"))
	var enter_style := str(pdata.get("enter_style", DEFAULT_ENTERS[_panel_idx % DEFAULT_ENTERS.size()]))
	var end_tilt := -0.8 if (_panel_idx % 2 == 0) else 0.8
	if tpl == "DIAGONAL_SLASH" or tpl == "MID_BATTLE_CUTIN":
		end_tilt *= 2.0
	elif tpl in ["STACKED_SPLIT_4", "SPLASH_HERO", "FLASHBACK_TORN"]:
		end_tilt *= 0.6

	var start_off := Vector2.ZERO
	var start_sc := Vector2(0.94, 0.94)
	var start_rot := end_tilt * 2.0
	match enter_style:
		"slide_left":
			start_off = Vector2(-220.0, 0.0)
			start_sc = Vector2(0.96, 0.96)
			start_rot = -2.2
			if not _is_headless:
				sfx_requested.emit("comic_ink_brush")
		"slash_right":
			start_off = Vector2(240.0, -28.0)
			start_sc = Vector2(0.95, 0.95)
			start_rot = 3.2
			_slash_fx_timer = 0.30
			_slash_rect = base_r
			if not _is_headless:
				sfx_requested.emit("comic_whoosh")
		"drop_top":
			start_off = Vector2(0.0, -170.0)
			start_sc = Vector2(0.96, 0.96)
			start_rot = 0.0
			if not _is_headless:
				sfx_requested.emit("comic_ink_brush")
		"rise_bottom":
			start_off = Vector2(0.0, 175.0)
			start_sc = Vector2(0.95, 0.95)
			start_rot = 0.0
			if not _is_headless:
				sfx_requested.emit("comic_ink_brush")
		"zoom_punch":
			start_off = Vector2.ZERO
			start_sc = Vector2(0.68, 0.68)
			start_rot = end_tilt * 2.5
			if not _is_headless:
				sfx_requested.emit("comic_wooden_slam")

	card.pivot_offset = card.size * 0.5
	card.position = base_r.position + start_off
	card.rotation_degrees = start_rot
	card.scale = start_sc
	var tw := card.create_tween()
	tw.set_parallel(true)
	tw.tween_property(card, "modulate:a", 1.0, 0.22)
	tw.tween_property(card, "position", base_r.position, 0.38).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(card, "scale", Vector2.ONE, 0.38).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(card, "rotation_degrees", end_tilt, 0.36)

	if is_instance_valid(ink_mat):
		ink_mat.set_shader_parameter("u_progress", 0.0)
		var itw := card.create_tween()
		itw.tween_method(func(v: float):
			if is_instance_valid(ink_mat):
				ink_mat.set_shader_parameter("u_progress", v),
			0.0, 1.0, 0.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	var layer_stack: Array = entry.get("layers", [])
	for ld_v in layer_stack:
		var ld: Dictionary = ld_v
		var lnode := ld["node"] as Control
		if is_instance_valid(lnode):
			lnode.pivot_offset = lnode.size * 0.5
			var kb_z := float(ld.get("kb_zoom", 1.06))
			var kb := lnode.create_tween()
			kb.tween_property(lnode, "scale", Vector2(kb_z, kb_z), _panel_timer + 0.5).set_trans(Tween.TRANS_SINE)

	if is_instance_valid(blbl):
		if _bubble_tween and _bubble_tween.is_valid():
			_bubble_tween.kill()
		var total_chars := blbl.get_total_character_count()
		blbl.visible_characters = 0
		var b_dur := clampf(float(total_chars) / 52.0, 0.35, 1.55)
		_bubble_tween = blbl.create_tween()
		_bubble_tween.tween_interval(0.18)
		_bubble_tween.tween_property(blbl, "visible_characters", total_chars, b_dur)

	var has_impact := bool(pdata.get("impact_frame", false)) or bool(pdata.get("shake", false))
	if has_impact:
		_shake_style = str(pdata.get("shake_style", DEFAULT_SHAKES[_panel_idx % DEFAULT_SHAKES.size()]))
		_shake_timer = 0.32
		_shake_amp = 10.5 if bool(pdata.get("impact_frame", false)) else 6.0
		if bool(pdata.get("impact_frame", false)) and not _embedded:
			_impact_timer = 0.075
			if is_instance_valid(_post_mat):
				_post_mat.set_shader_parameter("u_impact_invert", 1.0)
		_spawn_impact_sparks()

	if is_instance_valid(stamp):
		stamp.pivot_offset = stamp.size * 0.5
		var stw := stamp.create_tween()
		stw.tween_interval(0.16)
		stw.tween_property(stamp, "scale", Vector2(1.06, 1.06), 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _focus_panel_visuals(active_idx: int) -> void:
	for i in range(_panel_nodes.size()):
		var c := _panel_nodes[i]["card"] as PanelContainer
		if not is_instance_valid(c):
			continue
		if i < active_idx:
			c.modulate = Color(0.80, 0.78, 0.76, 1.0)
		elif i == active_idx:
			c.modulate = Color(1.0, 1.0, 1.0, c.modulate.a)


func _spawn_impact_sparks() -> void:
	var pal: Dictionary = _scene.get("palette", {})
	var accent: Color = pal.get("accent", Color(1.0, 0.85, 0.35))
	for _i in range(16):
		var ang := _rng.randf_range(0.0, TAU)
		var spd := _rng.randf_range(160.0, 420.0)
		_burst_pts.append({
			"x": _rng.randf_range(0.28, 0.72),
			"y": _rng.randf_range(0.25, 0.65),
			"vx": cos(ang) * spd,
			"vy": sin(ang) * spd,
			"life": 0.45,
			"max_life": 0.45,
			"sz": _rng.randf_range(3.0, 7.0),
			"col": accent,
		})


func _gui_input(event: InputEvent) -> void:
	if not _playing:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		advance_or_finish()
		accept_event()


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not _playing:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var ke := event as InputEventKey
		var panels: Array = _scene.get("panels", [])
		var is_last := (_panel_idx >= panels.size() - 1)
		if ke.keycode == KEY_ESCAPE:
			if _dev_controls or is_last:
				stop_scene()
			get_viewport().set_input_as_handled()
		elif ke.keycode == KEY_SPACE or ke.keycode == KEY_ENTER or ke.keycode == KEY_RIGHT:
			if _dev_controls or is_last or ke.keycode != KEY_RIGHT:
				advance_or_finish()
			get_viewport().set_input_as_handled()
		elif ke.keycode == KEY_LEFT:
			if _dev_controls:
				prev_panel()
			get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not visible or not _playing:
		return
	var dt := minf(delta, 0.05)
	_fx_time += dt

	for sm in _sway_mats:
		if is_instance_valid(sm):
			sm.set_shader_parameter("u_time", _fx_time)
	if is_instance_valid(_post_mat):
		_post_mat.set_shader_parameter("u_time", _fx_time)
		if _impact_timer > 0.0:
			_impact_timer = maxf(0.0, _impact_timer - dt)
			if _impact_timer <= 0.0:
				_post_mat.set_shader_parameter("u_impact_invert", 0.0)

	if _slash_fx_timer > 0.0:
		_slash_fx_timer = maxf(0.0, _slash_fx_timer - dt)

	if not _is_headless:
		var vp_sz := get_viewport_rect().size
		if vp_sz.x > 10.0 and vp_sz.y > 10.0:
			var m_pos := get_viewport().get_mouse_position()
			var m_valid := is_finite(m_pos.x) and is_finite(m_pos.y) and m_pos.x >= 0.0 and m_pos.x <= vp_sz.x and m_pos.y >= 0.0 and m_pos.y <= vp_sz.y
			var m_norm := ((m_pos / vp_sz) - Vector2(0.5, 0.5)) if m_valid else Vector2.ZERO
			m_norm = Vector2(clampf(m_norm.x, -0.5, 0.5), clampf(m_norm.y, -0.5, 0.5))
			for i in range(_panel_nodes.size()):
				var entry: Dictionary = _panel_nodes[i]
				for ld_v in entry.get("layers", []):
					var ld: Dictionary = ld_v
					var lnode := ld["node"] as Control
					if is_instance_valid(lnode):
						var base_p: Vector2 = ld.get("base_pos", Vector2.ZERO)
						var depth := float(ld.get("depth", 0.5))
						var idle_sway := Vector2(sin(_fx_time * 1.15 + float(i)) * 2.2, cos(_fx_time * 0.88 + depth * 2.0) * 1.5) * depth
						var target := base_p - m_norm * (12.0 * depth) + idle_sway
						lnode.position = lnode.position.lerp(target, minf(1.0, dt * 8.0))

	# 4 Distinct Directional Shake Curves
	if is_instance_valid(_page_pan):
		if _shake_timer > 0.0:
			_shake_timer = maxf(0.0, _shake_timer - dt)
			var u := _shake_timer / 0.32
			var env := _shake_amp * u * u
			var off := Vector2.ZERO
			match _shake_style:
				"vertical_slam":
					off = Vector2(sin(_fx_time * 38.0) * env * 0.18, sin(_fx_time * 52.0) * env)
				"diagonal_slash_kick":
					var dir_s := sin(_fx_time * 48.0) * env
					off = Vector2(dir_s * 0.85, -dir_s * 0.65)
				"subtle_tremor":
					off = Vector2(sin(_fx_time * 60.0), cos(_fx_time * 53.0)) * (env * 0.45)
				_:
					off = Vector2(sin(_fx_time * 54.0) * env, cos(_fx_time * 34.0) * env * 0.25)
			_page_pan.position = _page_base_pos + off
		elif _page_base_pos != Vector2.ZERO:
			_page_pan.position = _page_pan.position.lerp(_page_base_pos, minf(1.0, dt * 14.0))

	for p in _weather_pts:
		p["x"] = fmod(float(p["x"]) + float(p["vx"]) * dt + 1.0, 1.0)
		p["y"] = fmod(float(p["y"]) + float(p["vy"]) * dt + 1.0, 1.0)
	var alive_sparks: Array[Dictionary] = []
	var sz := size
	for sp in _burst_pts:
		var lf := float(sp["life"]) - dt
		if lf > 0.0 and sz.x > 10.0 and sz.y > 10.0:
			sp["life"] = lf
			sp["x"] = float(sp["x"]) + (float(sp["vx"]) * dt) / sz.x
			sp["y"] = float(sp["y"]) + (float(sp["vy"]) * dt) / sz.y
			alive_sparks.append(sp)
	_burst_pts = alive_sparks

	if is_instance_valid(_weather_ctrl):
		_weather_ctrl.queue_redraw()
	for pn in _panel_nodes:
		var gl := pn.get("glint", null) as Control
		if is_instance_valid(gl):
			gl.queue_redraw()
		for ld_v in pn.get("layers", []):
			var ld: Dictionary = ld_v
			if str(ld.get("kind", "")) == "PROC":
				var a := ld["node"] as Control
				if is_instance_valid(a):
					a.queue_redraw()

	if _auto_advance:
		var panels: Array = _scene.get("panels", [])
		var is_last := (_panel_idx >= panels.size() - 1)
		if _dev_controls or not is_last:
			_panel_timer -= dt
			if _panel_timer <= 0.0:
				advance_or_finish()


func _init_weather(kind: String) -> void:
	_weather_pts.clear()
	var count := 48 if kind in ["rain", "sand", "embers"] else 26
	for _i in range(count):
		var vx := -0.09 if kind in ["rain", "lightning"] else (0.19 if kind == "sand" else _rng.randf_range(-0.04, 0.04))
		var vy := 0.58 if kind in ["rain", "lightning"] else (-0.09 if kind in ["embers", "smoke"] else _rng.randf_range(-0.03, 0.05))
		_weather_pts.append({
			"x": _rng.randf(),
			"y": _rng.randf(),
			"vx": vx,
			"vy": vy,
			"sz": _rng.randf_range(2.0, 6.0),
			"kind": kind,
		})


func _draw_weather() -> void:
	var sz := size
	if sz.x < 10.0 or sz.y < 10.0:
		return
	for p in _weather_pts:
		var pos := Vector2(float(p["x"]) * sz.x, float(p["y"]) * sz.y)
		var kind := str(p["kind"])
		var s := float(p["sz"])
		if kind == "rain" or kind == "lightning":
			_weather_ctrl.draw_line(pos, pos + Vector2(-4.0, 17.0), Color(0.68, 0.86, 1.0, 0.28), 1.3)
		elif kind == "sand":
			_weather_ctrl.draw_circle(pos, s * 0.65, Color(0.96, 0.78, 0.36, 0.30))
		elif kind == "embers":
			_weather_ctrl.draw_circle(pos, s * 0.75, Color(1.0, 0.54, 0.16, 0.48))
		elif kind == "smoke":
			_weather_ctrl.draw_circle(pos, s * 3.2, Color(0.72, 0.70, 0.76, 0.09))
		elif kind == "sun":
			_weather_ctrl.draw_circle(pos, s * 0.90, Color(1.0, 0.92, 0.48, 0.42))

	if _slash_fx_timer > 0.0 and is_instance_valid(_stage_area):
		var sr := _slash_rect
		var base_ofs := _stage_area.global_position - global_position
		var p_a := base_ofs + Vector2(sr.end.x + 28.0, sr.position.y - 24.0)
		var p_b := base_ofs + Vector2(sr.position.x - 28.0, sr.end.y + 24.0)
		var u := _slash_fx_timer / 0.30
		_weather_ctrl.draw_line(p_a, p_b, Color(1.0, 0.92, 0.44, u * 0.65), 14.0 * u, true)
		_weather_ctrl.draw_line(p_a, p_b, Color(1.0, 1.0, 1.0, u * 0.95), 4.0 * u, true)

	for sp in _burst_pts:
		var pos := Vector2(float(sp["x"]) * sz.x, float(sp["y"]) * sz.y)
		var ratio := clampf(float(sp["life"]) / float(sp["max_life"]), 0.0, 1.0)
		var col: Color = sp["col"]
		_weather_ctrl.draw_circle(pos, float(sp["sz"]) * ratio, Color(col.r, col.g, col.b, ratio * 0.9))


func _draw_panel_ornament_and_glint(cv: Control, accent: Color, idx: int) -> void:
	var s := cv.size
	if s.x < 24.0 or s.y < 24.0:
		return
	var ink_dark := Color(0.03, 0.02, 0.015, 0.85)
	var rim := Color(accent.r, accent.g, accent.b, 0.48)
	var rim_soft := Color(accent.r, accent.g, accent.b, 0.24)
	cv.draw_rect(Rect2(Vector2(3, 3), s - Vector2(6, 6)), ink_dark, false, 2.2)
	cv.draw_rect(Rect2(Vector2(6, 6), s - Vector2(12, 12)), rim, false, 1.3)
	cv.draw_rect(Rect2(Vector2(10, 10), s - Vector2(20, 20)), rim_soft, false, 0.9)

	# Hand-engraved woodcut corner filigree & corner burin hatch ticks
	for corner in [Vector2(9, 9), Vector2(s.x - 9, 9), Vector2(9, s.y - 9), Vector2(s.x - 9, s.y - 9)]:
		cv.draw_circle(corner, 3.2, ink_dark)
		cv.draw_circle(corner, 2.1, Color(accent.r, accent.g, accent.b, 0.82))
	var tick_step := 18.0
	var tx := 22.0
	while tx < s.x - 22.0:
		cv.draw_line(Vector2(tx, 6.0), Vector2(tx, 9.0), rim_soft, 1.0)
		cv.draw_line(Vector2(tx, s.y - 6.0), Vector2(tx, s.y - 9.0), rim_soft, 1.0)
		tx += tick_step

	var period := 5.6
	var phase := fmod(_fx_time + float(idx) * 1.45, period)
	if phase < 0.75:
		var t := phase / 0.75
		var cx := lerpf(-0.25 * s.x, 1.25 * s.x, t)
		var sw := 44.0
		var poly := PackedVector2Array([
			Vector2(cx - sw, 0.0), Vector2(cx + sw * 0.4, 0.0),
			Vector2(cx - sw * 0.4 + s.y * 0.35, s.y), Vector2(cx - sw * 1.4 + s.y * 0.35, s.y),
		])
		var a := sin(t * PI) * 0.14
		cv.draw_colored_polygon(poly, Color(accent.r, accent.g, accent.b, a))


func _draw_comic_motif(cv: Control, motif: String, accent: Color, _idx: int) -> void:
	var s := cv.size
	if s.x < 20.0 or s.y < 20.0:
		return
	var bg_c := Color(0.11, 0.085, 0.068)
	if motif == "sepia_flashback":
		bg_c = Color(0.22, 0.17, 0.11)
	elif motif == "sunrise_tavern":
		bg_c = Color(0.26, 0.18, 0.09)
	cv.draw_rect(Rect2(Vector2.ZERO, s), bg_c)

	var c := Vector2(s.x * 0.5, s.y * 0.44)
	var ink := Color(0.04, 0.03, 0.025)
	var pulse := 0.88 + 0.12 * sin(_fx_time * 3.4)

	cv.draw_circle(c, minf(s.x, s.y) * 0.48 * pulse, Color(accent.r, accent.g, accent.b, 0.13))
	cv.draw_circle(c, minf(s.x, s.y) * 0.28 * pulse, Color(accent.r, accent.g, accent.b, 0.18))
	for hy in range(6, int(s.y), 12):
		cv.draw_line(Vector2(0, float(hy)), Vector2(s.x, float(hy)), Color(0.04, 0.03, 0.025, 0.30), 1.0)

	match motif:
		"rain_tavern", "sunrise_tavern":
			var glow_col := Color(1.0, 0.86, 0.42, 0.62) if motif == "sunrise_tavern" else Color(0.45, 0.72, 0.95, 0.28)
			cv.draw_rect(Rect2(c.x - 62, c.y - 78, 124, 146), Color(0.14, 0.10, 0.07, 0.65), false, 3.0)
			cv.draw_rect(Rect2(c.x - 56, c.y - 72, 112, 134), glow_col)
			cv.draw_rect(Rect2(c.x - 56, c.y - 72, 112, 134), ink, false, 4.5)
			cv.draw_line(Vector2(c.x, c.y - 72), Vector2(c.x, c.y + 62), ink, 3.0)
			cv.draw_line(Vector2(c.x - 56, c.y - 4), Vector2(c.x + 56, c.y - 4), ink, 3.0)
			for gx in range(-48, 52, 16):
				cv.draw_line(Vector2(c.x + float(gx), c.y - 72), Vector2(c.x + float(gx) - 18.0, c.y + 62), Color(accent.r, accent.g, accent.b, 0.12), 1.4)
		"spirko_lantern", "theodoric_lantern", "sepia_flashback":
			cv.draw_circle(c + Vector2(38, -10), 48.0 * pulse, Color(accent.r, accent.g, accent.b, 0.32))
			cv.draw_circle(c + Vector2(38, -10), 26.0 * pulse, Color(1.0, 0.92, 0.56, 0.26))
			cv.draw_colored_polygon(PackedVector2Array([
				c + Vector2(-48, 78), c + Vector2(-34, -8), c + Vector2(34, -8), c + Vector2(48, 78)
			]), Color(0.13, 0.12, 0.15))
			cv.draw_circle(c + Vector2(0, -26), 22.0, Color(0.84, 0.74, 0.58))
			cv.draw_colored_polygon(PackedVector2Array([
				c + Vector2(-36, -34), c + Vector2(0, -80), c + Vector2(36, -34)
			]), ink)
			cv.draw_circle(c + Vector2(-7, -27), 3.0, accent)
			cv.draw_circle(c + Vector2(7, -27), 3.0, accent)
			cv.draw_rect(Rect2(c.x + 28, c.y - 16, 20, 30), Color(accent.r, accent.g, accent.b, 0.92))
			cv.draw_rect(Rect2(c.x + 28, c.y - 16, 20, 30), ink, false, 2.2)
		"five_seals", "seal_crack":
			cv.draw_arc(c, 54.0, 0.0, TAU, 40, Color(accent.r, accent.g, accent.b, 0.30), 1.5, true)
			for si in range(5):
				var ang := float(si) * (TAU / 5.0) - PI * 0.5
				var p := c + Vector2(cos(ang), sin(ang)) * 54.0
				cv.draw_circle(p, 21.0, Color(accent.r, accent.g, accent.b, 0.22))
				cv.draw_circle(p, 19.0, Color(accent.r, accent.g, accent.b, 0.76))
				cv.draw_arc(p, 19.0, 0.0, TAU, 24, ink, 2.5)
			if motif == "seal_crack":
				cv.draw_line(c + Vector2(-58, -62), c + Vector2(58, 62), Color(1.0, 0.94, 0.58), 4.5)
				cv.draw_line(c + Vector2(-30, -10), c + Vector2(22, -48), Color(1.0, 0.94, 0.58), 2.5)
		"deal_cards":
			for ci in range(4):
				var off := (float(ci) - 1.5) * 28.0
				cv.draw_set_transform(c + Vector2(off, absf(off) * 0.2), (float(ci) - 1.5) * 0.16, Vector2.ONE)
				cv.draw_rect(Rect2(-24, -36, 48, 72), Color(0.90, 0.84, 0.70))
				cv.draw_rect(Rect2(-24, -36, 48, 72), ink, false, 3.0)
				cv.draw_rect(Rect2(-18, -30, 36, 60), accent, false, 2.0)
				cv.draw_circle(Vector2.ZERO, 9.0, ink)
				cv.draw_circle(Vector2.ZERO, 5.5, accent)
			cv.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"lighthouse_flame":
			cv.draw_colored_polygon(PackedVector2Array([
				c + Vector2(-26, 74), c + Vector2(-14, -46), c + Vector2(14, -46), c + Vector2(26, 74)
			]), Color(0.76, 0.68, 0.54))
			cv.draw_polyline(PackedVector2Array([
				c + Vector2(-26, 74), c + Vector2(-14, -46), c + Vector2(14, -46), c + Vector2(26, 74)
			]), ink, 3.0)
			cv.draw_circle(c + Vector2(0, -56), 24.0 * pulse, Color(accent.r, accent.g, accent.b, 0.72))
			cv.draw_line(c + Vector2(0, -56), c + Vector2(-95, -90), Color(accent.r, accent.g, accent.b, 0.35), 14.0)
			cv.draw_line(c + Vector2(0, -56), c + Vector2(95, -90), Color(accent.r, accent.g, accent.b, 0.35), 14.0)
		"roman_wall":
			cv.draw_rect(Rect2(c.x - 86, c.y + 4, 172, 68), Color(0.54, 0.44, 0.36))
			cv.draw_rect(Rect2(c.x - 86, c.y + 4, 172, 68), ink, false, 3.5)
			for bi in range(5):
				var bx := c.x - 78.0 + float(bi) * 34.0
				cv.draw_rect(Rect2(bx, c.y - 16, 22, 20), Color(0.54, 0.44, 0.36))
				cv.draw_rect(Rect2(bx, c.y - 16, 22, 20), ink, false, 2.5)
		"venetian_mask":
			cv.draw_colored_polygon(PackedVector2Array([
				c + Vector2(-62, -16), c + Vector2(-22, -34), c + Vector2(0, -18), c + Vector2(22, -34), c + Vector2(62, -16),
				c + Vector2(46, 26), c + Vector2(0, 12), c + Vector2(-46, 26)
			]), Color(0.95, 0.80, 0.34))
			cv.draw_circle(c + Vector2(-24, -6), 11.0, ink)
			cv.draw_circle(c + Vector2(24, -6), 11.0, ink)
			cv.draw_circle(c + Vector2(-24, -6), 4.0, accent)
			cv.draw_circle(c + Vector2(24, -6), 4.0, accent)
		"ship_broadside":
			cv.draw_colored_polygon(PackedVector2Array([
				c + Vector2(-84, 12), c + Vector2(84, 12), c + Vector2(64, 58), c + Vector2(-64, 58)
			]), Color(0.28, 0.20, 0.14))
			cv.draw_rect(Rect2(c.x - 4, c.y - 76, 8, 88), ink)
			cv.draw_colored_polygon(PackedVector2Array([
				c + Vector2(-38, -68), c + Vector2(44, -68), c + Vector2(36, -6), c + Vector2(-32, -6)
			]), Color(0.88, 0.84, 0.74))
			for ci in range(4):
				cv.draw_circle(c + Vector2(-42.0 + float(ci) * 28.0, 32.0), 6.0, accent)
		"prison_bars":
			cv.draw_rect(Rect2(c.x - 76, c.y - 68, 152, 136), Color(0.14, 0.16, 0.20))
			for pi in range(6):
				var px := c.x - 60.0 + float(pi) * 24.0
				cv.draw_line(Vector2(px, c.y - 68), Vector2(px, c.y + 68), Color(0.70, 0.76, 0.84), 5.0)
			cv.draw_rect(Rect2(c.x - 76, c.y - 68, 152, 136), ink, false, 4.0)
		_:
			for ri in range(14):
				var ra := float(ri) * (TAU / 14.0) + _fx_time * 0.12
				cv.draw_line(c, c + Vector2(cos(ra), sin(ra)) * 130.0, Color(accent.r, accent.g, accent.b, 0.20), 2.0)
			cv.draw_circle(c, 50.0, Color(accent.r, accent.g, accent.b, 0.84))
			cv.draw_arc(c, 50.0, 0.0, TAU, 36, ink, 4.0)
			cv.draw_arc(c, 36.0, 0.0, TAU, 28, Color(0.98, 0.92, 0.72), 2.5)
