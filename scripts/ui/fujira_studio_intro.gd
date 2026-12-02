class_name FujiraStudioIntro
extends Control

## Universal Portable Studio Intro for Fujira Studios (zero game-specific dependencies).
## Wave H5 Performance & Craft Upgrade:
##   - Single-pass GPU alpine sunrise + rotating sunbeams & astrolabe shader (zero CPU polygon allocations)
##   - Crisp Kriváň 3D massif (krivan_intro_massif.glb) with refined ink outline at optimized 960x340 MSAA_2X
##   - 3 Articulated 3D Tatra Chamois (intro_chamois.glb, LeapCycle) bounding seamlessly across the ridge
##   - Pre-allocated foreground ornament geometry + capped delta timing to eliminate frame-1 startup hitch

signal intro_finished()
signal sfx_requested(sfx_key: String)

const SKY_SHADER_PATH := "res://shaders/fujira_sky_sun.gdshader"
const MOUNTAIN_SHADER_PATH := "res://shaders/mountain.gdshader"
const OUTLINE_SHADER_PATH := "res://shaders/outline.gdshader"
const MOUNTAIN_GLB_PATH := "res://assets/models/krivan_intro_massif.glb"
const CHAMOIS_GLB_PATH := "res://assets/models/intro_chamois.glb"
const ROCK_TEX_PATH := "res://assets/map/mountain_rock.png"
const STUDIO_SFX_PATH := "res://assets/audio/sfx_splash_fujara.wav"
const FONT_DISP_PATH := "res://assets/fonts/LialoDisplay.ttf"

const DURATION: float = 5.30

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

var _chamois_nodes: Array[Node3D] = []
var _chamois_anims: Array[AnimationPlayer] = []
var _chamois_trails: Array[Dictionary] = []

var _fg_canvas: Control = null
var _audio_player: AudioStreamPlayer = null
var _snow_flakes: Array[Dictionary] = []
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
	if not skippable or not _active or _finished or _time < 0.45:
		return
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		skip_intro()


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not skippable or not _active or _finished or _time < 0.45:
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
	for ch in _chamois_nodes:
		if is_instance_valid(ch):
			ch.visible = false
	for ap in _chamois_anims:
		if is_instance_valid(ap):
			ap.stop()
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
	# 1. GPU Alpine Sunrise Sky + Sunbeams + Astrolabe Rings (1 draw call)
	_sky_rect = ColorRect.new()
	_sky_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sky_rect.color = Color(0.14, 0.10, 0.08, 1.0)
	_sky_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(SKY_SHADER_PATH) and not _is_headless:
		var sh := load(SKY_SHADER_PATH) as Shader
		if sh != null:
			_sky_mat = ShaderMaterial.new()
			_sky_mat.shader = sh
			_sky_mat.set_shader_parameter("u_time", 0.0)
			_sky_mat.set_shader_parameter("u_sun_uv", Vector2(0.5, 0.40))
			_sky_mat.set_shader_parameter("u_sky_alpha", 1.0)
			_sky_mat.set_shader_parameter("u_resolution", Vector2(1920.0, 1080.0))
			_sky_rect.material = _sky_mat
	add_child(_sky_rect)

	# 2. Optimized 3D SubViewport (960x340 MSAA_2X avoids fillrate bottlenecks cleanly)
	_vp_container = SubViewportContainer.new()
	_vp_container.anchor_left = 0.0
	_vp_container.anchor_right = 1.0
	_vp_container.anchor_top = 0.04
	_vp_container.anchor_bottom = 0.72
	_vp_container.stretch = true
	_vp_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_vp_container)

	_vp = SubViewport.new()
	_vp.size = Vector2i(960, 340)
	_vp.transparent_bg = true
	_vp.msaa_3d = Viewport.MSAA_2X
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_vp_container.add_child(_vp)

	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.84, 0.72, 0.56)
	env.ambient_light_energy = 0.78
	var we := WorldEnvironment.new()
	we.environment = env
	_vp.add_child(we)

	_sun_light = DirectionalLight3D.new()
	_sun_light.rotation_degrees = Vector3(-28.0, -34.0, 0.0)
	_sun_light.light_color = Color(1.0, 0.88, 0.64)
	_sun_light.light_energy = 1.65
	_vp.add_child(_sun_light)

	_rim_light = DirectionalLight3D.new()
	_rim_light.rotation_degrees = Vector3(-16.0, 146.0, 0.0)
	_rim_light.light_color = Color(0.62, 0.78, 1.0)
	_rim_light.light_energy = 0.72
	_vp.add_child(_rim_light)

	_cam = Camera3D.new()
	_cam.position = Vector3(0.0, 1.38, 4.05)
	_cam.fov = 38.0
	_vp.add_child(_cam)
	_cam.look_at(Vector3(0.0, 0.92, 0.0), Vector3.UP)

	# 3. Kriváň 3D Massif + Refined Woodcut Outline
	if ResourceLoader.exists(MOUNTAIN_SHADER_PATH):
		_mtn_mat = ShaderMaterial.new()
		_mtn_mat.shader = load(MOUNTAIN_SHADER_PATH) as Shader
		if ResourceLoader.exists(ROCK_TEX_PATH):
			_mtn_mat.set_shader_parameter("rock_tex", load(ROCK_TEX_PATH) as Texture2D)
		if ResourceLoader.exists(OUTLINE_SHADER_PATH):
			var out_m := ShaderMaterial.new()
			out_m.shader = load(OUTLINE_SHADER_PATH) as Shader
			out_m.set_shader_parameter("thickness", 0.0046)
			out_m.set_shader_parameter("outline_color", Color(0.06, 0.04, 0.03, 1.0))
			_mtn_mat.next_pass = out_m

	if ResourceLoader.exists(MOUNTAIN_GLB_PATH):
		var m_packed := load(MOUNTAIN_GLB_PATH) as PackedScene
		if m_packed != null:
			_mtn_root = m_packed.instantiate() as Node3D
	if _mtn_root == null:
		var mi := MeshInstance3D.new()
		mi.mesh = _build_procedural_peak()
		_mtn_root = mi
	_mtn_root.position = Vector3(0.0, -0.35, 0.0)
	_mtn_root.scale = Vector3.ONE * 0.95
	if _mtn_mat != null:
		_apply_mat_rec(_mtn_root, _mtn_mat)
	_vp.add_child(_mtn_root)

	# 4. 3 Articulated Tatra Chamois
	_chamois_nodes.clear()
	_chamois_anims.clear()
	_chamois_trails.clear()

	var ch_outline: ShaderMaterial = null
	if ResourceLoader.exists(OUTLINE_SHADER_PATH):
		ch_outline = ShaderMaterial.new()
		ch_outline.shader = load(OUTLINE_SHADER_PATH) as Shader
		ch_outline.set_shader_parameter("thickness", 0.0042)
		ch_outline.set_shader_parameter("outline_color", Color(0.08, 0.05, 0.03, 1.0))

	var chamois_packed: PackedScene = load(CHAMOIS_GLB_PATH) as PackedScene if ResourceLoader.exists(CHAMOIS_GLB_PATH) else null
	var scales := [0.56, 0.50, 0.46]
	for c_idx in range(3):
		if chamois_packed == null:
			continue
		var c_inst := chamois_packed.instantiate() as Node3D
		if not is_instance_valid(c_inst):
			continue
		c_inst.visible = false
		c_inst.scale = Vector3.ONE * float(scales[c_idx])
		if ch_outline != null:
			_attach_outline_to_surfaces(c_inst, ch_outline)
		_vp.add_child(c_inst)
		_chamois_nodes.append(c_inst)
		var ap := _find_anim_player_recursive(c_inst)
		if ap != null:
			if ap.has_animation("LeapCycle"):
				var anim_l := ap.get_animation("LeapCycle")
				if anim_l != null:
					anim_l.loop_mode = Animation.LOOP_LINEAR
			ap.speed_scale = 1.30
		_chamois_anims.append(ap)

	# 5. Foreground Mist, Woodcut Title Emblem & Light Alpine Snowflakes
	_snow_flakes.clear()
	for _si in range(32):
		_snow_flakes.append({
			"x": _rng.randf(),
			"y": _rng.randf(),
			"vx": _rng.randf_range(-0.025, 0.025),
			"vy": _rng.randf_range(0.06, 0.14),
			"r": _rng.randf_range(1.6, 3.8),
			"a": _rng.randf_range(0.32, 0.78),
		})

	_fg_canvas = Control.new()
	_fg_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fg_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fg_canvas.draw.connect(_draw_foreground)
	add_child(_fg_canvas)

	_audio_player = AudioStreamPlayer.new()
	_audio_player.bus = "Master"
	add_child(_audio_player)


func _attach_outline_to_surfaces(node: Node, out_mat: ShaderMaterial) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.material_override != null:
			var dup := mi.material_override.duplicate() as Material
			dup.next_pass = out_mat
			mi.material_override = dup
		elif mi.mesh != null:
			for si in range(mi.mesh.get_surface_count()):
				var mat := mi.get_active_material(si)
				if mat != null:
					var dup := mat.duplicate() as Material
					dup.next_pass = out_mat
					mi.set_surface_override_material(si, dup)
	for ch in node.get_children():
		_attach_outline_to_surfaces(ch, out_mat)


func _find_anim_player_recursive(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node as AnimationPlayer
	for ch in node.get_children():
		var found := _find_anim_player_recursive(ch)
		if found != null:
			return found
	return null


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


func _krivan_chamois_arc_pos(gp: float, c_idx: int) -> Vector3:
	var x := lerpf(-2.35, 2.45, gp)
	var shoulder_y := 1.04 + (1.0 - pow(clampf(absf(x) / 2.5, 0.0, 1.0), 1.45)) * 0.52
	var y := shoulder_y + sin(gp * PI) * 0.44 + float(c_idx % 2) * 0.12
	var z := 0.96 + float(c_idx) * 0.14 - sin(gp * PI) * 0.06
	return Vector3(x, y, z)


func _process(delta: float) -> void:
	if not _active or _finished:
		return
	# Absorb shader-warmup hitches on initial 2 rendered frames without lurching the animation clock
	if _warmup_frames > 0:
		_warmup_frames -= 1
		_update_visuals()
		return
	var dt := minf(delta, 0.033)
	_time += dt

	for fl in _snow_flakes:
		fl["x"] = fmod(float(fl["x"]) + float(fl["vx"]) * dt + 1.0, 1.0)
		fl["y"] = fmod(float(fl["y"]) + float(fl["vy"]) * dt + 1.0, 1.0)

	_update_visuals()

	if _time >= DURATION:
		if loop_preview:
			_time = 0.0
			for ap in _chamois_anims:
				if is_instance_valid(ap):
					ap.stop()
		else:
			skip_intro()


func _update_visuals() -> void:
	var norm := clampf(_time / DURATION, 0.0, 1.0)
	var fade_in := clampf(_time / 0.55, 0.0, 1.0)
	var fade_out := clampf((DURATION - _time) / 0.55, 0.0, 1.0) if not loop_preview else 1.0
	modulate.a = clampf(fade_in * fade_out, 0.0, 1.0)

	if is_instance_valid(_sky_mat) and is_instance_valid(_sky_rect):
		_sky_mat.set_shader_parameter("u_time", _time)
		_sky_mat.set_shader_parameter("u_sun_uv", Vector2(0.5, lerpf(0.46, 0.34, ease(norm, -1.4))))
		_sky_mat.set_shader_parameter("u_sky_alpha", fade_in)
		_sky_mat.set_shader_parameter("u_resolution", _sky_rect.size)

	if is_instance_valid(_cam):
		_cam.position = Vector3(sin(_time * 0.35) * 0.08, lerpf(1.36, 1.48, norm), lerpf(4.25, 3.88, norm))
		_cam.look_at(Vector3(0.0, 0.92, 0.0), Vector3.UP)

	for ci in range(_chamois_nodes.size()):
		var ch := _chamois_nodes[ci]
		if not is_instance_valid(ch):
			continue
		var start_t := 0.85 + float(ci) * 0.42
		var span := 2.45
		if _time < start_t or _time > start_t + span:
			ch.visible = false
			continue
		var gp := clampf((_time - start_t) / span, 0.0, 1.0)
		ch.visible = true
		var p_now := _krivan_chamois_arc_pos(gp, ci)
		var p_next := _krivan_chamois_arc_pos(minf(1.0, gp + 0.02), ci)
		ch.position = p_now
		var dir := (p_next - p_now)
		if dir.length_squared() > 0.0001:
			ch.rotation.y = atan2(dir.x, dir.z)
		if ci < _chamois_anims.size():
			var ap := _chamois_anims[ci]
			if is_instance_valid(ap) and not ap.is_playing() and ap.has_animation("LeapCycle"):
				ap.play("LeapCycle")

	if is_instance_valid(_fg_canvas) and not _is_headless:
		_fg_canvas.queue_redraw()


func _draw_foreground() -> void:
	var s := _fg_canvas.size
	if s.x < 40.0 or s.y < 40.0:
		return

	# Horizon ridge parchment ground apron seamlessly uniting viewport bottom
	var ground_y := s.y * 0.68
	_fg_canvas.draw_rect(Rect2(0.0, ground_y, s.x, s.y - ground_y), Color(0.085, 0.062, 0.046, 0.96), true)
	_fg_canvas.draw_line(Vector2(0.0, ground_y), Vector2(s.x, ground_y), Color(0.86, 0.68, 0.34, 0.45), 2.0)

	# Soft engraved snow particles
	for fl in _snow_flakes:
		var pos := Vector2(float(fl["x"]) * s.x, float(fl["y"]) * s.y)
		_fg_canvas.draw_circle(pos, float(fl["r"]), Color(1.0, 0.96, 0.88, float(fl["a"])))

	# Title reveal envelope
	var title_a := clampf((_time - 0.70) / 0.75, 0.0, 1.0)
	if title_a <= 0.01:
		return
	var cy := s.y * 0.815
	var cx := s.x * 0.5
	var line_hw := clampf((_time - 0.80) / 0.70, 0.0, 1.0) * 240.0
	var gold := Color(0.94, 0.78, 0.38, title_a * 0.90)
	var ink := Color(0.05, 0.035, 0.025, title_a * 0.95)

	_fg_canvas.draw_line(Vector2(cx - line_hw, cy - 32.0), Vector2(cx + line_hw, cy - 32.0), gold, 1.8, true)
	_fg_canvas.draw_line(Vector2(cx - line_hw * 0.72, cy + 28.0), Vector2(cx + line_hw * 0.72, cy + 28.0), gold, 1.4, true)

	# Pre-allocated center engraved diamond clasp
	var dc := Vector2(cx, cy - 32.0)
	_diamond_pts[0] = dc + Vector2(0.0, -7.0)
	_diamond_pts[1] = dc + Vector2(7.0, 0.0)
	_diamond_pts[2] = dc + Vector2(0.0, 7.0)
	_diamond_pts[3] = dc + Vector2(-7.0, 0.0)
	_fg_canvas.draw_colored_polygon(_diamond_pts, gold)

	var title_str := "FUJIRA STUDIOS"
	var fsize := 44
	var tsz := _font_disp.get_string_size(title_str, HORIZONTAL_ALIGNMENT_CENTER, -1, fsize)
	var tpos := Vector2(cx - tsz.x * 0.5, cy + 12.0)
	_fg_canvas.draw_string(_font_disp, tpos + Vector2(2.0, 3.0), title_str, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, ink)
	_fg_canvas.draw_string(_font_disp, tpos, title_str, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, Color(0.98, 0.88, 0.62, title_a))
