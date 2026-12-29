extends SceneTree
## Non-instant Living Table 2.0 transition verifier.
## Exercises real timed (instant=false) ShaderMaterial + felt crossfades, staggered prop
## retreats/arrivals, repeated era switches, and mid-flight interrupted transitions.

const LivingDir := preload("res://scripts/battle/living_table_director.gd")
const BlendShader := preload("res://shaders/living_table_surface_blend.gdshader")
const ClothShader := preload("res://shaders/table_cloth.gdshader")
const UiMotion := preload("res://scripts/ui/ui_motion.gd")

var _checks: int = 0
var _fails: Array[String] = []


func _init() -> void:
	create_timer(90.0).timeout.connect(func() -> void:
		push_error("TIMEOUT: verify_living_table_transitions.gd exceeded 90s")
		quit(124)
	)
	call_deferred("_run")


func _assert(cond: bool, msg: String) -> void:
	_checks += 1
	if not cond:
		_fails.append(msg)
		push_error("FAIL: " + msg)
		print("FAIL: " + msg)
	else:
		print("PASS: " + msg)


func _wait_sec(sec: float) -> void:
	var t := 0.0
	while t < sec:
		await process_frame
		t += 0.02


func _run() -> void:
	UiMotion.set_reduced_motion(false)
	var wood_sm := ShaderMaterial.new()
	wood_sm.shader = BlendShader
	var leather_sm := ShaderMaterial.new()
	leather_sm.shader = BlendShader
	var felt_sm := ShaderMaterial.new()
	felt_sm.shader = ClothShader
	var brass_m := StandardMaterial3D.new()
	var iron_m := StandardMaterial3D.new()
	var fake_sword := Node3D.new()
	var fake_mug := Node3D.new()
	var refs := {
		"wood_mat": wood_sm,
		"leather_mat": leather_sm,
		"felt_mat": felt_sm,
		"brass_mat": brass_m,
		"iron_mat": iron_m,
		"opp_sword_root": fake_sword,
		"tavern_mug_root": fake_mug,
	}

	var ltd := LivingDir.new()
	root.add_child(ltd)
	await process_frame

	# Baseline instant seed on antika
	ltd.configure_era("antika", 3, refs, true)
	var s0 := ltd.get_transition_debug_state()
	_assert(str(s0["era_id"]) == "antika", "Initial era is antika")
	_assert(float(s0["wood_blend_t"]) >= 0.999 and float(s0["era_blend_t"]) >= 0.999, "Instant seed sets blends to 1.0")
	_assert(int(s0["visible_pool_count"]) == 1, "Single visible pool after instant seed")

	# 1. Real timed (instant=false) transitions across 4 era jumps
	var seq := ["rim", "vikings", "samurai", "usa_2027"]
	for target_era in seq:
		ltd.configure_era(target_era, 3, refs, false)
		var smid_seen := false
		for _i in range(4):
			await process_frame
			var st := ltd.get_transition_debug_state()
			if float(st["wood_blend_t"]) > 0.0 and float(st["wood_blend_t"]) < 1.0:
				smid_seen = true
				break
		var st_early := ltd.get_transition_debug_state()
		_assert(smid_seen or bool(st_early["is_transitioning"]), "Timed transition into %s starts non-instant interpolation" % target_era)
		# Wait generously for full mat tween (0.42s) + prop stagger/drop (~0.75s)
		await create_timer(0.95).timeout
		var sd := ltd.get_transition_debug_state()
		_assert(str(sd["era_id"]) == target_era, "Settled era matches %s" % target_era)
		_assert(absf(float(sd["wood_blend_t"]) - 1.0) < 0.02, "Wood blend settled to 1.0 for %s (got %.3f)" % [target_era, float(sd["wood_blend_t"])])
		_assert(absf(float(sd["leather_blend_t"]) - 1.0) < 0.02, "Leather blend settled to 1.0 for %s (got %.3f)" % [target_era, float(sd["leather_blend_t"])])
		_assert(absf(float(sd["era_blend_t"]) - 1.0) < 0.02, "Felt era_blend settled to 1.0 for %s (got %.3f)" % [target_era, float(sd["era_blend_t"])])
		_assert(int(sd["visible_pool_count"]) == 1, "Exactly 1 visible pool after settling %s (got %d)" % [target_era, int(sd["visible_pool_count"])])
		_assert(bool(sd["active_props_restored"]), "Active props at exact base_pos/base_scale after settling %s" % target_era)
		_assert(int(sd["light_count"]) == 0, "Zero Light3D added during %s" % target_era)

	# 2. Mid-flight interrupted transition stress test: vikings -> inca (interrupt!) -> usa_2027 (interrupt!) -> vikings
	ltd.configure_era("vikings", 3, refs, false)
	await create_timer(0.10).timeout
	var seq_before := int(ltd.get_transition_debug_state()["transition_seq"])
	ltd.configure_era("inca", 2, refs, false)
	await create_timer(0.08).timeout
	ltd.configure_era("usa_2027", 3, refs, false)
	await create_timer(0.10).timeout
	ltd.configure_era("vikings", 3, refs, false)
	var seq_after := int(ltd.get_transition_debug_state()["transition_seq"])
	_assert(seq_after >= seq_before + 3, "Interrupted transitions advance sequence atomically (%d -> %d)" % [seq_before, seq_after])
	await create_timer(1.05).timeout
	var sf := ltd.get_transition_debug_state()
	_assert(str(sf["era_id"]) == "vikings", "Final era after interrupted chain is vikings")
	_assert(not bool(sf["is_transitioning"]), "Transition flag cleared after interrupted chain settles")
	_assert(int(sf["visible_pool_count"]) == 1, "Zero leftover pools after interrupted chain (got %d)" % int(sf["visible_pool_count"]))
	_assert(bool(sf["active_props_restored"]), "Active props restored cleanly after interrupted chain")
	_assert(absf(float(sf["wood_blend_t"]) - 1.0) < 0.02 and absf(float(sf["era_blend_t"]) - 1.0) < 0.02, "Shader blends cleanly settled to 1.0 after interrupted chain")
	_assert(int(ltd.get_state_snapshot()["active_prop_count"]) == 4, "Vikings tier 3 prop count intact (4)")

	# Cleanup
	ltd.cleanup()
	ltd.queue_free()
	fake_sword.free()
	fake_mug.free()
	await process_frame

	if _fails.is_empty():
		print("VERIFY_LIVING_TABLE_TRANSITIONS_PASS checks=%d" % _checks)
		quit(0)
	else:
		print("VERIFY_LIVING_TABLE_TRANSITIONS_FAIL fails=%d/%d" % [_fails.size(), _checks])
		quit(1)
