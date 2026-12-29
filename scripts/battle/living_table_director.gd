class_name LivingTableDirector
extends Node3D
## Living Game Table Director for LIALO.
## Drives smooth material/shader transitions across historical eras, pooled & staggered
## perimeter prop staging by encounter tier (0..3), a dynamic turn/event rim pulse ring,
## and zero-allocation per-frame ambient motion honoring Reduced Motion.
## Strictly spawns ZERO Light3D nodes to preserve OpenGL 3.3's single-pass light budget.

const Config := preload("res://scripts/battle/living_table_config.gd")
const UiMotion := preload("res://scripts/ui/ui_motion.gd")
const Toon := preload("res://scripts/toon_style.gd")

const TRANS_MAT_DUR := 0.42
const PROP_STAGGER := 0.065
const PROP_DROP_DUR := 0.32
const PROP_HIDE_DUR := 0.20

var _active_era_id: String = "tavern"
var _active_stage_tier: int = 0
var _active_reaction_style: String = "hearth_ember"
var _active_stagger: float = PROP_STAGGER
var _boss_phase_two: bool = false
var _turn_is_player: bool = true
var _last_event: String = ""
var _pulse_boost: float = 0.0
var _pulse_color: Color = Color(0.96, 0.78, 0.34, 0.50)
var _compass_spin_vel: float = 0.0
var _compass_angle: float = 0.0

var _props_root: Node3D = null
var _era_prop_pools: Dictionary = {}       ## era_id -> Node3D
var _era_prop_records: Dictionary = {}     ## era_id -> Array[Dictionary]
var _active_records: Array[Dictionary] = []
var _compass_needles: Array[Node3D] = []
var _flame_meshes: Array[MeshInstance3D] = []
var _rune_mats: Array[StandardMaterial3D] = []

var _rim_ring: MeshInstance3D = null
var _rim_mat: StandardMaterial3D = null
var _mat_tween: Tween = null
var _prop_tweens: Array[Tween] = []
var _transition_seq: int = 0
var _is_transitioning: bool = false
var _last_blend_refs: Dictionary = {}
var _wood_blend_t: float = 1.0
var _leather_blend_t: float = 1.0
var _era_blend_t: float = 1.0
var _base_turn_player_col: Color = Color(0.96, 0.78, 0.34, 0.50)
var _base_turn_rival_col: Color = Color(0.82, 0.28, 0.26, 0.44)
var _event_accent_col: Color = Color(0.98, 0.76, 0.30, 1.0)


func _ready() -> void:
	name = "LivingTableDirector"
	_ensure_roots()


func _ensure_roots() -> void:
	if is_instance_valid(_props_root):
		return
	_props_root = Node3D.new()
	_props_root.name = "LivingTablePropsRoot"
	add_child(_props_root)

	_rim_ring = MeshInstance3D.new()
	_rim_ring.name = "TableLivingPulseRing"
	var tm := TorusMesh.new()
	tm.inner_radius = 1.315
	tm.outer_radius = 1.345
	tm.rings = 48
	tm.ring_segments = 8
	_rim_ring.mesh = tm
	_rim_ring.position = Vector3(0.0, 0.818, 0.0)
	_rim_ring.scale = Vector3(1.0, 0.22, 1.0)
	_rim_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	_rim_mat = StandardMaterial3D.new()
	_rim_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_rim_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_rim_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_rim_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_rim_mat.albedo_color = _base_turn_player_col
	_rim_ring.material_override = _rim_mat
	add_child(_rim_ring)


func configure_era(era_id: String, stage_tier: int, refs: Dictionary, instant: bool = false) -> void:
	_ensure_roots()
	var cfg := Config.get_theme(era_id)
	var theme_id := str(cfg.get("theme_id", "tavern"))
	var prev_era := _active_era_id
	_active_era_id = theme_id
	_active_stage_tier = clampi(stage_tier, 0, 3)
	_active_reaction_style = str(cfg.get("reaction_style", "hearth_ember"))
	_active_stagger = float(cfg.get("transition_stagger", PROP_STAGGER))
	_boss_phase_two = false
	_base_turn_player_col = cfg.get("turn_player_rim_col", Color(0.96, 0.78, 0.34, 0.50))
	_base_turn_rival_col = cfg.get("turn_rival_rim_col", Color(0.82, 0.28, 0.26, 0.44))
	_event_accent_col = cfg.get("event_accent_col", Color(0.98, 0.76, 0.30, 1.0))
	_pulse_color = _base_turn_player_col if _turn_is_player else _base_turn_rival_col

	var use_instant := instant or UiMotion.is_reduced_motion() or not is_inside_tree()
	_apply_table_materials(cfg, refs, use_instant)

	var use_log := bool(cfg.get("use_log_table", false))
	var hide_tavern_props := bool(cfg.get("hide_tavern_props", false))
	var toggle_cb := func(n: Variant, vis: bool) -> void:
		if is_instance_valid(n) and n is Node3D:
			(n as Node3D).visible = vis
	toggle_cb.call(refs.get("battle_table_glb"), not use_log)
	toggle_cb.call(refs.get("table_felt_mesh"), not use_log)
	toggle_cb.call(refs.get("pravek_log_table_root"), use_log)
	toggle_cb.call(refs.get("astrolabe_outer_fixed"), not use_log)
	toggle_cb.call(refs.get("astrolabe_rot_ring"), not use_log)
	toggle_cb.call(refs.get("brass_rim_batch"), not use_log)
	# Hide anachronistic medieval opponent sword / mug on non-Bohemia eras (preserves player sword skin & click areas)
	toggle_cb.call(refs.get("opp_sword_root"), not hide_tavern_props)
	toggle_cb.call(refs.get("tavern_mug_root"), not hide_tavern_props)

	if is_instance_valid(_rim_ring):
		_rim_ring.visible = not use_log

	_swap_era_props(prev_era, theme_id, cfg, use_instant)


func _apply_surface_shader_target(sm: ShaderMaterial, tex_path: String, col: Color, rough: float, metal: float, instant: bool, cur_t: float) -> void:
	var next_tex: Texture2D = Toon.tex(tex_path) if tex_path != "" else null
	var use_next := 1.0 if next_tex != null else 0.0
	if instant:
		if next_tex != null:
			sm.set_shader_parameter("tex_a", next_tex)
			sm.set_shader_parameter("tex_b", next_tex)
		sm.set_shader_parameter("use_tex_a", use_next)
		sm.set_shader_parameter("use_tex_b", use_next)
		sm.set_shader_parameter("col_a", col)
		sm.set_shader_parameter("col_b", col)
		sm.set_shader_parameter("rough_a", rough)
		sm.set_shader_parameter("rough_b", rough)
		sm.set_shader_parameter("metal_a", metal)
		sm.set_shader_parameter("metal_b", metal)
		sm.set_shader_parameter("blend_t", 1.0)
		return
	# Snapshot mid-flight interpolated state cleanly into slot A before switching slot B
	var t := clampf(cur_t, 0.0, 1.0)
	var ca: Color = sm.get_shader_parameter("col_a") if sm.get_shader_parameter("col_a") is Color else col
	var cb: Color = sm.get_shader_parameter("col_b") if sm.get_shader_parameter("col_b") is Color else col
	var ra: float = float(sm.get_shader_parameter("rough_a")) if sm.get_shader_parameter("rough_a") != null else rough
	var rb: float = float(sm.get_shader_parameter("rough_b")) if sm.get_shader_parameter("rough_b") != null else rough
	var ma: float = float(sm.get_shader_parameter("metal_a")) if sm.get_shader_parameter("metal_a") != null else metal
	var mb: float = float(sm.get_shader_parameter("metal_b")) if sm.get_shader_parameter("metal_b") != null else metal
	var ua: float = float(sm.get_shader_parameter("use_tex_a")) if sm.get_shader_parameter("use_tex_a") != null else use_next
	var ub: float = float(sm.get_shader_parameter("use_tex_b")) if sm.get_shader_parameter("use_tex_b") != null else use_next
	var tb = sm.get_shader_parameter("tex_b")
	if tb != null:
		sm.set_shader_parameter("tex_a", tb)
	sm.set_shader_parameter("use_tex_a", lerpf(ua, ub, t))
	sm.set_shader_parameter("col_a", ca.lerp(cb, t))
	sm.set_shader_parameter("rough_a", lerpf(ra, rb, t))
	sm.set_shader_parameter("metal_a", lerpf(ma, mb, t))
	if next_tex != null:
		sm.set_shader_parameter("tex_b", next_tex)
	sm.set_shader_parameter("use_tex_b", use_next)
	sm.set_shader_parameter("col_b", col)
	sm.set_shader_parameter("rough_b", rough)
	sm.set_shader_parameter("metal_b", metal)
	sm.set_shader_parameter("blend_t", 0.0)


func _apply_table_materials(cfg: Dictionary, refs: Dictionary, instant: bool) -> void:
	_last_blend_refs = refs
	var wood_raw = refs.get("wood_mat")
	var leather_raw = refs.get("leather_mat")
	var wood_sm := wood_raw as ShaderMaterial
	var leather_sm := leather_raw as ShaderMaterial
	var wood_m := wood_raw as StandardMaterial3D
	var leather_m := leather_raw as StandardMaterial3D
	var brass_m := refs.get("brass_mat") as StandardMaterial3D
	var iron_m := refs.get("iron_mat") as StandardMaterial3D
	var felt_m := refs.get("felt_mat") as ShaderMaterial

	var wood_tex_p := str(cfg.get("wood_tex", ""))
	var leather_tex_p := str(cfg.get("leather_tex", ""))
	var target_ox := float(cfg.get("felt_use_oxblood", 0.0))
	var target_es := float(cfg.get("felt_era_style", 0.0))

	if _mat_tween != null and _mat_tween.is_valid():
		_mat_tween.kill()
		_mat_tween = null

	_transition_seq += 1
	var my_seq := _transition_seq

	if wood_sm != null:
		_apply_surface_shader_target(wood_sm, wood_tex_p, cfg["wood_color"], float(cfg["wood_roughness"]), float(cfg["wood_metallic"]), instant, _wood_blend_t)
	elif wood_m != null and wood_tex_p != "":
		wood_m.albedo_texture = Toon.tex(wood_tex_p)
	if leather_sm != null:
		_apply_surface_shader_target(leather_sm, leather_tex_p, cfg["leather_color"], float(cfg["leather_roughness"]), 0.06, instant, _leather_blend_t)
	elif leather_m != null:
		leather_m.albedo_texture = Toon.tex(leather_tex_p) if leather_tex_p != "" else null

	if instant:
		_wood_blend_t = 1.0
		_leather_blend_t = 1.0
		_era_blend_t = 1.0
		_is_transitioning = false
		if wood_m != null:
			wood_m.albedo_color = cfg["wood_color"]
			wood_m.roughness = float(cfg["wood_roughness"])
			wood_m.metallic = float(cfg["wood_metallic"])
		if leather_m != null:
			leather_m.albedo_color = cfg["leather_color"]
			leather_m.roughness = float(cfg["leather_roughness"])
		if brass_m != null:
			brass_m.albedo_color = cfg["brass_color"]
			brass_m.roughness = float(cfg["brass_roughness"])
			brass_m.metallic = float(cfg["brass_metallic"])
		if iron_m != null:
			iron_m.albedo_color = cfg["iron_color"]
			iron_m.roughness = float(cfg["iron_roughness"])
			iron_m.metallic = float(cfg["iron_metallic"])
		if felt_m != null:
			felt_m.set_shader_parameter("prev_use_oxblood_tex", target_ox)
			felt_m.set_shader_parameter("prev_era_style", target_es)
			felt_m.set_shader_parameter("use_oxblood_tex", target_ox)
			felt_m.set_shader_parameter("era_style", target_es)
			felt_m.set_shader_parameter("era_blend", 1.0)
			felt_m.set_shader_parameter("base_cloth_col", cfg["felt_base_col"])
			felt_m.set_shader_parameter("inlay_gold_col", cfg["felt_inlay_col"])
			felt_m.set_shader_parameter("trim_border_col", cfg["felt_trim_col"])
		return

	# Snapshot previous felt style cleanly for crossfading (even on mid-flight interruptions)
	if felt_m != null:
		var prev_ox := float(felt_m.get_shader_parameter("use_oxblood_tex")) if felt_m.get_shader_parameter("use_oxblood_tex") != null else target_ox
		var prev_es := float(felt_m.get_shader_parameter("era_style")) if felt_m.get_shader_parameter("era_style") != null else target_es
		felt_m.set_shader_parameter("prev_use_oxblood_tex", prev_ox)
		felt_m.set_shader_parameter("prev_era_style", prev_es)
		felt_m.set_shader_parameter("use_oxblood_tex", target_ox)
		felt_m.set_shader_parameter("era_style", target_es)
		felt_m.set_shader_parameter("era_blend", 0.0)

	_wood_blend_t = 0.0
	_leather_blend_t = 0.0
	_era_blend_t = 0.0
	_is_transitioning = true

	var dur := UiMotion.pace_duration(TRANS_MAT_DUR)
	_mat_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	if wood_sm != null:
		_mat_tween.tween_method(func(t: float) -> void:
			_wood_blend_t = t
			if wood_sm != null: wood_sm.set_shader_parameter("blend_t", t),
			0.0, 1.0, dur)
	elif wood_m != null:
		_mat_tween.tween_property(wood_m, "albedo_color", cfg["wood_color"], dur)
		_mat_tween.tween_property(wood_m, "roughness", float(cfg["wood_roughness"]), dur)
		_mat_tween.tween_property(wood_m, "metallic", float(cfg["wood_metallic"]), dur)
	if leather_sm != null:
		_mat_tween.tween_method(func(t: float) -> void:
			_leather_blend_t = t
			if leather_sm != null: leather_sm.set_shader_parameter("blend_t", t),
			0.0, 1.0, dur)
	elif leather_m != null:
		_mat_tween.tween_property(leather_m, "albedo_color", cfg["leather_color"], dur)
		_mat_tween.tween_property(leather_m, "roughness", float(cfg["leather_roughness"]), dur)
	if brass_m != null:
		_mat_tween.tween_property(brass_m, "albedo_color", cfg["brass_color"], dur)
		_mat_tween.tween_property(brass_m, "roughness", float(cfg["brass_roughness"]), dur)
		_mat_tween.tween_property(brass_m, "metallic", float(cfg["brass_metallic"]), dur)
	if iron_m != null:
		_mat_tween.tween_property(iron_m, "albedo_color", cfg["iron_color"], dur)
		_mat_tween.tween_property(iron_m, "roughness", float(cfg["iron_roughness"]), dur)
		_mat_tween.tween_property(iron_m, "metallic", float(cfg["iron_metallic"]), dur)
	if felt_m != null:
		_mat_tween.tween_method(func(t: float) -> void:
			_era_blend_t = t
			if felt_m != null: felt_m.set_shader_parameter("era_blend", t),
			0.0, 1.0, dur)
		_mat_tween.tween_method(func(c: Color) -> void:
			if felt_m != null: felt_m.set_shader_parameter("base_cloth_col", c),
			felt_m.get_shader_parameter("base_cloth_col") if felt_m.get_shader_parameter("base_cloth_col") is Color else cfg["felt_base_col"],
			cfg["felt_base_col"], dur)
		_mat_tween.tween_method(func(c: Color) -> void:
			if felt_m != null: felt_m.set_shader_parameter("inlay_gold_col", c),
			felt_m.get_shader_parameter("inlay_gold_col") if felt_m.get_shader_parameter("inlay_gold_col") is Color else cfg["felt_inlay_col"],
			cfg["felt_inlay_col"], dur)
		_mat_tween.tween_method(func(c: Color) -> void:
			if felt_m != null: felt_m.set_shader_parameter("trim_border_col", c),
			felt_m.get_shader_parameter("trim_border_col") if felt_m.get_shader_parameter("trim_border_col") is Color else cfg["felt_trim_col"],
			cfg["felt_trim_col"], dur)
	_mat_tween.chain().tween_callback(func() -> void:
		if _transition_seq == my_seq:
			_wood_blend_t = 1.0
			_leather_blend_t = 1.0
			_era_blend_t = 1.0
			_is_transitioning = false
	)


func _kill_prop_tweens() -> void:
	for tw in _prop_tweens:
		if tw != null and tw.is_valid():
			tw.kill()
	_prop_tweens.clear()


func _swap_era_props(prev_era: String, next_era: String, cfg: Dictionary, instant: bool) -> void:
	_kill_prop_tweens()

	# Phase 1: Retreating outgoing props lift, twist (+24 deg), and shrink smoothly
	var phase2_delay := 0.0
	for k in _era_prop_pools.keys():
		var ek := str(k)
		var pool_n := _era_prop_pools[ek] as Node3D
		if not is_instance_valid(pool_n) or ek == next_era:
			continue
		if instant or ek != prev_era:
			pool_n.visible = false
			for r_hide in _era_prop_records.get(ek, []):
				var rh := (r_hide as Dictionary).get("node") as Node3D
				if is_instance_valid(rh):
					rh.position = (r_hide as Dictionary)["base_pos"]
					rh.rotation_degrees = (r_hide as Dictionary)["base_rot"]
					rh.scale = (r_hide as Dictionary)["base_scale"]
		else:
			phase2_delay = PROP_HIDE_DUR * 0.72
			var hide_tw := create_tween().set_parallel(true)
			for ch in pool_n.get_children():
				if ch is Node3D:
					var c3 := ch as Node3D
					hide_tw.tween_property(c3, "position:y", c3.position.y + 0.14, PROP_HIDE_DUR).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
					hide_tw.tween_property(c3, "rotation_degrees:y", c3.rotation_degrees.y + 24.0, PROP_HIDE_DUR).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
					hide_tw.tween_property(c3, "scale", Vector3.ONE * 0.01, PROP_HIDE_DUR).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			hide_tw.chain().tween_callback(func() -> void:
				if is_instance_valid(pool_n) and _active_era_id != ek:
					pool_n.visible = false
					for r_rst in _era_prop_records.get(ek, []):
						var rr := (r_rst as Dictionary).get("node") as Node3D
						if is_instance_valid(rr):
							rr.position = (r_rst as Dictionary)["base_pos"]
							rr.rotation_degrees = (r_rst as Dictionary)["base_rot"]
							rr.scale = (r_rst as Dictionary)["base_scale"]
			)
			_prop_tweens.append(hide_tw)

	# Build & cache pool for target era once
	var next_pool := _ensure_era_prop_pool(next_era, cfg)
	next_pool.visible = true
	_active_records.clear()
	_compass_needles.clear()
	_flame_meshes.clear()
	_rune_mats.clear()

	var recs: Array = _era_prop_records.get(next_era, [])
	var shown_idx := 0
	for r_v in recs:
		var rec := r_v as Dictionary
		var nd := rec.get("node") as Node3D
		if not is_instance_valid(nd):
			continue
		var min_t := int(rec.get("min_stage_tier", 0))
		var eligible := (min_t <= _active_stage_tier)
		nd.visible = eligible
		if not eligible:
			continue
		var bp: Vector3 = rec["base_pos"]
		var bs: Vector3 = rec["base_scale"]
		var br: Vector3 = rec["base_rot"]
		nd.rotation_degrees = br
		_active_records.append(rec)
		var needle := rec.get("needle") as Node3D
		if is_instance_valid(needle):
			_compass_needles.append(needle)
		var fl := rec.get("flame") as MeshInstance3D
		if is_instance_valid(fl):
			_flame_meshes.append(fl)
		var rm := rec.get("rune_mat") as StandardMaterial3D
		if rm != null:
			_rune_mats.append(rm)

		if instant:
			nd.position = bp
			nd.rotation_degrees = br
			nd.scale = bs
		else:
			nd.position = bp + Vector3(0.0, 0.20, 0.0)
			nd.rotation_degrees = br + Vector3(0.0, -28.0, 0.0)
			nd.scale = bs * 0.04
			var delay_s := phase2_delay + float(shown_idx) * _active_stagger
			var tw := create_tween().set_parallel(true)
			tw.tween_property(nd, "position", bp, UiMotion.pace_duration(PROP_DROP_DUR)).set_delay(delay_s).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_property(nd, "rotation_degrees", br, UiMotion.pace_duration(PROP_DROP_DUR)).set_delay(delay_s).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			tw.tween_property(nd, "scale", bs, UiMotion.pace_duration(PROP_DROP_DUR)).set_delay(delay_s).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			_prop_tweens.append(tw)
		shown_idx += 1


func _ensure_era_prop_pool(era_id: String, cfg: Dictionary) -> Node3D:
	if _era_prop_pools.has(era_id):
		var cached := _era_prop_pools[era_id] as Node3D
		if is_instance_valid(cached):
			return cached

	var pool := Node3D.new()
	pool.name = "EraProps_" + era_id
	_props_root.add_child(pool)
	var records: Array[Dictionary] = []

	var props_def: Array = cfg.get("props", [])
	for pd_v in props_def:
		var pd := pd_v as Dictionary
		var pos: Vector3 = pd.get("pos", Vector3(-1.08, 0.816, -0.2))
		var rot_d: Vector3 = pd.get("rot_deg", Vector3.ZERO)
		var sc_f := float(pd.get("scale", 1.0))
		var kind := str(pd.get("kind", "marble_plinth"))
		var col_p: Color = pd.get("color_primary", Color(0.7, 0.65, 0.55))
		var col_a: Color = pd.get("color_accent", Color(0.96, 0.78, 0.30))

		var built := _build_prop(kind, col_p, col_a)
		var root_n := built["node"] as Node3D
		root_n.name = str(pd.get("id", kind))
		root_n.position = pos
		root_n.rotation_degrees = rot_d
		root_n.scale = Vector3.ONE * sc_f
		pool.add_child(root_n)

		records.append({
			"id": str(pd.get("id", kind)),
			"kind": kind,
			"node": root_n,
			"base_pos": pos,
			"base_rot": rot_d,
			"base_scale": Vector3.ONE * sc_f,
			"min_stage_tier": int(pd.get("min_stage_tier", 0)),
			"needle": built.get("needle"),
			"flame": built.get("flame"),
			"rune_mat": built.get("rune_mat"),
			"base_accent": col_a,
		})

	_era_prop_pools[era_id] = pool
	_era_prop_records[era_id] = records
	return pool


func _make_prop_mat(col: Color, rough: float = 0.72, metal: float = 0.12, emissive: bool = false, em_energy: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	if emissive:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = em_energy
	return m


func _build_prop(kind: String, col_p: Color, col_a: Color) -> Dictionary:
	var root_n := Node3D.new()
	var out := {"node": root_n, "needle": null, "flame": null, "rune_mat": null}
	var prim := _make_prop_mat(col_p, 0.68, 0.18)
	var acc := _make_prop_mat(col_a, 0.34, 0.72)

	match kind:
		"flint_cluster":
			for i in range(3):
				var mi := MeshInstance3D.new()
				var cm := CylinderMesh.new()
				cm.top_radius = 0.022 + float(i) * 0.008
				cm.bottom_radius = 0.045
				cm.height = 0.042 + float(i) * 0.012
				cm.radial_segments = 6
				mi.mesh = cm
				mi.position = Vector3((float(i) - 1.0) * 0.052, cm.height * 0.5, (float(i % 2) - 0.5) * 0.04)
				mi.rotation_degrees = Vector3(4.0 * i, 35.0 * i, -6.0)
				mi.material_override = prim
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				root_n.add_child(mi)
			var emb_m := _make_prop_mat(col_a, 0.5, 0.0, true, 1.35)
			var emb := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.018
			sm.height = 0.022
			emb.mesh = sm
			emb.position = Vector3(0.0, 0.025, 0.0)
			emb.material_override = emb_m
			emb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root_n.add_child(emb)
			out["rune_mat"] = emb_m
		"ivory_totem", "mini_obelisk":
			var base := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.088, 0.024, 0.088)
			base.mesh = bm
			base.position = Vector3(0, 0.012, 0)
			base.material_override = prim
			base.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root_n.add_child(base)
			var shaft := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.014
			cm.bottom_radius = 0.032
			cm.height = 0.145
			cm.radial_segments = 4 if kind == "mini_obelisk" else 8
			shaft.mesh = cm
			shaft.position = Vector3(0, 0.095, 0)
			shaft.material_override = prim
			shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root_n.add_child(shaft)
			var cap_m := _make_prop_mat(col_a, 0.30, 0.85, true, 0.55)
			var cap := MeshInstance3D.new()
			var cap_mesh := CylinderMesh.new()
			cap_mesh.top_radius = 0.002
			cap_mesh.bottom_radius = 0.022
			cap_mesh.height = 0.042
			cap_mesh.radial_segments = 4
			cap.mesh = cap_mesh
			cap.position = Vector3(0, 0.184, 0)
			cap.material_override = cap_m
			cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root_n.add_child(cap)
			out["rune_mat"] = cap_m
		"norse_runestone", "bone_rune_talisman":
			var stone := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.092, 0.165, 0.036)
			stone.mesh = bm
			stone.position = Vector3(0, 0.082, 0)
			stone.material_override = prim
			stone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root_n.add_child(stone)
			var rune_m := _make_prop_mat(col_a, 0.25, 0.1, true, 1.15)
			var glyph := MeshInstance3D.new()
			var gm := BoxMesh.new()
			gm.size = Vector3(0.016, 0.11, 0.042)
			glyph.mesh = gm
			glyph.position = Vector3(0, 0.088, 0)
			glyph.material_override = rune_m
			glyph.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root_n.add_child(glyph)
			var bar := MeshInstance3D.new()
			var gbar := BoxMesh.new()
			gbar.size = Vector3(0.056, 0.014, 0.042)
			bar.mesh = gbar
			bar.position = Vector3(0, 0.105, 0)
			bar.rotation_degrees = Vector3(0, 0, 22)
			bar.material_override = rune_m
			bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root_n.add_child(bar)
			out["rune_mat"] = rune_m
		"compass_dial":
			var rim := MeshInstance3D.new()
			var tm := TorusMesh.new()
			tm.inner_radius = 0.052
			tm.outer_radius = 0.068
			tm.rings = 20
			tm.ring_segments = 8
			rim.mesh = tm
			rim.position = Vector3(0, 0.018, 0)
			rim.material_override = prim
			rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root_n.add_child(rim)
			var face := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.056
			cm.bottom_radius = 0.058
			cm.height = 0.018
			cm.radial_segments = 18
			face.mesh = cm
			face.position = Vector3(0, 0.009, 0)
			face.material_override = _make_prop_mat(Color(0.90, 0.84, 0.70), 0.76, 0.04)
			face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root_n.add_child(face)
			var needle_piv := Node3D.new()
			needle_piv.position = Vector3(0, 0.025, 0)
			root_n.add_child(needle_piv)
			var needle_m := _make_prop_mat(col_a, 0.25, 0.65, true, 0.65)
			var needle := MeshInstance3D.new()
			var nm := BoxMesh.new()
			nm.size = Vector3(0.012, 0.008, 0.088)
			needle.mesh = nm
			needle.material_override = needle_m
			needle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			needle_piv.add_child(needle)
			out["needle"] = needle_piv
			out["rune_mat"] = needle_m
		"oil_cup_flame", "banker_lamp":
			var cup := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.052 if kind == "oil_cup_flame" else 0.072
			cm.bottom_radius = 0.036
			cm.height = 0.058 if kind == "oil_cup_flame" else 0.028
			cm.radial_segments = 14
			cup.mesh = cm
			cup.position = Vector3(0, cm.height * 0.5, 0)
			cup.material_override = prim
			cup.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root_n.add_child(cup)
			var fm := _make_prop_mat(col_a, 0.2, 0.0, true, 1.55)
			var flame := MeshInstance3D.new()
			if kind == "oil_cup_flame":
				var fmesh := SphereMesh.new()
				fmesh.radius = 0.022
				fmesh.height = 0.056
				flame.mesh = fmesh
				flame.position = Vector3(0, 0.078, 0)
			else:
				var stem := MeshInstance3D.new()
				var stm := CylinderMesh.new()
				stm.top_radius = 0.010; stm.bottom_radius = 0.012; stm.height = 0.14
				stem.mesh = stm
				stem.position = Vector3(0, 0.095, 0)
				stem.material_override = prim
				stem.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				root_n.add_child(stem)
				var shade := BoxMesh.new()
				shade.size = Vector3(0.115, 0.044, 0.068)
				flame.mesh = shade
				flame.position = Vector3(0, 0.172, 0)
			flame.material_override = fm
			flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root_n.add_child(flame)
			out["flame"] = flame
			out["rune_mat"] = fm
		"scroll_inkpot", "folio_stand":
			var body := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.145, 0.032, 0.105) if kind == "folio_stand" else Vector3(0.155, 0.022, 0.048)
			body.mesh = bm
			body.position = Vector3(0, bm.size.y * 0.5, 0)
			body.rotation_degrees = Vector3(14.0 if kind == "folio_stand" else 0.0, 0.0, 0.0)
			body.material_override = prim
			body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root_n.add_child(body)
			var pot := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.022; cm.bottom_radius = 0.028; cm.height = 0.044
			pot.mesh = cm
			pot.position = Vector3(0.065, 0.022, 0.055)
			pot.material_override = _make_prop_mat(col_a, 0.25, 0.35, true, 0.45)
			pot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root_n.add_child(pot)
			out["rune_mat"] = pot.material_override as StandardMaterial3D
		"coin_stack":
			for ci in range(4):
				var coin := MeshInstance3D.new()
				var cm := CylinderMesh.new()
				cm.top_radius = 0.036; cm.bottom_radius = 0.036; cm.height = 0.014; cm.radial_segments = 14
				coin.mesh = cm
				coin.position = Vector3(float(ci % 2) * 0.008, 0.007 + float(ci) * 0.015, float(ci) * 0.003)
				coin.material_override = prim if (ci % 2 == 0) else acc
				coin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				root_n.add_child(coin)
		"scarab_plinth", "marble_plinth", "wax_seal_stamp":
			var pl := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.092, 0.042, 0.092) if kind != "wax_seal_stamp" else Vector3(0.064, 0.028, 0.064)
			pl.mesh = bm
			pl.position = Vector3(0, bm.size.y * 0.5, 0)
			pl.material_override = prim
			pl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root_n.add_child(pl)
			var top := MeshInstance3D.new()
			var tm := SphereMesh.new()
			tm.radius = 0.030; tm.height = 0.042
			top.mesh = tm
			top.position = Vector3(0, 0.062, 0)
			var top_m := _make_prop_mat(col_a, 0.28, 0.78, true, 0.35)
			top.material_override = top_m
			top.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root_n.add_child(top)
			out["rune_mat"] = top_m
		"spyglass", "drinking_horn", "herb_pouch":
			var piece := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.018; cm.bottom_radius = 0.036; cm.height = 0.165; cm.radial_segments = 12
			piece.mesh = cm
			piece.position = Vector3(0, 0.036, 0)
			piece.rotation_degrees = Vector3(0, 0, 82)
			piece.material_override = prim
			piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root_n.add_child(piece)
			var band := MeshInstance3D.new()
			var bcm := CylinderMesh.new()
			bcm.top_radius = 0.030; bcm.bottom_radius = 0.030; bcm.height = 0.020; bcm.radial_segments = 12
			band.mesh = bcm
			band.position = Vector3(-0.02, 0.032, 0)
			band.rotation_degrees = Vector3(0, 0, 82)
			band.material_override = acc
			band.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root_n.add_child(band)
		"mammoth_tusk_arch":
			for sx in [-0.038, 0.038]:
				var tusk := MeshInstance3D.new()
				var tm := CylinderMesh.new()
				tm.top_radius = 0.006; tm.bottom_radius = 0.018; tm.height = 0.15; tm.radial_segments = 10
				tusk.mesh = tm
				tusk.position = Vector3(sx, 0.072, 0)
				tusk.rotation_degrees = Vector3(0, 0, -24.0 if sx < 0 else 24.0)
				tusk.material_override = prim
				tusk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				root_n.add_child(tusk)
			var bead_m := _make_prop_mat(col_a, 0.35, 0.25, true, 0.85)
			var bead := MeshInstance3D.new()
			var bm := SphereMesh.new(); bm.radius = 0.016; bm.height = 0.024
			bead.mesh = bm; bead.position = Vector3(0, 0.092, 0); bead.material_override = bead_m
			bead.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root_n.add_child(bead); out["rune_mat"] = bead_m
		"laurel_trophy":
			var pl := MeshInstance3D.new()
			var pbm := BoxMesh.new(); pbm.size = Vector3(0.088, 0.036, 0.088)
			pl.mesh = pbm; pl.position = Vector3(0, 0.018, 0); pl.material_override = _make_prop_mat(Color(0.76, 0.72, 0.66), 0.70, 0.06)
			pl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; root_n.add_child(pl)
			var wreath := MeshInstance3D.new()
			var wm := TorusMesh.new(); wm.inner_radius = 0.034; wm.outer_radius = 0.046; wm.rings = 18; wm.ring_segments = 8
			wreath.mesh = wm; wreath.position = Vector3(0, 0.082, 0); wreath.rotation_degrees = Vector3(90, 0, 0)
			wreath.material_override = prim; wreath.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root_n.add_child(wreath)
			var gem_m := _make_prop_mat(col_a, 0.24, 0.65, true, 0.72)
			var gem := MeshInstance3D.new()
			var gm := SphereMesh.new(); gm.radius = 0.016; gm.height = 0.024
			gem.mesh = gm; gem.position = Vector3(0, 0.046, 0); gem.material_override = gem_m
			gem.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root_n.add_child(gem); out["rune_mat"] = gem_m
		"dragon_prow_cleat":
			var plinth := MeshInstance3D.new()
			var pbm := BoxMesh.new(); pbm.size = Vector3(0.11, 0.028, 0.048)
			plinth.mesh = pbm; plinth.position = Vector3(0, 0.014, 0); plinth.material_override = prim
			plinth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; root_n.add_child(plinth)
			var neck := MeshInstance3D.new()
			var nm := BoxMesh.new(); nm.size = Vector3(0.034, 0.135, 0.028)
			neck.mesh = nm; neck.position = Vector3(0.02, 0.085, 0); neck.rotation_degrees = Vector3(0, 0, -24)
			neck.material_override = prim; neck.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; root_n.add_child(neck)
			var eye_m := _make_prop_mat(col_a, 0.22, 0.75, true, 0.95)
			var snout := MeshInstance3D.new()
			var sm := BoxMesh.new(); sm.size = Vector3(0.055, 0.024, 0.032)
			snout.mesh = sm; snout.position = Vector3(0.042, 0.145, 0); snout.material_override = eye_m
			snout.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root_n.add_child(snout); out["rune_mat"] = eye_m
		"poker_chip_rack":
			var tray := MeshInstance3D.new()
			var tbm := BoxMesh.new(); tbm.size = Vector3(0.135, 0.018, 0.068)
			tray.mesh = tbm; tray.position = Vector3(0, 0.009, 0); tray.material_override = _make_prop_mat(Color(0.18, 0.12, 0.08), 0.56, 0.10)
			tray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; root_n.add_child(tray)
			for ci in range(4):
				var ch := MeshInstance3D.new()
				var cm := CylinderMesh.new(); cm.top_radius = 0.024; cm.bottom_radius = 0.024; cm.height = 0.010; cm.radial_segments = 14
				ch.mesh = cm; ch.position = Vector3(-0.042 + float(ci) * 0.028, 0.032, 0); ch.rotation_degrees = Vector3(0, 0, 90)
				ch.material_override = prim if ci % 2 == 0 else acc
				ch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; root_n.add_child(ch)
		"inti_sundial":
			var slab := MeshInstance3D.new()
			var sm := BoxMesh.new(); sm.size = Vector3(0.115, 0.034, 0.115)
			slab.mesh = sm; slab.position = Vector3(0, 0.017, 0); slab.material_override = prim
			slab.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; root_n.add_child(slab)
			var gnomon := MeshInstance3D.new()
			var gm := CylinderMesh.new(); gm.top_radius = 0.010; gm.bottom_radius = 0.026; gm.height = 0.098; gm.radial_segments = 4
			gnomon.mesh = gm; gnomon.position = Vector3(0, 0.072, 0); gnomon.material_override = prim
			gnomon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; root_n.add_child(gnomon)
			var ring_m := _make_prop_mat(col_a, 0.24, 0.88, true, 0.72)
			var sun_r := MeshInstance3D.new()
			var rm := TorusMesh.new(); rm.inner_radius = 0.036; rm.outer_radius = 0.048; rm.rings = 18; rm.ring_segments = 8
			sun_r.mesh = rm; sun_r.position = Vector3(0, 0.036, 0); sun_r.material_override = ring_m
			sun_r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root_n.add_child(sun_r); out["rune_mat"] = ring_m
		"quipu_cord":
			var bar := MeshInstance3D.new()
			var bm := CylinderMesh.new(); bm.top_radius = 0.008; bm.bottom_radius = 0.008; bm.height = 0.135; bm.radial_segments = 8
			bar.mesh = bm; bar.position = Vector3(0, 0.022, 0); bar.rotation_degrees = Vector3(0, 0, 90)
			bar.material_override = acc; bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; root_n.add_child(bar)
			for qi in range(4):
				var cord := MeshInstance3D.new()
				var cm := CylinderMesh.new(); cm.top_radius = 0.006; cm.bottom_radius = 0.005; cm.height = 0.068 + float(qi % 2) * 0.018
				cord.mesh = cm; cord.position = Vector3(-0.042 + float(qi) * 0.028, 0.012, 0.038); cord.rotation_degrees = Vector3(90, 0, 0)
				cord.material_override = prim if qi % 2 == 0 else acc
				cord.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; root_n.add_child(cord)
		"katana_stand":
			for sx in [-0.058, 0.058]:
				var post := MeshInstance3D.new()
				var pm := BoxMesh.new(); pm.size = Vector3(0.018, 0.095, 0.042)
				post.mesh = pm; post.position = Vector3(sx, 0.048, 0); post.material_override = prim
				post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; root_n.add_child(post)
			var blade := MeshInstance3D.new()
			var blm := BoxMesh.new(); blm.size = Vector3(0.185, 0.014, 0.012)
			blade.mesh = blm; blade.position = Vector3(0, 0.088, 0); blade.material_override = _make_prop_mat(Color(0.76, 0.78, 0.82), 0.24, 0.90)
			blade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; root_n.add_child(blade)
			var hilt := MeshInstance3D.new()
			var hm := BoxMesh.new(); hm.size = Vector3(0.048, 0.018, 0.020)
			hilt.mesh = hm; hilt.position = Vector3(-0.072, 0.088, 0); hilt.material_override = acc
			hilt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; root_n.add_child(hilt)
		"tea_censer", "stone_lantern":
			var base_l := MeshInstance3D.new()
			var lcm := CylinderMesh.new(); lcm.top_radius = 0.036; lcm.bottom_radius = 0.044; lcm.height = 0.055 if kind == "tea_censer" else 0.088; lcm.radial_segments = 6 if kind == "stone_lantern" else 14
			base_l.mesh = lcm; base_l.position = Vector3(0, lcm.height * 0.5, 0); base_l.material_override = prim
			base_l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; root_n.add_child(base_l)
			var gm_m := _make_prop_mat(col_a, 0.30, 0.05, true, 1.05)
			var glow := MeshInstance3D.new()
			var sp := SphereMesh.new(); sp.radius = 0.020; sp.height = 0.032
			glow.mesh = sp; glow.position = Vector3(0, lcm.height + 0.018, 0); glow.material_override = gm_m
			glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; root_n.add_child(glow)
			out["flame"] = glow; out["rune_mat"] = gm_m
			if kind == "stone_lantern":
				var cap := MeshInstance3D.new()
				var cm := CylinderMesh.new(); cm.top_radius = 0.010; cm.bottom_radius = 0.052; cm.height = 0.036; cm.radial_segments = 6
				cap.mesh = cm; cap.position = Vector3(0, lcm.height + 0.048, 0); cap.material_override = prim
				cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; root_n.add_child(cap)
		"pounamu_tiki":
			var stand := MeshInstance3D.new()
			var sbm := BoxMesh.new(); sbm.size = Vector3(0.068, 0.022, 0.052)
			stand.mesh = sbm; stand.position = Vector3(0, 0.011, 0); stand.material_override = _make_prop_mat(Color(0.28, 0.18, 0.12), 0.78, 0.04)
			stand.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; root_n.add_child(stand)
			var jm := _make_prop_mat(col_a, 0.28, 0.22, true, 0.52)
			var fig := MeshInstance3D.new()
			var fm := BoxMesh.new(); fm.size = Vector3(0.048, 0.095, 0.022)
			fig.mesh = fm; fig.position = Vector3(0, 0.068, 0); fig.material_override = prim
			fig.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; root_n.add_child(fig)
			var eye := MeshInstance3D.new()
			var em := TorusMesh.new(); em.inner_radius = 0.012; em.outer_radius = 0.020; em.rings = 14; em.ring_segments = 6
			eye.mesh = em; eye.position = Vector3(0, 0.088, 0.012); eye.rotation_degrees = Vector3(90, 0, 0); eye.material_override = jm
			eye.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; root_n.add_child(eye); out["rune_mat"] = jm
		"conch_horn":
			var sh := MeshInstance3D.new()
			var sm := CylinderMesh.new(); sm.top_radius = 0.008; sm.bottom_radius = 0.040; sm.height = 0.135; sm.radial_segments = 10
			sh.mesh = sm; sh.position = Vector3(0, 0.038, 0); sh.rotation_degrees = Vector3(0, 0, 76); sh.material_override = prim
			sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; root_n.add_child(sh)
			var lip := MeshInstance3D.new()
			var lm := TorusMesh.new(); lm.inner_radius = 0.024; lm.outer_radius = 0.034; lm.rings = 14; lm.ring_segments = 6
			lip.mesh = lm; lip.position = Vector3(0.045, 0.028, 0); lip.rotation_degrees = Vector3(0, 0, 76); lip.material_override = acc
			lip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; root_n.add_child(lip)
		"steam_gauge":
			var base_g := MeshInstance3D.new()
			var bgm := CylinderMesh.new(); bgm.top_radius = 0.038; bgm.bottom_radius = 0.046; bgm.height = 0.036; bgm.radial_segments = 14
			base_g.mesh = bgm; base_g.position = Vector3(0, 0.018, 0); base_g.material_override = prim
			base_g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; root_n.add_child(base_g)
			var dial := MeshInstance3D.new()
			var dm := CylinderMesh.new(); dm.top_radius = 0.046; dm.bottom_radius = 0.046; dm.height = 0.022; dm.radial_segments = 18
			dial.mesh = dm; dial.position = Vector3(0, 0.072, 0); dial.rotation_degrees = Vector3(90, 0, 0); dial.material_override = prim
			dial.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; root_n.add_child(dial)
			var nd_piv := Node3D.new(); nd_piv.position = Vector3(0, 0.072, 0.014); root_n.add_child(nd_piv)
			var nm := _make_prop_mat(col_a, 0.24, 0.80, true, 0.65)
			var needle := MeshInstance3D.new()
			var nbm := BoxMesh.new(); nbm.size = Vector3(0.008, 0.056, 0.006)
			needle.mesh = nbm; needle.material_override = nm; needle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			nd_piv.add_child(needle); out["needle"] = nd_piv; out["rune_mat"] = nm
		"telegraph_key":
			var pad := MeshInstance3D.new()
			var pbm := BoxMesh.new(); pbm.size = Vector3(0.078, 0.020, 0.135)
			pad.mesh = pbm; pad.position = Vector3(0, 0.010, 0); pad.material_override = prim
			pad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; root_n.add_child(pad)
			var arm := MeshInstance3D.new()
			var abm := BoxMesh.new(); abm.size = Vector3(0.014, 0.012, 0.105)
			arm.mesh = abm; arm.position = Vector3(0, 0.040, 0); arm.material_override = acc
			arm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; root_n.add_child(arm)
			var knob := MeshInstance3D.new()
			var km := CylinderMesh.new(); km.top_radius = 0.016; km.bottom_radius = 0.016; km.height = 0.014; km.radial_segments = 12
			knob.mesh = km; knob.position = Vector3(0, 0.050, 0.042); knob.material_override = prim
			knob.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; root_n.add_child(knob)
		"origami_crane":
			var body_c := MeshInstance3D.new()
			var bm := BoxMesh.new(); bm.size = Vector3(0.028, 0.028, 0.068)
			body_c.mesh = bm; body_c.position = Vector3(0, 0.032, 0); body_c.material_override = prim
			body_c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; root_n.add_child(body_c)
			for sx in [-0.044, 0.044]:
				var wing := MeshInstance3D.new()
				var wm := BoxMesh.new(); wm.size = Vector3(0.068, 0.008, 0.044)
				wing.mesh = wm; wing.position = Vector3(sx, 0.046, 0); wing.rotation_degrees = Vector3(0, 0, -24.0 if sx < 0 else 24.0)
				wing.material_override = prim; wing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; root_n.add_child(wing)
		"chrono_prism":
			var base_p := MeshInstance3D.new()
			var pbm := CylinderMesh.new(); pbm.top_radius = 0.044; pbm.bottom_radius = 0.050; pbm.height = 0.026; pbm.radial_segments = 8
			base_p.mesh = pbm; base_p.position = Vector3(0, 0.013, 0); base_p.material_override = prim
			base_p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; root_n.add_child(base_p)
			var pm_m := _make_prop_mat(col_a, 0.14, 0.45, true, 1.10)
			var prism := MeshInstance3D.new()
			var prm := CylinderMesh.new(); prm.top_radius = 0.004; prm.bottom_radius = 0.032; prm.height = 0.118; prm.radial_segments = 4
			prism.mesh = prm; prism.position = Vector3(0, 0.088, 0); prism.material_override = pm_m
			prism.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root_n.add_child(prism); out["rune_mat"] = pm_m; out["needle"] = prism
	return out


func set_turn_owner(is_player: bool) -> void:
	_turn_is_player = is_player
	_pulse_color = _base_turn_player_col if is_player else _base_turn_rival_col
	_pulse_boost = maxf(_pulse_boost, 0.28)


func react_to_event(event_name: String, payload: Dictionary = {}) -> void:
	_last_event = event_name
	var col_ov: Variant = payload.get("color", null)
	if col_ov is Color:
		_pulse_color = col_ov as Color
	else:
		_pulse_color = _event_accent_col

	var reduced := UiMotion.is_reduced_motion()
	var is_spin_style := (_active_reaction_style == "ocean_compass" or _active_reaction_style == "chrono_pulse" or _active_reaction_style == "norse_rune")
	match event_name:
		"card_play":
			_pulse_boost = maxf(_pulse_boost, 0.35)
		"combo_slam":
			_pulse_boost = maxf(_pulse_boost, 0.85)
			if is_spin_style:
				_compass_spin_vel = maxf(_compass_spin_vel, 8.5)
			if not reduced:
				_hop_active_props(0.036, 0.12)
		"seven_curse", "ace_strike":
			_pulse_color = Color(1.0, 0.26, 0.20, 0.90)
			_pulse_boost = maxf(_pulse_boost, 0.98)
			if not reduced:
				_hop_active_props(0.048, 0.14)
		"suit_change":
			_pulse_boost = maxf(_pulse_boost, 0.65)
			_compass_spin_vel = maxf(_compass_spin_vel, 11.5)
		"power_card":
			_pulse_boost = maxf(_pulse_boost, 1.0)
			if is_spin_style:
				_compass_spin_vel = maxf(_compass_spin_vel, 13.0)
			if not reduced:
				_hop_active_props(0.052, 0.16)
		"boss_phase_two":
			_boss_phase_two = true
			_pulse_color = Color(1.0, 0.42, 0.18, 0.95)
			_pulse_boost = 1.0
			_compass_spin_vel = maxf(_compass_spin_vel, 14.0)
			if not reduced:
				_hop_active_props(0.062, 0.20)
		"victory":
			_pulse_color = Color(1.0, 0.86, 0.34, 0.95)
			_pulse_boost = 1.0
			_compass_spin_vel = maxf(_compass_spin_vel, 16.0)
			if not reduced:
				_hop_active_props(0.078, 0.22)
		"defeat":
			_pulse_color = Color(0.42, 0.44, 0.56, 0.42)
			_pulse_boost = 0.25


func _hop_active_props(height: float, scale_bump: float) -> void:
	if not is_inside_tree():
		return
	for i in range(_active_records.size()):
		var rec := _active_records[i]
		var nd := rec.get("node") as Node3D
		if not is_instance_valid(nd) or not nd.visible:
			continue
		var bp: Vector3 = rec["base_pos"]
		var bs: Vector3 = rec["base_scale"]
		var delay_s := float(i) * 0.025
		var tw := nd.create_tween()
		tw.tween_interval(delay_s)
		tw.set_parallel(true)
		tw.tween_property(nd, "position:y", bp.y + height, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(nd, "scale", bs * (1.0 + scale_bump), 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.chain().set_parallel(true)
		tw.tween_property(nd, "position:y", bp.y, 0.18).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		tw.tween_property(nd, "scale", bs, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func step(delta: float, elapsed: float) -> void:
	if _pulse_boost > 0.0:
		_pulse_boost = maxf(0.0, _pulse_boost - delta * 1.45)

	var reduced := UiMotion.is_reduced_motion()
	if _rim_mat != null:
		var base_c := _base_turn_player_col if _turn_is_player else _base_turn_rival_col
		var breathe := 0.0 if reduced else (0.06 * sin(elapsed * (3.6 if _boss_phase_two else 1.8)))
		var out_c := base_c.lerp(_pulse_color, clampf(_pulse_boost, 0.0, 1.0))
		out_c.a = clampf(base_c.a + breathe + _pulse_boost * 0.42, 0.12, 0.94)
		_rim_mat.albedo_color = out_c
		if is_instance_valid(_rim_ring) and not reduced:
			var s_bump := 1.0 + _pulse_boost * 0.022
			_rim_ring.scale = Vector3(s_bump, 0.22, s_bump)

	if not reduced:
		var wave_spd := 4.4 if _boss_phase_two else 2.2
		var tier_glow_boost := float(_active_stage_tier) * 0.16
		var em_base := (1.35 if _boss_phase_two else 0.72) + tier_glow_boost
		var em_val := em_base + _pulse_boost * 1.45 + 0.24 * sin(elapsed * wave_spd)
		for rm in _rune_mats:
			if rm != null:
				rm.emission_energy_multiplier = em_val
		for fl in _flame_meshes:
			if is_instance_valid(fl):
				var sy := 1.0 + 0.14 * sin(elapsed * 9.2) + 0.07 * cos(elapsed * 14.5) + _pulse_boost * 0.25
				fl.scale.y = sy

		if _compass_spin_vel > 0.02:
			_compass_angle += _compass_spin_vel * delta
			_compass_spin_vel = maxf(0.0, _compass_spin_vel - delta * 6.8)
		else:
			_compass_angle += sin(elapsed * 1.2) * 0.18 * delta
		for nd in _compass_needles:
			if is_instance_valid(nd):
				nd.rotation.y = _compass_angle


func get_transition_debug_state() -> Dictionary:
	var vis_pools := 0
	var active_props_restored := true
	for k in _era_prop_pools.keys():
		var pn := _era_prop_pools[k] as Node3D
		if is_instance_valid(pn) and pn.visible:
			vis_pools += 1
	for rec in _active_records:
		var nd := rec.get("node") as Node3D
		if is_instance_valid(nd):
			if nd.position.distance_to(rec["base_pos"]) > 0.004 or nd.scale.distance_to(rec["base_scale"]) > 0.02:
				active_props_restored = false
	return {
		"era_id": _active_era_id,
		"transition_seq": _transition_seq,
		"is_transitioning": _is_transitioning,
		"wood_blend_t": _wood_blend_t,
		"leather_blend_t": _leather_blend_t,
		"era_blend_t": _era_blend_t,
		"visible_pool_count": vis_pools,
		"active_props_restored": active_props_restored,
		"active_prop_count": _active_records.size(),
		"light_count": 0,
	}


func get_state_snapshot() -> Dictionary:
	return {
		"era_id": _active_era_id,
		"stage_tier": _active_stage_tier,
		"active_prop_count": _active_records.size(),
		"cached_eras": _era_prop_pools.keys().size(),
		"boss_phase_two": _boss_phase_two,
		"turn_is_player": _turn_is_player,
		"last_event": _last_event,
		"light_count": 0,
	}


func cleanup() -> void:
	_kill_prop_tweens()
	if _mat_tween != null and _mat_tween.is_valid():
		_mat_tween.kill()
		_mat_tween = null
	_active_records.clear()
	_compass_needles.clear()
	_flame_meshes.clear()
	_rune_mats.clear()
	for k in _era_prop_pools.keys():
		var nd := _era_prop_pools[k] as Node3D
		if is_instance_valid(nd):
			nd.queue_free()
	_era_prop_pools.clear()
	_era_prop_records.clear()
