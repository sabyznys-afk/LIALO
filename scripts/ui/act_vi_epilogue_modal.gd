class_name ActViEpilogueModal
extends CanvasLayer

## Interactive v0.4.1 Act VI Finale Choice Modal presented after conquering
## The Unnamed Scribe beyond The Sixth Locked Door.

signal epilogue_resolved(choice_id: String, ending_id: String)

const Catalog := preload("res://scripts/lialo_catalog.gd")
const LoreCodexData := preload("res://scripts/campaign/lore_codex_data.gd")
const AchievementManager := preload("res://scripts/core/achievement_manager.gd")
const LialoTheme := preload("res://scripts/ui/lialo_theme.gd")
const UiMotion := preload("res://scripts/ui/ui_motion.gd")

var _backdrop: PanelContainer
var _title_lbl: Label
var _body_lbl: Label
var _choices_box: HBoxContainer
var _profile: Dictionary = {}
var _lang: String = "cs"


func _init() -> void:
	layer = 68
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()


func _build_ui() -> void:
	_backdrop = PanelContainer.new()
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_backdrop.add_theme_stylebox_override("panel", LialoTheme.make_panel_style(Color(0.015, 0.012, 0.024, 0.90), Color(0, 0, 0, 0), 0, 0, 0, 0))
	add_child(_backdrop)

	var cen := CenterContainer.new()
	cen.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.add_child(cen)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(860, 0)
	LialoTheme.apply_panel(card, Color(0.06, 0.05, 0.09, 0.98), Color(1.0, 0.80, 0.28), 3, 14, 24, 20)
	cen.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	card.add_child(vb)

	_title_lbl = Label.new()
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	LialoTheme.apply_label(_title_lbl, 24, Color(1.0, 0.86, 0.36), true, 2)
	vb.add_child(_title_lbl)

	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(0, 2)
	sep.color = Color(0.86, 0.68, 0.28, 0.55)
	vb.add_child(sep)

	_body_lbl = Label.new()
	_body_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body_lbl.custom_minimum_size = Vector2(780, 0)
	LialoTheme.apply_label(_body_lbl, 15, LialoTheme.TEXT_IVORY, false, 1)
	vb.add_child(_body_lbl)

	_choices_box = HBoxContainer.new()
	_choices_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_choices_box.add_theme_constant_override("separation", 14)
	vb.add_child(_choices_box)


static func get_epilogue_options() -> Array[Dictionary]:
	return [
		{
			"id": "burn_page_zero",
			"ending_id": "ending_dawn",
			"comic_id": "COMIC_EPILOGUE_FINALE",
			"title_en": "Burn Page Zero — The Eternal Dawn",
			"title_cs": "Spálit Nultou stranu — Věčný úsvit",
			"desc_en": "Destroy the original 1357 debt ledger and free Theodoric's tavern into morning light (+120 Fl, +Dawn, +25 Scribes/Guild Rep).",
			"desc_cs": "Spalte původní knihu dluhů z roku 1357 a osvoboďte Theodorikovu krčmu do ranního světla (+120 Fl, +Úsvit, +25 Rep Písařů/Cechu).",
			"accent": Color(1.0, 0.84, 0.34),
		},
		{
			"id": "claim_quill",
			"ending_id": "ending_throne",
			"comic_id": "COMIC_EPILOGUE_THRONE",
			"title_en": "Claim the 1357 Quill — The Ink Throne",
			"title_cs": "Převzít brk 1357 — Trůn inkoustu",
			"desc_en": "Bind every timeline under your own ledgers as Eternal Keeper (+200 Fl, +Throne, +25 Syndicate/Curia Rep).",
			"desc_cs": "Svažte všechny epochy do vlastních účetních knih jako Věčný strážce (+200 Fl, +Trůn, +25 Rep Syndikátu/Kurie).",
			"accent": Color(0.84, 0.42, 0.88),
		},
		{
			"id": "quiet_accord",
			"ending_id": "ending_dawn",
			"comic_id": "COMIC_EPILOGUE_FINALE",
			"title_en": "Seal Both Sides — The Quiet Accord",
			"title_cs": "Zapečetit obě strany — Tichá úmluva",
			"desc_en": "Reconcile Dawn and Ink across all five eras (+160 Fl, +15 Rep with all Factions, Chronicle Closure).",
			"desc_cs": "Usmiřte Úsvit i Inkoust napříč pěti érami (+160 Fl, +15 Rep u všech frakcí, uzavření Kroniky).",
			"accent": Color(0.52, 0.90, 0.78),
		},
	]


static func apply_choice(profile: Dictionary, choice_id: String) -> String:
	var chosen := {}
	for opt in get_epilogue_options():
		if String(opt["id"]) == choice_id:
			chosen = opt
			break
	if chosen.is_empty():
		return ""
	var ending_id := String(chosen.get("ending_id", "ending_dawn"))
	Catalog.unlock_ending(profile, ending_id)
	LoreCodexData.unlock_lore(profile, "LORE_25", "act_vi_finale")
	AchievementManager.unlock(profile, "ACH_SIXTH_DOOR")

	var story_choices: Dictionary = profile.get("story_choices", {}) if profile.get("story_choices", {}) is Dictionary else {}
	story_choices["act_vi_finale"] = choice_id
	profile["story_choices"] = story_choices
	profile["act_vi_epilogue_done"] = true

	match choice_id:
		"burn_page_zero":
			profile["gold"] = int(profile.get("gold", 0)) + 120
			profile["story_dawn_pts"] = int(profile.get("story_dawn_pts", 0)) + 5
			LoreCodexData.adjust_faction_rep(profile, "FAC_SOLAR_SCRIBES", 25)
			LoreCodexData.adjust_faction_rep(profile, "FAC_BOHEMIAN_GUILD", 25)
		"claim_quill":
			profile["gold"] = int(profile.get("gold", 0)) + 200
			profile["story_throne_pts"] = int(profile.get("story_throne_pts", 0)) + 5
			LoreCodexData.adjust_faction_rep(profile, "FAC_BLACK_LEDGER", 25)
			LoreCodexData.adjust_faction_rep(profile, "FAC_IRON_CURIA", 25)
		"quiet_accord":
			profile["gold"] = int(profile.get("gold", 0)) + 160
			profile["story_dawn_pts"] = int(profile.get("story_dawn_pts", 0)) + 3
			profile["story_throne_pts"] = int(profile.get("story_throne_pts", 0)) + 3
			for fac in LoreCodexData.get_all_factions():
				LoreCodexData.adjust_faction_rep(profile, String(fac["id"]), 15)
	return ending_id


func open_epilogue(profile: Dictionary, lang: String = "cs") -> void:
	_profile = profile
	_lang = lang
	_title_lbl.text = LialoI18n.tr_text(
		"ACT VI FINALE — THE QUILL OF PAGE ZERO",
		"FINÁLE VI. AKTU — BRK NULTÉ STRANY",
		lang
	)
	_body_lbl.text = LialoI18n.tr_text(
		"The Unnamed Scribe steps back into the ink tide, leaving the 1357 parchment open before you. How will you conclude LIALO's Chronicle?",
		"Bezejmenný písař ustupuje do přílivu inkoustu a nechává pergamen z roku 1357 otevřený před vámi. Jak uzavřete Kroniku LIALO?",
		lang
	)
	for ch in _choices_box.get_children():
		_choices_box.remove_child(ch)
		ch.queue_free()

	for opt in get_epilogue_options():
		var col: Color = opt.get("accent", LialoTheme.BORDER_GOLD)
		var opt_id := String(opt["id"])
		var opt_panel := PanelContainer.new()
		opt_panel.custom_minimum_size = Vector2(256, 175)
		LialoTheme.apply_panel(opt_panel, LialoTheme.BG_WALNUT_DEEP, col, 2, 10, 12, 12)
		var ovb := VBoxContainer.new()
		ovb.add_theme_constant_override("separation", 8)
		opt_panel.add_child(ovb)

		var t_lbl := Label.new()
		t_lbl.text = LialoI18n.tr_field(opt, "title_en", "title_cs", lang)
		t_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		LialoTheme.apply_label(t_lbl, 14, col, true, 1)
		ovb.add_child(t_lbl)

		var d_lbl := Label.new()
		d_lbl.text = LialoI18n.tr_field(opt, "desc_en", "desc_cs", lang)
		d_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
		LialoTheme.apply_label(d_lbl, 12, LialoTheme.TEXT_IVORY, false, 1)
		ovb.add_child(d_lbl)

		var btn := Button.new()
		btn.text = LialoI18n.tr_text("Choose Destiny", "Zvolit osud", lang)
		LialoTheme.apply_button(btn, col, true, 13, 8)
		btn.pressed.connect(func():
			var end_id := apply_choice(_profile, opt_id)
			Catalog.save_profile(_profile)
			visible = false
			epilogue_resolved.emit(opt_id, end_id)
		)
		ovb.add_child(btn)
		_choices_box.add_child(opt_panel)

	visible = true
	UiMotion.open_panel(_backdrop)
