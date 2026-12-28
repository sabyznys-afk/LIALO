extends SceneTree
## Phase B Authoritative Regression Suite:
## Verifies Option A symmetrical combos, exact linear scoring & honest labels,
## RANK_INVERSION_TIDE player/AI parity, seeded objavy RNG, MERCHANT Gilded Leverage,
## SPEC_MIDAS economy cap, Deck Wizard presets, and 55-encounter registry integrity.

const Catalog := preload("res://scripts/lialo_catalog.gd")
const ScoreEng := preload("res://scripts/scoring_engine.gd")
const RulesEng := preload("res://scripts/battle/battle_rules_engine.gd")
const ComboRules := preload("res://scripts/battle/combo_rules_engine.gd")
const EncRules := preload("res://scripts/core/encounter_rules_engine.gd")
const Atlas := preload("res://scripts/campaign/campaign_encounter_atlas.gd")
const DeckBuilderPanel := preload("res://scripts/ui/deck_builder_panel.gd")

var _passed := 0
var _failed := 0


func _check(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s%s" % [label, (" — " + detail) if detail != "" else ""])
	else:
		_failed += 1
		push_error("  [FAIL] %s%s" % [label, (" — " + detail) if detail != "" else ""])


func _init() -> void:
	create_timer(60.0).timeout.connect(func() -> void:
		push_error("TIMEOUT: verify_phase_b_combo_and_presets exceeded 60s")
		quit(124)
	)
	call_deferred("_run")


func _card(suit: String, rank: String, cls: String = "NORMAL", power_id: String = "") -> Dictionary:
	return {
		"suit": suit,
		"rank": rank,
		"pts": ScoreEng.get_base_card_chips(rank, 10),
		"edition": cls,
		"card_class": cls,
		"power_id": power_id,
		"wild": (power_id in ["SPEC_MIRROR", "SPEC_CHRONOS", "SPEC_JESTER", "SPEC_GAMBLER", "SPEC_ERA_RA"]),
		"rname": rank,
	}


func _run() -> void:
	print("=== PHASE B COMBO, AI, ECONOMY, PRESET & REGISTRY VERIFIER ===")

	# 1. Option A Symmetry across all 8 standard ranks
	var always_ok := func(_c: Dictionary) -> bool: return true
	for r in ComboRules.STANDARD_RANKS:
		var hand := [_card("CERVEN", r), _card("ZELEN", r), _card("GULA", r), _card("ZALUD", r)]
		var expected_max := 4 if r == "8" else 3
		_check(ComboRules.get_max_combo_for_rank(r, false) == expected_max, "Rank %s max combo == %d" % [r, expected_max])
		var p_pair := ComboRules.validate_combo([hand[0], hand[1]], always_ok)
		var p_triple := ComboRules.validate_combo([hand[0], hand[1], hand[2]], always_ok)
		var p_quad := ComboRules.validate_combo(hand, always_ok)
		_check(bool(p_pair["valid"]) and bool(p_triple["valid"]), "Player can play 2× and 3× %s" % r)
		_check(bool(p_quad["valid"]) == (r == "8"), "4× %s legality matches cap (%s)" % [r, str(r == "8")])
		var partners := ComboRules.find_combo_partners(hand, 0)
		_check(partners.size() == expected_max - 1, "find_combo_partners(%s) returns %d capped partners" % [r, expected_max - 1])
		var ai_enum := ComboRules.enumerate_legal_plays(hand, always_ok, true)
		var max_enum := 0
		for cand in ai_enum:
			max_enum = maxi(max_enum, (cand["indices"] as Array).size())
		_check(max_enum == expected_max, "AI enumerate_legal_plays(%s) max == %d (symmetrical)" % [r, expected_max])

	# Mixed standard ranks strictly rejected
	var mixed := ComboRules.validate_combo([_card("CERVEN", "7"), _card("CERVEN", "10")], always_ok)
	_check(not bool(mixed["valid"]), "Mixed standard ranks (7 + 10) rejected")

	# Ace damage progression 1 / 4 / 6
	var ace1 := ScoreEng.calculate_hand_score([_card("CERVEN", "E")], [], [], {"lang": "en"})
	var ace2 := ScoreEng.calculate_hand_score([_card("CERVEN", "E"), _card("ZELEN", "E")], [], [], {"lang": "en"})
	var ace3 := ScoreEng.calculate_hand_score([_card("CERVEN", "E"), _card("ZELEN", "E"), _card("GULA", "E")], [], [], {"lang": "en"})
	_check(int(ace1["ace_hp_damage"]) == 1 and int(ace2["ace_hp_damage"]) == 4 and int(ace3["ace_hp_damage"]) == 6,
		"Ace damage progression == 1/4/6", "got %d/%d/%d" % [ace1["ace_hp_damage"], ace2["ace_hp_damage"], ace3["ace_hp_damage"]])

	# 2. Honest Scoring & Labels (no fake x2 multiplier on 2-card linear sum)
	var ten2 := ScoreEng.calculate_hand_score([_card("CERVEN", "10"), _card("ZELEN", "10")], [], [], {"lang": "en"})
	_check(int(ten2["final_score"]) == 20, "2×10 linear sum == 20", "got %d" % int(ten2["final_score"]))
	_check(float(ten2["x_mult_product"]) == 1.0 and float(ten2["effective_mult"]) == 1.0, "2×10 real multiplier == 1.0")
	var slam2 := ScoreEng.get_slam_name(2, [_card("CERVEN", "10"), _card("ZELEN", "10")], "en")
	_check(not ("×2" in slam2) and not ("x2" in slam2), "2-card slam label has no misleading ×2", slam2)

	# 3. RANK_INVERSION_TIDE parity (7 scores 20, E scores 7)
	var inv_7 := ScoreEng.calculate_hand_score([_card("CERVEN", "7")], [], [], {"encounter_rule": "RANK_INVERSION_TIDE", "round_num": 1})
	var inv_e := ScoreEng.calculate_hand_score([_card("CERVEN", "E")], [], [], {"encounter_rule": "RANK_INVERSION_TIDE", "round_num": 1})
	_check(int(inv_7["final_score"]) == 20 and int(inv_e["final_score"]) == 7,
		"RANK_INVERSION_TIDE scores 7=20 and E=7", "got 7=%d, E=%d" % [inv_7["final_score"], inv_e["final_score"]])
	var ai_inv := RulesEng.choose_ai_play_plan(
		[_card("CERVEN", "7"), _card("CERVEN", "E")],
		{"encounter_rule": "RANK_INVERSION_TIDE", "round_num": 1, "active_suit": "CERVEN", "rng": RulesEng.create_seeded_rng(42), "campaign_difficulty": "master"},
		always_ok
	)
	_check(int(ai_inv["lead_idx"]) == 0, "Master AI chooses 7 over E under RANK_INVERSION_TIDE", "picked idx=%d" % int(ai_inv["lead_idx"]))

	# 4. Seeded objavy Phase 2 RNG reproducibility & variation
	var r1a := RulesEng.apply_phase2_turn_rule("objavy", [_card("CERVEN", "10")], [], RulesEng.create_seeded_rng(12345))
	var r1b := RulesEng.apply_phase2_turn_rule("objavy", [_card("CERVEN", "10")], [], RulesEng.create_seeded_rng(12345))
	_check(str(r1a["next_wind_suit"]) == str(r1b["next_wind_suit"]), "objavy Phase 2 RNG deterministic for identical seed")
	var seen_suits := {}
	for sd in range(1, 40):
		var rr := RulesEng.apply_phase2_turn_rule("objavy", [_card("CERVEN", "10")], [], RulesEng.create_seeded_rng(sd * 9973))
		seen_suits[str(rr["next_wind_suit"])] = true
	_check(seen_suits.size() >= 3, "objavy Phase 2 RNG varies across seeds", "suits=%s" % str(seen_suits.keys()))

	# 5. MERCHANT Gilded Leverage, MAGE 2/2 burst, THIEF Shadow Cut & SPEC_MIDAS economy cap
	var m_poor := ScoreEng.calculate_hand_score([_card("CERVEN", "10", "MERCHANT")], [], [], {"player_gold": 0})
	var m_rich := ScoreEng.calculate_hand_score([_card("CERVEN", "10", "MERCHANT")], [], [], {"player_gold": 90})
	_check(int(m_rich["final_score"]) > int(m_poor["final_score"]),
		"MERCHANT Gilded Leverage scales with player_gold", "poor=%d rich=%d" % [m_poor["final_score"], m_rich["final_score"]])
	var mage_full := _card("CERVEN", "10", "MAGE")
	mage_full["mage_charge"] = 2
	var mage_res := ScoreEng.calculate_hand_score([mage_full], [], [], {"lang": "en"})
	_check(int(mage_res["rival_drain"]) == 10 and absf(float(mage_res["x_mult_product"]) - 1.55) < 0.01 and int(mage_res["final_score"]) == 39,
		"MAGE 2/2 burst == +15, ×1.55, -10 Rival (base 10+15=25 * 1.55 = 39)",
		"score=%d xm=%.2f drain=%d" % [int(mage_res["final_score"]), float(mage_res["x_mult_product"]), int(mage_res["rival_drain"])])
	var thief_s := ScoreEng.calculate_hand_score([_card("CERVEN", "10", "THIEF")], [], [], {"lang": "en"})
	_check(int(thief_s["rival_drain"]) == 8 and absf(float(thief_s["x_mult_product"]) - 1.0) < 0.01 and int(thief_s["final_score"]) == 22,
		"THIEF single 10 == +12, ×1.0, -8 Rival (score=22)",
		"score=%d xm=%.2f drain=%d" % [int(thief_s["final_score"]), float(thief_s["x_mult_product"]), int(thief_s["rival_drain"])])
	var thief_7 := ScoreEng.calculate_hand_score([_card("CERVEN", "7", "THIEF")], [], [], {"lang": "en"})
	_check(int(thief_7["rival_drain"]) == 8 and absf(float(thief_7["x_mult_product"]) - 1.25) < 0.01,
		"THIEF ambush on 7 triggers ×1.25 & -8 Rival",
		"xm=%.2f drain=%d" % [float(thief_7["x_mult_product"]), int(thief_7["rival_drain"])])
	var thief_pair := ScoreEng.calculate_hand_score([_card("CERVEN", "10", "THIEF"), _card("ZELEN", "10", "NORMAL")], [], [], {"lang": "en"})
	_check(int(thief_pair["rival_drain"]) == 8 and absf(float(thief_pair["x_mult_product"]) - 1.25) < 0.01,
		"THIEF ambush on 2-card combo triggers ×1.25 & -8 Rival",
		"xm=%.2f drain=%d" % [float(thief_pair["x_mult_product"]), int(thief_pair["rival_drain"])])
	var thief_pwr := ScoreEng.calculate_hand_score([_card("CERVEN", "PWR", "THIEF", "SPEC_VAMPIRE")], [], [], {"lang": "en"})
	_check(int(thief_pwr["rival_drain"]) >= 8 and float(thief_pwr["x_mult_product"]) >= 1.25,
		"THIEF ambush on Power Card applies ×1.25 & drain",
		"xm=%.2f drain=%d" % [float(thief_pwr["x_mult_product"]), int(thief_pwr["rival_drain"])])
	# 4-class ANT_03_PTOLEMOS encounter entry & scoring smoke check
	var ptolemos: Dictionary = Atlas.get_encounter("antika", 2)
	_check(not ptolemos.is_empty() and str(ptolemos.get("encounter_rule", "")) == "PAPYRUS_AUCTION",
		"Reference duel ANT_03_PTOLEMOS resolves with PAPYRUS_AUCTION", str(ptolemos.get("encounter_rule", "")))
	for cls_id in ["MAGE", "KNIGHT", "THIEF", "MERCHANT"]:
		var cls_c := _card("CERVEN", "10", cls_id)
		var cls_ev := ScoreEng.calculate_hand_score([cls_c], [], [], {
			"encounter_rule": str(ptolemos.get("encounter_rule", "")),
			"boss_mod": str(ptolemos.get("boss_mod", "")),
			"round_num": 1,
			"player_gold": 80,
			"lang": "en",
		})
		_check(int(cls_ev["final_score"]) > 10, "ANT_03_PTOLEMOS class %s scores validly" % cls_id, "pts=%d" % int(cls_ev["final_score"]))
	var midas := Catalog.get_power_card("SPEC_MIDAS")
	_check(int(midas.get("cost", 0)) == 26 and int(midas.get("bonus_gold", 99)) < int(midas.get("cost", 0)),
		"SPEC_MIDAS cost=26 exceeds base gold yield", "cost=%s yield=%s" % [str(midas.get("cost")), str(midas.get("bonus_gold"))])

	# 6. Deck Wizard Presets & DECK_BUILDS validity (zero SPEC_ROYAL)
	for pr in DeckBuilderPanel.BEGINNER_PRESETS:
		var prid := str(pr.get("id", ""))
		var bid := str(pr.get("build_id", ""))
		_check(not Catalog.get_deck_build(bid).is_empty(), "Preset %s build_id valid: %s" % [prid, bid])
		for pid in (pr.get("powers", []) as Array):
			_check(not Catalog.get_power_card(str(pid)).is_empty(), "Preset %s power valid: %s" % [prid, str(pid)])
			_check(str(pid) != "SPEC_ROYAL", "Preset %s no longer references SPEC_ROYAL" % prid)
	for bd in Catalog.DECK_BUILDS:
		var b_id := str(bd.get("id", ""))
		_check(not (bd.get("default_bankai", []) as Array).is_empty(), "DECK_BUILD %s has default_bankai" % b_id)

	# 7. All 55 Atlas Encounters: explicit ai_strategy, unified rule metadata, zero duplicate signatures
	var all_encs: Array = []
	for eid in ["pravek_ua", "antika", "rim", "stredovek", "objavy", "prohibicia"]:
		all_encs.append_array(Atlas.get_era_encounters(eid))
	_check(all_encs.size() == 55, "Atlas defines 55 total encounters (5 demo + 50 campaign)", "got %d" % all_encs.size())
	var sigs := {}
	var dup_sigs: Array[String] = []
	var missing_strat := 0
	var missing_rule := 0
	for enc in all_encs:
		var id := str(enc.get("id", ""))
		var st := str(enc.get("ai_strategy", ""))
		if st == "" or not RulesEng.AI_STRATEGY_PROFILES.has(st):
			missing_strat += 1
			push_error("Missing/invalid ai_strategy on %s: %s" % [id, st])
		var rule := str(enc.get("encounter_rule", ""))
		if rule != "" and EncRules.get_rule_meta(rule).is_empty():
			missing_rule += 1
			push_error("Missing rule meta on %s: %s" % [id, rule])
		var sig := "%s|%s|%s|%s|%s" % [
			str(enc.get("encounter_type", "")),
			str(enc.get("objective_type", "")),
			rule,
			str(enc.get("boss_mod", "")),
			st,
		]
		if sigs.has(sig):
			dup_sigs.append("%s == %s (%s)" % [id, str(sigs[sig]), sig])
		sigs[sig] = id
	_check(missing_strat == 0, "All 55 encounters declare explicit valid ai_strategy", "missing=%d" % missing_strat)
	_check(missing_rule == 0, "All 55 encounter rules resolve in EncounterRulesEngine.get_rule_meta()", "missing=%d" % missing_rule)
	_check(dup_sigs.is_empty(), "Zero duplicate mechanical encounter signatures", str(dup_sigs))

	print("=== VERIFY_PHASE_B_COMBO_AND_PRESETS: %d passed, %d failed ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
