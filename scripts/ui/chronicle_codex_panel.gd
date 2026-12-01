class_name ChronicleCodexPanel
extends VBoxContainer

## M5: Chronicle Codex Widget embedded at the top of the Chronicle Gallery.
## Displays all 5 Seals medallions, Dawn vs Throne story alignment meter, and the 3 Endings tracker.

signal replay_comic_requested(comic_id: String)

const Catalog := preload("res://scripts/lialo_catalog.gd")
const StoryData := preload("res://scripts/campaign/campaign_story_data.gd")
const Icons := preload("res://scripts/ui/lialo_icons.gd")


func _init() -> void:
	add_theme_constant_override("separation", 12)


func _make_card_sb(bg: Color, border: Color, bw: int = 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb


func _suit_to_icon(suit_id: String) -> String:
	match suit_id:
		"GULA": return "bell"
		"ZALUD": return "acorn"
		"CERVEN": return "heart"
		"ZELEN": return "leaves"
	return "hourglass"


func populate(run_profile: Dictionary, lang: String) -> void:
	for ch in get_children():
		ch.queue_free()

	var is_cs: bool = (lang == "cs")
	var font_disp: Font = load("res://assets/fonts/LialoDisplay.ttf") as Font if ResourceLoader.exists("res://assets/fonts/LialoDisplay.ttf") else ThemeDB.fallback_font
	var font_body: Font = load("res://assets/fonts/LialoBody.ttf") as Font if ResourceLoader.exists("res://assets/fonts/LialoBody.ttf") else ThemeDB.fallback_font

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
		num_l.text = "#%d %s" % [int(seal.get("idx", 1)), ("ZLOMENA" if is_cs else "BROKEN") if broken else ("ZAPEČETĚNA" if is_cs else "SEALED")]
		num_l.add_theme_font_override("font", font_disp)
		num_l.add_theme_font_size_override("font_size", 11)
		num_l.add_theme_color_override("font_color", Color(1.0, 0.88, 0.40) if broken else Color(0.62, 0.60, 0.64))
		top_r.add_child(num_l)
		mvb.add_child(top_r)

		var nm_l := Label.new()
		nm_l.text = str(seal.get("name_cs" if is_cs else "name_en", ""))
		nm_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nm_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nm_l.add_theme_font_override("font", font_body)
		nm_l.add_theme_font_size_override("font_size", 12)
		nm_l.add_theme_color_override("font_color", Color(0.96, 0.92, 0.84) if broken else Color(0.66, 0.64, 0.66))
		mvb.add_child(nm_l)

		var kp_l := Label.new()
		kp_l.text = str(seal.get("keeper_cs" if is_cs else "keeper_en", ""))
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
	dawn_lbl.text = ("%s: %d" % ["ÚSVIT (Theodorik)" if is_cs else "DAWN (Theodoric)", dawn_cnt])
	dawn_lbl.add_theme_font_override("font", font_disp)
	dawn_lbl.add_theme_font_size_override("font_size", 13)
	dawn_lbl.add_theme_color_override("font_color", Color(0.42, 0.94, 0.86))
	ahb.add_child(dawn_lbl)

	var mid_lbl := Label.new()
	mid_lbl.text = "•  " + ("VOLBY KAMPANĚ" if is_cs else "CAMPAIGN PATH") + "  •"
	mid_lbl.add_theme_font_override("font", font_body)
	mid_lbl.add_theme_font_size_override("font_size", 12)
	mid_lbl.add_theme_color_override("font_color", Color(0.86, 0.80, 0.68))
	ahb.add_child(mid_lbl)

	var thr_lbl := Label.new()
	thr_lbl.text = ("%s: %d" % ["TRŮN (Krčmář)" if is_cs else "THRONE (Keeper)", throne_cnt])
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

		var ehb := Icons.make_icon_label_row(str(ed["icon"]), str(ed["cs" if is_cs else "en"]), 16, 13, ecol if unlocked else Color(0.58, 0.56, 0.60))
		evb.add_child(ehb)

		var btn := Button.new()
		btn.text = ("PŘEHRÁT EPILOG" if is_cs else "REPLAY EPILOGUE") if unlocked else ("ZAMČENO V KAMPANI" if is_cs else "LOCKED IN CAMPAIGN")
		btn.disabled = not unlocked
		btn.custom_minimum_size = Vector2(0, 30)
		var cap_cid: String = cid
		btn.pressed.connect(func(): replay_comic_requested.emit(cap_cid))
		evb.add_child(btn)
