class_name CampaignCameraConfig
extends RefCounted

## Shared strategic camera zoom limits, defaults, zoom step sizes, and terrain clearance
## floors across all 3D campaign maps (OpenGL 3.3 safe). Prevents uncomfortable extreme
## close-ups and terrain/mountain clipping while preserving full strategic readability.

const ERA_CAMERA_CONFIGS: Dictionary = {
	"pravek_ua": {
		"min_zoom": 0.34,
		"default_zoom": 0.42,
		"max_zoom": 0.52,
		"zoom_step": 0.045,
		"min_terrain_clearance": 9.0,
		"min_cam_y": 18.0,
	},
	"antika": {
		"min_zoom": 0.14,
		"default_zoom": 0.22,
		"max_zoom": 0.52,
		"zoom_step": 0.06,
		"min_terrain_clearance": 8.0,
		"min_cam_y": 14.5,
	},
	"rim": {
		"min_zoom": 0.18,
		"default_zoom": 0.28,
		"max_zoom": 0.62,
		"zoom_step": 0.06,
		"min_terrain_clearance": 8.0,
		"min_cam_y": 14.0,
	},
	"vikings": {
		"min_zoom": 0.42,
		"default_zoom": 0.62,
		"max_zoom": 0.92,
		"zoom_step": 0.065,
		"min_terrain_clearance": 7.5,
		"min_cam_y": 12.5,
	},
	"inca": {
		"min_zoom": 0.42,
		"default_zoom": 0.62,
		"max_zoom": 0.92,
		"zoom_step": 0.065,
		"min_terrain_clearance": 8.0,
		"min_cam_y": 13.0,
	},
	"samurai": {
		"min_zoom": 0.42,
		"default_zoom": 0.62,
		"max_zoom": 0.92,
		"zoom_step": 0.065,
		"min_terrain_clearance": 7.5,
		"min_cam_y": 12.5,
	},
	"pacific": {
		"min_zoom": 0.42,
		"default_zoom": 0.62,
		"max_zoom": 0.92,
		"zoom_step": 0.065,
		"min_terrain_clearance": 7.5,
		"min_cam_y": 12.5,
	},
	"england_industrial": {
		"min_zoom": 0.42,
		"default_zoom": 0.62,
		"max_zoom": 0.92,
		"zoom_step": 0.065,
		"min_terrain_clearance": 7.5,
		"min_cam_y": 12.5,
	},
	"japan_1945": {
		"min_zoom": 0.42,
		"default_zoom": 0.62,
		"max_zoom": 0.92,
		"zoom_step": 0.065,
		"min_terrain_clearance": 7.5,
		"min_cam_y": 12.5,
	},
	"usa_2027": {
		"min_zoom": 0.42,
		"default_zoom": 0.62,
		"max_zoom": 0.92,
		"zoom_step": 0.065,
		"min_terrain_clearance": 8.0,
		"min_cam_y": 13.5,
	},
	"objavy": {
		"min_zoom": 0.64,
		"default_zoom": 0.88,
		"max_zoom": 0.98,
		"zoom_step": 0.08,
		"min_terrain_clearance": 6.0,
		"min_cam_y": 10.5,
	},
	"default": {
		"min_zoom": 0.64,
		"default_zoom": 0.88,
		"max_zoom": 1.00,
		"zoom_step": 0.08,
		"min_terrain_clearance": 5.5,
		"min_cam_y": 10.0,
	},
}


static func get_era_config(era_id: String) -> Dictionary:
	if ERA_CAMERA_CONFIGS.has(era_id):
		return ERA_CAMERA_CONFIGS[era_id]
	return ERA_CAMERA_CONFIGS["default"]


static func get_min_zoom(era_id: String) -> float:
	return float(get_era_config(era_id)["min_zoom"])


static func get_max_zoom(era_id: String) -> float:
	return float(get_era_config(era_id)["max_zoom"])


static func get_default_zoom(era_id: String) -> float:
	return float(get_era_config(era_id)["default_zoom"])


static func get_zoom_step(era_id: String, current_zoom: float = 1.0) -> float:
	var cfg := get_era_config(era_id)
	var step := float(cfg["zoom_step"])
	if era_id == "antika" and current_zoom < 0.36:
		return step * 0.85
	return step


static func clamp_zoom(era_id: String, zoom: float) -> float:
	var cfg := get_era_config(era_id)
	return clampf(zoom, float(cfg["min_zoom"]), float(cfg["max_zoom"]))


static func compute_safe_camera_pos(
	era_id: String,
	look_pt: Vector3,
	zoom: float,
	base_h: float,
	base_z: float,
	h_scale: float,
	z_scale: float,
	terrain_y_at_cam: float
) -> Vector3:
	var cfg := get_era_config(era_id)
	var z := maxf(0.12, clamp_zoom(era_id, zoom))
	var pos := look_pt + Vector3(0.0, (base_h * h_scale) / z, (base_z * z_scale) / z)
	var min_clearance := float(cfg["min_terrain_clearance"])
	var min_cam_y := float(cfg["min_cam_y"])
	var safe_y := maxf(terrain_y_at_cam + min_clearance, min_cam_y)
	if pos.y < safe_y:
		pos.y = safe_y
	return pos
