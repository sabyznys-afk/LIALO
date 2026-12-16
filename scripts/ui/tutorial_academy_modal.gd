class_name TutorialAcademyModal
extends CanvasLayer
## Interactive Onboarding Hub & First-Time New Player Choice Modal for LIALO v0.4.3.
## Lets players launch, replay, or skip any of the 4 progressive interactive tutorial lessons.

signal lesson_selected(lesson_id: String)
signal skip_tutorials_requested()
signal closed()

const LialoTheme := preload("res://scripts/ui/lialo_theme.gd")
const LialoIcons := preload("res://scripts/ui/lialo_icons.gd")
const TutorialDirector := preload("res://scripts/tutorial/tutorial_director.gd")
const UiMotion := preload("res://scripts/ui/ui_motion.gd")
const Toon := preload("res://scripts/toon_style.gd")

const THEODORIC_HEAD_PATH := "res://assets/characters/25d_multi/theodoric/L2_head.png"

var _root: Control
var _dim: ColorRect
var _panel: PanelContainer
var _cards_box: VBoxContainer
var _seal_trail_hb: HBoxContainer
var _mentor_quote_lbl: Label
var _progress_lbl: Label
var _header_sub_lbl: Label
var _title_lbl: Label
var _skip_btn: Button
var _close_btn: Button
var _lang: String = "en"
var _profile: Dictionary = {}
var _first_time_campaign_prompt: bool = false


func _ready() -> void:
	layer = 94
	visible = false
	_build_ui()


func _build_ui() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)

	_dim = ColorRect.new()
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.color = Color(0.02, 0.015, 0.012, 0.80)
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(_dim)

	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	cc.mouse_filter = Control.MOUSE_FILTER_PASS
	_root.add_child(cc)

	_panel = PanelContainer.new()
	_panel.name = "TutorialAcademyPanel"
	_panel.custom_minimum_size = Vector2(780, 560)
	var st := LialoTheme.make_panel_style(LialoTheme.BG_WALNUT_DEEP, LialoTheme.BORDER_GOLD, 3, 14, 24, 20)
	_panel.add_theme_stylebox_override("panel", st)
	cc.add_child(_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	_panel.add_child(vb)

	var top_hb := HBoxContainer.new()
	top_hb.add_theme_constant_override("separation", 12)
	vb.add_child(top_hb)

	var portrait_frame := PanelContainer.new()
	portrait_frame.custom_minimum_size = Vector2(62, 62)
	portrait_frame.add_theme_stylebox_override("panel", LialoTheme.make_panel_style(Color(0.11, 0.08, 0.05, 0.96), LialoTheme.BORDER_GOLD, 2, 10, 4, 4))
	var head_tex := Toon.tex(THEODORIC_HEAD_PATH)
	if head_tex != null:
		var head_atlas := AtlasTexture.new()
		head_atlas.atlas = head_tex
		var tw_h := float(head_tex.get_width())
		var th_h := float(head_tex.get_height())
		head_atlas.region = Rect2(tw_h * 0.19, th_h * 0.05, tw_h * 0.62, th_h * 0.48)
		var tr := TextureRect.new()
		tr.texture = head_atlas
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.custom_minimum_size = Vector2(54, 54)
		portrait_frame.add_child(tr)
	else:
		portrait_frame.add_child(LialoIcons.make_icon_rect("help", 28, LialoTheme.TEXT_GOLD))
	top_hb.add_child(portrait_frame)

	var title_vb := VBoxContainer.new()
	title_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_vb.add_theme_constant_override("separation", 2)
	top_hb.add_child(title_vb)

	_title_lbl = Label.new()
	LialoTheme.apply_label(_title_lbl, 22, LialoTheme.TEXT_GOLD, true, 4)
	title_vb.add_child(_title_lbl)

	_header_sub_lbl = Label.new()
	_header_sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	LialoTheme.apply_label(_header_sub_lbl, 13, LialoTheme.TEXT_MUTED, false, 2)
	title_vb.add_child(_header_sub_lbl)

	_mentor_quote_lbl = Label.new()
	_mentor_quote_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	LialoTheme.apply_label(_mentor_quote_lbl, 12, Color(0.95, 0.85, 0.56), false, 1)
	title_vb.add_child(_mentor_quote_lbl)

	_progress_lbl = Label.new()
	LialoTheme.apply_label(_progress_lbl, 14, Color(0.54, 0.96, 0.64), true, 2)
	top_hb.add_child(_progress_lbl)

	_seal_trail_hb = HBoxContainer.new()
	_seal_trail_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	_seal_trail_hb.add_theme_constant_override("separation", 8)
	vb.add_child(_seal_trail_hb)

	_cards_box = VBoxContainer.new()
	_cards_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_cards_box.add_theme_constant_override("separation", 10)
	vb.add_child(_cards_box)

	var foot_hb := HBoxContainer.new()
	foot_hb.add_theme_constant_override("separation", 12)
	vb.add_child(foot_hb)

	_skip_btn = Button.new()
	_skip_btn.name = "AcademySkipBtn"
	_skip_btn.custom_minimum_size = Vector2(240, 42)
	_skip_btn.add_theme_font_override("font", LialoTheme.display_font())
	_skip_btn.add_theme_font_size_override("font_size", 13)
	_skip_btn.add_theme_color_override("font_color", LialoTheme.TEXT_MUTED)
	_skip_btn.add_theme_stylebox_override("normal", LialoTheme.make_panel_style(LialoTheme.BG_WALNUT, Color(0.56, 0.44, 0.28), 2, 8, 10, 6))
	UiMotion.attach_hover_lift(_skip_btn, 1.03)
	_skip_btn.pressed.connect(func() -> void:
		close_modal()
		skip_tutorials_requested.emit()
	)
	foot_hb.add_child(_skip_btn)

	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot_hb.add_child(sp)

	_close_btn = Button.new()
	_close_btn.name = "AcademyCloseBtn"
	_close_btn.custom_minimum_size = Vector2(150, 42)
	_close_btn.add_theme_font_override("font", LialoTheme.display_font())
	_close_btn.add_theme_font_size_override("font_size", 14)
	_close_btn.add_theme_color_override("font_color", LialoTheme.TEXT_IVORY)
	_close_btn.add_theme_stylebox_override("normal", LialoTheme.make_panel_style(LialoTheme.BG_WALNUT, LialoTheme.BORDER_GOLD, 2, 8, 10, 6))
	UiMotion.attach_hover_lift(_close_btn, 1.03)
	_close_btn.pressed.connect(func() -> void:
		close_modal()
		closed.emit()
	)
	foot_hb.add_child(_close_btn)


func open_academy(profile: Dictionary, lang: String, first_time_campaign: bool = false) -> void:
	_profile = profile
	_lang = lang
	_first_time_campaign_prompt = first_time_campaign
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	if is_instance_valid(_dim):
		_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_rebuild_contents()
	UiMotion.open_panel(_root, _panel)
	visible = true


func close_modal() -> void:
	if is_instance_valid(_root):
		_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if is_instance_valid(_dim):
		_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiMotion.close_panel(_root, _panel, func() -> void:
		visible = false
	)


func _rebuild_contents() -> void:
	if _first_time_campaign_prompt:
		_title_lbl.text = LialoI18n.tr_text("WELCOME TO THE TAVERN — TACTICAL ACADEMY", "VÍTEJ V KRČMĚ — ŠKOLA PRŠÍ", _lang)
		_header_sub_lbl.text = LialoI18n.tr_text("New to LIALO? Learn step-by-step in short interactive hands (+100 Fl total), or skip straight into the Campaign.", "Hraješ LIALO poprvé? Nauč se základy ve 4 krátkých interaktivních lekcích (+100 Fl), nebo skoč rovnou do Kampaně.", _lang)
		_skip_btn.text = LialoI18n.tr_text("Skip to Campaign (Veteran) ▸", "Přeskočit do Kampaně ▸", _lang)
	else:
		_title_lbl.text = LialoI18n.tr_text("THEODORIC'S ACADEMY — INTERACTIVE LESSONS", "THEODORIKOVA ŠKOLA — INTERAKTIVNÍ LEKCE", _lang)
		_header_sub_lbl.text = LialoI18n.tr_text("Master LIALO through hands-on gameplay at your own pace. Pick any lesson to play or replay.", "Osvoj si pravidla LIALO vlastním tempem hraním. Vyber libovolnou lekci ke spuštění či opakování.", _lang)
		_skip_btn.text = LialoI18n.tr_text("Mark Tutorials Optional", "Skrýt doporučení tutoriálu", _lang)

	_close_btn.text = LialoI18n.tr_text("Close", "Zavřít", _lang)
	var done_cnt := TutorialDirector.count_completed_lessons(_profile)
	_progress_lbl.text = LialoI18n.tr_text("%d / 4 Mastered", "%d / 4 Splněno", _lang) % done_cnt
	if is_instance_valid(_mentor_quote_lbl):
		_mentor_quote_lbl.text = LialoI18n.tr_text(
			"“One lantern, four short hands — learn the rhythm of the Seals at your own pace.”",
			"„Jedna lucerna, čtyři krátké partie — poznej rytmus Pečetí vlastním tempem.“",
			_lang
		)

	for ch in _cards_box.get_children():
		UiMotion.kill_tween(ch, "stagger_in")
		ch.queue_free()
	if is_instance_valid(_seal_trail_hb):
		for sch in _seal_trail_hb.get_children():
			sch.queue_free()

	var catalog := TutorialDirector.get_lesson_catalog(_lang)
	var next_rec := TutorialDirector.get_next_recommended_lesson(_profile)

	if is_instance_valid(_seal_trail_hb):
		for si in range(catalog.size()):
			var s_item: Dictionary = catalog[si]
			var s_lid := str(s_item["id"])
			var s_done := TutorialDirector.is_lesson_completed(_profile, s_lid)
			var s_rec := (s_lid == next_rec) and not s_done
			var pip := Label.new()
			pip.text = ("✓ %d" % (si + 1)) if s_done else (("★ %d" % (si + 1)) if s_rec else ("• %d" % (si + 1)))
			LialoTheme.apply_label(pip, 12, Color(0.56, 0.96, 0.66) if s_done else (LialoTheme.TEXT_GOLD if s_rec else LialoTheme.TEXT_MUTED), s_done or s_rec, 1)
			var pip_pan := PanelContainer.new()
			pip_pan.add_theme_stylebox_override("panel", LialoTheme.make_pill_style(
				Color(0.11, 0.19, 0.12, 0.92) if s_done else (Color(0.22, 0.16, 0.08, 0.95) if s_rec else Color(0.10, 0.08, 0.06, 0.85)),
				Color(0.42, 0.84, 0.52) if s_done else (LialoTheme.BORDER_GOLD if s_rec else Color(0.38, 0.30, 0.22)),
				8, 10, 3
			))
			pip_pan.add_child(pip)
			_seal_trail_hb.add_child(pip_pan)
			if si < catalog.size() - 1:
				var conn := Label.new()
				conn.text = "━━▸"
				LialoTheme.apply_label(conn, 11, Color(0.76, 0.60, 0.28) if s_done else Color(0.42, 0.34, 0.24), false, 0)
				_seal_trail_hb.add_child(conn)

	for item in catalog:
		var lid := str(item["id"])
		var is_done := TutorialDirector.is_lesson_completed(_profile, lid)
		var is_rec := (lid == next_rec) and not is_done

		var card := PanelContainer.new()
		var bg := Color(0.10, 0.17, 0.11, 0.94) if is_done else (Color(0.20, 0.14, 0.08, 0.96) if is_rec else LialoTheme.BG_WALNUT)
		var bd := Color(0.42, 0.84, 0.52) if is_done else (LialoTheme.BORDER_GOLD if is_rec else Color(0.46, 0.36, 0.24))
		card.add_theme_stylebox_override("panel", LialoTheme.make_panel_style(bg, bd, 2, 10, 14, 10))
		_cards_box.add_child(card)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		card.add_child(row)

		var ic_name := "check" if is_done else ("cards" if lid == "TUT_4_FIRST_DECK" else "sword")
		row.add_child(LialoIcons.make_icon_rect(ic_name, 26, bd))

		var info_vb := VBoxContainer.new()
		info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_vb.add_theme_constant_override("separation", 3)
		row.add_child(info_vb)

		var t_hb := HBoxContainer.new()
		t_hb.add_theme_constant_override("separation", 8)
		info_vb.add_child(t_hb)

		var lt := Label.new()
		lt.text = str(item["title"])
		LialoTheme.apply_label(lt, 16, LialoTheme.TEXT_GOLD if is_rec else (Color(0.66, 0.98, 0.72) if is_done else LialoTheme.TEXT_IVORY), true, 2)
		t_hb.add_child(lt)

		var tag_lbl := Label.new()
		if is_done:
			tag_lbl.text = LialoI18n.tr_text("✓ Completed", "✓ Splněno", _lang)
			LialoTheme.apply_label(tag_lbl, 12, Color(0.54, 0.96, 0.64), true, 1)
		elif is_rec:
			tag_lbl.text = LialoI18n.tr_text("★ Recommended • +%d Fl", "★ Doporučeno • +%d Fl", _lang) % int(item["reward_gold"])
			LialoTheme.apply_label(tag_lbl, 12, Color(1.0, 0.88, 0.42), true, 1)
		else:
			var raw_dur := str(item["duration"])
			var dur_str := raw_dur.replace("~", LialoI18n.tr_text("~", "cca ", _lang))
			tag_lbl.text = LialoI18n.tr_text("+%d Fl • %s", "+%d Fl • %s", _lang) % [int(item["reward_gold"]), dur_str]
			LialoTheme.apply_label(tag_lbl, 12, LialoTheme.TEXT_MUTED, false, 1)
		t_hb.add_child(tag_lbl)

		var sub := Label.new()
		sub.text = str(item["subtitle"])
		sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		LialoTheme.apply_label(sub, 13, LialoTheme.TEXT_MUTED, false, 1)
		info_vb.add_child(sub)

		var play_b := Button.new()
		play_b.name = "LessonBtn_" + lid
		play_b.custom_minimum_size = Vector2(148, 42)
		play_b.text = LialoI18n.tr_text("Replay ▸", "Opakovat ▸", _lang) if is_done else (LialoI18n.tr_text("Start Lesson ▸", "Spustit lekci ▸", _lang) if is_rec else LialoI18n.tr_text("Play ▸", "Hrát ▸", _lang))
		play_b.add_theme_font_override("font", LialoTheme.display_font())
		play_b.add_theme_font_size_override("font_size", 14)
		play_b.add_theme_color_override("font_color", LialoTheme.TEXT_GOLD if is_rec else LialoTheme.TEXT_IVORY)
		play_b.add_theme_stylebox_override("normal", LialoTheme.make_panel_style(
			Color(0.24, 0.16, 0.08, 0.98) if is_rec else Color(0.14, 0.18, 0.14, 0.94),
			LialoTheme.BORDER_GOLD if is_rec else Color(0.45, 0.65, 0.45), 2, 8, 8, 6
		))
		UiMotion.attach_hover_lift(play_b, 1.04)
		if is_rec:
			UiMotion.pulse_gold_glow(play_b, "rec_glow")
		play_b.pressed.connect(func() -> void:
			close_modal()
			lesson_selected.emit(lid)
		)
		row.add_child(play_b)
	UiMotion.stagger_children_in(_cards_box, 0.05, 10.0)
