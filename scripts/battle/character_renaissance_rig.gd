class_name CharacterRenaissanceRig
extends RefCounted

## LIALO Character Renaissance — Experimental 3D Woodcut Renaissance Rig Controller.
## Non-destructive opt-in prototype renderer for Magister Theodoric (`theodoric`)
## and Al Capone (`prohibicia_capone`) under Godot 4.7.2 GL Compatibility (OpenGL 3.3).

const RENAISSANCE_SHADER := preload("res://shaders/character_renaissance_3d.gdshader")
const OUTLINE_SHADER := preload("res://shaders/handdrawn_outline_3d.gdshader")
const StateEnum := preload("res://scripts/presentation/character_presentation_state.gd")
const UiMotion := preload("res://scripts/ui/ui_motion.gd")

const PROTOTYPE_PATHS := {
	"theodoric": {
		"lod0": "res://assets/characters_renaissance/models/theodoric_renaissance.glb",
		"lod1": "res://assets/characters_renaissance/models/theodoric_renaissance_lod1.glb",
		"scale": 1.36,
		"y_off": -0.11,
		"z_off": 0.12,
		"rim": Color(0.28, 0.90, 0.92),
	},
	"prohibicia_capone": {
		"lod0": "res://assets/characters_renaissance/models/prohibicia_capone_renaissance.glb",
		"lod1": "res://assets/characters_renaissance/models/prohibicia_capone_renaissance_lod1.glb",
		"scale": 1.38,
		"y_off": -0.19,
		"z_off": 0.12,
		"rim": Color(0.98, 0.72, 0.34),
	},
}


class AnimBridge:
	extends Node
	var anim_player: AnimationPlayer = null
	var char_id: String = ""
	var skeleton: Skeleton3D = null
	var base_state: String = "idle"
	var _clip_map: Dictionary = {}

	func configure(p_anim_player: AnimationPlayer, p_char_id: String, p_skel: Skeleton3D) -> void:
		anim_player = p_anim_player
		char_id = p_char_id
		skeleton = p_skel
		_clip_map.clear()
		if anim_player:
			for anim_name in anim_player.get_animation_list():
				var low := str(anim_name).to_lower()
				_clip_map[low] = str(anim_name)
				if low == "idle" or low == "thinking":
					var a := anim_player.get_animation(anim_name)
					if a:
						a.loop_mode = Animation.LOOP_LINEAR
			if not anim_player.animation_finished.is_connected(_on_anim_finished):
				anim_player.animation_finished.connect(_on_anim_finished)
			play_clip("idle", true)

	func _resolve_clip(logical_name: String) -> String:
		var key := logical_name.to_lower()
		if _clip_map.has(key):
			return str(_clip_map[key])
		for k in _clip_map.keys():
			if key in str(k):
				return str(_clip_map[k])
		return ""

	func play_clip(logical_name: String, snap: bool = false) -> void:
		if anim_player == null or not is_instance_valid(anim_player):
			return
		var resolved := _resolve_clip(logical_name)
		if resolved == "":
			return
		var blend := 0.0 if (snap or UiMotion.is_reduced_motion()) else 0.22
		anim_player.play(resolved, blend)
		if UiMotion.is_reduced_motion():
			# Freeze cleanly on expressive peak frame when Reduced Motion is active
			var anim := anim_player.get_animation(resolved)
			if anim:
				var hold_t := 0.0 if logical_name == "idle" else minf(anim.length * 0.48, 0.65)
				anim_player.seek(hold_t, true)
				anim_player.speed_scale = 0.0
		else:
			anim_player.speed_scale = 1.0

	func get_articulation_snapshot() -> Dictionary:
		return {
			"torso_rot": _bone_rot_deg(["Spine", "Torso", "Chest"]),
			"head_rot": _bone_rot_deg(["Head", "Neck"]),
			"shoulder_l_rot": _bone_rot_deg(["Shoulder_L", "Clavicle_L", "LeftShoulder"]),
			"shoulder_r_rot": _bone_rot_deg(["Shoulder_R", "Clavicle_R", "RightShoulder"]),
			"arm_l_rot": _bone_rot_deg(["UpperArm_L", "Arm_L", "LeftArm"]),
			"arm_r_rot": _bone_rot_deg(["UpperArm_R", "Arm_R", "RightArm"]),
		}

	func _bone_rot_deg(candidates: Array[String]) -> Vector3:
		if not is_instance_valid(skeleton):
			return Vector3.ZERO
		for bn in candidates:
			var idx := skeleton.find_bone(bn)
			if idx >= 0:
				var q := skeleton.get_bone_pose_rotation(idx)
				var e := q.get_euler()
				return Vector3(rad_to_deg(e.x), rad_to_deg(e.y), rad_to_deg(e.z))
		return Vector3.ZERO

	func on_presenter_state_changed(_presenter: Variant, _prev_state: int, new_state: int) -> void:
		match new_state:
			StateEnum.State.IDLE:
				base_state = "idle"
				play_clip("idle")
			StateEnum.State.THINKING:
				base_state = "thinking"
				play_clip("thinking")
			StateEnum.State.DRAW:
				play_clip("draw")
			StateEnum.State.ATTACK:
				play_clip("attack_dramatic")
			StateEnum.State.REACT:
				play_clip("thinking")
			StateEnum.State.HIT, StateEnum.State.PARRY:
				play_clip("hit_reaction")
			StateEnum.State.VICTORY:
				base_state = "victory"
				play_clip("victory")
			StateEnum.State.DEFEAT:
				base_state = "defeat"
				play_clip("defeat")

	func _on_anim_finished(anim_name: StringName) -> void:
		var low := str(anim_name).to_lower()
		if "attack" in low or "hit" in low or "draw" in low:
			if base_state == "idle" or base_state == "thinking":
				play_clip(base_state)


static func is_enabled() -> bool:
	return OS.get_environment("LIALO_CHARACTER_RENAISSANCE") == "1"


static func has_prototype(char_id: String) -> bool:
	return PROTOTYPE_PATHS.has(char_id.to_lower())


static func get_model_path(char_id: String, use_lod1: bool = false) -> String:
	var key := char_id.to_lower()
	if not PROTOTYPE_PATHS.has(key):
		return ""
	var entry: Dictionary = PROTOTYPE_PATHS[key]
	return str(entry["lod1"] if use_lod1 else entry["lod0"])


static func get_preload_paths(char_id: String, include_lod1: bool = true) -> Array[String]:
	var key := char_id.to_lower()
	if not PROTOTYPE_PATHS.has(key):
		return []
	var out: Array[String] = [
		get_model_path(key, false),
		"res://shaders/character_renaissance_3d.gdshader",
		"res://shaders/handdrawn_outline_3d.gdshader",
	]
	if include_lod1:
		var lod1 := get_model_path(key, true)
		if lod1 != "" and not (lod1 in out):
			out.append(lod1)
	return out


static func spawn_prototype(
	parent: Node3D,
	char_id: String,
	load_glb_fn: Callable,
	rim_col: Color,
	out_mats: Array[ShaderMaterial] = [],
	use_lod1: bool = false,
) -> Dictionary:
	var key := char_id.to_lower()
	if not PROTOTYPE_PATHS.has(key):
		return {}
	var cfg: Dictionary = PROTOTYPE_PATHS[key]
	var model_path := get_model_path(key, use_lod1)
	var inst := load_glb_fn.call(model_path, true) as Node3D
	if inst == null:
		return {}

	var root := Node3D.new()
	root.name = "Renaissance3D_" + key
	root.position = Vector3(0.0, float(cfg.get("y_off", -0.02)), float(cfg.get("z_off", 0.04)))
	root.scale = Vector3.ONE * float(cfg.get("scale", 1.12))
	if is_instance_valid(parent):
		parent.add_child(root)
		# Reposition BattleTable3D's opponent key light to 3/4 candle-eye level so hat/hood brims
		# cast natural top-down sculpt shadows instead of lighting upwards from under the chin.
		for sib in parent.get_children():
			if sib is OmniLight3D:
				var kl := sib as OmniLight3D
				kl.position = Vector3(-0.34, 1.48, 0.94)
				kl.omni_range = 2.3
				kl.omni_attenuation = 1.35
				kl.light_energy = 0.38 if key == "theodoric" else 0.48
				kl.light_color = Color(0.92, 0.95, 0.96) if key == "theodoric" else Color(1.0, 0.90, 0.78)
				break
	root.add_child(inst)

	var eff_rim: Color = cfg.get("rim", rim_col)
	var mat_cache: Dictionary = {}
	_apply_renaissance_materials(inst, key, eff_rim, mat_cache, out_mats)

	var skel := inst.find_child("Skeleton3D", true, false) as Skeleton3D
	if skel == null:
		skel = _find_first_typed(inst, "Skeleton3D") as Skeleton3D
	var anim_player := _find_first_typed(inst, "AnimationPlayer") as AnimationPlayer

	# Attach single local teal lantern light on Theodoric within GL Compatibility 8-light cap
	if key == "theodoric" and is_instance_valid(skel):
		var bone_idx := skel.find_bone("Lantern_Pivot")
		if bone_idx >= 0:
			var attach := BoneAttachment3D.new()
			attach.name = "TheodoricLanternAttach"
			attach.bone_name = "Lantern_Pivot"
			skel.add_child(attach)
			var l_light := OmniLight3D.new()
			l_light.name = "TheodoricRenaissanceLanternLight"
			l_light.light_color = Color(0.30, 0.92, 0.88)
			l_light.light_energy = 0.72
			l_light.omni_range = 1.35
			l_light.omni_attenuation = 1.6
			l_light.shadow_enabled = false
			l_light.position = Vector3(0.0, -0.14, 0.0)
			attach.add_child(l_light)

	var bridge := AnimBridge.new()
	bridge.name = "RenaissanceAnimBridge"
	root.add_child(bridge)
	bridge.configure(anim_player, key, skel)

	# Provide invisible/neutral TorsoPivot placeholder so BattleTable3D presenter bindings remain safe
	var dummy_torso := Node3D.new()
	dummy_torso.name = "RenaissanceTorsoProxy"
	root.add_child(dummy_torso)

	return {
		"root": root,
		"model": inst,
		"skeleton": skel,
		"anim_player": anim_player,
		"bridge": bridge,
		"torso": dummy_torso,
		"head": null,
		"arm_l": null,
		"arm_r": null,
		"eye_l": null,
		"eye_r": null,
	}


static func _find_first_typed(node: Node, type_name: String) -> Node:
	if node.get_class() == type_name:
		return node
	for ch in node.get_children():
		var found := _find_first_typed(ch, type_name)
		if found != null:
			return found
	return null


static func _apply_renaissance_materials(
	root: Node,
	char_key: String,
	rim_col: Color,
	mat_cache: Dictionary,
	out_mats: Array[ShaderMaterial],
) -> void:
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var cur := stack.pop_back() as Node
		for ch in cur.get_children():
			stack.append(ch)
		if not (cur is MeshInstance3D):
			continue
		var mi := cur as MeshInstance3D
		var mesh := mi.mesh
		if mesh == null:
			continue
		var low_mesh := str(mi.name).to_lower()
		var is_glow := ("glow" in low_mesh or "ember" in low_mesh)
		var is_fedora := ("fedora" in low_mesh)
		var is_eye := ("eye" in low_mesh)
		var is_outline_target := not is_glow and not is_eye and not ("hand" in low_mesh or "head" in low_mesh or "shirt" in low_mesh or "cigar" in low_mesh)

		# Avoid fedora brim casting harsh hard black self-shadow down over Capone's eyes
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if (is_glow or is_fedora) else GeometryInstance3D.SHADOW_CASTING_SETTING_ON

		for surf_i in range(mesh.get_surface_count()):
			var src_mat := mi.get_active_material(surf_i)
			if src_mat == null:
				continue
			var cache_key := "%s_%s_%s" % [src_mat.resource_name, str(is_outline_target), str(is_eye)]
			if mat_cache.has(cache_key):
				mi.set_surface_override_material(surf_i, mat_cache[cache_key])
				continue

			var smat := ShaderMaterial.new()
			smat.shader = RENAISSANCE_SHADER
			smat.set_shader_parameter("rim_color", rim_col)
			smat.set_shader_parameter("shadow_tint", Color(0.14, 0.10, 0.08, 1.0))
			smat.set_shader_parameter("ink_color", Color(0.04, 0.025, 0.018, 1.0))

			if src_mat is BaseMaterial3D:
				var bm := src_mat as BaseMaterial3D
				smat.set_shader_parameter("albedo_tint", bm.albedo_color)
				smat.set_shader_parameter("use_albedo_tex", bm.albedo_texture != null)
				if bm.albedo_texture:
					smat.set_shader_parameter("albedo_tex", bm.albedo_texture)
				smat.set_shader_parameter("use_normal_tex", bm.normal_enabled and bm.normal_texture != null)
				if bm.normal_texture:
					smat.set_shader_parameter("normal_tex", bm.normal_texture)
					smat.set_shader_parameter("normal_scale", clampf(bm.normal_scale * 1.18, 0.85, 1.45))
				smat.set_shader_parameter("use_roughness_tex", bm.roughness_texture != null)
				if bm.roughness_texture:
					smat.set_shader_parameter("roughness_tex", bm.roughness_texture)
				smat.set_shader_parameter("roughness_val", bm.roughness)
				smat.set_shader_parameter("metallic_val", bm.metallic)
				smat.set_shader_parameter("use_emission_tex", bm.emission_enabled and bm.emission_texture != null)
				if bm.emission_texture:
					smat.set_shader_parameter("emission_tex", bm.emission_texture)
				smat.set_shader_parameter("emission_color", bm.emission)
				smat.set_shader_parameter("emission_strength", bm.emission_energy_multiplier if bm.emission_enabled else 0.0)

			if is_eye:
				smat.set_shader_parameter("roughness_val", 0.06)
				smat.set_shader_parameter("coat_specular", 0.95)
				smat.set_shader_parameter("hatch_strength", 0.0)
				smat.set_shader_parameter("contour_ink_strength", 0.0)
				smat.set_shader_parameter("rim_strength", 0.12)
			elif is_glow:
				smat.set_shader_parameter("hatch_strength", 0.0)
				smat.set_shader_parameter("contour_ink_strength", 0.0)
				smat.set_shader_parameter("rim_strength", 0.0)
				smat.set_shader_parameter("emission_strength", 2.4 if char_key == "theodoric" else 3.2)
			elif "head" in low_mesh or "hand" in low_mesh:
				smat.set_shader_parameter("hatch_strength", 0.04)
				smat.set_shader_parameter("hatch_density", 160.0)
				smat.set_shader_parameter("contour_ink_strength", 0.14)
				smat.set_shader_parameter("rim_strength", 0.28)
				if char_key == "prohibicia_capone" and "head" in low_mesh:
					smat.set_shader_parameter("albedo_tint", Color(0.92, 0.86, 0.80, 1.0))
			else:
				smat.set_shader_parameter("hatch_strength", 0.30)
				smat.set_shader_parameter("hatch_density", 130.0)
				smat.set_shader_parameter("contour_ink_strength", 0.24)
				smat.set_shader_parameter("rim_strength", 0.42 if char_key == "theodoric" else 0.32)

			if is_outline_target:
				var ol := ShaderMaterial.new()
				ol.shader = OUTLINE_SHADER
				ol.set_shader_parameter("outline_color", Color(0.025, 0.016, 0.012, 1.0))
				ol.set_shader_parameter("thickness", 0.0014)
				ol.set_shader_parameter("dist_scale", 0.0018)
				smat.next_pass = ol

			mat_cache[cache_key] = smat
			mi.set_surface_override_material(surf_i, smat)
			out_mats.append(smat)
