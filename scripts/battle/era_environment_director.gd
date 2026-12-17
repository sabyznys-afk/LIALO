class_name EraEnvironmentDirector
extends RefCounted
## LIALO v0.4.2 — Era & Location Environmental Storytelling Director.
## Differentiates each era & campaign stop in BattleTable3D with bespoke lighting/fog
## atmospheres (re-registering TavernRealityShift baseline cleanly) plus lightweight
## woodcut-styled tabletop storytelling props along non-interactive perimeter zones.

const Toon := preload("res://scripts/toon_style.gd")

const ERA_ATMOSPHERES := {
	"pravek_ua": {
		"bg": Color(0.056, 0.046, 0.036),
		"ambient": Color(0.38, 0.32, 0.25),
		"fog": Color(0.095, 0.078, 0.060),
		"rim": Color(0.94, 0.72, 0.42),
		"prop": "bone_hearth",
	},
	"antika": {
		"bg": Color(0.068, 0.048, 0.032),
		"ambient": Color(0.36, 0.28, 0.19),
		"fog": Color(0.115, 0.085, 0.055),
		"rim": Color(1.0, 0.78, 0.34),
		"prop": "scroll_lamp",
	},
	"rim": {
		"bg": Color(0.062, 0.038, 0.040),
		"ambient": Color(0.34, 0.23, 0.24),
		"fog": Color(0.105, 0.062, 0.068),
		"rim": Color(0.98, 0.56, 0.36),
		"prop": "diptych_seal",
	},
	"stredovek": {
		"bg": Color(0.055, 0.042, 0.038),
		"ambient": Color(0.32, 0.25, 0.22),
		"fog": Color(0.085, 0.065, 0.055),
		"rim": Color(1.0, 0.72, 0.28),
		"prop": "tankard_ingot",
	},
	"objavy": {
		"bg": Color(0.038, 0.052, 0.068),
		"ambient": Color(0.24, 0.30, 0.36),
		"fog": Color(0.062, 0.090, 0.118),
		"rim": Color(0.38, 0.88, 0.82),
		"prop": "compass_rum",
	},
	"prohibicia": {
		"bg": Color(0.058, 0.038, 0.032),
		"ambient": Color(0.33, 0.23, 0.18),
		"fog": Color(0.098, 0.060, 0.048),
		"rim": Color(1.0, 0.62, 0.26),
		"prop": "speakeasy_lamp",
	},
	"act_vi": {
		"bg": Color(0.042, 0.040, 0.078),
		"ambient": Color(0.27, 0.25, 0.38),
		"fog": Color(0.075, 0.068, 0.135),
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
	# [v0.5.3 B1] Remove colliding primitive left_spot/right_spot table cylinders while preserving EraStoryPropsRoot node & metadata.
	if root == null:
		return
	root.set_meta("era_prop_kind", prop_kind)
