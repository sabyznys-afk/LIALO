shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;

uniform float time_sec = 0.0;
uniform float solar_activity = 1.0;
uniform float corona_intensity = 0.88;

void vertex() {
	// Camera-facing billboard preserving scale
	float sx = length(MODEL_MATRIX[0].xyz);
	float sy = length(MODEL_MATRIX[1].xyz);
	float sz = length(MODEL_MATRIX[2].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		vec4(INV_VIEW_MATRIX[0].xyz * sx, 0.0),
		vec4(INV_VIEW_MATRIX[1].xyz * sy, 0.0),
		vec4(INV_VIEW_MATRIX[2].xyz * sz, 0.0),
		MODEL_MATRIX[3]
	);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float angle = atan(p.y, p.x);

	// Soft radial aureole + outer corona falloff reaching 0 cleanly before quad border
	float edge_fade = 1.0 - smoothstep(0.55, 0.98, r);
	float inner_glow = exp(-r * 6.2) * 1.15;
	float mid_halo = exp(-r * 2.7) * 0.42;

	// Radiating solar corona streamers
	float ray_a = 0.5 + 0.5 * sin(angle * 7.0 + time_sec * 0.35);
	float ray_b = 0.5 + 0.5 * cos(angle * 13.0 - time_sec * 0.22);
	float ray_c = 0.5 + 0.5 * sin(angle * 23.0 + time_sec * 0.14);
	float rays = pow(ray_a * 0.50 + ray_b * 0.32 + ray_c * 0.18, 2.2);
	float ray_mask = exp(-r * 3.1) * smoothstep(0.10, 0.28, r) * rays * 0.52;

	// Subtle horizontal & diagonal anamorphic lens flare glint
	float h_flare = exp(-abs(p.y) * 26.0) * exp(-abs(p.x) * 2.4) * 0.28;
	float d_flare = exp(-abs(p.y * 0.85 - p.x * 0.52) * 34.0) * exp(-r * 3.4) * 0.14;

	float total = (inner_glow + mid_halo + ray_mask + h_flare + d_flare) * edge_fade * corona_intensity * solar_activity;
	vec3 col = mix(vec3(1.0, 0.62, 0.22), vec3(1.0, 0.92, 0.72), clamp(inner_glow + h_flare, 0.0, 1.0));
	ALBEDO = col * total;
	ALPHA = clamp(total, 0.0, 1.0);
}
