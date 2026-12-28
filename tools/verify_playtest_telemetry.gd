extends SceneTree
## Automated Verification Suite for LIALO Offline Playtest Telemetry & Modals.
## Covers all §9 requirements: opt-in default-off, unique anon IDs, seq ordering,
## all 20 event types, turn indexing, combo & win/loss & resource logging,
## interrupted & corrupted JSONL recovery, feedback storage, bug reporter,
## PII/hidden-AI stripping, RNG invariance, synthetic separation, and modal UI smoke.

const PlaytestTelemetry := preload("res://scripts/core/playtest_telemetry.gd")
const PlaytestFeedbackModal := preload("res://scripts/ui/playtest_feedback_modal.gd")
const PlaytestBugReportModal := preload("res://scripts/ui/playtest_bug_report_modal.gd")
const RulesEng := preload("res://scripts/battle/battle_rules_engine.gd")

var _passed := 0
var _failed := 0


func _check(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s%s" % [label, (" — " + detail) if detail != "" else ""])
	else:
		_failed += 1
		push_error("  [FAIL] %s%s" % [label, (" — " + detail) if detail != "" else ""])


func _init() -> void:
	create_timer(60.0).timeout.connect(func() -> void:
		push_error("TIMEOUT: verify_playtest_telemetry exceeded 60s")
		quit(124)
	)
	call_deferred("_run")


func _run() -> void:
	print("=== VERIFY PLAYTEST TELEMETRY SUITE ===")
	var tmp_dir := OS.get_environment("LIALO_PLAYTEST_DIR").strip_edges()
	if tmp_dir.is_empty():
		tmp_dir = ProjectSettings.globalize_path("user://playtest_telemetry_unit_tmp").replace("\\", "/")
	DirAccess.make_dir_recursive_absolute(tmp_dir)

	# 1. Disabled-by-default check (only valid when env/CLI flags are absent)
	if OS.get_environment("LIALO_PLAYTEST_MODE") != "1" and not ("--playtest-mode" in OS.get_cmdline_args()) and not ("--playtest-mode" in OS.get_cmdline_user_args()):
		_check(not PlaytestTelemetry.is_enabled({}), "Disabled by default when no flag/env/option set")
		var pt_off := PlaytestTelemetry.new()
		var off_started := pt_off.start_session({"encounter_id": "ANT_03_PTOLEMOS"}, {})
		_check(not off_started and not pt_off.is_active(), "start_session() is a no-op when disabled")
		_check(pt_off.record_card_drawn(1, "voluntary").is_empty(), "record_* writes nothing when disabled")
	else:
		print("  [NOTE] Skipping disabled-by-default assertion because LIALO_PLAYTEST_MODE/--playtest-mode is active in env")

	# 2. Unique anonymous session IDs + all 20 event types + strict seq ordering + PII/hidden-AI stripping
	var pt1 := PlaytestTelemetry.new()
	var pt2 := PlaytestTelemetry.new()
	var base_meta := {
		"difficulty": "classic",
		"class": "MAGE",
		"preset": "PRESET_COMBO_BURST",
		"encounter_id": "ANT_03_PTOLEMOS",
		"seed": 20260401,
		"ai_strategy": "unpredictable",
		"encounter_rule": "PAPYRUS_AUCTION",
		"email": "should_be_stripped@example.com",
		"ip_address": "127.0.0.1",
		"username": "secret_user",
		"machine_id": "XYZ-123",
		"ai_hand": [{"suit": "CERVEN", "rank": "E"}],
		"draw_pile": [{"suit": "GULA", "rank": "7"}],
	}
	var ok1 := pt1.start_session(base_meta, {"playtest_mode": true}, "human", true)
	var ok2 := pt2.start_session(base_meta, {"playtest_mode": true}, "simulation", true)
	_check(ok1 and ok2, "Two telemetry sessions started successfully")
	_check(pt1.get_session_id() != "" and pt1.get_session_id() != pt2.get_session_id(),
		"Anonymous session IDs are unique", "%s vs %s" % [pt1.get_session_id(), pt2.get_session_id()])

	# Emit all remaining 19 event types on pt1 (session_started already emitted as #1)
	pt1.record_encounter_started({"target_score": 90})
	pt1.record_turn_started(1, {"player_score": 0, "ai_score": 0})
	pt1.record_decision_snapshot(2, 5, ["CERVEN_10", "GULA_10"], ["ZELEN_7"], {"ai_hand": ["SECRET"], "draw_pile": ["SECRET"]})
	pt1.record_card_selected("CERVEN_10", "10", "CERVEN", true, {"email": "leaked@test.com"})
	pt1.record_combo_staged("10", 2, ["CERVEN_10", "GULA_10"])
	pt1.record_combo_cancelled("10", 1, 420, "unstaged")
	pt1.record_combo_resolved("10", 2, 20, 20, ["gold_bonus"], 980)
	pt1.record_card_played([{"id": "CERVEN_10", "rank": "10"}, {"id": "GULA_10", "rank": "10"}], 20)
	pt1.record_card_drawn(1, "voluntary")
	pt1.record_ability_used("SPEC_ORACLE", "power_card")
	pt1.record_ai_action("combo_play", 12.5, true, false, "unpredictable", {"ai_hand": ["HIDDEN"]})
	pt1.record_damage_received(1, 9, "ace_strike")
	pt1.record_damage_dealt(4, 6, "paired_aces")
	pt1.record_resource_changed("gold", 12, 92, "papyrus_auction")
	pt1.record_invalid_action("combo_slam", "mixed_ranks")
	pt1.record_encounter_won(95, 42, 9, 8)
	pt1.record_encounter_lost(40, 90, 0, 9) # exercising schema coverage on lost event
	pt1.record_session_abandoned("test_coverage")
	pt1.record_feedback_submitted({
		"ratings": {
			"enjoyment": 8, "rules_clarity": 7, "decision_meaningfulness": 8,
			"ai_fairness": 8, "combo_satisfaction": 9, "difficulty_rating": 6,
			"pacing_satisfaction": 8, "replay_likelihood": 9,
		},
		"comments": {
			"most_satisfying": "Landing 2x Ten",
			"most_frustrating": "Scroll tax",
			"most_confusing": "None",
			"one_change": "Bigger preview",
			"play_again_driver": "More combos",
		},
	})
	var p1_path := pt1.get_session_file_path()
	pt1.end_session("completed")

	# Simulation session marked distinctly
	pt2.record_encounter_started({"target_score": 90})
	pt2.record_encounter_won(90, 10, 10, 5)
	var p2_path := pt2.get_session_file_path()
	pt2.end_session("completed")

	var loaded1 := PlaytestTelemetry.load_session_jsonl(p1_path)
	var evs1: Array = loaded1["events"]
	_check(bool(loaded1["ok"]) and evs1.size() == 20, "All 20 event types persisted cleanly", "got %d" % evs1.size())
	var seq_ok := true
	var seen_types := {}
	var raw_txt1 := FileAccess.get_file_as_string(p1_path)
	for i in range(evs1.size()):
		var ev: Dictionary = evs1[i]
		if int(ev.get("event_seq", -1)) != i + 1:
			seq_ok = false
		if not ev.has("schema_version") or int(ev["schema_version"]) != 1:
			seq_ok = false
		seen_types[str(ev.get("event_type", ""))] = true
	_check(seq_ok and seen_types.size() == 20, "Strict event_seq 1..20 ordering & all 20 unique event types present")
	_check(not ("should_be_stripped@example.com" in raw_txt1) and not ("127.0.0.1" in raw_txt1) and not ("secret_user" in raw_txt1) and not ("XYZ-123" in raw_txt1) and not ("leaked@test.com" in raw_txt1),
		"Zero PII persisted (email, ip_address, username, machine_id stripped)")
	_check(not ("ai_hand" in raw_txt1) and not ("draw_pile" in raw_txt1) and not ("HIDDEN" in raw_txt1) and not ("SECRET" in raw_txt1),
		"Zero hidden AI hand or draw-pile contents persisted")

	var loaded2 := PlaytestTelemetry.load_session_jsonl(p2_path)
	_check(str(loaded2["source"]) == "simulation" and bool(loaded2["source_valid"]) and not bool(loaded2["source_conflict"]),
		"Simulation source preserved, valid, and separated from human")
	_check(str(loaded1["source"]) == "human" and bool(loaded1["source_valid"]) and not bool(loaded1["source_conflict"]),
		"Human source validated across all 20 events")

	# 2b. Strict source classification & cross-event conflict regression checks
	var pt_def := PlaytestTelemetry.new()
	pt_def.start_session({"encounter_id": "ANT_03_PTOLEMOS"}, {"playtest_mode": true}, "unknown", true)
	var pdef_path := pt_def.get_session_file_path()
	pt_def.end_session("cleanup")
	var loaded_def := PlaytestTelemetry.load_session_jsonl(pdef_path)
	_check(str(loaded_def["source"]) == "unknown" and not bool(loaded_def["source_valid"]),
		"Explicit 'unknown' source stays 'unknown' (never coerced to human)")

	var pt_omitted := PlaytestTelemetry.new()
	pt_omitted.start_session({"encounter_id": "ANT_03_PTOLEMOS"}, {"playtest_mode": true})
	var pom_path := pt_omitted.get_session_file_path()
	pt_omitted.end_session("cleanup")
	var loaded_om := PlaytestTelemetry.load_session_jsonl(pom_path)
	_check(str(loaded_om["source"]) == "unknown" and not bool(loaded_om["source_valid"]),
		"Omitted default source classifies as 'unknown' (never human)")

	var pt_inv := PlaytestTelemetry.new()
	pt_inv.start_session({"encounter_id": "ANT_03_PTOLEMOS"}, {"playtest_mode": true}, "invalid_bot", true)
	var pinv_path := pt_inv.get_session_file_path()
	pt_inv.end_session("cleanup")
	var loaded_inv := PlaytestTelemetry.load_session_jsonl(pinv_path)
	_check(str(loaded_inv["source"]) == "unknown" and not bool(loaded_inv["source_valid"]),
		"Invalid source string classifies as 'unknown' (never human)")

	var pt_empty := PlaytestTelemetry.new()
	pt_empty.start_session({"encounter_id": "ANT_03_PTOLEMOS"}, {"playtest_mode": true}, "", true)
	var pemp_path := pt_empty.get_session_file_path()
	pt_empty.end_session("cleanup")
	var loaded_emp := PlaytestTelemetry.load_session_jsonl(pemp_path)
	_check(str(loaded_emp["source"]) == "unknown" and not bool(loaded_emp["source_valid"]),
		"Empty source string classifies as 'unknown' (never human)")

	var pt_test_src := PlaytestTelemetry.new()
	pt_test_src.start_session({"encounter_id": "ANT_03_PTOLEMOS"}, {"playtest_mode": true}, "test", true)
	var ptst_path := pt_test_src.get_session_file_path()
	pt_test_src.end_session("cleanup")
	var loaded_tst := PlaytestTelemetry.load_session_jsonl(ptst_path)
	_check(str(loaded_tst["source"]) == "test" and bool(loaded_tst["source_valid"]) and not bool(loaded_tst["source_conflict"]),
		"Valid 'test' source accepted cleanly")

	var miss_src_path := tmp_dir.path_join("missing_source_test.jsonl")
	var mf := FileAccess.open(miss_src_path, FileAccess.WRITE)
	mf.store_line("{\"schema_version\":1,\"session_id\":\"ms1\",\"event_seq\":1,\"event_type\":\"session_started\",\"payload\":{}}")
	mf.store_line("{\"schema_version\":1,\"session_id\":\"ms1\",\"event_seq\":2,\"event_type\":\"encounter_won\",\"payload\":{}}")
	mf.close()
	var loaded_ms := PlaytestTelemetry.load_session_jsonl(miss_src_path)
	_check(str(loaded_ms["source"]) == "unknown" and not bool(loaded_ms["source_valid"]) and int(loaded_ms["invalid_source_events"]) == 2,
		"JSONL missing 'source' classified as 'unknown' with invalid_source_events=2")

	var bad_src_path := tmp_dir.path_join("invalid_source_test.jsonl")
	var bf := FileAccess.open(bad_src_path, FileAccess.WRITE)
	bf.store_line("{\"schema_version\":1,\"session_id\":\"bs1\",\"source\":\"bot\",\"event_seq\":1,\"event_type\":\"session_started\",\"payload\":{}}")
	bf.store_line("{\"schema_version\":1,\"session_id\":\"bs1\",\"source\":\"bot\",\"event_seq\":2,\"event_type\":\"encounter_won\",\"payload\":{}}")
	bf.close()
	var loaded_bs := PlaytestTelemetry.load_session_jsonl(bad_src_path)
	_check(str(loaded_bs["source"]) == "unknown" and not bool(loaded_bs["source_valid"]) and int(loaded_bs["invalid_source_events"]) == 2,
		"JSONL invalid 'source' ('bot') classified as 'unknown'")

	var mix_src_path := tmp_dir.path_join("mixed_source_test.jsonl")
	var xf := FileAccess.open(mix_src_path, FileAccess.WRITE)
	xf.store_line("{\"schema_version\":1,\"session_id\":\"mx1\",\"source\":\"human\",\"event_seq\":1,\"event_type\":\"session_started\",\"payload\":{}}")
	xf.store_line("{\"schema_version\":1,\"session_id\":\"mx1\",\"source\":\"simulation\",\"event_seq\":2,\"event_type\":\"encounter_won\",\"payload\":{}}")
	xf.close()
	var loaded_mx := PlaytestTelemetry.load_session_jsonl(mix_src_path)
	_check(str(loaded_mx["source"]) == "conflict" and bool(loaded_mx["source_conflict"]) and not bool(loaded_mx["source_valid"]),
		"Mixed sources ('human' + 'simulation') flagged as 'conflict'")

	var mix_miss_path := tmp_dir.path_join("mixed_missing_source_test.jsonl")
	var xmf := FileAccess.open(mix_miss_path, FileAccess.WRITE)
	xmf.store_line("{\"schema_version\":1,\"session_id\":\"mx2\",\"source\":\"human\",\"event_seq\":1,\"event_type\":\"session_started\",\"payload\":{}}")
	xmf.store_line("{\"schema_version\":1,\"session_id\":\"mx2\",\"event_seq\":2,\"event_type\":\"encounter_won\",\"payload\":{}}")
	xmf.close()
	var loaded_xm := PlaytestTelemetry.load_session_jsonl(mix_miss_path)
	_check(str(loaded_xm["source"]) == "conflict" and bool(loaded_xm["source_conflict"]) and int(loaded_xm["invalid_source_events"]) == 1,
		"Mixed source ('human' + missing) flagged as 'conflict'")

	# 2c. Best-effort free-text path/email/IPv4 redaction check
	var san := PlaytestTelemetry.sanitize_dict({
		"note": "Contact alice@example.com from 192.168.1.42 at C:\\Users\\Alice\\save.dat or /home/bob/log.txt — great combo!",
	})
	var san_note := str(san["note"])
	_check(not ("alice@example.com" in san_note) and not ("192.168.1.42" in san_note) and not ("Alice" in san_note) and not ("bob" in san_note) and ("<redacted_email>" in san_note) and ("<redacted_ip>" in san_note) and ("<redacted_user_path>" in san_note) and ("great combo!" in san_note),
		"Best-effort redaction scrubs email/IPv4/paths while keeping gameplay text")

	# 3. Turn index verification
	var turn_ev_ok := false
	for ev in evs1:
		if str(ev["event_type"]) == "card_played" and int(ev["turn_index"]) == 1:
			turn_ev_ok = true
	_check(turn_ev_ok, "turn_index propagated accurately to gameplay events")

	# 4. Interrupted session recovery (no terminal event written)
	var pt_int := PlaytestTelemetry.new()
	pt_int.start_session({"encounter_id": "ANT_03_PTOLEMOS", "class": "THIEF"}, {"playtest_mode": true}, "human", true)
	pt_int.record_encounter_started({"target_score": 90})
	pt_int.record_turn_started(1)
	var int_path := pt_int.get_session_file_path()
	# Simulate crash without calling end_session() — JSONL was already flushed!
	var loaded_int := PlaytestTelemetry.load_session_jsonl(int_path)
	_check(bool(loaded_int["ok"]) and bool(loaded_int["interrupted"]) and (loaded_int["events"] as Array).size() == 3,
		"Interrupted session detected & flushed events recovered")
	pt_int.end_session("cleanup")

	# 5. Corrupted JSONL recovery
	var corrupt_path := tmp_dir.path_join("corrupt_test.jsonl")
	var cf := FileAccess.open(corrupt_path, FileAccess.WRITE)
	cf.store_line("{\"schema_version\":1,\"session_id\":\"abc\",\"source\":\"human\",\"event_seq\":1,\"event_type\":\"session_started\",\"payload\":{}}")
	cf.store_line("{TRUNCATED GARBAGE")
	cf.store_line("{\"missing_event_type\":true}")
	cf.store_line("{\"schema_version\":1,\"session_id\":\"abc\",\"source\":\"human\",\"event_seq\":2,\"event_type\":\"encounter_won\",\"payload\":{}}")
	cf.close()
	var loaded_cor := PlaytestTelemetry.load_session_jsonl(corrupt_path)
	_check(bool(loaded_cor["ok"]) and int(loaded_cor["corrupted_lines"]) == 2 and (loaded_cor["events"] as Array).size() == 2,
		"Corrupted/truncated JSONL lines skipped safely while valid events load")

	# 6. Local bug report generation (zero PII, includes public ring buffer, excludes hidden AI)
	var pt_bug := PlaytestTelemetry.new()
	pt_bug.start_session({"encounter_id": "ANT_03_PTOLEMOS", "class": "KNIGHT"}, {"playtest_mode": true}, "human", true)
	pt_bug.record_encounter_started({"target_score": 90})
	pt_bug.record_invalid_action("play_card", "Card blocked at C:\\Users\\Alice\\test.png")
	var bug_path := pt_bug.write_bug_report("Testing local report", ["sample error"], "C:\\Users\\Alice\\shot.png", {"ai_hand": ["SECRET"]})
	_check(bug_path != "" and FileAccess.file_exists(bug_path), "Local bug report JSON written", bug_path.get_file())
	var bug_txt := FileAccess.get_file_as_string(bug_path)
	_check(not ("Alice" in bug_txt) and not ("ai_hand" in bug_txt) and ("<redacted_user_path>" in bug_txt),
		"Bug report redacts user path & excludes hidden AI hand")
	pt_bug.end_session("completed")

	# 7. Zero gameplay RNG perturbation check
	var test_hand := [
		{"suit": "CERVEN", "rank": "7", "pts": 7, "edition": "NORMAL", "power_id": ""},
		{"suit": "ZELEN", "rank": "10", "pts": 10, "edition": "NORMAL", "power_id": ""},
		{"suit": "GULA", "rank": "H", "pts": 16, "edition": "NORMAL", "power_id": ""},
	]
	var always_ok := func(_c: Dictionary) -> bool: return true
	var ai_a := RulesEng.choose_ai_play_plan(test_hand, {"encounter_rule": "PAPYRUS_AUCTION", "round_num": 1, "active_suit": "CERVEN", "rng": RulesEng.create_seeded_rng(777), "campaign_difficulty": "classic"}, always_ok)
	var pt_rng := PlaytestTelemetry.new()
	pt_rng.start_session({"encounter_id": "ANT_03_PTOLEMOS", "seed": 777}, {"playtest_mode": true}, "test", true)
	var ai_b := RulesEng.choose_ai_play_plan(test_hand, {"encounter_rule": "PAPYRUS_AUCTION", "round_num": 1, "active_suit": "CERVEN", "rng": RulesEng.create_seeded_rng(777), "campaign_difficulty": "classic"}, always_ok)
	pt_rng.record_ai_action("card_play", 1.0, bool(ai_b.get("is_combo", false)), false, "unpredictable")
	pt_rng.end_session("completed")
	_check(str(ai_a) == str(ai_b), "Zero gameplay RNG perturbation with telemetry active")

	# 7b. Automated QA vs real interactive live-session source resolution
	_check(PlaytestTelemetry.resolve_live_session_source() == "test",
		"resolve_live_session_source() returns 'test' inside headless --script runner (never human)")
	_check(PlaytestTelemetry.resolve_live_session_source_from_args(["--rendering-driver", "opengl3", "--playtest-mode", "--qa-capture-dir=C:/tmp", "--qa-playtest-smoke"], false, "", "") == "test",
		"--qa-playtest-smoke resolves to 'test' (never human)")
	_check(PlaytestTelemetry.resolve_live_session_source_from_args(["--script", "res://tools/foo.gd"], false, "", "") == "test",
		"--script launch resolves to 'test' (never human)")
	_check(PlaytestTelemetry.resolve_live_session_source_from_args(["--playtest-mode"], false, "", "1") == "test",
		"LIALO_AUTOMATED_QA=1 resolves to 'test' (never human)")
	_check(PlaytestTelemetry.resolve_live_session_source_from_args(["--playtest-mode"], false, "simulation", "") == "simulation",
		"LIALO_PLAYTEST_SOURCE=simulation resolves to 'simulation'")
	_check(PlaytestTelemetry.resolve_live_session_source_from_args(["--rendering-driver", "opengl3", "--playtest-mode"], false, "", "") == "human",
		"Clean interactive GUI launch resolves to 'human'")
	_check(PlaytestTelemetry.resolve_live_session_source_from_args(["--playtest-mode"], false, "invalid_garbage", "") == "human",
		"Invalid env source ignored on clean interactive GUI launch")

	# 8. Modal UI smoke check (zero leaks, clean open/collect/close/free)
	var fb_modal := PlaytestFeedbackModal.new()
	root.add_child(fb_modal)
	fb_modal.open_modal("anon123", "ANT_03_PTOLEMOS", "MAGE", "en")
	var fb_payload := fb_modal.collect_payload()
	_check(fb_modal.visible and (fb_payload["ratings"] as Dictionary).size() == 8 and (fb_payload["comments"] as Dictionary).size() == 5,
		"PlaytestFeedbackModal opens with 8 ratings & 5 text fields")
	fb_modal.close_modal()
	_check(not fb_modal.visible and fb_modal.mouse_filter == Control.MOUSE_FILTER_IGNORE,
		"PlaytestFeedbackModal clears mouse_filter on close")
	fb_modal.queue_free()

	var bug_modal := PlaytestBugReportModal.new()
	root.add_child(bug_modal)
	bug_modal.open_modal("anon123", "ANT_03_PTOLEMOS", 3, "KNIGHT", "en")
	_check(bug_modal.visible, "PlaytestBugReportModal opens cleanly")
	bug_modal.close_modal()
	_check(not bug_modal.visible and bug_modal.mouse_filter == Control.MOUSE_FILTER_IGNORE,
		"PlaytestBugReportModal clears mouse_filter on close")
	bug_modal.queue_free()

	await process_frame
	print("=== VERIFY_PLAYTEST_TELEMETRY: %d passed, %d failed ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
