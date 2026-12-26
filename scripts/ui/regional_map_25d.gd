class_name RegionalMap25D
extends Control

const LialoTheme := preload("res://scripts/ui/lialo_theme.gd")
const CampaignStopProfiles := preload("res://scripts/campaign/campaign_stop_profiles.gd")
const CampaignEncounterAtlas := preload("res://scripts/campaign/campaign_encounter_atlas.gd")
const RegionalEnvDiorama25D := preload("res://scripts/ui/regional_env_diorama_25d.gd")
const ResourceStreamer := preload("res://scripts/core/resource_streamer.gd")
const WorldResourceManager := preload("res://scripts/world/world_resource_manager.gd")
const UiMotion := preload("res://scripts/ui/ui_motion.gd")
const Toon := preload("res://scripts/toon_style.gd")
const CampaignHudCommon := preload("res://scripts/ui/campaign_hud_common.gd")
const CampaignNarrativeDirector := preload("res://scripts/campaign/campaign_narrative_director.gd")
const PreBattleChallengerIntro := preload("res://scripts/ui/pre_battle_challenger_intro.gd")

signal battle_requested(era_id: String, stage_idx: int)
signal encounter_requested(era_id: String, encounter_idx: int)
signal back_to_world_requested()
signal story_replay_requested(era_id: String, stage_idx: int)
signal deck_requested()
signal shop_requested()
signal codex_requested()
signal side_contract_requested(contract_id: String)
signal tavern_event_requested(era_id: String)

const MAP_TEXTURES := {
	"antika": "res://assets/maps/terrain_antika.png",
	"rim": "res://assets/maps/terrain_rim.png",
	"stredovek": "res://assets/maps/terrain_stredovek.png",
	"objavy": "res://assets/maps/terrain_objavy.png",
	"prohibicia": "res://assets/maps/terrain_prohibicia.png",
}

var _era_id: String = "antika"
var _lang: String = "en"
var _prof: Dictionary = {}
var _stages: Array = []
var _using_atlas_encounters: bool = false
var _unlocked_max_idx: int = 0
var _era_cleared: bool = false
var _selected_idx: int = 0
var _challenger_intro: PreBattleChallengerIntro = null
var _hovered_idx: int = -1
var _prev_tw_idx: int = -1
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
var _first_station_reveal_lbl: Label = null
var _hud: CampaignHudCommon

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()

func _draw_living_atlas_cities(_canvas: Control) -> void:
	# Outer fullscreen border hairline removed intentionally so HUD aligns cleanly to screen edges.
	pass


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
	if _env_diorama.has_signal("camera_updated"):
		_env_diorama.connect("camera_updated", Callable(self, "_layout_pins"))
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

	_trail_canvas = _RegionalTrailCanvas.new()
	_trail_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_trail_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_trail_canvas.visible = true
	add_child(_trail_canvas)

	_pins_layer = Control.new()
	_pins_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pins_layer.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_pins_layer)

	_first_station_reveal_lbl = Label.new()
	_first_station_reveal_lbl.name = "FirstStationRevealLabel"
	_first_station_reveal_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_first_station_reveal_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_first_station_reveal_lbl.clip_text = false
	_first_station_reveal_lbl.visible = false
	_first_station_reveal_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_first_station_reveal_lbl.add_theme_font_override("font", LialoTheme.campaign_title_font())
	_first_station_reveal_lbl.add_theme_font_size_override("font_size", 15)
	_first_station_reveal_lbl.add_theme_color_override("font_color", LialoTheme.TEXT_IVORY)
	_first_station_reveal_lbl.add_theme_color_override("font_shadow_color", Color(0.02, 0.02, 0.03, 0.92))
	_first_station_reveal_lbl.add_theme_constant_override("shadow_offset_y", 1)
	var rev_sb := LialoTheme.make_panel_style(
		Color(LialoTheme.BG_SLATE.r, LialoTheme.BG_SLATE.g, LialoTheme.BG_SLATE.b, 0.92),
		LialoTheme.SUIT_BELL,
		1,
		LialoTheme.RADIUS_BUTTON,
		12,
		5
	)
	_first_station_reveal_lbl.add_theme_stylebox_override("normal", rev_sb)
	add_child(_first_station_reveal_lbl)

	_hud = CampaignHudCommon.new()
	_hud.name = "CampaignHudCommon"
	add_child(_hud)
	_hud.back_to_globe_requested.connect(func() -> void: back_to_world_requested.emit())
	_hud.battle_requested.connect(func(era_id: String, stage_idx: int) -> void: battle_requested.emit(era_id, stage_idx))
	_hud.encounter_requested.connect(func(era_id: String, enc_idx: int) -> void:
		if encounter_requested.get_connections().size() > 0:
			encounter_requested.emit(era_id, enc_idx)
		else:
			battle_requested.emit(era_id, CampaignEncounterAtlas.encounter_idx_to_legacy_stage(enc_idx))
	)
	_hud.story_replay_requested.connect(func(era_id: String, stage_idx: int) -> void: story_replay_requested.emit(era_id, stage_idx))
	_hud.deck_requested.connect(func() -> void: deck_requested.emit())
	_hud.shop_requested.connect(func() -> void: shop_requested.emit())
	_hud.codex_requested.connect(func() -> void: codex_requested.emit())
	_hud.side_contract_requested.connect(func(cid: String) -> void: side_contract_requested.emit(cid))
	_hud.tavern_event_requested.connect(func(era_id: String) -> void: tavern_event_requested.emit(era_id))
	_hud.zoom_step_requested.connect(func(steps: float) -> void: zoom_by_step(steps))
	_hud.camera_reset_requested.connect(func() -> void: reset_camera(false))

	resized.connect(_layout_pins)

func open_region(era_id: String, prof: Dictionary, lang: String = "en") -> void:
	_era_id = era_id
	_prof = prof
	_lang = lang
	var atlas_list := CampaignEncounterAtlas.get_era_encounters(era_id)
	_stages = []
	_using_atlas_encounters = not atlas_list.is_empty()
	if _using_atlas_encounters:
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
	_reset_first_station_reveal()

	var tex_path: String = str(MAP_TEXTURES.get(era_id, "res://assets/maps/terrain_antika.png"))
	_map_tex_rect.texture = Toon.tex(tex_path)
	if is_instance_valid(_env_diorama):
		_env_diorama.call("set_active_viewport", true)
		_env_diorama.call("set_era", era_id, _stages)
		_env_diorama.call("focus_landmark", _selected_idx, true)

	if is_instance_valid(_hud):
		_hud.configure_region(era_id, prof, lang)
		_hud.set_large_text_mode(bool(prof.get("large_text", false)))
		if is_instance_valid(_hud._contracts_drawer):
			_hud._contracts_drawer.visible = false
	_rebuild_pins()
	_layout_pins()
	_update_info_card()
	_update_zoom_label()
	UiMotion.kill_tween(self, "panel")
	scale = Vector2.ONE
	rotation = 0.0
	position = Vector2.ZERO
	modulate = Color.WHITE
	if is_instance_valid(_env_diorama) and _env_diorama.has_method("sync_camera_now"):
		_env_diorama.call("sync_camera_now", 0.0)
	_layout_pins()
	show()
	call_deferred("_layout_pins")

## Returns frame-sliced activation steps for GlobeTravelTransition so TravelSpinner
## continues orbiting smoothly while the 3D regional diorama is constructed.
func build_open_region_steps(era_id: String, prof: Dictionary, lang: String) -> Array[Dictionary]:
	_era_id = era_id
	_prof = prof
	_lang = lang
	var atlas_list := CampaignEncounterAtlas.get_era_encounters(era_id)
	_stages = []
	_using_atlas_encounters = not atlas_list.is_empty()
	if _using_atlas_encounters:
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
	_reset_first_station_reveal()

	var steps: Array[Dictionary] = []
	var tex_path: String = str(MAP_TEXTURES.get(era_id, "res://assets/maps/terrain_antika.png"))
	steps.append({
		"phase": LialoI18n.tr_text("Preparing regional atlas...", "Připravuji regionální atlas...", lang),
		"callable": func() -> void:
			_map_tex_rect.texture = Toon.tex(tex_path)
			if is_instance_valid(_env_diorama):
				_env_diorama.call("set_active_viewport", true),
	})
	if is_instance_valid(_env_diorama) and _env_diorama.has_method("begin_staged_era_build"):
		var build_steps: Array = _env_diorama.call("begin_staged_era_build", era_id, _stages)
		for bi in range(build_steps.size()):
			var bdict: Dictionary = build_steps[bi] as Dictionary if build_steps[bi] is Dictionary else {}
			var phase_txt := String(bdict.get("phase", LialoI18n.tr_text("Building regional terrain...", "Stavím terén regionu...", lang)))
			steps.append({
				"phase": phase_txt,
				"callable": func() -> void:
					if is_instance_valid(_env_diorama):
						_env_diorama.call("step_staged_era_build"),
			})
	steps.append({
		"phase": LialoI18n.tr_text("Finalizing campaign landmarks...", "Dokončuji body kampaně...", lang),
		"callable": func() -> void:
			if is_instance_valid(_env_diorama):
				_env_diorama.call("focus_landmark", _selected_idx, true)
			if is_instance_valid(_hud):
				_hud.configure_region(era_id, prof, lang)
				_hud.set_large_text_mode(bool(prof.get("large_text", false)))
				if is_instance_valid(_hud._contracts_drawer):
					_hud._contracts_drawer.visible = false
			_rebuild_pins()
			_layout_pins()
			_update_info_card()
			_update_zoom_label()
			UiMotion.kill_tween(self, "panel")
			scale = Vector2.ONE
			rotation = 0.0
			position = Vector2.ZERO
			modulate = Color.WHITE
			if is_instance_valid(_env_diorama) and _env_diorama.has_method("sync_camera_now"):
				_env_diorama.call("sync_camera_now", 0.0)
			_layout_pins()
			show()
			call_deferred("_layout_pins"),
	})
	return steps

func close_region() -> void:
	_reset_first_station_reveal()
	if is_instance_valid(_hud) and is_instance_valid(_hud._contracts_drawer):
		_hud._contracts_drawer.visible = false
	if is_instance_valid(_env_diorama):
		if _env_diorama.has_method("set_active_viewport"):
			_env_diorama.call("set_active_viewport", false)
		# Keep the single most recently visited region warm so re-entering it is near-instant.
		# Switching to a different era automatically frees the previous _era_root & GLB templates.
	ResourceStreamer.on_region_closed()
	hide()

func set_deck_synergy_summary(summary_text: String) -> void:
	if is_instance_valid(_hud):
		_hud.set_deck_synergy_summary(summary_text)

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
	if is_instance_valid(_hud) and is_instance_valid(_env_diorama):
		var st := _env_diorama.call("get_camera_state") as Dictionary
		_hud.set_zoom_percent(int(round(float(st.get("zoom_target", 1.0)) * 100.0)))


func _point_over_hud(gpos: Vector2) -> bool:
	return is_instance_valid(_hud) and _hud.point_over_hud(gpos)


func _is_pointer_blocked_by_overlay() -> bool:
	if not is_visible_in_tree():
		return true
	var vp := get_viewport()
	if vp == null:
		return true
	var hov := vp.gui_get_hovered_control()
	if hov != null and not is_ancestor_of(hov) and hov != self:
		return true
	return false


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or _stages.is_empty():
		return
	if event is InputEventMouseButton or event is InputEventMouseMotion:
		if _is_pointer_blocked_by_overlay():
			_drag_pending = false
			_dragging = false
			_drag_button = 0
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
					if is_instance_valid(_hud) and _hud.is_contextual_encounter_open():
						_hud.hide_contextual_encounter()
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
	WorldResourceManager.shared().preload_encounter(_era_id, st_idx)
	_refresh_pin_states()
	_update_info_card()
	if focus_cam and is_instance_valid(_env_diorama):
		_env_diorama.call("focus_landmark", st_idx, false)
	if is_instance_valid(_hud) and is_instance_valid(_hud._encounter_card):
		UiMotion.pulse_callout(_hud._encounter_card, Color(1.06, 1.03, 0.96, 1.0), 1.02)


func activate_landmark(st_idx: int) -> void:
	if _suppress_next_click:
		_suppress_next_click = false
		return
	if st_idx < 0 or st_idx >= _stages.size():
		return
	var is_min_hud := _era_id in ["pravek_ua", "antika", "rim"]
	var was_open := is_min_hud and _selected_idx == st_idx and is_instance_valid(_hud) and _hud.is_contextual_encounter_open()
	select_stage(st_idx, true)
	if is_min_hud and is_instance_valid(_hud) and not was_open:
		var st: Dictionary = _stages[st_idx]
		var playable := _is_stage_playable(st_idx)
		var is_completed := CampaignEncounterAtlas.is_encounter_completed(_prof, _era_id, st_idx) if (_using_atlas_encounters and not _prof.is_empty()) else (_era_cleared or (st_idx < _unlocked_max_idx))
		var whisper := CampaignNarrativeDirector.get_encounter_whisper(_era_id, String(st.get("id", "")), _lang)
		_hud.show_contextual_encounter(st, playable, is_completed, whisper)
		return
	if _is_stage_playable(st_idx):
		if is_instance_valid(_hud):
			_hud.hide_contextual_encounter()
		_launch_encounter_with_intro(st_idx)


func _launch_encounter_with_intro(st_idx: int) -> void:
	if DisplayServer.get_name() == "headless" or not is_inside_tree():
		if encounter_requested.get_connections().size() > 0:
			encounter_requested.emit(_era_id, st_idx)
		else:
			battle_requested.emit(_era_id, st_idx)
		return
	if not is_instance_valid(_challenger_intro):
		_challenger_intro = PreBattleChallengerIntro.new()
		_challenger_intro.name = "PreBattleChallengerIntro"
		add_child(_challenger_intro)
	if _challenger_intro.is_showing():
		return
	var st: Dictionary = _stages[st_idx] if (st_idx >= 0 and st_idx < _stages.size()) else {}
	var cap_era := _era_id
	var cap_idx := st_idx
	_challenger_intro.show_challenger(cap_era, st, _lang, func() -> void:
		if encounter_requested.get_connections().size() > 0:
			encounter_requested.emit(cap_era, cap_idx)
		else:
			battle_requested.emit(cap_era, cap_idx)
	)


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or _stages.is_empty():
		return
	if _is_pointer_blocked_by_overlay():
		return
	if event.is_action_pressed("ui_right") or event.is_action_pressed("ui_down"):
		if _selected_idx < _stages.size() - 1:
			select_stage(_selected_idx + 1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_left") or event.is_action_pressed("ui_up"):
		if _selected_idx > 0:
			select_stage(_selected_idx - 1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_accept"):
		activate_landmark(_selected_idx)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel"):
		back_to_world_requested.emit()
		get_viewport().set_input_as_handled()

func _is_stage_playable(st_idx: int) -> bool:
	if LialoCatalog.is_dev_unlock_all_campaigns_enabled() and (_era_id in LialoCatalog.ALL_PLAYABLE_ERAS):
		return st_idx >= 0 and st_idx < _stages.size()
	if _using_atlas_encounters and not _prof.is_empty():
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
		btn.name = "RegionPin_%d" % i
		btn.custom_minimum_size = Vector2(80, 66)
		btn.size = Vector2(80, 66)
		btn.pivot_offset = Vector2(40, 33)
		btn.text = ""
		btn.tooltip_text = ""
		var empty_sb := StyleBoxEmpty.new()
		btn.add_theme_stylebox_override("normal", empty_sb)
		btn.add_theme_stylebox_override("hover", empty_sb)
		btn.add_theme_stylebox_override("focus", empty_sb)
		btn.add_theme_stylebox_override("pressed", empty_sb)
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var idx := i
		btn.pressed.connect(func() -> void: activate_landmark(idx))
		btn.mouse_entered.connect(func() -> void:
			if _dragging:
				return
			if _hovered_idx == idx:
				return
			_hovered_idx = idx
			select_stage(idx, false)
			_sync_first_station_reveal_hover()
		)
		btn.mouse_exited.connect(func() -> void:
			if _hovered_idx == idx:
				_hovered_idx = -1
				_refresh_pin_states()
				_sync_first_station_reveal_hover()
		)
		_pins_layer.add_child(btn)
		_pin_buttons.append(btn)

		var disp_fnt := load("res://assets/fonts/LialoDisplay.ttf") as Font if ResourceLoader.exists("res://assets/fonts/LialoDisplay.ttf") else ThemeDB.fallback_font
		var lbl := Label.new()
		var c_name := LialoI18n.tr_field(st, "city_name", "city_name_cs", _lang)
		if c_name == "":
			c_name = LialoI18n.tr_text("Location", "Lokace", _lang)
		if is_boss:
			c_name += LialoI18n.tr_text(" [BOSS]", " [VŮDCE]", _lang)
		lbl.set_meta("raw_city", c_name)
		lbl.text = c_name
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.add_theme_font_override("font", disp_fnt)
		lbl.add_theme_font_size_override("font_size", 13)
		lbl.add_theme_color_override("font_color", LialoTheme.TEXT_IVORY)
		lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.025, 0.032, 0.96))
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
		var is_completed := CampaignEncounterAtlas.is_encounter_completed(_prof, _era_id, i) if (_using_atlas_encounters and not _prof.is_empty()) else (_era_cleared or (i < _unlocked_max_idx))
		var is_unlocked := _is_stage_playable(i)
		var is_optional := bool(st_e.get("is_optional", false))
		var is_active := is_unlocked and (not is_completed) and ((i == _unlocked_max_idx) or is_optional)
		var is_locked := not is_unlocked
		var is_boss := bool(st_e.get("is_boss", i == _stages.size() - 1))
		var is_sel := (i == _selected_idx)
		var is_hov := (i == _hovered_idx)

		diorama_states.append({"completed": is_completed, "unlocked": is_unlocked, "optional": is_optional, "boss": is_boss})

		var empty_sb := StyleBoxEmpty.new()
		btn.text = ""
		btn.tooltip_text = ""
		btn.add_theme_stylebox_override("normal", empty_sb)
		btn.add_theme_stylebox_override("hover", empty_sb)
		btn.add_theme_stylebox_override("focus", empty_sb)
		btn.add_theme_stylebox_override("pressed", empty_sb)
		var raw_c := str(lbl.get_meta("raw_city", lbl.text))

		# Keep circular rings disabled so landmark itself communicates selection/hover cleanly
		ring.visible = false

		# Keep landmarks clean: show full name banner ONLY when hovered/selected;
		# thematic era-specific symbolic medallions render directly in _RegionalTrailCanvas (no numbered black boxes!)
		var show_full := is_hov or is_sel
		lbl.visible = show_full
		if is_locked:
			lbl.text = " %s [%s] " % [raw_c, LialoI18n.tr_text("Locked", "Zamčeno", _lang)]
			lbl.add_theme_font_size_override("font_size", 12)
			lbl.add_theme_color_override("font_color", LialoTheme.TEXT_SLATE_MUTED)
			var lock_sb := _make_panel_style(Color(LialoTheme.BG_SLATE_DEEP.r, LialoTheme.BG_SLATE_DEEP.g, LialoTheme.BG_SLATE_DEEP.b, 0.90), LialoTheme.BORDER_PEWTER, 1, LialoTheme.RADIUS_BUTTON)
			lock_sb.set_content_margin_all(4)
			lbl.add_theme_stylebox_override("normal", lock_sb)
		else:
			var tag := LialoI18n.tr_text("OPT", "VOL", _lang) + " • " if is_optional else ""
			var done_tag := LialoI18n.tr_text(" [DONE]", " [HOTOVO]", _lang) if is_completed else ""
			lbl.text = " %s%s%s " % [tag, raw_c, done_tag]
			lbl.add_theme_font_size_override("font_size", 13)
			lbl.add_theme_color_override("font_color", LialoTheme.SUIT_LEAF.lightened(0.22) if is_completed else LialoTheme.TEXT_IVORY)
			var pill_border := LialoTheme.SUIT_BELL if is_active else (LialoTheme.SUIT_LEAF if is_optional or is_completed else LialoTheme.BORDER_SILVER)
			var pill_sb := _make_panel_style(
				Color(LialoTheme.BG_SLATE.r, LialoTheme.BG_SLATE.g, LialoTheme.BG_SLATE.b, 0.94),
				pill_border,
				1,
				LialoTheme.RADIUS_BUTTON
			)
			pill_sb.set_content_margin_all(4)
			lbl.add_theme_stylebox_override("normal", pill_sb)
		lbl.modulate = Color.WHITE

	if is_instance_valid(_env_diorama):
		_env_diorama.call("update_landmark_visuals", _hovered_idx, _selected_idx, diorama_states)

func _layout_pins() -> void:
	var sz := size
	if sz.x < 10.0 or sz.y < 10.0:
		return
	var pts: Array[Vector2] = []
	var vis_flags: Array[bool] = []
	var use_3d_proj := is_instance_valid(_env_diorama) and DisplayServer.get_name() != "headless"
	var zoom_scale := 1.0
	if is_instance_valid(_env_diorama) and _env_diorama.has_method("get_camera_state"):
		var cam_st := _env_diorama.call("get_camera_state") as Dictionary
		var cur_zoom := float(cam_st.get("zoom", 1.0))
		var def_zoom := maxf(0.01, float(cam_st.get("default_zoom", 1.0)))
		zoom_scale = cur_zoom / def_zoom
	var btn_sz := Vector2(
		clampf(80.0 * zoom_scale, 48.0, 116.0),
		clampf(66.0 * zoom_scale, 42.0, 94.0)
	)
	for i in range(_stages.size()):
		var st: Dictionary = _stages[i]
		var uv: Vector2 = st.get("map_uv", Vector2(0.5, 0.5))
		var pos := Vector2(uv.x * sz.x, uv.y * sz.y)
		var proj_vis := true
		if use_3d_proj:
			if _env_diorama.has_method("get_landmark_projection"):
				var proj: Dictionary = _env_diorama.call("get_landmark_projection", i) as Dictionary
				proj_vis = bool(proj.get("visible", false))
				pos = proj.get("pos", Vector2(-99999.0, -99999.0)) as Vector2
			else:
				var d_pos: Variant = _env_diorama.call("get_landmark_screen_pos", i)
				if d_pos is Vector2 and (d_pos as Vector2).x > -100.0:
					pos = (d_pos as Vector2)
					proj_vis = true
				else:
					proj_vis = false
		var on_screen := proj_vis and pos.x >= -24.0 and pos.x <= sz.x + 24.0 and pos.y >= -24.0 and pos.y <= sz.y + 24.0
		pts.append(pos)
		vis_flags.append(on_screen)
		if i < _pin_buttons.size():
			var show_lbl := (i == _hovered_idx or i == _selected_idx)
			_pin_buttons[i].visible = on_screen
			_pin_labels[i].visible = on_screen and show_lbl
			if not on_screen:
				_pin_rings[i].visible = false
				if i == 0 and is_instance_valid(_first_station_reveal_lbl) and _first_station_reveal_lbl.visible:
					_reset_first_station_reveal()
				continue
			var pin_btn := _pin_buttons[i]
			pin_btn.custom_minimum_size = btn_sz
			pin_btn.size = btn_sz
			pin_btn.pivot_offset = btn_sz * 0.5
			pin_btn.position = pos - btn_sz * 0.5
			_pin_rings[i].custom_minimum_size = btn_sz
			_pin_rings[i].size = btn_sz
			_pin_rings[i].pivot_offset = btn_sz * 0.5
			_pin_rings[i].position = pos - btn_sz * 0.5
			var lw := 204.0
			var lx := pos.x - lw * 0.5
			var ly := pos.y + clampf(32.0 * zoom_scale, 22.0, 48.0)
			_pin_labels[i].custom_minimum_size = Vector2(lw, 28.0)
			_pin_labels[i].size = Vector2(lw, 28.0)
			_pin_labels[i].position = Vector2(lx, ly)
			if i == 0 and is_instance_valid(_first_station_reveal_lbl):
				if _era_id == "pravek_ua":
					var rev_sz := _first_station_reveal_lbl.size
					var rx := clampf(pos.x - rev_sz.x * 0.5, 16.0, maxf(16.0, sz.x - rev_sz.x - 16.0))
					var ry := maxf(72.0, pos.y - clampf(38.0 * zoom_scale, 28.0, 56.0) - rev_sz.y - 8.0)
					_first_station_reveal_lbl.position = Vector2(rx, ry)
				elif _first_station_reveal_lbl.visible:
					_reset_first_station_reveal()

	var route_polylines: Array = []
	if use_3d_proj and _env_diorama.has_method("get_route_screen_polylines"):
		var raw_poly: Variant = _env_diorama.call("get_route_screen_polylines")
		if raw_poly is Array:
			route_polylines = raw_poly as Array

	if is_instance_valid(_trail_canvas):
		_trail_canvas.configure(pts, _stages, _prof, _era_id, _unlocked_max_idx, _era_cleared, Vector2.ZERO, route_polylines, vis_flags, _lang)

func _get_first_station_reveal_text() -> String:
	if _stages.is_empty():
		return ""
	var st0: Dictionary = _stages[0]
	var c_name := LialoI18n.tr_field(st0, "city_name", "city_name_cs", _lang)
	if c_name.is_empty():
		c_name = LialoI18n.tr_text("Mammoth Steppe", "Mamutí step", _lang)
	return c_name


func _lock_first_station_reveal_size(full_text: String) -> void:
	if not is_instance_valid(_first_station_reveal_lbl):
		return
	var fnt := _first_station_reveal_lbl.get_theme_font("font")
	var fsize := _first_station_reveal_lbl.get_theme_font_size("font_size")
	var text_w := fnt.get_string_size(full_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x if fnt != null else float(full_text.length() * 9)
	var locked_w := maxf(180.0, ceilf(text_w + 28.0))
	var locked_h := 34.0
	_first_station_reveal_lbl.custom_minimum_size = Vector2(locked_w, locked_h)
	_first_station_reveal_lbl.size = Vector2(locked_w, locked_h)


func _reset_first_station_reveal() -> void:
	_prev_tw_idx = -1
	if not is_instance_valid(_first_station_reveal_lbl):
		return
	UiMotion.kill_tween(_first_station_reveal_lbl, "reveal")
	_first_station_reveal_lbl.visible = false
	_first_station_reveal_lbl.visible_characters = -1
	_first_station_reveal_lbl.modulate = Color(1.0, 1.0, 1.0, 0.0)


func _sync_first_station_reveal_hover() -> void:
	if not is_instance_valid(_first_station_reveal_lbl):
		return
	var target_tw_idx := 0 if (_era_id == "pravek_ua" and _hovered_idx == 0 and not _stages.is_empty()) else -1
	if target_tw_idx == _prev_tw_idx:
		return
	_prev_tw_idx = target_tw_idx
	UiMotion.kill_tween(_first_station_reveal_lbl, "reveal")
	if target_tw_idx == 0:
		var full_txt := _get_first_station_reveal_text()
		if full_txt.is_empty():
			_first_station_reveal_lbl.visible = false
			return
		_first_station_reveal_lbl.text = full_txt
		_lock_first_station_reveal_size(full_txt)
		_layout_pins()
		_first_station_reveal_lbl.visible = true
		if UiMotion.is_reduced_motion():
			_first_station_reveal_lbl.visible_characters = -1
			_first_station_reveal_lbl.modulate = Color.WHITE
			return
		var total_chars := full_txt.length()
		var dur := maxf(0.18, float(total_chars) * 0.030)
		_first_station_reveal_lbl.visible_characters = 0
		_first_station_reveal_lbl.modulate = Color(1.0, 1.0, 1.0, 0.0)
		var tw := UiMotion.replace_tween(_first_station_reveal_lbl, "reveal").set_parallel(true)
		tw.tween_property(_first_station_reveal_lbl, "modulate:a", 1.0, UiMotion.DUR_MICRO)
		tw.tween_property(_first_station_reveal_lbl, "visible_characters", total_chars, dur).set_trans(Tween.TRANS_LINEAR)
	else:
		if not _first_station_reveal_lbl.visible:
			return
		if UiMotion.is_reduced_motion():
			_first_station_reveal_lbl.visible = false
			_first_station_reveal_lbl.visible_characters = -1
			_first_station_reveal_lbl.modulate = Color(1.0, 1.0, 1.0, 0.0)
			return
		var tw_out := UiMotion.replace_tween(_first_station_reveal_lbl, "reveal")
		tw_out.tween_property(_first_station_reveal_lbl, "modulate:a", 0.0, UiMotion.DUR_MICRO + 0.03).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw_out.tween_callback(func() -> void:
			if is_instance_valid(_first_station_reveal_lbl) and _prev_tw_idx == -1:
				_first_station_reveal_lbl.visible = false
				_first_station_reveal_lbl.visible_characters = -1
		)


func _update_info_card() -> void:
	if _selected_idx < 0 or _selected_idx >= _stages.size():
		return
	if not is_instance_valid(_hud):
		return
	var st: Dictionary = _stages[_selected_idx]
	var playable := _is_stage_playable(_selected_idx)
	var is_completed := CampaignEncounterAtlas.is_encounter_completed(_prof, _era_id, _selected_idx) if (_using_atlas_encounters and not _prof.is_empty()) else (_era_cleared or (_selected_idx < _unlocked_max_idx))
	var whisper := CampaignNarrativeDirector.get_encounter_whisper(_era_id, String(st.get("id", "")), _lang)
	_hud.update_encounter_card(st, playable, is_completed, whisper)

func _process(delta: float) -> void:
	if not visible:
		return
	var reduced := UiMotion.is_reduced_motion()
	if not reduced:
		_pulse_time += delta
	if is_instance_valid(_env_diorama) and _env_diorama.has_method("sync_camera_now"):
		_env_diorama.call("sync_camera_now", delta)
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
	var _vis_flags: Array[bool] = []
	var _polylines: Array = []
	var _stages_ref: Array = []
	var _prof_ref: Dictionary = {}
	var _era_ref: String = ""
	var _unlocked_max: int = 0
	var _era_cleared: bool = false
	var _offset: Vector2 = Vector2.ZERO
	var _pulse: float = 0.0
	var _lang: String = "en"

	func configure(pts: Array[Vector2], stages: Array, prof: Dictionary, era_id: String, unlocked_max: int, era_cleared: bool, offset: Vector2, polylines: Array = [], vis_flags: Array[bool] = [], lang: String = "en") -> void:
		_pts = pts
		_vis_flags = vis_flags
		_polylines = polylines
		_stages_ref = stages
		_prof_ref = prof
		_era_ref = era_id
		_unlocked_max = unlocked_max
		_era_cleared = era_cleared
		_offset = offset
		_lang = lang if not lang.is_empty() else "en"
		queue_redraw()

	func set_pulse(t: float) -> void:
		_pulse = t
		queue_redraw()

	func _draw_dashed_segment(a: Vector2, b: Vector2, col: Color, width: float, seg_unlocked: bool, step: float, dash: float, phase: float) -> void:
		var dist := a.distance_to(b)
		if dist < 1.0:
			return
		var dir := (b - a).normalized()
		var d := phase
		while d < dist:
			var p0 := a + dir * d
			var p1 := a + dir * minf(d + dash, dist)
			draw_line(p0, p1, Color(0.06, 0.04, 0.02, 0.58 if seg_unlocked else 0.28), width + 2.0, true)
			draw_line(p0, p1, col, width, true)
			d += step

	func _draw_era_frame(c: Vector2, r: float, fill_col: Color, rim_col: Color, era_id: String, rim_w: float) -> void:
		draw_circle(c + Vector2(1.5, 3.0), r + 2.0, Color(0.03, 0.02, 0.01, 0.50))
		match era_id:
			"pravek_ua":
				# Carved irregular bone/stone talisman polygon
				var pts := PackedVector2Array()
				for k in range(7):
					var a := float(k) * TAU / 7.0 - PI * 0.5
					var rr := r * (1.06 if k % 2 == 0 else 0.94)
					pts.append(c + Vector2.from_angle(a) * rr)
				draw_colored_polygon(pts, fill_col)
				pts.append(pts[0])
				draw_polyline(pts, rim_col, rim_w, true)
			"antika":
				# Egyptian stepped diamond-cartouche seal
				var pts := PackedVector2Array([
					c + Vector2(0, -r * 1.15), c + Vector2(r * 0.96, -r * 0.36),
					c + Vector2(r * 0.96, r * 0.36), c + Vector2(0, r * 1.15),
					c + Vector2(-r * 0.96, r * 0.36), c + Vector2(-r * 0.96, -r * 0.36),
				])
				draw_colored_polygon(pts, fill_col)
				pts.append(pts[0])
				draw_polyline(pts, rim_col, rim_w, true)
			"stredovek":
				# Gothic heraldic heater shield
				var pts := PackedVector2Array([
					c + Vector2(-r * 0.88, -r * 0.88), c + Vector2(r * 0.88, -r * 0.88),
					c + Vector2(r * 0.86, r * 0.16), c + Vector2(0, r * 1.12),
					c + Vector2(-r * 0.86, r * 0.16),
				])
				draw_colored_polygon(pts, fill_col)
				pts.append(pts[0])
				draw_polyline(pts, rim_col, rim_w, true)
			"prohibicia":
				# Art Deco octagonal medallion
				var pts := PackedVector2Array()
				for k in range(8):
					var a := float(k) * TAU / 8.0 + PI / 8.0
					pts.append(c + Vector2.from_angle(a) * (r * 1.05))
				draw_colored_polygon(pts, fill_col)
				pts.append(pts[0])
				draw_polyline(pts, rim_col, rim_w, true)
			_:
				# Imperial Rome / Age of Piracy engraved bronze seal
				draw_circle(c, r, fill_col)
				draw_arc(c, r, 0.0, TAU, 28, rim_col, rim_w, true)
				draw_arc(c, r - 3.5, 0.0, TAU, 24, Color(rim_col.r, rim_col.g, rim_col.b, 0.45), 1.0, true)

	func _draw_symbolic_glyph(c: Vector2, s: float, col: Color, era_id: String, idx: int, is_boss: bool, is_completed: bool, is_locked: bool) -> void:
		if is_completed:
			# Crisp engraved checkmark crest
			draw_line(c + Vector2(-s * 0.55, s * 0.04), c + Vector2(-s * 0.12, s * 0.48), col, 2.4, true)
			draw_line(c + Vector2(-s * 0.12, s * 0.48), c + Vector2(s * 0.60, -s * 0.44), col, 2.4, true)
			return
		if is_locked:
			# Compact padlock icon
			draw_arc(c + Vector2(0, -s * 0.22), s * 0.30, PI, TAU, 10, col, 1.8, true)
			draw_rect(Rect2(c + Vector2(-s * 0.38, -s * 0.20), Vector2(s * 0.76, s * 0.64)), col, true)
			return
		if is_boss:
			# Three-peak sovereign crown sigil
			var cr := PackedVector2Array([
				c + Vector2(-s * 0.65, s * 0.42), c + Vector2(-s * 0.72, -s * 0.32),
				c + Vector2(-s * 0.28, s * 0.02), c + Vector2(0, -s * 0.58),
				c + Vector2(s * 0.28, s * 0.02), c + Vector2(s * 0.72, -s * 0.32),
				c + Vector2(s * 0.65, s * 0.42),
			])
			draw_colored_polygon(cr, col)
			return
		# Era-specific rotating symbolic motifs (zero digits!)
		var variant := idx % 4
		match era_id:
			"pravek_ua":
				if variant == 0: # Spearhead
					draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s * 0.68), c + Vector2(s * 0.40, s * 0.18), c + Vector2(0, s * 0.54), c + Vector2(-s * 0.40, s * 0.18)]), col)
				elif variant == 1: # Curved mammoth tusk arc
					draw_arc(c + Vector2(0, s * 0.10), s * 0.58, PI * 0.12, PI * 0.92, 12, col, 2.4, true)
				elif variant == 2: # Hearth diamond + ember dot
					draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s * 0.60), c + Vector2(s * 0.52, 0), c + Vector2(0, s * 0.60), c + Vector2(-s * 0.52, 0)]), col)
				else: # Tribal bone chevron
					draw_line(c + Vector2(-s * 0.50, s * 0.28), c + Vector2(0, -s * 0.42), col, 2.4, true)
					draw_line(c + Vector2(0, -s * 0.42), c + Vector2(s * 0.50, s * 0.28), col, 2.4, true)
			"antika":
				if variant == 0: # Pyramid
					draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s * 0.60), c + Vector2(s * 0.62, s * 0.48), c + Vector2(-s * 0.62, s * 0.48)]), col)
				elif variant == 1: # Ankh
					draw_arc(c + Vector2(0, -s * 0.30), s * 0.26, 0.0, TAU, 12, col, 2.0, true)
					draw_line(c + Vector2(0, -s * 0.04), c + Vector2(0, s * 0.60), col, 2.2, true)
					draw_line(c + Vector2(-s * 0.38, s * 0.16), c + Vector2(s * 0.38, s * 0.16), col, 2.2, true)
				elif variant == 2: # Solar disc
					draw_circle(c, s * 0.34, col)
					for tk in range(8):
						var a := float(tk) * TAU / 8.0
						draw_line(c + Vector2.from_angle(a) * (s * 0.44), c + Vector2.from_angle(a) * (s * 0.66), col, 1.5, true)
				else: # Eye diamond
					draw_arc(c, s * 0.52, PI * 0.18, PI * 0.82, 10, col, 1.8, true)
					draw_arc(c, s * 0.52, PI * 1.18, PI * 1.82, 10, col, 1.8, true)
					draw_circle(c, s * 0.18, col)
			"rim":
				if variant == 0: # Aqueduct arch
					draw_arc(c + Vector2(0, s * 0.12), s * 0.44, PI, TAU, 12, col, 2.2, true)
					draw_line(c + Vector2(-s * 0.44, s * 0.12), c + Vector2(-s * 0.44, s * 0.54), col, 2.2, true)
					draw_line(c + Vector2(s * 0.44, s * 0.12), c + Vector2(s * 0.44, s * 0.54), col, 2.2, true)
				elif variant == 1: # Gladius cross
					draw_line(c + Vector2(0, -s * 0.62), c + Vector2(0, s * 0.58), col, 2.4, true)
					draw_line(c + Vector2(-s * 0.36, s * 0.24), c + Vector2(s * 0.36, s * 0.24), col, 2.2, true)
				elif variant == 2: # Laurel V
					draw_arc(c + Vector2(0, -s * 0.06), s * 0.50, 0.2, PI - 0.2, 12, col, 2.2, true)
				else: # Imperial chevron
					draw_line(c + Vector2(-s * 0.50, -s * 0.22), c + Vector2(0, s * 0.42), col, 2.4, true)
					draw_line(c + Vector2(0, s * 0.42), c + Vector2(s * 0.50, -s * 0.22), col, 2.4, true)
			"stredovek":
				# Cross / sword / diamond crest
				draw_line(c + Vector2(0, -s * 0.56), c + Vector2(0, s * 0.56), col, 2.2, true)
				draw_line(c + Vector2(-s * 0.46, -s * 0.10), c + Vector2(s * 0.46, -s * 0.10), col, 2.2, true)
			"objavy":
				# Compass 4-point star
				draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s * 0.64), c + Vector2(s * 0.18, -s * 0.18), c + Vector2(s * 0.64, 0), c + Vector2(s * 0.18, s * 0.18), c + Vector2(0, s * 0.64), c + Vector2(-s * 0.18, s * 0.18), c + Vector2(-s * 0.64, 0), c + Vector2(-s * 0.18, -s * 0.18)]), col)
			_:
				# Art Deco double diamond
				draw_polyline(PackedVector2Array([c + Vector2(0, -s * 0.58), c + Vector2(s * 0.52, 0), c + Vector2(0, s * 0.58), c + Vector2(-s * 0.52, 0), c + Vector2(0, -s * 0.58)]), col, 2.0, true)
				draw_circle(c, s * 0.16, col)

	func _draw() -> void:
		if _pts.is_empty():
			return
		# 1. On the 3D demo worlds (Prehistory, Egypt, Rome), the physical grounded road mesh
		#    & bridge communicate progression — NEVER draw floating animated dashed overlays over them!
		var use_floating_dashes := not (_era_ref in ["pravek_ua", "antika", "rim"])
		if use_floating_dashes:
			for i in range(_pts.size() - 1):
				var v0 := _vis_flags.is_empty() or (i < _vis_flags.size() and bool(_vis_flags[i]))
				var v1 := _vis_flags.is_empty() or (i + 1 < _vis_flags.size() and bool(_vis_flags[i + 1]))
				if not (v0 and v1):
					continue
				var p0 := _pts[i]
				var p1 := _pts[i + 1]
				var seg_unlocked := _era_cleared or ((i + 1) <= _unlocked_max)
				var line_col := Color(LialoTheme.SUIT_BELL.r, LialoTheme.SUIT_BELL.g, LialoTheme.SUIT_BELL.b, 0.78) if seg_unlocked else Color(LialoTheme.BORDER_PEWTER.r, LialoTheme.BORDER_PEWTER.g, LialoTheme.BORDER_PEWTER.b, 0.45)
				_draw_dashed_segment(p0, p1, line_col, 2.4 if seg_unlocked else 1.5, seg_unlocked, 14.0, 7.0, 0.0)

		# 2. Era-specific symbolic engraved medallions (zero ordinary black numbered rectangles!)
		for i in range(_pts.size()):
			if not _vis_flags.is_empty() and i < _vis_flags.size() and not bool(_vis_flags[i]):
				continue
			var c := _pts[i]
			var st_e: Dictionary = (_stages_ref[i] as Dictionary) if i < _stages_ref.size() and _stages_ref[i] is Dictionary else {}
			var use_atlas_trail := not CampaignEncounterAtlas.get_era_encounters(_era_ref).is_empty()
			var is_completed := CampaignEncounterAtlas.is_encounter_completed(_prof_ref, _era_ref, i) if (use_atlas_trail and not _prof_ref.is_empty()) else (_era_cleared or (i < _unlocked_max))
			var is_optional := bool(st_e.get("is_optional", false))
			var dev_open := LialoCatalog.is_dev_unlock_all_campaigns_enabled() and (_era_ref in LialoCatalog.ALL_PLAYABLE_ERAS)
			var is_unlocked := dev_open or is_completed or _era_cleared or (i <= _unlocked_max) or is_optional
			var is_active := is_unlocked and (not is_completed) and ((i == _unlocked_max) or is_optional)
			var is_boss := bool(st_e.get("is_boss", i == _pts.size() - 1))

			var rad := 20.0 if is_boss else (17.0 if is_active else 14.5)
			if is_active:
				var pulse_r := rad + 5.0 + sin(_pulse * 3.8 + float(i)) * 2.5
				var pcol := Color(LialoTheme.SUIT_LEAF.r, LialoTheme.SUIT_LEAF.g, LialoTheme.SUIT_LEAF.b, 0.65) if is_optional else Color(LialoTheme.SUIT_BELL.r, LialoTheme.SUIT_BELL.g, LialoTheme.SUIT_BELL.b, 0.68)
				draw_arc(c, pulse_r, 0.0, TAU, 28, pcol, 2.0, true)

			var fill_col := LialoTheme.BG_SLATE
			var rim_col := LialoTheme.BORDER_PEWTER
			var glyph_col := LialoTheme.TEXT_SLATE_MUTED
			if is_completed:
				fill_col = LialoTheme.BG_SLATE_ELEV
				rim_col = LialoTheme.SUIT_LEAF
				glyph_col = LialoTheme.SUIT_LEAF.lightened(0.28)
			elif is_optional and is_unlocked:
				fill_col = LialoTheme.BG_SLATE_ELEV
				rim_col = LialoTheme.BORDER_SILVER
				glyph_col = LialoTheme.TEXT_IVORY
			elif is_boss and is_unlocked:
				fill_col = LialoTheme.BG_CTA_CRIMSON.darkened(0.32)
				rim_col = LialoTheme.SUIT_HEART.lightened(0.12)
				glyph_col = LialoTheme.TEXT_IVORY
			elif is_active:
				fill_col = LialoTheme.BG_SLATE_ELEV
				rim_col = LialoTheme.SUIT_BELL
				glyph_col = LialoTheme.TEXT_IVORY
			elif not is_unlocked:
				fill_col = LialoTheme.BG_SLATE_DEEP
				rim_col = LialoTheme.BORDER_DISABLED
				glyph_col = LialoTheme.TEXT_DISABLED

			_draw_era_frame(c, rad, fill_col, rim_col, _era_ref, 2.5 if (is_boss or is_active) else 1.8)
			_draw_symbolic_glyph(c, rad * 0.62, glyph_col, _era_ref, i, is_boss, is_completed, not is_unlocked)
