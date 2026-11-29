class_name CharacterRig3D
extends RefCounted

## LIALO v0.199 — Hybrid 3D + Hand-Drawn Character Material & Rig Animation Controller.
## Converts glossy plastic PBR character sub-meshes into matte woodcut cross-hatched ink shaders
## matching LIALO card art, removes chest-stick/halo artifacts, sets natural tabletop arm/card poses,
## and drives breathing, eye blinking, recoil, and card-play lunge animations.

const RELIC_SHADER := preload("res://shaders/handdrawn_relic_3d.gdshader")
const OUTLINE_SHADER := preload("res://shaders/handdrawn_outline_3d.gdshader")
const Toon := preload("res://scripts/toon_style.gd")

const TEX_STEEL := "res://assets/textures/relics/forged_steel_ink.png"
const TEX_BRASS := "res://assets/textures/relics/tankard_brass_ink.png"
const TEX_LEATHER := "res://assets/textures/relics/purse_leather_ink.png"
const TEX_EBONY := "res://assets/textures/relics/reliquary_ebony_ink.png"
const NORM_METAL := "res://assets/textures/relics/relic_metal_normal.png"
const NORM_WOOD := "res://assets/textures/relics/relic_wood_normal.png"


static func _pick_char_ink_tex(mesh_name: String, base_col: Color, is_metal: bool) -> String:
	var low := mesh_name.to_lower()
	if is_metal or "steel" in low or "armor" in low or "cuirass" in low or "helmet" in low or "galea" in low or "sallet" in low or "chainmail" in low or "gauntlet" in low or "visor" in low:
		return TEX_STEEL
	if "gold" in low or "brass" in low or "crown" in low or "fibula" in low or "compass" in low or "ruby" in low or "cobra" in low:
		return TEX_BRASS
	if "suit" in low or "cloak" in low or "drape" in low or "hat" in low or "fedora" in low or "tricorn" in low or "tie" in low:
		return TEX_EBONY if base_col.get_luminance() < 0.25 else TEX_LEATHER
	return TEX_LEATHER


static func apply_handdrawn_character_style(root: Node3D, era_id: String, accent_col: Color = Color(1.0, 0.72, 0.26)) -> void:
	if not is_instance_valid(root):
		return
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var cur: Node = stack.pop_back() as Node
		if cur is MeshInstance3D:
			var mi := cur as MeshInstance3D
			var nm: String = str(mi.name)
			var low := nm.to_lower()

			# Keep EyeL / EyeR emissive iris subtle instead of overriding with heavy ink crosshatch
			if "eye" in low:
				var eye_mat := StandardMaterial3D.new()
				eye_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				eye_mat.albedo_color = accent_col.lerp(Color(1.0, 0.94, 0.78), 0.38)
				mi.material_override = eye_mat
				for ch_e in cur.get_children():
					stack.append(ch_e)
				continue

			# Flatten & tuck protruding chest baldric/stick geometry so it rests naturally on torso
			if "baldric" in low or "bandolier" in low:
				mi.scale = Vector3(mi.scale.x, mi.scale.y, minf(mi.scale.z, 0.45))
				mi.position.z -= 0.014

			var src_mat: Material = mi.get_active_material(0)
			var albedo_col := Color(0.54, 0.44, 0.36)
			var is_metal := ("steel" in low or "brass" in low or "gold" in low or "iron" in low or "armor" in low or "cuirass" in low or "helmet" in low or "galea" in low or "sallet" in low or "crown" in low or "gauntlet" in low)
			var orig_tex: Texture2D = null
			if src_mat is BaseMaterial3D:
				var bm := src_mat as BaseMaterial3D
				albedo_col = bm.albedo_color
				orig_tex = bm.albedo_texture
				if bm.metallic >= 0.45:
					is_metal = true

			var tex_path := _pick_char_ink_tex(nm, albedo_col, is_metal)
			var tex_res: Texture2D = orig_tex if orig_tex != null else Toon.tex(tex_path)
			var nrm_res: Texture2D = Toon.tex(NORM_METAL if is_metal else NORM_WOOD)

			var smat := ShaderMaterial.new()
			smat.shader = RELIC_SHADER
			# Neutralize shiny plastic look — keep rich hand-inked parchment/woodcut tones using exact shader uniform names
			var tint_mul := 0.44 if is_metal else 0.64
			var rich_tint := Color(albedo_col.r * tint_mul, albedo_col.g * tint_mul, albedo_col.b * tint_mul)
			smat.set_shader_parameter("albedo_tint", rich_tint)
			smat.set_shader_parameter("use_texture", tex_res != null)
			if tex_res != null:
				smat.set_shader_parameter("albedo_tex", tex_res)
			smat.set_shader_parameter("use_normal_map", nrm_res != null)
			if nrm_res != null:
				smat.set_shader_parameter("normal_tex", nrm_res)
				smat.set_shader_parameter("normal_strength", 0.65)
			smat.set_shader_parameter("shadow_tint", rich_tint.darkened(0.72).lerp(Color(0.08, 0.05, 0.04), 0.55))
			smat.set_shader_parameter("highlight_tint", Color(0.76, 0.68, 0.56))
			smat.set_shader_parameter("hatch_strength", 0.88 if is_metal else 0.92)
			smat.set_shader_parameter("hatch_density", 46.0 if is_metal else 38.0)
			smat.set_shader_parameter("specular_strength", 0.16 if is_metal else 0.06)
			smat.set_shader_parameter("specular_size", 24.0 if is_metal else 14.0)
			smat.set_shader_parameter("rim_strength", 0.10)
			smat.set_shader_parameter("uv_scale", Vector2(1.4, 1.4))
			smat.set_shader_parameter("ao_ink_strength", 0.74)
			smat.set_shader_parameter("emission_color", Color.BLACK)

			var ol := ShaderMaterial.new()
			ol.shader = OUTLINE_SHADER
			ol.set_shader_parameter("outline_color", Color(0.03, 0.02, 0.02, 1.0))
			ol.set_shader_parameter("thickness", 0.0020)
			ol.set_shader_parameter("dist_scale", 0.0024)
			smat.next_pass = ol

			mi.material_override = smat
		for ch in cur.get_children():
			stack.append(ch)


static func animate_character_rig(
	torso: Node3D,
	head: Node3D,
	arm_l: Node3D,
	arm_r: Node3D,
	eye_l: Node3D,
	eye_r: Node3D,
	t: float,
	delta: float,
	is_nervous: bool,
	play_anim_t: float,
	recoil_t: float,
) -> void:
	var spd := 2.4 if is_nervous else 1.35
	var amp := 0.015 if is_nervous else 0.010

	if is_instance_valid(torso):
		torso.scale.y = 1.0 + sin(t * spd) * amp

	if is_instance_valid(head):
		var target_rx := 5.5 + sin(t * 1.15) * 2.2 - recoil_t * 18.0 + (4.0 if is_nervous else 0.0)
		var target_ry := sin(t * 0.78) * 5.2
		head.rotation_degrees.x = lerpf(head.rotation_degrees.x, target_rx, 8.0 * delta)
		head.rotation_degrees.y = lerpf(head.rotation_degrees.y, target_ry, 6.0 * delta)

	# Natural resting tabletop shoulder angles (replaces crossed-arms-over-face!)
	if is_instance_valid(arm_l):
		var tgt_l := Vector3(14.0 + sin(t * 1.6) * 2.2, 10.0, -8.0)
		arm_l.rotation_degrees = arm_l.rotation_degrees.lerp(tgt_l, 8.0 * delta)

	if is_instance_valid(arm_r):
		var reach := clampf(play_anim_t, 0.0, 1.0)
		var tgt_r := Vector3(16.0 - reach * 34.0 + cos(t * 1.5) * 2.2, -10.0, 8.0)
		arm_r.rotation_degrees = arm_r.rotation_degrees.lerp(tgt_r, 10.0 * delta)
		arm_r.position.z = lerpf(arm_r.position.z, 0.02 + reach * 0.18, 12.0 * delta)

	# Expressive natural periodic eye blinking (every ~4.2s)
	var blink_phase := fmod(t, 4.2)
	var eye_sy := 1.0
	if blink_phase > 4.04:
		var u := (blink_phase - 4.04) / 0.16
		eye_sy = maxf(0.14, absf(1.0 - u * 2.0))
	elif recoil_t > 0.15:
		eye_sy = 0.35
	if is_instance_valid(eye_l):
		eye_l.scale.y = eye_sy
	if is_instance_valid(eye_r):
		eye_r.scale.y = eye_sy
