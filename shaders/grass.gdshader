shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha, diffuse_burley, specular_schlick_ggx;

uniform sampler2D tex : source_color, filter_nearest_mipmap, repeat_enable;
uniform vec3 tint : source_color = vec3(1.0);
uniform float wind_strength = 0.22;
uniform float base_darken = 0.55;

varying vec3 w_pos;

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	w_pos = origin;
	float ph = origin.x * 0.8 + origin.z * 1.1;
	float sway = sin(TIME * 1.9 + ph) * 0.6 + sin(TIME * 3.3 + ph * 2.1) * 0.25;
	float h = UV.y * UV.y;
	VERTEX.x += sway * wind_strength * h;
	VERTEX.z += cos(TIME * 1.5 + ph) * wind_strength * 0.5 * h;
}

void fragment() {
	vec4 c = texture(tex, UV);
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.45;
	vec3 col = c.rgb * tint;
	col *= mix(base_darken, 1.0, UV.y);
	ALBEDO = col;
	ROUGHNESS = 0.9;
	SPECULAR = 0.05;
}
