shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec4 col_shallow : source_color = vec4(0.11, 0.43, 0.42, 1.0);
uniform vec4 col_mid     : source_color = vec4(0.05, 0.30, 0.46, 1.0);
uniform vec4 col_deep    : source_color = vec4(0.02, 0.16, 0.32, 1.0);
uniform vec4 col_sky_ref : source_color = vec4(0.56, 0.68, 0.78, 1.0);
uniform vec4 col_foam    : source_color = vec4(0.86, 0.82, 0.72, 1.0);
uniform float wave_amp = 0.032;
uniform float current_speed = 0.22;

varying vec3 v_world_pos;
varying vec2 v_flow_uv;
varying vec4 v_water_info;  // R=depth, G=shoreline, B=shoal/wake

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 41.3);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

float water_fbm(vec2 p) {
	return vnoise(p) * 0.54 + vnoise(p * 2.17 + vec2(3.7, 1.9)) * 0.31 + vnoise(p * 4.53 - vec2(1.4, 5.2)) * 0.15;
}

void vertex() {
	float t = TIME * 1.15;
	float shore_damp = 1.0 - COLOR.g * 0.55;
	float w = sin(UV.y * 8.0 - t) * cos(UV.x * 5.0 + t * 0.6)
	        + 0.45 * sin(UV.y * 15.0 - t * 1.4 - UV.x * 6.0);
	VERTEX.y += w * wave_amp * shore_damp;
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_flow_uv = UV;
	v_water_info = COLOR;
}

void fragment() {
	float depth_t = clamp(v_water_info.r, 0.0, 1.0);
	float shore_t = clamp(v_water_info.g, 0.0, 1.0);
	float shoal_t = clamp(v_water_info.b, 0.0, 1.0);

	// Fine downstream flowing Nile ripples in world space (immune to tangent distortion)
	float flow_t = TIME * current_speed;
	vec2 p1 = v_world_pos.xz * 1.15 + vec2(0.0, -flow_t * 2.4);
	vec2 p2 = v_world_pos.xz * 2.75 + vec2(flow_t * 0.45, -flow_t * 3.6);
	float h0 = water_fbm(p1) * 0.58 + water_fbm(p2) * 0.42;

	float eps = 0.08;
	float hx = (water_fbm(p1 + vec2(eps, 0.0)) * 0.58 + water_fbm(p2 + vec2(eps, 0.0)) * 0.42) - h0;
	float hz = (water_fbm(p1 + vec2(0.0, eps)) * 0.58 + water_fbm(p2 + vec2(0.0, eps)) * 0.42) - h0;
	vec3 world_n = normalize(vec3(-hx * 1.25, 1.0, -hz * 1.25));
	NORMAL = normalize((VIEW_MATRIX * vec4(world_n, 0.0)).xyz);

	// Rich Nile watercolor depth absorption: emerald-jade shallows -> turquoise mid -> deep indigo-teal channel
	vec3 water_col = mix(col_shallow.rgb, col_mid.rgb, smoothstep(0.05, 0.46, depth_t));
	water_col = mix(water_col, col_deep.rgb, smoothstep(0.45, 0.92, depth_t));
	water_col *= (0.90 + 0.22 * h0);

	// Subtle Fresnel sky sheen along ripples without blinding specular glare
	float fres = pow(1.0 - max(dot(normalize(NORMAL), normalize(VIEW)), 0.0), 4.0);
	water_col = mix(water_col, col_sky_ref.rgb, fres * 0.26);

	// Fine bank-hugging foam strictly driven by shore_t (G) & submerged shoal (B)
	float shore_noise = vnoise(v_world_pos.xz * 2.1 + vec2(0.0, -flow_t * 2.8));
	float shore_ripple = smoothstep(0.58, 0.92, shore_t * (0.44 + 0.66 * shore_noise));
	float shoal_foam = smoothstep(0.68, 0.96, shoal_t * (0.38 + 0.65 * shore_noise));
	float crest_glint = smoothstep(0.76, 0.94, h0) * 0.14;
	float foam_mask = clamp(shore_ripple * 0.46 + shoal_foam * 0.22 + crest_glint, 0.0, 0.50);
	water_col = mix(water_col, col_foam.rgb, foam_mask);

	// Smooth alpha feathering strictly at shoreline edge
	float edge_alpha = smoothstep(0.98, 0.54, shore_t * (1.0 - depth_t * 1.8));
	ALBEDO = water_col;
	ROUGHNESS = mix(0.28, 0.48, clamp(foam_mask * 0.8 + fres * 0.2, 0.0, 1.0));
	METALLIC = 0.02;
	SPECULAR = 0.24;
	ALPHA = clamp(0.88 + depth_t * 0.12, 0.84, 1.0) * mix(0.72, 1.0, edge_alpha);
}
