class_name EraEnvironmentDirector
extends RefCounted
## LIALO v0.4.2 — Era & Location Environmental Storytelling Director.
## Differentiates each era & campaign stop in BattleTable3D with bespoke lighting/fog
## atmospheres (re-registering TavernRealityShift baseline cleanly) plus lightweight
## woodcut-styled tabletop storytelling props along non-interactive perimeter zones.

const Toon := preload("res://scripts/toon_style.gd")

const ERA_ATMOSPHERES := {
	"antika": {
		"bg": Color(0.024, 0.018, 0.014),
		"ambient": Color(0.22, 0.16, 0.10),
		"fog": Color(0.065, 0.045, 0.028),
		"rim": Color(1.0, 0.78, 0.34),
		"prop": "scroll_lamp",
	},
	"rim": {
		"bg": Color(0.024, 0.012, 0.016),
		"ambient": Color(0.20, 0.12, 0.13),
		"fog": Color(0.060, 0.025, 0.032),
		"rim": Color(0.98, 0.56, 0.36),
		"prop": "diptych_seal",
	},
	"stredovek": {
		"bg": Color(0.018, 0.015, 0.020),
		"ambient": Color(0.16, 0.13, 0.12),
		"fog": Color(0.036, 0.028, 0.028),
		"rim": Color(1.0, 0.72, 0.28),
		"prop": "tankard_ingot",
	},
	"objavy": {
		"bg": Color(0.010, 0.018, 0.030),
		"ambient": Color(0.11, 0.16, 0.22),
		"fog": Color(0.022, 0.048, 0.072),
		"rim": Color(0.38, 0.88, 0.82),
		"prop": "compass_rum",
	},
	"prohibicia": {
		"bg": Color(0.022, 0.013, 0.012),
		"ambient": Color(0.19, 0.12, 0.09),
		"fog": Color(0.055, 0.028, 0.022),
		"rim": Color(1.0, 0.62, 0.26),
		"prop": "speakeasy_lamp",
	},
	"act_vi": {
		"bg": Color(0.012, 0.014, 0.036),
		"ambient": Color(0.14, 0.13, 0.24),
		"fog": Color(0.040, 0.035, 0.090),
		"rim": Color(1.0, 0.82, 0.28),
		"prop": "astrolabe_ledger",
	},
}

static func apply_era_atmosphere(
	env: Environment,
	rim_light: Light3D,
	reality_shift: Variant,
	table_parent: Node3D,
	era_id: String,
	stage_data: Dictionary
) -> Node3D:
	var cid := str(stage_data.get("contract_id", ""))
	var key := "act_vi" if (era_id == "act_vi" or cid == "SIDE_ACT_VI_SCRIBES_DOOR") else era_id
	if not ERA_ATMOSPHERES.has(key):
		key = "stredovek"
	var cfg: Dictionary = ERA_ATMOSPHERES[key]
	if is_instance_valid(env):
		env.background_color = cfg["bg"] as Color
		env.ambient_light_color = cfg["ambient"] as Color
		env.fog_light_color = cfg["fog"] as Color
		if reality_shift != null and reality_shift.has_method("register_environment"):
			reality_shift.call("register_environment", env)
	if is_instance_valid(rim_light):
		rim_light.light_color = cfg["rim"] as Color

	if not is_instance_valid(table_parent):
		return null
	var existing := table_parent.get_node_or_null("EraStoryPropsRoot")
	if is_instance_valid(existing):
		table_parent.remove_child(existing)
		existing.queue_free()

	var props_root := Node3D.new()
	props_root.name = "EraStoryPropsRoot"
	props_root.set_meta("era_key", key)
	props_root.set_meta("env_preset", str(stage_data.get("env_preset", key)))
	table_parent.add_child(props_root)

	_spawn_era_table_props(props_root, str(cfg.get("prop", "tankard_ingot")))
	return props_root

static func _spawn_era_table_props(root: Node3D, prop_kind: String) -> void:
	# Placed safely at rear-left/rear-right outer perimeter (outside card/relic interaction zones)
	var left_spot := Vector3(-1.02, 0.825, -0.46)
	var right_spot := Vector3(1.02, 0.825, -0.46)
	var brass_mat := Toon.pbr(Color(0.76, 0.58, 0.24), "", 0.30, 0.78)
	var ink_wood := Toon.mat(Color(0.24, 0.16, 0.10), "", 0.01)
	var parchment_mat := Toon.mat(Color(0.84, 0.76, 0.58), "", 0.01)

	match prop_kind:
		"scroll_lamp":
			var lamp := MeshInstance3D.new()
			var lm := CylinderMesh.new(); lm.top_radius = 0.042; lm.bottom_radius = 0.058; lm.height = 0.032
			lamp.mesh = lm; lamp.material_override = Toon.mat(Color(0.72, 0.54, 0.32), "", 0.01)
			lamp.position = left_spot + Vector3(0.0, 0.016, 0.0)
			root.add_child(lamp)
			var scroll := MeshInstance3D.new()
			var sm := CylinderMesh.new(); sm.top_radius = 0.022; sm.bottom_radius = 0.022; sm.height = 0.18
			scroll.mesh = sm; scroll.material_override = parchment_mat
			scroll.position = right_spot + Vector3(0.0, 0.022, 0.0)
			scroll.rotation_degrees = Vector3(0.0, 26.0, 90.0)
			root.add_child(scroll)
		"diptych_seal":
			var tablet := MeshInstance3D.new()
			var tm := BoxMesh.new(); tm.size = Vector3(0.14, 0.020, 0.18)
			tablet.mesh = tm; tablet.material_override = ink_wood
			tablet.position = left_spot + Vector3(0.0, 0.012, 0.0)
			tablet.rotation_degrees = Vector3(0.0, 18.0, 0.0)
			root.add_child(tablet)
			var stamp := MeshInstance3D.new()
			var stm := CylinderMesh.new(); stm.top_radius = 0.032; stm.bottom_radius = 0.038; stm.height = 0.048
			stamp.mesh = stm; stamp.material_override = brass_mat
			stamp.position = right_spot + Vector3(0.0, 0.024, 0.0)
			root.add_child(stamp)
		"compass_rum":
			var compass := MeshInstance3D.new()
			var cm := CylinderMesh.new(); cm.top_radius = 0.055; cm.bottom_radius = 0.058; cm.height = 0.018
			compass.mesh = cm; compass.material_override = brass_mat
			compass.position = left_spot + Vector3(0.0, 0.009, 0.0)
			root.add_child(compass)
			var bottle := MeshInstance3D.new()
			var bm := CylinderMesh.new(); bm.top_radius = 0.024; bm.bottom_radius = 0.038; bm.height = 0.13
			bottle.mesh = bm; bottle.material_override = Toon.mat(Color(0.08, 0.22, 0.14), "", 0.01)
			bottle.position = right_spot + Vector3(0.0, 0.065, 0.0)
			root.add_child(bottle)
		"speakeasy_lamp":
			var base := MeshInstance3D.new()
			var bsm := CylinderMesh.new(); bsm.top_radius = 0.045; bsm.bottom_radius = 0.055; bsm.height = 0.085
			base.mesh = bsm; base.material_override = brass_mat
			base.position = left_spot + Vector3(0.0, 0.042, 0.0)
			root.add_child(base)
			var chip_stack := MeshInstance3D.new()
			var csm := CylinderMesh.new(); csm.top_radius = 0.028; csm.bottom_radius = 0.028; csm.height = 0.046
			chip_stack.mesh = csm; chip_stack.material_override = Toon.mat(Color(0.76, 0.16, 0.16), "", 0.01)
			chip_stack.position = right_spot + Vector3(0.0, 0.023, 0.0)
			root.add_child(chip_stack)
		"astrolabe_ledger":
			var ring := MeshInstance3D.new()
			var rm := TorusMesh.new(); rm.inner_radius = 0.045; rm.outer_radius = 0.062
			ring.mesh = rm
			var g_mat := StandardMaterial3D.new()
			g_mat.albedo_color = Color(1.0, 0.84, 0.34)
			g_mat.emission_enabled = true
			g_mat.emission = Color(1.0, 0.76, 0.24)
			g_mat.emission_energy_multiplier = 1.6
			ring.material_override = g_mat
			ring.position = left_spot + Vector3(0.0, 0.068, 0.0)
			ring.rotation_degrees = Vector3(58.0, 12.0, 0.0)
			root.add_child(ring)
			var tome := MeshInstance3D.new()
			var bm := BoxMesh.new(); bm.size = Vector3(0.16, 0.028, 0.20)
			tome.mesh = bm; tome.material_override = ink_wood
			tome.position = right_spot + Vector3(0.0, 0.014, 0.0)
			tome.rotation_degrees = Vector3(0.0, -20.0, 0.0)
			root.add_child(tome)
		_:
			var mug := MeshInstance3D.new()
			var mm := CylinderMesh.new(); mm.top_radius = 0.040; mm.bottom_radius = 0.044; mm.height = 0.095
			mug.mesh = mm; mug.material_override = Toon.pbr(Color(0.54, 0.56, 0.60), "", 0.36, 0.70)
			mug.position = left_spot + Vector3(0.0, 0.048, 0.0)
			root.add_child(mug)
			var ingot := MeshInstance3D.new()
			var im := BoxMesh.new(); im.size = Vector3(0.11, 0.026, 0.055)
			ingot.mesh = im; ingot.material_override = Toon.pbr(Color(0.84, 0.86, 0.90), "", 0.25, 0.85)
			ingot.position = right_spot + Vector3(0.0, 0.013, 0.0)
			ingot.rotation_degrees = Vector3(0.0, -24.0, 0.0)
			root.add_child(ingot)
