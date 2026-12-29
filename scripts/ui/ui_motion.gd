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
static var _game_pace: String = "normal"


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


static func normalize_game_pace(pace: String) -> String:
	var p := pace.strip_edges().to_lower()
	if p == "fast" or p == "relaxed":
		return p
	return "normal"


static func set_game_pace(pace: String) -> void:
	_game_pace = normalize_game_pace(pace)


static func get_game_pace() -> String:
	return _game_pace


## Scales non-blocking UI/combat durations consistently with player pace preference ("relaxed", "normal", "fast").
static func pace_duration(base_sec: float, game_pace: String = "") -> float:
	var eff := _game_pace if game_pace.strip_edges() == "" else normalize_game_pace(game_pace)
	var mult := 1.0
	match eff:
		"fast":
			mult = 0.72
		"relaxed":
			mult = 1.18
		_:
			mult = 1.0
	return maxf(0.04, base_sec * mult)


static func card_travel_duration(base_sec: float = 0.34, game_pace: String = "") -> float:
	return pace_duration(base_sec, game_pace)


static func card_beat_delay(base_sec: float = 0.16, game_pace: String = "") -> float:
	return pace_duration(base_sec, game_pace)


static func _tween_meta_key(slot: String) -> StringName:
	return StringName("_ui_motion_tw_" + slot)


static func kill_tween(node: Node, slot: String = "motion") -> void:
	if not is_instance_valid(node):
		return
	var key := _tween_meta_key(slot)
	if node.has_meta(key):
		var old_raw: Variant = node.get_meta(key)
		if old_raw is Tween:
			var old_tw := old_raw as Tween
			if old_tw != null and old_tw.is_valid():
				old_tw.kill()
		node.remove_meta(key)


static func replace_tween(node: Node, slot: String = "motion") -> Tween:
	kill_tween(node, slot)
	if not is_instance_valid(node):
		return null
	var tw := node.create_tween()
	node.set_meta(_tween_meta_key(slot), tw)
	return tw


static func has_active_tween(node: Node, slot: String = "motion") -> bool:
	if not is_instance_valid(node):
		return false
	var key := _tween_meta_key(slot)
	if not node.has_meta(key):
		return false
	var tw_raw: Variant = node.get_meta(key)
	if tw_raw is Tween:
		var tw := tw_raw as Tween
		return tw != null and tw.is_valid() and tw.is_running()
	return false


static func attach_hover_lift(ctrl: Control, hover_scale: float = 1.035) -> void:
	if not is_instance_valid(ctrl) or ctrl.has_meta("_ui_motion_hover_bound"):
		return
	ctrl.set_meta("_ui_motion_hover_bound", true)
	ctrl.mouse_entered.connect(func() -> void:
		if not is_instance_valid(ctrl):
			return
		ctrl.pivot_offset = ctrl.size * 0.5
		if _reduced_motion_enabled:
			kill_tween(ctrl, "hover")
			ctrl.modulate = Color(1.06, 1.04, 1.0, ctrl.modulate.a)
			return
		var tw := replace_tween(ctrl, "hover")
		tw.tween_property(ctrl, "scale", Vector2(hover_scale, hover_scale), DUR_MICRO).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	)
	ctrl.mouse_exited.connect(func() -> void:
		if not is_instance_valid(ctrl):
			return
		ctrl.pivot_offset = ctrl.size * 0.5
		if _reduced_motion_enabled:
			kill_tween(ctrl, "hover")
			ctrl.scale = Vector2.ONE
			ctrl.modulate = Color(1.0, 1.0, 1.0, ctrl.modulate.a)
			return
		var tw := replace_tween(ctrl, "hover")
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
			kill_tween(card_ctrl, "hover")
			card_ctrl.modulate = Color(1.08, 1.05, 1.0, card_ctrl.modulate.a)
			return
		var dir := -1.0 if int(card_ctrl.position.x) % 2 == 0 else 1.0
		var tw := replace_tween(card_ctrl, "hover").set_parallel(true)
		tw.tween_property(card_ctrl, "scale", Vector2(hover_scale, hover_scale), DUR_CARD).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(card_ctrl, "rotation", dir * tilt_rad, DUR_CARD).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(card_ctrl, "pivot_offset:y", card_ctrl.size.y * 0.5 + lift_px, DUR_CARD).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	)
	card_ctrl.mouse_exited.connect(func() -> void:
		if not is_instance_valid(card_ctrl):
			return
		card_ctrl.z_index = base_z
		if _reduced_motion_enabled:
			kill_tween(card_ctrl, "hover")
			card_ctrl.scale = Vector2.ONE
			card_ctrl.rotation = 0.0
			card_ctrl.modulate = Color(1.0, 1.0, 1.0, card_ctrl.modulate.a)
			return
		var tw := replace_tween(card_ctrl, "hover").set_parallel(true)
		tw.tween_property(card_ctrl, "scale", Vector2.ONE, DUR_CARD + 0.02).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(card_ctrl, "rotation", 0.0, DUR_CARD + 0.02).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(card_ctrl, "pivot_offset:y", card_ctrl.size.y * 0.5, DUR_CARD + 0.02).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	)


static func pop_feedback(ctrl: Control, peak_scale: float = 1.08) -> void:
	if not is_instance_valid(ctrl):
		return
	ctrl.pivot_offset = ctrl.size * 0.5
	kill_tween(ctrl, "pop")
	if _reduced_motion_enabled:
		ctrl.scale = Vector2.ONE
		return
	var tw := replace_tween(ctrl, "pop")
	tw.tween_property(ctrl, "scale", Vector2(peak_scale, peak_scale), 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(ctrl, "scale", Vector2.ONE, DUR_CARD).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Highlight/callout feedback that pops scale gently in normal mode and uses warm luminance highlight in Reduced Motion.
static func pulse_callout(ctrl: Control, accent: Color = Color(1.10, 1.06, 0.96, 1.0), peak_scale: float = 1.06, game_pace: String = "") -> void:
	if not is_instance_valid(ctrl):
		return
	ctrl.pivot_offset = ctrl.size * 0.5
	kill_tween(ctrl, "callout")
	if _reduced_motion_enabled:
		ctrl.scale = Vector2.ONE
		var tw_rm := replace_tween(ctrl, "callout")
		tw_rm.tween_property(ctrl, "modulate", Color(accent.r, accent.g, accent.b, ctrl.modulate.a), pace_duration(DUR_MICRO, game_pace))
		tw_rm.tween_property(ctrl, "modulate", Color(1.0, 1.0, 1.0, ctrl.modulate.a), pace_duration(DUR_CALLOUT, game_pace))
		return
	var tw := replace_tween(ctrl, "callout")
	tw.tween_property(ctrl, "scale", Vector2(peak_scale, peak_scale), pace_duration(DUR_MICRO, game_pace)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(ctrl, "scale", Vector2.ONE, pace_duration(DUR_CALLOUT * 0.65, game_pace)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Tactile 3D card stage/unstage snap in player hand (combo readiness cue with Reduced Motion parity).
static func stage_card_3d_feedback(card_node: Node3D, staged: bool, base_scale: Vector3 = Vector3.ONE, game_pace: String = "") -> Tween:
	if not is_instance_valid(card_node):
		return null
	kill_tween(card_node, "card_stage")
	var target_s := base_scale * (1.065 if staged else 1.0)
	if _reduced_motion_enabled:
		card_node.scale = target_s
		return null
	var peak_s := base_scale * (1.13 if staged else 0.96)
	var cue_dur := minf(0.048, pace_duration(DUR_MICRO * 0.55, game_pace))
	var settle_dur := pace_duration(DUR_STAGE, game_pace)
	var tw := replace_tween(card_node, "card_stage")
	tw.tween_property(card_node, "scale", peak_s, cue_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(card_node, "scale", target_s, settle_dur).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return tw


## Tactile 3D scored-card table hop during combo resolution (zero disorienting wiggle when Reduced Motion is active).
static func hop_card_3d(card_node: Node3D, wiggle_sign: float = 1.0, big: bool = false, game_pace: String = "") -> Tween:
	if not is_instance_valid(card_node):
		return null
	kill_tween(card_node, "card_hop")
	if not card_node.has_meta("_ui_motion_hop_base_y"):
		card_node.set_meta("_ui_motion_hop_base_y", card_node.position.y)
	if not card_node.has_meta("_ui_motion_hop_base_rz"):
		card_node.set_meta("_ui_motion_hop_base_rz", card_node.rotation_degrees.z)
	var orig_y := float(card_node.get_meta("_ui_motion_hop_base_y"))
	var orig_rz := float(card_node.get_meta("_ui_motion_hop_base_rz"))
	card_node.position.y = orig_y
	card_node.rotation_degrees.z = orig_rz
	if _reduced_motion_enabled:
		card_node.scale = Vector3(1.06, 1.06, 1.06)
		return null
	var peak_s := Vector3(1.26, 1.26, 1.26) if big else Vector3(1.18, 1.18, 1.18)
	var up_dur := pace_duration(0.075, game_pace)
	var settle_dur := pace_duration(DUR_SLAM, game_pace)
	var tw := replace_tween(card_node, "card_hop")
	tw.set_parallel(true)
	tw.tween_property(card_node, "position:y", orig_y + (0.095 if big else 0.055), up_dur).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(card_node, "scale", peak_s, up_dur).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(card_node, "rotation_degrees:z", orig_rz + wiggle_sign * (11.0 if big else 7.0), up_dur)
	tw.chain().set_parallel(true)
	tw.tween_property(card_node, "position:y", orig_y, settle_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(card_node, "scale", Vector3(1.06, 1.06, 1.06), settle_dur)
	tw.tween_property(card_node, "rotation_degrees:z", orig_rz, settle_dur)
	return tw


static func flip_card(ctrl: Control) -> void:
	if not is_instance_valid(ctrl):
		return
	ctrl.pivot_offset = ctrl.size * 0.5
	kill_tween(ctrl, "flip")
	if _reduced_motion_enabled:
		ctrl.scale = Vector2.ONE
		return
	var tw := replace_tween(ctrl, "flip")
	tw.tween_property(ctrl, "scale:x", 0.08, DUR_MICRO).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(ctrl, "scale:x", 1.0, DUR_PANEL_CLOSE).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


static func open_panel(ctrl: CanvasItem, scale_node: Control = null) -> void:
	if not is_instance_valid(ctrl):
		return
	var target_s := scale_node if is_instance_valid(scale_node) else (ctrl as Control)
	kill_tween(ctrl, "panel")
	ctrl.visible = true
	if _reduced_motion_enabled:
		ctrl.modulate.a = 1.0
		if target_s != null:
			target_s.scale = Vector2.ONE
		return
	ctrl.modulate.a = 0.0
	var tw := replace_tween(ctrl, "panel").set_parallel(true)
	tw.tween_property(ctrl, "modulate:a", 1.0, DUR_PANEL_OPEN).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if target_s != null:
		target_s.pivot_offset = target_s.size * 0.5
		target_s.scale = Vector2(0.95, 0.95)
		tw.tween_property(target_s, "scale", Vector2.ONE, DUR_PANEL_OPEN).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


static func close_panel(ctrl: CanvasItem, scale_node: Control = null, on_closed: Callable = Callable()) -> void:
	if not is_instance_valid(ctrl):
		return
	var target_s := scale_node if is_instance_valid(scale_node) else (ctrl as Control)
	kill_tween(ctrl, "panel")
	if _reduced_motion_enabled:
		ctrl.visible = false
		ctrl.modulate.a = 1.0
		if target_s != null:
			target_s.scale = Vector2.ONE
		if on_closed.is_valid():
			on_closed.call()
		return
	var tw := replace_tween(ctrl, "panel").set_parallel(true)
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


static func transition_tab(ctrl: Control, _dir_x: int = 1) -> void:
	if not is_instance_valid(ctrl):
		return
	kill_tween(ctrl, "tab")
	if _reduced_motion_enabled:
		ctrl.modulate.a = 1.0
		return
	ctrl.modulate.a = 0.0
	var tw := replace_tween(ctrl, "tab")
	tw.tween_property(ctrl, "modulate:a", 1.0, DUR_TAB).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## Staggered crisp reveal for list/grid children (cards, lessons, offers). Respects Reduced Motion.
static func stagger_children_in(container: Node, step_delay: float = 0.045, slide_y: float = 12.0) -> void:
	if not is_instance_valid(container):
		return
	var idx := 0
	for ch in container.get_children():
		if not (ch is CanvasItem):
			continue
		var ci := ch as CanvasItem
		kill_tween(ci, "stagger_in")
		if _reduced_motion_enabled:
			ci.modulate.a = 1.0
			if ch is Control:
				(ch as Control).scale = Vector2.ONE
			continue
		ci.modulate.a = 0.0
		var tw := replace_tween(ci, "stagger_in")
		var d := minf(float(idx) * step_delay, 0.36)
		if d > 0.001:
			tw.tween_interval(d)
		tw.tween_property(ci, "modulate:a", 1.0, DUR_CARD).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		if ch is Control and slide_y > 0.0:
			var ctrl := ch as Control
			ctrl.pivot_offset = ctrl.size * 0.5
			ctrl.scale = Vector2(0.96, 0.96)
			tw.parallel().tween_property(ctrl, "scale", Vector2.ONE, DUR_PANEL_OPEN).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		idx += 1


## Smoothly rolls a numeric Label counter from `from_val` to `to_val`.
static func animate_counter_label(lbl: Label, from_val: int, to_val: int, prefix: String = "", suffix: String = "", dur: float = 0.42) -> Tween:
	if not is_instance_valid(lbl):
		return null
	kill_tween(lbl, "counter")
	if _reduced_motion_enabled or from_val == to_val:
		lbl.text = "%s%d%s" % [prefix, to_val, suffix]
		return null
	var tw := replace_tween(lbl, "counter")
	tw.tween_method(func(v: float) -> void:
		if is_instance_valid(lbl):
			lbl.text = "%s%d%s" % [prefix, int(round(v)), suffix]
	, float(from_val), float(to_val), maxf(0.12, dur)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	return tw


## Gentle candlelit gold breathing highlight for the recommended CTA (static highlight in Reduced Motion).
static func pulse_gold_glow(ctrl: Control, slot: String = "gold_glow") -> Tween:
	if not is_instance_valid(ctrl):
		return null
	kill_tween(ctrl, slot)
	if _reduced_motion_enabled:
		ctrl.modulate = Color(1.06, 1.03, 0.95, ctrl.modulate.a)
		return null
	var tw := replace_tween(ctrl, slot)
	tw.set_loops()
	tw.tween_property(ctrl, "modulate", Color(1.14, 1.08, 0.88, 1.0), 0.85).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(ctrl, "modulate", Color(0.96, 0.95, 0.92, 1.0), 0.85).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	return tw


## Smooth contextual banner slide/fade entrance for guided banners and callouts.
static func slide_banner_in(ctrl: Control, from_offset_y: float = -8.0) -> Tween:
	if not is_instance_valid(ctrl):
		return null
	kill_tween(ctrl, "banner_slide")
	if _reduced_motion_enabled:
		ctrl.modulate.a = 1.0
		return null
	ctrl.pivot_offset = ctrl.size * 0.5
	ctrl.modulate.a = 0.0
	var base_y := ctrl.position.y
	ctrl.position.y = base_y + from_offset_y
	var tw := replace_tween(ctrl, "banner_slide").set_parallel(true)
	tw.tween_property(ctrl, "modulate:a", 1.0, DUR_TAB).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(ctrl, "position:y", base_y, DUR_PANEL_OPEN).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	return tw


## Staggered 3D card deal arc from the real draw shoe into a hand slot. Respects pace & Reduced Motion.
static func card_deal_arc_3d(card_node: Node3D, start_pos: Vector3, target_pos: Vector3, target_rot: Vector3, idx: int, game_pace: String = "", on_landed: Callable = Callable()) -> Tween:
	if not is_instance_valid(card_node):
		return null
	kill_tween(card_node, "card_deal")
	if _reduced_motion_enabled:
		card_node.position = target_pos
		card_node.rotation_degrees = target_rot
		card_node.scale = Vector3.ONE
		if on_landed.is_valid():
			on_landed.call()
		return null
	card_node.position = start_pos
	card_node.rotation_degrees = Vector3(-18.0, -32.0 + float(idx) * 4.0, -14.0)
	card_node.scale = Vector3(0.38, 0.38, 0.38)
	var delay_s := 0.14 + float(idx) * pace_duration(0.058, game_pace)
	var fly_dur := pace_duration(0.32, game_pace)
	var tw := replace_tween(card_node, "card_deal")
	if delay_s > 0.001:
		tw.tween_interval(delay_s)
	tw.set_parallel(true)
	tw.tween_property(card_node, "position", target_pos, fly_dur).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(card_node, "rotation_degrees", target_rot, fly_dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(card_node, "scale", Vector3.ONE, fly_dur * 0.90).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if on_landed.is_valid():
		tw.chain().tween_callback(on_landed)
	return tw


## Gentle subtle camera breathing settle when turn ownership flips (frozen in Reduced Motion).
static func camera_turn_settle(cam: Camera3D, base_fov: float, is_player: bool) -> Tween:
	if not is_instance_valid(cam):
		return null
	kill_tween(cam, "cam_turn")
	if _reduced_motion_enabled:
		cam.fov = base_fov
		return null
	var target_fov := base_fov + (0.0 if is_player else 1.2)
	var tw := replace_tween(cam, "cam_turn")
	tw.tween_property(cam, "fov", target_fov, pace_duration(0.28)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	return tw


## Crisp staggered badge/trophy reveal for Victory & Reward screens.
static func reward_badge_stagger(items: Array, step_delay: float = 0.06) -> void:
	var idx := 0
	for item in items:
		if not is_instance_valid(item) or not (item is Control):
			continue
		var c := item as Control
		kill_tween(c, "reward_badge")
		if _reduced_motion_enabled:
			c.modulate.a = 1.0
			c.scale = Vector2.ONE
			continue
		c.pivot_offset = c.size * 0.5
		c.modulate.a = 0.0
		c.scale = Vector2(0.84, 0.84)
		var tw := replace_tween(c, "reward_badge")
		var d := minf(float(idx) * step_delay, 0.42)
		if d > 0.001:
			tw.tween_interval(d)
		tw.set_parallel(true)
		tw.tween_property(c, "modulate:a", 1.0, DUR_CARD).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(c, "scale", Vector2.ONE, DUR_PANEL_OPEN).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		idx += 1
