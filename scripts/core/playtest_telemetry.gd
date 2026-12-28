class_name PlaytestTelemetry
extends RefCounted
## Lightweight, privacy-friendly, offline-only local playtest telemetry for LIALO.
## Strictly DISABLED by default in normal play and release builds.
## Activate explicitly via:
##   - In-game Options toggle: Playtest Mode = ON (options key: "playtest_mode")
##   - Launch arg:             --playtest-mode
##   - Environment variable:   LIALO_PLAYTEST_MODE=1
## Optional storage dir override: LIALO_PLAYTEST_DIR=<absolute path>
## Zero network calls, zero hidden AI-hand logging, zero gameplay RNG touch.
## Best-effort privacy redaction only (strips disallowed keys and redacts user paths,
## email-like tokens, and IPv4 strings). Free-text feedback is NOT guaranteed PII-free.

const SaveStore := preload("res://scripts/core/save_store.gd")
const BuildIdentity := preload("res://scripts/core/build_identity.gd")

const SCHEMA_VERSION: int = 1
const MAX_PUBLIC_RING: int = 25
const VALID_SOURCES: Array[String] = ["human", "simulation", "test"]

const EVENT_TYPES: Array[String] = [
	"session_started",
	"encounter_started",
	"turn_started",
	"decision_snapshot",
	"card_selected",
	"card_played",
	"card_drawn",
	"combo_staged",
	"combo_cancelled",
	"combo_resolved",
	"ability_used",
	"ai_action",
	"damage_received",
	"damage_dealt",
	"resource_changed",
	"invalid_action",
	"encounter_won",
	"encounter_lost",
	"session_abandoned",
	"feedback_submitted",
]

const DISALLOWED_KEYS: Array[String] = [
	"email",
	"ip",
	"ip_address",
	"username",
	"user_name",
	"hostname",
	"host_name",
	"machine_id",
	"device_id",
	"player_name",
	"os_user",
	"ai_hand",
	"hidden_hand",
	"rival_hand",
	"draw_pile",
	"deck_contents",
	"unrevealed_cards",
]

const TERMINAL_EVENTS: Array[String] = [
	"encounter_won",
	"encounter_lost",
	"session_abandoned",
]

static var _fallback_seq: int = 0

var _active: bool = false
var _encounter_open: bool = false
var _terminal_emitted: bool = false
var _session_id: String = ""
var _source: String = "unknown"
var _event_seq: int = 0
var _turn_index: int = 0
var _start_ticks_ms: int = 0
var _session_file_path: String = ""
var _file: FileAccess = null
var _meta: Dictionary = {}
var _recent_public_events: Array[Dictionary] = []
var _last_error_messages: Array[String] = []


static func is_enabled(opts: Dictionary = {}) -> bool:
	if bool(opts.get("playtest_mode", false)):
		return true
	if OS.get_environment("LIALO_PLAYTEST_MODE") == "1":
		return true
	for arg in OS.get_cmdline_args():
		if arg == "--playtest-mode":
			return true
	for arg in OS.get_cmdline_user_args():
		if arg == "--playtest-mode":
			return true
	return false


static func get_sessions_dir() -> String:
	var override := OS.get_environment("LIALO_PLAYTEST_DIR").strip_edges()
	if not override.is_empty():
		return override.replace("\\", "/")
	return ProjectSettings.globalize_path(SaveStore.resolve_path("user://playtest_sessions")).replace("\\", "/")


static func generate_anonymous_id() -> String:
	var crypto := Crypto.new()
	var buf := crypto.generate_random_bytes(8)
	if buf.size() == 8:
		return buf.hex_encode()
	_fallback_seq += 1
	return "pt_%d_%d" % [Time.get_unix_time_from_system(), _fallback_seq]


static func _utc_iso_now() -> String:
	return Time.get_datetime_string_from_system(true, false) + "Z"


static func normalize_source(raw: Variant) -> String:
	if not (raw is String):
		return "unknown"
	var s := (raw as String).strip_edges().to_lower()
	return s if (s in VALID_SOURCES) else "unknown"


static func resolve_live_session_source_from_args(args: Array, is_headless: bool, env_source: String = "", env_automated_qa: String = "") -> String:
	var auto_flag := env_automated_qa.strip_edges().to_lower()
	if is_headless or (auto_flag in ["1", "true", "yes", "on"]):
		return "test"
	for raw_a in args:
		var a := str(raw_a).strip_edges().to_lower()
		if a == "--script" or a.begins_with("--qa-"):
			return "test"
	var clean_env := env_source.strip_edges().to_lower()
	if clean_env in ["simulation", "test"]:
		return clean_env
	return "human"


static func resolve_live_session_source() -> String:
	var all_args: Array = []
	for a in OS.get_cmdline_args():
		all_args.append(a)
	for a in OS.get_cmdline_user_args():
		all_args.append(a)
	return resolve_live_session_source_from_args(
		all_args,
		DisplayServer.get_name() == "headless",
		OS.get_environment("LIALO_PLAYTEST_SOURCE"),
		OS.get_environment("LIALO_AUTOMATED_QA")
	)


static func _redact_string(raw: String) -> String:
	var s := raw
	var rx_path := RegEx.new()
	if rx_path.compile("(?i)(?:[A-Z]:[\\\\/]+Users[\\\\/]+|/(?:Users|home)/)[^\\\\/\\s\"']+") == OK:
		s = rx_path.sub(s, "<redacted_user_path>", true)
	var rx_email := RegEx.new()
	if rx_email.compile("(?i)[A-Z0-9._%+\\-]+@[A-Z0-9.\\-]+\\.[A-Z]{2,}") == OK:
		s = rx_email.sub(s, "<redacted_email>", true)
	var rx_ip := RegEx.new()
	if rx_ip.compile("\\b(?:\\d{1,3}\\.){3}\\d{1,3}\\b") == OK:
		s = rx_ip.sub(s, "<redacted_ip>", true)
	return s


static func sanitize_value(val: Variant) -> Variant:
	if val is Dictionary:
		return sanitize_dict(val as Dictionary)
	elif val is Array:
		var out_arr: Array = []
		for item in (val as Array):
			out_arr.append(sanitize_value(item))
		return out_arr
	elif val is String:
		return _redact_string(val as String)
	return val


static func sanitize_dict(d: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for raw_k in d.keys():
		var k := str(raw_k)
		var kl := k.to_lower()
		if kl in DISALLOWED_KEYS:
			continue
		out[k] = sanitize_value(d[raw_k])
	return out


func is_active() -> bool:
	return _active


func get_session_id() -> String:
	return _session_id


func get_source() -> String:
	return _source


func get_session_file_path() -> String:
	return _session_file_path


func get_event_seq() -> int:
	return _event_seq


func get_turn_index() -> int:
	return _turn_index


func get_recent_public_events() -> Array[Dictionary]:
	return _recent_public_events.duplicate(true)


func set_turn_index(turn_idx: int) -> void:
	_turn_index = maxi(0, turn_idx)


func start_session(meta: Dictionary, opts: Dictionary = {}, source: String = "unknown", force_enable: bool = false) -> bool:
	if _active:
		end_session("restarted")
	if not force_enable and not is_enabled(opts):
		_active = false
		return false

	var clean_source := normalize_source(source)

	var sdir := get_sessions_dir()
	var mk_err := DirAccess.make_dir_recursive_absolute(sdir)
	if mk_err != OK and not DirAccess.dir_exists_absolute(sdir):
		push_warning("PlaytestTelemetry: cannot create sessions dir %s (err=%d)" % [sdir, mk_err])
		return false

	_session_id = generate_anonymous_id()
	_source = clean_source
	_event_seq = 0
	_turn_index = 0
	_encounter_open = false
	_terminal_emitted = false
	_start_ticks_ms = Time.get_ticks_msec()
	_recent_public_events.clear()
	_last_error_messages.clear()

	var manifest := BuildIdentity.get_manifest()
	var vp_sz := DisplayServer.window_get_size()
	var res_str := "%dx%d" % [vp_sz.x, vp_sz.y] if (vp_sz.x > 0 and vp_sz.y > 0) else "headless"
	var clean_meta := sanitize_dict(meta)
	_meta = {
		"game_version": str(clean_meta.get("game_version", manifest.get("game_version", "unknown"))),
		"build_sha": str(clean_meta.get("build_sha", manifest.get("short_commit", "unknown"))),
		"platform": OS.get_name(),
		"resolution": str(clean_meta.get("resolution", res_str)),
		"difficulty": str(clean_meta.get("difficulty", "classic")),
		"class": str(clean_meta.get("class", "NORMAL")),
		"preset": str(clean_meta.get("preset", "")),
		"encounter_id": str(clean_meta.get("encounter_id", "")),
		"seed": clean_meta.get("seed", null),
		"session_start_utc": _utc_iso_now(),
	}

	var safe_stamp := _utc_iso_now().replace(":", "-").replace("T", "_").replace("Z", "")
	_session_file_path = sdir.path_join("session_%s_%s.jsonl" % [safe_stamp, _session_id])
	_file = FileAccess.open(_session_file_path, FileAccess.WRITE)
	if _file == null:
		push_warning("PlaytestTelemetry: failed opening %s" % _session_file_path)
		_active = false
		return false

	_active = true
	record_event("session_started", {
		"session_start_utc": _meta["session_start_utc"],
		"source": _source,
		"engine_version": str(manifest.get("engine", "Godot 4.7.2.stable")),
		"renderer": str(manifest.get("renderer", "GL_COMPATIBILITY")),
		"ai_strategy": str(clean_meta.get("ai_strategy", "")),
		"encounter_rule": str(clean_meta.get("encounter_rule", "")),
		"objective_type": str(clean_meta.get("objective_type", "")),
		"tutorial_mode": bool(clean_meta.get("tutorial_mode", false)),
	}, 0)
	return true


func update_meta(patch: Dictionary) -> void:
	var clean_patch := sanitize_dict(patch)
	for k in clean_patch.keys():
		_meta[k] = clean_patch[k]


func record_event(event_type: String, payload: Dictionary = {}, turn_index_override: int = -1) -> Dictionary:
	if not _active or _file == null:
		return {}
	if not (event_type in EVENT_TYPES):
		push_warning("PlaytestTelemetry: unknown event_type rejected: %s" % event_type)
		return {}

	_event_seq += 1
	var t_idx := turn_index_override if turn_index_override >= 0 else _turn_index
	if event_type == "encounter_started":
		_encounter_open = true
		_terminal_emitted = false
	elif event_type in TERMINAL_EVENTS:
		_terminal_emitted = true
		_encounter_open = false

	var clean_payload := sanitize_dict(payload)
	var ev := {
		"schema_version": SCHEMA_VERSION,
		"session_id": _session_id,
		"source": _source,
		"event_seq": _event_seq,
		"event_type": event_type,
		"timestamp_utc": _utc_iso_now(),
		"elapsed_ms": maxi(0, Time.get_ticks_msec() - _start_ticks_ms),
		"game_version": str(_meta.get("game_version", "unknown")),
		"build_sha": str(_meta.get("build_sha", "unknown")),
		"platform": str(_meta.get("platform", OS.get_name())),
		"resolution": str(_meta.get("resolution", "unknown")),
		"difficulty": str(_meta.get("difficulty", "")),
		"class": str(_meta.get("class", "NORMAL")),
		"preset": str(_meta.get("preset", "")),
		"encounter_id": str(_meta.get("encounter_id", "")),
		"seed": _meta.get("seed", null),
		"turn_index": t_idx,
		"payload": clean_payload,
	}

	var line := JSON.stringify(ev)
	_file.store_line(line)
	_file.flush()

	_recent_public_events.append(ev)
	while _recent_public_events.size() > MAX_PUBLIC_RING:
		_recent_public_events.pop_front()
	return ev


func end_session(reason: String = "completed") -> void:
	if not _active:
		return
	if _encounter_open and not _terminal_emitted:
		record_session_abandoned(reason, {"session_end_utc": _utc_iso_now()})
	if _file != null:
		_file.flush()
		_file.close()
		_file = null
	_active = false


# --- Dedicated typed helpers for all 20 event types ---

func record_encounter_started(payload: Dictionary = {}) -> Dictionary:
	return record_event("encounter_started", payload, 0)

func record_turn_started(turn_idx: int, payload: Dictionary = {}) -> Dictionary:
	_turn_index = maxi(0, turn_idx)
	return record_event("turn_started", payload, _turn_index)

func record_decision_snapshot(legal_count: int, hand_size: int, playable_cards: Array, unplayable_cards: Array, extra: Dictionary = {}) -> Dictionary:
	var p := extra.duplicate(true)
	p["legal_actions_count"] = legal_count
	p["hand_size"] = hand_size
	p["playable_cards"] = playable_cards
	p["unplayable_cards"] = unplayable_cards
	return record_event("decision_snapshot", p)

func record_card_selected(card_id: String, rank: String, suit: String, is_playable: bool, extra: Dictionary = {}) -> Dictionary:
	var p := extra.duplicate(true)
	p["card_id"] = card_id
	p["rank"] = rank
	p["suit"] = suit
	p["is_playable"] = is_playable
	return record_event("card_selected", p)

func record_card_played(cards: Array, score_gained: int, extra: Dictionary = {}) -> Dictionary:
	var p := extra.duplicate(true)
	p["cards"] = cards
	p["cards_played"] = cards.size()
	p["score_gained"] = score_gained
	return record_event("card_played", p)

func record_card_drawn(count: int, draw_kind: String, extra: Dictionary = {}) -> Dictionary:
	var p := extra.duplicate(true)
	p["count"] = count
	p["draw_kind"] = draw_kind
	return record_event("card_drawn", p)

func record_combo_staged(rank: String, staged_count: int, card_ids: Array = [], extra: Dictionary = {}) -> Dictionary:
	var p := extra.duplicate(true)
	p["rank"] = rank
	p["staged_count"] = staged_count
	p["card_ids"] = card_ids
	return record_event("combo_staged", p)

func record_combo_cancelled(rank: String, staged_count: int, stage_duration_ms: int, reason: String = "manual") -> Dictionary:
	return record_event("combo_cancelled", {
		"rank": rank,
		"staged_count": staged_count,
		"stage_duration_ms": maxi(0, stage_duration_ms),
		"reason": reason,
	})

func record_combo_resolved(rank: String, cards_played: int, base_score: int, final_score: int, bonus_effects: Array = [], stage_duration_ms: int = 0) -> Dictionary:
	return record_event("combo_resolved", {
		"rank": rank,
		"cards_played": cards_played,
		"base_score": base_score,
		"final_score": final_score,
		"bonus_effects": bonus_effects,
		"stage_duration_ms": maxi(0, stage_duration_ms),
	})

func record_ability_used(ability_id: String, ability_kind: String, extra: Dictionary = {}) -> Dictionary:
	var p := extra.duplicate(true)
	p["ability_id"] = ability_id
	p["ability_kind"] = ability_kind
	return record_event("ability_used", p)

func record_ai_action(action_category: String, think_ms: float, is_combo: bool, is_counter: bool, strategy: String, extra: Dictionary = {}) -> Dictionary:
	var p := extra.duplicate(true)
	p["action_category"] = action_category
	p["think_ms"] = snappedf(maxf(0.0, think_ms), 0.01)
	p["is_combo"] = is_combo
	p["is_counter"] = is_counter
	p["ai_strategy"] = strategy
	p["invalid_ai_action"] = bool(p.get("invalid_ai_action", false))
	return record_event("ai_action", p)

func record_damage_received(amount: int, remaining_hp: int, source_reason: String = "") -> Dictionary:
	return record_event("damage_received", {
		"amount": amount,
		"remaining_hp": remaining_hp,
		"reason": source_reason,
	})

func record_damage_dealt(amount: int, target_remaining_hp: int, source_reason: String = "") -> Dictionary:
	return record_event("damage_dealt", {
		"amount": amount,
		"target_remaining_hp": target_remaining_hp,
		"reason": source_reason,
	})

func record_resource_changed(resource_name: String, delta: int, new_value: int, reason: String = "") -> Dictionary:
	return record_event("resource_changed", {
		"resource": resource_name,
		"delta": delta,
		"new_value": new_value,
		"reason": reason,
	})

func record_invalid_action(action_type: String, reason: String, extra: Dictionary = {}) -> Dictionary:
	var p := extra.duplicate(true)
	p["action_type"] = action_type
	p["reason"] = reason
	_last_error_messages.append("%s: %s" % [action_type, _redact_string(reason)])
	while _last_error_messages.size() > 10:
		_last_error_messages.pop_front()
	return record_event("invalid_action", p)

func record_encounter_won(player_score: int, ai_score: int, remaining_hp: int, total_turns: int, extra: Dictionary = {}) -> Dictionary:
	var p := extra.duplicate(true)
	p["player_score"] = player_score
	p["ai_score"] = ai_score
	p["remaining_hp"] = remaining_hp
	p["total_turns"] = total_turns
	p["session_end_utc"] = _utc_iso_now()
	return record_event("encounter_won", p)

func record_encounter_lost(player_score: int, ai_score: int, remaining_hp: int, total_turns: int, extra: Dictionary = {}) -> Dictionary:
	var p := extra.duplicate(true)
	p["player_score"] = player_score
	p["ai_score"] = ai_score
	p["remaining_hp"] = remaining_hp
	p["total_turns"] = total_turns
	p["session_end_utc"] = _utc_iso_now()
	return record_event("encounter_lost", p)

func record_session_abandoned(reason: String = "quit", extra: Dictionary = {}) -> Dictionary:
	var p := extra.duplicate(true)
	p["reason"] = reason
	p["session_end_utc"] = _utc_iso_now()
	return record_event("session_abandoned", p)

func record_feedback_submitted(feedback_data: Dictionary) -> Dictionary:
	var clean_fb := sanitize_dict(feedback_data)
	return record_event("feedback_submitted", clean_fb)


# --- Local Offline Bug & Frustration Reporting ---

func write_bug_report(explanation: String, error_messages: Array = [], screenshot_path: String = "", extra: Dictionary = {}) -> String:
	var base_dir := get_sessions_dir().path_join("bug_reports")
	DirAccess.make_dir_recursive_absolute(base_dir)
	var stamp := _utc_iso_now().replace(":", "-").replace("T", "_").replace("Z", "")
	var aid := _session_id if _session_id != "" else generate_anonymous_id()
	var path := base_dir.path_join("bug_%s_%s.json" % [stamp, aid])

	var merged_errors: Array[String] = []
	for e in _last_error_messages:
		merged_errors.append(_redact_string(str(e)))
	for e2 in error_messages:
		merged_errors.append(_redact_string(str(e2)))

	var report := sanitize_dict({
		"schema_version": SCHEMA_VERSION,
		"timestamp_utc": _utc_iso_now(),
		"session_id": aid,
		"source": _source,
		"build_sha": str(_meta.get("build_sha", BuildIdentity.get_short_commit())),
		"game_version": str(_meta.get("game_version", BuildIdentity.get_manifest().get("game_version", "unknown"))),
		"encounter_id": str(_meta.get("encounter_id", extra.get("encounter_id", ""))),
		"turn_index": int(extra.get("turn_index", _turn_index)),
		"class": str(_meta.get("class", extra.get("class", "NORMAL"))),
		"preset": str(_meta.get("preset", extra.get("preset", ""))),
		"difficulty": str(_meta.get("difficulty", extra.get("difficulty", ""))),
		"explanation": _redact_string(explanation),
		"error_messages": merged_errors,
		"screenshot_path": _redact_string(screenshot_path),
		"recent_public_events": _recent_public_events.duplicate(true),
	})

	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		push_warning("PlaytestTelemetry: failed writing bug report %s" % path)
		return ""
	f.store_string(JSON.stringify(report, "\t"))
	f.flush()
	f.close()
	return path


# --- Resilient JSONL Recovery Loader ---

static func load_session_jsonl(path: String) -> Dictionary:
	var events: Array[Dictionary] = []
	var corrupted_lines: int = 0
	var has_terminal: bool = false
	var session_id := ""
	var sources_seen: Dictionary = {}
	var invalid_source_events: int = 0
	var empty_seen: Array[String] = []

	if not FileAccess.file_exists(path):
		return {
			"ok": false,
			"exists": false,
			"events": events,
			"corrupted_lines": 0,
			"interrupted": false,
			"session_id": "",
			"source": "unknown",
			"source_valid": false,
			"source_conflict": false,
			"sources_seen": empty_seen,
			"invalid_source_events": 0,
		}

	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {
			"ok": false,
			"exists": true,
			"events": events,
			"corrupted_lines": 0,
			"interrupted": false,
			"session_id": "",
			"source": "unknown",
			"source_valid": false,
			"source_conflict": false,
			"sources_seen": empty_seen,
			"invalid_source_events": 0,
		}

	while not f.eof_reached():
		var raw_line := f.get_line().strip_edges()
		if raw_line.is_empty():
			continue
		var parsed: Variant = JSON.parse_string(raw_line)
		if not (parsed is Dictionary):
			corrupted_lines += 1
			continue
		var ev := parsed as Dictionary
		if not ev.has("event_type") or not ev.has("event_seq"):
			corrupted_lines += 1
			continue
		events.append(ev)
		if session_id == "":
			session_id = str(ev.get("session_id", ""))
		var ev_src := normalize_source(ev.get("source", null))
		if ev_src == "unknown":
			invalid_source_events += 1
		sources_seen[ev_src] = true
		if str(ev.get("event_type", "")) in TERMINAL_EVENTS:
			has_terminal = true
	f.close()

	var seen_list: Array[String] = []
	for k in sources_seen.keys():
		seen_list.append(str(k))
	seen_list.sort()

	var final_source := "unknown"
	var source_valid := false
	var source_conflict := false
	if events.is_empty():
		final_source = "unknown"
		source_valid = false
		source_conflict = false
	elif seen_list.size() > 1:
		final_source = "conflict"
		source_valid = false
		source_conflict = true
	else:
		var only_src := seen_list[0]
		final_source = only_src
		source_conflict = false
		source_valid = (only_src in VALID_SOURCES)

	return {
		"ok": true,
		"exists": true,
		"events": events,
		"corrupted_lines": corrupted_lines,
		"interrupted": (not events.is_empty() and not has_terminal),
		"session_id": session_id,
		"source": final_source,
		"source_valid": source_valid,
		"source_conflict": source_conflict,
		"sources_seen": seen_list,
		"invalid_source_events": invalid_source_events,
	}
