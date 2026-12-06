class_name ResourceStreamer
extends RefCounted
## LIALO v0.4.2 — Asset Streaming, Cache Eviction & Memory Telemetry Manager.
## Releases heavy transient textures (comic panels, off-era regional maps, inactive
## 2.5D opponent sheets) cleanly on screen transitions while keeping active assets warm.

const Toon := preload("res://scripts/toon_style.gd")

static func on_comic_finished() -> int:
	return Toon.evict_textures_by_prefix("res://assets/story/")

static func on_region_closed() -> int:
	return Toon.evict_textures_by_prefix("res://assets/maps/region_")

static func on_battle_exited(active_era_id: String = "") -> int:
	var freed := 0
	var era_pfx := "res://assets/characters/25d_multi/" + active_era_id
	for k_v in Toon.get_cached_texture_keys():
		var k := String(k_v)
		if k.begins_with("res://assets/characters/25d_multi/") and not k.begins_with("res://assets/characters/25d_multi/theodoric") and not k.begins_with("res://assets/characters/25d_multi/exp_"):
			if active_era_id == "" or not k.begins_with(era_pfx):
				freed += Toon.evict_texture(k)
	return freed

static func capture_memory_snapshot() -> Dictionary:
	return {
		"static_mb": float(OS.get_static_memory_usage()) / (1024.0 * 1024.0),
		"static_peak_mb": float(OS.get_static_memory_peak_usage()) / (1024.0 * 1024.0),
		"vram_mb": float(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)) / (1024.0 * 1024.0),
		"tex_cache_count": Toon.get_tex_cache_count(),
	}
