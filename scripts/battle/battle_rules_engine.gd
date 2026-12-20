extends RefCounted
class_name BattleRulesEngine
## Pure, deterministic combat rules, tactical AI, Boss Intent & Phase-2 mechanics,
## Class Resonance, Blacksmith Infusions, and Mid-Battle Snapshot persistence.

const Catalog = preload("res://scripts/lialo_catalog.gd")
const SaveStore = preload("res://scripts/core/save_store.gd")

const MID_BATTLE_SAVE_PATH := "user://lialo_mid_battle.json"

const CLASS_META := {
	"MAGE": {
		"sym": "✦", "name": "Mage", "name_cs": "Mág",
		"col": Color(0.68, 0.42, 1.0),
		"desc": "Double-charges all Mage cards + 1.25× strike",
		"desc_cs": "2× nabití všech Mágových karet + ×1.25 úder",
	},
	"KNIGHT": {
		"sym": "⚔", "name": "Knight", "name_cs": "Rytíř",
		"col": Color(0.45, 0.86, 1.0),
		"desc": "+1 Shield & stronger reflect barrier",
		"desc_cs": "+1 Štít a silnější odraz útoků",
	},
	"THIEF": {
		"sym": "☽", "name": "Thief", "name_cs": "Zloděj",
		"col": Color(0.28, 0.94, 0.62),
		"desc": "Steals +12 pts from rival & reveals 1 hidden card",
		"desc_cs": "Ukradne soupeři +12 b. a odhalí jeho kartu",
	},
	"MERCHANT": {
		"sym": "◈", "name": "Merchant", "name_cs": "Kupec",
		"col": Color(1.0, 0.84, 0.24),
		"desc": "+15 Gold & 20% off next Tavern Shop",
		"desc_cs": "+15 Zlaťáků a 20% sleva v dalším obchodě",
	},
}

const INFUSIONS := {
	"INF_EMBER": {
		"id": "INF_EMBER",
		"sym": "🔥",
		"name": "Ember Seal",
		"name_cs": "Ohnivá pečeť",
		"short": "+10 PTS",
		"short_cs": "+10 B.",
		"col": Color(1.0, 0.48, 0.20),
		"bonus_pts": 10,
		"desc": "+10 base score whenever this card is played.",
		"desc_cs": "+10 základních bodů pokaždé, když kartu zahraješ.",
	},
	"INF_SWIFT": {
		"id": "INF_SWIFT",
		"sym": "🪶",
		"name": "Swift Quill",
		"name_cs": "Rychlé brko",
		"short": "+1 DRAW",
		"short_cs": "+1 KARTA",
		"col": Color(0.42, 0.88, 1.0),
		"draw_bonus": 1,
		"desc": "Draw +1 extra card after playing this card.",
		"desc_cs": "Po zahrání této karty si rovnou lízneš +1 kartu.",
	},
	"INF_GILDED": {
		"id": "INF_GILDED",
		"sym": "🪙",
		"name": "Gilded Rim",
		"name_cs": "Zlatý okraj",
		"short": "+6g",
		"short_cs": "+6g",
		"col": Color(1.0, 0.84, 0.24),
		"gold_bonus": 6,
		"desc": "Earn +6 Florins whenever this card scores.",
		"desc_cs": "Pokaždé při zahrání vynese +6 Zlaťáků navíc.",
	},
	"INF_ECHO": {
		"id": "INF_ECHO",
		"sym": "♊",
		"name": "Echo Rune",
		"name_cs": "Runa ozvěny",
		"short": "+0.35×",
		"short_cs": "+0.35×",
		"col": Color(0.76, 0.48, 1.0),
		"mult_bonus": 0.35,
		"desc": "Adds +0.35× combo multiplier to any hand with this card.",
		"desc_cs": "Přidá +0.35× k násobiči komba při každém zahrání.",
	},
	"INF_WARD": {
		"id": "INF_WARD",
		"sym": "🛡",
		"name": "Iron Ward",
		"name_cs": "Železná ochrana",
		"short": "+1 SHD",
		"short_cs": "+1 ŠTÍT",
		"col": Color(0.55, 0.90, 0.96),
		"shield_bonus": 1,
		"desc": "Grants +1 Shield when played inside a Combo (2+ cards).",
		"desc_cs": "Udělí +1 Štít, pokud tuto kartu zahraješ v kombu (2+ karty).",
	},
}

const INFUSION_ORDER := ["INF_EMBER", "INF_SWIFT", "INF_GILDED", "INF_ECHO", "INF_WARD"]

const AI_STRATEGY_PROFILES := {
	"learner": {
		"id": "learner",
		"combo_eagerness": 0.25,
		"attack_weight": 0.65,
		"hold_queen_bonus": 2.0,
		"hold_counter_bonus": 2.0,
		"rule_weight": 0.60,
		"variance": 4.0,
		"mistake_chance": 0.22,
	},
	"aggressive": {
		"id": "aggressive",
		"combo_eagerness": 0.85,
		"attack_weight": 1.45,
		"hold_queen_bonus": 0.0,
		"hold_counter_bonus": 0.0,
		"rule_weight": 0.90,
		"variance": 2.0,
		"mistake_chance": 0.05,
	},
	"defensive": {
		"id": "defensive",
		"combo_eagerness": 0.60,
		"attack_weight": 0.85,
		"hold_queen_bonus": 14.0,
		"hold_counter_bonus": 14.0,
		"rule_weight": 1.00,
		"variance": 1.5,
		"mistake_chance": 0.04,
	},
	"strategic": {
		"id": "strategic",
		"combo_eagerness": 0.95,
		"attack_weight": 1.15,
		"hold_queen_bonus": 8.0,
		"hold_counter_bonus": 6.0,
		"rule_weight": 1.40,
		"variance": 1.0,
		"mistake_chance": 0.02,
	},
	"unpredictable": {
		"id": "unpredictable",
		"combo_eagerness": 0.68,
		"attack_weight": 1.05,
		"hold_queen_bonus": 3.0,
		"hold_counter_bonus": 2.0,
		"rule_weight": 1.05,
		"variance": 9.0,
		"mistake_chance": 0.08,
	},
	"boss": {
		"id": "boss",
		"combo_eagerness": 0.95,
		"attack_weight": 1.35,
		"hold_queen_bonus": 10.0,
		"hold_counter_bonus": 8.0,
		"rule_weight": 1.50,
		"variance": 0.5,
		"mistake_chance": 0.0,
	},
}


static func get_class_meta(ed_id: String, lang: String = "en") -> Dictionary:
	var norm := Catalog.normalize_card_class(ed_id)
	var d: Dictionary = (CLASS_META.get(norm, {}) as Dictionary).duplicate()
	if not d.is_empty():
		d["name"] = LialoI18n.tr_field(d, "name", "name_cs", lang)
		d["desc"] = LialoI18n.tr_field(d, "desc", "desc_cs", lang)
	return d


static func get_infusion(inf_id: String, lang: String = "en") -> Dictionary:
	if inf_id == "" or not INFUSIONS.has(inf_id):
		return {}
	var d: Dictionary = (INFUSIONS[inf_id] as Dictionary).duplicate()
	d["name"] = LialoI18n.tr_field(d, "name", "name_cs", lang)
	d["short"] = LialoI18n.tr_field(d, "short", "short_cs", lang)
	d["desc"] = LialoI18n.tr_field(d, "desc", "desc_cs", lang)
	return d


static func _suit_name(suit_id: String, lang: String) -> String:
	match suit_id:
		"CERVEN": return LialoI18n.tr_text("Hearts", "Srdce", lang)
		"ZELEN": return LialoI18n.tr_text("Leaves", "Zelené", lang)
		"ZALUD": return LialoI18n.tr_text("Acorns", "Žaludy", lang)
		"GULA": return LialoI18n.tr_text("Bells", "Kule", lang)
	return suit_id


# ============================================================================
# #2 PLAYABILITY REASON TOOLTIP
# ============================================================================
static func get_unplayable_reason(card: Dictionary, ctx: Dictionary, lang: String = "en") -> String:
	var discard_pile: Array = ctx.get("discard_pile", [])
	if discard_pile.is_empty():
		return ""
	var pending_draw := int(ctx.get("pending_draw", 0))
	var pending_skip := bool(ctx.get("pending_skip", false))
	var active_suit := str(ctx.get("active_suit_id", "CERVEN"))
	var sealed_turns := int(ctx.get("sealed_suit_turns", 0))
	var sealed_id := str(ctx.get("sealed_suit_id", ""))
	var rank := str(card.get("rank", ""))
	var suit := str(card.get("suit", ""))
	var p_id := str(card.get("power_id", ""))

	if sealed_turns > 0 and sealed_id != "" and suit == sealed_id and rank != "H" and not bool(card.get("wild", false)):
		return LialoI18n.tr_text("%s sealed by Boss!", "Barva %s je zapečetěna bossem!", lang) % _suit_name(sealed_id, lang)
	if pending_draw > 0 and rank != "7" and p_id != "SPEC_PHOENIX":
		return LialoI18n.tr_text("Active Seven (+%d)! Counter with 7 or Phoenix.", "Aktivní Sedma (+%d)! Přebij 7 nebo Fénixem.", lang) % pending_draw
	if pending_skip and rank != "E" and p_id != "SPEC_CHRONOS":
		return LialoI18n.tr_text("Active Ace Stun! Counter with Ace or Chronos.", "Aktivní Stopka Esa! Přebij Esem nebo Chronosem.", lang)
	var top: Dictionary = discard_pile.back()
	var top_rank := str(top.get("rank", ""))
	return LialoI18n.tr_text("Needs %s suit, rank %s, or Queen.", "Vyžaduje barvu %s, hodnotu %s nebo Svrška.", lang) % [_suit_name(active_suit, lang), top_rank]


# ============================================================================
# #10 SMART COMBO PARTNER DISCOVERY
# ============================================================================
static func find_combo_partners(hand: Array, focus_idx: int) -> Array[int]:
	var partners: Array[int] = []
	if focus_idx < 0 or focus_idx >= hand.size():
		return partners
	var base_card: Dictionary = hand[focus_idx]
	if str(base_card.get("power_id", "")) != "":
		return partners
	var base_rank := str(base_card.get("rank", ""))
	if base_rank == "":
		return partners
	for i in range(hand.size()):
		if i == focus_idx:
			continue
		var c: Dictionary = hand[i]
		if str(c.get("power_id", "")) == "" and str(c.get("rank", "")) == base_rank:
			partners.append(i)
	return partners


# ============================================================================
# #24 CLASS RESONANCE SYNERGY ENGINE
# ============================================================================
static func evaluate_class_resonance(chosen_cards: Array, prev_class: String, lang: String = "en") -> Dictionary:
	var counts: Dictionary = {}
	var play_classes: Array[String] = []
	for c in chosen_cards:
		var cls := Catalog.normalize_card_class(str(c.get("edition", "NORMAL")))
		if cls != "NORMAL" and cls != "":
			counts[cls] = int(counts.get(cls, 0)) + 1
			if not (cls in play_classes):
				play_classes.append(cls)

	var triggered_cls := ""
	for cls_k in ["MAGE", "KNIGHT", "THIEF", "MERCHANT"]:
		if int(counts.get(cls_k, 0)) >= 2:
			triggered_cls = cls_k
			break
	if triggered_cls == "" and prev_class != "" and prev_class != "NORMAL" and (prev_class in play_classes):
		triggered_cls = prev_class

	var next_prev: String = str(play_classes.back()) if not play_classes.is_empty() else prev_class
	if triggered_cls == "":
		return {
			"triggered": false,
			"class_id": "",
			"next_prev_class": next_prev,
			"bonus_mult": 1.0,
			"bonus_pts": 0,
			"extra_shields": 0,
			"steal_pts": 0,
			"peek_rival": 0,
			"bonus_gold": 0,
			"shop_discount_pct": 0,
			"mage_double_charge": false,
			"label": "",
			"color": Color.WHITE,
		}

	var meta := get_class_meta(triggered_cls, lang)
	var col: Color = meta.get("col", Color.GOLD)
	var out := {
		"triggered": true,
		"class_id": triggered_cls,
		"next_prev_class": triggered_cls,
		"bonus_mult": 1.0,
		"bonus_pts": 8,
		"extra_shields": 0,
		"steal_pts": 0,
		"peek_rival": 0,
		"bonus_gold": 0,
		"shop_discount_pct": 0,
		"mage_double_charge": false,
		"label": "",
		"color": col,
	}
	match triggered_cls:
		"MAGE":
			out["bonus_mult"] = 1.25
			out["mage_double_charge"] = true
			out["label"] = LialoI18n.tr_text("✦ MAGE RESONANCE (+2× Charge, ×1.25)!", "✦ REZONANCE MÁGA (+2× nabití, ×1.25)!", lang)
		"KNIGHT":
			out["extra_shields"] = 1
			out["bonus_pts"] = 12
			out["label"] = LialoI18n.tr_text("⚔ KNIGHT RESONANCE (+1 Shield, +12 pts)!", "⚔ REZONANCE RYTÍŘE (+1 Štít, +12 b.)!", lang)
		"THIEF":
			out["steal_pts"] = 12
			out["peek_rival"] = 1
			out["label"] = LialoI18n.tr_text("☽ THIEF RESONANCE (Steal 12 pts + Reveal)!", "☽ REZONANCE ZLODĚJE (Krádež 12 b. + Odhalení)!", lang)
		"MERCHANT":
			out["bonus_gold"] = 15
			out["shop_discount_pct"] = 20
			out["label"] = LialoI18n.tr_text("◈ MERCHANT RESONANCE (+15g, 20% Shop Off)!", "◈ REZONANCE KUPCE (+15g, 20% sleva)!", lang)
	return out


# ============================================================================
# #28 CARD INFUSIONS / BLACKSMITH RUNES
# ============================================================================
static func apply_infusion_play_effects(cards: Array, _lang: String = "en") -> Dictionary:
	var total_pts := 0
	var extra_draws := 0
	var bonus_gold := 0
	var mult_add := 0.0
	var bonus_shields := 0
	var triggered_names: Array[String] = []
	var is_combo := cards.size() >= 2
	for c in cards:
		var inf_id := str(c.get("infusion", ""))
		if inf_id == "" or not INFUSIONS.has(inf_id):
			continue
		var inf: Dictionary = INFUSIONS[inf_id]
		total_pts += int(inf.get("bonus_pts", 0))
		extra_draws += int(inf.get("draw_bonus", 0))
		bonus_gold += int(inf.get("gold_bonus", 0))
		mult_add += float(inf.get("mult_bonus", 0.0))
		if is_combo:
			bonus_shields += int(inf.get("shield_bonus", 0))
		var nm := str(inf.get("sym", "◆")) + " " + LialoI18n.tr_field(inf, "short", "short_cs", _lang)
		if not (nm in triggered_names):
			triggered_names.append(nm)
	return {
		"bonus_pts": total_pts,
		"extra_draws": extra_draws,
		"bonus_gold": bonus_gold,
		"mult_add": mult_add,
		"bonus_shields": bonus_shields,
		"labels": triggered_names,
	}


# ============================================================================
# #17 BOSS INTENT & #26 PHASE-2 TABLE MECHANICS
# ============================================================================
static func get_phase2_table_rule(era_id: String, lang: String = "en") -> Dictionary:
	match era_id:
		"pravek_ua":
			return {
				"id": "P2_BONE_TALLY",
				"title": LialoI18n.tr_text("Carved Bone Tally", "Vrubovaná kost", lang),
				"desc": LialoI18n.tr_text("Phase II: Every 2+ card combo carves +12 bonus pts; lone plays below 10 pts chill for -2 pts.", "Fáze II: Každé kombo 2+ karet vyryje +12 b.; osamělý tah pod 10 b. ztratí -2 b.", lang),
				"counter": LialoI18n.tr_text("Pair matching ranks into 2+ combos or play 10+/Court cards.", "Spojuj stejné hodnoty do komb 2+ nebo hraj 10+/figury.", lang),
			}
		"antika":
			return {
				"id": "P2_SANDSTORM",
				"title": LialoI18n.tr_text("Sandstorm Veil", "Závoj písečné bouře", lang),
				"desc": LialoI18n.tr_text("Veils 1 card in mist each turn until a Heart clears it.", "Každý tah zahalí 1 kartu do mlhy, dokud ji nerozeženeš Srdcem.", lang),
				"counter": LialoI18n.tr_text("Play Hearts (♥) or Wild Queens.", "Zahraj Srdce (♥) nebo Svrška.", lang),
			}
		"rim":
			return {
				"id": "P2_SENATE_TAX",
				"title": LialoI18n.tr_text("Senate Solo Tax", "Senátní daň samotáře", lang),
				"desc": LialoI18n.tr_text("Solo cards lose -25% score; Combos (2+) ignore taxes!", "Samostatná karta dává -25 % bodů; Komba (2+) daň neplatí!", lang),
				"counter": LialoI18n.tr_text("Right-click to pair 2+ cards into Combos.", "Pravým klikem spoj 2+ karty do komba.", lang),
			}
		"stredovek":
			return {
				"id": "P2_ROYAL_DECREE",
				"title": LialoI18n.tr_text("Royal Chivalry Decree", "Královský rytířský řád", lang),
				"desc": LialoI18n.tr_text("Boss shields 25% of single strikes; Court/Combos hit +10.", "Boss tlumí 25 % sólo ran; Komba a Královské karty dají +10 b.", lang),
				"counter": LialoI18n.tr_text("Strike with Court cards (D/H/K/E) or Combos.", "Útoč figurami (D/H/K/E) nebo komby.", lang),
			}
		"objavy":
			return {
				"id": "P2_SHIFTING_GALE",
				"title": LialoI18n.tr_text("Trade Wind Surge", "Pasátový příliv", lang),
				"desc": LialoI18n.tr_text("Favorable wind suit rotates each turn (+35% pts!).", "Každý tah se mění příznivý vítr barvy (+35 % bodů!).", lang),
				"counter": LialoI18n.tr_text("Match the highlighted wind suit.", "Sleduj zvýrazněnou barvu větru.", lang),
			}
		_:
			return {
				"id": "P2_SYNDICATE_RAKE",
				"title": LialoI18n.tr_text("Syndicate Suit Freeze", "Mafiánský zákaz barvy", lang),
				"desc": LialoI18n.tr_text("Playing a non-combo card seals that suit next turn for rival/player tension.", "Sólo karta zapečetí svou barvu pro příští výpad.", lang),
				"counter": LialoI18n.tr_text("Use Queens, Power Cards, or Combos.", "Používej Svršky, Mocné karty nebo komba.", lang),
			}


static func get_boss_intent(ctx: Dictionary, lang: String = "en") -> Dictionary:
	var is_boss := bool(ctx.get("is_boss", false))
	var era_id := str(ctx.get("era_id", "stredovek"))
	var boss_mod := str(ctx.get("boss_mod", ""))
	var p2_done := bool(ctx.get("boss_phase2_triggered", false))
	var ai_hp := int(ctx.get("ai_hp", 100))
	var ai_max := maxi(1, int(ctx.get("ai_max_hp", 100)))
	var p2_thresh := int(ceil(float(ai_max) * 0.5))
	var p2_hp_left := maxi(0, ai_hp - p2_thresh)
	var ai_hand: Array = ctx.get("ai_hand", [])
	var can_counter_7 := false
	var has_ace := false
	for ac in ai_hand:
		if str(ac.get("rank", "")) == "7":
			can_counter_7 = true
		elif str(ac.get("rank", "")) == "E":
			has_ace = true

	var threat_txt := ""
	if can_counter_7:
		threat_txt = LialoI18n.tr_text("Holding Seven (+2 Draw danger)!", "V ruce má Sedmu (+2 lízání)!", lang)
	elif has_ace:
		threat_txt = LialoI18n.tr_text("Threatens Ace Stun!", "Chystá Stopku Esa!", lang)
	elif is_boss:
		var p2 := get_phase2_table_rule(era_id, lang)
		if p2_done:
			threat_txt = str(p2.get("desc", ""))
		else:
			threat_txt = LialoI18n.tr_text("Phase 2 in %d HP: %s", "Fáze 2 za %d HP: %s", lang) % [p2_hp_left, str(p2.get("title", ""))]
	else:
		threat_txt = LialoI18n.tr_text("Standard tactical play", "Standardní taktický tah", lang)

	var counter := LialoI18n.tr_text("Track active suit and keep 7/Queen ready.", "Sleduj aktivní barvu a šetři si 7/Svrška.", lang)
	if boss_mod == "CURSE_SUIT_ZALUD":
		counter = LialoI18n.tr_text("Avoid solo Acorn plays — pair Combos.", "Nepočítej s čistým Křížem/Žaludem — spojuj komba.", lang)
	elif is_boss and p2_done:
		counter = str(get_phase2_table_rule(era_id, lang).get("counter", counter))

	return {
		"icon": "♛" if is_boss else "⚔",
		"title": LialoI18n.tr_text("BOSS INTENT", "ÚMYSL BOSSE", lang) if is_boss else LialoI18n.tr_text("RIVAL INTENT", "ÚMYSL SOUPEŘE", lang),
		"desc": threat_txt,
		"counter_tip": counter,
		"phase2_active": p2_done,
		"phase2_hp_left": p2_hp_left,
		"accent": Color(1.0, 0.42, 0.28) if p2_done else (Color(1.0, 0.80, 0.30) if is_boss else Color(0.68, 0.84, 1.0)),
	}


static func apply_phase2_turn_rule(era_id: String, chosen_cards: Array, hand: Array) -> Dictionary:
	var pts_mult := 1.0
	var pts_flat := 0
	var mist_idx := -1
	var clear_mist := false
	var seal_suit := ""
	var wind_suit := ""
	var is_combo := chosen_cards.size() >= 2

	match era_id:
		"pravek_ua":
			if is_combo:
				pts_flat += 12
			elif chosen_cards.size() == 1 and int(chosen_cards[0].get("pts", 10)) < 10:
				pts_flat -= 2
		"antika":
			var has_heart := false
			for c in chosen_cards:
				if str(c.get("suit", "")) == "CERVEN" or str(c.get("rank", "")) == "H":
					has_heart = true
			if has_heart:
				clear_mist = true
			elif hand.size() > 1:
				mist_idx = hand.size() - 1
		"rim":
			if not is_combo:
				pts_mult = 0.75
		"stredovek":
			if is_combo:
				pts_flat += 10
			else:
				pts_mult = 0.75
		"objavy":
			var wind_suits := ["CERVEN", "ZELEN", "GULA", "ZALUD"]
			wind_suit = wind_suits[randi() % wind_suits.size()]
			for c in chosen_cards:
				if str(c.get("suit", "")) == wind_suit:
					pts_mult = 1.35
					break
		"prohibicia":
			if not is_combo and chosen_cards.size() == 1:
				seal_suit = str(chosen_cards[0].get("suit", ""))
	return {
		"pts_mult": pts_mult,
		"pts_flat": pts_flat,
		"mist_idx": mist_idx,
		"clear_mist": clear_mist,
		"seal_suit": seal_suit,
		"next_wind_suit": wind_suit,
	}


# ============================================================================
# #25 PERSONALITY TACTICAL AI ENGINE (PHASE 2: MULTI-CARD COMBOS & SMART SUIT)
# ============================================================================
static func get_ai_strategy_profile(strategy_id: String) -> Dictionary:
	var key := strategy_id.strip_edges().to_lower()
	if AI_STRATEGY_PROFILES.has(key):
		return (AI_STRATEGY_PROFILES[key] as Dictionary).duplicate()
	return (AI_STRATEGY_PROFILES["strategic"] as Dictionary).duplicate()


static func _infer_ai_strategy(ctx: Dictionary) -> String:
	var explicit := str(ctx.get("ai_strategy", "")).strip_edges().to_lower()
	if AI_STRATEGY_PROFILES.has(explicit):
		return explicit
	var pers := str(ctx.get("npc_personality", ""))
	if pers in ["pravek_scout", "NEARSIGHTED_SCRIBE"]:
		return "learner"
	if pers in ["pravek_spear", "SMUGGLER_RACER", "UNINVITED_TAXMAN"]:
		return "aggressive"
	if pers in ["BUREAUCRAT_FILIBUSTER", "WEALTHY_BARON"]:
		return "defensive"
	if pers in ["CLUMSY_HIGHROLLER"]:
		return "unpredictable"
	if pers in ["pravek_elder", "UNNAMED_SCRIBE"] or bool(ctx.get("is_boss", false)):
		return "boss"
	return "strategic"


static func choose_ai_queen_suit(remaining_hand: Array, ctx: Dictionary) -> String:
	var suits := ["CERVEN", "ZELEN", "GULA", "ZALUD"]
	var sealed := str(ctx.get("sealed_suit_id", ""))
	var rule := str(ctx.get("encounter_rule", ""))
	var round_num := int(ctx.get("round_num", 1))
	var active_suit := str(ctx.get("active_suit", ""))
	var scores := {"CERVEN": 0.0, "ZELEN": 0.0, "GULA": 0.0, "ZALUD": 0.0}
	for c in remaining_hand:
		var s := str(c.get("suit", "CERVEN"))
		if scores.has(s):
			scores[s] = float(scores[s]) + 1.0
	for s in suits:
		if sealed != "" and s == sealed:
			scores[s] = -999.0
			continue
		if rule == "NILE_FLOOD_CYCLE":
			if round_num % 2 == 0 and s == "GULA":
				scores[s] = float(scores[s]) + 2.5
			elif round_num % 2 == 1 and s in ["CERVEN", "ZELEN"]:
				scores[s] = float(scores[s]) + 1.5
		elif rule == "PAPYRUS_AUCTION" and s == "GULA":
			scores[s] = float(scores[s]) + 2.0
		elif rule == "BOSPORUS_TOLL" and s == active_suit:
			scores[s] = float(scores[s]) - 2.5
	var best_s := "CERVEN"
	var best_v := -9999.0
	for s in suits:
		if float(scores[s]) > best_v:
			best_v = float(scores[s])
			best_s = s
	return best_s


static func _ai_jitter(rng: Variant, max_amp: float) -> float:
	if max_amp <= 0.0:
		return 0.0
	if rng is RandomNumberGenerator:
		return (rng as RandomNumberGenerator).randf_range(-max_amp, max_amp)
	return randf_range(-max_amp, max_amp)


static func choose_ai_play_plan(ai_hand: Array, ctx: Dictionary, can_play_fn: Callable) -> Dictionary:
	var strategy_id := _infer_ai_strategy(ctx)
	var profile := get_ai_strategy_profile(strategy_id)
	var diff := str(ctx.get("campaign_difficulty", "classic")).to_lower()
	var playable: Array[int] = []
	for i in range(ai_hand.size()):
		if can_play_fn.call(ai_hand[i]):
			playable.append(i)
	if playable.is_empty():
		return {
			"indices": [] as Array[int],
			"chosen_suit": "",
			"strategy_id": strategy_id,
			"is_combo": false,
			"lead_idx": -1,
		}

	var mercy := bool(ctx.get("mercy", false))
	var pending_draw := int(ctx.get("pending_draw", 0))
	var pending_skip := bool(ctx.get("pending_skip", false))
	var rng: Variant = ctx.get("rng", null)

	if mercy:
		for idx in playable:
			if not (str(ai_hand[idx].get("rank", "")) in ["7", "E"]):
				var rem_m: Array = []
				for ri in range(ai_hand.size()):
					if ri != idx:
						rem_m.append(ai_hand[ri])
				var suit_m := str(ai_hand[idx].get("suit", "CERVEN"))
				if str(ai_hand[idx].get("rank", "")) == "H" and not rem_m.is_empty():
					suit_m = choose_ai_queen_suit(rem_m, ctx)
				return {
					"indices": [idx] as Array[int],
					"chosen_suit": suit_m,
					"strategy_id": strategy_id,
					"is_combo": false,
					"lead_idx": idx,
				}

	var era_id := str(ctx.get("era_id", "stredovek"))
	var rule_id := str(ctx.get("encounter_rule", ""))
	var player_cards_cnt := int(ctx.get("player_hand_size", 4))
	var ai_score := int(ctx.get("ai_score", 0))
	var target := maxi(1, int(ctx.get("target_score", 60)))
	var can_combo := (pending_draw == 0 and not pending_skip)

	var diff_combo_mult := 1.0
	var diff_mistake_add := 0.0
	var lethal_bonus := 140.0
	if diff == "traveler":
		diff_combo_mult = 0.35
		diff_mistake_add = 0.14
		lethal_bonus = 75.0
	elif diff == "classic":
		diff_combo_mult = 0.85
		diff_mistake_add = 0.03
		lethal_bonus = 120.0
	else: # master
		diff_combo_mult = 1.05
		diff_mistake_add = -1.0 # disables random mistakes completely
		lethal_bonus = 220.0

	var combo_eagerness := clampf(float(profile.get("combo_eagerness", 0.7)) * diff_combo_mult, 0.0, 1.2)
	var atk_w := float(profile.get("attack_weight", 1.0))
	var hold_q := float(profile.get("hold_queen_bonus", 4.0))
	var hold_ctr := float(profile.get("hold_counter_bonus", 4.0))
	var rule_w := float(profile.get("rule_weight", 1.0))
	var jitter_amp := float(profile.get("variance", 2.0)) * (0.45 if diff == "master" else 1.0)
	var mistake_p := maxf(0.0, float(profile.get("mistake_chance", 0.05)) + diff_mistake_add)

	# Build candidate legal moves: single plays + legal same-rank multi-card combos (up to 3)
	var candidates: Array[Dictionary] = []
	for idx in playable:
		var lead_c: Dictionary = ai_hand[idx]
		var lead_r := str(lead_c.get("rank", ""))
		var lead_cls := Catalog.normalize_card_class(str(lead_c.get("edition", "NORMAL")))
		var is_lead_merch := (lead_cls == "MERCHANT" and str(lead_c.get("power_id", "")) == "")
		candidates.append({"indices": [idx] as Array[int], "lead_idx": idx})

		if can_combo and str(lead_c.get("power_id", "")) == "" and not is_lead_merch:
			var partners: Array[int] = []
			for j in range(ai_hand.size()):
				if j == idx:
					continue
				var jc: Dictionary = ai_hand[j]
				if str(jc.get("power_id", "")) == "" and str(jc.get("rank", "")) == lead_r:
					partners.append(j)
			if not partners.is_empty():
				var two_set: Array[int] = [idx, partners[0]]
				candidates.append({"indices": two_set, "lead_idx": idx})
				if partners.size() >= 2:
					var three_set: Array[int] = [idx, partners[0], partners[1]]
					candidates.append({"indices": three_set, "lead_idx": idx})

	# Count duplicates in hand
	var rank_counts: Dictionary = {}
	for ac in ai_hand:
		var rk := str(ac.get("rank", ""))
		rank_counts[rk] = int(rank_counts.get(rk, 0)) + 1

	var scored: Array[Dictionary] = []
	for cand in candidates:
		var idxs: Array[int] = cand["indices"]
		var lead_idx: int = int(cand["lead_idx"])
		var c: Dictionary = ai_hand[lead_idx]
		var r := str(c.get("rank", ""))
		var s := str(c.get("suit", "CERVEN"))
		var cnt := idxs.size()
		var pts := float(c.get("pts", 10))
		var est_total := pts * float(cnt) * (1.0 + 0.35 * float(cnt - 1))
		var cls := Catalog.normalize_card_class(str(c.get("edition", "NORMAL")))
		var sc := est_total

		# Lethal detection & urgent defense (public info only: hand count & score)
		if ai_score + int(round(est_total)) >= target:
			sc += lethal_bonus
		if ai_hand.size() - cnt == 0:
			sc += 95.0 if str(ctx.get("objective_type", "")) == "EMPTY_HAND_FIRST" else 42.0
		if player_cards_cnt <= 2 and (r in ["7", "E", "K"]):
			sc += 42.0 * atk_w
		elif r in ["7", "E", "K"] and player_cards_cnt >= 4:
			sc += 10.0 * atk_w

		# Combo tactical incentive (respects profile eagerness & holding counters)
		if cnt >= 2:
			var combo_bonus := (float(cnt - 1) * 26.0 + est_total * 0.25) * combo_eagerness
			if rule_id in ["TEMPEST_COMBO_CONTRACT", "SENATE_FILIBUSTER", "PHARAOH_SEAL", "CAESAR_TRIBUTE", "TESTUDO_PHALANX"]:
				combo_bonus += 22.0 * rule_w * combo_eagerness
			if r in ["7", "E"] and cnt >= 2:
				combo_bonus += 18.0 * atk_w
			sc += combo_bonus
		else:
			# Preserve Queens & key counters early for defensive/strategic profiles
			if r == "H" and ai_hand.size() >= 4 and playable.size() >= 2:
				sc -= hold_q
			if r in ["7", "E"] and player_cards_cnt >= 4 and playable.size() >= 2:
				sc -= hold_ctr * 0.65
			# Slight preference to keep a matching pair for later if not playing combo now
			if int(rank_counts.get(r, 1)) >= 2 and can_combo and combo_eagerness >= 0.7:
				sc -= 10.0

		# Era flavor tuning (using only public card properties)
		match era_id:
			"pravek_ua":
				if cnt >= 2:
					sc += 12.0 * combo_eagerness
				if r in ["7", "9", "10"]:
					sc += 8.0
			"antika":
				sc += float(int(rank_counts.get(r, 1)) - 1) * 14.0
				if cls == "MAGE":
					sc += 12.0
			"rim":
				if r in ["E", "K", "D"]:
					sc += 20.0 * atk_w
				if cls == "KNIGHT":
					sc += 10.0
			"stredovek":
				if r == "D" or cls == "KNIGHT":
					sc += 20.0
				sc += pts * 0.45
			"objavy":
				if cls == "THIEF" or r == "7" or r == "H":
					sc += 20.0
			"prohibicia":
				if cls == "MERCHANT" or r in ["10", "K", "E"]:
					sc += 20.0

		# Bosporus Toll suit-rotation awareness (public active_suit)
		if rule_id == "BOSPORUS_TOLL" and s != str(ctx.get("active_suit", "")):
			sc += 14.0 * rule_w
		sc += EncounterRulesEngine.score_ai_card_for_personality(c, ctx) * rule_w
		sc += _ai_jitter(rng, jitter_amp)

		scored.append({"indices": idxs, "lead_idx": lead_idx, "score": sc})

	scored.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a["score"]) > float(b["score"])
	)

	var chosen: Dictionary = scored[0]
	if scored.size() >= 2 and mistake_p > 0.0:
		var roll := (rng as RandomNumberGenerator).randf() if (rng is RandomNumberGenerator) else randf()
		if roll < mistake_p:
			chosen = scored[mini(1, scored.size() - 1)]

	var final_indices: Array[int] = chosen["indices"]
	var final_lead: int = int(chosen["lead_idx"])
	var chosen_suit := str(ai_hand[final_lead].get("suit", "CERVEN"))
	if str(ai_hand[final_lead].get("rank", "")) == "H":
		var rem_hand: Array = []
		for ri in range(ai_hand.size()):
			if not (ri in final_indices):
				rem_hand.append(ai_hand[ri])
		if not rem_hand.is_empty():
			chosen_suit = choose_ai_queen_suit(rem_hand, ctx)

	return {
		"indices": final_indices,
		"chosen_suit": chosen_suit,
		"strategy_id": strategy_id,
		"is_combo": final_indices.size() >= 2,
		"lead_idx": final_lead,
	}


static func choose_ai_play_idx_tactical(ai_hand: Array, ctx: Dictionary, can_play_fn: Callable) -> int:
	var plan := choose_ai_play_plan(ai_hand, ctx, can_play_fn)
	return int(plan.get("lead_idx", -1))


# ============================================================================
# #30 DETERMINISTIC RNG SEED + MID-BATTLE SNAPSHOT PERSISTENCE
# ============================================================================
static func create_seeded_rng(seed_val: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val if seed_val != 0 else int(Time.get_unix_time_from_system())
	return rng


static func serialize_battle_snapshot(state: Dictionary) -> Dictionary:
	return {
		"version": 2,
		"timestamp": int(Time.get_unix_time_from_system()),
		"seed": int(state.get("seed", 0)),
		"era_id": str(state.get("era_id", "antika")),
		"stage_idx": int(state.get("stage_idx", 0)),
		"endless_ante": int(state.get("endless_ante", 0)),
		"contract_id": str(state.get("contract_id", "")),
		"encounter_rule": str(state.get("encounter_rule", "")),
		"npc_personality": str(state.get("npc_personality", "")),
		"objective_type": str(state.get("objective_type", "SCORE_RACE")),
		"player_score": int(state.get("player_score", 0)),
		"ai_score": int(state.get("ai_score", 0)),
		"target_score": int(state.get("target_score", 55)),
		"player_hp": int(state.get("player_hp", 100)),
		"ai_hp": int(state.get("ai_hp", 100)),
		"player_shields": int(state.get("player_shields", 0)),
		"ai_shields": int(state.get("ai_shields", 0)),
		"player_knight_shield_charge": int(state.get("player_knight_shield_charge", 0)),
		"turn_count": int(state.get("turn_count", 1)),
		"current_round_num": int(state.get("current_round_num", 1)),
		"completed_rounds": int(state.get("completed_rounds", 0)),
		"combos_played": int(state.get("combos_played", 0)),
		"cards_played_total": int(state.get("cards_played_total", 0)),
		"duel_gold_delta": int(state.get("duel_gold_delta", 0)),
		"bribes_used": int(state.get("bribes_used", 0)),
		"active_suit_id": str(state.get("active_suit_id", "CERVEN")),
		"pending_draw": int(state.get("pending_draw", 0)),
		"pending_skip": bool(state.get("pending_skip", false)),
		"last_class_id": str(state.get("last_class_id", "")),
		"player_hand": (state.get("player_hand", []) as Array).duplicate(true),
		"ai_hand": (state.get("ai_hand", []) as Array).duplicate(true),
		"draw_deck": (state.get("draw_deck", []) as Array).duplicate(true),
		"discard_pile": (state.get("discard_pile", []) as Array).duplicate(true),
	}


static func save_mid_battle(snapshot: Dictionary) -> bool:
	if (DisplayServer.get_name() == "headless") or ("--script" in OS.get_cmdline_args()):
		return true
	return SaveStore.save_json_atomic(MID_BATTLE_SAVE_PATH, snapshot, MID_BATTLE_SAVE_PATH + ".bak")


static func load_mid_battle() -> Dictionary:
	var parsed: Variant = SaveStore.load_json_safe(MID_BATTLE_SAVE_PATH, MID_BATTLE_SAVE_PATH + ".bak")
	if not (parsed is Dictionary):
		return {}
	var d := parsed as Dictionary
	if not (d.has("version") and d.has("era_id")):
		return {}
	return d


static func clear_mid_battle() -> void:
	SaveStore.remove_file(MID_BATTLE_SAVE_PATH)
	SaveStore.remove_file(MID_BATTLE_SAVE_PATH + ".bak")
