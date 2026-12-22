class_name GlobeTravelTransition
extends Control
## LIALO World Overhaul — Cinematic Orbital-to-Ground Travel & Weather Transition.
## Orchestrates smooth camera alignment from current globe pose, orbital dive,
## feathered woodcut storm-cloud pass, threaded Tier 2 batch completion gating,
## and atmospheric reveal between GlobalWorldGlobe3D and regional 3D maps
## while respecting Reduced Motion accessibility and clean failure/cancel recovery.

enum TravelState {
	IDLE,
	ALIGN,
	DIVE,
	CLOUD_PASS,
	REVEAL,
	SETTLED,
	CANCELLED,
}

signal state_changed(new_state: int)
signal cloud_peak_reached(era_id: String)
signal transition_completed(era_id: String)
signal transition_cancelled(era_id: String)
signal transition_failed(era_id: String, reason: String)

const CLOUD_TEX_PATH := "res://assets/map/woodcut_storm_cloud.png"
const CLOUD_PASS_SHADER_PATH := "res://shaders/travel_cloud_pass.gdshader"

const ERA_WASH_COLORS := {
	"pravek_ua": Color(0.16, 0.19, 0.22, 0.96),  ## Upper Paleolithic steppe dusk
	"antika": Color(0.24, 0.18, 0.11, 0.96),     ## Warm desert twilight umber
	"rim": Color(0.22, 0.17, 0.10, 0.96),        ## Mediterranean bronze dusk
	"stredovek": Color(0.14, 0.15, 0.18, 0.96),  ## Silver valley storm mist
	"objavy": Color(0.09, 0.18, 0.22, 0.96),     ## Caribbean squall teal
	"prohibicia": Color(0.10, 0.09, 0.14, 0.97), ## Smoky 1929 night rain
}

const ERA_TITLES := {
	"pravek_ua": ["Prehistoric Ukraine", "Pravěk • Ukrajina"],
	"antika": ["Ancient Egypt", "Starověký Egypt"],
	"rim": ["Imperial Rome", "Římské impérium"],
	"stredovek": ["Medieval Bohemia", "Středověké Čechy"],
	"objavy": ["Age of Exploration", "Věk zámořských objevů"],
	"prohibicia": ["1929 Chicago", "Chicago 1929"],
}

const NORMAL_DURATIONS := {
	TravelState.ALIGN: 0.34,
	TravelState.DIVE: 0.44,
	TravelState.CLOUD_PASS: 0.24,
	TravelState.REVEAL: 0.34,
}

## Reduced Motion fast path: total <= 0.35s when resources are already cached
const REDUCED_DURATIONS := {
	TravelState.ALIGN: 0.06,
	TravelState.DIVE: 0.08,
	TravelState.CLOUD_PASS: 0.08,
	TravelState.REVEAL: 0.08,
}

var _state: int = TravelState.IDLE
var _era_id: String = ""
var _lang: String = ""
var _globe_ref: Node = null
var _resource_mgr: WorldResourceManager = null
var _batch_id: String = ""

var _phase_elapsed: float = 0.0
var _total_elapsed: float = 0.0
var _reduced_motion_active: bool = false
var _cloud_peak_emitted: bool = false
var _camera_override_active: bool = false
var _load_progress: float = 1.0
var _critical_failed: bool = false
var _timed_out: bool = false
var _last_fail_reason: String = ""
var _start_cam_pos: Vector3 = Vector3(0.0, 7.5, 48.0)
var _start_look_target: Vector3 = Vector3.ZERO

var _wash_rect: ColorRect = null
var _cloud_shader_mat: ShaderMaterial = null
var _hud_panel: PanelContainer = null
var _title_label: Label = null
var _status_label: Label = null
var _progress_bar: ProgressBar = null
var _ui_built: bool = false
var _peak_hold_frames: int = 0
const ALIGN_END_DIST_MULT: float = 1.48
const ALIGN_END_Y_MULT: float = 0.05
const ALIGN_END_LOOK_MULT: float = 0.28
const DIVE_END_DIST_MULT: float = 1.24
const DIVE_END_Y_MULT: float = 0.015
const DIVE_END_LOOK_MULT: float = 0.36

var _spinner: Control = null
var _spinner_angle: float = 0.0
var _staged_steps: Array[Dictionary] = []
var _staged_step_idx: int = 0
var _staged_steps_ready: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 120
	visible = false
	_ensure_ui()
	resized.connect(func() -> void:
		if is_instance_valid(_spinner):
			_spinner.queue_redraw()
	)


func _process(delta: float) -> void:
	if _state != TravelState.IDLE and _state != TravelState.SETTLED and _state != TravelState.CANCELLED:
		step_transition(delta)


func _unhandled_input(event: InputEvent) -> void:
	if _state == TravelState.ALIGN or _state == TravelState.DIVE or _state == TravelState.CLOUD_PASS:
		if event is InputEventKey and event.pressed and not event.echo:
			if event.keycode == KEY_ESCAPE or event.is_action_pressed("ui_cancel"):
				cancel_transition()
				get_viewport().set_input_as_handled()


func get_state() -> int:
	return _state


func is_active() -> bool:
	return _state != TravelState.IDLE and _state != TravelState.SETTLED and _state != TravelState.CANCELLED


func get_active_era_id() -> String:
	return _era_id


func get_total_elapsed() -> float:
	return _total_elapsed


func get_last_fail_reason() -> String:
	return _last_fail_reason


func set_staged_activation_steps(steps: Array) -> void:
	_staged_steps.clear()
	_staged_step_idx = 0
	for s_v in steps:
		if s_v is Dictionary:
			_staged_steps.append(s_v as Dictionary)
		elif s_v is Callable:
			_staged_steps.append({"phase": "", "callable": s_v})
	_staged_steps_ready = not _staged_steps.is_empty()


func start_travel(era_id: String, globe_ref: Node = null, lang: String = "", resource_mgr: WorldResourceManager = null, batch_id: String = "") -> void:
	_ensure_ui()
	if is_active():
		cancel_transition()

	_era_id = era_id.strip_edges().to_lower()
	_globe_ref = globe_ref
	_lang = lang
	_resource_mgr = resource_mgr if resource_mgr != null else WorldResourceManager.shared()
	_batch_id = batch_id
	_reduced_motion_active = UiMotion.is_reduced_motion()
	_phase_elapsed = 0.0
	_total_elapsed = 0.0
	_cloud_peak_emitted = false
	_peak_hold_frames = 0
	_load_progress = 0.0
	_critical_failed = false
	_timed_out = false
	_last_fail_reason = ""
	_staged_steps.clear()
	_staged_step_idx = 0
	_staged_steps_ready = false

	# Capture exact current globe camera pose so ALIGN begins with zero discontinuity
	_start_cam_pos = Vector3(0.0, 7.5, 48.0)
	_start_look_target = Vector3.ZERO
	if is_instance_valid(_globe_ref):
		if _globe_ref.has_method("get_camera_pose"):
			var pose: Variant = _globe_ref.call("get_camera_pose")
			if pose is Dictionary:
				var p_v: Variant = (pose as Dictionary).get("pos", _start_cam_pos)
				var l_v: Variant = (pose as Dictionary).get("look_target", _start_look_target)
				if p_v is Vector3 and (p_v as Vector3).length_squared() > 0.1:
					_start_cam_pos = p_v
				if l_v is Vector3:
					_start_look_target = l_v
		if _globe_ref.has_method("focus_era"):
			_globe_ref.call("focus_era", _era_id)

	_apply_era_styling(_era_id)
	_update_localized_labels()
	_reset_overlay_transforms()
	visible = true
	move_to_front()
	mouse_filter = Control.MOUSE_FILTER_STOP
	modulate.a = 1.0
	if is_instance_valid(_progress_bar):
		_progress_bar.value = 0.0

	_set_state(TravelState.ALIGN)
	_drive_globe_camera_align(0.0)
	_update_visuals(0.0)


func step_transition(delta: float) -> void:
	if not is_active():
		return

	# Clamp frame spikes (heavy region build under full cloud cover must not skip REVEAL)
	var dt := clampf(delta, 0.0, 0.05)
	_phase_elapsed += dt
	_total_elapsed += dt

	var dur := _get_phase_duration(_state)
	var t := clampf(_phase_elapsed / maxf(0.001, dur), 0.0, 1.0)

	match _state:
		TravelState.ALIGN:
			_poll_loading_progress()
			if _critical_failed or _timed_out:
				_abort_failed()
				return
			_drive_globe_camera_align(t)
			_update_visuals(t * 0.12)
			if _phase_elapsed >= dur:
				_phase_elapsed = 0.0
				_set_state(TravelState.DIVE)

		TravelState.DIVE:
			_poll_loading_progress()
			if _critical_failed or _timed_out:
				_abort_failed()
				return
			if not _reduced_motion_active:
				_drive_globe_camera_dive(t)
			_update_visuals(0.12 + t * 0.78)
			if _phase_elapsed >= dur:
				_phase_elapsed = 0.0
				_set_state(TravelState.CLOUD_PASS)
				if is_instance_valid(_status_label):
					_status_label.text = LialoI18n.tr_text("Loading regional environment...", "Načítám regionální prostředí...", _lang)

		TravelState.CLOUD_PASS:
			# Fully opaque cloud cover + spinner BEFORE the heavy synchronous region build runs
			_update_visuals(1.0)
			var pending := _poll_loading_progress()
			if _critical_failed or _timed_out:
				_abort_failed()
				return
			# Never enter region while critical assets are still pending (even under Reduced Motion)
			var ready_to_reveal := (_phase_elapsed >= dur) and (pending == 0)
			if ready_to_reveal:
				_peak_hold_frames += 1
				if _peak_hold_frames < (1 if _reduced_motion_active else 4):
					return  # let fully-covered frames reach the screen first
				if not _cloud_peak_emitted:
					_cloud_peak_emitted = true
					cloud_peak_reached.emit(_era_id)
				# If staged activation steps were registered (either before travel or inside cloud_peak_reached),
				# execute one step per frame while keeping _spinner spinning continuously until REVEAL.
				if _staged_steps_ready and _staged_step_idx < _staged_steps.size():
					var step: Dictionary = _staged_steps[_staged_step_idx]
					var phase_txt := String(step.get("phase", ""))
					if phase_txt != "" and is_instance_valid(_status_label):
						_status_label.text = phase_txt
					var cb: Variant = step.get("callable", Callable())
					if cb is Callable and (cb as Callable).is_valid():
						(cb as Callable).call()
					_staged_step_idx += 1
					if is_instance_valid(_progress_bar):
						var frac := float(_staged_step_idx) / float(maxi(1, _staged_steps.size()))
						_progress_bar.value = clampf(frac * 100.0, 0.0, 100.0)
					if _staged_step_idx < _staged_steps.size():
						return
				_release_globe_camera_override()
				_phase_elapsed = 0.0
				if is_instance_valid(_status_label):
					_status_label.text = LialoI18n.tr_text("Finalizing scene...", "Dokončuji scénu...", _lang)
				_set_state(TravelState.REVEAL)

		TravelState.REVEAL:
			_update_visuals(1.0 - t)
			if _phase_elapsed >= dur:
				_phase_elapsed = 0.0
				_finish_settled()


func _poll_loading_progress() -> int:
	var pending := 0
	if _resource_mgr != null:
		if _batch_id != "":
			var st := _resource_mgr.get_batch_status(_batch_id)
			_load_progress = float(st.get("progress", 1.0))
			pending = int(st.get("pending", 0))
			_critical_failed = bool(st.get("critical_failed", false))
			_timed_out = bool(st.get("timed_out", false))
			if _critical_failed:
				_last_fail_reason = "critical_resource_failed"
			elif _timed_out:
				_last_fail_reason = "load_timeout"
		else:
			var poll := _resource_mgr.poll_threaded_loads(3, 5.0)
			_load_progress = float(poll.get("progress", 1.0))
			pending = int(poll.get("pending", 0))
	else:
		_load_progress = 1.0
	if is_instance_valid(_progress_bar):
		_progress_bar.value = _load_progress * 100.0
	return pending


func _abort_failed() -> void:
	var failed_era := _era_id
	var raw_reason := _last_fail_reason if _last_fail_reason != "" else "load_failed"
	var localized_reason := _localize_fail_reason(raw_reason)
	cancel_transition()
	_last_fail_reason = localized_reason
	transition_failed.emit(failed_era, localized_reason)


func _localize_fail_reason(code: String) -> String:
	match code:
		"critical_resource_failed":
			return LialoI18n.tr_text("Required regional assets failed to load.", "Nepodařilo se načíst povinné soubory regionu.", _lang)
		"load_timeout":
			return LialoI18n.tr_text("Regional loading timed out.", "Načítání regionu vypršelo.", _lang)
		_:
			return LialoI18n.tr_text("Unable to enter this region right now.", "Do tohoto regionu se momentálně nelze přenést.", _lang)


func cancel_transition() -> void:
	var was_active := is_active()
	var prev_era := _era_id
	if _resource_mgr != null and _batch_id != "":
		_resource_mgr.cancel_batch(_batch_id)
	_release_globe_camera_override()
	_reset_overlay_transforms()
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_phase_elapsed = 0.0
	_cloud_peak_emitted = false
	_batch_id = ""
	_staged_steps.clear()
	_staged_step_idx = 0
	_staged_steps_ready = false

	if was_active:
		_set_state(TravelState.CANCELLED)
		transition_cancelled.emit(prev_era)

	_era_id = ""
	_globe_ref = null
	_set_state(TravelState.IDLE)


func _finish_settled() -> void:
	_release_globe_camera_override()
	_reset_overlay_transforms()
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_batch_id = ""
	_staged_steps.clear()
	_staged_step_idx = 0
	_staged_steps_ready = false
	_set_state(TravelState.SETTLED)
	transition_completed.emit(_era_id)


func _set_state(new_state: int) -> void:
	if _state == new_state:
		return
	_state = new_state
	state_changed.emit(_state)


func _get_phase_duration(st: int) -> float:
	if _reduced_motion_active:
		return float(REDUCED_DURATIONS.get(st, 0.08))
	return float(NORMAL_DURATIONS.get(st, 0.30))


func _get_dest_world_pos() -> Vector3:
	if is_instance_valid(_globe_ref) and _globe_ref.has_method("get_destination_world_pos"):
		var p: Variant = _globe_ref.call("get_destination_world_pos", _era_id)
		if p is Vector3 and (p as Vector3).length_squared() > 0.01:
			return p
	return Vector3(0.0, 0.0, 27.0)


func _reset_overlay_transforms() -> void:
	scale = Vector2.ONE
	rotation = 0.0
	position = Vector2.ZERO
	_spinner_angle = 0.0
	if is_instance_valid(_spinner):
		_spinner.rotation = 0.0
		_spinner.scale = Vector2.ONE
		_spinner.queue_redraw()
	if is_instance_valid(_hud_panel):
		_hud_panel.rotation = 0.0
		_hud_panel.scale = Vector2.ONE


func _drive_globe_camera_align(t: float) -> void:
	if not is_instance_valid(_globe_ref) or not _globe_ref.has_method("set_travel_camera_override"):
		return
	var s := smoothstep(0.0, 1.0, clampf(t, 0.0, 1.0))
	var dest_pos := _get_dest_world_pos()
	var globe_r := maxf(2.0, dest_pos.length())
	var dir := dest_pos.normalized()
	var aligned_pos := dir * (globe_r * ALIGN_END_DIST_MULT) + Vector3(0.0, globe_r * ALIGN_END_Y_MULT, 0.0)
	var aligned_look := dest_pos * ALIGN_END_LOOK_MULT

	var start_dir := _start_cam_pos.normalized()
	var end_dir := aligned_pos.normalized()
	var cur_dir := start_dir.slerp(end_dir, s) if start_dir.dot(end_dir) > -0.99 else start_dir.lerp(end_dir, s).normalized()
	var cur_len := lerpf(_start_cam_pos.length(), aligned_pos.length(), s)
	var cam_pos := cur_dir * cur_len
	var look_target := _start_look_target.lerp(aligned_look, s)
	_globe_ref.call("set_travel_camera_override", true, cam_pos, look_target)
	_camera_override_active = true


func _drive_globe_camera_dive(t: float) -> void:
	if not is_instance_valid(_globe_ref) or not _globe_ref.has_method("set_travel_camera_override"):
		return
	var u := clampf(t, 0.0, 1.0)
	var ease_in := u * u * (2.0 - u)
	var dest_pos := _get_dest_world_pos()
	var globe_r := maxf(2.0, dest_pos.length())
	var dir := dest_pos.normalized()
	var aligned_pos := dir * (globe_r * ALIGN_END_DIST_MULT) + Vector3(0.0, globe_r * ALIGN_END_Y_MULT, 0.0)
	var dive_end_pos := dir * (globe_r * DIVE_END_DIST_MULT) + Vector3(0.0, globe_r * DIVE_END_Y_MULT, 0.0)
	var cam_pos := aligned_pos.lerp(dive_end_pos, ease_in)
	var look_target := (dest_pos * ALIGN_END_LOOK_MULT).lerp(dest_pos * DIVE_END_LOOK_MULT, ease_in)
	_globe_ref.call("set_travel_camera_override", true, cam_pos, look_target)
	_camera_override_active = true


func _release_globe_camera_override() -> void:
	if _camera_override_active and is_instance_valid(_globe_ref):
		if _globe_ref.has_method("set_travel_camera_override"):
			_globe_ref.call("set_travel_camera_override", false, Vector3.ZERO, Vector3.ZERO)
	_camera_override_active = false


func _ensure_ui() -> void:
	if _ui_built:
		return
	_ui_built = true

	_wash_rect = ColorRect.new()
	_wash_rect.name = "EraAtmosphericWash"
	_wash_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_wash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wash_rect.color = Color(0.10, 0.08, 0.06, 0.0)
	if ResourceLoader.exists(CLOUD_PASS_SHADER_PATH):
		var sh := ResourceLoader.load(CLOUD_PASS_SHADER_PATH) as Shader
		if sh != null:
			_cloud_shader_mat = ShaderMaterial.new()
			_cloud_shader_mat.shader = sh
			_wash_rect.material = _cloud_shader_mat
	add_child(_wash_rect)

	_hud_panel = PanelContainer.new()
	_hud_panel.name = "TravelProgressPanel"
	_hud_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_panel.anchor_left = 0.5
	_hud_panel.anchor_right = 0.5
	_hud_panel.anchor_top = 0.80
	_hud_panel.anchor_bottom = 0.80
	_hud_panel.offset_left = -230.0
	_hud_panel.offset_right = 230.0
	_hud_panel.offset_top = -52.0
	_hud_panel.offset_bottom = 52.0
	LialoTheme.apply_panel(_hud_panel, LialoTheme.BG_SLATE, LialoTheme.BORDER_SILVER, 1, LialoTheme.RADIUS_PANEL, 16, 12)
	add_child(_hud_panel)

	var vbox := VBoxContainer.new()
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_theme_constant_override("separation", 6)
	_hud_panel.add_child(vbox)

	_title_label = Label.new()
	_title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	LialoTheme.apply_label(_title_label, 18, LialoTheme.TEXT_IVORY, true, 2)
	vbox.add_child(_title_label)

	_status_label = Label.new()
	_status_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	LialoTheme.apply_label(_status_label, 13, LialoTheme.TEXT_SLATE_MUTED, false, 1)
	vbox.add_child(_status_label)

	_progress_bar = ProgressBar.new()
	_progress_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_progress_bar.min_value = 0.0
	_progress_bar.max_value = 100.0
	_progress_bar.value = 0.0
	_progress_bar.show_percentage = false
	_progress_bar.custom_minimum_size = Vector2(0, 8)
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
	vbox.add_child(_progress_bar)

	# Basic rotating loading spinner shown while clouds fully cover the screen
	_spinner = Control.new()
	_spinner.name = "TravelSpinner"
	_spinner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_spinner.anchor_left = 0.5
	_spinner.anchor_right = 0.5
	_spinner.anchor_top = 0.5
	_spinner.anchor_bottom = 0.5
	_spinner.offset_left = -36.0
	_spinner.offset_right = 36.0
	_spinner.offset_top = -36.0
	_spinner.offset_bottom = 36.0
	_spinner.pivot_offset = Vector2(36.0, 36.0)
	_spinner.modulate.a = 0.0
	_spinner.draw.connect(func() -> void:
		var c := _spinner.size * 0.5
		if c.x < 4.0 or c.y < 4.0:
			c = Vector2(36.0, 36.0)
		_spinner.draw_arc(c, 26.0, 0.0, TAU, 48, Color(0.12, 0.09, 0.06, 0.35), 6.0, true)
		_spinner.draw_arc(c, 26.0, _spinner_angle, _spinner_angle + TAU * 0.28, 24, LialoTheme.BORDER_GOLD, 6.0, true)
	)
	add_child(_spinner)


func _apply_era_styling(era_id: String) -> void:
	var wash: Color = ERA_WASH_COLORS.get(era_id, Color(0.20, 0.16, 0.12, 0.94))
	if is_instance_valid(_wash_rect):
		_wash_rect.color = Color(wash.r, wash.g, wash.b, 0.0)
	var cloud_tint := wash.lerp(LialoTheme.BG_PARCHMENT, 0.72)
	if _cloud_shader_mat != null:
		_cloud_shader_mat.set_shader_parameter("wash_color", Color(wash.r, wash.g, wash.b, 1.0))
		_cloud_shader_mat.set_shader_parameter("cloud_color", Color(cloud_tint.r, cloud_tint.g, cloud_tint.b, 1.0))
		_cloud_shader_mat.set_shader_parameter("density", 0.0)


func _update_localized_labels() -> void:
	var pair: Array = ERA_TITLES.get(_era_id, [_era_id.capitalize(), _era_id.capitalize()])
	if is_instance_valid(_title_label):
		_title_label.text = LialoI18n.tr_text(String(pair[0]), String(pair[1]), _lang)
	if is_instance_valid(_status_label):
		_status_label.text = LialoI18n.tr_text("Preparing destination...", "Připravuji destinaci...", _lang)


func _update_visuals(density: float) -> void:
	var d := clampf(density, 0.0, 1.0)
	var wash_base: Color = ERA_WASH_COLORS.get(_era_id, Color(0.20, 0.16, 0.12, 0.94))
	if is_instance_valid(_wash_rect):
		_wash_rect.color.a = wash_base.a * smoothstep(0.0, 0.92, d)
	if _cloud_shader_mat != null:
		_cloud_shader_mat.set_shader_parameter("density", d)
		_cloud_shader_mat.set_shader_parameter("time_sec", 0.0 if _reduced_motion_active else _total_elapsed)

	if is_instance_valid(_hud_panel):
		_hud_panel.modulate.a = clampf(d * 3.0 + 0.35, 0.0, 1.0)
	if is_instance_valid(_spinner):
		var spin_a := clampf((d - 0.80) * 5.0, 0.0, 1.0)
		_spinner.modulate.a = spin_a
		_spinner.rotation = 0.0
		_spinner.scale = Vector2.ONE
		_spinner_angle = 0.0 if _reduced_motion_active else fmod(_total_elapsed * 4.5, TAU)
		if spin_a > 0.005:
			_spinner.queue_redraw()
