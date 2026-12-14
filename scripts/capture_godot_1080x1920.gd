extends SceneTree

## Isolated 1080x1920 30 FPS Authentic Gameplay Capture Script for LIALO Promo Production.
## Runs against D:\downpour-godot without modifying any file in the game repository.
## Usage:
##   Godot_v4.7.2-stable_win64_console.exe --path D:\downpour-godot -s D:\LIALO_PROMO_PRODUCTION\scripts\capture_godot_1080x1920.gd -- --group=power

const Toon := preload("res://scripts/toon_style.gd")
const PowerVfxScript := preload("res://scripts/battle/power_card_vfx_showcase.gd")
const BattleTableScript := preload("res://scripts/battle_table_3d.gd")
const LobbyChoreoScript := preload("res://scripts/ui/lobby_card_choreographer.gd")

const LANDMARK_WOODCUT := preload("res://shaders/character_3d_woodcut_gouache.gdshader")
const LANDMARK_OUTLINE := preload("res://shaders/handdrawn_outline_3d.gdshader")

const OUT_BASE := "D:/LIALO_PROMO_PRODUCTION/01_video01_phonk/footage/raw_godot"
const FPS := 30.0
const CAP_W := 1080
const CAP_H := 1920

var _group: String = "power"


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	create_timer(110.0).timeout.connect(func():
		printerr("[LIALO_CAPTURE] TIMEOUT 110s in group=", _group)
		quit(124)
	)
	if DisplayServer.get_name() == "headless":
		printerr("[LIALO_CAPTURE] Requires GPU OpenGL 3.3 renderer (do not pass --headless).")
		quit(1)
		return
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--group="):
			_group = arg.substr(8).strip_edges().to_lower()
	DirAccess.make_dir_recursive_absolute(OUT_BASE)
	call_deferred("_run_group")


func _run_group() -> void:
	match _group:
		"power":
			await _capture_power_group()
		"battles":
			await _capture_battles_group()
		"landmarks":
			await _capture_landmarks_group()
		"lobby":
			await _capture_lobby_group()
		_:
			printerr("[LIALO_CAPTURE] Unknown group: ", _group)
			quit(2)
			return
	print("[LIALO_CAPTURE] DONE group=", _group)
	quit(0)


func _make_vp_stage(bg_col: Color, amb_col: Color, amb_energy: float) -> Dictionary:
	var root := get_root()
	for ch in root.get_children():
		ch.queue_free()
	await process_frame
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
	env.ambient_light_energy = amb_energy
	we.environment = env
	world.add_child(we)

	var cam := Camera3D.new()
	cam.fov = 52.0
	world.add_child(cam)
	return {"vp": vp, "world": world, "cam": cam}


func _capture_power_group() -> void:
	var clips: Array[Dictionary] = [
		{"dir": "pwr_storm", "id": "SPEC_STORM", "t0": 0.85, "t1": 2.75, "frames": 54},
		{"dir": "pwr_hex", "id": "SPEC_HEX", "t0": 0.35, "t1": 2.85, "frames": 54},
		{"dir": "pwr_vampire", "id": "SPEC_VAMPIRE", "t0": 0.35, "t1": 2.95, "frames": 54},
		{"dir": "pwr_phoenix", "id": "SPEC_PHOENIX", "t0": 0.35, "t1": 2.85, "frames": 54},
		{"dir": "pwr_era_ra", "id": "SPEC_ERA_RA", "t0": 0.35, "t1": 2.85, "frames": 54},
		{"dir": "pwr_era_tommy", "id": "SPEC_ERA_TOMMY", "t0": 0.35, "t1": 2.85, "frames": 54},
	]
	for clip: Dictionary in clips:
		var stage: Dictionary = await _make_vp_stage(Color(0.025, 0.018, 0.016, 1.0), Color(0.72, 0.60, 0.50), 0.90)
		var vp: SubViewport = stage["vp"] as SubViewport
		var world: Node3D = stage["world"] as Node3D
		var cam: Camera3D = stage["cam"] as Camera3D
		cam.fov = 52.0

		var key := DirectionalLight3D.new()
		key.light_color = Color(1.0, 0.90, 0.72)
		key.light_energy = 1.85
		key.rotation_degrees = Vector3(-40.0, 26.0, 0.0)
		world.add_child(key)

		var rim := DirectionalLight3D.new()
		rim.light_color = Color(0.68, 0.84, 1.0)
		rim.light_energy = 1.0
		rim.rotation_degrees = Vector3(-24.0, -142.0, 0.0)
		world.add_child(rim)

		var wood_mat := Toon.pbr(Color(0.26, 0.16, 0.09), "res://assets/table/wood.png", 0.66, 0.05, Vector2(2.4, 2.4))
		var tbl := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 1.52
		cyl.bottom_radius = 1.42
		cyl.height = 0.09
		cyl.radial_segments = 48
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
		for _w in range(3):
			fx.set("_t", t0)
			fx.call("_apply_animation_state", t0)
			cam.look_at_from_position(Vector3(-0.32, 1.56, 1.82), Vector3(0.0, 1.14, -0.04), Vector3.UP)
			await process_frame
			await RenderingServer.frame_post_draw

		for fi in range(fcount):
			var u: float = float(fi) / float(maxi(1, fcount - 1))
			var t: float = lerpf(t0, t1, u)
			fx.set("_t", t)
			fx.call("_apply_animation_state", t)
			var ang: float = lerpf(-0.28, 0.28, u)
			var dist: float = lerpf(1.86, 1.48, sin(u * PI * 0.75))
			var cam_pos := Vector3(sin(ang) * dist, lerpf(1.56, 1.42, u), cos(ang) * dist)
			cam.look_at_from_position(cam_pos, Vector3(0.0, 1.14, -0.04), Vector3.UP)
			await process_frame
			await RenderingServer.frame_post_draw
			var img: Image = vp.get_texture().get_image()
			img.save_jpg("%s/frame_%04d.jpg" % [out_dir, fi], 0.95)
		print("[LIALO_CAPTURE] power ", str(clip["dir"]), " -> ", fcount, " frames (1080x1920)")


func _capture_battles_group() -> void:
	var battles: Array[Dictionary] = [
		{
			"dir": "battle_capone",
			"era": {"id": "prohibicia", "boss": "Al Capone", "border_col": Color(0.86, 0.30, 0.26), "glove_col": Color(0.18, 0.16, 0.18)},
			"relics": ["REL_GREED", "REL_SEVEN_GRIMOIRE", "REL_FANG"],
			"trelics": ["TRELIC_EMBER"],
			"stage_name": "South Side Speakeasy",
			"frames": 75,
		},
		{
			"dir": "battle_ramesses",
			"era": {"id": "antika", "boss": "Pharaoh Ramesses II", "border_col": Color(0.92, 0.74, 0.28), "glove_col": Color(0.32, 0.24, 0.14)},
			"relics": ["REL_ALEMBIC", "REL_CHRONO_P", "REL_ROYAL"],
			"trelics": ["TRELIC_CENSER"],
			"stage_name": "Temple of Karnak",
			"frames": 75,
		},
		{
			"dir": "battle_charles",
			"era": {"id": "stredovek", "boss": "King Charles IV", "border_col": Color(0.88, 0.68, 0.24), "glove_col": Color(0.36, 0.22, 0.16)},
			"relics": ["REL_ROYAL", "REL_SEVEN_GRIMOIRE", "REL_ALEMBIC"],
			"trelics": ["TRELIC_EMBER"],
			"stage_name": "Prague Castle",
			"frames": 75,
		},
		{
			"dir": "battle_caesar",
			"era": {"id": "rim", "boss": "Julius Caesar", "border_col": Color(0.86, 0.28, 0.22), "glove_col": Color(0.36, 0.18, 0.16)},
			"relics": ["REL_FANG", "REL_IRON_BOOT", "REL_GREED"],
			"trelics": ["TRELIC_CENSER"],
			"stage_name": "Roman Senate",
			"frames": 60,
		},
		{
			"dir": "battle_bonny",
			"era": {"id": "objavy", "boss": "Anne Bonny", "border_col": Color(0.82, 0.34, 0.28), "glove_col": Color(0.24, 0.20, 0.18)},
			"relics": ["REL_GREED", "REL_CHRONO_P", "REL_FANG"],
			"trelics": ["TRELIC_EMBER"],
			"stage_name": "Nassau Harbor",
			"frames": 60,
		},
	]

	for b: Dictionary in battles:
		var root := get_root()
		for ch in root.get_children():
			ch.queue_free()
		await process_frame
		await process_frame

		var vp := SubViewport.new()
		vp.size = Vector2i(CAP_W, CAP_H)
		vp.own_world_3d = true
		vp.msaa_3d = Viewport.MSAA_4X
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(vp)

		var bt := BattleTableScript.new()
		vp.add_child(bt)
		bt.opts_language = "en"
		var test_deck := {"name": "Traveler's Deck", "use_iron": false, "glove_col": Color(0.45, 0.30, 0.18), "border_col": Color(0.85, 0.68, 0.26)}
		bt.call("start_3d_battle", b["era"], test_deck, false, {
			"player_gold": 180,
			"wager_type": "GOLD",
			"campaign_difficulty": "traveler",
			"active_relics": b["relics"],
			"active_table_relics": b["trelics"],
			"stage_data": {"stage_idx": 3, "stage_name": str(b["stage_name"])},
		})
		bt.intro_animating = false
		bt.busy_animating = false
		bt.cam_view_mode = bt.CameraViewMode.CARDS

		# Hide 2D HUD overlays cleanly so pure 3D battle cinema shines in vertical 9:16
		for ch in bt.get_children():
			if ch is CanvasLayer:
				(ch as CanvasLayer).visible = false

		for _w in range(6):
			await process_frame
			await RenderingServer.frame_post_draw

		var out_dir: String = "%s/%s" % [OUT_BASE, str(b["dir"])]
		DirAccess.make_dir_recursive_absolute(out_dir)
		var fcount: int = int(b["frames"])

		for fi in range(fcount):
			var u: float = float(fi) / float(maxi(1, fcount - 1))
			if is_instance_valid(bt.cam):
				# Smooth dramatic vertical-friendly cinematic push-in across table & boss
				var cx: float = sin(u * PI * 1.15 - 0.5) * 0.28
				var cy: float = lerpf(1.54, 1.34, u)
				var cz: float = lerpf(1.48, 0.92, u)
				bt.cam.fov = lerpf(56.0, 44.0, u)
				bt.cam.look_at_from_position(Vector3(cx, cy, cz), Vector3(0.0, lerpf(0.95, 1.12, u), lerpf(-0.20, -0.58, u)), Vector3.UP)
			await process_frame
			await RenderingServer.frame_post_draw
			var img: Image = vp.get_texture().get_image()
			img.save_jpg("%s/frame_%04d.jpg" % [out_dir, fi], 0.95)
		print("[LIALO_CAPTURE] battle ", str(b["dir"]), " -> ", fcount, " frames (1080x1920)")


func _apply_landmark_woodcut_style(root_node: Node3D, accent_col: Color) -> void:
	for ch in root_node.find_children("*", "MeshInstance3D", true, false):
		var mi := ch as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		var s_cnt: int = mi.mesh.get_surface_count()
		for si in range(s_cnt):
			var src_mat: Material = mi.get_surface_override_material(si)
			if src_mat == null:
				src_mat = mi.mesh.surface_get_material(si)
			var base_col := Color(0.75, 0.66, 0.52, 1.0)
			var base_tex: Texture2D = null
			if src_mat is StandardMaterial3D:
				base_col = (src_mat as StandardMaterial3D).albedo_color
				base_tex = (src_mat as StandardMaterial3D).albedo_texture
			var sm := ShaderMaterial.new()
			sm.shader = LANDMARK_WOODCUT
			sm.set_shader_parameter("albedo_color", base_col)
			if base_tex != null:
				sm.set_shader_parameter("albedo_tex", base_tex)
				sm.set_shader_parameter("use_albedo_tex", true)
			sm.set_shader_parameter("rim_color", accent_col)
			var om := ShaderMaterial.new()
			om.shader = LANDMARK_OUTLINE
			om.set_shader_parameter("outline_color", Color(0.07, 0.05, 0.03, 1.0))
			om.set_shader_parameter("outline_width", 0.018)
			sm.next_pass = om
			mi.set_surface_override_material(si, sm)


func _capture_landmarks_group() -> void:
	var clips: Array[Dictionary] = [
		{"dir": "map_antika", "id": "antika", "col": Color(0.96, 0.78, 0.24), "frames": 36},
		{"dir": "map_rim", "id": "rim", "col": Color(0.92, 0.36, 0.24), "frames": 36},
		{"dir": "map_stredovek", "id": "stredovek", "col": Color(0.94, 0.72, 0.28), "frames": 36},
		{"dir": "map_objavy", "id": "objavy", "col": Color(0.28, 0.76, 0.86), "frames": 36},
		{"dir": "map_prohibicia", "id": "prohibicia", "col": Color(0.86, 0.32, 0.64), "frames": 36},
	]
	for clip: Dictionary in clips:
		var stage: Dictionary = await _make_vp_stage(Color(0.025, 0.018, 0.014, 1.0), Color(0.60, 0.52, 0.44), 0.72)
		var vp: SubViewport = stage["vp"] as SubViewport
		var world: Node3D = stage["world"] as Node3D
		var cam: Camera3D = stage["cam"] as Camera3D
		cam.fov = 48.0

		var sun := DirectionalLight3D.new()
		sun.light_color = Color(1.0, 0.92, 0.76)
		sun.light_energy = 1.4
		sun.rotation_degrees = Vector3(-46.0, 32.0, 0.0)
		sun.shadow_enabled = true
		world.add_child(sun)

		var moon := DirectionalLight3D.new()
		moon.light_color = Color(0.65, 0.78, 0.98)
		moon.light_energy = 0.72
		moon.rotation_degrees = Vector3(-26.0, -140.0, 0.0)
		world.add_child(moon)

		var gnd := MeshInstance3D.new()
		var pl := PlaneMesh.new()
		pl.size = Vector2(26.0, 26.0)
		gnd.mesh = pl
		gnd.material_override = Toon.mat(Color(0.16, 0.12, 0.09), "res://assets/table/stone_floor.png", 0.02, Vector2(5.0, 5.0))
		world.add_child(gnd)

		var col: Color = clip["col"]
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 2.08
		torus.outer_radius = 2.22
		ring.mesh = torus
		ring.position = Vector3(0.0, 0.06, 0.0)
		ring.material_override = Toon.mat(col, "", 0.0, Vector2.ONE, col * 0.34)
		world.add_child(ring)

		var base := MeshInstance3D.new()
		var bc := CylinderMesh.new()
		bc.top_radius = 1.68
		bc.bottom_radius = 1.88
		bc.height = 0.28
		bc.radial_segments = 8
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
			await RenderingServer.frame_post_draw
		for fi in range(fcount):
			var u: float = float(fi) / float(maxi(1, fcount - 1))
			var az: float = lerpf(-0.36, 0.36, u)
			var dist: float = lerpf(6.2, 4.9, u)
			if is_instance_valid(lm):
				lm.rotation.y = lerpf(-0.22, 0.22, u)
			cam.look_at_from_position(Vector3(sin(az) * dist, lerpf(4.1, 3.0, u), cos(az) * dist), Vector3(0.0, 0.95, 0.0), Vector3.UP)
			await process_frame
			await RenderingServer.frame_post_draw
			var img: Image = vp.get_texture().get_image()
			img.save_jpg("%s/frame_%04d.jpg" % [out_dir, fi], 0.95)
		print("[LIALO_CAPTURE] landmark ", str(clip["dir"]), " -> ", fcount, " frames (1080x1920)")


func _capture_lobby_group() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(CAP_W, CAP_H)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	get_root().add_child(vp)

	var main_scene := load("res://scenes/main.tscn") as PackedScene
	if main_scene == null:
		printerr("[LIALO_CAPTURE] Failed to load res://scenes/main.tscn")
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
	dr.set("current_screen", 1)
	for n_key in ["splash_intro_node", "splash_control", "lobby_dark_veil"]:
		var nd: Node = dr.get(n_key) as Node
		if is_instance_valid(nd):
			nd.queue_free()
	var mc: Control = dr.get("menu_control") as Control
	if is_instance_valid(mc):
		mc.visible = true
		var keep_nodes: Array = [dr.get("lobby_sun_rect"), dr.get("lobby_sun_canvas"), dr.get("lobby_fx_canvas")]
		for ch in mc.get_children():
			if ch == mc.get_child(0) or ch in keep_nodes:
				if ch is CanvasItem:
					(ch as CanvasItem).visible = true
			elif ch is CanvasItem:
				(ch as CanvasItem).visible = false

	var sun_mat: ShaderMaterial = dr.get("lobby_sun_mat") as ShaderMaterial
	if sun_mat != null:
		sun_mat.set_shader_parameter("aspect_ratio", float(CAP_W) / float(CAP_H))
		sun_mat.set_shader_parameter("sun_center_uv", Vector2(0.5, 0.36))

	var lc: LobbyCardChoreographer = dr.get("lobby_choreographer") as LobbyCardChoreographer
	var fx_canvas: Control = dr.get("lobby_fx_canvas") as Control
	var sun_canvas: Control = dr.get("lobby_sun_canvas") as Control
	var cat: Array[Dictionary] = LobbyChoreoScript.get_catalog()
	var target_engines: Array[Dictionary] = [
		{"dir": "lobby_maelstrom", "engine": "maelstrom_funnel", "frames": 60, "start_t": 0.9},
		{"dir": "lobby_rose", "engine": "cathedral_rose", "frames": 60, "start_t": 0.9},
	]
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
		var out_dir: String = "%s/%s" % [OUT_BASE, str(t_cfg["dir"])]
		DirAccess.make_dir_recursive_absolute(out_dir)
		var fcount: int = int(t_cfg["frames"])
		for _w in range(2):
			if is_instance_valid(fx_canvas): fx_canvas.queue_redraw()
			if is_instance_valid(sun_canvas): sun_canvas.queue_redraw()
			await process_frame
			await RenderingServer.frame_post_draw
		for fi in range(fcount):
			lc.advance(dt, vp_sz, dr)
			if is_instance_valid(fx_canvas): fx_canvas.queue_redraw()
			if is_instance_valid(sun_canvas): sun_canvas.queue_redraw()
			await process_frame
			await RenderingServer.frame_post_draw
			var img: Image = vp.get_texture().get_image()
			img.save_jpg("%s/frame_%04d.jpg" % [out_dir, fi], 0.95)
		print("[LIALO_CAPTURE] lobby ", str(t_cfg["dir"]), " -> ", fcount, " frames (1080x1920)")
