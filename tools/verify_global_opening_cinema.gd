extends SceneTree
## Focused verification for Global Opening Comic fullscreen cinema redesign.

const ComicPlayer := preload("res://scripts/ui/comic_cutscene_player.gd")
const StoryData := preload("res://scripts/campaign/campaign_story_data.gd")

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
	create_timer(45.0).timeout.connect(func(): quit(124))
	call_deferred("_run")

func _run() -> void:
	var cp := ComicPlayer.new()
	root.add_child(cp)
	await process_frame

	var data: Dictionary = StoryData.COMIC_SCENES.get("COMIC_GLOBAL_OPENING", {})
	_check(str(data.get("music_cue", "")) == "bgm_comic_global_opening", "music_cue == bgm_comic_global_opening")
	_check(ResourceLoader.exists("res://assets/audio/bgm_comic_global_opening.mp3"), "bgm_comic_global_opening.mp3 exists in resources")
	var bgm_s := load("res://assets/audio/bgm_comic_global_opening.mp3") as AudioStream
	_check(bgm_s != null and bgm_s.get_length() > 190.0, "bgm_comic_global_opening.mp3 loads valid stream (>190s)")
	_check(str(data.get("weather", "")) == "none", "global weather clutter disabled for opening")

	var panels: Array = data.get("panels", [])
	_check(panels.size() == 8, "COMIC_GLOBAL_OPENING has 8 panels")
	var shake_count := 0
	var overlay_panels := 0
	for p in panels:
		if bool(p.get("shake", false)):
			shake_count += 1
		var ov: Array = p.get("anim_overlays", [])
		if not ov.is_empty():
			overlay_panels += 1
		for o in ov:
			_check(str(o.get("id", "")) != "fire_flicker", "no cheap fire_flicker triangle overlay")
			_check(str(o.get("id", "")) != "carving_spark", "no cheap carving_spark overlay")
	_check(shake_count == 1, "only 1 climax shake panel (got %d)" % shake_count)
	_check(overlay_panels <= 3, "overlays restrained to <=3 panels (got %d)" % overlay_panels)

	cp.play_scene("COMIC_GLOBAL_OPENING", "en", true, false, false)
	await process_frame
	_check(bool(cp.get("_is_fullscreen_cinema")) == true, "fullscreen cinema mode active")
	_check(cp.get("_hdr_box").visible == false, "top header bar hidden")
	_check(cp.get("_footer_box").visible == false, "bottom footer/buttons hidden")
	_check(cp.get("_cinema_cap_layer").visible == true, "fullscreen caption gradient layer visible")
	_check(cp.get("_weather_ctrl").visible == false, "weather particle overlay hidden")
	_check(cp.get("_margin_node").get_theme_constant("margin_left") == 0, "zero left margin")
	_check(cp.get("_margin_node").get_theme_constant("margin_top") == 0, "zero top margin")

	# Advance through all 8 panels and confirm scene finishes cleanly
	var finished := []
	cp.scene_finished.connect(func(sid: String): finished.append(sid))
	for _i in range(8):
		cp.advance_or_finish()
		await process_frame
	_check(finished.size() == 1 and finished[0] == "COMIC_GLOBAL_OPENING", "advancing 8 panels finishes scene cleanly")

	# Replay & ESC skip test
	finished.clear()
	cp.play_scene("COMIC_GLOBAL_OPENING", "en", true, false, false)
	await process_frame
	_check(bool(cp.get("_playing")) == true, "replay starts cleanly")
	cp.stop_scene()
	await process_frame
	_check(finished.size() == 1 and finished[0] == "COMIC_GLOBAL_OPENING", "ESC/stop skips and emits scene_finished")

	# Unfinished comic stays non-cinema (preserves white PLACEHOLDER frame)
	cp.play_scene("COMIC_PRAVEK_UA_INTRO", "en", true, false, false)
	await process_frame
	_check(bool(cp.get("_is_fullscreen_cinema")) == false, "unfinished comic does NOT trigger fullscreen cinema")
	_check(cp.get("_cinema_cap_layer").visible == false, "cinema caption layer hidden for non-cinema comic")

	cp.queue_free()
	print("GLOBAL_OPENING_CINEMA_VERIFY: passed=%d failed=%d" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)
