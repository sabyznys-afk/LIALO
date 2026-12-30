extends SceneTree
## Comprehensive Verification Suite for LIALO Major Content Expansion (Milestone 1).
## Verifies:
##   1. All 13 Chapter 1 master-timeline campaigns registered & Vikings/Prehistory marked playable
##   2. Vikings 10 encounters + linear DAG route validation (0 cycles, 0 intersections, span >= 0.65)
##   3. New rules FJORD_RAID_TIDE & RUNESTONE_OATH + VIKING_JARL personality + 17 legacy rules preserved
##   4. New cards (SPEC_ERA_RUNE, SPEC_ERA_IVORY) & relics (REL_ERA_SUNSTONE, REL_ERA_BONE_TOTEM) + PNG art exist
##   5. 4 Norse characters registered in CharacterRig3D & CharacterMotionProfiles
##   6. Save Migration: legacy profile (no vikings key, rim cleared) preserves stredovek unlock & SAVE_SCHEMA_VERSION=3
##   7. LivingTableConfig (all 13 eras + act_vi + tavern, clearance invariant) & LivingTableDirector events/teardown
##   8. VikingCampaignWorldBuilder builds 3D fjord diorama cleanly with zero extra Light3Ds
##   9. BattleArenaEnvironment registers all 7 bespoke arenas + act_vi/unknown tavern fallback

const Catalog := preload("res://scripts/lialo_catalog.gd")
const Atlas := preload("res://scripts/campaign/campaign_encounter_atlas.gd")
const RulesEng := preload("res://scripts/core/encounter_rules_engine.gd")
const ScoreEng := preload("res://scripts/scoring_engine.gd")
const CharRig := preload("res://scripts/battle/character_rig_3d.gd")
const MotionProfiles := preload("res://scripts/battle/character_motion_profiles.gd")
const Geo := preload("res://scripts/world/geographic_locator.gd")
const LivingCfg := preload("res://scripts/battle/living_table_config.gd")
const LivingDir := preload("res://scripts/battle/living_table_director.gd")
const ArenaEnv := preload("res://scripts/battle/battle_arena_environment.gd")
const VikingBuilder := preload("res://scripts/world/viking_campaign_world_builder.gd")
const MusicDir := preload("res://scripts/core/music_director.gd")

var _checks: int = 0
var _fails: Array[String] = []


func _init() -> void:
	create_timer(90.0).timeout.connect(func() -> void:
		push_error("TIMEOUT: verify_major_expansion.gd exceeded 90s")
		quit(124)
	)
	call_deferred("_run")


func _assert(cond: bool, msg: String) -> void:
	_checks += 1
	if not cond:
		_fails.append(msg)
		push_error("FAIL: " + msg)
	else:
		print("PASS: " + msg)


func _run() -> void:
	# 1. Master timeline 13 campaigns
	var tl: Array[Dictionary] = Atlas.get_master_timeline("chapter_1")
	_assert(tl.size() == 13, "Chapter 1 master timeline has 13 campaigns (got %d)" % tl.size())
	var vik_tl := {}
	var prv_tl := {}
	for e in tl:
		if str(e.get("era_id", "")) == "vikings":
			vik_tl = e
		elif str(e.get("era_id", "")) == "pravek_ua":
			prv_tl = e
	_assert(str(vik_tl.get("status", "")) == "playable", "vikings status is 'playable' in master timeline")
	_assert(str(prv_tl.get("status", "")) == "playable", "pravek_ua status is 'playable' in master timeline")
	var geo_vik := Geo.get_region_spec("vikings")
	_assert(bool(geo_vik.get("playable", false)), "GeographicLocator marks vikings playable")
	_assert(FileAccess.file_exists("res://assets/maps/era_medallion_vikings.png"), "Viking medallion PNG exists on disk")

	# 2. Vikings 10 encounters & route DAG
	var v_encs := Atlas.get_era_encounters("vikings")
	_assert(v_encs.size() == 10, "vikings has 10 encounters (got %d)" % v_encs.size())
	var route_res := Atlas.validate_linear_route("vikings")
	_assert(bool(route_res.get("valid", false)), "vikings linear route valid: %s" % str(route_res))
	_assert(int(route_res.get("intersections", -1)) == 0, "vikings route has 0 intersections")
	_assert(float(route_res.get("start_to_end_span", 0.0)) >= 0.65, "vikings route span >= 0.65")

	# 3. Encounter rules: 17 legacy + 2 new = 19
	_assert(RulesEng.RULES_META.size() >= 19, "EncounterRulesEngine has >= 19 rules (got %d)" % RulesEng.RULES_META.size())
	_assert(RulesEng.RULES_META.has("FJORD_RAID_TIDE") and RulesEng.RULES_META.has("RUNESTONE_OATH"), "FJORD_RAID_TIDE and RUNESTONE_OATH registered")
	_assert(RulesEng.PERSONALITIES.has("VIKING_JARL"), "VIKING_JARL personality registered")
	var raid_res := RulesEng.evaluate_play_rules("FJORD_RAID_TIDE", [{"rank": "8", "suit": "ZELEN", "pts": 8}, {"rank": "8", "suit": "CERVEN", "pts": 8}], {"round_num": 1})
	_assert(int(raid_res.get("bonus_chips", 0)) == 22 and int(raid_res.get("gold_delta", 0)) == 5, "FJORD_RAID_TIDE rewards 2+ combo (+22 pts, +5 Fl)")
	var oath_odd := RulesEng.evaluate_play_rules("RUNESTONE_OATH", [{"rank": "7", "suit": "ZELEN", "pts": 7}], {"round_num": 1})
	_assert(int(oath_odd.get("bonus_chips", 0)) == 16 and int(oath_odd.get("player_shield_delta", 0)) == 1, "RUNESTONE_OATH odd round buffs 7/Leaves (+16 pts, +1 Shield)")
	var oath_even := RulesEng.evaluate_play_rules("RUNESTONE_OATH", [{"rank": "E", "suit": "CERVEN", "pts": 20}], {"round_num": 2})
	_assert(is_equal_approx(float(oath_even.get("score_mult", 1.0)), 1.25), "RUNESTONE_OATH even round surges Aces x1.25")

	# 4. New era Power Cards & Relics + art + ScoringEngine math
	for pc_id in ["SPEC_ERA_RUNE", "SPEC_ERA_IVORY"]:
		var pc := Catalog.get_power_card(pc_id)
		_assert(not pc.is_empty(), "%s exists in LialoCatalog" % pc_id)
		_assert(FileAccess.file_exists("res://assets/cards/" + str(pc.get("art_file", ""))), "%s card art PNG exists" % pc_id)
	for rel_id in ["REL_ERA_SUNSTONE", "REL_ERA_BONE_TOTEM"]:
		_assert(not Catalog.get_relic(rel_id).is_empty(), "%s exists in LialoCatalog" % rel_id)
	var rune_sc := ScoreEng.calculate_hand_score(
		[{"suit": "ZELEN", "rank": "PWR", "pts": 28, "power_id": "SPEC_ERA_RUNE", "edition": "KNIGHT"}],
		["REL_ERA_SUNSTONE"], [], {"active_suit": "ZELEN", "lang": "en"}
	)
	_assert(int(rune_sc.get("final_score", 0)) >= 40, "SPEC_ERA_RUNE + REL_ERA_SUNSTONE scores cleanly (got %d)" % int(rune_sc.get("final_score", 0)))
	var ivory_sc := ScoreEng.calculate_hand_score(
		[{"suit": "ZALUD", "rank": "PWR", "pts": 26, "power_id": "SPEC_ERA_IVORY", "edition": "KNIGHT"}, {"suit": "ZALUD", "rank": "8", "pts": 8, "edition": "NORMAL"}],
		["REL_ERA_BONE_TOTEM"], [], {"active_suit": "ZALUD", "lang": "en"}
	)
	_assert(int(ivory_sc.get("bonus_gold", 0)) >= 4, "SPEC_ERA_IVORY + REL_ERA_BONE_TOTEM grants >= 4 bonus gold (got %d)" % int(ivory_sc.get("bonus_gold", 0)))

	# 5. Viking character rigs & motion profiles
	for cid in ["vikings_bjorn", "vikings_skald_erik", "vikings_ulf_berserker", "vikings_astrid_jarl"]:
		_assert(CharRig.CHARACTER_3D_PROFILES.has(cid), "CharacterRig3D profile exists: %s" % cid)
		_assert(MotionProfiles.CHARACTER_ARCHETYPES.has(cid), "CharacterMotionProfiles archetype exists: %s" % cid)

	# 6. Legacy save migration compatibility (old save missing vikings, rim cleared)
	var legacy_prof: Dictionary = {
		"save_schema_version": 3,
		"era_cleared": {"pravek_ua": true, "antika": true, "rim": true, "stredovek": false, "objavy": false, "prohibicia": false},
		"era_stage": {"pravek_ua": 3, "antika": 3, "rim": 3, "stredovek": 1, "objavy": 0, "prohibicia": 0},
		"era_encounter_idx": {"pravek_ua": 4, "antika": 9, "rim": 9, "stredovek": 3, "objavy": 0, "prohibicia": 0},
		"completed_encounters": {"pravek_ua": [0, 1, 2, 3, 4], "antika": [0, 1, 2], "rim": [0], "stredovek": [0, 1, 2], "objavy": [], "prohibicia": []},
	}
	var mig := Catalog.sanitize_profile(legacy_prof)
	_assert(Catalog.SAVE_SCHEMA_VERSION == 3, "SAVE_SCHEMA_VERSION remains 3")
	_assert((mig.get("era_cleared", {}) as Dictionary).has("vikings"), "sanitize_profile initializes era_cleared.vikings")
	_assert((mig.get("era_encounter_idx", {}) as Dictionary).has("vikings"), "sanitize_profile initializes era_encounter_idx.vikings")
	_assert(Catalog.is_era_unlocked(mig, "vikings"), "clearing rim unlocks vikings")
	_assert(Catalog.is_era_unlocked(mig, "stredovek"), "legacy save with rim cleared keeps stredovek unlocked!")

	# 7. LivingTableConfig (13 eras + act_vi + tavern) & clearance invariants
	for eid in ["pravek_ua", "antika", "rim", "vikings", "stredovek", "inca", "objavy", "samurai", "pacific", "england_industrial", "prohibicia", "japan_1945", "usa_2027", "act_vi", "tavern"]:
		_assert(LivingCfg.has_theme(eid), "LivingTableConfig has theme: %s" % eid)
		var th := LivingCfg.get_theme(eid)
		for pd_v in (th.get("props", []) as Array):
			var pd := pd_v as Dictionary
			_assert(LivingCfg.check_prop_clearance(pd.get("pos", Vector3.ZERO)), "Prop %s/%s clears center & fixed anchors" % [eid, str(pd.get("id", ""))])

	# 8. LivingTableDirector runtime pooling, stage tiers, events, zero lights, cleanup
	var ltd := LivingDir.new()
	root.add_child(ltd)
	await process_frame
	for tier in [0, 1, 2, 3]:
		ltd.configure_era("vikings", tier, {}, true)
		var snap := ltd.get_state_snapshot()
		_assert(int(snap["active_prop_count"]) == tier + 1, "vikings stage tier %d activates %d props (got %d)" % [tier, tier + 1, int(snap["active_prop_count"])])
		_assert(int(snap["light_count"]) == 0, "LivingTableDirector spawns 0 Light3Ds")
	ltd.configure_era("objavy", 3, {}, true)
	ltd.react_to_event("suit_change")
	ltd.react_to_event("combo_slam")
	ltd.react_to_event("boss_phase_two")
	ltd.set_turn_owner(false)
	ltd.step(0.016, 1.0)
	var snap2 := ltd.get_state_snapshot()
	_assert(bool(snap2["boss_phase_two"]) and not bool(snap2["turn_is_player"]) and int(snap2["cached_eras"]) == 2, "LivingTableDirector pools 2 eras & tracks boss phase II / turn owner")
	ltd.cleanup()
	ltd.queue_free()
	await process_frame

	# 9. VikingCampaignWorldBuilder builds 3D fjord diorama cleanly
	var v_host := Node3D.new()
	var w_list: Array[Node3D] = []
	var dummy_pts: Array[Vector3] = []
	for pi in range(10):
		var px := lerpf(-24.0, 24.0, float(pi) / 9.0)
		dummy_pts.append(Vector3(px, VikingBuilder.sample_height(px, 0.0), 0.0))
	var vm := VikingBuilder.build_world(v_host, w_list, dummy_pts, func(_p: String) -> Node3D: return null, null)
	_assert(int(vm.get("longships", 0)) >= 3 and int(vm.get("runestones", 0)) >= 6 and int(vm.get("water_mesh_count", 0)) == 1, "VikingCampaignWorldBuilder populates longships/runestones/water")
	var v_lights := v_host.find_children("*", "Light3D", true, false)
	_assert(v_lights.is_empty(), "VikingCampaignWorldBuilder adds 0 extra Light3Ds")
	v_host.free()

	# 10. All 13 bespoke arenas + tavern fallback
	for eid in ["pravek_ua", "antika", "rim", "vikings", "stredovek", "inca", "objavy", "samurai", "pacific", "england_industrial", "prohibicia", "japan_1945", "usa_2027"]:
		var r := ArenaEnv.resolve_arena_id(eid)
		_assert(str(r["resolved"]) == eid and not bool(r["used_fallback"]), "Arena resolves %s -> %s" % [eid, eid])
	var r_a6 := ArenaEnv.resolve_arena_id("act_vi")
	_assert(str(r_a6["resolved"]) == "tavern" and not bool(r_a6["used_fallback"]), "act_vi intentionally uses tavern")
	var r_unk := ArenaEnv.resolve_arena_id("does_not_exist_999")
	_assert(str(r_unk["resolved"]) == "tavern" and bool(r_unk["used_fallback"]), "unknown era safely falls back to tavern")

	# 10b. All 6 expansion campaigns (inca, samurai, pacific, england_industrial, japan_1945, usa_2027) playable w/ 10 unique encounters, 0 route intersections & all 5 objective types
	var exp_builder := preload("res://scripts/world/expansion_campaign_world_builders.gd")
	for eid in ["inca", "samurai", "pacific", "england_industrial", "japan_1945", "usa_2027"]:
		var gspec := Geo.get_region_spec(eid)
		_assert(bool(gspec.get("playable", false)), "GeographicLocator marks %s playable" % eid)
		var encs := Atlas.get_era_encounters(eid)
		_assert(encs.size() == 10, "%s has 10 encounters (got %d)" % [eid, encs.size()])
		var er := Atlas.validate_linear_route(eid)
		_assert(bool(er.get("valid", false)), "%s linear route valid: %s" % [eid, str(er)])
		_assert(int(er.get("intersections", -1)) == 0, "%s route has 0 intersections" % eid)
		_assert(float(er.get("start_to_end_span", 0.0)) >= 0.65, "%s route span >= 0.65" % eid)
		var objs := {}
		var seen_ids := {}
		for enc_v in encs:
			var ed := enc_v as Dictionary
			seen_ids[str(ed.get("id", ""))] = true
			objs[str(ed.get("objective_type", ""))] = true
		_assert(seen_ids.size() == 10, "%s has 10 unique encounter IDs" % eid)
		_assert(objs.size() == 5, "%s represents all 5 objective types (got %d)" % [eid, objs.size()])
		var e_host := Node3D.new()
		var ew: Array[Node3D] = []
		var e_pts: Array[Vector3] = []
		for pi in range(10):
			var px := lerpf(-24.0, 24.0, float(pi) / 9.0)
			e_pts.append(Vector3(px, exp_builder.sample_height(eid, px, 0.0), 0.0))
		var em := exp_builder.build_world(eid, e_host, ew, e_pts, func(_p: String) -> Node3D: return null, null, null)
		_assert(int(em.get("landmarks", 0)) == 10, "%s world builder spawns 10 landmarks (got %d)" % [eid, int(em.get("landmarks", 0))])
		_assert(e_host.find_children("*", "Light3D", true, false).is_empty(), "%s world builder adds 0 extra Light3Ds" % eid)
		e_host.free()
		# Sequential 0..9 unlock simulation + save/load roundtrip check (unlock prerequisite era first)
		var sim_prof := Catalog.get_default_profile()
		for pre_era in ["pravek_ua", "antika", "rim", "vikings", "stredovek", "objavy", "prohibicia", "samurai", "japan_1945"]:
			sim_prof["era_cleared"][pre_era] = true
		for st_i in range(10):
			_assert(Atlas.is_encounter_unlocked(sim_prof, eid, st_i), "%s enc %d reachable sequentially" % [eid, st_i])
			var comp: Array = sim_prof["completed_encounters"].get(eid, []).duplicate()
			if not (st_i in comp):
				comp.append(st_i)
			sim_prof["completed_encounters"][eid] = comp
			sim_prof["era_encounter_idx"][eid] = mini(9, st_i + 1)
		var sim_san := Catalog.sanitize_profile(sim_prof)
		_assert((sim_san["completed_encounters"].get(eid, []) as Array).size() == 10, "%s save/sanitize retains all 10 completed encounters" % eid)

	# 10c. All 13 playable eras have explicit ERA_TERRAIN_PALETTES entries (zero silent stredovek fallback)
	# and Vikings snowcap 'high' luminance stays <= 0.65 (prevents overhead glare blowout).
	var diorama_cls := preload("res://scripts/ui/regional_env_diorama_25d.gd")
	var palettes: Dictionary = diorama_cls.ERA_TERRAIN_PALETTES
	var hud_cls := preload("res://scripts/ui/campaign_hud_common.gd")
	for pe in ["pravek_ua", "antika", "rim", "vikings", "stredovek", "inca", "objavy", "samurai", "pacific", "england_industrial", "prohibicia", "japan_1945", "usa_2027"]:
		_assert(palettes.has(pe), "ERA_TERRAIN_PALETTES has explicit entry for %s" % pe)
		_assert(hud_cls.ERA_TITLES.has(pe), "CampaignHudCommon.ERA_TITLES has clean title for %s" % pe)
	var v_hi: Color = (palettes["vikings"] as Dictionary)["high"]
	var v_lum := v_hi.r * 0.299 + v_hi.g * 0.587 + v_hi.b * 0.114
	_assert(v_lum <= 0.65, "Vikings snow high-elevation luminance <= 0.65 (got %.3f)" % v_lum)

	# 11. MusicDirector has Vikings route & valid audio files
	var md := MusicDir.new()
	var vik_key := md.select_region_map_key("vikings", true)
	_assert(vik_key == "era_vikings", "MusicDirector resolves vikings map key -> era_vikings")
	var bgm_map := md.get_verified_bgm_map()
	_assert(FileAccess.file_exists(str(bgm_map.get("era_vikings", ""))), "era_vikings BGM file exists on disk")

	if _fails.is_empty():
		print("VERIFY_MAJOR_EXPANSION_PASS checks=%d" % _checks)
		quit(0)
	else:
		print("VERIFY_MAJOR_EXPANSION_FAIL fails=%d/%d" % [_fails.size(), _checks])
		quit(1)
