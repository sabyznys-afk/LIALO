class_name GlobalWorldGlobe3D
extends Control
## LIALO 3D Global World Globe (Phase 1).
## Renders an OpenGL 3.3 stylized Woodcut Renaissance 3D Earth inside a SubViewport,
## with interactive orbital camera, chronological golden arc routes, 3D surface beacons,
## unprojected 2D HUD era pins, and full compatibility with GlobalCampaignAtlas2D.

const LialoTheme := preload("res://scripts/ui/lialo_theme.gd")
const LialoCatalog := preload("res://scripts/lialo_catalog.gd")
const CampaignEncounterAtlas := preload("res://scripts/campaign/campaign_encounter_atlas.gd")
const UiMotion := preload("res://scripts/ui/ui_motion.gd")
const LialoI18n := preload("res://scripts/core/lialo_i18n.gd")
const LialoIcons := preload("res://scripts/ui/lialo_icons.gd")
const Toon := preload("res://scripts/toon_style.gd")
const GeographicLocator := preload("res://scripts/world/geographic_locator.gd")

const SHADER_EARTH_PATH := "res://shaders/globe_earth.gdshader"
const SHADER_ATMOS_PATH := "res://shaders/globe_atmosphere.gdshader"
const SHADER_CLOUDS_PATH := "res://shaders/globe_clouds.gdshader"
const GLOBE_ALBEDO_TEX_PATH := "res://assets/maps/globe_woodcut_albedo.png"
const GLOBE_MASK_TEX_PATH := "res://assets/maps/globe_woodcut_mask.png"

const GLOBE_RADIUS: float = 2.2
const CLOUDS_RADIUS: float = 2.26
const ATMOS_RADIUS: float = 2.34
const CAM_DIST_MIN: float = 3.6
const CAM_DIST_MAX: float = 8.2
const CAM_DIST_DEFAULT: float = 5.6

signal era_selected(era_id: String)
signal era_enter_requested(era_id: String)
signal back_to_lobby_requested()
signal deck_requested()
signal shop_requested()
signal codex_requested()

var _lang: String = "en"
var _prof: Dictionary = {}
var _era_ids: Array[String] = []
var _selected_idx: int = 0
var _hovered_idx: int = -1
var _anim_t: float = 0.0
var _era_focus_blend: Array[float] = []
var _entering_era_id: String = ""
var _entry_bloom_alpha: float = 0.0
var _entry_tween: Tween = null

# 3D Scene & Orbital Camera
var _viewport_container: SubViewportContainer
var _viewport: SubViewport
var _world_root: Node3D
var _camera: Camera3D
var _sun_light: DirectionalLight3D
var _rim_light: OmniLight3D
var _earth_mesh_inst: MeshInstance3D
var _earth_mat: ShaderMaterial
var _clouds_mesh_inst: MeshInstance3D
var _clouds_mat: ShaderMaterial
var _atmos_mesh_inst: MeshInstance3D
var _atmos_mat: ShaderMaterial
var _route_mesh_inst: MeshInstance3D
var _route_imm: ImmediateMesh
var _beacons_mm: MultiMeshInstance3D
var _beacon_tips_mm: MultiMeshInstance3D
var _armillary_root: Node3D
var _stars_mm: MultiMeshInstance3D

var _cam_yaw: float = 0.45
var _cam_pitch: float = 0.55
var _cam_dist: float = CAM_DIST_DEFAULT
var _cam_yaw_target: float = 0.45
var _cam_pitch_target: float = 0.55
var _cam_dist_target: float = CAM_DIST_DEFAULT
var _dragging: bool = false
var _travel_cam_override: bool = false
var _travel_cam_pos: Vector3 = Vector3.ZERO
var _travel_look_target: Vector3 = Vector3.ZERO
var _gpu_prewarmed: bool = false

# 2D Projected Pins & HUD
var _pins_canvas: Control
var _era_btns: Array[Button] = []
var _era_pin_visible: Array[bool] = []
var _era_pin_alpha: Array[float] = []
var _era_pin_screen: Array[Vector2] = []
var _era_pin_label_offset: Array[Vector2] = []
var _era_thumb_cache: Dictionary = {}
var _lock_icon_tex: Texture2D = null

var _top_title_lbl: Label
var _gold_seals_lbl: Label
var _lobby_btn: Button
var _deck_btn: Button
var _shop_btn: Button
var _codex_btn: Button

var _dossier_panel: PanelContainer
var _dossier_act_lbl: Label
var _dossier_title_lbl: Label
var _dossier_progress_lbl: Label
var _dossier_desc_lbl: Label
var _enter_era_btn: Button
var _bloom_rect: ColorRect


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_era_ids = GeographicLocator.get_all_region_ids()
	for _i in range(_era_ids.size()):
		_era_focus_blend.append(0.0)
		_era_pin_visible.append(true)
		_era_pin_alpha.append(1.0)
		_era_pin_screen.append(Vector2.ZERO)
		_era_pin_label_offset.append(Vector2.ZERO)
	_preload_era_thumbs()
	_build_3d_globe()
	_build_hud()


func _preload_era_thumbs() -> void:
	_lock_icon_tex = LialoIcons.get_icon("lock")
	for eid in _era_ids:
		var sp := GeographicLocator.get_region_spec(eid)
		var mp := str(sp.get("medallion_path", ""))
		var tp := str(sp.get("tex_path", ""))
		var tex := Toon.tex(mp)
		if tex == null:
			tex = Toon.tex(tp)
		if tex != null:
			_era_thumb_cache[eid] = tex


func _build_3d_globe() -> void:
	_viewport_container = SubViewportContainer.new()
	_viewport_container.name = "GlobeViewportContainer"
	_viewport_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_viewport_container.stretch = true
	_viewport_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_viewport_container)

	_viewport = SubViewport.new()
	_viewport.name = "GlobeSubViewport"
	_viewport.own_world_3d = true
	_viewport.msaa_3d = SubViewport.MSAA_2X
	_viewport.positional_shadow_atlas_size = 0
	_viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	_viewport.size = Vector2i(1366, 768)
	_viewport_container.add_child(_viewport)

	_world_root = Node3D.new()
	_world_root.name = "GlobeWorldRoot"
	_viewport.add_child(_world_root)

	# Cosmic dark-walnut WorldEnvironment (GL Compatibility safe)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.055, 0.042, 0.032, 1.0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.32, 0.27, 0.21, 1.0)
	env.ambient_light_energy = 0.65
	var we := WorldEnvironment.new()
	we.name = "GlobeEnvironment"
	we.environment = env
	_world_root.add_child(we)

	# Camera
	_camera = Camera3D.new()
	_camera.name = "GlobeCamera3D"
	_camera.fov = 38.0
	_camera.near = 0.1
	_camera.far = 80.0
	_world_root.add_child(_camera)

	# Lights (<= 2 lights total, well within OpenGL 3.3 <= 7 limit)
	_sun_light = DirectionalLight3D.new()
	_sun_light.name = "GlobeSunLight"
	_sun_light.light_color = Color(1.0, 0.91, 0.74)
	_sun_light.light_energy = 1.45
	_sun_light.shadow_enabled = false
	_sun_light.look_at_from_position(Vector3(5.5, 4.5, 7.0), Vector3.ZERO, Vector3.UP)
	_world_root.add_child(_sun_light)

	_rim_light = OmniLight3D.new()
	_rim_light.name = "GlobeRimLight"
	_rim_light.light_color = Color(0.45, 0.68, 0.88)
	_rim_light.light_energy = 0.75
	_rim_light.omni_range = 18.0
	_rim_light.position = Vector3(-5.5, -2.5, -4.5)
	_world_root.add_child(_rim_light)

	# Starfield backdrop (batched MultiMeshInstance3D)
	_build_starfield()

	# Earth Sphere (72x36 segments, radius 2.2)
	var earth_sphere := SphereMesh.new()
	earth_sphere.radius = GLOBE_RADIUS
	earth_sphere.height = GLOBE_RADIUS * 2.0
	earth_sphere.radial_segments = 72
	earth_sphere.rings = 36
	_earth_mat = ShaderMaterial.new()
	_earth_mat.shader = load(SHADER_EARTH_PATH)
	var albedo_tex := Toon.tex(GLOBE_ALBEDO_TEX_PATH)
	if albedo_tex != null:
		_earth_mat.set_shader_parameter("albedo_tex", albedo_tex)
	var mask_tex := Toon.tex(GLOBE_MASK_TEX_PATH)
	if mask_tex != null:
		_earth_mat.set_shader_parameter("mask_tex", mask_tex)
	_earth_mat.set_shader_parameter("sun_dir", Vector3(0.55, 0.45, 0.70).normalized())
	_earth_mesh_inst = MeshInstance3D.new()
	_earth_mesh_inst.name = "EarthSphere"
	_earth_mesh_inst.mesh = earth_sphere
	_earth_mesh_inst.material_override = _earth_mat
	_world_root.add_child(_earth_mesh_inst)

	# Cloud Shell (radius 2.26) — clears gently around the 5 destination markers
	var cloud_sphere := SphereMesh.new()
	cloud_sphere.radius = CLOUDS_RADIUS
	cloud_sphere.height = CLOUDS_RADIUS * 2.0
	cloud_sphere.radial_segments = 48
	cloud_sphere.rings = 24
	_clouds_mat = ShaderMaterial.new()
	_clouds_mat.shader = load(SHADER_CLOUDS_PATH)
	_clouds_mat.set_shader_parameter("cloud_opacity", 0.22)
	for di in range(mini(5, _era_ids.size())):
		var d_dir := GeographicLocator.get_region_vec3(_era_ids[di], 1.0).normalized()
		_clouds_mat.set_shader_parameter("dest_dir_%d" % di, d_dir)
	_clouds_mesh_inst = MeshInstance3D.new()
	_clouds_mesh_inst.name = "CloudsShell"
	_clouds_mesh_inst.mesh = cloud_sphere
	_clouds_mesh_inst.material_override = _clouds_mat
	_world_root.add_child(_clouds_mesh_inst)

	# Atmosphere Fresnel Rim Shell (radius 2.34)
	var atmos_sphere := SphereMesh.new()
	atmos_sphere.radius = ATMOS_RADIUS
	atmos_sphere.height = ATMOS_RADIUS * 2.0
	atmos_sphere.radial_segments = 48
	atmos_sphere.rings = 24
	_atmos_mat = ShaderMaterial.new()
	_atmos_mat.shader = load(SHADER_ATMOS_PATH)
	_atmos_mesh_inst = MeshInstance3D.new()
	_atmos_mesh_inst.name = "AtmosphereShell"
	_atmos_mesh_inst.mesh = atmos_sphere
	_atmos_mesh_inst.material_override = _atmos_mat
	_world_root.add_child(_atmos_mesh_inst)

	# Renaissance Brass Armillary Meridian Cradle
	_build_armillary_cradle()

	# Chronological Golden Arc Routes (Tapered Ribbon ImmediateMesh)
	_route_imm = ImmediateMesh.new()
	var route_mat := StandardMaterial3D.new()
	route_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	route_mat.vertex_color_use_as_albedo = true
	route_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	route_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_route_mesh_inst = MeshInstance3D.new()
	_route_mesh_inst.name = "ChronologyArcRoutes"
	_route_mesh_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_route_mesh_inst.mesh = _route_imm
	_route_mesh_inst.material_override = route_mat
	_world_root.add_child(_route_mesh_inst)

	# 3D Surface Beacon Markers (batched MultiMeshInstance3D)
	_build_surface_beacons()
	_update_camera_transform()


func _build_armillary_cradle() -> void:
	_armillary_root = Node3D.new()
	_armillary_root.name = "BrassArmillaryCradle"
	_world_root.add_child(_armillary_root)

	var brass_mat := StandardMaterial3D.new()
	brass_mat.albedo_color = Color(0.68, 0.50, 0.22)
	brass_mat.metallic = 0.78
	brass_mat.roughness = 0.34

	var bronze_mat := StandardMaterial3D.new()
	bronze_mat.albedo_color = Color(0.46, 0.34, 0.16)
	bronze_mat.metallic = 0.70
	bronze_mat.roughness = 0.42

	# Outer Meridian Ring (vertical around North-South poles)
	var meridian := TorusMesh.new()
	meridian.inner_radius = GLOBE_RADIUS + 0.28
	meridian.outer_radius = GLOBE_RADIUS + 0.34
	meridian.rings = 64
	meridian.ring_segments = 12
	var mer_inst := MeshInstance3D.new()
	mer_inst.name = "ArmillaryMeridianRing"
	mer_inst.mesh = meridian
	mer_inst.material_override = brass_mat
	mer_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mer_inst.rotation_degrees = Vector3(90.0, -28.0, 0.0)
	_armillary_root.add_child(mer_inst)

	# Horizon Brass Ring (equatorial oblique astrolabe ring)
	var horizon := TorusMesh.new()
	horizon.inner_radius = GLOBE_RADIUS + 0.37
	horizon.outer_radius = GLOBE_RADIUS + 0.42
	horizon.rings = 64
	horizon.ring_segments = 12
	var hor_inst := MeshInstance3D.new()
	hor_inst.name = "ArmillaryHorizonRing"
	hor_inst.mesh = horizon
	hor_inst.material_override = bronze_mat
	hor_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hor_inst.rotation_degrees = Vector3(12.0, 0.0, -8.0)
	_armillary_root.add_child(hor_inst)


func _build_starfield() -> void:
	var star_count := 160
	var star_mesh := SphereMesh.new()
	star_mesh.radius = 0.035
	star_mesh.height = 0.07
	star_mesh.radial_segments = 6
	star_mesh.rings = 4
	var star_mat := StandardMaterial3D.new()
	star_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	star_mat.vertex_color_use_as_albedo = true

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = star_mesh
	mm.instance_count = star_count

	var rng := RandomNumberGenerator.new()
	rng.seed = 13579
	for i in range(star_count):
		var lat := rng.randf_range(-85.0, 85.0)
		var lon := rng.randf_range(-180.0, 180.0)
		var dist := rng.randf_range(16.0, 28.0)
		var pos := GeographicLocator.lat_lon_to_vec3(lat, lon, dist)
		var sc := rng.randf_range(0.55, 1.35)
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * sc), pos))
		var warm := rng.randf_range(0.75, 1.0)
		mm.set_instance_color(i, Color(1.0, 0.90 * warm, 0.68 * warm, 0.85))

	_stars_mm = MultiMeshInstance3D.new()
	_stars_mm.name = "CosmicStarfield"
	_stars_mm.multimesh = mm
	_stars_mm.material_override = star_mat
	_world_root.add_child(_stars_mm)


func _build_surface_beacons() -> void:
	# Tapered brass compass finial bases
	var finial := CylinderMesh.new()
	finial.top_radius = 0.012
	finial.bottom_radius = 0.048
	finial.height = 0.095
	finial.radial_segments = 12
	var b_mat := StandardMaterial3D.new()
	b_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	b_mat.vertex_color_use_as_albedo = true

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = finial
	mm.instance_count = _era_ids.size()

	# Radiant gold pearl tips above each finial
	var tip_sphere := SphereMesh.new()
	tip_sphere.radius = 0.024
	tip_sphere.height = 0.048
	tip_sphere.radial_segments = 10
	tip_sphere.rings = 6
	var tip_mat := StandardMaterial3D.new()
	tip_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tip_mat.vertex_color_use_as_albedo = true

	var tip_mm := MultiMesh.new()
	tip_mm.transform_format = MultiMesh.TRANSFORM_3D
	tip_mm.use_colors = true
	tip_mm.mesh = tip_sphere
	tip_mm.instance_count = _era_ids.size()

	for i in range(_era_ids.size()):
		var eid := _era_ids[i]
		var pos := GeographicLocator.get_region_vec3(eid, GLOBE_RADIUS + 0.028)
		var normal := pos.normalized()
		var basis := GeographicLocator.get_tangent_basis(normal)
		mm.set_instance_transform(i, Transform3D(basis, pos))
		tip_mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, normal * (GLOBE_RADIUS + 0.088)))
		var sp := GeographicLocator.get_region_spec(eid)
		var col: Color = sp.get("accent", LialoTheme.TEXT_GOLD)
		mm.set_instance_color(i, col.lerp(Color(0.84, 0.66, 0.28), 0.35))
		tip_mm.set_instance_color(i, Color(1.0, 0.88, 0.44))

	_beacons_mm = MultiMeshInstance3D.new()
	_beacons_mm.name = "SurfaceBeacons"
	_beacons_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beacons_mm.multimesh = mm
	_beacons_mm.material_override = b_mat
	_world_root.add_child(_beacons_mm)

	_beacon_tips_mm = MultiMeshInstance3D.new()
	_beacon_tips_mm.name = "SurfaceBeaconTips"
	_beacon_tips_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beacon_tips_mm.multimesh = tip_mm
	_beacon_tips_mm.material_override = tip_mat
	_world_root.add_child(_beacon_tips_mm)


func _rebuild_chronology_arcs() -> void:
	if _route_imm == null:
		return
	_route_imm.clear_surfaces()
	if _era_ids.size() < 2:
		return

	var highest_unlocked := 0
	for i in range(_era_ids.size()):
		if LialoCatalog.is_era_unlocked(_prof, _era_ids[i]):
			highest_unlocked = i

	_route_imm.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for seg in range(_era_ids.size() - 1):
		var a := GeographicLocator.get_region_vec3(_era_ids[seg], 1.0)
		var b := GeographicLocator.get_region_vec3(_era_ids[seg + 1], 1.0)
		var seg_unl := (seg < highest_unlocked)
		var col := Color(0.96, 0.78, 0.32, 0.90) if seg_unl else Color(0.62, 0.48, 0.30, 0.42)
		var half_w := 0.015 if seg_unl else 0.010
		var steps := 28
		for st in range(steps):
			if not seg_unl and st % 2 == 1:
				continue
			var t0 := float(st) / float(steps)
			var t1 := float(st + 1) / float(steps)
			var lift0 := sin(t0 * PI) * 0.28
			var lift1 := sin(t1 * PI) * 0.28
			var p0 := GeographicLocator.slerp_surface(a, b, t0, GLOBE_RADIUS + 0.042 + lift0)
			var p1 := GeographicLocator.slerp_surface(a, b, t1, GLOBE_RADIUS + 0.042 + lift1)
			var dir := (p1 - p0)
			if dir.length_squared() < 1e-8:
				continue
			var side0 := p0.normalized().cross(dir.normalized()).normalized() * half_w
			var side1 := p1.normalized().cross(dir.normalized()).normalized() * half_w
			var v0a := p0 - side0
			var v0b := p0 + side0
			var v1a := p1 - side1
			var v1b := p1 + side1
			for v in [v0a, v0b, v1b, v0a, v1b, v1a]:
				_route_imm.surface_set_color(col)
				_route_imm.surface_add_vertex(v)
	_route_imm.surface_end()


func _build_hud() -> void:
	_pins_canvas = Control.new()
	_pins_canvas.name = "GlobePinsCanvas"
	_pins_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pins_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pins_canvas.draw.connect(_draw_pins_canvas)
	add_child(_pins_canvas)

	# 5 Clickable 2D Projected HUD Pins
	for i in range(_era_ids.size()):
		var cap_i := i
		var eid := _era_ids[i]
		var btn := Button.new()
		btn.name = "AtlasEraPin_%s" % eid
		btn.flat = true
		btn.focus_mode = Control.FOCUS_ALL
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
		btn.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
		btn.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
		btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		btn.mouse_entered.connect(func() -> void:
			if _entering_era_id != "":
				return
			_hovered_idx = cap_i
			_focus_era(cap_i, false)
		)
		btn.mouse_exited.connect(func() -> void:
			if _hovered_idx == cap_i:
				_hovered_idx = -1
		)
		btn.pressed.connect(func() -> void:
			if _entering_era_id != "":
				return
			var was_sel := (_selected_idx == cap_i)
			_focus_era(cap_i, true)
			if was_sel:
				_try_enter_selected_era()
		)
		add_child(btn)
		_era_btns.append(btn)

	# Top Bar
	var top_bar := HBoxContainer.new()
	top_bar.anchor_left = 0.0
	top_bar.anchor_right = 1.0
	top_bar.anchor_top = 0.0
	top_bar.anchor_bottom = 0.0
	top_bar.offset_left = 22.0
	top_bar.offset_top = 14.0
	top_bar.offset_right = -22.0
	top_bar.offset_bottom = 60.0
	top_bar.add_theme_constant_override("separation", 12)
	add_child(top_bar)

	_lobby_btn = Button.new()
	_lobby_btn.custom_minimum_size = Vector2(138, 42)
	LialoTheme.apply_button(_lobby_btn, LialoTheme.BORDER_BRONZE, true, 14, 8)
	_lobby_btn.pressed.connect(func() -> void: back_to_lobby_requested.emit())
	top_bar.add_child(_lobby_btn)
	UiMotion.attach_hover_lift(_lobby_btn)

	var title_box := PanelContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.add_theme_stylebox_override("panel", LialoTheme.make_panel_style(LialoTheme.BG_WALNUT, LialoTheme.BORDER_GOLD, 2, 10, 14, 6))
	title_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_child(title_box)

	_top_title_lbl = Label.new()
	_top_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_top_title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	LialoTheme.apply_label(_top_title_lbl, 20, LialoTheme.TEXT_GOLD, true, 2)
	title_box.add_child(_top_title_lbl)

	var pill := PanelContainer.new()
	pill.add_theme_stylebox_override("panel", LialoTheme.make_panel_style(LialoTheme.BG_WALNUT, LialoTheme.BORDER_GOLD, 2, 10, 14, 6))
	top_bar.add_child(pill)
	_gold_seals_lbl = Label.new()
	_gold_seals_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_gold_seals_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	LialoTheme.apply_label(_gold_seals_lbl, 14, LialoTheme.TEXT_GOLD, true, 2)
	pill.add_child(_gold_seals_lbl)

	_deck_btn = Button.new()
	_deck_btn.custom_minimum_size = Vector2(96, 42)
	LialoTheme.apply_button(_deck_btn, LialoTheme.BORDER_GOLD, true, 14, 8)
	_deck_btn.pressed.connect(func() -> void: deck_requested.emit())
	top_bar.add_child(_deck_btn)
	UiMotion.attach_hover_lift(_deck_btn)

	_shop_btn = Button.new()
	_shop_btn.custom_minimum_size = Vector2(96, 42)
	LialoTheme.apply_button(_shop_btn, LialoTheme.BORDER_GOLD_BRIGHT, true, 14, 8)
	_shop_btn.pressed.connect(func() -> void: shop_requested.emit())
	top_bar.add_child(_shop_btn)
	UiMotion.attach_hover_lift(_shop_btn)

	_codex_btn = Button.new()
	_codex_btn.custom_minimum_size = Vector2(104, 42)
	LialoTheme.apply_button(_codex_btn, LialoTheme.BORDER_BRONZE, true, 14, 8)
	_codex_btn.pressed.connect(func() -> void: codex_requested.emit())
	top_bar.add_child(_codex_btn)
	UiMotion.attach_hover_lift(_codex_btn)

	# Compact Elevated Era Dossier (custom_minimum_size.y <= 92, offset_bottom <= -36)
	_dossier_panel = PanelContainer.new()
	_dossier_panel.name = "AtlasEraDossier"
	_dossier_panel.anchor_left = 0.5
	_dossier_panel.anchor_right = 0.5
	_dossier_panel.anchor_top = 1.0
	_dossier_panel.anchor_bottom = 1.0
	_dossier_panel.offset_left = -270.0
	_dossier_panel.offset_right = 270.0
	_dossier_panel.offset_top = -126.0
	_dossier_panel.offset_bottom = -40.0
	_dossier_panel.custom_minimum_size = Vector2(540, 86)
	_dossier_panel.add_theme_stylebox_override("panel", LialoTheme.make_panel_style(Color(0.09, 0.065, 0.045, 0.94), LialoTheme.BORDER_GOLD, 2, 12, 16, 10))
	add_child(_dossier_panel)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 14)
	_dossier_panel.add_child(hb)

	var info_vb := VBoxContainer.new()
	info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	info_vb.add_theme_constant_override("separation", 2)
	hb.add_child(info_vb)

	var hdr_hb := HBoxContainer.new()
	hdr_hb.add_theme_constant_override("separation", 10)
	info_vb.add_child(hdr_hb)

	_dossier_act_lbl = Label.new()
	LialoTheme.apply_label(_dossier_act_lbl, 12, Color(0.95, 0.78, 0.34), true, 2)
	hdr_hb.add_child(_dossier_act_lbl)

	_dossier_progress_lbl = Label.new()
	LialoTheme.apply_label(_dossier_progress_lbl, 12, Color(0.56, 0.92, 0.68), true, 2)
	hdr_hb.add_child(_dossier_progress_lbl)

	_dossier_title_lbl = Label.new()
	LialoTheme.apply_label(_dossier_title_lbl, 19, LialoTheme.TEXT_IVORY, true, 2)
	info_vb.add_child(_dossier_title_lbl)

	_dossier_desc_lbl = Label.new()
	_dossier_desc_lbl.visible = false
	info_vb.add_child(_dossier_desc_lbl)

	var cta_vb := VBoxContainer.new()
	cta_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_child(cta_vb)

	_enter_era_btn = Button.new()
	_enter_era_btn.custom_minimum_size = Vector2(162, 46)
	LialoTheme.apply_button(_enter_era_btn, LialoTheme.BORDER_GOLD_BRIGHT, true, 15, 8)
	_enter_era_btn.pressed.connect(_try_enter_selected_era)
	cta_vb.add_child(_enter_era_btn)
	UiMotion.attach_hover_lift(_enter_era_btn)

	_bloom_rect = ColorRect.new()
	_bloom_rect.name = "EraEntryBloom"
	_bloom_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bloom_rect.color = Color(0.95, 0.82, 0.45, 0.0)
	_bloom_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bloom_rect.visible = false
	add_child(_bloom_rect)


func is_prewarmed() -> bool:
	return _gpu_prewarmed


func prewarm_globe(prof: Dictionary, lang: String = "en", preferred_era_idx: int = -1) -> void:
	_prof = prof
	_lang = lang
	if preferred_era_idx >= 0:
		_selected_idx = clampi(preferred_era_idx, 0, _era_ids.size() - 1)
	else:
		_selected_idx = 0
		var ec: Dictionary = _prof.get("era_cleared", {}) if _prof.get("era_cleared", {}) is Dictionary else {}
		for i in range(_era_ids.size()):
			var eid := _era_ids[i]
			if LialoCatalog.is_era_unlocked(_prof, eid) and not bool(ec.get(eid, false)):
				_selected_idx = i
				break
	for i in range(_era_focus_blend.size()):
		_era_focus_blend[i] = 1.0 if i == _selected_idx else 0.0
	_rebuild_chronology_arcs()
	_refresh_labels()
	_focus_era(_selected_idx, false)
	_cam_yaw = _cam_yaw_target
	_cam_pitch = _cam_pitch_target
	_cam_dist = _cam_dist_target
	_update_camera_transform()
	visible = false
	if DisplayServer.get_name() != "headless" and is_instance_valid(_viewport):
		if is_instance_valid(_viewport_container):
			_viewport_container.stretch = true
		_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	_gpu_prewarmed = true


func open_atlas(prof: Dictionary, lang: String = "en", preferred_era_idx: int = -1) -> void:
	_prof = prof
	_lang = lang
	_entering_era_id = ""
	_entry_bloom_alpha = 0.0
	_travel_cam_override = false
	if _entry_tween != null and _entry_tween.is_valid():
		_entry_tween.kill()
	if is_instance_valid(_bloom_rect):
		_bloom_rect.visible = false

	if preferred_era_idx >= 0:
		_selected_idx = clampi(preferred_era_idx, 0, _era_ids.size() - 1)
	else:
		_selected_idx = 0
		var ec: Dictionary = _prof.get("era_cleared", {}) if _prof.get("era_cleared", {}) is Dictionary else {}
		for i in range(_era_ids.size()):
			var eid := _era_ids[i]
			if LialoCatalog.is_era_unlocked(_prof, eid) and not bool(ec.get(eid, false)):
				_selected_idx = i
				break

	for i in range(_era_focus_blend.size()):
		_era_focus_blend[i] = 1.0 if i == _selected_idx else 0.0

	_rebuild_chronology_arcs()
	_refresh_labels()
	_focus_era(_selected_idx, false)
	if is_instance_valid(_viewport):
		if is_instance_valid(_viewport_container):
			_viewport_container.stretch = true
		_viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	visible = true
	if is_instance_valid(_dossier_panel):
		_dossier_panel.visible = true
		UiMotion.open_panel(self, _dossier_panel)
	_sync_pin_positions()
	if is_instance_valid(_pins_canvas):
		_pins_canvas.queue_redraw()


func close_atlas() -> void:
	visible = false
	_dragging = false
	_travel_cam_override = false
	if is_instance_valid(_viewport):
		_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
		if is_instance_valid(_viewport_container):
			_viewport_container.stretch = false
		_viewport.size = Vector2i(2, 2)


func select_era(era_id: String) -> void:
	var idx := _era_ids.find(era_id)
	if idx >= 0:
		_focus_era(idx, false)


func get_selected_era_id() -> String:
	if _selected_idx >= 0 and _selected_idx < _era_ids.size():
		return _era_ids[_selected_idx]
	return "antika"


func get_destination_world_pos(era_id: String) -> Vector3:
	return GeographicLocator.get_region_vec3(era_id, GLOBE_RADIUS)


func get_camera_3d() -> Camera3D:
	return _camera


func get_camera_pose() -> Dictionary:
	if _camera != null:
		return {
			"pos": _camera.global_position,
			"look_target": _travel_look_target if _travel_cam_override else Vector3.ZERO,
		}
	return {"pos": Vector3(0.0, 1.5, CAM_DIST_DEFAULT), "look_target": Vector3.ZERO}


func set_travel_camera_override(active: bool, cam_pos: Vector3 = Vector3.ZERO, look_target: Vector3 = Vector3.ZERO) -> void:
	_travel_cam_override = active
	_travel_cam_pos = cam_pos
	_travel_look_target = look_target
	if is_instance_valid(_dossier_panel):
		_dossier_panel.visible = not active
	_update_camera_transform()


func apply_shadow_quality(sq: int) -> void:
	if is_instance_valid(_sun_light):
		_sun_light.shadow_enabled = (sq >= 2)


func _refresh_labels() -> void:
	_lobby_btn.text = LialoI18n.tr_text("← LOBBY", "← MENU", _lang)
	_top_title_lbl.text = LialoI18n.tr_text("CHRONICLE OF THE FIVE SEALS — WORLD GLOBE", "KRONIKA PĚTI PEČETÍ — SVĚTOVÝ GLÓBUS", _lang)
	_deck_btn.text = LialoI18n.tr_text("DECK", "BALÍČEK", _lang)
	_shop_btn.text = LialoI18n.tr_text("SHOP", "OBCHOD", _lang)
	_codex_btn.text = LialoI18n.tr_text("CODEX", "KODEX", _lang)
	var total_done := 0
	var seals := 0
	var ec: Dictionary = _prof.get("era_cleared", {}) if _prof.get("era_cleared", {}) is Dictionary else {}
	for eid in _era_ids:
		total_done += CampaignEncounterAtlas.get_era_completion_count(_prof, eid)
		if bool(ec.get(eid, false)):
			seals += 1
	var gold := int(_prof.get("gold", 0))
	_gold_seals_lbl.text = LialoI18n.tr_text("%d Fl  •  %d/5 Seals  •  %d/50", "%d Fl  •  %d/5 Pečetí  •  %d/50", _lang) % [gold, seals, total_done]


func _focus_era(idx: int, emit_sig: bool) -> void:
	if _era_ids.is_empty():
		return
	_selected_idx = clampi(idx, 0, _era_ids.size() - 1)
	var eid := _era_ids[_selected_idx]
	var sp := GeographicLocator.get_region_spec(eid)

	# Align orbital camera to face the selected era's lat/lon
	var lat := float(sp.get("lat", 26.8))
	var lon := float(sp.get("lon", 30.8))
	_cam_yaw_target = deg_to_rad(lon)
	_cam_pitch_target = clampf(deg_to_rad(lat), -1.10, 1.10)
	_cam_dist_target = CAM_DIST_DEFAULT
	if UiMotion.is_reduced_motion():
		_cam_yaw = _cam_yaw_target
		_cam_pitch = _cam_pitch_target
		_cam_dist = _cam_dist_target
		_update_camera_transform()

	if _earth_mat != null:
		var u := (lon + 180.0) / 360.0
		var v := (90.0 - lat) / 180.0
		_earth_mat.set_shader_parameter("highlight_uv", Vector2(u, v))
		_earth_mat.set_shader_parameter("highlight_strength", 1.0)

	var unlocked := LialoCatalog.is_era_unlocked(_prof, eid)
	var ec: Dictionary = _prof.get("era_cleared", {}) if _prof.get("era_cleared", {}) is Dictionary else {}
	var cleared := bool(ec.get(eid, false))
	var done_cnt := CampaignEncounterAtlas.get_era_completion_count(_prof, eid)

	_dossier_act_lbl.text = LialoI18n.tr_text("ACT %s • %s", "AKT %s • %s", _lang) % [str(sp.get("act", "I")), str(sp.get("year", ""))]
	_dossier_title_lbl.text = LialoI18n.tr_field(sp, "title_en", "title_cs", _lang)
	if cleared:
		_dossier_progress_lbl.text = "★ 10/10"
		_dossier_progress_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.34))
	elif unlocked:
		_dossier_progress_lbl.text = "● %d/10" % done_cnt
		_dossier_progress_lbl.add_theme_color_override("font_color", Color(0.56, 0.92, 0.68))
	else:
		_dossier_progress_lbl.text = LialoI18n.tr_text("SEALED", "ZAPEČETĚNO", _lang)
		_dossier_progress_lbl.add_theme_color_override("font_color", Color(0.90, 0.56, 0.44))

	_enter_era_btn.disabled = not unlocked
	_enter_era_btn.text = LialoI18n.tr_text("ENTER ERA ›", "VSTOUPIT DO ÉRY ›", _lang) if unlocked else LialoI18n.tr_text("SEALED", "ZAMČENO", _lang)

	if emit_sig:
		era_selected.emit(eid)
		if is_instance_valid(_dossier_panel):
			UiMotion.pulse_callout(_dossier_panel, Color(1.06, 1.03, 0.95), 1.015)
	_sync_pin_positions()
	if is_instance_valid(_pins_canvas):
		_pins_canvas.queue_redraw()


func _try_enter_selected_era() -> void:
	if _entering_era_id != "" or _travel_cam_override or _era_ids.is_empty():
		return
	var eid := _era_ids[_selected_idx]
	if not LialoCatalog.is_era_unlocked(_prof, eid):
		return
	era_enter_requested.emit(eid)


func _process(delta: float) -> void:
	if not visible:
		return
	var mscale := UiMotion.motion_scale()
	_anim_t += delta * mscale

	if UiMotion.is_reduced_motion():
		_cam_yaw = _cam_yaw_target
		_cam_pitch = _cam_pitch_target
		_cam_dist = _cam_dist_target
		for i in range(_era_focus_blend.size()):
			_era_focus_blend[i] = 1.0 if (i == _selected_idx or i == _hovered_idx) else 0.0
	else:
		# Shortest-angle interpolation for yaw
		var yaw_diff := wrapf(_cam_yaw_target - _cam_yaw, -PI, PI)
		_cam_yaw += yaw_diff * clampf(delta * 5.2, 0.0, 1.0)
		_cam_pitch = lerpf(_cam_pitch, _cam_pitch_target, clampf(delta * 5.2, 0.0, 1.0))
		_cam_dist = lerpf(_cam_dist, _cam_dist_target, clampf(delta * 5.5, 0.0, 1.0))
		for i in range(_era_focus_blend.size()):
			var target_b := 1.0 if (i == _selected_idx or i == _hovered_idx) else 0.0
			_era_focus_blend[i] = lerpf(_era_focus_blend[i], target_b, clampf(delta * 8.0, 0.0, 1.0))

	if _earth_mat != null:
		_earth_mat.set_shader_parameter("time_sec", _anim_t)
	if _clouds_mat != null:
		_clouds_mat.set_shader_parameter("time_sec", _anim_t)
	if _atmos_mat != null:
		_atmos_mat.set_shader_parameter("time_sec", _anim_t)
	if is_instance_valid(_bloom_rect) and _bloom_rect.visible:
		_bloom_rect.color.a = _entry_bloom_alpha

	# Continuous gamepad right-stick orbit & trigger zoom when active
	if not _travel_cam_override and Input.get_connected_joypads().size() > 0:
		var jx := Input.get_joy_axis(0, JOY_AXIS_RIGHT_X)
		var jy := Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)
		if absf(jx) > 0.18:
			_cam_yaw_target -= jx * delta * 1.4
		if absf(jy) > 0.18:
			_cam_pitch_target = clampf(_cam_pitch_target - jy * delta * 1.1, -1.15, 1.15)

	_update_camera_transform()
	_sync_pin_positions()
	if is_instance_valid(_pins_canvas):
		_pins_canvas.queue_redraw()


func _update_camera_transform() -> void:
	if _camera == null:
		return
	if _travel_cam_override:
		_camera.look_at_from_position(_travel_cam_pos, _travel_look_target, Vector3.UP)
	else:
		var pos := GeographicLocator.lat_lon_to_vec3(rad_to_deg(_cam_pitch), rad_to_deg(_cam_yaw), _cam_dist)
		_camera.look_at_from_position(pos, Vector3.ZERO, Vector3.UP)
	var cam_dir := _camera.global_position.normalized()
	if cam_dir.length_squared() > 0.001:
		var cam_right := Vector3.UP.cross(cam_dir)
		if cam_right.length_squared() < 0.0001:
			cam_right = Vector3.RIGHT
		else:
			cam_right = cam_right.normalized()
		var cam_up := cam_dir.cross(cam_right).normalized()
		var key_dir := (cam_dir * 0.72 + cam_right * 0.42 + cam_up * 0.55).normalized()
		if is_instance_valid(_sun_light):
			_sun_light.look_at_from_position(key_dir * 10.0, Vector3.ZERO, Vector3.UP)
		if _earth_mat != null:
			_earth_mat.set_shader_parameter("sun_dir", key_dir)
		if _atmos_mat != null:
			_atmos_mat.set_shader_parameter("sun_dir", key_dir)


func _sync_pin_positions() -> void:
	if _camera == null or _viewport == null:
		return
	var vp_sz := Vector2(_viewport.size)
	if vp_sz.x < 100.0 or vp_sz.y < 100.0:
		vp_sz = size
	if vp_sz.x < 100.0 or vp_sz.y < 100.0:
		return
	var ctrl_sz := size if (size.x >= 100.0 and size.y >= 100.0) else vp_sz
	var scale_xy := ctrl_sz / vp_sz
	var cam_pos := _camera.global_position

	for i in range(_era_ids.size()):
		var world_p := GeographicLocator.get_region_vec3(_era_ids[i], GLOBE_RADIUS + 0.04)
		var pin_normal := world_p.normalized()
		var cam_to_pin := (world_p - cam_pos).normalized()
		var horizon_dot := cam_to_pin.dot(pin_normal)
		var btn := _era_btns[i]
		if _camera.is_position_behind(world_p) or horizon_dot > 0.04:
			_era_pin_visible[i] = false
			_era_pin_alpha[i] = 0.0
			_era_pin_label_offset[i] = Vector2.ZERO
			btn.visible = false
			continue
		var alpha := clampf(remap(horizon_dot, 0.04, -0.22, 0.0, 1.0), 0.0, 1.0)
		var screen_pt := _camera.unproject_position(world_p) * scale_xy
		_era_pin_visible[i] = true
		_era_pin_alpha[i] = alpha
		_era_pin_screen[i] = screen_pt
		_era_pin_label_offset[i] = Vector2.ZERO
		btn.visible = true
		btn.position = screen_pt - Vector2(46.0, 32.0)
		btn.size = Vector2(92.0, 64.0)
		btn.modulate.a = alpha

	# Separate nearby pin nameplates (e.g. Rome & Bohemia) so labels never collide
	_resolve_pin_label_overlaps(ctrl_sz)


func _resolve_pin_label_overlaps(ctrl_sz: Vector2) -> void:
	var vis_indices: Array[int] = []
	for i in range(_era_ids.size()):
		if _era_pin_visible[i] and _era_pin_alpha[i] > 0.05:
			vis_indices.append(i)
	if vis_indices.size() < 2:
		return

	# Sort top-to-bottom so northern pins (e.g., Bohemia) stay above southern ones (Rome)
	vis_indices.sort_custom(func(a: int, b: int) -> bool:
		return _era_pin_screen[a].y < _era_pin_screen[b].y
	)

	var placed_rects: Array[Rect2] = []
	var top_safe := 86.0
	var bot_safe := maxf(240.0, ctrl_sz.y - 148.0)

	for idx_pos in range(vis_indices.size()):
		var i := vis_indices[idx_pos]
		var pt := _era_pin_screen[i]
		# Candidate offsets: default (0,0), north-east, north-west, south-west, south-east, high-north
		var candidates: Array[Vector2] = [
			Vector2.ZERO,
			Vector2(118.0, -56.0),
			Vector2(-118.0, -56.0),
			Vector2(124.0, 52.0),
			Vector2(-124.0, 52.0),
			Vector2(0.0, -92.0),
			Vector2(0.0, 88.0),
		]
		var best_off := Vector2.ZERO
		for cand in candidates:
			var label_y := pt.y + cand.y
			var r_rect: Rect2
			if cand == Vector2.ZERO:
				r_rect = Rect2(pt + Vector2(-95.0, -44.0), Vector2(190.0, 96.0))
			else:
				r_rect = Rect2(pt + cand + Vector2(-95.0, -24.0), Vector2(190.0, 48.0))
			if r_rect.position.y < top_safe or r_rect.end.y > bot_safe:
				continue
			if r_rect.position.x < 12.0 or r_rect.end.x > ctrl_sz.x - 12.0:
				continue
			var hits := false
			for pr in placed_rects:
				if r_rect.intersects(pr):
					hits = true
					break
			# Also avoid covering another pin's medallion circle
			if not hits and cand != Vector2.ZERO:
				for j in vis_indices:
					if j == i:
						continue
					if r_rect.grow(6.0).has_point(_era_pin_screen[j]):
						hits = true
						break
			if not hits:
				best_off = cand
				placed_rects.append(r_rect)
				break
		if best_off == Vector2.ZERO and placed_rects.size() <= idx_pos:
			var fallback_rect := Rect2(pt + Vector2(-95.0, -44.0), Vector2(190.0, 96.0))
			placed_rects.append(fallback_rect)
		_era_pin_label_offset[i] = best_off


func _gui_input(event: InputEvent) -> void:
	if not visible or _travel_cam_override:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT or mb.button_index == MOUSE_BUTTON_RIGHT:
			_dragging = mb.pressed
			accept_event()
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			_cam_dist_target = clampf(_cam_dist_target - 0.45, CAM_DIST_MIN, CAM_DIST_MAX)
			accept_event()
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_cam_dist_target = clampf(_cam_dist_target + 0.45, CAM_DIST_MIN, CAM_DIST_MAX)
			accept_event()
	elif event is InputEventMouseMotion and _dragging:
		var mm := event as InputEventMouseMotion
		_cam_yaw_target -= mm.relative.x * 0.0065
		_cam_pitch_target = clampf(_cam_pitch_target + mm.relative.y * 0.0065, -1.15, 1.15)
		accept_event()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_LEFT or event.keycode == KEY_A or event.is_action_pressed("ui_left"):
			_focus_era((_selected_idx + _era_ids.size() - 1) % _era_ids.size(), true)
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_RIGHT or event.keycode == KEY_D or event.is_action_pressed("ui_right"):
			_focus_era((_selected_idx + 1) % _era_ids.size(), true)
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_UP or event.keycode == KEY_EQUAL or event.keycode == KEY_KP_ADD:
			_cam_dist_target = clampf(_cam_dist_target - 0.55, CAM_DIST_MIN, CAM_DIST_MAX)
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_DOWN or event.keycode == KEY_MINUS or event.keycode == KEY_KP_SUBTRACT:
			_cam_dist_target = clampf(_cam_dist_target + 0.55, CAM_DIST_MIN, CAM_DIST_MAX)
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_ENTER or event.keycode == KEY_SPACE or event.is_action_pressed("ui_accept"):
			_try_enter_selected_era()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_ESCAPE or event.is_action_pressed("ui_cancel"):
			back_to_lobby_requested.emit()
			get_viewport().set_input_as_handled()


func _draw_pins_canvas() -> void:
	var sz := _pins_canvas.size
	if sz.x < 120.0 or sz.y < 120.0:
		return
	var ink := Color(0.071, 0.051, 0.031, 0.90)
	var gold := Color(0.84, 0.66, 0.28, 0.92)
	var gold_bright := Color(1.0, 0.86, 0.42, 0.96)
	var font_disp := LialoTheme.display_font()
	var font_body := LialoTheme.body_font()
	var ec: Dictionary = _prof.get("era_cleared", {}) if _prof.get("era_cleared", {}) is Dictionary else {}

	for i in range(_era_ids.size()):
		if not _era_pin_visible[i]:
			continue
		var a := _era_pin_alpha[i]
		if a <= 0.02:
			continue
		var eid := _era_ids[i]
		var sp := GeographicLocator.get_region_spec(eid)
		var pt := _era_pin_screen[i]
		var unlocked := LialoCatalog.is_era_unlocked(_prof, eid)
		var cleared := bool(ec.get(eid, false))
		var done_cnt := CampaignEncounterAtlas.get_era_completion_count(_prof, eid)
		var is_sel := (i == _selected_idx)
		var focus_b := _era_focus_blend[i]
		var col: Color = sp.get("accent", gold)
		var rad := lerpf(18.0, 23.0, focus_b)

		# Rotating compass halo around selected/hovered/cleared pin
		if focus_b > 0.05 or cleared:
			var rot := 0.0 if UiMotion.is_reduced_motion() else _anim_t * (0.34 if is_sel else 0.14)
			var halo_r := rad + 7.5 + (2.0 * sin(_anim_t * 3.0) if (is_sel and not UiMotion.is_reduced_motion()) else 0.0)
			var h_col := Color(1.0, 0.84, 0.34, 0.78 * maxf(focus_b, 0.45) * a)
			_pins_canvas.draw_arc(pt, halo_r, 0.0, TAU, 36, h_col, 2.0, true)
			for tk in range(8):
				var ta := rot + float(tk) * TAU / 8.0
				_pins_canvas.draw_line(
					pt + Vector2.from_angle(ta) * (halo_r - 2.5),
					pt + Vector2.from_angle(ta) * (halo_r + (5.0 if tk % 2 == 0 else 3.0)),
					h_col, 1.5, true
				)

		# Wax/brass seal base
		_pins_canvas.draw_circle(pt + Vector2(2.0, 4.0), rad + 2.0, Color(0.04, 0.02, 0.01, 0.38 * a))
		_pins_canvas.draw_circle(pt, rad + 2.2, Color(ink.r, ink.g, ink.b, ink.a * a))
		var pin_fill := Color(0.18, 0.12, 0.07, 0.96 * a) if unlocked else Color(0.32, 0.12, 0.10, 0.92 * a)
		if cleared:
			pin_fill = Color(0.24, 0.16, 0.06, 0.98 * a)
		_pins_canvas.draw_circle(pt, rad, pin_fill)

		var rim_col := gold_bright if (is_sel or cleared) else (col.lerp(gold, 0.48) if unlocked else Color(0.56, 0.44, 0.32))
		rim_col.a *= a
		_pins_canvas.draw_arc(pt, rad, 0.0, TAU, 32, rim_col, 2.6 if is_sel else 1.8, true)

		var med_tex: Texture2D = _era_thumb_cache.get(eid, null)
		if not unlocked and _lock_icon_tex != null:
			_pins_canvas.draw_texture_rect(_lock_icon_tex, Rect2(pt - Vector2(8.0, 8.0), Vector2(16.0, 16.0)), false, Color(0.96, 0.84, 0.56, a))
		elif med_tex != null and unlocked:
			var m_rad := rad - 4.0
			_pins_canvas.draw_texture_rect(med_tex, Rect2(pt - Vector2(m_rad, m_rad), Vector2(m_rad * 2.0, m_rad * 2.0)), false, Color(1.0, 1.0, 1.0, a))
		elif font_disp:
			var glyph := "★" if cleared else str(sp.get("act", "I"))
			var g_col := gold_bright if (cleared or is_sel) else Color(0.96, 0.90, 0.72)
			g_col.a *= a
			_pins_canvas.draw_string(font_disp, pt + Vector2(-12.0, 5.5), glyph, HORIZONTAL_ALIGNMENT_CENTER, 24.0, 15, g_col)

		var l_off := _era_pin_label_offset[i]
		var displaced := l_off.length_squared() > 4.0
		var year_str := str(sp.get("year", ""))
		var st_txt := "%s • 10/10" % year_str if cleared else ("%s • %d/10" % [year_str, done_cnt] if unlocked else year_str)
		var label_txt := "%s. %s" % [str(sp.get("act", "I")), LialoI18n.tr_field(sp, "title_en", "title_cs", _lang)]
		var b_w := 108.0
		var r_w := 182.0
		var b_rect: Rect2
		var ribbon_rect: Rect2
		if displaced:
			var anchor_pt := pt + l_off
			_pins_canvas.draw_line(pt, anchor_pt, Color(rim_col.r, rim_col.g, rim_col.b, 0.72 * a), 1.5, true)
			b_rect = Rect2(anchor_pt + Vector2(-b_w * 0.5, -21.0), Vector2(b_w, 18.0))
			ribbon_rect = Rect2(anchor_pt + Vector2(-r_w * 0.5, -1.0), Vector2(r_w, 22.0))
		else:
			b_rect = Rect2(pt + Vector2(-b_w * 0.5, -rad - 23.0), Vector2(b_w, 18.0))
			ribbon_rect = Rect2(pt + Vector2(-r_w * 0.5, rad + 7.0), Vector2(r_w, 22.0))

		if a >= 0.30:
			# Year & Progress Pill
			_pins_canvas.draw_rect(b_rect, Color(0.11, 0.08, 0.05, 0.90 * a), true)
			_pins_canvas.draw_rect(b_rect, rim_col, false, 1.3)
			if font_body:
				var s_col := gold_bright if cleared else Color(0.95, 0.90, 0.78)
				s_col.a *= a
				_pins_canvas.draw_string(font_body, Vector2(b_rect.position.x + 3.0, b_rect.position.y + 13.0), st_txt, HORIZONTAL_ALIGNMENT_CENTER, b_w - 6.0, 10, s_col)

			# Nameplate Ribbon
			_pins_canvas.draw_rect(ribbon_rect, Color(0.10, 0.07, 0.05, 0.92 * a), true)
			_pins_canvas.draw_rect(ribbon_rect, rim_col, false, 1.5)
			if font_disp:
				var t_col := Color(0.99, 0.91, 0.66) if unlocked else Color(0.76, 0.68, 0.56)
				t_col.a *= a
				_pins_canvas.draw_string(font_disp, Vector2(ribbon_rect.position.x + 4.0, ribbon_rect.position.y + 15.0), label_txt, HORIZONTAL_ALIGNMENT_CENTER, r_w - 8.0, 11, t_col)
