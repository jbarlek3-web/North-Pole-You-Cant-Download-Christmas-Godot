shader_type spatial;
render_mode specular_schlick_ggx;
uniform sampler2D noise_tex : filter_linear_mipmap_anisotropic, repeat_enable;
global uniform vec4 horizon_col;
varying vec3 wp;
void vertex(){ wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment(){
	vec3 n = texture(noise_tex, wp.xz * 0.02).rgb;
	vec3 m = texture(noise_tex, wp.xz * 0.11).rgb;
	float crack = smoothstep(0.018, 0.0, abs(n.r - 0.5)) + 0.6 * smoothstep(0.02, 0.0, abs(m.g - 0.52));
	vec3 c = mix(vec3(0.13,0.36,0.58), vec3(0.38,0.64,0.82), n.g * 0.75 + m.r * 0.3);
	c = mix(c, vec3(0.93,0.98,1.0), clamp(crack * 0.55, 0.0, 1.0));
	c = mix(c, vec3(0.92,0.96,1.0), smoothstep(0.60, 0.72, n.b) * 0.6);
	float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = mix(c, horizon_col.rgb, fr * 0.65);
	ROUGHNESS = 0.22; SPECULAR = 0.6;
	EMISSION = horizon_col.rgb * fr * 0.18;
}
