class_name GlobalWorldGlobe3D
extends Control
## LIALO 3D Global World Globe — Unified Geographic Relief, Space & Route Network.
## Renders an OpenGL 3.3 Woodcut Renaissance 3D Earth with topographic mountain relief,
## bathymetric oceans, celestial space backdrop, cloud-parting unlock reveals,
## surface-hugging geographic campaign routes, 3D travel marker, and projected HUD pins.

const LialoTheme := preload("res://scripts/ui/lialo_theme.gd")
const LialoCatalog := preload("res://scripts/lialo_catalog.gd")
const CampaignEncounterAtlas := preload("res://scripts/campaign/campaign_encounter_atlas.gd")
const UiMotion := preload("res://scripts/ui/ui_motion.gd")
const LialoI18n := preload("res://scripts/core/lialo_i18n.gd")
const LialoIcons := preload("res://scripts/ui/lialo_icons.gd")
const Toon := preload("res://scripts/toon_style.gd")
const GeographicLocator := preload("res://scripts/world/geographic_locator.gd")
const CampaignRouteNetwork := preload("res://scripts/world/campaign_route_network.gd")
const WorldResourceManager := preload("res://scripts/world/world_resource_manager.gd")
const GlobeSpaceEnvironment := preload("res://scripts/world/globe_space_environment.gd")
const PlanetLodStreamer := preload("res://scripts/world/planet_lod_streamer.gd")
const GlobeSurfaceDiorama3D := preload("res://scripts/world/globe_surface_diorama_3d.gd")

const SHADER_EARTH_PATH := "res://shaders/globe_earth.gdshader"
const SHADER_OCEAN_PATH := "res://shaders/globe_ocean.gdshader"
const SHADER_ATMOS_PATH := "res://shaders/globe_atmosphere.gdshader"
const SHADER_CLOUDS_PATH := "res://shaders/globe_clouds.gdshader"
const SHADER_SPACE_PATH := "res://shaders/globe_space_sky.gdshader"
const GLOBE_ALBEDO_TEX_PATH := "res://assets/maps/globe_woodcut_albedo.png"
const GLOBE_MASK_TEX_PATH := "res://assets/maps/globe_woodcut_mask.png"
const GLOBE_NORMAL_TEX_PATH := "res://assets/maps/globe_woodcut_normal.png"
const GLOBE_RIVERS_MASK_PATH := "res://assets/maps/globe_rivers_mask.png"
const KREA_MOUNTAIN_TEX_PATH := "res://assets/maps/krea_planet/krea_biome_mountains_alps.png"
const KREA_DESERT_TEX_PATH := "res://assets/maps/krea_planet/krea_biome_desert_sahara.png"
const KREA_FOREST_TEX_PATH := "res://assets/maps/krea_planet/krea_biome_forest_europe.png"
const KREA_OCEAN_TEX_PATH := "res://assets/maps/krea_planet/krea_biome_ocean_bathymetry.png"
const KREA_OCEAN_NORM_PATH := "res://assets/maps/krea_planet/krea_biome_ocean_normal.png"
const KREA_POLAR_TEX_PATH := "res://assets/maps/krea_planet/krea_biome_polar_tundra.png"
const KREA_CLOUDS_TEX_PATH := "res://assets/maps/krea_planet/krea_clouds_volumetric.png"
const KREA_NEBULA_TEX_PATH := "res://assets/maps/krea_planet/krea_space_nebula_sky.png"
const KREA_DETAIL_NORMAL_TEX_PATH := "res://assets/maps/krea_planet/krea_terrain_detail_normal.png"
const KREA_HEIGHT_AO_TEX_PATH := "res://assets/maps/krea_planet/krea_terrain_height_ao.png"

const GLOBE_RADIUS: float = 27.0
const CLOUDS_RADIUS: float = 28.45
const ATMOS_RADIUS: float = 29.60
const CAM_DIST_MIN: float = 46.0
const CAM_DIST_MAX: float = 108.0
const CAM_DIST_DEFAULT: float = 74.0
const EMPTY_ZONE_MIN_DIST: float = 44.0
const ORBIT_SCROLL_STEP_DEG: float = 16.0  ## ~5 deliberate scrolls move ~80 deg longitude (Europe -> Asia)

const RICH_POPULATED_HUBS: Array[Dictionary] = [
	{"era_id": "antika", "lat": 26.8, "lon": 30.8},
	{"era_id": "rim", "lat": 41.9, "lon": 12.5},
	{"era_id": "stredovek", "lat": 50.1, "lon": 14.4},
	{"era_id": "objavy", "lat": 18.5, "lon": -72.3},
	{"era_id": "prohibicia", "lat": 41.9, "lon": -87.6},
	{"era_id": "stredovek", "lat": 48.0, "lon": 8.0},
	{"era_id": "antika", "lat": 38.5, "lon": 23.5},
]

const BRIDGE_ARCH_GLB_PATH := "res://assets/models/globe_diorama/globe_bridge_arch_span.glb"
const BRIDGE_PIER_GLB_PATH := "res://assets/models/globe_diorama/globe_bridge_pier_tower.glb"
const BRIDGE_ROCK_TEX_PATH := "res://assets/maps/krea_planet/krea_prop_alpine_rock.png"
const BRIDGE_WOOD_TEX_PATH := "res://assets/maps/krea_planet/krea_prop_galleon_wood.png"
const BRIDGE_TERRACOTTA_TEX_PATH := "res://assets/maps/krea_planet/krea_prop_terracotta_masonry.png"

signal era_selected(era_id: String)
signal era_enter_requested(era_id: String)
signal back_to_lobby_requested()
signal deck_requested()
signal shop_requested()
signal codex_requested()
signal route_unlock_animation_completed(route_id: String)
signal country_selected(country_data: Dictionary)
signal celestial_destination_selected(id: String)

var _lang: String = "en"
var _prof: Dictionary = {}
var _era_ids: Array[String] = []
var _selected_idx: int = 0
var _hovered_idx: int = -1
var _clicked_era_idx: int = -1
var _anim_t: float = 0.0
var _era_focus_blend: Array[float] = []
var _era_hover_anim: Array[float] = []
var _entering_era_id: String = ""
var _entry_bloom_alpha: float = 0.0
var _entry_tween: Tween = null
var _network_state: Dictionary = {}

# Animated Route Unlock & Cloud Reveal State
var _unlock_anim_queue: Array[String] = []
var _active_unlock_route_id: String = ""
var _unlock_anim_t: float = 1.0
var _unlock_anim_duration: float = 10.0
var _pin_reveal_pulse: Dictionary = {}  ## era_id -> float (0..1)
var _capture_route_override: String = ""
var _capture_route_t: float = 1.0

# 3D Constructing Stone Arch Bridge State
var _bridge_root: Node3D = null
var _bridge_arches_mm: MultiMeshInstance3D = null
var _bridge_piers_mm: MultiMeshInstance3D = null
var _bridge_arch_info: Dictionary = {}
var _bridge_pier_info: Dictionary = {}
var _bridge_arch_count: int = 0
var _bridge_pier_count: int = 0

# 3D Scene & Orbital Camera
var _viewport_container: SubViewportContainer
var _viewport: SubViewport
var _world_root: Node3D
var _camera: Camera3D
var _sun_light: DirectionalLight3D
var _rim_light: OmniLight3D
var _space_dome_inst: MeshInstance3D
var _space_mat: ShaderMaterial
var _earth_mesh_inst: MeshInstance3D
var _earth_mat: ShaderMaterial
var _ocean_mesh_inst: MeshInstance3D
var _ocean_mat: ShaderMaterial
var _clouds_mesh_inst: MeshInstance3D
var _clouds_mat: ShaderMaterial
var _atmos_mesh_inst: MeshInstance3D
var _atmos_mat: ShaderMaterial
var _route_mesh_inst: MeshInstance3D
var _route_imm: ImmediateMesh
var _travel_marker_inst: MeshInstance3D
var _beacons_mm: MultiMeshInstance3D
var _beacon_tips_mm: MultiMeshInstance3D
var _beacon_base_xforms: Array[Transform3D] = []
var _beacon_tip_base_xforms: Array[Transform3D] = []
var _secret_agartha_revealed: bool = false

# Orbital Celestial Destination: The Moon (P8-21)
const MOON_RADIUS: float = 4.2
const MOON_ORBIT_SPEED: float = 0.025
const MOON_SPIN_SPEED: float = 0.032
var _moon_root: Node3D = null
var _moon_mesh_inst: MeshInstance3D = null
var _moon_mat: ShaderMaterial = null
var _moon_orbit_center_offset: Vector3 = Vector3.ZERO
var _moon_orbit_radius: float = 45.8
var _moon_orbit_phase: float = 0.0
var _moon_hovered: bool = false
var _moon_click_pulse: float = 0.0
var _moon_screen_pos: Vector2 = Vector2.ZERO
var _moon_on_screen: bool = false

var _armillary_root: Node3D
var _space_env: GlobeSpaceEnvironment
var _lod_streamer: PlanetLodStreamer
var _surface_diorama: GlobeSurfaceDiorama3D

var _cam_yaw: float = 0.45
var _cam_pitch: float = 0.55
var _cam_dist: float = CAM_DIST_DEFAULT
var _cam_yaw_target: float = 0.45
var _cam_pitch_target: float = 0.55
var _cam_dist_target: float = CAM_DIST_DEFAULT
var _dragging: bool = false
var _press_pos: Vector2 = Vector2.ZERO
var _press_moved: bool = false
var _selected_country: Dictionary = {}
var _hovered_country: Dictionary = {}
var _last_badge_text: String = ""
var _travel_cam_override: bool = false
var _travel_cam_pos: Vector3 = Vector3.ZERO
var _travel_look_target: Vector3 = Vector3.ZERO
var _cam_look_target: Vector3 = Vector3.ZERO
var _gpu_prewarmed: bool = false
var _idle_rot_pause: float = 0.0

# 2D Projected Pins & HUD
var _pins_canvas: Control
var _era_btns: Array[Button] = []
var _era_pin_visible: Array[bool] = []
var _era_pin_alpha: Array[float] = []
var _era_pin_screen: Array[Vector2] = []
var _era_pin_label_offset: Array[Vector2] = []
var _era_thumb_cache: Dictionary = {}
var _lock_icon_tex: Texture2D = null

var _top_title_lbl: Label
var _gold_seals_lbl: Label
var _lobby_btn: Button
var _deck_btn: Button
var _shop_btn: Button
var _codex_btn: Button

var _dossier_panel: PanelContainer
var _dossier_act_lbl: Label
var _dossier_title_lbl: Label
var _dossier_progress_lbl: Label
var _dossier_desc_lbl: Label
var _enter_era_btn: Button
var _bloom_rect: ColorRect
var _country_badge_panel: PanelContainer
var _country_badge_lbl: Label
var _dossier_hide_timer: float = 0.0
var _keyboard_dossier_active: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_era_ids = GeographicLocator.get_globe_pin_region_ids()
	for _i in range(_era_ids.size()):
		_era_focus_blend.append(0.0)
		_era_hover_anim.append(0.0)
		_era_pin_visible.append(true)
		_era_pin_alpha.append(1.0)
		_era_pin_screen.append(Vector2.ZERO)
		_era_pin_label_offset.append(Vector2.ZERO)
	_preload_era_thumbs()
	_build_3d_globe()
	_build_hud()


func _acquire_tex(path: String) -> Texture2D:
	var cached := WorldResourceManager.shared().get_cached(path, false, WorldResourceManager.TIER_1_ESSENTIAL)
	if cached is Texture2D:
		return cached as Texture2D
	return Toon.tex(path)


func _preload_era_thumbs() -> void:
	_lock_icon_tex = LialoIcons.get_icon("lock")
	for eid in _era_ids:
		var sp := GeographicLocator.get_region_spec(eid)
		var mp := str(sp.get("medallion_path", ""))
		var tp := str(sp.get("tex_path", ""))
		var tex := _acquire_tex(mp)
		if tex == null:
			tex = _acquire_tex(tp)
		if tex != null:
			_era_thumb_cache[eid] = tex


func _build_3d_globe() -> void:
	_viewport_container = SubViewportContainer.new()
	_viewport_container.name = "GlobeViewportContainer"
	_viewport_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_viewport_container.stretch = true
	_viewport_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_viewport_container)

	_viewport = SubViewport.new()
	_viewport.name = "GlobeSubViewport"
	_viewport.own_world_3d = true
	_viewport.msaa_3d = SubViewport.MSAA_DISABLED
	_viewport.anisotropic_filtering_level = Viewport.ANISOTROPY_8X
	_viewport.positional_shadow_atlas_size = 0
	_viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	_viewport.size = Vector2i(1366, 768)
	_viewport_container.add_child(_viewport)

	_world_root = Node3D.new()
	_world_root.name = "GlobeWorldRoot"
	_viewport.add_child(_world_root)

	# Deep cosmic WorldEnvironment (GL Compatibility safe)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.016, 0.020, 0.036, 1.0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.32, 0.34, 0.40, 1.0)
	env.ambient_light_energy = 0.42
	var we := WorldEnvironment.new()
	we.name = "GlobeEnvironment"
	we.environment = env
	_world_root.add_child(we)

	# Camera
	_camera = Camera3D.new()
	_camera.name = "GlobeCamera3D"
	_camera.fov = 46.0
	_camera.near = 0.25
	_camera.far = 700.0
	_world_root.add_child(_camera)

	# Lights (2 lights total, strictly within OpenGL 3.3 <= 7 limit)
	_sun_light = DirectionalLight3D.new()
	_sun_light.name = "GlobeSunLight"
	_sun_light.light_color = Color(1.0, 0.92, 0.78)
	_sun_light.light_energy = 1.78
	_sun_light.shadow_enabled = true
	_sun_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	_sun_light.directional_shadow_max_distance = 75.0
	_sun_light.shadow_bias = 0.05
	_sun_light.shadow_normal_bias = 1.2
	_sun_light.shadow_opacity = 0.58
	_sun_light.directional_shadow_blend_splits = true
	_sun_light.look_at_from_position(Vector3(50.0, 40.0, 60.0), Vector3.ZERO, Vector3.UP)
	_world_root.add_child(_sun_light)

	_rim_light = OmniLight3D.new()
	_rim_light.name = "GlobeRimLight"
	_rim_light.light_color = Color(0.38, 0.62, 0.88)
	_rim_light.light_energy = 0.88
	_rim_light.omni_range = 180.0
	_rim_light.position = Vector3(-60.0, -25.0, -50.0)
	_world_root.add_child(_rim_light)

	# Deep-Space Celestial Backdrop Sphere + 10 Ambient Space Animation Systems
	_build_space_backdrop()

	# Earth Sphere (256x128 segments for crisp sculpted continents, cliffs & mountain relief)
	var earth_sphere := SphereMesh.new()
	earth_sphere.radius = GLOBE_RADIUS
	earth_sphere.height = GLOBE_RADIUS * 2.0
	earth_sphere.radial_segments = 256
	earth_sphere.rings = 128
	_earth_mat = ShaderMaterial.new()
	_earth_mat.shader = load(SHADER_EARTH_PATH)
	var albedo_tex := _acquire_tex(GLOBE_ALBEDO_TEX_PATH)
	if albedo_tex != null:
		_earth_mat.set_shader_parameter("albedo_tex", albedo_tex)
	var mask_tex := _acquire_tex(GLOBE_MASK_TEX_PATH)
	if mask_tex != null:
		_earth_mat.set_shader_parameter("mask_tex", mask_tex)
	var normal_tex := _acquire_tex(GLOBE_NORMAL_TEX_PATH)
	if normal_tex != null:
		_earth_mat.set_shader_parameter("normal_tex", normal_tex)
	var rivers_tex := _acquire_tex(GLOBE_RIVERS_MASK_PATH)
	if rivers_tex != null:
		_earth_mat.set_shader_parameter("river_mask_tex", rivers_tex)
		_earth_mat.set_shader_parameter("river_mask_enabled", 1.0)
	var k_mtn := _acquire_tex(KREA_MOUNTAIN_TEX_PATH)
	var k_des := _acquire_tex(KREA_DESERT_TEX_PATH)
	var k_for := _acquire_tex(KREA_FOREST_TEX_PATH)
	var k_ocn := _acquire_tex(KREA_OCEAN_TEX_PATH)
	var k_pol := _acquire_tex(KREA_POLAR_TEX_PATH)
	var k_cld := _acquire_tex(KREA_CLOUDS_TEX_PATH)
	if k_mtn != null and k_des != null and k_for != null and k_pol != null and k_cld != null:
		_earth_mat.set_shader_parameter("krea_mountain_tex", k_mtn)
		_earth_mat.set_shader_parameter("krea_desert_tex", k_des)
		_earth_mat.set_shader_parameter("krea_forest_tex", k_for)
		_earth_mat.set_shader_parameter("krea_polar_tex", k_pol)
		_earth_mat.set_shader_parameter("krea_clouds_tex", k_cld)
		_earth_mat.set_shader_parameter("krea_enabled", 1.0)
		_earth_mat.set_shader_parameter("cloud_shadow_strength", 0.24)
	var k_norm := _acquire_tex(KREA_DETAIL_NORMAL_TEX_PATH)
	if k_norm != null:
		_earth_mat.set_shader_parameter("krea_detail_normal_tex", k_norm)
		_earth_mat.set_shader_parameter("krea_normal_enabled", 1.0)
	var k_hao := _acquire_tex(KREA_HEIGHT_AO_TEX_PATH)
	if k_hao != null:
		_earth_mat.set_shader_parameter("krea_height_ao_tex", k_hao)
		_earth_mat.set_shader_parameter("krea_pom_enabled", 1.0)
	_earth_mat.set_shader_parameter("globe_radius", GLOBE_RADIUS)
	_earth_mat.set_shader_parameter("sun_dir", Vector3(0.55, 0.45, 0.70).normalized())
	_earth_mesh_inst = MeshInstance3D.new()
	_earth_mesh_inst.name = "EarthSphere"
	_earth_mesh_inst.mesh = earth_sphere
	_earth_mesh_inst.material_override = _earth_mat
	_earth_mesh_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_world_root.add_child(_earth_mesh_inst)

	# Dedicated 3D Ocean Sphere at sea-level R = GLOBE_RADIUS intersecting lifted continental cliffs
	var ocean_sphere := SphereMesh.new()
	ocean_sphere.radius = GLOBE_RADIUS
	ocean_sphere.height = GLOBE_RADIUS * 2.0
	ocean_sphere.radial_segments = 128
	ocean_sphere.rings = 64
	_ocean_mat = ShaderMaterial.new()
	if ResourceLoader.exists(SHADER_OCEAN_PATH):
		_ocean_mat.shader = load(SHADER_OCEAN_PATH)
	if mask_tex != null:
		_ocean_mat.set_shader_parameter("mask_tex", mask_tex)
	if k_ocn != null and k_cld != null:
		_ocean_mat.set_shader_parameter("krea_ocean_tex", k_ocn)
		_ocean_mat.set_shader_parameter("krea_clouds_tex", k_cld)
		_ocean_mat.set_shader_parameter("krea_enabled", 1.0)
	var k_ocn_nrm := _acquire_tex(KREA_OCEAN_NORM_PATH)
	if k_ocn_nrm != null:
		_ocean_mat.set_shader_parameter("krea_ocean_norm_tex", k_ocn_nrm)
		_ocean_mat.set_shader_parameter("krea_norm_enabled", 1.0)
	_ocean_mat.set_shader_parameter("sun_dir", Vector3(0.55, 0.45, 0.70).normalized())
	_ocean_mesh_inst = MeshInstance3D.new()
	_ocean_mesh_inst.name = "OceanSphere"
	_ocean_mesh_inst.mesh = ocean_sphere
	_ocean_mesh_inst.material_override = _ocean_mat
	_ocean_mesh_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_world_root.add_child(_ocean_mesh_inst)
	_lod_streamer = PlanetLodStreamer.new()
	_lod_streamer.name = "PlanetLodStreamer"
	_world_root.add_child(_lod_streamer)
	_lod_streamer.setup(_earth_mat, GLOBE_RADIUS)

	_surface_diorama = GlobeSurfaceDiorama3D.new()
	_surface_diorama.name = "GlobeSurfaceDiorama3D"
	_world_root.add_child(_surface_diorama)
	_surface_diorama.setup(GLOBE_RADIUS)

	# Dynamic Cloud Shell (radius 5.50) — dual-layer drift & unlock cloud parting
	var cloud_sphere := SphereMesh.new()
	cloud_sphere.radius = CLOUDS_RADIUS
	cloud_sphere.height = CLOUDS_RADIUS * 2.0
	cloud_sphere.radial_segments = 96
	cloud_sphere.rings = 48
	_clouds_mat = ShaderMaterial.new()
	_clouds_mat.shader = load(SHADER_CLOUDS_PATH)
	var k_cld_shell := _acquire_tex(KREA_CLOUDS_TEX_PATH)
	if k_cld_shell != null:
		_clouds_mat.set_shader_parameter("cloud_tex", k_cld_shell)
		_clouds_mat.set_shader_parameter("cloud_tex_enabled", 1.0)
		_clouds_mat.set_shader_parameter("cloud_opacity", 0.54)
	else:
		_clouds_mat.set_shader_parameter("cloud_opacity", 0.30)
	for di in range(mini(5, _era_ids.size())):
		var d_dir := GeographicLocator.get_region_vec3(_era_ids[di], 1.0).normalized()
		_clouds_mat.set_shader_parameter("dest_dir_%d" % di, d_dir)
		_clouds_mat.set_shader_parameter("dest_unlock_%d" % di, 1.0 if di == 0 else 0.0)
	_clouds_mesh_inst = MeshInstance3D.new()
	_clouds_mesh_inst.name = "CloudsShell"
	_clouds_mesh_inst.mesh = cloud_sphere
	_clouds_mesh_inst.material_override = _clouds_mat
	_world_root.add_child(_clouds_mesh_inst)

	# Sun-aware Atmosphere Fresnel Rim Shell (radius 5.66)
	var atmos_sphere := SphereMesh.new()
	atmos_sphere.radius = ATMOS_RADIUS
	atmos_sphere.height = ATMOS_RADIUS * 2.0
	atmos_sphere.radial_segments = 96
	atmos_sphere.rings = 48
	_atmos_mat = ShaderMaterial.new()
	_atmos_mat.shader = load(SHADER_ATMOS_PATH)
	_atmos_mesh_inst = MeshInstance3D.new()
	_atmos_mesh_inst.name = "AtmosphereShell"
	_atmos_mesh_inst.mesh = atmos_sphere
	_atmos_mesh_inst.material_override = _atmos_mat
	_world_root.add_child(_atmos_mesh_inst)

	# Mount 10-System Layered Space Environment (aurora, shooting stars, showers, dust, celestials, solar pulse)
	_space_env = GlobeSpaceEnvironment.new()
	_space_env.name = "GlobeSpaceEnvironment"
	_world_root.add_child(_space_env)
	_space_env.setup(GLOBE_RADIUS, _space_mat, _earth_mat, _clouds_mat, _atmos_mat, _sun_light)

	# Distant slender brass armillary arcs (do not dwarf massive 5x planet)
	_build_armillary_cradle()

	# Real 3D Constructing Stone Arch Bridge Routes (replacing flat ribbon)
	_route_imm = ImmediateMesh.new()
	_build_bridge_route_assets()

	# Animated 3D Brass Cartographic Construction Beacon gliding along unlocking bridges
	var tm_mesh := SphereMesh.new()
	tm_mesh.radius = 0.16
	tm_mesh.height = 0.36
	tm_mesh.radial_segments = 6
	tm_mesh.rings = 3
	var tm_mat := StandardMaterial3D.new()
	tm_mat.albedo_color = Color(0.98, 0.80, 0.34)
	tm_mat.metallic = 0.82
	tm_mat.roughness = 0.24
	tm_mat.emission_enabled = true
	tm_mat.emission = Color(1.0, 0.82, 0.32)
	tm_mat.emission_energy_multiplier = 0.75
	_travel_marker_inst = MeshInstance3D.new()
	_travel_marker_inst.name = "RouteTravelMarker"
	_travel_marker_inst.mesh = tm_mesh
	_travel_marker_inst.material_override = tm_mat
	_travel_marker_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_travel_marker_inst.visible = false
	_world_root.add_child(_travel_marker_inst)

	# 3D Surface Beacon Markers (batched MultiMeshInstance3D)
	_build_surface_beacons()
	# Orbital Celestial Destination: The Moon (P8-21)
	_build_orbital_moon()
	_update_camera_transform()


func _build_space_backdrop() -> void:
	var dome := SphereMesh.new()
	dome.radius = 370.0
	dome.height = 740.0
	dome.radial_segments = 48
	dome.rings = 24
	_space_mat = ShaderMaterial.new()
	if ResourceLoader.exists(SHADER_SPACE_PATH):
		_space_mat.shader = load(SHADER_SPACE_PATH)
	var k_neb := _acquire_tex(KREA_NEBULA_TEX_PATH)
	if k_neb != null:
		_space_mat.set_shader_parameter("space_nebula_tex", k_neb)
		_space_mat.set_shader_parameter("space_nebula_enabled", 1.0)
	_space_dome_inst = MeshInstance3D.new()
	_space_dome_inst.name = "SpaceSkyDome"
	_space_dome_inst.mesh = dome
	_space_dome_inst.material_override = _space_mat
	_space_dome_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_world_root.add_child(_space_dome_inst)


func _build_armillary_cradle() -> void:
	_armillary_root = Node3D.new()
	_armillary_root.name = "BrassArmillaryCradle"
	_armillary_root.visible = false
	_world_root.add_child(_armillary_root)
	# Clean Earth without orbital rings per user direction.
	return

	var brass_mat := StandardMaterial3D.new()
	brass_mat.albedo_color = Color(0.68, 0.50, 0.22, 0.72)
	brass_mat.metallic = 0.78
	brass_mat.roughness = 0.34
	brass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	var bronze_mat := StandardMaterial3D.new()
	bronze_mat.albedo_color = Color(0.46, 0.34, 0.16, 0.62)
	bronze_mat.metallic = 0.70
	bronze_mat.roughness = 0.42
	bronze_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	var meridian := TorusMesh.new()
	meridian.inner_radius = GLOBE_RADIUS + 4.20
	meridian.outer_radius = GLOBE_RADIUS + 4.42
	meridian.rings = 72
	meridian.ring_segments = 10
	var mer_inst := MeshInstance3D.new()
	mer_inst.name = "ArmillaryMeridianRing"
	mer_inst.mesh = meridian
	mer_inst.material_override = brass_mat
	mer_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mer_inst.rotation_degrees = Vector3(90.0, -28.0, 0.0)
	_armillary_root.add_child(mer_inst)

	var horizon := TorusMesh.new()
	horizon.inner_radius = GLOBE_RADIUS + 5.00
	horizon.outer_radius = GLOBE_RADIUS + 5.22
	horizon.rings = 72
	horizon.ring_segments = 10
	var hor_inst := MeshInstance3D.new()
	hor_inst.name = "ArmillaryHorizonRing"
	hor_inst.mesh = horizon
	hor_inst.material_override = bronze_mat
	hor_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hor_inst.rotation_degrees = Vector3(12.0, 0.0, -8.0)
	_armillary_root.add_child(hor_inst)


func _build_surface_beacons() -> void:
	var finial := CylinderMesh.new()
	finial.top_radius = 0.048
	finial.bottom_radius = 0.15
	finial.height = 0.34
	finial.radial_segments = 12
	var b_mat := StandardMaterial3D.new()
	b_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	b_mat.vertex_color_use_as_albedo = true

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = finial
	mm.instance_count = _era_ids.size()

	var tip_sphere := SphereMesh.new()
	tip_sphere.radius = 0.075
	tip_sphere.height = 0.15
	tip_sphere.radial_segments = 10
	tip_sphere.rings = 6
	var tip_mat := StandardMaterial3D.new()
	tip_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tip_mat.vertex_color_use_as_albedo = true

	var tip_mm := MultiMesh.new()
	tip_mm.transform_format = MultiMesh.TRANSFORM_3D
	tip_mm.use_colors = true
	tip_mm.mesh = tip_sphere
	tip_mm.instance_count = _era_ids.size()

	_beacon_base_xforms.clear()
	_beacon_tip_base_xforms.clear()
	for i in range(_era_ids.size()):
		var eid := _era_ids[i]
		var pos := GeographicLocator.get_region_vec3(eid, GLOBE_RADIUS + 0.44)
		var normal := pos.normalized()
		var basis := GeographicLocator.get_tangent_basis(normal)
		var bx := Transform3D(basis, pos)
		var tx := Transform3D(Basis.IDENTITY, normal * (GLOBE_RADIUS + 0.65))
		_beacon_base_xforms.append(bx)
		_beacon_tip_base_xforms.append(tx)
		mm.set_instance_transform(i, bx)
		tip_mm.set_instance_transform(i, tx)
		var sp := GeographicLocator.get_region_spec(eid)
		var col: Color = sp.get("accent", LialoTheme.TEXT_GOLD)
		if eid == "siberia":
			mm.set_instance_color(i, Color(0.56, 0.70, 0.82))
			tip_mm.set_instance_color(i, Color(0.76, 0.88, 0.96))
		elif eid == "agartha_secret":
			mm.set_instance_color(i, Color(0.60, 0.78, 0.84))
			tip_mm.set_instance_color(i, Color(0.74, 0.90, 0.94))
		else:
			mm.set_instance_color(i, col.lerp(Color(0.84, 0.66, 0.28), 0.35))
			tip_mm.set_instance_color(i, Color(1.0, 0.88, 0.44))

	_beacons_mm = MultiMeshInstance3D.new()
	_beacons_mm.name = "SurfaceBeacons"
	_beacons_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beacons_mm.multimesh = mm
	_beacons_mm.material_override = b_mat
	_world_root.add_child(_beacons_mm)

	_beacon_tips_mm = MultiMeshInstance3D.new()
	_beacon_tips_mm.name = "SurfaceBeaconTips"
	_beacon_tips_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beacon_tips_mm.multimesh = tip_mm
	_beacon_tips_mm.material_override = tip_mat
	_world_root.add_child(_beacon_tips_mm)
	_sync_expansion_beacon_visibility()


func _is_pin_allowed_visible(eid: String) -> bool:
	if eid == "agartha_secret":
		return _secret_agartha_revealed
	return GeographicLocator.is_region_visible_by_default(eid)


func is_secret_agartha_revealed() -> bool:
	return _secret_agartha_revealed


func set_secret_agartha_revealed(revealed: bool) -> void:
	_secret_agartha_revealed = revealed
	_sync_expansion_beacon_visibility()
	_sync_pin_positions()
	if is_instance_valid(_pins_canvas):
		_pins_canvas.queue_redraw()


func _sync_expansion_beacon_visibility() -> void:
	if not is_instance_valid(_beacons_mm) or _beacons_mm.multimesh == null:
		return
	if not is_instance_valid(_beacon_tips_mm) or _beacon_tips_mm.multimesh == null:
		return
	var mm := _beacons_mm.multimesh
	var tmm := _beacon_tips_mm.multimesh
	var hidden_xf := Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3.ZERO)
	for i in range(_era_ids.size()):
		if i >= _beacon_base_xforms.size() or i >= _beacon_tip_base_xforms.size():
			break
		var eid := _era_ids[i]
		var vis := _is_pin_allowed_visible(eid)
		if eid == "agartha_secret" and vis:
			mm.set_instance_transform(i, Transform3D(_beacon_base_xforms[i].basis.scaled(Vector3.ONE * 0.72), _beacon_base_xforms[i].origin))
			tmm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.65), _beacon_tip_base_xforms[i].origin))
		elif vis:
			mm.set_instance_transform(i, _beacon_base_xforms[i])
			tmm.set_instance_transform(i, _beacon_tip_base_xforms[i])
		else:
			mm.set_instance_transform(i, hidden_xf)
			tmm.set_instance_transform(i, hidden_xf)


func _create_procedural_moon_texture() -> ImageTexture:
	var w := 256
	var h := 128
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 19690720

	# Pre-generate maria basins (broad dark ash patches) & craters
	var maria: Array[Dictionary] = []
	for _m in range(14):
		maria.append({
			"u": rng.randf(),
			"v": rng.randf_range(0.18, 0.82),
			"r": rng.randf_range(0.06, 0.16),
			"d": rng.randf_range(0.14, 0.28),
		})
	var craters: Array[Dictionary] = []
	for _c in range(52):
		craters.append({
			"u": rng.randf(),
			"v": rng.randf_range(0.08, 0.92),
			"r": rng.randf_range(0.015, 0.065),
			"d": rng.randf_range(0.10, 0.30),
		})

	for y in range(h):
		var v := float(y) / float(h - 1)
		for x in range(w):
			var u := float(x) / float(w)
			var base := 0.78 + 0.05 * sin(u * TAU * 3.0 + v * PI * 2.0) * cos(v * PI * 5.0)
			# Subtle woodcut cross-hatching grain
			var hatch := 0.025 * sin((float(x) + float(y) * 0.7) * 0.95)
			base += hatch
			for m in maria:
				var du := minf(absf(u - float(m["u"])), 1.0 - absf(u - float(m["u"])))
				var dv := (v - float(m["v"])) * 1.15
				var dist := sqrt(du * du + dv * dv)
				var mr := float(m["r"])
				if dist < mr:
					var f := 1.0 - dist / mr
					base -= float(m["d"]) * f * f
			for c in craters:
				var du := minf(absf(u - float(c["u"])), 1.0 - absf(u - float(c["u"])))
				var dv := (v - float(c["v"])) * 1.35
				var dist := sqrt(du * du + dv * dv)
				var cr := float(c["r"])
				if dist < cr * 1.25:
					var rn := dist / cr
					if rn < 0.78:
						base -= float(c["d"]) * (1.0 - rn * rn * 0.65)
					elif rn < 1.18:
						var rim := 1.0 - absf(rn - 0.96) / 0.22
						base += float(c["d"]) * 0.42 * maxf(0.0, rim)
			var val := clampf(base, 0.18, 0.94)
			img.set_pixel(x, y, Color(val * 0.96, val * 0.95, val * 0.92, 1.0))
	return ImageTexture.create_from_image(img)


func _build_orbital_moon() -> void:
	_moon_root = Node3D.new()
	_moon_root.name = "OrbitalMoonRoot"
	_world_root.add_child(_moon_root)

	var sphere := SphereMesh.new()
	sphere.radius = MOON_RADIUS
	sphere.height = MOON_RADIUS * 2.0
	sphere.radial_segments = 48
	sphere.rings = 24

	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode unshaded, cull_back;

uniform sampler2D moon_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 sun_dir = vec3(0.8, 0.35, -0.4);
uniform float hover_boost = 0.0;

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 v = normalize(VIEW);
	vec3 w_n = normalize((INV_VIEW_MATRIX * vec4(n, 0.0)).xyz);
	vec3 s_d = normalize(sun_dir);
	vec3 tex_c = texture(moon_albedo, UV).rgb;
	// Directional monochrome silver-ash woodcut terminator matching globe key light
	float ndl = dot(w_n, s_d);
	float lit = smoothstep(-0.18, 0.55, ndl);
	float hatch = 0.90 + 0.10 * sin((FRAGCOORD.x + FRAGCOORD.y * 0.65) * 1.15);
	float shade = mix(0.11 * hatch, 1.02, lit);
	// Crisp woodcut silver-ash rim halo (no neon glow)
	float fres = pow(1.0 - max(dot(n, v), 0.0), 3.2);
	vec3 col = tex_c * shade;
	col += vec3(0.68, 0.72, 0.76) * fres * (0.16 + 0.24 * lit + 0.28 * hover_boost);
	col *= 1.0 + 0.12 * hover_boost;
	ALBEDO = clamp(col, vec3(0.0), vec3(1.0));
}
"""
	_moon_mat = ShaderMaterial.new()
	_moon_mat.shader = shader
	_moon_mat.set_shader_parameter("moon_albedo", _create_procedural_moon_texture())

	_moon_mesh_inst = MeshInstance3D.new()
	_moon_mesh_inst.name = "OrbitalMoonMesh"
	_moon_mesh_inst.mesh = sphere
	_moon_mesh_inst.material_override = _moon_mat
	_moon_mesh_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_moon_root.add_child(_moon_mesh_inst)

	# Anchor initial upper-right orbital position relative to default opening camera frame
	var def_dir := _geo_sphere_angles_to_vec3(rad_to_deg(0.55), rad_to_deg(0.45), 1.0).normalized()
	var def_right := Vector3.UP.cross(def_dir).normalized()
	var def_up := def_dir.cross(def_right).normalized()
	_moon_orbit_center_offset = def_right * 31.0 + def_up * 18.0 - def_dir * 14.0
	_moon_orbit_radius = _moon_orbit_center_offset.length()
	_moon_root.position = _moon_orbit_center_offset


func get_moon_node() -> Node3D:
	return _moon_root


func get_celestial_destination_info(id: String) -> Dictionary:
	var sp := GeographicLocator.get_celestial_destination_spec(id)
	if sp.is_empty():
		return {}
	var info := sp.duplicate(true)
	if id == "moon" and is_instance_valid(_moon_root):
		info["world_pos"] = _moon_root.global_position
		info["radius"] = MOON_RADIUS
		info["screen_pos"] = _moon_screen_pos
		info["on_screen"] = _moon_on_screen
		info["orbit_phase"] = _moon_orbit_phase
		info["hovered"] = _moon_hovered
		info["reduced_motion_frozen"] = UiMotion.is_reduced_motion()
	return info


func _screen_to_moon_hit(screen_pos: Vector2) -> bool:
	if not is_instance_valid(_moon_root) or _camera == null or _viewport == null or size.x <= 1.0 or size.y <= 1.0:
		return false
	var vis_size := _viewport.get_visible_rect().size
	var vp_size := vis_size if (vis_size.x > 1.0 and vis_size.y > 1.0) else (Vector2(_viewport.size) if (_viewport.size.x > 1 and _viewport.size.y > 1) else size)
	var vp_pos := Vector2(screen_pos.x * vp_size.x / size.x, screen_pos.y * vp_size.y / size.y)
	var ndc_x: float = (vp_pos.x / vp_size.x) * 2.0 - 1.0
	var ndc_y: float = 1.0 - (vp_pos.y / vp_size.y) * 2.0
	var half_h: float = tan(deg_to_rad(_camera.fov) * 0.5)
	var aspect: float = vp_size.x / maxf(1.0, vp_size.y)
	var local_dir := Vector3(ndc_x * half_h * aspect, ndc_y * half_h, -1.0).normalized()
	var ray_orig := _camera.global_position
	var ray_dir := (_camera.global_transform.basis * local_dir).normalized()
	var oc := ray_orig - _moon_root.global_position
	var b: float = oc.dot(ray_dir)
	var c: float = oc.dot(oc) - (MOON_RADIUS * 1.15) * (MOON_RADIUS * 1.15)
	var disc: float = b * b - c
	if disc < 0.0:
		return false
	var t: float = -b - sqrt(disc)
	return t > 0.0


static func _is_era_unlocked_for_globe(prof: Dictionary, era_id: String) -> bool:
	if LialoCatalog.is_dev_unlock_all_campaigns_enabled() and (era_id in LialoCatalog.ALL_PLAYABLE_ERAS):
		return true
	if not (era_id in LialoCatalog.DEMO_CAMPAIGN_ORDER):
		return false
	return LialoCatalog.is_demo_era_unlocked(prof, era_id)


func _sync_cloud_unlock_uniforms() -> void:
	if _clouds_mat == null:
		return
	var unlocked_map: Dictionary = {}
	for i in range(_era_ids.size()):
		var eid := _era_ids[i]
		var unlocked := _is_era_unlocked_for_globe(_prof, eid)
		unlocked_map[eid] = unlocked
		if i < 5:
			var val := 1.0 if unlocked else 0.0
			if _active_unlock_route_id != "":
				var sp := CampaignRouteNetwork.get_route_spec(_active_unlock_route_id)
				if String(sp.get("to", "")) == eid:
					val = smoothstep(0.05, 0.55, _unlock_anim_t)
			elif _capture_route_override != "":
				var sp_c := CampaignRouteNetwork.get_route_spec(_capture_route_override)
				if String(sp_c.get("to", "")) == eid:
					val = smoothstep(0.05, 0.55, _capture_route_t)
			_clouds_mat.set_shader_parameter("dest_unlock_%d" % i, val)
	if is_instance_valid(_surface_diorama):
		_surface_diorama.set_unlocked_regions(unlocked_map)


func _make_bridge_mat(tex_path: String, tint: Color, roughness: float, metallic: float = 0.04, emission_boost: float = 0.10) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	if tex_path != "":
		var tex := _acquire_tex(tex_path)
		if tex != null:
			mat.albedo_texture = tex
	mat.albedo_color = tint
	mat.roughness = roughness
	mat.metallic = metallic
	mat.vertex_color_use_as_albedo = true
	mat.emission_enabled = true
	mat.emission = tint * emission_boost
	mat.emission_energy_multiplier = 0.28
	return mat


func _resolve_bridge_mat(mesh_name: String, mats: Dictionary) -> Material:
	var n := mesh_name.to_lower()
	if n.contains("gold"):
		return mats["gold"] as Material
	if n.contains("wood") or n.contains("deck"):
		return mats["wood"] as Material
	if n.contains("marble"):
		return mats["marble"] as Material
	if n.contains("roof") or n.contains("terracotta"):
		return mats["roof"] as Material
	return mats["stone"] as Material


func _collect_bridge_meshes(node: Node, rel_xf: Transform3D, out: Array[Dictionary]) -> void:
	var xf := rel_xf
	if node is Node3D:
		xf = rel_xf * (node as Node3D).transform
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			out.append({"mesh": mi.mesh, "xf": xf, "name": mi.name})
	for ch in node.get_children():
		_collect_bridge_meshes(ch, xf, out)


func _load_bridge_kit(res_path: String, mats: Dictionary) -> Dictionary:
	var scene_root: Node3D = null
	if ResourceLoader.exists(res_path):
		var packed := ResourceLoader.load(res_path)
		if packed is PackedScene:
			scene_root = (packed as PackedScene).instantiate() as Node3D
	if scene_root == null:
		var abs_p := ProjectSettings.globalize_path(res_path)
		if FileAccess.file_exists(abs_p):
			var doc := GLTFDocument.new()
			var st := GLTFState.new()
			if doc.append_from_file(abs_p, st) == OK:
				scene_root = doc.generate_scene(st) as Node3D
	if scene_root == null:
		return {}

	var items: Array[Dictionary] = []
	for ch in scene_root.get_children():
		_collect_bridge_meshes(ch, Transform3D.IDENTITY, items)
	if items.is_empty() and scene_root is MeshInstance3D:
		_collect_bridge_meshes(scene_root, Transform3D.IDENTITY, items)
	if items.is_empty():
		scene_root.free()
		return {}

	var combined := ArrayMesh.new()
	var total_aabb := AABB()
	for i in range(items.size()):
		var item := items[i]
		var m := item["mesh"] as Mesh
		var m_xf: Transform3D = item["xf"] as Transform3D
		var box := m_xf * m.get_aabb()
		total_aabb = box if i == 0 else total_aabb.merge(box)
		var mat := _resolve_bridge_mat(str(item["name"]), mats)
		for s_idx in range(m.get_surface_count()):
			var surf_arr := m.surface_get_arrays(s_idx)
			var st := SurfaceTool.new()
			st.create_from_arrays(surf_arr)
			st.set_material(mat)
			st.commit(combined)
	scene_root.free()
	return {"mesh": combined, "aabb": total_aabb}


func _build_bridge_route_assets() -> void:
	_bridge_root = Node3D.new()
	_bridge_root.name = "ChronologyBridgeRoutes3D"
	_world_root.add_child(_bridge_root)

	var gold_mat := _make_bridge_mat("", Color(0.95, 0.78, 0.30), 0.32, 0.80, 0.25)
	var b_mats := {
		"stone": _make_bridge_mat(BRIDGE_ROCK_TEX_PATH, Color(0.88, 0.84, 0.78), 0.86, 0.04, 0.10),
		"wood": _make_bridge_mat(BRIDGE_WOOD_TEX_PATH, Color(0.68, 0.50, 0.34), 0.88, 0.02, 0.08),
		"marble": _make_bridge_mat("", Color(0.95, 0.90, 0.82), 0.68, 0.04, 0.14),
		"roof": _make_bridge_mat(BRIDGE_TERRACOTTA_TEX_PATH, Color(0.88, 0.52, 0.36), 0.82, 0.04, 0.12),
		"gold": gold_mat,
	}

	_bridge_arch_info = _load_bridge_kit(BRIDGE_ARCH_GLB_PATH, b_mats)
	_bridge_pier_info = _load_bridge_kit(BRIDGE_PIER_GLB_PATH, b_mats)

	var arch_mm := MultiMesh.new()
	arch_mm.transform_format = MultiMesh.TRANSFORM_3D
	arch_mm.use_colors = true
	if not _bridge_arch_info.is_empty():
		arch_mm.mesh = _bridge_arch_info["mesh"] as Mesh
	_bridge_arches_mm = MultiMeshInstance3D.new()
	_bridge_arches_mm.name = "CampaignBridgeArchesMM"
	_bridge_arches_mm.multimesh = arch_mm
	_bridge_arches_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bridge_root.add_child(_bridge_arches_mm)

	var pier_mm := MultiMesh.new()
	pier_mm.transform_format = MultiMesh.TRANSFORM_3D
	pier_mm.use_colors = true
	if not _bridge_pier_info.is_empty():
		pier_mm.mesh = _bridge_pier_info["mesh"] as Mesh
	_bridge_piers_mm = MultiMeshInstance3D.new()
	_bridge_piers_mm.name = "CampaignBridgePiersMM"
	_bridge_piers_mm.multimesh = pier_mm
	_bridge_piers_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bridge_root.add_child(_bridge_piers_mm)


func _rebuild_chronology_arcs() -> void:
	_bridge_arch_count = 0
	_bridge_pier_count = 0
	if _bridge_arches_mm == null or _bridge_piers_mm == null:
		return
	var selected_eid := get_selected_era_id()
	_network_state = CampaignRouteNetwork.evaluate_network(_prof, selected_eid)
	_sync_cloud_unlock_uniforms()

	var routes: Array = _network_state.get("routes", [])
	var arch_xforms: Array[Transform3D] = []
	var arch_cols: Array[Color] = []
	var pier_xforms: Array[Transform3D] = []
	var pier_cols: Array[Color] = []

	var arch_aabb: AABB = _bridge_arch_info.get("aabb", AABB(Vector3(-0.3, -0.5, -0.5), Vector3(0.6, 1.0, 1.0))) as AABB
	var pier_aabb: AABB = _bridge_pier_info.get("aabb", AABB(Vector3(-0.4, -0.5, -0.4), Vector3(0.8, 1.4, 0.8))) as AABB
	var raw_arch_len := maxf(0.1, arch_aabb.size.z)
	var raw_arch_w := maxf(0.1, arch_aabb.size.x)
	var raw_arch_h := maxf(0.1, arch_aabb.size.y)
	var raw_pier_h := maxf(0.1, pier_aabb.size.y)

	var marker_pos := Vector3.ZERO
	var marker_visible := false

	for r_v in routes:
		var rinfo: Dictionary = r_v as Dictionary
		var rid := String(rinfo.get("id", ""))
		var r_state := int(rinfo.get("state", CampaignRouteNetwork.RouteState.LOCKED))
		if r_state == CampaignRouteNetwork.RouteState.LOCKED:
			continue

		var build_progress := 1.0
		var is_animating_this := false
		if _capture_route_override == rid:
			build_progress = clampf(_capture_route_t, 0.02, 1.0)
			is_animating_this = true
		elif _active_unlock_route_id == rid:
			build_progress = clampf(smoothstep(0.06, 0.96, _unlock_anim_t), 0.0, 1.0)
			is_animating_this = true
		elif rid in _unlock_anim_queue:
			build_progress = 0.0

		if build_progress <= 0.005:
			continue

		# Sample full geographic route first so span spacing stays stable throughout the 10s build
		var probe_pts := CampaignRouteNetwork.sample_route_points(rid, 1.0, GLOBE_RADIUS + 0.16, 0.18, 28)
		if probe_pts.size() < 2:
			continue
		var total_arc_len := 0.0
		for pi in range(probe_pts.size() - 1):
			total_arc_len += probe_pts[pi].distance_to(probe_pts[pi + 1])
		var span_count := clampi(int(round(total_arc_len / 0.40)), 14, 72)
		var pts := CampaignRouteNetwork.sample_route_points(rid, 1.0, GLOBE_RADIUS + 0.16, 0.18, span_count)
		if pts.size() < 2:
			continue

		var num_spans := pts.size() - 1
		var win_w := maxf(0.08, 2.8 / float(maxi(1, num_spans)))
		var front_pos := Vector3.ZERO
		var has_front := false

		for st in range(num_spans):
			var seg_t := 1.0
			if is_animating_this:
				var seg_start := lerpf(0.0, maxf(0.02, 1.0 - win_w), float(st) / maxf(1.0, float(num_spans - 1)))
				seg_t = clampf((build_progress - seg_start) / win_w, 0.0, 1.0)
			if seg_t <= 0.002:
				continue

			var ease_t := seg_t * seg_t * (3.0 - 2.0 * seg_t)
			var p0 := pts[st]
			var p1 := pts[st + 1]
			var seg_vec := p1 - p0
			var seg_len := seg_vec.length()
			if seg_len < 1e-4:
				continue

			var p_mid := (p0 + p1) * 0.5
			var up := p_mid.normalized()
			var fwd := (seg_vec - up * seg_vec.dot(up))
			if fwd.length_squared() < 1e-6:
				fwd = GeographicLocator.get_tangent_basis(up).x
			else:
				fwd = fwd.normalized()
			var right := up.cross(fwd).normalized()  # Det([right, up, fwd]) == +1
			var base_b := Basis(right, up, fwd).orthonormalized()

			var target_w := 0.24 if r_state == CampaignRouteNetwork.RouteState.COMPLETED else 0.21
			var target_h := 0.28
			var target_l := seg_len * 1.10
			var rise_offset := -0.26 * (1.0 - ease_t)
			var sx := (target_w / raw_arch_w)
			var sy := (target_h / raw_arch_h) * lerpf(0.12, 1.0, ease_t)
			var sz := (target_l / raw_arch_len)

			var span_col := Color(1.0, 0.96, 0.88) if r_state == CampaignRouteNetwork.RouteState.COMPLETED else Color(0.94, 0.90, 0.84)
			if seg_t < 0.96:
				span_col = Color(1.28, 1.08, 0.64)
				front_pos = p_mid + up * 0.34
				has_front = true
			elif is_animating_this and not has_front:
				front_pos = p1 + p1.normalized() * 0.34

			arch_xforms.append(Transform3D(base_b.scaled_local(Vector3(sx, sy, sz)), p_mid + up * rise_offset))
			arch_cols.append(span_col)

			# Place bastion pier towers at endpoints & every 3rd span, rising slightly ahead of the deck
			if st == 0 or st == num_spans - 1 or (st % 3 == 0):
				var pier_pos := p0 if st < num_spans - 1 else p1
				var p_up := pier_pos.normalized()
				var p_basis := GeographicLocator.get_tangent_basis(p_up)
				var pier_ease := clampf(seg_t * 1.45, 0.0, 1.0)
				pier_ease = pier_ease * pier_ease * (3.0 - 2.0 * pier_ease)
				var p_scale := (0.38 / raw_pier_h) * lerpf(0.20, 1.0, pier_ease)
				var p_xz := (0.38 / raw_pier_h)
				var p_col := Color(1.25, 1.04, 0.60) if pier_ease < 0.95 else Color(0.98, 0.94, 0.86)
				pier_xforms.append(Transform3D(p_basis.scaled_local(Vector3(p_xz, p_scale, p_xz)), pier_pos - p_up * (0.28 * (1.0 - pier_ease))))
				pier_cols.append(p_col)

		if is_animating_this and (has_front or front_pos.length_squared() > 0.1):
			marker_pos = front_pos
			marker_visible = true

	var a_mm := _bridge_arches_mm.multimesh
	a_mm.instance_count = arch_xforms.size()
	for i in range(arch_xforms.size()):
		a_mm.set_instance_transform(i, arch_xforms[i])
		a_mm.set_instance_color(i, arch_cols[i])
	_bridge_arch_count = arch_xforms.size()

	var p_mm := _bridge_piers_mm.multimesh
	p_mm.instance_count = pier_xforms.size()
	for i in range(pier_xforms.size()):
		p_mm.set_instance_transform(i, pier_xforms[i])
		p_mm.set_instance_color(i, pier_cols[i])
	_bridge_pier_count = pier_xforms.size()

	if is_instance_valid(_travel_marker_inst):
		_travel_marker_inst.visible = marker_visible
		if marker_visible:
			_travel_marker_inst.position = marker_pos


func get_bridge_telemetry() -> Dictionary:
	return {
		"arch_count": _bridge_arch_count,
		"pier_count": _bridge_pier_count,
		"unlock_duration_sec": _unlock_anim_duration,
	}


func _build_hud() -> void:
	_pins_canvas = Control.new()
	_pins_canvas.name = "GlobePinsCanvas"
	_pins_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pins_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pins_canvas.draw.connect(_draw_pins_canvas)
	add_child(_pins_canvas)

	for i in range(_era_ids.size()):
		var cap_i := i
		var eid := _era_ids[i]
		var btn := Button.new()
		btn.name = "AtlasEraPin_%s" % eid
		btn.flat = true
		btn.focus_mode = Control.FOCUS_ALL
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
		btn.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
		btn.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
		btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		btn.mouse_entered.connect(func() -> void:
			if _entering_era_id != "":
				return
			var ga := get_node_or_null("/root/GameAudio")
			if ga != null and ga.has_method("play_sfx"):
				ga.call("play_sfx", "res://assets/audio/sfx_globe_hover", -7.5, 1.0, "UI")
			_hovered_idx = cap_i
			_dossier_hide_timer = 0.0
			_focus_era(cap_i, false, false)
			_reveal_dossier_panel()
		)
		btn.mouse_exited.connect(func() -> void:
			if _hovered_idx == cap_i:
				_hovered_idx = -1
			_dossier_hide_timer = 0.22
		)
		btn.focus_entered.connect(func() -> void:
			if _entering_era_id != "":
				return
			_keyboard_dossier_active = true
			_dossier_hide_timer = 0.0
			_focus_era(cap_i, false, false)
			_reveal_dossier_panel()
		)
		btn.focus_exited.connect(func() -> void:
			call_deferred("_sync_hover_dossier_visibility")
		)
		btn.pressed.connect(func() -> void:
			if _entering_era_id != "":
				return
			_clicked_era_idx = cap_i
			var ga := get_node_or_null("/root/GameAudio")
			if ga != null and ga.has_method("play_sfx"):
				ga.call("play_sfx", "res://assets/audio/sfx_globe_marker_select", -4.5, 1.0, "UI")
			_idle_rot_pause = 2.5
			_focus_era(cap_i, true, false)
			var clicked_eid: String = _era_ids[cap_i]
			var is_playable := bool(GeographicLocator.get_region_spec(clicked_eid).get("playable", true))
			if is_playable and _is_era_unlocked_for_globe(_prof, clicked_eid):
				_try_enter_selected_era()
		)
		add_child(btn)
		_era_btns.append(btn)

	# Top Bar (minimalist: tiny top-left Lobby button only)
	var top_bar := HBoxContainer.new()
	top_bar.anchor_left = 0.0
	top_bar.anchor_right = 1.0
	top_bar.anchor_top = 0.0
	top_bar.anchor_bottom = 0.0
	top_bar.offset_left = 12.0
	top_bar.offset_top = 10.0
	top_bar.offset_right = -12.0
	top_bar.offset_bottom = 42.0
	top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_theme_constant_override("separation", 8)
	add_child(top_bar)

	_lobby_btn = Button.new()
	_lobby_btn.name = "GlobeCompactLobbyBtn"
	_lobby_btn.text = "‹"
	_lobby_btn.tooltip_text = "Lobby"
	_lobby_btn.focus_mode = Control.FOCUS_NONE
	_lobby_btn.anchor_left = 0.0
	_lobby_btn.anchor_right = 0.0
	_lobby_btn.anchor_top = 0.0
	_lobby_btn.anchor_bottom = 0.0
	_lobby_btn.offset_left = 14.0
	_lobby_btn.offset_top = 14.0
	_lobby_btn.offset_right = 60.0
	_lobby_btn.offset_bottom = 60.0
	_lobby_btn.add_theme_font_size_override("font_size", 24)
	_lobby_btn.add_theme_color_override("font_color", LialoTheme.TEXT_IVORY)
	var glb_sb := LialoTheme.make_panel_style(LialoTheme.BG_SLATE, LialoTheme.BORDER_PEWTER, 1, 23, 0, 0)
	var glb_hv := glb_sb.duplicate() as StyleBoxFlat
	glb_hv.bg_color = LialoTheme.BG_SLATE_ELEV
	glb_hv.border_color = LialoTheme.BORDER_SILVER
	_lobby_btn.add_theme_stylebox_override("normal", glb_sb)
	_lobby_btn.add_theme_stylebox_override("hover", glb_hv)
	_lobby_btn.add_theme_stylebox_override("pressed", glb_hv)
	_lobby_btn.pressed.connect(func() -> void: back_to_lobby_requested.emit())
	add_child(_lobby_btn)
	UiMotion.attach_hover_lift(_lobby_btn)

	var show_dev_pill := OS.has_feature("editor") or ("--show-build-id" in OS.get_cmdline_args()) or ("--show-build-id" in OS.get_cmdline_user_args())
	if LialoCatalog.is_dev_unlock_all_campaigns_enabled() and show_dev_pill:
		var dev_pill := PanelContainer.new()
		dev_pill.name = "DevUnlockBadge"
		dev_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dev_pill.anchor_left = 0.5
		dev_pill.anchor_right = 0.5
		dev_pill.anchor_top = 0.0
		dev_pill.anchor_bottom = 0.0
		dev_pill.offset_left = -138.0
		dev_pill.offset_right = 138.0
		dev_pill.offset_top = 14.0
		dev_pill.offset_bottom = 42.0
		dev_pill.add_theme_stylebox_override("panel", LialoTheme.make_dev_badge_style(LialoTheme.SUIT_LEAF))
		var dev_lbl := Label.new()
		dev_lbl.text = "DEV: ALL CAMPAIGNS UNLOCKED"
		dev_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		dev_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		LialoTheme.apply_label(dev_lbl, 11, LialoTheme.TEXT_DEV_GREEN, true, 0)
		dev_pill.add_child(dev_lbl)
		add_child(dev_pill)

	var title_box := PanelContainer.new()
	title_box.visible = false
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.add_theme_stylebox_override("panel", LialoTheme.make_panel_style(LialoTheme.BG_SLATE, LialoTheme.BORDER_PEWTER, 1, LialoTheme.RADIUS_PANEL, 14, 6))
	title_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_child(title_box)

	_top_title_lbl = Label.new()
	_top_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_top_title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	LialoTheme.apply_label(_top_title_lbl, 20, LialoTheme.TEXT_IVORY, true, 2)
	title_box.add_child(_top_title_lbl)

	var pill := PanelContainer.new()
	pill.visible = false
	pill.add_theme_stylebox_override("panel", LialoTheme.make_panel_style(LialoTheme.BG_SLATE, LialoTheme.BORDER_PEWTER, 1, LialoTheme.RADIUS_PANEL, 14, 6))
	top_bar.add_child(pill)
	_gold_seals_lbl = Label.new()
	_gold_seals_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_gold_seals_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	LialoTheme.apply_label(_gold_seals_lbl, 14, LialoTheme.TEXT_IVORY, true, 1)
	pill.add_child(_gold_seals_lbl)

	_deck_btn = Button.new()
	_deck_btn.name = "GlobeCompactDeckBtn"
	_deck_btn.text = ""
	_deck_btn.tooltip_text = "Deck"
	_deck_btn.focus_mode = Control.FOCUS_NONE
	_deck_btn.anchor_left = 1.0
	_deck_btn.anchor_right = 1.0
	_deck_btn.anchor_top = 0.0
	_deck_btn.anchor_bottom = 0.0
	_deck_btn.offset_left = -60.0
	_deck_btn.offset_top = 14.0
	_deck_btn.offset_right = -14.0
	_deck_btn.offset_bottom = 60.0
	var gdk_ic := LialoIcons.make_icon_rect("cards", 20, LialoTheme.TEXT_IVORY)
	gdk_ic.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	gdk_ic.offset_left = -10; gdk_ic.offset_top = -10
	gdk_ic.offset_right = 10; gdk_ic.offset_bottom = 10
	gdk_ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_deck_btn.add_child(gdk_ic)
	var gdk_sb := LialoTheme.make_panel_style(LialoTheme.BG_SLATE, LialoTheme.BORDER_PEWTER, 1, 23, 0, 0)
	var gdk_hv := gdk_sb.duplicate() as StyleBoxFlat
	gdk_hv.bg_color = LialoTheme.BG_SLATE_ELEV
	gdk_hv.border_color = LialoTheme.BORDER_SILVER
	_deck_btn.add_theme_stylebox_override("normal", gdk_sb)
	_deck_btn.add_theme_stylebox_override("hover", gdk_hv)
	_deck_btn.add_theme_stylebox_override("pressed", gdk_hv)
	_deck_btn.pressed.connect(func() -> void: deck_requested.emit())
	add_child(_deck_btn)
	UiMotion.attach_hover_lift(_deck_btn)

	_shop_btn = Button.new()
	_shop_btn.visible = false
	_shop_btn.custom_minimum_size = Vector2(96, 42)
	LialoTheme.apply_button(_shop_btn, LialoTheme.BORDER_PEWTER, true, 14, LialoTheme.RADIUS_BUTTON)
	_shop_btn.pressed.connect(func() -> void: shop_requested.emit())
	top_bar.add_child(_shop_btn)
	UiMotion.attach_hover_lift(_shop_btn)

	_codex_btn = Button.new()
	_codex_btn.visible = false
	_codex_btn.custom_minimum_size = Vector2(104, 42)
	LialoTheme.apply_button(_codex_btn, LialoTheme.BORDER_PEWTER, true, 14, LialoTheme.RADIUS_BUTTON)
	_codex_btn.pressed.connect(func() -> void: codex_requested.emit())
	top_bar.add_child(_codex_btn)
	UiMotion.attach_hover_lift(_codex_btn)

	# Compact Elevated Era Dossier
	_dossier_panel = PanelContainer.new()
	_dossier_panel.name = "AtlasEraDossier"
	_dossier_panel.anchor_left = 0.5
	_dossier_panel.anchor_right = 0.5
	_dossier_panel.anchor_top = 1.0
	_dossier_panel.anchor_bottom = 1.0
	_dossier_panel.offset_left = -270.0
	_dossier_panel.offset_right = 270.0
	_dossier_panel.offset_top = -126.0
	_dossier_panel.offset_bottom = -40.0
	_dossier_panel.custom_minimum_size = Vector2(540, 86)
	_dossier_panel.visible = false
	_dossier_panel.add_theme_stylebox_override("panel", LialoTheme.make_panel_style(LialoTheme.BG_SLATE, LialoTheme.BORDER_PEWTER, 1, LialoTheme.RADIUS_PANEL, 16, 10))
	_dossier_panel.mouse_entered.connect(func() -> void:
		_dossier_hide_timer = 0.0
	)
	_dossier_panel.mouse_exited.connect(func() -> void:
		_dossier_hide_timer = 0.18
	)
	add_child(_dossier_panel)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 14)
	_dossier_panel.add_child(hb)

	var info_vb := VBoxContainer.new()
	info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	info_vb.add_theme_constant_override("separation", 2)
	hb.add_child(info_vb)

	var hdr_hb := HBoxContainer.new()
	hdr_hb.add_theme_constant_override("separation", 10)
	info_vb.add_child(hdr_hb)

	_dossier_act_lbl = Label.new()
	LialoTheme.apply_label(_dossier_act_lbl, 12, LialoTheme.SUIT_BELL, true, 1)
	hdr_hb.add_child(_dossier_act_lbl)

	_dossier_progress_lbl = Label.new()
	LialoTheme.apply_label(_dossier_progress_lbl, 12, LialoTheme.SUIT_LEAF.lightened(0.20), true, 1)
	hdr_hb.add_child(_dossier_progress_lbl)

	_dossier_title_lbl = Label.new()
	LialoTheme.apply_label(_dossier_title_lbl, 19, LialoTheme.TEXT_IVORY, true, 2)
	info_vb.add_child(_dossier_title_lbl)

	_dossier_desc_lbl = Label.new()
	_dossier_desc_lbl.visible = false
	info_vb.add_child(_dossier_desc_lbl)

	var cta_vb := VBoxContainer.new()
	cta_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_child(cta_vb)

	_enter_era_btn = Button.new()
	_enter_era_btn.custom_minimum_size = Vector2(162, 46)
	LialoTheme.apply_button(_enter_era_btn, LialoTheme.BORDER_SILVER, true, 15, LialoTheme.RADIUS_BUTTON)
	_enter_era_btn.pressed.connect(_try_enter_selected_era)
	_enter_era_btn.visible = false  # markers are the direct entry point (no ENTER ERA confirmation)
	cta_vb.add_child(_enter_era_btn)
	UiMotion.attach_hover_lift(_enter_era_btn)

	_bloom_rect = ColorRect.new()
	_bloom_rect.name = "EraEntryBloom"
	_bloom_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bloom_rect.color = Color(0.95, 0.82, 0.45, 0.0)
	_bloom_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bloom_rect.visible = false
	add_child(_bloom_rect)

	_country_badge_panel = PanelContainer.new()
	_country_badge_panel.name = "CountrySelectionBadge"
	_country_badge_panel.visible = false
	_country_badge_panel.offset_left = 22.0
	_country_badge_panel.offset_top = 74.0
	_country_badge_panel.offset_right = 430.0
	_country_badge_panel.offset_bottom = 112.0
	_country_badge_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_country_badge_panel.add_theme_stylebox_override("panel", LialoTheme.make_panel_style(LialoTheme.BG_SLATE, LialoTheme.BORDER_PEWTER, 1, LialoTheme.RADIUS_BUTTON, 12, 6))
	add_child(_country_badge_panel)

	_country_badge_lbl = Label.new()
	_country_badge_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	LialoTheme.apply_label(_country_badge_lbl, 12, LialoTheme.TEXT_IVORY, true, 1)
	_country_badge_lbl.text = "LOD 1 (Global) • Click a nation to inspect"
	_country_badge_panel.add_child(_country_badge_lbl)


func is_prewarmed() -> bool:
	return _gpu_prewarmed


func get_route_network_state() -> Dictionary:
	return _network_state.duplicate(true)


func get_lod_telemetry() -> Dictionary:
	if is_instance_valid(_lod_streamer):
		return _lod_streamer.get_telemetry()
	return {}


func get_diorama_telemetry() -> Dictionary:
	if is_instance_valid(_surface_diorama):
		return _surface_diorama.get_diorama_telemetry()
	return {}


func get_selected_country() -> Dictionary:
	return _selected_country.duplicate(true)


static func _geo_stylize(geo_lat: float, geo_lon: float) -> Vector2:
	return GeographicLocator.stylize_lat_lon(geo_lat, geo_lon)


static func _geo_unstylize(w_lat: float, w_lon: float) -> Vector2:
	return GeographicLocator.unstylize_lat_lon(w_lat, w_lon)


static func _geo_sphere_angles_to_vec3(w_lat: float, w_lon: float, radius: float = 1.0) -> Vector3:
	return GeographicLocator.sphere_angles_to_vec3(w_lat, w_lon, radius)


static func _geo_angular_dist_deg(a: Vector2, b: Vector2) -> float:
	var lat1 := deg_to_rad(clampf(a.x, -90.0, 90.0))
	var lat2 := deg_to_rad(clampf(b.x, -90.0, 90.0))
	var dlon := deg_to_rad(b.y - a.y)
	var cos_ang := clampf(sin(lat1) * sin(lat2) + cos(lat1) * cos(lat2) * cos(dlon), -1.0, 1.0)
	return rad_to_deg(acos(cos_ang))


func set_camera_orbit_immediate(lat_deg: float, lon_deg: float, dist: float) -> void:
	var w_ll := _geo_stylize(lat_deg, lon_deg)
	_cam_pitch_target = clampf(deg_to_rad(w_ll.x), -1.48, 1.48)
	_cam_yaw_target = deg_to_rad(w_ll.y)
	_cam_dist_target = clampf(dist, CAM_DIST_MIN, CAM_DIST_MAX)
	_cam_pitch = _cam_pitch_target
	_cam_yaw = _cam_yaw_target
	_cam_dist = _cam_dist_target
	_update_camera_transform()
	if is_instance_valid(_lod_streamer):
		var pred_lat: float = float(_selected_country.get("centroid_lat", lat_deg)) if not _selected_country.is_empty() else lat_deg
		var pred_lon: float = float(_selected_country.get("centroid_lon", lon_deg)) if not _selected_country.is_empty() else lon_deg
		_lod_streamer.update_lod(_cam_dist, lat_deg, lon_deg, pred_lat, pred_lon)
	if is_instance_valid(_surface_diorama) and _surface_diorama.has_method("update_zoom_detail"):
		_surface_diorama.update_zoom_detail(_cam_dist)
	_refresh_country_badge()
	_sync_pin_positions()
	if is_instance_valid(_pins_canvas):
		_pins_canvas.queue_redraw()


func select_country_by_iso(iso_a3: String, zoom_dist: float = 38.5) -> bool:
	if not is_instance_valid(_lod_streamer):
		return false
	var c_data: Dictionary = _lod_streamer.get_country_by_iso(iso_a3)
	if c_data.is_empty():
		return false
	select_country_dict(c_data, true, zoom_dist)
	return true


func select_country_dict(country_data: Dictionary, zoom_on_select: bool = true, zoom_dist: float = 38.5) -> void:
	if country_data.is_empty():
		return
	_selected_country = country_data.duplicate(true)
	var cid: int = int(_selected_country.get("id", 0))
	if is_instance_valid(_lod_streamer):
		_lod_streamer.set_selected_country_id(cid)

	var c_lat: float = float(_selected_country.get("centroid_lat", 0.0))
	var c_lon: float = float(_selected_country.get("centroid_lon", 0.0))
	var era_id: String = str(_selected_country.get("era_id", "")).strip_edges()
	var era_idx: int = _era_ids.find(era_id) if era_id != "" else -1
	if era_idx >= 0:
		_focus_era(era_idx, true)

	var w_c := _geo_stylize(c_lat, c_lon)
	_cam_pitch_target = clampf(deg_to_rad(w_c.x), -1.48, 1.48)
	_cam_yaw_target = deg_to_rad(w_c.y)
	if zoom_on_select:
		_cam_dist_target = clampf(zoom_dist, CAM_DIST_MIN, CAM_DIST_MAX)
	_idle_rot_pause = 2.5
	if UiMotion.is_reduced_motion():
		_cam_pitch = _cam_pitch_target
		_cam_yaw = _cam_yaw_target
		_cam_dist = _cam_dist_target
		_update_camera_transform()

	if era_id == "prehistoric_placeholder" and is_instance_valid(_dossier_title_lbl):
		_dossier_act_lbl.text = LialoI18n.tr_text("PROLOGUE • PREHISTORIC STEPPE", "PROLOG • PRAVĚKÁ STEP", _lang)
		_dossier_title_lbl.text = "%s (%s)" % [str(_selected_country.get("name", "Ukraine")), str(_selected_country.get("iso_a3", "UKR"))]
		_dossier_progress_lbl.text = LialoI18n.tr_text("COMING IN FUTURE ACT", "V PŘÍŠTÍ KAPITOLE", _lang)
		_dossier_progress_lbl.add_theme_color_override("font_color", Color(0.92, 0.78, 0.48))
		_enter_era_btn.disabled = true
		_enter_era_btn.text = LialoI18n.tr_text("SOON", "JIŽ BRZY", _lang)

	_refresh_country_badge()
	country_selected.emit(_selected_country.duplicate(true))


func is_unlock_animation_playing() -> bool:
	return _active_unlock_route_id != "" or not _unlock_anim_queue.is_empty()


func get_unlock_anim_progress() -> float:
	return _unlock_anim_t


func set_unlock_anim_override_for_capture(route_id: String, t: float) -> void:
	_capture_route_override = route_id
	_capture_route_t = clampf(t, 0.0, 1.0)
	_rebuild_chronology_arcs()


func prewarm_globe(prof: Dictionary, lang: String = "en", preferred_era_idx: int = -1) -> void:
	_prof = prof
	_lang = lang
	_secret_agartha_revealed = bool(_prof.get("secret_agartha_revealed", false))
	_sync_expansion_beacon_visibility()
	if preferred_era_idx >= 0:
		_selected_idx = clampi(preferred_era_idx, 0, _era_ids.size() - 1)
	else:
		_selected_idx = 0
		var ec: Dictionary = _prof.get("era_cleared", {}) if _prof.get("era_cleared", {}) is Dictionary else {}
		for i in range(_era_ids.size()):
			var eid := _era_ids[i]
			var is_playable := bool(GeographicLocator.get_region_spec(eid).get("playable", true))
			if is_playable and _is_era_unlocked_for_globe(_prof, eid) and not bool(ec.get(eid, false)):
				_selected_idx = i
				break
	for i in range(_era_focus_blend.size()):
		_era_focus_blend[i] = 1.0 if i == _selected_idx else 0.0
	_rebuild_chronology_arcs()
	_refresh_labels()
	_focus_era(_selected_idx, false)
	_travel_cam_override = false
	_update_camera_transform()
	_cam_yaw = _cam_yaw_target
	_cam_pitch = _cam_pitch_target
	_cam_dist = _cam_dist_target
	_update_camera_transform()
	visible = false
	if DisplayServer.get_name() != "headless" and is_instance_valid(_viewport):
		if is_instance_valid(_viewport_container):
			_viewport_container.stretch = true
		_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	_gpu_prewarmed = true


func open_atlas(prof: Dictionary, lang: String = "en", preferred_era_idx: int = -1) -> void:
	_prof = prof
	_lang = lang
	_secret_agartha_revealed = bool(_prof.get("secret_agartha_revealed", false))
	_sync_expansion_beacon_visibility()
	_entering_era_id = ""
	_entry_bloom_alpha = 0.0
	_travel_cam_override = false
	_capture_route_override = ""
	_unlock_anim_queue.clear()
	_active_unlock_route_id = ""
	_unlock_anim_t = 1.0
	_pin_reveal_pulse.clear()

	if _entry_tween != null and _entry_tween.is_valid():
		_entry_tween.kill()
	if is_instance_valid(_bloom_rect):
		_bloom_rect.visible = false

	if preferred_era_idx >= 0:
		_selected_idx = clampi(preferred_era_idx, 0, _era_ids.size() - 1)
	else:
		_selected_idx = 0
		var ec: Dictionary = _prof.get("era_cleared", {}) if _prof.get("era_cleared", {}) is Dictionary else {}
		for i in range(_era_ids.size()):
			var eid := _era_ids[i]
			var is_playable := bool(GeographicLocator.get_region_spec(eid).get("playable", true))
			if is_playable and _is_era_unlocked_for_globe(_prof, eid) and not bool(ec.get(eid, false)):
				_selected_idx = i
				break

	for i in range(_era_focus_blend.size()):
		_era_focus_blend[i] = 1.0 if i == _selected_idx else 0.0

	_network_state = CampaignRouteNetwork.evaluate_network(_prof, get_selected_era_id())
	var newly: Array = _network_state.get("newly_unlocked_routes", [])
	# Save isolation & instant QA access: in dev-unlock mode, do not enqueue 10s cloud-parting
	# animations or mutate revealed_routes in the player's persistent save file.
	if not newly.is_empty() and not LialoCatalog.is_dev_unlock_all_campaigns_enabled():
		if UiMotion.is_reduced_motion() or DisplayServer.get_name() == "headless":
			# Snap cleanly and persist immediately so revealed routes never replay
			var changed := false
			for rid_v in newly:
				if CampaignRouteNetwork.mark_route_revealed(_prof, String(rid_v)):
					changed = true
			if changed:
				LialoCatalog.save_profile(_prof)
		else:
			for rid_v in newly:
				_unlock_anim_queue.append(String(rid_v))
			_begin_next_route_unlock_anim()

	_rebuild_chronology_arcs()
	_refresh_labels()
	_focus_era(_selected_idx, false)
	_travel_cam_override = false
	_update_camera_transform()
	if is_instance_valid(_viewport):
		if is_instance_valid(_viewport_container):
			_viewport_container.stretch = false
		_viewport.size = Vector2i(maxi(320, int(size.x)), maxi(240, int(size.y)))
		if is_instance_valid(_viewport_container):
			_viewport_container.stretch = true
		_viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	visible = true
	_clicked_era_idx = -1
	if is_instance_valid(_dossier_panel):
		_dossier_panel.visible = false
		_dossier_hide_timer = 0.0
		_keyboard_dossier_active = false
	_sync_pin_positions()
	if is_instance_valid(_pins_canvas):
		_pins_canvas.queue_redraw()


func _begin_next_route_unlock_anim() -> void:
	if _unlock_anim_queue.is_empty():
		_active_unlock_route_id = ""
		_unlock_anim_t = 1.0
		if is_instance_valid(_travel_marker_inst):
			_travel_marker_inst.visible = false
		return
	_active_unlock_route_id = String(_unlock_anim_queue.pop_front())
	_unlock_anim_t = 0.0
	var sp := CampaignRouteNetwork.get_route_spec(_active_unlock_route_id)
	var to_eid := String(sp.get("to", ""))
	if to_eid != "":
		var idx := _era_ids.find(to_eid)
		if idx >= 0:
			_focus_era(idx, false)


func close_atlas() -> void:
	visible = false
	_dragging = false
	_clicked_era_idx = -1
	_travel_cam_override = false
	_active_unlock_route_id = ""
	_unlock_anim_queue.clear()
	if is_instance_valid(_viewport):
		_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
		if is_instance_valid(_viewport_container):
			_viewport_container.stretch = false
		_viewport.size = Vector2i(2, 2)


func select_era(era_id: String) -> void:
	var idx := _era_ids.find(era_id)
	if idx >= 0:
		_focus_era(idx, false)


func get_selected_era_id() -> String:
	if _selected_idx >= 0 and _selected_idx < _era_ids.size():
		return _era_ids[_selected_idx]
	return "antika"


func get_globe_radius() -> float:
	return GLOBE_RADIUS


func get_space_environment() -> GlobeSpaceEnvironment:
	return _space_env


func orbit_scroll_step(steps: float) -> void:
	_idle_rot_pause = 2.5
	_cam_yaw_target += deg_to_rad(steps * ORBIT_SCROLL_STEP_DEG)
	if UiMotion.is_reduced_motion():
		_cam_yaw = _cam_yaw_target
		_update_camera_transform()


func zoom_scroll_step(steps: float) -> void:
	_idle_rot_pause = 2.5
	var alt_span := maxf(1.5, _cam_dist_target - GLOBE_RADIUS)
	var step_dist := clampf(alt_span * 0.16, 0.85, 3.6)
	var next_dist := clampf(_cam_dist_target + steps * step_dist, CAM_DIST_MIN, CAM_DIST_MAX)
	if steps < 0.0 and next_dist < 48.0:
		var cur_w_lat := rad_to_deg(_cam_pitch_target)
		var cur_w_lon := wrapf(rad_to_deg(_cam_yaw_target), -180.0, 180.0)
		var cur_geo := _geo_unstylize(cur_w_lat, cur_w_lon)
		var min_hub_dist_deg := 999.0
		var nearest_unlocked_geo := Vector2(26.8, 30.8)
		var nearest_unlocked_dist := 999.0
		for hub in RICH_POPULATED_HUBS:
			var h_ll := Vector2(float(hub["lat"]), float(hub["lon"]))
			var d_deg := _geo_angular_dist_deg(cur_geo, h_ll)
			var hub_eid := str(hub.get("era_id", ""))
			var is_hub_unlocked := (hub_eid == "") or _is_era_unlocked_for_globe(_prof, hub_eid)
			if is_hub_unlocked and d_deg < min_hub_dist_deg:
				min_hub_dist_deg = d_deg
			if is_hub_unlocked and d_deg < nearest_unlocked_dist:
				nearest_unlocked_dist = d_deg
				nearest_unlocked_geo = h_ll
		if min_hub_dist_deg > 18.0:
			var steer_w := clampf(absf(steps) * 0.12, 0.08, 0.22)
			var target_w := _geo_stylize(nearest_unlocked_geo.x, nearest_unlocked_geo.y)
			var target_pitch := clampf(deg_to_rad(target_w.x), -1.48, 1.48)
			var target_yaw := deg_to_rad(target_w.y)
			# Auto-steering toward hubs removed: the globe stays where the player left it.
			next_dist = maxf(next_dist, EMPTY_ZONE_MIN_DIST)
	_cam_dist_target = next_dist
	if UiMotion.is_reduced_motion():
		_cam_dist = _cam_dist_target
		_cam_yaw = _cam_yaw_target
		_cam_pitch = _cam_pitch_target
		_update_camera_transform()


func get_camera_lon_deg() -> float:
	return rad_to_deg(_cam_yaw_target)


func get_destination_world_pos(era_id: String) -> Vector3:
	return GeographicLocator.get_region_vec3(era_id, GLOBE_RADIUS)


func get_camera_3d() -> Camera3D:
	return _camera


func get_camera_pose() -> Dictionary:
	if _camera != null:
		return {
			"pos": _camera.global_position,
			"look_target": _travel_look_target if _travel_cam_override else _cam_look_target,
		}
	return {"pos": Vector3(0.0, 7.5, CAM_DIST_DEFAULT), "look_target": Vector3.ZERO}


func set_travel_camera_override(active: bool, cam_pos: Vector3 = Vector3.ZERO, look_target: Vector3 = Vector3.ZERO) -> void:
	_travel_cam_override = active
	_travel_cam_pos = cam_pos
	_travel_look_target = look_target
	if is_instance_valid(_dossier_panel):
		_dossier_panel.visible = false
		_dossier_hide_timer = 0.0
		_keyboard_dossier_active = false if active else (_hovered_idx >= 0)
	_update_camera_transform()


func _reveal_dossier_panel() -> void:
	# Bottom-center dossier intentionally suppressed; hover text animates beside the pin button itself.
	if is_instance_valid(_dossier_panel):
		_dossier_panel.visible = false


func _sync_hover_dossier_visibility() -> void:
	if is_instance_valid(_dossier_panel):
		_dossier_panel.visible = false


func apply_shadow_quality(sq: int) -> void:
	if is_instance_valid(_sun_light):
		_sun_light.shadow_enabled = (sq >= 1)
	if is_instance_valid(_viewport):
		_viewport.msaa_3d = SubViewport.MSAA_2X if sq >= 2 else SubViewport.MSAA_DISABLED


func _refresh_labels() -> void:
	_lobby_btn.text = "‹"
	_lobby_btn.tooltip_text = LialoI18n.tr_text("Lobby", "Menu", _lang)
	_top_title_lbl.text = LialoI18n.tr_text("CHRONICLE OF THE FIVE SEALS — WORLD GLOBE", "KRONIKA PĚTI PEČETÍ — SVĚTOVÝ GLÓBUS", _lang)
	_deck_btn.text = ""
	_deck_btn.tooltip_text = LialoI18n.tr_text("Deck", "Balíček", _lang)
	_shop_btn.text = LialoI18n.tr_text("SHOP", "OBCHOD", _lang)
	_codex_btn.text = LialoI18n.tr_text("CODEX", "KODEX", _lang)
	var total_done := 0
	var seals := 0
	var ec: Dictionary = _prof.get("era_cleared", {}) if _prof.get("era_cleared", {}) is Dictionary else {}
	for eid in _era_ids:
		total_done += CampaignEncounterAtlas.get_era_completion_count(_prof, eid)
		if bool(ec.get(eid, false)):
			seals += 1
	var gold := int(_prof.get("gold", 0))
	_gold_seals_lbl.text = LialoI18n.tr_text("%d Fl  •  %d/5 Seals  •  %d/50", "%d Fl  •  %d/5 Pečetí  •  %d/50", _lang) % [gold, seals, total_done]


func _focus_era(idx: int, emit_sig: bool, recenter: bool = true) -> void:
	if _era_ids.is_empty():
		return
	_selected_idx = clampi(idx, 0, _era_ids.size() - 1)
	var eid := _era_ids[_selected_idx]
	var sp := GeographicLocator.get_region_spec(eid)

	var lat := float(sp.get("lat", 26.8))
	var lon := float(sp.get("lon", 30.8))
	var w_ll := _geo_stylize(lat, lon)
	if recenter:
		_cam_yaw_target = deg_to_rad(w_ll.y)
		_cam_pitch_target = clampf(deg_to_rad(w_ll.x), -1.48, 1.48)
		_cam_dist_target = CAM_DIST_DEFAULT
		if UiMotion.is_reduced_motion():
			_cam_yaw = _cam_yaw_target
			_cam_pitch = _cam_pitch_target
			_cam_dist = _cam_dist_target
			_update_camera_transform()

	if _earth_mat != null:
		var u := fposmod((w_ll.y + 180.0) / 360.0, 1.0)
		var v := clampf((90.0 - w_ll.x) / 180.0, 0.001, 0.999)
		_earth_mat.set_shader_parameter("highlight_uv", Vector2(u, v))
		_earth_mat.set_shader_parameter("highlight_strength", 1.0)

	var unlocked := _is_era_unlocked_for_globe(_prof, eid)
	var ec: Dictionary = _prof.get("era_cleared", {}) if _prof.get("era_cleared", {}) is Dictionary else {}
	var cleared := bool(ec.get(eid, false))
	var done_cnt := CampaignEncounterAtlas.get_era_completion_count(_prof, eid)
	var tot_enc := maxi(1, CampaignEncounterAtlas.get_era_encounters(eid).size())
	var visited_arr: Array = _prof.get("visited_eras", ["antika"]) if _prof.get("visited_eras", []) is Array else ["antika"]
	var visited := (eid in visited_arr)

	var is_playable := bool(sp.get("playable", true))
	var status_tag := str(sp.get("status", ""))
	if eid == "siberia":
		_dossier_act_lbl.text = LialoI18n.tr_text("EXPANSION • %s", "ROZŠÍŘENÍ • %s", _lang) % LialoI18n.tr_text("Coming Soon", "Připravuje se", _lang)
		_dossier_title_lbl.text = LialoI18n.tr_text("Siberia", "Sibiř", _lang)
		_dossier_progress_lbl.text = LialoI18n.tr_text("COMING SOON", "PŘIPRAVUJE SE", _lang)
		_dossier_progress_lbl.add_theme_color_override("font_color", Color(0.66, 0.78, 0.88))
	elif eid == "agartha_secret":
		_dossier_act_lbl.text = LialoI18n.tr_text("SECRET • ???", "TAJEMSTVÍ • ???", _lang)
		_dossier_title_lbl.text = LialoI18n.tr_field(sp, "title_en", "title_cs", _lang)
		_dossier_progress_lbl.text = LialoI18n.tr_text("HIDDEN", "SKRYTO", _lang)
		_dossier_progress_lbl.add_theme_color_override("font_color", Color(0.70, 0.86, 0.90))
	else:
		_dossier_act_lbl.text = LialoI18n.tr_text("ACT %s • %s", "AKT %s • %s", _lang) % [str(sp.get("act", "I")), str(sp.get("year", ""))]
		_dossier_title_lbl.text = LialoI18n.tr_field(sp, "title_en", "title_cs", _lang)
		if cleared:
			_dossier_progress_lbl.text = "★ %d/%d • %s" % [tot_enc, tot_enc, LialoI18n.tr_text("COMPLETED", "DOKONČENO", _lang)]
			_dossier_progress_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.34))
		elif unlocked:
			var tag := LialoI18n.tr_text("VISITED", "NAVŠTÍVENO", _lang) if visited else LialoI18n.tr_text("AVAILABLE", "DOSTUPNÉ", _lang)
			_dossier_progress_lbl.text = "● %d/%d • %s" % [done_cnt, tot_enc, tag]
			_dossier_progress_lbl.add_theme_color_override("font_color", Color(0.56, 0.92, 0.68))
		elif status_tag == "coming_soon" or not is_playable:
			_dossier_progress_lbl.text = LialoI18n.tr_text("COMING SOON", "PŘIPRAVUJE SE", _lang)
			_dossier_progress_lbl.add_theme_color_override("font_color", Color(0.72, 0.78, 0.84))
		else:
			_dossier_progress_lbl.text = LialoI18n.tr_text("SEALED", "ZAPEČETĚNO", _lang)
			_dossier_progress_lbl.add_theme_color_override("font_color", Color(0.90, 0.56, 0.44))

	_enter_era_btn.disabled = (not unlocked) or (not is_playable)
	_enter_era_btn.text = LialoI18n.tr_text("ENTER ERA ›", "VSTOUPIT DO ÉRY ›", _lang) if (unlocked and is_playable) else LialoI18n.tr_text("SEALED", "ZAMČENO", _lang)

	if emit_sig:
		era_selected.emit(eid)
		if is_instance_valid(_dossier_panel):
			UiMotion.pulse_callout(_dossier_panel, Color(1.06, 1.03, 0.95), 1.015)
	_sync_pin_positions()
	if is_instance_valid(_pins_canvas):
		_pins_canvas.queue_redraw()


func _try_enter_selected_era() -> void:
	if _entering_era_id != "" or _travel_cam_override or _era_ids.is_empty():
		return
	var eid := _era_ids[_selected_idx]
	var is_playable := bool(GeographicLocator.get_region_spec(eid).get("playable", true))
	if not is_playable or not _is_era_unlocked_for_globe(_prof, eid):
		return
	era_enter_requested.emit(eid)


func _process(delta: float) -> void:
	if not visible:
		return
	var mscale := UiMotion.motion_scale()
	_anim_t += delta * mscale

	# Step route construction & cloud-parting unlock animation
	if _active_unlock_route_id != "":
		_unlock_anim_t = clampf(_unlock_anim_t + (delta / maxf(0.1, _unlock_anim_duration)), 0.0, 1.0)
		var sp := CampaignRouteNetwork.get_route_spec(_active_unlock_route_id)
		var to_eid := String(sp.get("to", ""))
		if to_eid != "" and _unlock_anim_t >= 0.72:
			_pin_reveal_pulse[to_eid] = clampf((_unlock_anim_t - 0.72) / 0.28, 0.0, 1.0)
		_rebuild_chronology_arcs()
		if _unlock_anim_t >= 1.0:
			var finished_rid := _active_unlock_route_id
			if not LialoCatalog.is_dev_unlock_all_campaigns_enabled() and CampaignRouteNetwork.mark_route_revealed(_prof, finished_rid):
				LialoCatalog.save_profile(_prof)
			route_unlock_animation_completed.emit(finished_rid)
			_begin_next_route_unlock_anim()
			_rebuild_chronology_arcs()

	for k_v in _pin_reveal_pulse.keys():
		var pv := float(_pin_reveal_pulse[k_v])
		if _active_unlock_route_id == "" and pv > 0.0:
			_pin_reveal_pulse[k_v] = maxf(0.0, pv - delta * 1.4)

	if _dossier_hide_timer > 0.0:
		_dossier_hide_timer = maxf(0.0, _dossier_hide_timer - delta)
		if _dossier_hide_timer <= 0.0:
			_sync_hover_dossier_visibility()

	if _idle_rot_pause > 0.0:
		_idle_rot_pause = maxf(0.0, _idle_rot_pause - delta)

	if UiMotion.is_reduced_motion():
		_cam_yaw = _cam_yaw_target
		_cam_pitch = _cam_pitch_target
		_cam_dist = _cam_dist_target
		for i in range(_era_focus_blend.size()):
			_era_focus_blend[i] = 1.0 if (i == _selected_idx or i == _hovered_idx) else 0.0
			if i < _era_hover_anim.size():
				_era_hover_anim[i] = 1.0 if i == _hovered_idx else 0.0
	else:
		var dt_g := minf(delta, 0.05)
		if not _dragging and not _travel_cam_override and _entering_era_id == "" and _hovered_idx < 0 and not _keyboard_dossier_active and _idle_rot_pause <= 0.0:
			var orbit_step := dt_g * 0.028
			_cam_yaw_target = wrapf(_cam_yaw_target + orbit_step, -PI, PI)
			_cam_yaw = wrapf(_cam_yaw + orbit_step, -PI, PI)
		var dist_t_damp := clampf((_cam_dist - CAM_DIST_MIN) / maxf(1.0, CAM_DIST_MAX - CAM_DIST_MIN), 0.0, 1.0)
		var damp_spd := lerpf(5.6, 4.0, dist_t_damp)
		var alpha_y := 1.0 - exp(-damp_spd * dt_g)
		var alpha_d := 1.0 - exp(-5.2 * dt_g)
		var yaw_diff := wrapf(_cam_yaw_target - _cam_yaw, -PI, PI)
		_cam_yaw = wrapf(_cam_yaw + yaw_diff * alpha_y, -PI, PI)
		_cam_pitch = lerpf(_cam_pitch, _cam_pitch_target, alpha_y)
		_cam_dist = lerpf(_cam_dist, _cam_dist_target, alpha_d)
		var alpha_f := 1.0 - exp(-8.5 * dt_g)
		var alpha_h := 1.0 - exp(-11.5 * dt_g)
		for i in range(_era_focus_blend.size()):
			var target_b := 1.0 if (i == _selected_idx or i == _hovered_idx) else 0.0
			_era_focus_blend[i] = lerpf(_era_focus_blend[i], target_b, alpha_f)
			if i < _era_hover_anim.size():
				var target_h := 1.0 if i == _hovered_idx else 0.0
				_era_hover_anim[i] = lerpf(_era_hover_anim[i], target_h, alpha_h)

	if _earth_mat != null:
		var norm_alt := maxf(0.3, (_cam_dist - GLOBE_RADIUS) / (GLOBE_RADIUS / 5.4))
		_earth_mat.set_shader_parameter("cam_altitude", norm_alt)
		if _clouds_mat != null:
			_clouds_mat.set_shader_parameter("cam_altitude", norm_alt)
		if _ocean_mat != null:
			_ocean_mat.set_shader_parameter("cam_altitude", norm_alt)
	if is_instance_valid(_lod_streamer):
		var focus_w_lat: float = rad_to_deg(_cam_pitch)
		var focus_w_lon: float = wrapf(rad_to_deg(_cam_yaw), -180.0, 180.0)
		var focus_geo: Vector2 = _geo_unstylize(focus_w_lat, focus_w_lon)
		var focus_lat: float = focus_geo.x
		var focus_lon: float = focus_geo.y
		var pred_lat: float = focus_lat
		var pred_lon: float = focus_lon
		if not _selected_country.is_empty():
			pred_lat = float(_selected_country.get("centroid_lat", focus_lat))
			pred_lon = float(_selected_country.get("centroid_lon", focus_lon))
		elif not _era_ids.is_empty():
			var sp_pred := GeographicLocator.get_region_spec(_era_ids[_selected_idx])
			pred_lat = float(sp_pred.get("lat", focus_lat))
			pred_lon = float(sp_pred.get("lon", focus_lon))
		_lod_streamer.update_lod(_cam_dist, focus_lat, focus_lon, pred_lat, pred_lon)
		_refresh_country_badge()
	if is_instance_valid(_bloom_rect) and _bloom_rect.visible:
		_bloom_rect.color.a = _entry_bloom_alpha

	if not _travel_cam_override and Input.get_connected_joypads().size() > 0:
		var jx := Input.get_joy_axis(0, JOY_AXIS_RIGHT_X)
		var jy := Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)
		if absf(jx) > 0.18:
			_cam_yaw_target -= jx * delta * 1.4
		if absf(jy) > 0.18:
			_cam_pitch_target = clampf(_cam_pitch_target - jy * delta * 1.1, -1.48, 1.48)

	_update_camera_transform()
	if is_instance_valid(_moon_root):
		if not UiMotion.is_reduced_motion():
			_moon_orbit_phase = wrapf(_moon_orbit_phase + delta * MOON_ORBIT_SPEED, -TAU, TAU)
			if is_instance_valid(_moon_mesh_inst):
				_moon_mesh_inst.rotation.y = wrapf(_moon_mesh_inst.rotation.y + delta * MOON_SPIN_SPEED, -TAU, TAU)
		var q_orb := Quaternion(Vector3(0.18, 1.0, 0.08).normalized(), _moon_orbit_phase)
		_moon_root.position = q_orb * _moon_orbit_center_offset
		if _moon_click_pulse > 0.0:
			_moon_click_pulse = maxf(0.0, _moon_click_pulse - delta * 2.2)
		if _moon_mat != null:
			var sun_m := GeographicLocator.sphere_angles_to_vec3(22.0, 118.0, 1.0).normalized()
			_moon_mat.set_shader_parameter("sun_dir", sun_m)
			_moon_mat.set_shader_parameter("hover_boost", 1.0 if _moon_hovered else _moon_click_pulse)
	if _ocean_mat != null:
		_ocean_mat.set_shader_parameter("time_sec", _anim_t)
	if is_instance_valid(_surface_diorama):
		if _surface_diorama.has_method("update_zoom_detail"):
			_surface_diorama.update_zoom_detail(_cam_dist)
		_surface_diorama.step(delta)
	_sync_pin_positions()
	if is_instance_valid(_pins_canvas):
		_pins_canvas.queue_redraw()


func _update_camera_transform() -> void:
	if _camera == null:
		return
	if _travel_cam_override:
		_cam_look_target = _travel_look_target
		_camera.fov = 46.0
		_camera.look_at_from_position(_travel_cam_pos, _travel_look_target, Vector3.UP)
	else:
		var dist_t_fov := clampf((_cam_dist - CAM_DIST_MIN) / maxf(1.0, CAM_DIST_MAX - CAM_DIST_MIN), 0.0, 1.0)
		var fov_blend := smoothstep(0.15, 1.0, dist_t_fov)
		_camera.fov = lerpf(45.5, 42.5, fov_blend)
		var lat_deg := rad_to_deg(_cam_pitch)
		var lon_deg := rad_to_deg(_cam_yaw)
		var focus_dir := _geo_sphere_angles_to_vec3(lat_deg, lon_deg, 1.0).normalized()
		# Restrained orbital overview with zero sideways camera tilt
		_cam_look_target = Vector3.ZERO
		_camera.look_at_from_position(focus_dir * _cam_dist, Vector3.ZERO, Vector3.UP)
	# Fixed world-space Sun direction (decoupled from camera; ~96 deg east of Europe/Egypt for dramatic side-lit day/twilight)
	var sun_world_dir := GeographicLocator.sphere_angles_to_vec3(22.0, 118.0, 1.0).normalized()
	if is_instance_valid(_sun_light):
		_sun_light.look_at_from_position(sun_world_dir * 120.0, Vector3.ZERO, Vector3.UP)
	if _earth_mat != null:
		_earth_mat.set_shader_parameter("sun_dir", sun_world_dir)
	if _ocean_mat != null:
		_ocean_mat.set_shader_parameter("sun_dir", sun_world_dir)
	if _atmos_mat != null:
		_atmos_mat.set_shader_parameter("sun_dir", sun_world_dir)
	if _clouds_mat != null:
		_clouds_mat.set_shader_parameter("sun_dir", sun_world_dir)
	if is_instance_valid(_space_env):
		_space_env.step(get_process_delta_time(), _anim_t, sun_world_dir, sun_world_dir)
	if is_instance_valid(_surface_diorama) and _surface_diorama.has_method("update_atmosphere"):
		var norm_alt_d := maxf(0.3, (_cam_dist - GLOBE_RADIUS) / (GLOBE_RADIUS / 5.4))
		_surface_diorama.update_atmosphere(_anim_t, sun_world_dir, norm_alt_d)


func _sync_pin_positions() -> void:
	if _camera == null or _viewport == null:
		return
	var vp_sz := Vector2(_viewport.size)
	if vp_sz.x < 100.0 or vp_sz.y < 100.0:
		vp_sz = size
	if vp_sz.x < 100.0 or vp_sz.y < 100.0:
		return
	var ctrl_sz := size if (size.x >= 100.0 and size.y >= 100.0) else vp_sz
	var scale_xy := ctrl_sz / vp_sz
	var cam_pos := _camera.global_position

	for i in range(_era_ids.size()):
		var eid := _era_ids[i]
		var btn := _era_btns[i]
		if not _is_pin_allowed_visible(eid):
			_era_pin_visible[i] = false
			_era_pin_alpha[i] = 0.0
			_era_pin_label_offset[i] = Vector2.ZERO
			btn.visible = false
			continue
		var world_p := GeographicLocator.get_region_vec3(eid, GLOBE_RADIUS + 0.65)
		var pin_normal := world_p.normalized()
		var cam_to_pin := (world_p - cam_pos).normalized()
		var horizon_dot := cam_to_pin.dot(pin_normal)
		if _camera.is_position_behind(world_p) or horizon_dot > 0.04:
			_era_pin_visible[i] = false
			_era_pin_alpha[i] = 0.0
			_era_pin_label_offset[i] = Vector2.ZERO
			btn.visible = false
			continue
		var alpha := clampf(remap(horizon_dot, 0.04, -0.22, 0.0, 1.0), 0.0, 1.0)
		var screen_pt := _camera.unproject_position(world_p) * scale_xy
		_era_pin_visible[i] = true
		_era_pin_alpha[i] = alpha
		_era_pin_screen[i] = screen_pt
		_era_pin_label_offset[i] = Vector2.ZERO
		btn.visible = true
		btn.position = screen_pt - Vector2(46.0, 32.0)
		btn.size = Vector2(92.0, 64.0)
		btn.modulate.a = alpha

	if is_instance_valid(_moon_root):
		var m_pos := _moon_root.global_position
		if _camera.is_position_behind(m_pos):
			_moon_on_screen = false
		else:
			_moon_screen_pos = _camera.unproject_position(m_pos) * scale_xy
			_moon_on_screen = (_moon_screen_pos.x >= -40.0 and _moon_screen_pos.x <= ctrl_sz.x + 40.0 and _moon_screen_pos.y >= -40.0 and _moon_screen_pos.y <= ctrl_sz.y + 40.0)
	else:
		_moon_on_screen = false

	_resolve_pin_label_overlaps(ctrl_sz)


func _resolve_pin_label_overlaps(ctrl_sz: Vector2) -> void:
	var vis_indices: Array[int] = []
	for i in range(_era_ids.size()):
		if _era_pin_visible[i] and _era_pin_alpha[i] > 0.05:
			vis_indices.append(i)
	if vis_indices.size() < 2:
		return

	vis_indices.sort_custom(func(a: int, b: int) -> bool:
		return _era_pin_screen[a].y < _era_pin_screen[b].y
	)

	var placed_medallions: Dictionary = {}
	for i in vis_indices:
		var m_pt := _era_pin_screen[i]
		placed_medallions[i] = Rect2(m_pt - Vector2(36.0, 36.0), Vector2(72.0, 72.0))

	var placed_rects: Array[Rect2] = []
	var top_safe := 86.0
	var bot_safe := maxf(240.0, ctrl_sz.y - 148.0)

	for idx_pos in range(vis_indices.size()):
		var i := vis_indices[idx_pos]
		var pt := _era_pin_screen[i]
		var eid := _era_ids[i]
		var candidates: Array[Vector2]
		if eid == "stredovek":
			candidates = [
				Vector2(118.0, -56.0),
				Vector2(0.0, -92.0),
				Vector2(138.0, 0.0),
				Vector2.ZERO,
				Vector2(-118.0, -56.0),
				Vector2(124.0, 52.0),
				Vector2(0.0, 88.0),
				Vector2(-124.0, 52.0),
			]
		elif eid == "rim":
			candidates = [
				Vector2(-124.0, 52.0),
				Vector2(-138.0, 0.0),
				Vector2(-118.0, -56.0),
				Vector2(0.0, 88.0),
				Vector2.ZERO,
				Vector2(124.0, 52.0),
				Vector2(118.0, -56.0),
				Vector2(0.0, -92.0),
			]
		elif eid == "antika":
			candidates = [
				Vector2(124.0, 52.0),
				Vector2(138.0, 0.0),
				Vector2(0.0, 88.0),
				Vector2(118.0, -56.0),
				Vector2.ZERO,
				Vector2(-124.0, 52.0),
				Vector2(-118.0, -56.0),
				Vector2(0.0, -92.0),
			]
		else:
			candidates = [
				Vector2.ZERO,
				Vector2(118.0, -56.0),
				Vector2(-118.0, -56.0),
				Vector2(124.0, 52.0),
				Vector2(-124.0, 52.0),
				Vector2(0.0, -92.0),
				Vector2(0.0, 88.0),
				Vector2(138.0, 0.0),
				Vector2(-138.0, 0.0),
			]

		var best_off := candidates[0]
		var best_rect := Rect2()
		var best_score := INF
		for c_idx in range(candidates.size()):
			var cand := candidates[c_idx]
			var r_rect: Rect2
			if cand == Vector2.ZERO:
				r_rect = Rect2(pt + Vector2(-95.0, -44.0), Vector2(190.0, 96.0))
			else:
				r_rect = Rect2(pt + cand + Vector2(-95.0, -24.0), Vector2(190.0, 48.0))

			var score := float(c_idx) * 0.01
			if r_rect.position.y < top_safe:
				score += (top_safe - r_rect.position.y) * 50.0 + 1000.0
			if r_rect.end.y > bot_safe:
				score += (r_rect.end.y - bot_safe) * 50.0 + 1000.0
			if r_rect.position.x < 12.0:
				score += (12.0 - r_rect.position.x) * 50.0 + 1000.0
			if r_rect.end.x > ctrl_sz.x - 12.0:
				score += (r_rect.end.x - (ctrl_sz.x - 12.0)) * 50.0 + 1000.0

			for pr in placed_rects:
				if r_rect.intersects(pr):
					var inter := r_rect.intersection(pr)
					score += inter.size.x * inter.size.y + 500.0

			for j in vis_indices:
				if j == i and cand == Vector2.ZERO:
					continue
				var med_r: Rect2 = placed_medallions[j]
				if r_rect.intersects(med_r):
					var inter_m := r_rect.intersection(med_r)
					score += inter_m.size.x * inter_m.size.y + 800.0

			if score < best_score:
				best_score = score
				best_off = cand
				best_rect = r_rect
			if score < 0.5:
				break

		placed_rects.append(best_rect)
		_era_pin_label_offset[i] = best_off


func _refresh_country_badge() -> void:
	if not is_instance_valid(_country_badge_lbl):
		return
	var tel: Dictionary = _lod_streamer.get_telemetry() if is_instance_valid(_lod_streamer) else {}
	var lod_lvl: int = int(tel.get("active_lod", 1))
	var tile_id: String = str(tel.get("active_tile_id", ""))
	var lod_tag: String = "LOD 3 Local" if lod_lvl == 3 else ("LOD 2 Regional" if lod_lvl == 2 else "LOD 1 Global")
	if tile_id != "":
		lod_tag += " [%s]" % tile_id
	var c_dict: Dictionary = _selected_country if not _selected_country.is_empty() else _hovered_country
	var new_txt: String = lod_tag
	if not c_dict.is_empty():
		var c_name: String = str(c_dict.get("name", ""))
		var c_iso: String = str(c_dict.get("iso_a3", ""))
		var c_lat: float = float(c_dict.get("centroid_lat", 0.0))
		var c_lon: float = float(c_dict.get("centroid_lon", 0.0))
		var prefix: String = "" if not _selected_country.is_empty() else "Hover: "
		new_txt = "%s%s (%s) • %.1f°, %.1f° • %s" % [prefix, c_name, c_iso, c_lat, c_lon, lod_tag]
	else:
		new_txt = "%s • %s" % [lod_tag, LialoI18n.tr_text("Click any nation", "Klikněte na stát", _lang)]
	if new_txt != _last_badge_text:
		_last_badge_text = new_txt
		_country_badge_lbl.text = new_txt


func _screen_to_globe_lat_lon(screen_pos: Vector2) -> Dictionary:
	if _camera == null or _viewport == null or size.x <= 1.0 or size.y <= 1.0:
		return {}
	var vis_size := _viewport.get_visible_rect().size
	var vp_size := vis_size if (vis_size.x > 1.0 and vis_size.y > 1.0) else (Vector2(_viewport.size) if (_viewport.size.x > 1 and _viewport.size.y > 1) else size)
	var vp_pos := Vector2(screen_pos.x * vp_size.x / size.x, screen_pos.y * vp_size.y / size.y)
	var ndc_x: float = (vp_pos.x / vp_size.x) * 2.0 - 1.0
	var ndc_y: float = 1.0 - (vp_pos.y / vp_size.y) * 2.0
	var half_h: float = tan(deg_to_rad(_camera.fov) * 0.5)
	var aspect: float = vp_size.x / maxf(1.0, vp_size.y)
	var local_dir := Vector3(ndc_x * half_h * aspect, ndc_y * half_h, -1.0).normalized()
	var ray_orig := _camera.global_position
	var ray_dir := (_camera.global_transform.basis * local_dir).normalized()
	var b: float = ray_orig.dot(ray_dir)
	var c: float = ray_orig.dot(ray_orig) - GLOBE_RADIUS * GLOBE_RADIUS
	var disc: float = b * b - c
	if disc < 0.0:
		return {}
	var t: float = -b - sqrt(disc)
	if t <= 0.0:
		return {}
	var hit_world: Vector3 = ray_orig + ray_dir * t
	var ll: Vector2 = GeographicLocator.vec3_to_lat_lon(hit_world)
	return {"lat": ll.x, "lon": ll.y, "hit": hit_world}


func set_suspended(suspended: bool) -> void:
	if is_instance_valid(_viewport):
		_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED if suspended else SubViewport.UPDATE_WHEN_VISIBLE
	set_process(not suspended)


func _is_covered_by_external_modal() -> bool:
	var vp := get_viewport()
	if vp == null:
		return false
	var hovered := vp.gui_get_hovered_control()
	return hovered != null and hovered != self and not is_ancestor_of(hovered)


func _gui_input(event: InputEvent) -> void:
	if not visible or _travel_cam_override or _is_covered_by_external_modal():
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_idle_rot_pause = 2.5
				_dragging = true
				_press_pos = mb.position
				_press_moved = false
				if _keyboard_dossier_active:
					_keyboard_dossier_active = false
					_sync_hover_dossier_visibility()
			else:
				_dragging = false
				if not _press_moved and mb.position.distance_to(_press_pos) <= 6.0:
					if _screen_to_moon_hit(mb.position):
						_moon_click_pulse = 1.0
						var ga_m := get_node_or_null("/root/GameAudio")
						if ga_m != null and ga_m.has_method("play_sfx"):
							ga_m.call("play_sfx", "res://assets/audio/sfx_globe_marker_select", -6.0, 0.92, "UI")
						celestial_destination_selected.emit("moon")
						if is_instance_valid(_pins_canvas):
							_pins_canvas.queue_redraw()
						accept_event()
						return
				if not _press_moved and mb.position.distance_to(_press_pos) <= 6.0 and is_instance_valid(_lod_streamer):
					var hit_c: Dictionary = _screen_to_globe_lat_lon(mb.position)
					if not hit_c.is_empty():
						var click_ll := Vector2(float(hit_c["lat"]), float(hit_c["lon"]))
						var hit_country: Dictionary = _lod_streamer.lookup_country_at_lat_lon(click_ll.x, click_ll.y)
						_selected_country = hit_country
						var nearest_idx := -1
						var nearest_eid := ""
						var nearest_dist := 999.0
						for ei in range(_era_ids.size()):
							var cand_eid := _era_ids[ei]
							var cand_sp := GeographicLocator.get_region_spec(cand_eid)
							if not bool(cand_sp.get("playable", true)) or not _is_era_unlocked_for_globe(_prof, cand_eid):
								continue
							var cand_ll := Vector2(float(cand_sp.get("lat", 0.0)), float(cand_sp.get("lon", 0.0)))
							var d_deg := _geo_angular_dist_deg(click_ll, cand_ll)
							if d_deg < nearest_dist:
								nearest_dist = d_deg
								nearest_idx = ei
								nearest_eid = cand_eid
						if nearest_idx >= 0 and nearest_dist <= 20.0:
							_pin_reveal_pulse[nearest_eid] = 1.0
							_focus_era(nearest_idx, true, false)
							_keyboard_dossier_active = true
							_sync_hover_dossier_visibility()
							if is_instance_valid(_pins_canvas):
								_pins_canvas.queue_redraw()
						_refresh_country_badge()
			accept_event()
		elif mb.button_index == MOUSE_BUTTON_RIGHT:
			_dragging = mb.pressed
			accept_event()
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			if mb.shift_pressed:
				orbit_scroll_step(-1.0)
			else:
				zoom_scroll_step(-1.0)
			accept_event()
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			if mb.shift_pressed:
				orbit_scroll_step(1.0)
			else:
				zoom_scroll_step(1.0)
			accept_event()
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_RIGHT:
			orbit_scroll_step(1.0)
			accept_event()
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_LEFT:
			orbit_scroll_step(-1.0)
			accept_event()
	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if _dragging:
			if mm.position.distance_to(_press_pos) > 6.0:
				_press_moved = true
			var alt_ratio := clampf((_cam_dist - GLOBE_RADIUS) / maxf(0.5, CAM_DIST_DEFAULT - GLOBE_RADIUS), 0.24, 1.15)
			_cam_yaw_target -= mm.relative.x * 0.0021 * alt_ratio
			_cam_pitch_target = clampf(_cam_pitch_target + mm.relative.y * 0.0021 * alt_ratio, -1.48, 1.48)
			accept_event()
		elif is_instance_valid(_lod_streamer):
			var moon_hit_now := _screen_to_moon_hit(mm.position)
			if moon_hit_now != _moon_hovered:
				_moon_hovered = moon_hit_now
				if is_instance_valid(_pins_canvas):
					_pins_canvas.queue_redraw()
			if _moon_hovered:
				_hovered_country = {}
				_lod_streamer.set_hovered_country_id(0)
				_refresh_country_badge()
			else:
				var hit_m: Dictionary = _screen_to_globe_lat_lon(mm.position)
				if not hit_m.is_empty():
					_hovered_country = _lod_streamer.lookup_country_at_lat_lon(float(hit_m["lat"]), float(hit_m["lon"]))
				else:
					_hovered_country = {}
				_lod_streamer.set_hovered_country_id(int(_hovered_country.get("id", 0)))
				_refresh_country_badge()


func _unhandled_input(event: InputEvent) -> void:
	if not visible or _is_covered_by_external_modal():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_LEFT or event.keycode == KEY_A or event.is_action_pressed("ui_left"):
			_keyboard_dossier_active = true
			_dossier_hide_timer = 0.0
			var next_l := _selected_idx
			for _step in range(_era_ids.size()):
				next_l = (next_l + _era_ids.size() - 1) % _era_ids.size()
				if _is_pin_allowed_visible(_era_ids[next_l]):
					break
			_focus_era(next_l, true)
			_reveal_dossier_panel()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_RIGHT or event.keycode == KEY_D or event.is_action_pressed("ui_right"):
			_keyboard_dossier_active = true
			_dossier_hide_timer = 0.0
			var next_r := _selected_idx
			for _step in range(_era_ids.size()):
				next_r = (next_r + 1) % _era_ids.size()
				if _is_pin_allowed_visible(_era_ids[next_r]):
					break
			_focus_era(next_r, true)
			_reveal_dossier_panel()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_Q:
			orbit_scroll_step(-1.0)
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_E:
			orbit_scroll_step(1.0)
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_UP or event.keycode == KEY_EQUAL or event.keycode == KEY_KP_ADD:
			zoom_scroll_step(-1.0)
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_DOWN or event.keycode == KEY_MINUS or event.keycode == KEY_KP_SUBTRACT:
			zoom_scroll_step(1.0)
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_ENTER or event.keycode == KEY_SPACE or event.is_action_pressed("ui_accept"):
			_try_enter_selected_era()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_ESCAPE or event.is_action_pressed("ui_cancel"):
			back_to_lobby_requested.emit()
			get_viewport().set_input_as_handled()


func _draw_pins_canvas() -> void:
	var sz := _pins_canvas.size
	if sz.x < 120.0 or sz.y < 120.0:
		return
	var ink := Color(0.071, 0.051, 0.031, 0.90)
	var gold := Color(0.84, 0.66, 0.28, 0.92)
	var gold_bright := Color(1.0, 0.86, 0.42, 0.96)
	var font_disp := LialoTheme.display_font()
	var font_body := LialoTheme.body_font()
	var ec: Dictionary = _prof.get("era_cleared", {}) if _prof.get("era_cleared", {}) is Dictionary else {}
	var dests: Dictionary = _network_state.get("destinations", {})

	for i in range(_era_ids.size()):
		if not _era_pin_visible[i]:
			continue
		var a := _era_pin_alpha[i]
		if a <= 0.02:
			continue
		var eid := _era_ids[i]
		var sp := GeographicLocator.get_region_spec(eid)
		var dinfo: Dictionary = dests.get(eid, {})
		var pt := _era_pin_screen[i]
		var is_playable := bool(sp.get("playable", true))
		var unlocked := _is_era_unlocked_for_globe(_prof, eid)
		var cleared := bool(ec.get(eid, false))
		var visited := bool(dinfo.get("visited", false))
		var done_cnt := CampaignEncounterAtlas.get_era_completion_count(_prof, eid)
		var is_clicked := (i == _clicked_era_idx)
		var is_hov := (i == _hovered_idx)
		var hover_b := _era_hover_anim[i] if i < _era_hover_anim.size() else 0.0
		var col: Color = sp.get("accent", gold)
		var reveal_p := float(_pin_reveal_pulse.get(eid, 0.0))
		var is_siberia := (eid == "siberia")
		var is_agartha := (eid == "agartha_secret")
		var rad := lerpf(18.0, 21.0, hover_b) + (2.5 if is_clicked else 0.0) + sin(reveal_p * PI) * 5.0
		if is_agartha:
			rad *= 0.86

		# Activation glow halo ONLY activates when the marker is actually clicked (never loud on secret Agartha)
		if (is_clicked or reveal_p > 0.05) and not is_agartha:
			var rot := 0.0 if UiMotion.is_reduced_motion() else _anim_t * 0.38
			var halo_r := rad + 7.5 + (2.0 * sin(_anim_t * 3.0) if not UiMotion.is_reduced_motion() else 0.0) + reveal_p * 8.0
			var h_col := Color(0.66, 0.78, 0.88, 0.76 * a) if is_siberia else Color(1.0, 0.84, 0.34, 0.86 * maxf(1.0 if is_clicked else 0.0, reveal_p) * a)
			_pins_canvas.draw_arc(pt, halo_r, 0.0, TAU, 36, h_col, 2.2, true)
			for tk in range(8):
				var ta := rot + float(tk) * TAU / 8.0
				_pins_canvas.draw_line(
					pt + Vector2.from_angle(ta) * (halo_r - 2.5),
					pt + Vector2.from_angle(ta) * (halo_r + (5.0 if tk % 2 == 0 else 3.0)),
					h_col, 1.5, true
				)

		_pins_canvas.draw_circle(pt + Vector2(2.0, 4.0), rad + 2.0, Color(0.04, 0.02, 0.01, 0.38 * a))
		_pins_canvas.draw_circle(pt, rad + 2.2, Color(ink.r, ink.g, ink.b, ink.a * a))
		var pin_fill := Color(0.18, 0.12, 0.07, 0.96 * a) if unlocked else Color(0.24, 0.11, 0.09, 0.92 * a)
		if is_siberia:
			pin_fill = Color(0.11, 0.15, 0.19, 0.94 * a)
		elif is_agartha:
			pin_fill = Color(0.09, 0.14, 0.17, 0.86 * a)
		elif cleared:
			pin_fill = Color(0.24, 0.16, 0.06, 0.98 * a)
		elif unlocked and visited:
			pin_fill = Color(0.16, 0.18, 0.10, 0.96 * a)
		_pins_canvas.draw_circle(pt, rad, pin_fill)

		var rim_col := gold_bright if (is_clicked or is_hov) else (col.lerp(gold, 0.48) if unlocked else Color(0.56, 0.44, 0.32))
		if is_siberia:
			rim_col = Color(0.76, 0.86, 0.95) if (is_clicked or is_hov) else Color(0.66, 0.78, 0.88)
		elif is_agartha:
			rim_col = Color(0.78, 0.92, 0.96) if (is_clicked or is_hov) else Color(0.62, 0.78, 0.84)
		rim_col.a *= a
		_pins_canvas.draw_arc(pt, rad, 0.0, TAU, 32, rim_col, 2.5 if (is_clicked or is_hov) else 1.8, true)

		# Clean historical circular emblem button (no AI preview photo)
		_pins_canvas.draw_arc(pt, rad - 4.0, 0.0, TAU, 28, Color(rim_col.r, rim_col.g, rim_col.b, 0.48 * a), 1.1, true)
		if is_siberia:
			# Frost-slate woodcut snowflake/boreal seal glyph
			for sk in range(6):
				var sa := float(sk) * TAU / 6.0
				_pins_canvas.draw_line(
					pt + Vector2.from_angle(sa) * 2.5,
					pt + Vector2.from_angle(sa) * 9.0,
					Color(0.84, 0.91, 0.97, 0.92 * a), 1.4, true
				)
		elif is_agartha:
			# Subtle pale-silver / muted-cyan ice rune diamond
			var r_pts := PackedVector2Array([
				pt + Vector2(0.0, -7.5),
				pt + Vector2(6.5, 0.0),
				pt + Vector2(0.0, 7.5),
				pt + Vector2(-6.5, 0.0),
				pt + Vector2(0.0, -7.5),
			])
			_pins_canvas.draw_polyline(r_pts, Color(0.74, 0.90, 0.94, 0.86 * a), 1.4, true)
			_pins_canvas.draw_circle(pt, 2.0, Color(0.82, 0.94, 0.98, 0.76 * a))
		elif not unlocked and _lock_icon_tex != null:
			_pins_canvas.draw_texture_rect(_lock_icon_tex, Rect2(pt - Vector2(8.0, 8.0), Vector2(16.0, 16.0)), false, Color(0.96, 0.84, 0.56, a))
		elif font_disp:
			var glyph := "★" if cleared else str(sp.get("act", "I"))
			var g_col := gold_bright if (is_clicked or is_hov) else Color(0.96, 0.90, 0.72)
			g_col.a *= a
			_pins_canvas.draw_string(font_disp, pt + Vector2(-12.0, 5.5), glyph, HORIZONTAL_ALIGNMENT_CENTER, 24.0, 15, g_col)

		var l_off := _era_pin_label_offset[i]
		var hover_t := _era_hover_anim[i] if i < _era_hover_anim.size() else 0.0
		# Keep only the clean star/emblem button at rest; reveal era title smoothly beside the star ONLY on hover
		if hover_t > 0.02 and a >= 0.30 and font_disp:
			var year_str := str(sp.get("year", ""))
			var tot_enc := maxi(1, CampaignEncounterAtlas.get_era_encounters(eid).size())
			var st_txt := "%s • %d/%d" % [year_str, tot_enc, tot_enc] if cleared else ("%s • %s" % [year_str, LialoI18n.tr_text("COMING SOON", "PŘIPRAVUJE SE", _lang)] if not is_playable else ("%s • %d/%d" % [year_str, done_cnt, tot_enc] if unlocked else year_str))
			var label_txt := "%s. %s" % [str(sp.get("act", "I")), LialoI18n.tr_field(sp, "title_en", "title_cs", _lang)]
			if is_siberia:
				st_txt = LialoI18n.tr_text("COMING SOON", "PŘIPRAVUJE SE", _lang)
				label_txt = LialoI18n.tr_text("Siberia", "Sibiř", _lang)
			elif is_agartha:
				st_txt = LialoI18n.tr_text("HIDDEN", "SKRYTO", _lang)
				label_txt = LialoI18n.tr_field(sp, "title_en", "title_cs", _lang)
			var title_w := font_disp.get_string_size(label_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
			var sub_w := font_body.get_string_size(st_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x if font_body else 90.0
			var box_w := maxf(168.0, maxf(title_w, sub_w) + 26.0)
			var box_h := 44.0
			var slide_x := (1.0 - hover_t) * 10.0
			var place_left := (l_off.x < -2.0) or (pt.x + rad + 16.0 + box_w > sz.x - 16.0)
			if place_left and (pt.x - rad - 16.0 - box_w < 16.0):
				place_left = false
			var bx := (pt.x - rad - 12.0 - box_w + slide_x) if place_left else (pt.x + rad + 12.0 - slide_x)
			var by := clampf(pt.y - box_h * 0.5, 58.0, sz.y - box_h - 14.0)
			var h_rect := Rect2(Vector2(bx, by), Vector2(box_w, box_h))
			var ha := hover_t * a
			var card_border := Color(gold_bright.r, gold_bright.g, gold_bright.b, 0.96 * ha) if unlocked else Color(0.56, 0.44, 0.32, 0.90 * ha)
			if is_siberia:
				card_border = Color(0.66, 0.78, 0.88, 0.94 * ha)
			elif is_agartha:
				card_border = Color(0.70, 0.86, 0.90, 0.90 * ha)
			_pins_canvas.draw_rect(h_rect, Color(0.08, 0.055, 0.035, 0.94 * ha), true)
			_pins_canvas.draw_rect(h_rect, card_border, false, 1.6)
			if font_body:
				var s_col := gold_bright if cleared else Color(0.92, 0.86, 0.74)
				if is_siberia:
					s_col = Color(0.72, 0.82, 0.92)
				elif is_agartha:
					s_col = Color(0.72, 0.88, 0.92)
				s_col.a *= ha
				_pins_canvas.draw_string(font_body, Vector2(h_rect.position.x + 12.0, h_rect.position.y + 16.5), st_txt, HORIZONTAL_ALIGNMENT_LEFT, box_w - 22.0, 10, s_col)
			var t_col := Color(0.99, 0.92, 0.70) if unlocked else Color(0.78, 0.70, 0.58)
			if is_siberia:
				t_col = Color(0.88, 0.93, 0.98)
			elif is_agartha:
				t_col = Color(0.84, 0.95, 0.97)
			t_col.a *= ha
			_pins_canvas.draw_string(font_disp, Vector2(h_rect.position.x + 12.0, h_rect.position.y + 34.5), label_txt, HORIZONTAL_ALIGNMENT_LEFT, box_w - 22.0, 12, t_col)

	# Orbital Moon hover / click teaser tooltip (P8-21)
	if _moon_on_screen and (_moon_hovered or _moon_click_pulse > 0.05) and font_disp:
		var m_alpha := 1.0 if _moon_hovered else clampf(_moon_click_pulse, 0.0, 1.0)
		var m_title := LialoI18n.tr_text("The Moon", "Měsíc", _lang)
		var m_sub := LialoI18n.tr_text("Locked", "Zamčeno", _lang)
		var m_bw := maxf(138.0, font_disp.get_string_size(m_title, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 28.0)
		var m_bh := 44.0
		var m_bx := clampf(_moon_screen_pos.x - m_bw - 42.0, 16.0, sz.x - m_bw - 16.0)
		var m_by := clampf(_moon_screen_pos.y - m_bh * 0.5, 62.0, sz.y - m_bh - 16.0)
		var m_rect := Rect2(Vector2(m_bx, m_by), Vector2(m_bw, m_bh))
		_pins_canvas.draw_rect(m_rect, Color(0.07, 0.075, 0.09, 0.92 * m_alpha), true)
		_pins_canvas.draw_rect(m_rect, Color(0.76, 0.80, 0.84, 0.90 * m_alpha), false, 1.4)
		if font_body:
			_pins_canvas.draw_string(font_body, Vector2(m_rect.position.x + 12.0, m_rect.position.y + 16.5), m_sub, HORIZONTAL_ALIGNMENT_LEFT, m_bw - 22.0, 10, Color(0.74, 0.78, 0.82, m_alpha))
		_pins_canvas.draw_string(font_disp, Vector2(m_rect.position.x + 12.0, m_rect.position.y + 34.5), m_title, HORIZONTAL_ALIGNMENT_LEFT, m_bw - 22.0, 12, Color(0.92, 0.94, 0.96, m_alpha))
