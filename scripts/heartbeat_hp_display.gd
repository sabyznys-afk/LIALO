class_name HeartbeatHpDisplay
extends Control

## High-Detail 2D Illuminated Medieval Heartbeat HP HUD Widget for LIALO.
## Renders a 10x more detailed 2D engraved crimson/boss heart emblem animated via
## heart_2d_living.gdshader (lub-dub expansion, sweeping specular glaze, glowing fracture veins),
## delicate floating vitality motes, gilded filigree framing, and crisp HP/Shield plaques.

signal heartbeat_pulsed(bpm: float, hp_ratio: float, is_boss: bool)
signal hp_depleted(is_rival: bool, is_boss: bool)

const HEART_2D_SHADER := preload("res://shaders/heart_2d_living.gdshader")
const KNIGHT_SHIELD_SHADER := preload("res://shaders/knight_shield_3part.gdshader")
const LialoIcons := preload("res://scripts/ui/lialo_icons.gd")
const LialoTheme := preload("res://scripts/ui/lialo_theme.gd")
const SuitIdentityRegistry := preload("res://scripts/core/suit_identity_registry.gd")
const PATH_HEART_PLAYER_PNG := "res://assets/ui/heart_2d_player.png"
const PATH_HEART_BOSS_PNG := "res://assets/ui/heart_2d_boss.png"
const PATH_HEART_CRACKS_PNG := "res://assets/ui/heart_2d_cracks.png"
const PATH_KNIGHT_SHIELD_PNG := "res://assets/ui/knight_shield_3part_2d.png"
const PATH_PILL_3D_PNG := "res://assets/ui/blender/ui_status_pill_3d.png"

const SIZE_STANDARD := Vector2(96.0, 96.0)
const SIZE_PLAYER := Vector2(138.0, 186.0)
const SIZE_BOSS := Vector2(118.0, 118.0)

var _disp_font: Font
var _is_rival: bool = false
var _is_boss: bool = false
var _boss_accent_col: Color = Color(1.0, 0.72, 0.24)

var _cur_hp: int = 10
var _max_hp: int = 10
var _shields: int = 0
var _shield_charge: int = 0
var _status_tag: String = ""
var _has_initialized_hp: bool = false

var _current_bpm: float = 63.0
var _target_speed_scale: float = 1.05
var _crack_emit_energy: float = 0.16

# 2D Illuminated Emblem Hierarchy
var _heart_tex_player: Texture2D
var _heart_tex_rival: Texture2D
var _heart_tex_boss: Texture2D
var _crack_tex: Texture2D
var _shield_tex_3part: Texture2D
var _pill_tex_3d: Texture2D
var _heart_rect: TextureRect
var _heart_mat: ShaderMaterial

# 2D Diegetic Overlay (Crown Plaque + Lower Crest HP Readout + Foreground Knight Aegis + Hit Flash)
var _crown_plaque: PanelContainer
var _crown_lbl: Label
var _hp_plaque: PanelContainer
var _hp_lbl: Label
var _shield_box: HBoxContainer
var _shield_lbl: Label
var _flash_overlay: ColorRect
var _aegis_overlay: Control
var _shield_rect: TextureRect
var _shield_mat: ShaderMaterial
var _aegis_fg: Control

# Runtime animation / pulse / mote particle state
var _time_acc: float = 0.0
var _beat_phase: float = 0.0
var _shake_intensity: float = 0.0
var _damage_flash: float = 0.0
var _heal_swell: float = 0.0
var _shield_pulse: float = 0.0
var _pulse_thump: float = 0.0
var _motes: Array[Dictionary] = []
var _docked_to_chalice: bool = false

# Signature periodic HUD micro-animations (shield gleam sweep + heart crown twinkle)
var _sig_shield_cd: float = 2.4
var _sig_shield_sheen_t: float = -1.0
var _sig_heart_cd: float = 3.5
var _sig_heart_glint_t: float = -1.0

var _badge_sb_free: StyleBoxFlat
var _badge_sb_docked: StyleBoxFlat


func _ensure_badge_styleboxes() -> void:
	if _badge_sb_free != null and _badge_sb_docked != null:
		return
	_badge_sb_free = LialoTheme.make_panel_style(Color(0.105, 0.075, 0.050, 0.94), LialoTheme.BORDER_GOLD, 2, 12, 8, 4)

	_badge_sb_docked = _badge_sb_free.duplicate() as StyleBoxFlat
	_badge_sb_docked.border_width_top = 0
	_badge_sb_docked.corner_radius_top_left = 0
	_badge_sb_docked.corner_radius_top_right = 0
	_badge_sb_docked.corner_radius_bottom_left = 12
	_badge_sb_docked.corner_radius_bottom_right = 12

	_badge_sb_docked = _badge_sb_free.duplicate() as StyleBoxFlat
	_badge_sb_docked.border_width_top = 0
	_badge_sb_docked.corner_radius_top_left = 0
	_badge_sb_docked.corner_radius_top_right = 0
	_badge_sb_docked.corner_radius_bottom_left = 12
	_badge_sb_docked.corner_radius_bottom_right = 12


func set_docked_to_chalice(docked: bool) -> void:
	_docked_to_chalice = docked
	queue_redraw()


func trigger_signature_sheen_preview() -> void:
	_sig_shield_sheen_t = 0.48
	_sig_heart_glint_t = 0.45
	queue_redraw()
	if is_instance_valid(_aegis_overlay):
		_aegis_overlay.queue_redraw()
	if is_instance_valid(_aegis_fg):
		_aegis_fg.queue_redraw()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _heart_rect == null:
		setup(_disp_font, _is_rival, _is_boss)


func setup(display_font: Font, is_rival: bool = false, is_boss: bool = false) -> void:
	_disp_font = display_font if display_font != null else ThemeDB.fallback_font
	_is_rival = is_rival
	_is_boss = is_boss

	_load_2d_textures()
	if _heart_rect == null:
		_build_2d_heart_visuals()
		_build_2d_overlay()

	_apply_frame_metrics()
	_sync_heart_texture_and_shader()
	_recompute_heartbeat_state()
	_refresh_labels()
	queue_redraw()
	if is_instance_valid(_aegis_overlay):
		_aegis_overlay.queue_redraw()


func set_boss_mode(is_boss: bool, accent_col: Color = Color(1.0, 0.72, 0.24)) -> void:
	_is_boss = is_boss
	_boss_accent_col = accent_col
	if _heart_rect == null:
		setup(_disp_font, _is_rival, _is_boss)
		return
	_apply_frame_metrics()
	_sync_heart_texture_and_shader()
	_recompute_heartbeat_state()
	_refresh_labels()
	queue_redraw()
	if is_instance_valid(_aegis_overlay):
		_aegis_overlay.queue_redraw()


func set_hp(cur_hp: int, max_hp: int, animate_change: bool = true) -> void:
	var clean_max := maxi(1, max_hp)
	var clean_cur := clampi(cur_hp, 0, clean_max)
	var prev_hp := _cur_hp
	var was_init := _has_initialized_hp

	_cur_hp = clean_cur
	_max_hp = clean_max
	_has_initialized_hp = true

	if _heart_rect == null:
		setup(_disp_font, _is_rival, _is_boss)

	_recompute_heartbeat_state()
	_refresh_labels()

	if animate_change and was_init:
		if clean_cur < prev_hp:
			trigger_damage_pulse(prev_hp - clean_cur)
		elif clean_cur > prev_hp:
			trigger_heal_pulse(clean_cur - prev_hp)

	if clean_cur == 0 and prev_hp > 0 and was_init:
		emit_signal("hp_depleted", _is_rival, _is_boss)
	queue_redraw()
	if is_instance_valid(_aegis_overlay):
		_aegis_overlay.queue_redraw()


func set_shields(shield_count: int) -> void:
	_shields = maxi(0, shield_count)
	_refresh_labels()
	queue_redraw()
	if is_instance_valid(_aegis_overlay):
		_aegis_overlay.queue_redraw()


func set_shield_charge(charge: int) -> void:
	_shield_charge = clampi(charge, 0, 2)
	_refresh_labels()
	queue_redraw()
	if is_instance_valid(_aegis_overlay):
		_aegis_overlay.queue_redraw()


func get_shield_charge() -> int:
	return _shield_charge


func trigger_shield_charge_pulse(new_charge: int, forged_full: bool = false) -> void:
	_shield_charge = clampi(new_charge, 0, 2)
	_shield_pulse = 1.0 if forged_full else 0.72
	_spawn_burst_motes(10 if forged_full else 5, Color(0.45, 0.94, 1.0) if not forged_full else Color(1.0, 0.88, 0.36))
	_refresh_labels()
	queue_redraw()
	if is_instance_valid(_aegis_overlay):
		_aegis_overlay.queue_redraw()


func set_status_tag(status_text: String) -> void:
	_status_tag = status_text.strip_edges()
	_refresh_labels()


func set_hp_with_status(cur_hp: int, max_hp: int, shields: int = 0, status_text: String = "", animate_change: bool = true, shield_charge: int = -1) -> void:
	_shields = maxi(0, shields)
	if shield_charge >= 0:
		_shield_charge = clampi(shield_charge, 0, 2)
	_status_tag = status_text.strip_edges()
	set_hp(cur_hp, max_hp, animate_change)


func trigger_damage_pulse(dmg: int = 1) -> void:
	if _heart_rect == null:
		setup(_disp_font, _is_rival, _is_boss)
	var strength := clampf(0.65 + float(maxi(1, dmg)) * 0.22, 0.65, 1.55)
	_shake_intensity = maxf(_shake_intensity, 6.5 * strength)
	_damage_flash = maxf(_damage_flash, minf(1.0, 0.85 * strength))
	_spawn_burst_motes(8, Color(1.0, 0.24, 0.18))
	_sync_shader_uniforms()
	queue_redraw()


func trigger_heal_pulse(amt: int = 1) -> void:
	if _heart_rect == null:
		setup(_disp_font, _is_rival, _is_boss)
	var strength := clampf(0.60 + float(maxi(1, amt)) * 0.20, 0.60, 1.45)
	_heal_swell = maxf(_heal_swell, minf(1.0, 0.88 * strength))
	_spawn_burst_motes(8, Color(1.0, 0.84, 0.36))
	_sync_shader_uniforms()
	queue_redraw()


func get_current_bpm() -> float:
	return _current_bpm


func get_speed_scale() -> float:
	return _target_speed_scale


func get_hp_ratio() -> float:
	return clampf(float(_cur_hp) / float(maxi(1, _max_hp)), 0.0, 1.0)


func get_crack_emission_energy() -> float:
	return _crack_emit_energy


func is_boss_mode() -> bool:
	return _is_boss


func get_hp_text() -> String:
	return _hp_lbl.text if is_instance_valid(_hp_lbl) else "%d / %d" % [_cur_hp, _max_hp]


func get_heart_instance() -> Node3D:
	return null


func get_animation_player() -> AnimationPlayer:
	return null


func get_heart_texture_rect() -> TextureRect:
	return _heart_rect


# =============================================================================
# 2D ILLUMINATED SPRITE LOADING & SHADER CONSTRUCTION
# =============================================================================
func _load_png_tex(res_path: String) -> Texture2D:
	if ResourceLoader.exists(res_path):
		var res := ResourceLoader.load(res_path)
		if res is Texture2D:
			return res as Texture2D
	var abs_p := ProjectSettings.globalize_path(res_path)
	if FileAccess.file_exists(abs_p):
		var img := Image.load_from_file(abs_p)
		if img != null and not img.is_empty():
			return ImageTexture.create_from_image(img)
	return null


func _load_2d_textures() -> void:
	if _heart_tex_player == null:
		# P5-19: Use official Red Heart suit emblem on the player HP display.
		_heart_tex_player = SuitIdentityRegistry.get_emblem_tex("CERVEN", true)
		if _heart_tex_player == null:
			_heart_tex_player = _load_png_tex(PATH_HEART_PLAYER_PNG)
	if _heart_tex_rival == null:
		_heart_tex_rival = _load_png_tex(PATH_HEART_PLAYER_PNG)
	if _heart_tex_boss == null:
		_heart_tex_boss = _load_png_tex(PATH_HEART_BOSS_PNG)
	if _crack_tex == null:
		_crack_tex = _load_png_tex(PATH_HEART_CRACKS_PNG)
	if _shield_tex_3part == null:
		_shield_tex_3part = _load_png_tex(PATH_KNIGHT_SHIELD_PNG)
	if _pill_tex_3d == null:
		_pill_tex_3d = _load_png_tex(PATH_PILL_3D_PNG)


func _build_2d_heart_visuals() -> void:
	_heart_mat = ShaderMaterial.new()
	_heart_mat.shader = HEART_2D_SHADER
	if _crack_tex != null:
		_heart_mat.set_shader_parameter("crack_tex", _crack_tex)

	_heart_rect = TextureRect.new()
	_heart_rect.name = "HeartSprite2D"
	_heart_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_heart_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_heart_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_heart_rect.material = _heart_mat
	add_child(_heart_rect)


func _sync_heart_texture_and_shader() -> void:
	if not is_instance_valid(_heart_rect):
		return
	var target_tex: Texture2D = _heart_tex_player
	if _is_boss and _heart_tex_boss != null:
		target_tex = _heart_tex_boss
	elif _is_rival and _heart_tex_rival != null:
		target_tex = _heart_tex_rival
	_heart_rect.texture = target_tex
	if _heart_mat:
		_heart_mat.set_shader_parameter("accent_col", _boss_accent_col if _is_boss else (Color(0.96, 0.34, 0.28) if _is_rival else Color(1.0, 0.78, 0.30)))
		if _crack_tex != null:
			_heart_mat.set_shader_parameter("crack_tex", _crack_tex)


func _build_2d_overlay() -> void:
	_flash_overlay = ColorRect.new()
	_flash_overlay.name = "PulseFlashOverlay"
	_flash_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash_overlay.color = Color(1.0, 0.18, 0.22, 0.0)
	add_child(_flash_overlay)

	_crown_plaque = PanelContainer.new()
	_crown_plaque.name = "BossCrownPlaque"
	_crown_plaque.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_crown_plaque.visible = _is_boss
	add_child(_crown_plaque)

	var cr_hb := HBoxContainer.new()
	cr_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	cr_hb.add_theme_constant_override("separation", 3)
	cr_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_crown_plaque.add_child(cr_hb)
	cr_hb.add_child(LialoIcons.make_icon_rect("crown", 11, Color(1.0, 0.86, 0.38)))

	_crown_lbl = Label.new()
	_crown_lbl.name = "BossCrownLabel"
	_crown_lbl.text = "BOSS"
	_crown_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_crown_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_crown_lbl.add_theme_font_override("font", _disp_font)
	_crown_lbl.add_theme_font_size_override("font_size", 11)
	_crown_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.44))
	_crown_lbl.add_theme_color_override("font_outline_color", Color(0.06, 0.015, 0.02))
	_crown_lbl.add_theme_constant_override("outline_size", 4)
	cr_hb.add_child(_crown_lbl)

	_hp_plaque = PanelContainer.new()
	_hp_plaque.name = "HpCrestPlaque"
	_hp_plaque.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hp_plaque)

	var hp_hb := HBoxContainer.new()
	hp_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hp_hb.add_theme_constant_override("separation", 4)
	hp_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hp_plaque.add_child(hp_hb)
	hp_hb.add_child(LialoIcons.make_icon_rect("heart", 12, Color(1.0, 0.34, 0.38)))

	_hp_lbl = Label.new()
	_hp_lbl.name = "HpValueLabel"
	_hp_lbl.text = "10 / 10"
	_hp_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hp_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hp_lbl.add_theme_font_override("font", _disp_font)
	_hp_lbl.add_theme_font_size_override("font_size", 14)
	_hp_lbl.add_theme_color_override("font_color", Color(1.0, 0.94, 0.84))
	_hp_lbl.add_theme_color_override("font_outline_color", Color(0.05, 0.01, 0.02))
	_hp_lbl.add_theme_constant_override("outline_size", 5)
	hp_hb.add_child(_hp_lbl)

	_shield_box = HBoxContainer.new()
	_shield_box.name = "HpShieldBox"
	_shield_box.add_theme_constant_override("separation", 2)
	_shield_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shield_box.visible = false
	_shield_box.add_child(LialoIcons.make_icon_rect("shield", 13, Color(0.45, 0.90, 1.0)))
	_shield_lbl = Label.new()
	_shield_lbl.text = "0"
	_shield_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_shield_lbl.add_theme_font_override("font", _disp_font)
	_shield_lbl.add_theme_font_size_override("font_size", 12)
	_shield_lbl.add_theme_color_override("font_color", Color(0.56, 0.94, 1.0))
	_shield_lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.06, 0.10))
	_shield_lbl.add_theme_constant_override("outline_size", 4)
	_shield_box.add_child(_shield_lbl)
	hp_hb.add_child(_shield_box)

	_aegis_overlay = Control.new()
	_aegis_overlay.name = "KnightAegisOverlay"
	_aegis_overlay.z_index = 6
	_aegis_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_aegis_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_aegis_overlay.draw.connect(_draw_aegis_overlay)
	add_child(_aegis_overlay)

	_shield_mat = ShaderMaterial.new()
	_shield_mat.shader = KNIGHT_SHIELD_SHADER
	_shield_rect = TextureRect.new()
	_shield_rect.name = "KnightShieldSprite2D"
	_shield_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_shield_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_shield_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shield_rect.texture = _shield_tex_3part
	_shield_rect.material = _shield_mat
	_shield_rect.position = Vector2(96.0, 10.0)
	_shield_rect.size = Vector2(52.0, 58.0)
	_shield_rect.visible = not _is_rival
	_aegis_overlay.add_child(_shield_rect)

	_aegis_fg = Control.new()
	_aegis_fg.name = "KnightAegisBadgeFg"
	_aegis_fg.z_index = 2
	_aegis_fg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_aegis_fg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_aegis_fg.draw.connect(_draw_aegis_fg)
	_aegis_overlay.add_child(_aegis_fg)


func _heart_zone_width() -> float:
	return SIZE_BOSS.x if _is_boss else (SIZE_PLAYER.x if not _is_rival else SIZE_STANDARD.x)


func _apply_frame_metrics() -> void:
	var target_sz := SIZE_BOSS if _is_boss else (SIZE_STANDARD if _is_rival else SIZE_PLAYER)
	var heart_w := _heart_zone_width()
	custom_minimum_size = target_sz
	size = target_sz

	if is_instance_valid(_heart_rect):
		if not _is_rival:
			_heart_rect.position = Vector2((heart_w - 88.0) * 0.5, 8.0)
			_heart_rect.size = Vector2(88.0, 74.0)
			_heart_rect.pivot_offset = Vector2(44.0, 36.0)
		else:
			var pad_x := 3.0 if not _is_boss else 2.0
			var pad_top := 10.0 if _is_boss else 0.0
			var sprite_w := heart_w - pad_x * 2.0
			var sprite_h := target_sz.y - (20.0 if _is_boss else 14.0)
			_heart_rect.position = Vector2(pad_x, pad_top)
			_heart_rect.size = Vector2(sprite_w, sprite_h)
			_heart_rect.pivot_offset = Vector2(sprite_w * 0.5, sprite_h * 0.48)

	if is_instance_valid(_crown_plaque):
		_crown_plaque.visible = _is_boss
		if _pill_tex_3d != null:
			var cr_tex_sb := StyleBoxTexture.new()
			cr_tex_sb.texture = _pill_tex_3d
			cr_tex_sb.modulate_color = Color(1.12, 0.92, 0.70)
			cr_tex_sb.content_margin_left = 6
			cr_tex_sb.content_margin_right = 6
			cr_tex_sb.content_margin_top = 1
			cr_tex_sb.content_margin_bottom = 1
			_crown_plaque.add_theme_stylebox_override("panel", cr_tex_sb)
		else:
			_crown_plaque.add_theme_stylebox_override("panel", LialoTheme.make_pill_style(Color(0.11, 0.025, 0.035, 0.94), _boss_accent_col, 7, 5, 1))
		var cr_w := 58.0
		var cr_h := 14.0
		_crown_plaque.position = Vector2((heart_w - cr_w) * 0.5, 0.0)
		_crown_plaque.size = Vector2(cr_w, cr_h)
		if is_instance_valid(_crown_lbl):
			_crown_lbl.add_theme_font_size_override("font_size", 9)
			_crown_lbl.add_theme_color_override("font_color", _boss_accent_col.lerp(Color(1.0, 0.95, 0.72), 0.35))

	if is_instance_valid(_hp_plaque):
		if _pill_tex_3d != null:
			var hp_tex_sb := StyleBoxTexture.new()
			hp_tex_sb.texture = _pill_tex_3d
			hp_tex_sb.modulate_color = Color(1.08, 0.96, 0.78) if _is_boss else (Color(1.08, 0.80, 0.78) if _is_rival else Color(1.02, 0.98, 0.92))
			hp_tex_sb.content_margin_left = 6
			hp_tex_sb.content_margin_right = 6
			hp_tex_sb.content_margin_top = 1
			hp_tex_sb.content_margin_bottom = 1
			_hp_plaque.add_theme_stylebox_override("panel", hp_tex_sb)
		else:
			var border_col := _boss_accent_col if _is_boss else (LialoTheme.BORDER_GOLD if not _is_rival else Color(0.90, 0.38, 0.36, 0.94))
			var bg_hp := Color(0.08, 0.022, 0.028, 0.95) if not _is_boss else Color(0.10, 0.018, 0.026, 0.96)
			_hp_plaque.add_theme_stylebox_override("panel", LialoTheme.make_panel_style(bg_hp, border_col, 2 if _is_boss else 1, 9, 6, 1))

		var plaque_w := 102.0 if _is_boss else (98.0 if not _is_rival else 86.0)
		var plaque_h := 22.0 if (_is_boss or not _is_rival) else 21.0
		_hp_plaque.position = Vector2((heart_w - plaque_w) * 0.5, 79.0 if not _is_rival else (target_sz.y - plaque_h))
		_hp_plaque.size = Vector2(plaque_w, plaque_h)
		if is_instance_valid(_hp_lbl):
			_hp_lbl.add_theme_font_size_override("font_size", 13 if (_is_boss or not _is_rival) else 12)
	if is_instance_valid(_shield_rect):
		var s_w := 54.0
		var s_h := 54.0
		_shield_rect.position = Vector2((target_sz.x - s_w) * 0.5, 106.0)
		_shield_rect.size = Vector2(s_w, s_h)
		_shield_rect.pivot_offset = Vector2(s_w * 0.5, s_h * 0.5)


# =============================================================================
# DYNAMIC HP-DRIVEN BPM, CRACK VEINS GLOW & LIVING 2D SHADER UNIFORMS
# =============================================================================
func _recompute_heartbeat_state() -> void:
	var ratio := get_hp_ratio()
	if _cur_hp <= 0 or ratio <= 0.0:
		_current_bpm = 0.0
		_target_speed_scale = 0.0
		_crack_emit_energy = 0.0
	elif ratio >= 0.75:
		var t := clampf((1.0 - ratio) / 0.25, 0.0, 1.0)
		_current_bpm = lerpf(64.0, 74.0, t)
		_target_speed_scale = _current_bpm / 60.0
		_crack_emit_energy = lerpf(0.18, 0.38, t) * (1.25 if _is_boss else 1.0)
	elif ratio >= 0.40:
		var t := clampf((0.75 - ratio) / 0.35, 0.0, 1.0)
		_current_bpm = lerpf(84.0, 105.0, t)
		_target_speed_scale = _current_bpm / 60.0
		_crack_emit_energy = lerpf(0.82, 1.48, t) * (1.30 if _is_boss else 1.0)
	elif ratio >= 0.20:
		var t := clampf((0.40 - ratio) / 0.20, 0.0, 1.0)
		_current_bpm = lerpf(118.0, 150.0, t)
		_target_speed_scale = _current_bpm / 60.0
		_crack_emit_energy = lerpf(1.75, 2.55, t) * (1.32 if _is_boss else 1.0)
	else:
		var t := clampf((0.20 - ratio) / 0.19, 0.0, 1.0)
		_current_bpm = lerpf(154.0, 185.0, t)
		_target_speed_scale = _current_bpm / 60.0
		_crack_emit_energy = lerpf(2.60, 3.35, t) * (1.35 if _is_boss else 1.0)

	_sync_shader_uniforms()


func _sync_shader_uniforms() -> void:
	if _heart_mat != null:
		var ratio := get_hp_ratio()
		var is_dead_f := 1.0 if (_cur_hp <= 0 or ratio <= 0.0) else 0.0
		_heart_mat.set_shader_parameter("beat_phase", _beat_phase)
		_heart_mat.set_shader_parameter("beat_amp", (0.055 if _is_boss else 0.042) * (1.0 + (1.0 - ratio) * 0.45))
		_heart_mat.set_shader_parameter("hp_ratio", ratio)
		_heart_mat.set_shader_parameter("crack_energy", _crack_emit_energy)
		_heart_mat.set_shader_parameter("damage_flash", _damage_flash)
		_heart_mat.set_shader_parameter("heal_flash", _heal_swell)
		_heart_mat.set_shader_parameter("is_dead", is_dead_f)
		_heart_mat.set_shader_parameter("time_sec", _time_acc)
	if _shield_mat != null:
		var chg_f := 3.0 if (_shields > 0 and _shield_charge == 0) else float(_shield_charge)
		_shield_mat.set_shader_parameter("charge_level", chg_f)
		_shield_mat.set_shader_parameter("pulse_energy", _shield_pulse)
		_shield_mat.set_shader_parameter("time_sec", _time_acc)
	if is_instance_valid(_shield_rect):
		_shield_rect.texture = _shield_tex_3part
		_shield_rect.visible = not _is_rival and _shield_tex_3part != null
		var s_sc := 1.0 + _shield_pulse * 0.14
		_shield_rect.pivot_offset = _shield_rect.size * 0.5
		_shield_rect.scale = Vector2(s_sc, s_sc)


func _spawn_burst_motes(count: int, col: Color) -> void:
	var sz := size if size.x > 4.0 else (SIZE_BOSS if _is_boss else SIZE_STANDARD)
	var center := Vector2(_heart_zone_width() * 0.5, sz.y * 0.46)
	for _i in range(count):
		var a := randf_range(0.0, TAU)
		_motes.append({
			"pos": center + Vector2(cos(a), sin(a)) * randf_range(8.0, 22.0),
			"vel": Vector2(cos(a) * randf_range(16.0, 38.0), sin(a) * randf_range(12.0, 30.0) - 18.0),
			"t": 0.0,
			"max_t": randf_range(0.35, 0.65),
			"r": randf_range(1.6, 3.2),
			"col": col,
		})


func _refresh_labels() -> void:
	if not is_instance_valid(_hp_lbl):
		return
	var txt := "%d / %d" % [_cur_hp, _max_hp]
	if not _status_tag.is_empty():
		txt += " " + _status_tag
	_hp_lbl.text = txt
	if is_instance_valid(_shield_box):
		# Player heart renders the dedicated 3-Part Knight Aegis Crest right beside the heart; rival uses compact badge
		_shield_box.visible = _is_rival and (_shields > 0 or _shield_charge > 0)
	if is_instance_valid(_shield_lbl):
		if _shields > 0 and _shield_charge > 0:
			_shield_lbl.text = "%d (+%d/3)" % [_shields, _shield_charge]
		elif _shields > 0:
			_shield_lbl.text = "%d" % _shields
		elif _shield_charge > 0:
			_shield_lbl.text = "%d/3" % _shield_charge
		else:
			_shield_lbl.text = "0"

	var ratio := get_hp_ratio()
	var col := Color(1.0, 0.94, 0.84)
	if _cur_hp <= 0:
		col = Color(0.56, 0.52, 0.52)
	elif ratio < 0.40:
		col = Color(1.0, 0.44, 0.42)
	elif ratio < 0.75:
		col = Color(1.0, 0.78, 0.46)
	elif _is_boss:
		col = Color(1.0, 0.90, 0.58)
	_hp_lbl.add_theme_color_override("font_color", col)


func _process(delta: float) -> void:
	_time_acc += delta
	var prev_phase := _beat_phase
	if _current_bpm > 0.0:
		_beat_phase += delta * (_current_bpm / 60.0) * TAU
		if floori(_beat_phase / TAU) > floori(prev_phase / TAU):
			emit_signal("heartbeat_pulsed", _current_bpm, get_hp_ratio(), _is_boss)

	if _damage_flash > 0.001:
		_damage_flash = maxf(0.0, _damage_flash - delta * 2.8)
	if _heal_swell > 0.001:
		_heal_swell = maxf(0.0, _heal_swell - delta * 2.1)
	if _shield_pulse > 0.001:
		_shield_pulse = maxf(0.0, _shield_pulse - delta * 1.9)
	if _shake_intensity > 0.01:
		_shake_intensity = maxf(0.0, _shake_intensity - delta * 22.0)

	# Ambient rising crimson/gold vitality motes
	var ratio := get_hp_ratio()
	var heart_w := _heart_zone_width()
	if _cur_hp > 0 and _motes.size() < 7 and randf() < delta * (3.2 + (1.0 - ratio) * 4.5):
		var sz := size if size.x > 4.0 else (SIZE_BOSS if _is_boss else SIZE_STANDARD)
		var healthy_m := Color(1.0, 0.80, 0.34) if _is_boss else Color(0.98, 0.28, 0.24)
		var m_col := Color(0.56, 0.54, 0.58).lerp(healthy_m, clampf(ratio, 0.08, 1.0))
		_motes.append({
			"pos": Vector2(heart_w * 0.5 + randf_range(-20.0, 20.0), sz.y * 0.56 + randf_range(-6.0, 8.0)),
			"vel": Vector2(randf_range(-8.0, 8.0), randf_range(-26.0, -14.0)),
			"t": 0.0,
			"max_t": randf_range(0.65, 1.15),
			"r": randf_range(1.2, 2.2),
			"col": m_col,
		})
	if not _motes.is_empty():
		var alive_m: Array[Dictionary] = []
		for m in _motes:
			var nt := float(m["t"]) + delta
			if nt < float(m["max_t"]):
				m["t"] = nt
				m["pos"] = (m["pos"] as Vector2) + (m["vel"] as Vector2) * delta
				alive_m.append(m)
		_motes = alive_m

	# Subtle 2D heartbeat tremor + rhythmic double-thump scale pulse on sprite
	var danger_tremor := lerpf(0.8, 2.4, (0.40 - ratio) / 0.40) if (_cur_hp > 0 and ratio < 0.40) else 0.0
	var total_shake := _shake_intensity + danger_tremor
	var lub := pow(maxf(0.0, sin(_beat_phase)), 3.0)
	var dub := pow(maxf(0.0, sin(_beat_phase * 2.0 - 0.85)), 3.0) * 0.68
	_pulse_thump = clampf(lub + dub, 0.0, 1.0) if _cur_hp > 0 else 0.0
	if is_instance_valid(_heart_rect):
		var sc_pulse := 0.94
		if _cur_hp > 0:
			if ratio < 0.75:
				var low_hp_t := clampf((0.75 - ratio) / 0.75, 0.0, 1.0)
				var max_boost := lerpf(0.12, 0.24, low_hp_t)
				sc_pulse = 1.0 + _pulse_thump * max_boost + _heal_swell * 0.08 - _damage_flash * 0.05
			else:
				sc_pulse = 1.0 + _pulse_thump * (0.045 if _is_boss else 0.036) + _heal_swell * 0.08 - _damage_flash * 0.05
		_heart_rect.scale = Vector2(sc_pulse, sc_pulse)
		var base_x := ((heart_w - 88.0) * 0.5) if not _is_rival else (2.0 if _is_boss else 3.0)
		var base_y := 8.0 if not _is_rival else (10.0 if _is_boss else 0.0)
		if total_shake > 0.02:
			_heart_rect.position = Vector2(base_x + sin(_time_acc * 51.0) * total_shake * 0.65, base_y + cos(_time_acc * 63.0) * total_shake * 0.65)
		else:
			_heart_rect.position = Vector2(base_x, base_y)

	# Periodic signature glints: knight shield metallic sheen & crown ruby twinkle
	_sig_shield_cd -= delta
	if _sig_shield_cd <= 0.0:
		_sig_shield_cd = randf_range(3.8, 7.6)
		_sig_shield_sheen_t = 0.0
	if _sig_shield_sheen_t >= 0.0:
		_sig_shield_sheen_t += delta / 0.62
		if _sig_shield_sheen_t > 1.0:
			_sig_shield_sheen_t = -1.0

	_sig_heart_cd -= delta
	if _sig_heart_cd <= 0.0:
		_sig_heart_cd = randf_range(4.2, 8.4)
		_sig_heart_glint_t = 0.0
	if _sig_heart_glint_t >= 0.0:
		_sig_heart_glint_t += delta / 0.58
		if _sig_heart_glint_t > 1.0:
			_sig_heart_glint_t = -1.0

	if is_instance_valid(_flash_overlay):
		if _damage_flash > 0.01:
			_flash_overlay.color = Color(1.0, 0.14, 0.18, _damage_flash * 0.18)
		elif _heal_swell > 0.01:
			_flash_overlay.color = Color(1.0, 0.82, 0.34, _heal_swell * 0.14)
		else:
			_flash_overlay.color = Color(0.0, 0.0, 0.0, 0.0)

	_sync_shader_uniforms()
	if _current_bpm > 0.0 or not _motes.is_empty() or _damage_flash > 0.0 or _heal_swell > 0.0 or _sig_heart_glint_t >= 0.0:
		queue_redraw()
	if is_instance_valid(_aegis_overlay) and (not _is_rival or _shields > 0 or _shield_charge > 0 or _shield_pulse > 0.005 or _sig_shield_sheen_t >= 0.0):
		_aegis_overlay.queue_redraw()
		if is_instance_valid(_aegis_fg):
			_aegis_fg.queue_redraw()


func _draw() -> void:
	# Unified Player Crest Badge (Heart on top + Knight Aegis Shield stacked cleanly underneath) OR compact Rival/Boss circle.
	var sz := size if size.x > 4.0 else (SIZE_BOSS if _is_boss else (SIZE_PLAYER if not _is_rival else SIZE_STANDARD))
	var heart_w := _heart_zone_width()
	var center := Vector2(sz.x * 0.5, 43.0) if not _is_rival else Vector2(heart_w * 0.5, sz.y * 0.45)
	var base_rad := 39.0 if not _is_rival else (minf(heart_w, sz.y) * (0.44 if _is_boss else 0.42))
	var ratio := get_hp_ratio()

	if not _is_rival:
		_ensure_badge_styleboxes()
		draw_style_box(_badge_sb_docked if _docked_to_chalice else _badge_sb_free, Rect2(Vector2.ZERO, sz))
		# Recessed inner brass bevel rail + bottom corner rivets matching ScoreHeaderBg
		draw_rect(Rect2(5.0, 0.0 if _docked_to_chalice else 5.0, sz.x - 10.0, sz.y - (5.0 if _docked_to_chalice else 10.0)), Color(0.84, 0.64, 0.28, 0.34), false, 1.2)
		for rx in [8.0, sz.x - 8.0]:
			draw_circle(Vector2(rx, sz.y - 8.0), 2.3, Color(0.92, 0.74, 0.32, 0.90))
		# Warm crimson-amber velvet cushion glow behind the Heart so it pops vividly off dark walnut
		var h_aura_col := Color(0.62, 0.12, 0.14, 0.38 * maxf(0.25, ratio)) if _cur_hp > 0 else Color(0.18, 0.16, 0.18, 0.24)
		draw_circle(center, 36.0, h_aura_col)
		draw_circle(center, 25.0, Color(0.95, 0.30, 0.22, 0.22 * maxf(0.0, ratio)))
		# Fine gilded divider between Heart & Knight Shield + tiny center diamond clasp
		draw_line(Vector2(14.0, 104.0), Vector2(sz.x - 14.0, 104.0), Color(0.86, 0.66, 0.28, 0.60), 1.4, true)
		var dc := Vector2(sz.x * 0.5, 104.0)
		draw_colored_polygon(PackedVector2Array([dc + Vector2(0, -3.8), dc + Vector2(3.8, 0), dc + Vector2(0, 3.8), dc + Vector2(-3.8, 0)]), Color(0.96, 0.78, 0.34, 0.92))
		# Subtle recessed dark-slate medallion cushion behind the Shield section
		draw_circle(Vector2(sz.x * 0.5, 133.0), 27.0, Color(0.08, 0.11, 0.16, 0.45))
		draw_arc(Vector2(sz.x * 0.5, 133.0), 27.0, 0.0, TAU, 28, Color(0.54, 0.72, 0.86, 0.28 if (_shields <= 0 and _shield_charge <= 0) else 0.62), 1.2, true)
	else:
		draw_circle(center, base_rad * 0.96, Color(0.14, 0.04, 0.05, 0.74))
		draw_circle(center, base_rad * 0.72, Color(0.68, 0.12, 0.16, 0.32 * maxf(0.2, ratio)))
		draw_arc(center, base_rad * 0.96, 0.0, TAU, 36, _boss_accent_col if _is_boss else Color(0.82, 0.62, 0.26, 0.82), 2.2, true)
	if _cur_hp > 0 and ratio < 0.75:
		var low_hp_t := clampf((0.75 - ratio) / 0.75, 0.0, 1.0)
		var aura_alpha := _pulse_thump * lerpf(0.24, 0.58, low_hp_t)
		var aura_rad := base_rad * (0.86 + _pulse_thump * 0.24)
		draw_circle(center, aura_rad, Color(0.92, 0.10, 0.14, aura_alpha * 0.28))
		if _is_rival:
			draw_arc(center, aura_rad, 0.0, TAU, 36, Color(1.0, 0.22, 0.24, aura_alpha), 2.2 + low_hp_t * 1.8, true)

	# Crisp 2D Vector Fallback Heart if PNG not imported yet
	if _heart_rect == null or _heart_rect.texture == null:
		var hs := base_rad * 0.72
		var poly := PackedVector2Array([
			center + Vector2(0.0, hs * 0.88),
			center + Vector2(-hs * 0.94, hs * 0.05),
			center + Vector2(-hs * 0.64, -hs * 0.66),
			center + Vector2(0.0, -hs * 0.22),
			center + Vector2(hs * 0.64, -hs * 0.66),
			center + Vector2(hs * 0.94, hs * 0.05),
		])
		draw_colored_polygon(poly, Color(0.28, 0.26, 0.28).lerp(Color(0.75, 0.08, 0.14), ratio) if _cur_hp > 0 else Color(0.24, 0.22, 0.22))

	# Delicate rising vitality / ember motes (draining crimson -> ash as HP drops)
	for m in _motes:
		var lf := 1.0 - clampf(float(m["t"]) / maxf(0.01, float(m["max_t"])), 0.0, 1.0)
		var mc: Color = m["col"]
		var mp: Vector2 = m["pos"]
		var mr: float = float(m["r"])
		draw_circle(mp, mr * 1.6, Color(mc.r, mc.g, mc.b, lf * 0.24))
		draw_circle(mp, mr, Color(1.0, 0.96, 0.82, lf * 0.86))

	# Signature periodic crown ruby & chamber curve sparkle
	if _sig_heart_glint_t >= 0.0 and _cur_hp > 0:
		var g_env := sin(clampf(_sig_heart_glint_t, 0.0, 1.0) * PI)
		var star_p := center + Vector2(0.0, -32.0 if not _is_rival else -26.0)
		_draw_star_sparkle(self, star_p, 8.5 * g_env, Color(1.0, 0.92, 0.54, 0.95 * g_env))
		_draw_star_sparkle(self, center + Vector2(-13.0, -6.0), 5.0 * g_env, Color(1.0, 0.82, 0.84, 0.72 * g_env))


func _draw_star_sparkle(ctrl: CanvasItem, pos: Vector2, rad: float, col: Color) -> void:
	if rad <= 0.4 or col.a <= 0.02:
		return
	var r_in := rad * 0.22
	var pts := PackedVector2Array([
		pos + Vector2(0.0, -rad), pos + Vector2(r_in, -r_in),
		pos + Vector2(rad, 0.0), pos + Vector2(r_in, r_in),
		pos + Vector2(0.0, rad), pos + Vector2(-r_in, r_in),
		pos + Vector2(-rad, 0.0), pos + Vector2(-r_in, -r_in),
	])
	ctrl.draw_colored_polygon(pts, col)
	ctrl.draw_circle(pos, rad * 0.26, Color(1.0, 0.98, 0.90, col.a))


func _draw_aegis_overlay() -> void:
	if _is_rival or not is_instance_valid(_aegis_overlay):
		return
	var is_forged := _shields > 0
	var idle_breathe := 0.5 + 0.5 * sin(_time_acc * 3.1)

	# Warm Antique-Gold Halo Glow behind the Knight Shield stacked directly UNDER the Heart (zero ring around Heart!)
	var cx := (size.x if size.x > 4.0 else SIZE_PLAYER.x) * 0.5
	var cy := 133.0
	if _shield_pulse > 0.01 or is_forged or _shield_charge > 0:
		var base_a := 0.18 if is_forged else 0.10
		var glow_a := base_a + _shield_pulse * 0.34 + (idle_breathe * 0.10 if is_forged else 0.0)
		var glow_col := Color(1.0, 0.80, 0.26, glow_a)
		_aegis_overlay.draw_circle(Vector2(cx, cy), 25.0 + _shield_pulse * 7.0, glow_col)

	if is_instance_valid(_aegis_fg):
		_aegis_fg.queue_redraw()


func _draw_aegis_fg() -> void:
	if _is_rival or not is_instance_valid(_aegis_fg):
		return
	var font := _disp_font if _disp_font != null else ThemeDB.fallback_font
	var is_forged := _shields > 0
	var cx := (size.x if size.x > 4.0 else SIZE_PLAYER.x) * 0.5
	var cy := 133.0

	# Ornate Dark-Gold Medallion centered OVER the hand-drawn 3-part shield showing active Full Shield count
	if is_forged:
		_aegis_fg.draw_circle(Vector2(cx, cy), 12.5, Color(0.06, 0.10, 0.15, 0.95))
		_aegis_fg.draw_arc(Vector2(cx, cy), 12.5, 0.0, TAU, 24, Color(0.56, 0.90, 1.0, 0.96), 1.8, true)
		_aegis_fg.draw_arc(Vector2(cx, cy), 10.6, 0.0, TAU, 24, Color(1.0, 0.88, 0.40, 0.78), 1.0, true)
		var sh_str := "%d" % _shields
		var s_pos := Vector2(cx - 10.0, cy + 5.5)
		_aegis_fg.draw_string_outline(font, s_pos, sh_str, HORIZONTAL_ALIGNMENT_CENTER, 20.0, 16, 4, Color(0.02, 0.03, 0.05, 1.0))
		_aegis_fg.draw_string(font, s_pos, sh_str, HORIZONTAL_ALIGNMENT_CENTER, 20.0, 16, Color(0.84, 0.97, 1.0, 1.0))

	# Clean Forged-Charge 3-Pip Bar + Shield Status Plaque directly beneath the Knight Shield
	var badge_rect := Rect2(cx - 42.0, 159.0, 84.0, 19.0)
	var border_col := Color(0.52, 0.88, 1.0, 0.96) if is_forged else (Color(1.0, 0.84, 0.32, 0.94) if _shield_charge > 0 else Color(0.66, 0.52, 0.28, 0.78))
	_aegis_fg.draw_rect(badge_rect, Color(0.06, 0.05, 0.06, 0.95), true)
	_aegis_fg.draw_rect(badge_rect, border_col, false, 1.4)
	# 3-segment charge pips on left side for instant visual parsing
	for pip_i in range(3):
		var px := badge_rect.position.x + 6.0 + float(pip_i) * 9.0
		var py := badge_rect.position.y + 6.0
		var pip_filled := is_forged or (pip_i < _shield_charge)
		var pip_col := Color(0.50, 0.92, 1.0, 0.98) if is_forged else (Color(1.0, 0.84, 0.34, 0.96) if pip_filled else Color(0.24, 0.20, 0.18, 0.92))
		_aegis_fg.draw_rect(Rect2(px, py, 6.5, 7.0), pip_col, true)
		_aegis_fg.draw_rect(Rect2(px, py, 6.5, 7.0), Color(0.84, 0.72, 0.44, 0.45), false, 0.8)
	var lbl_txt := "%d/3" % _shield_charge
	var lbl_col := Color(1.0, 0.88, 0.46) if _shield_charge > 0 else Color(0.84, 0.76, 0.62)
	if is_forged and _shield_charge == 0:
		lbl_txt = "FULL"
		lbl_col = Color(0.72, 0.95, 1.0)
	elif is_forged and _shield_charge > 0:
		lbl_txt = "%d+%d/3" % [_shields, _shield_charge]
		lbl_col = Color(0.78, 0.96, 1.0)
	var txt_pos := Vector2(badge_rect.position.x + 34.0, badge_rect.position.y + 13.5)
	_aegis_fg.draw_string_outline(font, txt_pos, lbl_txt, HORIZONTAL_ALIGNMENT_CENTER, 46.0, 11, 3, Color(0.02, 0.01, 0.01, 1.0))
	_aegis_fg.draw_string(font, txt_pos, lbl_txt, HORIZONTAL_ALIGNMENT_CENTER, 46.0, 11, lbl_col)

	# Signature periodic metallic sheen sweep diagonally across the Knight Shield + rim gleam
	if _sig_shield_sheen_t >= 0.0:
		var su := clampf(_sig_shield_sheen_t, 0.0, 1.0)
		var s_env := sin(su * PI)
		var diag := lerpf(-24.0, 24.0, su)
		var s_pts := PackedVector2Array([
			Vector2(cx + diag - 8.0, cy - 22.0),
			Vector2(cx + diag + 6.0, cy - 22.0),
			Vector2(cx + diag - 4.0, cy + 22.0),
			Vector2(cx + diag - 18.0, cy + 22.0),
		])
		_aegis_fg.draw_colored_polygon(s_pts, Color(1.0, 0.95, 0.72, 0.36 * s_env))
		_draw_star_sparkle(_aegis_fg, Vector2(cx + diag * 0.35, cy - 21.0), 7.5 * s_env, Color(1.0, 0.96, 0.78, 0.95 * s_env))
