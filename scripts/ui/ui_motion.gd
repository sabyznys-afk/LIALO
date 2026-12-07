class_name UiMotion
extends RefCounted
## Unified UI, Campaign & Card Combat Animation Language for LIALO v0.5.0 Phase 5.
## Centralizes easing, duration hierarchy, pace scaling, 3D card staging/hop feel,
## and universal Reduced Motion accessibility compliance across Lobby, Campaign, and Battle.

const DUR_MICRO := 0.11
const DUR_STAGE := 0.13
const DUR_PANEL_CLOSE := 0.15
const DUR_CARD := 0.16
const DUR_SLAM := 0.17
const DUR_TAB := 0.18
const DUR_DRAW := 0.20
const DUR_PANEL_OPEN := 0.22
const DUR_CALLOUT := 0.26
const DUR_REACTION := 0.28
const DUR_VICTORY := 0.36

static var _reduced_motion_enabled: bool = false
static var _reduced_motion_listeners: Array[Callable] = []


static func register_reduced_motion_listener(cb: Callable) -> void:
	if not cb.is_valid():
		return
	for existing in _reduced_motion_listeners:
		if existing == cb:
			return
	_reduced_motion_listeners.append(cb)


static func unregister_reduced_motion_listener(cb: Callable) -> void:
	for i in range(_reduced_motion_listeners.size() - 1, -1, -1):
		if _reduced_motion_listeners[i] == cb or not _reduced_motion_listeners[i].is_valid():
			_reduced_motion_listeners.remove_at(i)


static func clear_reduced_motion_listeners() -> void:
	_reduced_motion_listeners.clear()


static func set_reduced_motion(enabled: bool) -> void:
	var changed := (_reduced_motion_enabled != enabled)
	_reduced_motion_enabled = enabled
	for i in range(_reduced_motion_listeners.size() - 1, -1, -1):
		if not _reduced_motion_listeners[i].is_valid():
			_reduced_motion_listeners.remove_at(i)
	if changed:
		var snapshot := _reduced_motion_listeners.duplicate()
		for cb in snapshot:
			if cb.is_valid():
				cb.call(enabled)


static func is_reduced_motion() -> bool:
	return _reduced_motion_enabled


## Returns 0.0 when Reduced Motion is active, 1.0 otherwise.
static func motion_scale() -> float:
	return 0.0 if _reduced_motion_enabled else 1.0


## Scales non-blocking UI/combat durations consistently with player pace preference ("relaxed", "normal", "fast").
static func pace_duration(base_sec: float, game_pace: String = "normal") -> float:
	var mult := 1.0
	match game_pace.to_lower():
		"fast":
			mult = 0.72
		"relaxed":
			mult = 1.18
		_:
			mult = 1.0
	return maxf(0.04, base_sec * mult)


static func attach_hover_lift(ctrl: Control, hover_scale: float = 1.035) -> void:
	if not is_instance_valid(ctrl) or ctrl.has_meta("_ui_motion_hover_bound"):
		return
	ctrl.set_meta("_ui_motion_hover_bound", true)
	ctrl.mouse_entered.connect(func() -> void:
		if not is_instance_valid(ctrl):
			return
		ctrl.pivot_offset = ctrl.size * 0.5
		if _reduced_motion_enabled:
			ctrl.modulate = Color(1.06, 1.04, 1.0, ctrl.modulate.a)
			return
		var tw := ctrl.create_tween()
		tw.tween_property(ctrl, "scale", Vector2(hover_scale, hover_scale), DUR_MICRO).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	)
	ctrl.mouse_exited.connect(func() -> void:
		if not is_instance_valid(ctrl):
			return
		ctrl.pivot_offset = ctrl.size * 0.5
		if _reduced_motion_enabled:
			ctrl.scale = Vector2.ONE
			ctrl.modulate = Color(1.0, 1.0, 1.0, ctrl.modulate.a)
			return
		var tw := ctrl.create_tween()
		tw.tween_property(ctrl, "scale", Vector2.ONE, DUR_MICRO + 0.02).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	)


static func attach_card_tilt_hover(card_ctrl: Control, tilt_rad: float = 0.032, lift_px: float = 6.0, hover_scale: float = 1.10) -> void:
	if not is_instance_valid(card_ctrl) or card_ctrl.has_meta("_ui_motion_card_bound"):
		return
	card_ctrl.set_meta("_ui_motion_card_bound", true)
	var base_z := card_ctrl.z_index
	card_ctrl.mouse_entered.connect(func() -> void:
		if not is_instance_valid(card_ctrl):
			return
		card_ctrl.pivot_offset = card_ctrl.size * 0.5
		card_ctrl.z_index = base_z + 12
		if _reduced_motion_enabled:
			card_ctrl.modulate = Color(1.08, 1.05, 1.0, card_ctrl.modulate.a)
			return
		var dir := -1.0 if int(card_ctrl.position.x) % 2 == 0 else 1.0
		var tw := card_ctrl.create_tween().set_parallel(true)
		tw.tween_property(card_ctrl, "scale", Vector2(hover_scale, hover_scale), DUR_CARD).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(card_ctrl, "rotation", dir * tilt_rad, DUR_CARD).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(card_ctrl, "pivot_offset:y", card_ctrl.size.y * 0.5 + lift_px, DUR_CARD).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	)
	card_ctrl.mouse_exited.connect(func() -> void:
		if not is_instance_valid(card_ctrl):
			return
		card_ctrl.z_index = base_z
		if _reduced_motion_enabled:
			card_ctrl.scale = Vector2.ONE
			card_ctrl.rotation = 0.0
			card_ctrl.modulate = Color(1.0, 1.0, 1.0, card_ctrl.modulate.a)
			return
		var tw := card_ctrl.create_tween().set_parallel(true)
		tw.tween_property(card_ctrl, "scale", Vector2.ONE, DUR_CARD + 0.02).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(card_ctrl, "rotation", 0.0, DUR_CARD + 0.02).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(card_ctrl, "pivot_offset:y", card_ctrl.size.y * 0.5, DUR_CARD + 0.02).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	)


static func pop_feedback(ctrl: Control, peak_scale: float = 1.08) -> void:
	if not is_instance_valid(ctrl):
		return
	ctrl.pivot_offset = ctrl.size * 0.5
	if _reduced_motion_enabled:
		ctrl.scale = Vector2.ONE
		return
	var tw := ctrl.create_tween()
	tw.tween_property(ctrl, "scale", Vector2(peak_scale, peak_scale), 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(ctrl, "scale", Vector2.ONE, DUR_CARD).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Highlight/callout feedback that pops scale gently in normal mode and uses warm luminance highlight in Reduced Motion.
static func pulse_callout(ctrl: Control, accent: Color = Color(1.10, 1.06, 0.96, 1.0), peak_scale: float = 1.06) -> void:
	if not is_instance_valid(ctrl):
		return
	ctrl.pivot_offset = ctrl.size * 0.5
	if _reduced_motion_enabled:
		ctrl.scale = Vector2.ONE
		var tw_rm := ctrl.create_tween()
		tw_rm.tween_property(ctrl, "modulate", Color(accent.r, accent.g, accent.b, ctrl.modulate.a), DUR_MICRO)
		tw_rm.tween_property(ctrl, "modulate", Color(1.0, 1.0, 1.0, ctrl.modulate.a), DUR_CALLOUT)
		return
	var tw := ctrl.create_tween()
	tw.tween_property(ctrl, "scale", Vector2(peak_scale, peak_scale), DUR_MICRO).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(ctrl, "scale", Vector2.ONE, DUR_CALLOUT * 0.65).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Tactile 3D card stage/unstage snap in player hand (combo readiness cue with Reduced Motion parity).
static func stage_card_3d_feedback(card_node: Node3D, staged: bool, base_scale: Vector3 = Vector3.ONE) -> void:
	if not is_instance_valid(card_node):
		return
	var target_s := base_scale * (1.065 if staged else 1.0)
	if _reduced_motion_enabled:
		card_node.scale = target_s
		return
	var peak_s := base_scale * (1.13 if staged else 0.96)
	var tw := card_node.create_tween()
	tw.tween_property(card_node, "scale", peak_s, DUR_MICRO * 0.65).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(card_node, "scale", target_s, DUR_STAGE).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Tactile 3D scored-card table hop during combo resolution (zero disorienting wiggle when Reduced Motion is active).
static func hop_card_3d(card_node: Node3D, wiggle_sign: float = 1.0, big: bool = false) -> void:
	if not is_instance_valid(card_node):
		return
	if _reduced_motion_enabled:
		card_node.scale = Vector3(1.06, 1.06, 1.06)
		return
	var orig_y := card_node.position.y
	var orig_rz := card_node.rotation_degrees.z
	var peak_s := Vector3(1.26, 1.26, 1.26) if big else Vector3(1.18, 1.18, 1.18)
	var tw := card_node.create_tween()
	tw.set_parallel(true)
	tw.tween_property(card_node, "position:y", orig_y + (0.095 if big else 0.055), 0.075).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(card_node, "scale", peak_s, 0.075).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(card_node, "rotation_degrees:z", orig_rz + wiggle_sign * (11.0 if big else 7.0), 0.075)
	tw.chain().set_parallel(true)
	tw.tween_property(card_node, "position:y", orig_y, DUR_SLAM).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(card_node, "scale", Vector3(1.06, 1.06, 1.06), DUR_SLAM)
	tw.tween_property(card_node, "rotation_degrees:z", orig_rz, DUR_SLAM)


static func flip_card(ctrl: Control) -> void:
	if not is_instance_valid(ctrl):
		return
	ctrl.pivot_offset = ctrl.size * 0.5
	if _reduced_motion_enabled:
		ctrl.scale = Vector2.ONE
		return
	var tw := ctrl.create_tween()
	tw.tween_property(ctrl, "scale:x", 0.08, DUR_MICRO).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(ctrl, "scale:x", 1.0, DUR_PANEL_CLOSE).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


static func open_panel(ctrl: CanvasItem, scale_node: Control = null) -> void:
	if not is_instance_valid(ctrl):
		return
	var target_s := scale_node if is_instance_valid(scale_node) else (ctrl as Control)
	ctrl.visible = true
	if _reduced_motion_enabled:
		ctrl.modulate.a = 1.0
		if target_s != null:
			target_s.scale = Vector2.ONE
		return
	ctrl.modulate.a = 0.0
	var tw := ctrl.create_tween().set_parallel(true)
	tw.tween_property(ctrl, "modulate:a", 1.0, DUR_PANEL_OPEN).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if target_s != null:
		target_s.pivot_offset = target_s.size * 0.5
		target_s.scale = Vector2(0.95, 0.95)
		tw.tween_property(target_s, "scale", Vector2.ONE, DUR_PANEL_OPEN).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


static func close_panel(ctrl: CanvasItem, scale_node: Control = null, on_closed: Callable = Callable()) -> void:
	if not is_instance_valid(ctrl):
		return
	var target_s := scale_node if is_instance_valid(scale_node) else (ctrl as Control)
	if _reduced_motion_enabled:
		ctrl.visible = false
		ctrl.modulate.a = 1.0
		if target_s != null:
			target_s.scale = Vector2.ONE
		if on_closed.is_valid():
			on_closed.call()
		return
	var tw := ctrl.create_tween().set_parallel(true)
	tw.tween_property(ctrl, "modulate:a", 0.0, DUR_PANEL_CLOSE).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if target_s != null:
		target_s.pivot_offset = target_s.size * 0.5
		tw.tween_property(target_s, "scale", Vector2(0.96, 0.96), DUR_PANEL_CLOSE).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(func() -> void:
		if is_instance_valid(ctrl):
			ctrl.visible = false
			ctrl.modulate.a = 1.0
		if is_instance_valid(target_s):
			target_s.scale = Vector2.ONE
		if on_closed.is_valid():
			on_closed.call()
	)


static func transition_tab(ctrl: Control, dir_x: int = 1) -> void:
	if not is_instance_valid(ctrl):
		return
	if _reduced_motion_enabled:
		ctrl.modulate.a = 1.0
		ctrl.position.x = 0.0
		return
	ctrl.modulate.a = 0.0
	var start_x := float(dir_x) * 20.0
	ctrl.position.x = start_x
	var tw := ctrl.create_tween().set_parallel(true)
	tw.tween_property(ctrl, "modulate:a", 1.0, DUR_TAB).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(ctrl, "position:x", 0.0, DUR_TAB + 0.02).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
