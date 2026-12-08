extends SceneTree
## v0.5.0 Art Renaissance — real-GPU (OpenGL 3.3) visual QA captures.
## Captures the lobby, every 2.5D character on the actual battle table, the comic
## templates, the collection and the deck builder, at 1366x768 and 1920x1080.
## Run: godot --rendering-driver opengl3 --path . -s res://tools/capture_v050_art_renaissance.gd
## Env: LIALO_ART_OUT (sub-folder name, default "after"), LIALO_CAPTURE_SIZE ("1366x768"),
##      LIALO_ART_ONLY (comma list of: lobby,chars,battle,comics,collection,deck).

const Catalog := preload("res://scripts/lialo_catalog.gd")
const LialoI18n := preload("res://scripts/core/lialo_i18n.gd")
const UiMotion := preload("res://scripts/ui/ui_motion.gd")
const BattleTable := preload("res://scripts/battle_table_3d.gd")
const ComicPlayer := preload("res://scripts/ui/comic_cutscene_player.gd")
const DeckBuilder := preload("res://scripts/ui/deck_builder_panel.gd")
const SIZES := [Vector2i(1366, 768), Vector2i(1920, 1080)]

## [era, stage_idx, npc_personality] -> resolves to exactly one 25d_multi rig id.
const CHARACTER_STAGES := [
	["antika", 0, ""], ["antika", 1, ""], ["antika", 2, ""], ["antika", 3, ""],
	["rim", 0, ""], ["rim", 1, ""], ["rim", 2, ""], ["rim", 3, ""],
	["stredovek", 0, ""], ["stredovek", 1, ""], ["stredovek", 2, ""], ["stredovek", 3, ""],
	["objavy", 0, ""], ["objavy", 1, ""], ["objavy", 2, ""], ["objavy", 3, ""],
	["prohibicia", 0, ""], ["prohibicia", 1, ""], ["prohibicia", 2, ""], ["prohibicia", 3, ""],
	["act_vi", 3, ""],
	["stredovek", 1, "UNNAMED_SCRIBE"], ["stredovek", 1, "UNINVITED_TAXMAN"],
	["antika", 1, "NEARSIGHTED_SCRIBE"], ["rim", 1, "BUREAUCRAT_FILIBUSTER"],
	["stredovek", 1, "WEALTHY_BARON"], ["objavy", 1, "SMUGGLER_RACER"],
	["prohibicia", 1, "CLUMSY_HIGHROLLER"], ["stredovek", 1, "ALCHEMIST_SAVANT"],
]
const COMIC_SCENES := [
	"COMIC_PROLOGUE_INTRO", "COMIC_ERA1_INTRO", "COMIC_BOSS1_PHASE2",
	"COMIC_ERA1_WIN", "COMIC_ERA2_WIN", "COMIC_ERA4_WIN", "COMIC_CITY_LONDINIUM",
]

var _out_dir := ""
var _size_tag := ""
var _only: PackedStringArray = []


func _init() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("capture_v050_art_renaissance.gd needs --rendering-driver opengl3, not --headless")
		quit(2)
		return
	AudioServer.set_bus_mute(0, true)
	var sub := OS.get_environment("LIALO_ART_OUT")
	_out_dir = "res://screenshots/v050_art_renaissance/" + (sub if sub != "" else "after")
	var only := OS.get_environment("LIALO_ART_ONLY")
	if only != "":
		_only = only.split(",")
	create_timer(900.0).timeout.connect(func():
		push_error("TIMEOUT: capture_v050_art_renaissance.gd exceeded 900s")
		quit(124)
	)
	call_deferred("_run")


func _want(section: String) -> bool:
	return _only.is_empty() or _only.has(section)


func _wait(sec: float) -> void:
	await create_timer(sec).timeout


func _enforce_size() -> void:
	var want := Vector2i(int(_size_tag.get_slice("x", 0)), int(_size_tag.get_slice("x", 1)))
	if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	if DisplayServer.window_get_size() != want:
		DisplayServer.window_set_size(want)
	root.size = want


func _snap(file_stem: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out_dir))
	_enforce_size()
	for _i in range(3):
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	if img == null:
		push_error("No frame for " + file_stem)
		return
	var file := "%s_%s.png" % [file_stem, _size_tag]
	img.save_png(ProjectSettings.globalize_path(_out_dir + "/" + file))
	print("CAPTURE %s %dx%d" % [file, img.get_width(), img.get_height()])


func _run() -> void:
	LialoI18n.set_language("en")
	print("RENDERER: %s / %s" % [RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_api_version()])
	var only_size := OS.get_environment("LIALO_CAPTURE_SIZE")
	for size in SIZES:
		_size_tag = "%dx%d" % [size.x, size.y]
		if only_size != "" and only_size != _size_tag:
			continue
		_enforce_size()
		await _wait(0.3)
		UiMotion.set_reduced_motion(false)
		if _want("lobby"):
			await _capture_lobby()
		if _want("comics"):
			await _capture_comics()
		if _want("deck"):
			await _capture_deck_builder()
		if _want("chars") or _want("battle"):
			await _capture_characters()
		if _only.has("perf"):
			await _measure_comic_perf()
	print("ART_RENAISSANCE_CAPTURES_COMPLETE")
	quit(0)


func _full_profile() -> Dictionary:
	var prof: Dictionary = Catalog.get_default_profile().duplicate(true)
	prof["gold"] = 850
	prof["unlocked_power_cards"] = [
		"SPEC_STORM", "SPEC_VAMPIRE", "SPEC_SHIELD", "SPEC_MIDAS", "SPEC_ORACLE", "SPEC_JESTER",
		"SPEC_ERA_RA", "SPEC_ERA_AQUILA", "SPEC_ERA_GOLEM", "SPEC_ERA_KRAKEN", "SPEC_ERA_TOMMY",
	]
	return prof


func _capture_lobby() -> void:
	var app = load("res://scenes/main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	await process_frame
	var opts: Dictionary = app.get("game_options")
	opts["language"] = "en"
	opts["alpha_welcome_seen_v02"] = true
	app.set("game_options", opts)
	if is_instance_valid(app.get("splash_intro_node")):
		app.get("splash_intro_node").call("skip_intro")
	app.call("_switch_to", app.ScreenState.MAIN_MENU)
	await _wait(1.6)
	await _snap("lobby_main_menu")
	if _want("collection"):
		app.set("run_profile", _full_profile())
		app.call("_open_collection_modal", 0)
		await _wait(0.5)
		await _snap("collection_cards")
		app.call("_open_collection_modal", 1)
		await _wait(0.4)
		await _snap("collection_relics")
	app.queue_free()
	await _wait(0.3)


func _capture_comics() -> void:
	for sid in COMIC_SCENES:
		var cp: Control = ComicPlayer.new()
		root.add_child(cp)
		cp.call("play_scene", sid, "en", false, false, true)
		await _wait(0.6)
		await _snap("comic_%s_p1" % sid.to_lower())
		var panels: Array = cp.get("_scene").get("panels", [])
		var guard := 0
		while int(cp.get("_panel_idx")) < panels.size() - 1 and guard < 20:
			cp.call("advance_or_finish")
			await _wait(0.5)
			guard += 1
		await _wait(1.4)
		await _snap("comic_%s_all" % sid.to_lower())
		cp.queue_free()
		await _wait(0.2)


func _capture_deck_builder() -> void:
	var db: Control = DeckBuilder.new()
	root.add_child(db)
	db.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	db.call("setup_builder", _full_profile(), "en")
	db.call("_go_to_step", 0)
	await _wait(0.4)
	await _snap("deck_builder_step1")
	db.queue_free()
	await _wait(0.2)


func _start_battle(bt: Node3D, era_id: String, stage_idx: int, npc: String) -> void:
	var deck := {"id": "CERVEN", "name": "Hearts", "back_tex": "res://assets/table/card_back.png"}
	var era := {"id": era_id, "name": era_id, "suit": "CERVEN", "target": 320}
	var stage := {"stage_idx": stage_idx, "city_name": "QA", "boss_mod": ""}
	if npc != "":
		stage["npc_personality"] = npc
	bt.start_3d_battle(era, deck, false, {
		"stage_data": stage, "target_score": 320, "profile": Catalog.get_default_profile(), "language": "en",
	})
	await _wait(2.4)
	bt.intro_animating = false
	bt.busy_animating = false
	bt.is_player_turn = true
	await _wait(0.6)


func _review_camera(bt: Node3D) -> Camera3D:
	var review := bt.get_node_or_null("ReviewCam") as Camera3D
	if review == null:
		review = Camera3D.new()
		review.name = "ReviewCam"
		bt.add_child(review)
		review.look_at_from_position(bt.to_global(Vector3(0.0, 1.62, 0.25)), bt.to_global(Vector3(0.0, 1.36, -1.52)))
		review.fov = 52.0
	return review


var _hidden_layers: Array = []


func _set_hud_visible(bt: Node, vis: bool) -> void:
	if not vis:
		_hidden_layers.clear()
		for child in bt.find_children("*", "CanvasLayer", true, false):
			if (child as CanvasLayer).visible:
				_hidden_layers.append(child)
				(child as CanvasLayer).visible = false
	else:
		for child in _hidden_layers:
			if is_instance_valid(child):
				(child as CanvasLayer).visible = true
		_hidden_layers.clear()


func _capture_characters() -> void:
	var bt: Node3D = BattleTable.new()
	root.add_child(bt)
	var gameplay_eras_done := {}
	for row in CHARACTER_STAGES:
		var era_id: String = row[0]
		await _start_battle(bt, era_id, int(row[1]), str(row[2]))
		var cid := str(bt.get("_opp_char_id"))
		if _want("battle") and str(row[2]) == "" and not gameplay_eras_done.has(era_id) and int(row[1]) == 3:
			gameplay_eras_done[era_id] = true
			await _snap("battle_%s_gameplay" % era_id)
		if _want("chars"):
			var cam := _review_camera(bt)
			var prev := bt.get_viewport().get_camera_3d()
			cam.make_current()
			_set_hud_visible(bt, false)
			await _wait(0.25)
			await _snap("char_%s" % cid)
			_set_hud_visible(bt, true)
			if prev != null and prev != cam:
				prev.make_current()
	bt.queue_free()
	await _wait(0.3)


## Frame-time probe: new per-layer comic grade vs the legacy screen-wide filter path.
func _measure_comic_perf() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	for legacy in [false, true]:
		var cp: Control = ComicPlayer.new()
		root.add_child(cp)
		if legacy:
			cp.set("_sh_panel_grade", null)
		cp.call("play_scene", "COMIC_PROLOGUE_INTRO", "en", false, false, true)
		var guard := 0
		while int(cp.get("_panel_idx")) < 3 and guard < 20:
			cp.call("advance_or_finish")
			await _wait(0.4)
			guard += 1
		await _wait(1.5)
		var samples: Array[float] = []
		var t_prev := Time.get_ticks_usec()
		for _i in range(240):
			await RenderingServer.frame_post_draw
			var t := Time.get_ticks_usec()
			samples.append(float(t - t_prev) / 1000.0)
			t_prev = t
		samples.sort()
		var mean := 0.0
		for v in samples:
			mean += v
		mean /= float(samples.size())
		print("PERF comic_prologue %s %s mean_ms=%.3f p95_ms=%.3f fps=%.1f" % [
			"legacy_post" if legacy else "panel_grade", _size_tag, mean, samples[int(samples.size() * 0.95)], 1000.0 / mean])
		cp.queue_free()
		await _wait(0.3)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED)
