shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D tex_grass : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2D tex_dirt : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2D tex_rock : source_color, filter_nearest_mipmap, repeat_enable;
uniform float grass_scale = 0.22;
uniform float dirt_scale = 0.3;
uniform float rock_scale = 0.14;
uniform vec3 grass_tint : source_color = vec3(1.0);
uniform vec3 dirt_tint : source_color = vec3(1.0);

varying vec3 w_pos;
varying vec3 w_norm;

void vertex() {
	w_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	w_norm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

vec3 tri(sampler2D t, vec3 p, vec3 n, float s) {
	vec3 bw = pow(abs(n), vec3(4.0));
	bw /= max(bw.x + bw.y + bw.z, 0.0001);
	vec3 x = texture(t, p.zy * s).rgb;
	vec3 y = texture(t, p.xz * s).rgb;
	vec3 z = texture(t, p.xy * s).rgb;
	return x * bw.x + y * bw.y + z * bw.z;
}

void fragment() {
	vec3 n = normalize(w_norm);
	float slope = 1.0 - clamp(n.y, 0.0, 1.0);

	vec3 grass = tri(tex_grass, w_pos, n, grass_scale) * grass_tint;
	vec3 dirt = tri(tex_dirt, w_pos, n, dirt_scale) * dirt_tint;
	vec3 rock = tri(tex_rock, w_pos, n, rock_scale);

	// vertex color: r = trodden path, g = rock/dry, b = variation
	float path = clamp(COLOR.r * 1.25, 0.0, 1.0);
	float dry = clamp(COLOR.g, 0.0, 1.0);
	vec3 albedo = mix(grass, dirt, path);
	albedo = mix(albedo, albedo * vec3(0.9, 0.86, 0.72), dry * 0.35);

	float rockmask = smoothstep(0.30, 0.62, slope + COLOR.b * 0.15);
	albedo = mix(albedo, rock, rockmask);

	// large-scale color breakup
	float v = texture(tex_grass, w_pos.xz * 0.035).g;
	albedo *= 0.86 + v * 0.3;

	// the chasm falls away into darkness
	float depth_fade = smoothstep(-16.0, -0.6, w_pos.y);
	albedo *= 0.38 + 0.62 * depth_fade;

	ALBEDO = albedo;
	ROUGHNESS = 0.94;
	SPECULAR = 0.12;
}
