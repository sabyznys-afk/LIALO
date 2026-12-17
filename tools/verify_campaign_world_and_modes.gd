extends SceneTree

## LIALO Campaign World Ecosystem, Animation Motion Proof, Symbolic Markers
## & Tutorial/Campaign Mode Separation — OpenGL 3.3 GPU Verification Suite.

const MainScene := preload("res://scenes/main.tscn")
const RegMapScript := preload("res://scripts/ui/regional_map_25d.gd")
const PirateMapScript := preload("res://scripts/ui/pirate_ocean_map_3d.gd")
const BattleTableScript := preload("res://scripts/battle_table_3d.gd")
const Catalog := preload("res://scripts/lialo_catalog.gd")
const Atlas := preload("res://scripts/campaign/campaign_encounter_atlas.gd")

const OUT_DIR := "res://docs/art_review/campaign_overhaul_qa"

var _passed := 0
var _failed := 0

func _init() -> void:
	create_timer(115.0).timeout.connect(func():
		printerr("TIMEOUT: verify_campaign_world_and_modes exceeded 115s")
		quit(124)
	)
	call_deferred("_run")

func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("PASS: %s" % msg)
	else:
		_failed += 1
		printerr("FAIL: %s" % msg)

func _snap_img() -> Image:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	return root.get_viewport().get_texture().get_image()

func _save_img(img: Image, abs_dir: String, sname: String) -> void:
	if img != null and not img.is_empty():
		var p := "%s/%s.png" % [abs_dir, sname]
		img.save_png(p)
		print("SAVED: %s (%dx%d)" % [p, img.get_width(), img.get_height()])

func _pixel_diff_pct(a: Image, b: Image) -> float:
	if a == null or b == null or a.get_width() != b.get_width() or a.get_height() != b.get_height():
		return 0.0
	var w := a.get_width()
	var h := a.get_height()
	var changed := 0
	var sampled := 0
	var step := 4
	for y in range(60, h - 80, step):
		for x in range(40, w - 40, step):
			sampled += 1
			var ca := a.get_pixel(x, y)
			var cb := b.get_pixel(x, y)
			var d := absf(ca.r - cb.r) + absf(ca.g - cb.g) + absf(ca.b - cb.b)
			if d > 0.025:
				changed += 1
	return (float(changed) / maxf(1.0, float(sampled))) * 100.0

func _set_win(sz: Vector2i) -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(sz)
	await process_frame
	await process_frame

func _run() -> void:
	var headless := (DisplayServer.get_name() == "headless")
	var abs_dir := ProjectSettings.globalize_path(OUT_DIR)
	if not headless:
		DirAccess.make_dir_recursive_absolute(abs_dir)
		await _set_win(Vector2i(1600, 900))

	# =========================================================================
	# 1. FRESH PROFILE TUTORIAL / CAMPAIGN MODE SEPARATION PROOF
	# =========================================================================
	var bt := BattleTableScript.new()
	root.add_child(bt)
	bt.opts_language = "en"
	var fresh_prof := Catalog.get_default_profile()
	var era_prv := {"id": "pravek_ua", "name": "Prehistoric Ukraine", "boss": "Steppe Scout", "border_col": Color(0.74, 0.62, 0.36), "glove_col": Color(0.40, 0.30, 0.22)}
	var test_deck := {"name": "Traveler's Deck", "use_iron": false, "glove_col": Color(0.45, 0.30, 0.18), "border_col": Color(0.85, 0.68, 0.26)}
	var prv0 := Atlas.get_encounter("pravek_ua", 0)
	bt.start_3d_battle(era_prv, test_deck, true, { # Even if caller mistakenly passes true, GAME_MODE_CAMPAIGN wins!
		"game_mode": "GAME_MODE_CAMPAIGN",
		"profile": fresh_prof,
		"player_gold": 60,
		"stage_data": prv0,
	})
	bt.intro_animating = false
	bt.busy_animating = false
	_check(bt.active_game_mode == "GAME_MODE_CAMPAIGN", "Mode flag forced to GAME_MODE_CAMPAIGN")
	_check(bt.tutorial_mode == false, "Campaign battle has tutorial_mode == false")
	_check(bt.active_tutorial_lesson_id == "", "Campaign battle has empty tutorial_lesson_id")
	_check(not (is_instance_valid(bt.tutorial_ghost_3d) and bt.tutorial_ghost_3d.visible), "Theodoric tutorial ghost HIDDEN in Campaign")
	_check(not (is_instance_valid(bt.tutorial_skip_btn) and bt.tutorial_skip_btn.visible), "Tutorial Skip button HIDDEN in Campaign")
	_check(not (is_instance_valid(bt.tutorial_callout_grp) and bt.tutorial_callout_grp.visible), "Tutorial callout HIDDEN in Campaign")
	_check(not (is_instance_valid(bt.tutorial_beacon_mesh) and bt.tutorial_beacon_mesh.visible), "Tutorial beacon HIDDEN in Campaign")
	if not headless:
		await create_timer(0.35).timeout
		_save_img(await _snap_img(), abs_dir, "09_campaign_first_battle_no_tutorial")

	# Explicit Tutorial mode verification
	bt.start_3d_battle(era_prv, test_deck, true, {
		"game_mode": "GAME_MODE_TUTORIAL",
		"tutorial_lesson_id": "TUT_1_FIRST_HAND",
		"profile": fresh_prof,
	})
	bt.intro_animating = false
	bt.busy_animating = false
	_check(bt.active_game_mode == "GAME_MODE_TUTORIAL", "Explicit Tutorial sets GAME_MODE_TUTORIAL")
	_check(bt.tutorial_mode == true, "Explicit Tutorial enables tutorial_mode == true")
	_check(bt.active_tutorial_lesson_id == "TUT_1_FIRST_HAND", "Explicit Tutorial starts TUT_1_FIRST_HAND")
	if not headless:
		await create_timer(0.35).timeout
		_save_img(await _snap_img(), abs_dir, "10_explicit_tutorial_theodoric")

	bt.queue_free()
	await process_frame

	# Check downpour_root.gd no longer infers tutorial from first_battle_tutorial_done
	var dr_src := FileAccess.get_file_as_string("res://scripts/downpour_root.gd")
	_check(not ("var run_tut := not first_battle_tutorial_done" in dr_src), "downpour_root._launch_era_encounter no longer infers tutorial from profile")
	_check(not ("var run_tut := force_tutorial or not first_battle_tutorial_done" in dr_src), "downpour_root._launch_era_battle no longer infers tutorial from profile")
	_check("GAME_MODE_CAMPAIGN" in dr_src and "GAME_MODE_TUTORIAL" in dr_src, "downpour_root passes explicit GAME_MODE_* flags")

	# =========================================================================
	# 2. ALL 6 CAMPAIGN ERA BIOMES, SYMBOLIC MARKERS & LIVE MOTION PROOF
	# =========================================================================
	if headless:
		print("VERIFY_CAMPAIGN_WORLD_AND_MODES_HEADLESS: passed=%d failed=%d" % [_passed, _failed])
		quit(0 if _failed == 0 else 1)
		return

	var rmap := RegMapScript.new()
	root.add_child(rmap)
	var era_shots := [
		["pravek_ua", "01_pravek_ukraine_1600x900", true],
		["antika", "02_ancient_egypt_1600x900", true],
		["rim", "03_imperial_rome_1600x900", true],
		["stredovek", "04_medieval_bohemia_1600x900", false],
		["prohibicia", "05_chicago_1929_1600x900", false],
	]
	for es in era_shots:
		var eid := str(es[0])
		var sname := str(es[1])
		var check_1366 := bool(es[2])
		await _set_win(Vector2i(1600, 900))
		rmap.open_region(eid, fresh_prof, "en")
		await create_timer(0.65).timeout
		var dio = rmap.get("_env_diorama")
		var met: Dictionary = dio.get("_last_biome_metrics") if is_instance_valid(dio) else {}
		var wmats: Array = dio.get("_wind_mats") if is_instance_valid(dio) else []
		print("BIOME_METRICS %s: trees=%d(%d inst) rocks=%d(%d inst) veg=%d(%d inst) uniq_bldgs=%d wind_mats=%d" % [
			eid,
			int(met.get("tree_species_count", 0)), int(met.get("tree_instances", 0)),
			int(met.get("rock_types_count", 0)), int(met.get("rock_instances", 0)),
			int(met.get("veg_types_count", 0)), int(met.get("veg_instances", 0)),
			int(met.get("unique_buildings_placed", 0)),
			wmats.size(),
		])
		_check(int(met.get("tree_species_count", 0)) >= 5, "%s has >= 5 distinct tree species" % eid)
		_check(int(met.get("rock_types_count", 0)) >= 5, "%s has >= 5 distinct rock types" % eid)
		_check(int(met.get("veg_types_count", 0)) >= 6, "%s has >= 6 distinct vegetation types" % eid)
		_check(wmats.size() >= 5, "%s has live wind ShaderMaterials (%d)" % [eid, wmats.size()])

		var img_t0 := await _snap_img()
		_save_img(img_t0, abs_dir, sname)
		await create_timer(1.4).timeout
		var img_t1 := await _snap_img()
		var diff_pct := _pixel_diff_pct(img_t0, img_t1)
		print("MOTION_PROOF %s: changed_pixels=%.2f%% over 1.4s" % [eid, diff_pct])
		_check(diff_pct > 0.05, "%s shows measurable live environmental motion (%.2f%%)" % [eid, diff_pct])
		if eid == "pravek_ua":
			_save_img(img_t1, abs_dir, "08_pravek_anim_t1_after_1400ms")
		if check_1366:
			await _set_win(Vector2i(1366, 768))
			await create_timer(0.25).timeout
			_save_img(await _snap_img(), abs_dir, "%s_1366x768" % eid)

	rmap.queue_free()
	await process_frame

	# Age of Piracy (objavy) 3D Ocean Map
	await _set_win(Vector2i(1600, 900))
	var pmap := PirateMapScript.new()
	root.add_child(pmap)
	pmap.call("open_region", "objavy", fresh_prof, "en")
	await create_timer(0.55).timeout
	var p_t0 := await _snap_img()
	_save_img(p_t0, abs_dir, "06_pirate_caribbean_1600x900")
	await create_timer(1.2).timeout
	var p_t1 := await _snap_img()
	var p_diff := _pixel_diff_pct(p_t0, p_t1)
	print("MOTION_PROOF objavy: changed_pixels=%.2f%% over 1.2s" % p_diff)
	_check(p_diff > 0.05, "objavy shows measurable live environmental motion (%.2f%%)" % p_diff)
	pmap.queue_free()
	await process_frame

	print("VERIFY_CAMPAIGN_WORLD_AND_MODES_DONE: passed=%d failed=%d" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
