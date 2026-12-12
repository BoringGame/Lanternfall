shader_type sky;

uniform vec3 zenith_color : source_color = vec3(0.016, 0.031, 0.078);
uniform vec3 mid_color : source_color = vec3(0.09, 0.13, 0.24);
uniform vec3 horizon_color : source_color = vec3(0.52, 0.33, 0.34);
uniform vec3 glow_color : source_color = vec3(1.0, 0.52, 0.28);
uniform vec3 moon_color : source_color = vec3(0.82, 0.89, 1.0);
uniform vec3 moon_dir = vec3(0.0, 1.0, 0.0);
uniform float star_amount = 1.0;
uniform float cloud_amount = 0.55;

float hash13(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash12(i);
	float b = hash12(i + vec2(1.0, 0.0));
	float c = hash12(i + vec2(0.0, 1.0));
	float d = hash12(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 5; i++) {
		v += a * vnoise(p);
		p = p * 2.03 + vec2(13.1, 7.7);
		a *= 0.5;
	}
	return v;
}

void sky() {
	vec3 dir = normalize(EYEDIR);
	float h = dir.y;

	vec3 col = mix(horizon_color, mid_color, smoothstep(-0.02, 0.20, h));
	col = mix(col, zenith_color, smoothstep(0.18, 0.72, h));

	// warm afterglow low on the horizon, to the left
	vec3 sun_dir = normalize(vec3(0.75, 0.05, -0.4));
	float sd = max(dot(dir, sun_dir), 0.0);
	col += glow_color * pow(sd, 5.0) * 0.16 * smoothstep(-0.15, 0.25, h);
	col += glow_color * pow(sd, 48.0) * 0.25 * smoothstep(-0.2, 0.1, h);

	// stars
	vec2 sp = dir.xz / max(dir.y + 0.65, 0.15);
	vec2 cell = floor(sp * 64.0);
	float star = step(0.992, hash12(cell));
	float tw = 0.55 + 0.45 * sin(TIME * 2.0 + hash12(cell) * 40.0);
	col += vec3(0.85, 0.9, 1.0) * star * tw * 1.6 * smoothstep(0.02, 0.35, h) * star_amount;
	float star2 = step(0.9975, hash12(cell + 17.3));
	col += vec3(1.0, 0.85, 0.75) * star2 * 2.0 * smoothstep(0.05, 0.4, h) * star_amount;

	// moon disk + halo
	vec3 md = normalize(moon_dir);
	float mdot = dot(dir, md);
	float disk = smoothstep(0.99955, 0.99975, mdot);
	col += moon_color * disk * 6.0;
	col += moon_color * pow(max(mdot, 0.0), 350.0) * 0.8;
	col += moon_color * pow(max(mdot, 0.0), 12.0) * 0.05;

	// thin dusk clouds
	float ch = smoothstep(0.03, 0.55, h);
	vec2 cp = dir.xz / max(dir.y + 0.12, 0.06) * 1.2;
	float c = fbm(cp * vec2(1.0, 2.2) + vec2(TIME * 0.004, 0.0));
	c = smoothstep(0.52, 0.78, c);
	vec3 cloud_col = mix(vec3(0.16, 0.15, 0.24), vec3(0.62, 0.38, 0.32), smoothstep(0.0, 0.5, h));
	col = mix(col, cloud_col, c * cloud_amount * ch);

	// horizon haze
	col += vec3(0.10, 0.08, 0.12) * smoothstep(0.12, -0.05, h) * 0.6;

	COLOR = col;
}
