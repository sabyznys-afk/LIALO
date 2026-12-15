class_name ChronicleCodexPanel
extends VBoxContainer

## M5: Chronicle Codex Widget embedded at the top of the Chronicle Gallery.
## Displays all 5 Seals medallions, Dawn vs Throne story alignment meter, and the 3 Endings tracker.

signal replay_comic_requested(comic_id: String)
signal title_equipped(title_id: String)
signal filter_changed(active_tab: int, search_query: String, era_filter: String)

const CharacterRelationshipSystem := preload("res://scripts/campaign/character_relationship_system.gd")
const UiMotion := preload("res://scripts/ui/ui_motion.gd")
const COMICS_ENABLED: bool = false

var _active_tab: int = 0
var _tab_buttons: Array[Button] = []
var _tab_containers: Array[VBoxContainer] = []
var _search_query: String = ""
var _era_filter: String = "all"
var _filter_buttons: Dictionary = {}
var _search_edit: LineEdit = null
var _filterable_cards: Array[PanelContainer] = []

func get_tab_count() -> int:
	return 4

func get_active_tab() -> int:
	return _active_tab

func set_active_tab(idx: int) -> void:
	_active_tab = clampi(idx, 0, maxi(0, _tab_containers.size() - 1))
	for i in range(_tab_containers.size()):
		if is_instance_valid(_tab_containers[i]):
			_tab_containers[i].visible = (i == _active_tab)
			if i == _active_tab:
				UiMotion.transition_tab(_tab_containers[i], 1)
	filter_changed.emit(_active_tab, _search_query, _era_filter)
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
	var unlocked: Array = run_profile.get("unlocked_lore", []) if run_profile.get("unlocked_lore", []) is Array else []
	var lore_cnt := LoreCodexData.get_unlocked_lore_count(run_profile)
	var total_cnt := LoreCodexData.LORE_FRAGMENTS.size()

	var hdr_c := _make_codex_card(LialoTheme.BORDER_GOLD)
	var hdr_vb: VBoxContainer = hdr_c[1]
	hdr_vb.add_theme_constant_override("separation", 4)
	hdr_vb.add_child(_make_wrap_label(
		LialoI18n.tr_text("Ouroboros Archive: %d / %d Fragments Discovered", "Archiv Úroboru: %d / %d útržků objeveno", lang) % [lore_cnt, total_cnt],
		15, LialoTheme.TEXT_GOLD, true
	))
	hdr_vb.add_child(_make_wrap_label(
		LialoI18n.tr_text("Collect %d fragments or break all 5 Seals to unbolt The Sixth Locked Door.", "Nasbírejte %d útržků nebo prolomte všech 5 pečetí k odemčení Šestých dveří.", lang) % LoreCodexData.ACT_VI_LORE_THRESHOLD,
		12, LialoTheme.TEXT_MUTED
	))
	container.add_child(hdr_c[0])

	container.add_child(_make_wrap_label(LialoI18n.tr_text("CANONICAL TIMELINE", "KANONICKÁ ČASOVÁ OSA", lang), 14, LialoTheme.TEXT_GOLD, true))
	for tl in LoreCodexData.TIMELINE_ANCHORS:
		var tc := _make_codex_card(LialoTheme.BORDER_BRONZE)
		var tvb: VBoxContainer = tc[1]
		var date_s := LialoI18n.tr_field(tl, "date_en", "date_cs", lang)
		var title_s := LialoI18n.tr_field(tl, "title_en", "title_cs", lang)
		tvb.add_child(_make_wrap_label("%s — %s" % [date_s, title_s], 13, LialoTheme.TEXT_GOLD, false))
		tvb.add_child(_make_wrap_label(LialoI18n.tr_field(tl, "summary_en", "summary_cs", lang), 12, LialoTheme.TEXT_IVORY))
		container.add_child(tc[0])

	container.add_child(_make_wrap_label(LialoI18n.tr_text("LORE FRAGMENTS", "ÚTRŽKY TRADICE", lang), 14, LialoTheme.TEXT_GOLD, true))
	for frag in LoreCodexData.LORE_FRAGMENTS:
		var fid := String(frag.get("id", ""))
		var is_open := (fid in unlocked)
		var fc := _make_codex_card(LialoTheme.BORDER_GOLD if is_open else Color(0.28, 0.23, 0.18, 0.7))
		var fvb: VBoxContainer = fc[1]
		var title_t := LialoI18n.tr_field(frag, "title_en", "title_cs", lang) if is_open else (LialoI18n.tr_text("[%s] Sealed Page", "[%s] Zapečetěná strana", lang) % fid)
		if title_t.is_empty():
			title_t = fid
		fvb.add_child(_make_wrap_label(title_t, 13, LialoTheme.TEXT_GOLD if is_open else LialoTheme.TEXT_MUTED))
		var body_t := LialoI18n.tr_field(frag, "body_en", "body_cs", lang) if is_open else LialoI18n.tr_field(frag, "source_hint_en", "source_hint_cs", lang)
		fvb.add_child(_make_wrap_label(body_t, 12, LialoTheme.TEXT_IVORY if is_open else LialoTheme.TEXT_MUTED))
		var fera := String(frag.get("era_id", ""))
		_tag_codex_card(fc[0], 1, "%s %s %s %s" % [fid, title_t, body_t, fera], fera, is_open)
		container.add_child(fc[0])

func _populate_factions_tab(container: VBoxContainer, run_profile: Dictionary, lang: String) -> void:
	container.add_child(_make_wrap_label(LialoI18n.tr_text("HISTORICAL FACTIONS & REPUTATION", "HISTORICKÉ FRAKCE A REPUTACE", lang), 14, LialoTheme.TEXT_GOLD, true))
	for fac in LoreCodexData.get_all_factions():
		var fid := String(fac.get("id", ""))
		var rep := LoreCodexData.get_faction_rep(run_profile, fid)
		var tier := LoreCodexData.get_rep_tier(rep, lang)
		var accent: Color = fac.get("accent", LialoTheme.BORDER_GOLD)
		var fc := _make_codex_card(accent)
		var fvb: VBoxContainer = fc[1]
		var fname := LialoI18n.tr_field(fac, "name_en", "name_cs", lang)
		if fname.is_empty():
			fname = fid
		fvb.add_child(_make_wrap_label("%s  [%s: %+d]" % [fname, tier, rep], 14, accent, true))
		fvb.add_child(_make_wrap_label("\"%s\"" % LialoI18n.tr_field(fac, "motto_en", "motto_cs", lang), 12, LialoTheme.TEXT_GOLD))
		fvb.add_child(_make_wrap_label(LialoI18n.tr_field(fac, "summary_en", "summary_cs", lang), 12, LialoTheme.TEXT_IVORY))
		var perk_txt := LoreCodexData.get_faction_perk_summary(fid, rep, lang)
		if perk_txt != "":
			var pcol := Color(0.55, 0.92, 0.56) if rep >= 25 else (Color(0.96, 0.48, 0.42) if rep <= -25 else LialoTheme.TEXT_MUTED)
			fvb.add_child(_make_wrap_label(perk_txt, 11, pcol))
		_tag_codex_card(fc[0], 2, "%s %s %s" % [fid, fname, LialoI18n.tr_field(fac, "summary_en", "summary_cs", lang)], String(fac.get("era_id", "")), true)
		container.add_child(fc[0])

	container.add_child(_make_wrap_label(LialoI18n.tr_text("CHARACTER DOSSIERS (20)", "SPISY POSTAV (20)", lang), 14, LialoTheme.TEXT_GOLD, true))
	var act_vi := LoreCodexData.is_act_vi_unlocked(run_profile)
	var unlocked_lore: Array = run_profile.get("unlocked_lore", []) if run_profile.get("unlocked_lore", []) is Array else []
	for ch_d in LoreCodexData.CHARACTER_DOSSIERS:
		var cc := _make_codex_card(LialoTheme.BORDER_BRONZE)
		var cvb: VBoxContainer = cc[1]
		var ch_id := String(ch_d.get("id", ""))
		var cname := LialoI18n.tr_field(ch_d, "name_en", "name_cs", lang)
		var crole := LialoI18n.tr_field(ch_d, "role_en", "role_cs", lang)
		var rel := CharacterRelationshipSystem.get_relation(run_profile, ch_id)
		var aff := int(rel.get("affinity", 0))
		var duels := int(rel.get("duels", 0))
		var rel_tag := ""
		if duels > 0 or aff != 0:
			rel_tag = "  [%s: %+d]" % [CharacterRelationshipSystem.get_relationship_tier(aff, lang), aff]
		cvb.add_child(_make_wrap_label("%s — %s%s" % [cname, crole, rel_tag], 13, LialoTheme.TEXT_GOLD))
		var bio_t := LialoI18n.tr_field(ch_d, "bio_en", "bio_cs", lang)
		cvb.add_child(_make_wrap_label(bio_t, 12, LialoTheme.TEXT_IVORY))
		if act_vi or unlocked_lore.size() >= 6:
			var sec_prefix := LialoI18n.tr_text("Secret: ", "Tajemství: ", lang)
			cvb.add_child(_make_wrap_label(sec_prefix + LialoI18n.tr_field(ch_d, "secret_en", "secret_cs", lang), 11, LialoTheme.TEXT_MUTED))
		_tag_codex_card(cc[0], 2, "%s %s %s %s" % [ch_id, cname, crole, bio_t], String(ch_d.get("era_id", "")), true)
		container.add_child(cc[0])

func _populate_achievements_tab(container: VBoxContainer, run_profile: Dictionary, lang: String) -> void:
	var summary := AchievementManager.get_completion_summary(run_profile)
	var titles := AchievementManager.get_unlocked_titles(run_profile, lang)
	var eq_title := String(run_profile.get("equipped_title", "TITLE_WANDERER"))

	var sum_c := _make_codex_card(LialoTheme.BORDER_GOLD)
	var sum_vb: VBoxContainer = sum_c[1]
	sum_vb.add_child(_make_wrap_label(
		LialoI18n.tr_text("Achievements: %d / %d (%d%%)", "Úspěchy: %d / %d (%d%%)", lang) % [summary["unlocked"], summary["total"], summary["pct"]],
		15, LialoTheme.TEXT_GOLD, true
	))
	sum_vb.add_child(_make_wrap_label(
		LialoI18n.tr_text("Equip Cosmetic Title:", "Nasadit kosmetický titul:", lang),
		12, LialoTheme.TEXT_IVORY
	))
	var titles_flow := HFlowContainer.new()
	titles_flow.add_theme_constant_override("h_separation", 8)
	titles_flow.add_theme_constant_override("v_separation", 6)
	var title_btns: Array[Button] = []
	for t in titles:
		var tid := String(t.get("id", ""))
		var t_lbl := String(t.get("label", ""))
		var tb := Button.new()
		tb.text = ("* " + t_lbl) if tid == eq_title else t_lbl
		tb.set_meta("title_id", tid)
		tb.set_meta("raw_label", t_lbl)
		LialoTheme.apply_button(tb, LialoTheme.BORDER_GOLD_BRIGHT if tid == eq_title else LialoTheme.BORDER_BRONZE, true, 12, 6)
		title_btns.append(tb)
		tb.pressed.connect(func():
			run_profile["equipped_title"] = tid
			for b in title_btns:
				if is_instance_valid(b):
					var btid := String(b.get_meta("title_id", ""))
					var blbl := String(b.get_meta("raw_label", ""))
					var act := (btid == tid)
					b.text = ("* " + blbl) if act else blbl
					LialoTheme.apply_button(b, LialoTheme.BORDER_GOLD_BRIGHT if act else LialoTheme.BORDER_BRONZE, true, 12, 6)
			title_equipped.emit(tid)
		)
		titles_flow.add_child(tb)
	sum_vb.add_child(titles_flow)
	container.add_child(sum_c[0])

	for ach in AchievementManager.ACHIEVEMENTS:
		var aid := String(ach.get("id", ""))
		var done := AchievementManager.is_unlocked(run_profile, aid)
		var is_secret := bool(ach.get("secret", false))
		var ac := _make_codex_card(LialoTheme.BORDER_GOLD if done else Color(0.28, 0.23, 0.18, 0.7))
		var avb: VBoxContainer = ac[1]
		var prefix := "[✓] " if done else "[ ] "
		var atitle := LialoI18n.tr_field(ach, "title_en", "title_cs", lang)
		if atitle.is_empty():
			atitle = aid
		if is_secret and not done:
			atitle = LialoI18n.tr_text("Secret Achievement", "Tajný úspěch", lang)
		avb.add_child(_make_wrap_label(prefix + atitle, 13, LialoTheme.TEXT_GOLD if done else LialoTheme.TEXT_MUTED))
		var adesc := LialoI18n.tr_field(ach, "desc_en", "desc_cs", lang)
		if is_secret and not done:
			adesc = LialoI18n.tr_text("Condition remains hidden in the Chronicle.", "Podmínka zůstává skryta v Kronice.", lang)
		avb.add_child(_make_wrap_label(adesc, 12, LialoTheme.TEXT_IVORY if done else LialoTheme.TEXT_MUTED))
		var treward := LialoI18n.tr_field(ach, "reward_title_en", "reward_title_cs", lang)
		avb.add_child(_make_wrap_label(LialoI18n.tr_text("Title: ", "Titul: ", lang) + treward, 11, LialoTheme.CLASS_MERCHANT if done else LialoTheme.TEXT_MUTED))
		_tag_codex_card(ac[0], 3, "%s %s %s %s" % [aid, atitle, adesc, treward], String(ach.get("era_id", "")), done)
		container.add_child(ac[0])

func _tag_codex_card(card: PanelContainer, tab_i: int, search_blob: String, era_id: String, is_unlocked: bool) -> void:
	card.set_meta("codex_tab", tab_i)
	card.set_meta("codex_search_blob", search_blob.to_lower())
	card.set_meta("codex_era", era_id.to_lower())
	card.set_meta("codex_unlocked", is_unlocked)
	_filterable_cards.append(card)

func set_search_query(q: String) -> void:
	_search_query = q.strip_edges().to_lower()
	if is_instance_valid(_search_edit) and _search_edit.text != q:
		_search_edit.text = q
	_apply_codex_filters()

func set_era_filter(f: String) -> void:
	_era_filter = f.strip_edges().to_lower()
	if _era_filter.is_empty():
		_era_filter = "all"
	for fk in _filter_buttons.keys():
		var fb: Button = _filter_buttons[fk]
		if is_instance_valid(fb):
			var act := (String(fk) == _era_filter)
			LialoTheme.apply_button(fb, LialoTheme.BORDER_GOLD_BRIGHT if act else LialoTheme.BORDER_BRONZE, false, 11, 6)
	_apply_codex_filters()

func apply_filter(query: String, era_filter: String = "all") -> void:
	_search_query = query.strip_edges().to_lower()
	if is_instance_valid(_search_edit) and _search_edit.text != query:
		_search_edit.text = query
	var norm_era := era_filter.strip_edges().to_lower()
	if norm_era.is_empty() or norm_era == "all":
		norm_era = "all"
	set_era_filter(norm_era)

func get_visible_card_count(tab_idx: int = -1) -> int:
	var target_tab := _active_tab if tab_idx < 0 else tab_idx
	var cnt := 0
	for card in _filterable_cards:
		if is_instance_valid(card) and int(card.get_meta("codex_tab", -1)) == target_tab and card.visible:
			cnt += 1
	return cnt

func _apply_codex_filters() -> void:
	for card in _filterable_cards:
		if not is_instance_valid(card):
			continue
		var blob := String(card.get_meta("codex_search_blob", ""))
		var era_s := String(card.get_meta("codex_era", ""))
		var is_ul := bool(card.get_meta("codex_unlocked", true))
		var q_ok := _search_query.is_empty() or (_search_query in blob)
		var f_ok := true
		match _era_filter:
			"all", "":
				f_ok = true
			"unlocked":
				f_ok = is_ul
			"locked":
				f_ok = not is_ul
			_:
				f_ok = (era_s == _era_filter) or (_era_filter in blob)
		card.visible = q_ok and f_ok
	filter_changed.emit(_active_tab, _search_query, _era_filter)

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
	_filter_buttons.clear()
	_filterable_cards.clear()

	_populate_seals_legacy_body(run_profile, lang)
	var seal_nodes := get_children().duplicate()
	for sn in seal_nodes:
		remove_child(sn)

	# M5 QOL: Persistent Codex Search Bar + Era/Unlock Filter Pills
	var filter_panel := PanelContainer.new()
	LialoTheme.apply_panel(filter_panel, LialoTheme.BG_WALNUT_DEEP, LialoTheme.BORDER_BRONZE, 1, 8, 10, 8)
	add_child(filter_panel)
	var fvb := VBoxContainer.new()
	fvb.add_theme_constant_override("separation", 6)
	filter_panel.add_child(fvb)

	_search_edit = LineEdit.new()
	_search_edit.name = "CodexSearchEdit"
	_search_edit.placeholder_text = LialoI18n.tr_text("Search lore, characters, factions, achievements...", "Hledat tradici, postavy, frakce, úspěchy...", lang)
	_search_edit.text = _search_query
	_search_edit.clear_button_enabled = true
	_search_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_search_edit.custom_minimum_size = Vector2(0, 32)
	_search_edit.text_changed.connect(func(nt: String) -> void: set_search_query(nt))
	fvb.add_child(_search_edit)

	var pill_flow := HFlowContainer.new()
	pill_flow.add_theme_constant_override("h_separation", 6)
	pill_flow.add_theme_constant_override("v_separation", 4)
	fvb.add_child(pill_flow)
	var filter_defs := [
		{"id": "all", "en": "All", "cs": "Vše"},
		{"id": "antika", "en": "Egypt", "cs": "Egypt"},
		{"id": "rim", "en": "Rome", "cs": "Řím"},
		{"id": "stredovek", "en": "Bohemia", "cs": "Čechy"},
		{"id": "objavy", "en": "Piracy", "cs": "Piráti"},
		{"id": "prohibicia", "en": "1929", "cs": "1929"},
		{"id": "act_vi", "en": "Act VI", "cs": "VI. akt"},
		{"id": "unlocked", "en": "Unlocked", "cs": "Odemčeno"},
		{"id": "locked", "en": "Locked", "cs": "Zamčeno"},
	]
	for fd in filter_defs:
		var fk := String(fd["id"])
		var pb := Button.new()
		pb.text = LialoI18n.tr_field(fd, "en", "cs", lang)
		pb.custom_minimum_size = Vector2(0, 26)
		LialoTheme.apply_button(pb, LialoTheme.BORDER_GOLD_BRIGHT if fk == _era_filter else LialoTheme.BORDER_BRONZE, false, 11, 6)
		var cap_fk := fk
		pb.pressed.connect(func() -> void: set_era_filter(cap_fk))
		pill_flow.add_child(pb)
		_filter_buttons[fk] = pb

	var tab_bar := HFlowContainer.new()
	tab_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tab_bar.add_theme_constant_override("h_separation", 8)
	tab_bar.add_theme_constant_override("v_separation", 6)
	add_child(tab_bar)

	var tab_labels := [
		LialoI18n.tr_text("Seals & Act VI", "Pečeti a VI. akt", lang),
		LialoI18n.tr_text("World Lore & Timeline", "Svět a časová osa", lang),
		LialoI18n.tr_text("Factions & Characters", "Frakce a postavy", lang),
		LialoI18n.tr_text("Achievements & Titles", "Úspěchy a tituly", lang),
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
	var act_vi_banner := LialoI18n.tr_text("THE SIXTH LOCKED DOOR — UNLOCKED", "ŠESTÉ ZAMČENÉ DVEŘE — ODEMČENO", lang) if act_vi else LialoI18n.tr_text("THE SIXTH LOCKED DOOR — SEALED", "ŠESTÉ ZAMČENÉ DVEŘE — ZAPEČETĚNO", lang)
	act_vb.add_child(_make_wrap_label(
		act_vi_banner,
		14, LialoTheme.TEXT_GOLD if act_vi else LialoTheme.TEXT_MUTED, true
	))
	var lore_cnt := LoreCodexData.get_unlocked_lore_count(run_profile)
	act_vb.add_child(_make_wrap_label(
		LialoI18n.tr_text("Break all 5 Seals OR collect %d/%d Lore Fragments to face The Unnamed Scribe.", "Prolomte všech 5 pečetí NEBO nasbírejte %d/%d útržků tradice pro střet s Bezejmenným písařem.", lang) % [lore_cnt, LoreCodexData.ACT_VI_LORE_THRESHOLD],
		12, LialoTheme.TEXT_IVORY
	))
	_tab_containers[0].add_child(act_c[0])
	for sn in seal_nodes:
		_tab_containers[0].add_child(sn)

	_populate_world_lore_tab(_tab_containers[1], run_profile, lang)
	_populate_factions_tab(_tab_containers[2], run_profile, lang)
	_populate_achievements_tab(_tab_containers[3], run_profile, lang)
	set_active_tab(_active_tab)
	_apply_codex_filters()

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
		btn.visible = COMICS_ENABLED
		btn.text = LialoI18n.tr_text("REPLAY EPILOGUE", "PŘEHRÁT EPILOG", lang) if unlocked else LialoI18n.tr_text("LOCKED IN CAMPAIGN", "ZAMČENO V KAMPANI", lang)
		btn.disabled = not unlocked
		btn.custom_minimum_size = Vector2(0, 30)
		var cap_cid: String = cid
		btn.pressed.connect(func(): replay_comic_requested.emit(cap_cid))
		evb.add_child(btn)
