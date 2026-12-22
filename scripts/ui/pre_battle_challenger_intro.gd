class_name PreBattleChallengerIntro
extends CanvasLayer
## Sleek Woodcut Renaissance animated pre-battle Challenger Medallion vignette.
## Displays opponent portrait, localized encounter metadata, boss/rule badges, and
## atmospheric whisper before transitioning into combat. Safe under Reduced Motion
## and headless CI (fires on_complete synchronously when DisplayServer is headless).

const LialoTheme := preload("res://scripts/ui/lialo_theme.gd")
const UiMotion := preload("res://scripts/ui/ui_motion.gd")
const LialoI18n := preload("res://scripts/core/lialo_i18n.gd")
const CampaignNarrativeDirector := preload("res://scripts/campaign/campaign_narrative_director.gd")

const WALNUT_BG := Color("#17110C")
const WALNUT_DEEP := Color("#100B07")
const PARCHMENT := Color("#F0E4CB")
const GOLD := Color("#D6A84C")
const GOLD_BRIGHT := Color("#FFE076")
const INK := Color("#120D08")
const BACKDROP_COLOR := Color(0.03, 0.02, 0.015, 0.72)

const FALLBACK_PORTRAIT_PATH := "res://assets/ui/suits/suit_cerven.png"
const FONT_DISPLAY_PATH := "res://assets/fonts/LialoDisplay.ttf"
const FONT_BODY_PATH := "res://assets/fonts/LialoBody.ttf"

const DUR_FADE_IN := 0.22
const DUR_HOLD := 0.68
const DUR_FADE_OUT := 0.25
const DUR_REDUCED_HOLD := 0.55

var _showing: bool = false
var _completed: bool = false
var _hold_indefinitely: bool = false
var _on_complete: Callable = Callable()
var _active_tween: Tween = null
var _pulse_tween: Tween = null

var _root: Control = null
var _backdrop: ColorRect = null
var _center: CenterContainer = null
var _card: PanelContainer = null
var _medallion_frame: _GoldMedallionFrame = null
var _portrait_clip: Panel = null
var _portrait_rect: TextureRect = null
var _vs_lbl: Label = null
var _city_lbl: Label = null
var _boss_pill: PanelContainer = null
var _boss_lbl: Label = null
var _opp_lbl: Label = null
var _rule_pill: PanelContainer = null
var _rule_lbl: Label = null
var _whisper_lbl: Label = null
var _hint_lbl: Label = null
var _ui_built: bool = false


func _init() -> void:
	layer = 88


func _ready() -> void:
	layer = 88
	_ensure_ui()
	if not _showing and is_instance_valid(_root):
		_root.visible = false


func is_showing() -> bool:
	return _showing


func show_challenger(era_id: String, enc_data: Dictionary, lang: String, on_complete: Callable = Callable()) -> void:
	_kill_tweens()
	_completed = false
	_hold_indefinitely = false
	_on_complete = on_complete

	if DisplayServer.get_name() == "headless":
		_showing = false
		_finish()
		return

	_ensure_ui()
	_populate(era_id, enc_data, lang)
	_showing = true
	_root.visible = true

	if not is_inside_tree():
		_card.modulate.a = 1.0
		_card.scale = Vector2.ONE
		_backdrop.modulate.a = 1.0
		_finish()
		return

	_card.pivot_offset = _card.size * 0.5
	if UiMotion.is_reduced_motion():
		_backdrop.modulate.a = 1.0
		_card.modulate.a = 1.0
		_card.scale = Vector2.ONE
		if is_instance_valid(_medallion_frame):
			_medallion_frame.pulse_amount = 0.0
			_medallion_frame.queue_redraw()
		_active_tween = create_tween()
		_active_tween.tween_interval(DUR_REDUCED_HOLD)
		_active_tween.tween_callback(_finish)
		return

	_backdrop.modulate.a = 0.0
	_card.modulate.a = 0.0
	_card.scale = Vector2(0.82, 0.82)
	if is_instance_valid(_medallion_frame):
		_medallion_frame.pulse_amount = 0.0
		_medallion_frame.queue_redraw()

	_active_tween = create_tween()
	_active_tween.set_parallel(true)
	_active_tween.tween_property(_backdrop, "modulate:a", 1.0, DUR_FADE_IN).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_active_tween.tween_property(_card, "modulate:a", 1.0, DUR_FADE_IN).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_active_tween.tween_property(_card, "scale", Vector2.ONE, DUR_FADE_IN + 0.04).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	_pulse_tween = create_tween()
	_pulse_tween.tween_method(func(v: float) -> void:
		if is_instance_valid(_medallion_frame):
			_medallion_frame.pulse_amount = v
			_medallion_frame.queue_redraw()
	, 0.0, 1.0, 0.34).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_pulse_tween.tween_method(func(v: float) -> void:
		if is_instance_valid(_medallion_frame):
			_medallion_frame.pulse_amount = v
			_medallion_frame.queue_redraw()
	, 1.0, 0.25, 0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	_active_tween.chain().tween_interval(DUR_HOLD)
	_active_tween.chain().set_parallel(true)
	_active_tween.tween_property(_backdrop, "modulate:a", 0.0, DUR_FADE_OUT).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_active_tween.tween_property(_card, "modulate:a", 0.0, DUR_FADE_OUT).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_active_tween.tween_property(_card, "scale", Vector2(0.96, 0.96), DUR_FADE_OUT).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_active_tween.chain().tween_callback(_finish)


func capture_preview(era_id: String, enc_data: Dictionary, lang: String = "en") -> void:
	_kill_tweens()
	_completed = false
	_hold_indefinitely = true
	_on_complete = Callable()
	_ensure_ui()
	_populate(era_id, enc_data, lang)
	_showing = true
	_root.visible = true
	_backdrop.modulate.a = 1.0
	_card.modulate.a = 1.0
	_card.scale = Vector2.ONE
	_card.pivot_offset = _card.size * 0.5
	if is_instance_valid(_medallion_frame):
		_medallion_frame.pulse_amount = 0.72
		_medallion_frame.queue_redraw()


func skip() -> void:
	if _completed:
		return
	_kill_tweens()
	_finish()


func _input(event: InputEvent) -> void:
	if not _showing or _completed:
		return
	var triggered := false
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and (mb.button_index == MOUSE_BUTTON_LEFT or mb.button_index == MOUSE_BUTTON_RIGHT):
			triggered = true
	elif event is InputEventKey:
		var ke := event as InputEventKey
		if ke.pressed and not ke.echo:
			if ke.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE]:
				triggered = true
	elif event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel"):
		triggered = true

	if triggered:
		var vp := get_viewport()
		if vp != null:
			vp.set_input_as_handled()
		skip()


func _finish() -> void:
	if _completed:
		return
	_completed = true
	_showing = false
	_hold_indefinitely = false
	_kill_tweens()
	if is_instance_valid(_root):
		_root.visible = false
	var cb := _on_complete
	_on_complete = Callable()
	if cb.is_valid():
		cb.call()


func _kill_tweens() -> void:
	if _active_tween != null and _active_tween.is_valid():
		_active_tween.kill()
	_active_tween = null
	if _pulse_tween != null and _pulse_tween.is_valid():
		_pulse_tween.kill()
	_pulse_tween = null


func _load_font(path: String) -> Font:
	if ResourceLoader.exists(path):
		var res := load(path)
		if res is Font:
			return res as Font
	return null


func _ensure_ui() -> void:
	if _ui_built and is_instance_valid(_root):
		return
	_ui_built = true

	var display_font := _load_font(FONT_DISPLAY_PATH)
	var body_font := _load_font(FONT_BODY_PATH)
	if display_font == null:
		display_font = LialoTheme.campaign_title_font()

	_root = Control.new()
	_root.name = "ChallengerIntroRoot"
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)

	_backdrop = ColorRect.new()
	_backdrop.name = "DimBackdrop"
	_backdrop.color = BACKDROP_COLOR
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(_backdrop)

	_center = CenterContainer.new()
	_center.name = "MedallionCenter"
	_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_center)

	_card = PanelContainer.new()
	_card.name = "ChallengerCard"
	_card.custom_minimum_size = Vector2(460, 440)
	_card.mouse_filter = Control.MOUSE_FILTER_STOP
	LialoTheme.apply_panel(_card, WALNUT_BG, GOLD, 2, 16, 26, 22)
	_center.add_child(_card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	_card.add_child(vb)

	# Top monogram & optional Boss badge row
	var top_hb := HBoxContainer.new()
	top_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	top_hb.add_theme_constant_override("separation", 10)
	vb.add_child(top_hb)

	_vs_lbl = Label.new()
	_vs_lbl.name = "VsMonogram"
	_vs_lbl.text = "— VS —"
	_vs_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if display_font != null:
		_vs_lbl.add_theme_font_override("font", display_font)
	_vs_lbl.add_theme_font_size_override("font_size", 18)
	_vs_lbl.add_theme_color_override("font_color", GOLD)
	_vs_lbl.add_theme_color_override("font_shadow_color", INK)
	_vs_lbl.add_theme_constant_override("shadow_offset_y", 2)
	top_hb.add_child(_vs_lbl)

	_boss_pill = PanelContainer.new()
	_boss_pill.name = "BossBadgePill"
	_boss_pill.visible = false
	_boss_pill.add_theme_stylebox_override("panel", LialoTheme.make_pill_style(Color(0.28, 0.08, 0.06, 0.96), GOLD_BRIGHT, 6, 10, 3))
	top_hb.add_child(_boss_pill)

	_boss_lbl = Label.new()
	_boss_lbl.name = "BossBadgeLabel"
	_boss_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if display_font != null:
		_boss_lbl.add_theme_font_override("font", display_font)
	_boss_lbl.add_theme_font_size_override("font_size", 13)
	_boss_lbl.add_theme_color_override("font_color", GOLD_BRIGHT)
	_boss_pill.add_child(_boss_lbl)

	# Circular Antique-Gold Portrait Medallion
	var med_center := CenterContainer.new()
	med_center.custom_minimum_size = Vector2(216, 216)
	vb.add_child(med_center)

	_medallion_frame = _GoldMedallionFrame.new()
	_medallion_frame.name = "MedallionGoldFrame"
	_medallion_frame.custom_minimum_size = Vector2(210, 210)
	_medallion_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	med_center.add_child(_medallion_frame)

	var inner_center := CenterContainer.new()
	inner_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	inner_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_medallion_frame.add_child(inner_center)

	_portrait_clip = Panel.new()
	_portrait_clip.name = "PortraitClipCircle"
	_portrait_clip.custom_minimum_size = Vector2(172, 172)
	_portrait_clip.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	_portrait_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var clip_sb := StyleBoxFlat.new()
	clip_sb.bg_color = WALNUT_DEEP
	clip_sb.set_corner_radius_all(86)
	_portrait_clip.add_theme_stylebox_override("panel", clip_sb)
	inner_center.add_child(_portrait_clip)

	var portrait_bg := ColorRect.new()
	portrait_bg.color = Color(0.11, 0.08, 0.05, 1.0)
	portrait_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	portrait_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait_clip.add_child(portrait_bg)

	_portrait_rect = TextureRect.new()
	_portrait_rect.name = "OpponentPortrait"
	_portrait_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_portrait_rect.offset_left = 4.0
	_portrait_rect.offset_top = 6.0
	_portrait_rect.offset_right = -4.0
	_portrait_rect.offset_bottom = 14.0
	_portrait_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_portrait_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait_clip.add_child(_portrait_rect)

	# City / Encounter Title
	_city_lbl = Label.new()
	_city_lbl.name = "CityTitleLabel"
	_city_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_city_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if display_font != null:
		_city_lbl.add_theme_font_override("font", display_font)
	_city_lbl.add_theme_font_size_override("font_size", 26)
	_city_lbl.add_theme_color_override("font_color", GOLD_BRIGHT)
	_city_lbl.add_theme_color_override("font_shadow_color", INK)
	_city_lbl.add_theme_constant_override("shadow_offset_y", 2)
	vb.add_child(_city_lbl)

	# Opponent Name
	_opp_lbl = Label.new()
	_opp_lbl.name = "OpponentNameLabel"
	_opp_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_opp_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if body_font != null:
		_opp_lbl.add_theme_font_override("font", body_font)
	_opp_lbl.add_theme_font_size_override("font_size", 18)
	_opp_lbl.add_theme_color_override("font_color", PARCHMENT)
	_opp_lbl.add_theme_color_override("font_shadow_color", INK)
	_opp_lbl.add_theme_constant_override("shadow_offset_y", 1)
	vb.add_child(_opp_lbl)

	# Active Encounter Rule Badge
	_rule_pill = PanelContainer.new()
	_rule_pill.name = "RuleBadgePill"
	_rule_pill.visible = false
	_rule_pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rule_pill.add_theme_stylebox_override("panel", LialoTheme.make_pill_style(WALNUT_DEEP, GOLD, 8, 14, 6))
	vb.add_child(_rule_pill)

	_rule_lbl = Label.new()
	_rule_lbl.name = "RuleBadgeLabel"
	_rule_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rule_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rule_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rule_lbl.custom_minimum_size = Vector2(360, 0)
	if body_font != null:
		_rule_lbl.add_theme_font_override("font", body_font)
	_rule_lbl.add_theme_font_size_override("font_size", 13)
	_rule_lbl.add_theme_color_override("font_color", GOLD)
	_rule_pill.add_child(_rule_lbl)

	# Short Atmospheric Line (Whisper / Flavor)
	_whisper_lbl = Label.new()
	_whisper_lbl.name = "WhisperLabel"
	_whisper_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_whisper_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_whisper_lbl.visible = false
	if body_font != null:
		_whisper_lbl.add_theme_font_override("font", body_font)
	_whisper_lbl.add_theme_font_size_override("font_size", 13)
	_whisper_lbl.add_theme_color_override("font_color", Color(0.84, 0.78, 0.66, 0.92))
	vb.add_child(_whisper_lbl)

	# Footer Hint
	_hint_lbl = Label.new()
	_hint_lbl.name = "ClickHintLabel"
	_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if body_font != null:
		_hint_lbl.add_theme_font_override("font", body_font)
	_hint_lbl.add_theme_font_size_override("font_size", 12)
	_hint_lbl.add_theme_color_override("font_color", Color(0.84, 0.66, 0.30, 0.85))
	vb.add_child(_hint_lbl)


func _populate(era_id: String, enc_data: Dictionary, lang: String) -> void:
	var city := LialoI18n.tr_field(enc_data, "city_name", "city_name_cs", lang)
	if city.is_empty():
		city = LialoI18n.tr_field(enc_data, "city_en", "city_cs", lang)
	if city.is_empty():
		city = String(enc_data.get("id", ""))
	_city_lbl.text = city

	var opp := LialoI18n.tr_field(enc_data, "stage_name", "stage_name_cs", lang)
	if opp.is_empty():
		opp = LialoI18n.tr_field(enc_data, "opponent_en", "opponent_cs", lang)
	_opp_lbl.text = opp
	_opp_lbl.visible = not opp.is_empty()

	var is_boss := bool(enc_data.get("is_boss", false)) or String(enc_data.get("encounter_type", "")).to_upper() == "BOSS"
	_boss_pill.visible = is_boss
	if is_boss:
		_boss_lbl.text = LialoI18n.tr_text("[BOSS]", "[VŮDCE]", lang)

	var rule_txt := LialoI18n.tr_field(enc_data, "modifier_label", "modifier_label_cs", lang)
	if rule_txt.is_empty():
		rule_txt = LialoI18n.tr_field(enc_data, "rule_short", "rule_short_cs", lang)
	if rule_txt.is_empty():
		rule_txt = LialoI18n.tr_field(enc_data, "boss_desc", "boss_desc_cs", lang)
	rule_txt = rule_txt.strip_edges()
	_rule_pill.visible = not rule_txt.is_empty()
	_rule_lbl.text = rule_txt

	var whisper := LialoI18n.tr_field(enc_data, "whisper", "whisper_cs", lang).strip_edges()
	if whisper.is_empty():
		whisper = LialoI18n.tr_field(enc_data, "flavor", "flavor_cs", lang).strip_edges()
	if whisper.is_empty():
		whisper = CampaignNarrativeDirector.get_encounter_whisper(era_id, String(enc_data.get("id", "")), lang).strip_edges()
	_whisper_lbl.visible = not whisper.is_empty()
	_whisper_lbl.text = whisper

	_hint_lbl.text = LialoI18n.tr_text("Click to Battle", "Klikni pro souboj", lang)
	_portrait_rect.texture = _load_portrait_texture(enc_data)


func _load_portrait_texture(enc_data: Dictionary) -> Texture2D:
	var candidates: Array[String] = []
	for key in ["char_25d_id", "char_id", "portrait_id", "id"]:
		var cid := String(enc_data.get(key, "")).strip_edges()
		if not cid.is_empty():
			candidates.append("res://assets/characters/25d/%s_body.png" % cid)
			candidates.append("res://assets/characters/%s.png" % cid)
	candidates.append(FALLBACK_PORTRAIT_PATH)

	for path in candidates:
		if ResourceLoader.exists(path) or FileAccess.file_exists(path):
			var tex := load(path)
			if tex is Texture2D:
				return tex as Texture2D
	return null


class _GoldMedallionFrame extends Control:
	var pulse_amount: float = 0.0

	func _draw() -> void:
		var c := size * 0.5
		var base_r := minf(size.x, size.y) * 0.5 - 6.0
		var gold := Color("#D6A84C")
		var gold_hi := Color("#FFE076")
		var ink := Color("#120D08")

		# Soft pulse halo outside the ring
		if pulse_amount > 0.01:
			var halo_col := Color(gold_hi.r, gold_hi.g, gold_hi.b, 0.28 * pulse_amount)
			draw_arc(c, base_r + 4.0 + pulse_amount * 4.0, 0.0, TAU, 64, halo_col, 4.0, true)

		# Dark ink outer border for woodcut crispness
		draw_circle(c, base_r + 2.0, ink)
		draw_circle(c, base_r, Color("#241910"))

		# Engraved radial tick marks between outer and inner gold rings
		for i in range(24):
			var ang := float(i) * (TAU / 24.0)
			var dir := Vector2(cos(ang), sin(ang))
			var inner := base_r - 12.0 if (i % 6 == 0) else base_r - 8.5
			var w := 2.0 if (i % 6 == 0) else 1.0
			draw_line(c + dir * inner, c + dir * (base_r - 1.5), gold.darkened(0.18), w, true)

		# Double antique-gold rings
		draw_arc(c, base_r, 0.0, TAU, 64, gold_hi.lerp(gold, 0.4), 3.0, true)
		draw_arc(c, base_r - 13.0, 0.0, TAU, 64, gold, 2.5, true)
		draw_arc(c, base_r - 15.5, 0.0, TAU, 64, ink, 1.5, true)
