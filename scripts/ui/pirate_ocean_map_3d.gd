class_name PirateOceanMap3D
extends SubViewportContainer

const LialoTheme := preload("res://scripts/ui/lialo_theme.gd")
const Toon := preload("res://scripts/toon_style.gd")
const CampaignStopProfiles := preload("res://scripts/campaign/campaign_stop_profiles.gd")
const CampaignEncounterAtlas := preload("res://scripts/campaign/campaign_encounter_atlas.gd")
const MeshBatchHelper := preload("res://scripts/core/mesh_batch_helper.gd")
const UiMotion := preload("res://scripts/ui/ui_motion.gd")

const WORLD_W := 46.0
const WORLD_D := 30.0
const MIN_ZOOM := 0.68
const MAX_ZOOM := 1.75
const DEFAULT_ZOOM := 1.00
const BASE_CAM_HEIGHT := 11.6
const BASE_CAM_Z_BACK := 13.8

signal battle_requested(era_id: String, stage_idx: int)
signal encounter_requested(era_id: String, encounter_idx: int)
signal back_to_world_requested()
signal story_replay_requested(era_id: String, stage_idx: int)
signal deck_requested()
signal shop_requested()
signal side_contract_requested(contract_id: String)
signal tavern_event_requested(era_id: String)

const NODE_POSITIONS: Array[Vector3] = [
	Vector3(-16.2, 0.0, 6.2),   # 0: Queen Anne's Revenge
	Vector3(-12.4, 0.0, -7.0),  # 1: Nassau Shoal
	Vector3(-9.6, 0.0, 9.6),    # 2: Herring Hold Cove (Optional)
	Vector3(-4.8, 0.0, -5.8),   # 3: Whydah Gally
	Vector3(-3.6, 0.0, 5.4),    # 4: Tortuga Wharf
	Vector3(1.8, 0.0, -8.8),    # 5: Hurricane Atoll (Optional)
	Vector3(4.6, 0.0, 5.8),     # 6: HMS Pearl
	Vector3(10.8, 0.0, 9.2),    # 7: Sargasso Reef
	Vector3(11.6, 0.0, -6.2),   # 8: Fort Charles
	Vector3(16.6, 0.0, -1.8),   # 9: Port Royal Citadel (Boss)
]

var _era_id: String = "objavy"
var _lang: String = "en"
var _prof: Dictionary = {}
var _stages: Array = []
var _unlocked_max_idx: int = 0
var _era_cleared: bool = false
var _selected_idx: int = 0
var _hovered_idx: int = -1
var _time: float = 0.0
var _cam_pan: Vector2 = Vector2.ZERO
var _cam_pan_target: Vector2 = Vector2.ZERO
var _cam_zoom: float = DEFAULT_ZOOM
var _cam_zoom_target: float = DEFAULT_ZOOM
var _drag_pending: bool = false
var _dragging: bool = false
var _drag_start: Vector2 = Vector2.ZERO
var _drag_last: Vector2 = Vector2.ZERO
var _suppress_next_click: bool = false

var _viewport: SubViewport
var _world_root: Node3D
var _static_ocean_props: Node3D
var _cam: Camera3D
var _vessel_roots: Array[Node3D] = []
var _selection_ring: MeshInstance3D
var _ui_overlay: Control
var _trail_canvas: Control
var _top_bar: HBoxContainer
var _nav_dock: PanelContainer
var _zoom_lbl: Label
var _nameplate_btns: Array[Button] = []
var _landmark_btns: Array[Button] = []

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
	resized.connect(_sync_viewport_resolution)
	_sync_viewport_resolution()
	if not _synergy_summary_cache.is_empty():
		set_deck_synergy_summary(_synergy_summary_cache)


func _sync_viewport_resolution() -> void:
	if not is_instance_valid(_viewport):
		return
	stretch_shrink = 1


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
	_viewport.msaa_3d = Viewport.MSAA_4X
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
	_cam.fov = 42.0
	_world_root.add_child(_cam)
	_apply_camera_transform()

	# Opaque Stylized Animated Caribbean Ocean spanning cleanly to horizon
	var ocean_mesh := PlaneMesh.new()
	ocean_mesh.size = Vector2(160.0, 160.0)
	ocean_mesh.subdivide_width = 80
	ocean_mesh.subdivide_depth = 80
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

	_static_ocean_props = Node3D.new()
	_static_ocean_props.name = "StaticOceanProps"
	_world_root.add_child(_static_ocean_props)

	# Distant Horizon Caribbean Archipelago Islands (sculpted Blender island + palm groves)
	var horizon_rng := RandomNumberGenerator.new()
	horizon_rng.seed = 1718
	for hi in range(14):
		var ha := float(hi) * TAU / 14.0 + horizon_rng.randf_range(-0.12, 0.12)
		var hpos := Vector3(cos(ha) * horizon_rng.randf_range(24.0, 35.0), -0.08, sin(ha) * horizon_rng.randf_range(16.0, 24.0))
		var h_isle := _spawn_kit("res://assets/models/env_kits/env_pirate_island.glb", hpos, horizon_rng.randf() * TAU, Vector3.ONE * horizon_rng.randf_range(1.65, 2.65), _static_ocean_props)
		if h_isle != null:
			_spawn_kit("res://assets/models/env_kits/env_palm_tree.glb", hpos + Vector3(0.4, 0.9, 0.3), horizon_rng.randf() * TAU, Vector3.ONE * 0.72, _static_ocean_props)

	# Decorative rocky sea stacks
	var rock_spots := [
		Vector3(-19.5, -0.3, -8.0),
		Vector3(-14.2, -0.4, 2.2),
		Vector3(0.8, -0.3, -11.4),
		Vector3(8.5, -0.4, -10.5),
		Vector3(-17.5, -0.2, 11.2),
		Vector3(14.8, -0.3, 10.6),
	]
	for rp in rock_spots:
		_spawn_sea_rock(rp, _static_ocean_props)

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
			_static_ocean_props.add_child(buoy)

	# Main Ships & Islands across the 10-encounter Caribbean route + Living Maritime Pennants & Lighthouse
	_vessel_roots.clear()
	_vessel_roots.append(_build_ship(NODE_POSITIONS[0], Color(0.14, 0.10, 0.10), Color(0.76, 0.16, 0.16), 0.32))
	_vessel_roots.append(_build_ship(NODE_POSITIONS[3], Color(0.24, 0.18, 0.12), Color(0.86, 0.68, 0.34), -0.40))
	_vessel_roots.append(_build_ship(NODE_POSITIONS[6], Color(0.12, 0.18, 0.34), Color(0.94, 0.92, 0.86), 0.55))
	var port_royal := _build_port_royal_island(NODE_POSITIONS[9])
	_vessel_roots.append(port_royal)
	_attach_living_pirate_atlas_details(port_royal)
	# Differentiated maritime coves, wharfs, bastion forts, and reefs for remaining stops (merged cleanly)
	for extra_idx in [1, 2, 4, 5, 7, 8]:
		_spawn_maritime_landmark(NODE_POSITIONS[extra_idx], extra_idx)

	# Batch all static ocean props (sea rocks, route buoys, island bluffs, piers, palms) into cached draw-call batches
	MeshBatchHelper.merge_static_meshes(_static_ocean_props, false, "pirate_ocean_static_v3")

	# Active Selection Ring on Water
	_selection_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 2.24
	torus.outer_radius = 2.38
	_selection_ring.mesh = torus
	_selection_ring.scale.y = 0.25
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(0.95, 0.78, 0.28, 0.72)
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.emission_enabled = true
	rmat.emission = Color(0.96, 0.72, 0.22)
	rmat.emission_energy_multiplier = 0.75
	_selection_ring.material_override = rmat
	_selection_ring.position = NODE_POSITIONS[0] + Vector3(0.0, 0.14, 0.0)
	_world_root.add_child(_selection_ring)

func _build_ship(pos: Vector3, hull_col: Color, sail_col: Color, yaw: float) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = yaw
	_world_root.add_child(root)

	var hull_mat := Toon.mat(hull_col.lightened(0.40).lerp(Color(0.86, 0.68, 0.50), 0.45), "res://assets/table/wood.png", 0.014, Vector2(2.0, 2.0))
	var deck_mat := Toon.mat(Color(0.56, 0.40, 0.24), "res://assets/table/wood.png", 0.010, Vector2(3.0, 3.0))
	var dark_wood_mat := Toon.mat(Color(0.24, 0.16, 0.10), "res://assets/table/wood.png", 0.012, Vector2(2.0, 2.0))
	var trim_mat := Toon.pbr(Color(0.84, 0.66, 0.28), "", 0.28, 0.78)
	var iron_mat := Toon.pbr(Color(0.22, 0.22, 0.24), "", 0.48, 0.72)
	var sail_mat := Toon.mat(sail_col, "", 0.012)
	var stripe_col := Color(0.82, 0.22, 0.16) if sail_col.r < 0.85 or sail_col.g > 0.5 else Color(0.92, 0.74, 0.24)
	var stripe_mat := Toon.mat(stripe_col, "", 0.010)
	var foam_mat := StandardMaterial3D.new()
	foam_mat.albedo_color = Color(0.92, 0.90, 0.84, 0.42)
	foam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	foam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var lantern_glow := StandardMaterial3D.new()
	lantern_glow.albedo_color = Color(1.0, 0.88, 0.46)
	lantern_glow.emission_enabled = true
	lantern_glow.emission = Color(1.0, 0.72, 0.22)
	lantern_glow.emission_energy_multiplier = 2.0

	# Waterline painted foam wake ring
	var wake := MeshInstance3D.new()
	var wt := TorusMesh.new()
	wt.inner_radius = 1.15; wt.outer_radius = 1.38; wt.rings = 24; wt.ring_segments = 8
	wake.mesh = wt; wake.scale = Vector3(0.72, 0.25, 1.85); wake.position = Vector3(0.0, 0.03, 0.2)
	wake.material_override = foam_mat
	root.add_child(wake)

	# Lower dark keel + main planked hull + flared bulwarks
	var keel := MeshInstance3D.new()
	var km := BoxMesh.new(); km.size = Vector3(1.02, 0.34, 3.15)
	keel.mesh = km; keel.material_override = dark_wood_mat; keel.position = Vector3(0.0, 0.14, 0.0)
	root.add_child(keel)

	var hull := MeshInstance3D.new()
	var hbox := BoxMesh.new(); hbox.size = Vector3(1.36, 0.52, 3.34)
	hull.mesh = hbox; hull.material_override = hull_mat; hull.position = Vector3(0.0, 0.42, 0.0)
	root.add_child(hull)

	var deck := MeshInstance3D.new()
	var dm := BoxMesh.new(); dm.size = Vector3(1.22, 0.06, 3.18)
	deck.mesh = dm; deck.material_override = deck_mat; deck.position = Vector3(0.0, 0.69, 0.0)
	root.add_child(deck)

	# Tapered prow beak + carved golden figurehead
	var prow := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.06; pm.bottom_radius = 0.62; pm.height = 1.18; pm.radial_segments = 6
	prow.mesh = pm; prow.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	prow.position = Vector3(0.0, 0.44, 2.22); prow.material_override = hull_mat
	root.add_child(prow)

	var fig := MeshInstance3D.new()
	var fm := SphereMesh.new(); fm.radius = 0.14; fm.height = 0.28
	fig.mesh = fm; fig.material_override = trim_mat; fig.position = Vector3(0.0, 0.62, 2.74)
	root.add_child(fig)

	# Raised forecastle & stern poop deck with balustrade posts & glowing cabin windows
	var fore := MeshInstance3D.new()
	var fbm := BoxMesh.new(); fbm.size = Vector3(1.18, 0.28, 0.78)
	fore.mesh = fbm; fore.material_override = hull_mat; fore.position = Vector3(0.0, 0.80, 1.24)
	root.add_child(fore)

	var stern := MeshInstance3D.new()
	var sbox := BoxMesh.new(); sbox.size = Vector3(1.24, 0.62, 1.12)
	stern.mesh = sbox; stern.material_override = hull_mat; stern.position = Vector3(0.0, 0.92, -1.08)
	root.add_child(stern)

	var stern_trim := MeshInstance3D.new()
	var stm := BoxMesh.new(); stm.size = Vector3(1.30, 0.10, 1.16)
	stern_trim.mesh = stm; stern_trim.material_override = trim_mat; stern_trim.position = Vector3(0.0, 1.24, -1.08)
	root.add_child(stern_trim)

	# Glowing stern cabin windows + twin stern brass lanterns
	for wx in [-0.32, 0.0, 0.32]:
		var win := MeshInstance3D.new()
		var wm := BoxMesh.new(); wm.size = Vector3(0.18, 0.20, 0.06)
		win.mesh = wm; win.material_override = lantern_glow; win.position = Vector3(wx, 0.95, -1.64)
		root.add_child(win)
	for lx in [-0.46, 0.46]:
		var slan := MeshInstance3D.new()
		var slm := SphereMesh.new(); slm.radius = 0.08
		slan.mesh = slm; slan.material_override = lantern_glow; slan.position = Vector3(lx, 1.36, -1.60)
		root.add_child(slan)

	# Broadside cannons (3 per side) + gunwale rails
	for sx in [-0.67, 0.67]:
		var rail := MeshInstance3D.new()
		var rm := BoxMesh.new(); rm.size = Vector3(0.07, 0.11, 3.36)
		rail.mesh = rm; rail.position = Vector3(sx, 0.74, 0.0); rail.material_override = trim_mat
		root.add_child(rail)
		for cz in [-0.35, 0.15, 0.65]:
			var can := MeshInstance3D.new()
			var cm := CylinderMesh.new(); cm.top_radius = 0.045; cm.bottom_radius = 0.06; cm.height = 0.34; cm.radial_segments = 8
			can.mesh = cm; can.material_override = iron_mat
			can.rotation_degrees.z = 90.0
			can.position = Vector3(sx * 1.12, 0.56, cz)
			root.add_child(can)

	# Bowsprit + triangular jib sail
	var bow := MeshInstance3D.new()
	var bcyl := CylinderMesh.new(); bcyl.top_radius = 0.04; bcyl.bottom_radius = 0.09; bcyl.height = 1.75
	bow.mesh = bcyl; bow.material_override = dark_wood_mat
	bow.rotation_degrees = Vector3(66.0, 0.0, 0.0); bow.position = Vector3(0.0, 0.94, 2.22)
	root.add_child(bow)

	var jib := MeshInstance3D.new()
	var jm := PrismMesh.new(); jm.size = Vector3(0.05, 1.15, 1.05)
	jib.mesh = jm; jib.material_override = sail_mat
	jib.rotation_degrees = Vector3(-16.0, 0.0, 0.0); jib.position = Vector3(0.0, 1.48, 1.88)
	root.add_child(jib)

	# 2 Detailed Masts + Crow's Nests + Rigging Shrouds + Billowing Curved Multi-Panel Sails
	for m_info in [
		{"z": 0.35, "h": 3.15, "sw": 1.75, "sh": 1.45},
		{"z": -0.78, "h": 2.55, "sw": 1.38, "sh": 1.12},
	]:
		var mz := float(m_info["z"])
		var mh := float(m_info["h"])
		var sw := float(m_info["sw"])
		var sh := float(m_info["sh"])

		var mast := MeshInstance3D.new()
		var mcyl := CylinderMesh.new(); mcyl.top_radius = 0.045; mcyl.bottom_radius = 0.09; mcyl.height = mh
		mast.mesh = mcyl; mast.material_override = dark_wood_mat
		mast.position = Vector3(0.0, 0.62 + mh * 0.5, mz)
		root.add_child(mast)

		# Crow's nest platform
		var nest := MeshInstance3D.new()
		var nm := CylinderMesh.new(); nm.top_radius = 0.24; nm.bottom_radius = 0.16; nm.height = 0.14; nm.radial_segments = 10
		nest.mesh = nm; nest.material_override = trim_mat
		nest.position = Vector3(0.0, 0.62 + mh * 0.78, mz)
		root.add_child(nest)

		# Yardarm
		var yard := MeshInstance3D.new()
		var yc := CylinderMesh.new(); yc.top_radius = 0.032; yc.bottom_radius = 0.032; yc.height = sw + 0.36
		yard.mesh = yc; yard.rotation_degrees.z = 90.0
		yard.position = Vector3(0.0, 1.24 + sh + 0.04, mz + 0.08)
		yard.material_override = dark_wood_mat
		root.add_child(yard)

		# Billowing 3-segment curved sail with painted heraldic center stripe
		var seg_h := sh / 3.0
		for si in range(3):
			var bulge := 0.20 if si == 1 else 0.09
			var tilt := -14.0 if si == 0 else (14.0 if si == 2 else 0.0)
			var s_seg := MeshInstance3D.new()
			var sm := BoxMesh.new(); sm.size = Vector3(sw * (1.0 - float(si) * 0.04), seg_h + 0.04, 0.06)
			s_seg.mesh = sm
			s_seg.material_override = stripe_mat if si == 1 else sail_mat
			s_seg.position = Vector3(0.0, 1.24 + sh - (float(si) + 0.5) * seg_h, mz + 0.12 + bulge)
			s_seg.rotation_degrees.x = tilt
			root.add_child(s_seg)

		# Port & Starboard rigging shrouds
		for rx in [-1.0, 1.0]:
			var shroud := MeshInstance3D.new()
			var shm := CylinderMesh.new(); shm.top_radius = 0.012; shm.bottom_radius = 0.012; shm.height = mh * 0.78
			shroud.mesh = shm; shroud.material_override = dark_wood_mat
			shroud.position = Vector3(rx * 0.34, 0.72 + mh * 0.38, mz)
			shroud.rotation_degrees.z = rx * 14.0
			root.add_child(shroud)

	MeshBatchHelper.merge_static_meshes(root, false, "pirate_ship_%s_%s" % [hull_col.to_html(false), sail_col.to_html(false)])
	return root

func _build_port_royal_island(pos: Vector3) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	_static_ocean_props.add_child(root)
	if ResourceLoader.exists("res://assets/models/map/landmark_objavy.glb"):
		var packed := load("res://assets/models/map/landmark_objavy.glb") as PackedScene
		if packed:
			var glb := packed.instantiate()
			glb.scale = Vector3.ONE * 0.85
			glb.position = Vector3(0.0, 1.45, 0.0)
			root.add_child(glb)

	var sand_mat := Toon.mat(Color(0.84, 0.72, 0.50), "", 0.012)
	var moss_mat := Toon.mat(Color(0.36, 0.48, 0.24), "res://assets/map/tree_foliage.png", 0.012, Vector2(2.0, 2.0))
	var rock_mat := Toon.mat(Color(0.54, 0.48, 0.42), "", 0.015)
	var fort_mat := Toon.mat(Color(0.72, 0.64, 0.54), "", 0.014)
	var roof_mat := Toon.mat(Color(0.72, 0.24, 0.18), "", 0.012)
	var wood_mat := Toon.mat(Color(0.42, 0.28, 0.16), "res://assets/table/wood.png", 0.010, Vector2(2.0, 2.0))
	var surf_mat := StandardMaterial3D.new()
	surf_mat.albedo_color = Color(0.86, 0.90, 0.88, 0.22)
	surf_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	surf_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	# Coastal surf foam ring
	var surf := MeshInstance3D.new()
	var sm := TorusMesh.new(); sm.inner_radius = 3.55; sm.outer_radius = 3.72; sm.rings = 32; sm.ring_segments = 8
	surf.mesh = sm; surf.scale.y = 0.25; surf.position = Vector3(0.0, 0.04, 0.0); surf.material_override = surf_mat
	root.add_child(surf)

	# Multi-lobe sandy beach shoals + lush mossy plateau
	for lobe in [
		[Vector3(0.0, 0.18, 0.0), 2.75, 3.48, 0.72],
		[Vector3(-1.35, 0.12, 1.10), 1.35, 1.85, 0.55],
		[Vector3(1.55, 0.14, -0.85), 1.45, 1.95, 0.58],
	]:
		var b_mi := MeshInstance3D.new()
		var bm := CylinderMesh.new(); bm.top_radius = float(lobe[1]); bm.bottom_radius = float(lobe[2]); bm.height = float(lobe[3]); bm.radial_segments = 14
		b_mi.mesh = bm; b_mi.material_override = sand_mat; b_mi.position = lobe[0]
		root.add_child(b_mi)

	var plateau := MeshInstance3D.new()
	var plm := CylinderMesh.new(); plm.top_radius = 2.05; plm.bottom_radius = 2.45; plm.height = 0.45; plm.radial_segments = 14
	plateau.mesh = plm; plateau.material_override = moss_mat; plateau.position = Vector3(0.1, 0.68, -0.1)
	root.add_child(plateau)

	# Central rocky bluff + flanking coastal cliff stacks
	var hill := MeshInstance3D.new()
	var hcyl := CylinderMesh.new(); hcyl.top_radius = 1.50; hcyl.bottom_radius = 2.15; hcyl.height = 1.10; hcyl.radial_segments = 10
	hill.mesh = hcyl; hill.material_override = rock_mat; hill.position = Vector3(0.2, 1.10, -0.2)
	root.add_child(hill)

	for cl_p in [Vector3(-1.55, 0.75, -0.85), Vector3(1.65, 0.65, 0.75)]:
		var cl := MeshInstance3D.new()
		var clm := CylinderMesh.new(); clm.top_radius = 0.42; clm.bottom_radius = 0.85; clm.height = 0.95; clm.radial_segments = 7
		cl.mesh = clm; cl.material_override = rock_mat; cl.position = cl_p
		root.add_child(cl)

	# Wooden harbor pier jutting out + barrels + glowing harbor lantern
	var pier := MeshInstance3D.new()
	var pm := BoxMesh.new(); pm.size = Vector3(0.68, 0.10, 1.85)
	pier.mesh = pm; pier.material_override = wood_mat; pier.position = Vector3(-1.35, 0.48, 2.35)
	pier.rotation_degrees.y = -24.0
	root.add_child(pier)
	for pz in [1.75, 2.85]:
		var pile := MeshInstance3D.new()
		var pilm := CylinderMesh.new(); pilm.top_radius = 0.08; pilm.bottom_radius = 0.09; pilm.height = 0.85
		pile.mesh = pilm; pile.material_override = wood_mat; pile.position = Vector3(-1.35 + (pz - 2.35) * 0.4, 0.15, pz)
		root.add_child(pile)

	# Stone fortress keep + sloped red-tile roof + corner bastions & crenellations
	var keep := MeshInstance3D.new()
	var kbox := BoxMesh.new(); kbox.size = Vector3(1.52, 1.08, 1.42)
	keep.mesh = kbox; keep.material_override = fort_mat; keep.position = Vector3(0.2, 2.02, -0.2)
	root.add_child(keep)

	var keep_roof := MeshInstance3D.new()
	var krm := PrismMesh.new(); krm.size = Vector3(1.68, 0.56, 1.56)
	keep_roof.mesh = krm; keep_roof.material_override = roof_mat; keep_roof.position = Vector3(0.2, 2.82, -0.2)
	root.add_child(keep_roof)

	for cx_k in [-0.72, 0.72]:
		for cz_k in [-0.68, 0.68]:
			var bast := MeshInstance3D.new()
			var bcm := CylinderMesh.new(); bcm.top_radius = 0.26; bcm.bottom_radius = 0.30; bcm.height = 1.28; bcm.radial_segments = 8
			bast.mesh = bcm; bast.material_override = fort_mat
			bast.position = Vector3(0.2 + cx_k, 2.08, -0.2 + cz_k)
			root.add_child(bast)

	# Harbor tavern cottage with warm glowing window
	var cot := MeshInstance3D.new()
	var cm := BoxMesh.new(); cm.size = Vector3(0.75, 0.55, 0.65)
	cot.mesh = cm; cot.material_override = fort_mat; cot.position = Vector3(-0.88, 1.05, 1.05)
	root.add_child(cot)
	var cot_r := MeshInstance3D.new()
	var crm := PrismMesh.new(); crm.size = Vector3(0.86, 0.36, 0.76)
	cot_r.mesh = crm; cot_r.material_override = roof_mat; cot_r.position = Vector3(-0.88, 1.50, 1.05)
	root.add_child(cot_r)

	# Lighthouse tower + glowing beacon
	var tower := MeshInstance3D.new()
	var tcyl := CylinderMesh.new(); tcyl.top_radius = 0.24; tcyl.bottom_radius = 0.34; tcyl.height = 1.75
	tower.mesh = tcyl; tower.material_override = fort_mat; tower.position = Vector3(-0.75, 2.05, 0.45)
	root.add_child(tower)

	var lantern := MeshInstance3D.new()
	var lsph := SphereMesh.new(); lsph.radius = 0.24; lsph.height = 0.48
	lantern.mesh = lsph
	var lmat := StandardMaterial3D.new()
	lmat.albedo_color = Color(1.0, 0.88, 0.46)
	lmat.emission_enabled = true
	lmat.emission = Color(1.0, 0.74, 0.24)
	lmat.emission_energy_multiplier = 2.0
	lantern.material_override = lmat
	lantern.position = Vector3(-0.75, 3.05, 0.45)
	root.add_child(lantern)

	var cap := MeshInstance3D.new()
	var cone := CylinderMesh.new(); cone.top_radius = 0.05; cone.bottom_radius = 0.36; cone.height = 0.42
	cap.mesh = cone; cap.material_override = roof_mat; cap.position = Vector3(-0.75, 3.40, 0.45)
	root.add_child(cap)

	# Sculpted curved tropical palm trees with radiating fronds
	var trunk_mat := Toon.mat(Color(0.56, 0.38, 0.22), "", 0.012)
	var leaf_mat := Toon.mat(Color(0.86, 0.90, 0.68), "res://assets/map/tree_foliage.png", 0.014, Vector2(2.0, 2.0))
	for p_info in [
		{"pos": Vector3(1.55, 0.72, 0.85), "lean": Vector2(0.18, 0.10)},
		{"pos": Vector3(-1.45, 0.72, -0.95), "lean": Vector2(-0.15, -0.12)},
		{"pos": Vector3(0.45, 0.85, 1.55), "lean": Vector2(0.08, 0.16)},
	]:
		var p_off: Vector3 = p_info["pos"]
		var lean: Vector2 = p_info["lean"]
		var top_p := p_off
		for seg_i in range(3):
			var tr := MeshInstance3D.new()
			var t_mesh := CylinderMesh.new()
			t_mesh.top_radius = 0.075 - float(seg_i) * 0.012
			t_mesh.bottom_radius = 0.115 - float(seg_i) * 0.012
			t_mesh.height = 0.50
			tr.mesh = t_mesh; tr.material_override = trunk_mat
			tr.position = p_off + Vector3(lean.x * float(seg_i), 0.24 + float(seg_i) * 0.44, lean.y * float(seg_i))
			tr.rotation_degrees = Vector3(lean.y * 55.0, 0.0, -lean.x * 55.0)
			root.add_child(tr)
			top_p = tr.position + Vector3(lean.x * 0.4, 0.24, lean.y * 0.4)
		for fi in range(6):
			var ang := float(fi) * TAU / 6.0
			var frond := MeshInstance3D.new()
			var fm := BoxMesh.new(); fm.size = Vector3(0.24, 0.05, 0.85)
			frond.mesh = fm; frond.material_override = leaf_mat
			frond.position = top_p + Vector3(sin(ang) * 0.36, 0.02, cos(ang) * 0.36)
			frond.rotation_degrees = Vector3(22.0, rad_to_deg(ang), 0.0)
			root.add_child(frond)

	MeshBatchHelper.merge_static_meshes(root, false, "port_royal_island_v2")
	return root

func _spawn_sea_rock(pos: Vector3, parent_node: Node3D = null) -> void:
	var islet := Node3D.new()
	islet.position = pos
	(parent_node if is_instance_valid(parent_node) else _world_root).add_child(islet)

	var rock_mat := Toon.mat(Color(0.48, 0.43, 0.38), "", 0.015)
	var moss_mat := Toon.mat(Color(0.40, 0.52, 0.28), "res://assets/map/tree_foliage.png", 0.012)
	var surf_mat := StandardMaterial3D.new()
	surf_mat.albedo_color = Color(0.92, 0.90, 0.84, 0.36)
	surf_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	surf_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var surf := MeshInstance3D.new()
	var sm := TorusMesh.new(); sm.inner_radius = 1.02; sm.outer_radius = 1.24; sm.rings = 18; sm.ring_segments = 6
	surf.mesh = sm; surf.scale.y = 0.25; surf.position.y = 0.25; surf.material_override = surf_mat
	islet.add_child(surf)

	for rk in [
		[Vector3(0.0, 0.20, 0.0), 0.40, 1.05, 1.45, 7],
		[Vector3(0.55, 0.05, 0.32), 0.24, 0.62, 0.85, 6],
		[Vector3(-0.48, 0.0, -0.25), 0.20, 0.55, 0.72, 6],
	]:
		var r := MeshInstance3D.new()
		var mesh := CylinderMesh.new()
		mesh.top_radius = float(rk[1]); mesh.bottom_radius = float(rk[2]); mesh.height = float(rk[3]); mesh.radial_segments = int(rk[4])
		r.mesh = mesh; r.material_override = rock_mat; r.position = rk[0]
		islet.add_child(r)

	var cap := MeshInstance3D.new()
	var cm := CylinderMesh.new(); cm.top_radius = 0.32; cm.bottom_radius = 0.48; cm.height = 0.22; cm.radial_segments = 7
	cap.mesh = cm; cap.material_override = moss_mat; cap.position = Vector3(0.0, 0.96, 0.0)
	islet.add_child(cap)

func _load_glb_kit(res_path: String) -> Node3D:
	if res_path.is_empty():
		return null
	if ResourceLoader.exists(res_path):
		var p := ResourceLoader.load(res_path) as PackedScene
		if p != null:
			return p.instantiate() as Node3D
	var abs_p := ProjectSettings.globalize_path(res_path)
	if FileAccess.file_exists(abs_p):
		var doc := GLTFDocument.new()
		var st := GLTFState.new()
		if doc.append_from_file(abs_p, st) == OK:
			return doc.generate_scene(st) as Node3D
	return null


func _apply_woodcut_kit(node: Node) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			for si in range(mi.mesh.get_surface_count()):
				var am := mi.get_active_material(si)
				var raw_sn := String(am.resource_name) if am != null else String(mi.name)
				var sn := raw_sn.to_lower()
				var m := StandardMaterial3D.new()
				m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
				m.roughness = 0.85
				if "glow" in sn or "lantern" in sn:
					m.albedo_color = Color(1.0, 0.86, 0.42)
					m.emission_enabled = true; m.emission = Color(1.0, 0.74, 0.24); m.emission_energy_multiplier = 1.75
				elif "steel" in sn or "cannon" in sn:
					m.albedo_color = Color(0.28, 0.30, 0.34); m.metallic = 0.72; m.roughness = 0.42
				elif "foliage" in sn or "jungle" in sn or "palm" in sn:
					m.albedo_texture = Toon.tex("res://assets/map/tree_foliage.png")
					m.albedo_color = Color(0.32, 0.56, 0.26)
					m.uv1_scale = Vector3(3.2, 3.2, 3.2)
				elif "roof" in sn:
					m.albedo_texture = Toon.tex("res://assets/textures/map_landmarks/map_roof_woodcut_ink.png")
					m.albedo_color = Color(0.82, 0.32, 0.22)
					m.uv1_scale = Vector3(3.4, 3.4, 3.4)
				elif "wood" in sn or "timber" in sn or "harbor" in sn:
					m.albedo_texture = Toon.tex("res://assets/textures/map_landmarks/map_wood_woodcut_ink.png")
					m.albedo_color = Color(0.58, 0.42, 0.26)
					m.uv1_scale = Vector3(3.2, 3.2, 3.2)
				elif "sand" in sn or "beach" in sn:
					m.albedo_texture = Toon.tex("res://assets/table/stone_floor.png")
					m.albedo_color = Color(0.86, 0.76, 0.54)
					m.uv1_scale = Vector3(3.4, 3.4, 3.4)
				elif "rock" in sn or "crag" in sn:
					m.albedo_texture = Toon.tex("res://assets/map/mountain_rock.png")
					m.albedo_color = Color(0.58, 0.52, 0.44)
					m.uv1_scale = Vector3(3.0, 3.0, 3.0)
				else:
					m.albedo_texture = Toon.tex("res://assets/table/stone_floor.png")
					m.albedo_color = Color(0.84, 0.75, 0.60)
					m.uv1_scale = Vector3(3.4, 3.4, 3.4)
				mi.set_surface_override_material(si, m)
	for ch in node.get_children():
		_apply_woodcut_kit(ch)


func _spawn_kit(res_path: String, pos: Vector3, rot_y: float, sc: Vector3, parent_n: Node3D) -> Node3D:
	var inst := _load_glb_kit(res_path)
	if inst == null:
		return null
	inst.position = pos
	inst.rotation.y = rot_y
	inst.scale = sc
	_apply_woodcut_kit(inst)
	parent_n.add_child(inst)
	return inst


func _spawn_maritime_landmark(pos: Vector3, enc_idx: int) -> void:
	var mark := Node3D.new()
	mark.position = pos
	_static_ocean_props.add_child(mark)
	# Sculpted Blender coral/sand island base + lush surrounding palms
	_spawn_kit("res://assets/models/env_kits/env_pirate_island.glb", Vector3.ZERO, float(enc_idx) * 0.9, Vector3(1.18, 1.0, 1.18), mark)
	_spawn_kit("res://assets/models/env_kits/env_palm_tree.glb", Vector3(-0.78, 0.22, 0.55), 0.4 + float(enc_idx), Vector3.ONE * 0.48, mark)
	_spawn_kit("res://assets/models/env_kits/env_palm_tree.glb", Vector3(0.84, 0.18, -0.45), -0.9 + float(enc_idx), Vector3.ONE * 0.42, mark)
	if enc_idx in [2, 4]: # Herring Hold Cove / Tortuga Wharf -> sculpted harbor pier + cottages
		_spawn_kit("res://assets/models/env_kits/env_pirate_harbor.glb", Vector3(0.10, 0.12, 0.42), -0.35 if enc_idx == 2 else 0.52, Vector3.ONE * 0.85, mark)
	elif enc_idx == 8: # Fort Charles -> star stone bastion fortress
		_spawn_kit("res://assets/models/env_kits/env_pirate_fort.glb", Vector3(-0.08, 0.72, -0.06), 0.35, Vector3.ONE * 0.88, mark)
	else: # Nassau Shoal / Hurricane Atoll / Sargasso Reef -> Pharos coastal beacon tower + fort watch
		_spawn_kit("res://assets/models/env_kits/env_egypt_lighthouse.glb", Vector3(-0.08, 0.70, -0.08), 0.2, Vector3.ONE * 0.76, mark)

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
		beacon_pivot.set_meta("no_batch", true)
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
		mat.set_shader_parameter("edge_strength", 0.14)
		mat.set_shader_parameter("hatch_strength", 0.0)
		mat.set_shader_parameter("sepia_warmth", 0.08)
		mat.set_shader_parameter("vignette_strength", 0.18)
		woodcut_post.material = mat
	_ui_overlay.add_child(woodcut_post)

	_trail_canvas = Control.new()
	_trail_canvas.name = "OceanRouteTrails"
	_trail_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_trail_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_trail_canvas.draw.connect(_draw_ocean_route_trails)
	_ui_overlay.add_child(_trail_canvas)

	# Top bar
	var top_bar := HBoxContainer.new()
	_top_bar = top_bar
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

	# Direct 3D landmark transparent hitboxes + restrained hover/selection nameplates (10 encounters)
	_nameplate_btns.clear()
	_landmark_btns.clear()
	var empty_sb := StyleBoxEmpty.new()
	var hover_box_sb := LialoTheme.make_panel_style(Color(0.10, 0.07, 0.04, 0.08), Color(0.98, 0.84, 0.34, 0.72), 2, 10, 4, 4)
	for i in range(NODE_POSITIONS.size()):
		var lb := Button.new()
		lb.custom_minimum_size = Vector2(106, 86)
		lb.size = Vector2(106, 86)
		lb.text = ""
		lb.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		lb.add_theme_stylebox_override("normal", empty_sb)
		lb.add_theme_stylebox_override("hover", hover_box_sb)
		lb.add_theme_stylebox_override("focus", hover_box_sb)
		var l_idx := i
		lb.pressed.connect(func() -> void: activate_landmark(l_idx))
		lb.mouse_entered.connect(func() -> void:
			if _dragging:
				return
			_hovered_idx = l_idx
			select_stage(l_idx, false)
		)
		lb.mouse_exited.connect(func() -> void:
			if _hovered_idx == l_idx:
				_hovered_idx = -1
				_refresh_nameplates()
		)
		_ui_overlay.add_child(lb)
		_landmark_btns.append(lb)

		var nb := Button.new()
		nb.custom_minimum_size = Vector2(158, 28)
		nb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		nb.add_theme_font_override("font", LialoTheme.display_font())
		nb.add_theme_font_size_override("font_size", 11)
		_ui_overlay.add_child(nb)
		_nameplate_btns.append(nb)

	# Bottom-Left Small Woodcut Compass Rose (unified across all Campaign maps)
	var compass_ctrl := Control.new()
	compass_ctrl.name = "OceanCompassRose"
	compass_ctrl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	compass_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	compass_ctrl.draw.connect(func() -> void:
		var s := compass_ctrl.size
		if s.x < 64.0 or s.y < 64.0:
			return
		var center := Vector2(84.0, s.y - 84.0)
		var radius := 42.0
		var ink := Color(0.08, 0.05, 0.03, 0.86)
		var parchment := Color(0.92, 0.83, 0.62, 0.78)
		var gold := Color(0.88, 0.68, 0.24, 0.90)
		compass_ctrl.draw_circle(center, radius + 3.0, Color(0.06, 0.04, 0.02, 0.38))
		compass_ctrl.draw_arc(center, radius, 0.0, TAU, 48, ink, 2.2, true)
		compass_ctrl.draw_arc(center, radius * 0.80, 0.0, TAU, 36, gold, 1.3, true)
		for tick_i in range(16):
			var a := float(tick_i) * TAU / 16.0
			var r0 := radius * (0.76 if tick_i % 2 == 0 else 0.86)
			compass_ctrl.draw_line(center + Vector2.from_angle(a) * r0, center + Vector2.from_angle(a) * radius, ink, 1.4, true)
		var rot := _time * 0.08 + sin(_time * 0.55) * 0.06
		for pt_i in range(8):
			var a := rot + float(pt_i) * TAU / 8.0
			var tip := center + Vector2.from_angle(a) * (radius * (0.94 if pt_i % 2 == 0 else 0.66))
			var left := center + Vector2.from_angle(a - 0.28) * (radius * 0.20)
			var right := center + Vector2.from_angle(a + 0.28) * (radius * 0.20)
			compass_ctrl.draw_colored_polygon(PackedVector2Array([center, tip, left]), gold if pt_i == 0 else ink)
			compass_ctrl.draw_colored_polygon(PackedVector2Array([center, tip, right]), parchment)
			compass_ctrl.draw_line(left, tip, ink, 1.1, true)
			compass_ctrl.draw_line(tip, right, ink, 1.1, true)
		compass_ctrl.draw_circle(center, radius * 0.13, gold)
		compass_ctrl.draw_arc(center, radius * 0.13, 0.0, TAU, 16, ink, 1.4, true)
	)
	_ui_overlay.add_child(compass_ctrl)

	# Bottom-Right Info Card
	_info_panel = PanelContainer.new()
	_info_panel.anchor_left = 1.0
	_info_panel.anchor_right = 1.0
	_info_panel.anchor_top = 1.0
	_info_panel.anchor_bottom = 1.0
	_info_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_info_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_info_panel.offset_left = -396.0
	_info_panel.offset_top = -268.0
	_info_panel.offset_right = -24.0
	_info_panel.offset_bottom = -24.0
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
			if encounter_requested.get_connections().size() > 0:
				encounter_requested.emit(_era_id, _selected_idx)
			else:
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

	# Bottom-Left Archipelago Exploration Dock (+ / - / Center)
	_nav_dock = PanelContainer.new()
	_nav_dock.name = "OceanNavDock"
	_nav_dock.anchor_left = 0.0
	_nav_dock.anchor_top = 1.0
	_nav_dock.anchor_bottom = 1.0
	_nav_dock.offset_left = 142.0
	_nav_dock.offset_top = -58.0
	_nav_dock.offset_right = 342.0
	_nav_dock.offset_bottom = -18.0
	_nav_dock.add_theme_stylebox_override("panel", LialoTheme.make_panel_style(Color(0.08, 0.10, 0.13, 0.90), LialoTheme.BORDER_GOLD, 2, 10, 10, 6))
	_ui_overlay.add_child(_nav_dock)

	var nav_hb := HBoxContainer.new()
	nav_hb.add_theme_constant_override("separation", 6)
	_nav_dock.add_child(nav_hb)

	var zoom_out_b := Button.new()
	zoom_out_b.text = "−"
	zoom_out_b.custom_minimum_size = Vector2(30, 28)
	LialoTheme.apply_button(zoom_out_b, LialoTheme.BORDER_BRONZE, true, 15, 6)
	zoom_out_b.pressed.connect(func() -> void: zoom_by_step(-1.0))
	nav_hb.add_child(zoom_out_b)

	_zoom_lbl = Label.new()
	_zoom_lbl.text = "116%"
	_zoom_lbl.custom_minimum_size = Vector2(48, 28)
	_zoom_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_zoom_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	LialoTheme.apply_label(_zoom_lbl, 12, LialoTheme.TEXT_GOLD, true, 1)
	nav_hb.add_child(_zoom_lbl)

	var zoom_in_b := Button.new()
	zoom_in_b.text = "+"
	zoom_in_b.custom_minimum_size = Vector2(30, 28)
	LialoTheme.apply_button(zoom_in_b, LialoTheme.BORDER_BRONZE, true, 15, 6)
	zoom_in_b.pressed.connect(func() -> void: zoom_by_step(1.0))
	nav_hb.add_child(zoom_in_b)

	var reset_b := Button.new()
	reset_b.text = "⌖"
	reset_b.custom_minimum_size = Vector2(32, 28)
	LialoTheme.apply_button(reset_b, LialoTheme.BORDER_GOLD, true, 14, 6)
	reset_b.pressed.connect(func() -> void: reset_camera(false))
	nav_hb.add_child(reset_b)

	set_process(false)

func open_region(era_id: String, prof: Dictionary, lang: String = "en") -> void:
	_era_id = era_id
	_prof = prof
	_lang = lang
	var atlas_list := CampaignEncounterAtlas.get_era_encounters(era_id)
	if not atlas_list.is_empty():
		_stages = []
		for enc_raw in atlas_list:
			_stages.append((enc_raw as Dictionary).duplicate(true))
		_era_cleared = bool((prof.get("era_cleared", {}) as Dictionary).get(era_id, false))
		_unlocked_max_idx = CampaignEncounterAtlas.get_active_encounter_idx(prof, era_id)
	else:
		_stages = LialoCatalog.ERA_STAGES.get(era_id, [])
		var es_map: Dictionary = prof.get("era_stage", {})
		var ec_map: Dictionary = prof.get("era_cleared", {})
		_era_cleared = bool(ec_map.get(era_id, false))
		_unlocked_max_idx = (_stages.size() - 1) if _era_cleared else clampi(int(es_map.get(era_id, 0)), 0, maxi(0, _stages.size() - 1))
	_selected_idx = _unlocked_max_idx

	_back_btn.text = LialoI18n.tr_text("← WORLD MAP", "← MAPA SVĚTA", lang)
	_title_lbl.text = LialoI18n.tr_text("AGE OF PIRACY — CARIBBEAN SEAS", "VĚK PIRÁTŮ — KARIBSKÉ MOŘE", lang)
	var cur_gold := int(prof.get("gold", 200))
	var total_n := maxi(1, _stages.size())
	var done_cnt := CampaignEncounterAtlas.get_era_completion_count(prof, era_id) if _stages.size() == 10 else (_stages.size() if _era_cleared else _unlocked_max_idx)
	var prog_str := ("%d/%d ★" % [total_n, total_n]) if _era_cleared else ("%d/%d" % [done_cnt, total_n])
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

	reset_camera(true)
	focus_landmark(_selected_idx, true)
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

func get_pan_bounds(zoom_val: float = -1.0) -> Rect2:
	var z := _cam_zoom_target if zoom_val < 0.0 else zoom_val
	var half_vis_x := clampf(12.0 / maxf(0.55, z), 5.0, 18.0)
	var half_vis_z := clampf(7.2 / maxf(0.55, z), 3.0, 11.5)
	var max_x := maxf(2.5, WORLD_W * 0.48 - half_vis_x)
	var max_z := maxf(2.0, WORLD_D * 0.46 - half_vis_z)
	return Rect2(-max_x, -max_z, max_x * 2.0, max_z * 2.0)


func _clamp_pan(p: Vector2, zoom_val: float) -> Vector2:
	var b := get_pan_bounds(zoom_val)
	return Vector2(clampf(p.x, b.position.x, b.end.x), clampf(p.y, b.position.y, b.end.y))


func pan_by_screen_delta(delta_px: Vector2) -> void:
	var sz := size
	var vw := maxf(640.0, sz.x if sz.x > 64.0 else 1366.0)
	var world_per_px := (24.0 / maxf(0.55, _cam_zoom)) / vw
	var next_p := _cam_pan_target - Vector2(delta_px.x, delta_px.y) * world_per_px * 1.15
	_cam_pan_target = _clamp_pan(next_p, _cam_zoom_target)
	if UiMotion.is_reduced_motion():
		_cam_pan = _cam_pan_target
		_apply_camera_transform()


func zoom_by_step(steps: float) -> void:
	set_camera_zoom(_cam_zoom_target + steps * 0.14, UiMotion.is_reduced_motion())


func set_camera_zoom(z: float, instant: bool = false) -> void:
	_cam_zoom_target = clampf(z, MIN_ZOOM, MAX_ZOOM)
	_cam_pan_target = _clamp_pan(_cam_pan_target, _cam_zoom_target)
	if instant or UiMotion.is_reduced_motion():
		_cam_zoom = _cam_zoom_target
		_cam_pan = _cam_pan_target
		_apply_camera_transform()
	_update_zoom_label()


func set_camera_pan(pan: Vector2, instant: bool = false) -> void:
	_cam_pan_target = _clamp_pan(pan, _cam_zoom_target)
	if instant or UiMotion.is_reduced_motion():
		_cam_pan = _cam_pan_target
		_apply_camera_transform()


func focus_landmark(st_idx: int, instant: bool = false) -> void:
	if st_idx < 0 or st_idx >= NODE_POSITIONS.size():
		return
	var wp := NODE_POSITIONS[st_idx]
	set_camera_pan(Vector2(wp.x, wp.z), instant)


func reset_camera(instant: bool = false) -> void:
	_cam_zoom_target = DEFAULT_ZOOM
	_cam_pan_target = Vector2.ZERO
	if instant or UiMotion.is_reduced_motion():
		_cam_zoom = _cam_zoom_target
		_cam_pan = _cam_pan_target
		_apply_camera_transform()
	_update_zoom_label()


func get_camera_state() -> Dictionary:
	return {
		"pan": _cam_pan,
		"pan_target": _cam_pan_target,
		"zoom": _cam_zoom,
		"zoom_target": _cam_zoom_target,
		"min_zoom": MIN_ZOOM,
		"max_zoom": MAX_ZOOM,
		"bounds": get_pan_bounds(_cam_zoom_target),
	}


func _update_zoom_label() -> void:
	if is_instance_valid(_zoom_lbl):
		_zoom_lbl.text = "%d%%" % int(round(_cam_zoom_target * 100.0))


func _apply_camera_transform() -> void:
	if not is_instance_valid(_cam):
		return
	var z := maxf(0.45, _cam_zoom)
	var look_pt := Vector3(_cam_pan.x, 0.35, _cam_pan.y)
	_cam.position = look_pt + Vector3(0.0, BASE_CAM_HEIGHT / z, BASE_CAM_Z_BACK / z)
	_cam.look_at(look_pt, Vector3.UP)


func _point_over_hud(gpos: Vector2) -> bool:
	for c in [_top_bar, _info_panel, _contracts_drawer, _nav_dock, _synergy_pill_pan]:
		if is_instance_valid(c) and (c as Control).visible and (c as Control).get_global_rect().has_point(gpos):
			return true
	return false


func _input(event: InputEvent) -> void:
	if not visible or _stages.is_empty():
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			if not _point_over_hud(mb.global_position):
				zoom_by_step(1.0)
				get_viewport().set_input_as_handled()
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			if not _point_over_hud(mb.global_position):
				zoom_by_step(-1.0)
				get_viewport().set_input_as_handled()
		elif mb.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]:
			if mb.pressed:
				if not _point_over_hud(mb.global_position):
					_drag_pending = true
					_dragging = (mb.button_index != MOUSE_BUTTON_LEFT)
					_drag_start = mb.position
					_drag_last = mb.position
					_suppress_next_click = false
			else:
				var was_dragging := _dragging
				_drag_pending = false
				_dragging = false
				if was_dragging:
					_suppress_next_click = true
					get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if _drag_pending or _dragging:
			if not _dragging and mm.position.distance_to(_drag_start) >= 6.0:
				_dragging = true
				_suppress_next_click = true
			if _dragging:
				var delta_px := mm.position - _drag_last
				_drag_last = mm.position
				pan_by_screen_delta(delta_px)
				get_viewport().set_input_as_handled()


func get_selected_stage_idx() -> int:
	return _selected_idx

func select_stage(st_idx: int, focus_cam: bool = true) -> void:
	if st_idx < 0 or st_idx >= _stages.size():
		return
	_selected_idx = st_idx
	_refresh_nameplates()
	_update_info_card()
	if st_idx < NODE_POSITIONS.size():
		_selection_ring.position = NODE_POSITIONS[st_idx] + Vector3(0.0, 0.15, 0.0)
	if focus_cam:
		focus_landmark(st_idx, false)


func activate_landmark(st_idx: int) -> void:
	if _suppress_next_click:
		_suppress_next_click = false
		return
	if st_idx < 0 or st_idx >= _stages.size():
		return
	select_stage(st_idx, true)
	if _is_stage_playable(st_idx):
		if encounter_requested.get_connections().size() > 0:
			encounter_requested.emit(_era_id, st_idx)
		else:
			battle_requested.emit(_era_id, st_idx)


func _unhandled_input(event: InputEvent) -> void:
	if not visible or _stages.is_empty():
		return
	if event.is_action_pressed("ui_right") or event.is_action_pressed("ui_down"):
		select_stage((_selected_idx + 1) % _stages.size())
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_left") or event.is_action_pressed("ui_up"):
		select_stage((_selected_idx - 1 + _stages.size()) % _stages.size())
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_accept"):
		activate_landmark(_selected_idx)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel"):
		back_to_world_requested.emit()
		get_viewport().set_input_as_handled()

func _is_stage_playable(st_idx: int) -> bool:
	if _stages.size() == 10 and not _prof.is_empty():
		return CampaignEncounterAtlas.is_encounter_unlocked(_prof, _era_id, st_idx)
	return _era_cleared or st_idx <= _unlocked_max_idx

func _refresh_nameplates() -> void:
	for i in range(mini(_stages.size(), _nameplate_btns.size())):
		var st: Dictionary = _stages[i]
		var nb: Button = _nameplate_btns[i]
		var is_completed := CampaignEncounterAtlas.is_encounter_completed(_prof, _era_id, i) if (_stages.size() == 10 and not _prof.is_empty()) else (_era_cleared or (i < _unlocked_max_idx))
		var is_unlocked := _is_stage_playable(i)
		var is_optional := bool(st.get("is_optional", false))
		var is_active := is_unlocked and (not is_completed) and ((i == _unlocked_max_idx) or is_optional)
		var is_boss := bool(st.get("is_boss", i == _stages.size() - 1))
		var is_sel := (i == _selected_idx)
		var is_hov := (i == _hovered_idx)
		var c_name := LialoI18n.tr_field(st, "city_name", "city_name_cs", _lang)
		if c_name == "":
			c_name = "Ship"
		var status_str := LialoI18n.tr_text("[DONE]", "[HOTOVO]", _lang) if is_completed else ("" if is_unlocked else (" [%s]" % LialoI18n.tr_text("Locked", "Zamčeno", _lang)))
		var show_full := is_hov or is_sel
		var compact_badge := (" ♛ %d " % (i + 1)) if is_boss else ((" ✓ %d " % (i + 1)) if is_completed else ((" ★ %d " % (i + 1)) if is_unlocked else (" %d " % (i + 1))))
		nb.text = ("%d. %s%s" % [i + 1, c_name, status_str]) if show_full else compact_badge
		nb.custom_minimum_size = Vector2(204, 30) if show_full else Vector2(54, 28)
		nb.size = nb.custom_minimum_size
		nb.visible = true
		if i < _landmark_btns.size():
			var opp_n := LialoI18n.tr_field(st, "stage_name", "stage_name_cs", _lang)
			var tip_state := LialoI18n.tr_text("Completed", "Dokončeno", _lang) if is_completed else (LialoI18n.tr_text("Click to Battle", "Klikni pro souboj", _lang) if is_unlocked else LialoI18n.tr_text("Locked", "Zamčeno", _lang))
			_landmark_btns[i].tooltip_text = "%d. %s — %s (%s)" % [i + 1, c_name, opp_n, tip_state]
		if is_completed:
			nb.add_theme_color_override("font_color", LialoTheme.TEXT_GOLD)
			nb.add_theme_stylebox_override("normal", _make_panel_style(LialoTheme.BG_WALNUT, LialoTheme.BORDER_GOLD_BRIGHT if is_sel else LialoTheme.BORDER_GOLD, 3 if is_sel else 2, 8))
		elif is_optional and is_unlocked:
			nb.add_theme_color_override("font_color", Color(0.76, 0.96, 0.88))
			nb.add_theme_stylebox_override("normal", _make_panel_style(Color(0.10, 0.24, 0.20, 0.94), Color(0.56, 0.94, 0.78) if is_sel else Color(0.36, 0.72, 0.56), 3 if is_sel else 2, 8))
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
	var enriched := st.duplicate(true) if _stages.size() == 10 else CampaignStopProfiles.enrich_stage_data(_era_id, _selected_idx, st, _lang)
	var is_boss := bool(enriched.get("is_boss", _selected_idx == _stages.size() - 1))
	var city := LialoI18n.tr_field(enriched, "city_name", "city_name_cs", _lang)
	var opp := LialoI18n.tr_field(enriched, "stage_name", "stage_name_cs", _lang)
	var asc := int(_prof.get("ascension", 1))
	var diff := str(_prof.get("campaign_difficulty", "traveler"))
	var target := CampaignEncounterAtlas.compute_encounter_target_score(_era_id, _selected_idx, asc, diff) if _stages.size() == 10 else LialoCatalog.compute_target_score(_era_id, _selected_idx, asc, 0, diff)
	var gold := int(enriched.get("gold", 120))
	var mod_txt := LialoI18n.tr_field(enriched, "boss_desc", "boss_desc_cs", _lang)
	var sub_t := LialoI18n.tr_field(enriched, "subtitle_en", "subtitle_cs", _lang)
	var hint_t := LialoI18n.tr_field(enriched, "narrative_en", "narrative_cs", _lang)
	if hint_t == "":
		hint_t = LialoI18n.tr_field(enriched, "stop_hint_en", "stop_hint_cs", _lang)
	var etype := str(enriched.get("encounter_type", "DUEL"))
	var emeta: Dictionary = CampaignEncounterAtlas.ENCOUNTER_TYPE_META.get(etype, {})
	var etype_badge := LialoI18n.tr_field(emeta, "badge_en", "badge_cs", _lang)

	_info_city_lbl.text = ("%s  [%s]" if is_boss else "%s  (%d/%d • %s)") % ([city, etype_badge if etype_badge != "" else "BOSS"] if is_boss else [city, _selected_idx + 1, _stages.size(), etype_badge])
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

func _draw_ocean_route_trails() -> void:
	if not is_instance_valid(_cam) or not is_instance_valid(_viewport):
		return
	var sz := size
	var vp_sz := Vector2(_viewport.size)
	if sz.x < 10.0 or vp_sz.x < 10.0:
		return
	var scale_v := Vector2(sz.x / vp_sz.x, sz.y / vp_sz.y)
	var pts: Array[Vector2] = []
	for i in range(NODE_POSITIONS.size()):
		var w := NODE_POSITIONS[i] + Vector3(0.0, 0.45, 0.0)
		if _cam.is_position_behind(w):
			pts.append(Vector2(-1000.0, -1000.0))
		else:
			pts.append(_cam.unproject_position(w) * scale_v)
	for i in range(pts.size() - 1):
		var a := pts[i]
		var b := pts[i + 1]
		if a.x < -200.0 or b.x < -200.0:
			continue
		var st_next: Dictionary = _stages[i + 1] if i + 1 < _stages.size() and _stages[i + 1] is Dictionary else {}
		var is_opt := bool(st_next.get("is_optional", false))
		var seg_unl := _era_cleared or (i < _unlocked_max_idx)
		var col := Color(0.36, 0.88, 0.72, 0.86) if (is_opt and seg_unl) else (Color(0.98, 0.80, 0.32, 0.88) if seg_unl else Color(0.28, 0.34, 0.40, 0.46))
		var dist := a.distance_to(b)
		if dist < 1.0:
			continue
		var dir := (b - a).normalized()
		var step := 18.0
		var dash := 10.0
		var phase := 0.0 if (not seg_unl or UiMotion.is_reduced_motion()) else fmod(_time * 22.0, step)
		var d := phase
		while d < dist:
			var p0 := a + dir * d
			var p1 := a + dir * minf(d + dash, dist)
			_trail_canvas.draw_line(p0, p1, Color(0.04, 0.06, 0.09, 0.55 if seg_unl else 0.25), 4.6, true)
			_trail_canvas.draw_line(p0, p1, col, 2.8 if seg_unl else 1.8, true)
			d += step


func _process(delta: float) -> void:
	if not visible:
		return
	var rm := UiMotion.is_reduced_motion()
	if not rm:
		_time += delta
		for i in range(mini(3, _vessel_roots.size())):
			var ship := _vessel_roots[i]
			ship.position.y = sin(_time * 1.8 + float(i) * 1.7) * 0.14
			ship.rotation.z = sin(_time * 1.4 + float(i) * 2.1) * 0.055
			ship.rotation.x = cos(_time * 1.1 + float(i) * 1.3) * 0.03
		_selection_ring.rotation.y += delta * 0.9

	if rm:
		_cam_pan = _cam_pan_target
		_cam_zoom = _cam_zoom_target
	else:
		var k := 1.0 - exp(-9.0 * delta)
		_cam_pan = _cam_pan.lerp(_cam_pan_target, k)
		_cam_zoom = lerpf(_cam_zoom, _cam_zoom_target, k)
	_apply_camera_transform()
	_update_zoom_label()
	if is_instance_valid(_trail_canvas):
		_trail_canvas.queue_redraw()

	# Project 3D landmark coordinates to transparent hitboxes + restrained nameplates
	var sz := size
	var vp_sz := Vector2(_viewport.size) if is_instance_valid(_viewport) else sz
	var scale_v := Vector2(sz.x / maxf(1.0, vp_sz.x), sz.y / maxf(1.0, vp_sz.y)) if (sz.x > 10.0 and vp_sz.x > 10.0) else Vector2.ONE
	for i in range(mini(NODE_POSITIONS.size(), _nameplate_btns.size())):
		var y_h := 2.4 if i == 9 else (1.8 if i in [0, 3, 6] else 1.0)
		var center_3d := NODE_POSITIONS[i] + Vector3(0.0, y_h * 0.55, 0.0)
		var label_3d := NODE_POSITIONS[i] + Vector3(0.0, y_h + 0.9, 0.0)
		if i < _stages.size() and not _cam.is_position_behind(center_3d):
			var sp_c := _cam.unproject_position(center_3d) * scale_v
			if i < _landmark_btns.size():
				var lb := _landmark_btns[i]
				lb.position = Vector2(clampf(sp_c.x - lb.size.x * 0.5, 12.0, maxf(12.0, sz.x - lb.size.x - 12.0)), clampf(sp_c.y - lb.size.y * 0.5, 70.0, maxf(70.0, sz.y - lb.size.y - 12.0)))
				lb.visible = true
			var sp_l := _cam.unproject_position(label_3d) * scale_v
			var nb := _nameplate_btns[i]
			nb.position = Vector2(clampf(sp_l.x - nb.size.x * 0.5, 16.0, maxf(16.0, sz.x - nb.size.x - 16.0)), clampf(sp_l.y - 14.0, 74.0, maxf(74.0, sz.y - 60.0)))
		else:
			if i < _landmark_btns.size():
				_landmark_btns[i].visible = false
			_nameplate_btns[i].visible = false

func _make_panel_style(bg_col: Color, border_col: Color, border_w: int, radius: int) -> StyleBoxFlat:
	return LialoTheme.make_panel_style(bg_col, border_col, border_w, radius, 10, 6)
