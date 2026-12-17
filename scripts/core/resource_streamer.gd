class_name ResourceStreamer
extends RefCounted
## LIALO v0.5.0 — Asset Streaming, Cache Eviction & Memory Telemetry Facade.
## Backward-compatible facade forwarding to WorldResourceManager while preserving
## legacy Toon texture eviction and memory snapshot contracts.

const Toon := preload("res://scripts/toon_style.gd")
const WorldResMgr := preload("res://scripts/world/world_resource_manager.gd")

static func get_manager() -> WorldResourceManager:
	return WorldResMgr.shared()

static func on_comic_finished() -> int:
	var freed := Toon.evict_textures_by_prefix("res://assets/story/")
	freed += WorldResMgr.shared().release_by_prefix("res://assets/story/")
	return freed

static func on_region_closed() -> int:
	var freed := Toon.evict_textures_by_prefix("res://assets/maps/region_")
	freed += Toon.evict_textures_by_prefix("res://assets/maps/terrain_")
	freed += Toon.evict_textures_by_prefix("res://assets/textures/regional_env/")
	freed += Toon.evict_textures_by_prefix("res://assets/textures/environments/")
	freed += Toon.clear_era_textures("")
	freed += WorldResMgr.shared().release_tier(WorldResMgr.TIER_2_ACTIVE_REGION)
	freed += WorldResMgr.shared().evict_lru_to_budget()
	return freed

static func on_battle_exited(active_era_id: String = "") -> int:
	var freed := 0
	var era_pfx := "res://assets/characters/25d_multi/" + active_era_id
	for k_v in Toon.get_cached_texture_keys():
		var k := String(k_v)
		if k.begins_with("res://assets/characters/25d_multi/") and not k.begins_with("res://assets/characters/25d_multi/theodoric"):
			if active_era_id == "" or not k.begins_with(era_pfx):
				freed += Toon.evict_texture(k)
	WorldResMgr.shared().release_tier(WorldResMgr.TIER_3_ENCOUNTER)
	freed += Toon.trim_texture_cache(64)
	return freed

static func capture_memory_snapshot() -> Dictionary:
	return {
		"static_mb": float(OS.get_static_memory_usage()) / (1024.0 * 1024.0),
		"static_peak_mb": float(OS.get_static_memory_peak_usage()) / (1024.0 * 1024.0),
		"vram_mb": float(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)) / (1024.0 * 1024.0),
		"tex_cache_count": Toon.get_tex_cache_count(),
		"world_resource_telemetry": WorldResMgr.shared().get_telemetry(),
	}
