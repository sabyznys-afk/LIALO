class_name MpDraftModal
extends Control

## Clash-Royale-style Triple Draft (1-of-3) & Mega Draft (Shared Pool + Bans + Snake Counter-Pick)
## overlay for LIALO Multiplayer.

const Config := preload("res://scripts/mp/mp_config.gd")
const LialoTheme := preload("res://scripts/ui/lialo_theme.gd")
const LialoIcons := preload("res://scripts/ui/lialo_icons.gd")
const LialoI18n := preload("res://scripts/core/lialo_i18n.gd")

signal draft_pick_submitted(choice_id: String)
signal draft_ban_submitted(card_id: String)
signal draft_cancel_requested()

var _font_disp: Font
var _font_body: Font

var _title_lbl: Label
var _phase_lbl: Label
var _timer_lbl: Label
var _timer_bar: ProgressBar
var _triple_box: HBoxContainer
var _mega_wrap: HBoxContainer
var _mega_grid: GridContainer
var _my_roster_vb: VBoxContainer
var _opp_roster_vb: VBoxContainer
var _bottom_strip_lbl: Label
var _cancel_btn: Button

var _my_seat: int = 0
var _last_state: Dictionary = {}
var _last_offers: Array = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_font_disp = LialoTheme.display_font()
	_font_body = LialoTheme.body_font()
	_build_ui()


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.03, 0.022, 0.018, 0.90)
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var pan := PanelContainer.new()
	pan.custom_minimum_size = Vector2(1080, 620)
	pan.add_theme_stylebox_override("panel", LialoTheme.make_panel_style(LialoTheme.BG_WALNUT, LialoTheme.BORDER_GOLD, 3, 14, 20, 16))
	center.add_child(pan)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	pan.add_child(vb)

	# Header Row
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 12)
	vb.add_child(hdr)

	_title_lbl = Label.new()
	_title_lbl.add_theme_font_override("font", _font_disp)
	_title_lbl.add_theme_font_size_override("font_size", 24)
	_title_lbl.add_theme_color_override("font_color", LialoTheme.TEXT_GOLD)
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(_title_lbl)

	_timer_lbl = Label.new()
	_timer_lbl.add_theme_font_override("font", _font_disp)
	_timer_lbl.add_theme_font_size_override("font_size", 20)
	_timer_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.36))
	hdr.add_child(_timer_lbl)

	_cancel_btn = Button.new()
	_cancel_btn.text = LialoI18n.tr_key("ui.common.leave", {}, "Leave")
	_cancel_btn.custom_minimum_size = Vector2(100, 34)
	_cancel_btn.add_theme_font_override("font", _font_body)
	_cancel_btn.add_theme_stylebox_override("normal", LialoTheme.make_button_style("normal", LialoTheme.BORDER_BRONZE, 8))
	_cancel_btn.add_theme_stylebox_override("hover", LialoTheme.make_button_style("hover", LialoTheme.ACCENT_CRIMSON, 8))
	_cancel_btn.pressed.connect(func(): draft_cancel_requested.emit())
	hdr.add_child(_cancel_btn)

	_phase_lbl = Label.new()
	_phase_lbl.add_theme_font_override("font", _font_body)
	_phase_lbl.add_theme_font_size_override("font_size", 16)
	_phase_lbl.add_theme_color_override("font_color", LialoTheme.TEXT_IVORY)
	vb.add_child(_phase_lbl)

	_timer_bar = ProgressBar.new()
	_timer_bar.custom_minimum_size = Vector2(0, 10)
	_timer_bar.show_percentage = false
	_timer_bar.max_value = 15.0
	vb.add_child(_timer_bar)

	# Triple Draft Container (3 big cards)
	_triple_box = HBoxContainer.new()
	_triple_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_triple_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_triple_box.add_theme_constant_override("separation", 18)
	vb.add_child(_triple_box)

	# Mega Draft Container (Left roster | Center 18-card pool | Right opponent roster)
	_mega_wrap = HBoxContainer.new()
	_mega_wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_mega_wrap.add_theme_constant_override("separation", 12)
	_mega_wrap.visible = false
	vb.add_child(_mega_wrap)

	var left_pan := PanelContainer.new()
	left_pan.custom_minimum_size = Vector2(210, 0)
	left_pan.add_theme_stylebox_override("panel", LialoTheme.make_panel_style(LialoTheme.BG_WALNUT_DEEP, LialoTheme.BORDER_GOLD, 2, 10, 10, 10))
	_mega_wrap.add_child(left_pan)
	_my_roster_vb = VBoxContainer.new()
	_my_roster_vb.add_theme_constant_override("separation", 6)
	left_pan.add_child(_my_roster_vb)

	var mid_scroll := ScrollContainer.new()
	mid_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_mega_wrap.add_child(mid_scroll)
	_mega_grid = GridContainer.new()
	_mega_grid.columns = 3
	_mega_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mega_grid.add_theme_constant_override("h_separation", 8)
	_mega_grid.add_theme_constant_override("v_separation", 8)
	mid_scroll.add_child(_mega_grid)

	var right_pan := PanelContainer.new()
	right_pan.custom_minimum_size = Vector2(210, 0)
	right_pan.add_theme_stylebox_override("panel", LialoTheme.make_panel_style(LialoTheme.BG_WALNUT_DEEP, LialoTheme.BORDER_BRONZE, 2, 10, 10, 10))
	_mega_wrap.add_child(right_pan)
	_opp_roster_vb = VBoxContainer.new()
	_opp_roster_vb.add_theme_constant_override("separation", 6)
	right_pan.add_child(_opp_roster_vb)

	# Bottom summary strip
	var bot_pan := PanelContainer.new()
	bot_pan.add_theme_stylebox_override("panel", LialoTheme.make_panel_style(LialoTheme.BG_WALNUT_DEEP, LialoTheme.BORDER_BRONZE, 1, 8, 12, 8))
	vb.add_child(bot_pan)
	_bottom_strip_lbl = Label.new()
	_bottom_strip_lbl.add_theme_font_override("font", _font_body)
	_bottom_strip_lbl.add_theme_font_size_override("font_size", 14)
	_bottom_strip_lbl.add_theme_color_override("font_color", LialoTheme.TEXT_IVORY)
	_bottom_strip_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bot_pan.add_child(_bottom_strip_lbl)


func open_draft() -> void:
	visible = true
	move_to_front()


func close_draft() -> void:
	visible = false


func update_draft_state(my_seat_idx: int, pub_state: Dictionary, priv_offers: Array) -> void:
	_my_seat = my_seat_idx
	_last_state = pub_state
	_last_offers = priv_offers
	if not bool(pub_state.get("active", false)):
		visible = false
		return
	visible = true
	move_to_front()

	var mode := str(pub_state.get("draft_mode", Config.DRAFT_TRIPLE))
	var phase := str(pub_state.get("phase", "TRIPLE_ROUND"))
	var r_idx := int(pub_state.get("round_idx", 0))
	var tot_r := int(pub_state.get("total_rounds", 7))
	var t_left := float(pub_state.get("timer_left", 0.0))
	var actor := int(pub_state.get("current_actor_seat", -1))

	_title_lbl.text = LialoI18n.tr_key("ui.mp_draft.mega_title", {}, "MEGA DRAFT — COUNTER-PICK ARENA") if mode == Config.DRAFT_MEGA else LialoI18n.tr_key("ui.mp_draft.triple_title", {}, "TRIPLE DRAFT — BUILD YOUR DUELIST")
	_timer_lbl.text = "%ds" % int(ceilf(t_left))
	_timer_bar.max_value = 15.0 if (mode == Config.DRAFT_MEGA and phase in ["MEGA_BAN", "MEGA_PICK"]) else 12.0
	_timer_bar.value = clampf(t_left, 0.0, _timer_bar.max_value)

	var my_rec := _find_seat_rec(pub_state.get("seats", []), my_seat_idx)
	var my_locked := bool(my_rec.get("locked", false))

	if phase == "TRIPLE_ROUND" or phase == "MEGA_CHAR":
		_triple_box.visible = true
		_mega_wrap.visible = false
		if phase == "MEGA_CHAR":
			_phase_lbl.text = LialoI18n.tr_key("ui.mp_draft.pick_character", {}, "Choose your Duelist & Passive before the Ban Phase")
		else:
			_phase_lbl.text = LialoI18n.tr_key("ui.mp_draft.round_progress", {"cur": r_idx + 1, "tot": tot_r}, "Round %d / %d — Choose 1 of 3") % [r_idx + 1, tot_r]
		if my_locked:
			_phase_lbl.text += "  •  " + LialoI18n.tr_key("ui.mp_draft.waiting_opp", {}, "Locked! Waiting for opponent...")
		_rebuild_triple_cards(priv_offers, my_locked, phase == "MEGA_CHAR")
	else:
		_triple_box.visible = false
		_mega_wrap.visible = true
		var is_my_turn := (actor == my_seat_idx)
		if phase == "MEGA_BAN":
			_phase_lbl.text = LialoI18n.tr_key("ui.mp_draft.ban_your_turn", {}, "BAN PHASE: Click a card to BAN it from both players!") if is_my_turn else LialoI18n.tr_key("ui.mp_draft.ban_opp_turn", {}, "BAN PHASE: Opponent is banning a card...")
		else:
			_phase_lbl.text = LialoI18n.tr_key("ui.mp_draft.pick_your_turn", {}, "SNAKE PICK: Your turn — pick a card or counter-pick!") if is_my_turn else LialoI18n.tr_key("ui.mp_draft.pick_opp_turn", {}, "SNAKE PICK: Opponent is choosing...")
		_rebuild_mega_pool(pub_state.get("mega_pool", []), phase, is_my_turn, my_rec)
		_rebuild_mega_rosters(pub_state.get("seats", []), my_seat_idx)

	_update_bottom_strip(my_rec)


func _rebuild_triple_cards(offers: Array, locked: bool, allow_all_chars: bool) -> void:
	for ch in _triple_box.get_children():
		ch.queue_free()
	var card_w := 230 if allow_all_chars else 300
	for o in offers:
		var oid := str(o.get("id", ""))
		var cat := str(o.get("category", ""))
		var col: Color = o.get("col", LialoTheme.BORDER_GOLD)
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(card_w, 340)
		card.add_theme_stylebox_override("panel", LialoTheme.make_panel_style(LialoTheme.BG_CARD_SLOT, col, 3, 12, 14, 14))
		_triple_box.add_child(card)

		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override("separation", 10)
		card.add_child(cvb)

		var cat_lbl := Label.new()
		cat_lbl.text = cat
		cat_lbl.add_theme_font_override("font", _font_disp)
		cat_lbl.add_theme_font_size_override("font_size", 13)
		cat_lbl.add_theme_color_override("font_color", col)
		cat_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cvb.add_child(cat_lbl)

		var nm_lbl := Label.new()
		nm_lbl.text = str(o.get("name", oid))
		nm_lbl.add_theme_font_override("font", _font_disp)
		nm_lbl.add_theme_font_size_override("font_size", 20)
		nm_lbl.add_theme_color_override("font_color", LialoTheme.TEXT_GOLD)
		nm_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nm_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cvb.add_child(nm_lbl)

		var desc_lbl := Label.new()
		desc_lbl.text = str(o.get("desc", ""))
		desc_lbl.add_theme_font_override("font", _font_body)
		desc_lbl.add_theme_font_size_override("font_size", 14)
		desc_lbl.add_theme_color_override("font_color", LialoTheme.TEXT_IVORY)
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
		cvb.add_child(desc_lbl)

		var btn := Button.new()
		btn.text = LialoI18n.tr_key("ui.mp_draft.locked_btn", {}, "Locked") if locked else LialoI18n.tr_key("ui.mp_draft.choose_btn", {}, "Choose")
		btn.disabled = locked
		btn.custom_minimum_size = Vector2(0, 40)
		btn.add_theme_font_override("font", _font_disp)
		btn.add_theme_stylebox_override("normal", LialoTheme.make_button_style("normal", col, 8))
		btn.add_theme_stylebox_override("hover", LialoTheme.make_button_style("hover", col, 8))
		btn.pressed.connect(func(): draft_pick_submitted.emit(oid))
		cvb.add_child(btn)


func _rebuild_mega_pool(pool: Array, phase: String, is_my_turn: bool, my_rec: Dictionary) -> void:
	for ch in _mega_grid.get_children():
		ch.queue_free()
	var my_p_cnt := (my_rec.get("powers", []) as Array).size()
	var my_i_cnt := (my_rec.get("items", []) as Array).size()
	var my_r_cnt := (my_rec.get("relics", []) as Array).size()
	var has_mythic := false
	for pid in my_rec.get("powers", []):
		if str(Config.Catalog.get_power_card(str(pid)).get("rarity", "")) == "Mythic":
			has_mythic = true

	for e in pool:
		var eid := str(e.get("id", ""))
		var cat := str(e.get("category", ""))
		var st := str(e.get("status", "OPEN"))
		var owner := int(e.get("owner_seat", -1))
		var col: Color = e.get("col", LialoTheme.BORDER_GOLD)

		var can_act := is_my_turn and st == "OPEN"
		if can_act and phase == "MEGA_PICK":
			if cat == "POWER":
				can_act = (my_p_cnt < Config.MP_MAX_POWER_CARDS) and not (has_mythic and bool(e.get("is_mythic", false)))
			elif cat == "ITEM":
				can_act = (my_i_cnt < Config.MP_MAX_TABLE_RELICS)
			elif cat == "RELIC":
				can_act = (my_r_cnt < 1)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(180, 74)
		btn.disabled = not can_act
		var tag := ""
		if st == "BANNED":
			tag = " [BANNED]"
		elif st == "PICKED":
			tag = " [YOU]" if owner == _my_seat else (" [P%d]" % (owner + 1))
		btn.text = "%s (%s)%s\n%s" % [str(e.get("name", eid)), cat, tag, str(e.get("desc", ""))]
		btn.clip_text = true
		btn.add_theme_font_override("font", _font_body)
		btn.add_theme_font_size_override("font_size", 12)
		var border := LialoTheme.ACCENT_CRIMSON if st == "BANNED" else (Color(0.32, 0.88, 1.0) if owner == _my_seat else col)
		btn.add_theme_stylebox_override("normal", LialoTheme.make_button_style("normal", border, 8))
		btn.add_theme_stylebox_override("hover", LialoTheme.make_button_style("hover", LialoTheme.ACCENT_CRIMSON if phase == "MEGA_BAN" else border, 8))
		btn.pressed.connect(func():
			if phase == "MEGA_BAN":
				draft_ban_submitted.emit(eid)
			else:
				draft_pick_submitted.emit(eid)
		)
		_mega_grid.add_child(btn)


func _rebuild_mega_rosters(seats: Array, my_seat_idx: int) -> void:
	for ch in _my_roster_vb.get_children():
		ch.queue_free()
	for ch in _opp_roster_vb.get_children():
		ch.queue_free()

	for s in seats:
		var is_me := int(s.get("seat_idx", -1)) == my_seat_idx
		var target_vb := _my_roster_vb if is_me else _opp_roster_vb
		var hdr := Label.new()
		hdr.text = ("%s (YOU)" if is_me else "%s") % str(s.get("name", "Player"))
		hdr.add_theme_font_override("font", _font_disp)
		hdr.add_theme_font_size_override("font_size", 15)
		hdr.add_theme_color_override("font_color", LialoTheme.TEXT_GOLD if is_me else Color(0.95, 0.62, 0.56))
		target_vb.add_child(hdr)

		var ch_id := str(s.get("char_id", ""))
		if ch_id != "":
			var c_lbl := Label.new()
			c_lbl.text = str(Config.get_character(ch_id).get("name", ch_id))
			c_lbl.add_theme_font_override("font", _font_body)
			c_lbl.add_theme_font_size_override("font_size", 13)
			c_lbl.add_theme_color_override("font_color", LialoTheme.TEXT_IVORY)
			target_vb.add_child(c_lbl)

		for pid in s.get("powers", []):
			var l := Label.new()
			l.text = "• " + str(pid)
			l.add_theme_font_override("font", _font_body)
			l.add_theme_font_size_override("font_size", 12)
			l.add_theme_color_override("font_color", Color(1.0, 0.86, 0.44))
			target_vb.add_child(l)
		for iid in s.get("items", []):
			var l2 := Label.new()
			l2.text = "+ " + str(iid)
			l2.add_theme_font_override("font", _font_body)
			l2.add_theme_font_size_override("font_size", 12)
			l2.add_theme_color_override("font_color", Color(0.62, 0.90, 0.98))
			target_vb.add_child(l2)
		for rid in s.get("relics", []):
			var l3 := Label.new()
			l3.text = "★ " + str(rid)
			l3.add_theme_font_override("font", _font_body)
			l3.add_theme_font_size_override("font_size", 12)
			l3.add_theme_color_override("font_color", Color(0.84, 0.72, 1.0))
			target_vb.add_child(l3)


func _update_bottom_strip(my_rec: Dictionary) -> void:
	if my_rec.is_empty():
		_bottom_strip_lbl.text = ""
		return
	var ch_id := str(my_rec.get("char_id", ""))
	var ch_name := str(Config.get_character(ch_id).get("name", "—")) if ch_id != "" else "—"
	var p_cnt := (my_rec.get("powers", []) as Array).size()
	var i_cnt := (my_rec.get("items", []) as Array).size()
	var r_cnt := (my_rec.get("relics", []) as Array).size()
	_bottom_strip_lbl.text = LialoI18n.tr_key(
		"ui.mp_draft.summary_strip",
		{"char": ch_name, "p": p_cnt, "i": i_cnt, "r": r_cnt},
		"Drafted Deck — Duelist: %s  |  Powers: %d/3  |  Items: %d/2  |  Relics: %d/1"
	) % [ch_name, p_cnt, i_cnt, r_cnt]


func _find_seat_rec(seats: Array, sidx: int) -> Dictionary:
	for s in seats:
		if int(s.get("seat_idx", -1)) == sidx:
			return s
	return {}
