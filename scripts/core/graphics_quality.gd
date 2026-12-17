class_name GraphicsQuality
extends RefCounted
## Low-end hardware optimization & graphics preset manager for LIALO.
## Target baseline: GTX 1060 (3/6 GB VRAM) + 8 GB RAM + OpenGL 3.3 Compatibility.
## Scaling strictly targets 3D viewport resolution so 2D UI text and card graphics
## ALWAYS render razor-sharp at native resolution.

const PRESET_VALUES := {
	"low": {
		"render_scale": 0.75,
		"shadow_quality": 0,
		"high_fx": false,
		"screen_vfx": false,
		"vsync": true,
		"fps_cap": 60,
	},
	"medium": {
		"render_scale": 0.90,
		"shadow_quality": 1,
		"high_fx": true,
		"screen_vfx": true,
		"vsync": true,
		"fps_cap": 60,
	},
	"high": {
		"render_scale": 1.00,
		"shadow_quality": 2,
		"high_fx": true,
		"screen_vfx": true,
		"vsync": true,
		"fps_cap": 0,
	},
}


static func normalize_preset(raw: String) -> String:
	var p := raw.strip_edges().to_lower()
	if p in ["low", "medium", "high", "auto"]:
		return p
	return "auto"


static func recommend_preset() -> String:
	if DisplayServer.get_name() == "headless":
		return "medium"
	var gpu := RenderingServer.get_video_adapter_name().to_lower()
	if gpu.is_empty():
		return "medium"
	# Integrated / legacy GPUs -> Low for reliable 60 FPS
	for token in ["intel(r) hd", "intel hd", "intel(r) uhd", "intel uhd", "iris", "radeon vega", "gt 7", "gt 6", "gt 1030", "gtx 7", "gtx 6", "llvmpipe", "swiftshader", "microsoft basic"]:
		if token in gpu:
			return "low"
	# Mid-range / baseline GTX 1060 class -> Medium (never force High on weak/older GPUs)
	for token in ["gtx 9", "gtx 10", "gtx 16", "rx 4", "rx 5", "rtx 2050", "rtx 3050"]:
		if token in gpu:
			return "medium"
	# Modern discrete GPUs -> High
	for token in ["rtx 30", "rtx 40", "rtx 50", "rx 6", "rx 7", "rx 8"]:
		if token in gpu:
			return "high"
	return "medium"


static func resolve_effective_preset(preset_name: String) -> String:
	var norm := normalize_preset(preset_name)
	return recommend_preset() if norm == "auto" else norm


static func apply_preset(viewport: Viewport, game_options: Dictionary, preset_name: String) -> String:
	var norm := normalize_preset(preset_name)
	var eff := resolve_effective_preset(norm)
	var cfg: Dictionary = PRESET_VALUES.get(eff, PRESET_VALUES["medium"])
	game_options["graphics_preset"] = norm
	game_options["render_scale"] = float(cfg["render_scale"])
	game_options["shadow_quality"] = int(cfg["shadow_quality"])
	game_options["high_fx"] = bool(cfg["high_fx"])
	game_options["screen_vfx"] = bool(cfg["screen_vfx"])
	game_options["vsync"] = bool(cfg["vsync"])
	game_options["fps_cap"] = int(cfg["fps_cap"])
	apply_render_scale(viewport, float(cfg["render_scale"]))
	return eff


static func apply_render_scale(viewport: Viewport, scale_val: float) -> void:
	if viewport == null or DisplayServer.get_name() == "headless":
		return
	var clamped := clampf(scale_val, 0.50, 1.00)
	viewport.scaling_3d_scale = clamped
