class_name EraWagerAnchorBuilder
extends RefCounted
## Builds 13 campaign-specific Blood Oath wager anchor silhouettes for the player's tabletop slot.
## Replaces the generic medieval sword on non-Bohemia eras while preserving exact click/hover
## positioning, sword-skin glow/trail tinting, and zero extra Light3D nodes (OpenGL 3.3 safe).

const Toon := preload("res://scripts/toon_style.gd")

const ERA_ANCHOR_KINDS := {
	"pravek_ua": "bone_spearhead",
	"antika": "bronze_khopesh",
	"rim": "roman_gladius",
	"vikings": "norse_rune_axe",
	"stredovek": "classic_sword",
	"tavern": "classic_sword",
	"act_vi": "classic_sword",
	"inca": "golden_tumi",
	"objavy": "brass_cutlass",
	"samurai": "wakizashi",
	"pacific": "pounamu_patu",
	"england_industrial": "brass_caliper",
	"prohibicia": "syndicate_dagger",
	"japan_1945": "chronometer_hanko",
	"usa_2027": "chrono_key_blade",
}


static func get_anchor_kind(era_id: String) -> String:
	var key := era_id.strip_edges().to_lower()
	return str(ERA_ANCHOR_KINDS.get(key, "classic_sword"))


static func build_anchor(era_id: String, sk: Dictionary) -> Node3D:
	var kind := get_anchor_kind(era_id)
	var root := Node3D.new()
	root.name = "WagerAnchor_" + kind
	root.set_meta("wager_anchor_kind", kind)
	root.set_meta("wager_era_id", era_id.strip_edges().to_lower())

	var glow: Color = sk.get("glow_col", Color.BLACK)
	var trail: Color = sk.get("trail_col", Color(0.95, 0.78, 0.28))
	var blade_col: Color = sk.get("blade_col", Color(0.72, 0.74, 0.78))
	var guard_col: Color = sk.get("guard_col", Color(0.72, 0.56, 0.22))
	var grip_col: Color = sk.get("grip_col", Color(0.30, 0.18, 0.11))

	var steel_m := Toon.pbr(blade_col, "", 0.24, 0.86, Vector2.ONE, glow * 0.30, 1.0)
	var brass_m := Toon.pbr(guard_col, "", 0.30, 0.84, Vector2.ONE, guard_col * 0.12, 1.0)
	var wood_m := Toon.pbr(grip_col, "", 0.76, 0.05)
	var gem_m := Toon.pbr(trail, "", 0.16, 0.32, Vector2.ONE, (glow if glow.v > 0.05 else trail) * 0.65, 1.2)

	match kind:
		"bone_spearhead":
			var bone := Toon.pbr(Color(0.82, 0.76, 0.64), "", 0.78, 0.02)
			var flint := Toon.pbr(Color(0.24, 0.23, 0.26), "", 0.66, 0.08, Vector2.ONE, glow * 0.28, 1.0)
			_add_cyl(root, "Shaft", 0.014, 0.016, 0.42, 8, Vector3(0, 0.016, 0.08), Vector3(90, 0, 0), wood_m)
			_add_cyl(root, "Lashing", 0.022, 0.022, 0.06, 8, Vector3(0, 0.018, -0.10), Vector3(90, 0, 0), bone)
			_add_cyl(root, "FlintTip", 0.004, 0.042, 0.18, 6, Vector3(0, 0.020, -0.22), Vector3(-90, 0, 0), flint)
			_add_box(root, "TallyCharm", Vector3(0.024, 0.014, 0.042), Vector3(0.026, 0.016, 0.16), Vector3(0, 22, 0), gem_m)
		"bronze_khopesh":
			var bronze := Toon.pbr(Color(0.76, 0.56, 0.24), "", 0.30, 0.80, Vector2.ONE, glow * 0.28, 1.0)
			var lapis := Toon.pbr(Color(0.14, 0.32, 0.58), "", 0.36, 0.25, Vector2.ONE, trail * 0.25, 1.0)
			_add_box(root, "Grip", Vector3(0.028, 0.018, 0.14), Vector3(0, 0.016, 0.16), Vector3.ZERO, wood_m)
			_add_box(root, "LowerBlade", Vector3(0.032, 0.010, 0.16), Vector3(0, 0.018, 0.01), Vector3.ZERO, bronze)
			_add_box(root, "SickleCurve", Vector3(0.056, 0.010, 0.24), Vector3(0.024, 0.018, -0.16), Vector3(0, -18, 0), bronze)
			_add_cyl(root, "Cartouche", 0.022, 0.022, 0.016, 12, Vector3(0, 0.022, 0.08), Vector3.ZERO, lapis)
		"roman_gladius":
			var crimson := Toon.pbr(Color(0.56, 0.12, 0.12), "", 0.62, 0.12)
			_add_box(root, "Blade", Vector3(0.052, 0.012, 0.38), Vector3(0, 0.018, -0.09), Vector3.ZERO, steel_m)
			_add_cyl(root, "Tip", 0.004, 0.034, 0.10, 4, Vector3(0, 0.018, -0.33), Vector3(-90, 45, 0), steel_m)
			_add_box(root, "Guard", Vector3(0.096, 0.024, 0.034), Vector3(0, 0.020, 0.10), Vector3.ZERO, brass_m)
			_add_cyl(root, "Hilt", 0.018, 0.018, 0.12, 8, Vector3(0, 0.020, 0.18), Vector3(90, 0, 0), crimson)
			_add_sphere(root, "Pommel", 0.028, 0.032, Vector3(0, 0.020, 0.26), brass_m)
		"norse_rune_axe":
			var rune_m := Toon.pbr(Color(0.36, 0.78, 0.96), "", 0.22, 0.20, Vector2.ONE, Color(0.28, 0.72, 0.92) * 0.95, 1.2)
			_add_cyl(root, "Haft", 0.018, 0.022, 0.50, 8, Vector3(0, 0.020, 0.02), Vector3(90, 0, 0), wood_m)
			_add_box(root, "Collar", Vector3(0.048, 0.036, 0.068), Vector3(0, 0.024, -0.17), Vector3.ZERO, brass_m)
			_add_box(root, "BeardedBit", Vector3(0.145, 0.016, 0.165), Vector3(0.072, 0.024, -0.17), Vector3(0, -10, 0), steel_m)
			_add_box(root, "RuneInlay", Vector3(0.014, 0.020, 0.095), Vector3(0.092, 0.026, -0.17), Vector3(0, 14, 0), rune_m)
			_add_box(root, "ButtCap", Vector3(0.042, 0.032, 0.028), Vector3(0, 0.020, 0.27), Vector3.ZERO, brass_m)
		"golden_tumi":
			var gold_m := Toon.pbr(Color(0.92, 0.72, 0.22), "", 0.24, 0.88, Vector2.ONE, glow * 0.25, 1.0)
			var turq_m := Toon.pbr(Color(0.18, 0.72, 0.66), "", 0.30, 0.18, Vector2.ONE, Color(0.18, 0.68, 0.62) * 0.45, 1.0)
			_add_box(root, "Handle", Vector3(0.042, 0.020, 0.24), Vector3(0, 0.018, 0.06), Vector3.ZERO, gold_m)
			_add_cyl(root, "CrescentBlade", 0.105, 0.105, 0.014, 18, Vector3(0, 0.016, -0.10), Vector3.ZERO, gold_m)
			_add_sphere(root, "SunMedallion", 0.032, 0.022, Vector3(0, 0.028, 0.12), turq_m)
		"brass_cutlass":
			_add_box(root, "CurvedBlade", Vector3(0.042, 0.010, 0.38), Vector3(0.012, 0.018, -0.10), Vector3(0, -8, 0), steel_m)
			_add_box(root, "KnuckleBow", Vector3(0.088, 0.030, 0.115), Vector3(-0.024, 0.022, 0.14), Vector3.ZERO, brass_m)
			_add_cyl(root, "Grip", 0.016, 0.018, 0.12, 8, Vector3(0, 0.020, 0.16), Vector3(90, 0, 0), wood_m)
			_add_sphere(root, "Stud", 0.018, 0.018, Vector3(-0.056, 0.026, 0.14), gem_m)
		"wakizashi":
			var lacquer := Toon.pbr(Color(0.38, 0.06, 0.06), "", 0.26, 0.25)
			var cord := Toon.pbr(Color(0.14, 0.14, 0.16), "", 0.80, 0.04)
			_add_box(root, "Blade", Vector3(0.028, 0.012, 0.38), Vector3(0, 0.020, -0.10), Vector3(0, -3, 0), steel_m)
			_add_cyl(root, "Tsuba", 0.042, 0.042, 0.012, 16, Vector3(0, 0.022, 0.09), Vector3(90, 0, 0), brass_m)
			_add_box(root, "Tsuka", Vector3(0.024, 0.016, 0.15), Vector3(0, 0.020, 0.17), Vector3.ZERO, cord)
			_add_box(root, "StandRest", Vector3(0.085, 0.018, 0.045), Vector3(0, 0.009, -0.12), Vector3.ZERO, lacquer)
		"pounamu_patu":
			var jade := Toon.pbr(Color(0.14, 0.44, 0.34), "", 0.28, 0.16, Vector2.ONE, Color(0.16, 0.62, 0.48) * 0.42, 1.0)
			var flax := Toon.pbr(Color(0.68, 0.56, 0.36), "", 0.88, 0.02)
			_add_box(root, "Blade", Vector3(0.098, 0.018, 0.26), Vector3(0, 0.018, -0.06), Vector3.ZERO, jade)
			_add_cyl(root, "ButtTip", 0.048, 0.048, 0.018, 12, Vector3(0, 0.018, -0.19), Vector3.ZERO, jade)
			_add_cyl(root, "Handle", 0.018, 0.022, 0.16, 8, Vector3(0, 0.018, 0.15), Vector3(90, 0, 0), jade)
			_add_box(root, "FlaxWristCord", Vector3(0.036, 0.014, 0.065), Vector3(0.024, 0.016, 0.22), Vector3(0, 26, 0), flax)
		"brass_caliper":
			var brass := Toon.pbr(Color(0.80, 0.62, 0.28), "", 0.28, 0.86)
			var iron := Toon.pbr(Color(0.22, 0.22, 0.24), "", 0.40, 0.82)
			_add_box(root, "ScaleBeam", Vector3(0.032, 0.014, 0.42), Vector3(0, 0.018, -0.02), Vector3.ZERO, brass)
			_add_box(root, "FixedJaw", Vector3(0.115, 0.016, 0.034), Vector3(0.042, 0.020, -0.18), Vector3.ZERO, iron)
			_add_box(root, "SlideJaw", Vector3(0.105, 0.018, 0.032), Vector3(0.038, 0.024, -0.02), Vector3.ZERO, brass)
			_add_cyl(root, "VernierDial", 0.034, 0.034, 0.018, 16, Vector3(-0.018, 0.028, 0.10), Vector3.ZERO, gem_m)
		"syndicate_dagger":
			var chrome := Toon.pbr(Color(0.76, 0.78, 0.82), "", 0.18, 0.92)
			var bakelite := Toon.pbr(Color(0.14, 0.12, 0.12), "", 0.34, 0.14)
			_add_box(root, "Stiletto", Vector3(0.024, 0.012, 0.30), Vector3(0, 0.018, -0.08), Vector3.ZERO, chrome)
			_add_box(root, "KnuckleBar", Vector3(0.072, 0.022, 0.125), Vector3(-0.018, 0.022, 0.13), Vector3.ZERO, brass_m)
			_add_box(root, "Grip", Vector3(0.026, 0.020, 0.125), Vector3(0, 0.020, 0.13), Vector3.ZERO, bakelite)
		"chronometer_hanko":
			var cedar := Toon.pbr(Color(0.42, 0.24, 0.14), "", 0.72, 0.04)
			var seal_red := Toon.pbr(Color(0.68, 0.14, 0.12), "", 0.44, 0.10)
			_add_box(root, "Tray", Vector3(0.115, 0.016, 0.24), Vector3(0, 0.008, 0.02), Vector3.ZERO, cedar)
			_add_cyl(root, "PocketWatch", 0.048, 0.048, 0.020, 18, Vector3(0, 0.026, -0.04), Vector3.ZERO, brass_m)
			_add_cyl(root, "HankoStamp", 0.018, 0.020, 0.076, 12, Vector3(0, 0.052, 0.08), Vector3.ZERO, seal_red)
		"chrono_key_blade":
			var titanium := Toon.pbr(Color(0.58, 0.64, 0.72), "", 0.24, 0.88)
			var glass_c := Toon.pbr(Color(0.42, 0.86, 0.96), "", 0.12, 0.22, Vector2.ONE, Color(0.36, 0.82, 0.94) * 0.88, 1.3)
			_add_box(root, "KeyShaft", Vector3(0.028, 0.016, 0.36), Vector3(0, 0.022, -0.08), Vector3.ZERO, titanium)
			_add_box(root, "KeyTeethA", Vector3(0.056, 0.016, 0.024), Vector3(0.032, 0.022, -0.22), Vector3.ZERO, brass_m)
			_add_box(root, "KeyTeethB", Vector3(0.042, 0.016, 0.020), Vector3(0.026, 0.022, -0.17), Vector3.ZERO, brass_m)
			_add_cyl(root, "DialHead", 0.056, 0.056, 0.022, 20, Vector3(0, 0.024, 0.13), Vector3.ZERO, brass_m)
			_add_cyl(root, "DialCore", 0.034, 0.034, 0.026, 16, Vector3(0, 0.026, 0.13), Vector3.ZERO, glass_c)
		_:
			# Return empty root so caller falls back to classic sword_oath.glb
			root.set_meta("use_classic_sword", true)
	return root


static func _add_box(parent: Node3D, nm: String, sz: Vector3, pos: Vector3, rot_d: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nm
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.position = pos
	mi.rotation_degrees = rot_d
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(mi)
	return mi


static func _add_cyl(parent: Node3D, nm: String, r_top: float, r_bot: float, h: float, segs: int, pos: Vector3, rot_d: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nm
	var cm := CylinderMesh.new()
	cm.top_radius = r_top
	cm.bottom_radius = r_bot
	cm.height = h
	cm.radial_segments = segs
	mi.mesh = cm
	mi.position = pos
	mi.rotation_degrees = rot_d
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(mi)
	return mi


static func _add_sphere(parent: Node3D, nm: String, r: float, h: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nm
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = h
	sm.radial_segments = 14
	sm.rings = 8
	mi.mesh = sm
	mi.position = pos
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(mi)
	return mi
