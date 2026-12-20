extends SceneTree
## Verification & GPU screenshot capture for Global Opening Comic Player Feedback Overhaul.

const ComicPlayer := preload("res://scripts/ui/comic_cutscene_player.gd")
const StoryData := preload("res://scripts/campaign/campaign_story_data.gd")

const OUT_DIR := "res://docs/art_review/feedback_overhaul_gpu/comic"

var _pass := 0
var _fail := 0

func _check(cond: bool, label: String) -> void:
	if cond:
		_pass += 1
		print("PASS: ", label)
	else:
		_fail += 1
		push_error("FAIL: " + label)

func _init() -> void:
	create_timer(60.0).timeout.connect(func(): quit(124))
	call_deferred("_run")

func _wait_frames(n: int = 5) -> void:
	for _i in range(n):
		await process_frame
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw

func _snap(abs_dir: String, fname: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await _wait_frames(6)
	var img := root.get_viewport().get_texture().get_image()
	if img != null and not img.is_empty():
		var p := abs_dir.path_join(fname)
		img.save_png(p)
		print("SAVED: ", p)

func _run() -> void:
	var headless := (DisplayServer.get_name() == "headless")
	var abs_dir := ProjectSettings.globalize_path(OUT_DIR)
	if not headless:
		DirAccess.make_dir_recursive_absolute(abs_dir)
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_size(Vector2i(1600, 900))
		await process_frame

	var cp := ComicPlayer.new()
	root.add_child(cp)
	await process_frame

	var data: Dictionary = StoryData.COMIC_SCENES.get("COMIC_GLOBAL_OPENING", {})
	_check(str(data.get("music_cue", "")) == "bgm_comic_global_opening", "music_cue == bgm_comic_global_opening")
	_check(ResourceLoader.exists("res://assets/audio/bgm_comic_global_opening.mp3"), "bgm_comic_global_opening.mp3 exists")
	_check(data.get("timing_config", {}) is Dictionary and not (data.get("timing_config", {}) as Dictionary).is_empty(), "timing_config declared")
	_check(str(data.get("weather", "")) == "none", "global weather clutter disabled")

	var panels: Array = data.get("panels", [])
	_check(panels.size() == 8, "COMIC_GLOBAL_OPENING has 8 panels")
	var expected_fx := ["none", "horizon_ripple", "none", "lens_sparks", "dome_arc_pulse", "artwork_comets", "none", "none"]
	for i in range(panels.size()):
		var p: Dictionary = panels[i]
		_check(float(p.get("dur", 0.0)) >= 5.7, "panel %d explicit dur >= 5.7s (got %.2f)" % [i + 1, float(p.get("dur", 0.0))])
		_check((p.get("anim_overlays", []) as Array).is_empty(), "panel %d has NO legacy anim_overlays" % (i + 1))
		_check((p.get("camera", {}) as Dictionary).is_empty(), "panel %d has NO Ken Burns camera warp" % (i + 1))
		_check(bool(p.get("shake", false)) == false, "panel %d has NO distort shake" % (i + 1))
		_check(str(p.get("fx_profile", "")) == expected_fx[i], "panel %d fx_profile == %s (got %s)" % [i + 1, expected_fx[i], str(p.get("fx_profile", ""))])

	var ga := root.get_node_or_null("/root/GameAudio")
	if not headless:
		_check(ga != null, "GameAudio autoload present")
		if ga != null:
			var st: AudioStream = ga.call("get_stream", "bgm_comic_global_opening", true)
			_check(st != null and st.get_length() > 190.0, "GameAudio resolves bare stem 'bgm_comic_global_opening' (>190s)")

	cp.play_scene("COMIC_GLOBAL_OPENING", "en", true, false, false)
	await _wait_frames(8)
	_check(bool(cp.get("_is_fullscreen_cinema")) == true, "fullscreen cinema mode active")
	_check(bool(cp.get("_playing_custom_bgm")) == (not headless), "opening comic triggers custom BGM flag")
	if not headless and ga != null:
		_check(bool(ga.call("is_bgm_playing", "bgm_comic_global_opening")), "GameAudio ACTUALLY playing bgm_comic_global_opening")
	_check(cp.get("_hdr_box").visible == false, "top header bar hidden")
	_check(cp.get("_footer_box").visible == false, "legacy footer bar hidden")
	_check(cp.get("_cinema_cap_layer").visible == true, "fullscreen caption layer visible")
	_check(cp.get("_cinema_cap_lbl").get_theme_font_size("font_size") >= 26, "fullscreen caption font size >= 26")
	_check(cp.get("_cinema_hint_lbl").visible == false, "Next/Back hint label hidden in fullscreen cinema")
	_check(cp.get("_cinema_fx_ctrl").visible == true, "dedicated FX overlay visible")
	_check(cp.get("_cinema_continue_btn").visible == false, "Continue button HIDDEN on panel 1")

	# Verify computed duration >= 5.7s & crisp 1:1 unscaled image
	var p0_dur: float = cp.compute_panel_duration(panels[0])
	_check(p0_dur >= 5.7, "compute_panel_duration(p1) >= 5.7s (got %.2f)" % p0_dur)
	_check(FileAccess.file_exists("res://assets/story/comics/COMIC_GLOBAL_OPENING/anim_layers/p6_clean_bg.png"), "p6_clean_bg.png exists")
	_check((cp.get("_cinema_comet_items") as Array).size() == 3, "p6 artwork-integrated comets == 3")

	var finished := []
	cp.scene_finished.connect(func(sid: String): finished.append(sid))

	# Step through all 8 panels manually (clearing debounce cooldown for deterministic test)
	for idx in range(1, 8):
		cp.set("_advance_cooldown", 0.0)
		cp.advance_or_finish()
		await _wait_frames(4)
		var p_num := idx + 1
		_check(cp.get_active_fx_profile() == expected_fx[idx], "active fx_profile on p%d == %s" % [p_num, expected_fx[idx]])
		var p_entries: Array = cp.get("_panel_nodes")
		if idx < p_entries.size():
			var lyr: Array = (p_entries[idx] as Dictionary).get("layers", [])
			if not lyr.is_empty():
				var ln := (lyr[0] as Dictionary).get("node") as Control
				if is_instance_valid(ln):
					_check(ln.scale == Vector2.ONE, "p%d image stays crisp 1:1 scale (no zoom distortion)" % p_num)
		if p_num in [2, 3, 4, 5, 6, 8]:
			await _snap(abs_dir, "comic_p%d_1600x900.png" % p_num)
		if p_num < 8:
			_check(cp.get("_cinema_continue_btn").visible == false, "Continue button hidden on p%d" % p_num)
		else:
			_check(cp.get("_cinema_continue_btn").visible == true, "Continue button VISIBLE on final slide p8")
		_check(cp.get("_cinema_hint_lbl").visible == false, "Next/Back hint label stays hidden on p%d" % p_num)

	# Click final continue / advance exits cleanly ONCE (no loop!)
	cp.set("_advance_cooldown", 0.0)
	cp.advance_or_finish()
	await _wait_frames(4)
	_check(finished.size() == 1 and finished[0] == "COMIC_GLOBAL_OPENING", "final advance emits scene_finished once")
	_check(bool(cp.get("_playing")) == false, "comic stops cleanly (no auto-restart loop)")

	# Replay restarts BGM cleanly and exits cleanly on ESC/stop
	finished.clear()
	cp.play_scene("COMIC_GLOBAL_OPENING", "en", true, false, false)
	await _wait_frames(6)
	_check(bool(cp.get("_playing")) == true, "replay starts cleanly")
	if not headless and ga != null:
		_check(bool(ga.call("is_bgm_playing", "bgm_comic_global_opening")), "replay restarts bgm_comic_global_opening")
	cp.stop_scene()
	await _wait_frames(4)
	_check(finished.size() == 1 and finished[0] == "COMIC_GLOBAL_OPENING", "stop/ESC emits scene_finished cleanly")

	# Unfinished comic stays non-cinema
	cp.play_scene("COMIC_PRAVEK_UA_INTRO", "en", true, false, false)
	await _wait_frames(3)
	_check(bool(cp.get("_is_fullscreen_cinema")) == false, "unfinished comic stays non-cinema")

	cp.queue_free()
	print("GLOBAL_OPENING_CINEMA_VERIFY: passed=%d failed=%d" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)
