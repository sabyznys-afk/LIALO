class_name BattleArenaEnvironment
extends RefCounted
## Data-driven, OpenGL 3.3 Compatibility-safe 3D Battle Arena builder & manager.
## Builds distinctive architectural battle environments around the preserved BattleTable3D rig:
##   - pravek_ua: Prehistoric Ukraine Hide Tent & Mammoth-Bone Hearth Camp
##   - antika:    Ancient Egypt Limestone Pyramid / Temple Sanctum
##   - rim:       Imperial Rome Marble Praetorium Atrium
##   - tavern:    Default Medieval Tavern fallback (stredovek, objavy, prohibicia, act_vi, unknown)
##
## Guarantees:
##   - Protected gameplay clearance box: x in [-2.4, 2.4], y in [0.0, 2.8], z in [-2.3, 3.2]
##   - <= 3 non-shadow OmniLight3D per arena (keeps total scene lights <= 7 for 1-pass GL Compatibility)
##   - Static meshes merged via MeshBatchHelper.merge_static_meshes(..., false)
##   - Cached per-arena shell nodes under mount_parent for zero repeated instantiation cost

const Toon := preload("res://scripts/toon_style.gd")
const Fx := preload("res://scripts/fx_lib.gd")
const MeshBatchHelper := preload("res://scripts/core/mesh_batch_helper.gd")
const UiMotion := preload("res://scripts/ui/ui_motion.gd")

const PROTECTED_MIN := Vector3(-2.35, 0.0, -2.25)
const PROTECTED_MAX := Vector3(2.35, 2.75, 3.15)

const ARENA_REGISTRY := {
	"pravek_ua": {
		"arena_id": "pravek_ua",
		"builder": "prehistoric_camp",
		"display_en": "Mammoth-Bone Camp",
		"display_cs": "Tábor z mamutích kostí",
		"bg": Color(0.042, 0.038, 0.044),
		"ambient": Color(0.32, 0.28, 0.24),
		"ambient_energy": 0.36,
		"fog": Color(0.072, 0.062, 0.056),
		"fog_density": 0.018,
		"rim": Color(0.98, 0.68, 0.36),
	},
	"antika": {
		"arena_id": "antika",
		"builder": "egypt_temple",
		"display_en": "Sandstone Temple Sanctum",
		"display_cs": "Pískovcová svatyně",
		"bg": Color(0.052, 0.038, 0.024),
		"ambient": Color(0.38, 0.30, 0.20),
		"ambient_energy": 0.38,
		"fog": Color(0.105, 0.078, 0.048),
		"fog_density": 0.016,
		"rim": Color(1.0, 0.78, 0.36),
	},
	"rim": {
		"arena_id": "rim",
		"builder": "rome_atrium",
		"display_en": "Imperial Praetorium Atrium",
		"display_cs": "Císařské atrium praetoria",
		"bg": Color(0.065, 0.042, 0.046),
		"ambient": Color(0.38, 0.31, 0.28),
		"ambient_energy": 0.40,
		"fog": Color(0.112, 0.072, 0.070),
		"fog_density": 0.015,
		"rim": Color(1.0, 0.64, 0.40),
	},
	"vikings": {
		"arena_id": "vikings",
		"builder": "norse_meadhall",
		"display_en": "Norse Timber Mead-Hall",
		"display_cs": "Severská dřevěná hodovní síň",
		"bg": Color(0.030, 0.044, 0.064),
		"ambient": Color(0.28, 0.34, 0.44),
		"ambient_energy": 0.38,
		"fog": Color(0.060, 0.088, 0.122),
		"fog_density": 0.017,
		"rim": Color(0.54, 0.86, 1.0),
	},
	"stredovek": {
		"arena_id": "stredovek",
		"builder": "bohemia_chapel",
		"display_en": "Karlštejn Gothic Chapel",
		"display_cs": "Gotická kaple Karlštejna",
		"bg": Color(0.048, 0.038, 0.034),
		"ambient": Color(0.34, 0.27, 0.22),
		"ambient_energy": 0.38,
		"fog": Color(0.086, 0.066, 0.056),
		"fog_density": 0.016,
		"rim": Color(1.0, 0.76, 0.32),
	},
	"objavy": {
		"arena_id": "objavy",
		"builder": "galleon_deck",
		"display_en": "Galleon Quarterdeck Gallery",
		"display_cs": "Zadní paluba galeony",
		"bg": Color(0.028, 0.052, 0.066),
		"ambient": Color(0.26, 0.34, 0.38),
		"ambient_energy": 0.38,
		"fog": Color(0.052, 0.092, 0.112),
		"fog_density": 0.017,
		"rim": Color(0.36, 0.90, 0.82),
	},
	"prohibicia": {
		"arena_id": "prohibicia",
		"builder": "chicago_speakeasy",
		"display_en": "1929 Art Deco Speakeasy",
		"display_cs": "Tajný bar Art Deco 1929",
		"bg": Color(0.046, 0.032, 0.030),
		"ambient": Color(0.32, 0.24, 0.20),
		"ambient_energy": 0.38,
		"fog": Color(0.088, 0.058, 0.048),
		"fog_density": 0.016,
		"rim": Color(1.0, 0.68, 0.30),
	},
	"inca": {
		"arena_id": "inca",
		"builder": "inca_terrace",
		"display_en": "Andean Sun-Terrace Sanctum",
		"display_cs": "Andská sluneční svatyně",
		"bg": Color(0.042, 0.044, 0.038),
		"ambient": Color(0.38, 0.34, 0.24),
		"ambient_energy": 0.40,
		"fog": Color(0.095, 0.088, 0.068),
		"fog_density": 0.015,
		"rim": Color(1.0, 0.80, 0.28),
	},
	"samurai": {
		"arena_id": "samurai",
		"builder": "samurai_dojo",
		"display_en": "Kyoto Cedar Lantern Dojo",
		"display_cs": "Kjótské cedrové dódžó",
		"bg": Color(0.048, 0.030, 0.032),
		"ambient": Color(0.34, 0.24, 0.22),
		"ambient_energy": 0.38,
		"fog": Color(0.092, 0.058, 0.058),
		"fog_density": 0.016,
		"rim": Color(1.0, 0.62, 0.46),
	},
	"pacific": {
		"arena_id": "pacific",
		"builder": "pacific_wharenui",
		"display_en": "Aotearoa Carved Wharenui",
		"display_cs": "Maorský řezaný wharenui",
		"bg": Color(0.024, 0.044, 0.048),
		"ambient": Color(0.26, 0.36, 0.34),
		"ambient_energy": 0.38,
		"fog": Color(0.048, 0.088, 0.086),
		"fog_density": 0.016,
		"rim": Color(0.42, 0.92, 0.78),
	},
	"england_industrial": {
		"arena_id": "england_industrial",
		"builder": "england_clockwork",
		"display_en": "Victorian Brass Gearhouse",
		"display_cs": "Viktoriánská hodinářská hala",
		"bg": Color(0.040, 0.036, 0.032),
		"ambient": Color(0.32, 0.28, 0.22),
		"ambient_energy": 0.38,
		"fog": Color(0.086, 0.074, 0.056),
		"fog_density": 0.018,
		"rim": Color(0.98, 0.74, 0.36),
	},
	"japan_1945": {
		"arena_id": "japan_1945",
		"builder": "japan_1945_pavilion",
		"display_en": "Seto Dusk Cedar Pavilion",
		"display_cs": "Večerní cedrový pavilon Seto",
		"bg": Color(0.038, 0.038, 0.046),
		"ambient": Color(0.30, 0.28, 0.28),
		"ambient_energy": 0.36,
		"fog": Color(0.078, 0.076, 0.088),
		"fog_density": 0.018,
		"rim": Color(0.94, 0.78, 0.56),
	},
	"usa_2027": {
		"arena_id": "usa_2027",
		"builder": "usa_2027_observatory",
		"display_en": "Mountain Observatory-Temple",
		"display_cs": "Horská kamenná observatoř",
		"bg": Color(0.028, 0.034, 0.054),
		"ambient": Color(0.30, 0.32, 0.40),
		"ambient_energy": 0.40,
		"fog": Color(0.056, 0.068, 0.104),
		"fog_density": 0.015,
		"rim": Color(0.68, 0.88, 1.0),
	},
}

const FIRE_SHADER_PATH := "res://shaders/tavern_hearth_fire.gdshader"
static var _fire_shader: Shader = null


static func resolve_arena_id(era_id: String, stage_data: Dictionary = {}) -> Dictionary:
	var override_id := str(stage_data.get("arena_override", "")).strip_edges().to_lower()
	var req := override_id if override_id != "" else era_id.strip_edges().to_lower()
	if override_id == "tavern" or req == "tavern":
		return {"requested": req, "resolved": "tavern", "used_fallback": false}
	if ARENA_REGISTRY.has(req):
		return {"requested": req, "resolved": req, "used_fallback": false}
	# Act VI intentionally uses the classic subterranean tavern cellar
	if req in ["act_vi", ""]:
		return {"requested": req, "resolved": "tavern", "used_fallback": false}
	return {"requested": req, "resolved": "tavern", "used_fallback": true}


static func get_registry_entry(arena_id: String) -> Dictionary:
	return ARENA_REGISTRY.get(arena_id, {}) as Dictionary


static func ensure_arena_shell(mount_parent: Node3D, arena_id: String, gfx_cfg: Dictionary = {}) -> Node3D:
	if not is_instance_valid(mount_parent) or not ARENA_REGISTRY.has(arena_id):
		return null
	var node_name := "ArenaShell_" + arena_id
	var existing := mount_parent.get_node_or_null(node_name) as Node3D
	if is_instance_valid(existing):
		apply_arena_quality(existing, gfx_cfg)
		return existing

	var shell := Node3D.new()
	shell.name = node_name
	shell.set_meta("arena_id", arena_id)
	var static_root := Node3D.new()
	static_root.name = "StaticGeometry"
	shell.add_child(static_root)
	var dyn_root := Node3D.new()
	dyn_root.name = "DynamicFX"
	shell.add_child(dyn_root)
	var lights: Array[OmniLight3D] = []
	var particles: Array[GPUParticles3D] = []
	var sway_nodes: Array[Dictionary] = []

	var entry: Dictionary = ARENA_REGISTRY[arena_id]
	var builder := str(entry.get("builder", ""))
	var built_ok := false
	match builder:
		"prehistoric_camp":
			built_ok = _build_prehistoric_camp(static_root, dyn_root, lights, particles, sway_nodes)
		"egypt_temple":
			built_ok = _build_egypt_temple(static_root, dyn_root, lights, particles, sway_nodes)
		"rome_atrium":
			built_ok = _build_rome_atrium(static_root, dyn_root, lights, particles, sway_nodes)
		"norse_meadhall":
			built_ok = _build_norse_meadhall(static_root, dyn_root, lights, particles, sway_nodes)
		"bohemia_chapel":
			built_ok = _build_bohemia_chapel(static_root, dyn_root, lights, particles, sway_nodes)
		"galleon_deck":
			built_ok = _build_galleon_deck(static_root, dyn_root, lights, particles, sway_nodes)
		"chicago_speakeasy":
			built_ok = _build_chicago_speakeasy(static_root, dyn_root, lights, particles, sway_nodes)
		"inca_terrace":
			built_ok = _build_inca_terrace(static_root, dyn_root, lights, particles, sway_nodes)
		"samurai_dojo":
			built_ok = _build_samurai_dojo(static_root, dyn_root, lights, particles, sway_nodes)
		"pacific_wharenui":
			built_ok = _build_pacific_wharenui(static_root, dyn_root, lights, particles, sway_nodes)
		"england_clockwork":
			built_ok = _build_england_clockwork(static_root, dyn_root, lights, particles, sway_nodes)
		"japan_1945_pavilion":
			built_ok = _build_japan_1945_pavilion(static_root, dyn_root, lights, particles, sway_nodes)
		"usa_2027_observatory":
			built_ok = _build_usa_2027_observatory(static_root, dyn_root, lights, particles, sway_nodes)

	if not built_ok:
		shell.free()
		return null

	MeshBatchHelper.merge_static_meshes(static_root, false, "arena_" + arena_id)
	shell.set_meta("arena_lights", lights)
	shell.set_meta("arena_particles", particles)
	shell.set_meta("arena_sway_nodes", sway_nodes)
	shell.set_meta("base_light_energies", lights.map(func(l: OmniLight3D) -> float: return l.light_energy))
	shell.set_meta("base_light_colors", lights.map(func(l: OmniLight3D) -> Color: return l.light_color))
	shell.set_meta("base_particle_amounts", particles.map(func(p: GPUParticles3D) -> int: return p.amount))
	shell.set_meta("takeover_active", false)
	mount_parent.add_child(shell)
	apply_arena_quality(shell, gfx_cfg)
	return shell


static func set_shell_active(shell: Node3D, active: bool) -> void:
	if not is_instance_valid(shell):
		return
	shell.visible = active
	var lights_v: Variant = shell.get_meta("arena_lights", []) if shell.has_meta("arena_lights") else []
	if lights_v is Array:
		for l in (lights_v as Array):
			if is_instance_valid(l) and l is Light3D:
				(l as Light3D).visible = active
	var parts_v: Variant = shell.get_meta("arena_particles", []) if shell.has_meta("arena_particles") else []
	if parts_v is Array:
		for p in (parts_v as Array):
			if is_instance_valid(p) and p is GPUParticles3D:
				var gp := p as GPUParticles3D
				var allowed := bool(gp.get_meta("_gfx_allowed", true)) if gp.has_meta("_gfx_allowed") else true
				gp.emitting = active and allowed
				gp.visible = active and allowed


static func apply_arena_quality(shell: Node3D, gfx_cfg: Dictionary) -> void:
	if not is_instance_valid(shell):
		return
	var high_fx := bool(gfx_cfg.get("high_fx", true))
	var p_mult := clampf(float(gfx_cfg.get("particle_budget_mult", 1.0)), 0.15, 1.5)
	var parts_v: Variant = shell.get_meta("arena_particles", []) if shell.has_meta("arena_particles") else []
	var base_amts_v: Variant = shell.get_meta("base_particle_amounts", []) if shell.has_meta("base_particle_amounts") else []
	if parts_v is Array:
		for i in range((parts_v as Array).size()):
			var p := (parts_v as Array)[i] as GPUParticles3D
			if not is_instance_valid(p):
				continue
			var base_a := int((base_amts_v as Array)[i]) if (base_amts_v is Array and i < (base_amts_v as Array).size()) else 48
			var is_hearth_fx := (p.name == "PravekCampEmbers" or p.name == "PravekCampSmoke")
			var allow_fx := high_fx or is_hearth_fx
			var min_a := 6 if p.name == "PravekCampSmoke" else (10 if p.name == "PravekCampEmbers" else 8)
			p.amount = maxi(min_a, int(round(float(base_a) * p_mult)))
			p.set_meta("_gfx_allowed", allow_fx)
			p.emitting = shell.visible and allow_fx
			p.visible = shell.visible and allow_fx


static func step_arena(shell: Node3D, elapsed: float) -> void:
	if not is_instance_valid(shell) or not shell.visible:
		return
	var takeover_active := bool(shell.get_meta("takeover_active", false)) if shell.has_meta("takeover_active") else false
	var lights_v: Variant = shell.get_meta("arena_lights", []) if shell.has_meta("arena_lights") else []
	var bases_v: Variant = shell.get_meta("base_light_energies", []) if shell.has_meta("base_light_energies") else []
	if not takeover_active and lights_v is Array and bases_v is Array:
		for i in range((lights_v as Array).size()):
			var l := (lights_v as Array)[i] as OmniLight3D
			if not is_instance_valid(l) or i >= (bases_v as Array).size():
				continue
			var base_e := float((bases_v as Array)[i])
			var ph := float(i) * 2.13
			l.light_energy = base_e * (0.90 + 0.10 * sin(elapsed * 7.8 + ph) + 0.05 * cos(elapsed * 13.4 + ph * 1.4))
	var glow_pool := shell.find_child("PravekFireGlowPool", true, false) as MeshInstance3D
	if is_instance_valid(glow_pool) and glow_pool.material_override is StandardMaterial3D:
		var gm := glow_pool.material_override as StandardMaterial3D
		gm.albedo_color.a = 0.24 + 0.06 * sin(elapsed * 8.4) + 0.03 * cos(elapsed * 15.1)
	if not UiMotion.is_reduced_motion():
		var sway_v: Variant = shell.get_meta("arena_sway_nodes", []) if shell.has_meta("arena_sway_nodes") else []
		if sway_v is Array:
			for rec in (sway_v as Array):
				var entry := rec as Dictionary
				var nd := entry.get("node") as Node3D
				if not is_instance_valid(nd):
					continue
				var base_r: Vector3 = entry.get("base_rot", Vector3.ZERO)
				var amp := float(entry.get("amp_deg", 3.5))
				var freq := float(entry.get("freq", 1.1))
				var ph := float(entry.get("phase", 0.0))
				var w := sin(elapsed * freq + ph) * 0.72 + sin(elapsed * freq * 1.9 + ph * 1.3) * 0.28
				nd.rotation_degrees = Vector3(base_r.x + w * amp * 0.65, base_r.y, base_r.z + w * amp * 0.35)


const TAKEOVER_LIGHT_PRESETS := {
	"frost": {"color": Color(0.54, 0.88, 1.0), "energy_mul": 1.35},
	"storm": {"color": Color(0.32, 0.82, 1.0), "energy_mul": 1.85},
	"crimson_siphon": {"color": Color(0.95, 0.16, 0.22), "energy_mul": 1.55},
	"solar_burn": {"color": Color(1.0, 0.56, 0.16), "energy_mul": 1.95},
	"mirror_aura": {"color": Color(0.72, 0.94, 1.0), "energy_mul": 1.40},
	"arcane_veil": {"color": Color(0.68, 0.32, 0.98), "energy_mul": 1.50},
}


static func apply_arena_takeover(shell: Node3D, preset_id: String, intensity: float) -> void:
	if not is_instance_valid(shell):
		return
	var a := clampf(intensity, 0.0, 1.0)
	if a <= 0.01:
		clear_arena_takeover(shell)
		return
	var spec: Dictionary = TAKEOVER_LIGHT_PRESETS.get(preset_id, TAKEOVER_LIGHT_PRESETS["storm"]) as Dictionary
	var target_col: Color = spec.get("color", Color(0.6, 0.8, 1.0))
	var target_mul: float = float(spec.get("energy_mul", 1.3))
	shell.set_meta("takeover_active", true)
	shell.set_meta("takeover_preset", preset_id)
	var lights_v: Variant = shell.get_meta("arena_lights", []) if shell.has_meta("arena_lights") else []
	var bases_e_v: Variant = shell.get_meta("base_light_energies", []) if shell.has_meta("base_light_energies") else []
	var bases_c_v: Variant = shell.get_meta("base_light_colors", []) if shell.has_meta("base_light_colors") else []
	if lights_v is Array:
		for i in range((lights_v as Array).size()):
			var lt := (lights_v as Array)[i] as OmniLight3D
			if not is_instance_valid(lt):
				continue
			var be := float((bases_e_v as Array)[i]) if (bases_e_v is Array and i < (bases_e_v as Array).size()) else lt.light_energy
			var bc: Color = (bases_c_v as Array)[i] if (bases_c_v is Array and i < (bases_c_v as Array).size()) else lt.light_color
			lt.light_color = bc.lerp(target_col, a * 0.82)
			lt.light_energy = be * lerpf(1.0, target_mul, a)


static func clear_arena_takeover(shell: Node3D) -> void:
	if not is_instance_valid(shell):
		return
	var lights_v: Variant = shell.get_meta("arena_lights", []) if shell.has_meta("arena_lights") else []
	var bases_e_v: Variant = shell.get_meta("base_light_energies", []) if shell.has_meta("base_light_energies") else []
	var bases_c_v: Variant = shell.get_meta("base_light_colors", []) if shell.has_meta("base_light_colors") else []
	if lights_v is Array:
		for i in range((lights_v as Array).size()):
			var lt := (lights_v as Array)[i] as OmniLight3D
			if not is_instance_valid(lt):
				continue
			if bases_e_v is Array and i < (bases_e_v as Array).size():
				lt.light_energy = float((bases_e_v as Array)[i])
			if bases_c_v is Array and i < (bases_c_v as Array).size():
				lt.light_color = (bases_c_v as Array)[i]
	shell.set_meta("takeover_active", false)
	shell.set_meta("takeover_preset", "")


static func _make_sway_banner(dyn_root: Node3D, sway_nodes: Array[Dictionary], pivot_pos: Vector3, cloth_size: Vector3, cloth_mat: Material, trim_mat: Material, amp_deg: float, freq: float, phase: float) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = pivot_pos
	dyn_root.add_child(pivot)
	var cloth := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = cloth_size
	cloth.mesh = bm
	cloth.position = Vector3(0.0, -cloth_size.y * 0.5, 0.0)
	cloth.material_override = cloth_mat
	cloth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pivot.add_child(cloth)
	if trim_mat != null:
		var trim := MeshInstance3D.new()
		var tbm := BoxMesh.new()
		tbm.size = Vector3(cloth_size.x + 0.02, 0.07, cloth_size.z + 0.015)
		trim.mesh = tbm
		trim.position = Vector3(0.0, -cloth_size.y + 0.035, 0.0)
		trim.material_override = trim_mat
		trim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pivot.add_child(trim)
	sway_nodes.append({"node": pivot, "base_rot": pivot.rotation_degrees, "amp_deg": amp_deg, "freq": freq, "phase": phase})
	return pivot


static func _make_triplanar(tex_path: String, tint: Color, scale_val: float, roughness: float = 0.88, metallic: float = 0.02, normal_path: String = "", ao_path: String = "") -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = tint
	m.roughness = roughness
	m.metallic = metallic
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_triplanar_sharpness = 4.0
	m.uv1_scale = Vector3(scale_val, scale_val, scale_val)
	if tex_path != "" and (ResourceLoader.exists(tex_path) or FileAccess.file_exists(tex_path)):
		var t := Toon.tex(tex_path)
		if t != null:
			m.albedo_texture = t
			m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			m.albedo_color = Color(1, 1, 1, 1).lerp(tint, 0.52)
	if normal_path != "" and (ResourceLoader.exists(normal_path) or FileAccess.file_exists(normal_path)):
		var nt := Toon.tex(normal_path)
		if nt != null:
			m.normal_enabled = true
			m.normal_texture = nt
			m.normal_scale = 1.05
	if ao_path != "" and (ResourceLoader.exists(ao_path) or FileAccess.file_exists(ao_path)):
		var at := Toon.tex(ao_path)
		if at != null:
			m.ao_enabled = true
			m.ao_texture = at
	return m


static func _get_fire_mat(speed: float = 3.0, intensity: float = 2.6) -> ShaderMaterial:
	if _fire_shader == null and ResourceLoader.exists(FIRE_SHADER_PATH):
		_fire_shader = load(FIRE_SHADER_PATH) as Shader
	if _fire_shader == null:
		return null
	var fm := ShaderMaterial.new()
	fm.shader = _fire_shader
	fm.set_shader_parameter("speed", speed)
	fm.set_shader_parameter("intensity", intensity)
	return fm


static func _add_box(parent: Node3D, pos: Vector3, sz: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


static func _add_cyl(parent: Node3D, pos: Vector3, r_top: float, r_bot: float, h: float, mat: Material, segs: int = 16, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r_top
	cm.bottom_radius = r_bot
	cm.height = h
	cm.radial_segments = segs
	mi.mesh = cm
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


static func _add_flame_cluster(dyn_parent: Node3D, pos: Vector3, scale_val: float, intensity: float = 2.6) -> void:
	# Always add bright additive soft flame billboard core + shader flame quads so fire reads clearly in GL Compatibility
	var core_mat := StandardMaterial3D.new()
	core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	core_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	core_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	core_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	core_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	core_mat.albedo_texture = Fx.soft_tex()
	core_mat.albedo_color = Color(1.0, 0.36, 0.06, 0.88)
	var core_mi := MeshInstance3D.new()
	var core_qm := QuadMesh.new()
	core_qm.size = Vector2(0.58 * scale_val, 0.88 * scale_val)
	core_mi.mesh = core_qm
	core_mi.position = pos + Vector3(0.0, 0.36 * scale_val, 0.0)
	core_mi.material_override = core_mat
	core_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dyn_parent.add_child(core_mi)

	var inner_mat := StandardMaterial3D.new()
	inner_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	inner_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	inner_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	inner_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	inner_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	inner_mat.albedo_texture = Fx.soft_tex()
	inner_mat.albedo_color = Color(1.0, 0.68, 0.18, 0.90)
	var inner_mi := MeshInstance3D.new()
	var inner_qm := QuadMesh.new()
	inner_qm.size = Vector2(0.30 * scale_val, 0.52 * scale_val)
	inner_mi.mesh = inner_qm
	inner_mi.position = pos + Vector3(0.0, 0.24 * scale_val, 0.0)
	inner_mi.material_override = inner_mat
	inner_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dyn_parent.add_child(inner_mi)

	var fm := _get_fire_mat(3.2, intensity)
	if fm != null:
		for ang_y in [0.0, 60.0, 120.0]:
			var cf := MeshInstance3D.new()
			var qm := QuadMesh.new()
			qm.size = Vector2(0.46 * scale_val, 0.78 * scale_val)
			qm.subdivide_depth = 4
			cf.mesh = qm
			cf.position = pos + Vector3(0.0, 0.34 * scale_val, 0.0)
			cf.rotation_degrees.y = ang_y
			cf.material_override = fm
			cf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			dyn_parent.add_child(cf)


static func _ground_node_to_y(node: Node3D, target_y: float = 0.0) -> void:
	var min_y := 9999.0
	var found := false
	for ch in node.find_children("*", "MeshInstance3D", true, false):
		var mi := ch as MeshInstance3D
		if mi.mesh == null:
			continue
		var aabb := mi.mesh.get_aabb()
		var xf := Transform3D.IDENTITY
		var cur: Node = mi
		while cur != null and cur != node:
			if cur is Node3D:
				xf = (cur as Node3D).transform * xf
			cur = cur.get_parent()
		for corner_i in range(8):
			var c_local := aabb.get_endpoint(corner_i)
			var wy: float = (xf * c_local).y * node.scale.y
			min_y = minf(min_y, wy)
			found = true
	if found:
		node.position.y = target_y - min_y


static func _override_material_recursive(node: Node, mat: Material) -> void:
	if node is MeshInstance3D:
		(node as MeshInstance3D).material_override = mat
	for ch in node.get_children():
		_override_material_recursive(ch, mat)


static func _make_arena_light(parent: Node3D, pos: Vector3, col: Color, energy: float, rng: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = col
	l.light_energy = energy
	l.omni_range = rng
	l.omni_attenuation = 1.25
	l.shadow_enabled = false
	parent.add_child(l)
	return l


static func _make_particles(parent: Node3D, p_name: String, pos: Vector3, extents: Vector3, col: Color, amount: int, speed_up: float, sz: float) -> GPUParticles3D:
	var gp := GPUParticles3D.new()
	gp.name = p_name
	gp.amount = amount
	gp.lifetime = 4.6
	gp.preprocess = 1.8
	gp.position = pos
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = extents
	pm.direction = Vector3(0.12, 1.0, 0.05)
	pm.spread = 32.0
	pm.gravity = Vector3(0.0, 0.04, 0.0)
	pm.initial_velocity_min = speed_up * 0.5
	pm.initial_velocity_max = speed_up
	pm.scale_min = 0.65
	pm.scale_max = 1.35
	gp.process_material = pm
	var qm := QuadMesh.new()
	qm.size = Vector2(sz, sz)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.albedo_texture = Fx.soft_tex()
	mat.albedo_color = col
	qm.material = mat
	gp.draw_pass_1 = qm
	parent.add_child(gp)
	return gp


static func _load_glb(res_path: String) -> Node3D:
	if not ResourceLoader.exists(res_path):
		return null
	var ps := load(res_path) as PackedScene
	if ps == null:
		return null
	var inst := ps.instantiate() as Node3D
	if inst != null:
		_disable_shadows_recursive(inst)
	return inst


static func _disable_shadows_recursive(n: Node) -> void:
	if n is MeshInstance3D:
		(n as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for ch in n.get_children():
		_disable_shadows_recursive(ch)


static func _add_bronze_brazier(static_root: Node3D, dyn_root: Node3D, pos: Vector3, bronze_mat: Material, coal_mat: Material, flame_sc: float = 0.85) -> void:
	# Three tripod legs + bronze bowl + glowing embers + animated fire shader
	_add_cyl(static_root, pos + Vector3(0.0, 0.92, 0.0), 0.36, 0.24, 0.22, bronze_mat, 14)
	_add_cyl(static_root, pos + Vector3(0.0, 1.00, 0.0), 0.28, 0.28, 0.08, coal_mat, 12)
	_add_cyl(static_root, pos + Vector3(0.0, 0.78, 0.0), 0.07, 0.10, 0.26, bronze_mat, 10)
	for li in range(3):
		var a := float(li) * (TAU / 3.0) + 0.4
		var leg_p := pos + Vector3(cos(a) * 0.18, 0.44, sin(a) * 0.18)
		_add_cyl(static_root, leg_p, 0.035, 0.048, 0.92, bronze_mat, 8, Vector3(sin(a) * 14.0, 0.0, -cos(a) * 14.0))
	_add_flame_cluster(dyn_root, pos + Vector3(0.0, 0.98, 0.0), flame_sc, 2.75)


# ============================================================================
# 1. PREHISTORIC UKRAINE — Hide Tent & Mammoth-Bone Hearth Camp
# ============================================================================
static func _build_prehistoric_camp(static_root: Node3D, dyn_root: Node3D, lights: Array[OmniLight3D], particles: Array[GPUParticles3D], sway_nodes: Array[Dictionary]) -> bool:
	var earth_mat := _make_triplanar("res://assets/campaigns/pravek_ua/environment/ground/pravek_ua_forest_soil.png", Color(0.28, 0.22, 0.17), 0.35, 0.95)
	var hide_dark := _make_triplanar("res://assets/table/wood.png", Color(0.32, 0.24, 0.17), 0.48, 0.94)
	var hide_warm := _make_triplanar("res://assets/table/stone_floor.png", Color(0.42, 0.33, 0.24), 0.40, 0.92)
	var bone_mat := Toon.pbr(Color(0.76, 0.70, 0.58), "", 0.82, 0.0)
	var timber_mat := _make_triplanar("res://assets/table/wood.png", Color(0.24, 0.16, 0.10), 0.55, 0.90, 0.02, "res://assets/textures/tavern/tavern_wood_normal.png")
	var stone_mat := _make_triplanar("res://assets/table/stone_floor.png", Color(0.32, 0.30, 0.28), 0.52, 0.94, 0.02, "res://assets/textures/tavern/tavern_stone_normal.png")
	var ember_mat := Toon.pbr(Color(0.95, 0.38, 0.08), "", 0.9, 0.0)
	ember_mat.emission_enabled = true
	ember_mat.emission = Color(1.0, 0.42, 0.10)
	ember_mat.emission_energy_multiplier = 2.0

	# Packed-earth perimeter floor surrounding table
	_add_box(static_root, Vector3(0.0, -0.10, -0.6), Vector3(16.0, 0.2, 14.0), earth_mat)
	# Hide rugs resting beside/behind table outside protected play zone
	_add_box(static_root, Vector3(-3.8, 0.015, -1.6), Vector3(2.1, 0.03, 3.4), hide_warm, Vector3(0, 12, 0))
	_add_box(static_root, Vector3(3.9, 0.015, -1.8), Vector3(2.2, 0.03, 3.2), hide_warm, Vector3(0, -14, 0))

	# Curved hide tent canopy walls & lashed timber/mammoth-bone ribs arching around sides & rear
	for side in [-1.0, 1.0]:
		# Sloped animal-hide tent wall panels
		_add_box(static_root, Vector3(side * 5.1, 1.9, -1.4), Vector3(0.28, 4.4, 9.2), hide_dark, Vector3(0, 0, side * 14.0))
		# Diagonal hide roof flaps
		_add_box(static_root, Vector3(side * 3.1, 4.05, -1.4), Vector3(4.6, 0.24, 9.6), hide_dark, Vector3(0, 0, side * -26.0))
		# Curved mammoth-rib / timber structural arches
		for rz in [-4.5, -2.6, -0.7, 1.2]:
			_add_cyl(static_root, Vector3(side * 4.55, 2.0, rz), 0.11, 0.17, 4.6, timber_mat, 10, Vector3(0, 0, side * 16.0))
			_add_cyl(static_root, Vector3(side * 2.55, 4.10, rz), 0.08, 0.12, 4.2, bone_mat, 10, Vector3(0, 0, side * -60.0))

	# Rear tent walls flanking open archway showing twilight prehistoric steppe!
	_add_box(static_root, Vector3(-4.1, 2.1, -5.1), Vector3(3.4, 4.4, 0.28), hide_dark, Vector3(0, 8, 0))
	_add_box(static_root, Vector3(4.1, 2.1, -5.1), Vector3(3.4, 4.4, 0.28), hide_dark, Vector3(0, -8, 0))
	_add_box(static_root, Vector3(0.0, 4.05, -5.1), Vector3(5.6, 1.4, 0.30), hide_dark)
	# P8-17: Layered mammoth-tusk & lashed timber pole entrance gates with grounded stone bases & draped hides
	var rawhide_mat := Toon.pbr(Color(0.28, 0.19, 0.12), "", 0.94, 0.0)
	var flint_mat := Toon.pbr(Color(0.22, 0.22, 0.24), "", 0.58, 0.08)
	var fur_mat := Toon.pbr(Color(0.46, 0.36, 0.25), "", 0.98, 0.0)
	# Heavy upper cross-lintel timber beam bridging gate poles
	_add_cyl(static_root, Vector3(0.0, 3.68, -4.86), 0.13, 0.14, 5.45, timber_mat, 10, Vector3(0, 0, 90))
	for side in [-1.0, 1.0]:
		var s := float(side)
		# Grounded heavy river-stone portal anchor base
		_add_cyl(static_root, Vector3(s * 2.55, 0.20, -4.82), 0.38, 0.50, 0.44, stone_mat, 9)
		_add_cyl(static_root, Vector3(s * 2.86, 0.14, -4.66), 0.26, 0.34, 0.30, stone_mat, 8)
		# Twin lashed dark timber gate uprights + diagonal shoulder brace
		_add_cyl(static_root, Vector3(s * 2.66, 1.92, -4.88), 0.11, 0.15, 3.92, timber_mat, 10, Vector3(0, 0, s * -3.5))
		_add_cyl(static_root, Vector3(s * 2.30, 3.22, -4.86), 0.075, 0.085, 1.25, timber_mat, 8, Vector3(0, 0, s * -48.0))
		# Rawhide lashing bands gripping pole/tusk joints
		for ly in [1.15, 2.35, 3.45]:
			_add_cyl(static_root, Vector3(s * 2.56, ly, -4.84), 0.17, 0.17, 0.09, rawhide_mat, 10)
		# Outer + inner curved mammoth-tusk portal framing
		_add_cyl(static_root, Vector3(s * 2.50, 1.85, -4.76), 0.09, 0.19, 4.0, bone_mat, 12, Vector3(0, 0, s * -12.0))
		_add_cyl(static_root, Vector3(s * 1.62, 3.46, -4.76), 0.07, 0.13, 2.4, bone_mat, 10, Vector3(0, 0, s * -54.0))
		_add_cyl(static_root, Vector3(s * 2.24, 1.72, -4.66), 0.065, 0.125, 3.55, bone_mat, 10, Vector3(0, 0, s * -10.0))
		_add_cyl(static_root, Vector3(s * 1.48, 3.28, -4.66), 0.05, 0.095, 2.05, bone_mat, 10, Vector3(0, 0, s * -50.0))
		# Draped stitched hide valances anchored to the portal beam with bone toggles
		_add_box(static_root, Vector3(s * 2.16, 3.04, -4.70), Vector3(0.76, 1.18, 0.07), hide_warm, Vector3(0, s * 8.0, s * -6.0))
		_add_cyl(static_root, Vector3(s * 2.16, 3.56, -4.64), 0.032, 0.032, 0.34, bone_mat, 7, Vector3(0, 0, 90))
	# Central bone-tipped hide crown hanging slightly from upper lintel (well above sightline)
	_add_box(static_root, Vector3(0.0, 3.56, -4.74), Vector3(2.40, 0.42, 0.06), hide_warm)
	for bx_t in [-0.72, 0.0, 0.72]:
		_add_cyl(static_root, Vector3(bx_t, 3.36, -4.70), 0.025, 0.032, 0.28, bone_mat, 6)

	# Stone hearth campfire on safe left perimeter + crackling firelight + rising embers
	var fire_pos := Vector3(-3.85, 0.0, -3.15)
	for si in range(11):
		var a := float(si) * (TAU / 11.0)
		_add_cyl(static_root, fire_pos + Vector3(cos(a) * 0.56, 0.11, sin(a) * 0.56), 0.16, 0.21, 0.22, stone_mat, 8)
	_add_cyl(static_root, fire_pos + Vector3(0, 0.06, 0), 0.44, 0.48, 0.12, ember_mat, 10)
	_add_cyl(static_root, fire_pos + Vector3(0, 0.18, 0), 0.06, 0.08, 0.88, timber_mat, 8, Vector3(0, 18, 72))
	_add_cyl(static_root, fire_pos + Vector3(0, 0.18, 0), 0.06, 0.08, 0.88, timber_mat, 8, Vector3(0, -42, -70))
	_add_flame_cluster(dyn_root, fire_pos + Vector3(0, 0.14, 0), 1.45, 3.1)

	# P8-17: Right-side crude mammoth-bone & stone slab rack with lashed fur tools (strictly outside PROTECTED_MAX x=2.35)
	var rack_pos := Vector3(3.88, 0.0, -1.78)
	# Two grounded dark stone slab pillar bases
	_add_cyl(static_root, rack_pos + Vector3(0.0, 0.26, -0.68), 0.28, 0.38, 0.56, stone_mat, 8)
	_add_cyl(static_root, rack_pos + Vector3(0.0, 0.26, 0.68), 0.28, 0.38, 0.56, stone_mat, 8)
	# Split basalt stone workbench slab resting across the bases
	_add_box(static_root, rack_pos + Vector3(0.0, 0.58, 0.0), Vector3(0.76, 0.14, 1.72), stone_mat, Vector3(0.0, -8.0, 0.0))
	# Lashed timber uprights & curved mammoth-rib rack frame rising above the slab
	for rz_off in [-0.68, 0.68]:
		_add_cyl(static_root, rack_pos + Vector3(0.18, 1.05, rz_off), 0.065, 0.088, 1.86, timber_mat, 8, Vector3(0.0, 0.0, -4.0))
		_add_cyl(static_root, rack_pos + Vector3(0.08, 1.56, rz_off), 0.048, 0.072, 1.15, bone_mat, 8, Vector3(0.0, 0.0, 26.0))
		_add_cyl(static_root, rack_pos + Vector3(0.18, 0.66, rz_off), 0.10, 0.10, 0.07, rawhide_mat, 8)
		_add_cyl(static_root, rack_pos + Vector3(0.16, 1.72, rz_off), 0.095, 0.095, 0.07, rawhide_mat, 8)
	# Upper horizontal lashed bone crossbar
	_add_cyl(static_root, rack_pos + Vector3(0.18, 1.74, 0.0), 0.052, 0.062, 1.68, bone_mat, 9, Vector3(90.0, -8.0, 0.0))
	# Rolled stitched hide/fur bundle resting on the stone slab
	_add_cyl(static_root, rack_pos + Vector3(-0.08, 0.78, -0.32), 0.14, 0.15, 0.68, fur_mat, 10, Vector3(90.0, 14.0, 0.0))
	_add_cyl(static_root, rack_pos + Vector3(-0.08, 0.78, -0.46), 0.155, 0.155, 0.05, rawhide_mat, 10, Vector3(90.0, 14.0, 0.0))
	_add_cyl(static_root, rack_pos + Vector3(-0.08, 0.78, -0.18), 0.155, 0.155, 0.05, rawhide_mat, 10, Vector3(90.0, 14.0, 0.0))
	# Stone-head scraper mallet lashed with fur wrap resting on slab front
	_add_cyl(static_root, rack_pos + Vector3(-0.10, 0.69, 0.42), 0.032, 0.036, 0.56, timber_mat, 7, Vector3(90.0, -28.0, 0.0))
	_add_box(static_root, rack_pos + Vector3(-0.22, 0.72, 0.62), Vector3(0.16, 0.12, 0.22), flint_mat, Vector3(0.0, -28.0, 0.0))
	_add_cyl(static_root, rack_pos + Vector3(-0.19, 0.70, 0.54), 0.048, 0.052, 0.14, fur_mat, 8, Vector3(90.0, -28.0, 0.0))
	# Flint-tipped hunting spear with fur grip leaning against rack frame
	_add_cyl(static_root, rack_pos + Vector3(-0.18, 1.02, 0.76), 0.024, 0.028, 2.15, timber_mat, 7, Vector3(-14.0, 0.0, -10.0))
	_add_cyl(static_root, rack_pos + Vector3(-0.05, 1.88, 0.54), 0.008, 0.055, 0.26, flint_mat, 5, Vector3(-14.0, 0.0, -10.0))
	_add_cyl(static_root, rack_pos + Vector3(-0.12, 1.50, 0.64), 0.036, 0.038, 0.22, fur_mat, 7, Vector3(-14.0, 0.0, -10.0))

	# Authentic prehistoric GLB props grounded flush to floor outside gameplay clearance box
	var prop_specs := [
		{"path": "res://assets/campaigns/pravek_ua/environment/buildings/prv_bone_totem_shelter.glb", "pos": Vector3(3.95, 0.0, -3.75), "sc": 0.95, "yaw": -28.0},
		{"path": "res://assets/campaigns/pravek_ua/environment/buildings/prv_drying_rack_frame.glb", "pos": Vector3(4.15, 0.0, -1.55), "sc": 0.78, "yaw": -68.0},
		{"path": "res://assets/campaigns/pravek_ua/environment/rocks/rock_boulder_a.glb", "pos": Vector3(4.35, 0.0, -2.55), "sc": 0.85, "yaw": 22.0},
		{"path": "res://assets/campaigns/pravek_ua/environment/rocks/rock_slab_b.glb", "pos": Vector3(-3.35, 0.0, -4.40), "sc": 0.72, "yaw": -14.0},
		{"path": "res://assets/campaigns/pravek_ua/environment/trees/tree_scots_pine.glb", "pos": Vector3(-3.2, 0.0, -9.2), "sc": 1.35, "yaw": 12.0},
		{"path": "res://assets/campaigns/pravek_ua/environment/trees/tree_spruce_taiga.glb", "pos": Vector3(2.9, 0.0, -10.0), "sc": 1.45, "yaw": -40.0},
		{"path": "res://assets/campaigns/pravek_ua/environment/trees/tree_birch_steppe.glb", "pos": Vector3(0.4, 0.0, -11.4), "sc": 1.15, "yaw": 74.0},
	]
	for ps in prop_specs:
		var inst := _load_glb(str(ps["path"]))
		if inst != null:
			inst.position = ps["pos"] as Vector3
			inst.rotation_degrees.y = float(ps["yaw"])
			inst.scale = Vector3.ONE * float(ps["sc"])
			_ground_node_to_y(inst, 0.0)
			static_root.add_child(inst)

	# Distant twilight steppe ridge silhouette beyond open tent entrance
	var ridge_mat := Toon.pbr(Color(0.11, 0.12, 0.16), "", 1.0, 0.0)
	_add_box(static_root, Vector3(0.0, -0.35, -13.5), Vector3(24.0, 2.2, 3.0), ridge_mat, Vector3(6, 0, 0))
	_add_cyl(static_root, Vector3(-4.5, 0.4, -13.8), 1.8, 5.2, 3.8, ridge_mat, 10)
	_add_cyl(static_root, Vector3(4.8, 0.6, -14.2), 2.1, 5.8, 4.2, ridge_mat, 10)

	# 2 non-shadow lights (campfire + cool dusk entrance bounce) -> total scene lights <= 6!
	lights.append(_make_arena_light(dyn_root, fire_pos + Vector3(0.35, 1.15, 0.35), Color(1.0, 0.50, 0.16), 2.95, 8.8))
	lights.append(_make_arena_light(dyn_root, Vector3(2.8, 2.2, -4.6), Color(0.56, 0.68, 0.88), 0.95, 7.6))
	# Warm ground illumination pool bouncing from the campfire onto the packed earth
	var glow_pool := MeshInstance3D.new()
	glow_pool.name = "PravekFireGlowPool"
	var gpq := QuadMesh.new()
	gpq.size = Vector2(3.6, 3.6)
	glow_pool.mesh = gpq
	glow_pool.position = fire_pos + Vector3(0.0, 0.018, 0.0)
	glow_pool.rotation_degrees.x = -90.0
	var gpm := StandardMaterial3D.new()
	gpm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gpm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gpm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	gpm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	gpm.albedo_texture = Fx.soft_tex()
	gpm.albedo_color = Color(1.0, 0.48, 0.14, 0.26)
	glow_pool.material_override = gpm
	glow_pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dyn_root.add_child(glow_pool)
	# Crisp fiery sparks/embers (no pale white dots!) + curling rising campfire smoke plume
	particles.append(_make_particles(dyn_root, "PravekCampEmbers", fire_pos + Vector3(0.0, 0.48, 0.0), Vector3(0.36, 0.18, 0.36), Color(1.0, 0.44, 0.08, 0.92), 40, 0.88, 0.036))
	particles.append(_make_smoke_particles(dyn_root, "PravekCampSmoke", fire_pos + Vector3(0.0, 0.96, 0.0), Vector3(0.28, 0.18, 0.28), 22))
	# Gently swaying doorway hide strips & lashed rawhide ties (zero extra lights)
	var drape_mat := Toon.pbr(Color(0.36, 0.25, 0.17), "", 0.92, 0.0)
	var bone_trim := Toon.pbr(Color(0.76, 0.68, 0.54), "", 0.82, 0.0)
	_make_sway_banner(dyn_root, sway_nodes, Vector3(-2.15, 3.25, -3.95), Vector3(0.46, 1.35, 0.035), drape_mat, bone_trim, 3.8, 1.05, 0.2)
	_make_sway_banner(dyn_root, sway_nodes, Vector3(2.15, 3.25, -3.95), Vector3(0.46, 1.28, 0.035), drape_mat, bone_trim, 3.6, 0.95, 1.7)
	return true


static func _make_smoke_particles(parent: Node3D, p_name: String, pos: Vector3, extents: Vector3, amount: int) -> GPUParticles3D:
	var gp := GPUParticles3D.new()
	gp.name = p_name
	gp.amount = amount
	gp.lifetime = 4.2
	gp.preprocess = 2.0
	gp.position = pos
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = extents
	pm.direction = Vector3(0.18, 1.0, 0.06)
	pm.spread = 22.0
	pm.gravity = Vector3(0.06, 0.05, 0.0)
	pm.initial_velocity_min = 0.52
	pm.initial_velocity_max = 0.96
	pm.scale_min = 0.55
	pm.scale_max = 1.45
	var grad := Gradient.new()
	grad.set_color(0, Color(0.30, 0.27, 0.24, 0.0))
	grad.add_point(0.18, Color(0.32, 0.29, 0.26, 0.38))
	grad.add_point(0.65, Color(0.26, 0.24, 0.22, 0.24))
	grad.set_color(1, Color(0.20, 0.19, 0.18, 0.0))
	var gtex := GradientTexture1D.new()
	gtex.gradient = grad
	pm.color_ramp = gtex
	gp.process_material = pm
	var qm := QuadMesh.new()
	qm.size = Vector2(0.86, 0.86)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = Fx.soft_tex()
	mat.albedo_color = Color(0.36, 0.33, 0.30, 1.0)
	qm.material = mat
	gp.draw_pass_1 = qm
	parent.add_child(gp)
	return gp


# ============================================================================
# 2. ANCIENT EGYPT — Limestone Pyramid / Temple Sanctum Chamber
# ============================================================================
static func _build_egypt_temple(static_root: Node3D, dyn_root: Node3D, lights: Array[OmniLight3D], particles: Array[GPUParticles3D], sway_nodes: Array[Dictionary]) -> bool:
	var limestone_mat := _make_triplanar("res://assets/textures/environments/egypt_stage1/egypt_limestone_ashlar_albedo.png", Color(0.56, 0.46, 0.34), 0.38, 0.92, 0.02, "res://assets/textures/environments/egypt_stage1/egypt_limestone_ashlar_normal.png")
	var floor_mat := _make_triplanar("res://assets/textures/environments/egypt_stage1/egypt_flagstone_road_albedo.png", Color(0.48, 0.40, 0.30), 0.36, 0.90, 0.02, "res://assets/textures/environments/egypt_stage1/egypt_flagstone_road_normal.png")
	var frieze_mat := _make_triplanar("res://assets/textures/environments/egypt_stage1/egypt_lapis_gold_frieze_albedo.png", Color(0.95, 0.88, 0.72), 0.55, 0.62, 0.22, "res://assets/textures/environments/egypt_stage1/egypt_lapis_gold_frieze_normal.png")
	var lapis_mat := Toon.pbr(Color(0.11, 0.22, 0.46), "", 0.48, 0.25)
	var gold_mat := Toon.pbr(Color(0.86, 0.68, 0.26), "", 0.28, 0.88)
	var bronze_mat := Toon.pbr(Color(0.46, 0.34, 0.18), "", 0.38, 0.78)
	var coal_mat := Toon.pbr(Color(0.92, 0.42, 0.10), "", 0.9, 0.0)
	coal_mat.emission_enabled = true
	coal_mat.emission = Color(1.0, 0.46, 0.12)
	coal_mat.emission_energy_multiplier = 1.9

	# Flagstone sanctum floor & monumental battered limestone walls
	_add_box(static_root, Vector3(0.0, -0.10, -0.5), Vector3(15.0, 0.2, 13.0), floor_mat)
	# Back wall with recessed central shrine niche
	_add_box(static_root, Vector3(0.0, 2.55, -5.45), Vector3(13.8, 5.2, 0.45), limestone_mat)
	_add_box(static_root, Vector3(-4.1, 2.55, -5.12), Vector3(4.8, 5.1, 0.38), limestone_mat)
	_add_box(static_root, Vector3(4.1, 2.55, -5.12), Vector3(4.8, 5.1, 0.38), limestone_mat)
	# Lapis-and-gold decorative frieze band wrapping the sanctuary walls
	_add_box(static_root, Vector3(0.0, 3.68, -4.98), Vector3(12.8, 0.56, 0.16), frieze_mat)
	for side in [-1.0, 1.0]:
		_add_box(static_root, Vector3(side * 5.6, 2.55, -0.2), Vector3(0.55, 5.2, 12.2), limestone_mat, Vector3(0, 0, side * 5.0))
		_add_box(static_root, Vector3(side * 5.18, 3.68, -0.2), Vector3(0.16, 0.56, 11.4), frieze_mat)
	# Massive stone lintel ceiling beams & roof slab
	_add_box(static_root, Vector3(0.0, 4.95, -0.2), Vector3(13.6, 0.35, 12.6), limestone_mat)
	for bz in [-4.5, -2.0, 0.5]:
		_add_box(static_root, Vector3(0.0, 4.48, bz), Vector3(11.8, 0.46, 0.62), limestone_mat)
		_add_box(static_root, Vector3(0.0, 4.22, bz), Vector3(11.8, 0.10, 0.66), gold_mat)

	# Fluted sandstone lotus-capital temple columns with lapis & gold collars
	for col_p in [Vector3(-3.35, 0.0, -4.15), Vector3(3.35, 0.0, -4.15), Vector3(-4.45, 0.0, -1.35), Vector3(4.45, 0.0, -1.35)]:
		_add_cyl(static_root, col_p + Vector3(0, 0.22, 0), 0.58, 0.64, 0.44, limestone_mat, 16)
		_add_cyl(static_root, col_p + Vector3(0, 2.15, 0), 0.39, 0.48, 3.45, limestone_mat, 16)
		_add_cyl(static_root, col_p + Vector3(0, 3.55, 0), 0.43, 0.43, 0.20, lapis_mat, 16)
		_add_cyl(static_root, col_p + Vector3(0, 3.70, 0), 0.45, 0.45, 0.08, gold_mat, 16)
		_add_cyl(static_root, col_p + Vector3(0, 4.02, 0), 0.66, 0.41, 0.58, limestone_mat, 12)
		_add_box(static_root, col_p + Vector3(0, 4.38, 0), Vector3(1.18, 0.20, 1.18), limestone_mat)

	# Monumental sculpted Egyptian sanctuary portal + 3D winged solar disc (clean geometric relief, zero pseudo-text!)
	for side in [-1.0, 1.0]:
		_add_box(static_root, Vector3(side * 1.65, 1.95, -5.05), Vector3(0.55, 3.9, 0.42), limestone_mat)
		_add_box(static_root, Vector3(side * 1.65, 1.95, -4.82), Vector3(0.28, 3.4, 0.06), frieze_mat)
	# Stepped cavetto cornice
	_add_box(static_root, Vector3(0.0, 3.98, -4.92), Vector3(4.2, 0.34, 0.58), limestone_mat)
	_add_box(static_root, Vector3(0.0, 4.22, -4.82), Vector3(4.6, 0.22, 0.72), lapis_mat)
	# Winged Solar Disc emblem
	_add_cyl(static_root, Vector3(0.0, 3.48, -4.74), 0.26, 0.26, 0.14, gold_mat, 20, Vector3(90, 0, 0))
	for side in [-1.0, 1.0]:
		_add_box(static_root, Vector3(side * 0.72, 3.50, -4.76), Vector3(1.05, 0.18, 0.08), gold_mat, Vector3(0, 0, side * 7.0))
		_add_box(static_root, Vector3(side * 0.86, 3.36, -4.77), Vector3(0.78, 0.10, 0.06), lapis_mat, Vector3(0, 0, side * 12.0))
	# Clean carved stone sun-ray relief inside niche
	_add_box(static_root, Vector3(0.0, 1.95, -5.18), Vector3(2.7, 3.4, 0.08), lapis_mat)
	_add_cyl(static_root, Vector3(0.0, 2.35, -5.10), 0.62, 0.62, 0.06, gold_mat, 24, Vector3(90, 0, 0))
	_add_cyl(static_root, Vector3(0.0, 2.35, -5.06), 0.44, 0.44, 0.06, limestone_mat, 24, Vector3(90, 0, 0))

	# Flanking bronze tripod oil braziers & sandstone offering amphorae
	_add_bronze_brazier(static_root, dyn_root, Vector3(-2.72, 0.0, -3.55), bronze_mat, coal_mat, 1.12)
	_add_bronze_brazier(static_root, dyn_root, Vector3(2.72, 0.0, -3.55), bronze_mat, coal_mat, 1.12)
	for ux in [-3.95, 3.95]:
		_add_box(static_root, Vector3(ux, 0.35, -3.45), Vector3(0.68, 0.70, 0.68), limestone_mat)
		_add_cyl(static_root, Vector3(ux, 0.98, -3.45), 0.16, 0.23, 0.56, bronze_mat, 14)
		_add_cyl(static_root, Vector3(ux, 1.32, -3.45), 0.10, 0.08, 0.18, gold_mat, 12)

	# 2 warm torch lights + golden dust motes -> total scene lights <= 6!
	lights.append(_make_arena_light(dyn_root, Vector3(-2.65, 1.55, -3.20), Color(1.0, 0.68, 0.28), 1.65, 8.2))
	lights.append(_make_arena_light(dyn_root, Vector3(2.65, 1.55, -3.20), Color(1.0, 0.68, 0.28), 1.65, 8.2))
	particles.append(_make_particles(dyn_root, "EgyptTempleDust", Vector3(0.0, 2.2, -1.5), Vector3(3.4, 1.3, 2.4), Color(1.0, 0.85, 0.45, 0.42), 52, 0.08, 0.032))
	# Gently billowing lapis-and-gold royal temple sanctuary linen banners
	_make_sway_banner(dyn_root, sway_nodes, Vector3(-2.15, 3.68, -4.18), Vector3(0.56, 1.55, 0.035), lapis_mat, gold_mat, 3.2, 0.88, 0.6)
	_make_sway_banner(dyn_root, sway_nodes, Vector3(2.15, 3.68, -4.18), Vector3(0.56, 1.55, 0.035), lapis_mat, gold_mat, 3.0, 0.82, 2.1)
	return true


# ============================================================================
# 3. IMPERIAL ROME — Marble Praetorium / Command Atrium
# ============================================================================
static func _build_rome_atrium(static_root: Node3D, dyn_root: Node3D, lights: Array[OmniLight3D], particles: Array[GPUParticles3D], sway_nodes: Array[Dictionary]) -> bool:
	# Cool carved travertine-marble palette (clearly distinct from Egypt's warm yellow sandstone!)
	var travertine_mat := _make_triplanar("res://assets/table/stone_floor.png", Color(0.56, 0.54, 0.52), 0.32, 0.68, 0.05, "res://assets/textures/tavern/tavern_stone_normal.png")
	var floor_mat := _make_triplanar("res://assets/campaigns/rim/environment/ground/rim_mediterranean_earth.png", Color(0.46, 0.36, 0.30), 0.42, 0.84, 0.02)
	var dusk_stone_mat := Toon.pbr(Color(0.22, 0.20, 0.24), "", 0.94, 0.0)
	var marble_dark := Toon.pbr(Color(0.28, 0.22, 0.22), "", 0.42, 0.08)
	var crimson_mat := Toon.pbr(Color(0.56, 0.11, 0.12), "", 0.84, 0.0)
	var gold_mat := Toon.pbr(Color(0.88, 0.70, 0.28), "", 0.26, 0.90)
	var cedar_mat := _make_triplanar("res://assets/table/wood.png", Color(0.26, 0.16, 0.11), 0.55, 0.78, 0.03, "res://assets/textures/tavern/tavern_wood_normal.png")
	var bronze_mat := Toon.pbr(Color(0.48, 0.36, 0.20), "", 0.34, 0.82)
	var coal_mat := Toon.pbr(Color(0.95, 0.40, 0.10), "", 0.9, 0.0)
	coal_mat.emission_enabled = true
	coal_mat.emission = Color(1.0, 0.45, 0.12)
	coal_mat.emission_energy_multiplier = 1.9

	# Terracotta-and-marble atrium floor perimeter
	_add_box(static_root, Vector3(0.0, -0.10, -0.5), Vector3(15.0, 0.2, 13.0), floor_mat)
	# Side atrium colonnade walls
	for side in [-1.0, 1.0]:
		_add_box(static_root, Vector3(side * 5.6, 2.55, -0.2), Vector3(0.45, 5.1, 12.2), travertine_mat)
		_add_box(static_root, Vector3(side * 5.28, 0.55, -0.2), Vector3(0.22, 1.1, 11.4), marble_dark)
	# Rear semicircular colonnade arch entablature (open view to aqueduct skyline!)
	_add_box(static_root, Vector3(0.0, 4.35, -5.0), Vector3(12.2, 0.95, 0.55), travertine_mat)
	_add_box(static_root, Vector3(0.0, 3.84, -4.92), Vector3(12.2, 0.14, 0.62), gold_mat)
	# Coffered dark cedar ceiling beams
	_add_box(static_root, Vector3(0.0, 4.95, -0.2), Vector3(13.2, 0.28, 12.4), cedar_mat)
	for bz in [-4.2, -1.8, 0.6]:
		_add_box(static_root, Vector3(0.0, 4.55, bz), Vector3(11.6, 0.34, 0.38), cedar_mat)

	# Fluted Roman Doric/Ionic marble columns flanking rear & sides
	for col_p in [Vector3(-3.35, 0.0, -4.90), Vector3(0.0, 0.0, -4.90), Vector3(3.35, 0.0, -4.90), Vector3(-4.45, 0.0, -1.65), Vector3(4.45, 0.0, -1.65)]:
		if absf(col_p.x) < 0.2:
			continue # Keep center rear open behind opponent!
		_add_box(static_root, col_p + Vector3(0, 0.18, 0), Vector3(0.95, 0.36, 0.95), marble_dark)
		_add_cyl(static_root, col_p + Vector3(0, 2.08, 0), 0.33, 0.38, 3.45, travertine_mat, 18)
		_add_cyl(static_root, col_p + Vector3(0, 3.74, 0), 0.44, 0.34, 0.24, travertine_mat, 18)
		_add_box(static_root, col_p + Vector3(0, 3.90, 0), Vector3(0.92, 0.14, 0.92), marble_dark)

	# Sculpted semicircular arch segments spanning rear colonnade opening
	for ax in [-1.72, 1.72]:
		for si in range(7):
			var t := float(si) / 6.0
			var ang := lerpf(0.18, PI - 0.18, t)
			var vx: float = float(ax) + cos(ang) * 1.56
			var vy: float = 2.92 + sin(ang) * 0.92
			_add_box(static_root, Vector3(vx, vy, -4.95), Vector3(0.46, 0.28, 0.46), travertine_mat, Vector3(0, 0, rad_to_deg(ang - PI * 0.5)))

	# Imperial crimson-and-gold legionary Vexillum standards flanking the atrium
	for side in [-1.0, 1.0]:
		var s_f := float(side)
		var bx: float = s_f * 3.85
		var bz := -3.55
		_add_cyl(static_root, Vector3(bx, 1.90, bz), 0.035, 0.045, 3.8, gold_mat, 8)
		_add_cyl(static_root, Vector3(bx, 3.48, bz), 0.028, 0.028, 0.95, gold_mat, 8, Vector3(0, 0, 90))
		# Hinged waving crimson-and-gold legionary vexillum banner cloth in dyn_root
		var vx_pivot := _make_sway_banner(dyn_root, sway_nodes, Vector3(bx, 3.44, bz + 0.02), Vector3(0.76, 1.38, 0.04), crimson_mat, gold_mat, 3.2, 1.05, 0.5 + s_f * 0.9)
		_add_cyl(vx_pivot, Vector3(0.0, -0.58, 0.03), 0.20, 0.20, 0.04, gold_mat, 16, Vector3(90, 0, 0))
		_add_cyl(vx_pivot, Vector3(0.0, -0.58, 0.05), 0.13, 0.13, 0.04, crimson_mat, 16, Vector3(90, 0, 0))
		# Decorative curved legionary scutum shield with gold border trim & standing pilum spear
		var sh_pos := Vector3(s_f * 4.55, 0.86, -3.25)
		_add_box(static_root, sh_pos, Vector3(0.08, 1.18, 0.70), crimson_mat, Vector3(0, s_f * 16.0, s_f * -8.0))
		_add_box(static_root, sh_pos + Vector3(0.0, 0.58, 0.0), Vector3(0.10, 0.07, 0.74), gold_mat, Vector3(0, s_f * 16.0, s_f * -8.0))
		_add_box(static_root, sh_pos + Vector3(0.0, -0.58, 0.0), Vector3(0.10, 0.07, 0.74), gold_mat, Vector3(0, s_f * 16.0, s_f * -8.0))
		_add_cyl(static_root, sh_pos + Vector3(-s_f * 0.06, 0.0, 0.0), 0.14, 0.14, 0.09, gold_mat, 14, Vector3(0, 0, 90))
		_add_cyl(static_root, Vector3(s_f * 4.40, 1.50, -3.65), 0.022, 0.026, 3.0, bronze_mat, 8, Vector3(0, 0, s_f * 6.0))

	# Flanking bronze tripod braziers
	_add_bronze_brazier(static_root, dyn_root, Vector3(-2.65, 0.0, -3.65), bronze_mat, coal_mat, 1.10)
	_add_bronze_brazier(static_root, dyn_root, Vector3(2.65, 0.0, -3.65), bronze_mat, coal_mat, 1.10)

	# Distant Roman aqueduct & triumphal arch shaded as moody twilight stone silhouettes
	var aq := _load_glb("res://assets/models/env_kits/rome/rome_aqueduct_span.glb")
	if aq != null:
		_override_material_recursive(aq, dusk_stone_mat)
		aq.position = Vector3(0.0, -0.3, -11.5)
		aq.scale = Vector3.ONE * 1.45
		static_root.add_child(aq)
	var arch := _load_glb("res://assets/models/env_kits/rome/rome_triumphal_arch.glb")
	if arch != null:
		_override_material_recursive(arch, dusk_stone_mat)
		arch.position = Vector3(-4.2, -0.2, -10.6)
		arch.rotation_degrees.y = 24.0
		arch.scale = Vector3.ONE * 1.15
		static_root.add_child(arch)

	# 2 warm terracotta-amber brazier lights + subtle warm dusk dust -> total scene lights <= 6!
	lights.append(_make_arena_light(dyn_root, Vector3(-2.55, 1.55, -3.30), Color(1.0, 0.64, 0.32), 1.85, 8.2))
	lights.append(_make_arena_light(dyn_root, Vector3(2.55, 1.55, -3.30), Color(1.0, 0.64, 0.32), 1.85, 8.2))
	particles.append(_make_particles(dyn_root, "RomeAtriumDust", Vector3(0.0, 2.2, -1.6), Vector3(3.2, 1.2, 2.4), Color(1.0, 0.78, 0.56, 0.36), 36, 0.07, 0.028))
	return true


# ============================================================================
# 4. VIKINGS — Carved Timber Norse Mead-Hall & Aurora Fjord Window
# ============================================================================
static func _build_norse_meadhall(static_root: Node3D, dyn_root: Node3D, lights: Array[OmniLight3D], particles: Array[GPUParticles3D], sway_nodes: Array[Dictionary]) -> bool:
	var timber_dark := _make_triplanar("res://assets/table/wood.png", Color(0.20, 0.16, 0.14), 0.45, 0.88, 0.04, "res://assets/textures/tavern/tavern_wood_normal.png")
	var timber_carved := _make_triplanar("res://assets/table/wood.png", Color(0.32, 0.24, 0.18), 0.52, 0.82, 0.06)
	var stone_mat := _make_triplanar("res://assets/table/stone_floor.png", Color(0.26, 0.29, 0.34), 0.38, 0.90, 0.04, "res://assets/textures/tavern/tavern_stone_normal.png")
	var iron_mat := Toon.pbr(Color(0.22, 0.25, 0.29), "", 0.44, 0.82)
	var banner_mat := Toon.pbr(Color(0.14, 0.26, 0.38), "", 0.86, 0.0)
	var rune_mat := Toon.pbr(Color(0.32, 0.62, 0.78), "", 0.45, 0.12)
	rune_mat.emission_enabled = true
	rune_mat.emission = Color(0.28, 0.58, 0.74)
	rune_mat.emission_energy_multiplier = 0.72
	var shield_red := Toon.pbr(Color(0.36, 0.12, 0.11), "", 0.86, 0.04)
	var shield_blue := Toon.pbr(Color(0.11, 0.19, 0.30), "", 0.86, 0.04)
	var gold_trim := Toon.pbr(Color(0.76, 0.60, 0.30), "", 0.38, 0.72)
	var aurora_mat := StandardMaterial3D.new()
	aurora_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	aurora_mat.albedo_color = Color(0.045, 0.105, 0.165)
	var ember_mat := Toon.pbr(Color(0.95, 0.42, 0.12), "", 0.9, 0.0)
	ember_mat.emission_enabled = true
	ember_mat.emission = Color(1.0, 0.46, 0.14)
	ember_mat.emission_energy_multiplier = 1.9

	_add_box(static_root, Vector3(0.0, -0.10, -0.5), Vector3(15.0, 0.2, 13.0), timber_dark)
	# Rear gable opening toward twilight fjord aurora
	_add_box(static_root, Vector3(0.0, 2.2, -7.2), Vector3(12.8, 5.4, 0.25), aurora_mat)
	_add_box(static_root, Vector3(-4.2, 2.45, -5.2), Vector3(4.2, 5.0, 0.42), timber_dark)
	_add_box(static_root, Vector3(4.2, 2.45, -5.2), Vector3(4.2, 5.0, 0.42), timber_dark)
	_add_box(static_root, Vector3(0.0, 4.15, -5.2), Vector3(5.6, 1.35, 0.46), timber_carved)
	for side in [-1.0, 1.0]:
		_add_box(static_root, Vector3(side * 5.45, 2.45, -0.4), Vector3(0.45, 5.0, 12.2), timber_dark)
		_add_box(static_root, Vector3(side * 3.15, 4.25, -0.6), Vector3(5.2, 0.26, 12.0), timber_dark, Vector3(0, 0, side * -28.0))
		# Stave hall carved pillars
		for pz in [-4.5, -1.7, 1.1]:
			_add_cyl(static_root, Vector3(side * 4.35, 2.2, pz), 0.22, 0.26, 4.4, timber_carved, 10)
			_add_cyl(static_root, Vector3(side * 4.35, 0.26, pz), 0.34, 0.38, 0.52, stone_mat, 8)
		# Standing carved runestone pillars flanking fjord arch
		_add_box(static_root, Vector3(side * 2.55, 1.65, -4.75), Vector3(0.68, 3.3, 0.34), stone_mat, Vector3(0, side * 12.0, 0))
		_add_box(static_root, Vector3(side * 2.55, 1.75, -4.56), Vector3(0.055, 1.55, 0.04), rune_mat, Vector3(0, side * 12.0, 0))
		_add_box(static_root, Vector3(side * 2.55, 2.18, -4.56), Vector3(0.28, 0.05, 0.04), rune_mat, Vector3(0, side * 12.0, 34))
		_add_box(static_root, Vector3(side * 2.55, 1.68, -4.56), Vector3(0.28, 0.05, 0.04), rune_mat, Vector3(0, side * 12.0, -34))
		# Mounted painted round Viking shields along timber walls
		for si in range(2):
			var sh_m := shield_red if ((si + int(side > 0)) % 2 == 0) else shield_blue
			var sp := Vector3(side * 5.02, 2.15, -3.1 + float(si) * 2.2)
			_add_cyl(static_root, sp, 0.52, 0.52, 0.07, sh_m, 16, Vector3(0, 0, 90))
			_add_cyl(static_root, sp + Vector3(-side * 0.06, 0, 0), 0.14, 0.14, 0.10, iron_mat, 12, Vector3(0, 0, 90))
		# Swaying Nordic raven/wolf banners
		_make_sway_banner(dyn_root, sway_nodes, Vector3(side * 3.55, 3.72, -4.35), Vector3(0.62, 1.65, 0.035), banner_mat, gold_trim, 3.6, 1.05, 0.4 + side * 0.8)

	# Flanking iron hearth braziers
	_add_bronze_brazier(static_root, dyn_root, Vector3(-3.05, 0.0, -3.45), iron_mat, ember_mat, 1.05)
	_add_bronze_brazier(static_root, dyn_root, Vector3(3.05, 0.0, -3.45), iron_mat, ember_mat, 1.05)

	# 2 warm hearth lights = 2 arena lights (total scene <= 8 for GL Compatibility 1-pass); aurora backdrop provides cool fjord bounce
	lights.append(_make_arena_light(dyn_root, Vector3(-2.95, 1.50, -3.15), Color(1.0, 0.58, 0.24), 2.05, 8.6))
	lights.append(_make_arena_light(dyn_root, Vector3(2.95, 1.50, -3.15), Color(1.0, 0.58, 0.24), 2.05, 8.6))
	particles.append(_make_particles(dyn_root, "VikingFrostMotes", Vector3(0.0, 2.3, -2.4), Vector3(3.8, 1.4, 2.8), Color(0.76, 0.92, 1.0, 0.42), 44, -0.14, 0.032))
	return true


# ============================================================================
# 5. MEDIEVAL BOHEMIA — Karlštejn Gothic Stone Chapel
# ============================================================================
static func _build_bohemia_chapel(static_root: Node3D, dyn_root: Node3D, lights: Array[OmniLight3D], particles: Array[GPUParticles3D], sway_nodes: Array[Dictionary]) -> bool:
	var stone_mat := _make_triplanar("res://assets/table/stone_floor.png", Color(0.38, 0.34, 0.30), 0.34, 0.88, 0.03, "res://assets/textures/tavern/tavern_stone_normal.png")
	var oak_mat := _make_triplanar("res://assets/table/wood.png", Color(0.28, 0.17, 0.10), 0.48, 0.76, 0.04, "res://assets/textures/tavern/tavern_wood_normal.png")
	var crimson_mat := Toon.pbr(Color(0.50, 0.10, 0.12), "", 0.86, 0.0)
	var gold_mat := Toon.pbr(Color(0.88, 0.68, 0.26), "", 0.28, 0.86)
	var iron_mat := Toon.pbr(Color(0.18, 0.19, 0.22), "", 0.44, 0.84)
	var amber_glass := StandardMaterial3D.new()
	amber_glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	amber_glass.albedo_color = Color(0.78, 0.56, 0.24)
	var coal_mat := Toon.pbr(Color(0.95, 0.46, 0.12), "", 0.9, 0.0)
	coal_mat.emission_enabled = true
	coal_mat.emission = Color(1.0, 0.50, 0.14)
	coal_mat.emission_energy_multiplier = 1.8

	_add_box(static_root, Vector3(0.0, -0.10, -0.5), Vector3(15.0, 0.2, 13.0), stone_mat)
	_add_box(static_root, Vector3(0.0, 2.6, -5.3), Vector3(13.0, 5.4, 0.48), stone_mat)
	_add_box(static_root, Vector3(0.0, 4.95, -0.4), Vector3(13.0, 0.32, 12.2), oak_mat)
	# Gilded Bohemian wall frieze & stained lancet glow
	_add_box(static_root, Vector3(0.0, 3.65, -4.98), Vector3(11.6, 0.16, 0.12), gold_mat)
	_add_box(static_root, Vector3(0.0, 2.85, -5.02), Vector3(1.15, 2.25, 0.08), amber_glass)
	for side in [-1.0, 1.0]:
		_add_box(static_root, Vector3(side * 5.45, 2.6, -0.4), Vector3(0.45, 5.4, 12.2), stone_mat)
		_add_box(static_root, Vector3(side * 5.15, 0.85, -0.4), Vector3(0.18, 1.7, 11.4), oak_mat)
		for pz in [-4.5, -1.6]:
			_add_cyl(static_root, Vector3(side * 4.25, 2.4, pz), 0.30, 0.36, 4.8, stone_mat, 10)
			_add_box(static_root, Vector3(side * 2.55, 4.35, pz), Vector3(3.8, 0.28, 0.32), oak_mat, Vector3(0, 0, side * -18.0))
		_make_sway_banner(dyn_root, sway_nodes, Vector3(side * 2.55, 3.68, -4.45), Vector3(0.60, 1.62, 0.035), crimson_mat, gold_mat, 2.8, 0.85, 0.5 + side)
	_add_bronze_brazier(static_root, dyn_root, Vector3(-2.85, 0.0, -3.55), iron_mat, coal_mat, 0.92)
	_add_bronze_brazier(static_root, dyn_root, Vector3(2.85, 0.0, -3.55), iron_mat, coal_mat, 0.92)

	lights.append(_make_arena_light(dyn_root, Vector3(-2.75, 1.50, -3.20), Color(1.0, 0.68, 0.30), 1.75, 8.2))
	lights.append(_make_arena_light(dyn_root, Vector3(2.75, 1.50, -3.20), Color(1.0, 0.68, 0.30), 1.75, 8.2))
	particles.append(_make_particles(dyn_root, "BohemiaCandleMotes", Vector3(0.0, 2.2, -1.8), Vector3(3.4, 1.3, 2.4), Color(1.0, 0.84, 0.44, 0.38), 40, 0.07, 0.030))
	return true


# ============================================================================
# 6. AGE OF DISCOVERY / PIRATES — Galleon Quarterdeck & Stern Gallery
# ============================================================================
static func _build_galleon_deck(static_root: Node3D, dyn_root: Node3D, lights: Array[OmniLight3D], particles: Array[GPUParticles3D], sway_nodes: Array[Dictionary]) -> bool:
	var deck_mat := _make_triplanar("res://assets/table/wood.png", Color(0.28, 0.20, 0.14), 0.46, 0.80, 0.03, "res://assets/textures/tavern/tavern_wood_normal.png")
	var rail_mat := _make_triplanar("res://assets/table/wood.png", Color(0.20, 0.13, 0.09), 0.54, 0.72, 0.05)
	var brass_mat := Toon.pbr(Color(0.84, 0.66, 0.28), "", 0.30, 0.86)
	var sail_mat := Toon.pbr(Color(0.58, 0.52, 0.40), "", 0.92, 0.0)
	var pennant_mat := Toon.pbr(Color(0.46, 0.10, 0.12), "", 0.86, 0.0)
	var sea_horizon := StandardMaterial3D.new()
	sea_horizon.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sea_horizon.albedo_color = Color(0.035, 0.105, 0.155)
	var lantern_mat := Toon.pbr(Color(1.0, 0.74, 0.30), "", 0.2, 0.0)
	lantern_mat.emission_enabled = true
	lantern_mat.emission = Color(1.0, 0.70, 0.24)
	lantern_mat.emission_energy_multiplier = 2.0

	_add_box(static_root, Vector3(0.0, -0.10, -0.5), Vector3(15.0, 0.2, 13.0), deck_mat)
	# Distant turquoise storm horizon beyond stern rail
	_add_box(static_root, Vector3(0.0, 2.2, -7.8), Vector3(16.0, 5.6, 0.25), sea_horizon)
	# Quarterdeck railings & timber bollards
	_add_box(static_root, Vector3(0.0, 1.02, -4.85), Vector3(10.8, 0.22, 0.32), rail_mat)
	for side in [-1.0, 1.0]:
		_add_box(static_root, Vector3(side * 5.2, 1.02, -0.5), Vector3(0.32, 0.22, 10.6), rail_mat)
		for bz in [-4.5, -2.5, -0.5, 1.5]:
			_add_cyl(static_root, Vector3(side * 5.0, 0.55, bz), 0.12, 0.14, 1.1, rail_mat, 10)
		# Stern corner lantern posts
		_add_cyl(static_root, Vector3(side * 3.15, 1.65, -4.65), 0.07, 0.09, 3.3, rail_mat, 8)
		_add_box(static_root, Vector3(side * 3.15, 2.85, -4.45), Vector3(0.28, 0.38, 0.28), brass_mat)
		_add_box(static_root, Vector3(side * 3.15, 2.85, -4.32), Vector3(0.20, 0.26, 0.12), lantern_mat)
		# Swaying canvas sails / pirate pennants
		_make_sway_banner(dyn_root, sway_nodes, Vector3(side * 3.85, 4.05, -4.75), Vector3(1.15, 2.05, 0.04), sail_mat, pennant_mat, 4.6, 1.25, 0.3 + side)
	# Mainmast spar above sightline
	_add_cyl(static_root, Vector3(0.0, 4.25, -4.75), 0.10, 0.12, 9.6, rail_mat, 10, Vector3(0, 0, 90))

	# 2 stern lantern lights = 2 arena lights (total scene <= 8 for GL Compatibility 1-pass); sea horizon backdrop provides turquoise bounce
	lights.append(_make_arena_light(dyn_root, Vector3(-3.05, 2.55, -3.95), Color(1.0, 0.72, 0.34), 2.05, 9.0))
	lights.append(_make_arena_light(dyn_root, Vector3(3.05, 2.55, -3.95), Color(1.0, 0.72, 0.34), 2.05, 9.0))
	particles.append(_make_particles(dyn_root, "GalleonSeaSpray", Vector3(0.0, 2.0, -2.5), Vector3(3.8, 1.4, 2.4), Color(0.76, 0.94, 0.98, 0.36), 44, 0.14, 0.032))
	return true


# ============================================================================
# 7. CHICAGO PROHIBITION 1929 — Art Deco Walnut & Brass Speakeasy Vault
# ============================================================================
static func _build_chicago_speakeasy(static_root: Node3D, dyn_root: Node3D, lights: Array[OmniLight3D], particles: Array[GPUParticles3D], sway_nodes: Array[Dictionary]) -> bool:
	var walnut_mat := _make_triplanar("res://assets/table/wood.png", Color(0.18, 0.11, 0.08), 0.42, 0.48, 0.08, "res://assets/textures/tavern/tavern_wood_normal.png")
	var floor_mat := _make_triplanar("res://assets/table/stone_floor.png", Color(0.16, 0.15, 0.16), 0.36, 0.46, 0.12)
	var brass_mat := Toon.pbr(Color(0.90, 0.72, 0.32), "", 0.24, 0.92)
	var velvet_mat := Toon.pbr(Color(0.38, 0.08, 0.12), "", 0.90, 0.0)
	var emerald_mat := Toon.pbr(Color(0.14, 0.56, 0.34), "", 0.32, 0.22)
	emerald_mat.emission_enabled = true
	emerald_mat.emission = Color(0.16, 0.62, 0.38)
	emerald_mat.emission_energy_multiplier = 0.85

	_add_box(static_root, Vector3(0.0, -0.10, -0.5), Vector3(15.0, 0.2, 13.0), floor_mat)
	_add_box(static_root, Vector3(0.0, 2.55, -5.25), Vector3(13.2, 5.2, 0.42), walnut_mat)
	_add_box(static_root, Vector3(0.0, 4.95, -0.4), Vector3(13.2, 0.28, 12.2), walnut_mat)
	# Art Deco gold chevron frieze band
	_add_box(static_root, Vector3(0.0, 3.85, -4.98), Vector3(12.2, 0.14, 0.10), brass_mat)
	_add_box(static_root, Vector3(0.0, 3.55, -4.98), Vector3(12.2, 0.08, 0.10), brass_mat)
	# Circular brass bank-vault silhouette behind opponent (clear of gameplay box!)
	_add_cyl(static_root, Vector3(0.0, 2.15, -4.98), 1.48, 1.48, 0.14, brass_mat, 28, Vector3(90, 0, 0))
	_add_cyl(static_root, Vector3(0.0, 2.15, -4.90), 1.24, 1.24, 0.14, floor_mat, 28, Vector3(90, 0, 0))
	_add_cyl(static_root, Vector3(0.0, 2.15, -4.80), 0.34, 0.34, 0.18, brass_mat, 18, Vector3(90, 0, 0))
	for si in range(4):
		var ang := float(si) * 45.0
		_add_box(static_root, Vector3(0.0, 2.15, -4.78), Vector3(2.2, 0.06, 0.06), brass_mat, Vector3(0, 0, ang))
	for side in [-1.0, 1.0]:
		_add_box(static_root, Vector3(side * 5.45, 2.55, -0.4), Vector3(0.45, 5.2, 12.2), walnut_mat)
		for pz in [-4.5, -1.6]:
			_add_box(static_root, Vector3(side * 4.35, 2.45, pz), Vector3(0.46, 4.9, 0.46), walnut_mat)
			_add_box(static_root, Vector3(side * 4.35, 2.45, pz + 0.25), Vector3(0.14, 4.5, 0.06), brass_mat)
		# Emerald speakeasy wall sconces
		_add_box(static_root, Vector3(side * 3.15, 2.65, -4.92), Vector3(0.44, 0.24, 0.18), emerald_mat)
		# Deep velvet drapes swaying gently
		_make_sway_banner(dyn_root, sway_nodes, Vector3(side * 2.45, 3.82, -4.45), Vector3(0.68, 1.72, 0.04), velvet_mat, brass_mat, 2.2, 0.72, 0.4 + side)

	lights.append(_make_arena_light(dyn_root, Vector3(-2.95, 2.45, -3.95), Color(1.0, 0.70, 0.34), 1.75, 8.2))
	lights.append(_make_arena_light(dyn_root, Vector3(2.95, 2.45, -3.95), Color(0.28, 0.86, 0.56), 1.25, 7.6))
	particles.append(_make_particles(dyn_root, "SpeakeasySmokeMotes", Vector3(0.0, 2.1, -1.8), Vector3(3.4, 1.2, 2.4), Color(0.92, 0.82, 0.62, 0.30), 36, 0.06, 0.036))
	return true


# ============================================================================
# 8. INCA EMPIRE — Andean Sun-Terrace Stone Sanctum (Intihuatana Ridge)
# ============================================================================
static func _build_inca_terrace(static_root: Node3D, dyn_root: Node3D, lights: Array[OmniLight3D], particles: Array[GPUParticles3D], sway_nodes: Array[Dictionary]) -> bool:
	var stone_mat := _make_triplanar("res://assets/table/stone_floor.png", Color(0.46, 0.42, 0.36), 0.36, 0.88, 0.04, "res://assets/textures/tavern/tavern_stone_normal.png")
	var dark_stone := _make_triplanar("res://assets/table/stone_floor.png", Color(0.28, 0.25, 0.22), 0.42, 0.90, 0.04)
	var gold_mat := Toon.pbr(Color(0.92, 0.72, 0.22), "", 0.26, 0.90)
	var crimson_mat := Toon.pbr(Color(0.54, 0.14, 0.14), "", 0.88, 0.0)
	var mist_bg := StandardMaterial3D.new()
	mist_bg.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mist_bg.albedo_color = Color(0.09, 0.12, 0.11)
	var ember_mat := Toon.pbr(Color(1.0, 0.62, 0.18), "", 0.9, 0.0)
	ember_mat.emission_enabled = true; ember_mat.emission = Color(1.0, 0.62, 0.18); ember_mat.emission_energy_multiplier = 1.65

	_add_box(static_root, Vector3(0.0, -0.10, -0.5), Vector3(15.0, 0.2, 13.0), stone_mat)
	_add_box(static_root, Vector3(0.0, 2.5, -7.8), Vector3(16.0, 5.6, 0.25), mist_bg)
	# Stepped Andean polygonal terrace walls
	for step_i in range(3):
		var z_off := -4.85 - float(step_i) * 0.65
		var h_off := 0.85 + float(step_i) * 0.62
		_add_box(static_root, Vector3(0.0, h_off * 0.5, z_off), Vector3(12.8, h_off, 0.72), dark_stone if step_i % 2 == 1 else stone_mat)
	# Golden Inti solar disc mounted high above center terrace
	_add_cyl(static_root, Vector3(0.0, 3.25, -5.25), 0.78, 0.78, 0.12, gold_mat, 24, Vector3(90, 0, 0))
	for side in [-1.0, 1.0]:
		_add_box(static_root, Vector3(side * 4.9, 2.35, -0.5), Vector3(0.55, 4.8, 11.8), stone_mat)
		_add_box(static_root, Vector3(side * 3.1, 1.9, -4.55), Vector3(0.82, 3.8, 0.68), stone_mat)
		_make_sway_banner(dyn_root, sway_nodes, Vector3(side * 2.55, 3.65, -4.35), Vector3(0.56, 1.55, 0.035), crimson_mat, gold_mat, 3.4, 0.95, 0.4 + side)
	_add_bronze_brazier(static_root, dyn_root, Vector3(-2.75, 0.0, -3.45), dark_stone, ember_mat, 0.96)
	_add_bronze_brazier(static_root, dyn_root, Vector3(2.75, 0.0, -3.45), dark_stone, ember_mat, 0.96)

	lights.append(_make_arena_light(dyn_root, Vector3(-2.65, 1.65, -3.15), Color(1.0, 0.74, 0.30), 2.0, 8.6))
	lights.append(_make_arena_light(dyn_root, Vector3(2.65, 1.65, -3.15), Color(1.0, 0.74, 0.30), 2.0, 8.6))
	particles.append(_make_particles(dyn_root, "AndeanSunDust", Vector3(0.0, 2.2, -2.0), Vector3(3.8, 1.3, 2.4), Color(1.0, 0.86, 0.44, 0.36), 40, 0.08, 0.030))
	return true


# ============================================================================
# 9. FEUDAL JAPAN — Kyoto Cedar & Shoji Lantern Dojo
# ============================================================================
static func _build_samurai_dojo(static_root: Node3D, dyn_root: Node3D, lights: Array[OmniLight3D], particles: Array[GPUParticles3D], sway_nodes: Array[Dictionary]) -> bool:
	var cedar_mat := _make_triplanar("res://assets/table/wood.png", Color(0.22, 0.12, 0.09), 0.46, 0.78, 0.06, "res://assets/textures/tavern/tavern_wood_normal.png")
	var tatami_mat := _make_triplanar("res://assets/table/wood.png", Color(0.46, 0.40, 0.28), 0.62, 0.88, 0.0)
	var vermilion_mat := Toon.pbr(Color(0.56, 0.12, 0.10), "", 0.62, 0.08)
	var shoji_mat := StandardMaterial3D.new()
	shoji_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shoji_mat.albedo_color = Color(0.42, 0.32, 0.22)
	var gold_mat := Toon.pbr(Color(0.86, 0.68, 0.28), "", 0.28, 0.84)

	_add_box(static_root, Vector3(0.0, -0.10, -0.5), Vector3(15.0, 0.2, 13.0), tatami_mat)
	_add_box(static_root, Vector3(0.0, 2.45, -5.2), Vector3(13.0, 5.0, 0.36), cedar_mat)
	# Warm glowing shoji screen bays behind opponent
	for sx in [-2.8, 0.0, 2.8]:
		_add_box(static_root, Vector3(sx, 2.25, -4.96), Vector3(1.85, 2.75, 0.08), shoji_mat)
		_add_box(static_root, Vector3(sx, 2.25, -4.90), Vector3(0.08, 2.80, 0.10), cedar_mat)
		_add_box(static_root, Vector3(sx, 2.25, -4.90), Vector3(1.88, 0.08, 0.10), cedar_mat)
	# Vermilion torii crossbeam framing upper sightline
	_add_box(static_root, Vector3(0.0, 4.10, -4.65), Vector3(8.8, 0.28, 0.32), vermilion_mat)
	for side in [-1.0, 1.0]:
		_add_box(static_root, Vector3(side * 5.2, 2.45, -0.4), Vector3(0.40, 5.0, 12.0), cedar_mat)
		_add_cyl(static_root, Vector3(side * 3.35, 2.05, -4.55), 0.18, 0.22, 4.1, vermilion_mat, 12)
		_make_sway_banner(dyn_root, sway_nodes, Vector3(side * 2.25, 3.65, -4.32), Vector3(0.54, 1.50, 0.03), vermilion_mat, gold_mat, 2.6, 0.80, 0.5 + side)

	lights.append(_make_arena_light(dyn_root, Vector3(-2.75, 1.95, -3.65), Color(1.0, 0.68, 0.34), 1.85, 8.4))
	lights.append(_make_arena_light(dyn_root, Vector3(2.75, 1.95, -3.65), Color(1.0, 0.68, 0.34), 1.85, 8.4))
	particles.append(_make_particles(dyn_root, "SakuraPetals", Vector3(0.0, 2.6, -2.0), Vector3(4.0, 1.4, 2.6), Color(0.98, 0.72, 0.76, 0.44), 42, -0.18, 0.036))
	return true


# ============================================================================
# 10. PACIFIC / AOTEAROA — Carved Timber Wharenui Coastal Hall
# ============================================================================
static func _build_pacific_wharenui(static_root: Node3D, dyn_root: Node3D, lights: Array[OmniLight3D], particles: Array[GPUParticles3D], sway_nodes: Array[Dictionary]) -> bool:
	var kauri_mat := _make_triplanar("res://assets/table/wood.png", Color(0.28, 0.17, 0.11), 0.44, 0.84, 0.04, "res://assets/textures/tavern/tavern_wood_normal.png")
	var dark_timber := _make_triplanar("res://assets/table/wood.png", Color(0.16, 0.11, 0.08), 0.48, 0.86, 0.04)
	var pounamu_mat := Toon.pbr(Color(0.18, 0.52, 0.40), "", 0.34, 0.18)
	var sea_bg := StandardMaterial3D.new()
	sea_bg.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sea_bg.albedo_color = Color(0.04, 0.14, 0.16)
	var ochre_mat := Toon.pbr(Color(0.62, 0.24, 0.16), "", 0.82, 0.04)

	_add_box(static_root, Vector3(0.0, -0.10, -0.5), Vector3(15.0, 0.2, 13.0), dark_timber)
	_add_box(static_root, Vector3(0.0, 2.4, -7.6), Vector3(16.0, 5.4, 0.25), sea_bg)
	# Gabled meeting-house framing posts & ridge beam
	_add_box(static_root, Vector3(0.0, 4.35, -4.55), Vector3(9.4, 0.32, 0.36), kauri_mat)
	for side in [-1.0, 1.0]:
		_add_box(static_root, Vector3(side * 4.8, 2.4, -0.4), Vector3(0.42, 4.9, 11.8), dark_timber)
		_add_box(static_root, Vector3(side * 2.85, 3.85, -0.5), Vector3(4.8, 0.24, 11.6), kauri_mat, Vector3(0, 0, side * -26.0))
		# Carved poupou pillar panels with jade accents
		for pz in [-4.5, -1.8]:
			_add_box(static_root, Vector3(side * 3.85, 2.05, pz), Vector3(0.48, 4.1, 0.24), kauri_mat)
			_add_box(static_root, Vector3(side * 3.85, 2.35, pz + 0.15), Vector3(0.18, 0.55, 0.06), pounamu_mat)
		_make_sway_banner(dyn_root, sway_nodes, Vector3(side * 2.45, 3.55, -4.35), Vector3(0.54, 1.48, 0.03), ochre_mat, pounamu_mat, 3.6, 1.0, 0.3 + side)

	lights.append(_make_arena_light(dyn_root, Vector3(-2.75, 1.95, -3.55), Color(0.98, 0.74, 0.38), 1.85, 8.6))
	lights.append(_make_arena_light(dyn_root, Vector3(2.75, 1.95, -3.55), Color(0.32, 0.88, 0.74), 1.45, 8.4))
	particles.append(_make_particles(dyn_root, "PacificLagoonMist", Vector3(0.0, 2.0, -2.4), Vector3(3.8, 1.2, 2.4), Color(0.68, 0.96, 0.88, 0.34), 38, 0.09, 0.032))
	return true


# ============================================================================
# 11. INDUSTRIAL ENGLAND — Victorian Brass & Brick Chronometer Gearhouse
# ============================================================================
static func _build_england_clockwork(static_root: Node3D, dyn_root: Node3D, lights: Array[OmniLight3D], particles: Array[GPUParticles3D], sway_nodes: Array[Dictionary]) -> bool:
	var brick_mat := _make_triplanar("res://assets/table/stone_floor.png", Color(0.34, 0.20, 0.16), 0.42, 0.86, 0.04, "res://assets/textures/tavern/tavern_stone_normal.png")
	var iron_mat := Toon.pbr(Color(0.18, 0.19, 0.21), "", 0.40, 0.86)
	var brass_mat := Toon.pbr(Color(0.84, 0.64, 0.28), "", 0.24, 0.92)
	var banner_mat := Toon.pbr(Color(0.18, 0.22, 0.28), "", 0.86, 0.0)

	_add_box(static_root, Vector3(0.0, -0.10, -0.5), Vector3(15.0, 0.2, 13.0), iron_mat)
	_add_box(static_root, Vector3(0.0, 2.6, -5.25), Vector3(13.2, 5.4, 0.45), brick_mat)
	_add_box(static_root, Vector3(0.0, 4.95, -0.4), Vector3(13.2, 0.30, 12.2), iron_mat)
	# Giant brass clockwork gear silhouette behind opponent
	_add_cyl(static_root, Vector3(0.0, 2.35, -4.92), 1.65, 1.65, 0.14, brass_mat, 24, Vector3(90, 0, 0))
	_add_cyl(static_root, Vector3(0.0, 2.35, -4.84), 1.28, 1.28, 0.16, iron_mat, 24, Vector3(90, 0, 0))
	_add_cyl(static_root, Vector3(0.0, 2.35, -4.76), 0.32, 0.32, 0.20, brass_mat, 16, Vector3(90, 0, 0))
	for gi in range(6):
		_add_box(static_root, Vector3(0.0, 2.35, -4.78), Vector3(2.8, 0.08, 0.08), brass_mat, Vector3(0, 0, float(gi) * 30.0))
	for side in [-1.0, 1.0]:
		_add_box(static_root, Vector3(side * 5.3, 2.55, -0.4), Vector3(0.45, 5.2, 12.0), brick_mat)
		for pz in [-4.5, -1.6]:
			_add_cyl(static_root, Vector3(side * 4.25, 2.4, pz), 0.22, 0.26, 4.8, iron_mat, 10)
		_make_sway_banner(dyn_root, sway_nodes, Vector3(side * 2.55, 3.72, -4.45), Vector3(0.56, 1.56, 0.03), banner_mat, brass_mat, 2.2, 0.72, 0.4 + side)

	lights.append(_make_arena_light(dyn_root, Vector3(-2.85, 2.35, -3.75), Color(1.0, 0.68, 0.30), 1.95, 8.6))
	lights.append(_make_arena_light(dyn_root, Vector3(2.85, 2.35, -3.75), Color(0.92, 0.62, 0.28), 1.75, 8.2))
	particles.append(_make_particles(dyn_root, "IndustrialSteamMotes", Vector3(0.0, 2.1, -2.0), Vector3(3.8, 1.3, 2.4), Color(0.84, 0.78, 0.66, 0.30), 40, 0.14, 0.042))
	return true


# ============================================================================
# 12. JAPAN 1945 — Quiet Dusk Seto Cedar Pavilion (Restrained Historical Tone)
# ============================================================================
static func _build_japan_1945_pavilion(static_root: Node3D, dyn_root: Node3D, lights: Array[OmniLight3D], particles: Array[GPUParticles3D], sway_nodes: Array[Dictionary]) -> bool:
	var cedar_mat := _make_triplanar("res://assets/table/wood.png", Color(0.24, 0.20, 0.18), 0.46, 0.86, 0.02, "res://assets/textures/tavern/tavern_wood_normal.png")
	var stone_mat := _make_triplanar("res://assets/table/stone_floor.png", Color(0.32, 0.32, 0.34), 0.36, 0.90, 0.02)
	var dusk_bg := StandardMaterial3D.new()
	dusk_bg.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dusk_bg.albedo_color = Color(0.08, 0.085, 0.11)
	var linen_mat := Toon.pbr(Color(0.58, 0.56, 0.50), "", 0.90, 0.0)
	var brass_mat := Toon.pbr(Color(0.70, 0.58, 0.38), "", 0.46, 0.46)

	_add_box(static_root, Vector3(0.0, -0.10, -0.5), Vector3(15.0, 0.2, 13.0), cedar_mat)
	_add_box(static_root, Vector3(0.0, 2.4, -7.8), Vector3(16.0, 5.4, 0.25), dusk_bg)
	_add_box(static_root, Vector3(0.0, 4.35, -4.65), Vector3(11.6, 0.24, 0.38), cedar_mat)
	for side in [-1.0, 1.0]:
		_add_box(static_root, Vector3(side * 5.1, 2.4, -0.4), Vector3(0.36, 4.9, 11.8), cedar_mat)
		_add_cyl(static_root, Vector3(side * 3.3, 2.2, -4.6), 0.14, 0.16, 4.4, cedar_mat, 10)
		# Stone coastal lantern posts
		_add_box(static_root, Vector3(side * 2.55, 0.72, -4.15), Vector3(0.32, 1.44, 0.32), stone_mat)
		_add_box(static_root, Vector3(side * 2.55, 1.56, -4.15), Vector3(0.46, 0.28, 0.46), stone_mat)
		_make_sway_banner(dyn_root, sway_nodes, Vector3(side * 2.45, 3.65, -4.45), Vector3(0.50, 1.25, 0.025), linen_mat, brass_mat, 1.8, 0.62, 0.4 + side)

	lights.append(_make_arena_light(dyn_root, Vector3(-2.55, 1.65, -3.75), Color(1.0, 0.78, 0.50), 1.55, 8.2))
	lights.append(_make_arena_light(dyn_root, Vector3(2.55, 1.65, -3.75), Color(1.0, 0.78, 0.50), 1.55, 8.2))
	particles.append(_make_particles(dyn_root, "SetoEveningRain", Vector3(0.0, 2.3, -2.2), Vector3(4.0, 1.4, 2.6), Color(0.84, 0.86, 0.90, 0.28), 36, -0.22, 0.024))
	return true


# ============================================================================
# 13. USA 2027 (CANONICAL FINALE) — Mountain-Ridge Stone Observatory-Temple
# Tall (~2.8m) upright mechanical chronometer console per LIALO_LORE_CANON.md
# ============================================================================
static func _build_usa_2027_observatory(static_root: Node3D, dyn_root: Node3D, lights: Array[OmniLight3D], particles: Array[GPUParticles3D], sway_nodes: Array[Dictionary]) -> bool:
	var stone_mat := _make_triplanar("res://assets/table/stone_floor.png", Color(0.28, 0.28, 0.34), 0.34, 0.86, 0.06, "res://assets/textures/tavern/tavern_stone_normal.png")
	var iron_mat := Toon.pbr(Color(0.20, 0.22, 0.26), "", 0.34, 0.88)
	var brass_mat := Toon.pbr(Color(0.90, 0.74, 0.32), "", 0.22, 0.92)
	var sky_mat := StandardMaterial3D.new()
	sky_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sky_mat.albedo_color = Color(0.04, 0.06, 0.12)
	var dial_glow := Toon.pbr(Color(0.68, 0.90, 1.0), "", 0.20, 0.10)
	dial_glow.emission_enabled = true; dial_glow.emission = Color(0.62, 0.88, 1.0); dial_glow.emission_energy_multiplier = 1.15
	var cloth_mat := Toon.pbr(Color(0.14, 0.18, 0.28), "", 0.88, 0.0)

	_add_box(static_root, Vector3(0.0, -0.10, -0.5), Vector3(15.0, 0.2, 13.0), stone_mat)
	_add_box(static_root, Vector3(0.0, 2.8, -7.8), Vector3(16.0, 6.0, 0.25), sky_mat)
	# Curved dome terrace flanks & arched stone ribs
	for side in [-1.0, 1.0]:
		_add_box(static_root, Vector3(side * 4.95, 2.6, -2.5), Vector3(1.1, 5.4, 8.2), stone_mat)
		_add_cyl(static_root, Vector3(side * 3.65, 2.4, -4.55), 0.32, 0.38, 4.8, stone_mat, 12)
		_make_sway_banner(dyn_root, sway_nodes, Vector3(side * 2.65, 3.80, -4.40), Vector3(0.54, 1.56, 0.03), cloth_mat, brass_mat, 2.4, 0.78, 0.4 + side)
	# CANONICAL ~2.8m upright mechanical chronometer console behind opponent (stone plinth + iron/brass cabinet + clock dial + flywheel + lever)
	_add_box(static_root, Vector3(0.0, 0.26, -5.05), Vector3(2.35, 0.52, 0.96), stone_mat)
	_add_box(static_root, Vector3(0.0, 1.65, -5.08), Vector3(1.75, 2.35, 0.68), iron_mat)
	_add_box(static_root, Vector3(0.0, 2.88, -5.08), Vector3(1.92, 0.18, 0.76), brass_mat)
	# Large circular clock-like time dial
	_add_cyl(static_root, Vector3(0.0, 2.15, -4.70), 0.58, 0.58, 0.08, brass_mat, 28, Vector3(90, 0, 0))
	_add_cyl(static_root, Vector3(0.0, 2.15, -4.64), 0.46, 0.46, 0.06, dial_glow, 24, Vector3(90, 0, 0))
	# Solid side flywheel & heavy manual pull-lever
	_add_cyl(static_root, Vector3(-1.02, 1.55, -5.08), 0.52, 0.52, 0.12, brass_mat, 20, Vector3(0, 0, 90))
	_add_box(static_root, Vector3(1.06, 1.62, -4.88), Vector3(0.08, 0.95, 0.08), iron_mat, Vector3(22, 0, 0))
	_add_cyl(static_root, Vector3(1.06, 2.08, -4.70), 0.09, 0.09, 0.22, brass_mat, 10, Vector3(0, 0, 90))
	# Two small glass indicator bulbs
	for bx in [-0.42, 0.42]:
		_add_cyl(static_root, Vector3(bx, 1.25, -4.70), 0.07, 0.07, 0.18, dial_glow, 12)

	lights.append(_make_arena_light(dyn_root, Vector3(-2.65, 2.35, -3.75), Color(0.68, 0.88, 1.0), 1.75, 8.8))
	lights.append(_make_arena_light(dyn_root, Vector3(2.65, 2.35, -3.75), Color(1.0, 0.78, 0.36), 1.75, 8.6))
	particles.append(_make_particles(dyn_root, "ObservatoryStarMotes", Vector3(0.0, 2.4, -2.4), Vector3(4.0, 1.5, 2.6), Color(0.76, 0.92, 1.0, 0.40), 44, 0.08, 0.028))
	return true
