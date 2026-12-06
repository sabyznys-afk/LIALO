extends SceneTree
## Milestone 3 Headless Verification Suite:
## Tests CampaignExpansionData (10 Side Contracts + Act VI + 10 Tavern Events),
## TavernEventModal (EN/CS, AUTOWRAP_WORD_SMART, GameEvents.campaign_event_resolved),
## ScoringEngine + EncounterRulesEngine RANK_INVERSION_TIDE integration,
## RegionalMap25D & PirateOceanMap3D side_contract_requested / tavern_event_requested signals,
## and BattleTable3D.format_telemetry_breakdown().

var _failures: Array[String] = []
var _checks_run: int = 0
var _event_sig_count: int = 0

func _check(cond: bool, msg: String) -> void:
	_checks_run += 1
	if not cond:
		_failures.append(msg)
		push_error("[VERIFY_CAMPAIGN_EXPANSION FAIL] " + msg)

func _initialize() -> void:
	print("=== LIALO Milestone 3 Verification (verify_campaign_expansion.gd) ===")
	call_deferred("_run_all")

func _run_all() -> void:
	_test_expansion_catalog_counts()
	_test_event_choices_and_memory()
	_test_contract_completion_and_barnabas()
	await _test_tavern_event_modal()
	_test_scoring_engine_rank_inversion()
	await _test_regional_and_pirate_maps()
	_test_telemetry_breakdown_formatter()
	_check(_checks_run >= 45, "Expected >= 45 checks to execute (got %d)" % _checks_run)

	if _failures.is_empty():
		print("ALL_MILESTONE_3_CHECKS_PASS (%d checks, 0 failures)" % _checks_run)
		quit(0)
	else:
		print("MILESTONE_3_FAILED: %d failure(s)" % _failures.size())
		for f in _failures:
			print("  - " + f)
		quit(1)

func _test_expansion_catalog_counts() -> void:
	_check(CampaignExpansionData.SIDE_CONTRACTS.size() == 10, "Expected 10 Side Contracts")
	_check(CampaignExpansionData.TAVERN_EVENTS.size() == 10, "Expected 10 Tavern Events")
	for era_id in LoreCodexData.ALL_ERAS:
		_check(CampaignExpansionData.get_contracts_for_era(era_id).size() == 2, "Era %s should have 2 Side Contracts" % era_id)
		_check(CampaignExpansionData.get_events_for_era(era_id).size() == 2, "Era %s should have 2 Tavern Events" % era_id)
		for ev in CampaignExpansionData.get_events_for_era(era_id):
			_check((ev.get("choices", []) as Array).size() >= 2, "Event %s must have >= 2 choices" % str(ev.get("id", "")))

	for c in CampaignExpansionData.SIDE_CONTRACTS + [CampaignExpansionData.ACT_VI_CONTRACT]:
		var cid := str(c.get("id", ""))
		var sd := CampaignExpansionData.build_contract_stage_data(cid, "en")
		_check(not sd.is_empty(), "build_contract_stage_data failed for " + cid)
		_check(str(sd.get("contract_id", "")) == cid, "contract_id mismatch for " + cid)
		_check(str(sd.get("encounter_rule", "")) != "", "encounter_rule missing for " + cid)
		_check(str(sd.get("npc_personality", "")) != "", "npc_personality missing for " + cid)

func _test_event_choices_and_memory() -> void:
	var ge := root.get_node_or_null("GameEvents")
	_check(ge != null, "GameEvents autoload must be mounted")
	if ge != null:
		ge.campaign_event_resolved.connect(func(_eid: String, _ci: int, _out: Dictionary) -> void:
			_event_sig_count += 1
		)

	var prof := LialoCatalog.get_default_profile()
	prof["gold"] = 250
	var r1 := CampaignExpansionData.apply_event_choice(prof, "EVT_ANTIKA_VAELEN", 0)
	_check(bool(r1.get("ok", false)), "EVT_ANTIKA_VAELEN choice 0 should succeed with 250 Fl")
	_check(int(prof.get("gold", 0)) == 225, "Gold should decrease by 25 to 225 Fl")
	_check(LoreCodexData.get_faction_rep(prof, "FAC_BLACK_LEDGER") == 20, "Black Ledger rep should be +20")
	_check("LORE_05" in prof.get("unlocked_lore", []), "LORE_05 should be unlocked")
	_check(str(prof.get("npc_memory", {}).get("vaelen_met", "")) == "compliant", "npc_memory should record vaelen_met")
	_check("EVT_ANTIKA_VAELEN" in prof.get("campaign_events_seen", []), "campaign_events_seen should include EVT_ANTIKA_VAELEN")

	var r2 := CampaignExpansionData.apply_event_choice(prof, "EVT_PROHIBICIA_VAELEN_FINAL", 0)
	_check(bool(r2.get("ok", false)), "EVT_PROHIBICIA_VAELEN_FINAL choice 0 should succeed")
	_check(AchievementManager.is_unlocked(prof, "ACH_VAELEN_AUDIT"), "ACH_VAELEN_AUDIT should unlock when gold >= 200")
	_check(_event_sig_count >= 2, "GameEvents.campaign_event_resolved should have emitted twice")

func _test_contract_completion_and_barnabas() -> void:
	# Barnabáš without bribes -> ACH_NO_BRIBE_BARON
	var p1 := LialoCatalog.get_default_profile()
	var c_clean := CampaignExpansionData.complete_contract(p1, "SIDE_STREDOVEK_BARNABAS", {"bribes_used": 0})
	_check(bool(c_clean.get("first_clear", false)), "First clear should be true")
	_check(AchievementManager.is_unlocked(p1, "ACH_NO_BRIBE_BARON"), "0-bribe Barnabáš win must unlock ACH_NO_BRIBE_BARON")
	_check("LORE_12" in p1.get("unlocked_lore", []), "Barnabáš contract should unlock LORE_12")

	# Repeat completion should preserve array uniqueness and reduce rep scaling
	var c_rep := CampaignExpansionData.complete_contract(p1, "SIDE_STREDOVEK_BARNABAS", {"bribes_used": 0})
	_check(not bool(c_rep.get("first_clear", true)), "Second clear should report first_clear = false")
	_check((p1.get("completed_side_missions", []) as Array).size() == 1, "completed_side_missions must remain deduplicated")

	# Barnabáš WITH bribe -> NOT ACH_NO_BRIBE_BARON
	var p2 := LialoCatalog.get_default_profile()
	CampaignExpansionData.complete_contract(p2, "SIDE_STREDOVEK_BARNABAS", {"bribes_used": 1})
	_check(not AchievementManager.is_unlocked(p2, "ACH_NO_BRIBE_BARON"), "Bribed Barnabáš win must NOT grant ACH_NO_BRIBE_BARON")

func _collect_labels(node: Node, out: Array[Label]) -> void:
	if node is Label:
		out.append(node as Label)
	for c in node.get_children():
		_collect_labels(c, out)

func _test_tavern_event_modal() -> void:
	var modal := TavernEventModal.new()
	root.add_child(modal)
	await process_frame
	var prof := LialoCatalog.get_default_profile()
	prof["gold"] = 120
	_check(modal.open_event("EVT_STREDOVEK_SWAN_BARGE", prof, "en"), "TavernEventModal opens EN cleanly")
	var labels: Array[Label] = []
	_collect_labels(modal, labels)
	for lbl in labels:
		_check(lbl.autowrap_mode != TextServer.AUTOWRAP_OFF, "TavernEventModal label must wrap: " + lbl.text)
	var res := modal.choose_option(0)
	_check(bool(res.get("ok", false)), "choose_option(0) succeeds")
	_check(prof.get("card_infusions", {}).get("CERVEN_H", "") == "INF_EMBER", "Swan barge invests embers onto CERVEN_H")
	_check(modal.open_event("EVT_OBJAVY_SEAGULL_COURT", prof, "cs"), "TavernEventModal opens CS cleanly")
	modal.queue_free()

func _test_scoring_engine_rank_inversion() -> void:
	var cards_7 := [{"suit": "CERVEN", "rank": "7", "pts": 7, "edition": "NORMAL"}]
	var cards_e := [{"suit": "CERVEN", "rank": "E", "pts": 20, "edition": "NORMAL"}]
	var n7 := ScoringEngine.calculate_hand_score(cards_7, [], [], {"lang": "en"})
	var ne := ScoringEngine.calculate_hand_score(cards_e, [], [], {"lang": "en"})
	_check(int(n7["final_score"]) == 7 and int(ne["final_score"]) == 20, "Baseline 7=7, E=20")

	var inv7 := ScoringEngine.calculate_hand_score(cards_7, [], [], {"lang": "en", "encounter_rule": "RANK_INVERSION_TIDE", "round_num": 1})
	var inve := ScoringEngine.calculate_hand_score(cards_e, [], [], {"lang": "en", "encounter_rule": "RANK_INVERSION_TIDE", "round_num": 1})
	_check(int(inv7["final_score"]) == 20 and int(inve["final_score"]) == 7, "Inverted rule flips 7->20 and E->7 inside ScoringEngine")

func _test_regional_and_pirate_maps() -> void:
	var prof := LialoCatalog.get_default_profile()
	prof["campaign_act_vi_unlocked"] = true
	var rmap := RegionalMap25D.new()
	root.add_child(rmap)
	await process_frame
	_check(rmap.has_signal("side_contract_requested") and rmap.has_signal("tavern_event_requested"), "RegionalMap25D missing expansion signals")
	rmap.open_region("stredovek", prof, "cs")
	rmap.close_region()
	rmap.queue_free()

	var pmap := PirateOceanMap3D.new()
	root.add_child(pmap)
	await process_frame
	_check(pmap.has_signal("side_contract_requested") and pmap.has_signal("tavern_event_requested"), "PirateOceanMap3D missing expansion signals")
	pmap.open_region("objavy", prof, "en")
	pmap.close_region()
	pmap.queue_free()

func _test_telemetry_breakdown_formatter() -> void:
	var summary := BattleTable3D.format_telemetry_breakdown({
		"turns": 7,
		"bribes_used": 1,
		"breakdown": {
			"base_pts": 120,
			"resonance_pts": 40,
			"infusion_pts": 25,
			"relic_pts": 35,
			"rule_pts": 140,
			"mvp_card": "King of Hearts",
		},
	}, "en")
	_check(summary.find("Base: 120") >= 0 and summary.find("Rule: 140") >= 0 and summary.find("Bribes: 1") >= 0, "Telemetry breakdown should format all breakdown fields cleanly")
