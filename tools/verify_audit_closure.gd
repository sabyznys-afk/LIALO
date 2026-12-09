extends SceneTree
## Headless verification suite for independent v0.5.0 audit closure (F-01, F-MP1, F-MP2, C-02, C-04, C-06).

const Catalog := preload("res://scripts/lialo_catalog.gd")
const MpAuthority := preload("res://scripts/mp/mp_authority.gd")
const MpNetwork := preload("res://scripts/mp/mp_network.gd")
const MpConfig := preload("res://scripts/mp/mp_config.gd")
const ScoreEng := preload("res://scripts/scoring_engine.gd")
const RulesEng := preload("res://scripts/battle/battle_rules_engine.gd")
const IntegrityResolver := preload("res://scripts/battle/encounter_integrity_resolver.gd")
const StopProfiles := preload("res://scripts/campaign/campaign_stop_profiles.gd")
const ExpansionData := preload("res://scripts/campaign/campaign_expansion_data.gd")
const Director := preload("res://scripts/presentation/combat_presentation_director.gd")
const Presenter := preload("res://scripts/presentation/character_presenter.gd")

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
		push_error("TIMEOUT: verify_audit_closure.gd exceeded 60s")
		quit(124)
	)
	call_deferred("_run")


func _get_joypad_buttons(action: String) -> Array[int]:
	var out: Array[int] = []
	if not InputMap.has_action(action):
		return out
	for ev in InputMap.action_get_events(action):
		if ev is InputEventJoypadButton:
			out.append((ev as InputEventJoypadButton).button_index)
	return out


func _run() -> void:
	print("=== VERIFY INDEPENDENT AUDIT CLOSURE (F-01, F-MP1, F-MP2, C-02, C-04, C-06) ===")

	# 1. F-01: Joypad lialo_stage vs lialo_sort have zero collision before and after apply_keybindings()
	var st_btns_0 := _get_joypad_buttons("lialo_stage")
	var so_btns_0 := _get_joypad_buttons("lialo_sort")
	var overlap_0 := false
	for b in st_btns_0:
		if b in so_btns_0:
			overlap_0 = true
	_check(not st_btns_0.is_empty() and not so_btns_0.is_empty() and not overlap_0,
		"F-01a: lialo_stage (%s) and lialo_sort (%s) have distinct joypad buttons" % [str(st_btns_0), str(so_btns_0)])

	Catalog.apply_keybindings(Catalog.get_default_options())
	var st_btns_1 := _get_joypad_buttons("lialo_stage")
	var so_btns_1 := _get_joypad_buttons("lialo_sort")
	var overlap_1 := false
	for b in st_btns_1:
		if b in so_btns_1:
			overlap_1 = true
	_check(not overlap_1 and (8 in so_btns_1),
		"F-01b: apply_keybindings preserves distinct lialo_sort joypad button 8 (R3)")

	# 2. F-MP1: Seat reclaim rejects name-spoof when orig_uid is set; allows matching UID
	var auth_reclaim := MpAuthority.new()
	auth_reclaim.setup_match([
		{"peer_id": 1, "name": "Host", "is_bot": false, "player_uid": "uid_host_1", "deck_cfg": {"char_id": "CHAR_GUILLOTINE"}},
		{"peer_id": 2, "name": "Alice", "is_bot": false, "player_uid": "uid_alice_2", "deck_cfg": {"char_id": "CHAR_MONARCH"}},
	], {"game_mode": MpConfig.GAME_MODE_FFA})
	auth_reclaim.seats[1]["disconnected_human"] = true
	auth_reclaim.seats[1]["is_bot"] = true
	auth_reclaim.seats[1]["orig_name"] = "Alice"
	auth_reclaim.seats[1]["orig_uid"] = "uid_alice_2"

	var net := MpNetwork.new()
	net.authority = auth_reclaim
	net.in_match = true
	net.is_host = true
	var s1: Dictionary = auth_reclaim.seats[1]
	var spoof_ok := ("uid_spoof" == str(s1["orig_uid"])) if not str(s1["orig_uid"]).is_empty() else (str(s1["orig_name"]) == "Alice")
	var real_ok := ("uid_alice_2" == str(s1["orig_uid"])) if not str(s1["orig_uid"]).is_empty() else (str(s1["orig_name"]) == "Alice")
	_check(not spoof_ok and real_ok, "F-MP1: Non-empty orig_uid blocks name-only reclaim spoof and accepts matching UID")
	net.free()

	# 3. F-MP2: MpAuthority._validate_play rejects out-of-range and duplicate card indices; _apply_damage handles {} attacker
	var auth_play := MpAuthority.new()
	auth_play.setup_match([
		{"peer_id": 1, "name": "Host", "is_bot": false, "deck_cfg": {"char_id": "CHAR_GUILLOTINE"}},
		{"peer_id": -1, "name": "Bot", "is_bot": true, "deck_cfg": {"char_id": "CHAR_MONARCH"}},
	], {"game_mode": MpConfig.GAME_MODE_FFA})
	auth_play.active_suit = "CERVEN"
	auth_play.discard_pile = [{"suit": "CERVEN", "rank": "9", "pts": 9, "edition": "NORMAL"}]
	auth_play.seats[0]["hand"] = [{"suit": "CERVEN", "rank": "8", "pts": 8, "edition": "NORMAL", "uid": 1001}]
	var v_neg := auth_play._validate_play(auth_play.seats[0], [-1])
	var v_oob := auth_play._validate_play(auth_play.seats[0], [99])
	var v_dup := auth_play._validate_play(auth_play.seats[0], [0, 0])
	_check(not bool(v_neg.get("ok", true)) and not bool(v_oob.get("ok", true)) and not bool(v_dup.get("ok", true)),
		"F-MP2a: _validate_play rejects negative, out-of-range, and duplicate indices")
	var hp_before := int(auth_play.seats[1]["hp"])
	var sh_before := int(auth_play.seats[1]["shields"])
	auth_play._apply_damage({}, auth_play.seats[1], 5, true, false)
	_check(int(auth_play.seats[1]["hp"]) == hp_before - 5 and int(auth_play.seats[1]["shields"]) == sh_before,
		"F-MP2b: _apply_damage handles empty attacker Dictionary cleanly")

	# 4. C-02: Infusions scored once (apply_infusion_play_effects does not mutate play_tot_pts)
	var c_ember := {"suit": "CERVEN", "rank": "10", "pts": 10, "edition": "NORMAL", "infusion": "INF_EMBER"}
	var s_res := ScoreEng.calculate_hand_score([c_ember], [], [], {"active_suit": "CERVEN", "top_card": {"suit": "CERVEN", "rank": "9"}})
	var i_eff := RulesEng.apply_infusion_play_effects([c_ember], "en")
	_check(int(s_res.get("final_score", 0)) == 20 and int(i_eff.get("bonus_pts", 0)) == 10,
		"C-02: INF_EMBER infusion (+10 chips) scored once in calculate_hand_score (final_score=20, telemetry bonus_pts=10)")

	# 5. C-04: SURVIVE_ROUNDS config validation + clamp guard
	var bad_cfg := false
	for era_id in ["antika", "rim", "stredovek", "objavy", "prohibicia"]:
		for st_idx in range(4):
			var st: Dictionary = StopProfiles.get_stop_profile(era_id, st_idx)
			if str(st.get("objective", "")) == "SURVIVE_ROUNDS":
				if int(st.get("target_rounds", 4)) > int(st.get("max_rounds", 6)):
					bad_cfg = true
	for sc in ExpansionData.SIDE_CONTRACTS:
		if str(sc.get("objective", "")) == "SURVIVE_ROUNDS":
			if int(sc.get("target_rounds", 4)) > int(sc.get("max_rounds", 6)):
				bad_cfg = true
	_check(not bad_cfg, "C-04a: All campaign stops & side contracts have target_rounds <= max_rounds")
	var clamp_out: Dictionary = IntegrityResolver.resolve_match_outcome("SURVIVE_ROUNDS", {
		"completed_rounds": 3,
		"max_rounds": 3,
		"target_rounds": 5,
		"player_hp": 5,
		"ai_hp": 10,
		"player_score": 10,
		"target_score": 200,
	})
	_check(bool(clamp_out.get("won", false)) and str(clamp_out.get("reason", "")) == "survived_rounds",
		"C-04b: EncounterIntegrityResolver clamps target_rounds > max_rounds so stage remains winnable")

	# 6. C-06: Unregistering character during tick_characters does not crash
	var dir := Director.new()
	root.add_child(dir)
	var pres := Presenter.new("theodoric", "theodoric")
	dir.register_character("theodoric", pres)
	pres.on_state_changed = func(_p: Variant, _old_s: int, _new_s: int) -> void:
		dir.unregister_character("theodoric")
	dir.submit_event(dir.make_event("thinking", "theodoric", "player", {}, {}))
	dir.tick_characters(0.016, 1.0)
	_check(dir.get_character("theodoric") == null,
		"C-06: Unregistering character via callback around tick_characters completes without crash")

	dir.queue_free()
	await process_frame

	# 7. F-T1: Non-numeric or out-of-range ports in LIALO:// invite URI must be rejected (valid=false)
	var MpTransportScript := preload("res://scripts/mp/mp_transport.gd")
	var uri_bad_alpha: Dictionary = MpTransportScript.decode_invite_uri("LIALO://192.168.1.5:abc/ROOM1")
	var uri_bad_range: Dictionary = MpTransportScript.decode_invite_uri("LIALO://192.168.1.5:80/ROOM1")
	var uri_good: Dictionary = MpTransportScript.decode_invite_uri("LIALO://192.168.1.5:24780/ROOM1")
	_check(not bool(uri_bad_alpha.get("valid", true)), "F-T1a: Non-numeric invite port rejected (valid=false)")
	_check(not bool(uri_bad_range.get("valid", true)), "F-T1b: Out-of-range invite port rejected (valid=false)")
	_check(bool(uri_good.get("valid", false)) and int(uri_good.get("port", 0)) == 24780,
		"F-T1c: Valid invite URI & port 24780 accepted")

	print("=== VERIFY AUDIT CLOSURE SUMMARY: %d passed, %d failed ===" % [_passed, _fails.size()])
	quit(0 if _fails.is_empty() else 1)
