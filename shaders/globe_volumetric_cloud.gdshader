shader_type spatial;
render_mode blend_mix, cull_back, depth_draw_never, unshaded;

// LIALO Neon Upscale — 10x Volumetric 3D Cumulus Cloud Shader (OpenGL 3.3 safe)
// Soft FBM billow displacement, wrap-diffuse sunlit tops, cool slate undersides,
// forward silver-lining scattering, and soft Fresnel edge feathering.

uniform float time_sec = 0.0;
uniform vec3 sun_dir = vec3(0.55, 0.45, 0.70);
uniform float cam_altitude = 4.0;
uniform float cloud_density = 0.95;
uniform vec3 cloud_tint = vec3(0.99, 0.97, 0.92);
uniform vec3 shadow_tint = vec3(0.42, 0.48, 0.60);

varying vec3 v_world_pos;
varying vec3 v_world_nrm;

float hash31_vc(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float noise3_vc(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(hash31_vc(i), hash31_vc(i + vec3(1.0, 0.0, 0.0)), f.x),
			mix(hash31_vc(i + vec3(0.0, 1.0, 0.0)), hash31_vc(i + vec3(1.0, 1.0, 0.0)), f.x), f.y),
		mix(mix(hash31_vc(i + vec3(0.0, 0.0, 1.0)), hash31_vc(i + vec3(1.0, 0.0, 1.0)), f.x),
			mix(hash31_vc(i + vec3(0.0, 1.0, 1.0)), hash31_vc(i + vec3(1.0, 1.0, 1.0)), f.x), f.y),
		f.z
	);
}

float fbm3_vc(vec3 p) {
	float v = 0.0;
	float a = 0.52;
	for (int i = 0; i < 3; i++) {
		v += a * noise3_vc(p);
		p = p * 2.07 + vec3(3.7, 7.1, 1.9);
		a *= 0.48;
	}
	return v;
}

void vertex() {
	vec3 w_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 warp = vec3(
		fbm3_vc(w_pos * 0.85 + vec3(time_sec * 0.09, 0.0, 0.0)),
		fbm3_vc(w_pos * 0.85 + vec3(0.0, -time_sec * 0.06, 3.1)),
		fbm3_vc(w_pos * 0.85 + vec3(5.2, 0.0, time_sec * 0.08))
	) - vec3(0.5);
	float billow = fbm3_vc(w_pos * 1.55 + warp * 1.35 + vec3(time_sec * 0.14, -time_sec * 0.07, time_sec * 0.11));
	VERTEX += NORMAL * ((billow - 0.46) * 0.28);
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_nrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 n_surf = normalize(v_world_nrm);
	vec3 sphere_up = normalize(v_world_pos);
	vec3 s_dir = normalize(sun_dir);
	vec3 v_dir = normalize(VIEW);

	// Multi-scale domain-warped cottony cumulus turbulence
	vec3 w_warp = vec3(
		noise3_vc(v_world_pos * 1.4 + vec3(2.3, 0.0, -1.1)),
		noise3_vc(v_world_pos * 1.4 + vec3(-1.7, 4.1, 0.8)),
		noise3_vc(v_world_pos * 1.4 + vec3(0.9, -2.5, 3.3))
	) - vec3(0.5);
	float billow_hi = fbm3_vc(v_world_pos * 2.5 + w_warp * 1.15 + vec3(time_sec * 0.18, 0.0, -time_sec * 0.12));
	float billow_fine = noise3_vc(v_world_pos * 6.2 + w_warp * 0.9 - vec3(time_sec * 0.24, time_sec * 0.10, 0.0));
	float tuft = clamp(billow_hi * 0.65 + billow_fine * 0.35, 0.0, 1.0);

	// Perturb normal for rich 3D puff relief
	vec3 n_pert = normalize(n_surf + vec3(billow_hi - 0.5, billow_fine - 0.5, billow_hi - 0.5) * 0.95);

	// Wrap-diffuse sunlight + globe-up skylight + cool slate cumulus underside
	float ndotl = dot(n_pert, s_dir);
	float sun_wrap = smoothstep(-0.15, 0.70, ndotl);
	float sky_top = smoothstep(-0.25, 0.85, dot(n_pert, sphere_up));
	float day_mask = smoothstep(-0.28, 0.48, dot(sphere_up, s_dir));

	// Warm golden terminator & silver-lining forward scatter
	float terminator = exp(-pow(dot(sphere_up, s_dir) * 3.6, 2.0));
	vec3 s_view = normalize((VIEW_MATRIX * vec4(s_dir, 0.0)).xyz);
	float silver = pow(max(dot(-v_dir, s_view), 0.0), 4.0) * (1.0 - abs(dot(NORMAL, v_dir))) * 0.48;

	vec3 lit_col = mix(cloud_tint, vec3(1.0, 0.90, 0.72), terminator * 0.55);
	vec3 base_c = mix(shadow_tint, lit_col, clamp(sun_wrap * 0.72 + sky_top * 0.28, 0.0, 1.0));
	base_c *= mix(0.62, 1.04, day_mask);
	base_c += vec3(1.0, 0.96, 0.88) * (silver + tuft * 0.08 * sun_wrap);

	// Soft Fresnel edge feathering + ragged FBM silhouette erosion (breaks oval outlines)
	float ndotv = clamp(abs(dot(NORMAL, v_dir)), 0.0, 1.0);
	float edge_feather = pow(ndotv, 1.25);
	float alpha_tuft = smoothstep(0.40, 0.64, tuft * 0.86 + 0.20 * edge_feather);
	float dist_boost = mix(0.90, 0.98, smoothstep(1.5, 6.0, cam_altitude));

	ALBEDO = clamp(base_c, vec3(0.0), vec3(1.0));
	ALPHA = clamp(edge_feather * alpha_tuft * cloud_density * dist_boost, 0.0, 0.97);
}
