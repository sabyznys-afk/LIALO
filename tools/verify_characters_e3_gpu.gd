extends SceneTree

const Toon := preload("res://scripts/toon_style.gd")
const BattleTableScript := preload("res://scripts/battle_table_3d.gd")

const OUT_HERO6 := "d:/downpour-godot/screenshots/verify_e3_hero6_closeup.png"
const OUT_ALL16 := "d:/downpour-godot/screenshots/verify_e3_all16_chars.png"

const HERO6 := [
	{"id": "theodoric", "era": "stredovek", "tier": 0, "tut": true, "title": "MAGISTER THEODORIC (Tutorial Rival)", "col": Color(0.32, 0.92, 1.0)},
	{"id": "antika_ramesses", "era": "antika", "tier": 2, "tut": false, "title": "PHARAOH RAMESSES II (Act I Boss)", "col": Color(1.0, 0.80, 0.28)},
	{"id": "rim_caesar", "era": "rim", "tier": 2, "tut": false, "title": "JULIUS CAESAR (Act II Boss)", "col": Color(1.0, 0.46, 0.34)},
	{"id": "stredovek_karel", "era": "stredovek", "tier": 2, "tut": false, "title": "KING CHARLES IV (Act III Boss)", "col": Color(1.0, 0.78, 0.32)},
	{"id": "objavy_anne_bonny", "era": "objavy", "tier": 2, "tut": false, "title": "ANNE BONNY (Act IV Boss)", "col": Color(0.98, 0.48, 0.38)},
	{"id": "prohibicia_capone", "era": "prohibicia", "tier": 2, "tut": false, "title": "AL CAPONE (Act V Final Boss)", "col": Color(0.95, 0.72, 0.36)},
]

const ALL16 := [
	{"id": "theodoric", "era": "stredovek", "tier": 0, "tut": true, "title": "THEODORIC · Tutorial", "col": Color(0.32, 0.92, 1.0)},
	{"id": "antika_khaemwaset", "era": "antika", "tier": 0, "tut": false, "title": "ANTIKA T0 · Khaemwaset", "col": Color(0.96, 0.74, 0.34)},
	{"id": "antika_amenhotep", "era": "antika", "tier": 1, "tut": false, "title": "ANTIKA T1 · Amenhotep", "col": Color(0.56, 0.78, 1.0)},
	{"id": "antika_ramesses", "era": "antika", "tier": 2, "tut": false, "title": "ANTIKA T2 · Ramesses II", "col": Color(1.0, 0.82, 0.28)},

	{"id": "rim_crixus", "era": "rim", "tier": 0, "tut": false, "title": "RIM T0 · Crixus", "col": Color(0.96, 0.56, 0.28)},
	{"id": "rim_cassius", "era": "rim", "tier": 1, "tut": false, "title": "RIM T1 · Senator Cassius", "col": Color(0.90, 0.56, 0.84)},
	{"id": "rim_caesar", "era": "rim", "tier": 2, "tut": false, "title": "RIM T2 · Julius Caesar", "col": Color(1.0, 0.46, 0.32)},
	{"id": "stredovek_bohus", "era": "stredovek", "tier": 0, "tut": false, "title": "STREDOVEK T0 · Bohus", "col": Color(0.72, 0.86, 0.46)},

	{"id": "stredovek_jindrich", "era": "stredovek", "tier": 1, "tut": false, "title": "STREDOVEK T1 · Jindrich", "col": Color(0.98, 0.64, 0.32)},
	{"id": "stredovek_karel", "era": "stredovek", "tier": 2, "tut": false, "title": "STREDOVEK T2 · Charles IV", "col": Color(1.0, 0.78, 0.32)},
	{"id": "objavy_calico", "era": "objavy", "tier": 0, "tut": false, "title": "OBJAVY T0 · Calico Jack", "col": Color(0.42, 0.88, 0.84)},
	{"id": "objavy_bartholomew", "era": "objavy", "tier": 1, "tut": false, "title": "OBJAVY T1 · Bartholomew", "col": Color(0.54, 0.80, 1.0)},

	{"id": "objavy_anne_bonny", "era": "objavy", "tier": 2, "tut": false, "title": "OBJAVY T2 · Anne Bonny", "col": Color(0.98, 0.52, 0.34)},
	{"id": "prohibicia_nitti", "era": "prohibicia", "tier": 0, "tut": false, "title": "PROHIBICIA T0 · Nitti", "col": Color(0.82, 0.76, 0.58)},
	{"id": "prohibicia_guzik", "era": "prohibicia", "tier": 1, "tut": false, "title": "PROHIBICIA T1 · Guzik", "col": Color(0.98, 0.76, 0.36)},
	{"id": "prohibicia_capone", "era": "prohibicia", "tier": 2, "tut": false, "title": "PROHIBICIA T2 · Al Capone", "col": Color(0.96, 0.70, 0.34)},
]

var _frames := 0
var _stage := 0
var _grid_holder: Control = null


func _load_glb(res_path: String, _keep_tex: bool = true) -> Node3D:
	if not ResourceLoader.exists(res_path):
		printerr("Missing GLB: ", res_path)
		return null
	var packed := load(res_path) as PackedScene
	if packed == null:
		printerr("Failed PackedScene load: ", res_path)
		return null
	return packed.instantiate() as Node3D


func _hide_non_boss_headgear(head_piv: Node3D) -> void:
	if not is_instance_valid(head_piv):
		return
	for ch in head_piv.get_children():
		if not (ch is Node3D):
			continue
		var nm := str(ch.name).to_lower()
		var keep_face := (
			nm.begins_with("sculpted")
			or nm.begins_with("nose")
			or nm.begins_with("eye")
			or nm.begins_with("kohl")
			or ("cheekscar" in nm)
		)
		if not keep_face:
			(ch as Node3D).visible = false


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	create_timer(75.0).timeout.connect(func():
		printerr("TIMEOUT in verify_characters_e3_gpu.gd")
		quit(124)
	)
	DirAccess.make_dir_recursive_absolute("d:/downpour-godot/screenshots")
	var root := get_root()
	root.size = Vector2i(1920, 1180)
	_build_sheet("LIALO Wave E3 — Theodoric + 5 Act Bosses (True-3D Woodcut & Gouache Behind Tavern Table)", HERO6, 3, true)
	process_frame.connect(_on_frame)


func _spawn_character_in_world(world: Node3D, entry: Dictionary, with_table_and_chair: bool) -> void:
	var cid := str(entry["id"])
	var era := str(entry["era"])
	var tier := int(entry["tier"])
	var col: Color = entry["col"]
	var prof := CharacterRig3D.get_profile(cid)
	var mats: Array[ShaderMaterial] = []

	if with_table_and_chair:
		var wood_mat := Toon.pbr(Color(0.28, 0.16, 0.10), "res://assets/table/wood.png", 0.72, 0.05, Vector2(2.0, 2.0))
		var tbl := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 1.28; cyl.bottom_radius = 1.24; cyl.height = 0.09; cyl.radial_segments = 42
		tbl.mesh = cyl
		tbl.position = Vector3(0.0, 0.74, 0.85)
		tbl.material_override = wood_mat
		world.add_child(tbl)

		# Simple oak tavern backrest silhouette behind character
		var chair := Node3D.new()
		chair.position = Vector3(0.0, 1.0, -0.22)
		world.add_child(chair)
		var post_m := BoxMesh.new()
		post_m.size = Vector3(0.055, 0.72, 0.045)
		for sx in [-1.0, 1.0]:
			var p := MeshInstance3D.new()
			p.mesh = post_m
			p.material_override = wood_mat
			p.position = Vector3(sx * 0.26, 0.20, 0.0)
			chair.add_child(p)

	var char_anchor := Node3D.new()
	char_anchor.position = Vector3(0.0, 0.76, 0.0)
	world.add_child(char_anchor)

	if cid == "theodoric":
		var td := CharacterRig3D.build_theodoric_3d_rig(Callable(self, "_load_glb"), mats, false)
		var r3d := td["root"] as Node3D
		r3d.position = Vector3(0.0, float(prof.get("y_off", 0.08)), 0.02)
		r3d.scale = Vector3.ONE * float(prof.get("scale", 1.18))
		char_anchor.add_child(r3d)
	else:
		var glb_path := "res://assets/models/opponents/opp_%s.glb" % era
		var opp := _load_glb(glb_path, true)
		if opp != null:
			opp.position = Vector3(0.0, float(prof.get("y_off", 0.04)), 0.02)
			opp.scale = Vector3.ONE * float(prof.get("scale", 1.18))
			char_anchor.add_child(opp)
			var head_piv := opp.find_child("HeadPivot", true, false) as Node3D
			var arm_l := opp.find_child("ArmLPivot", true, false) as Node3D
			var arm_r := opp.find_child("ArmRPivot", true, false) as Node3D
			if is_instance_valid(arm_l):
				arm_l.rotation_degrees = Vector3(14.0, 10.0, -8.0)
			if is_instance_valid(arm_r):
				arm_r.rotation_degrees = Vector3(16.0, -10.0, 8.0)

			if tier >= 2 and is_instance_valid(head_piv):
				_hide_non_boss_headgear(head_piv)
			CharacterRig3D.apply_character_mesh_visibility(opp, cid)

			if tier >= 2 and is_instance_valid(head_piv):
				var reg_map := {
					"antika": "res://assets/models/boss_ramesses.glb",
					"rim": "res://assets/models/boss_caesar.glb",
					"stredovek": "res://assets/models/boss_charles_iv.glb",
					"objavy": "res://assets/models/boss_pirate_anne.glb",
					"prohibicia": "res://assets/models/boss_al_capone.glb",
				}
				var bh := _load_glb(str(reg_map[era]), true)
				if bh != null:
					head_piv.add_child(bh)
			else:
				CharacterRig3D.attach_variant_accessory(opp, cid, Callable(self, "_load_glb"), col, mats)

			CharacterRig3D.apply_handdrawn_character_style(opp, cid, col, mats)
			# Exercise live FX shader uniform paths cleanly on first opponent pass
			if not mats.is_empty():
				mats[0].set_shader_parameter(&"midas_gold", 0.0)
				mats[0].set_shader_parameter(&"frost_ice", 0.0)
				mats[0].set_shader_parameter(&"hit_flash", 0.0)
				mats[0].set_shader_parameter(&"ok_flash", 0.0)
		else:
			printerr("Could not load opponent GLB: ", glb_path)


func _build_sheet(title_txt: String, entries: Array, cols: int, hero_mode: bool) -> void:
	var root := get_root()
	if is_instance_valid(_grid_holder):
		_grid_holder.queue_free()
	_grid_holder = Control.new()
	_grid_holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(_grid_holder)

	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.042, 0.032, 0.026, 1.0)
	_grid_holder.add_child(bg)

	var outer := VBoxContainer.new()
	outer.set_anchors_preset(Control.PRESET_FULL_RECT)
	outer.offset_left = 10; outer.offset_right = -10; outer.offset_top = 8; outer.offset_bottom = -8
	outer.add_theme_constant_override("separation", 6)
	_grid_holder.add_child(outer)

	var hdr := Label.new()
	hdr.text = title_txt
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_size_override("font_size", 20)
	hdr.add_theme_color_override("font_color", Color(0.98, 0.86, 0.46))
	outer.add_child(hdr)

	var grid := GridContainer.new()
	grid.columns = cols
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	outer.add_child(grid)

	for idx in range(entries.size()):
		var entry: Dictionary = entries[idx]
		var col: Color = entry["col"]
		var pan := PanelContainer.new()
		pan.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pan.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.075, 0.056, 0.046, 1.0)
		sb.border_color = col
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(6)
		pan.add_theme_stylebox_override("panel", sb)
		grid.add_child(pan)

		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 2)
		pan.add_child(vb)

		var lbl := Label.new()
		lbl.text = str(entry["title"])
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 14 if hero_mode else 12)
		lbl.add_theme_color_override("font_color", col)
		vb.add_child(lbl)

		var svc := SubViewportContainer.new()
		svc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		svc.size_flags_vertical = Control.SIZE_EXPAND_FILL
		svc.stretch = true
		vb.add_child(svc)

		var vp := SubViewport.new()
		vp.own_world_3d = true
		vp.msaa_3d = Viewport.MSAA_4X
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		svc.add_child(vp)

		var world := Node3D.new()
		vp.add_child(world)

		var we := WorldEnvironment.new()
		var env := Environment.new()
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color(0.068, 0.052, 0.042, 1.0)
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color(0.84, 0.72, 0.58)
		env.ambient_light_energy = 0.75
		we.environment = env
		world.add_child(we)

		# Warm Tavern Candle Key Light (matching LIALO's candlelight + cool fill balance)
		var key := DirectionalLight3D.new()
		key.light_color = Color(1.0, 0.91, 0.76)
		key.light_energy = 1.65
		key.rotation_degrees = Vector3(-34.0, 26.0, 0.0)
		world.add_child(key)

		var rim := DirectionalLight3D.new()
		rim.light_color = col.lerp(Color(0.82, 0.90, 1.0), 0.35)
		rim.light_energy = 1.05
		rim.rotation_degrees = Vector3(-20.0, -148.0, 0.0)
		world.add_child(rim)

		var fill := OmniLight3D.new()
		fill.position = Vector3(-0.55, 1.55, 0.95)
		fill.light_color = Color(1.0, 0.92, 0.80)
		fill.light_energy = 0.55
		fill.omni_range = 3.2
		world.add_child(fill)

		_spawn_character_in_world(world, entry, hero_mode)

		var cam := Camera3D.new()
		cam.fov = 42.0 if hero_mode else 40.0
		world.add_child(cam)
		if hero_mode:
			cam.look_at_from_position(Vector3(0.30, 1.56, 1.50), Vector3(0.0, 1.38, 0.02), Vector3.UP)
		else:
			cam.look_at_from_position(Vector3(0.30, 1.56, 1.44), Vector3(0.0, 1.38, 0.02), Vector3.UP)


func _on_frame() -> void:
	_frames += 1
	if _stage == 0 and _frames >= 12:
		var img1 := get_root().get_texture().get_image()
		img1.save_png(OUT_HERO6)
		print("Saved Hero 6 Close-Up GPU QA -> ", OUT_HERO6)
		_stage = 1
		_frames = 0
		get_root().size = Vector2i(1920, 1600)
		_build_sheet("LIALO Wave E3 — ALL 16 True-3D Woodcut Characters (Theodoric + 5 Eras x 3 Tiers)", ALL16, 4, false)
	elif _stage == 1 and _frames >= 12:
		var img2 := get_root().get_texture().get_image()
		img2.save_png(OUT_ALL16)
		print("Saved All 16 Characters GPU QA -> ", OUT_ALL16)
		_stage = 2
		quit(0)
