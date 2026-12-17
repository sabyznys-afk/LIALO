extends SceneTree

const StoryData := preload("res://scripts/campaign/campaign_story_data.gd")
const Catalog := preload("res://scripts/lialo_catalog.gd")
const ComicPlayerScript := preload("res://scripts/ui/comic_cutscene_player.gd")
const StoryLoreDevToolScript := preload("res://scripts/ui/story_lore_dev_tool.gd")

var _failures := 0


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		push_error("VERIFY_STORY_COMICS FAIL: " + msg)
		print("  FAIL: " + msg)
		_failures += 1


func _init() -> void:
	create_timer(60.0).timeout.connect(func():
		printerr("VERIFY_STORY_COMICS TIMEOUT")
		quit(124)
	)
	print("=== VERIFY STORY & MOTION-COMICS v3.0 (CH1 B&W) START ===")

	# 1. All 30 Scenes + Valid Templates + Campaign Mapping
	_assert(StoryData.COMIC_ORDER.size() == 30, "COMIC_ORDER must list 30 scenes (got %d)" % StoryData.COMIC_ORDER.size())
	_assert(StoryData.COMIC_SCENES.size() == 30, "COMIC_SCENES must define 30 scenes (got %d)" % StoryData.COMIC_SCENES.size())
	_assert(StoryData.get_campaign_intro_comic_id("pravek_ua") == "COMIC_PRAVEK_UA_INTRO", "pravek_ua intro mapping")
	_assert(StoryData.get_campaign_intro_comic_id("antika") == "COMIC_ERA1_INTRO", "antika intro mapping")
	_assert(StoryData.get_campaign_intro_comic_id("rim") == "COMIC_ERA2_INTRO", "rim intro mapping")
	_assert(StoryData.get_campaign_win_comic_id("pravek_ua") == "COMIC_PRAVEK_UA_WIN", "pravek_ua win mapping")
	for cid in StoryData.COMIC_ORDER:
		var sc := StoryData.get_comic_scene(cid)
		_assert(not sc.is_empty(), "Missing comic scene in catalog: " + cid)
		var tpl := str(sc.get("template", ""))
		_assert(tpl in StoryData.VALID_TEMPLATES, "Invalid template '%s' on %s" % [tpl, cid])
		var panels: Array = sc.get("panels", [])
		_assert(panels.size() >= 2, "Comic scene %s must have >=2 panels" % cid)
		var scene_txt := str(sc)
		_assert(not scene_txt.contains("Spirko") and not scene_txt.contains("SPIRKO"), "Comic %s still contains legacy 'Spirko' name" % cid)

	# 2. All 3 Custom Shaders Load
	for sh_p in [
		"res://shaders/comic_ink_reveal.gdshader",
		"res://shaders/comic_woodcut_post.gdshader",
		"res://shaders/comic_puppet_sway.gdshader",
	]:
		_assert(ResourceLoader.exists(sh_p), "Shader missing: " + sh_p)
		var sh := load(sh_p) as Shader
		_assert(sh != null, "Shader failed to load: " + sh_p)

	# 3. 15 Historical Opponent Names + Combat Barks + 5 Boss Phase Comics
	for era_id in Catalog.ERA_ORDER:
		var stages: Array = Catalog.ERA_STAGES.get(era_id, [])
		_assert(stages.size() == 4, "Era %s must have 4 stages" % era_id)
		for st_i in range(4):
			var bark_intro := StoryData.get_combat_bark(era_id, st_i, "intro", "en")
			var bark_cs := StoryData.get_combat_bark(era_id, st_i, "combo", "cs")
			_assert(not bark_intro.is_empty() and not bark_cs.is_empty(), "Missing COMBAT_BARKS for %s_%d" % [era_id, st_i])
		var bp := StoryData.get_boss_phase_info(era_id)
		var p2_cid := str(bp.get("phase2_comic", ""))
		_assert(p2_cid != "" and not StoryData.get_comic_scene(p2_cid).is_empty(), "Era %s missing valid phase2_comic" % era_id)
		var tip := StoryData.get_era_micro_tutorial(era_id)
		_assert(not str(tip).contains("Spirko") and not str(tip).contains("SPIRKO"), "Era micro-tutorial %s still contains Spirko" % era_id)

	# 4. Prologue Layered Graphic Assets Present (4 panels × 3 layers + Theodoric sheet)
	var sheet_p := "res://assets/story/sheets/sheet_theodoric.png"
	_assert(FileAccess.file_exists(sheet_p) or ResourceLoader.exists(sheet_p), "Missing Theodoric model sheet: " + sheet_p)
	for pi in range(1, 5):
		for layer_sfx in ["L0_bg.png", "emissive.png", "L3_fg.png"]:
			var lp := "res://assets/story/comics/COMIC_PROLOGUE_INTRO/p%d_%s" % [pi, layer_sfx]
			_assert(FileAccess.file_exists(lp) or ResourceLoader.exists(lp), "Missing Prologue layer PNG: " + lp)
			var tex := ComicPlayerScript._load_comic_tex(lp)
			_assert(tex != null, "Failed to load Prologue layer Texture2D: " + lp)

	# 5. Live ComicCutscenePlayer Playback Across CINEMATIC_16_9 B&W + Legacy Templates + Prev/Next
	var cp := ComicPlayerScript.new() as Control
	root.add_child(cp)
	await process_frame
	for test_cid in [
		"COMIC_GLOBAL_OPENING",
		"COMIC_PRAVEK_UA_INTRO",
		"COMIC_PRAVEK_UA_WIN",
		"COMIC_PROLOGUE_INTRO",
		"COMIC_ERA1_INTRO",
		"COMIC_ERA1_WIN",
		"COMIC_ERA2_INTRO",
		"COMIC_ERA2_WIN",
		"COMIC_ERA4_WIN",
		"COMIC_ERA3_WIN",
		"COMIC_BOSS1_PHASE2",
	]:
		cp.call("play_scene", test_cid, "cs", false, test_cid == "COMIC_BOSS1_PHASE2")
		cp.call("_process", 0.25)
		cp.call("advance_or_finish")
		cp.call("prev_panel")
		cp.call("stop_scene")

	# 5b. Verify all 7 Ch1 B&W scenes have monochrome=true, CINEMATIC_16_9, valid layers & animation loops
	var bw_scenes := [
		"COMIC_GLOBAL_OPENING",
		"COMIC_PRAVEK_UA_INTRO",
		"COMIC_PRAVEK_UA_WIN",
		"COMIC_ERA1_INTRO",
		"COMIC_ERA1_WIN",
		"COMIC_ERA2_INTRO",
		"COMIC_ERA2_WIN",
	]
	for bwid in bw_scenes:
		var bw_sc := StoryData.get_comic_scene(bwid)
		_assert(str(bw_sc.get("template", "")) == "CINEMATIC_16_9", bwid + " must use CINEMATIC_16_9")
		_assert(bool(bw_sc.get("monochrome", false)), bwid + " must set monochrome=true")
		var bw_panels: Array = bw_sc.get("panels", [])
		for pi in range(bw_panels.size()):
			var base_p := "res://assets/story/comics/%s/p%d" % [bwid, pi + 1]
			for sfx in ["_L0_bg.png", "_L2_fx.png", "_emissive.png"]:
				var lp: String = base_p + sfx
				_assert(FileAccess.file_exists(lp) or ResourceLoader.exists(lp), "Missing B&W layer: " + lp)
			var anim_list: Array = (bw_panels[pi] as Dictionary).get("anim_overlays", [])
			for av in anim_list:
				var aid := str((av as Dictionary).get("id", ""))
				var frs: Array = cp.call("_load_animation_frames", aid)
				_assert(frs.size() >= 4, "Animation loop '%s' has < 4 frames (%d)" % [aid, frs.size()])
	cp.queue_free()

	# 6. Miniature Logo Icon Assets, Comic SFX & project.godot wiring
	for csfx in ["sfx_comic_ink_brush.mp3", "sfx_comic_seal_crack.mp3", "sfx_comic_shing.mp3", "sfx_comic_wooden_slam.mp3", "sfx_comic_whoosh.mp3"]:
		var csfx_p: String = "res://assets/audio/" + str(csfx)
		_assert(FileAccess.file_exists(csfx_p) or ResourceLoader.exists(csfx_p), "Missing comic SFX: " + csfx_p)
	_assert(FileAccess.file_exists("res://icon.png") or ResourceLoader.exists("res://icon.png"), "Missing root res://icon.png")
	_assert(FileAccess.file_exists("res://assets/ui/lialo_logo_miniature.png") or ResourceLoader.exists("res://assets/ui/lialo_logo_miniature.png"), "Missing res://assets/ui/lialo_logo_miniature.png")
	var pg_txt := FileAccess.get_file_as_string("res://project.godot")
	_assert(pg_txt.contains("config/icon=\"res://icon.png\""), "project.godot must configure config/icon=\"res://icon.png\"")

	# 7. Dev Tool 2 (StoryLoreDevTool) Smoke Test Across All 3 Tabs + Reset Helper
	var prof_tmp := {"seen_comics": ["COMIC_PROLOGUE_INTRO"]}
	_assert(Catalog.has_seen_comic(prof_tmp, "COMIC_PROLOGUE_INTRO"), "has_seen_comic check")
	prof_tmp["seen_comics"] = []
	_assert(not Catalog.has_seen_comic(prof_tmp, "COMIC_PROLOGUE_INTRO"), "cleared seen_comics check")

	var dt2 := StoryLoreDevToolScript.new() as Control
	root.add_child(dt2)
	await process_frame
	dt2.call("open_tool", "cs")
	await process_frame
	dt2.call("select_tab", 0)
	dt2.call("select_comic", "COMIC_PROLOGUE_INTRO")
	dt2.call("select_tab", 1)
	dt2.call("select_tab", 2)
	dt2.call("_select_lore_item", "sheet_theodoric")
	dt2.call("_select_lore_item", "logo_miniature")
	dt2.call("_select_lore_item", "intro_fujira")
	await process_frame
	dt2.call("close_tool")
	dt2.queue_free()
	await process_frame

	if _failures == 0:
		print("=== VERIFY STORY & MOTION-COMICS v2.0: ALL CHECKS PASSED ===")
	quit(0 if _failures == 0 else 1)
