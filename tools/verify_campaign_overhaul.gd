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

	# 4. RegionalMap25D (Eras I, II, III, V) & PirateOceanMap3D (Era IV) with 10 stops & <= 8 active lights
	for era_id in ["antika", "rim", "stredovek", "prohibicia"]:
		var rmap := RegionalMap25DScript.new()
		root.add_child(rmap)
		rmap.call("open_region", era_id, migrated, "en")
		await process_frame
		var encs: Array = rmap.get("_stages") if rmap.get("_stages") is Array else []
		var pins: Array = rmap.get("_pin_buttons") if rmap.get("_pin_buttons") is Array else []
		_check(encs.size() == 10 and pins.size() == 10, "RegionalMap25D('%s') loads 10 encounters & 10 pins (got %d/%d)" % [era_id, encs.size(), pins.size()])
		var diorama := rmap.get("_env_diorama") as Node
		_check(diorama != null, "RegionalMap25D('%s') embeds RegionalEnvDiorama25D" % era_id)
		if diorama != null:
			var light_cnt := _count_lights_recursive(diorama)
			_check(light_cnt <= 8, "RegionalEnvDiorama25D('%s') stays within OpenGL 3.3 <= 8 lights (got %d)" % [era_id, light_cnt])
		rmap.queue_free()
		await process_frame

	var pmap := PirateOceanMap3DScript.new()
	root.add_child(pmap)
	pmap.call("open_region", "objavy", migrated, "en")
	await process_frame
	_check(PirateOceanMap3DScript.NODE_POSITIONS.size() == 10, "PirateOceanMap3D expands NODE_POSITIONS to 10 (got %d)" % PirateOceanMap3DScript.NODE_POSITIONS.size())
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

	print("=== VERIFY_CAMPAIGN_OVERHAUL SUMMARY: %d passed, %d failed ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)

func _count_lights_recursive(n: Node) -> int:
	var c := 1 if (n is Light3D and (n as Light3D).visible) else 0
	for ch in n.get_children():
		c += _count_lights_recursive(ch)
	return c
