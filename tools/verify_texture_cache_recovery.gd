extends SceneTree
## Regression test for Toon.tex() texture cache (FIX-CAND-1 / v0.5.0 audit).
## A failed texture load must NOT be cached as null, so a later request can recover.

const Toon := preload("res://scripts/toon_style.gd")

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

	print("=== VERIFY TEXTURE CACHE SUMMARY: %d passed, %d failed ===" % [_passed, _fails.size()])
	quit(0 if _fails.is_empty() else 1)
