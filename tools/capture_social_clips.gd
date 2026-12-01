extends SceneTree

## Automated Godot Capture Pipeline (9:16 & 16:9) for LIALO social clips.
## Usage:
##   Godot --path . -s tools/capture_social_clips.gd -- --aspect=9:16 --out=output/social_clips/
##   Godot --path . -s tools/capture_social_clips.gd -- --aspect=16:9 --out=output/social_clips/ --frames=30
##
## In headless mode (DisplayServer.get_name() == "headless"), skips pixel capture
## and exits cleanly with code 0.

const DEFAULT_OUT_DIR := "output/social_clips/"
const DEFAULT_FRAMES := 30
const MAIN_SCENE_PATH := "res://scenes/main.tscn"

const ASPECT_RESOLUTIONS: Dictionary = {
	"9:16": Vector2i(1080, 1920),
	"16:9": Vector2i(1920, 1080),
}

const SHOWCASE_CLIPS: Array[Dictionary] = [
	{"name": "main_menu", "method": "_show_main_menu"},
	{"name": "battle_table_3d", "method": "_capture_battle_table"},
	{"name": "power_card_vfx", "method": "_capture_power_vfx"},
	{"name": "peddler_shop", "method": "_capture_peddler_shop"},
]


func _init() -> void:
	# 60s fail-safe watchdog timer (GEMINI.md headless guardrail)
	create_timer(60.0).timeout.connect(func() -> void:
		printerr("[CaptureSocialClips] Timeout (60s) reached — aborting.")
		quit(124)
	)
	call_deferred("_run")


func _run() -> void:
	var opts := _parse_args()
	var aspect: String = opts["aspect"]
	var out_dir: String = opts["out"]
	var frame_count: int = opts["frames"]
	var res: Vector2i = ASPECT_RESOLUTIONS.get(aspect, ASPECT_RESOLUTIONS["16:9"])

	print("[CaptureSocialClips] aspect=%s (%dx%d) out=%s frames=%d display=%s" % [
		aspect, res.x, res.y, out_dir, frame_count, DisplayServer.get_name()
	])

	if DisplayServer.get_name() == "headless":
		print("[CaptureSocialClips] Headless renderer detected — skipping pixel capture.")
		quit(0)
		return

	if not ResourceLoader.exists(MAIN_SCENE_PATH):
		printerr("[CaptureSocialClips] Missing main scene: %s" % MAIN_SCENE_PATH)
		quit(1)
		return

	var aspect_tag := aspect.replace(":", "x")
	var base_out := out_dir.path_join(aspect_tag)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(base_out) if base_out.begins_with("res://") else base_out)

	DisplayServer.window_set_size(res)
	root.size = res

	var packed := load(MAIN_SCENE_PATH) as PackedScene
	if packed == null:
		printerr("[CaptureSocialClips] Failed to load %s" % MAIN_SCENE_PATH)
		quit(1)
		return

	var main_inst := packed.instantiate()
	root.add_child(main_inst)
	await process_frame
	await process_frame

	for clip in SHOWCASE_CLIPS:
		var clip_name: String = str(clip["name"])
		var clip_dir := base_out.path_join(clip_name)
		DirAccess.make_dir_recursive_absolute(clip_dir)
		_prepare_showcase_state(main_inst, clip_name)
		await _capture_sequence(clip_dir, frame_count)
		print("[CaptureSocialClips] Captured %d frames -> %s" % [frame_count, clip_dir])

	quit(0)


func _prepare_showcase_state(main_inst: Node, clip_name: String) -> void:
	if main_inst == null:
		return
	match clip_name:
		"main_menu":
			if main_inst.has_method("show_main_menu"):
				main_inst.call("show_main_menu")
		"battle_table_3d":
			if main_inst.has_method("start_quick_showcase_battle"):
				main_inst.call("start_quick_showcase_battle")
		"power_card_vfx":
			if main_inst.has_method("trigger_showcase_power_vfx"):
				main_inst.call("trigger_showcase_power_vfx")
		"peddler_shop":
			if main_inst.has_method("open_peddler_shop"):
				main_inst.call("open_peddler_shop")


func _capture_sequence(clip_dir: String, frame_count: int) -> void:
	for i in range(frame_count):
		await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		if img == null:
			continue
		var file_path := clip_dir.path_join("frame_%04d.png" % i)
		img.save_png(file_path)


func _parse_args() -> Dictionary:
	var aspect := "16:9"
	var out_dir := DEFAULT_OUT_DIR
	var frames := DEFAULT_FRAMES
	var all_args: PackedStringArray = OS.get_cmdline_user_args()
	all_args.append_array(OS.get_cmdline_args())

	for arg in all_args:
		if arg.begins_with("--aspect="):
			var val := arg.substr("--aspect=".length()).strip_edges()
			if ASPECT_RESOLUTIONS.has(val):
				aspect = val
		elif arg.begins_with("--out="):
			var val := arg.substr("--out=".length()).strip_edges()
			if not val.is_empty():
				out_dir = val
		elif arg.begins_with("--frames="):
			var val := int(arg.substr("--frames=".length()).strip_edges())
			if val > 0:
				frames = val

	return {"aspect": aspect, "out": out_dir, "frames": frames}
