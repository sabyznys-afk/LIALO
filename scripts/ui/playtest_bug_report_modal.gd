class_name PlaytestBugReportModal
extends Control
## Lightweight local bug & frustration reporter modal (Playtest Mode only, [F9]).
## Captures encounter context without interrupting or losing the current duel.

signal report_submitted(explanation: String, include_screenshot: bool)
signal modal_closed()

const LialoTheme := preload("res://scripts/ui/lialo_theme.gd")

var _lang: String = "en"
var _meta_lbl: Label
var _text_edit: TextEdit
var _shot_chk: CheckBox
var _status_lbl: Label
var _built: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = 96
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ensure_built()


func _ensure_built() -> void:
	if _built:
		return
	_built = true
	var df := LialoTheme.display_font()
	var bf := LialoTheme.body_font()

	var scrim := ColorRect.new()
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scrim.color = Color(0.02, 0.02, 0.03, 0.72)
	scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(scrim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(600, 415)
	LialoTheme.apply_panel(panel, LialoTheme.BG_SLATE, LialoTheme.SUIT_HEART, 2, 10, 18, 16)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	center.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	panel.add_child(vb)

	var title := Label.new()
	title.text = LialoI18n.tr_text("REPORT ISSUE / FRUSTRATION [F9]", "NAHLÁSIT CHYBU / FRUSTRACI [F9]", _lang)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", df)
	title.add_theme_font_size_override("font_size", 19)
	title.add_theme_color_override("font_color", LialoTheme.SUIT_BELL)
	vb.add_child(title)

	_meta_lbl = Label.new()
	_meta_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_meta_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_meta_lbl.add_theme_font_override("font", bf)
	_meta_lbl.add_theme_font_size_override("font_size", 12)
	_meta_lbl.add_theme_color_override("font_color", LialoTheme.TEXT_SLATE_MUTED)
	vb.add_child(_meta_lbl)

	var prompt := Label.new()
	prompt.text = LialoI18n.tr_text(
		"What went wrong or felt confusing? Saved locally (never uploaded; duel continues).",
		"Co se pokazilo nebo bylo matoucí? Uloží se jen lokálně (duel pokračuje).",
		_lang
	)
	prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	prompt.add_theme_font_override("font", bf)
	prompt.add_theme_font_size_override("font_size", 13)
	prompt.add_theme_color_override("font_color", LialoTheme.TEXT_IVORY)
	vb.add_child(prompt)

	var privacy_lbl := Label.new()
	privacy_lbl.text = LialoI18n.tr_text(
		"Privacy reminder: Stored locally on this PC only (never uploaded). Do NOT enter your name, email, or personal details — free-text fields cannot be guaranteed completely PII-free.",
		"Upozornění k soukromí: Ukládá se jen lokálně na tomto PC (nic se neodesílá). Nezadávej jméno, e-mail ani osobní údaje — u volného textu nelze zaručit úplné odstranění osobních údajů.",
		_lang
	)
	privacy_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	privacy_lbl.add_theme_font_override("font", bf)
	privacy_lbl.add_theme_font_size_override("font_size", 12)
	privacy_lbl.add_theme_color_override("font_color", LialoTheme.SUIT_BELL)
	vb.add_child(privacy_lbl)

	_text_edit = TextEdit.new()
	_text_edit.custom_minimum_size = Vector2(0, 120)
	_text_edit.placeholder_text = LialoI18n.tr_text("Describe the issue or frustrating moment...", "Popiš chybu nebo frustrující okamžik...", _lang)
	_text_edit.add_theme_font_override("font", bf)
	_text_edit.add_theme_font_size_override("font_size", 13)
	vb.add_child(_text_edit)

	_shot_chk = CheckBox.new()
	_shot_chk.button_pressed = true
	_shot_chk.text = LialoI18n.tr_text("Save local screenshot alongside report", "Uložit lokální snímek obrazovky", _lang)
	_shot_chk.add_theme_font_override("font", bf)
	_shot_chk.add_theme_font_size_override("font_size", 13)
	vb.add_child(_shot_chk)

	_status_lbl = Label.new()
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_lbl.add_theme_font_override("font", bf)
	_status_lbl.add_theme_font_size_override("font_size", 12)
	_status_lbl.add_theme_color_override("font_color", LialoTheme.SUIT_LEAF)
	vb.add_child(_status_lbl)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 14)
	vb.add_child(btn_row)

	var cancel_btn := Button.new()
	cancel_btn.text = LialoI18n.tr_text("Cancel / Resume Duel", "Zrušit / Pokračovat", _lang)
	cancel_btn.custom_minimum_size = Vector2(190, 38)
	LialoTheme.apply_button(cancel_btn, LialoTheme.BORDER_PEWTER, true, 13, 6)
	cancel_btn.pressed.connect(func():
		close_modal()
		modal_closed.emit()
	)
	btn_row.add_child(cancel_btn)

	var save_btn := Button.new()
	save_btn.text = LialoI18n.tr_text("Save Local Report", "Uložit hlášení", _lang)
	save_btn.custom_minimum_size = Vector2(190, 38)
	LialoTheme.apply_button(save_btn, LialoTheme.SUIT_BELL, true, 13, 6)
	save_btn.pressed.connect(func():
		var txt := _text_edit.text.strip_edges()
		var want_shot := _shot_chk.button_pressed
		close_modal()
		report_submitted.emit(txt, want_shot)
		modal_closed.emit()
	)
	btn_row.add_child(save_btn)


func open_modal(session_id: String, encounter_id: String, turn_idx: int, player_class: String, lang: String = "en") -> void:
	_lang = lang
	_ensure_built()
	if _meta_lbl:
		_meta_lbl.text = "Session: %s  •  Encounter: %s  •  Turn: %d  •  Class: %s" % [session_id, encounter_id, turn_idx, player_class]
	if _text_edit:
		_text_edit.text = ""
	if _status_lbl:
		_status_lbl.text = ""
	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP


func close_modal() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
