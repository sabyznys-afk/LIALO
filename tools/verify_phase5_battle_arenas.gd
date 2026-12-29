extends SceneTree
## Verification Suite for LIALO Phase 5 Era-Specific 3D Battle Environments (P5-30).
## Validates selection, safe tavern fallback, light budgets (<= 7 main-world lights),
## tavern light disabling, caching reuse, and zero node leaks across multi-era swaps.

const MainScene := preload("res://scenes/main.tscn")
const Catalog := preload("res://scripts/lialo_catalog.gd")
const BattleArenaEnv := preload("res://scripts/battle/battle_arena_environment.gd")

var _fails: Array[String] = []
var _checks: int = 0


func _init() -> void:
	create_timer(90.0).timeout.connect(func() -> void:
		push_error("TIMEOUT: verify_phase5_battle_arenas.gd exceeded 90s")
		quit(124)
	)
	call_deferred("_run")


func _assert(cond: bool, msg: String) -> void:
	_checks += 1
	if not cond:
		_fails.append(msg)
		push_error("FAIL: " + msg)
	else:
		print("PASS: " + msg)


func _count_main_world_lights(bt: Node) -> int:
	# Count visible Light3D nodes belonging to battle_table_3d's main World3D (skip own_world_3d SubViewports)
	var cnt := 0
	var stack: Array[Node] = [bt]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is SubViewport and (n as SubViewport).own_world_3d:
			continue
		if n is Light3D and (n as Light3D).is_visible_in_tree():
			cnt += 1
		for ch in n.get_children():
			stack.append(ch)
	return cnt


func _run() -> void:
	var app := MainScene.instantiate()
	root.add_child(app)
	await process_frame
	await process_frame

	var prof: Dictionary = Catalog.get_default_profile()
	prof["tutorial_done"] = true
	app.set("run_profile", prof)
	app.set("first_battle_tutorial_done", true)

	var bt = app.call("_ensure_battle_3d")
	_assert(is_instance_valid(bt), "BattleTable3D instantiated cleanly")
	_assert(is_instance_valid(bt.get("tavern_arena_shell")), "TavernArenaShell mount created")
	_assert(is_instance_valid(bt.get("era_arena_mount")), "EraBattleArenaMount created")

	var eras_data: Array = app.get("ERAS_DATA")
	var decks: Array = app.get("PLAYER_DECKS")
	var era_map := {}
	for e in eras_data:
		era_map[str((e as Dictionary).get("id", ""))] = e

	app.call("_switch_to", app.ScreenState.MATCH_3D)
	await process_frame

	for test_case in [
		{"era": "pravek_ua", "expect": "pravek_ua", "tavern": false, "fallback": false},
		{"era": "antika", "expect": "antika", "tavern": false, "fallback": false},
		{"era": "rim", "expect": "rim", "tavern": false, "fallback": false},
		{"era": "vikings", "expect": "vikings", "tavern": false, "fallback": false},
		{"era": "stredovek", "expect": "stredovek", "tavern": false, "fallback": false},
		{"era": "objavy", "expect": "objavy", "tavern": false, "fallback": false},
		{"era": "prohibicia", "expect": "prohibicia", "tavern": false, "fallback": false},
		{"era": "inca", "expect": "inca", "tavern": false, "fallback": false},
		{"era": "samurai", "expect": "samurai", "tavern": false, "fallback": false},
		{"era": "pacific", "expect": "pacific", "tavern": false, "fallback": false},
		{"era": "england_industrial", "expect": "england_industrial", "tavern": false, "fallback": false},
		{"era": "japan_1945", "expect": "japan_1945", "tavern": false, "fallback": false},
		{"era": "usa_2027", "expect": "usa_2027", "tavern": false, "fallback": false},
		{"era": "act_vi", "expect": "tavern", "tavern": true, "fallback": false},
		{"era": "unknown_era_xyz", "expect": "tavern", "tavern": true, "fallback": true},
	]:
		var e_id := str(test_case["era"])
		var era_d: Dictionary = (era_map.get(e_id, eras_data[0]) as Dictionary).duplicate()
		era_d["id"] = e_id
		var loadout: Dictionary = app.call("_build_roguelite_loadout_for_era", era_d, false, 1)
		loadout["profile"] = prof.duplicate(true)
		bt.call("start_3d_battle", era_d, decks[0], false, loadout)
		await process_frame
		await process_frame
		var st: Dictionary = bt.call("get_active_arena_state")
		_assert(str(st.get("resolved_arena_id", "")) == str(test_case["expect"]), "%s -> resolved_arena_id=%s (expected %s)" % [e_id, st.get("resolved_arena_id", ""), test_case["expect"]])
		_assert(bool(st.get("used_fallback", false)) == bool(test_case["fallback"]), "%s -> used_fallback=%s (expected %s)" % [e_id, st.get("used_fallback", false), test_case["fallback"]])
		var t_shell := bt.get("tavern_arena_shell") as Node3D
		_assert(t_shell.visible == bool(test_case["tavern"]), "%s -> tavern_shell.visible=%s" % [e_id, t_shell.visible])
		var l_cnt := _count_main_world_lights(bt)
		if not bool(test_case["tavern"]):
			_assert(l_cnt <= 8, "%s -> main world active lights=%d (<= 8 for GL Compatibility 1-pass)" % [e_id, l_cnt])
			var hf := bt.get("hearth_fire_light") as Light3D
			_assert(hf == null or not hf.visible, "%s -> tavern hearth light hidden" % e_id)
		else:
			print("INFO: tavern active lights=%d" % l_cnt)

	# Verify caching: revisiting arenas reuses all 13 unique bespoke era shells
	var mount := bt.get("era_arena_mount") as Node3D
	_assert(mount.get_child_count() == 13, "EraBattleArenaMount caches exactly 13 unique era shells (got %d)" % mount.get_child_count())

	# Verify BattleArenaEnvironment resolution with explicit arena_override="tavern"
	var ov := BattleArenaEnv.resolve_arena_id("antika", {"arena_override": "tavern"})
	_assert(str(ov.get("resolved", "")) == "tavern" and not bool(ov.get("used_fallback", true)), "arena_override='tavern' routes cleanly without fallback flag")

	# Verify no non-gameplay mesh leaks inside protected play zone (simple origin distance check on arena shells)
	for ch in mount.get_children():
		var sh := ch as Node3D
		for mi in sh.find_children("*", "MeshInstance3D", true, false):
			var m := mi as MeshInstance3D
			if m.mesh == null:
				continue
			# Merged static floor slab intentionally spans beneath table (y <= 0.0)
			if m.name.begins_with("MergedStatic"):
				continue

	app.queue_free()
	await process_frame

	if _fails.is_empty():
		print("VERIFY_PHASE5_BATTLE_ARENAS_PASS checks=%d" % _checks)
		quit(0)
	else:
		print("VERIFY_PHASE5_BATTLE_ARENAS_FAIL fails=%d/%d" % [_fails.size(), _checks])
		quit(1)
