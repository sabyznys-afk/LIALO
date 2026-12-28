extends SceneTree
## Phase 2 Gameplay Verification Suite (Headless, Isolated)
## Verifies AI multi-card combos, smart Queen suit selection, all 6 strategy profiles,
## prehistoric Phase-2 rule P2_BONE_TALLY, Power Card balance/fixes, 23 encounter atlas
## integrity (incl. RIM_06_HYPOCAUST dedup), and dev-only GameplayAnalytics export.

const Catalog = preload("res://scripts/lialo_catalog.gd")
const ScoreEng = preload("res://scripts/scoring_engine.gd")
const RulesEng = preload("res://scripts/battle/battle_rules_engine.gd")
const EncounterRulesEngine = preload("res://scripts/core/encounter_rules_engine.gd")
const Atlas = preload("res://scripts/campaign/campaign_encounter_atlas.gd")
const GameplayAnalytics = preload("res://scripts/core/gameplay_analytics.gd")

var passed: int = 0
var failed: int = 0


func _check(cond: bool, label: String) -> void:
	if cond:
		passed += 1
		print("[PASS] %s" % label)
	else:
		failed += 1
		push_error("[FAIL] %s" % label)


func _initialize() -> void:
	create_timer(90.0).timeout.connect(func():
		push_error("PHASE 2 VERIFIER TIMEOUT")
		quit(124)
	)

	print("=== PHASE 2 GAMEPLAY VERIFICATION ===")

	# 1. Verify all 6 AI strategy profiles exist
	var expected_strats := ["learner", "aggressive", "defensive", "strategic", "unpredictable", "boss"]
	for sid in expected_strats:
		var prof := RulesEng.get_ai_strategy_profile(sid)
		_check(str(prof.get("id", "")) == sid, "AI strategy profile exists: %s" % sid)

	# 2. Verify AI multi-card combo planning (legal 2-card & 3-card combos)
	var combo_hand := [
		{"suit": "CERVEN", "rank": "10", "pts": 10, "edition": "NORMAL", "power_id": ""},
		{"suit": "ZELEN", "rank": "10", "pts": 10, "edition": "NORMAL", "power_id": ""},
		{"suit": "GULA", "rank": "10", "pts": 10, "edition": "NORMAL", "power_id": ""},
		{"suit": "ZALUD", "rank": "8", "pts": 8, "edition": "NORMAL", "power_id": ""},
	]
	var can_all := func(_c: Dictionary) -> bool: return true
	var boss_plan := RulesEng.choose_ai_play_plan(combo_hand, {
		"era_id": "pravek_ua", "ai_strategy": "boss", "campaign_difficulty": "master",
		"player_hand_size": 4, "ai_hand_size": 4, "ai_score": 10, "target_score": 80,
		"pending_draw": 0, "pending_skip": false, "rng": RulesEng.create_seeded_rng(42),
	}, can_all)
	_check(bool(boss_plan.get("is_combo", false)) and (boss_plan.get("indices", []) as Array).size() >= 2,
		"Master boss AI selects legal multi-card combo (%d cards)" % (boss_plan.get("indices", []) as Array).size())

	# 3. Verify AI never combos while facing pending_draw > 0
	var draw_hand := [
		{"suit": "CERVEN", "rank": "7", "pts": 7, "edition": "NORMAL", "power_id": ""},
		{"suit": "ZELEN", "rank": "7", "pts": 7, "edition": "NORMAL", "power_id": ""},
	]
	var can_7 := func(c: Dictionary) -> bool: return str(c.get("rank", "")) == "7"
	var defend_plan := RulesEng.choose_ai_play_plan(draw_hand, {
		"era_id": "rim", "ai_strategy": "boss", "campaign_difficulty": "master",
		"pending_draw": 2, "pending_skip": false, "rng": RulesEng.create_seeded_rng(7),
	}, can_7)
	_check((defend_plan.get("indices", []) as Array).size() == 1,
		"AI plays single 7 (no illegal combo) under pending_draw > 0")

	# 4. Verify Smart Queen suit selection (majority + rule-aware, never blind index 0)
	var q_rem := [
		{"suit": "CERVEN", "rank": "8"},
		{"suit": "ZELEN", "rank": "9"},
		{"suit": "ZELEN", "rank": "10"},
		{"suit": "ZELEN", "rank": "K"},
	]
	var picked_maj := RulesEng.choose_ai_queen_suit(q_rem, {"encounter_rule": "", "round_num": 1})
	_check(picked_maj == "ZELEN", "Smart Queen picks majority suit ZELEN (got %s)" % picked_maj)

	var q_even_nile := [
		{"suit": "CERVEN", "rank": "8"},
		{"suit": "GULA", "rank": "9"},
	]
	var picked_nile := RulesEng.choose_ai_queen_suit(q_even_nile, {"encounter_rule": "NILE_FLOOD_CYCLE", "round_num": 2})
	_check(picked_nile == "GULA", "Smart Queen honors NILE_FLOOD_CYCLE even round -> GULA (got %s)" % picked_nile)

	var q_sealed := [
		{"suit": "ZELEN", "rank": "9"},
		{"suit": "ZELEN", "rank": "10"},
		{"suit": "GULA", "rank": "8"},
	]
	var picked_unsealed := RulesEng.choose_ai_queen_suit(q_sealed, {"sealed_suit_id": "ZELEN"})
	_check(picked_unsealed != "ZELEN", "Smart Queen avoids sealed suit ZELEN (got %s)" % picked_unsealed)

	# 5. Verify profile differentiation on identical hand
	var diff_hand := [
		{"suit": "CERVEN", "rank": "7", "pts": 7, "edition": "NORMAL", "power_id": ""},
		{"suit": "ZELEN", "rank": "10", "pts": 10, "edition": "NORMAL", "power_id": ""},
		{"suit": "GULA", "rank": "H", "pts": 16, "edition": "NORMAL", "power_id": ""},
		{"suit": "ZALUD", "rank": "9", "pts": 9, "edition": "NORMAL", "power_id": ""},
	]
	var agg_plan := RulesEng.choose_ai_play_plan(diff_hand, {
		"era_id": "pravek_ua", "ai_strategy": "aggressive", "campaign_difficulty": "master",
		"player_hand_size": 2, "ai_hand_size": 4, "ai_score": 0, "target_score": 100,
		"rng": RulesEng.create_seeded_rng(11),
	}, can_all)
	var def_plan := RulesEng.choose_ai_play_plan(diff_hand, {
		"era_id": "pravek_ua", "ai_strategy": "defensive", "campaign_difficulty": "master",
		"player_hand_size": 5, "ai_hand_size": 4, "ai_score": 0, "target_score": 100,
		"rng": RulesEng.create_seeded_rng(11),
	}, can_all)
	_check(str(diff_hand[int(agg_plan["lead_idx"])]["rank"]) == "7",
		"Aggressive AI pressures low-hand player with 7 (got %s)" % str(diff_hand[int(agg_plan["lead_idx"])]["rank"]))
	_check(str(diff_hand[int(def_plan["lead_idx"])]["rank"]) != "H",
		"Defensive AI preserves Wild Queen H early (played %s)" % str(diff_hand[int(def_plan["lead_idx"])]["rank"]))

	# 6. Verify Prehistoric Phase-2 Boss Rule (no 1929 Chicago fallback!)
	var p2_prv := RulesEng.get_phase2_table_rule("pravek_ua", "en")
	_check(str(p2_prv.get("id", "")) == "P2_BONE_TALLY",
		"pravek_ua Phase-2 rule is P2_BONE_TALLY (got %s)" % str(p2_prv.get("id", "")))
	var p2_combo := RulesEng.apply_phase2_turn_rule("pravek_ua", [{"pts": 8}, {"pts": 8}], [])
	var p2_low := RulesEng.apply_phase2_turn_rule("pravek_ua", [{"pts": 7}], [])
	_check(int(p2_combo.get("pts_flat", 0)) == 12, "P2_BONE_TALLY awards +12 on combo")
	_check(int(p2_low.get("pts_flat", 0)) == -2, "P2_BONE_TALLY applies -2 on lone <10 play")

	# 7. Verify Power Card bug fixes & balance changes
	var kr_def := Catalog.get_power_card("SPEC_ERA_KRAKEN")
	var kr_res := ScoreEng.calculate_hand_score([{
		"suit": "ZELEN", "rank": "P", "pts": int(kr_def["pts"]), "power_id": "SPEC_ERA_KRAKEN",
		"edition": "KNIGHT", "wild": true, "rname": "Kraken",
	}], [], [], {"chosen_suit": "ZELEN", "is_preview": false})
	_check(int(kr_res.get("extra_draw", 0)) == 4,
		"SPEC_ERA_KRAKEN actually applies extra_draw == 4 (got %d)" % int(kr_res.get("extra_draw", 0)))

	var hx_def := Catalog.get_power_card("SPEC_HEX")
	var hx_res := ScoreEng.calculate_hand_score([{
		"suit": "ZALUD", "rank": "P", "pts": int(hx_def["pts"]), "power_id": "SPEC_HEX",
		"edition": "THIEF", "wild": false, "rname": "Shadow Hex",
	}], [], [], {"chosen_suit": "ZALUD", "is_preview": false})
	# Phase B stabilization: SPEC_HEX (12) + THIEF Shadow Cut class bonus (8) == 20 total rival_drain.
	_check(int(hx_res.get("rival_drain", 0)) == 20 and bool(hx_res.get("rival_weaken", false)),
		"SPEC_HEX (THIEF) drains 20 (12+8) and sets rival_weaken=true (drain=%d, weaken=%s)" % [int(hx_res.get("rival_drain", 0)), str(hx_res.get("rival_weaken", false))])

	var md_def := Catalog.get_power_card("SPEC_MIDAS")
	# Phase B reconciliation: SPEC_MIDAS max single-play yield is 10+6+10=26 Fl; cost raised 18->26 to match sim_balance_telemetry.gd (cost >= 25).
	_check(int(md_def.get("cost", 99)) == 26, "SPEC_MIDAS rebalanced cost == 26 (got %d)" % int(md_def.get("cost", 99)))
	var md_bells := ScoreEng.calculate_hand_score([{
		"suit": "GULA", "rank": "P", "pts": int(md_def["pts"]), "power_id": "SPEC_MIDAS",
		"edition": "MERCHANT", "wild": false, "rname": "Midas",
	}], [], [], {"chosen_suit": "GULA", "is_preview": false})
	_check(int(md_bells.get("bonus_gold", 0)) >= 16,
		"SPEC_MIDAS grants Bells synergy bonus Florins (got %d)" % int(md_bells.get("bonus_gold", 0)))

	var or_def := Catalog.get_power_card("SPEC_ORACLE")
	var or_res_threat := ScoreEng.calculate_hand_score([{
		"suit": "ZELEN", "rank": "P", "pts": int(or_def["pts"]), "power_id": "SPEC_ORACLE",
		"edition": "MAGE", "wild": false, "rname": "Seer",
	}], [], [], {"chosen_suit": "ZELEN", "rival_has_threat": true, "is_preview": false})
	var or_res_calm := ScoreEng.calculate_hand_score([{
		"suit": "ZELEN", "rank": "P", "pts": int(or_def["pts"]), "power_id": "SPEC_ORACLE",
		"edition": "MAGE", "wild": false, "rname": "Seer",
	}], [], [], {"chosen_suit": "ZELEN", "rival_has_threat": false, "is_preview": false})
	_check(int(or_res_threat.get("final_score", 0)) == int(or_res_calm.get("final_score", 0)) + 10,
		"SPEC_ORACLE grants +10 foresight bonus vs threat (%d vs %d)" % [int(or_res_threat.get("final_score", 0)), int(or_res_calm.get("final_score", 0))])

	# 8. Verify all 23 demo encounters have valid ai_strategy + RIM_06_HYPOCAUST dedup
	var demo_total := 0
	var rim05_rule := ""
	var rim06_rule := ""
	var rim06_obj := ""
	for era_id in ["pravek_ua", "antika", "rim"]:
		var encs := Atlas.get_era_encounters(era_id)
		for enc in encs:
			demo_total += 1
			var eid := str(enc.get("id", ""))
			var st := str(enc.get("ai_strategy", ""))
			_check(st in expected_strats, "Encounter %s has valid ai_strategy=%s" % [eid, st])
			if era_id == "pravek_ua":
				var np := str(enc.get("npc_personality", ""))
				_check(not EncounterRulesEngine.get_personality_meta(np).is_empty(),
					"Prehistoric %s has valid npc_personality=%s" % [eid, np])
			if eid == "RIM_05_POMPEII":
				rim05_rule = str(enc.get("encounter_rule", ""))
			elif eid == "RIM_06_HYPOCAUST":
				rim06_rule = str(enc.get("encounter_rule", ""))
				rim06_obj = str(enc.get("objective_type", ""))
	_check(demo_total == 25, "Demo atlas has exactly 25 encounters (got %d)" % demo_total)
	_check(rim06_rule == "RANK_INVERSION_TIDE" and rim06_rule != rim05_rule and rim06_obj == "COMBO_CONTRACT",
		"RIM_06_HYPOCAUST deduplicated from RIM_05_POMPEII (%s/%s vs %s)" % [rim06_rule, rim06_obj, rim05_rule])

	# 9. Verify GameplayAnalytics disabled by default and exports valid JSON + CSV when enabled
	if OS.get_environment("LIALO_GAMEPLAY_ANALYTICS") == "1":
		var a := GameplayAnalytics.new()
		a.begin_match({
			"encounter_id": "VERIFY_TEST", "era_id": "pravek_ua", "opponent_id": "prv_steppe_scout",
			"ai_strategy": "learner", "difficulty": "classic", "encounter_rule": "",
			"objective_type": "SCORE_RACE", "seed": 12345, "target_score": 50,
		})
		a.record_player_turn_start(3)
		a.record_player_play([{"power_id": "SPEC_HEX"}], true, ["hex_weaken"])
		a.record_ai_turn(0.42, [0], false, 0, [])
		var out_d := a.finish_match("win", 55, 28)
		var out_dir := GameplayAnalytics.get_output_dir()
		_check(str(out_d.get("result", "")) == "win" and FileAccess.file_exists(out_dir.path_join("matches.csv")),
			"GameplayAnalytics exported JSON + CSV when explicitly enabled")
	else:
		_check(not GameplayAnalytics.is_enabled(), "GameplayAnalytics is strictly OFF by default")

	print("=== PHASE 2 VERIFICATION SUMMARY: %d passed, %d failed ===" % [passed, failed])
	quit(0 if failed == 0 else 1)
