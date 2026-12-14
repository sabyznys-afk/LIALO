extends SceneTree
## Live Headless Verifier for LIALO Implemented Feature Usage & Integration Audit.

const Catalog := preload("res://scripts/lialo_catalog.gd")
const CampaignExp := preload("res://scripts/campaign/campaign_expansion_data.gd")
const StopProfiles := preload("res://scripts/campaign/campaign_stop_profiles.gd")
const EncounterEngine := preload("res://scripts/core/encounter_rules_engine.gd")
const TutorialDir := preload("res://scripts/tutorial/tutorial_director.gd")
const MpCfg := preload("res://scripts/mp/mp_config.gd")
const SaveSt := preload("res://scripts/core/save_store.gd")
const ComicScript := preload("res://scripts/ui/comic_cutscene_player.gd")
const ResourceStr := preload("res://scripts/core/resource_streamer.gd")

const OUT_JSON := "res://reports/feature_review/feature_audit_results.json"


func _init() -> void:
	create_timer(30.0).timeout.connect(func():
		push_error("TIMEOUT: verify_feature_usage_audit exceeded 30s")
		quit(124)
	)
	call_deferred("_run")


func _run() -> void:
	var results := {}
	var fails: Array[String] = []

	var rule_ids := EncounterEngine.get_all_rule_ids()
	results["encounter_modifiers_count"] = rule_ids.size()
	results["encounter_modifiers"] = rule_ids
	if rule_ids.size() != 17:
		fails.append("Expected 17 EncounterRulesEngine modifiers, got %d" % rule_ids.size())

	var stops_cnt := StopProfiles.STOP_PROFILES.size()
	results["campaign_stops_count"] = stops_cnt
	if stops_cnt < 20:
		fails.append("Expected >= 20 campaign stop profiles, got %d" % stops_cnt)

	var contracts_cnt := CampaignExp.SIDE_CONTRACTS.size() + CampaignExp.EXTRA_CONTRACTS.size()
	var events_cnt := CampaignExp.TAVERN_EVENTS.size() + CampaignExp.EXTRA_EVENTS.size()
	results["side_contracts_total"] = contracts_cnt
	results["side_contracts_core"] = CampaignExp.SIDE_CONTRACTS.size()
	results["side_contracts_extra"] = CampaignExp.EXTRA_CONTRACTS.size()
	results["tavern_events_total"] = events_cnt
	results["tavern_events_core"] = CampaignExp.TAVERN_EVENTS.size()
	results["tavern_events_extra"] = CampaignExp.EXTRA_EVENTS.size()
	results["has_act_vi_contract"] = not CampaignExp.ACT_VI_CONTRACT.is_empty()

	var pwr_cnt := Catalog.POWER_CARDS.size()
	var relic_cnt := Catalog.RELICS.size()
	var trelic_cnt := Catalog.TABLE_RELICS.size()
	var sword_cnt := Catalog.SWORD_SKINS.size()
	var locales := LialoI18n.get_language_codes()
	results["power_cards_count"] = pwr_cnt
	results["relics_count"] = relic_cnt
	results["table_relics_count"] = trelic_cnt
	results["sword_skins_count"] = sword_cnt
	results["locales_count"] = locales.size()
	results["locales"] = locales
	results["save_schema_version"] = Catalog.SAVE_SCHEMA_VERSION
	results["version_str"] = Catalog.ALPHA_VERSION

	var tut := TutorialDir.new()
	var lessons := TutorialDir.LESSON_ORDER
	results["tutorial_lessons_count"] = lessons.size()
	results["tutorial_lessons"] = lessons
	if lessons.size() != 4:
		fails.append("Expected 4 interactive tutorial lessons, got %d" % lessons.size())

	var mp_modes := [MpCfg.GAME_MODE_FFA, MpCfg.GAME_MODE_2V2, MpCfg.GAME_MODE_KING, MpCfg.GAME_MODE_RAID]
	results["mp_modes"] = mp_modes

	var buses: Array[String] = []
	for bn in ["Master", "Music", "SFX", "Ambience", "UI"]:
		if AudioServer.get_bus_index(bn) >= 0:
			buses.append(bn)
	results["audio_buses"] = buses
	if buses.size() != 5:
		fails.append("Expected 5 AudioServer buses, got %d" % buses.size())

	var rs_inst := ResourceStr.new()
	results["resource_streamer_ok"] = (rs_inst != null)

	var steam_exists := FileAccess.file_exists("res://scripts/core/steam_service.gd")
	results["steam_service_file_present_untracked"] = steam_exists

	var comic_scenes_ok := ResourceLoader.exists("res://scripts/ui/comic_cutscene_player.gd")
	results["comic_player_ok"] = comic_scenes_ok

	var abs_out := ProjectSettings.globalize_path(OUT_JSON)
	DirAccess.make_dir_recursive_absolute(abs_out.get_base_dir())
	var f := FileAccess.open(abs_out, FileAccess.WRITE)
	f.store_string(JSON.stringify(results, "  "))
	f.close()

	print("FEATURE_AUDIT_RESULTS: " + JSON.stringify(results))
	if not fails.is_empty():
		for err_s in fails:
			push_error("FAIL: " + err_s)
		quit(1)
		return
	print("FEATURE_USAGE_AUDIT_ALL_PASSED")
	quit(0)
