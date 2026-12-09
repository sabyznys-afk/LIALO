class_name MpTransport
extends RefCounted
## LIALO v0.4.2 — Multiplayer Transport Abstraction Layer (`MpTransport`).
## Unifies:
##   1. `enet`: Verified ENetMultiplayerPeer transport (LAN, Direct IP, ZeroTier/Radmin VPN)
##      plus compact single-string `LIALO://<ip>:<port>/<code>` Invite URIs.
##   2. `steam`: Runtime-detected Steamworks SDR (`SteamMultiplayerPeer` / `Steam` singleton)
##      adapter supporting Steam lobbies & P2P relay when GodotSteam GDExtension binaries
##      are installed, without crashing or faking connectivity on stock Godot builds.

const TRANSPORT_ENET := "enet"
const TRANSPORT_STEAM := "steam"

static func get_steam_status() -> Dictionary:
	var has_steam_singleton := Engine.has_singleton("Steam")
	var has_steam_peer := ClassDB.class_exists(&"SteamMultiplayerPeer")
	var logged_in := false
	var app_id := 0
	if has_steam_singleton:
		var st := Engine.get_singleton("Steam")
		if st != null and st.has_method("loggedOn"):
			logged_in = bool(st.call("loggedOn"))
		if st != null and st.has_method("getAppID"):
			app_id = int(st.call("getAppID"))
	var ready := has_steam_singleton and has_steam_peer and logged_in
	return {
		"has_singleton": has_steam_singleton,
		"has_peer_class": has_steam_peer,
		"logged_in": logged_in,
		"app_id": app_id,
		"available": ready,
		"reason": "Steamworks SDR Active" if ready else "GodotSteam GDExtension not installed — ENet Direct/LAN/VPN active",
	}

static func encode_invite_uri(ip: String, port: int, room_code: String = "") -> String:
	var clean_ip := ip.strip_edges()
	if clean_ip.is_empty():
		clean_ip = "127.0.0.1"
	var clean_code := room_code.strip_edges().to_upper()
	if clean_code.is_empty():
		clean_code = "OPEN"
	return "LIALO://%s:%d/%s" % [clean_ip, clampi(port, 1024, 65535), clean_code]

static func decode_invite_uri(raw: String) -> Dictionary:
	var s := raw.strip_edges()
	var res := {"valid": false, "transport": TRANSPORT_ENET, "ip": "", "port": 24567, "room_code": "", "steam_lobby_id": 0}
	if s.is_empty():
		return res
	var low := s.to_lower()
	if low.begins_with("lialo://"):
		var body := s.substr(8)
		var slash_i := body.find("/")
		var host_part := body.substr(0, slash_i) if slash_i >= 0 else body
		var code_part := body.substr(slash_i + 1) if slash_i >= 0 else ""
		if code_part.to_upper() == "OPEN":
			code_part = ""
		var colon_i := host_part.rfind(":")
		if colon_i > 0:
			res["ip"] = host_part.substr(0, colon_i).strip_edges()
			var port_str := host_part.substr(colon_i + 1).strip_edges()
			if not port_str.is_valid_int():
				return res
			var parsed_port := int(port_str)
			if parsed_port < 1024 or parsed_port > 65535:
				return res
			res["port"] = parsed_port
		else:
			res["ip"] = host_part.strip_edges()
		res["room_code"] = code_part.strip_edges().to_upper()
		res["valid"] = not String(res["ip"]).is_empty()
		return res
	if low.begins_with("steam://joinlobby/"):
		var parts := s.split("/")
		if parts.size() >= 5:
			res["transport"] = TRANSPORT_STEAM
			res["steam_lobby_id"] = int(parts[4])
			res["valid"] = int(res["steam_lobby_id"]) > 0
			return res
	if ":" in s and not " " in s:
		var c_idx := s.rfind(":")
		var ip_cand := s.substr(0, c_idx).strip_edges()
		var pt_cand := int(s.substr(c_idx + 1))
		if ip_cand != "" and pt_cand >= 1024 and pt_cand <= 65535:
			res["ip"] = ip_cand
			res["port"] = pt_cand
			res["valid"] = true
			return res
	return res

static func create_enet_server(port: int, max_clients: int = 8) -> Dictionary:
	var p := ENetMultiplayerPeer.new()
	var err := p.create_server(port, max_clients)
	return {"ok": err == OK, "error": err, "peer": p if err == OK else null, "port": port}

static func create_enet_client(ip: String, port: int) -> Dictionary:
	var p := ENetMultiplayerPeer.new()
	var err := p.create_client(ip, port)
	return {"ok": err == OK, "error": err, "peer": p if err == OK else null, "ip": ip, "port": port}

static func create_steam_host(virtual_port: int = 0) -> Dictionary:
	var st_status := get_steam_status()
	if not bool(st_status.get("has_peer_class", false)):
		return {"ok": false, "error": ERR_UNAVAILABLE, "reason": String(st_status.get("reason", ""))}
	var p: Object = ClassDB.instantiate(&"SteamMultiplayerPeer")
	if p == null or not p.has_method("create_host"):
		return {"ok": false, "error": ERR_CANT_CREATE, "reason": "SteamMultiplayerPeer.create_host unavailable"}
	var err := int(p.call("create_host", virtual_port))
	return {"ok": err == OK, "error": err, "peer": p if err == OK else null}

static func create_steam_client(host_steam_id: int, virtual_port: int = 0) -> Dictionary:
	var st_status := get_steam_status()
	if not bool(st_status.get("has_peer_class", false)):
		return {"ok": false, "error": ERR_UNAVAILABLE, "reason": String(st_status.get("reason", ""))}
	var p: Object = ClassDB.instantiate(&"SteamMultiplayerPeer")
	if p == null or not p.has_method("create_client"):
		return {"ok": false, "error": ERR_CANT_CREATE, "reason": "SteamMultiplayerPeer.create_client unavailable"}
	var err := int(p.call("create_client", host_steam_id, virtual_port))
	return {"ok": err == OK, "error": err, "peer": p if err == OK else null}
