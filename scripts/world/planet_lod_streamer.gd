class_name PlanetLodStreamer
extends Node
## Hierarchical GIS Planetary LOD Tile Streamer for GlobalWorldGlobe3D.
## Maps camera target (lat, lon) & altitude to 1024x1024 regional Natural Earth 50m
## inset tiles, streams textures asynchronously through WorldResourceManager, and drives
## smooth blend transitions with zero texture popping.

const WorldResourceManager := preload("res://scripts/world/world_resource_manager.gd")
const LOD_MANIFEST_PATH := "res://assets/maps/planet_lod/lod_manifest.json"
const LOD_ACTIVATE_ALTITUDE := 8.2

var _tiles: Dictionary = {}  ## era_id -> {lon_min, lon_max, lat_min, lat_max, center_lat, center_lon, albedo_path, mask_path}
var _active_tile_id: String = ""
var _lod_blend: float = 0.0
var _stream_hits: int = 0
var _stream_requests: int = 0


func _ready() -> void:
	load_manifest()


func load_manifest() -> void:
	if not _tiles.is_empty():
		return
	if not FileAccess.file_exists(LOD_MANIFEST_PATH):
		return
	var raw := FileAccess.get_file_as_string(LOD_MANIFEST_PATH)
	var parsed: Variant = JSON.parse_string(raw)
	if parsed is Dictionary and (parsed as Dictionary).get("tiles") is Dictionary:
		_tiles = ((parsed as Dictionary)["tiles"] as Dictionary).duplicate(true)


func get_tile_ids() -> Array[String]:
	load_manifest()
	var out: Array[String] = []
	for k in _tiles.keys():
		out.append(String(k))
	out.sort()
	return out


func update_for_camera(cam_lat_deg: float, cam_lon_deg: float, cam_altitude: float, earth_mat: ShaderMaterial, delta: float) -> void:
	load_manifest()
	if earth_mat == null or _tiles.is_empty():
		return

	var best_id := ""
	var best_d2 := 999999.0
	if cam_altitude <= LOD_ACTIVATE_ALTITUDE:
		for tid_v in _tiles.keys():
			var tid := String(tid_v)
			var t: Dictionary = _tiles[tid]
			var lon_min := float(t.get("lon_min", 0.0))
			var lon_max := float(t.get("lon_max", 0.0))
			var lat_min := float(t.get("lat_min", 0.0))
			var lat_max := float(t.get("lat_max", 0.0))
			if cam_lon_deg >= lon_min and cam_lon_deg <= lon_max and cam_lat_deg >= lat_min and cam_lat_deg <= lat_max:
				var dlat := cam_lat_deg - float(t.get("center_lat", 0.0))
				var dlon := cam_lon_deg - float(t.get("center_lon", 0.0))
				var d2 := dlat * dlat + dlon * dlon
				if d2 < best_d2:
					best_d2 = d2
					best_id = tid

	var mgr := WorldResourceManager.shared()
	var target_blend := 0.0
	if best_id != "":
		var tile: Dictionary = _tiles[best_id]
		var ap := String(tile.get("albedo_path", ""))
		var mp := String(tile.get("mask_path", ""))
		var a_res := mgr.get_cached(ap, false, WorldResourceManager.TIER_2_ACTIVE_REGION)
		var m_res := mgr.get_cached(mp, false, WorldResourceManager.TIER_2_ACTIVE_REGION)
		if a_res == null:
			if DisplayServer.get_name() == "headless":
				a_res = mgr.acquire(ap, WorldResourceManager.TIER_2_ACTIVE_REGION, true)
			else:
				mgr.request_async(ap, WorldResourceManager.TIER_2_ACTIVE_REGION, best_id)
				_stream_requests += 1
		else:
			_stream_hits += 1
		if m_res == null:
			if DisplayServer.get_name() == "headless":
				m_res = mgr.acquire(mp, WorldResourceManager.TIER_2_ACTIVE_REGION, true)
			else:
				mgr.request_async(mp, WorldResourceManager.TIER_2_ACTIVE_REGION, best_id)
				_stream_requests += 1
		else:
			_stream_hits += 1

		mgr.poll_threaded_loads(2, 2.0)

		if a_res is Texture2D and m_res is Texture2D:
			if _active_tile_id != best_id:
				_active_tile_id = best_id
				_lod_blend = 0.0
			earth_mat.set_shader_parameter("lod_tile_albedo", a_res)
			earth_mat.set_shader_parameter("lod_tile_mask", m_res)
			earth_mat.set_shader_parameter("lod_bounds", Vector4(
				float(tile.get("lon_min", 0.0)),
				float(tile.get("lon_max", 0.0)),
				float(tile.get("lat_min", 0.0)),
				float(tile.get("lat_max", 0.0))
			))
			target_blend = clampf((LOD_ACTIVATE_ALTITUDE - cam_altitude) / 4.2, 0.0, 1.0)
	else:
		target_blend = 0.0

	if delta <= 0.0:
		_lod_blend = target_blend
	else:
		_lod_blend = lerpf(_lod_blend, target_blend, clampf(delta * 4.5, 0.0, 1.0))
	earth_mat.set_shader_parameter("lod_blend", _lod_blend)


func preload_tile_for_era(era_id: String) -> void:
	load_manifest()
	if not _tiles.has(era_id):
		return
	var tile: Dictionary = _tiles[era_id]
	var mgr := WorldResourceManager.shared()
	mgr.request_async(String(tile.get("albedo_path", "")), WorldResourceManager.TIER_2_ACTIVE_REGION, era_id)
	mgr.request_async(String(tile.get("mask_path", "")), WorldResourceManager.TIER_2_ACTIVE_REGION, era_id)
	_stream_requests += 2


func get_telemetry() -> Dictionary:
	return {
		"tile_count": _tiles.size(),
		"active_tile_id": _active_tile_id,
		"lod_level": 1 if _lod_blend > 0.15 else 0,
		"lod_blend": _lod_blend,
		"stream_hits": _stream_hits,
		"stream_requests": _stream_requests,
	}
