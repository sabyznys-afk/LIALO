class_name FujiraStudioIntro
extends Control

## Universal Minimalistic Studio Intro for Fujira Studios (zero game-specific dependencies).
## Pure alpine silhouette architecture:
##   - Isolated 3D SubViewport (own_world_3d = true) so lighting never leaks into main game scenes
##   - Crisp Krivan 3D massif (krivan_intro_massif.glb) lit with mountain_toon.gdshader & fine hairline contour
##   - Restrained obsidian-amber dawn sky (fujira_sky_sun.gdshader) with zero clutter or wildlife
##   - Pre-allocated minimalist typography & capped delta timing for zero startup hitch

signal intro_finished()
signal sfx_requested(sfx_key: String)

const SKY_SHADER_PATH := "res://shaders/fujira_sky_sun.gdshader"
const MOUNTAIN_SHADER_PATH := "res://shaders/mountain_toon.gdshader"
const OUTLINE_SHADER_PATH := "res://shaders/outline.gdshader"
const MOUNTAIN_GLB_PATH := "res://assets/models/krivan_intro_massif.glb"
const ROCK_TEX_PATH := "res://assets/map/mountain_rock.png"
const STUDIO_SFX_PATH := "res://assets/audio/sfx_splash_fujara.wav"
const FONT_DISP_PATH := "res://assets/fonts/LialoDisplay.ttf"

const DURATION: float = 3.80

var skippable: bool = true
var play_internal_audio: bool = true
var loop_preview: bool = false

var _time: float = 0.0
var _warmup_frames: int = 0
var _active: bool = false
var _finished: bool = false
var _is_headless: bool = false
var _font_disp: Font = null

var _sky_rect: ColorRect = null
var _sky_mat: ShaderMaterial = null
var _vp_container: SubViewportContainer = null
var _vp: SubViewport = null
var _cam: Camera3D = null
var _sun_light: DirectionalLight3D = null
var _rim_light: DirectionalLight3D = null
var _mtn_root: Node3D = null
var _mtn_mat: ShaderMaterial = null

var _fg_canvas: Control = null
var _audio_player: AudioStreamPlayer = null
var _dust_motes: Array[Dictionary] = []
var _diamond_pts: PackedVector2Array = PackedVector2Array()
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_is_headless = DisplayServer.get_name() == "headless"
	_rng.randomize()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_font_disp = load(FONT_DISP_PATH) as Font if ResourceLoader.exists(FONT_DISP_PATH) else ThemeDB.fallback_font
	_diamond_pts.resize(4)
	_build_scene()


func _gui_input(event: InputEvent) -> void:
	if not skippable or not _active or _finished or _time < 0.35:
		return
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		skip_intro()


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not skippable or not _active or _finished or _time < 0.35:
		return
	if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo:
		var kc := (event as InputEventKey).keycode
		if kc in [KEY_SPACE, KEY_ENTER, KEY_ESCAPE]:
			skip_intro()
			get_viewport().set_input_as_handled()


func start_intro(with_audio: bool = true, loop_mode: bool = false) -> void:
	_time = 0.0
	_warmup_frames = 2
	_active = true
	_finished = false
	loop_preview = loop_mode
	visible = true
	if is_instance_valid(_vp):
		_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED if _is_headless else SubViewport.UPDATE_ALWAYS
	if with_audio and play_internal_audio and not _is_headless and is_instance_valid(_audio_player):
		if ResourceLoader.exists(STUDIO_SFX_PATH):
			var st := load(STUDIO_SFX_PATH) as AudioStream
			if st != null:
				_audio_player.stream = st
				_audio_player.volume_db = -3.5
				_audio_player.play()
	sfx_requested.emit("splash_fujara")
	_update_visuals()


func stop_intro() -> void:
	_active = false
	if is_instance_valid(_audio_player):
		_audio_player.stop()
	if is_instance_valid(_vp):
		_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED


func skip_intro() -> void:
	if _finished:
		return
	_finished = true
	stop_intro()
	intro_finished.emit()


func set_audio_paused(paused: bool) -> void:
	if is_instance_valid(_audio_player):
		_audio_player.stream_paused = paused


func set_audio_volume_db(vol_db: float) -> void:
	if is_instance_valid(_audio_player):
		_audio_player.volume_db = vol_db


func _build_scene() -> void:
	# 1. Restrained obsidian-to-amber dawn sky (single GPU pass)
	_sky_rect = ColorRect.new()
	_sky_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sky_rect.color = Color(0.032, 0.028, 0.034, 1.0)
	_sky_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(SKY_SHADER_PATH) and not _is_headless:
		var sh := load(SKY_SHADER_PATH) as Shader
		if sh != null:
			_sky_mat = ShaderMaterial.new()
			_sky_mat.shader = sh
			_sky_mat.set_shader_parameter("u_time", 0.0)
			_sky_mat.set_shader_parameter("u_sun_uv", Vector2(0.5, 0.42))
			_sky_mat.set_shader_parameter("u_sky_alpha", 1.0)
			_sky_mat.set_shader_parameter("u_resolution", Vector2(1920.0, 1080.0))
			_sky_rect.material = _sky_mat
	add_child(_sky_rect)

	# 2. Isolated 3D SubViewport (own_world_3d = true prevents any light/env leakage)
	_vp_container = SubViewportContainer.new()
	_vp_container.anchor_left = 0.0
	_vp_container.anchor_right = 1.0
	_vp_container.anchor_top = 0.04
	_vp_container.anchor_bottom = 0.70
	_vp_container.stretch = true
	_vp_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_vp_container)

	_vp = SubViewport.new()
	var vp_init_sz := get_viewport_rect().size
	_vp.size = Vector2i(maxi(1280, int(vp_init_sz.x)), maxi(520, int(vp_init_sz.y * 0.66)))
	_vp.own_world_3d = true
	_vp.transparent_bg = true
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_vp_container.add_child(_vp)
	_vp_container.resized.connect(func() -> void:
		if is_instance_valid(_vp) and _vp_container.size.x >= 64.0 and _vp_container.size.y >= 64.0:
			_vp.size = Vector2i(int(_vp_container.size.x), int(_vp_container.size.y))
	)

	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.28, 0.24, 0.26)
	env.ambient_light_energy = 0.42
	var we := WorldEnvironment.new()
	we.environment = env
	_vp.add_child(we)

	_sun_light = DirectionalLight3D.new()
	_sun_light.rotation_degrees = Vector3(-24.0, 42.0, 0.0)
	_sun_light.light_color = Color(1.0, 0.84, 0.58)
	_sun_light.light_energy = 1.15
	_sun_light.shadow_enabled = true
	_sun_light.directional_shadow_max_distance = 18.0
	_sun_light.shadow_bias = 0.02
	_vp.add_child(_sun_light)

	_rim_light = DirectionalLight3D.new()
	_rim_light.rotation_degrees = Vector3(12.0, 165.0, 0.0)
	_rim_light.light_color = Color(1.0, 0.78, 0.44)
	_rim_light.light_energy = 0.85
	_rim_light.shadow_enabled = false
	_vp.add_child(_rim_light)

	_cam = Camera3D.new()
	_cam.fov = 26.5
	var c_pos := Vector3(0.0, 0.86, 8.55)
	_cam.transform = Transform3D(Basis.looking_at(Vector3(0.0, 1.38, 0.0) - c_pos, Vector3.UP), c_pos)
	_vp.add_child(_cam)

	# 3. Krivan 3D Massif + mountain_toon.gdshader & ultra-fine contour
	if ResourceLoader.exists(MOUNTAIN_SHADER_PATH):
		_mtn_mat = ShaderMaterial.new()
		_mtn_mat.shader = load(MOUNTAIN_SHADER_PATH) as Shader
		_mtn_mat.set_shader_parameter("rock_tint", Color(0.32, 0.28, 0.28))
		if ResourceLoader.exists(ROCK_TEX_PATH):
			_mtn_mat.set_shader_parameter("rock_tex", load(ROCK_TEX_PATH) as Texture2D)
		_mtn_mat.set_shader_parameter("uv_scale", Vector2(2.4, 2.4))
		_mtn_mat.set_shader_parameter("peak_height", 3.06)
		_mtn_mat.set_shader_parameter("snow_line_ratio", 0.72)
		_mtn_mat.set_shader_parameter("snow_col", Color(0.92, 0.88, 0.80))
		_mtn_mat.set_shader_parameter("snow_shadow_col", Color(0.24, 0.28, 0.38))
		_mtn_mat.set_shader_parameter("snow_sun_tint", Color(1.0, 0.86, 0.62))
		_mtn_mat.set_shader_parameter("shadow_tint", Color(0.10, 0.09, 0.12))
		_mtn_mat.set_shader_parameter("band_soft", 0.06)
		_mtn_mat.set_shader_parameter("wind_drift_strength", 0.45)
		_mtn_mat.set_shader_parameter("sparkle_strength", 0.22)
		_mtn_mat.set_shader_parameter("snow_time", 0.0)
		if ResourceLoader.exists(OUTLINE_SHADER_PATH):
			var out_m := ShaderMaterial.new()
			out_m.shader = load(OUTLINE_SHADER_PATH) as Shader
			out_m.set_shader_parameter("thickness", 0.008)
			out_m.set_shader_parameter("outline_color", Color(0.04, 0.03, 0.03, 1.0))
			_mtn_mat.next_pass = out_m

	if ResourceLoader.exists(MOUNTAIN_GLB_PATH):
		var m_packed := load(MOUNTAIN_GLB_PATH) as PackedScene
		if m_packed != null:
			_mtn_root = m_packed.instantiate() as Node3D
	if _mtn_root == null:
		var mi := MeshInstance3D.new()
		mi.mesh = _build_procedural_peak()
		_mtn_root = mi
	_mtn_root.position = Vector3(0.0, 0.0, 0.0)
	_mtn_root.scale = Vector3.ONE
	if _mtn_mat != null:
		_apply_mat_rec(_mtn_root, _mtn_mat)
	_vp.add_child(_mtn_root)

	# 4. Quiet sparse drifting motes & minimalist wordmark canvas
	_dust_motes.clear()
	for _si in range(10):
		_dust_motes.append({
			"x": _rng.randf(),
			"y": _rng.randf(),
			"vx": _rng.randf_range(-0.012, 0.012),
			"vy": _rng.randf_range(0.018, 0.042),
			"r": _rng.randf_range(1.0, 1.8),
			"a": _rng.randf_range(0.12, 0.32),
		})

	_fg_canvas = Control.new()
	_fg_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fg_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fg_canvas.draw.connect(_draw_foreground)
	add_child(_fg_canvas)

	_audio_player = AudioStreamPlayer.new()
	_audio_player.bus = "SFX"
	add_child(_audio_player)


func _build_procedural_peak() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var apex := Vector3(0.0, 3.0, 0.0)
	var segs := 14
	for i in range(segs):
		var a0 := float(i) * (TAU / float(segs))
		var a1 := float(i + 1) * (TAU / float(segs))
		var r0 := 2.2 + sin(float(i) * 2.1) * 0.35
		var r1 := 2.2 + sin(float(i + 1) * 2.1) * 0.35
		var p0 := Vector3(cos(a0) * r0, 0.0, sin(a0) * r0)
		var p1 := Vector3(cos(a1) * r1, 0.0, sin(a1) * r1)
		st.set_uv(Vector2(0.5, 1.0)); st.add_vertex(apex)
		st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(p0)
		st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(p1)
	st.generate_normals()
	return st.commit()


func _apply_mat_rec(node: Node, mat: Material) -> void:
	if node is MeshInstance3D:
		(node as MeshInstance3D).material_override = mat
	for ch in node.get_children():
		_apply_mat_rec(ch, mat)


func _process(delta: float) -> void:
	if not _active or _finished:
		return
	if _warmup_frames > 0:
		_warmup_frames -= 1
		_update_visuals()
		return
	var dt := minf(delta, 0.05)
	_time += dt

	for fl in _dust_motes:
		fl["x"] = fmod(float(fl["x"]) + float(fl["vx"]) * dt + 1.0, 1.0)
		fl["y"] = fmod(float(fl["y"]) + float(fl["vy"]) * dt + 1.0, 1.0)

	_update_visuals()

	if _time >= DURATION:
		if loop_preview:
			_time = 0.0
		else:
			skip_intro()


func _update_visuals() -> void:
	var norm := clampf(_time / DURATION, 0.0, 1.0)
	var fade_in := clampf(_time / 0.50, 0.0, 1.0)
	var fade_out := clampf((DURATION - _time) / 0.50, 0.0, 1.0) if not loop_preview else 1.0
	modulate.a = clampf(fade_in * fade_out, 0.0, 1.0)

	if is_instance_valid(_sky_mat) and is_instance_valid(_sky_rect):
		_sky_mat.set_shader_parameter("u_time", _time)
		_sky_mat.set_shader_parameter("u_sun_uv", Vector2(0.5, lerpf(0.46, 0.37, ease(norm, -1.4))))
		_sky_mat.set_shader_parameter("u_sky_alpha", fade_in)
		_sky_mat.set_shader_parameter("u_resolution", _sky_rect.size)

	if is_instance_valid(_mtn_root):
		var rise_t := clampf(_time / 1.10, 0.0, 1.0)
		_mtn_root.position.y = lerpf(-0.22, 0.0, ease(rise_t, -2.0))
	if is_instance_valid(_mtn_mat):
		_mtn_mat.set_shader_parameter("snow_line_ratio", lerpf(0.92, 0.62, ease(clampf(_time / 2.2, 0.0, 1.0), -1.6)))
		_mtn_mat.set_shader_parameter("snow_time", _time)

	if is_instance_valid(_cam):
		var c_pos := Vector3(0.0, lerpf(0.84, 0.88, norm), lerpf(8.65, 8.20, norm))
		_cam.transform = Transform3D(Basis.looking_at(Vector3(0.0, 1.38, 0.0) - c_pos, Vector3.UP), c_pos)

	if is_instance_valid(_fg_canvas) and not _is_headless:
		_fg_canvas.queue_redraw()


func _draw_foreground() -> void:
	var s := _fg_canvas.size
	if s.x < 40.0 or s.y < 40.0:
		return

	# Smooth dark obsidian fade blending mountain base into minimalist title field
	var base_dark := Color(0.031, 0.024, 0.027)
	for step_i in range(6):
		var y0 := s.y * (0.58 + float(step_i) * 0.023)
		var a := clampf(float(step_i + 1) / 6.0, 0.0, 1.0) * 0.94
		_fg_canvas.draw_rect(Rect2(0.0, y0, s.x, s.y * 0.030), Color(base_dark.r, base_dark.g, base_dark.b, a), true)
	var floor_y := s.y * 0.71
	_fg_canvas.draw_rect(Rect2(0.0, floor_y, s.x, s.y - floor_y), Color(base_dark.r, base_dark.g, base_dark.b, 0.98), true)

	# Quiet sparse ambient motes
	for fl in _dust_motes:
		var pos := Vector2(float(fl["x"]) * s.x, float(fl["y"]) * s.y)
		_fg_canvas.draw_circle(pos, float(fl["r"]), Color(1.0, 0.93, 0.78, float(fl["a"])))

	# Minimalist centered FUJIRA STUDIOS wordmark
	var title_a := clampf((_time - 0.55) / 0.75, 0.0, 1.0)
	if title_a <= 0.01:
		return
	var cy := s.y * 0.805
	var cx := s.x * 0.5
	var line_hw := clampf((_time - 0.65) / 0.70, 0.0, 1.0) * 185.0
	var gold := Color(0.92, 0.78, 0.44, title_a * 0.68)
	var ink := Color(0.03, 0.022, 0.022, title_a * 0.92)

	_fg_canvas.draw_line(Vector2(cx - line_hw, cy - 30.0), Vector2(cx + line_hw, cy - 30.0), gold, 1.1, true)
	_fg_canvas.draw_line(Vector2(cx - line_hw * 0.48, cy + 26.0), Vector2(cx + line_hw * 0.48, cy + 26.0), Color(gold.r, gold.g, gold.b, title_a * 0.35), 1.0, true)

	var dc := Vector2(cx, cy - 30.0)
	_diamond_pts[0] = dc + Vector2(0.0, -4.5)
	_diamond_pts[1] = dc + Vector2(4.5, 0.0)
	_diamond_pts[2] = dc + Vector2(0.0, 4.5)
	_diamond_pts[3] = dc + Vector2(-4.5, 0.0)
	_fg_canvas.draw_colored_polygon(_diamond_pts, gold)

	var title_str := "FUJIRA STUDIOS"
	var fsize := 46
	var tsz := _font_disp.get_string_size(title_str, HORIZONTAL_ALIGNMENT_CENTER, -1, fsize)
	var tpos := Vector2(cx - tsz.x * 0.5, cy + 12.0)
	_fg_canvas.draw_string(_font_disp, tpos + Vector2(1.5, 2.5), title_str, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, ink)
	_fg_canvas.draw_string(_font_disp, tpos, title_str, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, Color(0.96, 0.89, 0.70, title_a))
