class_name DeckBuilderPanel
extends Control
## LIALO v0.4.3 — Intuitive 3-Pillar Tavern Deck Forge (Campaign + Practice + Multiplayer)
## Left Workspace : Available Cards & Category Builder (Search + Unlock/Class Filters + 5 Clean Steps)
## Right Inspector: Selected Card Guide (Plain-Language) + Current Deck Summary (Validity & Class Bars) + Deck Strategy (Synergies)
## Top Strip      : Step Tabs + Suggested Beginner Presets + Test Deck in Practice Duel + Guided Tutorial 4

signal deck_changed(profile: Dictionary)
signal sfx_requested(sfx_name: String)
signal explain_card_requested(card_key: String, is_power: bool)
signal tutorial_completed()
signal practice_duel_requested()
signal close_requested()
signal open_collection_requested()

const Catalog := preload("res://scripts/lialo_catalog.gd")
const Toon := preload("res://scripts/toon_style.gd")
const LialoIcons := preload("res://scripts/ui/lialo_icons.gd")
const LialoTheme := preload("res://scripts/ui/lialo_theme.gd")
const BankaiFxScript := preload("res://scripts/battle/bankai_fx.gd")
const CampaignStopProfiles := preload("res://scripts/campaign/campaign_stop_profiles.gd")
const TutorialDirector := preload("res://scripts/tutorial/tutorial_director.gd")
const UiMotion := preload("res://scripts/ui/ui_motion.gd")

const SUITS := [
	{"id": "CERVEN", "icon": "heart",  "en": "Hearts", "cs": "Červený", "col": Color(0.92, 0.28, 0.30)},
	{"id": "ZELEN",  "icon": "leaves", "en": "Leaves", "cs": "Zelený",  "col": Color(0.28, 0.80, 0.50)},
	{"id": "ZALUD",  "icon": "acorn",  "en": "Acorns", "cs": "Žaludy",  "col": Color(0.88, 0.66, 0.32)},
	{"id": "GULA",   "icon": "bell",   "en": "Bells",  "cs": "Kule",    "col": Color(0.98, 0.64, 0.24)},
]
const RANKS := ["7", "8", "9", "10", "D", "H", "K", "E"]
const CLASS_CYCLE_RANKS := ["7", "8", "9", "10", "D", "H", "K", "E"]
const CLASS_CYCLE := ["NORMAL", "KNIGHT", "MAGE", "THIEF", "MERCHANT"]

const CARD_BACKS := [
	{"id": "klasic",     "en": "Classic Leather", "cs": "Klasická kůže",     "tex": "res://assets/table/deck_back_klasic.png",     "col": Color(0.85, 0.68, 0.30)},
	{"id": "antika",     "en": "Pharaoh's Vault", "cs": "Faraonův poklad",   "tex": "res://assets/table/deck_back_antika.png",     "col": Color(0.96, 0.74, 0.26)},
	{"id": "rim",        "en": "Legion's Aegis",  "cs": "Štít legie",        "tex": "res://assets/table/deck_back_rim.png",        "col": Color(0.91, 0.44, 0.32)},
	{"id": "stredovek",  "en": "Iron Crown",      "cs": "Železná koruna",    "tex": "res://assets/table/deck_back_stredovek.png",  "col": Color(0.58, 0.83, 0.69)},
	{"id": "objavy",     "en": "Corsair's Grip",  "cs": "Korzárův stisk",    "tex": "res://assets/table/deck_back_objavy.png",     "col": Color(0.30, 0.78, 0.94)},
]

const BUILD_ICONS := {
	"GUILLOTINE_ACES": "dagger",
	"MIRROR_MONARCH": "crown",
	"CHAOS_JESTER": "dice",
	"MISTBLADE_DUELIST": "mist",
}

const DECK_CLASSES := [
	{"id": "KNIGHT",   "icon": "shield", "en": "Knight",   "cs": "Rytíř",  "desc_en": "Builds protective Shields on play & blocks rival damage.", "desc_cs": "Nabíjí ochranné Štíty a blokuje poškození od soupeře."},
	{"id": "MAGE",     "icon": "bolt",   "en": "Mage",     "cs": "Mág",    "desc_en": "Charges arcane Multiplier for explosive combo finishes.", "desc_cs": "Nabíjí magický násobič pro silná komba."},
	{"id": "THIEF",    "icon": "dagger", "en": "Thief",    "cs": "Zloděj", "desc_en": "Drains rival tempo & steals resources on hit.", "desc_cs": "Vysává soupeřovo tempo a krade zdroje při zásahu."},
	{"id": "MERCHANT", "icon": "coin",   "en": "Merchant", "cs": "Kupec",  "desc_en": "Generates bonus Florins for Shop relics & upgrades.", "desc_cs": "Vydělává bonusové zlaťáky do Obchodu a na relikvie."},
	{"id": "BALANCED", "icon": "cards",  "en": "Balanced", "cs": "Vyvážený","desc_en": "Even mix of all 4 Classes across your Royal cards.", "desc_cs": "Vyvážený mix všech 4 tříd napříč klíčovými kartami."},
]

const SEAL_PRESETS := [
	{"id": "ROYAL_ACES",    "en": "Four Aces",     "cs": "Čtyři Esa",      "cards": ["CERVEN_E", "ZALUD_E", "ZELEN_E", "GULA_E"]},
	{"id": "CROWN_COURT",   "en": "Four Kings",    "cs": "Čtyři Králové",  "cards": ["CERVEN_K", "GULA_K", "ZELEN_K", "ZALUD_K"]},
	{"id": "LUCKY_SEVENS",  "en": "Four Sevens",   "cs": "Čtyři Sedmy",    "cards": ["CERVEN_7", "GULA_7", "ZELEN_7", "ZALUD_7"]},
]

const BEGINNER_PRESETS := [
	{
		"id": "PRESET_SHIELD_DRAW",
		"name_en": "Balanced Shield & Draw",
		"name_cs": "Štít & Zásoba karet",
		"build_id": "MISTBLADE_DUELIST",
		"editions": {"CERVEN_D": "KNIGHT", "ZALUD_D": "KNIGHT", "CERVEN_10": "MERCHANT", "ZELEN_9": "MAGE"},
		"powers": ["SPEC_SHIELD", "SPEC_ORACLE", "SPEC_CHRONOS"],
		"why_en": "Knights charge defensive Shields while Oracle and Ten keep your hand healthy without needing risky gambles.",
		"why_cs": "Rytíři nabíjejí ochranné Štíty, zatímco Věštcovo oko a Desítka drží ruku plnou bez zbytečného risku.",
	},
	{
		"id": "PRESET_COMBO_BURST",
		"name_en": "Combo Burst",
		"name_cs": "Kombo Výbuch",
		"build_id": "GUILLOTINE_ACES",
		"editions": {"CERVEN_8": "MAGE", "ZELEN_8": "MAGE", "CERVEN_E": "THIEF", "ZALUD_E": "THIEF"},
		"powers": ["SPEC_STORM", "SPEC_MIRROR", "SPEC_MAGNET"],
		"why_en": "Stacks Eights and Aces for multiplied Combo-Slams while Thief tempo keeps the opponent stunned or draining.",
		"why_cs": "Skládá Osmičky a Esa do silných Kombo úderů a Zloděj udržuje soupeře pod tlakem.",
	},
	{
		"id": "PRESET_GOLD_RELIC",
		"name_en": "Gold & Relic Tempo",
		"name_cs": "Zlato & Relikvie",
		"build_id": "MIRROR_MONARCH",
		"editions": {"GULA_10": "MERCHANT", "CERVEN_10": "MERCHANT", "GULA_K": "KNIGHT", "CERVEN_H": "THIEF"},
		"powers": ["SPEC_MIDAS", "SPEC_VAMPIRE", "SPEC_CROWN"],
		"why_en": "Generates Florins early for Shop upgrades while Vampire & Royal Decree keep Court & Chalice pressure steady.",
		"why_cs": "Vydělává zlaťáky už v prvním kole pro nákupy v Obchodě a drží tlak s Upírem a Královským glejtem.",
	},
]

const COL_WALNUT_BG := Color(0.085, 0.060, 0.044, 0.96)
const COL_WALNUT_CARD := Color(0.125, 0.088, 0.062, 0.95)
const COL_WALNUT_DEEP := Color(0.058, 0.042, 0.032, 0.96)
const COL_GOLD_BORDER := Color(0.84, 0.66, 0.30, 0.90)
const COL_GOLD_TEXT := Color(1.0, 0.88, 0.46)
const COL_PARCHMENT := Color(0.94, 0.89, 0.78)
const COL_PARCHMENT_DIM := Color(0.76, 0.70, 0.58)

var _profile: Dictionary = {}
var _lang: String = "en"
var _mp_mode: bool = false
var _font_disp: Font
var _font_body: Font
var _card_cache: Dictionary = {}
var _table_cache: Dictionary = {}

var _current_step: int = 0
var _step_dir: int = 1
var _power_class_filter: String = "ALL"
var _unlock_filter: String = "ALL"
var _search_query: String = ""
var _bg_fx: Control
var _content_vb: VBoxContainer
var _step_body_wrap: Control
var _step_tween: Tween
var _active_step_scroll: ScrollContainer
var _saved_scroll_by_step: Dictionary = {}
var _last_built_step: int = -1
var _editing_seal_slot: int = -1
var _flash_seal_slot: int = -1
var _bounce_relic_id: String = ""
var _flip_back_id: String = ""
var _pop_card_key: String = ""
var _save_flare_pending: bool = false
var _bankai_fx_preview: BankaiFxScript
var _deck_name_edit: LineEdit
var _search_edit: LineEdit
var _status_toast: Label

var _selected_guide: Dictionary = {}
var _guide_box: VBoxContainer

var _fx_time: float = 0.0
var _fx_col: Color = Color(0.88, 0.68, 0.28)
var _fx_target_col: Color = Color(0.88, 0.68, 0.28)
var _tut_done_flags: Array[bool] = [false, false, false, false, false]
var _interactive_tut_active: bool = false
var _interactive_tut_step: int = 0
var _lesson4_active: bool = false
var _lesson4_dir: TutorialDirector = null
var _lesson4_hint_on: bool = false
var _lesson4_paused: bool = false
var _lesson4_feedback_text: String = ""
var _spirko_celebrate_t: float = 0.0
var _spirko_avatar: Control
var _motes: Array[Dictionary] = []
var _relic_pivots: Array[Node3D] = []
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_ensure_chrome_built()


func _ensure_chrome_built() -> void:
	if is_instance_valid(_content_vb):
		return
	_rng.randomize()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	custom_minimum_size = Vector2(0, 620)
	_font_disp = LialoTheme.display_font()
	_font_body = LialoTheme.body_font()

	for _i in range(28):
		_motes.append({
			"x": _rng.randf(),
			"y": _rng.randf(),
			"spd": _rng.randf_range(0.025, 0.075),
			"sz": _rng.randf_range(1.6, 3.6),
			"ph": _rng.randf_range(0.0, TAU),
		})

	_bg_fx = Control.new()
	_bg_fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bg_fx.draw.connect(_draw_animated_bg)
	add_child(_bg_fx)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 10)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_top", 6)
	margin.add_theme_constant_override("margin_bottom", 8)
	add_child(margin)

	_content_vb = VBoxContainer.new()
	_content_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content_vb.add_theme_constant_override("separation", 8)
	margin.add_child(_content_vb)


func setup_builder(prof: Dictionary, lang: String = "en", card_face_cache: Dictionary = {}, mp_mode: bool = false) -> void:
	_ensure_chrome_built()
	_profile = prof
	_lang = lang
	_mp_mode = mp_mode
	_card_cache = card_face_cache
	_editing_seal_slot = -1
	_sanitize_local_loadout()
	if _selected_guide.is_empty():
		_select_card_for_guide("CERVEN_10", false, "card", false)
	_rebuild_ui()


func start_interactive_tutorial(lang: String = "en") -> void:
	_lang = lang
	_interactive_tut_active = true
	_interactive_tut_step = 0
	_lesson4_active = false
	_current_step = 0
	_rebuild_ui()


func start_guided_lesson_4(lang: String = "en") -> void:
	_lang = lang
	_lesson4_active = true
	_interactive_tut_active = false
	_lesson4_hint_on = false
	_lesson4_paused = false
	_lesson4_feedback_text = ""
	if _lesson4_dir == null:
		_lesson4_dir = TutorialDirector.new()
	_lesson4_dir.start_lesson("TUT_4_FIRST_DECK")
	_current_step = 0
	_rebuild_ui()


func _can_perform_lesson4_action(act: String) -> bool:
	if not _lesson4_active or _lesson4_dir == null:
		return true
	if _lesson4_paused:
		_lesson4_feedback_text = _tr("Lesson 4 is paused — click Resume to continue.", "Lekce 4 je pozastavena — klikni na Obnovit.")
		_rebuild_ui(false)
		return false
	var chk := _lesson4_dir.validate_attempt({"action": act}, _lang)
	if bool(chk.get("accepted", false)):
		return true
	var spam := bool(chk.get("suppressed_spam", false))
	if not spam:
		sfx_requested.emit("error")
	_lesson4_feedback_text = str(chk.get("nudge_body", ""))
	if _lesson4_dir.hint_shown:
		_lesson4_hint_on = true
	if not spam:
		_rebuild_ui(false)
	return false


func _notify_lesson4_action(act: String) -> void:
	if not _lesson4_active or _lesson4_dir == null or _lesson4_paused:
		return
	var chk := _lesson4_dir.validate_attempt({"action": act}, _lang)
	if bool(chk.get("accepted", false)) and bool(chk.get("advances_step", true)):
		_lesson4_dir.current_step_idx += 1
		_lesson4_hint_on = false
		_lesson4_feedback_text = ""
		_spirko_celebrate_t = 1.0
		if _lesson4_dir.current_step_idx == 1:
			_current_step = 1
		elif _lesson4_dir.current_step_idx == 2:
			_current_step = 2
		elif _lesson4_dir.current_step_idx >= _lesson4_dir.get_step_count():
			_lesson4_active = false
			TutorialDirector.mark_lesson_completed(_profile, "TUT_4_FIRST_DECK")
			_sync_and_save()
			tutorial_completed.emit()


func _skip_interactive_tutorial() -> void:
	_interactive_tut_active = false
	_lesson4_active = false
	_lesson4_paused = false
	_lesson4_feedback_text = ""
	_tut_done_flags = [true, true, true, true, true]
	_rebuild_ui()


func _tr(en: String, cs: String) -> String:
	return LialoI18n.tr_text(en, cs, _lang)


func _mark_tut_action(step_idx: int) -> void:
	if step_idx >= 0 and step_idx < _tut_done_flags.size():
		if not _tut_done_flags[step_idx]:
			_tut_done_flags[step_idx] = true
			_spirko_celebrate_t = 0.85


func _make_explain_mini_btn(card_key: String, is_power: bool) -> Button:
	var btn := Button.new()
	btn.text = "?"
	btn.tooltip_text = _tr("Inspect detailed rules", "Zobrazit detailní pravidla")
	btn.custom_minimum_size = Vector2(22, 22)
	btn.add_theme_font_override("font", _font_disp)
	btn.add_theme_font_size_override("font_size", 11)
	btn.add_theme_color_override("font_color", COL_GOLD_TEXT)
	btn.add_theme_stylebox_override("normal", _make_box_style(Color(0.14, 0.10, 0.06, 0.92), COL_GOLD_BORDER, 5, 2))
	var ck_cap := card_key
	var pwr_cap := is_power
	btn.pressed.connect(func():
		sfx_requested.emit("ui_click")
		explain_card_requested.emit(ck_cap, pwr_cap)
	)
	return btn


func _draw_spirko_2d(cv: Control) -> void:
	var sz := cv.size
	var cx := sz.x * 0.5
	var cy := sz.y * 0.52
	var col := Color(0.62, 0.90, 1.0)
	cv.draw_circle(Vector2(cx, cy), minf(sz.x, sz.y) * 0.44, Color(0.10, 0.16, 0.22, 0.85))
	cv.draw_arc(Vector2(cx, cy), minf(sz.x, sz.y) * 0.44, 0.0, TAU, 24, col, 2.0, true)
	cv.draw_circle(Vector2(cx - 5, cy - 3), 2.5, col)
	cv.draw_circle(Vector2(cx + 5, cy - 3), 2.5, col)
	cv.draw_arc(Vector2(cx, cy + 3), 5.0, 0.15, PI - 0.15, 10, col, 1.8, true)


func _process(delta: float) -> void:
	_fx_time += delta
	_fx_col = _fx_col.lerp(_fx_target_col, minf(1.0, delta * 3.5))
	if _spirko_celebrate_t > 0.0:
		_spirko_celebrate_t = maxf(0.0, _spirko_celebrate_t - delta)
		if is_instance_valid(_spirko_avatar):
			_spirko_avatar.queue_redraw()
	if is_instance_valid(_bg_fx) and not UiMotion.is_reduced_motion():
		_bg_fx.queue_redraw()
	if not _relic_pivots.is_empty():
		var spd := 0.2 if UiMotion.is_reduced_motion() else 0.9
		for piv in _relic_pivots:
			if is_instance_valid(piv):
				piv.rotation.y += delta * spd


func _draw_animated_bg() -> void:
	var sz := _bg_fx.size
	if sz.x < 10.0 or sz.y < 10.0:
		return
	_bg_fx.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.036, 0.028, 0.022, 0.97))
	var aura := Color(_fx_col.r, _fx_col.g, _fx_col.b, 0.065)
	_bg_fx.draw_circle(Vector2(sz.x * 0.35, sz.y * 0.28), maxf(sz.x, sz.y) * 0.36, aura)
	for m in _motes:
		var mx: float = fmod(float(m["x"]) + _fx_time * float(m["spd"]) * 0.12, 1.0) * sz.x
		var my: float = fmod(1.0 + float(m["y"]) - _fx_time * float(m["spd"]), 1.0) * sz.y
		var a: float = 0.08 + 0.14 * (0.5 + 0.5 * sin(_fx_time * 1.4 + float(m["ph"])))
		_bg_fx.draw_circle(Vector2(mx, my), float(m["sz"]), Color(_fx_col.r, _fx_col.g, _fx_col.b, a))


func _make_box_style(bg: Color, border: Color, rad: int = 10, pad: int = 10) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(rad)
	sb.set_content_margin_all(pad)
	return sb


func _get_card_tex(ck: String) -> Texture2D:
	if _card_cache.has(ck):
		return _card_cache[ck] as Texture2D
	var p := "res://assets/cards/%s.png" % ck
	var tex := Toon.tex(p)
	if tex:
		_card_cache[ck] = tex
	return tex


func _get_table_tex(path: String) -> Texture2D:
	if _table_cache.has(path):
		return _table_cache[path] as Texture2D
	var tex := Toon.tex(path)
	if tex:
		_table_cache[path] = tex
	return tex


func _strip_seal_prefix(raw_name: String) -> String:
	var s := raw_name.strip_edges()
	var idx := s.find(":")
	if idx > 0 and idx < 22:
		return s.substr(idx + 1).strip_edges()
	return s


func _sanitize_local_loadout() -> void:
	var raw_pc: Array = _profile.get("custom_cards", [])
	if raw_pc.is_empty() and _profile.get("mp_loadout") is Dictionary:
		raw_pc = (_profile["mp_loadout"] as Dictionary).get("power_cards", [])
	var clean_pc: Array = []
	var mythic_cnt := 0
	for pv in raw_pc:
		var pid := str(pv)
		if pid in clean_pc:
			continue
		var pdata := Catalog.get_power_card(pid)
		if pdata.is_empty():
			continue
		if str(pdata.get("rarity", "")).begins_with("Mythic"):
			if mythic_cnt >= 1:
				continue
			mythic_cnt += 1
		clean_pc.append(pid)
		if clean_pc.size() >= Catalog.MAX_POWER_CARDS:
			break
	_profile["custom_cards"] = clean_pc

	var raw_tr: Array = _profile.get("table_relics", [])
	var clean_tr: Array = []
	for tv in raw_tr:
		var tid := str(tv)
		if tid in clean_tr or Catalog.get_table_relic(tid).is_empty():
			continue
		clean_tr.append(tid)
		if clean_tr.size() >= 2:
			break
	_profile["table_relics"] = clean_tr

	var cur_b := Catalog.get_deck_build(str(_profile.get("selected_build_id", "GUILLOTINE_ACES")))
	var def_seal: Array = cur_b.get("default_bankai", ["CERVEN_E", "ZALUD_E", "ZELEN_E", "GULA_E"])
	var raw_seal: Array = _profile.get("bankai_combo", [])
	var clean_seal: Array = []
	for sv in raw_seal:
		var sk := str(sv)
		if sk != "" and clean_seal.size() < 4:
			clean_seal.append(sk)
	while clean_seal.size() < 4:
		clean_seal.append(str(def_seal[clean_seal.size() % def_seal.size()]))
	_profile["bankai_combo"] = clean_seal


func _sync_and_save() -> void:
	_sanitize_local_loadout()
	var sel_b := str(_profile.get("selected_build_id", "GUILLOTINE_ACES"))
	var b_combo: Array = _profile.get("bankai_combo", []).duplicate()
	var act_rel: Array = _profile.get("active_relics", []).duplicate()
	var tbl_rel: Array = _profile.get("table_relics", []).duplicate()
	var cust_pc: Array = _profile.get("custom_cards", []).duplicate()
	if not _profile.has("mp_loadout") or not (_profile["mp_loadout"] is Dictionary):
		_profile["mp_loadout"] = {}
	var mpl: Dictionary = _profile["mp_loadout"]
	mpl["archetype_id"] = sel_b
	mpl["bankai_combo"] = b_combo
	mpl["passive_relics"] = act_rel.slice(0, Catalog.MAX_ACTIVE_RELICS)
	mpl["table_relics"] = tbl_rel.slice(0, 2)
	mpl["power_cards"] = cust_pc.slice(0, Catalog.MAX_POWER_CARDS)
	mpl["sword_skin"] = str(_profile.get("equipped_sword", "SWORD_IRON"))
	Catalog.save_profile(_profile)
	deck_changed.emit(_profile)


func _attach_button_hover(btn: Control, hover_scale: float = 1.03) -> void:
	UiMotion.attach_hover_lift(btn, hover_scale)


func _attach_card_hover(card_ctrl: Control, tilt_rad: float = 0.030, lift_px: float = 5.0, hover_scale: float = 1.07) -> void:
	UiMotion.attach_card_tilt_hover(card_ctrl, tilt_rad, lift_px, hover_scale)


func _animate_btn_pop(ctrl: Control) -> void:
	UiMotion.pop_feedback(ctrl, 1.08)


func _animate_card_flip(ctrl: Control) -> void:
	UiMotion.flip_card(ctrl)


func _animate_relic_bounce(ctrl: Control) -> void:
	UiMotion.pop_feedback(ctrl, 1.10)


func _animate_seal_slot_pulse(ctrl: Control) -> void:
	UiMotion.pop_feedback(ctrl, 1.07)


func _animate_seal_flash(ctrl: Control) -> void:
	UiMotion.pop_feedback(ctrl, 1.12)


func _animate_save_flare(ctrl: Control) -> void:
	UiMotion.pop_feedback(ctrl, 1.05)


func _select_card_for_guide(key: String, is_power: bool, custom_kind: String = "card", from_user: bool = false) -> void:
	_selected_guide = {"key": key, "is_power": is_power, "kind": custom_kind}
	if is_instance_valid(_guide_box):
		_populate_selected_card_guide(_guide_box)
	if from_user and _lesson4_active and _lesson4_dir != null and _lesson4_dir.current_step_idx == 0:
		_notify_lesson4_action("card_inspected")
		call_deferred("_rebuild_ui", false)


func _apply_beginner_preset(preset: Dictionary) -> void:
	if not _can_perform_lesson4_action("preset_applied"):
		return
	sfx_requested.emit("ui_click")
	_profile["selected_build_id"] = str(preset.get("build_id", "GUILLOTINE_ACES"))
	_profile["selected_preset_id"] = str(preset.get("id", ""))
	var ce: Dictionary = (_profile.get("card_editions", {}) as Dictionary).duplicate()
	var ped: Dictionary = preset.get("editions", {})
	for k in ped.keys():
		ce[str(k)] = str(ped[k])
	_profile["card_editions"] = ce

	var equipped_pws: Array = []
	for pid in preset.get("powers", []):
		if Catalog.is_power_card_unlocked(_profile, str(pid)) and equipped_pws.size() < Catalog.MAX_POWER_CARDS:
			equipped_pws.append(str(pid))
	if equipped_pws.is_empty():
		for pc in Catalog.POWER_CARDS:
			var pc_d: Dictionary = pc
			if Catalog.is_power_card_unlocked(_profile, str(pc_d["id"])):
				equipped_pws.append(str(pc_d["id"]))
				if equipped_pws.size() >= Catalog.MAX_POWER_CARDS:
					break
	_profile["custom_cards"] = equipped_pws

	var bdata := Catalog.get_deck_build(str(_profile["selected_build_id"]))
	_profile["bankai_combo"] = (bdata.get("default_bankai", ["CERVEN_E", "ZALUD_E", "ZELEN_E", "GULA_E"]) as Array).duplicate()
	_save_flare_pending = true
	_notify_lesson4_action("preset_applied")
	_sync_and_save()
	_rebuild_ui(false)
	if is_instance_valid(_status_toast):
		_status_toast.text = "%s — %s" % [
			LialoI18n.tr_field(preset, "name_en", "name_cs", _lang),
			LialoI18n.tr_field(preset, "why_en", "why_cs", _lang),
		]


func _go_to_step(step_idx: int) -> void:
	var nxt := clampi(step_idx, 0, 4)
	_step_dir = 1 if nxt >= _current_step else -1
	_current_step = nxt
	_editing_seal_slot = -1
	_rebuild_ui(true)


func _rebuild_ui(animate_step: bool = false, _animate_guide: bool = false) -> void:
	_ensure_chrome_built()
	var same_step := (_last_built_step == _current_step)
	if is_instance_valid(_active_step_scroll) and same_step:
		_saved_scroll_by_step[_current_step] = _active_step_scroll.scroll_vertical
	_active_step_scroll = null
	for piv in _relic_pivots:
		if is_instance_valid(piv):
			piv.queue_free()
	_relic_pivots.clear()
	_guide_box = null
	for ch in _content_vb.get_children():
		ch.queue_free()

	var sel_build_id := str(_profile.get("selected_build_id", "GUILLOTINE_ACES"))
	var cur_build := Catalog.get_deck_build_loc(sel_build_id, _lang)
	_fx_target_col = cur_build.get("accent", Color(0.88, 0.68, 0.28))

	# 1. Guided Lesson 4 / Interactive Onboarding Banner
	if _lesson4_active and _lesson4_dir != null:
		var spec := _lesson4_dir.get_current_step_spec(_lang)
		var tut_pan := PanelContainer.new()
		tut_pan.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tut_pan.add_theme_stylebox_override("panel", _make_box_style(COL_WALNUT_BG, COL_GOLD_BORDER, 10, 10))
		_content_vb.add_child(tut_pan)

		var tvb := VBoxContainer.new()
		tvb.add_theme_constant_override("separation", 4)
		tut_pan.add_child(tvb)
		var thb := HBoxContainer.new()
		thb.add_theme_constant_override("separation", 8)
		tvb.add_child(thb)
		var t_badge := Label.new()
		t_badge.text = str(spec.get("badge", "LESSON 4"))
		t_badge.add_theme_font_override("font", _font_disp)
		t_badge.add_theme_font_size_override("font_size", 12)
		t_badge.add_theme_color_override("font_color", COL_GOLD_TEXT)
		thb.add_child(t_badge)
		var t_title := Label.new()
		t_title.text = str(spec.get("title", ""))
		t_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t_title.add_theme_font_override("font", _font_disp)
		t_title.add_theme_font_size_override("font_size", 14)
		t_title.add_theme_color_override("font_color", COL_GOLD_TEXT)
		thb.add_child(t_title)

		var th_btn := Button.new()
		th_btn.text = _tr("Show Hint", "Nápověda") if not _lesson4_hint_on else _tr("Hide Hint", "Skrýt tip")
		th_btn.custom_minimum_size = Vector2(96, 26)
		LialoTheme.apply_button(th_btn, LialoTheme.BORDER_GOLD, false, 11, 4)
		th_btn.pressed.connect(func():
			sfx_requested.emit("ui_click")
			_lesson4_hint_on = not _lesson4_hint_on
			_rebuild_ui()
		)
		thb.add_child(th_btn)

		var t_pause := Button.new()
		t_pause.name = "Lesson4PauseBtn"
		t_pause.text = _tr("Resume", "Obnovit") if _lesson4_paused else _tr("Pause", "Pauza")
		t_pause.custom_minimum_size = Vector2(78, 26)
		LialoTheme.apply_button(t_pause, LialoTheme.BORDER_BRONZE, false, 11, 4)
		t_pause.pressed.connect(func():
			sfx_requested.emit("ui_click")
			_lesson4_paused = not _lesson4_paused
			if _lesson4_dir != null:
				_lesson4_dir.paused = _lesson4_paused
			if not _lesson4_paused:
				_lesson4_feedback_text = ""
			_rebuild_ui()
		)
		thb.add_child(t_pause)

		var t_skip := Button.new()
		t_skip.text = _tr("Skip", "Přeskočit")
		t_skip.custom_minimum_size = Vector2(82, 26)
		LialoTheme.apply_button(t_skip, LialoTheme.BORDER_BRONZE, false, 11, 4)
		t_skip.pressed.connect(func():
			sfx_requested.emit("ui_click")
			_skip_interactive_tutorial()
		)
		thb.add_child(t_skip)

		var t_body := Label.new()
		var body_str := str(spec.get("prompt", "")) + (("\n✦ " + str(spec.get("hint", ""))) if _lesson4_hint_on else "")
		if _lesson4_paused:
			body_str = _tr("[Paused] ", "[Pozastaveno] ") + body_str
		t_body.text = body_str
		t_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t_body.add_theme_font_override("font", _font_body)
		t_body.add_theme_font_size_override("font_size", 12)
		t_body.add_theme_color_override("font_color", COL_PARCHMENT)
		tvb.add_child(t_body)

		if _lesson4_feedback_text != "":
			var t_fb := Label.new()
			t_fb.name = "Lesson4FeedbackLbl"
			t_fb.text = "▸ " + _lesson4_feedback_text
			t_fb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			t_fb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			t_fb.add_theme_font_override("font", _font_body)
			t_fb.add_theme_font_size_override("font_size", 12)
			t_fb.add_theme_color_override("font_color", Color(0.98, 0.78, 0.34))
			tvb.add_child(t_fb)

	# 2. Clean 5-Step Wizard Header + Stepper
	var nav_pan := PanelContainer.new()
	nav_pan.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nav_pan.add_theme_stylebox_override("panel", _make_box_style(COL_WALNUT_BG, COL_GOLD_BORDER, 10, 10))
	_content_vb.add_child(nav_pan)

	var nav_vb := VBoxContainer.new()
	nav_vb.add_theme_constant_override("separation", 8)
	nav_pan.add_child(nav_vb)

	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 8)
	nav_vb.add_child(top_bar)

	var wiz_title := Label.new()
	wiz_title.text = _tr("DECK WIZARD", "PRŮVODCE BALÍČKEM")
	wiz_title.add_theme_font_override("font", _font_disp)
	wiz_title.add_theme_font_size_override("font_size", 18)
	wiz_title.add_theme_color_override("font_color", COL_GOLD_TEXT)
	top_bar.add_child(wiz_title)

	var cls_id := str(_profile.get("selected_class_id", "BALANCED"))
	var pw_cnt: int = (_profile.get("custom_cards", []) as Array).size()
	var rel_cnt: int = (_profile.get("active_relics", []) as Array).size()
	var sum_lbl := Label.new()
	sum_lbl.text = "  •  %s  •  %s  •  %d/%d ⚡  •  %d/%d ✦" % [
		_strip_seal_prefix(str(cur_build.get("name", ""))),
		_localize_class_name(cls_id),
		pw_cnt, Catalog.MAX_POWER_CARDS,
		rel_cnt, Catalog.MAX_ACTIVE_RELICS,
	]
	sum_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sum_lbl.clip_text = true
	sum_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	sum_lbl.add_theme_font_override("font", _font_body)
	sum_lbl.add_theme_font_size_override("font_size", 13)
	sum_lbl.add_theme_color_override("font_color", COL_PARCHMENT_DIM)
	top_bar.add_child(sum_lbl)

	if not _mp_mode:
		var col_btn := Button.new()
		col_btn.text = _tr("Collection", "Kolekce")
		LialoIcons.apply_button_icon(col_btn, "scroll", 14)
		col_btn.custom_minimum_size = Vector2(104, 30)
		LialoTheme.apply_button(col_btn, LialoTheme.BORDER_BRONZE, false, 12, 4)
		col_btn.pressed.connect(func():
			sfx_requested.emit("ui_click")
			open_collection_requested.emit()
		)
		top_bar.add_child(col_btn)

	if not _mp_mode:
		var x_btn := Button.new()
		x_btn.text = "✕"
		x_btn.custom_minimum_size = Vector2(36, 30)
		LialoTheme.apply_button(x_btn, Color(0.84, 0.38, 0.34), false, 13, 4)
		x_btn.pressed.connect(func():
			sfx_requested.emit("ui_click")
			_sync_and_save()
			close_requested.emit()
		)
		top_bar.add_child(x_btn)

	var step_row := HBoxContainer.new()
	step_row.add_theme_constant_override("separation", 6)
	nav_vb.add_child(step_row)

	var step_defs := [
		{"id": 0, "icon": "crown",  "en": "1. Archetype",   "cs": "1. Archetyp"},
		{"id": 1, "icon": "shield", "en": "2. Class",       "cs": "2. Třída"},
		{"id": 2, "icon": "bolt",   "en": "3. Power Cards", "cs": "3. Power karty"},
		{"id": 3, "icon": "relic",  "en": "4. Relics",      "cs": "4. Relikvie"},
		{"id": 4, "icon": "seal",   "en": "5. Seal & Done", "cs": "5. Pečeť & Hotovo"},
	]
	for sd in step_defs:
		var sid: int = int(sd["id"])
		var active := (sid == _current_step)
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 36)
		btn.clip_text = true
		btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		btn.text = LialoI18n.tr_field(sd, "en", "cs", _lang)
		LialoIcons.apply_button_icon(btn, str(sd["icon"]), 14)
		btn.add_theme_font_override("font", _font_disp)
		btn.add_theme_font_size_override("font_size", 13)
		btn.add_theme_color_override("font_color", COL_GOLD_TEXT if active else COL_PARCHMENT)
		btn.add_theme_stylebox_override("normal", _make_box_style(
			Color(0.24, 0.16, 0.08, 0.98) if active else COL_WALNUT_DEEP,
			COL_GOLD_TEXT if active else Color(0.55, 0.42, 0.24, 0.85), 8, 5
		))
		_attach_button_hover(btn, 1.02)
		var sid_cap := sid
		btn.pressed.connect(func():
			sfx_requested.emit("ui_click")
			_go_to_step(sid_cap)
		)
		step_row.add_child(btn)

	# 3. Single-Column Active Wizard Step Workspace (clean ScrollContainer)
	var body_pan := PanelContainer.new()
	body_pan.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_pan.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_pan.add_theme_stylebox_override("panel", _make_box_style(COL_WALNUT_BG, Color(0.56, 0.43, 0.25, 0.85), 10, 4))
	_content_vb.add_child(body_pan)

	var body_margin := MarginContainer.new()
	body_margin.name = "StepBodyMargin"
	body_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_margin.add_theme_constant_override("margin_left", 16)
	body_margin.add_theme_constant_override("margin_right", 16)
	body_margin.add_theme_constant_override("margin_top", 12)
	body_margin.add_theme_constant_override("margin_bottom", 12)
	body_pan.add_child(body_margin)

	_step_body_wrap = VBoxContainer.new()
	_step_body_wrap.name = "StepBodyWrap"
	_step_body_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_step_body_wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	(_step_body_wrap as VBoxContainer).add_theme_constant_override("separation", 10)
	body_margin.add_child(_step_body_wrap)

	_populate_active_step(_step_body_wrap as VBoxContainer, sel_build_id, cur_build)
	_last_built_step = _current_step
	if same_step and is_instance_valid(_active_step_scroll):
		var saved_y := int(_saved_scroll_by_step.get(_current_step, 0))
		if saved_y > 0:
			call_deferred("_restore_step_scroll", _active_step_scroll, saved_y)

	if animate_step and not UiMotion.is_reduced_motion():
		UiMotion.transition_tab(_step_body_wrap, _step_dir)

	# 4. Bottom Wizard Navigation Bar
	var btm_pan := PanelContainer.new()
	btm_pan.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btm_pan.add_theme_stylebox_override("panel", _make_box_style(COL_WALNUT_DEEP, COL_GOLD_BORDER, 10, 8))
	_content_vb.add_child(btm_pan)

	var btm_hb := HBoxContainer.new()
	btm_hb.add_theme_constant_override("separation", 12)
	btm_pan.add_child(btm_hb)

	var prev_btn := Button.new()
	prev_btn.text = _tr("← Back", "← Zpět")
	prev_btn.custom_minimum_size = Vector2(130, 38)
	prev_btn.disabled = (_current_step <= 0)
	LialoTheme.apply_button(prev_btn, LialoTheme.BORDER_BRONZE, false, 14, 6)
	prev_btn.pressed.connect(func():
		sfx_requested.emit("ui_click")
		_go_to_step(_current_step - 1)
	)
	btm_hb.add_child(prev_btn)

	_status_toast = Label.new()
	_status_toast.text = _tr("Step %d of 5", "Krok %d z 5") % (_current_step + 1)
	_status_toast.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_toast.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_status_toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_toast.add_theme_font_override("font", _font_body)
	_status_toast.add_theme_font_size_override("font_size", 13)
	_status_toast.add_theme_color_override("font_color", COL_PARCHMENT)
	btm_hb.add_child(_status_toast)

	if not _mp_mode:
		var prac_btn := Button.new()
		prac_btn.name = "TestPracticeDuelBtn"
		prac_btn.text = _tr("⚔ Practice Duel", "⚔ Cvičný duel")
		prac_btn.custom_minimum_size = Vector2(170, 38)
		LialoTheme.apply_button(prac_btn, Color(0.38, 0.88, 0.56), true, 13, 6)
		prac_btn.pressed.connect(func():
			if not _can_perform_lesson4_action("practice_duel"):
				return
			sfx_requested.emit("ui_click")
			_sync_and_save()
			_notify_lesson4_action("practice_duel")
			practice_duel_requested.emit()
		)
		btm_hb.add_child(prac_btn)

	var next_btn := Button.new()
	if _current_step < 4:
		next_btn.text = _tr("Next →", "Další →")
		LialoTheme.apply_button(next_btn, LialoTheme.BORDER_GOLD_BRIGHT, true, 14, 6)
		next_btn.pressed.connect(func():
			sfx_requested.emit("ui_click")
			_go_to_step(_current_step + 1)
		)
	else:
		next_btn.text = _tr("✓ Save & Play", "✓ Uložit & Hrát")
		LialoTheme.apply_button(next_btn, Color(0.45, 0.94, 0.65), true, 14, 6)
		next_btn.pressed.connect(func():
			sfx_requested.emit("ui_click")
			_sync_and_save()
			close_requested.emit()
		)
	next_btn.custom_minimum_size = Vector2(160, 38)
	btm_hb.add_child(next_btn)


func _rebuild_step_content_only() -> void:
	if not is_instance_valid(_step_body_wrap):
		return
	var same_step := (_last_built_step == _current_step)
	if is_instance_valid(_active_step_scroll) and same_step:
		_saved_scroll_by_step[_current_step] = _active_step_scroll.scroll_vertical
	_active_step_scroll = null
	for ch in _step_body_wrap.get_children():
		ch.queue_free()
	var sel_build_id := str(_profile.get("selected_build_id", "GUILLOTINE_ACES"))
	var cur_build := Catalog.get_deck_build_loc(sel_build_id, _lang)
	_populate_active_step(_step_body_wrap as VBoxContainer, sel_build_id, cur_build)
	_last_built_step = _current_step
	if same_step and is_instance_valid(_active_step_scroll):
		var saved_y := int(_saved_scroll_by_step.get(_current_step, 0))
		if saved_y > 0:
			call_deferred("_restore_step_scroll", _active_step_scroll, saved_y)


func _restore_step_scroll(sc: ScrollContainer, y_val: int) -> void:
	if is_instance_valid(sc):
		sc.scroll_vertical = y_val


func _make_step_scroll() -> ScrollContainer:
	var sc := ScrollContainer.new()
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	sc.follow_focus = true
	sc.mouse_filter = Control.MOUSE_FILTER_PASS
	var vbar := sc.get_v_scroll_bar()
	if is_instance_valid(vbar):
		vbar.custom_minimum_size = Vector2(10, 0)
		vbar.mouse_filter = Control.MOUSE_FILTER_STOP
		var track_sb := StyleBoxFlat.new()
		track_sb.bg_color = Color(0.06, 0.042, 0.030, 0.92)
		track_sb.border_color = Color(0.36, 0.27, 0.16, 0.65)
		track_sb.set_border_width_all(1)
		track_sb.set_corner_radius_all(5)
		vbar.add_theme_stylebox_override("scroll", track_sb)

		var grab_sb := StyleBoxFlat.new()
		grab_sb.bg_color = Color(0.68, 0.52, 0.24, 0.85)
		grab_sb.set_corner_radius_all(5)
		vbar.add_theme_stylebox_override("grabber", grab_sb)

		var grab_hl := StyleBoxFlat.new()
		grab_hl.bg_color = Color(0.86, 0.68, 0.34, 0.95)
		grab_hl.set_corner_radius_all(5)
		vbar.add_theme_stylebox_override("grabber_highlight", grab_hl)

		var grab_pr := StyleBoxFlat.new()
		grab_pr.bg_color = Color(0.98, 0.82, 0.44, 1.0)
		grab_pr.set_corner_radius_all(5)
		vbar.add_theme_stylebox_override("grabber_pressed", grab_pr)
	_active_step_scroll = sc
	return sc


func _make_step_scroll_margin(sc: ScrollContainer) -> MarginContainer:
	var mc := MarginContainer.new()
	mc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mc.add_theme_constant_override("margin_left", 2)
	mc.add_theme_constant_override("margin_right", 10)
	mc.add_theme_constant_override("margin_top", 2)
	mc.add_theme_constant_override("margin_bottom", 4)
	sc.add_child(mc)
	return mc


func _populate_active_step(step_box: VBoxContainer, sel_build_id: String, cur_build: Dictionary) -> void:
	match _current_step:
		0:
			_build_step_0_archetype(step_box, sel_build_id)
		1:
			_build_step_1_deck_class(step_box, sel_build_id)
		2:
			_build_step_2_power_cards(step_box)
		3:
			_build_step_3_relics(step_box)
		_:
			_build_step_4_seal_and_finish(step_box, sel_build_id, cur_build)


func _populate_selected_card_guide(box: VBoxContainer) -> void:
	for ch in box.get_children():
		ch.queue_free()
	var hdr := Label.new()
	hdr.text = _tr("SELECTED CARD GUIDE", "PRŮVODCE VYBRANOU KARTOU")
	hdr.add_theme_font_override("font", _font_disp)
	hdr.add_theme_font_size_override("font_size", 12)
	hdr.add_theme_color_override("font_color", Color(0.60, 0.90, 0.98))
	box.add_child(hdr)

	var k := str(_selected_guide.get("key", "CERVEN_10"))
	var is_pwr := bool(_selected_guide.get("is_power", false))
	var kind := str(_selected_guide.get("kind", "card"))

	var title_txt := ""
	var what_txt := ""
	var when_txt := ""
	var syn_txt := ""
	var limit_txt := ""

	if kind == "relic":
		var rl := Catalog.get_relic_loc(k, _lang)
		var trl := Catalog.get_table_relic_loc(k, _lang)
		var info := rl if not rl.is_empty() else trl
		title_txt = str(info.get("name", k))
		what_txt = str(info.get("desc", ""))
		when_txt = _tr("Useful throughout every duel when its trigger or table activation applies.", "Pomáhá v každém souboji při splnění podmínky či aktivaci ze stolu.")
		syn_txt = _tr("Stacks with matching card classes (Mage / Knight / Thief / Merchant).", "Síla roste s odpovídajícími třídami karet (Mág / Rytíř / Zloděj / Kupec).")
		limit_txt = _tr("Limit: up to 2 Passive Relics and 2 3D Tabletop Relics equipped.", "Limit: max 2 Pasivní relikvie a 2 3D Relikvie na stůl.")
	elif is_pwr:
		var pc := Catalog.get_power_card_loc(k, _lang)
		title_txt = "%s (%d pts)" % [str(pc.get("name", k)), int(pc.get("pts", 15))]
		what_txt = str(pc.get("desc", pc.get("power_line", "")))
		when_txt = _tr("Wild Power Cards can break opponent suit locks or turn behind-score duels around.", "Divoké Mocné karty prolomí soupeřovu barvu nebo zvrátí prohraný stav.")
		syn_txt = _tr("Pairs with Seal Combos & Relic multipliers for huge scoring swings.", "Spojuje se s Kombo Pečetí a relikviemi pro obří bodové skoky.")
		limit_txt = _tr("Deck limit: max 3 Power Cards total (max 1 Mythic).", "Limit balíčku: max 3 Mocné karty celkem (max 1 Mýtická).")
	else:
		var parts := k.split("_")
		var rank_s := parts[1] if parts.size() >= 2 else "10"
		var ed := Catalog.normalize_card_class(str((_profile.get("card_editions", {}) as Dictionary).get(k, "NORMAL")))
		title_txt = "%s  [%s]" % [LialoTheme.format_card_id(k, _lang), ed]
		match rank_s:
			"7":
				what_txt = _tr("Forces rival to draw +2 cards unless countered by another 7.", "Nutí soupeře líznout +2 karty, pokud nemá další Sedmičku.")
				when_txt = _tr("Great for disrupting low-hand opponents before they shed their last card.", "Ideální pro zastavení soupeře, kterému zbývají poslední karty.")
			"8":
				what_txt = _tr("Chainable Combo card — stage multiple 8s together in hand to multiply points.", "Kombo karta — označ více Osmiček v ruce pro násobný bodový úder.")
				when_txt = _tr("Best saved until you hold 2 or more 8s for a Combo-Slam.", "Vyplatí se šetřit na dvojici či trojici pro Kombo-Úder.")
			"9":
				what_txt = _tr("Generates +1 Redraw and charges all Mage cards held in hand.", "Přidá +1 Výměnu (Redraw) a nabije všechny karty Mága v ruce.")
				when_txt = _tr("Hold Mages first, then play a 9 to amplify their scaling.", "Podrž Mágy v ruce a devítkou je nabij na vyšší hodnotu.")
			"10":
				what_txt = _tr("High base value card that mints +10 bonus Florins (Gold).", "Vysoká bodová karta, která rovnou vyrazí +10 Zlaťáků do měšce.")
				when_txt = _tr("Play early in Round 1/2 to fund stronger Shop upgrades.", "Hraj brzy v 1. či 2. kole pro více zlata v Obchodě.")
			"D":
				what_txt = _tr("Jack guards you with +1 defensive Shield segment against Heart damage.", "Spodek posílí tvou obranu ochranným Štítem proti zásahům Srdcí.")
				when_txt = _tr("Strong against Ace-heavy bosses or Heart Knockout threats.", "Skvělé proti bossům útočícím na Srdce.")
			"H":
				what_txt = _tr("Wild Queen — plays on any non-Seven card and lets you pick the new active Suit.", "Divoký Svršek — lze zahrát na cokoliv (mimo Sedmy) a zvolit novou barvu.")
				when_txt = _tr("Save to escape an enemy suit lock or line up your remaining hand.", "Šetři jako záchranu ze špatné barvy pro zbytek ruky.")
			"K":
				what_txt = _tr("Launches a King Challenge targeting Rival HP.", "Spouští Královskou výzvu s poškozením do Srdcí soupeře.")
				when_txt = _tr("Combines Heart pressure with suit control.", "Spojuje tlak na Srdce s kontrolou stolu.")
			"E":
				what_txt = _tr("Ace deals -2 Rival ♥ HP & stuns; 3 Aces at once is an instant Execution!", "Eso ubere -2 ♥ HP a omráčí; 3 Esa naráz znamenají okamžitou popravu!")
				when_txt = _tr("Stage two or three Aces together for decisive swings.", "Spoj více Es v ruce pro zničující úder.")
		var cls_note := _tr("Class: ", "Třída: ")
		match ed:
			"KNIGHT":
				cls_note += _tr("Knight (+1/3 Shield charge, blocks damage & opens Mist challenges)", "Rytíř (+1/3 nabití Štítu, kryje zranění a Mlha)")
			"MAGE":
				cls_note += _tr("Mage (gains scaling points per turn held in hand)", "Mág (nabíjí extra body každé kolo držení v ruce)")
			"THIEF":
				cls_note += _tr("Thief (siphons Rival points & disrupts tempo)", "Zloděj (odčerpává body soupeři a narušuje tempo)")
			"MERCHANT":
				cls_note += _tr("Merchant (mines bonus Gold on play)", "Kupec (těží bonusové zlaťáky při zahrání)")
			_:
				cls_note += _tr("Normal (balanced +4g reward). Click card on the left to reforge Class.", "Normální (+4g odměna). Kliknutím vlevo změníš Třídu.")
		syn_txt = cls_note
		limit_txt = _tr("You always start every duel with a legal 32-card base deck.", "Každý duel začínáš s platným základem 32 karet.")

	var t_lbl := Label.new()
	t_lbl.text = title_txt
	t_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t_lbl.add_theme_font_override("font", _font_disp)
	t_lbl.add_theme_font_size_override("font_size", 14)
	t_lbl.add_theme_color_override("font_color", COL_GOLD_TEXT)
	box.add_child(t_lbl)

	for row_pair in [
		[_tr("What it does: ", "Co dělá: "), what_txt],
		[_tr("When useful: ", "Kdy se hodí: "), when_txt],
		[_tr("Synergizes with: ", "Spolupracuje s: "), syn_txt],
		[_tr("Limit: ", "Limit: "), limit_txt],
	]:
		if str(row_pair[1]) == "":
			continue
		var rl := Label.new()
		rl.text = "%s%s" % [str(row_pair[0]), str(row_pair[1])]
		rl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rl.add_theme_font_override("font", _font_body)
		rl.add_theme_font_size_override("font_size", 11)
		rl.add_theme_color_override("font_color", COL_PARCHMENT)
		box.add_child(rl)


func _populate_current_deck_panel(box: VBoxContainer, cur_build: Dictionary) -> void:
	var pc_arr: Array = _profile.get("custom_cards", [])
	var tr_arr: Array = _profile.get("table_relics", [])
	var act_arr: Array = _profile.get("active_relics", [])
	var seal_arr: Array = _profile.get("bankai_combo", [])
	var ce: Dictionary = _profile.get("card_editions", {})

	var hdr_hb := HBoxContainer.new()
	box.add_child(hdr_hb)
	var hdr := Label.new()
	hdr.text = _tr("CURRENT DECK", "AKTUÁLNÍ BALÍČEK")
	hdr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_theme_font_override("font", _font_disp)
	hdr.add_theme_font_size_override("font_size", 12)
	hdr.add_theme_color_override("font_color", Color(0.55, 0.96, 0.68))
	hdr_hb.add_child(hdr)

	var valid_lbl := Label.new()
	valid_lbl.text = _tr("✓ Valid (32 + %d/3 Power)", "✓ Platný (32 + %d/3 Mocné)") % pc_arr.size()
	valid_lbl.add_theme_font_override("font", _font_disp)
	valid_lbl.add_theme_font_size_override("font_size", 11)
	valid_lbl.add_theme_color_override("font_color", Color(0.55, 0.96, 0.68))
	hdr_hb.add_child(valid_lbl)

	# Class distribution counts across 32 base cards
	var counts := {"NORMAL": 32, "KNIGHT": 0, "MAGE": 0, "THIEF": 0, "MERCHANT": 0}
	for s in SUITS:
		for r in RANKS:
			var ck := "%s_%s" % [str(s["id"]), r]
			var cls := Catalog.normalize_card_class(str(ce.get(ck, "NORMAL")))
			if cls != "NORMAL" and counts.has(cls):
				counts[cls] = int(counts[cls]) + 1
				counts["NORMAL"] = maxi(0, int(counts["NORMAL"]) - 1)

	var bar_txt := Label.new()
	bar_txt.text = "%s: %s  •  %s: %d  |  %s: %d  |  %s: %d  |  %s: %d  |  %s: %d" % [
		_tr("Archetype", "Archetyp"), _strip_seal_prefix(str(cur_build.get("name", ""))),
		_tr("Normal", "Norm."), int(counts["NORMAL"]),
		_tr("Knight", "Rytíř"), int(counts["KNIGHT"]),
		_tr("Mage", "Mág"), int(counts["MAGE"]),
		_tr("Thief", "Zloděj"), int(counts["THIEF"]),
		_tr("Merch.", "Kupec"), int(counts["MERCHANT"]),
	]
	bar_txt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bar_txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar_txt.add_theme_font_override("font", _font_body)
	bar_txt.add_theme_font_size_override("font_size", 11)
	bar_txt.add_theme_color_override("font_color", COL_PARCHMENT)
	box.add_child(bar_txt)

	var eq_txt := Label.new()
	eq_txt.text = _tr("Seal: %d/4   •   Passive Relics: %d/%d   •   Table Relics: %d/2", "Pečeť: %d/4   •   Pasivní relikvie: %d/%d   •   Relikvie na stůl: %d/2") % [
		seal_arr.size(), act_arr.size(), Catalog.MAX_ACTIVE_RELICS, tr_arr.size()
	]
	eq_txt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	eq_txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	eq_txt.add_theme_font_override("font", _font_body)
	eq_txt.add_theme_font_size_override("font_size", 11)
	eq_txt.add_theme_color_override("font_color", COL_PARCHMENT_DIM)
	box.add_child(eq_txt)


func _populate_deck_strategy_panel(box: VBoxContainer, cur_build: Dictionary) -> void:
	var hdr := Label.new()
	hdr.text = _tr("DECK STRATEGY & SYNERGY", "STRATEGIE BALÍČKU & SYNERGIE")
	hdr.add_theme_font_override("font", _font_disp)
	hdr.add_theme_font_size_override("font_size", 12)
	hdr.add_theme_color_override("font_color", COL_GOLD_TEXT)
	box.add_child(hdr)

	var syn := CampaignStopProfiles.get_deck_synergy_summary(_profile, _lang)
	var pc_arr: Array = _profile.get("custom_cards", [])
	var advice := _tr(
		"Gameplan: ",
		"Herní plán: "
	) + str(cur_build.get("desc", ""))
	if pc_arr.is_empty():
		advice += "\n" + _tr("Tip: Open Step 3 (Power Cards) or click a Beginner Build above to slot up to 3 Power Cards.", "Tip: Otevři Krok 3 (Mocné karty) nebo klikni na Doporučenou sestavu pro nasazení až 3 Mocných karet.")
	elif pc_arr.size() < Catalog.MAX_POWER_CARDS:
		advice += "\n" + (_tr("Room for %d more Power Card(s) in Step 3.", "Máš místo ještě na %d Mocné karty v Kroku 3.") % (Catalog.MAX_POWER_CARDS - pc_arr.size()))

	var syn_lbl := Label.new()
	syn_lbl.text = "%s\n%s" % [str(syn.get("tooltip", "")), advice]
	syn_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	syn_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	syn_lbl.add_theme_font_override("font", _font_body)
	syn_lbl.add_theme_font_size_override("font_size", 11)
	syn_lbl.add_theme_color_override("font_color", COL_PARCHMENT)
	box.add_child(syn_lbl)


func _build_step_0_archetype(parent: VBoxContainer, sel_build_id: String) -> void:
	var info := Label.new()
	info.text = _tr("Step 1/5 — Pick your Deck Archetype (defines your finisher & core bonus).", "Krok 1/5 — Vyber si Archetyp balíčku (určuje hlavní styl hry a finišer).")
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_theme_font_override("font", _font_body)
	info.add_theme_font_size_override("font_size", 14)
	info.add_theme_color_override("font_color", COL_PARCHMENT)
	parent.add_child(info)

	# Quick 1-click beginner presets strip with concise playstyle badges
	var pre_panel := PanelContainer.new()
	pre_panel.add_theme_stylebox_override("panel", _make_box_style(Color(0.09, 0.065, 0.046, 0.92), Color(0.55, 0.42, 0.24, 0.75), 8, 8))
	parent.add_child(pre_panel)
	var pre_vb := VBoxContainer.new()
	pre_vb.add_theme_constant_override("separation", 6)
	pre_panel.add_child(pre_vb)
	var pre_lbl := Label.new()
	pre_lbl.text = _tr("Quick Starter Presets (1-click sets Archetype, Class & 3 Power Cards):", "Rychlé startovní šablony (1 klik nastaví Archetyp, Třídu a 3 Mocné karty):")
	pre_lbl.add_theme_font_override("font", _font_disp)
	pre_lbl.add_theme_font_size_override("font_size", 12)
	pre_lbl.add_theme_color_override("font_color", COL_GOLD_TEXT)
	pre_vb.add_child(pre_lbl)
	var pre_hb := HBoxContainer.new()
	pre_hb.add_theme_constant_override("separation", 8)
	pre_vb.add_child(pre_hb)
	for pr in BEGINNER_PRESETS:
		var pr_btn := Button.new()
		pr_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pr_btn.custom_minimum_size = Vector2(0, 52)
		pr_btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var pr_name := LialoI18n.tr_field(pr, "name_en", "name_cs", _lang)
		var pr_why := LialoI18n.tr_field(pr, "why_en", "why_cs", _lang)
		var pr_pnames: Array[String] = []
		for pid in (pr.get("powers", []) as Array):
			var pdef := Catalog.get_power_card(str(pid))
			pr_pnames.append(LialoI18n.tr_field(pdef, "short", "short_cs", _lang) if not pdef.is_empty() else str(pid))
		pr_btn.text = "%s\n[%s]" % [pr_name, " • ".join(pr_pnames)]
		pr_btn.tooltip_text = "%s\n%s" % [pr_name, pr_why]
		LialoTheme.apply_button(pr_btn, LialoTheme.BORDER_BRONZE, false, 11, 6)
		var pr_cap: Dictionary = pr
		pr_btn.pressed.connect(func(): _apply_beginner_preset(pr_cap))
		pre_hb.add_child(pr_btn)

	var sc := _make_step_scroll()
	parent.add_child(sc)
	var sc_margin := _make_step_scroll_margin(sc)

	var body_vb := VBoxContainer.new()
	body_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_vb.add_theme_constant_override("separation", 12)
	sc_margin.add_child(body_vb)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	body_vb.add_child(grid)

	for bd_raw in Catalog.DECK_BUILDS:
		var bd_d: Dictionary = bd_raw
		var bid: String = str(bd_d.get("id", ""))
		var b_raw: Dictionary = Catalog.get_deck_build_loc(bid, _lang)
		var bname: String = _strip_seal_prefix(str(b_raw.get("name", bid)))
		var bdesc: String = str(b_raw.get("desc", ""))
		var is_sel: bool = (bid == sel_build_id)
		var bcol: Color = b_raw.get("accent", COL_GOLD_BORDER)
		var def_seal: Array = bd_d.get("default_bankai", [])
		var seal_txt := _tr("Grand Seal: %d cards", "Velká pečeť: %d karet") % def_seal.size()
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 124)
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.text = "%s%s\n%s\n\n%s" % [("✓ " if is_sel else ""), bname, bdesc, seal_txt]
		btn.tooltip_text = "%s — %s" % [bname, bdesc]
		LialoIcons.apply_button_icon(btn, str(BUILD_ICONS.get(bid, "crown")), 26)
		btn.add_theme_font_override("font", _font_body)
		btn.add_theme_font_size_override("font_size", 13)
		btn.add_theme_color_override("font_color", COL_GOLD_TEXT if is_sel else COL_PARCHMENT)
		btn.add_theme_stylebox_override("normal", _make_box_style(
			Color(0.22, 0.15, 0.08, 0.98) if is_sel else COL_WALNUT_DEEP,
			bcol if is_sel else Color(0.45, 0.35, 0.22, 0.8), 10, 12
		))
		_attach_button_hover(btn, 1.02)
		var bid_cap: String = bid
		btn.pressed.connect(func():
			sfx_requested.emit("ui_click")
			_profile["selected_build_id"] = bid_cap
			var bdata := Catalog.get_deck_build(bid_cap)
			_profile["bankai_combo"] = (bdata.get("default_bankai", ["CERVEN_E", "ZALUD_E", "ZELEN_E", "GULA_E"]) as Array).duplicate()
			_notify_lesson4_action("card_inspected")
			_notify_lesson4_action("preset_applied")
			_mark_tut_action(0)
			_sync_and_save()
			_rebuild_ui()
		)
		grid.add_child(btn)

	# Selected Build Dossier (eliminates empty vertical void and previews real loadout + Turn-1 plan)
	var cur_bd: Dictionary = Catalog.get_deck_build_loc(sel_build_id, _lang)
	var cur_accent: Color = cur_bd.get("accent", COL_GOLD_BORDER)
	var dossier := PanelContainer.new()
	dossier.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dossier.add_theme_stylebox_override("panel", _make_box_style(Color(0.082, 0.058, 0.042, 0.97), cur_accent, 10, 14))
	body_vb.add_child(dossier)

	var dos_vb := VBoxContainer.new()
	dos_vb.add_theme_constant_override("separation", 8)
	dossier.add_child(dos_vb)

	var dos_title := Label.new()
	dos_title.text = _tr("SELECTED LOADOUT DOSSIER — %s", "SOUHRN VÝBAVY — %s") % _strip_seal_prefix(str(cur_bd.get("name", sel_build_id))).to_upper()
	dos_title.add_theme_font_override("font", _font_disp)
	dos_title.add_theme_font_size_override("font_size", 14)
	dos_title.add_theme_color_override("font_color", COL_GOLD_TEXT)
	dos_vb.add_child(dos_title)

	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 16)
	cols.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dos_vb.add_child(cols)

	# Left column: Class, Grand Seal & Starter Relics
	var left_vb := VBoxContainer.new()
	left_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_vb.add_theme_constant_override("separation", 4)
	cols.add_child(left_vb)

	var cls_id := str(_profile.get("selected_class_id", "BALANCED"))
	var seal_arr: Array = _profile.get("bankai_combo", cur_bd.get("default_bankai", []))
	var act_relics: Array = _profile.get("active_relics", [])
	var r_names: Array[String] = []
	for rid in act_relics:
		var rdef := Catalog.get_relic(str(rid))
		r_names.append(LialoI18n.tr_field(rdef, "name", "name_cs", _lang) if not rdef.is_empty() else str(rid))
	var relic_line := (", ".join(r_names)) if not r_names.is_empty() else _tr("None equipped yet (Tavern Shop / Step 4)", "Zatím bez relikvie (Obchod / Krok 4)")

	var left_hdr := Label.new()
	left_hdr.text = _tr("Core Identity", "Základní sestava")
	left_hdr.add_theme_font_override("font", _font_disp)
	left_hdr.add_theme_font_size_override("font_size", 12)
	left_hdr.add_theme_color_override("font_color", cur_accent.lightened(0.25))
	left_vb.add_child(left_hdr)

	var left_txt := Label.new()
	left_txt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left_txt.text = _tr(
		"• Class Focus: %s\n• Grand Seal Combo: %s\n• Starter Relics: %s",
		"• Zaměření třídy: %s\n• Velká pečeť: %s\n• Relikvie: %s"
	) % [_localize_class_name(cls_id), ", ".join(seal_arr), relic_line]
	left_txt.add_theme_font_override("font", _font_body)
	left_txt.add_theme_font_size_override("font_size", 12)
	left_txt.add_theme_color_override("font_color", COL_PARCHMENT)
	left_vb.add_child(left_txt)

	# Right column: Equipped Power Cards & Turn-1 Gameplay Preview
	var right_vb := VBoxContainer.new()
	right_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_vb.add_theme_constant_override("separation", 4)
	cols.add_child(right_vb)

	var right_hdr := Label.new()
	right_hdr.text = _tr("Power Cards & Turn-1 Preview", "Mocné karty & První tah")
	right_hdr.add_theme_font_override("font", _font_disp)
	right_hdr.add_theme_font_size_override("font_size", 12)
	right_hdr.add_theme_color_override("font_color", cur_accent.lightened(0.25))
	right_vb.add_child(right_hdr)

	var pw_lines: Array[String] = []
	for pid in (_profile.get("custom_cards", []) as Array):
		var pdef := Catalog.get_power_card(str(pid))
		if pdef.is_empty():
			pw_lines.append("• %s" % str(pid))
		else:
			pw_lines.append("• %s — %s" % [LialoI18n.tr_field(pdef, "name", "name_cs", _lang), LialoI18n.tr_field(pdef, "power_line", "power_line_cs", _lang)])
	if pw_lines.is_empty():
		pw_lines.append(_tr("• No Power Cards slotted yet — pick a Quick Preset above or open Step 3.", "• Žádné Mocné karty — zvol šablonu výše nebo Krok 3."))

	var right_txt := Label.new()
	right_txt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var turn1_tip := _tr(
		"Turn-1 Play: Match suit/rank, or stage 2–3 matching cards (max 3 Aces / 4 Eights) for stacked effects & faster shedding.",
		"První tah: Shodni barvu/hodnotu, nebo spoj 2–3 stejné karty (max 3 Esa / 4 Osmičky) pro vrstvené efekty a rychlejší vyprázdnění ruky."
	)
	right_txt.text = "%s\n\n%s" % ["\n".join(pw_lines), turn1_tip]
	right_txt.add_theme_font_override("font", _font_body)
	right_txt.add_theme_font_size_override("font_size", 12)
	right_txt.add_theme_color_override("font_color", COL_PARCHMENT)
	right_vb.add_child(right_txt)


func _apply_deck_class(class_id: String) -> void:
	_profile["selected_class_id"] = class_id
	var cdict: Dictionary = {}
	var key_ranks := ["D", "H", "K", "E"]
	if class_id == "BALANCED":
		var cycle := ["KNIGHT", "MAGE", "THIEF", "MERCHANT"]
		for si in range(SUITS.size()):
			var sid := str(SUITS[si]["id"])
			for rk in key_ranks:
				cdict["%s_%s" % [sid, rk]] = cycle[si % cycle.size()]
	else:
		for su in SUITS:
			var sid := str(su["id"])
			for rk in key_ranks:
				cdict["%s_%s" % [sid, rk]] = class_id
	_profile["card_editions"] = cdict


func _localize_class_name(cls_id: String) -> String:
	for c in DECK_CLASSES:
		if str(c.get("id", "")) == cls_id:
			return _tr(str(c.get("en", cls_id)), str(c.get("cs", cls_id)))
	return cls_id


func _build_step_1_deck_class(parent: VBoxContainer, _sel_build_id: String) -> void:
	var note := Label.new()
	note.text = _tr("Step 2/5 — Choose one Class for your deck. It automatically empowers your Royal & Ace cards.", "Krok 2/5 — Vyber si jednu Třídu balíčku. Automaticky posílí tvoje figury a Esa.")
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_font_override("font", _font_body)
	note.add_theme_font_size_override("font_size", 14)
	note.add_theme_color_override("font_color", COL_PARCHMENT)
	parent.add_child(note)

	var sc := _make_step_scroll()
	parent.add_child(sc)
	var sc_margin := _make_step_scroll_margin(sc)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	sc_margin.add_child(grid)

	var cur_cls := str(_profile.get("selected_class_id", "BALANCED"))
	for dc in DECK_CLASSES:
		var cid := str(dc["id"])
		var is_sel := (cid == cur_cls)
		var ccol := _class_col(cid) if cid != "BALANCED" else COL_GOLD_BORDER
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 96)
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.text = "%s%s\n\n%s" % [
			("✓ " if is_sel else ""),
			LialoI18n.tr_field(dc, "en", "cs", _lang),
			LialoI18n.tr_field(dc, "desc_en", "desc_cs", _lang),
		]
		LialoIcons.apply_button_icon(btn, str(dc["icon"]), 24)
		btn.add_theme_font_override("font", _font_body)
		btn.add_theme_font_size_override("font_size", 14)
		btn.add_theme_color_override("font_color", COL_GOLD_TEXT if is_sel else COL_PARCHMENT)
		btn.add_theme_stylebox_override("normal", _make_class_box_style(
			cid, is_sel, Color(0.20, 0.15, 0.09, 0.98) if is_sel else COL_WALNUT_DEEP, 10, 10
		))
		btn.add_theme_stylebox_override("hover", _make_class_box_style(
			cid, true, Color(0.22, 0.17, 0.11, 0.98), 10, 10
		))
		var crest := _ClassCrestBadge.new(cid, ccol, is_sel)
		crest.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		crest.offset_left = -36
		crest.offset_top = 8
		crest.offset_right = -8
		crest.offset_bottom = 36
		btn.add_child(crest)
		_attach_button_hover(btn, 1.02)
		var cid_cap := cid
		btn.pressed.connect(func():
			sfx_requested.emit("ui_click")
			_apply_deck_class(cid_cap)
			_notify_lesson4_action("card_inspected")
			_notify_lesson4_action("class_changed")
			_mark_tut_action(1)
			_sync_and_save()
			_rebuild_ui()
		)
		grid.add_child(btn)


func _build_step_2_power_cards(parent: VBoxContainer) -> void:
	var eq_pc: Array = _profile.get("custom_cards", [])
	var note := Label.new()
	note.text = _tr("Step 3/5 — Equip up to %d Power Cards (%d/%d selected).", "Krok 3/5 — Vyber až %d Power karty (vybráno %d/%d).") % [
		Catalog.MAX_POWER_CARDS, eq_pc.size(), Catalog.MAX_POWER_CARDS
	]
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_font_override("font", _font_body)
	note.add_theme_font_size_override("font_size", 14)
	note.add_theme_color_override("font_color", COL_GOLD_TEXT if not eq_pc.is_empty() else COL_PARCHMENT)
	parent.add_child(note)

	var sc := _make_step_scroll()
	parent.add_child(sc)
	var sc_margin := _make_step_scroll_margin(sc)

	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	sc_margin.add_child(grid)

	# Show unlocked Power Cards first, then locked ones dimly
	var ordered: Array = []
	for pc_raw in Catalog.POWER_CARDS:
		if Catalog.is_power_card_unlocked(_profile, str((pc_raw as Dictionary)["id"])):
			ordered.append(pc_raw)
	for pc_raw in Catalog.POWER_CARDS:
		if not Catalog.is_power_card_unlocked(_profile, str((pc_raw as Dictionary)["id"])):
			ordered.append(pc_raw)

	for pc_raw in ordered:
		var pc_d: Dictionary = pc_raw
		var pid: String = str(pc_d["id"])
		var pc: Dictionary = Catalog.get_power_card_loc(pid, _lang)
		var unlocked: bool = Catalog.is_power_card_unlocked(_profile, pid)
		var equipped: bool = (pid in eq_pc)
		var nm: String = str(pc.get("name", pid))
		var pline: String = str(pc.get("power_line", ""))
		var pcol: Color = pc.get("accent", COL_GOLD_BORDER)
		var p_cls: String = Catalog.normalize_card_class(str(pc_d.get("edition", "NORMAL")))

		var row_btn := Button.new()
		row_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row_btn.custom_minimum_size = Vector2(0, 78)
		row_btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var state_tag: String = _tr("LOCKED", "ZAMČENO") if not unlocked else (_tr("✓ SELECTED", "✓ VYBRÁNO") if equipped else _tr("Select", "Vybrat"))
		row_btn.text = "%s (%d)\n%s\n[%s]" % [nm, int(pc.get("pts", 15)), pline, state_tag]
		var ctex := _get_card_tex(pid)
		if ctex != null:
			row_btn.icon = ctex
			row_btn.expand_icon = true
		row_btn.add_theme_font_override("font", _font_body)
		row_btn.add_theme_font_size_override("font_size", 12)
		row_btn.add_theme_color_override("font_color", Color(0.55, 0.96, 0.68) if equipped else (COL_PARCHMENT if unlocked else COL_PARCHMENT_DIM))
		if p_cls != "NORMAL" and unlocked:
			row_btn.add_theme_stylebox_override("normal", _make_class_box_style(
				p_cls, equipped, Color(0.14, 0.22, 0.16, 0.96) if equipped else COL_WALNUT_CARD, 8, 8
			))
			var p_crest := _ClassCrestBadge.new(p_cls, _class_col(p_cls), equipped)
			p_crest.set_anchors_preset(Control.PRESET_TOP_RIGHT)
			p_crest.offset_left = -26
			p_crest.offset_top = 5
			p_crest.offset_right = -5
			p_crest.offset_bottom = 26
			row_btn.add_child(p_crest)
		else:
			row_btn.add_theme_stylebox_override("normal", _make_box_style(
				Color(0.14, 0.22, 0.16, 0.96) if equipped else (COL_WALNUT_CARD if unlocked else COL_WALNUT_DEEP),
				Color(0.45, 0.94, 0.65) if equipped else (pcol if unlocked else Color(0.32, 0.26, 0.22)), 8, 8
			))
		_attach_button_hover(row_btn, 1.02)
		var pid_cap: String = pid
		var ul_cap: bool = unlocked
		row_btn.pressed.connect(func():
			if not ul_cap:
				sfx_requested.emit("error")
				if is_instance_valid(_status_toast):
					_status_toast.text = "%s — %s" % [nm, Catalog.get_unlock_source_label(pid_cap, _lang)]
				return
			sfx_requested.emit("ui_click")
			var arr: Array = (_profile.get("custom_cards", []) as Array).duplicate()
			if pid_cap in arr:
				arr.erase(pid_cap)
			else:
				if arr.size() >= Catalog.MAX_POWER_CARDS:
					arr.pop_front()
				arr.append(pid_cap)
			_profile["custom_cards"] = arr
			_notify_lesson4_action("power_equipped")
			_mark_tut_action(2)
			_sync_and_save()
			_rebuild_ui()
		)
		grid.add_child(row_btn)
	UiMotion.stagger_children_in(grid, 0.025, 8.0)


func _build_step_3_relics(parent: VBoxContainer) -> void:
	var eq_rel: Array = _profile.get("active_relics", [])
	var note := Label.new()
	note.text = _tr("Step 4/5 — Choose up to %d Passive Relics (%d/%d selected).", "Krok 4/5 — Vyber až %d pasivní relikvie (vybráno %d/%d).") % [
		Catalog.MAX_ACTIVE_RELICS, eq_rel.size(), Catalog.MAX_ACTIVE_RELICS
	]
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_font_override("font", _font_body)
	note.add_theme_font_size_override("font_size", 14)
	note.add_theme_color_override("font_color", COL_GOLD_TEXT if not eq_rel.is_empty() else COL_PARCHMENT)
	parent.add_child(note)

	var sc := _make_step_scroll()
	parent.add_child(sc)
	var sc_margin := _make_step_scroll_margin(sc)

	var wrap := VBoxContainer.new()
	wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wrap.add_theme_constant_override("separation", 12)
	sc_margin.add_child(wrap)

	var rel_grid := GridContainer.new()
	rel_grid.columns = 2
	rel_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rel_grid.add_theme_constant_override("h_separation", 10)
	rel_grid.add_theme_constant_override("v_separation", 10)
	wrap.add_child(rel_grid)

	for r_raw in Catalog.RELICS:
		var rid := str((r_raw as Dictionary)["id"])
		if (rid in Catalog.ARCHIVED_RELIC_IDS) or Catalog.is_relic_hidden(rid):
			continue
		var ul := Catalog.is_relic_unlocked(_profile, rid)
		var r_eq := rid in eq_rel
		var rl := Catalog.get_relic_loc(rid, _lang)
		var rb := Button.new()
		rb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rb.custom_minimum_size = Vector2(0, 62)
		rb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rb.text = "%s%s\n%s" % [("✓ " if r_eq else ("🔒 " if not ul else "")), str(rl.get("name", rid)), str(rl.get("desc", ""))]
		var rtex_p := "res://assets/relics/%s.png" % rid
		if ResourceLoader.exists(rtex_p):
			rb.icon = Toon.tex(rtex_p)
			rb.expand_icon = true
		LialoTheme.apply_button(rb, Color(0.45, 0.94, 0.65) if r_eq else (LialoTheme.BORDER_GOLD if ul else LialoTheme.BORDER_BRONZE), r_eq, 12, 6)
		var rid_cap := rid
		var ul_cap := ul
		rb.pressed.connect(func():
			if not ul_cap:
				sfx_requested.emit("error")
				return
			sfx_requested.emit("ui_click")
			var ar: Array = (_profile.get("active_relics", []) as Array).duplicate()
			if rid_cap in ar:
				ar.erase(rid_cap)
			else:
				if ar.size() >= Catalog.MAX_ACTIVE_RELICS:
					ar.pop_front()
				ar.append(rid_cap)
			_profile["active_relics"] = ar
			_sync_and_save()
			_rebuild_ui()
		)
		rel_grid.add_child(rb)
	UiMotion.stagger_children_in(rel_grid, 0.025, 8.0)

	if _mp_mode:
		var tr_arr: Array = _profile.get("mp_table_relics", [])
		var tr_hdr := Label.new()
		tr_hdr.text = _tr("Multiplayer Table Relics (%d/2):", "Stolní relikvie pro Multiplayer (%d/2):") % tr_arr.size()
		tr_hdr.add_theme_font_override("font", _font_disp)
		tr_hdr.add_theme_font_size_override("font_size", 14)
		tr_hdr.add_theme_color_override("font_color", COL_GOLD_TEXT)
		wrap.add_child(tr_hdr)

		var tr_grid := GridContainer.new()
		tr_grid.columns = 2
		tr_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tr_grid.add_theme_constant_override("h_separation", 10)
		tr_grid.add_theme_constant_override("v_separation", 8)
		wrap.add_child(tr_grid)
		for tr_raw in Catalog.TABLE_RELICS:
			var tid := str((tr_raw as Dictionary).get("id", ""))
			var tl := Catalog.get_table_relic_loc(tid, _lang)
			var t_eq := tid in tr_arr
			var tb := Button.new()
			tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			tb.custom_minimum_size = Vector2(0, 52)
			tb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			tb.text = "%s%s\n%s" % [("✓ " if t_eq else ""), str(tl.get("name", tid)), str(tl.get("desc", ""))]
			LialoTheme.apply_button(tb, Color(0.45, 0.94, 0.65) if t_eq else LialoTheme.BORDER_GOLD, t_eq, 12, 5)
			var tid_cap := tid
			tb.pressed.connect(func():
				sfx_requested.emit("ui_click")
				var cur_tr: Array = (_profile.get("mp_table_relics", []) as Array).duplicate()
				if tid_cap in cur_tr:
					cur_tr.erase(tid_cap)
				else:
					if cur_tr.size() >= 2:
						cur_tr.pop_front()
					cur_tr.append(tid_cap)
				_profile["mp_table_relics"] = cur_tr
				_sync_and_save()
				_rebuild_ui()
			)
			tr_grid.add_child(tb)


func _build_step_4_seal_and_finish(parent: VBoxContainer, _sel_build_id: String, cur_build: Dictionary) -> void:
	var note := Label.new()
	note.text = _tr("Step 5/5 — Pick your 4-card Seal Combo & confirm your Deck.", "Krok 5/5 — Zvol své 4-karetní Seal Kombo a potvrď balíček.")
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_font_override("font", _font_body)
	note.add_theme_font_size_override("font_size", 14)
	note.add_theme_color_override("font_color", COL_PARCHMENT)
	parent.add_child(note)

	var sc := _make_step_scroll()
	parent.add_child(sc)
	var sc_margin := _make_step_scroll_margin(sc)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 12)
	sc_margin.add_child(vb)

	# 1-click Grand Seal presets
	var sp_hb := HBoxContainer.new()
	sp_hb.add_theme_constant_override("separation", 8)
	vb.add_child(sp_hb)
	var seal_arr: Array = _profile.get("bankai_combo", [])
	for sp in SEAL_PRESETS:
		var sp_cards: Array = sp["cards"]
		var is_sp := (seal_arr == sp_cards)
		var spb := Button.new()
		spb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		spb.custom_minimum_size = Vector2(0, 44)
		spb.text = "%s%s" % [("✓ " if is_sp else ""), LialoI18n.tr_field(sp, "en", "cs", _lang)]
		LialoTheme.apply_button(spb, LialoTheme.BORDER_GOLD_BRIGHT if is_sp else LialoTheme.BORDER_GOLD, is_sp, 13, 6)
		var cards_cap := sp_cards.duplicate()
		spb.pressed.connect(func():
			sfx_requested.emit("ui_click")
			_profile["bankai_combo"] = cards_cap
			_sync_and_save()
			_rebuild_ui()
		)
		sp_hb.add_child(spb)

	# Active 4 Seal Combo Cards display
	var slots_hb := HBoxContainer.new()
	slots_hb.add_theme_constant_override("separation", 8)
	vb.add_child(slots_hb)
	for i in range(4):
		var ck := str(seal_arr[i]) if i < seal_arr.size() else "CERVEN_E"
		var b := Button.new()
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 48)
		b.clip_text = true
		b.text = "#%d  %s" % [i + 1, LialoTheme.format_card_id(ck, _lang)]
		LialoTheme.apply_button(b, LialoTheme.BORDER_GOLD_BRIGHT if i == _editing_seal_slot else LialoTheme.BORDER_BRONZE, i == _editing_seal_slot, 12, 6)
		var idx_cap := i
		b.pressed.connect(func():
			sfx_requested.emit("ui_click")
			_editing_seal_slot = -1 if _editing_seal_slot == idx_cap else idx_cap
			_rebuild_ui()
		)
		slots_hb.add_child(b)

	if _editing_seal_slot >= 0 and _editing_seal_slot < 4:
		var pgrid := GridContainer.new()
		pgrid.columns = 4
		pgrid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pgrid.add_theme_constant_override("h_separation", 6)
		pgrid.add_theme_constant_override("v_separation", 6)
		vb.add_child(pgrid)
		for rk in ["7", "10", "K", "E"]:
			for su in SUITS:
				var k2 := "%s_%s" % [str(su["id"]), rk]
				var pb := Button.new()
				pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				pb.custom_minimum_size = Vector2(0, 32)
				pb.text = LialoTheme.format_card_id(k2, _lang)
				LialoTheme.apply_button(pb, LialoTheme.BORDER_BRONZE, false, 11, 4)
				LialoIcons.apply_button_icon(pb, str(su["icon"]), 16)
				var k2_cap := k2
				pb.pressed.connect(func():
					sfx_requested.emit("ui_click")
					var sarr: Array = (_profile.get("bankai_combo", []) as Array).duplicate()
					while sarr.size() < 4:
						sarr.append("CERVEN_E")
					sarr[_editing_seal_slot] = k2_cap
					_profile["bankai_combo"] = sarr
					_editing_seal_slot = -1
					_sync_and_save()
					_rebuild_ui()
				)
				pgrid.add_child(pb)

	# Complete Deck Summary Card
	var sum_pan := PanelContainer.new()
	sum_pan.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sum_pan.add_theme_stylebox_override("panel", _make_box_style(COL_WALNUT_CARD, Color(0.45, 0.94, 0.65, 0.85), 10, 12))
	vb.add_child(sum_pan)
	var sum_lbl := Label.new()
	var pw_names: Array[String] = []
	for pid in (_profile.get("custom_cards", []) as Array):
		pw_names.append(str(Catalog.get_power_card_loc(str(pid), _lang).get("name", pid)))
	var rel_names: Array[String] = []
	for rid in (_profile.get("active_relics", []) as Array):
		rel_names.append(str(Catalog.get_relic_loc(str(rid), _lang).get("name", rid)))
	sum_lbl.text = _tr(
		"DECK SUMMARY\n• Archetype: %s\n• Class: %s\n• Power Cards (%d/3): %s\n• Relics (%d/2): %s",
		"SOUHRN BALÍČKU\n• Archetyp: %s\n• Třída: %s\n• Power karty (%d/3): %s\n• Relikvie (%d/2): %s"
	) % [
		_strip_seal_prefix(str(cur_build.get("name", ""))),
		_localize_class_name(str(_profile.get("selected_class_id", "BALANCED"))),
		pw_names.size(), ", ".join(pw_names) if not pw_names.is_empty() else "-",
		rel_names.size(), ", ".join(rel_names) if not rel_names.is_empty() else "-",
	]
	sum_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sum_lbl.add_theme_font_override("font", _font_body)
	sum_lbl.add_theme_font_size_override("font_size", 14)
	sum_lbl.add_theme_color_override("font_color", COL_PARCHMENT)
	sum_pan.add_child(sum_lbl)


func _class_col(ed: String) -> Color:
	match Catalog.normalize_card_class(ed):
		"KNIGHT": return Color(0.58, 0.62, 0.68) # Antique iron (paired with crimson-gold trim)
		"MAGE": return Color(0.42, 0.48, 0.86)   # Cool astral indigo-ink
		"THIEF": return Color(0.24, 0.56, 0.44)  # Muted jade (paired with dark bronze)
		"MERCHANT": return Color(0.88, 0.70, 0.30) # Antique gilded brass
		_: return Color(0.42, 0.34, 0.24)


# [P8-08] Distinct silhouette borders mirroring 3D table card classes (readable in grayscale).
func _make_class_box_style(cls_id: String, is_sel: bool, bg: Color, rad: int = 10, pad: int = 10) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_content_margin_all(pad)
	var cid := cls_id.to_upper()
	match cid:
		"MAGE":
			sb.border_color = Color(0.56, 0.64, 0.96) if is_sel else Color(0.32, 0.36, 0.68, 0.90)
			sb.set_border_width_all(3 if is_sel else 2)
			sb.border_width_top = 4 if is_sel else 3
			sb.corner_radius_top_left = 2
			sb.corner_radius_top_right = 2
			sb.corner_radius_bottom_left = rad + 2
			sb.corner_radius_bottom_right = rad + 2
			sb.corner_detail = 4
		"THIEF":
			sb.border_color = Color(0.32, 0.68, 0.52) if is_sel else Color(0.34, 0.26, 0.18, 0.92)
			sb.set_border_width_all(3 if is_sel else 2)
			sb.border_width_right = 4 if is_sel else 3
			# Asymmetric diagonal chamfer cuts at top-right & bottom-left
			sb.corner_radius_top_left = rad + 4
			sb.corner_radius_top_right = 1
			sb.corner_radius_bottom_left = 1
			sb.corner_radius_bottom_right = rad + 4
			sb.corner_detail = 1
		"KNIGHT":
			sb.border_color = Color(0.84, 0.66, 0.30) if is_sel else Color(0.50, 0.54, 0.60, 0.95)
			sb.set_border_width_all(4 if is_sel else 3)
			sb.border_width_bottom = 6 if is_sel else 4
			sb.set_corner_radius_all(3)
			sb.corner_detail = 1
		"MERCHANT":
			sb.border_color = Color(0.95, 0.78, 0.36) if is_sel else Color(0.76, 0.58, 0.24, 0.92)
			sb.set_border_width_all(3 if is_sel else 2)
			sb.set_corner_radius_all(rad)
			sb.corner_detail = 6
		_:
			sb.border_color = COL_GOLD_BORDER if is_sel else Color(0.45, 0.35, 0.22, 0.80)
			sb.set_border_width_all(2)
			sb.set_corner_radius_all(rad)
	return sb


# [P8-08] Pure vector class crest silhouettes (zero Unicode suit chars, zero pseudo-text).
class _ClassCrestBadge extends Control:
	var _cls_id: String = "NORMAL"
	var _accent: Color = Color(0.84, 0.66, 0.30)
	var _active: bool = false

	func _init(cls_id: String, accent: Color, active: bool) -> void:
		_cls_id = cls_id.to_upper()
		_accent = accent
		_active = active
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(20, 20)

	func _draw() -> void:
		var s := size
		var c := s * 0.5
		var r := minf(s.x, s.y) * 0.44
		var ink := Color(0.08, 0.06, 0.05, 0.92)
		var rim := _accent.lightened(0.22 if _active else 0.05)
		match _cls_id:
			"MAGE":
				# Pointed arcane diamond finial + inner starline
				var pts := PackedVector2Array([
					Vector2(c.x, c.y - r),
					Vector2(c.x + r * 0.78, c.y),
					Vector2(c.x, c.y + r),
					Vector2(c.x - r * 0.78, c.y),
				])
				draw_colored_polygon(pts, Color(0.18, 0.22, 0.46, 0.95))
				draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]), rim, 2.0)
				var inner := PackedVector2Array([
					Vector2(c.x, c.y - r * 0.48),
					Vector2(c.x + r * 0.36, c.y),
					Vector2(c.x, c.y + r * 0.48),
					Vector2(c.x - r * 0.36, c.y),
				])
				draw_colored_polygon(inner, Color(0.76, 0.84, 0.98, 0.85 if _active else 0.60))
			"THIEF":
				# Asymmetric notched dagger silhouette (angled blade pointing up-right)
				var blade := PackedVector2Array([
					Vector2(c.x + r * 0.85, c.y - r * 0.90),
					Vector2(c.x + r * 0.22, c.y + r * 0.35),
					Vector2(c.x - r * 0.10, c.y + r * 0.10),
					Vector2(c.x - r * 0.55, c.y + r * 0.85),
					Vector2(c.x - r * 0.82, c.y + r * 0.55),
					Vector2(c.x - r * 0.35, c.y - r * 0.15),
					Vector2(c.x - r * 0.62, c.y - r * 0.40),
				])
				draw_colored_polygon(blade, Color(0.24, 0.18, 0.12, 0.96))
				draw_polyline(PackedVector2Array([blade[0], blade[1], blade[2], blade[3], blade[4], blade[5], blade[6], blade[0]]), rim, 1.8)
				draw_line(Vector2(c.x - r * 0.12, c.y + r * 0.08), Vector2(c.x + r * 0.72, c.y - r * 0.76), Color(0.32, 0.72, 0.54, 0.9), 2.0)
			"KNIGHT":
				# Heavy heraldic heater-shield with crimson-gold chief bar & corner rivets
				var sh := PackedVector2Array([
					Vector2(c.x - r * 0.85, c.y - r * 0.85),
					Vector2(c.x + r * 0.85, c.y - r * 0.85),
					Vector2(c.x + r * 0.80, c.y + r * 0.08),
					Vector2(c.x, c.y + r * 0.96),
					Vector2(c.x - r * 0.80, c.y + r * 0.08),
				])
				draw_colored_polygon(sh, Color(0.34, 0.36, 0.40, 0.98))
				draw_polyline(PackedVector2Array([sh[0], sh[1], sh[2], sh[3], sh[4], sh[0]]), Color(0.84, 0.66, 0.30) if _active else rim, 2.2)
				draw_rect(Rect2(c.x - r * 0.74, c.y - r * 0.74, r * 1.48, r * 0.40), Color(0.68, 0.20, 0.16, 0.95))
				draw_circle(Vector2(c.x - r * 0.58, c.y - r * 0.54), 1.4, Color(0.92, 0.78, 0.42))
				draw_circle(Vector2(c.x + r * 0.58, c.y - r * 0.54), 1.4, Color(0.92, 0.78, 0.42))
			"MERCHANT":
				# Gilded double-ring coin seal
				draw_circle(c, r * 0.88, Color(0.24, 0.18, 0.09, 0.95))
				draw_arc(c, r * 0.86, 0.0, TAU, 24, rim, 2.0)
				draw_arc(c, r * 0.54, 0.0, TAU, 20, Color(0.96, 0.82, 0.44, 0.85), 1.4)
				draw_line(Vector2(c.x - r * 0.30, c.y), Vector2(c.x + r * 0.30, c.y), Color(0.96, 0.82, 0.44, 0.9), 1.8)
			_:
				# Balanced / Normal clean double frame
				var rr := Rect2(c - Vector2(r * 0.7, r * 0.7), Vector2(r * 1.4, r * 1.4))
				draw_rect(rr, ink, true)
				draw_rect(rr, rim, false, 1.6)


func _pretty_card_key(ck: String) -> String:
	return LialoTheme.format_card_id(ck, _lang)
