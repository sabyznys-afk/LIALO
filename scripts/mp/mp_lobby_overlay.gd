class_name MpLobbyOverlay
extends Control

## LIALO v0.199 — Streamlined 2-Step Multiplayer Tavern Lobby (Liar's Bar / Balatro Style):
## - Step 1 (Entry Hub): 3 clear bold cards (QUICK PLAY / CREATE ROOM / JOIN BY CODE) + compact Deck pill
## - Step 2 (4-Seat Table Room): 1-line Room Header + Copyable Code, 2x2 Seat Grid, 3 Inline Rules, Slim Chat, Big READY/START
## - Advanced Network / LAN / VPN / Direct IP / Dev Inspector cleanly tucked into [⚙ Advanced] popover

const Config = preload("res://scripts/mp/mp_config.gd")
const History = preload("res://scripts/mp/mp_history.gd")
const Catalog = preload("res://scripts/lialo_catalog.gd")
const Transport = preload("res://scripts/mp/mp_transport.gd")
const Toon = preload("res://scripts/toon_style.gd")
const Icons = preload("res://scripts/ui/lialo_icons.gd")
const LialoTheme = preload("res://scripts/ui/lialo_theme.gd")
const DeckBuilderScript = preload("res://scripts/ui/deck_builder_panel.gd")

const FONT_DISPLAY_PATH := "res://assets/fonts/LialoDisplay.ttf"
const FONT_BODY_PATH := "res://assets/fonts/LialoBody.ttf"
const TESTER_FALLBACK_NAMES := [
	"Tester Arny",
	"Tester Simon",
	"Tester Kuba",
	"Tester Vera",
	"Tester Marek",
	"Tester Lukas",
]

signal close_requested
signal play_click_sfx
signal open_deck_builder_requested
signal open_dev_inspector_requested

var mp_net: Node = null
var _font_display: Font = null
var _font_body: Font = null

var _bg_fx_canvas: Control
var _fx_t: float = 0.0
var _embers: Array[Dictionary] = []

var _main_panel: PanelContainer
var _entry_view: Control
var _room_view: Control

var _conn_dot_lbl: Label
var _conn_dot_icon: TextureRect
var status_lbl: Label

# Step 1 Controls
var play_match_btn: Button
var private_create_btn: Button
var private_join_btn: Button
var room_code_edit: LineEdit
var _entry_deck_lbl: Label
var _entry_deck_btn: Button
var _back_menu_btn: Button

# Step 2 Room Controls
var leave_btn: Button
var _room_title_lbl: Label
var copy_code_btn: Button
var _room_code_str: String = ""
var _seats_grid: GridContainer
var _last_seat_count: int = 0

var rule_btn: Button
var vista_btn: Button
var _room_mode_btn: Button
var _game_mode_btn: Button
var _draft_mode_btn: Button
var _chaos_btn: Button
var _secrets_btn: Button
var _rank_badge_lbl: Label
var _mm_find_btn: Button
var _mm_steam_btn: Button
var _mm_draft_btn: Button
var _mm_bot_offer_btn: Button
var _selected_draft_mode: String = Config.DRAFT_NONE
var _social_btn: Button
var _social_backdrop: PanelContainer
var _social_panel: PanelContainer
var _friends_list_vb: VBoxContainer
var _friend_name_edit: LineEdit
var _friend_ip_edit: LineEdit
var _bounties_lbl: Label
var _title_cycle_btn: Button
var _selected_cosmetic_title: String = "Wanderer"
var _selected_match_mode: String = Config.MODE_UNRANKED
var _selected_vista_era: String = "stredovek"
var _in_match_room: bool = false

var chat_rtl: RichTextLabel
var chat_input: LineEdit
var chat_send_btn: Button
var _chat_lines: Array[String] = []

var ready_btn: Button
var start_btn: Button
var _room_deck_btn: Button
var _local_ready: bool = true

# Advanced Popover Controls
var dev_settings_btn: Button
var _dev_settings_panel: PanelContainer
var name_edit: LineEdit
var ip_edit: LineEdit
var port_edit: LineEdit
var host_btn: Button
var join_btn: Button
var dev_inspector_btn: Button
var share_vpn_lbl: Label
var share_lan_lbl: Label
var share_pub_lbl: Label
var copy_vpn_btn: Button
var copy_lan_btn: Button
var copy_pub_btn: Button
var _vpn_copy_str: String = ""
var _lan_copy_str: String = ""
var _pub_copy_str: String = ""
var _title_lbl: Label
var _entry_host_ip_lbl: Label
var _entry_copy_btn: Button
var _is_bot_practice: bool = false

var _toast_panel: PanelContainer
var _toast_lbl: Label
var _toast_tween: Tween
var _deck_builder_modal: PanelContainer = null

var _profile: Dictionary = {}
var _prefs: Dictionary = {}
var _lang: String = "en"
var selected_char_id: String = "CHAR_GUILLOTINE"
var selected_arch_id: String = "GUILLOTINE_ACES"
var _active_saved_deck_id: String = ""
var selected_power_cards: Array[String] = []
var selected_table_relics: Array[String] = []
var selected_passive_relics: Array[String] = []
var equipped_sword_id: String = "SWORD_IRON"


func configure(network_node: Node) -> void:
	mp_net = network_node


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ensure_fonts()
	_prefs = History.load_data()
	_load_vault_from_profile()
	_init_bg_fx_particles()
	_build_ui()
	_apply_saved_prefs()
	if mp_net != null:
		mp_net.lobby_updated.connect(_on_lobby_updated)
		mp_net.status_changed.connect(_on_status_changed)
		if mp_net.has_signal("host_network_ready"):
			mp_net.host_network_ready.connect(_on_host_network_ready)
		if mp_net.has_signal("lobby_chat_received"):
			mp_net.lobby_chat_received.connect(_on_lobby_chat_received)
		_connect_steam_bridge_signals()
		mp_net.session_closed.connect(func(_r: String):
			_in_match_room = false
			_refresh_controls()
		)
		if mp_net.in_session and not mp_net.lobby_seats.is_empty():
			_in_match_room = true
			_on_lobby_updated(mp_net.lobby_seats, mp_net.room_settings)
	_refresh_controls()
	_play_entrance_anim()
	var ge := get_node_or_null("/root/GameEvents")
	if ge != null and ge.has_signal("language_changed"):
		ge.connect("language_changed", Callable(self, "_on_language_changed_mp"))


func _on_language_changed_mp(new_lang: String) -> void:
	_lang = LialoI18n.normalize_language(new_lang)
	_refresh_entry_ip_readout()
	_refresh_controls()


func _get_best_lan_invite_addr() -> String:
	var port := Config.DEFAULT_PORT
	var ip_str := "127.0.0.1"
	if mp_net != null and mp_net.has_method("get_host_network_addresses"):
		var addrs: Dictionary = mp_net.get_host_network_addresses()
		var vpn_ip := str(addrs.get("vpn_ip", ""))
		var lan_ip := str(addrs.get("lan_ip", "127.0.0.1"))
		ip_str = vpn_ip if vpn_ip != "" else lan_ip
	return "%s:%d" % [ip_str, port]


func _refresh_entry_ip_readout() -> void:
	var invite := _get_best_lan_invite_addr()
	_lan_copy_str = invite
	if is_instance_valid(_title_lbl):
		_title_lbl.text = LialoI18n.tr_key("ui.mp_lobby.title", {}, "LAN / PRIVATE TABLE (FRIENDS VIA LAN/VPN)")
	if is_instance_valid(_entry_host_ip_lbl):
		_entry_host_ip_lbl.text = LialoI18n.tr_key("ui.mp_lobby.lan_tip", {"port": Config.DEFAULT_PORT}, "Tip: On different networks, use ZeroTier or Radmin VPN and share your IP:%d." % Config.DEFAULT_PORT)
	if is_instance_valid(_entry_copy_btn):
		_entry_copy_btn.text = LialoI18n.tr_key("ui.mp_lobby.copy_invite", {"addr": invite}, "Copy Invite (%s)" % invite)
	if is_instance_valid(private_create_btn):
		private_create_btn.text = LialoI18n.tr_key("ui.mp_lobby.btn_host", {"port": Config.DEFAULT_PORT}, "HOST TABLE (%d)" % Config.DEFAULT_PORT)
	if is_instance_valid(room_code_edit):
		room_code_edit.placeholder_text = LialoI18n.tr_key("ui.mp_lobby.input_ip_code", {"port": Config.DEFAULT_PORT}, "IP:%d or Code..." % Config.DEFAULT_PORT)
	if is_instance_valid(private_join_btn):
		private_join_btn.text = LialoI18n.tr_key("ui.mp_lobby.btn_join", {}, "JOIN TABLE")
	if is_instance_valid(play_match_btn):
		play_match_btn.text = LialoI18n.tr_key("ui.mp_lobby.btn_bots", {}, "PLAY VS 3 BOTS")


func _process(delta: float) -> void:
	_fx_t += delta
	for e in _embers:
		e["y"] = float(e["y"]) - float(e["vy"]) * delta
		e["x"] = float(e["x"]) + sin(_fx_t * 1.4 + float(e["ph"])) * 10.0 * delta
		if float(e["y"]) < -12.0:
			e["y"] = 1090.0
			e["x"] = randf_range(0.0, 1920.0)
	if is_instance_valid(_bg_fx_canvas) and visible:
		_bg_fx_canvas.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey:
		var k := event as InputEventKey
		if k.pressed and not k.echo and k.keycode == KEY_ESCAPE:
			if is_instance_valid(_dev_settings_panel) and _dev_settings_panel.visible:
				_dev_settings_panel.visible = false
				get_viewport().set_input_as_handled()
				return
			if is_instance_valid(_deck_builder_modal):
				_close_deck_builder_modal()
				get_viewport().set_input_as_handled()
				return
			_close_lobby()
			get_viewport().set_input_as_handled()


func _close_lobby() -> void:
	play_click_sfx.emit()
	_persist_ui_prefs()
	if mp_net != null and bool(mp_net.get("in_session")):
		mp_net.leave_room(false)
	_in_match_room = false
	close_requested.emit()


func _ensure_fonts() -> void:
	if _font_display == null and ResourceLoader.exists(FONT_DISPLAY_PATH):
		_font_display = load(FONT_DISPLAY_PATH) as Font
	if _font_body == null and ResourceLoader.exists(FONT_BODY_PATH):
		_font_body = load(FONT_BODY_PATH) as Font


func _apply_font(ctrl: Control, is_display: bool = false) -> void:
	var f := _font_display if is_display else (_font_body if _font_body != null else _font_display)
	if f != null:
		ctrl.add_theme_font_override("font", f)


func _make_tavern_panel_sb(bg: Color, border: Color, border_w: int = 2, radius: int = 12, pad: int = 14) -> StyleBoxFlat:
	return LialoTheme.make_panel_style(bg, LialoTheme.mute_accent(border, 0.28), border_w, radius, pad, pad)


func _style_tavern_btn(btn: Button, bg: Color, border: Color, is_display: bool = false, radius: int = 9, with_hover: bool = true) -> void:
	_apply_font(btn, is_display)
	var nb := _make_tavern_panel_sb(bg, border, 2, radius, 8)
	var hb := _make_tavern_panel_sb(bg.lightened(0.14), border.lightened(0.18), 2, radius, 8)
	var pb := _make_tavern_panel_sb(bg.darkened(0.18), border.lightened(0.28), 2, radius, 8)
	var db := _make_tavern_panel_sb(Color(bg.r * 0.45, bg.g * 0.45, bg.b * 0.45, 0.55), Color(0.32, 0.28, 0.22, 0.45), 1, radius, 8)
	btn.add_theme_stylebox_override("normal", nb)
	btn.add_theme_stylebox_override("hover", hb)
	btn.add_theme_stylebox_override("pressed", pb)
	btn.add_theme_stylebox_override("disabled", db)
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	btn.add_theme_color_override("font_color", Color(0.98, 0.94, 0.84))
	btn.add_theme_color_override("font_hover_color", Color(1.0, 0.98, 0.90))
	btn.add_theme_color_override("font_disabled_color", Color(0.55, 0.52, 0.46, 0.65))
	if with_hover:
		btn.mouse_entered.connect(func():
			if btn.disabled or not btn.is_inside_tree():
				return
			btn.pivot_offset = btn.size * 0.5
			var tw := btn.create_tween()
			tw.tween_property(btn, "scale", Vector2(1.025, 1.025), 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		)
		btn.mouse_exited.connect(func():
			if not btn.is_inside_tree():
				return
			var tw := btn.create_tween()
			tw.tween_property(btn, "scale", Vector2.ONE, 0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		)


func _style_tavern_input(le: LineEdit) -> void:
	_apply_font(le, false)
	le.add_theme_stylebox_override("normal", _make_tavern_panel_sb(Color(0.05, 0.038, 0.030, 0.96), Color(0.58, 0.44, 0.24, 0.80), 1, 7, 8))
	le.add_theme_stylebox_override("focus", _make_tavern_panel_sb(Color(0.07, 0.052, 0.040, 0.98), Color(0.96, 0.78, 0.30, 0.96), 2, 7, 8))
	le.add_theme_color_override("font_color", Color(0.98, 0.94, 0.84))
	le.add_theme_color_override("font_placeholder_color", Color(0.62, 0.56, 0.46, 0.78))


func _init_bg_fx_particles() -> void:
	_embers.clear()
	for _i in range(28):
		_embers.append({
			"x": randf_range(0.0, 1920.0),
			"y": randf_range(0.0, 1080.0),
			"vy": randf_range(16.0, 44.0),
			"r": randf_range(1.2, 3.0),
			"a": randf_range(0.14, 0.46),
			"ph": randf_range(0.0, TAU),
		})


func _draw_bg_fx() -> void:
	if not is_instance_valid(_bg_fx_canvas):
		return
	var sz := _bg_fx_canvas.size
	_bg_fx_canvas.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.032, 0.024, 0.020, 0.62))
	_bg_fx_canvas.draw_circle(Vector2(sz.x * 0.5, sz.y * 0.46), maxf(sz.x, sz.y) * 0.42, Color(0.14, 0.07, 0.03, 0.20))
	for e in _embers:
		var ex := fmod(float(e["x"]), maxf(1.0, sz.x))
		var ey := fmod(float(e["y"]), maxf(1.0, sz.y))
		var r := float(e["r"])
		var al := float(e["a"])
		_bg_fx_canvas.draw_circle(Vector2(ex, ey), r * 2.0, Color(0.98, 0.52, 0.14, al * 0.28))
		_bg_fx_canvas.draw_circle(Vector2(ex, ey), r, Color(1.0, 0.86, 0.42, al))


func _build_ui() -> void:
	if ResourceLoader.exists("res://assets/ui/mp_arena_bg.png"):
		var arena_bg := TextureRect.new()
		arena_bg.texture = load("res://assets/ui/mp_arena_bg.png")
		arena_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		arena_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		arena_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		arena_bg.modulate = Color(0.46, 0.36, 0.28, 0.90)
		arena_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(arena_bg)

	_bg_fx_canvas = Control.new()
	_bg_fx_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg_fx_canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	_bg_fx_canvas.draw.connect(_draw_bg_fx)
	add_child(_bg_fx_canvas)

	_main_panel = PanelContainer.new()
	_main_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_main_panel.anchor_left = 0.08; _main_panel.anchor_right = 0.92
	_main_panel.anchor_top = 0.06; _main_panel.anchor_bottom = 0.94
	_main_panel.add_theme_stylebox_override("panel", _make_tavern_panel_sb(Color(0.065, 0.048, 0.038, 0.96), Color(0.76, 0.58, 0.26, 0.90), 2, 14, 18))
	add_child(_main_panel)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 14)
	_main_panel.add_child(root_vb)

	# 1. SLIM TOP HEADER (Title + Connection Pill + [⚙ Advanced])
	var hdr_hb := HBoxContainer.new()
	hdr_hb.add_theme_constant_override("separation", 12)
	root_vb.add_child(hdr_hb)

	var title_row := Icons.make_icon_label_row("sword", LialoI18n.tr_key("ui.mp_lobby.title", {}, "LAN / PRIVATE TABLE (FRIENDS VIA LAN/VPN)"), 24, 22, Color(1.0, 0.86, 0.42))
	title_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for ch in title_row.get_children():
		if ch is Label:
			_title_lbl = ch as Label
			_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_apply_font(ch, true)
	hdr_hb.add_child(title_row)

	var conn_pill := PanelContainer.new()
	conn_pill.add_theme_stylebox_override("panel", _make_tavern_panel_sb(Color(0.09, 0.08, 0.055, 0.92), Color(0.54, 0.64, 0.36, 0.78), 1, 12, 6))
	hdr_hb.add_child(conn_pill)
	var conn_hb := HBoxContainer.new()
	conn_hb.add_theme_constant_override("separation", 6)
	conn_pill.add_child(conn_hb)
	_conn_dot_icon = Icons.make_icon_rect("tavern", 14, Color(0.76, 0.90, 0.62))
	conn_hb.add_child(_conn_dot_icon)
	_conn_dot_lbl = Label.new()
	_conn_dot_lbl.text = LialoI18n.tr_key("ui.mp_lobby.status_ready", {}, "Ready (LAN / VPN)")
	_apply_font(_conn_dot_lbl, false)
	_conn_dot_lbl.add_theme_font_size_override("font_size", 12)
	_conn_dot_lbl.add_theme_color_override("font_color", Color(0.76, 0.90, 0.62))
	conn_hb.add_child(_conn_dot_lbl)

	_social_btn = Button.new()
	_social_btn.text = _tr_mp("Friends & Bounties", "Přátelé a úkoly")
	Icons.apply_button_icon(_social_btn, "trophy", 15)
	_social_btn.custom_minimum_size = Vector2(142, 34)
	_style_tavern_btn(_social_btn, Color(0.14, 0.11, 0.08, 0.94), Color(0.76, 0.60, 0.28, 0.84), false, 8)
	_social_btn.pressed.connect(func():
		play_click_sfx.emit()
		if is_instance_valid(_dev_settings_panel):
			_dev_settings_panel.visible = false
		if is_instance_valid(_social_backdrop):
			_refresh_social_popover()
			_social_backdrop.visible = not _social_backdrop.visible
			if is_instance_valid(_social_panel):
				_social_panel.visible = _social_backdrop.visible
	)
	hdr_hb.add_child(_social_btn)

	dev_settings_btn = Button.new()
	dev_settings_btn.text = _tr_mp("Advanced", "Pokročilé")
	Icons.apply_button_icon(dev_settings_btn, "settings", 15)
	dev_settings_btn.custom_minimum_size = Vector2(118, 34)
	_style_tavern_btn(dev_settings_btn, Color(0.14, 0.11, 0.09, 0.94), Color(0.54, 0.42, 0.26, 0.80), false, 8)
	dev_settings_btn.pressed.connect(func():
		play_click_sfx.emit()
		_dev_settings_panel.visible = not _dev_settings_panel.visible
	)
	hdr_hb.add_child(dev_settings_btn)

	# 2. STEP 1 VIEW — ENTRY HUB (3 clear cards + deck pill + back button)
	_build_entry_view(root_vb)

	# 3. STEP 2 VIEW — 4-SEAT TABLE ROOM (Liar's Bar / Balatro clean room)
	_build_room_view(root_vb)

	# Status Footer Line
	status_lbl = Label.new()
	status_lbl.text = _tr_mp("Pick an action to start a 2–4 player tavern match.", "Vyber akci a rozjeď partii pro 2–4 hráče.")
	status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_apply_font(status_lbl, false)
	status_lbl.add_theme_font_size_override("font_size", 12)
	status_lbl.add_theme_color_override("font_color", Color(0.76, 0.72, 0.64))
	root_vb.add_child(status_lbl)

	# Advanced Network / LAN / VPN / Dev Popover (hidden by default)
	_build_advanced_popover()
	_build_social_popover()

	# Floating Toast
	_toast_panel = PanelContainer.new()
	_toast_panel.anchor_left = 0.5; _toast_panel.anchor_right = 0.5
	_toast_panel.anchor_top = 1.0; _toast_panel.anchor_bottom = 1.0
	_toast_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_toast_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_toast_panel.offset_left = -220; _toast_panel.offset_right = 220
	_toast_panel.offset_top = -62; _toast_panel.offset_bottom = -20
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.visible = false
	_toast_panel.add_theme_stylebox_override("panel", _make_tavern_panel_sb(Color(0.10, 0.16, 0.11, 0.96), Color(0.56, 0.92, 0.64, 0.94), 2, 10, 10))
	add_child(_toast_panel)
	_toast_lbl = Label.new()
	_toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_apply_font(_toast_lbl, true)
	_toast_lbl.add_theme_font_size_override("font_size", 13)
	_toast_panel.add_child(_toast_lbl)


func _build_entry_view(parent: VBoxContainer) -> void:
	_entry_view = VBoxContainer.new()
	_entry_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	(_entry_view as VBoxContainer).add_theme_constant_override("separation", 18)
	parent.add_child(_entry_view)

	var top_sp := Control.new()
	top_sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	top_sp.size_flags_stretch_ratio = 0.20
	_entry_view.add_child(top_sp)

	# 1v1 Quick Actions & Rank Division Bar
	var qa_pan := PanelContainer.new()
	qa_pan.add_theme_stylebox_override("panel", _make_tavern_panel_sb(Color(0.095, 0.072, 0.052, 0.95), LialoTheme.BORDER_GOLD, 2, 10, 10))
	_entry_view.add_child(qa_pan)
	var qa_hb := HBoxContainer.new()
	qa_hb.add_theme_constant_override("separation", 10)
	qa_pan.add_child(qa_hb)

	var st_now := History.get_player_stats()
	var elo_now := int(st_now.get("elo", 1000))
	var div_now := History.get_rank_division(elo_now)
	_rank_badge_lbl = Label.new()
	_rank_badge_lbl.text = "%s • %d ELO (%dW-%dL)" % [str(div_now.get("name", "Bronze")), elo_now, int(st_now.get("wins", 0)), int(st_now.get("losses", 0))]
	_rank_badge_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apply_font(_rank_badge_lbl, true)
	_rank_badge_lbl.add_theme_font_size_override("font_size", 14)
	_rank_badge_lbl.add_theme_color_override("font_color", div_now.get("col", LialoTheme.TEXT_GOLD))
	qa_hb.add_child(_rank_badge_lbl)

	_mm_find_btn = Button.new()
	_mm_find_btn.text = LialoI18n.tr_key("ui.mp_lobby.find_1v1", {}, "FIND 1v1 ONLINE")
	Icons.apply_button_icon(_mm_find_btn, "mp_target", 15)
	_mm_find_btn.custom_minimum_size = Vector2(170, 36)
	_style_tavern_btn(_mm_find_btn, Color(0.14, 0.24, 0.28, 0.96), Color(0.45, 0.88, 1.0, 0.92), true, 8)
	_mm_find_btn.pressed.connect(_on_find_1v1_pressed)
	qa_hb.add_child(_mm_find_btn)

	_mm_steam_btn = Button.new()
	_mm_steam_btn.text = LialoI18n.tr_key("ui.mp_lobby.invite_steam_1v1", {}, "INVITE FRIEND (STEAM)")
	Icons.apply_button_icon(_mm_steam_btn, "crown", 15)
	_mm_steam_btn.custom_minimum_size = Vector2(190, 36)
	_style_tavern_btn(_mm_steam_btn, Color(0.22, 0.16, 0.08, 0.96), LialoTheme.BORDER_GOLD_BRIGHT, true, 8)
	_mm_steam_btn.pressed.connect(_on_invite_steam_1v1_pressed)
	qa_hb.add_child(_mm_steam_btn)

	_mm_draft_btn = Button.new()
	_mm_draft_btn.text = LialoI18n.tr_key("ui.mp_lobby.draft_1v1_triple", {}, "1v1 TRIPLE DRAFT")
	Icons.apply_button_icon(_mm_draft_btn, "cards", 15)
	_mm_draft_btn.custom_minimum_size = Vector2(165, 36)
	_style_tavern_btn(_mm_draft_btn, Color(0.24, 0.14, 0.28, 0.96), Color(0.84, 0.56, 0.96, 0.90), true, 8)
	_mm_draft_btn.pressed.connect(_on_quick_draft_1v1_pressed)
	qa_hb.add_child(_mm_draft_btn)

	_mm_bot_offer_btn = Button.new()
	_mm_bot_offer_btn.text = LialoI18n.tr_key("ui.mp_lobby.smart_bot_1v1", {}, "PLAY SMART BOT 1v1")
	_mm_bot_offer_btn.custom_minimum_size = Vector2(165, 36)
	_mm_bot_offer_btn.visible = false
	_style_tavern_btn(_mm_bot_offer_btn, Color(0.18, 0.24, 0.14, 0.96), Color(0.56, 0.92, 0.52, 0.90), true, 8)
	_mm_bot_offer_btn.pressed.connect(func():
		play_click_sfx.emit()
		if mp_net != null and mp_net.steam_bridge != null:
			mp_net.steam_bridge.cancel_matchmaking()
		_mm_bot_offer_btn.visible = false
		if mp_net != null and mp_net.has_method("launch_1v1_bot_match"):
			var pname := name_edit.text if is_instance_valid(name_edit) else _resolve_default_player_name()
			mp_net.launch_1v1_bot_match(pname, mp_net.local_deck_cfg, _selected_draft_mode, _selected_vista_era)
	)
	qa_hb.add_child(_mm_bot_offer_btn)

	var cards_hb := HBoxContainer.new()
	cards_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cards_hb.size_flags_stretch_ratio = 1.6
	cards_hb.add_theme_constant_override("separation", 18)
	_entry_view.add_child(cards_hb)

	# Card 1: HOST PRIVATE TABLE (LAN / VPN)
	var invite_addr := _get_best_lan_invite_addr()
	var cr_card := _make_entry_action_card(
		cards_hb, "mp_round_bell",
		LialoI18n.tr_key("ui.mp_lobby.card_host_title", {}, "HOST PRIVATE TABLE"),
		LialoI18n.tr_key("ui.mp_lobby.card_host_sub", {"port": Config.DEFAULT_PORT}, "Host a 2–4 player table on port %d via LAN, ZeroTier, or Radmin VPN." % Config.DEFAULT_PORT),
		LialoTheme.BORDER_GOLD_BRIGHT
	)
	_entry_host_ip_lbl = Label.new()
	_entry_host_ip_lbl.text = LialoI18n.tr_key("ui.mp_lobby.lan_tip", {"port": Config.DEFAULT_PORT}, "Tip: On different networks, use ZeroTier or Radmin VPN and share your IP:%d." % Config.DEFAULT_PORT)
	_entry_host_ip_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_entry_host_ip_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_apply_font(_entry_host_ip_lbl, false)
	_entry_host_ip_lbl.add_theme_font_size_override("font_size", 11)
	_entry_host_ip_lbl.add_theme_color_override("font_color", Color(0.84, 0.78, 0.56))
	cr_card.add_child(_entry_host_ip_lbl)

	_entry_copy_btn = Button.new()
	_entry_copy_btn.text = LialoI18n.tr_key("ui.mp_lobby.copy_invite", {"addr": invite_addr}, "Copy Invite (%s)" % invite_addr)
	_entry_copy_btn.custom_minimum_size = Vector2(0, 32)
	_entry_copy_btn.add_theme_font_size_override("font_size", 12)
	_style_tavern_btn(_entry_copy_btn, Color(0.16, 0.13, 0.10, 0.96), Color(0.68, 0.54, 0.28, 0.86), false, 8, false)
	_entry_copy_btn.pressed.connect(func():
		play_click_sfx.emit()
		var base_ip := _get_best_lan_invite_addr().get_slice(":", 0)
		var uri := Transport.encode_invite_uri(base_ip, Config.DEFAULT_PORT, _room_code_str)
		_copy_and_toast(uri, _tr_mp("Invite Link", "Odkaz pozvánky"))
	)
	cr_card.add_child(_entry_copy_btn)

	private_create_btn = Button.new()
	private_create_btn.text = LialoI18n.tr_key("ui.mp_lobby.btn_host", {"port": Config.DEFAULT_PORT}, "HOST TABLE (%d)" % Config.DEFAULT_PORT)
	Icons.apply_button_icon(private_create_btn, "mp_round_bell", 18)
	private_create_btn.custom_minimum_size = Vector2(0, 48)
	_style_tavern_btn(private_create_btn, Color(0.26, 0.14, 0.08, 0.98), LialoTheme.BORDER_GOLD_BRIGHT, true, 10)
	private_create_btn.pressed.connect(func():
		_is_bot_practice = false
		_select_match_mode(Config.MODE_PRIVATE)
		_on_host_pressed()
	)
	cr_card.add_child(private_create_btn)

	# Card 2: JOIN TABLE (IP / CODE)
	var jn_card := _make_entry_action_card(
		cards_hb, "mp_target",
		LialoI18n.tr_key("ui.mp_lobby.card_join_title", {}, "JOIN TABLE (IP / CODE)"),
		LialoI18n.tr_key("ui.mp_lobby.card_join_sub", {"port": Config.DEFAULT_PORT}, "Enter a friend's LAN/VPN IP (e.g. 192.168.1.5:%d) or local room code." % Config.DEFAULT_PORT),
		Color(0.56, 0.68, 0.50)
	)
	var code_hb := HBoxContainer.new()
	code_hb.add_theme_constant_override("separation", 6)
	jn_card.add_child(code_hb)

	room_code_edit = LineEdit.new()
	room_code_edit.placeholder_text = LialoI18n.tr_key("ui.mp_lobby.input_ip_code", {"port": Config.DEFAULT_PORT}, "IP:%d, LIALO:// or Code..." % Config.DEFAULT_PORT)
	room_code_edit.max_length = 72
	room_code_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	room_code_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	room_code_edit.custom_minimum_size = Vector2(0, 40)
	room_code_edit.add_theme_font_size_override("font_size", 15)
	_style_tavern_input(room_code_edit)
	room_code_edit.text_submitted.connect(func(_t: String):
		_is_bot_practice = false
		_select_match_mode(Config.MODE_PRIVATE)
		_on_private_join_pressed()
	)
	code_hb.add_child(room_code_edit)

	var paste_btn := Button.new()
	paste_btn.text = _tr_mp("Paste", "Vložit")
	paste_btn.custom_minimum_size = Vector2(68, 40)
	_style_tavern_btn(paste_btn, Color(0.16, 0.13, 0.10, 0.96), Color(0.58, 0.46, 0.28, 0.84), false, 8, false)
	paste_btn.pressed.connect(func():
		play_click_sfx.emit()
		if DisplayServer.get_name() != "headless":
			var clip := DisplayServer.clipboard_get().strip_edges()
			if not clip.is_empty():
				room_code_edit.text = clip.substr(0, 72)
	)
	code_hb.add_child(paste_btn)

	private_join_btn = Button.new()
	private_join_btn.text = LialoI18n.tr_key("ui.mp_lobby.btn_join", {}, "JOIN TABLE")
	Icons.apply_button_icon(private_join_btn, "check", 18)
	private_join_btn.custom_minimum_size = Vector2(0, 48)
	_style_tavern_btn(private_join_btn, Color(0.14, 0.20, 0.14, 0.98), Color(0.56, 0.68, 0.50, 0.92), true, 10)
	private_join_btn.pressed.connect(func():
		_is_bot_practice = false
		_select_match_mode(Config.MODE_PRIVATE)
		_on_private_join_pressed()
	)
	jn_card.add_child(private_join_btn)

	# Card 3: PRACTICE VS BOTS (2–4 PLAYERS)
	var bot_card := _make_entry_action_card(
		cards_hb, "players",
		LialoI18n.tr_key("ui.mp_lobby.card_bots_title", {}, "PRACTICE VS BOTS"),
		LialoI18n.tr_key("ui.mp_lobby.card_bots_sub", {}, "Instant 4-player offline tavern table with 3 AI bots — zero network setup."),
		Color(0.62, 0.68, 0.76)
	)
	play_match_btn = Button.new()
	play_match_btn.text = LialoI18n.tr_key("ui.mp_lobby.btn_bots", {}, "PLAY VS 3 BOTS")
	Icons.apply_button_icon(play_match_btn, "players", 18)
	play_match_btn.custom_minimum_size = Vector2(0, 48)
	_style_tavern_btn(play_match_btn, Color(0.16, 0.14, 0.12, 0.98), Color(0.72, 0.60, 0.34, 0.92), true, 10)
	play_match_btn.pressed.connect(func():
		_on_practice_bots_pressed()
	)
	bot_card.add_child(play_match_btn)

	var bot_sp := Control.new()
	bot_sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_sp.size_flags_stretch_ratio = 0.35
	_entry_view.add_child(bot_sp)

	# Clean Single-Row Entry Footer (Active Deck + Back to Menu)
	var footer_pan := PanelContainer.new()
	footer_pan.add_theme_stylebox_override("panel", _make_tavern_panel_sb(Color(0.09, 0.068, 0.050, 0.92), Color(0.56, 0.44, 0.24, 0.72), 1, 10, 10))
	_entry_view.add_child(footer_pan)
	var foot_hb := HBoxContainer.new()
	foot_hb.add_theme_constant_override("separation", 12)
	footer_pan.add_child(foot_hb)

	_entry_deck_lbl = Label.new()
	_entry_deck_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_entry_deck_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_apply_font(_entry_deck_lbl, false)
	_entry_deck_lbl.add_theme_font_size_override("font_size", 14)
	_entry_deck_lbl.add_theme_color_override("font_color", Color(0.95, 0.88, 0.72))
	foot_hb.add_child(_entry_deck_lbl)

	_entry_deck_btn = Button.new()
	_entry_deck_btn.text = _tr_mp("EDIT DECK", "UPRAVIT BALÍČEK")
	Icons.apply_button_icon(_entry_deck_btn, "cards", 15)
	_entry_deck_btn.custom_minimum_size = Vector2(158, 38)
	_style_tavern_btn(_entry_deck_btn, Color(0.22, 0.16, 0.10, 0.96), Color(0.90, 0.72, 0.28, 0.90), true, 8)
	_entry_deck_btn.pressed.connect(func():
		play_click_sfx.emit()
		_open_deck_builder_modal()
	)
	foot_hb.add_child(_entry_deck_btn)

	_back_menu_btn = Button.new()
	_back_menu_btn.text = _tr_mp("BACK TO MENU", "ZPĚT DO MENU")
	Icons.apply_button_icon(_back_menu_btn, "cross", 14)
	_back_menu_btn.custom_minimum_size = Vector2(148, 38)
	_style_tavern_btn(_back_menu_btn, Color(0.18, 0.10, 0.09, 0.96), Color(0.68, 0.36, 0.30, 0.86), true, 8)
	_back_menu_btn.pressed.connect(_close_lobby)
	foot_hb.add_child(_back_menu_btn)


func _make_entry_action_card(parent: HBoxContainer, icon_name: String, title_txt: String, sub_txt: String, accent: Color) -> VBoxContainer:
	var pan := PanelContainer.new()
	pan.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pan.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pan.add_theme_stylebox_override("panel", _make_tavern_panel_sb(Color(0.10, 0.075, 0.056, 0.96), Color(accent.r, accent.g, accent.b, 0.78), 2, 14, 18))
	parent.add_child(pan)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	pan.add_child(vb)

	var icon_box := HBoxContainer.new()
	icon_box.alignment = BoxContainer.ALIGNMENT_CENTER
	icon_box.add_child(Icons.make_icon_rect(icon_name, 36, accent))
	vb.add_child(icon_box)

	var tl := Label.new()
	tl.text = title_txt
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_apply_font(tl, true)
	tl.add_theme_font_size_override("font_size", 22)
	tl.add_theme_color_override("font_color", accent.lightened(0.25))
	vb.add_child(tl)

	var sl := Label.new()
	sl.text = sub_txt
	sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_apply_font(sl, false)
	sl.add_theme_font_size_override("font_size", 14)
	sl.add_theme_color_override("font_color", Color(0.84, 0.78, 0.68))
	vb.add_child(sl)
	return vb


func _build_room_view(parent: VBoxContainer) -> void:
	_room_view = VBoxContainer.new()
	_room_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_room_view.visible = false
	(_room_view as VBoxContainer).add_theme_constant_override("separation", 12)
	parent.add_child(_room_view)

	# Row 1: Room Header Strip (LEAVE + Room Title + Copyable ROOM CODE)
	var r_hdr := PanelContainer.new()
	r_hdr.add_theme_stylebox_override("panel", _make_tavern_panel_sb(Color(0.10, 0.074, 0.054, 0.94), Color(0.76, 0.58, 0.26, 0.82), 1, 10, 10))
	_room_view.add_child(r_hdr)
	var r_hb := HBoxContainer.new()
	r_hb.add_theme_constant_override("separation", 12)
	r_hdr.add_child(r_hb)

	leave_btn = Button.new()
	leave_btn.text = _tr_mp("LEAVE ROOM", "OPUSTIT STŮL")
	Icons.apply_button_icon(leave_btn, "cross", 14)
	leave_btn.custom_minimum_size = Vector2(142, 36)
	_style_tavern_btn(leave_btn, Color(0.24, 0.11, 0.10, 0.96), Color(0.82, 0.36, 0.30, 0.88), true, 8)
	leave_btn.pressed.connect(func():
		play_click_sfx.emit()
		if mp_net != null and bool(mp_net.get("in_session")):
			mp_net.leave_room(true)
		_in_match_room = false
		_refresh_controls()
	)
	r_hb.add_child(leave_btn)

	_room_title_lbl = Label.new()
	_room_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_room_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_room_title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_apply_font(_room_title_lbl, true)
	_room_title_lbl.add_theme_font_size_override("font_size", 18)
	_room_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.46))
	r_hb.add_child(_room_title_lbl)

	copy_code_btn = Button.new()
	copy_code_btn.text = "CODE: TAVERN  (COPY)"
	Icons.apply_button_icon(copy_code_btn, "cards", 14)
	copy_code_btn.custom_minimum_size = Vector2(210, 36)
	_style_tavern_btn(copy_code_btn, Color(0.22, 0.17, 0.08, 0.98), Color(1.0, 0.82, 0.30, 0.95), true, 8)
	copy_code_btn.pressed.connect(func():
		play_click_sfx.emit()
		_copy_and_toast(_room_code_str if not _room_code_str.is_empty() else _lan_copy_str, "Room Code")
	)
	r_hb.add_child(copy_code_btn)

	# Row 2: 2x2 Visual 4-Seat Table Grid
	_seats_grid = GridContainer.new()
	_seats_grid.columns = 2
	_seats_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_seats_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_seats_grid.add_theme_constant_override("h_separation", 12)
	_seats_grid.add_theme_constant_override("v_separation", 12)
	_room_view.add_child(_seats_grid)

	# Row 3: 3 Inline Rule Toggles (left) + Compact Table Chat (right)
	var mid_hb := HBoxContainer.new()
	mid_hb.add_theme_constant_override("separation", 14)
	_room_view.add_child(mid_hb)

	var rules_pan := PanelContainer.new()
	rules_pan.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rules_pan.add_theme_stylebox_override("panel", _make_tavern_panel_sb(Color(0.085, 0.065, 0.050, 0.92), Color(0.56, 0.44, 0.24, 0.72), 1, 10, 10))
	mid_hb.add_child(rules_pan)
	var rules_vb := VBoxContainer.new()
	rules_vb.add_theme_constant_override("separation", 8)
	rules_pan.add_child(rules_vb)

	var rules_hdr := Label.new()
	rules_hdr.text = _tr_mp("TABLE RULES", "PRAVIDLA STOLU")
	_apply_font(rules_hdr, true)
	rules_hdr.add_theme_font_size_override("font_size", 13)
	rules_hdr.add_theme_color_override("font_color", Color(1.0, 0.86, 0.44))
	rules_vb.add_child(rules_hdr)

	rule_btn = Button.new()
	rule_btn.text = "Ruleset: Campaign Vault"
	Icons.apply_button_icon(rule_btn, "shield", 15)
	rule_btn.custom_minimum_size = Vector2(0, 34)
	_style_tavern_btn(rule_btn, Color(0.16, 0.12, 0.08, 0.94), Color(0.78, 0.60, 0.26, 0.88), false, 8)
	rule_btn.pressed.connect(func():
		if mp_net == null or not bool(mp_net.get("is_host")):
			return
		play_click_sfx.emit()
		var cur := str(mp_net.room_settings.get("rule_mode", Config.RULE_CAMPAIGN_VAULT))
		var nxt := Config.RULE_BALANCED_ARENA if cur == Config.RULE_CAMPAIGN_VAULT else Config.RULE_CAMPAIGN_VAULT
		mp_net.set_rule_mode(nxt)
	)
	rules_vb.add_child(rule_btn)

	var rules_row2 := HBoxContainer.new()
	rules_row2.add_theme_constant_override("separation", 8)
	rules_vb.add_child(rules_row2)

	vista_btn = Button.new()
	vista_btn.text = "Full Moon Tavern"
	Icons.apply_button_icon(vista_btn, "tavern", 15)
	vista_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vista_btn.custom_minimum_size = Vector2(0, 34)
	_style_tavern_btn(vista_btn, Color(0.12, 0.13, 0.18, 0.94), Color(0.56, 0.68, 0.88, 0.86), false, 8)
	vista_btn.pressed.connect(_cycle_vista_era)
	rules_row2.add_child(vista_btn)

	_room_mode_btn = Button.new()
	_room_mode_btn.text = "Mode: Private"
	Icons.apply_button_icon(_room_mode_btn, "crown", 15)
	_room_mode_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_room_mode_btn.custom_minimum_size = Vector2(0, 34)
	_style_tavern_btn(_room_mode_btn, Color(0.15, 0.11, 0.14, 0.94), Color(0.76, 0.56, 0.82, 0.84), false, 8)
	_room_mode_btn.pressed.connect(func():
		if mp_net != null and bool(mp_net.get("in_session")) and not bool(mp_net.get("is_host")):
			return
		play_click_sfx.emit()
		var order := [Config.MODE_PRIVATE, Config.MODE_UNRANKED, Config.MODE_RANKED]
		var idx := (order.find(_selected_match_mode) + 1) % order.size()
		_select_match_mode(str(order[idx]))
	)
	rules_row2.add_child(_room_mode_btn)

	var rules_row3 := HBoxContainer.new()
	rules_row3.add_theme_constant_override("separation", 6)
	rules_vb.add_child(rules_row3)

	_game_mode_btn = Button.new()
	_game_mode_btn.text = "FFA"
	_game_mode_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_game_mode_btn.custom_minimum_size = Vector2(0, 32)
	_style_tavern_btn(_game_mode_btn, Color(0.16, 0.12, 0.09, 0.94), Color(0.84, 0.68, 0.30, 0.86), false, 8)
	_game_mode_btn.pressed.connect(func():
		if mp_net == null or not bool(mp_net.get("is_host")):
			return
		play_click_sfx.emit()
		var order := [Config.GAME_MODE_FFA, Config.GAME_MODE_2V2, Config.GAME_MODE_KING, Config.GAME_MODE_RAID]
		var cur := str(mp_net.room_settings.get("game_mode", Config.GAME_MODE_FFA))
		var nxt := str(order[(order.find(cur) + 1) % order.size()])
		if mp_net.has_method("set_game_mode"):
			mp_net.set_game_mode(nxt)
	)
	rules_row3.add_child(_game_mode_btn)

	_chaos_btn = Button.new()
	_chaos_btn.text = "Chaos: OFF"
	_chaos_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_chaos_btn.custom_minimum_size = Vector2(0, 32)
	_style_tavern_btn(_chaos_btn, Color(0.15, 0.11, 0.14, 0.94), Color(0.76, 0.44, 0.62, 0.84), false, 8)
	_chaos_btn.pressed.connect(func():
		if mp_net == null or not bool(mp_net.get("is_host")):
			return
		play_click_sfx.emit()
		var cur := bool(mp_net.room_settings.get("chaos_events", false))
		if mp_net.has_method("set_chaos_events"):
			mp_net.set_chaos_events(not cur)
	)
	rules_row3.add_child(_chaos_btn)

	_secrets_btn = Button.new()
	_secrets_btn.text = "Secrets: OFF"
	_secrets_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_secrets_btn.custom_minimum_size = Vector2(0, 32)
	_style_tavern_btn(_secrets_btn, Color(0.12, 0.14, 0.18, 0.94), Color(0.52, 0.72, 0.88, 0.84), false, 8)
	_secrets_btn.pressed.connect(func():
		if mp_net == null or not bool(mp_net.get("is_host")):
			return
		play_click_sfx.emit()
		var cur := bool(mp_net.room_settings.get("secret_objectives", false))
		if mp_net.has_method("set_secret_objectives"):
			mp_net.set_secret_objectives(not cur)
	)
	rules_row3.add_child(_secrets_btn)

	_draft_mode_btn = Button.new()
	_draft_mode_btn.text = "Draft: OFF"
	_draft_mode_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_draft_mode_btn.custom_minimum_size = Vector2(0, 32)
	_style_tavern_btn(_draft_mode_btn, Color(0.18, 0.12, 0.22, 0.94), Color(0.84, 0.56, 0.96, 0.86), false, 8)
	_draft_mode_btn.pressed.connect(func():
		if mp_net == null or not bool(mp_net.get("is_host")):
			return
		play_click_sfx.emit()
		var order := [Config.DRAFT_NONE, Config.DRAFT_TRIPLE, Config.DRAFT_MEGA]
		var cur := str(mp_net.room_settings.get("draft_mode", Config.DRAFT_NONE))
		var nxt := str(order[(order.find(cur) + 1) % order.size()])
		_selected_draft_mode = nxt
		if mp_net.has_method("set_draft_mode"):
			mp_net.set_draft_mode(nxt)
	)
	rules_row3.add_child(_draft_mode_btn)

	# Compact Slim Table Chat
	var chat_pan := PanelContainer.new()
	chat_pan.custom_minimum_size = Vector2(390, 128)
	chat_pan.add_theme_stylebox_override("panel", _make_tavern_panel_sb(Color(0.06, 0.048, 0.036, 0.92), Color(0.54, 0.42, 0.24, 0.72), 1, 10, 8))
	mid_hb.add_child(chat_pan)
	var chat_vb := VBoxContainer.new()
	chat_vb.add_theme_constant_override("separation", 5)
	chat_pan.add_child(chat_vb)

	chat_rtl = RichTextLabel.new()
	chat_rtl.bbcode_enabled = true
	chat_rtl.scroll_following = true
	chat_rtl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	chat_rtl.add_theme_font_size_override("normal_font_size", 12)
	chat_rtl.add_theme_color_override("default_color", Color(0.92, 0.86, 0.74))
	chat_vb.add_child(chat_rtl)

	var chat_in_hb := HBoxContainer.new()
	chat_in_hb.add_theme_constant_override("separation", 6)
	chat_vb.add_child(chat_in_hb)
	chat_input = LineEdit.new()
	chat_input.max_length = 140
	chat_input.placeholder_text = _tr_mp("Type a message... [Enter]", "Napiš zprávu... [Enter]")
	chat_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chat_input.custom_minimum_size = Vector2(0, 30)
	_style_tavern_input(chat_input)
	chat_input.text_submitted.connect(func(_t: String): _send_chat_message())
	chat_in_hb.add_child(chat_input)
	chat_send_btn = Button.new()
	chat_send_btn.text = _tr_mp("Send", "Odeslat")
	chat_send_btn.custom_minimum_size = Vector2(72, 30)
	_style_tavern_btn(chat_send_btn, Color(0.18, 0.14, 0.09, 0.95), Color(0.76, 0.58, 0.28, 0.86), false, 6, false)
	chat_send_btn.pressed.connect(func():
		play_click_sfx.emit()
		_send_chat_message()
	)
	chat_in_hb.add_child(chat_send_btn)

	# Row 4: Dominant Footer CTA (EDIT DECK + Massive READY / START MATCH)
	var cta_hb := HBoxContainer.new()
	cta_hb.add_theme_constant_override("separation", 12)
	_room_view.add_child(cta_hb)

	_room_deck_btn = Button.new()
	_room_deck_btn.text = _tr_mp("EDIT DECK", "BALÍČEK")
	Icons.apply_button_icon(_room_deck_btn, "cards", 16)
	_room_deck_btn.custom_minimum_size = Vector2(160, 48)
	_style_tavern_btn(_room_deck_btn, Color(0.18, 0.13, 0.09, 0.96), Color(0.84, 0.66, 0.28, 0.88), true, 10)
	_room_deck_btn.pressed.connect(func():
		play_click_sfx.emit()
		_open_deck_builder_modal()
	)
	cta_hb.add_child(_room_deck_btn)

	ready_btn = Button.new()
	ready_btn.text = "READY UP"
	Icons.apply_button_icon(ready_btn, "mp_parry", 18)
	ready_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ready_btn.custom_minimum_size = Vector2(200, 48)
	_style_tavern_btn(ready_btn, Color(0.14, 0.26, 0.15, 0.98), Color(0.54, 0.92, 0.50, 0.94), true, 10)
	ready_btn.pressed.connect(func():
		play_click_sfx.emit()
		_local_ready = not _local_ready
		if mp_net:
			mp_net.toggle_ready(_local_ready)
	)
	cta_hb.add_child(ready_btn)

	start_btn = Button.new()
	start_btn.text = _tr_mp("START MATCH", "SPUSTIT PARTII")
	Icons.apply_button_icon(start_btn, "mp_grand_seal", 20)
	start_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	start_btn.custom_minimum_size = Vector2(240, 48)
	_style_tavern_btn(start_btn, Color(0.36, 0.16, 0.08, 0.98), Color(0.98, 0.78, 0.28, 0.98), true, 10)
	start_btn.pressed.connect(func():
		play_click_sfx.emit()
		_persist_ui_prefs()
		if mp_net:
			mp_net.start_match()
	)
	cta_hb.add_child(start_btn)


func _build_advanced_popover() -> void:
	_dev_settings_panel = PanelContainer.new()
	_dev_settings_panel.anchor_left = 1.0; _dev_settings_panel.anchor_right = 1.0
	_dev_settings_panel.anchor_top = 0.0; _dev_settings_panel.anchor_bottom = 0.0
	_dev_settings_panel.offset_left = -430; _dev_settings_panel.offset_right = -24
	_dev_settings_panel.offset_top = 74; _dev_settings_panel.offset_bottom = 356
	_dev_settings_panel.visible = false
	_dev_settings_panel.add_theme_stylebox_override("panel", _make_tavern_panel_sb(Color(0.06, 0.048, 0.040, 0.98), Color(0.76, 0.58, 0.26, 0.92), 2, 12, 14))
	add_child(_dev_settings_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	_dev_settings_panel.add_child(vb)

	var hdr := Label.new()
	hdr.text = _tr_mp("NETWORK & DEV OPTIONS", "SÍŤOVÁ A DEV NASTAVENÍ")
	_apply_font(hdr, true)
	hdr.add_theme_font_size_override("font_size", 13)
	hdr.add_theme_color_override("font_color", Color(1.0, 0.86, 0.44))
	vb.add_child(hdr)

	name_edit = LineEdit.new()
	name_edit.placeholder_text = "Duelist Name"
	name_edit.max_length = 24
	_style_tavern_input(name_edit)
	vb.add_child(name_edit)

	var net_hb := HBoxContainer.new()
	net_hb.add_theme_constant_override("separation", 6)
	vb.add_child(net_hb)
	ip_edit = LineEdit.new()
	ip_edit.text = "127.0.0.1"
	ip_edit.placeholder_text = "Direct IP"
	ip_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_tavern_input(ip_edit)
	net_hb.add_child(ip_edit)
	port_edit = LineEdit.new()
	port_edit.text = str(Config.DEFAULT_PORT)
	port_edit.custom_minimum_size = Vector2(78, 0)
	_style_tavern_input(port_edit)
	net_hb.add_child(port_edit)

	var act_hb := HBoxContainer.new()
	act_hb.add_theme_constant_override("separation", 8)
	vb.add_child(act_hb)
	host_btn = Button.new(); host_btn.text = "Host Direct"; host_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_tavern_btn(host_btn, Color(0.18, 0.14, 0.09, 0.95), Color(0.76, 0.58, 0.28, 0.86), false, 7, false)
	host_btn.pressed.connect(func(): _dev_settings_panel.visible = false; _on_host_pressed())
	act_hb.add_child(host_btn)
	join_btn = Button.new(); join_btn.text = "Join Direct"; join_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_tavern_btn(join_btn, Color(0.14, 0.18, 0.24, 0.95), Color(0.46, 0.72, 0.94, 0.86), false, 7, false)
	join_btn.pressed.connect(func(): _dev_settings_panel.visible = false; _on_join_pressed())
	act_hb.add_child(join_btn)

	# LAN / VPN / Public Readouts
	var vpn_hb := HBoxContainer.new()
	vb.add_child(vpn_hb)
	share_vpn_lbl = Label.new(); share_vpn_lbl.text = "VPN: -"; share_vpn_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	share_vpn_lbl.add_theme_font_size_override("font_size", 11); vpn_hb.add_child(share_vpn_lbl)
	copy_vpn_btn = Button.new(); copy_vpn_btn.text = "Copy"; copy_vpn_btn.visible = false
	_style_tavern_btn(copy_vpn_btn, Color(0.16, 0.13, 0.10, 0.9), Color(0.6, 0.5, 0.3), false, 5, false)
	copy_vpn_btn.pressed.connect(func(): _copy_and_toast(_vpn_copy_str, "VPN Address"))
	vpn_hb.add_child(copy_vpn_btn)

	var lan_hb := HBoxContainer.new()
	vb.add_child(lan_hb)
	share_lan_lbl = Label.new(); share_lan_lbl.text = "LAN: 127.0.0.1:%d" % Config.DEFAULT_PORT; share_lan_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	share_lan_lbl.add_theme_font_size_override("font_size", 11); lan_hb.add_child(share_lan_lbl)
	copy_lan_btn = Button.new(); copy_lan_btn.text = "Copy"
	_style_tavern_btn(copy_lan_btn, Color(0.16, 0.13, 0.10, 0.9), Color(0.6, 0.5, 0.3), false, 5, false)
	copy_lan_btn.pressed.connect(func(): _copy_and_toast(_lan_copy_str, "LAN Address"))
	lan_hb.add_child(copy_lan_btn)

	var pub_hb := HBoxContainer.new()
	vb.add_child(pub_hb)
	share_pub_lbl = Label.new(); share_pub_lbl.text = "UPnP: Ready on host"; share_pub_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	share_pub_lbl.add_theme_font_size_override("font_size", 11); pub_hb.add_child(share_pub_lbl)
	copy_pub_btn = Button.new(); copy_pub_btn.text = "Copy"; copy_pub_btn.visible = false
	_style_tavern_btn(copy_pub_btn, Color(0.16, 0.13, 0.10, 0.9), Color(0.6, 0.5, 0.3), false, 5, false)
	copy_pub_btn.pressed.connect(func(): _copy_and_toast(_pub_copy_str, "Public Address"))
	pub_hb.add_child(copy_pub_btn)

	var st_diag := Transport.get_steam_status()
	var tr_lbl := Label.new()
	tr_lbl.name = "TransportStatusLabel"
	tr_lbl.text = _tr_mp("Transport: ENet Active | Steam SDR: %s", "Síť: ENet aktivní | Steam SDR: %s") % ("Active" if bool(st_diag.get("available", false)) else "No GodotSteam Ext")
	tr_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tr_lbl.add_theme_font_size_override("font_size", 11)
	tr_lbl.add_theme_color_override("font_color", Color(0.76, 0.88, 0.72) if bool(st_diag.get("available", false)) else Color(0.78, 0.74, 0.64))
	vb.add_child(tr_lbl)

	dev_inspector_btn = Button.new()
	dev_inspector_btn.text = "Open 2D/3D Dev Asset Inspector"
	Icons.apply_button_icon(dev_inspector_btn, "settings", 14)
	_style_tavern_btn(dev_inspector_btn, Color(0.14, 0.12, 0.16, 0.94), Color(0.56, 0.48, 0.78, 0.84), false, 7, false)
	dev_inspector_btn.pressed.connect(func():
		play_click_sfx.emit()
		_dev_settings_panel.visible = false
		open_dev_inspector_requested.emit()
	)
	vb.add_child(dev_inspector_btn)

func _build_social_popover() -> void:
	_social_backdrop = PanelContainer.new()
	_social_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_social_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_social_backdrop.visible = false
	_social_backdrop.z_index = 20
	_social_backdrop.add_theme_stylebox_override("panel", _make_tavern_panel_sb(Color(0.01, 0.01, 0.015, 0.74), Color(0, 0, 0, 0), 0, 0, 0))
	add_child(_social_backdrop)

	var cen := CenterContainer.new()
	cen.set_anchors_preset(Control.PRESET_FULL_RECT)
	_social_backdrop.add_child(cen)

	_social_panel = PanelContainer.new()
	_social_panel.custom_minimum_size = Vector2(480, 420)
	_social_panel.visible = true
	_social_panel.add_theme_stylebox_override("panel", _make_tavern_panel_sb(Color(0.06, 0.048, 0.040, 0.98), Color(0.76, 0.58, 0.26, 0.92), 2, 12, 16))
	cen.add_child(_social_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	_social_panel.add_child(vb)

	var hdr_hb := HBoxContainer.new()
	vb.add_child(hdr_hb)
	var hdr := Label.new()
	hdr.text = _tr_mp("COSMETIC TITLE, FRIENDS & BOUNTIES", "TITUL, PŘÁTELÉ A ÚKOLY")
	hdr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_apply_font(hdr, true)
	hdr.add_theme_font_size_override("font_size", 13)
	hdr.add_theme_color_override("font_color", Color(1.0, 0.86, 0.44))
	hdr_hb.add_child(hdr)
	var close_soc := Button.new()
	close_soc.text = "✕"
	close_soc.custom_minimum_size = Vector2(28, 28)
	_style_tavern_btn(close_soc, Color(0.28, 0.11, 0.10, 0.95), Color(0.84, 0.36, 0.30, 0.86), false, 6, false)
	close_soc.pressed.connect(func():
		play_click_sfx.emit()
		_social_backdrop.visible = false
	)
	hdr_hb.add_child(close_soc)

	_title_cycle_btn = Button.new()
	_title_cycle_btn.text = "Title: Wanderer"
	_title_cycle_btn.custom_minimum_size = Vector2(0, 32)
	_style_tavern_btn(_title_cycle_btn, Color(0.16, 0.12, 0.08, 0.94), Color(0.78, 0.60, 0.26, 0.86), false, 7, false)
	_title_cycle_btn.pressed.connect(func():
		play_click_sfx.emit()
		var titles := AchievementManager.get_unlocked_titles(_profile, _lang)
		if titles.is_empty():
			return
		var idx := 0
		for ti in range(titles.size()):
			if str(titles[ti].get("label", "")) == _selected_cosmetic_title:
				idx = (ti + 1) % titles.size()
				break
		_selected_cosmetic_title = str(titles[idx].get("label", "Wanderer"))
		_refresh_social_popover()
		_push_deck_update()
	)
	vb.add_child(_title_cycle_btn)

	var add_hb := HBoxContainer.new()
	add_hb.add_theme_constant_override("separation", 6)
	vb.add_child(add_hb)
	_friend_name_edit = LineEdit.new()
	_friend_name_edit.placeholder_text = _tr_mp("Friend Name", "Jméno přítele")
	_friend_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_tavern_input(_friend_name_edit)
	add_hb.add_child(_friend_name_edit)
	_friend_ip_edit = LineEdit.new()
	_friend_ip_edit.placeholder_text = "IP:Port"
	_friend_ip_edit.custom_minimum_size = Vector2(130, 0)
	_style_tavern_input(_friend_ip_edit)
	add_hb.add_child(_friend_ip_edit)
	var add_b := Button.new()
	add_b.text = "+"
	add_b.custom_minimum_size = Vector2(36, 30)
	_style_tavern_btn(add_b, Color(0.14, 0.20, 0.14, 0.95), Color(0.48, 0.86, 0.56, 0.88), false, 6, false)
	add_b.pressed.connect(func():
		var fn := _friend_name_edit.text.strip_edges()
		var fip := _friend_ip_edit.text.strip_edges()
		if fip.is_empty():
			fip = "127.0.0.1"
		var parts := fip.split(":")
		var host_ip := parts[0]
		var host_port := int(parts[1]) if (parts.size() >= 2 and parts[1].is_valid_int()) else Config.DEFAULT_PORT
		if not fn.is_empty():
			History.add_friend(fn, host_ip, host_port)
			_friend_name_edit.text = ""
			_refresh_social_popover()
	)
	add_hb.add_child(add_b)

	var fscroll := ScrollContainer.new()
	fscroll.custom_minimum_size = Vector2(0, 140)
	fscroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(fscroll)
	_friends_list_vb = VBoxContainer.new()
	_friends_list_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_friends_list_vb.add_theme_constant_override("separation", 4)
	fscroll.add_child(_friends_list_vb)

	_bounties_lbl = Label.new()
	_bounties_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bounties_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apply_font(_bounties_lbl, false)
	_bounties_lbl.add_theme_font_size_override("font_size", 11)
	_bounties_lbl.add_theme_color_override("font_color", Color(0.86, 0.82, 0.72))
	vb.add_child(_bounties_lbl)

func _refresh_social_popover() -> void:
	if is_instance_valid(_title_cycle_btn):
		_title_cycle_btn.text = (_tr_mp("Title: %s", "Titul: %s")) % _selected_cosmetic_title
	if is_instance_valid(_friends_list_vb):
		for c in _friends_list_vb.get_children():
			_friends_list_vb.remove_child(c)
			c.queue_free()
		for f in History.get_friends():
			if not (f is Dictionary):
				continue
			var fd: Dictionary = f
			var rhb := HBoxContainer.new()
			rhb.add_theme_constant_override("separation", 6)
			_friends_list_vb.add_child(rhb)
			var fl := Label.new()
			fl.text = "%s (%s:%d)" % [str(fd.get("name", "")), str(fd.get("ip", "")), int(fd.get("port", Config.DEFAULT_PORT))]
			fl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			fl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			fl.add_theme_font_size_override("font_size", 11)
			rhb.add_child(fl)
			var jb := Button.new()
			jb.text = _tr_mp("Join", "Připojit")
			jb.custom_minimum_size = Vector2(64, 26)
			_style_tavern_btn(jb, Color(0.14, 0.18, 0.24, 0.95), Color(0.46, 0.72, 0.94, 0.86), false, 5, false)
			var cap_ip := str(fd.get("ip", "127.0.0.1"))
			var cap_port := int(fd.get("port", Config.DEFAULT_PORT))
			jb.pressed.connect(func():
				if is_instance_valid(ip_edit): ip_edit.text = cap_ip
				if is_instance_valid(port_edit): port_edit.text = str(cap_port)
				if is_instance_valid(_social_backdrop): _social_backdrop.visible = false
				_on_join_pressed()
			)
			rhb.add_child(jb)
	if is_instance_valid(_bounties_lbl):
		var bst := History.get_bounties()
		var lines: Array[String] = [_tr_mp("DAILY BOUNTIES (COSMETIC ONLY):", "DENNÍ ÚKOLY (POUZE KOSMETIKA):")]
		for b in Config.MP_BOUNTIES:
			var bid := str(b["id"])
			var rec: Dictionary = bst.get(bid, {})
			var mark := "✓" if bool(rec.get("done", false)) else "•"
			var title := LialoI18n.tr_field(b, "en", "cs", _lang)
			if title.is_empty():
				title = bid
			lines.append("%s %s (%d/%d)" % [mark, title, int(rec.get("progress", 0)), int(b.get("target", 1))])
		_bounties_lbl.text = "\n".join(lines)


func _select_match_mode(mode_id: String) -> void:
	_selected_match_mode = mode_id
	_in_match_room = true
	if mp_net != null and mp_net.has_method("set_match_mode"):
		mp_net.set_match_mode(mode_id)
	_refresh_controls()


func _open_deck_builder_modal() -> void:
	open_deck_builder_requested.emit()
	if is_instance_valid(_deck_builder_modal):
		_deck_builder_modal.queue_free()
		_deck_builder_modal = null

	_deck_builder_modal = PanelContainer.new()
	_deck_builder_modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_deck_builder_modal.anchor_left = 0.04; _deck_builder_modal.anchor_right = 0.96
	_deck_builder_modal.anchor_top = 0.04; _deck_builder_modal.anchor_bottom = 0.96
	_deck_builder_modal.add_theme_stylebox_override("panel", _make_tavern_panel_sb(Color(0.05, 0.038, 0.028, 0.98), Color(0.92, 0.72, 0.28, 0.96), 3, 14, 14))
	add_child(_deck_builder_modal)

	var modal_vb := VBoxContainer.new()
	modal_vb.add_theme_constant_override("separation", 8)
	_deck_builder_modal.add_child(modal_vb)

	var m_hdr := HBoxContainer.new()
	modal_vb.add_child(m_hdr)
	var m_title := Icons.make_icon_label_row("cards", "DECK BUILDER", 18, 16, Color(1.0, 0.88, 0.46))
	m_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m_hdr.add_child(m_title)

	var done_btn := Button.new()
	done_btn.text = "Save & Close"
	Icons.apply_button_icon(done_btn, "check", 15)
	done_btn.custom_minimum_size = Vector2(138, 34)
	_style_tavern_btn(done_btn, Color(0.16, 0.26, 0.14, 0.96), Color(0.56, 0.90, 0.46, 0.94), true, 8)
	done_btn.pressed.connect(func():
		play_click_sfx.emit()
		_close_deck_builder_modal()
	)
	m_hdr.add_child(done_btn)

	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	modal_vb.add_child(sc)

	var db_panel := DeckBuilderScript.new()
	db_panel.sfx_requested.connect(func(_sn: String): play_click_sfx.emit())
	db_panel.deck_changed.connect(func(updated_prof: Dictionary):
		_profile = updated_prof
		Catalog.save_profile(_profile)
		_load_vault_from_profile()
		selected_arch_id = str(_profile.get("selected_build_id", selected_arch_id))
		_push_deck_update()
	)
	sc.add_child(db_panel)
	db_panel.setup_builder(_profile, _lang)


func _close_deck_builder_modal() -> void:
	if is_instance_valid(_deck_builder_modal):
		_deck_builder_modal.queue_free()
		_deck_builder_modal = null
	_load_vault_from_profile()
	_push_deck_update()


func _play_entrance_anim() -> void:
	if not is_instance_valid(_main_panel) or not is_inside_tree():
		return
	_main_panel.modulate.a = 0.0
	var tw := _main_panel.create_tween()
	tw.tween_property(_main_panel, "modulate:a", 1.0, 0.20).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _show_toast(msg: String, is_err: bool = false) -> void:
	if not is_instance_valid(_toast_panel) or not is_instance_valid(_toast_lbl):
		return
	_toast_lbl.text = msg
	_toast_panel.add_theme_stylebox_override("panel", _make_tavern_panel_sb(
		Color(0.20, 0.08, 0.07, 0.96) if is_err else Color(0.10, 0.16, 0.11, 0.96),
		Color(0.98, 0.42, 0.36, 0.94) if is_err else Color(0.56, 0.92, 0.64, 0.94),
		2, 10, 10
	))
	_toast_panel.visible = true
	_toast_panel.modulate.a = 0.0
	if is_instance_valid(_toast_tween):
		_toast_tween.kill()
	if is_inside_tree():
		_toast_tween = _toast_panel.create_tween()
		_toast_tween.tween_property(_toast_panel, "modulate:a", 1.0, 0.15)
		_toast_tween.tween_interval(1.6)
		_toast_tween.tween_property(_toast_panel, "modulate:a", 0.0, 0.28)
		_toast_tween.tween_callback(func():
			if is_instance_valid(_toast_panel):
				_toast_panel.visible = false
		)


func _copy_and_toast(addr: String, label: String) -> void:
	play_click_sfx.emit()
	if addr.is_empty():
		return
	if DisplayServer.get_name() != "headless":
		DisplayServer.clipboard_set(addr)
	_show_toast("%s copied: %s" % [label, addr], false)


func _resolve_default_player_name() -> String:
	if Engine.has_singleton("Steam"):
		var steam_obj: Object = Engine.get_singleton("Steam")
		if steam_obj != null and steam_obj.has_method("getPersonaName"):
			var persona := str(steam_obj.getPersonaName()).strip_edges()
			if not persona.is_empty():
				return persona
	return TESTER_FALLBACK_NAMES[randi() % TESTER_FALLBACK_NAMES.size()]


func _apply_saved_prefs() -> void:
	var saved_name := str(_prefs.get("player_name", "")).strip_edges()
	if is_instance_valid(name_edit):
		name_edit.text = _resolve_default_player_name() if (saved_name.is_empty() or saved_name.begins_with("Duelist_")) else saved_name
	var saved_ip := str(_prefs.get("last_ip", "")).strip_edges()
	if not saved_ip.is_empty() and is_instance_valid(ip_edit):
		ip_edit.text = saved_ip
	var saved_port := int(_prefs.get("last_port", Config.DEFAULT_PORT))
	if saved_port >= 1024 and is_instance_valid(port_edit):
		port_edit.text = str(saved_port)
	_selected_match_mode = str(_prefs.get("last_mode", Config.MODE_UNRANKED))
	_active_saved_deck_id = str(_prefs.get("last_saved_deck_id", ""))
	selected_arch_id = str(_prefs.get("last_archetype_id", str(_profile.get("selected_build_id", "GUILLOTINE_ACES"))))
	selected_char_id = str(_prefs.get("last_character_id", selected_char_id))
	_selected_vista_era = str(_prefs.get("last_vista_era", "stredovek"))
	_update_vista_btn_label()
	_push_deck_update()


func _persist_ui_prefs() -> void:
	History.save_prefs({
		"player_name": name_edit.text.strip_edges() if is_instance_valid(name_edit) else "",
		"last_ip": ip_edit.text.strip_edges() if is_instance_valid(ip_edit) else "127.0.0.1",
		"last_port": maxi(1024, port_edit.text.to_int()) if is_instance_valid(port_edit) else Config.DEFAULT_PORT,
		"last_character_id": selected_char_id,
		"last_archetype_id": selected_arch_id,
		"last_vista_era": _selected_vista_era,
		"last_mode": _selected_match_mode,
		"last_saved_deck_id": _active_saved_deck_id,
	})


func _cycle_vista_era() -> void:
	if mp_net != null and bool(mp_net.get("in_session")) and not bool(mp_net.get("is_host")):
		return
	play_click_sfx.emit()
	var idx := 0
	for i in range(Config.VISTA_ERAS.size()):
		if str(Config.VISTA_ERAS[i]["id"]) == _selected_vista_era:
			idx = i
			break
	idx = (idx + 1) % Config.VISTA_ERAS.size()
	_selected_vista_era = str(Config.VISTA_ERAS[idx]["id"])
	_update_vista_btn_label()
	_persist_ui_prefs()
	if mp_net != null and bool(mp_net.get("in_session")) and bool(mp_net.get("is_host")):
		mp_net.set_vista_era(_selected_vista_era)


func _tr_mp(en_txt: String, cs_txt: String) -> String:
	return LialoI18n.tr_text(en_txt, cs_txt, _lang)


func _update_vista_btn_label() -> void:
	if not is_instance_valid(vista_btn):
		return
	for ve in Config.VISTA_ERAS:
		if str(ve["id"]) == _selected_vista_era:
			vista_btn.text = LialoI18n.tr_field(ve, "name", "name_cs", _lang)
			if vista_btn.text == "":
				vista_btn.text = _selected_vista_era
			Icons.apply_button_icon(vista_btn, str(ve.get("icon", "tavern")), 15)
			return


func _build_local_deck_cfg(arch_id: String) -> Dictionary:
	var b_combo: Array = _profile.get("bankai_combo", Catalog.get_deck_build(arch_id).get("default_bankai", ["CERVEN_E", "ZALUD_E", "ZELEN_E", "GULA_E"]))
	var arch := Config.get_archetype(arch_id)
	return {
		"archetype_id": arch_id,
		"extra_aces": int(arch.get("extra_aces", 2)),
		"character_id": selected_char_id,
		"power_cards": selected_power_cards.duplicate(),
		"table_relics": selected_table_relics.duplicate(),
		"passive_relics": selected_passive_relics.duplicate(),
		"bankai_combo": b_combo.duplicate(),
		"sword_skin": equipped_sword_id,
		"cosmetic_title": _selected_cosmetic_title,
	}


func _load_vault_from_profile() -> void:
	_lang = LialoI18n.normalize_language(str(Catalog.load_options().get("language", "cs")))
	_profile = Catalog.load_profile()
	selected_arch_id = str(_profile.get("selected_build_id", selected_arch_id))
	equipped_sword_id = str(_profile.get("equipped_sword", "SWORD_IRON"))
	var loadout: Dictionary = _profile.get("mp_loadout", {})
	selected_power_cards.clear()
	var mythic_cnt := 0
	for pv in loadout.get("power_cards", []):
		var pid := str(pv)
		if (pid in Catalog.ARCHIVED_CARD_IDS) or not Catalog.is_power_card_unlocked(_profile, pid):
			continue
		var pdata := Catalog.get_power_card(pid)
		if pdata.is_empty():
			continue
		if str(pdata.get("rarity", "")) == "Mythic":
			if mythic_cnt >= Config.MP_MAX_MYTHIC_POWER_CARDS:
				continue
			mythic_cnt += 1
		if not (pid in selected_power_cards):
			selected_power_cards.append(pid)
		if selected_power_cards.size() >= Config.MP_MAX_POWER_CARDS:
			break

	selected_table_relics.clear()
	for tv in loadout.get("table_relics", []):
		var tid := str(tv)
		if Catalog.is_table_relic_unlocked(_profile, tid) and not Catalog.get_table_relic(tid).is_empty() and not (tid in selected_table_relics):
			selected_table_relics.append(tid)
		if selected_table_relics.size() >= Config.MP_MAX_TABLE_RELICS:
			break

	selected_passive_relics.clear()
	for rv in loadout.get("passive_relics", []):
		var rid := str(rv)
		if not (rid in Catalog.ARCHIVED_RELIC_IDS) and not Catalog.is_relic_hidden(rid) and Catalog.is_relic_unlocked(_profile, rid) and not Catalog.get_relic(rid).is_empty() and not (rid in selected_passive_relics):
			selected_passive_relics.append(rid)
		if selected_passive_relics.size() >= Config.MP_MAX_PASSIVE_RELICS:
			break


func _push_deck_update() -> void:
	if mp_net != null:
		mp_net.local_deck_cfg = _build_local_deck_cfg(selected_arch_id)
		mp_net.update_local_deck(mp_net.local_deck_cfg)
	if is_instance_valid(_entry_deck_lbl):
		var b_loc := Catalog.get_deck_build_loc(selected_arch_id, _lang)
		var b_name := str(b_loc.get("name", selected_arch_id))
		var sw_name := str(Catalog.get_sword_skin_loc(equipped_sword_id, _lang).get("name", equipped_sword_id))
		var pass_info := Config.get_character_passive(selected_char_id)
		var pass_name := LialoI18n.tr_key(str(pass_info.get("name_key", "")), {}, str(pass_info.get("name", "")))
		_entry_deck_lbl.text = "%s: %s (%s)  •  Power %d/3  •  Relics %d/2  •  %s" % [
			_tr_mp("Active Build", "Balíček"),
			b_name, pass_name, selected_power_cards.size(), selected_table_relics.size(), sw_name
		]


func _on_practice_bots_pressed() -> void:
	play_click_sfx.emit()
	_persist_ui_prefs()
	_is_bot_practice = true
	_selected_match_mode = Config.MODE_PRIVATE
	_in_match_room = true
	if mp_net == null:
		_refresh_controls()
		return
	if not bool(mp_net.get("in_session")):
		var port := maxi(1024, int(port_edit.text.to_int())) if is_instance_valid(port_edit) else Config.DEFAULT_PORT
		var pname := name_edit.text if is_instance_valid(name_edit) else _resolve_default_player_name()
		mp_net.room_settings["vista_era"] = _selected_vista_era
		mp_net.room_settings["match_mode"] = Config.MODE_PRIVATE
		mp_net.room_settings["room_code"] = "BOTS"
		_room_code_str = "BOTS"
		if int(mp_net.host_room(port, pname, mp_net.local_deck_cfg)) == OK:
			for _b in range(3):
				mp_net.add_test_bot()
			_local_ready = true
	_refresh_controls()


func _on_play_match_pressed() -> void:
	_on_practice_bots_pressed()


func _on_private_join_pressed() -> void:
	play_click_sfx.emit()
	_persist_ui_prefs()
	_is_bot_practice = false
	if mp_net == null:
		return
	var raw_in := room_code_edit.text.strip_edges() if is_instance_valid(room_code_edit) else ""
	if raw_in.is_empty():
		_on_status_changed(_tr_mp("Enter a friend's IP or Room Code first.", "Zadej nejdříve IP kamaráda nebo kód stolu."), true)
		_in_match_room = false
		_refresh_controls()
		return
	var pname := name_edit.text if is_instance_valid(name_edit) else _resolve_default_player_name()
	var port := maxi(1024, int(port_edit.text.to_int())) if is_instance_valid(port_edit) else Config.DEFAULT_PORT
	var uri_dec := Transport.decode_invite_uri(raw_in)
	if bool(uri_dec.get("valid", false)):
		var parsed_ip := str(uri_dec.get("ip", ""))
		var parsed_port := int(uri_dec.get("port", port))
		var parsed_code := str(uri_dec.get("room_code", ""))
		if parsed_code != "":
			mp_net.room_settings["room_code"] = parsed_code
			_room_code_str = parsed_code
		if parsed_ip != "":
			if is_instance_valid(ip_edit):
				ip_edit.text = parsed_ip
			if is_instance_valid(port_edit):
				port_edit.text = str(parsed_port)
			mp_net.join_room(parsed_ip, parsed_port, pname, mp_net.local_deck_cfg)
			_local_ready = false
			_on_status_changed(_tr_mp("Connecting via invite %s:%d...", "Připojuji se přes pozvánku %s:%d...") % [parsed_ip, parsed_port], false)
			_refresh_controls()
			return
	if "." in raw_in or ":" in raw_in or raw_in.to_lower() == "localhost":
		var parts := raw_in.split(":")
		var target_ip := parts[0].strip_edges()
		if parts.size() >= 2 and parts[1].strip_edges().is_valid_int():
			port = maxi(1024, int(parts[1].strip_edges()))
		if is_instance_valid(ip_edit):
			ip_edit.text = target_ip
		if is_instance_valid(port_edit):
			port_edit.text = str(port)
		mp_net.join_room(target_ip, port, pname, mp_net.local_deck_cfg)
		_local_ready = false
		_on_status_changed(_tr_mp("Connecting to %s:%d...", "Připojuji se k %s:%d...") % [target_ip, port], false)
		_refresh_controls()
		return
	var rc := raw_in.to_upper()
	mp_net.room_settings["room_code"] = rc
	_room_code_str = rc
	var ip_fb := ip_edit.text.strip_edges() if is_instance_valid(ip_edit) else "127.0.0.1"
	if ip_fb.is_empty():
		ip_fb = "127.0.0.1"
	mp_net.join_room(ip_fb, port, pname, mp_net.local_deck_cfg)
	_local_ready = false
	_on_status_changed(_tr_mp("Joining Table [%s]...", "Připojuji se ke stolu [%s]...") % rc, false)
	_refresh_controls()


func _on_host_pressed() -> void:
	play_click_sfx.emit()
	_persist_ui_prefs()
	if mp_net == null:
		return
	var port := maxi(1024, int(port_edit.text.to_int())) if is_instance_valid(port_edit) else Config.DEFAULT_PORT
	var pname := name_edit.text if is_instance_valid(name_edit) else _resolve_default_player_name()
	mp_net.room_settings["vista_era"] = _selected_vista_era
	mp_net.room_settings["match_mode"] = _selected_match_mode
	if _selected_match_mode == Config.MODE_RANKED:
		mp_net.room_settings["rule_mode"] = Config.RULE_BALANCED_ARENA
	var rc := room_code_edit.text.strip_edges().to_upper() if is_instance_valid(room_code_edit) else ""
	if rc.is_empty():
		rc = mp_net.generate_room_code() if mp_net.has_method("generate_room_code") else "TAVERN"
		if is_instance_valid(room_code_edit):
			room_code_edit.text = rc
	mp_net.room_settings["room_code"] = rc
	_room_code_str = rc
	mp_net.host_room(port, pname, mp_net.local_deck_cfg)
	_local_ready = true
	_refresh_controls()


func _on_join_pressed() -> void:
	play_click_sfx.emit()
	_persist_ui_prefs()
	if mp_net == null:
		return
	var port := maxi(1024, int(port_edit.text.to_int())) if is_instance_valid(port_edit) else Config.DEFAULT_PORT
	var pname := name_edit.text if is_instance_valid(name_edit) else _resolve_default_player_name()
	mp_net.join_room(ip_edit.text, port, pname, mp_net.local_deck_cfg)
	_local_ready = false
	_in_match_room = true
	_refresh_controls()


func _on_lobby_updated(seats: Array, settings: Dictionary) -> void:
	_in_match_room = true
	_render_4_seats(seats, settings)
	if settings.has("vista_era"):
		_selected_vista_era = str(settings["vista_era"])
		_update_vista_btn_label()
	if settings.has("match_mode"):
		_selected_match_mode = str(settings["match_mode"])
	if settings.has("room_code") and not str(settings["room_code"]).is_empty():
		_room_code_str = str(settings["room_code"])
	var rm := str(settings.get("rule_mode", Config.RULE_CAMPAIGN_VAULT))
	if is_instance_valid(rule_btn):
		rule_btn.text = _tr_mp("Rules: Balanced Arena", "Pravidla: Vyvážená aréna") if rm == Config.RULE_BALANCED_ARENA else _tr_mp("Rules: Campaign Vault", "Pravidla: Trezor kampaně")
		Icons.apply_button_icon(rule_btn, "trophy" if rm == Config.RULE_BALANCED_ARENA else "shield", 15)
	if is_instance_valid(_game_mode_btn):
		var gm := str(settings.get("game_mode", Config.GAME_MODE_FFA))
		var gmeta := Config.get_game_mode_info(gm)
		_game_mode_btn.text = LialoI18n.tr_field(gmeta, "en", "cs", _lang)
		if _game_mode_btn.text.is_empty():
			_game_mode_btn.text = gm
	if is_instance_valid(_chaos_btn):
		var ce := bool(settings.get("chaos_events", false))
		_chaos_btn.text = _tr_mp("Chaos: ON", "Chaos: ZAP") if ce else _tr_mp("Chaos: OFF", "Chaos: VYP")
	if is_instance_valid(_secrets_btn):
		var se := bool(settings.get("secret_objectives", false))
		_secrets_btn.text = _tr_mp("Secrets: ON", "Tajné: ZAP") if se else _tr_mp("Secrets: OFF", "Tajné: VYP")
	if is_instance_valid(_draft_mode_btn):
		var dm := str(settings.get("draft_mode", Config.DRAFT_NONE))
		_selected_draft_mode = dm
		if dm == Config.DRAFT_TRIPLE:
			_draft_mode_btn.text = LialoI18n.tr_key("ui.mp_lobby.draft_triple_lbl", {}, "Draft: Triple")
		elif dm == Config.DRAFT_MEGA:
			_draft_mode_btn.text = LialoI18n.tr_key("ui.mp_lobby.draft_mega_lbl", {}, "Draft: Mega")
		else:
			_draft_mode_btn.text = LialoI18n.tr_key("ui.mp_lobby.draft_off_lbl", {}, "Draft: OFF")
	_refresh_controls()


func _render_4_seats(seats: Array, settings: Dictionary) -> void:
	if not is_instance_valid(_seats_grid):
		return
	for c in _seats_grid.get_children():
		c.queue_free()
	var rm := str(settings.get("rule_mode", Config.RULE_CAMPAIGN_VAULT))
	var prev_cnt := _last_seat_count
	_last_seat_count = seats.size()
	var in_s: bool = (mp_net != null and bool(mp_net.get("in_session")))
	var is_h: bool = (mp_net != null and bool(mp_net.get("is_host")))

	for slot_i in range(Config.MAX_PLAYERS):
		if slot_i < seats.size():
			var s: Dictionary = seats[slot_i]
			var si := int(s["seat_idx"])
			var is_rdy := bool(s["ready"])
			var is_bot := bool(s.get("is_bot", false))
			var card := PanelContainer.new()
			card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			card.size_flags_vertical = Control.SIZE_EXPAND_FILL
			var border_col := Color(0.42, 0.92, 0.52, 0.92) if is_rdy else Color(0.62, 0.46, 0.26, 0.78)
			card.add_theme_stylebox_override("panel", _make_tavern_panel_sb(Color(0.115, 0.085, 0.062, 0.96), border_col, 2, 12, 12))

			var vb := VBoxContainer.new()
			vb.add_theme_constant_override("separation", 6)
			card.add_child(vb)

			var top_hb := HBoxContainer.new()
			top_hb.add_theme_constant_override("separation", 8)
			vb.add_child(top_hb)

			var seat_icon := "crown" if si == 0 else ("players" if is_bot else "check")
			var seat_col := Color(1.0, 0.84, 0.34) if si == 0 else (Color(0.64, 0.78, 0.96) if is_bot else Color(0.92, 0.88, 0.78))
			top_hb.add_child(Icons.make_icon_rect(seat_icon, 22, seat_col))

			var name_lbl := Label.new()
			var raw_sname := str(s["name"]).replace(" [BOT]", "")
			var role_tag := _tr_mp("HOST", "HOST") if si == 0 else (_tr_mp("BOT", "BOT") if is_bot else _tr_mp("PLAYER", "HRÁČ"))
			name_lbl.text = "%s  [%s]" % [raw_sname, role_tag]
			name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_apply_font(name_lbl, true)
			name_lbl.add_theme_font_size_override("font_size", 16)
			name_lbl.add_theme_color_override("font_color", Color(0.98, 0.94, 0.82))
			top_hb.add_child(name_lbl)

			if is_h and si > 0:
				var kick := Button.new()
				kick.text = "✕"
				kick.custom_minimum_size = Vector2(28, 28)
				_style_tavern_btn(kick, Color(0.28, 0.11, 0.10, 0.95), Color(0.84, 0.36, 0.30, 0.86), false, 6, false)
				kick.pressed.connect(func(): mp_net.remove_seat(si))
				top_hb.add_child(kick)

			var raw_dcfg: Dictionary = s.get("deck_cfg", {})
			var eff_dcfg := Config.sanitize_deck_cfg(raw_dcfg, rm)
			var arch := Config.get_archetype(str(eff_dcfg.get("archetype_id", "GUILLOTINE_ACES")))
			var info_lbl := Label.new()
			info_lbl.text = _tr_mp("%s • %d Power • %d Relics", "%s • %d Spec. • %d Relikvií") % [
				str(arch["name"]),
				(eff_dcfg.get("power_cards", []) as Array).size(),
				(eff_dcfg.get("table_relics", []) as Array).size()
			]
			info_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
			_apply_font(info_lbl, false)
			info_lbl.add_theme_font_size_override("font_size", 13)
			info_lbl.add_theme_color_override("font_color", Color(0.78, 0.72, 0.60))
			vb.add_child(info_lbl)

			var stamp := PanelContainer.new()
			var s_bg := Color(0.10, 0.28, 0.14, 0.94) if is_rdy else Color(0.22, 0.15, 0.08, 0.88)
			var s_bd := Color(0.46, 0.96, 0.56, 0.94) if is_rdy else Color(0.78, 0.60, 0.28, 0.75)
			stamp.add_theme_stylebox_override("panel", _make_tavern_panel_sb(s_bg, s_bd, 1, 7, 5))
			vb.add_child(stamp)
			var r_lbl := Label.new()
			r_lbl.text = _tr_mp("READY", "PŘIPRAVEN") if is_rdy else _tr_mp("WAITING...", "ČEKÁNÍ...")
			r_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			_apply_font(r_lbl, true)
			r_lbl.add_theme_font_size_override("font_size", 12)
			r_lbl.add_theme_color_override("font_color", Color(0.60, 1.0, 0.68) if is_rdy else Color(0.96, 0.84, 0.56))
			stamp.add_child(r_lbl)

			_seats_grid.add_child(card)
			if slot_i >= prev_cnt and is_inside_tree():
				card.modulate.a = 0.0
				var tw := card.create_tween()
				tw.tween_property(card, "modulate:a", 1.0, 0.20)
		else:
			var emp := PanelContainer.new()
			emp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			emp.size_flags_vertical = Control.SIZE_EXPAND_FILL
			emp.add_theme_stylebox_override("panel", _make_tavern_panel_sb(Color(0.06, 0.048, 0.036, 0.58), Color(0.42, 0.32, 0.22, 0.42), 1, 12, 12))
			var evb := VBoxContainer.new()
			evb.alignment = BoxContainer.ALIGNMENT_CENTER
			evb.add_theme_constant_override("separation", 8)
			emp.add_child(evb)

			var elbl := Label.new()
			elbl.text = "SEAT %d — OPEN CHAIR" % (slot_i + 1)
			elbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			_apply_font(elbl, true)
			elbl.add_theme_font_size_override("font_size", 14)
			elbl.add_theme_color_override("font_color", Color(0.62, 0.56, 0.46, 0.80))
			evb.add_child(elbl)

			if in_s and is_h:
				var bot_btn := Button.new()
				bot_btn.text = "+ Add Bot"
				Icons.apply_button_icon(bot_btn, "players", 14)
				bot_btn.custom_minimum_size = Vector2(130, 32)
				bot_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
				_style_tavern_btn(bot_btn, Color(0.16, 0.13, 0.10, 0.94), Color(0.72, 0.56, 0.28, 0.86), false, 7, false)
				bot_btn.pressed.connect(func():
					play_click_sfx.emit()
					if mp_net:
						mp_net.add_test_bot()
				)
				evb.add_child(bot_btn)

			_seats_grid.add_child(emp)


func _send_chat_message() -> void:
	if not is_instance_valid(chat_input):
		return
	var txt := chat_input.text.strip_edges()
	if txt.is_empty():
		return
	if mp_net != null and bool(mp_net.get("in_session")) and mp_net.has_method("send_lobby_chat"):
		mp_net.send_lobby_chat(txt)
		chat_input.clear()


func _on_lobby_chat_received(sender_name: String, text: String) -> void:
	var safe_sender := sender_name.replace("[", "[lb]")
	var safe_text := text.replace("[", "[lb]")
	_chat_lines.append("[color=#ffd966]%s:[/color] %s" % [safe_sender, safe_text])
	if _chat_lines.size() > 30:
		_chat_lines.pop_front()
	if is_instance_valid(chat_rtl):
		chat_rtl.text = "\n".join(_chat_lines)


func _on_status_changed(msg: String, is_err: bool) -> void:
	if is_instance_valid(status_lbl):
		status_lbl.text = msg
		status_lbl.add_theme_color_override("font_color", Color(1.0, 0.44, 0.38) if is_err else Color(0.74, 0.96, 0.80))
	if is_err:
		_show_toast(msg, true)
	_refresh_controls()


func _on_host_network_ready(info: Dictionary) -> void:
	if not is_instance_valid(share_lan_lbl):
		return
	var port := int(info.get("port", Config.DEFAULT_PORT))
	var vpn_ip := str(info.get("vpn_ip", ""))
	var lan_ip := str(info.get("lan_ip", "127.0.0.1"))
	var pub_ip := str(info.get("public_ip", ""))
	var upnp_ok := bool(info.get("upnp_ok", false))
	var rc := str(mp_net.room_settings.get("room_code", "")) if mp_net != null else ""
	if not rc.is_empty():
		_room_code_str = rc
	_vpn_copy_str = ("%s:%d" % [vpn_ip, port]) if not vpn_ip.is_empty() else ""
	share_vpn_lbl.text = "VPN: " + (_vpn_copy_str if not _vpn_copy_str.is_empty() else "-")
	copy_vpn_btn.visible = not _vpn_copy_str.is_empty()
	_lan_copy_str = "%s:%d" % [lan_ip, port]
	share_lan_lbl.text = "LAN: " + _lan_copy_str
	if upnp_ok and not pub_ip.is_empty():
		_pub_copy_str = "%s:%d" % [pub_ip, port]
		share_pub_lbl.text = "Public: " + _pub_copy_str
		copy_pub_btn.visible = true
	else:
		_pub_copy_str = ""
		share_pub_lbl.text = "UPnP off (Use LAN/VPN)"
		copy_pub_btn.visible = false
	_refresh_controls()


func _refresh_controls() -> void:
	var in_s: bool = (mp_net != null and bool(mp_net.get("in_session")))
	var is_h: bool = (mp_net != null and bool(mp_net.get("is_host")))
	var show_room: bool = _in_match_room or in_s

	if is_instance_valid(_entry_view):
		_entry_view.visible = not show_room
	if is_instance_valid(_room_view):
		_room_view.visible = show_room

	if is_instance_valid(_conn_dot_lbl):
		if not in_s:
			_conn_dot_lbl.text = LialoI18n.tr_key("ui.mp_lobby.status_ready", {}, "Ready (LAN / VPN)")
			_conn_dot_lbl.add_theme_color_override("font_color", Color(0.76, 0.90, 0.62))
			if is_instance_valid(_conn_dot_icon):
				_conn_dot_icon.modulate = Color(0.76, 0.90, 0.62)
		elif is_h:
			_conn_dot_lbl.text = LialoI18n.tr_key("ui.mp_lobby.status_hosting", {}, "Hosting (LAN / VPN)")
			_conn_dot_lbl.add_theme_color_override("font_color", Color(0.45, 0.96, 0.62))
			if is_instance_valid(_conn_dot_icon):
				_conn_dot_icon.modulate = Color(0.45, 0.96, 0.62)
		else:
			_conn_dot_lbl.text = LialoI18n.tr_key("ui.mp_lobby.status_connected", {}, "Connected (LAN / VPN)")
			_conn_dot_lbl.add_theme_color_override("font_color", Color(0.48, 0.88, 1.0))
			if is_instance_valid(_conn_dot_icon):
				_conn_dot_icon.modulate = Color(0.48, 0.88, 1.0)

	if show_room:
		if is_instance_valid(_room_title_lbl):
			if _is_bot_practice:
				_room_title_lbl.text = LialoI18n.tr_key("ui.mp_lobby.room_bots", {}, "PRACTICE VS BOTS  •  4-Player Tavern")
			elif _selected_match_mode == Config.MODE_RANKED:
				_room_title_lbl.text = LialoI18n.tr_key("ui.mp_lobby.room_balanced", {}, "BALANCED ARENA  •  LAN / VPN")
			else:
				_room_title_lbl.text = LialoI18n.tr_key("ui.mp_lobby.room_private", {}, "PRIVATE LAN / VPN TABLE  •  2–4 Players")
		if is_instance_valid(copy_code_btn):
			var rc_disp := _room_code_str if not _room_code_str.is_empty() else "LOCAL"
			copy_code_btn.text = "CODE: %s  (COPY)" % rc_disp
		if is_instance_valid(_room_mode_btn):
			_room_mode_btn.text = "Mode: %s" % _selected_match_mode.capitalize()
			_room_mode_btn.disabled = in_s and not is_h
		if is_instance_valid(rule_btn):
			rule_btn.disabled = not (in_s and is_h)
		if is_instance_valid(vista_btn):
			vista_btn.disabled = in_s and not is_h
		if is_instance_valid(ready_btn):
			ready_btn.visible = in_s and not is_h
			ready_btn.text = "Cancel Ready" if _local_ready else "READY UP"
			Icons.apply_button_icon(ready_btn, "cross" if _local_ready else "check", 18)
		if is_instance_valid(start_btn):
			start_btn.visible = in_s and is_h
			if in_s and is_h and mp_net != null:
				var chk: Dictionary = mp_net.can_start_match()
				start_btn.disabled = not bool(chk["ok"])
				start_btn.tooltip_text = str(chk["reason"])
		if in_s and _last_seat_count == 0 and mp_net != null and not mp_net.lobby_seats.is_empty():
			_render_4_seats(mp_net.lobby_seats, mp_net.room_settings)

	if is_instance_valid(host_btn): host_btn.disabled = in_s
	if is_instance_valid(join_btn): join_btn.disabled = in_s


func _connect_steam_bridge_signals() -> void:
	if mp_net == null or mp_net.get("steam_bridge") == null:
		return
	var sb: Object = mp_net.get("steam_bridge")
	if sb.has_signal("matchmaking_tick") and not sb.is_connected("matchmaking_tick", Callable(self, "_on_steam_mm_tick")):
		sb.connect("matchmaking_tick", Callable(self, "_on_steam_mm_tick"))
	if sb.has_signal("matchmaking_found_lobby") and not sb.is_connected("matchmaking_found_lobby", Callable(self, "_on_steam_mm_found")):
		sb.connect("matchmaking_found_lobby", Callable(self, "_on_steam_mm_found"))
	if sb.has_signal("private_lobby_created") and not sb.is_connected("private_lobby_created", Callable(self, "_on_steam_priv_created")):
		sb.connect("private_lobby_created", Callable(self, "_on_steam_priv_created"))
	if sb.has_signal("steam_error") and not sb.is_connected("steam_error", Callable(self, "_on_steam_err")):
		sb.connect("steam_error", Callable(self, "_on_steam_err"))


func _on_find_1v1_pressed() -> void:
	play_click_sfx.emit()
	_persist_ui_prefs()
	if mp_net == null or mp_net.get("steam_bridge") == null:
		return
	var sb: Object = mp_net.get("steam_bridge")
	var st := History.get_player_stats()
	sb.call("start_random_1v1_matchmaking", int(st.get("elo", 1000)), _selected_draft_mode, true)


func _on_invite_steam_1v1_pressed() -> void:
	play_click_sfx.emit()
	_persist_ui_prefs()
	if mp_net != null and mp_net.get("steam_bridge") != null and bool(mp_net.get("steam_bridge").call("is_steam_p2p_available")):
		mp_net.get("steam_bridge").call("create_private_1v1_lobby", _selected_draft_mode, _selected_vista_era)
		return
	_is_bot_practice = false
	_select_match_mode(Config.MODE_PRIVATE)
	_on_host_pressed()
	_copy_and_toast(_get_best_lan_invite_addr(), "LAN/VPN Invite")


func _on_quick_draft_1v1_pressed() -> void:
	play_click_sfx.emit()
	_selected_draft_mode = Config.DRAFT_MEGA if _selected_draft_mode == Config.DRAFT_TRIPLE else Config.DRAFT_TRIPLE
	if is_instance_valid(_mm_draft_btn):
		_mm_draft_btn.text = LialoI18n.tr_key("ui.mp_lobby.draft_1v1_mega", {}, "1v1 MEGA DRAFT") if _selected_draft_mode == Config.DRAFT_MEGA else LialoI18n.tr_key("ui.mp_lobby.draft_1v1_triple", {}, "1v1 TRIPLE DRAFT")
	if mp_net != null and mp_net.has_method("launch_1v1_bot_match"):
		var pname := name_edit.text if is_instance_valid(name_edit) else _resolve_default_player_name()
		mp_net.launch_1v1_bot_match(pname, mp_net.local_deck_cfg, _selected_draft_mode, _selected_vista_era)


func _on_steam_mm_tick(_elapsed: float, status_txt: String, bot_ready: bool) -> void:
	_on_status_changed(status_txt, false)
	if is_instance_valid(_mm_bot_offer_btn):
		_mm_bot_offer_btn.visible = bot_ready


func _on_steam_mm_found(_lobby_id: int, host_steam_id: int, draft_mode: String, as_host: bool) -> void:
	if mp_net == null:
		return
	var pname := name_edit.text if is_instance_valid(name_edit) else _resolve_default_player_name()
	if as_host:
		var peer := SteamMpBridge.create_steam_peer_host()
		if peer != null:
			mp_net.host_steam_lobby(peer, pname, mp_net.local_deck_cfg, {"draft_mode": draft_mode, "match_mode": Config.MODE_RANKED, "vista_era": _selected_vista_era})
	else:
		var peer := SteamMpBridge.create_steam_peer_client(host_steam_id)
		if peer != null:
			mp_net.join_steam_lobby(peer, pname, mp_net.local_deck_cfg)


func _on_steam_priv_created(_lobby_id: int, _invite_sent: bool) -> void:
	if mp_net == null:
		return
	var peer := SteamMpBridge.create_steam_peer_host()
	if peer != null:
		var pname := name_edit.text if is_instance_valid(name_edit) else _resolve_default_player_name()
		mp_net.host_steam_lobby(peer, pname, mp_net.local_deck_cfg, {"draft_mode": _selected_draft_mode, "match_mode": Config.MODE_PRIVATE, "vista_era": _selected_vista_era})


func _on_steam_err(msg: String) -> void:
	_on_status_changed(msg, true)
