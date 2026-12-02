extends CanvasLayer
class_name CampaignRewardsModal
## Handles Post-Victory Pick 1 of 3 Draft Rewards (#19), Mid-Era Field Camp / Blacksmith (#20),
## 3-Star City Bounty Evaluation (#21), and Five Seals Ascension / Endless Launcher (#27).

signal reward_claimed(profile: Dictionary)
signal camp_finished(profile: Dictionary)
signal seal_selected(level: int)
signal endless_requested()

const Catalog = preload("res://scripts/lialo_catalog.gd")

var _font_disp: Font
var _font_body: Font
var _title_lbl: Label
var _sub_lbl: Label
var _cards_hb: HBoxContainer
var _footer_hb: HBoxContainer
var _profile: Dictionary = {}
var _era_id: String = ""
var _stage_idx: int = 0
var _lang: String = "cs"


func _init() -> void:
	layer = 64
	visible = false
	_font_disp = load("res://assets/fonts/LialoDisplay.ttf") if ResourceLoader.exists("res://assets/fonts/LialoDisplay.ttf") else ThemeDB.fallback_font
	_font_body = load("res://assets/fonts/LialoBody.ttf") if ResourceLoader.exists("res://assets/fonts/LialoBody.ttf") else ThemeDB.fallback_font

	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.03, 0.022, 0.018, 0.84)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(bg)

	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(cc)

	var pan := PanelContainer.new()
	pan.custom_minimum_size = Vector2(880, 440)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.085, 0.066, 0.048, 0.98)
	sb.border_color = Color(0.94, 0.74, 0.28, 0.98)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(14)
	sb.set_content_margin_all(22)
	pan.add_theme_stylebox_override("panel", sb)
	cc.add_child(pan)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	pan.add_child(vb)

	_title_lbl = Label.new()
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_override("font", _font_disp)
	_title_lbl.add_theme_font_size_override("font_size", 26)
	_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.44))
	vb.add_child(_title_lbl)

	_sub_lbl = Label.new()
	_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub_lbl.add_theme_font_override("font", _font_body)
	_sub_lbl.add_theme_font_size_override("font_size", 14)
	_sub_lbl.add_theme_color_override("font_color", Color(0.86, 0.80, 0.68))
	vb.add_child(_sub_lbl)

	_cards_hb = HBoxContainer.new()
	_cards_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	_cards_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_cards_hb.add_theme_constant_override("separation", 16)
	vb.add_child(_cards_hb)

	_footer_hb = HBoxContainer.new()
	_footer_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	_footer_hb.add_theme_constant_override("separation", 14)
	vb.add_child(_footer_hb)


static func evaluate_city_bounties(details: Dictionary) -> Array[bool]:
	var hp := int(details.get("player_hp", 100))
	var max_hp := maxi(1, int(details.get("player_max_hp", 100)))
	var max_combo := int(details.get("max_combo", 1))
	var bankai := bool(details.get("bankai_triggered", false))
	var star_1 := true # Victory
	var star_2 := (hp >= int(round(float(max_hp) * 0.80)))
	var star_3 := (max_combo >= 3) or bankai
	return [star_1, star_2, star_3]


func _clear_cards() -> void:
	for ch in _cards_hb.get_children():
		ch.queue_free()
	for ch in _footer_hb.get_children():
		ch.queue_free()


func _add_choice_card(icon_txt: String, title_txt: String, desc_txt: String, col: Color, on_pick: Callable) -> void:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(256, 250)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.12, 0.095, 0.072, 0.98)
	sb.border_color = col
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(12)
	sb.set_content_margin_all(14)
	btn.add_theme_stylebox_override("normal", sb)
	var hsb := sb.duplicate() as StyleBoxFlat
	hsb.bg_color = Color(0.19, 0.145, 0.10, 1.0)
	hsb.border_color = Color(1.0, 0.92, 0.56)
	btn.add_theme_stylebox_override("hover", hsb)

	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.add_theme_constant_override("separation", 10)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(vb)

	var ic := Label.new()
	ic.text = icon_txt
	ic.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ic.add_theme_font_size_override("font_size", 42)
	ic.add_theme_color_override("font_color", col)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(ic)

	var tl := Label.new()
	tl.text = title_txt
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tl.add_theme_font_override("font", _font_disp)
	tl.add_theme_font_size_override("font_size", 16)
	tl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.62))
	tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(tl)

	var dl := Label.new()
	dl.text = desc_txt
	dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dl.add_theme_font_override("font", _font_body)
	dl.add_theme_font_size_override("font_size", 13)
	dl.add_theme_color_override("font_color", Color(0.86, 0.82, 0.74))
	dl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(dl)

	btn.pressed.connect(on_pick)
	_cards_hb.add_child(btn)


func _make_footer_btn(txt: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(200, 40)
	b.add_theme_font_override("font", _font_disp)
	b.add_theme_font_size_override("font_size", 13)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.18, 0.13, 0.08, 0.96)
	sb.border_color = Color(0.84, 0.66, 0.28, 0.90)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	b.add_theme_stylebox_override("normal", sb)
	b.pressed.connect(on_press)
	return b


# ============================================================================
# #19 POST-VICTORY DRAFT REWARD (1 OF 3 + REROLL)
# ============================================================================
func open_draft_rewards(profile: Dictionary, era_id: String, stage_idx: int, lang: String = "cs") -> void:
	_profile = profile
	_era_id = era_id
	_stage_idx = stage_idx
	_lang = lang
	_populate_draft_choices()
	visible = true


func _populate_draft_choices() -> void:
	_clear_cards()
	_title_lbl.text = "KOŘIST PO VÍTĚZSTVÍ — VYBER 1 ZE 3" if _lang == "cs" else "VICTORY SPOILS — PICK 1 OF 3"
	_sub_lbl.text = "Posil svůj balíček před dalším městem v kampani." if _lang == "cs" else "Strengthen your deck before marching to the next city."

	var cands := ["CERVEN_E", "ZALUD_E", "ZELEN_E", "GULA_E", "CERVEN_K", "GULA_K", "ZELEN_7", "CERVEN_D"]
	var classes := ["MAGE", "KNIGHT", "THIEF", "MERCHANT"]
	var pick_card := str(cands[randi() % cands.size()])
	var pick_cls := str(classes[randi() % classes.size()])
	var cls_meta := BattleRulesEngine.get_class_meta(pick_cls, _lang)

	_add_choice_card(
		str(cls_meta.get("sym", "✦")),
		("Povýšení třídy: %s" % str(cls_meta.get("name", pick_cls))) if _lang == "cs" else ("Class Upgrade: %s" % str(cls_meta.get("name", pick_cls))),
		("Karta %s získá trvale třídu %s!" % [pick_card, str(cls_meta.get("name", pick_cls))]) if _lang == "cs" else ("Permanently forge %s onto %s!" % [str(cls_meta.get("name", pick_cls)), pick_card]),
		cls_meta.get("col", Color(0.68, 0.48, 1.0)),
		func():
			var ce: Dictionary = _profile.get("card_editions", {})
			ce[pick_card] = pick_cls
			_profile["card_editions"] = ce
			Catalog.save_profile(_profile)
			visible = false
			reward_claimed.emit(_profile)
	)

	var inf_id := str(BattleRulesEngine.INFUSION_ORDER[randi() % BattleRulesEngine.INFUSION_ORDER.size()])
	var inf := BattleRulesEngine.get_infusion(inf_id, _lang)
	var inf_card := str(cands[(randi() + 3) % cands.size()])
	_add_choice_card(
		str(inf.get("sym", "🔥")),
		("Runa: %s" % str(inf.get("name", inf_id))) if _lang == "cs" else ("Rune: %s" % str(inf.get("name", inf_id))),
		("%s → %s\n%s" % [inf_card, str(inf.get("short", "")), str(inf.get("desc", ""))]),
		inf.get("col", Color(1.0, 0.62, 0.24)),
		func():
			var infs: Dictionary = _profile.get("card_infusions", {})
			infs[inf_card] = inf_id
			_profile["card_infusions"] = infs
			Catalog.save_profile(_profile)
			visible = false
			reward_claimed.emit(_profile)
	)

	var bonus_gold := 55 + _stage_idx * 20
	_add_choice_card(
		"🪙",
		("+%d Zlaťáků" % bonus_gold) if _lang == "cs" else ("+%d Florins" % bonus_gold),
		"Čisté zlato do pokladny pro obchodníka a kováře." if _lang == "cs" else "Straight gold into your treasury for Merchant & Blacksmith.",
		Color(1.0, 0.84, 0.24),
		func():
			_profile["gold"] = int(_profile.get("gold", 0)) + bonus_gold
			Catalog.save_profile(_profile)
			visible = false
			reward_claimed.emit(_profile)
	)

	var g_now := int(_profile.get("gold", 0))
	var rr_btn := _make_footer_btn(("🎲 Přehodit nabídku (25g)" if _lang == "cs" else "🎲 Reroll (25g)"), func():
		if int(_profile.get("gold", 0)) >= 25:
			_profile["gold"] = int(_profile.get("gold", 0)) - 25
			_populate_draft_choices()
	)
	rr_btn.disabled = (g_now < 25)
	_footer_hb.add_child(rr_btn)


# ============================================================================
# #20 MID-ERA FIELD CAMP / FORGE STOP
# ============================================================================
func open_field_camp(profile: Dictionary, era_id: String, lang: String = "cs") -> void:
	_profile = profile
	_era_id = era_id
	_lang = lang
	_clear_cards()
	_title_lbl.text = "POLNÍ KOVÁRNA & TÁBOR" if lang == "cs" else "FIELD CAMP & BLACKSMITH FORGE"
	_sub_lbl.text = "Vyber si jednu polní přípravu před finálovou částí éry." if lang == "cs" else "Choose one camp preparation before facing the final cities."

	_add_choice_card(
		"⚒",
		"Opravit všechny relikvie" if lang == "cs" else "Repair All Relics",
		"Zdarma opraví rozbité stolní i pasivní relikvie před bossem." if lang == "cs" else "Free repair for all cracked passive and table relics.",
		Color(0.45, 0.88, 1.0),
		func():
			_profile["broken_relics"] = []
			Catalog.save_profile(_profile)
			visible = false
			camp_finished.emit(_profile)
	)

	var inf_id := str(BattleRulesEngine.INFUSION_ORDER[randi() % BattleRulesEngine.INFUSION_ORDER.size()])
	var inf := BattleRulesEngine.get_infusion(inf_id, lang)
	var target_card := "CERVEN_E"
	_add_choice_card(
		str(inf.get("sym", "🔥")),
		("Kovářská runa: %s" % str(inf.get("name", inf_id))) if lang == "cs" else ("Blacksmith Rune: %s" % str(inf.get("name", inf_id))),
		("Vykove %s na Eso srdcové (%s)." % [str(inf.get("name", "")), str(inf.get("desc", ""))]) if lang == "cs" else ("Infuses %s onto Ace of Hearts." % str(inf.get("name", ""))),
		inf.get("col", Color(1.0, 0.56, 0.24)),
		func():
			var infs: Dictionary = _profile.get("card_infusions", {})
			infs[target_card] = inf_id
			_profile["card_infusions"] = infs
			Catalog.save_profile(_profile)
			visible = false
			camp_finished.emit(_profile)
	)

	_add_choice_card(
		"🍺",
		"Požehnání táboráku (+65g)" if lang == "cs" else "Campfire Rations (+65g)",
		"Získej +65 Zlaťáků a +1 Požehnání pro další bitvu." if lang == "cs" else "Gain +65 Florins and +1 Retry Blessing for next duel.",
		Color(1.0, 0.82, 0.28),
		func():
			_profile["gold"] = int(_profile.get("gold", 0)) + 65
			_profile["retry_blessing"] = mini(3, int(_profile.get("retry_blessing", 0)) + 1)
			Catalog.save_profile(_profile)
			visible = false
			camp_finished.emit(_profile)
	)
	visible = true


# ============================================================================
# #27 FIVE SEALS ASCENSION & OUROBOROS ENDLESS MODAL
# ============================================================================
func open_seals_ascension(profile: Dictionary, lang: String = "cs") -> void:
	_profile = profile
	_lang = lang
	_clear_cards()
	var max_seal := maxi(1, int(profile.get("highest_ascension", 1)))
	var active_seal := clampi(int(profile.get("ascension", 1)), 1, 5)
	_title_lbl.text = "PROKLETÍ PĚTI PEČETÍ & ENDLESS" if lang == "cs" else "FIVE SEALS ASCENSION & ENDLESS"
	_sub_lbl.text = ("Aktivní Pečeť: %d/5  •  Nejvyšší odemčená: %d  •  Endless rekord: Ante %d" % [active_seal, max_seal, int(profile.get("endless_best_ante", 0))]) if lang == "cs" else ("Active Seal: %d/5  •  Highest Unlocked: %d  •  Endless Best: Ante %d" % [active_seal, max_seal, int(profile.get("endless_best_ante", 0))])

	for s_lvl in [1, 2, 3]:
		var lvl: int = int(s_lvl)
		var unlocked: bool = (lvl <= max_seal) or (lvl == 1)
		var bonus_pct: int = (lvl - 1) * 20
		_add_choice_card(
			"🜲" if unlocked else "🔒",
			("Pečeť %d (+%d%% Cíl / +%d%% Zlato)" % [lvl, bonus_pct, bonus_pct]) if lang == "cs" else ("Seal %d (+%d%% Target / +%d%% Gold)" % [lvl, bonus_pct, bonus_pct]),
			"Vyšší výzva i odměny v celé kampani." if unlocked else ("Odemkneš dokončením Pečeti %d." % (lvl - 1)),
			Color(1.0, 0.80, 0.28) if lvl == active_seal else Color(0.62, 0.56, 0.44),
			func():
				if unlocked:
					_profile["ascension"] = lvl
					Catalog.save_profile(_profile)
					visible = false
					seal_selected.emit(lvl)
		)

	var end_btn := _make_footer_btn("∞ Spustit Ouroboros Endless" if lang == "cs" else "∞ Launch Ouroboros Endless", func():
		visible = false
		endless_requested.emit()
	)
	_footer_hb.add_child(end_btn)
	_footer_hb.add_child(_make_footer_btn("Zavřít" if lang == "cs" else "Close", func():
		visible = false
	))
	visible = true
