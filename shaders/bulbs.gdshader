shader_type spatial;
render_mode unshaded, shadows_disabled;
global uniform float night;
void vertex(){
	vec3 o = MODEL_MATRIX[3].xyz;
	float tw = 0.72 + 0.38 * sin(TIME * 2.4 + o.x * 5.1 + o.y * 3.7 + o.z * 4.3);
	COLOR.rgb *= tw * (0.95 + night * 0.75);
}
void fragment(){ ALBEDO = COLOR.rgb; }
