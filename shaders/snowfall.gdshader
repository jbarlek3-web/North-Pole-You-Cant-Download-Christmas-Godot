shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, world_vertex_coords;
uniform sampler2D tex : filter_linear_mipmap;
uniform vec3 box = vec3(44.0, 22.0, 44.0);
uniform float amount = 1.0;
global uniform vec4 char_tint;
varying float a;
void vertex(){
	vec3 o = MODEL_MATRIX[3].xyz;
	float s = 0.6 + fract(o.x * 7.13) * 0.8;
	vec3 p = o + vec3(sin(TIME * s + o.z) * 0.9 + TIME * 0.9, -TIME * (1.1 + s), cos(TIME * s * 0.8 + o.x) * 0.9 + TIME * 0.35);
	vec3 c = CAMERA_POSITION_WORLD;
	p = mod(p - c + box * 0.5, box) - box * 0.5 + c;
	float d = length(p - c);
	a = smoothstep(1.5, 4.0, d) * smoothstep(box.x * 0.5, box.x * 0.36, d) * step(fract(o.z * 3.77), amount);
	float z = 0.028 + 0.034 * fract(o.y * 5.31);
	VERTEX = p + (INV_VIEW_MATRIX[0].xyz * (UV.x - 0.5) + INV_VIEW_MATRIX[1].xyz * (UV.y - 0.5)) * z * 2.0;
}
void fragment(){ ALBEDO = mix(char_tint.rgb, vec3(1.0), 0.6); ALPHA = texture(tex, UV).a * a * 0.9; }
