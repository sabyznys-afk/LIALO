class_name ChronicleCodexPanel
extends VBoxContainer

## M5: Chronicle Codex Widget embedded at the top of the Chronicle Gallery.
## Displays all 5 Seals medallions, Dawn vs Throne story alignment meter, and the 3 Endings tracker.

signal replay_comic_requested(comic_id: String)

var _active_tab: int = 0
var _tab_buttons: Array[Button] = []
var _tab_containers: Array[VBoxContainer] = []

func get_tab_count() -> int:
	return 4

func get_active_tab() -> int:
	return _active_tab

func set_active_tab(idx: int) -> void:
	_active_tab = clampi(idx, 0, maxi(0, _tab_containers.size() - 1))
	for i in range(_tab_containers.size()):
		if is_instance_valid(_tab_containers[i]):
			_tab_containers[i].visible = (i == _active_tab)
	for i in range(_tab_buttons.size()):
		var btn := _tab_buttons[i]
		if is_instance_valid(btn):
			var active := (i == _active_tab)
			var accent := LialoTheme.BORDER_GOLD_BRIGHT if active else LialoTheme.BORDER_BRONZE
			btn.add_theme_stylebox_override("normal", LialoTheme.make_button_style("hover" if active else "normal", accent, 6))
			btn.add_theme_color_override("font_color", LialoTheme.TEXT_GOLD if active else LialoTheme.TEXT_IVORY)

func _make_wrap_label(txt: String, font_size: int = 13, col: Color = LialoTheme.TEXT_IVORY, is_display: bool = false) -> Label:
	var lbl := Label.new()
	lbl.text = txt
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	LialoTheme.apply_label(lbl, font_size, col, is_display, 2)
	return lbl

func _make_codex_card(border_col: Color = LialoTheme.BORDER_BRONZE) -> Array:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	LialoTheme.apply_panel(card, LialoTheme.BG_WALNUT_DEEP, border_col, 2, 8, 12, 10)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 4)
	card.add_child(vb)
	return [card, vb]

func _populate_world_lore_tab(container: VBoxContainer, run_profile: Dictionary, lang: String) -> void:
	var is_cs := (lang == "cs")
	var unlocked: Array = run_profile.get("unlocked_lore", []) if run_profile.get("unlocked_lore", []) is Array else []
	var lore_cnt := LoreCodexData.get_unlocked_lore_count(run_profile)
	var total_cnt := LoreCodexData.LORE_FRAGMENTS.size()

	var hdr_c := _make_codex_card(LialoTheme.BORDER_GOLD)
	var hdr_vb: VBoxContainer = hdr_c[1]
	hdr_vb.add_theme_constant_override("separation", 4)
	hdr_vb.add_child(_make_wrap_label(
		("Ouroboros Archive: %d / %d Fragments Discovered" % [lore_cnt, total_cnt]) if not is_cs else ("Archiv Úroboru: %d / %d útržků objeveno" % [lore_cnt, total_cnt]),
		15, LialoTheme.TEXT_GOLD, true
	))
	hdr_vb.add_child(_make_wrap_label(
		("Collect %d fragments or break all 5 Seals to unbolt The Sixth Locked Door." % LoreCodexData.ACT_VI_LORE_THRESHOLD) if not is_cs else ("Nasbírejte %d útržků nebo prolomte všech 5 pečetí k odemčení Šestých dveří." % LoreCodexData.ACT_VI_LORE_THRESHOLD),
		12, LialoTheme.TEXT_MUTED
	))
	container.add_child(hdr_c[0])

	container.add_child(_make_wrap_label("CANONICAL TIMELINE" if not is_cs else "KANONICKÁ ČASOVÁ OSA", 14, LialoTheme.TEXT_GOLD, true))
	for tl in LoreCodexData.TIMELINE_ANCHORS:
		var tc := _make_codex_card(LialoTheme.BORDER_BRONZE)
		var tvb: VBoxContainer = tc[1]
		var date_s := String(tl.get("date_cs" if is_cs else "date_en", ""))
		var title_s := String(tl.get("title_cs" if is_cs else "title_en", ""))
		tvb.add_child(_make_wrap_label("%s — %s" % [date_s, title_s], 13, LialoTheme.TEXT_GOLD, false))
		tvb.add_child(_make_wrap_label(String(tl.get("summary_cs" if is_cs else "summary_en", "")), 12, LialoTheme.TEXT_IVORY))
		container.add_child(tc[0])

	container.add_child(_make_wrap_label("LORE FRAGMENTS" if not is_cs else "ÚTRŽKY TRADICE", 14, LialoTheme.TEXT_GOLD, true))
	for frag in LoreCodexData.LORE_FRAGMENTS:
		var fid := String(frag.get("id", ""))
		var is_open := (fid in unlocked)
		var fc := _make_codex_card(LialoTheme.BORDER_GOLD if is_open else Color(0.28, 0.23, 0.18, 0.7))
		var fvb: VBoxContainer = fc[1]
		var title_t := String(frag.get("title_cs" if is_cs else "title_en", fid)) if is_open else ("[%s] Sealed Page" % fid if not is_cs else "[%s] Zapečetěná strana" % fid)
		fvb.add_child(_make_wrap_label(title_t, 13, LialoTheme.TEXT_GOLD if is_open else LialoTheme.TEXT_MUTED))
		var body_t := String(frag.get("body_cs" if is_cs else "body_en", "")) if is_open else String(frag.get("source_hint_cs" if is_cs else "source_hint_en", ""))
		fvb.add_child(_make_wrap_label(body_t, 12, LialoTheme.TEXT_IVORY if is_open else LialoTheme.TEXT_MUTED))
		container.add_child(fc[0])

func _populate_factions_tab(container: VBoxContainer, run_profile: Dictionary, lang: String) -> void:
	var is_cs := (lang == "cs")
	container.add_child(_make_wrap_label("HISTORICAL FACTIONS & REPUTATION" if not is_cs else "HISTORICKÉ FRAKCE A REPUTACE", 14, LialoTheme.TEXT_GOLD, true))
	for fac in LoreCodexData.get_all_factions():
		var fid := String(fac.get("id", ""))
		var rep := LoreCodexData.get_faction_rep(run_profile, fid)
		var tier := LoreCodexData.get_rep_tier(rep, lang)
		var accent: Color = fac.get("accent", LialoTheme.BORDER_GOLD)
		var fc := _make_codex_card(accent)
		var fvb: VBoxContainer = fc[1]
		var fname := String(fac.get("name_cs" if is_cs else "name_en", fid))
		fvb.add_child(_make_wrap_label("%s  [%s: %+d]" % [fname, tier, rep], 14, accent, true))
		fvb.add_child(_make_wrap_label("\"%s\"" % String(fac.get("motto_cs" if is_cs else "motto_en", "")), 12, LialoTheme.TEXT_GOLD))
		fvb.add_child(_make_wrap_label(String(fac.get("summary_cs" if is_cs else "summary_en", "")), 12, LialoTheme.TEXT_IVORY))
		container.add_child(fc[0])

	container.add_child(_make_wrap_label("CHARACTER DOSSIERS (20)" if not is_cs else "SPISY POSTAV (20)", 14, LialoTheme.TEXT_GOLD, true))
	var act_vi := LoreCodexData.is_act_vi_unlocked(run_profile)
	var unlocked_lore: Array = run_profile.get("unlocked_lore", []) if run_profile.get("unlocked_lore", []) is Array else []
	for ch_d in LoreCodexData.CHARACTER_DOSSIERS:
		var cc := _make_codex_card(LialoTheme.BORDER_BRONZE)
		var cvb: VBoxContainer = cc[1]
		var cname := String(ch_d.get("name_cs" if is_cs else "name_en", ""))
		var crole := String(ch_d.get("role_cs" if is_cs else "role_en", ""))
		cvb.add_child(_make_wrap_label("%s — %s" % [cname, crole], 13, LialoTheme.TEXT_GOLD))
		cvb.add_child(_make_wrap_label(String(ch_d.get("bio_cs" if is_cs else "bio_en", "")), 12, LialoTheme.TEXT_IVORY))
		if act_vi or unlocked_lore.size() >= 6:
			var sec_prefix := "Tajemství: " if is_cs else "Secret: "
			cvb.add_child(_make_wrap_label(sec_prefix + String(ch_d.get("secret_cs" if is_cs else "secret_en", "")), 11, LialoTheme.TEXT_MUTED))
		container.add_child(cc[0])

func _populate_achievements_tab(container: VBoxContainer, run_profile: Dictionary, lang: String) -> void:
	var is_cs := (lang == "cs")
	var summary := AchievementManager.get_completion_summary(run_profile)
	var titles := AchievementManager.get_unlocked_titles(run_profile, lang)
	var eq_title := String(run_profile.get("equipped_title", "TITLE_WANDERER"))

	var sum_c := _make_codex_card(LialoTheme.BORDER_GOLD)
	var sum_vb: VBoxContainer = sum_c[1]
	sum_vb.add_child(_make_wrap_label(
		("Achievements: %d / %d (%d%%)" % [summary["unlocked"], summary["total"], summary["pct"]]) if not is_cs else ("Úspěchy: %d / %d (%d %%)" % [summary["unlocked"], summary["total"], summary["pct"]]),
		15, LialoTheme.TEXT_GOLD, true
	))
	var title_names: Array[String] = []
	for t in titles:
		var t_lbl := String(t.get("label", ""))
		if String(t.get("id", "")) == eq_title:
			t_lbl = "* " + t_lbl
		title_names.append(t_lbl)
	sum_vb.add_child(_make_wrap_label(
		(("Unlocked Cosmetic Titles: " if not is_cs else "Odemčené tituly: ") + ", ".join(title_names)),
		12, LialoTheme.TEXT_IVORY
	))
	container.add_child(sum_c[0])

	for ach in AchievementManager.ACHIEVEMENTS:
		var aid := String(ach.get("id", ""))
		var done := AchievementManager.is_unlocked(run_profile, aid)
		var is_secret := bool(ach.get("secret", false))
		var ac := _make_codex_card(LialoTheme.BORDER_GOLD if done else Color(0.28, 0.23, 0.18, 0.7))
		var avb: VBoxContainer = ac[1]
		var prefix := "[✓] " if done else "[ ] "
		var atitle := String(ach.get("title_cs" if is_cs else "title_en", aid))
		if is_secret and not done:
			atitle = "Tajný úspěch" if is_cs else "Secret Achievement"
		avb.add_child(_make_wrap_label(prefix + atitle, 13, LialoTheme.TEXT_GOLD if done else LialoTheme.TEXT_MUTED))
		var adesc := String(ach.get("desc_cs" if is_cs else "desc_en", ""))
		if is_secret and not done:
			adesc = "Podmínka zůstává skryta v Kronice." if is_cs else "Condition remains hidden in the Chronicle."
		avb.add_child(_make_wrap_label(adesc, 12, LialoTheme.TEXT_IVORY if done else LialoTheme.TEXT_MUTED))
		var treward := String(ach.get("reward_title_cs" if is_cs else "reward_title_en", ""))
		avb.add_child(_make_wrap_label(("Titul: " if is_cs else "Title: ") + treward, 11, LialoTheme.CLASS_MERCHANT if done else LialoTheme.TEXT_MUTED))
		container.add_child(ac[0])

const Catalog := preload("res://scripts/lialo_catalog.gd")
const StoryData := preload("res://scripts/campaign/campaign_story_data.gd")
const Icons := preload("res://scripts/ui/lialo_icons.gd")
const LialoTheme := preload("res://scripts/ui/lialo_theme.gd")


func _init() -> void:
	add_theme_constant_override("separation", 12)


func _make_card_sb(bg: Color, border: Color, bw: int = 2) -> StyleBoxFlat:
	return LialoTheme.make_panel_style(bg, LialoTheme.mute_accent(border, 0.25), bw, 8, 10, 8)


func _suit_to_icon(suit_id: String) -> String:
	match suit_id:
		"GULA": return "bell"
		"ZALUD": return "acorn"
		"CERVEN": return "heart"
		"ZELEN": return "leaves"
	return "hourglass"


func populate(run_profile: Dictionary, lang: String) -> void:
	for ch in get_children():
		remove_child(ch)
		ch.queue_free()
	_tab_buttons.clear()
	_tab_containers.clear()

	_populate_seals_legacy_body(run_profile, lang)
	var seal_nodes := get_children().duplicate()
	for sn in seal_nodes:
		remove_child(sn)

	var is_cs := (lang == "cs")
	var tab_bar := HFlowContainer.new()
	tab_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tab_bar.add_theme_constant_override("h_separation", 8)
	tab_bar.add_theme_constant_override("v_separation", 6)
	add_child(tab_bar)

	var tab_labels := [
		"Pečeti a VI. akt" if is_cs else "Seals & Act VI",
		"Svět a časová osa" if is_cs else "World Lore & Timeline",
		"Frakce a postavy" if is_cs else "Factions & Characters",
		"Úspěchy a tituly" if is_cs else "Achievements & Titles",
	]
	for ti in range(tab_labels.size()):
		var tb := Button.new()
		tb.text = tab_labels[ti]
		tb.custom_minimum_size = Vector2(0, 34)
		tb.add_theme_font_override("font", LialoTheme.body_font())
		tb.add_theme_font_size_override("font_size", 13)
		var cap_ti := ti
		tb.pressed.connect(func(): set_active_tab(cap_ti))
		tab_bar.add_child(tb)
		_tab_buttons.append(tb)

		var tc := VBoxContainer.new()
		tc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tc.add_theme_constant_override("separation", 8)
		add_child(tc)
		_tab_containers.append(tc)

	# Tab 0: Act VI Banner + preserved Seals & Story Replay nodes
	var act_vi := LoreCodexData.is_act_vi_unlocked(run_profile)
	var act_c := _make_codex_card(LialoTheme.BORDER_GOLD_BRIGHT if act_vi else LialoTheme.BORDER_BRONZE)
	var act_vb: VBoxContainer = act_c[1]
	act_vb.add_child(_make_wrap_label(
		("THE SIXTH LOCKED DOOR — " + ("UNLOCKED" if act_vi else "SEALED")) if not is_cs else ("ŠESTÉ ZAMČENÉ DVEŘE — " + ("ODEMČENO" if act_vi else "ZAPEČETĚNO")),
		14, LialoTheme.TEXT_GOLD if act_vi else LialoTheme.TEXT_MUTED, true
	))
	var lore_cnt := LoreCodexData.get_unlocked_lore_count(run_profile)
	act_vb.add_child(_make_wrap_label(
		("Break all 5 Seals OR collect %d/%d Lore Fragments to face The Unnamed Scribe." % [lore_cnt, LoreCodexData.ACT_VI_LORE_THRESHOLD]) if not is_cs else ("Prolomte všech 5 pečetí NEBO nasbírejte %d/%d útržků tradice pro střet s Bezejmenným písařem." % [lore_cnt, LoreCodexData.ACT_VI_LORE_THRESHOLD]),
		12, LialoTheme.TEXT_IVORY
	))
	_tab_containers[0].add_child(act_c[0])
	for sn in seal_nodes:
		_tab_containers[0].add_child(sn)

	_populate_world_lore_tab(_tab_containers[1], run_profile, lang)
	_populate_factions_tab(_tab_containers[2], run_profile, lang)
	_populate_achievements_tab(_tab_containers[3], run_profile, lang)
	set_active_tab(_active_tab)

func _populate_seals_legacy_body(run_profile: Dictionary, lang: String) -> void:

	var font_disp: Font = LialoTheme.display_font()
	var font_body: Font = LialoTheme.body_font()

	var era_cleared: Dictionary = run_profile.get("era_cleared", {}) as Dictionary
	var codex_list: Array = run_profile.get("codex_unlocked", []) as Array
	var choices_map: Dictionary = run_profile.get("story_choices", {}) as Dictionary
	var endings_list: Array = run_profile.get("ending_unlocked", []) as Array

	# 1) Five Seals Medallions
	var seals_row := HBoxContainer.new()
	seals_row.add_theme_constant_override("separation", 8)
	add_child(seals_row)

	var dawn_cnt: int = 0
	var throne_cnt: int = 0

	for seal_raw in StoryData.SEALS_CODEX:
		var seal: Dictionary = seal_raw as Dictionary
		var e_id: String = str(seal.get("era_id", ""))
		var broken: bool = bool(era_cleared.get(e_id, false)) or (("seal_" + e_id) in codex_list)
		var il: Dictionary = StoryData.get_interlude_choice(e_id)
		var ch_id: String = str(il.get("id", ""))
		var chosen_opt: String = str(choices_map.get(ch_id, ""))
		var chosen_tag: String = ""
		if chosen_opt != "":
			for o_raw in il.get("options", []):
				if o_raw is Dictionary and str((o_raw as Dictionary).get("id", "")) == chosen_opt:
					chosen_tag = str((o_raw as Dictionary).get("tag", ""))
					break
		if chosen_tag == "dawn":
			dawn_cnt += 1
		elif chosen_tag == "throne":
			throne_cnt += 1

		var med := PanelContainer.new()
		med.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var b_col := Color(0.96, 0.78, 0.28, 0.95) if broken else Color(0.36, 0.34, 0.36, 0.72)
		var bg_col := Color(0.14, 0.10, 0.05, 0.96) if broken else Color(0.08, 0.07, 0.08, 0.88)
		med.add_theme_stylebox_override("panel", _make_card_sb(bg_col, b_col, 2 if broken else 1))
		seals_row.add_child(med)

		var mvb := VBoxContainer.new()
		mvb.add_theme_constant_override("separation", 4)
		med.add_child(mvb)

		var top_r := HBoxContainer.new()
		top_r.alignment = BoxContainer.ALIGNMENT_CENTER
		top_r.add_theme_constant_override("separation", 6)
		top_r.add_child(Icons.make_icon_rect(_suit_to_icon(str(seal.get("suit", "GULA"))), 16, b_col))
		var num_l := Label.new()
		num_l.text = "#%d %s" % [int(seal.get("idx", 1)), LialoI18n.tr_text("BROKEN", "ZLOMENA", lang) if broken else LialoI18n.tr_text("SEALED", "ZAPEČETĚNA", lang)]
		num_l.add_theme_font_override("font", font_disp)
		num_l.add_theme_font_size_override("font_size", 11)
		num_l.add_theme_color_override("font_color", Color(1.0, 0.88, 0.40) if broken else Color(0.62, 0.60, 0.64))
		top_r.add_child(num_l)
		mvb.add_child(top_r)

		var nm_l := Label.new()
		nm_l.text = LialoI18n.tr_field(seal, "name_en", "name_cs", lang)
		nm_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nm_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nm_l.add_theme_font_override("font", font_body)
		nm_l.add_theme_font_size_override("font_size", 12)
		nm_l.add_theme_color_override("font_color", Color(0.96, 0.92, 0.84) if broken else Color(0.66, 0.64, 0.66))
		mvb.add_child(nm_l)

		var kp_l := Label.new()
		kp_l.text = LialoI18n.tr_field(seal, "keeper_en", "keeper_cs", lang)
		kp_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		kp_l.add_theme_font_override("font", font_body)
		kp_l.add_theme_font_size_override("font_size", 11)
		kp_l.add_theme_color_override("font_color", Color(0.76, 0.68, 0.54))
		mvb.add_child(kp_l)

	# 2) Story Path Alignment Bar (Dawn vs Throne)
	var align_panel := PanelContainer.new()
	align_panel.add_theme_stylebox_override("panel", _make_card_sb(Color(0.08, 0.07, 0.06, 0.94), Color(0.62, 0.50, 0.28, 0.82), 1))
	add_child(align_panel)
	var ahb := HBoxContainer.new()
	ahb.alignment = BoxContainer.ALIGNMENT_CENTER
	ahb.add_theme_constant_override("separation", 16)
	align_panel.add_child(ahb)

	var dawn_lbl := Label.new()
	dawn_lbl.text = ("%s: %d" % [LialoI18n.tr_text("DAWN (Theodoric)", "ÚSVIT (Theodorik)", lang), dawn_cnt])
	dawn_lbl.add_theme_font_override("font", font_disp)
	dawn_lbl.add_theme_font_size_override("font_size", 13)
	dawn_lbl.add_theme_color_override("font_color", Color(0.42, 0.94, 0.86))
	ahb.add_child(dawn_lbl)

	var mid_lbl := Label.new()
	mid_lbl.text = "•  " + LialoI18n.tr_text("CAMPAIGN PATH", "VOLBY KAMPANĚ", lang) + "  •"
	mid_lbl.add_theme_font_override("font", font_body)
	mid_lbl.add_theme_font_size_override("font_size", 12)
	mid_lbl.add_theme_color_override("font_color", Color(0.86, 0.80, 0.68))
	ahb.add_child(mid_lbl)

	var thr_lbl := Label.new()
	thr_lbl.text = ("%s: %d" % [LialoI18n.tr_text("THRONE (Keeper)", "TRŮN (Krčmář)", lang), throne_cnt])
	thr_lbl.add_theme_font_override("font", font_disp)
	thr_lbl.add_theme_font_size_override("font_size", 13)
	thr_lbl.add_theme_color_override("font_color", Color(1.0, 0.48, 0.36))
	ahb.add_child(thr_lbl)

	# 3) Three Endings Row
	var end_defs: Array[Dictionary] = [
		{"id": "ending_dawn", "comic": "COMIC_EPILOGUE_FINALE", "en": "True Ending: Lantern's Dawn", "cs": "Pravý konec: Svítání Lucerny", "col": Color(0.42, 0.94, 0.86), "icon": "star"},
		{"id": "ending_throne", "comic": "COMIC_EPILOGUE_THRONE", "en": "Dark Ending: Eternal Keeper", "cs": "Temný konec: Vláda Pěti Pečetí", "col": Color(1.0, 0.44, 0.32), "icon": "crown"},
		{"id": "ending_death", "comic": "COMIC_EPILOGUE_DEATH", "en": "Tragic Ending: Ash Ferryman", "cs": "Tragický konec: Převozník Popela", "col": Color(0.74, 0.68, 0.86), "icon": "mp_ghost"},
	]
	var end_row := HBoxContainer.new()
	end_row.add_theme_constant_override("separation", 8)
	add_child(end_row)

	for ed: Dictionary in end_defs:
		var eid: String = str(ed["id"])
		var cid: String = str(ed["comic"])
		var unlocked: bool = (eid in endings_list) or Catalog.has_seen_comic(run_profile, cid)
		var ecol: Color = ed["col"] as Color

		var ecard := PanelContainer.new()
		ecard.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ecard.add_theme_stylebox_override("panel", _make_card_sb(Color(0.11, 0.09, 0.07, 0.95) if unlocked else Color(0.07, 0.06, 0.07, 0.85), ecol if unlocked else Color(0.32, 0.30, 0.34), 2 if unlocked else 1))
		end_row.add_child(ecard)

		var evb := VBoxContainer.new()
		evb.add_theme_constant_override("separation", 6)
		ecard.add_child(evb)

		var ehb := Icons.make_icon_label_row(str(ed["icon"]), LialoI18n.tr_field(ed, "en", "cs", lang), 16, 13, ecol if unlocked else Color(0.58, 0.56, 0.60))
		evb.add_child(ehb)

		var btn := Button.new()
		btn.text = LialoI18n.tr_text("REPLAY EPILOGUE", "PŘEHRÁT EPILOG", lang) if unlocked else LialoI18n.tr_text("LOCKED IN CAMPAIGN", "ZAMČENO V KAMPANI", lang)
		btn.disabled = not unlocked
		btn.custom_minimum_size = Vector2(0, 30)
		var cap_cid: String = cid
		btn.pressed.connect(func(): replay_comic_requested.emit(cap_cid))
		evb.add_child(btn)
