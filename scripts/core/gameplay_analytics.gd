class_name GameplayAnalytics
extends RefCounted
## Lightweight development-only local match analytics for LIALO.
## Strictly DISABLED by default in normal play and release builds.
## Enable explicitly via:
##   - Launch arg: --gameplay-analytics
##   - Env var:    LIALO_GAMEPLAY_ANALYTICS=1
## Optional output dir override: LIALO_ANALYTICS_DIR=<absolute path>
## Zero network calls, zero PII, zero overhead when disabled.

const CSV_HEADER := "timestamp,encounter_id,era_id,opponent_id,ai_strategy,difficulty,encounter_rule,objective_type,seed,result,duration_s,total_turns,player_turns,ai_turns,avg_legal_actions,forced_player_turns,zero_action_turns,player_cards_drawn,ai_cards_drawn,player_redraws_used,player_combos_played,ai_combos_played,avg_ai_think_ms,player_final_score,ai_final_score,target_score\n"

var _active: bool = false
var _match_start_ms: int = 0
var _data: Dictionary = {}
var _legal_samples: Array[int] = []
var _ai_think_samples: Array[float] = []


static func is_enabled() -> bool:
	if OS.get_environment("LIALO_GAMEPLAY_ANALYTICS") == "1":
		return true
	for arg in OS.get_cmdline_args():
		if arg == "--gameplay-analytics":
			return true
	for arg in OS.get_cmdline_user_args():
		if arg == "--gameplay-analytics":
			return true
	return false


static func get_output_dir() -> String:
	var override := OS.get_environment("LIALO_ANALYTICS_DIR").strip_edges()
	if not override.is_empty():
		return override
	return ProjectSettings.globalize_path("user://analytics")


func begin_match(meta: Dictionary) -> void:
	_active = is_enabled()
	if not _active:
		return
	_match_start_ms = Time.get_ticks_msec()
	_legal_samples.clear()
	_ai_think_samples.clear()
	_data = {
		"timestamp": Time.get_datetime_string_from_system(true),
		"encounter_id": str(meta.get("encounter_id", "")),
		"era_id": str(meta.get("era_id", "")),
		"opponent_id": str(meta.get("opponent_id", "")),
		"ai_strategy": str(meta.get("ai_strategy", "")),
		"difficulty": str(meta.get("difficulty", "")),
		"encounter_rule": str(meta.get("encounter_rule", "")),
		"objective_type": str(meta.get("objective_type", "")),
		"seed": int(meta.get("seed", 0)),
		"target_score": int(meta.get("target_score", 0)),
		"result": "in_progress",
		"duration_s": 0.0,
		"total_turns": 0,
		"player_turns": 0,
		"ai_turns": 0,
		"avg_legal_actions": 0.0,
		"forced_player_turns": 0,
		"zero_action_turns": 0,
		"player_cards_drawn": 0,
		"ai_cards_drawn": 0,
		"player_redraws_used": 0,
		"player_combos_played": 0,
		"ai_combos_played": 0,
		"special_cards_played": {},
		"card_effect_counts": {},
		"avg_ai_think_ms": 0.0,
		"player_final_score": 0,
		"ai_final_score": 0,
	}


func record_player_turn_start(legal_count: int) -> void:
	if not _active:
		return
	_data["player_turns"] = int(_data["player_turns"]) + 1
	_data["total_turns"] = int(_data["total_turns"]) + 1
	_legal_samples.append(legal_count)
	if legal_count <= 1:
		_data["forced_player_turns"] = int(_data["forced_player_turns"]) + 1
	if legal_count == 0:
		_data["zero_action_turns"] = int(_data["zero_action_turns"]) + 1


func record_player_play(cards: Array, is_combo: bool, effects: Array = []) -> void:
	if not _active:
		return
	if is_combo:
		_data["player_combos_played"] = int(_data["player_combos_played"]) + 1
	var spec_map: Dictionary = _data["special_cards_played"]
	for c in cards:
		if c is Dictionary:
			var pid := str(c.get("power_id", ""))
			if pid != "":
				spec_map[pid] = int(spec_map.get(pid, 0)) + 1
	var eff_map: Dictionary = _data["card_effect_counts"]
	for ef in effects:
		var k := str(ef)
		if k != "":
			eff_map[k] = int(eff_map.get(k, 0)) + 1


func record_player_draw(count: int) -> void:
	if not _active:
		return
	_data["player_cards_drawn"] = int(_data["player_cards_drawn"]) + maxi(0, count)


func record_player_redraw() -> void:
	if not _active:
		return
	_data["player_redraws_used"] = int(_data["player_redraws_used"]) + 1


func record_ai_turn(think_ms: float, _cards_played: Array, is_combo: bool, drawn_cnt: int, effects: Array = []) -> void:
	if not _active:
		return
	_data["ai_turns"] = int(_data["ai_turns"]) + 1
	_data["total_turns"] = int(_data["total_turns"]) + 1
	_ai_think_samples.append(maxf(0.0, think_ms))
	if is_combo:
		_data["ai_combos_played"] = int(_data["ai_combos_played"]) + 1
	_data["ai_cards_drawn"] = int(_data["ai_cards_drawn"]) + maxi(0, drawn_cnt)
	var eff_map: Dictionary = _data["card_effect_counts"]
	for ef in effects:
		var k := str(ef)
		if k != "":
			eff_map[k] = int(eff_map.get(k, 0)) + 1


func finish_match(result: String, player_score: int, ai_score: int) -> Dictionary:
	if not _active:
		return {}
	_active = false
	_data["result"] = result
	_data["duration_s"] = snappedf(float(Time.get_ticks_msec() - _match_start_ms) / 1000.0, 0.01)
	_data["player_final_score"] = player_score
	_data["ai_final_score"] = ai_score

	if not _legal_samples.is_empty():
		var sum_l := 0
		for v in _legal_samples:
			sum_l += v
		_data["avg_legal_actions"] = snappedf(float(sum_l) / float(_legal_samples.size()), 0.01)
	if not _ai_think_samples.is_empty():
		var sum_t := 0.0
		for t in _ai_think_samples:
			sum_t += t
		_data["avg_ai_think_ms"] = snappedf(sum_t / float(_ai_think_samples.size()), 0.01)

	var out_dir := get_output_dir()
	DirAccess.make_dir_recursive_absolute(out_dir)
	var safe_enc := str(_data["encounter_id"]).replace("/", "_").replace(" ", "_")
	if safe_enc.is_empty():
		safe_enc = "duel"
	var stamp := str(Time.get_unix_time_from_system()).replace(".", "_")
	var json_path := out_dir.path_join("match_%s_%s.json" % [stamp, safe_enc])
	var jf := FileAccess.open(json_path, FileAccess.WRITE)
	if jf != null:
		jf.store_string(JSON.stringify(_data, "\t"))
		jf.close()

	var csv_path := out_dir.path_join("matches.csv")
	var need_header := not FileAccess.file_exists(csv_path)
	var cf := FileAccess.open(csv_path, FileAccess.READ_WRITE if not need_header else FileAccess.WRITE)
	if cf != null:
		if need_header:
			cf.store_string(CSV_HEADER)
		else:
			cf.seek_end()
		var row := "%s,%s,%s,%s,%s,%s,%s,%s,%d,%s,%.2f,%d,%d,%d,%.2f,%d,%d,%d,%d,%d,%d,%d,%.2f,%d,%d,%d\n" % [
			_csv_escape(str(_data["timestamp"])),
			_csv_escape(str(_data["encounter_id"])),
			_csv_escape(str(_data["era_id"])),
			_csv_escape(str(_data["opponent_id"])),
			_csv_escape(str(_data["ai_strategy"])),
			_csv_escape(str(_data["difficulty"])),
			_csv_escape(str(_data["encounter_rule"])),
			_csv_escape(str(_data["objective_type"])),
			int(_data["seed"]),
			_csv_escape(str(_data["result"])),
			float(_data["duration_s"]),
			int(_data["total_turns"]),
			int(_data["player_turns"]),
			int(_data["ai_turns"]),
			float(_data["avg_legal_actions"]),
			int(_data["forced_player_turns"]),
			int(_data["zero_action_turns"]),
			int(_data["player_cards_drawn"]),
			int(_data["ai_cards_drawn"]),
			int(_data["player_redraws_used"]),
			int(_data["player_combos_played"]),
			int(_data["ai_combos_played"]),
			float(_data["avg_ai_think_ms"]),
			int(_data["player_final_score"]),
			int(_data["ai_final_score"]),
			int(_data["target_score"]),
		]
		cf.store_string(row)
		cf.close()
	return _data.duplicate(true)


static func _csv_escape(val: String) -> String:
	if val.contains(",") or val.contains("\"") or val.contains("\n"):
		return "\"" + val.replace("\"", "\"\"") + "\""
	return val
