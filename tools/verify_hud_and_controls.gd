extends SceneTree

const Catalog := preload("res://scripts/lialo_catalog.gd")
const KeyRemapModalScript := preload("res://scripts/ui/key_remap_modal.gd")
const BattleTableScript := preload("res://scripts/battle_table_3d.gd")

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
		push_error("TIMEOUT: verify_hud_and_controls exceeded 60s")
		quit(124)
	)
	call_deferred("_run")


func _backup_file(path: String) -> Dictionary:
	var exists := FileAccess.file_exists(path)
	var data := PackedByteArray()
	if exists:
		data = FileAccess.get_file_as_bytes(path)
	return {"path": path, "exists": exists, "data": data}


func _restore_file(bak: Dictionary) -> void:
	var path := String(bak.get("path", ""))
	if path == "":
		return
	var exists := bool(bak.get("exists", false))
	if exists:
		var f := FileAccess.open(path, FileAccess.WRITE)
		if f != null:
			f.store_buffer(bak.get("data", PackedByteArray()))
			f.close()
	else:
		var abs_path := ProjectSettings.globalize_path(path)
		if FileAccess.file_exists(abs_path):
			DirAccess.remove_absolute(abs_path)


func _run() -> void:
	print("=== VERIFY DAY 3 HUD, ONBOARDING & CONTROLS ===")
	var bak_opts := _backup_file(Catalog.OPTIONS_PATH)
	var bak_opts_bak := _backup_file(Catalog.OPTIONS_BACKUP_PATH)

	# 1. InputMap lialo_stage action (KEY_E + JOY_BUTTON_Y)
	_check(InputMap.has_action("lialo_stage"), "InputMap contains lialo_stage")
	var has_key_e := false
	var has_joy_y := false
	for ev in InputMap.action_get_events("lialo_stage"):
		if ev is InputEventKey and ev.keycode == KEY_E:
			has_key_e = true
		elif ev is InputEventJoypadButton and ev.button_index == JOY_BUTTON_Y:
			has_joy_y = true
	_check(has_key_e, "lialo_stage defaults to KEY_E")
	_check(has_joy_y, "lialo_stage preserves JOY_BUTTON_Y")

	# 2. Catalog remappable actions & turn timer normalization
	_check(Catalog.REMAPPABLE_ACTIONS.size() == 10, "Catalog.REMAPPABLE_ACTIONS has 10 actions")
	_check("lialo_stage" in Catalog.REMAPPABLE_ACTIONS, "Catalog.REMAPPABLE_ACTIONS includes lialo_stage")
	_check(Catalog.normalize_turn_timer(0) == 0, "normalize_turn_timer(0) == 0 (No Limit)")
	_check(Catalog.normalize_turn_timer(-10) == 0, "normalize_turn_timer(-10) == 0")
	_check(Catalog.normalize_turn_timer(35) == 35, "normalize_turn_timer(35) == 35")
	_check(Catalog.normalize_turn_timer(99) == 60, "normalize_turn_timer(99) clamped to 60")

	# 3. Options persistence & keybinding override preserving joypad
	var test_opts := Catalog.get_default_options()
	test_opts["turn_timer_sec"] = 0
	test_opts["veteran_unlock_all"] = true
	test_opts["keybindings"] = {"lialo_stage": KEY_Q}
	Catalog.save_options(test_opts)
	var loaded_opts := Catalog.load_options()
	_check(int(loaded_opts.get("turn_timer_sec", -1)) == 0, "save/load_options persists turn_timer_sec == 0")
	_check(bool(loaded_opts.get("veteran_unlock_all", false)) == true, "save/load_options persists veteran_unlock_all")
	var loaded_kb: Dictionary = loaded_opts.get("keybindings", {})
	_check(int(loaded_kb.get("lialo_stage", 0)) == KEY_Q, "save/load_options persists keybindings.lialo_stage == KEY_Q")

	Catalog.apply_keybindings(loaded_opts)
	var has_key_q := false
	var preserved_joy_y := false
	for ev in InputMap.action_get_events("lialo_stage"):
		if ev is InputEventKey and ev.keycode == KEY_Q:
			has_key_q = true
		elif ev is InputEventJoypadButton and ev.button_index == JOY_BUTTON_Y:
			preserved_joy_y = true
	_check(has_key_q, "apply_keybindings updates lialo_stage key to KEY_Q")
	_check(preserved_joy_y, "apply_keybindings preserves JOY_BUTTON_Y on lialo_stage")
	_check(Catalog.get_action_key_label("lialo_stage") == "Q", "get_action_key_label returns Q after remap")

	# Restore default keybindings before UI tests
	Catalog.apply_keybindings({"keybindings": {}})
	_check(Catalog.get_action_key_label("lialo_stage") == "E", "get_action_key_label restores E on reset")

	# 4. KeyRemapModal smoke test
	var modal := KeyRemapModalScript.new()
	root.add_child(modal)
	modal.configure("cs", {"lialo_stage": KEY_Q})
	await process_frame
	_check(modal.get_child_count() > 0, "KeyRemapModal builds UI children cleanly")
	modal.queue_free()
	await process_frame

	# 5. BattleTable3D HUD, No-Limit Timer, % Score, Overlay Mutex & Non-Overlap
	var bt := BattleTableScript.new()
	root.add_child(bt)
	await process_frame
	await process_frame

	bt.call("apply_options", {"language": "en", "turn_timer_sec": 0, "veteran_unlock_all": false})
	_check(is_zero_approx(float(bt.get("opts_turn_timer_sec"))), "BattleTable3D sets opts_turn_timer_sec == 0.0")
	bt.call("_step_player_turn_timer", 0.1, 1.0)
	var timer_pill: Control = bt.get("turn_timer_pill")
	_check(timer_pill != null and not timer_pill.visible, "No-Limit mode keeps turn_timer_pill hidden")

	bt.set("target_score", 100)
	bt.call("_award_player_score_immediately", 20, "Test", Color.WHITE)
	var score_lbl: Label = bt.get("player_score_lbl")
	var score_txt := score_lbl.text if score_lbl != null else ""
	_check(score_txt.contains("(") and score_txt.contains("%)"), "player_score_lbl displays normalized percentage: " + score_txt)

	bt.set("tutorial_mode", false)
	bt.set("active_boss_mod", "SCROLL_TAX")
	bt.call("_sync_hud_overlay_mutex")
	var boss_pill: Control = bt.get("_boss_intent_pill")
	_check(boss_pill != null and boss_pill.visible, "_boss_intent_pill visible when boss_mod active and no overlay")

	bt.call("_present_unlock_tip", {"id": "test_tip", "title_en": "Test Title", "title_cs": "Test", "body_en": "Test Body", "body_cs": "Test"})
	await process_frame
	var tip_panel: Control = bt.get("unlock_tip_panel")
	_check(tip_panel != null and tip_panel.visible, "unlock_tip_panel visible after _present_unlock_tip")
	_check(String(bt.get("_active_overlay_id")) == "unlock_tip", "_active_overlay_id == unlock_tip")
	_check(boss_pill != null and not boss_pill.visible, "mutex hides _boss_intent_pill while unlock_tip_panel is visible")
	if tip_panel != null and boss_pill != null:
		_check(not tip_panel.get_global_rect().intersects(boss_pill.get_global_rect()), "unlock_tip_panel rect does not intersect _boss_intent_pill rect")

	bt.call("_dismiss_unlock_tip")
	_check(tip_panel != null and not tip_panel.visible, "unlock_tip_panel hidden after _dismiss_unlock_tip")
	_check(boss_pill != null and boss_pill.visible, "mutex restores _boss_intent_pill after unlock_tip dismissal")

	bt.queue_free()
	await process_frame
	await process_frame

	# Cleanup options & keybindings
	_restore_file(bak_opts)
	_restore_file(bak_opts_bak)
	Catalog.apply_keybindings(Catalog.load_options())

	print("=== SUMMARY: %d PASSED, %d FAILED ===" % [_passed, _fails.size()])
	if not _fails.is_empty():
		for f_msg in _fails:
			print("  FAILED: ", f_msg)
	quit(0 if _fails.is_empty() else 1)
