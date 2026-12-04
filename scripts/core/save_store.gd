class_name SaveStore
extends RefCounted
## Atomic file persistence & verified backup recovery for ConfigFile and JSON saves.
## Prevents truncated/corrupt files on mid-write crashes and preserves valid backups.


static func save_config_atomic(path: String, cfg: ConfigFile, backup_path: String = "") -> int:
	var tmp_path := path + ".tmp"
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

	if backup_path != "" and FileAccess.file_exists(path):
		var cur_cfg := ConfigFile.new()
		if cur_cfg.load(path) == OK:
			DirAccess.copy_absolute(ProjectSettings.globalize_path(path), ProjectSettings.globalize_path(backup_path))

	return _atomic_replace(tmp_path, path)


static func load_config_safe(path: String, backup_path: String = "", required_section: String = "") -> ConfigFile:
	var cfg := ConfigFile.new()
	var err := cfg.load(path)
	var valid := (err == OK) and (required_section == "" or cfg.has_section(required_section))
	if valid:
		return cfg

	if backup_path != "" and FileAccess.file_exists(backup_path):
		var bcfg := ConfigFile.new()
		if bcfg.load(backup_path) == OK and (required_section == "" or bcfg.has_section(required_section)):
			push_warning("Primary save failed to load; recovered cleanly from backup: " + backup_path)
			return bcfg

	return ConfigFile.new()


static func save_json_atomic(path: String, data: Variant, backup_path: String = "") -> bool:
	var payload := JSON.stringify(data, "\t")
	var parsed_check: Variant = JSON.parse_string(payload)
	if parsed_check == null:
		push_error("SaveStore: refusing to write unparseable JSON payload for %s" % path)
		return false

	var tmp_path := path + ".tmp"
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

	if backup_path != "" and FileAccess.file_exists(path):
		var cur_txt := FileAccess.get_file_as_string(path)
		if not cur_txt.strip_edges().is_empty() and JSON.parse_string(cur_txt) != null:
			DirAccess.copy_absolute(ProjectSettings.globalize_path(path), ProjectSettings.globalize_path(backup_path))

	return _atomic_replace(tmp_path, path) == OK


static func load_json_safe(path: String, backup_path: String = "") -> Variant:
	if FileAccess.file_exists(path):
		var txt := FileAccess.get_file_as_string(path)
		if not txt.strip_edges().is_empty():
			var parsed: Variant = JSON.parse_string(txt)
			if parsed != null:
				return parsed

	if backup_path != "" and FileAccess.file_exists(backup_path):
		var btxt := FileAccess.get_file_as_string(backup_path)
		if not btxt.strip_edges().is_empty():
			var bparsed: Variant = JSON.parse_string(btxt)
			if bparsed != null:
				push_warning("Primary JSON save failed to load; recovered cleanly from backup: " + backup_path)
				return bparsed

	return null


static func _atomic_replace(tmp_path: String, dest_path: String) -> int:
	var abs_tmp := ProjectSettings.globalize_path(tmp_path)
	var abs_dest := ProjectSettings.globalize_path(dest_path)
	var rerr := DirAccess.rename_absolute(abs_tmp, abs_dest)
	if rerr != OK and FileAccess.file_exists(dest_path):
		DirAccess.remove_absolute(abs_dest)
		rerr = DirAccess.rename_absolute(abs_tmp, abs_dest)
	if rerr != OK:
		push_error("SaveStore: atomic rename failed %s -> %s (err=%d)" % [tmp_path, dest_path, rerr])
		_remove_if_exists(tmp_path)
	return rerr


static func _remove_if_exists(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
