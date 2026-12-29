extends RefCounted
class_name ScoringEngine
## Simplified Multiplier Scoring Engine for LIALO
## Formula: Total points = Card value × Number of cards played

const Catalog = preload("res://scripts/lialo_catalog.gd")
const ComboRules = preload("res://scripts/battle/combo_rules_engine.gd")

const BASE_CARD_CHIPS := {
	"7": 7,
	"8": 8,
	"9": 9,
	"10": 10,
	"D": 12,
	"H": 16,
	"K": 18,
	"E": 20,
}

const COURT_RANKS := ["D", "H", "K", "E"]
const RED_SUITS := ["CERVEN", "GULA"]
const BLACK_GREEN_SUITS := ["ZELEN", "ZALUD"]

# Real combo synergy multipliers live in ComboRulesEngine.COMBO_SYNERGY_MULT (linear 1.0 across counts).
const SLAM_BASE_CHIPS := {1: 0, 2: 0, 3: 0, 4: 0}
const SLAM_BASE_MULT := {1: 1.0, 2: 1.0, 3: 1.0, 4: 1.0}

const PRSI_7_CHIPS := 0
const PRSI_7_MULT := 0.0
const PRSI_7_COUNTER_CHIPS := 0
const PRSI_7_COUNTER_XMULT := 1.0
const PRSI_7_VOLLEY_MULT := 0.0

const PRSI_ACE_CHIPS := 0
const PRSI_ACE_MULT := 0.0
const PRSI_ACE_COUNTER_XMULT := 1.0

const PRSI_HORNIK_SHIFT_CHIPS := 0
const PRSI_HORNIK_SHIFT_MULT := 0.0

const SHED_PAR_TURNS := 12
const SHED_BASE_CHIPS := 0
const SHED_BASE_XMULT := 1.0
const SHED_EXP_PER_TURN := 1.0

const SEVEN_GRIMOIRE_STEP := 0.0
const MERCHANT_LEDGER_CHIP_STEP := 0

const RANK_ABILITY_INFO := {
	"7": {
		"title": "Seven Barrage", "title_cs": "Sedmový útok",
		"badge": "+2 DRAW", "badge_cs": "+2 LÍZÁNÍ",
		"col": Color(0.95, 0.34, 0.34),
		"desc": "Rival +2 (stack 7)",
		"desc_cs": "Soupeř +2 (přebij 7)"
	},
	"8": {
		"title": "Eight Infinity", "title_cs": "Nekonečná Osma",
		"badge": "∞ 8 CHAIN", "badge_cs": "∞ 8 ŘETĚZ",
		"col": Color(0.32, 0.88, 1.0),
		"desc": "Chain up to 4 Eights in one turn (8 × count)",
		"desc_cs": "Řetěz až 4 Osmiček v jednom tahu (8 × počet)"
	},
	"9": {
		"title": "Nine Conduit", "title_cs": "Vysátí Devítky",
		"badge": "✦ +1 REDRAW", "badge_cs": "✦ +1 VÝMĚNA",
		"col": Color(0.92, 0.38, 0.68),
		"desc": "+1 Mage Charge • +1 Redraw",
		"desc_cs": "+1 Nabití Mága • +1 Výměna"
	},
	"10": {
		"title": "Ten Bullion", "title_cs": "Zlatá Desítka",
		"badge": "+5 GOLD", "badge_cs": "+5 ZLATO",
		"col": Color(1.0, 0.82, 0.24),
		"desc": "+5 Florins on play",
		"desc_cs": "+5 Zlaťáků při zahrání"
	},
	"D": {
		"title": "Jack Guard", "title_cs": "Obrana Spodka",
		"badge": "+1 SHIELD", "badge_cs": "+1 ŠTÍT",
		"col": Color(0.46, 0.94, 0.56),
		"desc": "+1 Guard Shield",
		"desc_cs": "+1 Štít obrany"
	},
	"H": {
		"title": "Queen Wild", "title_cs": "Změna barvy",
		"badge": "WILD SUIT", "badge_cs": "ZMĚNA BARVY",
		"col": Color(0.74, 0.52, 1.0),
		"desc": "Wild • Choose next suit",
		"desc_cs": "Na cokoli • Zvol barvu"
	},
	"K": {
		"title": "King Challenge", "title_cs": "Královský útok",
		"badge": "1-3 HP DMG", "badge_cs": "1–3 HP ÚTOK",
		"col": Color(1.0, 0.72, 0.28),
		"desc": "1–3 ♥ DMG + Curse (block w/ K)",
		"desc_cs": "1–3 ♥ HP + Kletba (přebij K)"
	},
	"E": {
		"title": "Ace Strike", "title_cs": "Stopka Esa",
		"badge": "1/4/6 HP DMG", "badge_cs": "1/4/6 HP ÚTOK",
		"col": Color(0.96, 0.86, 0.32),
		"desc": "1/4/6 ♥ DMG + Stun (3× = KO)",
		"desc_cs": "1/4/6 ♥ HP + Stopka (3× = KO)"
	},
}

static func get_rank_ability_info(rank_id: String, lang: String = "en") -> Dictionary:
	var d: Dictionary = (RANK_ABILITY_INFO.get(rank_id, {}) as Dictionary).duplicate()
	if not d.is_empty():
		d["title"] = LialoI18n.tr_field(d, "title", "title_cs", lang)
		d["badge"] = LialoI18n.tr_field(d, "badge", "badge_cs", lang)
		d["desc"] = LialoI18n.tr_field(d, "desc", "desc_cs", lang)
	return d


static func _fmt_num(val: float) -> String:
	if absf(val - roundf(val)) < 0.005:
		return "%d" % int(round(val))
	if absf(val * 10.0 - roundf(val * 10.0)) < 0.05:
		return "%.1f" % val
	return "%.2f" % val


static func get_base_card_chips(rank_id: String, fallback_pts: int = 10) -> int:
	if BASE_CARD_CHIPS.has(rank_id):
		return int(BASE_CARD_CHIPS[rank_id])
	return fallback_pts


static func get_slam_name(cnt: int, played_cards: Array, lang: String = "en") -> String:
	if cnt <= 1:
		if played_cards.size() == 1 and str(played_cards[0].get("power_id", "")) != "":
			return LialoI18n.tr_text("Arcane Play", "Mocná karta", lang)
		return LialoI18n.tr_text("Single Play", "Tah kartou", lang)
	if cnt == 2:
		return LialoI18n.tr_text("Double Combo (2 cards)", "Dvojkombo (2 karty)", lang)
	if cnt == 3:
		return LialoI18n.tr_text("Triple Combo (3 cards)", "Trojkombo (3 karty)", lang)
	if cnt == 4:
		return LialoI18n.tr_text("Quad Combo (4 cards)", "Čtyřkombo (4 karty)", lang)
	return LialoI18n.format_params(LialoI18n.tr_text("{count}-Card Combo", "{count}-kartové Kombo", lang), {"count": cnt})


static func _make_step(
	phase: String,
	label: String,
	detail: String,
	chips_delta: int,
	flat_mult_delta: float,
	x_mult_factor: float,
	chips_after: int,
	flat_mult_after: float,
	x_mult_after: float,
	col: Color,
	relic_id: String = "",
	lightning: bool = false
) -> Dictionary:
	return {
		"phase": phase,
		"label": label,
		"detail": detail,
		"chips_delta": chips_delta,
		"flat_mult_delta": flat_mult_delta,
		"x_mult_factor": x_mult_factor,
		"chips_after": chips_after,
		"flat_mult_after": flat_mult_after,
		"x_mult_after": x_mult_after,
		"color": col,
		"relic_id": relic_id,
		"lightning": lightning,
	}


static func calculate_hand_score(
	played_cards: Array,
	active_relics: Array,
	current_hand: Array,
	context: Dictionary = {}
) -> Dictionary:
	var steps: Array[Dictionary] = []
	var cnt := played_cards.size()
	if cnt == 0:
		return {
			"card_value": 0,
			"card_count": 0,
			"base_chips": 0,
			"card_chips": 0,
			"total_chips": 0,
			"flat_mult": 1.0,
			"x_mult_product": 1.0,
			"effective_mult": 1.0,
			"final_score": 0,
			"slam_name": "No Cards",
			"shed_finisher": false,
			"shed_rem_turns": 0,
			"shed_x_mult": 1.0,
			"rival_drain": 0,
			"rival_bonus": 0,
			"bonus_gold": 0,
			"extra_draw": 0,
			"extra_skip": false,
			"lightning": false,
			"surge_kept": false,
			"new_surge_mult": 0.0,
			"jester_triggers": 1,
			"seven_grimoire_delta": 0.0,
			"seven_grimoire_new": 0.0,
			"seven_draw_bonus": 0,
			"ace_stun_bonus": 0,
			"ace_hp_damage": 0,
			"mage_charge_boost": 0,
			"mage_draws": 0,
			"shields_gained": 0,
			"redraws_gained": 0,
			"knight_mist_triggered": false,
			"thief_heist_triggered": false,
			"king_curse_suit": "",
			"formula_summary": "0 × 0 = 0",
			"steps": steps,
		}

	var tutorial_mode := bool(context.get("tutorial_mode", false))
	var tutorial_step := int(context.get("tutorial_step", 0))
	var lang := str(context.get("lang", LialoI18n.get_language()))
	var is_preview := bool(context.get("is_preview", false))
	var chosen_suit := str(context.get("chosen_suit", played_cards[cnt - 1].get("suit", "CERVEN")))
	var slam_name := get_slam_name(cnt, played_cards, lang)

	# Core Simplified Rule: Total points = Card value × Number of cards played
	var card_vals: Array[int] = []
	var sum_val := 0
	var rank_fx := ComboRules.resolve_rank_combo_effects(played_cards, tutorial_mode, tutorial_step)
	var sevens_played := int(rank_fx.get("sevens_played", 0))
	var eights_played := int(rank_fx.get("eights_played", 0))
	var nines_played := int(rank_fx.get("nines_played", 0))
	var tens_played := int(rank_fx.get("tens_played", 0))
	var lowers_played := int(rank_fx.get("lowers_played", 0))
	var kings_played := int(rank_fx.get("kings_played", 0))
	var king_curse_suit := str(rank_fx.get("king_curse_suit", ""))
	var aces_played := int(rank_fx.get("aces_played", 0))
	var horniks_played := int(rank_fx.get("horniks_played", 0))
	var all_red := true
	var bonus_gold := int(rank_fx.get("bonus_gold", 0))
	var extra_draw := int(rank_fx.get("extra_draw", 0))
	var extra_skip := bool(rank_fx.get("extra_skip", false))
	var rival_drain := 0
	var rival_bonus := 0
	var rival_weaken := false
	var lightning := (cnt >= 2)
	var surge_kept := false
	var new_surge_mult := 0.0
	var jester_triggers := 1
	var knight_mist_triggered := false
	var thief_heist_triggered := false
	var mage_charge_boost := int(rank_fx.get("mage_charge_boost", 0))
	var mage_draws := 0
	var shields_gained := int(rank_fx.get("shields_gained", 0))
	var redraws_gained := int(rank_fx.get("redraws_gained", 0))
	var player_gold := maxi(0, int(context.get("player_gold", 0)))

	var enc_rule := str(context.get("encounter_rule", ""))
	var enc_round := int(context.get("round_num", 1))
	for card in played_cards:
		var r_id := str(card.get("rank", ""))
		var s_id := str(card.get("suit", ""))
		var p_id := str(card.get("power_id", ""))
		var c_val := int(card.get("pts", get_base_card_chips(r_id, 18))) if p_id != "" else get_base_card_chips(r_id, int(card.get("pts", 8)))
		if p_id == "" and enc_rule != "" and EncounterRulesEngine._resolve_effective_rule(enc_rule, enc_round) == "RANK_INVERSION_TIDE":
			c_val = EncounterRulesEngine.get_effective_chip_value(r_id, enc_rule, enc_round)
		card_vals.append(c_val)
		sum_val += c_val
		if p_id != "":
			lightning = true
		if not (s_id in RED_SUITS):
			all_red = false

	var lead_val: int = card_vals[0]
	var same_value := true
	for cv in card_vals:
		if cv != lead_val:
			same_value = false
			break

	var base_subtotal := (lead_val * cnt) if same_value else sum_val
	var bonus_pts := 0
	var combo_syn_mult := ComboRules.get_combo_synergy_mult(cnt)
	var x_mult_product := combo_syn_mult
	var display_card_val := lead_val if same_value else int(round(float(sum_val) / float(cnt)))
	var mult_val := combo_syn_mult
	var breakdown_chips: Array[Dictionary] = []

	var running_pts := 0
	for ci in range(cnt):
		var c_d: Dictionary = played_cards[ci]
		var cv_i: int = card_vals[ci]
		running_pts += cv_i
		steps.append(_make_step(
			"card",
			("%d × %d" % [lead_val, ci + 1]) if same_value else ("+%d" % cv_i),
			"%s (%d pts)" % [str(c_d.get("rname", c_d.get("rank", "Card"))), cv_i],
			cv_i, 0.0, 1.0,
			running_pts, 1.0, 1.0,
			Color(0.62, 0.90, 1.0)
		))
	breakdown_chips.append({
		"tag": ("%d×%d" % [display_card_val, cnt]) if same_value else ("SUM %d" % base_subtotal),
		"val": "+%d" % base_subtotal,
		"col": Color(0.68, 0.92, 1.0),
	})
	if combo_syn_mult > 1.01:
		breakdown_chips.append({
			"tag": LialoI18n.tr_text("COMBO", "KOMBO", lang),
			"val": "×%s" % _fmt_num(combo_syn_mult),
			"col": Color(1.0, 0.86, 0.34),
		})
		steps.append(_make_step(
			"combo",
			LialoI18n.tr_text("%d-Card Combo (×%s)", "%d× Kombo (×%s)", lang) % [cnt, _fmt_num(combo_syn_mult)],
			LialoI18n.tr_text("Symmetrical Combo Synergy", "Symetrická synergie komba", lang),
			0, 0.0, combo_syn_mult,
			base_subtotal, combo_syn_mult, combo_syn_mult,
			Color(1.0, 0.86, 0.34), "", true
		))

	var final_score := int(round(float(base_subtotal) * combo_syn_mult))

	var ace_hp_damage := int(rank_fx.get("ace_hp_damage", 0))
	if aces_played > 0:
		steps.append(_make_step(
			"prsi",
			LialoI18n.tr_text("Ace Strike (-%d ♥ HP)", "Úder Esa (-%d ♥ HP)", lang) % ace_hp_damage,
			LialoI18n.tr_text("Turn Lock", "Stopka", lang),
			0, 0.0, 1.0, final_score, mult_val, x_mult_product,
			Color(1.0, 0.86, 0.36), "", aces_played >= 2
		))

	if sevens_played > 0:
		steps.append(_make_step(
			"prsi",
			LialoI18n.tr_text("Seven: Rival +%d Draw", "Sedma: Soupeř +%d", lang) % (sevens_played * 2),
			LialoI18n.tr_text("Draw Barrage", "Trestné lízání", lang),
			0, 0.0, 1.0, final_score, mult_val, x_mult_product,
			Color(1.0, 0.56, 0.30), "", sevens_played >= 2
		))

	if not tutorial_mode:
		for card in played_cards:
			var cls_id := Catalog.normalize_card_class(str(card.get("edition", card.get("card_class", "NORMAL"))))
			var cls_info := Catalog.get_card_class(cls_id)
			bonus_gold += int(cls_info.get("gold_bonus", 2))
			match cls_id:
				"MAGE":
					var m_chg := int(card.get("mage_charge", 0))
					var max_c := int(cls_info.get("max_charge", 2))
					if m_chg >= max_c:
						mage_draws += 1
						bonus_pts += 15
						x_mult_product *= 1.55
						rival_drain += 10
						lightning = true
						breakdown_chips.append({"tag": LialoI18n.tr_text("MAGE 2/2", "MÁG 2/2", lang), "val": "+15 ×1.55", "col": Color(0.54, 0.72, 1.0)})
						steps.append(_make_step("edition", "MAGE BURST (+15 & ×1.55)", str(card.get("rname", "")), 15, 0.0, 1.55, base_subtotal + bonus_pts, mult_val, x_mult_product, Color(0.64, 0.44, 1.0), "", true))
					else:
						bonus_pts += 5
						breakdown_chips.append({"tag": LialoI18n.tr_text("MAGE", "MÁG", lang), "val": "+5", "col": Color(0.68, 0.52, 1.0)})
						steps.append(_make_step("edition", "ARCANE AURA (+5)", str(card.get("rname", "")), 5, 0.0, 1.0, base_subtotal + bonus_pts, mult_val, x_mult_product, Color(0.64, 0.44, 1.0)))
				"KNIGHT":
					knight_mist_triggered = true
					bonus_pts += 10
					x_mult_product *= 1.5
					lightning = true
					breakdown_chips.append({"tag": LialoI18n.tr_text("KNIGHT", "RYTÍŘ", lang), "val": "+10 ×1.5", "col": Color(0.66, 0.88, 1.0)})
					steps.append(_make_step("edition", "STEEL IMPACT (+10 & ×1.5)", str(card.get("rname", "")), 10, 0.0, 1.5, base_subtotal + bonus_pts, mult_val, x_mult_product, Color(0.60, 0.88, 0.98), "", true))
				"MERCHANT":
					var m_gold := int(cls_info.get("gold_bonus", 10))
					var gilded_pts := 8 + mini(20, int(player_gold / 15))
					var gilded_xm := 1.25 if player_gold >= 60 else 1.0
					bonus_pts += gilded_pts
					if gilded_xm > 1.01:
						x_mult_product *= gilded_xm
						lightning = true
						breakdown_chips.append({"tag": LialoI18n.tr_text("GUILD", "KUPEC", lang), "val": "+%d ×1.25 & +%dg" % [gilded_pts, m_gold], "col": Color(1.0, 0.84, 0.28)})
						steps.append(_make_step("edition", "GILDED LEVERAGE (+%d, ×1.25 & +%dg)" % [gilded_pts, m_gold], str(card.get("rname", "")), gilded_pts, 0.0, gilded_xm, base_subtotal + bonus_pts, mult_val, x_mult_product, Color(1.0, 0.82, 0.24), "", true))
					else:
						breakdown_chips.append({"tag": LialoI18n.tr_text("GUILD", "KUPEC", lang), "val": "+%d & +%dg" % [gilded_pts, m_gold], "col": Color(1.0, 0.84, 0.28)})
						steps.append(_make_step("edition", "BULLION (+%d & +%dg)" % [gilded_pts, m_gold], str(card.get("rname", "")), gilded_pts, 0.0, 1.0, base_subtotal + bonus_pts, mult_val, x_mult_product, Color(1.0, 0.82, 0.24)))
				"THIEF":
					thief_heist_triggered = true
					bonus_pts += 12
					rival_drain += 8
					var is_ambush := (cnt >= 2) or (str(card.get("rank", "")) == "7") or (str(card.get("power_id", "")) != "")
					if is_ambush:
						x_mult_product *= 1.25
						lightning = true
						breakdown_chips.append({"tag": LialoI18n.tr_text("THIEF", "ZLODĚJ", lang), "val": "+12 ×1.25 -8", "col": Color(0.28, 0.92, 0.56)})
						steps.append(_make_step("edition", "SHADOW CUT (+12, ×1.25 & -8 Rival)", str(card.get("rname", "")), 12, 0.0, 1.25, base_subtotal + bonus_pts, mult_val, x_mult_product, Color(0.28, 0.90, 0.56), "", true))
					else:
						breakdown_chips.append({"tag": LialoI18n.tr_text("THIEF", "ZLODĚJ", lang), "val": "+12 -8", "col": Color(0.28, 0.92, 0.56)})
						steps.append(_make_step("edition", "SHADOW CUT (+12 & -8 Rival)", str(card.get("rname", "")), 12, 0.0, 1.0, base_subtotal + bonus_pts, mult_val, x_mult_product, Color(0.28, 0.90, 0.56)))

		for card in played_cards:
			var p_id := str(card.get("power_id", ""))
			if p_id == "" or p_id == "SPEC_PRISM":
				continue
			var p_res := _apply_power_scoring(card, true, cnt, chosen_suit, current_hand, context, is_preview)
			var p_chips := int(p_res["chips"])
			var p_xm := float(p_res["x_mult"])
			bonus_pts += p_chips
			x_mult_product *= p_xm
			rival_drain += int(p_res["rival_drain"])
			bonus_gold += int(p_res["bonus_gold"])
			extra_draw += int(p_res["extra_draw"])
			if bool(p_res["extra_skip"]):
				extra_skip = true
			if bool(p_res.get("rival_weaken", false)):
				rival_weaken = true
			if bool(p_res["lightning"]):
				lightning = true
			if bool(p_res["surge_kept"]):
				surge_kept = true
				new_surge_mult += float(p_res["new_surge_mult"])
			if bool(p_res["jester_double"]):
				jester_triggers = 2
			if str(p_res["label"]) != "":
				var p_val_txt := ""
				if p_chips > 0 and p_xm > 1.01:
					p_val_txt = "+%d ×%.1f" % [p_chips, p_xm]
				elif p_chips > 0:
					p_val_txt = "+%d" % p_chips
				elif p_xm > 1.01:
					p_val_txt = "×%.1f" % p_xm
				else:
					p_val_txt = "FX"
				breakdown_chips.append({"tag": str(card.get("rname", p_id)), "val": p_val_txt, "col": card.get("accent", Color(1.0, 0.85, 0.3))})
				steps.append(_make_step(
					"power",
					str(p_res["label"]),
					str(card.get("rname", p_id)),
					p_chips, 0.0, p_xm,
					base_subtotal + bonus_pts, mult_val, x_mult_product,
					card.get("accent", Color(1.0, 0.85, 0.3)), "", bool(p_res["lightning"])
				))

		# Active 8 Core Build Relics & Bankai Awakening Buffs (v0.192 Overhaul)
		for _rt in range(jester_triggers):
			for card in played_cards:
				var s_id := str(card.get("suit", ""))
				var r_id := str(card.get("rank", ""))
				var has_pwr := str(card.get("power_id", "")) != ""
				var c_cls := Catalog.normalize_card_class(str(card.get("edition", card.get("card_class", "NORMAL"))))
				# Build 1: Guillotine Aces
				if "REL_FORGEMASTER" in active_relics and (r_id == "E" or c_cls == "KNIGHT"):
					bonus_pts += 15
					breakdown_chips.append({"tag": "Anvil", "val": "+15", "col": Color(0.32, 0.88, 1.0)})
					steps.append(_make_step("relic", "Executioner's Anvil (+15)", "Ace / Knight", 15, 0.0, 1.0, base_subtotal + bonus_pts, mult_val, x_mult_product, Color(0.32, 0.88, 1.0), "REL_FORGEMASTER"))
				# Build 2: Mirror Monarch
				if "REL_ROYAL" in active_relics and (r_id in COURT_RANKS):
					bonus_pts += 12
					if r_id == "K":
						shields_gained += 1
					breakdown_chips.append({"tag": "Signet", "val": "+12", "col": Color(1.0, 0.84, 0.34)})
					steps.append(_make_step("relic", "Monarch's Signet (+12)", "Court Card", 12, 0.0, 1.0, base_subtotal + bonus_pts, mult_val, x_mult_product, Color(1.0, 0.84, 0.34), "REL_ROYAL"))
				if "REL_IRON_BOOT" in active_relics and (r_id == "H" or r_id == "D"):
					x_mult_product *= 1.25
					breakdown_chips.append({"tag": "Aegis", "val": "×1.25", "col": Color(0.74, 0.82, 0.92)})
					steps.append(_make_step("relic", "Aegis Greaves (×1.25)", "Guard / Wild", 0, 0.0, 1.25, base_subtotal + bonus_pts, mult_val, x_mult_product, Color(0.74, 0.82, 0.92), "REL_IRON_BOOT"))
				# Build 3: Chaos Jester
				if "REL_GREED" in active_relics:
					if s_id == "GULA" or has_pwr:
						bonus_gold += 8
						steps.append(_make_step("relic", "+8 Florins", "Trickster's Scale", 0, 0.0, 1.0, base_subtotal + bonus_pts, mult_val, x_mult_product, Color(1.0, 0.82, 0.24), "REL_GREED"))
					if r_id == "H":
						bonus_pts += 12
						breakdown_chips.append({"tag": "Scale", "val": "+12", "col": Color(1.0, 0.82, 0.24)})
				if "REL_SEVEN_GRIMOIRE" in active_relics and (r_id == "7" or c_cls == "THIEF"):
					bonus_pts += 12
					rival_drain += 10
					breakdown_chips.append({"tag": "Grimoire", "val": "+12/-10", "col": Color(0.94, 0.40, 0.84)})
					steps.append(_make_step("relic", "Grimoire of Sevens (+12 & -10 Rival)", "Seven / Thief", 12, 0.0, 1.0, base_subtotal + bonus_pts, mult_val, x_mult_product, Color(0.94, 0.40, 0.84), "REL_SEVEN_GRIMOIRE"))
				# Build 4: Mistblade Shadow
				if "REL_FANG" in active_relics and (s_id == "CERVEN" or cnt >= 2):
					bonus_pts += 8
					rival_drain += 12
					breakdown_chips.append({"tag": "Fang", "val": "-12 Rival", "col": Color(0.92, 0.20, 0.34)})
					steps.append(_make_step("relic", "Phantom Fang (+8 & -12 Rival)", "Shadow Affinity", 8, 0.0, 1.0, base_subtotal + bonus_pts, mult_val, x_mult_product, Color(0.92, 0.20, 0.34), "REL_FANG"))
			if "REL_FORGEMASTER" in active_relics and cnt >= 2:
				bonus_pts += 20
				breakdown_chips.append({"tag": "Anvil Combo", "val": "+20", "col": Color(0.32, 0.88, 1.0)})
			if "REL_FINAL_TOLL" in active_relics and (cnt >= 2 or current_hand.size() <= 1):
				var ft_def := Catalog.get_relic("REL_FINAL_TOLL")
				var toll_m := float(ft_def.get("x_mult_finish", 1.85)) if current_hand.size() <= 1 else float(ft_def.get("x_mult_combo", 1.40))
				x_mult_product *= toll_m
				lightning = true
				breakdown_chips.append({"tag": "Oath", "val": "×%s" % _fmt_num(toll_m), "col": Color(1.0, 0.28, 0.34)})
				steps.append(_make_step("relic", "Executioner's Oath (×%s)" % _fmt_num(toll_m), "Lethal Finish", 0, 0.0, toll_m, base_subtotal + bonus_pts, mult_val, x_mult_product, Color(1.0, 0.28, 0.34), "REL_FINAL_TOLL", true))
			if "REL_OVERCHARGE" in active_relics and cnt >= 2:
				mage_charge_boost += 1
				var has_mage_or_pwr := false
				for mc in played_cards:
					if str(mc.get("power_id", "")) != "" or Catalog.normalize_card_class(str(mc.get("edition", mc.get("card_class", "NORMAL")))) == "MAGE":
						has_mage_or_pwr = true
						break
				if has_mage_or_pwr:
					x_mult_product *= 1.45
					lightning = true
					breakdown_chips.append({"tag": "Mist Conduit", "val": "×1.45", "col": Color(0.38, 0.96, 0.78)})
					steps.append(_make_step("relic", "Mistborn Conduit (×1.45)", "Mage / Power Surge", 0, 0.0, 1.45, base_subtotal + bonus_pts, mult_val, x_mult_product, Color(0.38, 0.96, 0.78), "REL_OVERCHARGE", true))

			# 5 Era Passive Relics (Campaign Overhaul G3)
			if "REL_ERA_SCARAB" in active_relics:
				var scarab_hits := 0
				for sc in played_cards:
					if str(sc.get("suit", "")) == "GULA" or str(sc.get("power_id", "")) != "":
						scarab_hits += 1
				if scarab_hits > 0:
					bonus_pts += 14 * scarab_hits
					bonus_gold += 4 * scarab_hits
					breakdown_chips.append({"tag": "Scarab", "val": "+%d/+%dg" % [14 * scarab_hits, 4 * scarab_hits], "col": Color(1.0, 0.82, 0.24)})
					steps.append(_make_step("relic", "Sun Scarab (+%d)" % (14 * scarab_hits), "Bells / Power", 14 * scarab_hits, 0.0, 1.0, base_subtotal + bonus_pts, mult_val, x_mult_product, Color(1.0, 0.82, 0.24), "REL_ERA_SCARAB"))
			if "REL_ERA_LAUREL" in active_relics and cnt >= 2:
				bonus_pts += 18
				breakdown_chips.append({"tag": "Laurel", "val": "+18 & +1🛡", "col": Color(0.96, 0.34, 0.26)})
				steps.append(_make_step("relic", "Imperial Laurel (+18 & +1 Shield)", "2+ Combo", 18, 0.0, 1.0, base_subtotal + bonus_pts, mult_val, x_mult_product, Color(0.96, 0.34, 0.26), "REL_ERA_LAUREL"))
			if "REL_ERA_ASTRONOMICAL" in active_relics:
				var orloj_hits := 0
				for oc in played_cards:
					if str(oc.get("rank", "")) in ["10", "K", "E"]:
						orloj_hits += 1
				if orloj_hits > 0:
					bonus_pts += 10 * orloj_hits
					x_mult_product *= 1.30
					lightning = true
					breakdown_chips.append({"tag": "Orloj", "val": "×1.30", "col": Color(0.98, 0.78, 0.32)})
					steps.append(_make_step("relic", "Orloj Gear (×1.30)", "10 / K / E", 10 * orloj_hits, 0.0, 1.30, base_subtotal + bonus_pts, mult_val, x_mult_product, Color(0.98, 0.78, 0.32), "REL_ERA_ASTRONOMICAL", true))
			if "REL_ERA_COMPASS" in active_relics:
				var comp_hits := 0
				for cc in played_cards:
					if str(cc.get("suit", "")) == "ZELEN" or bool(cc.get("is_wild", false)) or str(cc.get("rank", "")) == "H":
						comp_hits += 1
				if comp_hits > 0:
					bonus_pts += 12 * comp_hits
					rival_drain += 14 * comp_hits
					breakdown_chips.append({"tag": "Astrolabe", "val": "-%d Rival" % (14 * comp_hits), "col": Color(0.24, 0.90, 0.82)})
					steps.append(_make_step("relic", "Corsair's Astrolabe (+%d / -%d)" % [12 * comp_hits, 14 * comp_hits], "Leaves / Wild", 12 * comp_hits, 0.0, 1.0, base_subtotal + bonus_pts, mult_val, x_mult_product, Color(0.24, 0.90, 0.82), "REL_ERA_COMPASS"))
			if "REL_ERA_LEDGER" in active_relics and cnt >= 2:
				var pwr_hits := 0
				for lc in played_cards:
					if str(lc.get("power_id", "")) != "":
						pwr_hits += 1
				if pwr_hits > 0:
					var lg_def := Catalog.get_relic("REL_ERA_LEDGER")
					var lg_chips := int(lg_def.get("bonus_chips", 15))
					var lg_mult := float(lg_def.get("x_mult", 1.20))
					bonus_pts += lg_chips * pwr_hits
					x_mult_product *= lg_mult
					lightning = true
					breakdown_chips.append({"tag": "Ledger", "val": "+%d ×%s" % [lg_chips * pwr_hits, _fmt_num(lg_mult)], "col": Color(1.0, 0.42, 0.32)})
					steps.append(_make_step("relic", "Black Ledger (+%d & ×%s)" % [lg_chips * pwr_hits, _fmt_num(lg_mult)], "Combo Power Surge", lg_chips * pwr_hits, 0.0, lg_mult, base_subtotal + bonus_pts, mult_val, x_mult_product, Color(1.0, 0.42, 0.32), "REL_ERA_LEDGER", true))
			if "REL_ERA_SUNSTONE" in active_relics:
				var sun_hits := 0
				for sc in played_cards:
					if str(sc.get("rank", "")) in ["7", "E"]:
						sun_hits += 1
				if cnt >= 2 or sun_hits > 0:
					bonus_pts += 14
					breakdown_chips.append({"tag": "Sunstone", "val": "+14" + (" & +1🛡" if sun_hits > 0 else ""), "col": Color(0.46, 0.86, 1.0)})
					steps.append(_make_step("relic", "Viking Sunstone (+14)", "Raid / 7 / E", 14, 0.0, 1.0, base_subtotal + bonus_pts, mult_val, x_mult_product, Color(0.46, 0.86, 1.0), "REL_ERA_SUNSTONE"))
			if "REL_ERA_BONE_TOTEM" in active_relics:
				var acorn_hits := 0
				for bc in played_cards:
					if str(bc.get("suit", "")) == "ZALUD":
						acorn_hits += 1
				if cnt >= 2 or acorn_hits > 0:
					bonus_pts += 12
					bonus_gold += 4
					breakdown_chips.append({"tag": "Totem", "val": "+12/+4g", "col": Color(0.92, 0.74, 0.38)})
					steps.append(_make_step("relic", "Carved Bone Totem (+12 & +4g)", "Acorn / Combo", 12, 0.0, 1.0, base_subtotal + bonus_pts, mult_val, x_mult_product, Color(0.92, 0.74, 0.38), "REL_ERA_BONE_TOTEM"))

		# Grand Seal Awakening Persistent Build Buff (4-card combo transformation)
		if bool(context.get("bankai_active", false)):
			var b_build := str(context.get("bankai_build_id", "GUILLOTINE_ACES"))
			var seal_tag := LialoI18n.tr_text("SEAL", "PEČEŤ", lang)
			match b_build:
				"GUILLOTINE_ACES":
					x_mult_product *= 1.4
					bonus_pts += 15 * aces_played
					lightning = true
					breakdown_chips.append({"tag": seal_tag, "val": "×1.4", "col": Color(0.32, 0.88, 1.0)})
					steps.append(_make_step("relic", "GRAND SEAL: SEAL OF EXECUTION (×1.4)", "Awakened Execution", 15 * aces_played, 0.0, 1.4, base_subtotal + bonus_pts, mult_val, x_mult_product, Color(0.32, 0.88, 1.0), "", true))
				"MIRROR_MONARCH":
					var court_cnt := 0
					for cc in played_cards:
						if str(cc.get("rank", "")) in COURT_RANKS:
							court_cnt += 1
					bonus_pts += 18 * maxi(1, court_cnt)
					x_mult_product *= 1.35
					shields_gained += 1
					breakdown_chips.append({"tag": seal_tag, "val": "×1.35 +SHIELD", "col": Color(1.0, 0.78, 0.28)})
					steps.append(_make_step("relic", "GRAND SEAL: SOVEREIGN SEAL (×1.35)", "Awakened Monarch", 18 * maxi(1, court_cnt), 0.0, 1.35, base_subtotal + bonus_pts, mult_val, x_mult_product, Color(1.0, 0.78, 0.28), "", true))
				"CHAOS_JESTER":
					bonus_gold += 20
					rival_drain += 14
					if sevens_played > 0:
						extra_draw += 2 * sevens_played
					x_mult_product *= 1.35
					lightning = true
					breakdown_chips.append({"tag": seal_tag, "val": "×1.35 -14", "col": Color(0.96, 0.36, 0.78)})
					steps.append(_make_step("relic", "GRAND SEAL: JESTER'S PACT (×1.35)", "Awakened Chaos", 0, 0.0, 1.35, base_subtotal + bonus_pts, mult_val, x_mult_product, Color(0.96, 0.36, 0.78), "", true))
				"MISTBLADE_DUELIST":
					mage_charge_boost += 2
					if cnt >= 2:
						rival_drain += 15
						x_mult_product *= 1.45
					else:
						x_mult_product *= 1.25
					lightning = true
					breakdown_chips.append({"tag": seal_tag, "val": "×1.45 -15", "col": Color(0.38, 0.96, 0.78)})
					steps.append(_make_step("relic", "GRAND SEAL: MISTBOUND RITE (×1.45)", "Awakened Shadow", 0, 0.0, 1.45 if cnt >= 2 else 1.25, base_subtotal + bonus_pts, mult_val, x_mult_product, Color(0.38, 0.96, 0.78), "", true))

		# Active Tabletop Relic Buffs (Blood-Ink Seal ×2, Phantom Mask ×2, Storm Surge)
		if bool(context.get("blood_seal_active", false)):
			x_mult_product *= 2.0
			rival_drain += 10
			lightning = true
			breakdown_chips.append({"tag": LialoI18n.tr_text("SEAL", "PEČEŤ", lang), "val": "×2", "col": Color(0.96, 0.14, 0.24)})
			steps.append(_make_step("relic", "Blood-Ink Seal (×2.0)", "Crimson Resonance", 0, 0.0, 2.0, base_subtotal + bonus_pts, mult_val, x_mult_product, Color(0.96, 0.14, 0.24), "TRELIC_BLOOD_SEAL", true))
		if bool(context.get("hollow_mask_active", false)):
			x_mult_product *= 2.0
			lightning = true
			breakdown_chips.append({"tag": "PHANTOM", "val": "×2 WILD", "col": Color(1.0, 0.22, 0.30)})
			steps.append(_make_step("relic", "Phantom Mask (×2.0)", "Phantom Aura", 0, 0.0, 2.0, base_subtotal + bonus_pts, mult_val, x_mult_product, Color(1.0, 0.22, 0.30), "TRELIC_HOLLOW_MASK", true))
		var ctx_surge := float(context.get("surge_mult", 0.0))
		if ctx_surge > 0.01:
			var s_fac := maxf(1.5, roundf((1.0 + ctx_surge * 0.5) * 2.0) * 0.5)
			x_mult_product *= s_fac
			breakdown_chips.append({"tag": "SURGE", "val": "×%s" % _fmt_num(s_fac), "col": Color(0.32, 0.90, 1.0)})

		# #28 Blacksmith Card Infusions (applied cleanly in live combat & previews)
		var inf_pts := 0
		var inf_mult := 0.0
		for ic in played_cards:
			var inf_id := str(ic.get("infusion", ""))
			match inf_id:
				"INF_EMBER":
					inf_pts += 10
				"INF_SWIFT":
					extra_draw += 1
				"INF_GILDED":
					bonus_gold += 6
				"INF_ECHO":
					inf_mult += 0.35
				"INF_WARD":
					if cnt >= 2:
						shields_gained += 1
		if inf_pts > 0 or inf_mult > 0.01:
			bonus_pts += inf_pts
			if inf_mult > 0.01:
				x_mult_product *= (1.0 + inf_mult)
			breakdown_chips.append({"tag": "RUNE", "val": "+%d/×%.2f" % [inf_pts, 1.0 + inf_mult], "col": Color(1.0, 0.58, 0.24)})
			steps.append(_make_step("relic", "Blacksmith Rune (+%d / ×%.2f)" % [inf_pts, 1.0 + inf_mult], "Card Infusion", inf_pts, 0.0, 1.0 + inf_mult, base_subtotal + bonus_pts, mult_val, x_mult_product, Color(1.0, 0.58, 0.24)))

		# #24 Class Resonance context multiplier (for preview & breakdown accuracy)
		var res_pts := int(context.get("resonance_bonus_pts", 0))
		var res_mult := float(context.get("resonance_bonus_mult", 1.0))
		if res_pts > 0 or res_mult > 1.01:
			bonus_pts += res_pts
			x_mult_product *= res_mult
			lightning = true
			breakdown_chips.append({"tag": "RESONANCE", "val": "×%.2f" % res_mult, "col": Color(0.76, 0.54, 1.0)})
			steps.append(_make_step("relic", "Class Resonance", "Class Synergy", res_pts, 0.0, res_mult, base_subtotal + bonus_pts, mult_val, x_mult_product, Color(0.76, 0.54, 1.0), "", true))

	# Era & City Boss Modifier Scoring Rules
	var active_bm := str(context.get("boss_mod", ""))
	if not tutorial_mode and active_bm != "":
		var any_pwr := false
		var any_wild := false
		var any_class_card := false
		for bc in played_cards:
			if str(bc.get("power_id", "")) != "":
				any_pwr = true
			if bool(bc.get("is_wild", false)) or str(bc.get("rank", "")) == "H":
				any_wild = true
			if Catalog.normalize_card_class(str(bc.get("edition", bc.get("card_class", "NORMAL")))) != "NORMAL":
				any_class_card = true
		var in_flow := bool(context.get("flow_chain", false))
		var turn_num := int(context.get("match_turn_count", 1))
		match active_bm:
			"SCROLL_TAX":
				if in_flow:
					bonus_pts += 8
					breakdown_chips.append({"tag": "FLOW", "val": "+8", "col": Color(0.95, 0.78, 0.32)})
					steps.append(_make_step("boss", "Suit Flow (+8)", "Scroll Tax", 8, 0.0, 1.0, base_subtotal + bonus_pts, mult_val, x_mult_product, Color(0.95, 0.78, 0.32)))
			"PHAROS_BEACON":
				if turn_num % 2 == 0 and chosen_suit in RED_SUITS:
					bonus_pts += 12
					breakdown_chips.append({"tag": "PHAROS", "val": "+12", "col": Color(1.0, 0.84, 0.34)})
					steps.append(_make_step("boss", "Pharos Beacon (+12)", "Even Red Suit", 12, 0.0, 1.0, base_subtotal + bonus_pts, mult_val, x_mult_product, Color(1.0, 0.84, 0.34)))
				elif cnt == 1 and not in_flow:
					rival_bonus += 4
					steps.append(_make_step("boss", "Pharos Tax (Rival +4)", "Off-Suit Solo", 0, 0.0, 1.0, base_subtotal + bonus_pts, mult_val, x_mult_product, Color(0.96, 0.42, 0.36)))
			"PHARAOH_SEAL":
				if cnt >= 2 or any_pwr:
					bonus_pts += 15
					breakdown_chips.append({"tag": "SEAL", "val": "+15", "col": Color(1.0, 0.82, 0.30)})
					steps.append(_make_step("boss", "Pharaoh Seal (+15)", "Combo / Power", 15, 0.0, 1.0, base_subtotal + bonus_pts, mult_val, x_mult_product, Color(1.0, 0.82, 0.30)))
				elif cnt == 1 and base_subtotal < 20:
					bonus_pts -= 2
					steps.append(_make_step("boss", "Pharaoh Tax (-2)", "Weak Solo", -2, 0.0, 1.0, base_subtotal + bonus_pts, mult_val, x_mult_product, Color(0.95, 0.42, 0.34)))
			"TESTUDO_PHALANX":
				var has_knight := false
				for kc in played_cards:
					if Catalog.normalize_card_class(str(kc.get("edition", kc.get("card_class", "NORMAL")))) == "KNIGHT":
						has_knight = true
						break
				if cnt >= 3 or has_knight:
					bonus_pts += 25
					breakdown_chips.append({"tag": "TESTUDO", "val": "+25", "col": Color(0.74, 0.84, 0.96)})
					steps.append(_make_step("boss", "Testudo Breach (+25)", "3+ / Knight", 25, 0.0, 1.0, base_subtotal + bonus_pts, mult_val, x_mult_product, Color(0.74, 0.84, 0.96)))
				elif cnt == 1 and not any_pwr:
					x_mult_product *= 0.80
					breakdown_chips.append({"tag": "WALL", "val": "×0.8", "col": Color(0.95, 0.44, 0.36)})
					steps.append(_make_step("boss", "Shield Wall (×0.8)", "Solo Blocked", 0, 0.0, 0.80, base_subtotal + bonus_pts, mult_val, x_mult_product, Color(0.95, 0.44, 0.36)))
			"CAESAR_TRIBUTE":
				if cnt >= 2:
					bonus_pts += 25
					breakdown_chips.append({"tag": "CAESAR", "val": "+25", "col": Color(1.0, 0.78, 0.30)})
					steps.append(_make_step("boss", "Caesar Spoils (+25)", "2+ Combo", 25, 0.0, 1.0, base_subtotal + bonus_pts, mult_val, x_mult_product, Color(1.0, 0.78, 0.30)))
				else:
					rival_bonus += 4
					steps.append(_make_step("boss", "Caesar Tribute (Rival +4)", "Solo Play", 0, 0.0, 1.0, base_subtotal + bonus_pts, mult_val, x_mult_product, Color(0.95, 0.40, 0.34)))
			"IRON_JOUST":
				if cnt >= 2 or sevens_played > 0 or any_pwr:
					bonus_pts += 20
					breakdown_chips.append({"tag": "JOUST", "val": "+20", "col": Color(0.72, 0.88, 1.0)})
					steps.append(_make_step("boss", "Iron Joust (+20)", "Seven / Combo / Power", 20, 0.0, 1.0, base_subtotal + bonus_pts, mult_val, x_mult_product, Color(0.72, 0.88, 1.0)))
				else:
					bonus_pts -= 2
					steps.append(_make_step("boss", "Joust Tax (-2)", "Solo Play", -2, 0.0, 1.0, base_subtotal + bonus_pts, mult_val, x_mult_product, Color(0.95, 0.44, 0.36)))
			"GUILD_CHARTER":
				var last_suit := str(context.get("last_player_suit", ""))
				if cnt >= 2 or any_class_card:
					bonus_pts += 14
					bonus_gold += 4
					breakdown_chips.append({"tag": "CHARTER", "val": "+14/+4g", "col": Color(1.0, 0.82, 0.30)})
					steps.append(_make_step("boss", "Guild Charter (+14 & +4g)", "Class / Combo", 14, 0.0, 1.0, base_subtotal + bonus_pts, mult_val, x_mult_product, Color(1.0, 0.82, 0.30)))
				elif cnt == 1 and last_suit != "" and last_suit == chosen_suit:
					bonus_pts -= 6
					steps.append(_make_step("boss", "Guild Toll (-6)", "Repeat Suit Solo", -6, 0.0, 1.0, base_subtotal + bonus_pts, mult_val, x_mult_product, Color(0.95, 0.44, 0.36)))
			"BROADSIDE_SALVO":
				if sevens_played > 0 or any_pwr:
					bonus_pts += 16
					rival_drain += 8
					breakdown_chips.append({"tag": "SALVO", "val": "+16/-8", "col": Color(0.28, 0.90, 0.84)})
					steps.append(_make_step("boss", "Broadside Salvo (+16 / -8 Rival)", "Seven / Power", 16, 0.0, 1.0, base_subtotal + bonus_pts, mult_val, x_mult_product, Color(0.28, 0.90, 0.84)))
				elif cnt == 1 and str(played_cards[0].get("rank", "")) in ["8", "9"]:
					bonus_pts -= 4
					steps.append(_make_step("boss", "Hull Hit (-4)", "Lone 8/9", -4, 0.0, 1.0, base_subtotal + bonus_pts, mult_val, x_mult_product, Color(0.95, 0.44, 0.36)))
			"SYNDICATE_CUT":
				if cnt >= 2:
					bonus_pts += 28
					breakdown_chips.append({"tag": "HEIST", "val": "+28", "col": Color(1.0, 0.68, 0.28)})
					steps.append(_make_step("boss", "Syndicate Heist (+28)", "2+ Combo", 28, 0.0, 1.0, base_subtotal + bonus_pts, mult_val, x_mult_product, Color(1.0, 0.68, 0.28)))
				else:
					x_mult_product *= 0.90
					steps.append(_make_step("boss", "Syndicate Cut (×0.9)", "Solo Cut", 0, 0.0, 0.90, base_subtotal + bonus_pts, mult_val, x_mult_product, Color(0.95, 0.44, 0.36)))
			"CELLBLOCK_LOCKDOWN":
				if cnt >= 3 or any_wild:
					x_mult_product *= 1.35
					lightning = true
					breakdown_chips.append({"tag": "BREAKOUT", "val": "×1.35", "col": Color(1.0, 0.46, 0.30)})
					steps.append(_make_step("boss", "Cellblock Breakout (×1.35)", "3+ / Wild", 0, 0.0, 1.35, base_subtotal + bonus_pts, mult_val, x_mult_product, Color(1.0, 0.46, 0.30), "", true))
				elif cnt == 1 and not any_pwr:
					bonus_pts -= 5
					steps.append(_make_step("boss", "Lockdown Tax (-5)", "Solo Non-Power", -5, 0.0, 1.0, base_subtotal + bonus_pts, mult_val, x_mult_product, Color(0.95, 0.44, 0.36)))

	if x_mult_product > 6.0:
		x_mult_product = 6.0 + (x_mult_product - 6.0) * 0.35
	var clamped_pts := maxi(1, base_subtotal + bonus_pts)
	final_score = maxi(1, int(round(float(clamped_pts) * x_mult_product)))
	var eff_mult := x_mult_product

	var did_shed := (not (tutorial_mode and tutorial_step < 6)) and current_hand.is_empty()
	var formula_txt := ""
	if bonus_pts > 0 and x_mult_product > 1.01:
		formula_txt = "(%d + %d) × %s = %d" % [base_subtotal, bonus_pts, _fmt_num(x_mult_product), final_score]
	elif bonus_pts > 0:
		formula_txt = "%d + %d = %d" % [base_subtotal, bonus_pts, final_score]
	elif x_mult_product > 1.01:
		formula_txt = "%d × %s = %d" % [base_subtotal, _fmt_num(x_mult_product), final_score]
	else:
		formula_txt = "%d × %d = %d" % [display_card_val, cnt, final_score]

	return {
		"card_value": display_card_val,
		"card_count": cnt,
		"synergy_mult": combo_syn_mult,
		"base_subtotal": base_subtotal,
		"bonus_pts": bonus_pts,
		"base_chips": display_card_val,
		"card_chips": base_subtotal + bonus_pts,
		"total_chips": base_subtotal + bonus_pts,
		"flat_mult": mult_val,
		"x_mult_product": x_mult_product,
		"effective_mult": eff_mult,
		"final_score": final_score,
		"slam_name": slam_name,
		"shed_finisher": did_shed,
		"shed_rem_turns": 0,
		"shed_x_mult": 1.0,
		"rival_drain": rival_drain,
		"rival_bonus": rival_bonus,
		"rival_weaken": rival_weaken,
		"bonus_gold": bonus_gold,
		"extra_draw": extra_draw,
		"extra_skip": extra_skip,
		"lightning": lightning,
		"surge_kept": surge_kept,
		"new_surge_mult": new_surge_mult,
		"jester_triggers": jester_triggers,
		"seven_grimoire_delta": 0.0,
		"seven_grimoire_new": 0.0,
		"seven_draw_bonus": 0,
		"ace_stun_bonus": 0,
		"ace_hp_damage": ace_hp_damage,
		"mage_charge_boost": mage_charge_boost,
		"mage_draws": mage_draws,
		"shields_gained": shields_gained,
		"redraws_gained": redraws_gained,
		"knight_mist_triggered": knight_mist_triggered,
		"thief_heist_triggered": thief_heist_triggered,
		"king_curse_suit": king_curse_suit,
		"formula_summary": formula_txt,
		"breakdown_chips": breakdown_chips,
		"steps": steps,
	}


static func _apply_power_scoring(
	card: Dictionary,
	allow_echo: bool,
	cnt: int,
	chosen_suit: String,
	current_hand: Array,
	context: Dictionary,
	is_preview: bool
) -> Dictionary:
	var p_id := str(card.get("power_id", ""))
	var res := {
		"chips": 0, "flat_mult": 0.0, "x_mult": 1.0,
		"rival_drain": 0, "rival_weaken": false, "bonus_gold": 0, "extra_draw": 0, "extra_skip": false,
		"lightning": false, "surge_kept": false, "new_surge_mult": 0.0, "jester_double": false,
		"label": "",
	}
	var lang := str(context.get("lang", LialoI18n.get_language()))
	var pc := Catalog.get_power_card(p_id)
	match p_id:
		"SPEC_VAMPIRE":
			var v_drain := int(pc.get("rival_drain", 15))
			var v_chips := int(pc.get("bonus_chips", 15))
			var v_xm := float(pc.get("x_mult", 1.5))
			res["rival_drain"] = v_drain
			res["chips"] = v_chips
			if chosen_suit == "CERVEN":
				res["x_mult"] = v_xm
				res["label"] = LialoI18n.tr_text("Vampire: +%d & ×%s!", "Upír: +%d a ×%s!", lang) % [v_chips, _fmt_num(v_xm)]
			else:
				res["label"] = LialoI18n.tr_text("Vampire: -%d Rival / +%d", "Upír: -%d Soupeř / +%d", lang) % [v_drain, v_chips]
		"SPEC_STORM":
			var st_draw := int(pc.get("extra_draw", 3))
			var st_xm := float(pc.get("x_mult", 1.5))
			res["extra_draw"] = st_draw
			res["lightning"] = true
			res["surge_kept"] = true
			res["new_surge_mult"] = maxf(0.5, (st_xm - 1.0) * 2.0)
			res["label"] = LialoI18n.tr_text("Thunder: +%d Draw & ×%s Surge!", "Blesk: +%d lízání a ×%s výboj!", lang) % [st_draw, _fmt_num(st_xm)]
		"SPEC_MIRROR":
			if allow_echo:
				var echo_card: Variant = context.get("echo_card", null)
				if echo_card is Dictionary and not echo_card.is_empty():
					var dc: Dictionary = echo_card
					var d_pts := get_base_card_chips(str(dc.get("rank", "")), int(dc.get("pts", 10))) if str(dc.get("power_id", "")) == "" else int(dc.get("pts", 18))
					res["chips"] = d_pts
					if str(dc.get("rank", "")) == "7":
						res["extra_draw"] = 2
					elif str(dc.get("rank", "")) == "E":
						res["extra_skip"] = true
					if str(dc.get("power_id", "")) != "":
						var sub := _apply_power_scoring(dc, false, cnt, chosen_suit, current_hand, context, is_preview)
						res["chips"] += int(sub["chips"])
						res["flat_mult"] += float(sub["flat_mult"])
						res["x_mult"] *= float(sub["x_mult"])
						res["rival_drain"] += int(sub["rival_drain"])
						res["rival_weaken"] = bool(res["rival_weaken"]) or bool(sub.get("rival_weaken", false))
						res["bonus_gold"] += int(sub["bonus_gold"])
						res["extra_draw"] += int(sub["extra_draw"])
						res["extra_skip"] = bool(res["extra_skip"]) or bool(sub["extra_skip"])
						res["surge_kept"] = bool(res["surge_kept"]) or bool(sub["surge_kept"])
						res["new_surge_mult"] += float(sub["new_surge_mult"])
						res["jester_double"] = bool(res["jester_double"]) or bool(sub["jester_double"])
						res["lightning"] = res["lightning"] or bool(sub["lightning"])
					res["label"] = LialoI18n.tr_text("Mirror Echo: +%d (%s)", "Zrcadlo: +%d (%s)", lang) % [res["chips"], str(dc.get("rname", "Card"))]
				else:
					res["chips"] = 18
					res["label"] = LialoI18n.tr_text("Mirror: +18 Chips", "Zrcadlo: +18 bodů", lang)
		"SPEC_ALCHEMIST":
			res["lightning"] = true
			res["label"] = LialoI18n.tr_text("⚗ Alchemist: +1 Phial & Promote!", "⚗ Alchymista: +1 Baňka!", lang)
		"SPEC_ORACLE":
			res["extra_draw"] = 0
			var o_bonus := int(pc.get("threat_bonus_pts", 10))
			if bool(context.get("rival_has_threat", false)):
				res["chips"] = o_bonus
				res["label"] = LialoI18n.tr_text("Seer's Eye: Reveal, +1 & +%d Foresight!", "Věštec: Odhalení, +1 a +%d Předvídavost!", lang) % o_bonus
			else:
				res["label"] = LialoI18n.tr_text("Seer's Eye: Reveal & +1 Card!", "Věštec: Odhalení & +1!", lang)
		"SPEC_PHOENIX":
			var ph_chips := int(pc.get("bonus_chips", 30))
			res["chips"] = ph_chips
			res["lightning"] = true
			res["label"] = LialoI18n.tr_text("Ash Phoenix: +%d Burn & Clear", "Fénix: +%d a Čistka", lang) % ph_chips
		"SPEC_MIDAS":
			var m_gold := int(pc.get("bonus_gold", 10))
			var m_chips := int(pc.get("bonus_chips", 20))
			var m_bells_extra := int(pc.get("bells_gold_bonus", 6))
			if cnt >= 2 or chosen_suit == "GULA":
				m_gold += m_bells_extra
				res["label"] = LialoI18n.tr_text("Midas Touch: +%d & +%dg (Synergy)!", "Midas: +%d b. & +%dg (Synergie)!", lang) % [m_chips, m_gold]
			else:
				res["label"] = LialoI18n.tr_text("Midas Touch: +%d & +%dg!", "Midas: +%d b. & +%dg!", lang) % [m_chips, m_gold]
			res["bonus_gold"] = m_gold
			res["chips"] = m_chips
		"SPEC_CHRONOS":
			res["lightning"] = true
			res["label"] = LialoI18n.tr_text("Chronos Glass: Extra Turn!", "Chronos: Tah navíc!", lang)
		"SPEC_JESTER":
			res["jester_double"] = true
			res["lightning"] = true
			res["label"] = LialoI18n.tr_text("Tavern Jester: Relics 2×!", "Šašek: Relikvie 2×!", lang)
		"SPEC_HEX":
			var hx_drain := int(pc.get("rival_drain", 12))
			var hx_chips := int(pc.get("bonus_chips", 12))
			res["rival_drain"] = hx_drain
			res["chips"] = hx_chips
			res["rival_weaken"] = bool(pc.get("rival_weaken", true))
			res["label"] = LialoI18n.tr_text("Shadow Hex: -%d Rival & -30%% Next!", "Stínový hex: -%d & -30 %% tah!", lang) % hx_drain
		"SPEC_MAGNET":
			res["label"] = LialoI18n.tr_text("Rune Magnet: Pull Match Duo!", "Magnet: Přitáhni pár!", lang)
		"SPEC_SHIELD":
			res["label"] = LialoI18n.tr_text("Iron Bastion: +2 Shields!", "Železná bašta: +2 Štíty!", lang)
		"SPEC_GAMBLER":
			var d_mult := float(pc.get("x_mult_combo", 2.5)) if cnt >= 2 else float(pc.get("x_mult", 1.75))
			var roll_override := float(context.get("gambler_roll", 0.0))
			if roll_override > 0.0:
				d_mult = roll_override
			res["x_mult"] = d_mult
			res["lightning"] = true
			res["label"] = LialoI18n.tr_text("Loaded Dice: ×%s!", "Kostky: ×%s!", lang) % _fmt_num(d_mult)
		"SPEC_PLAGUE":
			var pl_drain := int(pc.get("rival_drain", 15))
			res["rival_drain"] = pl_drain
			res["label"] = LialoI18n.tr_text("❄ Frost Blight: Stun & -%d", "❄ Mráz: Omráčení & -%d", lang) % pl_drain
		"SPEC_CROWN":
			var courts := 0
			for hc in current_hand:
				if str(hc.get("rank", "")) in COURT_RANKS:
					courts += 1
			var bonus_c := courts * int(pc.get("per_court_chips", 20))
			res["chips"] = bonus_c
			res["label"] = LialoI18n.tr_text("Royal Decree: +%d (%d Courts)", "Královský dekret: +%d (%d figur)", lang) % [bonus_c, courts]
		"SPEC_ERA_RA":
			var ra_chips := int(pc.get("bonus_chips", 35))
			var ra_xm := float(pc.get("x_mult", 1.40))
			res["chips"] = ra_chips
			res["x_mult"] = ra_xm
			res["lightning"] = true
			res["label"] = LialoI18n.tr_text("☀ Eye of Ra: +%d & ×%s!", "☀ Oko Ra: +%d & ×%s!", lang) % [ra_chips, _fmt_num(ra_xm)]
		"SPEC_ERA_AQUILA":
			var aq_chips := int(pc.get("bonus_chips", 28))
			var aq_xm := float(pc.get("x_mult", 1.35))
			res["chips"] = aq_chips
			res["x_mult"] = aq_xm
			res["lightning"] = true
			res["label"] = LialoI18n.tr_text("⚜ Aquila: +%d & ×%s!", "⚜ Orel legie: +%d & ×%s!", lang) % [aq_chips, _fmt_num(aq_xm)]
		"SPEC_ERA_GOLEM":
			var go_chips := int(pc.get("bonus_chips", 24))
			var go_drain := int(pc.get("rival_drain", 24))
			res["chips"] = go_chips
			res["rival_drain"] = go_drain
			res["lightning"] = true
			res["label"] = LialoI18n.tr_text("◆ Golem: +%d / -%d & Stun!", "◆ Pražský Golem: +%d / -%d!", lang) % [go_chips, go_drain]
		"SPEC_ERA_KRAKEN":
			var kr_drain := int(pc.get("rival_drain", 15))
			var kr_xm := float(pc.get("x_mult", 1.50))
			var kr_draw := int(pc.get("extra_draw", 4))
			res["rival_drain"] = kr_drain
			res["extra_draw"] = kr_draw
			res["x_mult"] = kr_xm
			res["lightning"] = true
			res["label"] = LialoI18n.tr_text("⚓ Kraken: +%d Draw & ×%s!", "⚓ Kraken: +%d lízání & ×%s!", lang) % [kr_draw, _fmt_num(kr_xm)]
		"SPEC_ERA_TOMMY":
			var tm_chips := int(pc.get("bonus_chips", 30))
			var tm_gold := int(pc.get("bonus_gold", 18))
			res["chips"] = tm_chips
			res["bonus_gold"] = tm_gold
			res["lightning"] = true
			res["label"] = LialoI18n.tr_text("♛ Overdrive: +%d, +%dg & Turn!", "♛ Syndikát: +%d, +%dg & Tah!", lang) % [tm_chips, tm_gold]
		"SPEC_ERA_RUNE":
			var rn_chips := int(pc.get("bonus_chips", 28))
			var rn_xm := float(pc.get("x_mult", 1.45))
			var rn_draw := int(pc.get("extra_draw", 2))
			res["chips"] = rn_chips
			res["x_mult"] = rn_xm
			res["extra_draw"] = rn_draw
			res["lightning"] = true
			res["label"] = LialoI18n.tr_text("ᛟ Runic Longship: +%d, ×%s & +%d Draw!", "ᛟ Runový drakkar: +%d, ×%s & +%d lízání!", lang) % [rn_chips, _fmt_num(rn_xm), rn_draw]
		"SPEC_ERA_IVORY":
			var iv_chips := int(pc.get("bonus_chips", 26))
			var iv_xm := float(pc.get("x_mult", 1.35))
			res["chips"] = iv_chips
			res["x_mult"] = iv_xm if cnt >= 2 else 1.0
			res["lightning"] = (cnt >= 2)
			res["label"] = LialoI18n.tr_text("✦ Ivory Totem: +%d & +2 Shields!", "✦ Slonovinový totem: +%d & +2 Štíty!", lang) % [iv_chips]
	return res
