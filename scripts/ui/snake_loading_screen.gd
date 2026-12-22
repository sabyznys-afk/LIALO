class_name SnakeLoadingScreen
extends CanvasLayer

## LIALO Unified Non-Blocking Loading Screen
## Supports two visual modes:
##   1. LIVE_OUROBOROS — single-pass woodcut Eye shader + zero-allocation Ouroboros serpent
##   2. STATIC_FALLBACK — preloaded Woodcut Renaissance illustration (loading_fallback_woodcut.png)
## Displays honest progress (never fabricated percentages), current loading phase,
## smooth indeterminate sweeps when exact progress cannot be measured, and error recovery actions.

signal finished()
signal retry_requested()
signal rollback_requested()

enum VisualMode {
	LIVE_OUROBOROS,
	STATIC_FALLBACK,
	SUIT_HERALDRY,
}

const EYE_SHADER_PATH := "res://shaders/ouroboros_eye_loading.gdshader"
const FALLBACK_ART_PATH := "res://assets/ui/loading_fallback_woodcut.png"
const ICON_TEX_PATH := "res://assets/lobby/title_lialo.png"
const ICON_FALLBACK_PATH := "res://assets/ui/lialo_logo_miniature.png"
const FONT_DISP_PATH := "res://assets/fonts/LialoDisplay.ttf"
const FONT_BODY_PATH := "res://assets/fonts/LialoBody.ttf"
const LialoTheme := preload("res://scripts/ui/lialo_theme.gd")
const LialoI18n := preload("res://scripts/core/lialo_i18n.gd")
const UiMotion := preload("res://scripts/ui/ui_motion.gd")
const SuitIdentityRegistry := preload("res://scripts/core/suit_identity_registry.gd")

const SEGMENTS: int = 58

var _visual_mode: int = VisualMode.SUIT_HERALDRY
var _coordinator_driven: bool = false
var _title_text: String = "LIALO"
var _phase_text: String = ""
var _detail_text: String = ""
var _indeterminate: bool = false
var _progress_value: float = 0.0
var _display_progress: float = 0.0

# Legacy timer-driven compatibility fields
var _mid_cb: Callable = Callable()
var _mid_fired: bool = false
var _staged_cbs: Array[Callable] = []
var _staged_idx: int = 0
var _duration: float = 2.6
var _elapsed: float = 0.0
var _active: bool = false
var _error_visible: bool = false
var _finishing: bool = false
var _finish_elapsed: float = 0.0
var _finish_duration: float = 0.22
var _finish_cb: Callable = Callable()
var _alpha: float = 0.0
var _vol_db: float = -5.0
var _is_headless: bool = false
var _render_frames_ticked: int = 0

var _root_ctrl: Control = null
var _bg_rect: ColorRect = null
var _fallback_tex_rect: TextureRect = null
var _fallback_tex: Texture2D = null
var _icon_rect: TextureRect = null
var _icon_tex: Texture2D = null
var _eye_mat: ShaderMaterial = null
var _serpent_canvas: Control = null
var _heraldry_canvas: Control = null
var _heraldry_suit_texs: Array[Texture2D] = []
var _heraldry_suit_colors: Array[Color] = []
var _vignette_rect: TextureRect = null
var _title_lbl: Label = null
var _phase_lbl: Label = null
var _sub_lbl: Label = null
var _progress_bar: ProgressBar = null
var _indet_track: ColorRect = null
var _indet_sweep: ColorRect = null
var _error_panel: PanelContainer = null
var _error_msg_lbl: Label = null
var _retry_btn: Button = null
var _rollback_btn: Button = null
var _font_disp: Font = null
var _font_body: Font = null

# Pre-allocated fixed point buffer to prevent per-frame heap allocation / GC stalls
var _seg_pos: PackedVector2Array = PackedVector2Array()
var _seg_dir: PackedVector2Array = PackedVector2Array()
var _seg_rad: PackedFloat32Array = PackedFloat32Array()
var _tongue_pts: PackedVector2Array = PackedVector2Array()
var _head_poly: PackedVector2Array = PackedVector2Array()


func _ready() -> void:
	layer = 95
	process_mode = Node.PROCESS_MODE_ALWAYS
	_is_headless = DisplayServer.get_name() == "headless"
	_font_disp = load(FONT_DISP_PATH) as Font if ResourceLoader.exists(FONT_DISP_PATH) else ThemeDB.fallback_font
	_font_body = load(FONT_BODY_PATH) as Font if ResourceLoader.exists(FONT_BODY_PATH) else ThemeDB.fallback_font
	if ResourceLoader.exists(FALLBACK_ART_PATH):
		_fallback_tex = load(FALLBACK_ART_PATH) as Texture2D
	if ResourceLoader.exists(ICON_TEX_PATH):
		_icon_tex = load(ICON_TEX_PATH) as Texture2D
	elif ResourceLoader.exists(ICON_FALLBACK_PATH):
		_icon_tex = load(ICON_FALLBACK_PATH) as Texture2D

	_seg_pos.resize(SEGMENTS)
	_seg_dir.resize(SEGMENTS)
	_seg_rad.resize(SEGMENTS)
	_tongue_pts.resize(4)
	_head_poly.resize(5)

	_build_ui()
	if not _active:
		_root_ctrl.visible = false
	_apply_visual_mode()


func set_visual_mode(mode: int) -> void:
	_visual_mode = mode
	_apply_visual_mode()


func get_visual_mode() -> int:
	return _visual_mode


func is_active() -> bool:
	return _active


func get_render_frame_count() -> int:
	return _render_frames_ticked


## Prewarms static illustration & shader references before heavy scene loading begins.
func prewarm() -> void:
	if _fallback_tex == null and ResourceLoader.exists(FALLBACK_ART_PATH):
		_fallback_tex = load(FALLBACK_ART_PATH) as Texture2D
		if is_instance_valid(_fallback_tex_rect):
			_fallback_tex_rect.texture = _fallback_tex
	if _eye_mat == null and not _is_headless and ResourceLoader.exists(EYE_SHADER_PATH):
		var sh := load(EYE_SHADER_PATH) as Shader
		if sh != null:
			_eye_mat = ShaderMaterial.new()
			_eye_mat.shader = sh
			if is_instance_valid(_bg_rect):
				_bg_rect.material = _eye_mat


## Coordinator-driven non-blocking API: opens the persistent loading screen immediately.
func begin_loading(title: String, phase_text: String = "", indeterminate: bool = false, detail_text: String = "") -> void:
	_coordinator_driven = true
	_mid_cb = Callable()
	_mid_fired = true
	_staged_cbs.clear()
	_staged_idx = 0
	_title_text = title if title != "" else "LIALO"
	_phase_text = phase_text
	_detail_text = detail_text
	_indeterminate = indeterminate
	_progress_value = 0.0
	_display_progress = 0.0
	_elapsed = 0.0
	_active = true
	_finishing = false
	_finish_elapsed = 0.0
	_finish_cb = Callable()
	_render_frames_ticked = 0
	_alpha = 1.0 if UiMotion.is_reduced_motion() else 0.30

	if _eye_mat == null and _visual_mode == VisualMode.LIVE_OUROBOROS and not _is_headless:
		# Fallback cleanly if live shader could not initialize
		if not ResourceLoader.exists(EYE_SHADER_PATH):
			_visual_mode = VisualMode.STATIC_FALLBACK
	_apply_visual_mode()
	_hide_error_state()
	_sync_labels_and_bars()
	_sync_layout_pivots()
	if is_instance_valid(_icon_rect):
		_icon_rect.scale = Vector2.ONE
	if is_instance_valid(_indet_sweep):
		_indet_sweep.position.x = -_indet_sweep.size.x
	if is_instance_valid(_root_ctrl):
		_root_ctrl.visible = true
		_root_ctrl.modulate.a = _alpha


func update_progress(progress: float, phase_text: String = "", detail_text: String = "", indeterminate: bool = false) -> void:
	_indeterminate = indeterminate
	if not indeterminate:
		_progress_value = clampf(maxf(_progress_value, progress), 0.0, 1.0)
	if phase_text != "":
		_phase_text = phase_text
	if detail_text != "":
		_detail_text = detail_text
	_sync_labels_and_bars()


func show_error_state(message: String, can_retry: bool = true, retry_cb: Callable = Callable(), rollback_cb: Callable = Callable()) -> void:
	_finishing = false
	_active = true
	_error_visible = true
	_alpha = 1.0
	if is_instance_valid(_eye_mat):
		var vp := get_viewport()
		var vp_sz := vp.get_visible_rect().size if vp != null else Vector2(1366.0, 768.0)
		var res := _bg_rect.size if (is_instance_valid(_bg_rect) and _bg_rect.size.x > 10.0 and _bg_rect.size.y > 10.0) else vp_sz
		_eye_mat.set_shader_parameter("u_resolution", res)
	if is_instance_valid(_root_ctrl):
		_root_ctrl.visible = true
		_root_ctrl.modulate.a = 1.0
	if is_instance_valid(_error_msg_lbl):
		_error_msg_lbl.text = message
	if is_instance_valid(_retry_btn):
		_retry_btn.text = LialoI18n.tr_text("RETRY", "ZKUSIT ZNOVU", LialoI18n.get_language())
		_retry_btn.visible = can_retry
		for c in _retry_btn.pressed.get_connections():
			_retry_btn.pressed.disconnect(c["callable"])
		_retry_btn.pressed.connect(func() -> void:
			_hide_error_state()
			retry_requested.emit()
			if retry_cb.is_valid():
				retry_cb.call()
		)
	if is_instance_valid(_rollback_btn):
		_rollback_btn.text = LialoI18n.tr_text("RETURN TO SAFETY", "NÁVRAT ZPĚT", LialoI18n.get_language())
		for c in _rollback_btn.pressed.get_connections():
			_rollback_btn.pressed.disconnect(c["callable"])
		_rollback_btn.pressed.connect(func() -> void:
			_hide_error_state()
			rollback_requested.emit()
			if rollback_cb.is_valid():
				rollback_cb.call()
		)
	if is_instance_valid(_error_panel):
		_error_panel.visible = true


func finish_loading(on_hidden_cb: Callable = Callable()) -> void:
	if not _active:
		if on_hidden_cb.is_valid():
			on_hidden_cb.call()
		return
	_progress_value = 1.0
	_display_progress = 1.0
	_indeterminate = false
	_sync_labels_and_bars()
	_finish_cb = on_hidden_cb
	if _is_headless or UiMotion.is_reduced_motion():
		_complete_hide()
		return
	_finishing = true
	_finish_elapsed = 0.0
	_finish_duration = 0.18


func cancel_loading() -> void:
	_active = false
	_finishing = false
	_coordinator_driven = false
	_mid_cb = Callable()
	_staged_cbs.clear()
	_finish_cb = Callable()
	_hide_error_state()
	_sync_layout_pivots()
	if is_instance_valid(_icon_rect):
		_icon_rect.scale = Vector2.ONE
	if is_instance_valid(_indet_sweep):
		_indet_sweep.position.x = -_indet_sweep.size.x
	if is_instance_valid(_root_ctrl):
		_root_ctrl.visible = false


## Backward-compatible transition API (non-blocking wrapper).
func configure_transition(title: String, mid_cb: Callable = Callable(), duration_sec: float = 1.6, vol_db: float = -5.0) -> void:
	_coordinator_driven = false
	_title_text = title if title != "" else "LIALO"
	_phase_text = ""
	_detail_text = ""
	_indeterminate = true
	_progress_value = 0.0
	_display_progress = 0.0
	_mid_cb = mid_cb
	_mid_fired = false
	_staged_cbs.clear()
	_staged_idx = 0
	_duration = maxf(0.45, duration_sec)
	_vol_db = vol_db
	_elapsed = 0.0
	_active = true
	_finishing = false
	_render_frames_ticked = 0
	_alpha = 0.05
	_apply_visual_mode()
	_hide_error_state()
	_sync_labels_and_bars()
	_sync_layout_pivots()
	if is_instance_valid(_icon_rect):
		_icon_rect.scale = Vector2.ONE
	if is_instance_valid(_indet_sweep):
		_indet_sweep.position.x = -_indet_sweep.size.x
	if is_instance_valid(_eye_mat):
		var vp := get_viewport()
		var vp_sz := vp.get_visible_rect().size if vp != null else Vector2(1366.0, 768.0)
		var res := _bg_rect.size if (is_instance_valid(_bg_rect) and _bg_rect.size.x > 10.0 and _bg_rect.size.y > 10.0) else vp_sz
		_eye_mat.set_shader_parameter("u_resolution", res)
	if is_instance_valid(_root_ctrl):
		_root_ctrl.visible = true
		_root_ctrl.modulate.a = 0.0


## Stages setup work across separate frames behind the loading curtain.
func configure_staged_transition(title: String, stages: Array[Callable], duration_sec: float = 1.4, vol_db: float = -5.0) -> void:
	configure_transition(title, Callable(), duration_sec, vol_db)
	_indeterminate = false
	for st in stages:
		if st.is_valid():
			_staged_cbs.append(st)
	_staged_idx = 0


func _build_ui() -> void:
	_root_ctrl = Control.new()
	_root_ctrl.name = "LoadingRoot"
	_root_ctrl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root_ctrl.mouse_filter = Control.MOUSE_FILTER_STOP
	_root_ctrl.resized.connect(_sync_layout_pivots)
	add_child(_root_ctrl)

	_bg_rect = ColorRect.new()
	_bg_rect.name = "OuroborosEyeBackdrop"
	_bg_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg_rect.color = Color(0.039, 0.047, 0.059, 1.0)
	_bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(EYE_SHADER_PATH) and not _is_headless:
		var sh := load(EYE_SHADER_PATH) as Shader
		if sh != null:
			_eye_mat = ShaderMaterial.new()
			_eye_mat.shader = sh
			_eye_mat.set_shader_parameter("u_time", 0.0)
			_eye_mat.set_shader_parameter("u_alpha", 1.0)
			_eye_mat.set_shader_parameter("u_progress", 0.0)
			var vp := get_viewport()
			var vp_sz := vp.get_visible_rect().size if vp != null else Vector2(1366.0, 768.0)
			_eye_mat.set_shader_parameter("u_resolution", vp_sz)
	_root_ctrl.add_child(_bg_rect)

	# Pure Obsidian Slate backdrop (no GradientTexture2D outer clamp artifact)
	_vignette_rect = TextureRect.new()
	_vignette_rect.name = "ObsidianSlateVignette"
	_vignette_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_vignette_rect.visible = false
	_vignette_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root_ctrl.add_child(_vignette_rect)

	_fallback_tex_rect = TextureRect.new()
	_fallback_tex_rect.name = "StaticFallbackArtwork"
	_fallback_tex_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fallback_tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_fallback_tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_fallback_tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fallback_tex_rect.texture = _fallback_tex
	_fallback_tex_rect.visible = false
	_root_ctrl.add_child(_fallback_tex_rect)

	_serpent_canvas = Control.new()
	_serpent_canvas.name = "OuroborosSerpentCanvas"
	_serpent_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_serpent_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_serpent_canvas.draw.connect(_draw_ouroboros_ring)
	_root_ctrl.add_child(_serpent_canvas)

	_heraldry_canvas = Control.new()
	_heraldry_canvas.name = "SuitHeraldryCanvas"
	_heraldry_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_heraldry_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_heraldry_canvas.draw.connect(_draw_heraldry_ring)
	_root_ctrl.add_child(_heraldry_canvas)

	_heraldry_suit_texs.clear()
	_heraldry_suit_colors = [LialoTheme.SUIT_HEART, LialoTheme.SUIT_LEAF, LialoTheme.SUIT_ACORN, LialoTheme.SUIT_BELL]
	for si in range(SuitIdentityRegistry.SUIT_ORDER.size()):
		var sid := str(SuitIdentityRegistry.SUIT_ORDER[si])
		_heraldry_suit_texs.append(SuitIdentityRegistry.get_emblem_tex(sid, true))

	_icon_rect = TextureRect.new()
	_icon_rect.name = "LialoLoadingIcon"
	_icon_rect.anchor_left = 0.5
	_icon_rect.anchor_right = 0.5
	_icon_rect.anchor_top = 0.42
	_icon_rect.anchor_bottom = 0.42
	_icon_rect.offset_left = -196.0
	_icon_rect.offset_right = 196.0
	_icon_rect.offset_top = -98.0
	_icon_rect.offset_bottom = 98.0
	_icon_rect.pivot_offset = Vector2(196.0, 98.0)
	_icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icon_rect.texture = _icon_tex
	_root_ctrl.add_child(_icon_rect)

	_title_lbl = Label.new()
	_title_lbl.name = "LoadingTitleLabel"
	_title_lbl.text = _title_text
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.anchor_left = 0.08
	_title_lbl.anchor_right = 0.92
	_title_lbl.anchor_top = 0.725
	_title_lbl.anchor_bottom = 0.785
	_title_lbl.add_theme_font_override("font", _font_disp)
	_title_lbl.add_theme_font_size_override("font_size", 28)
	_title_lbl.add_theme_color_override("font_color", LialoTheme.TEXT_IVORY)
	_title_lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.025, 0.032, 0.96))
	_title_lbl.add_theme_constant_override("outline_size", 4)
	_root_ctrl.add_child(_title_lbl)

	_phase_lbl = Label.new()
	_phase_lbl.name = "LoadingPhaseLabel"
	_phase_lbl.text = ""
	_phase_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_phase_lbl.anchor_left = 0.14
	_phase_lbl.anchor_right = 0.86
	_phase_lbl.anchor_top = 0.785
	_phase_lbl.anchor_bottom = 0.825
	_phase_lbl.add_theme_font_override("font", _font_body)
	_phase_lbl.add_theme_font_size_override("font_size", 15)
	_phase_lbl.add_theme_color_override("font_color", LialoTheme.TEXT_SLATE_MUTED)
	_phase_lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.025, 0.032, 0.90))
	_phase_lbl.add_theme_constant_override("outline_size", 2)
	_root_ctrl.add_child(_phase_lbl)

	# Determinate Progress Bar (Obsidian Slate & Suit-Heraldry)
	_progress_bar = ProgressBar.new()
	_progress_bar.name = "LoadingProgressBar"
	_progress_bar.anchor_left = 0.5
	_progress_bar.anchor_right = 0.5
	_progress_bar.anchor_top = 0.840
	_progress_bar.anchor_bottom = 0.840
	_progress_bar.offset_left = -240.0
	_progress_bar.offset_right = 240.0
	_progress_bar.offset_top = 0.0
	_progress_bar.offset_bottom = 8.0
	_progress_bar.min_value = 0.0
	_progress_bar.max_value = 100.0
	_progress_bar.value = 0.0
	_progress_bar.show_percentage = false
	_progress_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pb_bg := StyleBoxFlat.new()
	pb_bg.bg_color = LialoTheme.BG_SLATE_DEEP
	pb_bg.border_color = LialoTheme.BORDER_PEWTER
	pb_bg.set_border_width_all(1)
	pb_bg.set_corner_radius_all(4)
	var pb_fill := StyleBoxFlat.new()
	pb_fill.bg_color = LialoTheme.SUIT_BELL
	pb_fill.set_corner_radius_all(3)
	_progress_bar.add_theme_stylebox_override("background", pb_bg)
	_progress_bar.add_theme_stylebox_override("fill", pb_fill)
	_root_ctrl.add_child(_progress_bar)

	# Indeterminate Sweep Bar (used when exact percentage is unknown — never fakes a number)
	_indet_track = ColorRect.new()
	_indet_track.name = "IndeterminateTrack"
	_indet_track.color = LialoTheme.BG_SLATE_DEEP
	_indet_track.anchor_left = 0.5
	_indet_track.anchor_right = 0.5
	_indet_track.anchor_top = 0.840
	_indet_track.anchor_bottom = 0.840
	_indet_track.offset_left = -240.0
	_indet_track.offset_right = 240.0
	_indet_track.offset_top = 0.0
	_indet_track.offset_bottom = 8.0
	_indet_track.clip_contents = true
	_indet_track.visible = false
	_indet_track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root_ctrl.add_child(_indet_track)

	_indet_sweep = ColorRect.new()
	_indet_sweep.color = LialoTheme.SUIT_BELL
	_indet_sweep.size = Vector2(120.0, 8.0)
	_indet_sweep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_indet_track.add_child(_indet_sweep)

	_sub_lbl = Label.new()
	_sub_lbl.name = "LoadingDetailLabel"
	_sub_lbl.text = "LIALO"
	_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub_lbl.anchor_left = 0.18
	_sub_lbl.anchor_right = 0.82
	_sub_lbl.anchor_top = 0.870
	_sub_lbl.anchor_bottom = 0.915
	_sub_lbl.add_theme_font_override("font", _font_body)
	_sub_lbl.add_theme_font_size_override("font_size", 12)
	_sub_lbl.add_theme_color_override("font_color", LialoTheme.TEXT_SLATE_MUTED)
	_root_ctrl.add_child(_sub_lbl)

	# Error & Recovery Modal Overlay (Obsidian Slate)
	_error_panel = PanelContainer.new()
	_error_panel.name = "LoadingErrorPanel"
	_error_panel.visible = false
	_error_panel.anchor_left = 0.5
	_error_panel.anchor_right = 0.5
	_error_panel.anchor_top = 0.5
	_error_panel.anchor_bottom = 0.5
	_error_panel.offset_left = -260.0
	_error_panel.offset_right = 260.0
	_error_panel.offset_top = -95.0
	_error_panel.offset_bottom = 95.0
	LialoTheme.apply_panel(_error_panel, LialoTheme.BG_SLATE, LialoTheme.BORDER_SILVER, 2, LialoTheme.RADIUS_PANEL, 20, 16)
	_root_ctrl.add_child(_error_panel)

	var err_vb := VBoxContainer.new()
	err_vb.add_theme_constant_override("separation", 12)
	err_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	_error_panel.add_child(err_vb)

	_error_msg_lbl = Label.new()
	_error_msg_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_error_msg_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	LialoTheme.apply_label(_error_msg_lbl, 15, LialoTheme.TEXT_IVORY, true, 2)
	err_vb.add_child(_error_msg_lbl)

	var btn_hb := HBoxContainer.new()
	btn_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_hb.add_theme_constant_override("separation", 14)
	err_vb.add_child(btn_hb)

	_retry_btn = Button.new()
	_retry_btn.custom_minimum_size = Vector2(140, 38)
	_retry_btn.text = LialoI18n.tr_text("RETRY", "ZKUSIT ZNOVU", LialoI18n.get_language())
	LialoTheme.apply_button(_retry_btn, LialoTheme.SUIT_HEART, true, 14, 6)
	btn_hb.add_child(_retry_btn)

	_rollback_btn = Button.new()
	_rollback_btn.custom_minimum_size = Vector2(180, 38)
	_rollback_btn.text = LialoI18n.tr_text("RETURN TO SAFETY", "NÁVRAT ZPĚT", LialoI18n.get_language())
	LialoTheme.apply_button(_rollback_btn, LialoTheme.BORDER_PEWTER, true, 14, 6)
	btn_hb.add_child(_rollback_btn)
	_sync_layout_pivots()


func _sync_layout_pivots() -> void:
	if is_instance_valid(_root_ctrl):
		_root_ctrl.position = Vector2.ZERO
		_root_ctrl.scale = Vector2.ONE
		_root_ctrl.rotation = 0.0
	if is_instance_valid(_icon_rect):
		_icon_rect.rotation = 0.0
		var icon_sz := _icon_rect.size
		if icon_sz.x > 4.0 and icon_sz.y > 4.0:
			_icon_rect.pivot_offset = icon_sz * 0.5
		else:
			_icon_rect.pivot_offset = Vector2(196.0, 98.0)
	if is_instance_valid(_eye_mat) and is_instance_valid(_bg_rect):
		var vp := get_viewport()
		var vp_sz := vp.get_visible_rect().size if vp != null else Vector2(1366.0, 768.0)
		var res := _bg_rect.size if (_bg_rect.size.x > 10.0 and _bg_rect.size.y > 10.0) else vp_sz
		_eye_mat.set_shader_parameter("u_resolution", res)
	if is_instance_valid(_heraldry_canvas) and _heraldry_canvas.visible:
		_heraldry_canvas.queue_redraw()
	if is_instance_valid(_serpent_canvas) and _serpent_canvas.visible:
		_serpent_canvas.queue_redraw()


func _apply_visual_mode() -> void:
	var use_heraldry := (_visual_mode == VisualMode.SUIT_HERALDRY)
	var use_fallback := (not use_heraldry) and ((_visual_mode == VisualMode.STATIC_FALLBACK) or (_eye_mat == null and not _is_headless))
	if is_instance_valid(_vignette_rect):
		_vignette_rect.visible = use_heraldry
	if is_instance_valid(_heraldry_canvas):
		_heraldry_canvas.visible = use_heraldry
	if is_instance_valid(_fallback_tex_rect):
		_fallback_tex_rect.visible = use_fallback and (_fallback_tex != null)
	if is_instance_valid(_bg_rect):
		_bg_rect.visible = true
		if use_heraldry:
			_bg_rect.material = null
			_bg_rect.color = LialoTheme.BG_VOID
		elif use_fallback:
			_bg_rect.material = null
			_bg_rect.color = Color(0.06, 0.045, 0.032, 1.0)
		else:
			_bg_rect.material = _eye_mat
	if is_instance_valid(_serpent_canvas):
		_serpent_canvas.visible = (not use_heraldry) and (not use_fallback)


func _hide_error_state() -> void:
	_error_visible = false
	if is_instance_valid(_error_panel):
		_error_panel.visible = false


func _sync_labels_and_bars() -> void:
	if is_instance_valid(_title_lbl):
		_title_lbl.text = _title_text
	if is_instance_valid(_phase_lbl):
		_phase_lbl.text = _phase_text
	if is_instance_valid(_sub_lbl):
		if _detail_text != "":
			_sub_lbl.text = _detail_text
		elif _visual_mode == VisualMode.SUIT_HERALDRY:
			_sub_lbl.text = "FUJIRA STUDIOS  •  LIALO"
		else:
			_sub_lbl.text = "◈  OUROBOROS  ◈"
	if is_instance_valid(_progress_bar):
		_progress_bar.visible = not _indeterminate
		_progress_bar.value = _display_progress * 100.0
	if is_instance_valid(_indet_track):
		_indet_track.visible = _indeterminate


func _complete_hide() -> void:
	_active = false
	_finishing = false
	_sync_layout_pivots()
	if is_instance_valid(_icon_rect):
		_icon_rect.scale = Vector2.ONE
	if is_instance_valid(_indet_sweep):
		_indet_sweep.position.x = -_indet_sweep.size.x
	if is_instance_valid(_root_ctrl):
		_root_ctrl.visible = false
	var cb := _finish_cb
	_finish_cb = Callable()
	if cb.is_valid():
		cb.call()
	finished.emit()


func is_curtain_opaque() -> bool:
	return _active and not _finishing and _alpha >= 0.96


func get_elapsed_sec() -> float:
	return _elapsed


func get_orbit_angle() -> float:
	var anim_t := 0.0 if UiMotion.is_reduced_motion() else _elapsed
	return anim_t * 0.65


func _process(delta: float) -> void:
	if not _active:
		return
	var dt := clampf(delta, 0.001, 0.05)
	_elapsed += dt
	_render_frames_ticked += 1

	if _coordinator_driven:
		if _finishing:
			_finish_elapsed += dt
			var ft := clampf(_finish_elapsed / maxf(0.01, _finish_duration), 0.0, 1.0)
			_alpha = 1.0 - ft
			if is_instance_valid(_root_ctrl):
				_root_ctrl.modulate.a = _alpha
			if ft >= 1.0:
				_complete_hide()
				return
		else:
			var fade_in := 1.0 if (UiMotion.is_reduced_motion() or _error_visible) else clampf(0.30 + (_elapsed / 0.14) * 0.70, 0.30, 1.0)
			_alpha = fade_in
			if is_instance_valid(_root_ctrl):
				_root_ctrl.modulate.a = _alpha
		_display_progress = lerpf(_display_progress, _progress_value, clampf(dt * 10.0, 0.0, 1.0))
		if is_instance_valid(_progress_bar) and not _indeterminate:
			_progress_bar.value = _display_progress * 100.0
		if is_instance_valid(_indet_sweep) and _indeterminate and is_instance_valid(_indet_track):
			var tw := _indet_track.size.x
			var sw := _indet_sweep.size.x
			var span := tw + sw
			var pos_x := fmod(_elapsed * 260.0, maxf(1.0, span)) - sw
			_indet_sweep.position.x = pos_x

		if _visual_mode == VisualMode.SUIT_HERALDRY:
			if is_instance_valid(_heraldry_canvas) and not _is_headless:
				_update_heraldry_orbit(_heraldry_canvas.size)
				_heraldry_canvas.queue_redraw()
		elif _visual_mode == VisualMode.LIVE_OUROBOROS:
			if is_instance_valid(_eye_mat) and is_instance_valid(_bg_rect):
				_eye_mat.set_shader_parameter("u_time", 0.0 if UiMotion.is_reduced_motion() else _elapsed)
				_eye_mat.set_shader_parameter("u_alpha", 1.0)
				_eye_mat.set_shader_parameter("u_progress", 0.0 if _indeterminate else _display_progress)
				_eye_mat.set_shader_parameter("u_resolution", _bg_rect.size)
			if is_instance_valid(_serpent_canvas) and not _is_headless:
				_update_serpent_ring(_serpent_canvas.size)
				_serpent_canvas.queue_redraw()
		return

	# Legacy timer-driven path (for compatibility callers not yet on SceneLoadingCoordinator)
	var norm := clampf(_elapsed / _duration, 0.0, 1.0)
	if not _staged_cbs.is_empty():
		_progress_value = float(_staged_idx) / float(_staged_cbs.size())
		_display_progress = _progress_value
		if norm >= 0.14 and _staged_idx < _staged_cbs.size():
			var st_cb: Callable = _staged_cbs[_staged_idx]
			_staged_idx += 1
			if st_cb.is_valid():
				st_cb.call()
	elif not _mid_fired and norm >= 0.25:
		_mid_fired = true
		if _mid_cb.is_valid():
			_mid_cb.call()

	_sync_labels_and_bars()
	var fade_in := clampf(_elapsed / 0.22, 0.0, 1.0)
	var fade_out := clampf((_duration - _elapsed) / 0.26, 0.0, 1.0)
	_alpha = clampf(fade_in * fade_out, 0.0, 1.0)
	if is_instance_valid(_root_ctrl):
		_root_ctrl.modulate.a = _alpha

	if is_instance_valid(_eye_mat) and is_instance_valid(_bg_rect) and _visual_mode == VisualMode.LIVE_OUROBOROS:
		_eye_mat.set_shader_parameter("u_time", _elapsed)
		_eye_mat.set_shader_parameter("u_alpha", 1.0)
		_eye_mat.set_shader_parameter("u_progress", 0.0 if _indeterminate else _display_progress)
		_eye_mat.set_shader_parameter("u_resolution", _bg_rect.size)

	if _visual_mode == VisualMode.SUIT_HERALDRY and is_instance_valid(_heraldry_canvas) and not _is_headless:
		_update_heraldry_orbit(_heraldry_canvas.size)
		_heraldry_canvas.queue_redraw()
	elif is_instance_valid(_serpent_canvas) and not _is_headless and _visual_mode == VisualMode.LIVE_OUROBOROS:
		_update_serpent_ring(_serpent_canvas.size)
		_serpent_canvas.queue_redraw()

	if _elapsed >= _duration and (_staged_cbs.is_empty() or _staged_idx >= _staged_cbs.size()):
		_active = false
		if is_instance_valid(_root_ctrl):
			_root_ctrl.visible = false
		finished.emit()


func _update_heraldry_orbit(sz: Vector2) -> void:
	if sz.x < 40.0 or sz.y < 40.0:
		return
	var rm := UiMotion.is_reduced_motion()
	var anim_t := 0.0 if rm else _elapsed
	if is_instance_valid(_icon_rect):
		var breath := 1.0 + (0.0 if rm else sin(anim_t * 1.65) * 0.018)
		_icon_rect.scale = Vector2(breath, breath)
		_icon_rect.modulate = Color(1.0, 1.0, 1.0, 1.0)


func _draw_heraldry_ring() -> void:
	var sz := _heraldry_canvas.size
	if sz.x < 40.0 or sz.y < 40.0:
		return
	var center := Vector2(sz.x * 0.5, sz.y * 0.42)
	var rm := UiMotion.is_reduced_motion()
	var anim_t := 0.0 if rm else _elapsed
	var orbit_r := clampf(minf(sz.x, sz.y) * 0.255, 200.0, 240.0)
	var inner_r := orbit_r - 28.0
	var outer_r := orbit_r + 28.0

	# Soft full-screen Obsidian Slate vignette glow drawn cleanly in CanvasItem (zero outer white edge!)
	# Note: _root_ctrl.modulate.a handles overall fade alpha once (no double-alpha darkening).
	_heraldry_canvas.draw_rect(Rect2(Vector2.ZERO, sz), LialoTheme.BG_VOID, true)
	var max_bg_r := maxf(sz.x, sz.y) * 0.62
	for bi in range(8):
		var frac := 1.0 - float(bi) / 8.0
		var col_b := LialoTheme.BG_SLATE_DEEP.lerp(LialoTheme.BG_SLATE_ELEV, (1.0 - frac) * 0.55)
		col_b.a = 0.24
		_heraldry_canvas.draw_circle(center, max_bg_r * frac, col_b)

	# Soft neutral slate aura behind LIALO logo
	for gi in range(4):
		var gr := 145.0 + float(gi) * 38.0
		var ga := 0.065 - float(gi) * 0.013
		_heraldry_canvas.draw_circle(center, gr, Color(0.557, 0.600, 0.659, ga))

	# Clean pewter/silver geometric compass ring
	var pewter := Color(LialoTheme.BORDER_PEWTER.r, LialoTheme.BORDER_PEWTER.g, LialoTheme.BORDER_PEWTER.b, 0.55)
	var silver := Color(LialoTheme.BORDER_SILVER.r, LialoTheme.BORDER_SILVER.g, LialoTheme.BORDER_SILVER.b, 0.72)
	var brass := Color(LialoTheme.SUIT_BELL.r, LialoTheme.SUIT_BELL.g, LialoTheme.SUIT_BELL.b, 0.78)
	_heraldry_canvas.draw_arc(center, orbit_r, 0.0, TAU, 96, pewter, 1.5, true)
	_heraldry_canvas.draw_arc(center, outer_r, 0.0, TAU, 96, Color(pewter.r, pewter.g, pewter.b, 0.28), 1.0, true)
	_heraldry_canvas.draw_arc(center, inner_r, 0.0, TAU, 72, Color(pewter.r, pewter.g, pewter.b, 0.24), 1.0, true)

	var rot_a := anim_t * 0.65
	if not _indeterminate and _display_progress > 0.01:
		_heraldry_canvas.draw_arc(center, outer_r, -PI * 0.5, -PI * 0.5 + TAU * clampf(_display_progress, 0.0, 1.0), 84, brass, 2.8, true)
	else:
		_heraldry_canvas.draw_arc(center, outer_r, rot_a, rot_a + PI * 0.35, 32, silver, 2.2, true)
		_heraldry_canvas.draw_arc(center, outer_r, rot_a + PI, rot_a + PI * 1.35, 32, silver, 2.2, true)

	# Delicate heraldic tick marks
	for ti in range(16):
		var ta := float(ti) * (TAU / 16.0)
		var dir := Vector2(cos(ta), sin(ta))
		var t_len := 10.0 if (ti % 4 == 0) else 4.5
		_heraldry_canvas.draw_line(center + dir * (inner_r - 2.0), center + dir * (inner_r - 2.0 - t_len), pewter, 1.4 if (ti % 4 == 0) else 1.0, true)

	# Pixel-exact 4 official suit emblems centered inside Obsidian Slate medallions (zero layout inflation!)
	for i in range(_heraldry_suit_colors.size()):
		var ang := rot_a + float(i) * (TAU * 0.25) - PI * 0.5
		var pos := center + Vector2(cos(ang) * orbit_r, sin(ang) * orbit_r)
		var sc: Color = _heraldry_suit_colors[i]
		_heraldry_canvas.draw_circle(pos, 32.0, Color(LialoTheme.BG_SLATE.r, LialoTheme.BG_SLATE.g, LialoTheme.BG_SLATE.b, 0.96))
		_heraldry_canvas.draw_arc(pos, 32.0, 0.0, TAU, 40, Color(sc.r, sc.g, sc.b, 0.85), 2.0, true)
		if i < _heraldry_suit_texs.size() and _heraldry_suit_texs[i] != null:
			var pulse := 1.0 + (0.0 if rm else sin(anim_t * 2.1 + float(i) * 1.57) * 0.06)
			var sz_e := 42.0 * pulse
			_heraldry_canvas.draw_texture_rect(_heraldry_suit_texs[i], Rect2(pos - Vector2(sz_e * 0.5, sz_e * 0.5), Vector2(sz_e, sz_e)), false, Color.WHITE)


func _update_serpent_ring(sz: Vector2) -> void:
	if sz.x < 40.0 or sz.y < 40.0:
		return
	var center := sz * 0.5 + Vector2(0.0, -sz.y * 0.04)
	var base_r := minf(sz.x, sz.y) * 0.29
	var anim_t := 0.0 if UiMotion.is_reduced_motion() else _elapsed
	var head_ang := anim_t * 1.45 - PI * 0.5
	var arc_span := TAU * 0.90

	for i in range(SEGMENTS):
		var frac := float(i) / float(SEGMENTS - 1)
		var ang := head_ang - frac * arc_span
		var wave := sin(frac * 18.0 - anim_t * 5.2) * (minf(1.0, frac * 3.5) * 6.5)
		var r := base_r + wave
		var p := center + Vector2(cos(ang) * r, sin(ang) * r)
		_seg_pos[i] = p
		_seg_dir[i] = Vector2(-sin(ang), cos(ang))
		var taper := 1.0 - pow(frac, 1.55) * 0.72
		_seg_rad[i] = 15.0 * taper


func _draw_ouroboros_ring() -> void:
	var sz := _serpent_canvas.size
	if sz.x < 40.0 or sz.y < 40.0:
		return
	var center := Vector2(sz.x * 0.5, sz.y * 0.42)
	var anim_t := 0.0 if UiMotion.is_reduced_motion() else _elapsed
	var breath := 1.0 + sin(anim_t * 1.9) * 0.025
	if is_instance_valid(_icon_rect):
		_icon_rect.scale = Vector2(breath, breath)
		_icon_rect.modulate = Color(1.0, 0.99, 0.96, _alpha)

	# Subtle warm radial aura behind canonical LIALO icon (zero heavy shader, pure GL Compatibility)
	for g_idx in range(4):
		var gr := 142.0 + float(g_idx) * 28.0
		var ga := (0.052 - float(g_idx) * 0.010) * (0.9 + sin(anim_t * 1.9) * 0.1)
		_serpent_canvas.draw_circle(center, gr, Color(0.84, 0.66, 0.30, ga))

	# Outer slowly rotating antique-gold compass ring framing the LIALO logo with clean breathing room
	var outer_r := 152.0
	var inner_r := 136.0
	var gold := Color(0.86, 0.68, 0.32, 0.55)
	var gold_dim := Color(0.86, 0.68, 0.32, 0.22)
	var rot_out := anim_t * 0.30
	var rot_in := -anim_t * 0.48
	_serpent_canvas.draw_arc(center, outer_r, 0.0, TAU, 72, gold_dim, 1.4, true)
	_serpent_canvas.draw_arc(center, outer_r, rot_out, rot_out + PI * 0.42, 24, gold, 2.2, true)
	_serpent_canvas.draw_arc(center, outer_r, rot_out + PI, rot_out + PI * 1.42, 24, gold, 2.2, true)
	_serpent_canvas.draw_arc(center, inner_r, rot_in, rot_in + PI * 0.65, 24, Color(0.95, 0.85, 0.56, 0.38), 1.5, true)
	_serpent_canvas.draw_arc(center, inner_r, rot_in + PI, rot_in + PI * 1.65, 24, Color(0.95, 0.85, 0.56, 0.38), 1.5, true)
	for ti in range(12):
		var a := rot_out * 0.3 + float(ti) * (TAU / 12.0)
		var dir := Vector2(cos(a), sin(a))
		var t_len := 10.0 if (ti % 3 == 0) else 5.0
		_serpent_canvas.draw_line(center + dir * (outer_r + 3.0), center + dir * (outer_r + 3.0 + t_len), gold_dim, 1.5 if (ti % 3 == 0) else 1.0, true)
