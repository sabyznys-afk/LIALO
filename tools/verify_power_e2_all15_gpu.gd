extends SceneTree

const Toon = preload("res://scripts/toon_style.gd")
const PowerVfxScript = preload("res://scripts/battle/power_card_vfx_showcase.gd")

const OUT_ALL15 := "d:/downpour-godot/screenshots/verify_power_e2_all15.png"
const OUT_TOP6 := "d:/downpour-godot/screenshots/verify_power_e2_top6_closeup.png"

const ALL_15_CARDS := [
	"SPEC_MIRROR",
	"SPEC_HEX",
	"SPEC_JESTER",
	"SPEC_MAGNET",
	"SPEC_SHIELD",
	"SPEC_ALCHEMIST",
	"SPEC_ORACLE",
	"SPEC_CHRONOS",
	"SPEC_MIDAS",
	"SPEC_PHOENIX",
	"SPEC_VAMPIRE",
	"SPEC_STORM",
	"SPEC_GAMBLER",
	"SPEC_PLAGUE",
	"SPEC_CROWN",
]

const TOP6_CARDS := [
	"SPEC_MIRROR",
	"SPEC_HEX",
	"SPEC_JESTER",
	"SPEC_MAGNET",
	"SPEC_SHIELD",
	"SPEC_ALCHEMIST",
]

var _frames := 0
var _stage := 0
var _grid_holder: Control = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	create_timer(75.0).timeout.connect(func():
		printerr("TIMEOUT in verify_power_e2_all15_gpu.gd")
		quit(124)
	)
	DirAccess.make_dir_recursive_absolute("d:/downpour-godot/screenshots")
	var root := get_root()
	root.size = Vector2i(1920, 1140)
	_build_sheet("LIALO Wave E2 — Top 6 Sculpted 10x Detail Close-Up QA (t=2.35s)", TOP6_CARDS, 3, Vector3(0.42, 1.44, 1.18), 40.0)
	process_frame.connect(_on_frame)


func _build_sheet(title_txt: String, cards: Array, cols: int, cam_pos: Vector3, fov_deg: float) -> void:
	var root := get_root()
	if is_instance_valid(_grid_holder):
		_grid_holder.queue_free()
	_grid_holder = Control.new()
	_grid_holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(_grid_holder)

	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.045, 0.036, 0.030, 1.0)
	_grid_holder.add_child(bg)

	var outer := VBoxContainer.new()
	outer.set_anchors_preset(Control.PRESET_FULL_RECT)
	outer.offset_left = 12
	outer.offset_right = -12
	outer.offset_top = 8
	outer.offset_bottom = -8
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

	for cid in cards:
		var meta: Dictionary = PowerVfxScript.CARD_META[cid]
		var col: Color = meta["accent"]
		var pan := PanelContainer.new()
		pan.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pan.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.08, 0.06, 0.05, 1.0)
		sb.border_color = col
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(6)
		pan.add_theme_stylebox_override("panel", sb)
		grid.add_child(pan)

		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 2)
		pan.add_child(vb)

		var lbl := Label.new()
		lbl.text = "%s — %s" % [cid, str(meta["title"])]
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 14)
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
		env.background_color = Color(0.055, 0.045, 0.042, 1.0)
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color(0.72, 0.62, 0.54)
		env.ambient_light_energy = 0.90
		we.environment = env
		world.add_child(we)

		var key := DirectionalLight3D.new()
		key.light_color = Color(1.0, 0.92, 0.78)
		key.light_energy = 1.80
		key.rotation_degrees = Vector3(-40.0, 28.0, 0.0)
		world.add_child(key)

		var rim := DirectionalLight3D.new()
		rim.light_color = Color(0.70, 0.85, 1.0)
		rim.light_energy = 0.85
		rim.rotation_degrees = Vector3(-24.0, -142.0, 0.0)
		world.add_child(rim)

		var wood_mat := Toon.pbr(Color(0.32, 0.20, 0.12), "res://assets/table/wood.png", 0.65, 0.05, Vector2(2.4, 2.4))
		var tbl := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 1.35
		cyl.bottom_radius = 1.30
		cyl.height = 0.08
		cyl.radial_segments = 40
		tbl.mesh = cyl
		tbl.position = Vector3(0.0, 0.78, 0.0)
		tbl.material_override = wood_mat
		world.add_child(tbl)

		var cam := Camera3D.new()
		cam.fov = fov_deg
		world.add_child(cam)
		cam.look_at_from_position(cam_pos, Vector3(0.0, 1.18, -0.14), Vector3.UP)

		var fx: Node3D = PowerVfxScript.new()
		world.add_child(fx)
		fx.setup_battle_fx(Vector3(0.0, 0.82, 0.0), Vector3(0.0, 1.15, -1.16), cid, false, cam)
		fx.set("_playing", false)
		fx.set("_t", 2.35)
		fx.call("_apply_animation_state", 2.35)


func _on_frame() -> void:
	_frames += 1
	if _stage == 0 and _frames >= 10:
		var img1 := get_root().get_texture().get_image()
		img1.save_png(OUT_TOP6)
		print("Saved Top 6 Close-Up GPU QA -> ", OUT_TOP6)
		_stage = 1
		_frames = 0
		_build_sheet("LIALO Wave E2 — ALL 15 True-3D Power Cards Climax QA (t=2.35s)", ALL_15_CARDS, 5, Vector3(0.62, 1.50, 1.30), 46.0)
	elif _stage == 1 and _frames >= 10:
		var img2 := get_root().get_texture().get_image()
		img2.save_png(OUT_ALL15)
		print("Saved All 15 GPU QA -> ", OUT_ALL15)
		_stage = 2
		quit(0)
