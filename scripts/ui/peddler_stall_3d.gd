class_name PeddlerStall3D
extends Node3D
## 3D "Maringotka / Peddler's Wagon" shop experience for LIALO.
## Builds a dark-booth wooden stall with glowing Peddler eyes in the shadows,
## crooked hanging signs, warm lantern light, a weathered oak counter with 5
## interactive 3D item slots, smooth camera zoom, and an overlay HUD.

signal buy_requested(offer_idx: int)
signal reroll_requested()
signal close_requested()

const RelicMeshFactoryScript := preload("res://scripts/relic_mesh_factory.gd")
const Toon := preload("res://scripts/toon_style.gd")
const Catalog := preload("res://scripts/lialo_catalog.gd")
const LialoTheme := preload("res://scripts/ui/lialo_theme.gd")
const UiMotion := preload("res://scripts/ui/ui_motion.gd")

const SLOT_COUNT := 5
const SLOT_X := [-1.12, -0.56, 0.0, 0.56, 1.12]
const SLOT_Z := 0.14
const SLOT_PICK_RADIUS := 0.27

const CAM_START_POS := Vector3(0.0, 1.15, 3.35)
const CAM_START_LOOK := Vector3(0.0, 0.52, -0.15)
const CAM_COUNTER_POS := Vector3(0.0, 1.96, 2.04)
const CAM_COUNTER_LOOK := Vector3(0.0, 0.26, -0.10)

var _camera: Camera3D
var _cam_tween: Tween
var _cam_progress: float = 0.0

var _left_eye: MeshInstance3D
var _right_eye: MeshInstance3D
var _eye_mat: StandardMaterial3D
var _eye_blink_timer: float = 2.8
var _eye_blink_phase: float = 0.0

var _lantern_light: OmniLight3D
var _lantern_core_mat: StandardMaterial3D
var _hover_spot: SpotLight3D
var _counter_spot: SpotLight3D

var _slots_root: Node3D
var _slot_nodes: Array[Dictionary] = []

var _offers: Array = []
var _coins: int = 0
var _reroll_cost: int = 25
var _after_win: bool = false
var _ui_font: Font = null

var _hovered_idx: int = -1
var _selected_idx: int = -1
var _elapsed: float = 0.0
var _is_open: bool = false
var _prewarmed_offer_sig: String = ""
var _is_prewarmed: bool = false

# HUD nodes
var _hud_layer: CanvasLayer
var _top_bar: PanelContainer
var _title_lbl: Label
var _coins_lbl: Label
var _reroll_btn: Button
var _close_btn: Button
var _inspector_panel: PanelContainer
var _insp_badge_lbl: Label
var _insp_title_lbl: Label
var _insp_desc_lbl: Label
var _insp_cost_lbl: Label
var _insp_buy_btn: Button
var _sign_labels: Array[Dictionary] = []

var _coaster_wood_mat: StandardMaterial3D
var _coaster_velvet_mat: StandardMaterial3D
var _coaster_brass_mat: StandardMaterial3D
var _coaster_base_mesh: CylinderMesh
var _coaster_velvet_mesh: CylinderMesh
var _coaster_brass_mesh: TorusMesh
var _highlight_ring_mesh: TorusMesh
var _card_easel_mesh: BoxMesh
var _card_rim_mesh: BoxMesh
var _card_face_mesh: QuadMesh


func _ready() -> void:
	_build_environment_and_lights()
	_build_stall_geometry()
	_build_camera()
	_build_hud()


func _exit_tree() -> void:
	_kill_tweens()


func _process(delta: float) -> void:
	if not _is_open:
		return
	_elapsed += delta
	_update_lantern_flicker()
	_update_peddler_eyes(delta)
	_update_slots_animation(delta)
	_update_hover_spotlight(delta)


func _input(event: InputEvent) -> void:
	if not _is_open or _camera == null or not is_visible_in_tree():
		return
	if event is InputEventKey:
		var k := event as InputEventKey
		if k.pressed and not k.echo and k.keycode == KEY_ESCAPE:
			close_requested.emit()
			get_viewport().set_input_as_handled()
			return
	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if _is_pointer_over_hud(mm.position):
			if _hovered_idx != -1:
				_set_hovered_slot(-1)
			return
		var hit_idx := _pick_slot_at_screen_pos(mm.position)
		if hit_idx != _hovered_idx:
			_set_hovered_slot(hit_idx)
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			if _is_pointer_over_hud(mb.position):
				return
			var hit_idx := _pick_slot_at_screen_pos(mb.position)
			if hit_idx >= 0:
				if _selected_idx == hit_idx and _can_buy_slot(hit_idx):
					buy_requested.emit(hit_idx)
				else:
					_select_slot(hit_idx)
				get_viewport().set_input_as_handled()


func _is_pointer_over_hud(pos: Vector2) -> bool:
	for ctrl in [_top_bar, _inspector_panel, _reroll_btn, _close_btn, _insp_buy_btn]:
		if is_instance_valid(ctrl) and ctrl.visible and ctrl.get_global_rect().has_point(pos):
			return true
	return false


func _compute_offers_signature(offers: Array, coins: int, reroll_cost: int) -> String:
	var parts := PackedStringArray([LialoI18n.get_language(), str(coins), str(reroll_cost), str(offers.size())])
	for o_v in offers:
		if o_v is Dictionary:
			var o: Dictionary = o_v
			parts.append("%s:%s:%s:%s" % [
				str(o.get("id", "")),
				str(o.get("kind", "")),
				str(o.get("cost", 0)),
				"1" if bool(o.get("bought", o.get("sold", false))) else "0",
			])
	return "|".join(parts)


## Returns true once startup prewarming has built the 5 counter slots.
func is_prewarmed() -> bool:
	return _is_prewarmed


## Prebuilds counter slots, relic meshes, and card textures silently at startup.
func prewarm_shop(offers: Array, coins: int, reroll_cost: int, ui_font: Font = null) -> void:
	var next_font := ui_font if ui_font != null else LialoTheme.body_font()
	var font_changed := (_ui_font != next_font)
	_offers = offers.duplicate(true)
	_coins = coins
	_reroll_cost = reroll_cost
	_ui_font = next_font
	_is_open = false
	if _hud_layer != null:
		_hud_layer.visible = false
	if font_changed:
		_apply_hud_font()
	_update_hud_header()
	_rebuild_counter_slots()
	_prewarmed_offer_sig = _compute_offers_signature(_offers, _coins, _reroll_cost)
	_is_prewarmed = true


## Opens the 3D Peddler Stall with the given offers, currency, and optional font.
func open_shop(offers: Array, coins: int, reroll_cost: int, after_win: bool, ui_font: Font = null) -> void:
	var next_font := ui_font if ui_font != null else LialoTheme.body_font()
	var font_changed := (_ui_font != next_font)
	var incoming_sig := _compute_offers_signature(offers, coins, reroll_cost)
	var reuse_prewarmed := _is_prewarmed and incoming_sig == _prewarmed_offer_sig and _slot_nodes.size() == mini(offers.size(), SLOT_COUNT)

	_offers = offers.duplicate(true)
	_coins = coins
	_reroll_cost = reroll_cost
	_after_win = after_win
	_ui_font = next_font
	_is_open = true
	_hovered_idx = -1
	_selected_idx = -1
	visible = true
	if _hud_layer != null:
		_hud_layer.visible = true
	if font_changed or not reuse_prewarmed:
		_apply_hud_font()
	_update_hud_header()
	if not reuse_prewarmed:
		_rebuild_counter_slots()
		_prewarmed_offer_sig = incoming_sig
		_is_prewarmed = true
	_select_first_available_slot()
	_play_camera_intro()


## Refreshes the 5 counter items and HUD currency after a purchase or reroll.
func refresh_offers(offers: Array, coins: int, reroll_cost: int) -> void:
	_offers = offers.duplicate(true)
	_coins = coins
	_reroll_cost = reroll_cost
	_update_hud_header()
	_rebuild_counter_slots()
	_prewarmed_offer_sig = _compute_offers_signature(_offers, _coins, _reroll_cost)
	_is_prewarmed = true
	for si in range(_slot_nodes.size()):
		var sd: Dictionary = _slot_nodes[si]
		var slot_root := sd.get("root") as Node3D
		if is_instance_valid(slot_root):
			var base_sc := slot_root.scale
			slot_root.scale = base_sc * 0.25
			var tw := slot_root.create_tween()
			tw.tween_interval(0.05 * float(si))
			tw.tween_property(slot_root, "scale", base_sc, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if _selected_idx >= 0 and _selected_idx < _offers.size():
		_update_inspector(_selected_idx)
	else:
		_select_first_available_slot()


## Celebratory coin / blacksmith spark burst on purchase in the 3D Peddler Stall.
func play_buy_fx(slot_idx: int, is_repair: bool = false) -> void:
	if slot_idx < 0 or slot_idx >= _slot_nodes.size():
		return
	var sd: Dictionary = _slot_nodes[slot_idx]
	var slot_root := sd.get("root") as Node3D
	if not is_instance_valid(slot_root):
		return
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.92
	p.amount = 24
	p.lifetime = 0.55
	var q := QuadMesh.new()
	q.size = Vector2(0.032, 0.032)
	p.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_color = Color(1.0, 0.55, 0.16) if is_repair else Color(1.0, 0.88, 0.30)
	p.material_override = m
	p.direction = Vector3.UP
	p.spread = 110.0
	p.initial_velocity_min = 0.65
	p.initial_velocity_max = 1.45
	p.gravity = Vector3(0.0, -2.4, 0.0)
	slot_root.add_child(p)
	p.emitting = true
	if is_instance_valid(_coins_lbl):
		UiMotion.pulse_callout(_coins_lbl, Color(1.16, 1.05, 0.72), 1.08)
	if is_instance_valid(_inspector_panel):
		UiMotion.pulse_callout(_inspector_panel, Color(1.10, 1.04, 0.88), 1.02)
	var wr: WeakRef = weakref(p)
	if get_tree():
		get_tree().create_timer(0.85).timeout.connect(func():
			var n := wr.get_ref() as Node
			if is_instance_valid(n):
				n.queue_free()
		)


## Cleans up active tweens and hides the stall overlay.
func close_shop() -> void:
	_is_open = false
	_kill_tweens()
	if _hud_layer != null:
		_hud_layer.visible = false
	visible = false


func _kill_tweens() -> void:
	if _cam_tween != null and _cam_tween.is_valid():
		_cam_tween.kill()
	_cam_tween = null
	for sd in _slot_nodes:
		var tw: Tween = sd.get("tween")
		if tw != null and tw.is_valid():
			tw.kill()


# ==============================================================================
# ENVIRONMENT, LIGHTING & STALL ARCHITECTURE
# ==============================================================================

func _build_environment_and_lights() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.11, 0.075, 0.05)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.42, 0.31, 0.21)
	env.ambient_light_energy = 0.88
	env.glow_enabled = true
	env.glow_intensity = 0.45
	env.glow_bloom = 0.2

	var we := WorldEnvironment.new()
	we.name = "StallWorldEnv"
	we.environment = env
	add_child(we)

	# Cool moonlight rim from upper-left
	var moon := DirectionalLight3D.new()
	moon.name = "MoonRimLight"
	moon.light_color = Color(0.62, 0.72, 0.95)
	moon.light_energy = 0.55
	moon.rotation_degrees = Vector3(-48.0, -34.0, 0.0)
	add_child(moon)

	# Overhead counter fill at a slight off-axis angle so all 5 items cast crisp grounding shadows
	_counter_spot = SpotLight3D.new()
	_counter_spot.name = "CounterKeySpot"
	var cs_pos := Vector3(-0.28, 2.55, 0.68)
	var cs_tgt := Vector3(0.0, 0.0, 0.05)
	_counter_spot.transform = Transform3D(Basis.looking_at(cs_tgt - cs_pos, Vector3.UP), cs_pos)
	_counter_spot.light_color = Color(1.0, 0.90, 0.74)
	_counter_spot.light_energy = 2.2
	_counter_spot.spot_range = 6.0
	_counter_spot.spot_angle = 52.0
	_counter_spot.spot_attenuation = 0.75
	_counter_spot.shadow_enabled = true
	_counter_spot.shadow_bias = 0.01
	_counter_spot.shadow_normal_bias = 0.05
	_counter_spot.shadow_blur = 1.35
	_counter_spot.shadow_opacity = 0.88
	add_child(_counter_spot)

	# Dynamic warm spotlight following hovered slot
	_hover_spot = SpotLight3D.new()
	_hover_spot.name = "HoverSlotSpot"
	_hover_spot.position = Vector3(0.0, 1.35, 0.35)
	_hover_spot.rotation_degrees = Vector3(-82.0, 0.0, 0.0)
	_hover_spot.light_color = Color(1.0, 0.84, 0.48)
	_hover_spot.light_energy = 0.0
	_hover_spot.spot_range = 3.0
	_hover_spot.spot_angle = 22.0
	add_child(_hover_spot)


func apply_shadow_quality(sq: int) -> void:
	var q := clampi(sq, 0, 2)
	if is_instance_valid(_counter_spot):
		_counter_spot.shadow_enabled = (q > 0)
		_counter_spot.shadow_blur = 2.2 if q == 1 else 1.35
		_counter_spot.shadow_opacity = 0.74 if q == 1 else 0.88


func _build_stall_geometry() -> void:
	var oak_mat := Toon.mat(Color(0.38, 0.25, 0.15), "res://assets/table/wood.png", 0.008, Vector2(2.0, 2.0))
	var dark_oak_mat := Toon.mat(Color(0.24, 0.15, 0.09), "res://assets/table/wood.png", 0.008, Vector2(2.0, 2.0))
	var roof_mat := Toon.mat(Color(0.30, 0.22, 0.17), "res://assets/table/stone_floor.png", 0.008, Vector2(3.0, 2.0))
	var brass_mat := Toon.pbr(Color(0.74, 0.56, 0.22), "", 0.30, 0.80, Vector2.ONE, Color(0.88, 0.68, 0.26), 0.05)
	var iron_mat := Toon.pbr(Color(0.20, 0.20, 0.22), "", 0.48, 0.72)
	var recess_mat := Toon.mat(Color(0.42, 0.31, 0.22), "res://assets/table/wood.png", 0.006, Vector2(3.0, 2.0))
	var wall_plaster_mat := Toon.mat(Color(0.52, 0.42, 0.31), "res://assets/table/stone_floor.png", 0.006, Vector2(4.0, 3.0))
	var floor_mat := Toon.mat(Color(0.28, 0.18, 0.11), "res://assets/table/wood.png", 0.005, Vector2(6.0, 6.0))
	var velvet_mat := Toon.mat(Color(0.32, 0.09, 0.10), "res://assets/table/felt.png", 0.004, Vector2(3.0, 1.0))

	var stall := Node3D.new()
	stall.name = "StallArchitecture"
	add_child(stall)

	# 1. Wide weathered oak counter (y = 0.0 top surface, x from -1.6 to +1.6)
	_add_box(stall, Vector3(3.20, 0.12, 1.18), Vector3(0.0, -0.06, 0.08), oak_mat)
	# Counter front apron & lower base
	_add_box(stall, Vector3(3.04, 0.72, 0.96), Vector3(0.0, -0.48, 0.04), dark_oak_mat)
	# Velvet runner strip along the 5-slot display zone
	_add_box(stall, Vector3(2.86, 0.008, 0.56), Vector3(0.0, 0.004, SLOT_Z), velvet_mat)
	# Brass edge trim on front of counter
	_add_box(stall, Vector3(3.22, 0.024, 0.03), Vector3(0.0, -0.012, 0.67), brass_mat)

	# 2. Timber frame posts & crossbeams
	var post_positions := [
		Vector3(-1.52, 0.78, 0.52),
		Vector3(1.52, 0.78, 0.52),
		Vector3(-1.52, 0.78, -0.82),
		Vector3(1.52, 0.78, -0.82),
	]
	for p in post_positions:
		_add_box(stall, Vector3(0.12, 1.72, 0.12), p, dark_oak_mat)

	# Top lintel & side beams
	_add_box(stall, Vector3(3.22, 0.11, 0.12), Vector3(0.0, 1.62, 0.52), oak_mat)
	_add_box(stall, Vector3(3.22, 0.11, 0.12), Vector3(0.0, 1.68, -0.82), oak_mat)
	_add_box(stall, Vector3(0.11, 0.11, 1.46), Vector3(-1.52, 1.64, -0.15), oak_mat)
	_add_box(stall, Vector3(0.11, 0.11, 1.46), Vector3(1.52, 1.64, -0.15), oak_mat)

	# 3. Warm candlelit tavern & wagon interior walls + plank floor (no dark void!)
	_add_box(stall, Vector3(9.6, 0.08, 7.6), Vector3(0.0, -0.84, 0.0), floor_mat)
	_add_box(stall, Vector3(5.4, 0.014, 3.8), Vector3(0.0, -0.79, 0.15), velvet_mat)
	_add_box(stall, Vector3(6.8, 3.4, 0.12), Vector3(0.0, 0.85, -1.15), wall_plaster_mat)
	_add_box(stall, Vector3(3.10, 0.85, 0.08), Vector3(0.0, 0.40, -0.80), recess_mat)
	_add_box(stall, Vector3(3.10, 1.05, 0.08), Vector3(0.0, 1.32, -0.80), wall_plaster_mat)
	_add_box(stall, Vector3(0.10, 2.6, 2.8), Vector3(-2.45, 0.55, 0.15), wall_plaster_mat)
	_add_box(stall, Vector3(0.10, 2.6, 2.8), Vector3(2.45, 0.55, 0.15), wall_plaster_mat)
	_add_box(stall, Vector3(0.06, 1.66, 1.32), Vector3(-1.46, 0.80, -0.15), recess_mat)
	_add_box(stall, Vector3(0.06, 1.66, 1.32), Vector3(1.46, 0.80, -0.15), recess_mat)
	_add_box(stall, Vector3(2.94, 0.06, 1.32), Vector3(0.0, 1.58, -0.15), recess_mat)

	# Thematic tavern/shop background props (maps, archery target, shelves, potions, books, barrels)
	_build_thematic_shop_backdrop(stall, oak_mat, dark_oak_mat, brass_mat, iron_mat)

	# 4. Plank / corrugated pitched roof
	for ri in range(7):
		var rz := -0.96 + float(ri) * 0.27
		var ry := 1.76 + (1.0 - absf(rz + 0.15) * 0.45) * 0.20
		var plank := _add_box(stall, Vector3(3.48, 0.055, 0.29), Vector3(0.0, ry, rz), roof_mat)
		plank.rotation_degrees.x = 12.0 if rz > -0.15 else -10.0

	# 5. Glowing animated Peddler eyes in the dark recess
	_eye_mat = StandardMaterial3D.new()
	_eye_mat.albedo_color = Color(0.98, 0.92, 0.58)
	_eye_mat.emission_enabled = true
	_eye_mat.emission = Color(0.95, 0.86, 0.42)
	_eye_mat.emission_energy_multiplier = 2.8
	_eye_mat.roughness = 0.2

	var eye_mesh := SphereMesh.new()
	eye_mesh.radius = 0.032
	eye_mesh.height = 0.056

	_left_eye = MeshInstance3D.new()
	_left_eye.name = "PeddlerEyeLeft"
	_left_eye.mesh = eye_mesh
	_left_eye.material_override = _eye_mat
	_left_eye.position = Vector3(-0.085, 0.92, -0.62)
	stall.add_child(_left_eye)

	_right_eye = MeshInstance3D.new()
	_right_eye.name = "PeddlerEyeRight"
	_right_eye.mesh = eye_mesh
	_right_eye.material_override = _eye_mat
	_right_eye.position = Vector3(0.085, 0.92, -0.62)
	stall.add_child(_right_eye)

	# 6. Crooked hanging wooden signs (framed cleanly inside 1366x768)
	_sign_labels.clear()
	_add_crooked_sign(stall, "ui.peddler.sign_main", "PEDDLER'S WAGON", Vector3(0.0, 1.38, 0.56), Vector3(0.92, 0.18, 0.035), -1.8, oak_mat, iron_mat, 0.068)
	_add_crooked_sign(stall, "ui.peddler.sign_left", "CURIOS & RELICS", Vector3(-0.78, 1.16, 0.55), Vector3(0.46, 0.12, 0.03), 4.0, oak_mat, iron_mat, 0.036)
	_add_crooked_sign(stall, "ui.peddler.sign_right", "GUD DEALZ", Vector3(0.78, 1.15, 0.55), Vector3(0.40, 0.12, 0.03), -4.5, oak_mat, iron_mat, 0.038)

	# 7. Warm hanging brass lantern on right eave
	var lantern_root := Node3D.new()
	lantern_root.name = "HangingLantern"
	lantern_root.position = Vector3(1.24, 1.24, 0.62)
	stall.add_child(lantern_root)

	_add_cyl(lantern_root, 0.008, 0.008, 0.34, Vector3(0.0, 0.19, 0.0), iron_mat)
	_add_cyl(lantern_root, 0.02, 0.08, 0.05, Vector3(0.0, 0.04, 0.0), brass_mat)
	_add_cyl(lantern_root, 0.075, 0.06, 0.03, Vector3(0.0, -0.10, 0.0), brass_mat)

	_lantern_core_mat = StandardMaterial3D.new()
	_lantern_core_mat.albedo_color = Color(1.0, 0.82, 0.42)
	_lantern_core_mat.emission_enabled = true
	_lantern_core_mat.emission = Color(1.0, 0.68, 0.24)
	_lantern_core_mat.emission_energy_multiplier = 3.2
	var core_mi := MeshInstance3D.new()
	var core_sph := SphereMesh.new()
	core_sph.radius = 0.045
	core_sph.height = 0.10
	core_mi.mesh = core_sph
	core_mi.material_override = _lantern_core_mat
	core_mi.position = Vector3(0.0, -0.03, 0.0)
	lantern_root.add_child(core_mi)

	_lantern_light = OmniLight3D.new()
	_lantern_light.name = "LanternOmniLight"
	_lantern_light.position = Vector3(0.0, -0.04, 0.04)
	_lantern_light.light_color = Color(1.0, 0.76, 0.42)
	_lantern_light.light_energy = 2.4
	_lantern_light.omni_range = 5.5
	_lantern_light.omni_attenuation = 1.15
	lantern_root.add_child(_lantern_light)

	_slots_root = Node3D.new()
	_slots_root.name = "CounterSlots"
	add_child(_slots_root)


func _add_crooked_sign(
	parent: Node3D,
	i18n_key: String,
	fallback_text: String,
	pos: Vector3,
	size: Vector3,
	tilt_z_deg: float,
	wood_mat: Material,
	iron_mat: Material,
	font_size_m: float
) -> void:
	var sign_node := Node3D.new()
	sign_node.position = pos
	sign_node.rotation_degrees.z = tilt_z_deg
	parent.add_child(sign_node)

	_add_box(sign_node, size, Vector3.ZERO, wood_mat)
	# Two tiny iron hanging pegs
	_add_cyl(sign_node, 0.008, 0.008, 0.14, Vector3(-size.x * 0.36, size.y * 0.65, 0.0), iron_mat)
	_add_cyl(sign_node, 0.008, 0.008, 0.14, Vector3(size.x * 0.36, size.y * 0.65, 0.0), iron_mat)

	var lbl := Label3D.new()
	lbl.text = LialoI18n.tr_key(i18n_key, {}, fallback_text)
	lbl.font = LialoTheme.display_font()
	lbl.position = Vector3(0.0, 0.0, size.z * 0.55)
	lbl.pixel_size = font_size_m / 36.0
	lbl.font_size = 34
	lbl.modulate = Color(0.95, 0.83, 0.52)
	lbl.outline_modulate = Color(0.05, 0.03, 0.02)
	lbl.outline_size = 9
	sign_node.add_child(lbl)
	_sign_labels.append({"lbl": lbl, "key": i18n_key, "fallback": fallback_text})


func _build_thematic_shop_backdrop(stall: Node3D, oak_mat: Material, dark_oak_mat: Material, brass_mat: Material, iron_mat: Material) -> void:
	# Warm wall sconces illuminating the painted interior behind the counter
	for sx in [-0.95, 0.95]:
		var sconce := OmniLight3D.new()
		sconce.position = Vector3(sx, 1.05, -0.52)
		sconce.light_color = Color(1.0, 0.78, 0.44)
		sconce.light_energy = 1.45
		sconce.omni_range = 4.5
		sconce.omni_attenuation = 1.15
		stall.add_child(sconce)

	# Rear wooden curio shelf behind the counter (framed in camera view)
	_add_box(stall, Vector3(2.76, 0.05, 0.24), Vector3(0.0, 0.26, -0.62), oak_mat)
	for bx in [-1.15, 0.0, 1.15]:
		_add_box(stall, Vector3(0.06, 0.14, 0.18), Vector3(bx, 0.18, -0.64), dark_oak_mat)

	# Hanging & propped hand-painted antique maps (Stredovek + Antika + Rim + Prohibicia)
	var map_configs := [
		{"tex": "res://assets/maps/region_stredovek.png", "pos": Vector3(-0.48, 0.58, -0.72), "rot": Vector3(0.0, 0.0, -2.5), "sz": Vector3(0.66, 0.42, 0.025)},
		{"tex": "res://assets/maps/region_antika.png", "pos": Vector3(0.48, 0.58, -0.72), "rot": Vector3(0.0, 0.0, 2.0), "sz": Vector3(0.66, 0.42, 0.025)},
		{"tex": "res://assets/maps/region_rim.png", "pos": Vector3(-1.42, 0.14, -0.05), "rot": Vector3(-34.0, 28.0, 0.0), "sz": Vector3(0.54, 0.36, 0.025)},
		{"tex": "res://assets/maps/region_prohibicia.png", "pos": Vector3(1.42, 0.14, -0.05), "rot": Vector3(-34.0, -28.0, 0.0), "sz": Vector3(0.54, 0.36, 0.025)},
	]
	for mc in map_configs:
		var m_holder := Node3D.new()
		m_holder.position = mc["pos"]
		m_holder.rotation_degrees = mc["rot"]
		stall.add_child(m_holder)
		var m_sz: Vector3 = mc["sz"]
		_add_box(m_holder, m_sz + Vector3(0.05, 0.05, 0.0), Vector3(0.0, 0.0, -0.008), dark_oak_mat)
		var m_mat := Toon.mat(Color(0.95, 0.90, 0.80), str(mc["tex"]), 0.004, Vector2.ONE)
		_add_box(m_holder, m_sz, Vector3(0.0, 0.0, 0.008), m_mat)

	# Painted Archery Target (Terc) with feathered arrows on right-rear wall (clear of signs)
	var target_root := Node3D.new()
	target_root.position = Vector3(1.06, 0.48, -0.64)
	target_root.rotation_degrees = Vector3(14.0, -18.0, 0.0)
	stall.add_child(target_root)
	var ring_specs := [
		[0.22, 0.028, Color(0.84, 0.75, 0.56), 0.0],
		[0.17, 0.032, Color(0.14, 0.10, 0.08), 0.003],
		[0.125, 0.036, Color(0.76, 0.18, 0.14), 0.006],
		[0.075, 0.040, Color(0.94, 0.86, 0.68), 0.009],
		[0.034, 0.044, Color(0.88, 0.66, 0.18), 0.012],
	]
	for rs in ring_specs:
		var rmi := _add_cyl(target_root, float(rs[0]), float(rs[0]), float(rs[1]), Vector3(0.0, 0.0, float(rs[3])), Toon.mat(rs[2], "", 0.006), 20)
		rmi.rotation_degrees.x = 90.0
	var fletch_mat := Toon.mat(Color(0.82, 0.20, 0.16), "", 0.004)
	for arr_off in [Vector3(0.03, 0.02, 0.09), Vector3(-0.05, -0.04, 0.09)]:
		var arrow_n := Node3D.new()
		arrow_n.position = arr_off
		arrow_n.rotation_degrees = Vector3(12.0, -14.0, 0.0)
		target_root.add_child(arrow_n)
		var shaft := _add_cyl(arrow_n, 0.007, 0.007, 0.26, Vector3(0.0, 0.0, 0.06), oak_mat, 6)
		shaft.rotation_degrees.x = 90.0
		_add_box(arrow_n, Vector3(0.032, 0.008, 0.05), Vector3(0.0, 0.0, 0.17), fletch_mat)

	# Rolled parchment scroll map on rear-right shelf
	var scroll_mat := Toon.mat(Color(0.92, 0.84, 0.66), "", 0.006)
	var sc_cyl := _add_cyl(stall, 0.042, 0.042, 0.36, Vector3(0.58, 0.32, -0.60), scroll_mat, 12)
	sc_cyl.rotation_degrees = Vector3(0.0, 12.0, 90.0)
	_add_cyl(stall, 0.046, 0.046, 0.025, Vector3(0.47, 0.32, -0.60), brass_mat, 12).rotation_degrees.z = 90.0
	_add_cyl(stall, 0.046, 0.046, 0.025, Vector3(0.69, 0.32, -0.60), brass_mat, 12).rotation_degrees.z = 90.0

	# Colored apothecary flasks & leather books on rear shelf (woodcut matte palette)
	var potion_specs := [
		[Vector3(-0.74, 0.36, -0.61), Color(0.64, 0.16, 0.16)],
		[Vector3(-0.62, 0.34, -0.59), Color(0.22, 0.46, 0.28)],
		[Vector3(0.28, 0.35, -0.60), Color(0.76, 0.54, 0.18)],
	]
	for ps in potion_specs:
		var p_col: Color = ps[1]
		var p_mat := Toon.mat(p_col, "", 0.006)
		_add_cyl(stall, 0.048, 0.056, 0.12, ps[0], p_mat, 10)
		_add_cyl(stall, 0.024, 0.024, 0.04, ps[0] + Vector3(0.0, 0.075, 0.0), oak_mat, 8)

	var book_cols := [Color(0.46, 0.14, 0.12), Color(0.18, 0.30, 0.20), Color(0.22, 0.20, 0.38)]
	for bi in range(3):
		_add_box(stall, Vector3(0.22, 0.045, 0.15), Vector3(-0.18 + float(bi) * 0.015, 0.308 + float(bi) * 0.046, -0.61), Toon.mat(book_cols[bi], "", 0.005))

	# Flanking oak tavern barrels & candles visible beside the counter
	for side_x in [-1.72, 1.72]:
		_add_cyl(stall, 0.24, 0.26, 0.66, Vector3(side_x, -0.49, 0.28), oak_mat, 14)
		_add_cyl(stall, 0.255, 0.255, 0.04, Vector3(side_x, -0.34, 0.28), iron_mat, 14)
		_add_cyl(stall, 0.255, 0.255, 0.04, Vector3(side_x, -0.62, 0.28), iron_mat, 14)
		_add_cyl(stall, 0.03, 0.07, 0.06, Vector3(side_x, -0.13, 0.28), brass_mat, 10)
		_add_cyl(stall, 0.022, 0.022, 0.12, Vector3(side_x, -0.05, 0.28), scroll_mat, 8)
		var flame_mat := StandardMaterial3D.new()
		flame_mat.albedo_color = Color(1.0, 0.86, 0.38)
		flame_mat.emission_enabled = true
		flame_mat.emission = Color(1.0, 0.70, 0.20)
		flame_mat.emission_energy_multiplier = 2.6
		_add_cyl(stall, 0.004, 0.018, 0.045, Vector3(side_x, 0.03, 0.28), flame_mat, 6)


# ==============================================================================
# CAMERA RIG & SMOOTH ZOOM
# ==============================================================================

func _build_camera() -> void:
	_camera = Camera3D.new()
	_camera.name = "StallCamera"
	_camera.fov = 44.0
	_camera.near = 0.05
	_camera.far = 40.0
	_camera.current = true
	add_child(_camera)
	_apply_camera_blend(0.0)


func _play_camera_intro() -> void:
	if _cam_tween != null and _cam_tween.is_valid():
		_cam_tween.kill()
	if DisplayServer.get_name() == "headless" or UiMotion.is_reduced_motion():
		_apply_camera_blend(1.0)
		return
	_apply_camera_blend(0.0)
	_cam_tween = create_tween()
	_cam_tween.set_trans(Tween.TRANS_CUBIC)
	_cam_tween.set_ease(Tween.EASE_OUT)
	_cam_tween.tween_method(_apply_camera_blend, 0.0, 1.0, 0.36)


func _apply_camera_blend(t: float) -> void:
	_cam_progress = t
	if _camera == null:
		return
	var pos := CAM_START_POS.lerp(CAM_COUNTER_POS, t)
	var look := CAM_START_LOOK.lerp(CAM_COUNTER_LOOK, t)
	_camera.position = pos
	_camera.look_at(look, Vector3.UP)


# ==============================================================================
# 5 PHYSICAL 3D ITEM SLOTS
# ==============================================================================

func _rebuild_counter_slots() -> void:
	if _slots_root == null:
		return
	for sd in _slot_nodes:
		var tw: Tween = sd.get("tween")
		if tw != null and tw.is_valid():
			tw.kill()
	_slot_nodes.clear()
	for ch in _slots_root.get_children():
		ch.queue_free()

	var count := mini(_offers.size(), SLOT_COUNT)
	for i in range(count):
		var off: Dictionary = _offers[i]
		var slot_pos := Vector3(SLOT_X[i], 0.0, SLOT_Z)
		var slot_data := _create_slot_node(i, off, slot_pos)
		_slot_nodes.append(slot_data)


func _create_slot_node(idx: int, off: Dictionary, pos: Vector3) -> Dictionary:
	var root := Node3D.new()
	root.name = "ShopSlot_%d" % idx
	root.position = pos
	_slots_root.add_child(root)

	var accent: Color = off.get("col", off.get("accent", Color(1.0, 0.84, 0.30)))
	var sold := bool(off.get("bought", off.get("sold", false)))
	var cost := int(off.get("cost", 0))
	var kind := str(off.get("kind", ""))

	# Velvet & brass display coaster (cached across slot rebuilds)
	if _coaster_wood_mat == null:
		_coaster_wood_mat = _make_std_mat(Color(0.15, 0.08, 0.05), 0.75, 0.1)
		_coaster_velvet_mat = _make_std_mat(Color(0.24, 0.05, 0.08), 0.94, 0.02)
		_coaster_brass_mat = _make_std_mat(Color(0.78, 0.60, 0.24), 0.28, 0.82)
		_coaster_base_mesh = CylinderMesh.new(); _coaster_base_mesh.top_radius = 0.19; _coaster_base_mesh.bottom_radius = 0.21; _coaster_base_mesh.height = 0.022; _coaster_base_mesh.radial_segments = 16
		_coaster_velvet_mesh = CylinderMesh.new(); _coaster_velvet_mesh.top_radius = 0.17; _coaster_velvet_mesh.bottom_radius = 0.17; _coaster_velvet_mesh.height = 0.008; _coaster_velvet_mesh.radial_segments = 16
		_coaster_brass_mesh = TorusMesh.new(); _coaster_brass_mesh.inner_radius = 0.178; _coaster_brass_mesh.outer_radius = 0.194; _coaster_brass_mesh.rings = 20; _coaster_brass_mesh.ring_segments = 10
		_highlight_ring_mesh = TorusMesh.new(); _highlight_ring_mesh.inner_radius = 0.205; _highlight_ring_mesh.outer_radius = 0.228; _highlight_ring_mesh.rings = 20; _highlight_ring_mesh.ring_segments = 10
	for pair in [[_coaster_base_mesh, _coaster_wood_mat, Vector3(0.0, 0.011, 0.0)], [_coaster_velvet_mesh, _coaster_velvet_mat, Vector3(0.0, 0.024, 0.0)], [_coaster_brass_mesh, _coaster_brass_mat, Vector3(0.0, 0.025, 0.0)]]:
		var c_mi := MeshInstance3D.new()
		c_mi.mesh = pair[0]; c_mi.material_override = pair[1]; c_mi.position = pair[2]
		root.add_child(c_mi)

	# Hover / selection highlight ring
	var ring_mat := StandardMaterial3D.new()
	ring_mat.albedo_color = accent.lightened(0.3)
	ring_mat.emission_enabled = true
	ring_mat.emission = accent
	ring_mat.emission_energy_multiplier = 0.0
	ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring_mat.albedo_color.a = 0.0
	var ring_mi := MeshInstance3D.new()
	ring_mi.mesh = _highlight_ring_mesh
	ring_mi.material_override = ring_mat
	ring_mi.position = Vector3(0.0, 0.016, 0.0)
	ring_mi.name = "HighlightRing"
	root.add_child(ring_mi)

	var item_pivot := Node3D.new()
	item_pivot.name = "ItemPivot"
	item_pivot.position = Vector3(0.0, 0.032, 0.0)
	root.add_child(item_pivot)

	var is_card := _is_card_offer(kind)
	if sold:
		_build_sold_wax_seal(item_pivot)
	elif is_card:
		_build_card_plaque(item_pivot, off, accent)
	else:
		_build_relic_model(item_pivot, off, accent)

	# Front price plaque
	_build_price_tag(root, cost, sold, _coins >= cost)

	return {
		"idx": idx,
		"root": root,
		"pivot": item_pivot,
		"ring_mat": ring_mat,
		"accent": accent,
		"sold": sold,
		"rotates": (not is_card) and (not sold),
		"base_y": 0.032,
		"hover_amount": 0.0,
		"tween": null,
	}


func _is_card_offer(kind: String) -> bool:
	return kind in ["power_card", "alchemy", "edition", "card_class", "pack_random"]


func _build_card_plaque(pivot: Node3D, off: Dictionary, accent: Color) -> void:
	if _coaster_brass_mat == null:
		_coaster_brass_mat = _make_std_mat(Color(0.76, 0.58, 0.24), 0.30, 0.80)
	if _card_easel_mesh == null:
		_card_easel_mesh = BoxMesh.new(); _card_easel_mesh.size = Vector3(0.18, 0.016, 0.09)
		_card_rim_mesh = BoxMesh.new(); _card_rim_mesh.size = Vector3(0.24, 0.32, 0.014)
		_card_face_mesh = QuadMesh.new(); _card_face_mesh.size = Vector2(0.215, 0.295)
	var easel_mi := MeshInstance3D.new()
	easel_mi.mesh = _card_easel_mesh; easel_mi.material_override = _coaster_brass_mat; easel_mi.position = Vector3(0.0, 0.008, 0.01)
	pivot.add_child(easel_mi)

	var card_holder := Node3D.new()
	card_holder.position = Vector3(0.0, 0.165, 0.0)
	card_holder.rotation_degrees.x = -34.0
	pivot.add_child(card_holder)

	# Rim & backing box
	var muted_acc := LialoTheme.mute_accent(accent, 0.35)
	var rim_mat := _make_std_mat(muted_acc, 0.42, 0.48)
	rim_mat.emission_enabled = true
	rim_mat.emission = muted_acc * 0.14
	var rim_mi := MeshInstance3D.new()
	rim_mi.mesh = _card_rim_mesh; rim_mi.material_override = rim_mat
	card_holder.add_child(rim_mi)

	var art_tex := _resolve_offer_texture(off)
	var face_mat := StandardMaterial3D.new()
	if art_tex != null:
		face_mat.albedo_texture = art_tex
		face_mat.albedo_color = Color(0.94, 0.90, 0.82)
		face_mat.roughness = 0.72
	else:
		face_mat.albedo_color = Color(0.76, 0.67, 0.50).lerp(muted_acc, 0.12)
		face_mat.roughness = 0.85

	var face_mi := MeshInstance3D.new()
	face_mi.mesh = _card_face_mesh
	face_mi.material_override = face_mat
	face_mi.position = Vector3(0.0, 0.0, 0.0085)
	card_holder.add_child(face_mi)

	if art_tex == null:
		var card_lbl := Label3D.new()
		card_lbl.text = str(off.get("title", off.get("name", LialoI18n.tr_key("ui.peddler.card_fallback", {}, "Card")))).left(24)
		card_lbl.position = Vector3(0.0, 0.03, 0.014)
		card_lbl.pixel_size = 0.0014
		card_lbl.font_size = 24
		card_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		card_lbl.width = 140.0
		card_lbl.modulate = Color(0.14, 0.09, 0.06)
		card_holder.add_child(card_lbl)


func _build_relic_model(pivot: Node3D, off: Dictionary, accent: Color) -> void:
	var oid := str(off.get("id", ""))
	var kind := str(off.get("kind", ""))
	var emblem := str(off.get("emblem", ""))
	var mesh_node: Node3D = null

	if kind in ["table_relic", "relic"] or oid.begins_with("REL_") or oid.begins_with("TRELIC_"):
		mesh_node = RelicMeshFactoryScript.build_relic_3d_mesh(oid, accent)
		if mesh_node != null:
			mesh_node.scale = Vector3.ONE * 2.1
	elif kind == "repair_relic":
		mesh_node = RelicMeshFactoryScript.build_medieval_shop_item_3d("whetstone", accent)
		if mesh_node != null:
			mesh_node.scale = Vector3.ONE * 1.45
	elif emblem != "":
		mesh_node = RelicMeshFactoryScript.build_medieval_shop_item_3d(emblem, accent)
		if mesh_node != null:
			mesh_node.scale = Vector3.ONE * 1.45
	else:
		mesh_node = RelicMeshFactoryScript.build_medieval_shop_item_3d("chalice", accent)
		if mesh_node != null:
			mesh_node.scale = Vector3.ONE * 1.45

	if mesh_node != null:
		pivot.add_child(mesh_node)


func _build_sold_wax_seal(pivot: Node3D) -> void:
	var wax_mat := _make_std_mat(Color(0.58, 0.08, 0.09), 0.45, 0.08)
	_add_cyl(pivot, 0.11, 0.12, 0.024, Vector3(0.0, 0.012, 0.0), wax_mat, 14)
	var sold_lbl := Label3D.new()
	sold_lbl.text = LialoI18n.tr_key("ui.peddler.sold", {}, "SOLD")
	sold_lbl.font = LialoTheme.display_font()
	sold_lbl.position = Vector3(0.0, 0.028, 0.0)
	sold_lbl.rotation_degrees.x = -90.0
	sold_lbl.pixel_size = 0.0022
	sold_lbl.font_size = 32
	sold_lbl.modulate = Color(0.98, 0.86, 0.62)
	sold_lbl.outline_modulate = Color(0.18, 0.02, 0.02)
	sold_lbl.outline_size = 6
	pivot.add_child(sold_lbl)


func _build_price_tag(root: Node3D, cost: int, sold: bool, affordable: bool) -> void:
	var tag_node := Node3D.new()
	tag_node.position = Vector3(0.0, 0.024, 0.245)
	tag_node.rotation_degrees.x = -42.0
	root.add_child(tag_node)

	var tag_mat := _make_std_mat(Color(0.16, 0.11, 0.07), 0.78, 0.15)
	_add_box(tag_node, Vector3(0.16, 0.055, 0.012), Vector3.ZERO, tag_mat)

	var lbl := Label3D.new()
	lbl.text = LialoI18n.tr_key("ui.peddler.sold", {}, "SOLD") if sold else LialoI18n.tr_key("ui.peddler.price_short", {"cost": cost}, "%d Fl" % cost)
	lbl.font = LialoTheme.body_font()
	lbl.position = Vector3(0.0, 0.0, 0.008)
	lbl.pixel_size = 0.0014
	lbl.font_size = 24
	if sold:
		lbl.modulate = Color(0.65, 0.56, 0.52)
	elif affordable:
		lbl.modulate = Color(1.0, 0.86, 0.36)
	else:
		lbl.modulate = Color(0.95, 0.42, 0.38)
	lbl.outline_modulate = Color(0.05, 0.03, 0.02)
	lbl.outline_size = 5
	tag_node.add_child(lbl)


func _resolve_offer_texture(off: Dictionary) -> Texture2D:
	var kind := str(off.get("kind", ""))
	var oid := str(off.get("id", ""))
	var emblem := str(off.get("emblem", ""))
	var art_p := str(off.get("art_file", ""))
	if art_p != "" and not art_p.begins_with("res://"):
		art_p = "res://assets/cards/" + art_p
	if art_p == "" and kind == "power_card":
		var pc_info := Catalog.get_power_card(oid)
		var af := str(pc_info.get("art_file", ""))
		if af != "":
			art_p = "res://assets/cards/" + af
	elif art_p == "" and kind == "relic":
		art_p = Catalog.get_relic_art_path(oid)
	elif art_p == "" and kind == "table_relic":
		art_p = Catalog.get_table_relic_art_path(oid)
	elif art_p == "" and kind == "repair_relic":
		art_p = "res://assets/shop/whetstone.png"
	elif art_p == "" and kind == "alchemy":
		var act := str(off.get("action", ""))
		art_p = "res://assets/shop/phial.png" if act == "infuse" else "res://assets/cards/SPEC_ALCHEMIST.png"
	elif art_p == "" and kind in ["edition", "card_class", "pack_random"]:
		if emblem != "" and ResourceLoader.exists("res://assets/shop/%s.png" % emblem):
			art_p = "res://assets/shop/%s.png" % emblem
		else:
			art_p = "res://assets/shop/scroll.png"

	if art_p != "" and ResourceLoader.exists(art_p):
		var tx: Texture2D = Toon.tex(art_p) if (kind == "relic" or art_p.begins_with("res://assets/shop/")) else load(art_p)
		return tx
	return null


# ==============================================================================
# ANIMATION & RAYCAST PICKING
# ==============================================================================

func _update_lantern_flicker() -> void:
	var flicker := 1.0 + sin(_elapsed * 7.3) * 0.06 + sin(_elapsed * 13.7) * 0.04
	if _lantern_light != null:
		_lantern_light.light_energy = 2.4 * flicker
	if _lantern_core_mat != null:
		_lantern_core_mat.emission_energy_multiplier = 3.2 * flicker


func _update_peddler_eyes(delta: float) -> void:
	if _left_eye == null or _right_eye == null:
		return
	var target_x := 0.0
	var active_idx := _hovered_idx if _hovered_idx >= 0 else _selected_idx
	if active_idx >= 0 and active_idx < SLOT_X.size():
		target_x = SLOT_X[active_idx] * 0.025
	_left_eye.position.x = lerpf(_left_eye.position.x, -0.085 + target_x, clampf(delta * 8.0, 0.0, 1.0))
	_right_eye.position.x = lerpf(_right_eye.position.x, 0.085 + target_x, clampf(delta * 8.0, 0.0, 1.0))

	_eye_blink_timer -= delta
	if _eye_blink_timer <= 0.0:
		_eye_blink_phase += delta * 10.0
		var sy := clampf(absf(cos(_eye_blink_phase)), 0.08, 1.0)
		_left_eye.scale.y = sy
		_right_eye.scale.y = sy
		if _eye_blink_phase >= PI:
			_eye_blink_phase = 0.0
			_eye_blink_timer = randf_range(3.2, 5.6)
			_left_eye.scale.y = 1.0
			_right_eye.scale.y = 1.0


func _update_slots_animation(delta: float) -> void:
	for sd in _slot_nodes:
		var idx: int = sd["idx"]
		var pivot: Node3D = sd["pivot"]
		var ring_mat: StandardMaterial3D = sd["ring_mat"]
		var is_active := (idx == _hovered_idx or idx == _selected_idx)
		var target_hover := 1.0 if is_active else 0.0
		var cur_hover := lerpf(float(sd["hover_amount"]), target_hover, clampf(delta * 12.0, 0.0, 1.0))
		sd["hover_amount"] = cur_hover

		var bob := sin(_elapsed * 2.2 + float(idx) * 1.1) * 0.008 if bool(sd["rotates"]) else 0.0
		pivot.position.y = float(sd["base_y"]) + cur_hover * 0.055 + bob
		if bool(sd["rotates"]):
			pivot.rotate_y(delta * (1.25 if idx == _hovered_idx else 0.52))

		ring_mat.emission_energy_multiplier = cur_hover * 2.1
		ring_mat.albedo_color.a = cur_hover * 0.85


func _update_hover_spotlight(delta: float) -> void:
	if _hover_spot == null:
		return
	var active_idx := _hovered_idx if _hovered_idx >= 0 else _selected_idx
	if active_idx >= 0 and active_idx < SLOT_X.size():
		_hover_spot.position.x = lerpf(_hover_spot.position.x, SLOT_X[active_idx], clampf(delta * 14.0, 0.0, 1.0))
		_hover_spot.light_energy = lerpf(_hover_spot.light_energy, 3.4, clampf(delta * 10.0, 0.0, 1.0))
	else:
		_hover_spot.light_energy = lerpf(_hover_spot.light_energy, 0.0, clampf(delta * 10.0, 0.0, 1.0))


func _pick_slot_at_screen_pos(screen_pos: Vector2) -> int:
	if _camera == null or _slot_nodes.is_empty():
		return -1
	var ray_orig := _camera.project_ray_origin(screen_pos)
	var ray_dir := _camera.project_ray_normal(screen_pos)
	var counter_plane := Plane(Vector3.UP, 0.08)
	var hit: Variant = counter_plane.intersects_ray(ray_orig, ray_dir)
	if hit == null:
		return -1
	var hit_v: Vector3 = hit
	var best_idx := -1
	var best_dist := SLOT_PICK_RADIUS
	for sd in _slot_nodes:
		var root: Node3D = sd["root"]
		var d := Vector2(hit_v.x - root.position.x, hit_v.z - root.position.z).length()
		if d < best_dist:
			best_dist = d
			best_idx = int(sd["idx"])
	return best_idx


func _set_hovered_slot(idx: int) -> void:
	_hovered_idx = idx
	if idx >= 0:
		_update_inspector(idx)
	elif _selected_idx >= 0:
		_update_inspector(_selected_idx)


func _select_slot(idx: int) -> void:
	var changed := (_selected_idx != idx)
	_selected_idx = idx
	_update_inspector(idx)
	if changed and is_instance_valid(_inspector_panel) and _inspector_panel.visible:
		UiMotion.slide_banner_in(_inspector_panel, 8.0)


func _select_first_available_slot() -> void:
	for i in range(_offers.size()):
		if not bool(_offers[i].get("bought", _offers[i].get("sold", false))):
			_select_slot(i)
			return
	if not _offers.is_empty():
		_select_slot(0)
	elif _inspector_panel != null:
		_inspector_panel.visible = false


func _can_buy_slot(idx: int) -> bool:
	if idx < 0 or idx >= _offers.size():
		return false
	var off: Dictionary = _offers[idx]
	if bool(off.get("bought", off.get("sold", false))):
		return false
	return _coins >= int(off.get("cost", 0))


# ==============================================================================
# OVERLAY HUD & INSPECTOR PLAQUE
# ==============================================================================

func _build_hud() -> void:
	_hud_layer = CanvasLayer.new()
	_hud_layer.name = "PeddlerHudLayer"
	_hud_layer.layer = 12
	_hud_layer.visible = false
	add_child(_hud_layer)

	var root_ctrl := Control.new()
	root_ctrl.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_layer.add_child(root_ctrl)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 20)
	root_ctrl.add_child(margin)

	var main_vb := VBoxContainer.new()
	main_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_child(main_vb)

	# Top bar
	_top_bar = PanelContainer.new()
	_top_bar.add_theme_stylebox_override("panel", _make_hud_panel_style(Color(0.08, 0.06, 0.05, 0.88), Color(0.76, 0.58, 0.24)))
	main_vb.add_child(_top_bar)

	var top_hb := HBoxContainer.new()
	top_hb.add_theme_constant_override("separation", 16)
	_top_bar.add_child(top_hb)

	_title_lbl = Label.new()
	_title_lbl.text = LialoI18n.tr_key("ui.peddler.title", {}, "★ PEDDLER'S WAGON ★")
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_lbl.add_theme_font_size_override("font_size", 22)
	_title_lbl.add_theme_color_override("font_color", Color(0.98, 0.86, 0.48))
	top_hb.add_child(_title_lbl)

	_coins_lbl = Label.new()
	_coins_lbl.text = LialoI18n.tr_key("ui.peddler.coins", {"coins": 0}, "0 Florins")
	_coins_lbl.add_theme_font_size_override("font_size", 19)
	_coins_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.40))
	top_hb.add_child(_coins_lbl)

	_reroll_btn = Button.new()
	_reroll_btn.text = LialoI18n.tr_key("ui.peddler.reroll", {"cost": 25}, "Reroll (25)")
	_reroll_btn.custom_minimum_size = Vector2(140, 38)
	LialoTheme.apply_button(_reroll_btn, LialoTheme.BORDER_GOLD, true, 14, 8)
	_reroll_btn.pressed.connect(func(): reroll_requested.emit())
	UiMotion.attach_hover_lift(_reroll_btn, 1.04)
	top_hb.add_child(_reroll_btn)

	_close_btn = Button.new()
	_close_btn.text = LialoI18n.tr_key("ui.peddler.leave", {}, "Leave Stall")
	_close_btn.custom_minimum_size = Vector2(145, 38)
	LialoTheme.apply_button(_close_btn, LialoTheme.BORDER_BRONZE, true, 14, 8)
	_close_btn.pressed.connect(func(): close_requested.emit())
	UiMotion.attach_hover_lift(_close_btn, 1.04)
	top_hb.add_child(_close_btn)

	# Middle spacer so 3D counter remains unobstructed
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main_vb.add_child(spacer)

	# Bottom Inspector Plaque
	_inspector_panel = PanelContainer.new()
	_inspector_panel.visible = false
	_inspector_panel.add_theme_stylebox_override("panel", _make_hud_panel_style(Color(0.07, 0.055, 0.05, 0.92), Color(0.80, 0.62, 0.28)))
	main_vb.add_child(_inspector_panel)

	var insp_hb := HBoxContainer.new()
	insp_hb.add_theme_constant_override("separation", 18)
	_inspector_panel.add_child(insp_hb)

	var insp_vb := VBoxContainer.new()
	insp_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	insp_vb.add_theme_constant_override("separation", 4)
	insp_hb.add_child(insp_vb)

	var hdr_hb := HBoxContainer.new()
	hdr_hb.add_theme_constant_override("separation", 10)
	insp_vb.add_child(hdr_hb)

	_insp_badge_lbl = Label.new()
	_insp_badge_lbl.add_theme_font_size_override("font_size", 13)
	_insp_badge_lbl.add_theme_color_override("font_color", Color(0.95, 0.78, 0.38))
	hdr_hb.add_child(_insp_badge_lbl)

	_insp_title_lbl = Label.new()
	_insp_title_lbl.add_theme_font_size_override("font_size", 20)
	_insp_title_lbl.add_theme_color_override("font_color", Color(0.98, 0.94, 0.86))
	hdr_hb.add_child(_insp_title_lbl)

	_insp_desc_lbl = Label.new()
	_insp_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_insp_desc_lbl.add_theme_font_size_override("font_size", 14)
	_insp_desc_lbl.add_theme_color_override("font_color", Color(0.86, 0.82, 0.76))
	insp_vb.add_child(_insp_desc_lbl)

	var buy_vb := VBoxContainer.new()
	buy_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	buy_vb.add_theme_constant_override("separation", 6)
	insp_hb.add_child(buy_vb)

	_insp_cost_lbl = Label.new()
	_insp_cost_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_insp_cost_lbl.add_theme_font_size_override("font_size", 16)
	_insp_cost_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.36))
	buy_vb.add_child(_insp_cost_lbl)

	_insp_buy_btn = Button.new()
	_insp_buy_btn.custom_minimum_size = Vector2(165, 42)
	UiMotion.attach_hover_lift(_insp_buy_btn, 1.04)
	_insp_buy_btn.pressed.connect(func():
		var target_idx := _selected_idx if _selected_idx >= 0 else _hovered_idx
		if _can_buy_slot(target_idx):
			buy_requested.emit(target_idx)
	)
	buy_vb.add_child(_insp_buy_btn)


func _apply_hud_font() -> void:
	var body_f := _ui_font if _ui_font != null else LialoTheme.body_font()
	var disp_f := LialoTheme.display_font()
	if _title_lbl != null:
		_title_lbl.add_theme_font_override("font", disp_f)
	for lbl in [_coins_lbl, _insp_badge_lbl, _insp_title_lbl, _insp_desc_lbl, _insp_cost_lbl]:
		if lbl != null:
			lbl.add_theme_font_override("font", body_f)
	for btn in [_reroll_btn, _close_btn, _insp_buy_btn]:
		if btn != null:
			btn.add_theme_font_override("font", body_f)


func _update_hud_header() -> void:
	for s_info in _sign_labels:
		var slbl := s_info.get("lbl") as Label3D
		if is_instance_valid(slbl):
			slbl.font = LialoTheme.display_font()
			slbl.text = LialoI18n.tr_key(str(s_info.get("key", "")), {}, str(s_info.get("fallback", "")))
	if _title_lbl != null:
		_title_lbl.text = LialoI18n.tr_key("ui.peddler.title_win", {}, "★ PEDDLER'S WAGON  •  VICTORY SPOILS ★") if _after_win else LialoI18n.tr_key("ui.peddler.title", {}, "★ PEDDLER'S WAGON ★")
	if _coins_lbl != null:
		_coins_lbl.text = LialoI18n.tr_key("ui.peddler.coins", {"coins": _coins}, "%d Florins" % _coins)
	if _reroll_btn != null:
		_reroll_btn.text = LialoI18n.tr_key("ui.peddler.reroll", {"cost": _reroll_cost}, "Reroll (%d)" % _reroll_cost)
		_reroll_btn.disabled = (_coins < _reroll_cost)
	if _close_btn != null:
		_close_btn.text = LialoI18n.tr_key("ui.peddler.return_map", {}, "Return to Map") if _after_win else LialoI18n.tr_key("ui.peddler.leave", {}, "Leave Stall")


func _update_inspector(idx: int) -> void:
	if _inspector_panel == null or idx < 0 or idx >= _offers.size():
		return
	var off: Dictionary = _offers[idx]
	var accent: Color = off.get("col", off.get("accent", Color(1.0, 0.84, 0.30)))
	var sold := bool(off.get("bought", off.get("sold", false)))
	var cost := int(off.get("cost", 0))
	var raw_kind := str(off.get("kind", "curio"))
	var kind_fb := raw_kind.to_upper().replace("_", " ")
	var kind := LialoI18n.tr_key("ui.peddler.kind." + raw_kind, {}, kind_fb)

	_inspector_panel.visible = true
	_inspector_panel.add_theme_stylebox_override("panel", _make_hud_panel_style(Color(0.07, 0.055, 0.05, 0.92), accent))
	_insp_badge_lbl.text = "[%s]" % kind
	_insp_badge_lbl.add_theme_color_override("font_color", accent.lightened(0.25))
	_insp_title_lbl.text = str(off.get("title", off.get("name", LialoI18n.tr_key("ui.peddler.curio_fallback", {}, "Curio"))))
	var sub := str(off.get("sub", ""))
	var desc := str(off.get("desc", ""))
	_insp_desc_lbl.text = ("%s — %s" % [sub, desc]) if sub != "" else desc

	var sold_txt := LialoI18n.tr_key("ui.peddler.sold", {}, "SOLD")
	if sold:
		_insp_cost_lbl.text = sold_txt
		_insp_buy_btn.text = sold_txt
		_insp_buy_btn.disabled = true
		LialoTheme.apply_button(_insp_buy_btn, LialoTheme.BORDER_BRONZE, true, 15, 8)
	else:
		_insp_cost_lbl.text = LialoI18n.tr_key("ui.peddler.cost_florins", {"cost": cost}, "%d Florins" % cost)
		_insp_buy_btn.text = LialoI18n.tr_key("ui.peddler.buy", {"cost": cost}, "Buy (%d)" % cost)
		var can_afford := (_coins >= cost)
		_insp_buy_btn.disabled = not can_afford
		LialoTheme.apply_button(_insp_buy_btn, Color(0.98, 0.80, 0.28) if can_afford else LialoTheme.BORDER_BRONZE, true, 16, 8)


# ==============================================================================
# MESH & STYLE HELPERS
# ==============================================================================

func _make_std_mat(col: Color, roughness: float = 0.8, metallic: float = 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = roughness
	mat.metallic = metallic
	return mat


func _make_hud_panel_style(bg: Color, border: Color) -> StyleBoxFlat:
	return LialoTheme.make_panel_style(bg, border, 2, 12, 16, 10)


func _add_box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


func _add_cyl(parent: Node3D, top_r: float, bot_r: float, height: float, pos: Vector3, mat: Material, segs: int = 12) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = top_r
	cm.bottom_radius = bot_r
	cm.height = height
	cm.radial_segments = segs
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


func _add_torus(parent: Node3D, inner_r: float, outer_r: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = inner_r
	tm.outer_radius = outer_r
	tm.rings = 20
	tm.ring_segments = 10
	mi.mesh = tm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi
