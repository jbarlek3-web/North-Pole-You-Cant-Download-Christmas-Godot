shader_type sky;
uniform vec3 top_col : source_color = vec3(0.2,0.4,0.8);
uniform vec3 mid_col : source_color = vec3(0.6,0.7,0.9);
uniform vec3 hor_col : source_color = vec3(1.0,0.8,0.7);
uniform vec3 sun_col : source_color = vec3(1.0,0.8,0.5);
uniform vec3 sun_dir = vec3(0.0,0.3,1.0);
uniform vec3 moon_dir = vec3(0.3,0.5,-0.8);
uniform float aurora = 0.0;
uniform float stars = 0.0;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
float hash(vec2 p){ return fract(sin(dot(p, vec2(127.1,311.7))) * 43758.5453); }
void sky(){
	vec3 d = normalize(EYEDIR);
	float y = max(d.y, 0.0);
	vec3 c = mix(hor_col, mid_col, smoothstep(0.0, 0.22, y));
	c = mix(c, top_col, smoothstep(0.15, 0.75, y));
	float s = max(dot(d, normalize(sun_dir)), 0.0);
	c += sun_col * (pow(s, 6.0) * 0.28 + pow(s, 900.0) * 2.0);
	vec2 pl = d.xz / (d.y + 0.18);
	float cl = texture(noise_tex, pl * 0.09 + vec2(TIME * 0.0012, 0.0)).r * 0.65 + texture(noise_tex, pl * 0.27 - vec2(TIME * 0.0016, 0.0)).g * 0.35;
	float cm = smoothstep(0.53, 0.72, cl) * smoothstep(0.02, 0.2, d.y);
	vec3 cc = mix(hor_col, vec3(1.0), 0.35) * (1.0 - stars * 0.62) + sun_col * pow(s, 3.0) * 0.25;
	c = mix(c, cc, cm * (0.7 - stars * 0.35));
	if (stars > 0.01 && d.y > 0.0) {
		vec2 sp = d.xz / (d.y + 0.6) * 95.0;
		vec2 id = floor(sp); vec2 f = fract(sp) - 0.5;
		float r = hash(id);
		float tw = 0.65 + 0.35 * sin(TIME * (1.0 + r * 3.0) + r * 60.0);
		c += vec3(0.85,0.92,1.0) * step(0.93, r) * smoothstep(0.24 * fract(r * 77.0) + 0.05, 0.0, length(f)) * tw * stars * (1.0 - cm) * smoothstep(0.02, 0.25, d.y);
		float m = dot(d, normalize(moon_dir));
		c += vec3(0.95,0.96,1.0) * (smoothstep(0.9988, 0.9991, m) * 0.95 + pow(max(m, 0.0), 220.0) * 0.35) * stars;
	}
	if (aurora > 0.01 && d.y > 0.02) {
		vec3 a = vec3(0.0);
		for (int i = 0; i < 9; i++) {
			float fi = float(i) / 9.0;
			vec2 p = d.xz / (d.y + 0.12) * (1.0 + fi * 0.42);
			float w = texture(noise_tex, p * vec2(0.035, 0.012) + vec2(TIME * 0.0035, TIME * 0.0011)).g - 0.5;
			float band = p.y * 0.23 + w * 2.6 + sin(p.x * 0.5 + TIME * 0.05) * 0.16;
			float l = pow(max(0.0, 1.0 - abs(fract(band + 0.3) - 0.5) * 4.6), 2.2);
			float ray = 0.55 + 0.45 * texture(noise_tex, vec2(p.x * 0.22 + w, TIME * 0.004)).b * 1.6;
			vec3 tint = mix(vec3(0.16,1.0,0.58), mix(vec3(0.12,0.75,1.0), vec3(0.72,0.28,1.0), smoothstep(0.45, 1.0, fi)), smoothstep(0.0, 0.6, fi));
			a += tint * l * ray * (1.0 - fi * 0.72);
		}
		c += a * 0.21 * aurora * smoothstep(0.03, 0.3, d.y) * (1.0 - cm * 0.7);
	}
	COLOR = c;
}
