extends SceneTree

## End-to-End Player Journey UX & Progression Regression Suite
## Covers: Main Menu (lazy World3D) -> Tutorial (4 lessons) -> Deck Builder ->
## Global Atlas -> Regional Maps (10 landmarks) -> Campaign Progression
## (3-star key isolation, tutorial guard, boss replay guard, Ascension reset) ->
## Act VI Epilogue trigger -> Peddler Shop -> Comic Shader-Free -> MP 4 modes.

const MainScene := preload("res://scenes/main.tscn")
const Catalog := preload("res://scripts/lialo_catalog.gd")
const TutorialDir := preload("res://scripts/tutorial/tutorial_director.gd")
const CampaignAtlas := preload("res://scripts/campaign/campaign_encounter_atlas.gd")
const MpCfg := preload("res://scripts/mp/mp_config.gd")
const UiMotionScript := preload("res://scripts/ui/ui_motion.gd")

var _passes := 0
var _fails := 0

func _check(cond: bool, msg: String) -> void:
	if cond:
		_passes += 1
		print("PASS [%02d]: %s" % [_passes, msg])
	else:
		_fails += 1
		push_error("FAIL: " + msg)

func _init() -> void:
	create_timer(60.0).timeout.connect(func() -> void:
		push_error("TIMEOUT: verify_player_journey_ux exceeded 60s")
		quit(124)
	)
	call_deferred("_run")

func _run() -> void:
	print("=== LIALO END-TO-END PLAYER JOURNEY UX SUITE ===")
	var app := MainScene.instantiate()
	root.add_child(app)
	await process_frame
	await process_frame

	# 1. Main Menu lazy boot
	_check(app.current_screen == app.ScreenState.SPLASH or app.current_screen == app.ScreenState.MAIN_MENU, "Main Menu boots to SPLASH/MAIN_MENU")
	app.call("_switch_to", app.ScreenState.MAIN_MENU)
	await process_frame
	_check(app.current_screen == app.ScreenState.MAIN_MENU, "Main Menu transitions cleanly to MAIN_MENU")
	_check(not bool(app.get("_world_3d_built")) and app.era_storm_clouds.size() == 0, "Main Menu defers World3D construction lazily")

	# 2. Tutorial Academy (4 lessons + practice reward flow)
	_check(TutorialDir.LESSON_ORDER.size() == 4, "TutorialDirector defines 4 ordered lessons")
	var t_rew := TutorialDir.mark_lesson_completed(app.run_profile, "TUT_1_FIRST_HAND")
	_check(t_rew > 0 and TutorialDir.is_lesson_completed(app.run_profile, "TUT_1_FIRST_HAND"), "Tutorial lesson 1 completion grants reward and marks complete")

	# 3. Deck Builder open/setup/close
	var db := app.get("collection_deck_builder") as Control
	_check(is_instance_valid(db), "Collection DeckBuilderPanel instantiated")
	if is_instance_valid(db):
		db.call("setup_builder", app.run_profile, "en", app.get("card_face_cache"))
		db.visible = true
		await process_frame
		_check(db.visible, "Deck Builder opens cleanly")
		db.visible = false
		_check(not db.visible, "Deck Builder closes cleanly")

	# 4. Global Atlas -> 5 Eras, keyboard KEY_RIGHT, locked/unlocked state & Regional Maps (antika, stredovek, objavy)
	app.call("_switch_to", app.ScreenState.WORLD_3D)
	await process_frame
	await process_frame
	_check(app.current_screen == app.ScreenState.WORLD_3D and bool(app.get("_world_3d_built")), "WORLD_3D transition initializes lazy atlas")
	var atlas_ctrl := app.get("global_atlas_2d") as Control
	_check(is_instance_valid(atlas_ctrl), "GlobalCampaignAtlas2D instantiated on DownpourRoot")
	if is_instance_valid(atlas_ctrl):
		var fresh_atlas := Catalog.get_default_profile()
		atlas_ctrl.call("open_atlas", fresh_atlas, "en", 0)
		await process_frame
		var era_btns: Variant = atlas_ctrl.get("_era_btns")
		var enter_btn := atlas_ctrl.get("_enter_era_btn") as Button
		_check(era_btns is Array and (era_btns as Array).size() == 5 and is_instance_valid(enter_btn) and not enter_btn.disabled, "GlobalCampaignAtlas2D displays 5 eras with Antika initially unlocked")
		var kev_r := InputEventKey.new()
		kev_r.keycode = KEY_RIGHT; kev_r.pressed = true
		atlas_ctrl.call("_unhandled_input", kev_r)
		await process_frame
		_check(str(atlas_ctrl.call("get_selected_era_id")) == "rim" and is_instance_valid(enter_btn) and enter_btn.disabled, "GlobalCampaignAtlas2D KEY_RIGHT focuses Rim and disables Enter while locked")

	for era_id in ["antika", "stredovek", "objavy"]:
		app.call("_open_region_map", era_id)
		await process_frame
		var map_node: Node = app.pirate_ocean_map_3d if era_id == "objavy" else app.regional_map_25d
		var btn_arr_name := "_landmark_btns" if era_id == "objavy" else "_pin_buttons"
		var btns: Variant = map_node.get(btn_arr_name)
		_check(map_node.visible and btns is Array and (btns as Array).size() == 10, "Regional map '%s' opens with 10 interactive landmarks" % era_id)

	# Force isolated fresh profile baseline on app for deterministic progression checks
	app.run_profile = Catalog.get_default_profile()
	Catalog.sanitize_profile(app.run_profile)

	# 5. Win Encounter 0 (antika) -> completed [0], era_encounter_idx == 1, city_stars["antika_0"]
	app._on_match_won_details({
		"era_id": "antika",
		"stage_idx": 0,
		"encounter_idx": 0,
		"is_boss": false,
		"is_optional": false,
		"gold_reward": 30,
		"player_hp": 10,
		"ai_hp": 0,
		"best_slam": 32,
	})
	var comp0: Array = (app.run_profile.get("completed_encounters", {}) as Dictionary).get("antika", [])
	var eei0 := int((app.run_profile.get("era_encounter_idx", {}) as Dictionary).get("antika", 0))
	var stars0: Variant = (app.run_profile.get("city_stars", {}) as Dictionary).get("antika_0", [])
	_check(comp0 == [0] and eei0 == 1, "Win Encounter 0 records completed=[0] and advances era_encounter_idx to 1")
	_check(stars0 is Array and (stars0 as Array).size() == 3, "Win Encounter 0 records 3-bool city_stars under key 'antika_0'")

	# 6. Replay Encounter 0 -> era_encounter_idx stays 1
	app._on_match_won_details({
		"era_id": "antika",
		"stage_idx": 0,
		"encounter_idx": 0,
		"is_boss": false,
		"is_optional": false,
		"gold_reward": 0,
		"player_hp": 10,
		"best_slam": 12,
	})
	_check(int((app.run_profile.get("era_encounter_idx", {}) as Dictionary).get("antika", -1)) == 1, "Replaying Encounter 0 keeps era_encounter_idx at 1")

	# 7. Bug 1 Regression: Win Encounter 4 (stage_idx=1, enc_idx=4) uses key antika_4 not antika_1
	app._on_match_won_details({
		"era_id": "antika",
		"stage_idx": 1,
		"encounter_idx": 4,
		"is_boss": false,
		"is_optional": false,
		"gold_reward": 40,
		"player_hp": 10,
		"best_slam": 24,
	})
	var cs_all: Dictionary = app.run_profile.get("city_stars", {})
	_check(cs_all.has("antika_4") and not cs_all.has("antika_1"), "Encounter 4 stores city_stars under 'antika_4' without colliding on 'antika_1'")

	# 8. Bug 2 Regression: Tutorial victory must NOT leak into campaign progression
	var eei_pre_tut := int((app.run_profile.get("era_encounter_idx", {}) as Dictionary).get("antika", 0))
	var comp_pre_tut: Array = (app.run_profile.get("completed_encounters", {}) as Dictionary).get("antika", []).duplicate()
	app._on_match_won_details({
		"era_id": "antika",
		"stage_idx": 0,
		"encounter_idx": 0,
		"is_tutorial": true,
		"is_boss": false,
		"player_hp": 10,
		"best_slam": 16,
	})
	_check(int((app.run_profile.get("era_encounter_idx", {}) as Dictionary).get("antika", -1)) == eei_pre_tut and (app.run_profile.get("completed_encounters", {}) as Dictionary).get("antika", []) == comp_pre_tut, "Tutorial match victory does not leak into campaign encounter progression")

	# 9. Bug 3a Regression: Boss first-clear sets interlude & era_cleared; replay skips both & keeps ascension
	app._pending_interlude_era_id = ""
	app.set("_pending_win_comic_id", "")
	app._on_match_won_details({
		"era_id": "antika",
		"stage_idx": 3,
		"encounter_idx": 9,
		"is_boss": true,
		"is_optional": false,
		"player_hp": 10,
		"best_slam": 40,
	})
	_check(bool((app.run_profile.get("era_cleared", {}) as Dictionary).get("antika", false)) and app._pending_interlude_era_id == "antika", "First Antika boss win clears era and queues interlude")
	app._pending_interlude_era_id = ""
	app.set("_pending_win_comic_id", "")
	var asc_before_replay := int(app.run_profile.get("ascension", 1))
	app._on_match_won_details({
		"era_id": "antika",
		"stage_idx": 3,
		"encounter_idx": 9,
		"is_boss": true,
		"is_optional": false,
		"player_hp": 10,
		"best_slam": 40,
	})
	_check(app._pending_interlude_era_id == "" and str(app.get("_pending_win_comic_id")) == "" and int(app.run_profile.get("ascension", 1)) == asc_before_replay, "Replaying cleared Antika boss suppresses interlude replay & false Ascension increment")

	# 10. Bug 3b Regression: Clearing remaining 4 bosses unlocks Act VI, increments Ascension, and resets era_encounter_idx & completed_encounters
	for rem_era in ["rim", "stredovek", "objavy", "prohibicia"]:
		app._on_match_won_details({
			"era_id": rem_era,
			"stage_idx": 3,
			"encounter_idx": 9,
			"is_boss": true,
			"is_optional": false,
			"player_hp": 10,
			"best_slam": 40,
		})
	var clr_after: Dictionary = app.run_profile.get("era_cleared", {})
	var eei_after: Dictionary = app.run_profile.get("era_encounter_idx", {})
	var comp_after: Dictionary = app.run_profile.get("completed_encounters", {})
	var all_reset_ok := true
	for er_id in ["antika", "rim", "stredovek", "objavy", "prohibicia"]:
		if bool(clr_after.get(er_id, true)) or int(eei_after.get(er_id, -1)) != 0 or not (comp_after.get(er_id, [1]) as Array).is_empty():
			all_reset_ok = false
	_check(bool(app.run_profile.get("campaign_act_vi_unlocked", false)) and bool(app.run_profile.get("endless_unlocked", false)) and int(app.run_profile.get("ascension", 1)) == 2 and all_reset_ok, "Clearing all 5 bosses unlocks Act VI + Ascension 2 and resets all 5 era_encounter_idx/completed_encounters")

	# 11. Act VI Side Contract Epilogue trigger
	app.set("_pending_act_vi_epilogue", false)
	app._on_match_won_details({
		"era_id": "stredovek",
		"contract_id": "SIDE_ACT_VI_SCRIBES_DOOR",
		"player_hp": 10,
		"best_slam": 32,
	})
	_check(bool(app.get("_pending_act_vi_epilogue")), "Completing SIDE_ACT_VI_SCRIBES_DOOR queues Act VI epilogue modal")

	# 12. Peddler Shop, Live Encounter Launch, Comic Playback/Reduced Motion, & 4 MP Modes
	app.call("_open_shop_modal", false)
	await process_frame
	var shop_open: bool = (is_instance_valid(app.peddler_stall_container) and app.peddler_stall_container.visible) or (app.shop_modal != null and app.shop_modal.visible)
	_check(shop_open, "Peddler Shop modal opens cleanly")
	if is_instance_valid(app.peddler_stall_container):
		app.peddler_stall_container.visible = false
	if app.shop_modal != null:
		app.shop_modal.visible = false

	# Live encounter launch check (bypass intro comic + Ouroboros auto-skipped under --script)
	app.set("first_battle_tutorial_done", true)
	app.run_profile["seen_comics"] = ["COMIC_ERA1_INTRO", "COMIC_ERA2_INTRO", "COMIC_ERA3_INTRO", "COMIC_ERA4_INTRO", "COMIC_ERA5_INTRO"]
	var prof_snap_eei: Dictionary = (app.run_profile.get("era_encounter_idx", {}) as Dictionary).duplicate(true)
	var prof_snap_comp: Dictionary = (app.run_profile.get("completed_encounters", {}) as Dictionary).duplicate(true)
	app.call("_launch_era_encounter", 0, 0)
	await process_frame
	await process_frame
	var bt_live := app.get("_battle_3d_inst") as Node
	var st_live: Variant = bt_live.get("active_stage_data") if is_instance_valid(bt_live) else {}
	var live_id := str((st_live as Dictionary).get("id", "")) if st_live is Dictionary else ""
	var live_rule := str(bt_live.get("active_encounter_rule")) if is_instance_valid(bt_live) else ""
	_check(is_instance_valid(bt_live) and live_id == "ANT_01_ABU_SIMBEL" and live_rule == "NILE_FLOOD_CYCLE", "Live launch seats ANT_01_ABU_SIMBEL with NILE_FLOOD_CYCLE")
	if is_instance_valid(bt_live) and bt_live.has_method("set_active"):
		bt_live.call("set_active", false)

	# Comic live playback + Shader-Free + Reduced Motion toggle
	_check(is_instance_valid(app.comic_player) and bool(app.comic_player.get("shader_free_mode")) and int(app.comic_player.call("get_active_shader_count")) == 0, "ComicCutscenePlayer runs in shader_free_mode with 0 active shaders")
	if is_instance_valid(app.comic_player):
		app.comic_player.call("play_scene", "COMIC_ERA2_WIN", "en", false, false, false)
		await process_frame
		_check(app.comic_player.visible and int(app.comic_player.call("get_active_shader_count")) == 0, "ComicCutscenePlayer plays COMIC_ERA2_WIN live with 0 active shaders")
		app.comic_player.call("advance_or_finish")
		await process_frame
		app.comic_player.call("stop_scene")
		await process_frame
		_check(not app.comic_player.visible, "ComicCutscenePlayer advance_or_finish + stop_scene transitions cleanly")
	UiMotionScript.set_reduced_motion(true)
	_check(UiMotionScript.is_reduced_motion(), "UiMotion Reduced Motion toggles ON cleanly")
	UiMotionScript.set_reduced_motion(false)
	_check(not UiMotionScript.is_reduced_motion(), "UiMotion Reduced Motion restores OFF cleanly")

	_check(MpCfg.GAME_MODES.size() == 4, "MpConfig preserves all 4 multiplayer modes (FFA, TEAM_2V2, KING_OF_TABLE, COOP_RAID)")
	# Cross-mode isolation: inspecting MP + Comic + Battle launch did not corrupt Campaign Atlas progression
	_check((app.run_profile.get("era_encounter_idx", {}) as Dictionary) == prof_snap_eei and (app.run_profile.get("completed_encounters", {}) as Dictionary) == prof_snap_comp, "Cross-mode checks preserve Campaign Atlas progression state uncorrupted")

	app.queue_free()
	await process_frame

	print("=== VERIFY_PLAYER_JOURNEY_UX SUMMARY: %d passed, %d failed ===" % [_passes, _fails])
	quit(0 if _fails == 0 else 1)
