extends SceneTree
## Automated 23-encounter Era-Character Compatibility Validator (Demo Eras: pravek_ua, antika, rim).
## Verifies the ACTUAL character ID and GLB model resolved by BattleTable3D, NOT just display names.

const Atlas := preload("res://scripts/campaign/campaign_encounter_atlas.gd")
const Rig3D := preload("res://scripts/battle/character_rig_3d.gd")
const MotionProfiles := preload("res://scripts/battle/character_motion_profiles.gd")
const BattleTableScript := preload("res://scripts/battle_table_3d.gd")

const DEMO_ERAS := ["pravek_ua", "antika", "rim"]

const ALLOWED_CHAR_PREFIXES := {
	"pravek_ua": ["prv_"],
	"antika": ["antika_", "exp_"],
	"rim": ["rim_", "exp_"],
}

const FORBIDDEN_RULES := {
	"pravek_ua": ["NILE_FLOOD_CYCLE", "PAPYRUS_AUCTION", "PHARAOH_SEAL", "CAESAR_TRIBUTE", "BOSPORUS_TOLL", "SENATE_FILIBUSTER"],
}

const FORBIDDEN_ENV_PREFIXES := {
	"pravek_ua": ["antika", "rim", "egypt", "rome"],
	"antika": ["pravek", "rim", "rome"],
	"rim": ["pravek", "antika", "egypt"],
}

var _pass := 0
var _fail := 0

func _check(cond: bool, msg: String) -> void:
	if cond:
		_pass += 1
		print("PASS: ", msg)
	else:
		_fail += 1
		push_error("FAIL: " + msg)

func _init() -> void:
	create_timer(45.0).timeout.connect(func(): quit(124))
	call_deferred("_run")

func _run() -> void:
	var bt := BattleTableScript.new()
	root.add_child(bt)
	await process_frame

	var total_encounters := 0
	var prv_models_seen: Dictionary = {}

	for era_id in DEMO_ERAS:
		var encs := Atlas.get_era_encounters(era_id)
		total_encounters += encs.size()
		for enc in encs:
			var eid := str(enc.get("id", ""))
			var char_id := str(enc.get("char_id", ""))
			var char_25d := str(enc.get("char_25d_id", ""))
			var env_preset := str(enc.get("env_preset", "")).to_lower()
			var rule_id := str(enc.get("encounter_rule", ""))
			var is_boss := bool(enc.get("is_boss", false))
			var npc_pers := str(enc.get("npc_personality", ""))

			# Simulate real BattleTable3D resolution path
			bt.active_stage_data = enc.duplicate()
			bt.tutorial_mode = false
			bt.is_practice_duel = false
			bt.active_npc_personality = npc_pers
			var tier := bt._get_opponent_visual_tier()
			var resolved_id := bt._resolve_opponent_character_25d_id(era_id, tier, npc_pers)

			_check(resolved_id == char_25d, "%s resolves exact assigned char_25d_id (%s == %s)" % [eid, resolved_id, char_25d])
			_check(Rig3D.CHARACTER_3D_PROFILES.has(resolved_id), "%s has CharacterRig3D profile for %s" % [eid, resolved_id])
			_check(MotionProfiles.CHARACTER_ARCHETYPES.has(resolved_id), "%s has MotionProfile for %s" % [eid, resolved_id])

			# Prefix era-compatibility check (catches Egyptian inside Prehistory, Roman inside Egypt, etc.)
			var ok_prefix := false
			for pref in ALLOWED_CHAR_PREFIXES[era_id]:
				if resolved_id.begins_with(pref):
					ok_prefix = true
			_check(ok_prefix, "%s character '%s' matches historical era '%s'" % [eid, resolved_id, era_id])

			# Env preset check
			for bad_env in FORBIDDEN_ENV_PREFIXES[era_id]:
				_check(not (bad_env in env_preset), "%s env_preset '%s' has no forbidden '%s'" % [eid, env_preset, bad_env])

			# Forbidden rule check
			if FORBIDDEN_RULES.has(era_id):
				_check(not (rule_id in FORBIDDEN_RULES[era_id]), "%s rule '%s' is not historically wrong for %s" % [eid, rule_id, era_id])

			# Resolve actual GLB model path
			var prof := Rig3D.get_profile(resolved_id)
			var explicit_glb := str(prof.get("model_glb", ""))
			var fallback_map := {
				"pravek_ua": "res://assets/models/opponents/prv_steppe_scout.glb",
				"antika": "res://assets/models/opponents/opp_antika.glb",
				"rim": "res://assets/models/opponents/opp_rim.glb",
			}
			var model_path := explicit_glb if explicit_glb != "" else str(fallback_map[era_id])
			_check(ResourceLoader.exists(model_path) or FileAccess.file_exists(model_path), "%s model GLB exists: %s" % [eid, model_path])

			if era_id == "pravek_ua":
				_check(explicit_glb != "", "%s has explicit prehistoric model_glb" % eid)
				_check(not ("antika" in model_path or "egypt" in model_path), "%s model path is not Egyptian: %s" % [eid, model_path])
				_check(not ("antika" in char_id or "khaemwaset" in char_id or "amenhotep" in char_id or "ramesses" in char_id), "%s char_id is not Egyptian: %s" % [eid, char_id])
				prv_models_seen[model_path] = true
				if is_boss:
					_check(bool(prof.get("has_own_boss_regalia", false)) == true, "%s boss preserves own prehistoric regalia" % eid)

			print("AUDIT %s | era=%s | char=%s | resolved=%s | model=%s | env=%s | rule=%s | boss=%s" % [
				eid, era_id, char_id, resolved_id, model_path.get_file(), env_preset, rule_id, str(is_boss)
			])

	_check(total_encounters == 25, "Audited exactly 25 demo encounters (got %d)" % total_encounters)
	_check(prv_models_seen.size() == 3, "All 5 Prehistoric encounters use 3 distinct GLB models (got %d)" % prv_models_seen.size())

	bt.queue_free()
	print("ERA_CHARACTER_AUDIT: passed=%d failed=%d" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)
