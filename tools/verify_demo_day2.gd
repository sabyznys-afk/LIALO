extends SceneTree
## Day 2 Windows Demo integration test suite (exercises real public APIs, UI, save/load, comics).

const Catalog := preload("res://scripts/lialo_catalog.gd")
const Atlas := preload("res://scripts/campaign/campaign_encounter_atlas.gd")
const GlobalAtlas := preload("res://scripts/ui/global_campaign_atlas_2d.gd")
const ComicPlayer := preload("res://scripts/ui/comic_cutscene_player.gd")
const StoryData := preload("res://scripts/campaign/campaign_story_data.gd")
const SaveStore := preload("res://scripts/core/save_store.gd")

var _pass := 0
var _fail := 0

func _check(cond: bool, label: String) -> void:
	if cond:
		_pass += 1
		print("PASS: ", label)
	else:
		_fail += 1
		push_error("FAIL: " + label)

func _init() -> void:
	create_timer(45.0).timeout.connect(func(): quit(124))

	# 1-2. Real Atlas API returns Prehistory encounters
	var prv_encs := Atlas.get_era_encounters("pravek_ua")
	_check(prv_encs.size() == 5, "1. get_era_encounters('pravek_ua') returns 5 encounters")
	var e0 := Atlas.get_encounter("pravek_ua", 0)
	var e1 := Atlas.get_encounter("pravek_ua", 1)
	var e2 := Atlas.get_encounter("pravek_ua", 2)
	var e3 := Atlas.get_encounter("pravek_ua", 3)
	var e4 := Atlas.get_encounter("pravek_ua", 4)
	_check(str(e0.get("id", "")) == "PRV_01_STEPPE_THRESHOLD", "2a. get_encounter('pravek_ua', 0) returns PRV_01_STEPPE_THRESHOLD")
	_check(str(e1.get("id", "")) == "PRV_02_RIVER_CROSSING", "2b. get_encounter('pravek_ua', 1) returns PRV_02_RIVER_CROSSING")
	_check(str(e2.get("id", "")) == "PRV_03_IVORY_TRIAL", "2c. get_encounter('pravek_ua', 2) returns PRV_03_IVORY_TRIAL")
	_check(str(e3.get("id", "")) == "PRV_04_FOREST_EDGE", "2d. get_encounter('pravek_ua', 3) returns PRV_04_FOREST_EDGE")
	_check(str(e4.get("id", "")) == "PRV_05_ELDER_BOSS" and bool(e4.get("is_boss", false)), "2e. get_encounter('pravek_ua', 4) returns PRV_05_ELDER_BOSS")

	# 3-6. Legacy Egypt & Rome preserved + sequential demo unlock checks
	_check(Atlas.get_era_encounters("antika").size() == 10, "3a. Egypt still has 10 encounters")
	_check(Atlas.get_era_encounters("rim").size() == 10, "3b. Rome still has 10 encounters")
	_check(Atlas.get_all_encounters().size() == 50, "3c. Legacy get_all_encounters() remains 50")

	var fresh := {"era_cleared": {}, "gold": 40, "unlocked_cards": ["CERVEN_7", "SPEC_ORACLE"], "seen_comics": []}
	_check(GlobalAtlas._is_era_unlocked_for_ui(fresh, "pravek_ua") == true, "4a. Fresh save: UI unlocks Prehistory")
	_check(GlobalAtlas._is_era_unlocked_for_ui(fresh, "antika") == false, "4b. Fresh save: UI locks Egypt")
	_check(GlobalAtlas._is_era_unlocked_for_ui(fresh, "rim") == false, "4c. Fresh save: UI locks Rome")

	var post_prv := fresh.duplicate(true)
	(post_prv["era_cleared"] as Dictionary)["pravek_ua"] = true
	_check(GlobalAtlas._is_era_unlocked_for_ui(post_prv, "antika") == true, "5a. Clearing Prehistory unlocks Egypt in UI")
	_check(GlobalAtlas._is_era_unlocked_for_ui(post_prv, "rim") == false, "5b. Clearing Prehistory keeps Rome locked in UI")

	var post_egy := post_prv.duplicate(true)
	(post_egy["era_cleared"] as Dictionary)["antika"] = true
	_check(GlobalAtlas._is_era_unlocked_for_ui(post_egy, "rim") == true, "6. Clearing Egypt unlocks Rome in UI")

	# 7. UI ERA_SPECS puts pravek_ua -> antika -> rim in order
	var ids: Array[String] = []
	for sp in GlobalAtlas.ERA_SPECS:
		ids.append(str(sp["id"]))
	_check(ids.size() >= 3 and ids[0] == "pravek_ua" and ids[1] == "antika" and ids[2] == "rim", "7. GlobalCampaignAtlas2D ERA_SPECS starts with [pravek_ua, antika, rim]")

	# 8-11. Opening comic & placeholder policy
	_check(ComicPlayer.is_finished_demo_comic(StoryData.GLOBAL_OPENING_COMIC_ID) == true, "8. COMIC_GLOBAL_OPENING is finished autoplay comic")
	_check(ComicPlayer.is_finished_demo_comic("COMIC_PRAVEK_UA_INTRO") == false, "9. COMIC_PRAVEK_UA_INTRO stays placeholder (no autoplay)")
	_check(ComicPlayer.is_finished_demo_comic("COMIC_ERA1_INTRO") == false, "10. COMIC_ERA1_INTRO stays placeholder (no autoplay)")
	_check(ComicPlayer.is_finished_demo_comic("COMIC_ERA2_INTRO") == false, "11. COMIC_ERA2_INTRO stays placeholder (no autoplay)")

	# 12-13. Save/Load persistence round-trip — ONLY runs under isolated LIALO_TEST_PROFILE_DIR
	if OS.get_environment("LIALO_TEST_PROFILE_DIR").strip_edges().is_empty():
		_check(false, "12a. Refusing to write profile without LIALO_TEST_PROFILE_DIR set (protects developer saves)")
		print("DAY2_DEMO_VERIFY: passed=%d failed=%d" % [_pass, _fail])
		quit(1)
		return
	var test_prof := post_prv.duplicate(true)
	test_prof["gold"] = 123
	Catalog.mark_comic_seen(test_prof, StoryData.GLOBAL_OPENING_COMIC_ID)
	Catalog.save_profile(test_prof)
	var loaded := Catalog.load_profile()
	_check(Catalog.has_seen_comic(loaded, StoryData.GLOBAL_OPENING_COMIC_ID) == true, "12b. seen_comics[COMIC_GLOBAL_OPENING] persists across reload")
	_check(int(loaded.get("gold", 0)) == 123, "13a. Currency persists across reload")
	_check(GlobalAtlas._is_era_unlocked_for_ui(loaded, "antika") == true, "13b. Unlocked Egypt persists across reload")
	_check(GlobalAtlas._is_era_unlocked_for_ui(loaded, "rim") == false, "13c. Locked Rome persists across reload")

	# 14. Confirm downpour_root.gd enables COMICS_ENABLED
	var root_txt := FileAccess.get_file_as_string("res://scripts/downpour_root.gd")
	_check("const COMICS_ENABLED: bool = true" in root_txt, "14. downpour_root.gd has COMICS_ENABLED = true")

	print("DAY2_DEMO_VERIFY: passed=%d failed=%d" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)
