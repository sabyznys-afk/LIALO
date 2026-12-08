class_name PirateOceanMap3D
extends SubViewportContainer

const LialoTheme := preload("res://scripts/ui/lialo_theme.gd")
const Toon := preload("res://scripts/toon_style.gd")
const CampaignStopProfiles := preload("res://scripts/campaign/campaign_stop_profiles.gd")

signal battle_requested(era_id: String, stage_idx: int)
signal back_to_world_requested()
signal story_replay_requested(era_id: String, stage_idx: int)
signal deck_requested()
signal shop_requested()
signal side_contract_requested(contract_id: String)
signal tavern_event_requested(era_id: String)

const NODE_POSITIONS: Array[Vector3] = [
	Vector3(-9.5, 0.0, 4.0),
	Vector3(-2.5, 0.0, -4.5),
	Vector3(3.5, 0.0, 4.5),
	Vector3(10.5, 0.0, -2.5),
]

var _era_id: String = "objavy"
var _lang: String = "en"
var _prof: Dictionary = {}
var _stages: Array = []
var _unlocked_max_idx: int = 0
var _era_cleared: bool = false
var _selected_idx: int = 0
var _time: float = 0.0

var _viewport: SubViewport
var _world_root: Node3D
var _cam: Camera3D
var _vessel_roots: Array[Node3D] = []
var _selection_ring: MeshInstance3D
var _ui_overlay: Control
var _nameplate_btns: Array[Button] = []

var _back_btn: Button
var _title_lbl: Label
var _gold_prog_lbl: Label
var _deck_btn: Button
var _shop_btn: Button
var _contracts_btn: Button
var _event_btn: Button
var _contracts_drawer: PanelContainer
var _contracts_vbox: VBoxContainer
var _synergy_pill_pan: PanelContainer
var _synergy_pill_lbl: Label
var _synergy_summary_cache: String = ""
var _info_panel: PanelContainer
var _info_city_lbl: Label
var _info_opp_lbl: Label
var _info_stats_lbl: Label
var _info_mod_lbl: Label
var _enter_btn: Button
var _story_btn: Button
var _sun_light: DirectionalLight3D

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_3d_scene()
	_build_hud()
	if not _synergy_summary_cache.is_empty():
		set_deck_synergy_summary(_synergy_summary_cache)


func apply_shadow_quality(sq: int) -> void:
	var q := clampi(sq, 0, 2)
	if is_instance_valid(_sun_light):
		_sun_light.shadow_enabled = (q > 0)
		_sun_light.shadow_blur = 2.1 if q == 1 else 1.25
		_sun_light.shadow_opacity = 0.68 if q == 1 else 0.82


func _build_3d_scene() -> void:
	_viewport = SubViewport.new()
	_viewport.own_world_3d = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	_viewport.msaa_3d = Viewport.MSAA_2X
	_viewport.physics_object_picking = false
	add_child(_viewport)

	_world_root = Node3D.new()
	_viewport.add_child(_world_root)

	# Sky & Atmosphere — atmospheric golden-hour antique maritime dusk matching World Map
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.08, 0.13, 0.22)
	sky_mat.sky_horizon_color = Color(0.68, 0.48, 0.30)
	sky_mat.ground_bottom_color = Color(0.06, 0.09, 0.13)
	sky_mat.ground_horizon_color = Color(0.56, 0.40, 0.26)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.58
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.fog_enabled = true
	env.fog_light_color = Color(0.42, 0.34, 0.26)
	env.fog_density = 0.011
	var we := WorldEnvironment.new()
	we.environment = env
	_world_root.add_child(we)

	_sun_light = DirectionalLight3D.new()
	_sun_light.rotation_degrees = Vector3(-42.0, 32.0, 0.0)
	_sun_light.light_color = Color(1.0, 0.90, 0.72)
	_sun_light.light_energy = 1.35
	_sun_light.shadow_enabled = true
	_sun_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	_sun_light.directional_shadow_max_distance = 65.0
	_sun_light.shadow_bias = 0.03
	_sun_light.shadow_normal_bias = 0.8
	_sun_light.shadow_blur = 1.25
	_sun_light.shadow_opacity = 0.82
	_world_root.add_child(_sun_light)

	_cam = Camera3D.new()
	_cam.position = Vector3(0.5, 11.8, 17.2)
	_cam.fov = 44.0
	_world_root.add_child(_cam)
	_cam.look_at(Vector3(0.5, 0.4, 0.5), Vector3.UP)

	# Stylized Sea of Thieves Ocean
	var ocean_mesh := PlaneMesh.new()
	ocean_mesh.size = Vector2(96.0, 96.0)
	ocean_mesh.subdivide_width = 48
	ocean_mesh.subdivide_depth = 48
	var ocean := MeshInstance3D.new()
	ocean.mesh = ocean_mesh
	if ResourceLoader.exists("res://shaders/pirate_ocean_water.gdshader"):
		var sm := ShaderMaterial.new()
		sm.shader = load("res://shaders/pirate_ocean_water.gdshader")
		ocean.material_override = sm
	else:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.06, 0.28, 0.44)
		ocean.material_override = mat
	_world_root.add_child(ocean)

	# Decorative rocky sea stacks
	var rock_spots := [
		Vector3(-14.0, -0.3, -5.0),
		Vector3(-6.2, -0.4, 7.2),
		Vector3(0.8, -0.3, -7.8),
		Vector3(6.5, -0.4, -7.5),
		Vector3(-12.5, -0.2, 8.5),
	]
	for rp in rock_spots:
		_spawn_sea_rock(rp)

	# Dashed 3D oak cask & brass lantern route buoys between 0 -> 1 -> 2 -> 3
	var cask_mat := StandardMaterial3D.new()
	cask_mat.albedo_color = Color(0.24, 0.15, 0.09)
	cask_mat.roughness = 0.82
	var brass_cap_mat := StandardMaterial3D.new()
	brass_cap_mat.albedo_color = Color(0.68, 0.50, 0.20)
	brass_cap_mat.metallic = 0.78
	brass_cap_mat.roughness = 0.36
	var lantern_wick_mat := StandardMaterial3D.new()
	lantern_wick_mat.albedo_color = Color(0.95, 0.76, 0.34)
	lantern_wick_mat.emission_enabled = true
	lantern_wick_mat.emission = Color(0.92, 0.66, 0.22)
	lantern_wick_mat.emission_energy_multiplier = 0.65
	for i in range(NODE_POSITIONS.size() - 1):
		var p0: Vector3 = NODE_POSITIONS[i]
		var p1: Vector3 = NODE_POSITIONS[i + 1]
		for k in range(1, 5):
			var t := float(k) / 5.0
			var bp := p0.lerp(p1, t)
			bp.y = 0.04
			var buoy := Node3D.new()
			buoy.position = bp
			var cask := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.13; cm.bottom_radius = 0.15; cm.height = 0.22; cm.radial_segments = 10
			cask.mesh = cm; cask.material_override = cask_mat
			buoy.add_child(cask)
			var cap := MeshInstance3D.new()
			var lm := CylinderMesh.new()
			lm.top_radius = 0.06; lm.bottom_radius = 0.08; lm.height = 0.10; lm.radial_segments = 8
			cap.mesh = lm; cap.position.y = 0.15; cap.material_override = lantern_wick_mat
			buoy.add_child(cap)
			var top_b := MeshInstance3D.new()
			var tm := CylinderMesh.new()
			tm.top_radius = 0.02; tm.bottom_radius = 0.09; tm.height = 0.06; tm.radial_segments = 8
			top_b.mesh = tm; top_b.position.y = 0.22; top_b.material_override = brass_cap_mat
			buoy.add_child(top_b)
			_world_root.add_child(buoy)

	# 3 Ships + 1 Boss Island (Port Royal) + Living Maritime Pennants & Rotating Lighthouse
	_vessel_roots.clear()
	_vessel_roots.append(_build_ship(NODE_POSITIONS[0], Color(0.14, 0.10, 0.10), Color(0.76, 0.16, 0.16), 0.32))
	_vessel_roots.append(_build_ship(NODE_POSITIONS[1], Color(0.24, 0.18, 0.12), Color(0.86, 0.68, 0.34), -0.40))
	_vessel_roots.append(_build_ship(NODE_POSITIONS[2], Color(0.12, 0.18, 0.34), Color(0.94, 0.92, 0.86), 0.55))
	var port_royal := _build_port_royal_island(NODE_POSITIONS[3])
	_vessel_roots.append(port_royal)
	_attach_living_pirate_atlas_details(port_royal)

	# Active Selection Ring on Water
	_selection_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 2.15
	torus.outer_radius = 2.45
	_selection_ring.mesh = torus
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(1.0, 0.82, 0.24)
	rmat.emission_enabled = true
	rmat.emission = Color(1.0, 0.78, 0.20)
	rmat.emission_energy_multiplier = 1.4
	_selection_ring.material_override = rmat
	_selection_ring.position = NODE_POSITIONS[0] + Vector3(0.0, 0.15, 0.0)
	_world_root.add_child(_selection_ring)

func _build_ship(pos: Vector3, hull_col: Color, sail_col: Color, yaw: float) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = yaw
	_world_root.add_child(root)

	var hull_mat := Toon.mat(hull_col.lightened(0.40).lerp(Color(0.86, 0.68, 0.50), 0.45), "res://assets/table/wood.png", 0.014, Vector2(2.0, 2.0))
	var trim_mat := Toon.pbr(Color(0.84, 0.66, 0.28), "", 0.28, 0.78)
	var sail_mat := Toon.mat(sail_col, "", 0.012)

	# Main hull
	var hull := MeshInstance3D.new()
	var hbox := BoxMesh.new()
	hbox.size = Vector3(1.25, 0.72, 3.30)
	hull.mesh = hbox
	hull.material_override = hull_mat
	hull.position = Vector3(0.0, 0.32, 0.0)
	root.add_child(hull)

	# Tapered prow beak + brass gunwale rails
	var prow := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.06; pm.bottom_radius = 0.58; pm.height = 1.05; pm.radial_segments = 6
	prow.mesh = pm
	prow.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	prow.position = Vector3(0.0, 0.34, 2.10)
	prow.material_override = hull_mat
	root.add_child(prow)

	for sx in [-0.63, 0.63]:
		var rail := MeshInstance3D.new()
		var rm := BoxMesh.new(); rm.size = Vector3(0.06, 0.09, 3.32)
		rail.mesh = rm; rail.position = Vector3(sx, 0.70, 0.0); rail.material_override = trim_mat
		root.add_child(rail)

	# Stern quarterdeck
	var stern := MeshInstance3D.new()
	var sbox := BoxMesh.new()
	sbox.size = Vector3(1.18, 0.55, 1.05)
	stern.mesh = sbox
	stern.material_override = hull_mat
	stern.position = Vector3(0.0, 0.82, -1.05)
	root.add_child(stern)

	# Bowsprit
	var bow := MeshInstance3D.new()
	var bcyl := CylinderMesh.new()
	bcyl.top_radius = 0.04
	bcyl.bottom_radius = 0.08
	bcyl.height = 1.55
	bow.mesh = bcyl
	bow.material_override = trim_mat
	bow.rotation_degrees = Vector3(68.0, 0.0, 0.0)
	bow.position = Vector3(0.0, 0.85, 2.05)
	root.add_child(bow)

	# 2 Masts + Yardarms + Sails
	for m_info in [
		{"z": 0.35, "h": 2.9, "sw": 1.65, "sh": 1.35},
		{"z": -0.75, "h": 2.35, "sw": 1.30, "sh": 1.05},
	]:
		var mast := MeshInstance3D.new()
		var mcyl := CylinderMesh.new()
		mcyl.top_radius = 0.05
		mcyl.bottom_radius = 0.08
		mcyl.height = float(m_info["h"])
		mast.mesh = mcyl
		mast.material_override = trim_mat
		mast.position = Vector3(0.0, 0.55 + float(m_info["h"]) * 0.5, float(m_info["z"]))
		root.add_child(mast)

		var yard := MeshInstance3D.new()
		var yc := CylinderMesh.new(); yc.top_radius = 0.03; yc.bottom_radius = 0.03; yc.height = float(m_info["sw"]) + 0.32
		yard.mesh = yc; yard.rotation_degrees.z = 90.0
		yard.position = Vector3(0.0, 1.15 + float(m_info["sh"]) + 0.04, float(m_info["z"]) + 0.08)
		yard.material_override = trim_mat
		root.add_child(yard)

		var sail := MeshInstance3D.new()
		var s_mesh := BoxMesh.new()
		s_mesh.size = Vector3(float(m_info["sw"]), float(m_info["sh"]), 0.08)
		sail.mesh = s_mesh
		sail.material_override = sail_mat
		sail.position = Vector3(0.0, 1.15 + float(m_info["sh"]) * 0.5, float(m_info["z"]) + 0.10)
		root.add_child(sail)

	return root

func _build_port_royal_island(pos: Vector3) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	_world_root.add_child(root)

	var sand_mat := Toon.mat(Color(0.80, 0.68, 0.46), "", 0.012)
	var rock_mat := Toon.mat(Color(0.56, 0.50, 0.44), "", 0.015)
	var fort_mat := Toon.mat(Color(0.68, 0.60, 0.50), "", 0.014)
	var roof_mat := Toon.mat(Color(0.68, 0.24, 0.18), "", 0.012)

	# Island base
	var base := MeshInstance3D.new()
	var bcyl := CylinderMesh.new()
	bcyl.top_radius = 2.65
	bcyl.bottom_radius = 3.45
	bcyl.height = 0.95
	base.mesh = bcyl
	base.material_override = sand_mat
	base.position = Vector3(0.0, 0.22, 0.0)
	root.add_child(base)

	# Central rocky bluff
	var hill := MeshInstance3D.new()
	var hcyl := CylinderMesh.new()
	hcyl.top_radius = 1.45
	hcyl.bottom_radius = 2.15
	hcyl.height = 1.10
	hill.mesh = hcyl
	hill.material_override = rock_mat
	hill.position = Vector3(0.2, 0.95, -0.2)
	root.add_child(hill)

	# Stone fortress keep + battlements
	var keep := MeshInstance3D.new()
	var kbox := BoxMesh.new()
	kbox.size = Vector3(1.45, 1.05, 1.35)
	keep.mesh = kbox
	keep.material_override = fort_mat
	keep.position = Vector3(0.2, 1.95, -0.2)
	root.add_child(keep)
	for cx_k in [-0.52, 0.0, 0.52]:
		for cz_k in [-0.52, 0.52]:
			var mer := MeshInstance3D.new()
			var mm := BoxMesh.new(); mm.size = Vector3(0.24, 0.20, 0.20)
			mer.mesh = mm; mer.material_override = fort_mat
			mer.position = Vector3(0.2 + cx_k, 2.55, -0.2 + cz_k)
			root.add_child(mer)

	# Lighthouse tower + glowing beacon
	var tower := MeshInstance3D.new()
	var tcyl := CylinderMesh.new()
	tcyl.top_radius = 0.24
	tcyl.bottom_radius = 0.34
	tcyl.height = 1.75
	tower.mesh = tcyl
	tower.material_override = fort_mat
	tower.position = Vector3(-0.75, 2.05, 0.45)
	root.add_child(tower)

	var lantern := MeshInstance3D.new()
	var lsph := SphereMesh.new()
	lsph.radius = 0.24
	lsph.height = 0.48
	lantern.mesh = lsph
	var lmat := StandardMaterial3D.new()
	lmat.albedo_color = Color(1.0, 0.88, 0.46)
	lmat.emission_enabled = true
	lmat.emission = Color(1.0, 0.74, 0.24)
	lmat.emission_energy_multiplier = 2.0
	lantern.material_override = lmat
	lantern.position = Vector3(-0.75, 3.05, 0.45)
	root.add_child(lantern)

	# Red fort cap
	var cap := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.05
	cone.bottom_radius = 0.36
	cone.height = 0.42
	cap.mesh = cone
	cap.material_override = roof_mat
	cap.position = Vector3(-0.75, 3.40, 0.45)
	root.add_child(cap)

	# Woodcut coastal palms using engraved pine/palm foliage texture
	var trunk_mat := Toon.mat(Color(0.54, 0.36, 0.20), "", 0.012)
	var leaf_mat := Toon.mat(Color(0.88, 0.90, 0.72), "res://assets/map/tree_foliage.png", 0.014, Vector2(2.0, 2.0))
	for p_off in [Vector3(1.55, 0.7, 0.85), Vector3(-1.45, 0.7, -0.95)]:
		var tr := MeshInstance3D.new()
		var t_mesh := CylinderMesh.new()
		t_mesh.top_radius = 0.08
		t_mesh.bottom_radius = 0.13
		t_mesh.height = 1.35
		tr.mesh = t_mesh
		tr.material_override = trunk_mat
		tr.position = p_off + Vector3(0.0, 0.65, 0.0)
		root.add_child(tr)

		var crown := MeshInstance3D.new()
		var c_mesh := CylinderMesh.new()
		c_mesh.top_radius = 0.04; c_mesh.bottom_radius = 0.68; c_mesh.height = 0.62; c_mesh.radial_segments = 8
		crown.mesh = c_mesh
		crown.material_override = leaf_mat
		crown.position = p_off + Vector3(0.0, 1.35, 0.0)
		root.add_child(crown)

	return root

func _spawn_sea_rock(pos: Vector3) -> void:
	var r := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.38
	mesh.bottom_radius = 1.08
	mesh.height = 1.35
	mesh.radial_segments = 7
	r.mesh = mesh
	r.material_override = Toon.mat(Color(0.46, 0.42, 0.38), "", 0.016)
	r.position = pos
	_world_root.add_child(r)

func _attach_living_pirate_atlas_details(port_royal: Node3D) -> void:
	var ship_flags: Array[MeshInstance3D] = []
	var flag_cols := [
		Color(0.86, 0.16, 0.14),
		Color(0.92, 0.72, 0.22),
		Color(0.94, 0.90, 0.80),
	]
	for si in range(mini(3, _vessel_roots.size())):
		var ship := _vessel_roots[si]
		var flag_mesh := BoxMesh.new()
		flag_mesh.size = Vector3(0.95, 0.42, 0.06)
		var fmi := MeshInstance3D.new()
		fmi.name = "LivingPennant_%d" % si
		fmi.mesh = flag_mesh
		fmi.position = Vector3(0.45, 3.05, 0.0)
		var fm := StandardMaterial3D.new()
		fm.albedo_color = flag_cols[si % flag_cols.size()]
		fm.roughness = 0.78
		fmi.material_override = fm
		ship.add_child(fmi)
		ship_flags.append(fmi)

	# Rotating Golden Lighthouse Tower + Sweeping Light Cone on Port Royal Boss Island
	var beacon_pivot: Node3D = null
	if is_instance_valid(port_royal):
		var tower := MeshInstance3D.new()
		var tmesh := CylinderMesh.new()
		tmesh.top_radius = 0.26
		tmesh.bottom_radius = 0.40
		tmesh.height = 2.4
		tower.mesh = tmesh
		tower.position = Vector3(1.15, 1.55, -0.45)
		var tmat := StandardMaterial3D.new()
		tmat.albedo_color = Color(0.76, 0.68, 0.54)
		tmat.roughness = 0.90
		tower.material_override = tmat
		port_royal.add_child(tower)

		var lantern := MeshInstance3D.new()
		var lmesh := SphereMesh.new()
		lmesh.radius = 0.28
		lantern.mesh = lmesh
		lantern.position = Vector3(0.0, 1.32, 0.0)
		var lmat := StandardMaterial3D.new()
		lmat.albedo_color = Color(1.0, 0.90, 0.50)
		lmat.emission_enabled = true
		lmat.emission = Color(1.0, 0.80, 0.26)
		lmat.emission_energy_multiplier = 2.4
		lantern.material_override = lmat
		tower.add_child(lantern)

		beacon_pivot = Node3D.new()
		beacon_pivot.name = "PortRoyalLighthousePivot"
		lantern.add_child(beacon_pivot)

		var cone := MeshInstance3D.new()
		var cmesh := CylinderMesh.new()
		cmesh.top_radius = 0.14
		cmesh.bottom_radius = 1.65
		cmesh.height = 7.2
		cone.mesh = cmesh
		cone.rotation_degrees = Vector3(0.0, 0.0, 86.0)
		cone.position = Vector3(3.6, -0.15, 0.0)
		var cmat := StandardMaterial3D.new()
		cmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		cmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		cmat.albedo_color = Color(1.0, 0.84, 0.36, 0.16)
		cmat.cull_mode = BaseMaterial3D.CULL_DISABLED
		cone.material_override = cmat
		beacon_pivot.add_child(cone)

	var anim_timer := Timer.new()
	anim_timer.name = "LivingPiratePropsTicker"
	anim_timer.wait_time = 0.033
	anim_timer.autostart = true
	anim_timer.timeout.connect(func() -> void:
		if not visible:
			return
		var pt := float(anim_timer.get_meta("pt", 0.0)) + 0.033
		anim_timer.set_meta("pt", pt)
		if is_instance_valid(beacon_pivot):
			beacon_pivot.rotate_y(0.033 * 0.95)
		for fi in range(ship_flags.size()):
			var fm_node := ship_flags[fi]
			if is_instance_valid(fm_node):
				fm_node.rotation_degrees.y = sin(pt * 4.6 + float(fi) * 1.3) * 18.0
				fm_node.rotation_degrees.z = cos(pt * 3.8 + float(fi)) * 6.0
	)
	_world_root.add_child(anim_timer)


func _build_hud() -> void:
	_ui_overlay = Control.new()
	_ui_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ui_overlay.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_ui_overlay)

	var woodcut_post := ColorRect.new()
	woodcut_post.name = "WoodcutOceanFilter"
	woodcut_post.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	woodcut_post.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var woodcut_shader := load("res://shaders/regional_map_woodcut.gdshader") as Shader
	if woodcut_shader:
		var mat := ShaderMaterial.new()
		mat.shader = woodcut_shader
		mat.set_shader_parameter("edge_strength", 1.05)
		mat.set_shader_parameter("hatch_strength", 0.62)
		mat.set_shader_parameter("sepia_warmth", 0.38)
		mat.set_shader_parameter("vignette_strength", 0.44)
		woodcut_post.material = mat
	_ui_overlay.add_child(woodcut_post)

	# Top bar
	var top_bar := HBoxContainer.new()
	top_bar.anchor_left = 0.0
	top_bar.anchor_right = 1.0
	top_bar.anchor_top = 0.0
	top_bar.anchor_bottom = 0.0
	top_bar.offset_left = 22.0
	top_bar.offset_top = 18.0
	top_bar.offset_right = -22.0
	top_bar.offset_bottom = 66.0
	top_bar.add_theme_constant_override("separation", 16)
	_ui_overlay.add_child(top_bar)

	_back_btn = Button.new()
	_back_btn.text = "← WORLD MAP"
	_back_btn.custom_minimum_size = Vector2(168, 42)
	LialoTheme.apply_button(_back_btn, LialoTheme.BORDER_GOLD, true, 15, 8)
	_back_btn.pressed.connect(func() -> void: back_to_world_requested.emit())
	top_bar.add_child(_back_btn)

	var title_box := PanelContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.add_theme_stylebox_override("panel", LialoTheme.make_panel_style(LialoTheme.BG_WALNUT, LialoTheme.BORDER_GOLD, 2, 10, 12, 6))
	top_bar.add_child(title_box)

	_title_lbl = Label.new()
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	LialoTheme.apply_label(_title_lbl, 20, LialoTheme.TEXT_GOLD, true)
	title_box.add_child(_title_lbl)

	var right_box := HBoxContainer.new()
	right_box.add_theme_constant_override("separation", 8)
	top_bar.add_child(right_box)

	var gp_pill := PanelContainer.new()
	gp_pill.add_theme_stylebox_override("panel", LialoTheme.make_pill_style(LialoTheme.BG_WALNUT, LialoTheme.BORDER_GOLD, 8, 10, 4))
	right_box.add_child(gp_pill)

	_gold_prog_lbl = Label.new()
	_gold_prog_lbl.custom_minimum_size = Vector2(104, 40)
	_gold_prog_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_gold_prog_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	LialoTheme.apply_label(_gold_prog_lbl, 14, LialoTheme.TEXT_GOLD, true)
	gp_pill.add_child(_gold_prog_lbl)

	_deck_btn = Button.new()
	_deck_btn.text = "DECK"
	_deck_btn.custom_minimum_size = Vector2(92, 42)
	LialoTheme.apply_button(_deck_btn, LialoTheme.BORDER_GOLD, true, 14, 8)
	_deck_btn.pressed.connect(func() -> void: deck_requested.emit())
	right_box.add_child(_deck_btn)

	_shop_btn = Button.new()
	_shop_btn.text = "SHOP"
	_shop_btn.custom_minimum_size = Vector2(92, 42)
	LialoTheme.apply_button(_shop_btn, LialoTheme.BORDER_GOLD_BRIGHT, true, 14, 8)
	_shop_btn.pressed.connect(func() -> void: shop_requested.emit())
	right_box.add_child(_shop_btn)

	_contracts_btn = Button.new()
	_contracts_btn.text = "CONTRACTS"
	_contracts_btn.custom_minimum_size = Vector2(94, 42)
	LialoTheme.apply_button(_contracts_btn, LialoTheme.BORDER_GOLD, true, 13, 8)
	_contracts_btn.pressed.connect(_toggle_contracts_drawer)
	right_box.add_child(_contracts_btn)

	_event_btn = Button.new()
	_event_btn.text = "EVENT"
	_event_btn.custom_minimum_size = Vector2(82, 42)
	LialoTheme.apply_button(_event_btn, Color(0.42, 0.78, 0.56), true, 13, 8)
	_event_btn.pressed.connect(func() -> void: tavern_event_requested.emit(_era_id))
	right_box.add_child(_event_btn)

	_contracts_drawer = PanelContainer.new()
	_contracts_drawer.name = "SideContractsDrawer"
	_contracts_drawer.anchor_left = 0.0
	_contracts_drawer.anchor_right = 0.0
	_contracts_drawer.anchor_top = 0.0
	_contracts_drawer.anchor_bottom = 0.0
	_contracts_drawer.offset_left = 24.0
	_contracts_drawer.offset_right = 410.0
	_contracts_drawer.offset_top = 80.0
	_contracts_drawer.offset_bottom = 490.0
	_contracts_drawer.visible = false
	_contracts_drawer.add_theme_stylebox_override("panel", LialoTheme.make_panel_style(LialoTheme.BG_WALNUT, LialoTheme.BORDER_GOLD, 2, 10, 12, 10))
	_ui_overlay.add_child(_contracts_drawer)

	var drawer_scroll := ScrollContainer.new()
	drawer_scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	drawer_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_contracts_drawer.add_child(drawer_scroll)

	_contracts_vbox = VBoxContainer.new()
	_contracts_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_contracts_vbox.add_theme_constant_override("separation", 8)
	drawer_scroll.add_child(_contracts_vbox)

	# Floating nameplate buttons projected above ships/island
	_nameplate_btns.clear()
	for i in range(4):
		var nb := Button.new()
		nb.custom_minimum_size = Vector2(180, 34)
		nb.add_theme_font_override("font", LialoTheme.display_font())
		nb.add_theme_font_size_override("font_size", 13)
		var idx := i
		nb.pressed.connect(func() -> void: select_stage(idx))
		_ui_overlay.add_child(nb)
		_nameplate_btns.append(nb)

	# Bottom-Right Info Card
	_info_panel = PanelContainer.new()
	_info_panel.anchor_left = 1.0
	_info_panel.anchor_right = 1.0
	_info_panel.anchor_top = 1.0
	_info_panel.anchor_bottom = 1.0
	_info_panel.offset_left = -396.0
	_info_panel.offset_top = -256.0
	_info_panel.offset_right = -24.0
	_info_panel.offset_bottom = -22.0
	_info_panel.add_theme_stylebox_override("panel", LialoTheme.make_panel_style(LialoTheme.BG_WALNUT, LialoTheme.BORDER_GOLD, 2, 12, 16, 14))
	_ui_overlay.add_child(_info_panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_bottom", 14)
	_info_panel.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	margin.add_child(vbox)

	_info_city_lbl = Label.new()
	_info_city_lbl.add_theme_font_override("font", LialoTheme.display_font())
	_info_city_lbl.add_theme_font_size_override("font_size", 21)
	_info_city_lbl.add_theme_color_override("font_color", Color(0.99, 0.84, 0.42))
	vbox.add_child(_info_city_lbl)

	_info_opp_lbl = Label.new()
	_info_opp_lbl.add_theme_font_override("font", LialoTheme.body_font())
	_info_opp_lbl.add_theme_font_size_override("font_size", 15)
	_info_opp_lbl.add_theme_color_override("font_color", Color(0.94, 0.90, 0.82))
	_info_opp_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(_info_opp_lbl)

	_info_stats_lbl = Label.new()
	_info_stats_lbl.add_theme_font_override("font", LialoTheme.body_font())
	_info_stats_lbl.add_theme_font_size_override("font_size", 14)
	_info_stats_lbl.add_theme_color_override("font_color", Color(0.76, 0.90, 0.72))
	vbox.add_child(_info_stats_lbl)

	_info_mod_lbl = Label.new()
	_info_mod_lbl.add_theme_font_override("font", LialoTheme.body_font())
	_info_mod_lbl.add_theme_font_size_override("font_size", 13)
	_info_mod_lbl.add_theme_color_override("font_color", Color(0.88, 0.76, 0.56))
	_info_mod_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info_mod_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(_info_mod_lbl)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 8)
	vbox.add_child(btn_row)

	_enter_btn = Button.new()
	_enter_btn.custom_minimum_size = Vector2(0, 44)
	_enter_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_enter_btn.add_theme_font_override("font", LialoTheme.display_font())
	_enter_btn.add_theme_font_size_override("font_size", 16)
	_enter_btn.add_theme_color_override("font_color", Color(0.12, 0.08, 0.03))
	_enter_btn.add_theme_stylebox_override("normal", _make_panel_style(Color(0.92, 0.72, 0.24), Color(1.0, 0.90, 0.55), 2, 8))
	_enter_btn.add_theme_stylebox_override("hover", _make_panel_style(Color(0.98, 0.80, 0.34), Color(1.0, 0.96, 0.72), 2, 8))
	_enter_btn.add_theme_stylebox_override("disabled", _make_panel_style(Color(0.28, 0.24, 0.20, 0.8), Color(0.45, 0.38, 0.30), 1, 8))
	_enter_btn.pressed.connect(func() -> void:
		if _is_stage_playable(_selected_idx):
			battle_requested.emit(_era_id, _selected_idx)
	)
	btn_row.add_child(_enter_btn)

	_story_btn = Button.new()
	_story_btn.custom_minimum_size = Vector2(96, 44)
	_story_btn.add_theme_font_override("font", LialoTheme.display_font())
	_story_btn.add_theme_font_size_override("font_size", 14)
	_story_btn.add_theme_color_override("font_color", Color(0.96, 0.89, 0.72))
	_story_btn.add_theme_stylebox_override("normal", _make_panel_style(Color(0.10, 0.14, 0.18, 0.94), Color(0.76, 0.58, 0.24), 2, 8))
	_story_btn.add_theme_stylebox_override("hover", _make_panel_style(Color(0.16, 0.24, 0.30, 0.98), Color(0.98, 0.82, 0.36), 2, 8))
	_story_btn.pressed.connect(func() -> void:
		story_replay_requested.emit(_era_id, _selected_idx)
	)
	btn_row.add_child(_story_btn)
	set_process(false)

func open_region(era_id: String, prof: Dictionary, lang: String = "en") -> void:
	_era_id = era_id
	_prof = prof
	_lang = lang
	_stages = LialoCatalog.ERA_STAGES.get(era_id, [])
	var es_map: Dictionary = prof.get("era_stage", {})
	var ec_map: Dictionary = prof.get("era_cleared", {})
	_era_cleared = bool(ec_map.get(era_id, false))
	_unlocked_max_idx = (_stages.size() - 1) if _era_cleared else clampi(int(es_map.get(era_id, 0)), 0, maxi(0, _stages.size() - 1))
	_selected_idx = _unlocked_max_idx

	_back_btn.text = LialoI18n.tr_text("← WORLD MAP", "← MAPA SVĚTA", lang)
	_title_lbl.text = LialoI18n.tr_text("AGE OF PIRACY — CARIBBEAN SEAS (3D)", "VĚK PIRÁTŮ — KARIBSKÉ MOŘE (3D)", lang)
	var cur_gold := int(prof.get("gold", 200))
	var prog_str := "4/4 ★" if _era_cleared else ("%d/4" % (_unlocked_max_idx + 1))
	_gold_prog_lbl.text = "%dg • %s" % [cur_gold, prog_str]
	_deck_btn.text = LialoI18n.tr_text("DECK", "BALÍČEK", lang)
	_shop_btn.text = LialoI18n.tr_text("SHOP", "OBCHOD", lang)
	if is_instance_valid(_contracts_btn):
		_contracts_btn.text = LialoI18n.tr_text("CONTRACTS", "ZAKÁZKY", lang)
	if is_instance_valid(_event_btn):
		_event_btn.text = LialoI18n.tr_text("EVENT", "UDÁLOST", lang)
	if is_instance_valid(_contracts_drawer):
		_contracts_drawer.visible = false
	_sync_synergy_pill_visibility()
	_rebuild_contracts_drawer()

	if _selected_idx >= 0 and _selected_idx < NODE_POSITIONS.size():
		_selection_ring.position = NODE_POSITIONS[_selected_idx] + Vector3(0.0, 0.15, 0.0)

	_refresh_nameplates()
	_update_info_card()
	set_process(true)
	show()

func close_region() -> void:
	if is_instance_valid(_contracts_drawer):
		_contracts_drawer.visible = false
	Toon.clear_era_textures("")
	set_process(false)
	hide()

func set_deck_synergy_summary(summary_text: String) -> void:
	_synergy_summary_cache = summary_text
	if is_instance_valid(_synergy_pill_pan) and is_instance_valid(_ui_overlay) and _synergy_pill_pan.get_parent() != _ui_overlay:
		_synergy_pill_pan.reparent(_ui_overlay)
	if not is_instance_valid(_synergy_pill_lbl):
		var parent_node: Node = _ui_overlay if is_instance_valid(_ui_overlay) else self
		var syn_pan := PanelContainer.new()
		syn_pan.name = "DeckSynergyPill"
		syn_pan.anchor_left = 0.0
		syn_pan.anchor_top = 0.0
		syn_pan.offset_left = 22.0
		syn_pan.offset_top = 72.0
		syn_pan.offset_right = 396.0
		syn_pan.offset_bottom = 102.0
		syn_pan.mouse_filter = Control.MOUSE_FILTER_IGNORE
		syn_pan.add_theme_stylebox_override("panel", LialoTheme.make_pill_style(LialoTheme.BG_WALNUT, LialoTheme.BORDER_GOLD, 8, 12, 4))
		parent_node.add_child(syn_pan)
		_synergy_pill_pan = syn_pan
		_synergy_pill_lbl = Label.new()
		LialoTheme.apply_label(_synergy_pill_lbl, 12, LialoTheme.TEXT_IVORY, false)
		_synergy_pill_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_synergy_pill_lbl.clip_text = true
		_synergy_pill_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		syn_pan.add_child(_synergy_pill_lbl)
	_synergy_pill_lbl.text = summary_text
	_sync_synergy_pill_visibility()

func _sync_synergy_pill_visibility() -> void:
	if is_instance_valid(_synergy_pill_pan):
		_synergy_pill_pan.visible = (not _synergy_summary_cache.is_empty()) and not (is_instance_valid(_contracts_drawer) and _contracts_drawer.visible)

func _toggle_contracts_drawer() -> void:
	if is_instance_valid(_contracts_drawer):
		_rebuild_contracts_drawer()
		_contracts_drawer.visible = not _contracts_drawer.visible
		_sync_synergy_pill_visibility()

func _rebuild_contracts_drawer() -> void:
	if not is_instance_valid(_contracts_vbox):
		return
	for ch in _contracts_vbox.get_children():
		_contracts_vbox.remove_child(ch)
		ch.queue_free()
	var hdr := Label.new()
	hdr.text = LialoI18n.tr_text("SIDE CONTRACTS", "VEDLEJŠÍ ZAKÁZKY", _lang)
	hdr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hdr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	LialoTheme.apply_label(hdr, 14, LialoTheme.TEXT_GOLD, true, 2)
	_contracts_vbox.add_child(hdr)

	var completed: Array = _prof.get("completed_side_missions", []) if _prof.get("completed_side_missions", []) is Array else []
	var contracts := CampaignExpansionData.get_all_contracts_for_era(_era_id).duplicate()
	if LoreCodexData.is_act_vi_unlocked(_prof):
		contracts.append(CampaignExpansionData.ACT_VI_CONTRACT)

	for c in contracts:
		var cid := String(c.get("id", ""))
		var done := (cid in completed)
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		LialoTheme.apply_panel(card, LialoTheme.BG_WALNUT_DEEP, LialoTheme.BORDER_GOLD if not done else Color(0.40, 0.72, 0.48), 1, 8, 10, 8)
		var cvb := VBoxContainer.new()
		cvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cvb.add_theme_constant_override("separation", 4)
		card.add_child(cvb)

		var t_lbl := Label.new()
		var ctitle := LialoI18n.tr_field(c, "title_en", "title_cs", _lang)
		if ctitle.is_empty():
			ctitle = cid
		t_lbl.text = ("%s " % ("✓" if done else "•")) + ctitle
		t_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		LialoTheme.apply_label(t_lbl, 13, LialoTheme.TEXT_GOLD, false, 2)
		cvb.add_child(t_lbl)

		var d_lbl := Label.new()
		d_lbl.text = LialoI18n.tr_field(c, "desc_en", "desc_cs", _lang)
		d_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		LialoTheme.apply_label(d_lbl, 11, LialoTheme.TEXT_IVORY, false, 1)
		cvb.add_child(d_lbl)

		var play_btn := Button.new()
		play_btn.text = LialoI18n.tr_text("CHALLENGE (+%d Fl)", "HRÁT (+%d Fl)", _lang) % int(c.get("gold", 80))
		play_btn.custom_minimum_size = Vector2(0, 32)
		LialoTheme.apply_button(play_btn, LialoTheme.BORDER_GOLD, true, 12, 6)
		var cap_cid := cid
		play_btn.pressed.connect(func() -> void: side_contract_requested.emit(cap_cid))
		cvb.add_child(play_btn)
		_contracts_vbox.add_child(card)

func get_selected_stage_idx() -> int:
	return _selected_idx

func select_stage(st_idx: int) -> void:
	if st_idx < 0 or st_idx >= _stages.size():
		return
	_selected_idx = st_idx
	_refresh_nameplates()
	_update_info_card()
	if st_idx < NODE_POSITIONS.size():
		_selection_ring.position = NODE_POSITIONS[st_idx] + Vector3(0.0, 0.15, 0.0)

func _is_stage_playable(st_idx: int) -> bool:
	return _era_cleared or st_idx <= _unlocked_max_idx

func _refresh_nameplates() -> void:
	for i in range(mini(_stages.size(), _nameplate_btns.size())):
		var st: Dictionary = _stages[i]
		var nb: Button = _nameplate_btns[i]
		var is_completed := _era_cleared or (i < _unlocked_max_idx)
		var is_active := (not _era_cleared) and (i == _unlocked_max_idx)
		var is_boss := (i == _stages.size() - 1)
		var is_sel := (i == _selected_idx)
		var c_name := LialoI18n.tr_field(st, "city_name", "city_name_cs", _lang)
		if c_name == "":
			c_name = "Ship"
		var prefix := "★ " if is_completed else ("♛ " if (is_active and is_boss) else ("⚔ " if is_active else "🔒 "))
		nb.text = prefix + c_name
		if is_completed:
			nb.add_theme_color_override("font_color", LialoTheme.TEXT_GOLD)
			nb.add_theme_stylebox_override("normal", _make_panel_style(LialoTheme.BG_WALNUT, LialoTheme.BORDER_GOLD_BRIGHT if is_sel else LialoTheme.BORDER_GOLD, 3 if is_sel else 2, 8))
		elif is_active:
			nb.add_theme_color_override("font_color", LialoTheme.TEXT_IVORY)
			nb.add_theme_stylebox_override("normal", _make_panel_style(Color(0.22, 0.12, 0.08, 0.96), LialoTheme.BORDER_GOLD_BRIGHT if is_sel else LialoTheme.BORDER_GOLD, 3 if is_sel else 2, 8))
		else:
			nb.add_theme_color_override("font_color", LialoTheme.TEXT_MUTED)
			nb.add_theme_stylebox_override("normal", _make_panel_style(LialoTheme.BG_WALNUT_DEEP, Color(0.36, 0.29, 0.20), 2, 8))

func _update_info_card() -> void:
	if _selected_idx < 0 or _selected_idx >= _stages.size():
		return
	var st: Dictionary = _stages[_selected_idx]
	var enriched := CampaignStopProfiles.enrich_stage_data(_era_id, _selected_idx, st, _lang)
	var is_boss := (_selected_idx == _stages.size() - 1)
	var city := LialoI18n.tr_field(enriched, "city_name", "city_name_cs", _lang)
	var opp := LialoI18n.tr_field(enriched, "stage_name", "stage_name_cs", _lang)
	var asc := int(_prof.get("ascension", 1))
	var diff := str(_prof.get("campaign_difficulty", "traveler"))
	var target := LialoCatalog.compute_target_score(_era_id, _selected_idx, asc, 0, diff)
	var gold := int(enriched.get("gold", 120))
	var mod_txt := LialoI18n.tr_field(enriched, "boss_desc", "boss_desc_cs", _lang)
	var sub_t := LialoI18n.tr_field(enriched, "subtitle_en", "subtitle_cs", _lang)
	var hint_t := LialoI18n.tr_field(enriched, "stop_hint_en", "stop_hint_cs", _lang)

	_info_city_lbl.text = ("%s  [BOSS]" if is_boss else "%s  (%d/4)") % ([city] if is_boss else [city, _selected_idx + 1])
	_info_opp_lbl.text = ("%s — %s" % [opp, sub_t]) if sub_t != "" else opp
	_info_stats_lbl.text = LialoI18n.tr_text("Target: %d pts  •  Reward: +%d Florins", "Cíl: %d b.  •  Odměna: +%d zlaťáků", _lang) % [target, gold]
	if mod_txt == "":
		_info_mod_lbl.text = LialoI18n.tr_text("Naval skirmish — no sea curses active.", "Námořní přestřelka — žádné kletby moře.", _lang)
	else:
		_info_mod_lbl.text = (mod_txt + "\n" + hint_t) if hint_t != "" else mod_txt

	var playable := _is_stage_playable(_selected_idx)
	_enter_btn.disabled = not playable
	if playable:
		_enter_btn.text = LialoI18n.tr_text("ENTER BATTLE", "VSTOUPIT DO BITVY", _lang)
	else:
		_enter_btn.text = LialoI18n.tr_text("LOCKED — CLEAR PREVIOUS", "ZAMČENO — PORAŽ PŘEDCHOZÍ", _lang)
	_story_btn.text = LialoI18n.tr_text("STORY", "PŘÍBĚH", _lang)
	_story_btn.visible = playable and (_selected_idx == 0 or _selected_idx == 2 or _selected_idx == 3)

func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	# Gentle wave bobbing on the 3 pirate/navy ships
	for i in range(mini(3, _vessel_roots.size())):
		var ship := _vessel_roots[i]
		ship.position.y = sin(_time * 1.8 + float(i) * 1.7) * 0.14
		ship.rotation.z = sin(_time * 1.4 + float(i) * 2.1) * 0.055
		ship.rotation.x = cos(_time * 1.1 + float(i) * 1.3) * 0.03

	_selection_ring.rotation.y += delta * 0.9

	# Subtle mouse camera sway
	var sz := size
	if sz.x > 10.0 and sz.y > 10.0:
		var m := get_viewport().get_mouse_position()
		var norm := ((m / sz) - Vector2(0.5, 0.5)) * 2.0
		norm.x = clampf(norm.x, -1.0, 1.0)
		norm.y = clampf(norm.y, -1.0, 1.0)
		var target_cam := Vector3(0.5 + norm.x * 0.8, 11.8 - norm.y * 0.4, 17.2)
		_cam.position = _cam.position.lerp(target_cam, clampf(delta * 4.0, 0.0, 1.0))
		_cam.look_at(Vector3(0.5, 0.4, 0.5), Vector3.UP)

	# Project 3D anchor points to 2D floating nameplates
	for i in range(mini(NODE_POSITIONS.size(), _nameplate_btns.size())):
		var anchor_3d := NODE_POSITIONS[i] + Vector3(0.0, 3.6 if i == 3 else 3.2, 0.0)
		if not _cam.is_position_behind(anchor_3d):
			var sp := _cam.unproject_position(anchor_3d)
			var nb := _nameplate_btns[i]
			nb.position = Vector2(clampf(sp.x - nb.size.x * 0.5, 16.0, maxf(16.0, sz.x - nb.size.x - 16.0)), clampf(sp.y - 18.0, 74.0, maxf(74.0, sz.y - 60.0)))
			nb.visible = true
		else:
			_nameplate_btns[i].visible = false

func _make_panel_style(bg_col: Color, border_col: Color, border_w: int, radius: int) -> StyleBoxFlat:
	return LialoTheme.make_panel_style(bg_col, border_col, border_w, radius, 10, 6)
