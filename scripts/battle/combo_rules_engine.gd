extends RefCounted
class_name ComboRulesEngine
## Authoritative Symmetrical Combo System (Phase B — Option A).
## Single source of truth used by player staging validation, combo partner hints,
## AI action enumeration/selection/execution, ScoringEngine, UI previews, and simulations.

const Catalog = preload("res://scripts/lialo_catalog.gd")

const STANDARD_RANKS := ["7", "8", "9", "10", "D", "H", "K", "E"]
const MAX_ACES_PER_COMBO := 3
const MAX_EIGHT_COMBO := 4
const MAX_STANDARD_COMBO := 3
const MAX_POWER_COMBO := 4

## Exact linear multipliers (Simplified Scoring Contract: sum of card values in 1 action).
## Real combo payoff comes from tempo, hand shedding, stacked rank abilities, relics, boss mods, and Class Resonance.
## UI labels and AI EV MUST always read directly from this table (never claim x2 for 2 cards).
const COMBO_SYNERGY_MULT := {
	1: 1.00,
	2: 1.00,
	3: 1.00,
	4: 1.00,
}

## Exact per-rank combo behavior table (EN + CS) shared by rules, tooltips, and docs.
const RANK_COMBO_BEHAVIOR := {
	"7": {
		"max_cards": 3,
		"stacks": true,
		"resolution": "per_card",
		"requires_choice": false,
		"counterable_by": "7, SPEC_PHOENIX",
		"base_en": "Rival draws +2 cards (stackable).",
		"two_en": "Rival draws +4 cards; linear sum (14 base pts).",
		"three_en": "Rival draws +6 cards; linear sum (21 base pts).",
		"base_cs": "Soupeř líže +2 karty (lze přebít).",
		"two_cs": "Soupeř líže +4 karty; součet hodnot (14 zákl. b.).",
		"three_cs": "Soupeř líže +6 karet; součet hodnot (21 zákl. b.).",
	},
	"8": {
		"max_cards": 4,
		"stacks": true,
		"resolution": "per_card",
		"requires_choice": false,
		"counterable_by": "none",
		"base_en": "Chain linker (standard suit/rank).",
		"two_en": "2× Eights in one turn: linear sum (16 base pts).",
		"three_en": "3× Eights (up to 4×): linear sum (24 / 32 base pts).",
		"base_cs": "Řetězová karta (běžná barva/hodnota).",
		"two_cs": "2× Osmička v jednom tahu: součet (16 zákl. b.).",
		"three_cs": "3× Osmička (až 4×): součet (24 / 32 zákl. b.).",
	},
	"9": {
		"max_cards": 3,
		"stacks": true,
		"resolution": "per_card",
		"requires_choice": false,
		"counterable_by": "none",
		"base_en": "+1 Mage Charge & +1 Redraw (post-tutorial).",
		"two_en": "+2 Mage Charge, +2 Redraws; linear sum (18 base pts).",
		"three_en": "+3 Mage Charge, +3 Redraws; linear sum (27 base pts).",
		"base_cs": "+1 Nabití Mága & +1 Výměna (mimo tutoriál).",
		"two_cs": "+2 Nabití Mága, +2 Výměny; součet (18 zákl. b.).",
		"three_cs": "+3 Nabití Mága, +3 Výměny; součet (27 zákl. b.).",
	},
	"10": {
		"max_cards": 3,
		"stacks": true,
		"resolution": "per_card",
		"requires_choice": false,
		"counterable_by": "none",
		"base_en": "+5 Florins on play (post-tutorial).",
		"two_en": "+10 Florins; linear sum (20 base pts).",
		"three_en": "+15 Florins; linear sum (30 base pts).",
		"base_cs": "+5 Zlaťáků při zahrání (mimo tutoriál).",
		"two_cs": "+10 Zlaťáků; součet (20 zákl. b.).",
		"three_cs": "+15 Zlaťáků; součet (30 zákl. b.).",
	},
	"D": {
		"max_cards": 3,
		"stacks": true,
		"resolution": "per_card",
		"requires_choice": false,
		"counterable_by": "none",
		"base_en": "+1 Guard Shield (post-tutorial).",
		"two_en": "+2 Guard Shields; linear sum (24 base pts).",
		"three_en": "+3 Guard Shields; linear sum (36 base pts).",
		"base_cs": "+1 Štít obrany (mimo tutoriál).",
		"two_cs": "+2 Štíty obrany; součet (24 zákl. b.).",
		"three_cs": "+3 Štíty obrany; součet (36 zákl. b.).",
	},
	"H": {
		"max_cards": 3,
		"stacks": false,
		"resolution": "once",
		"requires_choice": true,
		"counterable_by": "none",
		"base_en": "Wild: choose next active suit.",
		"two_en": "Wild suit chosen once; linear sum (32 base pts).",
		"three_en": "Wild suit chosen once; linear sum (48 base pts).",
		"base_cs": "Divoká: vybereš příští barvu.",
		"two_cs": "Barvu volíš jednou; součet (32 zákl. b.).",
		"three_cs": "Barvu volíš jednou; součet (48 zákl. b.).",
	},
	"K": {
		"max_cards": 3,
		"stacks": false,
		"resolution": "once",
		"requires_choice": false,
		"counterable_by": "K",
		"base_en": "King Challenge: 1–3 ♥ HP dmg + suit Curse.",
		"two_en": "Curse applies once (lead suit); linear sum (36 base pts).",
		"three_en": "Curse applies once (lead suit); linear sum (54 base pts).",
		"base_cs": "Královský útok: 1–3 ♥ HP + Kletba barvy.",
		"two_cs": "Kletba se spustí jednou; součet (36 zákl. b.).",
		"three_cs": "Kletba se spustí jednou; součet (54 zákl. b.).",
	},
	"E": {
		"max_cards": 3,
		"stacks": true,
		"resolution": "escalating",
		"requires_choice": false,
		"counterable_by": "E, SPEC_CHRONOS",
		"base_en": "1 ♥ HP DMG + Turn Lock.",
		"two_en": "4 ♥ HP DMG + Turn Lock; linear sum (40 base pts).",
		"three_en": "6 ♥ HP DMG + Turn Lock (max 3); linear sum (60 base pts).",
		"base_cs": "1 ♥ HP + Stopka tahu.",
		"two_cs": "4 ♥ HP + Stopka tahu; součet (40 zákl. b.).",
		"three_cs": "6 ♥ HP + Stopka tahu (max 3); součet (60 zákl. b.).",
	},
}


static func get_max_combo_for_rank(rank_id: String, has_power_id: bool = false) -> int:
	if has_power_id or rank_id == "PWR":
		return MAX_POWER_COMBO
	if rank_id == "E":
		return MAX_ACES_PER_COMBO
	if rank_id == "8":
		return MAX_EIGHT_COMBO
	if rank_id in STANDARD_RANKS:
		return MAX_STANDARD_COMBO
	return 1


static func get_combo_synergy_mult(card_count: int) -> float:
	if card_count <= 1:
		return 1.0
	if COMBO_SYNERGY_MULT.has(card_count):
		return float(COMBO_SYNERGY_MULT[card_count])
	return 1.0


static func get_rank_combo_behavior(rank_id: String, lang: String = "en") -> Dictionary:
	if not RANK_COMBO_BEHAVIOR.has(rank_id):
		return {}
	var d: Dictionary = (RANK_COMBO_BEHAVIOR[rank_id] as Dictionary).duplicate()
	d["base"] = LialoI18n.tr_field(d, "base_en", "base_cs", lang)
	d["two"] = LialoI18n.tr_field(d, "two_en", "two_cs", lang)
	d["three"] = LialoI18n.tr_field(d, "three_en", "three_cs", lang)
	return d


static func _card_is_power(card: Dictionary) -> bool:
	return str(card.get("power_id", "")) != "" or str(card.get("rank", "")) == "PWR"


static func _card_is_wild_flag(card: Dictionary) -> bool:
	return bool(card.get("wild", false)) or bool(card.get("is_wild", false))


static func _is_merchant_nolock(card: Dictionary) -> bool:
	if _card_is_power(card):
		return false
	var cls_id := Catalog.normalize_card_class(str(card.get("edition", card.get("card_class", "NORMAL"))))
	return cls_id == "MERCHANT"


## Validates whether a set of cards forms a legal single play or symmetrical combo.
static func validate_combo(cards: Array, can_play_fn: Callable = Callable(), lang: String = "en") -> Dictionary:
	var out := {
		"valid": false,
		"reason": "",
		"base_rank": "",
		"aces_count": 0,
		"max_allowed": 1,
		"card_count": cards.size(),
		"is_combo": cards.size() >= 2,
		"synergy_mult": get_combo_synergy_mult(cards.size()),
		"requires_suit_pick": false,
	}
	if cards.is_empty():
		out["reason"] = LialoI18n.tr_text("No cards selected.", "Nejsou vybrány žádné karty.", lang)
		return out

	var any_playable := (not can_play_fn.is_valid())
	var base_rank := ""
	var has_power := false
	var aces_count := 0
	var needs_suit := false

	for c_v in cards:
		if not (c_v is Dictionary):
			out["reason"] = LialoI18n.tr_text("Invalid card entry.", "Neplatná karta.", lang)
			return out
		var c: Dictionary = c_v
		if can_play_fn.is_valid() and bool(can_play_fn.call(c)):
			any_playable = true
		var r := str(c.get("rank", ""))
		var is_pwr := _card_is_power(c)
		var is_wild := _card_is_wild_flag(c)
		if r == "E":
			aces_count += 1
		if r == "H" or str(c.get("power_id", "")) == "SPEC_ORACLE":
			needs_suit = true
		if is_pwr:
			has_power = true
		if not is_wild:
			if base_rank == "":
				base_rank = "PWR" if is_pwr else r
			else:
				var cur_key := "PWR" if is_pwr else r
				if cur_key != base_rank:
					out["reason"] = LialoI18n.tr_text("Combos require matching printed rank (or wild/power).", "Komba vyžadují stejnou hodnotu karty (nebo divokou/mocnou).", lang)
					return out

	out["base_rank"] = base_rank
	out["aces_count"] = aces_count
	out["requires_suit_pick"] = needs_suit

	if aces_count > MAX_ACES_PER_COMBO:
		out["max_allowed"] = MAX_ACES_PER_COMBO
		out["reason"] = LialoI18n.tr_text("Cannot play 4 Aces at once (Max 3 Aces = 6 ♥ HP DMG)!", "Nelze zahrát 4 Esa najednou (Max 3 Esa = 6 ♥ HP)!", lang)
		return out

	var max_allowed := get_max_combo_for_rank(base_rank if base_rank != "" else "PWR", base_rank == "PWR" or (base_rank == "" and has_power))
	out["max_allowed"] = max_allowed
	if cards.size() > max_allowed:
		out["reason"] = LialoI18n.tr_text("Max %d cards for rank %s combo.", "Max %d karet pro kombo hodnoty %s.", lang) % [max_allowed, base_rank]
		return out

	if not any_playable:
		out["reason"] = LialoI18n.tr_text("No selected card can legally be played on top card.", "Žádná vybraná karta nelze zahrát na vrchní kartu.", lang)
		return out

	out["valid"] = true
	return out


## Finds all indices in `hand` that share the same standard printed rank as `focus_idx`,
## capped cleanly to rank max (so players never see blocked/illegal suggestions).
static func find_combo_partners(hand: Array, focus_idx: int) -> Array[int]:
	var partners: Array[int] = []
	if focus_idx < 0 or focus_idx >= hand.size():
		return partners
	var base_card: Dictionary = hand[focus_idx]
	if _card_is_power(base_card):
		return partners
	var base_rank := str(base_card.get("rank", ""))
	if not (base_rank in STANDARD_RANKS):
		return partners
	var max_partners := get_max_combo_for_rank(base_rank, false) - 1
	if max_partners <= 0:
		return partners
	for i in range(hand.size()):
		if i == focus_idx:
			continue
		var c: Dictionary = hand[i]
		if (not _card_is_power(c)) and str(c.get("rank", "")) == base_rank:
			partners.append(i)
			if partners.size() >= max_partners:
				break
	return partners


## Returns indices to stage together when pressing the Pair/Combo pill on `anchor_idx`.
static func get_pair_stage_indices(hand: Array, anchor_idx: int, can_play_fn: Callable) -> Array[int]:
	var result: Array[int] = []
	if anchor_idx < 0 or anchor_idx >= hand.size():
		return result
	var anchor_card: Dictionary = hand[anchor_idx]
	var is_pwr := _card_is_power(anchor_card)
	var anchor_rank := "PWR" if is_pwr else str(anchor_card.get("rank", ""))
	if not is_pwr and not (anchor_rank in STANDARD_RANKS):
		return result
	var max_combo := get_max_combo_for_rank(anchor_rank, is_pwr)
	var any_playable := false
	for i in range(hand.size()):
		var c: Dictionary = hand[i]
		var c_key := "PWR" if _card_is_power(c) else str(c.get("rank", ""))
		if c_key != anchor_rank:
			continue
		if can_play_fn.is_valid() and bool(can_play_fn.call(c)):
			any_playable = true
		result.append(i)
		if result.size() >= max_combo:
			break
	if result.size() < 2 or (can_play_fn.is_valid() and not any_playable):
		return []
	return result


## Enumerates all legal single & same-rank combo plays for a hand using Option A rules.
## Shared by AI selection, simulation bots, and automated symmetry tests.
static func enumerate_legal_plays(hand: Array, can_play_fn: Callable, can_combo: bool = true) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for idx in range(hand.size()):
		var lead_c: Dictionary = hand[idx]
		if not bool(can_play_fn.call(lead_c)):
			continue
		var is_pwr := _card_is_power(lead_c)
		var lead_r := "PWR" if is_pwr else str(lead_c.get("rank", ""))
		out.append({
			"indices": [idx] as Array[int],
			"lead_idx": idx,
			"is_combo": false,
			"base_rank": lead_r,
		})
		if can_combo and (not is_pwr) and (lead_r in STANDARD_RANKS):
			var partners := find_combo_partners(hand, idx)
			if not partners.is_empty():
				var max_total := get_max_combo_for_rank(lead_r, false)
				for sz in range(2, mini(max_total, 1 + partners.size()) + 1):
					var grp: Array[int] = [idx]
					for p_k in range(sz - 1):
						grp.append(partners[p_k])
					out.append({
						"indices": grp,
						"lead_idx": idx,
						"is_combo": true,
						"base_rank": lead_r,
					})
	return out


## Authoritative rank-ability resolution for 1, 2, 3 (or 4) played cards.
## Preserves Ace 1/4/6 HP progression, Merchant ability skip, and tutorial step gating.
static func resolve_rank_combo_effects(played_cards: Array, tutorial_mode: bool = false, tutorial_step: int = 0) -> Dictionary:
	var sevens_played := 0
	var eights_played := 0
	var nines_played := 0
	var tens_played := 0
	var lowers_played := 0
	var kings_played := 0
	var aces_played := 0
	var horniks_played := 0
	var king_curse_suit := ""
	var extra_draw := 0
	var extra_skip := false

	for card_v in played_cards:
		if not (card_v is Dictionary):
			continue
		var card: Dictionary = card_v
		var r_id := str(card.get("rank", ""))
		var s_id := str(card.get("suit", ""))
		var p_id := str(card.get("power_id", ""))
		if _is_merchant_nolock(card):
			continue
		if r_id == "7":
			sevens_played += 1
			extra_draw += 2
		elif r_id == "8" and p_id == "":
			eights_played += 1
		elif r_id == "9" and p_id == "":
			nines_played += 1
		elif r_id == "10" and p_id == "":
			tens_played += 1
		elif r_id == "D" and p_id == "":
			lowers_played += 1
		elif r_id == "K" and p_id == "":
			kings_played += 1
			if king_curse_suit == "":
				king_curse_suit = s_id
		elif r_id == "E":
			aces_played += 1
			extra_skip = true
		elif r_id == "H":
			horniks_played += 1

	var ace_hp_damage := 0
	if aces_played > 0:
		ace_hp_damage = 1 if aces_played == 1 else (4 if aces_played == 2 else 6)

	var rank_abilities_active := (not tutorial_mode) or (tutorial_step >= 3)
	var mage_charge_boost := nines_played if rank_abilities_active else 0
	var redraws_gained := nines_played if rank_abilities_active else 0
	var bonus_gold := (5 * tens_played) if rank_abilities_active else 0
	var shields_gained := lowers_played if rank_abilities_active else 0

	return {
		"sevens_played": sevens_played,
		"eights_played": eights_played,
		"nines_played": nines_played,
		"tens_played": tens_played,
		"lowers_played": lowers_played,
		"kings_played": kings_played,
		"aces_played": aces_played,
		"horniks_played": horniks_played,
		"king_curse_suit": king_curse_suit,
		"extra_draw": extra_draw,
		"extra_skip": extra_skip,
		"ace_hp_damage": ace_hp_damage,
		"mage_charge_boost": mage_charge_boost,
		"redraws_gained": redraws_gained,
		"bonus_gold": bonus_gold,
		"shields_gained": shields_gained,
		"requires_suit_pick": horniks_played > 0,
	}


static func format_combo_preview_effects(effects: Dictionary, lang: String = "en") -> String:
	var tags: Array[String] = []
	var ex_draw := int(effects.get("extra_draw", 0))
	if ex_draw > 0:
		tags.append(LialoI18n.tr_text("Rival +%d", "Soupeř +%d", lang) % ex_draw)
	var ace_dmg := int(effects.get("ace_hp_damage", 0))
	if ace_dmg > 0:
		tags.append(LialoI18n.tr_text("%d♥+Lock", "%d♥+Stopka", lang) % ace_dmg)
	var shd := int(effects.get("shields_gained", 0))
	if shd > 0:
		tags.append(LialoI18n.tr_text("+%d🛡", "+%d🛡", lang) % shd)
	var g := int(effects.get("bonus_gold", 0))
	if g > 0:
		tags.append("+%dg" % g)
	var rd := int(effects.get("redraws_gained", 0))
	if rd > 0:
		tags.append(LialoI18n.tr_text("+%dR", "+%dV", lang) % rd)
	if int(effects.get("kings_played", 0)) > 0:
		tags.append(LialoI18n.tr_text("Curse", "Kletba", lang))
	if int(effects.get("horniks_played", 0)) > 0:
		tags.append(LialoI18n.tr_text("Suit", "Barva", lang))
	return ", ".join(tags)
