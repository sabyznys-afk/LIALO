shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

// Triplanar / world-space historical terrain shader for LIALO 3D Regional Maps.
// Replaces flat stretched 2D map textures with crisp height-, slope-, and river-driven
// hand-painted ink & wash biome transitions compatible with OpenGL 3.3.

uniform sampler2D tex_low : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_mid : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_slope : source_color, filter_linear_mipmap_anisotropic, repeat_enable;

uniform vec4 col_water_bed : source_color = vec4(0.18, 0.24, 0.22, 1.0);
uniform vec4 col_low : source_color = vec4(0.76, 0.65, 0.44, 1.0);
uniform vec4 col_mid : source_color = vec4(0.42, 0.50, 0.29, 1.0);
uniform vec4 col_high : source_color = vec4(0.58, 0.53, 0.46, 1.0);
uniform vec4 col_slope : source_color = vec4(0.36, 0.31, 0.27, 1.0);

uniform float tex_scale = 0.16;
uniform float water_level = 0.02;
uniform float ridge_height = 1.45;
uniform float ink_strength = 0.16;

varying vec3 v_world_pos;
varying vec3 v_world_nrm;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_nrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

vec3 sample_triplanar(sampler2D tex, vec3 p, vec3 n) {
	vec3 w = pow(abs(n), vec3(4.0));
	w /= max(0.0001, w.x + w.y + w.z);
	vec3 cx = texture(tex, p.zy * tex_scale).rgb;
	vec3 cy = texture(tex, p.xz * tex_scale).rgb;
	vec3 cz = texture(tex, p.xy * tex_scale).rgb;
	return cx * w.x + cy * w.y + cz * w.z;
}

void fragment() {
	vec3 n = normalize(v_world_nrm);
	float h = v_world_pos.y;
	float flatness = clamp(n.y, 0.0, 1.0);
	float slope_mask = smoothstep(0.84, 0.56, flatness);

	vec3 low_tex = sample_triplanar(tex_low, v_world_pos, n);
	vec3 mid_tex = sample_triplanar(tex_mid, v_world_pos, n);
	vec3 slope_tex = sample_triplanar(tex_slope, v_world_pos, n);

	float low_luma = clamp(dot(low_tex, vec3(0.333)) * 0.55 + 0.62, 0.48, 1.15);
	float mid_luma = clamp(dot(mid_tex, vec3(0.333)) * 0.58 + 0.58, 0.45, 1.15);
	float slope_luma = clamp(dot(slope_tex, vec3(0.333)) * 0.65 + 0.50, 0.40, 1.12);

	vec3 low_c = col_low.rgb * low_luma;
	vec3 mid_c = col_mid.rgb * mid_luma;
	vec3 high_c = col_high.rgb * slope_luma;
	vec3 cliff_c = col_slope.rgb * slope_luma;

	// Smooth height biome blend
	float t_mid = smoothstep(water_level + 0.08, water_level + 0.55, h);
	float t_high = smoothstep(ridge_height * 0.55, ridge_height * 1.25, h);
	vec3 base_c = mix(low_c, mid_c, t_mid);
	base_c = mix(base_c, high_c, t_high);

	// Subaqueous shoreline bed transition
	float bed_t = smoothstep(water_level + 0.04, water_level - 0.22, h);
	base_c = mix(base_c, col_water_bed.rgb * low_luma, bed_t * 0.85);

	// Cliff / steep escarpment rock strata
	base_c = mix(base_c, cliff_c, slope_mask * 0.86);

	// Subtle carved woodcut topographic contour lines on elevated relief
	float contour = abs(fract(h * 2.2) - 0.5) * 2.0;
	float contour_line = (1.0 - smoothstep(0.0, 0.09, contour)) * smoothstep(water_level + 0.15, ridge_height * 0.9, h);
	base_c = mix(base_c, vec3(0.11, 0.08, 0.05), contour_line * ink_strength);

	ALBEDO = clamp(base_c, vec3(0.02), vec3(0.96));
	ROUGHNESS = mix(0.86, 0.94, slope_mask);
	METALLIC = 0.0;
}
