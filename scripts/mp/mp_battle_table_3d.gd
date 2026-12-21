class_name MpBattleTable3D
extends Node3D

## Experimental 2-4 Player Round-Table 3D Arena for Downpour / LIALO.
## Reuses authentic woodcut/hand-drawn cards, SwordCardAnimator (multi-angle strikes),
## FxLib, CameraRecoilSpring, and custom personal decks around a circular tavern table.

const Toon = preload("res://scripts/toon_style.gd")
const Catalog = preload("res://scripts/lialo_catalog.gd")
const CamSpring = preload("res://scripts/camera_recoil_spring.gd")
const Fx = preload("res://scripts/fx_lib.gd")
const SwordCardAnim = preload("res://scripts/sword_card_animator.gd")
const BlenderVfx = preload("res://scripts/blender_vfx_animator.gd")
const RelicMesh = preload("res://scripts/relic_mesh_factory.gd")
const HeartbeatHpScript = preload("res://scripts/heartbeat_hp_display.gd")
const Config = preload("res://scripts/mp/mp_config.gd")
const TavernBuilder = preload("res://scripts/battle/tavern_scene_builder.gd")
const BankaiFxScript = preload("res://scripts/battle/bankai_fx.gd")
const MeshBatchHelper := preload("res://scripts/core/mesh_batch_helper.gd")
const History = preload("res://scripts/mp/mp_history.gd")
const Icons = preload("res://scripts/ui/lialo_icons.gd")
const LialoTheme = preload("res://scripts/ui/lialo_theme.gd")
const MpAnim = preload("res://scripts/mp/mp_anim_fx.gd")
const PowerCardShowcase := preload("res://scripts/battle/power_card_vfx_showcase.gd")
const CombatPresentationDirector = preload("res://scripts/presentation/combat_presentation_director.gd")
const CharacterPresenter = preload("res://scripts/presentation/character_presenter.gd")
const CharacterState = preload("res://scripts/presentation/character_presentation_state.gd")
## Seat pivots are posed relative to their authored transforms; arms stay close to the held cards.
const MP_RIG_OPTIONS := {"relative": true, "arm_weight": 0.6}
const MP_ELIMINATED_SCALE: float = 0.72

const CARD_FX_SHADER := preload("res://shaders/card_fx.gdshader")
const TABLE_INLAY_SHADER := preload("res://shaders/table_cloth.gdshader")
const WOODCUT_POST_SHADER := preload("res://shaders/woodcut_post.gdshader")
const CHAR_WOODCUT_SHADER := preload("res://shaders/character_3d_woodcut_gouache.gdshader")
const FONT_DISPLAY_PATH := "res://assets/fonts/LialoDisplay.ttf"
const FONT_BODY_PATH := "res://assets/fonts/LialoBody.ttf"

const HAND_POS_UP := Vector3(0.0, 1.24, 1.00)
const HAND_ROT_UP := Vector3(-24.0, 0.0, 0.0)
const HAND_POS_TUCKED := Vector3(0.0, 0.72, 1.48)
const HAND_ROT_TUCKED := Vector3(-54.0, 0.0, 0.0)
const MAX_MP_ITEM_USES: int = 3

const MP_ITEM_MESH_MAP := {
	"MYS_IRON_GAUNTLET": "REL_IRON_BOOT",
	"MYS_WITCH_MIRROR": "TRELIC_HOLLOW_MASK",
	"MYS_BELL_TOLL": "TRELIC_SOUL_BELL",
	"MYS_RUNE_WHETSTONE": "REL_FORGEMASTER",
	"MYS_RAVENS_EYE": "TRELIC_STAR_BOW",
	"MYS_ALCHEMIST_PHIAL": "REL_ALEMBIC",
	"MYS_LANTERN_ASH": "TRELIC_CENSER",
	"MYS_CROWBAR_KEY": "TRELIC_IRON_CHAIN",
}

signal exit_mp_requested
signal return_to_lobby_requested
signal play_sfx_requested(sname: String)
signal open_options_requested

var mp_net: Node = null
var cam: Camera3D
var cam_spring: CamSpring
var cam_kick_shake: float = 0.0
var battle_audio_muted: bool = false
var battle_audio_pct: int = 85

var woodcut_layer: CanvasLayer
var woodcut_mat: ShaderMaterial
var hud_layer: CanvasLayer
var hud_root: Control

var discard_pile_root: Node3D
var discard_suit_ring: MeshInstance3D
var discard_suit_ring_mat: StandardMaterial3D
var suit_beacon_lbl: Label3D
var calligraphic_banner_grp: Control
var calligraphic_ornament_ctrl: Control
var center_banner_lbl: Label
var center_banner_sub_lbl: Label
var _calligraphic_banner_tween: Tween = null
var _calligraphic_tier: int = 1
var _calligraphic_accent: Color = Color(0.96, 0.84, 0.44)
var _last_banner_text: String = ""
var turn_strip_box: HBoxContainer
var _mp_top_panel: PanelContainer = null
var _seat_nameplates: Dictionary = {}
var status_info_lbl: Label
var ping_lbl: Label
var mode_badge_lbl: Label
var secret_obj_pill: PanelContainer
var secret_obj_lbl: Label
var _emote_toggle_btn: Button
var _emote_wheel_bar: HBoxContainer
var target_bar: HBoxContainer
var hand_bar: HBoxContainer
var items_bar: HBoxContainer
var action_bar: HBoxContainer
var suit_pick_bar: HBoxContainer
var slam_btn: Button
var cancel_btn: Button
var draw_btn: Button
var parry_panel: PanelContainer
var parry_title_lbl: Label
var parry_timer_lbl: Label
var parry_btns_box: HBoxContainer
var ghost_panel: PanelContainer
var ghost_cd_lbl: Label
var victory_panel: PanelContainer
var victory_lbl: Label
var victory_stats_lbl: Label
var rematch_status_lbl: Label
var rematch_btn: Button
var lobby_keep_btn: Button
var _rematch_voted: bool = false
var _rematch_pulse_t: float = 0.0
var _rematch_other_waiting: bool = false

var tavern_env: TavernBuilder = null
var hovered_tavern_prop: String = ""
var _local_deck_root: Node3D = null
var _local_deck_lbl: Label3D = null
var _built_my_seat: int = -1

# Campaign-parity FPP 3D hand, tabletop OP items & Campaign HUD
var player_hand_anchor: Node3D
var player_card_nodes: Array[Node3D] = []
var player_glove_left_mesh: Node3D
var player_glove_right_mesh: Node3D
var mp_items_rack_root: Node3D
var mp_item_3d_nodes: Dictionary = {}
var mp_item_uses: Dictionary = {}
var _mp_intro_showcase_done: bool = false
var _mp_item_anim_lock_until_ms: int = 0
var _mp_item_rebuild_pending: bool = false
var hovered_card_idx: int = -1
var hovered_item_id: String = ""
var hovered_item_uid: String = ""
var hovered_draw_deck: bool = false
var _last_local_hp: int = 120
var _hover_cache_key: String = ""
var _freelook_enabled: bool = true
var _freelook_sensitivity: float = 1.0
var freelook_badge_panel: PanelContainer = null
var freelook_badge_lbl: Label = null
var combat_log_panel: PanelContainer = null
var combat_log_rtl: RichTextLabel = null
var combat_log_toggle_btn: Button = null
var _combat_log_lines: Array[String] = []

var player_hp_heart: Control
var turn_banner_grp: Control
var turn_banner_lbl: Label
var turn_timer_panel: PanelContainer
var turn_timer_lbl: Label
var turn_timer_bar: ColorRect
var bankai_fx: BankaiFxScript
var bankai_seal_panel: PanelContainer
var bankai_seal_lbl: Label
var _mp_turn_timer_left: float = 35.0
var _mp_turn_timer_max: float = 35.0
var _mp_last_tick_sec: int = -1
var bottom_left_status_pill: PanelContainer
var status_cards_coins_lbl: Label
var target_plaques_box: VBoxContainer
var hover_inspect_panel: PanelContainer
var hover_inspect_title: Label
var hover_inspect_sub: Label
var hover_inspect_desc: Label
var suit_pick_modal: PanelContainer
var _pending_wild_play_indices: Array[int] = []
var _last_mp_round_num: int = -1
var round_transition_overlay: Control = null
var round_transition_ribbon: PanelContainer = null
var round_transition_title_lbl: Label = null
var round_transition_sub_lbl: Label = null
var _round_transition_tween: Tween = null

var public_state: Dictionary = {}
var my_seat: int = 0
var my_hand: Array = []
var my_items: Array = []
var selected_indices: Array[int] = []
var selected_target: int = 1
var chosen_wild_suit: String = "CERVEN"
var local_parry_left: float = 0.0
var look_yaw: float = 0.0
var look_pitch: float = 0.0
var _mp_cursor_pos: Vector2 = Vector2(-1.0, -1.0)
var _mp_anim_t: float = 0.0
var _font_display: Font = null
var _font_body: Font = null
var top_down_manual: bool = false
var _top_down_auto_timer: float = 0.0
var _cam_blend: float = 0.0

var seat_nodes: Dictionary = {} # seat_idx -> {root, avatar, hand_grp, deck_mesh, sword, turn_ring, turn_light, portrait, lbl, hit_area}
var _mp_candle_lights: Array[OmniLight3D] = []
var _built_seat_count: int = -1
var _discard_visual_count: int = 0
var _toast_msg: String = ""
var _toast_timer: float = 0.0
var _rm_listener: Callable = Callable()
var _hitstop_token: int = 0
var _active_prop_tweens: Array[Dictionary] = []
var _active_lightweight_slams: Array[Dictionary] = []
var _presentation_director: CombatPresentationDirector = null


func configure(network_node: Node, muted: bool = false, vol_pct: int = 85) -> void:
	mp_net = network_node
	battle_audio_muted = muted
	battle_audio_pct = vol_pct


func _ready() -> void:
	cam_spring = CamSpring.new()
	var opts := Catalog.load_options()
	_freelook_enabled = bool(opts.get("mp_freelook_enabled", true))
	_freelook_sensitivity = clampf(float(opts.get("mp_freelook_sensitivity", 1.0)), 0.4, 2.0)
	if mp_net != null:
		my_seat = int(mp_net.my_seat_idx)
	_ensure_fonts()
	_build_3d_tavern()
	_setup_mp_fpp_hand()
	_build_hud()
	_rm_listener = Callable(self, "_on_reduced_motion_changed")
	UiMotion.register_reduced_motion_listener(_rm_listener)
	_ensure_presentation_director()
	if UiMotion.is_reduced_motion():
		_apply_reduced_motion_canonical_state()
	var ge := get_node_or_null("/root/GameEvents")
	if ge != null and ge.has_signal("language_changed"):
		ge.connect("language_changed", Callable(self, "_refresh_localized_hud"))
	if mp_net != null:
		mp_net.public_state_received.connect(_on_public_state)
		mp_net.private_hand_received.connect(_on_private_hand)
		mp_net.vfx_event_received.connect(_on_vfx_event)
		mp_net.match_ended.connect(_on_match_ended)
		if mp_net.has_signal("rematch_state_updated"):
			mp_net.rematch_state_updated.connect(_on_rematch_state_updated)
		if mp_net.has_signal("emote_received"):
			mp_net.emote_received.connect(_on_emote_received)
		if mp_net.has_signal("ping_updated"):
			mp_net.ping_updated.connect(_on_ping_updated)
		if not mp_net.last_public_state.is_empty():
			_on_public_state(mp_net.last_public_state)
		if not mp_net.last_private_packet.is_empty():
			var lp: Dictionary = mp_net.last_private_packet
			_on_private_hand(int(lp["seat"]), lp["hand"], lp["items"], lp["meta"])


func _refresh_localized_hud(_new_lang: String = "") -> void:
	LialoTheme.refresh_font_fallbacks(LialoI18n.get_language())
	_ensure_fonts()
	var exit_btn := hud_root.find_child("MpLeaveBtn", true, false) as Button if is_instance_valid(hud_root) else null
	if is_instance_valid(exit_btn):
		exit_btn.text = LialoI18n.tr_key("ui.mp_battle.leave_short", {}, "← Leave")
	if is_instance_valid(combat_log_toggle_btn):
		combat_log_toggle_btn.text = LialoI18n.tr_key("ui.mp_battle.log_btn", {}, "Log [L]")
	if is_instance_valid(cancel_btn):
		cancel_btn.text = LialoI18n.tr_key("ui.mp_battle.cancel", {}, "Cancel")
	if not public_state.is_empty():
		_on_public_state(public_state)
	else:
		_refresh_target_and_actions()


func _ensure_presentation_director() -> CombatPresentationDirector:
	if not is_instance_valid(_presentation_director):
		_presentation_director = CombatPresentationDirector.new()
		_presentation_director.name = "MpPresentationDirector"
		_presentation_director.configure("mp_battle", 1)
		add_child(_presentation_director)
	return _presentation_director


func get_presentation_director() -> CombatPresentationDirector:
	return _ensure_presentation_director()


func _exit_tree() -> void:
	if is_instance_valid(_presentation_director):
		_presentation_director.cancel_all("mp_scene_exit")
	if _rm_listener.is_valid():
		UiMotion.unregister_reduced_motion_listener(_rm_listener)
	_hitstop_token += 1
	Engine.time_scale = 1.0
	if is_instance_valid(woodcut_layer):
		woodcut_layer.queue_free()
	if is_instance_valid(hud_layer):
		hud_layer.queue_free()


func _on_reduced_motion_changed(enabled: bool) -> void:
	if enabled:
		_apply_reduced_motion_canonical_state()


func _apply_reduced_motion_canonical_state() -> void:
	cam_kick_shake = 0.0
	if cam_spring != null:
		cam_spring.reset()
	_hitstop_token += 1
	Engine.time_scale = 1.0
	if is_instance_valid(cam):
		var use_top_down := top_down_manual or (_top_down_auto_timer > 0.0)
		var blend := 1.0 if use_top_down else _cam_blend
		var base_pos := Vector3(0.0, 1.78, 1.48).lerp(Vector3(0.0, 2.68, 0.48), blend)
		var base_pitch := lerpf(-31.0, -74.0, blend)
		var base_fov := lerpf(70.0, 72.0, blend)
		cam.position = base_pos
		cam.rotation_degrees = Vector3(clampf(base_pitch + look_pitch, -84.0, -6.0), look_yaw, 0.0)
		cam.fov = base_fov
		cam.h_offset = 0.0
		cam.v_offset = 0.0
	for si_k in seat_nodes.keys():
		var sn: Dictionary = seat_nodes[si_k]
		var av := sn.get("avatar") as Node3D
		if is_instance_valid(av):
			MpAnim.cancel_seat_recoil(av)
		var presenter := _seat_presenter(int(si_k))
		if presenter != null:
			presenter.settle()
		var tl := sn.get("turn_light") as OmniLight3D
		if is_instance_valid(tl) and tl.visible:
			tl.light_energy = 0.78
	for cl in _mp_candle_lights:
		if is_instance_valid(cl):
			cl.light_energy = 0.54
	if tavern_env != null:
		tavern_env.chandelier_sway_boost = 0.0
		tavern_env.table_arcane_spin_boost = 0.0
		if is_instance_valid(tavern_env.tavern_chandelier):
			tavern_env.tavern_chandelier.rotation_degrees = Vector3.ZERO
		for wl_node in tavern_env.wall_lantern_roots:
			if is_instance_valid(wl_node):
				wl_node.rotation_degrees.z = 0.0
	if is_instance_valid(rematch_btn):
		rematch_btn.scale = Vector2.ONE
	if is_instance_valid(calligraphic_banner_grp):
		calligraphic_banner_grp.scale = Vector2.ONE
		if calligraphic_banner_grp.visible:
			calligraphic_banner_grp.modulate.a = 1.0
	if is_instance_valid(round_transition_ribbon):
		round_transition_ribbon.scale = Vector2.ONE
	for pe in _active_prop_tweens:
		var tw := pe.get("tween") as Tween
		if tw != null and tw.is_valid():
			tw.kill()
		var n := pe.get("node") as Node3D
		if is_instance_valid(n):
			n.position = pe.get("base_pos", n.position) as Vector3
			n.rotation_degrees = pe.get("base_rot", n.rotation_degrees) as Vector3
			n.scale = pe.get("base_scale", n.scale) as Vector3
	_active_prop_tweens.clear()
	for se in _active_lightweight_slams:
		var stw := se.get("tween") as Tween
		if stw != null and stw.is_valid():
			stw.kill()
		var cm := se.get("node") as Node3D
		if is_instance_valid(cm):
			cm.position = se.get("end_p", cm.position) as Vector3
			cm.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
			cm.scale = Vector3.ONE
			cm.queue_free()
	_active_lightweight_slams.clear()


func _process(delta: float) -> void:
	if not visible:
		return
	var rm := UiMotion.is_reduced_motion()
	if rm:
		cam_kick_shake = 0.0
		if cam_spring != null:
			cam_spring.reset()
	else:
		if cam_kick_shake > 0.0:
			cam_kick_shake = maxf(0.0, cam_kick_shake - delta * 2.2)
		cam_spring.step(delta)
	_mp_anim_t += delta

	var active_turn_seat := int(public_state.get("turn_seat", 0))
	var seats_arr: Array = public_state.get("seats", [])
	var my_pub := _get_pub_seat(my_seat)
	var i_am_alive := bool(my_pub.get("alive", true))
	var match_over := bool(public_state.get("match_over", false))
	var modal_open := (is_instance_valid(parry_panel) and parry_panel.visible) or (is_instance_valid(victory_panel) and victory_panel.visible) or (is_instance_valid(suit_pick_modal) and suit_pick_modal.visible)

	# Free camera look-around when >2 players & NOT your turn; smoothly return to static view on your turn!
	var allow_free_look := _freelook_enabled and (seats_arr.size() > 2) and (active_turn_seat != my_seat) and not modal_open and not match_over
	var tgt_yaw := 0.0
	var tgt_pitch := 0.0
	if allow_free_look:
		var vp := get_viewport()
		var vp_s := vp.get_visible_rect().size if vp != null else Vector2(1280, 720)
		if vp_s.x > 10.0 and vp_s.y > 10.0 and _mp_cursor_pos.x >= 0.0:
			var nx := clampf((_mp_cursor_pos.x / vp_s.x) * 2.0 - 1.0, -1.0, 1.0)
			var ny := clampf((_mp_cursor_pos.y / vp_s.y) * 2.0 - 1.0, -1.0, 1.0)
			tgt_yaw = clampf(-nx * 62.0 * _freelook_sensitivity, -78.0, 78.0)
			tgt_pitch = clampf(-ny * 24.0 * _freelook_sensitivity, -30.0, 30.0)
	if is_instance_valid(freelook_badge_panel):
		var banner_busy := is_instance_valid(calligraphic_banner_grp) and calligraphic_banner_grp.visible
		freelook_badge_panel.visible = allow_free_look and not banner_busy
		if allow_free_look and is_instance_valid(freelook_badge_lbl):
			freelook_badge_lbl.text = LialoI18n.tr_key("ui.mp_battle.freelook_badge", {}, "Free-Look (Mouse) [F]")
	var cam_rot_speed := 8.5 if allow_free_look else 14.0
	look_yaw = lerpf(look_yaw, tgt_yaw, clampf(delta * cam_rot_speed, 0.0, 1.0))
	look_pitch = lerpf(look_pitch, tgt_pitch, clampf(delta * cam_rot_speed, 0.0, 1.0))

	# Character poses (idle, turn, reactions, outcomes): one writer per seat, see CharacterPresenter.
	if is_instance_valid(_presentation_director):
		_presentation_director.tick_characters(delta, _mp_anim_t)
	for si_k in seat_nodes.keys():
		var sn: Dictionary = seat_nodes[si_k]
		var ph := float(int(si_k)) * 1.45
		var tl := sn.get("turn_light") as OmniLight3D
		if is_instance_valid(tl) and tl.visible:
			tl.light_energy = 0.78 if rm else (0.78 + sin(_mp_anim_t * 4.5 + ph) * 0.16)

	for ci in range(_mp_candle_lights.size()):
		var cl := _mp_candle_lights[ci]
		if is_instance_valid(cl):
			cl.light_energy = 0.54 if rm else (0.54 + sin(_mp_anim_t * 7.2 + float(ci) * 2.1) * 0.08 + cos(_mp_anim_t * 11.3 + float(ci)) * 0.05)

	if _top_down_auto_timer > 0.0:
		_top_down_auto_timer = maxf(0.0, _top_down_auto_timer - delta)
	var use_top_down := top_down_manual or (_top_down_auto_timer > 0.0)
	_cam_blend = lerpf(_cam_blend, 1.0 if use_top_down else 0.0, clampf(delta * 6.5, 0.0, 1.0))

	if tavern_env != null:
		var act_s := str(public_state.get("active_suit", "CERVEN"))
		if rm:
			tavern_env.chandelier_sway_boost = 0.0
			tavern_env.table_arcane_spin_boost = 0.0
			tavern_env.animate_ambient(delta, 0.0, act_s, (active_turn_seat == my_seat) and i_am_alive and not match_over, use_top_down)
			if is_instance_valid(tavern_env.tavern_chandelier):
				tavern_env.tavern_chandelier.rotation_degrees = Vector3.ZERO
			for wl_node in tavern_env.wall_lantern_roots:
				if is_instance_valid(wl_node):
					wl_node.rotation_degrees.z = 0.0
		else:
			tavern_env.animate_ambient(delta, _mp_anim_t, act_s, (active_turn_seat == my_seat) and i_am_alive and not match_over, use_top_down)

	if _rematch_other_waiting and is_instance_valid(rematch_btn) and is_instance_valid(victory_panel) and victory_panel.visible:
		if rm:
			rematch_btn.scale = Vector2.ONE
		else:
			_rematch_pulse_t += delta
			var sc := 1.0 + sin(_rematch_pulse_t * 5.0) * 0.04
			rematch_btn.pivot_offset = rematch_btn.size * 0.5
			rematch_btn.scale = Vector2(sc, sc)

	if is_instance_valid(cam):
		var base_pos := Vector3(0.0, 1.78, 1.48).lerp(Vector3(0.0, 2.68, 0.48), _cam_blend)
		var base_pitch := lerpf(-31.0, -74.0, _cam_blend)
		var base_fov := lerpf(70.0, 72.0, _cam_blend)
		if rm:
			cam.position = base_pos
			cam.rotation_degrees = Vector3(clampf(base_pitch + look_pitch, -84.0, -6.0), look_yaw, 0.0)
			cam.fov = base_fov
			cam.h_offset = 0.0
			cam.v_offset = 0.0
		else:
			var sh := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0.0) * cam_kick_shake * 0.025
			cam.position = base_pos + cam_spring.pos_offset + sh
			cam.rotation_degrees = Vector3(clampf(base_pitch + look_pitch + cam_spring.get_pitch_kick(), -84.0, -6.0), look_yaw, cam_spring.rot_offset_deg.z)
			cam.fov = base_fov + cam_spring.get_fov_kick()
			cam_spring.apply_to_camera(cam)

	# First-person 3D hand anchor & gloves matched cleanly to Campaign!
	if is_instance_valid(player_hand_anchor):
		var tuck_hand := use_top_down or (not i_am_alive) or match_over
		var tgt_hp := HAND_POS_TUCKED if tuck_hand else HAND_POS_UP
		var tgt_hr := HAND_ROT_TUCKED if tuck_hand else HAND_ROT_UP
		player_hand_anchor.position = player_hand_anchor.position.lerp(tgt_hp, clampf(10.5 * delta, 0.0, 1.0))
		player_hand_anchor.rotation_degrees = player_hand_anchor.rotation_degrees.lerp(tgt_hr, clampf(10.5 * delta, 0.0, 1.0))
		player_hand_anchor.visible = i_am_alive and not match_over
		if is_instance_valid(player_glove_left_mesh) and is_instance_valid(player_glove_right_mesh):
			var p_lx := -0.24
			var p_rx := 0.24
			if not player_card_nodes.is_empty():
				p_lx = clampf((player_card_nodes[0].get_meta("base_pos", Vector3(-0.16, 0.0, 0.0)) as Vector3).x - 0.095, -0.46, -0.18)
				p_rx = clampf((player_card_nodes[player_card_nodes.size() - 1].get_meta("base_pos", Vector3(0.16, 0.0, 0.0)) as Vector3).x + 0.095, 0.18, 0.46)
			var p_gy := -0.114 if not player_card_nodes.is_empty() else -0.24
			var bob_l := 0.0 if rm else sin(_mp_anim_t * 2.1) * 0.005
			var bob_r := 0.0 if rm else cos(_mp_anim_t * 2.1) * 0.005
			player_glove_left_mesh.position = player_glove_left_mesh.position.lerp(Vector3(p_lx, p_gy + bob_l, 0.014), clampf(10.0 * delta, 0.0, 1.0))
			player_glove_right_mesh.position = player_glove_right_mesh.position.lerp(Vector3(p_rx, p_gy + bob_r, 0.018), clampf(10.0 * delta, 0.0, 1.0))
			player_glove_left_mesh.visible = not player_card_nodes.is_empty()
			player_glove_right_mesh.visible = not player_card_nodes.is_empty()

	_update_seat_nameplates()

	# Raycast 3D hand cards, 3D OP items & local 3D deck + hover animations
	_update_mp_hover_and_cursor(delta, modal_open or match_over or (not i_am_alive))

	if local_parry_left > 0.0:
		local_parry_left = maxf(0.0, local_parry_left - delta)
		if is_instance_valid(parry_timer_lbl):
			parry_timer_lbl.text = LialoI18n.tr_key("ui.mp_battle.parry_timer", {"sec": "%.1f" % local_parry_left}, "%.1fs TO REACT!" % local_parry_left)

	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			var pub_b := str(public_state.get("banner", ""))
			if not pub_b.is_empty():
				_show_calligraphic_banner(pub_b, "", 1, 2.2)

	# Smooth local countdown for the 30-45s Turn Timer HUD pill
	if is_instance_valid(turn_timer_panel):
		var show_tt := (not match_over) and i_am_alive and (local_parry_left <= 0.0)
		turn_timer_panel.visible = show_tt
		if show_tt:
			_mp_turn_timer_left = maxf(0.0, _mp_turn_timer_left - delta)
			var frac := clampf(_mp_turn_timer_left / maxf(1.0, _mp_turn_timer_max), 0.0, 1.0)
			var sec_ceil := int(ceil(_mp_turn_timer_left))
			var is_my_t := (int(public_state.get("turn_seat", -1)) == my_seat)
			if is_instance_valid(turn_timer_lbl):
				turn_timer_lbl.text = LialoI18n.tr_key("ui.mp_battle.your_turn_timer", {"sec": sec_ceil}, "YOUR TURN: %ds" % sec_ceil) if is_my_t else LialoI18n.tr_key("ui.mp_battle.turn_timer", {"sec": sec_ceil}, "TURN: %ds" % sec_ceil)
			var bar_col := Color(0.96, 0.78, 0.26, 0.96)
			if _mp_turn_timer_left <= 10.0:
				var p := 0.55 + 0.45 * absf(sin(_mp_anim_t * 7.5))
				bar_col = Color(1.0, 0.22 * p, 0.20, 0.98)
				if is_my_t and sec_ceil > 0 and sec_ceil <= 5 and sec_ceil != _mp_last_tick_sec:
					_mp_last_tick_sec = sec_ceil
					play_sfx_requested.emit("btn_card_tick")
			elif _mp_turn_timer_left <= 15.0:
				bar_col = Color(1.0, 0.56, 0.18, 0.96)
			if is_instance_valid(turn_timer_lbl):
				turn_timer_lbl.add_theme_color_override("font_color", bar_col.lightened(0.22))
			if is_instance_valid(turn_timer_bar):
				turn_timer_bar.anchor_right = frac
				turn_timer_bar.color = bar_col

	# Aim local sword visually toward currently chosen target seat!
	if seat_nodes.has(my_seat) and seat_nodes.has(selected_target):
		var sw: Node3D = seat_nodes[my_seat].get("sword")
		var sroot: Node3D = seat_nodes[my_seat].get("root")
		if is_instance_valid(sw) and is_instance_valid(sroot):
			var tgt_pos := _seat_world_pos(selected_target, 1.05)
			var my_pos := sw.global_position
			var aim_vec := Vector3(tgt_pos.x - my_pos.x, 0.0, tgt_pos.z - my_pos.z)
			if aim_vec.length_squared() > 0.01:
				var desired_local_yaw := atan2(-aim_vec.x, -aim_vec.z) - sroot.rotation.y
				sw.rotation.y = lerp_angle(sw.rotation.y, desired_local_yaw, delta * 9.0)


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseMotion:
		_mp_cursor_pos = (event as InputEventMouseMotion).position
	elif event is InputEventKey:
		var k := event as InputEventKey
		if k.pressed and not k.echo and (k.keycode == KEY_TAB or k.keycode == KEY_SPACE):
			top_down_manual = not top_down_manual
			play_sfx_requested.emit("card_hover")
			var vp := get_viewport()
			if vp != null:
				vp.set_input_as_handled()
		elif k.pressed and not k.echo and k.keycode == KEY_F:
			_freelook_enabled = not _freelook_enabled
			play_sfx_requested.emit("card_hover")
			var vp_f := get_viewport()
			if vp_f != null:
				vp_f.set_input_as_handled()
		elif k.pressed and not k.echo and k.keycode == KEY_L:
			if is_instance_valid(combat_log_panel):
				combat_log_panel.visible = not combat_log_panel.visible
			play_sfx_requested.emit("ui_click")
			var vp_l := get_viewport()
			if vp_l != null:
				vp_l.set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey:
		var k := event as InputEventKey
		if k.pressed and not k.echo and k.keycode == KEY_ESCAPE:
			if is_instance_valid(suit_pick_modal) and suit_pick_modal.visible:
				suit_pick_modal.visible = false
				_pending_wild_play_indices.clear()
				var vp_s := get_viewport()
				if vp_s != null:
					vp_s.set_input_as_handled()
				return
			var modal_open := (is_instance_valid(parry_panel) and parry_panel.visible) or (is_instance_valid(victory_panel) and victory_panel.visible)
			if not modal_open:
				play_sfx_requested.emit("ui_click")
				open_options_requested.emit()
				var vp := get_viewport()
				if vp != null:
					vp.set_input_as_handled()
				return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if not mb.pressed:
			return
		var modal_open := (is_instance_valid(parry_panel) and parry_panel.visible) or (is_instance_valid(victory_panel) and victory_panel.visible) or (is_instance_valid(suit_pick_modal) and suit_pick_modal.visible)
		if modal_open:
			return
		var my_turn: bool = (int(public_state.get("turn_seat", -1)) == my_seat) and public_state.get("pending_parry", {}).is_empty() and bool(_get_pub_seat(my_seat).get("alive", true))
		if mb.button_index == MOUSE_BUTTON_RIGHT:
			if my_turn and not top_down_manual and hovered_card_idx >= 0 and hovered_card_idx < my_hand.size():
				_toggle_mp_stage_card(hovered_card_idx)
				var vp_r := get_viewport()
				if vp_r != null:
					vp_r.set_input_as_handled()
			return
		if mb.button_index == MOUSE_BUTTON_LEFT and is_instance_valid(cam):
			_mp_cursor_pos = mb.position
			if hovered_item_id != "" or hovered_item_uid != "":
				var u_key := hovered_item_uid if hovered_item_uid != "" else hovered_item_id
				var rem_u := maxi(0, MAX_MP_ITEM_USES - int(mp_item_uses.get(u_key, 0)))
				if my_turn and mp_net != null and rem_u > 0:
					play_sfx_requested.emit("prop_coins")
					mp_net.send_use_item(u_key, selected_target)
				return
			if hovered_draw_deck:
				if my_turn and mp_net != null:
					play_sfx_requested.emit("btn_wooden_slam")
					mp_net.send_draw_card()
				return
			if hovered_tavern_prop != "":
				_trigger_mp_tavern_prop(hovered_tavern_prop)
				return
			if hovered_card_idx >= 0 and hovered_card_idx < my_hand.size() and not top_down_manual:
				if my_turn:
					_handle_mp_card_left_click(hovered_card_idx)
				return
			_try_click_3d_seat(mb.position)


func _try_click_3d_seat(screen_pos: Vector2) -> void:
	var seats_arr: Array = public_state.get("seats", [])
	var best_seat := -1
	var best_dist := 95.0
	for s in seats_arr:
		var si := int(s["seat_idx"])
		if si == my_seat or not bool(s["alive"]):
			continue
		var wp := _seat_world_pos(si, 1.28) + Vector3(0.0, 0.35, 0.0)
		if cam.is_position_behind(wp):
			continue
		var sp := cam.unproject_position(wp)
		var d := sp.distance_to(screen_pos)
		if d < best_dist:
			best_dist = d
			best_seat = si
	if best_seat != -1:
		selected_target = best_seat
		play_sfx_requested.emit("card_hover")
		_refresh_target_and_actions()


# ---------------------------------------------------------------------------
# 3D Tavern Construction
# ---------------------------------------------------------------------------

func _build_3d_tavern() -> void:
	tavern_env = TavernBuilder.new()
	var vista_era := "stredovek"
	if mp_net != null:
		vista_era = str(mp_net.room_settings.get("vista_era", "stredovek"))
	else:
		vista_era = str(History.load_data().get("last_vista_era", "stredovek"))
	tavern_env.build(self, vista_era, Vector2(0.0, 0.0))
	if is_instance_valid(tavern_env.table_spot_light):
		tavern_env.table_spot_light.light_color = Color(1.0, 0.88, 0.68)
		tavern_env.table_spot_light.light_energy = 2.65
	_spawn_mp_table_candles()

	# Center Discard Anchor & Suit Indicator (Campaign-aligned)
	discard_pile_root = Node3D.new()
	discard_pile_root.position = Vector3(0.0, 0.820, 0.0)
	discard_pile_root.scale = Vector3(1.32, 1.32, 1.32)
	add_child(discard_pile_root)

	# Suit-reactive center discard ring on table felt
	discard_suit_ring = MeshInstance3D.new()
	var dtor := TorusMesh.new()
	dtor.inner_radius = 0.22
	dtor.outer_radius = 0.252
	dtor.rings = 32
	dtor.ring_segments = 10
	discard_suit_ring.mesh = dtor
	discard_suit_ring.position = Vector3(0.0, 0.824, 0.0)
	discard_suit_ring_mat = StandardMaterial3D.new()
	discard_suit_ring_mat.albedo_color = Color(0.66, 0.24, 0.22, 0.45)
	discard_suit_ring_mat.emission_enabled = true
	discard_suit_ring_mat.emission = Color(0.66, 0.24, 0.22)
	discard_suit_ring_mat.emission_energy_multiplier = 0.28
	discard_suit_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	discard_suit_ring.material_override = discard_suit_ring_mat
	add_child(discard_suit_ring)

	suit_beacon_lbl = Label3D.new()
	suit_beacon_lbl.position = Vector3(0.0, 0.84, -0.44)
	suit_beacon_lbl.rotation_degrees = Vector3(-78.0, 0.0, 0.0)
	suit_beacon_lbl.font_size = 24
	suit_beacon_lbl.outline_size = 6
	suit_beacon_lbl.pixel_size = 0.0020
	suit_beacon_lbl.text = "♥"
	add_child(suit_beacon_lbl)

	cam = Camera3D.new()
	cam.fov = 72.0
	cam.position = Vector3(0.0, 1.78, 1.48)
	cam.rotation_degrees = Vector3(-31.0, 0.0, 0.0)
	if tavern_env != null and tavern_env.env != null:
		cam.environment = tavern_env.env
	add_child(cam)
	cam.current = true

	# Matching Woodcut / PBR Post Shader Layer
	woodcut_layer = CanvasLayer.new()
	woodcut_layer.layer = 3
	var wc := ColorRect.new()
	wc.set_anchors_preset(Control.PRESET_FULL_RECT)
	wc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	woodcut_mat = ShaderMaterial.new()
	woodcut_mat.shader = WOODCUT_POST_SHADER
	var opts := Catalog.load_options()
	woodcut_mat.set_shader_parameter("print_mode", 3)
	if tavern_env != null:
		tavern_env.apply_shadow_quality(int(opts.get("shadow_quality", 2)))
	woodcut_mat.set_shader_parameter("edge_strength", 0.62)
	woodcut_mat.set_shader_parameter("hatch_strength", 0.38)
	woodcut_mat.set_shader_parameter("vignette_strength", 0.48)
	wc.material = woodcut_mat
	woodcut_layer.add_child(wc)
	add_child(woodcut_layer)


func apply_shadow_quality(sq: int) -> void:
	if tavern_env != null:
		tavern_env.apply_shadow_quality(sq)


func _seat_angle_rad(abs_seat: int) -> float:
	var seats_arr: Array = public_state.get("seats", [])
	var n := maxi(2, seats_arr.size())
	var rel := posmod(abs_seat - my_seat, n)
	if rel == 0:
		return 0.0
	if n == 2:
		return PI
	if n == 3:
		return 2.38 if rel == 1 else -2.38
	# N == 4 (pulled slightly back into far semicircle so side labels never clip viewport edges)
	if rel == 1: return 2.02
	if rel == 2: return PI
	return -2.02


func _seat_world_pos(abs_seat: int, radius: float = 1.05) -> Vector3:
	var ang := _seat_angle_rad(abs_seat)
	return global_position + Vector3(sin(ang) * radius, 0.822, cos(ang) * radius)


func _rebuild_seats_if_needed(seats_arr: Array) -> void:
	if _built_seat_count == seats_arr.size() and _built_my_seat == my_seat:
		return
	if is_instance_valid(_presentation_director):
		_presentation_director.clear_characters()
	for k in seat_nodes.keys():
		var rn: Node3D = seat_nodes[k].get("root")
		if is_instance_valid(rn):
			rn.queue_free()
	seat_nodes.clear()
	if is_instance_valid(_local_deck_root):
		_local_deck_root.queue_free()
		_local_deck_root = null
	_local_deck_lbl = null
	_built_seat_count = seats_arr.size()
	_built_my_seat = my_seat

	for s in seats_arr:
		var si := int(s["seat_idx"])
		var is_local := (si == my_seat)
		var ang := _seat_angle_rad(si)
		var seat_r := 1.06 if is_local else 1.22
		var pos_local := Vector3(sin(ang) * seat_r, 0.822, cos(ang) * seat_r)

		var sroot := Node3D.new()
		sroot.name = "MpSeat_%d" % si
		sroot.position = pos_local
		sroot.rotation.y = ang
		add_child(sroot)

		var scol: Color = s.get("color", Color(0.85, 0.68, 0.30))

		# Golden active-turn halo on table felt
		var ring := MeshInstance3D.new()
		var tor := TorusMesh.new(); tor.inner_radius = 0.23; tor.outer_radius = 0.275; tor.rings = 28; tor.ring_segments = 8
		ring.mesh = tor
		ring.position = Vector3(0.0, 0.009, 0.0)
		var ring_col := Color(1.0, 0.84, 0.24)
		ring.material_override = Toon.mat(ring_col, "", 0.0, Vector2.ONE, ring_col * 2.2)
		ring.visible = false
		sroot.add_child(ring)

		var turn_light: OmniLight3D = null
		if not is_local:
			turn_light = OmniLight3D.new()
			turn_light.position = Vector3(0.0, 0.76, 0.12)
			turn_light.light_color = Color(1.0, 0.82, 0.34)
			turn_light.omni_range = 1.65
			turn_light.light_energy = 0.85
			turn_light.visible = false
			sroot.add_child(turn_light)

		var char_id := str(s.get("character_id", ""))
		if char_id == "":
			char_id = str(Config.CHARACTERS[si % Config.CHARACTERS.size()]["id"])
		var deck_back_map := {
			"CHAR_GUILLOTINE": "res://assets/table/deck_back_obsidian.png",
			"CHAR_MONARCH": "res://assets/table/deck_back_stredovek.png",
			"CHAR_JESTER": "res://assets/table/deck_back_prohibicia.png",
			"CHAR_MISTBLADE": "res://assets/table/deck_back_astral.png",
		}
		var seat_back_p := str(deck_back_map.get(char_id, "res://assets/table/card_back.png"))

		var deck_m := MeshInstance3D.new()
		if is_local:
			# Campaign-parity local draw deck shoe on left side of table
			_local_deck_root = Node3D.new()
			_local_deck_root.name = "MpLocalDeckRoot"
			_local_deck_root.position = Vector3(-0.46, 0.815, 0.04)
			add_child(_local_deck_root)
			var deck_glb := tavern_env._load_glb_model("res://assets/models/deck_shoe.glb", true) if tavern_env != null else null
			if deck_glb != null:
				deck_glb.name = "DeckShoeGLB"
				var top_mat := Toon.pbr(Color(0.96, 0.94, 0.90), seat_back_p, 0.56, 0.04)
				tavern_env._apply_mat_by_mesh_name(deck_glb, {"decktopcard": top_mat})
				for d_ch in deck_glb.get_children():
					if d_ch is Node3D and "decktopcard" in str(d_ch.name).to_lower():
						d_ch.set_meta("no_batch", true)
				MeshBatchHelper.merge_static_meshes(deck_glb, true, "mp_deck_shoe_glb")
				_local_deck_root.add_child(deck_glb)
			var dbox := BoxMesh.new(); dbox.size = Vector3(0.18, 0.055, 0.26)
			deck_m.mesh = dbox
			deck_m.position = Vector3(0.0, 0.032, 0.0)
			deck_m.material_override = Toon.mat(Color(0.96, 0.94, 0.90), seat_back_p)
			deck_m.visible = (deck_glb == null)
			_local_deck_root.add_child(deck_m)
			_local_deck_lbl = Label3D.new()
			_local_deck_lbl.text = LialoI18n.tr_key("ui.mp_battle.deck", {}, "DECK")
			_local_deck_lbl.font = _font_display
			_local_deck_lbl.font_size = 18
			_local_deck_lbl.outline_size = 5
			_local_deck_lbl.pixel_size = 0.0016
			_local_deck_lbl.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
			_local_deck_lbl.position = Vector3(0.0, 0.074, 0.0)
			_local_deck_root.add_child(_local_deck_lbl)
			var da := Area3D.new()
			da.name = "MpDrawDeckArea"
			da.set_meta("mp_draw_deck", true)
			var dcs := CollisionShape3D.new()
			var dcol_box := BoxShape3D.new()
			dcol_box.size = Vector3(0.25, 0.14, 0.34)
			dcs.shape = dcol_box
			da.add_child(dcs)
			_local_deck_root.add_child(da)
		else:
			var dbox_opp := BoxMesh.new(); dbox_opp.size = Vector3(0.14, 0.055, 0.20)
			deck_m.mesh = dbox_opp
			deck_m.position = Vector3(0.28, 0.028, -0.06)
			deck_m.material_override = Toon.mat(Color(0.94, 0.92, 0.88), seat_back_p)
			sroot.add_child(deck_m)

		# Seat's Sculpted Blender PBR 3D Sword (Campaign right-hand table slot for local player)
		var sw_skin_id := str(s.get("sword_skin", "SWORD_RUNE"))
		var sw_skin := Catalog.get_sword_skin(sw_skin_id)
		var sword_p := RelicMesh.build_sword_3d_mesh(sw_skin_id, sw_skin)
		if sword_p == null:
			sword_p = Node3D.new()
			var blade_m := MeshInstance3D.new()
			var bm := BoxMesh.new(); bm.size = Vector3(0.034, 0.012, 0.44)
			blade_m.mesh = bm; blade_m.position = Vector3(0.0, 0.0, -0.22)
			blade_m.material_override = Toon.mat(sw_skin.get("col", Color(0.75, 0.82, 0.90)))
			sword_p.add_child(blade_m)
		else:
			sword_p.scale = Vector3(0.84, 0.84, 0.84) if is_local else Vector3(0.64, 0.64, 0.64)
		sword_p.position = Vector3(1.02, 0.0, -0.84) if is_local else Vector3(-0.30, 0.024, -0.04)
		sword_p.rotation_degrees = Vector3(0.0, 16.0 if is_local else -8.0, 0.0)
		sroot.add_child(sword_p)

		# IMPORTANT: Never instantiate an avatar mesh on my_seat! Keeps camera view 100% clear of hoods/helmets.
		var avatar := Node3D.new()
		avatar.name = "MpAvatar_%d" % si
		avatar.position = Vector3(0.0, 0.0, 0.28)
		avatar.rotation_degrees = Vector3(0.0, 180.0, 0.0)
		avatar.visible = not is_local
		if not is_local:
			var char_rig := _load_mp_character_glb(char_id, scol)
			avatar.add_child(char_rig)
		sroot.add_child(avatar)

		var torso_piv := avatar.find_child("TorsoPivot", true, false) as Node3D
		var head_piv := avatar.find_child("HeadPivot", true, false) as Node3D
		var arm_l_piv := avatar.find_child("ArmLPivot", true, false) as Node3D
		var arm_r_piv := avatar.find_child("ArmRPivot", true, false) as Node3D
		var hand_l_hold := avatar.find_child("HandLHold", true, false) as Node3D
		var hand_r_hold := avatar.find_child("HandRHold", true, false) as Node3D

		var hand_grp := Node3D.new()
		hand_grp.name = "MpHandGrip_%d" % si
		if is_instance_valid(hand_l_hold) and is_instance_valid(hand_r_hold):
			var mid_local := (avatar.to_local(hand_l_hold.global_position) + avatar.to_local(hand_r_hold.global_position)) * 0.5
			hand_grp.position = Vector3(-mid_local.x, mid_local.y + 0.04, 0.28 - mid_local.z)
		else:
			hand_grp.position = Vector3(0.0, 0.27, 0.04)
		sroot.add_child(hand_grp)

		var portrait_sp: Sprite3D = null
		if not is_local:
			var crest_tex := Toon.tex(seat_back_p)
			if crest_tex != null:
				var p_holder := Node3D.new()
				p_holder.position = Vector3(-0.30, 0.34, 0.24)
				p_holder.rotation_degrees = Vector3(0.0, 180.0, 0.0)
				sroot.add_child(p_holder)
				var frame_m := MeshInstance3D.new()
				var fb := BoxMesh.new()
				fb.size = Vector3(0.145, 0.195, 0.014)
				frame_m.mesh = fb
				frame_m.material_override = Toon.pbr(Color(0.76, 0.56, 0.22), "", 0.32, 0.72)
				p_holder.add_child(frame_m)
				portrait_sp = Sprite3D.new()
				portrait_sp.texture = crest_tex
				portrait_sp.pixel_size = 0.00024
				portrait_sp.position = Vector3(0.0, 0.0, 0.010)
				p_holder.add_child(portrait_sp)

		var crown_prop: MeshInstance3D = null
		if not is_local:
			crown_prop = MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.095; cm.bottom_radius = 0.068; cm.height = 0.065
			crown_prop.mesh = cm
			crown_prop.material_override = Toon.pbr(Color(1.0, 0.84, 0.22), "", 0.20, 0.90)
			crown_prop.position = Vector3(0.0, 0.67, 0.0)
			crown_prop.visible = false
			avatar.add_child(crown_prop)

		var lbl := Label3D.new()
		lbl.position = Vector3(0.0, 0.80, 0.14)
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.no_depth_test = true
		lbl.font_size = 18
		lbl.outline_size = 5
		lbl.pixel_size = 0.00142
		lbl.visible = not is_local
		sroot.add_child(lbl)

		seat_nodes[si] = {
			"root": sroot,
			"avatar": avatar,
			"crown_prop": crown_prop,
			"char_id": char_id,
			"torso_pivot": torso_piv,
			"torso_base_pos": torso_piv.position if is_instance_valid(torso_piv) else Vector3.ZERO,
			"torso_base_rot": torso_piv.rotation_degrees if is_instance_valid(torso_piv) else Vector3.ZERO,
			"head_pivot": head_piv,
			"head_base_rot": head_piv.rotation_degrees if is_instance_valid(head_piv) else Vector3.ZERO,
			"arm_l_pivot": arm_l_piv,
			"arm_r_pivot": arm_r_piv,
			"hand_l_hold": hand_l_hold,
			"hand_r_hold": hand_r_hold,
			"hand_grp": hand_grp,
			"deck_mesh": deck_m,
			"sword": sword_p,
			"turn_ring": ring,
			"turn_light": turn_light,
			"portrait": portrait_sp,
			"lbl": lbl,
		}
		_register_seat_character(si, char_id)


func _seat_actor_id(seat_idx: int) -> String:
	return "seat_%d" % seat_idx


func _seat_presenter(seat_idx: int) -> CharacterPresenter:
	if not is_instance_valid(_presentation_director):
		return null
	return _presentation_director.get_character(_seat_actor_id(seat_idx))


func _register_seat_character(seat_idx: int, char_id: String) -> void:
	var sn: Dictionary = seat_nodes[seat_idx]
	var presenter := CharacterPresenter.new(_seat_actor_id(seat_idx), char_id)
	presenter.bind_pivots(sn["torso_pivot"], sn["head_pivot"], sn["arm_l_pivot"], sn["arm_r_pivot"], null, null, MP_RIG_OPTIONS)
	# The avatar's position/rotation belong to MpAnimFx knockback; only its scale is presented here.
	presenter.bind_elimination_scale(sn["avatar"], MP_ELIMINATED_SCALE)
	presenter.on_state_changed = _on_seat_state_changed.bind(seat_idx)
	_ensure_presentation_director().register_character(presenter.actor_id, presenter)


## A newer state supersedes the knockback of the previous hit.
func _on_seat_state_changed(_presenter: CharacterPresenter, _previous: int, current: int, seat_idx: int) -> void:
	if current == CharacterState.State.HIT or current == CharacterState.State.DEFEAT:
		return
	if seat_nodes.has(seat_idx):
		var av := seat_nodes[seat_idx].get("avatar") as Node3D
		if is_instance_valid(av):
			MpAnim.cancel_seat_recoil(av)


func _play_seat_recoil(seat_idx: int, from_pos: Vector3, to_pos: Vector3, intensity: float) -> void:
	if not seat_nodes.has(seat_idx):
		return
	var presenter := _seat_presenter(seat_idx)
	if presenter != null and presenter.fsm.state == CharacterState.State.VICTORY:
		return
	var av := seat_nodes[seat_idx].get("avatar") as Node3D
	if is_instance_valid(av):
		MpAnim.play_seat_hit_recoil(av, from_pos, to_pos, intensity)


func _spawn_mp_table_candles() -> void:
	for old_c in _mp_candle_lights:
		if is_instance_valid(old_c):
			old_c.queue_free()
	_mp_candle_lights.clear()
	var old_batch := get_node_or_null("MpTableCandlesBatch")
	if is_instance_valid(old_batch):
		old_batch.queue_free()
	var batch := Node3D.new()
	batch.name = "MpTableCandlesBatch"
	add_child(batch)
	var wax_mat := Toon.mat(Color(0.92, 0.84, 0.66), "", 0.010)
	var wick_mat := StandardMaterial3D.new()
	wick_mat.albedo_color = Color(1.0, 0.78, 0.32)
	wick_mat.emission_enabled = true
	wick_mat.emission = Color(1.0, 0.66, 0.22)
	wick_mat.emission_energy_multiplier = 2.4
	var brass_mat := Toon.pbr(Color(0.72, 0.54, 0.22), "", 0.32, 0.75)
	for pos in [
		Vector3(-0.92, 0.825, -0.68),
		Vector3(0.92, 0.825, -0.68),
		Vector3(-0.88, 0.825, 0.56),
	]:
		var holder := Node3D.new()
		holder.position = pos
		batch.add_child(holder)
		var dish := MeshInstance3D.new()
		var dm := CylinderMesh.new(); dm.top_radius = 0.048; dm.bottom_radius = 0.056; dm.height = 0.016
		dish.mesh = dm; dish.material_override = brass_mat; dish.position.y = 0.008
		holder.add_child(dish)
		var cyl := MeshInstance3D.new()
		var cm := CylinderMesh.new(); cm.top_radius = 0.024; cm.bottom_radius = 0.028; cm.height = 0.11
		cyl.mesh = cm; cyl.material_override = wax_mat; cyl.position.y = 0.068
		holder.add_child(cyl)
		var flame := MeshInstance3D.new()
		var fm := SphereMesh.new(); fm.radius = 0.015; fm.height = 0.034
		flame.mesh = fm; flame.material_override = wick_mat; flame.position.y = 0.136
		holder.add_child(flame)
	MeshBatchHelper.merge_static_meshes(batch, false)
	for pos in [
		Vector3(-0.92, 0.825, -0.68),
		Vector3(0.92, 0.825, -0.68),
		Vector3(-0.88, 0.825, 0.56),
	]:
		var c_light := OmniLight3D.new()
		c_light.position = pos + Vector3(0.0, 0.16, 0.0)
		c_light.light_color = Color(1.0, 0.72, 0.28)
		c_light.light_energy = 0.26
		c_light.omni_range = 1.05
		c_light.shadow_enabled = false
		batch.add_child(c_light)
		_mp_candle_lights.append(c_light)


# ---------------------------------------------------------------------------
# HUD & Controls (MP Test Strip, Cards, Items, Parry, Ghost, Victory)
# ---------------------------------------------------------------------------

func _ensure_fonts() -> void:
	_font_display = LialoTheme.display_font()
	_font_body = LialoTheme.body_font()


func _mp_suit_label(suit_id: String, fallback_name: String) -> String:
	var sk := suit_id.strip_edges().to_upper()
	var k := "hearts" if sk == "CERVEN" else ("leaves" if (sk == "ZELEN" or sk == "LISTY") else ("acorns" if sk == "ZALUD" else "bells"))
	return LialoI18n.tr_key("ui.cards.suit." + k, {}, fallback_name)


func _apply_font(ctrl: Control, is_display: bool = false) -> void:
	var f := _font_display if is_display else _font_body
	if f != null:
		ctrl.add_theme_font_override("font", f)


func _make_tavern_panel_sb(bg: Color, border: Color, border_w: int = 2, radius: int = 12, pad: int = 12) -> StyleBoxFlat:
	var sb := LialoTheme.make_panel_style(bg, border, border_w, radius, pad, maxi(6, pad - 4))
	sb.border_width_bottom = border_w + 2
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
	sb.shadow_size = 10
	sb.shadow_offset = Vector2(0, 4)
	return sb


func _style_tavern_btn(btn: Button, bg: Color, border: Color, is_display: bool = false, radius: int = 9) -> void:
	_apply_font(btn, is_display)
	var sb_n := _make_tavern_panel_sb(bg, border, 2, radius, 12)
	sb_n.content_margin_top = 6
	sb_n.content_margin_bottom = 7
	var sb_h := _make_tavern_panel_sb(bg.lightened(0.16), border.lightened(0.24), 2, radius, 12)
	sb_h.content_margin_top = 6
	sb_h.content_margin_bottom = 7
	var sb_p := _make_tavern_panel_sb(bg.darkened(0.20), border, 2, radius, 12)
	sb_p.border_width_top = 1
	sb_p.border_width_bottom = 2
	sb_p.content_margin_top = 8
	sb_p.content_margin_bottom = 5
	var sb_d := _make_tavern_panel_sb(Color(0.08, 0.07, 0.06, 0.72), Color(0.32, 0.26, 0.18, 0.45), 1, radius, 12)
	sb_d.content_margin_top = 6
	sb_d.content_margin_bottom = 7
	btn.add_theme_stylebox_override("normal", sb_n)
	btn.add_theme_stylebox_override("hover", sb_h)
	btn.add_theme_stylebox_override("pressed", sb_p)
	btn.add_theme_stylebox_override("disabled", sb_d)
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	btn.add_theme_color_override("font_color", Color(0.96, 0.90, 0.76))
	btn.add_theme_color_override("font_hover_color", Color(1.0, 0.95, 0.80))
	btn.add_theme_color_override("font_pressed_color", Color(1.0, 0.92, 0.56))
	btn.add_theme_color_override("font_disabled_color", Color(0.52, 0.48, 0.42, 0.7))


func _build_hud() -> void:
	hud_layer = CanvasLayer.new()
	hud_layer.layer = 5
	hud_root = Control.new()
	hud_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_layer.add_child(hud_root)

	# Hidden container keeping legacy compatibility nodes alive without cluttering the Campaign HUD
	var legacy_hidden := Control.new()
	legacy_hidden.visible = false
	legacy_hidden.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(legacy_hidden)
	target_bar = HBoxContainer.new()
	items_bar = HBoxContainer.new()
	suit_pick_bar = HBoxContainer.new()
	hand_bar = HBoxContainer.new()
	action_bar = HBoxContainer.new()
	for lc in [target_bar, items_bar, suit_pick_bar, hand_bar, action_bar]:
		legacy_hidden.add_child(lc)

	# Top-Left: Campaign Heartbeat HP Plaque
	player_hp_heart = HeartbeatHpScript.new()
	player_hp_heart.position = Vector2(18, 16)
	player_hp_heart.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(player_hp_heart)
	player_hp_heart.call("setup", _font_display, false, false)

	# Top-Center Compact Status Strip + Banner (Matches Campaign top strip cleanly)
	var top_panel := PanelContainer.new()
	top_panel.name = "MpTopStatusPanel"
	_mp_top_panel = top_panel
	top_panel.anchor_left = 0.5; top_panel.anchor_right = 0.5
	top_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	top_panel.offset_left = -250; top_panel.offset_right = 250; top_panel.offset_top = 12; top_panel.offset_bottom = 54
	top_panel.add_theme_stylebox_override("panel", _make_tavern_panel_sb(Color(0.08, 0.06, 0.045, 0.90), Color(0.72, 0.54, 0.24, 0.82), 2, 10, 8))
	hud_root.add_child(top_panel)

	var top_hb := HBoxContainer.new()
	top_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	top_hb.add_theme_constant_override("separation", 12)
	top_panel.add_child(top_hb)

	status_info_lbl = Label.new()
	status_info_lbl.text = "%s  •  R1" % _mp_suit_label("CERVEN", "Hearts")
	_apply_font(status_info_lbl, true)
	status_info_lbl.add_theme_color_override("font_color", Color(0.98, 0.90, 0.68))
	status_info_lbl.add_theme_font_size_override("font_size", 15)
	top_hb.add_child(status_info_lbl)

	turn_strip_box = HBoxContainer.new()
	turn_strip_box.add_theme_constant_override("separation", 8)
	top_hb.add_child(turn_strip_box)

	mode_badge_lbl = Label.new()
	mode_badge_lbl.text = ""
	mode_badge_lbl.visible = false
	_apply_font(mode_badge_lbl, true)
	mode_badge_lbl.add_theme_color_override("font_color", Color(1.0, 0.84, 0.34))
	mode_badge_lbl.add_theme_font_size_override("font_size", 12)
	top_hb.add_child(mode_badge_lbl)

	ping_lbl = Label.new()
	ping_lbl.text = "HOST" if (mp_net != null and bool(mp_net.get("is_host"))) else "-- ms"
	_apply_font(ping_lbl, false)
	ping_lbl.add_theme_color_override("font_color", Color(0.68, 0.92, 0.68))
	ping_lbl.add_theme_font_size_override("font_size", 11)
	top_hb.add_child(ping_lbl)

	secret_obj_pill = PanelContainer.new()
	secret_obj_pill.anchor_left = 0.0; secret_obj_pill.anchor_right = 0.0
	secret_obj_pill.anchor_top = 0.0; secret_obj_pill.anchor_bottom = 0.0
	secret_obj_pill.offset_left = 18; secret_obj_pill.offset_right = 310
	secret_obj_pill.offset_top = 128; secret_obj_pill.offset_bottom = 176
	secret_obj_pill.visible = false
	secret_obj_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	secret_obj_pill.add_theme_stylebox_override("panel", _make_tavern_panel_sb(Color(0.08, 0.06, 0.05, 0.90), Color(0.74, 0.56, 0.28, 0.86), 1, 8, 8))
	hud_root.add_child(secret_obj_pill)
	secret_obj_lbl = Label.new()
	secret_obj_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	secret_obj_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apply_font(secret_obj_lbl, false)
	secret_obj_lbl.add_theme_color_override("font_color", Color(0.95, 0.88, 0.72))
	secret_obj_lbl.add_theme_font_size_override("font_size", 11)
	secret_obj_pill.add_child(secret_obj_lbl)

	_emote_toggle_btn = Button.new()
	_emote_toggle_btn.text = LialoI18n.tr_key("ui.mp_battle.emote_btn", {}, "✦ Emote")
	_emote_toggle_btn.custom_minimum_size = Vector2(78, 28)
	_emote_toggle_btn.anchor_left = 0.0; _emote_toggle_btn.anchor_right = 0.0
	_emote_toggle_btn.anchor_top = 1.0; _emote_toggle_btn.anchor_bottom = 1.0
	_emote_toggle_btn.offset_left = 256; _emote_toggle_btn.offset_right = 342
	_emote_toggle_btn.offset_top = -190; _emote_toggle_btn.offset_bottom = -158
	_style_tavern_btn(_emote_toggle_btn, Color(0.14, 0.11, 0.08, 0.94), Color(0.84, 0.66, 0.28, 0.88), false, 8)
	_emote_toggle_btn.pressed.connect(func():
		if is_instance_valid(_emote_wheel_bar):
			_emote_wheel_bar.visible = not _emote_wheel_bar.visible
	)
	hud_root.add_child(_emote_toggle_btn)

	_emote_wheel_bar = HBoxContainer.new()
	_emote_wheel_bar.anchor_left = 0.0; _emote_wheel_bar.anchor_right = 0.0
	_emote_wheel_bar.anchor_top = 1.0; _emote_wheel_bar.anchor_bottom = 1.0
	_emote_wheel_bar.offset_left = 348; _emote_wheel_bar.offset_right = 850
	_emote_wheel_bar.offset_top = -190; _emote_wheel_bar.offset_bottom = -158
	_emote_wheel_bar.add_theme_constant_override("separation", 4)
	_emote_wheel_bar.visible = false
	hud_root.add_child(_emote_wheel_bar)
	var em_lang := LialoI18n.get_language()
	for em in Config.EMOTES:
		var eb := Button.new()
		var cap_id := str(em["id"])
		var em_txt := LialoI18n.tr_field(em, "en", "cs", em_lang)
		if em_txt.is_empty():
			em_txt = cap_id
		eb.text = "%s %s" % [str(em.get("icon_txt", "")), em_txt.substr(0, 12)]
		eb.custom_minimum_size = Vector2(76, 28)
		_style_tavern_btn(eb, Color(0.12, 0.10, 0.08, 0.96), Color(0.76, 0.58, 0.28, 0.84), false, 6)
		eb.pressed.connect(func():
			_emote_wheel_bar.visible = false
			if mp_net != null and mp_net.has_method("send_emote"):
				mp_net.send_emote(cap_id)
		)
		_emote_wheel_bar.add_child(eb)

	# Open Calligraphic / Ink Animated Score & Combo Banner (frameless, no static black box)
	calligraphic_banner_grp = Control.new()
	calligraphic_banner_grp.anchor_left = 0.5; calligraphic_banner_grp.anchor_right = 0.5
	calligraphic_banner_grp.anchor_top = 0.0; calligraphic_banner_grp.anchor_bottom = 0.0
	calligraphic_banner_grp.offset_left = -340; calligraphic_banner_grp.offset_right = 340
	calligraphic_banner_grp.offset_top = 148; calligraphic_banner_grp.offset_bottom = 222
	calligraphic_banner_grp.pivot_offset = Vector2(340, 37)
	calligraphic_banner_grp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	calligraphic_banner_grp.visible = false
	calligraphic_banner_grp.modulate.a = 0.0
	hud_root.add_child(calligraphic_banner_grp)

	calligraphic_ornament_ctrl = Control.new()
	calligraphic_ornament_ctrl.set_anchors_preset(Control.PRESET_FULL_RECT)
	calligraphic_ornament_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	calligraphic_ornament_ctrl.draw.connect(_draw_calligraphic_banner_ornament)
	calligraphic_banner_grp.add_child(calligraphic_ornament_ctrl)

	center_banner_lbl = Label.new()
	center_banner_lbl.position = Vector2(16, 4)
	center_banner_lbl.size = Vector2(648, 38)
	center_banner_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center_banner_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_apply_font(center_banner_lbl, true)
	center_banner_lbl.add_theme_font_size_override("font_size", 24)
	center_banner_lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.64))
	center_banner_lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.01, 0.02, 0.98))
	center_banner_lbl.add_theme_constant_override("outline_size", 10)
	center_banner_lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.90))
	center_banner_lbl.add_theme_constant_override("shadow_offset_x", 2)
	center_banner_lbl.add_theme_constant_override("shadow_offset_y", 4)
	center_banner_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	calligraphic_banner_grp.add_child(center_banner_lbl)

	center_banner_sub_lbl = Label.new()
	center_banner_sub_lbl.position = Vector2(16, 42)
	center_banner_sub_lbl.size = Vector2(648, 22)
	center_banner_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center_banner_sub_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_apply_font(center_banner_sub_lbl, false)
	center_banner_sub_lbl.add_theme_font_size_override("font_size", 13)
	center_banner_sub_lbl.add_theme_color_override("font_color", Color(0.95, 0.88, 0.72))
	center_banner_sub_lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.01, 0.02, 0.95))
	center_banner_sub_lbl.add_theme_constant_override("outline_size", 6)
	center_banner_sub_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	calligraphic_banner_grp.add_child(center_banner_sub_lbl)

	# Top-Right: Clickable Rival Duelist Plaques (Pick target cleanly!)
	target_plaques_box = VBoxContainer.new()
	target_plaques_box.anchor_left = 1.0; target_plaques_box.anchor_right = 1.0
	target_plaques_box.offset_left = -318; target_plaques_box.offset_right = -16
	target_plaques_box.offset_top = 14; target_plaques_box.offset_bottom = 260
	target_plaques_box.add_theme_constant_override("separation", 6)
	hud_root.add_child(target_plaques_box)

	# Bottom-Left: Exact Campaign Stack (Turn Banner -> Cards · Gold -> Leave & Draw)
	turn_banner_grp = PanelContainer.new()
	turn_banner_grp.anchor_left = 0.0; turn_banner_grp.anchor_top = 1.0
	turn_banner_grp.anchor_right = 0.0; turn_banner_grp.anchor_bottom = 1.0
	turn_banner_grp.offset_left = 18; turn_banner_grp.offset_top = -152
	turn_banner_grp.offset_right = 388; turn_banner_grp.offset_bottom = -96
	(turn_banner_grp as PanelContainer).add_theme_stylebox_override("panel", _make_tavern_panel_sb(Color(0.10, 0.07, 0.05, 0.94), Color(0.92, 0.72, 0.28, 0.92), 2, 10, 8))
	turn_banner_grp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(turn_banner_grp)

	turn_banner_lbl = Label.new()
	turn_banner_lbl.text = LialoI18n.tr_key("ui.mp_battle.your_turn", {}, "YOUR TURN")
	turn_banner_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	turn_banner_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_apply_font(turn_banner_lbl, true)
	turn_banner_lbl.add_theme_font_size_override("font_size", 18)
	turn_banner_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.42))
	turn_banner_grp.add_child(turn_banner_lbl)

	# Diegetic Turn Timer Pill directly above the turn banner (30-45s countdown + urgency bar)
	turn_timer_panel = PanelContainer.new()
	turn_timer_panel.anchor_left = 0.0; turn_timer_panel.anchor_top = 1.0
	turn_timer_panel.anchor_right = 0.0; turn_timer_panel.anchor_bottom = 1.0
	turn_timer_panel.offset_left = 18; turn_timer_panel.offset_top = -194
	turn_timer_panel.offset_right = 248; turn_timer_panel.offset_bottom = -156
	turn_timer_panel.add_theme_stylebox_override("panel", _make_tavern_panel_sb(Color(0.08, 0.06, 0.045, 0.92), Color(0.92, 0.74, 0.28, 0.88), 2, 8, 5))
	turn_timer_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(turn_timer_panel)

	var tt_vb := VBoxContainer.new()
	tt_vb.add_theme_constant_override("separation", 3)
	turn_timer_panel.add_child(tt_vb)

	var tt_hb := HBoxContainer.new()
	tt_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	tt_hb.add_theme_constant_override("separation", 6)
	tt_vb.add_child(tt_hb)
	tt_hb.add_child(Icons.make_icon_rect("hourglass", 14, Color(1.0, 0.90, 0.48)))

	turn_timer_lbl = Label.new()
	turn_timer_lbl.text = "35s"
	turn_timer_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_apply_font(turn_timer_lbl, true)
	turn_timer_lbl.add_theme_font_size_override("font_size", 14)
	turn_timer_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.48))
	tt_hb.add_child(turn_timer_lbl)

	var tt_bar_bg := ColorRect.new()
	tt_bar_bg.custom_minimum_size = Vector2(204, 6)
	tt_bar_bg.color = Color(0.16, 0.12, 0.09, 0.92)
	tt_vb.add_child(tt_bar_bg)

	turn_timer_bar = ColorRect.new()
	turn_timer_bar.anchor_left = 0.0; turn_timer_bar.anchor_top = 0.0
	turn_timer_bar.anchor_right = 1.0; turn_timer_bar.anchor_bottom = 1.0
	turn_timer_bar.color = Color(0.96, 0.78, 0.26, 0.96)
	tt_bar_bg.add_child(turn_timer_bar)

	# 4-Card Grand Seal Awakening FX (hidden from bottom-left HUD to keep HUD clean)
	bankai_seal_panel = PanelContainer.new()
	bankai_seal_panel.visible = false
	bankai_seal_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(bankai_seal_panel)

	bankai_seal_lbl = Label.new()
	bankai_seal_lbl.text = LialoI18n.tr_key("ui.mp_battle.grand_seal", {"done": 0, "max": 4}, "GRAND SEAL: 0 / 4")
	bankai_seal_lbl.visible = false
	bankai_seal_panel.add_child(bankai_seal_lbl)

	if not is_instance_valid(bankai_fx):
		bankai_fx = BankaiFxScript.new()
		add_child(bankai_fx)

	bottom_left_status_pill = PanelContainer.new()
	bottom_left_status_pill.anchor_left = 0.0; bottom_left_status_pill.anchor_top = 1.0
	bottom_left_status_pill.anchor_right = 0.0; bottom_left_status_pill.anchor_bottom = 1.0
	bottom_left_status_pill.offset_left = 18; bottom_left_status_pill.offset_top = -90
	bottom_left_status_pill.offset_right = 248; bottom_left_status_pill.offset_bottom = -54
	bottom_left_status_pill.add_theme_stylebox_override("panel", _make_tavern_panel_sb(Color(0.08, 0.06, 0.045, 0.92), Color(0.68, 0.52, 0.24, 0.84), 2, 8, 6))
	bottom_left_status_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(bottom_left_status_pill)

	var bl_hb := HBoxContainer.new()
	bl_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	bl_hb.add_theme_constant_override("separation", 6)
	bottom_left_status_pill.add_child(bl_hb)
	bl_hb.add_child(Icons.make_icon_rect("coin", 14, Color(0.98, 0.84, 0.36)))

	status_cards_coins_lbl = Label.new()
	status_cards_coins_lbl.text = LialoI18n.tr_key("ui.mp_battle.cards_coins", {"cards": 0, "gold": 25}, "Cards: 0  ·  25g")
	status_cards_coins_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_cards_coins_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_apply_font(status_cards_coins_lbl, true)
	status_cards_coins_lbl.add_theme_font_size_override("font_size", 14)
	status_cards_coins_lbl.add_theme_color_override("font_color", Color(0.96, 0.88, 0.68))
	bl_hb.add_child(status_cards_coins_lbl)

	var exit_btn := Button.new()
	exit_btn.name = "MpLeaveBtn"
	exit_btn.text = LialoI18n.tr_key("ui.mp_battle.leave_short", {}, "← Leave")
	exit_btn.anchor_left = 0.0; exit_btn.anchor_top = 1.0
	exit_btn.anchor_right = 0.0; exit_btn.anchor_bottom = 1.0
	exit_btn.offset_left = 18; exit_btn.offset_top = -48
	exit_btn.offset_right = 118; exit_btn.offset_bottom = -12
	_style_tavern_btn(exit_btn, Color(0.24, 0.11, 0.09, 0.95), Color(0.78, 0.40, 0.26, 0.88), true, 8)
	exit_btn.pressed.connect(func(): exit_mp_requested.emit())
	hud_root.add_child(exit_btn)

	draw_btn = Button.new()
	draw_btn.name = "MpDrawBtn"
	draw_btn.text = LialoI18n.tr_key("ui.mp_battle.draw", {}, "DRAW")
	Icons.apply_button_icon(draw_btn, "cards", 15)
	draw_btn.anchor_left = 0.0; draw_btn.anchor_top = 1.0
	draw_btn.anchor_right = 0.0; draw_btn.anchor_bottom = 1.0
	draw_btn.offset_left = 126; draw_btn.offset_top = -48
	draw_btn.offset_right = 290; draw_btn.offset_bottom = -12
	draw_btn.add_theme_font_size_override("font_size", 14)
	_style_tavern_btn(draw_btn, Color(0.15, 0.13, 0.10, 0.95), Color(0.68, 0.54, 0.28, 0.88), true, 8)
	draw_btn.pressed.connect(func():
		play_sfx_requested.emit("btn_wooden_slam")
		if mp_net:
			mp_net.send_draw_card()
	)
	hud_root.add_child(draw_btn)

	# Bottom-Center Compact Staged Combo SLAM Pill + Contextual Cancel (only shown when cards are right-click staged!)
	slam_btn = Button.new()
	slam_btn.anchor_left = 0.5; slam_btn.anchor_right = 0.5
	slam_btn.anchor_top = 1.0; slam_btn.anchor_bottom = 1.0
	slam_btn.offset_left = -170; slam_btn.offset_right = 50
	slam_btn.offset_top = -56; slam_btn.offset_bottom = -14
	slam_btn.text = LialoI18n.tr_key("ui.mp_battle.slam_count", {"count": 0}, "SLAM (0)")
	Icons.apply_button_icon(slam_btn, "sword", 15)
	slam_btn.visible = false
	slam_btn.add_theme_font_size_override("font_size", 15)
	_style_tavern_btn(slam_btn, Color(0.32, 0.14, 0.08, 0.96), Color(0.94, 0.72, 0.24, 0.94), true, 10)
	slam_btn.pressed.connect(_on_slam_pressed)
	hud_root.add_child(slam_btn)

	cancel_btn = Button.new()
	cancel_btn.name = "MpCancelSelectionBtn"
	cancel_btn.anchor_left = 0.5; cancel_btn.anchor_right = 0.5
	cancel_btn.anchor_top = 1.0; cancel_btn.anchor_bottom = 1.0
	cancel_btn.offset_left = 60; cancel_btn.offset_right = 170
	cancel_btn.offset_top = -56; cancel_btn.offset_bottom = -14
	cancel_btn.text = LialoI18n.tr_key("ui.mp_battle.cancel", {}, "Cancel")
	Icons.apply_button_icon(cancel_btn, "cross", 14)
	cancel_btn.visible = false
	cancel_btn.add_theme_font_size_override("font_size", 14)
	_style_tavern_btn(cancel_btn, Color(0.20, 0.10, 0.09, 0.95), Color(0.76, 0.38, 0.30, 0.88), false, 10)
	cancel_btn.pressed.connect(func():
		selected_indices.clear()
		play_sfx_requested.emit("ui_click")
		_rebuild_local_hand_ui()
		_refresh_target_and_actions()
	)
	hud_root.add_child(cancel_btn)

	# Bottom-Right Hover Inspect Panel (Campaign parity!)
	hover_inspect_panel = PanelContainer.new()
	hover_inspect_panel.anchor_left = 1.0; hover_inspect_panel.anchor_top = 1.0
	hover_inspect_panel.anchor_right = 1.0; hover_inspect_panel.anchor_bottom = 1.0
	hover_inspect_panel.offset_left = -336; hover_inspect_panel.offset_top = -156
	hover_inspect_panel.offset_right = -16; hover_inspect_panel.offset_bottom = -16
	hover_inspect_panel.add_theme_stylebox_override("panel", _make_tavern_panel_sb(Color(0.08, 0.06, 0.045, 0.94), Color(0.76, 0.58, 0.26, 0.88), 2, 10, 10))
	hover_inspect_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hover_inspect_panel.visible = false
	hud_root.add_child(hover_inspect_panel)
	var hvb := VBoxContainer.new()
	hvb.add_theme_constant_override("separation", 4)
	hvb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hover_inspect_panel.add_child(hvb)
	hover_inspect_title = Label.new()
	_apply_font(hover_inspect_title, true)
	hover_inspect_title.add_theme_font_size_override("font_size", 16)
	hover_inspect_title.add_theme_color_override("font_color", Color(1.0, 0.90, 0.54))
	hvb.add_child(hover_inspect_title)
	hover_inspect_sub = Label.new()
	_apply_font(hover_inspect_sub, false)
	hover_inspect_sub.add_theme_font_size_override("font_size", 13)
	hover_inspect_sub.add_theme_color_override("font_color", Color(0.76, 0.88, 0.96))
	hvb.add_child(hover_inspect_sub)
	hover_inspect_desc = Label.new()
	_apply_font(hover_inspect_desc, false)
	hover_inspect_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hover_inspect_desc.add_theme_font_size_override("font_size", 13)
	hover_inspect_desc.add_theme_color_override("font_color", Color(0.92, 0.88, 0.80))
	hvb.add_child(hover_inspect_desc)

	# Centered Campaign-Style Wild / Queen Suit Picker Modal
	suit_pick_modal = PanelContainer.new()
	suit_pick_modal.anchor_left = 0.5; suit_pick_modal.anchor_right = 0.5
	suit_pick_modal.anchor_top = 0.5; suit_pick_modal.anchor_bottom = 0.5
	suit_pick_modal.grow_horizontal = Control.GROW_DIRECTION_BOTH
	suit_pick_modal.grow_vertical = Control.GROW_DIRECTION_BOTH
	suit_pick_modal.offset_left = -220; suit_pick_modal.offset_right = 220
	suit_pick_modal.offset_top = -100; suit_pick_modal.offset_bottom = 100
	suit_pick_modal.add_theme_stylebox_override("panel", _make_tavern_panel_sb(Color(0.09, 0.065, 0.045, 0.97), Color(0.92, 0.72, 0.26, 0.96), 3, 14, 14))
	suit_pick_modal.visible = false
	hud_root.add_child(suit_pick_modal)
	var sp_vb := VBoxContainer.new()
	sp_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	sp_vb.add_theme_constant_override("separation", 10)
	suit_pick_modal.add_child(sp_vb)
	var sp_lbl := Label.new()
	sp_lbl.text = LialoI18n.tr_key("ui.mp_battle.choose_suit", {}, "CHOOSE ACTIVE SUIT")
	sp_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_apply_font(sp_lbl, true)
	sp_lbl.add_theme_font_size_override("font_size", 18)
	sp_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.52))
	sp_vb.add_child(sp_lbl)
	var sp_grid := GridContainer.new()
	sp_grid.columns = 2
	sp_grid.add_theme_constant_override("h_separation", 10)
	sp_grid.add_theme_constant_override("v_separation", 10)
	sp_vb.add_child(sp_grid)
	for s in Config.SUITS:
		var sid := str(s["id"])
		var sb := Button.new()
		sb.text = _mp_suit_label(sid, str(s["name"]))
		sb.icon = load("res://scripts/core/suit_identity_registry.gd").get_emblem_tex(sid, false)
		sb.expand_icon = true
		sb.custom_minimum_size = Vector2(186, 48)
		_style_tavern_btn(sb, Color(0.14, 0.11, 0.08, 0.96), s.get("col", Color(0.76, 0.58, 0.24)), true, 9)
		sb.pressed.connect(func():
			play_sfx_requested.emit("card_suit_shift")
			chosen_wild_suit = sid
			suit_pick_modal.visible = false
			var to_play := _pending_wild_play_indices.duplicate()
			_pending_wild_play_indices.clear()
			if not to_play.is_empty() and mp_net != null:
				mp_net.send_play_cards(to_play, selected_target, chosen_wild_suit)
		)
		sp_grid.add_child(sb)
	var sp_cancel := Button.new()
	sp_cancel.text = LialoI18n.tr_key("ui.mp_battle.cancel_esc", {}, "Cancel [ESC]")
	Icons.apply_button_icon(sp_cancel, "cross", 14)
	sp_cancel.custom_minimum_size = Vector2(160, 34)
	sp_cancel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_style_tavern_btn(sp_cancel, Color(0.18, 0.09, 0.08, 0.95), Color(0.78, 0.40, 0.32, 0.88), false, 8)
	sp_cancel.pressed.connect(func():
		suit_pick_modal.visible = false
		_pending_wild_play_indices.clear()
		play_sfx_requested.emit("ui_click")
	)
	sp_vb.add_child(sp_cancel)

	# Parry / Interrupt Modal (Only pops on the victim when Execution lands!)
	parry_panel = PanelContainer.new()
	parry_panel.anchor_left = 0.25; parry_panel.anchor_right = 0.75
	parry_panel.anchor_top = 0.28; parry_panel.anchor_bottom = 0.56
	parry_panel.add_theme_stylebox_override("panel", _make_tavern_panel_sb(Color(0.14, 0.06, 0.06, 0.96), Color(0.95, 0.36, 0.24, 0.95), 3, 14, 18))
	parry_panel.visible = false
	hud_root.add_child(parry_panel)
	var pvb := VBoxContainer.new()
	pvb.alignment = BoxContainer.ALIGNMENT_CENTER
	pvb.add_theme_constant_override("separation", 12)
	parry_panel.add_child(pvb)
	var parry_hdr := HBoxContainer.new()
	parry_hdr.alignment = BoxContainer.ALIGNMENT_CENTER
	parry_hdr.add_theme_constant_override("separation", 10)
	parry_hdr.add_child(Icons.make_icon_rect("mp_parry", 28, Color(1.0, 0.72, 0.36)))
	parry_title_lbl = Label.new()
	parry_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_apply_font(parry_title_lbl, true)
	parry_title_lbl.add_theme_font_size_override("font_size", 24)
	parry_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.34, 0.28))
	parry_hdr.add_child(parry_title_lbl)
	pvb.add_child(parry_hdr)
	parry_timer_lbl = Label.new()
	parry_timer_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_apply_font(parry_timer_lbl, false)
	parry_timer_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.62))
	parry_timer_lbl.add_theme_font_size_override("font_size", 18)
	pvb.add_child(parry_timer_lbl)
	parry_btns_box = HBoxContainer.new()
	parry_btns_box.alignment = BoxContainer.ALIGNMENT_CENTER
	parry_btns_box.add_theme_constant_override("separation", 14)
	pvb.add_child(parry_btns_box)

	# Ghost Strip (When local player is executed/dead)
	ghost_panel = PanelContainer.new()
	ghost_panel.anchor_left = 0.24; ghost_panel.anchor_right = 0.76
	ghost_panel.anchor_top = 0.78; ghost_panel.anchor_bottom = 0.90
	ghost_panel.add_theme_stylebox_override("panel", _make_tavern_panel_sb(Color(0.06, 0.08, 0.10, 0.94), Color(0.45, 0.82, 0.88, 0.82), 2, 12, 12))
	ghost_panel.visible = false
	hud_root.add_child(ghost_panel)
	var ghb := HBoxContainer.new()
	ghb.alignment = BoxContainer.ALIGNMENT_CENTER
	ghb.add_theme_constant_override("separation", 12)
	ghost_panel.add_child(ghb)
	ghb.add_child(Icons.make_icon_rect("mp_ghost", 22, Color(0.68, 0.94, 1.0)))
	ghost_cd_lbl = Label.new()
	ghost_cd_lbl.text = LialoI18n.tr_key("ui.mp_battle.ghost_ready", {}, "TAVERN GHOST — Ready!")
	_apply_font(ghost_cd_lbl, true)
	ghost_cd_lbl.add_theme_color_override("font_color", Color(0.68, 0.92, 1.0))
	ghb.add_child(ghost_cd_lbl)
	for ga in [
		["GHOST_HEX", LialoI18n.tr_key("ui.mp_battle.ghost_hex", {}, "Curse Target (-8 HP)"), "mp_blood_draw"],
		["GHOST_BLESS", LialoI18n.tr_key("ui.mp_battle.ghost_bless", {}, "Shield Target (+10)"), "mp_shield_reflect"],
		["GHOST_SUIT", LialoI18n.tr_key("ui.mp_battle.ghost_suit", {}, "Shift Suit"), "mp_vortex"]
	]:
		var gb := Button.new()
		gb.text = ga[1]
		Icons.apply_button_icon(gb, ga[2], 14)
		_style_tavern_btn(gb, Color(0.10, 0.14, 0.18, 0.95), Color(0.46, 0.78, 0.88, 0.85), false, 8)
		var gid: String = ga[0]
		gb.pressed.connect(func():
			play_sfx_requested.emit("btn_ghost_curse")
			if mp_net:
				mp_net.send_ghost_action(gid, selected_target)
		)
		ghb.add_child(gb)

	# Victory / Match End & Instant Rematch Overlay
	victory_panel = PanelContainer.new()
	victory_panel.anchor_left = 0.22; victory_panel.anchor_right = 0.78
	victory_panel.anchor_top = 0.18; victory_panel.anchor_bottom = 0.78
	victory_panel.add_theme_stylebox_override("panel", _make_tavern_panel_sb(Color(0.08, 0.055, 0.038, 0.97), Color(0.92, 0.72, 0.26, 0.96), 3, 14, 22))
	victory_panel.visible = false
	hud_root.add_child(victory_panel)
	var vvb := VBoxContainer.new()
	vvb.alignment = BoxContainer.ALIGNMENT_CENTER
	vvb.add_theme_constant_override("separation", 12)
	victory_panel.add_child(vvb)
	victory_lbl = Label.new()
	victory_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_apply_font(victory_lbl, true)
	victory_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.56))
	victory_lbl.add_theme_font_size_override("font_size", 24)
	vvb.add_child(victory_lbl)
	victory_stats_lbl = Label.new()
	victory_stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	victory_stats_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_apply_font(victory_stats_lbl, false)
	victory_stats_lbl.add_theme_color_override("font_color", Color(0.90, 0.86, 0.76))
	victory_stats_lbl.add_theme_font_size_override("font_size", 14)
	vvb.add_child(victory_stats_lbl)
	rematch_status_lbl = Label.new()
	rematch_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rematch_status_lbl.text = ""
	_apply_font(rematch_status_lbl, true)
	rematch_status_lbl.add_theme_color_override("font_color", Color(0.45, 0.96, 0.68))
	rematch_status_lbl.add_theme_font_size_override("font_size", 16)
	vvb.add_child(rematch_status_lbl)
	var v_btn_hb := HBoxContainer.new()
	v_btn_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	v_btn_hb.add_theme_constant_override("separation", 12)
	vvb.add_child(v_btn_hb)
	rematch_btn = Button.new()
	rematch_btn.text = LialoI18n.tr_key("ui.mp_battle.send_rematch", {}, "SEND REMATCH")
	Icons.apply_button_icon(rematch_btn, "sword", 15)
	rematch_btn.custom_minimum_size = Vector2(180, 46)
	_style_tavern_btn(rematch_btn, Color(0.16, 0.28, 0.16, 0.98), Color(0.56, 0.92, 0.48, 0.96), true, 10)
	rematch_btn.pressed.connect(func():
		play_sfx_requested.emit("ui_click")
		_rematch_voted = not _rematch_voted
		if mp_net != null and mp_net.has_method("send_rematch_vote"):
			mp_net.send_rematch_vote(_rematch_voted)
	)
	v_btn_hb.add_child(rematch_btn)
	lobby_keep_btn = Button.new()
	lobby_keep_btn.text = LialoI18n.tr_key("ui.mp_battle.return_lobby", {}, "Return to Lobby")
	Icons.apply_button_icon(lobby_keep_btn, "tavern", 15)
	lobby_keep_btn.custom_minimum_size = Vector2(175, 46)
	_style_tavern_btn(lobby_keep_btn, Color(0.24, 0.16, 0.08, 0.96), Color(0.88, 0.68, 0.26, 0.92), true, 10)
	lobby_keep_btn.pressed.connect(func():
		play_sfx_requested.emit("ui_click")
		if mp_net != null and mp_net.is_host and mp_net.has_method("request_return_to_lobby"):
			mp_net.request_return_to_lobby()
	)
	v_btn_hb.add_child(lobby_keep_btn)
	var vbtn := Button.new()
	vbtn.text = LialoI18n.tr_key("ui.mp_battle.leave_table", {}, "Leave Table")
	Icons.apply_button_icon(vbtn, "cross", 14)
	vbtn.custom_minimum_size = Vector2(140, 46)
	_style_tavern_btn(vbtn, Color(0.24, 0.10, 0.09, 0.95), Color(0.76, 0.36, 0.28, 0.88), false, 10)
	vbtn.pressed.connect(func(): exit_mp_requested.emit())
	v_btn_hb.add_child(vbtn)

	# End-of-Round / Next-Round Cinematic Ribbon Overlay
	round_transition_overlay = Control.new()
	round_transition_overlay.name = "MpRoundTransitionOverlay"
	round_transition_overlay.anchor_left = 0.0
	round_transition_overlay.anchor_top = 0.0
	round_transition_overlay.anchor_right = 1.0
	round_transition_overlay.anchor_bottom = 1.0
	round_transition_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	round_transition_overlay.visible = false
	round_transition_overlay.z_index = 40
	hud_root.add_child(round_transition_overlay)

	round_transition_ribbon = PanelContainer.new()
	round_transition_ribbon.anchor_left = 0.5
	round_transition_ribbon.anchor_right = 0.5
	round_transition_ribbon.anchor_top = 0.34
	round_transition_ribbon.anchor_bottom = 0.34
	round_transition_ribbon.grow_horizontal = Control.GROW_DIRECTION_BOTH
	round_transition_ribbon.grow_vertical = Control.GROW_DIRECTION_BOTH
	round_transition_ribbon.offset_left = -310.0
	round_transition_ribbon.offset_right = 310.0
	round_transition_ribbon.offset_top = -62.0
	round_transition_ribbon.offset_bottom = 62.0
	round_transition_ribbon.pivot_offset = Vector2(310.0, 62.0)
	round_transition_ribbon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	round_transition_ribbon.add_theme_stylebox_override("panel", _make_tavern_panel_sb(Color(0.08, 0.055, 0.035, 0.94), Color(0.95, 0.76, 0.30, 0.96), 3, 14, 18))
	round_transition_overlay.add_child(round_transition_ribbon)

	var rtvb := VBoxContainer.new()
	rtvb.alignment = BoxContainer.ALIGNMENT_CENTER
	rtvb.add_theme_constant_override("separation", 4)
	rtvb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	round_transition_ribbon.add_child(rtvb)

	var rt_hdr := HBoxContainer.new()
	rt_hdr.alignment = BoxContainer.ALIGNMENT_CENTER
	rt_hdr.add_theme_constant_override("separation", 10)
	rt_hdr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rt_hdr.add_child(Icons.make_icon_rect("mp_round_bell", 26, Color(1.0, 0.88, 0.42)))
	round_transition_title_lbl = Label.new()
	round_transition_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_apply_font(round_transition_title_lbl, true)
	round_transition_title_lbl.add_theme_font_size_override("font_size", 30)
	round_transition_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.89, 0.48))
	round_transition_title_lbl.add_theme_color_override("font_outline_color", Color(0.10, 0.04, 0.02, 1.0))
	round_transition_title_lbl.add_theme_constant_override("outline_size", 6)
	round_transition_title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rt_hdr.add_child(round_transition_title_lbl)
	rtvb.add_child(rt_hdr)

	round_transition_sub_lbl = Label.new()
	round_transition_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_apply_font(round_transition_sub_lbl, false)
	round_transition_sub_lbl.add_theme_font_size_override("font_size", 16)
	round_transition_sub_lbl.add_theme_color_override("font_color", Color(0.95, 0.90, 0.80))
	round_transition_sub_lbl.add_theme_color_override("font_outline_color", Color(0.08, 0.04, 0.02, 1.0))
	round_transition_sub_lbl.add_theme_constant_override("outline_size", 3)
	round_transition_sub_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rtvb.add_child(round_transition_sub_lbl)

	# Q8: Subtle Free-Look HUD Badge (>2P off-turn)
	freelook_badge_panel = PanelContainer.new()
	freelook_badge_panel.name = "MpFreelookBadge"
	freelook_badge_panel.anchor_left = 0.5; freelook_badge_panel.anchor_right = 0.5
	freelook_badge_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	freelook_badge_panel.offset_left = -135; freelook_badge_panel.offset_right = 135
	freelook_badge_panel.offset_top = 98; freelook_badge_panel.offset_bottom = 128
	freelook_badge_panel.add_theme_stylebox_override("panel", _make_tavern_panel_sb(Color(0.06, 0.08, 0.11, 0.78), Color(0.45, 0.78, 0.92, 0.65), 1, 8, 6))
	freelook_badge_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	freelook_badge_panel.visible = false
	hud_root.add_child(freelook_badge_panel)

	freelook_badge_lbl = Label.new()
	freelook_badge_lbl.text = LialoI18n.tr_key("ui.mp_battle.freelook_badge", {}, "Free-Look (Mouse) [F]")
	freelook_badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	freelook_badge_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_apply_font(freelook_badge_lbl, false)
	freelook_badge_lbl.add_theme_font_size_override("font_size", 12)
	freelook_badge_lbl.add_theme_color_override("font_color", Color(0.74, 0.92, 1.0))
	freelook_badge_panel.add_child(freelook_badge_lbl)

	# Q7: Toggleable MP Combat Log Drawer [L] (safely below 186px tall Heart+Shield plaque)
	combat_log_toggle_btn = Button.new()
	combat_log_toggle_btn.name = "MpCombatLogBtn"
	combat_log_toggle_btn.text = LialoI18n.tr_key("ui.mp_battle.log_btn", {}, "Log [L]")
	Icons.apply_button_icon(combat_log_toggle_btn, "scroll", 14)
	combat_log_toggle_btn.anchor_left = 0.0; combat_log_toggle_btn.anchor_right = 0.0
	combat_log_toggle_btn.offset_left = 18; combat_log_toggle_btn.offset_right = 114
	combat_log_toggle_btn.offset_top = 210; combat_log_toggle_btn.offset_bottom = 240
	_style_tavern_btn(combat_log_toggle_btn, Color(0.11, 0.085, 0.06, 0.88), Color(0.72, 0.54, 0.24, 0.82), false, 8)
	combat_log_toggle_btn.pressed.connect(func():
		if is_instance_valid(combat_log_panel):
			combat_log_panel.visible = not combat_log_panel.visible
			play_sfx_requested.emit("ui_click")
	)
	hud_root.add_child(combat_log_toggle_btn)

	# E6.1: Compact 4-button MP Tavern Emote Bar right beside Log [L]
	var emote_hb := HBoxContainer.new()
	emote_hb.name = "MpEmoteBar"
	emote_hb.anchor_left = 0.0; emote_hb.anchor_right = 0.0
	emote_hb.offset_left = 122; emote_hb.offset_right = 318
	emote_hb.offset_top = 210; emote_hb.offset_bottom = 240
	emote_hb.add_theme_constant_override("separation", 5)
	for em_raw in [
		{"ic": "mp_combo_clash", "key": "ui.mp_battle.emote_duel", "txt": "DUEL!", "col": Color(0.84, 0.68, 0.34), "sfx": "edition_knight"},
		{"ic": "mp_shield_reflect", "key": "ui.mp_battle.emote_guard", "txt": "GUARD!", "col": Color(0.56, 0.68, 0.76), "sfx": "shield_charge_1"},
		{"ic": "mp_overdrive", "key": "ui.mp_battle.emote_slam", "txt": "NICE SLAM!", "col": Color(0.48, 0.68, 0.50), "sfx": "edition_merchant"},
		{"ic": "mp_execution", "key": "ui.mp_battle.emote_bold", "txt": "BOLD MOVE!", "col": Color(0.76, 0.34, 0.30), "sfx": "edition_thief"},
	]:
		var em: Dictionary = em_raw as Dictionary
		var eb := Button.new()
		eb.custom_minimum_size = Vector2(36, 30)
		var em_txt: String = LialoI18n.tr_key(str(em["key"]), {}, str(em["txt"]))
		eb.tooltip_text = em_txt
		Icons.apply_button_icon(eb, str(em["ic"]), 18)
		_style_tavern_btn(eb, LialoTheme.BG_WALNUT, LialoTheme.mute_accent(em["col"] as Color, 0.25), false, 7)
		var em_col: Color = em["col"] as Color
		var em_sfx: String = str(em["sfx"])
		eb.pressed.connect(func():
			play_sfx_requested.emit(em_sfx)
			var my_p: Vector3 = _seat_world_pos(my_seat, 1.15)
			Fx.float_number(self, my_p + Vector3(0.0, 0.24, 0.0), em_txt, em_col, 56, 0.22, 0.95, 1.35)
			Fx.burst(self, my_p + Vector3(0.0, 0.14, 0.0), em_col, 14, 1.1, 0.42, 0.028, 1.2, true, 140.0)
			_append_combat_log("[color=#ffd966]%s:[/color] %s" % [str(_get_pub_seat(my_seat).get("name", "You")), em_txt])
		)
		emote_hb.add_child(eb)
	hud_root.add_child(emote_hb)

	combat_log_panel = PanelContainer.new()
	combat_log_panel.name = "MpCombatLogDrawer"
	combat_log_panel.anchor_left = 0.0; combat_log_panel.anchor_right = 0.0
	combat_log_panel.offset_left = 18; combat_log_panel.offset_right = 378
	combat_log_panel.offset_top = 246; combat_log_panel.offset_bottom = 466
	combat_log_panel.add_theme_stylebox_override("panel", _make_tavern_panel_sb(Color(0.06, 0.045, 0.035, 0.92), Color(0.72, 0.54, 0.24, 0.85), 2, 10, 10))
	combat_log_panel.visible = false
	hud_root.add_child(combat_log_panel)

	var cl_vb := VBoxContainer.new()
	cl_vb.add_theme_constant_override("separation", 4)
	combat_log_panel.add_child(cl_vb)

	var cl_hdr := Label.new()
	cl_hdr.text = LialoI18n.tr_key("ui.mp_battle.combat_log_hdr", {}, "COMBAT LOG  [L]")
	_apply_font(cl_hdr, true)
	cl_hdr.add_theme_font_size_override("font_size", 13)
	cl_hdr.add_theme_color_override("font_color", Color(1.0, 0.88, 0.48))
	cl_vb.add_child(cl_hdr)

	combat_log_rtl = RichTextLabel.new()
	combat_log_rtl.bbcode_enabled = true
	combat_log_rtl.scroll_following = true
	combat_log_rtl.fit_content = false
	combat_log_rtl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	combat_log_rtl.add_theme_font_size_override("normal_font_size", 12)
	combat_log_rtl.add_theme_color_override("default_color", Color(0.92, 0.88, 0.78))
	cl_vb.add_child(combat_log_rtl)

	add_child(hud_layer)


# ---------------------------------------------------------------------------
# State Updates & Sync Reactions
# ---------------------------------------------------------------------------

func _on_public_state(state: Dictionary) -> void:
	if state.has("match_generation"):
		var mg := int(state.get("match_generation", 1))
		var dir := _ensure_presentation_director()
		if mg > dir.get_scene_generation():
			dir.advance_scene_generation(mg)
	public_state = state
	var seats_arr: Array = state.get("seats", [])
	_rebuild_seats_if_needed(seats_arr)

	var t_seat := int(state.get("turn_seat", 0))
	var s_obj := Config.get_suit(str(state.get("active_suit", "CERVEN")))
	if is_instance_valid(suit_beacon_lbl):
		suit_beacon_lbl.text = str(s_obj["sym"])
		suit_beacon_lbl.modulate = s_obj["col"]

	if is_instance_valid(mode_badge_lbl):
		var gm := str(state.get("game_mode", Config.GAME_MODE_FFA))
		if gm == Config.GAME_MODE_FFA:
			mode_badge_lbl.visible = false
		else:
			mode_badge_lbl.visible = true
			if gm == Config.GAME_MODE_KING:
				var c_seat := int(state.get("crown_seat", -1))
				if c_seat >= 0:
					var c_name := str(_get_pub_seat(c_seat).get("name", "P%d" % (c_seat + 1)))
					mode_badge_lbl.text = LialoI18n.tr_text("KING: %s (%d/6)", "KRÁL: %s (%d/6)") % [c_name, int(state.get("crown_turns_held", 0))]
				else:
					mode_badge_lbl.text = LialoI18n.tr_text("CROWN UNCLAIMED (18+ DMG)", "KORUNA VOLNÁ (18+ POŠK.)")
			elif gm == Config.GAME_MODE_2V2:
				mode_badge_lbl.text = LialoI18n.tr_text("2v2 TEAM PACT", "TÝMOVÝ PAKT 2v2")
			elif gm == Config.GAME_MODE_RAID:
				var r_ph := int(state.get("raid_phase", 1))
				var r_tg := str(state.get("raid_telegraph", ""))
				mode_badge_lbl.text = LialoI18n.tr_text("RAID P%d [%s]", "NÁJEZD F%d [%s]") % [r_ph, r_tg]
	var stack_v := int(state.get("pending_draw_stack", 0))
	var stack_txt := LialoI18n.tr_key("ui.mp_battle.tax_suffix", {"tax": stack_v}, "  •  TAX +%d" % stack_v) if stack_v > 0 else ""
	var r_now := int(state.get("round_num", 1))
	if is_instance_valid(status_info_lbl):
		var s_name := _mp_suit_label(str(state.get("active_suit", "CERVEN")), str(s_obj["name"]))
		status_info_lbl.text = LialoI18n.tr_key("ui.mp_battle.status_line", {"suit": s_name, "round": r_now, "stack": stack_txt}, "%s  •  Round %d%s" % [s_name, r_now, stack_txt])
	if _last_mp_round_num < 0:
		_last_mp_round_num = r_now
	elif r_now > _last_mp_round_num:
		var prev_r := _last_mp_round_num
		_last_mp_round_num = r_now
		_play_mp_round_transition_anim(prev_r, r_now)
	var pub_banner := str(state.get("banner", ""))
	if _toast_timer <= 0.0 and pub_banner != _last_banner_text:
		_last_banner_text = pub_banner
		if not pub_banner.is_empty():
			_show_calligraphic_banner(pub_banner, "", 1, 2.3)
	if state.has("turn_timer"):
		_mp_turn_timer_left = maxf(0.0, float(state.get("turn_timer", Config.TURN_TIMEOUT_SEC)))
	if state.has("turn_timeout_sec"):
		_mp_turn_timer_max = clampf(float(state.get("turn_timeout_sec", Config.TURN_TIMEOUT_SEC)), 10.0, 60.0)
	if _mp_turn_timer_left > 6.0:
		_mp_last_tick_sec = -1
	if is_instance_valid(bankai_seal_panel):
		bankai_seal_panel.visible = false
	if is_instance_valid(discard_suit_ring_mat):
		var sc: Color = s_obj.get("col", Color(0.92, 0.24, 0.26))
		discard_suit_ring_mat.albedo_color = Color(sc.r, sc.g, sc.b, 0.78)
		discard_suit_ring_mat.emission = sc

	# Update top center discard card visual if discard count grew
	var top_c: Dictionary = state.get("top_card", {})
	var dcnt := int(state.get("discard_count", 0))
	if not top_c.is_empty() and dcnt != _discard_visual_count:
		_discard_visual_count = dcnt
		_spawn_center_discard_mesh(top_c)

	# Refresh turn strip + 3D seat visuals
	if is_instance_valid(turn_strip_box):
		for c in turn_strip_box.get_children():
			c.queue_free()

	for s in seats_arr:
		var si := int(s["seat_idx"])
		var is_alive := bool(s["alive"])
		var is_turn := (si == t_seat and is_alive)
		if is_instance_valid(turn_strip_box):
			var mark := "" if is_alive else (LialoI18n.tr_key("ui.mp_battle.ghost_tag", {}, "[GHOST]") + " ")
			var gm_now := str(state.get("game_mode", Config.GAME_MODE_FFA))
			var pact_prefix := ""
			if gm_now == Config.GAME_MODE_2V2:
				pact_prefix = "[P%d] " % (int(s.get("team_id", 0)) + 1)
			elif bool(s.get("is_king", false)):
				pact_prefix = "♔ "
			var disp_nm := "%s%s" % [pact_prefix, str(s["name"])]
			var pcol := Color(1.0, 0.86, 0.30) if is_turn else (Color(0.86, 0.90, 0.88) if is_alive else Color(0.55, 0.58, 0.62))
			if is_turn or not is_alive:
				var row := Icons.make_icon_label_row("mp_target" if is_turn else "mp_ghost", "%s%s" % [mark, disp_nm], 13, 12, pcol)
				turn_strip_box.add_child(row)
			else:
				var pill := Label.new()
				pill.text = disp_nm
				_apply_font(pill, false)
				pill.add_theme_font_size_override("font_size", 12)
				pill.add_theme_color_override("font_color", pcol)
				turn_strip_box.add_child(pill)

		if seat_nodes.has(si):
			var sn: Dictionary = seat_nodes[si]
			sn["turn_ring"].visible = is_turn and (si != my_seat)
			var c_prop := sn.get("crown_prop") as Node3D
			if is_instance_valid(c_prop):
				c_prop.visible = bool(s.get("is_king", false)) and is_alive
			var tl := sn.get("turn_light") as OmniLight3D
			if is_instance_valid(tl):
				tl.visible = is_turn and is_alive and (si != my_seat)
			var cards_str := LialoI18n.tr_key("ui.mp_battle.mist_hidden", {}, "MIST?") if bool(s["mist_cloaked"]) else str(s["hand_count"])
			var c_title := str(s.get("cosmetic_title", ""))
			var title_line := ("\n«%s»" % c_title) if (c_title != "" and c_title != "Wanderer") else ""
			sn["lbl"].text = LialoI18n.tr_key("ui.mp_battle.seat_stat_line", {"name": str(s["name"]), "hp": int(s["hp"]), "sh": int(s["shields"]), "cards": cards_str}, "%s\nHP %d   SH %d   Cards %s" % [str(s["name"]), int(s["hp"]), int(s["shields"]), cards_str]) + title_line
			sn["lbl"].modulate = Color(1.0, 0.90, 0.40) if is_turn else (Color.WHITE if is_alive else Color(0.55, 0.65, 0.72))
			var dm: MeshInstance3D = sn["deck_mesh"]
			dm.scale.y = clampf(float(s["deck_count"]) / 32.0, 0.15, 1.35)
			if si == my_seat and is_instance_valid(_local_deck_lbl):
				_local_deck_lbl.text = LialoI18n.tr_key("ui.mp_battle.deck_count", {"count": int(s["deck_count"])}, "DECK (%d)" % int(s["deck_count"]))
			sn["avatar"].visible = (si != my_seat)
			sn["lbl"].visible = false
			_sync_seat_nameplate(si, sn["lbl"].text, is_turn, is_alive, si != my_seat)
			_ensure_presentation_director().set_character_conditions(
				_seat_actor_id(si), is_turn and not bool(state.get("match_over", false)), not is_alive)
			_rebuild_seat_hand_3d(si, s)

	# Ensure selected target points to a valid alive opponent
	if not _is_valid_opponent_target(selected_target):
		selected_target = _first_alive_opponent()

	# Sync Campaign Heartbeat HP Display + bottom-left Cards · Gold pill
	var my_pub := _get_pub_seat(my_seat)
	var i_am_alive := bool(my_pub.get("alive", true))
	var my_hp := int(my_pub.get("hp", Config.START_HP))
	var my_max_hp := int(my_pub.get("max_hp", Config.START_HP))
	var my_sh := int(my_pub.get("shields", 0))
	var my_sh_chg := int(my_pub.get("knight_shield_charge", 0))
	if is_instance_valid(player_hp_heart):
		player_hp_heart.call("set_hp_with_status", my_hp, my_max_hp, my_sh, "", true, my_sh_chg)
		if my_hp < _last_local_hp:
			player_hp_heart.call("trigger_damage_pulse", _last_local_hp - my_hp)
	_last_local_hp = my_hp
	if is_instance_valid(status_cards_coins_lbl):
		status_cards_coins_lbl.text = LialoI18n.tr_key("ui.mp_battle.cards_coins", {"cards": my_hand.size(), "gold": int(my_pub.get("gold", 25))}, "Cards: %d  ·  %dg" % [my_hand.size(), int(my_pub.get("gold", 25))])

	ghost_panel.visible = not i_am_alive and not bool(state.get("match_over", false))
	if not i_am_alive and is_instance_valid(ghost_cd_lbl):
		var gcd := float(my_pub.get("ghost_cd", 0.0))
		ghost_cd_lbl.text = LialoI18n.tr_key("ui.mp_battle.ghost_ready", {}, "TAVERN GHOST — Ready!") if gcd <= 0.1 else LialoI18n.tr_key("ui.mp_battle.ghost_recharging", {"sec": "%.1f" % gcd}, "Recharging (%.1fs)..." % gcd)

	_update_parry_ui(state.get("pending_parry", {}))
	_rebuild_local_hand_ui()
	_refresh_target_and_actions()
	if not _mp_intro_showcase_done and not seats_arr.is_empty():
		_mp_intro_showcase_done = true
		_play_mp_table_items_intro_showcase()


func _play_mp_round_transition_anim(finished_r: int, next_r: int) -> void:
	if not is_instance_valid(round_transition_overlay) or not is_instance_valid(round_transition_ribbon):
		return
	if is_instance_valid(_round_transition_tween) and _round_transition_tween.is_valid():
		_round_transition_tween.kill()
	round_transition_title_lbl.text = LialoI18n.tr_key("ui.mp_battle.round_transition_title", {"prev": finished_r, "next": next_r}, "ROUND %d COMPLETE  ->  ROUND %d" % [finished_r, next_r])
	round_transition_sub_lbl.text = LialoI18n.tr_key("ui.mp_battle.round_transition_sub", {}, "New Hand  •  Tavern Arena Resets")
	var rm := UiMotion.is_reduced_motion()
	round_transition_overlay.visible = true
	round_transition_overlay.modulate = Color(1, 1, 1, 0)
	round_transition_ribbon.scale = Vector2.ONE if rm else Vector2(0.84, 0.84)
	if is_inside_tree():
		var center := global_position + Vector3(0.0, 0.90, 0.0)
		Fx.ring(self, center, Color(0.98, 0.78, 0.28), 0.72, 0.65, 0.08, 2.8, 8.0)
		play_sfx_requested.emit("anim_combo_slam")
		if not rm:
			Fx.gold_flakes(self, center + Vector3(0.0, 0.14, 0.0), 34, 1.3)
			cam_kick_shake = maxf(cam_kick_shake, 0.35)
		_round_transition_tween = create_tween()
		_round_transition_tween.tween_property(round_transition_overlay, "modulate:a", 1.0, 0.14 if rm else 0.24).set_ease(Tween.EASE_OUT)
		if not rm:
			_round_transition_tween.parallel().tween_property(round_transition_ribbon, "scale", Vector2(1.03, 1.03), 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			_round_transition_tween.tween_property(round_transition_ribbon, "scale", Vector2(1.0, 1.0), 0.16)
		_round_transition_tween.tween_interval(1.10 if rm else 1.25)
		_round_transition_tween.tween_property(round_transition_overlay, "modulate:a", 0.0, 0.20 if rm else 0.42).set_ease(Tween.EASE_IN)
		if not rm:
			_round_transition_tween.parallel().tween_property(round_transition_ribbon, "scale", Vector2(0.95, 0.95), 0.42)
		_round_transition_tween.tween_callback(func():
			if is_instance_valid(round_transition_overlay):
				round_transition_overlay.visible = false
		)


func _on_private_hand(s_idx: int, hand: Array, items: Array, meta: Dictionary) -> void:
	var seat_changed := (my_seat != s_idx)
	my_seat = s_idx
	my_hand = hand
	my_items = items
	if seat_changed and not public_state.is_empty():
		_on_public_state(public_state)
	if meta.has("item_uses") and typeof(meta["item_uses"]) == TYPE_DICTIONARY:
		mp_item_uses = (meta["item_uses"] as Dictionary).duplicate()
	selected_indices.clear()
	if meta.has("toast_err"):
		_toast_msg = str(meta["toast_err"])
		_toast_timer = 2.2
		_show_calligraphic_banner(_toast_msg, "", 3, 2.2)
	if is_instance_valid(secret_obj_pill) and is_instance_valid(secret_obj_lbl):
		var so: Variant = meta.get("secret_objective", {})
		if so is Dictionary and not (so as Dictionary).is_empty():
			var sod := so as Dictionary
			var sol := LialoI18n.get_language()
			var done_s := "✓ " if bool(sod.get("completed", false)) else "• "
			var sot := LialoI18n.tr_field(sod, "en", "cs", sol)
			secret_obj_lbl.text = done_s + sot
			secret_obj_pill.visible = true
		else:
			secret_obj_pill.visible = false
	_rebuild_local_hand_ui()
	_rebuild_local_items_ui()
	_refresh_target_and_actions()

func _on_emote_received(_seat_idx: int, sender_name: String, emote_id: String) -> void:
	var info := Config.get_emote_info(emote_id)
	if info.is_empty():
		return
	var elang := LialoI18n.get_language()
	var elbl := LialoI18n.tr_field(info, "en", "cs", elang)
	if elbl.is_empty():
		elbl = emote_id
	var msg := "%s: %s %s" % [sender_name, str(info.get("icon_txt", "")), elbl]
	_show_calligraphic_banner(msg, "", 1, 2.0)

func _on_ping_updated(rtt_ms: int) -> void:
	if is_instance_valid(ping_lbl):
		ping_lbl.text = "HOST" if (mp_net != null and bool(mp_net.get("is_host"))) else ("%d ms" % rtt_ms)


func _append_combat_log(bb_line: String) -> void:
	_combat_log_lines.append(bb_line)
	if _combat_log_lines.size() > 60:
		_combat_log_lines.pop_front()
	if is_instance_valid(combat_log_rtl):
		combat_log_rtl.text = "\n".join(_combat_log_lines)


func _adapt_mp_vfx_to_semantic_event(evt: Dictionary) -> Dictionary:
	var dir := _ensure_presentation_director()
	var raw_type := str(evt.get("type", ""))
	var type_map := {
		"CARD_PLAY": "combo_slam" if (evt.get("cards", []) as Array).size() >= 2 else "card_play",
		"BANKAI_AWAKENING": "bankai_awakening",
		"ITEM_CAST": "item_cast",
		"PARRY_WINDUP": "parry_windup",
		"PARRY_DEFLECT": "parry_deflect",
		"EXECUTION_KILL": "execution_kill",
		"SHED_OVERDRIVE": "shed_overdrive",
		"BLOOD_DRAW": "blood_draw",
		"GHOST_ACT": "ghost_act",
		"CARD_DRAW": "card_draw",
		"CHRONOS_SAVE": "chronos_save",
		"CHAOS_EVENT": "chaos_event",
		"SECRET_OBJECTIVE_DONE": "secret_objective_done",
		"RAID_PHASE_SHIFT": "raid_phase_shift",
		"CROWN_USURPED": "crown_usurped",
		"PASSIVE_TRIGGER": "passive_trigger",
		"TURN_TIMEOUT": "turn_timeout",
	}
	var sem_type := str(type_map.get(raw_type, "card_play"))
	var eid := str(evt.get("event_id", ""))
	var gen := int(evt.get("scene_generation", evt.get("match_generation", dir.get_scene_generation())))
	var actor := "seat_%d" % int(evt.get("from_seat", evt.get("seat", 0)))
	var target := "seat_%d" % int(evt.get("to_seat", evt.get("seat", 0)))
	var resolved := {"raw_type": raw_type, "dmg": int(evt.get("dmg", 0)), "combo_label": str(evt.get("combo_label", ""))}
	# Presentation hints only: what the host already decided, for the character states.
	match raw_type:
		"CARD_PLAY":
			resolved["target_hit"] = actor != target
			resolved["intense"] = (evt.get("cards", []) as Array).size() >= 3
		"PARRY_WINDUP":
			resolved["hold_sec"] = Config.PARRY_WINDOW_SEC
		"EXECUTION_KILL":
			resolved["intense"] = true
		"SHED_OVERDRIVE":
			var hit_ids: Array = []
			for s in public_state.get("seats", []):
				if bool(s.get("alive", true)) and _seat_actor_id(int(s["seat_idx"])) != actor:
					hit_ids.append(_seat_actor_id(int(s["seat_idx"])))
			resolved["hit_ids"] = hit_ids
	return dir.make_event(
		sem_type,
		actor,
		target,
		resolved,
		{"reduced_motion": UiMotion.is_reduced_motion()},
		eid,
		gen
	)


func _on_vfx_event(evt: Dictionary) -> void:
	var dir := _ensure_presentation_director()
	var sem_evt := _adapt_mp_vfx_to_semantic_event(evt)
	var res := dir.submit_event(sem_evt)
	if not bool(res.get("accepted", false)):
		return
	_present_mp_vfx_event(evt)
	dir.complete_event(str(res.get("event_id", "")))


func _present_mp_vfx_event(evt: Dictionary) -> void:
	var etype := str(evt.get("type", ""))
	var center := global_position + Vector3(0.0, 0.85, 0.0)
	var rm := UiMotion.is_reduced_motion()
	match etype:
		"BANKAI_AWAKENING":
			var b_seat := int(evt.get("seat", 0))
			var b_id := str(evt.get("build_id", "GUILLOTINE_ACES"))
			var b_caster := str(evt.get("caster", "Duelist"))
			var b_combo: Array = evt.get("combo", [])
			var b_def := Catalog.get_deck_build(b_id)
			var gs_name := str(b_def.get("bankai_name", "GRAND SEAL"))
			_append_combat_log("[color=#55f0ff]%s UNLEASHED %s![/color]" % [b_caster, gs_name])
			_show_calligraphic_banner(gs_name, "%s — 4-CARD GRAND SEAL" % b_caster.to_upper(), 4, 3.2)
			if not rm:
				cam_kick_shake = maxf(cam_kick_shake, 0.72)
			MpAnim.play_bankai_arena_pillar(self, _seat_world_pos(b_seat, 0.85), b_def.get("col", Color(0.32, 0.88, 1.0)))
			if not rm and is_instance_valid(bankai_fx):
				bankai_fx.trigger_bankai(b_id, b_caster, b_combo, "en", b_seat == my_seat)
		"CARD_PLAY":
			var fs := int(evt.get("from_seat", 0))
			var ts := int(evt.get("to_seat", 1))
			var from_p := _seat_world_pos(fs, 1.02)
			var to_p := _seat_world_pos(ts, 1.02)
			var cards_arr: Array = evt.get("cards", [])
			var fn := str(_get_pub_seat(fs).get("name", "P%d" % (fs + 1)))
			var tn := str(_get_pub_seat(ts).get("name", "P%d" % (ts + 1)))
			var dmg_v := int(evt.get("dmg", 0))
			var combo_lbl := str(evt.get("combo_label", "Slam"))
			_append_combat_log("[color=#ffd966]%s[/color] played %d card(s) ([color=#9be2ff]%s[/color]) -> [color=#ff8a7a]%s[/color] (%d DMG)" % [fn, cards_arr.size(), combo_lbl, tn, dmg_v])
			var c_tier := clampi(cards_arr.size(), 1, 4)
			var mult_f := float(maxi(1, cards_arr.size()))
			var b_hold := 2.1 + float(c_tier - 1) * 0.35
			var slam_prefix := ""
			if c_tier >= 4:
				slam_prefix = "4× CATACLYSM! "
			elif c_tier == 3:
				slam_prefix = "3× FURY! "
			elif c_tier == 2:
				slam_prefix = "2× SLAM! "
			var mp_eff_notes: Array[String] = []
			if not cards_arr.is_empty():
				var lc_mp: Dictionary = cards_arr[0]
				var lr_mp := str(lc_mp.get("rank", ""))
				var lpid_mp := str(lc_mp.get("power_id", ""))
				var lcls_mp := Catalog.normalize_card_class(str(lc_mp.get("edition", "NORMAL")))
				if lpid_mp != "":
					var p_loc_mp := Catalog.get_power_card_loc(lpid_mp, "en")
					if not p_loc_mp.is_empty():
						mp_eff_notes.append(str(p_loc_mp.get("short", lpid_mp)))
				elif lr_mp == "7":
					mp_eff_notes.append("+2 Draw Trap")
				elif lr_mp == "E":
					mp_eff_notes.append("Ace Skip + HP Strike")
				elif lr_mp == "H":
					mp_eff_notes.append("Suit Shifted")
				if lcls_mp == "KNIGHT":
					mp_eff_notes.append("Shield +1/3")
				elif lcls_mp == "MAGE":
					mp_eff_notes.append("Arcane Boost")
			if bool(evt.get("pierce_shield", false)):
				mp_eff_notes.append("PIERCED SHIELD!")
			var sub_banner_mp := "%s -> %s (%d DMG)" % [fn, tn, dmg_v]
			if not mp_eff_notes.is_empty():
				sub_banner_mp += " • " + ", ".join(mp_eff_notes)
			_show_calligraphic_banner((slam_prefix + combo_lbl).to_upper(), sub_banner_mp, c_tier, b_hold)
			play_sfx_requested.emit("card_slam")
			if cards_arr.size() >= 2:
				play_sfx_requested.emit("anim_combo_slam")
			if not cards_arr.is_empty():
				var lead_card: Dictionary = cards_arr[0]
				var lr := str(lead_card.get("rank", ""))
				var lpid := str(lead_card.get("power_id", ""))
				if lpid == "SPEC_VAMPIRE":
					play_sfx_requested.emit("power_vampire_master")
				elif lpid == "SPEC_STORM":
					play_sfx_requested.emit("power_storm_master")
				elif lpid == "SPEC_SHIELD" or (lpid == "" and lr == "D"):
					play_sfx_requested.emit("card_shield_guard")
				elif lpid == "" and lr == "E":
					play_sfx_requested.emit("card_ace_strike")
				elif lpid == "" and lr == "7":
					play_sfx_requested.emit("card_seven_curse")
				elif lpid == "" and lr == "H":
					play_sfx_requested.emit("card_suit_shift")
				if not rm and lpid != "" and PowerCardShowcase.CARD_META.has(lpid):
					var mp_pwr := PowerCardShowcase.new()
					mp_pwr.pooled_mode = false
					add_child(mp_pwr)
					mp_pwr.sfx_triggered.connect(func(sk: String, _vdb: float, _pt: float):
						play_sfx_requested.emit(sk)
					)
					mp_pwr.setup_battle_fx(center, to_p, lpid, false)
				var led_cls := Catalog.normalize_card_class(str(lead_card.get("edition", "NORMAL")))
				if led_cls != "NORMAL":
					play_sfx_requested.emit("edition_%s" % led_cls.to_lower())
			_top_down_auto_timer = maxf(_top_down_auto_timer, 1.35)
			if not rm:
				cam_kick_shake = maxf(cam_kick_shake, clampf(0.28 + (mult_f - 1.0) * 0.24, 0.28, 1.10))
			var lead_c: Dictionary = cards_arr[0] if not cards_arr.is_empty() and typeof(cards_arr[0]) == TYPE_DICTIONARY else {}
			var play_suit_id := str(lead_c.get("suit", public_state.get("active_suit", "CERVEN")))
			var play_suit_col: Color = Config.get_suit(play_suit_id).get("col", Color(0.92, 0.24, 0.26))
			if is_instance_valid(discard_suit_ring_mat):
				discard_suit_ring_mat.albedo_color = Color(play_suit_col.r, play_suit_col.g, play_suit_col.b, 0.88)
				discard_suit_ring_mat.emission = play_suit_col
				discard_suit_ring_mat.emission_energy_multiplier = 2.6
			Fx.ring(self, Vector3(0.0, 0.845, 0.0), play_suit_col, 0.52 + (mult_f - 1.0) * 0.14, 0.42, 0.04, 1.8, 5.0)
			MpAnim.play_card_flight_arc(self, from_p, center, play_suit_col, c_tier)
			if c_tier >= 2:
				MpAnim.play_combo_clash_volley(self, from_p, center, to_p, play_suit_col, c_tier)
			var lead_r_mp := str(lead_c.get("rank", ""))
			var lead_cls_mp := Catalog.normalize_card_class(str(lead_c.get("edition", "NORMAL")))
			if lead_r_mp == "7":
				MpAnim.play_seven_curse_chain(self, center, to_p)
			elif lead_r_mp == "E":
				MpAnim.play_ace_execution_lance(self, from_p, to_p, play_suit_col)
			elif lead_r_mp == "H":
				MpAnim.play_suit_shift_vortex(self, center, play_suit_col)
			if lead_r_mp == "D" or lead_cls_mp == "KNIGHT":
				MpAnim.play_shield_dome_pulse(self, from_p, c_tier >= 3)
			_play_seat_recoil(ts, from_p, to_p, clampf(0.65 + float(c_tier - 1) * 0.25, 0.65, 1.45))
			var mp_float_sz := 86 if c_tier >= 4 else (76 if c_tier == 3 else (66 if c_tier == 2 else 54))
			var mp_float_sc := clampf(1.35 + (mult_f - 1.0) * 0.22, 1.35, 2.05)
			Fx.float_number(self, center + Vector3(0.0, 0.30, 0.0), ("%d× +%d" % [c_tier, dmg_v]) if c_tier >= 2 else ("+%d" % dmg_v), play_suit_col.lightened(0.28), mp_float_sz, 0.30, 1.05, mp_float_sc)
			if not rm and bool(evt.get("has_sword", false)):
				SwordCardAnim.play_ancient_circle_sigil(self, lead_c, center)
			if not rm and tavern_env != null:
				tavern_env.trigger_suit_pulse(1.3)
				tavern_env.boost_impact(0.7, 1.2)
			elif tavern_env != null:
				tavern_env.trigger_suit_pulse(1.1)
			if not rm and bool(evt.get("has_sword", false)):
				SwordCardAnim.play_sword_card_mp_strike(
					self,
					lead_c,
					from_p,
					to_p,
					center,
					maxi(20, int(evt.get("dmg", 32))),
					clampf(1.0 + float(maxi(0, cards_arr.size() - 1)) * 0.4, 1.0, 2.5),
					bool(evt.get("is_knight", false))
				)
			if bool(evt.get("pierce_shield", false)):
				Fx.float_number(self, to_p + Vector3(0.0, 0.38, 0.0), "CRITICAL • SHIELD PIERCE!", Color(1.0, 0.86, 0.28), 64, 0.26, 1.0, 1.7)
			if not rm:
				cam_spring.trigger_score_recoil(int(evt.get("dmg", 32)) * 3, mult_f * 1.25, clampf(0.58 + (mult_f - 1.0) * 0.24, 0.58, 1.45))
				if c_tier >= 2 and is_inside_tree():
					var my_tok := _hitstop_token
					Engine.time_scale = 0.25
					get_tree().create_timer(0.045, true, false, true).timeout.connect(func():
						if my_tok == _hitstop_token:
							Engine.time_scale = 1.0
					)
		"ITEM_CAST":
			var fs_i := int(evt.get("from_seat", 0))
			var ts_i := int(evt.get("to_seat", 1))
			var it_id := str(evt.get("item_id", ""))
			var it_uid := str(evt.get("item_uid", ""))
			var item_info: Dictionary = Config.get_mp_item_info(it_id)
			if item_info.is_empty():
				item_info = {"name": it_id, "short": "Use", "col": Color.GOLD}
			var icol: Color = item_info.get("col", Color(0.96, 0.78, 0.34))
			var item_n: Node3D = null
			if fs_i == my_seat:
				if it_uid != "" and mp_item_3d_nodes.has(it_uid):
					item_n = mp_item_3d_nodes.get(it_uid) as Node3D
				elif mp_item_3d_nodes.has(it_id):
					item_n = mp_item_3d_nodes.get(it_id) as Node3D
			var origin_i := item_n.global_position if is_instance_valid(item_n) else _seat_world_pos(fs_i, 0.82)
			var target_i := _seat_world_pos(ts_i, 1.02) + Vector3(0.0, 0.32, 0.0)
			var fn_i := str(_get_pub_seat(fs_i).get("name", "P%d" % (fs_i + 1)))
			var shat := bool(evt.get("shattered", false))
			var u_left := int(evt.get("uses_left", 2))
			_append_combat_log("[color=#e4c1ff]%s[/color] used [b]%s[/b] (%s)" % [fn_i, str(item_info.get("name", it_id)), "SHATTERED!" if shat else ("%d/3" % u_left)])
			_show_calligraphic_banner("✦ %s" % str(item_info.get("name", it_id)).to_upper(), "%s (%s) • %s" % [fn_i, "SHATTERED!" if shat else ("%d/3 left" % u_left), str(item_info.get("short", "Activated"))], 2, 2.2)
			play_sfx_requested.emit("prop_coins")
			if fs_i == my_seat and is_instance_valid(item_n):
				_mp_item_anim_lock_until_ms = Time.get_ticks_msec() + (750 if shat else 620)
			Fx.play_complex_table_item_anim(self, item_n, origin_i, target_i, it_id, icol)
			if shat:
				Fx.float_number(self, origin_i + Vector3(0.0, 0.24, 0.0), "SHATTERED! (0/3)", Color(1.0, 0.36, 0.24), 48, 0.20, 0.85, 1.40)
				get_tree().create_timer(0.48).timeout.connect(func():
					if is_instance_valid(self):
						Fx.shatter_table_item(self, item_n, origin_i, icol)
						play_sfx_requested.emit("card_slam")
				)
			elif is_instance_valid(item_n):
				Fx.float_number(self, origin_i + Vector3(0.0, 0.22, 0.0), "%d/%d" % [u_left, MAX_MP_ITEM_USES], icol.lightened(0.3), 44, 0.16, 0.65, 1.25)
				var rtag := item_n.get_node_or_null("RelicHoverTag") as Label3D
				if rtag:
					rtag.text = "%s [%d/%d]\n(%s)" % [str(item_info.get("name", it_id)), u_left, MAX_MP_ITEM_USES, str(item_info.get("short", "Use"))]
		"PARRY_WINDUP":
			play_sfx_requested.emit("anim_sword_unsheathe")
			if not rm:
				cam_kick_shake = 0.55
			var pw_seat := int(evt.get("to_seat", my_seat))
			MpAnim.play_parry_windup_arena(self, _seat_world_pos(pw_seat, 0.90), center)
		"PARRY_DEFLECT":
			var fn2 := str(_get_pub_seat(int(evt.get("from_seat", 0))).get("name", "Defender"))
			var tn2 := str(_get_pub_seat(int(evt.get("to_seat", 1))).get("name", "Attacker"))
			_append_combat_log("[color=#d896ff]%s DEFLECTED[/color] execution back at %s (%d DMG)!" % [fn2, tn2, int(evt.get("dmg", 0))])
			play_sfx_requested.emit("shield_reflect")
			var fs2 := int(evt.get("from_seat", 0))
			var ts2 := int(evt.get("to_seat", 1))
			var df_pos2 := _seat_world_pos(fs2, 1.04)
			var at_pos2 := _seat_world_pos(ts2, 1.04)
			MpAnim.play_shield_reflect_ricochet(self, df_pos2, at_pos2)
			_play_seat_recoil(ts2, df_pos2, at_pos2, 1.3)
			if not rm:
				SwordCardAnim.play_sword_card_mp_strike(
					self,
					{"suit": "CERVEN", "rank": "K", "edition": "KNIGHT"},
					df_pos2,
					at_pos2,
					center,
					120,
					3.0,
					false
				)
				cam_kick_shake = 0.95
			Fx.float_number(self, center + Vector3(0.0, 0.38, 0.0), "MIRROR PARRY!", Color(1.0, 0.84, 0.28), 64, 0.26, 1.1, 1.7)
		"EXECUTION_KILL":
			var fn3 := str(_get_pub_seat(int(evt.get("from_seat", 0))).get("name", "Attacker"))
			var tn3 := str(_get_pub_seat(int(evt.get("to_seat", 1))).get("name", "Victim"))
			_append_combat_log("[color=#ff5252]%s EXECUTED %s[/color] (%s)!" % [fn3, tn3, str(evt.get("kind", "EXECUTION"))])
			play_sfx_requested.emit("card_ace_strike")
			var fs3 := int(evt.get("from_seat", 0))
			var ts3 := int(evt.get("to_seat", 1))
			var at_pos3 := _seat_world_pos(fs3, 1.05)
			var vpos := _seat_world_pos(ts3, 1.15)
			MpAnim.play_ace_execution_lance(self, at_pos3, vpos, Color(1.0, 0.28, 0.22))
			_play_seat_recoil(ts3, at_pos3, vpos, 1.5)
			if not rm:
				BlenderVfx.play_defeat_execution_anim(self, ts3 == my_seat, center, vpos)
				SwordCardAnim.play_sword_card_mp_strike(
					self,
					{"suit": "CERVEN", "rank": "E", "edition": "KNIGHT"},
					at_pos3,
					vpos,
					center.lerp(vpos, 0.5),
					150,
					3.5,
					true
				)
				Fx.ink_splat(self, vpos + Vector3(0.0, 0.25, 0.0), 42, 1.8)
				Fx.gold_flakes(self, vpos + Vector3(0.0, 0.28, 0.0), 38, 1.5)
				cam_kick_shake = 1.15
				cam_spring.trigger_score_recoil(300, 4.0, 1.1)
		"SHED_OVERDRIVE":
			var s_seat := int(evt.get("seat", 0))
			var fn_s := str(_get_pub_seat(s_seat).get("name", "Player"))
			_append_combat_log("[color=#7dff9e]%s[/color] triggered PRŠÍ OVERDRIVE (-42 AoE)!" % fn_s)
			var t_pts: Array = []
			for sk in seat_nodes.keys():
				if int(sk) != s_seat:
					t_pts.append(_seat_world_pos(int(sk), 0.90))
			MpAnim.play_shed_overdrive_nova(self, _seat_world_pos(s_seat, 0.90), center, t_pts)
		"BLOOD_DRAW":
			var b_seat_i := int(evt.get("seat", 0))
			var b_cnt := int(evt.get("count", 0))
			var fn_b := str(_get_pub_seat(b_seat_i).get("name", "Player"))
			_append_combat_log("[color=#ff7575]%s[/color] drew %d Blood-Tax cards (-%d DMG)!" % [fn_b, b_cnt, int(evt.get("dmg", 0))])
			var v_bpos := _seat_world_pos(b_seat_i, 0.95)
			MpAnim.play_blood_draw_siphon(self, center, v_bpos, b_cnt)
			_play_seat_recoil(b_seat_i, center, v_bpos, 0.85)
		"GHOST_ACT":
			var g_fs := int(evt.get("from_seat", 0))
			var g_ts := int(evt.get("to_seat", 1))
			var fn_g := str(_get_pub_seat(g_fs).get("name", "Ghost"))
			_append_combat_log("[color=#8be9fd]%s[/color] used %s" % [fn_g, str(evt.get("action", "GHOST"))])
			MpAnim.play_ghost_haunt_ritual(self, _seat_world_pos(g_fs, 0.95), _seat_world_pos(g_ts, 0.95))
		"CARD_DRAW":
			var cd_seat := int(evt.get("seat", 0))
			MpAnim.play_card_flight_arc(self, center, _seat_world_pos(cd_seat, 0.92), Color(0.84, 0.78, 0.62), 1)
		"CHRONOS_SAVE":
			var ch_seat := int(evt.get("seat", 0))
			var fn_ch := str(_get_pub_seat(ch_seat).get("name", "Duelist"))
			_append_combat_log("[color=#ffd966]%s[/color] triggered CHRONOS REWIND SAVE!" % fn_ch)
			_show_calligraphic_banner(LialoI18n.tr_text("CHRONOS REWIND!", "NÁVRAT CHRONU!"), LialoI18n.tr_text("%s escaped lethal fate!", "%s unikl jisté záhubě!") % fn_ch, 3, 2.2)
			MpAnim.play_chronos_rewind_save(self, _seat_world_pos(ch_seat, 0.92))
		"CHAOS_EVENT":
			var cid := str(evt.get("chaos_id", ""))
			var b_txt := str(evt.get("banner", "Chaos!"))
			for ce in Config.CHAOS_EVENTS:
				if str(ce.get("id", "")) == cid:
					b_txt = LialoI18n.tr_field(ce, "en", "cs")
					break
			_append_combat_log("[color=#ff9cf7]%s[/color]" % b_txt)
			_show_calligraphic_banner(LialoI18n.tr_text("CHAOS TIDE!", "PŘÍLIV CHAOSU!"), b_txt, 3, 2.6)
			if not rm:
				Fx.gold_flakes(self, center + Vector3(0.0, 0.25, 0.0), 30, 1.4)
		"SECRET_OBJECTIVE_DONE":
			var s_nm := str(_get_pub_seat(int(evt.get("seat", 0))).get("name", "Duelist"))
			var sec_msg := LialoI18n.tr_text("%s completed a Secret Objective!", "%s splnil tajný úkol!") % s_nm
			_append_combat_log("[color=#ffd966]%s[/color]" % sec_msg)
			_show_calligraphic_banner(LialoI18n.tr_text("SECRET CONTRACT FULFILLED!", "TAJNÁ SMLOUVA SPLNĚNA!"), sec_msg, 3, 2.5)
		"RAID_PHASE_SHIFT":
			var ph := int(evt.get("phase", 2))
			var tg := str(evt.get("telegraph", ""))
			var rp_title := LialoI18n.tr_text("KEEPER PHASE %d!", "STRÁŽCE FÁZE %d!") % ph
			var rp_sub := LialoI18n.tr_text("Telegraph: %s", "Předzvěst: %s") % tg
			_append_combat_log("[color=#ff6452]%s (%s)[/color]" % [rp_title, tg])
			_show_calligraphic_banner(rp_title, rp_sub, 4, 2.8)
			if not rm:
				cam_kick_shake = maxf(cam_kick_shake, 0.85)
		"CROWN_USURPED":
			var cn := str(evt.get("name", "Champion"))
			var was_claim := bool(evt.get("claimed", false))
			var c_title := LialoI18n.tr_text("CROWN CLAIMED!", "KORUNA ZÍSKÁNA!") if was_claim else LialoI18n.tr_text("CROWN USURPED!", "KORUNA UCHVÁCENA!")
			var c_sub := (LialoI18n.tr_text("%s seizes the Eternal Crown!", "%s bere Věčnou korunu!") if was_claim else LialoI18n.tr_text("%s dethrones the King (+30 Fl, +10 Shd)!", "%s sesadil Krále (+30 Fl, +10 Štít)!")) % cn
			_append_combat_log("[color=#ffe066]%s[/color]" % c_sub)
			_show_calligraphic_banner(c_title, c_sub, 3, 2.6)
		"PASSIVE_TRIGGER":
			var p_seat := int(evt.get("seat", -1))
			var p_s := _get_pub_seat(p_seat)
			var p_cid := str(evt.get("char_id", "CHAR_GUILLOTINE"))
			var p_info := Config.get_character_passive(p_cid, LialoI18n.get_language())
			var p_name := str(p_info.get("name", LialoI18n.tr_text("Passive", "Pasivní schopnost")))
			var p_line := LialoI18n.tr_text("%s: %s (+%d)", "%s: %s (+%d)") % [str(p_s.get("name", "Duelist")), p_name, int(evt.get("bonus", 0))]
			_append_combat_log("[color=#99e6ff]★ %s[/color]" % p_line)
			if not (is_instance_valid(calligraphic_banner_grp) and calligraphic_banner_grp.visible and _calligraphic_tier >= 2):
				_show_calligraphic_banner(p_name, p_line, 1, 2.0)
			if not rm and p_seat >= 0:
				Fx.gold_flakes(self, _seat_world_pos(p_seat, 0.92), 18, 0.85)
		"TURN_TIMEOUT":
			var t_seat := int(evt.get("seat", -1))
			var t_s := _get_pub_seat(t_seat)
			var t_msg := LialoI18n.tr_text("%s timed out — auto-drew!", "%s vypršel čas — automatické líznutí!") % str(t_s.get("name", "Duelist"))
			_append_combat_log("[color=#f6ad55]%s[/color]" % t_msg)


func _on_match_ended(winner_seat: int, summary: Dictionary) -> void:
	var dir := _ensure_presentation_director()
	var you_won_evt := (winner_seat == my_seat)
	var winner_ids: Array = []
	for ws in summary.get("winner_seats", [winner_seat]):
		winner_ids.append(_seat_actor_id(int(ws)))
	var term_evt := dir.make_event(
		"victory" if you_won_evt else "defeat",
		"seat_%d" % winner_seat,
		"seat_%d" % my_seat,
		{"winner_seat": winner_seat, "winner_ids": winner_ids, "rounds": int(summary.get("rounds", 1))},
		{"reduced_motion": UiMotion.is_reduced_motion()},
		"",
		-1,
		"terminal_outcome"
	)
	dir.submit_event(term_evt)
	parry_panel.visible = false
	ghost_panel.visible = false
	_rematch_voted = false
	_rematch_other_waiting = false
	var wname := str(summary.get("winner_name", "Champion"))
	var you_won := (winner_seat == my_seat)
	victory_lbl.text = LialoI18n.tr_key("ui.mp_battle.victory_header", {
		"outcome": LialoI18n.tr_key("ui.mp_battle.outcome_win", {}, "VICTORY! LAST DUELIST STANDING!") if you_won else LialoI18n.tr_key("ui.mp_battle.outcome_loss", {}, "DEFEATED AT THE TAVERN TABLE"),
		"name": wname,
		"rounds": int(summary.get("rounds", 1)),
	}, "%s\nChampion: %s (%d Turns)" % [
		"VICTORY! LAST DUELIST STANDING!" if you_won else "DEFEATED AT THE TAVERN TABLE",
		wname,
		int(summary.get("rounds", 1)),
	])
	if is_instance_valid(victory_stats_lbl):
		var stat_lines: PackedStringArray = []
		for s_raw in summary.get("seats", []):
			if s_raw is Dictionary:
				var sd := s_raw as Dictionary
				var tag := LialoI18n.tr_key("ui.mp_battle.winner_tag", {}, "[WINNER] ") if int(sd.get("seat_idx", -1)) == winner_seat else "• "
				stat_lines.append(LialoI18n.tr_key("ui.mp_battle.victory_stat_row", {
					"tag": tag,
					"name": str(sd.get("name", "Player")),
					"hp": int(sd.get("hp", 0)),
					"kills": int(sd.get("kills", 0)),
				}, "%s%s  —  %d HP  |  %d Kills" % [tag, str(sd.get("name", "Player")), int(sd.get("hp", 0)), int(sd.get("kills", 0))]))
		victory_stats_lbl.text = "\n".join(stat_lines)
	if is_instance_valid(lobby_keep_btn):
		var is_h := (mp_net != null and bool(mp_net.get("is_host")))
		lobby_keep_btn.disabled = not is_h
		lobby_keep_btn.tooltip_text = LialoI18n.tr_key("ui.mp_battle.keep_lobby_host", {}, "Keep everyone connected and return to Tavern Lobby") if is_h else LialoI18n.tr_key("ui.mp_battle.keep_lobby_client", {}, "Only Host can return table to Lobby")
	if is_instance_valid(rematch_btn):
		rematch_btn.text = LialoI18n.tr_key("ui.mp_battle.send_rematch", {}, "SEND REMATCH")
		rematch_btn.scale = Vector2.ONE
	if is_instance_valid(rematch_status_lbl):
		rematch_status_lbl.text = ""
	var focus_seat := my_seat
	if you_won:
		focus_seat = (my_seat + 1) % 2
		for s in seat_nodes.keys():
			if int(s) != my_seat:
				focus_seat = int(s)
				break
	if not UiMotion.is_reduced_motion():
		BlenderVfx.play_defeat_execution_anim(
			self,
			not you_won,
			global_position + Vector3(0.0, 0.85, 0.0),
			_seat_world_pos(focus_seat, 1.0)
		)
	if is_instance_valid(victory_panel):
		if UiMotion.is_reduced_motion():
			victory_panel.visible = true
			victory_panel.modulate.a = 0.0
			var tw_rm := victory_panel.create_tween()
			tw_rm.tween_property(victory_panel, "modulate:a", 1.0, 0.18)
		else:
			victory_panel.visible = false
			victory_panel.modulate.a = 0.0
			var tw := victory_panel.create_tween()
			tw.tween_interval(3.60)
			tw.tween_callback(func():
				if is_instance_valid(victory_panel):
					victory_panel.visible = true
			)
			tw.tween_property(victory_panel, "modulate:a", 1.0, 0.40)


func _on_rematch_state_updated(state: Dictionary) -> void:
	if state.is_empty():
		_rematch_voted = false
		_rematch_other_waiting = false
		if is_instance_valid(rematch_status_lbl):
			rematch_status_lbl.text = ""
		if is_instance_valid(rematch_btn):
			rematch_btn.text = LialoI18n.tr_key("ui.mp_battle.send_rematch", {}, "SEND REMATCH")
			rematch_btn.scale = Vector2.ONE
		return
	var r_cnt := int(state.get("ready_count", 0))
	var tot := int(state.get("total_humans", 1))
	var req := str(state.get("requester_name", ""))
	var voted_peers: Array = state.get("voted_peers", [])
	var my_pid := int(mp_net.get("my_peer_id")) if mp_net != null else 1
	_rematch_voted = (my_pid in voted_peers)
	_rematch_other_waiting = (r_cnt > 0 and not _rematch_voted)
	if is_instance_valid(rematch_btn):
		rematch_btn.text = LialoI18n.tr_key("ui.mp_battle.rematch_ready", {"ready": r_cnt, "total": tot}, "REMATCH READY (%d/%d)" % [r_cnt, tot]) if _rematch_voted else (LialoI18n.tr_key("ui.mp_battle.rematch_accept", {"ready": r_cnt, "total": tot}, "ACCEPT REMATCH (%d/%d)!" % [r_cnt, tot]) if _rematch_other_waiting else LialoI18n.tr_key("ui.mp_battle.send_rematch", {}, "SEND REMATCH"))
		if not _rematch_other_waiting:
			rematch_btn.scale = Vector2.ONE
	if is_instance_valid(rematch_status_lbl):
		if r_cnt <= 0:
			rematch_status_lbl.text = ""
		elif _rematch_voted:
			rematch_status_lbl.text = LialoI18n.tr_key("ui.mp_battle.rematch_waiting", {"ready": r_cnt, "total": tot}, "Waiting for opponent to accept rematch (%d/%d)..." % [r_cnt, tot])
		else:
			var who := req if not req.is_empty() else LialoI18n.tr_key("ui.mp_battle.opponent_fallback", {}, "Opponent")
			rematch_status_lbl.text = LialoI18n.tr_key("ui.mp_battle.rematch_requested", {"name": who, "ready": r_cnt, "total": tot}, "%s wants a REMATCH! (%d/%d ready)" % [who, r_cnt, tot])


# ---------------------------------------------------------------------------
# UI Builders
# ---------------------------------------------------------------------------

func _setup_mp_fpp_hand() -> void:
	player_hand_anchor = Node3D.new()
	player_hand_anchor.name = "MpPlayerHandAnchor"
	player_hand_anchor.position = HAND_POS_UP
	player_hand_anchor.rotation_degrees = HAND_ROT_UP
	add_child(player_hand_anchor)

	player_glove_left_mesh = _create_mp_glove_mesh(false)
	player_glove_left_mesh.position = Vector3(-0.34, -0.04, 0.05)
	player_glove_left_mesh.rotation_degrees = Vector3(32.0, -26.0, 20.0)
	player_hand_anchor.add_child(player_glove_left_mesh)

	player_glove_right_mesh = _create_mp_glove_mesh(true)
	player_glove_right_mesh.position = Vector3(0.34, -0.04, 0.05)
	player_glove_right_mesh.rotation_degrees = Vector3(32.0, 26.0, -20.0)
	player_hand_anchor.add_child(player_glove_right_mesh)

	mp_items_rack_root = Node3D.new()
	mp_items_rack_root.name = "MpTableItemsRack"
	mp_items_rack_root.position = Vector3(0.0, 0.816, 0.0)
	add_child(mp_items_rack_root)


func _create_mp_glove_mesh(is_right: bool) -> Node3D:
	var root := Node3D.new()
	var side := 1.0 if is_right else -1.0
	var g_mat := Toon.mat(Color(0.44, 0.28, 0.17), "res://assets/gloves/glove_leather.png", 0.0022)
	var strap_mat := Toon.mat(Color(0.25, 0.16, 0.10), "res://assets/gloves/glove_leather.png", 0.0018)
	var brass_mat := Toon.mat(Color(0.84, 0.64, 0.24), "", 0.0016)

	var cuff := MeshInstance3D.new()
	var cmesh := CylinderMesh.new()
	cmesh.top_radius = 0.039; cmesh.bottom_radius = 0.052; cmesh.height = 0.11; cmesh.radial_segments = 16
	cuff.mesh = cmesh
	cuff.position = Vector3(side * 0.010, -0.018, 0.088)
	cuff.rotation_degrees = Vector3(78.0, -side * 5.0, 0.0)
	cuff.material_override = g_mat
	root.add_child(cuff)

	var palm := MeshInstance3D.new()
	var pbox := BoxMesh.new()
	pbox.size = Vector3(0.072, 0.026, 0.078)
	palm.mesh = pbox
	palm.material_override = g_mat
	root.add_child(palm)

	var strap := MeshInstance3D.new()
	var sbox := BoxMesh.new()
	sbox.size = Vector3(0.080, 0.028, 0.018)
	strap.mesh = sbox
	strap.position = Vector3(0.0, 0.004, 0.052)
	strap.material_override = strap_mat
	root.add_child(strap)

	var buckle := MeshInstance3D.new()
	var bbox := BoxMesh.new()
	bbox.size = Vector3(0.014, 0.014, 0.016)
	buckle.mesh = bbox
	buckle.position = Vector3(side * 0.040, 0.006, 0.052)
	buckle.material_override = brass_mat
	root.add_child(buckle)

	for fi in range(4):
		var fm := MeshInstance3D.new()
		var fcap := CapsuleMesh.new()
		fcap.radius = 0.008; fcap.height = 0.052
		fm.mesh = fcap
		fm.position = Vector3((-0.024 + float(fi) * 0.016), -0.004, -0.048)
		fm.rotation_degrees = Vector3(84.0, 0.0, 0.0)
		fm.material_override = g_mat
		root.add_child(fm)
	return root


func _is_mp_card_playable(c_data: Dictionary) -> bool:
	var my_pub := _get_pub_seat(my_seat)
	var my_turn: bool = (int(public_state.get("turn_seat", -1)) == my_seat) and public_state.get("pending_parry", {}).is_empty() and bool(my_pub.get("alive", true))
	if not my_turn:
		return false
	var r := str(c_data.get("rank", ""))
	if int(public_state.get("pending_draw_stack", 0)) > 0:
		return r == "7"
	if bool(my_pub.get("hollow_mask_active", false)) or r in ["H", "PWR"] or bool(c_data.get("wild", false)):
		return true
	var top_c: Dictionary = public_state.get("top_card", {})
	var top_r := str(top_c.get("rank", ""))
	var act_s := str(public_state.get("active_suit", "CERVEN"))
	return str(c_data.get("suit", "")) == act_s or r == top_r


func _can_stage_with_selection(c_data: Dictionary) -> bool:
	if selected_indices.is_empty():
		return true
	var first_c: Dictionary = my_hand[selected_indices[0]] if selected_indices[0] >= 0 and selected_indices[0] < my_hand.size() else {}
	var base_r := str(first_c.get("rank", ""))
	var r := str(c_data.get("rank", ""))
	return r == base_r or base_r == "PWR" or r == "PWR" or bool(c_data.get("wild", false))


func _build_mp_3d_card_node(card_data: Dictionary, border_col: Color) -> Node3D:
	var card_root := Node3D.new()
	var p_id := str(card_data.get("power_id", ""))
	var is_power := (p_id != "")
	var ed_id := Catalog.normalize_card_class(str(card_data.get("edition", "NORMAL")))
	var ed_info := Catalog.get_card_class(ed_id)
	var shader_ed_id := int(ed_info.get("shader_id", 0))
	var acc_col: Color = card_data.get("accent", ed_info.get("col", Color(1.0, 0.84, 0.32)))

	var mesh_inst := MeshInstance3D.new()
	mesh_inst.name = "CardFaceMesh"
	var qquad := QuadMesh.new()
	qquad.size = Vector2(0.185, 0.275)
	mesh_inst.mesh = qquad
	mesh_inst.position = Vector3(0.0, 0.0, 0.0026)

	var tex_path := "res://assets/cards/%s.png" % p_id if is_power else "res://assets/cards/%s_%s.png" % [str(card_data.get("suit", "CERVEN")), str(card_data.get("rank", "8"))]
	var has_tex := ResourceLoader.exists(tex_path)
	var smat := ShaderMaterial.new()
	smat.shader = CARD_FX_SHADER
	smat.set_shader_parameter("use_texture", has_tex)
	if has_tex:
		smat.set_shader_parameter("albedo_tex", load(tex_path))
	smat.set_shader_parameter("albedo", Color(0.95, 0.92, 0.85) if has_tex else Color(0.24, 0.18, 0.30))
	smat.set_shader_parameter("edition_id", shader_ed_id)
	smat.set_shader_parameter("is_power_card", 1.0 if is_power else 0.0)
	smat.set_shader_parameter("is_back", 0.0)
	smat.set_shader_parameter("accent_color", acc_col)
	smat.set_shader_parameter("hover_glow", 0.0)
	smat.set_shader_parameter("playable", 1.0)
	smat.set_shader_parameter("mage_charge", 0.5 if ed_id == "MAGE" else 0.0)
	mesh_inst.material_override = smat
	card_root.add_child(mesh_inst)

	var is_knight := (ed_id == "KNIGHT")
	var is_mage := (ed_id == "MAGE")
	var rim := MeshInstance3D.new()
	var rbox := BoxMesh.new()
	rbox.size = Vector3(0.200 if is_knight else (0.202 if is_mage else 0.194), 0.290 if is_knight else (0.292 if is_mage else 0.284), 0.0072 if is_knight else (0.0055 if is_mage else 0.004))
	rim.mesh = rbox
	rim.position = Vector3(0.0, 0.0, -0.0020 if is_knight else (-0.0022 if is_mage else 0.0))
	var rim_emit := border_col * 0.55 if (is_power or shader_ed_id > 0) else Color.BLACK
	rim.material_override = Toon.mat(border_col, "", 0.0, Vector2.ONE, rim_emit)
	card_root.add_child(rim)

	if is_mage:
		var halo := MeshInstance3D.new()
		halo.name = "MageArcaneRimHalo"
		var hbox := BoxMesh.new(); hbox.size = Vector3(0.214, 0.306, 0.0025)
		halo.mesh = hbox; halo.position = Vector3(0.0, 0.0, -0.0046)
		var hmat := StandardMaterial3D.new()
		hmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		hmat.albedo_color = Color(0.28, 0.68, 1.0, 0.42)
		hmat.emission_enabled = true
		hmat.emission = acc_col.lerp(Color(0.32, 0.74, 1.0), 0.5)
		hmat.emission_energy_multiplier = 1.4
		halo.material_override = hmat
		card_root.add_child(halo)

	if shader_ed_id > 0:
		Fx.attach_card_class_aura(card_root, shader_ed_id, acc_col)

	if is_power:
		var c_lbl := Label3D.new()
		c_lbl.text = str(card_data.get("short", card_data.get("rname", "PWR")))
		c_lbl.font = _font_display
		c_lbl.modulate = Color(1.0, 0.96, 0.88)
		c_lbl.outline_size = 6
		c_lbl.font_size = 20
		c_lbl.pixel_size = 0.0012
		c_lbl.position = Vector3(0.0, 0.020, 0.0045)
		card_root.add_child(c_lbl)

	if shader_ed_id > 0:
		var ed_lbl := Label3D.new()
		ed_lbl.text = "MAGE" if is_mage else str(ed_info.get("badge", ed_id))
		ed_lbl.font = _font_display
		ed_lbl.modulate = acc_col
		ed_lbl.font_size = 13
		ed_lbl.outline_size = 5
		ed_lbl.pixel_size = 0.00090
		ed_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ed_lbl.position = Vector3(0.0, 0.108, 0.0044)
		card_root.add_child(ed_lbl)

	var pts_lbl := Label3D.new()
	pts_lbl.name = "PtsLabel"
	pts_lbl.text = "+%d pts" % int(card_data.get("pts", 10))
	pts_lbl.font = _font_display
	pts_lbl.modulate = Color(1.0, 0.92, 0.56)
	pts_lbl.outline_modulate = Color(0.05, 0.03, 0.02)
	pts_lbl.outline_size = 3
	pts_lbl.font_size = 16
	pts_lbl.pixel_size = 0.00120
	pts_lbl.position = Vector3(0.0, -0.112, 0.0042)
	card_root.add_child(pts_lbl)

	return card_root


func _rebuild_local_hand_ui() -> void:
	if is_instance_valid(hand_bar):
		for c in hand_bar.get_children():
			c.queue_free()
	for n in player_card_nodes:
		if is_instance_valid(n):
			n.queue_free()
	player_card_nodes.clear()
	if not is_instance_valid(player_hand_anchor):
		return

	var p_cnt := my_hand.size()
	var p_mid := (p_cnt - 1) * 0.5
	for i in range(p_cnt):
		var c_data: Dictionary = my_hand[i]
		var playable := _is_mp_card_playable(c_data)
		var is_staged := i in selected_indices
		var can_chain := (not is_staged) and (not selected_indices.is_empty()) and _can_stage_with_selection(c_data)
		var border := Color(0.24, 0.86, 0.52) if playable else Color(0.35, 0.38, 0.44)
		if is_staged:
			border = Color(1.0, 0.88, 0.24)
		elif can_chain:
			border = Color(1.0, 0.64, 0.18)

		var c_node := _build_mp_3d_card_node(c_data, border)
		var step_w := clampf(0.154 - float(maxi(0, p_cnt - 5)) * 0.007, 0.118, 0.154)
		var norm := (float(i) - p_mid) / maxf(1.0, p_mid)
		var spread_x := (float(i) - p_mid) * step_w
		var arc_y := -pow(absf(float(i) - p_mid), 1.42) * 0.013 + 0.014
		var depth_z := float(i) * 0.0075 + (1.0 - absf(norm)) * 0.010
		var tilt_z := -(float(i) - p_mid) * clampf(5.0 - float(maxi(0, p_cnt - 6)) * 0.30, 3.2, 5.0)
		var tilt_y := -(float(i) - p_mid) * 1.5

		c_node.position = Vector3(spread_x, arc_y, depth_z)
		c_node.rotation_degrees = Vector3(0.0, tilt_y, tilt_z)
		c_node.set_meta("base_pos", c_node.position)
		c_node.set_meta("base_rot", c_node.rotation_degrees)
		c_node.set_meta("is_playable", playable or can_chain)

		if is_staged:
			var badge_lbl := Label3D.new()
			badge_lbl.text = "+"
			badge_lbl.font = _font_display
			badge_lbl.modulate = Color(1.0, 0.90, 0.22)
			badge_lbl.font_size = 34
			badge_lbl.pixel_size = 0.0018
			badge_lbl.position = Vector3(0.058, 0.106, 0.005)
			c_node.add_child(badge_lbl)

		var area := Area3D.new()
		area.set_meta("mp_card_index", i)
		var col := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(0.18, 0.27, 0.025)
		col.shape = box
		area.add_child(col)
		c_node.add_child(area)

		player_hand_anchor.add_child(c_node)
		player_card_nodes.append(c_node)


func _rebuild_local_items_ui() -> void:
	var now_ms := Time.get_ticks_msec()
	if now_ms < _mp_item_anim_lock_until_ms and is_inside_tree():
		if not _mp_item_rebuild_pending:
			_mp_item_rebuild_pending = true
			var wait_sec := float(_mp_item_anim_lock_until_ms - now_ms) / 1000.0 + 0.03
			get_tree().create_timer(wait_sec).timeout.connect(func():
				if is_instance_valid(self):
					_mp_item_rebuild_pending = false
					_rebuild_local_items_ui()
			)
		return
	if is_instance_valid(items_bar):
		for c in items_bar.get_children():
			c.queue_free()
	for rn in mp_item_3d_nodes.values():
		if is_instance_valid(rn):
			(rn as Node3D).queue_free()
	mp_item_3d_nodes.clear()
	if not is_instance_valid(mp_items_rack_root):
		return

	var item_slots: Array[Vector3] = [
		Vector3(0.32, 0.0, 0.52),
		Vector3(0.52, 0.0, 0.40),
	]
	var max_relics := mini(my_items.size(), Catalog.MAX_ACTIVE_RELICS)
	for idx_i in range(max_relics):
		var it_entry = my_items[idx_i]
		var it_id := Config.get_item_id(it_entry)
		var it_uid := Config.get_item_uid(it_entry, idx_i)
		var info: Dictionary = Config.get_mp_item_info(it_id)
		if info.is_empty():
			info = {"name": it_id, "short": "Use", "col": Color.GOLD}
		var icol: Color = info.get("col", Color(0.95, 0.80, 0.32))
		var used_cnt := int(mp_item_uses.get(it_uid, (it_entry as Dictionary).get("uses", 0) if it_entry is Dictionary else 0))
		var rem_uses := maxi(0, MAX_MP_ITEM_USES - used_cnt)
		if rem_uses <= 0:
			continue
		var ped := Node3D.new()
		ped.name = "MpItem_" + it_uid.replace("#", "_")
		ped.position = item_slots[idx_i % item_slots.size()]

		var mesh_key := it_id if it_id.begins_with("TRELIC_") else str(MP_ITEM_MESH_MAP.get(it_id, "TRELIC_BLOOD_SEAL"))
		var imodel := RelicMesh.build_relic_3d_mesh(mesh_key, icol)
		imodel.scale = Vector3(1.24, 1.24, 1.24)
		ped.add_child(imodel)

		var lbl3d := Label3D.new()
		lbl3d.name = "RelicHoverTag"
		lbl3d.text = "%s [%d/%d]\n(%s)" % [str(info.get("name", it_id)), rem_uses, MAX_MP_ITEM_USES, str(info.get("short", "Use"))]
		lbl3d.font = _font_display
		lbl3d.modulate = icol.lightened(0.42)
		lbl3d.font_size = 11
		lbl3d.outline_size = 5
		lbl3d.pixel_size = 0.0012
		lbl3d.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl3d.position = Vector3(0.0, 0.22, 0.0)
		lbl3d.visible = false
		ped.add_child(lbl3d)

		var area := Area3D.new()
		area.set_meta("mp_item_id", it_id)
		area.set_meta("mp_item_uid", it_uid)
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new(); box.size = Vector3(0.18, 0.24, 0.18)
		cs.shape = box; cs.position = Vector3(0.0, 0.10, 0.0)
		area.add_child(cs)
		ped.add_child(area)

		ped.set_meta("base_pos", ped.position)
		ped.set_meta("base_scale", Vector3.ONE)
		ped.set_meta("base_rot", ped.rotation_degrees)
		mp_items_rack_root.add_child(ped)
		mp_item_3d_nodes[it_uid] = ped


func _play_mp_table_items_intro_showcase() -> void:
	var list_n: Array[Node3D] = []
	for rn in mp_item_3d_nodes.values():
		if is_instance_valid(rn):
			list_n.append(rn as Node3D)
	if seat_nodes.has(my_seat):
		var sw := seat_nodes[my_seat].get("sword") as Node3D
		if is_instance_valid(sw):
			list_n.append(sw)
	var rm := UiMotion.is_reduced_motion()
	for si in range(list_n.size()):
		var sn: Node3D = list_n[si]
		var bp: Vector3 = sn.get_meta("base_pos", sn.position)
		var bs: Vector3 = sn.get_meta("base_scale", sn.scale)
		var br: Vector3 = sn.get_meta("base_rot", sn.rotation_degrees)
		sn.set_meta("base_pos", bp); sn.set_meta("base_scale", bs); sn.set_meta("base_rot", br)
		if rm:
			sn.position = bp
			sn.scale = bs
			sn.rotation_degrees = br
			Fx.ring(self, sn.global_position + Vector3(0, 0.05, 0), Color(1.0, 0.82, 0.36), 0.24, 0.35, 0.04, 1.8, 6.0)
			if si == 0:
				play_sfx_requested.emit("card_hover")
			continue
		var tw := sn.create_tween()
		if si > 0:
			tw.tween_interval(0.09 * float(si))
		tw.tween_callback(func():
			if is_instance_valid(self) and is_instance_valid(sn):
				Fx.ring(self, sn.global_position + Vector3(0, 0.05, 0), Color(1.0, 0.82, 0.36), 0.24, 0.35, 0.04, 1.8, 6.0)
				play_sfx_requested.emit("card_hover")
		)
		tw.tween_property(sn, "position:y", bp.y + 0.18, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(sn, "scale", bs * 1.24, 0.15)
		tw.parallel().tween_property(sn, "rotation_degrees:y", br.y + 360.0, 0.34).set_trans(Tween.TRANS_CUBIC)
		tw.tween_property(sn, "position:y", bp.y, 0.16).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(sn, "scale", bs, 0.16)
		_active_prop_tweens.append({"node": sn, "tween": tw, "base_pos": bp, "base_rot": br, "base_scale": bs})


func _trigger_mp_tavern_prop(prop_id: String) -> void:
	if tavern_env == null:
		return
	var node: Node3D = null
	match prop_id:
		"mug":
			node = tavern_env.tavern_mug_root
			play_sfx_requested.emit("prop_tankard")
			_toast_msg = "Cheers to a bloody duel!"
		"coins":
			node = tavern_env.tavern_coins_root
			play_sfx_requested.emit("prop_coins")
			_toast_msg = "Florin Pouch jingles!"
		"dice":
			node = tavern_env.tavern_dice_root
			play_sfx_requested.emit("prop_dice")
			_toast_msg = "Rolled %d & %d!" % [(randi() % 6) + 1, (randi() % 6) + 1]
		"bell":
			node = tavern_env.tavern_bell_root
			play_sfx_requested.emit("ui_click")
			_toast_msg = "Tavern Bell rings!"
	_toast_timer = 1.6
	if _toast_msg != "":
		_show_calligraphic_banner(_toast_msg, "", 1, 2.0)
	if is_instance_valid(node) and is_inside_tree():
		var bp: Vector3 = node.get_meta("base_pos", node.position)
		var br: Vector3 = node.get_meta("base_rot", node.rotation_degrees)
		var bs: Vector3 = node.get_meta("base_scale", node.scale)
		if UiMotion.is_reduced_motion():
			node.position = bp
			node.rotation_degrees = br
			node.scale = bs
			Fx.ring(self, node.global_position + Vector3(0.0, 0.05, 0.0), Color(0.98, 0.80, 0.34), 0.24, 0.30, 0.03, 1.5, 4.0)
			return
		var tw := UiMotion.replace_tween(node, "mp_prop")
		tw.tween_property(node, "position:y", bp.y + 0.09, 0.11).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(node, "rotation_degrees:y", node.rotation_degrees.y + (180.0 if prop_id == "dice" else 28.0), 0.18)
		tw.tween_property(node, "position:y", bp.y, 0.16).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		_active_prop_tweens.append({"node": node, "tween": tw, "base_pos": bp, "base_rot": br, "base_scale": bs})


func _update_mp_hover_and_cursor(delta: float, blocked: bool) -> void:
	hovered_card_idx = -1
	hovered_item_id = ""
	hovered_item_uid = ""
	hovered_draw_deck = false
	hovered_tavern_prop = ""

	if not blocked and is_instance_valid(cam):
		var vp := get_viewport()
		var vp_r := vp.get_visible_rect() if vp != null else Rect2(0, 0, 1280, 720)
		var mpos := _mp_cursor_pos
		if mpos.x >= 0.0 and mpos.y >= 0.0 and vp_r.size.x > 4.0 and vp_r.size.y > 4.0:
			var w3d := get_world_3d()
			if w3d != null and w3d.direct_space_state != null:
				var r_orig := cam.project_ray_origin(mpos)
				var r_dir := cam.project_ray_normal(mpos)
				var q := PhysicsRayQueryParameters3D.create(r_orig, r_orig + r_dir * 8.0)
				q.collide_with_areas = true
				q.collide_with_bodies = false
				var hit := w3d.direct_space_state.intersect_ray(q)
				if not hit.is_empty():
					var coll = hit.get("collider")
					if coll is Area3D:
						var ca := coll as Area3D
						if ca.has_meta("mp_card_index") and not top_down_manual:
							hovered_card_idx = int(ca.get_meta("mp_card_index", -1))
						elif ca.has_meta("mp_item_id"):
							hovered_item_id = str(ca.get_meta("mp_item_id", ""))
							hovered_item_uid = str(ca.get_meta("mp_item_uid", hovered_item_id))
						elif ca.has_meta("mp_draw_deck"):
							hovered_draw_deck = true
						elif ca.has_meta("mp_tavern_prop"):
							hovered_tavern_prop = str(ca.get_meta("mp_tavern_prop", ""))

	# Animate 3D hand card hover lift + shader glow
	var rm_hov := UiMotion.is_reduced_motion()
	for i in range(player_card_nodes.size()):
		var cn := player_card_nodes[i]
		if not is_instance_valid(cn):
			continue
		var bp: Vector3 = cn.get_meta("base_pos", cn.position)
		var is_hov := (i == hovered_card_idx)
		var is_stg := (i in selected_indices)
		if rm_hov:
			cn.position = bp + (Vector3(0.0, 0.025, 0.012) if is_stg else Vector3.ZERO)
			if not UiMotion.has_active_tween(cn, "card_stage"):
				cn.scale = Vector3.ONE
		else:
			var sm_t := 1.0 - exp(-14.0 * delta)
			var tgt_p := bp + (Vector3(0.0, 0.085, 0.045) if is_hov else (Vector3(0.0, 0.035, 0.015) if is_stg else Vector3.ZERO))
			var tgt_s := Vector3(1.14, 1.14, 1.14) if is_hov else (Vector3(1.065, 1.065, 1.065) if is_stg else Vector3.ONE)
			cn.position = cn.position.lerp(tgt_p, sm_t)
			if not UiMotion.has_active_tween(cn, "card_stage"):
				cn.scale = cn.scale.lerp(tgt_s, sm_t)
		var fm := cn.get_node_or_null("CardFaceMesh") as MeshInstance3D
		if fm and fm.material_override is ShaderMaterial:
			(fm.material_override as ShaderMaterial).set_shader_parameter("hover_glow", 1.0 if is_hov else (0.55 if is_stg else 0.0))

	# Animate 3D tabletop OP item hover lift + hover tag
	for k_it in mp_item_3d_nodes.keys():
		var in_node := mp_item_3d_nodes[k_it] as Node3D
		if not is_instance_valid(in_node) or not in_node.visible:
			continue
		var bp_i: Vector3 = in_node.get_meta("base_pos", in_node.position)
		var is_ih := (str(k_it) == hovered_item_uid)
		if rm_hov:
			in_node.position = bp_i
			in_node.scale = Vector3.ONE
		else:
			in_node.position = in_node.position.lerp(bp_i + (Vector3(0.0, 0.06, 0.0) if is_ih else Vector3.ZERO), clampf(delta * 12.0, 0.0, 1.0))
			in_node.scale = in_node.scale.lerp(Vector3(1.24, 1.24, 1.24) if is_ih else Vector3.ONE, clampf(delta * 12.0, 0.0, 1.0))
		var tag := in_node.get_node_or_null("RelicHoverTag") as Label3D
		if tag:
			tag.visible = is_ih

	# Update bottom-right hover inspect card/item tooltip
	var nkey := "%d|%s|%s|%s" % [hovered_card_idx, hovered_item_uid, str(hovered_draw_deck), hovered_tavern_prop]
	if nkey != _hover_cache_key and is_instance_valid(hover_inspect_panel):
		_hover_cache_key = nkey
		if hovered_card_idx >= 0 and hovered_card_idx < my_hand.size():
			var hc: Dictionary = my_hand[hovered_card_idx]
			var s_o := Config.get_suit(str(hc.get("suit", "CERVEN")))
			var pid_h := str(hc.get("power_id", ""))
			hover_inspect_title.text = LialoI18n.tr_text(str(hc.get("rname", "Card")), str(hc.get("rname_cs", ""))) if pid_h != "" else "%s %s" % [s_o["sym"], str(hc.get("rank", "?"))]
			var hc_pts := int(hc.get("pts", 10))
			hover_inspect_sub.text = LialoI18n.tr_key("ui.mp_battle.hover_card_sub", {"cls": Catalog.normalize_card_class(str(hc.get("edition", "NORMAL"))), "pts": hc_pts}, "%s · +%d pts" % [Catalog.normalize_card_class(str(hc.get("edition", "NORMAL"))), hc_pts])
			hover_inspect_desc.text = LialoI18n.tr_text(str(hc.get("desc", "Left-click: Play now  |  Right-click: Stage for Combo!")), str(hc.get("desc_cs", "")))
			hover_inspect_panel.visible = true
		elif hovered_item_id != "":
			var ii: Dictionary = Config.get_mp_item_info(hovered_item_id)
			var rem_i := maxi(0, MAX_MP_ITEM_USES - int(mp_item_uses.get(hovered_item_uid, 0)))
			hover_inspect_title.text = "%s [%d/%d]" % [LialoI18n.tr_field(ii, "name", "name_cs"), rem_i, MAX_MP_ITEM_USES]
			hover_inspect_sub.text = LialoI18n.tr_field(ii, "short", "short_cs") if ii.has("short") else LialoI18n.tr_key("ui.mp_battle.table_relic_sub", {}, "Table Relic")
			hover_inspect_desc.text = LialoI18n.tr_field(ii, "desc", "desc_cs") if ii.has("desc") else LialoI18n.tr_key("ui.mp_battle.hover_relic_desc", {}, "LMB: Activate on table  |  RMB: Inspect 3D")
			hover_inspect_panel.visible = true
		elif hovered_draw_deck:
			var tx := int(public_state.get("pending_draw_stack", 0))
			hover_inspect_title.text = LialoI18n.tr_key("ui.mp_battle.draw_deck_title", {}, "Draw Deck")
			hover_inspect_sub.text = LialoI18n.tr_key("ui.mp_battle.blood_tax_sub", {"tax": tx}, "Blood Tax +%d cards" % tx) if tx > 0 else LialoI18n.tr_key("ui.mp_battle.draw_one_sub", {}, "Draw 1 card & end turn")
			hover_inspect_desc.text = LialoI18n.tr_key("ui.mp_battle.draw_deck_desc", {}, "Click 3D deck on the table to draw.")
			hover_inspect_panel.visible = true
		elif hovered_tavern_prop != "":
			hover_inspect_title.text = LialoI18n.tr_key("ui.mp_battle.tavern_prop_title", {}, "Tavern Prop")
			hover_inspect_sub.text = hovered_tavern_prop.capitalize()
			hover_inspect_desc.text = LialoI18n.tr_key("ui.mp_battle.tavern_prop_desc", {}, "Click to interact on the table.")
			hover_inspect_panel.visible = true
		else:
			hover_inspect_panel.visible = false


func _toggle_mp_stage_card(idx: int) -> void:
	if idx < 0 or idx >= my_hand.size():
		return
	var dir := _ensure_presentation_director()
	var was_staged := (idx in selected_indices)
	if was_staged:
		selected_indices.erase(idx)
	elif _can_stage_with_selection(my_hand[idx]):
		selected_indices.append(idx)
	else:
		selected_indices = [idx]
	var sem_t := "unstage_card" if was_staged else "stage_card"
	var sem_evt := dir.make_event(sem_t, _seat_actor_id(my_seat), "hand", {"card_idx": idx, "staged_count": selected_indices.size()}, {"reduced_motion": UiMotion.is_reduced_motion()}, "", -1, "hand_stage")
	var res := dir.submit_event(sem_evt)
	if bool(res.get("accepted", false)):
		dir.complete_event(str(res.get("event_id", "")))
	play_sfx_requested.emit("btn_card_tick")
	_rebuild_local_hand_ui()
	if idx < player_card_nodes.size() and is_instance_valid(player_card_nodes[idx]):
		UiMotion.stage_card_3d_feedback(player_card_nodes[idx], idx in selected_indices, Vector3.ONE)
	_refresh_target_and_actions()


func select_mp_target(si: int) -> void:
	selected_target = si
	var dir := _ensure_presentation_director()
	var sem_evt := dir.make_event("target_select", _seat_actor_id(my_seat), _seat_actor_id(si), {"target_seat": si}, {"reduced_motion": UiMotion.is_reduced_motion()}, "", -1, "target_select")
	var res := dir.submit_event(sem_evt)
	if bool(res.get("accepted", false)):
		dir.complete_event(str(res.get("event_id", "")))
	play_sfx_requested.emit("card_hover")
	_refresh_target_and_actions()
	if is_instance_valid(target_plaques_box):
		for ch in target_plaques_box.get_children():
			if ch is Button and int(ch.get_meta("seat_idx", -1)) == si:
				UiMotion.pulse_callout(ch as Control)
				break


func _handle_mp_card_left_click(idx: int) -> void:
	if idx < 0 or idx >= my_hand.size():
		return
	if selected_indices.is_empty():
		var c: Dictionary = my_hand[idx]
		var needs_suit := (str(c.get("rank", "")) == "H") or bool(c.get("wild", false))
		if needs_suit:
			_pending_wild_play_indices = [idx]
			suit_pick_modal.visible = true
			play_sfx_requested.emit("card_hover")
		elif mp_net != null:
			play_sfx_requested.emit("btn_wooden_slam")
			mp_net.send_play_cards([idx], selected_target, chosen_wild_suit)
	elif idx in selected_indices:
		_on_slam_pressed()
	else:
		_toggle_mp_stage_card(idx)


func _refresh_target_and_actions() -> void:
	if is_instance_valid(target_bar):
		for c in target_bar.get_children():
			c.queue_free()
	if is_instance_valid(target_plaques_box):
		for c in target_plaques_box.get_children():
			c.queue_free()
		var active_ts := int(public_state.get("turn_seat", 0))
		for s in public_state.get("seats", []):
			var si := int(s["seat_idx"])
			if si == my_seat:
				continue
			var is_alive := bool(s["alive"])
			var is_sel := (si == selected_target)
			var is_t := (si == active_ts and is_alive)
			var tb := Button.new()
			var mark := (LialoI18n.tr_key("ui.mp_battle.target_tag", {}, "[TARGET]") + " ") if is_sel else ("> " if is_t else ("" if is_alive else (LialoI18n.tr_key("ui.mp_battle.ghost_tag", {}, "[GHOST]") + " ")))
			tb.text = LialoI18n.tr_text("%s%s  %d HP  %d SH  %dC", "%s%s  %d HP  %d ŠT  %d K", LialoI18n.get_language()) % [mark, str(s["name"]), int(s["hp"]), int(s["shields"]), int(s["hand_count"])]
			Icons.apply_button_icon(tb, "mp_target" if is_sel else ("hourglass" if is_t else ("mp_ghost" if not is_alive else "players")), 15)
			tb.disabled = not is_alive
			tb.custom_minimum_size = Vector2(220, 38)
			tb.clip_text = true
			tb.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			_style_tavern_btn(
				tb,
				Color(0.24, 0.15, 0.08, 0.96) if is_sel else Color(0.09, 0.07, 0.055, 0.92),
				Color(0.98, 0.80, 0.28, 0.98) if is_sel else (Color(0.56, 0.44, 0.26, 0.82) if is_alive else Color(0.32, 0.34, 0.38, 0.6)),
				false, 8
			)
			tb.set_meta("seat_idx", si)
			tb.pressed.connect(func():
				select_mp_target(si)
			)
			target_plaques_box.add_child(tb)

	var ace_sel := 0
	for idx in selected_indices:
		if idx >= 0 and idx < my_hand.size() and str(my_hand[idx].get("rank", "")) == "E":
			ace_sel += 1

	var my_pub := _get_pub_seat(my_seat)
	var i_am_alive := bool(my_pub.get("alive", true))
	var active_turn_s := int(public_state.get("turn_seat", 0))
	var seats_cnt := (public_state.get("seats", []) as Array).size()
	var my_turn: bool = (active_turn_s == my_seat) and public_state.get("pending_parry", {}).is_empty() and i_am_alive

	if is_instance_valid(turn_banner_lbl) and is_instance_valid(turn_banner_grp):
		var timer_shown := is_instance_valid(turn_timer_panel) and turn_timer_panel.visible
		if my_turn:
			turn_banner_grp.visible = not timer_shown
			turn_banner_lbl.text = LialoI18n.tr_key("ui.mp_battle.your_turn", {}, "YOUR TURN")
			turn_banner_lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.44))
			(turn_banner_grp as PanelContainer).add_theme_stylebox_override("panel", _make_tavern_panel_sb(Color(0.10, 0.08, 0.04, 0.95), Color(0.95, 0.78, 0.28, 0.96), 2, 10, 8))
		else:
			turn_banner_grp.visible = true
			var t_s := _get_pub_seat(active_turn_s)
			var t_name := str(t_s.get("name", "Rival"))
			turn_banner_lbl.text = LialoI18n.tr_key("ui.mp_battle.other_turn_freelook", {"name": t_name}, "%s's Turn (Free Look)" % t_name) if seats_cnt > 2 else LialoI18n.tr_key("ui.mp_battle.other_turn", {"name": t_name}, "%s's Turn" % t_name)
			turn_banner_lbl.add_theme_color_override("font_color", Color(0.80, 0.84, 0.90))
			(turn_banner_grp as PanelContainer).add_theme_stylebox_override("panel", _make_tavern_panel_sb(Color(0.08, 0.07, 0.08, 0.90), Color(0.50, 0.44, 0.36, 0.76), 2, 10, 8))

	if is_instance_valid(status_cards_coins_lbl):
		status_cards_coins_lbl.text = LialoI18n.tr_key("ui.mp_battle.cards_coins", {"cards": my_hand.size(), "gold": int(my_pub.get("gold", 25))}, "Cards: %d  ·  %dg" % [my_hand.size(), int(my_pub.get("gold", 25))])

	if is_instance_valid(slam_btn):
		slam_btn.visible = my_turn and (not selected_indices.is_empty())
		slam_btn.disabled = (not my_turn) or selected_indices.is_empty()
		if ace_sel >= 4:
			slam_btn.text = LialoI18n.tr_key("ui.mp_battle.ace_exec_4", {}, "4× ACE EXECUTION!")
			Icons.apply_button_icon(slam_btn, "mp_execution", 16)
		elif ace_sel == 3:
			slam_btn.text = LialoI18n.tr_key("ui.mp_battle.ace_exec_3", {}, "3× ACE EXECUTION!")
			Icons.apply_button_icon(slam_btn, "mp_execution", 16)
		else:
			slam_btn.text = LialoI18n.tr_key("ui.mp_battle.slam_count", {"count": selected_indices.size()}, "SLAM (%d)" % selected_indices.size()) if not selected_indices.is_empty() else LialoI18n.tr_key("ui.mp_battle.slam_cards", {}, "SLAM CARDS")
			Icons.apply_button_icon(slam_btn, "mp_combo_clash" if selected_indices.size() >= 2 else "sword", 15)
	if is_instance_valid(cancel_btn):
		cancel_btn.visible = my_turn and (not selected_indices.is_empty())

	if is_instance_valid(draw_btn):
		draw_btn.visible = i_am_alive
		draw_btn.disabled = not my_turn
		var tax := int(public_state.get("pending_draw_stack", 0))
		draw_btn.text = LialoI18n.tr_key("ui.mp_battle.tax_btn", {"tax": tax}, "TAX +%d" % tax) if tax > 0 else LialoI18n.tr_key("ui.mp_battle.draw", {}, "DRAW")
		Icons.apply_button_icon(draw_btn, "blood" if tax > 0 else "cards", 15)


func _update_parry_ui(parry_pub: Dictionary) -> void:
	if parry_pub.is_empty():
		parry_panel.visible = false
		local_parry_left = 0.0
		return
	var tgt := int(parry_pub.get("target", -1))
	if tgt != my_seat:
		parry_panel.visible = false
		return

	parry_panel.visible = true
	local_parry_left = float(parry_pub.get("timer", Config.PARRY_WINDOW_SEC))
	var att_s := _get_pub_seat(int(parry_pub.get("attacker", 0)))
	parry_title_lbl.text = LialoI18n.tr_key("ui.mp_battle.parry_title", {
		"kind": str(parry_pub.get("kind", "EXECUTION")),
		"attacker": str(att_s.get("name", LialoI18n.tr_key("ui.mp_battle.rival_fallback", {}, "RIVAL")))
	}, "INCOMING %s FROM %s!" % [str(parry_pub.get("kind", "EXECUTION")), str(att_s.get("name", "RIVAL"))])

	for c in parry_btns_box.get_children():
		c.queue_free()

	var my_pub := _get_pub_seat(my_seat)
	var has_mirror := bool(my_pub.get("aegis_reflect", false))
	if not has_mirror:
		for it_e in my_items:
			if Config.get_item_id(it_e) == "MYS_WITCH_MIRROR":
				has_mirror = true
				break
	var has_chronos := false
	for card in my_hand:
		if str(card.get("power_id", "")) == "SPEC_MIRROR": has_mirror = true
		if str(card.get("power_id", "")) == "SPEC_CHRONOS": has_chronos = true

	if has_mirror:
		var mb := Button.new()
		mb.text = LialoI18n.tr_key("ui.mp_battle.parry_mirror", {}, "DEFLECT WITH MIRROR! (KILL ATTACKER)")
		Icons.apply_button_icon(mb, "shield", 15)
		mb.custom_minimum_size = Vector2(260, 46)
		_style_tavern_btn(mb, Color(0.24, 0.14, 0.34, 0.96), Color(0.86, 0.62, 1.0, 0.95), true, 10)
		mb.pressed.connect(func():
			if mp_net: mp_net.send_parry("MIRROR")
		)
		parry_btns_box.add_child(mb)
	if has_chronos:
		var cb := Button.new()
		cb.text = LialoI18n.tr_key("ui.mp_battle.parry_chronos", {}, "TIME REWIND (CHRONOS +25 HP)")
		Icons.apply_button_icon(cb, "hourglass", 15)
		cb.custom_minimum_size = Vector2(240, 46)
		_style_tavern_btn(cb, Color(0.12, 0.22, 0.30, 0.96), Color(0.45, 0.88, 1.0, 0.95), true, 10)
		cb.pressed.connect(func():
			if mp_net: mp_net.send_parry("CHRONOS")
		)
		parry_btns_box.add_child(cb)

	var brace_btn := Button.new()
	brace_btn.text = LialoI18n.tr_key("ui.mp_battle.parry_brace", {}, "Brace / No Counter")
	Icons.apply_button_icon(brace_btn, "cross", 14)
	brace_btn.custom_minimum_size = Vector2(160, 46)
	_style_tavern_btn(brace_btn, Color(0.24, 0.10, 0.09, 0.95), Color(0.72, 0.34, 0.28, 0.88), false, 10)
	brace_btn.pressed.connect(func():
		if mp_net: mp_net.send_parry("BRACE")
	)
	parry_btns_box.add_child(brace_btn)


func _on_slam_pressed() -> void:
	if selected_indices.is_empty():
		return
	var needs_suit := false
	for idx in selected_indices:
		if idx >= 0 and idx < my_hand.size():
			var c: Dictionary = my_hand[idx]
			if str(c.get("rank", "")) == "H" or bool(c.get("wild", false)):
				needs_suit = true
	if needs_suit and is_instance_valid(suit_pick_modal):
		_pending_wild_play_indices = selected_indices.duplicate()
		suit_pick_modal.visible = true
		play_sfx_requested.emit("card_hover")
		return
	if mp_net == null:
		return
	play_sfx_requested.emit("btn_wooden_slam")
	var send_arr: Array = []
	for idx in selected_indices:
		send_arr.append(idx)
	mp_net.send_play_cards(send_arr, selected_target, chosen_wild_suit)


func _play_lightweight_card_slam(cards_arr: Array, from_p: Vector3, to_p: Vector3, center: Vector3, dmg: int) -> void:
	var n_vis := mini(4, maxi(1, cards_arr.size()))
	var suit_col := Color(0.92, 0.74, 0.34)
	if not cards_arr.is_empty() and typeof(cards_arr[0]) == TYPE_DICTIONARY:
		var s_obj := Config.get_suit(str(cards_arr[0].get("suit", "CERVEN")))
		suit_col = s_obj.get("col", suit_col)

	for i in range(n_vis):
		var c_dict: Dictionary = cards_arr[i] if i < cards_arr.size() and typeof(cards_arr[i]) == TYPE_DICTIONARY else {}
		var cm := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(0.18, 0.26)
		cm.mesh = qm
		var pid := str(c_dict.get("power_id", ""))
		var tpath := "res://assets/cards/%s.png" % pid if pid != "" else "res://assets/cards/%s_%s.png" % [str(c_dict.get("suit", "CERVEN")), str(c_dict.get("rank", "8"))]
		var tex := Toon.tex(tpath)
		var ed := Catalog.normalize_card_class(str(c_dict.get("edition", "NORMAL")))
		var ed_info := Catalog.get_card_class(ed)
		var mat := ShaderMaterial.new()
		mat.shader = CARD_FX_SHADER
		mat.set_shader_parameter("use_texture", tex != null)
		if tex != null:
			mat.set_shader_parameter("albedo_tex", tex)
		mat.set_shader_parameter("albedo", Color(0.95, 0.92, 0.85))
		mat.set_shader_parameter("edition_id", int(ed_info.get("shader_id", 0)))
		mat.set_shader_parameter("is_power_card", 1.0 if pid != "" else 0.0)
		mat.set_shader_parameter("accent_color", c_dict.get("accent", ed_info.get("col", Color(1.0, 0.84, 0.32))))
		mat.set_shader_parameter("hover_glow", 0.0)
		mat.set_shader_parameter("playable", 1.0)
		mat.set_shader_parameter("on_table", 1.0)
		cm.material_override = mat
		add_child(cm)

		var start_p := to_local(from_p) + Vector3(0.0, 0.08 + float(i) * 0.012, 0.0)
		var end_p := to_local(center) + Vector3(randf_range(-0.04, 0.04), 0.016 + float(i) * 0.004, randf_range(-0.04, 0.04))
		var mid_p := start_p.lerp(end_p, 0.5) + Vector3(0.0, 0.24, 0.0)
		if UiMotion.is_reduced_motion():
			cm.position = to_local(center) + Vector3(0.0, 0.016 + float(i) * 0.004, 0.0)
			cm.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
			var tw_rm := cm.create_tween()
			tw_rm.tween_interval(0.20)
			tw_rm.tween_callback(func():
				if is_instance_valid(cm):
					cm.queue_free()
			)
			continue
		cm.position = start_p
		cm.rotation_degrees = Vector3(-90.0, randf_range(-20.0, 20.0), 0.0)

		var tw := cm.create_tween()
		tw.tween_interval(float(i) * 0.04)
		tw.tween_property(cm, "position", mid_p, 0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(cm, "position", end_p, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(func():
			if is_instance_valid(cm):
				cm.queue_free()
		)
		_active_lightweight_slams.append({"node": cm, "tween": tw, "end_p": end_p})

	Fx.ring(self, center + Vector3(0.0, 0.025, 0.0), suit_col, 0.55, 0.38, 0.04, 1.4, 3.5)
	if dmg > 0:
		Fx.float_number(self, to_p + Vector3(0.0, 0.26, 0.0), "-%d" % dmg, suit_col.lightened(0.2), 38, 0.18, 0.75, 1.1)


# ---------------------------------------------------------------------------
# 3D Card Visual Helpers
# ---------------------------------------------------------------------------

func _spawn_center_discard_mesh(card: Dictionary) -> void:
	for c in discard_pile_root.get_children():
		c.queue_free()
	var card_m := MeshInstance3D.new()
	var qm := QuadMesh.new(); qm.size = Vector2(0.22, 0.32)
	card_m.mesh = qm
	card_m.rotation_degrees = Vector3(-90.0, 0.0 if UiMotion.is_reduced_motion() else randf_range(-14.0, 14.0), 0.0)
	card_m.position = Vector3(0.0, 0.008, 0.0)
	var pid := str(card.get("power_id", ""))
	var tpath := "res://assets/cards/%s.png" % pid if pid != "" else "res://assets/cards/%s_%s.png" % [card["suit"], card["rank"]]
	var tex := Toon.tex(tpath)
	var mat := ShaderMaterial.new()
	mat.shader = CARD_FX_SHADER
	mat.set_shader_parameter("use_texture", tex != null)
	if tex != null:
		mat.set_shader_parameter("albedo_tex", tex)
	var ed := Catalog.normalize_card_class(str(card.get("edition", "NORMAL")))
	var ed_info := Catalog.get_card_class(ed)
	mat.set_shader_parameter("albedo", Color(0.95, 0.92, 0.85))
	mat.set_shader_parameter("edition_id", int(ed_info.get("shader_id", 0)))
	mat.set_shader_parameter("is_power_card", 1.0 if pid != "" else 0.0)
	mat.set_shader_parameter("accent_color", card.get("accent", ed_info.get("col", Color(1.0, 0.84, 0.32))))
	mat.set_shader_parameter("hover_glow", 0.0)
	mat.set_shader_parameter("playable", 1.0)
	mat.set_shader_parameter("on_table", 1.0)
	card_m.material_override = mat
	discard_pile_root.add_child(card_m)
	if is_instance_valid(discard_suit_ring_mat):
		var s_col: Color = Config.get_suit(str(card.get("suit", public_state.get("active_suit", "CERVEN")))).get("col", Color(0.92, 0.24, 0.26))
		discard_suit_ring_mat.albedo_color = Color(s_col.r, s_col.g, s_col.b, 0.82)
		discard_suit_ring_mat.emission = s_col
		discard_suit_ring_mat.emission_energy_multiplier = 0.75


func _apply_woodcut_to_mp_node(node: Node, accent: Color, mat_cache: Dictionary = {}) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		var orig_mat: Material = mi.get_active_material(0)
		var tint := accent.lightened(0.18)
		var tex: Texture2D = null
		if orig_mat is StandardMaterial3D:
			var sm := orig_mat as StandardMaterial3D
			tint = sm.albedo_color
			tex = sm.albedo_texture
		var ckey := "%s|%s" % [tint.to_html(false), tex.resource_path if tex != null else ""]
		if mat_cache.has(ckey):
			mi.material_override = mat_cache[ckey]
		else:
			var wm := ShaderMaterial.new()
			wm.shader = CHAR_WOODCUT_SHADER
			if tex != null:
				wm.set_shader_parameter("use_texture", true)
				wm.set_shader_parameter("albedo_tex", tex)
			wm.set_shader_parameter("albedo_tint", tint)
			wm.set_shader_parameter("hatch_strength", 0.48)
			wm.set_shader_parameter("contour_ink_strength", 0.62)
			mat_cache[ckey] = wm
			mi.material_override = wm
	for ch in node.get_children():
		_apply_woodcut_to_mp_node(ch, accent, mat_cache)


func _load_mp_character_glb(char_id: String, fallback_col: Color) -> Node3D:
	var c_info := Config.get_character(char_id)
	var path := str(c_info.get("glb", "res://assets/models/mp/mp_char_guillotine.glb"))
	if ResourceLoader.exists(path):
		var ps := ResourceLoader.load(path) as PackedScene
		if ps != null:
			var inst := ps.instantiate()
			if inst is Node3D:
				_apply_woodcut_to_mp_node(inst, fallback_col)
				return inst as Node3D
	var abs_p := ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(abs_p):
		var doc := GLTFDocument.new()
		var state := GLTFState.new()
		if doc.append_from_file(abs_p, state) == OK:
			var gen := doc.generate_scene(state)
			if gen is Node3D:
				_apply_woodcut_to_mp_node(gen, fallback_col)
				return gen as Node3D
	# Fallback procedural bust if Blender GLB not yet imported
	var fb := Node3D.new()
	var torso := MeshInstance3D.new()
	var tm := CylinderMesh.new(); tm.top_radius = 0.15; tm.bottom_radius = 0.22; tm.height = 0.42
	torso.mesh = tm; torso.position = Vector3(0.0, 0.21, 0.0)
	torso.material_override = Toon.mat(fallback_col.darkened(0.35))
	fb.add_child(torso)
	var head := MeshInstance3D.new()
	var hm := SphereMesh.new(); hm.radius = 0.115
	head.mesh = hm; head.position = Vector3(0.0, 0.50, 0.0)
	head.material_override = Toon.mat(Color(0.20, 0.16, 0.17))
	fb.add_child(head)
	_apply_woodcut_to_mp_node(fb, fallback_col)
	return fb


func _rebuild_seat_hand_3d(si: int, seat_pub: Dictionary) -> void:
	if not seat_nodes.has(si) or si == my_seat:
		return
	var sn: Dictionary = seat_nodes[si]
	var hgrp: Node3D = sn["hand_grp"]
	for c in hgrp.get_children():
		c.queue_free()
	if not bool(seat_pub["alive"]):
		return

	# Sync card-grip anchor cleanly to the sculpted character's left/right palms so cards sit visibly IN their hands!
	var hl: Node3D = sn.get("hand_l_hold")
	var hr: Node3D = sn.get("hand_r_hold")
	var sroot: Node3D = sn.get("root")
	var grip_span := 0.22
	if is_instance_valid(hl) and is_instance_valid(hr) and is_instance_valid(sroot):
		var lp := sroot.to_local(hl.global_position)
		var rp := sroot.to_local(hr.global_position)
		hgrp.position = (lp + rp) * 0.5 + Vector3(0.0, 0.065, -0.020)
		grip_span = clampf(lp.distance_to(rp), 0.16, 0.34)
	# Orient card backs outward toward the center of the table (-Z in seat local) so every opponent's cards are 100% visible!
	hgrp.rotation_degrees = Vector3(0.0, 180.0, 0.0)

	var revealed: Array = seat_pub.get("revealed_cards", [])
	var count := revealed.size() if not revealed.is_empty() else clampi(int(seat_pub.get("hand_count", 4)), 0, 8)
	if int(seat_pub.get("hand_count", 0)) == -1:
		count = 4
	if count <= 0:
		return
	var step_x := clampf(grip_span / float(maxi(2, count)), 0.038, 0.066)
	var back_map := {
		"CHAR_GUILLOTINE": "res://assets/table/deck_back_obsidian.png",
		"CHAR_MONARCH": "res://assets/table/deck_back_stredovek.png",
		"CHAR_JESTER": "res://assets/table/deck_back_prohibicia.png",
		"CHAR_MISTBLADE": "res://assets/table/deck_back_astral.png",
	}
	var cid := str(sn.get("char_id", "CHAR_GUILLOTINE"))
	var back_tex_p := str(back_map.get(cid, "res://assets/table/card_back.png"))
	for i in range(count):
		var croot := MeshInstance3D.new()
		var cbox := BoxMesh.new(); cbox.size = Vector3(0.128, 0.190, 0.004)
		croot.mesh = cbox
		var fan := (float(i) - float(count - 1) * 0.5)
		croot.position = Vector3(fan * step_x, -absf(fan) * 0.008, float(i) * 0.004 - absf(fan) * 0.004)
		croot.rotation_degrees = Vector3(14.0, -fan * 5.0, -fan * 6.5)
		var cmat := StandardMaterial3D.new()
		cmat.roughness = 0.52
		cmat.metallic = 0.14
		cmat.cull_mode = BaseMaterial3D.CULL_DISABLED
		if not revealed.is_empty() and i < revealed.size():
			var rc: Dictionary = revealed[i]
			var rpath := "res://assets/cards/%s.png" % str(rc.get("power_id", "")) if str(rc.get("power_id", "")) != "" else "res://assets/cards/%s_%s.png" % [rc["suit"], rc["rank"]]
			cmat.albedo_color = Color.WHITE
			var rtex := Toon.tex(rpath)
			if rtex != null:
				cmat.albedo_texture = rtex
		else:
			var cloaked := bool(seat_pub["mist_cloaked"])
			cmat.albedo_color = Color(0.96, 0.94, 0.90) if not cloaked else Color(0.55, 0.92, 1.0)
			var btex := Toon.tex(back_tex_p)
			if btex != null:
				cmat.albedo_texture = btex
			if cloaked:
				cmat.emission_enabled = true
				cmat.emission = Color(0.18, 0.48, 0.62)
				cmat.emission_energy_multiplier = 0.65
		croot.material_override = cmat
		hgrp.add_child(croot)


func _get_pub_seat(si: int) -> Dictionary:
	for s in public_state.get("seats", []):
		if int(s["seat_idx"]) == si:
			return s
	return {}


func _is_valid_opponent_target(si: int) -> bool:
	if si == my_seat or si < 0:
		return false
	var s := _get_pub_seat(si)
	return not s.is_empty() and bool(s.get("alive", false))


func _first_alive_opponent() -> int:
	for s in public_state.get("seats", []):
		var si := int(s["seat_idx"])
		if si != my_seat and bool(s["alive"]):
			return si
	return 0


func _draw_calligraphic_banner_ornament() -> void:
	if not is_instance_valid(calligraphic_ornament_ctrl):
		return
	var sz := calligraphic_ornament_ctrl.size
	var cx := sz.x * 0.5
	var y_line := 41.0
	var half_w := clampf(150.0 + float(_calligraphic_tier) * 42.0, 160.0, sz.x * 0.46)
	var col := _calligraphic_accent.lightened(0.22)
	# Soft dark ink wash under-stroke (open, no box)
	calligraphic_ornament_ctrl.draw_line(
		Vector2(cx - half_w * 0.92, y_line),
		Vector2(cx + half_w * 0.92, y_line),
		Color(0.02, 0.015, 0.02, 0.52),
		12.0,
		true
	)
	# Calligraphic tier-colored brush flourish line + end dots
	calligraphic_ornament_ctrl.draw_line(
		Vector2(cx - half_w, y_line),
		Vector2(cx + half_w, y_line),
		Color(col.r, col.g, col.b, 0.88),
		2.4 + float(_calligraphic_tier - 1) * 0.4,
		true
	)
	calligraphic_ornament_ctrl.draw_circle(Vector2(cx - half_w, y_line), 3.4, col)
	calligraphic_ornament_ctrl.draw_circle(Vector2(cx + half_w, y_line), 3.4, col)
	if _calligraphic_tier >= 3:
		calligraphic_ornament_ctrl.draw_line(
			Vector2(cx - half_w * 0.65, y_line + 4.0),
			Vector2(cx + half_w * 0.65, y_line + 4.0),
			Color(col.r, col.g, col.b, 0.55),
			1.4,
			true
		)


func _show_calligraphic_banner(title_txt: String, sub_txt: String = "", tier: int = 1, hold_sec: float = 2.4) -> void:
	if not is_instance_valid(calligraphic_banner_grp) or not is_instance_valid(center_banner_lbl):
		return
	if title_txt.strip_edges().is_empty():
		return
	_calligraphic_tier = clampi(tier, 1, 4)
	match _calligraphic_tier:
		1:
			_calligraphic_accent = Color(0.96, 0.86, 0.56)
		2:
			_calligraphic_accent = Color(1.0, 0.72, 0.24)
		3:
			_calligraphic_accent = Color(1.0, 0.36, 0.26)
		4:
			_calligraphic_accent = Color(0.42, 0.94, 1.0)
	center_banner_lbl.text = title_txt
	center_banner_lbl.add_theme_color_override("font_color", _calligraphic_accent.lightened(0.25))
	center_banner_lbl.add_theme_font_size_override("font_size", 22 + _calligraphic_tier * 2)
	if is_instance_valid(center_banner_sub_lbl):
		center_banner_sub_lbl.text = sub_txt
		center_banner_sub_lbl.visible = not sub_txt.strip_edges().is_empty()
	if is_instance_valid(calligraphic_ornament_ctrl):
		calligraphic_ornament_ctrl.queue_redraw()
	if is_instance_valid(_calligraphic_banner_tween) and _calligraphic_banner_tween.is_valid():
		_calligraphic_banner_tween.kill()
	var rm := UiMotion.is_reduced_motion()
	calligraphic_banner_grp.visible = true
	calligraphic_banner_grp.scale = Vector2.ONE if rm else Vector2(0.82, 0.82)
	calligraphic_banner_grp.modulate.a = 0.0
	if not is_inside_tree():
		calligraphic_banner_grp.scale = Vector2.ONE
		calligraphic_banner_grp.modulate.a = 1.0
		return
	var clamped_hold := UiMotion.pace_duration(clampf(hold_sec, 2.0, 3.2))
	_calligraphic_banner_tween = UiMotion.replace_tween(calligraphic_banner_grp, "mp_banner")
	_calligraphic_banner_tween.tween_property(calligraphic_banner_grp, "modulate:a", 1.0, 0.12 if rm else UiMotion.pace_duration(0.16))
	if not rm:
		_calligraphic_banner_tween.parallel().tween_property(calligraphic_banner_grp, "scale", Vector2.ONE, UiMotion.pace_duration(0.22)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_calligraphic_banner_tween.tween_interval(clamped_hold)
	_calligraphic_banner_tween.tween_property(calligraphic_banner_grp, "modulate:a", 0.0, 0.20 if rm else UiMotion.pace_duration(0.35))
	_calligraphic_banner_tween.tween_callback(func():
		if is_instance_valid(calligraphic_banner_grp):
			calligraphic_banner_grp.visible = false
	)


func _sync_seat_nameplate(seat_idx: int, raw_text: String, is_turn: bool, is_alive: bool, show_plate: bool) -> void:
	if not is_instance_valid(hud_root):
		return
	var entry: Dictionary = _seat_nameplates.get(seat_idx, {})
	if entry.is_empty() or not is_instance_valid(entry.get("panel")):
		var panel := PanelContainer.new()
		panel.name = "MpSeatNameplate_%d" % seat_idx
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.z_index = 4
		panel.custom_minimum_size = Vector2(142, 28)
		var lbl := Label.new()
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.clip_text = true
		lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		lbl.custom_minimum_size = Vector2(132, 0)
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_apply_font(lbl, true)
		lbl.add_theme_font_size_override("font_size", 11)
		panel.add_child(lbl)
		hud_root.add_child(panel)
		entry = {"panel": panel, "lbl": lbl}
		_seat_nameplates[seat_idx] = entry
	var p_node: PanelContainer = entry["panel"]
	var l_node: Label = entry["lbl"]
	p_node.visible = show_plate
	if not show_plate:
		return
	var single_line := raw_text.replace("\n", " • ")
	l_node.text = single_line
	var bcol := Color(0.98, 0.80, 0.28, 0.96) if is_turn else (Color(0.68, 0.52, 0.24, 0.84) if is_alive else Color(0.36, 0.38, 0.44, 0.72))
	var fcol := Color(1.0, 0.93, 0.54) if is_turn else (Color(0.95, 0.90, 0.78) if is_alive else Color(0.60, 0.66, 0.72))
	p_node.add_theme_stylebox_override("panel", _make_tavern_panel_sb(Color(0.08, 0.06, 0.045, 0.90), bcol, 2 if is_turn else 1, 7, 6))
	l_node.add_theme_color_override("font_color", fcol)
	var min_w := clampf(float(single_line.length()) * 6.8 + 20.0, 142.0, 212.0)
	p_node.custom_minimum_size = Vector2(min_w, 28.0)
	p_node.size = Vector2(min_w, 32.0)


func _update_seat_nameplates() -> void:
	if not is_instance_valid(cam) or not is_instance_valid(hud_root):
		return
	var vp_size := hud_root.size
	if vp_size.x < 64.0 or vp_size.y < 64.0:
		vp_size = get_viewport().get_visible_rect().size if get_viewport() != null else Vector2(1920.0, 1080.0)
	var top_rect := get_top_hud_rect()
	var reserved_rects: Array[Rect2] = []
	if top_rect.size.x > 4.0:
		reserved_rects.append(top_rect.grow(8.0))
	if is_instance_valid(player_hp_heart) and player_hp_heart.visible:
		reserved_rects.append(player_hp_heart.get_global_rect().grow(6.0))
	if is_instance_valid(secret_obj_pill) and secret_obj_pill.visible:
		reserved_rects.append(secret_obj_pill.get_global_rect().grow(6.0))

	for si_k in _seat_nameplates.keys():
		var si := int(si_k)
		var entry: Dictionary = _seat_nameplates[si_k]
		var p_node: PanelContainer = entry.get("panel")
		var sn: Dictionary = seat_nodes.get(si, {})
		if not is_instance_valid(p_node) or sn.is_empty():
			continue
		if si == my_seat or not bool(sn["avatar"].visible):
			p_node.visible = false
			continue
		var sroot: Node3D = sn["root"]
		if not is_instance_valid(sroot):
			p_node.visible = false
			continue
		# Project torso/table-rim anchor cleanly below the 3D crown & head
		var anchor_3d := sroot.global_position + Vector3(0.0, 0.36, 0.24)
		if cam.is_position_behind(anchor_3d):
			p_node.visible = false
			continue
		p_node.visible = true
		var sp := cam.unproject_position(anchor_3d)
		var pw := maxf(142.0, p_node.size.x)
		var ph := maxf(28.0, p_node.size.y)
		var cand := Vector2(
			clampf(sp.x - pw * 0.5, 16.0, maxf(16.0, vp_size.x - pw - 16.0)),
			clampf(sp.y - ph * 0.5, 16.0, maxf(16.0, vp_size.y - ph - 210.0))
		)
		var plate_rect := Rect2(cand, Vector2(pw, ph))
		for r_box in reserved_rects:
			if plate_rect.intersects(r_box):
				# If directly overlapping the top status strip (Seat 2 at 1366x768), push cleanly below top HUD bar
				cand.y = maxf(cand.y, r_box.end.y + 6.0)
				cand.y = minf(cand.y, maxf(16.0, vp_size.y - ph - 210.0))
				plate_rect.position = cand
		p_node.position = cand


func get_seat_nameplate_rect(seat_idx: int) -> Rect2:
	var entry: Dictionary = _seat_nameplates.get(seat_idx, {})
	var p_node: Variant = entry.get("panel")
	if is_instance_valid(p_node):
		return (p_node as PanelContainer).get_global_rect()
	return Rect2()


func get_top_hud_rect() -> Rect2:
	if is_instance_valid(_mp_top_panel):
		return _mp_top_panel.get_global_rect()
	return Rect2()


