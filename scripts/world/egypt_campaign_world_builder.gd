class_name EgyptCampaignWorldBuilder
extends RefCounted
## Large-Scale Multi-Biome 3D Egypt Campaign World Builder (92x58 playable, 192x132 skirt).
## Generates 10 distinct geographical Egyptian regions:
##   1. Sandy Desert, 2. Rocky Desert, 3. Nile River Valley + Delta, 4. Fertile Agricultural Land,
##   5. Three Depressed Desert Oases, 6. Sandstone Cliffs, 7. Wind-Sculpted Dune Fields,
##   8. Giza Pyramid Plateau, 9. Ancient Settlement Terraces, 10. Carved Dry Wadis.
## Places all 13 Egyptian architectural GLB archetypes, instanced MultiMesh LOD foliage,
## flowing translucent Nile/oasis water, and terrain-hugging linear expedition roads.

const Toon := preload("res://scripts/toon_style.gd")
const MeshBatchHelper := preload("res://scripts/core/mesh_batch_helper.gd")

const WORLD_W := 92.0
const WORLD_D := 58.0
const TERRAIN_W := 192.0
const TERRAIN_D := 132.0
const GRID_COLS := 192
const GRID_ROWS := 132

const TERRAIN_SHADER_PATH := "res://shaders/egypt_campaign_terrain.gdshader"
const WATER_SHADER_PATH := "res://shaders/egypt_stage1_nile_water.gdshader"
const HEAT_HAZE_SHADER_PATH := "res://shaders/desert_heat_haze.gdshader"

const TEX_DIR := "res://assets/textures/environments/egypt_stage1/"
const MODEL_DIR := "res://assets/models/environments/egypt_stage1/"
const EGYPT_KIT_DIR := "res://assets/models/env_kits/egypt/"

const OASIS_SITES: Array[Dictionary] = [
	{"name": "SiwaOasis", "pos": Vector2(-8.2, -4.8), "radius": 3.6},
	{"name": "WesternErgOasis", "pos": Vector2(-24.5, -14.0), "radius": 4.2},
	{"name": "SouthernWadiOasis", "pos": Vector2(14.5, 16.5), "radius": 3.9},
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
	# Sweeping S-curved Nile from SW cliffs past Luxor toward Northern Delta
	return -5.8 - z * 0.72 + sin(z * 0.085 + 0.35) * 4.8


static func nile_delta_east_x(z: float) -> float:
	# Secondary braided Nile Delta distributary flowing NE past Alexandria
	var t := clampf((-3.0 - z) / 26.0, 0.0, 1.0)
	return nile_center_x(-3.0) + t * 14.5 + sin(z * 0.14) * 1.4


static func nile_half_width(z: float) -> float:
	var delta_w := smoothstep(-6.0, -34.0, z) * 2.1
	return 2.65 + 0.35 * sin(z * 0.16) + delta_w


static func _wadi_dist(x: float, z: float) -> float:
	# Wadi A: SE rocky canyon winding down toward central valley
	var wx_a := 18.0 + sin(z * 0.13) * 5.2 + (z - 14.0) * 0.55
	var d_a := absf(x - wx_a) if (z > 4.0 and z < 36.0) else 99.0
	# Wadi B: SW gorge approach
	var wz_b := 15.5 + sin(x * 0.14) * 3.4
	var d_b := absf(z - wz_b) if (x < -18.0 and x > -46.0) else 99.0
	return minf(d_a, d_b)


static func _raw_height(x: float, z: float) -> float:
	var h := 0.55

	# 1. Outer sandstone escarpment & perimeter horizon cliffs (prevents flat edges)
	var edge_x := absf(x) / (WORLD_W * 0.52)
	var edge_z := absf(z) / (WORLD_D * 0.52)
	var edge_d := maxf(edge_x, edge_z)
	var escarpment := smoothstep(0.78, 1.38, edge_d) * (6.8 + 1.8 * sin(x * 0.14) * cos(z * 0.12))
	h += escarpment

	# 2. Western & South-Central Wind-Sculpted Sahara Dune Fields (asymmetric sharp crests)
	var west_erg := smoothstep(-6.0, -32.0, x) * (1.0 - smoothstep(14.0, 32.0, absf(z)))
	var south_erg := smoothstep(4.0, 22.0, z) * smoothstep(-28.0, 16.0, x) * 0.72
	var dune_zone := clampf(maxf(west_erg, south_erg), 0.0, 1.0)
	var phase1 := x * 0.24 + z * 0.12 + sin(z * 0.14) * 1.4
	var phase2 := x * 0.16 - z * 0.21 + cos(x * 0.11) * 1.1
	var ridge1 := pow(1.0 - absf(sin(phase1)), 1.65)
	var ridge2 := pow(1.0 - absf(sin(phase2)), 1.50)
	var dunes := (ridge1 * 2.15 + ridge2 * 1.15) * (0.28 + 0.92 * dune_zone)
	h += dunes

	# 3. Eastern Mokattam Sandstone Cliffs & Rocky Desert Plateau
	var east_cliff := smoothstep(16.0, 42.0, x) * smoothstep(-4.0, 24.0, z)
	var plateau_steps := floorf((east_cliff * 3.8)) * 0.75 + (east_cliff * 1.4)
	var rock_hills := maxf(0.0, sin(x * 0.18 + 0.7) * cos(z * 0.19 - 0.3)) * 1.45 * smoothstep(8.0, 26.0, x)
	h += plateau_steps + rock_hills

	# 4. Elevated Giza Limestone Plateau in NE (around x=[22..40], z=[-16..-2])
	var giza_d := Vector2((x - 32.5) / 10.5, (z + 8.5) / 8.5).length()
	var giza_plateau := (1.0 - smoothstep(0.68, 1.25, giza_d)) * 2.55
	h += giza_plateau

	# 5. Rolling Sandy Desert Undulation
	h += 0.28 * sin(x * 0.13 + z * 0.09) + 0.16 * cos(x * 0.28 - z * 0.23)

	# 6. Carved Dry Riverbeds & Wadis
	var wd := _wadi_dist(x, z)
	if wd < 4.2:
		var w_cut := (1.0 - smoothstep(0.8, 4.2, wd)) * 1.45
		h -= w_cut

	# 7. Nile River Valley & Braided Northern Delta Depression
	var nx := nile_center_x(z)
	var hw := nile_half_width(z)
	var rdist := absf(x - nx)
	if z < -3.0:
		var dx_east := absf(x - nile_delta_east_x(z))
		rdist = minf(rdist, dx_east)
	# Broad alluvial floodplain depression
	var valley := (1.0 - smoothstep(hw, hw + 7.5, rdist)) * 0.65
	h -= valley
	# Deep carved river channel below water Y=0
	if rdist < hw + 1.2:
		var chan := 1.0 - smoothstep(hw * 0.45, hw + 1.2, rdist)
		h = lerpf(h, -1.75, chan)

	# Northern Mediterranean Sea / Delta Lagoon apron (far north z < -28)
	if z < -25.0:
		var sea_t := smoothstep(-25.0, -39.0, z)
		h = lerpf(h, -1.85, sea_t)

	# 8. Three Natural-Depression Desert Oases (water at Y = -0.04, bowl at Y = -0.68)
	for oas in OASIS_SITES:
		var op: Vector2 = oas["pos"]
		var orad: float = float(oas["radius"])
		var od := Vector2(x - op.x, z - op.y).length()
		if od < orad + 4.8:
			var rim_w := 1.0 - smoothstep(orad * 0.6, orad + 4.8, od)
			h = lerpf(h, 0.28, rim_w * 0.65)
		if od < orad:
			var bowl := 1.0 - smoothstep(orad * 0.35, orad, od)
			h = lerpf(h, -0.72, bowl)

	return h


static func sample_height(x: float, z: float, landmark_pts: Array[Vector3] = []) -> float:
	var h := _raw_height(x, z)
	# Smoothly blend level settlement pads under encounter landmarks so buildings never float
	for p in landmark_pts:
		var d := Vector2(x - p.x, z - p.z).length()
		if d < 5.4:
			var pad_w := 1.0 - smoothstep(2.4, 5.4, d)
			var target_y := maxf(0.32, p.y)
			h = lerpf(h, target_y, pad_w)
	return h


static func sample_biome_color(x: float, z: float, y: float) -> Color:
	var rdist := absf(x - nile_center_x(z))
	if z < -3.0:
		rdist = minf(rdist, absf(x - nile_delta_east_x(z)))
	var hw := nile_half_width(z)

	# Fertile Nile alluvial plain + Delta + Oasis emerald rings
	var fertile := clampf(1.0 - smoothstep(hw + 0.6, hw + 7.2, rdist), 0.0, 1.0)
	for oas in OASIS_SITES:
		var op: Vector2 = oas["pos"]
		var orad: float = float(oas["radius"])
		var od := Vector2(x - op.x, z - op.y).length()
		fertile = maxf(fertile, (1.0 - smoothstep(orad * 0.75, orad + 3.8, od)) * 0.95)

	# Rocky desert / Sandstone cliffs / Giza plateau
	var rocky := smoothstep(2.2, 5.2, y) * 0.85
	var east_rock := smoothstep(14.0, 34.0, x) * 0.75
	var giza_d := Vector2((x - 32.5) / 10.5, (z + 8.5) / 8.5).length()
	var giza_rock := (1.0 - smoothstep(0.65, 1.25, giza_d)) * 0.88
	rocky = clampf(maxf(rocky, maxf(east_rock, giza_rock)), 0.0, 1.0)

	# Wet silt along Nile banks, oases, and dry wadi beds
	var wet := clampf(1.0 - smoothstep(-0.35, 0.55, y), 0.0, 1.0)
	var wd := _wadi_dist(x, z)
	if wd < 3.6:
		wet = maxf(wet, (1.0 - smoothstep(0.6, 3.6, wd)) * 0.72)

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
	_build_horizon_clouds_and_heat_haze(era_root, anim_fog)

	var min_h := 999.0
	var max_h := -999.0
	var sum_h := 0.0
	var sum_h2 := 0.0
	var sample_n := 0
	for sx in range(-42, 43, 4):
		for sz in range(-24, 25, 4):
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
			c_grid[idx] = sample_biome_color(x, z, y)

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
	return wmat


static func _build_nile_and_oasis_waters(era_root: Node3D, anim_water: Array[Node3D]) -> Array[MeshInstance3D]:
	var wmat := _make_water_mat()
	var out: Array[MeshInstance3D] = []

	# 1. Flowing Main Nile Ribbon + Northern Delta
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 96
	var z_min := -TERRAIN_D * 0.48
	var z_max := TERRAIN_D * 0.48
	for i in range(segs):
		var z0 := lerpf(z_min, z_max, float(i) / float(segs))
		var z1 := lerpf(z_min, z_max, float(i + 1) / float(segs))
		var x0 := nile_center_x(z0)
		var x1 := nile_center_x(z1)
		var hw0 := nile_half_width(z0) + 0.9
		var hw1 := nile_half_width(z1) + 0.9
		# Split across width into 4 strips for depth (R) & shoreline (G) vertex weights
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
			st.set_color(ca); st.set_uv(Vector2(ua * 0.5 + 0.5, float(i) * 0.12)); st.add_vertex(p00)
			st.set_color(cb); st.set_uv(Vector2(ub * 0.5 + 0.5, float(i) * 0.12)); st.add_vertex(p10)
			st.set_color(cb); st.set_uv(Vector2(ub * 0.5 + 0.5, float(i + 1) * 0.12)); st.add_vertex(p11)
			st.set_color(ca); st.set_uv(Vector2(ua * 0.5 + 0.5, float(i) * 0.12)); st.add_vertex(p00)
			st.set_color(cb); st.set_uv(Vector2(ub * 0.5 + 0.5, float(i + 1) * 0.12)); st.add_vertex(p11)
			st.set_color(ca); st.set_uv(Vector2(ua * 0.5 + 0.5, float(i + 1) * 0.12)); st.add_vertex(p01)

	# Delta East branch & Mediterranean Lagoon apron
	for i in range(36):
		var z0 := lerpf(-TERRAIN_D * 0.48, -3.0, float(i) / 36.0)
		var z1 := lerpf(-TERRAIN_D * 0.48, -3.0, float(i + 1) / 36.0)
		var x0 := nile_delta_east_x(z0)
		var x1 := nile_delta_east_x(z1)
		var hw_d := 2.4 + smoothstep(-6.0, -34.0, z0) * 3.8
		st.set_color(Color(0.2, 0.9, 0.0)); st.set_uv(Vector2(0.0, float(i) * 0.1)); st.add_vertex(Vector3(x0 - hw_d, 0.0, z0))
		st.set_color(Color(0.8, 0.2, 0.0)); st.set_uv(Vector2(1.0, float(i) * 0.1)); st.add_vertex(Vector3(x0 + hw_d, 0.0, z0))
		st.set_color(Color(0.8, 0.2, 0.0)); st.set_uv(Vector2(1.0, float(i + 1) * 0.1)); st.add_vertex(Vector3(x1 + hw_d, 0.0, z1))
		st.set_color(Color(0.2, 0.9, 0.0)); st.set_uv(Vector2(0.0, float(i) * 0.1)); st.add_vertex(Vector3(x0 - hw_d, 0.0, z0))
		st.set_color(Color(0.8, 0.2, 0.0)); st.set_uv(Vector2(1.0, float(i + 1) * 0.1)); st.add_vertex(Vector3(x1 + hw_d, 0.0, z1))
		st.set_color(Color(0.2, 0.9, 0.0)); st.set_uv(Vector2(0.0, float(i + 1) * 0.1)); st.add_vertex(Vector3(x1 - hw_d, 0.0, z1))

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
	for i in range(pts.size() - 1):
		var a := pts[i]
		var b := pts[i + 1]
		var p_prev := pts[maxi(0, i - 1)]
		var p_next := pts[mini(pts.size() - 1, i + 2)]
		var seg_line: Array[Vector3] = []
		var segs := maxi(16, int(a.distance_to(b) * 3.0))
		for s in range(segs + 1):
			var t := float(s) / float(segs)
			var p := _catmull_rom(p_prev, a, b, p_next, t)
			p.y = maxf(0.22, sample_height(p.x, p.z, pts) + 0.08)
			seg_line.append(p)
			if s < segs or i == pts.size() - 2:
				all_samples.append(p)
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

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half_w := 0.56
	var curb_w := 0.14
	var skirt_drop := 0.24
	for i in range(all_samples.size() - 1):
		var p0 := all_samples[i]
		var p1 := all_samples[i + 1]
		var dir := p1 - p0
		dir.y = 0.0
		if dir.length_squared() < 0.0001:
			continue
		dir = dir.normalized()
		var nrm_perp := Vector3(-dir.z, 0.0, dir.x)
		var perp := nrm_perp * half_w
		var outer := nrm_perp * (half_w + curb_w)
		var drop := Vector3(0.0, -skirt_drop, 0.0)
		var uv0 := float(i) * 0.25
		var uv1 := float(i + 1) * 0.25
		# Main paved carriageway
		st.set_uv(Vector2(0.0, uv0)); st.add_vertex(p0 - perp)
		st.set_uv(Vector2(1.0, uv0)); st.add_vertex(p0 + perp)
		st.set_uv(Vector2(1.0, uv1)); st.add_vertex(p1 + perp)
		st.set_uv(Vector2(0.0, uv0)); st.add_vertex(p0 - perp)
		st.set_uv(Vector2(1.0, uv1)); st.add_vertex(p1 + perp)
		st.set_uv(Vector2(0.0, uv1)); st.add_vertex(p1 - perp)
		# Left beveled stone curb skirt
		st.set_uv(Vector2(0.0, uv0)); st.add_vertex(p0 - outer + drop)
		st.set_uv(Vector2(0.2, uv0)); st.add_vertex(p0 - perp)
		st.set_uv(Vector2(0.2, uv1)); st.add_vertex(p1 - perp)
		st.set_uv(Vector2(0.0, uv0)); st.add_vertex(p0 - outer + drop)
		st.set_uv(Vector2(0.2, uv1)); st.add_vertex(p1 - perp)
		st.set_uv(Vector2(0.0, uv1)); st.add_vertex(p1 - outer + drop)
		# Right beveled stone curb skirt
		st.set_uv(Vector2(0.8, uv0)); st.add_vertex(p0 + perp)
		st.set_uv(Vector2(1.0, uv0)); st.add_vertex(p0 + outer + drop)
		st.set_uv(Vector2(1.0, uv1)); st.add_vertex(p1 + outer + drop)
		st.set_uv(Vector2(0.8, uv0)); st.add_vertex(p0 + perp)
		st.set_uv(Vector2(1.0, uv1)); st.add_vertex(p1 + outer + drop)
		st.set_uv(Vector2(0.8, uv1)); st.add_vertex(p1 + perp)

	st.generate_normals()
	var road_mi := MeshInstance3D.new()
	road_mi.name = "EgyptLinearExpeditionRoad"
	road_mi.mesh = st.commit()
	var rmat := StandardMaterial3D.new()
	rmat.albedo_texture = Toon.tex("res://assets/textures/regional_env/egypt_limestone_blocks_albedo.png")
	rmat.normal_enabled = true
	rmat.normal_texture = Toon.tex("res://assets/textures/regional_env/egypt_limestone_blocks_normal.png")
	rmat.albedo_color = Color(0.86, 0.74, 0.50)
	rmat.uv1_scale = Vector3(1.6, 1.6, 1.6)
	rmat.roughness = 0.86
	road_mi.material_override = rmat
	road_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	era_root.add_child(road_mi)

	# Build 3D stone bridge parapets, abutments & river piers at each Nile crossing
	for sp_idx in range(bridge_spans.size()):
		var sp := bridge_spans[sp_idx]
		var s0 := sp.x
		var s1 := sp.y
		var span_len := s1 - s0
		if span_len < 2:
			continue
		var bst := SurfaceTool.new()
		bst.begin(Mesh.PRIMITIVE_TRIANGLES)
		var deck_hw := 0.68
		var wall_t := 0.14
		var wall_h := 0.34
		for k in range(s0, s1):
			var q0 := all_samples[k]
			var q1 := all_samples[k + 1]
			var d := q1 - q0
			d.y = 0.0
			if d.length_squared() < 0.0001:
				continue
			d = d.normalized()
			var np := Vector3(-d.z, 0.0, d.x)
			for side in [-1.0, 1.0]:
				var side_f := float(side)
				var in_v: Vector3 = np * (deck_hw - wall_t) * side_f
				var out_v: Vector3 = np * deck_hw * side_f
				var top_y := Vector3(0.0, wall_h, 0.0)
				var bot_y := Vector3(0.0, -0.22, 0.0)
				# Top cap
				bst.set_uv(Vector2(0.0, 0.0)); bst.add_vertex(q0 + in_v + top_y)
				bst.set_uv(Vector2(1.0, 0.0)); bst.add_vertex(q0 + out_v + top_y)
				bst.set_uv(Vector2(1.0, 1.0)); bst.add_vertex(q1 + out_v + top_y)
				bst.set_uv(Vector2(0.0, 0.0)); bst.add_vertex(q0 + in_v + top_y)
				bst.set_uv(Vector2(1.0, 1.0)); bst.add_vertex(q1 + out_v + top_y)
				bst.set_uv(Vector2(0.0, 1.0)); bst.add_vertex(q1 + in_v + top_y)
				# Outer face
				bst.set_uv(Vector2(0.0, 0.0)); bst.add_vertex(q0 + out_v + bot_y)
				bst.set_uv(Vector2(0.0, 1.0)); bst.add_vertex(q0 + out_v + top_y)
				bst.set_uv(Vector2(1.0, 1.0)); bst.add_vertex(q1 + out_v + top_y)
				bst.set_uv(Vector2(0.0, 0.0)); bst.add_vertex(q0 + out_v + bot_y)
				bst.set_uv(Vector2(1.0, 1.0)); bst.add_vertex(q1 + out_v + top_y)
				bst.set_uv(Vector2(1.0, 0.0)); bst.add_vertex(q1 + out_v + bot_y)
		bst.generate_normals()
		var bridge_mi := MeshInstance3D.new()
		bridge_mi.name = "EgyptNileBridge_%d" % sp_idx
		bridge_mi.mesh = bst.commit()
		bridge_mi.material_override = rmat
		bridge_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		era_root.add_child(bridge_mi)

		# Anchored sandstone piers along the bridge span
		var pier_count := maxi(2, mini(5, span_len / 3))
		var pier_mesh := BoxMesh.new()
		pier_mesh.size = Vector3(1.52, 2.2, 0.48)
		for pi in range(pier_count + 1):
			var idx := clampi(s0 + int(round(float(pi) / float(pier_count) * float(span_len))), s0, s1)
			var qp := all_samples[idx]
			var p_next := all_samples[mini(s1, idx + 1)]
			var p_prev := all_samples[maxi(s0, idx - 1)]
			var fdir := (p_next - p_prev)
			fdir.y = 0.0
			var yaw := atan2(fdir.x, fdir.z) if fdir.length_squared() > 0.0001 else 0.0
			var pier := MeshInstance3D.new()
			pier.mesh = pier_mesh
			pier.material_override = rmat
			pier.position = Vector3(qp.x, qp.y - 1.15, qp.z)
			pier.rotation.y = yaw
			era_root.add_child(pier)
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
	spawned_set: Dictionary
) -> Node3D:
	var path := EGYPT_KIT_DIR + kit_name + ".glb"
	var inst: Node3D = load_kit_cb.call(path) as Node3D if load_kit_cb.is_valid() else null
	if inst == null:
		return null
	inst.position = pos
	inst.rotation.y = rot_y
	inst.scale = sc
	_apply_materials_recursive(inst, mat_provider_cb)
	parent_n.add_child(inst)
	spawned_set[kit_name] = int(spawned_set.get(kit_name, 0)) + 1
	return inst


static func _apply_materials_recursive(node: Node, mat_provider_cb: Callable) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			for si in range(mi.mesh.get_surface_count()):
				var sm := mi.get_active_material(si)
				var sname := sm.resource_name if sm != null else String(mi.name)
				if sname.is_empty():
					sname = String(mi.name)
				if mat_provider_cb.is_valid():
					var m: Material = mat_provider_cb.call(sname, "antika", Color(0.92, 0.78, 0.44)) as Material
					if m != null:
						mi.set_surface_override_material(si, m)
	for ch in node.get_children():
		_apply_materials_recursive(ch, mat_provider_cb)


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
		{"kit": "egypt_fortress_tower", "pos": Vector2(-38.5, 18.0), "rot": 0.4, "sc": 1.15},
		{"kit": "egypt_tomb_complex", "pos": Vector2(-30.0, 19.5), "rot": -0.3, "sc": 1.05},
		{"kit": "egypt_monumental_gateway", "pos": Vector2(-23.5, 15.5), "rot": 0.55, "sc": 1.00},
		# Nile Agricultural Valley Villages, Granaries, Marketplaces, Admin Halls & Ports
		{"kit": "egypt_granary_complex", "pos": Vector2(-18.5, 1.5), "rot": 0.25, "sc": 1.05},
		{"kit": "egypt_residential_house", "pos": Vector2(-15.2, 9.2), "rot": -0.8, "sc": 1.02},
		{"kit": "egypt_residential_house", "pos": Vector2(-10.5, 13.8), "rot": 1.2, "sc": 0.96},
		{"kit": "egypt_marketplace", "pos": Vector2(-5.5, 10.5), "rot": 0.4, "sc": 1.08},
		{"kit": "egypt_admin_palace", "pos": Vector2(2.6, -2.6), "rot": -0.35, "sc": 1.05},
		{"kit": "egypt_river_port", "pos": Vector2(-0.5, 16.5), "rot": 1.35, "sc": 1.02},
		{"kit": "egypt_temple_complex", "pos": Vector2(0.5, 9.8), "rot": 0.15, "sc": 1.02},
		{"kit": "egypt_obelisk_precinct", "pos": Vector2(-1.8, 3.8), "rot": 0.0, "sc": 1.08},
		# Oasis Settlements at all 3 depressed oases
		{"kit": "egypt_oasis_settlement", "pos": Vector2(-24.0, -10.5), "rot": 0.7, "sc": 1.10},
		{"kit": "egypt_oasis_settlement", "pos": Vector2(14.5, 12.6), "rot": -0.5, "sc": 1.08},
		{"kit": "egypt_residential_house", "pos": Vector2(-28.0, -14.2), "rot": 1.9, "sc": 0.95},
		# Delta Coast & Eastern Settlements
		{"kit": "egypt_river_port", "pos": Vector2(1.2, -16.8), "rot": 0.2, "sc": 1.12},
		{"kit": "egypt_granary_complex", "pos": Vector2(15.5, -14.5), "rot": -0.6, "sc": 1.02},
		{"kit": "egypt_marketplace", "pos": Vector2(12.2, 2.2), "rot": 0.85, "sc": 1.04},
		{"kit": "egypt_fortress_tower", "pos": Vector2(34.0, 14.5), "rot": -0.9, "sc": 1.10},
		# Necropolis Ridge & Giza Plateau (varied Pyramid styles, Tombs, Obelisks)
		{"kit": "egypt_step_pyramid", "pos": Vector2(24.0, 12.5), "rot": 0.18, "sc": 1.28},
		{"kit": "egypt_tomb_complex", "pos": Vector2(28.5, 4.2), "rot": -0.4, "sc": 1.08},
		{"kit": "egypt_pyramid_complex", "pos": Vector2(36.5, -13.5), "rot": 0.05, "sc": 1.38},
		{"kit": "egypt_obelisk_precinct", "pos": Vector2(27.2, -12.8), "rot": 0.3, "sc": 1.15},
		{"kit": "egypt_monumental_gateway", "pos": Vector2(28.0, -5.2), "rot": -0.45, "sc": 1.05},
		{"kit": "egypt_temple_complex", "pos": Vector2(39.0, -3.5), "rot": -1.2, "sc": 1.06},
	]

	for item in curated:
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
		_spawn_egypt_kit(
			String(item["kit"]),
			Vector3(p2.x, hy - 0.04, p2.y),
			float(item["rot"]),
			Vector3.ONE * sc_v,
			static_env,
			load_kit_cb,
			mat_provider_cb,
			spawned_set
		)

	# Additional organic Nile & oasis mudbrick houses + granaries
	var secondary_kits := ["egypt_residential_house", "egypt_granary_complex", "egypt_marketplace"]
	for _i in range(14):
		var sx := rng.randf_range(-34.0, 32.0)
		var sz := rng.randf_range(-18.0, 18.0)
		if not _is_clear_of(sx, sz, pts, 4.6):
			continue
		var hy := sample_height(sx, sz, pts)
		var rdist := absf(sx - nile_center_x(sz))
		if hy < 0.14 or hy > 2.4 or rdist < nile_half_width(sz) + 1.5 or rdist > 11.5:
			continue
		var kit_k: String = secondary_kits[rng.randi() % secondary_kits.size()]
		_spawn_egypt_kit(kit_k, Vector3(sx, hy - 0.04, sz), rng.randf() * TAU, Vector3.ONE * rng.randf_range(0.76, 0.96), static_env, load_kit_cb, mat_provider_cb, spawned_set)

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
						var pmat := StandardMaterial3D.new()
						pmat.roughness = 0.86
						var is_crown := ("frond" in lname or "leaf" in lname or "leaves" in lname or "crown" in lname or "canopy" in lname or "green" in lname or min_y > 1.05 or (max_y - min_y < 1.3 and max_y > 1.35))
						if is_crown:
							pmat.cull_mode = BaseMaterial3D.CULL_DISABLED
							if ResourceLoader.exists(TEX_DIR + "egypt_palm_frond_albedo.png"):
								pmat.albedo_texture = Toon.tex(TEX_DIR + "egypt_palm_frond_albedo.png")
								pmat.albedo_color = Color(0.84, 0.94, 0.74)
							else:
								pmat.albedo_color = Color(0.26, 0.48, 0.18)
						else:
							pmat.albedo_color = Color(0.46, 0.33, 0.20)
						out.surface_set_material(surf_idx, pmat)
					elif kind == "reeds":
						var rmat := StandardMaterial3D.new()
						rmat.albedo_color = Color(0.40, 0.54, 0.22)
						rmat.roughness = 0.88
						rmat.cull_mode = BaseMaterial3D.CULL_DISABLED
						out.surface_set_material(surf_idx, rmat)
					elif kind == "acacia":
						var amat := StandardMaterial3D.new()
						amat.albedo_color = Color(0.32, 0.42, 0.20)
						amat.roughness = 0.90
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
	var palm_a_xforms: Array[Transform3D] = []
	var palm_b_xforms: Array[Transform3D] = []
	var reed_xforms: Array[Transform3D] = []
	var acacia_xforms: Array[Transform3D] = []
	var boulder_xforms: Array[Transform3D] = []

	# Palms around Nile riverbanks, Delta & 3 Oases
	for _i in range(360):
		var px := rng.randf_range(-42.0, 42.0)
		var pz := rng.randf_range(-24.0, 24.0)
		if not _is_clear_of(px, pz, pts, 3.4):
			continue
		var hy := sample_height(px, pz, pts)
		if hy < 0.08 or hy > 1.8:
			continue
		var rdist := absf(px - nile_center_x(pz))
		if pz < -3.0:
			rdist = minf(rdist, absf(px - nile_delta_east_x(pz)))
		var near_nile := (rdist > nile_half_width(pz) + 0.5 and rdist < nile_half_width(pz) + 6.8)
		var near_oasis := false
		for oas in OASIS_SITES:
			var od := Vector2(px, pz).distance_to(oas["pos"] as Vector2)
			var orad := float(oas["radius"])
			if od > orad * 0.82 and od < orad + 3.6:
				near_oasis = true
				break
		if not (near_nile or near_oasis):
			continue
		var sc := rng.randf_range(0.55, 0.92)
		var xf := Transform3D(Basis().rotated(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc, sc * rng.randf_range(0.92, 1.18), sc)), Vector3(px, hy - 0.06, pz))
		if palm_a_xforms.size() <= palm_b_xforms.size():
			palm_a_xforms.append(xf)
		else:
			palm_b_xforms.append(xf)

	# Dense oasis palm rings
	for oas in OASIS_SITES:
		var op: Vector2 = oas["pos"]
		var orad := float(oas["radius"])
		for pi in range(14):
			var ang := float(pi) * TAU / 14.0 + rng.randf_range(-0.18, 0.18)
			var rr := orad + rng.randf_range(0.4, 2.2)
			var px := op.x + cos(ang) * rr
			var pz := op.y + sin(ang) * rr
			if not _is_clear_of(px, pz, pts, 3.0):
				continue
			var hy := sample_height(px, pz, pts)
			var sc := rng.randf_range(0.62, 0.98)
			var xf := Transform3D(Basis().rotated(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * sc), Vector3(px, hy - 0.06, pz))
			if pi % 2 == 0:
				palm_a_xforms.append(xf)
			else:
				palm_b_xforms.append(xf)

	# Shoreline Papyrus Reeds
	for _ri in range(420):
		var rx := rng.randf_range(-42.0, 42.0)
		var rz := rng.randf_range(-24.0, 24.0)
		var hy := sample_height(rx, rz, pts)
		if hy < -0.18 or hy > 0.35:
			continue
		var sc := rng.randf_range(0.48, 0.85)
		reed_xforms.append(Transform3D(Basis().rotated(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * sc), Vector3(rx, hy - 0.04, rz)))

	# Rocky desert & wadi Acacia scrub
	for _ai in range(160):
		var ax := rng.randf_range(-44.0, 44.0)
		var az := rng.randf_range(-25.0, 25.0)
		if not _is_clear_of(ax, az, pts, 3.2):
			continue
		var hy := sample_height(ax, az, pts)
		if hy < 0.35 or hy > 3.6:
			continue
		if absf(ax - nile_center_x(az)) < 8.5:
			continue
		var sc := rng.randf_range(0.62, 1.05)
		acacia_xforms.append(Transform3D(Basis().rotated(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * sc), Vector3(ax, hy - 0.05, az)))

	# Sandstone Desert Boulders
	for _bi in range(160):
		var bx := rng.randf_range(-45.0, 45.0)
		var bz := rng.randf_range(-26.0, 26.0)
		if not _is_clear_of(bx, bz, pts, 3.0):
			continue
		var hy := sample_height(bx, bz, pts)
		if hy < 0.25:
			continue
		var sc := Vector3(rng.randf_range(0.45, 1.15), rng.randf_range(0.35, 0.78), rng.randf_range(0.45, 1.15))
		boulder_xforms.append(Transform3D(Basis().rotated(Vector3.UP, rng.randf() * TAU).scaled(sc), Vector3(bx, hy + 0.04, bz)))

	var palm_a_l0 := _extract_merged_mesh(MODEL_DIR + "egypt_palm_a_lod0.glb", "palm")
	var palm_a_l1 := _extract_merged_mesh(MODEL_DIR + "egypt_palm_a_lod1.glb", "palm")
	var palm_b_l0 := _extract_merged_mesh(MODEL_DIR + "egypt_palm_b_lod0.glb", "palm")
	var palm_b_l1 := _extract_merged_mesh(MODEL_DIR + "egypt_palm_b_lod1.glb", "palm")
	var reeds_m := _extract_merged_mesh(MODEL_DIR + "egypt_reeds.glb", "reeds")
	var acacia_m := _extract_merged_mesh(MODEL_DIR + "egypt_acacia_scrub.glb", "acacia")

	_spawn_lod_multimesh(era_root, "EgyptPalmsA_LOD0", palm_a_l0, palm_a_xforms, 0.0, 62.0)
	_spawn_lod_multimesh(era_root, "EgyptPalmsA_LOD1", palm_a_l1, palm_a_xforms, 56.0, 180.0)
	_spawn_lod_multimesh(era_root, "EgyptPalmsB_LOD0", palm_b_l0, palm_b_xforms, 0.0, 62.0)
	_spawn_lod_multimesh(era_root, "EgyptPalmsB_LOD1", palm_b_l1, palm_b_xforms, 56.0, 180.0)
	_spawn_lod_multimesh(era_root, "EgyptReeds_MM", reeds_m, reed_xforms, 0.0, 92.0)
	_spawn_lod_multimesh(era_root, "EgyptAcacia_MM", acacia_m, acacia_xforms, 0.0, 108.0)

	var rock_m := SphereMesh.new()
	rock_m.radius = 0.42
	rock_m.height = 0.56
	rock_m.radial_segments = 7
	rock_m.rings = 3
	var rmat := StandardMaterial3D.new()
	rmat.albedo_texture = Toon.tex(TEX_DIR + "egypt_bedrock_strata_albedo.png")
	rmat.normal_enabled = true
	rmat.normal_texture = Toon.tex(TEX_DIR + "egypt_bedrock_strata_normal.png")
	rmat.albedo_color = Color(0.84, 0.68, 0.48)
	rmat.roughness = 0.92
	rock_m.surface_set_material(0, rmat)
	_spawn_lod_multimesh(era_root, "EgyptBoulders_MM", rock_m, boulder_xforms, 0.0, 130.0)

	return {
		"palms": palm_a_xforms.size() + palm_b_xforms.size(),
		"reeds": reed_xforms.size(),
		"acacia": acacia_xforms.size(),
		"boulders": boulder_xforms.size(),
	}


static func _build_horizon_clouds_and_heat_haze(era_root: Node3D, anim_fog: Array[Node3D]) -> void:
	var cloud_m := _extract_merged_mesh(MODEL_DIR + "egypt_cloud_bank.glb")
	if cloud_m != null:
		var cmat := StandardMaterial3D.new()
		cmat.albedo_color = Color(0.96, 0.88, 0.74, 0.28)
		cmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		cmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		for ci in range(10):
			var a := float(ci) * TAU / 10.0
			var mi := MeshInstance3D.new()
			mi.name = "EgyptHorizonCloud_%d" % ci
			mi.mesh = cloud_m
			mi.material_override = cmat
			mi.position = Vector3(cos(a) * 68.0, 11.5 + sin(a * 3.0) * 1.4, sin(a) * 48.0)
			mi.rotation.y = -a
			mi.scale = Vector3(2.8, 1.4, 2.2)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			era_root.add_child(mi)
			anim_fog.append(mi)

	# Distant desert heat-shimmer bands hovering subtly above dune ridges
	if ResourceLoader.exists(HEAT_HAZE_SHADER_PATH):
		var hmat := ShaderMaterial.new()
		hmat.shader = load(HEAT_HAZE_SHADER_PATH)
		var qm := PlaneMesh.new()
		qm.size = Vector2(24.0, 8.0)
		qm.subdivide_width = 8
		qm.subdivide_depth = 4
		for hi in range(6):
			var hmi := MeshInstance3D.new()
			hmi.name = "DesertHeatHaze_%d" % hi
			hmi.mesh = qm
			hmi.material_override = hmat
			hmi.position = Vector3(-34.0 + float(hi) * 13.5, 2.8 + float(hi % 2) * 0.9, -22.0 + float(hi % 3) * 18.0)
			hmi.rotation_degrees = Vector3(22.0, float(hi) * 18.0 - 25.0, 0.0)
			hmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			era_root.add_child(hmi)
			anim_fog.append(hmi)
