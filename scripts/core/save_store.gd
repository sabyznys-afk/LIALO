class_name SaveStore
extends RefCounted
## Atomic file persistence & verified backup recovery for ConfigFile and JSON saves.
## Prevents truncated/corrupt files on mid-write crashes and preserves valid backups.


static func resolve_path(path: String) -> String:
	var test_dir := OS.get_environment("LIALO_TEST_PROFILE_DIR").strip_edges()
	if test_dir != "" and path.begins_with("user://"):
		var rel := path.substr("user://".length())
		var abs_dir := test_dir.replace("\\", "/")
		if not abs_dir.ends_with("/"):
			abs_dir += "/"
		if not DirAccess.dir_exists_absolute(abs_dir):
			DirAccess.make_dir_recursive_absolute(abs_dir)
		return abs_dir + rel
	return path


static func file_exists(path: String) -> bool:
	return FileAccess.file_exists(resolve_path(path))


static func remove_file(path: String) -> void:
	_remove_if_exists(path)


static func copy_file(src_path: String, dst_path: String) -> int:
	var abs_src := ProjectSettings.globalize_path(resolve_path(src_path))
	var abs_dst := ProjectSettings.globalize_path(resolve_path(dst_path))
	var parent_dir := abs_dst.get_base_dir()
	if not parent_dir.is_empty() and not DirAccess.dir_exists_absolute(parent_dir):
		DirAccess.make_dir_recursive_absolute(parent_dir)
	return DirAccess.copy_absolute(abs_src, abs_dst)


static func save_config_atomic(path: String, cfg: ConfigFile, backup_path: String = "") -> int:
	var rp := resolve_path(path)
	var rbak := resolve_path(backup_path) if backup_path != "" else ""
	var tmp_path := rp + ".tmp"
	var err := cfg.save(tmp_path)
	if err != OK:
		push_error("SaveStore: failed writing temp config %s (err=%d)" % [tmp_path, err])
		return err

	# Verify serialized output parses back cleanly before replacing live data
	var verify_cfg := ConfigFile.new()
	var verr := verify_cfg.load(tmp_path)
	if verr != OK:
		push_error("SaveStore: verification read failed for %s (err=%d)" % [tmp_path, verr])
		_remove_if_exists(tmp_path)
		return verr

	if rbak != "" and FileAccess.file_exists(rp):
		var cur_cfg := ConfigFile.new()
		if cur_cfg.load(rp) == OK:
			DirAccess.copy_absolute(ProjectSettings.globalize_path(rp), ProjectSettings.globalize_path(rbak))

	return _atomic_replace(tmp_path, rp)


static func load_config_safe(path: String, backup_path: String = "", required_section: String = "") -> ConfigFile:
	var rp := resolve_path(path)
	var rbak := resolve_path(backup_path) if backup_path != "" else ""
	var cfg := ConfigFile.new()
	var err := cfg.load(rp)
	var valid := (err == OK) and (required_section == "" or cfg.has_section(required_section))
	if valid:
		return cfg

	if rbak != "" and FileAccess.file_exists(rbak):
		var bcfg := ConfigFile.new()
		if bcfg.load(rbak) == OK and (required_section == "" or bcfg.has_section(required_section)):
			push_warning("Primary save failed to load; recovered cleanly from backup: " + rbak)
			return bcfg

	return ConfigFile.new()


static func save_json_atomic(path: String, data: Variant, backup_path: String = "") -> bool:
	var rp := resolve_path(path)
	var rbak := resolve_path(backup_path) if backup_path != "" else ""
	var payload := JSON.stringify(data, "\t")
	var parsed_check: Variant = JSON.parse_string(payload)
	if parsed_check == null:
		push_error("SaveStore: refusing to write unparseable JSON payload for %s" % rp)
		return false

	var tmp_path := rp + ".tmp"
	var f := FileAccess.open(tmp_path, FileAccess.WRITE)
	if f == null:
		push_error("SaveStore: failed opening temp JSON %s" % tmp_path)
		return false
	f.store_string(payload)
	f.flush()
	f.close()

	var verify_txt := FileAccess.get_file_as_string(tmp_path)
	if verify_txt.strip_edges().is_empty() or JSON.parse_string(verify_txt) == null:
		push_error("SaveStore: JSON verification failed for %s" % tmp_path)
		_remove_if_exists(tmp_path)
		return false

	if rbak != "" and FileAccess.file_exists(rp):
		var cur_txt := FileAccess.get_file_as_string(rp)
		if not cur_txt.strip_edges().is_empty() and JSON.parse_string(cur_txt) != null:
			DirAccess.copy_absolute(ProjectSettings.globalize_path(rp), ProjectSettings.globalize_path(rbak))

	return _atomic_replace(tmp_path, rp) == OK


static func load_json_safe(path: String, backup_path: String = "") -> Variant:
	var rp := resolve_path(path)
	var rbak := resolve_path(backup_path) if backup_path != "" else ""
	if FileAccess.file_exists(rp):
		var txt := FileAccess.get_file_as_string(rp)
		if not txt.strip_edges().is_empty():
			var parsed: Variant = JSON.parse_string(txt)
			if parsed != null:
				return parsed

	if rbak != "" and FileAccess.file_exists(rbak):
		var btxt := FileAccess.get_file_as_string(rbak)
		if not btxt.strip_edges().is_empty():
			var bparsed: Variant = JSON.parse_string(btxt)
			if bparsed != null:
				push_warning("Primary JSON save failed to load; recovered cleanly from backup: " + rbak)
				return bparsed

	return null


static func _atomic_replace(tmp_path: String, dest_path: String) -> int:
	var abs_tmp := ProjectSettings.globalize_path(resolve_path(tmp_path))
	var abs_dest := ProjectSettings.globalize_path(resolve_path(dest_path))
	var rerr := DirAccess.rename_absolute(abs_tmp, abs_dest)
	if rerr != OK and FileAccess.file_exists(resolve_path(dest_path)):
		DirAccess.remove_absolute(abs_dest)
		rerr = DirAccess.rename_absolute(abs_tmp, abs_dest)
	if rerr != OK:
		push_error("SaveStore: atomic rename failed %s -> %s (err=%d)" % [tmp_path, dest_path, rerr])
		_remove_if_exists(tmp_path)
	return rerr


static func _remove_if_exists(path: String) -> void:
	var rp := resolve_path(path)
	if FileAccess.file_exists(rp):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(rp))


static func migrate_legacy_user_dir(legacy_app_name: String = "LIALO — Fujara Studios") -> Dictionary:
	var cur_dir := OS.get_user_data_dir()
	var legacy_dir := cur_dir.get_base_dir().path_join(legacy_app_name)
	return migrate_legacy_dir_between(legacy_dir, cur_dir)


static func migrate_legacy_dir_between(src_dir: String, dst_dir: String) -> Dictionary:
	if src_dir.is_empty() or dst_dir.is_empty() or src_dir == dst_dir:
		return {"migrated": false, "copied": [], "reason": "skipped"}
	var marker := dst_dir.path_join(".migrated_from_fujara")
	if FileAccess.file_exists(marker) or not DirAccess.dir_exists_absolute(src_dir):
		return {"migrated": false, "copied": [], "reason": "skipped"}

	DirAccess.make_dir_recursive_absolute(dst_dir)
	var target_prof := dst_dir.path_join("lialo_profile.cfg")
	var target_opts := dst_dir.path_join("lialo_options.cfg")
	if FileAccess.file_exists(target_prof) or FileAccess.file_exists(target_opts):
		var mf := FileAccess.open(marker, FileAccess.WRITE)
		if mf != null:
			mf.store_string("target_has_saves\n")
			mf.close()
		return {"migrated": false, "copied": [], "reason": "target_has_saves"}

	var da := DirAccess.open(src_dir)
	if da == null:
		return {"migrated": false, "copied": [], "reason": "open_failed"}

	var copied: Array[String] = []
	da.list_dir_begin()
	var fname := da.get_next()
	while fname != "":
		if not da.current_is_dir() and not fname.ends_with(".tmp"):
			if fname.ends_with(".cfg") or fname.ends_with(".json") or fname.ends_with(".bak"):
				var src_p := src_dir.path_join(fname)
				var dst_p := dst_dir.path_join(fname)
				if DirAccess.copy_absolute(src_p, dst_p) == OK:
					copied.append(fname)
		fname = da.get_next()
	da.list_dir_end()

	var mk := FileAccess.open(marker, FileAccess.WRITE)
	if mk != null:
		mk.store_string("copied=%s\n" % [", ".join(copied)])
		mk.close()
	return {"migrated": copied.size() > 0, "copied": copied, "reason": "ok"}


static func append_run_telemetry(entry: Dictionary, path: String = "user://telemetry_runs.json", max_entries: int = 100) -> bool:
	var existing_v: Variant = load_json_safe(path, path + ".bak")
	var arr: Array = []
	if existing_v is Array:
		arr = (existing_v as Array).duplicate(true)
	var clean_entry := entry.duplicate(true)
	if not clean_entry.has("ts"):
		clean_entry["ts"] = Time.get_datetime_string_from_system(false, true)
	arr.append(clean_entry)
	while arr.size() > max_entries:
		arr.pop_front()
	return save_json_atomic(path, arr, path + ".bak")
