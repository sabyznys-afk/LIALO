extends SceneTree

const RelicFactory = preload("res://scripts/relic_mesh_factory.gd")
const ShowcaseScript = preload("res://scripts/battle/power_card_vfx_showcase.gd")

const OUT_RELICS := "C:/Users/arnos/.gemini/antigravity/brain/7f5a7ecb-3428-465f-896a-bb95771f2800/v0198_relics_watertight_qa.png"
const OUT_POWERS := "C:/Users/arnos/.gemini/antigravity/brain/7f5a7ecb-3428-465f-896a-bb95771f2800/v0198_power_3d_sideorbit_qa.png"

const RELIC_CELLS := [
	{"id": "TRELIC_SOUL_BELL", "title": "Bell Rim/Vault Close-up", "col": Color(0.24, 0.90, 1.0), "cam": Vector3(0.115, 0.042, 0.145), "look": Vector3(0.012, 0.052, 0.0)},
	{"id": "TRELIC_BLOOD_SEAL", "title": "Goblet Rim + Live Fluid & Drops", "col": Color(0.96, 0.14, 0.24), "cam": Vector3(0.105, 0.135, 0.125), "look": Vector3(0.0, 0.088, 0.0)},
	{"id": "TRELIC_HOLLOW_MASK", "title": "Dice Cup Double-Wall Close-up", "col": Color(0.94, 0.84, 0.48), "cam": Vector3(0.11, 0.095, 0.145), "look": Vector3(0.0, 0.034, 0.0)},
	{"id": "TRELIC_ASH_GLASS", "title": "Hourglass Glass Shader Fix", "col": Color(0.74, 0.44, 1.0), "cam": Vector3(0.125, 0.105, 0.175), "look": Vector3(0.0, 0.064, 0.0)},
	{"id": "TRELIC_STAR_BOW", "title": "Slate Rune & Copper Clamp", "col": Color(0.22, 0.88, 1.0), "cam": Vector3(-0.115, 0.115, 0.155), "look": Vector3(0.0, 0.064, 0.0)},
	{"id": "REL_PHOENIX_F", "title": "CORE: Executioner's Oath", "col": Color(1.0, 0.28, 0.34), "cam": Vector3(0.12, 0.115, 0.165), "look": Vector3(0.0, 0.056, 0.0)},
	{"id": "REL_KNUCKLE", "title": "CORE: Aegis Greaves", "col": Color(0.74, 0.82, 0.92), "cam": Vector3(0.12, 0.115, 0.175), "look": Vector3(0.0, 0.056, 0.0)},
	{"id": "REL_CHAMOIS", "title": "CORE: Grimoire of Sevens", "col": Color(0.94, 0.40, 0.84), "cam": Vector3(0.11, 0.125, 0.165), "look": Vector3(0.0, 0.056, 0.0)},
	{"id": "REL_FANG", "title": "CORE: Phantom Fang", "col": Color(0.92, 0.20, 0.34), "cam": Vector3(0.125, 0.125, 0.175), "look": Vector3(0.0, 0.064, 0.0)},
	{"id": "TRELIC_CENSER", "title": "Ember Censer Lattice Fix", "col": Color(0.28, 0.96, 0.68), "cam": Vector3(0.125, 0.120, 0.170), "look": Vector3(0.0, 0.065, 0.0)},
]

const POWER_CELLS := [
	{"id": "SPEC_VAMPIRE", "title": "VAMPIRE 3D: Wall Blood + Slosh & Drops (Front)", "t": 2.02, "cam": Vector3(0.0, 1.38, 1.32), "look": Vector3(0.0, 1.05, -0.35), "col": Color(0.95, 0.14, 0.24)},
	{"id": "SPEC_VAMPIRE", "title": "VAMPIRE 3D: 60deg SIDE-ORBIT (True 3D Chalice!)", "t": 2.08, "cam": Vector3(1.12, 1.38, 0.56), "look": Vector3(0.0, 1.08, -0.14), "col": Color(0.95, 0.14, 0.24)},
	{"id": "SPEC_STORM", "title": "STORM 3D: Clean Spear + Smoke + Bolts + Wind Plume", "t": 2.05, "cam": Vector3(0.0, 1.42, 1.36), "look": Vector3(0.0, 1.15, -0.20), "col": Color(0.32, 0.92, 1.0)},
	{"id": "SPEC_STORM", "title": "STORM 3D: 60deg SIDE-ORBIT (Blade + Guard + Tassel)", "t": 2.12, "cam": Vector3(1.15, 1.38, 0.52), "look": Vector3(0.0, 1.18, -0.06), "col": Color(0.32, 0.92, 1.0)},
	{"id": "SPEC_PHOENIX", "title": "PHOENIX 3D: Articulated Wings + 3D Flames + Embers", "t": 2.05, "cam": Vector3(0.55, 1.38, 1.24), "look": Vector3(0.0, 1.16, -0.14), "col": Color(1.0, 0.48, 0.14)},
	{"id": "SPEC_MIRROR", "title": "MIRROR 3D: 45deg Gothic Portal + Shards + Cracked Walls", "t": 2.08, "cam": Vector3(0.92, 1.38, 1.05), "look": Vector3(0.0, 1.12, -0.18), "col": Color(0.56, 0.90, 1.0)},
]

var _phase := 0
var _frames := 0
var _root_ctrl: Control
var _power_cam_overrides: Array[Dictionary] = []


func _initialize() -> void:
	get_root().size = Vector2i(1366, 820)
	_root_ctrl = Control.new()
	_root_ctrl.set_anchors_preset(Control.PRESET_FULL_RECT)
	get_root().add_child(_root_ctrl)
	_build_relics_sheet()
	process_frame.connect(_on_frame)


func _clear_ui() -> void:
	for ch in _root_ctrl.get_children():
		ch.queue_free()
	_power_cam_overrides.clear()


func _make_grid_shell(title_txt: String, cols: int) -> GridContainer:
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.045, 0.036, 0.030, 1.0)
	_root_ctrl.add_child(bg)

	var outer := VBoxContainer.new()
	outer.set_anchors_preset(Control.PRESET_FULL_RECT)
	outer.offset_left = 14; outer.offset_right = -14
	outer.offset_top = 10; outer.offset_bottom = -10
	outer.add_theme_constant_override("separation", 8)
	_root_ctrl.add_child(outer)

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
	return grid


func _build_relics_sheet() -> void:
	_clear_ui()
	var grid := _make_grid_shell("LIALO v0.198 QA #1 — WATERTIGHT RELICS (0 Holes, Fixed Glass & Fluid, 4 New Core Relics)", 5)
	for rc in RELIC_CELLS:
		var pan := PanelContainer.new()
		pan.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pan.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var col: Color = rc["col"]
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.08, 0.065, 0.055, 1.0)
		sb.border_color = Color(col.r, col.g, col.b, 0.88)
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(6)
		sb.set_content_margin_all(5)
		pan.add_theme_stylebox_override("panel", sb)

		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 4)
		pan.add_child(vb)

		var lbl := Label.new()
		lbl.text = str(rc["title"])
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 11)
		lbl.add_theme_color_override("font_color", Color(0.96, 0.88, 0.72))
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

		var we := WorldEnvironment.new()
		var env := Environment.new()
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color(0.11, 0.088, 0.070, 1.0)
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color(0.60, 0.50, 0.40)
		env.ambient_light_energy = 0.74
		we.environment = env
		vp.add_child(we)

		var key := DirectionalLight3D.new()
		key.light_color = Color(1.0, 0.90, 0.72)
		key.light_energy = 1.65
		key.rotation_degrees = Vector3(-42.0, 38.0, 0.0)
		vp.add_child(key)

		var rim := OmniLight3D.new()
		rim.position = Vector3(-0.30, 0.22, -0.25)
		rim.light_color = Color(0.50, 0.80, 0.98)
		rim.light_energy = 1.2
		vp.add_child(rim)

		var relic := RelicFactory.build_relic_3d_mesh(str(rc["id"]), col)
		vp.add_child(relic)

		var cam := Camera3D.new()
		cam.fov = 34.0
		vp.add_child(cam)
		cam.look_at_from_position(rc["cam"], rc["look"], Vector3.UP)
		grid.add_child(pan)


func _build_powers_sheet() -> void:
	_clear_ui()
	var grid := _make_grid_shell("LIALO v0.198 QA #2 — TRUE 3D POWER CARDS (60deg Side-Orbit, Live Physics & Wall Reality Shift)", 3)
	for pc in POWER_CELLS:
		var pan := PanelContainer.new()
		pan.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pan.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var col: Color = pc["col"]
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.06, 0.05, 0.05, 1.0)
		sb.border_color = Color(col.r, col.g, col.b, 0.90)
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(6)
		sb.set_content_margin_all(5)
		pan.add_theme_stylebox_override("panel", sb)

		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 3)
		pan.add_child(vb)

		var lbl := Label.new()
		lbl.text = str(pc["title"])
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 11)
		lbl.add_theme_color_override("font_color", Color(0.96, 0.88, 0.72))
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

		var cam := Camera3D.new()
		cam.fov = 48.0
		vp.add_child(cam)

		var overlay := Control.new()
		overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
		vp.add_child(overlay)

		var sc := ShowcaseScript.new()
		vp.add_child(sc)
		sc.setup_fpv_preview(cam, overlay, false, str(pc["id"]))
		sc.set_playing(false)
		sc._t = float(pc["t"])
		sc._bolt_rebuild_acc = 0.2
		sc._apply_animation_state(float(pc["t"]))
		cam.look_at_from_position(pc["cam"], pc["look"], Vector3.UP)
		_power_cam_overrides.append({"cam": cam, "pos": pc["cam"], "look": pc["look"], "sc": sc, "t": float(pc["t"])})
		grid.add_child(pan)


func _on_frame() -> void:
	_frames += 1
	if _phase == 0:
		if _frames < 28:
			return
		var img := get_root().get_texture().get_image()
		if img != null and not img.is_empty():
			var err := img.save_png(OUT_RELICS)
			print("CAPTURED QA1 RELICS: %s (err=%d)" % [OUT_RELICS, err])
		_phase = 1
		_frames = 0
		_build_powers_sheet()
	elif _phase == 1:
		for ov in _power_cam_overrides:
			var sc: Variant = ov["sc"]
			sc._bolt_rebuild_acc = 0.2
			sc._apply_animation_state(float(ov["t"]))
			(ov["cam"] as Camera3D).look_at_from_position(ov["pos"], ov["look"], Vector3.UP)
		if _frames < 14:
			return
		var img2 := get_root().get_texture().get_image()
		if img2 != null and not img2.is_empty():
			var err2 := img2.save_png(OUT_POWERS)
			print("CAPTURED QA2 POWERS: %s (err=%d)" % [OUT_POWERS, err2])
		quit(0)
