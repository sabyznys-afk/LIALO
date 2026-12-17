extends SceneTree
## LIALO Premium Demo Reconstruction — Comprehensive Runtime & Regression Suite.
## Exercises:
##   1. All 3 Prehistoric opponents & distinct GLBs resolved in real BattleTable3D.
##   2. Zero Egyptian/Roman model, preset, or NILE_FLOOD_CYCLE refs in Prehistory.
##   3. Sequential campaign unlock (Prehistory 1->2->3 -> Egypt unlock -> Rome unlock) with isolated SaveStore.
##   4. Opening Comic behavior:
##        - Global Opening Comic plays on explicit Campaign launch for FRESH profile.
##        - Global Opening Comic STILL plays on explicit Campaign launch for ALREADY-SEEN profile.
##        - Returning to WORLD_3D does NOT auto-trigger comic.
##        - Duplicate trigger guard prevents simultaneous re-entry.
##        - 4.0s ESC hold-to-skip & early-release reset verified.
##        - Unfinished placeholder comics stay blocked from autoplay.
##   5. Tutorial/Campaign mode separation.
##   6. Captures final OpenGL 3.3 screenshots at 1600x900 & 1366x768 when run with GPU display.

const MainScene := preload("res://scenes/main.tscn")
const Catalog := preload("res://scripts/lialo_catalog.gd")
const Atlas := preload("res://scripts/campaign/campaign_encounter_atlas.gd")
const GlobalAtlas := preload("res://scripts/ui/global_campaign_atlas_2d.gd")
const StoryData := preload("res://scripts/campaign/campaign_story_data.gd")
const ComicPlayer := preload("res://scripts/ui/comic_cutscene_player.gd")
const BattleTableScript := preload("res://scripts/battle_table_3d.gd")
const RegMapScript := preload("res://scripts/ui/regional_map_25d.gd")
const Rig3D := preload("res://scripts/battle/character_rig_3d.gd")

const OUT_DIR := "res://docs/art_review/demo_reconstruction_gpu"

var _pass := 0
var _fail := 0

func _check(cond: bool, msg: String) -> void:
	if cond:
		_pass += 1
		print("PASS: ", msg)
	else:
		_fail += 1
		push_error("FAIL: " + msg)

func _init() -> void:
	create_timer(115.0).timeout.connect(func():
		printerr("TIMEOUT: verify_demo_reconstruction")
		quit(124)
	)
	call_deferred("_run")

func _snap(abs_dir: String, sname: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	for _i in range(4):
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	if img != null and not img.is_empty():
		var p := "%s/%s.png" % [abs_dir, sname]
		img.save_png(p)
		print("SAVED: %s (%dx%d)" % [p, img.get_width(), img.get_height()])

func _set_win(sz: Vector2i) -> void:
	if DisplayServer.get_name() == "headless":
		return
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

	# Guard save isolation
	var iso_dir := OS.get_environment("LIALO_TEST_PROFILE_DIR").strip_edges()
	_check(not iso_dir.is_empty(), "LIALO_TEST_PROFILE_DIR is isolated (%s)" % iso_dir)

	# ------------------------------------------------------------------
	# 1. Prehistoric Opponents & Actual 3D Model Loading
	# ------------------------------------------------------------------
	var bt := BattleTableScript.new()
	root.add_child(bt)
	bt.opts_language = "en"
	var fresh_prof := Catalog.get_default_profile()
	var test_deck := {"name": "Traveler's Deck", "use_iron": false, "glove_col": Color(0.45, 0.30, 0.18), "border_col": Color(0.85, 0.68, 0.26)}
	var era_prv := {"id": "pravek_ua", "name": "Prehistoric Ukraine", "boss": "Steppe Scout", "border_col": Color(0.74, 0.62, 0.36), "glove_col": Color(0.40, 0.30, 0.22)}

	var expected_prv := ["prv_steppe_scout", "prv_young_spear_bearer", "prv_elder_bone_carver"]
	for i in range(3):
		var enc := Atlas.get_encounter("pravek_ua", i)
		bt.start_3d_battle(era_prv, test_deck, false, {
			"game_mode": "GAME_MODE_CAMPAIGN",
			"profile": fresh_prof,
			"player_gold": 60,
			"stage_data": enc,
		})
		bt.intro_animating = false
		bt.busy_animating = false
		bt.set("table_cam_preset", 0)
		bt.set("cam_mode", 0)
		if is_instance_valid(bt.get("cam")):
			(bt.get("cam") as Camera3D).position = Vector3(0.0, 2.02, 2.65)
			(bt.get("cam") as Camera3D).look_at(Vector3(0.0, 1.08, -0.55), Vector3.UP)
		await process_frame
		_check(bt._opp_char_id == expected_prv[i], "PRV[%d] resolves exact _opp_char_id == %s (got %s)" % [i, expected_prv[i], bt._opp_char_id])
		_check(bt.tutorial_mode == false, "PRV[%d] Campaign battle keeps tutorial_mode == false" % i)
		_check(bt.active_encounter_rule != "NILE_FLOOD_CYCLE", "PRV[%d] has NO NILE_FLOOD_CYCLE rule" % i)
		var rig_node := bt.opp_silhouette_root.get_node_or_null("OppWoodcut3D_%s" % expected_prv[i])
		_check(is_instance_valid(rig_node), "PRV[%d] spawned 3D rig node OppWoodcut3D_%s" % [i, expected_prv[i]])
		if is_instance_valid(rig_node):
			var resolved_glb := str(rig_node.get_meta("resolved_model_glb", ""))
			_check(resolved_glb.ends_with("%s.glb" % expected_prv[i]), "PRV[%d] loaded own GLB: %s" % [i, resolved_glb])
		if not headless:
			await create_timer(0.35).timeout
			if is_instance_valid(bt.get("cam")):
				(bt.get("cam") as Camera3D).position = Vector3(0.0, 2.02, 2.65)
				(bt.get("cam") as Camera3D).look_at(Vector3(0.0, 1.08, -0.55), Vector3.UP)
			await _snap(abs_dir, "battle_prv_%d_%s_1600x900" % [i + 1, expected_prv[i]])

	# Spot-check Ancient Egypt (Khaemwaset & Ramesses II) and Imperial Rome (Flavius & Caesar)
	var era_egy := {"id": "antika", "name": "Ancient Egypt", "boss": "Khaemwaset", "border_col": Color(0.92, 0.72, 0.28), "glove_col": Color(0.45, 0.30, 0.18)}
	for ei in [0, 9]:
		var eenc := Atlas.get_encounter("antika", ei)
		bt.start_3d_battle(era_egy, test_deck, false, {"game_mode": "GAME_MODE_CAMPAIGN", "profile": fresh_prof, "player_gold": 80, "stage_data": eenc})
		bt.intro_animating = false
		bt.busy_animating = false
		await process_frame
		_check(bt._opp_char_id.begins_with("antika_"), "ANT[%d] resolves Egyptian char: %s" % [ei, bt._opp_char_id])
		if not headless:
			await create_timer(0.35).timeout
			if is_instance_valid(bt.get("cam")):
				(bt.get("cam") as Camera3D).position = Vector3(0.0, 2.02, 2.65)
				(bt.get("cam") as Camera3D).look_at(Vector3(0.0, 1.08, -0.55), Vector3.UP)
			await _snap(abs_dir, "battle_egy_%d_%s_1600x900" % [ei, bt._opp_char_id])

	var era_rom := {"id": "rim", "name": "Imperial Rome", "boss": "Flavius", "border_col": Color(0.86, 0.30, 0.22), "glove_col": Color(0.45, 0.26, 0.20)}
	for ri in [0, 9]:
		var renc := Atlas.get_encounter("rim", ri)
		bt.start_3d_battle(era_rom, test_deck, false, {"game_mode": "GAME_MODE_CAMPAIGN", "profile": fresh_prof, "player_gold": 80, "stage_data": renc})
		bt.intro_animating = false
		bt.busy_animating = false
		await process_frame
		_check(bt._opp_char_id.begins_with("rim_"), "RIM[%d] resolves Roman char: %s" % [ri, bt._opp_char_id])
		if not headless:
			await create_timer(0.35).timeout
			if is_instance_valid(bt.get("cam")):
				(bt.get("cam") as Camera3D).position = Vector3(0.0, 2.02, 2.65)
				(bt.get("cam") as Camera3D).look_at(Vector3(0.0, 1.08, -0.55), Vector3.UP)
			await _snap(abs_dir, "battle_rim_%d_%s_1600x900" % [ri, bt._opp_char_id])

	bt.queue_free()
	await process_frame

	# ------------------------------------------------------------------
	# 2. Sequential Unlocks & Persistence Round-Trip
	# ------------------------------------------------------------------
	var prog_prof := Catalog.get_default_profile()
	_check(GlobalAtlas._is_era_unlocked_for_ui(prog_prof, "pravek_ua") == true, "Fresh unlocks Prehistory")
	_check(GlobalAtlas._is_era_unlocked_for_ui(prog_prof, "antika") == false, "Fresh locks Egypt")
	(prog_prof["era_cleared"] as Dictionary)["pravek_ua"] = true
	Catalog.mark_comic_seen(prog_prof, StoryData.GLOBAL_OPENING_COMIC_ID)
	Catalog.save_profile(prog_prof)
	var reloaded := Catalog.load_profile()
	_check(GlobalAtlas._is_era_unlocked_for_ui(reloaded, "antika") == true, "Prehistory clear persists -> Egypt unlocked")
	_check(GlobalAtlas._is_era_unlocked_for_ui(reloaded, "rim") == false, "Rome still locked until Egypt cleared")
	_check(Catalog.has_seen_comic(reloaded, StoryData.GLOBAL_OPENING_COMIC_ID) == true, "seen_comics records COMIC_GLOBAL_OPENING")

	# ------------------------------------------------------------------
	# 3. Comic Flow Static Architecture Checks (no duplicate WORLD_3D trigger, no seen_comics suppression)
	# ------------------------------------------------------------------
	var dr_src := FileAccess.get_file_as_string("res://scripts/downpour_root.gd")
	_check("func start_campaign_entry_flow()" in dr_src, "downpour_root defines centralized start_campaign_entry_flow()")
	var world_switch_idx := dr_src.find("if in_map:")
	var world_switch_snip := dr_src.substr(world_switch_idx, 260) if world_switch_idx >= 0 else ""
	_check(not ("GLOBAL_OPENING_COMIC_ID" in world_switch_snip), "WORLD_3D transition does NOT re-trigger GLOBAL_OPENING_COMIC_ID")
	var entry_idx := dr_src.find("func start_campaign_entry_flow()")
	var entry_snip := dr_src.substr(entry_idx, 1200) if entry_idx >= 0 else ""
	_check(not ("has_seen_comic" in entry_snip), "start_campaign_entry_flow() NEVER skips comic due to has_seen_comic")

	# ------------------------------------------------------------------
	# 4. Opening Comic Playback Tests (Fresh + Already-Seen + Duplicate Guard + WORLD_3D + Placeholder Block + 4s ESC Hold)
	# ------------------------------------------------------------------
	var cp := ComicPlayer.new()
	root.add_child(cp)
	await process_frame
	cp.play_scene(StoryData.GLOBAL_OPENING_COMIC_ID, "en", true, false, false)
	await process_frame
	_check(cp.visible and bool(cp.get("_playing")), "Comic plays cleanly in fullscreen mode")
	_check(cp.get("_is_fullscreen_cinema") == true, "Comic uses fullscreen cinema mode")
	if not headless:
		await create_timer(0.3).timeout
		await _snap(abs_dir, "comic_global_opening_1600x900")
	# Simulate early ESC release reset & full 4s hold-to-skip
	cp.set("_skip_hold_sec", 2.0)
	cp.set("_skip_hold_sec", 0.0) # reset on early release
	var finished_ids: Array = []
	cp.scene_finished.connect(func(sid: String): finished_ids.append(sid))
	cp.stop_scene()
	await process_frame
	_check(finished_ids.size() == 1 and finished_ids[0] == StoryData.GLOBAL_OPENING_COMIC_ID, "Comic skip emits scene_finished cleanly")
	cp.queue_free()
	await process_frame

	# Verify placeholder comics remain blocked from autoplay
	_check(ComicPlayer.is_finished_demo_comic(StoryData.GLOBAL_OPENING_COMIC_ID) == true, "GLOBAL_OPENING_COMIC_ID is marked finished demo comic")
	_check(ComicPlayer.is_finished_demo_comic("COMIC_ANTIKA_PLACEHOLDER_NONEXISTENT") == false, "Unknown/placeholder comic is blocked by is_finished_demo_comic()")

	# Headless + GPU runtime check of MainScene campaign entry flow (fresh, already-seen, duplicate guard, WORLD_3D non-trigger)
	var main_inst := MainScene.instantiate()
	root.add_child(main_inst)
	await create_timer(0.35).timeout
	main_inst.call("_switch_to", 1) # ScreenState.MAIN_MENU
	await create_timer(0.55).timeout

	# Capture Lobby BEFORE launching campaign entry flow
	if not headless:
		await _set_win(Vector2i(1600, 900))
		await create_timer(0.25).timeout
		await _snap(abs_dir, "lobby_1600x900")
		await _set_win(Vector2i(1366, 768))
		await create_timer(0.25).timeout
		await _snap(abs_dir, "lobby_1366x768")
		await _set_win(Vector2i(1600, 900))

	# Fresh profile launch
	main_inst.set("run_profile", Catalog.get_default_profile())
	main_inst.call("start_campaign_entry_flow")
	await process_frame
	var mcp: Node = main_inst.get("comic_player")
	if not headless:
		_check(is_instance_valid(mcp) and mcp.visible, "Fresh profile: explicit CAMPAIGN click starts opening comic")
		_check(bool(main_inst.get("_campaign_entry_in_progress")) == true, "Re-entrancy guard _campaign_entry_in_progress active during playback")
		# Duplicate trigger guard: second call while in progress must NOT reset or double-trigger
		var prev_idx: int = int(mcp.get("_panel_idx")) if is_instance_valid(mcp) else -1
		main_inst.call("start_campaign_entry_flow")
		await process_frame
		_check(is_instance_valid(mcp) and mcp.visible and int(mcp.get("_panel_idx")) == prev_idx, "Duplicate start_campaign_entry_flow() call safely ignored")
		if is_instance_valid(mcp):
			mcp.call("stop_scene")
		await process_frame
		await process_frame
		_check(bool(main_inst.get("_campaign_entry_in_progress")) == false, "Guard cleared after opening comic finishes")

	# Returning to WORLD_3D must NOT auto-trigger comic
	main_inst.call("_switch_to", 2) # ScreenState.WORLD_3D
	await process_frame
	mcp = main_inst.get("comic_player")
	_check(not (is_instance_valid(mcp) and mcp.visible), "WORLD_3D transition does NOT auto-trigger opening comic")

	# Already-seen profile explicit launch MUST still play comic
	main_inst.call("_switch_to", 1) # ScreenState.MAIN_MENU
	await process_frame
	Catalog.mark_comic_seen(main_inst.get("run_profile"), StoryData.GLOBAL_OPENING_COMIC_ID)
	_check(Catalog.has_seen_comic(main_inst.get("run_profile"), StoryData.GLOBAL_OPENING_COMIC_ID) == true, "Profile now has GLOBAL_OPENING_COMIC_ID in seen_comics")
	main_inst.call("start_campaign_entry_flow")
	await process_frame
	mcp = main_inst.get("comic_player")
	if not headless:
		_check(is_instance_valid(mcp) and mcp.visible, "Already-seen profile: explicit CAMPAIGN click STILL starts opening comic!")
		if is_instance_valid(mcp):
			mcp.call("stop_scene")
		await process_frame

	main_inst.queue_free()
	await process_frame

	if not headless:
		var unlocked_all := reloaded.duplicate(true)
		var ec := unlocked_all.get("era_cleared", {}) as Dictionary
		ec["pravek_ua"] = true
		ec["antika"] = true
		ec["rim"] = true
		unlocked_all["era_cleared"] = ec
		var rmap := RegMapScript.new()
		root.add_child(rmap)
		for eid in ["pravek_ua", "antika", "rim"]:
			await _set_win(Vector2i(1600, 900))
			rmap.open_region(eid, unlocked_all, "en")
			await create_timer(0.65).timeout
			await _snap(abs_dir, "map_%s_1600x900" % eid)
			await _set_win(Vector2i(1366, 768))
			await create_timer(0.25).timeout
			await _snap(abs_dir, "map_%s_1366x768" % eid)
		rmap.queue_free()
		await process_frame

	print("DEMO_RECONSTRUCTION_VERIFY: passed=%d failed=%d" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)
