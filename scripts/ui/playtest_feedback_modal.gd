class_name PlaytestFeedbackModal
extends Control
## Optional post-encounter feedback modal (Playtest Mode only).
## Never interrupts combat, stores data locally only, and supports Skip/Submit.
## Displays an explicit reminder not to enter personal information in free text.

signal feedback_submitted(data: Dictionary)
signal feedback_skipped()

const LialoTheme := preload("res://scripts/ui/lialo_theme.gd")

const RATING_SPECS: Array[Dictionary] = [
	{"key": "enjoyment", "en": "1. How enjoyable was this duel?", "cs": "1. Jak moc tě tento duel bavil?"},
	{"key": "rules_clarity", "en": "2. How clear were the rules?", "cs": "2. Jak jasná byla pravidla?"},
	{"key": "decision_meaningfulness", "en": "3. How meaningful were your decisions?", "cs": "3. Jak smysluplná byla tvá rozhodnutí?"},
	{"key": "ai_fairness", "en": "4. How fair did the AI feel?", "cs": "4. Jak férově působila AI?"},
	{"key": "combo_satisfaction", "en": "5. How satisfying were combos?", "cs": "5. Jak uspokojivá byla komba?"},
	{"key": "difficulty_rating", "en": "6. How would you rate the difficulty? (1=Easy, 10=Hard)", "cs": "6. Jak hodnotíš obtížnost? (1=Lehká, 10=Těžká)"},
	{"key": "pacing_satisfaction", "en": "7. How satisfying was the pacing?", "cs": "7. Jak uspokojivé bylo tempo hry?"},
	{"key": "replay_likelihood", "en": "8. How likely are you to play another duel?", "cs": "8. Jak rád bys si dal další duel?"},
]

const TEXT_SPECS: Array[Dictionary] = [
	{"key": "most_satisfying", "en": "Most satisfying moment", "cs": "Nejlepší okamžik"},
	{"key": "most_frustrating", "en": "Most frustrating moment", "cs": "Nejfrustrující okamžik"},
	{"key": "most_confusing", "en": "Most confusing mechanic", "cs": "Nejmatoucí mechanika"},
	{"key": "one_change", "en": "One thing you would change", "cs": "Jedna věc, kterou bys změnil"},
	{"key": "play_again_driver", "en": "What is the single biggest thing that would make you want to play LIALO again?", "cs": "Co je ta jediná největší věc, kvůli které bys chtěl LIALO hrát znovu?"},
]

var _lang: String = "en"
var _context_lbl: Label
var _sliders: Dictionary = {}
var _val_labels: Dictionary = {}
var _text_edits: Dictionary = {}
var _status_lbl: Label
var _session_id_ref: String = ""
var _built: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = 95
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
	scrim.color = Color(0.02, 0.02, 0.03, 0.80)
	scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(scrim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(780, 650)
	LialoTheme.apply_panel(panel, LialoTheme.BG_SLATE, LialoTheme.BORDER_SILVER, 2, 12, 20, 18)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	center.add_child(panel)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 10)
	panel.add_child(root_vb)

	var title := Label.new()
	title.text = LialoI18n.tr_text("PLAYTEST FEEDBACK (OPTIONAL)", "PLAYTEST ZPĚTNÁ VAZBA (VOLITELNÉ)", _lang)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", df)
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", LialoTheme.SUIT_BELL)
	root_vb.add_child(title)

	_context_lbl = Label.new()
	_context_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_context_lbl.add_theme_font_override("font", bf)
	_context_lbl.add_theme_font_size_override("font_size", 12)
	_context_lbl.add_theme_color_override("font_color", LialoTheme.TEXT_SLATE_MUTED)
	root_vb.add_child(_context_lbl)

	var privacy_lbl := Label.new()
	privacy_lbl.text = LialoI18n.tr_text(
		"Privacy reminder: Stored locally on this PC only (never uploaded). Do NOT enter your name, email, or personal details — free-text fields cannot be guaranteed completely PII-free.",
		"Upozornění k soukromí: Ukládá se jen lokálně na tomto PC (nic se neodesílá). Nezadávej jméno, e-mail ani osobní údaje — u volného textu nelze zaručit úplné odstranění osobních údajů.",
		_lang
	)
	privacy_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	privacy_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	privacy_lbl.add_theme_font_override("font", bf)
	privacy_lbl.add_theme_font_size_override("font_size", 12)
	privacy_lbl.add_theme_color_override("font_color", LialoTheme.SUIT_BELL)
	root_vb.add_child(privacy_lbl)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(730, 425)
	root_vb.add_child(scroll)

	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 8)
	scroll.add_child(body)

	for spec in RATING_SPECS:
		var rk := str(spec["key"])
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		var lbl := Label.new()
		lbl.text = LialoI18n.tr_text(str(spec["en"]), str(spec["cs"]), _lang)
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.add_theme_font_override("font", bf)
		lbl.add_theme_font_size_override("font_size", 13)
		lbl.add_theme_color_override("font_color", LialoTheme.TEXT_IVORY)
		row.add_child(lbl)

		var sl := HSlider.new()
		sl.min_value = 1
		sl.max_value = 10
		sl.step = 1
		sl.value = 5
		sl.custom_minimum_size = Vector2(180, 24)
		row.add_child(sl)

		var vl := Label.new()
		vl.text = "5 / 10"
		vl.custom_minimum_size = Vector2(54, 0)
		vl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		vl.add_theme_font_override("font", df)
		vl.add_theme_font_size_override("font_size", 14)
		vl.add_theme_color_override("font_color", LialoTheme.SUIT_BELL)
		row.add_child(vl)

		sl.value_changed.connect(func(v: float):
			vl.text = "%d / 10" % int(round(v))
		)
		_sliders[rk] = sl
		_val_labels[rk] = vl
		body.add_child(row)

	var div := HSeparator.new()
	body.add_child(div)

	for tspec in TEXT_SPECS:
		var tk := str(tspec["key"])
		var tlbl := Label.new()
		tlbl.text = LialoI18n.tr_text(str(tspec["en"]), str(tspec["cs"]), _lang)
		tlbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tlbl.add_theme_font_override("font", bf)
		tlbl.add_theme_font_size_override("font_size", 13)
		tlbl.add_theme_color_override("font_color", LialoTheme.TEXT_IVORY)
		body.add_child(tlbl)

		var te := TextEdit.new()
		te.custom_minimum_size = Vector2(0, 50)
		te.placeholder_text = LialoI18n.tr_text("Optional — stored locally only (no personal info).", "Volitelné — ukládá se jen lokálně (bez osobních údajů).", _lang)
		te.add_theme_font_override("font", bf)
		te.add_theme_font_size_override("font_size", 13)
		_text_edits[tk] = te
		body.add_child(te)

	_status_lbl = Label.new()
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_lbl.add_theme_font_override("font", bf)
	_status_lbl.add_theme_font_size_override("font_size", 12)
	_status_lbl.add_theme_color_override("font_color", LialoTheme.SUIT_LEAF)
	root_vb.add_child(_status_lbl)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 18)
	root_vb.add_child(btn_row)

	var skip_btn := Button.new()
	skip_btn.text = LialoI18n.tr_text("Skip Feedback", "Přeskočit", _lang)
	skip_btn.custom_minimum_size = Vector2(180, 40)
	LialoTheme.apply_button(skip_btn, LialoTheme.BORDER_PEWTER, true, 14, 6)
	skip_btn.pressed.connect(func():
		close_modal()
		feedback_skipped.emit()
	)
	btn_row.add_child(skip_btn)

	var submit_btn := Button.new()
	submit_btn.text = LialoI18n.tr_text("Submit Feedback", "Odeslat hodnocení", _lang)
	submit_btn.custom_minimum_size = Vector2(210, 40)
	LialoTheme.apply_button(submit_btn, LialoTheme.SUIT_BELL, true, 14, 6)
	submit_btn.pressed.connect(func():
		var payload := collect_payload()
		_status_lbl.text = LialoI18n.tr_text("Saved locally to your playtest session log.", "Uloženo lokálně do záznamu relace.", _lang)
		feedback_submitted.emit(payload)
		close_modal()
	)
	btn_row.add_child(submit_btn)


func open_modal(session_id: String, encounter_id: String, player_class: String, lang: String = "en") -> void:
	_lang = lang
	_session_id_ref = session_id
	_ensure_built()
	for rk in _sliders.keys():
		(_sliders[rk] as HSlider).value = 5
		(_val_labels[rk] as Label).text = "5 / 10"
	for tk in _text_edits.keys():
		(_text_edits[tk] as TextEdit).text = ""
	if _status_lbl:
		_status_lbl.text = ""
	if _context_lbl:
		_context_lbl.text = LialoI18n.tr_text(
			"Anonymous Session: %s  •  Encounter: %s  •  Class: %s  •  Offline local storage only",
			"Anonymní relace: %s  •  Souboj: %s  •  Třída: %s  •  Pouze lokální uložení",
			_lang
		) % [session_id, encounter_id, player_class]
	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP


func close_modal() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func collect_payload() -> Dictionary:
	var ratings: Dictionary = {}
	for rk in _sliders.keys():
		ratings[rk] = int(round((_sliders[rk] as HSlider).value))
	var comments: Dictionary = {}
	for tk in _text_edits.keys():
		comments[tk] = (_text_edits[tk] as TextEdit).text.strip_edges()
	return {
		"session_id": _session_id_ref,
		"ratings": ratings,
		"comments": comments,
		"skipped": false,
	}
