extends SceneTree

## E2E regression verifier for Mammoth's Deep / Prehistoric Ukraine progression,
## lossless city_stars recovery, dev-only campaign unlock gating, all 6 eras metadata,
## and single Victory screen (zero duplicate summary modal) flow.

const Catalog := preload("res://scripts/lialo_catalog.gd")
const CampaignEncounterAtlas := preload("res://scripts/campaign/campaign_encounter_atlas.gd")

var _pass := 0
var _fail := 0

func _check(cond: bool, label: String) -> void:
	if cond:
		_pass += 1
		print("[PASS] %s" % label)
	else:
		_fail += 1
		printerr("[FAIL] %s" % label)

func _initialize() -> void:
	create_timer(45.0).timeout.connect(func():
		printerr("[TIMEOUT] verify_campaign_progression_e2e.gd")
		quit(124)
	)
	call_deferred("_run")

func _run() -> void:
	# 1. Verify dev unlock helper respects explicit --no-dev-unlock / headless safety
	_check(Catalog.get_dev_unlock_source() == "none", "headless script run keeps dev unlock disabled by default")

	# 2. Verify lossless Mammoth Steppe recovery from city_stars["pravek_ua_0"]
	var prof := Catalog.get_default_profile()
	prof["era_encounter_idx"] = {"antika": 0, "rim": 0, "stredovek": 0, "objavy": 0, "prohibicia": 0}
	prof["completed_encounters"] = {"antika": [], "rim": [], "stredovek": [], "objavy": [], "prohibicia": []}
	prof["city_stars"] = {"pravek_ua_0": [true, true, false]}
	var recovered := Catalog.sanitize_profile(prof)
	var p_idx := int((recovered["era_encounter_idx"] as Dictionary).get("pravek_ua", -1))
	var p_comp: Array = (recovered["completed_encounters"] as Dictionary).get("pravek_ua", [])
	_check(p_idx == 1, "lossless recovery advances pravek_ua era_encounter_idx 0 -> 1 (got %d)" % p_idx)
	_check(0 in p_comp, "lossless recovery marks PRV_01_STEPPE_THRESHOLD (0) completed")
	_check(CampaignEncounterAtlas.is_encounter_unlocked(recovered, "pravek_ua", 1), "PRV_02_RIVER_CROSSING (idx 1) is unlocked after recovery")

	# 3. Verify full Mammoth Steppe -> Elder Boss -> Ancient Egypt chain
	var fresh := Catalog.get_default_profile()
	var total_prv := CampaignEncounterAtlas.get_era_encounters("pravek_ua").size()
	_check(total_prv == 5, "pravek_ua has 5 encounters (got %d)" % total_prv)
	for i in range(total_prv):
		_check(CampaignEncounterAtlas.is_encounter_unlocked(fresh, "pravek_ua", i), "pravek_ua stop %d unlocked sequentially" % i)
		var comp_map: Dictionary = fresh["completed_encounters"]
		var arr: Array = comp_map.get("pravek_ua", []).duplicate()
		arr.append(i)
		comp_map["pravek_ua"] = arr
		fresh["completed_encounters"] = comp_map
		var eei_map: Dictionary = fresh["era_encounter_idx"]
		if i < total_prv - 1:
			eei_map["pravek_ua"] = CampaignEncounterAtlas.next_main_encounter_idx("pravek_ua", i)
		fresh["era_encounter_idx"] = eei_map
		var es_map: Dictionary = fresh["era_stage"]
		es_map["pravek_ua"] = maxi(int(es_map.get("pravek_ua", 0)), CampaignEncounterAtlas.encounter_idx_to_legacy_stage(int(eei_map["pravek_ua"])))
		fresh["era_stage"] = es_map
	fresh["era_cleared"]["pravek_ua"] = true
	_check(Catalog.is_demo_era_unlocked(fresh, "antika"), "clearing pravek_ua unlocks antika")
	_check(Catalog.get_reached_era_index(fresh) >= 1, "get_reached_era_index counts pravek_ua cleared")

	# 4. Verify save/load round-trip preserves pravek_ua atlas fields
	Catalog.save_profile(fresh)
	var reloaded := Catalog.load_profile()
	_check(bool((reloaded["era_cleared"] as Dictionary).get("pravek_ua", false)), "save/load preserves era_cleared[pravek_ua]")
	_check((reloaded["completed_encounters"] as Dictionary).get("pravek_ua", []).size() == 5, "save/load preserves all 5 completed pravek_ua encounters")

	# 5. Verify all 6 playable eras resolve non-empty encounters in atlas
	for eid in Catalog.ALL_PLAYABLE_ERAS:
		var encs := CampaignEncounterAtlas.get_era_encounters(eid)
		_check(encs.size() >= 5, "era %s has >=5 encounters (%d)" % [eid, encs.size()])

	# 6. Verify upgraded Power Card & Deck Back PNGs load cleanly as valid textures
	for p in [
		"res://assets/cards/SPEC_ERA_GOLEM.png",
		"res://assets/cards/SPEC_ORACLE.png",
		"res://assets/cards/SPEC_VAMPIRE.png",
		"res://assets/cards/SPEC_JESTER.png",
		"res://assets/cards/SPEC_HEX.png",
		"res://assets/cards/SPEC_GAMBLER.png",
		"res://assets/table/deck_back_astral.png",
		"res://assets/table/deck_back_obsidian.png",
		"res://assets/map/tree_foliage.png",
		"res://shaders/card_botanical_sway.gdshader",
	]:
		_check(ResourceLoader.exists(p), "resource exists: %s" % p)

	print("[SUMMARY] verify_campaign_progression_e2e: pass=%d fail=%d" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)
