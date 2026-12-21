class_name RomeCampaignWorldBuilder
extends RefCounted
## Large-Scale Multi-Biome 3D Imperial Rome Campaign World Builder (92x58 playable, 192x132 skirt).
## Generates 10 distinct geographical Italian/Roman regions:
##   1. Tyrrhenian Harbor Coast, 2. Tiber River Valley, 3. Seven Hills & Capitoline Plateau,
##   4. Rolling Tuscan Hills, 5. Alban Crater Lake, 6. Volcanic Vesuvian Ridge,
##   7. Rubicon Frontier Gorge, 8. Northern Apennine Highlands, 9. Latium Farmland,
##   10. Marble Settlement Terraces.
## Places all 13 Roman architectural GLB archetypes, instanced MultiMesh LOD foliage,
## flowing translucent Tiber/Rubicon/Tyrrhenian water, and terrain-hugging Via Appia road.

const Toon := preload("res://scripts/toon_style.gd")

const WORLD_W := 92.0
const WORLD_D := 58.0
const TERRAIN_W := 192.0
const TERRAIN_D := 132.0
const GRID_COLS := 192
const GRID_ROWS := 132

const TERRAIN_SHADER_PATH := "res://shaders/rome_campaign_terrain.gdshader"
const WATER_SHADER_PATH := "res://shaders/egypt_stage1_nile_water.gdshader"

const REG_TEX_DIR := "res://assets/textures/regional_env/"
const STAGE1_TEX_DIR := "res://assets/textures/environments/egypt_stage1/"
const STAGE1_MODEL_DIR := "res://assets/models/environments/egypt_stage1/"
const ENV_KITS_DIR := "res://assets/models/env_kits/"
const ROME_KIT_DIR := "res://assets/models/env_kits/rome/"

const CRATER_LAKES: Array[Dictionary] = [
	{"name": "AlbanLake", "pos": Vector2(-9.5, 14.5), "radius": 3.8},
	{"name": "TrasimenoBasin", "pos": Vector2(-18.0, -13.0), "radius": 3.4},
]

const ALL_ROME_ARCHETYPES: Array[String] = [
	"rome_colosseum_arena",
	"rome_capitoline_temple",
	"rome_pantheon_rotunda",
	"rome_aqueduct_span",
	"rome_triumphal_arch",
	"rome_forum_basilica",
	"rome_imperial_palace",
	"rome_tuscan_villa",
	"rome_harbor_port",
	"rome_castrum_fort",
	"rome_stone_bridge",
	"rome_insulae_market",
	"rome_thermae_baths",
]


static func tiber_center_x(z: float) -> float:
	# Winding Tiber from northern Apennines past Roma down toward SW Ostia mouth
	return 4.5 - z * 0.62 + sin(z * 0.095 - 0.4) * 5.2


static func tiber_half_width(z: float) -> float:
	var mouth_w := smoothstep(6.0, 32.0, z) * 1.6
	return 2.35 + 0.30 * sin(z * 0.17) + mouth_w


static func _rubicon_z(x: float) -> float:
	return -14.5 + sin(x * 0.14) * 2.2 + (x - 18.0) * 0.18


static func _rubicon_dist(x: float, z: float) -> float:
	if x < 6.0 or x > 38.0:
		return 99.0
	return absf(z - _rubicon_z(x))


static func _raw_height(x: float, z: float) -> float:
	var h := 0.72

	# 1. Perimeter Apennine / Alpine horizon escarpment (skip western Tyrrhenian Sea side)
	var edge_x := maxf(0.0, x / (WORLD_W * 0.54))
	var edge_neg_x := maxf(0.0, (-x - 42.0) / 36.0)
	var edge_z := absf(z) / (WORLD_D * 0.52)
	var edge_d := maxf(maxf(edge_x, edge_z), edge_neg_x * 0.35)
	h += smoothstep(0.76, 1.38, edge_d) * (7.2 + 1.9 * sin(x * 0.13) * cos(z * 0.14))

	# 2. Rolling Tuscan Hills (West-Central & North-West)
	var tuscan_w := smoothstep(10.0, -28.0, x) * smoothstep(-34.0, -4.0, x)
	var hills := (0.5 + 0.5 * sin(x * 0.16 + 0.4) * cos(z * 0.18 - 0.5)) * 1.95
	hills += (0.5 + 0.5 * sin(x * 0.29 - z * 0.22)) * 0.85
	h += hills * (0.35 + 0.75 * tuscan_w)

	# 3. Northern Apennine & Hadrianic Highland Ridge (z < -14)
	var north_ridge := smoothstep(-10.0, -32.0, z)
	var crags := maxf(0.0, sin(x * 0.19 + 0.8) * cos(z * 0.21)) * 2.6
	h += north_ridge * (2.25 + crags)

	# 4. Elevated Seven Hills & Capitoline / Palatine Plateau (East around x=[22..40], z=[-8..10])
	var roma_d := Vector2((x - 31.5) / 11.0, (z - 0.5) / 9.5).length()
	var roma_plateau := (1.0 - smoothstep(0.62, 1.24, roma_d)) * 2.45
	# Individual terraced hills on the plateau
	roma_plateau += maxf(0.0, sin(x * 0.35) * cos(z * 0.35)) * 0.55 * (1.0 - smoothstep(0.5, 1.1, roma_d))
	h += roma_plateau

	# 5. Volcanic Vesuvian / Alban Cone Ridge (South-East around x=14, z=19)
	var vesuv_d := Vector2((x - 14.0) / 8.5, (z - 19.0) / 7.5).length()
	var vesuv := (1.0 - smoothstep(0.28, 1.15, vesuv_d)) * 4.4
	if vesuv_d < 0.28:
		vesuv -= (1.0 - vesuv_d / 0.28) * 1.15  # Volcanic caldera dip
	h += vesuv

	# 6. Rubicon Frontier Gorge
	var rd := _rubicon_dist(x, z)
	if rd < 4.0:
		var r_cut := (1.0 - smoothstep(0.7, 4.0, rd)) * 1.65
		h -= r_cut
		if rd < 1.3:
			h = lerpf(h, -0.85, 1.0 - smoothstep(0.4, 1.3, rd))

	# 7. Sweeping Tiber River Valley & Channel
	var tx := tiber_center_x(z)
	var thw := tiber_half_width(z)
	var tdist := absf(x - tx)
	var valley := (1.0 - smoothstep(thw, thw + 6.8, tdist)) * 0.72
	h -= valley
	if tdist < thw + 1.1:
		var chan := 1.0 - smoothstep(thw * 0.45, thw + 1.1, tdist)
		h = lerpf(h, -1.65, chan)

	# 8. Western Tyrrhenian Sea & Ostia Harbor Bay (x < -36.0)
	if x < -34.5:
		var bay_indent := 3.8 * exp(-pow((z - 1.5) / 8.5, 2.0))
		var sea_t := smoothstep(-34.5 + bay_indent, -46.5 + bay_indent, x)
		h = lerpf(h, -1.95, sea_t)

	# 9. Crater Lakes (Alban Lake & Trasimeno)
	for lk in CRATER_LAKES:
		var lp: Vector2 = lk["pos"]
		var lrad: float = float(lk["radius"])
		var ld := Vector2(x - lp.x, z - lp.y).length()
		if ld < lrad + 4.2:
			var rim_w := 1.0 - smoothstep(lrad * 0.65, lrad + 4.2, ld)
			h = lerpf(h, 0.42, rim_w * 0.55)
		if ld < lrad:
			var bowl := 1.0 - smoothstep(lrad * 0.35, lrad, ld)
			h = lerpf(h, -0.78, bowl)

	return h


static func sample_height(x: float, z: float, landmark_pts: Array[Vector3] = []) -> float:
	var h := _raw_height(x, z)
	var tdist := absf(x - tiber_center_x(z))
	var thw := tiber_half_width(z)
	if tdist < thw + 1.2:
		return h
	for p in landmark_pts:
		var d := Vector2(x - p.x, z - p.z).length()
		if d < 5.4:
			var pad_w := (1.0 - smoothstep(2.4, 5.4, d)) * smoothstep(thw + 1.2, thw + 2.8, tdist)
			var target_y := maxf(0.36, p.y)
			h = lerpf(h, target_y, pad_w)
	return h


static func sample_biome_color(x: float, z: float, y: float) -> Color:
	var tdist := absf(x - tiber_center_x(z))
	var thw := tiber_half_width(z)

	# R: Tuscan emerald grass, valley meadows & lakeside pastures
	var grass := clampf(1.0 - smoothstep(2.2, 4.6, y), 0.15, 0.96)
	var tiber_lush := clampf(1.0 - smoothstep(thw + 0.5, thw + 8.5, tdist), 0.0, 1.0)
	grass = clampf(maxf(grass, tiber_lush * 0.95), 0.0, 1.0)

	# G: Mediterranean travertine terraces, Seven Hills & Roman roadsides
	var roma_d := Vector2((x - 31.5) / 11.5, (z - 0.5) / 10.0).length()
	var travertine := (1.0 - smoothstep(0.55, 1.25, roma_d)) * 0.92
	travertine = maxf(travertine, smoothstep(1.4, 3.6, y) * 0.62)

	# B: Apennine limestone cliffs & volcanic Vesuvian basalt
	var rock := smoothstep(2.8, 5.6, y) * 0.90
	var vesuv_d := Vector2((x - 14.0) / 8.5, (z - 19.0) / 7.5).length()
	rock = maxf(rock, (1.0 - smoothstep(0.35, 1.05, vesuv_d)) * 0.88)

	# A: Wet Tiber silt, Rubicon riverbanks & Tyrrhenian coastal sand
	var wet := clampf(1.0 - smoothstep(-0.35, 0.52, y), 0.0, 1.0)
	var rd := _rubicon_dist(x, z)
	if rd < 3.4:
		wet = maxf(wet, (1.0 - smoothstep(0.6, 3.4, rd)) * 0.78)

	return Color(grass, clampf(travertine, 0.05, 1.0), clampf(rock, 0.0, 1.0), wet)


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
	rng.seed = 2079

	var terrain_mesh := _build_terrain_mesh(era_root, pts)
	var water_meshes := _build_roman_waters(era_root, anim_water)
	var road_polylines := _build_via_appia_roads(era_root, pts)
	var placed := _place_roman_settlements_and_monuments(static_env, pts, rng, load_kit_cb, mat_provider_cb)
	var spawned_archetypes: Dictionary = placed["spawned"]
	var building_pts: Array[Vector3] = placed["positions"]
	var foliage_counts := _populate_mediterranean_foliage(era_root, pts, building_pts, rng)
	_build_distant_roman_mountains(era_root, pts, rng)
	_build_horizon_clouds(era_root, anim_fog)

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
		"lake_count": CRATER_LAKES.size(),
		"water_mesh_count": water_meshes.size(),
		"terrain_ok": is_instance_valid(terrain_mesh),
		"road_polylines": road_polylines,
		"spawned_archetypes": spawned_archetypes,
		"foliage_counts": foliage_counts,
	}


static func _build_terrain_mesh(era_root: Node3D, pts: Array[Vector3]) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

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
	terrain.name = "RomeSculptedTerrain"
	terrain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	terrain.mesh = st.commit()

	var tmat := ShaderMaterial.new()
	if ResourceLoader.exists(TERRAIN_SHADER_PATH):
		tmat.shader = load(TERRAIN_SHADER_PATH)
	tmat.set_shader_parameter("tex_grass", Toon.tex(REG_TEX_DIR + "rome_tuscan_grass_albedo.png"))
	tmat.set_shader_parameter("norm_grass", Toon.tex(REG_TEX_DIR + "rome_tuscan_grass_normal.png"))
	tmat.set_shader_parameter("tex_travertine", Toon.tex(REG_TEX_DIR + "rome_travertine_albedo.png"))
	tmat.set_shader_parameter("norm_travertine", Toon.tex(REG_TEX_DIR + "rome_travertine_normal.png"))
	tmat.set_shader_parameter("tex_rock", Toon.tex(STAGE1_TEX_DIR + "egypt_bedrock_strata_albedo.png"))
	tmat.set_shader_parameter("norm_rock", Toon.tex(STAGE1_TEX_DIR + "egypt_bedrock_strata_normal.png"))
	tmat.set_shader_parameter("tex_wet", Toon.tex(STAGE1_TEX_DIR + "egypt_wet_silt_albedo.png"))
	tmat.set_shader_parameter("norm_wet", Toon.tex(STAGE1_TEX_DIR + "egypt_wet_silt_normal.png"))
	terrain.material_override = tmat
	era_root.add_child(terrain)
	return terrain


static func _make_water_mat() -> ShaderMaterial:
	var wmat := ShaderMaterial.new()
	if ResourceLoader.exists(WATER_SHADER_PATH):
		wmat.shader = load(WATER_SHADER_PATH)
	wmat.set_shader_parameter("col_shallow", Color(0.10, 0.44, 0.52, 1.0))
	wmat.set_shader_parameter("col_mid", Color(0.05, 0.28, 0.48, 1.0))
	wmat.set_shader_parameter("col_deep", Color(0.02, 0.14, 0.30, 1.0))
	wmat.set_shader_parameter("col_sky_ref", Color(0.68, 0.78, 0.88, 1.0))
	wmat.set_shader_parameter("wave_amp", 0.032)
	wmat.set_shader_parameter("flow_dir", 1.0)
	wmat.set_shader_parameter("current_speed", 0.78)
	return wmat


static func _build_roman_waters(era_root: Node3D, anim_water: Array[Node3D]) -> Array[MeshInstance3D]:
	var wmat := _make_water_mat()
	var out: Array[MeshInstance3D] = []

	# 1. Flowing Tiber River Ribbon
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 88
	var z_min := -TERRAIN_D * 0.46
	var z_max := TERRAIN_D * 0.46
	var u_steps := [-1.0, -0.5, 0.0, 0.5, 1.0]
	for i in range(segs):
		var z0 := lerpf(z_min, z_max, float(i) / float(segs))
		var z1 := lerpf(z_min, z_max, float(i + 1) / float(segs))
		var x0 := tiber_center_x(z0)
		var x1 := tiber_center_x(z1)
		var hw0 := tiber_half_width(z0) + 0.85
		var hw1 := tiber_half_width(z1) + 0.85
		for ui in range(4):
			var ua: float = u_steps[ui]
			var ub: float = u_steps[ui + 1]
			var ca := Color(1.0 - absf(ua), absf(ua), 0.0, 1.0)
			var cb := Color(1.0 - absf(ub), absf(ub), 0.0, 1.0)
			st.set_color(ca); st.set_uv(Vector2(ua * 0.5 + 0.5, float(i) * 0.12)); st.add_vertex(Vector3(x0 + ua * hw0, 0.0, z0))
			st.set_color(cb); st.set_uv(Vector2(ub * 0.5 + 0.5, float(i) * 0.12)); st.add_vertex(Vector3(x0 + ub * hw0, 0.0, z0))
			st.set_color(cb); st.set_uv(Vector2(ub * 0.5 + 0.5, float(i + 1) * 0.12)); st.add_vertex(Vector3(x1 + ub * hw1, 0.0, z1))
			st.set_color(ca); st.set_uv(Vector2(ua * 0.5 + 0.5, float(i) * 0.12)); st.add_vertex(Vector3(x0 + ua * hw0, 0.0, z0))
			st.set_color(cb); st.set_uv(Vector2(ub * 0.5 + 0.5, float(i + 1) * 0.12)); st.add_vertex(Vector3(x1 + ub * hw1, 0.0, z1))
			st.set_color(ca); st.set_uv(Vector2(ua * 0.5 + 0.5, float(i + 1) * 0.12)); st.add_vertex(Vector3(x1 + ua * hw1, 0.0, z1))

	# Rubicon Frontier River Stream
	for i in range(36):
		var x0 := lerpf(6.0, 38.0, float(i) / 36.0)
		var x1 := lerpf(6.0, 38.0, float(i + 1) / 36.0)
		var rz0 := _rubicon_z(x0)
		var rz1 := _rubicon_z(x1)
		var hw := 1.65
		st.set_color(Color(0.2, 0.85, 0.0)); st.set_uv(Vector2(0.0, float(i) * 0.14)); st.add_vertex(Vector3(x0, 0.0, rz0 - hw))
		st.set_color(Color(0.8, 0.20, 0.0)); st.set_uv(Vector2(1.0, float(i) * 0.14)); st.add_vertex(Vector3(x0, 0.0, rz0 + hw))
		st.set_color(Color(0.8, 0.20, 0.0)); st.set_uv(Vector2(1.0, float(i + 1) * 0.14)); st.add_vertex(Vector3(x1, 0.0, rz1 + hw))
		st.set_color(Color(0.2, 0.85, 0.0)); st.set_uv(Vector2(0.0, float(i) * 0.14)); st.add_vertex(Vector3(x0, 0.0, rz0 - hw))
		st.set_color(Color(0.8, 0.20, 0.0)); st.set_uv(Vector2(1.0, float(i + 1) * 0.14)); st.add_vertex(Vector3(x1, 0.0, rz1 + hw))
		st.set_color(Color(0.2, 0.85, 0.0)); st.set_uv(Vector2(0.0, float(i + 1) * 0.14)); st.add_vertex(Vector3(x1, 0.0, rz1 - hw))

	st.generate_normals()
	var tiber := MeshInstance3D.new()
	tiber.name = "RomeTiberAndRubiconWater"
	tiber.mesh = st.commit()
	tiber.material_override = wmat
	tiber.position.y = -0.04
	tiber.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	era_root.add_child(tiber)
	anim_water.append(tiber)
	out.append(tiber)

	# 2. Western Tyrrhenian Sea Bay
	var sst := SurfaceTool.new()
	sst.begin(Mesh.PRIMITIVE_TRIANGLES)
	var x_sea_min := -TERRAIN_W * 0.5
	var x_sea_max := -33.0
	var sea_rows := 24
	for ri in range(sea_rows):
		var z0 := lerpf(-TERRAIN_D * 0.5, TERRAIN_D * 0.5, float(ri) / float(sea_rows))
		var z1 := lerpf(-TERRAIN_D * 0.5, TERRAIN_D * 0.5, float(ri + 1) / float(sea_rows))
		sst.set_color(Color(0.95, 0.05, 0.0)); sst.set_uv(Vector2(0.0, float(ri) * 0.2)); sst.add_vertex(Vector3(x_sea_min, 0.0, z0))
		sst.set_color(Color(0.15, 0.85, 0.0)); sst.set_uv(Vector2(1.0, float(ri) * 0.2)); sst.add_vertex(Vector3(x_sea_max, 0.0, z0))
		sst.set_color(Color(0.15, 0.85, 0.0)); sst.set_uv(Vector2(1.0, float(ri + 1) * 0.2)); sst.add_vertex(Vector3(x_sea_max, 0.0, z1))
		sst.set_color(Color(0.95, 0.05, 0.0)); sst.set_uv(Vector2(0.0, float(ri) * 0.2)); sst.add_vertex(Vector3(x_sea_min, 0.0, z0))
		sst.set_color(Color(0.15, 0.85, 0.0)); sst.set_uv(Vector2(1.0, float(ri + 1) * 0.2)); sst.add_vertex(Vector3(x_sea_max, 0.0, z1))
		sst.set_color(Color(0.95, 0.05, 0.0)); sst.set_uv(Vector2(0.0, float(ri + 1) * 0.2)); sst.add_vertex(Vector3(x_sea_min, 0.0, z1))
	sst.generate_normals()
	var sea := MeshInstance3D.new()
	sea.name = "TyrrhenianBayWater"
	sea.mesh = sst.commit()
	sea.material_override = wmat
	sea.position.y = -0.05
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	era_root.add_child(sea)
	anim_water.append(sea)
	out.append(sea)

	# 3. Crater Lakes
	for lk in CRATER_LAKES:
		var lp: Vector2 = lk["pos"]
		var lrad: float = float(lk["radius"]) * 0.88
		var lst := SurfaceTool.new()
		lst.begin(Mesh.PRIMITIVE_TRIANGLES)
		var ring_segs := 24
		var cv := Vector3(lp.x, 0.0, lp.y)
		for ri in range(ring_segs):
			var a0 := float(ri) * TAU / float(ring_segs)
			var a1 := float(ri + 1) * TAU / float(ring_segs)
			var p0 := Vector3(lp.x + cos(a0) * lrad, 0.0, lp.y + sin(a0) * lrad)
			var p1 := Vector3(lp.x + cos(a1) * lrad, 0.0, lp.y + sin(a1) * lrad)
			lst.set_color(Color(0.85, 0.05, 0.0)); lst.set_uv(Vector2(0.5, 0.5)); lst.add_vertex(cv)
			lst.set_color(Color(0.15, 0.85, 0.0)); lst.set_uv(Vector2(0.5 + cos(a0) * 0.5, 0.5 + sin(a0) * 0.5)); lst.add_vertex(p0)
			lst.set_color(Color(0.15, 0.85, 0.0)); lst.set_uv(Vector2(0.5 + cos(a1) * 0.5, 0.5 + sin(a1) * 0.5)); lst.add_vertex(p1)
		lst.generate_normals()
		var pool := MeshInstance3D.new()
		pool.name = "CraterLake_%s" % String(lk["name"])
		pool.mesh = lst.commit()
		pool.material_override = wmat
		pool.position.y = -0.07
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


static func _build_via_appia_roads(era_root: Node3D, pts: Array[Vector3]) -> Array:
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
		var segs := maxi(16, int(a.distance_to(b) * 3.0))
		for s in range(segs + 1):
			var t := float(s) / float(segs)
			var p := _catmull_rom(p_prev, a, b, p_next, t)
			p.y = maxf(0.22, sample_height(p.x, p.z, pts) + 0.08)
			seg_line.append(p)
			if s < segs or i == pts.size() - 2:
				all_samples.append(p)
				sample_stage.append(i)
		polylines.append(seg_line)

	# Detect Tiber crossings and elevate Via Appia into arched Roman stone bridges
	var bridge_spans: Array[Vector2i] = []
	var in_span := false
	var span_start := 0
	for i in range(all_samples.size()):
		var p := all_samples[i]
		var over_river := absf(p.x - tiber_center_x(p.z)) <= (tiber_half_width(p.z) + 0.95)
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
		base_y = maxf(base_y, 0.44)
		for k in range(s0, s1 + 1):
			var u := float(k - s0) / float(span_len)
			var arch := sin(u * PI) * 0.95
			all_samples[k].y = maxf(all_samples[k].y, base_y + arch)
			if k < s1:
				skip_bridge_seg[k] = true

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half_w := 0.58
	var curb_w := 0.14
	var skirt_drop := 0.24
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
		var perp := nrm_perp * half_w
		var outer := nrm_perp * (half_w + curb_w)
		var drop := Vector3(0.0, -skirt_drop, 0.0)
		var uv0 := float(i) * 0.25
		var uv1 := float(i + 1) * 0.25
		st.set_uv(Vector2(0.0, uv0)); st.add_vertex(p0 - perp)
		st.set_uv(Vector2(1.0, uv0)); st.add_vertex(p0 + perp)
		st.set_uv(Vector2(1.0, uv1)); st.add_vertex(p1 + perp)
		st.set_uv(Vector2(0.0, uv0)); st.add_vertex(p0 - perp)
		st.set_uv(Vector2(1.0, uv1)); st.add_vertex(p1 + perp)
		st.set_uv(Vector2(0.0, uv1)); st.add_vertex(p1 - perp)
		# Left beveled curb
		st.set_uv(Vector2(0.0, uv0)); st.add_vertex(p0 - outer + drop)
		st.set_uv(Vector2(0.2, uv0)); st.add_vertex(p0 - perp)
		st.set_uv(Vector2(0.2, uv1)); st.add_vertex(p1 - perp)
		st.set_uv(Vector2(0.0, uv0)); st.add_vertex(p0 - outer + drop)
		st.set_uv(Vector2(0.2, uv1)); st.add_vertex(p1 - perp)
		st.set_uv(Vector2(0.0, uv1)); st.add_vertex(p1 - outer + drop)
		# Right beveled curb
		st.set_uv(Vector2(0.8, uv0)); st.add_vertex(p0 + perp)
		st.set_uv(Vector2(1.0, uv0)); st.add_vertex(p0 + outer + drop)
		st.set_uv(Vector2(1.0, uv1)); st.add_vertex(p1 + outer + drop)
		st.set_uv(Vector2(0.8, uv0)); st.add_vertex(p0 + perp)
		st.set_uv(Vector2(1.0, uv1)); st.add_vertex(p1 + outer + drop)
		st.set_uv(Vector2(0.8, uv1)); st.add_vertex(p1 + perp)

	st.generate_normals()
	var road_mi := MeshInstance3D.new()
	road_mi.name = "RomeViaAppiaRoad"
	road_mi.mesh = st.commit()
	var rmat := StandardMaterial3D.new()
	rmat.albedo_texture = Toon.tex(REG_TEX_DIR + "rome_travertine_albedo.png")
	rmat.normal_enabled = true
	rmat.normal_texture = Toon.tex(REG_TEX_DIR + "rome_travertine_normal.png")
	rmat.albedo_color = Color(0.78, 0.74, 0.67)
	rmat.uv1_scale = Vector3(1.6, 1.6, 1.6)
	rmat.roughness = 0.85
	road_mi.material_override = rmat
	road_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	era_root.add_child(road_mi)

	# Build 3D arched Roman travertine bridges + progressive riverbank construction scaffolding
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
		BridgeBuilder.build_bridge_group(era_root, "RomeTiberBridgeGroup_%d" % sp_idx, all_samples, s0, s1, unlock_idx, rmat, timber_mat)
	return polylines


static func _is_clear_of(x: float, z: float, pts: Array[Vector3], min_d: float) -> bool:
	for p in pts:
		if Vector2(x, z).distance_to(Vector2(p.x, p.z)) < min_d:
			return false
	return true


static func _spawn_rome_kit(
	kit_name: String,
	pos: Vector3,
	rot_y: float,
	sc: Vector3,
	parent_n: Node3D,
	load_kit_cb: Callable,
	mat_provider_cb: Callable,
	spawned_set: Dictionary
) -> Node3D:
	var path := ROME_KIT_DIR + kit_name + ".glb"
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
					var m: Material = mat_provider_cb.call(sname, "rim", Color(0.88, 0.72, 0.34)) as Material
					if m != null:
						mi.set_surface_override_material(si, m)
	for ch in node.get_children():
		_apply_materials_recursive(ch, mat_provider_cb)


static func _place_roman_settlements_and_monuments(
	static_env: Node3D,
	pts: Array[Vector3],
	rng: RandomNumberGenerator,
	load_kit_cb: Callable,
	mat_provider_cb: Callable,
) -> Dictionary:
	var spawned_set: Dictionary = {}
	var building_pts: Array[Vector3] = []

	# Curated placements guaranteeing ALL 13 Roman architectural archetypes across the map
	var curated := [
		# Western Harbor Coast & Ostia Maritime District
		{"kit": "rome_harbor_port", "pos": Vector2(-34.2, -2.5), "rot": 1.45, "sc": 1.15},
		{"kit": "rome_insulae_market", "pos": Vector2(-29.0, 11.5), "rot": 0.40, "sc": 1.05},
		{"kit": "rome_harbor_port", "pos": Vector2(-33.5, 13.5), "rot": 1.65, "sc": 1.02},
		# Tuscan Hills & Alban Lakeside Villas / Baths / Pantheon
		{"kit": "rome_pantheon_rotunda", "pos": Vector2(-19.5, -5.5), "rot": 0.20, "sc": 1.15},
		{"kit": "rome_tuscan_villa", "pos": Vector2(-15.5, 9.8), "rot": -0.60, "sc": 1.08},
		{"kit": "rome_thermae_baths", "pos": Vector2(-2.8, 12.6), "rot": 0.35, "sc": 1.08},
		{"kit": "rome_insulae_market", "pos": Vector2(-9.0, -10.5), "rot": 0.85, "sc": 1.00},
		{"kit": "rome_tuscan_villa", "pos": Vector2(-24.0, -15.5), "rot": 0.15, "sc": 1.02},
		# Central Tiber Crossing, Aqueducts & Gladiatorial Arena
		{"kit": "rome_colosseum_arena", "pos": Vector2(9.2, 11.8), "rot": -0.25, "sc": 1.30},
		{"kit": "rome_aqueduct_span", "pos": Vector2(-2.2, -3.8), "rot": 0.50, "sc": 1.12},
		{"kit": "rome_stone_bridge", "pos": Vector2(2.6, 1.8), "rot": 0.55, "sc": 1.14, "on_water": true},
		{"kit": "rome_thermae_baths", "pos": Vector2(11.5, 5.2), "rot": -0.80, "sc": 1.04},
		# Northern Apennine Frontier Castrum & Rubicon Crossing
		{"kit": "rome_castrum_fort", "pos": Vector2(4.2, -18.5), "rot": 0.25, "sc": 1.15},
		{"kit": "rome_aqueduct_span", "pos": Vector2(21.5, -18.2), "rot": -0.15, "sc": 1.06},
		{"kit": "rome_stone_bridge", "pos": Vector2(26.5, -13.2), "rot": 1.35, "sc": 1.12, "on_water": true},
		{"kit": "rome_castrum_fort", "pos": Vector2(35.0, -17.5), "rot": -0.55, "sc": 1.08},
		# Roma Seven Hills, Imperial Forum & Triumphal Sanctuary (East Plateau)
		{"kit": "rome_triumphal_arch", "pos": Vector2(24.2, -3.5), "rot": 0.45, "sc": 1.15},
		{"kit": "rome_forum_basilica", "pos": Vector2(29.8, 8.5), "rot": -0.30, "sc": 1.16},
		{"kit": "rome_imperial_palace", "pos": Vector2(36.2, -7.2), "rot": -0.85, "sc": 1.18},
		{"kit": "rome_capitoline_temple", "pos": Vector2(35.5, 7.2), "rot": -0.45, "sc": 1.25},
		{"kit": "rome_pantheon_rotunda", "pos": Vector2(23.5, 11.8), "rot": 0.65, "sc": 1.05},
		{"kit": "rome_triumphal_arch", "pos": Vector2(39.5, 0.5), "rot": 1.55, "sc": 1.08},
	]

	for item in curated:
		var p2: Vector2 = item["pos"]
		var on_water := bool(item.get("on_water", false))
		if not on_water and not _is_clear_of(p2.x, p2.y, pts, 3.0):
			var nudged := p2 + Vector2(0.0, 3.8)
			if _is_clear_of(nudged.x, nudged.y, pts, 3.0):
				p2 = nudged
			else:
				nudged = p2 + Vector2(0.0, -3.8)
				if _is_clear_of(nudged.x, nudged.y, pts, 3.0):
					p2 = nudged
				else:
					continue
		var hy := 0.06 if on_water else sample_height(p2.x, p2.y, pts)
		if not on_water and hy < 0.06 and String(item["kit"]) != "rome_harbor_port":
			hy = maxf(0.18, hy)
		var sc_v := float(item["sc"])
		var pos3 := Vector3(p2.x, hy - 0.04, p2.y)
		_spawn_rome_kit(
			String(item["kit"]),
			pos3,
			float(item["rot"]),
			Vector3.ONE * sc_v,
			static_env,
			load_kit_cb,
			mat_provider_cb,
			spawned_set
		)
		building_pts.append(pos3)

	# Secondary organic Tuscan villas & Roman insulae along hillsides
	var secondary_kits := ["rome_tuscan_villa", "rome_insulae_market", "rome_triumphal_arch"]
	for _i in range(12):
		var sx := rng.randf_range(-32.0, 36.0)
		var sz := rng.randf_range(-20.0, 20.0)
		if not _is_clear_of(sx, sz, pts, 4.8) or not _is_clear_of(sx, sz, building_pts, 4.2):
			continue
		var hy := sample_height(sx, sz, pts)
		var tdist := absf(sx - tiber_center_x(sz))
		if hy < 0.28 or hy > 3.2 or tdist < tiber_half_width(sz) + 2.2:
			continue
		var kit_k: String = secondary_kits[rng.randi() % secondary_kits.size()]
		var pos3 := Vector3(sx, hy - 0.04, sz)
		_spawn_rome_kit(kit_k, pos3, rng.randf() * TAU, Vector3.ONE * rng.randf_range(0.76, 0.94), static_env, load_kit_cb, mat_provider_cb, spawned_set)
		building_pts.append(pos3)

	return {"spawned": spawned_set, "positions": building_pts}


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
					for vi in range(verts.size()):
						xverts[vi] = xf * verts[vi]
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
					var fmat := StandardMaterial3D.new()
					fmat.roughness = 0.88
					if kind == "cypress":
						if "wood" in lname or "trunk" in lname or "bark" in lname:
							fmat.albedo_color = Color(0.32, 0.22, 0.14)
						else:
							fmat.albedo_color = Color(0.14, 0.28, 0.14)
					elif kind == "olive":
						if "wood" in lname or "trunk" in lname or "bark" in lname:
							fmat.albedo_color = Color(0.34, 0.26, 0.18)
						else:
							fmat.albedo_color = Color(0.30, 0.42, 0.22)
					elif kind == "crag":
						fmat.albedo_color = Color(0.46, 0.43, 0.40)
					elif kind == "reeds":
						fmat.albedo_color = Color(0.34, 0.48, 0.22)
						fmat.cull_mode = BaseMaterial3D.CULL_DISABLED
					elif src_mat != null:
						out.surface_set_material(surf_idx, src_mat)
						continue
					out.surface_set_material(surf_idx, fmat)
		for ch in n.get_children():
			stack.append({"node": ch, "xf": xf})
	inst.free()
	if out.get_surface_count() == 0:
		return null
	return out


static func _spawn_lod_multimesh(
	parent_n: Node3D,
	node_name: String,
	mesh: Mesh,
	xforms: Array[Transform3D],
	vis_begin: float,
	vis_end: float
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
	parent_n.add_child(mmi)
	return mmi


static func _populate_mediterranean_foliage(era_root: Node3D, pts: Array[Vector3], building_pts: Array[Vector3], rng: RandomNumberGenerator) -> Dictionary:
	var cypress_xforms: Array[Transform3D] = []
	var olive_xforms: Array[Transform3D] = []
	var crag_xforms: Array[Transform3D] = []
	var reed_xforms: Array[Transform3D] = []

	# Slender Tuscan Cypresses along hillsides, villas, and road corridors
	for _i in range(340):
		var px := rng.randf_range(-34.0, 42.0)
		var pz := rng.randf_range(-24.0, 24.0)
		if not _is_clear_of(px, pz, pts, 3.4) or not _is_clear_of(px, pz, building_pts, 3.4):
			continue
		var hy := sample_height(px, pz, pts)
		if hy < 0.35 or hy > 3.8:
			continue
		var tdist := absf(px - tiber_center_x(pz))
		if tdist < tiber_half_width(pz) + 1.2:
			continue
		var sc := rng.randf_range(0.55, 0.95)
		cypress_xforms.append(Transform3D(Basis().rotated(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc, sc * rng.randf_range(0.95, 1.25), sc)), Vector3(px, hy - 0.06, pz)))

	# Mediterranean Olive & Stone Pine Groves
	for _i in range(220):
		var ox := rng.randf_range(-32.0, 40.0)
		var oz := rng.randf_range(-22.0, 22.0)
		if not _is_clear_of(ox, oz, pts, 3.4) or not _is_clear_of(ox, oz, building_pts, 3.4):
			continue
		var hy := sample_height(ox, oz, pts)
		if hy < 0.35 or hy > 2.8:
			continue
		var tdist := absf(ox - tiber_center_x(oz))
		if tdist < tiber_half_width(oz) + 1.4:
			continue
		var sc := rng.randf_range(0.45, 0.78)
		olive_xforms.append(Transform3D(Basis().rotated(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * sc), Vector3(ox, hy - 0.06, oz)))

	# Apennine & Vesuvian Limestone Crags
	for _i in range(130):
		var cx := rng.randf_range(-34.0, 44.0)
		var cz := rng.randf_range(-25.0, 25.0)
		if not _is_clear_of(cx, cz, pts, 3.6) or not _is_clear_of(cx, cz, building_pts, 3.6):
			continue
		var hy := sample_height(cx, cz, pts)
		if hy < 2.2:
			continue
		var sc := rng.randf_range(0.52, 0.92)
		crag_xforms.append(Transform3D(Basis().rotated(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * sc), Vector3(cx, hy - 0.12, cz)))

	# Tiber, Rubicon & Crater Lake Shoreline Reeds
	for _i in range(360):
		var rx := rng.randf_range(-34.0, 40.0)
		var rz := rng.randf_range(-24.0, 24.0)
		var hy := sample_height(rx, rz, pts)
		if hy < -0.18 or hy > 0.36:
			continue
		var sc := rng.randf_range(0.45, 0.80)
		reed_xforms.append(Transform3D(Basis().rotated(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * sc), Vector3(rx, hy - 0.04, rz)))

	var cypress_m := _extract_merged_mesh(ENV_KITS_DIR + "env_cypress_tree.glb", "cypress")
	var olive_m := _extract_merged_mesh(ENV_KITS_DIR + "env_bohemia_oak.glb", "olive")
	var crag_m := _extract_merged_mesh(ENV_KITS_DIR + "env_alpine_crag.glb", "crag")
	var reeds_m := _extract_merged_mesh(STAGE1_MODEL_DIR + "egypt_reeds.glb", "reeds")

	_spawn_lod_multimesh(era_root, "RomeCypress_MM", cypress_m, cypress_xforms, 0.0, 145.0)
	_spawn_lod_multimesh(era_root, "RomeOliveGroves_MM", olive_m, olive_xforms, 0.0, 140.0)
	_spawn_lod_multimesh(era_root, "RomeApennineCrags_MM", crag_m, crag_xforms, 0.0, 165.0)
	_spawn_lod_multimesh(era_root, "RomeShoreReeds_MM", reeds_m, reed_xforms, 0.0, 92.0)

	return {
		"cypress": cypress_xforms.size(),
		"olives": olive_xforms.size(),
		"crags": crag_xforms.size(),
		"reeds": reed_xforms.size(),
	}


static func _add_faceted_rock_block(st: SurfaceTool, center: Vector3, half_ext: Vector3, yaw: float, tilt: float, top_taper: float, col: Color) -> void:
	# 7-sided tapered rock prism with natural strata facets (matches Egypt Horizon Gold Standard)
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


static func _build_distant_roman_mountains(era_root: Node3D, pts: Array[Vector3], rng: RandomNumberGenerator) -> void:
	## Monumental 2-row layered 360-degree Apennine / volcanic perimeter mountain massif.
	## Encloses N/S/E/W borders around TERRAIN_W (192) x TERRAIN_D (132) using MultiMeshInstance3D
	## (zero extra lights — OpenGL 3.3 safe) with rooted skirts so zero mountains float and zero
	## flat board edge, cut-off river end, or empty void is visible even at min zoom (0.34).
	var build_massif := func(kind: int) -> ArrayMesh:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var olive_foothill := Color(0.28, 0.35, 0.21)
		var warm_limestone := Color(0.62, 0.55, 0.45)
		var volcanic_crest := Color(0.30, 0.27, 0.25)
		var coastal_stone := Color(0.68, 0.61, 0.50)
		if kind == 0:
			# Apennine layered mountain massif: cypress-olive lower foothills, warm limestone mid, dark volcanic crest
			_add_faceted_rock_block(st, Vector3(0.0, 0.6, 0.0), Vector3(11.8, 4.2, 7.6), 0.12, 0.01, 0.72, olive_foothill)
			_add_faceted_rock_block(st, Vector3(-5.8, 2.6, 1.0), Vector3(7.4, 5.2, 5.8), 0.78, -0.04, 0.44, warm_limestone)
			_add_faceted_rock_block(st, Vector3(6.0, 2.4, -0.8), Vector3(7.6, 5.0, 5.8), -0.42, 0.05, 0.46, warm_limestone * 0.94)
			_add_faceted_rock_block(st, Vector3(0.4, 5.2, -0.4), Vector3(6.2, 5.4, 4.8), 0.34, 0.02, 0.30, volcanic_crest)
		elif kind == 1:
			# Coastal Mediterranean limestone headland / stepped travertine sea-cliff
			_add_faceted_rock_block(st, Vector3(0.0, 0.4, 0.0), Vector3(12.2, 3.8, 7.2), 0.22, 0.0, 0.80, olive_foothill * 1.08)
			_add_faceted_rock_block(st, Vector3(-0.6, 3.0, -0.3), Vector3(9.4, 4.4, 5.8), 0.52, 0.02, 0.68, coastal_stone)
			_add_faceted_rock_block(st, Vector3(1.6, 5.4, 0.2), Vector3(6.0, 2.6, 4.2), -0.28, 0.0, 0.64, warm_limestone * 1.06)
		else:
			# Dark volcanic Apennine / Vesuvian twin-peak ridge
			_add_faceted_rock_block(st, Vector3(0.0, 0.8, 0.0), Vector3(11.4, 4.4, 7.4), -0.18, 0.02, 0.66, warm_limestone * 0.80)
			_add_faceted_rock_block(st, Vector3(-3.8, 4.2, 0.6), Vector3(6.6, 6.2, 5.2), 0.62, -0.03, 0.32, volcanic_crest)
			_add_faceted_rock_block(st, Vector3(4.6, 3.8, -0.6), Vector3(6.2, 5.4, 4.8), -0.55, 0.04, 0.36, volcanic_crest * 1.12)
		st.generate_normals()
		var m := st.commit()
		if m != null and m.get_surface_count() > 0:
			var rmat := StandardMaterial3D.new()
			rmat.vertex_color_use_as_albedo = true
			rmat.albedo_texture = Toon.tex(STAGE1_TEX_DIR + "egypt_bedrock_strata_albedo.png")
			rmat.normal_enabled = true
			rmat.normal_texture = Toon.tex(STAGE1_TEX_DIR + "egypt_bedrock_strata_normal.png")
			rmat.normal_scale = 0.42
			rmat.roughness = 0.94
			rmat.metallic_specular = 0.05
			rmat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			rmat.uv1_scale = Vector3(2.2, 2.2, 2.2)
			m.surface_set_material(0, rmat)
		return m

	var apennine_xfs: Array[Transform3D] = []
	var headland_xfs: Array[Transform3D] = []
	var volcanic_xfs: Array[Transform3D] = []
	var wall_slots: Array[Dictionary] = []

	var tiber_north_x := tiber_center_x(-TERRAIN_D * 0.46)
	var tiber_south_x := tiber_center_x(TERRAIN_D * 0.46)

	# North border: Apennine highlands & northern Tiber headwaters gorge seal (z edge = -66)
	for ni in range(22):
		var nx_w := lerpf(-114.0, 114.0, float(ni) / 21.0) + rng.randf_range(-2.2, 2.2)
		var near_n_tiber := absf(nx_w - tiber_north_x) < 16.0
		var nz_inner := rng.randf_range(-68.0, -58.0) if near_n_tiber else rng.randf_range(-64.0, -54.0)
		wall_slots.append({"x": nx_w, "z": nz_inner, "kind": 0 if (ni % 3 != 2) else 2, "yaw": rng.randf_range(-0.35, 0.35), "row": 0})
		var nz_outer := rng.randf_range(-92.0, -76.0)
		wall_slots.append({"x": nx_w + rng.randf_range(-3.0, 3.0), "z": nz_outer, "kind": 2 if (ni % 2 == 0) else 0, "yaw": rng.randf_range(-0.42, 0.42), "row": 1})
	# Extra flanking Apennine gorge cliffs framing northern Tiber source
	for ci in range(4):
		var side_n := -1.0 if ci < 2 else 1.0
		var k_n := float(ci % 2)
		wall_slots.append({
			"x": tiber_north_x + side_n * (11.0 + k_n * 9.0) + rng.randf_range(-1.8, 1.8),
			"z": -68.0 - k_n * 10.0 + rng.randf_range(-2.0, 2.0),
			"kind": 0,
			"yaw": side_n * 0.45 + rng.randf_range(-0.18, 0.18),
			"row": 1,
		})

	# South border: Vesuvian / Alban ridge + SW Tyrrhenian Tiber mouth coastal headlands (z edge = +66)
	for si in range(22):
		var sx_w := lerpf(-114.0, 114.0, float(si) / 21.0) + rng.randf_range(-2.2, 2.2)
		var near_s_tiber := absf(sx_w - tiber_south_x) < 18.0
		var sz_inner := rng.randf_range(60.0, 68.0) if near_s_tiber else rng.randf_range(54.0, 64.0)
		var s_kind := 1 if (near_s_tiber or sx_w < -28.0) else (2 if (si % 3 == 1) else 0)
		wall_slots.append({"x": sx_w, "z": sz_inner, "kind": s_kind, "yaw": rng.randf_range(-0.35, 0.35), "row": 0})
		var sz_outer := rng.randf_range(76.0, 94.0)
		wall_slots.append({"x": sx_w + rng.randf_range(-3.0, 3.0), "z": sz_outer, "kind": 1 if sx_w < -24.0 else (si % 3), "yaw": rng.randf_range(-0.42, 0.42), "row": 1})
	# Extra coastal limestone sea-cliffs framing SW Tiber exit toward Tyrrhenian horizon haze
	for ci in range(4):
		var side_s := -1.0 if ci < 2 else 1.0
		var k_s := float(ci % 2)
		wall_slots.append({
			"x": tiber_south_x + side_s * (12.0 + k_s * 10.0) + rng.randf_range(-1.8, 1.8),
			"z": 66.0 + k_s * 9.0 + rng.randf_range(-2.0, 2.0),
			"kind": 1,
			"yaw": -side_s * 0.42 + rng.randf_range(-0.18, 0.18),
			"row": 0 if k_s == 0.0 else 1,
		})

	# East border: Towering Apennine / Sabini wall behind Seven Hills (x edge = +96)
	for ei in range(16):
		var ez_w := lerpf(-76.0, 76.0, float(ei) / 15.0) + rng.randf_range(-2.2, 2.2)
		var ex_inner := rng.randf_range(84.0, 96.0)
		wall_slots.append({"x": ex_inner, "z": ez_w, "kind": 0 if (ei % 2 == 0) else 2, "yaw": PI * 0.5 + rng.randf_range(-0.35, 0.35), "row": 0})
		var ex_outer := rng.randf_range(104.0, 126.0)
		wall_slots.append({"x": ex_outer, "z": ez_w + rng.randf_range(-3.0, 3.0), "kind": 2 if (ei % 2 == 0) else 0, "yaw": PI * 0.5 + rng.randf_range(-0.42, 0.42), "row": 1})

	# West border: Distant Tyrrhenian coastal limestone headlands & island sea-cliffs (x edge = -96)
	for wi in range(16):
		var wz_w := lerpf(-76.0, 76.0, float(wi) / 15.0) + rng.randf_range(-2.2, 2.2)
		var wx_inner := rng.randf_range(-96.0, -84.0)
		wall_slots.append({"x": wx_inner, "z": wz_w, "kind": 1, "yaw": PI * 0.5 + rng.randf_range(-0.35, 0.35), "row": 0})
		var wx_outer := rng.randf_range(-126.0, -104.0)
		wall_slots.append({"x": wx_outer, "z": wz_w + rng.randf_range(-3.0, 3.0), "kind": 1 if (wi % 3 != 0) else 0, "yaw": PI * 0.5 + rng.randf_range(-0.42, 0.42), "row": 1})

	for ws in wall_slots:
		var mx := float(ws["x"])
		var mz := float(ws["z"])
		if not _is_clear_of(mx, mz, pts, 14.0):
			continue
		var hy := sample_height(mx, mz, pts)
		var is_outer := int(ws.get("row", 0)) == 1
		var is_west_bay := mx < -78.0 and absf(mz) < 22.0
		var y_mul := 0.72 if is_west_bay else 1.0
		var sc := Vector3(
			rng.randf_range(1.75, 2.35) if is_outer else rng.randf_range(1.30, 1.80),
			(rng.randf_range(1.85, 2.55) if is_outer else rng.randf_range(1.35, 1.85)) * y_mul,
			rng.randf_range(1.65, 2.25) if is_outer else rng.randf_range(1.25, 1.75)
		)
		# Rooted skirt (hy - 3.5) guarantees zero floating mountain bases even over sea/river beds
		var xf := Transform3D(Basis().rotated(Vector3.UP, float(ws["yaw"])).scaled(sc), Vector3(mx, hy - 3.5, mz))
		var k := int(ws["kind"])
		if k == 0:
			apennine_xfs.append(xf)
		elif k == 1:
			headland_xfs.append(xf)
		else:
			volcanic_xfs.append(xf)

	_spawn_lod_multimesh(era_root, "RomeDistantApennines_MM", build_massif.call(0), apennine_xfs, 0.0, 520.0)
	_spawn_lod_multimesh(era_root, "RomeDistantHeadlands_MM", build_massif.call(1), headland_xfs, 0.0, 520.0)
	_spawn_lod_multimesh(era_root, "RomeDistantVolcanic_MM", build_massif.call(2), volcanic_xfs, 0.0, 520.0)


static func _build_horizon_clouds(era_root: Node3D, anim_fog: Array[Node3D]) -> void:
	# Flat translucent hex cloud banks (egypt_cloud_bank.glb) removed per Egypt Horizon Gold Standard.
	# Replace with a subtle flock of soaring Mediterranean birds gliding above the Tiber valley & Seven Hills.
	var bst := SurfaceTool.new()
	bst.begin(Mesh.PRIMITIVE_TRIANGLES)
	bst.add_vertex(Vector3(0.0, 0.0, 0.14)); bst.add_vertex(Vector3(-0.32, 0.08, -0.08)); bst.add_vertex(Vector3(0.0, 0.0, -0.06))
	bst.add_vertex(Vector3(0.0, 0.0, 0.14)); bst.add_vertex(Vector3(0.0, 0.0, -0.06)); bst.add_vertex(Vector3(0.32, 0.08, -0.08))
	bst.generate_normals()
	var bmesh := bst.commit()
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(0.18, 0.13, 0.09)
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	bmesh.surface_set_material(0, bmat)
	for bi in range(10):
		var bird := MeshInstance3D.new()
		bird.name = "RomeHorizonBird_%d" % bi
		bird.mesh = bmesh
		var ang := float(bi) * TAU / 10.0
		var rad := 16.0 + float(bi % 3) * 10.0
		bird.position = Vector3(cos(ang) * rad, 11.2 + float(bi % 4) * 1.2, sin(ang) * rad * 0.7)
		bird.scale = Vector3.ONE * (1.05 + float(bi % 3) * 0.22)
		bird.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bird.set_meta("orbit_center", Vector3(bird.position.x * 0.35, bird.position.y, bird.position.z * 0.35))
		bird.set_meta("orbit_rad", rad * 0.65)
		bird.set_meta("orbit_phase", ang)
		bird.set_meta("orbit_speed", 0.13 + float(bi % 3) * 0.03)
		era_root.add_child(bird)
		anim_fog.append(bird)
