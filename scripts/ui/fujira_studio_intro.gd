class_name FujiraStudioIntro
extends Control

## Universal Portable Studio Intro for Fujira Studios (zero game-specific dependencies).
## Restored & Polished Tatran Chamois Edition:
##   - Sunrise parchment sky with radiating engraving rays + seamless horizon mist blend
##   - Kriváň 3D massif (krivan_intro_massif.glb) with refined ink outline & animated snowfall shader
##   - 3 Articulated 3D Tatra Chamois (intro_chamois.glb, LeapCycle) bounding across the ridge
##     with golden/snow hoof spindrift clouds + 6-point crystal snowflakes
##   - Crisp "FUJIRA STUDIOS" emblem reveal + optional internal studio audio player

signal intro_finished()
signal sfx_requested(sfx_key: String)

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
var _active: bool = false
var _finished: bool = false
var _is_headless: bool = false
var _font_disp: Font = null

var _sky_canvas: Control = null
var _vp_container: SubViewportContainer = null
var _vp: SubViewport = null
var _cam: Camera3D = null
var _sun_light: DirectionalLight3D = null
var _rim_light: DirectionalLight3D = null
var _mtn_root: Node3D = null
var _mtn_mat: ShaderMaterial = null
var _snow_particles: GPUParticles3D = null

var _chamois_nodes: Array[Node3D] = []
var _chamois_anims: Array[AnimationPlayer] = []
var _chamois_trails: Array[Dictionary] = []

var _fg_canvas: Control = null
var _audio_player: AudioStreamPlayer = null
var _snow_flakes: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_is_headless = DisplayServer.get_name() == "headless"
	_rng.randomize()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_font_disp = load(FONT_DISP_PATH) as Font if ResourceLoader.exists(FONT_DISP_PATH) else ThemeDB.fallback_font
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
	_active = true
	_finished = false
	loop_preview = loop_mode
	visible = true
	for ch in _chamois_nodes:
		if is_instance_valid(ch):
			ch.visible = false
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
	_sky_canvas = Control.new()
	_sky_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sky_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sky_canvas.draw.connect(_draw_sky)
	add_child(_sky_canvas)

	_vp_container = SubViewportContainer.new()
	_vp_container.anchor_left = 0.0
	_vp_container.anchor_top = 0.0
	_vp_container.anchor_right = 1.0
	_vp_container.anchor_bottom = 0.62
	_vp_container.stretch = true
	_vp_container.clip_contents = true
	_vp_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_vp_container)

	_vp = SubViewport.new()
	_vp.transparent_bg = true
	_vp.own_world_3d = true
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.size = Vector2i(1280, 446)
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED if _is_headless else SubViewport.UPDATE_ALWAYS
	_vp_container.add_child(_vp)

	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.82, 0.66, 0.52)
	env.ambient_light_energy = 0.65
	we.environment = env
	_vp.add_child(we)

	_sun_light = DirectionalLight3D.new()
	_sun_light.light_color = Color(1.0, 0.86, 0.62)
	_sun_light.light_energy = 1.15
	_sun_light.rotation_degrees = Vector3(-24.0, 38.0, 0.0)
	_sun_light.shadow_enabled = false
	_vp.add_child(_sun_light)

	_rim_light = DirectionalLight3D.new()
	_rim_light.light_color = Color(1.0, 0.78, 0.40)
	_rim_light.light_energy = 0.85
	_rim_light.rotation_degrees = Vector3(12.0, 150.0, 0.0)
	_rim_light.shadow_enabled = false
	_vp.add_child(_rim_light)

	_cam = Camera3D.new()
	_cam.fov = 26.5
	_cam.position = Vector3(0.0, 0.72, 8.35)
	_vp.add_child(_cam)
	_cam.look_at(Vector3(0.0, 1.12, 0.0), Vector3.UP)

	# Stylized Kriváň Mountain Massif with warm original granite-gold palette & crisp detail
	if ResourceLoader.exists(MOUNTAIN_SHADER_PATH):
		_mtn_mat = ShaderMaterial.new()
		_mtn_mat.shader = load(MOUNTAIN_SHADER_PATH) as Shader
		_mtn_mat.set_shader_parameter("rock_tint", Color(0.76, 0.52, 0.36))
		if ResourceLoader.exists(ROCK_TEX_PATH):
			_mtn_mat.set_shader_parameter("rock_tex", load(ROCK_TEX_PATH) as Texture2D)
		_mtn_mat.set_shader_parameter("uv_scale", Vector2(3.8, 3.8))
		_mtn_mat.set_shader_parameter("peak_height", 3.06)
		_mtn_mat.set_shader_parameter("snow_line_ratio", 0.78)
		_mtn_mat.set_shader_parameter("snow_col", Color(0.98, 0.96, 0.92))
		_mtn_mat.set_shader_parameter("snow_shadow_col", Color(0.46, 0.60, 0.82))
		_mtn_mat.set_shader_parameter("snow_sun_tint", Color(1.0, 0.88, 0.64))
		_mtn_mat.set_shader_parameter("wind_drift_strength", 0.45)
		_mtn_mat.set_shader_parameter("sparkle_strength", 0.52)
		_mtn_mat.set_shader_parameter("shadow_tint", Color(0.24, 0.20, 0.28))
		_mtn_mat.set_shader_parameter("band_soft", 0.055)
		if ResourceLoader.exists(OUTLINE_SHADER_PATH):
			var m_out := ShaderMaterial.new()
			m_out.shader = load(OUTLINE_SHADER_PATH) as Shader
			m_out.set_shader_parameter("thickness", 0.0085)
			m_out.set_shader_parameter("outline_color", Color(0.14, 0.09, 0.06, 1.0))
			_mtn_mat.next_pass = m_out

	var loaded_mtn: Node3D = null
	if ResourceLoader.exists(MOUNTAIN_GLB_PATH):
		var ps := load(MOUNTAIN_GLB_PATH) as PackedScene
		if ps != null:
			var inst := ps.instantiate()
			if inst is Node3D:
				loaded_mtn = inst as Node3D
	if loaded_mtn != null:
		_mtn_root = loaded_mtn
		if _mtn_mat != null:
			_apply_mat_rec(_mtn_root, _mtn_mat)
	else:
		_mtn_root = Node3D.new()
		var fb := MeshInstance3D.new()
		fb.mesh = _build_procedural_peak()
		if _mtn_mat != null:
			fb.material_override = _mtn_mat
		else:
			var sm := StandardMaterial3D.new()
			sm.albedo_color = Color(0.28, 0.24, 0.22)
			fb.material_override = sm
		_mtn_root.add_child(fb)
	_mtn_root.scale = Vector3.ONE * 0.60
	_mtn_root.position = Vector3(0.0, -2.60, 0.0)
	_vp.add_child(_mtn_root)

	# 3D Light Dusting Summit Snow Particles
	_snow_particles = GPUParticles3D.new()
	_snow_particles.amount = 24
	_snow_particles.lifetime = 3.0
	_snow_particles.emitting = false
	_snow_particles.position = Vector3(-0.2, 2.35, 0.55)
	var spm := ParticleProcessMaterial.new()
	spm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	spm.emission_box_extents = Vector3(3.4, 0.80, 1.2)
	spm.direction = Vector3(0.38, -0.75, 0.08)
	spm.spread = 28.0
	spm.initial_velocity_min = 0.24
	spm.initial_velocity_max = 0.52
	spm.gravity = Vector3(0.12, -0.28, 0.02)
	_snow_particles.process_material = spm
	var sqm := QuadMesh.new()
	sqm.size = Vector2(0.011, 0.011)
	var sq_mat := StandardMaterial3D.new()
	sq_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sq_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sq_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	sq_mat.albedo_color = Color(0.98, 0.97, 0.94, 0.34)
	sqm.material = sq_mat
	_snow_particles.draw_pass_1 = sqm
	_vp.add_child(_snow_particles)

	# Pure serene peak silhouette — no chamois or flying animals over Kriváň
	for _si in range(14):
		_snow_flakes.append({
			"x": _rng.randf(),
			"y": _rng.randf(),
			"spd": _rng.randf_range(0.04, 0.11),
			"sz": _rng.randf_range(1.6, 3.2),
			"ph": _rng.randf_range(0.0, TAU),
		})

	_fg_canvas = Control.new()
	_fg_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fg_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fg_canvas.draw.connect(_draw_foreground)
	add_child(_fg_canvas)

	_audio_player = AudioStreamPlayer.new()
	add_child(_audio_player)


func _build_tatra_chamois_trio() -> void:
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
	_time += minf(delta, 0.05)
	if _time >= DURATION:
		if loop_preview:
			_time = 0.0
		else:
			_finished = true
			stop_intro()
			intro_finished.emit()
			return
	_update_visuals()


func _update_visuals() -> void:
	var t := _time * 0.88
	var rise_p := clampf((t - 0.35) / 0.90, 0.0, 1.0)
	var rise_ease := clampf(ease(rise_p, 0.32), 0.0, 1.04)
	if rise_p > 0.75:
		rise_ease = 1.0 + sin(((rise_p - 0.75) / 0.25) * PI) * 0.032

	if is_instance_valid(_mtn_root):
		_mtn_root.position.y = lerpf(-2.90, -0.52, rise_ease)
		_mtn_root.rotation_degrees.y = sin(t * 0.42) * 3.5

	if is_instance_valid(_cam):
		var cd := clampf(t / 4.2, 0.0, 1.0)
		_cam.position = Vector3(sin(t * 0.35) * 0.18, lerpf(0.72, 0.80, cd), lerpf(8.45, 7.95, cd))
		_cam.look_at(Vector3(0.0, lerpf(1.06, 1.02, cd), 0.0), Vector3.UP)

	if _mtn_mat != null:
		var snow_cov := clampf((t - 0.80) / 1.35, 0.0, 1.0)
		_mtn_mat.set_shader_parameter("snow_line_ratio", lerpf(0.78, 0.29, ease(snow_cov, 0.54)))
		_mtn_mat.set_shader_parameter("snow_time", t)

	if is_instance_valid(_snow_particles):
		_snow_particles.emitting = (t >= 0.85 and t <= 4.10)

	# 3 Animated 3D Tatra Chamois Leaping Across Kriváň Ridge + Spindrift Trails
	_chamois_trails.clear()
	var can_unproject := (
		is_instance_valid(_cam)
		and is_instance_valid(_vp)
		and is_instance_valid(_vp_container)
		and _vp.size.x > 0
		and _vp.size.y > 0
	)
	var vp_to_canvas := (_vp_container.size / Vector2(_vp.size)) if can_unproject else Vector2.ONE

	for c_idx in range(_chamois_nodes.size()):
		var ch := _chamois_nodes[c_idx]
		if not is_instance_valid(ch):
			continue
		var ap: AnimationPlayer = _chamois_anims[c_idx] if c_idx < _chamois_anims.size() else null
		var g_start := 1.72 + float(c_idx) * 0.34
		var gp := (t - g_start) / 1.24
		if gp > 0.005 and gp < 0.995:
			if not ch.visible:
				ch.visible = true
				if is_instance_valid(ap) and ap.has_animation("LeapCycle"):
					ap.play("LeapCycle")
					ap.seek(fmod(float(c_idx) * 0.22, 1.1), true)
			var pos_now := _krivan_chamois_arc_pos(gp, c_idx)
			var pos_next := _krivan_chamois_arc_pos(minf(gp + 0.025, 1.0), c_idx)
			var vel := pos_next - pos_now
			ch.position = pos_now
			var pitch_deg := rad_to_deg(atan2(vel.y, maxf(0.001, vel.x)))
			ch.rotation_degrees = Vector3(sin(gp * PI * 2.0) * 4.5, -12.0 + float(c_idx) * 3.0, clampf(pitch_deg, -34.0, 34.0))

			if can_unproject:
				var edge_fade := clampf(sin(gp * PI) * 2.6, 0.0, 1.0)
				for tr_i in range(1, 7):
					var tp := clampf(gp - float(tr_i) * 0.024, 0.0, 1.0)
					var w_tr := _krivan_chamois_arc_pos(tp, c_idx) + Vector3(-0.14, 0.04, 0.0)
					if not _cam.is_position_behind(w_tr):
						_chamois_trails.append({
							"pos": _cam.unproject_position(w_tr) * vp_to_canvas,
							"step": tr_i,
							"alpha": edge_fade,
						})
		else:
			if ch.visible:
				ch.visible = false
				if is_instance_valid(ap):
					ap.stop()

	if is_instance_valid(_sky_canvas):
		_sky_canvas.queue_redraw()
	if is_instance_valid(_fg_canvas):
		_fg_canvas.queue_redraw()


func _draw_sky() -> void:
	if not is_instance_valid(_sky_canvas):
		return
	var sz := _sky_canvas.size
	if sz.x < 10.0 or sz.y < 10.0:
		sz = _sky_canvas.get_viewport_rect().size
	var rect := Rect2(Vector2.ZERO, sz)
	var cx := rect.size.x * 0.5
	var horizon_y := rect.size.y * 0.62
	var t := _time * 0.88
	var sun_rise := clampf((t - 0.05) / 0.85, 0.0, 1.0)
	var ease_rise := ease(sun_rise, 0.45)

	# 8-band alpine dawn atmospheric sky gradient (dusk zenith -> rose-violet mid -> golden apricot horizon)
	var zenith_c := Color(0.06, 0.06, 0.09).lerp(Color(0.32, 0.46, 0.68), ease_rise)
	var mid_c := Color(0.09, 0.08, 0.11).lerp(Color(0.84, 0.68, 0.62), ease_rise)
	var hor_c := Color(0.13, 0.10, 0.09).lerp(Color(0.98, 0.88, 0.74), ease_rise)
	var bands := 8
	for bi in range(bands):
		var u0 := float(bi) / float(bands)
		var u1 := float(bi + 1) / float(bands)
		var band_c := zenith_c.lerp(mid_c, minf(1.0, u0 * 1.6)) if u0 < 0.55 else mid_c.lerp(hor_c, (u0 - 0.55) / 0.45)
		_sky_canvas.draw_rect(Rect2(0.0, horizon_y * u0, rect.size.x, horizon_y * (u1 - u0) + 1.0), band_c)
	_sky_canvas.draw_rect(Rect2(0.0, horizon_y, rect.size.x, rect.size.y - horizon_y), hor_c)

	var sc := clampf(sz.y / 660.0, 0.55, 1.15)
	var sun_y := lerpf(horizon_y + 50.0 * sc, horizon_y - 220.0 * sc, ease(clampf(t / 1.15, 0.0, 1.0), 0.4))
	var sun_pos := Vector2(cx + 68.0 * sc, sun_y)
	var pulse := 1.0 + 0.035 * sin(t * 2.6)

	if sun_rise > 0.05:
		# 5 concentric soft atmospheric solar bloom halos
		var halo_radii := [285.0, 220.0, 165.0, 122.0, 96.0]
		var halo_alphas := [0.08, 0.14, 0.22, 0.34, 0.48]
		for hi in range(halo_radii.size()):
			var hc := Color(1.0, 0.62 + float(hi) * 0.07, 0.28 + float(hi) * 0.05, float(halo_alphas[hi]) * sun_rise)
			_sky_canvas.draw_circle(sun_pos, float(halo_radii[hi]) * sc * sun_rise * pulse, hc)

		# 32 alternating long/short tapered woodcut sunbeams slowly rotating
		for ri in range(32):
			var ra := float(ri) * (TAU / 32.0) + t * 0.055
			var is_major := (ri % 2 == 0)
			var r_in := (90.0 if is_major else 96.0) * sc * sun_rise
			var r_out := (420.0 if is_major else 245.0) * sc * sun_rise * (0.94 + 0.06 * sin(t * 2.1 + float(ri)))
			var dir_v := Vector2(cos(ra), sin(ra))
			var perp_v := Vector2(-dir_v.y, dir_v.x) * ((5.5 if is_major else 2.8) * sc)
			var poly := PackedVector2Array([
				sun_pos + dir_v * r_in - perp_v,
				sun_pos + dir_v * r_in + perp_v,
				sun_pos + dir_v * r_out + perp_v * 0.15,
				sun_pos + dir_v * r_out - perp_v * 0.15,
			])
			_sky_canvas.draw_colored_polygon(poly, Color(0.99, 0.80, 0.38, (0.20 if is_major else 0.12) * sun_rise))

		# 12 counter-rotating triangular corona flame spikes around the solar rim
		for si in range(12):
			var sa := float(si) * (TAU / 12.0) - t * 0.085
			var sv := Vector2(cos(sa), sin(sa))
			var spv := Vector2(-sv.y, sv.x) * (15.0 * sc * sun_rise)
			var sp_poly := PackedVector2Array([
				sun_pos + sv * (74.0 * sc * sun_rise) - spv,
				sun_pos + sv * (74.0 * sc * sun_rise) + spv,
				sun_pos + sv * (118.0 * sc * sun_rise * pulse),
			])
			_sky_canvas.draw_colored_polygon(sp_poly, Color(1.0, 0.72, 0.24, 0.56 * sun_rise))

		# Concentric engraved woodcut astrolabe/corona rings + 24 tick marks
		_sky_canvas.draw_arc(sun_pos, 108.0 * sc * sun_rise, 0.0, TAU, 72, Color(0.90, 0.58, 0.18, 0.38 * sun_rise), 1.6)
		_sky_canvas.draw_arc(sun_pos, 94.0 * sc * sun_rise, t * 0.25, t * 0.25 + TAU * 0.85, 64, Color(0.98, 0.82, 0.42, 0.48 * sun_rise), 2.0)
		for ti in range(24):
			var ta := float(ti) * (TAU / 24.0) - t * 0.04
			var tv := Vector2(cos(ta), sin(ta))
			_sky_canvas.draw_line(sun_pos + tv * (104.0 * sc * sun_rise), sun_pos + tv * (113.0 * sc * sun_rise), Color(0.92, 0.64, 0.24, 0.45 * sun_rise), 1.4)

	# 4-layer solar disc (amber corona rim -> deep gold -> warm sunlit photosphere -> ivory core)
	_sky_canvas.draw_circle(sun_pos, 82.0 * sc * sun_rise, Color(0.98, 0.66, 0.22, 0.90 * sun_rise))
	_sky_canvas.draw_circle(sun_pos, 72.0 * sc * sun_rise, Color(1.0, 0.82, 0.38, 0.94 * sun_rise))
	_sky_canvas.draw_circle(sun_pos, 56.0 * sc * sun_rise, Color(1.0, 0.91, 0.60, 0.96 * sun_rise))
	_sky_canvas.draw_circle(sun_pos, 34.0 * sc * sun_rise, Color(1.0, 0.97, 0.84, 0.92 * sun_rise))


func _draw_snowflake_star(canvas: Control, c: Vector2, r: float, ang: float, col: Color) -> void:
	for k in range(3):
		var a := ang + float(k) * (PI / 3.0)
		var d := Vector2(cos(a), sin(a)) * r
		canvas.draw_line(c - d, c + d, col, 1.35)
	canvas.draw_circle(c, r * 0.28, col)


func _draw_foreground() -> void:
	if not is_instance_valid(_fg_canvas):
		return
	var sz := _fg_canvas.size
	if sz.x < 10.0 or sz.y < 10.0:
		sz = _fg_canvas.get_viewport_rect().size
	var rect := Rect2(Vector2.ZERO, sz)
	var w := rect.size.x
	var h := rect.size.y
	var cx := w * 0.5
	var horizon_y := h * 0.62
	var sc := clampf(h / 660.0, 0.58, 1.15)
	var t := _time * 0.88

	var col_ground := Color(0.11, 0.09, 0.09).lerp(Color(0.89, 0.84, 0.76), ease(clampf((t - 0.05) / 0.85, 0.0, 1.0), 0.45))

	# Smooth 10-band feather gradient so SubViewport blends seamlessly with parchment ground (zero hard seam!)
	for bi in range(10):
		var frac := float(bi + 1) / 10.0
		var bh := 3.2
		var by := horizon_y - 32.0 + float(bi) * bh
		_fg_canvas.draw_rect(Rect2(0.0, by, w, bh + 0.5), Color(col_ground.r, col_ground.g, col_ground.b, frac * frac * 0.85))
	_fg_canvas.draw_rect(Rect2(0.0, horizon_y, w, h - horizon_y), col_ground)

	var line_prog := clampf((t - 0.32) / 0.75, 0.0, 1.0)
	_fg_canvas.draw_line(Vector2(cx - 440.0 * sc * ease(line_prog, 0.35), horizon_y), Vector2(cx + 440.0 * sc * ease(line_prog, 0.35), horizon_y), Color(0.16, 0.11, 0.08, 0.90), 2.8)

	# Golden & Snow Spindrift Puffs behind Leaping 3D Chamois hooves
	for tr in _chamois_trails:
		var tr_i: int = int(tr["step"])
		var edge_fade: float = float(tr["alpha"])
		var s_pos: Vector2 = tr["pos"]
		var p_col := Color(1.0, 0.98, 0.92, (0.50 - float(tr_i) * 0.07) * edge_fade) if (tr_i % 2 == 0) else Color(0.98, 0.80, 0.34, (0.54 - float(tr_i) * 0.08) * edge_fade)
		_fg_canvas.draw_circle(s_pos, maxf(1.2, 6.2 - float(tr_i) * 0.7), p_col)

	# Delicate 6-Point Crystal Snowflakes
	if t >= 0.95:
		var snow_fade := clampf((t - 0.95) / 0.6, 0.0, 1.0) * (1.0 if t < 3.9 else clampf(1.0 - (t - 3.9) / 0.7, 0.0, 1.0))
		for sf in _snow_flakes:
			var fx := fmod(float(sf["x"]) * w + t * 52.0 * float(sf["spd"]) * 8.0, w)
			var fy := fmod(float(sf["y"]) * h + t * 390.0 * float(sf["spd"]), h)
			var ang := float(sf["ph"]) + t * 1.4
			_draw_snowflake_star(_fg_canvas, Vector2(fx, fy), float(sf["sz"]), ang, Color(0.98, 0.97, 0.94, 0.32 * snow_fade))

	# Polished Universal Fujira Studios Brand Title Reveal
	var title_a := clampf((t - 1.35) / 0.55, 0.0, 1.0)
	if title_a > 0.01 and _font_disp != null:
		var f_sz := clampi(int(round(44.0 * sc)), 26, 48)
		var ty := minf(horizon_y + 72.0 * sc, h - 42.0)
		var title := "FUJIRA STUDIOS"
		_fg_canvas.draw_string(_font_disp, Vector2(cx - 280.0, ty + 2.0), title, HORIZONTAL_ALIGNMENT_CENTER, 560, f_sz, Color(0.98, 0.94, 0.86, 0.72 * title_a))
		_fg_canvas.draw_string(_font_disp, Vector2(cx - 280.0, ty), title, HORIZONTAL_ALIGNMENT_CENTER, 560, f_sz, Color(0.11, 0.08, 0.06, title_a))
		var line_w := 196.0 * sc * ease(title_a, 0.4)
		_fg_canvas.draw_line(Vector2(cx - line_w, ty + 16.0 * sc), Vector2(cx + line_w, ty + 16.0 * sc), Color(0.56, 0.36, 0.14, 0.88 * title_a), 2.2)
		# Ornate center diamond clasp on rule
		var dc := Vector2(cx, ty + 16.0 * sc)
		_fg_canvas.draw_colored_polygon(PackedVector2Array([dc + Vector2(0, -5), dc + Vector2(6, 0), dc + Vector2(0, 5), dc + Vector2(-6, 0)]), Color(0.76, 0.54, 0.18, 0.95 * title_a))

	# Clean Entrance & Exit Fade Curtain
	if t < 0.28:
		_fg_canvas.draw_rect(rect, Color(0.03, 0.025, 0.02, 1.0 - t / 0.28))
	elif t > 4.05:
		_fg_canvas.draw_rect(rect, Color(0.03, 0.025, 0.02, clampf((t - 4.05) / 0.60, 0.0, 1.0)))
