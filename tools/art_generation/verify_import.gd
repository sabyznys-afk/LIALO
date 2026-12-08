extends SceneTree
## Loads every PNG in res://assets/_generated through ResourceLoader.
## Run after `Godot --headless --path . --import`:
##   Godot --headless --path . -s res://tools/art_generation/verify_import.gd
func _init() -> void:
	var ok := 0
	var bad := 0
	for f in _walk("res://assets/_generated"):
		var t := load(f) as Texture2D
		if t == null:
			bad += 1
			print("FAIL ", f)
		else:
			ok += 1
			print("OK   ", f, " ", t.get_width(), "x", t.get_height())
	print("generated textures: %d ok, %d failed" % [ok, bad])
	quit(1 if bad > 0 else 0)

func _walk(dir: String) -> Array:
	var out := []
	var d := DirAccess.open(dir)
	if d == null:
		return out
	for sub in d.get_directories():
		out += _walk(dir + "/" + sub)
	for f in d.get_files():
		if f.ends_with(".png"):
			out.append(dir + "/" + f)
	return out
