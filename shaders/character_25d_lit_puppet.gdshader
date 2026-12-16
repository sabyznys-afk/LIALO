shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_opaque, shadows_disabled, unshaded;

uniform sampler2D body_tex : source_color, filter_linear_mipmap;
uniform sampler2D glow_tex : source_color, filter_linear_mipmap;
uniform float sway_amp = 0.014;
uniform float lantern_pulse = 1.65;
uniform vec4 rim_cyan : source_color = vec4(0.32, 0.86, 0.90, 1.0);
uniform vec4 candle_color : source_color = vec4(1.0, 0.72, 0.36, 1.0);
uniform vec3 candle_dir = vec3(-0.45, 0.55, 0.70);
uniform float ok_flash = 0.0;
uniform float hit_flash = 0.0;
uniform float midas_gold = 0.0;
uniform float frost_ice = 0.0;
uniform float bottom_fade_start = 0.92;
uniform float ao_bottom_strength = 0.54;
uniform float ao_bottom_start = 0.76;
uniform int layer_role = 0; // 0 = torso, 1 = head, 2 = prop

varying vec2 v_uv;

void vertex() {
	v_uv = UV;
	float role_scale = (layer_role == 0) ? 1.0 : ((layer_role == 2) ? 1.35 : 0.35);
	float breath = sin(TIME * 1.9 + UV.y * 3.1) * 0.007 * (1.0 - UV.y);
	float hem = smoothstep(0.42, 1.0, UV.y);
	VERTEX.x += sin(TIME * 2.1 + UV.y * 6.0) * sway_amp * hem * role_scale;
	VERTEX.z += cos(TIME * 1.6 + UV.x * 5.0 + UV.y * 4.2) * (sway_amp * 0.65 * role_scale + abs(breath));
}

void fragment() {
	vec4 body = texture(body_tex, v_uv);
	// Derive subtle hand-inked cross-hatching relief normal from luminance gradients before any discard
	float lum_c = dot(body.rgb, vec3(0.299, 0.587, 0.114));
	float lum_dx = dFdx(lum_c);
	float lum_dy = dFdy(lum_c);
	if (body.a < 0.06) {
		discard;
	}
	vec4 glow = texture(glow_tex, v_uv);
	float ndv = clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0);
	float fres = pow(1.0 - ndv, 2.2);

	// Soft bottom contact fade where torso tucks behind the padded tavern table edge
	float hem_dissolve = 1.0 - smoothstep(bottom_fade_start, 0.995, v_uv.y);
	float alpha_out = clamp(body.a * (0.35 + 0.65 * hem_dissolve), 0.0, 1.0);
	if (alpha_out < 0.05) {
		discard;
	}

	vec3 relief_n = normalize(vec3(-lum_dx * 16.0, -lum_dy * 16.0, 1.0));
	float candle_ndotl = clamp(dot(relief_n, normalize(candle_dir)), 0.0, 1.0);
	float flicker = 0.88 + 0.12 * sin(TIME * 7.3) + 0.06 * cos(TIME * 13.7);
	vec3 candle_lit = candle_color.rgb * (0.24 * candle_ndotl * flicker);

	// Table-edge contact ambient occlusion darkening at lower torso
	float ao_mask = (layer_role == 0) ? smoothstep(ao_bottom_start, 0.98, v_uv.y) : 0.0;
	float ao_factor = 1.0 - ao_mask * ao_bottom_strength;

	float pulse = 0.86 + 0.20 * sin(TIME * 3.4) + 0.10 * sin(TIME * 7.8) + ok_flash * 0.85;
	vec3 ink_col = body.rgb * vec3(0.90, 0.85, 0.80) * ao_factor * (0.86 + ok_flash * 0.18) + body.rgb * candle_lit;
	vec3 glow_add = glow.rgb * glow.a * (lantern_pulse * 0.52 * pulse) + rim_cyan.rgb * fres * (0.09 + ok_flash * 0.42);
	vec3 final_col = ink_col + glow_add;

	if (midas_gold > 0.001) {
		float glint = pow(clamp(0.5 + 0.5 * sin(v_uv.x * 26.0 + v_uv.y * 18.0 - TIME * 4.5), 0.0, 1.0), 4.0);
		vec3 gold_dark = vec3(0.26, 0.15, 0.02);
		vec3 gold_mid = vec3(0.98, 0.74, 0.18);
		vec3 gold_hi = vec3(1.18, 0.98, 0.52);
		vec3 statue = mix(gold_dark, gold_mid, smoothstep(0.06, 0.52, lum_c));
		statue = mix(statue, gold_hi, smoothstep(0.50, 0.92, lum_c));
		statue += vec3(0.45, 0.34, 0.08) * (fres * 0.75 + glint * 0.42);
		final_col = mix(final_col, statue, clamp(midas_gold, 0.0, 1.0));
	}

	if (frost_ice > 0.001) {
		float facet = abs(sin((v_uv.x * 22.0 + v_uv.y * 16.0)) * cos((v_uv.x * 14.0 - v_uv.y * 28.0)));
		vec3 ice_deep = vec3(0.08, 0.28, 0.46);
		vec3 ice_mid = vec3(0.46, 0.88, 1.0);
		vec3 ice_hi = vec3(0.94, 0.99, 1.05);
		vec3 frozen = mix(ice_deep, ice_mid, smoothstep(0.05, 0.55, lum_c));
		frozen = mix(frozen, ice_hi, smoothstep(0.55, 0.95, lum_c) * 0.85 + fres * 0.65 + smoothstep(0.55, 0.92, facet) * 0.45);
		final_col = mix(final_col, frozen, clamp(frost_ice, 0.0, 1.0));
	}

	if (hit_flash > 0.001) {
		final_col = mix(final_col, vec3(1.05, 0.36, 0.28), clamp(hit_flash * 0.75, 0.0, 0.85));
	}

	ALBEDO = final_col;
	ALPHA = alpha_out;
}
