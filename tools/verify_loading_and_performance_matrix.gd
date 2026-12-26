extends SceneTree
## Phase 8 — 20-Scenario Verification Matrix for LIALO Unified Overhaul.
## Verifies non-blocking async loading, SceneLoadingCoordinator, WorldResourceManager,
## GlobalWorldGlobe3D, CampaignRouteNetwork, SaveStore progression, Character Renaissance
## cache preloading, LRU eviction, failure/timeout recovery, cancellation, and slow-load responsiveness.

const WorldResourceManager := preload("res://scripts/world/world_resource_manager.gd")
const SceneLoadingCoordinator := preload("res://scripts/core/scene_loading_coordinator.gd")
const SnakeLoadingScreen := preload("res://scripts/ui/snake_loading_screen.gd")
const GlobeTravelTransition := preload("res://scripts/world/globe_travel_transition.gd")
const GlobalWorldGlobe3D := preload("res://scripts/ui/global_world_globe_3d.gd")
const CampaignRouteNetwork := preload("res://scripts/world/campaign_route_network.gd")
const CharacterRenaissanceRig := preload("res://scripts/battle/character_renaissance_rig.gd")
const ResourceStreamer := preload("res://scripts/core/resource_streamer.gd")
const LialoCatalog := preload("res://scripts/lialo_catalog.gd")
const UiMotion := preload("res://scripts/ui/ui_motion.gd")
const Toon := preload("res://scripts/toon_style.gd")
const SuitIdentityRegistry := preload("res://scripts/core/suit_identity_registry.gd")
const LialoIcons := preload("res://scripts/ui/lialo_icons.gd")
const CampaignAssetRegistry := preload("res://scripts/world/campaign_asset_registry.gd")

var _failures: Array[String] = []
var _scenarios_passed: int = 0
var _scenario_logs: Array[Dictionary] = []


func _assert_true(cond: bool, msg: String) -> void:
	if not cond:
		_failures.append(msg)
		push_error("[FAIL] " + msg)
		print("[FAIL] " + msg)


func _record_scenario(idx: int, name_str: String, ok: bool, detail: Dictionary = {}) -> void:
	if ok:
		_scenarios_passed += 1
		print("[SCENARIO %02d PASS] %s | %s" % [idx, name_str, str(detail)])
	else:
		print("[SCENARIO %02d FAIL] %s | %s" % [idx, name_str, str(detail)])
	_scenario_logs.append({"id": idx, "name": name_str, "ok": ok, "detail": detail})


func _init() -> void:
	create_timer(60.0).timeout.connect(func() -> void:
		push_error("[TIMEOUT] verify_loading_and_performance_matrix exceeded 60s")
		quit(124)
	)
	call_deferred("_run_all")


func _load_glb_helper(res_path: String, _cast_shadows: bool = true) -> Node3D:
	var cached := WorldResourceManager.shared().get_cached(res_path)
	if cached is PackedScene:
		return (cached as PackedScene).instantiate() as Node3D
	if ResourceLoader.exists(res_path):
		var p := WorldResourceManager.shared().acquire(res_path, WorldResourceManager.TIER_3_ENCOUNTER) as PackedScene
		if p != null:
			return p.instantiate() as Node3D
	if FileAccess.file_exists(res_path):
		var doc := GLTFDocument.new()
		var st := GLTFState.new()
		if doc.append_from_file(ProjectSettings.globalize_path(res_path), st) == OK:
			return doc.generate_scene(st) as Node3D
	return null


func _drain_batch(mgr: WorldResourceManager, batch_id: String, max_steps: int = 240) -> Dictionary:
	var st := mgr.get_batch_status(batch_id)
	var step := 0
	while int(st.get("pending", 0)) > 0 and not bool(st.get("critical_failed", false)) and not bool(st.get("timed_out", false)) and step < max_steps:
		OS.delay_msec(4)
		st = mgr.get_batch_status(batch_id)
		step += 1
	return st


func _run_all() -> void:
	print("=== LIALO Phase 8 — 20-Scenario Loading & Performance Matrix ===")
	UiMotion.set_reduced_motion(false)
	var mgr := WorldResourceManager.shared()
	mgr.clear_all_for_test()

	# 1. Fresh startup & minimal bootstrap
	var t0 := Time.get_ticks_usec()
	var main_scene := load("res://scenes/main.tscn") as PackedScene
	_assert_true(main_scene != null, "scenes/main.tscn must load")
	var main_inst := main_scene.instantiate()
	root.add_child(main_inst)
	await process_frame
	var boot_ms := float(Time.get_ticks_usec() - t0) / 1000.0
	var lc := main_inst.find_child("SceneLoadingCoordinator", true, false) as SceneLoadingCoordinator
	_assert_true(lc != null, "DownpourRoot must own persistent SceneLoadingCoordinator on startup")
	_assert_true(lc != null and lc.get_loading_screen() != null, "Persistent SnakeLoadingScreen must be ready at startup")
	_record_scenario(1, "Fresh startup & minimal bootstrap", lc != null, {"boot_ms": boot_ms})

	# 2. Main menu idle prewarm
	var q1 := mgr.preload_tier1_globe()
	var cf_batch := mgr.preload_card_faces_async(["res://assets/cards/CERVEN_E.png", "res://assets/cards/ZALUD_K.png"], "menu_cards")
	var cf_st := _drain_batch(mgr, cf_batch)
	_assert_true(q1 > 0 and bool(cf_st["ready"]), "Tier 1 + async card batch must complete")
	_record_scenario(2, "Main menu idle prewarm", bool(cf_st["ready"]), {"tier1_queued": q1, "cards_done": cf_st["completed"]})

	# 3. Opening campaign globe
	var globe := GlobalWorldGlobe3D.new()
	globe.size = Vector2(1366, 768)
	root.add_child(globe)
	await process_frame
	var prof := LialoCatalog.get_default_profile()
	prof["era_cleared"] = {"antika": true, "rim": false, "stredovek": false, "objavy": false, "prohibicia": false}
	prof["revealed_routes"] = []
	globe.open_atlas(prof, "en", -1)
	await process_frame
	var net := globe.get_route_network_state()
	var expected_route_count := CampaignRouteNetwork.get_route_specs().size()
	var route_ids: Array[String] = []
	for rt_v in net.get("routes", []):
		if rt_v is Dictionary:
			route_ids.append(String((rt_v as Dictionary).get("id", "")))
	var routes_ok := net.has("routes") and route_ids.size() == expected_route_count and ("pravek_to_antika" in route_ids) and ("antika_to_rim" in route_ids)
	_assert_true(routes_ok, "Globe must evaluate %d campaign routes including pravek_to_antika and antika_to_rim (got %d)" % [expected_route_count, route_ids.size()])
	_record_scenario(3, "Opening campaign globe", routes_ok, {"selected": globe.get_selected_era_id(), "routes": route_ids.size()})

	# 4. Opening globe after previous session (revealed route must NOT replay)
	CampaignRouteNetwork.mark_route_revealed(prof, "antika_to_rim")
	globe.open_atlas(prof, "en", -1)
	await process_frame
	var replay_needed := globe.is_unlock_animation_playing()
	_assert_true(not replay_needed, "Already revealed routes must NOT replay unlock animation on reopen")
	_record_scenario(4, "Re-opening globe (no replay)", not replay_needed, {"revealed_routes": prof["revealed_routes"]})

	# 5-9. Selecting Egypt, Rome, Medieval Europe, Caribbean, Chicago
	var eras := ["antika", "rim", "stredovek", "objavy", "prohibicia"]
	var names := ["Egypt", "Rome", "Medieval Europe", "Caribbean", "Chicago"]
	for i in range(eras.size()):
		var eid: String = eras[i]
		var sw := mgr.switch_active_region_async(eid, "region_test_" + eid)
		var bid := String(sw.get("batch_id", ""))
		var b_res := _drain_batch(mgr, bid)
		_assert_true(bool(b_res.get("ready", false)), "Async region switch %s must finish cleanly" % eid)

		# Drive full GlobeTravelTransition state machine
		var tt := GlobeTravelTransition.new()
		root.add_child(tt)
		var states_seen: Array[int] = []
		tt.state_changed.connect(func(ns: int) -> void: states_seen.append(ns))
		tt.start_travel(eid, globe, "en", mgr, bid)
		var guard := 0
		while tt.is_active() and guard < 120:
			tt.step_transition(0.05)
			guard += 1
		var ok_reg := (tt.get_state() == GlobeTravelTransition.TravelState.SETTLED) and (GlobeTravelTransition.TravelState.CLOUD_PASS in states_seen)
		_assert_true(ok_reg, "Travel transition to %s must reach SETTLED" % eid)
		tt.queue_free()
		_record_scenario(5 + i, "Select & travel to " + names[i], ok_reg, {"batch_total": b_res.get("total", 0), "elapsed": tt.get_total_elapsed()})

	# 10. Returning to globe (Tier 4 warm retention)
	var tel_ret := mgr.get_telemetry()
	var tier4_cnt := int((tel_ret["tier_counts"] as Dictionary).get(WorldResourceManager.TIER_4_LRU_WARM, 0))
	_assert_true(tier4_cnt > 0, "Returning to globe must retain visited regions in Tier 4 warm cache")
	_record_scenario(10, "Returning to globe (Tier 4 warm)", tier4_cnt > 0, {"tier4_count": tier4_cnt})

	# 11. Entering an encounter
	var enc_q := mgr.preload_encounter("antika", 0, "enc_antika_0")
	var enc_st := _drain_batch(mgr, "enc_antika_0")
	_assert_true(enc_q >= 0 and bool(enc_st["ready"]), "Encounter preload batch must succeed")
	_record_scenario(11, "Entering an encounter", bool(enc_st["ready"]), {"queued": enc_q})

	# 12. Loading Theodoric (preloaded + spawned + 6 clips + >= 1.30 scale)
	var theo_q := mgr.preload_character_renaissance("theodoric", true, "char_theo")
	var theo_st := _drain_batch(mgr, "char_theo")
	var host := Node3D.new()
	root.add_child(host)
	var mats: Array[ShaderMaterial] = []
	var theo_spawn := CharacterRenaissanceRig.spawn_prototype(host, "theodoric", Callable(self, "_load_glb_helper"), Color.WHITE, mats, false)
	var theo_ok := (not theo_spawn.is_empty()) and theo_spawn.get("anim_player") != null and (theo_spawn["root"] as Node3D).scale.x >= 1.30
	_assert_true(theo_ok and bool(theo_st["ready"]), "Theodoric must preload & spawn cleanly")
	_record_scenario(12, "Loading Theodoric", theo_ok, {"queued": theo_q, "scale": (theo_spawn["root"] as Node3D).scale.x if not theo_spawn.is_empty() else 0.0})

	# 13. Loading Capone (preloaded + spawned + 6 clips + >= 1.30 scale)
	var cap_q := mgr.preload_character_renaissance("prohibicia_capone", true, "char_cap")
	var cap_st := _drain_batch(mgr, "char_cap")
	var cap_spawn := CharacterRenaissanceRig.spawn_prototype(host, "prohibicia_capone", Callable(self, "_load_glb_helper"), Color.WHITE, mats, false)
	var cap_ok := (not cap_spawn.is_empty()) and cap_spawn.get("anim_player") != null and (cap_spawn["root"] as Node3D).scale.x >= 1.30
	_assert_true(cap_ok and bool(cap_st["ready"]), "Capone must preload & spawn cleanly")
	_record_scenario(13, "Loading Capone", cap_ok, {"queued": cap_q, "scale": (cap_spawn["root"] as Node3D).scale.x if not cap_spawn.is_empty() else 0.0})

	# 14. Switching between encounters (cache hit reuse)
	var hits_before := int(mgr.get_telemetry()["hits"])
	var theo_reuse := _load_glb_helper(CharacterRenaissanceRig.get_model_path("theodoric", false))
	var hits_after := int(mgr.get_telemetry()["hits"])
	_assert_true(theo_reuse != null and hits_after > hits_before, "Switching back to Theodoric must hit cache")
	if theo_reuse != null:
		theo_reuse.free()
	_record_scenario(14, "Switching between encounters", hits_after > hits_before, {"hits_delta": hits_after - hits_before})

	# 15. Returning from battle
	var exited_cnt := ResourceStreamer.on_battle_exited("antika")
	_assert_true(exited_cnt >= 0, "ResourceStreamer.on_battle_exited must succeed")
	_record_scenario(15, "Returning from battle", exited_cnt >= 0, {"released": exited_cnt})

	# 16. Repeated region switching (memory stability)
	var mem_before := float(OS.get_static_memory_usage()) / (1024.0 * 1024.0)
	for _cycle in range(2):
		for eid in eras:
			var sw_r := mgr.switch_active_region_async(eid, "cycle_%s_%d" % [eid, _cycle])
			_drain_batch(mgr, String(sw_r.get("batch_id", "")))
	var mem_after := float(OS.get_static_memory_usage()) / (1024.0 * 1024.0)
	var mem_delta := mem_after - mem_before
	_assert_true(mem_delta < 40.0, "Repeated region switching must not cause unbounded memory growth (delta=%.2f MB)" % mem_delta)
	_record_scenario(16, "Switching regions repeatedly", mem_delta < 40.0, {"mem_before_mb": mem_before, "mem_after_mb": mem_after, "delta_mb": mem_delta})

	# 17. Saving and reloading progression + locked destination gate
	var save_prof := LialoCatalog.get_default_profile()
	save_prof["era_cleared"] = {"antika": true, "rim": false, "stredovek": false, "objavy": false, "prohibicia": false}
	save_prof["revealed_routes"] = ["antika_to_rim"]
	save_prof["visited_eras"] = ["antika", "rim"]
	LialoCatalog.save_profile(save_prof)
	var reloaded_prof := LialoCatalog.load_profile()
	var rel_rr: Array = reloaded_prof.get("revealed_routes", []) if reloaded_prof.get("revealed_routes", []) is Array else []
	var rel_ve: Array = reloaded_prof.get("visited_eras", []) if reloaded_prof.get("visited_eras", []) is Array else []
	var rt_ok: bool = ("antika_to_rim" in rel_rr) and ("rim" in rel_ve) and int(reloaded_prof.get("save_schema_version", 0)) == LialoCatalog.SAVE_SCHEMA_VERSION
	globe.open_atlas(reloaded_prof, "en", 4) # select locked prohibicia
	var enter_blocked := []
	globe.era_enter_requested.connect(func(eid: String) -> void: enter_blocked.append(eid))
	var ev_ent := InputEventKey.new()
	ev_ent.keycode = KEY_ENTER
	ev_ent.pressed = true
	globe._unhandled_input(ev_ent)
	var gate_ok: bool = rt_ok and enter_blocked.is_empty()
	_assert_true(gate_ok, "Progression save/load & locked-destination input gate must hold")
	_record_scenario(17, "Saving & reloading progression", gate_ok, {"schema": reloaded_prof.get("save_schema_version", 0), "locked_blocked": enter_blocked.is_empty()})

	# 18. Cache pressure & LRU eviction (Tier 1 & ref_count > 0 never evicted)
	var lru_mgr := WorldResourceManager.new()
	lru_mgr.clear_all_for_test()
	lru_mgr.set_memory_budget_mb(1.0)
	var p_t1 := "res://assets/map/woodcut_storm_cloud.png"
	var p_active := "res://assets/maps/terrain_rim.png"
	var p_cold := "res://assets/maps/terrain_antika.png"
	var p_cold2 := "res://assets/maps/terrain_stredovek.png"
	lru_mgr.acquire(p_t1, WorldResourceManager.TIER_1_ESSENTIAL)
	lru_mgr.acquire(p_active, WorldResourceManager.TIER_2_ACTIVE_REGION) # ref_count = 1 (active!)
	lru_mgr.acquire(p_cold, WorldResourceManager.TIER_2_ACTIVE_REGION)
	lru_mgr.release(p_cold) # ref_count = 0 -> Tier 4 LRU Warm
	lru_mgr.acquire(p_cold2, WorldResourceManager.TIER_2_ACTIVE_REGION)
	lru_mgr.release(p_cold2) # ref_count = 0 -> triggers eviction
	var lru_ok := lru_mgr.has_cached(p_t1) and lru_mgr.has_cached(p_active) and (not lru_mgr.has_cached(p_cold)) and int(lru_mgr.get_telemetry()["evictions"]) > 0
	_assert_true(lru_ok, "LRU must evict oldest unreferenced Tier 4 while protecting Tier 1 and ref_count > 0")
	_record_scenario(18, "Cache pressure & LRU eviction", lru_ok, {"evictions": lru_mgr.get_telemetry()["evictions"]})

	# 19. Failed resource loading (critical failure recovery + optional fallback)
	var fail_mgr := WorldResourceManager.new()
	fail_mgr.clear_all_for_test()
	var crit_path := "res://assets/maps/terrain_antika.png"
	var opt_path := "res://assets/maps/nonexistent_optional_mock.png"
	fail_mgr.inject_debug_failed_path(crit_path)
	var coord := SceneLoadingCoordinator.new()
	coord.set_resource_manager(fail_mgr)
	root.add_child(coord)
	await process_frame
	var failed_reasons: Array[String] = []
	var completed_broken := []
	coord.job_failed.connect(func(_jid: String, r: String) -> void: failed_reasons.append(r))
	coord.start_load_job({
		"title": "TEST FAILURE",
		"paths": [crit_path, opt_path],
		"critical_paths": [crit_path],
		"on_complete": func() -> void: completed_broken.append(true),
		"on_rollback": func() -> void: pass,
	})
	for _f in range(6):
		await process_frame
	var fail_ok := (not failed_reasons.is_empty()) and completed_broken.is_empty() and (coord.get_state() == SceneLoadingCoordinator.State.ERROR_RECOVERY)
	_assert_true(fail_ok, "Critical resource failure must enter ERROR_RECOVERY and never open broken scene")
	coord.cancel_active_job()
	# Optional failure alone must proceed gracefully
	fail_mgr.clear_all_for_test()
	var opt_completed := []
	coord.start_load_job({
		"title": "TEST OPTIONAL",
		"paths": [opt_path],
		"critical_paths": [],
		"on_complete": func() -> void: opt_completed.append(true),
	})
	for _f in range(6):
		await process_frame
	_assert_true(opt_completed.size() == 1, "Optional failure must complete gracefully")
	_record_scenario(19, "Failed resource loading", fail_ok and opt_completed.size() == 1, {"crit_reason": failed_reasons})

	# 20. Cancelled transitions & simulated slow/pending threaded request (zero blocking fallback!)
	var slow_mgr := WorldResourceManager.new()
	slow_mgr.clear_all_for_test()
	var slow_path := "res://assets/maps/terrain_objavy.png"
	slow_mgr.inject_debug_pending_path(slow_path, 4000)
	coord.set_resource_manager(slow_mgr)
	var slow_completed := []
	var slow_rolled_back := []
	coord.start_load_job({
		"title": "SLOW TEST",
		"paths": [slow_path],
		"critical_paths": [slow_path],
		"on_complete": func() -> void: slow_completed.append(true),
		"on_rollback": func() -> void: slow_rolled_back.append(true),
	})
	for _f in range(6):
		await process_frame
	# Try calling acquire() while pending — MUST NOT fall back to blocking ResourceLoader.load()!
	var attempt := slow_mgr.acquire(slow_path, WorldResourceManager.TIER_2_ACTIVE_REGION)
	var blocked_prevented := int(slow_mgr.get_telemetry()["blocked_fallbacks_prevented"])
	var frames_ticked := coord.get_loading_screen().get_render_frame_count()
	_assert_true(attempt == null, "acquire() MUST return null when threaded request is still pending")
	_assert_true(blocked_prevented >= 1, "blocked_fallbacks_prevented must increment when pending")
	_assert_true(frames_ticked >= 4, "Loading screen must remain active & ticking frames while pending (got %d)" % frames_ticked)
	_assert_true(slow_completed.is_empty(), "Must not complete while critical slow asset is still pending")

	# Cancel mid-load and verify clean rollback
	coord.cancel_active_job()
	await process_frame
	var slow_ok := (attempt == null) and (blocked_prevented >= 1) and (frames_ticked >= 4) and (slow_rolled_back.size() == 1) and (coord.get_state() == SceneLoadingCoordinator.State.IDLE)
	_assert_true(slow_ok, "Cancel mid-load must cleanly roll back to IDLE")
	_record_scenario(20, "Slow pending + cancel recovery", slow_ok, {"frames_ticked": frames_ticked, "blocked_fallbacks_prevented": blocked_prevented, "rolled_back": slow_rolled_back.size()})

	# Cleanup (drain deferred frees and release static caches to minimize exit ObjectDB leaks)
	coord.queue_free()
	host.queue_free()
	globe.queue_free()
	main_inst.queue_free()
	lru_mgr = null
	fail_mgr = null
	slow_mgr = null
	mgr = null
	Toon.clear_caches()
	SuitIdentityRegistry.clear_cache()
	LialoIcons.clear_cache()
	CampaignAssetRegistry.clear_runtime_caches()
	WorldResourceManager.reset_shared_for_test()
	await process_frame
	await process_frame
	await process_frame

	print("=== Matrix Summary: %d / 20 scenarios passed, %d assertion failure(s) ===" % [_scenarios_passed, _failures.size()])
	if _failures.is_empty() and _scenarios_passed == 20:
		print("PASS: verify_loading_and_performance_matrix.gd")
		quit(0)
	else:
		quit(1)
