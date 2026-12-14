extends SceneTree
## Headless verifier for LIALO Character Renaissance prototypes (theodoric & prohibicia_capone).

const CharacterRenaissanceRig := preload("res://scripts/battle/character_renaissance_rig.gd")
const BattleTable3DScript := preload("res://scripts/battle_table_3d.gd")

const EXPECTED_CLIPS := ["idle", "thinking", "attack_dramatic", "hit_reaction", "victory", "defeat"]
var _failures: Array[String] = []


func _fail(msg: String) -> void:
	printerr("FAIL: ", msg)
	_failures.append(msg)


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


func _init() -> void:
	create_timer(60.0).timeout.connect(func():
		printerr("TIMEOUT in verify_character_renaissance.gd")
		quit(124)
	)
	call_deferred("_run_checks")


func _run_checks() -> void:
	# 1. Opt-in safety: default OFF when LIALO_CHARACTER_RENAISSANCE is unset
	if OS.get_environment("LIALO_CHARACTER_RENAISSANCE") != "1" and CharacterRenaissanceRig.is_enabled():
		_fail("CharacterRenaissanceRig.is_enabled() must default to false")

	var bt := BattleTable3DScript.new()
	if bt.use_character_renaissance_prototypes:
		_fail("BattleTable3D.use_character_renaissance_prototypes must default to false")
	bt.free()

	# 2. Scope lock: ONLY theodoric & prohibicia_capone are prototypes
	if not CharacterRenaissanceRig.has_prototype("theodoric"):
		_fail("Missing prototype registration for theodoric")
	if not CharacterRenaissanceRig.has_prototype("prohibicia_capone"):
		_fail("Missing prototype registration for prohibicia_capone")
	for other_id in ["antika_ramesses", "rim_caesar", "stredovek_karel", "objavy_anne_bonny", "exp_vaelen"]:
		if CharacterRenaissanceRig.has_prototype(other_id):
			_fail("Unexpected prototype enabled for non-benchmark character: " + other_id)

	# 3. Verify all 4 GLBs load with Skeleton3D, AnimationPlayer, and all 6 clips
	var host := Node3D.new()
	root.add_child(host)
	var mats: Array[ShaderMaterial] = []
	for cid in ["theodoric", "prohibicia_capone"]:
		var cfg: Dictionary = CharacterRenaissanceRig.PROTOTYPE_PATHS.get(cid, {})
		if float(cfg.get("scale", 0.0)) < 1.30:
			_fail("%s battle-table scale must reflect >= 1.30 prominence pass (found %s)" % [cid, str(cfg.get("scale", 0.0))])
		for use_lod1 in [false, true]:
			var res := CharacterRenaissanceRig.spawn_prototype(host, cid, Callable(self, "_load_glb"), Color.WHITE, mats, use_lod1)
			if res.is_empty():
				_fail("Failed to spawn %s (lod1=%s)" % [cid, str(use_lod1)])
				continue
			var skel := res.get("skeleton", null) as Skeleton3D
			var ap := res.get("anim_player", null) as AnimationPlayer
			if skel == null or skel.get_bone_count() < 12:
				_fail("%s (lod1=%s) missing valid Skeleton3D" % [cid, str(use_lod1)])
			if ap == null:
				_fail("%s (lod1=%s) missing AnimationPlayer" % [cid, str(use_lod1)])
			else:
				var anims := Array(ap.get_animation_list()).map(func(a): return str(a).to_lower())
				for clip in EXPECTED_CLIPS:
					var found := false
					for a in anims:
						if clip in a:
							found = true
							break
					if not found:
						_fail("%s (lod1=%s) missing clip: %s (found: %s)" % [cid, str(use_lod1), clip, str(anims)])

	host.queue_free()
	if _failures.is_empty():
		print("PASS: verify_character_renaissance.gd (4 GLBs, Skeleton3D, 6 animations each, opt-in guard)")
		quit(0)
	else:
		quit(1)
