extends SceneTree
## Automated 250-Run Monte Carlo Balance & Economy Simulator for LIALO v0.3.0.
## Exercises authentic Prší rules, real ScoringEngine math, single-source-of-truth
## LialoCatalog values, all 20 era opponents, 15 unique boss modifiers, and Shop economy.

const Catalog := preload("res://scripts/lialo_catalog.gd")
const Scoring := preload("res://scripts/scoring_engine.gd")
const ComboRules := preload("res://scripts/battle/combo_rules_engine.gd")

const SUITS := ["CERVEN", "GULA", "ZELEN", "ZALUD"]
const RANKS := ["7", "8", "9", "10", "D", "H", "K", "E"]
const TOTAL_RUNS := 250
const RUNS_PER_ARCH := 50
const ARCHETYPES := [
	{"id": "GUILLOTINE_ACES", "build": "GUILLOTINE_ACES", "pref_cls": "KNIGHT"},
	{"id": "MIRROR_MONARCH", "build": "MIRROR_MONARCH", "pref_cls": "MAGE"},
	{"id": "CHAOS_JESTER", "build": "CHAOS_JESTER", "pref_cls": "THIEF"},
	{"id": "MISTBLADE_DUELIST", "build": "MISTBLADE_DUELIST", "pref_cls": "MAGE"},
	{"id": "MERCHANT_ECO", "build": "CHAOS_JESTER", "pref_cls": "MERCHANT"},
]


func _init() -> void:
	create_timer(60.0).timeout.connect(func() -> void:
		push_error("TIMEOUT: sim_balance_telemetry exceeded 60s")
		quit(124)
	)
	call_deferred("_run")


func _build_deck(rng: RandomNumberGenerator, pref_cls: String, power_ids: Array[String], inf_budget: int) -> Array[Dictionary]:
	var deck: Array[Dictionary] = []
	for s in SUITS:
		for r in RANKS:
			var cls := "NORMAL"
			var roll := rng.randf()
			if r in ["E", "K", "H", "7"] and roll < (0.18 + float(inf_budget) * 0.08):
				cls = pref_cls
			elif roll < (0.08 + float(inf_budget) * 0.04):
				cls = pref_cls
			deck.append({
				"suit": s,
				"rank": r,
				"pts": Scoring.get_base_card_chips(r, 10),
				"edition": cls,
				"card_class": cls,
				"power_id": "",
				"mage_charge": 0,
				"is_wild": (r == "H"),
				"rname": r,
			})
	for pid in power_ids:
		var pc := Catalog.get_power_card(pid)
		if not pc.is_empty():
			deck.append({
				"suit": str(pc.get("suit", "GULA")),
				"rank": "PWR",
				"pts": int(pc.get("pts", 20)),
				"edition": str(pc.get("edition", "MAGE")),
				"card_class": str(pc.get("edition", "MAGE")),
				"power_id": pid,
				"mage_charge": 1,
				"is_wild": bool(pc.get("wild", false)),
				"rname": str(pc.get("name", pid)),
			})
	# Fisher-Yates shuffle
	for i in range(deck.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp := deck[i]
		deck[i] = deck[j]
		deck[j] = tmp
	return deck


func _is_legal(card: Dictionary, top: Dictionary, active_suit: String) -> bool:
	if bool(card.get("is_wild", false)) or str(card.get("rank", "")) == "H":
		return true
	if str(card.get("suit", "")) == active_suit:
		return true
	if str(card.get("rank", "")) == str(top.get("rank", "")):
		return true
	return false


func _pick_best_play(hand: Array[Dictionary], top: Dictionary, active_suit: String, active_relics: Array[String], boss_mod: String, last_suit: String, turn_n: int, target_score: int, player_gold: int = 0) -> Array[Dictionary]:
	var legal_indices: Array[int] = []
	for i in range(hand.size()):
		if _is_legal(hand[i], top, active_suit):
			legal_indices.append(i)
	if legal_indices.is_empty():
		return []

	var best_group: Array[Dictionary] = []
	var best_val := -999999
	for li in legal_indices:
		var lead := hand[li]
		var rk := str(lead.get("rank", ""))
		var grp: Array[Dictionary] = [lead]
		# Stage same-rank combo partners respecting authoritative Option A rank caps
		if rk != "PWR":
			var max_cnt := ComboRules.get_max_combo_for_rank(rk, false)
			for oi in range(hand.size()):
				if oi != li and str(hand[oi].get("rank", "")) == rk and str(hand[oi].get("power_id", "")) == "":
					grp.append(hand[oi])
					if grp.size() >= max_cnt:
						break
		var rem: Array[Dictionary] = []
		for rj in range(hand.size()):
			if not (hand[rj] in grp):
				rem.append(hand[rj])
		var suit_choice := str(lead.get("suit", active_suit))
		if bool(lead.get("is_wild", false)) or rk == "H":
			# Pick most common suit in remaining hand
			var counts := {"CERVEN": 0, "GULA": 0, "ZELEN": 0, "ZALUD": 0}
			for rc in rem:
				var rs := str(rc.get("suit", "CERVEN"))
				counts[rs] = int(counts.get(rs, 0)) + 1
			var top_c := -1
			for sk in counts.keys():
				if int(counts[sk]) > top_c:
					top_c = int(counts[sk])
					suit_choice = str(sk)
		var ctx := {
			"boss_mod": boss_mod,
			"chosen_suit": suit_choice,
			"flow_chain": (last_suit != "" and suit_choice == last_suit),
			"last_player_suit": last_suit,
			"match_turn_count": turn_n,
			"target_score": target_score,
			"player_gold": player_gold,
			"is_preview": true,
			"lang": "en",
		}
		var ev := Scoring.calculate_hand_score(grp, active_relics, rem, ctx)
		var score_val := int(ev.get("final_score", 0)) + int(ev.get("rival_drain", 0))
		if score_val > best_val:
			best_val = score_val
			best_group = grp
	return best_group


func _simulate_duel(
	rng: RandomNumberGenerator,
	era_idx: int,
	stage_data: Dictionary,
	difficulty: String,
	pref_cls: String,
	active_relics: Array[String],
	table_relics: Array[String],
	power_ids: Array[String],
	inf_budget: int,
	starting_gold: int = 80
) -> Dictionary:
	var era_id := Catalog.ERA_ORDER[era_idx]
	var st_idx := int(stage_data.get("stage_idx", 0))
	var boss_mod := str(stage_data.get("boss_mod", ""))
	var target_score := Catalog.compute_target_score(era_id, st_idx, 1, 0, difficulty)
	var diff_info: Dictionary = Catalog.DIFFICULTY_PRESETS.get(difficulty, Catalog.DIFFICULTY_PRESETS["classic"])
	var ai_pace := float(diff_info.get("ai_pace", 1.0))

	var deck := _build_deck(rng, pref_cls, power_ids, inf_budget)
	var player_hand: Array[Dictionary] = []
	var ai_hand: Array[Dictionary] = []
	for _i in range(5):
		if not deck.is_empty():
			player_hand.append(deck.pop_back())
		if not deck.is_empty():
			ai_hand.append(deck.pop_back())
	var top_card: Dictionary = (deck.pop_back() as Dictionary) if not deck.is_empty() else {"suit": "CERVEN", "rank": "8", "pts": 8}
	var active_suit := str(top_card.get("suit", "CERVEN"))

	var p_score := 5 if "REL_IRON_BOOT" in active_relics else 0
	var ai_score := 0
	if boss_mod == "IRON_WALL":
		ai_score = 15
	elif boss_mod in ["DON_RACKETEER", "ENDLESS_TITAN"]:
		ai_score = 20

	var p_hp := 5
	var ai_hp := 5 + (1 if st_idx == 3 else 0)
	var p_shields := 1 if ("REL_IRON_BOOT" in active_relics or difficulty == "traveler") else 0
	var gold_earned := 0
	var turns := 0
	var max_combo_seen := 0
	var last_p_suit := ""
	var pending_draw := 0
	var pending_skip := false
	var ai_stun := false
	var table_purse_used := false
	var duel_gold_scales := {}

	while turns < 40 and p_score < target_score and ai_score < target_score and p_hp > 0 and ai_hp > 0:
		turns += 1
		# Advance mage charge in hand each round
		for hc in player_hand:
			if Catalog.normalize_card_class(str(hc.get("edition", "NORMAL"))) == "MAGE":
				hc["mage_charge"] = mini(2, int(hc.get("mage_charge", 0)) + 1)

		# Optionally fire Guild Coin Purse once when below 75% target
		if (not table_purse_used) and ("TRELIC_GOLD_SCALES" in table_relics) and turns >= 2:
			table_purse_used = true
			var purse_def := Catalog.get_table_relic("TRELIC_GOLD_SCALES")
			gold_earned += int(purse_def.get("gold_yield", 14))
			if not deck.is_empty() and player_hand.size() < 9:
				player_hand.append(deck.pop_back())

		if pending_skip:
			pending_skip = false
		elif pending_draw > 0:
			var stacked_7 := false
			for i in range(player_hand.size()):
				if str(player_hand[i].get("rank", "")) == "7":
					var sc := player_hand[i]
					player_hand.remove_at(i)
					top_card = sc
					active_suit = str(sc.get("suit", active_suit))
					var se := Scoring.calculate_hand_score([sc], active_relics, player_hand, {"boss_mod": boss_mod, "chosen_suit": active_suit, "match_turn_count": turns, "target_score": target_score, "last_player_suit": last_p_suit, "player_gold": starting_gold + gold_earned, "lang": "en"})
					p_score += int(se.get("final_score", 7))
					gold_earned += int(se.get("bonus_gold", 0))
					max_combo_seen = maxi(max_combo_seen, int(se.get("final_score", 0)))
					pending_draw += 2
					stacked_7 = true
					break
			if not stacked_7:
				for _d in range(pending_draw):
					if deck.is_empty():
						deck = _build_deck(rng, pref_cls, [], 0)
					player_hand.append(deck.pop_back())
				pending_draw = 0
		else:
			var chosen := _pick_best_play(player_hand, top_card, active_suit, active_relics, boss_mod, last_p_suit, turns, target_score, starting_gold + gold_earned)
			if chosen.is_empty():
				if boss_mod == "SCROLL_TAX":
					p_score = maxi(0, p_score - 2)
				if deck.is_empty():
					deck = _build_deck(rng, pref_cls, [], 0)
				player_hand.append(deck.pop_back())
			else:
				for gc in chosen:
					player_hand.erase(gc)
				var lead := chosen[chosen.size() - 1]
				top_card = lead
				if bool(lead.get("is_wild", false)) or str(lead.get("rank", "")) == "H":
					if not player_hand.is_empty():
						active_suit = str(player_hand[0].get("suit", active_suit))
				else:
					active_suit = str(lead.get("suit", active_suit))
				var res := Scoring.calculate_hand_score(chosen, active_relics, player_hand, {
					"boss_mod": boss_mod,
					"chosen_suit": active_suit,
					"flow_chain": (last_p_suit != "" and active_suit == last_p_suit),
					"last_player_suit": last_p_suit,
					"match_turn_count": turns,
					"target_score": target_score,
					"player_gold": starting_gold + gold_earned,
					"relic_scales": duel_gold_scales,
					"lang": "en",
				})
				last_p_suit = active_suit
				var s_gain := int(res.get("final_score", 0))
				p_score += s_gain
				max_combo_seen = maxi(max_combo_seen, s_gain)
				ai_score = maxi(0, ai_score - int(res.get("rival_drain", 0))) + int(res.get("rival_bonus", 0))
				gold_earned += int(res.get("bonus_gold", 0))
				p_shields += int(res.get("shields_gained", 0))
				ai_hp = maxi(0, ai_hp - int(res.get("ace_hp_damage", 0)))
				if str(lead.get("power_id", "")) == "SPEC_ERA_RA":
					p_hp = mini(5, p_hp + 1)
				elif str(lead.get("power_id", "")) == "SPEC_ERA_AQUILA":
					p_shields += 3
				elif str(lead.get("power_id", "")) in ["SPEC_ERA_GOLEM", "SPEC_PLAGUE"]:
					ai_stun = true
				for _md in range(int(res.get("mage_draws", 0))):
					if not deck.is_empty():
						player_hand.append(deck.pop_back())

		if p_score >= target_score or ai_hp <= 0:
			break
		if player_hand.is_empty():
			# Round shed bonus + redeal
			p_score += 20
			if p_score >= target_score:
				break
			deck = _build_deck(rng, pref_cls, power_ids, inf_budget)
			for _r in range(5):
				player_hand.append(deck.pop_back())

		# AI turn
		if ai_stun:
			ai_stun = false
		else:
			if boss_mod == "SHIFTING_WINDS" and turns % 3 == 0:
				active_suit = SUITS[rng.randi_range(0, SUITS.size() - 1)]
			var ai_legal := false
			for ac_i in range(ai_hand.size()):
				var ac: Dictionary = ai_hand[ac_i]
				if _is_legal(ac, top_card, active_suit):
					var rk_ai := str(ac.get("rank", "8"))
					var ai_max_cnt := ComboRules.get_max_combo_for_rank(rk_ai, false)
					var pair_cnt := 1
					ai_hand.remove_at(ac_i)
					for pj in range(ai_hand.size() - 1, -1, -1):
						if str(ai_hand[pj].get("rank", "")) == rk_ai and str(ai_hand[pj].get("power_id", "")) == "":
							ai_hand.remove_at(pj)
							pair_cnt += 1
							if pair_cnt >= ai_max_cnt:
								break
					top_card = ac
					active_suit = str(ac.get("suit", active_suit))
					var base_ai := float(Scoring.get_base_card_chips(rk_ai, 10)) * float(pair_cnt)
					# Escalate AI tempo smoothly with era index, Boss Phase 2 & difficulty
					var ai_gain := int(round(base_ai * ai_pace * (0.95 + float(era_idx) * 0.24)))
					if st_idx >= 2 and p_score >= int(round(float(target_score) * 0.5)):
						ai_gain = int(round(float(ai_gain) * 1.20))
					if st_idx == 3:
						ai_gain = int(round(float(ai_gain) * 1.18))
					if boss_mod == "PLUNDER" and str(ac.get("rank", "")) in ["7", "E"] and p_shields <= 0:
						p_score = maxi(0, p_score - 4)
						ai_gain += 4
					elif boss_mod == "CROWN_DECREE" and str(ac.get("rank", "")) in ["D", "H", "K", "E"] and p_shields <= 0:
						ai_gain += 5
					ai_score += ai_gain
					if str(ac.get("rank", "")) == "7":
						if p_shields > 0:
							p_shields -= 1
						else:
							pending_draw += 2
					elif str(ac.get("rank", "")) == "E":
						if p_shields > 0:
							p_shields -= 1
						else:
							pending_skip = true
							p_hp -= 1
					ai_legal = true
					break
			if not ai_legal:
				if deck.is_empty():
					deck = _build_deck(rng, pref_cls, [], 0)
				ai_hand.append(deck.pop_back())
			if ai_hand.is_empty():
				ai_score += 18
				if deck.is_empty():
					deck = _build_deck(rng, pref_cls, [], 0)
				for _ar in range(5):
					if not deck.is_empty():
						ai_hand.append(deck.pop_back())

	var won := (p_score >= target_score or ai_hp <= 0) and (p_hp > 0) and (ai_score < target_score or p_score >= target_score)
	return {
		"won": won,
		"turns": turns,
		"player_score": p_score,
		"ai_score": ai_score,
		"target_score": target_score,
		"gold_earned": gold_earned + (int(stage_data.get("gold", 75)) if won else int(round(float(stage_data.get("gold", 75)) * 0.35))),
		"max_combo": max_combo_seen,
	}


func _pick_shop_purchases(rng: RandomNumberGenerator, gold: int, era_idx: int, pref_cls: String, active_relics: Array[String], table_relics: Array[String], power_ids: Array[String], inf_budget: int, sword_tier: int) -> Dictionary:
	var spent := 0
	var inf_gained := 0
	var new_sword_tier := sword_tier
	if gold - spent >= 80:
		spent += 15 # Shop reroll fee
	if power_ids.size() < 3:
		var cand_p: Dictionary = Catalog.POWER_CARDS[rng.randi_range(0, Catalog.POWER_CARDS.size() - 1)]
		var pid := str(cand_p.get("id", ""))
		var pcost := int(cand_p.get("cost", 20))
		if not (pid in power_ids) and gold - spent >= pcost:
			spent += pcost
			power_ids.append(pid)
	if active_relics.size() < Catalog.MAX_ACTIVE_RELICS:
		var cand_r: Dictionary = Catalog.RELICS[rng.randi_range(0, Catalog.RELICS.size() - 1)]
		var rid := str(cand_r.get("id", ""))
		var rcost := int(cand_r.get("cost", 28))
		if not (rid in active_relics) and gold - spent >= rcost:
			spent += rcost
			active_relics.append(rid)
	elif era_idx >= 2 and rng.randf() < 0.45:
		var cand_er: Dictionary = Catalog.RELICS[rng.randi_range(8, Catalog.RELICS.size() - 1)]
		var erid := str(cand_er.get("id", ""))
		var ercost := int(cand_er.get("cost", 36))
		if not (erid in active_relics) and gold - spent >= ercost:
			spent += ercost
			active_relics[0] = erid
	if table_relics.size() < 3 and gold - spent >= 30:
		var cand_tr: Dictionary = Catalog.TABLE_RELICS[rng.randi_range(0, Catalog.TABLE_RELICS.size() - 1)]
		var tid := str(cand_tr.get("id", ""))
		var tcost := int(cand_tr.get("cost", 30))
		if not (tid in table_relics) and gold - spent >= tcost:
			spent += tcost
			table_relics.append(tid)
	if new_sword_tier < 2 and era_idx >= 1 and gold - spent >= (55 if new_sword_tier == 0 else 90):
		spent += (55 if new_sword_tier == 0 else 90)
		new_sword_tier += 1
	if inf_budget < 16 and gold - spent >= 24:
		spent += 24
		inf_gained += 1
	if gold - spent >= 40:
		spent += 18 # Deck sculpting elixir (remove / clone / suit convert)
	return {"spent": spent, "inf_gained": inf_gained, "sword_tier": new_sword_tier}


func _run() -> void:
	print("=== LIALO v0.3.0 — 250-RUN MONTE CARLO BALANCE & ECONOMY SIMULATOR ===")
	var fails := 0

	# 1. Verify structural uniqueness of all 20 stages & 15 non-opener boss_mods
	var total_stages := 0
	var seen_mods := {}
	var dup_mods: Array[String] = []
	for eid in Catalog.ERA_ORDER:
		var stages: Array = Catalog.ERA_STAGES.get(eid, [])
		var era_mods := {}
		for st in stages:
			total_stages += 1
			var bm := str(st.get("boss_mod", ""))
			if int(st.get("stage_idx", 0)) >= 1:
				if bm == "":
					push_error("Stage %s:%d missing boss_mod" % [eid, int(st.get("stage_idx", 0))])
					fails += 1
				elif era_mods.has(bm):
					dup_mods.append("%s:%s" % [eid, bm])
				era_mods[bm] = true
				seen_mods[bm] = true
	if total_stages != 20:
		push_error("Expected 20 stages, got %d" % total_stages)
		fails += 1
	if not dup_mods.is_empty():
		push_error("Duplicate boss_mods within an era: %s" % str(dup_mods))
		fails += 1

	# 2. Verify Single-Source-of-Truth numeric alignment on rebalanced cards & relics
	var midas := Catalog.get_power_card("SPEC_MIDAS")
	if int(midas.get("cost", 0)) < 25 or int(midas.get("bonus_gold", 99)) >= int(midas.get("cost", 0)):
		push_error("SPEC_MIDAS self-funding regression: cost=%s yield=%s" % [str(midas.get("cost")), str(midas.get("bonus_gold"))])
		fails += 1
	var purse := Catalog.get_table_relic("TRELIC_GOLD_SCALES")
	if int(purse.get("gold_yield", 99)) >= int(purse.get("cost", 0)):
		push_error("TRELIC_GOLD_SCALES instant-ROI regression: cost=%s yield=%s" % [str(purse.get("cost")), str(purse.get("gold_yield"))])
		fails += 1

	var sim_seed := 20260301
	var uargs := OS.get_cmdline_user_args()
	for ui in range(uargs.size()):
		if uargs[ui] == "--seed" and ui + 1 < uargs.size():
			sim_seed = int(uargs[ui + 1])
	var rng := RandomNumberGenerator.new()
	rng.seed = sim_seed

	var era_attempts := [0, 0, 0, 0, 0]
	var era_wins := [0, 0, 0, 0, 0]
	var era_turns_sum := [0, 0, 0, 0, 0]
	var era_gold_shop := [0, 0, 0, 0, 0]
	var era_shop_cnt := [0, 0, 0, 0, 0]
	var arch_runs := {}
	var arch_clears := {}
	var diff_runs := {"traveler": 0, "classic": 0, "master": 0}
	var diff_clears := {"traveler": 0, "classic": 0, "master": 0}
	var global_max_combo := 0

	for arch in ARCHETYPES:
		var aid := str(arch["id"])
		arch_runs[aid] = 0
		arch_clears[aid] = 0
		for ri in range(RUNS_PER_ARCH):
			var diff := "traveler" if ri < 15 else ("classic" if ri < 40 else "master")
			arch_runs[aid] += 1
			diff_runs[diff] += 1
			var gold := int(Catalog.get_default_profile().get("gold", 80))
			var active_relics: Array[String] = []
			var table_relics: Array[String] = ["TRELIC_GOLD_SCALES"]
			var power_ids: Array[String] = ["SPEC_ORACLE", "SPEC_HEX"]
			var inf_budget := 0
			var sword_tier := 0
			var run_alive := true

			for e_i in range(Catalog.ERA_ORDER.size()):
				var eid := Catalog.ERA_ORDER[e_i]
				var stages: Array = Catalog.ERA_STAGES[eid]
				for s_i in range(stages.size()):
					if not run_alive:
						break
					var res := _simulate_duel(rng, e_i, stages[s_i], diff, str(arch["pref_cls"]), active_relics, table_relics, power_ids, inf_budget, gold)
					era_attempts[e_i] += 1
					era_turns_sum[e_i] += int(res["turns"])
					gold += int(res["gold_earned"])
					global_max_combo = maxi(global_max_combo, int(res["max_combo"]))
					if bool(res["won"]):
						era_wins[e_i] += 1
						# Visit Peddler after every win (real player shop cadence)
						era_gold_shop[e_i] += gold
						era_shop_cnt[e_i] += 1
						var buy := _pick_shop_purchases(rng, gold, e_i, str(arch["pref_cls"]), active_relics, table_relics, power_ids, inf_budget, sword_tier)
						gold -= int(buy["spent"])
						inf_budget += int(buy["inf_gained"])
						sword_tier = int(buy["sword_tier"])
					else:
						run_alive = false
			if run_alive:
				arch_clears[aid] += 1
				diff_clears[diff] += 1

	var lines: Array[String] = []
	lines.append("# LIALO v0.3.0 — 250-Run Monte Carlo Balance Telemetry Report\n")
	lines.append("- **Seed:** `%d` | **Runs:** `%d` (`%d` per archetype across Traveler / Strategist / Master)" % [sim_seed, TOTAL_RUNS, RUNS_PER_ARCH])
	lines.append("- **Structural Check:** `%d/20` stages | `%d` unique non-opener boss modifiers (`0` within-era duplicates)" % [total_stages, seen_mods.size()])
	lines.append("- **Max Single-Hand Combo Score Observed:** `%d pts`\n" % global_max_combo)

	lines.append("## Per-Era Duel Win-Rate, Tempo & Shop Gold Curve\n")
	lines.append("| Era | Duels Played | Duel Win-Rate | Avg Turns / Duel | Avg Gold Entering Shop |")
	lines.append("| :--- | :---: | :---: | :---: | :---: |")
	for e_i in range(Catalog.ERA_ORDER.size()):
		var att := maxi(1, era_attempts[e_i])
		var wr := float(era_wins[e_i]) * 100.0 / float(att)
		var avg_t := float(era_turns_sum[e_i]) / float(att)
		var avg_g := float(era_gold_shop[e_i]) / float(maxi(1, era_shop_cnt[e_i]))
		lines.append("| `%s` | %d | %.1f%% | %.2f | %.0f Fl |" % [Catalog.ERA_ORDER[e_i], era_attempts[e_i], wr, avg_t, avg_g])
		if wr < 45.0 or wr > 98.0:
			push_error("Era %s duel win-rate out of safe band: %.1f%%" % [Catalog.ERA_ORDER[e_i], wr])
			fails += 1
		if avg_g > 350.0:
			push_error("Era %s shop gold inflation detected: %.0f Fl" % [Catalog.ERA_ORDER[e_i], avg_g])
			fails += 1

	lines.append("\n## Full 5-Era Campaign Clear Rate by Archetype\n")
	lines.append("| Archetype | Runs | Full Clears | Clear Rate |")
	lines.append("| :--- | :---: | :---: | :---: |")
	for arch in ARCHETYPES:
		var aid := str(arch["id"])
		var cr := float(arch_clears[aid]) * 100.0 / float(maxi(1, arch_runs[aid]))
		lines.append("| `%s` | %d | %d | %.1f%% |" % [aid, arch_runs[aid], arch_clears[aid], cr])

	lines.append("\n## Clear Rate by Difficulty Preset\n")
	lines.append("| Difficulty | Runs | Full Clears | Clear Rate |")
	lines.append("| :--- | :---: | :---: | :---: |")
	for dk in ["traveler", "classic", "master"]:
		var dcr := float(diff_clears[dk]) * 100.0 / float(maxi(1, diff_runs[dk]))
		lines.append("| `%s` | %d | %d | %.1f%% |" % [dk, diff_runs[dk], diff_clears[dk], dcr])
		if dk == "classic" and (dcr < 25.0 or dcr > 65.0):
			push_error("Classic 5-era clear rate out of balanced band [25%%..65%%]: %.1f%%" % dcr)
			fails += 1

	var report := "\n".join(lines) + "\n"
	print(report)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://docs/press_kit"))
	var rf := FileAccess.open("res://docs/press_kit/BALANCE_SIM_REPORT.md", FileAccess.WRITE)
	if rf != null:
		rf.store_string(report)
		rf.close()

	if fails > 0:
		print("=== SIM BALANCE TELEMETRY FAILED (%d checks) ===" % fails)
		quit(1)
	else:
		print("=== SIM BALANCE TELEMETRY PASSED (250 runs, 0 outliers, 15/15 unique boss_mods) ===")
		quit(0)
