extends SceneTree

## Phase 6 Stage B automated verification (headless, fast, zero save mutation).
## Verifies:
##  1. SnakeLoadingScreen opacity/orbit progression + show_error_state opacity
##  2. SceneLoadingCoordinator multi-frame step yield (`false` -> `true`) & no premature 1.0
##  3. Demo unlock: fresh profile unlocks pravek_ua + antika (NOT rim), zero save mutation, no NEWLY_UNLOCKED replay
##  4. CampaignCameraConfig zoom clamps + safe terrain-clearance floor across all eras
##  5. ComicCutscenePlayer full-frame loop loading, frame stepping, pure B&W check, clean release

const LialoCatalog := preload("res://scripts/lialo_catalog.gd")
const CampaignRouteNetwork := preload("res://scripts/world/campaign_route_network.gd")
const CampaignEncounterAtlas := preload("res://scripts/campaign/campaign_encounter_atlas.gd")
const CampaignCameraConfig := preload("res://scripts/world/campaign_camera_config.gd")
const SnakeLoadingScreenScript := preload("res://scripts/ui/snake_loading_screen.gd")
const SceneLoadingCoordinatorScript := preload("res://scripts/core/scene_loading_coordinator.gd")
const ComicCutscenePlayerScript := preload("res://scripts/ui/comic_cutscene_player.gd")
const CampaignStoryData := preload("res://scripts/campaign/campaign_story_data.gd")
const SuitIdentityRegistry := preload("res://scripts/core/suit_identity_registry.gd")
const LialoIcons := preload("res://scripts/ui/lialo_icons.gd")
const WorldResourceManager := preload("res://scripts/world/world_resource_manager.gd")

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
		push_error("TIMEOUT: verify_phase6_stage_b.gd exceeded 60s")
		quit(124)
	)
	call_deferred("_run")


func _run() -> void:
	print("=== verify_phase6_stage_b.gd ===")

	# 1. SnakeLoadingScreen opacity & orbit animation progression
	var scr: SnakeLoadingScreen = SnakeLoadingScreenScript.new()
	root.add_child(scr)
	await process_frame
	scr.begin_loading("TEST DUEL", "Loading...", false, "")
	var ang0 := scr.get_orbit_angle()
	var el0 := scr.get_elapsed_sec()
	for _i in range(6):
		await process_frame
	var ang1 := scr.get_orbit_angle()
	var el1 := scr.get_elapsed_sec()
	_check(el1 > el0, "SnakeLoadingScreen elapsed time advances across frames (%.3f -> %.3f)" % [el0, el1])
	_check(ang1 > ang0, "SnakeLoadingScreen suit orbit angle advances across frames (%.3f -> %.3f)" % [ang0, ang1])
	scr.show_error_state("Simulated load error")
	await process_frame
	var root_ctrl := scr.get("_root_ctrl") as Control
	_check(is_instance_valid(root_ctrl) and root_ctrl.modulate.a >= 0.99, "SnakeLoadingScreen.show_error_state keeps overlay opaque")
	scr.cancel_loading()

	# 2. SceneLoadingCoordinator multi-frame step yield (`false` -> `true`) & no premature 1.0
	var coord: SceneLoadingCoordinator = SceneLoadingCoordinatorScript.new()
	root.add_child(coord)
	await process_frame
	var step_calls := {"count": 0}
	var done_fired := {"ok": false}
	var prog_seen: Array[float] = []
	coord.start_load_job({
		"dedupe_key": "p6_test_multiframe",
		"title": "TEST",
		"show_screen": true,
		"paths": [],
		"activation_steps": [
			{
				"phase": "Multi-frame step",
				"callable": func() -> bool:
					step_calls["count"] = int(step_calls["count"]) + 1
					prog_seen.append(float(coord.get_loading_screen().get("_progress_value")))
					return int(step_calls["count"]) >= 3,
			}
		],
		"on_complete": func() -> void: done_fired["ok"] = true,
	})
	for _i in range(12):
		if bool(done_fired["ok"]):
			break
		await process_frame
	_check(int(step_calls["count"]) == 3, "SceneLoadingCoordinator yielded until callable returned true (calls=%d)" % int(step_calls["count"]))
	_check(bool(done_fired["ok"]), "SceneLoadingCoordinator fired on_complete after multi-frame step finished")
	var no_premature_1 := true
	for pv in prog_seen:
		if pv >= 1.0:
			no_premature_1 = false
	_check(no_premature_1, "SceneLoadingCoordinator never showed 100% progress while step returned false")

	# 3. Demo unlock (Phase 8 P8-01): ALL implemented Demo campaign eras open immediately on fresh profile without save mutation
	var prev_override := LialoCatalog._demo_build_override
	LialoCatalog._demo_build_override = 1
	var fresh_prof := LialoCatalog.get_default_profile()
	var fresh_before := JSON.stringify(fresh_prof)
	_check(LialoCatalog.is_demo_era_unlocked(fresh_prof, "pravek_ua"), "Demo unlocks pravek_ua on fresh profile")
	_check(LialoCatalog.is_demo_era_unlocked(fresh_prof, "antika"), "Demo unlocks antika (Ancient Egypt) on fresh profile")
	_check(LialoCatalog.is_demo_era_unlocked(fresh_prof, "rim"), "Demo unlocks rim (Imperial Rome) on fresh profile")
	_check(CampaignEncounterAtlas.is_encounter_unlocked(fresh_prof, "antika", 0), "Demo fresh profile can enter Egypt encounter 0")
	_check(CampaignEncounterAtlas.is_encounter_unlocked(fresh_prof, "rim", 0), "Demo fresh profile can enter Rome encounter 0")
	var net_demo := CampaignRouteNetwork.evaluate_network(fresh_prof, "rim")
	_check((net_demo.get("newly_unlocked_routes", []) as Array).is_empty(), "Demo pre-unlock emits ZERO newly_unlocked_routes")
	var p2a_state := -1
	var a2r_state := -1
	for rt in net_demo.get("routes", []):
		if rt is Dictionary:
			var r_id := String((rt as Dictionary).get("id", ""))
			if r_id == "pravek_to_antika":
				p2a_state = int((rt as Dictionary).get("state", -1))
			elif r_id == "antika_to_rim":
				a2r_state = int((rt as Dictionary).get("state", -1))
	_check(p2a_state == CampaignRouteNetwork.RouteState.UNLOCKED, "pravek_to_antika route is UNLOCKED directly (state=%d)" % p2a_state)
	_check(a2r_state == CampaignRouteNetwork.RouteState.UNLOCKED, "antika_to_rim route is UNLOCKED directly (state=%d)" % a2r_state)
	_check(JSON.stringify(fresh_prof) == fresh_before, "Demo unlock evaluation does NOT mutate fresh profile")

	LialoCatalog._demo_build_override = 0
	_check(not LialoCatalog.is_demo_era_unlocked(fresh_prof, "antika"), "Non-demo build keeps antika locked on is_demo_era_unlocked")
	_check(not LialoCatalog.is_demo_era_unlocked(fresh_prof, "rim"), "Non-demo build keeps rim locked on is_demo_era_unlocked")
	_check(not LialoCatalog.is_era_unlocked(fresh_prof, "rim"), "Non-demo build keeps rim locked on is_era_unlocked")
	_check(not CampaignEncounterAtlas.is_encounter_unlocked(fresh_prof, "rim", 0), "Non-demo build keeps rim encounter 0 locked")
	LialoCatalog._demo_build_override = prev_override

	# 4. CampaignCameraConfig zoom clamps & terrain clearance floor
	for eid in ["pravek_ua", "antika", "rim", "objavy"]:
		var min_z := CampaignCameraConfig.get_min_zoom(eid)
		var max_z := CampaignCameraConfig.get_max_zoom(eid)
		var def_z := CampaignCameraConfig.get_default_zoom(eid)
		_check(min_z < def_z and def_z < max_z, "Camera config ordered for %s (min=%.2f def=%.2f max=%.2f)" % [eid, min_z, def_z, max_z])
		_check(CampaignCameraConfig.clamp_zoom(eid, 99.0) == max_z, "Camera max zoom clamps cleanly for %s" % eid)
		var safe_p := CampaignCameraConfig.compute_safe_camera_pos(eid, Vector3.ZERO, max_z, 11.4, 13.4, 0.44 if eid == "antika" else 1.0, 1.0, 12.0)
		var min_clr := float(CampaignCameraConfig.get_era_config(eid)["min_terrain_clearance"])
		_check(safe_p.y >= 12.0 + min_clr - 0.01, "Camera enforces terrain clearance floor for %s (y=%.2f >= %.2f)" % [eid, safe_p.y, 12.0 + min_clr])
	_check(CampaignCameraConfig.get_max_zoom("pravek_ua") <= 0.85, "pravek_ua max zoom restricted to cinematic strategic range")
	_check(CampaignCameraConfig.get_max_zoom("antika") <= 0.60, "antika max zoom restricted to cinematic strategic range")
	_check(CampaignCameraConfig.get_max_zoom("rim") <= 0.80, "rim max zoom restricted to cinematic strategic range")

	# 5. ComicCutscenePlayer full-frame loops (checked when generated in Step B4)
	var p8_meta := "res://assets/story/comics/COMIC_GLOBAL_OPENING/anim_layers/p8_loop_meta.json"
	if FileAccess.file_exists(p8_meta):
		var cp := ComicCutscenePlayerScript.new()
		root.add_child(cp)
		await process_frame
		cp.play_scene("COMIC_GLOBAL_OPENING", "en", true, false, false)
		await process_frame
		await process_frame
		var loops: Dictionary = cp.get("_cinema_fullframe_loops")
		_check(loops.has(4), "Comic P5 full-frame loop loaded")
		_check(loops.has(7), "Comic P8 snowy full-frame loop loaded")
		if loops.has(7):
			var p8_frames: Array = (loops[7] as Dictionary).get("frames", [])
			_check(p8_frames.size() >= 12, "Comic P8 loop has >=12 frames (got %d)" % p8_frames.size())
			# Sample neutral B&W on frame 0 and mid frame
			var bw_ok := true
			for sample_i in [0, p8_frames.size() / 2]:
				var tex := p8_frames[sample_i] as Texture2D
				var img := tex.get_image() if tex != null else null
				if img != null and not img.is_empty():
					if img.is_compressed():
						img.decompress()
					for y in range(0, img.get_height(), 48):
						for x in range(0, img.get_width(), 48):
							var c := img.get_pixel(x, y)
							if absf(c.r - c.g) + absf(c.g - c.b) >= 0.015:
								bw_ok = false
			_check(bw_ok, "Comic P8 loop frames remain pure neutral B&W")
		cp.stop_scene()
		await process_frame
		_check((cp.get("_cinema_fullframe_loops") as Dictionary).is_empty(), "Comic full-frame loops cleared cleanly on stop_scene()")
		cp.queue_free()
	else:
		print("  [SKIP] p8_loop_meta.json not generated yet")

	# Cleanup
	scr.queue_free()
	coord.queue_free()
	SuitIdentityRegistry.clear_cache()
	LialoIcons.clear_cache()
	WorldResourceManager.reset_shared_for_test()
	await process_frame
	await process_frame

	print("=== verify_phase6_stage_b.gd: %d passed, %d failed ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
