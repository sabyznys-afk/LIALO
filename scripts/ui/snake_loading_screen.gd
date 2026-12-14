class_name SnakeLoadingScreen
extends CanvasLayer

## LIALO Wave H4 — Pure Lag-Free Spinning-Eye Ouroboros Loading Screen
## Uses a single-pass woodcut shader for the spinning All-Seeing Eye + 5 Seals ring,
## surrounded by a fixed-buffer zero-allocation Ouroboros serpent (no background cards/GC jitter).

signal finished()

const EYE_SHADER_PATH := "res://shaders/ouroboros_eye_loading.gdshader"
const FONT_DISP_PATH := "res://assets/fonts/LialoDisplay.ttf"
const FONT_BODY_PATH := "res://assets/fonts/LialoBody.ttf"

const SEGMENTS: int = 58

var _title_text: String = "LOADING..."
var _mid_cb: Callable = Callable()
var _mid_fired: bool = false
var _staged_cbs: Array[Callable] = []
var _staged_idx: int = 0
var _duration: float = 2.6
var _elapsed: float = 0.0
var _active: bool = false
var _alpha: float = 0.0
var _vol_db: float = -5.0
var _is_headless: bool = false

var _root_ctrl: Control = null
var _bg_rect: ColorRect = null
var _eye_mat: ShaderMaterial = null
var _serpent_canvas: Control = null
var _title_lbl: Label = null
var _sub_lbl: Label = null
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

	_seg_pos.resize(SEGMENTS)
	_seg_dir.resize(SEGMENTS)
	_seg_rad.resize(SEGMENTS)
	_tongue_pts.resize(4)
	_head_poly.resize(5)

	_build_ui()


func configure_transition(title: String, mid_cb: Callable = Callable(), duration_sec: float = 3.0, vol_db: float = -5.0) -> void:
	_title_text = title if title != "" else "LIALO"
	_mid_cb = mid_cb
	_mid_fired = false
	_staged_cbs.clear()
	_staged_idx = 0
	_duration = maxf(1.2, duration_sec)
	_vol_db = vol_db
	_elapsed = 0.0
	_active = true
	_alpha = 0.01
	if is_instance_valid(_title_lbl):
		_title_lbl.text = _title_text
	if is_instance_valid(_root_ctrl):
		_root_ctrl.visible = true
		_root_ctrl.modulate.a = 1.0


## Stages heavy setup work across separate frames behind the loading curtain so no single frame freezes.
func configure_staged_transition(title: String, stages: Array[Callable], duration_sec: float = 2.0, vol_db: float = -5.0) -> void:
	configure_transition(title, Callable(), duration_sec, vol_db)
	for st in stages:
		if st.is_valid():
			_staged_cbs.append(st)
	_staged_idx = 0


func _build_ui() -> void:
	_root_ctrl = Control.new()
	_root_ctrl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root_ctrl.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root_ctrl)

	_bg_rect = ColorRect.new()
	_bg_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg_rect.color = Color(0.04, 0.03, 0.025, 1.0)
	_bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(EYE_SHADER_PATH) and not _is_headless:
		var sh := load(EYE_SHADER_PATH) as Shader
		if sh != null:
			_eye_mat = ShaderMaterial.new()
			_eye_mat.shader = sh
			_eye_mat.set_shader_parameter("u_time", 0.0)
			_eye_mat.set_shader_parameter("u_alpha", 1.0)
			_eye_mat.set_shader_parameter("u_progress", 0.0)
			_eye_mat.set_shader_parameter("u_resolution", Vector2(1920.0, 1080.0))
			_bg_rect.material = _eye_mat
	_root_ctrl.add_child(_bg_rect)

	_serpent_canvas = Control.new()
	_serpent_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_serpent_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_serpent_canvas.draw.connect(_draw_ouroboros_ring)
	_root_ctrl.add_child(_serpent_canvas)

	_title_lbl = Label.new()
	_title_lbl.text = _title_text
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.anchor_left = 0.1
	_title_lbl.anchor_right = 0.9
	_title_lbl.anchor_top = 0.79
	_title_lbl.anchor_bottom = 0.87
	_title_lbl.add_theme_font_override("font", _font_disp)
	_title_lbl.add_theme_font_size_override("font_size", 32)
	_title_lbl.add_theme_color_override("font_color", Color(0.96, 0.84, 0.50))
	_title_lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.025, 0.015, 0.96))
	_title_lbl.add_theme_constant_override("outline_size", 5)
	_root_ctrl.add_child(_title_lbl)

	_sub_lbl = Label.new()
	_sub_lbl.text = "◈  OUROBOROS  ◈"
	_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub_lbl.anchor_left = 0.25
	_sub_lbl.anchor_right = 0.75
	_sub_lbl.anchor_top = 0.87
	_sub_lbl.anchor_bottom = 0.93
	_sub_lbl.add_theme_font_override("font", _font_body)
	_sub_lbl.add_theme_font_size_override("font_size", 15)
	_sub_lbl.add_theme_color_override("font_color", Color(0.84, 0.68, 0.36, 0.86))
	_root_ctrl.add_child(_sub_lbl)


func _process(delta: float) -> void:
	if not _active:
		return
	var dt := minf(delta, 0.033)
	_elapsed += dt

	var norm := clampf(_elapsed / _duration, 0.0, 1.0)
	if not _staged_cbs.is_empty():
		if norm >= 0.22 and _staged_idx < _staged_cbs.size():
			var st_cb: Callable = _staged_cbs[_staged_idx]
			_staged_idx += 1
			if st_cb.is_valid():
				st_cb.call()
	elif not _mid_fired and norm >= 0.45:
		_mid_fired = true
		if _mid_cb.is_valid():
			_mid_cb.call()

	# Smooth fade-in and fade-out envelope
	var fade_in := clampf(_elapsed / 0.28, 0.0, 1.0)
	var fade_out := clampf((_duration - _elapsed) / 0.34, 0.0, 1.0)
	_alpha = clampf(fade_in * fade_out, 0.0, 1.0)
	if is_instance_valid(_root_ctrl):
		_root_ctrl.modulate.a = _alpha

	if is_instance_valid(_eye_mat) and is_instance_valid(_bg_rect):
		_eye_mat.set_shader_parameter("u_time", _elapsed)
		_eye_mat.set_shader_parameter("u_alpha", 1.0)
		_eye_mat.set_shader_parameter("u_progress", norm)
		_eye_mat.set_shader_parameter("u_resolution", _bg_rect.size)

	if is_instance_valid(_serpent_canvas) and not _is_headless:
		_update_serpent_ring(_serpent_canvas.size)
		_serpent_canvas.queue_redraw()

	if _elapsed >= _duration and (_staged_cbs.is_empty() or _staged_idx >= _staged_cbs.size()):
		_active = false
		if is_instance_valid(_root_ctrl):
			_root_ctrl.visible = false
		finished.emit()


func _update_serpent_ring(sz: Vector2) -> void:
	if sz.x < 40.0 or sz.y < 40.0:
		return
	var center := sz * 0.5 + Vector2(0.0, -sz.y * 0.03)
	var base_r := minf(sz.x, sz.y) * 0.31
	var head_ang := _elapsed * 1.45 - PI * 0.5
	var arc_span := TAU * 0.90

	for i in range(SEGMENTS):
		var frac := float(i) / float(SEGMENTS - 1)
		var ang := head_ang - frac * arc_span
		var wave := sin(frac * 18.0 - _elapsed * 5.2) * (minf(1.0, frac * 3.5) * 6.5)
		var r := base_r + wave
		var p := center + Vector2(cos(ang) * r, sin(ang) * r)
		_seg_pos[i] = p
		_seg_dir[i] = Vector2(-sin(ang), cos(ang))
		# Sculpted muscular taper from armored neck to whip tail
		var taper := 1.0 - pow(frac, 1.55) * 0.72
		_seg_rad[i] = 16.0 * taper


func _draw_ouroboros_ring() -> void:
	var sz := _serpent_canvas.size
	if sz.x < 40.0 or sz.y < 40.0:
		return
	var center := sz * 0.5 + Vector2(0.0, -sz.y * 0.03)
	var base_r := minf(sz.x, sz.y) * 0.31

	var ink := Color(0.05, 0.035, 0.025, 0.94)
	var scale_dark := Color(0.14, 0.24, 0.16, 0.96)
	var scale_lit := Color(0.32, 0.50, 0.30, 0.94)
	var brass := Color(0.92, 0.74, 0.30, 0.95)

	# Outer engraved parchment halo circle anchoring the Ouroboros around the Eye
	_serpent_canvas.draw_arc(center, base_r, 0.0, TAU, 64, Color(0.92, 0.74, 0.30, 0.24), 2.0, true)

	# Draw segments tail-to-neck so woodcut scales overlap cleanly forward
	for rev_i in range(SEGMENTS - 1, 0, -1):
		var p: Vector2 = _seg_pos[rev_i]
		var r: float = _seg_rad[rev_i]
		var dir: Vector2 = _seg_dir[rev_i]
		var perp := Vector2(-dir.y, dir.x)
		_serpent_canvas.draw_circle(p, r + 2.2, ink)
		_serpent_canvas.draw_circle(p, r, scale_dark if (rev_i % 2 == 0) else scale_lit)
		_serpent_canvas.draw_circle(p + perp * (r * 0.36), r * 0.42, Color(0.74, 0.60, 0.32, 0.48))
		if rev_i % 3 == 0:
			var crest := p + perp * (r + 5.0) - dir * 3.0
			_serpent_canvas.draw_line(p + perp * (r * 0.6), crest, brass, 2.2, true)

	# Sculpted Serpent Head biting toward the tail tip
	var hp: Vector2 = _seg_pos[0]
	var hd: Vector2 = _seg_dir[0]
	var hperp := Vector2(-hd.y, hd.x)
	_head_poly[0] = hp + hd * 26.0
	_head_poly[1] = hp + hd * 6.0 + hperp * 18.0
	_head_poly[2] = hp - hd * 16.0 + hperp * 21.0
	_head_poly[3] = hp - hd * 16.0 - hperp * 21.0
	_head_poly[4] = hp + hd * 6.0 - hperp * 18.0
	_serpent_canvas.draw_colored_polygon(_head_poly, scale_lit)
	for ei in range(5):
		_serpent_canvas.draw_line(_head_poly[ei], _head_poly[(ei + 1) % 5], ink, 2.6, true)

	# Horns + Fierce Golden Eye + Flickering Forked Tongue
	_serpent_canvas.draw_line(hp - hd * 10.0 + hperp * 15.0, hp - hd * 24.0 + hperp * 26.0, brass, 3.0, true)
	_serpent_canvas.draw_line(hp - hd * 10.0 - hperp * 15.0, hp - hd * 24.0 - hperp * 26.0, brass, 3.0, true)
	var eye_p := hp + hd * 6.0 + hperp * 7.5
	_serpent_canvas.draw_circle(eye_p, 4.4, Color(1.0, 0.86, 0.28, 1.0))
	_serpent_canvas.draw_circle(eye_p, 1.8, ink)
	var eye_p2 := hp + hd * 6.0 - hperp * 7.5
	_serpent_canvas.draw_circle(eye_p2, 4.4, Color(1.0, 0.86, 0.28, 1.0))
	_serpent_canvas.draw_circle(eye_p2, 1.8, ink)

	var flick := 10.0 + sin(_elapsed * 16.0) * 4.5
	var t_tip := hp + hd * (26.0 + flick)
	_serpent_canvas.draw_line(hp + hd * 24.0, t_tip, Color(0.92, 0.24, 0.16), 2.0, true)
	_serpent_canvas.draw_line(t_tip, t_tip + hd * 6.0 + hperp * 5.0, Color(0.92, 0.24, 0.16), 1.6, true)
	_serpent_canvas.draw_line(t_tip, t_tip + hd * 6.0 - hperp * 5.0, Color(0.92, 0.24, 0.16), 1.6, true)
