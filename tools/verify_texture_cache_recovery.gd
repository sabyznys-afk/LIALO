extends SceneTree
## Regression test for Toon.tex() texture cache (FIX-CAND-1 / v0.5.0 audit).
## A failed texture load must NOT be cached as null, so a later request can recover.

const Toon := preload("res://scripts/toon_style.gd")
const SaveStore := preload("res://scripts/core/save_store.gd")

var _passed := 0
var _fails: Array[String] = []


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("PASS [%02d]: %s" % [_passed, msg])
	else:
		_fails.append(msg)
		push_error("FAIL: " + msg)


func _init() -> void:
	create_timer(30.0).timeout.connect(func() -> void:
		push_error("TIMEOUT: verify_texture_cache_recovery exceeded 30s")
		quit(124)
	)
	call_deferred("_run")


func _run() -> void:
	print("=== VERIFY TEXTURE CACHE NULL-POISON REGRESSION ===")
	var missing := "res://assets/__audit_missing_texture__.png"
	_check(not ResourceLoader.exists(missing) and not FileAccess.file_exists(missing), "test fixture path is absent")

	# 1. First request for a missing texture returns null and must NOT be cached.
	var first := Toon.tex(missing)
	_check(first == null, "missing texture returns null on first request")
	_check(not Toon._tex_cache.has(missing), "failed load is NOT written into the cache")

	# 2. Cache count must not grow from a failed lookup.
	var before := Toon.get_tex_cache_count()
	Toon.tex("res://assets/__audit_missing_2__.png")
	Toon.tex("res://assets/__audit_missing_3__.png")
	_check(Toon.get_tex_cache_count() == before, "repeated failed loads leave cache size unchanged")

	# 3. A successfully loading texture IS cached and reused.
	var real := "res://icon.png"
	if ResourceLoader.exists(real):
		var t1 := Toon.tex(real)
		_check(t1 != null, "existing texture loads")
		_check(Toon._tex_cache.has(real), "successful load is cached")
		var t2 := Toon.tex(real)
		_check(t2 == t1, "cached texture is reused (same instance)")

	# 4. C-12: Deterministic failed-load -> file appears mid-run -> successful reload recovery.
	var dyn_path: String = SaveStore.resolve_path("user://__audit_c12_recovery__.png")
	var abs_dyn: String = ProjectSettings.globalize_path(dyn_path)
	if FileAccess.file_exists(abs_dyn):
		DirAccess.remove_absolute(abs_dyn)
	Toon.evict_texture(dyn_path)
	_check(Toon.tex(dyn_path) == null, "C-12: absent dynamic texture returns null before creation")
	_check(not Toon._tex_cache.has(dyn_path), "C-12: absent dynamic texture not cached as null")
	var dyn_img := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	dyn_img.fill(Color(0.85, 0.72, 0.42, 1.0))
	var save_err := dyn_img.save_png(abs_dyn)
	_check(save_err == OK and FileAccess.file_exists(abs_dyn), "C-12: dynamic 4x4 PNG fixture written cleanly")
	var rec_tex := Toon.tex(dyn_path)
	_check(rec_tex != null and rec_tex.get_width() == 4, "C-12: Toon.tex recovers and loads texture once file exists")
	_check(Toon._tex_cache.has(dyn_path), "C-12: recovered texture is cached")
	Toon.evict_texture(dyn_path)
	if FileAccess.file_exists(abs_dyn):
		DirAccess.remove_absolute(abs_dyn)

	print("=== VERIFY TEXTURE CACHE SUMMARY: %d passed, %d failed ===" % [_passed, _fails.size()])
	quit(0 if _fails.is_empty() else 1)
