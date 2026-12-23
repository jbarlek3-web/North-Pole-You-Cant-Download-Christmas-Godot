shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, world_vertex_coords;
uniform sampler2D tex : filter_linear_mipmap;
global uniform vec4 char_tint;
varying float a;
void vertex(){
	vec3 o = MODEL_MATRIX[3].xyz;
	float t = fract(TIME * 0.11 + INSTANCE_CUSTOM.x);
	vec3 p = o + vec3(t * t * 3.2 + sin(t * 9.0 + o.x) * 0.25, t * 5.5, t * 1.1);
	a = smoothstep(0.0, 0.12, t) * (1.0 - t) * 0.6;
	float z = INSTANCE_CUSTOM.y * (0.5 + t * 1.9);
	VERTEX = p + (INV_VIEW_MATRIX[0].xyz * (UV.x - 0.5) + INV_VIEW_MATRIX[1].xyz * (UV.y - 0.5)) * z;
}
void fragment(){ ALBEDO = char_tint.rgb * vec3(0.93,0.95,1.0); ALPHA = min(1.0, texture(tex, UV).a * 1.6) * a; }
