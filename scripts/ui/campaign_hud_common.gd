class_name CampaignHudCommon
extends Control
## Shared Responsive Woodcut Renaissance HUD for all LIALO Regional Maps
## (RegionalMap25D & PirateOceanMap3D).
## Verified at 1366x768, 1920x1080, and Large Text accessibility mode with zero panel overlaps.

const LialoTheme := preload("res://scripts/ui/lialo_theme.gd")
const UiMotion := preload("res://scripts/ui/ui_motion.gd")
const LialoI18n := preload("res://scripts/core/lialo_i18n.gd")
const CampaignEncounterAtlas := preload("res://scripts/campaign/campaign_encounter_atlas.gd")
const CampaignExpansionData := preload("res://scripts/campaign/campaign_expansion_data.gd")
const CampaignNarrativeDirector := preload("res://scripts/campaign/campaign_narrative_director.gd")
const LoreCodexData := preload("res://scripts/campaign/lore_codex_data.gd")

signal back_to_globe_requested()
signal battle_requested(era_id: String, stage_idx: int)
signal encounter_requested(era_id: String, encounter_idx: int)
signal story_replay_requested(era_id: String, stage_idx: int)
signal deck_requested()
signal shop_requested()
signal codex_requested()
signal side_contract_requested(contract_id: String)
signal tavern_event_requested(era_id: String)
signal replay_mutator_selected(mutator_id: String)
signal zoom_step_requested(steps: float)
signal camera_reset_requested()

const REPLAY_CHALLENGE_MUTATORS := [
	"RANK_INVERSION_TIDE",
	"TEMPEST_COMBO_CONTRACT",
	"IRON_WALL",
]

const ERA_TITLES := {
	"pravek_ua": {"en": "Prehistoric Ukraine — Mammoth Steppe", "cs": "Pravěk Ukrajiny — Mamutí step"},
	"antika": {"en": "Ancient Egypt — Nile Expedition", "cs": "Starověký Egypt — Výprava po Nilu"},
	"rim": {"en": "Roman Empire — Rubicon Campaign", "cs": "Římská říše — Tažení k Rubikonu"},
	"vikings": {"en": "Viking Age — Nordic Fjords", "cs": "Věk Vikingů — Severské fjordy"},
	"stredovek": {"en": "Medieval Bohemia — Crown Road", "cs": "Středověké Čechy — Královská cesta"},
	"inca": {"en": "Inca Empire — High Andes", "cs": "Říše Inků — Vysoké Andy"},
	"objavy": {"en": "Age of Exploration — Caribbean Seas", "cs": "Věk objevů — Karibská moře"},
	"samurai": {"en": "Samurai Japan — Kyoto Sanctum", "cs": "Samurajské Japonsko — Svatyně Kjóto"},
	"pacific": {"en": "Maori & Pacific — Aotearoa Lagoon", "cs": "Maorové a Pacifik — Laguna Aotearoa"},
	"england_industrial": {"en": "Industrial England — Clockwork Thames", "cs": "Průmyslová Anglie — Stroje na Temži"},
	"prohibicia": {"en": "1929 Prohibition — Syndicate Trail", "cs": "Prohibice 1929 — Stopa syndikátu"},
	"japan_1945": {"en": "Japan 1945 — Inland Sea Shrine", "cs": "Japonsko 1945 — Svatyně Vnitřního moře"},
	"usa_2027": {"en": "USA 2027 — Chronometer Observatory", "cs": "USA 2027 — Observatoř chronometru"},
}

var _era_id: String = "antika"
var _lang: String = "en"
var _prof: Dictionary = {}
var _large_text: bool = false
var _synergy_summary_cache: String = ""
var _current_enc_idx: int = 0
var _current_stage_idx: int = 0
var _current_enc_playable: bool = false
var _compass_time: float = 0.0
var _minimal_mode: bool = false

var _top_bar: PanelContainer
var _back_btn: Button
var _title_pill: PanelContainer
var _title_lbl: Label
var _title_underline_bar: ColorRect
var _title_hovered: bool = false
var _gp_pill: PanelContainer
var _gold_prog_lbl: Label
var _deck_btn: Button
var _shop_btn: Button
var _contracts_btn: Button
var _event_btn: Button
var _codex_btn: Button

var _synergy_pill: PanelContainer
var _synergy_lbl: Label

var _compass_btn: _WoodcutCompassButton
var _zoom_dock: PanelContainer
var _zoom_in_btn: Button
var _zoom_reset_btn: Button
var _zoom_out_btn: Button
var _zoom_lbl: Label

var _encounter_card: PanelContainer
var _enc_city_lbl: Label
var _enc_badge_pan: PanelContainer
var _enc_badge_lbl: Label
var _enc_opp_lbl: Label
var _enc_whisper_lbl: Label
var _enc_stats_lbl: Label
var _enc_rule_lbl: Label
var _replay_mutator_row: VBoxContainer
var _replay_mutator_lbl: Label
var _replay_mastery_badge: Label
var _replay_mutator_btns: Dictionary = {}
var _selected_replay_mutator: String = ""
var _enter_btn: Button
var _story_btn: Button

var _contracts_drawer: PanelContainer
var _contracts_vbox: VBoxContainer

var _context_intro_card: PanelContainer
var _ctx_city_lbl: Label
var _ctx_badge_pan: PanelContainer
var _ctx_badge_lbl: Label
var _ctx_opp_lbl: Label
var _ctx_desc_lbl: Label
var _ctx_enter_btn: Button
var _ctx_story_btn: Button
var _ctx_close_btn: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_hud()
	_apply_font_sizes()


func _process(delta: float) -> void:
	if not visible:
		return
	if not UiMotion.is_reduced_motion() and is_instance_valid(_compass_btn):
		_compass_time += delta
		_compass_btn.anim_time = _compass_time
		_compass_btn.queue_redraw()


func _build_hud() -> void:
	# 1. Top Bar (uniform 16px edge margin, height = 56px: offset_top = 16, offset_bottom = 72)
	_top_bar = PanelContainer.new()
	_top_bar.name = "TopBar"
	_top_bar.anchor_left = 0.0
	_top_bar.anchor_right = 1.0
	_top_bar.anchor_top = 0.0
	_top_bar.anchor_bottom = 0.0
	_top_bar.offset_left = 16.0
	_top_bar.offset_top = 16.0
	_top_bar.offset_right = -16.0
	_top_bar.offset_bottom = 72.0
	_top_bar.mouse_filter = Control.MOUSE_FILTER_STOP
	LialoTheme.apply_panel(_top_bar, LialoTheme.BG_SLATE, LialoTheme.BORDER_PEWTER, 1, LialoTheme.RADIUS_PANEL, 10, 6)
	add_child(_top_bar)

	var top_hb := HBoxContainer.new()
	top_hb.add_theme_constant_override("separation", 8)
	top_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	_top_bar.add_child(top_hb)

	_back_btn = Button.new()
	_back_btn.name = "BackGlobeBtn"
	_back_btn.text = "← GLOBE"
	_back_btn.custom_minimum_size = Vector2(108, 38)
	_back_btn.clip_text = true
	LialoTheme.apply_button(_back_btn, LialoTheme.BORDER_PEWTER, true, 13, LialoTheme.RADIUS_BUTTON)
	_back_btn.pressed.connect(func() -> void: back_to_globe_requested.emit())
	top_hb.add_child(_back_btn)
	UiMotion.attach_hover_lift(_back_btn)

	_title_pill = PanelContainer.new()
	_title_pill.name = "RegionTitlePill"
	_title_pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_title_pill.mouse_filter = Control.MOUSE_FILTER_PASS
	_title_pill.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var title_spacer_l := Control.new()
	title_spacer_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_spacer_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_hb.add_child(title_spacer_l)
	top_hb.add_child(_title_pill)
	var title_spacer_r := Control.new()
	title_spacer_r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_spacer_r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_hb.add_child(title_spacer_r)

	var title_vb := VBoxContainer.new()
	title_vb.name = "RegionTitleVBox"
	title_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	title_vb.add_theme_constant_override("separation", 2)
	title_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_pill.add_child(title_vb)

	_title_lbl = Label.new()
	_title_lbl.name = "RegionTitleLabel"
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title_lbl.clip_text = false
	_title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	LialoTheme.apply_label(_title_lbl, 17, LialoTheme.TEXT_IVORY, true, 2)
	title_vb.add_child(_title_lbl)

	var underline_slot := Control.new()
	underline_slot.name = "RegionTitleUnderlineSlot"
	underline_slot.custom_minimum_size = Vector2(0, 2)
	underline_slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	underline_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_vb.add_child(underline_slot)

	_title_underline_bar = ColorRect.new()
	_title_underline_bar.name = "RegionTitleUnderlineBar"
	_title_underline_bar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_title_underline_bar.color = LialoTheme.SUIT_BELL
	_title_underline_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_underline_bar.modulate = Color(1.0, 1.0, 1.0, 0.0)
	_title_underline_bar.scale = Vector2(0.0, 1.0)
	underline_slot.add_child(_title_underline_bar)

	_title_pill.mouse_entered.connect(_on_title_pill_mouse_entered)
	_title_pill.mouse_exited.connect(_on_title_pill_mouse_exited)
	_title_pill.resized.connect(func() -> void:
		if is_instance_valid(_title_lbl):
			_title_lbl.pivot_offset = _title_lbl.size * 0.5
		if is_instance_valid(_title_underline_bar):
			_title_underline_bar.pivot_offset = _title_underline_bar.size * 0.5
	)

	var right_hb := HBoxContainer.new()
	right_hb.add_theme_constant_override("separation", 6)
	top_hb.add_child(right_hb)

	_gp_pill = PanelContainer.new()
	_gp_pill.add_theme_stylebox_override("panel", LialoTheme.make_pill_style(LialoTheme.BG_SLATE_DEEP, LialoTheme.BORDER_PEWTER, LialoTheme.RADIUS_BUTTON, 8, 4))
	right_hb.add_child(_gp_pill)

	_gold_prog_lbl = Label.new()
	_gold_prog_lbl.name = "GoldProgressLabel"
	_gold_prog_lbl.custom_minimum_size = Vector2(96, 30)
	_gold_prog_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_gold_prog_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	LialoTheme.apply_label(_gold_prog_lbl, 13, LialoTheme.TEXT_IVORY, true, 1)
	_gp_pill.add_child(_gold_prog_lbl)

	_deck_btn = _make_top_btn("DeckBtn", "DECK", 96, LialoTheme.SUIT_ACORN)
	_deck_btn.pressed.connect(func() -> void: deck_requested.emit())
	right_hb.add_child(_deck_btn)

	_shop_btn = _make_top_btn("ShopBtn", "SHOP", 96, LialoTheme.BORDER_PEWTER)
	_shop_btn.pressed.connect(func() -> void: shop_requested.emit())
	right_hb.add_child(_shop_btn)

	_contracts_btn = _make_top_btn("ContractsBtn", "CONTRACTS", 116, LialoTheme.BORDER_PEWTER)
	_contracts_btn.pressed.connect(_toggle_contracts_drawer)
	right_hb.add_child(_contracts_btn)

	_event_btn = _make_top_btn("EventBtn", "EVENT", 98, LialoTheme.SUIT_LEAF)
	_event_btn.pressed.connect(func() -> void: tavern_event_requested.emit(_era_id))
	right_hb.add_child(_event_btn)

	_codex_btn = _make_top_btn("CodexBtn", "CODEX", 92, LialoTheme.BORDER_PEWTER)
	_codex_btn.pressed.connect(func() -> void: codex_requested.emit())
	right_hb.add_child(_codex_btn)

	# 2. Left-Top Synergy Pill (offset_left = 16, offset_top = 80, auto-hides when Contracts Drawer opens)
	_synergy_pill = PanelContainer.new()
	_synergy_pill.name = "SynergyPill"
	_synergy_pill.anchor_left = 0.0
	_synergy_pill.anchor_top = 0.0
	_synergy_pill.offset_left = 16.0
	_synergy_pill.offset_top = 80.0
	_synergy_pill.offset_right = 392.0
	_synergy_pill.offset_bottom = 112.0
	_synergy_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_synergy_pill.visible = false
	_synergy_pill.add_theme_stylebox_override("panel", LialoTheme.make_pill_style(LialoTheme.BG_SLATE, LialoTheme.BORDER_PEWTER, LialoTheme.RADIUS_BUTTON, 10, 4))
	add_child(_synergy_pill)

	_synergy_lbl = Label.new()
	_synergy_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_synergy_lbl.clip_text = true
	_synergy_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	LialoTheme.apply_label(_synergy_lbl, 12, LialoTheme.TEXT_IVORY, false, 1)
	_synergy_pill.add_child(_synergy_lbl)

	# 3. Bottom-Left Woodcut Compass Rose (80x80px, uniform 16px edge margin)
	_compass_btn = _WoodcutCompassButton.new()
	_compass_btn.name = "CompassResetBtn"
	_compass_btn.anchor_left = 0.0
	_compass_btn.anchor_right = 0.0
	_compass_btn.anchor_top = 1.0
	_compass_btn.anchor_bottom = 1.0
	_compass_btn.offset_left = 16.0
	_compass_btn.offset_top = -96.0
	_compass_btn.offset_right = 96.0
	_compass_btn.offset_bottom = -16.0
	_compass_btn.tooltip_text = LialoI18n.tr_text("Reset 3D Camera", "Obnovit 3D kameru", _lang)
	_compass_btn.pressed.connect(func() -> void: camera_reset_requested.emit())
	add_child(_compass_btn)

	# 4. Compact Zoom/Pan Dock (uniform 16px bottom margin)
	_zoom_dock = PanelContainer.new()
	_zoom_dock.name = "ZoomPanDock"
	_zoom_dock.anchor_left = 0.0
	_zoom_dock.anchor_right = 0.0
	_zoom_dock.anchor_top = 1.0
	_zoom_dock.anchor_bottom = 1.0
	_zoom_dock.offset_left = 108.0
	_zoom_dock.offset_top = -56.0
	_zoom_dock.offset_right = 308.0
	_zoom_dock.offset_bottom = -16.0
	_zoom_dock.mouse_filter = Control.MOUSE_FILTER_STOP
	LialoTheme.apply_panel(_zoom_dock, LialoTheme.BG_SLATE, LialoTheme.BORDER_PEWTER, 1, LialoTheme.RADIUS_PANEL, 8, 5)
	add_child(_zoom_dock)

	var zoom_hb := HBoxContainer.new()
	zoom_hb.add_theme_constant_override("separation", 6)
	zoom_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	_zoom_dock.add_child(zoom_hb)

	_zoom_in_btn = Button.new()
	_zoom_in_btn.name = "ZoomInBtn"
	_zoom_in_btn.text = "+"
	_zoom_in_btn.custom_minimum_size = Vector2(30, 28)
	LialoTheme.apply_button(_zoom_in_btn, LialoTheme.BORDER_PEWTER, true, 14, LialoTheme.RADIUS_BUTTON)
	_zoom_in_btn.pressed.connect(func() -> void: zoom_step_requested.emit(1.0))
	zoom_hb.add_child(_zoom_in_btn)

	_zoom_reset_btn = Button.new()
	_zoom_reset_btn.name = "ZoomResetBtn"
	_zoom_reset_btn.text = "⟲"
	_zoom_reset_btn.custom_minimum_size = Vector2(30, 28)
	LialoTheme.apply_button(_zoom_reset_btn, LialoTheme.BORDER_PEWTER, true, 14, LialoTheme.RADIUS_BUTTON)
	_zoom_reset_btn.pressed.connect(func() -> void: camera_reset_requested.emit())
	zoom_hb.add_child(_zoom_reset_btn)

	_zoom_out_btn = Button.new()
	_zoom_out_btn.name = "ZoomOutBtn"
	_zoom_out_btn.text = "−"
	_zoom_out_btn.custom_minimum_size = Vector2(30, 28)
	LialoTheme.apply_button(_zoom_out_btn, LialoTheme.BORDER_PEWTER, true, 14, LialoTheme.RADIUS_BUTTON)
	_zoom_out_btn.pressed.connect(func() -> void: zoom_step_requested.emit(-1.0))
	zoom_hb.add_child(_zoom_out_btn)

	_zoom_lbl = Label.new()
	_zoom_lbl.name = "ZoomPercentLabel"
	_zoom_lbl.text = "100%"
	_zoom_lbl.custom_minimum_size = Vector2(52, 28)
	_zoom_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_zoom_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	LialoTheme.apply_label(_zoom_lbl, 12, LialoTheme.TEXT_IVORY, true, 1)
	zoom_hb.add_child(_zoom_lbl)

	# 5. Bottom-Right Compact Encounter Card (width = 392px, uniform 16px edge margin)
	_encounter_card = PanelContainer.new()
	_encounter_card.name = "EncounterCard"
	_encounter_card.anchor_left = 1.0
	_encounter_card.anchor_right = 1.0
	_encounter_card.anchor_top = 1.0
	_encounter_card.anchor_bottom = 1.0
	_encounter_card.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_encounter_card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_encounter_card.offset_left = -408.0
	_encounter_card.offset_top = -302.0
	_encounter_card.offset_right = -16.0
	_encounter_card.offset_bottom = -16.0
	_encounter_card.mouse_filter = Control.MOUSE_FILTER_STOP
	LialoTheme.apply_panel(_encounter_card, LialoTheme.BG_SLATE, LialoTheme.BORDER_PEWTER, 1, LialoTheme.RADIUS_PANEL, 16, 14)
	add_child(_encounter_card)

	var card_vb := VBoxContainer.new()
	card_vb.add_theme_constant_override("separation", 6)
	_encounter_card.add_child(card_vb)

	var header_hb := HBoxContainer.new()
	header_hb.add_theme_constant_override("separation", 8)
	card_vb.add_child(header_hb)

	_enc_city_lbl = Label.new()
	_enc_city_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_enc_city_lbl.clip_text = true
	_enc_city_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	LialoTheme.apply_label(_enc_city_lbl, 18, LialoTheme.TEXT_IVORY, true, 1)
	header_hb.add_child(_enc_city_lbl)

	_enc_badge_pan = PanelContainer.new()
	_enc_badge_pan.add_theme_stylebox_override("panel", LialoTheme.make_pill_style(LialoTheme.BG_SLATE_DEEP, LialoTheme.BORDER_PEWTER, LialoTheme.RADIUS_PILL, 10, 3))
	header_hb.add_child(_enc_badge_pan)

	_enc_badge_lbl = Label.new()
	LialoTheme.apply_label(_enc_badge_lbl, LialoTheme.FONT_SIZE_BADGE, LialoTheme.TEXT_SLATE_MUTED, true, 0)
	_enc_badge_pan.add_child(_enc_badge_lbl)

	var enc_divider := ColorRect.new()
	enc_divider.custom_minimum_size = Vector2(0, 1)
	enc_divider.color = Color(LialoTheme.BORDER_PEWTER.r, LialoTheme.BORDER_PEWTER.g, LialoTheme.BORDER_PEWTER.b, 0.55)
	enc_divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card_vb.add_child(enc_divider)

	_enc_opp_lbl = Label.new()
	_enc_opp_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	LialoTheme.apply_label(_enc_opp_lbl, 14, LialoTheme.TEXT_IVORY, true, 1)
	card_vb.add_child(_enc_opp_lbl)

	_enc_whisper_lbl = Label.new()
	_enc_whisper_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	LialoTheme.apply_label(_enc_whisper_lbl, 12, LialoTheme.TEXT_SLATE_MUTED, false, 0)
	card_vb.add_child(_enc_whisper_lbl)

	_enc_stats_lbl = Label.new()
	_enc_stats_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	LialoTheme.apply_label(_enc_stats_lbl, 12, LialoTheme.SUIT_LEAF.lightened(0.22), true, 0)
	card_vb.add_child(_enc_stats_lbl)

	_enc_rule_lbl = Label.new()
	_enc_rule_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_enc_rule_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	LialoTheme.apply_label(_enc_rule_lbl, 12, LialoTheme.TEXT_SLATE_MUTED, false, 0)
	card_vb.add_child(_enc_rule_lbl)

	_replay_mutator_row = VBoxContainer.new()
	_replay_mutator_row.name = "ReplayMutatorRow"
	_replay_mutator_row.visible = false
	_replay_mutator_row.add_theme_constant_override("separation", 4)
	card_vb.add_child(_replay_mutator_row)

	var mut_hdr := HBoxContainer.new()
	mut_hdr.add_theme_constant_override("separation", 6)
	_replay_mutator_row.add_child(mut_hdr)

	_replay_mutator_lbl = Label.new()
	_replay_mutator_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	LialoTheme.apply_label(_replay_mutator_lbl, 11, LialoTheme.TEXT_SLATE_MUTED, true, 0)
	mut_hdr.add_child(_replay_mutator_lbl)

	_replay_mastery_badge = Label.new()
	LialoTheme.apply_label(_replay_mastery_badge, 11, LialoTheme.SUIT_BELL, true, 0)
	mut_hdr.add_child(_replay_mastery_badge)

	var mut_btns_hb := HBoxContainer.new()
	mut_btns_hb.add_theme_constant_override("separation", 6)
	_replay_mutator_row.add_child(mut_btns_hb)

	for mut_id in REPLAY_CHALLENGE_MUTATORS:
		var mb := Button.new()
		mb.name = "MutatorBtn_%s" % mut_id
		mb.toggle_mode = true
		mb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mb.custom_minimum_size = Vector2(0, 28)
		mb.clip_text = true
		LialoTheme.apply_button(mb, LialoTheme.BORDER_PEWTER, false, 11, LialoTheme.RADIUS_BUTTON)
		var cap_mut: String = mut_id
		mb.pressed.connect(func() -> void: _on_replay_mutator_toggled(cap_mut))
		mut_btns_hb.add_child(mb)
		_replay_mutator_btns[mut_id] = mb

	var card_btns := HBoxContainer.new()
	card_btns.add_theme_constant_override("separation", 8)
	card_vb.add_child(card_btns)

	_enter_btn = Button.new()
	_enter_btn.name = "EnterDuelBtn"
	_enter_btn.text = "ENTER DUEL ›"
	_enter_btn.custom_minimum_size = Vector2(0, 40)
	_enter_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	LialoTheme.apply_semantic_button(_enter_btn, "danger", true, LialoTheme.FONT_SIZE_CTA, LialoTheme.RADIUS_BUTTON)
	_enter_btn.pressed.connect(func() -> void:
		if not _current_enc_playable:
			return
		if encounter_requested.get_connections().size() > 0:
			encounter_requested.emit(_era_id, _current_enc_idx)
		else:
			battle_requested.emit(_era_id, _current_stage_idx)
	)
	card_btns.add_child(_enter_btn)

	_story_btn = Button.new()
	_story_btn.name = "StoryBtn"
	_story_btn.text = "STORY"
	_story_btn.custom_minimum_size = Vector2(92, 40)
	LialoTheme.apply_semantic_button(_story_btn, "secondary_cta", true, 13, LialoTheme.RADIUS_BUTTON)
	_story_btn.pressed.connect(func() -> void:
		story_replay_requested.emit(_era_id, _current_stage_idx)
	)
	card_btns.add_child(_story_btn)

	# 6. Collapsible Left Contracts Drawer (uniform 16px left margin, clears TopBar)
	_contracts_drawer = PanelContainer.new()
	_contracts_drawer.name = "ContractsDrawer"
	_contracts_drawer.anchor_left = 0.0
	_contracts_drawer.anchor_right = 0.0
	_contracts_drawer.anchor_top = 0.0
	_contracts_drawer.anchor_bottom = 0.0
	_contracts_drawer.offset_left = 16.0
	_contracts_drawer.offset_top = 80.0
	_contracts_drawer.offset_right = 396.0
	_contracts_drawer.offset_bottom = 500.0
	_contracts_drawer.visible = false
	_contracts_drawer.mouse_filter = Control.MOUSE_FILTER_STOP
	LialoTheme.apply_panel(_contracts_drawer, LialoTheme.BG_SLATE, LialoTheme.BORDER_PEWTER, 1, LialoTheme.RADIUS_PANEL, 12, 10)
	add_child(_contracts_drawer)

	var scroll := ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_contracts_drawer.add_child(scroll)

	_contracts_vbox = VBoxContainer.new()
	_contracts_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_contracts_vbox.add_theme_constant_override("separation", 8)
	scroll.add_child(_contracts_vbox)

	# 7. Contextual Encounter Intro Card (replaces permanent right-side panel on Egypt minimal HUD)
	_context_intro_card = PanelContainer.new()
	_context_intro_card.name = "ContextualEncounterIntro"
	_context_intro_card.anchor_left = 0.5
	_context_intro_card.anchor_right = 0.5
	_context_intro_card.anchor_top = 1.0
	_context_intro_card.anchor_bottom = 1.0
	_context_intro_card.offset_left = -270.0
	_context_intro_card.offset_top = -236.0
	_context_intro_card.offset_right = 270.0
	_context_intro_card.offset_bottom = -26.0
	_context_intro_card.visible = false
	_context_intro_card.mouse_filter = Control.MOUSE_FILTER_STOP
	LialoTheme.apply_panel(_context_intro_card, LialoTheme.BG_SLATE, LialoTheme.BORDER_PEWTER, 1, LialoTheme.RADIUS_PANEL, 18, 14)
	add_child(_context_intro_card)

	var ctx_vb := VBoxContainer.new()
	ctx_vb.add_theme_constant_override("separation", 7)
	_context_intro_card.add_child(ctx_vb)

	var ctx_hdr := HBoxContainer.new()
	ctx_hdr.add_theme_constant_override("separation", 8)
	ctx_vb.add_child(ctx_hdr)

	_ctx_city_lbl = Label.new()
	_ctx_city_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ctx_city_lbl.add_theme_font_override("font", LialoTheme.campaign_title_font())
	_ctx_city_lbl.add_theme_font_size_override("font_size", 21)
	_ctx_city_lbl.add_theme_color_override("font_color", LialoTheme.TEXT_IVORY)
	_ctx_city_lbl.add_theme_color_override("font_shadow_color", Color(0.02, 0.025, 0.032, 0.88))
	_ctx_city_lbl.add_theme_constant_override("shadow_offset_y", 2)
	ctx_hdr.add_child(_ctx_city_lbl)

	_ctx_badge_pan = PanelContainer.new()
	_ctx_badge_pan.add_theme_stylebox_override("panel", LialoTheme.make_pill_style(LialoTheme.BG_SLATE_DEEP, LialoTheme.BORDER_PEWTER, LialoTheme.RADIUS_PILL, 10, 3))
	ctx_hdr.add_child(_ctx_badge_pan)

	_ctx_badge_lbl = Label.new()
	LialoTheme.apply_label(_ctx_badge_lbl, LialoTheme.FONT_SIZE_BADGE, LialoTheme.TEXT_SLATE_MUTED, true, 0)
	_ctx_badge_pan.add_child(_ctx_badge_lbl)

	_ctx_close_btn = Button.new()
	_ctx_close_btn.text = "✕"
	_ctx_close_btn.custom_minimum_size = Vector2(30, 30)
	LialoTheme.apply_semantic_button(_ctx_close_btn, "secondary_cta", true, 13, LialoTheme.RADIUS_BUTTON)
	_ctx_close_btn.pressed.connect(hide_contextual_encounter)
	ctx_hdr.add_child(_ctx_close_btn)

	var ctx_rule := ColorRect.new()
	ctx_rule.custom_minimum_size = Vector2(0, 1)
	ctx_rule.color = Color(LialoTheme.BORDER_PEWTER.r, LialoTheme.BORDER_PEWTER.g, LialoTheme.BORDER_PEWTER.b, 0.55)
	ctx_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ctx_vb.add_child(ctx_rule)

	_ctx_opp_lbl = Label.new()
	_ctx_opp_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	LialoTheme.apply_label(_ctx_opp_lbl, 15, LialoTheme.TEXT_IVORY, true, 1)
	ctx_vb.add_child(_ctx_opp_lbl)

	_ctx_desc_lbl = Label.new()
	_ctx_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ctx_desc_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	LialoTheme.apply_label(_ctx_desc_lbl, 13, LialoTheme.TEXT_SLATE_MUTED, false, 0)
	ctx_vb.add_child(_ctx_desc_lbl)

	var ctx_btns := HBoxContainer.new()
	ctx_btns.add_theme_constant_override("separation", 10)
	ctx_vb.add_child(ctx_btns)

	_ctx_enter_btn = Button.new()
	_ctx_enter_btn.text = "ENTER DUEL ›"
	_ctx_enter_btn.custom_minimum_size = Vector2(0, 40)
	_ctx_enter_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	LialoTheme.apply_semantic_button(_ctx_enter_btn, "danger", true, LialoTheme.FONT_SIZE_CTA, LialoTheme.RADIUS_BUTTON)
	_ctx_enter_btn.pressed.connect(func() -> void:
		if not _current_enc_playable:
			return
		hide_contextual_encounter()
		if encounter_requested.get_connections().size() > 0:
			encounter_requested.emit(_era_id, _current_enc_idx)
		else:
			battle_requested.emit(_era_id, _current_stage_idx)
	)
	ctx_btns.add_child(_ctx_enter_btn)

	_ctx_story_btn = Button.new()
	_ctx_story_btn.text = "STORY"
	_ctx_story_btn.custom_minimum_size = Vector2(96, 40)
	LialoTheme.apply_semantic_button(_ctx_story_btn, "secondary_cta", true, 13, LialoTheme.RADIUS_BUTTON)
	_ctx_story_btn.pressed.connect(func() -> void:
		hide_contextual_encounter()
		story_replay_requested.emit(_era_id, _current_stage_idx)
	)
	ctx_btns.add_child(_ctx_story_btn)


func _suit_badge_color(enc_type: String) -> Color:
	var key := enc_type.strip_edges().to_upper()
	var base: Color = LialoTheme.SUIT_BELL
	match key:
		"DUEL":
			base = LialoTheme.SUIT_BELL
		"TACTICAL_TRIAL", "TRIAL":
			base = LialoTheme.BORDER_SILVER
		"SIDE_CONTRACT", "CONTRACT":
			base = LialoTheme.SUIT_LEAF
		"EVENT_PACT", "EVENT", "PACT":
			base = LialoTheme.SUIT_ACORN
		"ELITE":
			base = LialoTheme.SUIT_HEART.lerp(LialoTheme.SUIT_ACORN, 0.35)
		"BOSS":
			base = LialoTheme.SUIT_HEART
	return LialoTheme.mute_accent(base, 0.24)


func _make_top_btn(btn_name: String, label_text: String, min_w: int, accent: Color) -> Button:
	var btn := Button.new()
	btn.name = btn_name
	btn.text = label_text
	btn.custom_minimum_size = Vector2(min_w, 38)
	btn.clip_text = false
	LialoTheme.apply_button(btn, accent, true, 12, 8)
	UiMotion.attach_hover_lift(btn)
	return btn


func _reset_title_hover_state() -> void:
	_title_hovered = false
	if is_instance_valid(_title_pill):
		UiMotion.kill_tween(_title_pill, "title_hover")
		if _minimal_mode:
			LialoTheme.apply_panel(_title_pill, Color(LialoTheme.BG_SLATE.r, LialoTheme.BG_SLATE.g, LialoTheme.BG_SLATE.b, 0.88), LialoTheme.BORDER_PEWTER, 1, LialoTheme.RADIUS_PANEL, 18, 6)
	if is_instance_valid(_title_lbl):
		_title_lbl.pivot_offset = _title_lbl.size * 0.5
		_title_lbl.scale = Vector2.ONE
		_title_lbl.modulate = Color(1.0, 1.0, 1.0, 0.96)
	if is_instance_valid(_title_underline_bar):
		_title_underline_bar.pivot_offset = _title_underline_bar.size * 0.5
		_title_underline_bar.scale = Vector2(0.0, 1.0)
		_title_underline_bar.modulate = Color(1.0, 1.0, 1.0, 0.0)


func _on_title_pill_mouse_entered() -> void:
	if _title_hovered or not is_instance_valid(_title_pill):
		return
	_title_hovered = true
	if is_instance_valid(_title_lbl):
		_title_lbl.pivot_offset = _title_lbl.size * 0.5
	if is_instance_valid(_title_underline_bar):
		_title_underline_bar.pivot_offset = _title_underline_bar.size * 0.5
	if _minimal_mode:
		LialoTheme.apply_panel(_title_pill, Color(LialoTheme.BG_SLATE_ELEV.r, LialoTheme.BG_SLATE_ELEV.g, LialoTheme.BG_SLATE_ELEV.b, 0.94), LialoTheme.SUIT_BELL, 1, LialoTheme.RADIUS_PANEL, 18, 6)
	if UiMotion.is_reduced_motion():
		UiMotion.kill_tween(_title_pill, "title_hover")
		if is_instance_valid(_title_lbl):
			_title_lbl.scale = Vector2.ONE
			_title_lbl.modulate = Color(1.08, 1.04, 0.98, 1.0)
		if is_instance_valid(_title_underline_bar):
			_title_underline_bar.scale = Vector2.ONE
			_title_underline_bar.modulate = Color(1.0, 1.0, 1.0, 0.88)
		return
	var tw := UiMotion.replace_tween(_title_pill, "title_hover").set_parallel(true)
	if is_instance_valid(_title_lbl):
		tw.tween_property(_title_lbl, "scale", Vector2(1.028, 1.028), UiMotion.DUR_MICRO + 0.05).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(_title_lbl, "modulate", Color(1.07, 1.04, 0.98, 1.0), UiMotion.DUR_MICRO + 0.05).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if is_instance_valid(_title_underline_bar):
		tw.tween_property(_title_underline_bar, "scale:x", 1.0, UiMotion.DUR_TAB).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(_title_underline_bar, "modulate:a", 0.92, UiMotion.DUR_MICRO + 0.04).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _on_title_pill_mouse_exited() -> void:
	if not _title_hovered or not is_instance_valid(_title_pill):
		return
	_title_hovered = false
	if is_instance_valid(_title_lbl):
		_title_lbl.pivot_offset = _title_lbl.size * 0.5
	if is_instance_valid(_title_underline_bar):
		_title_underline_bar.pivot_offset = _title_underline_bar.size * 0.5
	if _minimal_mode:
		LialoTheme.apply_panel(_title_pill, Color(LialoTheme.BG_SLATE.r, LialoTheme.BG_SLATE.g, LialoTheme.BG_SLATE.b, 0.88), LialoTheme.BORDER_PEWTER, 1, LialoTheme.RADIUS_PANEL, 18, 6)
	if UiMotion.is_reduced_motion():
		UiMotion.kill_tween(_title_pill, "title_hover")
		if is_instance_valid(_title_lbl):
			_title_lbl.scale = Vector2.ONE
			_title_lbl.modulate = Color(1.0, 1.0, 1.0, 0.96)
		if is_instance_valid(_title_underline_bar):
			_title_underline_bar.scale = Vector2(0.0, 1.0)
			_title_underline_bar.modulate = Color(1.0, 1.0, 1.0, 0.0)
		return
	var tw := UiMotion.replace_tween(_title_pill, "title_hover").set_parallel(true)
	if is_instance_valid(_title_lbl):
		tw.tween_property(_title_lbl, "scale", Vector2.ONE, UiMotion.DUR_MICRO + 0.04).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(_title_lbl, "modulate", Color(1.0, 1.0, 1.0, 0.96), UiMotion.DUR_MICRO + 0.04).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if is_instance_valid(_title_underline_bar):
		tw.tween_property(_title_underline_bar, "scale:x", 0.0, UiMotion.DUR_MICRO + 0.03).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(_title_underline_bar, "modulate:a", 0.0, UiMotion.DUR_MICRO + 0.02).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func configure_region(era_id: String, prof: Dictionary, lang: String) -> void:
	_era_id = era_id.strip_edges().to_lower()
	_prof = prof
	_lang = lang if not lang.is_empty() else "en"
	_minimal_mode = (_era_id in ["pravek_ua", "antika", "rim"])

	if _minimal_mode:
		match _era_id:
			"pravek_ua":
				_title_lbl.text = LialoI18n.tr_text("Prehistoric Ukraine", "Pravěká Ukrajina", _lang)
			"antika":
				_title_lbl.text = LialoI18n.tr_text("Ancient Egypt", "Starověký Egypt", _lang)
			"rim":
				_title_lbl.text = LialoI18n.tr_text("Imperial Rome", "Císařský Řím", _lang)
			_:
				var m_dict: Dictionary = ERA_TITLES.get(_era_id, {"en": _era_id.to_upper(), "cs": _era_id.to_upper()})
				_title_lbl.text = LialoI18n.tr_field(m_dict, "en", "cs", _lang)
		_title_lbl.add_theme_font_override("font", LialoTheme.campaign_title_font())
		_title_lbl.add_theme_color_override("font_color", LialoTheme.TEXT_IVORY)
		_title_lbl.add_theme_color_override("font_shadow_color", Color(0.02, 0.025, 0.032, 0.90))
		_title_lbl.add_theme_constant_override("shadow_offset_y", 2)
		# Compact floating layout: transparent full-width row + snug Obsidian Slate title pill hugging the region name
		_top_bar.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		if is_instance_valid(_title_pill):
			LialoTheme.apply_panel(_title_pill, Color(LialoTheme.BG_SLATE.r, LialoTheme.BG_SLATE.g, LialoTheme.BG_SLATE.b, 0.88), LialoTheme.BORDER_PEWTER, 1, LialoTheme.RADIUS_PANEL, 18, 6)
	else:
		var t_dict: Dictionary = ERA_TITLES.get(_era_id, {"en": _era_id.to_upper(), "cs": _era_id.to_upper()})
		var region_title := LialoI18n.tr_field(t_dict, "en", "cs", _lang)
		var era_date := CampaignNarrativeDirector.get_era_date_label(_era_id, _lang)
		_title_lbl.text = "%s • %s" % [region_title, era_date] if not era_date.is_empty() else region_title
		_title_lbl.add_theme_font_override("font", LialoTheme.display_font())
		if is_instance_valid(_title_pill):
			_title_pill.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		LialoTheme.apply_panel(_top_bar, LialoTheme.BG_SLATE, LialoTheme.BORDER_PEWTER, 1, LialoTheme.RADIUS_PANEL, 10, 6)
	_reset_title_hover_state()

	for w in [_gp_pill, _contracts_btn, _event_btn, _codex_btn, _compass_btn, _encounter_card]:
		if is_instance_valid(w):
			w.visible = not _minimal_mode
	if is_instance_valid(_shop_btn):
		_shop_btn.visible = true
	if _minimal_mode and is_instance_valid(_contracts_drawer):
		_contracts_drawer.visible = false
	if is_instance_valid(_zoom_dock):
		_zoom_dock.offset_left = 16.0 if _minimal_mode else 108.0
		_zoom_dock.offset_right = 216.0 if _minimal_mode else 308.0
		_zoom_dock.offset_top = -56.0
		_zoom_dock.offset_bottom = -16.0
	hide_contextual_encounter()

	_back_btn.text = LialoI18n.tr_text("← GLOBE", "← GLÓBUS", _lang)
	_deck_btn.text = LialoI18n.tr_text("DECK", "BALÍČEK", _lang)
	var gold := int(prof.get("gold", 0))
	if _minimal_mode and gold > 0:
		_shop_btn.text = LialoI18n.tr_text("SHOP • %d Fl", "OBCHOD • %d Fl", _lang) % gold
	else:
		_shop_btn.text = LialoI18n.tr_text("SHOP", "OBCHOD", _lang)
	if _minimal_mode and is_instance_valid(_shop_btn):
		var shop_accent := LialoTheme.SUIT_BELL if gold >= 15 else LialoTheme.BORDER_PEWTER
		LialoTheme.apply_button(_shop_btn, shop_accent, gold >= 15, 12, LialoTheme.RADIUS_BUTTON)
	_contracts_btn.text = LialoI18n.tr_text("CONTRACTS", "ZAKÁZKY", _lang)
	_event_btn.text = LialoI18n.tr_text("EVENT", "UDÁLOST", _lang)
	_codex_btn.text = LialoI18n.tr_text("CODEX", "KODEX", _lang)
	_story_btn.text = LialoI18n.tr_text("STORY", "PŘÍBĚH", _lang)
	if is_instance_valid(_ctx_story_btn):
		_ctx_story_btn.text = _story_btn.text

	var done_cnt := CampaignEncounterAtlas.get_era_completion_count(prof, _era_id)
	var total_enc := maxi(1, CampaignEncounterAtlas.get_era_encounters(_era_id).size())
	_gold_prog_lbl.text = "%d Fl • %d/%d" % [gold, done_cnt, total_enc]

	if is_instance_valid(_compass_btn):
		_compass_btn.tooltip_text = LialoI18n.tr_text("Reset 3D Camera", "Obnovit 3D kameru", _lang)

	rebuild_contracts(_era_id, prof, _lang)
	_sync_synergy_pill_visibility()
	_apply_font_sizes()


func update_encounter_card(enc_data: Dictionary, is_playable: bool, is_completed: bool, narrative_whisper: String = "") -> void:
	_current_enc_idx = int(enc_data.get("encounter_idx", 0))
	_current_stage_idx = int(enc_data.get("legacy_stage_idx", CampaignEncounterAtlas.encounter_idx_to_legacy_stage(_current_enc_idx)))
	_current_enc_playable = is_playable

	var city := LialoI18n.tr_field(enc_data, "city_name", "city_name_cs", _lang)
	if city.is_empty():
		city = LialoI18n.tr_field(enc_data, "city_en", "city_cs", _lang)
	if city.is_empty():
		city = String(enc_data.get("id", "STOP"))
	_enc_city_lbl.text = city

	var enc_type := String(enc_data.get("encounter_type", "DUEL"))
	var type_meta: Dictionary = CampaignEncounterAtlas.ENCOUNTER_TYPE_META.get(enc_type, {})
	var badge_txt := LialoI18n.tr_field(type_meta, "badge_en", "badge_cs", _lang)
	if badge_txt.is_empty():
		badge_txt = enc_type
	_enc_badge_lbl.text = badge_txt
	var badge_col: Color = _suit_badge_color(enc_type)
	_enc_badge_pan.add_theme_stylebox_override("panel", LialoTheme.make_pill_style(LialoTheme.BG_SLATE_DEEP, badge_col, LialoTheme.RADIUS_PILL, 10, 3))
	LialoTheme.apply_label(_enc_badge_lbl, 12 if _large_text else LialoTheme.FONT_SIZE_BADGE, badge_col.lightened(0.18), true, 0)

	var opp := LialoI18n.tr_field(enc_data, "stage_name", "stage_name_cs", _lang)
	if opp.is_empty():
		opp = LialoI18n.tr_field(enc_data, "opponent_en", "opponent_cs", _lang)
	_enc_opp_lbl.text = opp

	var whisper := narrative_whisper.strip_edges()
	if whisper.is_empty():
		whisper = CampaignNarrativeDirector.get_encounter_whisper(_era_id, String(enc_data.get("id", "")), _lang)
	_enc_whisper_lbl.text = whisper

	var asc := int(_prof.get("ascension", 0))
	var diff := String(_prof.get("difficulty", "traveler"))
	var target_score := CampaignEncounterAtlas.compute_encounter_target_score(_era_id, _current_enc_idx, asc, diff)
	var reward := LialoI18n.tr_field(enc_data, "reward_en", "reward_cs", _lang)
	if reward.is_empty():
		reward = "%d Fl" % int(enc_data.get("gold", 20))
	var status_tag := LialoI18n.tr_text("CLEARED", "SPLNĚNO", _lang) if is_completed else (LialoI18n.tr_text("OPEN", "OTEVŘENO", _lang) if is_playable else LialoI18n.tr_text("LOCKED", "ZAMČENO", _lang))
	_enc_stats_lbl.text = "%s: %d  •  %s  •  [%s]" % [LialoI18n.tr_text("Target", "Cíl", _lang), target_score, reward, status_tag]

	var rule_line := LialoI18n.tr_field(enc_data, "boss_desc", "boss_desc_cs", _lang)
	if rule_line.is_empty():
		rule_line = LialoI18n.tr_field(enc_data, "desc_en", "desc_cs", _lang)
	_enc_rule_lbl.text = rule_line

	if is_instance_valid(_replay_mutator_row):
		_replay_mutator_row.visible = is_completed
		if is_instance_valid(_encounter_card):
			_encounter_card.offset_top = -354.0 if is_completed else -302.0
		if is_completed:
			_refresh_replay_mutator_ui(String(enc_data.get("id", "")))

	_enter_btn.disabled = not is_playable
	if not is_playable:
		_enter_btn.text = LialoI18n.tr_text("LOCKED", "ZAMČENO", _lang)
		LialoTheme.apply_semantic_button(_enter_btn, "locked", true, LialoTheme.FONT_SIZE_CTA, LialoTheme.RADIUS_BUTTON)
	elif is_completed:
		_enter_btn.text = LialoI18n.tr_text("REPLAY DUEL ›", "ZNOVU HRÁT ›", _lang)
		LialoTheme.apply_semantic_button(_enter_btn, "secondary_cta", true, LialoTheme.FONT_SIZE_CTA, LialoTheme.RADIUS_BUTTON)
	else:
		_enter_btn.text = LialoI18n.tr_text("ENTER DUEL ›", "VSTOUPIT DO DUELU ›", _lang)
		LialoTheme.apply_semantic_button(_enter_btn, "danger", true, LialoTheme.FONT_SIZE_CTA, LialoTheme.RADIUS_BUTTON)

	if is_instance_valid(_context_intro_card):
		_ctx_city_lbl.text = city
		_ctx_badge_lbl.text = badge_txt
		if is_instance_valid(_ctx_badge_pan):
			_ctx_badge_pan.add_theme_stylebox_override("panel", LialoTheme.make_pill_style(LialoTheme.BG_SLATE_DEEP, badge_col, LialoTheme.RADIUS_PILL, 10, 3))
		LialoTheme.apply_label(_ctx_badge_lbl, 12 if _large_text else LialoTheme.FONT_SIZE_BADGE, badge_col.lightened(0.18), true, 0)
		_ctx_opp_lbl.text = "%s  •  %s" % [opp, status_tag]
		_ctx_desc_lbl.text = "%s\n%s" % [whisper, rule_line] if not rule_line.is_empty() else whisper
		_ctx_enter_btn.disabled = not is_playable
		_ctx_enter_btn.text = _enter_btn.text
		var ctx_role := "locked" if not is_playable else ("secondary_cta" if is_completed else "danger")
		LialoTheme.apply_semantic_button(_ctx_enter_btn, ctx_role, true, LialoTheme.FONT_SIZE_CTA, LialoTheme.RADIUS_BUTTON)


func show_contextual_encounter(enc_data: Dictionary, is_playable: bool, is_completed: bool, narrative_whisper: String = "") -> void:
	update_encounter_card(enc_data, is_playable, is_completed, narrative_whisper)
	if is_instance_valid(_context_intro_card):
		if not _context_intro_card.visible:
			UiMotion.open_panel(_context_intro_card)


func hide_contextual_encounter() -> void:
	if is_instance_valid(_context_intro_card):
		_context_intro_card.visible = false


func is_contextual_encounter_open() -> bool:
	return is_instance_valid(_context_intro_card) and _context_intro_card.visible


func set_deck_synergy_summary(summary_text: String) -> void:
	_synergy_summary_cache = summary_text
	if is_instance_valid(_synergy_lbl):
		_synergy_lbl.text = summary_text
	_sync_synergy_pill_visibility()


func set_zoom_percent(pct: int) -> void:
	if is_instance_valid(_zoom_lbl):
		_zoom_lbl.text = "%d%%" % clampi(pct, 10, 400)


func rebuild_contracts(era_id: String, prof: Dictionary, lang: String) -> void:
	if not is_instance_valid(_contracts_vbox):
		return
	for ch in _contracts_vbox.get_children():
		_contracts_vbox.remove_child(ch)
		ch.queue_free()

	var hdr := Label.new()
	hdr.text = LialoI18n.tr_text("SIDE CONTRACTS", "VEDLEJŠÍ ZAKÁZKY", lang)
	hdr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hdr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	LialoTheme.apply_label(hdr, 16 if _large_text else 14, LialoTheme.TEXT_IVORY, true, 1)
	_contracts_vbox.add_child(hdr)

	var completed: Array = prof.get("completed_side_missions", []) if prof.get("completed_side_missions", []) is Array else []
	var contracts := CampaignExpansionData.get_all_contracts_for_era(era_id).duplicate()
	if LoreCodexData.is_act_vi_unlocked(prof):
		contracts.append(CampaignExpansionData.ACT_VI_CONTRACT)

	for c in contracts:
		var cid := String(c.get("id", ""))
		var done := (cid in completed)
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		LialoTheme.apply_panel(card, LialoTheme.BG_SLATE_DEEP, LialoTheme.SUIT_LEAF if done else LialoTheme.BORDER_PEWTER, 1, LialoTheme.RADIUS_BUTTON, 10, 8)
		var cvb := VBoxContainer.new()
		cvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cvb.add_theme_constant_override("separation", 4)
		card.add_child(cvb)

		var t_lbl := Label.new()
		var ctitle := LialoI18n.tr_field(c, "title_en", "title_cs", lang)
		if ctitle.is_empty():
			ctitle = cid
		t_lbl.text = ("%s " % ("✓" if done else "•")) + ctitle
		t_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		LialoTheme.apply_label(t_lbl, 14 if _large_text else 13, LialoTheme.SUIT_LEAF.lightened(0.20) if done else LialoTheme.TEXT_IVORY, true, 0)
		cvb.add_child(t_lbl)

		var d_lbl := Label.new()
		d_lbl.text = LialoI18n.tr_field(c, "desc_en", "desc_cs", lang)
		d_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		LialoTheme.apply_label(d_lbl, 13 if _large_text else 11, LialoTheme.TEXT_SLATE_MUTED, false, 0)
		cvb.add_child(d_lbl)

		var play_btn := Button.new()
		play_btn.text = LialoI18n.tr_text("CHALLENGE (+%d Fl)", "VÝZVA (+%d Fl)", lang) % int(c.get("gold", 80))
		play_btn.custom_minimum_size = Vector2(0, 32)
		LialoTheme.apply_button(play_btn, LialoTheme.SUIT_LEAF if done else LialoTheme.BORDER_PEWTER, true, 13 if _large_text else 12, LialoTheme.RADIUS_BUTTON)
		var cap_cid := cid
		play_btn.pressed.connect(func() -> void: side_contract_requested.emit(cap_cid))
		cvb.add_child(play_btn)
		_contracts_vbox.add_child(card)


func get_selected_replay_mutator() -> String:
	return _selected_replay_mutator


func _on_replay_mutator_toggled(mutator_id: String) -> void:
	if _selected_replay_mutator == mutator_id:
		_selected_replay_mutator = ""
	else:
		_selected_replay_mutator = mutator_id
	_refresh_replay_mutator_ui("")
	replay_mutator_selected.emit(_selected_replay_mutator)


func _refresh_replay_mutator_ui(enc_id: String) -> void:
	if is_instance_valid(_replay_mutator_lbl):
		_replay_mutator_lbl.text = LialoI18n.tr_text("REPLAY MUTATORS (OPT-IN)", "VÝZVY PRO OPAKOVÁNÍ", _lang)
	if is_instance_valid(_replay_mastery_badge):
		var cleared_map: Variant = _prof.get("replay_mastery", {})
		var count := 0
		if cleared_map is Dictionary and not enc_id.is_empty():
			var rec: Variant = (cleared_map as Dictionary).get(enc_id, [])
			if rec is Array:
				count = (rec as Array).size()
		if count > 0:
			_replay_mastery_badge.text = LialoI18n.tr_text("★ %d/3 MASTERY", "★ %d/3 MISTROVSTVÍ", _lang) % mini(count, 3)
		else:
			_replay_mastery_badge.text = LialoI18n.tr_text("★ MASTERED", "★ ZVLÁDNUTO", _lang)
	var labels := {
		"RANK_INVERSION_TIDE": LialoI18n.tr_text("Invert", "Obrácené", _lang),
		"TEMPEST_COMBO_CONTRACT": LialoI18n.tr_text("Tempest", "Bouře", _lang),
		"IRON_WALL": LialoI18n.tr_text("Iron Wall", "Železná zeď", _lang),
	}
	for mut_id in REPLAY_CHALLENGE_MUTATORS:
		var mid := String(mut_id)
		var mb: Button = _replay_mutator_btns.get(mid, null)
		if not is_instance_valid(mb):
			continue
		var active: bool = (_selected_replay_mutator == mid)
		mb.set_pressed_no_signal(active)
		mb.text = String(labels.get(mid, mid))
		LialoTheme.apply_button(mb, LialoTheme.SUIT_BELL if active else LialoTheme.BORDER_PEWTER, active, 11 + (2 if _large_text else 0), LialoTheme.RADIUS_BUTTON)


func set_large_text_mode(enabled: bool) -> void:
	_large_text = enabled
	_apply_font_sizes()


func _apply_font_sizes() -> void:
	var bump := 2 if _large_text else 0
	if is_instance_valid(_title_lbl):
		var base_t := 25 if _minimal_mode else 17
		_title_lbl.add_theme_font_size_override("font_size", base_t + bump)
	if is_instance_valid(_gold_prog_lbl):
		_gold_prog_lbl.add_theme_font_size_override("font_size", 13 + bump)
	for b in [_back_btn, _deck_btn, _shop_btn, _contracts_btn, _event_btn, _codex_btn]:
		if is_instance_valid(b):
			b.add_theme_font_size_override("font_size", 12 + bump)
	if is_instance_valid(_synergy_lbl):
		_synergy_lbl.add_theme_font_size_override("font_size", 12 + bump)
	if is_instance_valid(_enc_city_lbl):
		_enc_city_lbl.add_theme_font_size_override("font_size", 18 + bump)
	if is_instance_valid(_enc_opp_lbl):
		_enc_opp_lbl.add_theme_font_size_override("font_size", 14 + bump)
	if is_instance_valid(_enc_whisper_lbl):
		_enc_whisper_lbl.add_theme_font_size_override("font_size", 12 + bump)
	if is_instance_valid(_enc_stats_lbl):
		_enc_stats_lbl.add_theme_font_size_override("font_size", 13 + bump)
	if is_instance_valid(_enc_rule_lbl):
		_enc_rule_lbl.add_theme_font_size_override("font_size", 12 + bump)
	if is_instance_valid(_replay_mutator_lbl):
		_replay_mutator_lbl.add_theme_font_size_override("font_size", 11 + bump)
	if is_instance_valid(_replay_mastery_badge):
		_replay_mastery_badge.add_theme_font_size_override("font_size", 11 + bump)
	for mut_id in _replay_mutator_btns:
		var mb: Button = _replay_mutator_btns[mut_id]
		if is_instance_valid(mb):
			mb.add_theme_font_size_override("font_size", 11 + bump)
	if is_instance_valid(_enter_btn):
		_enter_btn.add_theme_font_size_override("font_size", 14 + bump)
	if is_instance_valid(_story_btn):
		_story_btn.add_theme_font_size_override("font_size", 13 + bump)
	if is_instance_valid(_zoom_lbl):
		_zoom_lbl.add_theme_font_size_override("font_size", 12 + bump)


func _toggle_contracts_drawer() -> void:
	if not is_instance_valid(_contracts_drawer):
		return
	var is_open := _contracts_drawer.visible and not bool(_contracts_drawer.get_meta("_closing", false))
	if not is_open:
		_contracts_drawer.set_meta("_closing", false)
		rebuild_contracts(_era_id, _prof, _lang)
		UiMotion.open_panel(_contracts_drawer)
	else:
		_contracts_drawer.set_meta("_closing", true)
		UiMotion.close_panel(_contracts_drawer, null, func() -> void:
			if is_instance_valid(_contracts_drawer):
				_contracts_drawer.set_meta("_closing", false)
			_sync_synergy_pill_visibility()
		)
	_sync_synergy_pill_visibility()


func _sync_synergy_pill_visibility() -> void:
	if is_instance_valid(_synergy_pill):
		if _minimal_mode:
			_synergy_pill.visible = false
			return
		var drawer_open := is_instance_valid(_contracts_drawer) and _contracts_drawer.visible and not bool(_contracts_drawer.get_meta("_closing", false))
		_synergy_pill.visible = (not _synergy_summary_cache.is_empty()) and not drawer_open


func point_over_hud(global_pos: Vector2) -> bool:
	for c in [_top_bar, _compass_btn, _zoom_dock, _encounter_card, _contracts_drawer, _context_intro_card]:
		if is_instance_valid(c) and (c as Control).visible and (c as Control).get_global_rect().has_point(global_pos):
			return true
	return false


func get_hud_rects() -> Dictionary:
	return {
		"top_bar": _top_bar.get_global_rect() if is_instance_valid(_top_bar) else Rect2(),
		"compass": _compass_btn.get_global_rect() if is_instance_valid(_compass_btn) else Rect2(),
		"zoom_dock": _zoom_dock.get_global_rect() if is_instance_valid(_zoom_dock) else Rect2(),
		"encounter_card": _encounter_card.get_global_rect() if is_instance_valid(_encounter_card) else Rect2(),
		"contracts_drawer": _contracts_drawer.get_global_rect() if is_instance_valid(_contracts_drawer) else Rect2(),
		"context_intro_card": _context_intro_card.get_global_rect() if is_instance_valid(_context_intro_card) else Rect2(),
	}


class _WoodcutCompassButton extends Button:
	var anim_time: float = 0.0

	func _init() -> void:
		flat = true
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var empty_sb := StyleBoxEmpty.new()
		for st in ["normal", "hover", "pressed", "focus", "disabled"]:
			add_theme_stylebox_override(st, empty_sb)

	func _draw() -> void:
		var center := size * 0.5
		var radius := minf(size.x, size.y) * 0.45
		var ink := LialoTheme.BG_SLATE_DEEP
		var ivory := LialoTheme.TEXT_IVORY
		var accent := LialoTheme.SUIT_BELL
		draw_circle(center, radius + 3.0, Color(0.015, 0.020, 0.028, 0.50))
		draw_arc(center, radius, 0.0, TAU, 48, LialoTheme.BORDER_PEWTER, 2.0, true)
		draw_arc(center, radius * 0.80, 0.0, TAU, 36, accent, 1.3, true)
		for tick_i in range(16):
			var a := float(tick_i) * TAU / 16.0
			var r0 := radius * (0.76 if tick_i % 2 == 0 else 0.86)
			draw_line(center + Vector2.from_angle(a) * r0, center + Vector2.from_angle(a) * radius, ink, 1.4, true)
		var rot := 0.0 if UiMotion.is_reduced_motion() else (anim_time * 0.08 + sin(anim_time * 0.55) * 0.06)
		for pt_i in range(8):
			var a := rot + float(pt_i) * TAU / 8.0
			var tip := center + Vector2.from_angle(a) * (radius * (0.94 if pt_i % 2 == 0 else 0.66))
			var left := center + Vector2.from_angle(a - 0.28) * (radius * 0.20)
			var right := center + Vector2.from_angle(a + 0.28) * (radius * 0.20)
			draw_colored_polygon(PackedVector2Array([center, tip, left]), accent if pt_i == 0 else ink)
			draw_colored_polygon(PackedVector2Array([center, tip, right]), ivory if pt_i % 2 == 0 else LialoTheme.BG_SLATE_ELEV)
		draw_circle(center, radius * 0.14, accent)
		draw_arc(center, radius * 0.14, 0.0, TAU, 16, ink, 1.4, true)
