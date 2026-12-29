class_name EraEnvironmentDirector
extends RefCounted
## LIALO v0.5.0 — Era & Location Environmental Storytelling Director.
## Differentiates each historical campaign era in BattleTable3D with:
##   1. Swappable bespoke 3D battle arena shells via BattleArenaEnvironment
##      (pravek_ua = Mammoth-Bone Hide Tent Camp, antika = Sandstone Temple Sanctum,
##       rim = Imperial Praetorium Atrium, default/fallback = TavernArenaShell)
##   2. Matching lighting, ambient & fog presets (re-registering TavernRealityShift cleanly)
##   3. Guaranteed safe fallback to TavernArenaShell if an era arena fails or is unknown.

const Toon := preload("res://scripts/toon_style.gd")
const BattleArenaEnvironment := preload("res://scripts/battle/battle_arena_environment.gd")

static var _active_arena_state: Dictionary = {
	"requested_era": "",
	"resolved_arena_id": "tavern",
	"used_fallback": false,
	"light_count": 0,
}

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
	"vikings": {
		"bg": Color(0.032, 0.046, 0.068),
		"ambient": Color(0.28, 0.34, 0.44),
		"fog": Color(0.062, 0.090, 0.125),
		"rim": Color(0.52, 0.86, 1.0),
		"prop": "norse_runestone",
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
	"inca": {
		"bg": Color(0.042, 0.044, 0.038),
		"ambient": Color(0.38, 0.34, 0.24),
		"fog": Color(0.095, 0.088, 0.068),
		"rim": Color(1.0, 0.80, 0.28),
		"prop": "inti_sundial",
	},
	"samurai": {
		"bg": Color(0.048, 0.030, 0.032),
		"ambient": Color(0.34, 0.24, 0.22),
		"fog": Color(0.092, 0.058, 0.058),
		"rim": Color(1.0, 0.62, 0.46),
		"prop": "katana_stand",
	},
	"pacific": {
		"bg": Color(0.024, 0.044, 0.048),
		"ambient": Color(0.26, 0.36, 0.34),
		"fog": Color(0.048, 0.088, 0.086),
		"rim": Color(0.42, 0.92, 0.78),
		"prop": "pounamu_tiki",
	},
	"england_industrial": {
		"bg": Color(0.040, 0.036, 0.032),
		"ambient": Color(0.32, 0.28, 0.22),
		"fog": Color(0.086, 0.074, 0.056),
		"rim": Color(0.98, 0.74, 0.36),
		"prop": "steam_gauge",
	},
	"japan_1945": {
		"bg": Color(0.038, 0.038, 0.046),
		"ambient": Color(0.30, 0.28, 0.28),
		"fog": Color(0.078, 0.076, 0.088),
		"rim": Color(0.94, 0.78, 0.56),
		"prop": "stone_lantern",
	},
	"usa_2027": {
		"bg": Color(0.028, 0.034, 0.054),
		"ambient": Color(0.30, 0.32, 0.40),
		"fog": Color(0.056, 0.068, 0.104),
		"rim": Color(0.68, 0.88, 1.0),
		"prop": "chrono_prism",
	},
	"act_vi": {
		"bg": Color(0.042, 0.040, 0.078),
		"ambient": Color(0.27, 0.25, 0.38),
		"fog": Color(0.075, 0.068, 0.135),
		"rim": Color(1.0, 0.82, 0.28),
		"prop": "astrolabe_ledger",
	},
}


static func get_active_arena_state() -> Dictionary:
	return _active_arena_state.duplicate()


static func apply_era_battle_environment(
	env: Environment,
	rim_light: Light3D,
	reality_shift: Variant,
	table_parent: Node3D,
	arena_mount: Node3D,
	tavern_shell: Node3D,
	era_id: String,
	stage_data: Dictionary,
	gfx_cfg: Dictionary = {},
	tavern_toggle_cb: Callable = Callable()
) -> Node3D:
	var cid := str(stage_data.get("contract_id", ""))
	var is_act_vi := (era_id == "act_vi" or cid == "SIDE_ACT_VI_SCRIBES_DOOR")
	var eff_era := "act_vi" if is_act_vi else era_id
	var res := BattleArenaEnvironment.resolve_arena_id(eff_era, stage_data)
	var target_id := str(res["resolved"])
	var used_fallback := bool(res["used_fallback"])

	# Hide all cached era arena shells first (preserving zero-GC reuse)
	if is_instance_valid(arena_mount):
		for ch in arena_mount.get_children():
			if ch is Node3D:
				BattleArenaEnvironment.set_shell_active(ch as Node3D, false)

	var active_shell: Node3D = null
	if target_id != "tavern" and is_instance_valid(arena_mount):
		active_shell = BattleArenaEnvironment.ensure_arena_shell(arena_mount, target_id, gfx_cfg)
		if active_shell == null:
			# Safe runtime fallback to tavern if arena failed to construct
			target_id = "tavern"
			used_fallback = true

	var use_tavern := (target_id == "tavern") or (active_shell == null)
	if tavern_toggle_cb.is_valid():
		tavern_toggle_cb.call(use_tavern)
	elif is_instance_valid(tavern_shell):
		tavern_shell.visible = use_tavern

	var light_cnt := 0
	if not use_tavern and is_instance_valid(active_shell):
		BattleArenaEnvironment.set_shell_active(active_shell, true)
		var entry := BattleArenaEnvironment.get_registry_entry(target_id)
		if is_instance_valid(env) and not entry.is_empty():
			env.background_color = entry["bg"] as Color
			env.ambient_light_color = entry["ambient"] as Color
			env.ambient_light_energy = float(entry.get("ambient_energy", 0.36))
			env.fog_light_color = entry["fog"] as Color
			env.fog_density = float(entry.get("fog_density", 0.018))
			if reality_shift != null and reality_shift.has_method("register_environment"):
				reality_shift.call("register_environment", env)
		if is_instance_valid(rim_light) and not entry.is_empty():
			rim_light.light_color = entry["rim"] as Color
		var l_arr: Variant = active_shell.get_meta("arena_lights", []) if active_shell.has_meta("arena_lights") else []
		if l_arr is Array:
			light_cnt = (l_arr as Array).size()
	else:
		# Tavern lighting & fog preset
		apply_era_atmosphere(env, rim_light, reality_shift, table_parent, eff_era, stage_data)
		if is_instance_valid(env):
			env.ambient_light_energy = 0.28
			env.fog_density = 0.022

	_active_arena_state = {
		"requested_era": str(res["requested"]),
		"resolved_arena_id": target_id,
		"used_fallback": used_fallback,
		"light_count": light_cnt,
	}

	# Maintain EraStoryPropsRoot metadata node for legacy compatibility
	return apply_era_atmosphere(null if not use_tavern else env, null if not use_tavern else rim_light, null if not use_tavern else reality_shift, table_parent, eff_era, stage_data)


static func step_active_arena(arena_mount: Node3D, elapsed: float) -> void:
	if not is_instance_valid(arena_mount):
		return
	for ch in arena_mount.get_children():
		if ch is Node3D and (ch as Node3D).visible:
			BattleArenaEnvironment.step_arena(ch as Node3D, elapsed)


static func apply_quality_to_active_arenas(arena_mount: Node3D, gfx_cfg: Dictionary) -> void:
	if not is_instance_valid(arena_mount):
		return
	for ch in arena_mount.get_children():
		if ch is Node3D:
			BattleArenaEnvironment.apply_arena_quality(ch as Node3D, gfx_cfg)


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
	if root == null:
		return
	root.set_meta("era_prop_kind", prop_kind)
