extends SceneTree
## Headless verification suite for Phase 8 Batch B:
##   P8-26: Prehistoric Ukraine distinct grounded settlement building variation
##   P8-28: Ancient Egypt asymmetric wind-carved dunes & flat Western Pyramid plinth
##   P8-29: Redesigned sculpted matte woodcut Egyptian opponent (opp_antika.glb)
##   P8-31: Imperial Rome 5 building fixes (Harbor, Insulae, Pantheon, Villa, Aqueduct)
##   P8-32: Northern Roman Apennine ridge peaks & 1024px limestone strata (zero orange mesas)

const CampaignEncounterAtlas := preload("res://scripts/campaign/campaign_encounter_atlas.gd")
const RegionalMap25DScript := preload("res://scripts/ui/regional_map_25d.gd")
const EgyptCampaignWorldBuilder := preload("res://scripts/world/egypt_campaign_world_builder.gd")
const RomeCampaignWorldBuilder := preload("res://scripts/world/rome_campaign_world_builder.gd")
const CharacterRig3D := preload("res://scripts/battle/character_rig_3d.gd")

var _passes := 0
var _fails := 0


func _init() -> void:
	create_timer(110.0).timeout.connect(func() -> void:
		push_error("TIMEOUT: verify_phase8_batch_b.gd")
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


func _collect_mesh_stats(node: Node, stats: Dictionary) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			for si in range(mi.mesh.get_surface_count()):
				var arr := mi.mesh.surface_get_arrays(si)
				if arr.size() > Mesh.ARRAY_VERTEX and arr[Mesh.ARRAY_VERTEX] is PackedVector3Array:
					stats["verts"] = int(stats["verts"]) + (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
				var m := mi.get_active_material(si)
				if m is StandardMaterial3D:
					stats["mats"].append(m as StandardMaterial3D)
	for ch in node.get_children():
		_collect_mesh_stats(ch, stats)


func _run() -> void:
	print("=== verify_phase8_batch_b.gd ===")

	# --- P8-26: Prehistoric Ukraine distinct settlement building variation ---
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

	var lodge := diorama.find_child("UniqueBldg_Curated_ShamanDomeLodge", true, false) as Node3D
	_check("P8-26 UniqueBldg_Curated_ShamanDomeLodge exists", is_instance_valid(lodge))
	var lodge_cat := String(lodge.get_meta("grounding_category", "")) if is_instance_valid(lodge) else ""
	_check("P8-26 lodge grounding_category is unique_bldg", lodge_cat == "unique_bldg", "cat=%s" % lodge_cat)
	_check("P8-26 distinct GLB assets exist on disk",
		ResourceLoader.exists("res://assets/campaigns/pravek_ua/environment/buildings/prv_shaman_dome_lodge.glb")
		and ResourceLoader.exists("res://assets/campaigns/pravek_ua/environment/buildings/prv_pelts_workshop_awning.glb")
		and ResourceLoader.exists("res://assets/campaigns/pravek_ua/environment/buildings/prv_watch_mound_cairn.glb"))
	var vig_src := FileAccess.get_file_as_string("res://scripts/world/encounter_location_3d.gd")
	_check("P8-26 PRV_02/PRV_04 diversified vignettes wired",
		vig_src.contains("prv_pelts_workshop_awning.glb") and vig_src.contains("prv_watch_mound_cairn.glb"))
	rmap.close_region()

	# --- P8-28: Ancient Egypt wind-carved dunes & flat Western Pyramid plinth ---
	var d_min := 999.0
	var d_max := -999.0
	for sx in range(-38, 39, 4):
		for sz in [-20, -14, 14, 20]:
			var hy := EgyptCampaignWorldBuilder._raw_height(float(sx), float(sz))
			d_min = minf(d_min, hy)
			d_max = maxf(d_max, hy)
	_check("P8-28 Egypt dune erg span >= 2.2m", (d_max - d_min) >= 2.2, "span=%.2f (%.2f..%.2f)" % [d_max - d_min, d_min, d_max])

	var pyr_c := Vector2(-26.5, -2.5)
	var p_min := 999.0
	var p_max := -999.0
	for deg in range(0, 360, 45):
		var rad := deg_to_rad(float(deg))
		var h := EgyptCampaignWorldBuilder._raw_height(pyr_c.x + cos(rad) * 3.5, pyr_c.y + sin(rad) * 3.5)
		p_min = minf(p_min, h)
		p_max = maxf(p_max, h)
	var h_ctr := EgyptCampaignWorldBuilder._raw_height(pyr_c.x, pyr_c.y)
	p_min = minf(p_min, h_ctr)
	p_max = maxf(p_max, h_ctr)
	_check("P8-28 Western Pyramid plinth stays flat (spread <= 0.45m)", (p_max - p_min) <= 0.45, "spread=%.3f" % (p_max - p_min))

	var eg_shader := FileAccess.get_file_as_string("res://shaders/egypt_campaign_terrain.gdshader")
	_check("P8-28 Egypt shader has wind-ripple & slip-face shading",
		(eg_shader.contains("wind") or eg_shader.contains("ripple")) and (eg_shader.contains("slip") or eg_shader.contains("lee")))

	# --- P8-29: Redesigned sculpted matte woodcut Egyptian opponent ---
	var opp_packed := ResourceLoader.load("res://assets/models/opponents/opp_antika.glb") as PackedScene
	_check("P8-29 opp_antika.glb loads", opp_packed != null)
	if opp_packed != null:
		var opp := opp_packed.instantiate()
		var pivots_ok := true
		var missing_pivots: Array[String] = []
		for pn in ["TorsoPivot", "HeadPivot", "ArmLPivot", "ArmRPivot", "EyeL", "EyeR"]:
			if opp.find_child(pn, true, false) == null:
				pivots_ok = false
				missing_pivots.append(pn)
		_check("P8-29 rig pivots present (Torso/Head/Arms/Eyes)", pivots_ok, "missing=%s" % str(missing_pivots))
		var stats := {"verts": 0, "mats": []}
		_collect_mesh_stats(opp, stats)
		_check("P8-29 sculpted bust vertex count >= 10000", int(stats["verts"]) >= 10000, "verts=%d" % int(stats["verts"]))
		var matte_ok := true
		var mat_details: Array[String] = []
		for m_any in stats["mats"]:
			var sm := m_any as StandardMaterial3D
			var has_orm := sm.orm_texture != null or sm.roughness_texture != null
			mat_details.append("%s(r=%.2f,orm=%s)" % [sm.resource_name, sm.roughness, str(has_orm)])
			if not has_orm and sm.roughness < 0.65:
				matte_ok = false
		_check("P8-29 materials matte/weathered (roughness >= 0.65 or ORM bound)", matte_ok, ", ".join(mat_details))
		opp.free()
	var ram_prof := CharacterRig3D.get_profile("antika_ramesses")
	_check("P8-29 antika_ramesses profile preserves PBR & regalia",
		bool(ram_prof.get("preserve_pbr_textures", false)) and bool(ram_prof.get("has_own_boss_regalia", false)))

	# --- P8-31: Imperial Rome 5 building fixes ---
	var chk_mat_name := func(glb_path: String, mesh_name: String) -> String:
		var ps := ResourceLoader.load(glb_path) as PackedScene
		if ps == null:
			return ""
		var inst := ps.instantiate()
		var mi := inst.find_child(mesh_name, true, false) as MeshInstance3D
		var out := ""
		if mi != null and mi.mesh != null and mi.mesh.get_surface_count() > 0:
			var m := mi.get_active_material(0)
			out = m.resource_name if m != null else ""
		inst.free()
		return out

	var chk_min_y := func(glb_path: String, mesh_name: String) -> float:
		var ps := ResourceLoader.load(glb_path) as PackedScene
		if ps == null:
			return 999.0
		var inst := ps.instantiate()
		var mi := inst.find_child(mesh_name, true, false) as MeshInstance3D
		var min_y := 999.0
		if mi != null and mi.mesh != null:
			min_y = mi.mesh.get_aabb().position.y
		inst.free()
		return min_y

	var ins_win_mat: String = chk_mat_name.call("res://assets/models/env_kits/rome/rome_insulae_market.glb", "InsulaeWindows")
	var mkt_can_mat: String = chk_mat_name.call("res://assets/models/env_kits/rome/rome_insulae_market.glb", "MarketCanopies")
	_check("P8-31 InsulaeWindows uses mat_dark_arch", ins_win_mat == "mat_dark_arch", "mat=%s" % ins_win_mat)
	_check("P8-31 MarketCanopies uses mat_travertine", mkt_can_mat == "mat_travertine", "mat=%s" % mkt_can_mat)

	var villa_ps := ResourceLoader.load("res://assets/models/env_kits/rome/rome_tuscan_villa.glb") as PackedScene
	var villa_inst := villa_ps.instantiate() if villa_ps != null else null
	_check("P8-31 VillaGlow replaced by VillaWindowRecess & VillaShutters",
		villa_inst != null
		and villa_inst.find_child("VillaGlow", true, false) == null
		and villa_inst.find_child("VillaWindowRecess", true, false) != null
		and villa_inst.find_child("VillaShutters", true, false) != null)
	if villa_inst != null:
		villa_inst.free()

	var harbor_min_y: float = chk_min_y.call("res://assets/models/env_kits/rome/rome_harbor_port.glb", "HarborQuay")
	var aq_min_y: float = chk_min_y.call("res://assets/models/env_kits/rome/rome_aqueduct_span.glb", "AqueductPiers")
	_check("P8-31 HarborQuay deep seawall skirt (min_y <= -0.75)", harbor_min_y <= -0.75, "min_y=%.3f" % harbor_min_y)
	_check("P8-31 AqueductPiers deep footings (min_y <= -0.45)", aq_min_y <= -0.45, "min_y=%.3f" % aq_min_y)

	# Build Rome world and verify Aqueduct clearance, Pantheon rotation, distant mountains & height span
	var rim_encs := CampaignEncounterAtlas.get_era_encounters("rim")
	var steps_rim: Array = diorama.call("begin_staged_era_build", "rim", rim_encs)
	for _i in range(steps_rim.size()):
		diorama.call("step_staged_era_build")
	await process_frame

	var aq_min_dist := 999.0
	var panth_rot := -999.0
	var bldg_pts_check: Array[Vector3] = []
	for enc in rim_encs:
		var uv: Vector2 = enc.get("map_uv", Vector2(0.5, 0.5))
		bldg_pts_check.append(Vector3((uv.x - 0.5) * RomeCampaignWorldBuilder.WORLD_W, 0.0, (uv.y - 0.5) * RomeCampaignWorldBuilder.WORLD_D))
	for wp in bldg_pts_check:
		aq_min_dist = minf(aq_min_dist, Vector2(wp.x, wp.z).distance_to(Vector2(17.2 * RomeCampaignWorldBuilder.GEO_SCALE, 2.8 * RomeCampaignWorldBuilder.GEO_SCALE)))
	var rome_src := FileAccess.get_file_as_string("res://scripts/world/rome_campaign_world_builder.gd")
	_check("P8-31 Aqueduct clear of all Rome waypoints (>= 3.5m)", aq_min_dist >= 3.5 and rome_src.contains("Vector2(17.2 * GEO_SCALE, 2.8 * GEO_SCALE)"), "min_dist=%.2fm" % aq_min_dist)
	_check("P8-31 Pantheon portico faces road (rot ~3.26)", rome_src.contains('"rome_pantheon_rotunda", "pos": Vector2(-17.8 * GEO_SCALE, -5.8 * GEO_SCALE), "rot": 3.26'))

	# --- P8-32: Northern Roman Apennine ridge peaks & 1024px limestone strata ---
	var alb_img := Image.load_from_file(ProjectSettings.globalize_path("res://assets/textures/terrain/rome_apennine_rock_albedo.png"))
	var nrm_img := Image.load_from_file(ProjectSettings.globalize_path("res://assets/textures/terrain/rome_apennine_rock_normal.png"))
	_check("P8-32 rome_apennine_rock_albedo.png is 1024x1024", alb_img != null and alb_img.get_width() == 1024 and alb_img.get_height() == 1024,
		"size=%s" % (str(alb_img.get_size()) if alb_img != null else "null"))
	_check("P8-32 rome_apennine_rock_normal.png is 1024x1024", nrm_img != null and nrm_img.get_width() == 1024 and nrm_img.get_height() == 1024,
		"size=%s" % (str(nrm_img.get_size()) if nrm_img != null else "null"))
	_check("P8-32 distant mountains bind rome_apennine_rock (no Egypt mesas)",
		rome_src.contains("rome_apennine_rock_albedo.png") and not rome_src.contains("egypt_bedrock_strata_albedo.png"))
	var dist_mm := diorama.find_child("RomeDistantApennines_MM", true, false) as MultiMeshInstance3D
	_check("P8-32 RomeDistantApennines_MM present with instances", is_instance_valid(dist_mm) and dist_mm.multimesh != null and dist_mm.multimesh.instance_count >= 20,
		"count=%d" % (dist_mm.multimesh.instance_count if is_instance_valid(dist_mm) and dist_mm.multimesh != null else 0))

	var r_min := 999.0
	var r_max := -999.0
	var rs := RomeCampaignWorldBuilder.GEO_SCALE
	for sx in range(-42, 43, 4):
		for sz in range(-28, 25, 4):
			var hy := RomeCampaignWorldBuilder.sample_height(float(sx) * rs, float(sz) * rs, bldg_pts_check)
			r_min = minf(r_min, hy)
			r_max = maxf(r_max, hy)
	_check("P8-32 Rome height span >= 10.0m", (r_max - r_min) >= 10.0, "span=%.2f" % (r_max - r_min))

	rmap.close_region()
	rmap.queue_free()
	await process_frame

	print("=== RESULT verify_phase8_batch_b: %d passed, %d failed ===" % [_passes, _fails])
	quit(0 if _fails == 0 else 1)
