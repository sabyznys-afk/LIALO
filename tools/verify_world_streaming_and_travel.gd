extends SceneTree
## Headless verifier for Phases 2 & 3:
## WorldResourceManager (tiered caching, threaded preloading, LRU eviction, telemetry)
## ResourceStreamer facade compatibility
## GlobeTravelTransition (state machine, camera override, cancel recovery, Reduced Motion)

class MockGlobe extends Node:
	var camera_override: bool = false
	var last_cam_pos: Vector3 = Vector3.ZERO
	var last_look_target: Vector3 = Vector3.ZERO
	var focused_era: String = ""

	func focus_era(era_id: String) -> void:
		focused_era = era_id

	func get_destination_world_pos(_era_id: String) -> Vector3:
		return Vector3(1.5, 0.8, 1.4)

	func set_travel_camera_override(active: bool, cam_pos: Vector3 = Vector3.ZERO, look_target: Vector3 = Vector3.ZERO) -> void:
		camera_override = active
		last_cam_pos = cam_pos
		last_look_target = look_target


var _failures: Array[String] = []


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		_failures.append(msg)
		push_error("[FAIL] " + msg)


func _init() -> void:
	create_timer(60.0).timeout.connect(func() -> void:
		push_error("[TIMEOUT] verify_world_streaming_and_travel exceeded 60s fail-safe")
		quit(124)
	)
	call_deferred("_run_suite")


func _run_suite() -> void:
	print("=== LIALO Verify World Streaming & Travel ===")
	_test_cold_vs_cached_timing()
	_test_lru_eviction_under_low_budget()
	_test_five_era_switches_and_threaded_preload()
	_test_resource_streamer_facade()
	_test_travel_transition_state_machine()
	_test_travel_cancel_mid_dive()
	_test_travel_reduced_motion_fast_path()
	WorldResourceManager.shared().clear_all_for_test()

	if _failures.is_empty():
		print("[PASS] All WorldResourceManager, ResourceStreamer, and GlobeTravelTransition checks passed!")
		quit(0)
	else:
		print("[FAIL] %d assertion(s) failed." % _failures.size())
		quit(1)


func _test_cold_vs_cached_timing() -> void:
	var mgr := WorldResourceManager.new()
	mgr.clear_all_for_test()

	var p := "res://assets/maps/terrain_antika.png"
	var r1 := mgr.acquire(p, WorldResourceManager.TIER_2_ACTIVE_REGION)
	_assert(r1 != null, "Cold acquire of terrain_antika.png must succeed")
	var tel1 := mgr.get_telemetry()
	_assert(int(tel1["misses"]) == 1, "First acquire must record 1 miss")
	_assert(int(tel1["hits"]) == 0, "First acquire must record 0 hits")

	var r2 := mgr.acquire(p, WorldResourceManager.TIER_2_ACTIVE_REGION)
	_assert(r2 == r1, "Cached acquire must return identical Resource")
	var tel2 := mgr.get_telemetry()
	_assert(int(tel2["hits"]) == 1, "Second acquire must record 1 hit")
	_assert(float(tel2["cached_load_ms"]) <= float(tel2["cold_load_ms"]) + 1.0, "Cached revisit should be fast (<= cold + 1ms)")
	_assert(mgr.get_ref_count(p) == 2, "Ref count must be 2 after two acquires")
	print("[OK] Cold vs Cached: cold=%.3f ms, cached=%.3f ms" % [float(tel2["cold_load_ms"]), float(tel2["cached_load_ms"])])


func _test_lru_eviction_under_low_budget() -> void:
	var mgr := WorldResourceManager.new()
	mgr.clear_all_for_test()
	mgr.set_memory_budget_mb(1.0)

	# Tier 1 essential asset must never be evicted
	var t1 := mgr.acquire("res://assets/map/woodcut_storm_cloud.png", WorldResourceManager.TIER_1_ESSENTIAL)
	_assert(t1 != null, "Tier 1 cloud texture must load")

	# Load 3 terrain textures as Tier 2 then release them so they become Tier 4 LRU Warm
	var eras := ["antika", "rim", "stredovek"]
	for era in eras:
		var path := "res://assets/maps/terrain_%s.png" % era
		var tex := mgr.acquire(path, WorldResourceManager.TIER_2_ACTIVE_REGION)
		_assert(tex != null, "Terrain texture %s must load" % path)
		_assert(mgr.release(path), "Release must succeed for %s" % path)

	var tel := mgr.get_telemetry()
	_assert(int(tel["evictions"]) > 0, "1 MB budget must trigger deterministic LRU evictions")
	_assert(mgr.has_cached("res://assets/map/woodcut_storm_cloud.png"), "Tier 1 Essential must never be LRU evicted")
	_assert(not mgr.has_cached("res://assets/maps/terrain_antika.png"), "Oldest Tier 4 LRU Warm (antika) should be evicted first")
	print("[OK] LRU Eviction: evictions=%d, est_mb=%.2f" % [int(tel["evictions"]), float(tel["estimated_mb"])])


func _test_five_era_switches_and_threaded_preload() -> void:
	var mgr := WorldResourceManager.new()
	mgr.clear_all_for_test()
	mgr.set_memory_budget_mb(32.0)

	var t1_queued := mgr.preload_tier1_globe()
	_assert(t1_queued > 0, "preload_tier1_globe should queue essential assets")

	var eras := ["antika", "rim", "stredovek", "objavy", "prohibicia"]
	for era in eras:
		var pre_q := mgr.preload_era_predictive(era)
		_assert(pre_q >= 0, "preload_era_predictive(%s) must return >= 0" % era)
		var enc_q := mgr.preload_encounter(era, 0)
		_assert(enc_q >= 0, "preload_encounter(%s, 0) must return >= 0" % era)
		var res := mgr.switch_active_region(era)
		_assert(String(res["era_id"]) == era, "switch_active_region must set active era to %s" % era)
		_assert(int(res["acquired"]) > 0, "switch_active_region(%s) must acquire era assets" % era)

	# Drain threaded loads
	var guard := 0
	var poll := mgr.poll_threaded_loads()
	while int(poll["pending"]) > 0 and guard < 200:
		OS.delay_msec(5)
		poll = mgr.poll_threaded_loads()
		guard += 1
	_assert(int(poll["pending"]) == 0, "Threaded loads should drain cleanly")

	var tel := mgr.get_telemetry()
	_assert(String(tel["active_era_id"]) == "prohibicia", "Final active era must be prohibicia")
	var counts: Dictionary = tel["tier_counts"]
	_assert(int(counts[WorldResourceManager.TIER_2_ACTIVE_REGION]) > 0, "Active Tier 2 must have prohibicia assets")
	print("[OK] 5-Era Switches: active=%s, tier_counts=%s" % [String(tel["active_era_id"]), str(counts)])


func _test_resource_streamer_facade() -> void:
	WorldResourceManager.shared().clear_all_for_test()
	ResourceStreamer.get_manager().acquire("res://assets/maps/terrain_rim.png", WorldResourceManager.TIER_2_ACTIVE_REGION)
	var snap := ResourceStreamer.capture_memory_snapshot()
	_assert(snap.has("static_mb"), "Snapshot must keep static_mb")
	_assert(snap.has("vram_mb"), "Snapshot must keep vram_mb")
	_assert(snap.has("tex_cache_count"), "Snapshot must keep tex_cache_count")
	_assert(snap.has("world_resource_telemetry"), "Snapshot must include world_resource_telemetry")
	_assert(ResourceStreamer.on_comic_finished() >= 0, "on_comic_finished must return >= 0")
	_assert(ResourceStreamer.on_region_closed() >= 0, "on_region_closed must return >= 0")
	_assert(ResourceStreamer.on_battle_exited("rim") >= 0, "on_battle_exited must return >= 0")
	print("[OK] ResourceStreamer facade backward-compatibility verified")


func _test_travel_transition_state_machine() -> void:
	UiMotion.set_reduced_motion(false)
	var transition := GlobeTravelTransition.new()
	get_root().add_child(transition)
	var globe := MockGlobe.new()
	get_root().add_child(globe)

	var states_seen: Array[int] = []
	var cloud_peaks: Array[String] = []
	var completed: Array[String] = []
	transition.state_changed.connect(func(s: int) -> void: states_seen.append(s))
	transition.cloud_peak_reached.connect(func(e: String) -> void: cloud_peaks.append(e))
	transition.transition_completed.connect(func(e: String) -> void: completed.append(e))

	var mgr := WorldResourceManager.new()
	mgr.clear_all_for_test()
	transition.start_travel("antika", globe, "en", mgr)
	_assert(transition.get_state() == GlobeTravelTransition.TravelState.ALIGN, "Initial travel state must be ALIGN")
	_assert(globe.camera_override == true, "Globe camera override must be active during travel")
	_assert(globe.focused_era == "antika", "Globe must focus target era")

	var steps := 0
	while transition.get_state() != GlobeTravelTransition.TravelState.SETTLED and steps < 300:
		transition.step_transition(0.05)
		steps += 1

	_assert(transition.get_state() == GlobeTravelTransition.TravelState.SETTLED, "Transition must reach SETTLED")
	_assert(globe.camera_override == false, "Globe camera override must be released on SETTLED")
	_assert(cloud_peaks == ["antika"], "cloud_peak_reached must emit once for antika")
	_assert(completed == ["antika"], "transition_completed must emit once for antika")
	var expected_seq: Array[int] = [
		GlobeTravelTransition.TravelState.ALIGN,
		GlobeTravelTransition.TravelState.DIVE,
		GlobeTravelTransition.TravelState.CLOUD_PASS,
		GlobeTravelTransition.TravelState.REVEAL,
		GlobeTravelTransition.TravelState.SETTLED,
	]
	_assert(states_seen == expected_seq, "State sequence mismatch: %s" % str(states_seen))

	transition.free()
	globe.free()
	print("[OK] GlobeTravelTransition full state machine verified (%d steps)" % steps)


func _test_travel_cancel_mid_dive() -> void:
	UiMotion.set_reduced_motion(false)
	var transition := GlobeTravelTransition.new()
	get_root().add_child(transition)
	var globe := MockGlobe.new()
	get_root().add_child(globe)

	var cancelled: Array[String] = []
	transition.transition_cancelled.connect(func(e: String) -> void: cancelled.append(e))

	var mgr := WorldResourceManager.new()
	transition.start_travel("objavy", globe, "cs", mgr)
	# Step into DIVE
	for _i in range(8):
		transition.step_transition(0.05)
	_assert(transition.get_state() == GlobeTravelTransition.TravelState.DIVE, "Should be in DIVE before cancel")
	_assert(globe.camera_override == true, "Camera override should be true in DIVE")

	transition.cancel_transition()
	_assert(transition.get_state() == GlobeTravelTransition.TravelState.IDLE, "Cancel must reset state to IDLE")
	_assert(globe.camera_override == false, "Cancel must restore globe camera_override to false")
	_assert(cancelled == ["objavy"], "transition_cancelled must emit for objavy")
	_assert(transition.mouse_filter == Control.MOUSE_FILTER_IGNORE, "Cancel must restore MOUSE_FILTER_IGNORE")

	transition.free()
	globe.free()
	print("[OK] GlobeTravelTransition mid-dive cancel recovery verified")


func _test_travel_reduced_motion_fast_path() -> void:
	UiMotion.set_reduced_motion(true)
	var transition := GlobeTravelTransition.new()
	get_root().add_child(transition)
	var globe := MockGlobe.new()
	get_root().add_child(globe)

	var mgr := WorldResourceManager.new()
	transition.start_travel("prohibicia", globe, "en", mgr)

	var steps := 0
	while transition.get_state() != GlobeTravelTransition.TravelState.SETTLED and steps < 100:
		transition.step_transition(0.02)
		steps += 1

	_assert(transition.get_state() == GlobeTravelTransition.TravelState.SETTLED, "Reduced Motion transition must settle")
	var elapsed := transition.get_total_elapsed()
	_assert(elapsed <= 0.35, "Reduced Motion total elapsed %.3fs must be <= 0.35s" % elapsed)
	UiMotion.set_reduced_motion(false)

	transition.free()
	globe.free()
	print("[OK] GlobeTravelTransition Reduced Motion fast path: %.3fs <= 0.35s" % elapsed)
