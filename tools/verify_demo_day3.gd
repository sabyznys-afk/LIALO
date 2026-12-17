extends SceneTree
## Day 3 Windows Demo final verification suite (isolated profile safe).

const Catalog := preload("res://scripts/lialo_catalog.gd")
const Atlas := preload("res://scripts/campaign/campaign_encounter_atlas.gd")
const GlobalAtlas := preload("res://scripts/ui/global_campaign_atlas_2d.gd")
const ComicPlayer := preload("res://scripts/ui/comic_cutscene_player.gd")
const StoryData := preload("res://scripts/campaign/campaign_story_data.gd")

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

	# 1. Exactly 3 campaigns exposed in demo mode
	var active_specs: Array = GlobalAtlas.get_active_era_specs()
	_check(active_specs.size() == 3, "1. Demo UI exposes exactly 3 campaigns (got %d)" % active_specs.size())

	# 2. Demo campaign order is exact
	var ids: Array[String] = []
	for sp in active_specs:
		ids.append(str(sp["id"]))
	_check(ids == ["pravek_ua", "antika", "rim"], "2. Demo campaign order is [pravek_ua, antika, rim]")

	# 3-6. Exact encounter counts & dynamic total = 23
	var prv_n := Atlas.get_era_encounters("pravek_ua").size()
	var egy_n := Atlas.get_era_encounters("antika").size()
	var rom_n := Atlas.get_era_encounters("rim").size()
	_check(prv_n == 3, "3. Prehistory has 3 encounters")
	_check(egy_n == 10, "4. Egypt has 10 encounters")
	_check(rom_n == 10, "5. Rome has 10 encounters")
	_check(GlobalAtlas.get_total_active_encounters() == 23, "6. Dynamic total demo encounters == 23")

	# 7. Dynamic denominator matches sum of individual encounter lists
	_check(GlobalAtlas.get_total_active_encounters() == (prv_n + egy_n + rom_n), "7. Dynamic denominator equals sum(3+10+10)")

	# 8. Sequential campaign unlocking
	var fresh := {"era_cleared": {}}
	_check(GlobalAtlas._is_era_unlocked_for_ui(fresh, "pravek_ua") == true, "8a. Fresh: Prehistory unlocked")
	_check(GlobalAtlas._is_era_unlocked_for_ui(fresh, "antika") == false, "8b. Fresh: Egypt locked")
	_check(GlobalAtlas._is_era_unlocked_for_ui(fresh, "rim") == false, "8c. Fresh: Rome locked")

	var post_prv := {"era_cleared": {"pravek_ua": true}}
	_check(GlobalAtlas._is_era_unlocked_for_ui(post_prv, "antika") == true, "8d. Post-Prehistory: Egypt unlocked")
	_check(GlobalAtlas._is_era_unlocked_for_ui(post_prv, "rim") == false, "8e. Post-Prehistory: Rome locked")

	var post_egy := {"era_cleared": {"pravek_ua": true, "antika": true}}
	_check(GlobalAtlas._is_era_unlocked_for_ui(post_egy, "rim") == true, "8f. Post-Egypt: Rome unlocked")

	# 9. Later legacy campaigns CANNOT be launched through demo UI even if cleared
	var all_cleared := {"era_cleared": {"pravek_ua": true, "antika": true, "rim": true, "stredovek": true, "objavy": true}}
	_check(GlobalAtlas._is_era_unlocked_for_ui(all_cleared, "stredovek") == false, "9a. Legacy Medieval blocked in demo UI")
	_check(GlobalAtlas._is_era_unlocked_for_ui(all_cleared, "objavy") == false, "9b. Legacy Piracy blocked in demo UI")
	_check(GlobalAtlas._is_era_unlocked_for_ui(all_cleared, "prohibicia") == false, "9c. Legacy Prohibition blocked in demo UI")

	# 10. Save safety: verify_demo_day2 refuses to write without LIALO_TEST_PROFILE_DIR
	var d2_txt := FileAccess.get_file_as_string("res://tools/verify_demo_day2.gd")
	_check("LIALO_TEST_PROFILE_DIR" in d2_txt, "10. verify_demo_day2 enforces LIALO_TEST_PROFILE_DIR guard")

	# 11. Comic policy intact
	_check(ComicPlayer.is_finished_demo_comic(StoryData.GLOBAL_OPENING_COMIC_ID) == true, "11a. COMIC_GLOBAL_OPENING finished")
	_check(ComicPlayer.is_finished_demo_comic("COMIC_PRAVEK_UA_INTRO") == false, "11b. COMIC_PRAVEK_UA_INTRO placeholder")
	_check(ComicPlayer.is_finished_demo_comic("COMIC_ERA1_INTRO") == false, "11c. COMIC_ERA1_INTRO placeholder")
	_check(ComicPlayer.is_finished_demo_comic("COMIC_ERA2_INTRO") == false, "11d. COMIC_ERA2_INTRO placeholder")

	# 12. Real Atlas API intact
	_check(str(Atlas.get_encounter("pravek_ua", 2).get("id", "")) == "PRV_03_ELDER_BOSS", "12a. Atlas returns PRV_03_ELDER_BOSS")
	_check(Atlas.get_all_encounters().size() == 50, "12b. Legacy get_all_encounters() remains 50")

	print("DAY3_DEMO_VERIFY: passed=%d failed=%d" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)
