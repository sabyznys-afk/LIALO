class_name RegionalPinProjectionHelper
extends RefCounted
## Pure static helpers shared by RegionalMap25D and PirateOceanMap3D for
## zoom-scaled hitboxes, viewport-edge hiding, and pin label placement (P5-32).


static func is_screen_point_visible(pos: Vector2, vp_size: Vector2, margin: float = 24.0, top_bar_guard: float = 0.0) -> bool:
	if not is_finite(pos.x) or not is_finite(pos.y):
		return false
	if pos.x < -margin or pos.x > vp_size.x + margin:
		return false
	if pos.y < top_bar_guard - margin or pos.y > vp_size.y + margin:
		return false
	return true


static func compute_zoom_hitbox_size(
	zoom: float,
	default_zoom: float,
	base_size: Vector2 = Vector2(72.0, 62.0),
	min_size: Vector2 = Vector2(48.0, 42.0),
	max_size: Vector2 = Vector2(116.0, 94.0)
) -> Vector2:
	var safe_def := maxf(default_zoom, 0.05)
	var ratio := clampf(zoom / safe_def, 0.55, 1.85)
	return Vector2(
		clampf(base_size.x * ratio, min_size.x, max_size.x),
		clampf(base_size.y * ratio, min_size.y, max_size.y)
	)


static func compute_label_origin(pin_pos: Vector2, label_size: Vector2, y_offset: float = 34.0) -> Vector2:
	return Vector2(pin_pos.x - label_size.x * 0.5, pin_pos.y + y_offset)


static func compute_pin_hit_rect(pin_pos: Vector2, hit_size: Vector2) -> Rect2:
	return Rect2(pin_pos - hit_size * 0.5, hit_size)
