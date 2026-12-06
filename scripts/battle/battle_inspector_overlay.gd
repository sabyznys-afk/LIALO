extends CanvasLayer
class_name BattleInspectorOverlay
## Modal overlay for Deck & Discard Pile Inspection (#14) and Post-Match Breakdown + Quick Retry (#13, #23).

signal retry_requested()
signal edit_deck_requested()
signal continue_requested()
signal closed()

const LialoTheme := preload("res://scripts/ui/lialo_theme.gd")

var _font_disp: Font
var _font_body: Font
var _panel: PanelContainer
var _title_lbl: Label
var _sub_lbl: Label
var _body_vb: VBoxContainer
var _btn_row: HBoxContainer


func _init() -> void:
	layer = 62
	visible = false
	_font_disp = LialoTheme.display_font()
	_font_body = LialoTheme.body_font()

	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = LialoTheme.BG_BACKDROP
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(760, 460)
	_panel.add_theme_stylebox_override("panel", LialoTheme.make_panel_style(LialoTheme.BG_WALNUT, LialoTheme.BORDER_GOLD, 3, 12, 20, 20))
	center.add_child(_panel)

	var main_vb := VBoxContainer.new()
	main_vb.add_theme_constant_override("separation", 12)
	_panel.add_child(main_vb)

	_title_lbl = Label.new()
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_override("font", _font_disp)
	_title_lbl.add_theme_font_size_override("font_size", 24)
	_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.44))
	main_vb.add_child(_title_lbl)

	_sub_lbl = Label.new()
	_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub_lbl.add_theme_font_override("font", _font_body)
	_sub_lbl.add_theme_font_size_override("font_size", 14)
	_sub_lbl.add_theme_color_override("font_color", Color(0.84, 0.79, 0.68))
	main_vb.add_child(_sub_lbl)

	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.custom_minimum_size = Vector2(700, 290)
	main_vb.add_child(sc)

	_body_vb = VBoxContainer.new()
	_body_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body_vb.add_theme_constant_override("separation", 8)
	sc.add_child(_body_vb)

	_btn_row = HBoxContainer.new()
	_btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_btn_row.add_theme_constant_override("separation", 12)
	main_vb.add_child(_btn_row)


func _clear_content() -> void:
	for ch in _body_vb.get_children():
		ch.queue_free()
	for ch in _btn_row.get_children():
		ch.queue_free()


func _make_btn(txt: String, bg: Color, border: Color, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(180, 42)
	LialoTheme.apply_button(b, border, true, 14, 8)
	b.pressed.connect(on_press)
	return b


func show_pile_inspector(title: String, cards: Array, is_draw_pile: bool, lang: String = "cs") -> void:
	_clear_content()
	_title_lbl.text = title
	if is_draw_pile:
		_sub_lbl.text = LialoI18n.tr_text("%d cards remaining (sorted by suit — draw order stays secret)", "Zůstává %d karet (seřazeno podle barvy — pořadí lízání zůstává tajné)", lang) % cards.size()
	else:
		_sub_lbl.text = LialoI18n.tr_text("%d cards in the discard pile", "Celkem %d zahraných karet na odhazovacím balíčku", lang) % cards.size()

	var sorted := cards.duplicate(true)
	if is_draw_pile:
		var s_ord := {"CERVEN": 0, "ZELEN": 1, "ZALUD": 2, "GULA": 3, "POWER": 4}
		sorted.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			var sa := int(s_ord.get(str(a.get("suit", "POWER")), 5))
			var sb := int(s_ord.get(str(b.get("suit", "POWER")), 5))
			if sa != sb:
				return sa < sb
			return str(a.get("rank", "")) < str(b.get("rank", ""))
		)

	var grid := GridContainer.new()
	grid.columns = 4
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	_body_vb.add_child(grid)

	var sym_map := {"CERVEN": "♥", "ZELEN": "♠", "ZALUD": "♣", "GULA": "♦", "POWER": "⚡"}
	for c in sorted:
		var pan := PanelContainer.new()
		pan.custom_minimum_size = Vector2(160, 56)
		var ed := str(c.get("edition", "NORMAL"))
		var meta := BattleRulesEngine.get_class_meta(ed, lang)
		var inf_id := str(c.get("infusion", ""))
		var inf := BattleRulesEngine.get_infusion(inf_id, lang)
		var psb := LialoTheme.make_panel_style(
			LialoTheme.BG_CARD_SLOT,
			LialoTheme.mute_accent(meta.get("col", LialoTheme.BORDER_BRONZE), 0.34) if not meta.is_empty() else LialoTheme.BORDER_BRONZE,
			2 if not meta.is_empty() else 1,
			8, 6, 6
		)
		pan.add_theme_stylebox_override("panel", psb)

		var lbl := Label.new()
		var suit_sym := str(sym_map.get(str(c.get("suit", "")), "★"))
		var rname := str(c.get("short", c.get("rank", "?")))
		var line := "%s %s (+%d)" % [suit_sym, rname, int(c.get("pts", 10))]
		if not meta.is_empty():
			line += "\n%s %s" % [str(meta.get("sym", "")), str(meta.get("name", ""))]
		if not inf.is_empty():
			line += " • %s" % str(inf.get("short", ""))
		lbl.text = line
		lbl.add_theme_font_override("font", _font_body)
		lbl.add_theme_font_size_override("font_size", 12)
		lbl.add_theme_color_override("font_color", Color(0.95, 0.90, 0.78))
		pan.add_child(lbl)
		grid.add_child(pan)

	_btn_row.add_child(_make_btn(LialoI18n.tr_text("Close [ESC]", "Zavřít [ESC]", lang), Color(0.24, 0.16, 0.08), Color(0.94, 0.74, 0.28), func():
		visible = false
		closed.emit()
	))
	visible = true


func show_both_piles(draw_cards: Array, discard_cards: Array, start_on_draw: bool = true, lang: String = "cs") -> void:
	var title_d := LialoI18n.tr_text("DRAW DECK (%d)", "DOBÍRACÍ BALÍČEK (%d)", lang) % draw_cards.size()
	var title_x := LialoI18n.tr_text("DISCARD PILE (%d)", "ODHAZOVACÍ BALÍČEK (%d)", lang) % discard_cards.size()
	show_pile_inspector(title_d if start_on_draw else title_x, draw_cards if start_on_draw else discard_cards, start_on_draw, lang)
	var b_draw := _make_btn(title_d, Color(0.16, 0.14, 0.11) if start_on_draw else LialoTheme.BG_WALNUT_DEEP, LialoTheme.BORDER_GOLD_BRIGHT if start_on_draw else LialoTheme.BORDER_BRONZE, func():
		show_both_piles(draw_cards, discard_cards, true, lang)
	)
	var b_disc := _make_btn(title_x, Color(0.22, 0.14, 0.09) if not start_on_draw else LialoTheme.BG_WALNUT_DEEP, LialoTheme.BORDER_GOLD_BRIGHT if not start_on_draw else LialoTheme.BORDER_BRONZE, func():
		show_both_piles(draw_cards, discard_cards, false, lang)
	)
	_btn_row.add_child(b_draw)
	_btn_row.move_child(b_draw, 0)
	_btn_row.add_child(b_disc)
	_btn_row.move_child(b_disc, 1)


func show_match_summary(won: bool, details: Dictionary, lang: String = "cs") -> void:
	_clear_content()
	_title_lbl.text = LialoI18n.tr_text("VICTORY — MATCH SUMMARY", "VÍTĚZSTVÍ — ROZPAD ZÁPASU", lang) if won else LialoI18n.tr_text("DEFEAT — MATCH SUMMARY", "PORÁŽKA — PŘEHLED ZÁPASU", lang)
	var score_p := int(details.get("player_score", details.get("score", 0)))
	var score_ai := int(details.get("ai_score", 0))
	var tgt := int(details.get("target_score", 60))
	_sub_lbl.text = LialoI18n.tr_text("Score: %d vs %d (Target %d pts) • Best Slam: %d pts", "Skóre: %d vs %d (Cíl %d b.) • Největší úder: %d b.", lang) % [score_p, score_ai, tgt, int(details.get("best_slam", 0))]

	var brk: Dictionary = details.get("breakdown", {})
	var mvp_raw := str(brk.get("mvp_card", "-"))
	var mvp_fmt := LialoTheme.format_card_id(mvp_raw, lang)
	var obj_type := str(details.get("objective_type", "SCORE_RACE"))
	var obj_ok := bool(details.get("objective_completed", won))
	var obj_badge := "%s (%s)" % [obj_type, LialoI18n.tr_text("COMPLIED", "SPLNĚNO", lang) if obj_ok else LialoI18n.tr_text("FAILED", "NESPLNĚNO", lang)]
	var net_fl := int(details.get("net_gold_delta", int(details.get("gold_earned", 0)) + int(details.get("duel_gold_delta", 0))))
	var headline_rows := [
		[LialoI18n.tr_text("Mission Objective", "Cíl mise", lang), obj_badge, LialoTheme.CLASS_THIEF.lightened(0.20) if obj_ok else Color(0.95, 0.44, 0.40)],
		[LialoI18n.tr_text("Net Florin Balance", "Čistý zisk Florinů", lang), "%+d Fl" % net_fl, LialoTheme.TEXT_GOLD],
		[LialoI18n.tr_text("MVP Card", "MVP Karta zápasu", lang), "%s (%d)" % [mvp_fmt, int(brk.get("mvp_pts", 0))], LialoTheme.TEXT_GOLD],
	]
	var detail_rows := [
		[LialoI18n.tr_text("Base Card Points", "Základní body karet", lang), "+%d" % int(brk.get("base_pts", 0)), LialoTheme.TEXT_IVORY],
		[LialoI18n.tr_text("Class Synergies & Resonance", "Třídní synergie & Rezonance", lang), "+%d" % (int(brk.get("class_pts", 0)) + int(brk.get("resonance_pts", 0))), LialoTheme.CLASS_MAGE.lightened(0.18)],
		[LialoI18n.tr_text("Relics & Table Items", "Relikvie & Stolní předměty", lang), "+%d" % int(brk.get("relic_pts", 0)), LialoTheme.CLASS_THIEF.lightened(0.22)],
		[LialoI18n.tr_text("Blacksmith Infusions", "Kovářské Runy (Infusions)", lang), "+%d" % int(brk.get("infusion_pts", 0)), Color(0.92, 0.60, 0.28)],
		[LialoI18n.tr_text("Encounter Rule Modifiers", "Vliv pravidel střetnutí", lang), "%+d" % int(brk.get("rule_pts", 0)), Color(0.56, 0.84, 0.96)],
		[LialoI18n.tr_text("Duel Tempo (Turns / Combos / Bribes)", "Tempo (Kola / Komba / Úplatky)", lang), "%d / %d / %d" % [int(details.get("turns", 0)), int(details.get("combos_played", 0)), int(details.get("bribes_used", 0))], LialoTheme.TEXT_MUTED],
	]
	var rep_map: Variant = details.get("rep_deltas", {})
	if rep_map is Dictionary and not (rep_map as Dictionary).is_empty():
		var rep_parts: Array[String] = []
		for rk in (rep_map as Dictionary).keys():
			rep_parts.append("%s %+d" % [str(rk).replace("FAC_", ""), int((rep_map as Dictionary)[rk])])
		detail_rows.append([LialoI18n.tr_text("Faction Standing", "Reputace frakcí", lang), ", ".join(rep_parts), Color(0.58, 0.92, 0.58)])
	var lore_arr: Variant = details.get("lore_unlocked", [])
	var ach_arr: Variant = details.get("achievements_unlocked", [])
	var lore_cnt: int = (lore_arr as Array).size() if lore_arr is Array else 0
	var ach_cnt: int = (ach_arr as Array).size() if ach_arr is Array else 0
	var unlock_cnt: int = lore_cnt + ach_cnt
	if unlock_cnt > 0:
		headline_rows.append([LialoI18n.tr_text("Chronicle Unlocks", "Novinky v Kronice", lang), LialoI18n.tr_text("%d page(s)/achievement(s)", "%d str./úspěchů", lang) % unlock_cnt, Color(1.0, 0.86, 0.42)])
	for rw in headline_rows:
		var pan := PanelContainer.new()
		pan.add_theme_stylebox_override("panel", LialoTheme.make_panel_style(LialoTheme.BG_CARD_SLOT, LialoTheme.BORDER_BRONZE, 1, 8, 10, 10))
		var hb := HBoxContainer.new()
		pan.add_child(hb)
		var l1 := Label.new(); l1.text = str(rw[0]); l1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l1.add_theme_font_override("font", _font_body); l1.add_theme_font_size_override("font_size", 14)
		l1.add_theme_color_override("font_color", LialoTheme.TEXT_IVORY)
		var l2 := Label.new(); l2.text = str(rw[1])
		l2.add_theme_font_override("font", _font_disp); l2.add_theme_font_size_override("font_size", 16)
		l2.add_theme_color_override("font_color", rw[2])
		hb.add_child(l1); hb.add_child(l2)
		_body_vb.add_child(pan)

	var detail_vb := VBoxContainer.new()
	detail_vb.visible = false
	detail_vb.add_theme_constant_override("separation", 6)
	var detail_toggle := Button.new()
	detail_toggle.text = LialoI18n.tr_text("Show Detailed Score Breakdown ▾", "Zobrazit podrobný rozpad skóre ▾", lang)
	detail_toggle.custom_minimum_size = Vector2(0, 32)
	LialoTheme.apply_button(detail_toggle, LialoTheme.BORDER_BRONZE, false, 12, 6)
	detail_toggle.pressed.connect(func():
		detail_vb.visible = not detail_vb.visible
		detail_toggle.text = LialoI18n.tr_text("Hide Detailed Score Breakdown ▴", "Skrýt podrobný rozpad skóre ▴", lang) if detail_vb.visible else LialoI18n.tr_text("Show Detailed Score Breakdown ▾", "Zobrazit podrobný rozpad skóre ▾", lang)
	)
	_body_vb.add_child(detail_toggle)
	_body_vb.add_child(detail_vb)

	for rw2 in detail_rows:
		var pan2 := PanelContainer.new()
		pan2.add_theme_stylebox_override("panel", LialoTheme.make_panel_style(LialoTheme.BG_CARD_SLOT, LialoTheme.BORDER_BRONZE, 1, 6, 8, 8))
		var hb2 := HBoxContainer.new()
		pan2.add_child(hb2)
		var l1b := Label.new(); l1b.text = str(rw2[0]); l1b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l1b.add_theme_font_override("font", _font_body); l1b.add_theme_font_size_override("font_size", 13)
		l1b.add_theme_color_override("font_color", LialoTheme.TEXT_IVORY)
		var l2b := Label.new(); l2b.text = str(rw2[1])
		l2b.add_theme_font_override("font", _font_disp); l2b.add_theme_font_size_override("font_size", 14)
		l2b.add_theme_color_override("font_color", rw2[2])
		hb2.add_child(l1b); hb2.add_child(l2b)
		detail_vb.add_child(pan2)

	var telem_str := str(details.get("telemetry_summary", ""))
	if telem_str != "":
		var t_lbl := Label.new()
		t_lbl.text = telem_str
		t_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t_lbl.add_theme_font_override("font", _font_body)
		t_lbl.add_theme_font_size_override("font_size", 12)
		t_lbl.add_theme_color_override("font_color", LialoTheme.TEXT_MUTED)
		detail_vb.add_child(t_lbl)

	if not won:
		_btn_row.add_child(_make_btn(LialoI18n.tr_text("Quick Retry", "Zkusit znovu hned", lang), Color(0.46, 0.16, 0.12), LialoTheme.BORDER_GOLD, func():
			visible = false
			retry_requested.emit()
		))
		_btn_row.add_child(_make_btn(LialoI18n.tr_text("Edit Deck", "Upravit balíček", lang), Color(0.14, 0.16, 0.20), LialoTheme.CLASS_KNIGHT, func():
			visible = false
			edit_deck_requested.emit()
		))
	_btn_row.add_child(_make_btn(LialoI18n.tr_text("Continue ▸", "Pokračovat ▸", lang), Color(0.22, 0.18, 0.08), Color(0.95, 0.78, 0.30), func():
		visible = false
		continue_requested.emit()
	))
	visible = true


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		visible = false
		closed.emit()
		get_viewport().set_input_as_handled()
