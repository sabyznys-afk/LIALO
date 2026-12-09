class_name EncounterIntegrityResolver
extends RefCounted
## Modular v0.4.1 integrity resolver for alternate mission objectives, dynamic win subtitles,
## and unified post-match victory/defeat consequence accounting (gold, faction rep, milestones).

const LoreCodexData := preload("res://scripts/campaign/lore_codex_data.gd")
const AchievementManager := preload("res://scripts/core/achievement_manager.gd")

static func get_objective_subtitle(objective_type: String, stage_data: Dictionary = {}, lang: String = "en") -> String:
	match objective_type:
		"EMPTY_HAND_FIRST":
			return LialoI18n.tr_text("Win: Empty Your Hand Before Rival", "Výhra: Vyprázdni ruku dřív než soupeř", lang)
		"SURVIVE_ROUNDS":
			var tr := maxi(2, int(stage_data.get("target_rounds", 4)))
			return LialoI18n.tr_text("Win: Survive %d Rounds With > 0♥ HP", "Výhra: Přežij %d kol s > 0♥ HP", lang) % tr
		"COMBO_CONTRACT":
			var tc := maxi(1, int(stage_data.get("target_combos", 2)))
			return LialoI18n.tr_text("Win: Play %d+ Combos AND Hit Target", "Výhra: Zahraj %d+ kombinací A dosáhni cíle", lang) % tc
		"GOLD_WAGER":
			var tg := maxi(10, int(stage_data.get("target_gold", 60)))
			return LialoI18n.tr_text("Win: Hold %d+ Fl AND Reach Target", "Výhra: Drž %d+ Fl A dosáhni cíle", lang) % tg
		_:
			return LialoI18n.tr_text("Win: Target Score OR Empty Hand / 0♥ Rival", "Výhra: Cíl bodů NEBO Prázdná ruka / 0♥ Soupeř", lang)

static func resolve_match_outcome(objective_type: String, ctx: Dictionary) -> Dictionary:
	var tutorial_mode := bool(ctx.get("tutorial_mode", false))
	var p_score := int(ctx.get("player_score", 0))
	var ai_score := int(ctx.get("ai_score", 0))
	var target_score := maxi(1, int(ctx.get("target_score", 100)))
	var p_hp := int(ctx.get("player_hp", 10))
	var ai_hp := int(ctx.get("ai_hp", 10))
	var p_hand_sz := int(ctx.get("player_hand_size", 0))
	var ai_hand_sz := int(ctx.get("ai_hand_size", 0))
	var completed_rounds := int(ctx.get("completed_rounds", 0))
	var round_cycled := bool(ctx.get("round_cycled", false))
	var cur_round := int(ctx.get("round_num", 1))
	var max_rounds := maxi(1, int(ctx.get("max_rounds", 6)))
	var combos_played := int(ctx.get("combos_played", 0))
	var gold := int(ctx.get("gold", 0))
	var raw_req_rounds := maxi(1, int(ctx.get("target_rounds", 4)))
	if raw_req_rounds > max_rounds:
		push_warning("[EncounterIntegrityResolver] target_rounds (%d) > max_rounds (%d); clamping to max_rounds" % [raw_req_rounds, max_rounds])
	var req_rounds := mini(max_rounds, raw_req_rounds)
	var req_combos := maxi(1, int(ctx.get("target_combos", 2)))
	var req_gold := maxi(1, int(ctx.get("target_gold", 60)))

	var out := {
		"won": false,
		"lost": false,
		"ko_win": false,
		"ko_loss": false,
		"reason": "in_progress",
		"blocked_hint_en": "",
		"blocked_hint_cs": "",
		"survival_surge": false,
	}

	if tutorial_mode:
		return out

	var rounds_done := round_cycled and (cur_round >= max_rounds)
	var ko_win := (ai_hp <= 0)
	var ko_loss := (p_hp <= 0)
	var score_win := (p_score >= target_score)
	var time_up_win := rounds_done and (p_score >= ai_score)
	var time_up_loss := rounds_done and (ai_score > p_score)
	var ai_score_loss := (ai_score >= target_score)

	if ko_loss:
		out["lost"] = true
		out["ko_loss"] = true
		out["reason"] = "player_ko"
		return out

	match objective_type:
		"EMPTY_HAND_FIRST":
			# Score and HP damage cannot bypass shedding your hand first!
			if p_hand_sz <= 0:
				out["won"] = true
				out["reason"] = "shed_first_win"
			elif ai_hand_sz <= 0:
				out["lost"] = true
				out["reason"] = "ai_shed_first"
			elif rounds_done:
				out["lost"] = true
				out["reason"] = "rounds_exhausted_shed"
		"SURVIVE_ROUNDS":
			if completed_rounds >= req_rounds and p_hp > 0:
				out["won"] = true
				out["reason"] = "survived_rounds"
			elif ko_win or score_win:
				# Trigger Survival Surge rather than skipping remaining survival rounds
				out["survival_surge"] = true
				out["blocked_hint_en"] = "Keep surviving! (%d/%d Rounds)" % [completed_rounds, req_rounds]
				out["blocked_hint_cs"] = "Vydrž dál! (%d/%d kol)" % [completed_rounds, req_rounds]
		"COMBO_CONTRACT":
			var has_base_win := ko_win or score_win or time_up_win
			if has_base_win:
				if combos_played >= req_combos:
					out["won"] = true
					out["ko_win"] = ko_win
					out["reason"] = "combo_contract_met"
				else:
					out["blocked_hint_en"] = "Need %d/%d Combos to claim Contract!" % [combos_played, req_combos]
					out["blocked_hint_cs"] = "Pro splnění zakázky chybí kombinace (%d/%d)!" % [combos_played, req_combos]
			elif ai_score_loss or time_up_loss or (rounds_done and combos_played < req_combos):
				out["lost"] = true
				out["reason"] = "combo_contract_failed"
		"GOLD_WAGER":
			var has_wager_win := ko_win or score_win or time_up_win
			if has_wager_win:
				if gold >= req_gold:
					out["won"] = true
					out["ko_win"] = ko_win
					out["reason"] = "gold_wager_met"
				else:
					out["blocked_hint_en"] = "Hold %d+ Fl (%d/%d Fl) to settle wager!" % [req_gold, gold, req_gold]
					out["blocked_hint_cs"] = "Drž %d+ Fl (%d/%d Fl) k výhře sázky!" % [req_gold, gold, req_gold]
			elif ai_score_loss or time_up_loss or (rounds_done and gold < req_gold):
				out["lost"] = true
				out["reason"] = "gold_wager_failed"
		_:
			# SCORE_RACE (Standard Campaign & Endless Duels)
			if ko_win or score_win or time_up_win:
				out["won"] = true
				out["ko_win"] = ko_win
				out["reason"] = "ko" if ko_win else ("score" if score_win else "time_up")
			elif ai_score_loss or time_up_loss:
				out["lost"] = true
				out["reason"] = "ai_score" if ai_score_loss else "time_up"
	return out

static func apply_post_match_consequences(profile: Dictionary, won: bool, details: Dictionary, era_id: String) -> Dictionary:
	var summary := {
		"net_gold_delta": 0,
		"rep_deltas": {},
		"lore_unlocked": [],
		"achievements_unlocked": [],
	}
	var duel_delta := int(details.get("duel_gold_delta", 0))
	var fac_mods := LoreCodexData.get_faction_gameplay_modifiers(profile, era_id)
	var gold_mult := float(details.get("faction_gold_mult", fac_mods.get("gold_reward_mult", 1.0)))
	if won:
		var raw_earned := maxi(5, int(round(float(details.get("gold_earned", 40)) * gold_mult)))
		var earned := raw_earned + duel_delta
		profile["gold"] = maxi(0, int(profile.get("gold", 0)) + earned)
		summary["net_gold_delta"] = earned
	else:
		var cons_gold := int(details.get("consolation_gold", 0))
		var total_delta := cons_gold + duel_delta
		profile["gold"] = maxi(0, int(profile.get("gold", 0)) + total_delta)
		summary["net_gold_delta"] = total_delta

	# Apply any mid-duel faction reputation changes (e.g. Auditor Vaelen / Senator Vexillus bribes)
	var rep_map: Variant = details.get("rep_deltas", {})
	if rep_map is Dictionary:
		for fid_v in (rep_map as Dictionary).keys():
			var fid := String(fid_v)
			var rdelta := int((rep_map as Dictionary)[fid_v])
			if fid != "" and rdelta != 0:
				var rres := LoreCodexData.adjust_faction_rep(profile, fid, rdelta)
				if bool(rres.get("ok", false)):
					summary["rep_deltas"][fid] = int(summary["rep_deltas"].get(fid, 0)) + int(rres.get("delta", rdelta))

	# Snapshot achievements already unlocked mid-duel + trigger combat milestone unlocks cleanly
	var mid_achs: Variant = details.get("mid_duel_achievements", [])
	if mid_achs is Array:
		for maid in mid_achs:
			var ms := String(maid)
			if ms != "":
				if AchievementManager.unlock(profile, ms):
					summary["achievements_unlocked"].append(ms)
				elif not (ms in summary["achievements_unlocked"]):
					summary["achievements_unlocked"].append(ms)

	if bool(details.get("triple_ace_played", false)):
		if AchievementManager.unlock(profile, "ACH_TRIPLE_ACE"):
			summary["achievements_unlocked"].append("ACH_TRIPLE_ACE")
	if bool(details.get("eight_chain_played", false)):
		if AchievementManager.unlock(profile, "ACH_EIGHT_CHAIN"):
			summary["achievements_unlocked"].append("ACH_EIGHT_CHAIN")
	if bool(details.get("tommy_jackpot", false)):
		if AchievementManager.unlock(profile, "ACH_TWO_HATS_JACKPOT"):
			summary["achievements_unlocked"].append("ACH_TWO_HATS_JACKPOT")
	if int(details.get("bribes_used", 0)) > 0 and str(details.get("npc_personality", "")) == "WEALTHY_BARON":
		if AchievementManager.unlock(profile, "ACH_BRIBE_BARNABAS"):
			summary["achievements_unlocked"].append("ACH_BRIBE_BARNABAS")
	if str(details.get("encounter_rule", "")) == "RANK_INVERSION_TIDE" and int(details.get("score", 0)) >= 250:
		if AchievementManager.unlock(profile, "ACH_INVERSION_MASTER"):
			summary["achievements_unlocked"].append("ACH_INVERSION_MASTER")
	if won and str(details.get("objective_type", "")) == "EMPTY_HAND_FIRST":
		if AchievementManager.unlock(profile, "ACH_SURVIVE_SHED"):
			summary["achievements_unlocked"].append("ACH_SURVIVE_SHED")
	if won and str(details.get("npc_personality", "")) == "WEALTHY_BARON" and int(details.get("bribes_used", 0)) == 0:
		if AchievementManager.unlock(profile, "ACH_NO_BRIBE_BARON"):
			summary["achievements_unlocked"].append("ACH_NO_BRIBE_BARON")
	if won and str(details.get("contract_id", "")) == "SIDE_ACT_VI_SCRIBES_DOOR":
		if AchievementManager.unlock(profile, "ACH_SIXTH_DOOR"):
			summary["achievements_unlocked"].append("ACH_SIXTH_DOOR")

	var new_lore := LoreCodexData.sync_progression_lore(profile)
	for lid in new_lore:
		summary["lore_unlocked"].append(String(lid))
	var new_ach := AchievementManager.evaluate_profile_milestones(profile)
	for aid in new_ach:
		if not (String(aid) in summary["achievements_unlocked"]):
			summary["achievements_unlocked"].append(String(aid))
	return summary
