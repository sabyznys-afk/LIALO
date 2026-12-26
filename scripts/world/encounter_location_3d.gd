class_name EncounterLocation3D
extends Node3D
## Data-driven 3D encounter vignette builder for all 50 CampaignEncounterAtlas stops
## across Ancient Egypt (antika), Imperial Rome (rim), Medieval Europe (stredovek),
## Age of Piracy (objavy), and Prohibition America (prohibicia).
## OpenGL 3.3 GL Compatibility safe: uses emissive materials instead of extra Light3Ds.

const Toon := preload("res://scripts/toon_style.gd")
const UiMotion := preload("res://scripts/ui/ui_motion.gd")
const MeshBatchHelper := preload("res://scripts/core/mesh_batch_helper.gd")

const BOSS_GLB_PATHS := {
	"antika": "res://assets/models/map/landmark_antika.glb",
	"rim": "res://assets/models/map/landmark_rim.glb",
	"stredovek": "res://assets/models/map/landmark_stredovek.glb",
	"objavy": "res://assets/models/map/landmark_objavy.glb",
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
	"pirate_fort": "res://assets/models/env_kits/env_pirate_fort.glb",
	"pirate_harbor": "res://assets/models/env_kits/env_pirate_harbor.glb",
	"pirate_island": "res://assets/models/env_kits/env_pirate_island.glb",
	"chicago_tower": "res://assets/models/env_kits/env_chicago_tower.glb",
	"chicago_warehouse": "res://assets/models/env_kits/env_chicago_warehouse.glb",
	"chicago_speakeasy": "res://assets/models/env_kits/env_chicago_speakeasy.glb",
	"chicago_rail": "res://assets/models/env_kits/env_chicago_rail_bridge.glb",
}

var encounter_idx: int = 0
var encounter_id: String = ""
var era_id: String = ""
var base_position: Vector3 = Vector3.ZERO

var _is_boss: bool = false
var _is_optional: bool = false
var _kit_loader: Callable = Callable()
var _mat_provider: Callable = Callable()
var _sample_h_cb: Callable = Callable()
var _accent_col: Color = Color(0.92, 0.76, 0.36)

var _ring: MeshInstance3D
var _ring_base_scale: float = 1.0
var _flag: MeshInstance3D
var _beacon: MeshInstance3D
var _veil: MeshInstance3D
var _vignette_static: Node3D
var _fallback_mats: Dictionary = {}


static func create_vignette(
	p_era_id: String,
	enc_data: Dictionary,
	world_pos: Vector3,
	kit_loader: Callable,
	mat_provider: Callable,
	sample_h_cb: Callable = Callable()
) -> EncounterLocation3D:
	var loc := EncounterLocation3D.new()
	loc.position = world_pos
	loc.base_position = world_pos
	loc.setup(p_era_id, enc_data, kit_loader, mat_provider, sample_h_cb)
	return loc


func setup(
	p_era_id: String,
	enc_data: Dictionary,
	kit_loader: Callable,
	mat_provider: Callable = Callable(),
	sample_h_cb: Callable = Callable()
) -> void:
	era_id = p_era_id
	encounter_idx = int(enc_data.get("encounter_idx", 0))
	encounter_id = str(enc_data.get("id", "ENC_%d" % encounter_idx))
	_is_boss = bool(enc_data.get("is_boss", encounter_idx == 9))
	_is_optional = bool(enc_data.get("is_optional", false))
	_kit_loader = kit_loader
	_mat_provider = mat_provider
	_sample_h_cb = sample_h_cb
	_accent_col = Color(0.84, 0.68, 0.38) if era_id == "prohibicia" else Color(0.92, 0.76, 0.36)
	name = "EncounterLoc_%s_%d" % [era_id, encounter_idx]
	if base_position == Vector3.ZERO and position != Vector3.ZERO:
		base_position = position

	for ch in get_children():
		ch.queue_free()

	_vignette_static = Node3D.new()
	_vignette_static.name = "VignetteStatic"
	add_child(_vignette_static)

	_build_foundation_plinth()
	_build_selection_ring()

	var model_height := _build_era_vignette(enc_data)

	_build_heraldic_banner()
	_build_beacon_spire()
	_build_locked_veil(model_height)

	# Batch procedural props inside VignetteStatic for OpenGL 3.3 draw-call savings.
	# GLB kits are already material-grouped; merging static meshes reduces draw calls per stop.
	MeshBatchHelper.merge_static_meshes(_vignette_static, false, "")
	set_visual_state(false, false, encounter_idx == 0, false)


func set_visual_state(is_selected: bool, is_hovered: bool, is_unlocked: bool, is_completed: bool) -> void:
	var is_active := is_unlocked and not is_completed
	_ring_base_scale = 1.14 if is_hovered else (1.08 if is_selected else 1.0)
	if is_instance_valid(_ring):
		_ring.scale = Vector3(_ring_base_scale, 0.35, _ring_base_scale)
		_ring.visible = is_hovered or is_selected or is_active or is_completed
		var rmat := _ring.material_override as StandardMaterial3D
		if rmat != null:
			if is_completed:
				rmat.albedo_color = Color(0.96, 0.80, 0.30, 0.94 if (is_hovered or is_selected) else 0.56)
				rmat.emission = Color(0.96, 0.76, 0.24)
				rmat.emission_energy_multiplier = 1.55 if (is_hovered or is_selected) else 0.85
			elif _is_optional and is_unlocked:
				rmat.albedo_color = Color(0.32, 0.88, 0.66, 0.94 if (is_hovered or is_selected) else 0.76)
				rmat.emission = Color(0.28, 0.82, 0.58)
				rmat.emission_energy_multiplier = 1.55 if (is_hovered or is_selected) else 0.95
			else:
				rmat.albedo_color = Color(1.0, 0.86, 0.34, 0.98 if (is_hovered or is_selected) else 0.70)
				rmat.emission = Color(1.0, 0.72, 0.24)
				rmat.emission_energy_multiplier = 1.70 if (is_hovered or is_selected) else 0.95

	if is_instance_valid(_flag):
		_flag.visible = is_unlocked
		var fmat := _flag.material_override as StandardMaterial3D
		if fmat != null:
			if is_completed:
				fmat.albedo_color = Color(0.96, 0.78, 0.24)
				fmat.emission = Color(0.55, 0.42, 0.10)
			elif _is_optional:
				fmat.albedo_color = Color(0.20, 0.72, 0.52)
				fmat.emission = Color(0.08, 0.35, 0.24)
			else:
				fmat.albedo_color = Color(0.84, 0.20, 0.16)
				fmat.emission = Color(0.38, 0.08, 0.06)

	if is_instance_valid(_beacon):
		_beacon.visible = is_unlocked
		var bmat := _beacon.material_override as StandardMaterial3D
		if bmat != null:
			if is_completed:
				bmat.albedo_color = Color(1.0, 0.88, 0.36)
				bmat.emission = Color(1.0, 0.80, 0.24)
				bmat.emission_energy_multiplier = 1.65
			elif _is_boss:
				bmat.albedo_color = Color(1.0, 0.76, 0.30)
				bmat.emission = Color(1.0, 0.62, 0.20)
				bmat.emission_energy_multiplier = 1.85 if (is_hovered or is_selected) else 1.45
			else:
				bmat.albedo_color = Color(1.0, 0.70, 0.28)
				bmat.emission = Color(1.0, 0.56, 0.18)
				bmat.emission_energy_multiplier = 1.45 if (is_hovered or is_selected) else 1.05

	if is_instance_valid(_veil):
		_veil.visible = not is_unlocked


func pulse(time_sec: float) -> void:
	if UiMotion.is_reduced_motion():
		return
	if is_instance_valid(_flag) and _flag.visible:
		_flag.rotation.y = sin(time_sec * 4.2 + float(encounter_idx) * 1.3) * 0.22
	if is_instance_valid(_ring) and _ring.visible:
		var pulse_s := _ring_base_scale * (1.0 + sin(time_sec * 2.6 + float(encounter_idx) * 0.7) * 0.035)
		_ring.scale = Vector3(pulse_s, 0.35, pulse_s)
	if is_instance_valid(_beacon) and _beacon.visible and _is_boss:
		var bmat := _beacon.material_override as StandardMaterial3D
		if bmat != null:
			bmat.emission_energy_multiplier = 1.45 + sin(time_sec * 3.1) * 0.28


func _build_foundation_plinth() -> void:
	# Subtle grounded earth/stone pad sunk flush into terrain (no glaring white disc halo)
	var plinth := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 1.02 if _is_boss else 0.82
	pm.bottom_radius = 1.24 if _is_boss else 1.02
	pm.height = 0.88 if era_id == "pravek_ua" else 0.14
	pm.radial_segments = 16
	plinth.mesh = pm
	var pmat := StandardMaterial3D.new()
	pmat.roughness = 0.96
	pmat.metallic = 0.0
	match era_id:
		"pravek_ua":
			pmat.albedo_color = Color(0.30, 0.25, 0.19)
		"antika":
			pmat.albedo_color = Color(0.54, 0.43, 0.29)
		"rim":
			pmat.albedo_color = Color(0.56, 0.50, 0.41)
		"objavy":
			pmat.albedo_color = Color(0.32, 0.24, 0.17)
		_:
			pmat.albedo_color = Color(0.36, 0.32, 0.27)
	plinth.material_override = pmat
	plinth.position = Vector3(0.0, -0.38 if era_id == "pravek_ua" else 0.01, 0.0)
	_vignette_static.add_child(plinth)


func _build_selection_ring() -> void:
	_ring = MeshInstance3D.new()
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.set_meta("no_batch", true)
	var rm := TorusMesh.new()
	rm.inner_radius = 1.14 if _is_boss else 0.96
	rm.outer_radius = 1.32 if _is_boss else 1.14
	rm.rings = 32
	rm.ring_segments = 8
	_ring.mesh = rm
	_ring.scale = Vector3(1.0, 0.35, 1.0)
	_ring.position = Vector3(0.0, 0.09, 0.0)
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(1.0, 0.84, 0.32, 0.85)
	rmat.emission_enabled = true
	rmat.emission = Color(1.0, 0.74, 0.24)
	rmat.emission_energy_multiplier = 1.2
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring.material_override = rmat
	add_child(_ring)


func _build_heraldic_banner() -> void:
	if era_id == "pravek_ua":
		# Paleolithic encounters use authentic bone/hearth markers instead of medieval cloth flags.
		_flag = null
		return
	var pole := MeshInstance3D.new()
	var pom := CylinderMesh.new()
	pom.top_radius = 0.025
	pom.bottom_radius = 0.036
	pom.height = 1.12 if _is_boss else 1.02
	pom.radial_segments = 6
	pole.mesh = pom
	pole.material_override = Toon.mat(Color(0.24, 0.16, 0.10), "", 0.0)
	pole.position = Vector3(0.68, 0.56, 0.48)
	_vignette_static.add_child(pole)

	_flag = MeshInstance3D.new()
	_flag.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flag.set_meta("no_batch", true)
	var flm := BoxMesh.new()
	flm.size = Vector3(0.48, 0.22, 0.04)
	_flag.mesh = flm
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color(0.84, 0.20, 0.16)
	fmat.emission_enabled = true
	fmat.emission = Color(0.32, 0.08, 0.06)
	_flag.material_override = fmat
	_flag.position = Vector3(0.90, 0.92, 0.48)
	add_child(_flag)


func _build_beacon_spire() -> void:
	if era_id == "pravek_ua":
		# Discreet warm stone-and-ember cairn marker fitting the Paleolithic steppe.
		var cairn := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.08
		cm.bottom_radius = 0.14
		cm.height = 0.16
		cm.radial_segments = 7
		cairn.mesh = cm
		cairn.material_override = Toon.pbr(Color(0.36, 0.33, 0.29), "", 0.94, 0.0)
		cairn.position = Vector3(-0.78, 0.08, 0.56)
		_vignette_static.add_child(cairn)
		_beacon = MeshInstance3D.new()
		_beacon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_beacon.set_meta("no_batch", true)
		var em_m := SphereMesh.new()
		em_m.radius = 0.075
		em_m.height = 0.12
		em_m.radial_segments = 8
		em_m.rings = 4
		_beacon.mesh = em_m
		_beacon.position = Vector3(-0.78, 0.18, 0.56)
		var bmat_p := StandardMaterial3D.new()
		bmat_p.albedo_color = Color(0.98, 0.62, 0.22)
		bmat_p.emission_enabled = true
		bmat_p.emission = Color(0.96, 0.52, 0.16)
		bmat_p.emission_energy_multiplier = 1.25
		_beacon.material_override = bmat_p
		add_child(_beacon)
		return
	var stand := MeshInstance3D.new()
	var bsm := CylinderMesh.new()
	bsm.top_radius = 0.09
	bsm.bottom_radius = 0.13
	bsm.height = 0.52 if _is_boss else 0.34
	bsm.radial_segments = 6
	stand.mesh = bsm
	stand.material_override = Toon.pbr(Color(0.28, 0.22, 0.16), "", 0.55, 0.45)
	stand.position = Vector3(-0.66, 0.28 if _is_boss else 0.24, 0.48)
	_vignette_static.add_child(stand)

	_beacon = MeshInstance3D.new()
	_beacon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beacon.set_meta("no_batch", true)
	if _is_boss:
		var spire_m := CylinderMesh.new()
		spire_m.top_radius = 0.015
		spire_m.bottom_radius = 0.11
		spire_m.height = 0.42
		spire_m.radial_segments = 4
		_beacon.mesh = spire_m
		_beacon.position = Vector3(-0.66, 0.72, 0.48)
	else:
		var bm := CylinderMesh.new()
		bm.top_radius = 0.11
		bm.bottom_radius = 0.06
		bm.height = 0.15
		bm.radial_segments = 6
		_beacon.mesh = bm
		_beacon.position = Vector3(-0.66, 0.47, 0.48)
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(1.0, 0.82, 0.34)
	bmat.emission_enabled = true
	bmat.emission = Color(1.0, 0.68, 0.22)
	_beacon.material_override = bmat
	add_child(_beacon)


func _build_locked_veil(model_height: float) -> void:
	_veil = MeshInstance3D.new()
	_veil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_veil.set_meta("no_batch", true)
	var vm := SphereMesh.new()
	vm.radius = 0.92 if _is_boss else 0.84
	vm.height = 1.32
	vm.radial_segments = 14
	vm.rings = 6
	_veil.mesh = vm
	var vmat := StandardMaterial3D.new()
	vmat.albedo_color = Color(0.14, 0.11, 0.09, 0.36)
	vmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	vmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_veil.material_override = vmat
	_veil.position = Vector3(0.0, maxf(0.48, model_height * 0.42), 0.0)
	_veil.visible = false
	add_child(_veil)


func _build_era_vignette(enc_data: Dictionary) -> float:
	var city_id := str(enc_data.get("city_id", "")).to_lower()
	var enc_type := str(enc_data.get("encounter_type", "DUEL")).to_upper()
	var env_preset := str(enc_data.get("env_preset", "")).to_lower()
	var is_ship := bool(enc_data.get("is_ship", false))

	match era_id:
		"pravek_ua":
			return _build_pravek_vignette(city_id, enc_type)
		"antika":
			return _build_antika_vignette(city_id, enc_type, env_preset)
		"rim":
			return _build_rim_vignette(city_id, enc_type, env_preset)
		"stredovek":
			return _build_stredovek_vignette(city_id, enc_type, env_preset)
		"objavy":
			return _build_objavy_vignette(city_id, enc_type, is_ship)
		"prohibicia":
			return _build_prohibicia_vignette(city_id, enc_type, env_preset)
		_:
			_spawn_kit("medieval_castle", Vector3(0.0, 0.14, 0.0), 0.0, Vector3.ONE * 0.78)
			return 1.65


func _build_pravek_vignette(_city_id: String, enc_type: String) -> float:
	var reg := preload("res://scripts/world/campaign_asset_registry.gd")
	var yaw := _det_yaw(0.45)
	var stop_id := encounter_id.to_upper()
	var is_river_stop := (stop_id == "PRV_02_RIVER_CROSSING" or _city_id == "desna_bridge")
	var is_ivory_stop := (stop_id == "PRV_03_IVORY_TRIAL" or _city_id == "ivory_clearing" or enc_type == "TACTICAL_TRIAL")
	var is_forest_stop := (stop_id == "PRV_04_FOREST_EDGE" or _city_id == "birch_ridge")

	var main_p := "res://assets/campaigns/pravek_ua/environment/buildings/krea_pravek_mammoth_hut.glb"
	if not FileAccess.file_exists(main_p):
		main_p = "res://assets/campaigns/pravek_ua/environment/buildings/prv_mezin_mammoth_hut.glb"
	var side_p := "res://assets/campaigns/pravek_ua/environment/buildings/prv_smokehouse_pit.glb"
	var rack_p := "res://assets/campaigns/pravek_ua/environment/buildings/prv_drying_rack_frame.glb"
	if _is_boss:
		main_p = "res://assets/campaigns/pravek_ua/environment/buildings/prv_shaman_dome_lodge.glb"
		side_p = "res://assets/campaigns/pravek_ua/environment/buildings/prv_hearth_circle_shrine.glb"
	elif is_ivory_stop:
		main_p = "res://assets/campaigns/pravek_ua/environment/buildings/prv_hearth_circle_shrine.glb"
		side_p = "res://assets/campaigns/pravek_ua/environment/buildings/prv_hide_long_tent.glb"
		rack_p = "res://assets/campaigns/pravek_ua/environment/buildings/prv_bone_totem_shelter.glb"
	elif is_river_stop:
		main_p = "res://assets/campaigns/pravek_ua/environment/buildings/prv_pelts_workshop_awning.glb"
		side_p = "res://assets/campaigns/pravek_ua/environment/buildings/prv_smokehouse_pit.glb"
		rack_p = "res://assets/campaigns/pravek_ua/environment/buildings/prv_drying_rack_frame.glb"
	elif is_forest_stop:
		main_p = "res://assets/campaigns/pravek_ua/environment/buildings/prv_mezin_mammoth_hut.glb"
		side_p = "res://assets/campaigns/pravek_ua/environment/buildings/prv_watch_mound_cairn.glb"
		rack_p = "res://assets/campaigns/pravek_ua/environment/buildings/prv_drying_rack_frame.glb"

	var ground_records: Array[Dictionary] = []
	var sample_min_h := func(local_xz: Vector2, hx: float, hz: float) -> float:
		var wx := base_position.x + local_xz.x
		var wz := base_position.z + local_xz.y
		var min_gw := base_position.y
		if _sample_h_cb.is_valid():
			min_gw = float(_sample_h_cb.call(wx, wz))
			for sx in [-1.0, 0.0, 1.0]:
				for sz in [-1.0, 0.0, 1.0]:
					if sx == 0.0 and sz == 0.0:
						continue
					min_gw = minf(min_gw, float(_sample_h_cb.call(wx + float(sx) * hx, wz + float(sz) * hz)))
		return min_gw

	var place_grounded := func(glb_path: String, local_xz: Vector2, rot_y: float, sc: float, sink: float) -> void:
		var n: Node3D = reg.load_glb_root(glb_path)
		if n == null:
			return
		var aabb: AABB = reg.get_glb_local_aabb(glb_path)
		var wx := base_position.x + local_xz.x
		var wz := base_position.z + local_xz.y
		var hx := maxf(0.18, aabb.size.x * 0.52 * sc)
		var hz := maxf(0.18, aabb.size.z * 0.52 * sc)
		var min_ground_w: float = float(sample_min_h.call(local_xz, hx, hz))
		var local_y := (min_ground_w - base_position.y) - aabb.position.y * sc - sink
		n.position = Vector3(local_xz.x, local_y, local_xz.y)
		n.rotation.y = rot_y
		n.scale = Vector3.ONE * sc
		_vignette_static.add_child(n)
		var w_min_y := base_position.y + local_y + aabb.position.y * sc
		ground_records.append({
			"glb": glb_path.get_file(),
			"world_pos": Vector3(wx, base_position.y + local_y, wz),
			"world_min_y": w_min_y,
			"expected_min_ground_y": min_ground_w,
			"ground_gap": w_min_y - min_ground_w,
		})

	var main_sc := 1.28 if _is_boss else (1.55 if ("krea_" in main_p) else (1.18 if is_ivory_stop else (1.14 if is_river_stop else 1.12)))
	var side_xz := Vector2(2.28, -0.92) if is_ivory_stop else (Vector2(1.42, -0.68) if is_river_stop else Vector2(1.28, -0.58))
	var side_sc := 0.76 if is_ivory_stop else (0.86 if is_forest_stop else 0.82)
	var rack_xz := Vector2(-2.15, 0.70) if is_ivory_stop else (Vector2(-1.32, 0.56) if is_river_stop else Vector2(-1.16, 0.48))
	var rack_sc := 0.74 if is_ivory_stop else 0.80
	var base_sink := 0.08 if is_forest_stop else 0.06

	place_grounded.call(main_p, Vector2.ZERO, yaw, main_sc, base_sink)
	place_grounded.call(side_p, side_xz, yaw + 0.85, side_sc, base_sink)
	place_grounded.call(rack_p, rack_xz, yaw - 0.55, rack_sc, base_sink)

	# P8-14: Stop-specific grounded Paleolithic prop fingerprints for distinct silhouettes
	if is_river_stop:
		_add_pravek_river_crossing_props(yaw, sample_min_h)
		set_meta("prv_stop_variant", "PRV_02_RIVER_CROSSING")
	elif is_ivory_stop:
		_add_pravek_ivory_trial_props(yaw, sample_min_h)
		set_meta("prv_stop_variant", "PRV_03_IVORY_TRIAL")
	elif is_forest_stop:
		set_meta("prv_stop_variant", "PRV_04_FOREST_EDGE")
	else:
		set_meta("prv_stop_variant", stop_id if stop_id != "" else "PRV_01_STEPPE_THRESHOLD")

	set_meta("grounding_subprops", ground_records)
	return 1.85


func _add_pravek_river_crossing_props(yaw: float, sample_min_h: Callable) -> void:
	## PRV_02_RIVER_CROSSING: wet darkened timber ford stakes, mossy river stones,
	## reed stakes, and a river toll/fishing gear rack.
	var wet_timber := Toon.pbr(Color(0.20, 0.14, 0.09), "", 0.62, 0.0)
	var moss_stone := Toon.pbr(Color(0.26, 0.30, 0.23), "", 0.84, 0.0)
	var reed_mat := Toon.pbr(Color(0.42, 0.38, 0.22), "", 0.92, 0.0)
	var net_mat := Toon.pbr(Color(0.46, 0.37, 0.26), "", 0.95, 0.0)
	var grp := Node3D.new()
	grp.name = "Prv02RiverCrossingProps"
	grp.rotation.y = yaw
	_vignette_static.add_child(grp)

	# 4 darkened wet timber ford-marker stakes & horizontal toll crossbar
	var stake_pts: Array[Vector2] = [Vector2(-1.05, 0.92), Vector2(-0.55, 1.06), Vector2(0.86, 0.82), Vector2(1.36, 0.56)]
	for i in range(stake_pts.size()):
		var p2: Vector2 = stake_pts[i]
		var gy: float = float(sample_min_h.call(p2, 0.10, 0.10)) - base_position.y
		var st := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.036
		cm.bottom_radius = 0.056
		cm.height = 0.92 if i < 2 else 0.78
		cm.radial_segments = 7
		st.mesh = cm
		st.material_override = wet_timber
		st.position = Vector3(p2.x, gy + cm.height * 0.5 - 0.12, p2.y)
		st.rotation_degrees.z = -5.0 if i % 2 == 0 else 4.0
		grp.add_child(st)
	# Toll crossbar + hanging hemp fishing net strip between west stakes
	var bar_mid: Vector2 = (stake_pts[0] + stake_pts[1]) * 0.5
	var bar_gy: float = float(sample_min_h.call(bar_mid, 0.18, 0.12)) - base_position.y
	var bar := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.030
	bm.bottom_radius = 0.032
	bm.height = 0.66
	bm.radial_segments = 7
	bar.mesh = bm
	bar.material_override = wet_timber
	bar.position = Vector3(bar_mid.x, bar_gy + 0.66, bar_mid.y)
	bar.rotation_degrees = Vector3(0.0, -16.0, 90.0)
	grp.add_child(bar)
	var net := MeshInstance3D.new()
	var nm := BoxMesh.new()
	nm.size = Vector3(0.42, 0.34, 0.025)
	net.mesh = nm
	net.material_override = net_mat
	net.position = Vector3(bar_mid.x, bar_gy + 0.48, bar_mid.y + 0.02)
	net.rotation_degrees.y = -16.0
	grp.add_child(net)

	# Mossy wet river boulders hugging ford perimeter
	var stone_specs := [
		{"p": Vector2(-1.42, 0.18), "r": 0.22, "h": 0.22},
		{"p": Vector2(1.08, 0.96), "r": 0.20, "h": 0.18},
		{"p": Vector2(0.54, 1.12), "r": 0.16, "h": 0.15},
		{"p": Vector2(-0.88, -0.96), "r": 0.24, "h": 0.20},
	]
	for ss in stone_specs:
		var sp2: Vector2 = ss["p"] as Vector2
		var sgy: float = float(sample_min_h.call(sp2, float(ss["r"]), float(ss["r"]))) - base_position.y
		var sm := CylinderMesh.new()
		sm.top_radius = float(ss["r"]) * 0.72
		sm.bottom_radius = float(ss["r"]) * 1.18
		sm.height = float(ss["h"]) + 0.14
		sm.radial_segments = 8
		var sn := MeshInstance3D.new()
		sn.mesh = sm
		sn.material_override = moss_stone
		sn.position = Vector3(sp2.x, sgy + sm.height * 0.5 - 0.14, sp2.y)
		grp.add_child(sn)

	# River reed bundle stakes flanking east bank edge
	for ri in range(4):
		var rp2 := Vector2(1.18 + float(ri) * 0.12, 0.30 + float(ri % 2) * 0.14)
		var rgy: float = float(sample_min_h.call(rp2, 0.08, 0.08)) - base_position.y
		var rm := CylinderMesh.new()
		rm.top_radius = 0.014
		rm.bottom_radius = 0.022
		rm.height = 0.72 + float(ri % 3) * 0.14
		rm.radial_segments = 5
		var rn := MeshInstance3D.new()
		rn.mesh = rm
		rn.material_override = reed_mat
		rn.position = Vector3(rp2.x, rgy + rm.height * 0.5 - 0.08, rp2.y)
		rn.rotation_degrees.z = float(ri - 1) * 5.0
		grp.add_child(rn)


func _add_pravek_ivory_trial_props(yaw: float, sample_min_h: Callable) -> void:
	## PRV_03_IVORY_TRIAL: pale carved mammoth-tusk arch, cracked tusk relic plinth
	## with warm amber fissure glow (zero extra lights), ash-circle ring & bone totems.
	var ivory_mat := Toon.pbr(Color(0.86, 0.80, 0.67), "", 0.76, 0.0)
	var basalt_mat := Toon.pbr(Color(0.22, 0.21, 0.20), "", 0.90, 0.0)
	var ash_mat := Toon.pbr(Color(0.26, 0.24, 0.22), "", 0.98, 0.0)
	var glow_mat := StandardMaterial3D.new()
	glow_mat.albedo_color = Color(0.98, 0.72, 0.30)
	glow_mat.emission_enabled = true
	glow_mat.emission = Color(0.96, 0.58, 0.18)
	glow_mat.emission_energy_multiplier = 1.65
	var grp := Node3D.new()
	grp.name = "Prv03IvoryTrialProps"
	grp.rotation.y = yaw
	_vignette_static.add_child(grp)

	# Ash-circle ritual ring hugging terrain surface
	var center_gy: float = float(sample_min_h.call(Vector2.ZERO, 0.85, 0.85)) - base_position.y
	var ash := MeshInstance3D.new()
	var am := TorusMesh.new()
	am.inner_radius = 1.18
	am.outer_radius = 1.46
	am.rings = 24
	am.ring_segments = 6
	ash.mesh = am
	ash.material_override = ash_mat
	ash.scale = Vector3(1.0, 0.22, 1.0)
	ash.position = Vector3(0.0, center_gy + 0.02, 0.0)
	grp.add_child(ash)

	# Pale carved mammoth-tusk arch framing the front clearing
	for sgn in [-1.0, 1.0]:
		var s := float(sgn)
		var base_p2 := Vector2(s * 0.92, 0.96)
		var b_gy: float = float(sample_min_h.call(base_p2, 0.14, 0.14)) - base_position.y
		var lower := MeshInstance3D.new()
		var lm := CylinderMesh.new()
		lm.top_radius = 0.068
		lm.bottom_radius = 0.105
		lm.height = 1.12
		lm.radial_segments = 10
		lower.mesh = lm
		lower.material_override = ivory_mat
		lower.position = Vector3(base_p2.x, b_gy + 0.46, base_p2.y)
		lower.rotation_degrees.z = s * 14.0
		grp.add_child(lower)

		var upper := MeshInstance3D.new()
		var um := CylinderMesh.new()
		um.top_radius = 0.026
		um.bottom_radius = 0.066
		um.height = 0.98
		um.radial_segments = 10
		upper.mesh = um
		upper.material_override = ivory_mat
		upper.position = Vector3(s * 0.44, b_gy + 1.18, base_p2.y)
		upper.rotation_degrees.z = s * 56.0
		grp.add_child(upper)

	# Cracked tusk relic plinth on dark basalt slab with warm amber core seam
	var pl_p2 := Vector2(0.0, 1.12)
	var pl_gy: float = float(sample_min_h.call(pl_p2, 0.24, 0.20)) - base_position.y
	var plinth := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.28
	pm.bottom_radius = 0.36
	pm.height = 0.42
	pm.radial_segments = 8
	plinth.mesh = pm
	plinth.material_override = basalt_mat
	plinth.position = Vector3(pl_p2.x, pl_gy + 0.08, pl_p2.y)
	grp.add_child(plinth)

	for half_s in [-1.0, 1.0]:
		var hs := float(half_s)
		var shard := MeshInstance3D.new()
		var sm := CylinderMesh.new()
		sm.top_radius = 0.022
		sm.bottom_radius = 0.056
		sm.height = 0.34
		sm.radial_segments = 8
		shard.mesh = sm
		shard.material_override = ivory_mat
		shard.position = Vector3(pl_p2.x + hs * 0.14, pl_gy + 0.34, pl_p2.y)
		shard.rotation_degrees = Vector3(12.0, 0.0, hs * -66.0)
		grp.add_child(shard)

	var spark := MeshInstance3D.new()
	var spm := SphereMesh.new()
	spm.radius = 0.048
	spm.height = 0.09
	spm.radial_segments = 8
	spm.rings = 4
	spark.mesh = spm
	spark.material_override = glow_mat
	spark.position = Vector3(pl_p2.x, pl_gy + 0.33, pl_p2.y)
	grp.add_child(spark)

	# 4 perimeter carved bone totems around the ash-circle ring
	for ti in range(4):
		var a := float(ti) * (TAU / 4.0) + 0.65
		var tp2 := Vector2(cos(a) * 1.48, sin(a) * 1.38)
		var t_gy: float = float(sample_min_h.call(tp2, 0.10, 0.10)) - base_position.y
		var post := MeshInstance3D.new()
		var ptm := CylinderMesh.new()
		ptm.top_radius = 0.028
		ptm.bottom_radius = 0.044
		ptm.height = 0.72
		ptm.radial_segments = 7
		post.mesh = ptm
		post.material_override = ivory_mat
		post.position = Vector3(tp2.x, t_gy + 0.28, tp2.y)
		grp.add_child(post)
		var cross := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.018
		cm.bottom_radius = 0.022
		cm.height = 0.32
		cm.radial_segments = 6
		cross.mesh = cm
		cross.material_override = ivory_mat
		cross.position = Vector3(tp2.x, t_gy + 0.50, tp2.y)
		cross.rotation_degrees = Vector3(0.0, rad_to_deg(-a), 90.0)
		grp.add_child(cross)


func _build_antika_vignette(city_id: String, enc_type: String, env_preset: String) -> float:
	var yaw := _det_yaw(0.45)
	if _is_boss or city_id == "giza":
		if _spawn_kit("egypt_pyramid_complex", Vector3(0.0, 0.14, 0.0), 0.12, Vector3.ONE * 0.88) == null:
			_spawn_boss_or_fallback("egypt_pyramid", Vector3(0.0, 0.16, 0.0), 0.62)
		_spawn_kit("egypt_step_pyramid", Vector3(-0.92, 0.14, -0.58), 0.25, Vector3.ONE * 0.44)
		_spawn_kit("egypt_tomb_complex", Vector3(0.90, 0.14, -0.52), -0.35, Vector3.ONE * 0.46)
		_add_obelisk_plinth(Vector3(0.74, 0.16, 0.24), 0.56)
		_add_obelisk_plinth(Vector3(-0.74, 0.16, 0.22), 0.52)
		return 2.65

	if city_id == "sphinx_gate" or enc_type == "ELITE":
		if _spawn_kit("egypt_monumental_gateway", Vector3(0.0, 0.14, -0.08), yaw, Vector3.ONE * 0.86) == null:
			_spawn_kit("mesa", Vector3(0.0, 0.12, -0.12), yaw, Vector3(0.66, 0.78, 0.66))
		_spawn_kit("egypt_fortress_tower", Vector3(-0.68, 0.14, -0.36), yaw + 0.3, Vector3.ONE * 0.46)
		_add_barricade(Vector3(-0.34, 0.16, 0.42), 0.35)
		_add_barricade(Vector3(0.32, 0.16, 0.44), -0.30)
		_add_crates_cluster(Vector3(0.02, 0.16, 0.50), 3)
		return 1.95

	if city_id == "serapeum":
		_spawn_kit("egypt_tomb_complex", Vector3(0.0, 0.14, -0.06), yaw, Vector3.ONE * 0.86)
		_spawn_kit("egypt_obelisk_precinct", Vector3(-0.64, 0.14, 0.24), yaw + 0.2, Vector3.ONE * 0.44)
		_add_crates_cluster(Vector3(0.50, 0.16, 0.34), 2)
		return 1.90

	if city_id == "siwa_oasis":
		if _spawn_kit("egypt_oasis_settlement", Vector3(0.18, 0.14, -0.14), yaw, Vector3.ONE * 0.82) == null:
			_add_canvas_tent(Vector3(0.42, 0.16, 0.22), 0.45, Color(0.88, 0.76, 0.54))
		_add_oasis_pool(Vector3(-0.22, 0.16, 0.16), 0.68)
		_spawn_kit("palm", Vector3(-0.66, 0.14, -0.34), 0.4, Vector3.ONE * 0.58)
		_spawn_kit("palm", Vector3(-0.38, 0.14, -0.58), 2.1, Vector3.ONE * 0.48)
		_spawn_kit("palm", Vector3(0.58, 0.14, -0.38), -1.1, Vector3.ONE * 0.52)
		_add_canvas_tent(Vector3(0.66, 0.16, 0.18), -0.60, Color(0.78, 0.42, 0.24))
		return 1.70

	if city_id == "alexandria" or env_preset == "antika_alexandria":
		if _spawn_kit("egypt_river_port", Vector3(-0.14, 0.14, 0.08), yaw, Vector3.ONE * 0.84) == null:
			_spawn_kit("egypt_lighthouse", Vector3(-0.08, 0.14, -0.08), yaw, Vector3.ONE * 0.72)
		_spawn_kit("egypt_marketplace", Vector3(0.54, 0.14, -0.28), -yaw, Vector3.ONE * 0.50)
		_spawn_kit("egypt_lighthouse", Vector3(-0.62, 0.14, -0.44), 0.2, Vector3.ONE * 0.50)
		_add_wooden_pier(Vector3(0.42, 0.16, 0.40), -0.35)
		_add_crates_cluster(Vector3(0.24, 0.16, 0.48), 2)
		return 2.10

	if city_id == "sundial_court":
		_spawn_kit("egypt_obelisk_precinct", Vector3(0.0, 0.14, -0.06), yaw, Vector3.ONE * 0.86)
		_spawn_kit("egypt_admin_palace", Vector3(0.64, 0.14, -0.32), yaw - 0.3, Vector3.ONE * 0.46)
		return 1.90

	if city_id == "archive_annex":
		_spawn_kit("egypt_admin_palace", Vector3(0.0, 0.14, -0.06), yaw, Vector3.ONE * 0.86)
		_spawn_kit("egypt_granary_complex", Vector3(-0.62, 0.14, -0.28), yaw + 0.5, Vector3.ONE * 0.46)
		_add_crates_cluster(Vector3(0.48, 0.16, 0.30), 2)
		return 1.80

	if city_id == "luxor" or env_preset == "antika_karnak":
		if _spawn_kit("egypt_temple_complex", Vector3(0.0, 0.14, -0.06), yaw, Vector3.ONE * 0.86) == null:
			_spawn_kit("egypt_temple", Vector3(0.0, 0.14, -0.06), yaw, Vector3.ONE * 0.78)
		_add_obelisk_plinth(Vector3(-0.62, 0.16, 0.24), 0.48)
		_add_obelisk_plinth(Vector3(0.62, 0.16, 0.24), 0.48)
		return 1.90

	if city_id == "cataract_ferry":
		_spawn_kit("egypt_river_port", Vector3(0.0, 0.14, -0.04), yaw, Vector3.ONE * 0.80)
		_spawn_kit("egypt_residential_house", Vector3(-0.56, 0.14, -0.32), yaw + 0.6, Vector3.ONE * 0.54)
		_add_wooden_pier(Vector3(0.42, 0.16, 0.36), -0.3)
		return 1.60

	# Abu Simbel / Southern Frontier starting settlement
	_spawn_kit("egypt_fortress_tower", Vector3(0.0, 0.14, -0.08), yaw, Vector3.ONE * 0.82)
	_spawn_kit("egypt_granary_complex", Vector3(-0.60, 0.14, 0.16), yaw + 0.4, Vector3.ONE * 0.50)
	_spawn_kit("egypt_residential_house", Vector3(0.56, 0.14, 0.12), yaw - 0.5, Vector3.ONE * 0.52)
	_spawn_kit("palm", Vector3(0.64, 0.14, -0.40), 1.2, Vector3.ONE * 0.46)
	_add_crates_cluster(Vector3(-0.34, 0.16, 0.38), 2)
	return 1.70


func _build_rim_vignette(city_id: String, enc_type: String, env_preset: String) -> float:
	# Phase 3: Rome's 10 intentional landmark buildings are owned solely by RomeCampaignWorldBuilder
	# (8 primary Via Appia + 2 optional side branches). Keep vignette markers lightweight (milestones,
	# piers, barricades, crates, cypresses) so zero duplicate Colosseums/Pantheons/Harbors appear.
	if _is_boss or city_id == "roma":
		_add_milestone_pillar(Vector3(0.58, 0.16, 0.36))
		_add_milestone_pillar(Vector3(-0.58, 0.16, 0.36))
		return 1.85

	if city_id == "rubicon_ford" or enc_type == "ELITE":
		_add_barricade(Vector3(0.36, 0.16, 0.36), -0.25)
		_add_milestone_pillar(Vector3(-0.48, 0.16, 0.28))
		return 1.65

	if city_id == "carthago" or env_preset == "rim_arena":
		_add_milestone_pillar(Vector3(-0.52, 0.16, 0.32))
		_add_milestone_pillar(Vector3(0.52, 0.16, 0.32))
		return 1.65

	if city_id == "konstantinople":
		_add_wooden_pier(Vector3(-0.44, 0.16, 0.36), 0.35)
		_add_crates_cluster(Vector3(0.38, 0.16, 0.32), 2)
		return 1.55

	if city_id == "ostia_port" or env_preset == "rim_bosporus":
		_add_crates_cluster(Vector3(0.36, 0.16, 0.34), 3)
		_add_milestone_pillar(Vector3(-0.46, 0.16, 0.26))
		return 1.55

	if city_id == "rotunda" or city_id == "hypocaust":
		_add_milestone_pillar(Vector3(0.46, 0.16, 0.26))
		return 1.55

	if city_id == "londinium":
		_add_barricade(Vector3(0.38, 0.16, 0.32), -0.3)
		_add_crates_cluster(Vector3(-0.38, 0.16, 0.32), 2)
		return 1.55

	if city_id == "hadrians_wall":
		_add_milestone_pillar(Vector3(0.50, 0.16, 0.28))
		return 1.55

	_add_milestone_pillar(Vector3(-0.42, 0.16, 0.32))
	return 1.50


func _build_stredovek_vignette(city_id: String, _enc_type: String, _env_preset: String) -> float:
	var yaw := _det_yaw(0.30)
	if _is_boss or city_id == "prague":
		_spawn_boss_or_fallback("medieval_castle", Vector3(0.0, 0.16, 0.0), 0.60)
		_add_tourney_pavilion(Vector3(-0.68, 0.16, -0.34), Color(0.80, 0.22, 0.18))
		_add_tourney_pavilion(Vector3(0.70, 0.16, -0.30), Color(0.22, 0.38, 0.68))
		return 2.45

	if city_id in ["paris", "karlstejn", "vienna"]:
		_spawn_kit("medieval_castle", Vector3(0.0, 0.14, -0.06), yaw, Vector3.ONE * 0.74)
		_add_tourney_pavilion(Vector3(0.54, 0.16, 0.26), Color(0.78, 0.24, 0.18))
		return 1.85

	if city_id in ["nuremberg", "danube_inn", "vysehrad"]:
		_spawn_kit("medieval_bridge", Vector3(0.0, 0.14, -0.04), yaw, Vector3.ONE * 0.76)
		_add_crates_cluster(Vector3(-0.44, 0.16, 0.32), 2)
		return 1.60

	if city_id == "kutna_alembic":
		_spawn_kit("medieval_mine", Vector3(0.0, 0.14, -0.06), yaw, Vector3.ONE * 0.78)
		_add_crates_cluster(Vector3(0.46, 0.16, 0.28), 3)
		return 1.65

	_spawn_kit("medieval_village", Vector3(0.0, 0.14, -0.04), yaw, Vector3.ONE * 0.78)
	_add_crates_cluster(Vector3(-0.42, 0.16, 0.30), 2)
	return 1.60


func _build_objavy_vignette(city_id: String, enc_type: String, is_ship: bool) -> float:
	var yaw := _det_yaw(0.40)
	if _is_boss or city_id == "port_royal":
		_spawn_boss_or_fallback("pirate_fort", Vector3(0.0, 0.16, 0.0), 0.60)
		_spawn_kit("pirate_fort", Vector3(-0.62, 0.14, -0.42), 0.35, Vector3.ONE * 0.42)
		_add_harbor_buoy(Vector3(0.68, 0.16, 0.36))
		_add_crates_cluster(Vector3(-0.44, 0.16, 0.36), 3)
		return 2.40

	if city_id == "fort_charles" or enc_type == "ELITE":
		_spawn_kit("pirate_fort", Vector3(0.0, 0.14, -0.06), yaw, Vector3.ONE * 0.76)
		_add_barricade(Vector3(-0.36, 0.16, 0.36), 0.25)
		_add_crates_cluster(Vector3(0.40, 0.16, 0.34), 2)
		return 1.85

	if city_id in ["tortuga_wharf", "herring_cove"]:
		_spawn_kit("pirate_harbor", Vector3(0.0, 0.14, -0.06), yaw, Vector3.ONE * 0.76)
		_add_wooden_pier(Vector3(0.42, 0.16, 0.36), -0.35)
		_add_crates_cluster(Vector3(0.24, 0.16, 0.40), 3)
		return 1.75

	_spawn_kit("pirate_island", Vector3(0.0, 0.14, -0.06), yaw, Vector3.ONE * 0.76)
	_spawn_kit("palm", Vector3(-0.48, 0.14, -0.32), 0.8, Vector3.ONE * 0.46)
	if is_ship:
		_add_harbor_buoy(Vector3(0.56, 0.16, 0.32))
	_add_crates_cluster(Vector3(0.36, 0.16, 0.34), 2)
	return 1.65


func _build_prohibicia_vignette(city_id: String, _enc_type: String, _env_preset: String) -> float:
	var yaw := _det_yaw(0.25)
	if _is_boss or city_id == "palm_island":
		_spawn_boss_or_fallback("chicago_tower", Vector3(0.0, 0.16, 0.0), 0.60)
		_spawn_kit("palm", Vector3(-0.72, 0.14, -0.36), 0.4, Vector3.ONE * 0.48)
		_add_streetlamp_post(Vector3(0.58, 0.16, 0.34))
		_add_streetlamp_post(Vector3(-0.56, 0.16, -0.18))
		return 2.45

	if city_id in ["brooklyn", "two_hats_room"]:
		_spawn_kit("chicago_speakeasy", Vector3(0.0, 0.14, -0.04), yaw, Vector3.ONE * 0.78)
		_add_streetlamp_post(Vector3(0.54, 0.16, 0.32))
		_add_crates_cluster(Vector3(-0.44, 0.16, 0.32), 2)
		return 1.70

	if city_id in ["east_river", "biscayne_bay"]:
		_spawn_kit("chicago_rail", Vector3(0.0, 0.14, -0.04), yaw, Vector3.ONE * 0.76)
		_add_streetlamp_post(Vector3(-0.52, 0.16, 0.30))
		_add_wooden_pier(Vector3(0.42, 0.16, 0.36), -0.35)
		return 1.75

	if city_id in ["chicago", "union_station"]:
		_spawn_kit("chicago_tower", Vector3(0.0, 0.14, -0.06), yaw, Vector3.ONE * 0.74)
		_add_streetlamp_post(Vector3(0.54, 0.16, 0.30))
		_add_streetlamp_post(Vector3(-0.52, 0.16, 0.24))
		return 2.05

	_spawn_kit("chicago_warehouse", Vector3(0.0, 0.14, -0.04), yaw, Vector3.ONE * 0.76)
	_add_streetlamp_post(Vector3(0.50, 0.16, 0.32))
	_add_crates_cluster(Vector3(-0.42, 0.16, 0.34), 3)
	return 1.75


func _spawn_boss_or_fallback(fallback_kit: String, pos: Vector3, boss_scale: float) -> void:
	var boss_path := str(BOSS_GLB_PATHS.get(era_id, ""))
	var boss_glb := _load_kit_node(boss_path)
	if boss_glb != null:
		boss_glb.scale = Vector3.ONE * boss_scale
		boss_glb.position = pos
		_apply_materials(boss_glb)
		_vignette_static.add_child(boss_glb)
	else:
		_spawn_kit(fallback_kit, pos, 0.2, Vector3.ONE * 0.85)


func _spawn_kit(kit_key: String, pos: Vector3, rot_y: float, sc: Vector3) -> Node3D:
	var path := str(KIT_PATHS.get(kit_key, ""))
	var inst := _load_kit_node(path)
	if inst == null:
		return null
	inst.position = pos
	inst.rotation.y = rot_y
	inst.scale = sc
	_apply_materials(inst)
	_vignette_static.add_child(inst)
	return inst


func _load_kit_node(res_path: String) -> Node3D:
	if res_path.is_empty():
		return null
	if _kit_loader.is_valid():
		var loaded: Variant = _kit_loader.call(res_path)
		if loaded is Node3D:
			return loaded as Node3D
	if ResourceLoader.exists(res_path):
		var packed := ResourceLoader.load(res_path) as PackedScene
		if packed != null:
			return packed.instantiate() as Node3D
	return null


func _apply_materials(node: Node) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			for si in range(mi.mesh.get_surface_count()):
				var surf_mat := mi.get_active_material(si)
				var sname := surf_mat.resource_name if surf_mat != null else ""
				if sname.is_empty():
					sname = mi.name
				mi.set_surface_override_material(si, _resolve_mat(sname, _accent_col))
	for ch in node.get_children():
		_apply_materials(ch)


func _resolve_mat(slot_name: String, accent_col: Color) -> Material:
	if _mat_provider.is_valid():
		var m: Variant = _mat_provider.call(slot_name, era_id, accent_col)
		if m is Material:
			return m as Material
	var key := "%s|%s" % [era_id, slot_name]
	if _fallback_mats.has(key):
		return _fallback_mats[key] as Material
	var mat := StandardMaterial3D.new()
	mat.roughness = 0.85
	mat.albedo_color = accent_col.lerp(Color(0.68, 0.58, 0.44), 0.55)
	_fallback_mats[key] = mat
	return mat


func _det_yaw(spread: float) -> float:
	return float((encounter_idx * 37) % 100) * 0.01 * spread - spread * 0.5


func _add_oasis_pool(pos: Vector3, radius: float) -> void:
	var pool := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius * 1.04
	cm.height = 0.04
	cm.radial_segments = 18
	pool.mesh = cm
	var w_key := "oasis_water"
	var wmat := _fallback_mats.get(w_key, null) as StandardMaterial3D
	if wmat == null:
		wmat = StandardMaterial3D.new()
		wmat.albedo_color = Color(0.14, 0.48, 0.52, 0.92)
		wmat.roughness = 0.18
		wmat.metallic = 0.15
		wmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_fallback_mats[w_key] = wmat
	pool.material_override = wmat
	pool.position = pos
	_vignette_static.add_child(pool)


func _add_canvas_tent(pos: Vector3, rot_y: float, tint: Color) -> void:
	var tent := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.02
	cm.bottom_radius = 0.24
	cm.height = 0.26
	cm.radial_segments = 4
	tent.mesh = cm
	var t_key := "tent_%s" % tint.to_html(false)
	var tmat := _fallback_mats.get(t_key, null) as StandardMaterial3D
	if tmat == null:
		tmat = StandardMaterial3D.new()
		tmat.albedo_color = tint
		tmat.roughness = 0.90
		_fallback_mats[t_key] = tmat
	tent.material_override = tmat
	tent.position = pos + Vector3(0.0, 0.13, 0.0)
	tent.rotation.y = rot_y
	_vignette_static.add_child(tent)


func _add_obelisk_plinth(pos: Vector3, height: float) -> void:
	var shaft := MeshInstance3D.new()
	var sm := CylinderMesh.new()
	sm.top_radius = 0.045
	sm.bottom_radius = 0.09
	sm.height = height
	sm.radial_segments = 4
	shaft.mesh = sm
	shaft.material_override = _resolve_mat("mat_sandstone", _accent_col)
	shaft.position = pos + Vector3(0.0, height * 0.5, 0.0)
	shaft.rotation.y = PI * 0.25
	_vignette_static.add_child(shaft)

	var cap := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.005
	cm.bottom_radius = 0.05
	cm.height = 0.09
	cm.radial_segments = 4
	cap.mesh = cm
	cap.material_override = _resolve_mat("mat_gold", _accent_col)
	cap.position = pos + Vector3(0.0, height + 0.045, 0.0)
	cap.rotation.y = PI * 0.25
	_vignette_static.add_child(cap)


func _add_wooden_pier(pos: Vector3, rot_y: float) -> void:
	var deck := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.56, 0.06, 0.26)
	deck.mesh = bm
	deck.material_override = _resolve_mat("mat_wood", _accent_col)
	deck.position = pos + Vector3(0.0, 0.03, 0.0)
	deck.rotation.y = rot_y
	_vignette_static.add_child(deck)


func _add_barricade(pos: Vector3, rot_y: float) -> void:
	var bar := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.42, 0.14, 0.08)
	bar.mesh = bm
	bar.material_override = _resolve_mat("mat_wood", _accent_col)
	bar.position = pos + Vector3(0.0, 0.07, 0.0)
	bar.rotation.y = rot_y
	_vignette_static.add_child(bar)


func _add_crates_cluster(pos: Vector3, count: int) -> void:
	var wood_mat := _resolve_mat("mat_wood", _accent_col)
	for i in range(count):
		var crate := MeshInstance3D.new()
		var bm := BoxMesh.new()
		var sz := 0.11 if i == 0 else 0.085
		bm.size = Vector3(sz, sz, sz)
		crate.mesh = bm
		crate.material_override = wood_mat
		var off := Vector3(float(i % 2) * 0.12 - 0.05, sz * 0.5 + (0.09 if i >= 2 else 0.0), float(i / 2) * 0.09)
		crate.position = pos + off
		crate.rotation.y = float(i) * 0.55
		_vignette_static.add_child(crate)


func _add_milestone_pillar(pos: Vector3) -> void:
	var col := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.065
	cm.bottom_radius = 0.08
	cm.height = 0.38
	cm.radial_segments = 10
	col.mesh = cm
	col.material_override = _resolve_mat("mat_marble", _accent_col)
	col.position = pos + Vector3(0.0, 0.19, 0.0)
	_vignette_static.add_child(col)


func _add_tourney_pavilion(pos: Vector3, tint: Color) -> void:
	var base := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.18
	bm.bottom_radius = 0.20
	bm.height = 0.20
	bm.radial_segments = 6
	base.mesh = bm
	var p_key := "pavilion_%s" % tint.to_html(false)
	var mat := _fallback_mats.get(p_key, null) as StandardMaterial3D
	if mat == null:
		mat = StandardMaterial3D.new()
		mat.albedo_color = tint
		mat.roughness = 0.84
		_fallback_mats[p_key] = mat
	base.material_override = mat
	base.position = pos + Vector3(0.0, 0.10, 0.0)
	_vignette_static.add_child(base)

	var roof := MeshInstance3D.new()
	var rm := CylinderMesh.new()
	rm.top_radius = 0.01
	rm.bottom_radius = 0.22
	rm.height = 0.18
	rm.radial_segments = 6
	roof.mesh = rm
	roof.material_override = _resolve_mat("mat_gold", _accent_col)
	roof.position = pos + Vector3(0.0, 0.29, 0.0)
	_vignette_static.add_child(roof)


func _add_harbor_buoy(pos: Vector3) -> void:
	var buoy := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.03
	cm.bottom_radius = 0.09
	cm.height = 0.24
	cm.radial_segments = 8
	buoy.mesh = cm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.84, 0.22, 0.18)
	mat.roughness = 0.72
	buoy.material_override = mat
	buoy.position = pos + Vector3(0.0, 0.12, 0.0)
	_vignette_static.add_child(buoy)


func _add_streetlamp_post(pos: Vector3) -> void:
	var post := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.022
	pm.bottom_radius = 0.036
	pm.height = 0.44
	pm.radial_segments = 6
	post.mesh = pm
	post.material_override = _resolve_mat("mat_steel", _accent_col)
	post.position = pos + Vector3(0.0, 0.22, 0.0)
	_vignette_static.add_child(post)

	# Emissive 1920s globe — NO OmniLight3D to preserve <= 7 lights OpenGL 3.3 budget.
	var globe := MeshInstance3D.new()
	var gm := SphereMesh.new()
	gm.radius = 0.075
	gm.height = 0.15
	gm.radial_segments = 8
	gm.rings = 4
	globe.mesh = gm
	globe.material_override = _resolve_mat("mat_beacon", _accent_col)
	globe.position = pos + Vector3(0.0, 0.46, 0.0)
	_vignette_static.add_child(globe)
