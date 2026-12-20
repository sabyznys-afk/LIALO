extends SceneTree
## Phase 3 Verification Suite: Lore Correction, World Polish, Comic Artwork Animations,
## Direct Dev Unlock, Compact Header, Calm Wind, Ambient Wildlife, Waterfall/Bridge,
## Loading Screen Branding, and Battle HUD Veto/Help Restoration.

const StoryData := preload("res://scripts/campaign/campaign_story_data.gd")
const Catalog := preload("res://scripts/lialo_catalog.gd")
const EncounterAtlas := preload("res://scripts/campaign/campaign_encounter_atlas.gd")
const ComicPlayer := preload("res://scripts/ui/comic_cutscene_player.gd")
const RegionalEnvDiorama := preload("res://scripts/ui/regional_env_diorama_25d.gd")
const RegionalMap := preload("res://scripts/ui/regional_map_25d.gd")
const CampaignHud := preload("res://scripts/ui/campaign_hud_common.gd")
const LoadingScreen := preload("res://scripts/ui/snake_loading_screen.gd")
const BattleTable := preload("res://scripts/battle_table_3d.gd")

var _pass := 0
var _fail := 0


func _check(cond: bool, label: String) -> void:
	if cond:
		_pass += 1
		print("PASS: ", label)
	else:
		_fail += 1
		push_error("FAIL: " + label)
		print("FAIL: ", label)


func _init() -> void:
	create_timer(60.0).timeout.connect(func() -> void:
		print("FAIL: verify_phase3_polish timed out (60s)")
		quit(124)
	)
	call_deferred("_run")


func _has_collision_child(node: Node) -> bool:
	if node is CollisionShape3D or node is StaticBody3D or node is CharacterBody3D or node is Area3D:
		return true
	for ch in node.get_children():
		if _has_collision_child(ch):
			return true
	return false


func _find_node_by_name_substr(node: Node, substr: String) -> Node:
	if substr.to_lower() in node.name.to_lower():
		return node
	for ch in node.get_children():
		var found := _find_node_by_name_substr(ch, substr)
		if found != null:
			return found
	return null


func _run() -> void:
	var dev_unlock_env := (OS.get_environment("LIALO_DEV_UNLOCK_CAMPAIGNS").strip_edges() == "1")
	print("=== verify_phase3_polish (dev_unlock_env=%s) ===" % str(dev_unlock_env))

	# 1. Lore canon doc & zero banned contradictions in COMIC_GLOBAL_OPENING
	_check(FileAccess.file_exists("res://docs/story/LIALO_LORE_CANON.md"), "LIALO_LORE_CANON.md exists")
	var banned := ["2027", "hidden lab", "bunker", "apocalypse", "find your way home", "return home", "stranded"]
	var opening: Dictionary = StoryData.COMIC_SCENES.get("COMIC_GLOBAL_OPENING", {})
	var panels: Array = opening.get("panels", [])
	_check(panels.size() == 8, "COMIC_GLOBAL_OPENING has 8 panels")
	for i in range(panels.size()):
		var p: Dictionary = panels[i]
		var txt := (str(p.get("caption_en", "")) + " " + str(p.get("caption_cs", ""))).to_lower()
		for b in banned:
			_check(not (b in txt), "p%d contains no banned lore phrase '%s'" % [i + 1, b])
		_check(float(p.get("dur", 0.0)) >= 5.7, "p%d dur >= 5.7s (%.2f)" % [i + 1, float(p.get("dur", 0.0))])

	# 2. Observatory-Temple & physical Time Machine art assets exist & load
	for pth in [
		"res://assets/story/design/time_machine_observatory_ref.png",
		"res://assets/story/comics/COMIC_GLOBAL_OPENING/p3_composite.png",
		"res://assets/story/comics/COMIC_GLOBAL_OPENING/p4_composite.png",
		"res://assets/story/comics/COMIC_GLOBAL_OPENING/p5_composite.png",
	]:
		_check(FileAccess.file_exists(pth), "art exists: %s" % pth)
		var tex := ResourceLoader.load(pth) as Texture2D
		_check(tex != null, "art loads cleanly: %s" % pth)

	# 3. Artwork-integrated comic animation assets + typography + no Next/Back hints
	for pth in [
		"res://assets/story/comics/COMIC_GLOBAL_OPENING/anim_layers/p6_clean_bg.png",
		"res://assets/story/comics/COMIC_GLOBAL_OPENING/anim_layers/p6_anim_comet_0.png",
		"res://assets/story/comics/COMIC_GLOBAL_OPENING/anim_layers/p6_anim_comet_1.png",
		"res://assets/story/comics/COMIC_GLOBAL_OPENING/anim_layers/p6_anim_comet_2.png",
		"res://assets/story/comics/COMIC_GLOBAL_OPENING/anim_layers/p6_comets_meta.json",
	]:
		_check(FileAccess.file_exists(pth), "anim layer exists: %s" % pth)
	var cp := ComicPlayer.new()
	root.add_child(cp)
	await process_frame
	cp.play_scene("COMIC_GLOBAL_OPENING", "en", true, false, false)
	await process_frame
	var cap_lbl := cp.get("_cinema_cap_lbl") as Label
	var hint_lbl := cp.get("_cinema_hint_lbl") as Label
	_check(cap_lbl != null and cap_lbl.get_theme_font_size("font_size") >= 26, "comic caption font size >= 26")
	_check(hint_lbl != null and hint_lbl.visible == false, "comic Next/Back hint hidden in fullscreen cinema")
	_check((cp.get("_cinema_comet_items") as Array).size() == 3, "p6 comet sprites attached == 3")
	cp.stop_scene()
	cp.queue_free()

	# 4. Direct developer unlock (fresh isolated profile, zero mutation)
	var fresh_prof := {
		"gold": 0,
		"era_cleared": {},
		"era_encounter_idx": {},
		"seen_comics": [],
	}
	var snap_before := JSON.stringify(fresh_prof)
	var rmap := RegionalMap.new()
	rmap.size = Vector2(1366, 768)
	root.add_child(rmap)
	await process_frame
	for eid in ["pravek_ua", "antika", "rim"]:
		var era_open := Catalog.is_demo_era_unlocked(fresh_prof, eid)
		if dev_unlock_env:
			_check(era_open == true, "[DEV ON] is_demo_era_unlocked(%s) == true on fresh save" % eid)
		elif eid == "pravek_ua":
			_check(era_open == true, "[DEV OFF] pravek_ua unlocked on fresh save")
		else:
			_check(era_open == false, "[DEV OFF] %s stays locked on fresh save" % eid)
		var encs := EncounterAtlas.get_era_encounters(eid)
		rmap.open_region(eid, fresh_prof, "en")
		await process_frame
		for idx in range(encs.size()):
			var e_open := EncounterAtlas.is_encounter_unlocked(fresh_prof, eid, idx)
			var s_open := bool(rmap.call("_is_stage_playable", idx))
			if dev_unlock_env:
				_check(e_open == true, "[DEV ON] is_encounter_unlocked(%s, %d) == true" % [eid, idx])
				_check(s_open == true, "[DEV ON] _is_stage_playable(%s, %d) == true" % [eid, idx])
			elif idx == 0 and eid == "pravek_ua":
				_check(e_open == true, "[DEV OFF] pravek_ua stop 0 playable")
			elif idx >= 1:
				_check(e_open == false, "[DEV OFF] %s stop %d stays locked" % [eid, idx])
	_check(JSON.stringify(fresh_prof) == snap_before, "fresh profile NOT mutated by unlock checks")

	# 5. Compact campaign map header (transparent top bar + RegionTitlePill)
	var hud := rmap.get_node_or_null("CampaignHudCommon") as CampaignHud
	if hud == null:
		hud = _find_node_by_name_substr(rmap, "CampaignHud") as CampaignHud
	_check(hud != null, "RegionalMap25D has CampaignHudCommon")
	if hud != null:
		var top_bar := hud.get("_top_bar") as PanelContainer
		if top_bar != null:
			var sb := top_bar.get_theme_stylebox("panel")
			_check(sb is StyleBoxEmpty, "minimal top_bar uses transparent StyleBoxEmpty")
		var pill := _find_node_by_name_substr(hud, "RegionTitlePill")
		_check(pill != null, "compact RegionTitlePill present")

	# 6. Calm foliage wind shader (cubic root lock + lateral clamp)
	var wind_src := FileAccess.get_file_as_string("res://shaders/campaign_foliage_wind.gdshader")
	_check("h_norm * h_norm * h_norm" in wind_src or "pow(" in wind_src, "wind shader uses cubic root lock")
	_check("clamp(" in wind_src, "wind shader clamps lateral sway")

	# 7. Subtle ambient wildlife across all 3 demo eras (zero collision) & 8. Prehistoric waterfall/bridge & 9. Rome <= 10 buildings
	var diorama := rmap.get_node_or_null("TopDownEnvDiorama25D") as RegionalEnvDiorama
	_check(diorama != null, "TopDownEnvDiorama25D exists")
	if diorama != null:
		for eid in ["pravek_ua", "antika", "rim"]:
			diorama.set_era(eid, EncounterAtlas.get_era_encounters(eid))
			await process_frame
			var wl: Array = diorama.get("_wildlife_actors")
			_check(wl.size() >= 5, "%s spawns >= 5 ambient wildlife actors (got %d)" % [eid, wl.size()])
			var has_col := false
			for item in wl:
				var wn: Node = (item as Dictionary).get("node", null) as Node
				if wn != null and _has_collision_child(wn):
					has_col = true
			_check(not has_col, "%s ambient wildlife has zero collision shapes" % eid)
			if eid == "pravek_ua":
				var wf := _find_node_by_name_substr(diorama, "Waterfall")
				var br := _find_node_by_name_substr(diorama, "PrehistoricTimberBridge")
				_check(wf != null, "pravek_ua has waterfall node")
				_check(br != null, "pravek_ua has PrehistoricTimberBridge")
			if eid == "rim":
				var m: Dictionary = diorama.get_world_metrics()
				var sa: Dictionary = m.get("spawned_archetypes", {})
				var tot := 0
				for k in sa.keys():
					tot += int(sa[k])
				_check(sa.size() >= 8 and sa.size() <= 10 and tot <= 10, "rim intentional landmarks <= 10 (unique=%d total=%d)" % [sa.size(), tot])

	rmap.queue_free()

	# 10. Loading screen uses real LIALO branding logo
	var ls_src := FileAccess.get_file_as_string("res://scripts/ui/snake_loading_screen.gd")
	_check("lialo_logo_miniature.png" in ls_src, "SnakeLoadingScreen references lialo_logo_miniature.png")
	_check(ResourceLoader.exists("res://assets/ui/lialo_logo_miniature.png"), "lialo_logo_miniature.png exists")

	# 11. BattleTable3D Veto panel repositioned beneath YOUR TURN & ? button restored + How to Play
	var bt_src := FileAccess.get_file_as_string("res://scripts/battle_table_3d.gd")
	_check("veto_standalone_panel.anchor_top = 1.0" in bt_src, "veto_standalone_panel anchored bottom-left")
	_check("veto_standalone_panel.offset_top = -54" in bt_src, "veto_standalone_panel positioned directly below YOUR TURN")
	_check(not ("veto_standalone_panel.position = Vector2(372" in bt_src), "old mid-left veto floating pos removed")
	_check("DrawerOptionsBtn" in bt_src, "Settings & Options entry added inside ? drawer")
	_check("card_guide_btn.pressed.connect(func():\n\t\temit_signal(\"play_sfx_requested\", \"ui_click\")\n\t\t_toggle_bottom_right_drawer()" in bt_src, "? button reconnected to Actions & Help drawer")
	_check("HOW TO PLAY" in bt_src, "How to Play section restored in Card Guide modal")

	print("PHASE3_POLISH_VERIFY: passed=%d failed=%d dev_unlock=%s" % [_pass, _fail, str(dev_unlock_env)])
	quit(0 if _fail == 0 else 1)
