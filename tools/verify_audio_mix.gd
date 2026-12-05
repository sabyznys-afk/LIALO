extends SceneTree

const MpLobbyScript := preload("res://scripts/mp/mp_lobby_overlay.gd")
const MpBattleScript := preload("res://scripts/mp/mp_battle_table_3d.gd")

var _passed := 0
var _fails: Array[String] = []


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("PASS [%02d]: %s" % [_passed, msg])
	else:
		_fails.append(msg)
		push_error("FAIL: " + msg)


func _init() -> void:
	create_timer(60.0).timeout.connect(func() -> void:
		push_error("TIMEOUT: verify_audio_mix exceeded 60s")
		quit(124)
	)
	call_deferred("_run")


func _collect_visible_texts(node: Node, out: Array[String]) -> void:
	if node is Control and not (node as Control).visible:
		return
	if node is Label:
		out.append((node as Label).text)
	elif node is Button:
		out.append((node as Button).text)
	for ch in node.get_children():
		_collect_visible_texts(ch, out)


func _run() -> void:
	print("=== VERIFY DAY 6 AUDIO MIX, MP SAMPLES & LAN/VPN ARENA ===")
	LialoI18n.set_language("en")

	# 1. 5-Bus Architecture & Limiter Ceiling
	for bus_name in ["Master", "Music", "SFX", "Ambience", "UI"]:
		_check(AudioServer.get_bus_index(bus_name) >= 0, "AudioServer contains bus '%s'" % bus_name)
	var m_idx := AudioServer.get_bus_index("Master")
	var lim: AudioEffectLimiter = null
	if m_idx >= 0:
		for ei in range(AudioServer.get_bus_effect_count(m_idx)):
			var eff := AudioServer.get_bus_effect(m_idx, ei)
			if eff is AudioEffectLimiter:
				lim = eff as AudioEffectLimiter
				break
	_check(lim != null and lim.ceiling_db <= -0.49, "Master bus has AudioEffectLimiter <= -0.49 dB (got %.2f)" % (lim.ceiling_db if lim != null else 0.0))

	# 2. GameAudio Ducking, Bus Routing & Anti-Spam Throttling
	var ga := root.get_node_or_null("GameAudio")
	_check(ga != null, "GameAudio autoload mounted")
	if ga != null:
		ga.call("apply_options", {"muted": false, "master_volume": 100, "music_volume": 80, "sfx_volume": 90, "ambient_volume": 70})
		_check(str(ga.call("resolve_bus_for_sfx", "card_slam")) == "SFX", "card_slam routes to SFX bus")
		_check(str(ga.call("resolve_bus_for_sfx", "ui_click")) == "UI", "ui_click routes to UI bus")
		ga.call("duck_bgm", -6.0, 0.25)
		_check(float(ga.call("get_current_duck_db")) <= -5.9, "GameAudio.duck_bgm lowers Music gain to <= -5.9 dB")
		ga.call("get_stream", "res://assets/audio/sfx_card_slam", false)
		ga.call("reset_throttled_count")
		for _i in range(4):
			ga.call("play_sfx", "card_slam")
		_check(int(ga.call("get_throttled_count")) >= 3, "4x rapid card_slam throttles >= 3 duplicate triggers (got %d)" % int(ga.call("get_throttled_count")))
		ga.call("stop_all")
		_check(absf(float(ga.call("get_current_duck_db"))) < 0.01, "GameAudio.stop_all resets BGM ducking")

	# 3. Verify 4 Press Kit MP3 Review Samples load cleanly
	for mp3_rel in [
		"res://docs/press_kit/audio/01_bgm_lobby_znelka.mp3",
		"res://docs/press_kit/audio/02_bgm_era1_egypt.mp3",
		"res://docs/press_kit/audio/03_bgm_battle_epic.mp3",
		"res://docs/press_kit/audio/04_sfx_combat_showcase.mp3",
	]:
		var abs_p := ProjectSettings.globalize_path(mp3_rel)
		var bytes := FileAccess.get_file_as_bytes(abs_p) if FileAccess.file_exists(abs_p) else PackedByteArray()
		var st := AudioStreamMP3.load_from_buffer(bytes) if not bytes.is_empty() else null
		_check(st != null and st.get_length() > 3.0, "Press Kit MP3 sample loads cleanly: %s (%.1fs)" % [mp3_rel.get_file(), st.get_length() if st != null else 0.0])

	# 4. Honest LAN/VPN + Bot MP Lobby Check
	var lobby := MpLobbyScript.new() as Control
	root.add_child(lobby)
	await process_frame
	var vis_texts: Array[String] = []
	_collect_visible_texts(lobby, vis_texts)
	var joined := "\n".join(vis_texts)
	_check(not ("QUICK PLAY" in joined), "MpLobbyOverlay removes misleading QUICK PLAY card")
	_check(not ("Offline" in joined), "MpLobbyOverlay removes confusing Offline badge")
	_check("Ready (LAN / VPN)" in joined, "MpLobbyOverlay displays honest 'Ready (LAN / VPN)' status")
	_check(lobby.get("private_create_btn") != null and lobby.get("private_join_btn") != null and lobby.get("play_match_btn") != null, "MpLobbyOverlay exposes all 3 functional action cards (Host LAN/VPN, Join IP/Code, Practice vs Bots)")
	lobby.queue_free()
	await process_frame

	# 5. Enlivened 4-Player MP 3D Arena Check
	var arena := MpBattleScript.new() as Node3D
	arena.set("my_seat", 0)
	root.add_child(arena)
	await process_frame
	var sample_seats := [
		{"seat_idx": 0, "name": "Host", "alive": true, "hp": 120, "max_hp": 120, "shields": 15, "gold": 30, "hand_count": 4, "deck_count": 20, "mist_cloaked": false, "revealed_cards": [], "ghost_cd": 0.0, "character_id": "CHAR_GUILLOTINE", "sword_skin": "SWORD_RUNE", "color": Color.CYAN},
		{"seat_idx": 1, "name": "Bot 1", "alive": true, "hp": 120, "max_hp": 120, "shields": 10, "gold": 25, "hand_count": 4, "deck_count": 20, "mist_cloaked": false, "revealed_cards": [], "ghost_cd": 0.0, "character_id": "CHAR_MONARCH", "sword_skin": "SWORD_GILDED", "color": Color.GOLD},
		{"seat_idx": 2, "name": "Bot 2", "alive": true, "hp": 120, "max_hp": 120, "shields": 10, "gold": 25, "hand_count": 4, "deck_count": 20, "mist_cloaked": false, "revealed_cards": [], "ghost_cd": 0.0, "character_id": "CHAR_JESTER", "sword_skin": "SWORD_IRON", "color": Color.MAGENTA},
		{"seat_idx": 3, "name": "Bot 3", "alive": true, "hp": 120, "max_hp": 120, "shields": 10, "gold": 25, "hand_count": 4, "deck_count": 20, "mist_cloaked": false, "revealed_cards": [], "ghost_cd": 0.0, "character_id": "CHAR_MISTBLADE", "sword_skin": "SWORD_RUNE", "color": Color.TEAL},
	]
	arena.call("_on_public_state", {
		"seats": sample_seats,
		"turn_seat": 1,
		"active_suit": "CERVEN",
		"round_num": 1,
		"pending_draw_stack": 0,
		"discard_count": 1,
		"top_card": {"suit": "CERVEN", "rank": "K", "edition": "NORMAL", "power_id": ""},
		"match_over": false,
	})
	await process_frame
	var candles: Array = arena.get("_mp_candle_lights")
	var snodes: Dictionary = arena.get("seat_nodes")
	_check(candles.size() >= 3, "MpBattleTable3D spawns >= 3 warm beeswax table candles (got %d)" % candles.size())
	_check(snodes.size() == 4, "MpBattleTable3D builds 4 seats (got %d)" % snodes.size())
	_check(not bool(snodes[0]["avatar"].visible), "Local seat (my_seat=0) avatar stays hidden for camera clearance")
	_check(bool(snodes[1]["turn_ring"].visible) and snodes[1].get("turn_light") != null and bool((snodes[1]["turn_light"] as OmniLight3D).visible), "Active opponent seat 1 displays golden turn ring & overhead turn light")
	_check(snodes[1].get("portrait") != null, "Opponent seat 1 mounts framed heraldic portrait plaque")

	for lang in ["cs", "de", "ja"]:
		LialoI18n.set_language(lang)
		arena.call("_refresh_localized_hud", lang)
	var leave_btn := (arena.get("hud_root") as Control).find_child("MpLeaveBtn", true, false) as Button
	_check(leave_btn != null and leave_btn.text != "" and leave_btn.text != "← Leave", "Live language refresh updated MP HUD button in JA ('%s')" % (leave_btn.text if leave_btn != null else ""))

	arena.queue_free()
	await process_frame
	LialoI18n.set_language("cs")

	print("=== VERIFY AUDIO MIX & MP ARENA SUMMARY: %d passed, %d failed ===" % [_passed, _fails.size()])
	quit(0 if _fails.is_empty() else 1)
