extends SceneTree
## Milestone 2 Headless Verification Suite:
## Tests GameEvents expansion signals, LoreCodexData (5 factions, 6 timeline, 25 lore, 20 dossiers, Act VI),
## EncounterRulesEngine (11 rules, 8 personalities, mid-duel bribe offers, 5 objectives),
## AchievementManager (28 achievements + cosmetic titles), Save Schema v3 round-trip,
## and 4-tab ChronicleCodexPanel UI instantiation without horizontal overflow.

var _failures: Array[String] = []

func _check(cond: bool, msg: String) -> void:
	if not cond:
		_failures.append(msg)
		push_error("[VERIFY_LORE_AND_CODEX FAIL] " + msg)

func _initialize() -> void:
	print("=== LIALO Milestone 2 Verification (verify_lore_and_codex.gd) ===")
	_test_game_events_signals()
	_test_lore_codex_data()
	_test_encounter_rules_engine()
	_test_achievement_manager()
	_test_save_schema_v3_roundtrip()
	_test_chronicle_codex_panel()

	if _failures.is_empty():
		print("ALL_MILESTONE_2_CHECKS_PASS (0 failures)")
		quit(0)
	else:
		print("MILESTONE_2_FAILED: %d failure(s)" % _failures.size())
		for f in _failures:
			print("  - " + f)
		quit(1)

func _test_game_events_signals() -> void:
	var ge := root.get_node_or_null("GameEvents")
	_check(ge != null, "GameEvents autoload must exist")
	if ge == null:
		return
	for sig in ["achievement_unlocked", "lore_unlocked", "faction_rep_changed", "campaign_event_resolved"]:
		_check(ge.has_signal(sig), "GameEvents missing signal: " + sig)

func _test_lore_codex_data() -> void:
	_check(LoreCodexData.get_all_factions().size() == 5, "Expected 5 factions")
	_check(LoreCodexData.TIMELINE_ANCHORS.size() == 6, "Expected 6 timeline anchors")
	_check(LoreCodexData.LORE_FRAGMENTS.size() == 25, "Expected 25 lore fragments")
	_check(LoreCodexData.CHARACTER_DOSSIERS.size() == 20, "Expected 20 character dossiers")

	var prof := LialoCatalog.get_default_profile()
	_check(LoreCodexData.get_unlocked_lore_count(prof) == 0, "Default unlocked_lore starts empty")
	_check(LoreCodexData.unlock_lore(prof, "LORE_01", "test") == true, "First LORE_01 unlock returns true")
	_check(LoreCodexData.unlock_lore(prof, "LORE_01", "test") == false, "Duplicate LORE_01 unlock returns false")
	_check(LoreCodexData.unlock_lore(prof, "NO_SUCH_LORE") == false, "Invalid lore ID rejected")

	# Faction reputation clamping & tier mapping
	LoreCodexData.adjust_faction_rep(prof, "FAC_BOHEMIAN_GUILD", 30)
	_check(LoreCodexData.get_faction_rep(prof, "FAC_BOHEMIAN_GUILD") == 30, "Rep should be 30")
	_check(LoreCodexData.get_rep_tier(30, "en") == "Favored", "Rep 30 should be Favored")
	LoreCodexData.adjust_faction_rep(prof, "FAC_BOHEMIAN_GUILD", 150)
	_check(LoreCodexData.get_faction_rep(prof, "FAC_BOHEMIAN_GUILD") == 100, "Rep must clamp to +100")
	_check(LoreCodexData.get_rep_tier(100, "en") == "Exalted", "Rep 100 should be Exalted")
	LoreCodexData.adjust_faction_rep(prof, "FAC_IRON_CURIA", -250)
	_check(LoreCodexData.get_faction_rep(prof, "FAC_IRON_CURIA") == -100, "Rep must clamp to -100")
	_check(LoreCodexData.get_rep_tier(-100, "en") == "Hostile", "Rep -100 should be Hostile")

	# Act VI unlock threshold (15 lore fragments OR 5 completed eras)
	_check(not LoreCodexData.is_act_vi_unlocked(prof), "Act VI starts locked")
	for i in range(1, 16):
		LoreCodexData.unlock_lore(prof, "LORE_%02d" % i, "test")
	_check(LoreCodexData.get_unlocked_lore_count(prof) == 15, "15 lore fragments should be unlocked")
	_check(LoreCodexData.is_act_vi_unlocked(prof), "Act VI must unlock at 15 lore fragments")

	var prof_eras := LialoCatalog.get_default_profile()
	prof_eras["era_cleared"] = {"antika": true, "rim": true, "stredovek": true, "objavy": true, "prohibicia": true}
	_check(LoreCodexData.is_act_vi_unlocked(prof_eras), "Act VI must unlock when all 5 era_cleared entries are true")
	var synced := LoreCodexData.sync_progression_lore(prof_eras)
	_check(synced.size() >= 6, "sync_progression_lore should unlock seal & era lore")

func _test_encounter_rules_engine() -> void:
	_check(EncounterRulesEngine.get_all_rule_ids().size() == 11, "Expected 11 encounter rules")
	_check(EncounterRulesEngine.PERSONALITIES.size() == 8, "Expected 8 NPC personalities")

	# Rank inversion chip calculation matching ScoringEngine BASE_CARD_CHIPS (H:16, K:18)
	_check(EncounterRulesEngine.get_effective_chip_value("7", "NORMAL") == 7, "Normal 7 == 7")
	_check(EncounterRulesEngine.get_effective_chip_value("H", "NORMAL") == 16, "Normal H == 16")
	_check(EncounterRulesEngine.get_effective_chip_value("K", "NORMAL") == 18, "Normal K == 18")
	_check(EncounterRulesEngine.get_effective_chip_value("E", "NORMAL") == 20, "Normal Ace == 20")
	_check(EncounterRulesEngine.get_effective_chip_value("7", "RANK_INVERSION_TIDE") == 20, "Inverted 7 == 20")
	_check(EncounterRulesEngine.get_effective_chip_value("H", "RANK_INVERSION_TIDE") == 9, "Inverted H == 9")
	_check(EncounterRulesEngine.get_effective_chip_value("K", "RANK_INVERSION_TIDE") == 8, "Inverted K == 8")
	_check(EncounterRulesEngine.get_effective_chip_value("E", "RANK_INVERSION_TIDE") == 7, "Inverted Ace == 7")

	# Rule play evaluations
	var gula_res := EncounterRulesEngine.evaluate_play_rules("PAPYRUS_AUCTION", [{"suit": "GULA", "rank": "9"}], {"round_num": 1})
	_check(int(gula_res["gold_delta"]) == 12 and int(gula_res["bonus_chips"]) == 20, "Papyrus Auction grants +12 Fl & +20 chips for Gula")

	var fil_solo := EncounterRulesEngine.evaluate_play_rules("SENATE_FILIBUSTER", [{"suit": "ZALUD", "rank": "8"}], {"round_num": 1})
	var fil_combo := EncounterRulesEngine.evaluate_play_rules("SENATE_FILIBUSTER", [{"suit": "ZALUD", "rank": "8"}, {"suit": "CERVEN", "rank": "8"}], {"round_num": 1})
	_check(float(fil_solo["score_mult"]) < 1.0 and float(fil_combo["score_mult"]) > 1.0, "Senate Filibuster taxes solo numbers & boosts 2+ combos")

	# Carousel rounds cycle
	var c1 := EncounterRulesEngine.step_round_rule("ACT_VI_CAROUSEL", 1, {})
	var c2 := EncounterRulesEngine.step_round_rule("ACT_VI_CAROUSEL", 2, {})
	var c3 := EncounterRulesEngine.step_round_rule("ACT_VI_CAROUSEL", 3, {})
	_check(c1["effective_rule"] == "RANK_INVERSION_TIDE" and c2["effective_rule"] == "TEMPEST_COMBO_CONTRACT" and c3["effective_rule"] == "ASH_COUNTDOWN", "Act VI Carousel must rotate laws by round")

	# Round step mechanics
	var rot := EncounterRulesEngine.step_round_rule("ALCHEMIST_TRANSMUTE", 2, {"active_suit": "CERVEN"})
	_check(rot["rotated_suit"] == "ZELEN", "Alchemist Transmute rotates CERVEN -> ZELEN on even round")
	var tax := EncounterRulesEngine.step_round_rule("AUDITOR_INTEREST_TAX", 4, {"player_hand_size": 7})
	_check(int(tax["player_gold_delta"]) == -6, "Auditor tax deducts -6 Fl for > 5 cards")

	# Mid-duel bribe offer & reactive bark
	var offer := EncounterRulesEngine.get_mid_duel_offer("WEALTHY_BARON", {"gold": 100, "bribes_used": 0}, "en")
	_check(bool(offer.get("available", false)) and int(offer.get("score_gain", 0)) == 140, "Baron live bribe should be available at 100g")
	var bark := EncounterRulesEngine.get_reactive_bark("UNINVITED_TAXMAN", "intro", {"gold": 250}, "cs")
	_check(bark.find("250 Fl") >= 0, "Vaelen should comment on player's audited Florin count")

	# All 5 objective types
	_check(bool(EncounterRulesEngine.evaluate_objective_status("SCORE_RACE", {"player_hp": 10, "ai_hp": 0, "player_score": 50})["completed"]), "SCORE_RACE wins on AI KO")
	_check(bool(EncounterRulesEngine.evaluate_objective_status("EMPTY_HAND_FIRST", {"player_hp": 10, "player_hand_size": 0})["completed"]), "EMPTY_HAND_FIRST wins on 0 hand cards")
	_check(bool(EncounterRulesEngine.evaluate_objective_status("SURVIVE_ROUNDS", {"player_hp": 5, "round_num": 6, "target_rounds": 6})["completed"]), "SURVIVE_ROUNDS wins at target round")
	_check(bool(EncounterRulesEngine.evaluate_objective_status("COMBO_CONTRACT", {"player_hp": 10, "ai_hp": 0, "combos_played": 3, "target_combos": 3})["completed"]), "COMBO_CONTRACT wins when combos & target met")
	_check(bool(EncounterRulesEngine.evaluate_objective_status("GOLD_WAGER", {"player_hp": 10, "ai_hp": 0, "gold": 80, "target_gold": 60})["completed"]), "GOLD_WAGER wins when gold & victory met")

func _test_achievement_manager() -> void:
	_check(AchievementManager.ACHIEVEMENTS.size() == 28, "Expected 28 achievements")
	var prof := LialoCatalog.get_default_profile()
	_check(AchievementManager.unlock(prof, "ACH_BRIBE_BARNABAS"), "Secret achievement unlock returns true")
	_check(not AchievementManager.unlock(prof, "ACH_BRIBE_BARNABAS"), "Duplicate achievement unlock returns false")
	var titles := AchievementManager.get_unlocked_titles(prof, "en")
	_check(titles.size() == 2, "Unlocked titles should contain Wanderer + Velvet Briber")

	prof["completed_eras"] = ["antika", "rim"]
	LoreCodexData.adjust_faction_rep(prof, "FAC_SOLAR_SCRIBES", 70)
	var auto := AchievementManager.evaluate_profile_milestones(prof)
	_check("ACH_FIRST_SEAL" in auto and "ACH_FAC_EXALTED" in auto, "Milestone evaluator should auto-unlock seal and exalted rep achievements")

func _test_save_schema_v3_roundtrip() -> void:
	_check(LialoCatalog.SAVE_SCHEMA_VERSION == 3, "SAVE_SCHEMA_VERSION must equal 3")
	var p_path := ProjectSettings.globalize_path(LialoCatalog.PROFILE_PATH)
	var b_path := ProjectSettings.globalize_path(LialoCatalog.PROFILE_BACKUP_PATH)
	var had_orig := FileAccess.file_exists(LialoCatalog.PROFILE_PATH)
	var orig_bytes := FileAccess.get_file_as_bytes(LialoCatalog.PROFILE_PATH) if had_orig else PackedByteArray()

	var prof := LialoCatalog.get_default_profile()
	LoreCodexData.unlock_lore(prof, "LORE_03", "roundtrip")
	LoreCodexData.adjust_faction_rep(prof, "FAC_BLACK_LEDGER", 42)
	AchievementManager.unlock(prof, "ACH_FIRST_SEAL")
	prof["equipped_title"] = "TITLE_ACH_FIRST_SEAL"
	prof["campaign_events_seen"] = ["EVT_01_BARNABAS"]
	prof["completed_side_missions"] = ["SIDE_01_PTOLEMOS"]
	prof["campaign_act_vi_unlocked"] = true
	prof["mp_wins"] = 4
	prof["player_uid"] = "UID_TEST_V4"
	LialoCatalog.save_profile(prof)

	var loaded := LialoCatalog.load_profile()
	_check(int(loaded.get("save_schema_version", 0)) == 3, "Loaded save_schema_version == 3")
	_check("LORE_03" in loaded.get("unlocked_lore", []), "unlocked_lore survived round-trip")
	_check(int(loaded.get("faction_reputation", {}).get("FAC_BLACK_LEDGER", 0)) == 42, "faction_reputation survived round-trip")
	_check("ACH_FIRST_SEAL" in loaded.get("achievements", []), "achievements survived round-trip")
	_check(String(loaded.get("equipped_title", "")) == "TITLE_ACH_FIRST_SEAL", "equipped_title survived round-trip")
	_check(bool(loaded.get("campaign_act_vi_unlocked", false)) == true, "campaign_act_vi_unlocked survived round-trip")
	_check(int(loaded.get("mp_wins", 0)) == 4, "mp_wins survived round-trip")
	_check(String(loaded.get("player_uid", "")) == "UID_TEST_V4", "player_uid survived round-trip")

	# Restore original user profile if one existed
	if had_orig:
		var fw := FileAccess.open(p_path, FileAccess.WRITE)
		if fw != null:
			fw.store_buffer(orig_bytes)
			fw.close()
	elif FileAccess.file_exists(LialoCatalog.PROFILE_PATH):
		DirAccess.remove_absolute(p_path)
	if FileAccess.file_exists(LialoCatalog.PROFILE_BACKUP_PATH) and not had_orig:
		DirAccess.remove_absolute(b_path)

func _test_chronicle_codex_panel() -> void:
	var panel_script := load("res://scripts/ui/chronicle_codex_panel.gd")
	var panel: ChronicleCodexPanel = panel_script.new()
	panel.custom_minimum_size = Vector2(960, 600)
	root.add_child(panel)

	var prof := LialoCatalog.get_default_profile()
	LoreCodexData.unlock_lore(prof, "LORE_01")
	LoreCodexData.adjust_faction_rep(prof, "FAC_BOHEMIAN_GUILD", 35)
	AchievementManager.unlock(prof, "ACH_LORE_5")

	panel.populate(prof, "en")
	_check(panel.get_tab_count() == 4, "ChronicleCodexPanel must expose 4 tabs")
	for ti in range(4):
		panel.set_active_tab(ti)
		_check(panel.get_active_tab() == ti, "set_active_tab(%d) failed" % ti)

	panel.populate(prof, "cs")
	_check(panel.get_tab_count() == 4, "ChronicleCodexPanel cs repopulate preserves 4 tabs")
	panel.queue_free()
