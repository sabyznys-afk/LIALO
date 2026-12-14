extends SceneTree

var _fails := 0

func _assert(cond: bool, msg: String) -> void:
	if not cond:
		push_error("ASSERT FAIL: " + msg)
		_fails += 1

func _init() -> void:
	create_timer(60.0).timeout.connect(func() -> void:
		push_error("TIMEOUT: verify_campaign_g1 exceeded 60s")
		quit(124)
	)
	call_deferred("_run")

func _run() -> void:
	# 1. Catalog 20 locations + unlock ladder + classic mults + linear era gating
	_assert(LialoCatalog.ERA_ORDER.size() == 5, "Expected 5 eras")
	var total_locs := 0
	for eid in LialoCatalog.ERA_ORDER:
		var stages: Array = LialoCatalog.ERA_STAGES.get(eid, [])
		_assert(stages.size() == 4, "Era %s should have 4 stages, got %d" % [eid, stages.size()])
		var ladder: Array = LialoCatalog.CAMPAIGN_UNLOCK_LADDER.get(eid, [])
		_assert(ladder.size() == 4, "Ladder %s should have 4 entries" % eid)
		var cmults: Array = LialoCatalog.CLASSIC_STAGE_MULTS.get(eid, [])
		_assert(cmults.size() == 4, "Classic mults %s should have 4 entries" % eid)
		for st_i in range(stages.size()):
			var st: Dictionary = stages[st_i]
			_assert(str(st.get("city_id", "")) != "", "Missing city_id for %s_%d" % [eid, st_i])
			_assert(str(st.get("char_id", "")) != "", "Missing char_id for %s_%d" % [eid, st_i])
			_assert(int(st.get("stage_idx", -1)) == st_i, "stage_idx mismatch for %s_%d" % [eid, st_i])
			total_locs += 1
	_assert(total_locs == 20, "Total campaign locations must be 20, got %d" % total_locs)

	var prof := LialoCatalog.get_default_profile()
	_assert(int(prof.get("campaign_overhaul_version", 0)) == 220, "Default profile must have campaign_overhaul_version 220")
	_assert(LialoCatalog.is_era_unlocked(prof, "antika"), "antika must be unlocked by default")
	_assert(not LialoCatalog.is_era_unlocked(prof, "rim"), "rim must be locked until antika cleared")
	_assert(not LialoCatalog.is_era_unlocked(prof, "stredovek"), "stredovek must be locked")
	_assert(not LialoCatalog.is_era_unlocked(prof, "objavy"), "objavy must be locked")
	_assert(not LialoCatalog.is_era_unlocked(prof, "prohibicia"), "prohibicia must be locked")

	var ec: Dictionary = prof["era_cleared"]
	ec["antika"] = true
	_assert(LialoCatalog.is_era_unlocked(prof, "rim"), "rim must unlock after antika cleared")
	_assert(not LialoCatalog.is_era_unlocked(prof, "stredovek"), "stredovek still locked after only antika")
	ec["antika"] = false

	# 2. Shaders & Map Textures
	for sp in ["res://shaders/ink_storm_cloud.gdshader", "res://shaders/pirate_ocean_water.gdshader"]:
		_assert(ResourceLoader.exists(sp), "Shader missing: " + sp)
		_assert(load(sp) != null, "Shader failed to load: " + sp)
	for mp in [
		"res://assets/maps/region_antika.png",
		"res://assets/maps/region_rim.png",
		"res://assets/maps/region_stredovek.png",
		"res://assets/maps/region_prohibicia.png",
	]:
		_assert(ResourceLoader.exists(mp), "Map PNG missing: " + mp)
		_assert(load(mp) != null, "Map PNG failed to load: " + mp)

	# 3. Standalone RegionalMap25D & PirateOceanMap3D
	var rm := RegionalMap25D.new()
	root.add_child(rm)
	await process_frame
	rm.open_region("antika", prof, "en")
	_assert(rm.visible, "RegionalMap25D should be visible after open_region")
	_assert(rm.get_selected_stage_idx() == 0, "Initial stage should be 0")
	rm.select_stage(2)
	_assert(rm.get_selected_stage_idx() == 2, "select_stage(2) should update selected idx")
	rm.close_region()
	rm.queue_free()
	await process_frame

	var pm := PirateOceanMap3D.new()
	root.add_child(pm)
	await process_frame
	pm.open_region("objavy", prof, "cs")
	_assert(pm.visible, "PirateOceanMap3D should be visible after open_region")
	pm.select_stage(3)
	_assert(pm.get_selected_stage_idx() == 3, "PirateOceanMap3D select_stage(3) should update idx")
	pm.close_region()
	pm.queue_free()
	await process_frame

	# 4. Full DownpourRoot integration (storm clouds & REGION_MAP transitions)
	var main_ps := load("res://scenes/main.tscn") as PackedScene
	_assert(main_ps != null, "Failed to load scenes/main.tscn")
	if main_ps != null:
		var app := main_ps.instantiate()
		root.add_child(app)
		await process_frame
		await process_frame
		_assert(app.era_storm_clouds.size() == 0, "World3D storm clouds must defer lazily on MainLobby boot, got %d" % app.era_storm_clouds.size())
		app._switch_to(app.ScreenState.WORLD_3D)
		await process_frame
		await process_frame
		_assert(app.era_storm_clouds.size() == 5, "Expected 5 era_storm_clouds after WORLD_3D init, got %d" % app.era_storm_clouds.size())
		if app.era_storm_clouds.size() == 5:
			var app_ec: Dictionary = app.run_profile.get("era_cleared", {})
			app_ec["antika"] = false
			app_ec["rim"] = false
			app.run_profile["era_cleared"] = app_ec
			app._refresh_era_storm_clouds()
			_assert(not app.era_storm_clouds[0].visible, "antika storm cloud must be hidden")
			_assert(app.era_storm_clouds[1].visible, "rim storm cloud must be visible when locked")
		app._open_region_map("antika")
		await process_frame
		_assert(app.current_screen == app.ScreenState.REGION_MAP, "ScreenState must be REGION_MAP")
		_assert(app.regional_map_25d.visible and not app.pirate_ocean_map_3d.visible, "RegionalMap25D must be visible for antika")
		app._open_region_map("objavy")
		await process_frame
		_assert(app.pirate_ocean_map_3d.visible and not app.regional_map_25d.visible, "PirateOceanMap3D must be visible for objavy")
		app._switch_to(app.ScreenState.WORLD_3D)
		await process_frame
		_assert(app.current_screen == app.ScreenState.WORLD_3D, "ScreenState must return to WORLD_3D")

		# Regression: replaying stage 0 when era_stage['antika'] == 2 must not advance or clear era
		var saved_prof: Dictionary = app.run_profile.duplicate(true)
		app.run_profile["era_stage"]["antika"] = 2
		app.run_profile["era_cleared"]["antika"] = false
		app._on_match_won_details({"era_id": "antika", "stage_idx": 0, "gold_reward": 0, "hp_left": 10, "best_slam": 0})
		_assert(int(app.run_profile["era_stage"]["antika"]) == 2, "Replaying stage 0 must not advance era_stage")
		_assert(not bool(app.run_profile["era_cleared"]["antika"]), "Replaying stage 0 must not clear era")
		app.run_profile = saved_prof
		LialoCatalog.save_profile(saved_prof)

		app.queue_free()
		await process_frame

	if _fails > 0:
		print("VERIFY_CAMPAIGN_G1 FAILED with %d errors" % _fails)
		quit(1)
	else:
		print("VERIFY_CAMPAIGN_G1 PASSED (all 20 locations, maps, 3D ocean, storm clouds & transitions OK)")
		quit(0)
