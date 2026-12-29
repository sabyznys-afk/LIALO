extends SceneTree
## Milestone 2 Visual Parity, Krea-3D Character GLBs, 13 Arenas & Living Table 2.0 Verifier.

const Catalog := preload("res://scripts/lialo_catalog.gd")
const CharRig := preload("res://scripts/battle/character_rig_3d.gd")
const MotionProfiles := preload("res://scripts/battle/character_motion_profiles.gd")
const LivingCfg := preload("res://scripts/battle/living_table_config.gd")
const LivingDir := preload("res://scripts/battle/living_table_director.gd")
const ArenaEnv := preload("res://scripts/battle/battle_arena_environment.gd")
const WagerBuilder := preload("res://scripts/battle/era_wager_anchor_builder.gd")

const ALL_13_ERAS := [
	"pravek_ua", "antika", "rim", "vikings", "stredovek",
	"inca", "objavy", "samurai", "pacific", "england_industrial",
	"prohibicia", "japan_1945", "usa_2027"
]

const REQUIRED_M2_GLBS := [
	"vikings_astrid_jarl", "vikings_bjorn", "vikings_ulf_berserker", "vikings_skald_erik",
	"stredovek_karel", "stredovek_bohus", "objavy_anne_bonny", "prohibicia_capone",
	"antika_hypatia", "inca_yupanqui", "samurai_kageyama", "usa_2027_horologist",
	"pacific_tama", "england_engineer", "japan_1945_keeper",
]

var _checks: int = 0
var _fails: Array[String] = []


func _init() -> void:
	create_timer(90.0).timeout.connect(func() -> void:
		push_error("TIMEOUT: verify_milestone2_parity.gd exceeded 90s")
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
	# 1. All 12 new Krea-3D PBR GLBs exist & meet size budget
	for cid in REQUIRED_M2_GLBS:
		var path := "res://assets/models/opponents/%s.glb" % cid
		_assert(FileAccess.file_exists(path), "M2 Krea GLB exists: %s" % path)
		if FileAccess.file_exists(path):
			var fa := FileAccess.open(path, FileAccess.READ)
			var kb := float(fa.get_length()) / 1024.0 if fa != null else 0.0
			if fa != null:
				fa.close()
			_assert(kb >= 800.0 and kb <= 7500.0, "M2 GLB %s size in PBR budget (%.1f KB)" % [cid, kb])
		var prof := CharRig.get_profile(cid)
		_assert(bool(prof.get("preserve_pbr_textures", false)), "%s uses preserve_pbr_textures=true" % cid)
		_assert(str(prof.get("model_glb", "")) == path, "%s points to its own bespoke GLB" % cid)
		_assert(MotionProfiles.CHARACTER_ARCHETYPES.has(cid), "%s has motion archetype" % cid)

	# 2. All 13 eras have default rig profiles, bespoke arenas, and 4 Living Table 2.0 props
	for eid in ALL_13_ERAS:
		_assert(CharRig.ERA_DEFAULT_PROFILE.has(eid), "ERA_DEFAULT_PROFILE covers %s" % eid)
		var ar := ArenaEnv.resolve_arena_id(eid)
		_assert(str(ar["resolved"]) == eid and not bool(ar["used_fallback"]), "Arena resolves %s -> %s" % [eid, eid])
		_assert(LivingCfg.has_theme(eid), "LivingTableConfig covers %s" % eid)
		var th := LivingCfg.get_theme(eid)
		var props: Array = th.get("props", [])
		_assert(props.size() == 4, "LivingTableConfig %s has 4 distinct tier props (got %d)" % [eid, props.size()])
		for pd_v in props:
			var pd := pd_v as Dictionary
			_assert(LivingCfg.check_prop_clearance(pd.get("pos", Vector3.ZERO)), "Clearance OK: %s/%s" % [eid, str(pd.get("id", ""))])

	# 3. Living Table 2.0 rapid switching, 0 lights, tavern prop toggle, victory cascade & cleanup
	var ltd := LivingDir.new()
	root.add_child(ltd)
	await process_frame
	var fake_opp_sword := Node3D.new()
	var fake_mug := Node3D.new()
	var refs := {"opp_sword_root": fake_opp_sword, "tavern_mug_root": fake_mug}
	for eid in ALL_13_ERAS:
		ltd.configure_era(eid, 3, refs, true)
		var snap := ltd.get_state_snapshot()
		_assert(int(snap["active_prop_count"]) == 4, "LivingTableDirector %s tier 3 spawns 4 props" % eid)
		_assert(int(snap["light_count"]) == 0, "LivingTableDirector %s adds 0 lights" % eid)
		var expect_tavern_vis: bool = (str(eid) == "stredovek")
		_assert(fake_opp_sword.visible == expect_tavern_vis and fake_mug.visible == expect_tavern_vis, "Tavern props visibility for %s == %s" % [eid, str(expect_tavern_vis)])
	ltd.react_to_event("victory")
	ltd.step(0.016, 1.0)
	_assert(int(ltd.get_state_snapshot()["cached_eras"]) == 13, "All 13 era prop pools cached with zero duplicates")
	ltd.cleanup()
	ltd.queue_free()
	fake_opp_sword.free()
	fake_mug.free()
	await process_frame

	# 4. All 13 campaign-specific Blood Oath wager anchors build distinct non-empty silhouettes with 0 Light3Ds
	var seen_anchor_kinds := {}
	for eid in ALL_13_ERAS:
		var kind := WagerBuilder.get_anchor_kind(eid)
		_assert(not seen_anchor_kinds.has(kind), "Wager anchor kind unique for %s (%s)" % [eid, kind])
		seen_anchor_kinds[kind] = eid
		var anc := WagerBuilder.build_anchor(eid, Catalog.get_sword_skin("SWORD_IRON"))
		_assert(anc != null, "Wager anchor builds for %s" % eid)
		var lts := anc.find_children("*", "Light3D", true, false)
		_assert(lts.is_empty(), "Wager anchor %s adds 0 Light3Ds" % eid)
		if kind != "classic_sword":
			var meshes := anc.find_children("*", "MeshInstance3D", true, false)
			_assert(meshes.size() >= 3, "Wager anchor %s has sculpted multi-part geometry (%d meshes)" % [eid, meshes.size()])
		anc.free()

	if _fails.is_empty():
		print("VERIFY_MILESTONE2_PARITY_PASS checks=%d" % _checks)
		quit(0)
	else:
		print("VERIFY_MILESTONE2_PARITY_FAIL fails=%d/%d" % [_fails.size(), _checks])
		quit(1)
