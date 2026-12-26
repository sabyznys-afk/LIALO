extends SceneTree

## Phase 6 Stage C automated verification (headless, fast, zero save mutation).

const RegionWeatherController := preload("res://scripts/world/region_weather_controller.gd")
const RegionalEnvDiorama25DScript := preload("res://scripts/ui/regional_env_diorama_25d.gd")
const RomeCampaignWorldBuilder := preload("res://scripts/world/rome_campaign_world_builder.gd")
const CampaignAmbientWildlife := preload("res://scripts/world/campaign_ambient_wildlife.gd")
const CampaignEncounterAtlas := preload("res://scripts/campaign/campaign_encounter_atlas.gd")
const Toon := preload("res://scripts/toon_style.gd")
const CampaignAssetRegistry := preload("res://scripts/world/campaign_asset_registry.gd")

var _passed := 0
var _failed := 0


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s" % msg)
	else:
		_failed += 1
		push_error("  [FAIL] %s" % msg)


func _init() -> void:
	create_timer(60.0).timeout.connect(func() -> void:
		push_error("TIMEOUT: verify_phase6_stage_c.gd exceeded 60s")
		quit(124)
	)
	call_deferred("_run")


func _run() -> void:
	print("=== verify_phase6_stage_c.gd ===")

	# 1. Prehistoric Ukraine weather preset exists and is NOT rain streaks!
	_check(RegionWeatherController.ERA_WEATHER_PRESETS.has("pravek_ua"), "RegionWeatherController has explicit pravek_ua preset")
	var pw: Dictionary = RegionWeatherController.ERA_WEATHER_PRESETS.get("pravek_ua", {})
	_check(not bool(pw.get("mote_is_streak", true)), "pravek_ua weather uses sunlit motes (no rain streaks)")

	# 2. Build Prehistoric Ukraine diorama & inspect relief, bridge rocks, road alignment, clouds, birds
	var dio := RegionalEnvDiorama25DScript.new()
	root.add_child(dio)
	await process_frame
	var prv_encs := CampaignEncounterAtlas.get_era_encounters("pravek_ua")
	dio.set_era("pravek_ua", prv_encs)
	await process_frame

	var min_h := 999.0
	var max_h := -999.0
	var max_north := -999.0
	for zi in range(-28, 28, 2):
		for xi in range(-44, 44, 3):
			var y := float(dio.call("_sample_terrain_h", "pravek_ua", float(xi), float(zi)))
			min_h = minf(min_h, y)
			max_h = maxf(max_h, y)
			if zi <= -14:
				max_north = maxf(max_north, y)
	_check((max_h - min_h) >= 4.5, "pravek_ua terrain relief span >= 4.5 (got %.2f, min=%.2f max=%.2f)" % [max_h - min_h, min_h, max_h])
	_check(max_north >= 7.0, "pravek_ua northern massif >= 7.0 (got %.2f)" % max_north)

	var br := dio.find_child("PrehistoricTimberBridge", true, false)
	_check(br != null, "PrehistoricTimberBridge exists")
	if br != null:
		var visible_stone_boxes := 0
		var st: Array[Node] = [br]
		while not st.is_empty():
			var c: Node = st.pop_back()
			if "stone_base" in c.name.to_lower() and c is Node3D and (c as Node3D).visible:
				visible_stone_boxes += 1
			for ch in c.get_children():
				st.append(ch)
		_check(visible_stone_boxes == 0, "Flat grey rectangular stone_base boxes hidden (visible=%d)" % visible_stone_boxes)

	var br_rocks := dio.find_child("PrehistoricBridgeRocks", true, false)
	_check(br_rocks != null and br_rocks.get_child_count() >= 6, "Natural irregular bridge rock formations & ramps spawned (count=%d)" % (br_rocks.get_child_count() if br_rocks != null else 0))

	var wl: Array = dio.get("_wildlife_actors")
	var fast_birds := 0
	var clr_ok := true
	for a in wl:
		if a is Dictionary and String((a as Dictionary).get("kind", "")) == "bird":
			if absf(float((a as Dictionary).get("speed", 0.0))) >= 0.14:
				fast_birds += 1
			var hfn: Variant = (a as Dictionary).get("height_fn", Callable())
			if not (hfn is Callable and (hfn as Callable).is_valid()):
				clr_ok = false
	_check(fast_birds >= 2, "Prehistoric birds have increased flight speed >= 0.14 (count=%d)" % fast_birds)
	_check(clr_ok, "Prehistoric birds enforce terrain clearance floor via height_fn")

	# 3. Build Imperial Rome diorama & inspect mountains, sea mesh resolution, sunlit drifting clouds
	var rim_encs := CampaignEncounterAtlas.get_era_encounters("rim")
	dio.set_era("rim", rim_encs)
	await process_frame

	var r_min := 999.0
	var r_max := -999.0
	var rs := RomeCampaignWorldBuilder.GEO_SCALE
	for zi in range(-36, 36, 3):
		for xi in range(-44, 44, 4):
			var ry := RomeCampaignWorldBuilder.sample_height(float(xi) * rs, float(zi) * rs, [])
			r_min = minf(r_min, ry)
			r_max = maxf(r_max, ry)
	_check((r_max - r_min) >= 7.0, "Imperial Rome mountain relief span >= 7.0 (got %.2f)" % (r_max - r_min))

	var sea := dio.find_child("TyrrhenianBayWater", true, false) as MeshInstance3D
	_check(sea != null and sea.mesh != null, "TyrrhenianBayWater exists")
	if sea != null and sea.mesh != null:
		var v_cnt: int = (sea.mesh as ArrayMesh).surface_get_array_len(0) if sea.mesh is ArrayMesh else 0
		_check(v_cnt >= 10000, "TyrrhenianBayWater has high-res coastal mesh (verts=%d)" % v_cnt)

	var fog_arr: Array = dio.get("_anim_fog")
	var shader_clouds := 0
	var drifting_clouds := 0
	for f in fog_arr:
		if f is MeshInstance3D and "RomeHorizonCloud" in f.name:
			if (f as MeshInstance3D).material_override is ShaderMaterial:
				shader_clouds += 1
			if f.has_meta("wind_vel"):
				drifting_clouds += 1
	_check(shader_clouds >= 18, "Rome clouds use soft sunlit ShaderMaterial (count=%d)" % shader_clouds)
	_check(drifting_clouds >= 18, "Rome clouds have continuous wind_vel drift (count=%d)" % drifting_clouds)

	dio.queue_free()
	Toon.clear_caches()
	CampaignAssetRegistry.clear_runtime_caches()
	await process_frame
	await process_frame

	print("=== verify_phase6_stage_c.gd: %d passed, %d failed ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
