shader_type spatial;
// Tavern Wall & Room Reality Shift Shader (Godot 4.7 GL Compatibility).
// Works BOTH as standalone triplanar stone wall material (overlay_only = false) in showcase alcove
// AND as transparent next_pass overlay (overlay_only = true) on real BattleTable3D stone walls.
render_mode blend_mix, depth_draw_opaque, cull_back;

uniform bool overlay_only = false;
uniform sampler2D stone_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D stone_normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform bool use_stone_tex = true;
uniform bool use_stone_normal = false;
uniform vec4 base_stone_tint : source_color = vec4(0.18, 0.16, 0.17, 1.0);

uniform int shift_mode = 0; // 0=normal, 1=vampire blood, 2=storm, 3=mirror, 4=alchemist, 5=phoenix, 6=midas, 7=chronos, 8=oracle, 9=jester, 10=hex, 11=magnet, 12=shield, 13=gambler, 14=plague frost, 15=crown
uniform float shift_amount : hint_range(0.0, 1.0) = 0.0;
uniform float dusk_amount : hint_range(0.0, 1.0) = 0.0;
uniform float time_sec = 0.0;
uniform vec4 accent_color : source_color = vec4(0.95, 0.14, 0.24, 1.0);

varying vec3 v_world_pos;
varying vec3 v_world_n;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise2(vec2 p) {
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
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	// Triplanar wall coordinate mapped cleanly onto back & side stone walls
	vec3 an = abs(v_world_n);
	vec2 wp = (an.x > an.z) ? v_world_pos.zy : v_world_pos.xy;
	vec2 stone_uv = wp * 0.42;

	vec3 wall_col = vec3(0.0);
	float out_alpha = 1.0;

	if (!overlay_only) {
		vec3 tex_c = use_stone_tex ? texture(stone_tex, stone_uv).rgb : vec3(0.55);
		// Carved mortar block lines + ink crosshatch
		float mortar_y = smoothstep(0.05, 0.0, abs(fract(wp.y * 1.15) - 0.5));
		float mortar_x = smoothstep(0.04, 0.0, abs(fract(wp.x * 0.72 + floor(wp.y * 1.15) * 0.5) - 0.5));
		float block_ink = max(mortar_y, mortar_x) * 0.55;
		wall_col = tex_c * base_stone_tint.rgb * (1.0 - block_ink);
		wall_col *= (1.0 - dusk_amount * 0.72);
		if (use_stone_normal) {
			NORMAL_MAP = texture(stone_normal_tex, stone_uv).rgb;
			NORMAL_MAP_DEPTH = 0.75;
		}
	} else {
		// Darken wall softly when dusk_amount > 0 even where effect isn't solid
		out_alpha = dusk_amount * 0.48;
		wall_col = vec3(0.02, 0.01, 0.02);
	}

	vec3 fx_col = vec3(0.0);
	vec3 fx_emit = vec3(0.0);
	float fx_mask = 0.0;
	float wet_spec = 0.0;

	if (shift_amount > 0.01 && shift_mode > 0) {
		if (shift_mode == 1) {
			// SPEC_VAMPIRE: Crimson dusk + thick dark crimson blood continuously dripping & streaming down all stone walls!
			float col_id = floor(wp.x * 3.4);
			float col_u = fract(wp.x * 3.4) - 0.5;
			float seed = hash21(vec2(col_id, 7.13));
			float spd = 0.65 + seed * 0.95;
			float wave_x = sin(wp.y * 3.8 + seed * 6.28) * 0.14;
			float stream_w = 0.16 + 0.12 * sin(wp.y * 5.2 + seed * 9.0 + time_sec * 1.4);
			float stream = smoothstep(stream_w + 0.10, stream_w, abs(col_u - wave_x));
			// Falling animated blood droplets along stream + top ceiling ooze curtain
			float drip_head = fract(wp.y * 0.55 + time_sec * spd + seed * 4.0);
			float drop_blob = smoothstep(0.32, 0.06, length(vec2((col_u - wave_x) * 1.4, drip_head - 0.35)));
			float top_curtain = smoothstep(3.2 - shift_amount * 2.2, 2.5 - shift_amount * 1.6, wp.y + noise2(vec2(wp.x * 1.6, time_sec * 0.25)) * 0.65);
			float blood = clamp((stream * smoothstep(0.15, 0.75, seed) + drop_blob * 1.25 + top_curtain) * shift_amount, 0.0, 1.0);
			fx_col = mix(vec3(0.36, 0.01, 0.04), vec3(0.86, 0.06, 0.12), drop_blob + stream * 0.45);
			fx_emit = vec3(0.62, 0.03, 0.07) * blood;
			fx_mask = blood;
			wet_spec = blood * 0.85;
		} else if (shift_mode == 2) {
			// SPEC_STORM: Rain-soaked dark stone + flashing electric-cyan lightning arcs crawling across walls
			float rain_s = smoothstep(0.68, 0.95, noise2(vec2(wp.x * 6.0 - time_sec * 3.2, wp.y * 1.6 + time_sec * 6.5)));
			float bolt_n = 1.0 - abs(noise2(vec2(wp.x * 2.6 + floor(time_sec * 9.0) * 1.3, wp.y * 2.2)) * 2.0 - 1.0);
			float bolt_arc = pow(bolt_n, 10.0) * (0.45 + 0.55 * abs(sin(time_sec * 19.0)));
			float flash = pow(max(0.0, sin(time_sec * 11.0) * cos(time_sec * 17.0)), 4.0);
			fx_mask = clamp((rain_s * 0.35 + bolt_arc * 1.4 + flash * 0.28) * shift_amount, 0.0, 1.0);
			fx_col = mix(vec3(0.08, 0.24, 0.38), vec3(0.45, 0.96, 1.0), bolt_arc + flash * 0.5);
			fx_emit = fx_col * (bolt_arc * 2.1 + flash * 0.9) * shift_amount;
			wet_spec = 0.65 * shift_amount;
		} else if (shift_mode == 3) {
			// SPEC_MIRROR: Fracturing silver Voronoi crystal cracks across stone walls
			float crack_n = 1.0 - abs(noise2(wp * 2.1 + vec2(0.0, time_sec * 0.08)) * 2.0 - 1.0);
			float crack = pow(crack_n, 11.0);
			float frost_sheen = noise2(wp * 0.9 - time_sec * 0.15) * 0.28;
			fx_mask = clamp((crack * 1.4 + frost_sheen) * shift_amount, 0.0, 1.0);
			fx_col = mix(vec3(0.32, 0.52, 0.68), vec3(0.86, 0.97, 1.0), crack);
			fx_emit = vec3(0.55, 0.88, 1.0) * crack * 1.75 * shift_amount;
		} else if (shift_mode == 4) {
			// SPEC_ALCHEMIST: Swirling emerald alchemy mist & etched gold/green wall sigils
			float mist = noise2(vec2(wp.x * 1.2 + time_sec * 0.35, wp.y * 0.9 - time_sec * 0.55));
			float ring = smoothstep(0.05, 0.01, abs(fract(length(wp - vec2(0.0, 1.6)) * 0.85 - time_sec * 0.18) - 0.5));
			fx_mask = clamp((mist * 0.55 + ring * 0.9) * shift_amount, 0.0, 1.0);
			fx_col = mix(vec3(0.16, 0.58, 0.26), vec3(0.88, 0.96, 0.38), ring);
			fx_emit = fx_col * (0.45 + ring * 1.45) * shift_amount;
		} else if (shift_mode == 5) {
			// SPEC_PHOENIX: Rich dark scorched stone with glowing amber-crimson ember cracks so golden Phoenix pops!
			float crack_f = pow(1.0 - abs(noise2(wp * 2.4 + vec2(0.1, -time_sec * 0.12)) * 2.0 - 1.0), 10.0);
			float cinder = smoothstep(0.72, 0.98, noise2(vec2(wp.x * 3.5, wp.y * 3.5 - time_sec * 1.9)));
			fx_mask = clamp((crack_f * 1.0 + cinder * 0.55) * shift_amount, 0.0, 0.85);
			fx_col = mix(vec3(0.48, 0.10, 0.02), vec3(0.96, 0.54, 0.12), crack_f + cinder * 0.35);
			fx_emit = fx_col * (0.55 + crack_f * 1.15) * shift_amount;
		} else {
			// Generic richly tinted pulse/veins for modes 6..15 (full per-card shaders refined in Phase 3)
			float pat = noise2(vec2(wp.x * 2.2, wp.y * 2.2 - time_sec * 0.45));
			float vein = pow(1.0 - abs(pat * 2.0 - 1.0), 7.0);
			fx_mask = clamp((vein * 1.1 + pat * 0.25) * shift_amount, 0.0, 1.0);
			fx_col = accent_color.rgb;
			fx_emit = accent_color.rgb * vein * 1.4 * shift_amount;
		}
	}

	if (overlay_only) {
		ALBEDO = mix(wall_col, fx_col, clamp(fx_mask, 0.0, 1.0));
		ALPHA = clamp(max(out_alpha, fx_mask * 0.92), 0.0, 0.95);
		if (ALPHA < 0.015) {
			discard;
		}
	} else {
		ALBEDO = mix(wall_col, fx_col, clamp(fx_mask * 0.88, 0.0, 1.0));
		ALPHA = 1.0;
	}
	ROUGHNESS = mix(0.88, 0.14, wet_spec);
	EMISSION = fx_emit;
}
