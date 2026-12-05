class_name KeyRemapModal
extends Control
## Woodcut Key Remapping Modal for all 10 LIALO InputMap actions.
## Supports click-to-capture rebinding (ESC cancels), automatic collision swap,
## and instant Reset to Defaults.

signal keybindings_updated(bindings: Dictionary)
signal closed_requested

const Catalog := preload("res://scripts/lialo_catalog.gd")
const LialoTheme := preload("res://scripts/ui/lialo_theme.gd")

const ACTION_LABELS := {
	"lialo_play":         ["Play Selected Card(s)", "Zahrát vybrané karty"],
	"lialo_stage":        ["Stage Combo Card",      "Přidat kartu do komba"],
	"lialo_draw":         ["Draw Card",             "Líznout kartu"],
	"lialo_sort":         ["Sort Hand",             "Seřadit ruku"],
	"lialo_veto":         ["Opening Hand Veto",     "Úvodní veto ruky"],
	"lialo_view_toggle":  ["Toggle 3D Table View",  "Pohled Stůl / Karty"],
	"lialo_deck_inspect": ["Deck & Pile Inspector", "Přehled balíčku"],
	"lialo_combat_log":   ["Combat Log Drawer",     "Záznam boje"],
	"lialo_confirm":      ["Confirm / Next Tip",    "Potvrdit / Další tip"],
	"lialo_help":         ["Rules & Card Guide",    "Pravidla & Nápověda"],
}

var _lang: String = "cs"
var _bindings: Dictionary = {}
var _listening_action: String = ""
var _action_btns: Dictionary = {}
var _title_lbl: Label = null
var _hint_lbl: Label = null
var _reset_btn: Button = null
var _close_btn: Button = null


func configure(lang: String, current_bindings: Dictionary) -> void:
	_lang = lang
	var defs := Catalog.get_default_keybindings()
	_bindings = defs.duplicate()
	for k in current_bindings.keys():
		if int(current_bindings[k]) > 0:
			_bindings[k] = int(current_bindings[k])
	_refresh_labels()


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 95

	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = LialoTheme.BG_BACKDROP
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(bg)

	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(cc)

	var pan := PanelContainer.new()
	pan.custom_minimum_size = Vector2(640, 0)
	pan.add_theme_stylebox_override("panel", LialoTheme.make_panel_style(LialoTheme.BG_WALNUT, LialoTheme.BORDER_GOLD, 3, 12, 22, 18))
	cc.add_child(pan)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	pan.add_child(vb)

	_title_lbl = Label.new()
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_override("font", LialoTheme.display_font())
	_title_lbl.add_theme_font_size_override("font_size", 22)
	_title_lbl.add_theme_color_override("font_color", LialoTheme.TEXT_GOLD)
	vb.add_child(_title_lbl)

	_hint_lbl = Label.new()
	_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_lbl.add_theme_font_override("font", LialoTheme.body_font())
	_hint_lbl.add_theme_font_size_override("font_size", 14)
	_hint_lbl.add_theme_color_override("font_color", LialoTheme.TEXT_MUTED)
	vb.add_child(_hint_lbl)

	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(0, 360)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(sc)

	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 6)
	sc.add_child(rows)

	for act in Catalog.REMAPPABLE_ACTIONS:
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 12)
		rows.add_child(hb)

		var lbl := Label.new()
		lbl.name = "ActLbl_" + act
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.add_theme_font_override("font", LialoTheme.body_font())
		lbl.add_theme_font_size_override("font_size", 15)
		lbl.add_theme_color_override("font_color", LialoTheme.TEXT_IVORY)
		hb.add_child(lbl)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(180, 32)
		LialoTheme.apply_button(btn, LialoTheme.BORDER_BRONZE, true, 14, 6)
		btn.pressed.connect(func():
			_listening_action = act
			_refresh_labels()
		)
		hb.add_child(btn)
		_action_btns[act] = {"btn": btn, "lbl": lbl}

	var bot := HBoxContainer.new()
	bot.alignment = BoxContainer.ALIGNMENT_CENTER
	bot.add_theme_constant_override("separation", 16)
	vb.add_child(bot)

	_reset_btn = Button.new()
	_reset_btn.custom_minimum_size = Vector2(200, 38)
	LialoTheme.apply_button(_reset_btn, LialoTheme.BORDER_BRONZE, true, 14, 6)
	_reset_btn.pressed.connect(func():
		_listening_action = ""
		_bindings = Catalog.get_default_keybindings()
		Catalog.apply_keybindings({"keybindings": _bindings})
		emit_signal("keybindings_updated", _bindings.duplicate())
		_refresh_labels()
	)
	bot.add_child(_reset_btn)

	_close_btn = Button.new()
	_close_btn.custom_minimum_size = Vector2(180, 38)
	LialoTheme.apply_button(_close_btn, LialoTheme.BORDER_GOLD_BRIGHT, true, 15, 6)
	_close_btn.pressed.connect(func():
		_listening_action = ""
		emit_signal("closed_requested")
		queue_free()
	)
	bot.add_child(_close_btn)

	if _bindings.is_empty():
		_bindings = Catalog.get_default_keybindings()
	_refresh_labels()


func _tr_km(en_txt: String, cs_txt: String) -> String:
	return LialoI18n.tr_text(en_txt, cs_txt, _lang)


func _refresh_labels() -> void:
	if is_instance_valid(_title_lbl):
		_title_lbl.text = _tr_km("REMAP CONTROLS", "PŘEMAPOVÁNÍ KLÁVES")
	if is_instance_valid(_hint_lbl):
		if _listening_action != "":
			_hint_lbl.text = _tr_km("Press any key to bind... ([ESC] to cancel)", "Stiskni novou klávesu... ([ESC] zruší výběr)")
			_hint_lbl.add_theme_color_override("font_color", LialoTheme.TEXT_GOLD)
		else:
			_hint_lbl.text = _tr_km("Click a key button then press your desired key (collisions swap automatically).", "Klikni na tlačítko a stiskni požadovanou klávesu (kolize se prohodí automaticky).")
			_hint_lbl.add_theme_color_override("font_color", LialoTheme.TEXT_MUTED)
	if is_instance_valid(_reset_btn):
		_reset_btn.text = _tr_km("Reset Defaults", "Obnovit výchozí")
	if is_instance_valid(_close_btn):
		_close_btn.text = _tr_km("Done [ESC]", "Hotovo [ESC]")

	for act in _action_btns.keys():
		var pair: Dictionary = _action_btns[act]
		var lbl: Label = pair["lbl"]
		var btn: Button = pair["btn"]
		var names: Array = ACTION_LABELS.get(act, [act, act])
		if is_instance_valid(lbl):
			lbl.text = _tr_km(str(names[0]), str(names[1]))
		if is_instance_valid(btn):
			if _listening_action == act:
				btn.text = "[ ... ]"
				btn.add_theme_color_override("font_color", LialoTheme.TEXT_GOLD)
			else:
				var kc := int(_bindings.get(act, Catalog.get_default_keybindings().get(act, 0)))
				btn.text = "[%s]" % (OS.get_keycode_string(kc as Key) if kc > 0 else "?")
				btn.add_theme_color_override("font_color", LialoTheme.TEXT_IVORY)


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var kev := event as InputEventKey
		if _listening_action != "":
			if kev.keycode == KEY_ESCAPE:
				_listening_action = ""
				_refresh_labels()
				get_viewport().set_input_as_handled()
				return
			if kev.keycode != KEY_NONE:
				var old_kc := int(_bindings.get(_listening_action, 0))
				for other_act in _bindings.keys():
					if other_act != _listening_action and int(_bindings[other_act]) == kev.keycode:
						_bindings[other_act] = old_kc
				_bindings[_listening_action] = int(kev.keycode)
				Catalog.apply_keybindings({"keybindings": _bindings})
				emit_signal("keybindings_updated", _bindings.duplicate())
				_listening_action = ""
				_refresh_labels()
				get_viewport().set_input_as_handled()
				return
		elif kev.keycode == KEY_ESCAPE:
			emit_signal("closed_requested")
			queue_free()
			get_viewport().set_input_as_handled()
