extends SceneTree
## Headless verifier for the Premium 3D Planet Globe:
## - Natural Earth 1:50m catalog & Country LUT lookups (EGY, ITA, CZE, UKR, USA, Ocean)
## - 3-Tier Hierarchical LOD switching (LOD 1 -> LOD 2 -> LOD 3 curved relief patch)
## - Non-blocking async tile streaming + LRU eviction (max 4 cached tiles)
## - Ray-sphere screen picking & free polar orbit (+/-84.5 deg)

const GlobalWorldGlobe3D := preload("res://scripts/ui/global_world_globe_3d.gd")
const DownpourRootScript := preload("res://scripts/downpour_root.gd")

var _failed: int = 0
var _globe: GlobalWorldGlobe3D = null


func _assert_true(cond: bool, msg: String) -> void:
	if not cond:
		push_error("FAIL: " + msg)
		print("FAIL: " + msg)
		_failed += 1


func _init() -> void:
	create_timer(60.0).timeout.connect(func() -> void:
		print("FAIL: verify_premium_planet_globe timed out (60s)")
		quit(124)
	)
	call_deferred("_run")


func _pump_until(pred: Callable, max_sec: float = 4.0) -> bool:
	var elapsed: float = 0.0
	var step: float = 0.04
	while elapsed < max_sec:
		_globe._process(step)
		if bool(pred.call()):
			return true
		await create_timer(step).timeout
		elapsed += step
	return bool(pred.call())


func _run() -> void:
	print("=== verify_premium_planet_globe: Init ===")
	_globe = GlobalWorldGlobe3D.new()
	_globe.size = Vector2(1366, 768)
	root.add_child(_globe)
	await create_timer(0.05).timeout

	var prof := {
		"gold": 150,
		"visited_eras": ["antika", "rim"],
		"unlocked_eras": ["antika", "rim", "stredovek"],
		"era_cleared": {"antika": true},
		"revealed_routes": ["antika_to_rim"],
		"encounter_wins": {},
	}
	_globe.prewarm_globe(prof, "en", 0)
	_globe.visible = true
	await create_timer(0.05).timeout

	var tel0: Dictionary = _globe.get_lod_telemetry()
	print("Initial telemetry: ", tel0)
	_assert_true(int(tel0.get("countries_count", 0)) >= 240, "Expected >= 240 Natural Earth countries, got %s" % str(tel0.get("countries_count", 0)))

	# 1. Country LUT Lookups across continents + ocean
	var streamer = _globe._lod_streamer
	_assert_true(streamer != null, "PlanetLodStreamer must be instantiated on globe")

	var egy: Dictionary = streamer.lookup_country_at_lat_lon(26.8, 30.8)
	_assert_true(str(egy.get("iso_a3", "")) == "EGY", "Expected EGY at (26.8, 30.8), got %s" % str(egy))
	_assert_true(str(egy.get("era_id", "")) == "antika", "Expected antika era_id on EGY, got %s" % str(egy))

	var ita: Dictionary = streamer.lookup_country_at_lat_lon(42.8, 12.6)
	_assert_true(str(ita.get("iso_a3", "")) == "ITA", "Expected ITA at (42.8, 12.6), got %s" % str(ita))
	_assert_true(str(ita.get("era_id", "")) == "rim", "Expected rim era_id on ITA, got %s" % str(ita))

	var cze: Dictionary = streamer.lookup_country_at_lat_lon(49.8, 15.5)
	_assert_true(str(cze.get("iso_a3", "")) == "CZE", "Expected CZE at (49.8, 15.5), got %s" % str(cze))
	_assert_true(str(cze.get("era_id", "")) == "stredovek", "Expected stredovek era_id on CZE, got %s" % str(cze))

	var ukr: Dictionary = streamer.lookup_country_at_lat_lon(49.0, 31.4)
	_assert_true(str(ukr.get("iso_a3", "")) == "UKR", "Expected UKR at (49.0, 31.4), got %s" % str(ukr))
	_assert_true(str(ukr.get("era_id", "")) == "prehistoric_placeholder", "Expected prehistoric_placeholder era_id on UKR, got %s" % str(ukr))

	var usa: Dictionary = streamer.lookup_country_at_lat_lon(41.8, -87.6)
	_assert_true(str(usa.get("iso_a3", "")) == "USA", "Expected USA at (41.8, -87.6), got %s" % str(usa))

	var ocean: Dictionary = streamer.lookup_country_at_lat_lon(25.0, -40.0)
	_assert_true(ocean.is_empty(), "Expected empty ocean at (25.0, -40.0), got %s" % str(ocean))

	# 0. Verify 5x Massive Planet Scale & Comics Disabled Flag
	_assert_true(GlobalWorldGlobe3D.GLOBE_RADIUS >= 25.0, "Expected 5x GLOBE_RADIUS >= 25.0, got %.2f" % GlobalWorldGlobe3D.GLOBE_RADIUS)
	_assert_true(not bool(DownpourRootScript.COMICS_ENABLED), "Comics must be disabled in DownpourRoot.COMICS_ENABLED")

	# 2. LOD 1 -> LOD 2 -> LOD 3 Progression + Raycast Picking (5x planet scale R=27.0)
	_globe.set_camera_orbit_immediate(26.8, 30.8, 54.0)
	var tel_lod1: Dictionary = _globe.get_lod_telemetry()
	_assert_true(int(tel_lod1.get("active_lod", 0)) == 1, "Expected LOD 1 at dist 54.0, got %s" % str(tel_lod1))

	var selected_ok: bool = _globe.select_country_by_iso("EGY", 38.5)
	_assert_true(selected_ok, "select_country_by_iso(EGY) failed")
	_globe.set_camera_orbit_immediate(26.8, 30.8, 38.5)

	# Verify screen-center raycast hits Egypt when camera looks straight at (26.8, 30.8)
	var center_hit: Dictionary = _globe._screen_to_globe_lat_lon(_globe.size * 0.5)
	_assert_true(not center_hit.is_empty(), "Screen center ray-sphere hit must succeed (size=%s)" % str(_globe.size))
	if not center_hit.is_empty():
		var hit_country: Dictionary = streamer.lookup_country_at_lat_lon(float(center_hit["lat"]), float(center_hit["lon"]))
		_assert_true(str(hit_country.get("iso_a3", "")) == "EGY", "Center screen raycast should pick EGY, got %s (hit=%s)" % [str(hit_country), str(center_hit)])

	var got_egy_tile: bool = await _pump_until(func() -> bool:
		var t: Dictionary = _globe.get_lod_telemetry()
		return int(t.get("active_lod", 0)) == 2 and str(t.get("active_tile_id", "")) == "egypt_nile"
	, 5.0)
	_assert_true(got_egy_tile, "Expected LOD 2 with egypt_nile active, got %s" % str(_globe.get_lod_telemetry()))

	# Zoom into LOD 3 (Alps / Bohemia local terrain patch)
	_globe.set_camera_orbit_immediate(47.2, 11.4, 31.2)
	var got_local_patch: bool = await _pump_until(func() -> bool:
		var t: Dictionary = _globe.get_lod_telemetry()
		return int(t.get("active_lod", 0)) == 3 and bool(t.get("local_patch_active", false)) and float(t.get("local_patch_max_disp", 0.0)) > 0.015
	, 5.0)
	_assert_true(got_local_patch, "Expected LOD 3 with active displaced terrain patch, got %s" % str(_globe.get_lod_telemetry()))

	# 3. Visit all 6 regions to test LRU eviction (MAX_CACHED_TILES == 4)
	var visit_points := [
		["egypt_nile", 27.0, 30.0],
		["italy_rome", 42.0, 13.0],
		["bohemia_alps", 49.0, 15.0],
		["caribbean_sea", 18.0, -74.0],
		["great_lakes_chicago", 42.0, -85.0],
		["ukraine_steppe", 49.0, 31.0],
	]
	for vp in visit_points:
		var tid: String = vp[0]
		_globe.set_camera_orbit_immediate(float(vp[1]), float(vp[2]), 38.2)
		var loaded_t: bool = await _pump_until(func() -> bool:
			return str(_globe.get_lod_telemetry().get("active_tile_id", "")) == tid
		, 5.0)
		_assert_true(loaded_t, "Regional tile %s failed async stream (tel=%s)" % [tid, str(_globe.get_lod_telemetry())])

	var tel_lru: Dictionary = _globe.get_lod_telemetry()
	print("After 6-region LRU sweep telemetry: ", tel_lru)
	_assert_true((tel_lru.get("cached_tile_ids", []) as Array).size() <= 4, "LRU cache exceeded MAX_CACHED_TILES=4: %s" % str(tel_lru))
	_assert_true(int(tel_lru.get("evictions", 0)) >= 2, "Expected >= 2 LRU evictions across 6 regions, got %s" % str(tel_lru))

	# 4. Polar orbit freedom (no polar lock at +/-84 deg)
	_globe.set_camera_orbit_immediate(-84.0, 20.0, 50.0)
	_assert_true(_globe._camera.global_position.y < -46.0, "Camera failed to reach South Pole: pos=%s" % str(_globe._camera.global_position))
	_globe.set_camera_orbit_immediate(84.0, 20.0, 50.0)
	_assert_true(_globe._camera.global_position.y > 46.0, "Camera failed to reach North Pole: pos=%s" % str(_globe._camera.global_position))

	# 5. 3D Surface Diorama & 10-Second Constructing 3D Arch Bridge
	var dtel: Dictionary = _globe.get_diorama_telemetry()
	print("Diorama 3D telemetry: ", dtel)
	_assert_true(int(dtel.get("landmarks", 0)) >= 15, "Expected >= 15 3D hero landmarks, got %s" % str(dtel))
	_assert_true(int(dtel.get("mountains", 0)) >= 100, "Expected >= 100 3D mountain peaks, got %s" % str(dtel))
	_assert_true(int(dtel.get("trees", 0)) >= 200, "Expected >= 200 3D forest trees, got %s" % str(dtel))
	_assert_true(int(dtel.get("mesas", 0)) >= 40, "Expected >= 40 3D desert mesas, got %s" % str(dtel))
	_assert_true(int(dtel.get("ships", 0)) >= 3, "Expected >= 3 sailing 3D ships, got %s" % str(dtel))
	_assert_true(int(dtel.get("cloud_puffs_3d", 0)) >= 40, "Expected >= 40 3D volumetric cloud puffs, got %s" % str(dtel))

	var btel: Dictionary = _globe.get_bridge_telemetry()
	print("3D Bridge route telemetry: ", btel)
	_assert_true(absf(float(btel.get("unlock_duration_sec", 0.0)) - 10.0) < 0.01, "Expected 10.0s bridge unlock duration, got %s" % str(btel))
	_assert_true(int(btel.get("arch_count", 0)) >= 12, "Expected >= 12 3D bridge arches on unlocked routes, got %s" % str(btel))
	_assert_true(int(btel.get("pier_count", 0)) >= 4, "Expected >= 4 3D bridge pier towers, got %s" % str(btel))

	# Verify progressive bridge construction mid-unlock
	_globe.set_unlock_anim_override_for_capture("antika_to_rim", 0.45)
	var btel_mid: Dictionary = _globe.get_bridge_telemetry()
	_assert_true(int(btel_mid.get("arch_count", 0)) < int(btel.get("arch_count", 0)), "Bridge did not construct progressively during unlock animation (full=%d, mid=%d)" % [int(btel.get("arch_count", 0)), int(btel_mid.get("arch_count", 0))])

	if _failed == 0:
		print("PASS: verify_premium_planet_globe all checks passed!")
		quit(0)
	else:
		print("FAIL: verify_premium_planet_globe had %d failure(s)" % _failed)
		quit(1)
