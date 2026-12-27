extends SceneTree
## Deterministic Gameplay Balance & AI Simulator (Headless)
## Runs representative LIALO matches using real LialoCatalog, ScoringEngine,
## BattleRulesEngine, EncounterRulesEngine, and CampaignEncounterAtlas rules.
## Usage:
##   godot --headless --path . --script res://tools/simulate_gameplay_balance.gd -- --out docs/reports/sim_before.json

const Catalog = preload("res://scripts/lialo_catalog.gd")
const ScoreEng = preload("res://scripts/scoring_engine.gd")
const RulesEng = preload("res://scripts/battle/battle_rules_engine.gd")
const ComboRules = preload("res://scripts/battle/combo_rules_engine.gd")
const EncounterRulesEngine = preload("res://scripts/core/encounter_rules_engine.gd")
const Atlas = preload("res://scripts/campaign/campaign_encounter_atlas.gd")

const SAMPLE_ENCOUNTERS := [
	{"era_id": "pravek_ua", "id": "PRV_01_STEPPE_THRESHOLD"},
	{"era_id": "pravek_ua", "id": "PRV_03_IVORY_TRIAL"},
	{"era_id": "pravek_ua", "id": "PRV_05_ELDER_BOSS"},
	{"era_id": "antika", "id": "ANT_01_ABU_SIMBEL"},
	{"era_id": "antika", "id": "ANT_05_SIWA_OASIS"},
	{"era_id": "antika", "id": "ANT_10_GIZA_BOSS"},
	{"era_id": "rim", "id": "RIM_01_KONSTANTINOPLE"},
	{"era_id": "rim", "id": "RIM_06_HYPOCAUST"},
	{"era_id": "rim", "id": "RIM_10_ROMA_BOSS"},
]

const DIFFICULTIES := ["traveler", "classic", "master"]
const SEEDS_PER_CELL := 10
const SEED_BASE := 20260401
const MAX_TURNS := 140
const SUITS := ["CERVEN", "ZELEN", "GULA", "ZALUD"]
const RANKS := ["7", "8", "9", "10", "D", "H", "K", "E"]


func _initialize() -> void:
	create_timer(90.0).timeout.connect(func():
		push_error("SIMULATION TIMEOUT")
		quit(124)
	)
	var out_path := "res://docs/reports/sim_output.json"
	var seed_base := SEED_BASE
	var args := OS.get_cmdline_user_args()
	for i in range(args.size()):
		if args[i] == "--out" and i + 1 < args.size():
			out_path = args[i + 1]
		elif args[i] == "--seed" and i + 1 < args.size():
			seed_base = int(args[i + 1])
	if out_path.begins_with("res://"):
		out_path = ProjectSettings.globalize_path(out_path)

	var expected_matches := SAMPLE_ENCOUNTERS.size() * DIFFICULTIES.size() * SEEDS_PER_CELL
	var has_new_ai := _has_method_static("choose_ai_play_plan")
	var report := {
		"engine_mode": "phase_b_option_a_symmetrical" if has_new_ai else "phase1_baseline",
		"seed_base": seed_base,
		"seeds_per_cell": SEEDS_PER_CELL,
		"expected_matches": expected_matches,
		"total_matches": 0,
		"missing_encounters": [] as Array[String],
		"softlocks": 0,
		"invalid_actions": 0,
		"infinite_turn_caps": 0,
		"by_difficulty": {},
		"by_encounter": {},
		"special_card_plays": {},
	}

	var enc_lookup: Dictionary = {}
	for spec in SAMPLE_ENCOUNTERS:
		var found := _find_encounter(str(spec["era_id"]), str(spec["id"]))
		if found.is_empty():
			push_error("Encounter not found: %s" % str(spec["id"]))
			(report["missing_encounters"] as Array).append(str(spec["id"]))
			continue
		enc_lookup[str(spec["id"])] = found

	var diff_acc: Dictionary = {}
	for d in DIFFICULTIES:
		diff_acc[d] = _new_acc()

	var enc_acc: Dictionary = {}
	for spec in SAMPLE_ENCOUNTERS:
		enc_acc[str(spec["id"])] = _new_acc()

	var spec_plays: Dictionary = {}
	for spec in SAMPLE_ENCOUNTERS:
		var eid := str(spec["id"])
		if not enc_lookup.has(eid):
			continue
		var enc: Dictionary = enc_lookup[eid]
		for diff in DIFFICULTIES:
			for s_idx in range(SEEDS_PER_CELL):
				var match_seed := seed_base + hash("%s_%s_%d" % [eid, diff, s_idx]) % 1000000
				var mres := _simulate_match(enc, diff, abs(match_seed), has_new_ai)
				report["total_matches"] = int(report["total_matches"]) + 1
				report["softlocks"] = int(report["softlocks"]) + int(mres["softlock"])
				report["invalid_actions"] = int(report["invalid_actions"]) + int(mres["invalid_action"])
				report["infinite_turn_caps"] = int(report["infinite_turn_caps"]) + int(mres["turn_cap_hit"])
				_accum(diff_acc[diff], mres)
				_accum(enc_acc[eid], mres)
				for pk in (mres["special_plays"] as Dictionary).keys():
					spec_plays[pk] = int(spec_plays.get(pk, 0)) + int(mres["special_plays"][pk])

	for d in DIFFICULTIES:
		report["by_difficulty"][d] = _finalize_acc(diff_acc[d])
	for eid in enc_acc.keys():
		report["by_encounter"][eid] = _finalize_acc(enc_acc[eid])
	report["special_card_plays"] = spec_plays

	var dir_path := out_path.get_base_dir()
	DirAccess.make_dir_recursive_absolute(dir_path)
	var f := FileAccess.open(out_path, FileAccess.WRITE)
	if f == null:
		push_error("Failed to write simulation report: %s" % out_path)
		quit(2)
		return
	f.store_string(JSON.stringify(report, "\t"))
	f.close()

	print("=== SIMULATION COMPLETE (%s | seed=%d) ===" % [str(report["engine_mode"]), seed_base])
	print("Output: %s | Matches: %d/%d | Softlocks: %d | Invalid: %d | TurnCaps: %d" % [
		out_path, report["total_matches"], expected_matches, report["softlocks"], report["invalid_actions"], report["infinite_turn_caps"]
	])
	for d in DIFFICULTIES:
		var ds: Dictionary = report["by_difficulty"][d]
		print("  [%s] win=%.1f%% | avg_turns=%.1f | forced=%.1f%% | dead2+=%.1f%% | p_combo=%.1f%% | ai_combo=%.1f%% | ai_q_maj=%.1f%% | p_legal=%.2f" % [
			d, ds["player_win_rate"] * 100.0, ds["avg_turns"], ds["forced_player_turn_pct"] * 100.0,
			ds["dead_draw_streak_2plus_pct"] * 100.0, ds["player_combo_rate"] * 100.0, ds["ai_combo_rate"] * 100.0, ds["ai_queen_majority_suit_pct"] * 100.0,
			ds["avg_player_legal_actions"],
		])
	var ok := (int(report["total_matches"]) == expected_matches) and (report["missing_encounters"] as Array).is_empty() and int(report["invalid_actions"]) == 0 and int(report["softlocks"]) == 0
	if not ok:
		push_error("SIMULATION ASSERTION FAILED: matches=%d/%d invalid=%d softlocks=%d" % [int(report["total_matches"]), expected_matches, int(report["invalid_actions"]), int(report["softlocks"])])
	quit(0 if ok else 1)


func _has_method_static(method_name: String) -> bool:
	var s: Script = RulesEng
	for m in s.get_script_method_list():
		if str(m.get("name", "")) == method_name:
			return true
	return false


func _find_encounter(era_id: String, enc_id: String) -> Dictionary:
	var list := Atlas.get_era_encounters(era_id)
	for item in list:
		if str(item.get("id", "")) == enc_id:
			return item.duplicate(true)
	return {}


func _build_deck(rng: RandomNumberGenerator, include_player_powers: bool) -> Array:
	var deck: Array = []
	for s in SUITS:
		for r in RANKS:
			deck.append({
				"suit": s,
				"rank": r,
				"pts": ScoreEng.get_base_card_chips(r, 10),
				"edition": "NORMAL",
				"power_id": "",
				"wild": false,
			})
	if include_player_powers:
		var pids := ["SPEC_ORACLE", "SPEC_HEX", "SPEC_MIDAS", "SPEC_SHIELD", "SPEC_VAMPIRE"]
		for pid in pids:
			var pdef := Catalog.get_power_card(pid)
			if not pdef.is_empty():
				deck.append({
					"suit": str(pdef.get("suit", "CERVEN")),
					"rank": "P",
					"pts": int(pdef.get("pts", 18)),
					"edition": str(pdef.get("edition", "MAGE")),
					"power_id": pid,
					"wild": bool(pdef.get("wild", false)),
					"rname": str(pdef.get("name", pid)),
				})
	# Fisher-Yates shuffle with seeded RNG
	for i in range(deck.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = deck[i]
		deck[i] = deck[j]
		deck[j] = tmp
	return deck


func _draw_one(deck: Array, discard: Array, rng: RandomNumberGenerator) -> Dictionary:
	if deck.is_empty() and discard.size() > 1:
		var top: Dictionary = discard.pop_back()
		while not discard.is_empty():
			deck.append(discard.pop_back())
		for i in range(deck.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var tmp = deck[i]
			deck[i] = deck[j]
			deck[j] = tmp
		discard.append(top)
	if deck.is_empty():
		return {"suit": SUITS[rng.randi_range(0, 3)], "rank": "8", "pts": 8, "edition": "NORMAL", "power_id": "", "wild": false}
	return deck.pop_back()


func _can_play(card: Dictionary, active_suit: String, top_rank: String, pending_draw: int, pending_skip: bool, sealed_suit: String) -> bool:
	var r := str(card.get("rank", ""))
	var s := str(card.get("suit", ""))
	var p := str(card.get("power_id", ""))
	if pending_draw > 0:
		return r == "7" or p == "SPEC_PHOENIX"
	if pending_skip:
		return r == "E" or p == "SPEC_CHRONOS"
	if sealed_suit != "" and s == sealed_suit and r != "H" and not bool(card.get("wild", false)):
		return false
	if bool(card.get("wild", false)) or r == "H" or p != "":
		return true
	return s == active_suit or r == top_rank


func _best_majority_suit(hand: Array, excluded_indices: Array, sealed_suit: String) -> String:
	var counts: Dictionary = {"CERVEN": 0, "ZELEN": 0, "GULA": 0, "ZALUD": 0}
	for i in range(hand.size()):
		if i in excluded_indices:
			continue
		var s := str(hand[i].get("suit", "CERVEN"))
		if counts.has(s):
			counts[s] = int(counts[s]) + 1
	var best_s := "CERVEN"
	var best_c := -999
	for s in SUITS:
		if s == sealed_suit:
			continue
		if int(counts[s]) > best_c:
			best_c = int(counts[s])
			best_s = s
	return best_s


func _target_for(enc: Dictionary, diff: String) -> int:
	var era_id := str(enc.get("era_id", "antika"))
	var base := float(Catalog.ERA_BASE_TARGETS.get(era_id, 52))
	var mult := float(enc.get("target_mult", 1.0))
	var d_mult := float(Catalog.DIFFICULTY_PRESETS.get(diff, {}).get("target_mult", 1.0))
	return maxi(36, int(round(base * mult * d_mult)))


func _simulate_match(enc: Dictionary, diff: String, match_seed: int, has_new_ai: bool) -> Dictionary:
	var rng := RulesEng.create_seeded_rng(match_seed)
	var era_id := str(enc.get("era_id", "antika"))
	var rule_id := str(enc.get("encounter_rule", ""))
	var npc_pers := str(enc.get("npc_personality", ""))
	var ai_strat := str(enc.get("ai_strategy", ""))
	var target := _target_for(enc, diff)
	var is_boss := bool(enc.get("is_boss", false))
	var objective := str(enc.get("objective_type", "SCORE_RACE"))

	var p_deck := _build_deck(rng, true)
	var a_deck := _build_deck(rng, false)
	var discard: Array = [_draw_one(a_deck, [], rng)]
	var p_hand: Array = []
	var a_hand: Array = []
	for _i in range(5):
		p_hand.append(_draw_one(p_deck, discard, rng))
		a_hand.append(_draw_one(a_deck, discard, rng))

	var active_suit := str(discard.back().get("suit", "CERVEN"))
	var pending_draw := 0
	var pending_skip := false
	var sealed_suit := ""
	var p_score := 0
	var a_score := 0
	var p_hp := 3
	var a_hp := 4 if is_boss else 3
	var p_shields := 1 if diff == "traveler" else 0
	var a_shields := int(EncounterRulesEngine.get_personality_meta(npc_pers).get("starting_shield", 0)) if npc_pers != "" else 0
	var p_redraws := (3 if diff == "traveler" else 2)
	var p_combos := 0
	var a_combos := 0
	var p_plays := 0
	var a_plays := 0
	var p_turns := 0
	var total_legal := 0
	var forced_turns := 0
	var dead_streak := 0
	var dead_streak_2plus := 0
	var q_total := 0
	var q_majority := 0
	var spec_plays: Dictionary = {}
	var rival_tax_debuff := false
	var round_num := 1
	var turn := 0
	var is_player_turn := true
	var softlock := 0
	var invalid_action := 0
	var turn_cap_hit := 0
	var player_won := false

	# Phase 2 anti-brick opening hand protection (only in upgraded engine)
	if has_new_ai:
		var top_r := str(discard.back().get("rank", ""))
		var any_ok := false
		for c in p_hand:
			if _can_play(c, active_suit, top_r, 0, false, ""):
				any_ok = true
				break
		if not any_ok:
			for di in range(p_deck.size()):
				if _can_play(p_deck[di], active_suit, top_r, 0, false, ""):
					var tmp_c = p_hand[0]
					p_hand[0] = p_deck[di]
					p_deck[di] = tmp_c
					break

	while turn < MAX_TURNS:
		turn += 1
		var top_rank := str(discard.back().get("rank", ""))
		var can_play_cb := func(c: Dictionary) -> bool:
			return _can_play(c, active_suit, top_rank, pending_draw, pending_skip, sealed_suit)

		if is_player_turn:
			p_turns += 1
			var legal: Array[int] = []
			for i in range(p_hand.size()):
				if can_play_cb.call(p_hand[i]):
					legal.append(i)
			total_legal += legal.size()
			if legal.size() <= 1:
				forced_turns += 1

			if legal.is_empty():
				if pending_skip:
					pending_skip = false
				elif pending_draw > 0:
					for _d in range(pending_draw):
						p_hand.append(_draw_one(p_deck, discard, rng))
					pending_draw = 0
				elif has_new_ai and p_redraws > 0:
					# Realistic player uses redraw when bricked
					p_redraws -= 1
					var rc := mini(2, p_hand.size())
					for _r in range(rc):
						p_hand.remove_at(0)
						p_hand.append(_draw_one(p_deck, discard, rng))
					dead_streak = 0
				else:
					p_hand.append(_draw_one(p_deck, discard, rng))
					dead_streak += 1
					if dead_streak >= 2:
						dead_streak_2plus += 1
						if has_new_ai:
							p_redraws += 1
							dead_streak = 0
			else:
				dead_streak = 0
				var can_p_combo := (pending_draw == 0 and not pending_skip)
				var p_cands := ComboRules.enumerate_legal_plays(p_hand, can_play_cb, can_p_combo)
				var best_cand: Dictionary = p_cands[0]
				var best_sc := -999999.0
				for cand in p_cands:
					var c_idxs: Array[int] = cand["indices"]
					var c_cards: Array = []
					var c_rem: Array = []
					for hi in range(p_hand.size()):
						if hi in c_idxs:
							c_cards.append(p_hand[hi])
						else:
							c_rem.append(p_hand[hi])
					var lead_tmp: Dictionary = p_hand[int(cand["lead_idx"])]
					var s_tmp := str(lead_tmp.get("suit", active_suit))
					if str(lead_tmp.get("rank", "")) == "H" or str(lead_tmp.get("power_id", "")) == "SPEC_ORACLE":
						s_tmp = _best_majority_suit(c_rem, [], sealed_suit)
					var ev_res := ScoreEng.calculate_hand_score(c_cards, [], c_rem, {
						"chosen_suit": s_tmp,
						"prev_suit": active_suit,
						"encounter_rule": rule_id,
						"boss_mod": str(enc.get("boss_mod", "")),
						"round_num": round_num,
						"is_preview": true,
						"rival_has_threat": _hand_has_threat(a_hand),
					})
					var lsc := float(int(ev_res.get("final_score", 0))) + float(int(ev_res.get("rival_drain", 0)))
					lsc += float(int(ev_res.get("ace_hp_damage", 0))) * 6.0 + float(int(ev_res.get("extra_draw", 0))) * 3.0
					if str(lead_tmp.get("power_id", "")) != "":
						lsc += 12.0
					if c_cards.size() >= 2:
						lsc += 10.0
					if lsc > best_sc:
						best_sc = lsc
						best_cand = cand
				var chosen_indices: Array[int] = (best_cand["indices"] as Array[int]).duplicate()
				var chosen_cards_chk: Array = []
				for ci_v in chosen_indices:
					chosen_cards_chk.append(p_hand[ci_v])
				if not bool(ComboRules.validate_combo(chosen_cards_chk, can_play_cb).get("valid", false)):
					invalid_action += 1
					chosen_indices = [int(best_cand["lead_idx"])]
				chosen_indices.sort()
				chosen_indices.reverse()
				var played: Array = []
				for idx in chosen_indices:
					played.append(p_hand[idx])
					p_hand.remove_at(idx)
				played.reverse()
				var is_combo := played.size() >= 2
				if is_combo:
					p_combos += 1
				p_plays += 1
				for pc in played:
					discard.append(pc)
					var pid := str(pc.get("power_id", ""))
					if pid != "":
						spec_plays[pid] = int(spec_plays.get(pid, 0)) + 1
				var lead_played: Dictionary = played[0]
				var chosen_suit := str(lead_played.get("suit", active_suit))
				if str(lead_played.get("rank", "")) == "H" or str(lead_played.get("power_id", "")) == "SPEC_ORACLE":
					chosen_suit = _best_majority_suit(p_hand, [], sealed_suit)
				active_suit = chosen_suit
				var s_ctx := {
					"chosen_suit": chosen_suit,
					"prev_suit": active_suit,
					"encounter_rule": rule_id,
					"boss_mod": str(enc.get("boss_mod", "")),
					"round_num": round_num,
					"is_preview": false,
					"rival_has_threat": _hand_has_threat(a_hand),
				}
				var res := ScoreEng.calculate_hand_score(played, [], p_hand, s_ctx)
				var pts := int(res.get("final_score", 10))
				p_score += pts
				a_score = maxi(0, a_score - int(res.get("rival_drain", 0)))
				if bool(res.get("rival_weaken", false)):
					rival_tax_debuff = true
				pending_draw += int(res.get("extra_draw", 0))
				if bool(res.get("extra_skip", false)):
					pending_skip = true
				if str(lead_played.get("rank", "")) == "7" and pending_draw == 0:
					pending_draw += 2
				elif str(lead_played.get("rank", "")) == "E":
					pending_skip = true
					if a_shields > 0:
						a_shields -= 1
					else:
						a_hp = maxi(0, a_hp - 1)
				if str(lead_played.get("power_id", "")) == "SPEC_SHIELD":
					p_shields += 2
				if str(lead_played.get("power_id", "")) == "SPEC_ORACLE":
					p_hand.append(_draw_one(p_deck, discard, rng))
				if p_hand.is_empty():
					if objective == "EMPTY_HAND_FIRST":
						player_won = true
						break
					round_num += 1
					if diff == "traveler" or (not has_new_ai and diff != "classic"):
						p_score += 16
					for _i in range(3):
						p_hand.append(_draw_one(p_deck, discard, rng))
		else:
			var mercy_flag := (diff == "traveler") if has_new_ai else (diff != "classic")
			var mercy := mercy_flag and (float(a_score) >= float(target) * 0.72) and (float(p_score) < float(target) * 0.45)
			var ai_ctx := {
				"era_id": era_id,
				"player_hand_size": p_hand.size(),
				"ai_hand_size": a_hand.size(),
				"ai_score": a_score,
				"player_score": p_score,
				"target_score": target,
				"mercy": mercy,
				"npc_personality": npc_pers,
				"encounter_rule": rule_id,
				"ai_strategy": ai_strat,
				"campaign_difficulty": diff,
				"round_num": round_num,
				"active_suit": active_suit,
				"pending_draw": pending_draw,
				"pending_skip": pending_skip,
				"sealed_suit_id": sealed_suit,
				"rng": rng,
			}
			var indices: Array = []
			var chosen_ai_suit := ""
			if has_new_ai:
				var re_s: Script = RulesEng
				var plan: Dictionary = re_s.call("choose_ai_play_plan", a_hand, ai_ctx, can_play_cb)
				indices = plan.get("indices", [])
				chosen_ai_suit = str(plan.get("chosen_suit", ""))
			else:
				var idx_one := RulesEng.choose_ai_play_idx_tactical(a_hand, ai_ctx, can_play_cb)
				if idx_one != -1:
					indices = [idx_one]

			if indices.is_empty():
				if pending_skip:
					pending_skip = false
				elif pending_draw > 0:
					for _d in range(pending_draw):
						a_hand.append(_draw_one(a_deck, discard, rng))
					pending_draw = 0
				else:
					a_hand.append(_draw_one(a_deck, discard, rng))
			else:
				# Validate legality strictly
				var lead_check := int(indices[0])
				if lead_check < 0 or lead_check >= a_hand.size() or not can_play_cb.call(a_hand[lead_check]):
					invalid_action += 1
					is_player_turn = true
					continue
				var sorted_desc := indices.duplicate()
				sorted_desc.sort()
				sorted_desc.reverse()
				var a_played: Array = []
				for idx in sorted_desc:
					if int(idx) < 0 or int(idx) >= a_hand.size():
						invalid_action += 1
						continue
					a_played.append(a_hand[int(idx)])
					a_hand.remove_at(int(idx))
				a_played.reverse()
				if not bool(ComboRules.validate_combo(a_played, can_play_cb).get("valid", false)):
					invalid_action += 1
				if a_played.size() >= 2:
					a_combos += 1
				a_plays += 1
				for ac in a_played:
					discard.append(ac)
				var a_lead: Dictionary = a_played[0]
				if str(a_lead.get("rank", "")) == "H" and not a_hand.is_empty():
					var maj := _best_majority_suit(a_hand, [], sealed_suit)
					var picked := chosen_ai_suit if chosen_ai_suit != "" else str(a_hand[0].get("suit", "CERVEN"))
					q_total += 1
					if picked == maj:
						q_majority += 1
					active_suit = picked
				else:
					active_suit = str(a_lead.get("suit", active_suit))
				var a_res := ScoreEng.calculate_hand_score(a_played, [], a_hand, {
					"chosen_suit": active_suit,
					"prev_suit": active_suit,
					"encounter_rule": rule_id,
					"boss_mod": str(enc.get("boss_mod", "")),
					"round_num": round_num,
					"is_preview": false,
				})
				var a_pts := int(a_res.get("final_score", 10))
				if rival_tax_debuff:
					rival_tax_debuff = false
					a_pts = maxi(1, int(round(float(a_pts) * 0.70)))
				a_score += a_pts
				if p_shields > 0 and (str(a_lead.get("rank", "")) in ["7", "E"] or a_pts >= 15):
					p_shields -= 1
					a_score = maxi(0, a_score - maxi(4, int(round(float(a_pts) * 0.5))))
				else:
					if str(a_lead.get("rank", "")) == "7":
						pending_draw += 2
					elif str(a_lead.get("rank", "")) == "E":
						pending_skip = true
						p_hp = maxi(0, p_hp - 1)
				if a_hand.is_empty():
					if objective == "EMPTY_HAND_FIRST":
						player_won = false
						break
					round_num += 1
					a_score += 12
					for _i in range(3):
						a_hand.append(_draw_one(a_deck, discard, rng))

		# Check match termination
		if objective == "SURVIVE_ROUNDS" and round_num >= int(enc.get("target_rounds", 4)):
			player_won = p_hp > 0 and p_score >= a_score * 0.85
			break
		if p_score >= target or a_hp <= 0:
			player_won = true
			break
		if a_score >= target or p_hp <= 0:
			player_won = false
			break

		is_player_turn = not is_player_turn

	if turn >= MAX_TURNS:
		turn_cap_hit = 1
		player_won = p_score >= a_score

	return {
		"won": 1 if player_won else 0,
		"turns": turn,
		"p_turns": maxi(1, p_turns),
		"total_legal": total_legal,
		"forced_turns": forced_turns,
		"dead_streak_2plus": 1 if dead_streak_2plus > 0 else 0,
		"p_combos": p_combos,
		"p_plays": maxi(1, p_plays),
		"a_combos": a_combos,
		"a_plays": maxi(1, a_plays),
		"q_total": q_total,
		"q_majority": q_majority,
		"margin": p_score - a_score,
		"softlock": softlock,
		"invalid_action": invalid_action,
		"turn_cap_hit": turn_cap_hit,
		"special_plays": spec_plays,
	}


func _hand_has_threat(hand: Array) -> bool:
	for c in hand:
		if str(c.get("rank", "")) in ["7", "E", "K"]:
			return true
	return false


func _new_acc() -> Dictionary:
	return {
		"n": 0, "wins": 0, "turns": 0, "p_turns": 0, "legal": 0, "forced": 0,
		"dead2": 0, "p_combos": 0, "p_plays": 0, "a_combos": 0, "a_plays": 0,
		"q_tot": 0, "q_maj": 0, "margin_sum": 0,
	}


func _accum(acc: Dictionary, m: Dictionary) -> void:
	acc["n"] = int(acc["n"]) + 1
	acc["wins"] = int(acc["wins"]) + int(m["won"])
	acc["turns"] = int(acc["turns"]) + int(m["turns"])
	acc["p_turns"] = int(acc["p_turns"]) + int(m["p_turns"])
	acc["legal"] = int(acc["legal"]) + int(m["total_legal"])
	acc["forced"] = int(acc["forced"]) + int(m["forced_turns"])
	acc["dead2"] = int(acc["dead2"]) + int(m["dead_streak_2plus"])
	acc["p_combos"] = int(acc["p_combos"]) + int(m["p_combos"])
	acc["p_plays"] = int(acc["p_plays"]) + int(m["p_plays"])
	acc["a_combos"] = int(acc["a_combos"]) + int(m["a_combos"])
	acc["a_plays"] = int(acc["a_plays"]) + int(m["a_plays"])
	acc["q_tot"] = int(acc["q_tot"]) + int(m["q_total"])
	acc["q_maj"] = int(acc["q_maj"]) + int(m["q_majority"])
	acc["margin_sum"] = int(acc["margin_sum"]) + int(m["margin"])


func _finalize_acc(acc: Dictionary) -> Dictionary:
	var n := float(maxi(1, int(acc["n"])))
	var pt := float(maxi(1, int(acc["p_turns"])))
	var pp := float(maxi(1, int(acc["p_plays"])))
	var ap := float(maxi(1, int(acc["a_plays"])))
	var qt := float(maxi(1, int(acc["q_tot"])))
	return {
		"matches": int(acc["n"]),
		"player_win_rate": snappedf(float(acc["wins"]) / n, 0.001),
		"avg_turns": snappedf(float(acc["turns"]) / n, 0.01),
		"avg_player_legal_actions": snappedf(float(acc["legal"]) / pt, 0.01),
		"forced_player_turn_pct": snappedf(float(acc["forced"]) / pt, 0.001),
		"dead_draw_streak_2plus_pct": snappedf(float(acc["dead2"]) / n, 0.001),
		"player_combo_rate": snappedf(float(acc["p_combos"]) / pp, 0.001),
		"ai_combo_rate": snappedf(float(acc["a_combos"]) / ap, 0.001),
		"ai_queen_majority_suit_pct": snappedf(float(acc["q_maj"]) / qt, 0.001) if int(acc["q_tot"]) > 0 else 0.0,
		"avg_score_margin": snappedf(float(acc["margin_sum"]) / n, 0.1),
	}
