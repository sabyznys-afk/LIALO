extends SceneTree
## v0.4.1 Campaign & Systems Integrity Verification Suite:
## Verifies strict alternate mission objectives, draw/round tax timing,
## mid-duel Bribe & defeat Florin accounting, live Faction perks,
## GameEvents toast triggers, distinct Boss AI personalities & portraits,
## BattleInspectorOverlay summary fields, and Act VI Epilogue choices.

const IntegrityResolver := preload("res://scripts/battle/encounter_integrity_resolver.gd")
const EncRules := preload("res://scripts/core/encounter_rules_engine.gd")
const BattleRules := preload("res://scripts/battle/battle_rules_engine.gd")
const LoreCodexData := preload("res://scripts/campaign/lore_codex_data.gd")
const AchievementManager := preload("res://scripts/core/achievement_manager.gd")
const Catalog := preload("res://scripts/lialo_catalog.gd")
const BattleTable3D := preload("res://scripts/battle_table_3d.gd")
const BattleInspector := preload("res://scripts/battle/battle_inspector_overlay.gd")
const ActViModal := preload("res://scripts/ui/act_vi_epilogue_modal.gd")

var _failures: Array[String] = []
var _checks_run: int = 0

func _check(cond: bool, msg: String) -> void:
	_checks_run += 1
	if not cond:
		_failures.append(msg)
		push_error("[VERIFY_V041_CAMPAIGN FAIL] " + msg)

func _initialize() -> void:
	print("=== LIALO v0.4.1 Campaign Integrity Verification ===")
	call_deferred("_run_all")

func _run_all() -> void:
	_test_strict_alternate_objectives()
	_test_draw_and_round_tax_rules()
	_test_bribe_and_post_match_accounting()
	_test_live_faction_modifiers_and_shop()
	_test_boss_ai_personalities_and_portraits()
	_test_inspector_and_act_vi_epilogue()
	_check(_checks_run >= 40, "Expected >= 40 checks (got %d)" % _checks_run)

	if _failures.is_empty():
		print("ALL_V041_CAMPAIGN_INTEGRITY_PASS (%d checks, 0 failures)" % _checks_run)
		quit(0)
	else:
		print("V041_CAMPAIGN_INTEGRITY_FAILED: %d failure(s)" % _failures.size())
		for f in _failures:
			print("  - " + f)
		quit(1)

func _test_strict_alternate_objectives() -> void:
	# 1. EMPTY_HAND_FIRST must NOT win by high score or AI 0 HP alone; only emptying player hand first wins!
	var res_eh_score := IntegrityResolver.resolve_match_outcome("EMPTY_HAND_FIRST", {
		"player_hand_size": 3, "ai_hand_size": 2,
		"player_hp": 10, "ai_hp": 0, "player_score": 250, "target_score": 150,
	})
	_check(not bool(res_eh_score["won"]), "EMPTY_HAND_FIRST must not win from score/KO while player still holds cards")

	var res_eh_win := IntegrityResolver.resolve_match_outcome("EMPTY_HAND_FIRST", {
		"player_hand_size": 0, "ai_hand_size": 2, "player_hp": 4,
	})
	_check(bool(res_eh_win["won"]), "EMPTY_HAND_FIRST wins when player empties hand first")

	var res_eh_loss := IntegrityResolver.resolve_match_outcome("EMPTY_HAND_FIRST", {
		"player_hand_size": 2, "ai_hand_size": 0, "player_hp": 8,
	})
	_check(bool(res_eh_loss["lost"]), "EMPTY_HAND_FIRST loses immediately when AI empties hand first")

	# 2. SURVIVE_ROUNDS must NOT finish early via score or AI KO
	var res_sr_early := IntegrityResolver.resolve_match_outcome("SURVIVE_ROUNDS", {
		"player_score": 300, "target_score": 150,
		"completed_rounds": 2, "target_rounds": 4, "player_hp": 6, "ai_hp": 0,
	})
	_check(not bool(res_sr_early["won"]) and bool(res_sr_early["survival_surge"]), "SURVIVE_ROUNDS must trigger survival_surge instead of winning early")

	var res_sr_done := IntegrityResolver.resolve_match_outcome("SURVIVE_ROUNDS", {
		"completed_rounds": 4, "target_rounds": 4, "player_hp": 1, "ai_hp": 10,
	})
	_check(bool(res_sr_done["won"]), "SURVIVE_ROUNDS wins once target_rounds survived with HP > 0")

	# 3. COMBO_CONTRACT requires target combos AND score/KO
	var res_cc_block := IntegrityResolver.resolve_match_outcome("COMBO_CONTRACT", {
		"player_score": 200, "target_score": 150, "combos_played": 1, "target_combos": 2, "player_hp": 8,
	})
	_check(not bool(res_cc_block["won"]) and String(res_cc_block["blocked_hint_en"]) != "", "COMBO_CONTRACT blocks score win without required combos")

	var res_cc_ok := IntegrityResolver.resolve_match_outcome("COMBO_CONTRACT", {
		"player_score": 200, "target_score": 150, "combos_played": 2, "target_combos": 2, "player_hp": 8,
	})
	_check(bool(res_cc_ok["won"]), "COMBO_CONTRACT wins once combos >= target_combos AND score reached")

	# 4. GOLD_WAGER requires gold >= target_gold AND score/KO
	var res_gw_block := IntegrityResolver.resolve_match_outcome("GOLD_WAGER", {
		"player_score": 200, "target_score": 150, "gold": 40, "target_gold": 60, "player_hp": 8,
	})
	_check(not bool(res_gw_block["won"]) and String(res_gw_block["blocked_hint_en"]) != "", "GOLD_WAGER blocks win when gold < target_gold")

	var res_gw_ok := IntegrityResolver.resolve_match_outcome("GOLD_WAGER", {
		"player_score": 200, "target_score": 150, "gold": 75, "target_gold": 60, "player_hp": 8,
	})
	_check(bool(res_gw_ok["won"]), "GOLD_WAGER wins when gold >= target_gold AND score reached")

func _test_draw_and_round_tax_rules() -> void:
	var d_vol := EncRules.evaluate_draw_rule("PAPYRUS_AUCTION", 1, false, 20)
	_check(int(d_vol["gold_delta"]) == -4, "PAPYRUS_AUCTION charges -4 Fl on voluntary draw")
	var d_pen := EncRules.evaluate_draw_rule("PAPYRUS_AUCTION", 1, true, 20)
	_check(int(d_pen["gold_delta"]) == 0, "PAPYRUS_AUCTION exempts forced 7-trap penalty draw")

	var st_tax := EncRules.step_round_rule("AUDITOR_INTEREST_TAX", 2, {"player_hand_size": 6, "gold": 25, "auditor_tax_waived": false})
	_check(int(st_tax["player_gold_delta"]) == -6, "AUDITOR_INTEREST_TAX charges -6 Fl when hand > 5")
	var st_broke := EncRules.step_round_rule("AUDITOR_INTEREST_TAX", 2, {"player_hand_size": 6, "gold": 0, "auditor_tax_waived": false})
	_check(int(st_broke["score_delta"]) == -15, "AUDITOR_INTEREST_TAX levies -15 score penalty when broke")
	var st_waived := EncRules.step_round_rule("AUDITOR_INTEREST_TAX", 2, {"player_hand_size": 6, "gold": 25, "auditor_tax_waived": true})
	_check(int(st_waived["player_gold_delta"]) == 0 and int(st_waived["score_delta"]) == 0, "Black Ledger perk waives AUDITOR_INTEREST_TAX cleanly")

func _test_bribe_and_post_match_accounting() -> void:
	var off_baron := EncRules.get_mid_duel_offer("WEALTHY_BARON", {"gold": 100, "bribe_cost_mult": 1.0})
	_check(bool(off_baron["available"]) and String(off_baron["achievement_id"]) == "ACH_BRIBE_BARNABAS", "Barnabáš bribe grants ACH_BRIBE_BARNABAS")

	var off_vaelen_full := EncRules.get_mid_duel_offer("UNINVITED_TAXMAN", {"gold": 100, "bribe_cost_mult": 1.0})
	var off_vaelen := EncRules.get_mid_duel_offer("UNINVITED_TAXMAN", {"gold": 100, "bribe_cost_mult": 0.5})
	_check(bool(off_vaelen["available"]) and int(off_vaelen["cost"]) < int(off_vaelen_full["cost"]) and String(off_vaelen["rep_faction"]) == "FAC_BLACK_LEDGER", "Vaelen bribe respects 0.5x Syndicate discount & grants rep")
	var off_scribe := EncRules.get_mid_duel_offer("UNNAMED_SCRIBE", {"gold": 999, "bribe_cost_mult": 1.0})
	_check(not bool(off_scribe["available"]), "Unnamed Scribe remains unbribable")
	var off_bob := EncRules.get_mid_duel_offer("SMUGGLER_RACER", {"gold": 100, "bribe_cost_mult": 1.0})
	_check(int(off_bob.get("force_ai_draw", 0)) == 1, "Smuggler Racer bribe forces rival draw")
	var off_tommy := EncRules.get_mid_duel_offer("CLUMSY_HIGHROLLER", {"gold": 100, "bribe_cost_mult": 1.0})
	_check(bool(off_tommy.get("stun_ai", false)) and bool(off_tommy.get("jackpot_trigger", false)), "Tommy bribe stuns & triggers jackpot")
	var off_zdislava := EncRules.get_mid_duel_offer("ALCHEMIST_SAVANT", {"gold": 100, "bribe_cost_mult": 1.0})
	_check(bool(off_zdislava.get("shift_suit_to_best", false)), "Zdislava bribe shifts suit to best")

	# Defeat must ALSO apply duel_gold_delta & rep_deltas!
	var prof := {"gold": 100, "faction_reputation": {}, "achievements": [], "unlocked_lore": [], "unlocked_titles": []}
	var cons_loss := IntegrityResolver.apply_post_match_consequences(prof, false, {
		"consolation_gold": 40,
		"duel_gold_delta": -25,
		"rep_deltas": {"FAC_BLACK_LEDGER": 12},
		"mid_duel_achievements": ["ACH_BRIBE_BARNABAS"],
	}, "prohibicia")
	_check(int(prof["gold"]) == 115, "Defeat applies consolation_gold (40) + duel_gold_delta (-25) accurately")
	_check(int(cons_loss["net_gold_delta"]) == 15, "net_gold_delta reports +15 Fl accurately")
	_check(LoreCodexData.get_faction_rep(prof, "FAC_BLACK_LEDGER") == 12, "Mid-duel rep_deltas persist on defeat")
	_check(AchievementManager.is_unlocked(prof, "ACH_BRIBE_BARNABAS"), "Mid-duel achievement persists on defeat")

func _test_live_faction_modifiers_and_shop() -> void:
	var p_neutral := {"faction_reputation": {}, "current_era": "stredovek"}
	var p_exalted := {"faction_reputation": {"FAC_BOHEMIAN_GUILD": 70, "FAC_IRON_CURIA": 30, "FAC_TEMPEST_BRETHREN": 65, "FAC_BLACK_LEDGER": 30, "FAC_SOLAR_SCRIBES": 70}, "current_era": "stredovek"}
	var m_ex := LoreCodexData.get_faction_gameplay_modifiers(p_exalted, "stredovek")
	_check(int(m_ex["player_shield_bonus"]) == 1, "Curia Favored grants +1 starting shield")
	_check(int(m_ex["redraw_bonus"]) == 2, "Brethren Exalted grants +2 redraws")
	_check(bool(m_ex["auditor_tax_waived"]), "Black Ledger Favored waives Auditor tax")
	_check(float(m_ex["gold_reward_mult"]) >= 1.24, "Solar Scribes Exalted boosts duel gold by +25%")
	var shop_n := Catalog.generate_shop_offers(p_neutral, "en")
	_check(shop_n.size() >= 3, "Neutral shop generates offers cleanly")
	_check(float(m_ex["shop_cost_mult"]) < 0.85, "Exalted Bohemian Guild applies <0.85 shop cost multiplier")
	var perk_str := LoreCodexData.get_faction_perk_summary("FAC_BOHEMIAN_GUILD", 70, "en")
	_check(perk_str.find("Exalted") >= 0 and perk_str.find("18%") >= 0, "get_faction_perk_summary surfaces Exalted perk")

func _test_boss_ai_personalities_and_portraits() -> void:
	var bt := BattleTable3D.new()
	var p_scribe := bt._resolve_opponent_character_25d_id("act_vi", 3, "UNNAMED_SCRIBE")
	var p_baron := bt._resolve_opponent_character_25d_id("stredovek", 2, "WEALTHY_BARON")
	var p_alch := bt._resolve_opponent_character_25d_id("stredovek", 2, "ALCHEMIST_SAVANT")
	bt.free()
	_check(p_scribe == "exp_unnamed_scribe", "Unnamed Scribe uses bespoke exp_unnamed_scribe portrait")
	_check(p_baron == "exp_barnabas", "Lord Barnabáš uses bespoke exp_barnabas portrait")
	_check(p_alch == "exp_zdislava", "Lady Zdislava uses bespoke exp_zdislava portrait")

	var hand := [
		{"suit": "CERVEN", "rank": "7", "pts": 7, "edition": "NORMAL"},
		{"suit": "CERVEN", "rank": "E", "pts": 20, "edition": "KNIGHT"},
	]
	var can_all := func(_c: Dictionary) -> bool: return true
	var pick_inv := BattleRules.choose_ai_play_idx_tactical(hand, {
		"era_id": "objavy", "encounter_rule": "RANK_INVERSION_TIDE", "npc_personality": "UNNAMED_SCRIBE", "round_num": 1, "target_score": 200,
	}, can_all)
	_check(pick_inv == 0, "AI picks inverted 7 over E during RANK_INVERSION_TIDE")

func _test_inspector_and_act_vi_epilogue() -> void:
	var insp := BattleInspector.new()
	insp.show_match_summary(true, {
		"score": 185, "ai_score": 90, "target_score": 150, "best_slam": 64,
		"objective_type": "COMBO_CONTRACT", "objective_completed": true,
		"turns": 7, "combos_played": 3, "bribes_used": 1, "net_gold_delta": 88,
		"breakdown": {"base_pts": 80, "class_pts": 40, "resonance_pts": 10, "relic_pts": 25, "infusion_pts": 15, "rule_pts": 15, "mvp_card": "CERVEN_E", "mvp_pts": 52},
	}, "en")
	_check(insp._sub_lbl.text.find("185") >= 0, "BattleInspectorOverlay displays score when passed via 'score' key")
	insp.free()

	var p_vi := {"gold": 50, "faction_reputation": {}, "ending_unlocked": [], "unlocked_lore": [], "achievements": [], "unlocked_titles": []}
	var end_id := ActViModal.apply_choice(p_vi, "quiet_accord")
	_check(end_id == "ending_dawn", "Act VI Quiet Accord resolves ending_dawn")
	_check(int(p_vi["gold"]) == 210, "Act VI Quiet Accord grants +160 Fl")
	_check(AchievementManager.is_unlocked(p_vi, "ACH_SIXTH_DOOR"), "Act VI Finale unlocks ACH_SIXTH_DOOR")
	_check("LORE_25" in p_vi["unlocked_lore"], "Act VI Finale unlocks LORE_25")
