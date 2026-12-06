class_name SteamMpBridge
extends RefCounted

## Dual-Transport Steamworks Bridge for LIALO Multiplayer (1v1 Private Invite & Random 1v1 Matchmaking).
## Automatically uses GodotSteam + SteamMultiplayerPeer (Valve SDR Relay) when available,
## and gracefully falls back to offline/ENet simulation without crashing when Steam is absent.

const Config := preload("res://scripts/mp/mp_config.gd")

signal matchmaking_tick(elapsed_sec: float, status_text: String, bot_backfill_ready: bool)
signal matchmaking_found_lobby(lobby_id: int, host_steam_id: int, draft_mode: String, is_host: bool)
signal private_lobby_created(lobby_id: int, invite_sent: bool)
signal steam_join_requested(lobby_id: int, host_steam_id: int)
signal steam_error(msg: String)

const BOT_BACKFILL_WAIT_SEC := 30.0
const ELO_WINDOW_INITIAL := 150
const ELO_WINDOW_WIDE := 400

var steam_initialized: bool = false
var active_lobby_id: int = 0
var is_lobby_host: bool = false

var matchmaking_active: bool = false
var matchmaking_elapsed: float = 0.0
var matchmaking_elo: int = 1000
var matchmaking_draft_mode: String = Config.DRAFT_NONE
var matchmaking_ranked: bool = true
var matchmaking_bot_ready: bool = false
var _last_search_sec: float = -10.0


static func is_steam_available() -> bool:
	return Engine.has_singleton("Steam")


static func is_steam_p2p_available() -> bool:
	return Engine.has_singleton("Steam") and ClassDB.class_exists(&"SteamMultiplayerPeer")


static func get_steam_singleton() -> Object:
	if Engine.has_singleton("Steam"):
		return Engine.get_singleton("Steam")
	return null


static func get_persona_name(fallback: String = "Duelist") -> String:
	var st := get_steam_singleton()
	if st != null and st.has_method("getPersonaName"):
		var nm := str(st.getPersonaName()).strip_edges()
		if not nm.is_empty():
			return nm.substr(0, 22)
	return fallback


static func get_steam_id() -> int:
	var st := get_steam_singleton()
	if st != null and st.has_method("getSteamID"):
		return int(st.getSteamID())
	return 0


func init_steam(app_id: int = 480) -> bool:
	var st := get_steam_singleton()
	if st == null:
		steam_initialized = false
		return false
	if steam_initialized:
		return true
	if st.has_method("steamInitEx"):
		var res: Variant = st.call("steamInitEx", false, app_id)
		steam_initialized = (res is Dictionary and int(res.get("status", 1)) == 0)
	elif st.has_method("steamInit"):
		var res2: Variant = st.call("steamInit", false)
		steam_initialized = bool(res2)
	else:
		steam_initialized = true
	if steam_initialized:
		_connect_steam_signals(st)
	return steam_initialized


func poll_callbacks() -> void:
	var st := get_steam_singleton()
	if st != null and steam_initialized and st.has_method("run_callbacks"):
		st.call("run_callbacks")


func tick(delta: float) -> void:
	poll_callbacks()
	if not matchmaking_active:
		return
	matchmaking_elapsed += delta
	if matchmaking_elapsed >= BOT_BACKFILL_WAIT_SEC or not is_steam_p2p_available():
		matchmaking_bot_ready = true

	var win := get_current_elo_window(matchmaking_elapsed)
	var win_str := ("±%d ELO" % win) if win > 0 else "Any ELO"
	var st_txt := ""
	if not is_steam_p2p_available():
		st_txt = "Steam P2P offline — Smart Bot 1v1 ready (or use LAN/VPN Host)"
	elif is_lobby_host and active_lobby_id > 0:
		st_txt = "Waiting for 1v1 opponent (%s, %ds)..." % [win_str, int(matchmaking_elapsed)]
	else:
		st_txt = "Searching Steam 1v1 (%s, %ds)..." % [win_str, int(matchmaking_elapsed)]
	matchmaking_tick.emit(matchmaking_elapsed, st_txt, matchmaking_bot_ready)

	if is_steam_p2p_available() and not is_lobby_host and (matchmaking_elapsed - _last_search_sec) >= 4.0:
		_last_search_sec = matchmaking_elapsed
		_request_matching_lobbies()


static func get_current_elo_window(elapsed_sec: float) -> int:
	if elapsed_sec < 12.0:
		return ELO_WINDOW_INITIAL
	if elapsed_sec < 25.0:
		return ELO_WINDOW_WIDE
	return 0 # Any ELO


func create_private_1v1_lobby(draft_mode: String = Config.DRAFT_NONE, vista_era: String = "stredovek") -> bool:
	cancel_matchmaking()
	if not is_steam_p2p_available():
		steam_error.emit("GodotSteam P2P not detected in this build — use LAN / Room Code or install addons/godotsteam.")
		return false
	init_steam()
	var st := get_steam_singleton()
	if st == null or not st.has_method("createLobby"):
		return false
	matchmaking_draft_mode = draft_mode
	is_lobby_host = true
	st.set_meta("pending_lialo_lobby", {
		"mode": "1v1_private",
		"draft_mode": draft_mode,
		"vista_era": vista_era,
		"elo": 1000,
	})
	# LobbyType 1 = FRIENDS_ONLY, max_members = 2
	st.call("createLobby", 1, 2)
	return true


func start_random_1v1_matchmaking(player_elo: int, draft_mode: String = Config.DRAFT_NONE, ranked: bool = true) -> void:
	cancel_matchmaking()
	matchmaking_active = true
	matchmaking_elapsed = 0.0
	matchmaking_elo = player_elo
	matchmaking_draft_mode = draft_mode
	matchmaking_ranked = ranked
	matchmaking_bot_ready = not is_steam_p2p_available()
	_last_search_sec = -10.0

	if not is_steam_p2p_available():
		matchmaking_tick.emit(0.0, "Steam P2P offline — Smart Bot 1v1 ready", true)
		return

	init_steam()
	_request_matching_lobbies()


func cancel_matchmaking() -> void:
	matchmaking_active = false
	matchmaking_elapsed = 0.0
	matchmaking_bot_ready = false
	if active_lobby_id > 0:
		var st := get_steam_singleton()
		if st != null and st.has_method("leaveLobby"):
			st.call("leaveLobby", active_lobby_id)
		active_lobby_id = 0
	is_lobby_host = false


static func create_steam_peer_host() -> MultiplayerPeer:
	if not is_steam_p2p_available():
		return null
	var peer: Variant = ClassDB.instantiate(&"SteamMultiplayerPeer")
	if peer != null and peer.has_method("create_host"):
		var err := int(peer.call("create_host", 0))
		if err == OK:
			return peer as MultiplayerPeer
	return null


static func create_steam_peer_client(host_steam_id: int) -> MultiplayerPeer:
	if not is_steam_p2p_available() or host_steam_id <= 0:
		return null
	var peer: Variant = ClassDB.instantiate(&"SteamMultiplayerPeer")
	if peer != null and peer.has_method("create_client"):
		var err := int(peer.call("create_client", host_steam_id, 0))
		if err == OK:
			return peer as MultiplayerPeer
	return null


func _request_matching_lobbies() -> void:
	var st := get_steam_singleton()
	if st == null:
		return
	var mode_tag := "1v1_draft" if matchmaking_draft_mode != Config.DRAFT_NONE else ("1v1_ranked" if matchmaking_ranked else "1v1_unranked")
	if st.has_method("addRequestLobbyListStringFilter"):
		st.call("addRequestLobbyListStringFilter", "game", "LIALO", 0)
		st.call("addRequestLobbyListStringFilter", "proto", Config.MP_PROTOCOL_VERSION, 0)
		st.call("addRequestLobbyListStringFilter", "mode", mode_tag, 0)
	if st.has_method("addRequestLobbyListResultCountFilter"):
		st.call("addRequestLobbyListResultCountFilter", 16)
	if st.has_method("requestLobbyList"):
		st.call("requestLobbyList")


func _connect_steam_signals(st: Object) -> void:
	if st.has_signal("lobby_created") and not st.is_connected("lobby_created", Callable(self, "_on_steam_lobby_created")):
		st.connect("lobby_created", Callable(self, "_on_steam_lobby_created"))
	if st.has_signal("lobby_match_list") and not st.is_connected("lobby_match_list", Callable(self, "_on_steam_lobby_match_list")):
		st.connect("lobby_match_list", Callable(self, "_on_steam_lobby_match_list"))
	if st.has_signal("lobby_joined") and not st.is_connected("lobby_joined", Callable(self, "_on_steam_lobby_joined")):
		st.connect("lobby_joined", Callable(self, "_on_steam_lobby_joined"))
	if st.has_signal("join_requested") and not st.is_connected("join_requested", Callable(self, "_on_steam_join_requested")):
		st.connect("join_requested", Callable(self, "_on_steam_join_requested"))


func _on_steam_lobby_created(connect_res: int, lobby_id: int) -> void:
	if connect_res != 1:
		steam_error.emit("Steam lobby creation failed (code %d)" % connect_res)
		return
	active_lobby_id = lobby_id
	is_lobby_host = true
	var st := get_steam_singleton()
	if st != null and st.has_method("setLobbyData"):
		var meta: Dictionary = st.get_meta("pending_lialo_lobby", {})
		st.call("setLobbyData", lobby_id, "game", "LIALO")
		st.call("setLobbyData", lobby_id, "proto", Config.MP_PROTOCOL_VERSION)
		st.call("setLobbyData", lobby_id, "mode", str(meta.get("mode", "1v1_private")))
		st.call("setLobbyData", lobby_id, "draft_mode", str(meta.get("draft_mode", Config.DRAFT_NONE)))
		st.call("setLobbyData", lobby_id, "elo", str(meta.get("elo", 1000)))
		if str(meta.get("mode", "")) == "1v1_private":
			var invited := false
			if st.has_method("activateGameOverlayInviteDialog"):
				st.call("activateGameOverlayInviteDialog", lobby_id)
				invited = true
			private_lobby_created.emit(lobby_id, invited)
		else:
			matchmaking_found_lobby.emit(lobby_id, get_steam_id(), str(meta.get("draft_mode", Config.DRAFT_NONE)), true)


func _on_steam_lobby_match_list(lobbies: Array) -> void:
	if not matchmaking_active or is_lobby_host:
		return
	var st := get_steam_singleton()
	if st == null:
		return
	var win := get_current_elo_window(matchmaking_elapsed)
	var best_lid: int = 0
	var best_diff: int = 999999
	for lid_v in lobbies:
		var lid := int(lid_v)
		var l_elo := int(st.call("getLobbyData", lid, "elo")) if st.has_method("getLobbyData") else 1000
		var diff := absi(l_elo - matchmaking_elo)
		if win > 0 and diff > win:
			continue
		if diff < best_diff:
			best_diff = diff
			best_lid = lid
	if best_lid > 0 and st.has_method("joinLobby"):
		st.call("joinLobby", best_lid)
	elif not is_lobby_host and st.has_method("createLobby"):
		is_lobby_host = true
		var mode_tag := "1v1_draft" if matchmaking_draft_mode != Config.DRAFT_NONE else ("1v1_ranked" if matchmaking_ranked else "1v1_unranked")
		st.set_meta("pending_lialo_lobby", {
			"mode": mode_tag,
			"draft_mode": matchmaking_draft_mode,
			"elo": matchmaking_elo,
		})
		# LobbyType 2 = PUBLIC, max_members = 2
		st.call("createLobby", 2, 2)


func _on_steam_lobby_joined(lobby_id: int, _perm: int, _locked: bool, _resp: int) -> void:
	var st := get_steam_singleton()
	if st == null:
		return
	active_lobby_id = lobby_id
	var owner_id := int(st.call("getLobbyOwner", lobby_id)) if st.has_method("getLobbyOwner") else 0
	var my_id := get_steam_id()
	if owner_id > 0 and owner_id != my_id:
		is_lobby_host = false
		var dm := str(st.call("getLobbyData", lobby_id, "draft_mode")) if st.has_method("getLobbyData") else Config.DRAFT_NONE
		matchmaking_active = false
		matchmaking_found_lobby.emit(lobby_id, owner_id, dm, false)


func _on_steam_join_requested(lobby_id: int, _friend_id: int) -> void:
	var st := get_steam_singleton()
	if st != null and st.has_method("joinLobby"):
		st.call("joinLobby", lobby_id)
	steam_join_requested.emit(lobby_id, 0)
