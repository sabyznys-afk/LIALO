class_name MpNetwork
extends Node

## ENet Multiplayer Transport + Lobby/Authority Bridge for Downpour (2-4 Players, Experimental).
## Host runs MpAuthority and keeps hidden hands secret via per-peer rpc_id(peer_id).

const Config = preload("res://scripts/mp/mp_config.gd")
const AuthorityScript = preload("res://scripts/mp/mp_authority.gd")
const History = preload("res://scripts/mp/mp_history.gd")
const DraftEngineScript = preload("res://scripts/mp/mp_draft_engine.gd")
const SteamBridgeScript = preload("res://scripts/mp/steam_mp_bridge.gd")
const Transport = preload("res://scripts/mp/mp_transport.gd")

signal lobby_updated(seats: Array, settings: Dictionary)
signal status_changed(msg: String, is_err: bool)
signal match_started(public_state: Dictionary)
signal public_state_received(state: Dictionary)
signal private_hand_received(my_seat: int, hand: Array, items: Array, meta: Dictionary)
signal vfx_event_received(evt: Dictionary)
signal match_ended(winner_seat: int, summary: Dictionary)
signal session_closed(reason: String)
signal host_network_ready(info: Dictionary)
signal rematch_state_updated(state: Dictionary)
signal returned_to_lobby()
signal lobby_chat_received(sender_name: String, text: String)
signal emote_received(seat_idx: int, sender_name: String, emote_id: String)
signal ping_updated(rtt_ms: int)
signal draft_started(pub_state: Dictionary)
signal draft_updated(pub_state: Dictionary, priv_offers: Array)
signal draft_finished()

const CONNECT_TIMEOUT_SEC := 10.0

var is_host: bool = false
var in_session: bool = false
var in_match: bool = false
var in_draft: bool = false
var transport_mode: String = "ENET"
var my_peer_id: int = 1
var my_seat_idx: int = 0
var local_name: String = "Duelist"
var local_deck_cfg: Dictionary = {"archetype_id": "GUILLOTINE_ACES", "extra_aces": 4}

var lobby_seats: Array = []
var room_settings: Dictionary = {
	"rule_mode": Config.RULE_CAMPAIGN_VAULT,
	"vista_era": "stredovek",
	"match_mode": Config.MODE_UNRANKED,
	"game_mode": Config.GAME_MODE_FFA,
	"draft_mode": Config.DRAFT_NONE,
	"chaos_events": false,
	"secret_objectives": false,
	"room_code": "",
}
var draft_engine: DraftEngineScript = null
var steam_bridge: SteamBridgeScript = null
var local_player_uid: String = ""
var last_ping_ms: int = 0
var _ping_accum: float = 0.0
var _emote_last_msec_by_peer: Dictionary = {}
var authority: AuthorityScript = null
var _bot_seq: int = 1
var last_public_state: Dictionary = {}
var last_private_packet: Dictionary = {}
var last_connected_ip: String = "127.0.0.1"
var last_connected_port: int = Config.DEFAULT_PORT
var peer_remote_ips: Dictionary = {}
var rematch_votes: Dictionary = {}
var rematch_state: Dictionary = {}

var _is_connecting: bool = false
var _connect_elapsed: float = 0.0
var _host_port: int = Config.DEFAULT_PORT
var active_transport_mode: String = Transport.TRANSPORT_ENET
var active_steam_lobby_id: int = 0
var _upnp_thread: Thread = null
var _upnp_instance: UPNP = null
var _upnp_mapped_port: int = 0
var _upnp_stop_requested: bool = false
var _upnp_ok: bool = false
var _upnp_pending: bool = false
var _upnp_external_ip: String = ""
var _upnp_error: String = ""


func _ready() -> void:
	name = "MpNetwork"
	if local_player_uid.is_empty() and not bool(get_meta("skip_profile_write", false)):
		local_player_uid = History.ensure_player_uid()
	steam_bridge = SteamBridgeScript.new()

func set_player_uid(uid: String) -> void:
	local_player_uid = uid.strip_edges().substr(0, 32)


func _exit_tree() -> void:
	_cleanup_upnp()


func _process(delta: float) -> void:
	if steam_bridge != null:
		steam_bridge.tick(delta)
	if is_host and in_draft and draft_engine != null:
		draft_engine.tick(delta)
	if is_host and in_match and authority != null:
		authority.tick(delta)
	if in_session and not is_host and not _is_connecting:
		_ping_accum += delta
		if _ping_accum >= 2.5:
			_ping_accum = 0.0
			request_ping_now()
	if _is_connecting and not is_host and in_session:
		_connect_elapsed += delta
		if _connect_elapsed >= CONNECT_TIMEOUT_SEC:
			_is_connecting = false
			_connect_elapsed = 0.0
			status_changed.emit("Connection timed out after 10s — check Host IP, Port, or Firewall/UPnP/Radmin/Tailscale.", true)
			leave_room(true)


func host_room(port: int, player_name: String, deck_cfg: Dictionary) -> Error:
	leave_room(false)
	active_transport_mode = Transport.TRANSPORT_ENET
	var tres := Transport.create_enet_server(port, Config.MAX_PLAYERS)
	if not bool(tres.get("ok", false)):
		var err: int = int(tres.get("error", FAILED))
		status_changed.emit("Failed to bind port %d (err %d)" % [port, err], true)
		return err as Error
	var peer: MultiplayerPeer = tres["peer"]

	multiplayer.multiplayer_peer = peer
	_connect_mp_signals()

	is_host = true
	in_session = true
	in_match = false
	_is_connecting = false
	_connect_elapsed = 0.0
	_host_port = port
	my_peer_id = 1
	local_name = player_name.strip_edges()
	if local_name.is_empty():
		local_name = "Host Knight"
	var rmode := str(room_settings.get("rule_mode", Config.RULE_CAMPAIGN_VAULT))
	local_deck_cfg = Config.sanitize_deck_cfg(deck_cfg, rmode)
	_bot_seq = 1

	lobby_seats = [{
		"seat_idx": 0,
		"peer_id": 1,
		"player_uid": local_player_uid,
		"name": local_name,
		"is_bot": false,
		"ready": true,
		"deck_cfg": local_deck_cfg.duplicate(true),
	}]
	_broadcast_lobby()
	status_changed.emit("Hosting Table on port %d — Ready for 2–4 Players!" % port, false)
	_start_upnp_async(port)
	host_network_ready.emit(get_host_network_addresses())
	return OK


func join_room(ip: String, port: int, player_name: String, deck_cfg: Dictionary) -> Error:
	leave_room(false)
	active_transport_mode = Transport.TRANSPORT_ENET
	var clean_ip := ip.strip_edges()
	var tres := Transport.create_enet_client(clean_ip, port)
	if not bool(tres.get("ok", false)):
		var err: int = int(tres.get("error", FAILED))
		status_changed.emit("Could not connect to %s:%d (err %d)" % [clean_ip, port, err], true)
		return err as Error
	var peer: MultiplayerPeer = tres["peer"]

	multiplayer.multiplayer_peer = peer
	_connect_mp_signals()

	is_host = false
	in_session = true
	in_match = false
	_is_connecting = true
	_connect_elapsed = 0.0
	last_connected_ip = clean_ip
	last_connected_port = port
	local_name = player_name.strip_edges()
	if local_name.is_empty():
		local_name = "Challenger"
	local_deck_cfg = deck_cfg.duplicate(true)
	status_changed.emit("Connecting to %s:%d..." % [clean_ip, port], false)
	return OK


func leave_room(notify: bool = true) -> void:
	_is_connecting = false
	_connect_elapsed = 0.0
	_cleanup_upnp()
	_disconnect_mp_signals()
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = null
	authority = null
	is_host = false
	in_session = false
	in_match = false
	lobby_seats.clear()
	peer_remote_ips.clear()
	rematch_votes.clear()
	rematch_state.clear()
	my_seat_idx = 0
	last_public_state.clear()
	last_private_packet.clear()
	if notify:
		session_closed.emit("Disconnected from table.")


func get_host_network_addresses() -> Dictionary:
	var lan_ips: Array[String] = []
	var vpn_ips: Array[String] = []
	for raw_addr in IP.get_local_addresses():
		var addr := str(raw_addr).strip_edges()
		if ":" in addr:
			continue # Skip IPv6
		var parts := addr.split(".")
		if parts.size() != 4:
			continue
		var a := int(parts[0])
		var b := int(parts[1])
		var is_vpn := (a == 26) or (a == 100 and b >= 64 and b <= 127)
		var is_lan := (a == 192 and b == 168) or (a == 10) or (a == 172 and b >= 16 and b <= 31)
		if is_vpn and not (addr in vpn_ips):
			vpn_ips.append(addr)
		elif is_lan and not (addr in lan_ips):
			lan_ips.append(addr)

	var primary_vpn := ""
	for vip in vpn_ips:
		if vip.begins_with("26."):
			primary_vpn = vip
			break
	if primary_vpn.is_empty() and not vpn_ips.is_empty():
		primary_vpn = vpn_ips[0]

	var primary_lan := "127.0.0.1"
	for ip_s in lan_ips:
		if ip_s.begins_with("192.168."):
			primary_lan = ip_s
			break
	if primary_lan == "127.0.0.1" and not lan_ips.is_empty():
		primary_lan = lan_ips[0]

	return {
		"port": _host_port,
		"vpn_ip": primary_vpn,
		"vpn_ips": vpn_ips,
		"lan_ip": primary_lan,
		"lan_ips": lan_ips,
		"public_ip": _upnp_external_ip,
		"upnp_ok": _upnp_ok,
		"upnp_pending": _upnp_pending,
		"upnp_error": _upnp_error,
	}


func _start_upnp_async(port: int) -> void:
	_cleanup_upnp()
	_upnp_stop_requested = false
	_upnp_pending = true
	_upnp_ok = false
	_upnp_external_ip = ""
	_upnp_error = ""
	_upnp_thread = Thread.new()
	var err := _upnp_thread.start(_upnp_worker.bind(port))
	if err != OK:
		_upnp_pending = false
		_upnp_error = "Could not start UPnP thread"
		_upnp_thread = null


func _upnp_worker(port: int) -> void:
	var upnp := UPNP.new()
	var discover_res := upnp.discover(2500, 2, "InternetGatewayDevice")
	if _upnp_stop_requested:
		return
	if discover_res != UPNP.UPNP_RESULT_SUCCESS:
		call_deferred("_on_upnp_finished", false, "", "UPnP gateway not found (code %d)" % discover_res, null, port)
		return
	var gw := upnp.get_gateway()
	if gw == null or not gw.is_valid_gateway():
		call_deferred("_on_upnp_finished", false, "", "No valid UPnP gateway", null, port)
		return
	var map_res := upnp.add_port_mapping(port, port, "Lialo Downpour MP", "UDP", 0)
	var ext_ip := upnp.query_external_address()
	if _upnp_stop_requested:
		if map_res == UPNP.UPNP_RESULT_SUCCESS:
			upnp.delete_port_mapping(port, "UDP")
		return
	if map_res == UPNP.UPNP_RESULT_SUCCESS and not ext_ip.is_empty():
		call_deferred("_on_upnp_finished", true, ext_ip, "", upnp, port)
	else:
		var err_str := "UPnP port mapping failed (code %d)" % map_res if map_res != UPNP.UPNP_RESULT_SUCCESS else "Could not query public IP"
		call_deferred("_on_upnp_finished", false, ext_ip, err_str, upnp if map_res == UPNP.UPNP_RESULT_SUCCESS else null, port)


func _on_upnp_finished(ok: bool, ext_ip: String, err_msg: String, upnp_obj: UPNP, port: int) -> void:
	if _upnp_thread != null and _upnp_thread.is_started():
		_upnp_thread.wait_to_finish()
	_upnp_thread = null
	if not in_session or not is_host or port != _host_port or _upnp_stop_requested:
		if upnp_obj != null:
			upnp_obj.delete_port_mapping(port, "UDP")
		return
	_upnp_pending = false
	_upnp_ok = ok
	_upnp_external_ip = ext_ip
	_upnp_error = err_msg
	_upnp_instance = upnp_obj
	_upnp_mapped_port = port if ok else 0
	host_network_ready.emit(get_host_network_addresses())


func _cleanup_upnp() -> void:
	_upnp_stop_requested = true
	if _upnp_thread != null and _upnp_thread.is_started():
		_upnp_thread.wait_to_finish()
	_upnp_thread = null
	if _upnp_instance != null and _upnp_mapped_port > 0:
		_upnp_instance.delete_port_mapping(_upnp_mapped_port, "UDP")
	_upnp_instance = null
	_upnp_mapped_port = 0
	_upnp_ok = false
	_upnp_pending = false
	_upnp_external_ip = ""
	_upnp_error = ""


func update_local_deck(deck_cfg: Dictionary) -> void:
	local_deck_cfg = deck_cfg.duplicate(true)
	if not in_session:
		return
	if is_host:
		_apply_deck_for_peer(1, local_deck_cfg)
	else:
		_rpc_update_deck.rpc_id(1, local_deck_cfg)


func toggle_ready(want_ready: bool) -> void:
	if not in_session:
		return
	if is_host:
		for s in lobby_seats:
			if int(s["peer_id"]) == 1:
				s["ready"] = want_ready
		_broadcast_lobby()
	else:
		_rpc_set_ready.rpc_id(1, want_ready)


func set_rule_mode(mode_id: String) -> void:
	if not is_host:
		return
	room_settings["rule_mode"] = mode_id
	_broadcast_lobby()


func set_vista_era(era_id: String) -> void:
	if not is_host:
		return
	room_settings["vista_era"] = era_id
	_broadcast_lobby()


func set_match_mode(mode_id: String) -> void:
	room_settings["match_mode"] = mode_id
	if mode_id == Config.MODE_RANKED:
		room_settings["rule_mode"] = Config.RULE_BALANCED_ARENA
	if mode_id == Config.MODE_PRIVATE and str(room_settings.get("room_code", "")).is_empty():
		room_settings["room_code"] = generate_room_code()
	elif mode_id != Config.MODE_PRIVATE:
		room_settings["room_code"] = ""
	if is_host and in_session:
		_broadcast_lobby()

func set_game_mode(gmode: String) -> void:
	if not is_host:
		return
	room_settings["game_mode"] = gmode
	_broadcast_lobby()

func set_draft_mode(dmode: String) -> void:
	if not is_host:
		return
	if dmode in [Config.DRAFT_NONE, Config.DRAFT_TRIPLE, Config.DRAFT_MEGA]:
		room_settings["draft_mode"] = dmode
		_broadcast_lobby()

func submit_draft_pick(choice_id: String) -> void:
	if not in_session or not in_draft:
		return
	_rpc_client_draft_pick.rpc_id(1, my_seat_idx, choice_id)

func submit_draft_ban(card_id: String) -> void:
	if not in_session or not in_draft:
		return
	_rpc_client_draft_ban.rpc_id(1, my_seat_idx, card_id)

func cancel_draft() -> void:
	if is_host and in_draft:
		in_draft = false
		draft_engine = null
		_rpc_return_to_lobby.rpc()
		_broadcast_lobby()

func host_steam_lobby(peer: MultiplayerPeer, player_name: String, deck_cfg: Dictionary, room_meta: Dictionary = {}) -> Error:
	if peer == null:
		return ERR_CANT_CREATE
	leave_room(false)
	transport_mode = "STEAM_P2P"
	_connect_mp_signals()
	multiplayer.multiplayer_peer = peer
	is_host = true
	in_session = true
	in_match = false
	in_draft = false
	my_peer_id = 1
	my_seat_idx = 0
	local_name = player_name.strip_edges() if player_name.strip_edges() != "" else SteamBridgeScript.get_persona_name("Host")
	local_deck_cfg = deck_cfg.duplicate(true)
	if room_meta.has("draft_mode"):
		room_settings["draft_mode"] = str(room_meta["draft_mode"])
	if room_meta.has("match_mode"):
		room_settings["match_mode"] = str(room_meta["match_mode"])
	if room_meta.has("vista_era"):
		room_settings["vista_era"] = str(room_meta["vista_era"])
	room_settings["game_mode"] = Config.GAME_MODE_FFA
	lobby_seats = [{
		"seat_idx": 0,
		"peer_id": 1,
		"player_uid": local_player_uid,
		"name": local_name,
		"is_bot": false,
		"ready": true,
		"deck_cfg": Config.sanitize_deck_cfg(local_deck_cfg, str(room_settings.get("rule_mode", Config.RULE_CAMPAIGN_VAULT))),
	}]
	_broadcast_lobby()
	status_changed.emit("Steam 1v1 Lobby Ready (Valve SDR Relay).", false)
	return OK

func join_steam_lobby(peer: MultiplayerPeer, player_name: String, deck_cfg: Dictionary) -> Error:
	if peer == null:
		return ERR_CANT_CONNECT
	leave_room(false)
	transport_mode = "STEAM_P2P"
	_connect_mp_signals()
	multiplayer.multiplayer_peer = peer
	is_host = false
	in_session = true
	in_match = false
	in_draft = false
	_is_connecting = true
	_connect_elapsed = 0.0
	local_name = player_name.strip_edges() if player_name.strip_edges() != "" else SteamBridgeScript.get_persona_name("Duelist")
	local_deck_cfg = deck_cfg.duplicate(true)
	status_changed.emit("Connecting via Steam P2P...", false)
	return OK

func launch_1v1_bot_match(player_name: String, deck_cfg: Dictionary, draft_mode: String = Config.DRAFT_NONE, vista_era: String = "stredovek") -> Error:
	var err := host_room(Config.DEFAULT_PORT, player_name, deck_cfg)
	if err != OK:
		return err
	room_settings["game_mode"] = Config.GAME_MODE_FFA
	room_settings["draft_mode"] = draft_mode
	room_settings["vista_era"] = vista_era
	add_test_bot()
	start_match()
	return OK

func set_chaos_events(enabled: bool) -> void:
	if not is_host:
		return
	room_settings["chaos_events"] = enabled
	_broadcast_lobby()

func set_secret_objectives(enabled: bool) -> void:
	if not is_host:
		return
	room_settings["secret_objectives"] = enabled
	_broadcast_lobby()

func request_ping_now() -> void:
	if not in_session:
		return
	if is_host:
		last_ping_ms = 0
		ping_updated.emit(0)
	elif not _is_connecting:
		_rpc_ping_req.rpc_id(1, Time.get_ticks_msec())

func send_emote(emote_id: String) -> void:
	if not in_session:
		return
	if Config.get_emote_info(emote_id).is_empty():
		return
	_rpc_send_emote.rpc_id(1, emote_id)


static func generate_room_code() -> String:
	var chars := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
	var code := ""
	for _i in range(6):
		code += chars[randi() % chars.length()]
	return code


func send_rematch_vote(want_rematch: bool) -> void:
	if not in_session:
		return
	_rpc_rematch_vote.rpc_id(1, want_rematch)


func request_return_to_lobby() -> void:
	if not is_host or not in_session:
		return
	in_match = false
	authority = null
	rematch_votes.clear()
	rematch_state.clear()
	last_public_state.clear()
	last_private_packet.clear()
	for s in lobby_seats:
		s["ready"] = true if (int(s["peer_id"]) == 1 or bool(s["is_bot"])) else false
	_rpc_return_to_lobby.rpc()
	_broadcast_lobby()


func send_lobby_chat(msg: String) -> void:
	if not in_session:
		return
	var clean := msg.strip_edges().substr(0, 120)
	if clean.is_empty():
		return
	_rpc_lobby_chat.rpc_id(1, clean)


func add_test_bot() -> void:
	if not is_host or lobby_seats.size() >= Config.MAX_PLAYERS:
		return
	var archs := Config.DECK_ARCHETYPES
	var chosen_arch: Dictionary = archs[lobby_seats.size() % archs.size()]
	var chosen_char: Dictionary = Config.CHARACTERS[lobby_seats.size() % Config.CHARACTERS.size()]
	var bot_names := ["Baron Černý", "Sestra Mlh", "Šašek Jáchym", "Rytíř Křiván"]
	var bname := str(bot_names[(_bot_seq - 1) % bot_names.size()])
	_bot_seq += 1
	lobby_seats.append({
		"seat_idx": lobby_seats.size(),
		"peer_id": -_bot_seq,
		"name": bname,
		"is_bot": true,
		"ready": true,
		"deck_cfg": {
			"character_id": str(chosen_char["id"]),
			"archetype_id": str(chosen_arch["id"]),
			"extra_aces": int(chosen_arch["extra_aces"]),
		},
	})
	_reindex_lobby()
	_broadcast_lobby()


func remove_seat(seat_idx: int) -> void:
	if not is_host or seat_idx <= 0 or seat_idx >= lobby_seats.size():
		return
	var s: Dictionary = lobby_seats[seat_idx]
	if bool(s["is_bot"]):
		lobby_seats.remove_at(seat_idx)
		_reindex_lobby()
		_broadcast_lobby()
	else:
		var pid := int(s["peer_id"])
		multiplayer.multiplayer_peer.disconnect_peer(pid)


func can_start_match() -> Dictionary:
	if not is_host:
		return {"ok": false, "reason": "Only Host starts match."}
	var gmode := str(room_settings.get("game_mode", Config.GAME_MODE_FFA))
	if gmode != Config.GAME_MODE_RAID and gmode != Config.GAME_MODE_2V2 and lobby_seats.size() < Config.MIN_PLAYERS:
		return {"ok": false, "reason": "Need 2–4 players (or +Add Test Bot)."}
	for s in lobby_seats:
		if not bool(s["ready"]):
			return {"ok": false, "reason": "Waiting for %s to Ready up." % str(s["name"])}
	return {"ok": true, "reason": ""}


func start_match() -> void:
	var chk := can_start_match()
	if not bool(chk["ok"]):
		status_changed.emit(str(chk["reason"]), true)
		return

	var gmode := str(room_settings.get("game_mode", Config.GAME_MODE_FFA))
	if gmode == Config.GAME_MODE_2V2:
		while lobby_seats.size() < 4:
			add_test_bot()
	elif gmode == Config.GAME_MODE_RAID:
		if lobby_seats.size() < Config.MAX_PLAYERS and (lobby_seats.size() < 2 or not bool(lobby_seats.back().get("is_bot", false))):
			add_test_bot()

	var dmode := str(room_settings.get("draft_mode", Config.DRAFT_NONE))
	if dmode in [Config.DRAFT_TRIPLE, Config.DRAFT_MEGA]:
		_begin_draft_phase(dmode)
		return

	_launch_authority_match()


func _begin_draft_phase(dmode: String) -> void:
	in_draft = true
	in_match = false
	draft_engine = DraftEngineScript.new()
	draft_engine.draft_updated.connect(_on_draft_engine_updated)
	draft_engine.draft_completed.connect(_on_draft_engine_completed)
	draft_engine.start_draft(dmode, lobby_seats, int(Time.get_unix_time_from_system()) + randi())


func _on_draft_engine_updated(pub_state: Dictionary) -> void:
	if not is_host:
		return
	for s in lobby_seats:
		if bool(s.get("is_bot", false)):
			continue
		var pid := int(s.get("peer_id", 1))
		var sidx := int(s.get("seat_idx", 0))
		var priv := draft_engine.get_private_choices(sidx) if draft_engine != null else []
		_rpc_sync_draft_state.rpc_id(pid, pub_state, priv)


func _on_draft_engine_completed(final_cfgs: Dictionary) -> void:
	in_draft = false
	for s in lobby_seats:
		var sidx := int(s.get("seat_idx", 0))
		if final_cfgs.has(sidx):
			s["deck_cfg"] = final_cfgs[sidx]
	draft_engine = null
	_rpc_finish_draft.rpc()
	_launch_authority_match()


func _launch_authority_match() -> void:
	authority = AuthorityScript.new()
	authority.broadcast_public_state.connect(func(st: Dictionary):
		_rpc_sync_public_state.rpc(st)
	)
	authority.send_private_hand.connect(func(pid: int, s_idx: int, hand: Array, items: Array, meta: Dictionary):
		_rpc_sync_private_hand.rpc_id(pid, s_idx, hand, items, meta)
	)
	authority.broadcast_vfx_event.connect(func(evt: Dictionary):
		_rpc_play_vfx.rpc(evt)
	)
	authority.match_finished.connect(func(winner_seat: int, summary: Dictionary):
		in_match = false
		_rpc_end_match.rpc(winner_seat, summary)
	)

	var rmode := str(room_settings.get("rule_mode", Config.RULE_CAMPAIGN_VAULT))
	for s in lobby_seats:
		s["deck_cfg"] = Config.sanitize_deck_cfg(s.get("deck_cfg", {}), rmode)

	rematch_votes.clear()
	rematch_state.clear()
	in_match = true
	_rpc_sync_rematch_state.rpc({})
	_rpc_begin_match.rpc()
	authority.setup_match(lobby_seats, room_settings)


# --- Match Actions (Client -> Host) ---

func send_play_cards(card_indices: Array, target_seat: int, chosen_suit: String) -> void:
	if not in_session or not in_match:
		return
	_rpc_client_play_cards.rpc_id(1, my_seat_idx, card_indices, target_seat, chosen_suit)


func send_draw_card() -> void:
	if not in_session or not in_match:
		return
	_rpc_client_draw_card.rpc_id(1, my_seat_idx)


func send_use_item(item_id: String, target_seat: int) -> void:
	if not in_session or not in_match:
		return
	_rpc_client_use_item.rpc_id(1, my_seat_idx, item_id, target_seat)


func send_parry(choice: String) -> void:
	if not in_session or not in_match:
		return
	_rpc_client_parry.rpc_id(1, my_seat_idx, choice)


func send_ghost_action(action_id: String, target_seat: int) -> void:
	if not in_session or not in_match:
		return
	_rpc_client_ghost_action.rpc_id(1, my_seat_idx, action_id, target_seat)


# ---------------------------------------------------------------------------
# ENet Peer Connection Hooks
# ---------------------------------------------------------------------------

func _connect_mp_signals() -> void:
	_disconnect_mp_signals()
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)


func _disconnect_mp_signals() -> void:
	if multiplayer == null:
		return
	if multiplayer.peer_connected.is_connected(_on_peer_connected):
		multiplayer.peer_connected.disconnect(_on_peer_connected)
	if multiplayer.peer_disconnected.is_connected(_on_peer_disconnected):
		multiplayer.peer_disconnected.disconnect(_on_peer_disconnected)
	if multiplayer.connected_to_server.is_connected(_on_connected_to_server):
		multiplayer.connected_to_server.disconnect(_on_connected_to_server)
	if multiplayer.connection_failed.is_connected(_on_connection_failed):
		multiplayer.connection_failed.disconnect(_on_connection_failed)
	if multiplayer.server_disconnected.is_connected(_on_server_disconnected):
		multiplayer.server_disconnected.disconnect(_on_server_disconnected)


func _on_connected_to_server() -> void:
	_is_connecting = false
	_connect_elapsed = 0.0
	my_peer_id = multiplayer.get_unique_id()
	status_changed.emit("Connected! Joining Tavern Table...", false)
	_rpc_register_player.rpc_id(1, local_name, local_deck_cfg, Config.MP_PROTOCOL_VERSION, local_player_uid)


func _on_connection_failed() -> void:
	_is_connecting = false
	_connect_elapsed = 0.0
	status_changed.emit("Connection failed (check Host IP/Port).", true)
	leave_room(true)


func _on_server_disconnected() -> void:
	status_changed.emit("Host closed the tavern table.", true)
	leave_room(true)


func _on_peer_connected(id: int) -> void:
	if is_host:
		if multiplayer.multiplayer_peer is ENetMultiplayerPeer:
			var ep := (multiplayer.multiplayer_peer as ENetMultiplayerPeer).get_peer(id)
			if ep != null:
				peer_remote_ips[id] = ep.get_remote_address()
		status_changed.emit("Peer #%d connected..." % id, false)


func _on_peer_disconnected(id: int) -> void:
	if not is_host:
		return
	if in_match and authority != null:
		for s in authority.seats:
			if int(s.get("peer_id", 0)) == id and not bool(s.get("is_bot", false)):
				var orig_name := str(s.get("orig_name", ""))
				if orig_name == "":
					orig_name = str(s.get("name", "Player"))
					s["orig_name"] = orig_name
				if str(s.get("orig_uid", "")).is_empty():
					s["orig_uid"] = str(s.get("player_uid", ""))
				s["disconnected_human"] = true
				s["is_bot"] = true
				s["name"] = "%s [BOT]" % orig_name
				authority.banner_text = "%s disconnected — Bot took over!" % orig_name
				authority._sync_all()
				authority._queue_bot_if_needed()
				break
		return
	for i in range(lobby_seats.size() - 1, -1, -1):
		if int(lobby_seats[i]["peer_id"]) == id:
			lobby_seats.remove_at(i)
	_reindex_lobby()
	_broadcast_lobby()


func _sender_peer() -> int:
	var pid := multiplayer.get_remote_sender_id()
	return 1 if pid == 0 else pid


func _reindex_lobby() -> void:
	for i in range(lobby_seats.size()):
		lobby_seats[i]["seat_idx"] = i


func _apply_deck_for_peer(pid: int, dcfg: Dictionary) -> void:
	var rmode := str(room_settings.get("rule_mode", Config.RULE_CAMPAIGN_VAULT))
	var clean_dcfg := Config.sanitize_deck_cfg(dcfg, rmode)
	for s in lobby_seats:
		if int(s["peer_id"]) == pid:
			s["deck_cfg"] = clean_dcfg
			break
	_broadcast_lobby()


func _broadcast_lobby() -> void:
	if is_host:
		_rpc_sync_lobby.rpc(lobby_seats, room_settings)


# ---------------------------------------------------------------------------
# RPC Definitions
# ---------------------------------------------------------------------------

@rpc("any_peer", "call_local", "reliable")
func _rpc_register_player(p_name: String, dcfg: Dictionary, client_version: String = "", p_uid: String = "") -> void:
	if not multiplayer.is_server():
		return
	var sender := _sender_peer()
	if client_version != Config.MP_PROTOCOL_VERSION:
		var shown_cver := client_version if not client_version.is_empty() else "legacy"
		_rpc_version_mismatch.rpc_id(sender, Config.MP_PROTOCOL_VERSION, shown_cver)
		status_changed.emit("Peer #%d rejected — version mismatch (Host: v%s, Client: v%s)" % [sender, Config.MP_PROTOCOL_VERSION, shown_cver], true)
		get_tree().create_timer(0.2).timeout.connect(func():
			if multiplayer != null and multiplayer.multiplayer_peer != null and is_host:
				if sender in multiplayer.get_peers():
					multiplayer.multiplayer_peer.disconnect_peer(sender)
		)
		return
	var clean_name := p_name.strip_edges().substr(0, 18)
	var clean_uid := p_uid.strip_edges().substr(0, 32)
	if in_match and authority != null:
		for s in authority.seats:
			var s_orig_uid := str(s.get("orig_uid", s.get("player_uid", "")))
			var uid_match := (not clean_uid.is_empty()) and (s_orig_uid == clean_uid)
			var name_match := (str(s.get("orig_name", "")) == clean_name or str(s.get("orig_name", "")) == p_name)
			if bool(s.get("disconnected_human", false)) and (uid_match or name_match):
				var reclaimed_name := clean_name if not clean_name.is_empty() else str(s.get("orig_name", "Player"))
				s["peer_id"] = sender
				s["player_uid"] = clean_uid if not clean_uid.is_empty() else s_orig_uid
				s["is_bot"] = false
				s["disconnected_human"] = false
				s["name"] = reclaimed_name
				var s_idx := int(s.get("seat_idx", 0))
				if s_idx >= 0 and s_idx < lobby_seats.size():
					lobby_seats[s_idx]["peer_id"] = sender
					lobby_seats[s_idx]["player_uid"] = str(s["player_uid"])
					lobby_seats[s_idx]["is_bot"] = false
					lobby_seats[s_idx]["name"] = reclaimed_name
				_rpc_begin_match.rpc_id(sender)
				if authority.has_method("reclaim_seat"):
					authority.reclaim_seat(s_idx, sender)
				authority.banner_text = "%s reconnected and reclaimed their seat!" % reclaimed_name
				authority._sync_all()
				_broadcast_lobby()
				return
		multiplayer.multiplayer_peer.disconnect_peer(sender)
		return
	if in_match or lobby_seats.size() >= Config.MAX_PLAYERS:
		multiplayer.multiplayer_peer.disconnect_peer(sender)
		return
	for s in lobby_seats:
		if int(s["peer_id"]) == sender:
			return
	if clean_name.is_empty():
		clean_name = "Player %d" % (lobby_seats.size() + 1)
	var rmode := str(room_settings.get("rule_mode", Config.RULE_CAMPAIGN_VAULT))
	var clean_dcfg := Config.sanitize_deck_cfg(dcfg, rmode)
	lobby_seats.append({
		"seat_idx": lobby_seats.size(),
		"peer_id": sender,
		"player_uid": clean_uid,
		"name": clean_name,
		"is_bot": false,
		"ready": false,
		"deck_cfg": clean_dcfg,
	})
	_reindex_lobby()
	_broadcast_lobby()


@rpc("any_peer", "call_local", "reliable")
func _rpc_set_ready(want_ready: bool) -> void:
	if not multiplayer.is_server() or in_match:
		return
	var pid := _sender_peer()
	for s in lobby_seats:
		if int(s["peer_id"]) == pid:
			s["ready"] = want_ready
	_broadcast_lobby()


@rpc("any_peer", "call_local", "reliable")
func _rpc_update_deck(dcfg: Dictionary) -> void:
	if not multiplayer.is_server() or in_match:
		return
	_apply_deck_for_peer(_sender_peer(), dcfg)


@rpc("any_peer", "call_local", "reliable")
func _rpc_client_play_cards(seat_hint: int, card_indices: Array, target_seat: int, chosen_suit: String) -> void:
	if multiplayer.is_server() and authority != null:
		authority.handle_play_cards(_sender_peer(), seat_hint, card_indices, target_seat, chosen_suit)


@rpc("any_peer", "call_local", "reliable")
func _rpc_client_draw_card(seat_hint: int) -> void:
	if multiplayer.is_server() and authority != null:
		authority.handle_draw_card(_sender_peer(), seat_hint)


@rpc("any_peer", "call_local", "reliable")
func _rpc_client_use_item(seat_hint: int, item_id: String, target_seat: int) -> void:
	if multiplayer.is_server() and authority != null:
		authority.handle_use_item(_sender_peer(), seat_hint, item_id, target_seat)


@rpc("any_peer", "call_local", "reliable")
func _rpc_client_parry(seat_hint: int, choice: String) -> void:
	if multiplayer.is_server() and authority != null:
		authority.handle_parry_response(_sender_peer(), seat_hint, choice)


@rpc("any_peer", "call_local", "reliable")
func _rpc_client_ghost_action(seat_hint: int, action_id: String, target_seat: int) -> void:
	if multiplayer.is_server() and authority != null:
		authority.handle_ghost_action(_sender_peer(), seat_hint, action_id, target_seat)


@rpc("authority", "call_local", "reliable")
func _rpc_sync_lobby(seats_data: Array, settings_data: Dictionary) -> void:
	lobby_seats = seats_data.duplicate(true)
	room_settings = settings_data.duplicate(true)
	var mine := multiplayer.get_unique_id()
	for s in lobby_seats:
		if int(s["peer_id"]) == mine:
			my_seat_idx = int(s["seat_idx"])
			break
	lobby_updated.emit(lobby_seats, room_settings)


@rpc("authority", "call_local", "reliable")
func _rpc_begin_match() -> void:
	in_match = true
	last_public_state.clear()
	last_private_packet.clear()
	match_started.emit({})


@rpc("authority", "call_local", "reliable")
func _rpc_sync_public_state(state: Dictionary) -> void:
	last_public_state = state
	public_state_received.emit(state)


@rpc("authority", "call_local", "reliable")
func _rpc_sync_private_hand(s_idx: int, hand: Array, items: Array, meta: Dictionary) -> void:
	my_seat_idx = s_idx
	last_private_packet = {"seat": s_idx, "hand": hand, "items": items, "meta": meta}
	private_hand_received.emit(s_idx, hand, items, meta)


@rpc("authority", "call_local", "reliable")
func _rpc_play_vfx(evt: Dictionary) -> void:
	vfx_event_received.emit(evt)


@rpc("authority", "reliable")
func _rpc_version_mismatch(host_ver: String, client_ver: String) -> void:
	var msg := "Neshodná verze hry! Host: v%s, Ty: v%s — stáhněte oba nejnovější verzi z Gitu. (Version mismatch!)" % [host_ver, client_ver]
	status_changed.emit(msg, true)
	leave_room(true)


@rpc("authority", "call_local", "reliable")
func _rpc_end_match(winner_seat: int, summary: Dictionary) -> void:
	in_match = false
	var seats_arr: Array = summary.get("seats", [])
	var win_seats: Array = summary.get("winner_seats", [winner_seat])
	var did_win := (my_seat_idx in win_seats)
	var local_won := 1 if did_win else -1
	var my_best_slam := int(summary.get("best_slam", 0))
	for s in seats_arr:
		if s is Dictionary and int((s as Dictionary).get("seat_idx", -1)) == my_seat_idx:
			my_best_slam = maxi(my_best_slam, int((s as Dictionary).get("best_slam", 0)))
			break
	if not bool(get_meta("skip_profile_write", false)):
		var is_ranked := str(room_settings.get("match_mode", "")) == Config.MODE_RANKED
		History.record_match_result(local_won, my_best_slam, is_ranked)
		var gmode := str(summary.get("game_mode", Config.GAME_MODE_FFA))
		var b_done := History.record_bounty_event({
			"played": true,
			"won": did_win,
			"game_mode": gmode,
			"chaos": bool(room_settings.get("chaos_events", false)) or bool(room_settings.get("secret_objectives", false)),
		})
		var prof := Config.Catalog.load_profile()
		if did_win:
			prof["mp_wins"] = int(prof.get("mp_wins", 0)) + 1
			AchievementManager.unlock(prof, "ACH_MP_FIRST_WIN")
			if gmode == Config.GAME_MODE_2V2:
				AchievementManager.unlock(prof, "ACH_MP_2V2_WIN")
			elif gmode == Config.GAME_MODE_KING:
				AchievementManager.unlock(prof, "ACH_MP_KING_SLAYER")
			elif gmode == Config.GAME_MODE_RAID:
				AchievementManager.unlock(prof, "ACH_MP_RAID_CLEAR")
		if not b_done.is_empty():
			AchievementManager.unlock(prof, "ACH_MP_BOUNTY")
		AchievementManager.evaluate_profile_milestones(prof)
		Config.Catalog.save_profile(prof)
		for s in seats_arr:
			if not (s is Dictionary):
				continue
			var sd := s as Dictionary
			if int(sd.get("seat_idx", -1)) == my_seat_idx or bool(sd.get("is_bot", false)):
				continue
			var opp_name := str(sd.get("name", ""))
			var opp_char := str(sd.get("character_id", ""))
			if is_host:
				var pid := int(sd.get("peer_id", 0))
				var rip := str(peer_remote_ips.get(pid, ""))
				History.record_opponent(opp_name, rip, _host_port, false, opp_char, local_won)
			else:
				var host_seat := int(sd.get("seat_idx", -1)) == 0
				History.record_opponent(opp_name, last_connected_ip if host_seat else "", last_connected_port, host_seat, opp_char, local_won)
	match_ended.emit(winner_seat, summary)


@rpc("any_peer", "call_local", "reliable")
func _rpc_rematch_vote(want_rematch: bool) -> void:
	if not multiplayer.is_server() or not in_session:
		return
	var sender := _sender_peer()
	rematch_votes[sender] = want_rematch
	var total_humans := 0
	var ready_count := 0
	var voter_names: Array[String] = []
	var req_name := ""
	for s in lobby_seats:
		if bool(s.get("is_bot", false)):
			continue
		total_humans += 1
		var pid := int(s.get("peer_id", 0))
		if bool(rematch_votes.get(pid, false)):
			ready_count += 1
			var sname := str(s.get("name", "Player"))
			voter_names.append(sname)
			if pid == sender and want_rematch:
				req_name = sname
	var voted_peers: Array = []
	for k_p in rematch_votes.keys():
		if bool(rematch_votes[k_p]):
			voted_peers.append(int(k_p))
	var state := {
		"ready_count": ready_count,
		"total_humans": total_humans,
		"voter_names": voter_names,
		"requester_name": req_name,
		"voted_peers": voted_peers,
	}
	_rpc_sync_rematch_state.rpc(state)
	if total_humans > 0 and ready_count >= total_humans:
		call_deferred("start_match")


@rpc("authority", "call_local", "reliable")
func _rpc_sync_rematch_state(state: Dictionary) -> void:
	rematch_state = state.duplicate(true)
	rematch_state_updated.emit(rematch_state)


@rpc("authority", "call_local", "reliable")
func _rpc_return_to_lobby() -> void:
	in_match = false
	rematch_votes.clear()
	rematch_state.clear()
	last_public_state.clear()
	last_private_packet.clear()
	returned_to_lobby.emit()


@rpc("any_peer", "call_local", "reliable")
func _rpc_lobby_chat(msg: String) -> void:
	if not multiplayer.is_server() or not in_session:
		return
	var clean := msg.strip_edges().substr(0, 120)
	if clean.is_empty():
		return
	var sender := _sender_peer()
	var sname := "Player"
	for s in lobby_seats:
		if int(s.get("peer_id", 0)) == sender:
			sname = str(s.get("name", "Player"))
			break
	_rpc_deliver_lobby_chat.rpc(sname, clean)


@rpc("authority", "call_local", "reliable")
func _rpc_deliver_lobby_chat(sender_name: String, text: String) -> void:
	lobby_chat_received.emit(sender_name, text)

@rpc("any_peer", "call_local", "reliable")
func _rpc_send_emote(emote_id: String) -> void:
	if not multiplayer.is_server() or not in_session:
		return
	if Config.get_emote_info(emote_id).is_empty():
		return
	var sender := _sender_peer()
	var now_ms := Time.get_ticks_msec()
	if now_ms - int(_emote_last_msec_by_peer.get(sender, 0)) < 600:
		return
	_emote_last_msec_by_peer[sender] = now_ms
	var s_idx := 0
	var sname := "Duelist"
	var seat_src := authority.seats if (in_match and authority != null) else lobby_seats
	for s in seat_src:
		if int(s.get("peer_id", 0)) == sender:
			s_idx = int(s.get("seat_idx", 0))
			sname = str(s.get("name", "Duelist"))
			break
	_rpc_deliver_emote.rpc(s_idx, sname, emote_id)
	# Optional bot banter reply
	for s in seat_src:
		if bool(s.get("is_bot", false)) and int(s.get("seat_idx", -1)) != s_idx:
			var reply_id := "EMOTE_LAUGH" if emote_id == "EMOTE_TAUNT" else "EMOTE_CHEERS"
			_rpc_deliver_emote.rpc(int(s.get("seat_idx", 1)), str(s.get("name", "Bot")), reply_id)
			break

@rpc("authority", "call_local", "reliable")
func _rpc_deliver_emote(seat_idx: int, sender_name: String, emote_id: String) -> void:
	if seat_idx == my_seat_idx and not bool(get_meta("skip_profile_write", false)):
		History.record_bounty_event({"emote_sent": true})
	emote_received.emit(seat_idx, sender_name, emote_id)

@rpc("any_peer", "call_remote", "reliable")
func _rpc_ping_req(client_t0: int) -> void:
	if multiplayer.is_server():
		_rpc_ping_ack.rpc_id(_sender_peer(), client_t0)

@rpc("authority", "call_remote", "reliable")
func _rpc_ping_ack(client_t0: int) -> void:
	last_ping_ms = maxi(1, Time.get_ticks_msec() - client_t0)
	ping_updated.emit(last_ping_ms)


@rpc("authority", "call_local", "reliable")
func _rpc_sync_draft_state(pub_state: Dictionary, priv_offers: Array) -> void:
	var was_in_draft := in_draft
	in_draft = bool(pub_state.get("active", false))
	if in_draft and not was_in_draft:
		draft_started.emit(pub_state)
	draft_updated.emit(pub_state, priv_offers)


@rpc("authority", "call_local", "reliable")
func _rpc_finish_draft() -> void:
	in_draft = false
	draft_finished.emit()


@rpc("any_peer", "call_local", "reliable")
func _rpc_client_draft_pick(seat_hint: int, choice_id: String) -> void:
	if not multiplayer.is_server() or not in_draft or draft_engine == null:
		return
	var sender := _sender_peer()
	var sidx := seat_hint
	for s in lobby_seats:
		if int(s.get("peer_id", 0)) == sender:
			sidx = int(s.get("seat_idx", seat_hint))
			break
	draft_engine.submit_pick(sidx, choice_id)


@rpc("any_peer", "call_local", "reliable")
func _rpc_client_draft_ban(seat_hint: int, card_id: String) -> void:
	if not multiplayer.is_server() or not in_draft or draft_engine == null:
		return
	var sender := _sender_peer()
	var sidx := seat_hint
	for s in lobby_seats:
		if int(s.get("peer_id", 0)) == sender:
			sidx = int(s.get("seat_idx", seat_hint))
			break
	draft_engine.submit_ban(sidx, card_id)
