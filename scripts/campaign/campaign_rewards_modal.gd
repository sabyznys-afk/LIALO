extends CanvasLayer
class_name CampaignRewardsModal
## Handles Post-Victory Pick 1 of 3 Draft Rewards (#19), Mid-Era Field Camp / Blacksmith (#20),
## 3-Star City Bounty Evaluation (#21), and Five Seals Ascension / Endless Launcher (#27).

signal reward_claimed(profile: Dictionary)
signal camp_finished(profile: Dictionary)
signal seal_selected(level: int)
signal endless_requested()

const Catalog = preload("res://scripts/lialo_catalog.gd")
const LialoIcons = preload("res://scripts/ui/lialo_icons.gd")
const LialoTheme = preload("res://scripts/ui/lialo_theme.gd")
const UiMotion = preload("res://scripts/ui/ui_motion.gd")

var _font_disp: Font
var _font_body: Font
var _root_ctrl: Control
var _panel: PanelContainer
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
	_font_disp = LialoTheme.display_font()
	_font_body = LialoTheme.body_font()

	_root_ctrl = Control.new()
	_root_ctrl.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root_ctrl)

	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = LialoTheme.BG_BACKDROP
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	_root_ctrl.add_child(bg)

	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root_ctrl.add_child(cc)

	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(960, 524)
	_panel.add_theme_stylebox_override("panel", LialoTheme.make_panel_style(Color(0.088, 0.062, 0.044, 0.98), LialoTheme.BORDER_GOLD, 3, 14, 28, 24))
	cc.add_child(_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 16)
	_panel.add_child(vb)

	_title_lbl = Label.new()
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_override("font", _font_disp)
	_title_lbl.add_theme_font_size_override("font_size", 30)
	_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.48))
	_title_lbl.add_theme_color_override("font_outline_color", Color(0.05, 0.025, 0.015))
	_title_lbl.add_theme_constant_override("outline_size", 5)
	vb.add_child(_title_lbl)

	_sub_lbl = Label.new()
	_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sub_lbl.add_theme_font_override("font", _font_body)
	_sub_lbl.add_theme_font_size_override("font_size", 14)
	_sub_lbl.add_theme_color_override("font_color", Color(0.88, 0.81, 0.68))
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


func _add_choice_card(icon_id: String, title_txt: String, desc_txt: String, col: Color, on_pick: Callable) -> void:
	var muted_col := LialoTheme.mute_accent(col, 0.50)
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(272, 294)
	var sb := LialoTheme.make_panel_style(LialoTheme.BG_CARD_SLOT, muted_col, 2, 12, 14, 14)
	btn.add_theme_stylebox_override("normal", sb)
	var hsb := LialoTheme.make_panel_style(Color(0.18, 0.14, 0.095, 1.0), LialoTheme.BORDER_GOLD_BRIGHT, 2, 12, 14, 14)
	btn.add_theme_stylebox_override("hover", hsb)

	var pad_m := MarginContainer.new()
	pad_m.set_anchors_preset(Control.PRESET_FULL_RECT)
	pad_m.add_theme_constant_override("margin_left", 14)
	pad_m.add_theme_constant_override("margin_right", 14)
	pad_m.add_theme_constant_override("margin_top", 12)
	pad_m.add_theme_constant_override("margin_bottom", 12)
	pad_m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(pad_m)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 8)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad_m.add_child(vb)

	var ic_tex := LialoIcons.get_icon(icon_id)
	if ic_tex != null:
		var ic_wrap := CenterContainer.new()
		ic_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ic_wrap.add_child(LialoIcons.make_icon_rect(icon_id, 42, muted_col.lightened(0.22)))
		vb.add_child(ic_wrap)
	else:
		var ic := Label.new()
		ic.text = icon_id
		ic.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ic.add_theme_font_override("font", _font_disp)
		ic.add_theme_font_size_override("font_size", 36)
		ic.add_theme_color_override("font_color", muted_col)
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
	UiMotion.attach_hover_lift(btn, 1.04)
	_cards_hb.add_child(btn)


func _make_footer_btn(txt: String, on_press: Callable, icon_id: String = "") -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(210, 40)
	LialoTheme.apply_button(b, LialoTheme.BORDER_GOLD, true, 13, 8)
	if icon_id != "":
		LialoIcons.apply_button_icon(b, icon_id, 16)
	b.pressed.connect(on_press)
	UiMotion.attach_hover_lift(b, 1.03)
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
	UiMotion.open_panel(_root_ctrl, _panel)
	UiMotion.reward_badge_stagger(_cards_hb.get_children(), 0.065)
	visible = true


func _tr_crm(en_txt: String, cs_txt: String, lang_ov: String = "") -> String:
	return LialoI18n.tr_text(en_txt, cs_txt, lang_ov if lang_ov != "" else _lang)


func _get_era_spoils_lore(era_id: String) -> String:
	match era_id:
		"pravek_ua": return _tr_crm("Claimed from the bone-carvers of the frozen Desna steppe.", "Získáno od řezbářů kostí ze zamrzlé stepi u Desny.")
		"antika": return _tr_crm("Unsealed beneath the sun-warmed sandstone of the Nile.", "Odpečetěno pod slunečným pískovcem Nilu.")
		"rim": return _tr_crm("Won by legion's oath on the red marble of Rome.", "Vybojováno přísahou legie na červeném mramoru Říma.")
		"vikings": return _tr_crm("Claimed from frost-bound fjords and carved dragon-prow longships.", "Získáno z mrazivých fjordů a vyřezaných drakkarů.")
		"stredovek": return _tr_crm("Forged in candlelit cellars beneath Old Prague's spires.", "Ukováno ve svíčkami osvětlených sklepích pod věžemi Staré Prahy.")
		"objavy": return _tr_crm("Salvaged from corsair charts and storm-tossed holds.", "Zachráněno z korzárských map a bouřemi zmítaných podpalubí.")
		"prohibicia": return _tr_crm("Confiscated from back-alley ledgers of 1929 Chicago.", "Zabaveno ze zákulisních účetních knih Chicaga roku 1929.")
		_: return _tr_crm("Strengthen your deck before marching to the next encounter.", "Posil svůj balíček před dalším střetem v kampani.")

func _populate_draft_choices() -> void:
	_clear_cards()
	_title_lbl.text = _tr_crm("✦ VICTORY SPOILS ✦", "✦ KOŘIST PO VÍTĚZSTVÍ ✦")
	_sub_lbl.text = "%s  •  %s" % [_get_era_spoils_lore(_era_id), _tr_crm("Choose 1 trophy to claim", "Vyber 1 trofej")]

	var cands := ["CERVEN_E", "ZALUD_E", "ZELEN_E", "GULA_E", "CERVEN_K", "GULA_K", "ZELEN_7", "CERVEN_D"]
	var classes := ["MAGE", "KNIGHT", "THIEF", "MERCHANT"]
	var pick_card := str(cands[randi() % cands.size()])
	var pick_card_loc := LialoTheme.format_card_id(pick_card, _lang)
	var pick_cls := str(classes[randi() % classes.size()])
	var cls_meta := BattleRulesEngine.get_class_meta(pick_cls, _lang)
	var cls_icon := "bolt" if pick_cls == "MAGE" else ("sword" if pick_cls == "KNIGHT" else ("dagger" if pick_cls == "THIEF" else "coin"))

	_add_choice_card(
		cls_icon,
		_tr_crm("Oath Seal: %s", "Pečeť povýšení: %s") % str(cls_meta.get("name", pick_cls)),
		LialoI18n.format_params(_tr_crm("Permanently forge {cls} onto {card}.\n\n“A mark carved into bone endures every winter.”", "Karta {card} získá trvale třídu {cls}.\n\n„Znak vyrytý do kosti přetrvá každou zimu.“"), {"cls": str(cls_meta.get("name", pick_cls)), "card": pick_card_loc}),
		cls_meta.get("col", LialoTheme.CLASS_MAGE),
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
	var inf_card_loc := LialoTheme.format_card_id(inf_card, _lang)
	_add_choice_card(
		"fire",
		_tr_crm("Carved Rune: %s", "Vyrytá runa: %s") % str(inf.get("name", inf_id)),
		("%s → %s\n%s" % [inf_card_loc, str(inf.get("short", "")), str(inf.get("desc", ""))]),
		inf.get("col", LialoTheme.CLASS_MERCHANT),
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
		"coin",
		_tr_crm("Trophy Purse: +%d Fl", "Měšec kořisti: +%d Fl") % bonus_gold,
		_tr_crm("Claim stamped Florins from the vanquished rival's table.\n\nSpend at the Merchant Bazaar or Blacksmith.", "Získej ražené zlaťáky ze stolu poraženého soupeře.\n\nUtrať je na tržišti nebo u kováře.") ,
		LialoTheme.BORDER_GOLD_BRIGHT,
		func():
			_profile["gold"] = int(_profile.get("gold", 0)) + bonus_gold
			Catalog.save_profile(_profile)
			visible = false
			reward_claimed.emit(_profile)
	)

	var g_now := int(_profile.get("gold", 0))
	var rr_btn := _make_footer_btn(_tr_crm("Reroll (25g)", "Přehodit nabídku (25g)"), func():
		if int(_profile.get("gold", 0)) >= 25:
			_profile["gold"] = int(_profile.get("gold", 0)) - 25
			_populate_draft_choices()
	, "dice")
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
	_title_lbl.text = _tr_crm("FIELD CAMP & BLACKSMITH FORGE", "POLNÍ KOVÁRNA & TÁBOR", lang)
	_sub_lbl.text = _tr_crm("Choose one camp preparation before facing the final cities.", "Vyber si jednu polní přípravu před finálovou částí éry.", lang)

	_add_choice_card(
		"relic",
		_tr_crm("Repair All Relics", "Opravit všechny relikvie", lang),
		_tr_crm("Free repair for all cracked passive and table relics.", "Zdarma opraví rozbité stolní i pasivní relikvie před bossem.", lang),
		LialoTheme.CLASS_KNIGHT,
		func():
			_profile["broken_relics"] = []
			Catalog.save_profile(_profile)
			visible = false
			camp_finished.emit(_profile)
	)

	var inf_id := str(BattleRulesEngine.INFUSION_ORDER[randi() % BattleRulesEngine.INFUSION_ORDER.size()])
	var inf := BattleRulesEngine.get_infusion(inf_id, lang)
	var target_card := "CERVEN_E"
	var target_loc := LialoTheme.format_card_id(target_card, lang)
	_add_choice_card(
		"fire",
		_tr_crm("Blacksmith Rune: %s", "Kovářská runa: %s", lang) % str(inf.get("name", inf_id)),
		_tr_crm("Infuses %s onto %s (%s).", "Vykove %s na kartu %s (%s).", lang) % [str(inf.get("name", "")), target_loc, str(inf.get("desc", ""))],
		inf.get("col", LialoTheme.CLASS_MERCHANT),
		func():
			var infs: Dictionary = _profile.get("card_infusions", {})
			infs[target_card] = inf_id
			_profile["card_infusions"] = infs
			Catalog.save_profile(_profile)
			visible = false
			camp_finished.emit(_profile)
	)

	_add_choice_card(
		"tavern",
		_tr_crm("Campfire Rations (+65g)", "Požehnání táboráku (+65g)", lang),
		_tr_crm("Gain +65 Florins and +1 Retry Blessing for next duel.", "Získej +65 Zlaťáků a +1 Požehnání pro další bitvu.", lang),
		LialoTheme.BORDER_GOLD_BRIGHT,
		func():
			_profile["gold"] = int(_profile.get("gold", 0)) + 65
			_profile["retry_blessing"] = mini(3, int(_profile.get("retry_blessing", 0)) + 1)
			Catalog.save_profile(_profile)
			visible = false
			camp_finished.emit(_profile)
	)
	UiMotion.open_panel(_root_ctrl, _panel)
	UiMotion.stagger_children_in(_cards_hb, 0.06, 12.0)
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
	_title_lbl.text = _tr_crm("FIVE SEALS ASCENSION & ENDLESS", "PROKLETÍ PĚTI PEČETÍ & ENDLESS", lang)
	_sub_lbl.text = _tr_crm("Active Seal: %d/5  •  Highest Unlocked: %d  •  Endless Best: Ante %d", "Aktivní Pečeť: %d/5  •  Nejvyšší odemčená: %d  •  Endless rekord: Ante %d", lang) % [active_seal, max_seal, int(profile.get("endless_best_ante", 0))]

	for s_lvl in [1, 2, 3]:
		var lvl: int = int(s_lvl)
		var unlocked: bool = (lvl <= max_seal) or (lvl == 1)
		var bonus_pct: int = (lvl - 1) * 20
		_add_choice_card(
			"seal" if unlocked else "lock",
			_tr_crm("Seal %d (+%d%% Target / +%d%% Gold)", "Pečeť %d (+%d%% Cíl / +%d%% Zlato)", lang) % [lvl, bonus_pct, bonus_pct],
			_tr_crm("Higher challenge and rewards across the entire campaign.", "Vyšší výzva i odměny v celé kampani.", lang) if unlocked else (_tr_crm("Unlock by clearing Seal %d.", "Odemkneš dokončením Pečeti %d.", lang) % (lvl - 1)),
			LialoTheme.BORDER_GOLD_BRIGHT if lvl == active_seal else LialoTheme.BORDER_BRONZE,
			func():
				if unlocked:
					_profile["ascension"] = lvl
					Catalog.save_profile(_profile)
					visible = false
					seal_selected.emit(lvl)
		)

	var end_btn := _make_footer_btn(_tr_crm("∞ Launch Ouroboros Endless", "∞ Spustit Ouroboros Endless", lang), func():
		visible = false
		endless_requested.emit()
	, "star")
	_footer_hb.add_child(end_btn)
	_footer_hb.add_child(_make_footer_btn(_tr_crm("Close", "Zavřít", lang), func():
		visible = false
	))
	UiMotion.open_panel(_root_ctrl, _panel)
	UiMotion.stagger_children_in(_cards_hb, 0.06, 12.0)
	visible = true
