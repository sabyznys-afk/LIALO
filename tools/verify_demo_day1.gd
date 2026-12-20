extends SceneTree
## Day 1 Windows Demo verification: Prehistory integration, sequential unlocks & comic policy.

const Catalog := preload("res://scripts/lialo_catalog.gd")
const Atlas := preload("res://scripts/campaign/campaign_encounter_atlas.gd")
const ComicPlayer := preload("res://scripts/ui/comic_cutscene_player.gd")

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
	create_timer(30.0).timeout.connect(func(): quit(124))
	_check(Catalog.DEMO_CAMPAIGN_ORDER == ["pravek_ua", "antika", "rim"], "DEMO_CAMPAIGN_ORDER is [pravek_ua, antika, rim]")
	_check(Catalog.ERA_BASE_TARGETS.has("pravek_ua"), "ERA_BASE_TARGETS has pravek_ua")
	_check(Catalog.CLASSIC_BASE_TARGETS.has("pravek_ua"), "CLASSIC_BASE_TARGETS has pravek_ua")
	_check(Catalog.CAMPAIGN_UNLOCK_LADDER.has("pravek_ua"), "CAMPAIGN_UNLOCK_LADDER has pravek_ua")

	var fresh_prof := {"era_cleared": {}}
	_check(Catalog.is_demo_era_unlocked(fresh_prof, "pravek_ua") == true, "Fresh save: pravek_ua unlocked")
	_check(Catalog.is_demo_era_unlocked(fresh_prof, "antika") == false, "Fresh save: antika locked")
	_check(Catalog.is_demo_era_unlocked(fresh_prof, "rim") == false, "Fresh save: rim locked")

	var after_pravek := {"era_cleared": {"pravek_ua": true}}
	_check(Catalog.is_demo_era_unlocked(after_pravek, "antika") == true, "After pravek_ua clear: antika unlocked")
	_check(Catalog.is_demo_era_unlocked(after_pravek, "rim") == false, "After pravek_ua clear: rim still locked")

	var after_egypt := {"era_cleared": {"pravek_ua": true, "antika": true}}
	_check(Catalog.is_demo_era_unlocked(after_egypt, "rim") == true, "After antika clear: rim unlocked")

	var prv_list: Array = Atlas.DEMO_ENCOUNTERS_BY_ERA.get("pravek_ua", [])
	_check(prv_list.size() == 5, "DEMO_ENCOUNTERS_BY_ERA[pravek_ua] has 5 encounters")
	_check(bool(prv_list[4].get("is_boss", false)) == true, "PRV_05_ELDER_BOSS marked is_boss=true")

	_check(ComicPlayer.is_finished_demo_comic("COMIC_GLOBAL_OPENING") == true, "COMIC_GLOBAL_OPENING marked finished")
	_check(ComicPlayer.is_finished_demo_comic("COMIC_PRAVEK_UA_INTRO") == false, "COMIC_PRAVEK_UA_INTRO marked unfinished/placeholder")
	_check(ComicPlayer.is_finished_demo_comic("COMIC_ERA1_INTRO") == false, "COMIC_ERA1_INTRO marked unfinished/placeholder")
	_check(ComicPlayer.is_finished_demo_comic("COMIC_ERA2_INTRO") == false, "COMIC_ERA2_INTRO marked unfinished/placeholder")

	print("DAY1_DEMO_VERIFY: passed=%d failed=%d" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)
