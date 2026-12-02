extends SceneTree

var _errors: Array[String] = []
var _passed: int = 0

func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("PASS: " + msg)
	else:
		_errors.append(msg)
		push_error("FAIL: " + msg)


func _initialize() -> void:
	call_deferred("_run_all")


func _run_all() -> void:
	print("=== WAVE H VERIFICATION START ===")

	# 1. All 32 remastered standard cards load cleanly at 540x810
	var suits := ["CERVEN", "ZELEN", "GULA", "ZALUD"]
	var ranks := ["7", "8", "9", "10", "D", "H", "K", "E"]
	var bad_cards: Array[String] = []
	for s in suits:
		for r in ranks:
			var p := "res://assets/cards/%s_%s.png" % [s, r]
			var tex := load(p) as Texture2D
			if tex == null:
				bad_cards.append(p + " (null)")
			else:
				var sz := tex.get_size()
				if int(sz.x) != 540 or int(sz.y) != 810:
					bad_cards.append("%s (%dx%d)" % [p, int(sz.x), int(sz.y)])
	_check(bad_cards.is_empty(), "All 32 standard cards loaded cleanly at 540x810 (%s)" % [", ".join(bad_cards) if not bad_cards.is_empty() else "OK"])

	# 2. All Wave H shaders exist and load cleanly
	var shader_paths := [
		"res://shaders/card_fx.gdshader",
		"res://shaders/card_class_halo.gdshader",
		"res://shaders/regional_map_woodcut.gdshader",
		"res://shaders/comic_woodcut_post.gdshader",
		"res://shaders/ouroboros_eye_loading.gdshader",
		"res://shaders/fujira_sky_sun.gdshader",
	]
	for sp in shader_paths:
		var sh := load(sp) as Shader
		_check(sh != null and sh.get_code().length() > 80, "Shader compiled/loaded cleanly: %s" % sp)

	# 3. Unified Regional Maps & Pirate 3D Ocean Map
	var RegionalScript := load("res://scripts/ui/regional_map_25d.gd")
	var PirateScript := load("res://scripts/ui/pirate_ocean_map_3d.gd")
	_check(RegionalScript != null and PirateScript != null, "RegionalMap25D & PirateOceanMap3D scripts load cleanly")
	if RegionalScript != null:
		var rmap: Control = RegionalScript.new()
		root.add_child(rmap)
		var dummy_prof := {"era_stage": {"antika": 2, "rim": 2, "stredovek": 3, "prohibicia": 1}, "era_cleared": {}}
		for era_id in ["antika", "rim", "stredovek", "prohibicia"]:
			rmap.call("open_region", era_id, dummy_prof, "cs")
		_check(rmap.find_child("WoodcutUnifiedFilter", true, false) != null, "RegionalMap25D mounts WoodcutUnifiedFilter")
		_check(rmap.find_child("LivingAtlasCities", true, false) != null, "RegionalMap25D mounts LivingAtlasCities overlay")
		rmap.queue_free()

	if PirateScript != null:
		var pmap: Control = PirateScript.new()
		root.add_child(pmap)
		pmap.call("open_region", "objavy", {"era_stage": {"objavy": 2}, "era_cleared": {}}, "cs")
		_check(pmap.find_child("WoodcutOceanFilter", true, false) != null, "PirateOceanMap3D mounts WoodcutOceanFilter")
		_check(pmap.find_child("PortRoyalLighthousePivot", true, false) != null, "PirateOceanMap3D spawns Port Royal rotating lighthouse")
		pmap.queue_free()

	# 4. SnakeLoadingScreen lag-free spinning-eye flow
	var SnakeScript := load("res://scripts/ui/snake_loading_screen.gd")
	_check(SnakeScript != null, "SnakeLoadingScreen loads cleanly")
	if SnakeScript != null:
		var snake_src := FileAccess.get_file_as_string("res://scripts/ui/snake_loading_screen.gd")
		_check(not ("_bg_cards" in snake_src) and not ("_trail.insert" in snake_src), "SnakeLoadingScreen free of bg card clutter & O(N) array shift")
		var sl: CanvasLayer = SnakeScript.new()
		root.add_child(sl)
		var mid_called := [false]
		var fin_called := [false]
		sl.finished.connect(func(): fin_called[0] = true)
		sl.configure_transition("WAVE H EYE TEST", func(): mid_called[0] = true, 1.2, -12.0)
		for _f in range(45):
			sl._process(0.03)
		_check(mid_called[0] and fin_called[0], "SnakeLoadingScreen ticks smoothly & fires mid callback + finished signal")
		sl.queue_free()

	# 5. FujiraStudioIntro lag-free flow + portability check
	var IntroScript := load("res://scripts/ui/fujira_studio_intro.gd")
	_check(IntroScript != null, "FujiraStudioIntro loads cleanly")
	var fi_src := FileAccess.get_file_as_string("res://scripts/ui/fujira_studio_intro.gd")
	_check(not ("LIALO" in fi_src), "FujiraStudioIntro maintains portability constraint (zero uppercase LIALO string)")
	if IntroScript != null:
		var fi: Control = IntroScript.new()
		root.add_child(fi)
		var intro_done := [false]
		fi.intro_finished.connect(func(): intro_done[0] = true)
		fi.start_intro(false, false)
		for _f in range(6):
			fi._process(0.03)
		fi.skip_intro()
		_check(intro_done[0], "FujiraStudioIntro starts, ticks & emits intro_finished cleanly")
		fi.queue_free()

	# 6. All 15 Power Cards: CinematicProfiles FOV >= 48 & PowerCardVfxShowcase rig stability
	var CineProfiles := load("res://scripts/cinematic_profiles.gd")
	var ShowcaseScript := load("res://scripts/battle/power_card_vfx_showcase.gd")
	var DirectorScript := load("res://scripts/cinematic_director.gd")
	_check(CineProfiles != null and ShowcaseScript != null and DirectorScript != null, "Power Card scripts load cleanly")

	var card_ids: Array = CineProfiles.ACTIVE_SPECIAL_CARD_IDS
	_check(card_ids.size() >= 15 and card_ids.size() == 20, "CinematicProfiles defines all %d ACTIVE_SPECIAL_CARD_IDS (15 base + 5 Mythic Era)" % card_ids.size())

	var min_profile_fov := 999.0
	var bad_fovs: Array[String] = []
	for cid in card_ids:
		var prof: Dictionary = CineProfiles.get_special_card_profile(cid)
		var shots: Array = prof.get("camera_shots", [])
		if shots.size() < 4:
			bad_fovs.append("%s:shots=%d" % [cid, shots.size()])
		for sh in shots:
			var f := float(sh.get("fov", 0.0))
			min_profile_fov = minf(min_profile_fov, f)
			if f < 48.0:
				bad_fovs.append("%s:%.1f" % [cid, f])
	_check(bad_fovs.is_empty() and min_profile_fov >= 48.0 and min_profile_fov < 900.0, "All 15 Power Card profiles use wide out-zoomed FOV >= 48.0 (min=%.1f)" % min_profile_fov)

	var test_cam := Camera3D.new()
	var test_overlay := Control.new()
	test_overlay.size = Vector2(1280, 720)
	root.add_child(test_cam)
	root.add_child(test_overlay)

	var min_fpv_fov := 999.0
	var showcase_ok := 0
	for cid in card_ids:
		var sc: Node3D = ShowcaseScript.new()
		root.add_child(sc)
		sc.setup_fpv_preview(test_cam, test_overlay, false, cid)
		var local_ok := true
		for ts in [0.0, 0.6, 1.6, 3.4, 5.4]:
			sc._apply_animation_state(ts)
			min_fpv_fov = minf(min_fpv_fov, test_cam.fov)
			if test_cam.fov < 48.0:
				local_ok = false
		if local_ok:
			showcase_ok += 1
		sc.queue_free()

	_check(showcase_ok == card_ids.size(), "All %d Power Cards animate across 5 acts cleanly with FPV FOV >= 48.0 (%d/%d ok, min=%.1f)" % [card_ids.size(), showcase_ok, card_ids.size(), min_fpv_fov])

	var director: Node = DirectorScript.new()
	var table_stub := Node3D.new()
	root.add_child(table_stub)
	table_stub.add_child(director)
	director.setup(table_stub, test_cam, test_overlay, ThemeDB.fallback_font)
	var skipped_ok := [0]
	for cid in ["SPEC_STORM", "SPEC_VAMPIRE", "SPEC_PHOENIX", "SPEC_SHIELD", "SPEC_GAMBLER"]:
		director.play_special_card_cinematic(cid, Vector3.ZERO, Vector3(0, 0.9, -1.3), true, func(): pass, func(): skipped_ok[0] += 1)
		director._update_camera_choreography(0.016)
		_check(test_cam.fov >= 48.0, "Director %s camera FOV remains out-zoomed (%.1f)" % [cid, test_cam.fov])
		director.skip_current()
	_check(skipped_ok[0] == 5, "CinematicDirector cleans up & restores cleanly for 5 hero showcase skips")

	director.queue_free()
	table_stub.queue_free()
	test_cam.queue_free()
	test_overlay.queue_free()

	# 7. Wave I: Thematic Classes on all 20 Power Cards + Ink Storm Cloud Shader + Dev Tool 27 Comics
	var CatalogScript := load("res://scripts/lialo_catalog.gd")
	var valid_eds := ["MAGE", "KNIGHT", "THIEF", "MERCHANT"]
	var missing_eds: Array[String] = []
	for pdef in CatalogScript.POWER_CARDS:
		var pid := str(pdef.get("id", ""))
		var ed := str(pdef.get("edition", ""))
		if not (ed in valid_eds):
			missing_eds.append("%s:%s" % [pid, ed])
	_check(CatalogScript.POWER_CARDS.size() == 20 and missing_eds.is_empty(), "All 20 Power Cards define thematic edition in MAGE/KNIGHT/THIEF/MERCHANT (%s)" % [", ".join(missing_eds) if not missing_eds.is_empty() else "OK"])

	var storm_sh := load("res://shaders/ink_storm_cloud.gdshader") as Shader
	_check(storm_sh != null and storm_sh.get_code().length() > 100, "ink_storm_cloud.gdshader loads cleanly")

	var StoryDevScript := load("res://scripts/ui/story_lore_dev_tool.gd")
	var StoryDataScript := load("res://scripts/campaign/campaign_story_data.gd")
	if StoryDevScript != null and StoryDataScript != null:
		var dev: Control = StoryDevScript.new()
		root.add_child(dev)
		_check(StoryDataScript.COMIC_ORDER.size() == 27, "StoryData.COMIC_ORDER contains all 27 comics")
		var city_matches := 0
		dev.set("_comic_filter", "CITY")
		for sid in StoryDataScript.COMIC_ORDER:
			if dev.call("_matches_comic_filter", sid):
				city_matches += 1
		_check(city_matches == 5, "StoryLoreDevTool CITY filter matches all 5 city comics (%d)" % city_matches)
		dev.call("_select_campaign_stage", "antika", 3)
		_check(int(dev.get("_selected_stage_idx")) == 3, "StoryLoreDevTool selects 4th stage / Boss index 3 cleanly")
		dev.queue_free()

	await process_frame
	print("=== WAVE H SUMMARY: %d passed, %d failed ===" % [_passed, _errors.size()])
	if not _errors.is_empty():
		for e in _errors:
			print("ERROR: " + e)
		quit(1)
	else:
		quit(0)
