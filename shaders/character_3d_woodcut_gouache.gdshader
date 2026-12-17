shader_type spatial;
// True-3D Hand-Inked Woodcut & Gouache Character Shader (Godot 4.7 GL Compatibility).
// Uses object-space triplanar sampling so sculpted Blender meshes (with or without UVs)
// display crisp ink crosshatching, painterly gouache warmth, calligraphic ridge contours,
// and live battle FX (midas_gold, frost_ice, hit_flash, ok_flash) without plastic glare.
render_mode blend_mix, depth_draw_opaque, cull_back;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform bool use_texture = true;
uniform vec4 albedo_tint : source_color = vec4(0.84, 0.74, 0.62, 1.0);
uniform vec4 shadow_tint : source_color = vec4(0.14, 0.09, 0.07, 1.0);
uniform vec4 highlight_tint : source_color = vec4(1.0, 0.94, 0.80, 1.0);
uniform vec4 ink_color : source_color = vec4(0.035, 0.022, 0.018, 1.0);
uniform vec4 rim_color : source_color = vec4(1.0, 0.74, 0.34, 1.0);
uniform vec4 emission_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);

uniform float triplanar_scale = 3.2;
uniform float hatch_strength : hint_range(0.0, 1.5) = 0.78;
uniform float hatch_density = 56.0;
uniform float contour_ink_strength : hint_range(0.0, 1.5) = 0.72;
uniform float gouache_warmth : hint_range(0.0, 1.0) = 0.35;
uniform float metallic_sheen : hint_range(0.0, 1.0) = 0.0;
uniform float rim_strength : hint_range(0.0, 1.5) = 0.42;
uniform float ao_ink_strength : hint_range(0.0, 1.0) = 0.55;

uniform float midas_gold : hint_range(0.0, 1.0) = 0.0;
uniform float frost_ice : hint_range(0.0, 1.0) = 0.0;
uniform float hit_flash : hint_range(0.0, 1.0) = 0.0;
uniform float ok_flash : hint_range(0.0, 1.0) = 0.0;
uniform float lantern_pulse = 1.0;

varying vec3 v_local_pos;
varying vec3 v_local_norm;

void vertex() {
	v_local_pos = VERTEX;
	v_local_norm = NORMAL;
}

void fragment() {
	vec3 n_abs = abs(normalize(v_local_norm));
	vec3 w = pow(n_abs, vec3(4.0));
	w /= max(w.x + w.y + w.z, 0.0001);

	vec3 tp = v_local_pos * triplanar_scale;
	vec3 tex_rgb = vec3(0.88);
	if (use_texture) {
		vec3 tex_yz = texture(albedo_tex, tp.zy).rgb;
		vec3 tex_xz = texture(albedo_tex, tp.xz).rgb;
		vec3 tex_xy = texture(albedo_tex, tp.xy).rgb;
		tex_rgb = tex_yz * w.x + tex_xz * w.y + tex_xy * w.z;
	}

	// Combine hand-inked woodcut texture tooth with character gouache palette
	vec3 base = tex_rgb * albedo_tint.rgb;
	// Slight rag-paper tooth variation so planes look painted rather than flat plastic
	float paper = sin(tp.x * 29.0 + sin(tp.y * 17.0) * 1.4) * cos(tp.z * 27.0 - tp.x * 11.0) * 0.018;
	// Subtle downward overhang crevice ink shading
	float overhang = 1.0 - clamp(normalize(v_local_norm).y * 0.5 + 0.5, 0.0, 1.0);
	base *= (1.0 - overhang * ao_ink_strength * 0.24);
	base = clamp(base + vec3(paper), vec3(0.02), vec3(1.0));

	// Live battle FX preserving woodcut ink contrast
	float tex_luma = dot(tex_rgb, vec3(0.299, 0.587, 0.114));
	if (midas_gold > 0.001) {
		vec3 gold_col = vec3(0.96, 0.75, 0.24) * (0.48 + 0.56 * tex_luma);
		base = mix(base, gold_col, midas_gold * 0.88);
	}
	if (frost_ice > 0.001) {
		vec3 ice_col = vec3(0.62, 0.88, 1.0) * (0.50 + 0.54 * tex_luma);
		base = mix(base, ice_col, frost_ice * 0.84);
	}
	if (hit_flash > 0.001) {
		base = mix(base, vec3(1.0, 0.34, 0.18), hit_flash * 0.58);
	}
	if (ok_flash > 0.001) {
		base = mix(base, vec3(0.32, 0.96, 0.68), ok_flash * 0.45);
	}

	float eff_metal = clamp(metallic_sheen + midas_gold * 0.55, 0.0, 1.0);
	ALBEDO = base;
	ROUGHNESS = mix(0.92, 0.48, eff_metal);
	METALLIC = 0.0;
	SPECULAR = 0.05;
	EMISSION = emission_color.rgb
		+ vec3(0.16, 0.92, 0.60) * ok_flash * 0.52
		+ vec3(0.96, 0.24, 0.08) * hit_flash * 0.65
		+ vec3(0.22, 0.60, 0.88) * frost_ice * 0.24
		+ vec3(0.38, 0.26, 0.04) * midas_gold * 0.22;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float lit = ndl * ATTENUATION;
	float ndotv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);

	// 3 painterly gouache tonal bands with rich sculptural side-shadow crosshatching
	float band_mid = smoothstep(-0.10, 0.28, lit);
	float band_hi = smoothstep(0.54, 0.78, lit);

	// Object-space dominant-axis projection for seamless dual woodcut crosshatching
	vec3 na = abs(normalize(v_local_norm));
	vec2 h_uv = v_local_pos.xy;
	if (na.x >= na.y && na.x >= na.z) {
		h_uv = v_local_pos.zy;
	} else if (na.y > na.x && na.y >= na.z) {
		h_uv = v_local_pos.xz;
	}

	float wobble = sin(h_uv.y * 19.0 + h_uv.x * 13.0) * 0.38;
	float diag_a = (h_uv.x * 0.78 + h_uv.y * 0.62) * hatch_density + wobble;
	float diag_b = (h_uv.x * 0.62 - h_uv.y * 0.78) * (hatch_density * 0.92) - wobble * 0.7;

	float stroke_a = smoothstep(0.20, 0.62, abs(sin(diag_a)));
	float stroke_b = smoothstep(0.24, 0.66, abs(sin(diag_b)));

	float shadow_mask = clamp(1.0 - band_mid, 0.0, 1.0);
	float mid_mask = clamp(band_mid * (1.0 - band_hi), 0.0, 1.0);

	float h_mid = mix(1.0 - 0.28 * hatch_strength, 1.0, stroke_a);
	float h_deep = mix(1.0 - 0.68 * hatch_strength, 1.0, stroke_a * stroke_b);
	float hatch_mul = mix(1.0, h_mid, mid_mask);
	hatch_mul = mix(hatch_mul, h_deep, shadow_mask);

	// Warm gouache shadow -> midtone -> highlight ramp calibrated for candlelit tavern chiaroscuro
	vec3 warm_hi = mix(vec3(0.92, 0.85, 0.74), highlight_tint.rgb, gouache_warmth);
	vec3 ramp = mix(shadow_tint.rgb * 0.82, vec3(0.76, 0.69, 0.60), band_mid);
	ramp = mix(ramp, warm_hi, band_hi * 0.85);

	// Interior calligraphic woodcut contour line on grazing curved ridges (nose, brows, cloak folds)
	float edge_ink = smoothstep(0.32, 0.08, ndotv) * contour_ink_strength * (1.0 - band_hi * 0.45);
	vec3 lit_surface = ALBEDO * ramp * hatch_mul;
	lit_surface = mix(lit_surface, ink_color.rgb, clamp(edge_ink * 0.72, 0.0, 0.82));

	// Tempered diffuse gain prevents harsh yellow-white blowout under candlelit spots
	DIFFUSE_LIGHT += lit_surface * LIGHT_COLOR / PI * 0.56;

	// Brushed gouache metal gleam for gold/steel crowns & armor (zero plastic sheen)
	float eff_metal = clamp(metallic_sheen + midas_gold * 0.60, 0.0, 1.0);
	if (eff_metal > 0.05) {
		vec3 H = normalize(LIGHT + VIEW);
		float ndh = max(dot(NORMAL, H), 0.0);
		float gleam = smoothstep(0.86, 0.96, ndh) * eff_metal * 0.36 * ATTENUATION;
		DIFFUSE_LIGHT += highlight_tint.rgb * LIGHT_COLOR * gleam;
	}

	// Tavern candlelight / spectral cyan lantern silhouette catchlight
	float rim = pow(1.0 - ndotv, 2.8) * smoothstep(-0.22, 0.55, lit) * rim_strength * lantern_pulse * ATTENUATION;
	DIFFUSE_LIGHT += rim_color.rgb * LIGHT_COLOR * rim * 0.30;
}
