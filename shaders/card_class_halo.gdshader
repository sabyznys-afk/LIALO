shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

// LIALO P8-08 — Distinct Class Silhouette & Border Halos behind 3D Cards
// OpenGL 3.3 (GL Compatibility) safe. Readable in color and grayscale.
// mode = 0: NORMAL   (clean subtle hover edge only)
// mode = 1: MAGE     (arcane pointed diamond corners / filigree + cool astral indigo-ink shimmer)
// mode = 2: THIEF    (asymmetric notched / angled blade edge + dark bronze & muted jade)
// mode = 3: KNIGHT   (heavy riveted heater-shield rim + antique iron & crimson-gold)
// mode = 4: MERCHANT (gilded double frame)

uniform int mode = 0;
uniform float mage_charge = 0.0;
uniform float hover_glow = 0.0;
uniform vec4 accent_color : source_color = vec4(0.84, 0.66, 0.30, 1.0);

float hash2(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash2(i), hash2(i + vec2(1.0, 0.0)), f.x),
		mix(hash2(i + vec2(0.0, 1.0)), hash2(i + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

float fbm(vec2 p) {
	float v = 0.0;
	v += vnoise(p) * 0.58;
	v += vnoise(p * 2.13 + vec2(3.7, 1.9)) * 0.28;
	v += vnoise(p * 4.21 - vec2(1.4, 5.2)) * 0.14;
	return v;
}

float sd_diamond(vec2 p, vec2 b) {
	vec2 q = abs(p);
	return (q.x / b.x + q.y / b.y) - 1.0;
}

void fragment() {
	vec2 uv = UV;
	vec2 p = uv - vec2(0.5);
	vec2 ap = abs(p);
	// Inner card rect sits at approx [0.14..0.86] x [0.10..0.90]
	vec2 half_card = vec2(0.355, 0.392);
	vec2 d_box = max(ap - half_card, vec2(0.0));
	float out_d = length(d_box * vec2(1.0, 1.25));
	float fade_outer = smoothstep(0.18, 0.01, out_d);
	float edge_core = smoothstep(0.075, 0.0, out_d);
	float t = TIME;

	if (mode == 1) {
		// MAGE: Arcane filigree, pointed diamond corner finials & subtle indigo-ink shimmer
		float n1 = fbm(vec2(uv.x * 6.0 + sin(t * 0.7) * 0.22, uv.y * 8.0 - t * (1.25 + mage_charge * 0.8)));
		float wisps = smoothstep(0.38, 0.84, n1);
		float pulse = 0.78 + 0.22 * sin(t * (2.6 + mage_charge * 2.4));

		// Top/bottom pointed arcane crest tips
		float top_tip = smoothstep(0.012, 0.0, sd_diamond(vec2(p.x, ap.y - 0.430), vec2(0.095, 0.058)));
		// Diamond corner filigree pips
		vec2 cp = ap - vec2(0.378, 0.408);
		float corner_dia = smoothstep(0.03, 0.0, sd_diamond(cp, vec2(0.058, 0.052)));
		// Fine outer arcane double-hairline frame
		float hairline = smoothstep(0.012, 0.002, abs(out_d - 0.048));
		float ang = atan(p.y * 1.35, p.x);
		float rune_ticks = hairline * smoothstep(0.20, 0.75, sin(ang * 16.0 + t * (1.1 + mage_charge * 0.9)));

		vec3 indigo_ink = vec3(0.24, 0.28, 0.56);
		vec3 starlight = vec3(0.72, 0.80, 0.96);
		float structure = max(max(top_tip, corner_dia), rune_ticks * 0.92);
		vec3 halo_col = mix(indigo_ink, starlight, clamp(structure * 0.68 + wisps * 0.28 + mage_charge * 0.25, 0.0, 1.0));
		float alpha = clamp((edge_core * 0.36 + fade_outer * wisps * 0.26 + structure * 0.78) * pulse * (0.72 + hover_glow * 0.24 + mage_charge * 0.16), 0.0, 0.86);
		ALBEDO = halo_col * (0.90 + hover_glow * 0.20 + mage_charge * 0.18);
		ALPHA = alpha * smoothstep(0.20, 0.008, out_d);
	} else if (mode == 2) {
		// THIEF: Asymmetric notched/angled blade edge, dark bronze & muted jade
		vec2 np = ap - half_card;
		// Asymmetric diagonal chamfer cuts at top-right and bottom-left
		float diag_tr = smoothstep(0.055, 0.0, (p.x + p.y) - 0.715);
		float diag_bl = smoothstep(0.055, 0.0, (-p.x - p.y) - 0.715);
		// Sawtooth blade notches along the outer vertical flanks
		float notch_wave = step(0.45, fract(uv.y * 9.0 + 0.18 * sign(p.x)));
		float flank = smoothstep(0.048, 0.0, abs(np.x - 0.032)) * step(ap.y, 0.365) * notch_wave;
		// Subtle creeping smoke
		float smoke = fbm(vec2(uv.x * 7.5 - t * 0.65, uv.y * 9.5 - t * 0.95));
		float wisp = smoothstep(0.42, 0.84, smoke);
		// Crisp angled corner cuts
		float blade_edge = max(flank * 0.85, (1.0 - max(diag_tr, diag_bl)) * smoothstep(0.015, 0.002, abs(out_d - 0.026)));
		// Asymmetric dagger glint accent at top-right corner
		float corner_cut = smoothstep(0.025, 0.0, abs((p.x + p.y) - 0.720)) * step(0.0, p.x) * step(0.0, p.y);

		vec3 dark_bronze = vec3(0.24, 0.18, 0.12);
		vec3 muted_jade = vec3(0.22, 0.48, 0.38);
		float jade_m = clamp(blade_edge * 0.78 + corner_cut * 0.95 + wisp * 0.34, 0.0, 1.0);
		vec3 col = mix(dark_bronze, muted_jade, jade_m);
		float alpha = clamp(edge_core * 0.58 + fade_outer * wisp * 0.36 + blade_edge * 0.72 + corner_cut * 0.82, 0.0, 0.88);
		ALBEDO = col * (0.92 + hover_glow * 0.24);
		ALPHA = alpha * smoothstep(0.20, 0.008, out_d);
	} else if (mode == 3) {
		// KNIGHT: Heavy riveted heater-shield rim + antique iron & crimson-gold
		float thick_rim = smoothstep(0.072, 0.048, out_d) * smoothstep(0.004, 0.016, out_d);
		float inner_bevel = smoothstep(0.010, 0.002, abs(out_d - 0.018));
		// Rivet dots around perimeter
		float rx = abs(mod(p.x + 0.052, 0.104) - 0.052);
		float ry = abs(mod(p.y + 0.056, 0.112) - 0.056);
		float rivet_band = smoothstep(0.012, 0.002, abs(out_d - 0.040));
		float rivets = rivet_band * (1.0 - smoothstep(0.009, 0.015, min(rx, ry)));
		// Shield bottom point flare
		float bot_pt = smoothstep(0.06, 0.0, sd_diamond(vec2(p.x, p.y + 0.422), vec2(0.11, 0.052)));

		vec3 iron = vec3(0.32, 0.34, 0.38);
		vec3 crimson_gold = mix(vec3(0.68, 0.22, 0.18), vec3(0.86, 0.68, 0.32), smoothstep(0.25, 0.75, inner_bevel + rivets));
		vec3 col = mix(iron, crimson_gold, clamp(inner_bevel * 0.85 + rivets * 0.90 + bot_pt * 0.65, 0.0, 1.0));
		float alpha = clamp(thick_rim * 0.88 + rivets * 0.92 + bot_pt * 0.76 + edge_core * 0.28, 0.0, 0.94);
		ALBEDO = col * (0.94 + hover_glow * 0.22);
		ALPHA = alpha * smoothstep(0.18, 0.005, out_d);
	} else if (mode == 4) {
		// MERCHANT: Gilded double frame (two crisp parallel antique-gold lines + corner squares)
		float outer_line = smoothstep(0.011, 0.002, abs(out_d - 0.058));
		float inner_line = smoothstep(0.011, 0.002, abs(out_d - 0.022));
		vec2 cp = abs(ap - vec2(0.376, 0.408));
		float corner_sq = step(max(cp.x, cp.y), 0.024);
		float dbl = max(max(outer_line, inner_line), corner_sq);
		float shimmer = 0.86 + 0.14 * sin((uv.x + uv.y) * 14.0 - t * 1.4);

		vec3 antique_gold = vec3(0.82, 0.64, 0.26);
		vec3 warm_brass = vec3(0.95, 0.82, 0.44);
		vec3 col = mix(antique_gold, warm_brass, clamp(inner_line * 0.6 + corner_sq * 0.5, 0.0, 1.0)) * shimmer;
		float alpha = clamp(dbl * 0.82 + edge_core * 0.20, 0.0, 0.88);
		ALBEDO = col * (0.92 + hover_glow * 0.24);
		ALPHA = alpha * smoothstep(0.19, 0.008, out_d);
	} else {
		// NORMAL: clean minimal hover edge only
		ALBEDO = accent_color.rgb;
		ALPHA = edge_core * 0.30 * hover_glow;
	}
}
