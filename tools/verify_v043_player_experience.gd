extends SceneTree
## LIALO v0.4.3 — Player Experience, Interactive Onboarding & Gameplay Polish Verification Suite.
## Exercises SaveStore isolation, 4 interactive TutorialDirector lessons, TutorialAcademyModal,
## redesigned DeckBuilderPanel (presets, card guide, validity, Practice Duel signal, zero fake score),
## CampaignStopProfiles/CampaignExpansionData bug fixes, BUG-006 audio routing, UiMotion, and ResourceStreamer.

const Catalog := preload("res://scripts/lialo_catalog.gd")
const SaveStore := preload("res://scripts/core/save_store.gd")
const TutorialDirector := preload("res://scripts/tutorial/tutorial_director.gd")
const TutorialAcademyModal := preload("res://scripts/ui/tutorial_academy_modal.gd")
const DeckBuilderPanel := preload("res://scripts/ui/deck_builder_panel.gd")
const CampaignStopProfiles := preload("res://scripts/campaign/campaign_stop_profiles.gd")
const CampaignExpansionData := preload("res://scripts/campaign/campaign_expansion_data.gd")
const UiMotion := preload("res://scripts/ui/ui_motion.gd")
const LobbyOptions3D := preload("res://scripts/lobby_options_3d.gd")

var _passed: int = 0
var _failed: int = 0
var _failures: Array[String] = []


func _check(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		_failures.append(label)
		push_error("[VERIFY_V043 FAIL] " + label)


func _initialize() -> void:
	print("=== LIALO v0.4.3 Player Experience Verification Suite ===")
	var watchdog := create_timer(60.0)
	watchdog.timeout.connect(func() -> void:
		push_error("TIMEOUT: verify_v043_player_experience exceeded 60s")
		quit(2)
	)
	call_deferred("_run_all")


func _run_all() -> void:
	_test_version_and_save_isolation()
	_test_tutorial_director_and_academy()
	_test_deck_builder_redesign()
	_test_bug_004_005_006_007_fixes()
	_test_ui_motion_and_resource_streamer()

	print("VERIFY_V043_SUMMARY: %d passed, %d failed" % [_passed, _failed])
	if _failed > 0:
		for f in _failures:
			print("  FAIL: " + f)
		quit(1)
	else:
		print("VERIFY_V043_PLAYER_EXPERIENCE_ALL_PASSED")
		quit(0)


func _test_version_and_save_isolation() -> void:
	_check(Catalog.ALPHA_VERSION.contains("v0.4.3") or Catalog.ALPHA_VERSION.contains("v0.5.0"), "Catalog.ALPHA_VERSION updated to %s" % Catalog.ALPHA_VERSION)
	var env_dir := OS.get_environment("LIALO_TEST_PROFILE_DIR").strip_edges()
	if env_dir != "":
		var resolved := SaveStore.resolve_path("user://lialo_profile.cfg")
		var norm_env := env_dir.replace("\\", "/")
		_check(resolved.begins_with(norm_env), "SaveStore.resolve_path redirects user:// into LIALO_TEST_PROFILE_DIR")
	else:
		var resolved_def := SaveStore.resolve_path("user://lialo_profile.cfg")
		_check(resolved_def == "user://lialo_profile.cfg", "SaveStore.resolve_path preserves user:// when env unset")


func _test_tutorial_director_and_academy() -> void:
	_check(TutorialDirector.LESSON_ORDER.size() == 4, "TutorialDirector has 4 progressive lessons")
	_check(TutorialDirector.LESSON_ORDER == ["TUT_1_FIRST_HAND", "TUT_2_POWER_SPECIALS", "TUT_3_COMBOS_SCORING", "TUT_4_FIRST_DECK"], "LESSON_ORDER matches v0.4.3 syllabus")

	var cat_en := TutorialDirector.get_lesson_catalog("en")
	var cat_cs := TutorialDirector.get_lesson_catalog("cs")
	_check(cat_en.size() == 4 and cat_cs.size() == 4, "Tutorial catalog has 4 localized entries")
	_check(TutorialDirector.get_lesson_meta("PRACTICE_DUEL", "en").get("id", "") == "PRACTICE_DUEL", "PRACTICE_DUEL metadata resolves cleanly")

	# Reactive interactive validation in Lesson 1
	var td := TutorialDirector.new()
	td.start_lesson("TUT_1_FIRST_HAND")
	_check(td.get_step_count() == 4, "Lesson 1 has 4 interactive steps")

	var bad_draw := td.validate_attempt({"action": "draw_card"}, "en")
	_check(not bool(bad_draw.get("accepted", true)), "Lesson 1 Step 0 rejects premature draw")
	_check(str(bad_draw.get("nudge_body", "")).length() > 10, "Lesson 1 Step 0 provides actionable nudge copy")
	_check(not td.hint_shown, "Hint remains hidden after 1 mistake")

	var bad_card := td.validate_attempt({"action": "play_card", "playable": true, "rank": "7"}, "en")
	_check(not bool(bad_card.get("accepted", true)), "Lesson 1 Step 0 rejects off-lesson card")
	_check(td.hint_shown, "Auto-hint activates gracefully after 2 mistakes")

	var good_ten := td.validate_attempt({"action": "play_card", "playable": true, "rank": "10"}, "en")
	_check(bool(good_ten.get("accepted", false)), "Lesson 1 Step 0 accepts valid ♥ Ten match")

	# Lesson 2 Tactical choice differentiation
	td.start_lesson("TUT_2_POWER_SPECIALS")
	td.current_step_idx = 2
	var pick_eight := td.validate_attempt({"action": "play_card", "playable": true, "rank": "8"}, "en")
	_check(bool(pick_eight.get("accepted", false)), "Lesson 2 Step 2 accepts Knight 8 tactical choice")
	var sum_8 := td.get_tactical_choice_summary("en")
	var pick_ten := td.validate_attempt({"action": "play_card", "playable": true, "rank": "10"}, "en")
	_check(bool(pick_ten.get("accepted", false)), "Lesson 2 Step 2 also accepts Merchant 10 tactical choice")
	var sum_10 := td.get_tactical_choice_summary("en")
	_check(str(sum_8.get("title", "")) != str(sum_10.get("title", "")), "Tactical choice summary explains 8 vs 10 difference")

	# Persistence & one-time reward guard
	var prof := {"gold": 80}
	_check(TutorialDirector.get_next_recommended_lesson(prof) == "TUT_1_FIRST_HAND", "Fresh profile recommends Lesson 1")
	var g1 := TutorialDirector.mark_lesson_completed(prof, "TUT_1_FIRST_HAND")
	var g1_dup := TutorialDirector.mark_lesson_completed(prof, "TUT_1_FIRST_HAND")
	_check(g1 == 25 and g1_dup == 0, "Lesson reward granted once (25g) and guarded on replay")
	_check(int(prof.get("gold", 0)) == 105, "Profile gold incremented to 105 after Lesson 1")
	_check(TutorialDirector.get_next_recommended_lesson(prof) == "TUT_2_POWER_SPECIALS", "After Lesson 1, recommends Lesson 2")
	TutorialDirector.mark_lesson_completed(prof, "TUT_4_FIRST_DECK")
	_check(bool(prof.get("deck_builder_tutorial_done", false)), "Lesson 4 completion persists deck_builder_tutorial_done")

	# TutorialAcademyModal instantiation
	var modal := TutorialAcademyModal.new()
	root.add_child(modal)
	_check(modal.has_signal("lesson_selected") and modal.has_signal("skip_tutorials_requested"), "TutorialAcademyModal signals exist")
	modal.open_academy(prof, "en", true)
	_check(modal.visible, "TutorialAcademyModal opens visibly")
	modal.queue_free()


func _test_deck_builder_redesign() -> void:
	_check(DeckBuilderPanel.BEGINNER_PRESETS.size() >= 3, "DeckBuilderPanel exposes >= 3 Beginner Presets")
	var prof := Catalog.get_default_profile()
	prof["gold"] = 120
	var db := DeckBuilderPanel.new()
	root.add_child(db)
	_check(db.has_signal("practice_duel_requested"), "DeckBuilderPanel exposes practice_duel_requested signal")
	_check(db.has_method("start_guided_lesson_4"), "DeckBuilderPanel exposes start_guided_lesson_4 method")

	for lang in ["en", "cs"]:
		db.setup_builder(prof, lang)
		var labels := _collect_label_texts(db)
		var joined := "\n".join(labels)
		if lang == "en":
			_check(joined.contains("1. Archetype") and joined.contains("2. Class") and joined.contains("3. Power Cards") and joined.contains("4. Relics") and joined.contains("5. Seal & Done"), "DeckBuilder 5-Step Wizard tabs visible in EN")
			_check(joined.contains("Step 1 / 5") or joined.contains("Step 1 of 5") or joined.contains("Archetype:"), "DeckBuilder wizard progress & summary visible in EN")
		_check(not joined.contains("Power Score"), "DeckBuilder removes confusing fake numeric Power Score")

	db.start_guided_lesson_4("en")
	db.queue_free()


func _collect_label_texts(node: Node) -> Array[String]:
	var out: Array[String] = []
	if node is Label:
		out.append((node as Label).text)
	elif node is Button:
		out.append((node as Button).text)
	elif node is RichTextLabel:
		out.append((node as RichTextLabel).text)
	for c in node.get_children():
		out.append_array(_collect_label_texts(c))
	return out


func _test_bug_004_005_006_007_fixes() -> void:
	# BUG-004: Main campaign stops clear redundant npc_personality tag + align rim:2 and prohibicia:2
	for era_id in ["antika", "rim", "stredovek", "objavy", "prohibicia"]:
		for st_idx in range(4):
			var sp := CampaignStopProfiles.get_stop_profile(era_id, st_idx)
			_check(not sp.is_empty(), "Stop profile exists: %s:%d" % [era_id, st_idx])
			_check(str(sp.get("npc_personality", "")) == "", "BUG-004: Main stop %s:%d omits redundant npc_personality subtitle" % [era_id, st_idx])
	_check(str(CampaignStopProfiles.get_stop_profile("rim", 2).get("encounter_rule", "")) == "TESTUDO_PHALANX", "rim:2 rule aligned to TESTUDO_PHALANX")
	_check(str(CampaignStopProfiles.get_stop_profile("prohibicia", 2).get("encounter_rule", "")) == "CELLBLOCK_LOCKDOWN", "prohibicia:2 rule aligned to CELLBLOCK_LOCKDOWN")

	# BUG-005: Tavern event non-repeat & mark seen once
	var ev_prof := {"gold": 100, "hp_bonus": 0, "campaign_events_seen": [], "faction_rep": {}}
	var ev1 := CampaignExpansionData.get_next_unseen_event_for_era("antika", ev_prof)
	_check(not ev1.is_empty(), "First tavern event exists for antika")
	var ev1_id := str(ev1.get("id", ""))
	CampaignExpansionData.apply_event_choice(ev_prof, ev1_id, 0)
	var seen_arr: Array = ev_prof.get("campaign_events_seen", [])
	_check(ev1_id in seen_arr, "BUG-005: Choosing event marks id in campaign_events_seen")
	var next_unseen := CampaignExpansionData.get_next_unseen_event_for_era("antika", ev_prof)
	_check(str(next_unseen.get("id", "")) != ev1_id, "BUG-005: Next unseen tavern event does not endlessly repeat same id")

	# BUG-006 & M5 Audio cleanup: removed Nov-24 Suno files absent, all 13 kept stems exist
	_check(not FileAccess.file_exists("res://assets/audio/bgm_battle_intense.mp3"), "M5: bgm_battle_intense.mp3 removed")
	_check(not FileAccess.file_exists("res://assets/audio/sfx_loading_snake.mp3"), "M5: sfx_loading_snake.mp3 removed")
	for stem in [
		"bgm_lobby_znelka.mp3",
		"bgm_campaign_map.mp3",
		"bgm_battle_calm.mp3",
		"bgm_battle_epic.mp3",
		"bgm_boss_final.mp3",
		"bgm_defeat_gallows.mp3",
		"bgm_era1_egypt.mp3",
		"bgm_era2_rome.mp3",
		"bgm_era3_bohemia.mp3",
		"bgm_era4_pirates.mp3",
		"bgm_era5_chicago.mp3",
		"amb_tavern.wav",
	]:
		_check(FileAccess.file_exists("res://assets/audio/" + stem), "M5 audio asset exists: " + stem)

	# Verify BUG-006 is_boss_stage no longer flags stage 0 with encounter_rule != ""
	var root_src := FileAccess.get_file_as_string("res://scripts/downpour_root.gd")
	_check(root_src.contains("stage_idx\", 0)) >= 3"), "BUG-006: downpour_root is_boss_stage checks stage_idx >= 3 so Era BGMs play on stages 0-2")
	_check(not root_src.contains("bgm_peddler_shop"), "M5: Broken stem bgm_peddler_shop replaced in downpour_root.gd")
	_check(not root_src.contains("bgm_comic_lore"), "M5: Broken stem bgm_comic_lore replaced in downpour_root.gd")
	_check(not root_src.contains("bgm_victory_chalice"), "M5: Broken stem bgm_victory_chalice replaced in downpour_root.gd")


func _test_ui_motion_and_resource_streamer() -> void:
	UiMotion.set_reduced_motion(true)
	_check(UiMotion.is_reduced_motion(), "UiMotion.set_reduced_motion(true) toggles reduced motion state")
	UiMotion.set_reduced_motion(false)
	_check(not UiMotion.is_reduced_motion(), "UiMotion.set_reduced_motion(false) restores full motion")

	var opt_src := FileAccess.get_file_as_string("res://scripts/lobby_options_3d.gd")
	_check(opt_src.contains("reduced_motion"), "LobbyOptions3D exposes reduced_motion setting")

	var rs_src := FileAccess.get_file_as_string("res://scripts/core/resource_streamer.gd")
	_check(not rs_src.contains("begins_with(\"exp_\")"), "ResourceStreamer removes exp_ cache eviction exemption")
