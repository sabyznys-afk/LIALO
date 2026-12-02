extends CanvasLayer
class_name BattleInspectorOverlay
## Modal overlay for Deck & Discard Pile Inspection (#14) and Post-Match Breakdown + Quick Retry (#13, #23).

signal retry_requested()
signal edit_deck_requested()
signal continue_requested()
signal closed()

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
	_font_disp = load("res://assets/fonts/LialoDisplay.ttf") if ResourceLoader.exists("res://assets/fonts/LialoDisplay.ttf") else ThemeDB.fallback_font
	_font_body = load("res://assets/fonts/LialoBody.ttf") if ResourceLoader.exists("res://assets/fonts/LialoBody.ttf") else ThemeDB.fallback_font

	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.03, 0.024, 0.02, 0.80)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(760, 460)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.085, 0.068, 0.052, 0.98)
	sb.border_color = Color(0.90, 0.72, 0.30, 0.96)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(14)
	sb.set_content_margin_all(20)
	_panel.add_theme_stylebox_override("panel", sb)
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
	b.add_theme_font_override("font", _font_disp)
	b.add_theme_font_size_override("font_size", 14)
	b.add_theme_color_override("font_color", Color(1.0, 0.95, 0.82))
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.set_content_margin_all(8)
	b.add_theme_stylebox_override("normal", sb)
	b.pressed.connect(on_press)
	return b


func show_pile_inspector(title: String, cards: Array, is_draw_pile: bool, lang: String = "cs") -> void:
	_clear_content()
	_title_lbl.text = title
	if is_draw_pile:
		_sub_lbl.text = ("Zůstává %d karet (seřazeno podle barvy — pořadí lízání zůstává tajné)" % cards.size()) if lang == "cs" else ("%d cards remaining (sorted by suit — draw order stays secret)" % cards.size())
	else:
		_sub_lbl.text = ("Celkem %d zahraných karet na odhazovacím balíčku" % cards.size()) if lang == "cs" else ("%d cards in the discard pile" % cards.size())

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
		var psb := StyleBoxFlat.new()
		psb.bg_color = Color(0.13, 0.10, 0.08, 0.96)
		psb.border_color = meta.get("col", Color(0.45, 0.36, 0.24)) if not meta.is_empty() else Color(0.45, 0.36, 0.24)
		psb.set_border_width_all(2 if not meta.is_empty() else 1)
		psb.set_corner_radius_all(8)
		psb.set_content_margin_all(6)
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

	_btn_row.add_child(_make_btn("Zavřít [ESC]" if lang == "cs" else "Close [ESC]", Color(0.24, 0.16, 0.08), Color(0.94, 0.74, 0.28), func():
		visible = false
		closed.emit()
	))
	visible = true


func show_both_piles(draw_cards: Array, discard_cards: Array, start_on_draw: bool = true, lang: String = "cs") -> void:
	var title_d := ("DOBÍRACÍ BALÍČEK (%d)" % draw_cards.size()) if lang == "cs" else ("DRAW DECK (%d)" % draw_cards.size())
	var title_x := ("ODHAZOVACÍ BALÍČEK (%d)" % discard_cards.size()) if lang == "cs" else ("DISCARD PILE (%d)" % discard_cards.size())
	show_pile_inspector(title_d if start_on_draw else title_x, draw_cards if start_on_draw else discard_cards, start_on_draw, lang)
	var b_draw := _make_btn(title_d, Color(0.14, 0.24, 0.30) if start_on_draw else Color(0.11, 0.09, 0.08), Color(0.45, 0.90, 1.0) if start_on_draw else Color(0.45, 0.36, 0.24), func():
		show_both_piles(draw_cards, discard_cards, true, lang)
	)
	var b_disc := _make_btn(title_x, Color(0.28, 0.16, 0.10) if not start_on_draw else Color(0.11, 0.09, 0.08), Color(1.0, 0.78, 0.28) if not start_on_draw else Color(0.45, 0.36, 0.24), func():
		show_both_piles(draw_cards, discard_cards, false, lang)
	)
	_btn_row.add_child(b_draw)
	_btn_row.move_child(b_draw, 0)
	_btn_row.add_child(b_disc)
	_btn_row.move_child(b_disc, 1)


func show_match_summary(won: bool, details: Dictionary, lang: String = "cs") -> void:
	_clear_content()
	_title_lbl.text = ("VÍTĚZSTVÍ — ROZPAD ZÁPASU" if won else "PORÁŽKA — PŘEHLED ZÁPASU") if lang == "cs" else ("VICTORY — MATCH SUMMARY" if won else "DEFEAT — MATCH SUMMARY")
	var score_p := int(details.get("player_score", 0))
	var score_ai := int(details.get("ai_score", 0))
	var tgt := int(details.get("target_score", 60))
	_sub_lbl.text = ("Skóre: %d vs %d (Cíl %d b.) • Největší úder: %d b." % [score_p, score_ai, tgt, int(details.get("best_slam", 0))]) if lang == "cs" else ("Score: %d vs %d (Target %d pts) • Best Slam: %d pts" % [score_p, score_ai, tgt, int(details.get("best_slam", 0))])

	var brk: Dictionary = details.get("breakdown", {})
	var rows := [
		["Základní body karet" if lang == "cs" else "Base Card Points", "+%d" % int(brk.get("base_pts", 0)), Color(0.96, 0.90, 0.74)],
		["Třídní synergie & Rezonance" if lang == "cs" else "Class Synergies & Resonance", "+%d" % (int(brk.get("class_pts", 0)) + int(brk.get("resonance_pts", 0))), Color(0.68, 0.52, 1.0)],
		["Relikvie & Stolní předměty" if lang == "cs" else "Relics & Table Items", "+%d" % int(brk.get("relic_pts", 0)), Color(0.42, 0.92, 0.98)],
		["Kovářské Runy (Infusions)" if lang == "cs" else "Blacksmith Infusions", "+%d" % int(brk.get("infusion_pts", 0)), Color(1.0, 0.62, 0.26)],
		["MVP Karta zápasu" if lang == "cs" else "MVP Card", "%s (%d b.)" % [str(brk.get("mvp_card", "-")), int(brk.get("mvp_pts", 0))], Color(1.0, 0.86, 0.32)],
	]
	for rw in rows:
		var pan := PanelContainer.new()
		var rsb := StyleBoxFlat.new()
		rsb.bg_color = Color(0.12, 0.095, 0.075, 0.96)
		rsb.border_color = Color(0.36, 0.28, 0.18, 0.80)
		rsb.set_border_width_all(1)
		rsb.set_corner_radius_all(8)
		rsb.set_content_margin_all(10)
		pan.add_theme_stylebox_override("panel", rsb)
		var hb := HBoxContainer.new()
		pan.add_child(hb)
		var l1 := Label.new(); l1.text = str(rw[0]); l1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l1.add_theme_font_override("font", _font_body); l1.add_theme_font_size_override("font_size", 14)
		l1.add_theme_color_override("font_color", Color(0.90, 0.86, 0.78))
		var l2 := Label.new(); l2.text = str(rw[1])
		l2.add_theme_font_override("font", _font_disp); l2.add_theme_font_size_override("font_size", 16)
		l2.add_theme_color_override("font_color", rw[2])
		hb.add_child(l1); hb.add_child(l2)
		_body_vb.add_child(pan)

	if not won:
		_btn_row.add_child(_make_btn("⚔ Zkusit znovu hned" if lang == "cs" else "⚔ Quick Retry", Color(0.54, 0.18, 0.12), Color(1.0, 0.82, 0.32), func():
			visible = false
			retry_requested.emit()
		))
		_btn_row.add_child(_make_btn("🛠 Upravit balíček" if lang == "cs" else "🛠 Edit Deck", Color(0.16, 0.20, 0.28), Color(0.55, 0.80, 1.0), func():
			visible = false
			edit_deck_requested.emit()
		))
	_btn_row.add_child(_make_btn("Pokračovat ▸" if lang == "cs" else "Continue ▸", Color(0.22, 0.18, 0.08), Color(0.95, 0.78, 0.30), func():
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
