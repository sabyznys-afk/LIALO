class_name GameplayVisualGrammar
extends Control

## LIALO Visual Communication Grammar
## Replaces verbose gameplay prose with crisp Central European woodcut pictograms
## drawn procedurally (no missing Unicode emoji glyphs across OpenGL 3.3 fonts).

const Toon := preload("res://scripts/toon_style.gd")
const LialoIcons := preload("res://scripts/ui/lialo_icons.gd")
const INK := Color(0.071, 0.051, 0.031, 1.0)       # #120D08 carved ink outline
const PARCHMENT := Color(0.941, 0.894, 0.796, 1.0) # #F0E4CB warm rag parchment
const GOLD := Color(0.95, 0.79, 0.34, 1.0)
const GOLD_BRIGHT := Color(1.0, 0.89, 0.46, 1.0)
const CRIMSON := Color(0.86, 0.28, 0.24, 1.0)
const LEAF_GREEN := Color(0.28, 0.78, 0.42, 1.0)
const ACORN_BRONZE := Color(0.82, 0.56, 0.28, 1.0)

var reduced_motion: bool = false

# Active transient visual cues drawn over HUD
var _cue_active: bool = false
var _cue_kind: String = "" # DRAW, PLAY, PENALTY, COMBO, POWER, SCORE, RELIC, SEVEN
var _cue_count: int = 0
var _cue_delta: int = 0
var _cue_suit: String = ""
var _cue_accent: Color = GOLD
var _cue_ttl: float = 0.0
var _cue_max_ttl: float = 1.6

var _suit_ring_active: bool = false
var _suit_ring_id: String = ""
var _suit_ring_col: Color = GOLD
var _suit_ring_ttl: float = 0.0

var _combo_active: bool = false
var _combo_len: int = 0
var _combo_mult: float = 1.0
var _combo_col: Color = GOLD
var _combo_ttl: float = 0.0

var _power_active: bool = false
var _power_class: String = ""
var _power_col: Color = GOLD
var _power_ttl: float = 0.0

var _tutorial_step_hint: int = -1
var _tutorial_hint_accent: Color = GOLD

var _pulse_phase: float = 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	z_index = 28

func set_reduced_motion(enabled: bool) -> void:
	reduced_motion = enabled
	queue_redraw()

func show_action_cue(kind: String, count: int = 1, delta_pts: int = 0, suit_id: String = "", accent: Color = GOLD, hold_sec: float = 1.45) -> void:
	_cue_kind = kind
	_cue_count = count
	_cue_delta = delta_pts
	_cue_suit = suit_id
	_cue_accent = accent
	_cue_max_ttl = maxf(0.4, hold_sec)
	_cue_ttl = _cue_max_ttl
	_cue_active = true
	queue_redraw()

func show_suit_shift_cue(suit_id: String, accent: Color = GOLD) -> void:
	_suit_ring_id = suit_id
	_suit_ring_col = accent
	_suit_ring_ttl = 1.35
	_suit_ring_active = true
	queue_redraw()

func show_combo_chain(chain_len: int, mult_val: float, accent: Color = GOLD_BRIGHT) -> void:
	if chain_len <= 1 and mult_val <= 1.0:
		return
	_combo_len = clampi(chain_len, 2, 8)
	_combo_mult = mult_val
	_combo_col = accent
	_combo_ttl = 1.6
	_combo_active = true
	queue_redraw()

func show_power_crest(card_class: String, accent: Color = GOLD) -> void:
	_power_class = card_class.to_upper()
	_power_col = accent
	_power_ttl = 1.45
	_power_active = true
	queue_redraw()

func show_tutorial_gesture(step: int, accent: Color = GOLD) -> void:
	_tutorial_step_hint = step
	_tutorial_hint_accent = accent
	queue_redraw()

func clear_tutorial_gesture() -> void:
	_tutorial_step_hint = -1
	queue_redraw()

func clear_all() -> void:
	_cue_active = false
	_suit_ring_active = false
	_combo_active = false
	_power_active = false
	_tutorial_step_hint = -1
	queue_redraw()

func _process(delta: float) -> void:
	var dirty := false
	if not reduced_motion:
		_pulse_phase += delta * 3.8
	if _cue_active:
		_cue_ttl -= delta
		dirty = true
		if _cue_ttl <= 0.0:
			_cue_active = false
	if _suit_ring_active:
		_suit_ring_ttl -= delta
		dirty = true
		if _suit_ring_ttl <= 0.0:
			_suit_ring_active = false
	if _combo_active:
		_combo_ttl -= delta
		dirty = true
		if _combo_ttl <= 0.0:
			_combo_active = false
	if _power_active:
		_power_ttl -= delta
		dirty = true
		if _power_ttl <= 0.0:
			_power_active = false
	if _tutorial_step_hint >= 0 and not reduced_motion:
		dirty = true
	if dirty:
		queue_redraw()

func _draw() -> void:
	var vp := size
	if vp.x <= 10.0 or vp.y <= 10.0:
		vp = get_viewport_rect().size
	var cx := vp.x * 0.5
	var fnt := ThemeDB.fallback_font

	if _cue_active:
		var a := clampf(_cue_ttl / 0.35, 0.0, 1.0)
		var y_base := 94.0
		var pill_w := 216.0
		var pill_h := 36.0
		var r := Rect2(cx - pill_w * 0.5, y_base, pill_w, pill_h)
		draw_rect(r, Color(0.065, 0.047, 0.035, 0.90 * a), true)
		draw_rect(r, Color(_cue_accent.r, _cue_accent.g, _cue_accent.b, 0.85 * a), false, 2.0)

		var x_cur := r.position.x + 28.0
		var yc := r.position.y + pill_h * 0.5
		_draw_card_silhouette(Vector2(x_cur, yc), Vector2(18.0, 24.0), Color(_cue_accent.r, _cue_accent.g, _cue_accent.b, a), a)

		if _cue_kind == "DRAW":
			_draw_arrow(Vector2(x_cur + 16.0, yc), Vector2(x_cur + 42.0, yc), Color(0.55, 0.92, 0.65, a))
			if fnt:
				draw_string(fnt, Vector2(x_cur + 50.0, yc + 5.0), "+%d" % max(1, _cue_count), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.65, 0.98, 0.72, a))
		elif _cue_kind == "PENALTY":
			_draw_arrow(Vector2(x_cur + 42.0, yc), Vector2(x_cur + 16.0, yc), Color(CRIMSON.r, CRIMSON.g, CRIMSON.b, a))
			if fnt:
				draw_string(fnt, Vector2(x_cur + 50.0, yc + 5.0), "+%d !" % max(1, _cue_count), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(CRIMSON.r, CRIMSON.g, CRIMSON.b, a))
		elif _cue_kind == "SEVEN":
			_draw_bolt(Vector2(x_cur + 30.0, yc), 9.0, Color(GOLD_BRIGHT.r, GOLD_BRIGHT.g, GOLD_BRIGHT.b, a))
			if fnt:
				draw_string(fnt, Vector2(x_cur + 48.0, yc + 5.0), "7 +%d" % max(1, _cue_count), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(GOLD_BRIGHT.r, GOLD_BRIGHT.g, GOLD_BRIGHT.b, a))
		else:
			_draw_arrow(Vector2(x_cur + 16.0, yc), Vector2(x_cur + 42.0, yc), Color(GOLD_BRIGHT.r, GOLD_BRIGHT.g, GOLD_BRIGHT.b, a))
			var next_x := x_cur + 56.0
			if _cue_suit != "":
				_draw_suit_pip(Vector2(next_x, yc), 10.0, _cue_suit, a)
				next_x += 24.0
			if _cue_delta != 0 and fnt:
				var sign_s := "+" if _cue_delta > 0 else ""
				draw_string(fnt, Vector2(next_x, yc + 5.0), "%s%d" % [sign_s, _cue_delta], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(GOLD_BRIGHT.r, GOLD_BRIGHT.g, GOLD_BRIGHT.b, a))

	if _suit_ring_active:
		var sa := clampf(_suit_ring_ttl / 0.4, 0.0, 1.0)
		var ring_pos := Vector2(cx, vp.y * 0.42)
		var ring_r := 32.0 if reduced_motion else (30.0 + 4.0 * sin(_pulse_phase * 2.0))
		draw_circle(ring_pos, ring_r + 3.0, Color(0.06, 0.04, 0.03, 0.72 * sa))
		draw_arc(ring_pos, ring_r, 0.0, TAU, 32, Color(_suit_ring_col.r, _suit_ring_col.g, _suit_ring_col.b, 0.92 * sa), 2.5, true)
		_draw_suit_pip(ring_pos, 15.0, _suit_ring_id, sa)

	if _combo_active:
		var ca := clampf(_combo_ttl / 0.4, 0.0, 1.0)
		var start_p := Vector2(215.0, 246.0)
		var step_x := 22.0
		for i in range(_combo_len):
			var node_p := start_p + Vector2(float(i) * step_x, 0.0)
			if i > 0:
				draw_line(node_p - Vector2(step_x - 7.0, 0.0), node_p - Vector2(7.0, 0.0), Color(_combo_col.r, _combo_col.g, _combo_col.b, 0.85 * ca), 2.2)
			draw_circle(node_p, 7.0, Color(0.08, 0.05, 0.03, 0.90 * ca))
			draw_arc(node_p, 6.5, 0.0, TAU, 16, Color(_combo_col.r, _combo_col.g, _combo_col.b, 0.95 * ca), 2.0)
		if fnt:
			var mult_p := start_p + Vector2(float(_combo_len) * step_x + 4.0, 5.0)
			draw_string(fnt, mult_p, "x%.1f" % _combo_mult, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(GOLD_BRIGHT.r, GOLD_BRIGHT.g, GOLD_BRIGHT.b, ca))

	if _power_active:
		var pa := clampf(_power_ttl / 0.35, 0.0, 1.0)
		var crest_c := Vector2(cx, 152.0)
		_draw_power_starburst(crest_c, 22.0, Color(_power_col.r, _power_col.g, _power_col.b, pa))

	if _tutorial_step_hint >= 1 and _tutorial_step_hint <= 6:
		var ha := 0.82 if reduced_motion else (0.55 + 0.35 * absf(sin(_pulse_phase)))
		var hand_p := Vector2(cx, vp.y * 0.77)
		var table_p := Vector2(cx, vp.y * 0.54)
		var col_h := Color(_tutorial_hint_accent.r, _tutorial_hint_accent.g, _tutorial_hint_accent.b, ha)
		if _tutorial_step_hint in [2, 3, 5, 6]:
			draw_dashed_line(hand_p, table_p, col_h, 2.5, 8.0)
			_draw_arrow(table_p + Vector2(0, 16.0), table_p, col_h)
			draw_arc(hand_p, 18.0, 0.0, TAU, 24, col_h, 2.0)
		elif _tutorial_step_hint == 4:
			draw_arc(hand_p - Vector2(36.0, 0.0), 14.0, 0.0, TAU, 20, col_h, 2.0)
			draw_arc(hand_p + Vector2(36.0, 0.0), 14.0, 0.0, TAU, 20, col_h, 2.0)
			draw_line(hand_p - Vector2(20.0, 0.0), hand_p + Vector2(20.0, 0.0), col_h, 2.5)
			_draw_arrow(hand_p - Vector2(0, 14.0), table_p, col_h)

func _draw_card_silhouette(center: Vector2, sz: Vector2, accent: Color, a: float) -> void:
	var r := Rect2(center - sz * 0.5, sz)
	draw_rect(r, Color(PARCHMENT.r, PARCHMENT.g, PARCHMENT.b, 0.95 * a), true)
	draw_rect(r, Color(INK.r, INK.g, INK.b, a), false, 1.8)
	draw_rect(Rect2(r.position + Vector2(2, 2), sz - Vector2(4, 4)), accent, false, 1.0)

func _draw_arrow(from_p: Vector2, to_p: Vector2, col: Color) -> void:
	draw_line(from_p, to_p, col, 2.4, true)
	var dir := (to_p - from_p).normalized()
	if dir.length_squared() < 0.01:
		return
	var perp := Vector2(-dir.y, dir.x)
	draw_colored_polygon(PackedVector2Array([to_p, to_p - dir * 8.0 + perp * 4.5, to_p - dir * 8.0 - perp * 4.5]), col)

func _draw_bolt(center: Vector2, rad: float, col: Color) -> void:
	var pts := PackedVector2Array([
		center + Vector2(2, -rad),
		center + Vector2(-4, 0),
		center + Vector2(1, 0),
		center + Vector2(-3, rad),
		center + Vector2(5, -2),
		center + Vector2(0, -2),
	])
	draw_colored_polygon(pts, col)

func _draw_power_starburst(center: Vector2, rad: float, col: Color) -> void:
	var pts := PackedVector2Array()
	var spikes := 12
	for i in range(spikes):
		var ang := (TAU * float(i)) / float(spikes)
		var rr := rad if (i % 2 == 0) else rad * 0.48
		pts.append(center + Vector2(cos(ang), sin(ang)) * rr)
	draw_colored_polygon(pts, Color(col.r, col.g, col.b, col.a * 0.28))
	draw_arc(center, rad * 0.68, 0.0, TAU, 24, col, 2.0, true)

func _draw_suit_pip(center: Vector2, rad: float, suit_id: String, a: float) -> void:
	var tex := LialoIcons.get_suit_texture(suit_id, false)
	if tex != null:
		var sz := rad * 2.15
		draw_texture_rect(tex, Rect2(center - Vector2(sz * 0.5, sz * 0.5), Vector2(sz, sz)), false, Color(1.0, 1.0, 1.0, a))
		return
	var s := suit_id.to_upper()
	if "HEART" in s or "SRDCE" in s or "CERVEN" in s:
		var c := Color(CRIMSON.r, CRIMSON.g, CRIMSON.b, a)
		draw_circle(center + Vector2(-rad * 0.34, -rad * 0.15), rad * 0.36, c)
		draw_circle(center + Vector2(rad * 0.34, -rad * 0.15), rad * 0.36, c)
		draw_colored_polygon(PackedVector2Array([
			center + Vector2(-rad * 0.68, -rad * 0.05),
			center + Vector2(rad * 0.68, -rad * 0.05),
			center + Vector2(0.0, rad * 0.78),
		]), c)
	elif "LEAF" in s or "ZELEN" in s or "LEAVES" in s:
		var c := Color(LEAF_GREEN.r, LEAF_GREEN.g, LEAF_GREEN.b, a)
		draw_colored_polygon(PackedVector2Array([
			center + Vector2(0.0, -rad * 0.85),
			center + Vector2(rad * 0.65, rad * 0.1),
			center + Vector2(0.0, rad * 0.78),
			center + Vector2(-rad * 0.65, rad * 0.1),
		]), c)
	elif "BELL" in s or "KULE" in s or "GOLD" in s:
		var c := Color(GOLD_BRIGHT.r, GOLD_BRIGHT.g, GOLD_BRIGHT.b, a)
		draw_circle(center, rad * 0.58, c)
		draw_arc(center, rad * 0.58, 0.0, TAU, 20, Color(INK.r, INK.g, INK.b, a), 1.4)
		draw_line(center - Vector2(rad * 0.55, 0.0), center + Vector2(rad * 0.55, 0.0), Color(INK.r, INK.g, INK.b, a), 1.5)
	else:
		var c := Color(ACORN_BRONZE.r, ACORN_BRONZE.g, ACORN_BRONZE.b, a)
		draw_circle(center + Vector2(0, rad * 0.15), rad * 0.45, c)
		draw_rect(Rect2(center + Vector2(-rad * 0.55, -rad * 0.48), Vector2(rad * 1.1, rad * 0.42)), Color(0.32, 0.21, 0.11, a), true)

static func create_card_fan_icon(lbl_col: Color = GOLD_BRIGHT) -> Control:
	var icon := Control.new()
	icon.custom_minimum_size = Vector2(22, 18)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.draw.connect(func():
		for k in range(3):
			var ox := 2.0 + float(k) * 4.5
			var oy := 4.0 - float(k) * 1.2
			var cr := Rect2(ox, oy, 8.5, 12.0)
			icon.draw_rect(cr, PARCHMENT, true)
			icon.draw_rect(cr, INK, false, 1.3)
		icon.draw_circle(Vector2(17.0, 5.0), 1.6, lbl_col)
	)
	return icon

static func create_turn_emblem_icon() -> Control:
	var emblem := Control.new()
	emblem.custom_minimum_size = Vector2(26, 26)
	emblem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	emblem.set_meta("is_player", true)
	emblem.draw.connect(func():
		var is_p := bool(emblem.get_meta("is_player", true))
		var c := Vector2(13.0, 13.0)
		if is_p:
			emblem.draw_circle(c, 6.0, GOLD_BRIGHT)
			emblem.draw_arc(c, 6.0, 0.0, TAU, 16, INK, 1.3)
			for i in range(8):
				var ang := float(i) * TAU / 8.0
				emblem.draw_line(c + Vector2(cos(ang), sin(ang)) * 7.5, c + Vector2(cos(ang), sin(ang)) * 11.2, GOLD_BRIGHT, 1.6)
		else:
			emblem.draw_circle(c, 7.5, CRIMSON)
			emblem.draw_circle(c + Vector2(3.4, -2.2), 6.2, Color(0.08, 0.05, 0.04, 0.95))
	)
	return emblem

static func compact_rule_tag(eff_rule: String, obj_type: String, match_combos: int, gold_val: int, round_num: int, cards_total: int, illum_rank: String) -> String:
	var r_short := eff_rule.substr(0, min(6, eff_rule.length())).to_upper()
	var o_short := ""
	match obj_type:
		"EMPTY_HAND_FIRST": o_short = "HAND 0"
		"SURVIVE_ROUNDS": o_short = "R%d" % round_num
		"COMBO_CONTRACT": o_short = "x%d" % match_combos
		"GOLD_WAGER": o_short = "%dg" % gold_val
		_: o_short = "SCORE"
	var extra := ""
	if eff_rule == "POWDER_KEG_FUSE":
		extra = " | %d/5" % (cards_total % 5)
	elif eff_rule == "SCRIBES_MARGINALIA":
		extra = " | [%s]" % illum_rank
	return "[%s] %s%s" % [r_short, o_short, extra]
