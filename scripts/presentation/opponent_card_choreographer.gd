class_name OpponentCardChoreographer
extends RefCounted

## LIALO Phase 7 — Physical Multi-Stage Opponent Card-Draw & Card-Play Choreographer.
## Owns temporary hand/card tweens exclusively while active so BattleTable3D._process()
## never fights the reach/grasp/transfer/release/recovery animation.
## Strictly presentation-only: never modifies hands, deck, scoring, or turn authority.

const Fx := preload("res://scripts/fx_lib.gd")

var is_active: bool = false
var _tweens: Array[Tween] = []
var _temp_nodes: Array[Node3D] = []
var _hidden_slot: Node3D = null
var _hand_ref: Node3D = null
var _hand_restore_vis: bool = false
var _hand_restore_pos: Vector3 = Vector3(0.27, -0.04, -0.02)
var _hand_restore_rot: Vector3 = Vector3(18.0, -162.0, 14.0)
var _gen: int = 0


func cancel() -> void:
	_gen += 1
	is_active = false
	for tw in _tweens:
		if tw != null and tw.is_valid():
			tw.kill()
	_tweens.clear()
	for n in _temp_nodes:
		if is_instance_valid(n):
			n.queue_free()
	_temp_nodes.clear()
	if is_instance_valid(_hidden_slot):
		_hidden_slot.visible = true
	_hidden_slot = null
	if is_instance_valid(_hand_ref):
		_hand_ref.position = _hand_restore_pos
		_hand_ref.rotation_degrees = _hand_restore_rot
		_hand_ref.visible = _hand_restore_vis
	_hand_ref = null


## Multi-stage physical card draw: Focus -> Reach Deck -> Grasp -> Lift & Carry -> Inspect & Recover.
func play_opponent_draw(ctx: Dictionary, on_finished: Callable) -> void:
	cancel()
	var my_gen := _gen
	var table := ctx.get("table") as Node3D
	var drawn_cards: Array = ctx.get("drawn_cards", [])
	var hand_mesh := ctx.get("hand_mesh") as Node3D
	var hands_anchor := ctx.get("hands_anchor") as Node3D
	var deck_root := ctx.get("deck_root") as Node3D
	var presenter: Variant = ctx.get("presenter", null)
	var is_penalty := bool(ctx.get("is_penalty", false))
	var rm := bool(ctx.get("reduced_motion", false))
	var rig_has_own_hands := bool(ctx.get("rig_has_own_hands", false))
	var pace_fn: Callable = ctx.get("pace_fn", Callable())
	var build_card_fn: Callable = ctx.get("build_card_fn", Callable())
	var sfx_fn: Callable = ctx.get("sfx_fn", Callable())
	var draw_col: Color = ctx.get("draw_col", Color(0.96, 0.42, 0.34))

	if not is_instance_valid(table) or drawn_cards.is_empty() or not is_instance_valid(deck_root) or not is_instance_valid(hands_anchor):
		if on_finished.is_valid():
			on_finished.call()
		return

	var pace := func(sec: float) -> float:
		return float(pace_fn.call(sec)) if pace_fn.is_valid() else sec

	is_active = true
	_capture_hand(hand_mesh, not rig_has_own_hands)
	if is_instance_valid(hand_mesh) and not rm:
		hand_mesh.visible = true

	if presenter != null and presenter.has_method("set_gaze_target"):
		presenter.set_gaze_target("draw_deck", 0.65)

	var deck_global := deck_root.global_position + Vector3(0.0, 0.09, -0.02)
	var hand_home_global := hand_mesh.global_position if is_instance_valid(hand_mesh) else (hands_anchor.global_position + Vector3(0.24, -0.04, 0.0))
	var hand_dest_global := hands_anchor.global_position + Vector3(0.0, 0.05, 0.06)

	var t_reach: float = 0.04 if rm else float(pace.call(0.16 if not is_penalty else 0.13))
	var t_carry: float = 0.14 if rm else float(pace.call(0.32 if not is_penalty else 0.28))
	var t_recover: float = 0.05 if rm else float(pace.call(0.18))

	var tw := table.create_tween()
	_tweens.append(tw)

	# 1. Reach right hand from opponent side toward draw deck
	if is_instance_valid(hand_mesh) and not rm:
		tw.tween_method(func(u: float) -> void:
			if my_gen != _gen or not is_instance_valid(hand_mesh):
				return
			var eu := 1.0 - pow(1.0 - u, 2.2)
			var mid := hand_home_global.lerp(deck_global, 0.5) + Vector3(0.0, 0.14, 0.0)
			var p := hand_home_global.lerp(mid, eu).lerp(mid.lerp(deck_global, eu), eu)
			hand_mesh.global_position = p
			hand_mesh.rotation_degrees = Vector3(lerpf(18.0, 42.0, eu), lerpf(-162.0, -148.0, eu), lerpf(14.0, 6.0, eu))
		, 0.0, 1.0, t_reach)
	else:
		tw.tween_interval(t_reach)

	# 2. Grasp top card(s) at deck and pull smoothly back to opponent hand
	var spawned_cards: Array[Node3D] = []
	var trails: Array[Dictionary] = []
	tw.tween_callback(func() -> void:
		if my_gen != _gen or not is_instance_valid(table):
			return
		if sfx_fn.is_valid():
			sfx_fn.call("card_draw", 1.0)
		Fx.magical_draw_launch(table, deck_global, draw_col)
		var anim_cnt := mini(drawn_cards.size(), 4)
		for i in range(anim_cnt):
			if not build_card_fn.is_valid():
				break
			var fc := build_card_fn.call(drawn_cards[i], false, draw_col) as Node3D
			if fc == null:
				continue
			table.add_child(fc)
			fc.global_position = deck_global + Vector3(float(i) * 0.014, float(i) * 0.008, 0.0)
			fc.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
			fc.scale = Vector3(0.76, 0.76, 0.76)
			_temp_nodes.append(fc)
			spawned_cards.append(fc)
			if not rm:
				trails.append(Fx.attach_magical_card_trail(fc, draw_col))
	)

	var carry_ctrl := deck_global.lerp(hand_dest_global, 0.48) + Vector3(0.0, 0.30, -0.04)
	tw.tween_method(func(u: float) -> void:
		if my_gen != _gen:
			return
		var eu := 1.0 - pow(1.0 - u, 2.0)
		var palm := deck_global.lerp(carry_ctrl, eu).lerp(carry_ctrl.lerp(hand_dest_global, eu), eu)
		if is_instance_valid(hand_mesh) and not rm:
			hand_mesh.global_position = palm + Vector3(0.03, 0.02, -0.05)
			hand_mesh.rotation_degrees = Vector3(lerpf(42.0, 14.0, eu), lerpf(-148.0, -172.0, eu), lerpf(6.0, 14.0, eu))
		var cnt := spawned_cards.size()
		for i in range(cnt):
			var fn := spawned_cards[i]
			if not is_instance_valid(fn):
				continue
			var fan_x := (float(i) - float(cnt - 1) * 0.5) * 0.085
			fn.global_position = palm + Vector3(fan_x * eu, float(i) * 0.012, 0.0)
			fn.rotation_degrees = Vector3(-90.0, 0.0, 0.0).lerp(Vector3(16.0, 180.0, float(i - 1) * 4.0), eu)
			var sc := lerpf(0.76, 0.98, eu) + (0.0 if rm else sin(eu * PI) * 0.14)
			fn.scale = Vector3(sc, sc, sc)
	, 0.0, 1.0, t_carry)

	# 3. Cards arrive in hand, hand settles back cleanly
	tw.tween_callback(func() -> void:
		if my_gen != _gen:
			return
		if sfx_fn.is_valid():
			sfx_fn.call("card_deal", 0.98)
		for tr in trails:
			_stop_trail(tr)
		if presenter != null and presenter.has_method("set_gaze_target"):
			presenter.set_gaze_target("own_hand", 0.55)
		for fn in spawned_cards:
			if is_instance_valid(fn):
				fn.queue_free()
		_temp_nodes.clear()
		if on_finished.is_valid():
			on_finished.call()
	)

	tw.tween_interval(t_recover)
	tw.tween_callback(func() -> void:
		if my_gen != _gen:
			return
		_release_hand()
		is_active = false
	)


## 8-stage physical card play: Focus -> Reach Slot -> Grasp (hide source) -> Lift & Arc -> Release -> Impact -> Recover.
func play_opponent_card(ctx: Dictionary, on_impact: Callable) -> void:
	cancel()
	var my_gen := _gen
	var table := ctx.get("table") as Node3D
	var card_dict: Dictionary = ctx.get("card_dict", {})
	var play_idx := int(ctx.get("play_idx", -1))
	var opp_card_nodes: Array = ctx.get("opp_card_nodes", [])
	var hand_mesh := ctx.get("hand_mesh") as Node3D
	var hands_anchor := ctx.get("hands_anchor") as Node3D
	var discard_pos: Vector3 = ctx.get("discard_pos", Vector3(0.0, 0.85, 0.0))
	var presenter: Variant = ctx.get("presenter", null)
	var is_king := bool(ctx.get("is_king", false))
	var is_combo := bool(ctx.get("is_combo", false))
	var suit_col: Color = ctx.get("suit_col", Color(0.95, 0.78, 0.32))
	var rm := bool(ctx.get("reduced_motion", false))
	var rig_has_own_hands := bool(ctx.get("rig_has_own_hands", false))
	var pace_fn: Callable = ctx.get("pace_fn", Callable())
	var build_card_fn: Callable = ctx.get("build_card_fn", Callable())
	var sfx_fn: Callable = ctx.get("sfx_fn", Callable())

	if not is_instance_valid(table) or not is_instance_valid(hands_anchor):
		if on_impact.is_valid():
			on_impact.call()
		return

	var pace := func(sec: float) -> float:
		return float(pace_fn.call(sec)) if pace_fn.is_valid() else sec

	is_active = true
	_capture_hand(hand_mesh, not rig_has_own_hands)
	if is_instance_valid(hand_mesh) and not rm:
		hand_mesh.visible = true

	var slot_node: Node3D = null
	var slot_origin := hands_anchor.global_position
	if play_idx >= 0 and play_idx < opp_card_nodes.size():
		slot_node = opp_card_nodes[play_idx] as Node3D
		if is_instance_valid(slot_node):
			slot_origin = slot_node.global_position

	var hand_home_global := hand_mesh.global_position if is_instance_valid(hand_mesh) else (hands_anchor.global_position + Vector3(0.24, -0.04, 0.0))
	if presenter != null and presenter.has_method("set_gaze_target"):
		presenter.set_gaze_target("own_hand", 0.35)

	var t_reach: float = 0.03 if rm else float(pace.call(0.13))
	var t_transfer: float = 0.16 if rm else float(pace.call(0.42 if is_king else (0.36 if is_combo else 0.32)))
	var t_recover: float = 0.04 if rm else float(pace.call(0.18))

	var thrown_ref: Array = [null]
	var trail_ref: Array = [{}]
	var start_rot := Vector3(12.0, 180.0, 0.0)
	var end_rot := Vector3(-90.0, randf_range(-14.0, 14.0), 0.0)
	var arc_h := 0.06 if rm else (0.44 if is_king else (0.32 if is_combo else 0.25))
	var release_pt := discard_pos + Vector3(0.06, 0.16 if is_king else 0.10, -0.14)

	var tw := table.create_tween()
	_tweens.append(tw)

	# 1. Reach right hand directly to the selected card in the opponent's fan
	if is_instance_valid(hand_mesh) and not rm:
		tw.tween_method(func(u: float) -> void:
			if my_gen != _gen or not is_instance_valid(hand_mesh):
				return
			var eu := 1.0 - pow(1.0 - u, 2.2)
			hand_mesh.global_position = hand_home_global.lerp(slot_origin + Vector3(0.02, 0.02, -0.03), eu)
			hand_mesh.rotation_degrees = Vector3(18.0, -162.0, 14.0).lerp(Vector3(10.0, -176.0, 4.0), eu)
		, 0.0, 1.0, t_reach)
	else:
		tw.tween_interval(t_reach)

	# 2. Grasp: hide authoritative fan slot (zero duplicates!) and spawn the single moving card
	tw.tween_callback(func() -> void:
		if my_gen != _gen or not is_instance_valid(table):
			return
		if is_instance_valid(slot_node):
			slot_node.visible = false
			_hidden_slot = slot_node
		if build_card_fn.is_valid():
			var c_node := build_card_fn.call(card_dict, true, Color(0.95, 0.78, 0.28)) as Node3D
			if c_node != null:
				table.add_child(c_node)
				c_node.global_position = slot_origin
				c_node.rotation_degrees = start_rot
				_temp_nodes.append(c_node)
				thrown_ref[0] = c_node
				if not rm:
					var tr := Fx.attach_magical_card_trail(c_node, Color(1.0, 0.82, 0.24) if is_king else suit_col)
					var t_lg := tr.get("light") as OmniLight3D
					if is_instance_valid(t_lg):
						# Keep golden sparkle trail dramatic without blowing out the opponent's sculpted face!
						t_lg.light_energy *= 0.25
						t_lg.omni_range *= 0.72
					trail_ref[0] = tr
		if sfx_fn.is_valid():
			sfx_fn.call("card_throw_whoosh", 0.90 if is_king else 1.04)
		if presenter != null and presenter.has_method("set_gaze_target"):
			presenter.set_gaze_target("discard_pile", 0.65)
	)

	# 3. Lift & Transfer together toward discard pile (hand releases at u ~ 0.78 as card descends to table!)
	tw.tween_method(func(u: float) -> void:
		if my_gen != _gen:
			return
		var t_inst := thrown_ref[0] as Node3D
		var p_card := slot_origin.lerp(discard_pos, u) + Vector3(0.0, sin(u * PI) * arc_h, 0.0)
		if is_instance_valid(t_inst):
			t_inst.global_position = p_card
			t_inst.rotation_degrees = start_rot.lerp(end_rot, u)
		if is_instance_valid(hand_mesh) and not rm:
			if u < 0.76:
				hand_mesh.global_position = p_card + Vector3(0.02, 0.025, -0.05)
				hand_mesh.rotation_degrees = Vector3(10.0, -176.0, 4.0).lerp(Vector3(38.0, -168.0, 12.0), u / 0.76)
			else:
				var ru := (u - 0.76) / 0.24
				hand_mesh.global_position = release_pt.lerp(hand_home_global, ru)
				hand_mesh.rotation_degrees = Vector3(38.0, -168.0, 12.0).lerp(Vector3(18.0, -162.0, 14.0), ru)
	, 0.0, 1.0, t_transfer).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)

	# 4. Exact landing impact (single discard mesh takes over, temp card freed!)
	tw.tween_callback(func() -> void:
		if my_gen != _gen:
			return
		_stop_trail(trail_ref[0] as Dictionary)
		var t_inst := thrown_ref[0] as Node3D
		if is_instance_valid(t_inst):
			t_inst.queue_free()
		_temp_nodes.clear()
		_hidden_slot = null # Rebuilt immediately by on_impact()
		if on_impact.is_valid():
			on_impact.call()
	)

	# 5. Recovery back to rest pose & gaze
	tw.tween_interval(t_recover)
	tw.tween_callback(func() -> void:
		if my_gen != _gen:
			return
		_release_hand()
		if presenter != null and presenter.has_method("set_gaze_target"):
			presenter.set_gaze_target("player", 0.0)
		is_active = false
	)


func _capture_hand(hand_mesh: Node3D, restore_vis: bool) -> void:
	_hand_ref = hand_mesh
	if is_instance_valid(hand_mesh):
		_hand_restore_vis = restore_vis
		_hand_restore_pos = hand_mesh.position
		_hand_restore_rot = hand_mesh.rotation_degrees


func _release_hand() -> void:
	if is_instance_valid(_hand_ref):
		_hand_ref.position = _hand_restore_pos
		_hand_ref.rotation_degrees = _hand_restore_rot
		_hand_ref.visible = _hand_restore_vis
	_hand_ref = null


static func _stop_trail(trail: Dictionary) -> void:
	if trail.is_empty():
		return
	var sp := trail.get("sparks") as CPUParticles3D
	if is_instance_valid(sp):
		sp.emitting = false
	var ms := trail.get("mist") as CPUParticles3D
	if is_instance_valid(ms):
		ms.emitting = false
	var lg := trail.get("light") as OmniLight3D
	if is_instance_valid(lg):
		lg.visible = false
