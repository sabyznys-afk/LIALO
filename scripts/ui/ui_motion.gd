class_name UiMotion
extends RefCounted
## Unified UI & Card Animation Language for LIALO v0.4.3.
## Centralizes easing, duration hierarchy, non-blocking transitions, and reduced-motion support.

const DUR_MICRO := 0.11
const DUR_CARD := 0.16
const DUR_TAB := 0.18
const DUR_PANEL_OPEN := 0.22
const DUR_PANEL_CLOSE := 0.15
const DUR_CALLOUT := 0.26

static var _reduced_motion_enabled: bool = false


static func set_reduced_motion(enabled: bool) -> void:
	_reduced_motion_enabled = enabled


static func is_reduced_motion() -> bool:
	return _reduced_motion_enabled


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


static func flip_card(ctrl: Control) -> void:
	if not is_instance_valid(ctrl):
		return
	ctrl.pivot_offset = ctrl.size * 0.5
	if _reduced_motion_enabled:
		ctrl.scale = Vector2.ONE
		return
	var tw := ctrl.create_tween()
	tw.tween_property(ctrl, "scale:x", 0.08, 0.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(ctrl, "scale:x", 1.0, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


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
