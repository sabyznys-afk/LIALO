class_name TavernEventModal
extends Control
## Interactive Branching Tavern Event Modal for LIALO v0.4.0.
## Connects to CampaignExpansionData.apply_event_choice() with live NPC memory callbacks,
## Faction Reputation changes, Lore Fragment unlocks, Card Infusions, and LialoTheme styling.

signal event_resolved(event_id: String, choice_idx: int, outcome: Dictionary)
signal closed()
signal sfx_requested(sfx_key: String)

const UiMotion := preload("res://scripts/ui/ui_motion.gd")

var _event_id: String = ""
var _profile: Dictionary = {}
var _lang: String = "en"
var _resolved: bool = false

var _card: PanelContainer
var _speaker_lbl: Label
var _title_lbl: Label
var _memory_lbl: Label
var _body_lbl: Label
var _choices_box: VBoxContainer
var _outcome_lbl: Label
var _rewards_lbl: Label
var _close_btn: Button

func _init() -> void:
	name = "TavernEventModal"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = 60
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()

func _make_wrap_lbl(font_size: int, col: Color, is_display: bool = false) -> Label:
	var l := Label.new()
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	LialoTheme.apply_label(l, font_size, col, is_display, 2)
	return l

func _build_ui() -> void:
	var backdrop := ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = LialoTheme.BG_BACKDROP
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(backdrop)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(center)

	_card = PanelContainer.new()
	_card.custom_minimum_size = Vector2(640, 320)
	_card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	LialoTheme.apply_panel(_card, LialoTheme.BG_WALNUT, LialoTheme.BORDER_GOLD, 3, 12, 24, 20)
	center.add_child(_card)

	var vb := VBoxContainer.new()
	vb.custom_minimum_size = Vector2(580, 0)
	vb.add_theme_constant_override("separation", 10)
	_card.add_child(vb)

	_speaker_lbl = _make_wrap_lbl(12, LialoTheme.TEXT_GOLD, true)
	vb.add_child(_speaker_lbl)

	_title_lbl = _make_wrap_lbl(20, LialoTheme.TEXT_GOLD, true)
	vb.add_child(_title_lbl)

	_memory_lbl = _make_wrap_lbl(12, LialoTheme.CLASS_MERCHANT, false)
	_memory_lbl.visible = false
	vb.add_child(_memory_lbl)

	_body_lbl = _make_wrap_lbl(14, LialoTheme.TEXT_IVORY, false)
	vb.add_child(_body_lbl)

	_choices_box = VBoxContainer.new()
	_choices_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_choices_box.add_theme_constant_override("separation", 8)
	vb.add_child(_choices_box)

	_outcome_lbl = _make_wrap_lbl(14, LialoTheme.TEXT_IVORY, false)
	_outcome_lbl.visible = false
	vb.add_child(_outcome_lbl)

	_rewards_lbl = _make_wrap_lbl(13, LialoTheme.TEXT_GOLD, false)
	_rewards_lbl.visible = false
	vb.add_child(_rewards_lbl)

	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_END
	vb.add_child(footer)

	_close_btn = Button.new()
	_close_btn.custom_minimum_size = Vector2(150, 38)
	_close_btn.add_theme_font_override("font", LialoTheme.display_font())
	_close_btn.add_theme_font_size_override("font_size", 14)
	_close_btn.add_theme_color_override("font_color", LialoTheme.TEXT_IVORY)
	_close_btn.add_theme_stylebox_override("normal", LialoTheme.make_button_style("normal", LialoTheme.BORDER_GOLD, 8))
	_close_btn.add_theme_stylebox_override("hover", LialoTheme.make_button_style("hover", LialoTheme.BORDER_GOLD_BRIGHT, 8))
	_close_btn.pressed.connect(func() -> void:
		sfx_requested.emit("ui_click")
		visible = false
		closed.emit()
	)
	footer.add_child(_close_btn)

func open_for_era(era_id: String, profile: Dictionary, lang: String = "en") -> bool:
	var ev := CampaignExpansionData.get_next_unseen_event_for_era(era_id, profile)
	if ev.is_empty():
		return false
	return open_event(String(ev.get("id", "")), profile, lang)

func open_event(event_id: String, profile: Dictionary, lang: String = "en") -> bool:
	var ev := CampaignExpansionData.get_event(event_id)
	if ev.is_empty():
		return false
	_event_id = event_id
	_profile = profile
	_lang = lang
	_resolved = false

	_speaker_lbl.text = LialoI18n.tr_field(ev, "speaker_en", "speaker_cs", lang).to_upper()
	_title_lbl.text = LialoI18n.tr_field(ev, "title_en", "title_cs", lang)
	_body_lbl.text = LialoI18n.tr_field(ev, "body_en", "body_cs", lang)

	# Dynamic NPC memory callback hint
	var mem: Dictionary = profile.get("npc_memory", {}) if profile.get("npc_memory", {}) is Dictionary else {}
	var mem_line := ""
	if event_id.find("VAELEN") >= 0:
		var gold_now := int(profile.get("gold", 0))
		if mem.has("vaelen_met"):
			mem_line = LialoI18n.tr_text("Vaelen remembers Karnak (%s) • Satchel: %d Fl", "Vaelen si pamatuje Karnak (%s) • Měšec: %d Fl", lang) % [String(mem["vaelen_met"]), gold_now]
		elif gold_now >= 200:
			mem_line = LialoI18n.tr_text("Vaelen eyes your heavy %d Fl satchel closely.", "Vaelen si bedlivě prohlíží váš těžký měšec (%d Fl).", lang) % gold_now
	elif event_id == "EVT_STREDOVEK_SWAN_BARGE" and mem.has("barnabas_deal"):
		mem_line = LialoI18n.tr_text("Barnabáš recalls your earlier deal (%s).", "Barnabáš vzpomíná na předchozí dohodu (%s).", lang) % String(mem["barnabas_deal"])

	_memory_lbl.visible = (mem_line != "")
	_memory_lbl.text = mem_line

	_outcome_lbl.visible = false
	_rewards_lbl.visible = false
	_choices_box.visible = true
	UiMotion.open_panel(self, _card)
	for ch in _choices_box.get_children():
		_choices_box.remove_child(ch)
		ch.queue_free()

	var cur_gold := int(profile.get("gold", 0))
	var choices: Array = ev.get("choices", [])
	for ci in range(choices.size()):
		var c: Dictionary = choices[ci]
		var cost := int(c.get("cost_gold", 0))
		var btn := Button.new()
		var clbl := LialoI18n.tr_field(c, "label_en", "label_cs", lang)
		btn.text = _format_choice_label(clbl, lang) if not clbl.is_empty() else LialoI18n.tr_text("Choice", "Volba", lang)
		btn.custom_minimum_size = Vector2(0, 42)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.disabled = (cur_gold < cost)
		btn.add_theme_font_override("font", LialoTheme.body_font())
		btn.add_theme_font_size_override("font_size", 13)
		btn.add_theme_color_override("font_color", LialoTheme.TEXT_IVORY)
		btn.add_theme_stylebox_override("normal", LialoTheme.make_button_style("normal", LialoTheme.BORDER_GOLD, 8))
		btn.add_theme_stylebox_override("hover", LialoTheme.make_button_style("hover", LialoTheme.BORDER_GOLD_BRIGHT, 8))
		btn.add_theme_stylebox_override("disabled", LialoTheme.make_button_style("disabled", LialoTheme.BORDER_BRONZE, 8))
		var cap_ci := ci
		btn.pressed.connect(func() -> void: choose_option(cap_ci))
		_choices_box.add_child(btn)

	_close_btn.text = LialoI18n.tr_text("Leave Quietly", "Tiše odejít", lang)
	visible = true
	return true

func _resolve_lore_title(lore_id: String, lang: String) -> String:
	var frag := LoreCodexData.get_lore_fragment(lore_id)
	var title := LialoI18n.tr_field(frag, "title_en", "title_cs", lang)
	if not title.is_empty():
		return title
	return LialoI18n.tr_text("New Chronicle Entry", "Nový záznam Kroniky", lang)


func _format_choice_label(raw: String, lang: String) -> String:
	var out := raw.replace("->", "→")
	var rep_word := LialoI18n.tr_text("Rep", "reputace", lang)
	if rep_word != "Rep":
		out = out.replace(" rep)", " %s)" % rep_word).replace(" rep,", " %s," % rep_word)
	var rx := RegEx.new()
	rx.compile("LORE_\\d+")
	var matches := rx.search_all(out)
	for i in range(matches.size() - 1, -1, -1):
		var m := matches[i]
		var lid := m.get_string()
		var ltitle := _resolve_lore_title(lid, lang)
		out = out.substr(0, m.get_start()) + ltitle + out.substr(m.get_end())
	return out


func choose_option(choice_idx: int) -> Dictionary:
	if _resolved or _event_id == "":
		return {"ok": false}
	var res := CampaignExpansionData.apply_event_choice(_profile, _event_id, choice_idx)
	if not bool(res.get("ok", false)):
		return res
	_resolved = true
	sfx_requested.emit("ui_click")

	_choices_box.visible = false
	_outcome_lbl.visible = true
	_outcome_lbl.text = LialoI18n.tr_field(res, "outcome_en", "outcome_cs", _lang)

	var tags: Array[String] = []
	var net_g := int(res.get("net_gold", 0))
	if net_g != 0:
		tags.append("%+d Fl" % net_g)
	var rep_d := int(res.get("rep_delta", 0))
	var rep_f := String(res.get("rep_faction", ""))
	if rep_f != "" and rep_d != 0:
		var fmeta := LoreCodexData.get_faction(rep_f)
		var fname := LialoI18n.tr_field(fmeta, "name_en", "name_cs", _lang)
		if fname.is_empty():
			fname = rep_f
		tags.append("%+d %s" % [rep_d, fname])
	if String(res.get("lore_id", "")) != "":
		var lid := String(res["lore_id"])
		var ltitle := _resolve_lore_title(lid, _lang)
		tags.append(LialoI18n.tr_text("Lore: ", "Kronika: ", _lang) + ltitle)
	if String(res.get("infusion_id", "")) != "":
		tags.append(LialoI18n.tr_text("Infusion: ", "Infuze: ", _lang) + String(res["infusion_card"]))
	if String(res.get("achievement_id", "")) != "":
		tags.append(LialoI18n.tr_text("Achievement: ", "Úspěch: ", _lang) + String(res["achievement_id"]))

	_rewards_lbl.visible = not tags.is_empty()
	_rewards_lbl.text = " • ".join(tags)
	_close_btn.text = LialoI18n.tr_text("Continue", "Pokračovat", _lang)
	event_resolved.emit(_event_id, choice_idx, res)
	return res
