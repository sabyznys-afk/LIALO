extends SceneTree

## Deterministic CI Validator for LIALO's 50-Encounter Campaign Atlas
## Checks:
## 1. Unique, non-empty id across all 50 encounters (5 eras x 10).
## 2. Exact era_id match & sequential encounter_idx (0..9).
## 3. Valid char_25d_id multi-layer 25D rig resource path.
## 4. Valid encounter_type in CampaignEncounterAtlas.ENCOUNTER_TYPE_META.
## 5. Non-empty encounter_rule & boss_mod wired in EncounterRulesEngine or BattleTable3D.
## 6. Valid objective_type & all 5 objective types represented in every era.
## 7. Positive gold reward, non-empty reward_en/cs, valid target_mult (>= 0.70, Boss >= 1.25).
## 8. Reachability simulation (linear + optional stops reachable without deadlocks).
## 9. Exact Boss placement (idx == 9 is_boss == true, idx < 9 is_boss == false).
## 10. Valid sequential era unlock chain (antika -> rim -> stredovek -> objavy -> prohibicia).

const Atlas := preload("res://scripts/campaign/campaign_encounter_atlas.gd")
const Catalog := preload("res://scripts/lialo_catalog.gd")

const EXPECTED_ERAS := ["antika", "rim", "stredovek", "objavy", "prohibicia"]
const VALID_OBJECTIVES := ["SCORE_RACE", "COMBO_CONTRACT", "SURVIVE_ROUNDS", "EMPTY_HAND_FIRST", "GOLD_WAGER"]

var _passes := 0
var _fails := 0

func _check(cond: bool, msg: String) -> void:
	if cond:
		_passes += 1
	else:
		_fails += 1
		push_error("ENCOUNTER_VALIDATOR_FAIL: " + msg)

func _init() -> void:
	create_timer(60.0).timeout.connect(func() -> void:
		push_error("TIMEOUT: verify_campaign_encounters exceeded 60s")
		quit(124)
	)
	call_deferred("_run")

func _run() -> void:
	print("=== LIALO DETERMINISTIC 50-ENCOUNTER CI VALIDATOR ===")
	var ere_src := FileAccess.get_file_as_string("res://scripts/core/encounter_rules_engine.gd")
	var bt_src := FileAccess.get_file_as_string("res://scripts/battle_table_3d.gd")
	_check(ere_src.length() > 100 and bt_src.length() > 1000, "Loaded EncounterRulesEngine & BattleTable3D source for rule wiring audit")

	var seen_ids := {}
	var global_objs := {}
	var era_order_ok := (Catalog.ERA_ORDER == EXPECTED_ERAS)
	_check(era_order_ok, "ERA_ORDER matches expected 5-era sequence")

	for era_i in range(EXPECTED_ERAS.size()):
		var era_id: String = EXPECTED_ERAS[era_i]
		var encs: Array = Atlas.get_era_encounters(era_id)
		_check(encs.size() == 10, "Era '%s' defines exactly 10 encounters (got %d)" % [era_id, encs.size()])
		var era_objs := {}

		for idx in range(encs.size()):
			var enc: Dictionary = encs[idx]
			var eid := str(enc.get("id", "")).strip_edges()
			# 1. Unique, non-empty id
			_check(eid != "" and not seen_ids.has(eid), "Encounter id unique & non-empty: %s" % eid)
			seen_ids[eid] = true

			# 2. Exact era_id & sequential encounter_idx
			_check(str(enc.get("era_id", "")) == era_id, "%s era_id matches %s" % [eid, era_id])
			_check(int(enc.get("encounter_idx", -1)) == idx, "%s encounter_idx == %d" % [eid, idx])

			# 3. Valid char_25d_id asset
			var cid := str(enc.get("char_25d_id", "")).strip_edges()
			var rig_path := "res://assets/characters/25d_multi/%s/L1_torso.png" % cid
			_check(cid != "" and ResourceLoader.exists(rig_path), "%s opponent rig exists: %s" % [eid, rig_path])

			# 4. Valid encounter_type
			var etype := str(enc.get("encounter_type", ""))
			_check(Atlas.ENCOUNTER_TYPE_META.has(etype), "%s valid encounter_type: %s" % [eid, etype])

			# 5. Wired rule & boss_mod
			var rule := str(enc.get("encounter_rule", "")).strip_edges()
			var bmod := str(enc.get("boss_mod", "")).strip_edges()
			_check(rule != "" and rule == bmod, "%s encounter_rule == boss_mod non-empty (%s)" % [eid, rule])
			var q_rule := '"%s"' % rule
			_check((q_rule in ere_src) or (q_rule in bt_src), "%s rule wired in engine/table: %s" % [eid, rule])

			# 6. Valid objective_type + extra objective fields
			var obj := str(enc.get("objective_type", ""))
			_check(obj in VALID_OBJECTIVES, "%s valid objective_type: %s" % [eid, obj])
			if obj == "GOLD_WAGER":
				_check(int(enc.get("target_gold", 0)) >= 20, "%s GOLD_WAGER defines target_gold >= 20" % eid)
			elif obj == "SURVIVE_ROUNDS":
				_check(int(enc.get("target_rounds", 0)) >= 2, "%s SURVIVE_ROUNDS defines target_rounds >= 2" % eid)
			elif obj == "COMBO_CONTRACT":
				_check(int(enc.get("target_combos", 0)) >= 1, "%s COMBO_CONTRACT defines target_combos >= 1" % eid)
			era_objs[obj] = int(era_objs.get(obj, 0)) + 1
			global_objs[obj] = int(global_objs.get(obj, 0)) + 1

			# 7. Rewards & target_mult validity
			var gold := int(enc.get("gold", 0))
			var ren := str(enc.get("reward_en", "")).strip_edges()
			var rcs := str(enc.get("reward_cs", "")).strip_edges()
			var tmult := float(enc.get("target_mult", 0.0))
			var is_boss := bool(enc.get("is_boss", false))
			_check(gold > 0, "%s positive gold reward (%d)" % [eid, gold])
			_check(ren != "" and rcs != "", "%s localized reward_en/cs non-empty" % eid)
			_check(tmult >= 0.70, "%s target_mult >= 0.70 (got %.2f)" % [eid, tmult])
			if is_boss:
				_check(tmult >= 1.25, "%s boss target_mult >= 1.25 (got %.2f)" % [eid, tmult])

			# 9. Exact Boss contract
			if idx == 9:
				_check(is_boss, "%s index 9 must have is_boss=true" % eid)
			else:
				_check(not is_boss, "%s index %d must have is_boss=false" % [eid, idx])

		# 6b. Every era features all 5 objective types
		_check(era_objs.size() == 5, "Era '%s' covers all 5 objective types (got %s)" % [era_id, str(era_objs)])

		# 8 & 10. Reachability + sequential era unlock chain simulation
		var prof := Catalog.get_default_profile()
		for prev_i in range(era_i):
			prof["era_cleared"][EXPECTED_ERAS[prev_i]] = true
		if era_i < EXPECTED_ERAS.size() - 1:
			var next_era: String = str(EXPECTED_ERAS[era_i + 1])
			_check(not Catalog.is_era_unlocked(prof, next_era), "Sequential lock: '%s' remains locked before '%s' clears" % [next_era, era_id])
		_check(Catalog.is_era_unlocked(prof, era_id), "Sequential unlock: '%s' unlocks once priors clear" % era_id)

		for sim_i in range(10):
			var unlocked_now := Atlas.is_encounter_unlocked(prof, era_id, sim_i)
			_check(unlocked_now, "Reachability: %s enc %d reachable along sequential curve" % [era_id, sim_i])
			var comp: Array = prof["completed_encounters"].get(era_id, []).duplicate()
			comp.append(sim_i)
			prof["completed_encounters"][era_id] = comp
			if not bool((encs[sim_i] as Dictionary).get("is_optional", false)):
				prof["era_encounter_idx"][era_id] = Atlas.next_main_encounter_idx(era_id, sim_i)

	print("OBJECTIVE_DISTRIBUTION: %s" % str(global_objs))
	print("=== VERIFY_CAMPAIGN_ENCOUNTERS: %d passed, %d failed (50 encounters) ===" % [_passes, _fails])
	quit(0 if _fails == 0 else 1)
