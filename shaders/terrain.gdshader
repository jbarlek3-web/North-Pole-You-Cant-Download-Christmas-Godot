shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled;
uniform sampler2D splat : filter_linear_mipmap, repeat_disable; // r path, g cobble, b gravel, a shade
uniform sampler2D snow_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D cobble : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float world_size = 560.0;
global uniform float night;
varying vec3 wp; varying vec3 wn;
void vertex(){ wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = NORMAL; }
void fragment(){
	vec4 s = texture(splat, wp.xz / world_size + 0.5);
	vec3 n1 = texture(snow_tex, wp.xz * 0.028).rgb;
	vec3 n2 = texture(snow_tex, wp.xz * 0.19).rgb;
	float slope = 1.0 - wn.y;
	vec3 snow = mix(vec3(0.80,0.875,1.0), vec3(1.0,0.995,0.985), smoothstep(0.28, 0.66, n1.r * 0.7 + n2.g * 0.3));
	// wind ripples
	float rip = sin(wp.x * 0.9 + wp.z * 0.35 + n1.r * 14.0) * 0.5 + 0.5;
	snow *= 0.965 + 0.05 * rip * smoothstep(0.35, 0.6, n1.g);
	vec3 c = snow;
	if (slope > 0.2 && wp.y > 13.0) {
	vec3 rock = mix(vec3(0.36,0.40,0.54), vec3(0.53,0.55,0.66), n2.r) * (0.75 + 0.5 * n1.g);
	c = mix(snow, rock, smoothstep(0.34, 0.50, slope + (n2.r - 0.5) * 0.22) * smoothstep(14.0, 30.0, wp.y));
	}
	float edge = (n2.g - 0.5) * 0.7;
	float p = smoothstep(0.38, 0.62, s.r + edge);
	vec3 pc = mix(vec3(0.47,0.51,0.68), vec3(0.68,0.70,0.83), n2.r) * (0.88 + 0.2 * n1.g);
	c = mix(c, pc, p * 0.85);
	float g = smoothstep(0.40, 0.60, s.g + edge * 0.8);
	if (g > 0.0) {
	vec3 cb = texture(cobble, wp.xz * 0.21).rgb;
	c = mix(c, cb * 1.02, g * (0.92 - 0.6 * smoothstep(0.55, 0.75, n1.g)));
	}
	vec3 gv = mix(vec3(0.36,0.33,0.36), vec3(0.62,0.58,0.60), n2.b * 0.3 + n2.g * 0.7);
	c = mix(c, gv, smoothstep(0.42, 0.62, s.b + edge) * 0.9);
	c *= mix(vec3(1.0), vec3(0.50,0.58,0.80), s.a);
	ALBEDO = c;
	// ice sparkle near the camera
	float near = smoothstep(26.0, 6.0, length(VERTEX));
	if (near > 0.0) {
	float sp = texture(snow_tex, wp.xz * 0.55 + VIEW.xy * 0.06).b;
	EMISSION = vec3(0.9,0.95,1.0) * step(0.97, sp) * near * 0.55 * (1.0 - g) * (1.0 - p * 0.7);
	}
	ROUGHNESS = 1.0;
}
