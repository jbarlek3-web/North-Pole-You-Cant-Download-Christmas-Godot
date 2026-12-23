shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled;
uniform sampler2D needles : source_color, filter_linear_mipmap, repeat_enable;
global uniform vec3 player_pos;
varying vec3 wp;
varying flat vec3 ic;
void vertex(){
	vec3 o = MODEL_MATRIX[3].xyz;
	ic = vec3(fract(o.x * 0.37), fract(o.z * 0.53), 0.0);
	VERTEX.x += sin(TIME * 1.1 + o.x * 0.3 + o.z * 0.2) * 0.004 * VERTEX.y * VERTEX.y;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment(){
	vec3 cam = CAMERA_POSITION_WORLD;
	vec3 t = player_pos + vec3(0.0, 0.8, 0.0) - cam;
	float L = length(t); t /= L;
	vec3 q = wp - cam; float along = dot(q, t);
	float r = length(q - t * along);
	float hide = (1.0 - smoothstep(0.7, 2.1, r)) * step(along, L - 0.6) * step(0.0, along);
	hide = max(hide, 1.0 - smoothstep(1.0, 3.2, length(q)));
	float bay = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))));
	if (hide > bay + 0.02) discard;
	float snow = COLOR.a;
	vec3 g = texture(needles, UV).rgb * mix(vec3(0.82,0.95,0.95), vec3(1.1,1.08,0.9), ic.x) * COLOR.rgb;
	ALBEDO = mix(g, vec3(0.93,0.965,1.0) * (0.9 + 0.1 * COLOR.g), snow);
	ROUGHNESS = 1.0;
}
