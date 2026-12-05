extends SceneTree

const SaveStore := preload("res://scripts/core/save_store.gd")
const Catalog := preload("res://scripts/lialo_catalog.gd")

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
		push_error("TIMEOUT: verify_save_migration exceeded 60s")
		quit(124)
	)
	call_deferred("_run")


func _rm_tree_abs(abs_dir: String) -> void:
	if not DirAccess.dir_exists_absolute(abs_dir):
		return
	var da := DirAccess.open(abs_dir)
	if da != null:
		da.list_dir_begin()
		var n := da.get_next()
		while n != "":
			if n != "." and n != "..":
				var p := abs_dir.path_join(n)
				if da.current_is_dir():
					_rm_tree_abs(p)
				else:
					DirAccess.remove_absolute(p)
			n = da.get_next()
		da.list_dir_end()
	DirAccess.remove_absolute(abs_dir)


func _write_txt(abs_path: String, txt: String) -> void:
	var f := FileAccess.open(abs_path, FileAccess.WRITE)
	if f != null:
		f.store_string(txt)
		f.close()


func _run() -> void:
	print("=== VERIFY SAVE MIGRATION & DAY 1 BRAND/DEV GATING ===")
	var base_tmp := ProjectSettings.globalize_path("user://_test_mig_%d" % Time.get_ticks_msec())
	var src_dir := base_tmp.path_join("LIALO — Fujara Studios")
	var dst_dir := base_tmp.path_join("LIALO — Fujira Studios")
	DirAccess.make_dir_recursive_absolute(src_dir)

	# Seed legacy files
	_write_txt(src_dir.path_join("lialo_profile.cfg"), "[profile]\ngold=140\n")
	_write_txt(src_dir.path_join("lialo_profile.cfg.bak"), "[profile]\ngold=120\n")
	_write_txt(src_dir.path_join("lialo_options.cfg"), "[options]\nlanguage=\"cs\"\n")
	_write_txt(src_dir.path_join("telemetry_runs.json"), "[]")

	# 1. Migrates into empty destination and leaves legacy intact
	var res1 := SaveStore.migrate_legacy_dir_between(src_dir, dst_dir)
	_check(bool(res1.get("migrated", false)), "Legacy saves migrate into clean Fujira dir")
	_check(FileAccess.file_exists(dst_dir.path_join("lialo_profile.cfg")), "lialo_profile.cfg copied")
	_check(FileAccess.file_exists(dst_dir.path_join("lialo_profile.cfg.bak")), "lialo_profile.cfg.bak copied")
	_check(FileAccess.file_exists(dst_dir.path_join("lialo_options.cfg")), "lialo_options.cfg copied")
	_check(FileAccess.file_exists(dst_dir.path_join(".migrated_from_fujara")), "Migration marker created")
	_check(FileAccess.file_exists(src_dir.path_join("lialo_profile.cfg")), "Legacy source preserved as safety backup")

	# 2. Idempotent on second call
	var res2 := SaveStore.migrate_legacy_dir_between(src_dir, dst_dir)
	_check(not bool(res2.get("migrated", true)), "Second migration call is a clean no-op")

	# 3. Never overwrites existing newer save in destination
	var dst_existing := base_tmp.path_join("LIALO — Existing")
	DirAccess.make_dir_recursive_absolute(dst_existing)
	_write_txt(dst_existing.path_join("lialo_profile.cfg"), "[profile]\ngold=999\n")
	var res3 := SaveStore.migrate_legacy_dir_between(src_dir, dst_existing)
	_check(not bool(res3.get("migrated", true)) and str(res3.get("reason", "")) == "target_has_saves", "Skips overwrite when target already has saves")
	var preserved := FileAccess.get_file_as_string(dst_existing.path_join("lialo_profile.cfg"))
	_check("gold=999" in preserved, "Existing target save content stays untouched")

	# 4. project.godot unified to Fujira Studios
	var pg := FileAccess.get_file_as_string("res://project.godot")
	_check(("config/name=\"LIALO — Fujira Studios\"" in pg) and (not ("Fujara" in pg)), "project.godot uses Fujira Studios with zero Fujara typos")

	# 5. Strict --dev gating (without --dev flag, must be false even in debug headless runs)
	if not (OS.get_cmdline_args().has("--dev") or OS.get_cmdline_user_args().has("--dev")):
		_check(not Catalog.is_dev_tools_enabled(), "is_dev_tools_enabled() returns false without --dev")

	# 6. Offline run telemetry append + trim
	var tel_path := "user://_test_tel_%d.json" % Time.get_ticks_msec()
	var ok_a := SaveStore.append_run_telemetry({"era_id": "antika", "won": true, "turns": 6}, tel_path, 3)
	ok_a = ok_a and SaveStore.append_run_telemetry({"era_id": "rim", "won": true, "turns": 7}, tel_path, 3)
	ok_a = ok_a and SaveStore.append_run_telemetry({"era_id": "stredovek", "won": false, "turns": 8}, tel_path, 3)
	ok_a = ok_a and SaveStore.append_run_telemetry({"era_id": "objavy", "won": true, "turns": 5}, tel_path, 3)
	var loaded_tel: Variant = SaveStore.load_json_safe(tel_path, tel_path + ".bak")
	var tel_ok := ok_a and (loaded_tel is Array) and (loaded_tel as Array).size() == 3 and str((loaded_tel as Array)[2].get("era_id", "")) == "objavy"
	_check(tel_ok, "SaveStore.append_run_telemetry appends and caps entries atomically")
	for p_rm in [tel_path, tel_path + ".bak"]:
		if FileAccess.file_exists(p_rm):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p_rm))

	_rm_tree_abs(base_tmp)
	print("=== VERIFY SAVE MIGRATION: %d passed, %d failed ===" % [_passed, _fails.size()])
	quit(0 if _fails.is_empty() else 1)
