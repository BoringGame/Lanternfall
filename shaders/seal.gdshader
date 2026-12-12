shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never;

uniform vec4 tint : source_color = vec4(0.58, 0.76, 1.0, 0.55);
uniform float flow = 0.09;
uniform float fade = 1.0;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void fragment() {
	vec2 uv = UV;
	float n1 = value_noise(uv * vec2(7.0, 3.5) + vec2(TIME * flow, -TIME * flow * 0.6));
	float n2 = value_noise(uv * vec2(19.0, 8.0) - vec2(0.0, TIME * flow * 1.35));
	float bands = smoothstep(0.22, 0.86, n1 * 0.65 + n2 * 0.45);
	float edge = smoothstep(0.0, 0.16, uv.x) * smoothstep(1.0, 0.84, uv.x);
	float top = smoothstep(0.0, 0.12, uv.y) * smoothstep(1.0, 0.72, uv.y);
	float pulse = 0.72 + 0.28 * sin(TIME * 1.7 + uv.y * 5.0);
	ALBEDO = mix(tint.rgb, vec3(0.82, 0.9, 1.0), bands * 0.25);
	EMISSION = tint.rgb * (0.08 + 0.45 * bands) * pulse;
	ALPHA = tint.a * fade * (0.20 + 0.80 * bands) * edge * top;
}
