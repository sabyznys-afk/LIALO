class_name RegionalMap25D
extends Control

const LialoTheme := preload("res://scripts/ui/lialo_theme.gd")
const CampaignStopProfiles := preload("res://scripts/campaign/campaign_stop_profiles.gd")
const CampaignEncounterAtlas := preload("res://scripts/campaign/campaign_encounter_atlas.gd")
const RegionalEnvDiorama25D := preload("res://scripts/ui/regional_env_diorama_25d.gd")
const ResourceStreamer := preload("res://scripts/core/resource_streamer.gd")
const UiMotion := preload("res://scripts/ui/ui_motion.gd")
const Toon := preload("res://scripts/toon_style.gd")

signal battle_requested(era_id: String, stage_idx: int)
signal encounter_requested(era_id: String, encounter_idx: int)
signal back_to_world_requested()
signal story_replay_requested(era_id: String, stage_idx: int)
signal deck_requested()
signal shop_requested()
signal side_contract_requested(contract_id: String)
signal tavern_event_requested(era_id: String)

const WOODCUT_CLOUD_TEX := preload("res://assets/map/woodcut_storm_cloud.png")

const MAP_TEXTURES := {
	"antika": "res://assets/maps/terrain_antika.png",
	"rim": "res://assets/maps/terrain_rim.png",
	"stredovek": "res://assets/maps/terrain_stredovek.png",
	"objavy": "res://assets/maps/terrain_objavy.png",
	"prohibicia": "res://assets/maps/terrain_prohibicia.png",
}

const ERA_TITLES_EN := {
	"antika": "ANCIENT EGYPT — NILE EXPEDITION",
	"rim": "ROMAN EMPIRE — MEDITERRANEAN CAMPAIGN",
	"stredovek": "MEDIEVAL EUROPE — CROWN ROAD",
	"objavy": "AGE OF PIRACY — CARIBBEAN SEAS",
	"prohibicia": "PROHIBITION USA — SYNDICATE TRAIL",
}

const ERA_TITLES_CS := {
	"antika": "STAROVĚKÝ EGYPT — VÝPRAVA PO NILU",
	"rim": "ŘÍMSKÁ ŘÍŠE — STŘEDOMOŘSKÁ KAMPANĚ",
	"stredovek": "STŘEDOVĚKÁ EVROPA — KRÁLOVSKÁ CESTA",
	"objavy": "VĚK PIRÁTŮ — KARIBSKÉ MOŘE",
	"prohibicia": "PROHIBICE USA — STOPA SYNDIKÁTU",
}

var _era_id: String = "antika"
var _lang: String = "en"
var _prof: Dictionary = {}
var _stages: Array = []
var _unlocked_max_idx: int = 0
var _era_cleared: bool = false
var _selected_idx: int = 0
var _hovered_idx: int = -1
var _parallax_offset: Vector2 = Vector2.ZERO
var _pulse_time: float = 0.0
var _drag_pending: bool = false
var _dragging: bool = false
var _drag_button: int = 0
var _drag_start: Vector2 = Vector2.ZERO
var _drag_last: Vector2 = Vector2.ZERO
var _suppress_next_click: bool = false

var _map_tex_rect: TextureRect
var _env_diorama: SubViewportContainer
var _trail_canvas: _RegionalTrailCanvas
var _pins_layer: Control
var _pin_buttons: Array[Button] = []
var _pin_rings: Array[Panel] = []
var _pin_labels: Array[Label] = []
var _top_bar: HBoxContainer
var _nav_dock: PanelContainer
var _zoom_lbl: Label
var _nav_zoom_in_btn: Button
var _nav_zoom_out_btn: Button
var _nav_reset_btn: Button

var _era_title_lbl: Label
var _back_btn: Button
var _gold_prog_lbl: Label
var _deck_btn: Button
var _shop_btn: Button
var _contracts_btn: Button
var _event_btn: Button
var _contracts_drawer: PanelContainer
var _contracts_vbox: VBoxContainer
var _synergy_pill_pan: PanelContainer
var _synergy_pill_lbl: Label
var _synergy_summary_cache: String = ""
var _info_panel: PanelContainer
var _info_city_lbl: Label
var _info_opp_lbl: Label
var _info_stats_lbl: Label
var _info_mod_lbl: Label
var _enter_btn: Button
var _story_btn: Button

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()

func _draw_woodcut_compass_rose(c: Control, center: Vector2, radius: float, t: float) -> void:
	var ink := Color(0.08, 0.05, 0.03, 0.86)
	var parchment := Color(0.92, 0.83, 0.62, 0.78)
	var gold := Color(0.88, 0.68, 0.24, 0.90)
	c.draw_circle(center, radius + 3.0, Color(0.06, 0.04, 0.02, 0.34))
	c.draw_arc(center, radius, 0.0, TAU, 48, ink, 2.2, true)
	c.draw_arc(center, radius * 0.80, 0.0, TAU, 36, gold, 1.3, true)
	for tick_i in range(16):
		var a := float(tick_i) * TAU / 16.0
		var r0 := radius * (0.76 if tick_i % 2 == 0 else 0.86)
		c.draw_line(center + Vector2.from_angle(a) * r0, center + Vector2.from_angle(a) * radius, ink, 1.4, true)
	var rot := 0.0 if UiMotion.is_reduced_motion() else (t * 0.08 + sin(t * 0.55) * 0.06)
	for pt_i in range(8):
		var a := rot + float(pt_i) * TAU / 8.0
		var tip := center + Vector2.from_angle(a) * (radius * (0.94 if pt_i % 2 == 0 else 0.66))
		var left := center + Vector2.from_angle(a - 0.28) * (radius * 0.20)
		var right := center + Vector2.from_angle(a + 0.28) * (radius * 0.20)
		c.draw_colored_polygon(PackedVector2Array([center, tip, left]), gold if pt_i == 0 else ink)
		c.draw_colored_polygon(PackedVector2Array([center, tip, right]), parchment)
		c.draw_line(left, tip, ink, 1.1, true)
		c.draw_line(tip, right, ink, 1.1, true)
	c.draw_circle(center, radius * 0.13, gold)
	c.draw_arc(center, radius * 0.13, 0.0, TAU, 16, ink, 1.4, true)


func _draw_woodcut_cloud_bank(c: Control, center: Vector2, stage_idx: int, t: float) -> void:
	# Textured hand-engraved copperplate woodcut storm cloud cluster covering locked locations
	var osc_map := UiMotion.motion_scale()
	var drift_x := sin(t * 0.72 + float(stage_idx) * 1.9) * 4.5 * osc_map
	var drift_y := cos(t * 0.58 + float(stage_idx) * 1.3) * 2.4 * osc_map
	var o := center + Vector2(drift_x, -6.0 + drift_y)

	if WOODCUT_CLOUD_TEX != null:
		var cw := 162.0
		var ch := 118.0
		var bob2 := sin(t * 0.95 + float(stage_idx)) * 2.5 * osc_map
		# Soft sepia drop shadow on parchment beneath storm cloud
		c.draw_texture_rect(WOODCUT_CLOUD_TEX, Rect2(o - Vector2(cw * 0.50, ch * 0.54) + Vector2(4.0, 7.0), Vector2(cw, ch)), false, Color(0.06, 0.04, 0.02, 0.42))
		# Trailing flanking wisp cloud shifted gently
		c.draw_texture_rect(WOODCUT_CLOUD_TEX, Rect2(o - Vector2(cw * 0.44, ch * 0.48) + Vector2(12.0 + bob2, 4.0), Vector2(cw * 0.88, ch * 0.86)), false, Color(0.84, 0.78, 0.68, 0.88))
		# Primary foreground engraved cumulus storm cloud
		c.draw_texture_rect(WOODCUT_CLOUD_TEX, Rect2(o - Vector2(cw * 0.52, ch * 0.58), Vector2(cw, ch)), false, Color(0.95, 0.90, 0.80, 0.96))
		return

	# Vector fallback if texture missing
	var ink := Color(0.06, 0.045, 0.035, 0.94)
	var shadow_col := Color(0.28, 0.24, 0.20, 0.90)
	var mid_col := Color(0.66, 0.58, 0.45, 0.92)
	var cream_top := Color(0.92, 0.85, 0.70, 0.94)

	# Trailing swirling wind wisps around cloud base
	for wi in range(4):
		var wy := 16.0 + float(wi) * 7.0
		var wx := -56.0 + float(wi) * 12.0 + sin(t * 1.4 + float(wi)) * 5.0
		c.draw_line(o + Vector2(wx, wy), o + Vector2(wx + 42.0, wy - 3.0), Color(0.10, 0.07, 0.05, 0.55), 1.8, true)

	# Shadowed dark charcoal cumulus under-puffs
	var under_puffs := [
		[Vector2(-38.0, 12.0), 26.0],
		[Vector2(38.0, 11.0), 25.0],
		[Vector2(-12.0, 18.0), 30.0],
		[Vector2(16.0, 17.0), 28.0],
	]
	for up in under_puffs:
		var p: Vector2 = o + up[0]
		var r: float = up[1]
		c.draw_circle(p, r + 2.2, ink)
		c.draw_circle(p, r, shadow_col)

	# Layered sunlit mid & cream top cloud puffs
	var body_puffs := [
		[Vector2(-46.0, 2.0), 22.0, mid_col],
		[Vector2(46.0, 2.0), 22.0, mid_col],
		[Vector2(-24.0, -8.0), 27.0, mid_col],
		[Vector2(24.0, -7.0), 26.0, mid_col],
		[Vector2(0.0, 2.0), 30.0, mid_col],
		[Vector2(-20.0, -14.0), 22.0, cream_top],
		[Vector2(20.0, -13.0), 21.0, cream_top],
		[Vector2(0.0, -20.0), 26.0, cream_top],
		[Vector2(0.0, -4.0), 23.0, cream_top],
	]
	for bp in body_puffs:
		var p: Vector2 = o + bp[0]
		var r: float = bp[1]
		var col: Color = bp[2]
		c.draw_circle(p, r + 1.8, ink)
		c.draw_circle(p, r, col)

	# Engraved woodcut burin crosshatch shading along the lower-right cumulus folds
	for hk in range(-4, 5):
		var hx := float(hk) * 9.0
		c.draw_line(o + Vector2(hx - 6.0, 22.0), o + Vector2(hx + 7.0, 7.0), Color(0.06, 0.04, 0.03, 0.58), 1.4, true)


func _draw_unlocked_city_accent(c: Control, base: Vector2, stage_idx: int, is_active: bool, is_completed: bool, t: float) -> void:
	# Radiant compass ring + gentle fluttering heraldic banner beside unlocked cities (no clunky grey blocks)
	var osc_city := UiMotion.motion_scale()
	var pulse := 0.85 + 0.15 * sin(t * 3.4 + float(stage_idx)) * osc_city
	if is_active:
		c.draw_arc(base, 36.0 * pulse, 0.0, TAU, 36, Color(1.0, 0.80, 0.24, 0.55), 2.0, true)
		c.draw_arc(base, 44.0, 0.0, TAU, 36, Color(0.92, 0.24, 0.16, 0.36), 1.4, true)
	elif is_completed:
		c.draw_arc(base, 33.0, 0.0, TAU, 32, Color(0.96, 0.78, 0.28, 0.44), 1.8, true)

	var pole_base := base + Vector2(26.0, -10.0)
	var pole_top := pole_base + Vector2(0.0, -26.0)
	var ink := Color(0.07, 0.05, 0.03, 0.92)
	c.draw_line(pole_base, pole_top, ink, 2.0, true)
	var wave := sin(t * 4.8 + float(stage_idx)) * 3.0 * osc_city
	var b_col := Color(0.88, 0.20, 0.14, 0.95) if is_active else Color(0.94, 0.74, 0.22, 0.94)
	var banner := PackedVector2Array([
		pole_top,
		pole_top + Vector2(16.0, 2.0 + wave * 0.5),
		pole_top + Vector2(10.0, 5.5 + wave),
		pole_top + Vector2(16.0, 9.0 + wave * 0.4),
		pole_top + Vector2(0.0, 9.0),
	])
	c.draw_colored_polygon(banner, b_col)
	c.draw_polyline(banner + PackedVector2Array([pole_top]), ink, 1.3, true)


func _draw_living_atlas_cities(canvas: Control) -> void:
	var s := canvas.size
	if s.x < 64.0 or s.y < 64.0:
		return
	var t := float(canvas.get_meta("anim_t", 0.0))
	var stages_val = get("_stages")
	var stages: Array = stages_val if stages_val is Array else []
	var unl_val = get("_unlocked_max_idx")
	if unl_val == null:
		unl_val = get("_unlocked_count")
	var unlocked_idx := int(unl_val) if unl_val != null else 0
	var era_cleared := bool(get("_era_cleared"))

	# Ornate rotating engraved compass rose in lower-left atlas margin
	_draw_woodcut_compass_rose(canvas, Vector2(84.0, s.y - 84.0), 42.0, t)

	# Double-ruled antique map border hairline
	var frame_ink := Color(0.10, 0.07, 0.04, 0.65)
	var frame_gold := Color(0.82, 0.66, 0.32, 0.46)
	canvas.draw_rect(Rect2(14.0, 14.0, s.x - 28.0, s.y - 28.0), frame_ink, false, 2.0)
	canvas.draw_rect(Rect2(20.0, 20.0, s.x - 40.0, s.y - 40.0), frame_gold, false, 1.2)


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.08, 0.06, 0.04, 1.0)
	add_child(bg)

	_map_tex_rect = TextureRect.new()
	_map_tex_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_map_tex_rect.offset_left = -14.0
	_map_tex_rect.offset_top = -14.0
	_map_tex_rect.offset_right = 14.0
	_map_tex_rect.offset_bottom = 14.0
	_map_tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_map_tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_map_tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map_tex_rect.visible = (DisplayServer.get_name() == "headless")
	add_child(_map_tex_rect)

	_env_diorama = RegionalEnvDiorama25D.new()
	_env_diorama.name = "TopDownEnvDiorama25D"
	_env_diorama.modulate = Color.WHITE
	add_child(_env_diorama)

	var vignette := ColorRect.new()
	vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vignette.color = Color(0.05, 0.03, 0.02, 0.08)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(vignette)

	var woodcut_post := ColorRect.new()
	woodcut_post.name = "WoodcutUnifiedFilter"
	woodcut_post.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	woodcut_post.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var woodcut_shader := load("res://shaders/regional_map_woodcut.gdshader") as Shader
	if woodcut_shader:
		var mat := ShaderMaterial.new()
		mat.shader = woodcut_shader
		mat.set_shader_parameter("edge_strength", 0.14)
		mat.set_shader_parameter("hatch_strength", 0.0)
		mat.set_shader_parameter("sepia_warmth", 0.08)
		mat.set_shader_parameter("vignette_strength", 0.18)
		woodcut_post.material = mat
	add_child(woodcut_post)

	var cities_canvas := Control.new()
	cities_canvas.name = "LivingAtlasCities"
	cities_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cities_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cities_canvas.draw.connect(func() -> void: _draw_living_atlas_cities(cities_canvas))
	add_child(cities_canvas)

	var atlas_ticker := Timer.new()
	atlas_ticker.name = "AtlasCityTicker"
	atlas_ticker.wait_time = 0.033
	atlas_ticker.autostart = true
	atlas_ticker.timeout.connect(func() -> void:
		if visible:
			cities_canvas.set_meta("anim_t", float(cities_canvas.get_meta("anim_t", 0.0)) + 0.033)
			cities_canvas.queue_redraw()
	)
	cities_canvas.add_child(atlas_ticker)

	_trail_canvas = _RegionalTrailCanvas.new()
	_trail_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_trail_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_trail_canvas.visible = true
	add_child(_trail_canvas)

	_pins_layer = Control.new()
	_pins_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pins_layer.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_pins_layer)

	# Top Bar
	var top_bar := HBoxContainer.new()
	_top_bar = top_bar
	top_bar.anchor_left = 0.0
	top_bar.anchor_right = 1.0
	top_bar.anchor_top = 0.0
	top_bar.anchor_bottom = 0.0
	top_bar.offset_left = 22.0
	top_bar.offset_top = 18.0
	top_bar.offset_right = -22.0
	top_bar.offset_bottom = 66.0
	top_bar.add_theme_constant_override("separation", 16)
	top_bar.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(top_bar)

	_back_btn = Button.new()
	_back_btn.text = "← WORLD MAP"
	_back_btn.custom_minimum_size = Vector2(168, 42)
	_back_btn.add_theme_font_size_override("font_size", 15)
	_back_btn.add_theme_color_override("font_color", Color(0.96, 0.89, 0.72))
	_back_btn.add_theme_stylebox_override("normal", _make_panel_style(Color(0.14, 0.10, 0.07, 0.92), Color(0.76, 0.58, 0.24), 2, 8))
	_back_btn.add_theme_stylebox_override("hover", _make_panel_style(Color(0.24, 0.17, 0.10, 0.96), Color(0.98, 0.82, 0.36), 2, 8))
	_back_btn.pressed.connect(func() -> void: back_to_world_requested.emit())
	top_bar.add_child(_back_btn)
	UiMotion.attach_hover_lift(_back_btn)

	var title_box := PanelContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.add_theme_stylebox_override("panel", _make_panel_style(Color(0.11, 0.08, 0.05, 0.88), Color(0.78, 0.60, 0.26), 2, 10))
	title_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_child(title_box)

	_era_title_lbl = Label.new()
	_era_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_era_title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_era_title_lbl.add_theme_font_size_override("font_size", 20)
	_era_title_lbl.add_theme_color_override("font_color", Color(0.98, 0.86, 0.50))
	title_box.add_child(_era_title_lbl)

	var right_box := HBoxContainer.new()
	right_box.add_theme_constant_override("separation", 8)
	top_bar.add_child(right_box)

	var gp_pill := PanelContainer.new()
	gp_pill.add_theme_stylebox_override("panel", _make_panel_style(Color(0.11, 0.08, 0.05, 0.90), Color(0.76, 0.58, 0.24), 2, 8))
	right_box.add_child(gp_pill)

	_gold_prog_lbl = Label.new()
	_gold_prog_lbl.custom_minimum_size = Vector2(104, 40)
	_gold_prog_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_gold_prog_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_gold_prog_lbl.add_theme_font_size_override("font_size", 14)
	_gold_prog_lbl.add_theme_color_override("font_color", Color(0.98, 0.86, 0.42))
	gp_pill.add_child(_gold_prog_lbl)

	_deck_btn = Button.new()
	_deck_btn.text = "DECK"
	_deck_btn.custom_minimum_size = Vector2(92, 42)
	_deck_btn.add_theme_font_size_override("font_size", 14)
	_deck_btn.add_theme_color_override("font_color", Color(0.96, 0.89, 0.72))
	_deck_btn.add_theme_stylebox_override("normal", _make_panel_style(Color(0.14, 0.10, 0.07, 0.92), Color(0.76, 0.58, 0.24), 2, 8))
	_deck_btn.add_theme_stylebox_override("hover", _make_panel_style(Color(0.24, 0.17, 0.10, 0.96), Color(0.98, 0.82, 0.36), 2, 8))
	_deck_btn.pressed.connect(func() -> void: deck_requested.emit())
	right_box.add_child(_deck_btn)
	UiMotion.attach_hover_lift(_deck_btn)

	_shop_btn = Button.new()
	_shop_btn.text = "SHOP"
	_shop_btn.custom_minimum_size = Vector2(92, 42)
	_shop_btn.add_theme_font_size_override("font_size", 14)
	_shop_btn.add_theme_color_override("font_color", Color(0.96, 0.89, 0.72))
	_shop_btn.add_theme_stylebox_override("normal", _make_panel_style(Color(0.18, 0.11, 0.06, 0.92), Color(0.86, 0.66, 0.28), 2, 8))
	_shop_btn.add_theme_stylebox_override("hover", _make_panel_style(Color(0.28, 0.18, 0.09, 0.96), Color(1.0, 0.86, 0.40), 2, 8))
	_shop_btn.pressed.connect(func() -> void: shop_requested.emit())
	right_box.add_child(_shop_btn)
	UiMotion.attach_hover_lift(_shop_btn)

	_contracts_btn = Button.new()
	_contracts_btn.text = "CONTRACTS"
	_contracts_btn.custom_minimum_size = Vector2(94, 42)
	_contracts_btn.add_theme_font_size_override("font_size", 13)
	_contracts_btn.add_theme_color_override("font_color", LialoTheme.TEXT_GOLD)
	_contracts_btn.add_theme_stylebox_override("normal", _make_panel_style(Color(0.14, 0.10, 0.07, 0.92), Color(0.82, 0.64, 0.28), 2, 8))
	_contracts_btn.add_theme_stylebox_override("hover", _make_panel_style(Color(0.24, 0.17, 0.10, 0.96), Color(1.0, 0.86, 0.40), 2, 8))
	_contracts_btn.pressed.connect(_toggle_contracts_drawer)
	right_box.add_child(_contracts_btn)
	UiMotion.attach_hover_lift(_contracts_btn)

	_event_btn = Button.new()
	_event_btn.text = "EVENT"
	_event_btn.custom_minimum_size = Vector2(82, 42)
	_event_btn.add_theme_font_size_override("font_size", 13)
	_event_btn.add_theme_color_override("font_color", Color(0.76, 0.96, 0.82))
	_event_btn.add_theme_stylebox_override("normal", _make_panel_style(Color(0.10, 0.15, 0.12, 0.92), Color(0.42, 0.78, 0.56), 2, 8))
	_event_btn.add_theme_stylebox_override("hover", _make_panel_style(Color(0.16, 0.24, 0.18, 0.96), Color(0.60, 0.94, 0.72), 2, 8))
	_event_btn.pressed.connect(func() -> void: tavern_event_requested.emit(_era_id))
	right_box.add_child(_event_btn)

	_contracts_drawer = PanelContainer.new()
	_contracts_drawer.name = "SideContractsDrawer"
	_contracts_drawer.anchor_top = 0.0
	_contracts_drawer.anchor_bottom = 0.0
	_contracts_drawer.offset_top = 80.0
	_contracts_drawer.offset_bottom = 490.0
	_contracts_drawer.visible = false
	_contracts_drawer.add_theme_stylebox_override("panel", _make_panel_style(LialoTheme.BG_WALNUT, LialoTheme.BORDER_GOLD, 2, 10))
	add_child(_contracts_drawer)

	var drawer_scroll := ScrollContainer.new()
	drawer_scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	drawer_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_contracts_drawer.add_child(drawer_scroll)

	_contracts_vbox = VBoxContainer.new()
	_contracts_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_contracts_vbox.add_theme_constant_override("separation", 8)
	drawer_scroll.add_child(_contracts_vbox)

	# Bottom-Right City Info Card
	_info_panel = PanelContainer.new()
	_info_panel.anchor_left = 1.0
	_info_panel.anchor_right = 1.0
	_info_panel.anchor_top = 1.0
	_info_panel.anchor_bottom = 1.0
	_info_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_info_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_info_panel.offset_left = -396.0
	_info_panel.offset_top = -268.0
	_info_panel.offset_right = -24.0
	_info_panel.offset_bottom = -24.0
	_info_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.10, 0.07, 0.05, 0.94), Color(0.84, 0.65, 0.28), 2, 12))
	add_child(_info_panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_bottom", 14)
	_info_panel.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	margin.add_child(vbox)

	_info_city_lbl = Label.new()
	_info_city_lbl.add_theme_font_size_override("font_size", 21)
	_info_city_lbl.add_theme_color_override("font_color", Color(0.99, 0.84, 0.42))
	vbox.add_child(_info_city_lbl)

	_info_opp_lbl = Label.new()
	_info_opp_lbl.add_theme_font_size_override("font_size", 15)
	_info_opp_lbl.add_theme_color_override("font_color", Color(0.94, 0.90, 0.82))
	_info_opp_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(_info_opp_lbl)

	_info_stats_lbl = Label.new()
	_info_stats_lbl.add_theme_font_size_override("font_size", 14)
	_info_stats_lbl.add_theme_color_override("font_color", Color(0.76, 0.90, 0.72))
	vbox.add_child(_info_stats_lbl)

	_info_mod_lbl = Label.new()
	_info_mod_lbl.add_theme_font_size_override("font_size", 13)
	_info_mod_lbl.add_theme_color_override("font_color", Color(0.88, 0.76, 0.56))
	_info_mod_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info_mod_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(_info_mod_lbl)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 8)
	vbox.add_child(btn_row)

	_enter_btn = Button.new()
	_enter_btn.custom_minimum_size = Vector2(0, 44)
	_enter_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_enter_btn.add_theme_font_size_override("font_size", 16)
	_enter_btn.add_theme_color_override("font_color", Color(0.12, 0.08, 0.03))
	_enter_btn.add_theme_stylebox_override("normal", _make_panel_style(Color(0.92, 0.72, 0.24), Color(1.0, 0.90, 0.55), 2, 8))
	_enter_btn.add_theme_stylebox_override("hover", _make_panel_style(Color(0.98, 0.80, 0.34), Color(1.0, 0.96, 0.72), 2, 8))
	_enter_btn.add_theme_stylebox_override("disabled", _make_panel_style(Color(0.28, 0.24, 0.20, 0.8), Color(0.45, 0.38, 0.30), 1, 8))
	_enter_btn.pressed.connect(func() -> void:
		if _is_stage_playable(_selected_idx):
			if encounter_requested.get_connections().size() > 0:
				encounter_requested.emit(_era_id, _selected_idx)
			else:
				battle_requested.emit(_era_id, _selected_idx)
	)
	btn_row.add_child(_enter_btn)

	_story_btn = Button.new()
	_story_btn.custom_minimum_size = Vector2(96, 44)
	_story_btn.add_theme_font_size_override("font_size", 14)
	_story_btn.add_theme_color_override("font_color", Color(0.96, 0.89, 0.72))
	_story_btn.add_theme_stylebox_override("normal", _make_panel_style(Color(0.16, 0.12, 0.08, 0.94), Color(0.76, 0.58, 0.24), 2, 8))
	_story_btn.add_theme_stylebox_override("hover", _make_panel_style(Color(0.26, 0.18, 0.10, 0.98), Color(0.98, 0.82, 0.36), 2, 8))
	_story_btn.pressed.connect(func() -> void:
		story_replay_requested.emit(_era_id, _selected_idx)
	)
	btn_row.add_child(_story_btn)

	# Bottom-Left Map Exploration Dock (+ / - / Center)
	_nav_dock = PanelContainer.new()
	_nav_dock.name = "MapNavDock"
	_nav_dock.anchor_left = 0.0
	_nav_dock.anchor_top = 1.0
	_nav_dock.anchor_bottom = 1.0
	_nav_dock.offset_left = 142.0
	_nav_dock.offset_top = -58.0
	_nav_dock.offset_right = 342.0
	_nav_dock.offset_bottom = -18.0
	_nav_dock.add_theme_stylebox_override("panel", _make_panel_style(Color(0.10, 0.07, 0.05, 0.90), Color(0.76, 0.58, 0.24), 2, 10))
	add_child(_nav_dock)

	var nav_hb := HBoxContainer.new()
	nav_hb.add_theme_constant_override("separation", 6)
	_nav_dock.add_child(nav_hb)

	_nav_zoom_out_btn = Button.new()
	_nav_zoom_out_btn.text = "−"
	_nav_zoom_out_btn.custom_minimum_size = Vector2(30, 28)
	LialoTheme.apply_button(_nav_zoom_out_btn, LialoTheme.BORDER_BRONZE, true, 15, 6)
	_nav_zoom_out_btn.pressed.connect(func() -> void: zoom_by_step(-1.0))
	nav_hb.add_child(_nav_zoom_out_btn)

	_zoom_lbl = Label.new()
	_zoom_lbl.text = "116%"
	_zoom_lbl.custom_minimum_size = Vector2(48, 28)
	_zoom_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_zoom_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	LialoTheme.apply_label(_zoom_lbl, 12, LialoTheme.TEXT_GOLD, true, 1)
	nav_hb.add_child(_zoom_lbl)

	_nav_zoom_in_btn = Button.new()
	_nav_zoom_in_btn.text = "+"
	_nav_zoom_in_btn.custom_minimum_size = Vector2(30, 28)
	LialoTheme.apply_button(_nav_zoom_in_btn, LialoTheme.BORDER_BRONZE, true, 15, 6)
	_nav_zoom_in_btn.pressed.connect(func() -> void: zoom_by_step(1.0))
	nav_hb.add_child(_nav_zoom_in_btn)

	_nav_reset_btn = Button.new()
	_nav_reset_btn.text = "⌖"
	_nav_reset_btn.custom_minimum_size = Vector2(32, 28)
	LialoTheme.apply_button(_nav_reset_btn, LialoTheme.BORDER_GOLD, true, 14, 6)
	_nav_reset_btn.pressed.connect(func() -> void: reset_camera(false))
	nav_hb.add_child(_nav_reset_btn)

	resized.connect(_layout_pins)

func open_region(era_id: String, prof: Dictionary, lang: String = "en") -> void:
	_era_id = era_id
	_prof = prof
	_lang = lang
	var atlas_list := CampaignEncounterAtlas.get_era_encounters(era_id)
	_stages = []
	if not atlas_list.is_empty():
		for enc_raw in atlas_list:
			_stages.append((enc_raw as Dictionary).duplicate(true))
		_era_cleared = bool((prof.get("era_cleared", {}) as Dictionary).get(era_id, false))
		_unlocked_max_idx = CampaignEncounterAtlas.get_active_encounter_idx(prof, era_id)
	else:
		var raw_stages: Array = LialoCatalog.ERA_STAGES.get(era_id, [])
		for si_raw in range(raw_stages.size()):
			var sd: Dictionary = raw_stages[si_raw]
			_stages.append(CampaignStopProfiles.enrich_stage_data(era_id, si_raw, sd, lang))
		var es_map: Dictionary = prof.get("era_stage", {})
		var ec_map: Dictionary = prof.get("era_cleared", {})
		_era_cleared = bool(ec_map.get(era_id, false))
		_unlocked_max_idx = (_stages.size() - 1) if _era_cleared else clampi(int(es_map.get(era_id, 0)), 0, maxi(0, _stages.size() - 1))
	_selected_idx = _unlocked_max_idx
	_hovered_idx = -1

	var tex_path: String = str(MAP_TEXTURES.get(era_id, "res://assets/maps/terrain_antika.png"))
	_map_tex_rect.texture = Toon.tex(tex_path)
	if is_instance_valid(_env_diorama):
		_env_diorama.call("set_era", era_id, _stages)
		_env_diorama.call("focus_landmark", _selected_idx, true)

	_back_btn.text = LialoI18n.tr_text("← WORLD MAP", "← MAPA SVĚTA", lang)
	var title_en := str(ERA_TITLES_EN.get(era_id, era_id.to_upper()))
	var title_cs := str(ERA_TITLES_CS.get(era_id, title_en))
	_era_title_lbl.text = LialoI18n.tr_text(title_en, title_cs, lang)
	var cur_gold := int(prof.get("gold", 200))
	var total_n := maxi(1, _stages.size())
	var done_cnt := CampaignEncounterAtlas.get_era_completion_count(prof, era_id) if _stages.size() == 10 else ((_stages.size()) if _era_cleared else _unlocked_max_idx)
	var prog_str := ("%d/%d ★" % [total_n, total_n]) if _era_cleared else ("%d/%d" % [done_cnt, total_n])
	_gold_prog_lbl.text = "%dg • %s" % [cur_gold, prog_str]
	var syn_reg := CampaignStopProfiles.get_deck_synergy_summary(prof, lang)
	_deck_btn.text = LialoI18n.tr_text("DECK", "BALÍČEK", lang) + " (%s)" % str(syn_reg.get("top_class", "")).substr(0, 3)
	_deck_btn.tooltip_text = str(syn_reg.get("short_text", "")) + "\n" + str(syn_reg.get("tooltip", ""))
	_shop_btn.text = LialoI18n.tr_text("SHOP", "OBCHOD", lang)
	if is_instance_valid(_contracts_btn):
		_contracts_btn.text = LialoI18n.tr_text("CONTRACTS", "ZAKÁZKY", lang)
	if is_instance_valid(_event_btn):
		_event_btn.text = LialoI18n.tr_text("EVENT", "UDÁLOST", lang)

	_info_panel.anchor_left = 1.0
	_info_panel.anchor_right = 1.0
	_info_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_info_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_info_panel.offset_left = -396.0
	_info_panel.offset_right = -24.0
	_info_panel.offset_bottom = -24.0
	if is_instance_valid(_contracts_drawer):
		_contracts_drawer.anchor_left = 0.0
		_contracts_drawer.anchor_right = 0.0
		_contracts_drawer.offset_left = 24.0
		_contracts_drawer.offset_right = 410.0

	if is_instance_valid(_contracts_drawer):
		_contracts_drawer.visible = false
	_sync_synergy_pill_visibility()
	_rebuild_contracts_drawer()
	_rebuild_pins()
	_layout_pins()
	_update_info_card()
	show()
	UiMotion.open_panel(self, _info_panel)
	call_deferred("_layout_pins")

func close_region() -> void:
	if is_instance_valid(_contracts_drawer):
		_contracts_drawer.visible = false
	if is_instance_valid(_map_tex_rect):
		_map_tex_rect.texture = null
	Toon.clear_era_textures("")
	ResourceStreamer.on_region_closed()
	hide()

func set_deck_synergy_summary(summary_text: String) -> void:
	_synergy_summary_cache = summary_text
	if not is_instance_valid(_synergy_pill_lbl):
		var syn_pan := PanelContainer.new()
		syn_pan.name = "DeckSynergyPill"
		syn_pan.anchor_left = 0.0
		syn_pan.anchor_top = 0.0
		syn_pan.offset_left = 22.0
		syn_pan.offset_top = 72.0
		syn_pan.offset_right = 396.0
		syn_pan.offset_bottom = 102.0
		syn_pan.mouse_filter = Control.MOUSE_FILTER_IGNORE
		syn_pan.add_theme_stylebox_override("panel", LialoTheme.make_pill_style(LialoTheme.BG_WALNUT, LialoTheme.BORDER_GOLD, 8, 12, 4))
		add_child(syn_pan)
		_synergy_pill_pan = syn_pan
		_synergy_pill_lbl = Label.new()
		LialoTheme.apply_label(_synergy_pill_lbl, 12, LialoTheme.TEXT_IVORY, false)
		_synergy_pill_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_synergy_pill_lbl.clip_text = true
		_synergy_pill_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		syn_pan.add_child(_synergy_pill_lbl)
	_synergy_pill_lbl.text = summary_text
	_sync_synergy_pill_visibility()

func _sync_synergy_pill_visibility() -> void:
	if is_instance_valid(_synergy_pill_pan):
		var drawer_open := is_instance_valid(_contracts_drawer) and _contracts_drawer.visible and not bool(_contracts_drawer.get_meta("_closing", false))
		_synergy_pill_pan.visible = (not _synergy_summary_cache.is_empty()) and not drawer_open

func _toggle_contracts_drawer() -> void:
	if is_instance_valid(_contracts_drawer):
		var is_open := _contracts_drawer.visible and not bool(_contracts_drawer.get_meta("_closing", false))
		if not is_open:
			_contracts_drawer.set_meta("_closing", false)
			_rebuild_contracts_drawer()
			UiMotion.open_panel(_contracts_drawer)
		else:
			_contracts_drawer.set_meta("_closing", true)
			UiMotion.close_panel(_contracts_drawer, null, func() -> void:
				if is_instance_valid(_contracts_drawer):
					_contracts_drawer.set_meta("_closing", false)
				_sync_synergy_pill_visibility()
			)
		_sync_synergy_pill_visibility()

func _rebuild_contracts_drawer() -> void:
	if not is_instance_valid(_contracts_vbox):
		return
	for ch in _contracts_vbox.get_children():
		_contracts_vbox.remove_child(ch)
		ch.queue_free()
	var hdr := Label.new()
	hdr.text = LialoI18n.tr_text("SIDE CONTRACTS", "VEDLEJŠÍ ZAKÁZKY", _lang)
	hdr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hdr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	LialoTheme.apply_label(hdr, 14, LialoTheme.TEXT_GOLD, true, 2)
	_contracts_vbox.add_child(hdr)

	var completed: Array = _prof.get("completed_side_missions", []) if _prof.get("completed_side_missions", []) is Array else []
	var contracts := CampaignExpansionData.get_all_contracts_for_era(_era_id).duplicate()
	if LoreCodexData.is_act_vi_unlocked(_prof):
		contracts.append(CampaignExpansionData.ACT_VI_CONTRACT)

	for c in contracts:
		var cid := String(c.get("id", ""))
		var done := (cid in completed)
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		LialoTheme.apply_panel(card, LialoTheme.BG_WALNUT_DEEP, LialoTheme.BORDER_GOLD if not done else Color(0.40, 0.72, 0.48), 1, 8, 10, 8)
		var cvb := VBoxContainer.new()
		cvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cvb.add_theme_constant_override("separation", 4)
		card.add_child(cvb)

		var t_lbl := Label.new()
		var ctitle := LialoI18n.tr_field(c, "title_en", "title_cs", _lang)
		if ctitle.is_empty():
			ctitle = cid
		t_lbl.text = ("%s " % ("✓" if done else "•")) + ctitle
		t_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		LialoTheme.apply_label(t_lbl, 13, LialoTheme.TEXT_GOLD, false, 2)
		cvb.add_child(t_lbl)

		var d_lbl := Label.new()
		d_lbl.text = LialoI18n.tr_field(c, "desc_en", "desc_cs", _lang)
		d_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		LialoTheme.apply_label(d_lbl, 11, LialoTheme.TEXT_IVORY, false, 1)
		cvb.add_child(d_lbl)

		var play_btn := Button.new()
		play_btn.text = LialoI18n.tr_text("CHALLENGE (+%d Fl)", "HRÁT (+%d Fl)", _lang) % int(c.get("gold", 80))
		play_btn.custom_minimum_size = Vector2(0, 32)
		play_btn.add_theme_font_size_override("font_size", 12)
		play_btn.add_theme_color_override("font_color", LialoTheme.TEXT_IVORY)
		play_btn.add_theme_stylebox_override("normal", LialoTheme.make_button_style("normal", LialoTheme.BORDER_GOLD, 6))
		play_btn.add_theme_stylebox_override("hover", LialoTheme.make_button_style("hover", LialoTheme.BORDER_GOLD_BRIGHT, 6))
		var cap_cid := cid
		play_btn.pressed.connect(func() -> void: side_contract_requested.emit(cap_cid))
		cvb.add_child(play_btn)
		_contracts_vbox.add_child(card)

func pan_by_screen_delta(delta_px: Vector2) -> void:
	if is_instance_valid(_env_diorama):
		_env_diorama.call("pan_by_screen_delta", delta_px)


func zoom_by_step(steps: float) -> void:
	if is_instance_valid(_env_diorama):
		_env_diorama.call("zoom_by_step", steps)
		_update_zoom_label()


func set_camera_zoom(z: float, instant: bool = false) -> void:
	if is_instance_valid(_env_diorama):
		_env_diorama.call("set_camera_zoom", z, instant)
		_update_zoom_label()


func set_camera_pan(pan: Vector2, instant: bool = false) -> void:
	if is_instance_valid(_env_diorama):
		_env_diorama.call("set_camera_pan", pan, instant)


func focus_landmark(st_idx: int, instant: bool = false) -> void:
	if is_instance_valid(_env_diorama):
		_env_diorama.call("focus_landmark", st_idx, instant)


func reset_camera(instant: bool = false) -> void:
	if is_instance_valid(_env_diorama):
		_env_diorama.call("reset_camera", instant)
		_update_zoom_label()


func get_camera_state() -> Dictionary:
	if is_instance_valid(_env_diorama):
		return _env_diorama.call("get_camera_state") as Dictionary
	return {}


func _update_zoom_label() -> void:
	if is_instance_valid(_zoom_lbl) and is_instance_valid(_env_diorama):
		var st := _env_diorama.call("get_camera_state") as Dictionary
		_zoom_lbl.text = "%d%%" % int(round(float(st.get("zoom_target", 1.0)) * 100.0))


func _point_over_hud(gpos: Vector2) -> bool:
	for c in [_top_bar, _info_panel, _contracts_drawer, _nav_dock, _synergy_pill_pan]:
		if is_instance_valid(c) and (c as Control).visible and (c as Control).get_global_rect().has_point(gpos):
			return true
	return false


func _input(event: InputEvent) -> void:
	if not visible or _stages.is_empty():
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			if not _point_over_hud(mb.global_position):
				zoom_by_step(1.0)
				get_viewport().set_input_as_handled()
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			if not _point_over_hud(mb.global_position):
				zoom_by_step(-1.0)
				get_viewport().set_input_as_handled()
		elif mb.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]:
			if mb.pressed:
				if not _point_over_hud(mb.global_position):
					_drag_pending = true
					_dragging = (mb.button_index != MOUSE_BUTTON_LEFT)
					_drag_button = mb.button_index
					_drag_start = mb.position
					_drag_last = mb.position
					_suppress_next_click = false
			else:
				var was_dragging := _dragging
				_drag_pending = false
				_dragging = false
				_drag_button = 0
				if was_dragging:
					_suppress_next_click = true
					get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if _drag_pending or _dragging:
			if not _dragging and mm.position.distance_to(_drag_start) >= 6.0:
				_dragging = true
				_suppress_next_click = true
			if _dragging:
				var delta_px := mm.position - _drag_last
				_drag_last = mm.position
				pan_by_screen_delta(delta_px)
				get_viewport().set_input_as_handled()


func get_selected_stage_idx() -> int:
	return _selected_idx

func select_stage(st_idx: int, focus_cam: bool = true) -> void:
	if st_idx < 0 or st_idx >= _stages.size():
		return
	_selected_idx = st_idx
	_refresh_pin_states()
	_update_info_card()
	if focus_cam and is_instance_valid(_env_diorama):
		_env_diorama.call("focus_landmark", st_idx, false)
	if is_instance_valid(_info_panel):
		UiMotion.pulse_callout(_info_panel, Color(1.06, 1.03, 0.96, 1.0), 1.02)


func activate_landmark(st_idx: int) -> void:
	if _suppress_next_click:
		_suppress_next_click = false
		return
	if st_idx < 0 or st_idx >= _stages.size():
		return
	select_stage(st_idx, true)
	if _is_stage_playable(st_idx):
		if encounter_requested.get_connections().size() > 0:
			encounter_requested.emit(_era_id, st_idx)
		else:
			battle_requested.emit(_era_id, st_idx)


func _unhandled_input(event: InputEvent) -> void:
	if not visible or _stages.is_empty():
		return
	if event.is_action_pressed("ui_right") or event.is_action_pressed("ui_down"):
		select_stage((_selected_idx + 1) % _stages.size())
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_left") or event.is_action_pressed("ui_up"):
		select_stage((_selected_idx - 1 + _stages.size()) % _stages.size())
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_accept"):
		activate_landmark(_selected_idx)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel"):
		back_to_world_requested.emit()
		get_viewport().set_input_as_handled()

func _is_stage_playable(st_idx: int) -> bool:
	if _stages.size() == 10 and not _prof.is_empty():
		return CampaignEncounterAtlas.is_encounter_unlocked(_prof, _era_id, st_idx)
	return _era_cleared or st_idx <= _unlocked_max_idx

func _rebuild_pins() -> void:
	for c in _pins_layer.get_children():
		c.queue_free()
	_pin_buttons.clear()
	_pin_rings.clear()
	_pin_labels.clear()

	for i in range(_stages.size()):
		var st: Dictionary = _stages[i]
		var is_boss := (i == _stages.size() - 1)

		var ring := Panel.new()
		ring.custom_minimum_size = Vector2(96, 78)
		ring.size = Vector2(96, 78)
		ring.visible = false
		ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_pins_layer.add_child(ring)
		_pin_rings.append(ring)

		# Direct frameless 3D landmark hitbox (NO generic circle button!)
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(96, 78)
		btn.size = Vector2(96, 78)
		btn.pivot_offset = Vector2(48, 39)
		btn.text = ""
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var idx := i
		btn.pressed.connect(func() -> void: activate_landmark(idx))
		btn.mouse_entered.connect(func() -> void:
			if _dragging:
				return
			_hovered_idx = idx
			select_stage(idx, false)
		)
		btn.mouse_exited.connect(func() -> void:
			if _hovered_idx == idx:
				_hovered_idx = -1
				_refresh_pin_states()
		)
		_pins_layer.add_child(btn)
		_pin_buttons.append(btn)

		var disp_fnt := load("res://assets/fonts/LialoDisplay.ttf") as Font if ResourceLoader.exists("res://assets/fonts/LialoDisplay.ttf") else ThemeDB.fallback_font
		var lbl := Label.new()
		var c_name := LialoI18n.tr_field(st, "city_name", "city_name_cs", _lang)
		if c_name == "":
			c_name = "Location"
		if is_boss:
			c_name += " [BOSS]"
		lbl.set_meta("raw_city", c_name)
		lbl.text = c_name
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.add_theme_font_override("font", disp_fnt)
		lbl.add_theme_font_size_override("font_size", 13)
		lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.54))
		lbl.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.02, 0.98))
		lbl.add_theme_constant_override("outline_size", 4)
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_pins_layer.add_child(lbl)
		_pin_labels.append(lbl)

	_refresh_pin_states()

func _refresh_pin_states() -> void:
	var diorama_states: Array = []
	for i in range(_stages.size()):
		var st_e: Dictionary = _stages[i]
		var btn: Button = _pin_buttons[i]
		var ring: Panel = _pin_rings[i]
		var lbl: Label = _pin_labels[i]
		var is_completed := CampaignEncounterAtlas.is_encounter_completed(_prof, _era_id, i) if (_stages.size() == 10 and not _prof.is_empty()) else (_era_cleared or (i < _unlocked_max_idx))
		var is_unlocked := _is_stage_playable(i)
		var is_optional := bool(st_e.get("is_optional", false))
		var is_active := is_unlocked and (not is_completed) and ((i == _unlocked_max_idx) or is_optional)
		var is_locked := not is_unlocked
		var is_boss := bool(st_e.get("is_boss", i == _stages.size() - 1))
		var is_sel := (i == _selected_idx)
		var is_hov := (i == _hovered_idx)

		diorama_states.append({"completed": is_completed, "unlocked": is_unlocked, "optional": is_optional, "boss": is_boss})

		var empty_sb := StyleBoxEmpty.new()
		var hover_sb := _make_panel_style(Color(0.10, 0.07, 0.04, 0.10), Color(0.98, 0.84, 0.34, 0.72), 2, 10)
		var focus_sb := _make_panel_style(Color(0.10, 0.07, 0.04, 0.14), Color(1.0, 0.90, 0.48, 0.85), 2, 10)
		btn.text = ""
		btn.add_theme_stylebox_override("normal", focus_sb if (is_sel and _hovered_idx == i) else empty_sb)
		btn.add_theme_stylebox_override("hover", hover_sb)
		btn.add_theme_stylebox_override("focus", focus_sb)
		btn.add_theme_stylebox_override("pressed", hover_sb)
		var opp_name := LialoI18n.tr_field(st_e, "stage_name", "stage_name_cs", _lang)
		var raw_c := str(lbl.get_meta("raw_city", lbl.text))
		var status_tip := LialoI18n.tr_text("Completed", "Dokončeno", _lang) if is_completed else (LialoI18n.tr_text("Click to Battle", "Klikni pro souboj", _lang) if is_unlocked else LialoI18n.tr_text("Locked", "Zamčeno", _lang))
		btn.tooltip_text = "%d. %s — %s (%s)" % [i + 1, raw_c, opp_name, status_tip]

		# Keep circular rings disabled so landmark itself communicates selection/hover cleanly
		ring.visible = false

		# Keep all 10 landmarks discoverable: full banner on hovered/selected, compact wax seal badge on others
		lbl.visible = true
		var show_full := is_hov or is_sel
		if is_locked:
			lbl.text = (" %d. %s [%s] " % [i + 1, raw_c, LialoI18n.tr_text("Locked", "Zamčeno", _lang)]) if show_full else ((" ♛ %d " % (i + 1)) if is_boss else (" %d " % (i + 1)))
			lbl.add_theme_font_size_override("font_size", 11)
			lbl.add_theme_color_override("font_color", Color(0.86, 0.81, 0.72, 0.94))
			var lock_sb := _make_panel_style(Color(0.11, 0.09, 0.08, 0.86), Color(0.46, 0.40, 0.30, 0.72), 1, 6)
			lock_sb.set_content_margin_all(3)
			lbl.add_theme_stylebox_override("normal", lock_sb)
		else:
			var tag := LialoI18n.tr_text("OPT", "VOL", _lang) + " • " if is_optional else ""
			var done_tag := " [DONE]" if is_completed else ""
			var short_badge := (" ♛ %d " % (i + 1)) if is_boss else ((" ✓ %d " % (i + 1)) if is_completed else (" ★ %d " % (i + 1)))
			lbl.text = (" %s%d. %s%s " % [tag, i + 1, raw_c, done_tag]) if show_full else short_badge
			lbl.add_theme_font_size_override("font_size", 13 if show_full else 11)
			lbl.add_theme_color_override("font_color", Color(1.0, 0.93, 0.56) if (is_active or is_completed) else Color(0.98, 0.92, 0.76))
			var pill_sb := _make_panel_style(
				Color(0.11, 0.075, 0.045, 0.92),
				Color(0.96, 0.76, 0.28, 0.94) if is_active else (Color(0.46, 0.88, 0.62, 0.90) if is_optional else Color(0.74, 0.56, 0.24, 0.84)),
				2 if show_full else 1, 8
			)
			pill_sb.set_content_margin_all(3)
			lbl.add_theme_stylebox_override("normal", pill_sb)
		lbl.modulate = Color.WHITE

	if is_instance_valid(_env_diorama):
		_env_diorama.call("update_landmark_visuals", _hovered_idx, _selected_idx, diorama_states)

func _layout_pins() -> void:
	var sz := size
	if sz.x < 10.0 or sz.y < 10.0:
		return
	var pts: Array[Vector2] = []
	for i in range(_stages.size()):
		var st: Dictionary = _stages[i]
		var uv: Vector2 = st.get("map_uv", Vector2(0.5, 0.5))
		var pos := Vector2(uv.x * sz.x, uv.y * sz.y)
		if is_instance_valid(_env_diorama) and DisplayServer.get_name() != "headless":
			var d_pos: Variant = _env_diorama.call("get_landmark_screen_pos", i)
			if d_pos is Vector2 and (d_pos as Vector2).x > -100.0:
				pos = (d_pos as Vector2)
		pts.append(pos)
		if i < _pin_buttons.size():
			_pin_buttons[i].position = pos - Vector2(48.0, 39.0)
			_pin_rings[i].position = pos - Vector2(48.0, 39.0)
			var is_compact := _pin_labels[i].text.length() <= 7
			var lw := 52.0 if is_compact else 204.0
			var lx := clampf(pos.x - lw * 0.5, 22.0, maxf(22.0, sz.x - lw - 22.0))
			var ly := clampf(pos.y + 34.0, 78.0, maxf(78.0, sz.y - 44.0))
			if is_instance_valid(_info_panel) and _info_panel.visible:
				var info_r := _info_panel.get_rect().grow(6.0)
				if Rect2(Vector2(lx, ly), Vector2(lw, 28.0)).intersects(info_r):
					ly = maxf(78.0, info_r.position.y - 34.0)
			_pin_labels[i].custom_minimum_size = Vector2(lw, 28.0)
			_pin_labels[i].size = Vector2(lw, 28.0)
			_pin_labels[i].position = Vector2(lx, ly)

	_trail_canvas.configure(pts, _stages, _prof, _era_id, _unlocked_max_idx, _era_cleared, _parallax_offset * 0.20)

func _update_info_card() -> void:
	if _selected_idx < 0 or _selected_idx >= _stages.size():
		return
	var st: Dictionary = _stages[_selected_idx]
	var is_boss := bool(st.get("is_boss", _selected_idx == _stages.size() - 1))
	var city := LialoI18n.tr_field(st, "city_name", "city_name_cs", _lang)
	var opp := LialoI18n.tr_field(st, "stage_name", "stage_name_cs", _lang)
	var asc := int(_prof.get("ascension", 1))
	var diff := str(_prof.get("campaign_difficulty", "traveler"))
	var target := CampaignEncounterAtlas.compute_encounter_target_score(_era_id, _selected_idx, asc, diff) if _stages.size() == 10 else LialoCatalog.compute_target_score(_era_id, _selected_idx, asc, 0, diff)
	var gold := int(st.get("gold", 80))
	var mod_txt := LialoI18n.tr_field(st, "boss_desc", "boss_desc_cs", _lang)
	var etype := str(st.get("encounter_type", "DUEL"))
	var emeta: Dictionary = CampaignEncounterAtlas.ENCOUNTER_TYPE_META.get(etype, {})
	var etype_badge := LialoI18n.tr_field(emeta, "badge_en", "badge_cs", _lang)

	var stars_map: Dictionary = _prof.get("city_stars", {})
	var st_arr: Array = stars_map.get("%s_%d" % [_era_id, _selected_idx], [])
	var stars_badge := ""
	if st_arr is Array and st_arr.size() >= 3:
		stars_badge = "  •  " + ("★" if bool(st_arr[0]) else "☆") + ("★" if bool(st_arr[1]) else "☆") + ("★" if bool(st_arr[2]) else "☆")
	var seal_tag := (LialoI18n.tr_text("  |  Seal %d", "  |  Pečeť %d", _lang) % asc) if asc > 1 else ""

	_info_city_lbl.text = (("%s  [%s]" if is_boss else "%s  (%d/%d • %s)") % ([city, etype_badge if etype_badge != "" else "BOSS"] if is_boss else [city, _selected_idx + 1, _stages.size(), etype_badge])) + stars_badge
	var sub_t := LialoI18n.tr_field(st, "subtitle_en", "subtitle_cs", _lang)
	_info_opp_lbl.text = ("%s — %s" % [opp, sub_t]) if sub_t != "" else opp
	_info_stats_lbl.text = (LialoI18n.tr_text("Target: %d pts  •  Reward: +%d Florins", "Cíl: %d b.  •  Odměna: +%d zlaťáků", _lang) % [target, gold]) + seal_tag
	var bmod := str(st.get("boss_mod", ""))
	var intel_tip := LialoI18n.tr_field(st, "narrative_en", "narrative_cs", _lang)
	if intel_tip == "":
		intel_tip = LialoI18n.tr_field(st, "stop_hint_en", "stop_hint_cs", _lang)
	if intel_tip == "" and bmod != "":
		intel_tip = LialoI18n.tr_text("Counter: Build 2+ combos and hold counter cards vs %s.", "Rada: Hledej komba (2+) a hlídej speciální karty proti %s.", _lang) % opp
	if mod_txt == "":
		_info_mod_lbl.text = LialoI18n.tr_text("Standard duel — ideal for deck charging & ★★★ bounties.", "Standardní duel — ideální na nabití balíčku & ★★★ výzev.", _lang)
	else:
		_info_mod_lbl.text = (mod_txt + "\n" + intel_tip) if intel_tip != "" else mod_txt

	var playable := _is_stage_playable(_selected_idx)
	_enter_btn.disabled = not playable
	if playable:
		_enter_btn.text = LialoI18n.tr_text("ENTER BATTLE", "VSTOUPIT DO BITVY", _lang)
	else:
		_enter_btn.text = LialoI18n.tr_text("LOCKED — CLEAR PREVIOUS", "ZAMČENO — PORAŽ PŘEDCHOZÍ", _lang)
	_story_btn.text = LialoI18n.tr_text("STORY", "PŘÍBĚH", _lang)
	_story_btn.visible = playable and (_selected_idx == 0 or _selected_idx == 3 or (_era_id == "antika" and _selected_idx == 2) or (_era_id == "rim" and _selected_idx == 2) or (_era_id == "stredovek" and _selected_idx == 1) or (_era_id == "prohibicia" and _selected_idx == 2))

func _process(delta: float) -> void:
	if not visible:
		return
	var reduced := UiMotion.is_reduced_motion()
	if not reduced:
		_pulse_time += delta
	_layout_pins()
	_update_zoom_label()
	for i in range(_pin_rings.size()):
		if _pin_rings[i].visible:
			var sc := 1.0 if reduced else (1.0 + 0.10 * sin(_pulse_time * 3.6 + float(i)))
			_pin_rings[i].scale = Vector2(sc, sc)
	_trail_canvas.set_pulse(0.0 if reduced else _pulse_time)

func _make_panel_style(bg_col: Color, border_col: Color, border_w: int, radius: int) -> StyleBoxFlat:
	return LialoTheme.make_panel_style(bg_col, border_col, border_w, radius, 10, 6)

class _RegionalTrailCanvas extends Control:
	var _pts: Array[Vector2] = []
	var _stages_ref: Array = []
	var _prof_ref: Dictionary = {}
	var _era_ref: String = ""
	var _unlocked_max: int = 0
	var _era_cleared: bool = false
	var _offset: Vector2 = Vector2.ZERO
	var _pulse: float = 0.0

	func configure(pts: Array[Vector2], stages: Array, prof: Dictionary, era_id: String, unlocked_max: int, era_cleared: bool, offset: Vector2) -> void:
		_pts = pts
		_stages_ref = stages
		_prof_ref = prof
		_era_ref = era_id
		_unlocked_max = unlocked_max
		_era_cleared = era_cleared
		_offset = offset
		queue_redraw()

	func set_pulse(t: float) -> void:
		_pulse = t
		queue_redraw()

	func _draw() -> void:
		if _pts.size() < 2:
			return
		for i in range(_pts.size() - 1):
			var a := _pts[i] + _offset
			var b := _pts[i + 1] + _offset
			if (a.x < -200.0 and b.x < -200.0):
				continue
			var st_next: Dictionary = _stages_ref[i + 1] if i + 1 < _stages_ref.size() and _stages_ref[i + 1] is Dictionary else {}
			var is_opt := bool(st_next.get("is_optional", false))
			var seg_unlocked := _era_cleared or (i < _unlocked_max)
			var col := Color(0.36, 0.88, 0.62, 0.85) if (is_opt and seg_unlocked) else (Color(0.96, 0.78, 0.30, 0.88) if seg_unlocked else Color(0.22, 0.16, 0.10, 0.42))
			var width := 3.2 if seg_unlocked else 2.0
			var dist := a.distance_to(b)
			if dist < 1.0:
				continue
			var dir := (b - a).normalized()
			var step := 18.0
			var dash := 10.0
			var phase := fmod(_pulse * 22.0, step) if seg_unlocked else 0.0
			var d := phase
			while d < dist:
				var p0 := a + dir * d
				var p1 := a + dir * minf(d + dash, dist)
				draw_line(p0, p1, Color(0.06, 0.04, 0.02, 0.55 if seg_unlocked else 0.25), width + 1.8, true)
				draw_line(p0, p1, col, width, true)
				d += step
