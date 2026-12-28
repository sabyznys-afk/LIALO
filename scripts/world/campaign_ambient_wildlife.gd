class_name CampaignAmbientWildlife
extends RefCounted
## Lightweight, stylized low-poly ambient wildlife for LIALO demo campaign maps.
## Purely atmospheric: zero collision, zero clicks blocked, zero AI bloat, respects Reduced Motion.

const UiMotion := preload("res://scripts/ui/ui_motion.gd")


static func populate_for_era(
	era_id: String,
	parent: Node3D,
	height_fn: Callable,
	river_x_fn: Callable,
	clear_pts: Array[Vector3],
	density_mult: float = 1.0
) -> Array[Dictionary]:
	var actors: Array[Dictionary] = []
	if not is_instance_valid(parent):
		return actors
	var root := Node3D.new()
	root.name = "AmbientWildlifeRoot"
	parent.add_child(root)

	var dm := clampf(density_mult, 0.25, 1.5)
	var rng := RandomNumberGenerator.new()
	rng.seed = era_id.hash() + 31415

	match era_id:
		"pravek_ua":
			_spawn_glb_birds(root, actors, rng, "res://assets/models/wildlife/prv_steppe_hawk.glb", maxi(2, int(round(3.0 * dm))), Vector2(-10.0, -2.0), 12.0, 6.8, 0.165, 1.62, height_fn)
			_spawn_glb_birds(root, actors, rng, "res://assets/models/wildlife/prv_woodland_bird.glb", maxi(2, int(round(3.0 * dm))), Vector2(12.0, 1.0), 11.0, 5.6, 0.210, 1.48, height_fn)
			_spawn_distant_mammoth(root, actors, height_fn, Vector2(-12.0, -16.5), Vector2(36.0, -16.5))
			_spawn_grazing_fauna(root, actors, rng, height_fn, river_x_fn, clear_pts, maxi(1, int(round(4.0 * dm))), Color(0.46, 0.36, 0.26), 1.0, [
				Vector2(-32.0, -10.5), Vector2(-12.5, 9.5), Vector2(10.0, -8.8), Vector2(31.0, 8.2)
			])
		"antika":
			_spawn_glb_birds(root, actors, rng, "res://assets/models/wildlife/prv_steppe_hawk.glb", maxi(2, int(round(4.0 * dm))), Vector2(2.0, -2.0), 18.0, 7.2, 0.13, 1.45, height_fn)
			_spawn_herons_by_water(root, actors, height_fn, river_x_fn, [-8.5, 6.2], Color(0.92, 0.89, 0.82))
		"rim":
			_spawn_glb_birds(root, actors, rng, "res://assets/models/wildlife/prv_woodland_bird.glb", maxi(2, int(round(4.0 * dm))), Vector2(-18.0, 2.0), 14.0, 6.8, 0.15, 1.38, height_fn)
			_spawn_grazing_fauna(root, actors, rng, height_fn, river_x_fn, clear_pts, maxi(1, int(round(3.0 * dm))), Color(0.86, 0.83, 0.76), 0.78, [
				Vector2(-15.2, -1.8), Vector2(-16.0, -0.8), Vector2(-14.3, -0.6)
			], "res://assets/models/wildlife/rim_sheep.glb")
	return actors


static func step(actors: Array[Dictionary], elapsed: float) -> void:
	if actors.is_empty():
		return
	var reduced := UiMotion.is_reduced_motion()
	var t := 0.0 if reduced else elapsed
	for a in actors:
		var node := a.get("node") as Node3D
		if not is_instance_valid(node):
			continue
		var kind := str(a.get("kind", "bird"))
		if kind == "bird":
			var center: Vector2 = a["center"]
			var rx: float = float(a["rx"])
			var rz: float = float(a["rz"])
			var spd: float = float(a["speed"])
			var phase: float = float(a["phase"])
			var base_y: float = float(a["base_y"])
			var ang := phase + t * spd
			# Subtle organic figure-8 thermal sway instead of rigid mechanical circle
			var fig8_z := sin(ang * 2.0 + phase * 0.7) * rz * 0.18
			var px := center.x + cos(ang) * rx
			var pz := center.y + sin(ang) * rz + fig8_z
			var py := base_y + sin(ang * 2.0 + phase) * 0.42 + cos(ang * 0.7 + phase) * 0.18
			var hfn: Variant = a.get("height_fn", Callable())
			if hfn is Callable and (hfn as Callable).is_valid():
				var terr_y := float((hfn as Callable).call(px, pz))
				var min_clr := float(a.get("min_clearance", 3.4))
				py = maxf(py, terr_y + min_clr)
			node.position = Vector3(px, py, pz)
			var dir_sgn := -1.0 if spd < 0.0 else 1.0
			var dx := -sin(ang) * rx * dir_sgn
			var dz := (cos(ang) * rz + cos(ang * 2.0 + phase * 0.7) * rz * 0.36) * dir_sgn
			var dy := cos(ang * 2.0 + phase) * 0.84 * spd
			node.rotation.y = atan2(dx, dz)
			node.rotation.x = clampf(-dy * 0.36, -0.22, 0.22)
			node.rotation.z = -dir_sgn * (0.20 + 0.08 * sin(ang + phase))
			# Smooth blended flap-and-glide cadence (no abrupt step transition)
			var glide_blend := smoothstep(-0.35, 0.35, sin(t * 0.68 + phase * 1.9))
			var flap_amp := lerpf(0.07, 0.46, glide_blend)
			var flap := 0.10 if reduced else sin(t * float(a["flap_spd"]) + phase * 3.0) * flap_amp
			var lw := a.get("wing_l") as Node3D
			var rw := a.get("wing_r") as Node3D
			if is_instance_valid(lw):
				lw.rotation.z = flap
			if is_instance_valid(rw):
				rw.rotation.z = -flap
		elif kind == "mammoth":
			var p0: Vector2 = a["start_xz"]
			var p1: Vector2 = a["end_xz"]
			var cycle_sec := float(a.get("cycle_sec", 48.0))
			var active_sec := float(a.get("walk_sec", 26.0))
			var ct := fmod(t + float(a.get("phase", 0.0)), cycle_sec)
			if reduced or ct > active_sec:
				node.visible = false
			else:
				node.visible = true
				var u := clampf(ct / maxf(1.0, active_sec), 0.0, 1.0)
				var pos_xz := p0.lerp(p1, u)
				var hfn_m: Variant = a.get("height_fn", Callable())
				var py_m := 0.0
				if hfn_m is Callable and (hfn_m as Callable).is_valid():
					py_m = float((hfn_m as Callable).call(pos_xz.x, pos_xz.y))
				var stride_t := ct * 2.25
				var body_bob := absf(sin(stride_t)) * 0.055
				node.position = Vector3(pos_xz.x, py_m - 0.04 + body_bob, pos_xz.y)
				var d_xz := p1 - p0
				node.rotation.y = atan2(d_xz.x, d_xz.y)
				var legs: Array = a.get("legs", [])
				for li in range(legs.size()):
					var lg := legs[li] as Node3D
					if is_instance_valid(lg):
						var l_phase := 0.0 if (li == 0 or li == 3) else PI
						lg.rotation.x = sin(stride_t + l_phase) * 0.34
				var trunk := a.get("trunk") as Node3D
				if is_instance_valid(trunk):
					trunk.rotation.x = -0.18 + sin(ct * 1.15) * 0.14
				var head_m := a.get("head") as Node3D
				if is_instance_valid(head_m):
					head_m.rotation.x = sin(stride_t * 0.5) * 0.05
		elif kind == "fauna":
			var base_pos: Vector3 = a["base_pos"]
			var phase_f: float = float(a["phase"])
			var head := a.get("head") as Node3D
			if reduced:
				node.position = base_pos
				if is_instance_valid(head):
					head.rotation.x = 0.0
			else:
				# Gentle elliptical grazing loop so nose (+Z) always aligns along velocity (zero sideways sliding)
				var patrol_rx := float(a.get("patrol_rx", 0.42))
				var patrol_rz := float(a.get("patrol_rz", 0.28))
				var patrol_spd := float(a.get("patrol_spd", 0.22))
				var graze_ang := phase_f + t * patrol_spd
				var dx := -sin(graze_ang) * patrol_rx * patrol_spd
				var dz := cos(graze_ang) * patrol_rz * patrol_spd
				var px := base_pos.x + cos(graze_ang) * patrol_rx
				var pz := base_pos.z + sin(graze_ang) * patrol_rz
				var py := base_pos.y
				var hfn_f: Variant = a.get("height_fn", Callable())
				if hfn_f is Callable and (hfn_f as Callable).is_valid():
					py = float((hfn_f as Callable).call(px, pz))
				var bob := absf(sin(t * 2.4 + phase_f)) * 0.018
				node.position = Vector3(px, py + bob, pz)
				if dx * dx + dz * dz > 0.000001:
					node.rotation.y = atan2(dx, dz)
				if is_instance_valid(head):
					head.rotation.x = 0.28 + sin(t * 0.72 + phase_f) * 0.20
		elif kind == "heron":
			var phase_h: float = float(a["phase"])
			var head_h := a.get("head") as Node3D
			if is_instance_valid(head_h):
				head_h.rotation.x = 0.0 if reduced else sin(t * 0.55 + phase_h) * 0.18
				head_h.rotation.y = 0.0 if reduced else sin(t * 0.31 + phase_h * 1.3) * 0.14


static var _RUNTIME_GLTF_CACHE: Dictionary = {}

static func _load_bird_scene(glb_path: String) -> PackedScene:
	if _RUNTIME_GLTF_CACHE.has(glb_path):
		return _RUNTIME_GLTF_CACHE[glb_path] as PackedScene
	if ResourceLoader.exists(glb_path):
		var res := load(glb_path) as PackedScene
		if res != null:
			_RUNTIME_GLTF_CACHE[glb_path] = res
			return res
	var abs_p := ProjectSettings.globalize_path(glb_path)
	if FileAccess.file_exists(abs_p):
		var doc := GLTFDocument.new()
		var st := GLTFState.new()
		if doc.append_from_file(abs_p, st) == OK:
			var sc_root := doc.generate_scene(st)
			if sc_root != null:
				var pk := PackedScene.new()
				if pk.pack(sc_root) == OK:
					sc_root.free()
					_RUNTIME_GLTF_CACHE[glb_path] = pk
					return pk
				sc_root.free()
	return null


static func _spawn_glb_birds(
	root: Node3D,
	actors: Array[Dictionary],
	rng: RandomNumberGenerator,
	glb_path: String,
	count: int,
	center: Vector2,
	radius: float,
	base_y: float,
	speed: float,
	base_scale: float,
	height_fn: Callable = Callable()
) -> void:
	var packed := _load_bird_scene(glb_path)
	if packed == null:
		_spawn_soaring_birds(root, actors, rng, count, Color(0.24, 0.21, 0.18), center, radius, base_y, speed)
		return
	var base_tag := glb_path.get_file().get_basename()
	for i in range(count):
		var bird := Node3D.new()
		bird.name = "AmbientBird_%s_%d" % [base_tag, i]
		var inst := packed.instantiate() as Node3D
		if inst == null:
			bird.queue_free()
			continue
		# Blender +Y exports to Godot -Z; rotate PI so beak points along +Z matching atan2(dx, dz)!
		inst.rotation.y = PI
		bird.add_child(inst)
		var lw := inst.find_child("WingL", true, false) as Node3D
		var rw := inst.find_child("WingR", true, false) as Node3D
		_disable_bird_shadows(inst)
		var sc := base_scale * rng.randf_range(0.88, 1.24)
		bird.scale = Vector3.ONE * sc
		root.add_child(bird)
		actors.append({
			"kind": "bird",
			"node": bird,
			"wing_l": lw,
			"wing_r": rw,
			"center": center + Vector2(rng.randf_range(-4.5, 4.5), rng.randf_range(-3.5, 3.5)),
			"rx": radius * rng.randf_range(0.75, 1.25),
			"rz": radius * rng.randf_range(0.60, 1.05),
			"speed": speed * rng.randf_range(0.82, 1.18) * (1.0 if i % 2 == 0 else -1.0),
			"phase": rng.randf() * TAU,
			"base_y": base_y + rng.randf_range(-0.6, 1.8),
			"flap_spd": rng.randf_range(4.2, 6.6),
			"height_fn": height_fn,
			"min_clearance": 3.6,
		})


static func _disable_bird_shadows(n: Node) -> void:
	if n is MeshInstance3D:
		(n as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for ch in n.get_children():
		_disable_bird_shadows(ch)


static func _spawn_soaring_birds(
	root: Node3D,
	actors: Array[Dictionary],
	rng: RandomNumberGenerator,
	count: int,
	col: Color,
	center: Vector2,
	radius: float,
	base_y: float,
	speed: float
) -> void:
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = col
	bmat.roughness = 0.85
	var body_m := BoxMesh.new()
	body_m.size = Vector3(0.11, 0.07, 0.34)
	var wing_m := BoxMesh.new()
	wing_m.size = Vector3(0.46, 0.025, 0.16)
	for i in range(count):
		var bird := Node3D.new()
		bird.name = "AmbientBird_%d" % i
		var body := MeshInstance3D.new()
		body.mesh = body_m
		body.material_override = bmat
		body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bird.add_child(body)

		var lw_pivot := Node3D.new()
		lw_pivot.position = Vector3(-0.04, 0.02, 0.0)
		var lw := MeshInstance3D.new()
		lw.mesh = wing_m
		lw.material_override = bmat
		lw.position = Vector3(-0.22, 0.0, 0.0)
		lw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lw_pivot.add_child(lw)
		bird.add_child(lw_pivot)

		var rw_pivot := Node3D.new()
		rw_pivot.position = Vector3(0.04, 0.02, 0.0)
		var rw := MeshInstance3D.new()
		rw.mesh = wing_m
		rw.material_override = bmat
		rw.position = Vector3(0.22, 0.0, 0.0)
		rw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rw_pivot.add_child(rw)
		bird.add_child(rw_pivot)

		var sc := rng.randf_range(0.85, 1.25)
		bird.scale = Vector3.ONE * sc
		root.add_child(bird)
		actors.append({
			"kind": "bird",
			"node": bird,
			"wing_l": lw_pivot,
			"wing_r": rw_pivot,
			"center": center + Vector2(rng.randf_range(-2.5, 2.5), rng.randf_range(-2.0, 2.0)),
			"rx": radius * rng.randf_range(0.68, 1.12),
			"rz": radius * rng.randf_range(0.45, 0.80),
			"base_y": base_y + rng.randf_range(-0.5, 1.1),
			"speed": speed * rng.randf_range(0.82, 1.18) * (1.0 if i % 2 == 0 else -1.0),
			"flap_spd": rng.randf_range(4.2, 5.8),
			"phase": float(i) * TAU / float(maxi(1, count)) + rng.randf_range(-0.3, 0.3),
		})


static func _spawn_grazing_fauna(
	root: Node3D,
	actors: Array[Dictionary],
	rng: RandomNumberGenerator,
	height_fn: Callable,
	_river_x_fn: Callable,
	clear_pts: Array[Vector3],
	count: int,
	col: Color,
	sc: float,
	preferred_spots: Array,
	glb_path: String = ""
) -> void:
	var packed: PackedScene = _load_bird_scene(glb_path) if glb_path != "" else null
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = col
	fmat.roughness = 0.92
	var leg_mat := StandardMaterial3D.new()
	leg_mat.albedo_color = col.darkened(0.32)
	leg_mat.roughness = 0.95
	var body_m := BoxMesh.new()
	body_m.size = Vector3(0.28, 0.24, 0.52)
	var neck_m := BoxMesh.new()
	neck_m.size = Vector3(0.14, 0.24, 0.16)
	var leg_m := BoxMesh.new()
	leg_m.size = Vector3(0.06, 0.26, 0.06)

	for i in range(mini(count, preferred_spots.size())):
		var spot: Vector2 = preferred_spots[i]
		var clear := true
		for cp in clear_pts:
			if Vector2(cp.x, cp.z).distance_to(spot) < 2.2:
				clear = false
				break
		if not clear:
			continue
		var hy: float = float(height_fn.call(spot.x, spot.y))
		var grp := Node3D.new()
		grp.name = "AmbientFauna_%d" % i
		var base_p := Vector3(spot.x, hy, spot.y)
		grp.position = base_p
		var phase_val := rng.randf() * TAU
		grp.rotation.y = phase_val
		grp.scale = Vector3.ONE * sc

		var head_pivot: Node3D = null
		if packed != null:
			var inst := packed.instantiate() as Node3D
			if inst != null:
				grp.add_child(inst)
				head_pivot = inst.find_child("Head", true, false) as Node3D
		if grp.get_child_count() == 0:
			var body := MeshInstance3D.new()
			body.mesh = body_m
			body.material_override = fmat
			body.position = Vector3(0.0, 0.34, 0.0)
			grp.add_child(body)

			head_pivot = Node3D.new()
			head_pivot.position = Vector3(0.0, 0.38, 0.24)
			var neck := MeshInstance3D.new()
			neck.mesh = neck_m
			neck.material_override = fmat
			neck.position = Vector3(0.0, 0.10, 0.06)
			head_pivot.add_child(neck)
			grp.add_child(head_pivot)

			for lx in [-0.09, 0.09]:
				for lz in [-0.18, 0.18]:
					var leg := MeshInstance3D.new()
					leg.mesh = leg_m
					leg.material_override = leg_mat
					leg.position = Vector3(float(lx), 0.13, float(lz))
					grp.add_child(leg)

		root.add_child(grp)
		actors.append({
			"kind": "fauna",
			"node": grp,
			"head": head_pivot,
			"base_pos": base_p,
			"phase": phase_val,
			"height_fn": height_fn,
			"patrol_rx": rng.randf_range(0.32, 0.56),
			"patrol_rz": rng.randf_range(0.22, 0.40),
			"patrol_spd": rng.randf_range(0.18, 0.28) * (1.0 if i % 2 == 0 else -1.0),
		})


static func _spawn_herons_by_water(
	root: Node3D,
	actors: Array[Dictionary],
	height_fn: Callable,
	river_x_fn: Callable,
	z_list: Array,
	col: Color
) -> void:
	const HERON_GLB := "res://assets/models/wildlife/antika_nile_heron.glb"
	var packed: PackedScene = _load_bird_scene(HERON_GLB)
	var hmat := StandardMaterial3D.new()
	hmat.albedo_color = col
	hmat.roughness = 0.88
	var body_m := BoxMesh.new()
	body_m.size = Vector3(0.18, 0.26, 0.32)
	var neck_m := BoxMesh.new()
	neck_m.size = Vector3(0.07, 0.36, 0.08)
	var leg_m := BoxMesh.new()
	leg_m.size = Vector3(0.035, 0.38, 0.035)
	for i in range(z_list.size()):
		var rz := float(z_list[i])
		var rx := float(river_x_fn.call(rz)) + (3.8 if i % 2 == 0 else -3.8)
		var hy := float(height_fn.call(rx, rz))
		var grp := Node3D.new()
		grp.name = "AmbientHeron_%d" % i
		grp.position = Vector3(rx, hy, rz)
		grp.rotation.y = 0.4 if i % 2 == 0 else -0.6
		var hp: Node3D = null
		if packed != null:
			var inst := packed.instantiate() as Node3D
			if inst != null:
				grp.add_child(inst)
				hp = inst.find_child("Head", true, false) as Node3D
		if grp.get_child_count() == 0:
			var body := MeshInstance3D.new()
			body.mesh = body_m
			body.material_override = hmat
			body.position = Vector3(0.0, 0.44, 0.0)
			grp.add_child(body)
			hp = Node3D.new()
			hp.position = Vector3(0.0, 0.54, 0.12)
			var nk := MeshInstance3D.new()
			nk.mesh = neck_m
			nk.material_override = hmat
			nk.position = Vector3(0.0, 0.18, 0.04)
			hp.add_child(nk)
			grp.add_child(hp)
			for lx in [-0.05, 0.05]:
				var lg := MeshInstance3D.new()
				lg.mesh = leg_m
				lg.material_override = hmat
				lg.position = Vector3(float(lx), 0.19, 0.0)
				grp.add_child(lg)
		root.add_child(grp)
		actors.append({"kind": "heron", "node": grp, "head": hp, "phase": float(i) * 1.9})


static func _spawn_distant_mammoth(
	root: Node3D,
	actors: Array[Dictionary],
	height_fn: Callable,
	start_xz: Vector2,
	end_xz: Vector2
) -> void:
	## Subtle, non-interactive distant woolly mammoth silhouette/walker along the far steppe ridge.
	## Zero shadows, zero collision, zero distraction, respects Reduced Motion.
	var m_root := Node3D.new()
	m_root.name = "AmbientDistantMammoth"
	var fur_mat := StandardMaterial3D.new()
	fur_mat.albedo_color = Color(0.24, 0.16, 0.11)
	fur_mat.roughness = 0.96
	var fur_dark := StandardMaterial3D.new()
	fur_dark.albedo_color = Color(0.16, 0.10, 0.07)
	fur_dark.roughness = 0.98
	var ivory_mat := StandardMaterial3D.new()
	ivory_mat.albedo_color = Color(0.84, 0.78, 0.64)
	ivory_mat.roughness = 0.72

	var add_part := func(parent: Node3D, mesh: Mesh, pos: Vector3, rot_deg: Vector3, scl: Vector3, mat: Material) -> MeshInstance3D:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.position = pos
		mi.rotation_degrees = rot_deg
		mi.scale = scl
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mi)
		return mi

	var sph := SphereMesh.new()
	sph.radial_segments = 10
	sph.rings = 6
	var cyl := CylinderMesh.new()
	cyl.radial_segments = 8
	var cap := CapsuleMesh.new()
	cap.radial_segments = 8

	# Shaggy sloping mammoth torso & high shoulder hump
	add_part.call(m_root, sph, Vector3(0.0, 1.48, -0.05), Vector3.ZERO, Vector3(1.18, 1.05, 1.62), fur_mat)
	add_part.call(m_root, sph, Vector3(0.0, 1.72, 0.42), Vector3(-12.0, 0.0, 0.0), Vector3(1.06, 0.96, 1.02), fur_dark)
	# Skirt-like shaggy flank coat
	add_part.call(m_root, cyl, Vector3(0.0, 1.08, -0.02), Vector3(90.0, 0.0, 0.0), Vector3(1.02, 1.35, 0.65), fur_dark)

	# Domed head, curved tusks & articulated trunk
	var head_p := Node3D.new()
	head_p.position = Vector3(0.0, 1.66, 1.18)
	m_root.add_child(head_p)
	add_part.call(head_p, sph, Vector3(0.0, 0.16, 0.16), Vector3.ZERO, Vector3(0.68, 0.86, 0.72), fur_mat)
	add_part.call(head_p, sph, Vector3(0.0, 0.48, 0.08), Vector3.ZERO, Vector3(0.56, 0.56, 0.52), fur_dark)
	for sx in [-1.0, 1.0]:
		var side := float(sx)
		var ear: MeshInstance3D = add_part.call(head_p, sph, Vector3(side * 0.36, 0.18, 0.06), Vector3(0.0, side * 18.0, 0.0), Vector3(0.08, 0.24, 0.18), fur_dark)
		ear.name = "Ear"
		# Sweeping curved ivory tusk (2 tapered segments)
		add_part.call(head_p, cyl, Vector3(side * 0.22, -0.08, 0.52), Vector3(112.0, side * 10.0, 0.0), Vector3(0.11, 0.52, 0.11), ivory_mat)
		add_part.call(head_p, cyl, Vector3(side * 0.30, 0.14, 0.92), Vector3(48.0, side * 18.0, 0.0), Vector3(0.075, 0.46, 0.075), ivory_mat)
	var trunk_p := Node3D.new()
	trunk_p.position = Vector3(0.0, -0.02, 0.46)
	head_p.add_child(trunk_p)
	add_part.call(trunk_p, cap, Vector3(0.0, -0.46, 0.12), Vector3(-16.0, 0.0, 0.0), Vector3(0.18, 0.54, 0.18), fur_dark)

	# 4 articulated pillar legs
	var legs: Array[Node3D] = []
	var leg_offsets := [
		Vector3(-0.42, 1.05, 0.62),
		Vector3(0.42, 1.05, 0.62),
		Vector3(-0.38, 0.98, -0.68),
		Vector3(0.38, 0.98, -0.68),
	]
	for lo in leg_offsets:
		var lp := Node3D.new()
		lp.position = lo
		m_root.add_child(lp)
		add_part.call(lp, cyl, Vector3(0.0, -0.52, 0.0), Vector3.ZERO, Vector3(0.24, 0.54, 0.24), fur_dark)
		legs.append(lp)

	m_root.scale = Vector3.ONE * 0.88
	m_root.visible = false
	root.add_child(m_root)
	actors.append({
		"kind": "mammoth",
		"node": m_root,
		"head": head_p,
		"trunk": trunk_p,
		"legs": legs,
		"start_xz": start_xz,
		"end_xz": end_xz,
		"height_fn": height_fn,
		"cycle_sec": 52.0,
		"walk_sec": 30.0,
		"phase": 6.0,
	})
