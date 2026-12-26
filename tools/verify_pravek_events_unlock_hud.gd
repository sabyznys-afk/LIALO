extends SceneTree

const Catalog = preload("res://scripts/lialo_catalog.gd")
const CampaignEncounterAtlas = preload("res://scripts/campaign/campaign_encounter_atlas.gd")
const CampaignEventDirector = preload("res://scripts/campaign/campaign_event_director.gd")
const CampaignExpansionData = preload("res://scripts/campaign/campaign_expansion_data.gd")
const GlobalWorldGlobe3D = preload("res://scripts/ui/global_world_globe_3d.gd")
const RegionalMap25D = preload("res://scripts/ui/regional_map_25d.gd")

var _passed: int = 0
var _failed: int = 0

func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("[PASS] %s" % msg)
	else:
		_failed += 1
		push_error("[FAIL] %s" % msg)

func _init() -> void:
	create_timer(60.0).timeout.connect(func() -> void:
		push_error("[TIMEOUT] verify_pravek_events_unlock_hud timed out")
		quit(124)
	)
	call_deferred("_run_all")

func _run_all() -> void:
	var dev_on := Catalog.is_dev_unlock_all_campaigns_enabled()
	print("[INFO] dev_unlock_active=%s source=%s" % [str(dev_on), Catalog.get_dev_unlock_source()])
	print("[INFO] profile_dir=%s" % OS.get_environment("LIALO_TEST_PROFILE_DIR"))

	# Check 1: pravek_ua progression persistence (save -> load -> PRV_02 unlocked)
	var prof := Catalog.get_default_profile()
	_check(prof.get("era_encounter_idx", {}).has("pravek_ua"), "default profile includes pravek_ua in era_encounter_idx")
	_check(prof.get("completed_encounters", {}).has("pravek_ua"), "default profile includes pravek_ua in completed_encounters")
	_check(prof.get("era_stage", {}).has("pravek_ua"), "default profile includes pravek_ua in era_stage")
	_check(prof.get("era_cleared", {}).has("pravek_ua"), "default profile includes pravek_ua in era_cleared")

	prof["completed_encounters"]["pravek_ua"] = [0]
	prof["era_encounter_idx"]["pravek_ua"] = CampaignEncounterAtlas.next_main_encounter_idx("pravek_ua", 0)
	prof["visited_eras"] = ["antika", "pravek_ua"]
	Catalog.save_profile(prof)
	var loaded := Catalog.load_profile()

	_check(int(loaded.get("era_encounter_idx", {}).get("pravek_ua", -1)) == 1, "loaded era_encounter_idx[pravek_ua] == 1")
	_check(0 in (loaded.get("completed_encounters", {}).get("pravek_ua", []) as Array), "loaded completed_encounters[pravek_ua] contains 0")
	_check("pravek_ua" in (loaded.get("visited_eras", []) as Array), "loaded visited_eras preserves pravek_ua")
	_check(CampaignEncounterAtlas.is_encounter_unlocked(loaded, "pravek_ua", 1), "PRV_02_RIVER_CROSSING unlocked after winning PRV_01")
	_check(CampaignEncounterAtlas.is_encounter_completed(loaded, "pravek_ua", 0), "PRV_01_STEPPE_THRESHOLD marked completed")

	var rm := RegionalMap25D.new()
	root.add_child(rm)
	rm.open_region("pravek_ua", loaded, "cs")
	_check(rm._using_atlas_encounters == true, "RegionalMap25D enables _using_atlas_encounters for 5-stop pravek_ua")
	_check(rm._is_stage_playable(1) == true, "RegionalMap25D marks pravek_ua stage 1 playable after winning stage 0")
	if not dev_on:
		_check(rm._is_stage_playable(2) == false, "[DEV OFF] RegionalMap25D keeps pravek_ua stage 2 locked after winning stage 0")
	rm.queue_free()

	# Check 2: Strict era isolation for ALL 6 playable eras
	var all_eras: Array[String] = ["pravek_ua", "antika", "rim", "stredovek", "objavy", "prohibicia"]
	for era_id in all_eras:
		var ev_prof := {
			"gold": 1200,
			"faction_reputation": {"FAC_IRON_CURIA": -40, "FAC_TEMPEST_BRETHREN": 40},
			"campaign_events_seen": [],
			"pending_contextual_events": ["EVT_ANTIKA_SPECTACLES", "EVT_RIM_ZONING", "EVT_STREDOVEK_SWAN_BARGE", "EVT_VAELEN_MARGIN_CALL", "EVT_OBJAVY_SEAGULL_COURT", "EVT_PROHIBICIA_SOUP_DEED"],
			"npc_relations": {},
		}
		var peeked := CampaignEventDirector.peek_next_pending_event(ev_prof, era_id)
		if era_id == "pravek_ua":
			_check(peeked.is_empty(), "peek_next_pending_event returns empty for pravek_ua when only foreign events are pending")
		else:
			_check(not peeked.is_empty() and String(peeked.get("era_id", "")) == era_id, "peek_next_pending_event(%s) returns only %s event" % [era_id, era_id])

		var trig_prof := {
			"gold": 1200,
			"faction_reputation": {"FAC_IRON_CURIA": -40, "FAC_TEMPEST_BRETHREN": 40},
			"campaign_events_seen": [],
			"pending_contextual_events": [],
			"npc_relations": {},
		}
		for st_i in range(4):
			var q := CampaignEventDirector.evaluate_post_duel_triggers(trig_prof, {"era_id": era_id, "stage_idx": st_i}, true)
			for ev_id in q:
				var ev_meta := CampaignEventDirector.find_any_event(ev_id)
				_check(String(ev_meta.get("era_id", "")) == era_id, "event %s queued in %s belongs to %s" % [ev_id, era_id, era_id])
			if era_id != "stredovek":
				_check(not ("EVT_VAELEN_MARGIN_CALL" in q), "EVT_VAELEN_MARGIN_CALL never queued in %s (stage %d)" % [era_id, st_i])
		if era_id == "stredovek":
			_check("EVT_VAELEN_MARGIN_CALL" in (trig_prof["pending_contextual_events"] as Array), "EVT_VAELEN_MARGIN_CALL queues properly in stredovek")

	# Check 3: Dev unlock ALL 6 eras & encounters without mutating saved profile
	var fresh := Catalog.get_default_profile()
	if dev_on:
		for era_id in all_eras:
			_check(Catalog.is_era_unlocked(fresh, era_id) == true, "[DEV ON] Catalog.is_era_unlocked(%s) == true" % era_id)
			_check(GlobalWorldGlobe3D._is_era_unlocked_for_globe(fresh, era_id) == true, "[DEV ON] GlobalWorldGlobe3D unlocks %s" % era_id)
			var total := CampaignEncounterAtlas.get_era_encounters(era_id).size()
			var all_ok := true
			for ei in range(total):
				if not CampaignEncounterAtlas.is_encounter_unlocked(fresh, era_id, ei):
					all_ok = false
					break
			_check(all_ok and total > 0, "[DEV ON] all %d encounters unlocked in %s" % [total, era_id])
		_check(bool(fresh["era_cleared"]["antika"]) == false and int(fresh["era_encounter_idx"]["antika"]) == 0, "[DEV ON] fresh save not mutated")
	else:
		_check(Catalog.is_era_unlocked(fresh, "antika") == true, "[DEV OFF] antika unlocked by default")
		_check(Catalog.is_era_unlocked(fresh, "rim") == false, "[DEV OFF] rim locked on fresh save")
		_check(Catalog.is_era_unlocked(fresh, "stredovek") == false, "[DEV OFF] stredovek locked on fresh save")
		_check(Catalog.is_era_unlocked(fresh, "objavy") == false, "[DEV OFF] objavy locked on fresh save")
		_check(Catalog.is_era_unlocked(fresh, "prohibicia") == false, "[DEV OFF] prohibicia locked on fresh save")
		_check(GlobalWorldGlobe3D._is_era_unlocked_for_globe(fresh, "stredovek") == false, "[DEV OFF] globe locks stredovek on fresh save")

	print("RESULT: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
