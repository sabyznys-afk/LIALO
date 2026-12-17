shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// OpenGL 3.3 Compatibility safe Mediterranean Tyrrhenian Sea shader.
// Vertex COLOR.r carries normalized coastal depth (0.0 = shoreline, 1.0 = deep open water).

uniform vec4 col_shallow : source_color = vec4(0.17, 0.65, 0.64, 1.0);
uniform vec4 col_mid : source_color = vec4(0.07, 0.36, 0.54, 1.0);
uniform vec4 col_deep : source_color = vec4(0.027, 0.145, 0.275, 1.0);
uniform vec4 col_foam : source_color = vec4(0.92, 0.96, 0.95, 1.0);
uniform vec4 col_sky_ref : source_color = vec4(0.76, 0.84, 0.92, 1.0);
uniform float wave_amp = 0.055;
uniform float wave_speed = 1.05;

varying float v_depth;
varying vec3 v_world_pos;
varying float v_crest;

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float depth_t = clamp(COLOR.r, 0.0, 1.0);
	float shore_damp = smoothstep(0.0, 0.22, depth_t);
	float w1 = sin(wp.x * 0.42 + wp.z * 0.18 + TIME * wave_speed);
	float w2 = cos(wp.x * 0.27 - wp.z * 0.34 + TIME * wave_speed * 1.28);
	float swell = (w1 * 0.6 + w2 * 0.4) * wave_amp * (0.28 + 0.72 * shore_damp);
	VERTEX.y += swell;
	v_depth = depth_t;
	v_world_pos = wp;
	v_crest = (w1 * 0.5 + w2 * 0.5);
}

void fragment() {
	// Crisp diagonal Mediterranean wave swells (no circular egg-crate blotches)
	vec2 p = v_world_pos.xz;
	float t = TIME * wave_speed;
	float s1 = sin(p.x * 0.72 + p.y * 0.24 - t * 1.15);
	float s2 = sin(p.x * 1.38 - p.y * 0.36 - t * 1.55);
	float s3 = cos(p.x * 2.40 + p.y * 0.90 + t * 1.85);
	vec3 ripple_n = normalize(vec3((s1 * 0.055 + s2 * 0.032 + s3 * 0.018), 1.0, (s2 * 0.025 - s3 * 0.018)));

	// Rich saturated turquoise -> cerulean -> deep Tyrrhenian cobalt depth gradient
	float d = clamp(v_depth, 0.0, 1.0);
	vec3 water_col = mix(col_shallow.rgb, col_mid.rgb, smoothstep(0.03, 0.32, d));
	water_col = mix(water_col, col_deep.rgb, smoothstep(0.28, 0.88, d));

	// Gentle sunlit linear wave bands (restrained, natural sea motion)
	float band = smoothstep(0.55, 0.98, s1 * 0.6 + s2 * 0.4) * 0.075 * (0.25 + 0.75 * d);
	water_col += vec3(0.45, 0.68, 0.82) * band;

	// Crisp animated shoreline surf foam strictly hugging the Italian coast (d < 0.16)
	float foam_wave = sin(d * 42.0 - t * 2.1 + s2 * 1.1);
	float foam_ribbon = smoothstep(0.66, 0.98, foam_wave) * (1.0 - smoothstep(0.02, 0.15, d));
	float surf_edge = (1.0 - smoothstep(0.0, 0.038, d)) * (0.70 + 0.30 * sin(p.y * 0.85 - t * 1.6));
	float foam = clamp(max(foam_ribbon * 0.58, surf_edge * 0.82), 0.0, 0.85);
	water_col = mix(water_col, col_foam.rgb, foam);

	// Very restrained sky Fresnel (keeps deep water rich blue, never milky grey!)
	float fres = pow(1.0 - clamp(dot(normalize(VIEW), vec3(0.0, 1.0, 0.0)), 0.0, 1.0), 4.0);
	water_col = mix(water_col, vec3(0.52, 0.72, 0.86), fres * 0.14 * (1.0 - foam * 0.7));

	ALBEDO = water_col;
	NORMAL = normalize(mix(NORMAL, ripple_n, 0.28));
	ROUGHNESS = mix(0.20, 0.62, foam);
	METALLIC = 0.0;
	SPECULAR = 0.42;
}
