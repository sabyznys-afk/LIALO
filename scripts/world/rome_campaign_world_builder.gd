class_name RomeCampaignWorldBuilder
extends RefCounted
## Large-Scale Multi-Biome 3D Imperial Rome Campaign World Builder (206x130 playable, 360x240 skirt; ~5.0x area).
## Generates 10 distinct geographical Italian/Roman regions:
##   1. Tyrrhenian Harbor Coast, 2. Tiber River Valley, 3. Seven Hills & Capitoline Plateau,
##   4. Rolling Tuscan Hills, 5. Alban Crater Lake, 6. Volcanic Vesuvian Ridge,
##   7. Rubicon Frontier Gorge, 8. Northern Apennine Highlands, 9. Latium Farmland,
##   10. Marble Settlement Terraces.
## Places all 13 Roman architectural GLB archetypes, instanced MultiMesh LOD foliage,
## flowing translucent Tiber/Rubicon/Tyrrhenian water, and terrain-hugging Via Appia road.

const Toon := preload("res://scripts/toon_style.gd")
const AssetRegistry := preload("res://scripts/world/campaign_asset_registry.gd")

const WORLD_W := 206.0
const WORLD_D := 130.0
const TERRAIN_W := 360.0
const TERRAIN_D := 240.0
const GRID_COLS := 216
const GRID_ROWS := 152
const GEO_SCALE := 2.236  # sqrt(5): expands playable footprint ~5.02x while keeping monuments & roads real-scale

const TERRAIN_SHADER_PATH := "res://shaders/rome_campaign_terrain.gdshader"
const WATER_SHADER_PATH := "res://shaders/egypt_stage1_nile_water.gdshader"
const SEA_SHADER_PATH := "res://shaders/rome_mediterranean_sea.gdshader"

const REG_TEX_DIR := "res://assets/textures/regional_env/"
const STAGE1_TEX_DIR := "res://assets/textures/environments/egypt_stage1/"
const STAGE1_MODEL_DIR := "res://assets/models/environments/egypt_stage1/"
const ENV_KITS_DIR := "res://assets/models/env_kits/"
const ROME_KIT_DIR := "res://assets/models/env_kits/rome/"

const CRATER_LAKES: Array[Dictionary] = [
	{"name": "AlbanLake", "pos": Vector2(-21.24, 32.42), "radius": 5.5},
	{"name": "TrasimenoBasin", "pos": Vector2(-40.25, -29.07), "radius": 4.9},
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
	var lz := z / GEO_SCALE
	return (4.5 - lz * 0.62 + sin(lz * 0.095 - 0.4) * 5.2) * GEO_SCALE


static func tiber_half_width(z: float) -> float:
	var lz := z / GEO_SCALE
	var mouth_w := smoothstep(6.0, 32.0, lz) * 2.2
	return 3.10 + 0.38 * sin(lz * 0.17) + mouth_w


static func _rubicon_z(x: float) -> float:
	var lx := x / GEO_SCALE
	return (-14.5 + sin(lx * 0.14) * 2.2 + (lx - 18.0) * 0.18) * GEO_SCALE


static func _rubicon_dist(x: float, z: float) -> float:
	if x < 6.0 * GEO_SCALE or x > 38.0 * GEO_SCALE:
		return 99.0
	return absf(z - _rubicon_z(x))


static func _hash2(ix: float, iz: float) -> float:
	var n := sin(ix * 127.1 + iz * 311.7) * 43758.5453123
	return n - floor(n)


static func _vnoise(x: float, z: float) -> float:
	var ix: float = floorf(x)
	var iz: float = floorf(z)
	var fx: float = x - ix
	var fz: float = z - iz
	var ux: float = fx * fx * (3.0 - 2.0 * fx)
	var uz: float = fz * fz * (3.0 - 2.0 * fz)
	var a := _hash2(ix, iz)
	var b := _hash2(ix + 1.0, iz)
	var c := _hash2(ix, iz + 1.0)
	var d := _hash2(ix + 1.0, iz + 1.0)
	return lerpf(lerpf(a, b, ux), lerpf(c, d, ux), uz)


static func _fbm(x: float, z: float) -> float:
	var v := 0.0
	var amp := 0.52
	var freq := 1.0
	for _o in range(3):
		v += amp * _vnoise(x * freq, z * freq)
		var nx := x * 0.80 - z * 0.60
		var nz := x * 0.60 + z * 0.80
		x = nx + 14.3
		z = nz - 8.7
		freq *= 2.05
		amp *= 0.48
	return v


static func _ridged_fbm(x: float, z: float) -> float:
	var v := 0.0
	var amp := 0.58
	var freq := 1.0
	for _o in range(4):
		var r := 1.0 - absf(_vnoise(x * freq, z * freq) * 2.0 - 1.0)
		v += amp * (r * r)
		var nx := x * 0.77 - z * 0.64
		var nz := x * 0.64 + z * 0.77
		x = nx - 12.1
		z = nz + 9.4
		freq *= 2.11
		amp *= 0.46
	return v


static func _ridged_fbm_sharp(x: float, z: float) -> float:
	var v := 0.0
	var amp := 0.60
	var freq := 1.0
	for _o in range(4):
		var r := 1.0 - absf(_vnoise(x * freq, z * freq) * 2.0 - 1.0)
		v += amp * pow(maxf(0.0, r), 2.35)
		var nx := x * 0.81 - z * 0.59
		var nz := x * 0.59 + z * 0.81
		x = nx + 7.3
		z = nz - 11.2
		freq *= 2.17
		amp *= 0.45
	return v


static func _raw_height(x: float, z: float) -> float:
	var lx := x / GEO_SCALE
	var lz := z / GEO_SCALE
	var h := 0.72
	var wx := lx + (_fbm(lx * 0.032, lz * 0.032) - 0.5) * 14.0
	var wz := lz + (_fbm(lx * 0.032 + 19.0, lz * 0.032 - 13.0) - 0.5) * 14.0

	# 1. Irregular organic Apennine / Alpine escarpment (varied peak heights & cols, NO flat mesa ring!)
	var edge_x := maxf(0.0, x / (WORLD_W * 0.54))
	var edge_neg_x := maxf(0.0, (-lx - 42.0) / 36.0)
	var edge_z := absf(z) / (WORLD_D * 0.52)
	var edge_d := maxf(maxf(edge_x, edge_z), edge_neg_x * 0.35)
	var ridge_profile := 0.55 + _ridged_fbm(wx * 0.042 + 2.1, wz * 0.042 - 3.7) * 1.45
	h += smoothstep(0.74, 1.38, edge_d) * (6.8 * ridge_profile)

	# 2. Organic domain-warped Tuscan Hills (NO parallel diagonal wave stripes!)
	var tuscan_w := smoothstep(10.0, -28.0, lx) * smoothstep(-34.0, -4.0, lx)
	var hills := _fbm(wx * 0.055 + 4.2, wz * 0.055 - 1.8) * 2.45 + _ridged_fbm(wx * 0.085, wz * 0.085) * 0.85
	h += (hills - 0.55) * (0.38 + 0.72 * tuscan_w)

	# 3. Northern Apennine Jagged Ridge (sharp sculpted alpine crests & gullies, zero flat mesas)
	var north_ridge := smoothstep(-9.0, -34.0, lz)
	var north_peaks := _ridged_fbm_sharp(wx * 0.062 + 7.4, wz * 0.068 - 5.1) * 11.4 + _ridged_fbm(wx * 0.115 - 3.2, wz * 0.115 + 4.7) * 2.6 + (_fbm(lx * 0.09, lz * 0.09) - 0.35) * 1.5
	h += north_ridge * (1.8 + north_peaks)

	# 4. Elevated Seven Hills & Capitoline / Palatine Plateau (East around lx=[22..40], lz=[-8..10])
	var roma_d := Vector2((lx - 31.5) / 11.0, (lz - 0.5) / 9.5).length()
	var roma_plateau := (1.0 - smoothstep(0.62, 1.24, roma_d)) * 2.55
	roma_plateau += (_fbm(lx * 0.14 + 3.0, lz * 0.14) - 0.35) * 0.95 * (1.0 - smoothstep(0.5, 1.1, roma_d))
	h += roma_plateau

	# 5. Volcanic Vesuvian / Alban Cone with radial gullies & caldera
	var vx := (lx - 14.0) / 8.5
	var vz := (lz - 19.0) / 7.5
	var vesuv_d := Vector2(vx, vz).length()
	var v_ang := atan2(vz, vx)
	var gullies := 0.88 + 0.24 * sin(v_ang * 7.0 + _vnoise(lx * 0.2, lz * 0.2) * 2.2)
	var vesuv := (1.0 - smoothstep(0.28, 1.15, vesuv_d)) * 4.9 * gullies
	if vesuv_d < 0.28:
		vesuv -= (1.0 - vesuv_d / 0.28) * 1.30
	h += vesuv

	# 6. Rubicon Frontier Gorge
	var rd := _rubicon_dist(x, z)
	if rd < 5.6:
		var r_cut := (1.0 - smoothstep(1.0, 5.6, rd)) * 1.75
		h -= r_cut
		if rd < 1.9:
			h = lerpf(h, -0.88, 1.0 - smoothstep(0.6, 1.9, rd))

	# 7. Sweeping Tiber River Valley & Channel
	var tx := tiber_center_x(z)
	var thw := tiber_half_width(z)
	var tdist := absf(x - tx)
	var valley := (1.0 - smoothstep(thw, thw + 11.0, tdist)) * 0.76
	h -= valley
	if tdist < thw + 1.5:
		var chan := 1.0 - smoothstep(thw * 0.45, thw + 1.5, tdist)
		h = lerpf(h, -1.65, chan)

	# 8. Western Tyrrhenian Sea & Ostia Harbor Bay (lx < -36.0)
	if lx < -34.5:
		var bay_indent := 3.8 * exp(-pow((lz - 1.5) / 8.5, 2.0))
		var sea_t := smoothstep(-34.5 + bay_indent, -46.5 + bay_indent, lx)
		h = lerpf(h, -1.95, sea_t)

	# 9. Crater Lakes (Alban Lake & Trasimeno)
	for lk in CRATER_LAKES:
		var lp: Vector2 = lk["pos"]
		var lrad: float = float(lk["radius"])
		var ld := Vector2(x - lp.x, z - lp.y).length()
		if ld < lrad + 6.2:
			var rim_w := 1.0 - smoothstep(lrad * 0.65, lrad + 6.2, ld)
			h = lerpf(h, 0.42, rim_w * 0.55)
		if ld < lrad:
			var bowl := 1.0 - smoothstep(lrad * 0.35, lrad, ld)
			h = lerpf(h, -0.78, bowl)

	return h


static func sample_height(x: float, z: float, landmark_pts: Array[Vector3] = []) -> float:
	var h := _raw_height(x, z)
	var tdist := absf(x - tiber_center_x(z))
	var thw := tiber_half_width(z)
	if tdist < thw + 1.5:
		return h
	for p in landmark_pts:
		var d := Vector2(x - p.x, z - p.z).length()
		if d < 7.2:
			var pad_w := (1.0 - smoothstep(3.2, 7.2, d)) * smoothstep(thw + 1.5, thw + 3.6, tdist)
			var target_y := maxf(0.36, p.y)
			h = lerpf(h, target_y, pad_w)
	return h


static func sample_biome_color(x: float, z: float, y: float) -> Color:
	var lx := x / GEO_SCALE
	var lz := z / GEO_SCALE
	var tdist := absf(x - tiber_center_x(z))
	var thw := tiber_half_width(z)

	# R: Tuscan emerald grass, valley meadows & lakeside pastures
	var grass := clampf(1.0 - smoothstep(2.2, 4.6, y), 0.15, 0.96)
	var tiber_lush := clampf(1.0 - smoothstep(thw + 0.8, thw + 14.0, tdist), 0.0, 1.0)
	grass = clampf(maxf(grass, tiber_lush * 0.95), 0.0, 1.0)

	# G: Roma Seven Hills civic travertine plaza ONLY (ZERO travertine on northern Apennine mountains!)
	var roma_d := Vector2((lx - 31.5) / 10.5, (lz - 1.5) / 9.0).length()
	var travertine := 0.0
	if lz > -10.0 and y < 2.8:
		travertine = (1.0 - smoothstep(0.45, 1.05, roma_d)) * 0.85

	# B: Natural fractured Apennine limestone mountains & volcanic Vesuvian basalt
	var rock := smoothstep(2.2, 4.6, y) * 1.0
	var apennine_n := smoothstep(-10.0, -22.0, lz) * smoothstep(1.3, 3.0, y)
	rock = maxf(rock, apennine_n * 0.96)
	var vesuv_d := Vector2((lx - 14.0) / 8.5, (lz - 19.0) / 7.5).length()
	rock = maxf(rock, (1.0 - smoothstep(0.35, 1.05, vesuv_d)) * 0.88)

	# A: Wet Tiber silt, Rubicon riverbanks & Tyrrhenian coastal sand
	var wet := clampf(1.0 - smoothstep(-0.35, 0.52, y), 0.0, 1.0)
	var rd := _rubicon_dist(x, z)
	if rd < 4.6:
		wet = maxf(wet, (1.0 - smoothstep(0.8, 4.6, rd)) * 0.78)

	return Color(grass, clampf(travertine, 0.0, 1.0), clampf(rock, 0.0, 1.0), wet)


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
	var water_meshes := _build_roman_waters(era_root, anim_water, pts)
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
	for sx in range(-94, 95, 8):
		for sz in range(-54, 55, 8):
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
		"building_pts": building_pts,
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
	# Avoid self-shadow acne stripes on smooth ridged hills; objects/buildings/trees cast crisp directional shadows!
	terrain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	terrain.mesh = st.commit()

	var tmat := ShaderMaterial.new()
	if ResourceLoader.exists(TERRAIN_SHADER_PATH):
		tmat.shader = load(TERRAIN_SHADER_PATH)
	tmat.set_shader_parameter("tex_grass", Toon.tex(REG_TEX_DIR + "rome_tuscan_grass_albedo.png"))
	tmat.set_shader_parameter("norm_grass", Toon.tex(REG_TEX_DIR + "rome_tuscan_grass_normal.png"))
	tmat.set_shader_parameter("tex_travertine", Toon.tex(REG_TEX_DIR + "rome_travertine_albedo.png"))
	tmat.set_shader_parameter("norm_travertine", Toon.tex(REG_TEX_DIR + "rome_travertine_normal.png"))
	tmat.set_shader_parameter("tex_rock", Toon.tex("res://assets/textures/terrain/rome_apennine_rock_albedo.png"))
	tmat.set_shader_parameter("norm_rock", Toon.tex("res://assets/textures/terrain/rome_apennine_rock_normal.png"))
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


static func _build_roman_waters(era_root: Node3D, anim_water: Array[Node3D], pts: Array[Vector3] = []) -> Array[MeshInstance3D]:
	var wmat := _make_water_mat()
	var out: Array[MeshInstance3D] = []

	# 1. Flowing Tiber River Ribbon
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 120
	var z_min := -TERRAIN_D * 0.46
	var z_max := TERRAIN_D * 0.46
	var u_steps := [-1.0, -0.5, 0.0, 0.5, 1.0]
	for i in range(segs):
		var z0 := lerpf(z_min, z_max, float(i) / float(segs))
		var z1 := lerpf(z_min, z_max, float(i + 1) / float(segs))
		var x0 := tiber_center_x(z0)
		var x1 := tiber_center_x(z1)
		var hw0 := tiber_half_width(z0) + 1.05
		var hw1 := tiber_half_width(z1) + 1.05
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
	for i in range(48):
		var x0 := lerpf(6.0 * GEO_SCALE, 38.0 * GEO_SCALE, float(i) / 48.0)
		var x1 := lerpf(6.0 * GEO_SCALE, 38.0 * GEO_SCALE, float(i + 1) / 48.0)
		var rz0 := _rubicon_z(x0)
		var rz1 := _rubicon_z(x1)
		var hw := 2.2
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

	# 2. Living Western Tyrrhenian Sea Bay (64x84 subdivided coastal mesh sampling real terrain depth)
	var sst := SurfaceTool.new()
	sst.begin(Mesh.PRIMITIVE_TRIANGLES)
	var x_sea_min := -TERRAIN_W * 0.5
	var x_sea_max := -26.0 * GEO_SCALE
	var sea_cols := 64
	var sea_rows := 84
	for ri in range(sea_rows):
		var v0 := float(ri) / float(sea_rows)
		var v1 := float(ri + 1) / float(sea_rows)
		var z0 := lerpf(-TERRAIN_D * 0.5, TERRAIN_D * 0.5, v0)
		var z1 := lerpf(-TERRAIN_D * 0.5, TERRAIN_D * 0.5, v1)
		for ci in range(sea_cols):
			var u0 := float(ci) / float(sea_cols)
			var u1 := float(ci + 1) / float(sea_cols)
			var x0 := lerpf(x_sea_min, x_sea_max, u0)
			var x1 := lerpf(x_sea_min, x_sea_max, u1)
			var d00 := clampf((-sample_height(x0, z0, pts)) / 2.2, 0.0, 1.0)
			var d10 := clampf((-sample_height(x1, z0, pts)) / 2.2, 0.0, 1.0)
			var d01 := clampf((-sample_height(x0, z1, pts)) / 2.2, 0.0, 1.0)
			var d11 := clampf((-sample_height(x1, z1, pts)) / 2.2, 0.0, 1.0)
			sst.set_color(Color(d00, 0.0, 0.0)); sst.set_uv(Vector2(u0, v0)); sst.add_vertex(Vector3(x0, 0.0, z0))
			sst.set_color(Color(d10, 0.0, 0.0)); sst.set_uv(Vector2(u1, v0)); sst.add_vertex(Vector3(x1, 0.0, z0))
			sst.set_color(Color(d11, 0.0, 0.0)); sst.set_uv(Vector2(u1, v1)); sst.add_vertex(Vector3(x1, 0.0, z1))
			sst.set_color(Color(d00, 0.0, 0.0)); sst.set_uv(Vector2(u0, v0)); sst.add_vertex(Vector3(x0, 0.0, z0))
			sst.set_color(Color(d11, 0.0, 0.0)); sst.set_uv(Vector2(u1, v1)); sst.add_vertex(Vector3(x1, 0.0, z1))
			sst.set_color(Color(d01, 0.0, 0.0)); sst.set_uv(Vector2(u0, v1)); sst.add_vertex(Vector3(x0, 0.0, z1))
	sst.generate_normals()
	var sea := MeshInstance3D.new()
	sea.name = "TyrrhenianBayWater"
	sea.mesh = sst.commit()
	var sea_mat := ShaderMaterial.new()
	if ResourceLoader.exists(SEA_SHADER_PATH):
		sea_mat.shader = load(SEA_SHADER_PATH)
		sea_mat.set_shader_parameter("sun_dir_world", Vector3(0.58, 0.50, 0.64))
	sea.material_override = sea_mat
	sea.position.y = -0.04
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


static func _sample_terrain_tri_y(x: float, z: float, pts: Array[Vector3]) -> float:
	# Exact barycentric interpolation on the rendered (GRID_COLS x GRID_ROWS) triangle mesh
	# matching _build_terrain_mesh vertex-for-vertex so Via Appia never dips beneath interpolated slopes.
	var u := clampf(x / TERRAIN_W + 0.5, 0.0, 1.0)
	var v := clampf(z / TERRAIN_D + 0.5, 0.0, 1.0)
	var fc := u * float(GRID_COLS)
	var fr := v * float(GRID_ROWS)
	var c0 := clampi(int(floorf(fc)), 0, GRID_COLS - 1)
	var r0 := clampi(int(floorf(fr)), 0, GRID_ROWS - 1)
	var tx := fc - float(c0)
	var tz := fr - float(r0)
	var x0 := (float(c0) / float(GRID_COLS) - 0.5) * TERRAIN_W
	var x1 := (float(c0 + 1) / float(GRID_COLS) - 0.5) * TERRAIN_W
	var z0 := (float(r0) / float(GRID_ROWS) - 0.5) * TERRAIN_D
	var z1 := (float(r0 + 1) / float(GRID_ROWS) - 0.5) * TERRAIN_D
	var y00 := sample_height(x0, z0, pts)
	var y10 := sample_height(x1, z0, pts)
	var y01 := sample_height(x0, z1, pts)
	var y11 := sample_height(x1, z1, pts)
	if tx >= tz:
		return y00 + tx * (y10 - y00) + tz * (y11 - y10)
	return y00 + tz * (y01 - y00) + tx * (y11 - y01)


static func _road_surface_clearance_y(x: float, z: float, pts: Array[Vector3]) -> float:
	# Guarantee clearance over both exact sample_height AND coarse terrain triangle interpolation nearby
	var y_ref := maxf(sample_height(x, z, pts), _sample_terrain_tri_y(x, z, pts))
	var dx := (TERRAIN_W / float(GRID_COLS)) * 0.45
	var dz := (TERRAIN_D / float(GRID_ROWS)) * 0.45
	for ox in [-dx, dx]:
		for oz in [-dz, dz]:
			y_ref = maxf(y_ref, _sample_terrain_tri_y(x + float(ox), z + float(oz), pts))
	return y_ref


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
		var segs := maxi(16, int(a.distance_to(b) * 1.8))
		for s in range(segs + 1):
			var t := float(s) / float(segs)
			var p := _catmull_rom(p_prev, a, b, p_next, t)
			p.y = maxf(0.26, _road_surface_clearance_y(p.x, p.z, pts) + 0.14)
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
		var over_river := absf(p.x - tiber_center_x(p.z)) <= (tiber_half_width(p.z) + 1.15)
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
	var half_w := 0.62
	var curb_w := 0.16
	var skirt_drop := 0.42
	var u_coords := [0.0, 0.14, 0.50, 0.86, 1.0]

	# Build a lookup of exact bridge abutment endpoint indices so roads lock flush to bridge decks
	var bridge_end_idx := {}
	for sp in bridge_spans:
		bridge_end_idx[sp.x] = true
		bridge_end_idx[sp.y] = true

	# Split road into contiguous non-bridge runs (inclusive of bridge endpoints s0/s1)
	var runs: Array = []
	var cur_run: Array[int] = []
	for i in range(all_samples.size() - 1):
		if skip_bridge_seg.has(i):
			if cur_run.size() >= 2:
				runs.append(cur_run)
			cur_run = []
			continue
		if cur_run.is_empty():
			cur_run.append(i)
		cur_run.append(i + 1)
	if cur_run.size() >= 2:
		runs.append(cur_run)

	for run_v in runs:
		var raw_idx: Array[int] = []
		for idx_val in (run_v as Array):
			var gi := int(idx_val)
			if raw_idx.is_empty():
				raw_idx.append(gi)
			else:
				var prev_p := all_samples[raw_idx[raw_idx.size() - 1]]
				var cur_p := all_samples[gi]
				var dist_h := Vector2(cur_p.x - prev_p.x, cur_p.z - prev_p.z).length()
				if dist_h >= 0.12 or bridge_end_idx.has(gi) or gi == int((run_v as Array)[(run_v as Array).size() - 1]):
					raw_idx.append(gi)
		var rcount := raw_idx.size()
		if rcount < 2:
			continue

		# Compute clamped mitered perpendicular vectors and cumulative arc-length UVs
		var miters: Array[Vector3] = []
		var arc_v: Array[float] = []
		miters.resize(rcount)
		arc_v.resize(rcount)
		var cum_len := 0.0
		for k in range(rcount):
			var pk := all_samples[raw_idx[k]]
			if k > 0:
				var pp := all_samples[raw_idx[k - 1]]
				cum_len += Vector2(pk.x - pp.x, pk.z - pp.z).length()
			arc_v[k] = cum_len * 0.42
			var d_in := Vector3.ZERO
			var d_out := Vector3.ZERO
			if k > 0:
				d_in = pk - all_samples[raw_idx[k - 1]]
				d_in.y = 0.0
				if d_in.length_squared() > 0.00001:
					d_in = d_in.normalized()
			if k < rcount - 1:
				d_out = all_samples[raw_idx[k + 1]] - pk
				d_out.y = 0.0
				if d_out.length_squared() > 0.00001:
					d_out = d_out.normalized()
			var tang := d_in + d_out
			if tang.length_squared() < 0.0001:
				tang = d_out if d_out.length_squared() > 0.0001 else (d_in if d_in.length_squared() > 0.0001 else Vector3.RIGHT)
			tang = tang.normalized()
			var base_perp := Vector3(-tang.z, 0.0, tang.x)
			var m_scale := 1.0
			if d_in.length_squared() > 0.0001 and d_out.length_squared() > 0.0001:
				var p_in_v := Vector3(-d_in.z, 0.0, d_in.x)
				var cos_half := maxf(0.55, absf(base_perp.dot(p_in_v)))
				m_scale = clampf(1.0 / cos_half, 1.0, 1.65)
			miters[k] = base_perp * m_scale

		# Precompute 5 terrain-conforming cross-section vertices per sample (ls, lc, cc, rc, rs)
		var rows_v: Array = []
		rows_v.resize(rcount)
		for k in range(rcount):
			var gi := raw_idx[k]
			var pc := all_samples[gi]
			var mp := miters[k]
			var is_abut := bridge_end_idx.has(gi)
			var p_lc := pc - mp * half_w
			var p_rc := pc + mp * half_w
			var p_ls := pc - mp * (half_w + curb_w)
			var p_rs := pc + mp * (half_w + curb_w)
			var p_cc := pc
			if is_abut:
				p_lc.y = pc.y
				p_cc.y = pc.y + 0.01
				p_rc.y = pc.y
				p_ls.y = pc.y - skirt_drop
				p_rs.y = pc.y - skirt_drop
			else:
				var h_cc := _road_surface_clearance_y(p_cc.x, p_cc.z, pts)
				var h_lc := _road_surface_clearance_y(p_lc.x, p_lc.z, pts)
				var h_rc := _road_surface_clearance_y(p_rc.x, p_rc.z, pts)
				var h_ls := sample_height(p_ls.x, p_ls.z, pts)
				var h_rs := sample_height(p_rs.x, p_rs.z, pts)
				var base_edge := lerpf(h_cc, maxf(h_lc, h_rc), 0.45)
				var crest_y := maxf(h_cc, base_edge)
				p_cc.y = maxf(0.26, crest_y + 0.14)
				p_lc.y = maxf(0.24, maxf(h_lc, base_edge - 0.22) + 0.105)
				p_rc.y = maxf(0.24, maxf(h_rc, base_edge - 0.22) + 0.105)
				p_ls.y = minf(h_ls, _sample_terrain_tri_y(p_ls.x, p_ls.z, pts)) - skirt_drop
				p_rs.y = minf(h_rs, _sample_terrain_tri_y(p_rs.x, p_rs.z, pts)) - skirt_drop
			rows_v[k] = [p_ls, p_lc, p_cc, p_rc, p_rs]

		# Emit shared continuous CW (+Y normal) strips across all 4 cross-section quads
		for k in range(rcount - 1):
			var r0: Array = rows_v[k]
			var r1: Array = rows_v[k + 1]
			var v0 := arc_v[k]
			var v1 := arc_v[k + 1]
			for s_idx in range(4):
				var u0 := float(u_coords[s_idx])
				var u1 := float(u_coords[s_idx + 1])
				var a0: Vector3 = r0[s_idx]
				var b0: Vector3 = r0[s_idx + 1]
				var a1: Vector3 = r1[s_idx]
				var b1: Vector3 = r1[s_idx + 1]
				# Darken outer curb skirt faces (s_idx 0 & 3) so hillside embankments blend like weathered stone, never bright white walls
				var c_a0 := Color(0.46, 0.44, 0.40) if s_idx == 0 else Color(0.95, 0.94, 0.92)
				var c_b0 := Color(0.46, 0.44, 0.40) if s_idx == 3 else Color(0.95, 0.94, 0.92)
				st.set_color(c_a0); st.set_uv(Vector2(u0, v0)); st.add_vertex(a0)
				st.set_color(c_b0); st.set_uv(Vector2(u1, v1)); st.add_vertex(b1)
				st.set_color(c_b0); st.set_uv(Vector2(u1, v0)); st.add_vertex(b0)
				st.set_color(c_a0); st.set_uv(Vector2(u0, v0)); st.add_vertex(a0)
				st.set_color(c_a0); st.set_uv(Vector2(u0, v1)); st.add_vertex(a1)
				st.set_color(c_b0); st.set_uv(Vector2(u1, v1)); st.add_vertex(b1)

	# Terrain-conforming circular Roman plaza aprons beneath encounter waypoints
	var apron_r := 1.15
	var apron_segs := 16
	for wp in pts:
		var cw_h := _road_surface_clearance_y(wp.x, wp.z, pts)
		var cw := Vector3(wp.x, maxf(0.26, cw_h + 0.145), wp.z)
		for ai in range(apron_segs):
			var ang0 := float(ai) * TAU / float(apron_segs)
			var ang1 := float(ai + 1) * TAU / float(apron_segs)
			var ex0 := wp.x + cos(ang0) * apron_r
			var ez0 := wp.z + sin(ang0) * apron_r
			var ex1 := wp.x + cos(ang1) * apron_r
			var ez1 := wp.z + sin(ang1) * apron_r
			var e0 := Vector3(ex0, maxf(0.24, _road_surface_clearance_y(ex0, ez0, pts) + 0.105), ez0)
			var e1 := Vector3(ex1, maxf(0.24, _road_surface_clearance_y(ex1, ez1, pts) + 0.105), ez1)
			st.set_uv(Vector2(0.50, 0.50)); st.add_vertex(cw)
			st.set_uv(Vector2(0.50 + cos(ang1) * 0.30, 0.50 + sin(ang1) * 0.30)); st.add_vertex(e1)
			st.set_uv(Vector2(0.50 + cos(ang0) * 0.30, 0.50 + sin(ang0) * 0.30)); st.add_vertex(e0)

	st.generate_normals()
	var road_mi := MeshInstance3D.new()
	road_mi.name = "RomeViaAppiaRoad"
	road_mi.mesh = st.commit()
	var rmat := StandardMaterial3D.new()
	var cobble_alb := Toon.tex(REG_TEX_DIR + "rome_via_appia_cobble_albedo.png")
	var cobble_nrm := Toon.tex(REG_TEX_DIR + "rome_via_appia_cobble_normal.png")
	if cobble_alb != null:
		rmat.albedo_texture = cobble_alb
	else:
		rmat.albedo_texture = Toon.tex(REG_TEX_DIR + "rome_travertine_albedo.png")
	if cobble_nrm != null:
		rmat.normal_enabled = true
		rmat.normal_texture = cobble_nrm
		rmat.normal_scale = 1.15
	rmat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	rmat.albedo_color = Color(0.92, 0.90, 0.86)
	rmat.vertex_color_use_as_albedo = true
	rmat.uv1_scale = Vector3.ONE
	rmat.roughness = 0.84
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

	# Phase 3 deliberate Roman composition: EXACTLY 10 intentional buildings
	# (8 primary Via Appia progression landmarks + 2 distinct optional side-branch landmarks, ZERO duplicates!)
	var tiber_br_z := 2.0
	var tiber_br_x := tiber_center_x(tiber_br_z)
	var curated := [
		# Primary Highway (7 distinct land landmarks oriented toward Via Appia / civic plazas / harbor;
		# the Tiber river crossing itself is rendered by RegionalRiverBridgeBuilder's CompletedBridge — no duplicate floating kit!)
		# Positions scaled by GEO_SCALE (2.236x) for the 206x130 footprint while keeping monument scales human-accurate.
		{"kit": "rome_harbor_port", "pos": Vector2(-32.8 * GEO_SCALE, 2.2 * GEO_SCALE), "rot": 1.57, "sc": 1.24, "half_ext": 2.0},
		{"kit": "rome_insulae_market", "pos": Vector2(-29.2 * GEO_SCALE, 4.2 * GEO_SCALE), "rot": 2.85, "sc": 1.08, "half_ext": 1.6},
		{"kit": "rome_tuscan_villa", "pos": Vector2(-18.6 * GEO_SCALE, 5.4 * GEO_SCALE), "rot": 3.10, "sc": 1.14, "half_ext": 1.8},
		{"kit": "rome_colosseum_arena", "pos": Vector2(-8.2 * GEO_SCALE, 8.2 * GEO_SCALE), "rot": 2.60, "sc": 1.32, "half_ext": 2.6},
		{"kit": "rome_aqueduct_span", "pos": Vector2(17.2 * GEO_SCALE, 2.8 * GEO_SCALE), "rot": -0.30, "sc": 1.18, "half_ext": 2.4},
		{"kit": "rome_castrum_fort", "pos": Vector2(20.6 * GEO_SCALE, -9.2 * GEO_SCALE), "rot": -0.62, "sc": 1.18, "half_ext": 2.4},
		{"kit": "rome_capitoline_temple", "pos": Vector2(34.6 * GEO_SCALE, 1.8 * GEO_SCALE), "rot": -1.57, "sc": 1.30, "half_ext": 2.2},
		# Optional Side-Branch Stations (2 distinct secondary landmarks oriented toward main road spurs)
		{"kit": "rome_pantheon_rotunda", "pos": Vector2(-17.8 * GEO_SCALE, -5.8 * GEO_SCALE), "rot": 3.26, "sc": 1.14, "half_ext": 2.0},
		{"kit": "rome_thermae_baths", "pos": Vector2(10.6 * GEO_SCALE, 5.6 * GEO_SCALE), "rot": 2.35, "sc": 1.14, "half_ext": 2.0},
	]

	for item in curated:
		var p2: Vector2 = item["pos"]
		var on_water := bool(item.get("on_water", false))
		if not on_water and not _is_clear_of(p2.x, p2.y, pts, 3.0):
			var nudged := p2 + Vector2(0.0, 4.0)
			if _is_clear_of(nudged.x, nudged.y, pts, 3.0):
				p2 = nudged
			else:
				nudged = p2 + Vector2(0.0, -4.0)
				if _is_clear_of(nudged.x, nudged.y, pts, 3.0):
					p2 = nudged
				else:
					continue
		var hy := 0.06 if on_water else sample_height(p2.x, p2.y, pts)
		if not on_water and item.has("half_ext"):
			var he := float(item["half_ext"])
			for ox in [-he, he]:
				for oz in [-he, he]:
					hy = minf(hy, sample_height(p2.x + ox, p2.y + oz, pts))
		if not on_water and hy < 0.06 and String(item["kit"]) != "rome_harbor_port":
			hy = maxf(0.18, hy)
		var sc_v := float(item["sc"])
		var y_bias := -0.02 if String(item["kit"]) == "rome_harbor_port" else -0.04
		var pos3 := Vector3(p2.x, hy + y_bias, p2.y)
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
						var rock_alb := Toon.tex("res://assets/textures/terrain/rome_apennine_rock_albedo.png")
						var rock_nrm := Toon.tex("res://assets/textures/terrain/rome_apennine_rock_normal.png")
						if rock_alb != null:
							fmat.albedo_texture = rock_alb
						fmat.albedo_color = Color(0.84, 0.80, 0.74)
						if rock_nrm != null:
							fmat.normal_enabled = true
							fmat.normal_texture = rock_nrm
							fmat.normal_scale = 0.85
						fmat.roughness = 0.86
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
	var pine_xforms: Array[Transform3D] = []
	var laurel_xforms: Array[Transform3D] = []
	var grass_xforms: Array[Transform3D] = []
	var crag_xforms: Array[Transform3D] = []
	var reed_xforms: Array[Transform3D] = []

	var is_site_clear := func(x: float, z: float, pad: float) -> bool:
		if not _is_clear_of(x, z, pts, pad) or not _is_clear_of(x, z, building_pts, pad):
			return false
		var tdist := absf(x - tiber_center_x(z))
		if tdist < tiber_half_width(z) + 2.0:
			return false
		if _rubicon_dist(x, z) < 2.2:
			return false
		for lk in CRATER_LAKES:
			if Vector2(x, z).distance_to(lk["pos"] as Vector2) < float(lk["radius"]) + 0.8:
				return false
		return true

	# Slender Tuscan Cypresses along hillsides, villas, and road corridors
	for _i in range(480):
		var px := rng.randf_range(-30.0 * GEO_SCALE, 42.0 * GEO_SCALE)
		var pz := rng.randf_range(-22.0 * GEO_SCALE, 22.0 * GEO_SCALE)
		if not is_site_clear.call(px, pz, 4.2):
			continue
		var hy := sample_height(px, pz, pts)
		if hy < 0.35 or hy > 3.6:
			continue
		var sc := rng.randf_range(0.62, 1.04)
		cypress_xforms.append(Transform3D(Basis().rotated(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc, sc * rng.randf_range(0.95, 1.25), sc)), Vector3(px, hy - 0.06, pz)))

	# Mediterranean Olive Groves
	for _i in range(320):
		var ox := rng.randf_range(-30.0 * GEO_SCALE, 40.0 * GEO_SCALE)
		var oz := rng.randf_range(-21.0 * GEO_SCALE, 21.0 * GEO_SCALE)
		if not is_site_clear.call(ox, oz, 4.2):
			continue
		var hy := sample_height(ox, oz, pts)
		if hy < 0.35 or hy > 2.8:
			continue
		var sc := rng.randf_range(0.54, 0.88)
		olive_xforms.append(Transform3D(Basis().rotated(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * sc), Vector3(ox, hy - 0.06, oz)))

	# Umbrella Stone Pines
	for _i in range(180):
		var sx := rng.randf_range(-28.0 * GEO_SCALE, 40.0 * GEO_SCALE)
		var sz := rng.randf_range(-21.0 * GEO_SCALE, 21.0 * GEO_SCALE)
		if not is_site_clear.call(sx, sz, 4.4):
			continue
		var hy := sample_height(sx, sz, pts)
		if hy < 0.40 or hy > 3.0:
			continue
		var sc := rng.randf_range(0.65, 1.06)
		pine_xforms.append(Transform3D(Basis().rotated(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * sc), Vector3(sx, hy - 0.06, sz)))

	# Sweet Bay Laurel framing hillsides & forum approaches
	for _i in range(180):
		var lx := rng.randf_range(-28.0 * GEO_SCALE, 38.0 * GEO_SCALE)
		var lz := rng.randf_range(-20.0 * GEO_SCALE, 20.0 * GEO_SCALE)
		if not is_site_clear.call(lx, lz, 4.0):
			continue
		var hy := sample_height(lx, lz, pts)
		if hy < 0.30 or hy > 2.6:
			continue
		var sc := rng.randf_range(0.58, 0.94)
		laurel_xforms.append(Transform3D(Basis().rotated(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * sc), Vector3(lx, hy - 0.05, lz)))

	# Dense clustered 3D Mediterranean grass tufts
	var g_centers: Array[Vector2] = []
	for _gi in range(36):
		g_centers.append(Vector2(rng.randf_range(-28.0 * GEO_SCALE, 38.0 * GEO_SCALE), rng.randf_range(-19.0 * GEO_SCALE, 19.0 * GEO_SCALE)))
	for _i in range(600):
		var cc: Vector2 = g_centers[rng.randi() % g_centers.size()]
		var ang := rng.randf() * TAU
		var rad := rng.randf_range(0.6, 8.2)
		var gx := cc.x + cos(ang) * rad
		var gz := cc.y + sin(ang) * rad
		if not is_site_clear.call(gx, gz, 2.4):
			continue
		var hy := sample_height(gx, gz, pts)
		if hy < 0.14 or hy > 2.3:
			continue
		var sc := rng.randf_range(0.68, 1.32)
		grass_xforms.append(Transform3D(Basis().rotated(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc, sc * rng.randf_range(0.82, 1.28), sc)), Vector3(gx, hy - 0.03, gz)))
		if grass_xforms.size() >= 360:
			break

	# Apennine & Vesuvian Limestone Crags
	for _i in range(220):
		var cx := rng.randf_range(-34.0 * GEO_SCALE, 44.0 * GEO_SCALE)
		var cz := rng.randf_range(-25.0 * GEO_SCALE, 25.0 * GEO_SCALE)
		if not _is_clear_of(cx, cz, pts, 4.2) or not _is_clear_of(cx, cz, building_pts, 4.2):
			continue
		var hy := sample_height(cx, cz, pts)
		if hy < 2.2:
			continue
		var sc := rng.randf_range(0.56, 0.98)
		crag_xforms.append(Transform3D(Basis().rotated(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * sc), Vector3(cx, hy - 0.12, cz)))

	# Tiber, Rubicon & Crater Lake Shoreline Reeds
	for _i in range(480):
		var rx := rng.randf_range(-30.0 * GEO_SCALE, 40.0 * GEO_SCALE)
		var rz := rng.randf_range(-24.0 * GEO_SCALE, 24.0 * GEO_SCALE)
		var hy := sample_height(rx, rz, pts)
		if hy < -0.14 or hy > 0.34:
			continue
		var sc := rng.randf_range(0.48, 0.84)
		reed_xforms.append(Transform3D(Basis().rotated(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * sc), Vector3(rx, hy - 0.04, rz)))

	# Split static trunks + textured live-wind canopies via CampaignAssetRegistry (zero flat color blobs!)
	var tree_specs := [
		["Cypress", "res://assets/campaigns/rim/environment/trees/tree_italian_cypress.glb", cypress_xforms, 185.0],
		["OliveGroves", "res://assets/campaigns/rim/environment/trees/tree_olive_gnarled.glb", olive_xforms, 180.0],
		["StonePine", "res://assets/campaigns/rim/environment/trees/tree_stone_pine.glb", pine_xforms, 185.0],
		["BayLaurel", "res://assets/campaigns/rim/environment/trees/tree_sweet_bay_laurel.glb", laurel_xforms, 165.0],
	]
	for spec in tree_specs:
		var lbl: String = spec[0]
		var gpath: String = spec[1]
		var xfs: Array[Transform3D] = spec[2]
		var vend: float = spec[3]
		var parts := AssetRegistry.build_split_multimesh_parts(gpath, "rim", 1.0, false)
		if parts.get("static_mesh") != null:
			_spawn_lod_multimesh(era_root, "Rome%sTrunk_MM" % lbl, parts["static_mesh"] as Mesh, xfs, 0.0, vend)
		if parts.get("wind_mesh") != null:
			_spawn_lod_multimesh(era_root, "Rome%sCanopy_MM" % lbl, parts["wind_mesh"] as Mesh, xfs, 0.0, vend)

	var grass_parts := AssetRegistry.build_split_multimesh_parts("res://assets/campaigns/rim/environment/vegetation/veg_grass_tuft.glb", "rim", 1.25, true)
	if grass_parts.get("wind_mesh") != null:
		_spawn_lod_multimesh(era_root, "RomeGrassTufts_MM", grass_parts["wind_mesh"] as Mesh, grass_xforms, 0.0, 110.0)

	var crag_m := _extract_merged_mesh("res://assets/campaigns/rim/environment/rocks/rock_cluster_c.glb", "crag")
	var reeds_parts := AssetRegistry.build_split_multimesh_parts("res://assets/campaigns/rim/environment/vegetation/veg_reeds_tall.glb", "rim", 1.35, true)

	_spawn_lod_multimesh(era_root, "RomeApennineCrags_MM", crag_m, crag_xforms, 0.0, 240.0)
	if reeds_parts.get("wind_mesh") != null:
		_spawn_lod_multimesh(era_root, "RomeShoreReeds_MM", reeds_parts["wind_mesh"] as Mesh, reed_xforms, 0.0, 105.0)

	return {
		"cypress": cypress_xforms.size(),
		"olives": olive_xforms.size(),
		"pines": pine_xforms.size(),
		"laurels": laurel_xforms.size(),
		"grass": grass_xforms.size(),
		"crags": crag_xforms.size(),
		"reeds": reed_xforms.size(),
	}


static func _add_faceted_rock_block(st: SurfaceTool, center: Vector3, half_ext: Vector3, yaw: float, tilt: float, top_taper: float, col: Color, seed_off: float = 0.0) -> void:
	# 9-sided sharp crested Apennine limestone ridge peak with continuous world-projected UVs (zero vertical seams!)
	var sides := 9
	var b_rot := Basis().rotated(Vector3.UP, yaw).rotated(Vector3.RIGHT, tilt)
	var bot_pts: Array[Vector3] = []
	var mid_pts: Array[Vector3] = []
	var top_pts: Array[Vector3] = []
	for k in range(sides):
		var a := float(k) * TAU / float(sides)
		var jitter := 0.78 + 0.38 * absf(sin(float(k) * 2.37 + yaw * 1.9 + seed_off))
		var ridge_spur := 1.0 + 0.22 * cos(float(k) * 3.0 + seed_off * 1.7)
		var rx := cos(a) * half_ext.x * jitter * ridge_spur
		var rz := sin(a) * half_ext.z * jitter
		bot_pts.append(center + b_rot * Vector3(rx, -half_ext.y, rz))
		var mid_t := lerpf(1.0, top_taper, 0.44)
		var mid_j := 0.88 + 0.20 * sin(float(k) * 3.1 + seed_off)
		mid_pts.append(center + b_rot * Vector3(rx * mid_t * mid_j, half_ext.y * 0.04, rz * mid_t))
		top_pts.append(center + b_rot * Vector3(rx * top_taper, half_ext.y * (0.76 + 0.16 * absf(sin(float(k) * 1.7 + seed_off))), rz * top_taper))
	var top_c := center + b_rot * Vector3(half_ext.x * 0.14 * sin(seed_off), half_ext.y * 0.96, half_ext.z * 0.08 * cos(seed_off))
	var uv_sc := 0.075
	var emit_tri := func(p0: Vector3, p1: Vector3, p2: Vector3, c0: Color, c1: Color, c2: Color) -> void:
		var fn := (p1 - p0).cross(p2 - p0).normalized()
		var ax := absf(fn.x); var ay := absf(fn.y); var az := absf(fn.z)
		var proj := func(p: Vector3) -> Vector2:
			if ax >= ay and ax >= az:
				return Vector2(p.z, p.y) * uv_sc
			elif az >= ax and az >= ay:
				return Vector2(p.x, p.y) * uv_sc
			return Vector2(p.x, p.z) * uv_sc
		st.set_color(c0); st.set_uv(proj.call(p0)); st.add_vertex(p0)
		st.set_color(c1); st.set_uv(proj.call(p1)); st.add_vertex(p1)
		st.set_color(c2); st.set_uv(proj.call(p2)); st.add_vertex(p2)
	var c_base := col * 0.78
	var c_mid := col * 0.96
	var c_upper := col * 1.08
	var c_crest := col.lerp(Color(0.84, 0.83, 0.80), 0.34)
	for k in range(sides):
		var k1 := (k + 1) % sides
		emit_tri.call(bot_pts[k], bot_pts[k1], mid_pts[k1], c_base, c_base, c_mid)
		emit_tri.call(bot_pts[k], mid_pts[k1], mid_pts[k], c_base, c_mid, c_mid)
		emit_tri.call(mid_pts[k], mid_pts[k1], top_pts[k1], c_mid, c_mid, c_upper)
		emit_tri.call(mid_pts[k], top_pts[k1], top_pts[k], c_mid, c_upper, c_upper)
		emit_tri.call(top_pts[k], top_pts[k1], top_c, c_upper, c_upper, c_crest)


static func _build_distant_roman_mountains(era_root: Node3D, pts: Array[Vector3], rng: RandomNumberGenerator) -> void:
	## Monumental 2-row layered 360-degree Apennine limestone perimeter mountain range.
	## Uses crisp 1024px seamless Apennine limestone strata (NO Egyptian orange mesas!)
	## and sharp pyramidal alpine ridge silhouettes with deep rooted skirts.
	var build_massif := func(kind: int) -> ArrayMesh:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var olive_foothill := Color(0.32, 0.37, 0.25)
		var apennine_limestone := Color(0.62, 0.61, 0.58)
		var slate_crest := Color(0.42, 0.43, 0.44)
		var coastal_stone := Color(0.66, 0.64, 0.59)
		if kind == 0:
			# Broad Apennine crested limestone massif: olive foothills + craggy shoulders + sculpted ridge crest
			_add_faceted_rock_block(st, Vector3(0.0, 0.2, 0.0), Vector3(14.5, 4.4, 8.6), 0.12, 0.01, 0.36, olive_foothill, 1.1)
			_add_faceted_rock_block(st, Vector3(-6.4, 2.0, 0.8), Vector3(9.4, 5.2, 6.4), 0.68, -0.04, 0.28, apennine_limestone, 2.7)
			_add_faceted_rock_block(st, Vector3(6.6, 1.8, -0.9), Vector3(9.2, 4.8, 6.4), -0.42, 0.05, 0.30, apennine_limestone * 0.94, 4.3)
			_add_faceted_rock_block(st, Vector3(0.4, 3.8, -0.3), Vector3(8.2, 5.8, 5.8), 0.28, 0.02, 0.22, slate_crest.lerp(apennine_limestone, 0.48), 6.1)
		elif kind == 1:
			# Broad Tyrrhenian limestone coastal headland / layered sea-cliff ridge (no flat mesa, no sharp spike!)
			_add_faceted_rock_block(st, Vector3(0.0, 0.0, 0.0), Vector3(14.8, 4.2, 8.2), 0.22, 0.0, 0.42, olive_foothill * 1.05, 3.2)
			_add_faceted_rock_block(st, Vector3(-1.6, 2.2, -0.4), Vector3(11.0, 4.8, 6.6), 0.52, 0.02, 0.32, coastal_stone, 5.4)
			_add_faceted_rock_block(st, Vector3(3.0, 3.6, 0.2), Vector3(7.6, 4.0, 5.2), -0.28, 0.0, 0.26, apennine_limestone * 1.04, 7.8)
		else:
			# Broad Apennine / dolomite twin-shoulder ridge spine
			_add_faceted_rock_block(st, Vector3(0.0, 0.4, 0.0), Vector3(14.2, 4.6, 8.4), -0.18, 0.02, 0.36, apennine_limestone * 0.84, 2.1)
			_add_faceted_rock_block(st, Vector3(-4.6, 3.2, 0.5), Vector3(8.8, 6.0, 6.0), 0.62, -0.03, 0.22, slate_crest.lerp(apennine_limestone, 0.38), 4.9)
			_add_faceted_rock_block(st, Vector3(5.0, 2.8, -0.7), Vector3(8.2, 5.2, 5.6), -0.55, 0.04, 0.26, slate_crest.lerp(apennine_limestone, 0.52), 8.3)
		st.generate_normals()
		var m := st.commit()
		if m != null and m.get_surface_count() > 0:
			var rmat := StandardMaterial3D.new()
			rmat.vertex_color_use_as_albedo = true
			rmat.albedo_texture = Toon.tex("res://assets/textures/terrain/rome_apennine_rock_albedo.png")
			rmat.normal_enabled = true
			rmat.normal_texture = Toon.tex("res://assets/textures/terrain/rome_apennine_rock_normal.png")
			rmat.normal_scale = 1.05
			rmat.roughness = 0.92
			rmat.metallic_specular = 0.06
			rmat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			rmat.uv1_scale = Vector3.ONE
			m.surface_set_material(0, rmat)
		return m

	var apennine_xfs: Array[Transform3D] = []
	var headland_xfs: Array[Transform3D] = []
	var volcanic_xfs: Array[Transform3D] = []
	var wall_slots: Array[Dictionary] = []

	var tiber_north_x := tiber_center_x(-TERRAIN_D * 0.46)
	var tiber_south_x := tiber_center_x(TERRAIN_D * 0.46)

	# North border: Apennine highlands & northern Tiber headwaters gorge seal (z edge = -120)
	for ni in range(26):
		var nx_w := lerpf(-212.0, 212.0, float(ni) / 25.0) + rng.randf_range(-4.0, 4.0)
		var near_n_tiber := absf(nx_w - tiber_north_x) < 28.0
		var nz_inner := rng.randf_range(-124.0, -106.0) if near_n_tiber else rng.randf_range(-116.0, -98.0)
		wall_slots.append({"x": nx_w, "z": nz_inner, "kind": 0 if (ni % 3 != 2) else 2, "yaw": rng.randf_range(-0.35, 0.35), "row": 0})
		var nz_outer := rng.randf_range(-164.0, -138.0)
		wall_slots.append({"x": nx_w + rng.randf_range(-5.5, 5.5), "z": nz_outer, "kind": 2 if (ni % 2 == 0) else 0, "yaw": rng.randf_range(-0.42, 0.42), "row": 1})
	# Extra flanking Apennine gorge cliffs framing northern Tiber source
	for ci in range(4):
		var side_n := -1.0 if ci < 2 else 1.0
		var k_n := float(ci % 2)
		wall_slots.append({
			"x": tiber_north_x + side_n * (20.0 + k_n * 16.0) + rng.randf_range(-3.0, 3.0),
			"z": -126.0 - k_n * 18.0 + rng.randf_range(-3.5, 3.5),
			"kind": 0,
			"yaw": side_n * 0.45 + rng.randf_range(-0.18, 0.18),
			"row": 1,
		})

	# South border: Vesuvian / Alban ridge + SW Tyrrhenian Tiber mouth coastal headlands (z edge = +120)
	for si in range(26):
		var sx_w := lerpf(-212.0, 212.0, float(si) / 25.0) + rng.randf_range(-4.0, 4.0)
		var near_s_tiber := absf(sx_w - tiber_south_x) < 32.0
		var sz_inner := rng.randf_range(108.0, 124.0) if near_s_tiber else rng.randf_range(98.0, 116.0)
		var s_kind := 1 if (near_s_tiber or sx_w < -52.0) else (2 if (si % 3 == 1) else 0)
		wall_slots.append({"x": sx_w, "z": sz_inner, "kind": s_kind, "yaw": rng.randf_range(-0.35, 0.35), "row": 0})
		var sz_outer := rng.randf_range(138.0, 168.0)
		wall_slots.append({"x": sx_w + rng.randf_range(-5.5, 5.5), "z": sz_outer, "kind": 1 if sx_w < -44.0 else (si % 3), "yaw": rng.randf_range(-0.42, 0.42), "row": 1})
	# Extra coastal limestone sea-cliffs framing SW Tiber exit toward Tyrrhenian horizon haze
	for ci in range(4):
		var side_s := -1.0 if ci < 2 else 1.0
		var k_s := float(ci % 2)
		wall_slots.append({
			"x": tiber_south_x + side_s * (22.0 + k_s * 18.0) + rng.randf_range(-3.0, 3.0),
			"z": 122.0 + k_s * 16.0 + rng.randf_range(-3.5, 3.5),
			"kind": 1,
			"yaw": -side_s * 0.42 + rng.randf_range(-0.18, 0.18),
			"row": 0 if k_s == 0.0 else 1,
		})

	# East border: Towering Apennine / Sabini wall behind Seven Hills (x edge = +180)
	for ei in range(18):
		var ez_w := lerpf(-138.0, 138.0, float(ei) / 17.0) + rng.randf_range(-4.0, 4.0)
		var ex_inner := rng.randf_range(154.0, 178.0)
		wall_slots.append({"x": ex_inner, "z": ez_w, "kind": 0 if (ei % 2 == 0) else 2, "yaw": PI * 0.5 + rng.randf_range(-0.35, 0.35), "row": 0})
		var ex_outer := rng.randf_range(192.0, 226.0)
		wall_slots.append({"x": ex_outer, "z": ez_w + rng.randf_range(-5.5, 5.5), "kind": 2 if (ei % 2 == 0) else 0, "yaw": PI * 0.5 + rng.randf_range(-0.42, 0.42), "row": 1})

	# West border: Distant Tyrrhenian coastal limestone headlands & island sea-cliffs (x edge = -180)
	for wi in range(18):
		var wz_w := lerpf(-138.0, 138.0, float(wi) / 17.0) + rng.randf_range(-4.0, 4.0)
		var wx_inner := rng.randf_range(-178.0, -154.0)
		wall_slots.append({"x": wx_inner, "z": wz_w, "kind": 1, "yaw": PI * 0.5 + rng.randf_range(-0.35, 0.35), "row": 0})
		var wx_outer := rng.randf_range(-226.0, -192.0)
		wall_slots.append({"x": wx_outer, "z": wz_w + rng.randf_range(-5.5, 5.5), "kind": 1 if (wi % 3 != 0) else 0, "yaw": PI * 0.5 + rng.randf_range(-0.42, 0.42), "row": 1})

	for ws in wall_slots:
		var mx := float(ws["x"])
		var mz := float(ws["z"])
		if not _is_clear_of(mx, mz, pts, 24.0):
			continue
		var hy := sample_height(mx, mz, pts)
		var is_outer := int(ws.get("row", 0)) == 1
		var is_west_bay := mx < -144.0 and absf(mz) < 40.0
		var y_mul := 0.72 if is_west_bay else 1.0
		var sc := Vector3(
			rng.randf_range(2.30, 3.10) if is_outer else rng.randf_range(1.80, 2.45),
			(rng.randf_range(1.85, 2.55) if is_outer else rng.randf_range(1.45, 1.98)) * y_mul,
			rng.randf_range(2.20, 2.95) if is_outer else rng.randf_range(1.75, 2.35)
		)
		# Rooted skirt (hy - 6.0) guarantees zero floating mountain bases even over sea/river beds
		var xf := Transform3D(Basis().rotated(Vector3.UP, float(ws["yaw"])).scaled(sc), Vector3(mx, hy - 6.0, mz))
		var k := int(ws["kind"])
		if k == 0:
			apennine_xfs.append(xf)
		elif k == 1:
			headland_xfs.append(xf)
		else:
			volcanic_xfs.append(xf)

	_spawn_lod_multimesh(era_root, "RomeDistantApennines_MM", build_massif.call(0), apennine_xfs, 0.0, 780.0)
	_spawn_lod_multimesh(era_root, "RomeDistantHeadlands_MM", build_massif.call(1), headland_xfs, 0.0, 780.0)
	_spawn_lod_multimesh(era_root, "RomeDistantVolcanic_MM", build_massif.call(2), volcanic_xfs, 0.0, 780.0)


static func _build_horizon_clouds(era_root: Node3D, anim_fog: Array[Node3D]) -> void:
	var cloud_m := _extract_merged_mesh(STAGE1_MODEL_DIR + "egypt_cloud_bank.glb")
	if cloud_m == null:
		return
	var cmat := ShaderMaterial.new()
	var sh_p := "res://shaders/egypt_stage1_cloud.gdshader"
	if ResourceLoader.exists(sh_p):
		cmat.shader = load(sh_p)
		cmat.set_shader_parameter("col_lit", Color(1.0, 0.96, 0.88, 1.0))
		cmat.set_shader_parameter("col_shadow", Color(0.68, 0.74, 0.84, 1.0))
		cmat.set_shader_parameter("sun_dir_world", Vector3(0.58, 0.50, 0.64))
		cmat.set_shader_parameter("opacity", 0.34)
	var rng := RandomNumberGenerator.new()
	rng.seed = 60909
	# 22 varied sunlit clouds arranged cleanly along the outer horizon rim & distant northern sky
	# so zero cloud polygon edges ever slice between the strategic camera and the map!
	for ci in range(22):
		var mi := MeshInstance3D.new()
		mi.name = "RomeHorizonCloud_%d" % ci
		mi.mesh = cloud_m
		mi.material_override = cmat
		if ci < 14:
			var a := float(ci) * TAU / 14.0 + rng.randf_range(-0.14, 0.14)
			mi.position = Vector3(cos(a) * rng.randf_range(132.0, 168.0), rng.randf_range(24.0, 34.0), sin(a) * rng.randf_range(88.0, 118.0))
			mi.rotation.y = -a
			var sc_h := rng.randf_range(4.2, 6.4)
			mi.scale = Vector3(sc_h * 1.25, sc_h * 0.52, sc_h * 0.95)
		else:
			mi.position = Vector3(rng.randf_range(-155.0, 155.0), rng.randf_range(28.0, 40.0), rng.randf_range(-120.0, -72.0))
			mi.rotation.y = rng.randf_range(0.0, TAU)
			var sc_s := rng.randf_range(4.0, 6.0)
			mi.scale = Vector3(sc_s * 1.35, sc_s * 0.44, sc_s * 1.05)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.set_meta("wind_vel", rng.randf_range(0.65, 1.35))
		mi.set_meta("wrap_min_x", -170.0)
		mi.set_meta("wrap_max_x", 170.0)
		era_root.add_child(mi)
		anim_fog.append(mi)
