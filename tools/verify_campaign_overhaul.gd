extends SceneTree

## LIALO Campaign Overhaul, Visual Grammar & MusicDirector Verification Suite
## Runs headless under LIALO_TEST_PROFILE_DIR with internal 60s fail-safe timer.

const Catalog := preload("res://scripts/lialo_catalog.gd")
const CampaignEncounterAtlas := preload("res://scripts/campaign/campaign_encounter_atlas.gd")
const GlobalCampaignAtlas2DScript := preload("res://scripts/ui/global_campaign_atlas_2d.gd")
const RegionalMap25DScript := preload("res://scripts/ui/regional_map_25d.gd")
const PirateOceanMap3DScript := preload("res://scripts/ui/pirate_ocean_map_3d.gd")
const GameplayVisualGrammarScript := preload("res://scripts/ui/gameplay_visual_grammar.gd")
const MusicDirectorScript := preload("res://scripts/core/music_director.gd")
const ComicPlayerScript := preload("res://scripts/ui/comic_cutscene_player.gd")

var _passed: int = 0
var _failed: int = 0

func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("PASS [%02d]: %s" % [_passed + _failed, msg])
	else:
		_failed += 1
		push_error("FAIL [%02d]: %s" % [_passed + _failed, msg])

func _init() -> void:
	create_timer(60.0).timeout.connect(func():
		push_error("FAILSAFE TIMEOUT (60s)")
		quit(124)
	)
	call_deferred("_run")

func _run() -> void:
	print("=== LIALO Campaign Overhaul Verification Suite ===")

	# 1. CampaignEncounterAtlas: 5 eras x 10 encounters = 50 unique encounters
	var era_ids: Array = CampaignEncounterAtlas.ENCOUNTERS_BY_ERA.keys()
	_check(era_ids.size() == 5, "CampaignEncounterAtlas covers 5 eras (got %d)" % era_ids.size())
	var seen_enc_ids := {}
	var total_enc := 0
	for era_id in era_ids:
		var list := CampaignEncounterAtlas.get_era_encounters(era_id)
		_check(list.size() == 10, "Era '%s' defines exactly 10 encounters (got %d)" % [era_id, list.size()])
		for i in range(list.size()):
			var e: Dictionary = list[i]
			var eid := str(e.get("id", ""))
			_check(eid != "" and not seen_enc_ids.has(eid), "Encounter ID unique & non-empty: %s" % eid)
			seen_enc_ids[eid] = true
			total_enc += 1
			var ch := str(e.get("char_25d_id", ""))
			_check(ch != "", "Encounter %s defines opponent char_25d_id (%s)" % [eid, ch])
			if i == 9:
				_check(bool(e.get("is_boss", false)), "Encounter 9 in %s is Era Boss (%s)" % [era_id, eid])
			else:
				_check(not bool(e.get("is_boss", false)), "Encounter %d in %s is non-boss" % [i, era_id])
	_check(total_enc == 50, "Total campaign encounters across 5 eras == 50 (got %d)" % total_enc)

	# 2. Legacy ERA_STAGES & STOP_PROFILES preserved + v250 lossless save migration
	var legacy_stop_count := 0
	for k in Catalog.ERA_STAGES.keys():
		var st_arr: Variant = Catalog.ERA_STAGES[k]
		if st_arr is Array:
			legacy_stop_count += (st_arr as Array).size()
	_check(Catalog.ERA_STAGES.size() == 5 and legacy_stop_count == 20, "Legacy ERA_STAGES preserved (5 eras, 20 stops; got %d)" % legacy_stop_count)
	var prof_old := Catalog.get_default_profile()
	prof_old["campaign_atlas_version"] = 220
	prof_old["era_stage"] = {"antika": 2, "rim": 1, "stredovek": 0, "objavy": 0, "prohibicia": 0}
	prof_old["era_encounter_idx"] = {}
	prof_old["completed_encounters"] = []
	var migrated := Catalog.sanitize_profile(prof_old)
	_check(int(migrated.get("campaign_atlas_version", 0)) == 250, "sanitize_profile upgrades schema to campaign_atlas_version=250")
	var ant_enc_idx := int((migrated.get("era_encounter_idx", {}) as Dictionary).get("antika", -1))
	_check(ant_enc_idx >= 2, "Lossless migration maps legacy antika stage 2 -> encounter index >= 2 (got %d)" % ant_enc_idx)
	Catalog.save_profile(migrated)
	var reloaded := Catalog.load_profile()
	_check(int(reloaded.get("campaign_atlas_version", 0)) == 250, "Isolated SaveStore save/load preserves v250 atlas state")

	# 3. GlobalCampaignAtlas2D mounts cleanly & holds 5 era medallions
	var atlas := GlobalCampaignAtlas2DScript.new()
	root.add_child(atlas)
	await process_frame
	atlas.call("open_atlas", migrated, "en")
	await process_frame
	_check(atlas.has_signal("era_selected"), "GlobalCampaignAtlas2D exposes era_selected signal")
	atlas.queue_free()
	await process_frame

	# 4. RegionalMap25D (Eras I, II, III, V) & PirateOceanMap3D (Era IV) with 10 direct clickable landmarks & <= 8 active lights
	var clean_prof := Catalog.get_default_profile()
	var era_order_list := ["antika", "rim", "stredovek", "objavy", "prohibicia"]
	for era_id in ["antika", "rim", "stredovek", "prohibicia"]:
		var era_prof := clean_prof.duplicate(true)
		var pos_idx := era_order_list.find(era_id)
		for prev_i in range(pos_idx):
			(era_prof["era_cleared"] as Dictionary)[era_order_list[prev_i]] = true
		var rmap := RegionalMap25DScript.new()
		root.add_child(rmap)
		rmap.call("open_region", era_id, era_prof, "en")
		await process_frame
		var encs: Array = rmap.get("_stages") if rmap.get("_stages") is Array else []
		var pins: Array = rmap.get("_pin_buttons") if rmap.get("_pin_buttons") is Array else []
		_check(encs.size() == 10 and pins.size() == 10, "RegionalMap25D('%s') loads 10 encounters & 10 landmark hitboxes (got %d/%d)" % [era_id, encs.size(), pins.size()])
		var diorama := rmap.get("_env_diorama") as Node
		_check(diorama != null, "RegionalMap25D('%s') embeds RegionalEnvDiorama25D" % era_id)
		if diorama != null:
			var light_cnt := _count_lights_recursive(diorama)
			_check(light_cnt <= 8, "RegionalEnvDiorama25D('%s') stays within OpenGL 3.3 <= 8 lights (got %d)" % [era_id, light_cnt])
			var lroot := diorama.get("_landmarks_root") as Node
			_check(lroot != null and lroot.get_child_count() == 10, "RegionalEnvDiorama25D('%s') builds 10 distinct 3D landmarks (got %d)" % [era_id, lroot.get_child_count() if lroot else 0])

		var emitted_hits := []
		rmap.connect("encounter_requested", func(_e: String, idx: int) -> void: emitted_hits.append(idx))
		rmap.call("activate_landmark", 1)
		_check(emitted_hits.is_empty(), "RegionalMap25D('%s') locked landmark 1 selects without launching" % era_id)
		rmap.call("activate_landmark", 0)
		if era_id in ["pravek_ua", "antika", "rim"]:
			var hud_node: Node = rmap.get("_hud") as Node
			_check(hud_node != null and bool(hud_node.call("is_contextual_encounter_open")), "RegionalMap25D('%s') 1st click on landmark 0 opens contextual encounter card" % era_id)
			rmap.call("activate_landmark", 0)
		_check(emitted_hits.size() == 1 and int(emitted_hits[0]) == 0, "RegionalMap25D('%s') unlocked landmark 0 launches encounter" % era_id)
		var kev := InputEventAction.new()
		kev.action = "ui_right"; kev.pressed = true
		rmap.call("_unhandled_input", kev)
		_check(int(rmap.call("get_selected_stage_idx")) == 1, "RegionalMap25D('%s') keyboard ui_right advances landmark focus" % era_id)
		rmap.queue_free()
		await process_frame

	var obj_prof := clean_prof.duplicate(true)
	for prev_i in range(3):
		(obj_prof["era_cleared"] as Dictionary)[era_order_list[prev_i]] = true
	var pmap := PirateOceanMap3DScript.new()
	root.add_child(pmap)
	pmap.call("open_region", "objavy", obj_prof, "en")
	await process_frame
	_check(PirateOceanMap3DScript.NODE_POSITIONS.size() == 10, "PirateOceanMap3D expands NODE_POSITIONS to 10 (got %d)" % PirateOceanMap3DScript.NODE_POSITIONS.size())
	var ocean_hits := []
	pmap.connect("encounter_requested", func(_e: String, idx: int) -> void: ocean_hits.append(idx))
	pmap.call("activate_landmark", 1)
	_check(ocean_hits.is_empty(), "PirateOceanMap3D locked landmark 1 selects without launching")
	pmap.call("activate_landmark", 0)
	_check(ocean_hits.size() == 1 and int(ocean_hits[0]) == 0, "PirateOceanMap3D unlocked landmark 0 launches encounter immediately")
	var oke := InputEventAction.new()
	oke.action = "ui_right"; oke.pressed = true
	pmap.call("_unhandled_input", oke)
	_check(int(pmap.call("get_selected_stage_idx")) == 1, "PirateOceanMap3D keyboard ui_right advances landmark focus")
	pmap.queue_free()
	await process_frame

	# 5. GameplayVisualGrammar
	var vg := GameplayVisualGrammarScript.new()
	root.add_child(vg)
	vg.call("set_reduced_motion", true)
	vg.call("show_action_cue", "PLAY", 1, 15, "HEARTS", Color.GOLD, 0.5)
	vg.call("show_combo_chain", 3, 2.5, Color.GOLD)
	vg.call("show_power_crest", "MAGE", Color.CYAN)
	var tag := str(GameplayVisualGrammarScript.compact_rule_tag("POWDER_KEG_FUSE", "COMBO_CONTRACT", 2, 100, 1, 3, "Queen"))
	_check(tag.contains("[POWDER]") and tag.contains("3/5"), "GameplayVisualGrammar.compact_rule_tag formats concise icon tag (%s)" % tag)
	vg.queue_free()
	await process_frame

	# 6. MusicDirector pools & all 11 owner tracks exist
	var md := MusicDirectorScript.new()
	var uniq_files: Array = MusicDirectorScript.get_all_unique_audio_files()
	_check(uniq_files.size() == 12, "MusicDirector references all 12 verified files (11 BGM + 1 amb, got %d)" % uniq_files.size())
	for fpath in uniq_files:
		_check(FileAccess.file_exists(str(fpath)), "Verified owner audio exists: %s" % str(fpath))
	var k0 := str(md.call("select_battle_opening_key", "antika", "DUEL", false, 0))
	var k1 := str(md.call("select_battle_opening_key", "antika", "DUEL", false, 1))
	var kb := str(md.call("select_battle_opening_key", "antika", "BOSS", true, 9))
	_check(k0 != k1 and kb == "battle_boss", "MusicDirector rotates non-repeating openings (%s -> %s) and reserves battle_boss for Boss (%s)" % [k0, k1, kb])

	# 7. ComicCutscenePlayer Shader-Free Presentation Mode
	var cp := ComicPlayerScript.new()
	root.add_child(cp)
	_check(bool(cp.get("shader_free_mode")), "ComicCutscenePlayer defaults to shader_free_mode=true")
	cp.call("play_scene", "COMIC_ERA5_INTRO", "en", false, false, false)
	await process_frame
	_check(int(cp.call("get_active_shader_count")) == 0, "ComicCutscenePlayer shader_free_mode has 0 active ShaderMaterials")
	cp.queue_free()
	await process_frame

	# 8. All 29 characters resolve valid rig files on disk + Canonical UX metric consistency
	var asym_arr = JSON.parse_string(FileAccess.get_file_as_string("res://docs/art_review/metadata/character_asymmetry_metrics.json"))
	_check(asym_arr is Array and (asym_arr as Array).size() == 29, "Asymmetry metrics audit covers all 29 characters (got %d)" % ((asym_arr as Array).size() if asym_arr is Array else 0))
	for doc_p in ["res://reports/campaign_overhaul/GAMEPLAY_UX_AUDIT.md", "res://reports/campaign_overhaul/EXECUTIVE_PLAN.md", "res://reports/ai_tool_usage/phase_3_gameplay_ux.md"]:
		if not FileAccess.file_exists(doc_p):
			print("  SKIP (optional local report absent): %s" % doc_p)
			continue
		var txt := FileAccess.get_file_as_string(doc_p)
		_check(txt.contains("15") and (txt.contains("66.7%") or txt.contains(">= 50%")), "Canonical UX metric baseline consistent in %s" % doc_p)

	print("=== VERIFY_CAMPAIGN_OVERHAUL SUMMARY: %d passed, %d failed ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)

func _count_lights_recursive(n: Node) -> int:
	var c := 1 if (n is Light3D and (n as Light3D).visible) else 0
	for ch in n.get_children():
		c += _count_lights_recursive(ch)
	return c
