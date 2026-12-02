extends SceneTree

const StoryData := preload("res://scripts/campaign/campaign_story_data.gd")
const BattleTable3DScript := preload("res://scripts/battle_table_3d.gd")

var _fails := 0

func _assert(cond: bool, msg: String) -> void:
	if not cond:
		push_error("ASSERT FAIL: " + msg)
		_fails += 1

func _init() -> void:
	create_timer(60.0).timeout.connect(func() -> void:
		push_error("TIMEOUT: verify_campaign_g2 exceeded 60s")
		quit(124)
	)
	call_deferred("_run")

func _run() -> void:
	# 1. All 4 regional maps exist & load cleanly
	for mp in [
		"res://assets/maps/region_antika.png",
		"res://assets/maps/region_rim.png",
		"res://assets/maps/region_stredovek.png",
		"res://assets/maps/region_prohibicia.png",
	]:
		_assert(ResourceLoader.exists(mp), "Map missing: " + mp)
		_assert(load(mp) != null, "Map failed to load: " + mp)

	# 2. All 20 opponents have unique 3D IDs + CharacterRig3D profiles
	var bt := BattleTable3DScript.new()
	root.add_child(bt)
	await process_frame
	var seen_chars: Dictionary = {}
	for eid in LialoCatalog.ERA_ORDER:
		for tier in range(4):
			var cid: String = str(bt.call("_resolve_opponent_character_25d_id", eid, tier))
			_assert(cid != "", "Empty char_id for %s_%d" % [eid, tier])
			_assert(not seen_chars.has(cid), "Duplicate char_id %s at %s_%d" % [cid, eid, tier])
			seen_chars[cid] = true
			_assert(CharacterRig3D.CHARACTER_3D_PROFILES.has(cid), "Missing CharacterRig3D profile: " + cid)
	_assert(seen_chars.size() == 20, "Expected 20 unique char IDs, got %d" % seen_chars.size())
	bt.queue_free()
	await process_frame

	# 3. 20 COMBAT_BARKS, 20 CHARACTER_VOICE_PROFILES, and 27 COMIC_ORDER scenes
	for eid in LialoCatalog.ERA_ORDER:
		for st_i in range(4):
			var bk := StoryData.get_combat_bark(eid, st_i, "intro", "en")
			var bk_cs := StoryData.get_combat_bark(eid, st_i, "combo", "cs")
			_assert(not bk.is_empty() and not bk_cs.is_empty(), "Missing COMBAT_BARKS for %s_%d" % [eid, st_i])
			_assert(StoryData.CHARACTER_VOICE_PROFILES.has("%s_%d" % [eid, st_i]), "Missing voice profile %s_%d" % [eid, st_i])
	_assert(StoryData.COMIC_ORDER.size() == 27, "Expected 27 comic scenes, got %d" % StoryData.COMIC_ORDER.size())
	for c_id in StoryData.COMIC_ORDER:
		var sc := StoryData.get_comic_scene(c_id)
		_assert(not sc.is_empty() and (sc.get("panels", []) as Array).size() >= 1, "Invalid comic scene: " + c_id)

	# 4. DownpourRoot city comic routing & BGM remix profiles
	var main_ps := load("res://scenes/main.tscn") as PackedScene
	_assert(main_ps != null, "Failed to load main.tscn")
	if main_ps != null:
		var app := main_ps.instantiate()
		root.add_child(app)
		await process_frame
		await process_frame
		_assert(str(app.call("_get_pre_battle_story_comic_id", "antika", 2, false)) == "COMIC_CITY_ALEXANDRIA", "antika st 2 comic mismatch")
		_assert(str(app.call("_get_pre_battle_story_comic_id", "rim", 2, false)) == "COMIC_CITY_LONDINIUM", "rim st 2 comic mismatch")
		_assert(str(app.call("_get_pre_battle_story_comic_id", "stredovek", 1, false)) == "COMIC_CITY_VENICE", "stredovek st 1 comic mismatch")
		_assert(str(app.call("_get_pre_battle_story_comic_id", "objavy", 2, false)) == "COMIC_CITY_HMS_PEARL", "objavy st 2 comic mismatch")
		_assert(str(app.call("_get_pre_battle_story_comic_id", "prohibicia", 2, false)) == "COMIC_CITY_ALCATRAZ", "prohibicia st 2 comic mismatch")

		var pitches: Array[float] = []
		for st_i in range(4):
			var rmx: Dictionary = app.call("_get_stage_bgm_remix_profile", "antika", st_i, st_i == 3)
			pitches.append(float(rmx.get("pitch", 0.0)))
		_assert(pitches[0] != pitches[1] and pitches[1] != pitches[2] and pitches[2] != pitches[3], "BGM remix pitches must differ across stages: %s" % str(pitches))

		app.active_region_era_id = "antika"
		app.music_enabled = true
		app._play_bgm("region", false)
		_assert(is_equal_approx(app.bgm_player.pitch_scale, 0.93), "Region BGM pitch should be 0.93, got %.2f" % app.bgm_player.pitch_scale)
		app._play_bgm("map", false)
		_assert(is_equal_approx(app.bgm_player.pitch_scale, 1.0), "Map BGM pitch should reset to 1.0")
		app.queue_free()
		await process_frame

	if _fails > 0:
		print("VERIFY_CAMPAIGN_G2 FAILED with %d errors" % _fails)
		quit(1)
	else:
		print("VERIFY_CAMPAIGN_G2 PASSED (maps, 20 True-3D opponents, 20 barks, 5 city comics & BGM remixes OK)")
		quit(0)
