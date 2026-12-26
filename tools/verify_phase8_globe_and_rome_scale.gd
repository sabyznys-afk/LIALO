extends SceneTree
## Headless verification script for Phase 8 Globe & Rome Scale:
## - P8-33: Roman campaign map expanded ~5x (92x58 -> 206x130 playable, 360x240 skirt),
##          camera pan/zoom bounds, grounded landmarks, Via Appia, Tiber bridge, Apennines,
##          and MultiMesh visibility_range_end LOD culling.
## - P8-19: Siberia pin (~62°N, 105°E) on GeographicLocator / GlobalWorldGlobe3D (if present).
## - P8-20: Hidden Agartha secret pin on fresh save + polar-safe coords when revealed (if present).
## - P8-21: Moon orbital node + celestial_destination_selected signal (if present).

const RomeCampaignWorldBuilder := preload("res://scripts/world/rome_campaign_world_builder.gd")
const CampaignCameraConfig := preload("res://scripts/world/campaign_camera_config.gd")
const CampaignEncounterAtlas := preload("res://scripts/campaign/campaign_encounter_atlas.gd")
const RegionalEnvDiorama25D := preload("res://scripts/ui/regional_env_diorama_25d.gd")

var _passed: int = 0
var _failed: int = 0


func _init() -> void:
	create_timer(60.0).timeout.connect(func() -> void:
		print("FAIL: verify_phase8_globe_and_rome_scale timed out (60s)")
		quit(124)
	)
	call_deferred("_run")


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("PASS: " + msg)
	else:
		_failed += 1
		push_error("FAIL: " + msg)
		print("FAIL: " + msg)


func _skip(msg: String) -> void:
	print("SKIP: " + msg)


func _verify_rome_scale() -> void:
	print("=== Verifying P8-33: Imperial Rome 5x Scale ===")
	var ww := RomeCampaignWorldBuilder.WORLD_W
	var wd := RomeCampaignWorldBuilder.WORLD_D
	var tw := RomeCampaignWorldBuilder.TERRAIN_W
	var td := RomeCampaignWorldBuilder.TERRAIN_D
	var area_ratio := (ww * wd) / (92.0 * 58.0)

	_check(ww >= 200.0, "Rome WORLD_W >= 200 (got %.1f)" % ww)
	_check(wd >= 125.0, "Rome WORLD_D >= 125 (got %.1f)" % wd)
	_check(area_ratio >= 4.8 and area_ratio <= 5.4, "Rome playable area ~5x of 92x58 (got %.2fx)" % area_ratio)
	_check(tw >= 340.0, "Rome TERRAIN_W skirt >= 340 (got %.1f)" % tw)
	_check(td >= 220.0, "Rome TERRAIN_D skirt >= 220 (got %.1f)" % td)
	_check(RomeCampaignWorldBuilder.GRID_COLS <= 240 and RomeCampaignWorldBuilder.GRID_ROWS <= 180,
		"Rome terrain grid healthy for GL 3.3 (%dx%d)" % [RomeCampaignWorldBuilder.GRID_COLS, RomeCampaignWorldBuilder.GRID_ROWS])

	# Camera config checks
	var min_z := CampaignCameraConfig.get_min_zoom("rim")
	var def_z := CampaignCameraConfig.get_default_zoom("rim")
	var max_z := CampaignCameraConfig.get_max_zoom("rim")
	var cam_cfg := CampaignCameraConfig.get_era_config("rim")
	_check(min_z < def_z and def_z < max_z, "Rome camera zoom ordered (min=%.2f def=%.2f max=%.2f)" % [min_z, def_z, max_z])
	_check(def_z <= 0.36, "Rome default zoom frames expanded 206x130 map (got %.2f)" % def_z)
	_check(float(cam_cfg.get("min_terrain_clearance", 0.0)) >= 7.0, "Rome min_terrain_clearance >= 7.0")

	# Instantiate diorama and build rim world
	var diorama := RegionalEnvDiorama25D.new()
	diorama.size = Vector2(1366, 768)
	root.add_child(diorama)
	await process_frame

	var encounters := CampaignEncounterAtlas.get_era_encounters("rim")
	diorama.set_era("rim", encounters)
	await process_frame

	var metrics: Dictionary = diorama.get_world_metrics()
	_check(bool(metrics.get("terrain_ok", false)), "Rome sculpted terrain mesh built")
	_check(int(metrics.get("water_mesh_count", 0)) >= 3, "Rome water meshes >= 3 (got %d)" % int(metrics.get("water_mesh_count", 0)))

	# Check camera pan bounds cover expanded footprint
	var pan_bounds := diorama.get_pan_bounds(min_z)
	_check(pan_bounds.size.x >= 160.0 and pan_bounds.size.y >= 90.0,
		"Rome pan bounds cover expanded map at min_zoom (got %.1fx%.1f)" % [pan_bounds.size.x, pan_bounds.size.y])

	# Check landmarks grounded and finite
	var lpts := diorama.get_landmark_world_positions()
	_check(lpts.size() == 10, "Rome 10 encounter landmarks spawned (got %d)" % lpts.size())
	if lpts.size() == 10:
		var span_x := lpts[9].x - lpts[0].x
		_check(span_x >= 110.0, "Rome W-E encounter span scaled for 206x130 (got %.1f)" % span_x)
		var all_finite := true
		for p in lpts:
			if not (is_finite(p.x) and is_finite(p.y) and is_finite(p.z)):
				all_finite = false
		_check(all_finite, "Rome encounter landmark positions are finite")

	# Check building grounding & presence of Via Appia, Tiber bridge, Apennines, MultiMesh LOD
	var bpts: Array = metrics.get("building_pts", [])
	_check(bpts.size() >= 8 and bpts.size() <= 10, "Rome intentional buildings 8..10 (got %d)" % bpts.size())
	var grounded_ok := true
	var worst_gap := 0.0
	for bp_v in bpts:
		if bp_v is Vector3:
			var bp := bp_v as Vector3
			if not (is_finite(bp.x) and is_finite(bp.y) and is_finite(bp.z)):
				grounded_ok = false
				continue
			var th := RomeCampaignWorldBuilder.sample_height(bp.x, bp.z, lpts)
			var gap := bp.y - th
			worst_gap = maxf(worst_gap, gap)
			if gap > 0.65:
				grounded_ok = false
	_check(grounded_ok, "Rome buildings grounded with zero floating (worst_gap=%.3f)" % worst_gap)

	var found_road := diorama.find_child("RomeViaAppiaRoad", true, false) != null
	var found_bridge := diorama.find_child("RomeTiberBridgeGroup_0", true, false) != null
	var found_apennines := diorama.find_child("RomeDistantApennines_MM", true, false) != null
	_check(found_road, "P8-30: RomeViaAppiaRoad present")
	_check(found_bridge, "RomeTiberBridgeGroup_0 present")
	_check(found_apennines, "P8-32: RomeDistantApennines_MM present")

	# Verify MultiMeshInstance3D vegetation/crags have visibility_range_end set
	var mm_checked := 0
	var mm_with_vis_end := 0
	for mm_name in ["RomeCypressCanopy_MM", "RomeOliveGrovesCanopy_MM", "RomeGrassTufts_MM", "RomeApennineCrags_MM", "RomeShoreReeds_MM"]:
		var n := diorama.find_child(mm_name, true, false)
		if n is MultiMeshInstance3D:
			mm_checked += 1
			if (n as MultiMeshInstance3D).visibility_range_end > 0.0:
				mm_with_vis_end += 1
	_check(mm_checked >= 3 and mm_with_vis_end == mm_checked,
		"Rome foliage/crag MultiMeshes set visibility_range_end (%d/%d)" % [mm_with_vis_end, mm_checked])

	# Verify northern Apennine ridge relief is elevated (P8-32)
	var north_h := RomeCampaignWorldBuilder.sample_height(0.0, -42.0 * RomeCampaignWorldBuilder.GEO_SCALE, [])
	var valley_h := RomeCampaignWorldBuilder.sample_height(0.0, 0.0, [])
	_check(north_h > valley_h + 2.5, "P8-32: Northern Apennines rise cleanly above valley (north=%.2f valley=%.2f)" % [north_h, valley_h])

	diorama.queue_free()
	await process_frame


func _verify_globe_features() -> void:
	print("=== Verifying P8-19 / P8-20 / P8-21: Globe & Celestial ===")
	var loc_path := "res://scripts/world/geographic_locator.gd"
	var globe_path := "res://scripts/ui/global_world_globe_3d.gd"

	var loc_script := ResourceLoader.load(loc_path) as Script
	_check(loc_script != null, "GeographicLocator script loaded")
	if loc_script != null:
		var exp_dict: Dictionary = loc_script.get("EXPANSION_GEO_SPECS") as Dictionary
		_check(exp_dict.has("siberia"), "P8-19: siberia registered in EXPANSION_GEO_SPECS")
		if exp_dict.has("siberia"):
			var sc: Dictionary = exp_dict["siberia"] as Dictionary
			var lat := float(sc.get("lat", 0.0))
			var lon := float(sc.get("lon", 0.0))
			_check(absf(lat - 62.0) <= 6.0 and absf(lon - 105.0) <= 10.0,
				"P8-19: siberia pin near 62N/105E (got %.1f, %.1f)" % [lat, lon])
			_check(not bool(sc.get("playable", true)), "P8-19: siberia is non-playable")
			_check(bool(sc.get("visible_by_default", false)), "P8-19: siberia visible by default")

		_check(exp_dict.has("agartha_secret"), "P8-20: agartha_secret registered in EXPANSION_GEO_SPECS")
		if exp_dict.has("agartha_secret"):
			var ac: Dictionary = exp_dict["agartha_secret"] as Dictionary
			var alat := float(ac.get("lat", 0.0))
			var alon := float(ac.get("lon", 0.0))
			_check(is_finite(alat) and is_finite(alon) and absf(alat) <= 89.5,
				"P8-20: agartha_secret coords are finite & polar-safe (lat=%.2f lon=%.2f)" % [alat, alon])
			_check(not bool(ac.get("visible_by_default", true)), "P8-20: agartha_secret hidden by default")

	var globe_script := ResourceLoader.load(globe_path) as Script
	_check(globe_script != null, "GlobalWorldGlobe3D script loaded")
	if globe_script != null:
		var globe: Object = globe_script.new()
		if globe is Node:
			(globe as Node).name = "VerifyGlobe3D"
			root.add_child(globe)
			await process_frame
			_check(globe.has_signal("celestial_destination_selected"),
				"P8-21: GlobalWorldGlobe3D declares celestial_destination_selected signal")
			if globe.has_method("get_moon_node"):
				var moon_n: Node = globe.call("get_moon_node")
				_check(moon_n != null, "P8-21: get_moon_node() returns orbital Moon node")
			if globe.has_method("is_secret_agartha_revealed") and globe.has_method("set_secret_agartha_revealed"):
				_check(not bool(globe.call("is_secret_agartha_revealed")),
					"P8-20: agartha_secret hidden on fresh save")
				globe.call("set_secret_agartha_revealed", true)
				_check(bool(globe.call("is_secret_agartha_revealed")),
					"P8-20: set_secret_agartha_revealed(true) toggles revealed state")
				globe.call("set_secret_agartha_revealed", false)
			(globe as Node).queue_free()
			await process_frame


func _run() -> void:
	await _verify_rome_scale()
	await _verify_globe_features()
	await process_frame
	await process_frame
	print("PHASE8_C_VERIFY: passed=%d failed=%d" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
