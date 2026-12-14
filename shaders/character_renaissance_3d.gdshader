shader_type spatial;
// LIALO Character Renaissance — Option C: 3D Woodcut Renaissance Shader (Godot 4.7.2 GL Compatibility / OpenGL 3.3)
// Renders artist-authored UV Albedo, Tangent-Space Normal, Roughness, and Emission maps
// enriched with shadow-terminator woodcut cross-hatching, warm candlelit response,
// Fresnel lantern/rim catchlights, and live battle FX (midas_gold, frost_ice, hit_flash, ok_flash).
render_mode blend_mix, depth_draw_opaque, cull_back;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform bool use_albedo_tex = true;
uniform vec4 albedo_tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);

uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform bool use_normal_tex = false;
uniform float normal_scale : hint_range(0.0, 2.0) = 1.0;

uniform sampler2D roughness_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform bool use_roughness_tex = false;
uniform float roughness_val : hint_range(0.02, 1.0) = 0.65;
uniform float metallic_val : hint_range(0.0, 1.0) = 0.0;
uniform float coat_specular : hint_range(0.0, 1.0) = 0.0;

uniform sampler2D emission_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform bool use_emission_tex = false;
uniform vec4 emission_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float emission_strength : hint_range(0.0, 8.0) = 0.0;

uniform vec4 shadow_tint : source_color = vec4(0.14, 0.10, 0.08, 1.0);
uniform vec4 ink_color : source_color = vec4(0.045, 0.028, 0.020, 1.0);
uniform vec4 rim_color : source_color = vec4(0.98, 0.76, 0.42, 1.0);

uniform float hatch_strength : hint_range(0.0, 1.0) = 0.28;
uniform float hatch_density : hint_range(20.0, 240.0) = 135.0;
uniform float rim_strength : hint_range(0.0, 1.5) = 0.36;
uniform float contour_ink_strength : hint_range(0.0, 1.0) = 0.22;

// Live BattleTable3D combat FX uniforms
uniform float midas_gold : hint_range(0.0, 1.0) = 0.0;
uniform float frost_ice : hint_range(0.0, 1.0) = 0.0;
uniform float hit_flash : hint_range(0.0, 1.0) = 0.0;
uniform float ok_flash : hint_range(0.0, 1.0) = 0.0;
uniform float lantern_pulse = 1.0;

void fragment() {
	vec3 tex_rgb = vec3(1.0);
	if (use_albedo_tex) {
		tex_rgb = texture(albedo_tex, UV).rgb;
	}
	vec3 base = tex_rgb * albedo_tint.rgb;

	if (use_normal_tex) {
		NORMAL_MAP = texture(normal_tex, UV).rgb;
		NORMAL_MAP_DEPTH = normal_scale;
	}

	float r_val = roughness_val;
	if (use_roughness_tex) {
		r_val = clamp(texture(roughness_tex, UV).r, 0.04, 0.98);
	}

	// Live battle FX preserving woodcut readability
	float luma = dot(base, vec3(0.299, 0.587, 0.114));
	if (midas_gold > 0.001) {
		vec3 gold_col = vec3(0.95, 0.74, 0.24) * (0.45 + 0.60 * luma);
		base = mix(base, gold_col, midas_gold * 0.88);
		r_val = mix(r_val, 0.28, midas_gold * 0.75);
	}
	if (frost_ice > 0.001) {
		vec3 ice_col = vec3(0.60, 0.86, 1.0) * (0.50 + 0.54 * luma);
		base = mix(base, ice_col, frost_ice * 0.84);
		r_val = mix(r_val, 0.24, frost_ice * 0.70);
	}
	if (hit_flash > 0.001) {
		base = mix(base, vec3(1.0, 0.34, 0.18), hit_flash * 0.55);
	}
	if (ok_flash > 0.001) {
		base = mix(base, vec3(0.32, 0.96, 0.68), ok_flash * 0.42);
	}

	vec3 em_rgb = emission_color.rgb * emission_strength;
	if (use_emission_tex) {
		em_rgb = texture(emission_tex, UV).rgb * max(emission_strength, 1.0);
	}

	ALBEDO = base;
	ROUGHNESS = r_val;
	METALLIC = clamp(metallic_val + midas_gold * 0.50, 0.0, 1.0);
	SPECULAR = mix(0.22, 0.85, max(coat_specular, 1.0 - r_val));
	EMISSION = em_rgb
		+ vec3(0.16, 0.92, 0.60) * ok_flash * 0.45
		+ vec3(0.96, 0.24, 0.08) * hit_flash * 0.60
		+ vec3(0.22, 0.60, 0.88) * frost_ice * 0.22
		+ vec3(0.38, 0.26, 0.04) * midas_gold * 0.20;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float lit = ndl * ATTENUATION;
	float ndotv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);

	// Smooth painterly woodcut tonal curve (never flat plastic)
	float band_mid = smoothstep(-0.18, 0.32, lit);
	float band_hi = smoothstep(0.55, 0.88, lit);

	// Crisp UV-anchored woodcut hatching emerging strictly in shadow terminator
	float wobble = sin(UV.y * 28.0 + UV.x * 22.0) * 0.32;
	float d1 = (UV.x * 0.76 + UV.y * 0.65) * hatch_density + wobble;
	float d2 = (UV.x * 0.64 - UV.y * 0.77) * (hatch_density * 0.92) - wobble * 0.7;
	float s1 = smoothstep(0.18, 0.62, abs(sin(d1)));
	float s2 = smoothstep(0.22, 0.66, abs(sin(d2)));
	float shadow_mask = clamp(1.0 - band_mid, 0.0, 1.0);
	float hatch_mul = mix(1.0, mix(1.0 - 0.55 * hatch_strength, 1.0, s1 * mix(1.0, s2, shadow_mask)), shadow_mask * 0.85);

	vec3 ramp = mix(shadow_tint.rgb, vec3(0.76, 0.72, 0.66), band_mid);
	ramp = mix(ramp, vec3(0.84, 0.79, 0.71), band_hi * 0.22);

	float edge_ink = smoothstep(0.28, 0.05, ndotv) * contour_ink_strength * (1.0 - band_hi * 0.45);
	vec3 diff = ALBEDO * ramp * hatch_mul;
	diff = mix(diff, ink_color.rgb, clamp(edge_ink * 0.62, 0.0, 0.62));
	DIFFUSE_LIGHT += diff * LIGHT_COLOR / PI * 0.82;

	// Physically grounded specular / wet-eye catchlight driven by ROUGHNESS
	float gloss = clamp(1.0 - ROUGHNESS, 0.02, 0.96);
	if (gloss > 0.14) {
		vec3 H = normalize(LIGHT + VIEW);
		float ndh = max(dot(NORMAL, H), 0.0);
		float shininess = mix(12.0, 140.0, gloss * gloss);
		float spec = pow(ndh, shininess) * gloss * 0.85 * max(lit, 0.0);
		SPECULAR_LIGHT += LIGHT_COLOR * spec;
	}

	// Warm candlelight / teal lantern Fresnel silhouette catchlight
	float rim = pow(1.0 - ndotv, 2.8) * smoothstep(-0.25, 0.55, lit) * rim_strength * lantern_pulse * ATTENUATION;
	DIFFUSE_LIGHT += rim_color.rgb * LIGHT_COLOR * rim * 0.45;
}
