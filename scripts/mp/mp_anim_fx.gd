class_name MpAnimFx
extends RefCounted

## E6.1: Dedicated 14-Animation & Particle VFX Engine for Multiplayer Arena (MpBattleTable3D).
## Every spawned Node3D cleans itself up automatically on tween completion (0 ObjectDB leaks).

const Fx := preload("res://scripts/fx_lib.gd")
const CLASH_RING_PATH := "res://assets/ui/mp_card_clash_ring.png"

static var _ring_tex_cache: Texture2D = null
static var _rm_hook_registered: bool = false
static var _active_recoil_avatars: Dictionary = {}
static var _active_motion_fx: Array[Dictionary] = []


static func _ensure_reduced_motion_hook() -> void:
	if _rm_hook_registered:
		return
	_rm_hook_registered = true
	UiMotion.register_reduced_motion_listener(Callable(MpAnimFx, "_on_reduced_motion_changed"))


static func _on_reduced_motion_changed(enabled: bool) -> void:
	if enabled:
		cancel_active_motion_effects()


static func clear_static_caches() -> void:
	cancel_active_motion_effects()
	_active_recoil_avatars.clear()
	_active_motion_fx.clear()
	_ring_tex_cache = null


static func cancel_seat_recoil(avatar_node: Node3D) -> void:
	if avatar_node == null or not is_instance_valid(avatar_node):
		return
	var aid := avatar_node.get_instance_id()
	if _active_recoil_avatars.has(aid):
		var entry: Dictionary = _active_recoil_avatars[aid]
		var tw := entry.get("tween") as Tween
		if tw != null and tw.is_valid():
			tw.kill()
		_active_recoil_avatars.erase(aid)
	if avatar_node.has_meta("_mp_base_pos"):
		avatar_node.position = avatar_node.get_meta("_mp_base_pos") as Vector3
	if avatar_node.has_meta("_mp_base_rot"):
		avatar_node.rotation_degrees = avatar_node.get_meta("_mp_base_rot") as Vector3


static func cancel_active_motion_effects() -> void:
	var rec_keys := _active_recoil_avatars.keys()
	for aid in rec_keys:
		var entry: Dictionary = _active_recoil_avatars[aid]
		var av := _live_node3d(entry.get("node"))
		var tw := entry.get("tween") as Tween
		if tw != null and tw.is_valid():
			tw.kill()
		if av != null:
			if av.has_meta("_mp_base_pos"):
				av.position = av.get_meta("_mp_base_pos") as Vector3
			if av.has_meta("_mp_base_rot"):
				av.rotation_degrees = av.get_meta("_mp_base_rot") as Vector3
	_active_recoil_avatars.clear()

	for fx_entry in _active_motion_fx:
		var tw_arr: Array = fx_entry.get("tweens", [])
		for tw_raw in tw_arr:
			var tw := tw_raw as Tween
			if tw != null and tw.is_valid():
				tw.kill()
		var kind := str(fx_entry.get("kind", ""))
		var fx_root := _live_node3d(fx_entry.get("root"))
		if kind == "card_flight":
			for slab_info in fx_entry.get("slabs", []):
				var sl := _live_node3d((slab_info as Dictionary).get("node"))
				var end_p: Vector3 = (slab_info as Dictionary).get("end_p", Vector3.ZERO)
				if is_instance_valid(sl):
					sl.global_position = end_p
					sl.rotation_degrees = Vector3.ZERO
					sl.scale = Vector3.ONE
					sl.set_meta("target_pos", end_p)
					if sl is MeshInstance3D and (sl as MeshInstance3D).material_override is BaseMaterial3D:
						var sm := (sl as MeshInstance3D).material_override as BaseMaterial3D
						if sl.is_inside_tree():
							var ftw := sl.create_tween()
							ftw.tween_property(sm, "albedo_color:a", 0.0, 0.22)
		if is_instance_valid(fx_root):
			fx_root.set_meta("reduced_motion", true)
			if kind != "card_flight":
				fx_root.rotation_degrees = Vector3.ZERO
				fx_root.scale = Vector3.ONE
				for ch in fx_root.get_children():
					if ch is MeshInstance3D:
						var mi := ch as MeshInstance3D
						if mi.material_override is BaseMaterial3D:
							var mat := mi.material_override as BaseMaterial3D
							if fx_root.is_inside_tree():
								var ftw2 := fx_root.create_tween()
								ftw2.tween_property(mat, "albedo_color:a", 0.0, 0.20)
	_active_motion_fx.clear()


## The tracking lists outlive their tables; casting a freed reference is a script error.
static func _live_node3d(ref: Variant) -> Node3D:
	return (ref as Node3D) if is_instance_valid(ref) else null


static func _track_motion_fx(entry: Dictionary) -> void:
	for i in range(_active_motion_fx.size() - 1, -1, -1):
		if not is_instance_valid(_active_motion_fx[i].get("root")):
			_active_motion_fx.remove_at(i)
	_active_motion_fx.append(entry)


static func _spawn_static_outline(parent: Node3D, world_pos: Vector3, col: Color, size_m: float, hold_s: float = 0.36) -> Node3D:
	if parent == null or not parent.is_inside_tree():
		return null
	var fx_root := Node3D.new()
	fx_root.name = "MpStaticOutlineFx"
	fx_root.set_meta("reduced_motion", true)
	parent.add_child(fx_root)
	fx_root.global_position = world_pos
	var ring := _make_quad_ring(fx_root, col, size_m, 0.0)
	if ring.material_override is BaseMaterial3D:
		var tw := fx_root.create_tween()
		tw.tween_interval(hold_s * 0.45)
		tw.tween_property(ring.material_override, "albedo_color:a", 0.0, hold_s * 0.55)
	_schedule_cleanup(fx_root, hold_s + 0.05)
	return fx_root


static func _get_ring_tex() -> Texture2D:
	if _ring_tex_cache != null:
		return _ring_tex_cache
	if ResourceLoader.exists(CLASH_RING_PATH):
		_ring_tex_cache = load(CLASH_RING_PATH) as Texture2D
	return _ring_tex_cache


static func _make_mat(col: Color, emit_mul: float = 2.0, unshaded: bool = true, alpha: float = 0.92, tex: Texture2D = null) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if unshaded else BaseMaterial3D.SHADING_MODE_PER_PIXEL
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(col.r, col.g, col.b, alpha)
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = emit_mul
	if tex != null:
		m.albedo_texture = tex
	return m


static func _schedule_cleanup(root: Node3D, delay_s: float) -> void:
	if root == null or not root.is_inside_tree():
		return
	var tw: Tween = root.create_tween()
	tw.tween_interval(delay_s)
	tw.tween_callback(func():
		if is_instance_valid(root):
			root.queue_free()
	)


static func _make_quad_ring(parent: Node3D, col: Color, size_m: float, rot_y: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(size_m, size_m)
	mi.mesh = q
	mi.rotation_degrees = Vector3(-90.0, rot_y, 0.0)
	mi.material_override = _make_mat(col, 2.2, true, 0.95, _get_ring_tex())
	parent.add_child(mi)
	return mi


## 1. Parabolic spinning 3D card flight arcs from player hand to table center
static func play_card_flight_arc(parent: Node3D, from_pos: Vector3, center: Vector3, suit_col: Color, card_count: int, game_pace: String = "") -> void:
	if parent == null or not parent.is_inside_tree():
		return
	_ensure_reduced_motion_hook()
	var fx_root := Node3D.new()
	fx_root.name = "MpCardFlightFx"
	parent.add_child(fx_root)
	var cnt: int = clampi(card_count, 1, 4)
	var flight_dur: float = UiMotion.card_travel_duration(0.28, game_pace)
	var beat_step: float = UiMotion.card_beat_delay(0.06, game_pace)
	fx_root.set_meta("flight_dur", flight_dur)
	if UiMotion.is_reduced_motion():
		fx_root.set_meta("reduced_motion", true)
		var rm_hold := UiMotion.pace_duration(0.18, game_pace)
		var rm_fade := UiMotion.pace_duration(0.18, game_pace)
		var ring_p := _make_quad_ring(fx_root, suit_col.lightened(0.2), 0.72, 0.0)
		ring_p.global_position = center + Vector3(0.0, 0.03, 0.0)
		if ring_p.material_override is BaseMaterial3D:
			var rtw := fx_root.create_tween()
			rtw.tween_interval(rm_hold)
			rtw.tween_property(ring_p.material_override, "albedo_color:a", 0.0, rm_fade)
		for i in range(cnt):
			var slab := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.11, 0.008, 0.16)
			slab.mesh = bm
			slab.material_override = _make_mat(Color(0.96, 0.92, 0.82).lerp(suit_col, 0.35), 1.2, false, 0.96)
			var lateral: Vector3 = Vector3((float(i) - float(cnt - 1) * 0.5) * 0.14, 0.0, 0.0)
			var end_p: Vector3 = center + lateral * 0.45 + Vector3(0.0, 0.04 + float(i) * 0.012, 0.0)
			fx_root.add_child(slab)
			slab.global_position = end_p
			slab.rotation_degrees = Vector3.ZERO
			slab.scale = Vector3.ONE
			slab.set_meta("target_pos", end_p)
			var stw := slab.create_tween()
			stw.tween_interval(rm_hold)
			stw.tween_property(slab.material_override, "albedo_color:a", 0.0, rm_fade)
		_schedule_cleanup(fx_root, rm_hold + rm_fade + 0.06)
		return

	var tracked_tweens: Array = []
	var tracked_slabs: Array = []
	for i in range(cnt):
		var slab := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.11, 0.008, 0.16)
		slab.mesh = bm
		slab.material_override = _make_mat(Color(0.96, 0.92, 0.82).lerp(suit_col, 0.35), 1.4, false, 0.98)
		var lateral: Vector3 = Vector3((float(i) - float(cnt - 1) * 0.5) * 0.14, 0.0, 0.0)
		var start_p: Vector3 = from_pos + lateral + Vector3(0.0, 0.08, 0.0)
		var end_p: Vector3 = center + lateral * 0.45 + Vector3(0.0, 0.04 + float(i) * 0.012, 0.0)
		fx_root.add_child(slab)
		slab.global_position = start_p
		slab.set_meta("target_pos", end_p)
		var delay_i: float = float(i) * beat_step
		var tw: Tween = slab.create_tween()
		tw.tween_interval(delay_i)
		tw.tween_method(func(u: float):
			if not is_instance_valid(slab):
				return
			var p: Vector3 = start_p.lerp(end_p, u)
			p.y += sin(u * PI) * (0.34 + float(i) * 0.05)
			slab.global_position = p
			slab.rotation_degrees = Vector3(sin(u * PI) * 28.0, u * 540.0, cos(u * PI) * 16.0)
		, 0.0, 1.0, flight_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(slab, "scale", Vector3(1.18, 1.0, 1.18), UiMotion.pace_duration(0.07, game_pace))
		tw.tween_property(slab, "scale", Vector3(0.01, 0.01, 0.01), UiMotion.pace_duration(0.14, game_pace))
		tracked_tweens.append(tw)
		tracked_slabs.append({"node": slab, "end_p": end_p})
	_track_motion_fx({"kind": "card_flight", "root": fx_root, "tweens": tracked_tweens, "slabs": tracked_slabs})
	_schedule_cleanup(fx_root, float(cnt) * beat_step + flight_dur + UiMotion.pace_duration(0.28, game_pace))


## 2. Twin counter-rotating engraved runic rings + kinetic shock beams for 2x-4x slams
static func play_combo_clash_volley(parent: Node3D, _from_pos: Vector3, center: Vector3, to_pos: Vector3, suit_col: Color, tier: int) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	_ensure_reduced_motion_hook()
	if UiMotion.is_reduced_motion():
		_spawn_static_outline(parent, center + Vector3(0.0, 0.04, 0.0), suit_col.lightened(0.25), 0.85 + float(tier) * 0.14, UiMotion.pace_duration(0.36))
		_spawn_static_outline(parent, to_pos + Vector3(0.0, 0.06, 0.0), Color(1.0, 0.86, 0.34), 0.68 + float(tier) * 0.10, UiMotion.pace_duration(0.36))
		return
	var fx_root := Node3D.new()
	parent.add_child(fx_root)
	fx_root.global_position = center + Vector3(0.0, 0.04, 0.0)
	var d1 := UiMotion.pace_duration(0.48)
	var d2 := UiMotion.pace_duration(0.42)
	var r1: MeshInstance3D = _make_quad_ring(fx_root, suit_col.lightened(0.25), 0.65 + float(tier) * 0.16, 0.0)
	var r2: MeshInstance3D = _make_quad_ring(fx_root, Color(1.0, 0.86, 0.34), 0.48 + float(tier) * 0.12, 45.0)
	var tw: Tween = fx_root.create_tween().set_parallel(true)
	tw.tween_property(r1, "scale", Vector3.ONE * (1.8 + float(tier) * 0.25), d1).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(r1, "rotation_degrees:y", 180.0, d1)
	tw.tween_property(r1.material_override, "albedo_color:a", 0.0, d1)
	tw.tween_property(r2, "scale", Vector3.ONE * (1.5 + float(tier) * 0.20), d2).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(r2, "rotation_degrees:y", -180.0, d2)
	tw.tween_property(r2.material_override, "albedo_color:a", 0.0, d2)
	Fx.beam(parent, center + Vector3(0.0, 0.12, 0.0), to_pos + Vector3(0.0, 0.18, 0.0), suit_col.lightened(0.3), UiMotion.pace_duration(0.28))
	Fx.burst(parent, to_pos + Vector3(0.0, 0.18, 0.0), suit_col.lightened(0.25), 14 + tier * 5, 1.4, d1, 0.030, 1.5, true, 160.0)
	_track_motion_fx({"kind": "ring_vfx", "root": fx_root, "tweens": [tw]})
	_schedule_cleanup(fx_root, maxf(d1, d2) + 0.18)


## 3. Procedural jagged crimson-amber curse bolt for Rank 7 +2 Draw trap
static func play_seven_curse_chain(parent: Node3D, center: Vector3, to_pos: Vector3) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	_ensure_reduced_motion_hook()
	if UiMotion.is_reduced_motion():
		_spawn_static_outline(parent, to_pos + Vector3(0.0, 0.08, 0.0), Color(1.0, 0.34, 0.18), 0.78, 0.38)
		return
	var fx_root := Node3D.new()
	parent.add_child(fx_root)
	var segs: int = 8
	var p_a: Vector3 = center + Vector3(0.0, 0.18, 0.0)
	var p_b: Vector3 = to_pos + Vector3(0.0, 0.24, 0.0)
	var prev_pt: Vector3 = p_a
	for i in range(1, segs + 1):
		var u: float = float(i) / float(segs)
		var pt: Vector3 = p_a.lerp(p_b, u)
		if i < segs:
			pt += Vector3(sin(float(i) * 2.7) * 0.18, sin(u * PI) * 0.26, cos(float(i) * 3.1) * 0.16)
		var seg_mi := MeshInstance3D.new()
		var cy := CylinderMesh.new()
		cy.top_radius = 0.022
		cy.bottom_radius = 0.022
		cy.height = maxf(0.05, prev_pt.distance_to(pt))
		seg_mi.mesh = cy
		seg_mi.material_override = _make_mat(Color(1.0, 0.32, 0.18), 3.0, true, 0.95)
		fx_root.add_child(seg_mi)
		seg_mi.global_position = (prev_pt + pt) * 0.5
		seg_mi.look_at_from_position((prev_pt + pt) * 0.5, pt, Vector3.UP if absf((pt - prev_pt).normalized().y) < 0.95 else Vector3.RIGHT)
		seg_mi.rotate_object_local(Vector3.RIGHT, PI * 0.5)
		prev_pt = pt
	Fx.ring(parent, to_pos + Vector3(0.0, 0.08, 0.0), Color(1.0, 0.34, 0.18), 0.72, 0.48, 0.05, 1.8, 7.0)
	_schedule_cleanup(fx_root, 0.45)


## 4. Tapered golden-crimson execution spear streaking into victim for Ace (E) & Kills
static func play_ace_execution_lance(parent: Node3D, from_pos: Vector3, to_pos: Vector3, suit_col: Color) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	_ensure_reduced_motion_hook()
	if UiMotion.is_reduced_motion():
		_spawn_static_outline(parent, to_pos + Vector3(0.0, 0.06, 0.0), Color(1.0, 0.38, 0.22).lerp(suit_col, 0.25), 0.95, 0.40)
		return
	var fx_root := Node3D.new()
	parent.add_child(fx_root)
	var spear := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.004
	cone.bottom_radius = 0.055
	cone.height = 0.62
	spear.mesh = cone
	spear.material_override = _make_mat(Color(1.0, 0.84, 0.30).lerp(suit_col, 0.4), 3.2, true, 0.98)
	var start_p: Vector3 = from_pos + Vector3(0.0, 0.38, 0.0)
	var end_p: Vector3 = to_pos + Vector3(0.0, 0.24, 0.0)
	fx_root.add_child(spear)
	spear.global_position = start_p
	spear.look_at_from_position(start_p, end_p, Vector3.UP)
	spear.rotate_object_local(Vector3.RIGHT, -PI * 0.5)
	var lance_dur := UiMotion.pace_duration(0.22)
	var tw: Tween = spear.create_tween()
	tw.tween_property(spear, "global_position", end_p, lance_dur).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		if is_instance_valid(parent) and not UiMotion.is_reduced_motion():
			Fx.burst(parent, end_p, Color(1.0, 0.38, 0.22), 26, 1.7, 0.52, 0.036, 1.5, true, 165.0)
			Fx.ring(parent, to_pos + Vector3(0.0, 0.06, 0.0), Color(1.0, 0.78, 0.28), 0.95, 0.55, 0.06, 2.2, 8.0)
	)
	tw.tween_property(spear, "scale", Vector3(0.01, 0.01, 0.01), UiMotion.pace_duration(0.16))
	_track_motion_fx({"kind": "lance_vfx", "root": fx_root, "tweens": [tw]})
	_schedule_cleanup(fx_root, lance_dur + UiMotion.pace_duration(0.32))


## 5. Swirling 4-pillar compass vortex for Hornik / Queen (H) suit shift
static func play_suit_shift_vortex(parent: Node3D, center: Vector3, suit_col: Color) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	_ensure_reduced_motion_hook()
	if UiMotion.is_reduced_motion():
		_spawn_static_outline(parent, center + Vector3(0.0, 0.05, 0.0), suit_col.lightened(0.18), 0.95, 0.42)
		return
	var fx_root := Node3D.new()
	parent.add_child(fx_root)
	fx_root.global_position = center + Vector3(0.0, 0.05, 0.0)
	var ring: MeshInstance3D = _make_quad_ring(fx_root, suit_col, 0.85, 0.0)
	var pillars: Array[MeshInstance3D] = []
	for k in range(4):
		var a: float = float(k) * PI * 0.5
		var p := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.04, 0.38, 0.04)
		p.mesh = bm
		p.material_override = _make_mat(suit_col.lightened(0.25), 2.5, true, 0.85)
		p.position = Vector3(cos(a) * 0.35, 0.18, sin(a) * 0.35)
		fx_root.add_child(p)
		pillars.append(p)
	var tw: Tween = fx_root.create_tween().set_parallel(true)
	tw.tween_property(fx_root, "rotation_degrees:y", 360.0, 0.58).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(ring, "scale", Vector3.ONE * 1.9, 0.58)
	tw.tween_property(ring.material_override, "albedo_color:a", 0.0, 0.58)
	for p: MeshInstance3D in pillars:
		tw.tween_property(p, "scale:y", 0.02, 0.58)
		tw.tween_property(p.material_override, "albedo_color:a", 0.0, 0.58)
	_track_motion_fx({"kind": "vortex_vfx", "root": fx_root, "tweens": [tw]})
	_schedule_cleanup(fx_root, 0.70)


## 6. Faceted cyan-gold Aegis dome pulse around Knight / Shield seat
static func play_shield_dome_pulse(parent: Node3D, seat_pos: Vector3, forged: bool) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	_ensure_reduced_motion_hook()
	var col: Color = Color(1.0, 0.86, 0.34) if forged else Color(0.38, 0.90, 1.0)
	if UiMotion.is_reduced_motion():
		_spawn_static_outline(parent, seat_pos + Vector3(0.0, 0.06, 0.0), col, 0.92 if forged else 0.78, 0.40)
		return
	var fx_root := Node3D.new()
	parent.add_child(fx_root)
	fx_root.global_position = seat_pos + Vector3(0.0, 0.12, 0.0)
	var dome := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.42
	sph.height = 0.72
	sph.radial_segments = 12
	sph.rings = 6
	dome.mesh = sph
	dome.material_override = _make_mat(col, 2.2, true, 0.42)
	dome.scale = Vector3.ONE * 0.35
	fx_root.add_child(dome)
	var tw: Tween = dome.create_tween().set_parallel(true)
	tw.tween_property(dome, "scale", Vector3.ONE * (1.28 if forged else 1.0), 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(dome.material_override, "albedo_color:a", 0.0, 0.55)
	if forged:
		Fx.gold_flakes(parent, seat_pos + Vector3(0.0, 0.25, 0.0), 22, 1.0)
	_track_motion_fx({"kind": "dome_vfx", "root": fx_root, "tweens": [tw]})
	_schedule_cleanup(fx_root, 0.65)


## 7. Gleaming silver-gold mirror prism + counter-beam back to attacker on Shield Reflect / Mirror Parry
static func play_shield_reflect_ricochet(parent: Node3D, defender_pos: Vector3, attacker_pos: Vector3) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	_ensure_reduced_motion_hook()
	if UiMotion.is_reduced_motion():
		_spawn_static_outline(parent, defender_pos + Vector3(0.0, 0.06, 0.0), Color(0.54, 0.95, 1.0), 0.85, 0.38)
		_spawn_static_outline(parent, attacker_pos + Vector3(0.0, 0.06, 0.0), Color(1.0, 0.88, 0.36), 0.88, 0.42)
		return
	var fx_root := Node3D.new()
	parent.add_child(fx_root)
	var prism := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.46, 0.52, 0.04)
	prism.mesh = bm
	prism.material_override = _make_mat(Color(0.75, 0.96, 1.0), 2.8, true, 0.85)
	var mid_p: Vector3 = defender_pos.lerp(attacker_pos, 0.22) + Vector3(0.0, 0.28, 0.0)
	fx_root.add_child(prism)
	prism.global_position = mid_p
	prism.look_at_from_position(mid_p, attacker_pos + Vector3(0.0, 0.28, 0.0), Vector3.UP)
	prism.scale = Vector3(0.2, 0.2, 0.2)
	var tw: Tween = prism.create_tween()
	tw.tween_property(prism, "scale", Vector3.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func():
		if is_instance_valid(parent) and not UiMotion.is_reduced_motion():
			Fx.beam(parent, mid_p, attacker_pos + Vector3(0.0, 0.24, 0.0), Color(0.54, 0.95, 1.0), 0.34)
			Fx.burst(parent, attacker_pos + Vector3(0.0, 0.24, 0.0), Color(1.0, 0.88, 0.36), 24, 1.5, 0.5, 0.032, 1.4, true, 160.0)
	)
	tw.tween_interval(0.24)
	tw.tween_property(prism, "scale", Vector3(0.01, 0.01, 0.01), 0.18)
	_track_motion_fx({"kind": "prism_vfx", "root": fx_root, "tweens": [tw]})
	_schedule_cleanup(fx_root, 0.68)


## 8. Crimson dueling tension ring tightening around Parry victim
static func play_parry_windup_arena(parent: Node3D, victim_pos: Vector3, center: Vector3) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	_ensure_reduced_motion_hook()
	if UiMotion.is_reduced_motion():
		_spawn_static_outline(parent, victim_pos + Vector3(0.0, 0.08, 0.0), Color(1.0, 0.24, 0.22), 1.05, 0.50)
		_spawn_static_outline(parent, center + Vector3(0.0, 0.04, 0.0), Color(1.0, 0.28, 0.24), 0.92, 0.45)
		return
	var fx_root := Node3D.new()
	parent.add_child(fx_root)
	fx_root.global_position = victim_pos + Vector3(0.0, 0.08, 0.0)
	var r: MeshInstance3D = _make_quad_ring(fx_root, Color(1.0, 0.24, 0.22), 1.45, 0.0)
	var tw: Tween = r.create_tween().set_parallel(true)
	tw.tween_property(r, "scale", Vector3.ONE * 0.45, 0.72).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(r, "rotation_degrees:y", -220.0, 0.72)
	tw.tween_property(r.material_override, "albedo_color:a", 0.0, 0.72)
	Fx.ring(parent, center + Vector3(0.0, 0.04, 0.0), Color(1.0, 0.28, 0.24), 1.2, 0.72, 0.07, 2.2, 7.0)
	_track_motion_fx({"kind": "parry_vfx", "root": fx_root, "tweens": [tw]})
	_schedule_cleanup(fx_root, 0.82)


## 9. Sweeping emerald-gold shockwave torus + beams to every rival seat for Prsi Overdrive
static func play_shed_overdrive_nova(parent: Node3D, caster_pos: Vector3, center: Vector3, target_positions: Array) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	_ensure_reduced_motion_hook()
	if UiMotion.is_reduced_motion():
		_spawn_static_outline(parent, caster_pos + Vector3(0.0, 0.06, 0.0), Color(0.45, 1.0, 0.66), 0.90, 0.45)
		_spawn_static_outline(parent, center + Vector3(0.0, 0.05, 0.0), Color(0.45, 1.0, 0.66), 1.15, 0.45)
		for tp_raw in target_positions:
			if tp_raw is Vector3:
				_spawn_static_outline(parent, (tp_raw as Vector3) + Vector3(0.0, 0.06, 0.0), Color(1.0, 0.86, 0.34), 0.82, 0.45)
		return
	var fx_root := Node3D.new()
	parent.add_child(fx_root)
	fx_root.global_position = center + Vector3(0.0, 0.06, 0.0)
	var ring: MeshInstance3D = _make_quad_ring(fx_root, Color(0.45, 1.0, 0.66), 0.7, 0.0)
	var tw: Tween = ring.create_tween().set_parallel(true)
	tw.tween_property(ring, "scale", Vector3.ONE * 3.4, 0.62).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(ring, "rotation_degrees:y", 240.0, 0.62)
	tw.tween_property(ring.material_override, "albedo_color:a", 0.0, 0.62)
	Fx.light_pillar(parent, caster_pos + Vector3(0.0, 0.1, 0.0), Color(0.45, 1.0, 0.66), 2.1, 0.85)
	for tp_raw in target_positions:
		if tp_raw is Vector3:
			var tp: Vector3 = tp_raw as Vector3
			Fx.beam(parent, center + Vector3(0.0, 0.16, 0.0), tp + Vector3(0.0, 0.22, 0.0), Color(0.45, 1.0, 0.66), 0.36)
			Fx.burst(parent, tp + Vector3(0.0, 0.22, 0.0), Color(1.0, 0.86, 0.34), 18, 1.3, 0.45, 0.030, 1.4, true, 150.0)
	_track_motion_fx({"kind": "nova_vfx", "root": fx_root, "tweens": [tw]})
	_schedule_cleanup(fx_root, 0.78)


## 10. Crimson blood-tax orbs streaming from deck to victim seat
static func play_blood_draw_siphon(parent: Node3D, deck_pos: Vector3, victim_pos: Vector3, count: int) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	_ensure_reduced_motion_hook()
	if UiMotion.is_reduced_motion():
		_spawn_static_outline(parent, victim_pos + Vector3(0.0, 0.08, 0.0), Color(0.96, 0.18, 0.24), 0.78, 0.40)
		return
	var fx_root := Node3D.new()
	parent.add_child(fx_root)
	var n_orbs: int = clampi(count, 2, 5)
	var orb_tweens: Array = []
	for i in range(n_orbs):
		var orb := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.048
		sm.height = 0.096
		orb.mesh = sm
		orb.material_override = _make_mat(Color(0.96, 0.14, 0.22), 2.8, true, 0.94)
		var p0: Vector3 = deck_pos + Vector3(0.0, 0.16, 0.0)
		var p1: Vector3 = victim_pos + Vector3(0.0, 0.24, 0.0)
		fx_root.add_child(orb)
		orb.global_position = p0
		var tw: Tween = orb.create_tween()
		tw.tween_interval(float(i) * 0.07)
		tw.tween_method(func(u: float):
			if not is_instance_valid(orb):
				return
			var p: Vector3 = p0.lerp(p1, u)
			p.y += sin(u * PI) * 0.32
			p.x += sin(u * PI * 2.0 + float(i)) * 0.12
			orb.global_position = p
		, 0.0, 1.0, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(orb, "scale", Vector3(0.01, 0.01, 0.01), 0.10)
		orb_tweens.append(tw)
	Fx.ring(parent, victim_pos + Vector3(0.0, 0.08, 0.0), Color(0.96, 0.18, 0.24), 0.65, 0.48, 0.05, 1.8, 6.0)
	_track_motion_fx({"kind": "siphon_vfx", "root": fx_root, "tweens": orb_tweens})
	_schedule_cleanup(fx_root, 0.72)


## 11. Swirling spectral lantern wisps rising from Ghost seat onto target
static func play_ghost_haunt_ritual(parent: Node3D, ghost_pos: Vector3, target_pos: Vector3) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	_ensure_reduced_motion_hook()
	if UiMotion.is_reduced_motion():
		_spawn_static_outline(parent, target_pos + Vector3(0.0, 0.10, 0.0), Color(0.45, 0.92, 1.0), 0.82, 0.42)
		return
	var fx_root := Node3D.new()
	parent.add_child(fx_root)
	var wisp_tweens: Array = []
	for i in range(4):
		var wisp := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.042
		sm.height = 0.084
		wisp.mesh = sm
		wisp.material_override = _make_mat(Color(0.42, 0.94, 1.0), 3.0, true, 0.90)
		fx_root.add_child(wisp)
		var p0: Vector3 = ghost_pos + Vector3(0.0, 0.20, 0.0)
		var p1: Vector3 = target_pos + Vector3(0.0, 0.26, 0.0)
		wisp.global_position = p0
		var tw: Tween = wisp.create_tween()
		tw.tween_interval(float(i) * 0.06)
		tw.tween_method(func(u: float):
			if not is_instance_valid(wisp):
				return
			var p: Vector3 = p0.lerp(p1, u)
			var ang: float = u * TAU * 1.5 + float(i) * (PI * 0.5)
			p += Vector3(cos(ang) * (1.0 - u) * 0.22, sin(u * PI) * 0.36, sin(ang) * (1.0 - u) * 0.22)
			wisp.global_position = p
		, 0.0, 1.0, 0.44)
		tw.tween_property(wisp, "scale", Vector3(0.01, 0.01, 0.01), 0.10)
		wisp_tweens.append(tw)
	Fx.ring(parent, target_pos + Vector3(0.0, 0.10, 0.0), Color(0.45, 0.92, 1.0), 0.76, 0.52, 0.05, 1.9, 6.0)
	_track_motion_fx({"kind": "ghost_vfx", "root": fx_root, "tweens": wisp_tweens})
	_schedule_cleanup(fx_root, 0.76)


## 12. Twin counter-rotating golden clockwork rings for Chronos Save
static func play_chronos_rewind_save(parent: Node3D, seat_pos: Vector3) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	_ensure_reduced_motion_hook()
	if UiMotion.is_reduced_motion():
		_spawn_static_outline(parent, seat_pos + Vector3(0.0, 0.10, 0.0), Color(1.0, 0.88, 0.34), 0.96, 0.48)
		return
	var fx_root := Node3D.new()
	parent.add_child(fx_root)
	fx_root.global_position = seat_pos + Vector3(0.0, 0.18, 0.0)
	var r1: MeshInstance3D = _make_quad_ring(fx_root, Color(1.0, 0.88, 0.34), 0.92, 0.0)
	var r2: MeshInstance3D = _make_quad_ring(fx_root, Color(0.46, 0.92, 1.0), 0.64, 30.0)
	var tw: Tween = fx_root.create_tween().set_parallel(true)
	tw.tween_property(r1, "rotation_degrees:y", -360.0, 0.85)
	tw.tween_property(r2, "rotation_degrees:y", 360.0, 0.85)
	tw.tween_property(r1, "scale", Vector3.ONE * 1.45, 0.85)
	tw.tween_property(r1.material_override, "albedo_color:a", 0.0, 0.85)
	tw.tween_property(r2.material_override, "albedo_color:a", 0.0, 0.85)
	Fx.gold_flakes(parent, seat_pos + Vector3(0.0, 0.24, 0.0), 28, 1.1)
	_track_motion_fx({"kind": "chronos_vfx", "root": fx_root, "tweens": [tw]})
	_schedule_cleanup(fx_root, 0.95)


## 13. Soaring celestial pillar + 4 orbiting monoliths for Grand Seal (Bankai)
static func play_bankai_arena_pillar(parent: Node3D, caster_pos: Vector3, aura_col: Color) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	_ensure_reduced_motion_hook()
	if UiMotion.is_reduced_motion():
		_spawn_static_outline(parent, caster_pos + Vector3(0.0, 0.08, 0.0), aura_col.lightened(0.25), 1.05, 0.50)
		return
	var fx_root := Node3D.new()
	parent.add_child(fx_root)
	fx_root.global_position = caster_pos + Vector3(0.0, 0.08, 0.0)
	Fx.light_pillar(parent, caster_pos + Vector3(0.0, 0.08, 0.0), aura_col, 2.4, 1.15)
	for k in range(4):
		var a: float = float(k) * PI * 0.5
		var mon := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.12, 0.28, 0.02)
		mon.mesh = bm
		mon.material_override = _make_mat(aura_col.lightened(0.25), 2.6, true, 0.92)
		var local_p := Vector3(cos(a) * 0.44, 0.22, sin(a) * 0.44)
		fx_root.add_child(mon)
		mon.position = local_p
		mon.look_at_from_position(fx_root.global_position + local_p, fx_root.global_position + Vector3(0.0, 0.22, 0.0), Vector3.UP)
	var tw: Tween = fx_root.create_tween().set_parallel(true)
	tw.tween_property(fx_root, "rotation_degrees:y", 360.0, 1.1)
	tw.tween_property(fx_root, "position:y", fx_root.position.y + 0.35, 1.1)
	tw.tween_property(fx_root, "scale", Vector3(0.05, 0.05, 0.05), 1.1)
	_track_motion_fx({"kind": "bankai_vfx", "root": fx_root, "tweens": [tw]})
	_schedule_cleanup(fx_root, 1.2)


## 14. Crisp directional 3D knockback & spring recovery on victim seat avatar
static func play_seat_hit_recoil(avatar_node: Node3D, from_pos: Vector3, to_pos: Vector3, intensity: float = 1.0, game_pace: String = "") -> void:
	if avatar_node == null or not is_instance_valid(avatar_node) or not avatar_node.is_inside_tree():
		return
	_ensure_reduced_motion_hook()
	if not avatar_node.has_meta("_mp_base_pos"):
		avatar_node.set_meta("_mp_base_pos", avatar_node.position)
	if not avatar_node.has_meta("_mp_base_rot"):
		avatar_node.set_meta("_mp_base_rot", avatar_node.rotation_degrees)
	cancel_seat_recoil(avatar_node)
	var base_pos: Vector3 = avatar_node.get_meta("_mp_base_pos") as Vector3
	var base_rot: Vector3 = avatar_node.get_meta("_mp_base_rot") as Vector3
	var hit_in_dur := UiMotion.pace_duration(0.09, game_pace)
	var recoil_dur := UiMotion.pace_duration(0.28, game_pace)
	avatar_node.set_meta("_mp_recoil_dur", hit_in_dur + recoil_dur)
	if UiMotion.is_reduced_motion():
		avatar_node.position = base_pos
		avatar_node.rotation_degrees = base_rot
		var parent_3d := avatar_node.get_parent() as Node3D
		if parent_3d != null and parent_3d.is_inside_tree():
			_spawn_static_outline(parent_3d, to_pos + Vector3(0.0, 0.05, 0.0), Color(1.0, 0.42, 0.28), 0.78, UiMotion.pace_duration(0.34, game_pace))
		return
	var push_dir: Vector3 = to_pos - from_pos
	push_dir.y = 0.0
	if push_dir.length_squared() < 0.001:
		push_dir = Vector3.BACK
	push_dir = push_dir.normalized()
	var amt: float = clampf(intensity, 0.5, 1.6)
	var aid := avatar_node.get_instance_id()
	var tw: Tween = avatar_node.create_tween()
	tw.tween_property(avatar_node, "position", base_pos + push_dir * (0.14 * amt) + Vector3(0.0, 0.06, 0.0), hit_in_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(avatar_node, "rotation_degrees", base_rot + Vector3(-12.0 * amt, 8.0 * amt, 0.0), hit_in_dur)
	tw.tween_property(avatar_node, "position", base_pos, recoil_dur).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(avatar_node, "rotation_degrees", base_rot, recoil_dur).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func():
		if _active_recoil_avatars.has(aid):
			_active_recoil_avatars.erase(aid)
	)
	_active_recoil_avatars[aid] = {"node": avatar_node, "tween": tw}
