extends SceneTree
## Headless verification suite for Phase 8 Comics & Waterfall batch:
##   P8-13: Prehistoric Ukraine Desna river northern gorge waterfall & SE canyon exit
##   P8-22: Character-free woodcut comic redesign P2-P5 (preserving P1/P6/P7/P8)
##   P8-06: Seamless 24-frame monochrome P8 steppe wind loop (zero snow)

const CampaignEncounterAtlas := preload("res://scripts/campaign/campaign_encounter_atlas.gd")
const RegionalMap25DScript := preload("res://scripts/ui/regional_map_25d.gd")

const COMIC_DIR := "res://assets/story/comics/COMIC_GLOBAL_OPENING"

var _passes := 0
var _fails := 0


func _init() -> void:
	create_timer(110.0).timeout.connect(func() -> void:
		push_error("TIMEOUT: verify_phase8_comics_and_waterfall.gd")
		quit(124)
	)
	call_deferred("_run")


func _check(label: String, cond: bool, detail: String = "") -> void:
	if cond:
		_passes += 1
		print("  [PASS] %s%s" % [label, (" — " + detail) if detail != "" else ""])
	else:
		_fails += 1
		push_error("  [FAIL] %s%s" % [label, (" — " + detail) if detail != "" else ""])


func _count_sphere_meshes(node: Node) -> int:
	var c := 0
	if node is MeshInstance3D and (node as MeshInstance3D).mesh is SphereMesh:
		c += 1
	for ch in node.get_children():
		c += _count_sphere_meshes(ch)
	return c


func _mesh_z_bounds(mi: MeshInstance3D) -> Vector2:
	if mi == null or mi.mesh == null:
		return Vector2(9999.0, -9999.0)
	var aabb := mi.mesh.get_aabb()
	var zmin := 9999.0
	var zmax := -9999.0
	for ix in range(2):
		for iy in range(2):
			for iz in range(2):
				var corner := aabb.position + Vector3(
					aabb.size.x * float(ix),
					aabb.size.y * float(iy),
					aabb.size.z * float(iz)
				)
				var wp := mi.global_transform * corner
				zmin = minf(zmin, wp.z)
				zmax = maxf(zmax, wp.z)
	return Vector2(zmin, zmax)


func _run() -> void:
	print("=== verify_phase8_comics_and_waterfall.gd ===")

	# --- P8-13: Prehistoric Ukraine river, northern waterfall, plunge pool & SE exit ---
	var rmap := RegionalMap25DScript.new()
	rmap.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(rmap)
	await process_frame
	var diorama := rmap.get("_env_diorama") as Node
	var prv_encs := CampaignEncounterAtlas.get_era_encounters("pravek_ua")
	var steps_prv: Array = diorama.call("begin_staged_era_build", "pravek_ua", prv_encs)
	for _i in range(steps_prv.size()):
		diorama.call("step_staged_era_build")
	await process_frame

	_check("P8-13 shaders exist",
		ResourceLoader.exists("res://shaders/prehistoric_waterfall.gdshader")
		and ResourceLoader.exists("res://shaders/prehistoric_waterfall_foam.gdshader"))

	var wf := diorama.find_child("PrehistoricRiverWaterfall", true, false) as Node3D
	_check("P8-13 PrehistoricRiverWaterfall exists", is_instance_valid(wf))
	if is_instance_valid(wf):
		print("  [INFO] wf children: ", wf.get_children().map(func(c): return String(c.name)))
		var upper_n := diorama.find_child("UpperRiverStream", true, false)
		var casc_n := wf.find_child("WaterfallCascade", true, false)
		var foam_n := wf.find_child("WaterfallPlungeFoam", true, false)
		if casc_n == null:
			casc_n = diorama.find_child("WaterfallCascade", true, false)
		if foam_n == null:
			foam_n = diorama.find_child("WaterfallPlungeFoam", true, false)
		_check("P8-13 UpperRiverStream exists", is_instance_valid(upper_n))
		_check("P8-13 WaterfallCascade exists", is_instance_valid(casc_n))
		_check("P8-13 WaterfallPlungeFoam exists", is_instance_valid(foam_n))
		var sph := _count_sphere_meshes(wf)
		_check("P8-13 zero SphereMesh under waterfall", sph == 0, "count=%d" % sph)

	var bluffs := diorama.find_child("PrehistoricSouthernExitBluffs", true, false) as Node3D
	_check("P8-13 PrehistoricSouthernExitBluffs exists", is_instance_valid(bluffs))

	var anim_river := diorama.find_child("AnimRiver", true, false) as MeshInstance3D
	_check("P8-13 AnimRiver MeshInstance3D exists", is_instance_valid(anim_river))
	if is_instance_valid(anim_river):
		var zb := _mesh_z_bounds(anim_river)
		_check("P8-13 AnimRiver starts under waterfall (z_min <= -19.5)", zb.x <= -19.5, "z_min=%.2f" % zb.x)
		_check("P8-13 AnimRiver extends to southern exit (z_max >= 56.0)", zb.y >= 56.0, "z_max=%.2f" % zb.y)

	# Plunge depression & SE canyon bend check
	var rx_bridge: float = diorama.call("_river_center_x", "pravek_ua", 2.5)
	var rx_south: float = diorama.call("_river_center_x", "pravek_ua", 52.0)
	var rx_24: float = diorama.call("_river_center_x", "pravek_ua", 24.0)
	_check("P8-13 SE bend deflects river east at z=52 vs z=24 (>= 5.0m)", rx_south - rx_24 >= 5.0, "rx_24=%.2f rx_52=%.2f delta=%.2f" % [rx_24, rx_south, rx_south - rx_24])
	var pool_min_y := 999.0
	for dz in range(-192, -145, 4):
		var zf := float(dz) * 0.1
		var rx_p: float = diorama.call("_river_center_x", "pravek_ua", zf)
		var yh: float = diorama.call("_sample_terrain_h", "pravek_ua", rx_p, zf)
		pool_min_y = minf(pool_min_y, yh)
	_check("P8-13 plunge pool depression min_y <= -0.10", pool_min_y <= -0.10, "min_y=%.3f" % pool_min_y)

	# P8-25 bridge-road flush preservation check
	var bridge_pos: Vector3 = diorama.get("_pravek_bridge_pos")
	var bridge_dir: Vector3 = diorama.get("_pravek_bridge_dir")
	var deck_y: float = float(diorama.get("_pravek_bridge_deck_y"))
	var road_ends_ok := bridge_pos.x > -500.0 and bridge_dir.length() > 0.5
	_check("P8-13 P8-25 bridge metadata intact", road_ends_ok, "rx_bridge=%.2f pos=%s deck_y=%.3f" % [rx_bridge, str(bridge_pos), deck_y])
	if road_ends_ok:
		var bridge_node := diorama.find_child("PravekRiverBridge", true, false) as Node3D
		if not is_instance_valid(bridge_node):
			bridge_node = diorama.find_child("PrehistoricLogBridge", true, false) as Node3D
		if not is_instance_valid(bridge_node):
			bridge_node = diorama.find_child("LogFord", true, false) as Node3D
		var half_span := 3.2
		var dir_n := bridge_dir.normalized()
		var west_p := bridge_pos - dir_n * half_span
		var east_p := bridge_pos + dir_n * half_span
		var h_w: float = diorama.call("_sample_terrain_h", "pravek_ua", west_p.x, west_p.z)
		var h_e: float = diorama.call("_sample_terrain_h", "pravek_ua", east_p.x, east_p.z)
		_check("P8-13 west approach elevation flush vs deck (<= 0.55m)", absf(h_w - deck_y) <= 0.55, "h_w=%.3f deck_y=%.3f" % [h_w, deck_y])
		_check("P8-13 east approach elevation flush vs deck (<= 0.55m)", absf(h_e - deck_y) <= 0.55, "h_e=%.3f deck_y=%.3f" % [h_e, deck_y])

	# Floating props audit on Prehistoric Ukraine
	var audit: Dictionary = diorama.call("get_grounding_audit") if diorama.has_method("get_grounding_audit") else {}
	if not audit.is_empty():
		var fc := int(audit.get("floating_count", 0))
		_check("P8-13 zero floating props on pravek_ua", fc == 0, "floating=%d" % fc)

	rmap.close_region()
	rmap.queue_free()
	await process_frame

	# --- P8-22 & P8-06 cross-check ---
	var m_path := COMIC_DIR + "/anim_layers/comic_redesign_manifest.json"
	_check("P8-22 manifest exists", FileAccess.file_exists(m_path))
	_check("P8-22 obsolete p5_L1_mid.png removed", not FileAccess.file_exists(COMIC_DIR + "/p5_L1_mid.png"))
	_check("P8-22 obsolete p5_L2_fg.png removed", not FileAccess.file_exists(COMIC_DIR + "/p5_L2_fg.png"))
	var p8_meta_p := COMIC_DIR + "/anim_layers/p8_loop_meta.json"
	var p8_ok := false
	if FileAccess.file_exists(p8_meta_p):
		var f := FileAccess.open(p8_meta_p, FileAccess.READ)
		var d: Variant = JSON.parse_string(f.get_as_text())
		f.close()
		if d is Dictionary:
			p8_ok = str((d as Dictionary).get("fx_type", "")) == "wind" and bool((d as Dictionary).get("snow_removed", false)) and ((d as Dictionary).get("frames", []) as Array).size() == 24
	_check("P8-06 p8_loop_meta.json declares 24-frame wind loop without snow", p8_ok)

	print("PHASE8_COMICS_WATERFALL_VERIFY: %d passed, %d failed" % [_passes, _fails])
	quit(0 if _fails == 0 else 1)
