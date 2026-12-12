shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear;
uniform float vignette_strength : hint_range(0.0, 1.5) = 0.85;
uniform float grain_amount : hint_range(0.0, 0.15) = 0.028;
uniform float aberration : hint_range(0.0, 4.0) = 0.9;
uniform float saturation : hint_range(0.0, 2.0) = 1.08;
uniform float contrast : hint_range(0.5, 1.5) = 1.06;
uniform float lift : hint_range(-0.2, 0.2) = 0.012;
uniform vec3 tint : source_color = vec3(1.0, 0.985, 0.95);
uniform float fade : hint_range(0.0, 1.0) = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 c = uv - 0.5;
	float r2 = dot(c, c);
	vec2 off = c * r2 * aberration * 0.004;

	vec3 col;
	col.r = texture(screen_tex, uv + off).r;
	col.g = texture(screen_tex, uv).g;
	col.b = texture(screen_tex, uv - off).b;

	// darken the very bottom and top for focus
	col *= mix(0.78, 1.0, smoothstep(0.0, 0.28, uv.y));
	col *= mix(0.86, 1.0, smoothstep(1.0, 0.82, uv.y));

	// gentle filmic grade
	float l = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(vec3(l), col, saturation);
	col = (col - 0.5) * contrast + 0.5;
	col += lift * (1.0 - col);
	col *= tint;

	// vignette
	float v = smoothstep(1.15, 0.18, r2 * 2.1);
	col *= mix(1.0, v, vignette_strength);

	// grain
	float n = hash(uv * vec2(1931.0, 1087.0) + fract(TIME) * 91.7);
	col += (n - 0.5) * grain_amount;

	col *= (1.0 - fade);
	COLOR = vec4(clamp(col, 0.0, 1.0), 1.0);
}
