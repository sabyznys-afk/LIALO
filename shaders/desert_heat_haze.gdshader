shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never;

uniform vec4 haze_color : source_color = vec4(0.96, 0.78, 0.48, 0.08);
uniform float time_sec = 0.0;
uniform float shimmer_amp = 0.0;

void vertex() {
	// Static warm horizon atmosphere without distracting vertex wobble
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float soft = 1.0 - smoothstep(0.25, 0.98, r);
	ALBEDO = haze_color.rgb;
	ALPHA = haze_color.a * soft * soft * 0.55;
}
