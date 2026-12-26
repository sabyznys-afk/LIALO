extends RefCounted
class_name CombatLogDrawer

const LialoTheme := preload("res://scripts/ui/lialo_theme.gd")
const MAX_LOG_ENTRIES: int = 60

var mini_relic_pill: PanelContainer
var mini_relic_lbl: Label
var log_toggle_btn: Button
var drawer_panel: PanelContainer
var drawer_title_lbl: Label
var log_rtl: RichTextLabel

var _entries: Array[String] = []
var _is_open: bool = false
var _font: Font = null
var _lang: String = "en"


func setup(hud_root: Control, font: Font, lang: String = "en") -> void:
	_font = font
	_lang = lang

	# P5-18: Keep upper-right battle HUD clear — hide Log [L] pill/button visually while preserving [L] debug shortcut.
	mini_relic_pill = PanelContainer.new()
	mini_relic_pill.name = "MiniRelicChargePill"
	mini_relic_pill.anchor_left = 1.0
	mini_relic_pill.anchor_top = 0.0
	mini_relic_pill.anchor_right = 1.0
	mini_relic_pill.offset_left = -462
	mini_relic_pill.offset_top = 14
	mini_relic_pill.offset_right = -370
	mini_relic_pill.offset_bottom = 44
	mini_relic_pill.visible = false
	mini_relic_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mini_relic_pill.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	hud_root.add_child(mini_relic_pill)

	mini_relic_lbl = null

	log_toggle_btn = Button.new()
	log_toggle_btn.text = _tr("Log [L]", "Záznam [L]")
	log_toggle_btn.custom_minimum_size = Vector2(88, 28)
	log_toggle_btn.focus_mode = Control.FOCUS_NONE
	log_toggle_btn.visible = false
	log_toggle_btn.mouse_filter = Control.MOUSE_FILTER_IGNORE
	LialoTheme.apply_button(log_toggle_btn, LialoTheme.BORDER_GOLD, true, 12, 8)
	log_toggle_btn.pressed.connect(toggle)
	mini_relic_pill.add_child(log_toggle_btn)

	# Toggleable Combat Log Drawer
	drawer_panel = PanelContainer.new()
	drawer_panel.name = "CombatLogDrawerPanel"
	drawer_panel.anchor_left = 1.0
	drawer_panel.anchor_top = 0.0
	drawer_panel.anchor_right = 1.0
	drawer_panel.offset_left = -362
	drawer_panel.offset_top = 126
	drawer_panel.offset_right = -14
	drawer_panel.offset_bottom = 396
	drawer_panel.visible = false
	drawer_panel.z_index = 18
	drawer_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	drawer_panel.add_theme_stylebox_override("panel", LialoTheme.make_panel_style(LialoTheme.BG_WALNUT_DEEP, LialoTheme.BORDER_GOLD, 2, 10, 10, 8))
	hud_root.add_child(drawer_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	drawer_panel.add_child(vbox)

	var hdr := HBoxContainer.new()
	vbox.add_child(hdr)

	drawer_title_lbl = Label.new()
	drawer_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	drawer_title_lbl.text = _tr("COMBAT LOG [L]", "ZÁZNAM BOJE [L]")
	if _font:
		drawer_title_lbl.add_theme_font_override("font", _font)
	drawer_title_lbl.add_theme_font_size_override("font_size", 12)
	drawer_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.44))
	hdr.add_child(drawer_title_lbl)

	var close_btn := Button.new()
	close_btn.text = "✕"
	close_btn.custom_minimum_size = Vector2(24, 20)
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.pressed.connect(func(): set_open(false))
	hdr.add_child(close_btn)

	log_rtl = RichTextLabel.new()
	log_rtl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	log_rtl.bbcode_enabled = true
	log_rtl.scroll_following = true
	log_rtl.fit_content = false
	if _font:
		log_rtl.add_theme_font_override("normal_font", _font)
	log_rtl.add_theme_font_size_override("normal_font_size", 11)
	log_rtl.add_theme_color_override("default_color", Color(0.92, 0.88, 0.80))
	vbox.add_child(log_rtl)


func set_language(lang: String) -> void:
	_lang = lang
	if is_instance_valid(log_toggle_btn):
		log_toggle_btn.text = _tr("Log [L]", "Záznam [L]")
	if is_instance_valid(drawer_title_lbl):
		drawer_title_lbl.text = _tr("COMBAT LOG [L]", "ZÁZNAM BOJE [L]")


func toggle() -> void:
	set_open(not _is_open)


func set_open(open: bool) -> void:
	_is_open = open
	if is_instance_valid(drawer_panel):
		drawer_panel.visible = _is_open


func is_open() -> bool:
	return _is_open


func clear_log() -> void:
	_entries.clear()
	if is_instance_valid(log_rtl):
		log_rtl.clear()


func add_entry(text: String, col: Color = Color(0.92, 0.88, 0.78)) -> void:
	if text == "":
		return
	var hex := col.to_html(false)
	_entries.append("[color=#%s]%s[/color]" % [hex, text])
	if _entries.size() > MAX_LOG_ENTRIES:
		_entries.pop_front()
	if is_instance_valid(log_rtl):
		log_rtl.text = "\n".join(_entries)


func update_relic_pill(relic_entries: Array) -> void:
	if not is_instance_valid(mini_relic_lbl):
		return
	if relic_entries.is_empty():
		mini_relic_lbl.text = _tr("No Relics", "Bez relikvií")
		return
	var parts: Array[String] = []
	var shown := 0
	for entry in relic_entries:
		if shown >= 5:
			parts.append("+%d" % (relic_entries.size() - shown))
			break
		var d: Dictionary = entry
		var icon_s := str(d.get("icon", "✦"))
		var rem := int(d.get("rem", 0))
		var max_u := int(d.get("max", 3))
		if bool(d.get("broken", false)) or rem <= 0:
			parts.append("%s 0/%d" % [icon_s, max_u])
		else:
			parts.append("%s %d/%d" % [icon_s, rem, max_u])
		shown += 1
	mini_relic_lbl.text = " • ".join(parts)


func sync_visibility(_show_in_cards_view: bool, cine_active: bool) -> void:
	if is_instance_valid(mini_relic_pill):
		mini_relic_pill.visible = false
	if is_instance_valid(log_toggle_btn):
		log_toggle_btn.visible = false
	if is_instance_valid(drawer_panel):
		drawer_panel.visible = _is_open and (not cine_active)


func _tr(en: String, cs: String) -> String:
	return LialoI18n.tr_text(en, cs, _lang)
