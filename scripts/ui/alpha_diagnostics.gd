class_name AlphaDiagnostics
extends RefCounted
## One-click Alpha v0.2 Bug Report & Diagnostics exporter ([F12] / Options button).
## Writes a human-readable diagnostics TXT report + PNG screenshot (when not headless)
## under user://alpha_reports/ and copies a concise summary to clipboard.

const Catalog := preload("res://scripts/lialo_catalog.gd")
const SaveStore := preload("res://scripts/core/save_store.gd")
const BuildIdentity := preload("res://scripts/core/build_identity.gd")


static func _sanitize_stamp() -> String:
	var dt := Time.get_datetime_string_from_system(false, true)
	return dt.replace(":", "-").replace(" ", "_").replace("T", "_")


static func _safe_dir(abs_dir: String) -> void:
	if not DirAccess.dir_exists_absolute(abs_dir):
		DirAccess.make_dir_recursive_absolute(abs_dir)


static func build_report_text(app: Node, screenshot_abs_path: String = "") -> String:
	var lines: Array[String] = []
	var dev_on := Catalog.is_dev_unlock_all_campaigns_enabled()
	var dev_src := Catalog.get_dev_unlock_source()
	lines.append("=== LIALO %s (%s) — ALPHA DIAGNOSTICS REPORT ===" % [Catalog.ALPHA_VERSION, Catalog.ALPHA_BUILD_DATE])
	lines.append(BuildIdentity.format_diagnostics_block(dev_on, dev_src))
	lines.append("Timestamp: %s" % Time.get_datetime_string_from_system(false, true))
	lines.append("OS: %s (%s)" % [OS.get_name(), OS.get_version()])
	lines.append("Locale: %s | DebugBuild: %s | DevTools: %s" % [OS.get_locale(), str(OS.is_debug_build()), str(Catalog.is_dev_tools_enabled())])
	lines.append("Video Driver: %s | Adapter: %s" % [DisplayServer.get_name(), RenderingServer.get_video_adapter_name()])

	var vp_sz := Vector2(1366, 768)
	if is_instance_valid(app) and app.get_viewport() != null:
		vp_sz = app.get_viewport().get_visible_rect().size
	lines.append("Viewport: %dx%d | FPS: %d" % [int(vp_sz.x), int(vp_sz.y), Engine.get_frames_per_second()])

	if is_instance_valid(app):
		var opts_v = app.get("game_options")
		var prof_v = app.get("run_profile")
		var opts: Dictionary = opts_v if opts_v is Dictionary else {}
		var prof: Dictionary = prof_v if prof_v is Dictionary else {}
		lines.append("Language: %s | VisualMode: %s | Screen: %s" % [str(opts.get("language", "cs")), str(opts.get("visual_mode", 3)), str(app.get("current_screen"))])
		lines.append("Era: %s (stage_idx=%s) | Gold: %s | Seal: %s/%s | EndlessAnte: %s" % [
			str(app.get("active_region_era_id")),
			str(app.get("selected_era_idx")),
			str(prof.get("gold", 0)),
			str(prof.get("ascension", 1)),
			str(prof.get("highest_ascension", 1)),
			str(prof.get("endless_best_ante", 0)),
		])
		lines.append("Deck Build: %s | PowerCards: %s | Relics: %s | Sword: %s" % [
			str(prof.get("selected_build_id", "")),
			str(prof.get("custom_cards", [])),
			str(prof.get("active_relics", [])),
			str(prof.get("equipped_sword", "")),
		])
		var bt = app.get("battle_3d")
		if is_instance_valid(bt):
			var drawer = bt.get("_combat_log")
			if drawer != null:
				var entries_v = drawer.get("_entries")
				if entries_v is Array and not (entries_v as Array).is_empty():
					lines.append("--- LAST COMBAT LOG ENTRIES ---")
					var arr: Array = entries_v as Array
					var start_i := maxi(0, arr.size() - 50)
					var strip_re := RegEx.new()
					strip_re.compile("\\[/?color[^\\]]*\\]")
					for idx in range(start_i, arr.size()):
						lines.append(strip_re.sub(str(arr[idx]), "", true))

	if screenshot_abs_path != "":
		lines.append("Screenshot: %s" % screenshot_abs_path)
	var tel_data: Variant = SaveStore.load_json_safe("user://telemetry_runs.json", "user://telemetry_runs.json.bak")
	if tel_data is Array and not (tel_data as Array).is_empty():
		var t_arr: Array = tel_data as Array
		var wins := 0
		for td in t_arr:
			if td is Dictionary and bool((td as Dictionary).get("won", false)):
				wins += 1
		lines.append("--- OFFLINE TELEMETRY (%d duels logged, %d wins) ---" % [t_arr.size(), wins])
		var s_idx := maxi(0, t_arr.size() - 5)
		for ti in range(s_idx, t_arr.size()):
			var row: Dictionary = t_arr[ti] if (t_arr[ti] is Dictionary) else {}
			lines.append("  [%s #%s] %s | %d/%d pts | %d turns | %s" % [
				str(row.get("era_id", "?")),
				str(row.get("stage_idx", 0)),
				"WIN" if bool(row.get("won", false)) else "LOSS",
				int(row.get("player_score", 0)),
				int(row.get("target_score", 0)),
				int(row.get("turns", 0)),
				str(row.get("boss_mod", "")),
			])
	return "\n".join(lines)


static func capture_bug_report(app: Node) -> Dictionary:
	var user_dir_res := "user://alpha_reports"
	var abs_dir := ProjectSettings.globalize_path(user_dir_res)
	_safe_dir(abs_dir)

	var stamp := _sanitize_stamp()
	var png_res := "%s/LIALO_%s.png" % [user_dir_res, stamp]
	var txt_res := "%s/LIALO_%s.txt" % [user_dir_res, stamp]
	var png_abs := ""
	var txt_abs := ProjectSettings.globalize_path(txt_res)

	if DisplayServer.get_name() != "headless" and is_instance_valid(app) and app.get_viewport() != null:
		var tex := app.get_viewport().get_texture()
		if tex != null:
			var img := tex.get_image()
			if img != null and not img.is_empty():
				if img.save_png(png_res) == OK:
					png_abs = ProjectSettings.globalize_path(png_res)

	var report_txt := build_report_text(app, png_abs)
	var f := FileAccess.open(txt_res, FileAccess.WRITE)
	if f != null:
		f.store_string(report_txt)
		f.close()

	var clip_summary := report_txt.substr(0, mini(report_txt.length(), 1800)) + "\n\nSaved Report: %s" % txt_abs
	if DisplayServer.get_name() != "headless":
		DisplayServer.clipboard_set(clip_summary)

	return {
		"ok": FileAccess.file_exists(txt_res),
		"report_path": txt_abs,
		"screenshot_path": png_abs,
		"summary": clip_summary,
	}
