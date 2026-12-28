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
const CampaignNarrativeDirectorScript := preload("res://scripts/campaign/campaign_narrative_director.gd")
const Catalog := preload("res://scripts/lialo_catalog.gd")
const Toon := preload("res://scripts/toon_style.gd")
const ResourceStreamer := preload("res://scripts/core/resource_streamer.gd")
const LialoTheme := preload("res://scripts/ui/lialo_theme.gd")
const UiMotion := preload("res://scripts/ui/ui_motion.gd")

const FONT_DISP_PATH := "res://assets/fonts/LialoDisplay.ttf"
const FONT_BODY_PATH := "res://assets/fonts/LialoBody.ttf"

const SHADER_INK_REVEAL := "res://shaders/comic_ink_reveal.gdshader"
const SHADER_WOODCUT_POST := "res://shaders/comic_woodcut_post.gdshader"
const SHADER_PUPPET_SWAY := "res://shaders/comic_puppet_sway.gdshader"
const SHADER_PANEL_GRADE := "res://shaders/comic_panel_grade.gdshader"

# v0.5.0 Art Renaissance comic typography (sizes at the 1366x768 base canvas; canvas_items stretch scales them).
const BUBBLE_FONT := 15
const BUBBLE_FONT_LARGE := 18
const CAPTION_FONT := 14
const CAPTION_FONT_LARGE := 17
const SPEAKER_FONT := 12
const PANEL_GUTTER := 14.0
const INK := Color(0.071, 0.051, 0.031)

const DEFAULT_ENTERS := ["slide_left", "drop_top", "slash_right", "rise_bottom", "zoom_punch"]
const DEFAULT_SHAKES := ["horizontal_jolt", "vertical_slam", "diagonal_slash_kick", "subtle_tremor"]

var _font_disp: Font
var _font_body: Font

var _sh_ink_reveal: Shader
var _sh_woodcut_post: Shader
var _sh_puppet_sway: Shader
var _sh_panel_grade: Shader
var _grade_mats: Array[ShaderMaterial] = []
var _slots_ctrl: Control
var _grade_impact_on: bool = false

var _scene_id: String = ""
var _scene: Dictionary = {}
var _lang: String = "en"
var _auto_advance: bool = false
var _embedded: bool = false
var _dev_controls: bool = false
var _large_text: bool = false
var _is_monochrome: bool = false
var _playing: bool = false
var _panel_idx: int = -1
var _panel_timer: float = 0.0
var _panel_elapsed: float = 0.0
var _fx_time: float = 0.0
var _is_headless: bool = false
var _vo_player: AudioStreamPlayer
var _anim_frame_cache: Dictionary = {}
var _active_anim_overlays: Array[Dictionary] = []
var _shake_timer: float = 0.0
var _shake_amp: float = 0.0
var _shake_style: String = "horizontal_jolt"
var _impact_timer: float = 0.0
var _slash_fx_timer: float = 0.0
var _slash_rect: Rect2 = Rect2()
var _bubble_tween: Tween
var _panel_tween: Tween

var _bg_rect: ColorRect
var _margin_node: MarginContainer
var _page_pan: PanelContainer
var _page_pan_default_style: StyleBoxFlat
var _page_base_pos: Vector2 = Vector2.ZERO
var _hdr_box: HBoxContainer
var _footer_box: HBoxContainer
var _cinema_cap_layer: Control
var _cinema_cap_lbl: Label
var _cinema_cap_tween: Tween
var _cinema_fx_ctrl: Control
var _cinema_continue_btn: Button
var _cinema_hint_lbl: Label
var _advance_cooldown: float = 0.0
var _active_fx_profile: String = "none"
var _fx_seeds: Array[Dictionary] = []
var _cinema_comet_items: Array[Dictionary] = []
var _cinema_sky_pan_items: Array[Dictionary] = []
var _cinema_fullframe_loops: Dictionary = {}
var _cinema_fullframe_last_idx: int = -1
var _skip_hold_layer: Control
var _skip_hold_bar: ProgressBar
var _skip_hold_sec: float = 0.0
const SKIP_HOLD_DURATION: float = 4.0
const ENTRY_BRIDGE_DURATION: float = 1.4
const ENTRY_BRIDGE_DURATION_REDUCED: float = 0.25
const ENTRY_BRIDGE_FADE_OUT: float = 0.35
const ENTRY_EMBLEM_PATH := "res://assets/lobby/title_lialo.png"
var _is_fullscreen_cinema: bool = false
var _playing_custom_bgm: bool = false
var _entry_bridge_active: bool = false
var _entry_bridge_committed: bool = false
var _bridge_bgm_started: bool = false
var _skip_next_page_fade: bool = false
var _entry_bridge_layer: Control
var _entry_bridge_tween: Tween
var _entry_bridge_args: Dictionary = {}
var _act_pill: Label
var _title_lbl: Label
var _progress_lbl: Label
var _confirm_btn: Button
var _prev_btn: Button
var _next_btn: Button
var _auto_btn: Button
var _skip_btn: Button
var _stage_area: Control
var _folio_ornament: Control
var _weather_ctrl: Control
var _post_rect: ColorRect
var _post_mat: ShaderMaterial
var shader_free_mode: bool = true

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

	_font_disp = LialoTheme.display_font()
	_font_body = LialoTheme.body_font()

	if ResourceLoader.exists(SHADER_INK_REVEAL):
		_sh_ink_reveal = load(SHADER_INK_REVEAL) as Shader
	if ResourceLoader.exists(SHADER_WOODCUT_POST):
		_sh_woodcut_post = load(SHADER_WOODCUT_POST) as Shader
	if ResourceLoader.exists(SHADER_PUPPET_SWAY):
		_sh_puppet_sway = load(SHADER_PUPPET_SWAY) as Shader
	if ResourceLoader.exists(SHADER_PANEL_GRADE):
		_sh_panel_grade = load(SHADER_PANEL_GRADE) as Shader

	_build_shell()
	_vo_player = AudioStreamPlayer.new()
	_vo_player.name = "ComicVoiceoverPlayer"
	add_child(_vo_player)


func _build_shell() -> void:
	_bg_rect = ColorRect.new()
	_bg_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg_rect.color = Color(0.055, 0.044, 0.036, 0.96)
	_bg_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_bg_rect)

	var margin := MarginContainer.new()
	_margin_node = margin
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 16)
	add_child(margin)

	_page_pan = PanelContainer.new()
	_page_pan_default_style = LialoTheme.make_panel_style(Color(0.095, 0.075, 0.056, 0.98), LialoTheme.BORDER_GOLD, 3, 12, 14, 14)
	_page_pan.add_theme_stylebox_override("panel", _page_pan_default_style)
	margin.add_child(_page_pan)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 0)
	_page_pan.add_child(vb)

	var hdr := HBoxContainer.new()
	_hdr_box = hdr
	hdr.add_theme_constant_override("separation", 8)
	vb.add_child(hdr)

	_act_pill = Label.new()
	_act_pill.custom_minimum_size = Vector2(150, 30)
	_act_pill.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_act_pill.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_act_pill.add_theme_font_override("font", _font_disp)
	_act_pill.add_theme_font_size_override("font_size", 12)
	_act_pill.add_theme_color_override("font_color", Color(0.96, 0.86, 0.56))
	_act_pill.add_theme_stylebox_override("normal", LialoTheme.make_pill_style(Color(0.16, 0.11, 0.07, 0.95), LialoTheme.BORDER_GOLD, 6, 5, 5))
	hdr.add_child(_act_pill)

	_title_lbl = Label.new()
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_lbl.clip_text = true
	_title_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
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

	# Outlines of panels still to come, so the page reads as one composed spread.
	_slots_ctrl = Control.new()
	_slots_ctrl.set_anchors_preset(Control.PRESET_FULL_RECT)
	_slots_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slots_ctrl.draw.connect(_draw_upcoming_slots)
	_stage_area.add_child(_slots_ctrl)

	_folio_ornament = Control.new()
	_folio_ornament.set_anchors_preset(Control.PRESET_FULL_RECT)
	_folio_ornament.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_folio_ornament.visible = false
	_folio_ornament.draw.connect(_draw_solo_folio_ornament)
	_stage_area.add_child(_folio_ornament)

	# Bottom Confirmation Bar — lets player read bubbles & captions at leisure and explicitly Confirm
	var footer_hb := HBoxContainer.new()
	_footer_box = footer_hb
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
	LialoTheme.apply_button(_confirm_btn, LialoTheme.BORDER_GOLD_BRIGHT, true, 14, 8)
	_confirm_btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	_confirm_btn.pressed.connect(advance_or_finish)
	footer_hb.add_child(_confirm_btn)

	_weather_ctrl = Control.new()
	_weather_ctrl.set_anchors_preset(Control.PRESET_FULL_RECT)
	_weather_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_weather_ctrl.draw.connect(_draw_weather)
	add_child(_weather_ctrl)

	# Dedicated Cinema Panel FX Overlay (never stretches, zooms, or distorts underlying woodcut art)
	_cinema_fx_ctrl = Control.new()
	_cinema_fx_ctrl.name = "CinemaFxOverlay"
	_cinema_fx_ctrl.z_index = 40
	_cinema_fx_ctrl.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cinema_fx_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cinema_fx_ctrl.visible = false
	_cinema_fx_ctrl.draw.connect(_draw_cinema_fx)
	add_child(_cinema_fx_ctrl)

	# Fullscreen Cinema Caption Overlay — transparent bottom gradient scrim + centered animated subtitle + explicit final Continue action
	_cinema_cap_layer = Control.new()
	_cinema_cap_layer.name = "CinemaCaptionLayer"
	_cinema_cap_layer.z_index = 50
	_cinema_cap_layer.anchor_left = 0.0
	_cinema_cap_layer.anchor_right = 1.0
	_cinema_cap_layer.anchor_top = 0.68
	_cinema_cap_layer.anchor_bottom = 1.0
	_cinema_cap_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cinema_cap_layer.visible = false
	add_child(_cinema_cap_layer)

	var grad := Gradient.new()
	grad.set_color(0, Color(0.0, 0.0, 0.0, 0.0))
	grad.set_color(1, Color(0.0, 0.0, 0.0, 0.72))
	grad.add_point(0.55, Color(0.0, 0.0, 0.0, 0.34))
	var gtex := GradientTexture2D.new()
	gtex.gradient = grad
	gtex.fill_from = Vector2(0.5, 0.0)
	gtex.fill_to = Vector2(0.5, 1.0)
	var scrim := TextureRect.new()
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	scrim.texture = gtex
	scrim.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	scrim.stretch_mode = TextureRect.STRETCH_SCALE
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cinema_cap_layer.add_child(scrim)

	var cap_margin := MarginContainer.new()
	cap_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	cap_margin.add_theme_constant_override("margin_left", 96)
	cap_margin.add_theme_constant_override("margin_right", 96)
	cap_margin.add_theme_constant_override("margin_bottom", 24)
	cap_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cinema_cap_layer.add_child(cap_margin)

	var cap_vb := VBoxContainer.new()
	cap_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cap_vb.size_flags_vertical = Control.SIZE_SHRINK_END
	cap_vb.add_theme_constant_override("separation", 12)
	cap_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cap_margin.add_child(cap_vb)

	_cinema_cap_lbl = Label.new()
	_cinema_cap_lbl.name = "CinemaCaptionLabel"
	_cinema_cap_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cinema_cap_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cinema_cap_lbl.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_cinema_cap_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_cinema_cap_lbl.add_theme_font_override("font", _font_body)
	_cinema_cap_lbl.add_theme_font_size_override("font_size", 27)
	_cinema_cap_lbl.add_theme_constant_override("line_spacing", 6)
	_cinema_cap_lbl.add_theme_color_override("font_color", Color(0.97, 0.95, 0.92, 1.0))
	_cinema_cap_lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.015, 0.01, 0.95))
	_cinema_cap_lbl.add_theme_constant_override("outline_size", 6)
	_cinema_cap_lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.92))
	_cinema_cap_lbl.add_theme_constant_override("shadow_offset_x", 0)
	_cinema_cap_lbl.add_theme_constant_override("shadow_offset_y", 2)
	_cinema_cap_lbl.add_theme_constant_override("shadow_outline_size", 5)
	_cinema_cap_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cap_vb.add_child(_cinema_cap_lbl)

	var cap_bar := HBoxContainer.new()
	cap_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cap_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	cap_bar.add_theme_constant_override("separation", 18)
	cap_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cap_vb.add_child(cap_bar)

	_cinema_hint_lbl = Label.new()
	_cinema_hint_lbl.name = "CinemaHintLabel"
	_cinema_hint_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_cinema_hint_lbl.add_theme_font_override("font", _font_body)
	_cinema_hint_lbl.add_theme_font_size_override("font_size", 13)
	_cinema_hint_lbl.add_theme_color_override("font_color", Color(0.84, 0.80, 0.72, 0.82))
	_cinema_hint_lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.85))
	_cinema_hint_lbl.add_theme_constant_override("shadow_offset_y", 1)
	_cinema_hint_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cap_bar.add_child(_cinema_hint_lbl)

	_cinema_continue_btn = Button.new()
	_cinema_continue_btn.name = "CinemaContinueButton"
	_cinema_continue_btn.custom_minimum_size = Vector2(248, 42)
	_cinema_continue_btn.text = "Continue to Campaign ▸ [SPACE]"
	LialoTheme.apply_button(_cinema_continue_btn, LialoTheme.BORDER_SILVER, true, LialoTheme.FONT_SIZE_CTA, LialoTheme.RADIUS_BUTTON)
	_cinema_continue_btn.add_theme_stylebox_override("normal", LialoTheme.make_panel_style(LialoTheme.BG_SLATE_ELEV, LialoTheme.BORDER_SILVER, 1, LialoTheme.RADIUS_BUTTON, 18, 9))
	_cinema_continue_btn.add_theme_stylebox_override("hover", LialoTheme.make_panel_style(LialoTheme.BG_SLATE_HOVER, LialoTheme.SUIT_BELL, 1, LialoTheme.RADIUS_BUTTON, 18, 9))
	_cinema_continue_btn.add_theme_stylebox_override("pressed", LialoTheme.make_panel_style(LialoTheme.BG_SLATE_DEEP, LialoTheme.SUIT_BELL, 2, LialoTheme.RADIUS_BUTTON, 18, 9))
	_cinema_continue_btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	_cinema_continue_btn.add_theme_color_override("font_color", LialoTheme.TEXT_IVORY)
	_cinema_continue_btn.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0, 1.0))
	_cinema_continue_btn.mouse_filter = Control.MOUSE_FILTER_STOP
	_cinema_continue_btn.visible = false
	_cinema_continue_btn.pressed.connect(func() -> void:
		if _playing:
			stop_scene()
	)
	cap_bar.add_child(_cinema_continue_btn)

	# Unobtrusive bottom-right HOLD ESC TO SKIP (4.0s) indicator
	_skip_hold_layer = Control.new()
	_skip_hold_layer.name = "SkipHoldIndicator"
	_skip_hold_layer.z_index = 60
	_skip_hold_layer.anchor_left = 1.0
	_skip_hold_layer.anchor_right = 1.0
	_skip_hold_layer.anchor_top = 1.0
	_skip_hold_layer.anchor_bottom = 1.0
	_skip_hold_layer.offset_left = -210.0
	_skip_hold_layer.offset_right = -26.0
	_skip_hold_layer.offset_top = -50.0
	_skip_hold_layer.offset_bottom = -16.0
	_skip_hold_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_skip_hold_layer.visible = false
	add_child(_skip_hold_layer)

	var sk_vb := VBoxContainer.new()
	sk_vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	sk_vb.add_theme_constant_override("separation", 3)
	sk_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_skip_hold_layer.add_child(sk_vb)

	var sk_lbl := Label.new()
	sk_lbl.text = "HOLD ESC TO SKIP"
	sk_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	sk_lbl.add_theme_font_override("font", _font_body)
	sk_lbl.add_theme_font_size_override("font_size", 11)
	sk_lbl.add_theme_color_override("font_color", Color(0.92, 0.90, 0.86, 0.88))
	sk_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sk_vb.add_child(sk_lbl)

	_skip_hold_bar = ProgressBar.new()
	_skip_hold_bar.min_value = 0.0
	_skip_hold_bar.max_value = 1.0
	_skip_hold_bar.value = 0.0
	_skip_hold_bar.show_percentage = false
	_skip_hold_bar.custom_minimum_size = Vector2(0, 5)
	_skip_hold_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sk_bg := StyleBoxFlat.new()
	sk_bg.bg_color = Color(1.0, 1.0, 1.0, 0.16)
	sk_bg.set_corner_radius_all(3)
	var sk_fg := StyleBoxFlat.new()
	sk_fg.bg_color = Color(0.96, 0.94, 0.90, 0.92)
	sk_fg.set_corner_radius_all(3)
	_skip_hold_bar.add_theme_stylebox_override("background", sk_bg)
	_skip_hold_bar.add_theme_stylebox_override("fill", sk_fg)
	sk_vb.add_child(_skip_hold_bar)

	if _sh_woodcut_post != null and not _is_headless and not shader_free_mode:
		_post_rect = ColorRect.new()
		_post_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		_post_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_post_mat = ShaderMaterial.new()
		_post_mat.shader = _sh_woodcut_post
		_post_mat.set_shader_parameter("u_comic_ink", 0.72)
		_post_rect.material = _post_mat
		add_child(_post_rect)


func set_shader_free_mode(enabled: bool) -> void:
	shader_free_mode = enabled
	if is_instance_valid(_post_rect):
		_post_rect.visible = (not shader_free_mode) and (_sh_panel_grade == null) and (not _embedded) and (not _is_headless)
		if shader_free_mode:
			_post_rect.material = null
	if not shader_free_mode and not is_instance_valid(_post_rect) and _sh_woodcut_post != null and not _is_headless:
		_post_rect = ColorRect.new()
		_post_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		_post_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_post_mat = ShaderMaterial.new()
		_post_mat.shader = _sh_woodcut_post
		_post_mat.set_shader_parameter("u_comic_ink", 0.72)
		_post_rect.material = _post_mat
		add_child(_post_rect)


func get_active_shader_count() -> int:
	var cnt := 0
	if is_instance_valid(_post_rect) and _post_rect.visible and _post_rect.material != null:
		cnt += 1
	for entry in _panel_nodes:
		if is_instance_valid(entry.get("ink_cover", null)):
			var ic := entry["ink_cover"] as ColorRect
			if ic.material != null:
				cnt += 1
		for ld_v in entry.get("layers", []):
			var ld: Dictionary = ld_v
			var ln := ld.get("node", null) as CanvasItem
			if is_instance_valid(ln) and ln.material is ShaderMaterial:
				cnt += 1
	return cnt


func _make_hdr_btn(txt: String, min_sz: Vector2, on_press: Callable) -> Button:
	var btn := Button.new()
	btn.text = txt
	btn.custom_minimum_size = min_sz
	LialoTheme.apply_button(btn, LialoTheme.BORDER_GOLD, true, 12, 7)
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


func set_large_text_mode(enabled: bool) -> void:
	_large_text = enabled
	_apply_text_scale()


func _apply_text_scale() -> void:
	if is_instance_valid(_title_lbl):
		_title_lbl.add_theme_font_size_override("font_size", 26 if _large_text else 22)
	var b_sz := BUBBLE_FONT_LARGE if _large_text else BUBBLE_FONT
	var c_sz := CAPTION_FONT_LARGE if _large_text else CAPTION_FONT
	for entry in _panel_nodes:
		var blbl := entry.get("bubble_lbl", null) as Label
		if is_instance_valid(blbl):
			blbl.add_theme_font_size_override("font_size", b_sz)
		var cap_lbl := entry.get("caption_lbl", null) as Label
		if is_instance_valid(cap_lbl):
			cap_lbl.add_theme_font_size_override("font_size", c_sz)
	_fit_bubbles()


func _get_bubble_safe_insets(b_style: String, bubble_w: float) -> Dictionary:
	var w := maxf(180.0, bubble_w)
	if b_style == "shout":
		return {
			"left": int(ceil(maxf(34.0, w * 0.125))),
			"right": int(ceil(maxf(36.0, w * 0.13))),
			"top": 30,
			"bottom": 22,
		}
	if b_style == "ghost":
		return {
			"left": int(ceil(maxf(28.0, w * 0.105))),
			"right": int(ceil(maxf(30.0, w * 0.11))),
			"top": 26,
			"bottom": 18,
		}
	return {
		"left": int(ceil(maxf(24.0, w * 0.085))),
		"right": int(ceil(maxf(26.0, w * 0.09))),
		"top": 24,
		"bottom": 16,
	}


## Sizes each balloon to its wrapped text so long lines (DE/RU) never clip and short ones stay compact.
func _fit_bubbles() -> void:
	for entry in _panel_nodes:
		var bpan := entry.get("bubble_panel", null) as Control
		var blbl := entry.get("bubble_lbl", null) as Label
		var bmargin := entry.get("bubble_margin", null) as MarginContainer
		var b_style: String = str(entry.get("bubble_style", "normal"))
		if not is_instance_valid(bpan) or not is_instance_valid(blbl):
			continue
		var parent_ctrl := bpan.get_parent() as Control
		var parent_w := parent_ctrl.size.x if parent_ctrl != null else 0.0
		var parent_h := parent_ctrl.size.y if parent_ctrl != null else 0.0
		var card := entry.get("card", null) as Control
		if parent_w < 40.0 and is_instance_valid(card):
			var r: Rect2 = entry.get("base_rect", Rect2())
			parent_w = maxf(r.size.x - 8.0, card.size.x - 8.0)
			if parent_h < 40.0:
				parent_h = maxf(r.size.y - 8.0, card.size.y - 8.0)
		if parent_w < 40.0:
			continue
		var bubble_w := parent_w * 0.93
		var insets := _get_bubble_safe_insets(b_style, bubble_w)
		if is_instance_valid(bmargin):
			bmargin.add_theme_constant_override("margin_left", int(insets["left"]))
			bmargin.add_theme_constant_override("margin_right", int(insets["right"]))
			bmargin.add_theme_constant_override("margin_top", int(insets["top"]))
			bmargin.add_theme_constant_override("margin_bottom", int(insets["bottom"]))
		var text_w := maxf(60.0, bubble_w - float(int(insets["left"]) + int(insets["right"])))
		var plate_h := float(SPEAKER_FONT) + 5.0 if bpan.find_child("SpeakerPlate", true, false) != null else 0.0
		var v_pad := float(int(insets["top"]) + int(insets["bottom"])) + 8.0
		var max_h := clampf(parent_h * 0.46, 120.0, 225.0) if parent_h >= 120.0 else 220.0
		var fnt := blbl.get_theme_font("font")
		var fsz := BUBBLE_FONT_LARGE if _large_text else BUBBLE_FONT
		var text_h := fnt.get_multiline_string_size(blbl.text, HORIZONTAL_ALIGNMENT_LEFT, text_w, fsz).y if fnt != null else float(fsz) * 2.6
		while fnt != null and fsz > 12 and (text_h + plate_h + v_pad) > max_h:
			fsz -= 1
			text_h = fnt.get_multiline_string_size(blbl.text, HORIZONTAL_ALIGNMENT_LEFT, text_w, fsz).y
		blbl.add_theme_font_size_override("font_size", fsz)
		var h := clampf(text_h + plate_h + v_pad, 68.0, max_h)
		bpan.offset_top = -h - 8.0
		bpan.queue_redraw()


func _fit_bubble(bpan: Control, bvb: Control) -> void:
	if not is_instance_valid(bpan) or not is_instance_valid(bvb):
		return
	var b_style := str(bpan.get_meta("bubble_style", "normal"))
	var insets := _get_bubble_safe_insets(b_style, maxf(180.0, bpan.size.x))
	var need := bvb.get_combined_minimum_size().y + float(int(insets["top"]) + int(insets["bottom"])) + 8.0
	var cur := -bpan.offset_top - 8.0
	if need > cur + 0.5:
		bpan.offset_top = -minf(need, 230.0) - 8.0
		bpan.queue_redraw()


func _draw_upcoming_slots() -> void:
	if not is_instance_valid(_slots_ctrl) or _panel_nodes.is_empty() or _should_center_solo_panel():
		return
	var tpl := str(_scene.get("template", ""))
	if tpl == "MID_BATTLE_CUTIN" or tpl == "CINEMATIC_16_9":
		return
	for i in range(_panel_idx + 1, _panel_nodes.size()):
		var r: Rect2 = _panel_nodes[i].get("base_rect", Rect2())
		if r.size.x < 20.0:
			continue
		_slots_ctrl.draw_rect(r, Color(0.36, 0.25, 0.14, 0.10), true)
		_slots_ctrl.draw_rect(r.grow(-2.0), Color(0.12, 0.08, 0.05, 0.30), false, 2.0)
		var step := 14.0
		var x := r.position.x - r.size.y
		while x < r.end.x:
			var a := Vector2(maxf(x, r.position.x), r.end.y - maxf(0.0, r.position.x - x))
			var t_end := minf(x + r.size.y, r.end.x)
			var b := Vector2(t_end, r.end.y - (t_end - x))
			if a.x < b.x:
				_slots_ctrl.draw_line(a, b, Color(0.30, 0.20, 0.11, 0.07), 1.0)
			x += step


func _should_center_solo_panel() -> bool:
	var tpl := str(_scene.get("template", ""))
	if tpl == "CINEMATIC_16_9":
		return false
	return _panel_idx == 0 and _panel_nodes.size() > 1 and tpl != "MID_BATTLE_CUTIN"


func _get_solo_panel_rect(area: Vector2) -> Rect2:
	if area.x < 40.0 or area.y < 40.0:
		return Rect2(Vector2.ZERO, area)
	var w := clampf(minf(area.x * 0.64, area.y * 1.15), minf(area.x * 0.54, 460.0), area.x * 0.86)
	var h := area.y * 0.94
	return Rect2((area - Vector2(w, h)) * 0.5, Vector2(w, h))


func _draw_solo_folio_ornament() -> void:
	if not is_instance_valid(_stage_area):
		return
	var area := _stage_area.size
	if area.x < 80.0 or area.y < 80.0:
		return
	var solo := _get_solo_panel_rect(area)
	var outer := solo.grow(16.0)
	outer.position.x = maxf(4.0, outer.position.x)
	outer.position.y = maxf(4.0, outer.position.y)
	outer.size.x = minf(area.x - outer.position.x - 4.0, outer.size.x)
	outer.size.y = minf(area.y - outer.position.y - 4.0, outer.size.y)
	var pal: Dictionary = _scene.get("palette", {})
	var accent: Color = pal.get("accent", LialoTheme.BORDER_GOLD)
	_folio_ornament.draw_rect(outer, Color(0.11, 0.08, 0.05, 0.22), true)
	_folio_ornament.draw_rect(outer, Color(0.08, 0.05, 0.03, 0.55), false, 2.0)
	_folio_ornament.draw_rect(outer.grow(-6.0), Color(accent.r, accent.g, accent.b, 0.45), false, 1.5)
	var corners := [
		outer.position,
		Vector2(outer.end.x, outer.position.y),
		Vector2(outer.position.x, outer.end.y),
		outer.end,
	]
	for cpt in corners:
		var pts := PackedVector2Array([
			cpt + Vector2(0.0, -7.0),
			cpt + Vector2(7.0, 0.0),
			cpt + Vector2(0.0, 7.0),
			cpt + Vector2(-7.0, 0.0),
		])
		_folio_ornament.draw_colored_polygon(pts, Color(accent.r, accent.g, accent.b, 0.72))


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
	_large_text = bool(Catalog.load_options().get("large_text_mode", _large_text))
	_playing = true
	_panel_idx = -1
	_panel_timer = 0.0
	_advance_cooldown = 0.30
	_active_fx_profile = "none"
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
	var is_cinema := (tpl == "CINEMATIC_16_9")
	_is_monochrome = bool(data.get("monochrome", false)) or is_cinema
	var pal: Dictionary = data.get("palette", {})
	var bg_col: Color = pal.get("bg", Color(0.06, 0.05, 0.05))
	var accent: Color = pal.get("accent", Color(1.0, 0.82, 0.34))

	if is_cutin:
		_bg_rect.color = Color(0.02, 0.015, 0.02, 0.56)
	elif _is_monochrome:
		_bg_rect.color = Color(0.03, 0.03, 0.03, 0.94 if embedded else 0.99)
	else:
		_bg_rect.color = Color(bg_col.r, bg_col.g, bg_col.b, 0.88 if embedded else 0.96)

	_is_fullscreen_cinema = (tpl == "CINEMATIC_16_9" and is_finished_demo_comic(scene_id) and not _embedded and not _dev_controls)
	if _is_fullscreen_cinema:
		_page_pan.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	else:
		var psb := _page_pan_default_style.duplicate() as StyleBoxFlat
		if _is_monochrome:
			psb.bg_color = Color(0.06, 0.06, 0.06, 0.99)
			psb.border_color = Color(0.86, 0.86, 0.86, 0.92)
			psb.set_border_width_all(3)
		elif is_cutin:
			psb.bg_color = Color(bg_col.r * 0.85, bg_col.g * 0.85, bg_col.b * 0.85, 0.94)
			psb.border_color = accent
			psb.set_border_width_all(3)
		elif tpl == "FLASHBACK_TORN":
			psb.bg_color = Color(0.82, 0.74, 0.59, 0.99)
			psb.border_color = Color(0.14, 0.09, 0.05, 1.0)
			psb.set_border_width_all(5)
		else:
			# Authentic antique cream-parchment graphic-novel page with slim India-ink frame for fuller reading space
			psb.bg_color = Color(0.89, 0.82, 0.69, 0.99)
			psb.border_color = Color(0.05, 0.035, 0.025, 1.0)
			psb.set_border_width_all(5 if _embedded else 2)
		_page_pan.add_theme_stylebox_override("panel", psb)

	if is_instance_valid(_title_lbl):
		if _is_monochrome:
			_title_lbl.add_theme_color_override("font_color", Color(0.95, 0.95, 0.95))
			_title_lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.02))
			_title_lbl.add_theme_constant_override("outline_size", 4)
		else:
			_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.46) if is_cutin else Color(0.12, 0.075, 0.04))
			_title_lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.02) if is_cutin else Color(0.96, 0.90, 0.78, 0.85))
			_title_lbl.add_theme_constant_override("outline_size", 5 if is_cutin else 3)
	if is_instance_valid(_progress_lbl):
		_progress_lbl.add_theme_color_override("font_color", Color(0.82, 0.82, 0.82) if _is_monochrome else (Color(0.86, 0.78, 0.62) if is_cutin else Color(0.22, 0.15, 0.09)))
	if is_instance_valid(_act_pill):
		if _is_monochrome:
			_act_pill.add_theme_color_override("font_color", Color(0.94, 0.94, 0.94))
			_act_pill.add_theme_stylebox_override("normal", LialoTheme.make_pill_style(Color(0.12, 0.12, 0.12, 0.98), Color(0.82, 0.82, 0.82), 4, 5, 5))
		else:
			_act_pill.add_theme_color_override("font_color", Color(0.96, 0.86, 0.56))
			_act_pill.add_theme_stylebox_override("normal", LialoTheme.make_pill_style(Color(0.16, 0.11, 0.07, 0.95), LialoTheme.BORDER_GOLD, 6, 5, 5))
	var btn_border := Color(0.86, 0.86, 0.86) if _is_monochrome else LialoTheme.BORDER_GOLD
	for b in [_prev_btn, _auto_btn, _next_btn, _skip_btn]:
		if is_instance_valid(b):
			LialoTheme.apply_button(b, btn_border, true, 12, 7)
			b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	if is_instance_valid(_confirm_btn):
		LialoTheme.apply_button(_confirm_btn, Color(0.94, 0.94, 0.94) if _is_monochrome else LialoTheme.BORDER_GOLD_BRIGHT, true, 14, 8)
		_confirm_btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())

	var margin_node := _margin_node
	if margin_node != null:
		if _is_fullscreen_cinema:
			margin_node.add_theme_constant_override("margin_top", 0)
			margin_node.add_theme_constant_override("margin_bottom", 0)
			margin_node.add_theme_constant_override("margin_left", 0)
			margin_node.add_theme_constant_override("margin_right", 0)
		elif is_cutin:
			var vp_h := maxf(480.0, get_viewport_rect().size.y)
			var pad_v := int(vp_h * 0.17)
			margin_node.add_theme_constant_override("margin_top", pad_v)
			margin_node.add_theme_constant_override("margin_bottom", pad_v)
			margin_node.add_theme_constant_override("margin_left", 72)
			margin_node.add_theme_constant_override("margin_right", 72)
		else:
			margin_node.add_theme_constant_override("margin_top", 16 if _embedded else 4)
			margin_node.add_theme_constant_override("margin_bottom", 16 if _embedded else 4)
			margin_node.add_theme_constant_override("margin_left", 28 if _embedded else 6)
			margin_node.add_theme_constant_override("margin_right", 28 if _embedded else 6)

	if is_instance_valid(_act_pill):
		_act_pill.visible = (not _is_fullscreen_cinema) and (is_cutin or _embedded)
	if is_instance_valid(_hdr_box):
		_hdr_box.visible = not _is_fullscreen_cinema
	if is_instance_valid(_footer_box):
		_footer_box.visible = not _is_fullscreen_cinema
	if is_instance_valid(_cinema_cap_layer):
		_cinema_cap_layer.visible = _is_fullscreen_cinema
		if is_instance_valid(_cinema_cap_lbl):
			_cinema_cap_lbl.text = ""
			_cinema_cap_lbl.modulate.a = 0.0
	if is_instance_valid(_weather_ctrl):
		_weather_ctrl.visible = not _is_fullscreen_cinema
	if is_instance_valid(_cinema_fx_ctrl):
		_cinema_fx_ctrl.visible = _is_fullscreen_cinema
	if is_instance_valid(_cinema_continue_btn):
		_cinema_continue_btn.visible = false

	# Dedicated music cue via GameAudio (explicit res://assets/audio/ path + clean ownership handoff on replay/skip/exit)
	var was_playing_custom_bgm := _playing_custom_bgm
	_playing_custom_bgm = false
	var cue_name := str(data.get("music_cue", ""))
	if not _is_headless and cue_name != "" and _is_fullscreen_cinema:
		if _bridge_bgm_started:
			_bridge_bgm_started = false
			_playing_custom_bgm = true
		else:
			var ga := get_node_or_null("/root/GameAudio")
			if ga != null and ga.has_method("get_stream") and ga.has_method("play_bgm_stream"):
				var cue_path := cue_name if cue_name.begins_with("res://") else ("res://assets/audio/%s" % cue_name)
				var bgm_stream: AudioStream = ga.call("get_stream", cue_path, true)
				if bgm_stream != null:
					ga.call("play_bgm_stream", bgm_stream, -5.0, 0.9, 1.0, true)
					_playing_custom_bgm = true
				else:
					if was_playing_custom_bgm and ga.has_method("stop_bgm"):
						ga.call("stop_bgm")
					push_error("LIALO Comic Audio Error: failed to load music cue '%s' (resolved '%s')" % [cue_name, cue_path])
			else:
				push_error("LIALO Comic Audio Error: GameAudio autoload unavailable for cue '%s'" % cue_name)
	elif was_playing_custom_bgm:
		var ga_stop := get_node_or_null("/root/GameAudio")
		if ga_stop != null and ga_stop.has_method("fade_out_bgm"):
			ga_stop.call("fade_out_bgm", 0.35)

	_act_pill.text = LialoI18n.tr_field(data, "act_tag_en", "act_tag_cs", lang)
	if _act_pill.text == "":
		_act_pill.text = "STORY"
	var pilot_id := ""
	if scene_id == "COMIC_ERA1_INTRO":
		pilot_id = "antika_intro"
	elif scene_id == "COMIC_ERA1_WIN":
		pilot_id = "act_1_transition"
	if not pilot_id.is_empty():
		var pilot: Dictionary = CampaignNarrativeDirectorScript.get_redesigned_chapter_pilot(pilot_id, lang)
		if not pilot.is_empty():
			var fh: Dictionary = pilot.get("folio_header", {})
			var eb := String(fh.get("era_badge", ""))
			var cd := String(fh.get("chronicle_date", ""))
			if not eb.is_empty() and not cd.is_empty():
				_act_pill.text = "%s • %s" % [eb, cd]
			set_meta("active_narrative_pilot", pilot)
	else:
		remove_meta("active_narrative_pilot")
	_title_lbl.text = LialoI18n.tr_field(data, "title_en", "title_cs", lang)
	if _title_lbl.text == "":
		_title_lbl.text = scene_id
	_skip_btn.text = LialoI18n.tr_text("Skip [ESC]", "Přeskočit [ESC]", lang)
	if is_instance_valid(_prev_btn):
		_prev_btn.visible = _dev_controls
	if is_instance_valid(_auto_btn):
		_auto_btn.visible = _dev_controls
	if is_instance_valid(_next_btn):
		_next_btn.visible = _dev_controls
	if is_instance_valid(_skip_btn):
		_skip_btn.visible = _dev_controls or (not _embedded)
	if is_instance_valid(_progress_lbl):
		_progress_lbl.visible = _dev_controls or (not _embedded)
	_update_auto_btn_label()

	if is_instance_valid(_post_rect):
		# The screen-wide filter also hatched captions and balloons; panel art is graded per layer now.
		_post_rect.visible = (not shader_free_mode) and (_sh_panel_grade == null) and (not embedded) and (not _is_headless)
		if shader_free_mode:
			_post_rect.material = null
	if is_instance_valid(_post_mat) and not shader_free_mode:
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
	if is_instance_valid(_page_pan) and not _is_headless:
		if UiMotion.is_reduced_motion() or _skip_next_page_fade:
			_skip_next_page_fade = false
			_page_pan.modulate.a = 1.0
		else:
			_page_pan.modulate.a = 0.0
			var page_tw := UiMotion.replace_tween(_page_pan, "page_fade")
			page_tw.tween_property(_page_pan, "modulate:a", 1.0, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	else:
		_skip_next_page_fade = false


## Plays a short, skippable Obsidian Slate cinematic entry bridge (~1.4s; ~0.25s with Reduced Motion)
## before cross-dissolving cleanly into Panel 1. Existing play_scene() callers remain untouched.
func play_scene_with_entry_bridge(scene_id: String, lang: String = "en", auto_advance: bool = true, embedded: bool = false, dev_controls: bool = false) -> void:
	var data: Dictionary = StoryData.get_comic_scene(scene_id)
	if data.is_empty() or embedded or _is_headless:
		play_scene(scene_id, lang, auto_advance, embedded, dev_controls)
		return
	_cleanup_entry_bridge()
	_scene_id = scene_id
	_scene = data
	_entry_bridge_active = true
	_entry_bridge_committed = false
	_entry_bridge_args = {
		"scene_id": scene_id,
		"lang": lang,
		"auto_advance": auto_advance,
		"embedded": embedded,
		"dev_controls": dev_controls,
	}
	visible = true
	# Mute/pause lobby BGM immediately so the comic cue swells in with zero overlap
	comic_music_mute_requested.emit(true)

	var reduced := UiMotion.is_reduced_motion()
	var cue_name := str(data.get("music_cue", ""))
	if cue_name != "" and str(data.get("template", "")) == "CINEMATIC_16_9" and is_finished_demo_comic(scene_id):
		var ga := get_node_or_null("/root/GameAudio")
		if ga != null and ga.has_method("get_stream") and ga.has_method("play_bgm_stream"):
			var cue_path := cue_name if cue_name.begins_with("res://") else ("res://assets/audio/%s" % cue_name)
			var bgm_stream: AudioStream = ga.call("get_stream", cue_path, true)
			if bgm_stream != null:
				var fade_in_sec := ENTRY_BRIDGE_DURATION_REDUCED if reduced else (ENTRY_BRIDGE_DURATION - 0.05)
				ga.call("play_bgm_stream", bgm_stream, -5.0, fade_in_sec, 1.0, true)
				_bridge_bgm_started = true

	var layer := Control.new()
	layer.name = "CampaignEntryBridge"
	layer.z_index = 90
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_skip_entry_bridge()
			accept_event()
	)
	add_child(layer)
	_entry_bridge_layer = layer

	var veil := ColorRect.new()
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.color = Color(LialoTheme.BG_VOID.r, LialoTheme.BG_VOID.g, LialoTheme.BG_VOID.b, 1.0)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(veil)

	var center_box := CenterContainer.new()
	center_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(center_box)

	var stack := VBoxContainer.new()
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_theme_constant_override("separation", 14)
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center_box.add_child(stack)

	var emblem := TextureRect.new()
	emblem.name = "EntryBridgeEmblem"
	emblem.texture = _load_comic_tex(ENTRY_EMBLEM_PATH)
	emblem.custom_minimum_size = Vector2(360, 128)
	emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	emblem.pivot_offset = Vector2(180.0, 64.0)
	emblem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	emblem.modulate = Color(1.0, 1.0, 1.0, 1.0 if reduced else 0.0)
	emblem.scale = Vector2.ONE if reduced else Vector2(0.94, 0.94)
	stack.add_child(emblem)

	var rule_row := HBoxContainer.new()
	rule_row.alignment = BoxContainer.ALIGNMENT_CENTER
	rule_row.add_theme_constant_override("separation", 10)
	rule_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rule_row.modulate = Color(1.0, 1.0, 1.0, 0.72 if reduced else 0.0)
	stack.add_child(rule_row)

	var line_col := Color(LialoTheme.SUIT_BELL.r, LialoTheme.SUIT_BELL.g, LialoTheme.SUIT_BELL.b, 0.62)
	var rule_l := ColorRect.new()
	rule_l.color = line_col
	rule_l.custom_minimum_size = Vector2(118, 1)
	rule_l.pivot_offset = Vector2(118.0, 0.5)
	rule_l.scale = Vector2.ONE if reduced else Vector2(0.0, 1.0)
	rule_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rule_row.add_child(rule_l)

	var gem := Control.new()
	gem.custom_minimum_size = Vector2(10, 10)
	gem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gem.draw.connect(func() -> void:
		var c := Vector2(5.0, 5.0)
		var pts := PackedVector2Array([
			c + Vector2(0.0, -4.0), c + Vector2(4.0, 0.0),
			c + Vector2(0.0, 4.0), c + Vector2(-4.0, 0.0),
		])
		gem.draw_colored_polygon(pts, line_col)
	)
	rule_row.add_child(gem)

	var rule_r := ColorRect.new()
	rule_r.color = line_col
	rule_r.custom_minimum_size = Vector2(118, 1)
	rule_r.pivot_offset = Vector2(0.0, 0.5)
	rule_r.scale = Vector2.ONE if reduced else Vector2(0.0, 1.0)
	rule_r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rule_row.add_child(rule_r)

	var tw := create_tween()
	_entry_bridge_tween = tw
	if reduced:
		_commit_entry_bridge_scene()
		if is_instance_valid(_entry_bridge_layer):
			_entry_bridge_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tw.tween_property(layer, "modulate:a", 0.0, ENTRY_BRIDGE_DURATION_REDUCED).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_callback(_cleanup_entry_bridge)
	else:
		var hold_until := ENTRY_BRIDGE_DURATION - ENTRY_BRIDGE_FADE_OUT
		tw.set_parallel(true)
		tw.tween_property(emblem, "modulate:a", 1.0, 0.48).set_delay(0.10).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(emblem, "scale", Vector2.ONE, 0.58).set_delay(0.10).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(rule_row, "modulate:a", 0.85, 0.42).set_delay(0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(rule_l, "scale:x", 1.0, 0.46).set_delay(0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(rule_r, "scale:x", 1.0, 0.46).set_delay(0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.set_parallel(false)
		tw.tween_interval(maxf(0.05, hold_until - 0.68))
		tw.tween_callback(func() -> void:
			_commit_entry_bridge_scene()
			if is_instance_valid(_entry_bridge_layer):
				_entry_bridge_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		)
		tw.tween_property(layer, "modulate:a", 0.0, ENTRY_BRIDGE_FADE_OUT).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_callback(_cleanup_entry_bridge)


func _commit_entry_bridge_scene() -> void:
	if _entry_bridge_committed or not _entry_bridge_active:
		return
	_entry_bridge_committed = true
	var args := _entry_bridge_args
	_skip_next_page_fade = true
	play_scene(
		str(args.get("scene_id", _scene_id)),
		str(args.get("lang", "en")),
		bool(args.get("auto_advance", true)),
		bool(args.get("embedded", false)),
		bool(args.get("dev_controls", false))
	)
	if is_instance_valid(_entry_bridge_layer):
		move_child(_entry_bridge_layer, get_child_count() - 1)


func _skip_entry_bridge() -> void:
	if not _entry_bridge_active:
		return
	var need_commit := not _entry_bridge_committed
	var args := _entry_bridge_args.duplicate()
	_cleanup_entry_bridge()
	if need_commit:
		_skip_next_page_fade = true
		play_scene(
			str(args.get("scene_id", _scene_id)),
			str(args.get("lang", "en")),
			bool(args.get("auto_advance", true)),
			bool(args.get("embedded", false)),
			bool(args.get("dev_controls", false))
		)


func _cleanup_entry_bridge() -> void:
	_entry_bridge_active = false
	_entry_bridge_committed = false
	_entry_bridge_args.clear()
	if _entry_bridge_tween and _entry_bridge_tween.is_valid():
		_entry_bridge_tween.kill()
	_entry_bridge_tween = null
	if is_instance_valid(_entry_bridge_layer):
		_entry_bridge_layer.queue_free()
	_entry_bridge_layer = null


func _exit_tree() -> void:
	_cleanup_entry_bridge()


func _update_auto_btn_label() -> void:
	if is_instance_valid(_auto_btn):
		_auto_btn.text = ("AUTO ▶" if _auto_advance else "MANUAL")


func compute_panel_duration(pdata: Dictionary) -> float:
	var explicit_dur := float(pdata.get("dur", 0.0))
	var tcfg_v: Variant = _scene.get("timing_config", {})
	var tcfg: Dictionary = tcfg_v if (tcfg_v is Dictionary) else {}
	if tcfg.is_empty():
		return maxf(2.5, explicit_dur if explicit_dur > 0.0 else 4.0)
	var base_sec := float(tcfg.get("base_sec", 5.2))
	var sec_per_word := float(tcfg.get("sec_per_word", 0.20))
	var min_sec := float(tcfg.get("min_sec", 6.2))
	var max_sec := float(tcfg.get("max_sec", 10.5))
	var cap := LialoI18n.tr_field(pdata, "caption_en", "caption_cs", _lang).strip_edges()
	var wc := 0
	if not cap.is_empty():
		for tok in cap.split(" ", false):
			wc += 1
	var calc := clampf(base_sec + float(wc) * sec_per_word, min_sec, max_sec)
	return maxf(calc, explicit_dur)


func get_active_fx_profile() -> String:
	return _active_fx_profile


func _init_cinema_fx(profile: String, panel_idx: int) -> void:
	_active_fx_profile = profile if not profile.is_empty() else "none"
	_fx_seeds.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 4401 + panel_idx * 97
	match _active_fx_profile:
		"horizon_ripple":
			# Subtle traveling pulses riding strictly along p2's drawn upper horizon aura curves
			for i in range(6):
				_fx_seeds.append({
					"phase": float(i) / 6.0,
					"speed": 0.14 + float(i % 2) * 0.04,
					"dir": 1.0 if i % 2 == 0 else -1.0,
					"span": 0.14 + float(i % 3) * 0.03,
					"warm": (i % 3 == 0),
				})
		"lens_sparks":
			# Hand-inked B&W frame-by-frame spark/arc sprite sequence (zero procedural cyan overlays)
			pass
		"dome_arc_pulse":
			# Hand-inked B&W frame-by-frame arc sprite sequence + drifting nocturnal sky (zero procedural cyan overlays)
			pass
		"artwork_comets":
			# Hand-inked comets are real extracted RGBA sprites animated in _process(); zero fake overlays needed
			pass
	if is_instance_valid(_cinema_fx_ctrl):
		_cinema_fx_ctrl.queue_redraw()


func _draw_cinema_fx() -> void:
	if not _is_fullscreen_cinema or _active_fx_profile in ["none", "artwork_comets", "lens_sparks", "dome_arc_pulse"]:
		return
	var sz := _cinema_fx_ctrl.size
	if sz.x < 32.0 or sz.y < 32.0:
		return
	var rm := UiMotion.is_reduced_motion()
	var t := 0.0 if rm else _fx_time
	match _active_fx_profile:
		"horizon_ripple":
			# Traces the actual hand-drawn curved atmosphere wave band arching across Earth's upper limb in p2 (pure monochrome)
			for sd in _fx_seeds:
				var u := fmod(float(sd["phase"]) + t * float(sd["speed"]), 1.0)
				var start_x := (0.08 + u * 0.72) if float(sd["dir"]) > 0.0 else (0.92 - u * 0.72)
				var span := float(sd["span"]) * float(sd["dir"])
				var pts := PackedVector2Array()
				var segs := 14
				for k in range(segs + 1):
					var f := float(k) / float(segs)
					var xn := clampf(start_x + span * f, 0.06, 0.94)
					var dx := (xn - 0.50) / 0.44
					var yn := 0.345 + 0.165 * dx * dx + sin(xn * 22.0 + t * 0.7) * 0.008
					pts.append(Vector2(xn * sz.x, yn * sz.y))
				var fade := sin(u * PI)
				var col := Color(0.94, 0.94, 0.94, 0.22 * fade)
				_cinema_fx_ctrl.draw_polyline(pts, col, 1.4, true)


func _update_confirm_footer() -> void:
	var panels: Array = _scene.get("panels", [])
	var total := maxi(1, panels.size())
	var cur := clampi(_panel_idx + 1, 1, total)
	var is_last := (_panel_idx >= total - 1)
	if is_instance_valid(_progress_lbl):
		_progress_lbl.visible = _dev_controls or (not _embedded)
		if _dev_controls:
			var nav_hint := LialoI18n.tr_text("[CLICK / SPACE] Next  •  [←/→] Browse  •  [ESC] Skip", "[KLIK / SPACE] Další  •  [←/→] Listovat  •  [ESC] Zavřít", _lang)
			_progress_lbl.text = "Panel %d / %d    •    %s" % [cur, total, nav_hint]
		elif not _embedded:
			var tap_hint := LialoI18n.tr_text("[CLICK / SPACE] Continue", "[KLIK / SPACE] Pokračovat", _lang)
			_progress_lbl.text = "Panel %d / %d    •    %s" % [cur, total, tap_hint]
	if is_instance_valid(_confirm_btn):
		_confirm_btn.visible = true
		_confirm_btn.custom_minimum_size = Vector2(180.0, 38.0) if not _dev_controls else Vector2(0.0, 0.0)
		_confirm_btn.text = LialoI18n.tr_text("Finish ⚔ [SPACE]", "Dokončit ⚔ [SPACE]", _lang) if is_last else LialoI18n.tr_text("Continue ▸ [SPACE]", "Pokračovat ▸ [SPACE]", _lang)
	if is_instance_valid(_cinema_hint_lbl):
		# Phase 3: Remove distracting Next/Back labels from fullscreen cinema slides; SPACE advances & 4s ESC skips.
		_cinema_hint_lbl.visible = false
		_cinema_hint_lbl.text = ""
	if is_instance_valid(_cinema_continue_btn):
		_cinema_continue_btn.visible = (_is_fullscreen_cinema and is_last)
		_cinema_continue_btn.text = LialoI18n.tr_text(
			"Continue to Campaign ▸",
			"Pokračovat do kampaně ▸",
			_lang
		)


func toggle_autoplay() -> void:
	_auto_advance = not _auto_advance
	_update_auto_btn_label()


func stop_scene() -> void:
	if not _playing and not _entry_bridge_active and not visible:
		return
	var had_bridge_bgm := _bridge_bgm_started
	_bridge_bgm_started = false
	_skip_next_page_fade = false
	_cleanup_entry_bridge()
	_playing = false
	visible = false
	if _bubble_tween and _bubble_tween.is_valid():
		_bubble_tween.kill()
	if _panel_tween and _panel_tween.is_valid():
		_panel_tween.kill()
	if is_instance_valid(_folio_ornament):
		_folio_ornament.visible = false
	if is_instance_valid(_vo_player):
		_vo_player.stop()
	if _cinema_cap_tween and _cinema_cap_tween.is_valid():
		_cinema_cap_tween.kill()
	if _playing_custom_bgm or had_bridge_bgm:
		_playing_custom_bgm = false
		var ga := get_node_or_null("/root/GameAudio")
		if ga != null and ga.has_method("fade_out_bgm"):
			ga.call("fade_out_bgm", 0.75)
	_skip_hold_sec = 0.0
	if is_instance_valid(_skip_hold_layer):
		_skip_hold_layer.visible = false
	if is_instance_valid(_skip_hold_bar):
		_skip_hold_bar.value = 0.0
	if is_instance_valid(_cinema_cap_layer):
		_cinema_cap_layer.visible = false
	if is_instance_valid(_cinema_continue_btn):
		_cinema_continue_btn.visible = false
	if is_instance_valid(_cinema_fx_ctrl):
		_cinema_fx_ctrl.visible = false
	_active_fx_profile = "none"
	_fx_seeds.clear()
	_active_anim_overlays.clear()
	_cinema_comet_items.clear()
	_cinema_sky_pan_items.clear()
	_cinema_fullframe_loops.clear()
	_cinema_fullframe_last_idx = -1
	comic_music_mute_requested.emit(false)
	var finished_id := _scene_id
	_clear_panels()
	ResourceStreamer.on_comic_finished()
	scene_finished.emit(finished_id)


func advance_or_finish() -> void:
	if not _playing:
		return
	if _advance_cooldown > 0.0:
		return
	_advance_cooldown = 0.22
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
	if _should_center_solo_panel():
		var p0 := _panel_nodes[0]
		var c0 := p0["card"] as PanelContainer
		var sr: Rect2 = p0.get("solo_rect", p0.get("base_rect", Rect2()))
		if is_instance_valid(c0) and sr.size.x > 10.0:
			if _panel_tween and _panel_tween.is_valid():
				_panel_tween.kill()
			c0.pivot_offset = sr.size * 0.5
			_panel_tween = c0.create_tween()
			_panel_tween.set_parallel(true)
			_panel_tween.tween_property(c0, "position", sr.position, 0.30).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
			_panel_tween.tween_property(c0, "size", sr.size, 0.30).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		if is_instance_valid(_folio_ornament):
			_folio_ornament.visible = true
			_folio_ornament.queue_redraw()
	if _should_center_solo_panel():
		pass
	elif str(_scene.get("template", "")) == "CINEMATIC_16_9":
		for i in range(_panel_nodes.size()):
			var ci := _panel_nodes[i]["card"] as PanelContainer
			if is_instance_valid(ci):
				ci.visible = (i == _panel_idx)
				if i == _panel_idx:
					ci.modulate.a = 1.0
	if _is_fullscreen_cinema and _panel_idx >= 0 and _panel_idx < _panel_nodes.size():
		var prev_pd: Dictionary = _panel_nodes[_panel_idx].get("data", {})
		_animate_cinema_caption(LialoI18n.tr_field(prev_pd, "caption_en", "caption_cs", _lang))
	_focus_panel_visuals(_panel_idx)
	_update_confirm_footer()


func _clear_panels() -> void:
	_panel_nodes.clear()
	_active_anim_overlays.clear()
	_cinema_comet_items.clear()
	_cinema_sky_pan_items.clear()
	_cinema_fullframe_loops.clear()
	_cinema_fullframe_last_idx = -1
	_sway_mats.clear()
	_grade_mats.clear()
	if is_instance_valid(_stage_area):
		for ch in _stage_area.get_children():
			if ch != _folio_ornament and ch != _slots_ctrl:
				ch.queue_free()
	Toon.trim_texture_cache(80)


static func _localize_speaker(spk: String, lang: String) -> String:
	match spk:
		"Theodoric": return LialoI18n.tr_text("Theodoric", "Mistr Theodorik", lang)
		"Elder Bone-Carver": return LialoI18n.tr_text("Elder Bone-Carver", "Stařešina Řezbář kostí", lang)
		"Ramesses II": return LialoI18n.tr_text("Ramesses II", "Ramesse II.", lang)
		"Caesar": return LialoI18n.tr_text("Caesar", "Caesar", lang)
		"Charles IV": return LialoI18n.tr_text("Charles IV", "Karel IV.", lang)
		"Ashen Dealer": return LialoI18n.tr_text("Ashen Dealer", "Převozník Popela", lang)
		_: return spk


func _draw_comic_speech_balloon(b_ctrl: Control, b_style: String, tail_dir: String) -> void:
	var s := b_ctrl.size
	if s.x < 30.0 or s.y < 24.0:
		return
	var r_body := Rect2(Vector2(4.0, 12.0), Vector2(s.x - 10.0, s.y - 16.0))
	var fill := Color(0.95, 0.95, 0.95, 0.97) if _is_monochrome else Color(0.98, 0.95, 0.87, 0.98)
	var border := Color(0.08, 0.08, 0.08, 1.0) if _is_monochrome else Color(0.05, 0.03, 0.02, 1.0)
	if not _is_monochrome:
		if b_style == "ghost":
			# Theodoric's lantern voice: smoked-glass teal from his rig, not a neon cyan.
			fill = Color(0.065, 0.105, 0.11, 0.97)
			border = Color(0.50, 0.80, 0.78, 1.0)
		elif b_style == "shout":
			fill = Color(0.24, 0.05, 0.05, 0.98)
			border = Color(1.0, 0.78, 0.24, 1.0)

	# Build rounded organic graphic-novel balloon contour (or spiky shout burst)
	var center := r_body.get_center()
	var rx := r_body.size.x * 0.5
	var ry := r_body.size.y * 0.5
	var pts := PackedVector2Array()
	var segs := 32
	for i in range(segs):
		var a := float(i) * TAU / float(segs)
		# Superellipse exponent ~3.4 gives authentic comic balloon shoulder curvature
		var ca := cos(a)
		var sa := sin(a)
		var sx := signf(ca) * pow(absf(ca), 0.58)
		var sy := signf(sa) * pow(absf(sa), 0.58)
		var r_mul := 1.0
		if b_style == "shout":
			r_mul = 1.05 if (i % 2 == 0) else 0.94
		elif b_style == "ghost":
			r_mul = 1.0 + 0.03 * sin(a * 8.0)
		pts.append(center + Vector2(sx * rx * r_mul, sy * ry * r_mul))

	# Drop ink shadow offset
	var sh_pts := PackedVector2Array()
	for pt in pts:
		sh_pts.append(pt + Vector2(3.5, 3.5))
	b_ctrl.draw_colored_polygon(sh_pts, Color(0.03, 0.02, 0.015, 0.55))

	# Tail geometry anchored into the balloon interior so fill merges seamlessly
	var tx := s.x * 0.50
	if tail_dir == "up_left":
		tx = s.x * 0.24
	elif tail_dir == "up_right":
		tx = s.x * 0.76
	var tail_tip := Vector2(tx - 6.0, 0.5)
	var tail_l := Vector2(tx - 10.0, r_body.position.y + 4.0)
	var tail_r := Vector2(tx + 9.0, r_body.position.y + 4.0)

	b_ctrl.draw_colored_polygon(pts, fill)
	b_ctrl.draw_colored_polygon(PackedVector2Array([tail_tip, tail_l, tail_r]), fill)

	# Crisp India-ink balloon outline + inner fine woodcut accent line
	var closed := PackedVector2Array(pts)
	closed.append(pts[0])
	b_ctrl.draw_polyline(closed, border, 3.0, true)
	var inner_pts := PackedVector2Array()
	for pt in pts:
		inner_pts.append(center + (pt - center) * Vector2(0.955, 0.90))
	inner_pts.append(inner_pts[0])
	b_ctrl.draw_polyline(inner_pts, Color(border.r, border.g, border.b, 0.22), 1.0, true)

	# Cover tail seam and stroke tail edges
	b_ctrl.draw_colored_polygon(PackedVector2Array([tail_tip, tail_l, tail_r]), fill)
	b_ctrl.draw_line(tail_l, tail_tip, border, 2.8, true)
	b_ctrl.draw_line(tail_tip, tail_r, border, 2.8, true)


func _rebuild_panels() -> void:
	_clear_panels()
	var panels: Array = _scene.get("panels", [])
	var pal: Dictionary = _scene.get("palette", {})
	var accent: Color = pal.get("accent", Color(1.0, 0.82, 0.34))
	var tpl := str(_scene.get("template", "STACKED_SPLIT_4"))
	var is_cinema := (tpl == "CINEMATIC_16_9")
	var is_stacked := (tpl in ["STACKED_SPLIT_4", "FLASHBACK_TORN", "SPLASH_HERO"])

	for pi in range(panels.size()):
		var p: Dictionary = panels[pi]
		var card := PanelContainer.new()
		card.modulate.a = 0.0
		card.z_index = pi
		card.mouse_filter = Control.MOUSE_FILTER_PASS
		if _is_fullscreen_cinema:
			card.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		else:
			var card_bg := Color(0.04, 0.04, 0.04, 1.0) if _is_monochrome else (Color(0.075, 0.062, 0.050, 1.0) if tpl == "MID_BATTLE_CUTIN" else Color(0.13, 0.095, 0.065, 1.0))
			var card_brd := Color(0.84, 0.84, 0.84, 0.90) if _is_monochrome else (Color(0.30, 0.19, 0.10, 1.0) if tpl == "FLASHBACK_TORN" else INK)
			var card_sb := LialoTheme.make_panel_style(card_bg, card_brd, 3 if _is_monochrome else 4, 2, 4, 4)
			card_sb.shadow_color = Color(0.02, 0.02, 0.02, 0.35)
			card_sb.shadow_size = 4
			card_sb.shadow_offset = Vector2(3, 4)
			card.add_theme_stylebox_override("panel", card_sb)
		_stage_area.add_child(card)

		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 4)
		card.add_child(vb)

		# Narration box leads the panel (read first) for comics; sits at foot as cinema subtitle for CINEMATIC_16_9.
		var is_cutin_tpl := (tpl == "MID_BATTLE_CUTIN")
		var cap_pan := PanelContainer.new()
		var cap_bg := Color(0.05, 0.05, 0.05, 0.92) if _is_monochrome else (Color(0.13, 0.095, 0.06, 0.97) if is_cutin_tpl else Color(0.95, 0.90, 0.77, 1.0))
		var cap_brd := Color(0.80, 0.80, 0.80, 0.78) if _is_monochrome else (Color(accent.r, accent.g, accent.b, 0.85) if is_cutin_tpl else INK)
		var cap_sb := LialoTheme.make_panel_style(cap_bg, cap_brd, 2, 1, 12 if is_cinema else 9, 7 if is_cinema else 5)
		cap_sb.shadow_size = 0
		cap_sb.border_width_bottom = 3
		cap_pan.add_theme_stylebox_override("panel", cap_sb)
		if not is_cinema:
			vb.add_child(cap_pan)

		var cap_lbl := Label.new()
		cap_lbl.text = LialoI18n.tr_field(p, "caption_en", "caption_cs", _lang)
		cap_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cap_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if is_cinema else HORIZONTAL_ALIGNMENT_LEFT
		cap_lbl.custom_minimum_size = Vector2(120, 0)
		cap_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cap_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		cap_lbl.add_theme_font_override("font", _font_body)
		cap_lbl.add_theme_font_size_override("font_size", CAPTION_FONT_LARGE if is_cinema else CAPTION_FONT)
		cap_lbl.add_theme_constant_override("line_spacing", 2 if is_cinema else 1)
		cap_lbl.add_theme_color_override("font_color", Color(0.96, 0.96, 0.96) if _is_monochrome else (Color(0.96, 0.91, 0.79) if is_cutin_tpl else Color(0.10, 0.065, 0.035)))
		cap_pan.add_child(cap_lbl)
		cap_pan.visible = (not _is_fullscreen_cinema) and (cap_lbl.text.strip_edges() != "")

		var art_holder := Control.new()
		art_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
		art_holder.clip_contents = false
		vb.add_child(art_holder)
		if is_cinema:
			vb.add_child(cap_pan)

		var art_clip := Control.new()
		art_clip.set_anchors_preset(Control.PRESET_FULL_RECT)
		art_clip.clip_contents = true
		art_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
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
			stamp_lbl.offset_left = -138; stamp_lbl.offset_right = -10
			stamp_lbl.offset_top = 8; stamp_lbl.offset_bottom = 50
			stamp_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			stamp_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			stamp_lbl.rotation_degrees = -9.0
			stamp_lbl.scale = Vector2(0.2, 0.2)
			stamp_lbl.add_theme_font_override("font", _font_disp)
			stamp_lbl.add_theme_font_size_override("font_size", 21)
			stamp_lbl.add_theme_color_override("font_color", Color(1.0, 0.94, 0.42))
			stamp_lbl.add_theme_color_override("font_outline_color", Color(0.05, 0.01, 0.02))
			stamp_lbl.add_theme_constant_override("outline_size", 7)
			var burst_bg := Control.new()
			burst_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
			burst_bg.show_behind_parent = true
			burst_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var bg_cap := burst_bg
			burst_bg.draw.connect(func():
				var st_sz := bg_cap.size
				var ctr := st_sz * 0.5
				var star := PackedVector2Array()
				for si in range(16):
					var ang := float(si) * TAU / 16.0
					var rr := 1.0 if (si % 2 == 0) else 0.72
					star.append(ctr + Vector2(cos(ang) * st_sz.x * 0.52 * rr, sin(ang) * st_sz.y * 0.62 * rr))
				bg_cap.draw_colored_polygon(star, Color(0.72, 0.14, 0.09, 0.96))
				var star_loop := PackedVector2Array(star)
				star_loop.append(star[0])
				bg_cap.draw_polyline(star_loop, Color(0.04, 0.02, 0.02, 1.0), 2.5, true)
			)
			stamp_lbl.add_child(burst_bg)
			art_holder.add_child(stamp_lbl)

		# Hand-Inked Comic Speech Balloon with Pointed Tail
		var spk := str(p.get("speaker", ""))
		var b_txt := LialoI18n.tr_field(p, "bubble_en", "bubble_cs", _lang)
		var b_style := str(p.get("bubble_style", "normal"))
		var tail_dir := str(p.get("tail_dir", "up_left" if (pi % 2 == 0) else "up_center"))
		var bpan: Control = null
		var bmargin: MarginContainer = null
		var blbl: Label = null
		if b_txt != "":
			bpan = Control.new()
			bpan.anchor_left = 0.035; bpan.anchor_right = 0.965
			bpan.anchor_top = 1.0; bpan.anchor_bottom = 1.0
			bpan.offset_top = -96
			bpan.offset_bottom = -8
			bpan.mouse_filter = Control.MOUSE_FILTER_IGNORE
			bpan.set_meta("bubble_style", b_style)
			var bs_cap := b_style
			var td_cap := tail_dir
			bpan.draw.connect(func(): _draw_comic_speech_balloon(bpan, bs_cap, td_cap))

			var init_insets := _get_bubble_safe_insets(b_style, 340.0)
			bmargin = MarginContainer.new()
			bmargin.set_anchors_preset(Control.PRESET_FULL_RECT)
			bmargin.clip_contents = true
			bmargin.add_theme_constant_override("margin_left", int(init_insets["left"]))
			bmargin.add_theme_constant_override("margin_right", int(init_insets["right"]))
			bmargin.add_theme_constant_override("margin_top", int(init_insets["top"]))
			bmargin.add_theme_constant_override("margin_bottom", int(init_insets["bottom"]))
			bpan.add_child(bmargin)
			var bvb := VBoxContainer.new()
			bvb.add_theme_constant_override("separation", 1)
			bvb.alignment = BoxContainer.ALIGNMENT_CENTER
			bmargin.add_child(bvb)

			var spk_loc := _localize_speaker(spk, _lang)
			var b_text_col := Color(0.06, 0.06, 0.06) if _is_monochrome else (Color(0.88, 0.97, 1.0) if b_style == "ghost" else (Color(1.0, 0.93, 0.82) if b_style == "shout" else Color(0.08, 0.055, 0.035)))
			if spk_loc != "":
				var spk_lbl := Label.new()
				spk_lbl.name = "SpeakerPlate"
				spk_lbl.text = spk_loc.to_upper()
				spk_lbl.add_theme_font_override("font", _font_disp)
				spk_lbl.add_theme_font_size_override("font_size", SPEAKER_FONT)
				var spk_col := Color(0.14, 0.14, 0.14) if _is_monochrome else (Color(0.55, 0.86, 0.96) if b_style == "ghost" else (Color(1.0, 0.80, 0.34) if b_style == "shout" else Color(0.47, 0.20, 0.09)))
				spk_lbl.add_theme_color_override("font_color", spk_col)
				bvb.add_child(spk_lbl)

			blbl = Label.new()
			blbl.text = "“%s”" % b_txt if spk_loc != "" else b_txt
			blbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			blbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			blbl.visible_characters = 0
			# Shape the whole line up front so words never jump lines while the text types on.
			blbl.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
			blbl.add_theme_font_override("font", _font_body)
			blbl.add_theme_font_size_override("font_size", BUBBLE_FONT)
			blbl.add_theme_constant_override("line_spacing", 0)
			blbl.add_theme_color_override("font_color", b_text_col)
			bvb.add_child(blbl)
			art_clip.add_child(bpan)
			bvb.resized.connect(func(): _fit_bubble(bpan, bvb))

		var ink_cover: ColorRect = null
		var ink_mat: ShaderMaterial = null
		if _sh_ink_reveal != null and not _is_headless and not shader_free_mode:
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
			"bubble_panel": bpan,
			"bubble_margin": bmargin,
			"bubble_style": b_style,
			"bubble_lbl": blbl,
			"caption_lbl": cap_lbl,
			"ink_cover": ink_cover,
			"ink_mat": ink_mat,
			"data": p,
			"base_rect": Rect2(),
			"solo_rect": Rect2(),
		})
	_apply_text_scale()


static func is_finished_demo_comic(scene_id: String) -> bool:
	return scene_id == "COMIC_GLOBAL_OPENING"


func _build_placeholder_banner(scene_id: String, panel_data: Dictionary = {}) -> Control:
	# Explicit intentional white PLACEHOLDER panel for unfinished demo comics.
	var wrap := ColorRect.new()
	wrap.set_anchors_preset(Control.PRESET_FULL_RECT)
	wrap.color = Color(0.985, 0.985, 0.985, 1.0)
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var desc_txt := str(panel_data.get("caption_en", panel_data.get("caption", "")))
	if desc_txt.strip_edges().is_empty():
		desc_txt = str(_scene.get("title_en", _scene.get("title", "Intended comic cutscene scene.")))

	var frame := PanelContainer.new()
	frame.set_anchors_preset(Control.PRESET_CENTER)
	frame.custom_minimum_size = Vector2(620, 210)
	frame.position = Vector2(-310, -105)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_theme_stylebox_override("panel", LialoTheme.make_panel_style(Color(1.0, 1.0, 1.0, 1.0), Color(0.12, 0.12, 0.12, 1.0), 3, 6, 28, 22))
	wrap.add_child(frame)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 10)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(vb)

	var badge := Label.new()
	badge.text = "PLACEHOLDER"
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.add_theme_font_override("font", _font_disp)
	badge.add_theme_font_size_override("font_size", 32)
	badge.add_theme_color_override("font_color", Color(0.08, 0.08, 0.08, 1.0))
	vb.add_child(badge)

	var sid_lbl := Label.new()
	sid_lbl.text = scene_id
	sid_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sid_lbl.add_theme_font_override("font", _font_body)
	sid_lbl.add_theme_font_size_override("font_size", 13)
	sid_lbl.add_theme_color_override("font_color", Color(0.38, 0.38, 0.38, 1.0))
	vb.add_child(sid_lbl)

	var desc := Label.new()
	desc.text = "\"%s\"" % desc_txt
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(540, 0)
	desc.add_theme_font_override("font", _font_body)
	desc.add_theme_font_size_override("font_size", 16)
	desc.add_theme_color_override("font_color", Color(0.16, 0.16, 0.16, 1.0))
	vb.add_child(desc)

	return wrap


func _build_panel_art_stack(art_clip: Control, _art_holder: Control, p: Dictionary, accent: Color, pi: int) -> Array[Dictionary]:
	var stack: Array[Dictionary] = []
	var pnum := pi + 1
	var dir_p := "res://assets/story/comics/%s" % _scene_id
	# For crisp fullscreen CINEMATIC_16_9, render the single sharp plate with zero floating cutouts/warps.
	# If this panel uses extracted artwork comets (`artwork_comets`), swap in the inpainted clean background plate
	# and animate the real extracted woodcut comet sprites cleanly along their drawn diagonal trajectories.
	if _is_fullscreen_cinema:
		var fx_prof := str(p.get("fx_profile", ""))
		var comp_tex: Texture2D = null
		var meta_path := "%s/anim_layers/p%d_comets_meta.json" % [dir_p, pnum]
		if fx_prof == "artwork_comets" and FileAccess.file_exists(meta_path):
			var clean_p := "%s/anim_layers/p%d_clean_bg.png" % [dir_p, pnum]
			comp_tex = _load_comic_tex(clean_p)
		if comp_tex == null:
			comp_tex = _load_comic_tex("%s/p%d_composite.png" % [dir_p, pnum])
		if comp_tex == null:
			comp_tex = _load_comic_tex("%s/p%d_L0_bg.png" % [dir_p, pnum])
		if comp_tex == null:
			comp_tex = _load_comic_tex("%s/p%d.png" % [dir_p, pnum])
		if comp_tex != null:
			var tr_c := _make_layer_tex_rect(comp_tex, false)
			tr_c.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			tr_c.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			tr_c.material = null
			art_clip.add_child(tr_c)
			stack.append({"node": tr_c, "depth": 0.0, "base_pos": Vector2.ZERO, "kb_zoom": 1.0, "kind": "COMP"})
			# Phase 6: prefer seamless composited full-frame animation sequences (zero detached overlay seams)
			var loop_meta_path := "%s/anim_layers/p%d_loop_meta.json" % [dir_p, pnum]
			if FileAccess.file_exists(loop_meta_path):
				var lf := FileAccess.open(loop_meta_path, FileAccess.READ)
				if lf != null:
					var parsed: Variant = JSON.parse_string(lf.get_as_text())
					lf.close()
					if parsed is Dictionary:
						var lm := parsed as Dictionary
						var frame_files: Array = lm.get("frames", [])
						var loaded_frames: Array[Texture2D] = []
						for ff in frame_files:
							var fp := "%s/anim_layers/%s" % [dir_p, String(ff)]
							var ft := _load_comic_tex(fp)
							if ft != null:
								loaded_frames.append(ft)
						if not loaded_frames.is_empty():
							tr_c.texture = loaded_frames[0]
							_cinema_fullframe_loops[pi] = {
								"node": tr_c,
								"frames": loaded_frames,
								"fps": float(lm.get("fps", 12.0)),
							}
							if fx_prof == "artwork_comets" and FileAccess.file_exists(meta_path):
								_attach_artwork_comet_sprites(art_clip, meta_path, pi)
							return stack
			# Legacy fallback: P5 full-sky layered parallax + detached ink FX overlays
			var sky_path := "%s/p%d_L1_mid.png" % [dir_p, pnum]
			var fg_mask_path := "%s/p%d_L2_fg.png" % [dir_p, pnum]
			if fx_prof == "dome_arc_pulse" and FileAccess.file_exists(sky_path) and FileAccess.file_exists(fg_mask_path):
				var sky_tex := _load_comic_tex(sky_path)
				var fg_tex := _load_comic_tex(fg_mask_path)
				if sky_tex != null and fg_tex != null:
					var sky_a := _make_layer_tex_rect(sky_tex, false)
					sky_a.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
					sky_a.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
					sky_a.material = null
					var sky_b := _make_layer_tex_rect(sky_tex, false)
					sky_b.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
					sky_b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
					sky_b.material = null
					var fg_tr := _make_layer_tex_rect(fg_tex, false)
					fg_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
					fg_tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
					fg_tr.material = null
					art_clip.add_child(sky_a)
					art_clip.add_child(sky_b)
					art_clip.add_child(fg_tr)
					tr_c.visible = false
					_cinema_sky_pan_items.append({"panel_idx": pi, "a": sky_a, "b": sky_b, "speed": 0.022})
			# Hand-inked B&W frame-by-frame spark/arc FX overlays for P4 & P5
			var fx_prefix := ""
			if fx_prof == "lens_sparks":
				fx_prefix = "p%d_ink_spark" % pnum
			elif fx_prof == "dome_arc_pulse":
				fx_prefix = "p%d_ink_arc" % pnum
			if fx_prefix != "":
				var fx_frames: Array[Texture2D] = []
				for fi in range(5):
					var fpath := "%s/anim_layers/%s_%d.png" % [dir_p, fx_prefix, fi]
					if FileAccess.file_exists(fpath):
						var ft := _load_comic_tex(fpath)
						if ft != null:
							fx_frames.append(ft)
				if not fx_frames.is_empty():
					var fx_tr := _make_layer_tex_rect(fx_frames[0], false)
					fx_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
					fx_tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
					fx_tr.material = null
					art_clip.add_child(fx_tr)
					_active_anim_overlays.append({
						"node": fx_tr,
						"frames": fx_frames,
						"fps": 9.5,
						"panel_idx": pi,
						"base_ax": 0.0,
						"base_ay": 0.0,
						"w": 1.0,
						"h": 1.0,
						"drift_x": 0.0,
						"drift_y": 0.0,
					})
			if fx_prof == "artwork_comets" and FileAccess.file_exists(meta_path):
				_attach_artwork_comet_sprites(art_clip, meta_path, pi)
			return stack
	var l0_tex := _load_comic_tex("%s/p%d_L0_bg.png" % [dir_p, pnum])
	var l1_tex := _load_comic_tex("%s/p%d_L1_mid.png" % [dir_p, pnum])
	var l2_fx_tex := _load_comic_tex("%s/p%d_L2_fx.png" % [dir_p, pnum]) if _is_monochrome else null
	var em_tex := _load_comic_tex("%s/p%d_emissive.png" % [dir_p, pnum])
	var l3_tex := _load_comic_tex("%s/p%d_L3_fg.png" % [dir_p, pnum])

	if l0_tex == null:
		l0_tex = _load_comic_tex("%s/p%d.png" % [dir_p, pnum])
	if l0_tex == null:
		l0_tex = _load_comic_tex("res://assets/story/comics/%s_p%d.png" % [_scene_id, pnum])

	if l0_tex != null:
		var tr0 := _make_layer_tex_rect(l0_tex, false)
		_apply_panel_grade(tr0, 0.0, 0.0, 0.14)
		art_clip.add_child(tr0)
		stack.append({"node": tr0, "depth": 0.35, "base_pos": Vector2.ZERO, "kb_zoom": 1.045, "kind": "L0"})

		if l1_tex != null:
			var tr1 := _make_layer_tex_rect(l1_tex, false)
			if not shader_free_mode and _sh_panel_grade != null and not _is_headless:
				_apply_panel_grade(tr1, 0.0042, 1.7 + float(pi) * 0.2, 0.24)
			elif not shader_free_mode and _sh_puppet_sway != null and not _is_headless:
				var sm := ShaderMaterial.new()
				sm.shader = _sh_puppet_sway
				sm.set_shader_parameter("u_amp", 0.0042)
				sm.set_shader_parameter("u_speed", 1.7 + float(pi) * 0.2)
				tr1.material = sm
				_sway_mats.append(sm)
			art_clip.add_child(tr1)
			stack.append({"node": tr1, "depth": 0.72, "base_pos": Vector2.ZERO, "kb_zoom": 1.08, "kind": "L1"})

		# p*_L2_fx is loaded only for monochrome B&W motion-comic plates (clean atmospheric overlay).
		if l2_fx_tex != null:
			var tr_fx := _make_layer_tex_rect(l2_fx_tex, false)
			tr_fx.modulate = Color(1.0, 1.0, 1.0, 0.72)
			art_clip.add_child(tr_fx)
			stack.append({"node": tr_fx, "depth": 0.80, "base_pos": Vector2.ZERO, "kb_zoom": 1.06, "kind": "L2_FX"})
		for fx_tex in [em_tex]:
			if fx_tex != null:
				var tr2 := _make_layer_tex_rect(fx_tex, true)
				tr2.modulate = Color(1.0, 1.0, 1.0, 0.45 if _is_monochrome else 0.74)
				art_clip.add_child(tr2)
				stack.append({"node": tr2, "depth": 0.88, "base_pos": Vector2.ZERO, "kb_zoom": 1.07, "kind": "L2"})

		if l3_tex != null:
			var tr3 := _make_layer_tex_rect(l3_tex, false)
			tr3.offset_left = -10.0; tr3.offset_right = 10.0
			tr3.offset_top = -10.0; tr3.offset_bottom = 10.0
			# Clipped with the art: the foreground pass used to poke corner marks past the ink frame.
			art_clip.add_child(tr3)
			stack.append({"node": tr3, "depth": 1.25, "base_pos": Vector2(-10.0, -10.0), "kb_zoom": 1.03, "kind": "L3"})
	if l0_tex == null:
		var cv := Control.new()
		cv.set_anchors_preset(Control.PRESET_FULL_RECT)
		var motif_cap: String = str(p.get("motif", "theodoric_lantern"))
		var idx_cap: int = pi
		cv.draw.connect(func(): _draw_comic_motif(cv, motif_cap, accent, idx_cap))
		art_clip.add_child(cv)
		var banner := _build_placeholder_banner(_scene_id, p)
		art_clip.add_child(banner)
		stack.append({"node": cv, "depth": 0.45, "base_pos": Vector2.ZERO, "kb_zoom": 1.06, "kind": "PROC"})

	# Selective monochrome animation overlays (fire, smoke, mammoths, horses, banners, aurora, motes)
	var anim_specs: Variant = p.get("anim_overlays", [])
	if anim_specs is Array and not (anim_specs as Array).is_empty():
		var anim_layer := Control.new()
		anim_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
		anim_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		anim_layer.clip_contents = true
		art_clip.add_child(anim_layer)
		for spec_v in (anim_specs as Array):
			if not (spec_v is Dictionary):
				continue
			var spec: Dictionary = spec_v
			var aid := str(spec.get("id", ""))
			var frames := _load_animation_frames(aid)
			if frames.is_empty():
				continue
			var atr := TextureRect.new()
			atr.texture = frames[0]
			atr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			atr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			atr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			atr.anchor_left = float(spec.get("x", 0.0))
			atr.anchor_top = float(spec.get("y", 0.0))
			atr.anchor_right = atr.anchor_left + float(spec.get("w", 1.0))
			atr.anchor_bottom = atr.anchor_top + float(spec.get("h", 1.0))
			atr.modulate = Color(1.0, 1.0, 1.0, clampf(float(spec.get("opacity", 0.72)), 0.05, 1.0))
			anim_layer.add_child(atr)
			_active_anim_overlays.append({
				"node": atr,
				"panel_idx": pi,
				"id": aid,
				"frames": frames,
				"fps": maxf(1.0, float(spec.get("fps", 6.0))),
				"base_ax": atr.anchor_left,
				"base_ay": atr.anchor_top,
				"w": float(spec.get("w", 1.0)),
				"h": float(spec.get("h", 1.0)),
				"drift_x": float(spec.get("drift_x", 0.0)),
				"drift_y": float(spec.get("drift_y", 0.0)),
			})

	return stack


func _attach_artwork_comet_sprites(art_clip: Control, meta_path: String, pi: int) -> void:
	var txt := FileAccess.get_file_as_string(meta_path)
	if txt.is_empty():
		return
	var parsed: Variant = JSON.parse_string(txt)
	if not (parsed is Dictionary):
		return
	var comets_v: Variant = (parsed as Dictionary).get("comets", [])
	if not (comets_v is Array):
		return
	var layer := Control.new()
	layer.name = "ArtworkCometsLayer"
	layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.clip_contents = true
	art_clip.add_child(layer)
	for i in range((comets_v as Array).size()):
		var cd_v: Variant = (comets_v as Array)[i]
		if not (cd_v is Dictionary):
			continue
		var cd: Dictionary = cd_v
		var fp := str(cd.get("file", ""))
		var ctex := _load_comic_tex(fp)
		if ctex == null:
			continue
		var ctr := TextureRect.new()
		ctr.texture = ctex
		ctr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ctr.stretch_mode = TextureRect.STRETCH_SCALE
		ctr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		ctr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var ax := float(cd.get("x_norm", 0.0))
		var ay := float(cd.get("y_norm", 0.0))
		var aw := float(cd.get("w_norm", 0.1))
		var ah := float(cd.get("h_norm", 0.1))
		ctr.anchor_left = ax
		ctr.anchor_top = ay
		ctr.anchor_right = ax + aw
		ctr.anchor_bottom = ay + ah
		layer.add_child(ctr)
		_cinema_comet_items.append({
			"node": ctr,
			"panel_idx": pi,
			"x": ax,
			"y": ay,
			"w": aw,
			"h": ah,
			"vx": float(cd.get("vx_norm", -0.08)),
			"vy": float(cd.get("vy_norm", 0.08)),
			"period": maxf(2.0, float(cd.get("period_sec", 5.5))),
			"phase": float(i) * 0.31,
		})


func _load_animation_frames(anim_id: String) -> Array[Texture2D]:
	if anim_id == "":
		return []
	if _anim_frame_cache.has(anim_id):
		return _anim_frame_cache[anim_id]
	var out: Array[Texture2D] = []
	var base := "res://assets/story/animations/%s" % anim_id
	for i in range(16):
		var fp := "%s/frame_%02d.png" % [base, i]
		if ResourceLoader.exists(fp) or FileAccess.file_exists(fp):
			var t := _load_comic_tex(fp)
			if t != null:
				out.append(t)
		elif i > 0:
			break
	_anim_frame_cache[anim_id] = out
	return out


func _apply_panel_grade(tr: TextureRect, sway_amp: float, sway_speed: float, shadow_lift: float = 0.14) -> void:
	if shader_free_mode or _sh_panel_grade == null or _is_headless:
		tr.material = null
		return
	var gm := ShaderMaterial.new()
	gm.shader = _sh_panel_grade
	var sep := 0.0 if _is_monochrome else float(_scene.get("sepia", 0.0))
	var tpl := str(_scene.get("template", ""))
	gm.set_shader_parameter("u_amp", sway_amp)
	gm.set_shader_parameter("u_speed", sway_speed)
	gm.set_shader_parameter("u_sepia", clampf(sep, 0.0, 1.0) * 0.85)
	if _is_monochrome:
		gm.set_shader_parameter("u_tint", Color(1.0, 1.0, 1.0))
		gm.set_shader_parameter("u_contrast", 1.06)
		gm.set_shader_parameter("u_desat", 1.0)
	else:
		gm.set_shader_parameter("u_tint", Color(1.03, 0.98, 0.88) if sep > 0.1 else Color(1.04, 1.02, 0.97))
		gm.set_shader_parameter("u_contrast", 1.06 if tpl == "MID_BATTLE_CUTIN" else 1.0)
		gm.set_shader_parameter("u_desat", 0.0 if tpl == "MID_BATTLE_CUTIN" else 0.06)
	gm.set_shader_parameter("u_shadow_lift", shadow_lift)
	tr.material = gm
	tr.set_meta("grade_mat", gm)
	_grade_mats.append(gm)


func _set_panel_grade(entry: Dictionary, param: String, value: float) -> void:
	for ld_v in entry.get("layers", []):
		var ld: Dictionary = ld_v
		var n := ld.get("node", null) as Node
		if is_instance_valid(n) and n.has_meta("grade_mat"):
			(n.get_meta("grade_mat") as ShaderMaterial).set_shader_parameter(param, value)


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
	var gap := PANEL_GUTTER

	match tpl:
		"CINEMATIC_16_9":
			if _is_fullscreen_cinema:
				for i in range(count):
					rects.append(Rect2(Vector2.ZERO, area))
			else:
				var target_ratio := 16.0 / 9.0
				var w_c := area.x
				var h_c := w_c / target_ratio
				if h_c > area.y:
					h_c = area.y
					w_c = h_c * target_ratio
				var pos_c := (area - Vector2(w_c, h_c)) * 0.5
				for i in range(count):
					rects.append(Rect2(pos_c, Vector2(w_c, h_c)))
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
	var solo := _get_solo_panel_rect(area)
	var center_first := _should_center_solo_panel()
	if is_instance_valid(_folio_ornament):
		_folio_ornament.visible = center_first
		if center_first:
			_folio_ornament.queue_redraw()
	for i in range(mini(rects.size(), _panel_nodes.size())):
		var br := rects[i]
		_panel_nodes[i]["base_rect"] = br
		if i == 0:
			_panel_nodes[i]["solo_rect"] = solo
		var old_tw: Tween = _panel_nodes[i].get("enter_tween", null) as Tween
		if old_tw != null and old_tw.is_valid():
			old_tw.kill()
		var r := solo if (i == 0 and center_first) else br
		var card := _panel_nodes[i]["card"] as PanelContainer
		if is_instance_valid(card):
			card.position = r.position
			card.size = r.size
			card.pivot_offset = r.size * 0.5
			if i <= _panel_idx:
				card.scale = Vector2.ONE
				card.modulate.a = 1.0
				if str(_scene.get("template", "")) != "MID_BATTLE_CUTIN":
					card.rotation_degrees = 0.0
	if is_instance_valid(_page_pan):
		_page_base_pos = _page_pan.position
	_fit_bubbles.call_deferred()
	if is_instance_valid(_slots_ctrl):
		_slots_ctrl.queue_redraw()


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
	var center_first := _should_center_solo_panel()
	if _panel_idx == 0 and center_first:
		base_r = entry.get("solo_rect", base_r)
		if is_instance_valid(_folio_ornament):
			_folio_ornament.visible = true
			_folio_ornament.queue_redraw()
	elif _panel_idx == 1 and _panel_nodes.size() > 1 and str(_scene.get("template", "")) != "MID_BATTLE_CUTIN":
		var p0 := _panel_nodes[0]
		var c0 := p0["card"] as PanelContainer
		var r0: Rect2 = p0.get("base_rect", Rect2())
		if is_instance_valid(c0) and r0.size.x > 10.0:
			if _panel_tween and _panel_tween.is_valid():
				_panel_tween.kill()
			c0.pivot_offset = r0.size * 0.5
			_panel_tween = c0.create_tween()
			_panel_tween.set_parallel(true)
			_panel_tween.tween_property(c0, "position", r0.position, 0.36).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
			_panel_tween.tween_property(c0, "size", r0.size, 0.36).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		if is_instance_valid(_folio_ornament):
			_folio_ornament.visible = false
	var is_cinema := (str(_scene.get("template", "")) == "CINEMATIC_16_9")
	_panel_elapsed = 0.0
	if is_cinema:
		for i in range(_panel_nodes.size()):
			var ci := _panel_nodes[i]["card"] as PanelContainer
			if is_instance_valid(ci):
				ci.visible = (i == _panel_idx)
				if i == _panel_idx:
					ci.modulate.a = 1.0
	_panel_timer = compute_panel_duration(pdata)
	if _is_fullscreen_cinema:
		_init_cinema_fx(str(pdata.get("fx_profile", "none")), _panel_idx)

	if is_instance_valid(_vo_player):
		_vo_player.stop()
		if AudioServer.get_bus_index("VO") >= 0:
			_vo_player.bus = "VO"
		var vo_candidates: Array[String] = []
		if _scene_id == "COMIC_GLOBAL_OPENING":
			for ext in ["mp3", "ogg", "wav"]:
				vo_candidates.append("res://assets/audio/voice/comic_global_opening/p%02d_narration.%s" % [_panel_idx + 1, ext])
		vo_candidates.append("res://assets/audio/vo/%s_p%d_%s.ogg" % [_scene_id, _panel_idx + 1, _lang])
		vo_candidates.append("res://assets/audio/vo/%s_p%d_en.ogg" % [_scene_id, _panel_idx + 1])
		var vo_path := ""
		for vc in vo_candidates:
			if ResourceLoader.exists(vc) or FileAccess.file_exists(vc):
				vo_path = vc
				break
		if not _is_headless and vo_path != "":
			var vo_stream := load(vo_path) as AudioStream
			if vo_stream != null:
				_vo_player.stream = vo_stream
				_vo_player.play()

	var sfx_k := str(pdata.get("sfx", ""))
	if not _is_headless:
		if sfx_k != "":
			sfx_requested.emit(sfx_k)
		# Phase 4: Only emit stamp-based legacy SFX on non-fullscreen comic pages; fullscreen cinema
		# uses strictly explicit panel sfx + narration + BGM so zero stray sword/shing sounds play.
		if not _is_fullscreen_cinema:
			var stamp_u := str(pdata.get("stamp", "")).to_upper()
			if "CRACK" in stamp_u or "SHATTER" in stamp_u or "BREAK" in stamp_u:
				sfx_requested.emit("comic_seal_crack")
			elif "SHING" in stamp_u or "CLINK" in stamp_u or "CLANG" in stamp_u:
				sfx_requested.emit("comic_shing")
			elif "SLAM" in stamp_u or "THUD" in stamp_u or "DEAL" in stamp_u:
				sfx_requested.emit("comic_wooden_slam")

	if _should_center_solo_panel():
		pass
	elif str(_scene.get("template", "")) == "CINEMATIC_16_9":
		for i in range(_panel_nodes.size()):
			var ci := _panel_nodes[i]["card"] as PanelContainer
			if is_instance_valid(ci):
				ci.visible = (i == _panel_idx)
				if i == _panel_idx:
					ci.modulate.a = 1.0
	if _is_fullscreen_cinema and _panel_idx >= 0 and _panel_idx < _panel_nodes.size():
		var prev_pd: Dictionary = _panel_nodes[_panel_idx].get("data", {})
		_animate_cinema_caption(LialoI18n.tr_field(prev_pd, "caption_en", "caption_cs", _lang))
	_focus_panel_visuals(_panel_idx)
	_update_confirm_footer()
	if is_instance_valid(_slots_ctrl):
		_slots_ctrl.queue_redraw()

	var tpl := str(_scene.get("template", "STACKED_SPLIT_4"))
	var enter_style := "cinema_fade" if tpl == "CINEMATIC_16_9" else str(pdata.get("enter_style", DEFAULT_ENTERS[_panel_idx % DEFAULT_ENTERS.size()]))
	# Panels settle square on the page so gutters stay even; only the battle cut-in keeps a kick.
	var end_tilt := 0.0
	if tpl == "MID_BATTLE_CUTIN":
		end_tilt = -1.2 if (_panel_idx % 2 == 0) else 1.2

	var start_off := Vector2.ZERO
	var start_sc := Vector2(1.0, 1.0) if tpl == "CINEMATIC_16_9" else Vector2(0.94, 0.94)
	var start_rot := 0.0 if tpl == "CINEMATIC_16_9" else end_tilt * 2.0
	match enter_style:
		"slide_left":
			start_off = Vector2(-220.0, 0.0)
			start_sc = Vector2(0.96, 0.96)
			start_rot = -2.2
			if not _is_headless and not _is_fullscreen_cinema:
				sfx_requested.emit("comic_ink_brush")
		"slash_right":
			start_off = Vector2(240.0, -28.0)
			start_sc = Vector2(0.95, 0.95)
			start_rot = 3.2
			_slash_fx_timer = 0.30
			_slash_rect = base_r
			if not _is_headless and not _is_fullscreen_cinema:
				sfx_requested.emit("comic_whoosh")
		"drop_top":
			start_off = Vector2(0.0, -170.0)
			start_sc = Vector2(0.96, 0.96)
			start_rot = 0.0
			if not _is_headless and not _is_fullscreen_cinema:
				sfx_requested.emit("comic_ink_brush")
		"rise_bottom":
			start_off = Vector2(0.0, 175.0)
			start_sc = Vector2(0.95, 0.95)
			start_rot = 0.0
			if not _is_headless and not _is_fullscreen_cinema:
				sfx_requested.emit("comic_ink_brush")
		"zoom_punch":
			start_off = Vector2.ZERO
			start_sc = Vector2(0.68, 0.68)
			start_rot = end_tilt * 2.5
			if not _is_headless and not _is_fullscreen_cinema:
				sfx_requested.emit("comic_wooden_slam")

	card.pivot_offset = base_r.size * 0.5
	card.position = base_r.position + start_off
	card.size = base_r.size
	card.rotation_degrees = start_rot
	card.scale = start_sc
	var tw := card.create_tween()
	entry["enter_tween"] = tw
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
	var cam_cfg: Dictionary = pdata.get("camera", {}) if (pdata.get("camera", {}) is Dictionary) else {}
	var z_from := float(cam_cfg.get("zoom_from", 1.0))
	var z_to := float(cam_cfg.get("zoom_to", -1.0))
	var rm_active := UiMotion.is_reduced_motion()
	for ld_v in layer_stack:
		var ld: Dictionary = ld_v
		var lnode := ld["node"] as Control
		if is_instance_valid(lnode):
			lnode.pivot_offset = lnode.size * 0.5
			if _is_fullscreen_cinema or rm_active:
				lnode.scale = Vector2.ONE
				lnode.position = ld.get("base_pos", Vector2.ZERO)
				lnode.rotation_degrees = 0.0
			else:
				var target_z := z_to if z_to > 0.0 else float(ld.get("kb_zoom", 1.06))
				lnode.scale = Vector2(z_from, z_from)
				var kb := lnode.create_tween()
				kb.tween_property(lnode, "scale", Vector2(target_z, target_z), _panel_timer + 0.5).set_trans(Tween.TRANS_SINE)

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
			_set_panel_grade(entry, "u_impact_invert", 1.0)
			_grade_impact_on = true
			if is_instance_valid(_post_mat) and is_instance_valid(_post_rect) and _post_rect.visible:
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
		var graded := not _grade_mats.is_empty()
		if i < active_idx:
			if graded:
				_set_panel_grade(_panel_nodes[i], "u_dim", 0.40)
				c.modulate = Color(0.94, 0.92, 0.90, 1.0)
			else:
				c.modulate = Color(0.80, 0.78, 0.76, 1.0)
		elif i == active_idx:
			_set_panel_grade(_panel_nodes[i], "u_dim", 0.0)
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
	if _entry_bridge_active:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_skip_entry_bridge()
			accept_event()
		return
	if not _playing:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		advance_or_finish()
		accept_event()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if _entry_bridge_active:
		if event is InputEventKey and event.pressed and not event.echo:
			var bke := event as InputEventKey
			if bke.keycode == KEY_ESCAPE or bke.keycode == KEY_SPACE or bke.keycode == KEY_ENTER or bke.keycode == KEY_KP_ENTER:
				_skip_entry_bridge()
				get_viewport().set_input_as_handled()
		return
	if not _playing:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var ke := event as InputEventKey
		var panels: Array = _scene.get("panels", [])
		var is_last := (_panel_idx >= panels.size() - 1)
		if ke.keycode == KEY_ESCAPE:
			# Deliberate 4.0s hold-to-skip handled continuously in _process()
			get_viewport().set_input_as_handled()
		elif ke.keycode == KEY_SPACE or ke.keycode == KEY_ENTER or ke.keycode == KEY_KP_ENTER or ke.keycode == KEY_RIGHT:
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
	_panel_elapsed += dt
	if _advance_cooldown > 0.0:
		_advance_cooldown = maxf(0.0, _advance_cooldown - dt)
	if is_instance_valid(_cinema_fx_ctrl) and _cinema_fx_ctrl.visible:
		_cinema_fx_ctrl.queue_redraw()
	# Deliberate 4.0s hold-to-skip ESC progression (releases reset cleanly)
	if not _is_headless and Input.is_key_pressed(KEY_ESCAPE):
		_skip_hold_sec = minf(SKIP_HOLD_DURATION, _skip_hold_sec + dt)
		if is_instance_valid(_skip_hold_layer):
			_skip_hold_layer.visible = true
		if is_instance_valid(_skip_hold_bar):
			_skip_hold_bar.value = _skip_hold_sec / SKIP_HOLD_DURATION
		if _skip_hold_sec >= SKIP_HOLD_DURATION:
			_skip_hold_sec = 0.0
			stop_scene()
			return
	elif _skip_hold_sec > 0.0:
		_skip_hold_sec = 0.0
		if is_instance_valid(_skip_hold_bar):
			_skip_hold_bar.value = 0.0
		if is_instance_valid(_skip_hold_layer):
			_skip_hold_layer.visible = false
	var rm_now := UiMotion.is_reduced_motion()

	# Advance integrated full-frame composited animation loops (zero detached overlay seams)
	if _cinema_fullframe_loops.has(_panel_idx):
		var loop_d: Dictionary = _cinema_fullframe_loops[_panel_idx]
		var l_node := loop_d.get("node", null) as TextureRect
		var l_frames: Array = loop_d.get("frames", [])
		if is_instance_valid(l_node) and not l_frames.is_empty():
			var l_fi := 0 if rm_now else (int(floor(_fx_time * float(loop_d.get("fps", 12.0)))) % l_frames.size())
			if l_fi != _cinema_fullframe_last_idx or l_node.texture != l_frames[l_fi]:
				l_node.texture = l_frames[l_fi]
				_cinema_fullframe_last_idx = l_fi

	# Advance selective monochrome animation overlays for active panel
	if not _active_anim_overlays.is_empty():
		var p_data: Dictionary = _panel_nodes[_panel_idx].get("data", {}) if (_panel_idx >= 0 and _panel_idx < _panel_nodes.size()) else {}
		var p_dur := maxf(1.0, float(p_data.get("dur", 4.0)))
		var p_u := clampf(_panel_elapsed / p_dur, 0.0, 1.0)
		for ov in _active_anim_overlays:
			var atr := ov.get("node", null) as TextureRect
			if not is_instance_valid(atr):
				continue
			if int(ov.get("panel_idx", -1)) != _panel_idx:
				continue
			var frames: Array = ov.get("frames", [])
			if frames.is_empty():
				continue
			if rm_now:
				atr.texture = frames[0]
				atr.anchor_left = float(ov.get("base_ax", 0.0))
				atr.anchor_right = atr.anchor_left + float(ov.get("w", 1.0))
				atr.anchor_top = float(ov.get("base_ay", 0.0))
				atr.anchor_bottom = atr.anchor_top + float(ov.get("h", 1.0))
			else:
				var fi := int(floor(_fx_time * float(ov.get("fps", 6.0)))) % frames.size()
				atr.texture = frames[fi]
				var dx := float(ov.get("drift_x", 0.0)) * p_u
				var dy := float(ov.get("drift_y", 0.0)) * p_u
				atr.anchor_left = float(ov.get("base_ax", 0.0)) + dx
				atr.anchor_right = atr.anchor_left + float(ov.get("w", 1.0))
				atr.anchor_top = float(ov.get("base_ay", 0.0)) + dy
				atr.anchor_bottom = atr.anchor_top + float(ov.get("h", 1.0))

	# Advance Panel 5 full-sky seamless nocturnal cloud/starlight plate behind foreground dome mask
	if not _cinema_sky_pan_items.is_empty():
		for sk in _cinema_sky_pan_items:
			if int(sk.get("panel_idx", -1)) != _panel_idx:
				continue
			var sa := sk.get("a", null) as TextureRect
			var sb := sk.get("b", null) as TextureRect
			if not is_instance_valid(sa) or not is_instance_valid(sb):
				continue
			var off := 0.0 if rm_now else fmod(_fx_time * float(sk.get("speed", 0.022)), 1.0)
			sa.anchor_left = -off
			sa.anchor_right = 1.0 - off
			sb.anchor_left = 1.0 - off
			sb.anchor_right = 2.0 - off

	# Advance extracted artwork-integrated comet sprites smoothly along their drawn diagonal trajectories
	if not _cinema_comet_items.is_empty():
		for cm in _cinema_comet_items:
			var ctr := cm.get("node", null) as TextureRect
			if not is_instance_valid(ctr):
				continue
			if int(cm.get("panel_idx", -1)) != _panel_idx:
				continue
			var bx := float(cm.get("x", 0.0))
			var by := float(cm.get("y", 0.0))
			var bw := float(cm.get("w", 0.1))
			var bh := float(cm.get("h", 0.1))
			if rm_now:
				ctr.anchor_left = bx
				ctr.anchor_right = bx + bw
				ctr.anchor_top = by
				ctr.anchor_bottom = by + bh
				ctr.modulate.a = 1.0
			else:
				var u := fmod(_panel_elapsed / float(cm.get("period", 5.5)) + float(cm.get("phase", 0.0)), 1.0)
				# Travel softly around original drawn coordinate (-0.32..+0.68) with smooth fade at loop ends
				var travel := u - 0.32
				var ox := bx + float(cm.get("vx", -0.08)) * travel
				var oy := by + float(cm.get("vy", 0.08)) * travel
				ctr.anchor_left = ox
				ctr.anchor_right = ox + bw
				ctr.anchor_top = oy
				ctr.anchor_bottom = oy + bh
				ctr.modulate.a = clampf(sin(u * PI) * 1.45, 0.0, 1.0)

	# Gentle camera pan ONLY for non-fullscreen legacy plates (fullscreen CINEMATIC_16_9 stays pixel-sharp and static)
	if (not _is_fullscreen_cinema) and str(_scene.get("template", "")) == "CINEMATIC_16_9" and _panel_idx >= 0 and _panel_idx < _panel_nodes.size():
		var cur_e: Dictionary = _panel_nodes[_panel_idx]
		var cam_d: Dictionary = (cur_e.get("data", {}) as Dictionary).get("camera", {})
		var p_from: Vector2 = cam_d.get("pan_from", Vector2.ZERO)
		var p_to: Vector2 = cam_d.get("pan_to", Vector2.ZERO)
		var pd := maxf(1.0, float((cur_e.get("data", {}) as Dictionary).get("dur", 4.0)))
		var pu := clampf(_panel_elapsed / pd, 0.0, 1.0)
		var pan_off := Vector2.ZERO if rm_now else p_from.lerp(p_to, pu)
		for ld_v in cur_e.get("layers", []):
			var ld_c: Dictionary = ld_v
			var ln := ld_c.get("node", null) as Control
			if is_instance_valid(ln) and str(ld_c.get("kind", "")) != "L3":
				ln.position = (ld_c.get("base_pos", Vector2.ZERO) as Vector2) + pan_off * float(ld_c.get("depth", 0.5))

	for sm in _sway_mats:
		if is_instance_valid(sm):
			sm.set_shader_parameter("u_time", _fx_time)
	for gm in _grade_mats:
		if is_instance_valid(gm):
			gm.set_shader_parameter("u_time", _fx_time)
	if _impact_timer > 0.0 and not is_instance_valid(_post_mat):
		_impact_timer = maxf(0.0, _impact_timer - dt)
	if _impact_timer <= 0.0 and _grade_impact_on:
		_grade_impact_on = false
		for gm in _grade_mats:
			if is_instance_valid(gm):
				gm.set_shader_parameter("u_impact_invert", 0.0)
	if is_instance_valid(_post_mat):
		_post_mat.set_shader_parameter("u_time", _fx_time)
		if _impact_timer > 0.0:
			_impact_timer = maxf(0.0, _impact_timer - dt)
			if _impact_timer <= 0.0:
				_post_mat.set_shader_parameter("u_impact_invert", 0.0)

	if _slash_fx_timer > 0.0:
		_slash_fx_timer = maxf(0.0, _slash_fx_timer - dt)

	if not _is_headless and not _is_fullscreen_cinema:
		var vp_sz := get_viewport_rect().size
		if vp_sz.x > 10.0 and vp_sz.y > 10.0:
			var rm := UiMotion.is_reduced_motion()
			var m_pos := get_viewport().get_mouse_position()
			var m_valid := is_finite(m_pos.x) and is_finite(m_pos.y) and m_pos.x >= 0.0 and m_pos.x <= vp_sz.x and m_pos.y >= 0.0 and m_pos.y <= vp_sz.y
			var m_norm := ((m_pos / vp_sz) - Vector2(0.5, 0.5)) if (m_valid and not rm) else Vector2.ZERO
			m_norm = Vector2(clampf(m_norm.x, -0.5, 0.5), clampf(m_norm.y, -0.5, 0.5))
			for i in range(_panel_nodes.size()):
				var entry: Dictionary = _panel_nodes[i]
				for ld_v in entry.get("layers", []):
					var ld: Dictionary = ld_v
					var lnode := ld["node"] as Control
					if is_instance_valid(lnode):
						var base_p: Vector2 = ld.get("base_pos", Vector2.ZERO)
						var depth := float(ld.get("depth", 0.5))
						var idle_sway := Vector2.ZERO if rm else Vector2(sin(_fx_time * 1.15 + float(i)) * 2.2, cos(_fx_time * 0.88 + depth * 2.0) * 1.5) * depth
						var target := base_p - m_norm * (12.0 * depth) + idle_sway
						lnode.position = lnode.position.lerp(target, minf(1.0, dt * 8.0))
						if shader_free_mode and str(ld.get("kind", "")) == "L1" and not rm:
							lnode.pivot_offset = lnode.size * 0.5
							lnode.rotation_degrees = sin(_fx_time * 1.45 + float(i)) * 0.42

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
	var count := 48 if kind in ["rain", "sand", "embers", "snow", "bw_sand", "bw_sparks", "temporal_particles"] else 26
	for _i in range(count):
		var vx := -0.09 if kind in ["rain", "lightning"] else (0.19 if kind in ["sand", "bw_sand"] else (-0.025 if kind == "snow" else _rng.randf_range(-0.035, 0.035)))
		var vy := 0.58 if kind in ["rain", "lightning"] else (0.16 if kind == "snow" else (-0.09 if kind in ["embers", "smoke", "bw_smoke", "bw_sparks"] else _rng.randf_range(-0.03, 0.04)))
		_weather_pts.append({
			"x": _rng.randf(),
			"y": _rng.randf(),
			"vx": vx,
			"vy": vy,
			"sz": _rng.randf_range(2.0, 5.5),
			"kind": kind,
		})


func _draw_weather() -> void:
	if UiMotion.is_reduced_motion():
		return
	var sz := size
	if sz.x < 10.0 or sz.y < 10.0:
		return
	var art_rects: Array[Rect2] = []
	for pi in range(mini(_panel_idx + 1, _panel_nodes.size())):
		var c := _panel_nodes[pi].get("card", null) as Control
		if is_instance_valid(c) and c.visible:
			art_rects.append(Rect2(c.global_position - global_position, c.size).grow(-6.0))
	for p in _weather_pts:
		var pos := Vector2(float(p["x"]) * sz.x, float(p["y"]) * sz.y)
		var inside := false
		for ar in art_rects:
			if ar.has_point(pos):
				inside = true
				break
		if not inside:
			continue
		var kind := str(p["kind"])
		var s := float(p["sz"])
		if kind == "rain" or kind == "lightning":
			var rcol := Color(0.90, 0.90, 0.90, 0.30) if _is_monochrome else Color(0.68, 0.86, 1.0, 0.28)
			_weather_ctrl.draw_line(pos, pos + Vector2(-4.0, 17.0), rcol, 1.3)
		elif kind == "snow":
			_weather_ctrl.draw_circle(pos, s * 0.58, Color(0.95, 0.95, 0.95, 0.52))
		elif kind == "temporal_particles":
			_weather_ctrl.draw_circle(pos, s * 0.62, Color(0.96, 0.96, 0.96, 0.48))
		elif kind == "bw_sand":
			_weather_ctrl.draw_circle(pos, s * 0.55, Color(0.86, 0.86, 0.86, 0.32))
		elif kind == "bw_sparks":
			_weather_ctrl.draw_circle(pos, s * 0.65, Color(0.96, 0.96, 0.96, 0.50))
		elif kind == "bw_smoke":
			_weather_ctrl.draw_circle(pos, s * 3.0, Color(0.80, 0.80, 0.80, 0.08))
		elif kind == "aurora":
			_weather_ctrl.draw_circle(pos, s * 1.4, Color(0.92, 0.92, 0.92, 0.14))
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


func _animate_cinema_caption(next_txt: String) -> void:
	if not is_instance_valid(_cinema_cap_lbl):
		return
	if _cinema_cap_tween and _cinema_cap_tween.is_valid():
		_cinema_cap_tween.kill()
	var clean := next_txt.strip_edges()
	# Always set text immediately & never mutate VBoxContainer offsets inside MarginContainer (keeps caption anchored at bottom!)
	_cinema_cap_lbl.text = clean
	if clean.is_empty():
		_cinema_cap_lbl.modulate.a = 0.0
		return
	if UiMotion.is_reduced_motion() or _is_headless:
		_cinema_cap_lbl.modulate.a = 1.0
		return
	_cinema_cap_lbl.modulate.a = 0.0
	_cinema_cap_tween = create_tween()
	_cinema_cap_tween.tween_property(_cinema_cap_lbl, "modulate:a", 1.0, 0.34).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _draw_panel_ornament_and_glint(cv: Control, accent: Color, idx: int) -> void:
	if _is_fullscreen_cinema:
		return
	var s := cv.size
	if s.x < 24.0 or s.y < 24.0:
		return
	# Single printed keyline inside the ink border: era accent, no rivets or tick marks.
	cv.draw_rect(Rect2(Vector2(4, 4), s - Vector2(8, 8)), Color(accent.r, accent.g, accent.b, 0.42), false, 1.0)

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
		var a := sin(t * PI) * 0.05
		cv.draw_colored_polygon(poly, Color(accent.r, accent.g, accent.b, a))


func _draw_comic_motif(cv: Control, motif: String, accent: Color, _idx: int) -> void:
	var s := cv.size
	if s.x < 20.0 or s.y < 20.0:
		return
	var ink := Color(0.04, 0.028, 0.022)
	var paper := Color(0.92, 0.85, 0.70)
	var warm_sky := Color(0.16, 0.12, 0.09)
	if motif == "sepia_flashback":
		warm_sky = Color(0.24, 0.18, 0.12)
	elif motif == "sunrise_tavern":
		warm_sky = Color(0.28, 0.19, 0.10)
	elif motif in ["desert_obelisk", "pharaoh_scarab", "lighthouse_flame"]:
		warm_sky = Color(0.22, 0.16, 0.09)
	elif motif in ["anne_compass", "galleon_storm", "ship_broadside", "speakeasy_alley", "prison_bars"]:
		warm_sky = Color(0.10, 0.13, 0.18)
	cv.draw_rect(Rect2(Vector2.ZERO, s), warm_sky)

	var c := Vector2(s.x * 0.5, s.y * 0.44)
	var pulse := 0.88 + 0.12 * sin(_fx_time * 3.4)

	# Radial woodcut spotlight & engraved horizontal sky lines
	cv.draw_circle(c, minf(s.x, s.y) * 0.54 * pulse, Color(accent.r, accent.g, accent.b, 0.16))
	cv.draw_circle(c, minf(s.x, s.y) * 0.34 * pulse, Color(accent.r, accent.g, accent.b, 0.24))
	for hy in range(6, int(s.y), 9):
		cv.draw_line(Vector2(0, float(hy)), Vector2(s.x, float(hy)), Color(0.03, 0.02, 0.015, 0.24), 1.0)
	# Engraved horizon ground band for grounded scenes
	cv.draw_rect(Rect2(0.0, s.y * 0.76, s.x, s.y * 0.24), Color(0.06, 0.045, 0.035, 0.65))
	cv.draw_line(Vector2(0.0, s.y * 0.76), Vector2(s.x, s.y * 0.76), ink, 2.5)

	match motif:
		"rain_tavern", "sunrise_tavern":
			var glow_col := Color(1.0, 0.86, 0.42, 0.72) if motif == "sunrise_tavern" else Color(0.45, 0.74, 0.96, 0.36)
			cv.draw_circle(c + Vector2(0, -10), 78.0 * pulse, Color(accent.r, accent.g, accent.b, 0.24))
			cv.draw_rect(Rect2(c.x - 66, c.y - 80, 132, 150), Color(0.14, 0.10, 0.07, 0.85))
			cv.draw_rect(Rect2(c.x - 56, c.y - 72, 112, 134), glow_col)
			cv.draw_rect(Rect2(c.x - 56, c.y - 72, 112, 134), ink, false, 4.5)
			cv.draw_line(Vector2(c.x, c.y - 72), Vector2(c.x, c.y + 62), ink, 3.0)
			cv.draw_line(Vector2(c.x - 56, c.y - 4), Vector2(c.x + 56, c.y - 4), ink, 3.0)
			# Hanging tavern mug sign
			cv.draw_line(Vector2(c.x + 58, c.y - 68), Vector2(c.x + 86, c.y - 68), ink, 3.0)
			cv.draw_rect(Rect2(c.x + 68, c.y - 64, 24, 26), Color(0.86, 0.68, 0.26))
			cv.draw_rect(Rect2(c.x + 68, c.y - 64, 24, 26), ink, false, 2.2)
			for gx in range(-54, 56, 14):
				cv.draw_line(Vector2(c.x + float(gx), c.y - 72), Vector2(c.x + float(gx) - 20.0, c.y + 62), Color(paper.r, paper.g, paper.b, 0.22), 1.4)
		"spirko_lantern", "theodoric_lantern", "sepia_flashback":
			cv.draw_circle(c + Vector2(40, -12), 54.0 * pulse, Color(accent.r, accent.g, accent.b, 0.34))
			cv.draw_circle(c + Vector2(40, -12), 28.0 * pulse, Color(1.0, 0.94, 0.62, 0.38))
			# Cloak + wide hood shoulders with crosshatching
			cv.draw_colored_polygon(PackedVector2Array([
				c + Vector2(-56, 80), c + Vector2(-38, -10), c + Vector2(38, -10), c + Vector2(56, 80)
			]), Color(0.14, 0.11, 0.10))
			cv.draw_polyline(PackedVector2Array([
				c + Vector2(-56, 80), c + Vector2(-38, -10), c + Vector2(38, -10), c + Vector2(56, 80)
			]), ink, 3.5)
			cv.draw_circle(c + Vector2(0, -28), 23.0, Color(0.86, 0.76, 0.58))
			cv.draw_arc(c + Vector2(0, -28), 23.0, 0.0, TAU, 24, ink, 2.8)
			cv.draw_colored_polygon(PackedVector2Array([
				c + Vector2(-42, -34), c + Vector2(0, -86), c + Vector2(42, -34)
			]), ink)
			cv.draw_circle(c + Vector2(-7, -28), 3.2, accent)
			cv.draw_circle(c + Vector2(7, -28), 3.2, accent)
			# Brass lantern in hand
			cv.draw_line(Vector2(c.x + 38, c.y - 26), Vector2(c.x + 38, c.y - 16), ink, 2.5)
			cv.draw_rect(Rect2(c.x + 28, c.y - 16, 22, 32), Color(accent.r, accent.g, accent.b, 0.94))
			cv.draw_rect(Rect2(c.x + 28, c.y - 16, 22, 32), ink, false, 2.5)
		"five_seals", "seal_crack":
			cv.draw_arc(c, 58.0, 0.0, TAU, 40, Color(accent.r, accent.g, accent.b, 0.42), 2.0, true)
			cv.draw_arc(c, 34.0, 0.0, TAU, 32, Color(paper.r, paper.g, paper.b, 0.25), 1.4, true)
			for si in range(5):
				var ang := float(si) * (TAU / 5.0) - PI * 0.5
				var p := c + Vector2(cos(ang), sin(ang)) * 56.0
				cv.draw_circle(p, 22.0, Color(accent.r, accent.g, accent.b, 0.24))
				cv.draw_circle(p, 18.0, Color(accent.r, accent.g, accent.b, 0.85))
				cv.draw_arc(p, 18.0, 0.0, TAU, 24, ink, 2.8)
				cv.draw_line(c, p, Color(accent.r, accent.g, accent.b, 0.26), 1.6)
			if motif == "seal_crack":
				cv.draw_line(c + Vector2(-62, -66), c + Vector2(62, 66), Color(1.0, 0.95, 0.58), 5.0)
				cv.draw_line(c + Vector2(-34, -12), c + Vector2(26, -50), Color(1.0, 0.95, 0.58), 2.8)
		"deal_cards":
			for ci in range(4):
				var off := (float(ci) - 1.5) * 30.0
				cv.draw_set_transform(c + Vector2(off, absf(off) * 0.22), (float(ci) - 1.5) * 0.17, Vector2.ONE)
				cv.draw_rect(Rect2(-24, -36, 48, 72), Color(0.95, 0.89, 0.74))
				cv.draw_rect(Rect2(-24, -36, 48, 72), ink, false, 3.2)
				cv.draw_rect(Rect2(-18, -30, 36, 60), accent, false, 2.0)
				cv.draw_circle(Vector2.ZERO, 10.0, ink)
				cv.draw_circle(Vector2.ZERO, 6.0, accent)
			cv.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"desert_obelisk":
			# Egyptian pyramids + central carved obelisk + desert sun disk
			cv.draw_circle(c + Vector2(54, -44), 24.0 * pulse, Color(1.0, 0.84, 0.34, 0.86))
			cv.draw_arc(c + Vector2(54, -44), 24.0 * pulse, 0.0, TAU, 28, ink, 2.2)
			cv.draw_colored_polygon(PackedVector2Array([c + Vector2(-95, 62), c + Vector2(-42, -16), c + Vector2(14, 62)]), Color(0.68, 0.52, 0.28))
			cv.draw_polyline(PackedVector2Array([c + Vector2(-95, 62), c + Vector2(-42, -16), c + Vector2(14, 62)]), ink, 3.0)
			cv.draw_colored_polygon(PackedVector2Array([c + Vector2(-12, 66), c + Vector2(-8, -56), c + Vector2(0, -76), c + Vector2(8, -56), c + Vector2(12, 66)]), Color(0.84, 0.68, 0.38))
			cv.draw_polyline(PackedVector2Array([c + Vector2(-12, 66), c + Vector2(-8, -56), c + Vector2(0, -76), c + Vector2(8, -56), c + Vector2(12, 66)]), ink, 3.2)
			for gy in range(-42, 52, 16):
				cv.draw_line(Vector2(c.x - 5, c.y + float(gy)), Vector2(c.x + 5, c.y + float(gy)), ink, 1.8)
		"pharaoh_scarab":
			# Winged Khepri scarab crest in hammered gold
			for side in [-1.0, 1.0]:
				var wp := PackedVector2Array([
					c + Vector2(side * 18, -6),
					c + Vector2(side * 96, -34),
					c + Vector2(side * 86, 2),
					c + Vector2(side * 22, 16),
				])
				cv.draw_colored_polygon(wp, Color(0.92, 0.72, 0.26))
				wp.append(wp[0])
				cv.draw_polyline(wp, ink, 2.8)
			cv.draw_circle(c, 28.0, Color(0.98, 0.80, 0.28))
			cv.draw_arc(c, 28.0, 0.0, TAU, 28, ink, 3.5)
			cv.draw_line(c + Vector2(0, -28), c + Vector2(0, 28), ink, 2.5)
			cv.draw_circle(c + Vector2(0, -40), 14.0 * pulse, Color(1.0, 0.45, 0.18, 0.90))
			cv.draw_arc(c + Vector2(0, -40), 14.0 * pulse, 0.0, TAU, 20, ink, 2.4)
		"colosseum_fire":
			# Flavian amphitheatre tiers + arena fire glow
			cv.draw_circle(c + Vector2(0, 10), 56.0 * pulse, Color(1.0, 0.44, 0.16, 0.35))
			cv.draw_rect(Rect2(c.x - 86, c.y - 34, 172, 86), Color(0.76, 0.66, 0.50))
			cv.draw_rect(Rect2(c.x - 86, c.y - 34, 172, 86), ink, false, 3.5)
			for row in range(2):
				for col_i in range(5):
					var ax := c.x - 74.0 + float(col_i) * 32.0
					var ay := c.y - 24.0 + float(row) * 38.0
					cv.draw_rect(Rect2(ax, ay, 20, 28), Color(0.12, 0.07, 0.05))
					cv.draw_rect(Rect2(ax, ay, 20, 28), ink, false, 2.2)
		"caesar_eagle":
			# Roman Legion Aquila standard + laurel wreath
			cv.draw_arc(c, 52.0, 0.25, PI - 0.25, 24, Color(0.38, 0.72, 0.36), 6.0)
			cv.draw_line(c + Vector2(0, -56), c + Vector2(0, 74), ink, 5.0)
			cv.draw_rect(Rect2(c.x - 24, c.y + 8, 48, 22), Color(0.72, 0.14, 0.14))
			cv.draw_rect(Rect2(c.x - 24, c.y + 8, 48, 22), ink, false, 2.4)
			for side in [-1.0, 1.0]:
				var ep := PackedVector2Array([c + Vector2(0, -26), c + Vector2(side * 66, -48), c + Vector2(side * 50, -14), c + Vector2(0, -8)])
				cv.draw_colored_polygon(ep, Color(0.96, 0.78, 0.28))
				ep.append(ep[0])
				cv.draw_polyline(ep, ink, 2.6)
			cv.draw_circle(c + Vector2(0, -24), 14.0, Color(0.98, 0.82, 0.30))
			cv.draw_arc(c + Vector2(0, -24), 14.0, 0.0, TAU, 20, ink, 2.8)
		"prague_spires":
			# Gothic cathedral spires + arched bridge silhouette
			for sx_off in [[-54.0, -48.0], [0.0, -76.0], [54.0, -52.0]]:
				var bx := c.x + float(sx_off[0])
				var top_y := c.y + float(sx_off[1])
				cv.draw_colored_polygon(PackedVector2Array([Vector2(bx - 16, c.y + 42), Vector2(bx, top_y), Vector2(bx + 16, c.y + 42)]), Color(0.16, 0.14, 0.18))
				cv.draw_polyline(PackedVector2Array([Vector2(bx - 16, c.y + 42), Vector2(bx, top_y), Vector2(bx + 16, c.y + 42)]), ink, 3.0)
			cv.draw_rect(Rect2(c.x - 94, c.y + 38, 188, 32), Color(0.46, 0.38, 0.30))
			cv.draw_rect(Rect2(c.x - 94, c.y + 38, 188, 32), ink, false, 3.0)
			for ai in range(3):
				cv.draw_circle(c + Vector2((float(ai) - 1.0) * 56.0, 62.0), 16.0, Color(0.08, 0.12, 0.18))
		"charles_crown":
			# Bohemian St. Wenceslas Royal Crown + ruby cross
			var crown_pts := PackedVector2Array([
				c + Vector2(-58, 30), c + Vector2(-66, -24), c + Vector2(-34, 4),
				c + Vector2(0, -34), c + Vector2(34, 4), c + Vector2(66, -24),
				c + Vector2(58, 30)
			])
			cv.draw_colored_polygon(crown_pts, Color(0.96, 0.78, 0.24))
			crown_pts.append(crown_pts[0])
			cv.draw_polyline(crown_pts, ink, 3.5)
			cv.draw_line(c + Vector2(0, -60), c + Vector2(0, -28), Color(0.98, 0.84, 0.30), 5.0)
			cv.draw_line(c + Vector2(-14, -46), c + Vector2(14, -46), Color(0.98, 0.84, 0.30), 5.0)
			for gi in range(-2, 3):
				cv.draw_circle(c + Vector2(float(gi) * 24.0, 14.0), 6.0, Color(0.84, 0.16, 0.18) if (gi % 2 == 0) else Color(0.20, 0.56, 0.88))
				cv.draw_arc(c + Vector2(float(gi) * 24.0, 14.0), 6.0, 0.0, TAU, 14, ink, 1.8)
		"anne_compass":
			# Maritime brass compass rose
			cv.draw_circle(c, 54.0, Color(0.18, 0.15, 0.11))
			cv.draw_arc(c, 54.0, 0.0, TAU, 36, Color(0.92, 0.76, 0.32), 4.0)
			cv.draw_arc(c, 58.0, 0.0, TAU, 36, ink, 3.0)
			for ci in range(4):
				var ca := float(ci) * (PI * 0.5)
				var dir := Vector2(cos(ca), sin(ca))
				var perp := Vector2(-dir.y, dir.x)
				cv.draw_colored_polygon(PackedVector2Array([c + dir * 48.0, c + perp * 11.0, c - perp * 11.0]), Color(0.96, 0.82, 0.34) if (ci % 2 == 0) else paper)
			cv.draw_circle(c, 8.0, Color(0.82, 0.22, 0.18))
			cv.draw_arc(c, 8.0, 0.0, TAU, 16, ink, 2.0)
		"galleon_storm":
			# Storm waves + listing galleon sails + lightning bolt
			cv.draw_polyline(PackedVector2Array([c + Vector2(56, -86), c + Vector2(36, -34), c + Vector2(52, -32), c + Vector2(22, 18)]), Color(0.68, 0.94, 1.0), 4.0)
			cv.draw_colored_polygon(PackedVector2Array([c + Vector2(-78, 16), c + Vector2(78, 8), c + Vector2(56, 54), c + Vector2(-62, 56)]), Color(0.32, 0.22, 0.14))
			cv.draw_rect(Rect2(c.x - 4, c.y - 70, 8, 84), ink)
			cv.draw_colored_polygon(PackedVector2Array([c + Vector2(-42, -62), c + Vector2(44, -68), c + Vector2(36, -6), c + Vector2(-36, 0)]), paper)
			cv.draw_polyline(PackedVector2Array([c + Vector2(-42, -62), c + Vector2(44, -68), c + Vector2(36, -6), c + Vector2(-36, 0), c + Vector2(-42, -62)]), ink, 2.8)
		"speakeasy_alley":
			# 1920s brick alley + vintage headlamp cones + neon door sign
			cv.draw_rect(Rect2(c.x - 92, c.y - 72, 48, 144), Color(0.18, 0.12, 0.12))
			cv.draw_rect(Rect2(c.x + 44, c.y - 72, 48, 144), Color(0.18, 0.12, 0.12))
			cv.draw_rect(Rect2(c.x - 92, c.y - 72, 48, 144), ink, false, 3.0)
			cv.draw_rect(Rect2(c.x + 44, c.y - 72, 48, 144), ink, false, 3.0)
			cv.draw_rect(Rect2(c.x - 22, c.y - 18, 44, 82), Color(0.32, 0.22, 0.14))
			cv.draw_rect(Rect2(c.x - 22, c.y - 18, 44, 82), ink, false, 3.0)
			cv.draw_circle(c + Vector2(0, -42), 26.0 * pulse, Color(1.0, 0.82, 0.34, 0.45))
			cv.draw_rect(Rect2(c.x - 32, c.y - 54, 64, 22), Color(0.76, 0.16, 0.14))
			cv.draw_rect(Rect2(c.x - 32, c.y - 54, 64, 22), ink, false, 2.4)
		"capone_ledger":
			# Open crime syndicate ledger + gold coins + Tommy drum silhouette
			cv.draw_rect(Rect2(c.x - 74, c.y - 44, 148, 96), paper)
			cv.draw_rect(Rect2(c.x - 74, c.y - 44, 148, 96), ink, false, 3.5)
			cv.draw_line(Vector2(c.x, c.y - 44), Vector2(c.x, c.y + 52), ink, 3.0)
			for ly in range(-32, 44, 14):
				cv.draw_line(Vector2(c.x - 62, c.y + float(ly)), Vector2(c.x - 10, c.y + float(ly)), Color(0.25, 0.18, 0.12), 2.0)
				cv.draw_line(Vector2(c.x + 10, c.y + float(ly)), Vector2(c.x + 62, c.y + float(ly)), Color(0.25, 0.18, 0.12), 2.0)
			cv.draw_circle(c + Vector2(36, 18), 16.0, Color(0.96, 0.78, 0.22))
			cv.draw_arc(c + Vector2(36, 18), 16.0, 0.0, TAU, 20, ink, 2.5)
		"lighthouse_flame":
			for wy in range(4):
				var yw := s.y * (0.78 + float(wy) * 0.05)
				for wx in range(0, int(s.x), 28):
					cv.draw_arc(Vector2(float(wx), yw), 12.0, 0.15, PI - 0.15, 8, Color(0.28, 0.56, 0.72, 0.45), 1.6)
			cv.draw_rect(Rect2(c.x - 108, c.y + 44, 216, 36), Color(0.56, 0.46, 0.34))
			cv.draw_rect(Rect2(c.x - 108, c.y + 44, 216, 36), ink, false, 2.8)
			for arch_i in range(-3, 4):
				cv.draw_circle(c + Vector2(float(arch_i) * 28.0, 68.0), 8.0, ink)
			cv.draw_colored_polygon(PackedVector2Array([c + Vector2(-42, 46), c + Vector2(-30, -14), c + Vector2(30, -14), c + Vector2(42, 46)]), Color(0.84, 0.74, 0.54))
			cv.draw_polyline(PackedVector2Array([c + Vector2(-42, 46), c + Vector2(-30, -14), c + Vector2(30, -14), c + Vector2(42, 46)]), ink, 3.0)
			cv.draw_colored_polygon(PackedVector2Array([c + Vector2(-24, -14), c + Vector2(-17, -56), c + Vector2(17, -56), c + Vector2(24, -14)]), Color(0.88, 0.78, 0.58))
			cv.draw_polyline(PackedVector2Array([c + Vector2(-24, -14), c + Vector2(-17, -56), c + Vector2(17, -56), c + Vector2(24, -14)]), ink, 2.8)
			for sy in [-38, -22, 2, 20, 36]:
				cv.draw_line(Vector2(c.x - 22.0, c.y + float(sy)), Vector2(c.x + 22.0, c.y + float(sy)), Color(0.24, 0.16, 0.10, 0.45), 1.3)
			cv.draw_rect(Rect2(c.x - 14, c.y - 76, 28, 20), Color(0.18, 0.14, 0.10, 0.72), false, 2.5)
			cv.draw_line(c + Vector2(-10, -76), c + Vector2(0, -90), ink, 2.5)
			cv.draw_line(c + Vector2(10, -76), c + Vector2(0, -90), ink, 2.5)
			cv.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -68), c + Vector2(-s.x * 0.46, -110), c + Vector2(-s.x * 0.46, -54)]), Color(accent.r, accent.g, accent.b, 0.18))
			cv.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -68), c + Vector2(s.x * 0.46, -110), c + Vector2(s.x * 0.46, -54)]), Color(accent.r, accent.g, accent.b, 0.18))
			cv.draw_circle(c + Vector2(0, -68), 18.0 * pulse, Color(1.0, 0.90, 0.46, 0.88))
			cv.draw_arc(c + Vector2(0, -68), 22.0 * pulse, 0.0, TAU, 24, Color(accent.r, accent.g, accent.b, 0.62), 2.0)
			if _idx >= 1:
				cv.draw_arc(c + Vector2(0, -24), 74.0, 0.0, TAU, 40, Color(0.96, 0.80, 0.36, 0.34), 2.0)
				cv.draw_arc(c + Vector2(0, -24), 56.0, 0.4, PI * 1.65, 28, Color(0.45, 0.88, 1.0, 0.42), 1.8)
				cv.draw_circle(c + Vector2(54, -44), 5.5, Color(1.0, 0.92, 0.56))
				cv.draw_circle(c + Vector2(-50, -4), 4.5, Color(0.45, 0.90, 1.0))
		"roman_wall":
			# Londinium Roman fort battlements + river Thames fog + crossed gladius & wax seal
			cv.draw_rect(Rect2(c.x - 102, c.y + 4, 204, 70), Color(0.60, 0.49, 0.39))
			cv.draw_rect(Rect2(c.x - 102, c.y + 4, 204, 70), ink, false, 3.5)
			for row in range(3):
				var y_b := c.y + 18.0 + float(row) * 18.0
				cv.draw_line(Vector2(c.x - 100, y_b), Vector2(c.x + 100, y_b), Color(0.18, 0.12, 0.08, 0.45), 1.5)
			for bi in range(6):
				var bx := c.x - 94.0 + float(bi) * 34.0
				cv.draw_rect(Rect2(bx, c.y - 18, 22, 22), Color(0.64, 0.52, 0.41))
				cv.draw_rect(Rect2(bx, c.y - 18, 22, 22), ink, false, 2.8)
			cv.draw_line(c + Vector2(-42, -74), c + Vector2(42, 0), Color(0.84, 0.86, 0.90), 5.0)
			cv.draw_line(c + Vector2(42, -74), c + Vector2(-42, 0), Color(0.84, 0.86, 0.90), 5.0)
			cv.draw_circle(c + Vector2(0, -37), 16.0, Color(0.76, 0.16, 0.14))
			cv.draw_arc(c + Vector2(0, -37), 16.0, 0.0, TAU, 24, ink, 2.5)
		"venetian_mask":
			# St. Mark's lagoon reflection + carnival masque with feathers & filigree
			cv.draw_arc(c + Vector2(-46, -24), 48.0, 3.6, 5.2, 16, Color(0.82, 0.24, 0.28), 7.0)
			cv.draw_arc(c + Vector2(46, -24), 48.0, 4.2, 5.8, 16, Color(0.82, 0.24, 0.28), 7.0)
			var mpts := PackedVector2Array([
				c + Vector2(-72, -16), c + Vector2(-28, -38), c + Vector2(0, -18), c + Vector2(28, -38), c + Vector2(72, -16),
				c + Vector2(54, 28), c + Vector2(0, 14), c + Vector2(-54, 28)
			])
			cv.draw_colored_polygon(mpts, Color(0.96, 0.82, 0.34))
			mpts.append(mpts[0])
			cv.draw_polyline(mpts, ink, 3.2)
			cv.draw_circle(c + Vector2(-26, -6), 12.0, ink)
			cv.draw_circle(c + Vector2(26, -6), 12.0, ink)
			cv.draw_circle(c + Vector2(-26, -6), 4.8, accent)
			cv.draw_circle(c + Vector2(26, -6), 4.8, accent)
		"ship_broadside":
			# HMS Pearl three-masted frigate silhouette + brass gunports + rigging lines
			cv.draw_line(c + Vector2(-90, 8), c + Vector2(0, -82), Color(0.88, 0.82, 0.68, 0.32), 1.4)
			cv.draw_line(c + Vector2(90, 8), c + Vector2(0, -82), Color(0.88, 0.82, 0.68, 0.32), 1.4)
			cv.draw_colored_polygon(PackedVector2Array([c + Vector2(-92, 12), c + Vector2(92, 12), c + Vector2(68, 60), c + Vector2(-68, 60)]), Color(0.32, 0.22, 0.14))
			cv.draw_polyline(PackedVector2Array([c + Vector2(-92, 12), c + Vector2(92, 12), c + Vector2(68, 60), c + Vector2(-68, 60), c + Vector2(-92, 12)]), ink, 3.2)
			cv.draw_rect(Rect2(c.x - 4, c.y - 82, 8, 94), ink)
			cv.draw_colored_polygon(PackedVector2Array([c + Vector2(-46, -72), c + Vector2(52, -72), c + Vector2(40, -6), c + Vector2(-38, -6)]), paper)
			cv.draw_polyline(PackedVector2Array([c + Vector2(-46, -72), c + Vector2(52, -72), c + Vector2(40, -6), c + Vector2(-38, -6), c + Vector2(-46, -72)]), ink, 2.8)
			for ci in range(4):
				cv.draw_circle(c + Vector2(-44.0 + float(ci) * 29.0, 34.0), 7.0, accent)
				cv.draw_arc(c + Vector2(-44.0 + float(ci) * 29.0, 34.0), 7.0, 0.0, TAU, 16, ink, 2.0)
		"prison_bars":
			# Alcatraz cellblock iron bars + hanging naked bulb + ledger cards behind cage
			cv.draw_rect(Rect2(c.x - 86, c.y - 72, 172, 144), Color(0.14, 0.17, 0.22))
			cv.draw_circle(c + Vector2(0, -48), 32.0 * pulse, Color(1.0, 0.86, 0.38, 0.32))
			cv.draw_circle(c + Vector2(0, -48), 9.0, Color(1.0, 0.92, 0.56))
			for pi in range(6):
				var px := c.x - 66.0 + float(pi) * 26.0
				cv.draw_line(Vector2(px, c.y - 72), Vector2(px, c.y + 72), Color(0.76, 0.82, 0.88), 5.5)
				cv.draw_line(Vector2(px - 2.0, c.y - 72), Vector2(px - 2.0, c.y + 72), ink, 1.5)
			cv.draw_line(Vector2(c.x - 86, c.y), Vector2(c.x + 86, c.y), ink, 6.0)
			cv.draw_rect(Rect2(c.x - 86, c.y - 72, 172, 144), ink, false, 4.5)
		_:
			for ri in range(14):
				var ra := float(ri) * (TAU / 14.0) + _fx_time * 0.12
				cv.draw_line(c, c + Vector2(cos(ra), sin(ra)) * 130.0, Color(accent.r, accent.g, accent.b, 0.22), 2.0)
			cv.draw_circle(c, 50.0, Color(accent.r, accent.g, accent.b, 0.84))
			cv.draw_arc(c, 50.0, 0.0, TAU, 36, ink, 4.0)
			cv.draw_arc(c, 36.0, 0.0, TAU, 28, Color(0.98, 0.92, 0.72), 2.5)
