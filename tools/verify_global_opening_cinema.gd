extends SceneTree
## Verification & GPU screenshot capture for Global Opening Comic Player Feedback Overhaul.

const ComicPlayer := preload("res://scripts/ui/comic_cutscene_player.gd")
const StoryData := preload("res://scripts/campaign/campaign_story_data.gd")
const UiMotion := preload("res://scripts/ui/ui_motion.gd")

const OUT_DIR := "res://docs/art_review/feedback_overhaul_gpu/comic"
const COMIC_DIR := "res://assets/story/comics/COMIC_GLOBAL_OPENING"

const PRESERVED_SHA256 := {
	"p1_composite.png": "0a132eeb79025c3fe5146a365c9b04ec295bce7094f2597199231a74a182118d",
	"p6_composite.png": "38bbcfc1c90b8f7db620dc6132bbf6367d5993e397e85f621e24f87bcc1227c6",
	"p7_composite.png": "62d9320ff84c9046ca93fdd3a2cad4e356a7baa9a642c9c36a67d5cef30d74f6",
	"p8_composite.png": "5c73b47d40f3591e2e7bb4cc9ce2f7fb37a1bea22c8a0b79082ed1180c57da06",
}

const PRE_REDESIGN_SHA256 := {
	"p2_composite.png": "2792480213dd4498b9ded6547eeaa9db5e35b4f308416ba0ecfffb4bc8292004",
	"p3_composite.png": "c22d32b983ab19b568a52ffdd3371889dd190ff179ad586ed3f0336551ed9348",
	"p4_composite.png": "5df250826ab2c6f492f47ce502221d663fb3cb6ff82e56eab924ac0c6c6b8992",
	"p5_composite.png": "d8e6335e73f87ed7dbfa6bda57e006d790269a682db85293ec08ba380221c3cb",
}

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
	var expected_fx := ["none", "none", "none", "lens_sparks", "dome_arc_pulse", "artwork_comets", "none", "none"]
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

	# --- P8-22 & P8-06: Character-free redesign manifest, SHA-256 locks, loop integrity & Reduced Motion ---
	var manifest_path := COMIC_DIR + "/anim_layers/comic_redesign_manifest.json"
	_check(FileAccess.file_exists(manifest_path), "P8-22 comic_redesign_manifest.json exists")
	var manifest: Dictionary = {}
	if FileAccess.file_exists(manifest_path):
		var mf := FileAccess.open(manifest_path, FileAccess.READ)
		var parsed_m: Variant = JSON.parse_string(mf.get_as_text())
		mf.close()
		if parsed_m is Dictionary:
			manifest = parsed_m as Dictionary
	_check(bool(manifest.get("character_free_redesign", false)) == true, "P8-22 manifest character_free_redesign == true")
	_check(str(manifest.get("p8_fx_type", "")) == "wind", "P8-06 manifest p8_fx_type == wind")
	_check(bool(manifest.get("p8_snow_removed", false)) == true, "P8-06 manifest p8_snow_removed == true")

	var sha_map: Dictionary = manifest.get("composite_sha256", {})
	for fname in PRESERVED_SHA256.keys():
		var full_p := COMIC_DIR + "/" + String(fname)
		var h := FileAccess.get_sha256(full_p)
		_check(h == String(PRESERVED_SHA256[fname]), "P8-22 preserved SHA-256 unchanged for %s" % fname)
	for fname in PRE_REDESIGN_SHA256.keys():
		var full_p := COMIC_DIR + "/" + String(fname)
		var h := FileAccess.get_sha256(full_p)
		_check(h != "" and h != String(PRE_REDESIGN_SHA256[fname]), "P8-22 redesigned SHA-256 changed for %s" % fname)
		_check(h == String(sha_map.get(fname, "")), "P8-22 manifest SHA-256 matches disk for %s" % fname)

	_check(not FileAccess.file_exists(COMIC_DIR + "/p5_L1_mid.png"), "P8-22 legacy p5_L1_mid.png removed")
	_check(not FileAccess.file_exists(COMIC_DIR + "/p5_L2_fg.png"), "P8-22 legacy p5_L2_fg.png removed")

	# Verify loop frame counts & metadata
	print("INFO: checking loop metadata & P8 wind frames...")
	var p4_meta := _read_json_dict(COMIC_DIR + "/anim_layers/p4_loop_meta.json")
	var p5_meta := _read_json_dict(COMIC_DIR + "/anim_layers/p5_loop_meta.json")
	var p8_meta := _read_json_dict(COMIC_DIR + "/anim_layers/p8_loop_meta.json")
	_check((p4_meta.get("frames", []) as Array).size() == 12, "P8-22 P4 loop has 12 frames")
	_check((p5_meta.get("frames", []) as Array).size() == 16, "P8-22 P5 loop has 16 frames")
	_check((p8_meta.get("frames", []) as Array).size() == 24, "P8-06 P8 wind loop has 24 frames")
	_check(str(p8_meta.get("fx_type", "")) == "wind", "P8-06 p8_loop_meta.json fx_type == wind")
	_check(bool(p8_meta.get("snow_removed", false)) == true, "P8-06 p8_loop_meta.json snow_removed == true")

	# Measure P8 wind loop B&W purity, frame-to-frame motion & seamless wrap (sampled downscaled for speed)
	var p8_imgs: Array[Image] = []
	var max_chroma := 0
	for fi in range(24):
		var fp := "%s/anim_layers/p8_loop_%02d.png" % [COMIC_DIR, fi]
		var im := Image.load_from_file(ProjectSettings.globalize_path(fp))
		if im != null and not im.is_empty():
			im.resize(320, 180, Image.INTERPOLATE_BILINEAR)
			im.convert(Image.FORMAT_RGB8)
			p8_imgs.append(im)
	_check(p8_imgs.size() == 24, "P8-06 all 24 p8_loop PNGs decode cleanly")
	if p8_imgs.size() == 24:
		var im0 := p8_imgs[0]
		var w := im0.get_width()
		var h := im0.get_height()
		for sy in range(0, h, 8):
			for sx in range(0, w, 8):
				var c := im0.get_pixel(sx, sy)
				var ch := int(round(maxf(absf(c.r - c.g), absf(c.g - c.b)) * 255.0))
				if ch > max_chroma:
					max_chroma = ch
		_check(max_chroma <= 1, "P8-06 p8_loop_00 pure monochrome (max_chroma=%d)" % max_chroma)
		var adj_sum := 0.0
		for i in range(23):
			adj_sum += _sample_mae(p8_imgs[i], p8_imgs[i + 1])
		var avg_adj := adj_sum / 23.0
		var seam_mae := _sample_mae(p8_imgs[23], p8_imgs[0])
		var ratio := seam_mae / maxf(avg_adj, 0.0001)
		_check(avg_adj > 0.15, "P8-06 p8_loop has visible motion (avg_adj_MAE=%.3f)" % avg_adj)
		_check(ratio <= 1.6, "P8-06 p8_loop wraps seamlessly (seam=%.3f adj=%.3f ratio=%.2f)" % [seam_mae, avg_adj, ratio])

	print("INFO: verifying ComicCutscenePlayer loop loading & Reduced Motion...")
	# Verify ComicCutscenePlayer loads P4/P5/P8 loops and locks to frame 0 under Reduced Motion
	var cp_rm := ComicPlayer.new()
	root.add_child(cp_rm)
	await process_frame
	var prev_rm := UiMotion.is_reduced_motion()
	UiMotion.set_reduced_motion(true)
	cp_rm.play_scene("COMIC_GLOBAL_OPENING", "en", true, false, false)
	await process_frame
	var loops_d: Dictionary = cp_rm.get("_cinema_fullframe_loops")
	_check(loops_d.has(3) and (loops_d[3].get("frames", []) as Array).size() == 12, "P8-22 ComicCutscenePlayer loaded P4 12-frame loop")
	_check(loops_d.has(4) and (loops_d[4].get("frames", []) as Array).size() == 16, "P8-22 ComicCutscenePlayer loaded P5 16-frame loop")
	_check(loops_d.has(7) and (loops_d[7].get("frames", []) as Array).size() == 24, "P8-06 ComicCutscenePlayer loaded P8 24-frame wind loop")
	for _k in range(7):
		cp_rm.set("_advance_cooldown", 0.0)
		cp_rm.advance_or_finish()
	cp_rm.set("_fx_time", 2.5)
	cp_rm._process(0.1)
	_check(int(cp_rm.get("_cinema_fullframe_last_idx")) == 0, "P8-06 Reduced Motion locks P8 wind loop to frame 0")
	UiMotion.set_reduced_motion(prev_rm)
	cp_rm.stop_scene()
	cp_rm.queue_free()

	print("GLOBAL_OPENING_CINEMA_VERIFY: passed=%d failed=%d" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)


func _read_json_dict(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var p: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	return p as Dictionary if p is Dictionary else {}


func _sample_mae(a: Image, b: Image) -> float:
	var w := mini(a.get_width(), b.get_width())
	var h := mini(a.get_height(), b.get_height())
	var sum := 0.0
	var cnt := 0
	for y in range(0, h, 4):
		for x in range(0, w, 4):
			sum += absf(a.get_pixel(x, y).r - b.get_pixel(x, y).r) * 255.0
			cnt += 1
	return sum / maxf(float(cnt), 1.0)
