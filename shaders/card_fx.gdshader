shader_type spatial;
// LIALO Wave H1 — Distinct Dark-Fantasy Card Material Shader (gl_compatibility):
//   0 = NORMAL (illuminated woodcut parchment & hairline gold-leaf)
//   1 = MAGE (Runecaster: bold luminous violet-cyan aura, counter-rotating astrolabe rune rings, flame wisps)
//   2 = KNIGHT (Mistblade: full-surface brushed Damascus forged steel plate, 8 corner/edge iron rivets, dual steel glint)
//   3 = MERCHANT (Guildsman: burnished 24k gold-leaf embossed bullion rim & coin glints)
//   4 = THIEF (Cutpurse: dark smoked obsidian shadow-cloak, creeping FBM curl-smoke tendrils, razor edge glint)

uniform vec4 albedo : source_color = vec4(0.95, 0.92, 0.85, 1.0);
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform bool use_texture = false;
uniform int edition_id = 0; // 0=Normal, 1=Mage, 2=Knight, 3=Merchant, 4=Thief
uniform float hover_glow = 0.0;
uniform vec2 tilt_vec = vec2(0.0, 0.0);
uniform vec4 accent_color : source_color = vec4(1.0, 0.84, 0.32, 1.0);
uniform float is_power_card = 0.0;
uniform float is_back = 0.0;
uniform float debuffed = 0.0;
uniform float playable = 1.0;
uniform float mage_charge = 0.0;
uniform float mist_shroud = 0.0;
uniform float on_table = 0.0;

float hash2(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i), hash2(i + vec2(1.0, 0.0)), f.x), mix(hash2(i + vec2(0.0, 1.0)), hash2(i + vec2(1.0, 1.0)), f.x), f.y);
}

float fbm(vec2 p) {
	float v = vnoise(p) * 0.60;
	v += vnoise(p * 2.11 + vec2(4.3, 1.7)) * 0.28;
	v += vnoise(p * 4.37 - vec2(2.1, 5.4)) * 0.12;
	return v;
}

void fragment() {
	vec2 uv = UV;
	// Living botanical border on 3D Power Cards (gentle stem sway + periodic rose bloom open/close pulse)
	if (is_power_card > 0.5 && is_back < 0.5 && use_texture) {
		float in_x = step(0.165, uv.x) * step(uv.x, 0.835);
		float in_y = step(0.135, uv.y) * step(uv.y, 0.830);
		float center_hole = in_x * in_y;
		float seal_d = length((uv - vec2(0.5, 0.084)) * vec2(1.0, 1.50));
		float in_seal = 1.0 - smoothstep(0.080, 0.098, seal_d);
		float cart_x = smoothstep(0.14, 0.18, uv.x) * (1.0 - smoothstep(0.82, 0.86, uv.x));
		float cart_y = smoothstep(0.815, 0.840, uv.y) * (1.0 - smoothstep(0.940, 0.960, uv.y));
		float f_mask = clamp((1.0 - center_hole) * (1.0 - in_seal) * (1.0 - cart_x * cart_y), 0.0, 1.0);
		vec2 rose_c[10] = vec2[](
			vec2(0.10, 0.07), vec2(0.90, 0.07), vec2(0.10, 0.92), vec2(0.90, 0.92),
			vec2(0.085, 0.27), vec2(0.915, 0.27), vec2(0.085, 0.51), vec2(0.915, 0.51),
			vec2(0.085, 0.74), vec2(0.915, 0.74)
		);
		float stem_ph = uv.y * 14.0 + uv.x * 9.0;
		vec2 uv_off = vec2(sin(TIME * 1.15 + stem_ph) * 0.0020 + cos(TIME * 0.72 + uv.y * 8.0) * 0.0010, cos(TIME * 0.95 + uv.x * 13.0) * 0.0015) * f_mask;
		for (int ri = 0; ri < 10; ri++) {
			vec2 r_d = (uv - rose_c[ri]) * vec2(1.0, 1.50);
			float r_len = length(r_d);
			float r_w = exp(-(r_len * r_len) / 0.0022) * smoothstep(0.004, 0.032, r_len);
			float open_t = smoothstep(-0.25, 0.90, sin(TIME * 0.70 + float(ri) * 0.87));
			vec2 r_dir = (r_len > 0.0001) ? (r_d / r_len) : vec2(0.0);
			uv_off -= r_dir * ((open_t - 0.5) * 2.0) * 0.0068 * r_w * f_mask;
		}
		uv = clamp(uv + uv_off, vec2(0.002), vec2(0.998));
	}
	// Subtle live magical UV ripple along outer edges of Mage cards
	if (edition_id == 1 && is_back < 0.5) {
		float edge_w = smoothstep(0.26, 0.48, length(uv - vec2(0.5)));
		float mag_wave = sin(uv.y * 24.0 - TIME * 4.2 + uv.x * 10.0) * 0.0028 * (0.45 + mage_charge * 0.85) * edge_w;
		uv = clamp(uv + vec2(mag_wave, mag_wave * 0.6), vec2(0.002), vec2(0.998));
	}

	float tbl = clamp(on_table, 0.0, 1.0);
	float eff_hover = hover_glow * (1.0 - tbl);

	vec4 tex_c = albedo;
	if (use_texture) {
		float tint_mix = (is_back > 0.5) ? 0.04 : 0.12;
		tex_c = texture(albedo_tex, uv) * vec4(mix(vec3(1.0), albedo.rgb, tint_mix), 1.0);
		tex_c.rgb *= (is_back > 0.5) ? 0.88 : 0.94;
		if (is_back <= 0.5) {
			tex_c.rgb = pow(clamp(tex_c.rgb, vec3(0.0), vec3(1.0)), vec3(1.02));
		}
		tex_c.a = 1.0;
	}

	vec3 base = tex_c.rgb;
	vec3 fx_emit = vec3(0.0);
	float out_metallic = 0.04;
	float out_roughness = 0.86;

	float edge_x = min(uv.x, 1.0 - uv.x);
	float edge_y = min(uv.y, 1.0 - uv.y);
	float border_dist = min(edge_x, edge_y);
	float rim_mask = smoothstep(0.115, 0.012, border_dist);

	float fresnel = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.0);
	float view_dot = dot(VIEW.xy, vec2(0.85, 0.65));
	float tilt_shift = dot(uv - 0.5, tilt_vec * 2.6) + view_dot * 0.72;

	// Embossed border relief
	vec2 light_dir = normalize(vec2(-0.6, -0.8) + tilt_vec * 0.65);
	float bevel_in = smoothstep(0.056, 0.032, border_dist) - smoothstep(0.032, 0.012, border_dist);
	vec2 edge_n = vec2(uv.x < 0.5 ? -1.0 : 1.0, uv.y < 0.5 ? -1.0 : 1.0) * vec2(step(edge_x, edge_y), step(edge_y, edge_x));
	float relief = dot(edge_n, -light_dir) * bevel_in;
	base += vec3(0.11, 0.09, 0.06) * relief;

	float hairline = smoothstep(0.0040, 0.0, abs(border_dist - 0.042));
	vec3 gold_leaf = mix(vec3(0.82, 0.62, 0.24), accent_color.rgb, is_power_card * 0.65);

	float sheen_coord = (uv.x * 0.62 - uv.y * 0.78) + tilt_shift * 0.92 + sin(TIME * 0.42) * 0.08;
	float sheen = smoothstep(0.11, 0.0, abs(fract(sheen_coord) - 0.5));
	float paper_grain = vnoise(uv * 115.0) * 0.55 + vnoise(uv * 34.0) * 0.45;
	float gild = sheen * (0.35 + paper_grain * 0.65) * (0.28 + eff_hover * 0.58 + length(tilt_vec) * 0.40);

	if (is_back > 0.5) {
		float luma_b = dot(base, vec3(0.299, 0.587, 0.114));
		float foil_mask = smoothstep(0.46, 0.74, luma_b);
		out_metallic = mix(0.14, 0.78, foil_mask);
		out_roughness = mix(0.74, 0.24, foil_mask);
		fx_emit += base * foil_mask * (0.12 + sheen * 0.62 + fresnel * 0.25);
		fx_emit += gold_leaf * hairline * (0.18 + sheen * 0.45);
	} else {
		fx_emit += vec3(1.0, 0.86, 0.55) * gild * 0.09;
		base = mix(base, gold_leaf, hairline * 0.70);
		fx_emit += gold_leaf * hairline * (0.06 + sheen * 0.32);
		out_roughness = mix(0.88, 0.56, hairline);
		out_metallic = hairline * 0.35;

		// POWER CARDS
		if (is_power_card > 0.5) {
			float ink_frame = smoothstep(0.052, 0.036, border_dist) * (1.0 - smoothstep(0.022, 0.010, border_dist));
			float aura_n = vnoise(vec2(uv.x * 9.0, uv.y * 14.0 - TIME * 2.2));
			float aura_n2 = vnoise(vec2(uv.x * 16.0 + TIME * 1.1, uv.y * 22.0 - TIME * 3.4));
			float aura_flare = smoothstep(0.32, 0.82, aura_n * 0.6 + aura_n2 * 0.4);
			if (!use_texture) {
				base = mix(base * 0.78, accent_color.rgb * 0.30 + vec3(0.05, 0.04, 0.06), 0.58);
			}
			base = mix(base, vec3(0.02, 0.015, 0.025), ink_frame * 0.84);
			fx_emit += accent_color.rgb * (rim_mask * (0.18 + aura_flare * 0.28 + eff_hover * 0.24) + fresnel * 0.18);
			out_metallic = max(out_metallic, 0.36 + ink_frame * 0.45);
			out_roughness = min(out_roughness, 0.30);
		}

		// ARCHETYPE 1: MAGE (Runecaster) — Refined Astral Indigo & Pale Starlight Alchemical Foil
		if (edition_id == 1) {
			vec2 p = (uv - vec2(0.5, 0.5)) * vec2(1.0, 1.48);
			float r = length(p);
			float a = atan(p.y, p.x);
			float spin1 = a + TIME * (1.25 + mage_charge * 1.8);
			float spin2 = a - TIME * (0.95 + mage_charge * 1.4);
			float outer_ring = smoothstep(0.014, 0.002, abs(r - 0.43));
			float inner_ring = smoothstep(0.012, 0.002, abs(r - 0.30));
			float glyphs = smoothstep(0.40, 0.80, sin(spin1 * 14.0) * sin(r * 46.0)) * smoothstep(0.060, 0.0, abs(r - 0.365));
			float star = smoothstep(0.016, 0.002, abs(r - (0.26 + 0.075 * cos(spin2 * 6.0))));
			float wisp = fbm(vec2(uv.x * 8.0 + sin(TIME * 0.9), uv.y * 12.5 - TIME * 2.8));
			float flame_wisps = smoothstep(0.30, 0.84, wisp);
			float pulse = 0.72 + 0.28 * sin(TIME * (3.1 + mage_charge * 3.8));
			float aura_band = smoothstep(0.24, 0.014, border_dist);
			float outer_halo = smoothstep(0.055, 0.002, border_dist);

			vec3 indigo_aura = vec3(0.32, 0.25, 0.58);
			vec3 starlight_aura = vec3(0.54, 0.64, 0.80);
			vec3 mage_c = mix(indigo_aura, starlight_aura, clamp(mage_charge * 0.44 + flame_wisps * 0.50 + 0.14 * sin(TIME * 2.2 + uv.y * 6.0), 0.0, 1.0));
			float magic_mask = clamp(outer_ring + inner_ring * 0.85 + glyphs * 1.05 + star * 0.72, 0.0, 1.25);

			float tex_lum = dot(tex_c.rgb, vec3(0.299, 0.587, 0.114));
			float ink_protect = smoothstep(0.22, 0.65, tex_lum);
			base = mix(base, base * vec3(0.90, 0.92, 0.97) + mage_c * 0.07, aura_band * 0.36);
			vec3 border_glow = mage_c * (rim_mask * (0.20 + flame_wisps * 0.18) + outer_halo * (0.18 + pulse * 0.12) + aura_band * flame_wisps * 0.12);
			vec3 circle_glow = mage_c * (magic_mask * (0.12 + mage_charge * 0.18) * mix(0.45, 1.0, ink_protect));
			fx_emit += (border_glow + circle_glow + mage_c * fresnel * 0.14) * (0.64 + pulse * 0.16 + mage_charge * 0.24);
			out_metallic = 0.28;
			out_roughness = 0.30;
		}
		// ARCHETYPE 2: KNIGHT (Mistblade) — Full-Surface Forged Brushed Damascus Steel & 8 Iron Rivets
		else if (edition_id == 2) {
			float lum_orig = dot(tex_c.rgb, vec3(0.299, 0.587, 0.114));
			float sat_orig = max(tex_c.r, max(tex_c.g, tex_c.b)) - min(tex_c.r, min(tex_c.g, tex_c.b));
			float keep_ink = clamp((1.0 - smoothstep(0.32, 0.72, lum_orig)) + smoothstep(0.18, 0.45, sat_orig) * 0.92, 0.0, 1.0);

			float damascus = sin(uv.x * 42.0 + vnoise(uv * 11.5) * 8.2) * 0.5 + 0.5;
			float brushed = vnoise(vec2(uv.x * 195.0, uv.y * 13.0));
			float brushed2 = vnoise(vec2(uv.x * 18.0, uv.y * 140.0)) * 0.32;
			vec3 raw_steel = mix(vec3(0.44, 0.50, 0.58), vec3(0.82, 0.87, 0.94), damascus * 0.42 + brushed * 0.42 + brushed2 * 0.16);

			// Stepped forged armor chamfer border + dark acid-etched groove
			float armor_frame = smoothstep(0.115, 0.055, border_dist);
			float inner_groove = smoothstep(0.0085, 0.001, abs(border_dist - 0.088));
			float outer_bevel = smoothstep(0.014, 0.002, abs(border_dist - 0.022));

			// 8 Hammered Iron Rivets (4 corners + 4 mid-frame studs)
			vec2 corner_uv = abs(uv - vec2(0.5)) - vec2(0.422, 0.446);
			float r_corner = smoothstep(0.024, 0.011, length(corner_uv * vec2(1.0, 1.48)));
			float r_corner_hi = smoothstep(0.013, 0.003, length((corner_uv + vec2(0.004, 0.004)) * vec2(1.0, 1.48)));
			float mid_top = smoothstep(0.020, 0.009, length(vec2(uv.x - 0.5, abs(uv.y - 0.5) - 0.456) * vec2(1.0, 1.48)));
			float mid_side = smoothstep(0.020, 0.009, length(vec2(abs(uv.x - 0.5) - 0.434, uv.y - 0.5) * vec2(1.0, 1.48)));
			float rivet = clamp(r_corner + mid_top + mid_side, 0.0, 1.0);

			// Dual anisotropic polished-steel specular gleam blades reacting to tilt + time
			float sweep_coord = (uv.x * 0.88 + uv.y * 0.52) - TIME * 0.34 + tilt_shift * 1.45;
			float razor_1 = smoothstep(0.075, 0.0, abs(fract(sweep_coord) - 0.5));
			float razor_2 = smoothstep(0.042, 0.0, abs(fract(sweep_coord + 0.38) - 0.5)) * 0.58;
			float spec_sweep = clamp(razor_1 + razor_2, 0.0, 1.0);

			// Transform beige paper into forged brushed steel while preserving acid-etched colored/dark suit symbols & court lines!
			vec3 paper_to_steel = mix(raw_steel * 0.86, raw_steel * 1.05, 1.0 - armor_frame * 0.4);
			vec3 etched_ink = tex_c.rgb * vec3(0.84, 0.92, 1.04);
			base = mix(paper_to_steel, etched_ink, keep_ink * (1.0 - armor_frame * 0.35));
			base = mix(base, vec3(0.06, 0.09, 0.14), inner_groove * 0.92);
			base += vec3(0.18, 0.22, 0.28) * outer_bevel;
			base = mix(base, vec3(0.76, 0.82, 0.90), rivet * 0.92);
			base += vec3(0.24, 0.28, 0.34) * r_corner_hi;

			fx_emit += mix(vec3(0.58, 0.82, 1.0), vec3(0.98, 0.99, 1.0), spec_sweep) * (spec_sweep * 0.34 + rim_mask * 0.08 + fresnel * 0.18 + outer_bevel * 0.12 + r_corner_hi * 0.12);
			out_metallic = mix(0.78, 0.96, clamp(armor_frame + rivet + spec_sweep * 0.5 - keep_ink * 0.18, 0.0, 1.0));
			out_roughness = mix(0.26, 0.13, clamp(spec_sweep + armor_frame * 0.65 + r_corner_hi, 0.0, 1.0));
		}
		// ARCHETYPE 3: MERCHANT (Guildsman) — Burnished Antique 24k Gold Leaf Plate Trim
		else if (edition_id == 3) {
			float liquid = vnoise(uv * 6.5 + vec2(TIME * 0.26, -TIME * 0.18) + tilt_vec);
			vec3 gold_c = vec3(0.88, 0.68, 0.24);
			float shimmer = smoothstep(0.46, 0.84, liquid + tilt_shift * 0.35);
			float coin_trim = smoothstep(0.007, 0.001, abs(border_dist - 0.068));
			base = mix(base, gold_c * 0.44 + base * 0.60, 0.12 + rim_mask * 0.24);
			fx_emit += gold_c * (0.04 + shimmer * 0.14 + rim_mask * 0.12 + coin_trim * 0.14 + fresnel * 0.09);
			out_metallic = 0.80;
			out_roughness = 0.24;
		}
		// ARCHETYPE 4: THIEF (Cutpurse) — Obsidian Chiaroscuro + Curling Dark Shadow-Smoke Tendrils + Dagger Glint
		else if (edition_id == 4) {
			float lum_t = dot(tex_c.rgb, vec3(0.299, 0.587, 0.114));
			float keep_fg = 1.0 - smoothstep(0.18, 0.54, lum_t);

			// Layered organic curling shadow smoke encroaching from all 4 borders
			vec2 swirl_off = vec2(sin(uv.y * 11.0 - TIME * 1.4), cos(uv.x * 13.0 + TIME * 1.1)) * 0.045;
			float smoke_1 = fbm((uv + swirl_off) * vec2(7.5, 10.5) + vec2(0.0, -TIME * 1.15));
			float smoke_2 = fbm(uv * vec2(12.5, 16.0) + vec2(TIME * 0.85, -TIME * 1.75));
			float curl_tendrils = smoothstep(0.32, 0.78, smoke_1 * 0.60 + smoke_2 * 0.40);
			float creep_zone = smoothstep(0.30, 0.015, border_dist);
			float shadow_veil = clamp(creep_zone * (0.48 + curl_tendrils * 0.72), 0.0, 0.92);

			// Diagonal twin razor dagger glint sweeping sharply on tilt
			float blade_c1 = (uv.x * 0.95 - uv.y * 0.76) - 0.05 + sin(TIME * 2.2) * 0.06 + tilt_shift * 0.55;
			float blade_c2 = (uv.x * 0.90 - uv.y * 0.80) + 0.12 - cos(TIME * 1.9) * 0.05 + tilt_shift * 0.55;
			float slash1 = smoothstep(0.016, 0.0, abs(fract(blade_c1) - 0.5)) * smoothstep(0.15, 0.50, smoke_1);
			float slash2 = smoothstep(0.011, 0.0, abs(fract(blade_c2) - 0.5)) * smoothstep(0.20, 0.55, smoke_2);

			vec3 dark_cloak = vec3(0.038, 0.034, 0.046);
			vec3 verdigris_edge = vec3(0.22, 0.42, 0.34);
			vec3 crimson_glint = vec3(0.58, 0.18, 0.20);
			vec3 blade_col = mix(verdigris_edge, crimson_glint, clamp(slash2 * 1.2 + fresnel * 0.5, 0.0, 1.0));

			base = mix(base * vec3(0.86, 0.86, 0.88), dark_cloak, shadow_veil * (1.0 - keep_fg * 0.45));
			fx_emit += verdigris_edge * (rim_mask * (0.14 + curl_tendrils * 0.16) + fresnel * 0.12);
			fx_emit += blade_col * (slash1 * 0.28 + slash2 * 0.22);
			out_metallic = 0.44;
			out_roughness = mix(0.46, 0.22, clamp(slash1 + slash2, 0.0, 1.0));
		}

		fx_emit += accent_color.rgb * (rim_mask * eff_hover * 0.36 + fresnel * eff_hover * 0.14);
		fx_emit += vec3(1.0, 0.88, 0.50) * smoothstep(0.018, 0.004, border_dist) * playable * 0.05 * (1.0 - tbl);
		base = clamp(base + eff_hover * 0.05, 0.0, 1.0);

		if (playable < 0.5) {
			float l = dot(base, vec3(0.299, 0.587, 0.114));
			base = mix(base, vec3(l) * 0.80, 0.42);
			fx_emit *= 0.50;
		}

		if (debuffed > 0.5) {
			float luma = dot(base, vec3(0.299, 0.587, 0.114));
			base = mix(base, vec3(luma * 0.52, luma * 0.44, luma * 0.46), 0.62);
			float crack1 = smoothstep(0.016, 0.0, abs((uv.x - uv.y * 0.72) - 0.14 + sin(uv.y * 22.0) * 0.025));
			float crack2 = smoothstep(0.014, 0.0, abs((uv.x + uv.y * 0.68) - 0.82 + cos(uv.x * 19.0) * 0.022));
			float x_bar1 = smoothstep(0.022, 0.006, abs((uv.x - 0.5) * 1.15 - (uv.y - 0.5))) * step(abs(uv.x - 0.5), 0.34) * step(abs(uv.y - 0.5), 0.34);
			float x_bar2 = smoothstep(0.022, 0.006, abs((uv.x - 0.5) * 1.15 + (uv.y - 0.5))) * step(abs(uv.x - 0.5), 0.34) * step(abs(uv.y - 0.5), 0.34);
			float scar = clamp(crack1 + crack2 + (x_bar1 + x_bar2) * 0.75, 0.0, 1.0);
			base = mix(base, vec3(0.32, 0.06, 0.08), scar * 0.85);
			fx_emit = mix(fx_emit * 0.25, vec3(0.68, 0.12, 0.14), scar * 0.48 + rim_mask * 0.32);
		}

		if (mist_shroud > 0.05) {
			float f1 = vnoise(uv * 4.5 + vec2(TIME * 0.45, -TIME * 0.28));
			float f2 = vnoise(uv * 9.0 + vec2(-TIME * 0.32, TIME * 0.52));
			float swirl = clamp(f1 * 0.6 + f2 * 0.4, 0.0, 1.0);
			vec3 fog_c = mix(vec3(0.24, 0.30, 0.38), vec3(0.68, 0.78, 0.86), swirl);
			base = mix(base, fog_c, clamp(mist_shroud * (0.86 + swirl * 0.14), 0.0, 0.96));
			fx_emit = mix(fx_emit, fog_c * (0.35 + swirl * 0.35), clamp(mist_shroud, 0.0, 1.0));
		}
	}

	if (is_back <= 0.5 && tbl > 0.001) {
		base *= mix(1.0, 0.90, tbl);
		out_roughness = mix(out_roughness, max(out_roughness, 0.90), tbl);
		out_metallic = mix(out_metallic, out_metallic * 0.25, tbl);
	}
	fx_emit *= mix(1.0, 0.24, tbl);
	float emit_peak = max(fx_emit.r, max(fx_emit.g, fx_emit.b));
	float emit_cap = mix(0.55, 0.14, tbl);
	if (emit_peak > emit_cap) {
		fx_emit *= emit_cap / emit_peak;
	}

	ALBEDO = base;
	ROUGHNESS = out_roughness;
	METALLIC = out_metallic;
	EMISSION = fx_emit;
}

void light() {
	float ndl = max(dot(NORMAL, LIGHT), 0.0);
	float tbl = clamp(on_table, 0.0, 1.0);
	vec3 irrad = LIGHT_COLOR * ATTENUATION * ndl / 3.14159265;
	vec3 d_add = ALBEDO * irrad * mix(1.15, 0.85, tbl);
	vec3 d_next = DIFFUSE_LIGHT + d_add;
	vec3 ratio = d_next / max(ALBEDO, vec3(0.02));
	float peak_r = max(ratio.r, max(ratio.g, ratio.b));
	float cap_r = mix(1.08, 0.78, tbl);
	if (peak_r > cap_r) {
		d_next *= cap_r / peak_r;
	}
	DIFFUSE_LIGHT = d_next;

	vec3 h_vec = normalize(LIGHT + VIEW);
	float ndh = max(dot(NORMAL, h_vec), 0.0);
	float r_clamped = clamp(ROUGHNESS, 0.05, 1.0);
	float spec_pow = mix(56.0, 8.0, r_clamped);
	float gloss = 1.0 - r_clamped;
	float spec_str = pow(ndh, spec_pow) * gloss * mix(0.24, 0.58, METALLIC) * mix(1.0, 0.10, tbl);
	vec3 s_col = mix(vec3(1.0), ALBEDO, METALLIC * 0.65);
	vec3 s_next = SPECULAR_LIGHT + s_col * LIGHT_COLOR * ATTENUATION * ndl * spec_str;
	float s_peak = max(s_next.r, max(s_next.g, s_next.b));
	float s_cap = mix(0.22, 0.035, tbl);
	if (s_peak > s_cap) {
		s_next *= s_cap / s_peak;
	}
	SPECULAR_LIGHT = s_next;
}
