class_name MpDevEntry
extends Node

## Multiplayer Tavern Coordinator (2-4P).
## Manages MpNetwork, MpLobbyOverlay, and MpBattleTable3D cleanly while keeping
## singleplayer Campaign / BattleTable3D isolated.

const Config = preload("res://scripts/mp/mp_config.gd")
const NetScript = preload("res://scripts/mp/mp_network.gd")
const LobbyScript = preload("res://scripts/mp/mp_lobby_overlay.gd")
const ArenaScript = preload("res://scripts/mp/mp_battle_table_3d.gd")
const DraftModalScript = preload("res://scripts/ui/mp_draft_modal.gd")
const History = preload("res://scripts/mp/mp_history.gd")
const Catalog = preload("res://scripts/lialo_catalog.gd")

var _root: Node = null
var _menu_ctrl: Control = null
var _mp_net: Node = null
var _lobby_layer: CanvasLayer = null
var _lobby: Control = null
var _draft_layer: CanvasLayer = null
var _draft_modal: Control = null
var _arena: Node3D = null


func attach(downpour_root: Node, menu_control: Control) -> void:
	if not Config.is_test_mp_available():
		return
	_root = downpour_root
	_menu_ctrl = menu_control

	_mp_net = NetScript.new()
	_mp_net.name = "MpNetwork"
	_root.add_child(_mp_net)
	_mp_net.match_started.connect(_on_match_started)
	if _mp_net.has_signal("draft_started"):
		_mp_net.draft_started.connect(_on_draft_started)
	if _mp_net.has_signal("draft_updated"):
		_mp_net.draft_updated.connect(_on_draft_updated)
	if _mp_net.has_signal("draft_finished"):
		_mp_net.draft_finished.connect(_free_draft)
	if _mp_net.has_signal("match_ended"):
		_mp_net.match_ended.connect(_on_mp_match_ended_rewards)
	if _mp_net.has_signal("returned_to_lobby"):
		_mp_net.returned_to_lobby.connect(_return_arena_to_lobby_keep_session)
	_mp_net.session_closed.connect(func(_reason: String):
		_free_draft()
		if is_instance_valid(_arena):
			_exit_arena_to_lobby()
	)

	if "--mp-test" in OS.get_cmdline_args():
		call_deferred("_auto_open_mp_test")


func _auto_open_mp_test() -> void:
	if is_instance_valid(_root) and _root.has_method("_switch_to"):
		_root.call("_switch_to", 1) # ScreenState.MAIN_MENU
	open_lobby()


func open_lobby() -> void:
	_play_click()
	if is_instance_valid(_lobby) and is_instance_valid(_lobby_layer):
		_lobby_layer.visible = true
		_lobby.visible = true
		return
	_free_lobby()
	_lobby_layer = CanvasLayer.new()
	_lobby_layer.name = "MpLobbyCanvasLayer"
	_lobby_layer.layer = 35
	if is_instance_valid(_root):
		_root.add_child(_lobby_layer)
	else:
		add_child(_lobby_layer)

	_lobby = LobbyScript.new()
	_lobby.configure(_mp_net)
	_lobby.close_requested.connect(func():
		_free_lobby()
	)
	_lobby.play_click_sfx.connect(_play_click)
	_lobby_layer.add_child(_lobby)


func _free_lobby() -> void:
	if is_instance_valid(_lobby):
		_lobby.queue_free()
		_lobby = null
	if is_instance_valid(_lobby_layer):
		_lobby_layer.queue_free()
		_lobby_layer = null


func _ensure_draft_modal() -> void:
	if is_instance_valid(_draft_modal) and is_instance_valid(_draft_layer):
		return
	_free_draft()
	_draft_layer = CanvasLayer.new()
	_draft_layer.name = "MpDraftCanvasLayer"
	_draft_layer.layer = 38
	if is_instance_valid(_root):
		_root.add_child(_draft_layer)
	else:
		add_child(_draft_layer)
	_draft_modal = DraftModalScript.new()
	_draft_modal.draft_pick_submitted.connect(func(cid: String):
		_play_click()
		if _mp_net != null and _mp_net.has_method("submit_draft_pick"):
			_mp_net.submit_draft_pick(cid)
	)
	_draft_modal.draft_ban_submitted.connect(func(cid: String):
		_play_click()
		if _mp_net != null and _mp_net.has_method("submit_draft_ban"):
			_mp_net.submit_draft_ban(cid)
	)
	_draft_modal.draft_cancel_requested.connect(func():
		_play_click()
		if _mp_net != null and _mp_net.has_method("cancel_draft"):
			_mp_net.cancel_draft()
		_free_draft()
	)
	_draft_layer.add_child(_draft_modal)


func _on_draft_started(_pub_state: Dictionary) -> void:
	_free_lobby()
	_ensure_draft_modal()
	if is_instance_valid(_draft_modal):
		_draft_modal.call("open_draft")


func _on_draft_updated(pub_state: Dictionary, priv_offers: Array) -> void:
	if not is_instance_valid(_draft_modal):
		_ensure_draft_modal()
	var my_seat := int(_mp_net.get("my_seat_idx")) if _mp_net != null else 0
	if is_instance_valid(_draft_modal):
		_draft_modal.call("update_draft_state", my_seat, pub_state, priv_offers)


func _free_draft() -> void:
	if is_instance_valid(_draft_modal):
		_draft_modal.queue_free()
		_draft_modal = null
	if is_instance_valid(_draft_layer):
		_draft_layer.queue_free()
		_draft_layer = null


func _on_mp_match_ended_rewards(winner_seat: int, summary: Dictionary) -> void:
	if _mp_net == null or bool(_mp_net.get_meta("skip_profile_write", false)):
		return
	var my_seat := int(_mp_net.get("my_seat_idx"))
	var you_won := (winner_seat == my_seat)
	var seats_arr: Array = summary.get("seats", [])
	var has_human_opp := false
	for s_v in seats_arr:
		if s_v is Dictionary and int(s_v.get("seat_idx", -1)) != my_seat and not bool(s_v.get("is_bot", false)):
			has_human_opp = true
			break
	var is_ranked := str(_mp_net.room_settings.get("match_mode", "")) == Config.MODE_RANKED
	var is_draft := str(_mp_net.room_settings.get("draft_mode", Config.DRAFT_NONE)) != Config.DRAFT_NONE
	var rew := History.evaluate_mp_rewards(you_won, is_ranked, is_draft, 1000, not has_human_opp)
	var fl := int(rew.get("florins_earned", 0))
	if is_instance_valid(_root) and _root.get("run_profile") is Dictionary:
		var rp: Dictionary = _root.get("run_profile")
		rp["gold"] = int(rp.get("gold", 0)) + fl
		var sw_arr: Array = rp.get("unlocked_swords", [])
		for sw in rew.get("sword_unlocks", []):
			if not (str(sw) in sw_arr):
				sw_arr.append(str(sw))
		rp["unlocked_swords"] = sw_arr
		Catalog.save_profile(rp)
	var ge := get_node_or_null("/root/GameEvents")
	if ge != null and ge.has_signal("custom_toast_requested"):
		ge.custom_toast_requested.emit(
			LialoI18n.tr_key("ui.mp.reward_toast_title", {}, "TAVERN REWARD"),
			LialoI18n.tr_key("ui.mp.reward_toast_body", {"fl": fl, "elo": int(rew.get("new_elo", 1000))}, "+%d Florins  •  ELO %d") % [fl, int(rew.get("new_elo", 1000))],
			Color(0.96, 0.80, 0.32)
		)


func _on_match_started(_init: Dictionary) -> void:
	var build_arena_cb := func():
		_free_lobby()
		if is_instance_valid(_menu_ctrl):
			_menu_ctrl.visible = false

		if is_instance_valid(_arena):
			_arena.queue_free()
		_arena = ArenaScript.new()
		_arena.position = Vector3(-500.0, 0.0, -500.0)
		var muted := bool(_root.get("audio_muted")) if _root else false
		var vpct := int(_root.get("audio_volume_pct")) if _root else 85
		_arena.configure(_mp_net, muted, vpct)
		if _arena.woodcut_mat:
			_arena.woodcut_mat.set_shader_parameter("print_mode", 3)
		_arena.play_sfx_requested.connect(func(sn: String):
			if is_instance_valid(_root) and _root.has_method("_play_sfx"):
				_root.call("_play_sfx", sn, -5.0, randf_range(0.96, 1.04))
		)
		if _arena.has_signal("return_to_lobby_requested"):
			_arena.return_to_lobby_requested.connect(_return_arena_to_lobby_keep_session)
		_arena.exit_mp_requested.connect(func():
			if _mp_net and _mp_net.in_session:
				_mp_net.leave_room(false)
			_exit_arena_to_lobby()
		)
		if _arena.has_signal("open_options_requested"):
			_arena.open_options_requested.connect(func():
				if is_instance_valid(_root) and _root.has_method("_open_options_modal"):
					_root.call("_open_options_modal")
			)
		_root.add_child(_arena)
		if is_instance_valid(_arena.woodcut_mat):
			_arena.woodcut_mat.set_shader_parameter("print_mode", 3)
		if is_instance_valid(_root) and _root.has_method("_play_bgm"):
			_root.call("_play_bgm", "battle", true)

	if is_instance_valid(_root) and _root.has_method("show_ouroboros_loading"):
		_root.call("show_ouroboros_loading", LialoI18n.tr_key("ui.mp_battle.loading", {}, "LOADING MULTIPLAYER TAVERN"), build_arena_cb, 2.7)
	else:
		build_arena_cb.call()


func _return_arena_to_lobby_keep_session() -> void:
	if is_instance_valid(_arena):
		_arena.queue_free()
		_arena = null
	if is_instance_valid(_menu_ctrl):
		_menu_ctrl.visible = true
	if is_instance_valid(_root) and _root.has_method("_play_bgm"):
		_root.call("_play_bgm", "lobby", false)
	open_lobby()


func _exit_arena_to_lobby() -> void:
	if is_instance_valid(_arena):
		_arena.queue_free()
		_arena = null
	if is_instance_valid(_menu_ctrl):
		_menu_ctrl.visible = true
	if is_instance_valid(_root) and _root.has_method("_play_bgm"):
		_root.call("_play_bgm", "lobby", false)
	open_lobby()


func _play_click() -> void:
	if is_instance_valid(_root) and _root.has_method("_play_sfx"):
		_root.call("_play_sfx", "ui_click")
