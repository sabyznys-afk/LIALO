class_name PirateOceanMap3D
extends SubViewportContainer

const LialoTheme := preload("res://scripts/ui/lialo_theme.gd")
const Toon := preload("res://scripts/toon_style.gd")
const CampaignStopProfiles := preload("res://scripts/campaign/campaign_stop_profiles.gd")
const CampaignEncounterAtlas := preload("res://scripts/campaign/campaign_encounter_atlas.gd")
const MeshBatchHelper := preload("res://scripts/core/mesh_batch_helper.gd")
const UiMotion := preload("res://scripts/ui/ui_motion.gd")
const CampaignHudCommon := preload("res://scripts/ui/campaign_hud_common.gd")
const CampaignNarrativeDirector := preload("res://scripts/campaign/campaign_narrative_director.gd")
const WorldResourceManager := preload("res://scripts/world/world_resource_manager.gd")
const CampaignCameraConfig := preload("res://scripts/world/campaign_camera_config.gd")

const WORLD_W := 46.0
const WORLD_D := 30.0
const MIN_ZOOM := 0.64
const MAX_ZOOM := 0.98
const DEFAULT_ZOOM := 0.88
const BASE_CAM_HEIGHT := 11.6
const BASE_CAM_Z_BACK := 13.8

signal battle_requested(era_id: String, stage_idx: int)
signal encounter_requested(era_id: String, encounter_idx: int)
signal back_to_world_requested()
signal story_replay_requested(era_id: String, stage_idx: int)
signal deck_requested()
signal shop_requested()
signal codex_requested()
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
var _encounter_vignettes: Array = []
var _ocean_vignettes_root: Node3D = null
var _ocean_vignettes_batch: Node3D = null
var _weather_ctrl: Node = null
var _selection_ring: MeshInstance3D
var _ui_overlay: Control
var _trail_canvas: Control
var _nameplate_btns: Array[Button] = []
var _landmark_btns: Array[Button] = []
var _hud: CampaignHudCommon
var _synergy_summary_cache: String = ""
var _sun_light: DirectionalLight3D
var _kit_mat_cache: Dictionary = {}
var _glb_template_cache: Dictionary = {}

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
	_viewport.positional_shadow_atlas_size = 0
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
	_sun_light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_sun_light.directional_shadow_max_distance = 65.0
	_sun_light.shadow_bias = 0.03
	_sun_light.shadow_normal_bias = 0.8
	_sun_light.shadow_blur = 1.25
	_sun_light.shadow_opacity = 0.82
	_world_root.add_child(_sun_light)

	_cam = Camera3D.new()
	_cam.fov = 42.0
	_cam.near = 0.4
	_cam.far = 300.0
	_world_root.add_child(_cam)
	_apply_camera_transform()

	# Opaque Stylized Animated Caribbean Ocean spanning cleanly to horizon
	var ocean_mesh := PlaneMesh.new()
	ocean_mesh.size = Vector2(160.0, 160.0)
	ocean_mesh.subdivide_width = 80
	ocean_mesh.subdivide_depth = 80
	var ocean := MeshInstance3D.new()
	ocean.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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
	# Layer all 5 tropical Caribbean tree species (coconut/royal palm, mangrove, sea grape, banyan),
	# 5 coral/basalt rocks, 6 coastal wind-animated veg props & 10 unique colonial buildings on distant islands!
	var pir_wind_root := Node3D.new()
	pir_wind_root.name = "PirateWindAnimatedEnv"
	_world_root.add_child(pir_wind_root)
	var pir_reg := preload("res://scripts/world/campaign_asset_registry.gd")
	var pir_trees := pir_reg.get_category_paths("objavy", "trees")
	var pir_bldgs := pir_reg.get_category_paths("objavy", "buildings")
	var pir_rocks := pir_reg.get_category_paths("objavy", "rocks")
	var pir_veg := pir_reg.get_category_paths("objavy", "vegetation")
	for hi in range(14):
		var ha := float(hi) * TAU / 14.0 + horizon_rng.randf_range(-0.12, 0.12)
		var hpos := Vector3(cos(ha) * horizon_rng.randf_range(24.0, 35.0), -0.08, sin(ha) * horizon_rng.randf_range(16.0, 24.0))
		var h_isle := _spawn_kit("res://assets/models/env_kits/env_pirate_island.glb", hpos, horizon_rng.randf() * TAU, Vector3.ONE * horizon_rng.randf_range(1.65, 2.65), _static_ocean_props)
		if h_isle != null:
			if not pir_trees.is_empty():
				var tp: String = pir_trees[hi % pir_trees.size()]
				var tnode := pir_reg.load_glb_root(tp)
				if tnode != null:
					tnode.position = hpos + Vector3(0.4, 0.9, 0.3)
					tnode.rotation.y = horizon_rng.randf() * TAU
					tnode.scale = Vector3.ONE * horizon_rng.randf_range(0.75, 1.15)
					pir_reg.apply_wind_to_instance(tnode, "objavy", 1.2, false)
					pir_wind_root.add_child(tnode)
			if hi < pir_bldgs.size():
				var bnode := pir_reg.load_glb_root(pir_bldgs[hi])
				if bnode != null:
					bnode.position = hpos + Vector3(-0.6, 0.85, 0.2)
					bnode.rotation.y = horizon_rng.randf() * TAU
					bnode.scale = Vector3.ONE * 0.72
					_static_ocean_props.add_child(bnode)
			if not pir_rocks.is_empty():
				var rnode := pir_reg.load_glb_root(pir_rocks[hi % pir_rocks.size()])
				if rnode != null:
					rnode.position = hpos + Vector3(0.9, 0.25, -0.7)
					rnode.rotation.y = horizon_rng.randf() * TAU
					rnode.scale = Vector3.ONE * 0.85
					_static_ocean_props.add_child(rnode)
			if not pir_veg.is_empty():
				var vnode := pir_reg.load_glb_root(pir_veg[hi % pir_veg.size()])
				if vnode != null:
					vnode.position = hpos + Vector3(-0.2, 0.88, -0.5)
					vnode.rotation.y = horizon_rng.randf() * TAU
					vnode.scale = Vector3.ONE * 0.95
					pir_reg.apply_wind_to_instance(vnode, "objavy", 1.3, true)
					pir_wind_root.add_child(vnode)

	# Outer 360-degree layered volcanic archipelago ring & atmospheric horizon islands (zero extra lights)
	_build_outer_archipelago_horizon(_static_ocean_props, horizon_rng)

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
	_vessel_roots.append(_build_ship(NODE_POSITIONS[0], Color(0.14, 0.10, 0.10), Color(0.56, 0.14, 0.12), 0.32))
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
	_selection_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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
	_selection_ring.position = NODE_POSITIONS[0] + Vector3(0.0, 0.26, 0.0)
	_world_root.add_child(_selection_ring)

	# Tropical ocean sea-spray/squall weather controller (optional Wave 2 module)
	if ResourceLoader.exists("res://scripts/world/region_weather_controller.gd"):
		var rwc_script := load("res://scripts/world/region_weather_controller.gd") as Script
		if rwc_script != null:
			_weather_ctrl = rwc_script.new()
			if _weather_ctrl is Node:
				_weather_ctrl.name = "RegionWeatherController"
				_world_root.add_child(_weather_ctrl)
				if _weather_ctrl.has_method("configure_era"):
					_weather_ctrl.call("configure_era", "objavy", WORLD_W, WORLD_D)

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
	var sail_mat := Toon.pbr(sail_col, "", 0.88, 0.0)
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
	wake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var wt := TorusMesh.new()
	wt.inner_radius = 1.15; wt.outer_radius = 1.38; wt.rings = 24; wt.ring_segments = 8
	wake.mesh = wt; wake.scale = Vector3(0.72, 0.25, 1.85); wake.position = Vector3(0.0, 0.24, 0.2)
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

	var sand_mat := Toon.mat(Color(0.74, 0.64, 0.46), "", 0.012)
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
	surf.mesh = sm; surf.scale.y = 0.25; surf.position = Vector3(0.0, 0.24, 0.0); surf.material_override = surf_mat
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


func _add_faceted_volcanic_block(st: SurfaceTool, center: Vector3, half_ext: Vector3, yaw: float, tilt: float, top_taper: float, col: Color) -> void:
	var sides := 7
	var b_rot := Basis().rotated(Vector3.UP, yaw).rotated(Vector3.RIGHT, tilt)
	var bot_pts: Array[Vector3] = []
	var top_pts: Array[Vector3] = []
	for k in range(sides):
		var a := float(k) * TAU / float(sides)
		var jitter := 0.84 + 0.30 * absf(sin(float(k) * 2.37 + yaw * 1.9))
		var rx := cos(a) * half_ext.x * jitter
		var rz := sin(a) * half_ext.z * jitter
		bot_pts.append(center + b_rot * Vector3(rx, -half_ext.y, rz))
		top_pts.append(center + b_rot * Vector3(rx * top_taper, half_ext.y, rz * top_taper))
	var top_c := center + b_rot * Vector3(0.0, half_ext.y * 1.05, 0.0)
	for k in range(sides):
		var k1 := (k + 1) % sides
		var b0 := bot_pts[k]; var b1 := bot_pts[k1]
		var t0 := top_pts[k]; var t1 := top_pts[k1]
		st.set_color(col * 0.80); st.set_uv(Vector2(float(k) / sides, 0.0)); st.add_vertex(b0)
		st.set_color(col * 0.80); st.set_uv(Vector2(float(k + 1) / sides, 0.0)); st.add_vertex(b1)
		st.set_color(col * 1.02); st.set_uv(Vector2(float(k + 1) / sides, 1.0)); st.add_vertex(t1)
		st.set_color(col * 0.80); st.set_uv(Vector2(float(k) / sides, 0.0)); st.add_vertex(b0)
		st.set_color(col * 1.02); st.set_uv(Vector2(float(k + 1) / sides, 1.0)); st.add_vertex(t1)
		st.set_color(col * 1.02); st.set_uv(Vector2(float(k) / sides, 1.0)); st.add_vertex(t0)
		st.set_color(col * 1.08); st.set_uv(Vector2(0.5 + cos(float(k)) * 0.4, 0.5 + sin(float(k)) * 0.4)); st.add_vertex(t0)
		st.set_color(col * 1.08); st.set_uv(Vector2(0.5 + cos(float(k1)) * 0.4, 0.5 + sin(float(k1)) * 0.4)); st.add_vertex(t1)
		st.set_color(col * 1.12); st.set_uv(Vector2(0.5, 0.5)); st.add_vertex(top_c)


func _build_outer_archipelago_horizon(parent_node: Node3D, rng: RandomNumberGenerator) -> void:
	# Distant layered volcanic archipelago ring & atmospheric horizon islands rooted below wave level (y = -1.5)
	var build_island := func(kind: int) -> ArrayMesh:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		if kind == 0:
			# Stepped volcanic basalt cone & twin crag headland with tropical slate-emerald slopes
			_add_faceted_volcanic_block(st, Vector3(0.0, 2.2, 0.0), Vector3(7.6, 4.4, 5.4), 0.12, 0.02, 0.44, Color(0.18, 0.19, 0.21))
			_add_faceted_volcanic_block(st, Vector3(-4.2, 1.6, 0.8), Vector3(4.8, 3.0, 4.0), 0.65, -0.03, 0.52, Color(0.16, 0.28, 0.23))
			_add_faceted_volcanic_block(st, Vector3(4.4, 1.9, -0.6), Vector3(5.0, 3.6, 4.2), -0.45, 0.03, 0.36, Color(0.18, 0.30, 0.24))
			_add_faceted_volcanic_block(st, Vector3(0.4, 4.8, -0.2), Vector3(3.6, 2.6, 2.8), 0.28, 0.0, 0.28, Color(0.25, 0.31, 0.28))
		else:
			# Sprawling coral-basalt archipelago ridge with slate-emerald canopy cap
			_add_faceted_volcanic_block(st, Vector3(0.0, 1.4, 0.0), Vector3(8.6, 2.8, 4.6), 0.06, 0.0, 0.68, Color(0.18, 0.19, 0.21))
			_add_faceted_volcanic_block(st, Vector3(-2.6, 2.4, 0.3), Vector3(4.8, 1.8, 3.2), 0.42, 0.0, 0.58, Color(0.17, 0.29, 0.23))
			_add_faceted_volcanic_block(st, Vector3(3.0, 2.2, -0.4), Vector3(4.4, 1.6, 3.0), -0.35, 0.0, 0.54, Color(0.20, 0.32, 0.25))
		st.generate_normals()
		var m := st.commit()
		if m != null and m.get_surface_count() > 0:
			var mat := StandardMaterial3D.new()
			mat.vertex_color_use_as_albedo = true
			mat.roughness = 0.92
			mat.metallic_specular = 0.08
			m.surface_set_material(0, mat)
		return m

	var volcanic_xfs: Array[Transform3D] = []
	var ridge_xfs: Array[Transform3D] = []

	# Inner horizon island ring (24 islands framing the navigable sea)
	for i in range(24):
		var a := float(i) * TAU / 24.0 + rng.randf_range(-0.10, 0.10)
		var rx := rng.randf_range(41.0, 49.0)
		var rz := rng.randf_range(29.0, 37.0)
		var pos := Vector3(cos(a) * rx, -1.5, sin(a) * rz)
		var yaw := -a + PI * 0.5 + rng.randf_range(-0.35, 0.35)
		var sc := Vector3(rng.randf_range(1.1, 1.55), rng.randf_range(0.85, 1.45), rng.randf_range(1.0, 1.4))
		var xf := Transform3D(Basis().rotated(Vector3.UP, yaw).scaled(sc), pos)
		if i % 2 == 0:
			volcanic_xfs.append(xf)
		else:
			ridge_xfs.append(xf)

	# Monumental outer volcanic archipelago ring (32 towering misty peaks sealing the ocean perimeter)
	for i in range(32):
		var a := float(i) * TAU / 32.0 + rng.randf_range(-0.08, 0.08)
		var rx := rng.randf_range(54.0, 66.0)
		var rz := rng.randf_range(42.0, 54.0)
		var pos := Vector3(cos(a) * rx, -1.5, sin(a) * rz)
		var yaw := -a + PI * 0.5 + rng.randf_range(-0.4, 0.4)
		var sc := Vector3(rng.randf_range(1.45, 2.15), rng.randf_range(1.35, 2.25), rng.randf_range(1.25, 1.85))
		var xf := Transform3D(Basis().rotated(Vector3.UP, yaw).scaled(sc), pos)
		if i % 3 != 2:
			volcanic_xfs.append(xf)
		else:
			ridge_xfs.append(xf)

	for pair in [
		["CaribbeanOuterVolcanic_MM", volcanic_xfs, build_island.call(0)],
		["CaribbeanHorizonIsles_MM", ridge_xfs, build_island.call(1)],
	]:
		var xfs: Array[Transform3D] = pair[1]
		if xfs.is_empty():
			continue
		var mmi := MultiMeshInstance3D.new()
		mmi.name = String(pair[0])
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = pair[2]
		mm.instance_count = xfs.size()
		for idx in range(xfs.size()):
			mm.set_instance_transform(idx, xfs[idx])
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.visibility_range_end = 260.0
		mmi.visibility_range_end_margin = 20.0
		parent_node.add_child(mmi)

func _load_glb_kit(res_path: String) -> Node3D:
	if res_path.is_empty():
		return null
	if _glb_template_cache.has(res_path):
		var cached: Node3D = _glb_template_cache[res_path]
		if is_instance_valid(cached):
			return cached.duplicate()
	var inst: Node3D = null
	var wrm_res := WorldResourceManager.shared().get_cached(res_path)
	if wrm_res is PackedScene:
		inst = (wrm_res as PackedScene).instantiate() as Node3D
	elif ResourceLoader.exists(res_path):
		var p := WorldResourceManager.shared().acquire(res_path, WorldResourceManager.TIER_2_ACTIVE_REGION) as PackedScene
		if p != null:
			inst = p.instantiate() as Node3D
	if inst == null:
		var abs_p := ProjectSettings.globalize_path(res_path)
		if FileAccess.file_exists(abs_p):
			var doc := GLTFDocument.new()
			var st := GLTFState.new()
			if doc.append_from_file(abs_p, st) == OK:
				inst = doc.generate_scene(st) as Node3D
	if inst != null:
		_glb_template_cache[res_path] = inst
		return inst.duplicate()
	return null


func _get_cached_woodcut_mat(raw_sn: String, _era_id_unused: String = "", _accent_unused: Color = Color.WHITE) -> Material:
	var sn := raw_sn.to_lower()
	if _kit_mat_cache.has(sn):
		return _kit_mat_cache[sn] as Material
	var m := StandardMaterial3D.new()
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.roughness = 0.85
	if "glow" in sn or "lantern" in sn or "beacon" in sn:
		m.albedo_color = Color(1.0, 0.86, 0.42)
		m.emission_enabled = true; m.emission = Color(1.0, 0.74, 0.24); m.emission_energy_multiplier = 1.75
	elif "steel" in sn or "cannon" in sn:
		m.albedo_color = Color(0.28, 0.30, 0.34); m.metallic = 0.72; m.roughness = 0.42
	elif "gold" in sn:
		m.albedo_color = Color(0.92, 0.74, 0.28); m.metallic = 0.76; m.roughness = 0.32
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
	_kit_mat_cache[sn] = m
	return m


func _apply_woodcut_kit(node: Node) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			for si in range(mi.mesh.get_surface_count()):
				var am := mi.get_active_material(si)
				var raw_sn := String(am.resource_name) if am != null else String(mi.name)
				mi.set_surface_override_material(si, _get_cached_woodcut_mat(raw_sn))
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
		lantern.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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
		cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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
		cmat.albedo_color = Color(1.0, 0.84, 0.36, 0.075)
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

	# Direct 3D landmark transparent hitboxes + restrained hover/selection nameplates (10 encounters)
	_nameplate_btns.clear()
	_landmark_btns.clear()
	var empty_sb := StyleBoxEmpty.new()
	var hover_box_sb := LialoTheme.make_panel_style(Color(0.10, 0.07, 0.04, 0.08), Color(0.98, 0.84, 0.34, 0.72), 2, 10, 4, 4)
	for i in range(NODE_POSITIONS.size()):
		var lb := Button.new()
		lb.name = "OceanPin_%d" % i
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

	_hud = CampaignHudCommon.new()
	_hud.name = "CampaignHudCommon"
	_ui_overlay.add_child(_hud)
	_hud.back_to_globe_requested.connect(func() -> void: back_to_world_requested.emit())
	_hud.battle_requested.connect(func(era_id: String, stage_idx: int) -> void: battle_requested.emit(era_id, stage_idx))
	_hud.encounter_requested.connect(func(era_id: String, enc_idx: int) -> void:
		if encounter_requested.get_connections().size() > 0:
			encounter_requested.emit(era_id, enc_idx)
		else:
			battle_requested.emit(era_id, CampaignEncounterAtlas.encounter_idx_to_legacy_stage(enc_idx))
	)
	_hud.story_replay_requested.connect(func(era_id: String, stage_idx: int) -> void: story_replay_requested.emit(era_id, stage_idx))
	_hud.deck_requested.connect(func() -> void: deck_requested.emit())
	_hud.shop_requested.connect(func() -> void: shop_requested.emit())
	_hud.codex_requested.connect(func() -> void: codex_requested.emit())
	_hud.side_contract_requested.connect(func(cid: String) -> void: side_contract_requested.emit(cid))
	_hud.tavern_event_requested.connect(func(era_id: String) -> void: tavern_event_requested.emit(era_id))
	_hud.zoom_step_requested.connect(func(steps: float) -> void: zoom_by_step(steps))
	_hud.camera_reset_requested.connect(func() -> void: reset_camera(false))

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

	if is_instance_valid(_viewport):
		stretch = true
		_viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE

	if is_instance_valid(_hud):
		_hud.configure_region(era_id, prof, lang)
		_hud.set_large_text_mode(bool(prof.get("large_text", false)))
		if is_instance_valid(_hud._contracts_drawer):
			_hud._contracts_drawer.visible = false
		if not _synergy_summary_cache.is_empty():
			_hud.set_deck_synergy_summary(_synergy_summary_cache)

	_rebuild_encounter_vignettes()

	if _selected_idx >= 0 and _selected_idx < NODE_POSITIONS.size():
		_selection_ring.position = NODE_POSITIONS[_selected_idx] + Vector3(0.0, 0.26, 0.0)

	reset_camera(true)
	focus_landmark(_selected_idx, true)
	_refresh_nameplates()
	_update_info_card()
	_update_zoom_label()
	set_process(true)
	show()

func close_region() -> void:
	if is_instance_valid(_hud) and is_instance_valid(_hud._contracts_drawer):
		_hud._contracts_drawer.visible = false
	if is_instance_valid(_viewport):
		_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
		stretch = false
		_viewport.size = Vector2i(2, 2)
	Toon.clear_era_textures("")
	if ResourceLoader.exists("res://scripts/core/resource_streamer.gd"):
		var rs := load("res://scripts/core/resource_streamer.gd")
		if rs != null and rs.has_method("on_region_closed"):
			rs.call("on_region_closed")
	set_process(false)
	hide()

func set_deck_synergy_summary(summary_text: String) -> void:
	_synergy_summary_cache = summary_text
	if is_instance_valid(_hud):
		_hud.set_deck_synergy_summary(summary_text)

func _rebuild_encounter_vignettes() -> void:
	for v in _encounter_vignettes:
		if is_instance_valid(v):
			(v as Node).queue_free()
	_encounter_vignettes.clear()
	if is_instance_valid(_ocean_vignettes_batch):
		_ocean_vignettes_batch.queue_free()
		_ocean_vignettes_batch = null
	if not is_instance_valid(_world_root):
		return
	if not is_instance_valid(_ocean_vignettes_root):
		_ocean_vignettes_root = Node3D.new()
		_ocean_vignettes_root.name = "OceanVignettesRoot"
		_world_root.add_child(_ocean_vignettes_root)
	if not ResourceLoader.exists("res://scripts/world/encounter_location_3d.gd"):
		return
	var el_script := load("res://scripts/world/encounter_location_3d.gd") as Script
	if el_script == null:
		return
	for i in range(mini(_stages.size(), NODE_POSITIONS.size())):
		var enc_d: Dictionary = _stages[i] if _stages[i] is Dictionary else {}
		var vig: Variant = el_script.call("create_vignette", _era_id, enc_d, NODE_POSITIONS[i], Callable(self, "_load_glb_kit"), Callable(self, "_get_cached_woodcut_mat"))
		if vig is Node3D:
			var vn := vig as Node3D
			vn.name = "OceanVignette_%d" % i
			_ocean_vignettes_root.add_child(vn)
			_encounter_vignettes.append(vn)
		else:
			_encounter_vignettes.append(null)
	_ocean_vignettes_batch = Node3D.new()
	_ocean_vignettes_batch.name = "OceanVignettesStaticBatch"
	_world_root.add_child(_ocean_vignettes_batch)
	MeshBatchHelper.merge_named_subtrees(_ocean_vignettes_root, "VignetteStatic", _ocean_vignettes_batch, false, "pirate_vignettes_v1")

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
	set_camera_zoom(_cam_zoom_target + steps * CampaignCameraConfig.get_zoom_step("objavy", _cam_zoom_target), UiMotion.is_reduced_motion())


func set_camera_zoom(z: float, instant: bool = false) -> void:
	_cam_zoom_target = CampaignCameraConfig.clamp_zoom("objavy", z)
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
	if is_instance_valid(_hud):
		_hud.set_zoom_percent(int(round(_cam_zoom_target * 100.0)))


func _apply_camera_transform() -> void:
	if not is_instance_valid(_cam):
		return
	var z := maxf(0.45, _cam_zoom)
	var look_pt := Vector3(_cam_pan.x, 0.35, _cam_pan.y)
	_cam.position = CampaignCameraConfig.compute_safe_camera_pos("objavy", look_pt, z, BASE_CAM_HEIGHT, BASE_CAM_Z_BACK, 1.0, 1.0, 0.0)
	_cam.look_at(look_pt, Vector3.UP)


func _point_over_hud(gpos: Vector2) -> bool:
	return is_instance_valid(_hud) and _hud.point_over_hud(gpos)


func set_suspended(suspended: bool) -> void:
	if is_instance_valid(_viewport):
		_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED if suspended else SubViewport.UPDATE_WHEN_VISIBLE
	set_process(not suspended)


func _is_pointer_blocked_by_overlay() -> bool:
	if not is_visible_in_tree():
		return true
	var vp := get_viewport()
	if vp == null:
		return true
	var hov := vp.gui_get_hovered_control()
	if hov != null and not is_ancestor_of(hov) and hov != self:
		return true
	return false


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or _stages.is_empty():
		return
	if event is InputEventMouseButton or event is InputEventMouseMotion:
		if _is_pointer_blocked_by_overlay():
			_drag_pending = false
			_dragging = false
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
	WorldResourceManager.shared().preload_encounter(_era_id, st_idx)
	_refresh_nameplates()
	_update_info_card()
	if st_idx < NODE_POSITIONS.size():
		_selection_ring.position = NODE_POSITIONS[st_idx] + Vector3(0.0, 0.26, 0.0)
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
	if not is_visible_in_tree() or _stages.is_empty():
		return
	if _is_pointer_blocked_by_overlay():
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
	if LialoCatalog.is_dev_unlock_all_campaigns_enabled() and (_era_id in LialoCatalog.ALL_PLAYABLE_ERAS):
		return st_idx >= 0 and st_idx < _stages.size()
	if not CampaignEncounterAtlas.get_era_encounters(_era_id).is_empty() and not _prof.is_empty():
		return CampaignEncounterAtlas.is_encounter_unlocked(_prof, _era_id, st_idx)
	return _era_cleared or st_idx <= _unlocked_max_idx

func _refresh_nameplates() -> void:
	var use_atlas := not CampaignEncounterAtlas.get_era_encounters(_era_id).is_empty()
	for i in range(mini(_stages.size(), _nameplate_btns.size())):
		var st: Dictionary = _stages[i]
		var nb: Button = _nameplate_btns[i]
		var is_completed := CampaignEncounterAtlas.is_encounter_completed(_prof, _era_id, i) if (use_atlas and not _prof.is_empty()) else (_era_cleared or (i < _unlocked_max_idx))
		var is_unlocked := _is_stage_playable(i)
		var is_optional := bool(st.get("is_optional", false))
		var is_active := is_unlocked and (not is_completed) and ((i == _unlocked_max_idx) or is_optional)
		var is_boss := bool(st.get("is_boss", i == _stages.size() - 1))
		var is_sel := (i == _selected_idx)
		var is_hov := (i == _hovered_idx)
		var c_name := LialoI18n.tr_field(st, "city_name", "city_name_cs", _lang)
		if c_name == "":
			c_name = "Ship"
		var status_str := LialoI18n.tr_text(" [DONE]", " [HOTOVO]", _lang) if is_completed else ("" if is_unlocked else (" [%s]" % LialoI18n.tr_text("Locked", "Zamčeno", _lang)))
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
		if i < _encounter_vignettes.size() and is_instance_valid(_encounter_vignettes[i]):
			var vig: Node = _encounter_vignettes[i]
			if vig.has_method("set_visual_state"):
				vig.call("set_visual_state", is_sel, is_hov, is_unlocked, is_completed)

func _update_info_card() -> void:
	if _selected_idx < 0 or _selected_idx >= _stages.size():
		return
	if not is_instance_valid(_hud):
		return
	var st: Dictionary = _stages[_selected_idx]
	var playable := _is_stage_playable(_selected_idx)
	var is_completed := CampaignEncounterAtlas.is_encounter_completed(_prof, _era_id, _selected_idx) if (not CampaignEncounterAtlas.get_era_encounters(_era_id).is_empty() and not _prof.is_empty()) else (_era_cleared or (_selected_idx < _unlocked_max_idx))
	var whisper := CampaignNarrativeDirector.get_encounter_whisper(_era_id, String(st.get("id", "")), _lang)
	_hud.update_encounter_card(st, playable, is_completed, whisper)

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
		for v in _encounter_vignettes:
			if is_instance_valid(v) and (v as Node).has_method("pulse"):
				(v as Node).call("pulse", _time)
	if is_instance_valid(_weather_ctrl) and _weather_ctrl.has_method("step_weather"):
		_weather_ctrl.call("step_weather", delta)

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
			var on_screen := sp_c.x >= -24.0 and sp_c.x <= sz.x + 24.0 and sp_c.y >= -24.0 and sp_c.y <= sz.y + 24.0
			if i < _landmark_btns.size():
				var lb := _landmark_btns[i]
				lb.visible = on_screen
				if on_screen:
					lb.position = Vector2(sp_c.x - lb.size.x * 0.5, sp_c.y - lb.size.y * 0.5)
			var nb := _nameplate_btns[i]
			if on_screen and not _cam.is_position_behind(label_3d):
				var sp_l := _cam.unproject_position(label_3d) * scale_v
				var nb_on := sp_l.x >= -24.0 and sp_l.x <= sz.x + 24.0 and sp_l.y >= 76.0 and sp_l.y <= sz.y + 24.0
				nb.visible = nb_on
				if nb_on:
					nb.position = Vector2(sp_l.x - nb.size.x * 0.5, sp_l.y - 14.0)
			else:
				nb.visible = false
		else:
			if i < _landmark_btns.size():
				_landmark_btns[i].visible = false
			_nameplate_btns[i].visible = false

func _make_panel_style(bg_col: Color, border_col: Color, border_w: int, radius: int) -> StyleBoxFlat:
	return LialoTheme.make_panel_style(bg_col, border_col, border_w, radius, 10, 6)
