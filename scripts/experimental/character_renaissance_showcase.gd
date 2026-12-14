extends Node3D

## Standalone interactive studio showcase for LIALO Character Renaissance:
## Side-by-side Original 2.5D vs New 3D Theodoric & Al Capone with camera presets,
## animation triggers, LOD0/LOD1 toggle, and live OpenGL 3.3 performance readout.

const CharacterRenaissanceRig := preload("res://scripts/battle/character_renaissance_rig.gd")
const LialoTheme := preload("res://scripts/ui/lialo_theme.gd")

@onready var cam: Camera3D = $Camera3D
@onready var hud_label: Label = $CanvasLayer/PanelContainer/VBox/PerfLabel
@onready var status_label: Label = $CanvasLayer/PanelContainer/VBox/StatusLabel

var _bridges: Array = []
var _prototype_roots: Array[Node3D] = []
var _orig_sprites: Array[Sprite3D] = []
var _mats: Array[ShaderMaterial] = []
var _use_lod1: bool = false
var _active_target: String = "both"  # "both", "theodoric", "capone"
var _active_view: String = "3q"
var _active_anim: String = "idle"


func _ready() -> void:
	_build_studio_environment()
	_spawn_comparison_lineup()
	_build_hud_buttons()
	_apply_camera_preset("3q", "both")


func _process(_delta: float) -> void:
	if is_instance_valid(hud_label):
		var fps := Performance.get_monitor(Performance.TIME_FPS)
		var ms := Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		var dc := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		var prim := int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		hud_label.text = "FPS: %.1f | Process: %.2f ms | Draw Calls: %d | Primitives: %d | LOD: %s" % [
			fps, ms, dc, prim, "LOD1" if _use_lod1 else "LOD0"
		]


func _load_glb(res_path: String, _cast_shadows: bool = true) -> Node3D:
	if ResourceLoader.exists(res_path):
		var packed := load(res_path) as PackedScene
		if packed:
			return packed.instantiate() as Node3D
	if FileAccess.file_exists(res_path):
		var doc := GLTFDocument.new()
		var st := GLTFState.new()
		if doc.append_from_file(ProjectSettings.globalize_path(res_path), st) == OK:
			var gen := doc.generate_scene(st)
			if gen is Node3D:
				return gen as Node3D
	return null


func _build_studio_environment() -> void:
	var floor_mi := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2(10.0, 6.0)
	floor_mi.mesh = pl
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color(0.08, 0.055, 0.042)
	fmat.roughness = 0.86
	floor_mi.material_override = fmat
	add_child(floor_mi)


func _clear_prototypes() -> void:
	for r in _prototype_roots:
		if is_instance_valid(r):
			r.queue_free()
	_prototype_roots.clear()
	_bridges.clear()
	_mats.clear()


func _spawn_comparison_lineup() -> void:
	_clear_prototypes()
	for sp in _orig_sprites:
		if is_instance_valid(sp):
			sp.queue_free()
	_orig_sprites.clear()

	# 1. Original 2.5D Theodoric (-1.35) vs New 3D Theodoric (-0.50)
	_spawn_orig_sprite("res://assets/story/sheets/theodoric_25d_body.png", Vector3(-1.35, 0.56, 0.0), 1.15)
	var td := CharacterRenaissanceRig.spawn_prototype(self, "theodoric", Callable(self, "_load_glb"), Color(0.28, 0.90, 0.92), _mats, _use_lod1)
	if not td.is_empty():
		var tr := td["root"] as Node3D
		tr.position = Vector3(-0.50, 0.05, 0.0)
		_prototype_roots.append(tr)
		if td["bridge"] != null:
			_bridges.append(td["bridge"])

	# 2. Original 2.5D Capone (+0.50) vs New 3D Capone (+1.35)
	_spawn_orig_sprite("res://assets/characters/25d/prohibicia_capone_body.png", Vector3(0.50, 0.56, 0.0), 1.15)
	var cp := CharacterRenaissanceRig.spawn_prototype(self, "prohibicia_capone", Callable(self, "_load_glb"), Color(0.98, 0.72, 0.34), _mats, _use_lod1)
	if not cp.is_empty():
		var cr := cp["root"] as Node3D
		cr.position = Vector3(1.35, 0.05, 0.0)
		_prototype_roots.append(cr)
		if cp["bridge"] != null:
			_bridges.append(cp["bridge"])


func _spawn_orig_sprite(tex_path: String, pos: Vector3, height_m: float) -> void:
	var tex := load(tex_path) as Texture2D
	if tex == null:
		return
	var sp := Sprite3D.new()
	sp.texture = tex
	sp.pixel_size = height_m / float(max(tex.get_height(), 1))
	sp.position = pos
	sp.shaded = true
	add_child(sp)
	_orig_sprites.append(sp)


func _build_hud_buttons() -> void:
	var row := $CanvasLayer/PanelContainer/VBox/BtnRow as HBoxContainer
	if row == null:
		return
	for btn_spec in [
		["Both", func(): _apply_camera_preset(_active_view, "both")],
		["Theodoric", func(): _apply_camera_preset(_active_view, "theodoric")],
		["Capone", func(): _apply_camera_preset(_active_view, "capone")],
		["Front", func(): _apply_camera_preset("front", _active_target)],
		["3/4", func(): _apply_camera_preset("3q", _active_target)],
		["Side", func(): _apply_camera_preset("side", _active_target)],
		["Face", func(): _apply_camera_preset("closeup", _active_target)],
		["Idle", func(): trigger_anim("idle")],
		["Think", func(): trigger_anim("thinking")],
		["Attack", func(): trigger_anim("attack_dramatic")],
		["Hit", func(): trigger_anim("hit_reaction")],
		["Victory", func(): trigger_anim("victory")],
		["Defeat", func(): trigger_anim("defeat")],
		["LOD0/1", func(): toggle_lod()],
	]:
		var b := Button.new()
		b.text = str(btn_spec[0])
		b.pressed.connect(btn_spec[1])
		row.add_child(b)


func trigger_anim(anim_name: String) -> void:
	_active_anim = anim_name
	for br in _bridges:
		if is_instance_valid(br) and br.has_method("play_clip"):
			br.play_clip(anim_name)
	if is_instance_valid(status_label):
		status_label.text = "Target: %s | View: %s | Anim: %s | LOD: %s" % [_active_target, _active_view, _active_anim, "LOD1" if _use_lod1 else "LOD0"]


func toggle_lod() -> void:
	_use_lod1 = not _use_lod1
	_spawn_comparison_lineup()
	trigger_anim(_active_anim)


func _apply_camera_preset(view_id: String, target_id: String) -> void:
	_active_view = view_id
	_active_target = target_id
	var center_x := 0.0
	if target_id == "theodoric":
		center_x = -0.50
	elif target_id == "capone":
		center_x = 1.35

	var pos := Vector3(center_x, 0.80, 2.75)
	var look_tgt := Vector3(center_x, 0.64, 0.0)
	if target_id == "both":
		pos = Vector3(0.0, 0.90, 3.20)
		look_tgt = Vector3(0.0, 0.64, 0.0)
	elif view_id == "front":
		pos = Vector3(center_x, 0.72, 1.55)
		look_tgt = Vector3(center_x, 0.62, 0.0)
	elif view_id == "3q":
		pos = Vector3(center_x - 0.72, 0.76, 1.38)
		look_tgt = Vector3(center_x, 0.64, 0.0)
	elif view_id == "side":
		pos = Vector3(center_x - 1.52, 0.68, 0.10)
		look_tgt = Vector3(center_x, 0.62, 0.0)
	elif view_id == "closeup":
		pos = Vector3(center_x - 0.18, 0.86, 0.72)
		look_tgt = Vector3(center_x, 0.82, 0.02)

	if is_instance_valid(cam):
		cam.position = pos
		cam.look_at(look_tgt, Vector3.UP)
	if is_instance_valid(status_label):
		status_label.text = "Target: %s | View: %s | Anim: %s | LOD: %s" % [_active_target, _active_view, _active_anim, "LOD1" if _use_lod1 else "LOD0"]
