extends SceneTree
## Headless verifier for Phase 1: GeographicLocator + GlobalWorldGlobe3D.

const GeographicLocator := preload("res://scripts/world/geographic_locator.gd")
const GlobalWorldGlobe3D := preload("res://scripts/ui/global_world_globe_3d.gd")

var _failed: int = 0


func _assert_true(cond: bool, msg: String) -> void:
	if not cond:
		push_error("FAIL: " + msg)
		print("FAIL: " + msg)
		_failed += 1


func _init() -> void:
	create_timer(60.0).timeout.connect(func() -> void:
		print("FAIL: verify_world_globe_3d timed out (60s)")
		quit(124)
	)
	call_deferred("_run")


func _run() -> void:
	print("=== verify_world_globe_3d: GeographicLocator ===")
	var era_ids := GeographicLocator.get_all_region_ids()
	_assert_true(era_ids.size() == 13, "Expected 13 Chapter 1 regions, got %d" % era_ids.size())
	_assert_true(era_ids == ["pravek_ua", "antika", "rim", "vikings", "stredovek", "inca", "objavy", "samurai", "pacific", "england_industrial", "prohibicia", "japan_1945", "usa_2027"], "Unexpected region order: %s" % str(era_ids))

	for eid in era_ids:
		var sp := GeographicLocator.get_region_spec(eid)
		var lat := float(sp.get("lat", 0.0))
		var lon := float(sp.get("lon", 0.0))
		var v := GeographicLocator.lat_lon_to_vec3(lat, lon, 2.2)
		_assert_true(absf(v.length() - 2.2) < 0.001, "Radius mismatch for %s" % eid)
		var rt := GeographicLocator.vec3_to_lat_lon(v)
		_assert_true(absf(rt.x - lat) < 0.01 and absf(rt.y - lon) < 0.01, "Lat/Lon round-trip mismatch for %s: %s vs (%f, %f)" % [eid, str(rt), lat, lon])
		var tb := GeographicLocator.get_tangent_basis(v.normalized())
		_assert_true(absf(tb.x.dot(tb.y)) < 0.001 and absf(tb.y.dot(tb.z)) < 0.001, "Tangent basis not orthogonal for %s" % eid)

	var d_rim_boh := GeographicLocator.great_circle_distance_rad(Vector2(41.9, 12.5), Vector2(50.1, 14.4))
	_assert_true(d_rim_boh > 0.12 and d_rim_boh < 0.18, "Rome-Prague great circle distance unexpected: %f rad" % d_rim_boh)

	var a := GeographicLocator.lat_lon_to_vec3(26.8, 30.8, 2.2)
	var b := GeographicLocator.lat_lon_to_vec3(41.9, 12.5, 2.2)
	var mid := GeographicLocator.slerp_surface(a, b, 0.5, 2.2)
	_assert_true(absf(mid.length() - 2.2) < 0.001, "Slerp midpoint radius mismatch")

	GeographicLocator.register_region("test_ext", {"lat": -33.9, "lon": 151.2, "order": 99})
	_assert_true(GeographicLocator.get_region_spec("test_ext").has("lat"), "register_region failed")
	GeographicLocator.REGION_GEO_SPECS.erase("test_ext")

	print("=== verify_world_globe_3d: GlobalWorldGlobe3D ===")
	var globe := GlobalWorldGlobe3D.new()
	globe.size = Vector2(1366, 768)
	root.add_child(globe)
	await process_frame

	var prof := {
		"gold": 420,
		"era_cleared": {"antika": true},
		"era_stage": {"rim": 0},
	}
	globe.open_atlas(prof, "en", -1)
	await process_frame

	# Under P8-01, pravek_ua is unlocked first on a fresh profile, so auto-selection picks "pravek_ua"
	_assert_true(globe.get_selected_era_id() == "pravek_ua", "Expected auto-selected era 'pravek_ua', got '%s'" % globe.get_selected_era_id())

	# With both pravek_ua and antika cleared, auto-selection advances to "rim"
	var prof_after_egypt := {
		"gold": 420,
		"era_cleared": {"pravek_ua": true, "antika": true},
		"era_stage": {"rim": 0},
	}
	globe.open_atlas(prof_after_egypt, "en", -1)
	await process_frame
	_assert_true(globe.get_selected_era_id() == "rim", "Expected auto-selected era 'rim' after pravek_ua+antika cleared, got '%s'" % globe.get_selected_era_id())

	# Verify all 13 pins exist
	for eid in era_ids:
		var pin := globe.find_child("AtlasEraPin_%s" % eid, true, false)
		_assert_true(pin is Button, "Missing pin AtlasEraPin_%s" % eid)

	# Verify dossier bounds & lock/clear states
	var dossier := globe.find_child("AtlasEraDossier", true, false) as PanelContainer
	_assert_true(dossier != null, "Missing AtlasEraDossier")
	if dossier != null:
		_assert_true(dossier.custom_minimum_size.y <= 92.0, "AtlasEraDossier height > 92")
		_assert_true(dossier.offset_bottom <= -36.0, "AtlasEraDossier offset_bottom > -36")

	globe.select_era("antika")
	_assert_true(globe.get_selected_era_id() == "antika", "select_era('antika') failed")
	globe.select_era("prohibicia")
	_assert_true(globe.get_selected_era_id() == "prohibicia", "select_era('prohibicia') failed")

	# Verify 3D hooks & light count <= 7
	var cam := globe.get_camera_3d()
	_assert_true(cam != null, "get_camera_3d() returned null")
	var dest := globe.get_destination_world_pos("antika")
	var expected_antika := GeographicLocator.lat_lon_to_vec3(26.8, 30.8, GlobalWorldGlobe3D.GLOBE_RADIUS)
	_assert_true(dest.distance_to(expected_antika) < 0.01, "get_destination_world_pos('antika') mismatch: %s vs %s" % [str(dest), str(expected_antika)])
	globe.set_travel_camera_override(true, Vector3(0, 0, 5), Vector3.ZERO)
	globe.set_travel_camera_override(false)
	globe.apply_shadow_quality(2)
	globe.apply_shadow_quality(0)

	var light_count := 0
	var world_root := globe.find_child("GlobeWorldRoot", true, false)
	if world_root != null:
		for ch in world_root.get_children():
			if ch is Light3D:
				light_count += 1
	_assert_true(light_count <= 7 and light_count >= 1, "Light3D count %d out of [1..7]" % light_count)

	# Verify signals via keyboard navigation
	var got_sel := []
	var got_enter := []
	globe.era_selected.connect(func(eid: String) -> void: got_sel.append(eid))
	globe.era_enter_requested.connect(func(eid: String) -> void: got_enter.append(eid))

	globe.select_era("antika")
	var ev_right := InputEventKey.new()
	ev_right.keycode = KEY_RIGHT
	ev_right.pressed = true
	globe._unhandled_input(ev_right)
	_assert_true(got_sel.size() == 1 and got_sel[0] == "rim", "KEY_RIGHT did not emit era_selected('rim'): %s" % str(got_sel))

	var ev_enter := InputEventKey.new()
	ev_enter.keycode = KEY_ENTER
	ev_enter.pressed = true
	globe._unhandled_input(ev_enter)
	_assert_true(got_enter.size() == 1 and got_enter[0] == "rim", "KEY_ENTER did not emit era_enter_requested('rim'): %s" % str(got_enter))

	globe.close_atlas()
	_assert_true(not globe.visible, "close_atlas() did not hide globe")
	globe.queue_free()
	await process_frame
	await process_frame

	if _failed == 0:
		print("PASS: verify_world_globe_3d (all assertions passed)")
		quit(0)
	else:
		print("FAIL: verify_world_globe_3d (%d failures)" % _failed)
		quit(1)
