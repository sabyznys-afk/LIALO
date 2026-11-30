shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_opaque, shadows_disabled, unshaded;

uniform sampler2D body_tex : source_color, filter_linear_mipmap;
uniform sampler2D glow_tex : source_color, filter_linear_mipmap;
uniform float sway_amp = 0.018;
uniform float lantern_pulse = 1.65;
uniform vec4 rim_cyan : source_color = vec4(0.32, 0.92, 0.96, 1.0);
uniform vec4 rim_hearth : source_color = vec4(1.0, 0.56, 0.22, 1.0);
uniform float ok_flash = 0.0;

varying vec2 v_uv;

void vertex() {
	v_uv = UV;
	float breath = sin(TIME * 1.9 + UV.y * 3.1) * 0.008 * (1.0 - UV.y);
	float hem = smoothstep(0.45, 1.0, UV.y);
	VERTEX.x += sin(TIME * 2.2 + UV.y * 6.5) * sway_amp * hem;
	VERTEX.z += cos(TIME * 1.7 + UV.x * 5.0 + UV.y * 4.5) * (sway_amp * 0.75 + abs(breath));
}

void fragment() {
	vec4 body = texture(body_tex, v_uv);
	if (body.a < 0.08) {
		discard;
	}
	vec4 glow = texture(glow_tex, v_uv);
	float ndv = clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0);
	float fres = pow(1.0 - ndv, 2.2);

	// Soft bottom hem spectral fade so Theodoric rises naturally out of shadow mist
	float hem_dissolve = 1.0 - smoothstep(0.84, 0.99, v_uv.y);
	float alpha_out = clamp(body.a * (0.28 + 0.72 * hem_dissolve), 0.0, 1.0);
	if (alpha_out < 0.06) {
		discard;
	}

	float pulse = 0.84 + 0.24 * sin(TIME * 3.4) + 0.12 * sin(TIME * 7.8) + ok_flash * 0.9;
	vec3 ink_col = body.rgb * (0.96 + ok_flash * 0.18);
	vec3 glow_add = glow.rgb * glow.a * (lantern_pulse * 0.55 * pulse) + rim_cyan.rgb * fres * (0.12 + ok_flash * 0.45);

	ALBEDO = ink_col + glow_add;
	ALPHA = alpha_out;
}
