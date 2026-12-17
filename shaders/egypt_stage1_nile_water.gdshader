shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec4 col_shallow : source_color = vec4(0.11, 0.43, 0.42, 1.0);
uniform vec4 col_mid     : source_color = vec4(0.05, 0.30, 0.46, 1.0);
uniform vec4 col_deep    : source_color = vec4(0.02, 0.16, 0.32, 1.0);
uniform vec4 col_sky_ref : source_color = vec4(0.56, 0.68, 0.78, 1.0);
uniform vec4 col_foam    : source_color = vec4(0.86, 0.82, 0.72, 1.0);
uniform float wave_amp = 0.016;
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

	// Multi-directional crisscrossing surface wavelets & organic ripples aligned with river spline UVs (zero linear striping)
	float flow_t = TIME * current_speed;
	float ch_vel = mix(0.86, 1.12, depth_t);
	vec2 fp = vec2(v_flow_uv.x * 9.5, v_flow_uv.y * 4.2 - flow_t * 2.4 * ch_vel);
	vec2 p_a = mat2(vec2(0.82, -0.57), vec2(0.57, 0.82)) * (fp * 0.72) + vec2(0.0, -flow_t * 0.9);
	vec2 p_b = mat2(vec2(0.74, 0.67), vec2(-0.67, 0.74)) * (fp * 1.18) + vec2(1.7, -flow_t * 1.35);
	float warp = water_fbm(fp * 0.45) * 1.65;
	float w_d1 = sin(dot(fp, vec2(1.4, 1.1)) - flow_t * 3.1 + warp) * 0.5 + 0.5;
	float w_d2 = sin(dot(fp, vec2(-1.6, 0.95)) - flow_t * 2.5 - warp * 0.8) * 0.5 + 0.5;
	float f_rip = water_fbm(p_a) * 0.52 + water_fbm(p_b) * 0.48;
	float h0 = mix(f_rip, (w_d1 + w_d2) * 0.5, 0.42);

	float eps = 0.075;
	float warp_x = water_fbm((fp + vec2(eps, 0.0)) * 0.45) * 1.65;
	float warp_y = water_fbm((fp + vec2(0.0, eps)) * 0.45) * 1.65;
	float wd_x = (sin(dot(fp + vec2(eps, 0.0), vec2(1.4, 1.1)) - flow_t * 3.1 + warp_x) + sin(dot(fp + vec2(eps, 0.0), vec2(-1.6, 0.95)) - flow_t * 2.5 - warp_x * 0.8)) * 0.25 + 0.5;
	float wd_y = (sin(dot(fp + vec2(0.0, eps), vec2(1.4, 1.1)) - flow_t * 3.1 + warp_y) + sin(dot(fp + vec2(0.0, eps), vec2(-1.6, 0.95)) - flow_t * 2.5 - warp_y * 0.8)) * 0.25 + 0.5;
	float hx = mix(water_fbm(p_a + vec2(eps, 0.0)) * 0.52 + water_fbm(p_b + vec2(eps, 0.0)) * 0.48, wd_x, 0.42) - h0;
	float hy = mix(water_fbm(p_a + vec2(0.0, eps)) * 0.52 + water_fbm(p_b + vec2(0.0, eps)) * 0.48, wd_y, 0.42) - h0;
	vec3 world_n = normalize(vec3(-hx * 1.45, 1.0, -hy * 1.45));
	NORMAL = normalize((VIEW_MATRIX * vec4(world_n, 0.0)).xyz);

	// Rich Nile watercolor depth absorption: emerald-jade shallows -> turquoise mid -> deep indigo-teal channel
	vec3 water_col = mix(col_shallow.rgb, col_mid.rgb, smoothstep(0.05, 0.46, depth_t));
	water_col = mix(water_col, col_deep.rgb, smoothstep(0.45, 0.92, depth_t));
	water_col *= (0.88 + 0.26 * h0);

	// Subtle Fresnel sky sheen along ripples without blinding specular glare
	float fres = pow(1.0 - max(dot(normalize(NORMAL), normalize(VIEW)), 0.0), 4.0);
	water_col = mix(water_col, col_sky_ref.rgb, fres * 0.28);

	// Broken organic shoreline foam flecks & shimmering wavelet crest glints
	float shore_noise = water_fbm(vec2(v_flow_uv.x * 7.5 + sin(v_flow_uv.y * 2.0) * 0.4, v_flow_uv.y * 3.2 - flow_t * 1.8));
	float shore_ripple = smoothstep(0.58, 0.92, shore_t * (0.40 + 0.68 * shore_noise));
	float shoal_foam = smoothstep(0.68, 0.94, shoal_t * (0.38 + 0.65 * shore_noise));
	float crest_glint = smoothstep(0.68, 0.88, h0) * 0.22;
	float foam_mask = clamp(shore_ripple * 0.38 + shoal_foam * 0.22 + crest_glint, 0.0, 0.48);
	water_col = mix(water_col, col_foam.rgb, foam_mask);

	// Smooth alpha feathering at shorelines & branch junctions so outer mesh borders never cut sharply
	float edge_alpha = smoothstep(0.99, 0.42, shore_t * (1.0 - depth_t * 1.15));
	ALBEDO = water_col;
	ROUGHNESS = mix(0.24, 0.44, clamp(foam_mask * 0.8 + fres * 0.2, 0.0, 1.0));
	METALLIC = 0.02;
	SPECULAR = 0.28;
	ALPHA = clamp(0.88 + depth_t * 0.12, 0.84, 1.0) * edge_alpha;
}
