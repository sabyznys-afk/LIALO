class_name RegionalEnvDiorama25D
extends SubViewportContainer

signal camera_updated()
## LIALO v0.5.2 — True 3D Navigable Historical Landscape Diorama.
## Renders 112x78 world-unit sculpted 3D relief terrain shaded via world-space
## triplanar `campaign_terrain_3d.gdshader`, procedural golden-hour sky & fog,
## 25 sculpted Blender woodcut-textured architecture & foliage kits, smooth
## Catmull-Rom roads, native MSAA_4X SubViewport, and pan/zoom camera controls.

const MeshBatchHelper := preload("res://scripts/core/mesh_batch_helper.gd")
const UiMotion := preload("res://scripts/ui/ui_motion.gd")
const Toon := preload("res://scripts/toon_style.gd")
const EncounterLocation3D := preload("res://scripts/world/encounter_location_3d.gd")
const RegionWeatherController := preload("res://scripts/world/region_weather_controller.gd")
const WorldResourceManager := preload("res://scripts/world/world_resource_manager.gd")
const EgyptCampaignWorldBuilder := preload("res://scripts/world/egypt_campaign_world_builder.gd")
const RomeCampaignWorldBuilder := preload("res://scripts/world/rome_campaign_world_builder.gd")
const VikingCampaignWorldBuilder := preload("res://scripts/world/viking_campaign_world_builder.gd")
const ExpansionCampaignWorldBuilders := preload("res://scripts/world/expansion_campaign_world_builders.gd")
const CampaignAssetRegistry := preload("res://scripts/world/campaign_asset_registry.gd")
const CampaignBiomePopulator := preload("res://scripts/world/campaign_biome_populator.gd")
const CampaignAmbientWildlife := preload("res://scripts/world/campaign_ambient_wildlife.gd")
const CampaignCameraConfig := preload("res://scripts/world/campaign_camera_config.gd")
const GraphicsQuality := preload("res://scripts/core/graphics_quality.gd")

const WORLD_W := 44.0
const WORLD_D := 28.0
const TERRAIN_W := 114.0
const TERRAIN_D := 78.0
const PRAVEK_WORLD_W := 100.0
const PRAVEK_WORLD_D := 66.0
const PRAVEK_TERRAIN_W := 172.0
const PRAVEK_TERRAIN_D := 118.0
const MIN_LANDMARK_SEP := 4.8

const MIN_ZOOM := 0.68
const MAX_ZOOM := 1.28
const DEFAULT_ZOOM := 1.00

const BASE_CAM_HEIGHT := 11.4
const BASE_CAM_Z_BACK := 13.4

const CAMPAIGN_TERRAIN_SHADER := preload("res://shaders/campaign_terrain_3d.gdshader")
const OCEAN_WATER_SHADER := preload("res://shaders/pirate_ocean_water.gdshader")
const RIVER_WATER_SHADER := preload("res://shaders/egypt_stage1_nile_water.gdshader")
const WATERFALL_CASCADE_SHADER := preload("res://shaders/prehistoric_waterfall.gdshader")
const WATERFALL_FOAM_SHADER := preload("res://shaders/prehistoric_waterfall_foam.gdshader")

const BOSS_GLB_PATHS := {
	"antika": "res://assets/models/map/landmark_antika.glb",
	"rim": "res://assets/models/map/landmark_rim.glb",
	"stredovek": "res://assets/models/map/landmark_stredovek.glb",
	"prohibicia": "res://assets/models/map/landmark_prohibicia.glb",
}

const KIT_PATHS := {
	"palm": "res://assets/models/env_kits/env_palm_tree.glb",
	"cypress": "res://assets/models/env_kits/env_cypress_tree.glb",
	"pine": "res://assets/models/env_kits/env_bohemia_pine.glb",
	"oak": "res://assets/models/env_kits/env_bohemia_oak.glb",
	"mesa": "res://assets/models/env_kits/env_sandstone_mesa.glb",
	"crag": "res://assets/models/env_kits/env_alpine_crag.glb",
	"egypt_pyramid": "res://assets/models/env_kits/env_egypt_pyramid.glb",
	"egypt_temple": "res://assets/models/env_kits/env_egypt_temple.glb",
	"egypt_lighthouse": "res://assets/models/env_kits/env_egypt_lighthouse.glb",
	"egypt_village": "res://assets/models/env_kits/env_egypt_village.glb",
	"egypt_residential_house": "res://assets/models/env_kits/egypt/egypt_residential_house.glb",
	"egypt_admin_palace": "res://assets/models/env_kits/egypt/egypt_admin_palace.glb",
	"egypt_temple_complex": "res://assets/models/env_kits/egypt/egypt_temple_complex.glb",
	"egypt_pyramid_complex": "res://assets/models/env_kits/egypt/egypt_pyramid_complex.glb",
	"egypt_step_pyramid": "res://assets/models/env_kits/egypt/egypt_step_pyramid.glb",
	"egypt_obelisk_precinct": "res://assets/models/env_kits/egypt/egypt_obelisk_precinct.glb",
	"egypt_tomb_complex": "res://assets/models/env_kits/egypt/egypt_tomb_complex.glb",
	"egypt_marketplace": "res://assets/models/env_kits/egypt/egypt_marketplace.glb",
	"egypt_granary_complex": "res://assets/models/env_kits/egypt/egypt_granary_complex.glb",
	"egypt_fortress_tower": "res://assets/models/env_kits/egypt/egypt_fortress_tower.glb",
	"egypt_oasis_settlement": "res://assets/models/env_kits/egypt/egypt_oasis_settlement.glb",
	"egypt_river_port": "res://assets/models/env_kits/egypt/egypt_river_port.glb",
	"egypt_monumental_gateway": "res://assets/models/env_kits/egypt/egypt_monumental_gateway.glb",
	"rome_aqueduct": "res://assets/models/env_kits/env_rome_aqueduct.glb",
	"rome_colosseum": "res://assets/models/env_kits/env_rome_colosseum.glb",
	"rome_temple": "res://assets/models/env_kits/env_rome_temple.glb",
	"rome_villa": "res://assets/models/env_kits/env_rome_villa.glb",
	"rome_colosseum_arena": "res://assets/models/env_kits/rome/rome_colosseum_arena.glb",
	"rome_capitoline_temple": "res://assets/models/env_kits/rome/rome_capitoline_temple.glb",
	"rome_pantheon_rotunda": "res://assets/models/env_kits/rome/rome_pantheon_rotunda.glb",
	"rome_aqueduct_span": "res://assets/models/env_kits/rome/rome_aqueduct_span.glb",
	"rome_triumphal_arch": "res://assets/models/env_kits/rome/rome_triumphal_arch.glb",
	"rome_forum_basilica": "res://assets/models/env_kits/rome/rome_forum_basilica.glb",
	"rome_imperial_palace": "res://assets/models/env_kits/rome/rome_imperial_palace.glb",
	"rome_tuscan_villa": "res://assets/models/env_kits/rome/rome_tuscan_villa.glb",
	"rome_harbor_port": "res://assets/models/env_kits/rome/rome_harbor_port.glb",
	"rome_castrum_fort": "res://assets/models/env_kits/rome/rome_castrum_fort.glb",
	"rome_stone_bridge": "res://assets/models/env_kits/rome/rome_stone_bridge.glb",
	"rome_insulae_market": "res://assets/models/env_kits/rome/rome_insulae_market.glb",
	"rome_thermae_baths": "res://assets/models/env_kits/rome/rome_thermae_baths.glb",
	"medieval_castle": "res://assets/models/env_kits/env_medieval_castle.glb",
	"medieval_village": "res://assets/models/env_kits/env_medieval_village.glb",
	"medieval_bridge": "res://assets/models/env_kits/env_medieval_bridge.glb",
	"medieval_mine": "res://assets/models/env_kits/env_medieval_mine.glb",
	"chicago_tower": "res://assets/models/env_kits/env_chicago_tower.glb",
	"chicago_warehouse": "res://assets/models/env_kits/env_chicago_warehouse.glb",
	"chicago_speakeasy": "res://assets/models/env_kits/env_chicago_speakeasy.glb",
	"chicago_rail": "res://assets/models/env_kits/env_chicago_rail_bridge.glb",
}

const ERA_TERRAIN_PALETTES := {
	"pravek_ua": {
		"sky_top": Color(0.20, 0.38, 0.58),
		"sky_horizon": Color(0.88, 0.80, 0.66),
		"fog": Color(0.76, 0.72, 0.62),
		"sun": Color(1.0, 0.93, 0.78),
		"sun_energy": 1.48,
		"ambient_energy": 0.36,
		"water_bed": Color(0.56, 0.52, 0.44),
		"low": Color(0.60, 0.58, 0.30),
		"mid": Color(0.24, 0.34, 0.18),
		"high": Color(0.56, 0.53, 0.46),
		"slope": Color(0.42, 0.39, 0.35),
		"road": Color(0.62, 0.48, 0.30),
		"roof_tint": Color(0.52, 0.38, 0.26),
		"stone_tint": Color(0.54, 0.50, 0.44),
		"foliage_tint": Color(0.28, 0.44, 0.18),
	},
	"antika": {
		"sky_top": Color(0.22, 0.32, 0.46),
		"sky_horizon": Color(0.76, 0.58, 0.36),
		"fog": Color(0.68, 0.54, 0.38),
		"sun": Color(1.0, 0.94, 0.80),
		"sun_energy": 1.02,
		"ambient_energy": 0.44,
		"water_bed": Color(0.16, 0.24, 0.20),
		"low": Color(0.76, 0.63, 0.39),
		"mid": Color(0.42, 0.52, 0.24),
		"high": Color(0.62, 0.46, 0.28),
		"slope": Color(0.46, 0.33, 0.22),
		"road": Color(0.72, 0.58, 0.36),
		"roof_tint": Color(0.72, 0.32, 0.18),
		"stone_tint": Color(0.76, 0.64, 0.44),
		"foliage_tint": Color(0.28, 0.48, 0.20),
	},
	"rim": {
		"sky_top": Color(0.16, 0.36, 0.62),
		"sky_horizon": Color(0.88, 0.78, 0.62),
		"fog": Color(0.74, 0.68, 0.58),
		"sun": Color(1.0, 0.91, 0.74),
		"sun_energy": 1.42,
		"ambient_energy": 0.38,
		"water_bed": Color(0.11, 0.26, 0.34),
		"low": Color(0.60, 0.54, 0.40),
		"mid": Color(0.40, 0.50, 0.26),
		"high": Color(0.56, 0.51, 0.43),
		"slope": Color(0.42, 0.37, 0.32),
		"road": Color(0.64, 0.58, 0.48),
		"roof_tint": Color(0.74, 0.30, 0.18),
		"stone_tint": Color(0.80, 0.74, 0.64),
		"foliage_tint": Color(0.22, 0.39, 0.18),
	},
	"vikings": {
		"sky_top": Color(0.11, 0.22, 0.38),
		"sky_horizon": Color(0.56, 0.66, 0.76),
		"fog": Color(0.46, 0.55, 0.64),
		"sun": Color(0.90, 0.92, 0.98),
		"sun_energy": 1.04,
		"ambient_energy": 0.40,
		"water_bed": Color(0.06, 0.15, 0.22),
		"low": Color(0.28, 0.34, 0.28),
		"mid": Color(0.20, 0.28, 0.22),
		"high": Color(0.46, 0.52, 0.60),
		"slope": Color(0.24, 0.27, 0.32),
		"road": Color(0.44, 0.40, 0.35),
		"roof_tint": Color(0.32, 0.22, 0.16),
		"stone_tint": Color(0.46, 0.50, 0.56),
		"foliage_tint": Color(0.14, 0.26, 0.19),
	},
	"stredovek": {
		"sky_top": Color(0.15, 0.24, 0.38),
		"sky_horizon": Color(0.76, 0.64, 0.46),
		"fog": Color(0.64, 0.59, 0.50),
		"sun": Color(1.0, 0.90, 0.74),
		"sun_energy": 1.12,
		"ambient_energy": 0.62,
		"water_bed": Color(0.14, 0.22, 0.24),
		"low": Color(0.32, 0.46, 0.23),
		"mid": Color(0.24, 0.38, 0.19),
		"high": Color(0.52, 0.48, 0.42),
		"slope": Color(0.34, 0.31, 0.28),
		"road": Color(0.62, 0.52, 0.38),
		"roof_tint": Color(0.68, 0.22, 0.16),
		"stone_tint": Color(0.72, 0.67, 0.60),
		"foliage_tint": Color(0.20, 0.38, 0.18),
	},
	"prohibicia": {
		"sky_top": Color(0.06, 0.10, 0.20),
		"sky_horizon": Color(0.56, 0.38, 0.26),
		"fog": Color(0.24, 0.23, 0.28),
		"sun": Color(0.96, 0.88, 0.78),
		"sun_energy": 1.18,
		"ambient_energy": 0.74,
		"water_bed": Color(0.09, 0.14, 0.21),
		"low": Color(0.30, 0.29, 0.32),
		"mid": Color(0.36, 0.34, 0.35),
		"high": Color(0.42, 0.39, 0.40),
		"slope": Color(0.24, 0.22, 0.25),
		"road": Color(0.44, 0.40, 0.38),
		"roof_tint": Color(0.46, 0.24, 0.20),
		"stone_tint": Color(0.70, 0.64, 0.56),
		"foliage_tint": Color(0.24, 0.34, 0.20),
	},
	"objavy": {
		"sky_top": Color(0.12, 0.34, 0.56),
		"sky_horizon": Color(0.84, 0.74, 0.54),
		"fog": Color(0.60, 0.66, 0.68),
		"sun": Color(1.0, 0.90, 0.72),
		"sun_energy": 1.32,
		"ambient_energy": 0.42,
		"water_bed": Color(0.08, 0.32, 0.38),
		"low": Color(0.72, 0.64, 0.44),
		"mid": Color(0.28, 0.44, 0.24),
		"high": Color(0.56, 0.48, 0.36),
		"slope": Color(0.42, 0.36, 0.28),
		"road": Color(0.68, 0.56, 0.38),
		"roof_tint": Color(0.58, 0.30, 0.18),
		"stone_tint": Color(0.72, 0.64, 0.50),
		"foliage_tint": Color(0.20, 0.42, 0.20),
	},
	"inca": {
		"sky_top": Color(0.16, 0.28, 0.48),
		"sky_horizon": Color(0.84, 0.72, 0.54),
		"fog": Color(0.62, 0.60, 0.56),
		"sun": Color(1.0, 0.91, 0.72),
		"sun_energy": 1.26,
		"ambient_energy": 0.44,
		"water_bed": Color(0.06, 0.24, 0.30),
		"low": Color(0.36, 0.42, 0.24),
		"mid": Color(0.42, 0.40, 0.28),
		"high": Color(0.52, 0.48, 0.42),
		"slope": Color(0.34, 0.32, 0.30),
		"road": Color(0.68, 0.54, 0.30),
		"roof_tint": Color(0.62, 0.48, 0.26),
		"stone_tint": Color(0.56, 0.52, 0.46),
		"foliage_tint": Color(0.24, 0.38, 0.20),
	},
	"samurai": {
		"sky_top": Color(0.20, 0.22, 0.36),
		"sky_horizon": Color(0.78, 0.58, 0.46),
		"fog": Color(0.56, 0.48, 0.46),
		"sun": Color(1.0, 0.86, 0.72),
		"sun_energy": 1.18,
		"ambient_energy": 0.44,
		"water_bed": Color(0.07, 0.19, 0.26),
		"low": Color(0.28, 0.34, 0.22),
		"mid": Color(0.34, 0.28, 0.20),
		"high": Color(0.40, 0.38, 0.40),
		"slope": Color(0.26, 0.25, 0.28),
		"road": Color(0.52, 0.44, 0.36),
		"roof_tint": Color(0.26, 0.28, 0.34),
		"stone_tint": Color(0.50, 0.48, 0.46),
		"foliage_tint": Color(0.20, 0.32, 0.20),
	},
	"pacific": {
		"sky_top": Color(0.10, 0.38, 0.62),
		"sky_horizon": Color(0.74, 0.84, 0.84),
		"fog": Color(0.54, 0.70, 0.74),
		"sun": Color(1.0, 0.94, 0.80),
		"sun_energy": 1.28,
		"ambient_energy": 0.46,
		"water_bed": Color(0.08, 0.42, 0.46),
		"low": Color(0.74, 0.66, 0.46),
		"mid": Color(0.24, 0.42, 0.22),
		"high": Color(0.30, 0.30, 0.34),
		"slope": Color(0.22, 0.23, 0.26),
		"road": Color(0.68, 0.58, 0.42),
		"roof_tint": Color(0.56, 0.42, 0.26),
		"stone_tint": Color(0.34, 0.35, 0.38),
		"foliage_tint": Color(0.18, 0.42, 0.22),
	},
	"england_industrial": {
		"sky_top": Color(0.12, 0.14, 0.20),
		"sky_horizon": Color(0.58, 0.44, 0.32),
		"fog": Color(0.38, 0.34, 0.30),
		"sun": Color(0.96, 0.82, 0.62),
		"sun_energy": 1.06,
		"ambient_energy": 0.48,
		"water_bed": Color(0.08, 0.12, 0.13),
		"low": Color(0.24, 0.23, 0.24),
		"mid": Color(0.30, 0.26, 0.24),
		"high": Color(0.36, 0.32, 0.30),
		"slope": Color(0.20, 0.19, 0.20),
		"road": Color(0.38, 0.33, 0.28),
		"roof_tint": Color(0.24, 0.22, 0.24),
		"stone_tint": Color(0.46, 0.36, 0.30),
		"foliage_tint": Color(0.22, 0.26, 0.18),
	},
	"japan_1945": {
		"sky_top": Color(0.11, 0.16, 0.28),
		"sky_horizon": Color(0.58, 0.48, 0.44),
		"fog": Color(0.42, 0.40, 0.44),
		"sun": Color(0.94, 0.84, 0.72),
		"sun_energy": 0.98,
		"ambient_energy": 0.44,
		"water_bed": Color(0.07, 0.13, 0.20),
		"low": Color(0.26, 0.28, 0.26),
		"mid": Color(0.22, 0.28, 0.24),
		"high": Color(0.36, 0.36, 0.38),
		"slope": Color(0.22, 0.23, 0.26),
		"road": Color(0.44, 0.40, 0.36),
		"roof_tint": Color(0.28, 0.26, 0.28),
		"stone_tint": Color(0.46, 0.44, 0.44),
		"foliage_tint": Color(0.16, 0.26, 0.20),
	},
	"usa_2027": {
		"sky_top": Color(0.07, 0.11, 0.22),
		"sky_horizon": Color(0.36, 0.46, 0.62),
		"fog": Color(0.28, 0.34, 0.44),
		"sun": Color(0.86, 0.90, 0.98),
		"sun_energy": 1.12,
		"ambient_energy": 0.44,
		"water_bed": Color(0.06, 0.14, 0.22),
		"low": Color(0.24, 0.27, 0.32),
		"mid": Color(0.30, 0.33, 0.38),
		"high": Color(0.46, 0.50, 0.56),
		"slope": Color(0.20, 0.22, 0.26),
		"road": Color(0.52, 0.48, 0.40),
		"roof_tint": Color(0.22, 0.26, 0.32),
		"stone_tint": Color(0.52, 0.54, 0.58),
		"foliage_tint": Color(0.16, 0.28, 0.24),
	},
}

var _glb_template_cache: Dictionary = {}
var _kit_mat_cache: Dictionary = {}

var _viewport: SubViewport
var _world_root: Node3D
var _sky_mat: ProceduralSkyMaterial
var _env: Environment
var _world_env: WorldEnvironment
var _sun: DirectionalLight3D
var _focus_light: OmniLight3D
var _cam: Camera3D

var _current_era_id: String = ""
var _active_era: String = ""
var _egypt_metrics: Dictionary = {}
var _world_metrics: Dictionary = {}
var _antika_road_polylines: Array = []
var _era_root: Node3D
var _static_env: Node3D
var _wind_root: Node3D
var _wind_mats: Array[ShaderMaterial] = []
var _last_biome_metrics: Dictionary = {}
var _landmarks_root: Node3D
var _weather_ctrl: RegionWeatherController
var _anim_water: Array[Node3D] = []
var _anim_fog: Array[Node3D] = []
var _wildlife_actors: Array[Dictionary] = []
var _suspended: bool = false
var _landmark_entries: Array[Dictionary] = []
var _time: float = 0.0
var _focus_light_target: Vector3 = Vector3(0.0, 2.4, 0.0)

var _cam_pan: Vector2 = Vector2.ZERO
var _cam_pan_target: Vector2 = Vector2.ZERO
var _cam_zoom: float = DEFAULT_ZOOM
var _cam_zoom_target: float = DEFAULT_ZOOM
var _cam_synced_frame: int = -1
var _in_cam_apply: bool = false
var _pravek_bridge_pos: Vector3 = Vector3(-999.0, 0.0, -999.0)
var _pravek_bridge_dir: Vector3 = Vector3.RIGHT
var _pravek_bridge_deck_y: float = 0.255
var _pravek_pad_pts: Array[Vector2] = []
var _staged_build_steps: Array[Dictionary] = []
var _staged_build_idx: int = 0
var _staged_build_era_sig: String = ""
var _gfx_cfg: Dictionary = {}
var _last_cam_pos: Vector3 = Vector3(99999.0, 99999.0, 99999.0)
var _last_cam_pan: Vector2 = Vector2(99999.0, 99999.0)
var _last_cam_zoom: float = -1.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	modulate = Color.WHITE
	_build_viewport()
	resized.connect(_sync_viewport_resolution)
	_sync_viewport_resolution()


func _sync_viewport_resolution() -> void:
	if not is_instance_valid(_viewport):
		return
	stretch_shrink = 1


func set_active_viewport(active: bool) -> void:
	if not is_instance_valid(_viewport):
		return
	if active:
		stretch = true
		_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED if _suspended else SubViewport.UPDATE_WHEN_VISIBLE
	else:
		_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
		stretch = false
		_viewport.size = Vector2i(2, 2)


func set_suspended(suspended: bool) -> void:
	_suspended = suspended
	set_process(not suspended)
	if is_instance_valid(_viewport):
		_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED if (suspended or not visible) else SubViewport.UPDATE_WHEN_VISIBLE


func _build_viewport() -> void:
	_viewport = SubViewport.new()
	_viewport.own_world_3d = true
	_viewport.transparent_bg = false
	_viewport.positional_shadow_atlas_size = 0
	_viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	_viewport.msaa_3d = Viewport.MSAA_DISABLED
	_viewport.physics_object_picking = false
	add_child(_viewport)

	_world_root = Node3D.new()
	_viewport.add_child(_world_root)

	_sky_mat = ProceduralSkyMaterial.new()
	_sky_mat.sky_top_color = Color(0.15, 0.24, 0.38)
	_sky_mat.sky_horizon_color = Color(0.76, 0.64, 0.46)
	_sky_mat.ground_bottom_color = Color(0.12, 0.10, 0.08)
	_sky_mat.ground_horizon_color = Color(0.56, 0.48, 0.36)
	_sky_mat.sun_angle_max = 0.0
	var sky := Sky.new()
	sky.sky_material = _sky_mat

	_env = Environment.new()
	_env.background_mode = Environment.BG_SKY
	_env.sky = sky
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	_env.ambient_light_energy = 0.64
	_env.tonemap_mode = Environment.TONE_MAPPER_ACES
	_env.fog_enabled = true
	_env.fog_light_color = Color(0.66, 0.58, 0.46)
	_env.fog_density = 0.0085
	_world_env = WorldEnvironment.new()
	_world_env.environment = _env
	_world_root.add_child(_world_env)

	_sun = DirectionalLight3D.new()
	_sun.rotation_degrees = Vector3(-44.0, 28.0, 0.0)
	_sun.light_energy = 1.15
	_sun.shadow_enabled = true
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_sun.directional_shadow_max_distance = 72.0
	_sun.shadow_bias = 0.03
	_sun.shadow_normal_bias = 0.8
	_sun.shadow_blur = 1.4
	_sun.shadow_opacity = 0.58
	_world_root.add_child(_sun)

	_focus_light = OmniLight3D.new()
	_focus_light.light_color = Color(1.0, 0.86, 0.52)
	_focus_light.light_energy = 1.45
	_focus_light.omni_range = 6.8
	_focus_light.shadow_enabled = false
	_focus_light.position = Vector3(0.0, 2.4, 0.0)
	_world_root.add_child(_focus_light)

	_cam = Camera3D.new()
	_cam.fov = 42.0
	_cam.near = 0.2
	_cam.far = 750.0
	_world_root.add_child(_cam)
	if not _in_cam_apply:
		_apply_camera_transform()


func _exit_tree() -> void:
	for k in _glb_template_cache.keys():
		var nd = _glb_template_cache[k]
		if is_instance_valid(nd):
			(nd as Node).free()
	_glb_template_cache.clear()
	_kit_mat_cache.clear()
	CampaignAssetRegistry.clear_runtime_caches()
	_anim_water.clear()
	_anim_fog.clear()
	_wildlife_actors.clear()
	_wind_mats.clear()
	_landmark_entries.clear()
	_weather_ctrl = null
	_current_era_id = ""
	if is_instance_valid(_era_root):
		_era_root.free()
		_era_root = null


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
		var packed := WorldResourceManager.shared().acquire(res_path, WorldResourceManager.TIER_2_ACTIVE_REGION) as PackedScene
		if packed != null:
			inst = packed.instantiate() as Node3D
	if inst == null:
		var abs_path := ProjectSettings.globalize_path(res_path)
		if FileAccess.file_exists(abs_path):
			var doc := GLTFDocument.new()
			var st := GLTFState.new()
			if doc.append_from_file(abs_path, st) == OK:
				inst = doc.generate_scene(st) as Node3D
	if inst != null:
		_glb_template_cache[res_path] = inst
		return inst.duplicate()
	return null


func _get_woodcut_mat_for_slot(slot_name: String, era_id: String, accent_col: Color) -> Material:
	var pal: Dictionary = ERA_TERRAIN_PALETTES.get(era_id, ERA_TERRAIN_PALETTES["stredovek"])
	var low_n := slot_name.to_lower()
	var key := "%s|%s|%s" % [era_id, low_n, accent_col.to_html(false)]
	if _kit_mat_cache.has(key):
		return _kit_mat_cache[key]

	var mat := StandardMaterial3D.new()
	mat.roughness = 0.84
	mat.metallic = 0.02
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mat.normal_scale = 0.75

	if "window_glow" in low_n or "beacon" in low_n or "glow" in low_n:
		mat.albedo_color = Color(1.0, 0.84, 0.42)
		mat.emission_enabled = true
		mat.emission = Color(1.0, 0.72, 0.24)
		mat.emission_energy_multiplier = 1.75
		mat.roughness = 0.35
	elif "dark_arch" in low_n:
		mat.albedo_color = Color(0.06, 0.045, 0.038)
		mat.roughness = 0.96
	elif "banner" in low_n:
		mat.albedo_color = Color(0.56, 0.19, 0.15) if era_id == "rim" else Color(0.66, 0.14, 0.12)
		mat.roughness = 0.88 if era_id == "rim" else 0.84
	elif "turquoise" in low_n:
		mat.albedo_texture = Toon.tex("res://assets/textures/regional_env/egypt_sandstone_frieze_albedo.png")
		mat.normal_enabled = true
		mat.normal_texture = Toon.tex("res://assets/textures/regional_env/egypt_sandstone_frieze_normal.png")
		mat.albedo_color = Color(0.18, 0.64, 0.66)
		mat.uv1_scale = Vector3(2.4, 2.4, 2.4)
		mat.roughness = 0.50
		mat.metallic = 0.08
	elif "bronze" in low_n:
		mat.albedo_color = Color(0.56, 0.38, 0.18)
		mat.metallic = 0.74
		mat.roughness = 0.38
	elif "gold" in low_n:
		mat.albedo_color = Color(0.92, 0.74, 0.28)
		mat.metallic = 0.76
		mat.roughness = 0.32
	elif "steel" in low_n:
		mat.albedo_color = Color(0.32, 0.35, 0.40)
		mat.metallic = 0.68
		mat.roughness = 0.44
	elif "sandstone_frieze" in low_n:
		mat.albedo_texture = Toon.tex("res://assets/textures/regional_env/egypt_sandstone_frieze_albedo.png")
		mat.normal_enabled = true
		mat.normal_texture = Toon.tex("res://assets/textures/regional_env/egypt_sandstone_frieze_normal.png")
		mat.albedo_color = Color(0.98, 0.94, 0.88)
		mat.uv1_scale = Vector3(2.6, 2.6, 2.6)
		mat.roughness = 0.80
	elif "limestone" in low_n:
		mat.albedo_texture = Toon.tex("res://assets/textures/regional_env/egypt_limestone_blocks_albedo.png")
		mat.normal_enabled = true
		mat.normal_texture = Toon.tex("res://assets/textures/regional_env/egypt_limestone_blocks_normal.png")
		mat.albedo_color = Color(0.76, 0.70, 0.58)
		mat.uv1_scale = Vector3(3.2, 3.2, 3.2)
		mat.roughness = 0.86
	elif "mudbrick" in low_n:
		mat.albedo_texture = Toon.tex("res://assets/textures/regional_env/egypt_mudbrick_albedo.png")
		mat.normal_enabled = true
		mat.normal_texture = Toon.tex("res://assets/textures/regional_env/egypt_mudbrick_normal.png")
		mat.albedo_color = Color(0.78, 0.69, 0.58)
		mat.uv1_scale = Vector3(3.2, 3.2, 3.2)
		mat.roughness = 0.92
	elif "travertine" in low_n:
		mat.albedo_texture = Toon.tex("res://assets/textures/regional_env/rome_travertine_albedo.png")
		mat.normal_enabled = true
		mat.normal_texture = Toon.tex("res://assets/textures/regional_env/rome_travertine_normal.png")
		mat.albedo_color = Color(0.74, 0.69, 0.61)
		mat.uv1_scale = Vector3(3.0, 3.0, 3.0)
		mat.roughness = 0.85
	elif "terracotta" in low_n:
		mat.albedo_texture = Toon.tex("res://assets/textures/regional_env/rome_terracotta_roof_albedo.png")
		mat.normal_enabled = true
		mat.normal_texture = Toon.tex("res://assets/textures/regional_env/rome_terracotta_roof_normal.png")
		if era_id == "rim":
			mat.albedo_color = Color(0.70, 0.61, 0.54)
			mat.roughness = 0.88
			mat.normal_scale = 0.85
		else:
			mat.albedo_color = Color(0.96, 0.90, 0.86)
			mat.roughness = 0.78
		mat.uv1_scale = Vector3(2.8, 2.8, 2.8)
	elif "slate" in low_n:
		mat.albedo_texture = Toon.tex("res://assets/textures/regional_env/bohemia_slate_roof_albedo.png")
		mat.normal_enabled = true
		mat.normal_texture = Toon.tex("res://assets/textures/regional_env/bohemia_slate_roof_normal.png")
		mat.albedo_color = Color(0.94, 0.94, 0.96)
		mat.uv1_scale = Vector3(2.6, 2.6, 2.6)
		mat.roughness = 0.72
	elif "foliage" in low_n:
		mat.albedo_texture = Toon.tex("res://assets/map/tree_foliage.png")
		mat.albedo_color = (pal.get("foliage_tint", Color(0.24, 0.44, 0.20)) as Color).lightened(0.45)
		mat.uv1_scale = Vector3(2.2, 2.2, 2.2)
		mat.roughness = 0.88
	elif "roof" in low_n:
		if era_id == "rim":
			mat.albedo_texture = Toon.tex("res://assets/textures/regional_env/rome_terracotta_roof_albedo.png")
			mat.normal_enabled = true
			mat.normal_texture = Toon.tex("res://assets/textures/regional_env/rome_terracotta_roof_normal.png")
			mat.albedo_color = Color(0.70, 0.61, 0.54)
			mat.roughness = 0.88
			mat.normal_scale = 0.85
			mat.uv1_scale = Vector3(2.6, 2.6, 2.6)
		else:
			mat.albedo_texture = Toon.tex("res://assets/textures/map_landmarks/map_roof_woodcut_ink.png")
			mat.albedo_color = (pal.get("roof_tint", Color(0.68, 0.24, 0.18)) as Color).lightened(0.38)
			mat.uv1_scale = Vector3(2.0, 2.0, 2.0)
	elif "wood" in low_n:
		mat.albedo_texture = Toon.tex("res://assets/textures/map_landmarks/map_wood_woodcut_ink.png")
		mat.albedo_color = Color(0.64, 0.46, 0.30)
		mat.uv1_scale = Vector3(2.0, 2.0, 2.0)
	elif "rock" in low_n or "crag" in low_n or "cliff" in low_n:
		if era_id == "antika":
			mat.albedo_texture = Toon.tex("res://assets/textures/environments/egypt_stage1/egypt_bedrock_strata_albedo.png")
			mat.normal_enabled = true
			mat.normal_texture = Toon.tex("res://assets/textures/environments/egypt_stage1/egypt_bedrock_strata_normal.png")
			mat.albedo_color = Color(0.86, 0.72, 0.52)
			mat.uv1_scale = Vector3(2.8, 2.8, 2.8)
			mat.roughness = 0.88
		elif era_id == "pravek_ua":
			mat.albedo_texture = Toon.tex("res://assets/textures/terrain/pravek_steppe_rock_albedo.png")
			mat.normal_enabled = true
			mat.normal_texture = Toon.tex("res://assets/textures/terrain/pravek_steppe_rock_normal.png")
			mat.albedo_color = Color(0.86, 0.84, 0.78)
			mat.uv1_scale = Vector3(2.4, 2.4, 2.4)
			mat.roughness = 0.94
		else:
			mat.albedo_texture = Toon.tex("res://assets/textures/terrain/rome_apennine_rock_albedo.png")
			mat.normal_enabled = true
			mat.normal_texture = Toon.tex("res://assets/textures/terrain/rome_apennine_rock_normal.png")
			mat.albedo_color = (pal.get("slope", Color(0.46, 0.43, 0.38)) as Color).lightened(0.32)
			mat.uv1_scale = Vector3(2.0, 2.0, 2.0)
			mat.roughness = 0.94
	elif "sand" in low_n and not ("sandstone" in low_n):
		mat.albedo_texture = Toon.tex("res://assets/textures/regional_env/egypt_desert_sand_albedo.png")
		mat.normal_enabled = true
		mat.normal_texture = Toon.tex("res://assets/textures/regional_env/egypt_desert_sand_normal.png")
		mat.albedo_color = Color(0.94, 0.86, 0.68)
		mat.uv1_scale = Vector3(3.4, 3.4, 3.4)
	elif "brick" in low_n:
		if era_id == "rim":
			mat.albedo_texture = Toon.tex("res://assets/textures/regional_env/rome_brick_opus_albedo.png")
			mat.normal_enabled = true
			mat.normal_texture = Toon.tex("res://assets/textures/regional_env/rome_brick_opus_normal.png")
			mat.albedo_color = Color(0.76, 0.69, 0.62)
			mat.roughness = 0.90
			mat.uv1_scale = Vector3(3.6, 3.6, 3.6)
		elif era_id == "prohibicia":
			mat.albedo_texture = Toon.tex("res://assets/textures/regional_env/chicago_brick_facade_albedo.png")
			mat.normal_enabled = true
			mat.normal_texture = Toon.tex("res://assets/textures/regional_env/chicago_brick_facade_normal.png")
			mat.albedo_color = Color(0.92, 0.84, 0.80)
			mat.uv1_scale = Vector3(3.6, 3.6, 3.6)
		else:
			mat.albedo_texture = Toon.tex("res://assets/textures/map_landmarks/map_stone_woodcut_ink.png")
			mat.albedo_color = Color(0.68, 0.38, 0.30)
			mat.uv1_scale = Vector3(3.8, 3.8, 3.8)
	elif "sandstone" in low_n:
		mat.albedo_texture = Toon.tex("res://assets/textures/regional_env/egypt_limestone_blocks_albedo.png")
		mat.normal_enabled = true
		mat.normal_texture = Toon.tex("res://assets/textures/regional_env/egypt_limestone_blocks_normal.png")
		mat.albedo_color = Color(0.80, 0.68, 0.46).lerp(accent_col, 0.05)
		mat.roughness = 0.92
		mat.uv1_scale = Vector3(3.2, 3.2, 3.2)
	elif "marble" in low_n:
		mat.albedo_texture = Toon.tex("res://assets/textures/regional_env/rome_marble_fluted_albedo.png")
		mat.normal_enabled = true
		mat.normal_texture = Toon.tex("res://assets/textures/regional_env/rome_marble_fluted_normal.png")
		mat.albedo_color = Color(0.76, 0.72, 0.65)
		mat.uv1_scale = Vector3(2.8, 2.8, 2.8)
		mat.roughness = 0.78
	elif "stone" in low_n:
		if era_id == "prohibicia":
			mat.albedo_texture = Toon.tex("res://assets/textures/regional_env/chicago_artdeco_stone_albedo.png")
			mat.normal_enabled = true
			mat.normal_texture = Toon.tex("res://assets/textures/regional_env/chicago_artdeco_stone_normal.png")
			mat.albedo_color = Color(0.84, 0.82, 0.78)
		elif era_id == "rim":
			mat.albedo_texture = Toon.tex("res://assets/textures/regional_env/rome_travertine_albedo.png")
			mat.normal_enabled = true
			mat.normal_texture = Toon.tex("res://assets/textures/regional_env/rome_travertine_normal.png")
			mat.albedo_color = Color(0.77, 0.71, 0.63)
			mat.roughness = 0.86
		elif era_id == "stredovek":
			mat.albedo_texture = Toon.tex("res://assets/textures/regional_env/bohemia_masonry_albedo.png")
			mat.normal_enabled = true
			mat.normal_texture = Toon.tex("res://assets/textures/regional_env/bohemia_masonry_normal.png")
			mat.albedo_color = Color(0.84, 0.80, 0.75)
		else:
			mat.albedo_texture = Toon.tex("res://assets/textures/map_landmarks/map_stone_woodcut_ink.png")
			mat.albedo_color = (pal.get("stone_tint", Color(0.70, 0.62, 0.50)) as Color).lerp(accent_col, 0.08)
		mat.uv1_scale = Vector3(3.2, 3.2, 3.2)
	else:
		mat.albedo_texture = Toon.tex("res://assets/textures/map_landmarks/map_deco_facade_ink.png")
		mat.albedo_color = accent_col.lightened(0.28)
		mat.uv1_scale = Vector3(2.0, 2.0, 2.0)

	_kit_mat_cache[key] = mat
	return mat


func _apply_woodcut_kit_materials(node: Node, era_id: String, accent_col: Color) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			var scount := mi.mesh.get_surface_count()
			for si in range(scount):
				var surf_mat := mi.get_active_material(si)
				var sname := surf_mat.resource_name if surf_mat != null else ""
				if sname.is_empty():
					sname = mi.name
				mi.set_surface_override_material(si, _get_woodcut_mat_for_slot(sname, era_id, accent_col))
	for ch in node.get_children():
		_apply_woodcut_kit_materials(ch, era_id, accent_col)


func _spawn_kit(kit_key: String, pos: Vector3, rot_y: float, sc: Vector3, parent_n: Node3D, era_id: String, accent_col: Color = Color(0.92, 0.78, 0.44)) -> Node3D:
	var path := str(KIT_PATHS.get(kit_key, ""))
	var inst := _load_glb_kit(path)
	if inst == null:
		return null
	inst.position = pos
	inst.rotation.y = rot_y
	inst.scale = sc
	_apply_woodcut_kit_materials(inst, era_id, accent_col)
	parent_n.add_child(inst)
	return inst


func release_era_cache() -> void:
	for k in _glb_template_cache.keys():
		var nd = _glb_template_cache[k]
		if is_instance_valid(nd):
			nd.queue_free()
	_glb_template_cache.clear()
	_anim_water.clear()
	_anim_fog.clear()
	_wildlife_actors.clear()
	_wind_mats.clear()
	_landmark_entries.clear()
	_weather_ctrl = null
	_current_era_id = ""
	if is_instance_valid(_era_root):
		_era_root.queue_free()
		_era_root = null


func set_era(era_id: String, encounters: Array = []) -> void:
	var enc_sig := "%s|%d" % [era_id, encounters.size()]
	if _current_era_id == enc_sig and is_instance_valid(_era_root):
		return
	var steps := begin_staged_era_build(era_id, encounters)
	while step_staged_era_build():
		pass
	_staged_build_steps.clear()
	_staged_build_idx = 0


func get_era_build_steps(era_id: String, encounters: Array = []) -> Array[Dictionary]:
	return _build_era_step_list(era_id, encounters)


func begin_staged_era_build(era_id: String, encounters: Array = []) -> Array[Dictionary]:
	var enc_sig := "%s|%d" % [era_id, encounters.size()]
	if _current_era_id == enc_sig and is_instance_valid(_era_root) and _staged_build_steps.is_empty():
		return []
	_staged_build_era_sig = enc_sig
	_staged_build_steps = _build_era_step_list(era_id, encounters)
	_staged_build_idx = 0
	return _staged_build_steps.duplicate(false)


func step_staged_era_build() -> bool:
	if _staged_build_idx >= _staged_build_steps.size():
		_staged_build_steps.clear()
		_staged_build_idx = 0
		return false
	var step: Dictionary = _staged_build_steps[_staged_build_idx]
	var cb: Variant = step.get("callable", Callable())
	if cb is Callable and (cb as Callable).is_valid():
		(cb as Callable).call()
	_staged_build_idx += 1
	if _staged_build_idx >= _staged_build_steps.size():
		_staged_build_steps.clear()
		_staged_build_idx = 0
		return false
	return true


func is_staged_build_complete() -> bool:
	return _staged_build_idx >= _staged_build_steps.size()


func _build_era_step_list(era_id: String, encounters: Array) -> Array[Dictionary]:
	var enc_sig := "%s|%d" % [era_id, encounters.size()]
	var state := {"pts": [] as Array[Vector3]}
	var steps: Array[Dictionary] = []

	steps.append({
		"phase": "Preparing terrain & sky...",
		"callable": func() -> void:
			if _active_era != "" and _active_era != era_id:
				for k in _glb_template_cache.keys():
					var nd = _glb_template_cache[k]
					if is_instance_valid(nd):
						nd.queue_free()
				_glb_template_cache.clear()
			_current_era_id = enc_sig
			_active_era = era_id
			_egypt_metrics.clear()
			_world_metrics.clear()
			_antika_road_polylines.clear()
			_anim_water.clear()
			_anim_fog.clear()
			_wildlife_actors.clear()
			_wind_mats.clear()
			_last_biome_metrics.clear()
			_landmark_entries.clear()
			_weather_ctrl = null
			if is_instance_valid(_era_root):
				_era_root.queue_free()

			_era_root = Node3D.new()
			_era_root.name = "EraDiorama_%s" % era_id
			_world_root.add_child(_era_root)

			_static_env = Node3D.new()
			_static_env.name = "StaticEnv"
			_era_root.add_child(_static_env)

			_wind_root = Node3D.new()
			_wind_root.name = "WindAnimatedEnv"
			_era_root.add_child(_wind_root)

			_landmarks_root = Node3D.new()
			_landmarks_root.name = "LandmarksRoot"
			_era_root.add_child(_landmarks_root)

			_weather_ctrl = RegionWeatherController.new()
			_weather_ctrl.name = "RegionWeatherController"
			_era_root.add_child(_weather_ctrl)
			_weather_ctrl.configure_era(era_id, _world_w(era_id), _world_d(era_id))

			_apply_era_atmosphere(era_id)
			var pts := _compute_world_points(era_id, encounters)
			if era_id == "pravek_ua":
				_pravek_pad_pts.clear()
				for p in pts:
					_pravek_pad_pts.append(Vector2(p.x, p.z))
				_compute_pravek_bridge_anchor(pts)
				# Re-sample encounter heights AFTER bridge approach grading so riverside stations sit flush!
				for pi in range(pts.size()):
					var pp: Vector3 = pts[pi]
					pts[pi] = Vector3(pp.x, _sample_terrain_h("pravek_ua", pp.x, pp.z), pp.z)
			state["pts"] = pts
	})

	if not _is_expanded_world(era_id):
		steps.append({
			"phase": "Sculpting regional relief...",
			"callable": func() -> void:
				var pts: Array[Vector3] = state["pts"]
				_build_relief_terrain(era_id)
				_build_horizon_landforms(era_id, pts)
		})

	if era_id == "pravek_ua":
		steps.append({
			"phase": "Carving river & ancient roads...",
			"callable": func() -> void:
				var pts: Array[Vector3] = state["pts"]
				_build_pravek_river_and_roads(pts)
		})
		steps.append({
			"phase": "Populating steppe & woodland...",
			"callable": func() -> void:
				var pts: Array[Vector3] = state["pts"]
				_build_pravek_biome(pts)
		})
		steps.append({
			"phase": "Placing settlements & wildlife...",
			"callable": func() -> void:
				var pts: Array[Vector3] = state["pts"]
				_build_pravek_encounters_and_wildlife(pts, encounters)
		})
	else:
		steps.append({
			"phase": "Building landmarks & routes...",
			"callable": func() -> void:
				var pts: Array[Vector3] = state["pts"]
				match era_id:
					"antika":
						_build_antika_world(pts, encounters)
					"rim":
						_build_rim_world(pts, encounters)
					"vikings":
						_world_metrics = VikingCampaignWorldBuilder.build_world(_static_env, _anim_water, pts, Callable(self, "_load_glb_kit"), RIVER_WATER_SHADER)
					"inca", "samurai", "pacific", "england_industrial", "japan_1945", "usa_2027":
						_world_metrics = ExpansionCampaignWorldBuilders.build_world(era_id, _static_env, _anim_water, pts, Callable(self, "_load_glb_kit"), RIVER_WATER_SHADER, OCEAN_WATER_SHADER)
					"stredovek":
						_build_stredovek_world(pts, encounters)
					"prohibicia":
						_build_prohibicia_world(pts, encounters)
					_:
						_build_pravek_world(pts, encounters)
		})

	steps.append({
		"phase": "Merging static geometry...",
		"callable": func() -> void:
			MeshBatchHelper.merge_static_meshes(_static_env, false, "diorama_static_v5_" + era_id)
	})

	steps.append({
		"phase": "Finalizing regional diorama...",
		"callable": func() -> void:
			var landmarks_batch := Node3D.new()
			landmarks_batch.name = "LandmarksStaticBatch"
			_era_root.add_child(landmarks_batch)
			MeshBatchHelper.merge_named_subtrees(_landmarks_root, "VignetteStatic", landmarks_batch, true, "diorama_landmarks_v1_" + era_id)
			reset_camera(true)
	})

	return steps


func _is_expanded_world(era_id: String = _active_era) -> bool:
	return era_id == "antika" or era_id == "rim"


func _world_w(era_id: String = _active_era) -> float:
	if era_id == "rim":
		return RomeCampaignWorldBuilder.WORLD_W
	if era_id == "pravek_ua":
		return PRAVEK_WORLD_W
	if era_id == "vikings":
		return VikingCampaignWorldBuilder.WORLD_W
	if ExpansionCampaignWorldBuilders.supports_era(era_id):
		return ExpansionCampaignWorldBuilders.WORLD_W
	return EgyptCampaignWorldBuilder.WORLD_W if era_id == "antika" else WORLD_W


func _world_d(era_id: String = _active_era) -> float:
	if era_id == "rim":
		return RomeCampaignWorldBuilder.WORLD_D
	if era_id == "pravek_ua":
		return PRAVEK_WORLD_D
	if era_id == "vikings":
		return VikingCampaignWorldBuilder.WORLD_D
	if ExpansionCampaignWorldBuilders.supports_era(era_id):
		return ExpansionCampaignWorldBuilders.WORLD_D
	return EgyptCampaignWorldBuilder.WORLD_D if era_id == "antika" else WORLD_D


func _min_zoom(era_id: String = _active_era) -> float:
	return CampaignCameraConfig.get_min_zoom(era_id)


func _max_zoom(era_id: String = _active_era) -> float:
	return CampaignCameraConfig.get_max_zoom(era_id)


func _default_zoom(era_id: String = _active_era) -> float:
	return CampaignCameraConfig.get_default_zoom(era_id)


func _apply_era_atmosphere(era_id: String) -> void:
	var pal: Dictionary = ERA_TERRAIN_PALETTES.get(era_id, ERA_TERRAIN_PALETTES["stredovek"])
	if _sky_mat != null:
		_sky_mat.sky_top_color = pal["sky_top"]
		_sky_mat.sky_horizon_color = pal["sky_horizon"]
		_sky_mat.ground_horizon_color = Color(0.62, 0.48, 0.32) if era_id == "antika" else (pal["fog"] as Color)
		_sky_mat.ground_bottom_color = Color(0.42, 0.30, 0.18) if era_id == "antika" else (pal["low"] as Color).darkened(0.55)
	if _env != null:
		_env.tonemap_mode = Environment.TONE_MAPPER_ACES
		# ACES tonemap_white MUST stay at 6.0 (never 1.0) to avoid blinding white clipped rocks & marble!
		_env.tonemap_white = 6.0
		if era_id == "pravek_ua":
			_env.fog_light_color = Color(0.76, 0.72, 0.62)
			_env.fog_density = 0.0021
			_env.ambient_light_energy = 0.36
			_env.tonemap_exposure = 1.00
		elif era_id == "antika":
			_env.fog_light_color = Color(0.70, 0.56, 0.38)
			_env.fog_density = 0.0020
			_env.ambient_light_energy = 0.40
			_env.tonemap_exposure = 0.94
		elif era_id == "rim":
			_env.fog_light_color = Color(0.74, 0.68, 0.58)
			_env.fog_density = 0.0026
			_env.ambient_light_energy = 0.38
			_env.tonemap_exposure = 0.98
		else:
			_env.fog_light_color = pal["fog"]
			_env.fog_density = 0.0075
			_env.ambient_light_energy = minf(float(pal["ambient_energy"]), 0.52)
			_env.tonemap_exposure = 0.96
		_env.glow_enabled = false
	if is_instance_valid(_focus_light):
		_focus_light.light_energy = 0.45 if era_id == "antika" else 0.55
	if _sun != null:
		_sun.light_color = pal["sun"]
		if era_id == "pravek_ua":
			_sun.light_energy = 1.48
			_sun.rotation_degrees = Vector3(-31.0, 38.0, 0.0)
		elif era_id == "antika":
			_sun.light_energy = 1.06
			_sun.rotation_degrees = Vector3(-28.0, 38.0, 0.0)
		elif era_id == "rim":
			_sun.light_energy = 1.42
			_sun.rotation_degrees = Vector3(-30.0, 42.0, 0.0)
		else:
			_sun.light_energy = float(pal["sun_energy"])
			_sun.rotation_degrees = Vector3(-44.0, 28.0, 0.0)
		var dist_mult := clampf(float(_get_eff_gfx().get("shadow_distance_mult", 1.0)), 0.5, 1.5)
		_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if (_is_expanded_world(era_id) or era_id == "pravek_ua") else DirectionalLight3D.SHADOW_ORTHOGONAL
		_sun.directional_shadow_max_distance = _get_era_base_shadow_dist(era_id) * dist_mult


func get_pan_bounds(zoom_val: float = -1.0) -> Rect2:
	var z := _cam_zoom_target if zoom_val < 0.0 else zoom_val
	var ww := _world_w()
	var wd := _world_d()
	var min_z_ref := _min_zoom()
	var half_vis_x := clampf(11.5 / maxf(min_z_ref, z), 4.5, ww * 0.42)
	var half_vis_z := clampf(6.8 / maxf(min_z_ref, z), 2.8, wd * 0.42)
	var max_x := maxf(2.5, ww * 0.48 - half_vis_x)
	var max_z := maxf(2.0, wd * 0.46 - half_vis_z)
	if _active_era == "antika":
		# Asymmetric bounds tuned to oblique camera so all 10 pins, Nile & 3 oases remain reachable
		# while _cam.position NEVER clips into North (-98), East/West (±150), or South (+148+) cliffs!
		var zoom_t_a := clampf((z - 0.14) / 2.2, 0.0, 1.0)
		var z_scale_a := lerpf(1.22, 1.32, zoom_t_a)
		var cam_z_off_a := (BASE_CAM_Z_BACK * z_scale_a) / maxf(0.12, z)
		max_x = clampf(ww * 0.44 - half_vis_x * 0.22, 92.0, 110.0)
		var min_z_n := -52.0
		var max_z_s := clampf(130.0 - cam_z_off_a, 24.0, 48.0)
		return Rect2(-max_x, min_z_n, max_x * 2.0, max_z_s - min_z_n)
	elif _active_era == "rim":
		# Allow reaching westernmost Ostia harbor and easternmost Capitoline across the expanded 206x130 map
		max_x = maxf(ww * 0.42, ww * 0.49 - half_vis_x * 0.35)
		max_z = maxf(wd * 0.36, wd * 0.47 - half_vis_z * 0.38)
	return Rect2(-max_x, -max_z, max_x * 2.0, max_z * 2.0)


func _clamp_pan(p: Vector2, zoom_val: float) -> Vector2:
	var b := get_pan_bounds(zoom_val)
	return Vector2(clampf(p.x, b.position.x, b.end.x), clampf(p.y, b.position.y, b.end.y))


func pan_by_screen_delta(delta_px: Vector2) -> void:
	var sz := size
	var vw := maxf(640.0, sz.x if sz.x > 64.0 else 1366.0)
	var world_per_px := (24.0 / maxf(_min_zoom(), _cam_zoom)) / vw
	var next_p := _cam_pan_target - Vector2(delta_px.x, delta_px.y) * world_per_px * 0.72
	_cam_pan_target = _clamp_pan(next_p, _cam_zoom_target)
	if UiMotion.is_reduced_motion():
		_cam_pan = _cam_pan_target
		if not _in_cam_apply:
			_apply_camera_transform()


func zoom_by_step(steps: float) -> void:
	var step_sz := CampaignCameraConfig.get_zoom_step(_active_era, _cam_zoom_target)
	set_camera_zoom(_cam_zoom_target + steps * step_sz, UiMotion.is_reduced_motion())


func set_camera_zoom(z: float, instant: bool = false) -> void:
	_cam_zoom_target = clampf(z, _min_zoom(), _max_zoom())
	_cam_pan_target = _clamp_pan(_cam_pan_target, _cam_zoom_target)
	if instant or UiMotion.is_reduced_motion():
		_cam_zoom = _cam_zoom_target
		_cam_pan = _cam_pan_target
		if not _in_cam_apply:
			_apply_camera_transform()


func set_camera_pan(pan: Vector2, instant: bool = false) -> void:
	_cam_pan_target = _clamp_pan(pan, _cam_zoom_target)
	if instant or UiMotion.is_reduced_motion():
		_cam_pan = _cam_pan_target
		if not _in_cam_apply:
			_apply_camera_transform()


func focus_landmark(enc_idx: int, instant: bool = false) -> void:
	if enc_idx < 0 or enc_idx >= _landmark_entries.size():
		return
	var wpos: Vector3 = _landmark_entries[enc_idx]["world_pos"]
	set_camera_pan(Vector2(wpos.x, wpos.z), instant)


func reset_camera(instant: bool = false) -> void:
	_cam_zoom_target = _default_zoom()
	_cam_pan_target = Vector2.ZERO
	if instant or UiMotion.is_reduced_motion():
		_cam_zoom = _cam_zoom_target
		_cam_pan = _cam_pan_target
		if not _in_cam_apply:
			_apply_camera_transform()


func get_camera_state() -> Dictionary:
	return {
		"pan": _cam_pan,
		"pan_target": _cam_pan_target,
		"zoom": _cam_zoom,
		"zoom_target": _cam_zoom_target,
		"default_zoom": _default_zoom(),
		"min_zoom": _min_zoom(),
		"max_zoom": _max_zoom(),
		"bounds": get_pan_bounds(_cam_zoom_target),
		"world_w": _world_w(),
		"world_d": _world_d(),
	}


func get_egypt_world_metrics() -> Dictionary:
	return _egypt_metrics.duplicate(true)


func get_world_metrics() -> Dictionary:
	return _world_metrics.duplicate(true)


func get_route_screen_polylines() -> Array:
	var out: Array = []
	if not _is_expanded_world(_active_era) or _antika_road_polylines.is_empty():
		return out
	if not is_instance_valid(_cam) or _viewport == null:
		return out
	var vp_sz := Vector2(_viewport.size)
	if vp_sz.x <= 1.0 or vp_sz.y <= 1.0:
		return out
	var my_sz := size
	var sx := (my_sz.x / vp_sz.x) if my_sz.x > 1.0 else 1.0
	var sy := (my_sz.y / vp_sz.y) if my_sz.y > 1.0 else 1.0
	for seg in _antika_road_polylines:
		var pts_out := PackedVector2Array()
		for wpt in (seg as Array):
			var target_w: Vector3 = (wpt as Vector3) + Vector3(0.0, 0.25, 0.0)
			if _cam.is_position_behind(target_w):
				continue
			var sp := _cam.unproject_position(target_w)
			pts_out.append(Vector2(sp.x * sx, sp.y * sy))
		out.append(pts_out)
	return out


func get_landmark_world_positions() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for e in _landmark_entries:
		out.append(e["world_pos"] as Vector3)
	return out


static func _get_era_base_shadow_dist(era_id: String) -> float:
	if era_id == "antika":
		return 240.0
	if era_id == "pravek_ua":
		return 165.0
	if era_id == "rim":
		return 215.0
	return 85.0


static func _p6_hash2(ix: float, iz: float) -> float:
	var n := sin(ix * 127.1 + iz * 311.7) * 43758.5453123
	return n - floor(n)


static func _p6_vnoise(x: float, z: float) -> float:
	var ix: float = floorf(x)
	var iz: float = floorf(z)
	var fx: float = x - ix
	var fz: float = z - iz
	var ux: float = fx * fx * (3.0 - 2.0 * fx)
	var uz: float = fz * fz * (3.0 - 2.0 * fz)
	var a := _p6_hash2(ix, iz)
	var b := _p6_hash2(ix + 1.0, iz)
	var c := _p6_hash2(ix, iz + 1.0)
	var d := _p6_hash2(ix + 1.0, iz + 1.0)
	return lerpf(lerpf(a, b, ux), lerpf(c, d, ux), uz)


static func _p6_fbm(x: float, z: float) -> float:
	var v := 0.0
	var amp := 0.5
	var freq := 1.0
	for _o in range(3):
		v += amp * _p6_vnoise(x * freq, z * freq)
		var nx := x * 0.80 - z * 0.60
		var nz := x * 0.60 + z * 0.80
		x = nx + 13.7
		z = nz - 9.2
		freq *= 2.07
		amp *= 0.48
	return v


static func _p6_ridged(x: float, z: float) -> float:
	var v := 0.0
	var amp := 0.58
	var freq := 1.0
	for _o in range(3):
		var r := 1.0 - absf(_p6_vnoise(x * freq, z * freq) * 2.0 - 1.0)
		v += amp * (r * r)
		var nx := x * 0.78 - z * 0.62
		var nz := x * 0.62 + z * 0.78
		x = nx - 11.4
		z = nz + 7.9
		freq *= 2.13
		amp *= 0.46
	return v


func apply_graphics_quality(cfg: Dictionary) -> void:
	_gfx_cfg = cfg.duplicate()
	if not is_instance_valid(_viewport) or DisplayServer.get_name() == "headless":
		return
	var msaa_lvl := clampi(int(cfg.get("msaa_3d", 0)), 0, 2)
	_viewport.msaa_3d = msaa_lvl as Viewport.MSAA
	var aniso_lvl := clampi(int(cfg.get("anisotropy_level", 2)), 0, 4)
	_viewport.anisotropic_filtering_level = aniso_lvl as Viewport.AnisotropicFiltering
	var sq := clampi(int(cfg.get("shadow_quality", 2)), 0, 3)
	var dist_mult := clampf(float(cfg.get("shadow_distance_mult", 1.0)), 0.5, 1.5)
	if is_instance_valid(_sun):
		_sun.shadow_enabled = (sq > 0)
		_sun.directional_shadow_max_distance = _get_era_base_shadow_dist(_active_era) * dist_mult
		_sun.shadow_bias = 0.08
		_sun.shadow_normal_bias = 1.8
		_sun.shadow_blur = 2.0 if sq == 1 else (1.3 if sq == 2 else 0.9)
	if is_instance_valid(_cam):
		var draw_mult := clampf(float(cfg.get("draw_dist_mult", 1.0)), 0.5, 1.5)
		_cam.far = 750.0 * draw_mult


func _get_eff_gfx() -> Dictionary:
	if _gfx_cfg.is_empty():
		return GraphicsQuality.get_preset_config("auto")
	return _gfx_cfg


func _apply_camera_transform() -> void:
	if not is_instance_valid(_cam):
		return
	var z := maxf(0.12, _cam_zoom)
	if absf(z - _last_cam_zoom) < 0.0001 and _cam_pan.distance_squared_to(_last_cam_pan) < 0.000001:
		return
	# Hard clamp pan at current interpolated zoom so spring smoothing never overshoots into border cliffs
	_cam_pan = _clamp_pan(_cam_pan, z)
	var base_y := 0.65 if _is_expanded_world(_active_era) else 0.25
	var look_pt := Vector3(_cam_pan.x, base_y, _cam_pan.y)
	var h_scale := 1.0
	var z_scale := 1.0
	if _active_era == "antika":
		# Lower, cinematic oblique 3D camera angle showcasing pyramids, palm silhouettes, and terrain elevation
		var zoom_t := clampf((z - 0.14) / 2.2, 0.0, 1.0)
		h_scale = lerpf(0.66, 0.44, zoom_t)
		z_scale = lerpf(1.22, 1.32, zoom_t)
	elif _is_expanded_world(_active_era):
		var zoom_t := clampf((z - 0.14) / 2.2, 0.0, 1.0)
		h_scale = lerpf(1.06, 0.78, zoom_t)
	var cand_pos := look_pt + Vector3(0.0, (BASE_CAM_HEIGHT * h_scale) / z, (BASE_CAM_Z_BACK * z_scale) / z)
	var terrain_y_at_cam := 0.0
	if _active_era == "rim":
		terrain_y_at_cam = RomeCampaignWorldBuilder.sample_height(cand_pos.x, cand_pos.z, [])
	elif _active_era == "antika":
		terrain_y_at_cam = EgyptCampaignWorldBuilder.sample_height(cand_pos.x, cand_pos.z, [])
	else:
		terrain_y_at_cam = _sample_terrain_h(_active_era, cand_pos.x, cand_pos.z)
	var next_cam_pos := CampaignCameraConfig.compute_safe_camera_pos(
		_active_era, look_pt, z, BASE_CAM_HEIGHT, BASE_CAM_Z_BACK, h_scale, z_scale, terrain_y_at_cam
	)
	if _active_era == "antika":
		# Hard containment strictly inside the 4 surrounding desert mountain escarpments
		next_cam_pos.x = clampf(next_cam_pos.x, -134.0, 134.0)
		next_cam_pos.z = clampf(next_cam_pos.z, -84.0, 132.0)
		var ant_cam_floor := EgyptCampaignWorldBuilder.sample_height(next_cam_pos.x, next_cam_pos.z, []) + 9.0
		next_cam_pos.y = maxf(next_cam_pos.y, ant_cam_floor)
	_cam.position = next_cam_pos
	_cam.look_at(look_pt, Vector3.UP)
	_last_cam_zoom = z
	_last_cam_pan = _cam_pan
	_last_cam_pos = _cam.position
	if not _in_cam_apply:
		_in_cam_apply = true
		camera_updated.emit()
		_in_cam_apply = false


func get_landmark_projection(enc_idx: int) -> Dictionary:
	if not is_instance_valid(_cam) or _viewport == null:
		return {"visible": false, "pos": Vector2(-99999.0, -99999.0)}
	if enc_idx < 0 or enc_idx >= _landmark_entries.size():
		return {"visible": false, "pos": Vector2(-99999.0, -99999.0)}
	if not _in_cam_apply:
		_apply_camera_transform()
	var wpos: Vector3 = _landmark_entries[enc_idx]["world_pos"]
	var target_w := wpos + Vector3(0.0, 0.14, 0.0)
	if _cam.is_position_behind(target_w):
		return {"visible": false, "pos": Vector2(-99999.0, -99999.0)}
	var vp_sz := Vector2(_viewport.size)
	if vp_sz.x <= 1.0 or vp_sz.y <= 1.0:
		return {"visible": false, "pos": Vector2(-99999.0, -99999.0)}
	var sp := _cam.unproject_position(target_w)
	var my_sz := size
	var scaled_sp := Vector2(sp.x * (my_sz.x / vp_sz.x), sp.y * (my_sz.y / vp_sz.y)) if (my_sz.x > 1.0 and my_sz.y > 1.0) else sp
	return {"visible": true, "pos": scaled_sp}


func get_landmark_screen_pos(enc_idx: int) -> Vector2:
	var proj := get_landmark_projection(enc_idx)
	if not bool(proj.get("visible", false)):
		return Vector2(-1000.0, -1000.0)
	return proj.get("pos", Vector2(-1000.0, -1000.0)) as Vector2


func set_stage_progress(unlocked_max_idx: int, era_cleared: bool) -> void:
	var BridgeBuilder := preload("res://scripts/world/regional_river_bridge_builder.gd")
	BridgeBuilder.apply_bridge_progress(_era_root, unlocked_max_idx, era_cleared)


func update_landmark_visuals(hovered_idx: int, selected_idx: int, states: Array) -> void:
	var max_unlocked := 0
	var all_completed := not states.is_empty()
	for i in range(_landmark_entries.size()):
		var entry: Dictionary = _landmark_entries[i]
		var loc := entry.get("vignette") as EncounterLocation3D
		var st: Dictionary = states[i] if i < states.size() and states[i] is Dictionary else {}
		var is_completed := bool(st.get("completed", false))
		var is_unlocked := bool(st.get("unlocked", i == 0))
		if is_unlocked:
			max_unlocked = maxi(max_unlocked, i)
		if not is_completed:
			all_completed = false
		var is_sel := (i == selected_idx)
		var is_hov := (i == hovered_idx)
		if is_instance_valid(loc):
			loc.set_visual_state(is_sel, is_hov, is_unlocked, is_completed)

	set_stage_progress(max_unlocked, all_completed)

	var focus_idx := hovered_idx if (hovered_idx >= 0 and hovered_idx < _landmark_entries.size()) else selected_idx
	if focus_idx >= 0 and focus_idx < _landmark_entries.size():
		_focus_light_target = (_landmark_entries[focus_idx]["world_pos"] as Vector3) + Vector3(0.0, 2.5, 0.7)


func _compute_world_points(era_id: String, encounters: Array) -> Array[Vector3]:
	var is_expanded := _is_expanded_world(era_id)
	var is_pravek := (era_id == "pravek_ua")
	var ww := _world_w(era_id)
	var wd := _world_d(era_id)
	var spread_x := (PRAVEK_WORLD_W - 14.0) if is_pravek else ((ww - 10.0) if is_expanded else 35.0)
	var spread_z := (PRAVEK_WORLD_D - 14.0) if is_pravek else ((wd - 10.0) if is_expanded else 20.5)
	var min_sep := 19.5 if era_id == "antika" else (12.5 if is_pravek else (7.6 if is_expanded else MIN_LANDMARK_SEP))
	var clamp_x := (PRAVEK_WORLD_W * 0.44) if is_pravek else ((ww * 0.45) if is_expanded else 17.2)
	var clamp_z := (PRAVEK_WORLD_D * 0.42) if is_pravek else ((wd * 0.43) if is_expanded else 10.0)
	var pts2d: Array[Vector2] = []
	for i in range(encounters.size()):
		var st: Dictionary = encounters[i]
		var uv: Vector2 = st.get("map_uv", Vector2(0.15 + float(i) * 0.08, 0.5))
		var wx := (uv.x - 0.5) * spread_x
		var wz := (uv.y - 0.50) * spread_z
		pts2d.append(Vector2(wx, wz))

	for _it in range(8):
		for i in range(pts2d.size()):
			for j in range(i + 1, pts2d.size()):
				var diff := pts2d[j] - pts2d[i]
				var d := diff.length()
				if d < min_sep:
					var push_dir := diff.normalized() if d > 0.01 else Vector2(1.0, 0.35).normalized()
					var overlap := (min_sep - d) * 0.52
					pts2d[i] -= push_dir * overlap
					pts2d[j] += push_dir * overlap
			pts2d[i].x = clampf(pts2d[i].x, -clamp_x, clamp_x)
			pts2d[i].y = clampf(pts2d[i].y, -clamp_z, clamp_z)

	if era_id == "pravek_ua":
		_pravek_pad_pts.clear()
		for p2 in pts2d:
			_pravek_pad_pts.append(p2)
	var pts: Array[Vector3] = []
	for p2 in pts2d:
		var wy := _sample_terrain_h(era_id, p2.x, p2.y)
		if is_expanded:
			wy = maxf(0.24, wy)
		pts.append(Vector3(p2.x, wy, p2.y))
	# Second pass: finalize heights against flattened terrain pads so plinths and pin projections match exactly
	if era_id == "rim":
		for i in range(pts.size()):
			var p := pts[i]
			pts[i] = Vector3(p.x, maxf(0.36, RomeCampaignWorldBuilder.sample_height(p.x, p.z, pts)), p.z)
	elif era_id == "antika":
		for i in range(pts.size()):
			var p := pts[i]
			pts[i] = Vector3(p.x, maxf(0.24, EgyptCampaignWorldBuilder.sample_height(p.x, p.z, pts)), p.z)
	return pts


func _river_center_x(era_id: String, z: float) -> float:
	if era_id == "pravek_ua":
		var base_x := -21.0 + sin(z * 0.095 - 0.3) * 4.2
		# P8-13: keep z <= 24.0 bit-identical (preserves bridge & valley), then curve smoothly SE around southern bluffs
		if z > 24.0:
			base_x += smoothstep(24.0, 56.0, z) * 14.5
		return base_x
	if era_id == "stredovek":
		return 1.6 + sin(z * 0.24 + 0.4) * 2.2
	if era_id == "antika":
		return EgyptCampaignWorldBuilder.nile_center_x(z)
	if era_id == "rim":
		return RomeCampaignWorldBuilder.tiber_center_x(z)
	return 13.8 + sin(z * 0.18) * 1.2


func _sample_terrain_h(era_id: String, x: float, z: float) -> float:
	if era_id == "antika":
		return EgyptCampaignWorldBuilder.sample_height(x, z, [])
	if era_id == "rim":
		return RomeCampaignWorldBuilder.sample_height(x, z, [])
	if era_id == "vikings":
		return VikingCampaignWorldBuilder.sample_height(x, z)
	if ExpansionCampaignWorldBuilders.supports_era(era_id):
		return ExpansionCampaignWorldBuilders.sample_height(era_id, x, z)
	var h := 0.22 + 0.15 * sin(x * 0.20) * cos(z * 0.24) + 0.08 * cos(x * 0.45 - z * 0.35)
	var edge_d := maxf(absf(x) / (WORLD_W * 0.52), absf(z) / (WORLD_D * 0.52))
	var rim_ridge := smoothstep(0.78, 1.35, edge_d) * (2.6 + 0.75 * absf(sin(x * 0.32 + z * 0.28)))
	h += rim_ridge

	if era_id == "pravek_ua":
		var p_edge_d := maxf(absf(x) / (PRAVEK_WORLD_W * 0.52), absf(z) / (PRAVEK_WORLD_D * 0.52))
		# Domain-warped macro undulating hills & eroded ridges (~10x perceived elevation variety!)
		var warp_x := x + (_p6_fbm(x * 0.045, z * 0.045) - 0.5) * 9.5
		var warp_z := z + (_p6_fbm(x * 0.045 + 17.0, z * 0.045 - 11.0) - 0.5) * 9.5
		var rolling := (_p6_fbm(warp_x * 0.055, warp_z * 0.055) - 0.34) * 3.8
		var ridges := _p6_ridged(warp_x * 0.048, warp_z * 0.048) * 2.6
		var micro := (_p6_vnoise(x * 0.19, z * 0.19) - 0.5) * 0.42
		var ph := 0.42 + rolling + ridges * 0.65 + micro
		# Dramatic outer perimeter mountain escarpment with irregular ridged peaks
		var rim_noise := 0.65 + _p6_ridged(x * 0.052 + 3.1, z * 0.052 - 2.4) * 1.15
		ph += smoothstep(0.74, 1.34, p_edge_d) * (6.2 * rim_noise)
		# 5 sculpted West -> East topographic zones
		var highland_bump := smoothstep(-11.0, 3.0, x) * (1.0 - smoothstep(12.0, 26.0, x)) * (1.85 + _p6_ridged(x * 0.09, z * 0.09) * 1.45)
		var east_shelf := smoothstep(20.0, 44.0, x) * (1.1 + _p6_fbm(x * 0.07, z * 0.07) * 1.4)
		# Dramatic organic northern rocky massif (multi-peak ridged erosion)
		var north_mask := smoothstep(-10.0, -25.0, z)
		var north_peaks := (4.8 + _p6_ridged(x * 0.068 - 1.5, z * 0.072 + 4.2) * 6.8) * north_mask
		var west_spur_d := Vector2((x + 11.0) / 11.5, (z + 16.0) / 6.2).length()
		var west_spur := (1.0 - smoothstep(0.15, 1.15, west_spur_d)) * (3.4 + _p6_ridged(x * 0.11, z * 0.11) * 2.4)
		ph += highland_bump + east_shelf + north_peaks + west_spur
		# Sculpted Desna river basin with natural plunge pool, rocky waterfall headwall & elevated northern gorge (P8-13)
		var rx := _river_center_x(era_id, z)
		var rdist := absf(x - rx)
		if z >= -19.2:
			# Main lower Desna valley (100% preserved south of -15.0; widened plunge pool basin in [-19.2, -14.8])
			if rdist < 6.4:
				var basin_w := 1.0 - smoothstep(1.3, 6.4, rdist)
				ph = lerpf(ph, 0.22, basin_w * 0.85)
			if rdist < 3.4:
				ph -= (1.0 - smoothstep(0.95, 3.4, rdist)) * 0.92
			# Receiving plunge pool at base of northern waterfall (z ~ -18.0)
			if z < -14.6:
				var pool_t := 1.0 - smoothstep(-19.2, -14.6, z)
				var pool_r := 1.0 - smoothstep(1.2, 5.8, rdist)
				ph = lerpf(ph, -0.52, pool_t * pool_r * 0.92)
			# Subtle southern exit flanking bluffs framing the southeast canyon bend (z > 28.0)
			if z > 28.0 and rdist > 3.6 and rdist < 13.5:
				var bluff_z := smoothstep(28.0, 46.0, z)
				var bluff_r := smoothstep(3.6, 7.2, rdist) * (1.0 - smoothstep(9.5, 13.5, rdist))
				ph += bluff_z * bluff_r * 2.4
			ph = maxf(-0.56 if z < -14.6 else -0.34, ph)
		elif z >= -22.2:
			# Waterfall rocky headwall cliff rising steeply from plunge pool (-0.50m) up to carved lip (3.40m)
			var wall_t := smoothstep(-19.2, -22.2, z)
			var lip_notch := 1.0 - smoothstep(1.4, 3.8, rdist)
			var lip_h := lerpf(-0.46, 3.12, wall_t)
			var cliff_sh_w := smoothstep(1.9, 5.2, rdist) * (1.0 - smoothstep(6.2, 11.5, rdist))
			var target_wall_h := lerpf(ph + 1.4, lip_h, lip_notch)
			ph = lerpf(ph, target_wall_h, maxf(lip_notch * 0.96, 0.0)) + cliff_sh_w * 2.15 * wall_t
			ph = maxf(-0.54, ph)
		else:
			# Elevated northern highland gorge feeding the waterfall lip (z < -22.2)
			var up_t := clampf((-z - 22.2) / 16.5, 0.0, 1.0)
			var stream_bed := lerpf(3.05, 3.98, up_t)
			var gorge_cut := 1.0 - smoothstep(1.5, 3.8, rdist)
			var gorge_wall := smoothstep(2.6, 6.2, rdist) * (1.0 - smoothstep(7.5, 12.5, rdist))
			ph = lerpf(ph, stream_bed, gorge_cut * 0.94) + gorge_wall * 2.85
			ph = maxf(2.90, ph)
		# Smoothly grade bridge approach embankments so BOTH riverbanks meet the timber deck flush (zero burial, zero gap)
		if _pravek_bridge_pos.x > -500.0:
			var dx_b := x - _pravek_bridge_pos.x
			var dz_b := z - _pravek_bridge_pos.z
			var bfx := _pravek_bridge_dir.x
			var bfz := _pravek_bridge_dir.z
			var along_b := absf(dx_b * bfx + dz_b * bfz)
			var perp_b := absf(-dx_b * bfz + dz_b * bfx)
			if along_b >= 1.65 and along_b <= 8.8 and perp_b <= 4.4:
				var w_in := smoothstep(1.65, 1.98, along_b)
				var w_out := 1.0 - smoothstep(3.80, 8.8, along_b)
				var w_along := w_in * w_out
				var w_perp := 1.0 - smoothstep(1.45, 4.4, perp_b)
				var w_br := w_along * w_perp
				ph = lerpf(ph, _pravek_bridge_deck_y - 0.035, w_br)
		# Smooth encounter landmark pads so monuments sit firmly grounded
		for pp in _pravek_pad_pts:
			var pd := Vector2(x - pp.x, z - pp.y).length()
			if pd < 5.0:
				var pw := 1.0 - smoothstep(2.0, 5.0, pd)
				ph = lerpf(ph, clampf(ph, 0.28, 1.65), pw)
		return ph
	elif era_id == "stredovek":
		var rx := _river_center_x(era_id, z)
		var rdist := absf(x - rx)
		if rdist < 1.85:
			h -= (1.0 - smoothstep(0.45, 1.85, rdist)) * 0.52
		h += 0.45 * smoothstep(-3.0, -14.0, z) + 0.22 * maxf(0.0, sin(x * 0.38 - 0.6) * cos(z * 0.34))
		h = maxf(-0.26, h)
	elif era_id == "antika":
		var rx := _river_center_x(era_id, z)
		var rdist := absf(x - rx)
		if rdist < 2.05:
			h -= (1.0 - smoothstep(0.45, 2.05, rdist)) * 0.54
		if z < -9.5:
			h -= smoothstep(-9.5, -15.5, z) * 0.42
		# Sculpted wind-carved Sahara dunes & outer sandstone ridge shelves
		var dune_wave := sin(x * 0.38 + cos(z * 0.28) * 1.4) * 0.24 + 0.16 * absf(sin(x * 0.58 - z * 0.22))
		var flank_ridge := smoothstep(7.5, 17.0, rdist) * 0.46
		h += dune_wave + flank_ridge
		h = maxf(-0.26, h)
	elif era_id == "rim":
		if x < -9.0:
			h -= smoothstep(-9.0, -18.0, x) * 0.64
		h += 0.52 * smoothstep(5.0, 18.0, x) + 0.22 * maxf(0.0, sin(x * 0.28) * sin(z * 0.30))
		h = maxf(-0.28, h)
	elif era_id == "prohibicia":
		h = 0.24 + 0.12 * smoothstep(-6.0, -14.0, z)
		var shore_x := 11.2 + sin(z * 0.28) * 1.8 - smoothstep(2.0, 9.0, z) * 4.2
		h -= smoothstep(shore_x - 1.8, shore_x + 1.4, x) * 0.48
		h = maxf(-0.24, h)
	return h


func _sample_biome_color(era_id: String, x: float, z: float, y: float) -> Color:
	var fertile := 0.0
	var highland := clampf((y - 0.55) / 1.4, 0.0, 1.0)
	var ao := clampf(0.88 + y * 0.14, 0.72, 1.08)
	if era_id == "antika":
		var rdist := absf(x - _river_center_x("antika", z))
		fertile = clampf(1.0 - smoothstep(1.3, 4.4, rdist), 0.0, 1.0)
		if z < -9.0:
			fertile = maxf(fertile, 0.65)
		highland = maxf(highland, smoothstep(7.2, 16.5, rdist) * 0.85)
	elif era_id == "rim":
		fertile = clampf(1.0 - smoothstep(2.0, 11.5, x), 0.0, 1.0) * 0.68
		highland = maxf(highland, smoothstep(4.5, 16.0, x))
	elif era_id == "stredovek":
		var rdist := absf(x - _river_center_x("stredovek", z))
		fertile = clampf(1.0 - smoothstep(1.2, 7.5, rdist), 0.0, 1.0) * 0.82
	elif era_id == "pravek_ua":
		var rdist := absf(x - _river_center_x("pravek_ua", z))
		var gravel_bank := 1.0 - smoothstep(1.9, 5.2, rdist)
		var east_forest := smoothstep(10.0, 28.0, x)
		var rock_highland := smoothstep(-8.0, 4.0, x) * (1.0 - smoothstep(10.0, 22.0, x)) * 0.78
		rock_highland = maxf(rock_highland, clampf((y - 1.35) / 2.2, 0.0, 1.0))
		ao = clampf(0.96 - east_forest * 0.12 + clampf(y * 0.04, 0.0, 0.10), 0.78, 1.06)
		return Color(east_forest, rock_highland, ao, gravel_bank)
	return Color(fertile, highland, ao, 1.0)


func _build_relief_terrain(era_id: String) -> void:
	var is_pravek := (era_id == "pravek_ua")
	var cols := 144 if is_pravek else 116
	var rows := 96 if is_pravek else 78
	var tw := PRAVEK_TERRAIN_W if is_pravek else TERRAIN_W
	var td := PRAVEK_TERRAIN_D if is_pravek else TERRAIN_D
	# Precompute (cols+1) x (rows+1) heights & biome colors ONCE (4x fewer GDScript noise evals, identical mesh!)
	var stride := cols + 1
	var v_count := stride * (rows + 1)
	var heights := PackedFloat32Array()
	heights.resize(v_count)
	var colors := PackedColorArray()
	colors.resize(v_count)
	var inv_c := 1.0 / float(cols)
	var inv_r := 1.0 / float(rows)
	for r in range(rows + 1):
		var v := float(r) * inv_r
		var z := (v - 0.5) * td
		var row_off := r * stride
		for c in range(stride):
			var u := float(c) * inv_c
			var x := (u - 0.5) * tw
			var y := _sample_terrain_h(era_id, x, z)
			heights[row_off + c] = y
			colors[row_off + c] = _sample_biome_color(era_id, x, z, y)

	var verts := PackedVector3Array()
	verts.resize(v_count)
	var uvs := PackedVector2Array()
	uvs.resize(v_count)
	var normals := PackedVector3Array()
	normals.resize(v_count)
	var dx := tw * inv_c
	var dz := td * inv_r
	for r in range(rows + 1):
		var v := float(r) * inv_r
		var z := (v - 0.5) * td
		var row_off := r * stride
		var r_prev := maxi(0, r - 1) * stride
		var r_next := mini(rows, r + 1) * stride
		for c in range(stride):
			var u := float(c) * inv_c
			var x := (u - 0.5) * tw
			var idx := row_off + c
			verts[idx] = Vector3(x, heights[idx], z)
			uvs[idx] = Vector2(u, v)
			var c_prev := maxi(0, c - 1)
			var c_next := mini(cols, c + 1)
			var hx_diff := heights[row_off + c_next] - heights[row_off + c_prev]
			var hz_diff := heights[r_next + c] - heights[r_prev + c]
			var sx := dx * float(c_next - c_prev)
			var sz := dz * float(r_next - r_prev)
			normals[idx] = Vector3(-hx_diff / maxf(0.001, sx), 1.0, -hz_diff / maxf(0.001, sz)).normalized()

	var indices := PackedInt32Array()
	indices.resize(rows * cols * 6)
	var ii := 0
	for r in range(rows):
		var r0 := r * stride
		var r1 := r0 + stride
		for c in range(cols):
			var i00 := r0 + c
			var i10 := i00 + 1
			var i01 := r1 + c
			var i11 := i01 + 1
			indices[ii] = i00; indices[ii + 1] = i10; indices[ii + 2] = i11
			indices[ii + 3] = i00; indices[ii + 4] = i11; indices[ii + 5] = i01
			ii += 6

	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = normals
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_COLOR] = colors
	arr[Mesh.ARRAY_INDEX] = indices
	var terrain_mesh := ArrayMesh.new()
	terrain_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)

	var terrain := MeshInstance3D.new()
	terrain.name = "TriplanarReliefTerrain"
	# Terrain uses smooth normals + directional sun + AO; keeping terrain cast_shadow OFF eliminates self-shadow acne stripes while keeping crisp object shadows!
	terrain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	terrain.mesh = terrain_mesh

	var pal: Dictionary = ERA_TERRAIN_PALETTES.get(era_id, ERA_TERRAIN_PALETTES["stredovek"])
	var tmat := ShaderMaterial.new()
	tmat.shader = CAMPAIGN_TERRAIN_SHADER
	if era_id == "antika":
		var k_sand := CampaignAssetRegistry.get_ground_texture("antika", "main")
		tmat.set_shader_parameter("tex_low", Toon.tex("res://assets/textures/regional_env/egypt_nile_fertile_albedo.png"))
		tmat.set_shader_parameter("tex_mid", k_sand if k_sand != null else Toon.tex("res://assets/textures/regional_env/egypt_desert_sand_albedo.png"))
		tmat.set_shader_parameter("tex_slope", Toon.tex("res://assets/textures/environments/egypt_stage1/egypt_bedrock_strata_albedo.png"))
		tmat.set_shader_parameter("norm_low", Toon.tex("res://assets/textures/regional_env/egypt_nile_fertile_normal.png"))
		tmat.set_shader_parameter("norm_mid", Toon.tex("res://assets/textures/regional_env/egypt_desert_sand_normal.png"))
		tmat.set_shader_parameter("norm_slope", Toon.tex("res://assets/textures/environments/egypt_stage1/egypt_bedrock_strata_normal.png"))
	elif era_id == "rim":
		var k_earth := CampaignAssetRegistry.get_ground_texture("rim", "main")
		tmat.set_shader_parameter("tex_low", k_earth if k_earth != null else Toon.tex("res://assets/textures/regional_env/rome_tuscan_grass_albedo.png"))
		tmat.set_shader_parameter("tex_mid", k_earth if k_earth != null else Toon.tex("res://assets/map/outer_grass.png"))
		tmat.set_shader_parameter("tex_slope", Toon.tex("res://assets/textures/terrain/rome_apennine_rock_albedo.png"))
		tmat.set_shader_parameter("norm_low", Toon.tex("res://assets/textures/regional_env/rome_tuscan_grass_normal.png"))
		tmat.set_shader_parameter("norm_mid", Toon.tex("res://assets/textures/regional_env/rome_tuscan_grass_normal.png"))
		tmat.set_shader_parameter("norm_slope", Toon.tex("res://assets/textures/terrain/rome_apennine_rock_normal.png"))
	elif era_id == "pravek_ua":
		var k_steppe := CampaignAssetRegistry.get_ground_texture("pravek_ua", "main")
		var k_soil := CampaignAssetRegistry.get_ground_texture("pravek_ua", "secondary")
		tmat.set_shader_parameter("tex_low", k_steppe if k_steppe != null else Toon.tex("res://assets/textures/regional_env/rome_tuscan_grass_albedo.png"))
		tmat.set_shader_parameter("tex_mid", k_soil if k_soil != null else Toon.tex("res://assets/map/outer_grass.png"))
		tmat.set_shader_parameter("tex_slope", Toon.tex("res://assets/textures/terrain/pravek_steppe_rock_albedo.png"))
		tmat.set_shader_parameter("norm_low", Toon.tex("res://assets/textures/regional_env/rome_tuscan_grass_normal.png"))
		tmat.set_shader_parameter("norm_mid", Toon.tex("res://assets/textures/regional_env/rome_tuscan_grass_normal.png"))
		tmat.set_shader_parameter("norm_slope", Toon.tex("res://assets/textures/terrain/pravek_steppe_rock_normal.png"))
	else:
		var k_main := CampaignAssetRegistry.get_ground_texture(era_id, "main")
		tmat.set_shader_parameter("tex_low", k_main if k_main != null else Toon.tex("res://assets/map/map_ground.png"))
		tmat.set_shader_parameter("tex_mid", Toon.tex("res://assets/map/outer_grass.png"))
		tmat.set_shader_parameter("tex_slope", Toon.tex("res://assets/textures/terrain/rome_apennine_rock_albedo.png"))
		tmat.set_shader_parameter("norm_low", Toon.tex("res://assets/textures/regional_env/rome_tuscan_grass_normal.png"))
		tmat.set_shader_parameter("norm_mid", Toon.tex("res://assets/textures/regional_env/chicago_artdeco_stone_normal.png"))
		tmat.set_shader_parameter("norm_slope", Toon.tex("res://assets/textures/terrain/rome_apennine_rock_normal.png"))
	tmat.set_shader_parameter("col_water_bed", pal["water_bed"])
	tmat.set_shader_parameter("col_low", pal["low"])
	tmat.set_shader_parameter("col_mid", pal["mid"])
	tmat.set_shader_parameter("col_high", pal["high"])
	tmat.set_shader_parameter("col_slope", pal["slope"])
	tmat.set_shader_parameter("tex_scale", 0.165 if era_id == "pravek_ua" else 0.14)
	tmat.set_shader_parameter("water_level", 0.02)
	tmat.set_shader_parameter("ridge_height", 1.55)
	tmat.set_shader_parameter("ink_strength", 0.28 if era_id == "pravek_ua" else (0.16 if era_id != "prohibicia" else 0.08))
	tmat.set_shader_parameter("normal_strength", 1.85 if era_id == "pravek_ua" else 0.85)
	tmat.set_shader_parameter("pravek_biome_mode", 1.0 if era_id == "pravek_ua" else 0.0)
	terrain.material_override = tmat
	_era_root.add_child(terrain)


func _build_horizon_landforms(era_id: String, _pts: Array[Vector3]) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = era_id.hash() + 77
	var ring_spots: Array[Vector2] = []
	var is_pravek := (era_id == "pravek_ua")
	var rx_min := (PRAVEK_WORLD_W * 0.52) if is_pravek else 24.0
	var rx_max := (PRAVEK_WORLD_W * 0.64) if is_pravek else 34.0
	var rz_min := (PRAVEK_WORLD_D * 0.52) if is_pravek else 16.0
	var rz_max := (PRAVEK_WORLD_D * 0.66) if is_pravek else 23.0
	for i in range(20):
		var a := float(i) * TAU / 20.0 + rng.randf_range(-0.08, 0.08)
		var rx := cos(a) * rng.randf_range(rx_min, rx_max)
		var rz := sin(a) * rng.randf_range(rz_min, rz_max)
		if era_id == "rim" and rx < -13.0:
			continue
		if era_id == "prohibicia" and rx > 14.0 and rz > 2.0:
			continue
		ring_spots.append(Vector2(rx, rz))

	for idx in range(ring_spots.size()):
		var p2 := ring_spots[idx]
		var hy := _sample_terrain_h(era_id, p2.x, p2.y) - 0.18
		if era_id == "antika":
			var sc := rng.randf_range(1.6, 2.7)
			_spawn_kit("mesa", Vector3(p2.x, hy, p2.y), rng.randf() * TAU, Vector3(sc, sc * rng.randf_range(0.9, 1.35), sc), _static_env, era_id)
		elif era_id == "prohibicia":
			if hy > 0.08 and (p2.y < -4.0 or p2.x < -14.0):
				var th := rng.randf_range(1.4, 2.3)
				_spawn_kit("chicago_tower", Vector3(p2.x, hy, p2.y), rng.randf_range(-0.3, 0.3), Vector3(1.1, th, 1.1), _static_env, era_id)
		else:
			var sc_c := rng.randf_range(1.8, 3.0)
			var sc_v := Vector3(sc_c, sc_c * rng.randf_range(1.0, 1.5), sc_c)
			if is_pravek:
				var crag_aabb := CampaignAssetRegistry.get_glb_local_aabb(str(KIT_PATHS.get("crag", "")))
				var ch_h := _sample_terrain_h(era_id, p2.x, p2.y)
				var min_ch := ch_h
				var hx := crag_aabb.size.x * 0.56 * sc_v.x
				var hz := crag_aabb.size.z * 0.56 * sc_v.z
				var rad_c := maxf(hx, hz)
				for ang_i in range(8):
					var aa := float(ang_i) * (TAU / 8.0)
					min_ch = minf(min_ch, _sample_terrain_h(era_id, p2.x + cos(aa) * rad_c, p2.y + sin(aa) * rad_c))
				var bury_c := 1.45
				var extra_sy := maxf(0.0, (ch_h - min_ch + bury_c) / maxf(0.5, crag_aabb.size.y))
				sc_v.y += extra_sy
				var crag_y := min_ch - bury_c - crag_aabb.position.y * sc_v.y
				var crag_n := _spawn_kit("crag", Vector3(p2.x, crag_y, p2.y), rng.randf() * TAU, sc_v, _static_env, era_id)
				if crag_n != null:
					crag_n.set_meta("grounding_exempt", "horizon_skirt_crag")
			else:
				_spawn_kit("crag", Vector3(p2.x, hy, p2.y), rng.randf() * TAU, sc_v, _static_env, era_id)

	if is_pravek:
		# Dramatic in-frame rocky highland mountain peaks anchoring the northern backdrop of Prehistoric Ukraine
		var ridge_specs := [
			{"x": -10.5, "z": -18.5, "sc": Vector3(3.1, 3.4, 2.8), "ry": 0.42},
			{"x": -1.5, "z": -21.0, "sc": Vector3(4.2, 4.6, 3.5), "ry": 1.18},
			{"x": 8.0, "z": -19.5, "sc": Vector3(3.8, 4.2, 3.2), "ry": 2.35},
			{"x": 16.5, "z": -22.5, "sc": Vector3(3.2, 3.3, 2.9), "ry": -0.75},
		]
		var r_crag_aabb := CampaignAssetRegistry.get_glb_local_aabb(str(KIT_PATHS.get("crag", "")))
		for rs in ridge_specs:
			var rx_p := float(rs["x"])
			var rz_p := float(rs["z"])
			var sc_r: Vector3 = rs["sc"] as Vector3
			var ch_r := _sample_terrain_h(era_id, rx_p, rz_p)
			var min_r := ch_r
			var rad_r := maxf(r_crag_aabb.size.x * 0.58 * sc_r.x, r_crag_aabb.size.z * 0.58 * sc_r.z)
			for ang_i in range(8):
				var aa := float(ang_i) * (TAU / 8.0)
				min_r = minf(min_r, _sample_terrain_h(era_id, rx_p + cos(aa) * rad_r, rz_p + sin(aa) * rad_r))
			var bury_r := 1.65
			sc_r.y += maxf(0.0, (ch_r - min_r + bury_r) / maxf(0.5, r_crag_aabb.size.y))
			var ry_h := min_r - bury_r - r_crag_aabb.position.y * sc_r.y
			var ridge_n := _spawn_kit("crag", Vector3(rx_p, ry_h, rz_p), float(rs["ry"]), sc_r, _static_env, era_id)
			if ridge_n != null:
				ridge_n.set_meta("grounding_exempt", "horizon_skirt_crag")
		# Soft sunlit atmospheric clouds drifting gently over the prehistoric steppe sky
		_spawn_era_sky_clouds(era_id, 14)


func _spawn_era_sky_clouds(era_id: String, base_count: int) -> void:
	var cloud_glb := CampaignAssetRegistry.load_glb_root("res://assets/models/environments/egypt_stage1/egypt_cloud_bank.glb")
	if cloud_glb == null:
		return
	var cloud_mesh: Mesh = null
	var st_nodes: Array[Node] = [cloud_glb]
	while not st_nodes.is_empty():
		var cur: Node = st_nodes.pop_back()
		if cur is MeshInstance3D and (cur as MeshInstance3D).mesh != null:
			cloud_mesh = (cur as MeshInstance3D).mesh
			break
		for ch in cur.get_children():
			st_nodes.append(ch)
	cloud_glb.free()
	if cloud_mesh == null:
		return
	var gfx := _get_eff_gfx()
	var dm := clampf(float(gfx.get("particle_budget_mult", 1.0)), 0.25, 1.35)
	var count := maxi(4, int(round(float(base_count) * dm)))
	var cmat := ShaderMaterial.new()
	var sh_p := "res://shaders/egypt_stage1_cloud.gdshader"
	if ResourceLoader.exists(sh_p):
		cmat.shader = load(sh_p)
		cmat.set_shader_parameter("col_lit", Color(1.0, 0.96, 0.88, 1.0))
		cmat.set_shader_parameter("col_shadow", Color(0.68, 0.74, 0.82, 1.0))
		cmat.set_shader_parameter("opacity", 0.34)
	var rng := RandomNumberGenerator.new()
	rng.seed = era_id.hash() + 6061
	for ci in range(count):
		var mi := MeshInstance3D.new()
		mi.name = "%sSkyCloud_%d" % [era_id, ci]
		mi.mesh = cloud_mesh
		mi.material_override = cmat
		# Place clouds along the distant scenic northern/outer rim so zero cloud edges clip the strategic camera!
		var a := float(ci) * TAU / float(maxi(1, count)) + rng.randf_range(-0.18, 0.18)
		var px := cos(a) * rng.randf_range(64.0, 86.0)
		var pz := sin(a) * rng.randf_range(44.0, 62.0)
		var py := rng.randf_range(16.0, 26.0)
		mi.position = Vector3(px, py, pz)
		mi.rotation.y = -a
		var sc := rng.randf_range(2.6, 4.4)
		mi.scale = Vector3(sc * rng.randf_range(1.1, 1.5), sc * 0.48, sc * rng.randf_range(0.85, 1.25))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.set_meta("wind_vel", rng.randf_range(0.45, 0.95))
		mi.set_meta("wrap_min_x", -94.0)
		mi.set_meta("wrap_max_x", 94.0)
		_era_root.add_child(mi)
		_anim_fog.append(mi)


func _compute_pravek_bridge_anchor(pts: Array[Vector3]) -> void:
	_pravek_bridge_pos = Vector3(-999.0, 0.0, -999.0)
	_pravek_bridge_dir = Vector3.RIGHT
	if pts.size() < 2:
		return
	var cross_idx := -1
	for ci in range(pts.size() - 1):
		var da := pts[ci].x - _river_center_x("pravek_ua", pts[ci].z)
		var db := pts[ci + 1].x - _river_center_x("pravek_ua", pts[ci + 1].z)
		if (da <= 0.0 and db >= 0.0) or (da >= 0.0 and db <= 0.0):
			cross_idx = ci
			break
	if cross_idx < 0:
		return
	var ca := pts[cross_idx]
	var cb := pts[cross_idx + 1]
	var t_lo := 0.0
	var t_hi := 1.0
	var f_lo := ca.x - _river_center_x("pravek_ua", ca.z)
	for _it in range(10):
		var t_mid := (t_lo + t_hi) * 0.5
		var px_m := lerpf(ca.x, cb.x, t_mid)
		var pz_m := lerpf(ca.z, cb.z, t_mid)
		var f_m := px_m - _river_center_x("pravek_ua", pz_m)
		if (f_lo <= 0.0 and f_m <= 0.0) or (f_lo >= 0.0 and f_m >= 0.0):
			t_lo = t_mid
			f_lo = f_m
		else:
			t_hi = t_mid
	var t_cross := (t_lo + t_hi) * 0.5
	var bz := lerpf(ca.z, cb.z, t_cross)
	var bx := _river_center_x("pravek_ua", bz)
	_pravek_bridge_pos = Vector3(bx, 0.0, bz)
	var span_v := cb - ca
	span_v.y = 0.0
	if span_v.length_squared() > 0.001:
		_pravek_bridge_dir = span_v.normalized()


func _build_smooth_catmull_roads(era_id: String, pts: Array[Vector3], road_col: Color, with_bridges: bool) -> void:
	if pts.size() < 2:
		return
	var ctrl_pts: Array[Vector3] = pts.duplicate()
	var pravek_bridge_placed := false
	var pravek_br_pos := Vector3.ZERO
	var pravek_br_dir := Vector3.RIGHT
	if era_id == "pravek_ua" and with_bridges and ctrl_pts.size() >= 2:
		if _pravek_bridge_pos.x < -500.0:
			_compute_pravek_bridge_anchor(ctrl_pts)
		var cross_idx := -1
		for ci in range(ctrl_pts.size() - 1):
			var da := ctrl_pts[ci].x - _river_center_x(era_id, ctrl_pts[ci].z)
			var db := ctrl_pts[ci + 1].x - _river_center_x(era_id, ctrl_pts[ci + 1].z)
			if (da <= 0.0 and db >= 0.0) or (da >= 0.0 and db <= 0.0):
				cross_idx = ci
				break
		if cross_idx >= 0 and _pravek_bridge_pos.x > -500.0:
			pravek_br_pos = Vector3(_pravek_bridge_pos.x, _pravek_bridge_deck_y, _pravek_bridge_pos.z)
			pravek_br_dir = _pravek_bridge_dir
			# Insert collinear entry/center/exit tangent points so road enters straight down the walking deck!
			var p_in := pravek_br_pos - pravek_br_dir * 3.8
			var p_out := pravek_br_pos + pravek_br_dir * 3.8
			ctrl_pts.insert(cross_idx + 1, p_out)
			ctrl_pts.insert(cross_idx + 1, pravek_br_pos)
			ctrl_pts.insert(cross_idx + 1, p_in)
			pravek_bridge_placed = true
			_spawn_prehistoric_log_ford(_pravek_bridge_pos, atan2(pravek_br_dir.x, pravek_br_dir.z) + PI * 0.5, pravek_br_dir)

	var road_samples: Array[Vector3] = []
	for i in range(ctrl_pts.size() - 1):
		var a := ctrl_pts[i]
		var b := ctrl_pts[i + 1]
		var p_prev := ctrl_pts[maxi(0, i - 1)]
		var p_next := ctrl_pts[mini(ctrl_pts.size() - 1, i + 2)]
		var segs := maxi(10, int(a.distance_to(b) * 3.0))
		for s in range(segs):
			var t := float(s) / float(segs)
			var p := _catmull_rom(p_prev, a, b, p_next, t)
			var base_py := maxf(0.10, _sample_terrain_h(era_id, p.x, p.z) + (0.065 if era_id == "pravek_ua" else 0.045))
			# Smoothly ramp road elevation right onto the timber bridge walking deck lips (top y=0.255m)
			if era_id == "pravek_ua" and _pravek_bridge_pos.x > -500.0:
				var d_br := Vector2(p.x - _pravek_bridge_pos.x, p.z - _pravek_bridge_pos.z).length()
				if d_br < 4.5:
					var rw := 1.0 - smoothstep(1.85, 4.50, d_br)
					base_py = lerpf(base_py, _pravek_bridge_deck_y - 0.012, rw)
			p.y = base_py
			road_samples.append(p)
	var last_p := ctrl_pts[ctrl_pts.size() - 1]
	last_p.y = maxf(0.10, _sample_terrain_h(era_id, last_p.x, last_p.z) + (0.065 if era_id == "pravek_ua" else 0.045))
	road_samples.append(last_p)
	if era_id == "pravek_ua":
		_antika_road_polylines = [road_samples.duplicate()]

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half_w := 0.80 if era_id == "pravek_ua" else 0.34
	var skirt_drop := 0.14
	var bridge_cooldown := 0

	# Precompute mitered shared perpendiculars and arc-length UVs for seamless curves & bank skirts
	var n_pts := road_samples.size()
	var perps: Array[Vector3] = []
	var arc_v: Array[float] = []
	perps.resize(n_pts)
	arc_v.resize(n_pts)
	var run_len := 0.0
	for k in range(n_pts):
		if k > 0:
			run_len += Vector2(road_samples[k].x - road_samples[k - 1].x, road_samples[k].z - road_samples[k - 1].z).length()
		arc_v[k] = run_len * 0.45
		var d_in := Vector3.ZERO
		var d_out := Vector3.ZERO
		if k > 0:
			d_in = road_samples[k] - road_samples[k - 1]
			d_in.y = 0.0
			if d_in.length_squared() > 0.00001:
				d_in = d_in.normalized()
		if k < n_pts - 1:
			d_out = road_samples[k + 1] - road_samples[k]
			d_out.y = 0.0
			if d_out.length_squared() > 0.00001:
				d_out = d_out.normalized()
		var tang := d_in + d_out
		if tang.length_squared() < 0.0001:
			tang = d_out if d_out.length_squared() > 0.0001 else (d_in if d_in.length_squared() > 0.0001 else Vector3.RIGHT)
		tang = tang.normalized()
		var base_p := Vector3(-tang.z, 0.0, tang.x)
		var m_scale := 1.0
		if d_in.length_squared() > 0.0001 and d_out.length_squared() > 0.0001:
			var p_in_v := Vector3(-d_in.z, 0.0, d_in.x)
			var cos_h := maxf(0.58, absf(base_p.dot(p_in_v)))
			m_scale = clampf(1.0 / cos_h, 1.0, 1.55)
		perps[k] = base_p * (half_w * m_scale)

	for i in range(n_pts - 1):
		var p0 := road_samples[i]
		var p1 := road_samples[i + 1]
		var dir := (p1 - p0)
		dir.y = 0.0
		if dir.length_squared() < 0.0001:
			continue
		dir = dir.normalized()
		# Suppress flat road quads strictly inside the timber bridge deck span (tuck ~0.36m under outer planks on BOTH sides!)
		if era_id == "pravek_ua" and _pravek_bridge_pos.x > -500.0:
			var rel_v := Vector2((p0.x + p1.x) * 0.5 - _pravek_bridge_pos.x, (p0.z + p1.z) * 0.5 - _pravek_bridge_pos.z)
			var br_fwd := Vector2(pravek_br_dir.x, pravek_br_dir.z).normalized()
			var br_side := Vector2(-br_fwd.y, br_fwd.x)
			var along_br := absf(rel_v.dot(br_fwd))
			var perp_br := absf(rel_v.dot(br_side))
			if along_br < 1.80 and perp_br < 1.45:
				continue
		var pr0 := perps[i]
		var pr1 := perps[i + 1]
		var v0 := arc_v[i]
		var v1 := arc_v[i + 1]
		var drop := Vector3(0.0, -skirt_drop, 0.0)
		var l0 := p0 - pr0
		var r0 := p0 + pr0
		var l1 := p1 - pr1
		var r1 := p1 + pr1
		if era_id == "pravek_ua":
			var d_b0 := Vector2(p0.x - _pravek_bridge_pos.x, p0.z - _pravek_bridge_pos.z).length()
			var d_b1 := Vector2(p1.x - _pravek_bridge_pos.x, p1.z - _pravek_bridge_pos.z).length()
			if d_b0 > 3.6:
				l0.y = maxf(l0.y, _sample_terrain_h(era_id, l0.x, l0.z) + 0.055)
				r0.y = maxf(r0.y, _sample_terrain_h(era_id, r0.x, r0.z) + 0.055)
			if d_b1 > 3.6:
				l1.y = maxf(l1.y, _sample_terrain_h(era_id, l1.x, l1.z) + 0.055)
				r1.y = maxf(r1.y, _sample_terrain_h(era_id, r1.x, r1.z) + 0.055)
		# +Y upward normal in Godot CW front-face winding
		st.set_uv(Vector2(0.0, v0)); st.add_vertex(l0)
		st.set_uv(Vector2(1.0, v1)); st.add_vertex(r1)
		st.set_uv(Vector2(1.0, v0)); st.add_vertex(r0)
		st.set_uv(Vector2(0.0, v0)); st.add_vertex(l0)
		st.set_uv(Vector2(0.0, v1)); st.add_vertex(l1)
		st.set_uv(Vector2(1.0, v1)); st.add_vertex(r1)
		if era_id == "pravek_ua":
			var ls0 := l0 * 1.0 + drop - pr0 * 0.16
			var ls1 := l1 * 1.0 + drop - pr1 * 0.16
			var rs0 := r0 * 1.0 + drop + pr0 * 0.16
			var rs1 := r1 * 1.0 + drop + pr1 * 0.16
			st.set_uv(Vector2(0.0, v0)); st.add_vertex(ls0)
			st.set_uv(Vector2(0.15, v1)); st.add_vertex(l1)
			st.set_uv(Vector2(0.15, v0)); st.add_vertex(l0)
			st.set_uv(Vector2(0.0, v0)); st.add_vertex(ls0)
			st.set_uv(Vector2(0.0, v1)); st.add_vertex(ls1)
			st.set_uv(Vector2(0.15, v1)); st.add_vertex(l1)

			st.set_uv(Vector2(0.85, v0)); st.add_vertex(r0)
			st.set_uv(Vector2(1.0, v1)); st.add_vertex(rs1)
			st.set_uv(Vector2(1.0, v0)); st.add_vertex(rs0)
			st.set_uv(Vector2(0.85, v0)); st.add_vertex(r0)
			st.set_uv(Vector2(0.85, v1)); st.add_vertex(r1)
			st.set_uv(Vector2(1.0, v1)); st.add_vertex(rs1)

		if with_bridges and era_id != "pravek_ua" and bridge_cooldown <= 0 and absf(p0.x - _river_center_x(era_id, p0.z)) < 0.85:
			bridge_cooldown = 10
			var yaw := atan2(dir.x, dir.z) + PI * 0.5
			var b_kit := "chicago_rail" if era_id == "prohibicia" else "medieval_bridge"
			_spawn_kit(b_kit, Vector3(p0.x, -0.04, p0.z), yaw, Vector3(0.75, 0.72, 0.72), _static_env, era_id)
		elif bridge_cooldown > 0:
			bridge_cooldown -= 1

	if era_id == "pravek_ua" and with_bridges and _pravek_bridge_pos.x > -500.0 and not pravek_bridge_placed:
		_spawn_prehistoric_log_ford(_pravek_bridge_pos, atan2(pravek_br_dir.x, pravek_br_dir.z) + PI * 0.5)

	st.generate_normals()
	var road_mi := MeshInstance3D.new()
	road_mi.name = "SmoothCatmullRoad"
	road_mi.mesh = st.commit()
	var rmat := StandardMaterial3D.new()
	if era_id == "pravek_ua":
		rmat.albedo_texture = Toon.tex("res://assets/campaigns/pravek_ua/environment/ground/pravek_ua_forest_soil.png")
		rmat.albedo_color = Color(0.88, 0.72, 0.50)
	else:
		rmat.albedo_texture = Toon.tex("res://assets/textures/map_landmarks/map_stone_woodcut_ink.png")
		rmat.albedo_color = road_col.lightened(0.20)
	rmat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	rmat.roughness = 0.90
	road_mi.material_override = rmat
	road_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_era_root.add_child(road_mi)


func _spawn_prehistoric_log_ford(pos: Vector3, yaw: float, br_dir: Vector3 = Vector3.RIGHT) -> void:
	## Sturdy Paleolithic arched timber river bridge with flat rectangular stone_base placeholders
	## removed and replaced by natural irregular riverside rock formations flanking both approaches.
	_pravek_bridge_pos = Vector3(pos.x, 0.0, pos.z)
	var fwd := Vector3(br_dir.x, 0.0, br_dir.z).normalized()
	if fwd.length_squared() < 0.001:
		fwd = Vector3.RIGHT
	var side_v := Vector3(-fwd.z, 0.0, fwd.x)

	var br_glb := CampaignAssetRegistry.load_glb_root("res://assets/campaigns/pravek_ua/environment/buildings/prv_river_timber_bridge.glb")
	if br_glb != null:
		br_glb.name = "PrehistoricTimberBridge"
		br_glb.set_meta("grounding_exempt", "bridge_span")
		br_glb.position = Vector3(pos.x, -0.02, pos.z)
		br_glb.rotation.y = yaw
		br_glb.scale = Vector3.ONE * 0.86
		# Remove flat untextured grey rectangular abutment cubes ("stone_base_*") from the GLB
		var q_nodes: Array[Node] = [br_glb]
		while not q_nodes.is_empty():
			var cur: Node = q_nodes.pop_back()
			if "stone_base" in cur.name.to_lower() and cur != br_glb:
				cur.visible = false
				if cur is GeometryInstance3D:
					(cur as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				continue
			for ch in cur.get_children():
				q_nodes.append(ch)
		_static_env.add_child(br_glb)
		# Place grounded natural irregular rock formations flanking west & east bridge entrances
		var rock_paths := [
			"res://assets/campaigns/pravek_ua/environment/rocks/rock_boulder_a.glb",
			"res://assets/campaigns/pravek_ua/environment/rocks/rock_slab_b.glb",
			"res://assets/campaigns/pravek_ua/environment/rocks/rock_cluster_c.glb",
		]
		var rng := RandomNumberGenerator.new()
		rng.seed = 40701
		var rock_grp := Node3D.new()
		rock_grp.name = "PrehistoricBridgeRocks"
		_static_env.add_child(rock_grp)
		var ri_idx := 0
		for end_sgn_v in [-1.0, 1.0]:
			var end_sgn: float = float(end_sgn_v)
			for lat_sgn_v in [-1.0, 1.0]:
				var lat_sgn: float = float(lat_sgn_v)
				var rp: Vector3 = pos + fwd * (end_sgn * 2.55) + side_v * (lat_sgn * 1.38)
				var rk_path: String = rock_paths[ri_idx % rock_paths.size()]
				var rk := CampaignAssetRegistry.load_glb_root(rk_path)
				if rk != null:
					rk.rotation = Vector3(rng.randf_range(-0.08, 0.08), rng.randf() * TAU, rng.randf_range(-0.08, 0.08))
					var sc := rng.randf_range(0.42, 0.62)
					var rk_sc := Vector3(sc * rng.randf_range(0.95, 1.25), sc * rng.randf_range(0.65, 0.92), sc * rng.randf_range(0.90, 1.20))
					rk.scale = rk_sc
					var rk_aabb := CampaignAssetRegistry.get_glb_local_aabb(rk_path)
					var ry := _sample_terrain_h("pravek_ua", rp.x, rp.z) - rk_aabb.position.y * rk_sc.y - 0.14
					rk.position = Vector3(rp.x, ry, rp.z)
					rock_grp.add_child(rk)
				ri_idx += 1
			# Low secondary river-bank slab tucked under outer shoulder (clear of road lane)
			var rp_low: Vector3 = pos + fwd * (end_sgn * 3.05) + side_v * (end_sgn * 1.62)
			var rk_sub := CampaignAssetRegistry.load_glb_root(rock_paths[1])
			if rk_sub != null:
				var sub_sc := Vector3(0.46, 0.28, 0.42)
				rk_sub.scale = sub_sc
				var sub_aabb := CampaignAssetRegistry.get_glb_local_aabb(rock_paths[1])
				rk_sub.position = Vector3(rp_low.x, _sample_terrain_h("pravek_ua", rp_low.x, rp_low.z) - sub_aabb.position.y * sub_sc.y - 0.16, rp_low.z)
				rk_sub.rotation.y = rng.randf() * TAU
				rock_grp.add_child(rk_sub)
			# Clean low transverse threshold log flush at bridge deck lip (perpendicular to walking lane)
			var tlog := MeshInstance3D.new()
			tlog.name = "BridgeThresholdLog_%s" % ("W" if end_sgn < 0.0 else "E")
			var lcyl := CylinderMesh.new()
			lcyl.top_radius = 0.095
			lcyl.bottom_radius = 0.10
			lcyl.height = 1.62
			lcyl.radial_segments = 10
			tlog.mesh = lcyl
			var rmat := StandardMaterial3D.new()
			rmat.albedo_color = Color(0.32, 0.22, 0.14)
			rmat.roughness = 0.94
			tlog.material_override = rmat
			var rpos: Vector3 = pos + fwd * (end_sgn * 2.18)
			tlog.position = Vector3(rpos.x, _pravek_bridge_deck_y - 0.045, rpos.z)
			tlog.rotation = Vector3(PI * 0.5, atan2(side_v.x, side_v.z), 0.0)
			tlog.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			rock_grp.add_child(tlog)
		return
	# Safe fallback if GLB is missing
	var ford := Node3D.new()
	ford.name = "PrehistoricLogFordFallback"
	ford.position = pos
	ford.rotation.y = yaw
	var log_mat := StandardMaterial3D.new()
	log_mat.albedo_color = Color(0.36, 0.25, 0.16)
	log_mat.roughness = 0.94
	for li in range(8):
		var lx := lerpf(-1.6, 1.6, float(li) / 7.0)
		var lm := CylinderMesh.new()
		lm.top_radius = 0.08
		lm.bottom_radius = 0.085
		lm.height = 1.35
		var mi := MeshInstance3D.new()
		mi.mesh = lm
		mi.material_override = log_mat
		mi.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		mi.position = Vector3(lx, 0.12, 0.0)
		ford.add_child(mi)
	_static_env.add_child(ford)


func _build_prehistoric_waterfall() -> void:
	## P8-13: Natural carved northern gorge, elevated highland feeding stream, curved animated waterfall,
	## split side streamlet, real grounded GLB cliffs/boulders (zero SphereMesh), plunge-pool whitewater foam,
	## and southern canyon bend rock framing. OpenGL 3.3 safe, zero extra lights.
	var lip_z := -21.6
	var pool_z := -18.2
	var lip_x := _river_center_x("pravek_ua", lip_z)
	var pool_x := _river_center_x("pravek_ua", pool_z)
	var dir2 := Vector2(pool_x - lip_x, pool_z - lip_z).normalized()
	var flow_yaw := atan2(dir2.x, dir2.y)
	var wf_root := Node3D.new()
	wf_root.name = "PrehistoricRiverWaterfall"
	wf_root.position = Vector3(lip_x, 0.0, lip_z)
	wf_root.rotation.y = flow_yaw
	wf_root.set_meta("lip_world", Vector3(lip_x, 3.45, lip_z))
	wf_root.set_meta("pool_world", Vector3(pool_x, -0.02, pool_z))
	wf_root.set_meta("no_batch", true)
	_era_root.add_child(wf_root)

	var span_len := Vector2(pool_x - lip_x, pool_z - lip_z).length()

	# 1. Elevated highland feeding stream (UpperRiverStream) flowing from northern gorge straight to waterfall lip
	var ust := SurfaceTool.new()
	ust.begin(Mesh.PRIMITIVE_TRIANGLES)
	var u_segs := 26
	var uz_start := -38.8
	var uz_end := lip_z + 0.25
	var u_steps := [-1.0, -0.5, 0.0, 0.5, 1.0]
	var u_arc := 0.0
	for i in range(u_segs):
		var f0 := float(i) / float(u_segs)
		var f1 := float(i + 1) / float(u_segs)
		var z0 := lerpf(uz_start, uz_end, f0)
		var z1 := lerpf(uz_start, uz_end, f1)
		var x0 := _river_center_x("pravek_ua", z0)
		var x1 := _river_center_x("pravek_ua", z1)
		var up0 := clampf((-z0 - 22.2) / 16.5, 0.0, 1.0)
		var up1 := clampf((-z1 - 22.2) / 16.5, 0.0, 1.0)
		var y0 := lerpf(3.45, 4.38, up0)
		var y1 := lerpf(3.45, 4.38, up1)
		var seg_d := Vector2(x1 - x0, z1 - z0)
		var t_len := maxf(0.001, seg_d.length())
		# +X right-hand normal when flowing south (+Z) keeps triangle winding +Y upward!
		var nrm := Vector2(seg_d.y / t_len, -seg_d.x / t_len)
		var hw0 := lerpf(1.42, 1.62, f0)
		var hw1 := lerpf(1.42, 1.62, f1)
		var v0 := u_arc * 0.16
		u_arc += t_len
		var v1 := u_arc * 0.16
		for ui in range(4):
			var ua: float = u_steps[ui]
			var ub: float = u_steps[ui + 1]
			var ca := Color(1.0 - absf(ua), absf(ua), 0.18, 1.0)
			var cb := Color(1.0 - absf(ub), absf(ub), 0.18, 1.0)
			var p00 := Vector3(x0 + nrm.x * ua * hw0, y0, z0 + nrm.y * ua * hw0)
			var p10 := Vector3(x0 + nrm.x * ub * hw0, y0, z0 + nrm.y * ub * hw0)
			var p11 := Vector3(x1 + nrm.x * ub * hw1, y1, z1 + nrm.y * ub * hw1)
			var p01 := Vector3(x1 + nrm.x * ua * hw1, y1, z1 + nrm.y * ua * hw1)
			ust.set_color(ca); ust.set_uv(Vector2(ua * 0.5 + 0.5, v0)); ust.add_vertex(p00)
			ust.set_color(cb); ust.set_uv(Vector2(ub * 0.5 + 0.5, v0)); ust.add_vertex(p10)
			ust.set_color(cb); ust.set_uv(Vector2(ub * 0.5 + 0.5, v1)); ust.add_vertex(p11)
			ust.set_color(ca); ust.set_uv(Vector2(ua * 0.5 + 0.5, v0)); ust.add_vertex(p00)
			ust.set_color(cb); ust.set_uv(Vector2(ub * 0.5 + 0.5, v1)); ust.add_vertex(p11)
			ust.set_color(ca); ust.set_uv(Vector2(ua * 0.5 + 0.5, v1)); ust.add_vertex(p01)
	ust.generate_normals()
	var upper_stream := MeshInstance3D.new()
	upper_stream.name = "UpperRiverStream"
	upper_stream.mesh = ust.commit()
	var umat := ShaderMaterial.new()
	umat.shader = RIVER_WATER_SHADER
	umat.set_shader_parameter("col_shallow", Color(0.24, 0.48, 0.48, 1.0))
	umat.set_shader_parameter("col_mid", Color(0.14, 0.34, 0.38, 1.0))
	umat.set_shader_parameter("col_deep", Color(0.08, 0.24, 0.29, 1.0))
	umat.set_shader_parameter("col_sky_ref", Color(0.72, 0.82, 0.88, 1.0))
	umat.set_shader_parameter("wave_amp", 0.018)
	umat.set_shader_parameter("flow_dir", 1.0)
	umat.set_shader_parameter("current_speed", 1.25)
	upper_stream.material_override = umat
	upper_stream.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_era_root.add_child(upper_stream)
	_anim_water.append(upper_stream)

	# 2. Primary parabolic animated waterfall curtain (local space along flow tangent +Z)
	var make_cascade := func(x_off: float, hw_top: float, hw_bot: float, y_top: float, y_bot: float, z_start: float, z_end: float) -> ArrayMesh:
		var cst := SurfaceTool.new()
		cst.begin(Mesh.PRIMITIVE_TRIANGLES)
		var v_steps := 18
		var h_cols := 6
		for si in range(v_steps):
			var t0 := float(si) / float(v_steps)
			var t1 := float(si + 1) / float(v_steps)
			var y0 := lerpf(y_top, y_bot, pow(t0, 1.48))
			var y1 := lerpf(y_top, y_bot, pow(t1, 1.48))
			var z0 := lerpf(z_start, z_end, pow(t0, 0.82))
			var z1 := lerpf(z_start, z_end, pow(t1, 0.82))
			var w0 := lerpf(hw_top, hw_bot, t0)
			var w1 := lerpf(hw_top, hw_bot, t1)
			for ci in range(h_cols):
				var u0 := float(ci) / float(h_cols)
				var u1 := float(ci + 1) / float(h_cols)
				var px00 := x_off + lerpf(-w0, w0, u0)
				var px10 := x_off + lerpf(-w0, w0, u1)
				var px01 := x_off + lerpf(-w1, w1, u0)
				var px11 := x_off + lerpf(-w1, w1, u1)
				var arch0 := sin(u0 * PI) * 0.22 * sin(t0 * PI)
				var arch1 := sin(u1 * PI) * 0.22 * sin(t0 * PI)
				var arch0b := sin(u0 * PI) * 0.22 * sin(t1 * PI)
				var arch1b := sin(u1 * PI) * 0.22 * sin(t1 * PI)
				cst.set_uv(Vector2(u0, t0)); cst.add_vertex(Vector3(px00, y0, z0 + arch0))
				cst.set_uv(Vector2(u1, t0)); cst.add_vertex(Vector3(px10, y0, z0 + arch1))
				cst.set_uv(Vector2(u1, t1)); cst.add_vertex(Vector3(px11, y1, z1 + arch1b))
				cst.set_uv(Vector2(u0, t0)); cst.add_vertex(Vector3(px00, y0, z0 + arch0))
				cst.set_uv(Vector2(u1, t1)); cst.add_vertex(Vector3(px11, y1, z1 + arch1b))
				cst.set_uv(Vector2(u0, t1)); cst.add_vertex(Vector3(px01, y1, z1 + arch0b))
		cst.generate_normals()
		return cst.commit()

	var wf_mat := ShaderMaterial.new()
	wf_mat.shader = WATERFALL_CASCADE_SHADER
	wf_mat.render_priority = 1
	wf_mat.set_shader_parameter("flow_speed", 2.65)
	wf_mat.set_shader_parameter("reduced_motion", 1.0 if UiMotion.is_reduced_motion() else 0.0)

	var wfall := MeshInstance3D.new()
	wfall.name = "WaterfallCascade"
	wfall.mesh = make_cascade.call(0.0, 1.48, 1.88, 3.48, -0.18, -0.55, span_len + 0.55)
	wfall.material_override = wf_mat
	wfall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wf_root.add_child(wfall)

	# Secondary organic side streamlet splitting off the east ledge rock
	var side_stream := MeshInstance3D.new()
	side_stream.name = "WaterfallSideStream"
	side_stream.mesh = make_cascade.call(1.62, 0.34, 0.62, 3.22, -0.16, -0.10, span_len + 0.65)
	side_stream.material_override = wf_mat
	side_stream.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wf_root.add_child(side_stream)

	# 3. Receiving plunge-pool foam & expanding concentric whitewater rings (render_priority=2 above AnimRiver!)
	var foam_m := PlaneMesh.new()
	foam_m.size = Vector2(5.4, 5.2)
	foam_m.subdivide_width = 12
	foam_m.subdivide_depth = 12
	var foam_mat := ShaderMaterial.new()
	foam_mat.shader = WATERFALL_FOAM_SHADER
	foam_mat.render_priority = 2
	foam_mat.set_shader_parameter("flow_speed", 1.65)
	foam_mat.set_shader_parameter("reduced_motion", 1.0 if UiMotion.is_reduced_motion() else 0.0)
	var foam := MeshInstance3D.new()
	foam.name = "WaterfallPlungeFoam"
	foam.mesh = foam_m
	foam.material_override = foam_mat
	foam.position = Vector3(0.0, 0.07, span_len + 1.55)
	foam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wf_root.add_child(foam)

	# 4. Soft oval feathered mist cloudlets at waterfall base (reuses WaterfallFoam shader — ZERO hard quad edges!)
	var mist_mat := ShaderMaterial.new()
	mist_mat.shader = WATERFALL_FOAM_SHADER
	mist_mat.render_priority = 3
	mist_mat.set_shader_parameter("col_foam", Color(0.92, 0.96, 0.97, 1.0))
	mist_mat.set_shader_parameter("col_mist", Color(0.82, 0.91, 0.93, 1.0))
	mist_mat.set_shader_parameter("flow_speed", 0.95)
	mist_mat.set_shader_parameter("reduced_motion", 1.0 if UiMotion.is_reduced_motion() else 0.0)
	for mi_i in range(2):
		var mm := PlaneMesh.new()
		mm.size = Vector2(4.4 + float(mi_i) * 0.9, 3.4 + float(mi_i) * 0.7)
		var mist_n := MeshInstance3D.new()
		mist_n.name = "WaterfallMist_%d" % mi_i
		mist_n.mesh = mm
		mist_n.material_override = mist_mat
		mist_n.position = Vector3((float(mi_i) - 0.5) * 0.65, 0.14 + float(mi_i) * 0.12, span_len + 0.65 + float(mi_i) * 0.35)
		mist_n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		wf_root.add_child(mist_n)

	# 5. Massive real grounded Prehistoric rock GLBs framing gorge walls, wet lip & plunge-pool banks (ZERO SphereMesh!)
	var rock_defs := [
		# [glb_path, local_x, local_z, scale_vec, yaw, bury_depth]
		["res://assets/campaigns/pravek_ua/environment/rocks/rock_cluster_c.glb", -2.85, 0.15, Vector3(3.15, 3.85, 2.85), 0.35, 1.55],
		["res://assets/campaigns/pravek_ua/environment/rocks/rock_cluster_c.glb", 2.95, 0.25, Vector3(3.25, 3.65, 2.90), -0.62, 1.55],
		["res://assets/campaigns/pravek_ua/environment/rocks/rock_boulder_a.glb", -1.95, 0.20, Vector3(1.95, 1.80, 1.80), 0.55, 0.90],
		["res://assets/campaigns/pravek_ua/environment/rocks/rock_boulder_a.glb", 2.15, 0.25, Vector3(1.85, 1.65, 1.75), -0.45, 0.90],
		["res://assets/campaigns/pravek_ua/environment/rocks/rock_spire_d.glb", -4.45, -1.60, Vector3(2.90, 4.10, 2.55), 1.12, 1.80],
		["res://assets/campaigns/pravek_ua/environment/rocks/rock_spire_d.glb", 4.65, -1.80, Vector3(2.85, 3.95, 2.50), -1.35, 1.80],
		["res://assets/campaigns/pravek_ua/environment/rocks/rock_slab_b.glb", 1.24, 0.30, Vector3(1.30, 1.65, 1.25), 0.48, 0.95],
		["res://assets/campaigns/pravek_ua/environment/rocks/rock_boulder_a.glb", -2.55, span_len + 0.85, Vector3(1.95, 1.40, 1.75), 0.85, 0.70],
		["res://assets/campaigns/pravek_ua/environment/rocks/rock_boulder_a.glb", 2.65, span_len + 1.05, Vector3(2.05, 1.48, 1.80), -0.92, 0.70],
		["res://assets/campaigns/pravek_ua/environment/rocks/rock_slab_b.glb", -3.10, span_len + 2.45, Vector3(1.80, 1.15, 1.55), 0.24, 0.65],
		["res://assets/campaigns/pravek_ua/environment/rocks/rock_cluster_c.glb", 3.25, span_len + 2.55, Vector3(1.75, 1.25, 1.60), 1.65, 0.65],
		["res://assets/campaigns/pravek_ua/environment/rocks/rock_cluster_c.glb", -3.20, -6.20, Vector3(3.10, 3.60, 2.70), 0.72, 1.65],
		["res://assets/campaigns/pravek_ua/environment/rocks/rock_cluster_c.glb", 3.40, -6.60, Vector3(3.20, 3.75, 2.75), -0.84, 1.65],
	]
	var ri := 0
	for rd in rock_defs:
		var rpath: String = String(rd[0])
		var rn := CampaignAssetRegistry.load_glb_root(rpath)
		if rn == null:
			continue
		var lx := float(rd[1])
		var lz := float(rd[2])
		var sc_v: Vector3 = rd[3] as Vector3
		var ry := float(rd[4])
		var bury := float(rd[5])
		var raabb := CampaignAssetRegistry.get_glb_local_aabb(rpath)
		var wx_r := lip_x + cos(flow_yaw) * lx + sin(flow_yaw) * lz
		var wz_r := lip_z - sin(flow_yaw) * lx + cos(flow_yaw) * lz
		var th_r := _sample_terrain_h("pravek_ua", wx_r, wz_r)
		rn.name = "WaterfallGorgeRock_%d" % ri
		rn.position = Vector3(lx, th_r - bury - raabb.position.y * sc_v.y, lz)
		rn.rotation.y = ry
		rn.scale = sc_v
		rn.set_meta("grounding_exempt", "waterfall_gorge_rock")
		wf_root.add_child(rn)
		ri += 1

	# 6. Southern canyon exit rocky bluffs framing the southeast bend so the river exits naturally
	var exit_root := Node3D.new()
	exit_root.name = "PrehistoricSouthernExitBluffs"
	_static_env.add_child(exit_root)
	var bluff_defs := [
		["res://assets/campaigns/pravek_ua/environment/rocks/rock_cluster_c.glb", 31.0, -4.6, Vector3(2.8, 2.6, 2.4), 0.4],
		["res://assets/campaigns/pravek_ua/environment/rocks/rock_spire_d.glb", 36.5, 4.8, Vector3(2.4, 2.8, 2.2), -0.9],
		["res://assets/campaigns/pravek_ua/environment/rocks/rock_cluster_c.glb", 41.5, -5.2, Vector3(3.1, 3.0, 2.6), 1.3],
		["res://assets/campaigns/pravek_ua/environment/rocks/rock_boulder_a.glb", 29.0, 4.0, Vector3(1.8, 1.4, 1.6), 0.7],
		["res://assets/campaigns/pravek_ua/environment/rocks/rock_cluster_c.glb", 47.0, 5.4, Vector3(3.2, 2.9, 2.7), -1.7],
	]
	var bi := 0
	for bd in bluff_defs:
		var bpath: String = String(bd[0])
		var bn := CampaignAssetRegistry.load_glb_root(bpath)
		if bn == null:
			continue
		var bz := float(bd[1])
		var bx := _river_center_x("pravek_ua", bz) + float(bd[2])
		var bsc: Vector3 = bd[3] as Vector3
		var baabb := CampaignAssetRegistry.get_glb_local_aabb(bpath)
		var bth := _sample_terrain_h("pravek_ua", bx, bz)
		bn.name = "SouthernExitBluff_%d" % bi
		bn.position = Vector3(bx, bth - 1.15 - baabb.position.y * bsc.y, bz)
		bn.rotation.y = float(bd[4])
		bn.scale = bsc
		bn.set_meta("grounding_exempt", "horizon_skirt_crag")
		exit_root.add_child(bn)
		bi += 1


func _build_river_band(era_id: String, deep_col: Color, shallow_col: Color) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var is_pravek := (era_id == "pravek_ua")
	var segs := 104 if is_pravek else 64
	var td_r := PRAVEK_TERRAIN_D if is_pravek else TERRAIN_D
	# P8-13: start lower Desna river at z=-19.5 tucked beneath waterfall plunge pool (never sticks behind cliff!)
	var z_min := -20.2 if is_pravek else -td_r * 0.48
	var z_max := td_r * 0.495 if is_pravek else td_r * 0.48
	var base_hw := 1.95 if is_pravek else 1.45
	var arc_y := 0.0
	var u_steps := [-1.0, -0.5, 0.0, 0.5, 1.0]
	var prev_z := z_min
	var prev_x := _river_center_x(era_id, prev_z)
	for i in range(segs):
		var z0 := lerpf(z_min, z_max, float(i) / float(segs))
		var z1 := lerpf(z_min, z_max, float(i + 1) / float(segs))
		var x0 := _river_center_x(era_id, z0)
		var x1 := _river_center_x(era_id, z1)
		var seg_v := Vector2(x1 - x0, z1 - z0)
		var seg_len := maxf(0.001, seg_v.length())
		# Perpendicular spline normals prevent width pinching on the southern southeast canyon bend
		var tan0 := Vector2(x1 - prev_x, z1 - prev_z).normalized() if i > 0 else (seg_v / seg_len)
		var z_next := lerpf(z_min, z_max, float(mini(segs, i + 2)) / float(segs))
		var x_next := _river_center_x(era_id, z_next)
		var tan1 := Vector2(x_next - x0, z_next - z0).normalized()
		# +X right-hand normal when flowing south (+Z) keeps triangle winding +Y upward (fixes back-face culling!)
		var nrm0 := Vector2(tan0.y, -tan0.x)
		var nrm1 := Vector2(tan1.y, -tan1.x)
		prev_x = x0
		prev_z = z0
		var hw0 := base_hw
		var hw1 := base_hw
		if is_pravek:
			if z0 < -13.5:
				hw0 = lerpf(2.95, base_hw, smoothstep(-18.2, -13.5, z0))
			elif z0 > 30.0:
				hw0 = lerpf(base_hw, 2.55, smoothstep(30.0, 56.0, z0))
			if z1 < -13.5:
				hw1 = lerpf(2.95, base_hw, smoothstep(-18.2, -13.5, z1))
			elif z1 > 30.0:
				hw1 = lerpf(base_hw, 2.55, smoothstep(30.0, 56.0, z1))
		var uv_y0 := arc_y * 0.14
		arc_y += seg_len
		var uv_y1 := arc_y * 0.14
		for ui in range(4):
			var ua: float = u_steps[ui]
			var ub: float = u_steps[ui + 1]
			var da := 1.0 - absf(ua)
			var db := 1.0 - absf(ub)
			var ca := Color(da, absf(ua), 0.0, 1.0)
			var cb := Color(db, absf(ub), 0.0, 1.0)
			var p00 := Vector3(x0 + nrm0.x * ua * hw0, 0.0, z0 + nrm0.y * ua * hw0)
			var p10 := Vector3(x0 + nrm0.x * ub * hw0, 0.0, z0 + nrm0.y * ub * hw0)
			var p11 := Vector3(x1 + nrm1.x * ub * hw1, 0.0, z1 + nrm1.y * ub * hw1)
			var p01 := Vector3(x1 + nrm1.x * ua * hw1, 0.0, z1 + nrm1.y * ua * hw1)
			st.set_color(ca); st.set_uv(Vector2(ua * 0.5 + 0.5, uv_y0)); st.add_vertex(p00)
			st.set_color(cb); st.set_uv(Vector2(ub * 0.5 + 0.5, uv_y0)); st.add_vertex(p10)
			st.set_color(cb); st.set_uv(Vector2(ub * 0.5 + 0.5, uv_y1)); st.add_vertex(p11)
			st.set_color(ca); st.set_uv(Vector2(ua * 0.5 + 0.5, uv_y0)); st.add_vertex(p00)
			st.set_color(cb); st.set_uv(Vector2(ub * 0.5 + 0.5, uv_y1)); st.add_vertex(p11)
			st.set_color(ca); st.set_uv(Vector2(ua * 0.5 + 0.5, uv_y1)); st.add_vertex(p01)
	st.generate_normals()
	var river := MeshInstance3D.new()
	river.name = "AnimRiver"
	river.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	river.mesh = st.commit()
	var rmat := ShaderMaterial.new()
	rmat.shader = RIVER_WATER_SHADER
	rmat.set_shader_parameter("col_shallow", shallow_col)
	rmat.set_shader_parameter("col_mid", shallow_col.lerp(deep_col, 0.5))
	rmat.set_shader_parameter("col_deep", deep_col)
	rmat.set_shader_parameter("col_sky_ref", Color(0.62, 0.72, 0.80, 1.0))
	rmat.set_shader_parameter("wave_amp", 0.022)
	rmat.set_shader_parameter("flow_dir", 1.0)
	rmat.set_shader_parameter("current_speed", 0.78)
	river.material_override = rmat
	river.position.y = -0.02
	river.set_meta("z_min", z_min)
	river.set_meta("z_max", z_max)
	_era_root.add_child(river)
	_anim_water.append(river)


func _is_clear_of_landmarks(x: float, z: float, pts: Array[Vector3], min_d: float) -> bool:
	for p in pts:
		if Vector2(x, z).distance_to(Vector2(p.x, p.z)) < min_d:
			return false
	return true


func _build_pravek_river_and_roads(pts: Array[Vector3]) -> void:
	if _pravek_pad_pts.is_empty():
		for p in pts:
			_pravek_pad_pts.append(Vector2(p.x, p.z))
	if _pravek_bridge_pos.x < -500.0:
		_compute_pravek_bridge_anchor(pts)
	_build_river_band("pravek_ua", Color(0.08, 0.22, 0.26, 1.0), Color(0.18, 0.36, 0.34, 1.0))
	_build_prehistoric_waterfall()
	_build_smooth_catmull_roads("pravek_ua", pts, Color(0.62, 0.48, 0.30), true)


func _build_pravek_biome(pts: Array[Vector3]) -> void:
	var gcfg := _get_eff_gfx()
	var extra_bldg_clears: Array[Dictionary] = []
	# P8-26: Place curated Shaman Dome Lodge FIRST so trees/veg/grass never intersect it (BUG-03 fix)
	if not pts.is_empty():
		var prv_reg := preload("res://scripts/world/campaign_asset_registry.gd")
		var cp := "res://assets/campaigns/pravek_ua/environment/buildings/prv_shaman_dome_lodge.glb"
		var cn := prv_reg.load_glb_root(cp)
		if cn != null:
			var cpos := Vector2(pts[0].x - 3.8, pts[0].z - 3.4)
			var csc := 1.24
			var caabb: AABB = prv_reg.get_glb_local_aabb(cp)
			var hx := maxf(0.25, caabb.size.x * 0.5 * csc)
			var hz := maxf(0.25, caabb.size.z * 0.5 * csc)
			var min_gy := _sample_terrain_h("pravek_ua", cpos.x, cpos.y)
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					min_gy = minf(min_gy, _sample_terrain_h("pravek_ua", cpos.x + float(sx) * hx, cpos.y + float(sz) * hz))
			cn.name = "UniqueBldg_Curated_ShamanDomeLodge"
			cn.position = Vector3(cpos.x, min_gy - caabb.position.y * csc - 0.10, cpos.y)
			cn.rotation.y = 0.48
			cn.scale = Vector3.ONE * csc
			cn.set_meta("grounding_category", "unique_bldg")
			cn.set_meta("grounding_local_aabb", caabb)
			_static_env.add_child(cn)
			extra_bldg_clears.append({"pos": cpos, "radius": maxf(hx, hz) + 0.35, "name": "curated_shaman_dome_lodge"})

	_last_biome_metrics = CampaignBiomePopulator.populate_era_ecosystem(
		"pravek_ua", _wind_root, _static_env, pts,
		func(x: float, z: float) -> float: return _sample_terrain_h("pravek_ua", x, z),
		func(z: float) -> float: return _river_center_x("pravek_ua", z),
		Rect2(-46.0, -30.0, 92.0, 60.0),
		{
			"seed": 15000,
			"woodland_border": true,
			"river_clearance": 3.25,
			"landmark_clearance": 3.2,
			"bridge_clear_pt": _pravek_bridge_pos,
			"bridge_clear_radius": 4.85,
			"road_polylines": _antika_road_polylines,
			"extra_building_clearances": extra_bldg_clears,
			"trees_per_species": 46,
			"rocks_per_type": 20,
			"veg_per_type": 52,
			"grass_density_count": 340,
			"spawn_buildings": true,
			"tree_scale": Vector2(0.75, 1.15),
			"rock_scale": Vector2(0.65, 1.20),
			"veg_scale": Vector2(0.72, 1.16),
			"bldg_scale": Vector2(0.84, 1.08),
			"foliage_density_mult": float(gcfg.get("foliage_density_mult", 1.0)),
			"draw_dist_mult": float(gcfg.get("draw_dist_mult", 1.0)),
			"shadow_quality": int(gcfg.get("shadow_quality", 2)),
		}
	)
	for wm in _last_biome_metrics.get("wind_mats", []):
		if wm is ShaderMaterial:
			_wind_mats.append(wm as ShaderMaterial)


func _build_pravek_encounters_and_wildlife(pts: Array[Vector3], encounters: Array) -> void:
	var gcfg := _get_eff_gfx()
	for i in range(pts.size()):
		var edata: Dictionary = (encounters[i] as Dictionary) if i < encounters.size() and encounters[i] is Dictionary else {"encounter_idx": i}
		_spawn_encounter_vignette("pravek_ua", i, edata, pts[i])
	_wildlife_actors = CampaignAmbientWildlife.populate_for_era(
		"pravek_ua", _era_root,
		func(x: float, z: float) -> float: return _sample_terrain_h("pravek_ua", x, z),
		func(z: float) -> float: return _river_center_x("pravek_ua", z),
		pts,
		float(gcfg.get("wildlife_density_mult", 1.0))
	)


func _build_pravek_world(pts: Array[Vector3], encounters: Array) -> void:
	_build_pravek_river_and_roads(pts)
	_build_pravek_biome(pts)
	_build_pravek_encounters_and_wildlife(pts, encounters)


func _build_antika_world(pts: Array[Vector3], encounters: Array) -> void:
	_egypt_metrics = EgyptCampaignWorldBuilder.build_world(
		_era_root,
		_static_env,
		pts,
		Callable(self, "_load_glb_kit"),
		Callable(self, "_get_woodcut_mat_for_slot"),
		_anim_water,
		_anim_fog
	)
	var gcfg_a := _get_eff_gfx()
	_last_biome_metrics = CampaignBiomePopulator.populate_era_ecosystem(
		"antika", _wind_root, _static_env, pts,
		func(x: float, z: float) -> float: return EgyptCampaignWorldBuilder.sample_height(x, z, []),
		func(z: float) -> float: return EgyptCampaignWorldBuilder.nile_center_x(z),
		Rect2(-56.0, -40.0, 112.0, 80.0),
		{
			"seed": 1250,
			"desert_riparian_only": true,
			"river_clearance": 6.0,
			"landmark_clearance": 4.2,
			"trees_per_species": 32,
			"rocks_per_type": 14,
			"veg_per_type": 36,
			"spawn_buildings": false,
			"tree_scale": Vector2(0.95, 1.48),
			"rock_scale": Vector2(0.85, 1.85),
			"veg_scale": Vector2(0.95, 1.65),
			"foliage_density_mult": float(gcfg_a.get("foliage_density_mult", 1.0)),
			"draw_dist_mult": float(gcfg_a.get("draw_dist_mult", 1.0)),
			"shadow_quality": int(gcfg_a.get("shadow_quality", 2)),
		}
	)
	for wm in _last_biome_metrics.get("wind_mats", []):
		if wm is ShaderMaterial:
			_wind_mats.append(wm as ShaderMaterial)
	_world_metrics = _egypt_metrics
	_antika_road_polylines = _egypt_metrics.get("road_polylines", [])

	for i in range(pts.size()):
		var edata: Dictionary = (encounters[i] as Dictionary) if i < encounters.size() and encounters[i] is Dictionary else {"encounter_idx": i}
		_spawn_encounter_vignette("antika", i, edata, pts[i])
	_wildlife_actors = CampaignAmbientWildlife.populate_for_era(
		"antika", _era_root,
		func(x: float, z: float) -> float: return EgyptCampaignWorldBuilder.sample_height(x, z, []),
		func(z: float) -> float: return EgyptCampaignWorldBuilder.nile_center_x(z),
		pts,
		float(gcfg_a.get("wildlife_density_mult", 1.0))
	)


func _build_rim_world(pts: Array[Vector3], encounters: Array) -> void:
	_world_metrics = RomeCampaignWorldBuilder.build_world(
		_era_root,
		_static_env,
		pts,
		Callable(self, "_load_glb_kit"),
		Callable(self, "_get_woodcut_mat_for_slot"),
		_anim_water,
		_anim_fog
	)
	# Use clean bespoke gnarled Mediterranean olive tree (legacy krea_rim_olive_tree.glb rejected for pitch-black canopy atlas)
	var hero_olive := CampaignAssetRegistry.load_glb_root("res://assets/campaigns/rim/environment/trees/tree_olive_gnarled.glb")
	if hero_olive != null:
		hero_olive.name = "HeroOliveTree"
		var ox := -6.5 * RomeCampaignWorldBuilder.GEO_SCALE
		var oz := 4.2 * RomeCampaignWorldBuilder.GEO_SCALE
		hero_olive.position = Vector3(ox, RomeCampaignWorldBuilder.sample_height(ox, oz, []) - 0.05, oz)
		hero_olive.scale = Vector3.ONE * 1.45
		_wind_root.add_child(hero_olive)
	# Build combined obstacle list (encounter pins + Rome bridges) so zero trees/pergolas clip into bridges
	var rim_clear_pts: Array[Vector3] = pts.duplicate()
	var rb_pts: Variant = _world_metrics.get("building_pts", [])
	if rb_pts is Array:
		for bp in rb_pts:
			if bp is Vector3:
				rim_clear_pts.append(bp as Vector3)
	var gcfg_r := _get_eff_gfx()
	_last_biome_metrics = CampaignBiomePopulator.populate_era_ecosystem(
		"rim", _wind_root, _static_env, rim_clear_pts,
		func(x: float, z: float) -> float: return RomeCampaignWorldBuilder.sample_height(x, z, pts),
		func(z: float) -> float: return RomeCampaignWorldBuilder.tiber_center_x(z),
		Rect2(-76.0, -52.0, 156.0, 104.0),
		{
			"seed": 440,
			"river_clearance": 5.2,
			"landmark_clearance": 3.8,
			"trees_per_species": 28,
			"rocks_per_type": 16,
			"veg_per_type": 38,
			"grass_density_count": 260,
			"spawn_buildings": false,
			"tree_scale": Vector2(0.72, 1.12),
			"rock_scale": Vector2(0.62, 1.24),
			"veg_scale": Vector2(0.78, 1.26),
			"foliage_density_mult": float(gcfg_r.get("foliage_density_mult", 1.0)),
			"draw_dist_mult": float(gcfg_r.get("draw_dist_mult", 1.0)),
			"shadow_quality": int(gcfg_r.get("shadow_quality", 2)),
		}
	)
	for wm in _last_biome_metrics.get("wind_mats", []):
		if wm is ShaderMaterial:
			_wind_mats.append(wm as ShaderMaterial)
	_antika_road_polylines = _world_metrics.get("road_polylines", [])

	for i in range(pts.size()):
		var edata: Dictionary = (encounters[i] as Dictionary) if i < encounters.size() and encounters[i] is Dictionary else {"encounter_idx": i}
		_spawn_encounter_vignette("rim", i, edata, pts[i])
	_wildlife_actors = CampaignAmbientWildlife.populate_for_era(
		"rim", _era_root,
		func(x: float, z: float) -> float: return RomeCampaignWorldBuilder.sample_height(x, z, pts),
		func(z: float) -> float: return RomeCampaignWorldBuilder.tiber_center_x(z),
		rim_clear_pts,
		float(gcfg_r.get("wildlife_density_mult", 1.0))
	)


func _build_stredovek_world(pts: Array[Vector3], encounters: Array) -> void:
	_build_river_band("stredovek", Color(0.06, 0.16, 0.24, 1.0), Color(0.14, 0.30, 0.36, 1.0))
	_build_smooth_catmull_roads("stredovek", pts, Color(0.64, 0.54, 0.40), true)

	_last_biome_metrics = CampaignBiomePopulator.populate_era_ecosystem(
		"stredovek", _wind_root, _static_env, pts,
		func(x: float, z: float) -> float: return _sample_terrain_h("stredovek", x, z),
		func(z: float) -> float: return _river_center_x("stredovek", z),
		Rect2(-20.5, -12.5, 41.0, 25.0),
		{
			"seed": 1348,
			"river_clearance": 1.9,
			"landmark_clearance": 2.1,
			"trees_per_species": 26,
			"rocks_per_type": 12,
			"veg_per_type": 28,
			"spawn_buildings": true,
			"tree_scale": Vector2(0.55, 0.88),
			"rock_scale": Vector2(0.45, 0.86),
			"veg_scale": Vector2(0.58, 0.95),
			"bldg_scale": Vector2(0.66, 0.84),
		}
	)
	for wm in _last_biome_metrics.get("wind_mats", []):
		if wm is ShaderMaterial:
			_wind_mats.append(wm as ShaderMaterial)
	_build_stredovek_horizon_mountains(pts)

	for i in range(pts.size()):
		var edata: Dictionary = (encounters[i] as Dictionary) if i < encounters.size() and encounters[i] is Dictionary else {"encounter_idx": i}
		_spawn_encounter_vignette("stredovek", i, edata, pts[i])


func _build_prohibicia_world(pts: Array[Vector3], encounters: Array) -> void:
	# Lake Michigan & Chicago Harbor water
	var lake := MeshInstance3D.new()
	lake.name = "AnimRiver"
	lake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var lm := PlaneMesh.new()
	lm.size = Vector2(TERRAIN_W, TERRAIN_D)
	lm.subdivide_width = 24
	lm.subdivide_depth = 20
	lake.mesh = lm
	var lmat := ShaderMaterial.new()
	lmat.shader = OCEAN_WATER_SHADER
	lmat.set_shader_parameter("deep_col", Color(0.04, 0.08, 0.15, 1.0))
	lmat.set_shader_parameter("shallow_col", Color(0.10, 0.18, 0.28, 1.0))
	lmat.set_shader_parameter("foam_col", Color(0.55, 0.60, 0.68, 1.0))
	lmat.set_shader_parameter("wave_amp", 0.04)
	lake.material_override = lmat
	lake.position = Vector3(0.0, -0.02, 0.0)
	_era_root.add_child(lake)
	_anim_water.append(lake)

	_build_smooth_catmull_roads("prohibicia", pts, Color(0.28, 0.27, 0.30), true)

	var rng := RandomNumberGenerator.new()
	rng.seed = 1929
	# Surrounding 1920s brick city district blocks & skyscrapers
	var block_kits := ["chicago_warehouse", "chicago_speakeasy", "chicago_tower"]
	for _bi in range(28):
		var bx := rng.randf_range(-18.5, 9.8)
		var bz := rng.randf_range(-10.8, 7.6)
		if not _is_clear_of_landmarks(bx, bz, pts, 2.25):
			continue
		var by := _sample_terrain_h("prohibicia", bx, bz)
		if by < 0.14 or bx > 4.2:
			continue
		var kit_c: String = block_kits[rng.randi() % block_kits.size()]
		var sc := rng.randf_range(0.38, 0.54)
		_spawn_kit(kit_c, Vector3(bx, by - 0.03, bz), float(rng.randi() % 4) * (PI * 0.5), Vector3.ONE * sc, _static_env, "prohibicia")

	# Elevated L-train steel truss spans across downtown North
	for ri in range(3):
		var rx := -12.0 + float(ri) * 5.2
		var rz := -7.2
		var ry := _sample_terrain_h("prohibicia", rx, rz) - 0.04
		if _is_clear_of_landmarks(rx, rz, pts, 1.8):
			_spawn_kit("chicago_rail", Vector3(rx, ry, rz), 0.12, Vector3.ONE * 0.72, _static_env, "prohibicia")

	# Warm golden 1920s avenue streetlamp globes illuminating boulevards
	var lamp_mesh := SphereMesh.new(); lamp_mesh.radius = 0.09; lamp_mesh.height = 0.18
	var lamp_mat := StandardMaterial3D.new()
	lamp_mat.albedo_color = Color(1.0, 0.86, 0.42); lamp_mat.emission_enabled = true
	lamp_mat.emission = Color(1.0, 0.76, 0.24); lamp_mat.emission_energy_multiplier = 2.0
	lamp_mesh.surface_set_material(0, lamp_mat)
	var post_mesh := CylinderMesh.new(); post_mesh.top_radius = 0.025; post_mesh.bottom_radius = 0.04; post_mesh.height = 0.42; post_mesh.radial_segments = 6
	post_mesh.surface_set_material(0, _get_woodcut_mat_for_slot("mat_steel", "prohibicia", Color.WHITE))
	var lamp_xf: Array[Transform3D] = []
	var post_xf: Array[Transform3D] = []
	for _li in range(42):
		var lx := rng.randf_range(-17.8, 9.5)
		var lz := rng.randf_range(-10.2, 7.2)
		if not _is_clear_of_landmarks(lx, lz, pts, 1.45):
			continue
		var ly := _sample_terrain_h("prohibicia", lx, lz)
		if ly < 0.06:
			continue
		post_xf.append(Transform3D(Basis(), Vector3(lx, ly + 0.21, lz)))
		lamp_xf.append(Transform3D(Basis(), Vector3(lx, ly + 0.45, lz)))
	_spawn_multimesh(post_xf, post_mesh)
	_spawn_multimesh(lamp_xf, lamp_mesh)
	_build_prohibicia_horizon_skyline(pts)

	_last_biome_metrics = CampaignBiomePopulator.populate_era_ecosystem(
		"prohibicia", _wind_root, _static_env, pts,
		func(x: float, z: float) -> float: return _sample_terrain_h("prohibicia", x, z),
		Callable(),
		Rect2(-18.5, -11.0, 23.0, 19.0),
		{
			"seed": 1929,
			"landmark_clearance": 2.1,
			"trees_per_species": 10,
			"rocks_per_type": 6,
			"veg_per_type": 10,
			"spawn_buildings": true,
			"tree_scale": Vector2(0.48, 0.72),
			"rock_scale": Vector2(0.32, 0.56),
			"veg_scale": Vector2(0.42, 0.68),
			"bldg_scale": Vector2(0.56, 0.82),
		}
	)
	for wm in _last_biome_metrics.get("wind_mats", []):
		if wm is ShaderMaterial:
			_wind_mats.append(wm as ShaderMaterial)

	for i in range(pts.size()):
		var edata: Dictionary = (encounters[i] as Dictionary) if i < encounters.size() and encounters[i] is Dictionary else {"encounter_idx": i}
		_spawn_encounter_vignette("prohibicia", i, edata, pts[i])


func _spawn_scattered_boulders(era_id: String, pts: Array[Vector3], rng: RandomNumberGenerator, count: int, tint: Color) -> void:
	var rock_mesh := SphereMesh.new()
	rock_mesh.radius = 0.22
	rock_mesh.height = 0.28
	rock_mesh.radial_segments = 6
	rock_mesh.rings = 3
	var rmat := _get_woodcut_mat_for_slot("mat_rock", era_id, tint).duplicate() as StandardMaterial3D
	if rmat != null:
		rmat.albedo_color = tint
		rock_mesh.surface_set_material(0, rmat)
	var xforms: Array[Transform3D] = []
	for _i in range(count):
		var rx := rng.randf_range(-20.0, 20.0)
		var rz := rng.randf_range(-12.5, 12.5)
		if not _is_clear_of_landmarks(rx, rz, pts, 1.75):
			continue
		var ry := _sample_terrain_h(era_id, rx, rz)
		if ry < 0.04:
			continue
		var sc := Vector3(rng.randf_range(0.7, 1.45), rng.randf_range(0.55, 1.05), rng.randf_range(0.7, 1.45))
		var b := Basis().rotated(Vector3.UP, rng.randf() * TAU).scaled(sc)
		xforms.append(Transform3D(b, Vector3(rx, ry + 0.03, rz)))
	_spawn_multimesh(xforms, rock_mesh)


func _spawn_encounter_vignette(era_id: String, idx: int, enc_data: Dictionary, wpos: Vector3) -> void:
	var data := enc_data.duplicate()
	if not data.has("encounter_idx"):
		data["encounter_idx"] = idx
	var sample_cb := Callable()
	if era_id == "pravek_ua":
		sample_cb = func(x: float, z: float) -> float: return _sample_terrain_h("pravek_ua", x, z)
	var loc := EncounterLocation3D.create_vignette(
		era_id,
		data,
		wpos,
		Callable(self, "_load_glb_kit"),
		Callable(self, "_get_woodcut_mat_for_slot"),
		sample_cb
	)
	_landmarks_root.add_child(loc)
	_landmark_entries.append({
		"vignette": loc,
		"root": loc,
		"world_pos": wpos,
		"base_y": wpos.y,
	})


func _spawn_multimesh(xforms: Array[Transform3D], mesh: Mesh) -> void:
	_spawn_named_multimesh("", xforms, mesh)


func _spawn_named_multimesh(node_name: String, xforms: Array[Transform3D], mesh: Mesh, max_dist: float = 0.0) -> void:
	if xforms.is_empty():
		return
	var mmi := MultiMeshInstance3D.new()
	if not node_name.is_empty():
		mmi.name = node_name
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i in range(xforms.size()):
		mm.set_instance_transform(i, xforms[i])
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if max_dist > 0.0:
		mmi.visibility_range_end = max_dist
		mmi.visibility_range_end_margin = 20.0
	_era_root.add_child(mmi)


func _add_faceted_horizon_block(st: SurfaceTool, center: Vector3, half_ext: Vector3, yaw: float, tilt: float, top_taper: float, col: Color) -> void:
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
	var top_c := center + b_rot * Vector3(0.0, half_ext.y * 1.06, 0.0)
	for k in range(sides):
		var k1 := (k + 1) % sides
		var b0 := bot_pts[k]; var b1 := bot_pts[k1]
		var t0 := top_pts[k]; var t1 := top_pts[k1]
		st.set_color(col * 0.82); st.set_uv(Vector2(float(k) / sides, 0.0)); st.add_vertex(b0)
		st.set_color(col * 0.82); st.set_uv(Vector2(float(k + 1) / sides, 0.0)); st.add_vertex(b1)
		st.set_color(col * 1.02); st.set_uv(Vector2(float(k + 1) / sides, 1.0)); st.add_vertex(t1)
		st.set_color(col * 0.82); st.set_uv(Vector2(float(k) / sides, 0.0)); st.add_vertex(b0)
		st.set_color(col * 1.02); st.set_uv(Vector2(float(k + 1) / sides, 1.0)); st.add_vertex(t1)
		st.set_color(col * 1.02); st.set_uv(Vector2(float(k) / sides, 1.0)); st.add_vertex(t0)
		st.set_color(col * 1.08); st.set_uv(Vector2(0.5 + cos(float(k)) * 0.4, 0.5 + sin(float(k)) * 0.4)); st.add_vertex(t0)
		st.set_color(col * 1.08); st.set_uv(Vector2(0.5 + cos(float(k1)) * 0.4, 0.5 + sin(float(k1)) * 0.4)); st.add_vertex(t1)
		st.set_color(col * 1.14); st.set_uv(Vector2(0.5, 0.5)); st.add_vertex(top_c)


func _build_stredovek_horizon_mountains(pts: Array[Vector3]) -> void:
	# Monumental 2-row layered 360-degree forested Bohemian/Sumava mountain ridge wall (zero extra lights)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1419

	var build_ridge := func(kind: int) -> ArrayMesh:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		if kind == 0:
			# Layered mossy forested ridge with slate-limestone lower flank
			_add_faceted_horizon_block(st, Vector3(0.0, 2.2, 0.0), Vector3(7.4, 4.6, 5.2), 0.14, 0.02, 0.42, Color(0.28, 0.30, 0.28))
			_add_faceted_horizon_block(st, Vector3(-4.6, 1.8, 1.0), Vector3(5.2, 3.6, 4.4), 0.72, -0.04, 0.46, Color(0.20, 0.32, 0.19))
			_add_faceted_horizon_block(st, Vector3(4.8, 2.1, -0.8), Vector3(5.4, 4.0, 4.5), -0.48, 0.04, 0.38, Color(0.22, 0.34, 0.20))
			_add_faceted_horizon_block(st, Vector3(0.2, 4.8, -0.3), Vector3(3.8, 2.4, 2.8), 0.35, 0.0, 0.34, Color(0.42, 0.42, 0.38))
		else:
			# Twin-peak slate & pine-draped Sumava highland massif
			_add_faceted_horizon_block(st, Vector3(-2.6, 2.5, 0.4), Vector3(6.2, 5.2, 4.8), 0.28, 0.03, 0.32, Color(0.18, 0.28, 0.18))
			_add_faceted_horizon_block(st, Vector3(3.4, 3.0, -0.5), Vector3(5.8, 5.8, 4.6), -0.52, -0.03, 0.30, Color(0.27, 0.31, 0.30))
			_add_faceted_horizon_block(st, Vector3(3.1, 5.6, -0.4), Vector3(2.8, 2.0, 2.4), 0.15, 0.0, 0.28, Color(0.40, 0.41, 0.37))
		st.generate_normals()
		var m := st.commit()
		if m != null and m.get_surface_count() > 0:
			var rmat := StandardMaterial3D.new()
			rmat.vertex_color_use_as_albedo = true
			rmat.roughness = 0.94
			rmat.metallic_specular = 0.06
			m.surface_set_material(0, rmat)
		return m

	var ridge_xfs: Array[Transform3D] = []
	var peak_xfs: Array[Transform3D] = []
	var wall_slots: Array[Dictionary] = []
	var north_rx := _river_center_x("stredovek", -34.0)
	var south_rx := _river_center_x("stredovek", 34.0)

	# North horizon wall + river valley gorge seal
	for ni in range(22):
		var nx := lerpf(-64.0, 64.0, float(ni) / 21.0) + rng.randf_range(-1.6, 1.6)
		wall_slots.append({"x": nx, "z": rng.randf_range(-37.0, -31.5), "kind": ni % 2, "yaw": rng.randf_range(-0.32, 0.32), "row": 0})
		wall_slots.append({"x": nx + rng.randf_range(-2.2, 2.2), "z": rng.randf_range(-51.0, -42.5), "kind": (ni + 1) % 2, "yaw": rng.randf_range(-0.4, 0.4), "row": 1})
	for ci in range(4):
		var side_s := -1.0 if ci < 2 else 1.0
		var k_off := float(ci % 2)
		wall_slots.append({"x": north_rx + side_s * (6.5 + k_off * 6.5), "z": -38.5 - k_off * 5.0, "kind": 0, "yaw": side_s * 0.42, "row": 1})

	# South horizon wall + river exit gorge seal
	for si in range(22):
		var sx := lerpf(-64.0, 64.0, float(si) / 21.0) + rng.randf_range(-1.6, 1.6)
		wall_slots.append({"x": sx, "z": rng.randf_range(31.5, 37.0), "kind": (si + 1) % 2, "yaw": rng.randf_range(-0.32, 0.32), "row": 0})
		wall_slots.append({"x": sx + rng.randf_range(-2.2, 2.2), "z": rng.randf_range(42.5, 51.0), "kind": si % 2, "yaw": rng.randf_range(-0.4, 0.4), "row": 1})
	for ci in range(4):
		var side_s := -1.0 if ci < 2 else 1.0
		var k_off := float(ci % 2)
		wall_slots.append({"x": south_rx + side_s * (6.5 + k_off * 6.5), "z": 38.5 + k_off * 5.0, "kind": 1, "yaw": side_s * -0.42, "row": 1})

	# East border wall
	for ei in range(16):
		var ez := lerpf(-44.0, 44.0, float(ei) / 15.0) + rng.randf_range(-1.6, 1.6)
		wall_slots.append({"x": rng.randf_range(46.5, 53.5), "z": ez, "kind": ei % 2, "yaw": PI * 0.5 + rng.randf_range(-0.3, 0.3), "row": 0})
		wall_slots.append({"x": rng.randf_range(58.0, 68.0), "z": ez + rng.randf_range(-2.2, 2.2), "kind": (ei + 1) % 2, "yaw": PI * 0.5 + rng.randf_range(-0.4, 0.4), "row": 1})

	# West border wall
	for wi in range(16):
		var wz := lerpf(-44.0, 44.0, float(wi) / 15.0) + rng.randf_range(-1.6, 1.6)
		wall_slots.append({"x": rng.randf_range(-53.5, -46.5), "z": wz, "kind": (wi + 1) % 2, "yaw": PI * 0.5 + rng.randf_range(-0.3, 0.3), "row": 0})
		wall_slots.append({"x": rng.randf_range(-68.0, -58.0), "z": wz + rng.randf_range(-2.2, 2.2), "kind": wi % 2, "yaw": PI * 0.5 + rng.randf_range(-0.4, 0.4), "row": 1})

	for ws in wall_slots:
		var mx := float(ws["x"])
		var mz := float(ws["z"])
		if not _is_clear_of_landmarks(mx, mz, pts, 6.5):
			continue
		var hy := _sample_terrain_h("stredovek", clampf(mx, -TERRAIN_W * 0.48, TERRAIN_W * 0.48), clampf(mz, -TERRAIN_D * 0.48, TERRAIN_D * 0.48))
		var is_outer := int(ws.get("row", 0)) == 1
		var sc := Vector3(
			rng.randf_range(1.55, 2.25) if is_outer else rng.randf_range(1.15, 1.65),
			rng.randf_range(1.90, 2.85) if is_outer else rng.randf_range(1.30, 1.95),
			rng.randf_range(1.40, 2.00) if is_outer else rng.randf_range(1.10, 1.55)
		)
		var xf := Transform3D(Basis().rotated(Vector3.UP, float(ws["yaw"])).scaled(sc), Vector3(mx, hy - 2.6, mz))
		if int(ws["kind"]) == 0:
			ridge_xfs.append(xf)
		else:
			peak_xfs.append(xf)

	_spawn_named_multimesh("BohemiaDistantRidges_MM", ridge_xfs, build_ridge.call(0), 420.0)
	_spawn_named_multimesh("BohemiaDistantPeaks_MM", peak_xfs, build_ridge.call(1), 420.0)


func _build_prohibicia_horizon_skyline(pts: Array[Vector3]) -> void:
	# Distant Art Deco evening skyline & brick warehouse silhouette wall (W/N/S) + Lake Michigan breakwater apron (E)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1931

	var make_mat := func(rough: float, metal: float) -> StandardMaterial3D:
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.roughness = rough
		mat.metallic = metal
		mat.metallic_specular = 0.14
		return mat

	# Art Deco stepped skyscraper silhouette
	var st_sky := SurfaceTool.new()
	st_sky.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_faceted_horizon_block(st_sky, Vector3(0.0, 3.0, 0.0), Vector3(2.8, 3.6, 2.6), 0.0, 0.0, 0.96, Color(0.18, 0.19, 0.24))
	_add_faceted_horizon_block(st_sky, Vector3(0.0, 6.8, 0.0), Vector3(2.1, 2.4, 2.0), 0.0, 0.0, 0.92, Color(0.24, 0.23, 0.27))
	_add_faceted_horizon_block(st_sky, Vector3(0.0, 9.6, 0.0), Vector3(1.25, 1.5, 1.2), 0.0, 0.0, 0.80, Color(0.32, 0.27, 0.24))
	_add_faceted_horizon_block(st_sky, Vector3(0.0, 11.4, 0.0), Vector3(0.55, 0.95, 0.55), 0.0, 0.0, 0.28, Color(0.40, 0.32, 0.24))
	st_sky.generate_normals()
	var sky_mesh := st_sky.commit()
	if sky_mesh != null and sky_mesh.get_surface_count() > 0:
		sky_mesh.surface_set_material(0, make_mat.call(0.84, 0.18))

	# Broad brick warehouse & loft silhouette
	var st_wh := SurfaceTool.new()
	st_wh.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_faceted_horizon_block(st_wh, Vector3(0.0, 2.2, 0.0), Vector3(4.6, 2.6, 3.0), 0.0, 0.0, 0.96, Color(0.23, 0.16, 0.15))
	_add_faceted_horizon_block(st_wh, Vector3(-1.4, 4.4, 0.2), Vector3(2.2, 0.9, 2.2), 0.0, 0.0, 0.92, Color(0.29, 0.20, 0.18))
	_add_faceted_horizon_block(st_wh, Vector3(2.2, 4.1, -0.3), Vector3(0.55, 1.6, 0.55), 0.0, 0.0, 0.88, Color(0.20, 0.17, 0.18))
	st_wh.generate_normals()
	var wh_mesh := st_wh.commit()
	if wh_mesh != null and wh_mesh.get_surface_count() > 0:
		wh_mesh.surface_set_material(0, make_mat.call(0.90, 0.08))

	# Distant Lake Michigan misty breakwater & low horizon headland
	var st_bw := SurfaceTool.new()
	st_bw.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_faceted_horizon_block(st_bw, Vector3(0.0, 1.1, 0.0), Vector3(4.8, 2.2, 10.5), 0.08, 0.0, 0.72, Color(0.16, 0.20, 0.26))
	_add_faceted_horizon_block(st_bw, Vector3(1.2, 2.1, -2.2), Vector3(3.4, 1.5, 6.4), -0.10, 0.0, 0.62, Color(0.23, 0.25, 0.30))
	st_bw.generate_normals()
	var bw_mesh := st_bw.commit()
	if bw_mesh != null and bw_mesh.get_surface_count() > 0:
		bw_mesh.surface_set_material(0, make_mat.call(0.94, 0.04))

	# Subtle warm amber window specks (no extra lights)
	var win_mesh := BoxMesh.new()
	win_mesh.size = Vector3(0.42, 0.28, 0.18)
	var win_mat := StandardMaterial3D.new()
	win_mat.albedo_color = Color(0.98, 0.78, 0.38)
	win_mat.emission_enabled = true
	win_mat.emission = Color(0.96, 0.72, 0.30)
	win_mat.emission_energy_multiplier = 1.15
	win_mesh.surface_set_material(0, win_mat)

	var sky_xfs: Array[Transform3D] = []
	var wh_xfs: Array[Transform3D] = []
	var win_xfs: Array[Transform3D] = []
	var bw_xfs: Array[Transform3D] = []

	var add_building := func(pos: Vector3, yaw: float, sc: Vector3, is_tower: bool) -> void:
		var xf := Transform3D(Basis().rotated(Vector3.UP, yaw).scaled(sc), pos)
		if is_tower:
			sky_xfs.append(xf)
			var facing := Basis().rotated(Vector3.UP, yaw)
			for _wi in range(3):
				var local_w := Vector3(rng.randf_range(-1.4, 1.4), rng.randf_range(2.6, 8.2), rng.randf_range(1.6, 2.3))
				var wp := pos + facing * (local_w * sc)
				win_xfs.append(Transform3D(facing, wp))
		else:
			wh_xfs.append(xf)

	# West skyline & industrial district (2 layered rows)
	for wi in range(18):
		var wz := lerpf(-42.0, 42.0, float(wi) / 17.0) + rng.randf_range(-1.2, 1.2)
		var hx0 := rng.randf_range(-44.0, -34.0)
		var hy0 := _sample_terrain_h("prohibicia", clampf(hx0, -TERRAIN_W * 0.48, TERRAIN_W * 0.48), clampf(wz, -TERRAIN_D * 0.48, TERRAIN_D * 0.48))
		if _is_clear_of_landmarks(hx0, wz, pts, 5.5):
			var is_t := rng.randf() < 0.58
			add_building.call(Vector3(hx0, hy0 - 2.6, wz), PI * 0.5 + rng.randf_range(-0.18, 0.18), Vector3(rng.randf_range(1.0, 1.45), rng.randf_range(0.95, 1.65), rng.randf_range(1.0, 1.35)), is_t)
		var hx1 := rng.randf_range(-56.0, -47.0)
		var hy1 := _sample_terrain_h("prohibicia", clampf(hx1, -TERRAIN_W * 0.48, TERRAIN_W * 0.48), clampf(wz, -TERRAIN_D * 0.48, TERRAIN_D * 0.48))
		add_building.call(Vector3(hx1, hy1 - 2.6, wz + rng.randf_range(-1.8, 1.8)), PI * 0.5 + rng.randf_range(-0.22, 0.22), Vector3(rng.randf_range(1.25, 1.85), rng.randf_range(1.35, 2.25), rng.randf_range(1.2, 1.6)), true)

	# North land border skyline (strictly inland west of Lake Michigan shoreline)
	for ni in range(12):
		var nx := lerpf(-46.0, -2.0, float(ni) / 11.0) + rng.randf_range(-1.0, 1.0)
		var nz0 := rng.randf_range(-35.0, -28.0)
		var hy0 := _sample_terrain_h("prohibicia", clampf(nx, -TERRAIN_W * 0.48, TERRAIN_W * 0.48), clampf(nz0, -TERRAIN_D * 0.48, TERRAIN_D * 0.48))
		if hy0 > 0.08 and _is_clear_of_landmarks(nx, nz0, pts, 5.5):
			add_building.call(Vector3(nx, hy0 - 2.6, nz0), rng.randf_range(-0.16, 0.16), Vector3(rng.randf_range(0.95, 1.45), rng.randf_range(0.95, 1.60), rng.randf_range(0.95, 1.35)), ni % 2 == 0)
		var nz1 := rng.randf_range(-46.0, -38.0)
		var hy1 := _sample_terrain_h("prohibicia", clampf(nx, -TERRAIN_W * 0.48, TERRAIN_W * 0.48), clampf(nz1, -TERRAIN_D * 0.48, TERRAIN_D * 0.48))
		if hy1 > 0.08:
			add_building.call(Vector3(minf(-1.5, nx + rng.randf_range(-1.2, 1.2)), hy1 - 2.6, nz1), rng.randf_range(-0.2, 0.2), Vector3(rng.randf_range(1.25, 1.85), rng.randf_range(1.3, 2.15), rng.randf_range(1.2, 1.6)), true)

	# South land border skyline (strictly inland west of Lake Michigan shoreline)
	for si in range(12):
		var sx := lerpf(-46.0, -2.0, float(si) / 11.0) + rng.randf_range(-1.0, 1.0)
		var sz0 := rng.randf_range(28.0, 35.0)
		var hy0 := _sample_terrain_h("prohibicia", clampf(sx, -TERRAIN_W * 0.48, TERRAIN_W * 0.48), clampf(sz0, -TERRAIN_D * 0.48, TERRAIN_D * 0.48))
		if hy0 > 0.08 and _is_clear_of_landmarks(sx, sz0, pts, 5.5):
			add_building.call(Vector3(sx, hy0 - 2.6, sz0), rng.randf_range(-0.18, 0.18), Vector3(rng.randf_range(0.95, 1.4), rng.randf_range(0.9, 1.55), rng.randf_range(0.95, 1.3)), si % 2 == 1)
		var sz1 := rng.randf_range(38.0, 46.0)
		var hy1 := _sample_terrain_h("prohibicia", clampf(sx, -TERRAIN_W * 0.48, TERRAIN_W * 0.48), clampf(sz1, -TERRAIN_D * 0.48, TERRAIN_D * 0.48))
		if hy1 > 0.08:
			add_building.call(Vector3(minf(-1.5, sx + rng.randf_range(-1.2, 1.2)), hy1 - 2.6, sz1), rng.randf_range(-0.22, 0.22), Vector3(rng.randf_range(1.2, 1.75), rng.randf_range(1.2, 2.0), rng.randf_range(1.15, 1.55)), true)

	# East side: Sweeping distant misty Lake Michigan breakwater & low horizon headland apron
	for bi in range(14):
		var t := float(bi) / 13.0
		var bz := lerpf(-48.0, 48.0, t)
		var arc_x := 46.0 + sin(t * PI) * 8.0 + rng.randf_range(-2.0, 2.0)
		var yaw_b := (t - 0.5) * -0.42 + rng.randf_range(-0.1, 0.1)
		bw_xfs.append(Transform3D(Basis().rotated(Vector3.UP, yaw_b).scaled(Vector3(rng.randf_range(1.1, 1.6), rng.randf_range(0.75, 1.35), rng.randf_range(1.1, 1.5))), Vector3(arc_x, -1.8, bz)))
	for bi in range(10):
		var t := float(bi) / 9.0
		var bz := lerpf(-44.0, 44.0, t)
		var far_x := 56.0 + sin(t * PI) * 9.0 + rng.randf_range(-2.0, 2.0)
		bw_xfs.append(Transform3D(Basis().rotated(Vector3.UP, (t - 0.5) * -0.35).scaled(Vector3(rng.randf_range(1.4, 2.0), rng.randf_range(1.1, 1.8), rng.randf_range(1.3, 1.8))), Vector3(far_x, -1.8, bz)))

	_spawn_named_multimesh("ChicagoDistantSkyline_MM", sky_xfs, sky_mesh, 420.0)
	_spawn_named_multimesh("ChicagoDistantWarehouses_MM", wh_xfs, wh_mesh, 420.0)
	_spawn_named_multimesh("ChicagoSkylineWindows_MM", win_xfs, win_mesh, 360.0)
	_spawn_named_multimesh("ChicagoHorizonBreakwater_MM", bw_xfs, bw_mesh, 420.0)


func sync_camera_now(delta: float) -> void:
	var frame := Engine.get_process_frames()
	if _cam_synced_frame == frame:
		return
	_cam_synced_frame = frame
	if UiMotion.is_reduced_motion():
		_cam_pan = _cam_pan_target
		_cam_zoom = _cam_zoom_target
	else:
		var k := 1.0 - exp(-9.0 * delta)
		_cam_pan = _cam_pan.lerp(_cam_pan_target, k)
		_cam_zoom = lerpf(_cam_zoom, _cam_zoom_target, k)
	if not _in_cam_apply:
		_apply_camera_transform()


func _process(delta: float) -> void:
	if not visible or _suspended:
		return
	sync_camera_now(delta)

	if is_instance_valid(_focus_light):
		_focus_light.position = _focus_light.position.lerp(_focus_light_target, clampf(delta * 8.0, 0.0, 1.0))
	var rm_flag := 1.0 if UiMotion.is_reduced_motion() else 0.0
	for wm in _wind_mats:
		if is_instance_valid(wm):
			wm.set_shader_parameter("reduced_motion", rm_flag)
	if UiMotion.is_reduced_motion():
		return
	_time += delta
	if not _wildlife_actors.is_empty():
		CampaignAmbientWildlife.step(_wildlife_actors, _time)
	if is_instance_valid(_weather_ctrl):
		_weather_ctrl.step_weather(delta)
	for w in _anim_water:
		if is_instance_valid(w):
			w.position.y = -0.02 + sin(_time * 1.4) * 0.012
	for entry in _landmark_entries:
		var loc := entry.get("vignette") as EncounterLocation3D
		if is_instance_valid(loc):
			loc.pulse(_time)
	for fgi in range(_anim_fog.size()):
		var fg := _anim_fog[fgi]
		if is_instance_valid(fg):
			if fg.has_meta("wind_vel"):
				var wv := float(fg.get_meta("wind_vel", 0.7))
				var xmin := float(fg.get_meta("wrap_min_x", -88.0))
				var xmax := float(fg.get_meta("wrap_max_x", 88.0))
				fg.position.x += wv * delta
				if fg.position.x > xmax:
					fg.position.x = xmin
			elif fg.has_meta("orbit_center"):
				var c: Vector3 = fg.get_meta("orbit_center")
				var r: float = float(fg.get_meta("orbit_rad", 16.0))
				var ph: float = float(fg.get_meta("orbit_phase", 0.0)) + _time * float(fg.get_meta("orbit_speed", 0.14))
				fg.position = Vector3(c.x + cos(ph) * r, c.y + sin(_time * 1.4 + ph) * 0.45, c.z + sin(ph) * r * 0.72)
				fg.rotation.y = -ph
			else:
				fg.position.x += sin(_time * 0.3 + float(fgi)) * 0.002


static func _catmull_rom(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, t: float) -> Vector3:
	var t2 := t * t
	var t3 := t2 * t
	return 0.5 * (
		(2.0 * p1) +
		(-p0 + p2) * t +
		(2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 +
		(-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3
	)
