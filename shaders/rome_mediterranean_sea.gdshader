shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// OpenGL 3.3 Compatibility safe Mediterranean Tyrrhenian Sea shader.
// Fixes world/view-space normal & Fresnel math, adds multi-directional swells,
// sunlit grazing specular sheen, deep cobalt gradient, and broken organic surf foam.
// Vertex COLOR.r carries normalized coastal depth (0.0 = shoreline, 1.0 = deep open water).

uniform vec4 col_shallow : source_color = vec4(0.14, 0.62, 0.60, 1.0);
uniform vec4 col_mid : source_color = vec4(0.05, 0.31, 0.50, 1.0);
uniform vec4 col_deep : source_color = vec4(0.020, 0.115, 0.245, 1.0);
uniform vec4 col_foam : source_color = vec4(0.92, 0.96, 0.95, 1.0);
uniform vec4 col_sky_ref : source_color = vec4(0.62, 0.78, 0.92, 1.0);
uniform vec3 sun_dir_world = vec3(0.55, 0.50, 0.66);
uniform float wave_amp = 0.068;
uniform float wave_speed = 1.08;

varying float v_depth;
varying vec3 v_world_pos;
varying float v_crest;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float depth_t = clamp(COLOR.r, 0.0, 1.0);
	float shore_damp = smoothstep(0.0, 0.24, depth_t);
	float w1 = sin(wp.x * 0.36 + wp.z * 0.22 + TIME * wave_speed);
	float w2 = cos(wp.x * 0.24 - wp.z * 0.31 + TIME * wave_speed * 1.24);
	float w3 = sin(wp.x * 0.62 - wp.z * 0.14 - TIME * wave_speed * 0.92);
	float swell = (w1 * 0.50 + w2 * 0.32 + w3 * 0.18) * wave_amp * (0.24 + 0.76 * shore_damp);
	VERTEX.y += swell;
	v_depth = depth_t;
	v_world_pos = wp;
	v_crest = (w1 * 0.45 + w2 * 0.35 + w3 * 0.20);
}

void fragment() {
	vec2 p = v_world_pos.xz;
	float t = TIME * wave_speed;
	// Layered multi-directional swell + subtle noise capillary ripples
	float s1 = sin(p.x * 0.64 + p.y * 0.28 - t * 1.12);
	float s2 = sin(p.x * 1.18 - p.y * 0.42 - t * 1.48);
	float s3 = cos(p.x * 2.05 + p.y * 1.10 + t * 1.72);
	float n1 = vnoise(p * 0.55 + vec2(t * 0.18, -t * 0.11));
	float n2 = vnoise(p * 1.35 - vec2(t * 0.24, t * 0.16));
	float rip_x = s1 * 0.085 + s2 * 0.052 + (n1 - 0.5) * 0.14 + (n2 - 0.5) * 0.08;
	float rip_z = s2 * 0.048 - s3 * 0.040 + (n2 - 0.5) * 0.14 - (n1 - 0.5) * 0.07;

	// Build world-space perturbed normal, then properly transform to VIEW SPACE for Godot NORMAL!
	vec3 world_n = normalize(vec3(rip_x, 1.0, rip_z));
	vec3 view_n = normalize((VIEW_MATRIX * vec4(world_n, 0.0)).xyz);

	// Rich Mediterranean coastal turquoise -> cerulean -> deep Tyrrhenian indigo
	float d = clamp(v_depth, 0.0, 1.0);
	float var_d = clamp(d + (n1 - 0.5) * 0.06, 0.0, 1.0);
	vec3 water_col = mix(col_shallow.rgb, col_mid.rgb, smoothstep(0.02, 0.28, var_d));
	water_col = mix(water_col, col_deep.rgb, smoothstep(0.24, 0.84, var_d));

	// Subtle sunlit crest brightening & dappled shallow caustic hint
	float band = smoothstep(0.45, 0.96, s1 * 0.55 + s2 * 0.30 + (n2 - 0.5) * 0.35) * 0.085 * (0.28 + 0.72 * d);
	float caust = smoothstep(0.55, 0.90, n1 * 0.6 + n2 * 0.4) * (1.0 - smoothstep(0.02, 0.22, d)) * 0.14;
	water_col += vec3(0.42, 0.68, 0.84) * (band + caust);

	// Broken organic animated shoreline surf foam strictly hugging the coast (d < 0.16)
	float foam_break = smoothstep(0.25, 0.78, n1 * 0.65 + n2 * 0.35);
	float foam_wave = sin(d * 38.0 - t * 2.0 + s2 * 1.2 + n1 * 3.0);
	float foam_ribbon = smoothstep(0.58, 0.96, foam_wave) * (1.0 - smoothstep(0.02, 0.16, d)) * (0.45 + 0.55 * foam_break);
	float surf_edge = (1.0 - smoothstep(0.0, 0.042, d)) * (0.62 + 0.38 * foam_break);
	float foam = clamp(max(foam_ribbon * 0.65, surf_edge * 0.88), 0.0, 0.88);
	water_col = mix(water_col, col_foam.rgb, foam);

	// True view-space Fresnel sky reflection & crisp warm Mediterranean sun specular glint
	vec3 view_dir_v = normalize(VIEW);
	float fres = pow(1.0 - clamp(dot(view_n, view_dir_v), 0.0, 1.0), 3.6);
	water_col = mix(water_col, col_sky_ref.rgb, fres * 0.28 * (1.0 - foam * 0.75));
	vec3 sun_v = normalize((VIEW_MATRIX * vec4(normalize(sun_dir_world), 0.0)).xyz);
	vec3 half_v = normalize(sun_v + view_dir_v);
	float spec_glint = pow(max(dot(view_n, half_v), 0.0), 92.0) * (1.0 - foam);
	water_col += vec3(1.0, 0.92, 0.72) * spec_glint * 0.58;

	ALBEDO = water_col;
	NORMAL = view_n;
	ROUGHNESS = mix(0.14, 0.64, foam);
	METALLIC = 0.0;
	SPECULAR = 0.56;
}
