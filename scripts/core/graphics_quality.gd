class_name GraphicsQuality
extends RefCounted
## 4-tier scalable hardware optimization & graphics preset manager for LIALO.
## Strictly OpenGL 3.3 Compatibility safe (no Vulkan/Forward+-only features).
## Scaling targets 3D viewport resolution (scaling_3d_scale) and 3D detail/effects
## so 2D UI text and card graphics ALWAYS render razor-sharp at native resolution.

const PRESET_ORDER: Array[String] = ["auto", "low", "medium", "high", "ultra"]

const PRESET_VALUES := {
	"low": {
		"render_scale": 0.75,
		"shadow_quality": 0, # Off
		"directional_shadow_size": 512,
		"shadow_distance_mult": 0.55,
		"anisotropy_level": 0, # Viewport.ANISOTROPY_DISABLED
		"msaa_3d": 0, # Viewport.MSAA_DISABLED
		"env_detail_level": 0,
		"foliage_density_mult": 0.45,
		"wildlife_density_mult": 0.35,
		"particle_budget_mult": 0.25,
		"draw_dist_mult": 0.65,
		"high_fx": false,
		"screen_vfx": false,
		"vsync": true,
		"fps_cap": 60,
	},
	"medium": {
		"render_scale": 0.88,
		"shadow_quality": 1, # Soft
		"directional_shadow_size": 1024,
		"shadow_distance_mult": 0.80,
		"anisotropy_level": 2, # Viewport.ANISOTROPY_4X
		"msaa_3d": 0, # Viewport.MSAA_DISABLED
		"env_detail_level": 1,
		"foliage_density_mult": 0.75,
		"wildlife_density_mult": 0.70,
		"particle_budget_mult": 0.60,
		"draw_dist_mult": 0.85,
		"high_fx": true,
		"screen_vfx": true,
		"vsync": true,
		"fps_cap": 60,
	},
	"high": {
		"render_scale": 1.00,
		"shadow_quality": 2, # Sharp
		"directional_shadow_size": 2048,
		"shadow_distance_mult": 1.00,
		"anisotropy_level": 3, # Viewport.ANISOTROPY_8X
		"msaa_3d": 1, # Viewport.MSAA_2X
		"env_detail_level": 2,
		"foliage_density_mult": 1.00,
		"wildlife_density_mult": 1.00,
		"particle_budget_mult": 1.00,
		"draw_dist_mult": 1.00,
		"high_fx": true,
		"screen_vfx": true,
		"vsync": true,
		"fps_cap": 0,
	},
	"ultra": {
		"render_scale": 1.00,
		"shadow_quality": 3, # Ultra Sharp
		"directional_shadow_size": 2048,
		"shadow_distance_mult": 1.25,
		"anisotropy_level": 4, # Viewport.ANISOTROPY_16X
		"msaa_3d": 2, # Viewport.MSAA_4X
		"env_detail_level": 3,
		"foliage_density_mult": 1.25,
		"wildlife_density_mult": 1.25,
		"particle_budget_mult": 1.35,
		"draw_dist_mult": 1.25,
		"high_fx": true,
		"screen_vfx": true,
		"vsync": true,
		"fps_cap": 0,
	},
}


static func normalize_preset(raw: String) -> String:
	var p := raw.strip_edges().to_lower()
	if p in ["low", "medium", "high", "ultra", "auto"]:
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
	# Modern discrete GPUs -> High (Ultra remains selectable)
	for token in ["rtx 30", "rtx 40", "rtx 50", "rx 6", "rx 7", "rx 8"]:
		if token in gpu:
			return "high"
	return "medium"


static func resolve_effective_preset(preset_name: String) -> String:
	var norm := normalize_preset(preset_name)
	return recommend_preset() if norm == "auto" else norm


static func get_preset_config(preset_name: String) -> Dictionary:
	var eff := resolve_effective_preset(preset_name)
	var base: Dictionary = (PRESET_VALUES.get(eff, PRESET_VALUES["medium"]) as Dictionary).duplicate()
	base["preset"] = normalize_preset(preset_name)
	base["effective_preset"] = eff
	return base


static func get_effective_config(game_options: Dictionary) -> Dictionary:
	var preset_name := str(game_options.get("graphics_preset", "auto"))
	var cfg := get_preset_config(preset_name)
	if game_options.has("render_scale"):
		cfg["render_scale"] = clampf(float(game_options.get("render_scale", cfg["render_scale"])), 0.50, 1.00)
	if game_options.has("shadow_quality"):
		cfg["shadow_quality"] = clampi(int(game_options.get("shadow_quality", cfg["shadow_quality"])), 0, 3)
	if game_options.has("high_fx"):
		cfg["high_fx"] = bool(game_options.get("high_fx", cfg["high_fx"]))
	if game_options.has("screen_vfx"):
		cfg["screen_vfx"] = bool(game_options.get("screen_vfx", cfg["screen_vfx"]))
	return cfg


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
	var eff_cfg := get_preset_config(norm)
	apply_viewport_quality(viewport, eff_cfg)
	return eff


static func apply_render_scale(viewport: Viewport, scale_val: float) -> void:
	if viewport == null or DisplayServer.get_name() == "headless":
		return
	var clamped := clampf(scale_val, 0.50, 1.00)
	viewport.scaling_3d_scale = clamped


static func apply_viewport_quality(viewport: Viewport, cfg: Dictionary) -> void:
	if viewport == null or DisplayServer.get_name() == "headless":
		return
	# Note: keep viewport.msaa_3d safe for GL Compatibility; check headless
	viewport.scaling_3d_scale = clampf(float(cfg.get("render_scale", 1.0)), 0.50, 1.00)
	var msaa_lvl := clampi(int(cfg.get("msaa_3d", 0)), 0, 2)
	viewport.msaa_3d = msaa_lvl as Viewport.MSAA
	var aniso_lvl := clampi(int(cfg.get("anisotropy_level", 2)), 0, 4)
	viewport.anisotropic_filtering_level = aniso_lvl as Viewport.AnisotropicFiltering
	var dir_sz := int(cfg.get("directional_shadow_size", 1024))
	if dir_sz >= 512:
		RenderingServer.directional_shadow_atlas_set_size(dir_sz, true)
