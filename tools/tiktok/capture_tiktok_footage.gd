extends SceneTree

const Toon := preload("res://scripts/toon_style.gd")
const PowerVfxScript := preload("res://scripts/battle/power_card_vfx_showcase.gd")
const LobbyChoreoScript := preload("res://scripts/ui/lobby_card_choreographer.gd")

const LANDMARK_WOODCUT := preload("res://shaders/character_3d_woodcut_gouache.gdshader")
const LANDMARK_OUTLINE := preload("res://shaders/handdrawn_outline_3d.gdshader")

const OUT_BASE := "d:/downpour-godot/social_output/raw_frames"
const FPS := 30.0
const CAP_W := 720
const CAP_H := 1280

var _group: String = "power"


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	create_timer(115.0).timeout.connect(func():
		printerr("TIMEOUT in capture_tiktok_footage.gd group=", _group)
		quit(124)
	)
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--group="):
			_group = arg.substr(8).strip_edges().to_lower()
	DirAccess.make_dir_recursive_absolute(OUT_BASE)
	get_root().size = Vector2i(CAP_W, CAP_H)
	call_deferred("_run_group")


func _run_group() -> void:
	match _group:
		"power":
			await _capture_power_group()
		"bosses":
			await _capture_bosses_group()
		"landmarks":
			await _capture_landmarks_group()
		"lobby":
			await _capture_lobby_group()
		_:
			printerr("Unknown group: ", _group)
			quit(2)
			return
	print("CAPTURE_DONE group=", _group)
	quit(0)


func _load_glb(res_path: String, _keep_tex: bool = true) -> Node3D:
	if not ResourceLoader.exists(res_path):
		printerr("Missing GLB: ", res_path)
		return null
	var packed := load(res_path) as PackedScene
	if packed == null:
		return null
	return packed.instantiate() as Node3D


func _make_vp_stage(bg_col: Color, amb_col: Color, amb_energy: float) -> Dictionary:
	var root := get_root()
	for ch in root.get_children():
		ch.queue_free()
	await process_frame

	# Dedicated fixed 720x1280 SubViewport (never stretched by OS window size!)
	var vp := SubViewport.new()
	vp.size = Vector2i(CAP_W, CAP_H)
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)

	var world := Node3D.new()
	vp.add_child(world)

	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = bg_col
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = amb_col
	env.ambient_light_energy = amb_energy
	we.environment = env
	world.add_child(we)

	var cam := Camera3D.new()
	cam.fov = 52.0
	world.add_child(cam)
	return {"vp": vp, "world": world, "cam": cam}


func _capture_power_group() -> void:
	var clips: Array[Dictionary] = [
		{"dir": "pwr_vampire", "id": "SPEC_VAMPIRE", "t0": 0.25, "t1": 3.45, "frames": 96},
		{"dir": "pwr_mirror", "id": "SPEC_MIRROR", "t0": 0.25, "t1": 3.45, "frames": 96},
		{"dir": "pwr_hex", "id": "SPEC_HEX", "t0": 0.25, "t1": 3.45, "frames": 96},
		{"dir": "pwr_storm", "id": "SPEC_STORM", "t0": 1.15, "t1": 2.75, "frames": 48},
		{"dir": "pwr_plague", "id": "SPEC_PLAGUE", "t0": 1.25, "t1": 2.85, "frames": 48},
		{"dir": "pwr_jester", "id": "SPEC_JESTER", "t0": 1.25, "t1": 2.85, "frames": 48},
	]
	for clip: Dictionary in clips:
		var stage: Dictionary = await _make_vp_stage(Color(0.036, 0.028, 0.026, 1.0), Color(0.68, 0.58, 0.50), 0.85)
		var vp: SubViewport = stage["vp"] as SubViewport
		var world: Node3D = stage["world"] as Node3D
		var cam: Camera3D = stage["cam"] as Camera3D
		cam.fov = 55.0

		var key := DirectionalLight3D.new()
		key.light_color = Color(1.0, 0.90, 0.74)
		key.light_energy = 1.75
		key.rotation_degrees = Vector3(-40.0, 26.0, 0.0)
		world.add_child(key)

		var rim := DirectionalLight3D.new()
		rim.light_color = Color(0.62, 0.82, 1.0)
		rim.light_energy = 0.92
		rim.rotation_degrees = Vector3(-24.0, -142.0, 0.0)
		world.add_child(rim)

		var wood_mat := Toon.pbr(Color(0.28, 0.17, 0.10), "res://assets/table/wood.png", 0.68, 0.05, Vector2(2.4, 2.4))
		var tbl := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 1.48
		cyl.bottom_radius = 1.40
		cyl.height = 0.09
		cyl.radial_segments = 42
		tbl.mesh = cyl
		tbl.position = Vector3(0.0, 0.77, 0.0)
		tbl.material_override = wood_mat
		world.add_child(tbl)

		var cid: String = str(clip["id"])
		var fx: Node3D = PowerVfxScript.new()
		world.add_child(fx)
		fx.setup_battle_fx(Vector3(0.0, 0.82, 0.0), Vector3(0.0, 1.15, -1.16), cid, false, cam)
		fx.set("_playing", false)

		var out_dir: String = "%s/%s" % [OUT_BASE, str(clip["dir"])]
		DirAccess.make_dir_recursive_absolute(out_dir)

		var fcount: int = int(clip["frames"])
		var t0: float = float(clip["t0"])
		var t1: float = float(clip["t1"])
		for _w in range(2):
			fx.set("_t", t0)
			fx.call("_apply_animation_state", t0)
			cam.look_at_from_position(Vector3(-0.30, 1.58, 1.84), Vector3(0.0, 1.15, -0.06), Vector3.UP)
			await process_frame

		for fi in range(fcount):
			var u: float = float(fi) / float(maxi(1, fcount - 1))
			var t: float = lerpf(t0, t1, u)
			fx.set("_t", t)
			fx.call("_apply_animation_state", t)
			var ang: float = lerpf(-0.24, 0.24, u)
			var dist: float = lerpf(1.88, 1.56, sin(u * PI * 0.72))
			var cam_pos := Vector3(sin(ang) * dist, lerpf(1.58, 1.46, u), cos(ang) * dist)
			cam.look_at_from_position(cam_pos, Vector3(0.0, 1.14, -0.06), Vector3.UP)
			await process_frame
			var img: Image = vp.get_texture().get_image()
			img.save_jpg("%s/frame_%04d.jpg" % [out_dir, fi], 0.94)
		print("Captured power clip ", str(clip["dir"]), " frames=", fcount)


func _hide_non_boss_headgear(head_piv: Node3D) -> void:
	if not is_instance_valid(head_piv):
		return
	for ch in head_piv.get_children():
		if not (ch is Node3D):
			continue
		var nm: String = str(ch.name).to_lower()
		var keep_face: bool = (
			nm.begins_with("sculpted")
			or nm.begins_with("nose")
			or nm.begins_with("eye")
			or nm.begins_with("kohl")
			or ("cheekscar" in nm)
		)
		if not keep_face:
			(ch as Node3D).visible = false


func _capture_bosses_group() -> void:
	var clips: Array[Dictionary] = [
		{"dir": "boss_theodoric", "id": "theodoric", "era": "stredovek", "tier": 0, "frames": 75, "col": Color(0.30, 0.88, 0.96), "y_override": -0.02},
		{"dir": "boss_ramesses", "id": "antika_ramesses", "era": "antika", "tier": 2, "frames": 60, "col": Color(1.0, 0.78, 0.28), "y_override": -99.0},
		{"dir": "boss_caesar", "id": "rim_caesar", "era": "rim", "tier": 2, "frames": 60, "col": Color(0.98, 0.44, 0.30), "y_override": -99.0},
		{"dir": "boss_charles", "id": "stredovek_karel", "era": "stredovek", "tier": 2, "frames": 60, "col": Color(1.0, 0.78, 0.30), "y_override": -99.0},
		{"dir": "boss_anne", "id": "objavy_anne_bonny", "era": "objavy", "tier": 2, "frames": 60, "col": Color(0.96, 0.46, 0.34), "y_override": -99.0},
		{"dir": "boss_capone", "id": "prohibicia_capone", "era": "prohibicia", "tier": 2, "frames": 75, "col": Color(0.96, 0.68, 0.34), "y_override": -99.0},
	]
	for clip: Dictionary in clips:
		var stage: Dictionary = await _make_vp_stage(Color(0.032, 0.025, 0.022, 1.0), Color(0.55, 0.46, 0.38), 0.72)
		var vp: SubViewport = stage["vp"] as SubViewport
		var world: Node3D = stage["world"] as Node3D
		var cam: Camera3D = stage["cam"] as Camera3D

		var cid: String = str(clip["id"])
		var era: String = str(clip["era"])
		var tier: int = int(clip["tier"])
		var col: Color = clip["col"]
		var is_theo: bool = (cid == "theodoric")

		var key := DirectionalLight3D.new()
		key.light_color = Color(0.76, 0.92, 0.98) if is_theo else Color(1.0, 0.88, 0.72)
		key.light_energy = 1.02 if is_theo else 1.55
		key.rotation_degrees = Vector3(-34.0, 26.0, 0.0)
		world.add_child(key)

		var candle := OmniLight3D.new()
		candle.light_color = Color(0.32, 0.92, 0.96) if is_theo else Color(1.0, 0.70, 0.34)
		candle.light_energy = 1.05 if is_theo else 1.45
		candle.omni_range = 2.6
		candle.position = Vector3(-0.32, 1.05, 0.56)
		world.add_child(candle)

		var rim := DirectionalLight3D.new()
		rim.light_color = col
		rim.light_energy = 0.95
		rim.rotation_degrees = Vector3(-20.0, -148.0, 0.0)
		world.add_child(rim)

		# Tavern table + oak chair backrest
		var wood_mat := Toon.pbr(Color(0.25, 0.14, 0.09), "res://assets/table/wood.png", 0.72, 0.05, Vector2(2.0, 2.0))
		var tbl := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 1.28; cyl.bottom_radius = 1.24; cyl.height = 0.10; cyl.radial_segments = 42
		tbl.mesh = cyl
		tbl.position = Vector3(0.0, 0.74, 0.85)
		tbl.material_override = wood_mat
		world.add_child(tbl)

		var chair := Node3D.new()
		chair.position = Vector3(0.0, 0.98, -0.22)
		world.add_child(chair)
		var post_m := BoxMesh.new()
		post_m.size = Vector3(0.055, 0.72, 0.045)
		for sx in [-1.0, 1.0]:
			var p := MeshInstance3D.new()
			p.mesh = post_m
			p.material_override = wood_mat
			p.position = Vector3(sx * 0.27, 0.20, 0.0)
			chair.add_child(p)
		var cross_m := BoxMesh.new()
		cross_m.size = Vector3(0.56, 0.10, 0.04)
		var cross := MeshInstance3D.new()
		cross.mesh = cross_m
		cross.material_override = wood_mat
		cross.position = Vector3(0.0, 0.42, 0.0)
		chair.add_child(cross)

		var char_anchor := Node3D.new()
		char_anchor.position = Vector3(0.0, 0.76, 0.0)
		world.add_child(char_anchor)

		var mats: Array[ShaderMaterial] = []
		var prof: Dictionary = CharacterRig3D.get_profile(cid)
		var torso: Node3D = null
		var head: Node3D = null
		var arm_l: Node3D = null
		var arm_r: Node3D = null
		var eye_l: Node3D = null
		var eye_r: Node3D = null

		if is_theo:
			var td: Dictionary = CharacterRig3D.build_theodoric_3d_rig(Callable(self, "_load_glb"), mats, false)
			var r3d := td["root"] as Node3D
			var y_ov: float = float(clip["y_override"])
			r3d.position = Vector3(0.0, y_ov if y_ov > -10.0 else float(prof.get("y_off", 0.04)), 0.02)
			r3d.scale = Vector3.ONE * float(prof.get("scale", 1.18))
			char_anchor.add_child(r3d)
			torso = td.get("torso", null) as Node3D
			head = td.get("head", null) as Node3D
			arm_l = td.get("arm_l", null) as Node3D
			arm_r = td.get("arm_r", null) as Node3D
			eye_l = td.get("eye_l", null) as Node3D
			eye_r = td.get("eye_r", null) as Node3D
		else:
			var glb_path := "res://assets/models/opponents/opp_%s.glb" % era
			var opp: Node3D = _load_glb(glb_path, true)
			if opp != null:
				opp.position = Vector3(0.0, float(prof.get("y_off", 0.04)), 0.02)
				opp.scale = Vector3.ONE * float(prof.get("scale", 1.18))
				char_anchor.add_child(opp)
				torso = opp.find_child("TorsoPivot", true, false) as Node3D
				head = opp.find_child("HeadPivot", true, false) as Node3D
				arm_l = opp.find_child("ArmLPivot", true, false) as Node3D
				arm_r = opp.find_child("ArmRPivot", true, false) as Node3D
				eye_l = opp.find_child("EyeL", true, false) as Node3D
				eye_r = opp.find_child("EyeR", true, false) as Node3D
				if tier >= 2 and is_instance_valid(head):
					_hide_non_boss_headgear(head)
				CharacterRig3D.apply_character_mesh_visibility(opp, cid)
				if tier >= 2 and is_instance_valid(head):
					var reg_map: Dictionary = {
						"antika": "res://assets/models/boss_ramesses.glb",
						"rim": "res://assets/models/boss_caesar.glb",
						"stredovek": "res://assets/models/boss_charles_iv.glb",
						"objavy": "res://assets/models/boss_pirate_anne.glb",
						"prohibicia": "res://assets/models/boss_al_capone.glb",
					}
					var bh: Node3D = _load_glb(str(reg_map[era]), true)
					if bh != null:
						head.add_child(bh)
				CharacterRig3D.apply_handdrawn_character_style(opp, cid, col, mats)

		var out_dir: String = "%s/%s" % [OUT_BASE, str(clip["dir"])]
		DirAccess.make_dir_recursive_absolute(out_dir)

		var fcount: int = int(clip["frames"])
		var dt: float = 1.0 / FPS
		for _w in range(2):
			cam.fov = 52.0
			cam.look_at_from_position(Vector3(0.12, 1.46, 2.38), Vector3(0.0, 1.24, 0.0), Vector3.UP)
			await process_frame

		for fi in range(fcount):
			var u: float = float(fi) / float(maxi(1, fcount - 1))
			var sim_t: float = float(fi) * dt
			CharacterRig3D.animate_character_rig(torso, head, arm_l, arm_r, eye_l, eye_r, sim_t, dt, false, 0.0, 0.0)
			candle.light_energy = (1.02 if is_theo else 1.40) + 0.16 * sin(sim_t * 9.5) + 0.08 * cos(sim_t * 17.0)
			cam.fov = lerpf(52.0, 46.0, u)
			var cam_p := Vector3(lerpf(0.14, -0.07, u), lerpf(1.46, 1.38, u), lerpf(2.38, 2.02, u))
			cam.look_at_from_position(cam_p, Vector3(0.0, 1.24, 0.0), Vector3.UP)
			await process_frame
			var img: Image = vp.get_texture().get_image()
			img.save_jpg("%s/frame_%04d.jpg" % [out_dir, fi], 0.94)
		print("Captured boss clip ", str(clip["dir"]), " frames=", fcount)


func _apply_landmark_woodcut_style(root: Node3D, accent_col: Color) -> void:
	var tex_stone := Toon.tex("res://assets/textures/map_landmarks/map_stone_woodcut_ink.png")
	var tex_roof := Toon.tex("res://assets/textures/map_landmarks/map_roof_woodcut_ink.png")
	var tex_wood := Toon.tex("res://assets/textures/map_landmarks/map_wood_woodcut_ink.png")
	var tex_deco := Toon.tex("res://assets/textures/map_landmarks/map_deco_facade_ink.png")

	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var cur: Node = stack.pop_back() as Node
		for ch in cur.get_children():
			stack.append(ch)
		if not (cur is MeshInstance3D):
			continue
		var mi := cur as MeshInstance3D
		var low := str(mi.name).to_lower()
		if "windowglow" in low:
			var glow_m := StandardMaterial3D.new()
			glow_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			glow_m.albedo_color = Color(1.0, 0.85, 0.42)
			mi.material_override = glow_m
			continue
		var src_mat := mi.get_active_material(0)
		var orig_col := Color(0.76, 0.70, 0.58)
		if src_mat is BaseMaterial3D:
			orig_col = (src_mat as BaseMaterial3D).albedo_color
		var tex_res: Texture2D = tex_stone
		var tint := orig_col
		var sh_tint := Color(0.14, 0.10, 0.08)
		var metal_sh := 0.0
		var ol_thick := 0.015
		if "gold" in low:
			tex_res = tex_deco if tex_deco else tex_stone
			tint = Color(0.95, 0.76, 0.28); sh_tint = Color(0.24, 0.14, 0.05); metal_sh = 0.72; ol_thick = 0.011
		elif "water" in low:
			tex_res = tex_deco if tex_deco else tex_stone
			tint = Color(0.18, 0.46, 0.54); sh_tint = Color(0.06, 0.16, 0.22); metal_sh = 0.35; ol_thick = 0.0
		elif "sail" in low:
			tex_res = tex_deco if tex_deco else tex_wood
			tint = Color(0.92, 0.87, 0.76); sh_tint = Color(0.28, 0.22, 0.16); ol_thick = 0.010
		elif "banner" in low:
			tex_res = tex_deco if tex_deco else tex_roof
			tint = Color(0.78, 0.18, 0.16); sh_tint = Color(0.22, 0.06, 0.06); ol_thick = 0.008
		elif "roofslate" in low:
			tex_res = tex_roof if tex_roof else tex_stone
			tint = Color(0.28, 0.34, 0.38); sh_tint = Color(0.08, 0.09, 0.11)
		elif "roof" in low:
			tex_res = tex_roof if tex_roof else tex_stone
			tint = Color(0.62, 0.24, 0.19); sh_tint = Color(0.18, 0.07, 0.06)
		elif "brick" in low:
			tex_res = tex_roof if tex_roof else tex_stone
			tint = Color(0.48, 0.22, 0.19); sh_tint = Color(0.14, 0.06, 0.06)
		elif "wood" in low or "palmtrunk" in low:
			tex_res = tex_wood if tex_wood else tex_stone
			tint = Color(0.48, 0.31, 0.18); sh_tint = Color(0.14, 0.08, 0.05)
		elif "palmleaf" in low:
			tex_res = tex_deco if tex_deco else tex_wood
			tint = Color(0.32, 0.48, 0.25); sh_tint = Color(0.10, 0.16, 0.08); ol_thick = 0.008
		elif "iron" in low:
			tex_res = tex_stone
			tint = Color(0.24, 0.25, 0.28); sh_tint = Color(0.06, 0.06, 0.08); metal_sh = 0.45; ol_thick = 0.008
		elif "sandstonedark" in low:
			tex_res = tex_stone
			tint = Color(0.70, 0.56, 0.36); sh_tint = Color(0.22, 0.15, 0.09)
		elif "sandstone" in low:
			tex_res = tex_stone
			tint = Color(0.88, 0.74, 0.46); sh_tint = Color(0.28, 0.19, 0.10)
		elif "marble" in low:
			tex_res = tex_deco if ("pilaster" in low or "cavea" in low) else tex_stone
			tint = orig_col.lerp(Color(0.90, 0.85, 0.76), 0.35); sh_tint = Color(0.22, 0.18, 0.15)
		elif "stonedeco" in low:
			tex_res = tex_deco if tex_deco else tex_stone
			tint = Color(0.74, 0.66, 0.55); sh_tint = Color(0.18, 0.14, 0.11)
		elif "stonedark" in low:
			tex_res = tex_stone
			tint = Color(0.38, 0.35, 0.32); sh_tint = Color(0.10, 0.09, 0.09)
		else:
			tex_res = tex_stone
			tint = Color(0.62, 0.58, 0.52); sh_tint = Color(0.15, 0.13, 0.12)

		var smat := ShaderMaterial.new()
		smat.shader = LANDMARK_WOODCUT
		smat.set_shader_parameter("albedo_tex", tex_res)
		smat.set_shader_parameter("use_texture", tex_res != null)
		smat.set_shader_parameter("albedo_tint", tint)
		smat.set_shader_parameter("shadow_tint", sh_tint)
		smat.set_shader_parameter("highlight_tint", Color(1.0, 0.94, 0.80))
		smat.set_shader_parameter("ink_color", Color(0.035, 0.022, 0.018, 1.0))
		smat.set_shader_parameter("rim_color", accent_col)
		smat.set_shader_parameter("triplanar_scale", 1.45)
		smat.set_shader_parameter("hatch_strength", 0.58)
		smat.set_shader_parameter("hatch_density", 22.0)
		smat.set_shader_parameter("contour_ink_strength", 0.52)
		smat.set_shader_parameter("gouache_warmth", 0.42)
		smat.set_shader_parameter("metallic_sheen", metal_sh)
		smat.set_shader_parameter("rim_strength", 0.34)
		smat.set_shader_parameter("ao_ink_strength", 0.46)
		if ol_thick > 0.001:
			var ol := ShaderMaterial.new()
			ol.shader = LANDMARK_OUTLINE
			ol.set_shader_parameter("outline_color", Color(0.032, 0.020, 0.016, 1.0))
			ol.set_shader_parameter("thickness", ol_thick)
			ol.set_shader_parameter("dist_scale", 0.0011)
			smat.next_pass = ol
		mi.material_override = smat


func _capture_landmarks_group() -> void:
	var clips: Array[Dictionary] = [
		{"dir": "map_antika", "id": "antika", "col": Color(0.96, 0.74, 0.26), "frames": 36},
		{"dir": "map_rim", "id": "rim", "col": Color(0.91, 0.44, 0.32), "frames": 36},
		{"dir": "map_stredovek", "id": "stredovek", "col": Color(0.58, 0.83, 0.69), "frames": 36},
		{"dir": "map_objavy", "id": "objavy", "col": Color(0.30, 0.78, 0.94), "frames": 36},
		{"dir": "map_prohibicia", "id": "prohibicia", "col": Color(0.78, 0.49, 1.0), "frames": 36},
	]
	for clip: Dictionary in clips:
		var stage: Dictionary = await _make_vp_stage(Color(0.055, 0.044, 0.036, 1.0), Color(0.58, 0.50, 0.42), 0.92)
		var vp: SubViewport = stage["vp"] as SubViewport
		var world: Node3D = stage["world"] as Node3D
		var cam: Camera3D = stage["cam"] as Camera3D
		cam.fov = 49.0

		var sun := DirectionalLight3D.new()
		sun.light_color = Color(1.0, 0.93, 0.80)
		sun.light_energy = 1.25
		sun.rotation_degrees = Vector3(-48.0, 32.0, 0.0)
		sun.shadow_enabled = true
		world.add_child(sun)

		var moon := DirectionalLight3D.new()
		moon.light_color = Color(0.68, 0.78, 0.96)
		moon.light_energy = 0.65
		moon.rotation_degrees = Vector3(-28.0, -138.0, 0.0)
		world.add_child(moon)

		var gnd := MeshInstance3D.new()
		var pl := PlaneMesh.new()
		pl.size = Vector2(26.0, 26.0)
		gnd.mesh = pl
		gnd.material_override = Toon.mat(Color(0.18, 0.14, 0.10), "res://assets/table/stone_floor.png", 0.02, Vector2(5.0, 5.0))
		world.add_child(gnd)

		var col: Color = clip["col"]
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 2.08; torus.outer_radius = 2.22
		ring.mesh = torus
		ring.position = Vector3(0.0, 0.06, 0.0)
		ring.material_override = Toon.mat(col, "", 0.0, Vector2.ONE, col * 0.28)
		world.add_child(ring)

		var base := MeshInstance3D.new()
		var bc := CylinderMesh.new()
		bc.top_radius = 1.68; bc.bottom_radius = 1.88; bc.height = 0.28; bc.radial_segments = 8
		base.mesh = bc
		base.material_override = Toon.mat(Color(0.46, 0.41, 0.34), "res://assets/table/stone_floor.png", 0.035, Vector2(2.0, 2.0))
		base.position = Vector3(0.0, 0.14, 0.0)
		world.add_child(base)

		var p := "res://assets/models/map/landmark_%s.glb" % str(clip["id"])
		var packed := load(p) as PackedScene
		var lm: Node3D = null
		if packed != null:
			lm = packed.instantiate() as Node3D
			lm.position = Vector3(0.0, 0.26, 0.0)
			_apply_landmark_woodcut_style(lm, col)
			world.add_child(lm)

		var out_dir: String = "%s/%s" % [OUT_BASE, str(clip["dir"])]
		DirAccess.make_dir_recursive_absolute(out_dir)

		var fcount: int = int(clip["frames"])
		for _w in range(2):
			cam.look_at_from_position(Vector3(-0.9, 4.1, 6.2), Vector3(0.0, 0.90, 0.0), Vector3.UP)
			await process_frame
		for fi in range(fcount):
			var u: float = float(fi) / float(maxi(1, fcount - 1))
			var az: float = lerpf(-0.34, 0.34, u)
			var dist: float = lerpf(6.55, 5.45, u)
			if is_instance_valid(lm):
				lm.rotation.y = lerpf(-0.18, 0.18, u)
			cam.look_at_from_position(Vector3(sin(az) * dist, lerpf(4.25, 3.25, u), cos(az) * dist), Vector3(0.0, 0.90, 0.0), Vector3.UP)
			await process_frame
			var img: Image = vp.get_texture().get_image()
			img.save_jpg("%s/frame_%04d.jpg" % [out_dir, fi], 0.94)
		print("Captured landmark clip ", str(clip["dir"]), " frames=", fcount)


func _capture_lobby_group() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(CAP_W, CAP_H)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	get_root().add_child(vp)

	var main_scene := load("res://scenes/main.tscn") as PackedScene
	if main_scene == null:
		printerr("Failed to load res://scenes/main.tscn")
		quit(3)
		return
	var dr: Node = main_scene.instantiate()
	vp.add_child(dr)
	await process_frame
	await process_frame

	dr.set_process(false)
	dr.set("splash_skipped", true)
	dr.set("splash_time", 99.0)
	dr.set("lobby_intro_active", false)
	dr.set("current_screen", 1)  # ScreenState.MAIN_MENU
	var si_node: Node = dr.get("splash_intro_node") as Node
	if is_instance_valid(si_node):
		si_node.queue_free()
	var sc: Control = dr.get("splash_control") as Control
	if is_instance_valid(sc):
		sc.visible = false
		sc.queue_free()
	var dv: Control = dr.get("lobby_dark_veil") as Control
	if is_instance_valid(dv):
		dv.visible = false
		dv.queue_free()
	var mc: Control = dr.get("menu_control") as Control
	if is_instance_valid(mc):
		mc.visible = true
		var keep_nodes: Array = [
			dr.get("lobby_sun_rect"),
			dr.get("lobby_sun_canvas"),
			dr.get("lobby_fx_canvas"),
		]
		for ch in mc.get_children():
			if ch == mc.get_child(0):
				continue
			if ch in keep_nodes:
				if ch is CanvasItem:
					(ch as CanvasItem).visible = true
			elif ch is CanvasItem:
				(ch as CanvasItem).visible = false

	var sun_mat: ShaderMaterial = dr.get("lobby_sun_mat") as ShaderMaterial
	if sun_mat != null:
		sun_mat.set_shader_parameter("aspect_ratio", float(CAP_W) / float(CAP_H))
		sun_mat.set_shader_parameter("sun_center_uv", Vector2(0.5, 0.34))

	var lc: LobbyCardChoreographer = dr.get("lobby_choreographer") as LobbyCardChoreographer
	var fx_canvas: Control = dr.get("lobby_fx_canvas") as Control
	var sun_canvas: Control = dr.get("lobby_sun_canvas") as Control
	var cat: Array[Dictionary] = LobbyChoreoScript.get_catalog()

	var target_engines: Array[Dictionary] = [
		{"dir": "lobby_01_rose", "engine": "cathedral_rose", "frames": 60, "start_t": 0.9},
		{"dir": "lobby_02_maelstrom", "engine": "maelstrom_funnel", "frames": 60, "start_t": 0.8},
		{"dir": "lobby_03_helix", "engine": "double_helix", "frames": 60, "start_t": 0.7},
		{"dir": "lobby_04_clockwork", "engine": "clockwork_gears", "frames": 60, "start_t": 0.9},
		{"dir": "lobby_05_ouroboros", "engine": "ouroboros_infinity", "frames": 60, "start_t": 0.8},
		{"dir": "lobby_06_mirror", "engine": "mirror_portal", "frames": 60, "start_t": 0.8},
	]
	var meta_out: Dictionary = {}
	var vp_sz := Vector2(float(CAP_W), float(CAP_H))
	var dt: float = 1.0 / FPS

	for t_cfg: Dictionary in target_engines:
		var eng_id: String = str(t_cfg["engine"])
		var picked: Dictionary = {}
		for c_entry: Dictionary in cat:
			if str(c_entry.get("engine", "")) == eng_id:
				picked = c_entry
				break
		if picked.is_empty():
			continue
		lc.current_choreo = picked
		lc.phase_time = float(t_cfg["start_t"])
		meta_out[str(t_cfg["dir"])] = {
			"num": int(picked.get("num", 1)),
			"total": cat.size(),
			"name_en": str(picked.get("name_en", "")),
			"engine": eng_id,
		}
		var out_dir: String = "%s/%s" % [OUT_BASE, str(t_cfg["dir"])]
		DirAccess.make_dir_recursive_absolute(out_dir)

		var fcount: int = int(t_cfg["frames"])
		for _w in range(2):
			if is_instance_valid(fx_canvas):
				fx_canvas.queue_redraw()
			if is_instance_valid(sun_canvas):
				sun_canvas.queue_redraw()
			await process_frame

		for fi in range(fcount):
			lc.advance(dt, vp_sz, dr)
			if lc.current_choreo != picked:
				lc.current_choreo = picked
				lc.phase_time = 0.6
			if is_instance_valid(fx_canvas):
				fx_canvas.queue_redraw()
			if is_instance_valid(sun_canvas):
				sun_canvas.queue_redraw()
			await process_frame
			var img: Image = vp.get_texture().get_image()
			img.save_jpg("%s/frame_%04d.jpg" % [out_dir, fi], 0.94)
		print("Captured lobby clip ", str(t_cfg["dir"]), " frames=", fcount, " #", int(picked.get("num", 1)))

	var f := FileAccess.open("%s/lobby_meta.json" % OUT_BASE, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(meta_out, "\t"))
		f.close()
