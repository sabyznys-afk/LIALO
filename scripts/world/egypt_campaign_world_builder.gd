class_name EgyptCampaignWorldBuilder
extends RefCounted
## Large-Scale Multi-Biome 3D Egypt Campaign World Builder (264x168 playable, 420x280 skirt; ~8.4x area).
## Generates 10 distinct geographical Egyptian regions:
##   1. Sandy Desert, 2. Rocky Desert, 3. Nile River Valley + Delta, 4. Fertile Agricultural Land,
##   5. Three Depressed Desert Oases, 6. Sandstone Cliffs, 7. Wind-Sculpted Dune Fields,
##   8. Giza Pyramid Plateau, 9. Ancient Settlement Terraces, 10. Carved Dry Wadis.
## Places all 13 Egyptian architectural GLB archetypes, wind-animated MultiMesh LOD foliage,
## procedural papyrus & oasis flowers, spline-aligned Nile water, soaring birds, and expedition roads.

const Toon := preload("res://scripts/toon_style.gd")
const MeshBatchHelper := preload("res://scripts/core/mesh_batch_helper.gd")

const WORLD_W := 264.0
const WORLD_D := 168.0
const TERRAIN_W := 500.0
const TERRAIN_D := 340.0
const GRID_COLS := 240
const GRID_ROWS := 170
const GEO_SCALE := 2.85  # Expands geographic layout ~8.1x area while keeping buildings & trees human-scale

const TERRAIN_SHADER_PATH := "res://shaders/egypt_campaign_terrain.gdshader"
const WATER_SHADER_PATH := "res://shaders/egypt_stage1_nile_water.gdshader"
const FOLIAGE_WIND_SHADER_PATH := "res://shaders/egypt_foliage_wind.gdshader"
const HEAT_HAZE_SHADER_PATH := "res://shaders/desert_heat_haze.gdshader"

const TEX_DIR := "res://assets/textures/environments/egypt_stage1/"
const MODEL_DIR := "res://assets/models/environments/egypt_stage1/"
const EGYPT_KIT_DIR := "res://assets/models/env_kits/egypt/"

const OASIS_SITES: Array[Dictionary] = [
	{"name": "SiwaOasis", "pos": Vector2(-24.0, -14.0), "radius": 6.2},
	{"name": "WesternErgOasis", "pos": Vector2(-72.0, -40.0), "radius": 7.2},
	{"name": "SouthernWadiOasis", "pos": Vector2(42.0, 46.0), "radius": 6.6},
]

const ALL_EGYPT_ARCHETYPES: Array[String] = [
	"egypt_residential_house",
	"egypt_admin_palace",
	"egypt_temple_complex",
	"egypt_pyramid_complex",
	"egypt_step_pyramid",
	"egypt_obelisk_precinct",
	"egypt_tomb_complex",
	"egypt_marketplace",
	"egypt_granary_complex",
	"egypt_fortress_tower",
	"egypt_oasis_settlement",
	"egypt_river_port",
	"egypt_monumental_gateway",
]


static func nile_center_x(z: float) -> float:
	# Sweeping S-curved Nile from SW cliffs past Luxor toward Northern Delta (expanded geographic span)
	var zl := z / GEO_SCALE
	return (-5.8 - zl * 0.72 + sin(zl * 0.085 + 0.35) * 4.8) * GEO_SCALE


static func nile_delta_east_x(z: float) -> float:
	# Secondary braided Nile Delta distributary flowing NE past Alexandria
	var zl := z / GEO_SCALE
	var t := clampf((-3.0 - zl) / 26.0, 0.0, 1.0)
	return (nile_center_x(-3.0 * GEO_SCALE) / GEO_SCALE + t * 14.5 + sin(zl * 0.14) * 1.4) * GEO_SCALE


static func nile_half_width(z: float) -> float:
	var zl := z / GEO_SCALE
	var delta_w := smoothstep(-6.0, -34.0, zl) * 3.4
	return 4.6 + 0.65 * sin(zl * 0.16) + delta_w


static func _wadi_dist(x: float, z: float) -> float:
	var xl := x / GEO_SCALE
	var zl := z / GEO_SCALE
	# Wadi A: SE rocky canyon winding down toward central valley
	var wx_a := 18.0 + sin(zl * 0.13) * 5.2 + (zl - 14.0) * 0.55
	var d_a := absf(xl - wx_a) if (zl > 4.0 and zl < 36.0) else 99.0
	# Wadi B: SW gorge approach
	var wz_b := 15.5 + sin(xl * 0.14) * 3.4
	var d_b := absf(zl - wz_b) if (xl < -18.0 and xl > -46.0) else 99.0
	return minf(d_a, d_b) * GEO_SCALE


static func _raw_height(x: float, z: float) -> float:
	var xl := x / GEO_SCALE
	var zl := z / GEO_SCALE
	var h := 0.55

	# 1. Outer sandstone escarpment & perimeter horizon cliffs (continuous horizon wall prevents empty voids)
	var edge_x := absf(x) / (WORLD_W * 0.50)
	var edge_z := absf(z) / (WORLD_D * 0.50)
	var edge_d := maxf(edge_x, edge_z)
	var escarpment := smoothstep(0.78, 1.48, edge_d) * (10.5 + 2.6 * sin(xl * 0.14) * cos(zl * 0.12))
	h += escarpment

	# 2. Asymmetric Wind-Carved Barchan / Transverse Desert Dunes (gentle windward slope, crisp crest, steeper slip-face)
	var west_erg := smoothstep(-8.0, -30.0, xl) * (1.0 - smoothstep(16.0, 36.0, absf(zl)))
	var south_erg := smoothstep(6.0, 24.0, zl) * smoothstep(-30.0, 22.0, xl) * 0.78
	var east_erg := smoothstep(12.0, 32.0, xl) * smoothstep(2.0, -24.0, zl) * 0.55
	var dune_zone := clampf(maxf(west_erg, maxf(south_erg, east_erg)), 0.0, 1.0)
	# Fade dunes smoothly down around Nile floodplain and the 3 oasis basins so shoreline/water stay clean
	var nile_mask := smoothstep(nile_half_width(z) + 5.5, nile_half_width(z) + 19.0, absf(x - nile_center_x(z)))
	var oasis_mask := 1.0
	for oas_d in OASIS_SITES:
		var od_m := Vector2(x - (oas_d["pos"] as Vector2).x, z - (oas_d["pos"] as Vector2).y).length()
		var orad_m := float(oas_d["radius"])
		oasis_mask = minf(oasis_mask, smoothstep(orad_m + 3.5, orad_m + 14.5, od_m))
	# Keep the Western Pyramid monument terrace flat so no dune slip-face buries its stepped plinth
	var w_pyr_d := Vector2(xl - (-26.5), zl - (-2.5)).length()
	var pyr_mask := smoothstep(4.2, 10.5, w_pyr_d)
	var erg_env := dune_zone * nile_mask * oasis_mask * pyr_mask

	var warp1 := sin(zl * 0.11 + xl * 0.05) * 1.45 + cos(xl * 0.08 - zl * 0.09) * 0.90
	var warp2 := cos(zl * 0.14 - xl * 0.07) * 1.10
	var phase1 := xl * 0.24 + zl * 0.13 + warp1
	var phase2 := xl * 0.15 - zl * 0.19 + warp2
	# Skewed asymmetric wave profile (gentle windward backslope -> sharp curved ridge -> steeper leeward slip-face)
	var s1 := sin(phase1) + 0.34 * sin(phase1 * 2.0 - 0.65)
	var crest1 := pow(clampf(0.5 + 0.42 * s1, 0.0, 1.0), 1.35)
	var s2 := sin(phase2) + 0.28 * sin(phase2 * 2.0 - 0.55)
	var crest2 := pow(clampf(0.5 + 0.42 * s2, 0.0, 1.0), 1.40)
	var dunes := (crest1 * 2.35 + crest2 * 1.05) * (0.14 + 0.86 * erg_env)
	h += dunes

	# 3. Eastern Mokattam Sandstone Cliffs & Rocky Desert Plateau
	var east_cliff := smoothstep(16.0, 42.0, xl) * smoothstep(-4.0, 24.0, zl)
	var plateau_steps := floorf((east_cliff * 3.8)) * 0.90 + (east_cliff * 1.65)
	var rock_hills := maxf(0.0, sin(xl * 0.18 + 0.7) * cos(zl * 0.19 - 0.3)) * 1.75 * smoothstep(8.0, 26.0, xl)
	h += plateau_steps + rock_hills

	# 4. Elevated Giza Limestone Plateau in NE
	var giza_d := Vector2((xl - 32.5) / 10.5, (zl + 8.5) / 8.5).length()
	var giza_plateau := (1.0 - smoothstep(0.68, 1.25, giza_d)) * 2.95
	h += giza_plateau

	# 5. Rolling Sandy Desert Undulation
	h += 0.34 * sin(xl * 0.13 + zl * 0.09) + 0.20 * cos(xl * 0.28 - zl * 0.23)

	# 6. Carved Dry Riverbeds & Wadis
	var wd := _wadi_dist(x, z)
	if wd < 4.2 * GEO_SCALE:
		var w_cut := (1.0 - smoothstep(0.8 * GEO_SCALE, 4.2 * GEO_SCALE, wd)) * 1.65
		h -= w_cut

	# 7. Nile River Valley & Braided Northern Delta Depression
	var nx := nile_center_x(z)
	var hw := nile_half_width(z)
	var rdist := absf(x - nx)
	if zl < -3.0:
		var dx_east := absf(x - nile_delta_east_x(z))
		rdist = minf(rdist, dx_east)
	# Broad alluvial floodplain depression
	var valley := (1.0 - smoothstep(hw, hw + 16.0, rdist)) * 0.72
	h -= valley
	# Deep carved river channel below water Y=0
	if rdist < hw + 2.2:
		var chan := 1.0 - smoothstep(hw * 0.45, hw + 2.2, rdist)
		h = lerpf(h, -1.85, chan)

	# Northern Mediterranean Sea / Delta Lagoon apron
	if zl < -25.0:
		var sea_t := smoothstep(-25.0, -39.0, zl)
		h = lerpf(h, -1.95, sea_t)

	# 8. Three Natural-Depression Desert Oases (water at Y = -0.04, bowl at Y = -0.72)
	for oas in OASIS_SITES:
		var op: Vector2 = oas["pos"]
		var orad: float = float(oas["radius"])
		var od := Vector2(x - op.x, z - op.y).length()
		if od < orad + 8.5:
			var rim_w := 1.0 - smoothstep(orad * 0.6, orad + 8.5, od)
			h = lerpf(h, 0.30, rim_w * 0.65)
		if od < orad:
			var bowl := 1.0 - smoothstep(orad * 0.35, orad, od)
			h = lerpf(h, -0.75, bowl)

	return h


static func sample_height(x: float, z: float, landmark_pts: Array[Vector3] = []) -> float:
	var h := _raw_height(x, z)
	# Smoothly blend level settlement pads under encounter landmarks so buildings never float
	for p in landmark_pts:
		var d := Vector2(x - p.x, z - p.z).length()
		if d < 7.2:
			var pad_w := 1.0 - smoothstep(3.2, 7.2, d)
			var target_y := maxf(0.32, p.y)
			h = lerpf(h, target_y, pad_w)
	return h


static func sample_biome_color(x: float, z: float, y: float, landmark_pts: Array[Vector3] = []) -> Color:
	var xl := x / GEO_SCALE
	var zl := z / GEO_SCALE
	var rdist := absf(x - nile_center_x(z))
	if zl < -3.0:
		rdist = minf(rdist, absf(x - nile_delta_east_x(z)))
	var hw := nile_half_width(z)

	# Fertile Nile alluvial plain + Delta + Oasis emerald rings
	var fertile := clampf(1.0 - smoothstep(hw + 1.0, hw + 15.5, rdist), 0.0, 1.0)
	for oas in OASIS_SITES:
		var op: Vector2 = oas["pos"]
		var orad: float = float(oas["radius"])
		var od := Vector2(x - op.x, z - op.y).length()
		fertile = maxf(fertile, (1.0 - smoothstep(orad * 0.75, orad + 7.5, od)) * 0.95)

	# Rocky desert / Sandstone cliffs / Giza plateau / Eastern scree slopes
	var rocky := smoothstep(2.1, 5.2, y) * 0.88
	var east_rock := smoothstep(14.0, 34.0, xl) * 0.78
	var giza_d := Vector2((xl - 32.5) / 10.5, (zl + 8.5) / 8.5).length()
	var giza_rock := (1.0 - smoothstep(0.65, 1.25, giza_d)) * 0.92
	rocky = clampf(maxf(rocky, maxf(east_rock, giza_rock)), 0.0, 1.0)

	# Wet silt along Nile banks, oases, dry wadi beds & compacted caravan corridors
	var wet := clampf(1.0 - smoothstep(-0.35, 0.55, y), 0.0, 1.0)
	var wd := _wadi_dist(x, z)
	if wd < 3.6 * GEO_SCALE:
		wet = maxf(wet, (1.0 - smoothstep(0.6 * GEO_SCALE, 3.6 * GEO_SCALE, wd)) * 0.78)
	if landmark_pts.size() >= 2:
		var p2 := Vector2(x, z)
		var min_rd := 999.0
		for li in range(landmark_pts.size() - 1):
			var a := Vector2(landmark_pts[li].x, landmark_pts[li].z)
			var b := Vector2(landmark_pts[li + 1].x, landmark_pts[li + 1].z)
			var ab := b - a
			var len_sq := ab.length_squared()
			var t_p := clampf((p2 - a).dot(ab) / maxf(0.001, len_sq), 0.0, 1.0)
			min_rd = minf(min_rd, p2.distance_to(a + ab * t_p))
		if min_rd < 8.5:
			wet = maxf(wet, (1.0 - smoothstep(1.8, 8.5, min_rd)) * 0.82)

	var dune := clampf(1.0 - maxf(fertile, rocky * 0.78), 0.05, 1.0)
	return Color(fertile, dune, rocky, wet)


static func build_world(
	era_root: Node3D,
	static_env: Node3D,
	pts: Array[Vector3],
	load_kit_cb: Callable,
	mat_provider_cb: Callable,
	anim_water: Array[Node3D],
	anim_fog: Array[Node3D],
) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2050

	var terrain_mesh := _build_terrain_mesh(era_root, pts)
	var water_meshes := _build_nile_and_oasis_waters(era_root, anim_water)
	var road_polylines := _build_desert_roads(era_root, pts)
	var spawned_archetypes := _place_egypt_settlements_and_monuments(static_env, pts, rng, load_kit_cb, mat_provider_cb)
	var foliage_counts := _populate_lod_foliage_and_boulders(era_root, pts, rng)
	_populate_settlement_purpose_props(era_root, pts, rng)
	_build_distant_desert_mountains(era_root, pts, rng)
	_build_horizon_clouds_and_heat_haze(era_root, anim_fog)

	var min_h := 999.0
	var max_h := -999.0
	var sum_h := 0.0
	var sum_h2 := 0.0
	var sample_n := 0
	for sx in range(-124, 125, 10):
		for sz in range(-76, 77, 8):
			var hy := sample_height(float(sx), float(sz), pts)
			min_h = minf(min_h, hy)
			max_h = maxf(max_h, hy)
			sum_h += hy
			sum_h2 += hy * hy
			sample_n += 1
	var mean_h := sum_h / float(maxi(1, sample_n))
	var var_h := maxf(0.0, (sum_h2 / float(maxi(1, sample_n))) - mean_h * mean_h)

	return {
		"world_w": WORLD_W,
		"world_d": WORLD_D,
		"terrain_w": TERRAIN_W,
		"terrain_d": TERRAIN_D,
		"min_height": min_h,
		"max_height": max_h,
		"height_span": max_h - min_h,
		"height_stddev": sqrt(var_h),
		"oasis_count": OASIS_SITES.size(),
		"water_mesh_count": water_meshes.size(),
		"terrain_ok": is_instance_valid(terrain_mesh),
		"road_polylines": road_polylines,
		"spawned_archetypes": spawned_archetypes,
		"foliage_counts": foliage_counts,
	}


static func _build_terrain_mesh(era_root: Node3D, pts: Array[Vector3]) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Precompute grid heights & biomes once
	var h_grid: Array[float] = []
	var c_grid: Array[Color] = []
	var stride := GRID_COLS + 1
	h_grid.resize(stride * (GRID_ROWS + 1))
	c_grid.resize(stride * (GRID_ROWS + 1))

	for r in range(GRID_ROWS + 1):
		var v := float(r) / float(GRID_ROWS)
		var z := (v - 0.5) * TERRAIN_D
		for c in range(GRID_COLS + 1):
			var u := float(c) / float(GRID_COLS)
			var x := (u - 0.5) * TERRAIN_W
			var y := sample_height(x, z, pts)
			var idx := r * stride + c
			h_grid[idx] = y
			c_grid[idx] = sample_biome_color(x, z, y, pts)

	for r in range(GRID_ROWS):
		var v0 := float(r) / float(GRID_ROWS)
		var v1 := float(r + 1) / float(GRID_ROWS)
		var z0 := (v0 - 0.5) * TERRAIN_D
		var z1 := (v1 - 0.5) * TERRAIN_D
		for c in range(GRID_COLS):
			var u0 := float(c) / float(GRID_COLS)
			var u1 := float(c + 1) / float(GRID_COLS)
			var x0 := (u0 - 0.5) * TERRAIN_W
			var x1 := (u1 - 0.5) * TERRAIN_W

			var i00 := r * stride + c
			var i10 := r * stride + (c + 1)
			var i01 := (r + 1) * stride + c
			var i11 := (r + 1) * stride + (c + 1)

			st.set_color(c_grid[i00]); st.set_uv(Vector2(u0, v0)); st.add_vertex(Vector3(x0, h_grid[i00], z0))
			st.set_color(c_grid[i10]); st.set_uv(Vector2(u1, v0)); st.add_vertex(Vector3(x1, h_grid[i10], z0))
			st.set_color(c_grid[i11]); st.set_uv(Vector2(u1, v1)); st.add_vertex(Vector3(x1, h_grid[i11], z1))

			st.set_color(c_grid[i00]); st.set_uv(Vector2(u0, v0)); st.add_vertex(Vector3(x0, h_grid[i00], z0))
			st.set_color(c_grid[i11]); st.set_uv(Vector2(u1, v1)); st.add_vertex(Vector3(x1, h_grid[i11], z1))
			st.set_color(c_grid[i01]); st.set_uv(Vector2(u0, v1)); st.add_vertex(Vector3(x0, h_grid[i01], z1))

	st.generate_normals()
	var terrain := MeshInstance3D.new()
	terrain.name = "EgyptSculptedTerrain"
	terrain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	terrain.mesh = st.commit()

	var tmat := ShaderMaterial.new()
	if ResourceLoader.exists(TERRAIN_SHADER_PATH):
		tmat.shader = load(TERRAIN_SHADER_PATH)
	tmat.set_shader_parameter("tex_fertile", Toon.tex(TEX_DIR + "egypt_nile_fertile_albedo.png"))
	tmat.set_shader_parameter("norm_fertile", Toon.tex(TEX_DIR + "egypt_nile_fertile_normal.png"))
	tmat.set_shader_parameter("tex_dune", Toon.tex(TEX_DIR + "egypt_dune_sand_albedo.png"))
	tmat.set_shader_parameter("norm_dune", Toon.tex(TEX_DIR + "egypt_dune_sand_normal.png"))
	tmat.set_shader_parameter("tex_bedrock", Toon.tex(TEX_DIR + "egypt_bedrock_strata_albedo.png"))
	tmat.set_shader_parameter("norm_bedrock", Toon.tex(TEX_DIR + "egypt_bedrock_strata_normal.png"))
	tmat.set_shader_parameter("tex_wet", Toon.tex(TEX_DIR + "egypt_wet_silt_albedo.png"))
	tmat.set_shader_parameter("norm_wet", Toon.tex(TEX_DIR + "egypt_wet_silt_normal.png"))
	tmat.set_shader_parameter("tex_gravel", Toon.tex(TEX_DIR + "egypt_gravel_sand_albedo.png"))
	tmat.set_shader_parameter("norm_gravel", Toon.tex(TEX_DIR + "egypt_gravel_sand_normal.png"))
	tmat.set_shader_parameter("tex_ochre", Toon.tex(TEX_DIR + "egypt_compacted_ochre_albedo.png"))
	tmat.set_shader_parameter("norm_ochre", Toon.tex(TEX_DIR + "egypt_compacted_ochre_normal.png"))
	tmat.set_shader_parameter("tex_scree", Toon.tex(TEX_DIR + "egypt_sandstone_scree_albedo.png"))
	tmat.set_shader_parameter("norm_scree", Toon.tex(TEX_DIR + "egypt_sandstone_scree_normal.png"))
	terrain.material_override = tmat
	era_root.add_child(terrain)
	return terrain


static func _make_water_mat() -> ShaderMaterial:
	var wmat := ShaderMaterial.new()
	if ResourceLoader.exists(WATER_SHADER_PATH):
		wmat.shader = load(WATER_SHADER_PATH)
	wmat.set_shader_parameter("col_shallow", Color(0.11, 0.45, 0.44, 1.0))
	wmat.set_shader_parameter("col_mid", Color(0.05, 0.31, 0.46, 1.0))
	wmat.set_shader_parameter("col_deep", Color(0.02, 0.16, 0.30, 1.0))
	wmat.set_shader_parameter("col_sky_ref", Color(0.62, 0.72, 0.80, 1.0))
	wmat.set_shader_parameter("wave_amp", 0.028)
	wmat.set_shader_parameter("flow_dir", -1.0)
	wmat.set_shader_parameter("current_speed", 0.78)
	return wmat


static func _build_nile_and_oasis_waters(era_root: Node3D, anim_water: Array[Node3D]) -> Array[MeshInstance3D]:
	var wmat := _make_water_mat()
	var out: Array[MeshInstance3D] = []

	# 1. Flowing Main Nile Ribbon + Northern Delta (arc-length spline UVs for true curve-following flow)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 160
	var z_min := -TERRAIN_D * 0.48
	var z_max := TERRAIN_D * 0.48
	var arc_y := 0.0
	for i in range(segs):
		var z0 := lerpf(z_min, z_max, float(i) / float(segs))
		var z1 := lerpf(z_min, z_max, float(i + 1) / float(segs))
		var x0 := nile_center_x(z0)
		var x1 := nile_center_x(z1)
		var seg_len := Vector2(x1 - x0, z1 - z0).length()
		var uv_y0 := arc_y * 0.14
		arc_y += seg_len
		var uv_y1 := arc_y * 0.14
		var hw0 := nile_half_width(z0) + 1.4
		var hw1 := nile_half_width(z1) + 1.4
		var u_steps := [-1.0, -0.5, 0.0, 0.5, 1.0]
		for ui in range(4):
			var ua: float = u_steps[ui]
			var ub: float = u_steps[ui + 1]
			var da := 1.0 - absf(ua)
			var db := 1.0 - absf(ub)
			var ca := Color(da, absf(ua), 0.0, 1.0)
			var cb := Color(db, absf(ub), 0.0, 1.0)
			var p00 := Vector3(x0 + ua * hw0, 0.0, z0)
			var p10 := Vector3(x0 + ub * hw0, 0.0, z0)
			var p01 := Vector3(x1 + ua * hw1, 0.0, z1)
			var p11 := Vector3(x1 + ub * hw1, 0.0, z1)
			st.set_color(ca); st.set_uv(Vector2(ua * 0.5 + 0.5, uv_y0)); st.add_vertex(p00)
			st.set_color(cb); st.set_uv(Vector2(ub * 0.5 + 0.5, uv_y0)); st.add_vertex(p10)
			st.set_color(cb); st.set_uv(Vector2(ub * 0.5 + 0.5, uv_y1)); st.add_vertex(p11)
			st.set_color(ca); st.set_uv(Vector2(ua * 0.5 + 0.5, uv_y0)); st.add_vertex(p00)
			st.set_color(cb); st.set_uv(Vector2(ub * 0.5 + 0.5, uv_y1)); st.add_vertex(p11)
			st.set_color(ca); st.set_uv(Vector2(ua * 0.5 + 0.5, uv_y1)); st.add_vertex(p01)

	# Delta East branch & Mediterranean Lagoon apron (depressed well below Main Nile inside fork so waves never Z-fight)
	var delta_z_end := -3.0 * GEO_SCALE
	var d_segs := 64
	var d_arc_y := 0.0
	for i in range(d_segs):
		var z0 := lerpf(-TERRAIN_D * 0.48, delta_z_end, float(i) / float(d_segs))
		var z1 := lerpf(-TERRAIN_D * 0.48, delta_z_end, float(i + 1) / float(d_segs))
		var x0 := nile_delta_east_x(z0)
		var x1 := nile_delta_east_x(z1)
		var d_len := Vector2(x1 - x0, z1 - z0).length()
		var duv0 := d_arc_y * 0.14
		d_arc_y += d_len
		var duv1 := d_arc_y * 0.14
		var fork_t0 := smoothstep(-3.0 * GEO_SCALE, -12.0 * GEO_SCALE, z0)
		var fork_t1 := smoothstep(-3.0 * GEO_SCALE, -12.0 * GEO_SCALE, z1)
		var sep_t0 := smoothstep(0.0, 9.5, (x0 - nile_center_x(z0)) - nile_half_width(z0))
		var sep_t1 := smoothstep(0.0, 9.5, (x1 - nile_center_x(z1)) - nile_half_width(z1))
		var hw_d0 := (1.4 + fork_t0 * 2.8) + smoothstep(-6.0, -34.0, z0 / GEO_SCALE) * 5.6
		var hw_d1 := (1.4 + fork_t1 * 2.8) + smoothstep(-6.0, -34.0, z1 / GEO_SCALE) * 5.6
		var dy0 := lerpf(-0.22, -0.015, sep_t0)
		var dy1 := lerpf(-0.22, -0.015, sep_t1)
		var u_steps := [-1.0, -0.5, 0.0, 0.5, 1.0]
		for ui in range(4):
			var ua: float = u_steps[ui]
			var ub: float = u_steps[ui + 1]
			var ca := Color((1.0 - absf(ua)) * sep_t0, lerpf(1.0, absf(ua), sep_t0), 0.0, 1.0)
			var cb := Color((1.0 - absf(ub)) * sep_t1, lerpf(1.0, absf(ub), sep_t1), 0.0, 1.0)
			var p00 := Vector3(x0 + ua * hw_d0, dy0, z0)
			var p10 := Vector3(x0 + ub * hw_d0, dy0, z0)
			var p01 := Vector3(x1 + ua * hw_d1, dy1, z1)
			var p11 := Vector3(x1 + ub * hw_d1, dy1, z1)
			st.set_color(ca); st.set_uv(Vector2(ua * 0.5 + 0.5, duv0)); st.add_vertex(p00)
			st.set_color(cb); st.set_uv(Vector2(ub * 0.5 + 0.5, duv0)); st.add_vertex(p10)
			st.set_color(cb); st.set_uv(Vector2(ub * 0.5 + 0.5, duv1)); st.add_vertex(p11)
			st.set_color(ca); st.set_uv(Vector2(ua * 0.5 + 0.5, duv0)); st.add_vertex(p00)
			st.set_color(cb); st.set_uv(Vector2(ub * 0.5 + 0.5, duv1)); st.add_vertex(p11)
			st.set_color(ca); st.set_uv(Vector2(ua * 0.5 + 0.5, duv1)); st.add_vertex(p01)

	st.generate_normals()
	var nile := MeshInstance3D.new()
	nile.name = "EgyptNileWater"
	nile.mesh = st.commit()
	nile.material_override = wmat
	nile.position.y = -0.04
	nile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	era_root.add_child(nile)
	anim_water.append(nile)
	out.append(nile)

	# 2. Three Depressed Desert Oasis Water Pools
	for oas in OASIS_SITES:
		var op: Vector2 = oas["pos"]
		var orad: float = float(oas["radius"]) * 0.86
		var ost := SurfaceTool.new()
		ost.begin(Mesh.PRIMITIVE_TRIANGLES)
		var ring_segs := 24
		var center_v := Vector3(op.x, 0.0, op.y)
		for ri in range(ring_segs):
			var a0 := float(ri) * TAU / float(ring_segs)
			var a1 := float(ri + 1) * TAU / float(ring_segs)
			var r0 := orad * (1.0 + 0.12 * sin(a0 * 3.0))
			var r1 := orad * (1.0 + 0.12 * sin(a1 * 3.0))
			var p0 := Vector3(op.x + cos(a0) * r0, 0.0, op.y + sin(a0) * r0)
			var p1 := Vector3(op.x + cos(a1) * r1, 0.0, op.y + sin(a1) * r1)
			ost.set_color(Color(0.85, 0.05, 0.0, 1.0)); ost.set_uv(Vector2(0.5, 0.5)); ost.add_vertex(center_v)
			ost.set_color(Color(0.15, 0.85, 0.0, 1.0)); ost.set_uv(Vector2(0.5 + cos(a0) * 0.5, 0.5 + sin(a0) * 0.5)); ost.add_vertex(p0)
			ost.set_color(Color(0.15, 0.85, 0.0, 1.0)); ost.set_uv(Vector2(0.5 + cos(a1) * 0.5, 0.5 + sin(a1) * 0.5)); ost.add_vertex(p1)
		ost.generate_normals()
		var pool := MeshInstance3D.new()
		pool.name = "OasisPool_%s" % String(oas["name"])
		pool.mesh = ost.commit()
		pool.material_override = wmat
		pool.position.y = -0.08
		pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		era_root.add_child(pool)
		anim_water.append(pool)
		out.append(pool)

	return out


static func _catmull_rom(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, t: float) -> Vector3:
	var t2 := t * t
	var t3 := t2 * t
	return 0.5 * (
		(2.0 * p1)
		+ (-p0 + p2) * t
		+ (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2
		+ (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3
	)


static func _build_desert_roads(era_root: Node3D, pts: Array[Vector3]) -> Array:
	var polylines: Array = []
	if pts.size() < 2:
		return polylines

	var all_samples: Array[Vector3] = []
	var sample_stage: Array[int] = []
	for i in range(pts.size() - 1):
		var a := pts[i]
		var b := pts[i + 1]
		var p_prev := pts[maxi(0, i - 1)]
		var p_next := pts[mini(pts.size() - 1, i + 2)]
		var seg_line: Array[Vector3] = []
		var segs := maxi(16, int(a.distance_to(b) * 1.8))
		for s in range(segs + 1):
			var t := float(s) / float(segs)
			var p := _catmull_rom(p_prev, a, b, p_next, t)
			p.y = maxf(0.22, sample_height(p.x, p.z, pts) + 0.08)
			seg_line.append(p)
			if s < segs or i == pts.size() - 2:
				all_samples.append(p)
				sample_stage.append(i)
		polylines.append(seg_line)

	# Detect Nile crossings and elevate road into graceful arched stone bridges
	var bridge_spans: Array[Vector2i] = []
	var in_span := false
	var span_start := 0
	for i in range(all_samples.size()):
		var p := all_samples[i]
		var over_river := absf(p.x - nile_center_x(p.z)) <= (nile_half_width(p.z) + 0.95)
		if over_river and not in_span:
			in_span = true
			span_start = maxi(0, i - 2)
		elif not over_river and in_span:
			in_span = false
			bridge_spans.append(Vector2i(span_start, mini(all_samples.size() - 1, i + 1)))
	if in_span:
		bridge_spans.append(Vector2i(span_start, all_samples.size() - 1))

	var skip_bridge_seg := {}
	for sp in bridge_spans:
		var s0 := sp.x
		var s1 := sp.y
		var span_len := maxi(1, s1 - s0)
		var base_y := maxf(all_samples[s0].y, all_samples[s1].y)
		base_y = maxf(base_y, 0.42)
		for k in range(s0, s1 + 1):
			var u := float(k - s0) / float(span_len)
			var arch := sin(u * PI) * 0.92
			all_samples[k].y = maxf(all_samples[k].y, base_y + arch)
			if k < s1:
				skip_bridge_seg[k] = true

	for i in range(all_samples.size()):
		var p := all_samples[i]
		if not skip_bridge_seg.has(i) and not skip_bridge_seg.has(maxi(0, i - 1)):
			var prev_p := all_samples[maxi(0, i - 1)]
			var next_p := all_samples[mini(all_samples.size() - 1, i + 1)]
			var tan_d := (next_p - prev_p)
			tan_d.y = 0.0
			var side_n := Vector3(-tan_d.z, 0.0, tan_d.x).normalized() if tan_d.length_squared() > 0.0001 else Vector3.RIGHT
			var jitter_x := sin(float(i) * 1.13) * 0.09 + cos(float(i) * 0.51) * 0.06
			p += side_n * jitter_x
			var h_c := sample_height(p.x, p.z, pts)
			var h_l := sample_height(p.x - side_n.x * 1.25, p.z - side_n.z * 1.25, pts)
			var h_r := sample_height(p.x + side_n.x * 1.25, p.z + side_n.z * 1.25, pts)
			p.y = maxf(p.y, maxf(h_c, maxf(h_l, h_r)) + 0.14)
			all_samples[i] = p

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base_hw := 1.12
	var skirt_drop := 0.36
	var curb_xforms: Array[Transform3D] = []
	for i in range(all_samples.size() - 1):
		if skip_bridge_seg.has(i):
			continue
		var p0 := all_samples[i]
		var p1 := all_samples[i + 1]
		var dir := p1 - p0
		dir.y = 0.0
		if dir.length_squared() < 0.0001:
			continue
		dir = dir.normalized()
		var nrm_perp := Vector3(-dir.z, 0.0, dir.x)
		# Independent asymmetric left/right road widths so stone edges never read as geometric ribbons
		var hw_l0 := base_hw + sin(float(i) * 0.37) * 0.24 + sin(float(i) * 0.89 + 1.1) * 0.13
		var hw_r0 := base_hw + sin(float(i) * 0.41 + 2.3) * 0.26 + sin(float(i) * 0.97 + 0.4) * 0.14
		var hw_l1 := base_hw + sin(float(i + 1) * 0.37) * 0.24 + sin(float(i + 1) * 0.89 + 1.1) * 0.13
		var hw_r1 := base_hw + sin(float(i + 1) * 0.41 + 2.3) * 0.26 + sin(float(i + 1) * 0.97 + 0.4) * 0.14
		var l0 := p0 - nrm_perp * hw_l0
		var r0 := p0 + nrm_perp * hw_r0
		var l1 := p1 - nrm_perp * hw_l1
		var r1 := p1 + nrm_perp * hw_r1
		var c0 := p0 + Vector3(0.0, 0.055, 0.0)
		var c1 := p1 + Vector3(0.0, 0.055, 0.0)
		var sh_l0 := p0 - nrm_perp * (hw_l0 + 0.34 + absf(sin(float(i) * 0.71)) * 0.18) + Vector3(0.0, -skirt_drop, 0.0)
		var sh_l1 := p1 - nrm_perp * (hw_l1 + 0.34 + absf(sin(float(i + 1) * 0.71)) * 0.18) + Vector3(0.0, -skirt_drop, 0.0)
		var sh_r0 := p0 + nrm_perp * (hw_r0 + 0.34 + absf(cos(float(i) * 0.67)) * 0.18) + Vector3(0.0, -skirt_drop, 0.0)
		var sh_r1 := p1 + nrm_perp * (hw_r1 + 0.34 + absf(cos(float(i + 1) * 0.67)) * 0.18) + Vector3(0.0, -skirt_drop, 0.0)
		var uv0 := float(i) * 0.32
		var uv1 := float(i + 1) * 0.32
		# Arched asymmetric carriageway (CW when viewed from +Y so top faces & normals face UP +Y)
		st.set_uv(Vector2(0.0, uv0)); st.add_vertex(l0)
		st.set_uv(Vector2(0.5, uv1)); st.add_vertex(c1)
		st.set_uv(Vector2(0.5, uv0)); st.add_vertex(c0)
		st.set_uv(Vector2(0.0, uv0)); st.add_vertex(l0)
		st.set_uv(Vector2(0.0, uv1)); st.add_vertex(l1)
		st.set_uv(Vector2(0.5, uv1)); st.add_vertex(c1)
		st.set_uv(Vector2(0.5, uv0)); st.add_vertex(c0)
		st.set_uv(Vector2(1.0, uv1)); st.add_vertex(r1)
		st.set_uv(Vector2(1.0, uv0)); st.add_vertex(r0)
		st.set_uv(Vector2(0.5, uv0)); st.add_vertex(c0)
		st.set_uv(Vector2(0.5, uv1)); st.add_vertex(c1)
		st.set_uv(Vector2(1.0, uv1)); st.add_vertex(r1)
		# Asymmetric stone shoulder skirts buried cleanly into surrounding sand
		st.set_uv(Vector2(0.0, uv0)); st.add_vertex(sh_l0)
		st.set_uv(Vector2(0.08, uv1)); st.add_vertex(l1)
		st.set_uv(Vector2(0.08, uv0)); st.add_vertex(l0)
		st.set_uv(Vector2(0.0, uv0)); st.add_vertex(sh_l0)
		st.set_uv(Vector2(0.0, uv1)); st.add_vertex(sh_l1)
		st.set_uv(Vector2(0.08, uv1)); st.add_vertex(l1)
		st.set_uv(Vector2(0.92, uv0)); st.add_vertex(r0)
		st.set_uv(Vector2(1.0, uv1)); st.add_vertex(sh_r1)
		st.set_uv(Vector2(1.0, uv0)); st.add_vertex(sh_r0)
		st.set_uv(Vector2(0.92, uv0)); st.add_vertex(r0)
		st.set_uv(Vector2(0.92, uv1)); st.add_vertex(r1)
		st.set_uv(Vector2(1.0, uv1)); st.add_vertex(sh_r1)

		# Irregular broken edge flagstones tucked sporadically along alternating road margins
		var h_edge := absf(sin(float(i) * 12.73 + 0.8))
		if h_edge > 0.72:
			var on_left := (sin(float(i) * 7.19) > 0.0)
			var offset_w := (hw_l0 - 0.06) if on_left else (hw_r0 - 0.06)
			var curb_pos := p0 + nrm_perp * (-offset_w if on_left else offset_w) + Vector3(0.0, -0.02, 0.0)
			var yaw_c := atan2(dir.x, dir.z) + sin(float(i) * 3.17) * 0.42
			var sc_c := Vector3(0.42 + 0.18 * absf(sin(float(i) * 2.1)), 0.09 + 0.04 * absf(cos(float(i))), 0.56 + 0.24 * absf(cos(float(i) * 1.4)))
			curb_xforms.append(Transform3D(Basis().rotated(Vector3.UP, yaw_c).scaled(sc_c), curb_pos))

	st.generate_normals()
	var road_mi := MeshInstance3D.new()
	road_mi.name = "EgyptLinearExpeditionRoad"
	road_mi.mesh = st.commit()
	var rmat := StandardMaterial3D.new()
	rmat.albedo_texture = Toon.tex("res://assets/textures/regional_env/egypt_limestone_blocks_albedo.png")
	rmat.normal_enabled = true
	rmat.normal_texture = Toon.tex("res://assets/textures/regional_env/egypt_limestone_blocks_normal.png")
	rmat.albedo_color = Color(0.66, 0.54, 0.38)
	rmat.uv1_scale = Vector3(1.6, 1.6, 1.6)
	rmat.roughness = 0.88
	var road_sh := load("res://shaders/egypt_stone_road.gdshader") as Shader if ResourceLoader.exists("res://shaders/egypt_stone_road.gdshader") else null
	var road_mat: Material = rmat
	if road_sh != null and ResourceLoader.exists("res://assets/textures/environments/egypt_stage1/egypt_flagstone_road_albedo.png"):
		var r_smat := ShaderMaterial.new()
		r_smat.shader = road_sh
		r_smat.set_shader_parameter("road_albedo", Toon.tex("res://assets/textures/environments/egypt_stage1/egypt_flagstone_road_albedo.png"))
		if ResourceLoader.exists("res://assets/textures/environments/egypt_stage1/egypt_flagstone_road_normal.png"):
			r_smat.set_shader_parameter("road_normal", Toon.tex("res://assets/textures/environments/egypt_stage1/egypt_flagstone_road_normal.png"))
		r_smat.set_shader_parameter("edge_sand_albedo", Toon.tex("res://assets/textures/environments/egypt_stage1/egypt_gravel_sand_albedo.png"))
		r_smat.set_shader_parameter("normal_depth", 1.20)
		road_mat = r_smat
	road_mi.material_override = road_mat
	road_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	era_root.add_child(road_mi)

	if not curb_xforms.is_empty():
		var curb_m := _build_egypt_rock_archetype(1)
		_spawn_lod_multimesh(era_root, "EgyptRoadCurbStones_MM", curb_m, curb_xforms, 0.0, 220.0)

	# Build 3D arched limestone bridges + progressive riverbank construction scaffolding
	var timber_mat := StandardMaterial3D.new()
	timber_mat.albedo_color = Color(0.32, 0.21, 0.12)
	timber_mat.roughness = 0.92
	var BridgeBuilder := preload("res://scripts/world/regional_river_bridge_builder.gd")
	for sp_idx in range(bridge_spans.size()):
		var sp := bridge_spans[sp_idx]
		var s0 := sp.x
		var s1 := sp.y
		if s1 - s0 < 2:
			continue
		var unlock_idx := sample_stage[clampi(s0, 0, sample_stage.size() - 1)] if not sample_stage.is_empty() else 1
		BridgeBuilder.build_bridge_group(era_root, "EgyptNileBridgeGroup_%d" % sp_idx, all_samples, s0, s1, unlock_idx, rmat, timber_mat)
	return polylines


static func _is_clear_of(x: float, z: float, pts: Array[Vector3], min_d: float) -> bool:
	for p in pts:
		if Vector2(x, z).distance_to(Vector2(p.x, p.z)) < min_d:
			return false
	return true


static func _spawn_egypt_kit(
	kit_name: String,
	pos: Vector3,
	rot_y: float,
	sc: Vector3,
	parent_n: Node3D,
	load_kit_cb: Callable,
	mat_provider_cb: Callable,
	spawned_set: Dictionary,
	tint: Color = Color(0.92, 0.78, 0.44)
) -> Node3D:
	var path := EGYPT_KIT_DIR + kit_name + ".glb"
	var inst: Node3D = load_kit_cb.call(path) as Node3D if load_kit_cb.is_valid() else null
	if inst == null:
		return null
	inst.position = pos
	inst.rotation.y = rot_y
	inst.scale = sc
	_apply_materials_recursive(inst, mat_provider_cb, tint)
	parent_n.add_child(inst)
	spawned_set[kit_name] = int(spawned_set.get(kit_name, 0)) + 1
	return inst


static func _apply_materials_recursive(node: Node, mat_provider_cb: Callable, tint: Color = Color(0.92, 0.78, 0.44)) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			for si in range(mi.mesh.get_surface_count()):
				var sm := mi.get_active_material(si)
				var sname := sm.resource_name if sm != null else String(mi.name)
				if sname.is_empty():
					sname = String(mi.name)
				if mat_provider_cb.is_valid():
					var m: Material = mat_provider_cb.call(sname, "antika", tint) as Material
					if m != null:
						mi.set_surface_override_material(si, m)
	for ch in node.get_children():
		_apply_materials_recursive(ch, mat_provider_cb, tint)


static func _place_egypt_settlements_and_monuments(
	static_env: Node3D,
	pts: Array[Vector3],
	rng: RandomNumberGenerator,
	load_kit_cb: Callable,
	mat_provider_cb: Callable,
) -> Dictionary:
	var spawned_set: Dictionary = {}

	# Curated placements guaranteeing ALL 13 architectural archetypes across distinct regions
	var curated := [
		# Southwest Border Fortress & Tomb Canyon
		{"kit": "egypt_fortress_tower", "pos": Vector2(-38.5, 18.0) * GEO_SCALE, "rot": 0.4, "sc": 1.35},
		{"kit": "egypt_tomb_complex", "pos": Vector2(-30.0, 19.5) * GEO_SCALE, "rot": -0.3, "sc": 1.25},
		{"kit": "egypt_monumental_gateway", "pos": Vector2(-23.5, 15.5) * GEO_SCALE, "rot": 0.55, "sc": 1.20},
		# Nile Agricultural Valley Villages, Granaries, Marketplaces, Admin Halls & Ports
		{"kit": "egypt_granary_complex", "pos": Vector2(-18.5, 1.5) * GEO_SCALE, "rot": 0.25, "sc": 1.25},
		{"kit": "egypt_residential_house", "pos": Vector2(-15.2, 9.2) * GEO_SCALE, "rot": -0.8, "sc": 1.20},
		{"kit": "egypt_residential_house", "pos": Vector2(-10.5, 13.8) * GEO_SCALE, "rot": 1.2, "sc": 1.15},
		{"kit": "egypt_marketplace", "pos": Vector2(-5.5, 10.5) * GEO_SCALE, "rot": 0.4, "sc": 1.25},
		{"kit": "egypt_admin_palace", "pos": Vector2(2.6, -2.6) * GEO_SCALE, "rot": -0.35, "sc": 1.25},
		{"kit": "egypt_river_port", "pos": Vector2(-0.5, 16.5) * GEO_SCALE, "rot": 1.35, "sc": 1.22},
		{"kit": "egypt_temple_complex", "pos": Vector2(0.5, 9.8) * GEO_SCALE, "rot": 0.15, "sc": 1.25},
		{"kit": "egypt_obelisk_precinct", "pos": Vector2(-1.8, 3.8) * GEO_SCALE, "rot": 0.0, "sc": 1.28},
		# Oasis Settlements at depressed oases
		{"kit": "egypt_oasis_settlement", "pos": Vector2(-24.0, -10.5) * GEO_SCALE, "rot": 0.7, "sc": 1.28},
		{"kit": "egypt_oasis_settlement", "pos": Vector2(14.5, 12.6) * GEO_SCALE, "rot": -0.5, "sc": 1.25},
		{"kit": "egypt_residential_house", "pos": Vector2(-28.0, -14.2) * GEO_SCALE, "rot": 1.9, "sc": 1.12},
		# Delta Coast & Eastern Settlements
		{"kit": "egypt_river_port", "pos": Vector2(1.2, -16.8) * GEO_SCALE, "rot": 0.2, "sc": 1.30},
		{"kit": "egypt_granary_complex", "pos": Vector2(15.5, -14.5) * GEO_SCALE, "rot": -0.6, "sc": 1.22},
		{"kit": "egypt_marketplace", "pos": Vector2(12.2, 2.2) * GEO_SCALE, "rot": 0.85, "sc": 1.22},
		{"kit": "egypt_fortress_tower", "pos": Vector2(34.0, 14.5) * GEO_SCALE, "rot": -0.9, "sc": 1.30},
		# Proportional Nile-Valley & Desert-Edge Mudbrick Hamlets (replacing awkward dune expanses)
		{"kit": "egypt_residential_house", "pos": Vector2(-19.5, 4.5) * GEO_SCALE, "rot": 0.35, "sc": 0.88},
		{"kit": "egypt_residential_house", "pos": Vector2(-21.8, 6.2) * GEO_SCALE, "rot": -1.10, "sc": 0.82},
		{"kit": "egypt_granary_complex", "pos": Vector2(-17.4, 6.8) * GEO_SCALE, "rot": 0.90, "sc": 0.86},
		{"kit": "egypt_residential_house", "pos": Vector2(-12.2, -4.8) * GEO_SCALE, "rot": 0.55, "sc": 0.85},
		{"kit": "egypt_residential_house", "pos": Vector2(-14.6, -6.5) * GEO_SCALE, "rot": -0.40, "sc": 0.80},
		{"kit": "egypt_marketplace", "pos": Vector2(-11.0, -7.2) * GEO_SCALE, "rot": 1.45, "sc": 0.90},
		{"kit": "egypt_residential_house", "pos": Vector2(5.8, 6.4) * GEO_SCALE, "rot": -0.25, "sc": 0.88},
		{"kit": "egypt_residential_house", "pos": Vector2(8.2, 8.0) * GEO_SCALE, "rot": 1.30, "sc": 0.84},
		{"kit": "egypt_granary_complex", "pos": Vector2(6.5, 10.2) * GEO_SCALE, "rot": 0.15, "sc": 0.86},
		{"kit": "egypt_residential_house", "pos": Vector2(17.5, -5.8) * GEO_SCALE, "rot": -0.75, "sc": 0.88},
		{"kit": "egypt_residential_house", "pos": Vector2(19.8, -3.6) * GEO_SCALE, "rot": 0.60, "sc": 0.82},
		{"kit": "egypt_oasis_settlement", "pos": Vector2(-21.5, -13.0) * GEO_SCALE, "rot": 0.45, "sc": 0.94},
		# ONE Colossal Hero Great Pyramid overlooking the start approach on western desert plateau
		{"kit": "egypt_pyramid_complex", "pos": Vector2(-26.5, -2.5) * GEO_SCALE, "rot": 0.12, "sc": 3.35},
		# Eastern Necropolis & Sacred Tombs (1 low mastaba step-pyramid to preserve all 13 archetypes cleanly)
		{"kit": "egypt_step_pyramid", "pos": Vector2(33.5, 9.5) * GEO_SCALE, "rot": 0.18, "sc": 0.92},
		{"kit": "egypt_tomb_complex", "pos": Vector2(28.5, 4.2) * GEO_SCALE, "rot": -0.4, "sc": 1.28},
		{"kit": "egypt_obelisk_precinct", "pos": Vector2(27.2, -12.8) * GEO_SCALE, "rot": 0.3, "sc": 1.35},
		{"kit": "egypt_monumental_gateway", "pos": Vector2(28.0, -5.2) * GEO_SCALE, "rot": -0.45, "sc": 1.25},
		{"kit": "egypt_temple_complex", "pos": Vector2(39.0, -3.5) * GEO_SCALE, "rot": -1.2, "sc": 1.28},
	]

	var tint_variants: Array[Color] = [
		Color(0.92, 0.78, 0.44),
		Color(0.97, 0.84, 0.51),
		Color(0.84, 0.69, 0.39),
		Color(0.89, 0.73, 0.46),
	]
	for item_idx in range(curated.size()):
		var item: Dictionary = curated[item_idx]
		var p2: Vector2 = item["pos"]
		if not _is_clear_of(p2.x, p2.y, pts, 2.8):
			var nudged := p2 + Vector2(0.0, 3.8)
			if _is_clear_of(nudged.x, nudged.y, pts, 2.8):
				p2 = nudged
			else:
				nudged = p2 + Vector2(0.0, -3.8)
				if _is_clear_of(nudged.x, nudged.y, pts, 2.8):
					p2 = nudged
				else:
					continue
		var hy := sample_height(p2.x, p2.y, pts)
		if hy < 0.05:
			continue
		var sc_v := float(item["sc"])
		var sc_vec := Vector3(
			sc_v * rng.randf_range(0.92, 1.10),
			sc_v * rng.randf_range(0.90, 1.12),
			sc_v * rng.randf_range(0.92, 1.10)
		)
		var tint_c: Color = tint_variants[item_idx % tint_variants.size()]
		_spawn_egypt_kit(
			String(item["kit"]),
			Vector3(p2.x, hy - 0.04, p2.y),
			float(item["rot"]),
			sc_vec,
			static_env,
			load_kit_cb,
			mat_provider_cb,
			spawned_set,
			tint_c
		)

	# Diverse organic Nile & oasis settlements, markets, forts, tombs & gateways
	var secondary_kits := [
		"egypt_residential_house",
		"egypt_granary_complex",
		"egypt_marketplace",
		"egypt_oasis_settlement",
		"egypt_fortress_tower",
		"egypt_tomb_complex",
		"egypt_monumental_gateway",
	]
	for s_idx in range(28):
		var sx := rng.randf_range(-105.0, 102.0)
		var sz := rng.randf_range(-58.0, 58.0)
		if not _is_clear_of(sx, sz, pts, 6.5):
			continue
		var hy := sample_height(sx, sz, pts)
		var rdist := absf(sx - nile_center_x(sz))
		if hy < 0.14 or hy > 2.6 or rdist < nile_half_width(sz) + 2.2 or rdist > 22.0:
			continue
		var kit_k: String = secondary_kits[s_idx % secondary_kits.size()]
		var base_sc := rng.randf_range(0.76, 1.02)
		var sc_vec := Vector3(
			base_sc * rng.randf_range(0.90, 1.12),
			base_sc * rng.randf_range(0.88, 1.14),
			base_sc * rng.randf_range(0.90, 1.12)
		)
		var tint_c: Color = tint_variants[s_idx % tint_variants.size()]
		_spawn_egypt_kit(kit_k, Vector3(sx, hy - 0.04, sz), rng.randf() * TAU, sc_vec, static_env, load_kit_cb, mat_provider_cb, spawned_set, tint_c)

	return spawned_set


static func _extract_merged_mesh(glb_path: String, kind: String = "") -> ArrayMesh:
	if not ResourceLoader.exists(glb_path):
		return null
	var packed := ResourceLoader.load(glb_path) as PackedScene
	if packed == null:
		return null
	var inst := packed.instantiate()
	var out := ArrayMesh.new()
	var stack: Array[Dictionary] = [{"node": inst, "xf": Transform3D.IDENTITY}]
	while not stack.is_empty():
		var item: Dictionary = stack.pop_back()
		var n: Node = item["node"]
		var xf: Transform3D = item["xf"]
		if n is Node3D and n != inst:
			xf = xf * (n as Node3D).transform
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			if mi.mesh != null:
				for si in range(mi.mesh.get_surface_count()):
					var arrs := mi.mesh.surface_get_arrays(si)
					if arrs.is_empty() or not (arrs[Mesh.ARRAY_VERTEX] is PackedVector3Array):
						continue
					var verts: PackedVector3Array = arrs[Mesh.ARRAY_VERTEX]
					if verts.is_empty():
						continue
					var xverts := PackedVector3Array()
					xverts.resize(verts.size())
					var min_y := 999.0
					var max_y := -999.0
					for vi in range(verts.size()):
						var v := xf * verts[vi]
						xverts[vi] = v
						min_y = minf(min_y, v.y)
						max_y = maxf(max_y, v.y)
					arrs[Mesh.ARRAY_VERTEX] = xverts
					if arrs.size() > Mesh.ARRAY_NORMAL and arrs[Mesh.ARRAY_NORMAL] is PackedVector3Array:
						var norms: PackedVector3Array = arrs[Mesh.ARRAY_NORMAL]
						if norms.size() == verts.size():
							var xnorms := PackedVector3Array()
							xnorms.resize(norms.size())
							var nb := xf.basis.inverse().transposed()
							for ni in range(norms.size()):
								xnorms[ni] = (nb * norms[ni]).normalized()
							arrs[Mesh.ARRAY_NORMAL] = xnorms
					var surf_idx := out.get_surface_count()
					out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrs)
					var src_mat: Material = mi.get_surface_override_material(si)
					if src_mat == null:
						src_mat = mi.mesh.surface_get_material(si)
					var mat_name := src_mat.resource_name if src_mat != null else ""
					var lname := (mi.name + "_" + mat_name).to_lower()
					if kind == "palm":
						var is_crown := ("frond" in lname or "leaf" in lname or "leaves" in lname or "crown" in lname or "canopy" in lname or "green" in lname or min_y > 1.05 or (max_y - min_y < 1.3 and max_y > 1.35))
						if is_crown:
							var wind_sh := load(FOLIAGE_WIND_SHADER_PATH) as Shader if ResourceLoader.exists(FOLIAGE_WIND_SHADER_PATH) else null
							if wind_sh != null:
								var wmat := ShaderMaterial.new()
								wmat.shader = wind_sh
								wmat.set_shader_parameter("albedo_tint", Color(0.76, 0.88, 0.64, 1.0))
								wmat.set_shader_parameter("wind_strength", 0.038)
								wmat.set_shader_parameter("wind_speed", 0.68)
								wmat.set_shader_parameter("anchor_y", 1.25)
								if ResourceLoader.exists(TEX_DIR + "egypt_palm_frond_albedo.png"):
									wmat.set_shader_parameter("use_tex", 1.0)
									wmat.set_shader_parameter("albedo_tex", Toon.tex(TEX_DIR + "egypt_palm_frond_albedo.png"))
								out.surface_set_material(surf_idx, wmat)
							else:
								var pmat := StandardMaterial3D.new()
								pmat.roughness = 0.86
								pmat.cull_mode = BaseMaterial3D.CULL_DISABLED
								pmat.albedo_color = Color(0.26, 0.48, 0.18)
								out.surface_set_material(surf_idx, pmat)
						else:
							var tmat := StandardMaterial3D.new()
							tmat.roughness = 0.90
							tmat.albedo_color = Color(0.42, 0.30, 0.18)
							out.surface_set_material(surf_idx, tmat)
					elif kind == "acacia":
						var wind_sh_a := load(FOLIAGE_WIND_SHADER_PATH) as Shader if ResourceLoader.exists(FOLIAGE_WIND_SHADER_PATH) else null
						if wind_sh_a != null and min_y > 0.35:
							var am_sh := ShaderMaterial.new()
							am_sh.shader = wind_sh_a
							am_sh.set_shader_parameter("albedo_tint", Color(0.30, 0.41, 0.18, 1.0))
							am_sh.set_shader_parameter("wind_strength", 0.020)
							am_sh.set_shader_parameter("wind_speed", 0.58)
							am_sh.set_shader_parameter("anchor_y", 0.52)
							am_sh.set_shader_parameter("roughness_val", 0.92)
							out.surface_set_material(surf_idx, am_sh)
						else:
							var amat := StandardMaterial3D.new()
							amat.albedo_color = Color(0.36, 0.27, 0.17) if min_y <= 0.35 else Color(0.30, 0.41, 0.18)
							amat.roughness = 0.92
							amat.cull_mode = BaseMaterial3D.CULL_DISABLED
							out.surface_set_material(surf_idx, amat)
					elif src_mat != null:
						out.surface_set_material(surf_idx, src_mat)
		for ch in n.get_children():
			stack.append({"node": ch, "xf": xf})
	inst.free()
	if out.get_surface_count() == 0:
		return null
	# Safety fallback if palm GLB only exposed a single trunk surface without fronds
	if kind == "palm" and out.get_surface_count() == 1:
		var crown_st := SurfaceTool.new()
		crown_st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var top_y := out.get_aabb().end.y
		for fi in range(9):
			var ang := float(fi) * TAU / 9.0
			var dir := Vector3(cos(ang), 0.0, sin(ang))
			var side := Vector3(-dir.z, 0.0, dir.x) * 0.24
			var p0 := Vector3(0.0, top_y - 0.05, 0.0)
			var p1 := dir * 0.65 + Vector3(0.0, top_y + 0.34, 0.0)
			var p2 := dir * 1.35 + Vector3(0.0, top_y - 0.16, 0.0)
			crown_st.add_vertex(p0 - side * 0.5); crown_st.add_vertex(p0 + side * 0.5); crown_st.add_vertex(p1 + side)
			crown_st.add_vertex(p0 - side * 0.5); crown_st.add_vertex(p1 + side); crown_st.add_vertex(p1 - side)
			crown_st.add_vertex(p1 - side); crown_st.add_vertex(p1 + side); crown_st.add_vertex(p2)
		crown_st.generate_normals()
		var cm := crown_st.commit()
		if cm != null and cm.get_surface_count() > 0:
			var fmat := StandardMaterial3D.new()
			fmat.albedo_color = Color(0.25, 0.47, 0.18)
			fmat.roughness = 0.84
			fmat.cull_mode = BaseMaterial3D.CULL_DISABLED
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, cm.surface_get_arrays(0))
			out.surface_set_material(out.get_surface_count() - 1, fmat)
	return out


static func _spawn_lod_multimesh(
	parent_n: Node3D,
	node_name: String,
	mesh: Mesh,
	xforms: Array[Transform3D],
	vis_begin: float,
	vis_end: float,
	tint: Color = Color.WHITE
) -> MultiMeshInstance3D:
	if mesh == null or xforms.is_empty():
		return null
	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i in range(xforms.size()):
		mm.set_instance_transform(i, xforms[i])
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if vis_end > 0.0:
		mmi.visibility_range_begin = vis_begin
		mmi.visibility_range_end = vis_end
		mmi.visibility_range_begin_margin = 4.0
		mmi.visibility_range_end_margin = 4.0
	if tint != Color.WHITE:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = tint
		mat.roughness = 0.88
		mmi.material_override = mat
	parent_n.add_child(mmi)
	return mmi


static func _populate_lod_foliage_and_boulders(era_root: Node3D, pts: Array[Vector3], rng: RandomNumberGenerator) -> Dictionary:
	var palm_xforms: Array = [[], [], [], [], []]
	for _pv in range(5):
		var typed_arr: Array[Transform3D] = []
		palm_xforms[_pv] = typed_arr
	var reed_xforms: Array[Transform3D] = []
	var boulder_xforms: Array[Transform3D] = []

	# Palms around Nile riverbanks, Delta & 3 Oases (5 distinct tree archetypes)
	for _i in range(660):
		var px := rng.randf_range(-118.0, 118.0)
		var pz := rng.randf_range(-72.0, 72.0)
		if not _is_clear_of(px, pz, pts, 4.4):
			continue
		var hy := sample_height(px, pz, pts)
		if hy < 0.08 or hy > 1.9:
			continue
		var rdist := absf(px - nile_center_x(pz))
		if pz < -3.0 * GEO_SCALE:
			rdist = minf(rdist, absf(px - nile_delta_east_x(pz)))
		var near_nile := (rdist > nile_half_width(pz) + 0.8 and rdist < nile_half_width(pz) + 12.5)
		var near_oasis := false
		for oas in OASIS_SITES:
			var od := Vector2(px, pz).distance_to(oas["pos"] as Vector2)
			var orad := float(oas["radius"])
			if od > orad * 0.85 and od < orad + 6.5:
				near_oasis = true
				break
		if not (near_nile or near_oasis):
			continue
		var sc := rng.randf_range(0.60, 1.12)
		var lean_r := rng.randf_range(-0.10, 0.10)
		var lean_f := rng.randf_range(-0.10, 0.10)
		var xf := Transform3D(Basis().rotated(Vector3.UP, rng.randf() * TAU).rotated(Vector3.RIGHT, lean_r).rotated(Vector3.FORWARD, lean_f).scaled(Vector3(sc, sc * rng.randf_range(0.90, 1.22), sc)), Vector3(px, hy - 0.06, pz))
		var v_idx := _i % 5
		(palm_xforms[v_idx] as Array[Transform3D]).append(xf)

	# Lush dense layered Oasis palm groves (38 varied trees across 5 archetypes + 90 reed/flower tufts)
	for oas in OASIS_SITES:
		var op: Vector2 = oas["pos"]
		var orad := float(oas["radius"])
		for pi in range(38):
			var ang := float(pi) * TAU / 19.0 + rng.randf_range(-0.22, 0.22)
			var ring_off := 0.78 + float(pi % 3) * 1.45 + rng.randf_range(0.0, 0.85)
			var rr := orad * 0.78 + ring_off
			var px := op.x + cos(ang) * rr
			var pz := op.y + sin(ang) * rr
			if not _is_clear_of(px, pz, pts, 3.2):
				continue
			var hy := sample_height(px, pz, pts)
			var sc := rng.randf_range(0.56, 1.28)
			var lean_x := rng.randf_range(-0.16, 0.16)
			var lean_z := rng.randf_range(-0.16, 0.16)
			var b_p := Basis().rotated(Vector3.UP, rng.randf() * TAU).rotated(Vector3.RIGHT, lean_x).rotated(Vector3.FORWARD, lean_z).scaled(Vector3(sc, sc * rng.randf_range(0.90, 1.20), sc))
			var xf := Transform3D(b_p, Vector3(px, hy - 0.08, pz))
			var v_idx := (pi * 3 + int(absf(op.x))) % 5
			(palm_xforms[v_idx] as Array[Transform3D]).append(xf)
		for _ori in range(90):
			var ang_r := rng.randf() * TAU
			var r_r := orad * 0.72 + rng.randf_range(0.0, 3.4)
			var rx := op.x + cos(ang_r) * r_r
			var rz := op.y + sin(ang_r) * r_r
			if not _is_clear_of(rx, rz, pts, 2.4):
				continue
			var hy := sample_height(rx, rz, pts)
			if hy < -0.22 or hy > 0.72:
				continue
			var sc_r := rng.randf_range(0.62, 1.15)
			reed_xforms.append(Transform3D(Basis().rotated(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc_r, sc_r * rng.randf_range(0.85, 1.25), sc_r)), Vector3(rx, hy - 0.05, rz)))

	# Shoreline Papyrus, Riverside Shrubs & Oasis Wildflower Clusters
	var bush_xforms: Array[Transform3D] = []
	for _ri in range(1180):
		var rx := rng.randf_range(-118.0, 118.0)
		var rz := rng.randf_range(-74.0, 74.0)
		var rdist_r := absf(rx - nile_center_x(rz))
		if rz < -3.0 * GEO_SCALE:
			rdist_r = minf(rdist_r, absf(rx - nile_delta_east_x(rz)))
		var hw_r := nile_half_width(rz)
		var hy := sample_height(rx, rz, pts)
		if hy < -0.18 or hy > 0.78:
			continue
		if not _is_clear_of(rx, rz, pts, 3.0):
			continue
		var near_bank := (rdist_r > hw_r * 0.85 and rdist_r < hw_r + 14.0)
		if not near_bank and hy > 0.38:
			continue
		var sc := rng.randf_range(0.58, 1.08)
		reed_xforms.append(Transform3D(Basis().rotated(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc, sc * rng.randf_range(0.85, 1.22), sc)), Vector3(rx, hy - 0.04, rz)))
		if near_bank and hy >= 0.02 and (_ri % 3 != 0) and bush_xforms.size() < 460:
			var bsc := rng.randf_range(0.75, 1.48)
			bush_xforms.append(Transform3D(Basis().rotated(Vector3.UP, rng.randf() * TAU).scaled(Vector3(bsc * 1.12, bsc * rng.randf_range(0.78, 1.05), bsc)), Vector3(rx + rng.randf_range(-0.9, 0.9), hy - 0.06, rz + rng.randf_range(-0.9, 0.9))))

	for oas in OASIS_SITES:
		var op_b: Vector2 = oas["pos"]
		var orad_b := float(oas["radius"])
		for _obi in range(28):
			var ba := rng.randf() * TAU
			var br := orad_b * 0.78 + rng.randf_range(0.4, 4.2)
			var bx_o := op_b.x + cos(ba) * br
			var bz_o := op_b.y + sin(ba) * br
			if not _is_clear_of(bx_o, bz_o, pts, 2.8):
				continue
			var hy_o := sample_height(bx_o, bz_o, pts)
			if hy_o >= -0.04 and hy_o < 1.05:
				var bsc_o := rng.randf_range(0.78, 1.42)
				bush_xforms.append(Transform3D(Basis().rotated(Vector3.UP, rng.randf() * TAU).scaled(Vector3(bsc_o, bsc_o * 0.90, bsc_o)), Vector3(bx_o, hy_o - 0.05, bz_o)))

	# Strange little acacia trees removed per visual review (acacia_xforms stays empty)

	# Four Distinct Sculpted Egyptian Sandstone & Limestone Rock Archetypes (replacing uniform spheres)
	var rock_mesa_xf: Array[Transform3D] = []
	var rock_strata_xf: Array[Transform3D] = []
	var rock_mono_xf: Array[Transform3D] = []
	var rock_river_xf: Array[Transform3D] = []
	for _bi in range(340):
		var bx := rng.randf_range(-124.0, 124.0)
		var bz := rng.randf_range(-75.0, 75.0)
		if not _is_clear_of(bx, bz, pts, 3.8):
			continue
		if pts.size() >= 2:
			var p2_b := Vector2(bx, bz)
			var min_rd := 999.0
			for li in range(pts.size() - 1):
				var a := Vector2(pts[li].x, pts[li].z)
				var b := Vector2(pts[li + 1].x, pts[li + 1].z)
				var ab := b - a
				var t_p := clampf((p2_b - a).dot(ab) / maxf(0.001, ab.length_squared()), 0.0, 1.0)
				min_rd = minf(min_rd, p2_b.distance_to(a + ab * t_p))
			if min_rd < 3.6:
				continue
		var hy := sample_height(bx, bz, pts)
		if hy < 0.20:
			continue
		var rdist_b := absf(bx - nile_center_x(bz))
		var sc := Vector3(rng.randf_range(0.70, 1.55), rng.randf_range(0.65, 1.35), rng.randf_range(0.70, 1.55))
		var xf := Transform3D(Basis().rotated(Vector3.UP, rng.randf() * TAU).scaled(sc), Vector3(bx, hy - 0.04, bz))
		if rdist_b < nile_half_width(bz) + 9.5:
			rock_river_xf.append(xf)
		elif bx > 38.0 or hy > 2.35:
			rock_mesa_xf.append(xf)
		elif _wadi_dist(bx, bz) < 12.0 or bx > 8.0:
			rock_strata_xf.append(xf)
		else:
			rock_mono_xf.append(xf)

	var reeds_m := _build_papyrus_and_flowers_mesh()
	var total_palms := 0
	for v_i in range(5):
		var pxfs: Array[Transform3D] = palm_xforms[v_i] as Array[Transform3D]
		total_palms += pxfs.size()
		var pm := _build_detailed_date_palm_mesh(v_i)
		_spawn_lod_multimesh(era_root, "EgyptPalmsV%d_LOD0" % v_i, pm, pxfs, 0.0, 125.0)
		_spawn_lod_multimesh(era_root, "EgyptPalmsV%d_LOD1" % v_i, pm, pxfs, 115.0, 360.0)
	_spawn_lod_multimesh(era_root, "EgyptReeds_MM", reeds_m, reed_xforms, 0.0, 180.0)
	_spawn_lod_multimesh(era_root, "EgyptRiverBushes_MM", _build_riverside_bush_mesh(), bush_xforms, 0.0, 220.0)

	_spawn_lod_multimesh(era_root, "EgyptRocks_Mesa_MM", _build_egypt_rock_archetype(0), rock_mesa_xf, 0.0, 260.0)
	_spawn_lod_multimesh(era_root, "EgyptRocks_Strata_MM", _build_egypt_rock_archetype(1), rock_strata_xf, 0.0, 260.0)
	_spawn_lod_multimesh(era_root, "EgyptRocks_Monolith_MM", _build_egypt_rock_archetype(2), rock_mono_xf, 0.0, 260.0)
	_spawn_lod_multimesh(era_root, "EgyptRocks_River_MM", _build_egypt_rock_archetype(3), rock_river_xf, 0.0, 260.0)

	return {
		"palms": total_palms,
		"reeds": reed_xforms.size(),
		"bushes": bush_xforms.size(),
		"acacia": 0,
		"boulders": rock_mesa_xf.size() + rock_strata_xf.size() + rock_mono_xf.size() + rock_river_xf.size(),
	}


static func _add_faceted_rock_block(st: SurfaceTool, center: Vector3, half_ext: Vector3, yaw: float, tilt: float, top_taper: float, col: Color) -> void:
	# 8-sided tapered rock prism with flat top & natural strata facets (clean silhouette at gameplay camera distance)
	var sides := 7
	var b_rot := Basis().rotated(Vector3.UP, yaw).rotated(Vector3.RIGHT, tilt)
	var bot_pts: Array[Vector3] = []
	var top_pts: Array[Vector3] = []
	for k in range(sides):
		var a := float(k) * TAU / float(sides)
		var jitter := 0.84 + 0.30 * absf(sin(float(k) * 2.37 + yaw * 1.9))
		var rx := cos(a) * half_ext.x * jitter
		var rz := sin(a) * half_ext.z * jitter
		bot_pts.append(center + b_rot * Vector3(rx, -half_ext.y, rz))
		top_pts.append(center + b_rot * Vector3(rx * top_taper, half_ext.y, rz * top_taper))
	var top_c := center + b_rot * Vector3(0.0, half_ext.y * 1.06, 0.0)
	var uv_s := maxf(half_ext.x, half_ext.z)
	for k in range(sides):
		var k1 := (k + 1) % sides
		var b0 := bot_pts[k]; var b1 := bot_pts[k1]
		var t0 := top_pts[k]; var t1 := top_pts[k1]
		st.set_color(col * 0.86); st.set_uv(Vector2(float(k) / sides, 0.0)); st.add_vertex(b0)
		st.set_color(col * 0.86); st.set_uv(Vector2(float(k + 1) / sides, 0.0)); st.add_vertex(b1)
		st.set_color(col * 1.04); st.set_uv(Vector2(float(k + 1) / sides, 1.0)); st.add_vertex(t1)
		st.set_color(col * 0.86); st.set_uv(Vector2(float(k) / sides, 0.0)); st.add_vertex(b0)
		st.set_color(col * 1.04); st.set_uv(Vector2(float(k + 1) / sides, 1.0)); st.add_vertex(t1)
		st.set_color(col * 1.04); st.set_uv(Vector2(float(k) / sides, 1.0)); st.add_vertex(t0)
		st.set_color(col * 1.12); st.set_uv(Vector2(0.5 + cos(float(k)) * 0.4, 0.5 + sin(float(k)) * 0.4)); st.add_vertex(t0)
		st.set_color(col * 1.12); st.set_uv(Vector2(0.5 + cos(float(k1)) * 0.4, 0.5 + sin(float(k1)) * 0.4)); st.add_vertex(t1)
		st.set_color(col * 1.18); st.set_uv(Vector2(0.5, 0.5)); st.add_vertex(top_c)
	var _unused := uv_s


static func _build_egypt_rock_archetype(archetype: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base_sandstone := Color(0.92, 0.78, 0.58)
	var warm_ochre := Color(0.86, 0.66, 0.44)
	var pale_limestone := Color(0.96, 0.88, 0.70)
	var river_stone := Color(0.76, 0.64, 0.48)

	match archetype:
		0:
			# Stepped flat-topped limestone mesa outcrop
			_add_faceted_rock_block(st, Vector3(0.0, 0.22, 0.0), Vector3(0.92, 0.26, 0.74), 0.2, 0.02, 0.88, pale_limestone)
			_add_faceted_rock_block(st, Vector3(-0.08, 0.58, 0.04), Vector3(0.66, 0.22, 0.54), 0.5, -0.02, 0.84, pale_limestone * 1.04)
			_add_faceted_rock_block(st, Vector3(0.14, 0.86, -0.04), Vector3(0.38, 0.16, 0.34), 1.1, 0.03, 0.82, base_sandstone)
		1:
			# Wind-carved stratified sandstone cluster
			_add_faceted_rock_block(st, Vector3(0.0, 0.28, 0.0), Vector3(0.84, 0.34, 0.60), 0.4, 0.06, 0.78, warm_ochre)
			_add_faceted_rock_block(st, Vector3(0.42, 0.18, 0.22), Vector3(0.48, 0.22, 0.42), 1.6, -0.08, 0.72, base_sandstone)
			_add_faceted_rock_block(st, Vector3(-0.36, 0.44, -0.14), Vector3(0.50, 0.24, 0.40), 2.3, 0.05, 0.76, warm_ochre * 1.06)
		2:
			# Half-buried weathered desert monoliths (angled sandstone spires)
			_add_faceted_rock_block(st, Vector3(0.0, 0.44, 0.0), Vector3(0.36, 0.56, 0.32), 0.7, 0.16, 0.48, warm_ochre)
			_add_faceted_rock_block(st, Vector3(-0.38, 0.24, 0.24), Vector3(0.24, 0.32, 0.22), 2.1, -0.22, 0.52, base_sandstone)
			_add_faceted_rock_block(st, Vector3(0.34, 0.18, -0.26), Vector3(0.22, 0.24, 0.24), 1.2, 0.18, 0.55, base_sandstone * 0.94)
		_:
			# Smooth river-worn ochre bank stones
			_add_faceted_rock_block(st, Vector3(0.0, 0.18, 0.0), Vector3(0.56, 0.22, 0.46), 0.3, 0.04, 0.68, river_stone)
			_add_faceted_rock_block(st, Vector3(0.44, 0.12, 0.18), Vector3(0.34, 0.16, 0.30), 1.7, -0.05, 0.64, river_stone * 1.08)
			_add_faceted_rock_block(st, Vector3(-0.38, 0.14, -0.22), Vector3(0.38, 0.17, 0.32), 2.6, 0.03, 0.66, base_sandstone * 0.92)

	st.generate_normals()
	var mesh := st.commit()
	if mesh != null and mesh.get_surface_count() > 0:
		var rmat := StandardMaterial3D.new()
		rmat.vertex_color_use_as_albedo = true
		rmat.albedo_texture = Toon.tex(TEX_DIR + "egypt_sandstone_scree_albedo.png")
		rmat.normal_enabled = true
		rmat.normal_texture = Toon.tex(TEX_DIR + "egypt_sandstone_scree_normal.png")
		rmat.normal_scale = 0.42
		rmat.roughness = 0.96
		rmat.metallic_specular = 0.06
		rmat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		rmat.uv1_scale = Vector3(1.6, 1.6, 1.6)
		mesh.surface_set_material(0, rmat)
	return mesh


static func _build_distant_desert_mountains(era_root: Node3D, pts: Array[Vector3], rng: RandomNumberGenerator) -> void:
	var build_ridge := func(kind: int) -> ArrayMesh:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var base_col := Color(0.52, 0.36, 0.23) if kind == 0 else Color(0.58, 0.42, 0.28)
		var crest_col := Color(0.68, 0.53, 0.37)
		if kind == 0:
			# Craggy layered desert sandstone mountain ridge massif
			_add_faceted_rock_block(st, Vector3(0.0, 2.4, 0.0), Vector3(11.5, 6.2, 7.0), 0.15, 0.02, 0.38, base_col)
			_add_faceted_rock_block(st, Vector3(-6.6, 1.8, 1.2), Vector3(7.4, 4.4, 5.8), 0.85, -0.04, 0.46, crest_col * 0.90)
			_add_faceted_rock_block(st, Vector3(7.0, 2.2, -1.0), Vector3(7.8, 4.8, 6.0), -0.45, 0.05, 0.40, crest_col)
		else:
			# Broad flat-topped stepped Saharan plateau mesa
			_add_faceted_rock_block(st, Vector3(0.0, 2.0, 0.0), Vector3(12.6, 4.6, 7.4), 0.3, 0.0, 0.72, base_col)
			_add_faceted_rock_block(st, Vector3(1.2, 4.6, -0.4), Vector3(8.0, 3.2, 5.0), 0.6, 0.0, 0.68, crest_col)
		st.generate_normals()
		var m := st.commit()
		if m != null and m.get_surface_count() > 0:
			var rmat := StandardMaterial3D.new()
			rmat.vertex_color_use_as_albedo = true
			rmat.albedo_texture = Toon.tex(TEX_DIR + "egypt_sandstone_scree_albedo.png")
			rmat.normal_enabled = true
			rmat.normal_texture = Toon.tex(TEX_DIR + "egypt_sandstone_scree_normal.png")
			rmat.normal_scale = 0.40
			rmat.roughness = 0.96
			rmat.metallic_specular = 0.06
			rmat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			rmat.uv1_scale = Vector3(2.2, 2.2, 2.2)
			m.surface_set_material(0, rmat)
		return m

	var ridge_xfs: Array[Transform3D] = []
	var mesa_xfs: Array[Transform3D] = []
	# Monumental 2-row layered 360-degree sandstone horizon mountain wall (2.5x-4x taller & wider)
	# Seals North, South, East, West and the Nile Delta outlet with a canyon/cliff massif so
	# even at max unzoom (0.14) or low oblique camera angle, zero flat board edge or void is visible.
	var wall_slots: Array[Dictionary] = []
	var delta_cx := nile_center_x(-110.0)

	# --- Row 1 (Inner escarpment / foothill cliffs) & Row 2 (Outer towering mountain massif) ---
	# North horizon range + Nile Delta canyon/cliff seal
	for ni in range(32):
		var nx_w := lerpf(-218.0, 218.0, float(ni) / 31.0) + rng.randf_range(-3.0, 3.0)
		var near_delta := absf(nx_w - delta_cx) < 42.0
		var nz_inner := rng.randf_range(-132.0, -112.0) if near_delta else rng.randf_range(-118.0, -98.0)
		wall_slots.append({"x": nx_w, "z": nz_inner, "kind": ni % 2, "yaw": rng.randf_range(-0.35, 0.35), "row": 0})
		var nz_outer := rng.randf_range(-162.0, -138.0)
		wall_slots.append({"x": nx_w + rng.randf_range(-4.0, 4.0), "z": nz_outer, "kind": (ni + 1) % 2, "yaw": rng.randf_range(-0.42, 0.42), "row": 1})
	# Extra flanking canyon cliffs framing the Nile Delta outlet into a dramatic gorge
	for ci in range(6):
		var side_s := -1.0 if ci < 3 else 1.0
		var k_off := float(ci % 3)
		var cx_w := delta_cx + side_s * (18.0 + k_off * 14.0) + rng.randf_range(-2.5, 2.5)
		var cz_w := -130.0 - k_off * 11.0 + rng.randf_range(-3.0, 3.0)
		wall_slots.append({"x": cx_w, "z": cz_w, "kind": 0, "yaw": side_s * 0.45 + rng.randf_range(-0.2, 0.2), "row": 1})

	# South horizon range (behind Abu Simbel / southern cliffs)
	for si in range(30):
		var sx_w := lerpf(-218.0, 218.0, float(si) / 29.0) + rng.randf_range(-3.0, 3.0)
		var sz_inner := rng.randf_range(98.0, 122.0)
		wall_slots.append({"x": sx_w, "z": sz_inner, "kind": (si + 1) % 2, "yaw": rng.randf_range(-0.35, 0.35), "row": 0})
		var sz_outer := rng.randf_range(134.0, 162.0)
		wall_slots.append({"x": sx_w + rng.randf_range(-4.0, 4.0), "z": sz_outer, "kind": si % 2, "yaw": rng.randf_range(-0.42, 0.42), "row": 1})

	# East Red Sea / Sinai mountain wall
	for ei in range(20):
		var ez_w := lerpf(-136.0, 136.0, float(ei) / 19.0) + rng.randf_range(-3.0, 3.0)
		var ex_inner := rng.randf_range(150.0, 184.0)
		wall_slots.append({"x": ex_inner, "z": ez_w, "kind": ei % 2, "yaw": PI * 0.5 + rng.randf_range(-0.35, 0.35), "row": 0})
		var ex_outer := rng.randf_range(196.0, 236.0)
		wall_slots.append({"x": ex_outer, "z": ez_w + rng.randf_range(-4.0, 4.0), "kind": (ei + 1) % 2, "yaw": PI * 0.5 + rng.randf_range(-0.42, 0.42), "row": 1})

	# West Libyan / Saharan escarpment wall
	for wi in range(20):
		var wz_w := lerpf(-136.0, 136.0, float(wi) / 19.0) + rng.randf_range(-3.0, 3.0)
		var wx_inner := rng.randf_range(-184.0, -150.0)
		wall_slots.append({"x": wx_inner, "z": wz_w, "kind": (wi + 1) % 2, "yaw": PI * 0.5 + rng.randf_range(-0.35, 0.35), "row": 0})
		var wx_outer := rng.randf_range(-236.0, -196.0)
		wall_slots.append({"x": wx_outer, "z": wz_w + rng.randf_range(-4.0, 4.0), "kind": wi % 2, "yaw": PI * 0.5 + rng.randf_range(-0.42, 0.42), "row": 1})

	for ws in wall_slots:
		var mx := float(ws["x"])
		var mz := float(ws["z"])
		if not _is_clear_of(mx, mz, pts, 14.0):
			continue
		var hy := sample_height(mx, mz, pts)
		var is_outer := int(ws.get("row", 0)) == 1
		var sc := Vector3(
			rng.randf_range(3.6, 4.8) if is_outer else rng.randf_range(2.6, 3.6),
			rng.randf_range(3.4, 4.6) if is_outer else rng.randf_range(2.5, 3.4),
			rng.randf_range(3.2, 4.4) if is_outer else rng.randf_range(2.5, 3.4)
		)
		var xf := Transform3D(Basis().rotated(Vector3.UP, float(ws["yaw"])).scaled(sc), Vector3(mx, hy - 4.5, mz))
		if int(ws["kind"]) == 0:
			ridge_xfs.append(xf)
		else:
			mesa_xfs.append(xf)

	_spawn_lod_multimesh(era_root, "EgyptDistantRidges_MM", build_ridge.call(0), ridge_xfs, 0.0, 650.0)
	_spawn_lod_multimesh(era_root, "EgyptDistantMesas_MM", build_ridge.call(1), mesa_xfs, 0.0, 650.0)


static func _build_detailed_date_palm_mesh(variant: int = 0) -> ArrayMesh:
	# 5 Distinct Sculptural Egyptian Palm & Oasis Tree Archetypes:
	#   0 = Classic graceful curved date palm
	#   1 = Dramatically leaning wind-swept waterside palm
	#   2 = Compact low bushy young fan/doum palm
	#   3 = Twin-forked split-trunk oasis palm (2 trunks + 2 staggered crowns)
	#   4 = Towering ancient tall royal palm with high sun-bleached drooping crown
	var out := ArrayMesh.new()
	var st_trunk := SurfaceTool.new()
	st_trunk.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_dates := SurfaceTool.new()
	st_dates.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_fronds := SurfaceTool.new()
	st_fronds.begin(Mesh.PRIMITIVE_TRIANGLES)

	var h_table := [4.65, 4.20, 2.75, 4.35, 5.55]
	var lx_table := [0.58, 1.42, 0.22, 0.72, -0.38]
	var lz_table := [0.24, 0.38, -0.18, 0.28, 0.30]
	var rbase_table := [0.24, 0.23, 0.28, 0.25, 0.22]
	var vi := clampi(variant, 0, 4)
	var total_h: float = float(h_table[vi])
	var lean_x: float = float(lx_table[vi])
	var lean_z: float = float(lz_table[vi])
	var r_bot: float = float(rbase_table[vi])
	var segs: int = 16
	var sides: int = 8

	var add_trunk_stem := func(h_stem: float, lx: float, lz: float, start_offset: Vector3, rb: float, rt: float) -> Vector3:
		var centers: Array[Vector3] = []
		var radii: Array[float] = []
		for si in range(segs + 1):
			var t: float = float(si) / float(segs)
			var curve: float = sin(t * PI * 0.72) * t
			var base_flare: float = pow(1.0 - t, 3.0) * 0.14
			var scar: float = 0.026 if (si % 2 == 1 and si > 0 and si < segs) else 0.0
			centers.append(start_offset + Vector3(lx * curve, t * h_stem, lz * curve))
			radii.append(lerpf(rb, rt, t) + base_flare + scar)
		for si in range(segs):
			var c0: Vector3 = centers[si]
			var c1: Vector3 = centers[si + 1]
			var r0: float = radii[si]
			var r1: float = radii[si + 1]
			var v0: float = (float(si) / float(segs)) * 4.5
			var v1: float = (float(si + 1) / float(segs)) * 4.5
			var col0 := Color(0.76, 0.68, 0.58) if (si % 2 == 0) else Color(0.92, 0.86, 0.76)
			var col1 := Color(0.92, 0.86, 0.76) if (si % 2 == 0) else Color(0.76, 0.68, 0.58)
			for k in range(sides):
				var a0: float = float(k) * TAU / float(sides)
				var a1: float = float(k + 1) * TAU / float(sides)
				var u0: float = float(k) / float(sides) * 2.0
				var u1: float = float(k + 1) / float(sides) * 2.0
				var p00 := c0 + Vector3(cos(a0) * r0, 0.0, sin(a0) * r0)
				var p10 := c0 + Vector3(cos(a1) * r0, 0.0, sin(a1) * r0)
				var p01 := c1 + Vector3(cos(a0) * r1, 0.0, sin(a0) * r1)
				var p11 := c1 + Vector3(cos(a1) * r1, 0.0, sin(a1) * r1)
				st_trunk.set_color(col0); st_trunk.set_uv(Vector2(u0, v0)); st_trunk.add_vertex(p00)
				st_trunk.set_color(col0); st_trunk.set_uv(Vector2(u1, v0)); st_trunk.add_vertex(p10)
				st_trunk.set_color(col1); st_trunk.set_uv(Vector2(u1, v1)); st_trunk.add_vertex(p11)
				st_trunk.set_color(col0); st_trunk.set_uv(Vector2(u0, v0)); st_trunk.add_vertex(p00)
				st_trunk.set_color(col1); st_trunk.set_uv(Vector2(u1, v1)); st_trunk.add_vertex(p11)
				st_trunk.set_color(col1); st_trunk.set_uv(Vector2(u0, v1)); st_trunk.add_vertex(p01)
		return centers[segs]

	var add_crown := func(crown_pt: Vector3, scale_f: float, yaw_bias: float, date_count: int) -> void:
		for di in range(date_count):
			var da: float = float(di) * TAU / float(maxi(1, date_count)) + yaw_bias
			var ddir := Vector3(cos(da), 0.0, sin(da))
			var dperp := Vector3(-ddir.z, 0.0, ddir.x)
			var top_d: Vector3 = crown_pt + ddir * (0.18 * scale_f) + Vector3(0.0, -0.08, 0.0)
			var mid_d: Vector3 = crown_pt + ddir * (0.34 * scale_f) + Vector3(0.0, -0.34 * scale_f, 0.0)
			var tip_d: Vector3 = crown_pt + ddir * (0.30 * scale_f) + Vector3(0.0, -0.58 * scale_f, 0.0)
			var dc := Color(0.84, 0.56, 0.16)
			for rot_d in [0.0, PI * 0.5]:
				var sv := dperp.rotated(Vector3.UP, rot_d) * (0.11 * scale_f)
				st_dates.set_color(dc); st_dates.add_vertex(top_d); st_dates.add_vertex(mid_d + sv); st_dates.add_vertex(mid_d - sv)
				st_dates.set_color(dc * 0.85); st_dates.add_vertex(mid_d - sv); st_dates.add_vertex(mid_d + sv); st_dates.add_vertex(tip_d)

		var young_green := Color(0.24, 0.42, 0.18) if vi == 2 else (Color(0.18, 0.36, 0.16) if vi % 2 == 0 else Color(0.22, 0.39, 0.19))
		var tip_tint := Color(0.36, 0.46, 0.22) if vi == 4 else Color(0.31, 0.46, 0.20)
		var frond_tiers := [
			{"count": 5, "len": 1.55 * scale_f, "lift": (1.05 if vi == 2 else 0.92) * scale_f, "droop": 0.18 * scale_f, "yaw_off": 0.12 + yaw_bias, "col_base": young_green.lightened(0.14), "col_tip": tip_tint.lightened(0.12)},
			{"count": 7, "len": 2.25 * scale_f, "lift": 0.54 * scale_f, "droop": (0.86 if vi == 4 else 0.70) * scale_f, "yaw_off": 0.48 + yaw_bias, "col_base": young_green, "col_tip": tip_tint},
			{"count": 6, "len": 2.05 * scale_f, "lift": 0.18 * scale_f, "droop": (1.28 if vi == 4 else 1.08) * scale_f, "yaw_off": 0.82 + yaw_bias, "col_base": young_green.darkened(0.08), "col_tip": tip_tint},
		]
		for ti in range(frond_tiers.size()):
			var tier: Dictionary = frond_tiers[ti]
			var f_cnt: int = int(tier["count"])
			var f_len: float = float(tier["len"])
			var f_lift: float = float(tier["lift"])
			var f_droop: float = float(tier["droop"])
			var y_off: float = float(tier["yaw_off"])
			var c_base: Color = tier["col_base"]
			var c_tip: Color = tier["col_tip"]
			for fi in range(f_cnt):
				var ang: float = y_off + float(fi) * TAU / float(f_cnt) + sin(float(fi * 3 + ti)) * 0.10
				var fdir := Vector3(cos(ang), 0.0, sin(ang))
				var fside := Vector3(-fdir.z, 0.0, fdir.x)
				var spine_pts: Array[Vector3] = []
				var seg_f: int = 7
				for k in range(seg_f + 1):
					var u: float = float(k) / float(seg_f)
					var reach: float = f_len * u
					var arch_y: float = f_lift * sin(u * PI * 0.78) - f_droop * (u * u)
					spine_pts.append(crown_pt + fdir * reach + Vector3(0.0, arch_y, 0.0))
				for k in range(seg_f):
					var p0: Vector3 = spine_pts[k]
					var p1: Vector3 = spine_pts[k + 1]
					var u0: float = float(k) / float(seg_f)
					var u1: float = float(k + 1) / float(seg_f)
					var col_s: Color = c_base.lerp(c_tip, u0)
					var rw0: float = lerpf(0.055, 0.015, u0)
					var rw1: float = lerpf(0.055, 0.008, u1)
					st_fronds.set_color(col_s * 0.85); st_fronds.add_vertex(p0 - fside * rw0)
					st_fronds.set_color(col_s * 0.85); st_fronds.add_vertex(p0 + fside * rw0)
					st_fronds.set_color(col_s); st_fronds.add_vertex(p1 + fside * rw1)
					st_fronds.set_color(col_s * 0.85); st_fronds.add_vertex(p0 - fside * rw0)
					st_fronds.set_color(col_s); st_fronds.add_vertex(p1 + fside * rw1)
					st_fronds.set_color(col_s); st_fronds.add_vertex(p1 - fside * rw1)
					if k >= 1:
						var env: float = sin(u0 * PI)
						var lf_len: float = (0.34 + 0.30 * env) * (f_len / 2.1)
						var lf_w: float = 0.068 + 0.042 * env
						var l_col: Color = c_base.lerp(c_tip, clampf(u0 + 0.15, 0.0, 1.0))
						var base_a: Vector3 = p0.lerp(p1, 0.18)
						var base_b: Vector3 = p0.lerp(p1, 0.85)
						for side_s in [-1.0, 1.0]:
							var tip_l: Vector3 = base_b + fside * (side_s * lf_len) + fdir * (lf_len * 0.38) + Vector3(0.0, -lf_len * 0.24, 0.0)
							var mid_l: Vector3 = base_a.lerp(tip_l, 0.5) + Vector3(0.0, 0.03, 0.0)
							st_fronds.set_color(l_col * 0.90); st_fronds.add_vertex(base_a)
							st_fronds.set_color(l_col); st_fronds.add_vertex(base_b)
							st_fronds.set_color(l_col * 1.12); st_fronds.add_vertex(tip_l)
							st_fronds.set_color(l_col * 0.95); st_fronds.add_vertex(base_a)
							st_fronds.set_color(l_col * 1.08); st_fronds.add_vertex(mid_l + fdir * lf_w * 0.4)
							st_fronds.set_color(l_col * 1.12); st_fronds.add_vertex(tip_l)

	var main_crown: Vector3 = add_trunk_stem.call(total_h, lean_x, lean_z, Vector3.ZERO, r_bot, 0.12)
	add_crown.call(main_crown, 1.08 if vi == 2 else (0.96 if vi == 4 else 1.0), 0.35 + float(vi) * 0.42, 6 if vi == 4 else 4)
	if vi == 3:
		# Secondary twin trunk branching off near rootstock with staggered lush canopy
		var branch_crown: Vector3 = add_trunk_stem.call(2.95, -0.92, -0.45, Vector3(0.08, 0.55, 0.04), 0.18, 0.10)
		add_crown.call(branch_crown, 0.80, 1.15, 3)

	st_trunk.generate_normals()
	var tm := st_trunk.commit()
	if tm != null and tm.get_surface_count() > 0:
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tm.surface_get_arrays(0))
		var tmat := StandardMaterial3D.new()
		tmat.vertex_color_use_as_albedo = true
		if ResourceLoader.exists(TEX_DIR + "egypt_palm_bark_albedo.png"):
			tmat.albedo_texture = Toon.tex(TEX_DIR + "egypt_palm_bark_albedo.png")
		if ResourceLoader.exists(TEX_DIR + "egypt_palm_bark_normal.png"):
			tmat.normal_enabled = true
			tmat.normal_texture = Toon.tex(TEX_DIR + "egypt_palm_bark_normal.png")
			tmat.normal_scale = 0.85
		tmat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		tmat.roughness = 0.95
		tmat.metallic_specular = 0.05
		out.surface_set_material(0, tmat)

	st_dates.generate_normals()
	var dm := st_dates.commit()
	if dm != null and dm.get_surface_count() > 0:
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dm.surface_get_arrays(0))
		var dmat := StandardMaterial3D.new()
		dmat.vertex_color_use_as_albedo = true
		dmat.roughness = 0.72
		dmat.cull_mode = BaseMaterial3D.CULL_DISABLED
		out.surface_set_material(out.get_surface_count() - 1, dmat)

	st_fronds.generate_normals()
	var fm := st_fronds.commit()
	if fm != null and fm.get_surface_count() > 0:
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, fm.surface_get_arrays(0))
		var wind_sh := load(FOLIAGE_WIND_SHADER_PATH) as Shader if ResourceLoader.exists(FOLIAGE_WIND_SHADER_PATH) else null
		if wind_sh != null:
			var wmat := ShaderMaterial.new()
			wmat.shader = wind_sh
			wmat.set_shader_parameter("albedo_tint", Color(1.0, 1.0, 1.0, 1.0))
			wmat.set_shader_parameter("wind_strength", 0.042 if vi == 1 else (0.032 if vi == 2 else 0.036))
			wmat.set_shader_parameter("wind_speed", 0.68 if vi == 1 else 0.58)
			wmat.set_shader_parameter("anchor_y", total_h * 0.66)
			wmat.set_shader_parameter("roughness_val", 0.80)
			out.surface_set_material(out.get_surface_count() - 1, wmat)
		else:
			var fmat := StandardMaterial3D.new()
			fmat.vertex_color_use_as_albedo = true
			fmat.roughness = 0.82
			fmat.cull_mode = BaseMaterial3D.CULL_DISABLED
			out.surface_set_material(out.get_surface_count() - 1, fmat)

	return out


static func _build_papyrus_and_flowers_mesh() -> ArrayMesh:
	## Procedural Egyptian Papyrus & Lotus/Desert Blossom cluster (replaces boxy cone GLB).
	var out := ArrayMesh.new()
	var st_green := SurfaceTool.new()
	st_green.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_bloom := SurfaceTool.new()
	st_bloom.begin(Mesh.PRIMITIVE_TRIANGLES)

	var stalk_specs := [
		Vector3(0.00, 0.92, 0.00),
		Vector3(0.18, 0.84, 0.10),
		Vector3(-0.16, 0.88, 0.14),
		Vector3(0.12, 0.76, -0.18),
		Vector3(-0.19, 0.78, -0.11),
		Vector3(0.24, 0.66, -0.04),
		Vector3(-0.04, 0.70, 0.22),
	]
	for si in range(stalk_specs.size()):
		var spec: Vector3 = stalk_specs[si]
		var base := Vector3(spec.x * 0.22, 0.0, spec.z * 0.22)
		var top := spec
		var mid := base.lerp(top, 0.5) + Vector3(spec.x * 0.12, 0.05, spec.z * 0.12)
		var w0 := 0.024
		var w1 := 0.015
		var side := Vector3(-spec.z, 0.0, spec.x).normalized() if Vector2(spec.x, spec.z).length() > 0.01 else Vector3.RIGHT
		# Two-segment slender curved stalk (crossed blades for full 360 silhouette)
		for rot_a in [0.0, PI * 0.5]:
			var s_v := side.rotated(Vector3.UP, rot_a)
			st_green.add_vertex(base - s_v * w0); st_green.add_vertex(base + s_v * w0); st_green.add_vertex(mid + s_v * w1)
			st_green.add_vertex(base - s_v * w0); st_green.add_vertex(mid + s_v * w1); st_green.add_vertex(mid - s_v * w1)
			st_green.add_vertex(mid - s_v * w1); st_green.add_vertex(mid + s_v * w1); st_green.add_vertex(top)
		# Radial splayed papyrus umbel fronds at stalk tip
		for fi in range(6):
			var a := float(fi) * TAU / 6.0 + float(si) * 0.4
			var fdir := Vector3(cos(a), 0.28, sin(a)).normalized()
			var fperp := Vector3(-fdir.z, 0.0, fdir.x) * 0.022
			var ftip := top + fdir * 0.20 + Vector3(0.0, -0.04, 0.0)
			st_green.add_vertex(top - fperp); st_green.add_vertex(top + fperp); st_green.add_vertex(ftip)

	# Delicate 5-petal lotus/desert wildflowers clustered near the lower-mid stalks
	var flower_centers: Array[Vector3] = [
		Vector3(0.20, 0.34, 0.14),
		Vector3(-0.18, 0.30, 0.16),
		Vector3(0.06, 0.38, -0.20),
	]
	for fc: Vector3 in flower_centers:
		var stem_b := Vector3(fc.x * 0.45, 0.0, fc.z * 0.45)
		st_green.add_vertex(stem_b - Vector3(0.022, 0.0, 0.0)); st_green.add_vertex(stem_b + Vector3(0.022, 0.0, 0.0)); st_green.add_vertex(fc)
		for pi in range(5):
			var pa := float(pi) * TAU / 5.0
			var pdir := Vector3(cos(pa), 0.36, sin(pa)).normalized()
			var pside := Vector3(-pdir.z, 0.0, pdir.x) * 0.055
			var ptip: Vector3 = fc + pdir * 0.145
			st_bloom.add_vertex(fc - pside * 0.48); st_bloom.add_vertex(fc + pside * 0.48); st_bloom.add_vertex(ptip)

	st_green.generate_normals()
	var gm := st_green.commit()
	if gm != null and gm.get_surface_count() > 0:
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, gm.surface_get_arrays(0))
		var wind_sh := load(FOLIAGE_WIND_SHADER_PATH) as Shader if ResourceLoader.exists(FOLIAGE_WIND_SHADER_PATH) else null
		if wind_sh != null:
			var gmat := ShaderMaterial.new()
			gmat.shader = wind_sh
			gmat.set_shader_parameter("albedo_tint", Color(0.26, 0.42, 0.18, 1.0))
			gmat.set_shader_parameter("wind_strength", 0.022)
			gmat.set_shader_parameter("wind_speed", 0.72)
			gmat.set_shader_parameter("anchor_y", 0.12)
			out.surface_set_material(0, gmat)
		else:
			var gm_std := StandardMaterial3D.new()
			gm_std.albedo_color = Color(0.34, 0.50, 0.21)
			gm_std.cull_mode = BaseMaterial3D.CULL_DISABLED
			out.surface_set_material(0, gm_std)

	st_bloom.generate_normals()
	var bm := st_bloom.commit()
	if bm != null and bm.get_surface_count() > 0:
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, bm.surface_get_arrays(0))
		var wind_sh_b := load(FOLIAGE_WIND_SHADER_PATH) as Shader if ResourceLoader.exists(FOLIAGE_WIND_SHADER_PATH) else null
		if wind_sh_b != null:
			var bmat := ShaderMaterial.new()
			bmat.shader = wind_sh_b
			bmat.set_shader_parameter("albedo_tint", Color(0.95, 0.84, 0.54, 1.0))
			bmat.set_shader_parameter("wind_strength", 0.018)
			bmat.set_shader_parameter("wind_speed", 0.68)
			bmat.set_shader_parameter("anchor_y", 0.12)
			out.surface_set_material(out.get_surface_count() - 1, bmat)
		else:
			var bm_std := StandardMaterial3D.new()
			bm_std.albedo_color = Color(0.95, 0.84, 0.54)
			bm_std.cull_mode = BaseMaterial3D.CULL_DISABLED
			out.surface_set_material(out.get_surface_count() - 1, bm_std)
	return out


static func _build_horizon_clouds_and_heat_haze(era_root: Node3D, anim_fog: Array[Node3D]) -> void:
	# Translucent hex cloud banks removed; keep only soaring desert birds above the Nile valley.

	# Subtle flock of soaring desert birds (gliding silhouettes above the Nile valley)
	var bst := SurfaceTool.new()
	bst.begin(Mesh.PRIMITIVE_TRIANGLES)
	bst.add_vertex(Vector3(0.0, 0.0, 0.14)); bst.add_vertex(Vector3(-0.32, 0.08, -0.08)); bst.add_vertex(Vector3(0.0, 0.0, -0.06))
	bst.add_vertex(Vector3(0.0, 0.0, 0.14)); bst.add_vertex(Vector3(0.0, 0.0, -0.06)); bst.add_vertex(Vector3(0.32, 0.08, -0.08))
	bst.generate_normals()
	var bmesh := bst.commit()
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(0.16, 0.11, 0.07)
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	bmesh.surface_set_material(0, bmat)
	for bi in range(10):
		var bird := MeshInstance3D.new()
		bird.name = "EgyptDesertBird_%d" % bi
		bird.mesh = bmesh
		var ang := float(bi) * TAU / 10.0
		var rad := 18.0 + float(bi % 3) * 12.0
		bird.position = Vector3(cos(ang) * rad, 11.5 + float(bi % 4) * 1.4, sin(ang) * rad * 0.7)
		bird.scale = Vector3.ONE * randf_range(1.1, 1.6)
		bird.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bird.set_meta("orbit_center", Vector3(bird.position.x * 0.4, bird.position.y, bird.position.z * 0.4))
		bird.set_meta("orbit_rad", rad * 0.65)
		bird.set_meta("orbit_phase", ang)
		bird.set_meta("orbit_speed", 0.14 + float(bi % 3) * 0.03)
		era_root.add_child(bird)
		anim_fog.append(bird)


static func _build_riverside_bush_mesh() -> ArrayMesh:
	## Lush multi-layered Nile tamarisk / riverside sedge shrub with slender foliage blades & soft wind sway.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base_g := Color(0.14, 0.27, 0.11)
	var mid_g := Color(0.20, 0.36, 0.15)
	var tip_g := Color(0.28, 0.44, 0.19)
	for bi in range(18):
		var ang := float(bi) * TAU / 18.0 + sin(float(bi) * 2.1) * 0.22
		var lean := 0.22 + float(bi % 3) * 0.16
		var dir := Vector3(cos(ang), 0.0, sin(ang))
		var side := Vector3(-dir.z, 0.0, dir.x)
		var h_b := 0.34 + float(bi % 4) * 0.10
		var p0 := dir * 0.06
		var p1 := dir * (0.34 * lean) + Vector3(0.0, h_b * 0.58, 0.0)
		var p2 := dir * (0.68 * lean) + Vector3(0.0, h_b, 0.0)
		var w0 := 0.045
		var w1 := 0.085
		st.set_color(base_g); st.add_vertex(p0 - side * w0)
		st.set_color(mid_g); st.add_vertex(p1 + side * w1)
		st.set_color(base_g); st.add_vertex(p0 + side * w0)
		st.set_color(base_g); st.add_vertex(p0 - side * w0)
		st.set_color(mid_g); st.add_vertex(p1 - side * w1)
		st.set_color(mid_g); st.add_vertex(p1 + side * w1)
		st.set_color(mid_g); st.add_vertex(p1 - side * w1)
		st.set_color(tip_g); st.add_vertex(p2)
		st.set_color(mid_g); st.add_vertex(p1 + side * w1)
		# Delicate tan reed plume accents on tall inner shoots
		if bi % 5 == 0:
			var fc := p2
			st.set_color(Color(0.66, 0.54, 0.32)); st.add_vertex(fc - side * 0.045)
			st.set_color(Color(0.78, 0.66, 0.40)); st.add_vertex(fc + Vector3(0.0, 0.11, 0.0))
			st.set_color(Color(0.66, 0.54, 0.32)); st.add_vertex(fc + side * 0.045)
	st.generate_normals()
	var m := st.commit()
	if m != null and m.get_surface_count() > 0:
		var wind_sh := load(FOLIAGE_WIND_SHADER_PATH) as Shader if ResourceLoader.exists(FOLIAGE_WIND_SHADER_PATH) else null
		if wind_sh != null:
			var wmat := ShaderMaterial.new()
			wmat.shader = wind_sh
			wmat.set_shader_parameter("albedo_tint", Color(0.92, 0.96, 0.88, 1.0))
			wmat.set_shader_parameter("wind_strength", 0.018)
			wmat.set_shader_parameter("wind_speed", 0.62)
			wmat.set_shader_parameter("anchor_y", 0.08)
			wmat.set_shader_parameter("roughness_val", 0.92)
			m.surface_set_material(0, wmat)
		else:
			var bmat := StandardMaterial3D.new()
			bmat.vertex_color_use_as_albedo = true
			bmat.cull_mode = BaseMaterial3D.CULL_DISABLED
			bmat.roughness = 0.92
			m.surface_set_material(0, bmat)
	return m


static func _add_box_prim(st: SurfaceTool, center: Vector3, half: Vector3, col: Color) -> void:
	# Godot 4 SurfaceTool expects CW front-facing triangle order when viewed from outside
	var x0 := center.x - half.x; var x1 := center.x + half.x
	var y0 := center.y - half.y; var y1 := center.y + half.y
	var z0 := center.z - half.z; var z1 := center.z + half.z
	var faces := [
		[Vector3(x0, y0, z1), Vector3(x1, y0, z1), Vector3(x1, y1, z1), Vector3(x0, y1, z1)],
		[Vector3(x1, y0, z0), Vector3(x0, y0, z0), Vector3(x0, y1, z0), Vector3(x1, y1, z0)],
		[Vector3(x1, y0, z1), Vector3(x1, y0, z0), Vector3(x1, y1, z0), Vector3(x1, y1, z1)],
		[Vector3(x0, y0, z0), Vector3(x0, y0, z1), Vector3(x0, y1, z1), Vector3(x0, y1, z0)],
		[Vector3(x0, y1, z1), Vector3(x1, y1, z1), Vector3(x1, y1, z0), Vector3(x0, y1, z0)],
		[Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y0, z1), Vector3(x0, y0, z1)],
	]
	for f in faces:
		st.set_color(col); st.add_vertex(f[0]); st.add_vertex(f[2]); st.add_vertex(f[1])
		st.set_color(col); st.add_vertex(f[0]); st.add_vertex(f[3]); st.add_vertex(f[2])


static func _populate_settlement_purpose_props(era_root: Node3D, pts: Array[Vector3], rng: RandomNumberGenerator) -> void:
	## Purposeful storytelling props giving markets, ports, temples & courtyards visible civic activity.
	# 1) Colorful Striped Linen Market Stalls / Awnings
	var st_stall := SurfaceTool.new()
	st_stall.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wood_c := Color(0.36, 0.23, 0.13)
	for px in [-0.75, 0.75]:
		for pz in [-0.55, 0.55]:
			_add_box_prim(st_stall, Vector3(px, 0.55, pz), Vector3(0.055, 0.58, 0.055), wood_c)
	_add_box_prim(st_stall, Vector3(0.0, 0.34, 0.0), Vector3(0.68, 0.26, 0.44), Color(0.54, 0.36, 0.20))
	# Sloped woven terracotta & ivory canopy roof
	_add_box_prim(st_stall, Vector3(-0.38, 1.14, 0.0), Vector3(0.46, 0.05, 0.72), Color(0.76, 0.32, 0.20))
	_add_box_prim(st_stall, Vector3(0.38, 1.14, 0.0), Vector3(0.46, 0.05, 0.72), Color(0.88, 0.76, 0.52))
	st_stall.generate_normals()
	var stall_m := st_stall.commit()
	if stall_m != null:
		var smat := StandardMaterial3D.new()
		smat.vertex_color_use_as_albedo = true
		smat.roughness = 0.90
		smat.cull_mode = BaseMaterial3D.CULL_DISABLED
		stall_m.surface_set_material(0, smat)

	# 2) Stacked Terracotta Amphorae & Grain Sacks (Granaries / Palaces / Sundial Courtyard)
	var st_jar := SurfaceTool.new()
	st_jar.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_box_prim(st_jar, Vector3(0.0, 0.28, 0.0), Vector3(0.24, 0.32, 0.24), Color(0.72, 0.42, 0.26))
	_add_box_prim(st_jar, Vector3(0.46, 0.22, 0.22), Vector3(0.20, 0.24, 0.20), Color(0.68, 0.52, 0.32))
	_add_box_prim(st_jar, Vector3(-0.36, 0.24, 0.28), Vector3(0.22, 0.26, 0.22), Color(0.76, 0.46, 0.28))
	_add_box_prim(st_jar, Vector3(0.14, 0.18, -0.38), Vector3(0.30, 0.18, 0.24), Color(0.82, 0.72, 0.52))
	st_jar.generate_normals()
	var jar_m := st_jar.commit()
	if jar_m != null:
		var jmat := StandardMaterial3D.new()
		jmat.vertex_color_use_as_albedo = true
		jmat.roughness = 0.88
		jar_m.surface_set_material(0, jmat)

	# 3) Lit Sandstone Temple / Courtyard Braziers
	var st_braz := SurfaceTool.new()
	st_braz.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_box_prim(st_braz, Vector3(0.0, 0.42, 0.0), Vector3(0.22, 0.42, 0.22), Color(0.56, 0.44, 0.30))
	_add_box_prim(st_braz, Vector3(0.0, 0.88, 0.0), Vector3(0.30, 0.12, 0.30), Color(0.34, 0.26, 0.18))
	_add_box_prim(st_braz, Vector3(0.0, 1.08, 0.0), Vector3(0.16, 0.18, 0.16), Color(0.98, 0.56, 0.16))
	st_braz.generate_normals()
	var braz_m := st_braz.commit()
	if braz_m != null:
		var fmat := StandardMaterial3D.new()
		fmat.vertex_color_use_as_albedo = true
		fmat.roughness = 0.65
		braz_m.surface_set_material(0, fmat)

	# 4) Moored Nile Wooden Felucca Boats along River Ports & Delta Channels
	var st_boat := SurfaceTool.new()
	st_boat.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_box_prim(st_boat, Vector3(0.0, 0.14, 0.0), Vector3(0.46, 0.16, 1.35), Color(0.40, 0.25, 0.14))
	_add_box_prim(st_boat, Vector3(0.0, 0.28, -1.25), Vector3(0.20, 0.16, 0.35), Color(0.44, 0.28, 0.16))
	_add_box_prim(st_boat, Vector3(0.0, 0.28, 1.25), Vector3(0.22, 0.16, 0.32), Color(0.44, 0.28, 0.16))
	_add_box_prim(st_boat, Vector3(0.0, 0.36, 0.15), Vector3(0.36, 0.18, 0.52), Color(0.84, 0.74, 0.54))
	# Lateen mast & triangular linen sail
	_add_box_prim(st_boat, Vector3(0.0, 1.18, 0.05), Vector3(0.04, 0.96, 0.04), wood_c)
	st_boat.set_color(Color(0.95, 0.90, 0.78)); st_boat.add_vertex(Vector3(0.02, 0.56, 0.05)); st_boat.add_vertex(Vector3(0.02, 2.02, 0.05)); st_boat.add_vertex(Vector3(0.02, 0.95, 1.18))
	st_boat.generate_normals()
	var boat_m := st_boat.commit()
	if boat_m != null:
		var bmat := StandardMaterial3D.new()
		bmat.vertex_color_use_as_albedo = true
		bmat.roughness = 0.86
		bmat.cull_mode = BaseMaterial3D.CULL_DISABLED
		boat_m.surface_set_material(0, bmat)

	var stall_xfs: Array[Transform3D] = []
	var jar_xfs: Array[Transform3D] = []
	var braz_xfs: Array[Transform3D] = []
	var boat_xfs: Array[Transform3D] = []

	var market_hubs: Array[Vector2] = [
		Vector2(-5.5, 10.5) * GEO_SCALE,
		Vector2(12.2, 2.2) * GEO_SCALE,
		Vector2(-11.0, -7.2) * GEO_SCALE,
		Vector2(-15.2, 9.2) * GEO_SCALE,
		Vector2(-24.0, -10.5) * GEO_SCALE,
		Vector2(14.5, 12.6) * GEO_SCALE,
	]
	for hub: Vector2 in market_hubs:
		for si in range(5):
			var a := float(si) * TAU / 5.0 + rng.randf_range(-0.2, 0.2)
			var r := rng.randf_range(3.2, 5.6)
			var px := hub.x + cos(a) * r
			var pz := hub.y + sin(a) * r
			var hy := sample_height(px, pz, pts)
			if hy > 0.10:
				var sc := rng.randf_range(0.82, 1.08)
				stall_xfs.append(Transform3D(Basis().rotated(Vector3.UP, a + PI * 0.5).scaled(Vector3.ONE * sc), Vector3(px, hy - 0.04, pz)))
				jar_xfs.append(Transform3D(Basis().rotated(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.85, 1.15)), Vector3(px + cos(a + 0.4) * 1.3, hy - 0.03, pz + sin(a + 0.4) * 1.3)))

	# Add grain amphorae & glowing braziers around curated courtyards, palaces, temples, and encounter sites
	var civic_hubs: Array[Vector2] = [
		Vector2(2.6, -2.6) * GEO_SCALE,
		Vector2(0.5, 9.8) * GEO_SCALE,
		Vector2(-1.8, 3.8) * GEO_SCALE,
		Vector2(-18.5, 1.5) * GEO_SCALE,
		Vector2(15.5, -14.5) * GEO_SCALE,
		Vector2(6.5, 10.2) * GEO_SCALE,
		Vector2(28.0, -5.2) * GEO_SCALE,
		Vector2(39.0, -3.5) * GEO_SCALE,
	]
	for c_hub: Vector2 in civic_hubs:
		for bi in range(4):
			var a := float(bi) * TAU / 4.0 + 0.4
			var px := c_hub.x + cos(a) * 3.8
			var pz := c_hub.y + sin(a) * 3.8
			var hy := sample_height(px, pz, pts)
			if hy > 0.12:
				braz_xfs.append(Transform3D(Basis().scaled(Vector3.ONE * rng.randf_range(0.95, 1.20)), Vector3(px, hy - 0.03, pz)))
				jar_xfs.append(Transform3D(Basis().rotated(Vector3.UP, rng.randf() * TAU), Vector3(px + 1.1, hy - 0.03, pz - 0.8)))

	# Frame key encounter plazas (like Sundial Courtyard / Abu Simbel / Thebes) with subtle perimeter braziers
	for pt in pts:
		for bi in range(2):
			var a := float(bi) * PI + 0.6
			var px := pt.x + cos(a) * 3.5
			var pz := pt.z + sin(a) * 3.5
			var hy := sample_height(px, pz, pts)
			if hy > 0.10:
				braz_xfs.append(Transform3D(Basis(), Vector3(px, hy - 0.03, pz)))

	# Moored wooden Nile felucca river boats near River Ports & Delta bends
	var river_z_slots: Array[float] = [-54.0, -44.0, -28.0, -14.0, 4.0, 18.0, 32.0, 46.0, 56.0]
	var river_sides: Array[float] = [-1.0, 1.0]
	for rz: float in river_z_slots:
		var nx := nile_center_x(rz)
		var hw := nile_half_width(rz)
		for side: float in river_sides:
			if rng.randf() < 0.35:
				continue
			var bx := nx + side * (hw - 1.35)
			var bz := rz + rng.randf_range(-2.5, 2.5)
			var sc := rng.randf_range(0.92, 1.25)
			boat_xfs.append(Transform3D(Basis().rotated(Vector3.UP, rng.randf_range(-0.35, 0.35) + (0.0 if side > 0.0 else PI)).scaled(Vector3.ONE * sc), Vector3(bx, -0.02, bz)))

	_spawn_lod_multimesh(era_root, "EgyptMarketStalls_MM", stall_m, stall_xfs, 0.0, 220.0)
	_spawn_lod_multimesh(era_root, "EgyptCivicGoods_MM", jar_m, jar_xfs, 0.0, 190.0)
	_spawn_lod_multimesh(era_root, "EgyptCourtyardBraziers_MM", braz_m, braz_xfs, 0.0, 220.0)
	_spawn_lod_multimesh(era_root, "EgyptNileBoats_MM", boat_m, boat_xfs, 0.0, 260.0)
