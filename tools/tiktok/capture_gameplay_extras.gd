extends SceneTree

const Toon := preload("res://scripts/toon_style.gd")
const Fx := preload("res://scripts/fx_lib.gd")

const OUT_BASE := "d:/downpour-godot/social_output/raw_frames"
const FPS := 30.0
const CAP_W := 720
const CAP_H := 1280


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	create_timer(110.0).timeout.connect(func():
		printerr("TIMEOUT in capture_gameplay_extras.gd")
		quit(124)
	)
	DirAccess.make_dir_recursive_absolute(OUT_BASE)
	get_root().size = Vector2i(CAP_W, CAP_H)
	call_deferred("_run_all")


func _run_all() -> void:
	await _capture_battle_table()
	await _capture_comics_story()
	await _capture_relics_table()
	print("GAMEPLAY_EXTRAS_DONE")
	quit(0)


func _load_glb(res_path: String) -> Node3D:
	if not ResourceLoader.exists(res_path):
		return null
	var packed := load(res_path) as PackedScene
	if packed == null:
		return null
	return packed.instantiate() as Node3D


func _make_vp(bg_col: Color, amb_col: Color, amb_e: float) -> Dictionary:
	var root := get_root()
	for ch in root.get_children():
		ch.queue_free()
	await process_frame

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
	env.ambient_light_energy = amb_e
	we.environment = env
	world.add_child(we)

	var cam := Camera3D.new()
	cam.fov = 52.0
	world.add_child(cam)
	return {"vp": vp, "world": world, "cam": cam}


func _make_card_3d(tex_path: String, glow_col: Color = Color.TRANSPARENT) -> Node3D:
	var holder := Node3D.new()
	# Thin card backing thickness
	var back := MeshInstance3D.new()
	var b_m := BoxMesh.new()
	b_m.size = Vector3(0.178, 0.003, 0.248)
	back.mesh = b_m
	back.material_override = Toon.mat(Color(0.10, 0.07, 0.05), "", 0.0)
	holder.add_child(back)

	# 1:1 unstretched QuadMesh on top face so full card artwork renders razor-sharp!
	var face := MeshInstance3D.new()
	var q_m := QuadMesh.new()
	q_m.size = Vector2(0.174, 0.244)
	face.mesh = q_m
	face.position = Vector3(0.0, 0.0022, 0.0)
	face.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	var mat := StandardMaterial3D.new()
	var tx := Toon.tex(tex_path)
	if tx != null:
		mat.albedo_texture = tx
	mat.roughness = 0.62
	if glow_col.a > 0.05:
		mat.emission_enabled = true
		mat.emission = glow_col
		mat.emission_energy_multiplier = 0.35
	face.material_override = mat
	holder.add_child(face)
	return holder


func _capture_battle_table() -> void:
	var st: Dictionary = await _make_vp(Color(0.030, 0.022, 0.020, 1.0), Color(0.58, 0.46, 0.36), 0.72)
	var vp: SubViewport = st["vp"] as SubViewport
	var world: Node3D = st["world"] as Node3D
	var cam: Camera3D = st["cam"] as Camera3D

	var key := DirectionalLight3D.new()
	key.light_color = Color(1.0, 0.88, 0.70)
	key.light_energy = 1.45
	key.rotation_degrees = Vector3(-42.0, 24.0, 0.0)
	key.shadow_enabled = true
	world.add_child(key)

	var candle := OmniLight3D.new()
	candle.light_color = Color(1.0, 0.68, 0.28)
	candle.light_energy = 1.8
	candle.omni_range = 3.2
	candle.position = Vector3(-0.55, 1.15, 0.30)
	world.add_child(candle)

	var fire_light := OmniLight3D.new()
	fire_light.light_color = Color(1.0, 0.38, 0.10)
	fire_light.light_energy = 0.0
	fire_light.omni_range = 3.5
	fire_light.position = Vector3(0.0, 1.12, -0.35)
	world.add_child(fire_light)

	# Oak round tavern table
	var wood_mat := Toon.pbr(Color(0.26, 0.15, 0.09), "res://assets/table/wood.png", 0.72, 0.06, Vector2(2.6, 2.6))
	var tbl := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 1.38; cyl.bottom_radius = 1.32; cyl.height = 0.10; cyl.radial_segments = 48
	tbl.mesh = cyl
	tbl.position = Vector3(0.0, 0.75, 0.12)
	tbl.material_override = wood_mat
	world.add_child(tbl)

	# Opponent Caesar seated across the table + chair
	var opp_anchor := Node3D.new()
	opp_anchor.position = Vector3(0.0, 0.76, -0.82)
	world.add_child(opp_anchor)
	var prof: Dictionary = CharacterRig3D.get_profile("rim_caesar")
	var opp: Node3D = _load_glb("res://assets/models/opponents/opp_rim.glb")
	var head_piv: Node3D = null
	var torso_piv: Node3D = null
	if opp != null:
		opp.position = Vector3(0.0, float(prof.get("y_off", 0.04)), 0.0)
		opp.scale = Vector3.ONE * float(prof.get("scale", 1.16))
		opp_anchor.add_child(opp)
		head_piv = opp.find_child("HeadPivot", true, false) as Node3D
		torso_piv = opp.find_child("TorsoPivot", true, false) as Node3D
		CharacterRig3D.apply_character_mesh_visibility(opp, "rim_caesar")
		if is_instance_valid(head_piv):
			var bh: Node3D = _load_glb("res://assets/models/boss_caesar.glb")
			if bh != null:
				head_piv.add_child(bh)
		var mats: Array[ShaderMaterial] = []
		CharacterRig3D.apply_handdrawn_character_style(opp, "rim_caesar", Color(0.98, 0.44, 0.30), mats)

	# Table Props: Deck Shoe, Candelabra, Ignis Phial, Sword Oath
	var shoe := _load_glb("res://assets/models/deck_shoe.glb")
	if shoe != null:
		shoe.position = Vector3(-0.42, 0.80, -0.04)
		shoe.rotation_degrees = Vector3(0.0, 24.0, 0.0)
		shoe.scale = Vector3.ONE * 0.88
		world.add_child(shoe)

	var cand := _load_glb("res://assets/models/candelabra.glb")
	if cand != null:
		cand.position = Vector3(-0.56, 0.80, -0.34)
		cand.scale = Vector3.ONE * 0.90
		world.add_child(cand)

	var phial := _load_glb("res://assets/models/phial_ignis.glb")
	if phial != null:
		phial.position = Vector3(0.46, 0.82, -0.02)
		phial.scale = Vector3.ONE * 0.95
		world.add_child(phial)

	var sword := _load_glb("res://assets/models/sword_oath.glb")
	if sword != null:
		sword.position = Vector3(0.50, 0.81, 0.25)
		sword.rotation_degrees = Vector3(0.0, -32.0, 0.0)
		sword.scale = Vector3.ONE * 0.65
		world.add_child(sword)

	# Center Golden Ring & Base Discard Card
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.20; tm.outer_radius = 0.22
	ring.mesh = tm
	ring.position = Vector3(0.0, 0.803, -0.06)
	ring.scale = Vector3(1.0, 0.25, 1.0)
	ring.material_override = Toon.mat(Color(1.0, 0.82, 0.28), "", 0.0, Vector2.ONE, Color(0.9, 0.65, 0.16))
	world.add_child(ring)

	var base_card := _make_card_3d("res://assets/cards/GULA_K.png")
	base_card.position = Vector3(0.0, 0.804, -0.06)
	base_card.rotation_degrees = Vector3(0.0, 8.0, 0.0)
	world.add_child(base_card)

	# Fanned Player Hand in Foreground
	var hand_files: Array[String] = [
		"res://assets/cards/CERVEN_7.png",
		"res://assets/cards/ZELEN_E.png",
		"res://assets/cards/SPEC_VAMPIRE.png",
		"res://assets/cards/SPEC_MIRROR.png",
		"res://assets/cards/ZALUD_H.png",
	]
	var hand_cards: Array[Node3D] = []
	for hi in range(hand_files.size()):
		var glow := Color(1.0, 0.30, 0.24) if hi == 2 else Color.TRANSPARENT
		var hc := _make_card_3d(hand_files[hi], glow)
		var fan_x: float = (float(hi) - 2.0) * 0.135
		var fan_z: float = 0.56 + absf(float(hi) - 2.0) * 0.025
		hc.position = Vector3(fan_x, 0.94 - absf(float(hi) - 2.0) * 0.01, fan_z)
		hc.rotation_degrees = Vector3(48.0, (2.0 - float(hi)) * 8.0, (2.0 - float(hi)) * 6.0)
		world.add_child(hc)
		hand_cards.append(hc)

	# Ignis Fire Column + Shockwave Rings for impact climax (deterministic per-frame)
	var impact_ring := MeshInstance3D.new()
	var ir_torus := TorusMesh.new()
	ir_torus.inner_radius = 0.24; ir_torus.outer_radius = 0.29
	impact_ring.mesh = ir_torus
	impact_ring.position = Vector3(0.0, 0.815, -0.06)
	impact_ring.scale = Vector3(0.1, 0.2, 0.1)
	impact_ring.visible = false
	var ir_mat := StandardMaterial3D.new()
	ir_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ir_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ir_mat.albedo_color = Color(1.0, 0.64, 0.18, 0.95)
	impact_ring.material_override = ir_mat
	world.add_child(impact_ring)

	var out_dir: String = "%s/gp_battle_table" % OUT_BASE
	DirAccess.make_dir_recursive_absolute(out_dir)

	var slam_card: Node3D = hand_cards[0] # CERVEN_7 slams!
	var ace_card: Node3D = hand_cards[1] # ZELEN_E follows!

	var cam_from := Vector3(0.0, 1.48, 1.24)
	var look_from := Vector3(0.0, 1.00, -0.18)
	for _w in range(2):
		cam.fov = 56.0
		cam.look_at_from_position(cam_from, look_from, Vector3.UP)
		await process_frame

	var fcount := 150
	for fi in range(fcount):
		var t: float = float(fi) / FPS  # 0 .. 5.0s
		var u: float = float(fi) / float(fcount - 1)
		candle.light_energy = 1.7 + 0.25 * sin(t * 11.0)
		ring.rotation.y = t * 1.4

		# Gently animate Caesar torso
		if is_instance_valid(torso_piv):
			torso_piv.scale.y = 1.0 + sin(t * 2.2) * 0.015
		if is_instance_valid(head_piv):
			head_piv.rotation_degrees.y = sin(t * 0.9) * 5.0

		# Card 1 (7 of Hearts) slams at t = 0.8..1.3s
		if t >= 0.7 and t < 1.35:
			var cu: float = clampf((t - 0.7) / 0.45, 0.0, 1.0)
			var ease_u: float = 1.0 - pow(1.0 - cu, 3.0)
			slam_card.position = Vector3(-0.27, 0.94, 0.58).lerp(Vector3(0.0, 0.810, -0.06), ease_u)
			slam_card.position.y += sin(cu * PI) * 0.28
			slam_card.rotation_degrees = Vector3(48.0, 16.0, 12.0).lerp(Vector3(0.0, -6.0, 0.0), ease_u)
		elif t >= 1.35:
			slam_card.position = Vector3(0.0, 0.810, -0.06)
			slam_card.rotation_degrees = Vector3(0.0, -6.0, 0.0)

		# Card 2 (Ace of Leaves) slams at t = 2.0..2.5s
		if t >= 1.95 and t < 2.55:
			var au: float = clampf((t - 1.95) / 0.42, 0.0, 1.0)
			var ea: float = 1.0 - pow(1.0 - au, 3.0)
			ace_card.position = Vector3(-0.135, 0.93, 0.56).lerp(Vector3(0.0, 0.816, -0.06), ea)
			ace_card.position.y += sin(au * PI) * 0.30
			ace_card.rotation_degrees = Vector3(48.0, 8.0, 6.0).lerp(Vector3(0.0, 14.0, 0.0), ea)
		elif t >= 2.55:
			ace_card.position = Vector3(0.0, 0.816, -0.06)
			ace_card.rotation_degrees = Vector3(0.0, 14.0, 0.0)

		# Shockwave & fiery rim recoil on Caesar at t = 2.45..4.5s
		if t >= 2.45:
			var fu: float = clampf((t - 2.45) / 0.75, 0.0, 1.0)
			impact_ring.visible = fu < 0.95
			impact_ring.scale = Vector3.ONE * lerpf(0.2, 2.8, fu)
			ir_mat.albedo_color.a = 1.0 - fu
			var bu: float = clampf((t - 2.95) / 1.4, 0.0, 1.0)
			if t >= 2.95:
				fire_light.light_energy = 3.8 * (1.0 - bu)
				if is_instance_valid(head_piv):
					head_piv.rotation_degrees.x = -14.0 * sin(bu * PI)
			if is_instance_valid(phial):
				phial.position.y = lerpf(0.82, 1.02, clampf((t - 2.6) / 0.4, 0.0, 1.0))
				phial.rotation.y = (t - 2.6) * 4.5

		# Dramatic slow camera glide from hand up toward table & blazing Caesar
		var cam_p := cam_from.lerp(Vector3(0.14, 1.38, 0.82), smoothstep(0.0, 1.0, u))
		var lk_p := look_from.lerp(Vector3(0.0, 1.12, -0.58), smoothstep(0.25, 0.95, u))
		cam.fov = lerpf(56.0, 48.0, u)
		cam.look_at_from_position(cam_p, lk_p, Vector3.UP)

		await process_frame
		var img: Image = vp.get_texture().get_image()
		img.save_jpg("%s/frame_%04d.jpg" % [out_dir, fi], 0.94)
	print("Captured gp_battle_table frames=", fcount)


func _capture_comics_story() -> void:
	var root := get_root()
	for ch in root.get_children():
		ch.queue_free()
	await process_frame

	var vp := SubViewport.new()
	vp.size = Vector2i(CAP_W, CAP_H)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)

	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.065, 0.048, 0.036, 1.0)
	vp.add_child(bg)

	# 3 stacked animated comic panels from real LIALO 5-layer comic assets!
	var panels: Array[Dictionary] = [
		{"dir": "COMIC_PROLOGUE_INTRO", "p": "p2", "y": 140.0, "h": 310.0, "drift": -18.0},
		{"dir": "COMIC_ERA1_INTRO", "p": "p1", "y": 480.0, "h": 310.0, "drift": 22.0},
		{"dir": "COMIC_ERA2_INTRO", "p": "p2", "y": 820.0, "h": 310.0, "drift": -20.0},
	]
	var panel_nodes: Array[Dictionary] = []
	for pcfg: Dictionary in panels:
		var holder := Control.new()
		holder.position = Vector2(36.0, float(pcfg["y"]))
		holder.size = Vector2(float(CAP_W) - 72.0, float(pcfg["h"]))
		holder.clip_contents = true
		vp.add_child(holder)

		var base_dir := "res://assets/story/comics/%s/%s" % [str(pcfg["dir"]), str(pcfg["p"])]
		var layers: Array[TextureRect] = []
		for suffix: String in ["L0_bg.png", "L1_mid.png", "L2_fx.png", "emissive.png", "L3_fg.png"]:
			var full := "%s_%s" % [base_dir, suffix]
			if ResourceLoader.exists(full):
				var tx := Toon.tex(full)
				if tx != null:
					var tr := TextureRect.new()
					tr.texture = tx
					tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
					tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
					tr.modulate = Color(1.38, 1.30, 1.18, 1.0)
					tr.position = Vector2(-28.0, -18.0)
					tr.size = holder.size + Vector2(56.0, 36.0)
					holder.add_child(tr)
					layers.append(tr)

		var border := ReferenceRect.new()
		border.set_anchors_preset(Control.PRESET_FULL_RECT)
		border.border_color = Color(0.95, 0.78, 0.34, 0.92)
		border.border_width = 3.5
		border.editor_only = false
		holder.add_child(border)
		panel_nodes.append({"holder": holder, "layers": layers, "drift": float(pcfg["drift"]), "base_y": float(pcfg["y"])})

	var out_dir: String = "%s/gp_comics_story" % OUT_BASE
	DirAccess.make_dir_recursive_absolute(out_dir)

	var fcount := 120
	for _w in range(2):
		await process_frame
	for fi in range(fcount):
		var u: float = float(fi) / float(fcount - 1)
		for idx in range(panel_nodes.size()):
			var pn: Dictionary = panel_nodes[idx]
			var holder: Control = pn["holder"] as Control
			var drift: float = float(pn["drift"])
			var stagger_u: float = clampf((u - float(idx) * 0.10) / 0.35, 0.0, 1.0)
			var enter_e: float = 1.0 - pow(1.0 - stagger_u, 3.0)
			holder.position.x = lerpf(36.0 + (-460.0 if idx % 2 == 0 else 460.0), 36.0, enter_e)
			holder.modulate.a = enter_e
			var lyrs: Array = pn["layers"]
			for li in range(lyrs.size()):
				var tr: TextureRect = lyrs[li] as TextureRect
				var depth: float = 0.35 + float(li) * 0.28
				tr.position.x = -28.0 + drift * depth * (u - 0.5) * 2.0
		await process_frame
		var img: Image = vp.get_texture().get_image()
		img.save_jpg("%s/frame_%04d.jpg" % [out_dir, fi], 0.94)
	print("Captured gp_comics_story frames=", fcount)


func _capture_relics_table() -> void:
	var st: Dictionary = await _make_vp(Color(0.032, 0.024, 0.020, 1.0), Color(0.62, 0.52, 0.42), 0.85)
	var vp: SubViewport = st["vp"] as SubViewport
	var world: Node3D = st["world"] as Node3D
	var cam: Camera3D = st["cam"] as Camera3D
	cam.fov = 44.0

	var key := DirectionalLight3D.new()
	key.light_color = Color(1.0, 0.90, 0.74)
	key.light_energy = 1.65
	key.rotation_degrees = Vector3(-40.0, 30.0, 0.0)
	world.add_child(key)

	var rim := DirectionalLight3D.new()
	rim.light_color = Color(0.42, 0.86, 1.0)
	rim.light_energy = 0.95
	rim.rotation_degrees = Vector3(-22.0, -144.0, 0.0)
	world.add_child(rim)

	var wood_mat := Toon.pbr(Color(0.24, 0.14, 0.08), "res://assets/table/wood.png", 0.70, 0.06, Vector2(2.4, 2.4))
	var tbl := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 1.35; cyl.bottom_radius = 1.28; cyl.height = 0.09; cyl.radial_segments = 44
	tbl.mesh = cyl
	tbl.position = Vector3(0.0, 0.76, 0.0)
	tbl.material_override = wood_mat
	world.add_child(tbl)

	var relic_specs: Array[Dictionary] = [
		{"path": "res://assets/models/relics/TRELIC_BLOOD_SEAL.glb", "pos": Vector3(-0.26, 0.82, -0.10), "scl": 0.92, "col": Color(0.84, 0.18, 0.24)},
		{"path": "res://assets/models/relics/TRELIC_SOUL_BELL.glb", "pos": Vector3(0.0, 0.82, -0.18), "scl": 0.95, "col": Color(0.76, 0.62, 0.30)},
		{"path": "res://assets/models/relics/TRELIC_ASH_GLASS.glb", "pos": Vector3(0.26, 0.82, -0.06), "scl": 0.92, "col": Color(0.92, 0.74, 0.28)},
		{"path": "res://assets/models/relics/REL_ALEMBIC.glb", "pos": Vector3(-0.14, 0.82, 0.16), "scl": 0.95, "col": Color(0.26, 0.84, 0.62)},
		{"path": "res://assets/models/relics/TRELIC_PHOENIX_BOX.glb", "pos": Vector3(0.16, 0.82, 0.18), "scl": 0.92, "col": Color(0.94, 0.42, 0.18)},
	]
	var relics: Array[Node3D] = []
	for rc: Dictionary in relic_specs:
		var n: Node3D = _load_glb(str(rc["path"]))
		if n != null:
			n.position = rc["pos"]
			n.scale = Vector3.ONE * float(rc["scl"])
			var rmats: Array[ShaderMaterial] = []
			CharacterRig3D.apply_handdrawn_character_style(n, "relic", rc["col"], rmats)
			world.add_child(n)
			relics.append(n)

	# Fan 3 Power Cards underneath relics
	for pi in range(3):
		var cpaths: Array[String] = [
			"res://assets/cards/SPEC_ALCHEMIST.png",
			"res://assets/cards/SPEC_CHRONOS.png",
			"res://assets/cards/SPEC_CROWN.png",
		]
		var card := _make_card_3d(cpaths[pi], Color(0.95, 0.76, 0.28))
		card.position = Vector3((float(pi) - 1.0) * 0.22, 0.812 + float(pi) * 0.002, 0.36)
		card.rotation_degrees = Vector3(0.0, (1.0 - float(pi)) * 18.0, 0.0)
		world.add_child(card)

	var out_dir: String = "%s/gp_relics_table" % OUT_BASE
	DirAccess.make_dir_recursive_absolute(out_dir)

	var fcount := 90
	for _w in range(2):
		cam.look_at_from_position(Vector3(-0.35, 1.32, 0.96), Vector3(0.0, 0.88, 0.04), Vector3.UP)
		await process_frame

	for fi in range(fcount):
		var u: float = float(fi) / float(fcount - 1)
		for ri in range(relics.size()):
			relics[ri].rotation.y = u * 1.4 + float(ri) * 0.7
		var az: float = lerpf(-0.42, 0.42, u)
		var dist: float = lerpf(1.06, 0.88, u)
		cam.look_at_from_position(Vector3(sin(az) * dist, lerpf(1.36, 1.18, u), cos(az) * dist), Vector3(0.0, 0.88, 0.04), Vector3.UP)
		await process_frame
		var img: Image = vp.get_texture().get_image()
		img.save_jpg("%s/frame_%04d.jpg" % [out_dir, fi], 0.94)
	print("Captured gp_relics_table frames=", fcount)
