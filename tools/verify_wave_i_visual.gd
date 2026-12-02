extends SceneTree

const OUT_DIR := "res://screenshots/wave_i_qa"

var _battle_3d_script = load("res://scripts/battle_table_3d.gd")
var _deck_builder_script = load("res://scripts/ui/deck_builder_panel.gd")
var _regional_map_script = load("res://scripts/ui/regional_map_25d.gd")
var _comic_player_script = load("res://scripts/ui/comic_cutscene_player.gd")
var _story_dev_script = load("res://scripts/ui/story_lore_dev_tool.gd")
var _catalog_script = load("res://scripts/lialo_catalog.gd")
var _storm_shader: Shader = load("res://shaders/ink_storm_cloud.gdshader")


func _initialize() -> void:
	call_deferred("_run_visuals")


func _ensure_dir() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))


func _snap(file_name: String) -> void:
	for _i in range(4):
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	if img != null:
		var abs_path := ProjectSettings.globalize_path(OUT_DIR + "/" + file_name)
		img.save_png(abs_path)
		print("SAVED: " + abs_path)


func _run_visuals() -> void:
	_ensure_dir()
	root.size = Vector2i(1440, 810)

	# 1. Power Cards thematic classes side-by-side in 3D + Badges + Halos + Studs
	var env_root := Node3D.new()
	root.add_child(env_root)

	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.06, 0.045, 0.035)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.70, 0.62)
	env.ambient_light_energy = 1.15
	we.environment = env
	env_root.add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42.0, 28.0, 0.0)
	sun.light_energy = 1.65
	env_root.add_child(sun)

	var cam := Camera3D.new()
	cam.position = Vector3(0.0, 0.12, 0.95)
	cam.fov = 34.0
	env_root.add_child(cam)
	cam.look_at(Vector3(0.0, 0.02, 0.0), Vector3.UP)

	var table_helper = _battle_3d_script.new()
	var power_samples := ["SPEC_STORM", "SPEC_SHIELD", "SPEC_VAMPIRE", "SPEC_MIDAS"]
	for i in range(power_samples.size()):
		var pid: String = power_samples[i]
		var pdef: Dictionary = _catalog_script.get_power_card(pid)
		var card_d := {
			"suit": "POWER",
			"rank": str(pdef.get("symbol", "★")),
			"pts": 10,
			"power_id": pid,
			"edition": str(pdef.get("edition", "NORMAL")),
		}
		var cnode: Node3D = table_helper.call("_build_3d_card_node", card_d, true, Color(0.84, 0.66, 0.28), "")
		cnode.position = Vector3((float(i) - 1.5) * 0.24, 0.0, 0.0)
		cnode.rotation_degrees = Vector3(-4.0, (1.5 - float(i)) * 7.0, 0.0)
		env_root.add_child(cnode)

	await _snap("01_power_cards_classes.png")
	table_helper.free()
	for ch in env_root.get_children():
		ch.queue_free()

	# 2. World Map 3D Storm Cloud Cluster + BIG Gilded Era Title Preview
	var we2 := WorldEnvironment.new()
	we2.environment = env
	env_root.add_child(we2)
	var sun2 := DirectionalLight3D.new()
	sun2.rotation_degrees = Vector3(-38.0, 32.0, 0.0)
	sun2.light_energy = 1.5
	env_root.add_child(sun2)
	var cam2 := Camera3D.new()
	cam2.position = Vector3(0.0, 4.2, 11.2)
	cam2.fov = 38.0
	env_root.add_child(cam2)
	cam2.look_at(Vector3(0.0, 0.75, 0.0), Vector3.UP)

	# Parchment base + left locked cumulus storm bank + right unlocked BIG Egypt nameplate
	var map_floor := MeshInstance3D.new()
	var pm := PlaneMesh.new(); pm.size = Vector2(22.0, 12.0)
	map_floor.mesh = pm
	var fmat := StandardMaterial3D.new(); fmat.albedo_color = Color(0.72, 0.60, 0.41)
	map_floor.material_override = fmat
	env_root.add_child(map_floor)

	var cloud_cluster := Node3D.new()
	cloud_cluster.position = Vector3(-3.4, 1.05, 0.0)
	var smat := ShaderMaterial.new(); smat.shader = _storm_shader
	var puffs := [
		[Vector3(-0.75, -0.10, 0.16), 0.78, 0.56],
		[Vector3(0.78, -0.08, 0.14), 0.74, 0.54],
		[Vector3(-0.36, 0.24, -0.08), 0.94, 0.70],
		[Vector3(0.36, 0.26, -0.06), 0.90, 0.68],
		[Vector3(0.0, 0.44, 0.0), 1.04, 0.76],
		[Vector3(-0.56, 0.06, -0.34), 0.68, 0.50],
		[Vector3(0.56, 0.08, -0.32), 0.66, 0.48],
	]
	for pf in puffs:
		var mi := MeshInstance3D.new()
		var sp := SphereMesh.new(); sp.radius = float(pf[1]); sp.height = float(pf[2]) * 2.0
		mi.mesh = sp; mi.position = pf[0]; mi.material_override = smat
		cloud_cluster.add_child(mi)
	var lock_lbl := Label3D.new()
	lock_lbl.text = "LOCKED ERA"
	lock_lbl.font_size = 56; lock_lbl.pixel_size = 0.0085; lock_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lock_lbl.position = Vector3(0.0, -0.62, 0.0)
	cloud_cluster.add_child(lock_lbl)
	env_root.add_child(cloud_cluster)

	var big_title := Label3D.new()
	big_title.text = "✦ ANCIENT EGYPT ✦"
	big_title.font_size = 86; big_title.pixel_size = 0.0085; big_title.outline_size = 18
	big_title.modulate = Color(1.0, 0.90, 0.54)
	big_title.outline_modulate = Color(0.08, 0.04, 0.02, 0.98)
	big_title.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	big_title.position = Vector3(3.4, 0.55, 0.0)
	env_root.add_child(big_title)

	await _snap("04_world_map_clouds_titles.png")
	env_root.queue_free()
	await process_frame

	# 3. Clean Step-by-Step Deck Builder (Step 2 Power Cards)
	var db: Control = _deck_builder_script.new()
	root.add_child(db)
	var prof: Dictionary = _catalog_script.get_default_profile()
	prof["custom_cards"] = ["SPEC_STORM", "SPEC_VAMPIRE", "SPEC_SHIELD"]
	prof["unlocked_custom_cards"] = ["SPEC_STORM", "SPEC_VAMPIRE", "SPEC_SHIELD", "SPEC_MIDAS", "SPEC_ORACLE", "SPEC_JESTER"]
	db.call("setup_builder", prof, "cs")
	db.call("_go_to_step", 1)
	await _snap("02_deck_builder_clean.png")
	db.queue_free()
	await process_frame

	# 4. Regional 2.5D Map ("antika") with Detailed Clouds + BIG Bold Unlocked City Ribbon
	var rmap: Control = _regional_map_script.new()
	root.add_child(rmap)
	rmap.call("open_region", "antika", {"era_stage": {"antika": 0}, "era_cleared": {}}, "cs")
	await _snap("03_regional_map_clouds.png")
	rmap.queue_free()
	await process_frame

	# 5. Graphic-Novel Woodcut Comic Page (COMIC_CITY_ALEXANDRIA)
	var cp: Control = _comic_player_script.new()
	root.add_child(cp)
	cp.call("play_scene", "COMIC_CITY_ALEXANDRIA", "cs", false, false, true)
	await create_timer(0.50).timeout
	cp.call("advance_or_finish") # Panel 2 (or finish P1 typing)
	await create_timer(0.50).timeout
	while int(cp.get("_panel_idx")) < 2:
		cp.call("advance_or_finish")
		await create_timer(0.15).timeout
	await create_timer(0.60).timeout
	var pnodes: Array = cp.get("_panel_nodes")
	if pnodes.size() > 2:
		var b3 = pnodes[2].get("bubble_lbl", null)
		if is_instance_valid(b3) and b3.visible_characters < b3.get_total_character_count():
			cp.call("advance_or_finish")
	await create_timer(0.25).timeout
	await _snap("05_comic_graphic_novel.png")
	cp.queue_free()
	await process_frame

	# 6. StoryLoreDevTool Tab 0 (27 comics + CITY filter)
	var dev: Control = _story_dev_script.new()
	root.add_child(dev)
	dev.call("open_tool", "cs")
	await _snap("06_story_dev_tool.png")
	dev.queue_free()

	quit(0)
