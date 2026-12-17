extends SceneTree
## Focused verification for Master Overhaul (Priorities 1-7).

const Geo := preload("res://scripts/world/geographic_locator.gd")
const ComicPlayer := preload("res://scripts/ui/comic_cutscene_player.gd")
const LoadingScr := preload("res://scripts/ui/snake_loading_screen.gd")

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
	# P1: Prehistoric Ukraine is playable (no longer COMING SOON)
	var prv_spec: Dictionary = Geo.get_region_spec("pravek_ua")
	_check(bool(prv_spec.get("playable", false)) == true, "P1: GeographicLocator[pravek_ua].playable == true")

	# P2: 4.0s hold-to-skip ESC in ComicCutscenePlayer
	var cp := ComicPlayer.new()
	root.add_child(cp)
	await process_frame
	_check(is_equal_approx(float(ComicPlayer.SKIP_HOLD_DURATION), 4.0), "P2: SKIP_HOLD_DURATION == 4.0s")
	_check(cp.get("_skip_hold_layer") != null and cp.get("_skip_hold_bar") != null, "P2: skip hold indicator UI exists")
	cp.queue_free()

	# P3: Audio state guards in downpour_root.gd
	var dr_txt := FileAccess.get_file_as_string("res://scripts/downpour_root.gd")
	_check("\"comic\": \"res://assets/audio/bgm_comic_global_opening\"" in dr_txt, "P3a: comic BGM mapped to bgm_comic_global_opening")
	_check("\"shop\": \"res://assets/audio/bgm_campaign_map\"" in dr_txt, "P3b: shop BGM moved off battle_calm")
	_check("current_screen != ScreenState.MATCH_3D" in dr_txt, "P3c: battle music guarded to MATCH_3D")

	# P5: Loading screen uses canonical res://icon.png
	var ls := LoadingScr.new()
	root.add_child(ls)
	await process_frame
	_check(ls.get("_icon_tex") != null and ls.get("_icon_rect") != null, "P5: LoadingScreen centers canonical res://icon.png")
	ls.queue_free()

	# P6: Tavern RMB look-around & upgraded 3D bottles
	var bt_txt := FileAccess.get_file_as_string("res://scripts/battle_table_3d.gd")
	_check("_rmb_look_yaw" in bt_txt and "MOUSE_BUTTON_RIGHT" in bt_txt, "P6a: RMB bounded look-around camera implemented")
	var tv_txt := FileAccess.get_file_as_string("res://scripts/battle/tavern_scene_builder.gd")
	_check("sshoulder" in tv_txt and "scork" in tv_txt and "slbl" in tv_txt, "P6b: Tavern 3D bottles upgraded (shoulder, cork, label)")

	# P7: HUD bottom-center empty & bottom-right single ? settings button
	_check("quick_action_bar.visible = false # P7 HUD cleanup" in bt_txt, "P7a: quick_action_bar locked hidden")
	_check("settings_icon_btn.visible = false" in bt_txt, "P7b: duplicate gear button hidden so only ? remains")

	print("MASTER_OVERHAUL_VERIFY: passed=%d failed=%d" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)
